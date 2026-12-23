-- Записывает скилл или катсцену героя для рисования: lune run tests/film.luau Герой файл.bin что [от] [до]
-- что: 1..4 (скилл в шахте, камера за спиной игрока), scene (катсцена), model (герой со всех сторон),
-- sheet (восемь видов: стойка, лицо, портрет из меню, бег), jab (удары по блоку, ЛКМ: стоит, потом бежит), life (прыжок, боль, выход, победа). Вместо героя можно назвать модель (ИмяMesh), которой в Heroes ещё нет.
-- Рисует и собирает видео tools/film.py. Настройки через окружение: SKIN=1 (скин игрока R15), SKIN=6 (R6), NOMESH=1 (запасное тело), PICK=1 (с киркой), TOUCH=1 (телефон), FPS, EYE=side|show|front|close|tight|far (камера),
-- VIEW=1280x720. В отличие от shot.luau тут видны частицы, ленты, свечение, цвет экрана и интерфейс.
local fs, process, serde, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local badOnce
local E = require("./env")
E.touch = process.env.TOUCH ~= nil
if process.env.SKIN then E.body = process.env.SKIN == "6" and E.r6 or E.r15 end
local HERO, OUT, WHAT = process.args[1], process.args[2], process.args[3]
local T0, T1 = tonumber(process.args[4]), tonumber(process.args[5])
local FPS = tonumber(process.env.FPS or 30)
local game = E.load(process.env.PLACE or "DigForHeroes.rbxl")

-- ЧАСТИЦЫ: своя маленькая имитация
local rng = E.Random.new(5)
local bits, emitters = {}, {}
local function spawnBit(e)
	local p = e.Parent
	if not p then return end
	local cf = p:IsA("Attachment") and p.Parent.CFrame * p.CFrame or p.CFrame
	local s = p:IsA("BasePart") and p.Size or E.env.Vector3.zero
	local sp, life = e.Speed, e.Lifetime
	local dir = rng:NextUnitVector()
	if e.SpreadAngle.X < 100 then
		local a = math.rad(e.SpreadAngle.X)
		dir = (cf * E.CF.Angles(rng:NextNumber(-a, a), 0, rng:NextNumber(-a, a))).UpVector
	end
	table.insert(bits, { e = e, sq = e.Size.Keypoints, tq = e.Transparency.Keypoints, cq = e.Color.Keypoints, em = e.LightEmission, soft = e.Texture:find("smoke") and 1 or 0,
		p = (cf * E.CF.new(s.X * rng:NextNumber(-0.5, 0.5), s.Y * rng:NextNumber(-0.5, 0.5), s.Z * rng:NextNumber(-0.5, 0.5))).Position,
		v = dir * rng:NextNumber(sp.Min, sp.Max), acc = e.Acceleration, drag = e.Drag, t = 0, life = rng:NextNumber(life.Min, life.Max) })
end
E.emit = function(e, n) for _ = 1, n do spawnBit(e) end end
local function seq(k, t)
	for i = 1, #k - 1 do
		if t <= k[i + 1].Time then
			local a, b = k[i], k[i + 1]
			local u = (t - a.Time) / math.max(1e-4, b.Time - a.Time)
			if typeof(a.Value) == "number" then return a.Value + (b.Value - a.Value) * u end
			return a.Value:Lerp(b.Value, u)
		end
	end
	return k[#k].Value
end

-- собираем только нужную модель: остальные в кадр не попадут, а времени берут много
do
	local Sh = game.ReplicatedStorage.Shared
	local Kit, List = E.req(Sh.MeshKit), E.req(Sh.Heroes)
	local h = List.ById[HERO]
	local want = h and h.look.mesh or HERO
	local load = Kit.load
	local EFFECTS = { FxForms = true, FxWater = true, FxGarden = true, FxRubber = true, FxInk = true, FxFire = true, FxMagma = true, FxVoid = true, FxQuake = true, HaymakerMesh = HERO == "Bozzo", SnapperMesh = HERO == "Bramble", HarborMesh = HERO == "Bramble", WraithMesh = HERO == "Skarn", ThunderMesh = HERO == "Tilda", [process.env.KIT or "-"] = true }
	Kit.load = function(name, ...) if EFFECTS[name] or name == want or name:lower() == want:lower() .. "mesh" then return load(name, ...) end end
end
E.join()
E.camFixed = true
local V3, CF, C3 = E.env.Vector3, E.CF, E.env.Color3
local S = game.ReplicatedStorage.Shared
local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
if process.env.NOPIC then for k in E.req(S.Textures).Lib do E.req(S.Textures).Lib[k] = "" end end -- без картинок: видно одни формы
E.req(S.Balance)
local ws = game.Workspace
local cam = ws.CurrentCamera
cam.CFrame, cam.FieldOfView = CF.new(0, 1010, 20), 70
local VW, VH = 1280, 720
if process.env.VIEW then local a, b = process.env.VIEW:match("(%d+)x(%d+)"); VW, VH = tonumber(a), tonumber(b) end
cam.ViewportSize = roblox.Vector2.new(VW, VH)
E.floorY = 1000

-- ЗЕМЛЯ: блоки по 6 студов, как на делянке. Удары их ломают
local EYE = process.env.EYE
local bodySide
local CELL, GRID = 6, 7
local cells, ground = {}, E.env.Instance.new("Folder")
local function colOf(p) return math.floor(p.X / CELL + 0.5), math.floor((p.Z + 9) / CELL + 0.5) end
local function buildGround()
	for x = -GRID, GRID do
		cells[x] = {}
		for z = -GRID, GRID do
			cells[x][z] = { top = 0 }
			for y = 0, 3 do
				local b = E.env.Instance.new("Part")
				b.Size = V3.new(1, 1, 1) * CELL * 0.985
				b.CFrame = CF.new(x * CELL, 1000 - CELL * (y + 0.5), z * CELL - 9)
				local c = C3.fromHex(y == 0 and "D8BE86" or y == 1 and "B5925E" or "8E6F4B")
				b.Color = c:Lerp(C3.new(), 0.05 + 0.09 * ((x * 7 + z * 13 + y * 5) % 3))
				b.Parent = ground
				cells[x][z][y] = b
			end
		end
	end
	E.floorAt = function(o)
		local x, z = colOf(o)
		local c = cells[x] and cells[x][z]
		return 1000 - CELL * (c and c.top or 0)
	end
end
-- сколько слоёв можно сломать: глубже камера уходит в яму вслед за героем и ничего не видно
local DEPTH = tonumber(process.env.DEPTH) or 1
-- какого цвета земля под эффектом: блок, а в катсцене тёмный пол
local stageFloor = E.env.Instance.new("Part")
stageFloor.Color, stageFloor.Material = C3.fromHex("22363D"), E.env.Enum.Material.Slate
E.groundPart = function(o)
	if o.Y > 4000 then return stageFloor end
	local x, z = colOf(o)
	local c = cells[x] and cells[x][z]
	return c and c[c.top] or nil
end
local function smash(shapes)
	for x, col in cells do for z, c in col do
		for y = c.top, DEPTH - 1 do
			local b = c[y]
			if b and Shapes.hits(shapes, b.CFrame.Position, 1, false) then b:Destroy(); c[y] = false else break end
		end
		while c.top < 4 and c[c.top] == false do c.top += 1 end
	end end
end

local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local hero = Heroes.ById[HERO]
if Rig.Beasts[HERO] then
	-- моб: blob imp golem crab colossus. Своя стихия: EL=имя
	hero = { look = { beast = HERO, mesh = Rig.Beasts[HERO], [HERO == "blob" and "slime" or HERO] = HERO ~= "imp" and HERO ~= "golem" or nil, hair = "horns", hc = "2A2436", skin = "6CA0D8", top = "2A2436", bot = "2A2436", acc = "FFB43B" }, element = process.env.EL or next(Heroes.Elements), skills = {} }
	Rig.loadMesh(Rig.Beasts[HERO])
end
for _, n in E.req(S.Npcs).List do if n.id == HERO then hero = { look = n.look, element = next(Heroes.Elements), skills = {} } end end
if not hero then
	assert(S:FindFirstChild(HERO), "no hero and no model named " .. HERO)
	hero = { look = { mesh = HERO, hair = "none", hc = "4A3A34", skin = "E8B48C", top = "3E6E8E", bot = "4B4640", acc = "EDB544" }, element = next(Heroes.Elements), skills = {} }
	Rig.loadMesh(HERO)
end
local char, skin, rig
if E.body then
	E.player:LoadCharacter()
	char = E.player.Character
	for _, p in char:GetChildren() do if p:IsA("BasePart") then local n = p.Name; p.Color = C3.fromHex((n:find("Leg") or n:find("Foot") or n == "LowerTorso") and "3A3F4A" or n:find("Torso") and "2E63C8" or "E3B58F") end end
end
local base = V3.new(0, 1000, 0)
local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
local SIZE = E.body and 1 or tonumber(process.env.SIZE) or hero.size or 1
if WHAT ~= "scene" then
	if process.env.PICK then hero = table.clone(hero); hero.look = table.clone(hero.look); hero.look.pick = true end
	if process.env.HAT then hero = table.clone(hero); hero.look = table.clone(hero.look); hero.look.hat = true end
	rig = Rig.new(hero.look, Heroes.Elements[hero.element], SIZE)
	rig.model.Parent = ws
	if char then
		rig:setBare()
		skin = Fx.Avatar.clone(char)
		rig.reach = Fx.Avatar.reach(skin)
		rig.realBody = function() return Fx.Avatar.body(skin) end
		rig.onHide = function(j, on) Fx.Avatar.hide(skin, j, on) end
		rig.onGone = function(g) Fx.Avatar.vanish(skin, g) end
		rig.tone = function() return C3.fromHex("E3B58F") end
	end
end
if WHAT ~= "scene" and WHAT ~= "model" and WHAT ~= "sheet" then buildGround() end
local speed = tonumber(process.env.SPEED) or 0 -- SPEED=22: герой бежит на месте

local shake
local function tick(dt)
	E.now += dt
	local due = {}
	for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
	table.sort(due, function(a, b) return a.t < b.t end)
	for _, q in due do local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n)); if not ok then print("ERR", err, debug.traceback(q.c)) end end
	local move = E.now < Fx.stopUntil and 0 or dt
	if rig then
		local fy = E.floorAt and E.floorAt(feet.Position) or 1000
		if fy < feet.Position.Y - 0.01 then feet += V3.new(0, math.max(fy - feet.Position.Y, -45 * dt), 0) end
		local cfs = rig:step(move, feet, speed)
		for i, p in rig.parts do p.CFrame = cfs[i] end
		if skin then Fx.Avatar.place(skin, rig.frames, feet * CF.new(0, rig.lift or 0, 0)) end
	end
	shake = Fx.step(move)
	E.stepTweens()
end

-- ЗАПИСЬ КАДРА
local KIND = { Block = 0, Ball = 1, Cylinder = 2, Wedge = 3, CornerWedge = 4 }
local MAT = { Neon = 1, ForceField = 2, Glass = 3, Metal = 4, SmoothPlastic = 5, Plastic = 5, Foil = 4, DiamondPlate = 4, CorrodedMetal = 4, Ice = 5, Marble = 5 }
local chunks, texts, count, busy = {}, {}, 0, {}
local buf = buffer.create(2 ^ 24)
local trails = {} -- [номер] = прошлые точки
local function record()
	count += 1
	local at = 26 * 4
	local n = { 0, 0, 0, 0, 0 }
	local function w(...) for _, v in { ... } do buffer.writef32(buf, at, v); at += 4 end end
	local view = shake and cam.CFrame * shake or cam.CFrame
	local eye = view.Position
	local all, lamps, ems, trs = {}, {}, {}, {}
	local BLACK = process.env.BLACK ~= nil -- только герой, чёрным силуэтом: поза должна читаться без красок и эффектов
	local roots = BLACK and {} or { ws.Fx }
	if BLACK then elseif ws:FindFirstChild("Stage") then table.insert(roots, ws.Stage) end
	if rig then table.insert(roots, rig.model) end
	if skin then table.insert(roots, skin.model) end
	if cells[0] and not BLACK then table.insert(roots, ground) end
	local marks = {}
	for _, r in roots do
		for _, p in r:GetDescendants() do
			local c = p.ClassName
			if c == "Part" or c == "WedgePart" or c == "CornerWedgePart" then table.insert(all, p)
			elseif c == "MeshPart" then table.insert(all, p)
			elseif c == "PointLight" then table.insert(lamps, p)
			elseif c == "ParticleEmitter" then table.insert(ems, p)
			elseif c == "Trail" then table.insert(trs, p)
			elseif c == "Highlight" and p.Enabled and p.Adornee then for _, q in p.Adornee:GetDescendants() do if q:IsA("BasePart") then marks[E.idOf(q)] = p end end end
		end
	end
	for _, m in ws.Fx:GetChildren() do if m.ClassName == "Highlight" and m.Enabled and m.Adornee then for _, q in m.Adornee:GetDescendants() do if q:IsA("BasePart") then marks[E.idOf(q)] = m end end end end
	for _, p in all do
		local tr = p.Transparency
		if tr < 0.985 then
			local cl = p.ClassName
			local egg = cl == "Part" and p:FindFirstChildOfClass("SpecialMesh")
			local mesh = cl == "MeshPart" and p:GetAttribute("Mesh")
			local k = mesh and 9 + mesh or cl == "WedgePart" and 3 or cl == "CornerWedgePart" and 4 or egg and 1 or KIND[p.Shape.Name] or 0
			local cf, sz, col, mat = p.CFrame, p.Size, p.Color, MAT[p.Material.Name] or 0
			if next(marks) then local h = marks[E.idOf(p)]; if h then col, mat = h.FillColor:Lerp(col, h.FillTransparency), h.FillTransparency < 0.5 and 5.5 or mat end end
			if BLACK then col, mat = C3.new(), 0 end
			if mat == 5.5 then mat = 0; if col.R + col.G + col.B > 1 then mat = 1 end end
			local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
			w(k, mat, x, y, z, a, b, c, d, e, f, g, h, i, sz.X, sz.Y, sz.Z, col.R, col.G, col.B, 1 - tr)
			n[1] += 1
		end
	end
	if BLACK then lamps, ems, trs, bits = {}, {}, {}, {} end
	-- частицы
	local dt = 1 / FPS
	for _, e in ems do
		if e.Enabled and e.Rate > 0 then
			local id = E.idOf(e)
			emitters[id] = (emitters[id] or 0) + e.Rate * dt
			while emitters[id] >= 1 do emitters[id] -= 1; spawnBit(e) end
		end
	end
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		if b.t >= b.life then bits[i] = bits[#bits]; bits[#bits] = nil; continue end
		b.v = b.v * 2 ^ (-b.drag * dt) + b.acc * dt
		b.p += b.v * dt
		local k = b.t / b.life
		local s, tr, c = seq(b.sq, k), seq(b.tq, k), seq(b.cq, k)
		w(b.p.X, b.p.Y, b.p.Z, s, c.R, c.G, c.B, 1 - tr, b.em, b.soft)
		n[2] += 1
	end
	-- ленты
	local alive = {}
	for _, t in trs do
		local id = E.idOf(t)
		alive[id] = true
		local h = trails[id] or {}
		trails[id] = h
		local a0, a1 = t.Attachment0, t.Attachment1
		if a0 and a1 and a0.Parent and t.Enabled ~= false then
			table.insert(h, 1, { E.now, (a0.Parent.CFrame * a0.CFrame).Position, (a1.Parent.CFrame * a1.CFrame).Position })
		end
		while h[1] and E.now - h[#h][1] > t.Lifetime do table.remove(h) end
		local cq, tq = t.Color.Keypoints, t.Transparency.Keypoints
		for i = 1, #h - 1 do
			local k0, k1 = (E.now - h[i][1]) / t.Lifetime, (E.now - h[i + 1][1]) / t.Lifetime
			local c = seq(cq, k0)
			local p, q, r, s = h[i][2], h[i][3], h[i + 1][3], h[i + 1][2]
			w(p.X, p.Y, p.Z, q.X, q.Y, q.Z, r.X, r.Y, r.Z, s.X, s.Y, s.Z, c.R, c.G, c.B, 1 - seq(tq, k0), 1 - seq(tq, k1))
			n[3] += 1
		end
	end
	for id in trails do if not alive[id] then trails[id] = nil end end
	for _, l in lamps do
		local p = l.Parent
		if l.Brightness > 0.02 and p and p:IsA("BasePart") and (p.CFrame.Position - eye).Magnitude < 160 and n[4] < 24 then
			local q, c = p.CFrame.Position, l.Color
			w(q.X, q.Y, q.Z, c.R, c.G, c.B, l.Range, l.Brightness)
			n[4] += 1
		end
	end
	-- интерфейс эффектов
	local AX = { [0] = 1, [90] = 2, [180] = 3, [270] = 4 }
	local function gui(o, f, pw, ph, scale)
		if not o:IsA("GuiObject") or not o.Visible then return end
		local us = o:FindFirstChildOfClass("UIScale")
		local sc = scale * (us and us.Scale or 1)
		local P, Z, A = o.Position, o.Size, o.AnchorPoint
		local sw, sh = (Z.X.Scale * pw + Z.X.Offset * scale) * (us and us.Scale or 1), (Z.Y.Scale * ph + Z.Y.Offset * scale) * (us and us.Scale or 1)
		local cx, cy = P.X.Scale * pw + P.X.Offset * scale + (0.5 - A.X) * sw, P.Y.Scale * ph + P.Y.Offset * scale + (0.5 - A.Y) * sh
		local a = math.rad(o.Rotation)
		local co, si = math.cos(a), math.sin(a)
		-- точка внутри элемента -> экран
		local function map(x, y) x -= sw / 2; y -= sh / 2; return f(cx + x * co - y * si, cy + x * si + y * co) end
		if o.BackgroundTransparency < 0.99 and sw > 0.05 and sh > 0.05 then
			local g = o:FindFirstChildOfClass("UIGradient")
			local a0, a1, ax = 1 - o.BackgroundTransparency, 1 - o.BackgroundTransparency, 0
			if g then local k = g.Transparency.Keypoints; ax = AX[g.Rotation % 360] or 0; a0 *= 1 - k[1].Value; a1 *= 1 - k[#k].Value end
			local c = o.BackgroundColor3
			for _, v in { { 0, 0 }, { sw, 0 }, { sw, sh }, { 0, sh } } do local x, y = map(v[1], v[2]); w(x, y) end
			w(c.R, c.G, c.B, a0, a1, ax)
			n[5] += 1
		end
		if (o.ClassName == "TextLabel" or o.ClassName == "TextButton") and o.Text ~= "" and o.TextTransparency < 0.98 then
			local x, y = map(sw / 2, sh / 2)
			local x2, y2 = map(sw, sh / 2)
			local g = o:FindFirstChildOfClass("UIGradient")
			local c1, c2 = o.TextColor3, o.TextColor3
			if g then c1, c2 = g.Color.Keypoints[1].Value, g.Color.Keypoints[#g.Color.Keypoints].Value end
			local st = o:FindFirstChildOfClass("UIStroke")
			table.insert(texts, { f = count - 1, s = o.Text, n = o.MaxVisibleGraphemes, x = x, y = y, w = sw, h = sh, a = math.deg(math.atan2(y2 - y, x2 - x)), t = 1 - o.TextTransparency, font = o.Font.Name, fit = o.TextScaled, size = o.TextSize,
				c1 = { c1.R, c1.G, c1.B }, c2 = { c2.R, c2.G, c2.B }, st = st and { st.Color.R, st.Color.G, st.Color.B, st.Thickness } or nil })
		end
		local kids = {}
		for i, k in o:GetChildren() do if k:IsA("GuiObject") then table.insert(kids, { k, k.ZIndex, i }) end end
		table.sort(kids, function(p, q) return p[2] < q[2] or p[2] == q[2] and p[3] < q[3] end)
		for _, k in kids do gui(k[1], map, sw, sh, sc) end
	end
	local pg = E.player:FindFirstChild("PlayerGui")
	local screens = {}
	for _, g in pg and not BLACK and pg:GetChildren() or {} do if g.ClassName == "ScreenGui" and g.Enabled then table.insert(screens, g) end end
	table.sort(screens, function(a, b) return a.DisplayOrder < b.DisplayOrder end)
	for _, g in screens do
		local kids = {}
		for i, k in g:GetChildren() do if k:IsA("GuiObject") then table.insert(kids, { k, k.ZIndex, i }) end end
		table.sort(kids, function(p, q) return p[2] < q[2] or p[2] == q[2] and p[3] < q[3] end)
		for _, k in kids do gui(k[1], function(x, y) return x, y end, VW, VH, 1) end
	end
	-- цвет экрана
	local b, c, s, tint = 0, 0, 0, C3.new(1, 1, 1)
	for _, e in BLACK and {} or game:GetService("Lighting"):GetChildren() do
		if e.ClassName == "ColorCorrectionEffect" and e.Enabled then
			b += e.Brightness; c += e.Contrast; s += e.Saturation; tint = C3.new(tint.R * e.TintColor.R, tint.G * e.TintColor.G, tint.B * e.TintColor.B)
		end
	end
	s = math.max(-1, s)
	local stop = at
	at = 0
	local R, U, L = view.RightVector, view.UpVector, view.LookVector
	w(70, n[1], n[2], n[3], n[4], n[5], eye.X, eye.Y, eye.Z, R.X, R.Y, R.Z, U.X, U.Y, U.Z, L.X, L.Y, L.Z, cam.FieldOfView, Fx.glow, b, c, s, tint.R, tint.G, tint.B)
	-- сколько деталей именно у эффектов
	local fx = 0
	for _, p in ws.Fx:GetDescendants() do
		if p:IsA("BasePart") then
			local q, z = p.CFrame.Position, p.Size
			local x = q.X + q.Y + q.Z + z.X + z.Y + z.Z + p.CFrame.LookVector.X
			if x ~= x and not badOnce then badOnce = true; print("ERR nan part", E.now, p.ClassName, p.Name, tostring(p.Color), tostring(z), tostring(p.CFrame)) end
		end
	end
	for _, p in ws.Fx:GetChildren() do if p:IsA("BasePart") and p.Transparency < 0.985 then fx += 1 end end
	table.insert(busy, fx)
	peakFx, peakBits = math.max(peakFx or 0, fx), math.max(peakBits or 0, n[2])
	table.insert(chunks, buffer.readstring(buf, 0, stop))
	return n
end

local most, mostP = 0, 0
local function run(from, till, each)
	local t0, nextAt = E.now, from
	while E.now - t0 < till do
		tick(1 / 60)
		if each then each(E.now - t0) end
		if E.now - t0 >= nextAt - 1e-6 then
			nextAt += 1 / FPS
			local n = record()
			most, mostP = math.max(most, n[1]), math.max(mostP, n[2])
		end
	end
end
if process.env.KIT then
	-- KIT=ThunderMesh: существо со своими суставами (дух, туча) в покое, со всех сторон
	local Kit, Data = E.req(S.MeshKit), E.req(S[process.env.KIT])
	Kit.load(process.env.KIT, Data)
	local at = { torso = V3.new(0, 0, 0) }
	for _ = 1, 4 do for _, f in Data.build.follow do if at[f.of] then at[f.name] = at[f.of] + f.at end end end
	rig.model.Parent = nil
	local lo, hi = math.huge, -math.huge
	for _, k in Kit.kits[process.env.KIT] do
		local y = (at[k.joint] + k.at).Y
		lo, hi = math.min(lo, y - k.size.Y / 2), math.max(hi, y + k.size.Y / 2)
	end
	local far, mid = math.max(12, (hi - lo) * 2.1), (hi + lo) / 2
	for _, k in Kit.kits[process.env.KIT] do
		local p = k.part:Clone()
		p.Material = k.finish == "matte" and E.env.Enum.Material.SmoothPlastic or E.env.Enum.Material.Neon
		p.Size, p.CFrame, p.Parent = k.size, CF.new(V3.new(80, 1005 - mid, 0) + at[k.joint] + k.at), Fx.folder
	end
	cam.FieldOfView = 36
	run(0, 1, function(t)
		local a = t * math.pi * 2
		cam.CFrame = CF.lookAt(V3.new(80 + math.sin(a) * far, 1005.5, -math.cos(a) * far), V3.new(80, 1005, 0))
	end)
elseif WHAT == "model" or WHAT == "sheet" then
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color = V3.new(60, 1, 60), CF.new(0, 999.5, 0), C3.fromHex("6F7F88"); fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 36
	for _ = 1, 60 do tick(1 / 60) end
	local k = SIZE
	if WHAT == "sheet" then
		-- вид: откуда, куда, угол камеры, скорость героя. Портрет: та же камера, что в Ui.luau
		local dt = 1 / 60
		for _, v in {
			{ V3.new(-4.4, 4.6, -12.2), V3.new(0, 2.9, 0), 36, 0 }, { V3.new(0, 3.4, -13), V3.new(0, 2.9, 0), 36, 0 },
			{ V3.new(13, 3.6, 0), V3.new(0, 2.9, 0), 36, 0 }, { V3.new(3.6, 4.6, 12.4), V3.new(0, 2.9, 0), 36, 0 },
			{ V3.new(-1.2, 4.9, -6), V3.new(0, 4.5, 0), 26, 0 }, { V3.new(2.2, 5.2, -8.2), V3.new(0, 4.5, 0), 30, 0 },
			{ V3.new(-8, 4.2, -10), V3.new(0, 2.9, 0), 36, 22 }, { V3.new(8, 6, 10), V3.new(0, 2.9, 0), 36, 22 },
		} do
			speed = v[4]
			-- бежит по-настоящему, чтобы плащ и ленты отставали
			for _ = 1, 50 do feet += V3.new(0, 0, -speed * dt); base = feet.Position; tick(dt) end
			cam.FieldOfView = v[3]
			cam.CFrame = CF.lookAt(base + v[1] * k, base + v[2] * k)
			record()
		end
	else run(T0 or 0, T1 or 1, function(t)
		local a = -0.35 + t / (T1 or 1) * math.pi * 2
		local far = EYE == "far" and 17 or 13
		cam.CFrame = CF.lookAt(base + V3.new(math.sin(a) * far * k, 4.6 * k, -math.cos(a) * far * k), base + V3.new(0, (EYE == "far" and 4.2 or 3.3) * k, 0))
	end) end
elseif WHAT == "forms" then
	-- все формы эффектов в ряд (Shared/Fx*Mesh). ONLY=splash,bolt: только эти
	local F, names = Fx.Forms, {}
	for k in Fx.Forms.names do if process.env.ONLY and not ("," .. process.env.ONLY .. ","):find("," .. k:gsub("%d", "") .. ",", 1, true) then continue end; if not k:find("mirror") or k == "mirror1" then table.insert(names, k) end end
	table.sort(names)
	rig.model.Parent = nil
	cam.FieldOfView = 40
	run(0, 0.05, function()
		if names.done then return end
		names.done = true
		for i, n in ipairs(names) do
			local h = F.take(n, C3.fromHex(n:find("crystal") and "FFFFFF" or "9FDCFF"), n:find("cloud") and E.env.Enum.Material.SmoothPlastic or E.env.Enum.Material.SmoothPlastic, 0)
			F.put(h, CF.new(((i - 1) % 7 - 3) * 2.5, 1006.5 - (i - 1) // 7 * 2.6, 0) * CF.Angles(n:find("fern") and 1.2 or n:find("pane") and 0.9 or 0.5, 0.4, 0), V3.new(1, n:find("pane") and 0.1 or n:find("fern") and 0.03 or 1, 1))
		end
		cam.CFrame = CF.lookAt(V3.new(0, 1003.5, 24), V3.new(0, 1002.8, 0))
	end)
elseif WHAT == "jab" then
	-- держит ЛКМ: удар каждые 0.28 с. Первые три стоя, дальше на бегу. Камера сбоку-спереди, EYE=side|front|back
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color = V3.new(300, 1, 300), CF.new(0, 999.5, 0), C3.fromHex("6F7F88"); fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 40
	for _ = 1, 40 do tick(1 / 60) end
	local next, t1 = 0, T1 or 1.7
	run(T0 or 0, t1, function(t)
		if t >= next and t < t1 - 0.6 then next += 0.28; rig:punch() end
		speed = t > 0.84 and t < 5 and 20 or 0
		feet += V3.new(0, 0, -speed / 60)
		local f = feet.Position
		local e = EYE == "side" and V3.new(12, 4, -2) or EYE == "back" and V3.new(4, 6, 10) or EYE == "front" and V3.new(0, 4, -13) or V3.new(-7, 4.4, -9)
		cam.CFrame = CF.lookAt(f + e * SIZE, f + V3.new(0, 3, -0.8) * SIZE)
	end)
elseif WHAT == "beast" then
	-- моб: стоит 0-0.8, идёт до 2, удар 2.2, боль 3.0, скилл 3.4, смерть 5
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color = V3.new(300, 1, 300), CF.new(0, 999.5, 0), C3.fromHex("B9A07A"); fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 40
	for _ = 1, 40 do tick(1 / 60) end
	local done = {}
	local function once(k, t, at, f) if t >= at and not done[k] then done[k] = true; f() end end
	run(T0 or 0, T1 or 6.5, function(t)
		speed = t > 0.8 and t < 2 and 10 or 0
		feet += V3.new(0, 0, -speed / 60)
		once("bite", t, 2.2, function() rig:punch() end)
		once("hurt", t, 3.0, function() rig:hurt(1) end)
		once("cast", t, 3.4, function() rig:castSkill() end)
		once("die", t, 5, function() rig:die() end)
		local f = feet.Position
		cam.CFrame = CF.lookAt(f + V3.new(-6.5, 5, -10) * SIZE, f + V3.new(0, 2.4, 0) * SIZE)
	end)
elseif WHAT == "life" then
	-- прыжок с приземлением (0-0.8), боль (1.3), выход (1.8), победа (4.0): см. shared/Life
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color = V3.new(300, 1, 300), CF.new(0, 999.5, 0), C3.fromHex("6F7F88"); fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 40
	for _ = 1, 40 do tick(1 / 60) end
	local done = {}
	local function once(k, t, at, f) if t >= at and not done[k] then done[k] = true; f() end end
	run(T0 or 0, T1 or 7.4, function(t)
		local h = t < 0.8 and math.max(0, 60 * t - 75 * t * t) or 0
		feet = CF.new(base.X, base.Y + h, base.Z) * feet.Rotation; rig.inAir = h > 0
		once("hurt", t, 1.3, function() rig:hurt(1) end)
		once("enter", t, 1.8, function() rig:show("enter") end)
		once("win", t, 4.0, function() rig:show("win") end)
		local f = feet.Position - V3.new(0, h * 0.4, 0)
		cam.CFrame = CF.lookAt(f + V3.new(-6, 4.4, -12) * SIZE, f + V3.new(0, 3.1, 0) * SIZE)
	end)
elseif WHAT == "scene" then
	local i = #hero.skills
	local wind = Shapes.delay(hero.skills[i].kind)
	Fx.Scene.play({ hero = hero, i = i, wind = wind, ch = char, size = hero.size })
	run(T0 or 0, math.min(T1 or 99, Fx.Scene.length(hero.skills[i].kind, wind)))
else
	local i = tonumber(WHAT)
	local sk = hero.skills[i]
	tick(1 / 60)
	local o = base + V3.new(0, 3, 0)
	-- DOWN=1: курсор почти под собой, DOWN=2: наискосок в пол, DOWN=3: ровно вниз
	local to = process.env.DOWN == "3" and V3.new(0, -20, 0) or process.env.DOWN == "1" and V3.new(0.5, -20, -3) or process.env.DOWN and V3.new(0, -9, -11) or V3.new(0, -3, -14)
	local shapes = Shapes.make(sk.kind, sk.radius, o, o + to, E.Random.new(3), sk.len, sk)
	local wind = Shapes.delay(sk.kind)
	Fx.blade(rig, sk.kind, shapes, wind, HERO, "w" .. i, true)
	E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, HERO, "s" .. i, true)
	for _, one in Shapes.strikes(shapes) do E.task.delay(wind + one.t + 0.03, function()
		local list = {}
		for k, s in one.shapes do list[k] = table.clone(s); if (s.sink or s.spin) and E.floorAt then list[k].a = V3.new(s.a.X, E.floorAt(s.a), s.a.Z); if s.b then list[k].b = V3.new(s.b.X, E.floorAt(s.b), s.b.Z) end end end
		if one.m >= (tonumber(process.env.HARD) or 0) then smash(list) end
	end) end
	-- рывок: в игре героя толкает Main.client (DASH), тут двигаем сами
	local DASH = sk.kind == "lunge" and { 22, 140 } or sk.kind == "cross" and { 9, 85 } or sk.kind == "crawl" and { 26, 8 } or nil
	do local d = rig.dancing and rig.dancing.keys; if d and d.hit then print(string.format("HIT %.3f", d.hit)) end end
	local last = shapes[#shapes].t or 0
	local gone = 0
	run(T0 or 0, T1 or wind + last + 1.8, function(t)
		if DASH and t > wind - (sk.kind == "lunge" and 0 or 0.1) and gone < DASH[1] then local d = math.min(DASH[2] / 60, DASH[1] - gone); gone += d; feet += (shapes[1].d or V3.new(0, 0, -1)) * (sk.kind == "lunge" and V3.one or V3.new(1, 0, 1)) * d
			local y = E.floorAt and E.floorAt(feet.Position + V3.new(0, 3, 0)); if y and feet.Position.Y < y then feet += V3.new(0, y - feet.Position.Y, 0) end end
		local f, k = V3.new(feet.Position.X, 1000, feet.Position.Z), math.sqrt(SIZE)
		local e, a = V3.new(8, 15, 19) * k, V3.new(0, 2, -9)
		if EYE == "side" then e, a = V3.new(24, 9, -7) * k, V3.new(0, 5, -7)
		elseif EYE == "show" then
			-- для показа: ближе, чем side, и едет за героем вверх. Видно и тело, и удар
			local up = math.max(0, rig.frames.torso.Position.Y - 1003 * 1) * 0.7
			e, a = V3.new(12.5, 6.5 + up, 1.5) * SIZE ^ 0.8, V3.new(-0.5, 3.4 * SIZE + up, -4.6); cam.FieldOfView = 58
		elseif EYE == "front" then e, a = V3.new(-9, 5, -20) * k, V3.new(0, 5, 0)
		elseif EYE == "close" then e, a = V3.new(-6, 5.5, -10) * k, V3.new(0, 5, 0)
		elseif EYE == "tight" then e, a = V3.new(-8, 5, -9) * k, V3.new(0, 3.4, -1.5); cam.FieldOfView = 45
		elseif EYE == "body" then
			-- вплотную за героем: видно всё тело, даже в прыжке и выпаде. LEFT=1: с другой стороны
			local at = V3.new(rig.frames.torso.Position.X, math.max(rig.frames.torso.Position.Y, feet.Position.Y + 2.6 * SIZE) - 2.95 * (SIZE - 1), rig.frames.torso.Position.Z)
			-- камера с той стороны, которой бьёт: иначе удар закрыт телом
			local d = rig.dancing and rig.dancing.keys
			if d and d.tool then bodySide = (d.tool:sub(-1) == "R" or d.tool == "blade" or d.tool == "bis") and 1 or -1 end
			local x = process.env.LEFT and -(bodySide or -1) or bodySide or -1
			e, a = V3.new(9.2 * x, 3.0, -7.0) * SIZE + V3.new(0, at.Y - 1003, at.Z - f.Z), V3.new(0, 2.9 * SIZE + (at.Y - 1003), at.Z - f.Z); cam.FieldOfView = 36
		elseif EYE == "dive" then
			-- следом за героем сверху, как камера игры в узкой шахте
			local y = feet.Position.Y - 1000
			e, a = V3.new(2, 17 + y, 7), V3.new(0, 1 + y, -0.5)
		elseif EYE == "far" then e, a = V3.new(26, 24, 34), V3.new(0, 5, -8) end
		cam.CFrame = CF.lookAt(f + e, f + a)
	end)
end
if process.env.COUNT then print(string.format("PEAK %d %d", peakFx or 0, peakBits or 0)); process.exit(0) end
fs.writeFile(OUT, table.concat(chunks))
fs.writeFile(OUT .. ".json", serde.encode("json", texts))
-- сетки: число, потом у каждой число треугольников и по 27 чисел на каждый (места от -1 до 1, нормали, цвета)
do
	local out = { string.pack("<f", #E.meshes) }
	for _, e in E.meshes do
		local m, h = e.m, e.size / 2
		table.insert(out, string.pack("<f", #m.f))
		for _, f in m.f do
			for k = 1, 3 do local p = m.v[f[k]] - e.mid; table.insert(out, string.pack("<fff", p.X / h.X, p.Y / h.Y, p.Z / h.Z)) end
			for k = 1, 3 do local q = m.n[f.n[k]]; table.insert(out, string.pack("<fff", q.X, q.Y, q.Z)) end
			for k = 1, 3 do local q = f.c and m.c[f.c[k]] or C3.new(1, 1, 1); table.insert(out, string.pack("<fff", q.R, q.G, q.B)) end
		end
	end
	fs.writeFile(OUT .. ".mesh", table.concat(out))
end
print(string.format("frames %d, most parts %d, most particles %d, fx parts: %s", count, most, mostP, table.concat(busy, " ")))
print(string.format("PEAK %d %d", peakFx or 0, peakBits or 0))
for e in E.errors do print("ERR", e) end
