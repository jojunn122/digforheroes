-- ТАВЕРНА в центре порта: зал, крыша с кракеном и три места NPC (кузня, стол карт, лавка). Общая для всех миров.
-- Сервер ставит опоры, свет, вывески и гирлянду. Красивые модели (tavern2, tavroof1, kraken1, stall*) ставит клиент поверх
-- (Props.swap), без Mesh API остаются детали отсюда. Крышу над игроком клиент делает прозрачной (Scenery).
-- Оси места: -Z наружу, NPC стоит в точке (0, 0, 0), до центра таверны Npcs.R стадов.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Props = require(Shared.Props)
local Npcs = require(Shared.Npcs)

local Tavern = {}
Tavern.FESTIVE = true -- праздник: колпак на кракене, ёлка и подарки. После праздника поставь false
Tavern.Lights = { "FF4B4B", "FFD23F", "4BE36B", "4BB8FF" } -- огоньки гирлянды, мигает клиент

local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local add, disc, rod, ring = Props.add, Props.disc, Props.rod, Props.ring
local SOLID, SHADOW = Props.SOLID, Props.SHADOW
local BALL = { shape = Enum.PartType.Ball }
local rad, sin, cos, TAU = math.rad, math.sin, math.cos, math.pi * 2
local WOOD, DARK, PLANK, GOLD = "8B5E3C", "5A3A1E", "A97448", "FFC933"
local FLOOR = CF(0, Layout.TOP + Npcs.DECK, 0)
local R = Npcs.R
local MODEL = { smith = "stallsmith", navigator = "stallnav", merchant = "stallshop" }

local function lamp(parent, at, color, range, power)
	local p = add(parent, V(0.4, 0.4, 0.4), at, color, M.Neon, { t = 1, name = "Light" })
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = range, power, p.Color
	l.Parent = p
	return p
end

-- точка зала: угол, расстояние от центра, высота от пола. Смотрит от центра
local function at(deg, r, y)
	local p = Layout.at(deg, r, Npcs.DECK + (y or 0))
	return CFrame.lookAt(p, p + V(cos(rad(deg)), 0, sin(rad(deg))))
end

-- зал: помост, столбы, мачта, круглый стол, табуреты
local function hall(f)
	disc(f, FLOOR * CF(0, -0.08, 0), 20.9, 0.9, "8C857C", M.Slate, SOLID)
	disc(f, FLOOR, 20, 0.9, PLANK, M.WoodPlanks, SOLID)
	for _, n in Npcs.List do
		for _, s in { -36, 36 } do
			add(f, V(1.3, 9.8, 1.3), at(n.at + s, 18.5, 4.9), DARK, M.Wood, SOLID)
			add(f, V(1, 15, 1), at(n.at + s, 10.9, 7.5), DARK, M.Wood, SOLID)
		end
	end
	disc(f, FLOOR * CF(0, 22, 0), 1.2, 22, WOOD, M.Wood, SOLID)
	disc(f, FLOOR * CF(0, 3.3, 0), 3.7, 3.3, PLANK, M.WoodPlanks, SOLID)
	for i = 0, 5 do
		disc(f, at(i * 60 + 30, 5.3, 1.9), 0.95, 1.9, i % 2 == 0 and WOOD or "B8433A", M.Wood, SOLID)
	end
	ring(f, FLOOR * CF(0, 9.2, 0) * A(math.pi / 2, 0, 0), 3.2, 10, 0.4, 0.4, DARK, M.Wood)
	for i = 0, 2 do
		for _, s in { -20.5, 20.5 } do
			disc(f, at(i * 120 + 30 + s, 16.4, 2.6), 1.1, 2.6, WOOD, M.WoodPlanks, SOLID)
		end
	end
end

-- крыша: два яруса досок
local function roof(f)
	for i = 0, 11 do
		local d = i * 30
		local a, b = at(d, 22.2, 9.4).Position, at(d, 10.8, 14.6).Position
		add(f, V(12, 0.5, (b - a).Magnitude + 0.4), CFrame.lookAt((a + b) / 2, b), i % 2 == 0 and "2F9A98" or "3DB3A6", M.WoodPlanks, SHADOW)
		a, b = at(d, 13.2, 16.5).Position, at(d, 0.6, 23.1).Position
		add(f, V(7.2, 0.5, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), i % 2 == 0 and "3DB3A6" or "2F9A98", M.WoodPlanks, SHADOW)
	end
	for i, n in Npcs.List do
		for k = -3, 3 do
			add(f, V(3.7, 1.5, 0.2), at(n.at + k * 9.6, 22.5, 8.7), k % 2 == 0 and n.hex or "FFF4DC", M.Fabric)
		end
	end
	local feet = Npcs.feet(Npcs.ById.smith) * CF(0, -Npcs.STEP, 0)
	add(f, V(2, 13, 2), feet * CF(4.9, 16, 0.6), "8C857C", M.Slate, SHADOW)
end

-- кракен с золотым якорем
local function kraken(f)
	local c = FLOOR * CF(0, 21, -1.9)
	add(f, V(1.6, 15.6, 1.6), c * CF(0, 7.8, 0), GOLD, M.Metal, SHADOW)
	add(f, V(9, 1.2, 1.2), c * CF(0, 13, 0), WOOD, M.Wood, SHADOW)
	ring(f, c * CF(0, 17, 0), 1.7, 8, 0.7, 0.7, GOLD, M.Metal)
	for i = -4, 4 do
		add(f, V(2.6, 1.5, 1.5), c * CF(0, 8.4, 0) * A(0, 0, i / 4 * 1.2) * CF(0, -8.2, 0), i % 2 == 0 and GOLD or "D99A1E", M.Metal, SHADOW)
	end
	local head = FLOOR * CF(0, 26.2, 1.6)
	local skin = add(f, Vector3.one * 8.4, head, "F0664E", nil, BALL)
	skin.CastShadow = true
	for _, s in { -1, 1 } do
		add(f, Vector3.one * 2.6, head * CF(s * 2, -0.5, 3), s > 0 and "FFE15A" or "2C2C38", nil, BALL)
	end
	add(f, V(0.7, 1.5, 0.7), head * CF(2.3, -0.5, 4.2), "1A1622")
	for i = 0, 7 do
		local a0 = i * 45 + 30
		Props.tentacle(f, function(t)
			local r = 2 + 22 * t
			local y = r < 13.4 and 23.4 - 5.2 * (r / 13.4) or 15.4 - (r - 13.4) * 0.5 + math.max(0, t - 0.88) * 18
			return at(a0 + sin(t * 6 + i) * 9, r, y).Position
		end, 7, 1.3, 0.35, "F0664E", { shape = Enum.PartType.Cylinder })
	end
end

-- место NPC из деталей: прилавок дугой, задняя стена, борта. То, обо что можно удариться, остаётся и под моделью
local function stall(f, npc, feet)
	local function loc(a, r, y)
		return feet * CF(0, 0, R) * A(0, rad(-a), 0) * CF(0, y, -r)
	end
	for k = -2, 2 do
		add(f, V(3.9, 2.3, 1.7), loc(k * 11.7, 17.3, 1.15), WOOD, M.WoodPlanks, SOLID)
		add(f, V(3.3, 0.5, 0.15), loc(k * 11.7, 18.25, 1.7), npc.hex, M.Fabric)
		add(f, V(2.75, 6.6, 0.4), loc(k * 13.8, 10.7, 3.3), k % 2 == 0 and WOOD or PLANK, M.WoodPlanks, SOLID)
	end
	add(f, V(4.4, 0.6, 3.8), feet * CF(0, 0.3, 0.1), PLANK, M.WoodPlanks, SOLID)
	for _, s in { -1, 1 } do
		add(f, V(0.5, 3.4, 7.2), loc(s * 35.2, 14.4, 1.7), WOOD, M.WoodPlanks, SOLID)
	end
	add(f, V(9.6, 2.7, 0.3), feet * CF(0, 11.6, R - 22.9) * A(-0.1, 0, 0), DARK, M.Wood)
	if npc.id == "smith" then
		add(f, V(4.6, 5.6, 4.6), feet * CF(4.9, 2.8, 0.8), "BC6844", M.Slate, SOLID)
		add(f, V(2.8, 3, 2.6), feet * CF(4.9, 8, 0.8), "D07A52", M.Slate)
		add(f, V(2.2, 2, 0.3), feet * CF(4.9, 2.6, -1.6), "2A1A16")
		add(f, V(1.9, 2, 1.9), feet * CF(-3.7, 1, -0.5), DARK, M.Wood, SOLID)
		add(f, V(2.8, 1, 1.1), feet * CF(-3.6, 2.8, -0.5), "7C8798", M.Metal)
	elseif npc.id == "navigator" then
		add(f, V(1.6, 2, 1.6), feet * CF(5, 1, 0.4), DARK, M.Wood, SOLID)
		add(f, Vector3.one * 3.5, feet * CF(5, 4, 0.4), "3E9BE8", nil, BALL)
		add(f, V(0.9, 0.9, 4.6), feet * CF(-4.9, 4.3, -0.8) * A(0.5, 0, 0), GOLD, M.Metal)
		add(f, V(7.2, 4.4, 0.2), feet * CF(0, 4.4, 2.6), "F1DEB0")
	else
		add(f, V(3.3, 3.6, 3.3), feet * CF(-5.4, 1.8, 0.6), WOOD, M.WoodPlanks, SOLID)
		add(f, V(3.4, 1.5, 2.4), feet * CF(5.2, 0.75, 0.6), PLANK, M.WoodPlanks, SOLID)
		add(f, V(3, 1.4, 1.8), feet * CF(5.2, 2.2, 0.6), GOLD, M.Metal)
		for k = -4, 4 do
			add(f, V(0.7, 1, 0.7), loc(k * 6.4, 11.5, 5.9), Tavern.Lights[k % 4 + 1], M.Glass)
		end
	end
end

-- вывеска, огонь и гирлянда: их рисует сервер всегда
local function dress(f, npc, feet)
	local board = add(f, V(8.9, 2, 0.24), feet * CF(0, 11.6, R - 23.2) * A(-0.1, 0, 0), "3A2417", M.WoodPlanks)
	board.Name = "Sign"
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 40
	g.LightInfluence = 0
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	t.Font, t.TextScaled = Enum.Font.FredokaOne, true
	t.TextColor3, t.TextStrokeTransparency = Color3.fromHex(npc.hex), 0.4
	t.Text = npc.name:upper()
	t.Parent = g
	g.Parent = board
	local bulbs = Instance.new("Folder")
	bulbs.Name = "Bulbs"
	bulbs.Parent = f
	for i = 0, 13 do
		local a = -32.5 + i * 5
		local b = add(bulbs, V(0.5, 0.5, 0.5), feet * CF(0, 0, R) * A(0, rad(-a), 0) * CF(0, 9.7 + i % 2 * 0.15, -22.95), Tavern.Lights[i % 4 + 1], M.Neon, BALL)
		b.Name = tostring(i)
	end
	if npc.id == "smith" then
		-- жар в печи, искры и дым из трубы
		local hot = add(f, V(2.2, 0.4, 1.9), feet * CF(4.9, 1.66, -0.6), "FF7A1E", M.Neon)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 20, 2, Color3.fromHex("FF8A3D")
		l.Parent = hot
		local spark = Instance.new("ParticleEmitter")
		spark.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		spark.Color, spark.LightEmission = ColorSequence.new(Color3.fromHex("FFD23F"), Color3.fromHex("FF5A1F")), 0.6
		spark.Size, spark.Lifetime, spark.Rate = NumberSequence.new(0.22, 0), NumberRange.new(0.6, 1.3), 7
		spark.Speed, spark.SpreadAngle, spark.Acceleration = NumberRange.new(2, 5), Vector2.new(35, 35), V(0, 2, -3)
		spark.Parent = hot
		local top = add(f, V(1.4, 0.3, 1.4), feet * CF(4.9, 23.2, 0.6), "2A1A16", nil, { t = 1 })
		local smoke = Instance.new("ParticleEmitter")
		smoke.Texture = "rbxasset://textures/particles/smoke_main.dds"
		smoke.Color = ColorSequence.new(Color3.fromHex("B9B4B0"), Color3.fromHex("E8E6E4"))
		smoke.Size, smoke.Transparency = NumberSequence.new(1.6, 5), NumberSequence.new(0.55, 1)
		smoke.Lifetime, smoke.Rate, smoke.Speed = NumberRange.new(3, 4.5), 3, NumberRange.new(3, 4)
		smoke.Rotation, smoke.RotSpeed, smoke.Acceleration = NumberRange.new(0, 360), NumberRange.new(-20, 20), V(0.6, 0.4, 0)
		smoke.Parent = top
	else
		lamp(f, feet * CF(0, 8, -1), npc.id == "navigator" and "BFF3FF" or "FFE1A0", 18, npc.id == "navigator" and 1.2 or 1.9)
	end
end

-- ёлка с подарками у лавки
local function tree(f, cf)
	add(f, V(0.9, 1.4, 0.9), cf * CF(0, 0.7, 0), DARK, M.Wood, SOLID)
	for i = 0, 3 do
		local w = 4.4 - i * 1.05
		add(f, V(w, 1.4, w), cf * CF(0, 2 + i * 1.35, 0) * A(0, i * 0.5, 0), i % 2 == 0 and "2E8F3A" or "36A345", M.Grass, SHADOW)
		add(f, V(w * 0.7, 0.2, w * 0.7), cf * CF(0, 2.75 + i * 1.35, 0) * A(0, i * 0.5, 0), "E6EEF6", M.Snow)
		add(f, V(0.5, 0.5, 0.5), cf * CF((i - 1.5) * 0.6, 2 + i * 1.35, -w / 2 - 0.1), i % 2 == 0 and "E0303A" or "FFCF33", M.Metal, BALL)
	end
	add(f, V(0.8, 0.8, 0.25), cf * CF(0, 7.4, 0) * A(0, 0, rad(45)), "FFCF33", M.Neon)
	for i, g in { { -2.7, -1, 1.5, "E0303A", "FFCF33" }, { 2.5, -1.4, 1.2, "4BB8FF", "FFFFFF" } } do
		local w = g[3]
		local q = cf * CF(g[1], w / 2, g[2]) * A(0, i * 0.5, 0)
		add(f, V(w, w, w), q, g[4])
		add(f, V(w + 0.06, w + 0.06, 0.3), q, g[5])
		add(f, V(0.3, w + 0.06, w + 0.06), q, g[5])
	end
end

function Tavern.build(parent, swaps)
	local f = Instance.new("Folder")
	f.Name = "Tavern"
	f.Parent = parent
	Props.swap(swaps, "tavern2", FLOOR, 1, hall)
	Props.swap(swaps, "tavroof1", FLOOR, 1, roof)
	Props.swap(swaps, "kraken1", FLOOR, 1, kraken)
	lamp(f, FLOOR * CF(0, 8.4, 0), "FFC36A", 26, 1.3)
	for i = 0, 2 do -- фонари в щупальцах над входами
		lamp(f, at(i * 120 + 29, 24.3, 7.6), "FFD98A", 18, 1.2)
	end
	if Tavern.FESTIVE then
		Props.swap(swaps, "xmas1", FLOOR, 1, function(q)
			add(q, V(4.6, 1, 4.6), FLOOR * CF(0.9, 30.6, 1.4), "F4F8FC", M.Snow)
			add(q, V(3, 3, 3), FLOOR * CF(1.1, 32.2, 1.4) * A(0, 0, -0.25), "E0303A", M.Fabric)
		end)
		local pine = Layout.face(52, 25.5, true, 0.45)
		Props.swap(swaps, "pine1", pine, 1, function(q)
			tree(q, pine)
		end)
	end
	local booths = Instance.new("Folder")
	booths.Name = "Booths"
	booths.Parent = parent
	for _, n in Npcs.List do
		local feet = Npcs.feet(n) * CF(0, -Npcs.STEP, 0)
		Props.swap(swaps, MODEL[n.id], feet, 1, function(q)
			stall(q, n, feet)
		end)
		local b = Instance.new("Folder")
		b.Name = n.id
		b.Parent = booths
		dress(b, n, feet)
	end
end

return Tavern
