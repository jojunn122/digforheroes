-- УКРАШЕНИЯ КАРТЫ: пальмы, скалы, кораллы, кристаллы, корабли. Всё из простых деталей.
-- Одни и те же ставят сервер (острова игроков, порт) и клиент (горизонт, берег чужого мира).
-- Каждая функция: (папка, место, размер, случайность, ...). Место смотрит вверх, -Z это перёд.
-- Пальмы, палатки, корабль, облака и прочее сложное есть ещё и гладкими моделями из треугольников (Map*Mesh, их пишет
-- tools/model/map_forms.py). Модели умеет ставить только клиент: Props.load, потом Props.put. Нет модели: та же вещь из деталей.
local MeshKit = require(script.Parent.MeshKit)
local Layout = require(script.Parent.Layout)
local Props = { models = {}, tops = {}, ready = false }

local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local rad, sin, cos, pi = math.rad, math.sin, math.cos, math.pi
local TAU = pi * 2

local function tint(c)
	return type(c) == "string" and Color3.fromHex(c) or c
end
local function shade(c, k)
	c = tint(c)
	return Color3.new(math.clamp(c.R * k, 0, 1), math.clamp(c.G * k, 0, 1), math.clamp(c.B * k, 0, 1))
end
Props.shade = shade

-- o.solid: об деталь можно удариться и она даёт тень. o.shadow: только тень. o.t: прозрачность
local function add(f, size, cf, color, mat, o)
	local p = Instance.new(o and o.class or "Part")
	p.Anchored = true
	local solid = o ~= nil and o.solid == true
	p.CanCollide, p.CastShadow = solid, solid or o ~= nil and o.shadow == true
	p.CanTouch, p.CanQuery = false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if o and o.shape then
		p.Shape = o.shape
	end
	p.Size, p.CFrame = size, cf
	p.Color, p.Material = tint(color), mat or M.SmoothPlastic
	if o and o.t then
		p.Transparency = o.t
	end
	if o and o.name then
		p.Name = o.name
	end
	p.Parent = f
	return p
end
Props.add = add

local SOLID, SHADOW = { solid = true }, { shadow = true }
Props.SOLID, Props.SHADOW = SOLID, SHADOW

-- круглая плита: верх на cf, толщина h
local function disc(f, cf, r, h, color, mat, o)
	local q = o and table.clone(o) or {}
	q.shape = CYL
	return add(f, V(h, r * 2, r * 2), cf * CF(0, -h / 2, 0) * A(0, 0, pi / 2), color, mat, q)
end
Props.disc = disc

-- столбик между двумя точками, круглый или квадратный
local function rod(f, a, b, w, color, mat, o)
	local d = b - a
	local up = math.abs(d.Unit.Y) > 0.98 and Vector3.xAxis or Vector3.yAxis
	local cf = CFrame.lookAt((a + b) / 2, b, up)
	if o and o.shape == CYL then
		return add(f, V(d.Magnitude, w, w), cf * A(0, pi / 2, 0), color, mat, o)
	end
	return add(f, V(w, w, d.Magnitude), cf, color, mat, o)
end
Props.rod = rod
local ROUND, ROUNDSOLID = { shape = CYL }, { shape = CYL, solid = true }

-- кольцо из n кусков вокруг оси Z места
local function ring(f, cf, r, n, w, t, color, mat, o)
	local len = 2 * r * math.tan(pi / n) + w * 0.12
	for i = 0, n - 1 do
		add(f, V(w, len, t), cf * A(0, 0, i / n * TAU) * CF(r, 0, 0), type(color) == "table" and color[i % #color + 1] or color, mat, o)
	end
end
Props.ring = ring

-------------------------------------------------------------------------------
-- МОДЕЛИ. Порядок файлов это порядок загрузки: сначала то, что рядом с игроком
local FILES = { "MapHallMesh", "MapRoofMesh", "MapKrakenMesh", "MapStallMesh", "MapShopMesh", "MapInkMesh", "MapPalmMesh", "MapCampMesh", "MapLootMesh", "MapTownMesh", "MapShipMesh", "MapSkyMesh", "MapSkiesMesh", "MapIsleMesh", "MapIslesMesh", "MapLandMesh", "MapHuecoMesh", "MapPalaceMesh", "MapWildMesh" }
-- порт мира 2 (client/Haunt): в других мирах не грузим
Props.CRYPT = { "MapDreadMesh", "MapMawMesh", "MapCryptMesh", "MapFaneMesh", "MapCrownMesh", "MapLordMesh", "MapCultMesh", "MapMaskMesh" }
-- обо что в модели можно удариться: невидимые бруски { размер, место } при k = 1. Сами модели проходимые
local HARD = {
	palm1 = { { V(1.5, 11, 1.5), CF(0.5, 4.5, 0) * A(0, 0, -0.16) } },
	bare1 = { { V(1.5, 5, 1.5), CF(0.4, 2, 0.2) } },
	bare2 = { { V(1.5, 5, 1.5), CF(-0.4, 2, -0.2) } },
	bare3 = { { V(1.5, 5, 1.5), CF(0.4, 2, 0.2) } },
	barelow = { { V(1.5, 5, 1.5), CF(0.4, 2, 0.2) } },
	whitegate1 = { { V(3, 9, 8.6), CF(-4.2, 4, 0) }, { V(3, 9, 8.6), CF(4.2, 4, 0) }, { V(12.4, 3.2, 9.2), CF(0, 9.2, 0) }, { V(5.6, 8, 0.6), CF(0, 4, 2.6) }, { V(8.6, 0.8, 3.4), CF(0, -0.05, -5.6) } },
	ruin1 = { { V(3.6, 13, 3.6), CF(-4.4, 6, 1.6) }, { V(3.6, 8, 3.6), CF(3.8, 3.6, 2.4) }, { V(3.4, 4, 3.4), CF(0.4, 1.8, 4.6) }, { V(4, 2, 3.4), CF(1.4, 1, -2.6) }, { V(2.8, 1.8, 2.8), CF(-3.4, 0.8, -3.8) } },
	ribs1 = { { V(1.2, 8, 16), CF(-4.1, 3, 0) }, { V(1.2, 8, 16), CF(4.1, 3, 0) } },
	bonemask1 = { { V(9.6, 11, 5.4), CF(0, 5, -0.8) } },
	crystal1 = { { V(2.6, 9, 2.6), CF(0, 4, 0) } },
	obelisk1 = { { V(4.6, 2, 4.6), CF(0, 0.6, 0) }, { V(2.8, 12, 2.8), CF(0, 6.6, 0) } },
	shards1 = { { V(4, 5, 4), CF(0, 2, 0) } },
	rocks1 = { { V(3.8, 3.4, 3.8), CF(0, 1, 0) }, { V(2.6, 2.4, 2.6), CF(2.6, 0.5, 0.8) } },
	mesa1 = { { V(44, 30, 40), CF(0, 12, 0) } },
	palm2 = { { V(1.5, 12, 1.5), CF(0, 5, 0) } },
	palm3 = { { V(1.5, 10, 1.5), CF(0.8, 4, 0) * A(0, 0, -0.26) } },
	barrel1 = { { V(2.4, 3.2, 2.4), CF(0, 1.6, 0) } },
	crate1 = { { V(2.7, 2.7, 2.7), CF(0, 1.35, 0) } },
	chest1 = { { V(3.7, 1.9, 2.6), CF(0, 0.95, 0) } },
	loot1 = { { V(7, 2.4, 6), CF(0, 0.9, 0) } },
	fire1 = { { V(3.2, 0.8, 3.2), CF(0, 0.3, 0) } },
	tent1 = { { V(0.4, 7.8, 9.6), CF(-2.3, 3.2, 0) * A(0, 0, -0.61) }, { V(0.4, 7.8, 9.6), CF(2.3, 3.2, 0) * A(0, 0, 0.61) } },
	brazier1 = { { V(2.8, 5.4, 2.8), CF(0, 2.7, 0) } },
	cannon1 = { { V(4.4, 3.4, 8), CF(0, 1.7, -0.6) } },
	balls1 = { { V(5, 2.4, 5), CF(0, 1.2, 0) } },
	anchor1 = { { V(9.6, 11, 1.6), CF(0, 5.5, 0) } },
	rack1 = { { V(5.8, 5.2, 2), CF(0, 2.6, 0) } },
	tent2 = {},
	tower1 = { { V(7, 15, 7), CF(0, 7, 0) } },
	wreck1 = { { V(1.4, 5, 16), CF(-4.4, 2, 0) }, { V(1.4, 5, 16), CF(4.4, 2, 0) } },
	tavern1 = { { V(17.6, 1.4, 15.4), CF(0, 0.23, 0) }, { V(13, 8, 0.6), CF(0, 4, 6.4) }, { V(0.6, 8, 9), CF(-6.4, 4, 1.9) }, { V(0.6, 8, 9), CF(6.4, 4, 1.9) }, { V(4.6, 8, 0.6), CF(-4.2, 4, -2.6) }, { V(4.6, 8, 0.6), CF(4.2, 4, -2.6) } },
}
for i = 0, 5 do -- шатёр круглый: стенка кругом, спереди вход
	table.insert(HARD.tent2, { V(7.6, 7.2, 0.5), A(0, (i - 2.5) * rad(50) + pi, 0) * CF(0, 3.6, -7.6) })
end

-- собрать модели из этих файлов
local function fetch(list)
	for _, name in list do
		local m = script.Parent:FindFirstChild(name)
		local data = m and require(m)
		if data then
			MeshKit.load(name, data)
			for _, k in MeshKit.kits[name] or {} do
				Props.models[k.joint] = k -- имя модели
			end
			for k, v in data.tops or {} do
				Props.tops[k] = v
			end
		end
		if not MeshKit.kits[name] then
			break -- дальше будет то же самое
		end
	end
end
-- модели карты. Зовёт клиент, один раз. first: какие файлы нужны этому миру раньше остальных. После неё Props.ready = true,
-- даже если Mesh API выключен и моделей нет
function Props.load(first)
	local list = table.clone(FILES)
	for i, name in first or {} do
		table.insert(list, i, table.remove(list, table.find(list, name)))
	end
	fetch(list)
	Props.ready = true
end
-- маска Tolm: её надевают на героя в любом мире. Main зовёт один раз, когда она кому-то понадобилась
function Props.mask()
	fetch({ "TolmMaskMesh" })
end
-- вход в данж под землёй (client/Gates). Вернёт true, если собрался
function Props.shrine()
	fetch({ "MapShrineMesh" })
	return Props.models.shrineframe ~= nil
end
-- модели страшного порта. Вернёт true, если собрались
function Props.crypt()
	fetch(Props.CRYPT)
	return Props.models.fane1 ~= nil
end
-- модели крепости мирового босса: они нужны позже остальных. Вернёт true, если собрались
function Props.fort()
	fetch({ "MapFortMesh", "MapGateMesh", "MapArmsMesh", "MapKeepMesh", "MapReefMesh", "MapKingMesh", "MapSailMesh" })
	return Props.models.fortskull1 ~= nil
end
-- можно ли уже строить из моделей этого файла (или ждать больше нечего)
function Props.have(file)
	return Props.ready or MeshKit.kits[file] ~= nil
end

-- поставить модель. o.color: оттенок, o.shadow = false: без тени, o.soft: без опоры
function Props.put(f, name, cf, k, o)
	local m = Props.models[name]
	local p = m.part:Clone()
	p.Name = name
	p.Size, p.CFrame = m.size * k, cf * CF(m.at * k)
	p.CastShadow = not (o and o.shadow == false)
	if o and o.color then
		p.Color = tint(o.color)
	end
	p.Parent = f
	for _, h in not (o and o.soft) and HARD[name] or {} do
		local q = add(f, h[1] * k, cf * CF(h[2].Position * k) * h[2].Rotation, "FFFFFF", nil, SOLID)
		q.Transparency, q.CastShadow, q.Name = 1, false, "Hard"
	end
	return p
end

-- Вещь сервера, у которой есть модель: build складывает её из деталей в отдельную папку, а клиент, когда модель готова,
-- прячет детали и ставит модель на то же место (Scenery). Опора остаётся от деталей
function Props.swap(root, name, cf, k, build)
	local f = Instance.new("Folder")
	f.Name = name
	f:SetAttribute("At", cf)
	f:SetAttribute("K", k)
	local keep = Props.models
	Props.models = {} -- в тестах сервер и клиент живут вместе: серверу модели не показываем
	build(f)
	Props.models = keep
	f.Parent = root
end

-------------------------------------------------------------------------------
-- Мир 1: море и пираты

-- возвращает крону и место, вокруг которого она качается
function Props.palm(f, cf, k, rng, few)
	if Props.models.palm1 then
		local i = rng:NextInteger(1, 3)
		cf *= A(0, rng:NextNumber(0, TAU), 0)
		k *= 0.86
		Props.put(f, "palm" .. i, cf, k)
		local top = cf * CF(Props.tops["palm" .. i] * k)
		if few then
			return Props.put(f, "crownlow", top * A(0, i, 0), k), top
		end
		return Props.put(f, "crown" .. i, cf, k), top
	end
	local bend = rng:NextNumber(0.07, 0.16)
	local at = cf * CF(0, -0.4, 0)
	for j = 0, 4 do
		local w = (1.7 - j * 0.17) * k
		add(f, V(w, 3 * k, w), at * CF(0, 1.35 * k, 0) * A(0, j * 0.4, 0), j % 2 == 0 and "A37B4C" or "8B6539", M.Wood, SOLID)
		at = at * CF(0, 2.7 * k, 0) * A(-bend, 0, 0)
	end
	-- лист из двух кусков: сначала вверх, потом свисает
	local n = few and 5 or 7
	for j = 0, n - 1 do
		local a = at * A(0, j / n * TAU + 0.3, 0) * A(rad(24 + j % 2 * 8), 0, 0)
		local green = j % 3 == 0 and "4DBB4A" or j % 3 == 1 and "359C40" or "2B8739"
		add(f, V(1.9, 0.3, 3.4) * k, a * CF(0, 0, -1.7 * k), green, M.Grass, SHADOW)
		add(f, V(1.4, 0.26, 3.9) * k, a * CF(0, 0, -3.3 * k) * A(rad(-52), 0, 0) * CF(0, 0, -1.8 * k), shade(green, 0.9), M.Grass, SHADOW)
	end
	for j = 0, few and 0 or 2 do
		add(f, Vector3.one * 1.1 * k, at * A(0, j * 2.1, 0) * CF(0, -0.5 * k, -0.8 * k), "6B4526", M.Wood, { shape = BALL })
	end
end

function Props.bush(f, cf, k, rng, color)
	if Props.models.bush1 then
		return Props.put(f, "bush" .. rng:NextInteger(1, 2), cf * A(0, rng:NextNumber(0, TAU), 0), k * rng:NextNumber(0.85, 1.15), { shadow = false })
	end
	color = color or "4AA84A"
	for i = 0, 3 do
		add(f, V(2.4, 1.6, 2.2) * k * rng:NextNumber(0.7, 1.1), cf * A(0, i * 1.7, 0) * CF(0.9 * k, 0.6 * k + i % 2 * 0.5, 0) * A(rng:NextNumber(-0.3, 0.3), 0, rng:NextNumber(-0.3, 0.3)), shade(color, 0.85 + i * 0.09), M.Grass)
	end
end

-- пучки травы вокруг места
function Props.grass(f, cf, r, n, rng, k)
	for i = 1, Props.models.grass1 and n or 0 do
		local a = i * 2.4 + rng:NextNumber(-0.5, 0.5)
		Props.put(f, "grass1", cf * A(0, a, 0) * CF(0, 0, -r * rng:NextNumber(0.35, 1)) * A(0, i, 0), (k or 1) * rng:NextNumber(0.7, 1.35), { shadow = false })
	end
end

-- валуны
function Props.rocks(f, cf, k, rng, color, mat)
	if Props.models.rocks1 then
		return Props.put(f, "rocks1", cf * A(0, rng:NextNumber(0, TAU), 0), k * rng:NextNumber(0.85, 1.15), { color = shade(color or "8A8478", 1.2) })
	end
	for i = 0, 3 do
		local s = (4.6 - i * 0.9) * k * rng:NextNumber(0.85, 1.15)
		local at = cf * A(0, i * 1.9 + 0.5, 0) * CF(i == 0 and 0 or 2.5 * k, s * 0.22, 0)
		add(f, V(s, s * 0.85, s * 0.9), at * A(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 3), rng:NextNumber(-0.4, 0.4)), shade(color or "8A8478", 0.85 + i * 0.09), mat or M.Slate, SOLID)
	end
end

-- утёс: высокие глыбы ступенями, сверху трава или что там растёт в этом мире
function Props.cliff(f, cf, k, rng, color, top, mat)
	color = color or "9A8E7C"
	if Props.models.mesa1 then
		Props.put(f, "mesa1", cf * CF(0, -0.4, 0) * A(0, rng:NextNumber(0, TAU), 0), k * 0.21, { color = shade(color, 1.15) })
		return 12 * k
	end
	local set = { { 0, 0, 15, 7.5 }, { 5, 1.4, 10.5, 6 }, { -5, 1, 8, 6 }, { 1.5, -4.4, 5.5, 5.4 }, { -4.5, -4.2, 3.4, 4 } }
	for i, s in set do
		local h, w = s[3] * k * rng:NextNumber(0.88, 1.12), s[4] * k
		local at = cf * CF(s[1] * k, 0, s[2] * k) * A(0, rng:NextNumber(-0.5, 0.5), 0) * A(rng:NextNumber(-0.05, 0.05), 0, rng:NextNumber(-0.05, 0.05))
		add(f, V(w, h + 2, w), at * CF(0, h / 2 - 1, 0), shade(color, 0.82 + i % 3 * 0.1), mat or M.Slate, SOLID)
		add(f, V(w * 0.86, h * 0.42, w * 1.12), at * CF(0, h * 0.2, 0) * A(0, 0.5, 0), shade(color, 0.72 + i % 2 * 0.1), mat or M.Slate, SOLID)
		if top then
			add(f, V(w + 0.7, 0.9, w + 0.7), at * CF(0, h + 0.1, 0), shade(top, 0.92 + i % 2 * 0.12), M.Grass, SHADOW)
		end
	end
	return set[1][3] * k
end

function Props.barrel(f, cf, k)
	if Props.models.barrel1 then
		return Props.put(f, "barrel1", cf, k)
	end
	disc(f, cf * CF(0, 3.2 * k, 0), 1.25 * k, 3.2 * k, "8A5A32", M.WoodPlanks, SOLID)
	for _, y in { 0.7, 2.5 } do
		disc(f, cf * CF(0, (y + 0.17) * k, 0), 1.34 * k, 0.34 * k, "4A4F58", M.Metal)
	end
end

function Props.crate(f, cf, k)
	if Props.models.crate1 then
		return Props.put(f, "crate1", cf, k)
	end
	add(f, V(2.6, 2.6, 2.6) * k, cf * CF(0, 1.3 * k, 0), "B98A55", M.WoodPlanks, SOLID)
	for _, y in { 0.25, 2.35 } do
		add(f, V(2.8, 0.4, 2.8) * k, cf * CF(0, y * k, 0), "7E552F", M.Wood)
	end
end

function Props.chest(f, cf, k, open)
	if open and Props.models.chest1 then
		return Props.put(f, "chest1", cf, k)
	end
	add(f, V(3.6, 1.7, 2.3) * k, cf * CF(0, 0.85 * k, 0), "7A4722", M.WoodPlanks, SOLID)
	for _, x in { -1.3, 1.3 } do
		add(f, V(0.4, 1.8, 2.4) * k, cf * CF(x * k, 0.86 * k, 0), "FFCF33", M.Metal)
	end
	local lid = cf * CF(0, 1.7 * k, 1.1 * k) * A(open and rad(62) or 0, 0, 0)
	add(f, V(3.7, 0.9, 2.4) * k, lid * CF(0, 0.45 * k, -1.1 * k), "8E562B", M.WoodPlanks)
	if open then
		add(f, V(3, 0.7, 1.7) * k, cf * CF(0, 1.75 * k, 0) * A(0.1, 0.1, 0.08), "FFD94A", M.Neon)
		for i = 0, 2 do
			add(f, Vector3.one * 0.6 * k, cf * CF((i - 1) * k, 2.2 * k, (i % 2 - 0.5) * 0.7 * k) * A(i, i, 0), i == 1 and "FF4B5C" or "3FE0B0", M.Neon)
		end
	end
end

function Props.torch(f, cf, k)
	add(f, V(0.5, 5, 0.5) * k, cf * CF(0, 2.5 * k, 0), "5A3A1E", M.Wood, SOLID)
	add(f, V(1.1, 0.7, 1.1) * k, cf * CF(0, 5 * k, 0), "3A3F4D", M.Metal)
	local fire = add(f, V(0.8, 1.3, 0.8) * k, cf * CF(0, 5.9 * k, 0) * A(0, 0.7, 0), "FFB03A", M.Neon)
	add(f, V(0.4, 0.9, 0.4) * k, cf * CF(0, 6.8 * k, 0) * A(0, 0.2, 0.1), "FFE27A", M.Neon)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = 16, 1, fire.Color
	l.Parent = fire
end

-- вышка дозорного
-- флагшток с флагом игры. Полотнище возвращаем: клиент его колышет
function Props.flag(f, cf, k, pole)
	if not Props.models.flag1 then
		return
	end
	rod(f, cf * V(0, -0.5, 0), cf * V(0, pole, 0), 0.42 * k, "5A3A1E", M.Wood, ROUND)
	add(f, Vector3.one * 0.8 * k, cf * CF(0, pole, 0), "FFCF33", M.Metal, { shape = BALL })
	local at = cf * CF(0, pole - 3 * k, 0)
	return Props.put(f, "flag1", at, k), at
end

function Props.tower(f, cf, k, rng)
	if Props.models.tower1 then
		return Props.put(f, "tower1", cf, k)
	end
	local W, D = "8B5E3C", "5A3A1E"
	for _, x in { -1, 1 } do
		for _, z in { -1, 1 } do
			rod(f, (cf * CF(x * 4 * k, -0.5, z * 4 * k)).Position, (cf * CF(x * 2.8 * k, 14 * k, z * 2.8 * k)).Position, 0.8 * k, D, M.Wood, SOLID)
		end
		rod(f, (cf * CF(x * 3.8 * k, 2 * k, -3.8 * k)).Position, (cf * CF(x * 3.2 * k, 9 * k, 3.2 * k)).Position, 0.4 * k, W, M.Wood)
		rod(f, (cf * CF(-3.8 * k, 2 * k, x * 3.8 * k)).Position, (cf * CF(3.2 * k, 9 * k, x * 3.2 * k)).Position, 0.4 * k, W, M.Wood)
	end
	add(f, V(8.4, 0.6, 8.4) * k, cf * CF(0, 14 * k, 0), "A97448", M.WoodPlanks, SOLID)
	for _, s in { -1, 1 } do
		add(f, V(8.4, 1.8, 0.35) * k, cf * CF(0, 15.4 * k, s * 4 * k), W, M.WoodPlanks)
		add(f, V(0.35, 1.8, 8.4) * k, cf * CF(s * 4 * k, 15.4 * k, 0), W, M.WoodPlanks)
		for _, z in { -1, 1 } do
			add(f, V(0.5, 6.5, 0.5) * k, cf * CF(s * 3.8 * k, 17.4 * k, z * 3.8 * k), D, M.Wood)
		end
	end
	-- крыша из пальмовых листьев
	for i = 0, 2 do
		local w = (10.4 - i * 3.3) * k
		add(f, V(w, 1.2 * k, w), cf * CF(0, (20.8 + i * 1.1) * k, 0) * A(0, i * 0.12, 0), i % 2 == 0 and "C9A45A" or "B58F48", M.Grass, SHADOW)
	end
	add(f, V(0.35, 5, 0.35) * k, cf * CF(0, 26 * k, 0), D, M.Wood)
	add(f, V(0.2, 2.2, 3.6) * k, cf * CF(0, 27.2 * k, 1.9 * k), "D8323C", M.Fabric)
	-- лестница
	for i = 0, 6 do
		add(f, V(2, 0.3, 0.4) * k, cf * CF(0, (1.4 + i * 1.9) * k, (-4.6 + i * 0.12) * k), "A97448", M.Wood)
	end
	for _, x in { -1, 1 } do
		rod(f, (cf * CF(x * k, 0, -4.7 * k)).Position, (cf * CF(x * k, 14.6 * k, -3.8 * k)).Position, 0.35 * k, D, M.Wood)
	end
end

-- нос разбитого корабля, торчит из песка
function Props.wreck(f, cf, k)
	if Props.models.wreck1 then
		return Props.put(f, "wreck1", cf * A(0, pi / 2, 0) * CF(0, -0.6, 0), k)
	end
	local hull = cf * CF(0, 1 * k, 1 * k) * A(rad(24), 0, rad(9))
	for i = 0, 4 do
		local w = (6.4 - i * 1.15) * k
		local z = (2.5 - i * 2.3) * k
		add(f, V(0.6 * k, (5.2 + i * 0.5) * k, 2.4 * k), hull * CF(-w / 2, 1.5 * k, z) * A(0, rad(-13), rad(14)), i % 2 == 0 and "6E4A2C" or "5D3E25", M.WoodPlanks, SOLID)
		add(f, V(0.6 * k, (5.2 + i * 0.5) * k, 2.4 * k), hull * CF(w / 2, 1.5 * k, z) * A(0, rad(13), rad(-14)), i % 2 == 0 and "5D3E25" or "6E4A2C", M.WoodPlanks, SOLID)
		if i < 4 then
			add(f, V(w + 1 * k, 0.5 * k, 2 * k), hull * CF(0, 2.6 * k, z), "8B6239", M.WoodPlanks, SOLID)
		end
	end
	-- рёбра сзади, обшивку там сорвало
	for i = 0, 1 do
		for _, s in { -1, 1 } do
			rod(f, (hull * CF(0, -1.5 * k, (4.6 + i * 2.2) * k)).Position, (hull * CF(s * 3.6 * k, 4 * k, (4.6 + i * 2.2) * k)).Position, 0.6 * k, "4A3120", M.Wood)
		end
	end
	rod(f, (hull * CF(0, 4 * k, -7 * k)).Position, (hull * CF(0, 6.5 * k, -14 * k)).Position, 0.8 * k, "8B6239", M.Wood, SOLID)
	rod(f, (hull * CF(0, 2 * k, -1 * k)).Position, (hull * CF(1 * k, 16 * k, 0)).Position, 1 * k, "7A5230", M.Wood, SOLID)
	add(f, V(8, 0.5, 0.5) * k, hull * CF(0.7 * k, 12 * k, 0) * A(0, 0, 0.2), "7A5230", M.Wood)
	add(f, V(5.4, 5, 0.2) * k, hull * CF(0.4 * k, 9.2 * k, 0) * A(0.1, 0, 0.14), "E9DFC8", M.Fabric, SHADOW)
end

-- палатка, костёр и сундук
-- костёр: камни и поленья, пламя и свет
function Props.fire(f, cf, k)
	Props.put(f, "fire1", cf, k)
	local glow = Props.put(f, "flame1", cf, 0.95 * k, { shadow = false })
	local core = Props.put(f, "flame2", cf * CF(0, 0, -0.35 * k), 0.95 * k, { shadow = false })
	glow.Material, core.Material = M.Neon, M.Neon
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = 20, 1.3, tint("FF9A2E")
	l.Parent = glow
	return glow, core
end

-- fine: куда положить сундук и бочку, если их видно только вблизи
function Props.camp(f, cf, k, rng, fine)
	if Props.models.tent1 then
		Props.put(f, "tent1", cf * CF(0.6 * k, 0.2, 2.4 * k), 0.92 * k)
		Props.fire(f, cf * CF(-3.4 * k, 0, -6.4 * k), 0.8 * k)
		Props.chest(fine or f, cf * CF(4.4 * k, 0, -5 * k) * A(0, -0.5, 0), 0.8 * k, true)
		Props.barrel(fine or f, cf * CF(-6.6 * k, 0, 0.4 * k), 0.8 * k)
		return
	end
	local tent = cf * CF(2 * k, 0, 1.6 * k)
	for _, s in { -1, 1 } do
		add(f, V(6.4, 0.25, 6.4) * k, tent * CF(0, 2.3 * k, s * 1.75 * k) * A(rad(s * 53), 0, 0), s > 0 and "E8D9B8" or "D8323C", M.Fabric, SOLID)
	end
	add(f, V(7.4, 0.4, 0.4) * k, tent * CF(0, 4.9 * k, 0), "5A3A1E", M.Wood)
	for _, s in { -1, 1 } do
		add(f, V(0.4, 5, 0.4) * k, tent * CF(s * 3.3 * k, 2.5 * k, 0), "5A3A1E", M.Wood)
	end
	local fire = cf * CF(-4 * k, 0, -2.4 * k)
	for i = 0, 5 do
		add(f, V(1, 0.7, 0.8) * k, fire * A(0, i / 6 * TAU, 0) * CF(1.5 * k, 0.25 * k, 0), "7C7A78", M.Slate)
	end
	for i = 0, 2 do
		add(f, V(0.45, 2.4, 0.45) * k, fire * A(0, i * 2.1, 0) * CF(0.5 * k, 0.8 * k, 0) * A(0, 0, 0.6), "5A3A1E", M.Wood)
	end
	local glow = add(f, V(1.1, 1.7, 1.1) * k, fire * CF(0, 1.3 * k, 0) * A(0, 0.6, 0), "FF9A2E", M.Neon)
	add(f, V(0.55, 1.3, 0.55) * k, fire * CF(0, 2.5 * k, 0) * A(0.1, 0.2, 0), "FFE27A", M.Neon)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = 18, 1.2, glow.Color
	l.Parent = glow
	Props.chest(f, cf * CF(-3.6 * k, 0, 3.4 * k) * A(0, 0.5, 0), 0.9 * k, true)
end

-- корабль. Палуба на высоте 4*k, длина около 50*k вдоль X, нос смотрит в +X. lite: далёкий, без мелочей.
-- door: { x0, x1 }: разрыв в борту со стороны +Z, сюда приходит трап
function Props.ship(f, cf, k, lite, door)
	if Props.models.ship1 then
		return Props.put(f, "ship1", cf, k, { soft = true })
	end
	local W, D, P = "7A4A26", "5A3518", "A97448"
	local function at(x, y, z)
		return cf * CF(x * k, y * k, z * k)
	end
	local function box(x, y, z, sx, sy, sz, color, mat, o)
		return add(f, V(sx, sy, sz) * k, at(x, y, z), color, mat, o)
	end
	-- корпус: два пояса обшивки, полоса и палуба. Нос из двух клиньев
	local function bow(y, h, half, len, x, color)
		for _, s in { -1, 1 } do
			local c = CFrame.fromMatrix(Vector3.zero, V(0, -s, 0), V(0, 0, s), V(-1, 0, 0))
			add(f, V(h, half, len) * k, at(x + len / 2, y, s * half / 2) * c, color, M.WoodPlanks, { class = "WedgePart", solid = true })
		end
	end
	box(-2, -1.6, 0, 38, 5, 11.4, D, M.WoodPlanks, SOLID)
	bow(-1.6, 5, 5.7, 8, 17, D)
	box(-2, 2.2, 0, 38, 3, 13, W, M.WoodPlanks, SOLID)
	bow(2.2, 3, 6.5, 11, 17, W)
	box(-2, 1.1, 0, 38.2, 0.5, 13.3, "FFCF33", M.Metal)
	box(-2, 3.85, 0, 38, 0.3, 13, P, M.WoodPlanks, SOLID)
	bow(3.85, 0.3, 6.5, 11, 17, P)
	-- борта
	for _, s in { -1, 1 } do
		local gap = s > 0 and door
		for _, r in gap and { { -21, gap[1] }, { gap[2], 17 } } or { { -21, 17 } } do
			box((r[1] + r[2]) / 2, 5.9, s * 6.4, r[2] - r[1], 0.5, 0.6, D, M.Wood, SOLID)
			local n = math.ceil((r[2] - r[1]) / (lite and 12 or 4))
			for i = 0, n do
				box(r[1] + (r[2] - r[1]) * i / n, 4.9, s * 6.4, 0.6, 1.8, 0.5, W, M.Wood)
			end
		end
		rod(f, at(17, 5.9, s * 6.4).Position, at(27.6, 6.6, s * 0.4).Position, 0.55 * k, D, M.Wood)
	end
	-- корма: каюта с окнами
	box(-17, 6.4, 0, 9, 5, 12.4, W, M.WoodPlanks, SOLID)
	box(-17.2, 9.1, 0, 10.6, 0.5, 13.6, P, M.WoodPlanks, SOLID)
	box(-22.2, 5, 0, 1.2, 9, 12.4, D, M.WoodPlanks, SOLID)
	for i = -1, 1 do
		box(-22.9, 6.2, i * 3.7, 0.3, 2.4, 2.4, "FFD77A", M.Neon)
	end
	-- мачты и паруса: каждый парус из трёх полос, надут ветром
	local function mast(x, h, sails)
		disc(f, at(x, h, 0), 0.65 * k, (h - 3) * k, "8B6239", M.Wood, SOLID)
		for _, q in sails do
			local y, w, tall = q[1], q[2], q[3]
			box(x + 0.6, y, 0, 0.6, 0.6, w + 1.6, D, M.Wood)
			for j = 0, 2 do
				local lean = (j - 1) * 0.34
				add(f, V(0.3, tall / 3 + 0.35, w - math.abs(j - 1) * 0.5) * k, at(x + 1.3 + (j == 1 and 0.75 or 0.25), y - tall * (j + 0.5) / 3, 0) * A(0, 0, -lean), q[4] and j == 1 and "D8323C" or j == 1 and "F6EEDC" or "E9DFC8", M.Fabric, SHADOW)
			end
		end
	end
	mast(9, 27, { { 24, 9, 7 }, { 16, 12, 8.5, true } })
	mast(-6, 34, { { 31, 9, 7 }, { 23, 13, 10, true } })
	disc(f, at(-6, 34.6, 0), 1.9 * k, 2 * k, W, M.WoodPlanks) -- бочка дозорного
	box(-6, 38, 0, 0.35, 6, 0.35, D, M.Wood)
	box(-8.2, 39.6, 0, 4.4, 2.8, 0.2, "1E1E28", M.Fabric)
	rod(f, at(25, 5.4, 0).Position, at(36, 10, 0).Position, 0.7 * k, "8B6239", M.Wood)
	if lite then
		return
	end
	-- белый якорь на флаге
	box(-8.2, 39.6, 0, 0.35, 1.8, 0.3, "F4F4F4")
	box(-8.2, 40.1, 0, 1.3, 0.3, 0.3, "F4F4F4")
	box(-8.2, 38.8, 0, 1.7, 0.35, 0.3, "F4F4F4")
	-- канаты
	for _, r in { { 36, 10, 0, 9, 26, 0 }, { 9, 26, 0, -6, 33, 0 }, { -6, 33, 0, -21, 9.5, 0 } } do
		rod(f, at(r[1], r[2], r[3]).Position, at(r[4], r[5], r[6]).Position, 0.18 * k, "C9B48A", M.Fabric)
	end
	for _, x in { 9, -6 } do
		for _, s in { -1, 1 } do
			rod(f, at(x - 3.4, 6, s * 6.4).Position, at(x, x > 0 and 21 or 27, 0).Position, 0.2 * k, "C9B48A", M.Fabric)
			rod(f, at(x + 3.4, 6, s * 6.4).Position, at(x, x > 0 and 21 or 27, 0).Position, 0.2 * k, "C9B48A", M.Fabric)
		end
	end
	-- пушки, штурвал, люк, фонари
	for _, s in { -1, 1 } do
		for _, x in { -9.5, 7.2, 13 } do
			rod(f, at(x, 2.4, s * 5.6).Position, at(x, 2.7, s * 8.4).Position, 1.1 * k, "2B2F38", M.Metal, ROUND)
			box(x, 2.4, s * 6.55, 2, 2, 0.2, "3A2212", M.Wood)
		end
		local lamp = box(-22.4, 11.4, s * 5.2, 1, 1.4, 1, "FFD98A", M.Neon)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 18, 1.2, lamp.Color
		l.Parent = lamp
		box(-22.4, 10.2, s * 5.2, 0.3, 1.6, 0.3, "2B2F38", M.Metal)
	end
	ring(f, at(-14.6, 11.4, 0) * A(0, pi / 2, 0), 1.5 * k, 8, 0.35 * k, 0.35 * k, "8E562B", M.Wood)
	for i = 0, 2 do
		add(f, V(0.25, 4.4, 0.25) * k, at(-14.6, 11.4, 0) * A(i * pi / 3, 0, 0), "8E562B", M.Wood)
	end
	box(-14.9, 10.3, 0, 0.7, 2.2, 0.9, D, M.Wood)
	box(1.5, 4.2, 0, 5, 0.5, 5, D, M.WoodPlanks)
	for i = -1, 1 do
		box(1.5, 4.5, i * 1.5, 5, 0.2, 0.35, "2B2F38", M.Metal)
	end
	Props.chest(f, at(-10.6, 4, -4) * A(0, -pi / 2, 0), 0.9 * k, true)
	Props.barrel(f, at(13.6, 4, 4.2), 0.8 * k)
	Props.barrel(f, at(15.6, 4, 3), 0.8 * k)
	Props.crate(f, at(13.8, 4, -4) * A(0, 0.3, 0), 0.9 * k)
end

function Props.rowboat(f, cf, k)
	if Props.models.boat1 then
		return Props.put(f, "boat1", cf, k * 0.9)
	end
	for _, s in { -1, 1 } do
		add(f, V(0.4, 1.7, 7) * k, cf * CF(s * 1.7 * k, 0.6 * k, 0) * A(0, 0, rad(-s * 16)), "8E562B", M.WoodPlanks)
		add(f, V(0.4, 1.7, 2.8) * k, cf * CF(s * 0.95 * k, 0.7 * k, -4.4 * k) * A(0, rad(-s * 36), rad(-s * 12)), "7A4A26", M.WoodPlanks)
	end
	add(f, V(3.2, 0.3, 7.6) * k, cf * CF(0, 0.05, -0.4 * k), "6B3F1F", M.WoodPlanks)
	add(f, V(3.4, 1.6, 0.4) * k, cf * CF(0, 0.6 * k, 3.5 * k), "7A4A26", M.WoodPlanks)
	for _, z in { -1.4, 1.4 } do
		add(f, V(3.2, 0.3, 1) * k, cf * CF(0, 0.9 * k, z * k), "B98A55", M.Wood)
	end
	for _, s in { -1, 1 } do
		add(f, V(0.25, 0.25, 6) * k, cf * CF(s * 2.6 * k, 1.3 * k, 0.6 * k) * A(rad(-10), rad(s * 38), 0), "C9A46A", M.Wood)
	end
end

-- щупальце: way(t) даёт точку, t от 0 до 1. Толщина от r0 до r1
function Props.tentacle(f, way, n, r0, r1, color, o)
	local a = way(0)
	for i = 1, n do
		local b = way(i / n)
		local w = (r0 + (r1 - r0) * (i - 0.5) / n) * 2
		local d = (b - a).Unit
		rod(f, a - d * w * 0.16, b + d * w * 0.16, w, i % 2 == 0 and shade(color, 0.88) or color, M.SmoothPlastic, o or ROUNDSOLID)
		a = b
	end
end

-- слоистая гора для горизонта: от подножия к вершине
function Props.stack(f, cf, r, h, colors, rng, mat, n)
	n = n or 5
	local at, y = cf, 0
	for i = 0, n - 1 do
		local step = h * (i == 0 and 0.16 or 0.84 / (n - 1)) * rng:NextNumber(0.8, 1.2)
		disc(f, at * CF(0, y + step, 0), r, step + 1.5, colors[math.min(#colors, i + 1)], type(mat) == "table" and mat[math.min(#mat, i + 1)] or mat)
		y += step
		local left = r * rng:NextNumber(0.62, 0.8)
		at = at * CF(rng:NextNumber(-1, 1) * (r - left) * 0.5, 0, rng:NextNumber(-1, 1) * (r - left) * 0.5)
		r = left
	end
	return at * CF(0, y, 0)
end

-------------------------------------------------------------------------------
-- Мир 2: белая пустыня

-- голое дерево. few: на телефоне и чужих островах веток меньше
function Props.bare(f, cf, k, rng, few)
	cf *= A(0, rng:NextNumber(0, TAU), 0)
	if Props.models.bare1 then
		return Props.put(f, few and "barelow" or "bare" .. rng:NextInteger(1, 3), cf, k)
	end
	local top = cf * CF(0.8 * k, 5 * k, 0)
	rod(f, (cf * CF(0, -0.5 * k, 0)).Position, top.Position, 1.2 * k, "B9CDE0", M.Wood, SOLID)
	for i = 0, few and 2 or 3 do
		local mid = top * A(0, i * 1.7, 0) * CF(0, 2.6 * k, -2.4 * k)
		rod(f, top.Position, mid.Position, 0.6 * k, "CBDCEB", M.Wood, SHADOW)
		for _, s in few and {} or { -1, 1 } do
			rod(f, mid.Position, (mid * CF(s * 1.2 * k, 2.4 * k, -0.6 * k)).Position, 0.28 * k, "DCE8F3", M.Wood)
		end
	end
end

function Props.twig(f, cf, k, rng)
	if Props.models.twig1 then
		return Props.put(f, "twig1", cf * A(0, rng:NextNumber(0, TAU), 0), k, { shadow = false })
	end
	for i = 0, 2 do
		local at = cf * A(0, i * 2.1, 0)
		rod(f, at.Position, (at * CF(0, 1.7 * k, -1.1 * k)).Position, 0.16 * k, "B9CDE0", M.Wood)
	end
end

-- белые ворота-куб: смотрят в -Z
function Props.whitegate(f, cf, k)
	if Props.models.whitegate1 then
		return Props.put(f, "whitegate1", cf, k)
	end
	for _, s in { -1, 1 } do
		add(f, V(3, 8.4, 8.6) * k, cf * CF(s * 4.2 * k, 3.6 * k, 0), "E6EEF6", M.SmoothPlastic, SOLID)
	end
	add(f, V(12.4, 3.2, 9.2) * k, cf * CF(0, 9.2 * k, 0), "D3DEEA", M.SmoothPlastic, SOLID)
	add(f, V(5.6, 8.2, 0.6) * k, cf * CF(0, 3.6 * k, 2.6 * k), "101A28", M.SmoothPlastic, SOLID)
end

-- развалины белого зала
function Props.ruin(f, cf, k)
	if Props.models.ruin1 then
		return Props.put(f, "ruin1", cf, k)
	end
	for _, q in { { -4.4, 1.6, 12.5 }, { 3.8, 2.4, 7.2 }, { 0.4, 4.6, 3.6 } } do
		add(f, V(3.9, 1.3, 3.9) * k, cf * CF(q[1] * k, 0.2 * k, q[2] * k), "D3DEEA", M.Marble, SOLID)
		disc(f, cf * CF(q[1] * k, q[3] * k, q[2] * k), 1.28 * k, q[3] * k, "E6EEF6", M.Marble, SOLID)
	end
	add(f, V(9.6, 1.6, 2.8) * k, cf * CF(-1.6 * k, 13.3 * k, 1.9 * k), "D3DEEA", M.Marble, SHADOW)
end

-- рёбра древнего зверя
function Props.ribs(f, cf, k)
	if Props.models.ribs1 then
		return Props.put(f, "ribs1", cf, k)
	end
	for i = 0, 3 do
		for _, s in { -1, 1 } do
			local z = (i * 4 - 6) * k
			local foot = (cf * CF(s * 4.4 * k, -0.6 * k, z)).Position
			local side = (cf * CF(s * 4.2 * k, 4.6 * k, z)).Position
			local top = (cf * CF(0, 8 * k, z)).Position
			rod(f, foot, side, 0.8 * k, "F1EDE0", M.SmoothPlastic, SOLID)
			rod(f, side, top, 0.6 * k, "E2DED2", M.SmoothPlastic, SHADOW)
		end
	end
	add(f, V(1, 1, 16) * k, cf * CF(0, 8.2 * k, 0), "E2DED2", M.SmoothPlastic, SHADOW)
end

-- огромная костяная маска, наполовину в песке
function Props.bonemask(f, cf, k)
	if Props.models.bonemask1 then
		return Props.put(f, "bonemask1", cf, k)
	end
	add(f, V(9.4, 9.4, 9.4) * k, cf * CF(0, 6 * k, 1.4 * k), "F4F1E8", M.SmoothPlastic, { shape = BALL, solid = true })
	add(f, V(6.4, 5, 5) * k, cf * CF(0, 1.6 * k, -0.6 * k), "E6E3DA", M.SmoothPlastic, SOLID)
	for _, s in { -1, 1 } do
		add(f, V(2.6, 1.3, 1.6) * k, cf * CF(s * 2.1 * k, 5.9 * k, -2.8 * k) * A(0, 0, s * 0.3), "0C121C")
		add(f, V(0.6, 2, 0.6) * k, cf * CF(s * 2 * k, 1 * k, -3.2 * k), "FBF8EE")
	end
end

-------------------------------------------------------------------------------
-- Мир 3: Марс

function Props.mesa(f, cf, k, rng, color)
	if Props.models.mesa1 then
		return Props.put(f, "mesa1", cf * CF(0, -0.4, 0) * A(0, rng:NextNumber(0, TAU), 0), k * 0.165, { color = color or "C25A32" })
	end
	Props.stack(f, cf * CF(0, -0.6, 0), 5.4 * k, 11 * k, { color or "8F3B20", "A64A28", "8A3A20", "BE5C34", "9C4326" }, rng, M.Sandstone, 4)
end

-- маленькая лунная или марсианская воронка с торчащими краями
function Props.crater(f, cf, r, color, mat, glow)
	if Props.models.crater1 then
		if glow then
			disc(f, cf * CF(0, 0.06 * r, 0), r * 0.78, 0.1 * r, glow, M.Neon)
		end
		Props.put(f, "crater1", cf, r, { color = shade(color, 1.12) })
		return
	end
	disc(f, cf * CF(0, 0.12, 0), r * 0.9, 0.5, glow or shade(color, 0.55), glow and M.Neon or mat)
	for i = 0, 8 do
		add(f, V(r * 0.72, r * (0.3 + i % 3 * 0.08), r * 0.34), cf * A(0, i / 9 * TAU, 0) * CF(0, 0.1, -r) * A(0.45, 0, 0), shade(color, 0.86 + i % 3 * 0.09), mat, SHADOW)
	end
end

-- разбитый зонд с тарелкой
function Props.probe(f, cf, k)
	local b = cf * CF(0, 2.2 * k, 0) * A(0.16, 0, -0.14)
	add(f, V(4.4, 2.6, 5.4) * k, b, "D9DEE6", M.Metal, SOLID)
	add(f, V(4.6, 0.5, 5.6) * k, b * CF(0, 0.4 * k, 0), "FF9A3D", M.Metal)
	for _, s in { -1, 1 } do
		for i = -1, 1 do
			add(f, V(0.7, 1.9, 1.9) * k, b * CF(s * 2.7 * k, -1.7 * k, i * 2 * k), "2F3440", M.Metal, { shape = CYL, solid = true })
		end
	end
	add(f, V(6.4, 0.2, 3.4) * k, b * CF(0, 2 * k, 1 * k) * A(0.24, 0, 0.1), "2A4FA8", M.Glass, SHADOW)
	add(f, V(0.4, 4, 0.4) * k, b * CF(-1.3 * k, 3 * k, -1.8 * k), "8A93A3", M.Metal)
	disc(f, b * CF(-1.3 * k, 5.2 * k, -2 * k) * A(-0.9, 0, 0), 2 * k, 0.4 * k, "F2F4F8", M.Metal)
	add(f, Vector3.one * 0.6 * k, b * CF(1.4 * k, 1.7 * k, -2.2 * k), "FF3B3B", M.Neon, { shape = BALL })
end

-------------------------------------------------------------------------------
-- Мир 4 и 5: кристаллы, осколки Пустоты

function Props.crystal(f, cf, k, rng, a, b)
	if Props.models.crystal1 then
		cf *= A(0, rng:NextNumber(0, TAU), 0)
		k *= rng:NextNumber(0.9, 1.12)
		for i, color in { a or "FF9BFF", b or "A88BFF" } do
			Props.put(f, "crystal" .. i, cf, k, { color = shade(color, 0.95), shadow = i == 1 })
			Props.put(f, "crystal" .. i .. "tip", cf, k, { color = shade(color, 0.86), shadow = false }).Material = M.Neon
		end
		return
	end
	for i = 0, 4 do
		local h = (i == 0 and 10 or 7 - i) * k * rng:NextNumber(0.85, 1.15)
		local w = (i == 0 and 2.2 or 1.5) * k
		local at = cf * A(0, i * 1.4, 0) * A(i == 0 and 0.08 or 0.42, 0, 0) * CF(0, -0.6, 0)
		local color = i % 2 == 0 and (a or "FF9BFF") or (b or "A88BFF")
		-- светится только кончик: целиком неоновые кристаллы слепят
		add(f, V(w, h, w), at * CF(0, h / 2, 0) * A(0, 0.6, 0), shade(color, 0.78), M.SmoothPlastic, i == 0 and SOLID or SHADOW)
		add(f, V(w * 0.62, w * 1.5, w * 0.62), at * CF(0, h + w * 0.35, 0) * A(0, 0.2, 0), shade(color, 0.86), M.Neon)
	end
end

function Props.shards(f, cf, k, rng)
	if Props.models.shards1 then
		cf *= A(0, rng:NextNumber(0, TAU), 0)
		Props.put(f, "shards1", cf, k)
		Props.put(f, "shards1glow", cf, k, { color = rng:NextInteger(1, 2) == 1 and "9B6BFF" or "FF5CC8", shadow = false }).Material = M.Neon
		return
	end
	for i = 0, 3 do
		local y = (2 + i * 3.6) * k
		local s = (3.4 - i * 0.6) * k
		add(f, V(s, s * 1.5, s), cf * CF(sin(i * 2.2) * 1.8 * k, y, cos(i * 2.2) * 1.8 * k) * A(rng:NextNumber(-0.5, 0.5), i, rng:NextNumber(-0.5, 0.5)), i % 2 == 0 and "2A1E46" or "3D2B66", M.Slate, SOLID)
		add(f, V(s * 0.3, s * 1.56, s * 1.04), cf * CF(sin(i * 2.2) * 1.8 * k, y, cos(i * 2.2) * 1.8 * k) * A(rng:NextNumber(-0.5, 0.5), i, 0.3), i % 2 == 0 and "9B6BFF" or "FF5CC8", M.Neon)
	end
end

function Props.obelisk(f, cf, k)
	if Props.models.obelisk1 then
		Props.put(f, "obelisk1", cf, k)
		Props.put(f, "obelisk1glow", cf, k, { color = "C06BFF", shadow = false }).Material = M.Neon
		return
	end
	add(f, V(4.6, 1.2, 4.6) * k, cf * CF(0, 0.4 * k, 0), "2A1E46", M.Slate, SOLID)
	add(f, V(2.8, 12, 2.8) * k, cf * CF(0, 6.6 * k, 0), "1C1430", M.Basalt, SOLID)
	for i = 0, 3 do
		add(f, V(2.9, 0.3, 2.9) * k, cf * CF(0, (2.6 + i * 2.7) * k, 0), "9B6BFF", M.Neon)
	end
	add(f, Vector3.one * 2.1 * k, cf * CF(0, 15 * k, 0) * A(0.6, 0.7, 0.6), "FF5CC8", M.Neon)
end

-------------------------------------------------------------------------------
-- причал с лодкой на берегу острова: настил уходит в воду, вокруг столбики и факелы. cf смотрит в море
function Props.pier(f, fine, cf, k)
	for i = 0, 3 do
		add(f, V(6.4 - i % 2 * 0.5, 0.5, 2.9) * k, cf * CF(0, 0.16 * k, (2.6 - i * 3) * k) * A(0, (i % 2 - 0.5) * 0.04, 0), i % 2 == 0 and "A97448" or "93683B", M.WoodPlanks, SOLID)
	end
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			add(i == 1 and fine or f, V(0.8, 4.6, 0.8) * k, cf * CF(s * 3.4 * k, -0.5 * k, (3.4 - i * 4.8) * k), "5A3A1E", M.Wood, SHADOW)
		end
		Props.torch(fine, cf * CF(s * 3.4 * k, 1.4 * k, -6.2 * k), 0.8 * k)
	end
	Props.rowboat(f, cf * CF(-6.4 * k, Layout.WATER + 0.2, -7 * k) * A(0, 0.35, 0), 1.1 * k)
	Props.barrel(fine, cf * CF(2 * k, 0.4 * k, 1.6 * k), 0.8 * k)
	Props.crate(fine, cf * CF(-2 * k, 0.4 * k, 2.2 * k) * A(0, 0.4, 0), 0.75 * k)
end

-- ОСТРОВ ИГРОКА. spots: места { cf, big | mid | pier } из Layout.spots. big: углы, туда встаёт крупное, mid: середина земли,
-- pier: причал на дальнем берегу. fine: папка для мелочей, на телефоне и на дальних островах её не видно
local KITS = {
	palms = function(f, fine, s, i, rng, slot, few)
		if s.pier then
			Props.pier(f, fine, s.cf, 1)
		elseif s.big then
			-- на острове есть всё четыре: вышка, разбитый корабль, лагерь и шатёр. Углы у каждого острова свои
			local what = ({ "tower", "wreck", "camp", "hut" })[(slot + s.big) % 4 + 1]
			if what == "hut" then -- шатёр капитана и его золото. Без моделей: утёс
				if Props.models.tent2 then
					Props.put(f, "tent2", s.cf * CF(0, 0.2, 1), 0.78)
					if few then
						Props.chest(fine, s.cf * CF(5.6, 0, -5.4), 0.9, true)
					else
						Props.put(f, "loot1", s.cf * CF(7, 0, -5.2), 0.6)
					end
					Props.barrel(fine, s.cf * CF(-6.6, 0, -5), 0.9)
				else
					Props.cliff(f, s.cf, 1.05, rng, "A0937E", "5DAE4B")
				end
			elseif what == "wreck" then
				Props.wreck(f, s.cf * A(0, rad(90), 0), 1.05)
				Props.crate(fine, s.cf * CF(6.4, 0, -6) * A(0, 0.6, 0), 0.9)
				Props.barrel(fine, s.cf * CF(8.8, 0, -4.4), 0.8)
			elseif what == "camp" then
				Props.camp(f, s.cf, 1.1, rng, fine)
			else
				Props.tower(f, s.cf, 0.95, rng)
				Props.crate(fine, s.cf * CF(6, 0, -4) * A(0, 0.3, 0), 0.9)
			end
			Props.grass(fine, s.cf, 11, few and 4 or 9, rng, 1.1)
		elseif s.mid then -- рощица: пальма, кусты и камень
			local crown, top = Props.palm(f, s.cf * CF(rng:NextNumber(-3, 3), 0, rng:NextNumber(0, 3)), rng:NextNumber(1.1, 1.5), rng, few)
			Props.bush(f, s.cf * CF(3.6, 0, -2), 1.1, rng)
			Props.bush(fine, s.cf * CF(-3.8, 0, 1.6), 0.85, rng)
			if i % 2 == 0 then
				Props.rocks(fine, s.cf * CF(-5.6, 0, -2.6), 0.7, rng, "9C9384")
			end
			Props.grass(fine, s.cf, 6.5, few and 2 or 6, rng)
			return crown, top
		elseif i % 3 == 0 then
			if Props.models.bush1 then
				Props.bush(f, s.cf, 1.25, rng)
				Props.bush(fine, s.cf * CF(-3, 0, -1), 0.9, rng)
			else
				Props.rocks(f, s.cf, rng:NextNumber(0.7, 1), rng, "9C9384")
				Props.bush(fine, s.cf * CF(-2.4, 0, -1), 0.9, rng)
			end
			Props.grass(fine, s.cf, 5, few and 2 or 4, rng)
		elseif i % 7 == 1 then
			Props.barrel(f, s.cf, 0.9)
			Props.crate(f, s.cf * CF(3, 0, 0.6) * A(0, 0.4, 0), 0.9)
			Props.crate(fine, s.cf * CF(2.9, 2.35, 0.6) * A(0, 0.9, 0), 0.7)
		else
			local crown, top = Props.palm(f, s.cf, rng:NextNumber(0.9, 1.3), rng, few)
			if i % 2 == 0 then
				Props.bush(fine, s.cf * CF(1.8, 0, 1.2), 0.7, rng)
			end
			Props.grass(fine, s.cf, 3.6, few and 1 or 3, rng)
			return crown, top
		end
	end,
	dunes = function(f, fine, s, i, rng, slot, few)
		if s.pier then -- вместо причала белые ворота: смотрят на шахту
			Props.whitegate(f, s.cf * CF(0, 0, 1) * A(0, pi, 0), 0.8)
			Props.twig(fine, s.cf * CF(7.4, 0, 0), 1, rng)
		elseif s.big then -- на острове есть всё четыре: маска, развалины, рёбра и большое дерево
			local what = (slot + s.big) % 4
			if what == 0 then
				Props.bonemask(f, s.cf, 1.05)
				Props.twig(fine, s.cf * CF(7.4, 0, -1), 1.1, rng)
			elseif what == 1 then
				Props.ruin(f, s.cf, 0.95)
			elseif what == 2 then
				Props.ribs(f, s.cf * A(0, 0.5, 0), 0.95)
				Props.twig(fine, s.cf * CF(-7, 0, -3), 0.9, rng)
			else
				Props.bare(f, s.cf, 1.75, rng, few)
				Props.crystal(fine, s.cf * CF(5, 0, -4.4), 0.42, rng, "CFE9FF", "8FCBFF")
			end
			if not few then
				Props.rocks(fine, s.cf * CF(-7.4, 0, 2.4), 0.7, rng, "A9BACB")
			end
		elseif s.mid then
			Props.bare(f, s.cf, rng:NextNumber(0.95, 1.35), rng, few)
			Props.rocks(fine, s.cf * CF(3.6, 0, -1.4), 0.55, rng, "B7C6D6")
			Props.twig(fine, s.cf * CF(-3.4, 0, 1.2), 0.9, rng)
		elseif i % 3 == 0 then
			Props.crystal(f, s.cf, rng:NextNumber(0.4, 0.6), rng, "CFE9FF", "8FCBFF")
		elseif i % 3 == 1 then
			Props.bare(f, s.cf, rng:NextNumber(0.6, 0.85), rng, few)
		else
			Props.rocks(f, s.cf, rng:NextNumber(0.6, 0.9), rng, "A9BACB")
			Props.twig(fine, s.cf * CF(2.8, 0, 0), 1, rng)
		end
	end,
	rocks = function(f, fine, s, i, rng, slot)
		if s.pier then
			Props.probe(f, s.cf * CF(0, 0, 3) * A(0, 0.6, 0), 1.3)
		elseif s.big then
			Props.mesa(f, s.cf, ({ 1.6, 1.25, 1.45, 1.1 })[(slot + s.big) % 4 + 1], rng)
			Props.rocks(fine, s.cf * CF(8, 0, -5), 0.9, rng, "9C4526", M.Rock)
		elseif s.mid then
			if i % 2 == 0 then
				Props.crater(f, s.cf, 4.6, "B24E2A", M.Sandstone, i % 4 == 0 and "FF7A2E" or nil)
			else
				Props.rocks(f, s.cf, rng:NextNumber(1.2, 1.6), rng, "A64A28", M.Rock)
			end
			Props.rocks(fine, s.cf * CF(6, 0, 1), 0.6, rng, "8F3B20", M.Rock)
		elseif i % 3 == 0 then
			Props.crater(f, s.cf, 3.6, "B24E2A", M.Sandstone, i % 2 == 0 and "FF7A2E" or nil)
		else
			Props.rocks(f, s.cf, rng:NextNumber(0.8, 1.3), rng, i % 2 == 0 and "A64A28" or "8F3B20", M.Rock)
		end
	end,
	crystals = function(f, fine, s, i, rng, slot)
		if s.big or s.pier then
			local n = s.big or 5
			Props.crystal(f, s.cf, s.big and 2.1 or 1.5, rng, (slot + n) % 2 == 0 and "FF9BFF" or "8FB8FF")
			Props.crystal(fine, s.cf * CF(6.5, 0, -3), 0.8, rng, (slot + n) % 2 == 0 and "8FB8FF" or "FF9BFF")
			Props.rocks(fine, s.cf * CF(-5, 0, -4), 0.9, rng, "8A90AE", M.Rock)
		elseif s.mid then
			if i % 2 == 0 then
				Props.crater(f, s.cf, 4.8, "A6ACC8", M.Rock)
			else
				Props.rocks(f, s.cf, rng:NextNumber(1.1, 1.5), rng, "9AA0BE", M.Rock)
			end
			Props.crystal(fine, s.cf * CF(-6, 0, 1), 0.55, rng)
		elseif i % 3 == 0 then
			Props.crystal(f, s.cf, rng:NextNumber(0.6, 0.9), rng)
		elseif i % 3 == 1 then
			Props.crater(f, s.cf, 3.8, "A6ACC8", M.Rock)
		else
			Props.rocks(f, s.cf, rng:NextNumber(0.8, 1.2), rng, "9AA0BE", M.Rock)
		end
	end,
	void = function(f, fine, s, i, rng, slot)
		if s.big or s.pier then
			Props.obelisk(f, s.cf, s.big and 1.5 or 1.1)
			for q = -1, 1, 2 do
				Props.crystal(fine, s.cf * CF(q * 6, 0, -3.5), 0.7, rng, "9B6BFF", "FF5CC8")
			end
		elseif s.mid then
			Props.shards(f, s.cf, rng:NextNumber(1, 1.3), rng)
			Props.crystal(fine, s.cf * CF(4.4, 0, -1), 0.6, rng, "9B6BFF", "FF5CC8")
		elseif i % 2 == 0 then
			Props.shards(f, s.cf, rng:NextNumber(0.7, 1), rng)
		else
			Props.crystal(f, s.cf, 0.7, rng, "9B6BFF", "FF5CC8")
		end
	end,
}

-- few: телефон, мест у воды втрое меньше. low: пальмы попроще (чужие острова). Возвращает список того, что качается { деталь, вокруг чего }
function Props.scatter(f, fine, kit, spots, slot, few, low)
	local rng = Random.new(slot * 100 + #kit)
	local sway = {}
	for i, s in spots do
		local main = s.big or s.pier or s.mid
		if not few or s.big or s.pier or s.mid and i % 2 == 1 or not main and i % 3 == 2 then
			-- места через одно целиком уходят в мелочи, а на телефоне почти все: издалека остров и без них не пустой
			local crown, top = KITS[kit]((s.big or s.pier or not few and i % 2 == 0) and f or fine, fine, s, i, rng, slot, few or low)
			if crown then
				table.insert(sway, { crown, top })
			end
		end
	end
	return sway
end

return Props
