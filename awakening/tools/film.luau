-- ЗАПИСЬ СЦЕНЫ БЕЗ STUDIO. Запускает настоящий код игры в имитации и пишет кадры для film.c.
-- lune run awakening/tools/film.luau место.rbxl папка. FPS=60 T0=0 T1=10 TIMES=1.3,2.2 (только эти секунды), MANUAL=1: без костей, TEST=1: только проверка
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local roblox = require("@lune/roblox")
local E = require("../../tests/env")
local num = function(k, d) return tonumber(process.env[k] or "") or d end
local FPS, T0, T1 = num("FPS", 30), num("T0", 0), num("T1", 10)
local OUT = process.args[2]
local V3, CF = roblox.Vector3, E.CF
if process.env.TOUCH then E.touch = true end

-- GAME=1: снимаем катсцену Red Reckoning в самой игре (сетки ведёт tests/env.luau)
local GAME = process.env.GAME ~= nil
local meshes, bits, modi, trans = {}, {}, {}, {}
local tris, verts, count = 0, 0, 0
if not GAME then
-- сетка: все проверки, на которых ругался бы Roblox
local EM = {}; EM.__index = EM
local function need(ok, why) if not ok then error("EditableMesh: " .. why, 3) end end
function EM:BatchAdd(kind, list, alpha)
	need(not self.dead, "destroyed")
	local out = table.create(#list)
	if kind == "Face" then
		need(self.nf + #list <= 20000, "too many triangles")
		for i, f in list do need(#f == 3 and f[1] ~= f[2] and f[2] ~= f[3] and f[1] ~= f[3] and self.v[f[1]] and self.v[f[2]] and self.v[f[3]], "bad face"); self.nf += 1; self.f[self.nf] = f; out[i] = 4e6 + self.nf end
		return out
	end
	local t = kind == "Vertex" and self.v or kind == "Normal" and self.n or kind == "Color" and self.c or error("bad kind " .. tostring(kind))
	local base = kind == "Vertex" and 0 or kind == "Normal" and 1e6 or 2e6
	if kind == "Vertex" then need(#t + #list <= 60000, "too many vertices") end
	if kind == "Color" then need(alpha and #alpha == #list, "no alphas") end
	for i, q in list do
		need(typeof(q) == (kind == "Color" and "Color3" or "Vector3"), "bad type " .. typeof(q))
		if kind ~= "Color" then need(q == q, "nan") end
		if kind == "Normal" then need(math.abs(q.Magnitude - 1) < 0.02, "normal length " .. q.Magnitude) end
		table.insert(t, q); out[i] = base + #t
	end
	return out
end
function EM:BatchSetFaceAttributes(ids, list)
	need(#ids == #list, "length")
	local colors = list[1][1] >= 2e6
	for i, id in ids do local f = self.f[id - 4e6]; need(f and #list[i] == 3, "bad face id"); for k = 1, 3 do if colors then self.vc[f[k]] = list[i][k] - 2e6 else self.vn[f[k]] = list[i][k] - 1e6 end end end
end
function EM:BatchSetValues(ids, list)
	need(not self.dead, "destroyed"); need(#ids == #list, "length " .. #ids .. " " .. #list)
	if ids[1] == nil then return end
	if ids[1] >= 1e6 then need(ids[1] < 2e6, "colors"); for i, id in ids do need(math.abs(list[i].Magnitude - 1) < 0.02, "normal length"); self.n[id - 1e6] = list[i] end; self.wayN = true
	else for i, id in ids do local q = list[i]; need(q == q, "nan position"); self.v[id] = q end end
	self.ver = (self.ver or 0) + 1
end
function EM:AddBone(o) need(not self.names[o.Name], "bone name used"); self.names[o.Name] = true; table.insert(self.bones, { name = o.Name, cf = o.CFrame }); need(#self.bones <= 256, "too many bones"); return 9e6 + #self.bones end
function EM:SetVertexBones(v, ids) need(self.v[v] and #ids > 0 and #ids <= 4, "bad bones"); local o = {}; for i, id in ids do need(self.bones[id - 9e6], "bone id"); o[i] = id - 9e6 end; self.vb[v] = o end
function EM:SetVertexBoneWeights(v, w) need(self.vb[v] and #w == #self.vb[v], "weights before bones"); local s = 0; for _, q in w do s += q end; need(math.abs(s - 1) < 0.01, "weights sum"); self.vw[v] = w end
function EM:Destroy() need(not self.dead, "twice"); self.dead = true; E.meshLive -= 1 end
roblox.implementMethod("AssetService", "CreateEditableMesh", function() E.meshLive += 1; return setmetatable({ v = {}, n = {}, c = {}, f = {}, vn = {}, vc = {}, nf = 0, bones = {}, names = {}, vb = {}, vw = {} }, EM) end)
roblox.implementMethod("AssetService", "CreateDataModelContentAsync", function(_, c) return "Success", { mesh = c.mesh, baked = true } end)
roblox.implementMethod("AssetService", "CreateMeshPartAsync", function(_, c, o)
	local m = c.mesh
	need(m and not m.dead and m.nf > 0, "empty")
	local lo, hi = m.v[1], m.v[1]
	for _, q in m.v do lo, hi = lo:Min(q), hi:Max(q) end
	tris += m.nf; verts += #m.v; count += 1
	table.insert(meshes, { m = m, mid = (lo + hi) / 2, size = hi - lo, baked = c.baked })
	need((hi - lo).X <= 2048 and (hi - lo).Z <= 2048, "part too big")
	local part = roblox.Instance.new("MeshPart"); part.Size = hi - lo; m.part = part; part:SetAttribute("Mesh", #meshes); part.HasSkinnedMesh = process.env.MANUAL == nil and #m.bones > 0
	return part
end)
roblox.implementProperty("Bone", "Transform", function(i) return trans[E.idOf(i)] or CF.new(0, 0, 0) end, function(i, v) trans[E.idOf(i)] = v end)
roblox.implementMethod("HttpService", "JSONDecode", function(_, s) return serde.decode("json", s) end)
roblox.implementMethod("ParticleEmitter", "Clear", function(e) for i = #bits, 1, -1 do if bits[i].id == E.idOf(e) then table.remove(bits, i) end end end)
roblox.implementProperty("BasePart", "LocalTransparencyModifier", function(i) return modi[E.idOf(i)] or 0 end, function(i, v) modi[E.idOf(i)] = v end)

end
local rng = E.Random.new(7)
local names = { "bloom_sheet", "bolt_beam", "bolt_sheet", "burst", "dirt", "flame", "jet", "smoke", "soft_glow" }
local IDS = { ["86228427108925"] = 0, ["104802176074132"] = 1, ["75032925288666"] = 2, ["76298472910276"] = 3, ["80726160372195"] = 4, ["115487616549922"] = 5 }
local function range(r) return r.Min + (r.Max - r.Min) * rng:NextNumber() end
E.emit = function(e, n)
	for _ = 1, n do
		local part = e.Parent
		local cf, s, sp = part.CFrame, part.Size, e.Speed
		local off = V3.new(s.X * rng:NextNumber(-0.5, 0.5), s.Y * rng:NextNumber(-0.5, 0.5), s.Z * rng:NextNumber(-0.5, 0.5))
		local a, c = math.rad(e.SpreadAngle.X), math.rad(e.SpreadAngle.Y)
		local dir = (cf * CF.Angles(rng:NextNumber(-a, a), 0, rng:NextNumber(-c, c))).UpVector
		if e.Shape.Name == "Cylinder" then
			local g = rng:NextNumber(0, 6.2832)
			off = V3.new(math.cos(g) * s.X / 2, off.Y, math.sin(g) * s.Z / 2); dir = cf:VectorToWorldSpace(V3.new(math.cos(g), 0.12, math.sin(g)).Unit)
		end
		table.insert(bits, { id = E.idOf(e), e = e, at = cf * off, rel = off, v = dir * range(sp), life = range(e.Lifetime), t = 0, rot = math.rad(range(e.Rotation)), spin = math.rad(range(e.RotSpeed)), acc = e.Acceleration, drag = e.Drag, lock = e.LockedToPart,
			sq = e.Size.Keypoints, tq = e.Transparency.Keypoints, cq = e.Color.Keypoints, le = e.LightEmission, li = e.LightInfluence, br = e.Brightness, z = e.ZOffset, tex = IDS[e.Texture:match("%d+$")] or 5, grid = e.FlipbookLayout.Name == "Grid4x4" })
	end
end
local function seq(k, t)
	for i = 1, #k - 1 do
		if t <= k[i + 1].Time then
			local a, c = k[i], k[i + 1]
			local u = (t - a.Time) / math.max(1e-4, c.Time - a.Time)
			return type(a.Value) == "number" and a.Value + (c.Value - a.Value) * u or a.Value:Lerp(c.Value, u)
		end
	end
	return k[#k].Value
end

roblox.implementMethod("RemoteEvent", "FireAllClients", function(i, ...) local a = table.pack(...); E.task.delay(0.05, function() E.sig(i, "OnClientEvent"):Fire(table.unpack(a, 1, a.n)) end) end)
pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function() return E.now + 1000 end)
local started = os.clock()
local game = E.load(process.args[1])
local ws, Lt = game:GetService("Workspace"), game:GetService("Lighting")
local stage, gui, cam, key, tick
local extra = {}
if GAME then
	E.clear = function(e) for i = #bits, 1, -1 do if bits[i].id == E.idOf(e) then table.remove(bits, i) end end end
	E.join()
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local hero, Sh = E.req(game.ReplicatedStorage.Shared.Heroes).ById.Korrag, E.req(game.ReplicatedStorage.Shared.SkillShapes)
	for _ = 1, 120 do E.step(0.05) end
	Fx.Scene.prepare(hero)
	local n = 0
	while not Fx.Scene.directors.reckon.ready() do E.step(1 / 60); Fx.step(1 / 60); n += 1; if n > 9000 or next(E.errors) then for m in E.errors do print("ERR", m) end; error("not ready") end end
	print(string.format("сцена готова за %.1f с, живых сеток %d", os.clock() - started, E.meshLive))
	cam = ws.CurrentCamera
	function key() Fx.Scene.play({ hero = hero, i = 5, wind = Sh.delay("reckon"), size = hero.size }); stage = ws.Stage; extra = { ws.Fx } end
	function tick(dt) E.step(dt); Fx.step(dt) end
	-- из сеток tests/env.luau: у каждого угла своя нормаль и цвет, поэтому вершины неподвижных сеток разъединяем
	for k, e in E.meshes do
		local m = e.m
		local q = { v = m.v, n = m.n, c = m.c, f = m.f, vn = {}, vc = {}, nf = #m.f, bones = {}, src = m }
		if not m.dead and #m.v % 60 * 32 >= 0 and m.f[1].n and m.n[2] == nil then
			for _, f in m.f do for a = 1, 3 do q.vn[f[a]] = 1; q.vc[f[a]] = f.c and f.c[a] end end
		else
			q.v, q.f = {}, {}
			for i, f in m.f do
				local z = {}
				for a = 1, 3 do table.insert(q.v, m.v[f[a]]); z[a] = #q.v; q.vc[#q.v] = f.c and f.c[a]; q.vn[#q.v] = f.n and f.n[a] end
				if not (f.n and m.n[f.n[1]]) then
					local g = (q.v[z[2]] - q.v[z[1]]):Cross(q.v[z[3]] - q.v[z[1]]); table.insert(q.n == m.n and table.clone(m.n) or q.n, V3.yAxis)
					if q.n == m.n then q.n = {}; for w, x in m.n do q.n[w] = x or V3.yAxis end end
					table.insert(q.n, g.Magnitude > 1e-9 and g.Unit or V3.yAxis); for a = 1, 3 do q.vn[z[a]] = #q.n end
				end
				q.f[i] = z
			end
			if #q.c == 0 then q.c = { roblox.Color3.new(1, 1, 1) } end
		end
		meshes[k] = { m = q, mid = e.mid, size = e.size }
	end
else
E.env.Enum = setmetatable({ CreateContentResult = { Success = "Success" }, MeshAttribute = { Vertex = "Vertex", Normal = "Normal", Color = "Color", UV = "UV", Face = "Face" } }, { __index = roblox.Enum })
E.env.CFrame = setmetatable({ identity = E.CF.new(0, 0, 0) }, { __index = function(_, k) return E.CF[k] or roblox.CFrame[k] end })
E.join()
task = E.task
local main = game:GetService("StarterPlayer").StarterPlayerScripts.Main
for _, o in game:GetService("ServerScriptService"):GetChildren() do if o.ClassName == "Script" then E.task.spawn(function() E.run(o) end) end end
E.task.spawn(function() E.run(main) end)
local wait_ = 0
while not (ws:FindFirstChild("Stage") and ws.Stage:GetAttribute("Ready")) do E.step(1 / 60); wait_ += 1; if wait_ > 6000 or next(E.errors) then error("not ready") end end
print(string.format("собрано за %.1f с: сеток %d, треугольников %d, вершин %d, живых EditableMesh %d", os.clock() - started, count, tris, verts, E.meshLive))
gui = E.player.PlayerGui[process.env.GUI or "Awakening"]
if gui:FindFirstChildOfClass("TextLabel") then for _, o in gui:GetChildren() do if o:IsA("TextLabel") then print("надпись:", o.Text) end end end
cam = ws.CurrentCamera
stage = ws.Stage
local rs, uis = game:GetService("RunService"), game:GetService("UserInputService")
function key(k) E.sig(uis, "InputBegan"):Fire({ KeyCode = roblox.Enum.KeyCode[k], UserInputType = roblox.Enum.UserInputType.Keyboard }, false) end
function tick(dt) E.step(dt) end
end
local function check() local bad = 0; for m in E.errors do bad += 1; print("ERR", m) end; if bad > 0 then process.exit(1) end end

if process.env.TEST then
	-- длина сцены при разном FPS, пропуск, повторы, утечки
	for _, fps in process.env.ONLY and { tonumber(process.env.ONLY) } or { 30, 60 } do
		local before = E.meshLive
		key("G"); local n = 0
		repeat tick(1 / fps); n += 1 until gui.Go.Text == (process.env.GO or "AWAKEN") or n > fps * 12
		check()
		local parts = 0; for _, o in ws:GetDescendants() do parts += 1 end
		print(string.format("FPS %d: сцена %.2f с, объектов после %d, живых сеток %d (+%d)", fps, n / fps, parts, E.meshLive, E.meshLive - before))
	end
	key("G"); for _ = 1, 90 do tick(1 / 30) end; key("K"); tick(1 / 30); print("пропуск:", gui.Go.Text); check()
	print("OK"); process.exit(0)
end

local function f32s(list) local o = buffer.create(#list * 4); for i, q in list do buffer.writef32(o, i * 4 - 4, q) end; return buffer.tostring(o) end
fs.writeDir(OUT)
do -- сетки
	local out = { f32s({ #meshes }) }
	for _, e in meshes do
		local m, L = e.m, {}
		local nv = #m.v
		if process.env.FLATNEON and m.part and m.part.Material.Name == "Neon" then m.c = {} end
		for _, q in { nv, m.nf, #m.bones, e.size.X, e.size.Y, e.size.Z } do table.insert(L, q) end
		for i = 1, nv do local q = m.v[i] - e.mid; table.insert(L, q.X); table.insert(L, q.Y); table.insert(L, q.Z) end
		for i = 1, nv do local q = m.n[m.vn[i] or 1]; table.insert(L, q.X); table.insert(L, q.Y); table.insert(L, q.Z) end
		for i = 1, nv do local q = m.c[m.vc[i] or 1] or roblox.Color3.new(1, 1, 1); table.insert(L, q.R); table.insert(L, q.G); table.insert(L, q.B) end
		for i = 1, m.nf do for k = 1, 3 do table.insert(L, m.f[i][k] - 1) end end
		if #m.bones > 0 then
			for i = 1, nv do local o, w = m.vb[i], m.vw[i]; for k = 1, 4 do table.insert(L, (o[k] or 1) - 1); table.insert(L, w[k] or 0) end end
			for _, o in m.bones do local q = o.cf.Position - e.mid; table.insert(L, q.X); table.insert(L, q.Y); table.insert(L, q.Z) end
		end
		table.insert(out, f32s(L)); e.ver = -1
	end
	fs.writeFile(OUT .. "/meshes", table.concat(out))
end
local MAT = { Neon = 1, Metal = 2, Fabric = 3 }
local chunks, frame, peak = {}, 0, { 0, 0, 0 }
local buf = buffer.create(40e6)
local function veil(o)
	if not GAME then return modi[E.idOf(o)] or 0 end
	local ok, k = pcall(function() return o.LocalTransparencyModifier end); return ok and k or 0
end
local function record(t)
	local at = 0
	local function w(...) for _, q in { ... } do buffer.writef32(buf, at, q); at += 4 end end
	local v = cam.CFrame
	local p0, R, U, L = v.Position, v.RightVector, v.UpVector, v.LookVector
	local tone, bloom, blur = Lt:FindFirstChildOfClass("ColorCorrectionEffect"), Lt:FindFirstChild("CineStage") or Lt:FindFirstChildOfClass("BloomEffect"), Lt:FindFirstChildOfClass("BlurEffect")
	local flash = 0
	if GAME then
		tone, blur = { Brightness = 0, Contrast = 0.08, Saturation = 0.04, TintColor = roblox.Color3.new(1, 1, 1) }, { Size = 0 }
		local g = E.player.PlayerGui:FindFirstChild("Scene"); for _, f in g and g:GetChildren() or {} do if f.ZIndex == 6 and f.ClassName == "Frame" then flash = 1 - f.BackgroundTransparency end end
	end
	local parts, lamps, dyn = {}, {}, {}
	local all = GAME and stage:GetDescendants() or stage:GetChildren()
	for _, r in extra do for _, o in r:GetDescendants() do table.insert(all, o) end end
	for _, o in all do
		if o.ClassName == "MeshPart" and o.Transparency < 0.985 and veil(o) < 0.985 and o:GetAttribute("Mesh") then table.insert(parts, o); local id = o:GetAttribute("Mesh"); local e = meshes[id]; local ver = (e.m.src or e.m).ver; if ver and e.ver ~= ver then e.ver = ver; if not table.find(dyn, id) then table.insert(dyn, id) end end end
		if o.Name == "Lamp" then for _, l in o:GetChildren() do if l.Brightness > 0.02 then table.insert(lamps, { o, l }) end end end
	end
	local a, od = Lt.Ambient, Lt.OutdoorAmbient
	w(p0.X, p0.Y, p0.Z, R.X, R.Y, R.Z, U.X, U.Y, U.Z, L.X, L.Y, L.Z, cam.FieldOfView, Lt.Brightness, Lt.ClockTime, a.R + od.R, a.G + od.G, a.B + od.B, tone.Brightness + 0.6 * flash, tone.Contrast, tone.Saturation, tone.TintColor.R, tone.TintColor.G, tone.TintColor.B, bloom.Intensity, blur.Size, GAME and 0 or 1 - gui.Cover.BackgroundTransparency, #dyn, #parts, #bits, #lamps)
	for _, id in dyn do
		local m, mid = meshes[id].m, meshes[id].mid
		w(id - 1, #m.v, m.wayN and 1 or 0)
		for i = 1, #m.v do local q = m.v[i]; buffer.writef32(buf, at, q.X - mid.X); buffer.writef32(buf, at + 4, q.Y - mid.Y); buffer.writef32(buf, at + 8, q.Z - mid.Z); at += 12 end
		if m.wayN then for i = 1, #m.v do local q = m.n[m.vn[i] or 1]; w(q.X, q.Y, q.Z) end end
	end
	for _, o in parts do
		local id = o:GetAttribute("Mesh"); local e = meshes[id]
		local x, y, z, a1, b1, c1, d1, e1, f1, g1, h1, i1 = o.CFrame:GetComponents()
		local s, c = o.Size, o.Color
		if x ~= x or s.X ~= s.X then error("nan part " .. o.Name .. " " .. t) end
		local skin = #e.m.bones > 0 and process.env.MANUAL == nil
		w(id - 1, x, y, z, a1, b1, c1, d1, e1, f1, g1, h1, i1, s.X / e.size.X, s.Y / e.size.Y, s.Z / math.max(1e-4, e.size.Z), c.R, c.G, c.B, 1 - o.Transparency, MAT[o.Material.Name] or 0, o.CastShadow and 1 or 0, skin and #e.m.bones or 0)
		if skin then
			for _, q in e.m.bones do
				local n = o:FindFirstChild(q.name); assert(n and n.ClassName == "Bone", "no bone " .. q.name)
				w((n.CFrame * n.Transform):GetComponents())
			end
		end
	end
	local quads = {}
	for i = #bits, 1, -1 do
		local q = bits[i]
		local dt = 1 / FPS
		q.t += dt
		if q.t >= q.life then bits[i] = bits[#bits]; bits[#bits] = nil end
	end
	-- сколько частиц осталось, пишем в заголовок
	buffer.writef32(buf, 29 * 4, #bits)
	for _, q in bits do
		local dt, k = 1 / FPS, q.t / q.life
		q.v = q.v * 2 ^ (-q.drag * dt) + q.acc * dt; q.at += q.v * dt
		local c = seq(q.cq, k)
		local pos = q.lock and q.e.Parent.CFrame * q.rel or q.at
		w(pos.X, pos.Y, pos.Z, seq(q.sq, k) / 2, q.rot + q.spin * q.t, c.R * q.br, c.G * q.br, c.B * q.br, 1 - seq(q.tq, k), q.tex, q.grid and math.min(15, math.floor(k * 16)) or -1, q.le, q.li, q.z)
	end
	for _, e in lamps do
		local cf, l = e[1].CFrame, e[2]
		local q, d = cf.Position, cf.LookVector
		w(q.X, q.Y, q.Z, l.Color.R, l.Color.G, l.Color.B, l.Range, l.Brightness, d.X, d.Y, d.Z, l.ClassName == "SpotLight" and math.cos(math.rad(l.Angle / 2)) or -2, l.Shadows and 1 or 0)
	end
	peak = { math.max(peak[1], #parts), math.max(peak[2], #bits), math.max(peak[3], #lamps) }
	local head = buffer.create(4); buffer.writeu32(head, 0, at)
	table.insert(chunks, buffer.tostring(head) .. buffer.readstring(buf, 0, at)); frame += 1
	if frame % 40 == 0 then fs.writeFile(string.format("%s/f%04d", OUT, frame // 40), table.concat(chunks)); chunks = {} end
end
local times = process.env.TIMES and process.env.TIMES:split(",") or nil
if process.env.CAST then -- удар в бою: игрок в точке CAST=x,z,куда смотрит (градусы), камера за спиной. Клавиша H, дальше решает сервер
	local p = process.env.CAST:split(",")
	local x, z, a = tonumber(p[1]), tonumber(p[2]), math.rad(tonumber(p[3]) or 0)
	E.freeze = true
	local wall = ws:FindFirstChild("Wall")
	E.floorAt = function(q) if wall then local d = q - wall.CFrame.Position; if math.abs(d.X) < wall.Size.X / 2 and math.abs(d.Z) < wall.Size.Z / 2 and d.Y < wall.Size.Y / 2 then return q.Y end end; return 0 end
	local body, root, human = roblox.Instance.new("Model"), roblox.Instance.new("Part"), roblox.Instance.new("Humanoid")
	root.Name, root.Size, root.CFrame = "HumanoidRootPart", V3.new(2, 2, 1), CF.new(x, 3, z) * CF.Angles(0, a, 0)
	human.Health = 100
	root.Parent, human.Parent, body.Parent = body, body, ws
	E.player.Character = body
	local old = tick
	function tick(dt)
		local far = process.env.BACK and tonumber(process.env.BACK) or 17
		local gone = (root.CFrame.Position - V3.new(x, 3, z)).Magnitude
		E.shown = (E.shown or 0) + 1
		local side, face = process.env.SIDE ~= nil and E.shown > 3, -- первые кадры из-за спины: удар идёт туда, куда смотрит камера
			 CF.new(x, 0, z) * CF.Angles(0, a, 0)
		-- SIDE=1: сбоку, весь удар в кадре. Иначе за спиной, как у игрока
		cam.CFrame = side and CF.lookAt((face * CF.new(20, 5, -11 - gone * 0.5)).Position, (face * CF.new(0, 4, -8 - gone * 0.62)).Position) or CF.lookAt((face * CF.new(0, 8, far * 0.9 - gone)).Position, (face * CF.new(0, 3.5, -5 - gone)).Position)
		cam.FieldOfView = 70
		old(dt)
	end
	tick(0.01)
	E.castRoot = root
end
key(process.env.CAST and "H" or "G")
local t, k = 0, 1
if times then FPS = num("FPS", 30) end
while t < T1 - 1e-6 do
	tick(1 / FPS); t += 1 / FPS
	local Q = false
	if times then if times[k] and t >= tonumber(times[k]) - 0.5 / FPS then Q = true; k += 1 end else Q = t >= T0 end
	if Q then record(t) else -- частицы живут и без записи
		for i = #bits, 1, -1 do local q = bits[i]; local dt = 1 / FPS; q.t += dt; q.v = q.v * 2 ^ (-q.drag * dt) + q.acc * dt; q.at += q.v * dt; if q.t >= q.life then bits[i] = bits[#bits]; bits[#bits] = nil end end
	end
	if times and not times[k] then break end
	if next(E.errors) then break end
end
fs.writeFile(string.format("%s/f%04d", OUT, frame // 40 + 1), table.concat(chunks))
check()
if E.castRoot then
	print("герой прошёл", (E.castRoot.CFrame.Position - V3.new(tonumber(process.env.CAST:split(",")[1]), 3, tonumber(process.env.CAST:split(",")[2]))).Magnitude, "закреплён", E.castRoot.Anchored)
	for _, d in ws.Dummies:GetChildren() do print(d.Name, d.CFrame.Position, d:GetAttribute("Health")) end
end
print(string.format("кадров %d, на пике деталей %d, частиц %d, ламп %d, время %.0f с", frame, peak[1], peak[2], peak[3], os.clock() - started))
