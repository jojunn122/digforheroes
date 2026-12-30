-- Записывает карту для tools/map.py: порт, острова и окружение мира глазами игрока. Рисует tools/film.c.
-- lune run tests/mapshot.luau файл мир "виды через запятую"
-- Окружение: COUNT=1 (сколько деталей где), BUSY=1,2,5 (занятые острова), DIG=12 (сколько слоёв вырыто на первом из них), TOUCH=1 (телефон)
local E = require("./env")
local roblox = require("@lune/roblox")
local fs = require("@lune/fs")
local process = require("@lune/process")
local V3, Inst, C3 = roblox.Vector3, roblox.Instance, roblox.Color3
E.touch = process.env.TOUCH ~= nil
local OUT, WORLD = process.args[1], tonumber(process.args[2] or "1")
local WANT = string.split(process.args[3] or "top", ",")
local game = E.load("DigForHeroes.rbxl")
local ws = game:GetService("Workspace")
local plots = Inst.new("Folder"); plots.Name = "Plots"; plots.Parent = ws
local Shared = game:GetService("ReplicatedStorage").Shared
local Mine = E.req(game:GetService("ServerScriptService").Server.Mine)
local Layout, Worlds = E.req(Shared.Layout), E.req(Shared.Worlds)
Mine.buildStreet()
local first
for _, s in string.split(process.env.BUSY or "1,2,4,5,7", ",") do
	local p = Inst.new("Player"); p.Name = "P" .. s; p.UserId = tonumber(s); p.DisplayName = "Player" .. s
	E.now += 1
	local m = Mine.new(p, tonumber(s), { gateInfo = function() return 1, false end })
	m:setWorld(WORLD)
	first = first or m
end
for y = 0, tonumber(process.env.DIG or "0") - 1 do for x = 0, 8 do for z = 0, 8 do
	local c = first:get(x, y, z); if c and c.kind ~= "gate" then first:remove(c) end
end end end
local Scenery = E.req(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Scenery)
local function eyes(s) -- откуда и куда смотрим, угол обзора
	local o, d = Layout.origin(1)
	local up = V3.yAxis
	local T = {
		top = { V3.new(0, 1780, 0.5), V3.new(0, 1000, 0), 44 },
		wide = { V3.new(-330, 1190, 330), V3.new(0, 985, 0), 55 },
		far = { V3.new(-120, 1060, 250), V3.new(30, 1010, -60), 70 },
		bridge = { d * 148 + up * 1011 + V3.new(4, 0, 0), V3.new(0, 1010, 0), 70 }, -- идём с острова на площадь
		square = { Layout.at(200, 52, 12), Layout.at(20, 40, 9), 72 },
		inn = { Layout.at(66, 50, 11), Layout.at(0, 0, 15.5), 66 }, -- таверна целиком
		smith = { Layout.at(212, 29.5, 7), Layout.at(209, 12, 6), 62 }, -- места NPC глазами покупателя
		navigator = { Layout.at(332, 29.5, 7), Layout.at(329, 12, 6), 62 },
		merchant = { Layout.at(92, 29.5, 7), Layout.at(89, 12, 6), 62 },
		f_smith = { Layout.at(212, 22, 8.6), Layout.at(210, 14, 6.4), 40 }, -- лица торговцев
		f_navigator = { Layout.at(332, 22, 8.6), Layout.at(330, 14, 6.4), 40 },
		f_merchant = { Layout.at(92, 22, 8.6), Layout.at(90, 14, 6.4), 40 },
		f_inker = { Layout.at(136, 34, 7.6), Layout.at(135, 43, 5.4), 40 },
		house = { Layout.at(352, 40, 12), Layout.at(0, 69, 24), 80 }, -- маяк издали
		boat = { Layout.at(252, 60, 16), V3.new(0, 1010, -98), 74 }, -- корабль издали
		hall = { Layout.at(30, 17.5, 7.6), Layout.at(212, 9, 4.2), 86 }, -- внутри
		table = { Layout.at(268, 13, 7.4), Layout.at(75, 6, 3.4), 90 },
		kraken = { Layout.at(76, 40, 25), Layout.at(80, 0, 26), 62 },
		ship = { Layout.at(289, 58, 9), V3.new(-6, 1016, -98), 80 },
		light = { Layout.at(342, 34, 7), Layout.at(0, 69, 24), 80 },
		gate = { Layout.at(70, 34, 7), Layout.at(90, 66, 14), 80 },
		dock = { Layout.at(170, 56, 9), Layout.at(181, 88, 6), 80 },
		spawn = { o - d * 50 + up * 13, o + d * 6, 72 }, -- свой остров, как видит игрок
		isle = { o + V3.new(-88, 74, 78), o + V3.new(0, -4, 0), 55 },
		yard = { o + V3.new(-36, 12, -36), o + V3.new(40, 3, 34), 76 }, -- по своему острову наискосок
		pier = { o + V3.new(34, 9, -12), o + V3.new(60, 1, 4), 76 },
		sea = { o + d * 30 + up * 10, o + d * 300 + up * 24, 74 }, -- с острова в море
		deck = { V3.new(3, 1012, -99), V3.new(0, 1008, 0), 80 }, -- с палубы
		tavern = { Layout.at(39, 55, 7), Layout.at(46, 73, 5.5), 76 }, -- уголки порта
		ink = { Layout.at(139, 27, 8), Layout.at(135, 43, 7), 66 }, -- шатёр мастера чернил глазами гостя
		inkway = { Layout.at(118, 34, 11), Layout.at(136, 45, 8), 74 }, -- и сбоку, от таверны
		captain = { Layout.at(141, 53, 7), Layout.at(133, 74, 6), 78 },
		tower = { Layout.at(219, 53, 7), Layout.at(226, 72, 11), 84 },
		camp = { Layout.at(311, 53.5, 6.5), Layout.at(316, 72, 4.6), 76 },
		sail = { V3.new(30, 1010, -74), V3.new(-2, 1015, -99), 84 }, -- корабль сбоку
		bow = { V3.new(48, 1012, -84), V3.new(4, 1014, -99), 74 },
		skull = { Layout.at(233, 80, 16), Layout.at(231.5, 300, 28), 56 },
		cloud = { Layout.at(100, 60, 14), Layout.at(120, 300, 60), 80 },
		pit = { o + V3.new(-18, -40, -18), o + V3.new(14, -58, 14), 80 },
	}
	return T[s]
end
local cam = ws.CurrentCamera
E.req(Shared.MeshKit).slice = 1e9 -- модели собираем сразу, а не по кадрам
cam.CFrame = E.CF.new(0, 1030, 30)
Scenery.set(WORLD)
for _ = 1, 70 do E.step(0.1); Scenery.step(0.1, cam) end
-- мелочи на островах видны только вблизи: ставим камеру туда, откуда первый вид
local eye = eyes(WANT[1])[1]
cam.CFrame = E.CF.new(eye.X, math.min(eye.Y, 1040), eye.Z)
for _ = 1, 10 do E.step(0.1); Scenery.step(0.1, cam) end

-- NPC за прилавками
local Rig, Npcs = E.req(Shared.Rig), E.req(Shared.Npcs)
local people = Inst.new("Folder"); people.Name = "People"; people.Parent = ws
for _, n in Npcs.All do
	Rig.loadMesh(n.look.mesh)
	local rig, feet = Rig.new(Npcs.look(n, WORLD), n.colors, Npcs.SIZE), Npcs.feet(n)
	rig.model.Parent = people
	for _ = 1, tonumber(process.env.POSE or "40") do local cfs = rig:step(0.05, feet, 0); for i, p in rig.parts do p.CFrame = cfs[i] end end
end

local MAT = { Neon = 1, ForceField = 2, Glass = 3, Metal = 4, DiamondPlate = 4, SmoothPlastic = 5 }
local parts, lamps, count = {}, {}, {}
local function write(kind, mat, cf, size, color, alpha)
	local r = { kind, mat }
	for _, v in { cf:GetComponents() } do table.insert(r, v) end
	for _, v in { size.X, size.Y, size.Z, color.R, color.G, color.B, alpha } do table.insert(r, v) end
	table.insert(parts, r)
end
for _, root in { ws.Street, ws.Plots, people, ws:FindFirstChild("Scenery") } do
	for _, p in root:GetDescendants() do
		if p:IsA("BasePart") and p.Transparency < 0.99 then
			count[root.Name] = (count[root.Name] or 0) + 1
			local k = p.ClassName == "MeshPart" and 9 + p:GetAttribute("Mesh") or p.ClassName == "WedgePart" and 3 or p.ClassName == "CornerWedgePart" and 4 or (p:FindFirstChildOfClass("SpecialMesh") or p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Ball) and 1 or p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Cylinder and 2 or 0
			write(k, (MAT[p.Material.Name] or 0) + (p.CastShadow and 0 or 10), p.CFrame, p.Size, p.Color, 1 - p.Transparency)
		elseif p.ClassName == "PointLight" and p.Parent:IsA("BasePart") then
			table.insert(lamps, { p.Parent.CFrame.Position, p.Color, p.Range, p.Brightness })
		end
	end
end
-- люди для масштаба
local function man(at, turn, shirt)
	local cf = E.CF.new(at.X, at.Y, at.Z) * E.CF.Angles(0, turn or 0, 0)
	for _, b in { { 2, 2, 1, 0, 3, shirt or "2E6BFF" }, { 0.96, 2, 0.96, -0.5, 1, "22303F" }, { 0.96, 2, 0.96, 0.5, 1, "22303F" }, { 0.96, 2, 0.96, -1.5, 3, "F2C9A1" }, { 0.96, 2, 0.96, 1.5, 3, "F2C9A1" }, { 1.2, 1.2, 1.2, 0, 4.6, "F2C9A1" }, { 1.35, 0.6, 1.35, 0, 5.1, "4A2A18" } } do
		write(0, 5, cf * E.CF.new(b[4], b[5], 0), V3.new(b[1], b[2], b[3]), C3.fromHex(b[6]), 1)
	end
end
local o, d = Layout.origin(1)
man(o - d * 39, 0.4)
man(d * 100 + V3.new(0, 1001.7, 0), 1.2, "E0383E")
man(Layout.at(15, 44, 0.4), 1, "3FBF6B"); man(Layout.at(196, 38, 0.4), -0.6, "FFB03A"); man(Layout.at(84, 42, 0.4), 0.2, "B04DFF")
man(Layout.at(178, 80, 0.4), 1.7, "2E8BFF"); man(V3.new(3, 1004, -95), 0.3, "FF7AB8"); man(Layout.at(280, 60, 0.4), 0.3)
if process.env.COUNT then
	for _, root in { ws.Street, ws.Scenery, ws.Plots:GetChildren()[1], ws.Plots:GetChildren()[1].Deco } do
		local t = {}
		for _, f in root:GetChildren() do
			local n = f:IsA("BasePart") and 1 or 0
			for _, p in f:GetDescendants() do if p:IsA("BasePart") then n += 1 end end
			local key = f:IsA("BasePart") and "parts" or f.Name:gsub("%d+", "")
			t[key] = (t[key] or 0) + n
		end
		local line = {}
		for k, v in t do table.insert(line, k .. " " .. v) end
		table.sort(line); print(root.Name, table.concat(line, ", "))
	end
end
if process.env.COUNT then -- у каких моделей сколько треугольников
	local t, sum = {}, 0
	for _, p in ws:GetDescendants() do
		if p.ClassName == "MeshPart" and not p:IsDescendantOf(people) then local n = #E.meshes[p:GetAttribute("Mesh")].m.f; sum += n; local q = t[p.Name] or { 0, 0 }; q[1] += 1; q[2] += n; t[p.Name] = q end
	end
	local line = {}
	for k, v in t do table.insert(line, { v[2], string.format("%s %dx = %d", k, v[1], v[2]) }) end
	table.sort(line, function(x, y) return x[1] > y[1] end)
	print("triangles", sum)
	for i = 1, 24 do if line[i] then print("  " .. line[i][2]) end end
end
print("parts", "port", count.Street, "plots", count.Plots, "scenery", count.Scenery, "all", #parts)

local sky = Worlds.List[WORLD].sky
local night = sky.clock < 5 and 0.55 or 1
-- солнце и тени берём из Daylight: на снимке та же яркость, что в игре. 1.9: солнце, под которое настроен tools/film.c
local Day = E.req(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Daylight)({})
Day.world(sky); Day.step(0, nil, 0)
local Lt = game:GetService("Lighting")
local sun = night * Lt.Brightness / 1.9
local out = {}
for _, name in WANT do
	local s = eyes(name)
	local eye, at, fov = s[1], s[2], s[3]
	local look = (at - eye).Unit
	local R = look:Cross(math.abs(look.Y) > 0.98 and V3.new(0, 0, -1) or V3.yAxis).Unit
	local U = R:Cross(look)
	local near = {}
	for _, l in lamps do if (l[1] - eye).Magnitude < 170 and name ~= "top" and name ~= "wide" then table.insert(near, l) end end
	local a = Lt.OutdoorAmbient
	local h = { 0, #parts, 0, 0, #near, 0, eye.X, eye.Y, eye.Z, R.X, R.Y, R.Z, U.X, U.Y, U.Z, look.X, look.Y, look.Z, fov, 0, 0, 0.02, 0.05, 1, 1, 1, a.R * 1.45, a.G * 1.45, a.B * 1.45, sun, sky.haze.R, sky.haze.G, sky.haze.B, night < 1 and 0.85 or 0.5 }
	local b = buffer.create((#h + #parts * 21 + #near * 8) * 4)
	local i = 0
	local function put(v) buffer.writef32(b, i, v); i += 4 end
	for _, v in h do put(v) end
	for _, p in parts do for _, v in p do put(v) end end
	for _, l in near do for _, v in { l[1].X, l[1].Y, l[1].Z, l[2].R, l[2].G, l[2].B, l[3], l[4] } do put(v) end end
	table.insert(out, buffer.tostring(b))
end
fs.writeFile(OUT, table.concat(out))
-- сетки: число, потом у каждой число треугольников и по 27 чисел на каждый (места от -1 до 1, нормали, цвета)
do
	local list = { string.pack("<f", #E.meshes) }
	for _, e in E.meshes do
		local m, h = e.m, e.size / 2
		table.insert(list, string.pack("<f", #m.f))
		for _, f in m.f do
			for k = 1, 3 do local p = m.v[f[k]] - e.mid; table.insert(list, string.pack("<fff", p.X / h.X, p.Y / h.Y, p.Z / h.Z)) end
			for k = 1, 3 do local q = m.n[f.n[k]]; table.insert(list, string.pack("<fff", q.X, q.Y, q.Z)) end
			for k = 1, 3 do local q = f.c and m.c[f.c[k]] or C3.new(1, 1, 1); table.insert(list, string.pack("<fff", q.R, q.G, q.B)) end
		end
	end
	fs.writeFile(OUT .. ".mesh", table.concat(list))
end
for e in E.errors do print("ERR", e) end
