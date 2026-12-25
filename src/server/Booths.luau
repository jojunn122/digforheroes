-- Новогодние будки NPC. Всё собрано из простых деталей, около 90 на будку. Гирлянду мигает клиент.
-- Локальные оси будки: -Z смотрит от памятника к островам, NPC стоит в точке (0, 0, 0) за прилавком.
local Booths = {}

local M = Enum.Material
local WOOD, DARK, PLANK = "8B5E3C", "5A3A1E", "A97448"
local SNOW, RED, GOLD = "D5DEE8", "E0303A", "FFCF33"
Booths.Lights = { "FF4B4B", "FFD23F", "4BE36B", "4BB8FF" } -- цвета огоньков по кругу
local rad = math.rad

function Booths.build(parent, npc, feet)
	local f = Instance.new("Folder")
	f.Name = npc.id
	local bulbs = Instance.new("Folder")
	bulbs.Name = "Bulbs"
	bulbs.Parent = f

	-- solid: об деталь можно удариться и она даёт тень, остальное украшение
	local function add(size, cf, color, mat, o)
		o = o or {}
		local p = Instance.new(o.class or "Part")
		p.Anchored = true
		p.CanCollide, p.CastShadow = o.solid == true, o.solid == true
		p.CanTouch, p.CanQuery = false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if o.shape then
			p.Shape = o.shape
		end
		p.Size, p.CFrame = size, feet * cf
		p.Color, p.Material = Color3.fromHex(color), mat or M.SmoothPlastic
		p.Parent = o.parent or f
		return p
	end
	local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
	local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
	local solid = { solid = true }

	-- пол, стены, прилавок, столбы
	add(V(11, 0.3, 8), CF(0, 0.05, 0), PLANK, M.WoodPlanks)
	add(V(10.6, 8, 0.4), CF(0, 4, 3.7), WOOD, M.WoodPlanks, solid)
	for _, s in { -1, 1 } do
		add(V(0.4, 8, 3.6), CF(s * 5.1, 4, 1.9), WOOD, M.WoodPlanks, solid)
		add(V(0.4, 3, 3.4), CF(s * 5.1, 1.5, -1.5), WOOD, M.WoodPlanks, solid)
		add(V(0.6, 8.4, 0.6), CF(s * 5.1, 4.2, -3.2), DARK, M.Wood, solid)
	end
	add(V(10, 2.8, 0.5), CF(0, 1.4, -3), WOOD, M.WoodPlanks, solid)
	add(V(10.8, 0.35, 1.7), CF(0, 2.95, -3), PLANK, M.Wood, solid)
	add(V(10, 0.5, 0.1), CF(0, 2.2, -3.3), npc.hex, M.SmoothPlastic)

	-- двускатная крыша со снегом
	for _, s in { -1, 1 } do
		local slope = CF(0, 9.7, s * 2.5) * A(rad(s * 27), 0, 0)
		add(V(12, 0.4, 5.8), slope, DARK, M.WoodPlanks, solid)
		add(V(12.3, 0.55, 5.3), slope * CF(0, 0.45, 0), SNOW, M.Snow)
	end
	add(V(12.4, 0.7, 1.2), CF(0, 11.35, 0), SNOW, M.Snow)
	for i, x in { -5, -2.6, 1.2, 3.8 } do
		add(V(1.6, 0.5 + i % 2 * 0.4, 0.5), CF(x, 8.35, -4.95), SNOW, M.Snow)
	end
	for _, s in { -1, 1 } do
		add(V(0.3, 2.2, 5), CF(s * 5.2, 9.2, 0), WOOD, M.WoodPlanks)
	end

	-- гирлянда по переднему краю и бокам крыши
	local n = 0
	local function bulb(x, y, z)
		local b = add(V(0.5, 0.5, 0.5), CF(x, y, z), Booths.Lights[n % 4 + 1], M.Neon, { shape = BALL, parent = bulbs })
		b.Name = tostring(n)
		n += 1
	end
	for i = 0, 8 do
		bulb(-5.6 + i * 1.4, 7.95 - (i % 2) * 0.3, -5.15)
	end
	for _, s in { -1, 1 } do
		for i = 1, 3 do
			bulb(s * 6.15, 8.2 + i * 0.75, -5 + i * 1.5)
		end
	end
	-- ёлочные шарики под крышей
	for i = 0, 3 do
		local x = -3.6 + i * 2.4
		add(V(0.7, 0.7, 0.7), CF(x, 7.1, -4.6), i % 2 == 0 and RED or GOLD, M.Metal, { shape = BALL })
	end

	-- вывеска над прилавком
	local board = add(V(7.6, 1.7, 0.35), CF(0, 9.4, -5.35), DARK, M.WoodPlanks)
	board.Name = "Sign"
	add(V(8, 0.25, 0.5), CF(0, 10.3, -5.35), SNOW, M.Snow)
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

	-- два фонаря по бокам
	for _, s in { -1, 1 } do
		add(V(0.35, 5, 0.35), CF(s * 6.4, 2.5, -4.4), "2F3440", M.Metal, solid)
		local lamp = add(V(0.9, 1.1, 0.9), CF(s * 6.4, 5.5, -4.4), "FFD98A", M.Neon)
		add(V(1.3, 0.35, 1.3), CF(s * 6.4, 6.2, -4.4), SNOW, M.Snow)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 16, 1.2, lamp.Color
		l.Parent = lamp
	end

	-- заборчик из леденцов: по два с каждой стороны, середина открыта
	for _, s in { -1, 1 } do
		for k = 0, 1 do
			local x = s * (3.4 + k * 1.7)
			for j = 0, 3 do
				add(V(0.4, 0.55, 0.4), CF(x, 0.3 + j * 0.55, -5.6), j % 2 == 0 and "DADADA" or RED)
			end
			add(V(0.4, 0.4, 0.9), CF(x, 2.55, -5.85), "DADADA")
			add(V(0.4, 0.5, 0.4), CF(x, 2.3, -6.2), RED)
		end
	end

	-- ёлка справа, подарки слева
	local tree = CF(8.2, 0, 1)
	add(V(0.8, 1.2, 0.8), tree * CF(0, 0.6, 0), DARK, M.Wood, solid)
	for i = 0, 2 do
		local w = 3.6 - i * 1.05
		add(V(w, 1.3, w), tree * CF(0, 1.8 + i * 1.3, 0) * A(0, i * 0.5, 0), i % 2 == 0 and "2E8F3A" or "36A345", M.Grass)
		add(V(w * 0.7, 0.2, w * 0.7), tree * CF(0, 2.5 + i * 1.3, 0) * A(0, i * 0.5, 0), SNOW, M.Snow)
		add(V(0.45, 0.45, 0.45), tree * CF((i - 1) * 0.6, 1.8 + i * 1.3, -w / 2 - 0.1), i % 2 == 0 and RED or GOLD, M.Metal, { shape = BALL })
	end
	add(V(0.6, 0.6, 0.2), tree * CF(0, 5.6, 0) * A(0, 0, rad(45)), GOLD, M.Neon)
	for i, gift in { { -7.6, -2.2, 1.6, RED, GOLD }, { -8.2, -0.2, 1.2, "4BB8FF", "FFFFFF" } } do
		local x, z, w = gift[1], gift[2], gift[3]
		local at = CF(x, w / 2, z) * A(0, i * 0.4, 0)
		add(V(w, w, w), at, gift[4])
		add(V(w + 0.06, w + 0.06, 0.3), at, gift[5])
		add(V(0.3, w + 0.06, w + 0.06), at, gift[5])
	end

	-- своя тема у каждой будки: на прилавке слева и справа, NPC посередине видно целиком
	local top = 3.13
	if npc.id == "smith" then
		local a = CF(3.2, top, -3)
		add(V(1, 0.35, 0.9), a * CF(0, 0.18, 0), "3A3F4A", M.Metal)
		add(V(0.6, 0.5, 0.6), a * CF(0, 0.6, 0), "3A3F4A", M.Metal)
		add(V(1.9, 0.5, 0.9), a * CF(0, 1.1, 0), "565D6B", M.Metal)
		add(V(0.8, 0.35, 0.5), a * CF(1.2, 1.15, 0), "565D6B", M.Metal)
		add(V(1.1, 0.12, 0.35), a * CF(-0.1, 1.42, 0), "FF7A2A", M.Neon)
		local h = CF(-3.2, top + 0.35, -3) * A(0, 0.5, 0)
		add(V(2, 0.25, 0.25), h, PLANK, M.Wood)
		add(V(0.7, 0.7, 1.2), h * CF(-1, 0, 0), "8A97AD", M.Metal)
	elseif npc.id == "navigator" then
		add(V(3, 0.06, 1.4), CF(-3, top + 0.03, -3), "F1DEB0")
		add(V(0.8, 0.08, 0.6), CF(-3.7, top + 0.05, -2.9), "5FB45A")
		add(V(0.6, 0.08, 0.5), CF(-2.2, top + 0.05, -3.2), "5FB45A")
		add(V(1.2, 0.09, 0.08), CF(-2.9, top + 0.05, -3) * A(0, 0.3, 0), RED)
		local q = CF(3.2, top, -3)
		add(V(0.9, 0.2, 0.9), q * CF(0, 0.1, 0), DARK, M.Wood)
		add(V(0.2, 0.6, 0.2), q * CF(0, 0.4, 0), GOLD, M.Metal)
		add(V(1.5, 1.5, 1.5), q * CF(0, 1.35, 0), "3E9BE8", nil, { shape = BALL })
		add(V(0.5, 0.6, 0.3), q * CF(-0.2, 1.5, -0.62), "5FB45A")
		add(V(0.1, 1.9, 1.9), q * CF(0, 1.35, 0) * A(0, rad(90), 0), GOLD, M.Metal, { shape = CYL }).Transparency = 0.6
	else
		add(V(1.8, 1.8, 1.8), CF(-6.9, 0.9, 2), PLANK, M.WoodPlanks, solid)
		add(V(1.4, 1.4, 1.4), CF(-6.9, 2.5, 2) * A(0, 0.3, 0), WOOD, M.WoodPlanks)
		for i, x in { -3.6, 3.6 } do
			add(V(1.2, 1.2, 1.2), CF(x, top + 0.5, -3), "C9A66B", M.Fabric, { shape = BALL })
			add(V(0.4, 0.4, 0.4), CF(x, top + 1.2, -3), "8A6A3A", M.Fabric)
			add(V(0.5, 0.7, 0.5), CF(x + (i == 1 and 1.2 or -1.2), top + 0.35, -3), i == 1 and "4BE36B" or "FF6FD8", M.Glass)
		end
		add(V(1.5, 0.12, 0.8), CF(3.4, top + 0.06, -3.4), GOLD, M.Metal)
	end
	f.Parent = parent
	return f
end

return Booths
