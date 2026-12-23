-- Рисует кадры героя и его скиллов в PNG без Studio: lune run tests/shot.luau Tazo папка
-- Ещё два аргумента по желанию: model, 1 или 2 (что рисовать) и размер босса.
-- Это простая отрисовка деталей: без частиц, лент Trail, Beam, света и текстур. Для проверки позы, модели и формы.
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local E = require("./env")
E.touch = process.env.TOUCH ~= nil -- TOUCH=1: как на телефоне
if process.env.SKIN then E.body = E.r15 end -- SKIN=1: вместо модели героя обычный персонаж R15 в тех же позах
local HERO, OUT = process.args[1] or "Tazo", process.args[2] or "."
local game = E.load("DigForHeroes.rbxl")
local BOSS = tonumber(process.args[4]) -- размер босса: тогда формы как в данже
E.join()
E.camFixed = true
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
E.req(S.Balance)
game.Workspace.CurrentCamera.CFrame = CF.new(0, 1010, 20)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local hero = Heroes.ById[HERO]
local W, H = 480, 300
if process.env.SMALL then W, H = 288, 180 end -- SMALL=1: мелко, зато втрое быстрее
-- высота пола для борозды и трещин
E.floorY = 1000

-- картинка в PNG
local crcT = {}
for i = 0, 255 do
	local c = i
	for _ = 1, 8 do c = bit32.band(c, 1) == 1 and bit32.bxor(0xEDB88320, bit32.rshift(c, 1)) or bit32.rshift(c, 1) end
	crcT[i] = c
end
local function chunk(kind, data)
	local s, c = kind .. data, 0xFFFFFFFF
	for i = 1, #s do c = bit32.bxor(crcT[bit32.band(bit32.bxor(c, s:byte(i)), 255)], bit32.rshift(c, 8)) end
	return string.pack(">I4", #data) .. s .. string.pack(">I4", bit32.bxor(c, 0xFFFFFFFF))
end
local function png(path, w, h, raw)
	fs.writeFile(path, "\137PNG\r\n\26\n" .. chunk("IHDR", string.pack(">I4I4BBBBB", w, h, 8, 2, 0, 0, 0)) .. chunk("IDAT", serde.compress("zlib", raw)) .. chunk("IEND", ""))
end

-- рисуем детали лучами. eye и at: камера
local SUN = V3.new(0.4, 0.8, -0.5).Unit
local function render(list, eye, at, fov)
	local cam = CF.lookAt(eye, at)
	local f = H / 2 / math.tan(math.rad(fov or 40) / 2)
	local hits = table.create(W * H, false)
	for _, p in list do
		local tr = p.Transparency
		if tr < 0.98 and p.ClassName == "MeshPart" then
			-- сетка: треугольники на экран
			local e, cf, s, c0 = E.meshes[p:GetAttribute("Mesh")], p.CFrame, p.Size, p.Color
			local m, sun, neon = e.m, cf:VectorToObjectSpace(SUN), p.Material.Name == "Neon"
			local spot = table.create(#m.v)
			for i, v in m.v do
				local q = cam:PointToObjectSpace(cf * ((v - e.mid) * s / e.size))
				spot[i] = { W / 2 - q.X * f / q.Z, H / 2 + q.Y * f / q.Z, -q.Z }
			end
			for _, g in m.f do
				local A, B, C = spot[g[1]], spot[g[2]], spot[g[3]]
				local ar = (B[1] - A[1]) * (C[2] - A[2]) - (C[1] - A[1]) * (B[2] - A[2])
				if ar < -1e-4 and A[3] > 0.1 and B[3] > 0.1 and C[3] > 0.1 then
					local n, c = m.n[g.n[1]], g.c and m.c[g.c[1]] or E.env.Color3.new(1, 1, 1)
					local shade = neon and 1.15 or 0.45 + 0.55 * math.max(0, n:Dot(sun))
					for y = math.max(0, math.floor(math.min(A[2], B[2], C[2]))), math.min(H - 1, math.floor(math.max(A[2], B[2], C[2]))) do
						for x = math.max(0, math.floor(math.min(A[1], B[1], C[1]))), math.min(W - 1, math.floor(math.max(A[1], B[1], C[1]))) do
							local X, Y = x + 0.5, y + 0.5
							local b = ((X - A[1]) * (C[2] - A[2]) - (C[1] - A[1]) * (Y - A[2])) / ar
							local d = ((B[1] - A[1]) * (Y - A[2]) - (X - A[1]) * (B[2] - A[2])) / ar
							if b >= 0 and d >= 0 and b + d <= 1 then
								local i = y * W + x + 1
								hits[i] = hits[i] or {}
								table.insert(hits[i], { A[3] * (1 - b - d) + B[3] * b + C[3] * d, c0.R * c.R * shade, c0.G * c.G * shade, c0.B * c.B * shade, 1 - tr })
							end
						end
					end
				end
			end
		elseif tr < 0.98 then
			local cf, sz = p.CFrame, p.Size / 2
			local name = p:FindFirstChildOfClass("SpecialMesh") and "egg" or p.ClassName == "WedgePart" and "wedge" or p.ClassName == "CornerWedgePart" and "corner" or p.Shape.Name
			local o = cf:PointToObjectSpace(eye)
			local rel = cam:PointToObjectSpace(cf.Position)
			local rad = sz.Magnitude
			local x0, x1, y0, y1 = 0, W - 1, 0, H - 1
			if -rel.Z > rad + 0.5 then
				local k = f / (-rel.Z - rad)
				local cx, cy = W / 2 + rel.X * f / -rel.Z, H / 2 - rel.Y * f / -rel.Z
				local q = rad * k * 1.3 + 2
				x0, x1, y0, y1 = math.max(0, math.floor(cx - q)), math.min(W - 1, math.ceil(cx + q)), math.max(0, math.floor(cy - q)), math.min(H - 1, math.ceil(cy + q))
			end
			local R, U, L = cf:VectorToObjectSpace(cam.RightVector), cf:VectorToObjectSpace(cam.UpVector), cf:VectorToObjectSpace(cam.LookVector)
			local sun = cf:VectorToObjectSpace(SUN)
			local neon = p.Material.Name == "Neon"
			local field = p.Material.Name == "ForceField" -- видны только края
			local c = p.Color
			local ox, oy, oz, hx, hy, hz = o.X, o.Y, o.Z, sz.X, sz.Y, sz.Z
			for y = y0, y1 do
				local v = (H / 2 - y) / f
				for x = x0, x1 do
					local u = (x - W / 2) / f
					local dx, dy, dz = L.X + R.X * u + U.X * v, L.Y + R.Y * u + U.Y * v, L.Z + R.Z * u + U.Z * v
					local t0, t1, nx, ny, nz = 0.05, 1e9, 0, 0, 0
					-- плоскость n*p <= h
					local function cut(ax, ay, az, h)
						local den, num = dx * ax + dy * ay + dz * az, h - (ox * ax + oy * ay + oz * az)
						if math.abs(den) < 1e-9 then if num < 0 then t1 = -1 end
						elseif den < 0 then local t = num / den; if t > t0 then t0, nx, ny, nz = t, ax, ay, az end
						else t1 = math.min(t1, num / den) end
					end
					if name == "egg" then
						-- шар, растянутый по размеру детали
						local ax, ay, az, bx, by, bz = dx / hx, dy / hy, dz / hz, ox / hx, oy / hy, oz / hz
						local a, b, q = ax * ax + ay * ay + az * az, bx * ax + by * ay + bz * az, bx * bx + by * by + bz * bz - 1
						local D = b * b - a * q
						if D < 0 then t1 = -1 else
							t0 = (-b - math.sqrt(D)) / a
							local px, py, pz = (ox + dx * t0) / (hx * hx), (oy + dy * t0) / (hy * hy), (oz + dz * t0) / (hz * hz)
							local l = math.sqrt(px * px + py * py + pz * pz)
							nx, ny, nz = px / l, py / l, pz / l
						end
					elseif name == "Ball" then
						local a, b, q = dx * dx + dy * dy + dz * dz, ox * dx + oy * dy + oz * dz, ox * ox + oy * oy + oz * oz - hx * hx
						local D = b * b - a * q
						if D < 0 then t1 = -1 else t0 = (-b - math.sqrt(D)) / a; nx, ny, nz = (ox + dx * t0) / hx, (oy + dy * t0) / hx, (oz + dz * t0) / hx end
					else
						cut(1, 0, 0, hx); cut(-1, 0, 0, hx)
						if name == "Cylinder" then
							local a, b, q = dy * dy + dz * dz, oy * dy + oz * dz, oy * oy + oz * oz - hy * hy
							local D = b * b - a * q
							if D < 0 or a < 1e-9 then t1 = -1 else
								local t = (-b - math.sqrt(D)) / a
								t1 = math.min(t1, (-b + math.sqrt(D)) / a)
								if t > t0 then t0, nx, ny, nz = t, 0, (oy + dy * t) / hy, (oz + dz * t) / hy end
							end
						else
							cut(0, 1, 0, hy); cut(0, -1, 0, hy); cut(0, 0, 1, hz); cut(0, 0, -1, hz)
							if name == "corner" then
								local l, q = math.sqrt(hy * hy + hx * hx), math.sqrt(hy * hy + hz * hz)
								cut(-hy / l, hx / l, 0, 0)
								cut(0, hz / q, hy / q, 0)
							end
							if name == "wedge" then
								local l = math.sqrt(hy * hy + hz * hz)
								cut(0, hz / l, -hy / l, 0)
							end
						end
					end
					if t1 > t0 and t0 > 0.05 then
						local shade = neon and 1.15 or 0.45 + 0.55 * math.max(0, nx * sun.X + ny * sun.Y + nz * sun.Z)
						local i = y * W + x + 1
						hits[i] = hits[i] or {}
						local alpha = 1 - tr
						if field then
							shade = 1.1
							alpha *= (1 - math.min(1, math.abs(nx * dx + ny * dy + nz * dz) / math.sqrt(dx * dx + dy * dy + dz * dz))) ^ 2.5
						end
						table.insert(hits[i], { t0, c.R * shade, c.G * shade, c.B * shade, alpha })
					end
				end
			end
		end
	end
	return hits
end
local function save(name, frames)
	-- несколько кадров друг под другом
	local rows = {}
	for _, hits in frames do
		for y = 0, H - 1 do
			local row = table.create(W * 3)
			for x = 0, W - 1 do
				local r, g, b, left = 0, 0, 0, 1
				local l = hits[y * W + x + 1]
				if l then
					table.sort(l, function(p, q) return p[1] < q[1] end)
					for _, e in l do
						local a = e[5] * left
						r += e[2] * a; g += e[3] * a; b += e[4] * a; left -= a
						if left < 0.02 then break end
					end
				end
				r += 0.36 * left; g += 0.5 * left; b += 0.6 * left
				for _, v in { r, g, b } do table.insert(row, string.char(math.clamp(math.floor(v * 255), 0, 255))) end
			end
			table.insert(rows, "\0" .. table.concat(row))
		end
	end
	png(OUT .. "/" .. name .. ".png", W, H * #frames, table.concat(rows))
	print("saved", name)
end

local base = V3.new(0, 1000, 0)
local floor = E.env.Instance.new("Part")
floor.Size, floor.CFrame, floor.Color = V3.new(90, 1, 90), CF.new(0, 999.5, 0), E.env.Color3.fromHex("8C7B5A")
local rig, skin
local char
if E.body then
	E.player:LoadCharacter()
	char = E.player.Character
	local R, L = "2E63C8", "3A3F4A"
	for _, p in char:GetChildren() do if p:IsA("BasePart") then local n = p.Name; p.Color = E.env.Color3.fromHex((n:find("Leg") or n:find("Foot") or n == "LowerTorso") and L or n:find("UpperTorso") and R or "E3B58F") end end
	-- лицо, чтобы видеть, куда смотрит
	local f = E.env.Instance.new("Part"); f.Name, f.Size, f.Color = "Face", V3.new(0.8, 0.2, 0.1), E.env.Color3.new(); f.Parent = char
	local w = E.env.Instance.new("Weld"); w.Part0, w.Part1, w.C0, w.C1 = char.Head, f, CF.new(0, 0.1, -0.6), CF.new(0, 0, 0); w.Parent = f
end
local function scene()
	local list = { floor }
	for _, p in rig.parts do table.insert(list, p) end
	for _, p in skin and skin.parts or {} do table.insert(list, p) end
	local plots = game.Workspace:FindFirstChild("Plots")
	for _, p in plots and plots:GetDescendants() or {} do if p:IsA("BasePart") then table.insert(list, p) end end
	for _, p in game.Workspace.Fx:GetDescendants() do if p:IsA("BasePart") then table.insert(list, p) end end
	return list
end
local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
local function tick(dt)
	E.now += dt
	local due = {}
	for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
	for _, q in due do coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n)) end
	local cfs = rig:step(E.now < Fx.stopUntil and 0 or dt, feet, 0)
	for i, p in rig.parts do p.CFrame = cfs[i] end
	if skin then Fx.Avatar.place(skin, rig.frames, feet * CF.new(0, rig.lift or 0, 0)) end
	Fx.step(dt)
	E.stepTweens()
end
local function fresh()
	rig = Rig.new(hero.look, Heroes.Elements[hero.element], BOSS or 1)
	rig.model.Parent = game.Workspace
	if char then
		rig:setBare()
		skin = Fx.Avatar.clone(char)
		rig.realBody = function() return Fx.Avatar.body(skin) end
		rig.onHide = function(joint, on) Fx.Avatar.hide(skin, joint, on) end
		rig.onGone = function(gone) Fx.Avatar.vanish(skin, gone) end
	end
	tick(0.01)
end

fresh()
print("parts", #rig.parts)
-- scene [часть] [частей]: катсцена так, как её видит игрок (без экрана: названия, полос и вспышек тут нет)
if process.args[3] == "scene" then
	local i = #hero.skills
	local wind, cam = Shapes.delay(hero.skills[i].kind), game.Workspace.CurrentCamera
	Fx.Scene.play({ hero = hero, i = i, wind = wind, ch = char })
	local M = wind
	local want = hero.skills[i].kind == "moonfall" and { 0.15, M + 0.08, M + 0.75, M + 1.45, M + 1.95, M + 2.65, M + 2.8, M + 3.2, M + 3.5, M + 3.9, M + 4.4, M + 5, M + 5.8, M + 6.4, M + 6.7, M + 7.1, M + 7.5, M + 8.2, M + 8.8 } or { 0.12, 0.7, wind * 0.42, wind * 0.6, wind * 0.86, wind * 0.97, wind + 0.07, wind + 0.3, wind + 0.75, wind + 1.35 }
	local part, parts, t0 = tonumber(process.args[4]) or 1, tonumber(process.args[5]) or 1, E.now
	for n, at in want do
		while E.now - t0 < at do tick(1 / 60) end
		if (n - 1) % parts ~= part - 1 then continue end
		local list = {}
		for _, f in { game.Workspace.Stage, game.Workspace.Fx } do for _, q in f:GetDescendants() do if q:IsA("BasePart") then table.insert(list, q) end end end
		local cf = cam.CFrame
		save(string.format("%s_scene%02d", HERO, n), { render(list, cf.Position, cf.Position + cf.LookVector * 10, cam.FieldOfView) })
	end
	for e in E.errors do print("ERR", e) end
	return
end
if process.args[3] == "model" or not process.args[3] then
	save(HERO .. "_model", { render(scene(), V3.new(3.5, 1005, -9), V3.new(0, 1003.2, 0)), render(scene(), V3.new(-4, 1005, 9), V3.new(0, 1003.2, 0)) })
end
local origin = base + V3.new(0, 1.5, 0)
for i, sk in hero.skills do
	if process.args[3] and process.args[3] ~= tostring(i) then continue end
	fresh()
	local shapes = Shapes.make(sk.kind, sk.radius, origin, origin + V3.new(0, 0, -12), E.Random.new(3), sk.len, sk)
	if BOSS and sk.kind == "crescent" then shapes = { Shapes.make("crescent", 6.5, origin, origin + V3.new(0, 0, -12), nil, 60)[1] }; shapes[1].r = 6.5 end
	if BOSS and sk.kind == "cross" then shapes = Shapes.make("cross", 9, origin, origin + V3.new(0, 0, -16), nil, 26) end
	local wind = Shapes.delay(sk.kind)
	-- полумесяц: ряд блоков на пути. Сервер ломает их через t фигуры, здесь это делает таймер (плюс 0.03 с на сеть)
	local old = game.Workspace:FindFirstChild("Plots")
	if old then old:Destroy() end
	E.floorY = 1000
	if sk.kind == "crescent" and not BOSS then
		E.floorY = 1004 -- эффекты ищут пол лучом: здесь это верх блоков
		local plots = E.env.Instance.new("Folder"); plots.Name = "Plots"; plots.Parent = game.Workspace
		local plot = E.env.Instance.new("Folder"); plot.Name = "Test"; plot.Parent = plots
		local blocks = E.env.Instance.new("Folder"); blocks.Name = "Blocks"; blocks.Parent = plot
		local hit = {}
		for z = -6, -30, -4 do
			for _, x in { -4, 0, 4 } do
				local b = E.env.Instance.new("Part")
				b.Size, b.CFrame, b.Color = V3.new(4, 4, 4), CF.new(x, 1002, z), E.env.Color3.fromHex(z % 8 == 2 and "A68A5B" or "93774C")
				b.Parent = blocks
				if Shapes.hits(shapes, b.CFrame.Position, 1, false) then table.insert(hit, b) end
			end
		end
		E.task.delay(wind + (shapes[1].t or 0) + 0.03, function() for _, b in hit do b:Destroy() end end)
	end
	if Shapes.Anim[sk.kind] ~= "stretch" then Fx.blade(rig, sk.kind, shapes, wind, hero.id, "w" .. i) else Fx.stretch(rig, hero.look, sk.kind, shapes[1], wind) end
	E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, hero.id, "s" .. i, true)
	local t0, frames, most = E.now, {}, 0
	-- у льда и демона свои важные моменты
	local TIMES = { seedling = { wind * 0.8, wind + 0.25, wind + 0.85, wind + 1.45, wind + 2.65, wind + 3.25, wind + 3.85 }, harbor = { 0.25, 0.5, 0.85, wind + 0.06, wind + 0.24, wind + 0.55, wind + 1.1 }, pips = { wind * 0.7, wind + 0.35, wind + 1.0, wind + 1.8, wind + 2.33, wind + 2.7 }, bubbles = { wind * 0.8, wind + 0.3, wind + 0.65, wind + 1.0 }, cloud = { wind * 0.95, wind + 0.4, wind + 0.88, wind + 1.6, wind + 2.3 }, skyfall = { wind * 0.6, wind + 0.55, wind + 1.05, wind + 1.6, wind + 2.6 }, lunge = { wind * 0.9, wind + 0.1, wind + 0.45, wind + 0.56 }, spikes = { wind * 0.9, wind + 0.12, wind + 0.35, wind + 0.75 }, wail = { wind * 0.55, wind * 0.95, wind + 0.35, wind + 1.0, wind + 1.6 } }
	local eye, look = V3.new(15, 1011, 9), V3.new(0, 1002.5, -9)
	if sk.kind == "wail" then eye, look = V3.new(24, 1016, -42), V3.new(0, 1010, 0) end
	if sk.kind == "cloud" then eye, look = V3.new(22, 1016, 20), V3.new(0, 1007, -12) end
	if sk.kind == "skyfall" then eye, look = V3.new(28, 1018, 26), V3.new(0, 1004, 0) end
	if sk.kind == "bubbles" then eye, look = V3.new(18, 1012, 10), V3.new(0, 1003, -14) end
	if sk.kind == "spikes" then eye, look = V3.new(17, 1013, -17), V3.new(0, 1002, 0) end
	if sk.kind == "seedling" then eye, look = V3.new(22, 1014, 8), V3.new(0, 1003, -12) end
	if sk.kind == "harbor" then eye, look = V3.new(-17, 1013, -21), V3.new(0, 1003, -6) end
	if sk.kind == "pips" then eye, look = V3.new(11, 1008, -19), V3.new(0, 1002.5, -5) end
	if sk.kind == "bonfire" then eye, look = V3.new(17, 1011, 6), V3.new(0, 1003.5, -6) end
	if sk.kind == "crescent" then eye, look = V3.new(13, 1019, 11), V3.new(0, 1003, -13) end
	if sk.kind == "cyclone" then eye, look = V3.new(19, 1012, 15), V3.new(0, 1003.5, 0) end
	if sk.kind == "suns" then eye, look = V3.new(9, 1014, 24), V3.new(0, 1005, -7) end
	local hit = Shapes.FlipUp + Shapes.FlipDown
	TIMES.bonfire = { wind * 0.8, wind + 0.22, wind + 0.5, wind + hit + 0.03, wind + hit + 0.3, wind + hit + 1.8, wind + hit + 4.6 }
	TIMES.cyclone = { 0.3, wind + 0.3, wind + 1.2, wind + 2.4, wind + 3.07, wind + 3.45 }
	TIMES.suns = { 0.5, wind + 0.3, wind + 0.55, wind + 0.88, wind + 1.4, wind + 1.86, wind + 2.9 }
	if sk.kind == "slag" then eye, look = V3.new(15, 1009, 4), V3.new(0, 1002.5, -8) end
	if sk.kind == "crawl" then eye, look = V3.new(14, 1011, 9), V3.new(0, 1001.5, -7) end
	if sk.kind == "rain" then eye, look = V3.new(24, 1020, 20), V3.new(0, 1007, -9) end
	if sk.kind == "forge" then eye, look = V3.new(26, 1014, 14), V3.new(0, 1008, -5) end
	TIMES.slag = { wind * 0.5, wind * 0.85, wind + 0.15, wind + shapes[1].t + 0.05, wind + shapes[1].t + 0.25, wind + 1.6, wind + 3.4 }
	TIMES.crawl = { wind * 0.8, wind + 0.35, wind + 1.2, wind + 2.6, wind + 3.68, wind + 3.95, wind + 4.4 }
	TIMES.rain = { wind * 0.9, wind + 0.4, wind + 0.95, wind + 1.6, wind + 2.2, wind + 2.72, wind + 3.4 }
	TIMES.forge = { wind * 0.35, wind * 0.6, wind * 0.85, wind * 0.96, wind + 0.06, wind + 0.3, wind + 0.8, wind + 2.5 }
	TIMES.crescent = { wind * 0.45, wind - 0.04, wind + 0.06, wind + 0.13, wind + 0.24, wind + 0.42, wind + 0.95 }
	TIMES.cross = { wind * 0.5, wind - 0.02, wind + 0.06, wind + 0.18, wind + 0.47, wind + 0.75 }
	if sk.kind == "needles" then eye, look = V3.new(15, 1010, 9), V3.new(0, 1004, -7) end
	if sk.kind == "shoal" then eye, look = V3.new(19, 1011, 8), V3.new(0, 1004.5, -7) end
	if sk.kind == "skerry" then eye, look = V3.new(16, 1012, -19), V3.new(0, 1006.5, 0) end
	if sk.kind == "moonfall" then eye, look = V3.new(34, 1024, 24), V3.new(0, 1010, -10) end
	TIMES.needles = { wind * 0.3, wind * 0.9, wind + 0.08, wind + 0.4, wind + 0.75, wind + 1.05, wind + 1.5, wind + 1.95, wind + 2.15, wind + 2.6 }
	TIMES.shoal = { wind * 0.8, wind + 0.1, wind + 0.35, wind + 0.7, wind + 0.95, wind + 1.13, wind + 1.35, wind + 2 }
	TIMES.skerry = { wind * 0.8, wind + 0.15, wind + 0.5, wind + 1.2, wind + 2.4, wind + 8.95, wind + 9.05, wind + 9.3 }
	TIMES.moonfall = { wind * 0.8, wind + 0.12, wind + 0.75, wind + 2, wind + 2.9, wind + 3.5, wind + 4.4, wind + 5.8, wind + 6.45, wind + 6.65, wind + 6.95, wind + 7.8 }
	-- пятый аргумент film: 15 кадров в секунду, шестой и седьмой: какая часть из скольки (чтобы рисовать параллельно)
	if process.args[5] == "film" then
		local list, part, parts = {}, tonumber(process.args[6]) or 1, tonumber(process.args[7]) or 1
		local t1 = TIMES[sk.kind][#TIMES[sk.kind]] + 0.8
		for f = 0, math.floor(t1 * 15) do table.insert(list, f / 15) end
		local a, b = math.floor(#list * (part - 1) / parts) + 1, math.floor(#list * part / parts)
		TIMES[sk.kind] = table.move(list, a, b, 1, {})
		OUT ..= string.format("/film%d_%02d", i, part); fs.writeDir(OUT)
	end
	for _, at in TIMES[sk.kind] or { wind * 0.9, wind + 0.09, wind + 0.17, wind + 0.32 } do
		while E.now - t0 < at do
			if (sk.kind == "cross" or sk.kind == "lunge") and E.now - t0 > wind - 0.1 and E.now - t0 < wind + 0.02 then feet += V3.new(0, 0, -0.9) end
			-- герой-лужа ползёт вперёд
			if sk.kind == "crawl" and E.now - t0 > wind and E.now - t0 < wind + 3 then feet += V3.new(0, 0, -0.12) end
			tick(1 / 60)
			local seen = 0; for _, q in game.Workspace.Fx:GetChildren() do if q.Transparency < 0.98 then seen += 1 end end
			most = math.max(most, seen)
		end
		table.insert(frames, render(scene(), eye + V3.new(8, 8, 6) * (BOSS and 1 or 0), look, 50))
	end
	save(HERO .. (BOSS and "_boss" or "_skill") .. i, frames)
	for _ = 1, 150 do tick(1 / 60) end
	print("skill", i, "most visible fx parts", most, "left after 2.5 s", #game.Workspace.Fx:GetChildren())
	feet = CF.lookAt(base, base + V3.new(0, 0, -1))
	rig:destroy()
end
for e in E.errors do print("ERR", e) end
