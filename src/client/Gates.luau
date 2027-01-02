-- ВХОД В ДАНЖ, который находят под землёй: каменное святилище размером с блок, в каждой открытой стене дверь с порталом.
-- Сервер ставит простой камень с тегом Gate (Mine:reveal), всё остальное собирает этот файл у каждого игрока.
-- Стороны рисуются только открытые (атрибут open, порядок как NEIGHBORS в Mine): в глухой стене двери не видно.
-- Святилище собрано из моделей MapShrineMesh (tools/model/map_shrine.py): стрельчатые двери, столпы, фонари, череп или маска пустого, рога, шпили.
-- Нет Mesh API: то же из обычных деталей. Вход переехал вниз (Mine:drop): святилище падает, бьётся о дно и поднимает пыль.
-- Чем выше редкость, тем богаче: Rare кристаллы, Super Rare и Epic руны, Legendary золото, обелиски, кольцо и столб света, Mythic и выше ещё пышнее.
local CollectionService = game:GetService("CollectionService")

return function(Fx, tween)
	local kit = Fx.kit
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Heroes, Props = require(Shared.Heroes), require(Shared.Props)
	local LOW = kit.QUALITY < 1 -- телефон
	local Gates = {}
	local hex = Color3.fromHex
	local M, SHAPE = Enum.Material, Enum.PartType
	local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local PI = math.pi
	local BUILD, DROP, MOVE = LOW and 80 or 120, LOW and 95 or 140, LOW and 45 or 75 -- ближе собираем, дальше убираем, ближе крутим портал

	local folder = Instance.new("Folder")
	folder.Name = "Gates"
	folder.Parent = workspace

	-- камень, отделка (рамы, капители) и свет фонарей по редкости
	local STYLE = {
		{ stone = hex("7D766A"), trim = hex("5B4632"), trimMat = M.Wood, lamp = hex("FFB45E") },
		{ stone = hex("5C6C84"), trim = hex("9FB2C8"), trimMat = M.Metal, lamp = hex("FFC27A") },
		{ stone = hex("47685F"), trim = hex("B98A4A"), trimMat = M.Metal },
		{ stone = hex("453761"), trim = hex("8E86A8"), trimMat = M.Metal },
		{ stone = hex("35303C"), trim = hex("FFC23A"), trimMat = M.Metal },
		{ stone = hex("3A1620"), trim = hex("FFB84D"), trimMat = M.Metal },
		{ stone = hex("D9DAE4"), trim = hex("8C93A8"), trimMat = M.Metal },
		{ stone = hex("1F1A4A"), trim = hex("B9C4FF"), trimMat = M.Metal },
		{ stone = hex("EADDB0"), trim = hex("FFCF33"), trimMat = M.Metal },
	}
	-- куда смотрит открытая сторона: +Z рамки наружу
	local SIDES = {
		{ cf = ANG(0, PI / 2, 0) }, { cf = ANG(0, -PI / 2, 0) }, { cf = ANG(PI / 2, 0, 0), flat = true },
		{ cf = ANG(-PI / 2, 0, 0), flat = true, up = true }, { cf = CF() }, { cf = ANG(0, PI, 0) },
	}

	local function piece(g, size, cf, color, mat, tr, shape)
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		if shape then
			p.Shape = shape
		end
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = size, g.cf * cf, color, mat or g.mat, tr or 0
		p.Parent = g.model
		return p
	end
	-- круг, который смотрит наружу
	local function disc(g, side, at, d, color, tr)
		return piece(g, V3(0.08, d, d), side * CF(at) * ANG(0, PI / 2, 0), color, M.Neon, tr, SHAPE.Cylinder)
	end
	-- камни чуть разного тона, чтобы кладка не была ровной заливкой
	local function tone(g, i)
		return g.stone:Lerp(i % 3 == 0 and WHITE or BLACK, i % 3 == 0 and 0.14 or i % 3 == 1 and 0.12 or 0)
	end
	-- деталь, которая движется: at(t) отдаёт место относительно святилища
	local function moving(g, p, at)
		table.insert(g.parts, p)
		table.insert(g.at, at)
	end
	local function pop(p, t)
		local full = p.Size
		p.Size = V3(full.X, 0.2, 0.2)
		tween(p, t, { Size = full }, Enum.EasingStyle.Back)
	end

	---------------------------------------------------------------------------
	-- ИЗ МОДЕЛЕЙ. Краска в сетке почти серая, цвет по редкости даёт деталь
	local function mesh(g, name, cf, color, mat, k, tr)
		local m = Props.models[name]
		k = k or 1
		local p = m.part:Clone()
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Size, p.CFrame, p.Color, p.Material, p.Transparency = m.size * k, g.cf * cf * CF(m.at * k), color, mat or g.mat, tr or 0
		p.Parent = g.model
		return p, CF(m.at * k)
	end
	local GOLD, BONE = hex("FFC94A"), hex("FFF3DF")
	-- вихрь: тьма, два слоя рукавов крутятся с разной скоростью, яркая середина дышит. at: середина на грани, r: радиус
	local function vortex(g, at, r)
		local born = os.clock()
		for i, q in { { 1, -1.1, 0.35, 0.15 }, { 0.72, -2.1, 0, 0.5 }, { 0.45, 1.6, 0.1, 0.8 } } do
			if i < 3 or not LOW then
				local p, off = mesh(g, "shrineswirl", at, g.color:Lerp(WHITE, q[4]), M.Neon, r * q[1], q[3])
				moving(g, p, function(t)
					return at * CF(0, 0, 0.04 * i) * ANG(0, 0, (t - born) * q[2] + i) * off
				end)
			end
		end
		local eye = piece(g, V3(0.5, 0.5, 0.5), at, g.color:Lerp(WHITE, 0.75), M.Neon, 0, SHAPE.Ball)
		table.insert(g.hearts, { p = eye, r = r * 0.34 })
	end
	local function meshDoor(g, side)
		mesh(g, "shrinefill", side, g.deep, M.Neon)
		-- сияние в глубине проёма
		for i = 1, 3 do
			piece(g, V3(0.03, 3.4 - i * 0.75, 2.5 - i * 0.45), side * CF(0, -0.15, 2.45 + i * 0.015) * ANG(0, PI / 2, 0), g.deep:Lerp(g.color, 0.14 * i), M.Neon, 0, SHAPE.Cylinder)
		end
		mesh(g, "shrinedoor", side, g.stone)
		mesh(g, "shrinetrim", side, g.trim, g.trimMat)
		vortex(g, side * CF(0, -0.15, 2.5), 1.32)
		for _, s in { -1, 1 } do
			-- фонарь на крюке: живой огонь в клетке
			table.insert(g.runes, { p = piece(g, V3(0.34, 0.5, 0.34), side * CF(s * 2.3, 0.7, 3.56), g.lamp, M.Neon, 0, SHAPE.Ball), at = s * 1.3, low = 0.3 })
			if g.rank >= 2 then
				mesh(g, "shrinecluster", side * CF(s * 1.95, -2.95, 3.2) * ANG(0, s, 0), g.color:Lerp(WHITE, 0.12), M.Neon, g.rank >= 5 and 0.9 or 0.66)
			end
		end
		-- хранитель над дверью: в мире 1 череп, дальше маска пустого
		if g.rank >= 2 then
			mesh(g, g.world == 1 and "shrineskull" or "shrinemask", side, g.rank >= 5 and GOLD:Lerp(BONE, 0.35) or BONE, M.SmoothPlastic)
			for _, s in { -1, 1 } do
				local eye = g.world == 1 and CF(s * 0.215, 2.56, 3.86) or CF(s * 0.28, 2.44, 3.68)
				table.insert(g.runes, { p = piece(g, V3(0.15, 0.1, 0.06), side * eye * ANG(0, 0, s * 0.35), g.color:Lerp(WHITE, 0.35), M.Neon), at = 0, low = 0 })
			end
		end
		if g.rank >= 4 then
			mesh(g, "shrinehorns", side, g.rank >= 5 and g.trim or BONE, g.rank >= 5 and g.trimMat or M.SmoothPlastic)
		end
	end
	local function meshRoof(g)
		mesh(g, "shrinewell", CF(), g.stone)
		local flat = CF(0, 2.74, 0) * ANG(-PI / 2, 0, 0)
		piece(g, V3(0.1, 3.1, 3.1), CF(0, 2.68, 0) * ANG(0, 0, PI / 2), g.deep, M.Neon, 0, SHAPE.Cylinder)
		vortex(g, flat, 1.45)
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				local at = CF(x * 2.46, 2.98, z * 2.46)
				mesh(g, "shrinespire", at, g.stone, nil, g.rank >= 5 and 1 or 0.72)
				if g.rank >= 3 then
					mesh(g, "shrinefinial", at, g.trim, g.trimMat, g.rank >= 5 and 1 or 0.72)
				end
			end
		end
		if g.rank < 5 then
			return
		end
		-- редкий: дуги над колодцем, под ними парит самоцвет, вверх бьёт свет
		mesh(g, "shrinearcs", CF(), g.trim, g.trimMat)
		local gem, off = mesh(g, "shrinecluster", CF(), g.color:Lerp(WHITE, 0.3), M.Neon, 0.9)
		moving(g, gem, function(t)
			return CF(0, 3.9 + 0.2 * math.sin(t * 1.6), 0) * ANG(0, t * 1.2, 0) * off
		end)
		for i = 1, 2 do
			local high = g.rank >= 6 and 26 or 18
			piece(g, V3(high, 2.2 / i, 2.2 / i), CF(0, 3 + high / 2, 0) * ANG(0, 0, PI / 2), g.color:Lerp(WHITE, i == 2 and 0.5 or 0), M.Neon, i == 2 and 0.88 or 0.94, SHAPE.Cylinder)
		end
	end
	local function meshFrame(g)
		g.stone = g.stone:Lerp(WHITE, 0.3) -- краска в сетке уже с тенями
		local core = piece(g, V3(4.72, 5.3, 4.72), CF(0, -0.2, 0), g.stone:Lerp(BLACK, 0.7))
		core.CanCollide, core.CanQuery = true, true
		g.core = core
		mesh(g, "shrineframe", CF(), g.stone)
		mesh(g, "shrineband", CF(), g.trim, g.trimMat)
	end

	-- ПОРТАЛ: тёмная глубина, сияние и рукава, которые закручиваются внутрь
	local function portal(g, side, c, r, z)
		local arms, segs = math.min(2 + g.rank // 2, LOW and 2 or 4), LOW and 3 or 5
		local born = os.clock()
		pop(disc(g, side, c + V3(0, 0, z), r * 2, g.deep), 0.45)
		pop(disc(g, side, c + V3(0, 0, z + 0.05), r * 1.35, g.deep:Lerp(g.color, 0.4), 0.3), 0.6)
		local eye = disc(g, side, c + V3(0, 0, z + 0.14), r * 0.5, g.color:Lerp(WHITE, 0.65))
		pop(eye, 0.75)
		local twist, reach = 2.3, r * 0.76
		for a = 0, arms - 1 do
			for s = 0, segs - 1 do
				local u = (s + 0.5) / segs
				local rr = r * 0.2 + reach * u
				local len = math.sqrt(reach ^ 2 + (rr * twist) ^ 2) / segs * 1.25
				local lean = math.atan2(rr * twist, reach)
				local p = piece(g, V3(len, r * (0.24 - 0.15 * u), 0.06), side, g.color:Lerp(WHITE, 0.55 * (1 - u)), M.Neon, 0.1 + 0.45 * u * u)
				moving(g, p, function(t)
					local grow = math.min(1, (t - born) / 0.7)
					local ang = a / arms * PI * 2 + u * twist - t * 1.5
					return side * CF(c.X, c.Y, z + 0.1) * ANG(0, 0, ang) * CF(rr * grow * (2 - grow), 0, 0) * ANG(0, 0, lean)
				end)
			end
		end
	end

	local function crystal(g, cf, h)
		piece(g, V3(0.3, h, 0.3), cf * CF(0, h / 2, 0) * ANG(0, PI / 4, 0), g.color:Lerp(WHITE, 0.15), M.Neon, 0.05)
		piece(g, V3(0.44, h * 0.66, 0.44), cf * CF(0, h * 0.33, 0) * ANG(0, PI / 4, 0), g.color:Lerp(BLACK, 0.25), M.Glass, 0.35)
		if not LOW then
			-- острый кончик: кубик на ребре
			piece(g, V3(0.21, 0.21, 0.21), cf * CF(0, h, 0) * ANG(0, PI / 4, 0) * ANG(PI / 4, 0, 0) * ANG(0, 0, 0.615), g.color:Lerp(WHITE, 0.45), M.Neon)
		end
	end

	-- ДВЕРЬ в боковой стене
	local function door(g, side)
		local r, top = 1.42, 0.62 -- полуширина двери и центр арки
		piece(g, V3(r * 2, top + 2.4, 0.08), side * CF(0, (top - 2.4) / 2, 2.42), g.deep:Lerp(BLACK, 0.25), M.Neon)
		disc(g, side, V3(0, top, 2.42), r * 2, g.deep:Lerp(BLACK, 0.25))
		portal(g, side, V3(0, 0.02, 0), r, 2.48)
		-- кладка: косяки и камни арки, замковый камень с самоцветом
		local jambs, arch = LOW and 1 or 3, LOW and 5 or 7
		for _, s in { -1, 1 } do
			local h = (top + 2.38) / jambs
			for i = 0, jambs - 1 do
				piece(g, V3(0.52, h - 0.05, 0.56), side * CF(s * 1.66, -2.38 + h * (i + 0.5), 2.64), tone(g, i + s + 1))
			end
		end
		for i = 0, arch - 1 do
			local a = (i + 0.5) / arch * PI
			piece(g, V3(0.5, PI * 1.68 / arch - 0.03, 0.56), side * CF(math.cos(a) * 1.68, top + math.sin(a) * 1.68, 2.64) * ANG(0, 0, a), tone(g, i))
		end
		piece(g, V3(0.86, 0.95, 0.72), side * CF(0, 2.42, 2.76), g.trim, g.trimMat)
		piece(g, V3(0.46, 0.46, 0.3), side * CF(0, 2.42, 3.1) * ANG(0, 0, PI / 4), g.color:Lerp(WHITE, 0.25), M.Neon)
		-- порог и ступенька в открытый блок
		piece(g, V3(3.2, 0.26, 0.9), side * CF(0, -2.87, 3.3), tone(g, 0))
		piece(g, V3(3.3, 0.12, 0.2), side * CF(0, -2.32, 2.92), g.trim, g.trimMat)
		-- фонари на столбах
		for _, s in { -1, 1 } do
			local at = side * CF(s * 2.42, 0.55, 3.24)
			piece(g, V3(0.3, 0.5, 0.3), at, g.lamp, M.Neon)
			piece(g, V3(0.52, 0.14, 0.52), at * CF(0, 0.32, 0), g.trim, g.trimMat)
			piece(g, V3(0.44, 0.12, 0.44), at * CF(0, -0.31, 0), g.trim, g.trimMat)
			if not LOW then
				piece(g, V3(0.12, 0.12, 0.5), at * CF(0, 0.5, -0.16), g.trim, g.trimMat)
				piece(g, V3(0.1, 0.24, 0.1), at * CF(0, 0.43, 0), g.trim, g.trimMat)
			end
			if g.rank >= 2 then
				crystal(g, side * CF(s * 2.15, -2.95, 3.2) * ANG(0.12, 0, -s * 0.18), 1.15)
				if not LOW then
					crystal(g, side * CF(s * 2.62, -2.95, 3.3) * ANG(0.2, 0.4, -s * 0.42), 0.72)
				end
			end
			-- руны на столбах мерцают снизу вверх
			for i = 1, g.rank >= 3 and (LOW and 2 or 3) or 0 do
				local y = i == 1 and -1.5 or i == 2 and -0.7 or 1.55
				local q = piece(g, V3(0.34, 0.34, 0.06), side * CF(s * 2.42, y, 3.01) * ANG(0, 0, PI / 4), g.color, M.Neon)
				piece(g, V3(0.16, 0.16, 0.08), side * CF(s * 2.42, y, 3.01) * ANG(0, 0, PI / 4), g.stone:Lerp(BLACK, 0.3))
				table.insert(g.runes, { p = q, at = i * 0.8 })
			end
			if g.rank >= 5 then
				piece(g, V3(0.1, 4.3, 0.1), side * CF(s * 1.93, 0, 3.0), g.trim, g.trimMat)
			end
		end
	end

	-- КОЛОДЕЦ сверху (и снизу): портал вровень с камнем, вокруг кладка
	local function well(g, side, up)
		local r, n = 1.72, (LOW or not up) and 8 or 12
		piece(g, V3(3.8, 3.8, 0.3), side * CF(0, 0, 2.62), g.stone:Lerp(BLACK, 0.25))
		if up then
			portal(g, side, V3(), r, 2.8)
		else
			-- снизу смотрят редко: хватит сияния без рукавов
			disc(g, side, V3(0, 0, 2.8), r * 2, g.deep)
			disc(g, side, V3(0, 0, 2.85), r * 0.9, g.color:Lerp(WHITE, 0.3))
		end
		for i = 0, n - 1 do
			local a = i / n * PI * 2
			piece(g, V3(0.46, PI * 3.9 / n - 0.05, 0.34), side * CF(math.cos(a) * 1.94, math.sin(a) * 1.94, 2.86) * ANG(0, 0, a), tone(g, i))
		end
		if not up then
			return
		end
		for _, x in { -1, 1 } do
			for _, y in { -1, 1 } do
				local at = side * CF(x * 2.4, y * 2.4, 3)
				if g.rank >= 5 then
					-- обелиск: три ступени и горящая вершина
					local k = g.rank >= 6 and 1.35 or 1
					piece(g, V3(0.86, 0.86, 0.4 * k), at * CF(0, 0, 0.2 * k), g.trim, g.trimMat)
					piece(g, V3(0.56, 0.56, 0.9 * k), at * CF(0, 0, 0.85 * k), tone(g, 0))
					piece(g, V3(0.66, 0.66, 0.12), at * CF(0, 0, 1.3 * k), g.trim, g.trimMat)
					local tip = piece(g, V3(0.4, 0.4, 0.4), at, g.color:Lerp(WHITE, 0.3), M.Neon)
					moving(g, tip, function(t)
						return at * CF(0, 0, 1.85 * k + math.sin(t * 2 + x + y * 2) * 0.12) * ANG(t * 1.3, 0.8, t)
					end)
				else
					piece(g, V3(0.8, 0.8, 0.16), at * CF(0, 0, 0.04), g.trim, g.trimMat)
					piece(g, V3(0.44, 0.44, 0.24), at * CF(0, 0, 0.1) * ANG(0, 0, PI / 4), g.rank >= 3 and g.color:Lerp(WHITE, 0.2) or g.lamp, M.Neon)
				end
			end
		end
		if g.rank < 5 then
			return
		end
		-- столб света и кольцо над колодцем: редкий данж видно издалека
		local high = g.rank >= 6 and 20 or 14
		for i = 1, 2 do
			piece(g, V3(high, 2.8 / i, 2.8 / i), side * CF(0, 0, 3 + high / 2) * ANG(0, PI / 2, 0), g.color:Lerp(WHITE, i == 2 and 0.5 or 0), M.Neon, i == 2 and 0.86 or 0.92, SHAPE.Cylinder)
		end
		for ring = 1, g.rank >= 6 and 2 or 1 do
			local m = LOW and 6 or 10
			for i = 0, m - 1 do
				local gold = i % 2 == 0
				local p = piece(g, gold and V3(0.2, 0.86, 0.2) or V3(0.3, 0.3, 0.3), side, gold and g.trim or g.color:Lerp(WHITE, 0.3), gold and g.trimMat or M.Neon)
				moving(g, p, function(t)
					local a = i / m * PI * 2 + t * (ring == 1 and 0.7 or -0.9)
					return side * CF(0, 0, 3.4 + ring * 1.3 + math.sin(t * 1.4 + ring) * 0.18) * ANG(0.12 * math.sin(t), 0.12 * math.cos(t), a) * CF(2.6 - ring * 0.5, 0, 0)
				end)
			end
		end
	end

	-- каркас: тёмная сердцевина и рама по всем рёбрам. Рама закрывает щели, за камнем пусто
	local function frame(g)
		local core = piece(g, V3(4.72, 4.72, 4.72), CF(), g.stone:Lerp(BLACK, 0.4))
		-- камера не должна залетать внутрь: сам серверный камень невидим и её не держит
		core.CanCollide, core.CanQuery = true, true
		g.core = core
		for x = -1, 1, 2 do
			for z = -1, 1, 2 do
				piece(g, V3(1.16, 6, 1.16), CF(x * 2.42, 0, z * 2.42), tone(g, x + z + 3))
				for _, y in { -2.64, 2.64 } do
					piece(g, V3(1.36, 0.72, 1.36), CF(x * 2.35, y, z * 2.35), g.rank >= 5 and g.trim or tone(g, 0), g.rank >= 5 and g.trimMat or nil)
				end
			end
			for _, y in { -2.69, 2.69 } do
				piece(g, V3(3.8, 0.62, 0.68), CF(0, y, x * 2.66), tone(g, 1))
				piece(g, V3(0.68, 0.62, 3.8), CF(x * 2.66, y, 0), tone(g, 1))
			end
		end
	end

	local list = {} -- [номер] = { p, rank, model, parts, at, runes, faces }
	local function build(p)
		local rank = math.clamp(p:GetAttribute("rank") or 1, 1, #STYLE)
		local s = STYLE[rank]
		local color = Heroes.Rarities[rank].color
		local h, sat, v = color:ToHSV()
		local g = {
			p = p, rank = rank, cf = p.CFrame, mat = rank >= 5 and M.Marble or rank == 1 and M.Cobblestone or M.Slate,
			color = color, deep = Color3.fromHSV(h, math.min(1, sat * 1.25 + 0.1), v * 0.3), lamp = s.lamp or color:Lerp(WHITE, 0.35),
			stone = s.stone:Lerp(p.Color, 0.18), trim = s.trim, trimMat = s.trimMat,
			model = Instance.new("Model"), parts = {}, at = {}, runes = {}, hearts = {}, faces = {}, blocks = p.Parent, fine = Props.models.shrineframe ~= nil,
		}
		local plot = g.blocks and g.blocks.Parent
		g.world = plot and plot:GetAttribute("World") or 1
		if g.fine then
			meshFrame(g)
		else
			frame(g)
		end
		g.model.Parent = folder
		p.Transparency = 1
		return g
	end
	local function openFace(g, i)
		g.faces[i] = true
		local s = SIDES[i]
		if g.fine and s.up then
			meshRoof(g)
		elseif g.fine and not s.flat then
			meshDoor(g, s.cf)
		elseif s.flat then
			well(g, s.cf, s.up)
		else
			door(g, s.cf)
		end
		-- искры вылетают из портала
		local src = piece(g, V3(2.4, 2.4, 0.1), s.cf * CF(0, 0, 2.7), WHITE, nil, 1)
		local e = kit.emitter(src, { color = g.color:Lerp(WHITE, 0.4), color2 = g.color, size = 0.34, life = 1.6, speed = 2.6, rate = 4 + g.rank * 1.5, up = 1.2 })
		e.EmissionDirection, e.SpreadAngle, e.Drag = Enum.NormalId.Back, Vector2.new(22, 22), 1
	end

	local function flash(g)
		local pos = g.cf.Position
		kit.light(pos + V3(0, 4, 0), g.color, 26 + g.rank * 2, 4, 0.7)
		kit.puff(pos, 14 + g.rank * 4, { color = g.color:Lerp(WHITE, 0.4), color2 = g.color, size = 0.9, life = 0.8, speed = 22, up = 6 })
		Fx.chunks(pos, g.stone, 8, 18)
	end
	local function drop(g)
		g.model:Destroy()
		if g.p.Parent then
			g.p.Transparency = 0
		end
	end

	-- ПАДЕНИЕ. Сервер переставил деталь ниже: святилище летит за ней, бьётся о дно, один раз подпрыгивает
	local GRAVITY = 110
	local function shove(g, cf)
		local move = cf * g.cf:Inverse()
		local list, to = {}, {}
		for _, p in g.model:GetDescendants() do
			if p:IsA("BasePart") then
				table.insert(list, p)
				table.insert(to, move * p.CFrame)
			end
		end
		g.cf = cf
		workspace:BulkMoveTo(list, to, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local function sink(g, dt)
		local goal = g.p.CFrame.Position
		if not g.v then
			g.v, g.core.CanCollide = 0, false -- на лету никого не толкает
			Fx.sound("crunch", 0.7)
		end
		g.v += GRAVITY * dt
		local y = g.cf.Position.Y - g.v * dt
		if y > goal.Y then
			return shove(g, g.p.CFrame + V3(0, y - goal.Y, 0))
		end
		local hard = g.v
		if hard > 30 and not g.hop then
			g.hop, g.v = true, -hard * 0.16
			shove(g, g.p.CFrame + V3(0, 0.01, 0))
			local floor = goal - V3(0, 2.9, 0)
			local k = math.clamp(hard / 90, 0.4, 1)
			Fx.Dust.ring(floor, 7, k)
			Fx.hoop(CF(floor + V3(0, 0.2, 0)), 3, 13, 0.5, g.color, 1)
			Fx.chunks(floor, g.stone, 14, 26)
			kit.light(goal, g.color, 30, 4, 0.5)
			Fx.addShake(0.7 * k, goal)
			Fx.sound("heavy", 0.75)
		elseif hard >= 0 then
			g.v, g.hop, g.core.CanCollide = nil, nil, true
			shove(g, g.p.CFrame)
		end
	end
	-- модели собрались: святилища из простых деталей строим заново
	task.spawn(function()
		Props.shrine()
	end)

	-- все входы, которые сейчас есть в мире: их же читает подсказка данжа в Main.client
	function Gates.all()
		return CollectionService:GetTagged("Gate")
	end

	local slow = 0
	local parts, cfs = {}, {}
	function Gates.step(dt, eye)
		slow -= dt
		if slow <= 0 then
			slow = 0.2
			for i = #list, 1, -1 do
				local g = list[i]
				local gone = not g.p.Parent
				if not gone and not g.fine and Props.models.shrineframe then
					drop(g)
					table.remove(list, i)
				elseif gone or (g.cf.Position - eye).Magnitude > DROP then
					-- данж пройден или сломан: святилище рассыпается. Сменили мир: просто исчезает
					if gone and g.blocks.Parent and (g.cf.Position - eye).Magnitude < 90 then
						flash(g)
					end
					drop(g)
					table.remove(list, i)
				end
			end
			for _, p in Gates.all() do
				if p.Parent and (p.CFrame.Position - eye).Magnitude < BUILD then
					local g
					for _, one in list do
						if one.p == p then
							g = one
						end
					end
					if not g then
						g = build(p)
						table.insert(list, g)
						-- вспышка только в первый раз, а не при каждом возвращении
						if not p:GetAttribute("lit") then
							p:SetAttribute("lit", true)
							flash(g)
						end
					end
					local open = p:GetAttribute("open") or 0
					for i = 1, 6 do
						if not g.faces[i] and bit32.btest(open, bit32.lshift(1, i - 1)) then
							openFace(g, i)
						end
					end
				end
			end
		end
		for _, g in list do
			if g.p.Parent and (g.v or g.p.CFrame.Position.Y < g.cf.Position.Y - 0.05) then
				sink(g, math.min(dt, 0.05))
			end
		end
		local t = os.clock()
		table.clear(parts)
		table.clear(cfs)
		for _, g in list do
			if (g.cf.Position - eye).Magnitude < MOVE then
				for i, p in g.parts do
					table.insert(parts, p)
					table.insert(cfs, g.cf * g.at[i](t))
				end
				for _, r in g.runes do
					local low = r.low or 0.35
					r.p.Transparency = low - low * math.sin(t * 2.4 - r.at)
				end
				for _, h in g.hearts do
					h.p.Size = Vector3.one * h.r * (1 + 0.16 * math.sin(t * 3.1))
				end
			end
		end
		if #parts > 0 then
			workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		end
	end

	return Gates
end
