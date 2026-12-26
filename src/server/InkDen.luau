-- ШАТЁР МАСТЕРА ЧЕРНИЛ на площади порта: тут красят обводку Iron Will (окно ink, запрос willColor). Модели inkden1 и inkfist1
-- рисует tools/model/map_ink.py, без Mesh API остаются детали отсюда. Обо что можно удариться, свет и вывеску ставит сервер.
-- Оси места: -Z к гостю (к таверне), мастер стоит в точке (0, 0, 0) на ступеньке
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Props = require(Shared.Props)
local Npcs = require(Shared.Npcs)

local InkDen = {}
InkDen.FIST = CFrame.new(0, 14.4, -4.5) -- чёрный кулак над входом. Обводку вокруг него клиент красит в цвет игрока

local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local add, disc = Props.add, Props.disc
local SOLID, SHADOW = Props.SOLID, Props.SHADOW
local BALL = { shape = Enum.PartType.Ball }
local rad = math.rad
local INKS = { "2BE0FF", "FF4FA8", "FFD23F", "5CFF7A", "FF4B3E", "FF9A3E", "B36BFF" }

local function den(f, feet)
	-- по кругу: угол от гостя, расстояние, высота
	local function at(a, r, y)
		return feet * A(0, rad(-a), 0) * CF(0, y, -r)
	end
	disc(f, feet * CF(0, 0.34, 0), 6.7, 0.7, "8D857C", M.Slate, SOLID)
	disc(f, feet * CF(0, 0.5, 0), 6.1, 0.8, "AE7643", M.WoodPlanks, SOLID)
	add(f, V(3.6, 0.5, 3), feet * CF(0, 0.5, 0.1), "5A3A1E", M.Wood, SOLID)
	for _, a in { -62, 62, 118, 180, 242 } do
		add(f, V(0.5, 10.8, 0.5), at(a, 5.7, 5.4), "5A3A1E", M.Wood, SOLID)
	end
	for k = -2, 2 do -- стойка дугой
		add(f, V(1.75, 2.5, 1.1), at(k * 21, 4.05, 1.4), "2A2734", M.SmoothPlastic, SOLID)
		add(f, V(1.8, 0.26, 1.5), at(k * 21, 4.1, 2.63), "DDA66C", M.WoodPlanks)
		add(f, V(0.6, 0.6, 0.12), at(k * 21, 4.64, 1.5), INKS[k + 3], M.Neon)
	end
	for k = -3, 3 do -- задняя стенка и банки на полке
		add(f, V(2.75, 10, 0.3), at(180 + k * 26, 5.8, 5.3), k % 2 == 0 and "6B3FB8" or "3A2A66", M.Fabric, SOLID)
		add(f, V(0.7, 1, 0.7), at(180 + k * 17, 5, 5.2), INKS[k + 4], M.Neon)
	end
	disc(f, at(88, 4, 1.5), 1.15, 2.3, "8B5E3C", M.WoodPlanks, SOLID)
	add(f, V(1.9, 2, 1.9), at(-86, 3.9, 1.4), "D8323C", M.Fabric, SOLID)
	for j = 0, 11 do -- навес: полосы двух цветов сходятся к шпилю, по краю капает краска
		local a, b = at(j * 30, 7.2, 10.5).Position, at(j * 30, 0.4, 16).Position
		add(f, V(3.2, 0.3, (b - a).Magnitude), CFrame.lookAt((a + b) / 2, b), j % 2 == 0 and "6B3FB8" or "3A2A66", M.Fabric, SHADOW)
		add(f, V(0.35, 1.1 + j % 3 * 0.4, 0.35), at(j * 30 + 8, 7.2, 9.8), INKS[j % 7 + 1], M.Neon)
	end
	add(f, Vector3.one * 1.7, feet * CF(0, 17.3, 0), "2BE0FF", M.Neon, BALL)
end

local function fist(f, feet)
	local at = feet * InkDen.FIST
	add(f, V(2.3, 2, 1.8), at * CF(0, 0.3, 0), "1E1C26", M.SmoothPlastic, SHADOW)
	add(f, V(1.7, 2, 1.6), at * CF(0, -1.6, 0.1), "1E1C26", M.SmoothPlastic, SHADOW)
	add(f, V(1.8, 0.6, 0.6), at * CF(0.3, 0, -1.1), "34313F", M.SmoothPlastic)
end

function InkDen.build(parent, swaps)
	local npc = Npcs.Ink
	local feet = Npcs.feet(npc) * CF(0, -Npcs.STEP, 0)
	Props.swap(swaps, "inkden1", feet, 1, function(q)
		den(q, feet)
	end)
	Props.swap(swaps, "inkfist1", feet * InkDen.FIST, 1, function(q)
		fist(q, feet)
	end)
	-- вывеска под кулаком
	local board = add(parent, V(6.4, 1.5, 0.24), feet * CF(0, 11.2, -7.6) * A(-0.12, 0, 0), "1B1826", M.SmoothPlastic)
	board.Name = "Sign"
	for _, s in { -1, 1 } do
		add(parent, V(6.8, 0.16, 0.3), board.CFrame * CF(0, s * 0.8, 0), "FFC940", M.Metal)
	end
	local g = Instance.new("SurfaceGui")
	g.Face, g.SizingMode = Enum.NormalId.Front, Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud, g.LightInfluence = 40, 0
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	t.Font, t.TextScaled = Enum.Font.FredokaOne, true
	t.TextColor3, t.TextStrokeTransparency = Color3.fromHex(npc.hex), 0.4
	t.Text = npc.name:upper()
	t.Parent = g
	g.Parent = board
	for i, q in { { V(0, 7.4, -1.5), "E3C8FF", 20, 1.5 }, { V(0, 4, -7), "8FE9FF", 14, 0.8 } } do
		local p = add(parent, V(0.4, 0.4, 0.4), feet * CF(q[1]), q[2], M.Neon, { t = 1, name = "Light" .. i })
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = q[3], q[4], p.Color
		l.Parent = p
	end
end

return InkDen
