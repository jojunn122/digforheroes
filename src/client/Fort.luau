-- КРЕПОСТЬ МИРОВОГО БОССА: всё, что видно на арене поверх серверной опоры (server/Fortress). Мозаика на полу, кладка стен, знамёна, жаровни с огнём,
-- пушки, якоря, башни, цитадель и рёбра левиафана за стеной, скалы в пене, маяк, его череп в море, корабли, острова и облака.
-- Модели пишет tools/model/map_fort.py. Mesh API выключен: то же самое проще, из деталей. Собирается один раз и показывается только рядом с ареной.
-- Крепость живая: огонь дрожит, знамёна качаются, волны ходят. mood: огонь, море и облака меняются с фазой босса. gust: сильный удар треплет знамёна и огонь.
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)
local MeshKit = require(Shared.MeshKit)
local Props = require(Shared.Props)
local Shore = require(script.Parent.Shore)

local Fort = { ready = false }
local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local add, disc, rod = Props.add, Props.disc, Props.rod
local sin, cos, rad, pi = math.sin, math.cos, math.rad, math.pi
local TAU = pi * 2
local hex = Color3.fromHex
local FEW = UserInputService.TouchEnabled and not UserInputService.MouseEnabled -- телефон: деталей меньше
local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
local C = Balance.WB.Center
local RI = Balance.WB.Plaza + 7 -- внутренняя грань стены
local WATER = Balance.WB.Water
local NEAR = 1100 -- дальше крепость не показываем

local folder, base, live = nil, nil, {}
local state = "none" -- none -> work -> done
local fires, lamps, tinted, moon = {}, {}, {}, {} -- огни { деталь, место, размер, сдвиг }, свет, что красит настроение, луна бури
local wind, now, shown = 0, 0, false

-- место на круге: deg от севера по часовой, r от середины, перёд смотрит в середину
local function at(deg, r, y)
	local a = rad(deg)
	local p = C + V(sin(a) * r, y or 0, -cos(a) * r)
	return CFrame.lookAt(p, V(C.X, p.Y, C.Z))
end
local BACK = A(0, pi, 0) -- перёд наружу, в море

-- обычный вечер. calm: краски без босса или у колосса
local CALM = { flame = hex("FFB347"), sea = hex("1E7FB8"), cloud = hex("FFF1E4"), wind = 1, moon = 0 }
local mood, from, to, moodK = table.clone(CALM), CALM, CALM, 1
local function tone(flame, sea, cloud, blow, moon)
	return { flame = hex(flame), sea = hex(sea), cloud = hex(cloud), wind = blow, moon = moon or 0 }
end
-- краски боя по фазам. Четвёртая: ярость, пятая у Morrow: король пал, гроза разошлась
Fort.MOODS = {
	morrow = { tone("FFA23C", "1C5C8E", "E6A494", 1.3), tone("FF6A30", "27466E", "A8605A", 1.8), tone("FF3E46", "2B2C50", "74404C", 2.5, 1), tone("FF2F3C", "2C203E", "66303A", 3, 1), tone("FFC860", "2C86B8", "FFE2BE", 0.8) },
	colossus = { tone("4CF0DC", "1C93A8", "EAF6FF", 1), tone("5CB8FF", "1C6FA0", "B9CBE0", 1.6), tone("FF7A4C", "235A80", "A48E9A", 2.2), tone("FF5040", "24476A", "8A6A74", 2.8) },
}

-------------------------------------------------------------------------------
-- знамя, флаг: качается вокруг своей точки, порывом его задирает к стене
local function sway(p, top, k, lean)
	local off, i = top:ToObjectSpace(p.CFrame), #live
	table.insert(live, function(t)
		local g = mood.wind + wind * 3.4
		p.CFrame = top * A((sin(t * 1.3 + i) * 0.03 + (lean or 0) * wind) * k * g, sin(t * 0.9 + i * 2) * 0.03 * k, sin(t * (1.05 + 0.3 * mood.wind) + i * 1.7) * 0.03 * k * g) * off
	end)
end
local function light(p, range, bright)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color, l.Shadows = range, bright, mood.flame, false
	l.Parent = p
	table.insert(lamps, { l, bright, #lamps })
	return l
end
-- пламя: модель или два бруска. Цвет и размер ведёт step
local function flame(f, cf, k, lit)
	local p
	if Props.models.fortflame1 then
		p = Props.put(f, "fortflame1", cf, k, { shadow = false, soft = true })
		p.Material = M.Neon
	else
		p = add(f, V(1.5, 3.6, 1.5) * k, cf * CF(0, 1.7 * k, 0) * A(0, 0.7, 0), mood.flame, M.Neon)
	end
	table.insert(fires, { p, p.CFrame, p.Size, #fires, k })
	if lit then
		light(p, lit, 1.15)
	end
	return p
end

local function brazier(f, cf, k, lit)
	if Props.models.brazier1 then
		Props.put(f, "brazier1", cf, k)
	else
		add(f, V(2.6, 3.4, 2.6) * k, cf * CF(0, 1.7 * k, 0), "8D8A9C", M.Slate, Props.SOLID)
		add(f, V(3.6, 1.4, 3.6) * k, cf * CF(0, 4.1 * k, 0), "3A3F4D", M.Metal)
	end
	flame(f, cf * CF(0, 4.9 * k, 0), k * 0.72, lit)
end

local function banner(f, top, k)
	if Props.models.crest1 then
		sway(Props.put(f, "crest1", top, k, { shadow = false }), top, 1, 0.05)
		return
	end
	add(f, V(5.6, 9.6, 0.25) * k, top * CF(0, -4.8 * k, 0), "2C4B8C", M.Fabric)
	add(f, V(4.4, 1.2, 0.35) * k, top * CF(0, -8 * k, 0), "35DCC8", M.Fabric)
	add(f, V(2, 2, 0.35) * k, top * CF(0, -4.6 * k, 0) * A(0, 0, pi / 4), "F2C257", M.Fabric)
end

-- модель, а без неё то, что соберёт build
local function put(f, name, cf, k, o, build)
	if Props.models[name] then
		return Props.put(f, name, cf, k or 1, o)
	end
	return build and build(f, cf, k or 1)
end

-------------------------------------------------------------------------------
-- ЧТО ГДЕ СТОИТ
local SOFT, FAR = { soft = true }, { soft = true, shadow = false }

local function floor(f)
	if not Props.models.fortfloor1 then
		return
	end
	-- восемь одинаковых секторов и знак в середине. Камень с фактурой, цвета плиток лежат в самой модели
	for i = 0, 7 do
		Props.put(f, "fortfloor" .. (i % 2 + 1), CF(C + V(0, 0.03, 0)) * A(0, i / 8 * TAU, 0), 1, FAR).Material = M.Slate
	end
	Props.put(f, "fortseal1", CF(C + V(0, 0.03, 0)), 1, FAR).Material = M.Slate
end

local BAYS = { [60] = 2, [70] = 1, [80] = 3, [90] = 2, [110] = 2, [120] = 1, [130] = 3, [140] = 1, [150] = 2 }
local function walls(f, breathe)
	for _, s in { -1, 1 } do
		for deg, kind in BAYS do
			if Props.models.fortwall1 then
				Props.put(f, "fortwall" .. kind, at(s * deg, RI), 1, SOFT)
			elseif kind == 1 then
				add(f, V(4.4, 6.6, 0.4), at(s * deg, RI + 2, 4.6), "FFD98A", M.Neon)
			end
			if kind == 2 then
				banner(f, at(s * deg, RI - 1.25, 10.9), 1)
			end
			breathe()
		end
		put(f, "forttower1", at(s * 50, RI + 9), 1, SOFT)
		put(f, "forttower2", at(s * 100, RI + 9), 1, SOFT)
		put(f, "forttower1", at(s * 161, RI + 9), 0.9, SOFT)
		-- знамёна на башнях, флаги на крышах, огонь на бастионах
		banner(f, at(s * 50, RI - 0.6, 24.4), 1.5)
		for _, q in { { 50, 55.6, 1 }, { 161, 50, 0.9 } } do
			local top = at(s * q[1], RI + 9, q[2] - 2) * A(0, s * 0.5 + 0.7, 0)
			if Props.models.flag1 then
				rod(f, top * V(0, -2, 0), top * V(0, 3.2, 0), 0.34, "4A3220", M.Wood)
				sway(Props.put(f, "flag1", top, q[3], { shadow = false }), top, 2.6)
			end
		end
		breathe()
	end
	for deg = -40, 40, 10 do
		put(f, "fortrail1", at(deg, RI), 1, SOFT)
	end
	put(f, "fortgate1", at(180, RI + 0.4), 1, SOFT)
	breathe()
end

-- вещи у стен. В самой площади (радиус 64) пусто: там бой
local function things(f, breathe)
	local r = RI - 3
	for i, deg in { 22, 45, 65, 85, 114, 135, 155 } do
		for _, s in { -1, 1 } do
			brazier(f, at(s * deg, deg < 50 and r - 0.2 or r), 1, (not FEW or i % 3 == 1) and 30 or nil)
		end
	end
	breathe()
	for _, s in { -1, 1 } do
		-- пушки смотрят в море через перила, у ног ядра
		for _, deg in FEW and { 32 } or { 13, 32 } do
			put(f, "cannon1", at(s * deg, r) * BACK, 1.05, nil, function(g, cf, k)
				add(g, V(3, 1.6, 5) * k, cf * CF(0, 1 * k, 0), "6B4A2F", M.Wood, Props.SOLID)
				rod(g, cf * V(0, 2.2, 3), cf * V(0, 2.8, -4.4), 1.9 * k, "2B2E33", M.Metal, { shape = CYL })
			end)
		end
		put(f, "balls1", at(s * 27, r + 0.2), 0.85, nil, function(g, cf, k)
			for j = 0, 2 do
				add(g, Vector3.one * 1.8 * k, cf * CF((j - 1) * 1.8 * k, 0.9 * k, 0), "3A3F4D", M.Metal, { shape = BALL })
			end
		end)
		put(f, "anchor1", at(s * 71, r + 1.2) * A(0.13, 0, 0), 1, nil, function(g, cf, k)
			rod(g, cf * V(0, 0.5, 0), cf * V(0, 11, 0), 1.3 * k, "4A505C", M.Metal)
			rod(g, cf * V(-4, 2.4, 0), cf * V(4, 2.4, 0), 1.3 * k, "4A505C", M.Metal)
			rod(g, cf * V(-3.4, 9.6, 0), cf * V(3.4, 9.6, 0), 0.9 * k, "8B5E3C", M.Wood)
		end)
		put(f, "rack1", at(s * 121, r + 1.4), 1, nil, function(g, cf, k)
			add(g, V(5.6, 4.6, 0.6) * k, cf * CF(0, 2.3 * k, 0), "6B4A2F", M.Wood, Props.SOLID)
		end)
		if not FEW then
			put(f, "rack1", at(s * 78, r + 1.4), 1, SOFT)
			put(f, "balls1", at(s * 143, r + 0.6), 0.9)
			put(f, "anchor1", at(s * 129.5, r + 1.4) * A(0.13, 0, 0), 0.9)
		end
		-- добыча: у бастионов горы золота, дальше бочки и ящики
		put(f, "loot1", at(s * 100, r + 0.8) * A(0, s * 0.3, 0), 0.76, nil, function(g, cf, k)
			Props.chest(g, cf, k, true)
		end)
		Props.chest(f, at(s * 106, r - 0.2) * A(0, -s * 0.35, 0), 0.95, s > 0)
		for _, q in { { 92, 0.4 }, { 94.6, -0.6 }, { 149, 0.2 } } do
			Props.barrel(f, at(s * q[1], r + q[2]) * A(0, q[1], 0), 1.05)
		end
		for _, q in { { 89.4, 0.6, 1.1 }, { 146.2, 0.4, 1 }, { 59, 0.6, 1.1 } } do
			Props.crate(f, at(s * q[1], r + q[2]) * A(0, q[1] * 0.7, 0), q[3])
		end
		Props.crate(f, at(s * 89.4, r + 0.6, 2.95) * A(0, 0.5, 0), 0.75)
		breathe()
	end
	-- пушки на бастионах
	for _, s in { -1, 1 } do
		put(f, "cannon1", at(s * 100, RI + 10, 17.9) * BACK, 1.1, SOFT)
	end
end

-- за стеной: цитадель, рёбра левиафана, скалы под крепостью, причал с кораблями
local function outside(f, breathe)
	for _, s in { -1, 1 } do
		for i, deg in { 76, 128 } do
			if FEW and i == 2 then
				break
			end
			put(f, "fortkeep1", at(s * deg, RI + 19), s * (i - 1.5) > 0 and 0.95 or 0.82, FAR, function(g, cf, k)
				add(g, V(26, 26, 14) * k, cf * CF(0, 13 * k, 0), "B7B0B2", M.Slate)
				for j = -1, 1, 2 do
					add(g, V(14, 8, 9) * k, cf * CF(j * 7 * k, 30 * k, -4.4 * k), "4F72A8", M.Slate, { class = "WedgePart" })
					add(g, V(14, 8, 9) * k, cf * CF(j * 7 * k, 30 * k, 4.4 * k) * BACK, "42629A", M.Slate, { class = "WedgePart" })
				end
			end)
		end
		for _, q in { { 63, 0.84 }, { 82, 1.02 }, { 101, 1.12 }, { 120, 1.02 }, { 139, 0.84 } } do
			put(f, "fortrib1", at(s * q[1], RI + 25 + (1 - q[2]) * 10), q[2], SOFT, function(g, cf, k)
				local last
				for j = 0, 6 do
					local t = j / 6
					local p = cf * V(0, (-8 + 74 * sin(math.min(1, t * 1.02) * pi * 0.56)) * k, (9 * sin(t * pi * 0.9) - 40 * t ^ 2.6) * k)
					if last then
						rod(g, last, p, (6 - j * 0.9) * k, "E6DCC4", M.Sandstone)
					end
					last = p
				end
			end)
		end
		breathe()
	end
	for i = 0, 7 do
		put(f, "fortrock1", at(i * 45, 90), 1, SOFT, function(g, cf)
			for j = -1, 1 do
				add(g, V(16, 9, 9), cf * CF(j * 23, -5.6, 5 - 4 * j * j) * A(0.2 * j, j * 0.25 + i, 0.1), j == 0 and "8E8688" or "7A7276", M.Rock)
			end
		end)
	end
	breathe()
	-- причал за воротами
	local dock = CF(C + V(0, 0, RI + 9))
	for i = 0, FEW and 8 or 13 do
		add(f, V(12 - i % 2 * 0.5, 0.8, 4.2), dock * CF(0, -0.7 - i % 3 * 0.05, 4 + i * 4.3), i % 2 == 0 and "A97B48" or "93683B", M.WoodPlanks)
		if i % 3 == 0 then
			for _, x in { -6.3, 6.3 } do
				add(f, V(1, 10, 1), dock * CF(x, -4, 4 + i * 4.3), "5A3A1E", M.Wood)
			end
		end
	end
	for _, s in FEW and { 1 } or { -1, 1 } do
		Props.ship(f, CF(C + V(s * 21, WATER - 0.4, RI + 42)) * A(0, -pi / 2 + s * 0.06, 0), 1.05, true)
	end
	breathe()
end

-- море вокруг: пена, гребни, маяк, череп левиафана, скалы, острова, облака
local function around(f, breathe)
	local top = CF(C + V(0, WATER, 0))
	local white, pale = hex("F2FCFF"), hex("5CE6DC")
	-- отмель и пена у скал
	local foam = Shore.ring(f, top, { { 88, -0.5, pale, 0 }, { 99, -0.3, pale, 1.2 }, { 110, -0.42, pale:Lerp(mood.sea, 0.5), 2.4 }, { 122, -0.5, mood.sea, 3 } }, FEW and 90 or 170, breathe, "Shoal")
	if foam then
		foam.Transparency = 0.45
		for i = 1, FEW and 1 or 2 do
			local w, r = i == 1 and 2.4 or 0.7, i == 1 and 97.5 or 104
			local p = Shore.ring(f, top, { { r, 0.02, white, 1.1 }, { r + w * 0.5, 0.1, white, 1.3 }, { r + w, 0.02, white, 1.6 } }, FEW and 90 or 170, breathe)
			local size = p.Size
			table.insert(live, function(t)
				local k = 1 + sin(t * (i == 1 and 0.9 or 0.6) + i * 2) * (i == 1 and 0.008 or 0.014)
				p.Size = V(size.X * k, size.Y, size.Z * k)
			end)
		end
		local part, mid = Shore.crest("F2FCFF")
		local rng = Random.new(9)
		for i = 1, part and (FEW and 8 or 26) or 0 do
			local q = i == 1 and part or part:Clone()
			local cf = at(i * 137.5, 128 + (i * 61) % 170, WATER + 0.05) * CF(mid) * A(0, rng:NextNumber(-0.4, 0.4), 0)
			local k, size, speed = rng:NextNumber(0.9, 2), q.Size, rng:NextNumber(0.1, 0.16)
			q.Name, q.Size, q.CFrame, q.Parent = "Crest", size * k, cf, f
			table.insert(live, function(t)
				local u = (t * speed + i * 0.37) % 1
				q.CFrame = cf * CF(0, sin(u * pi) * 0.34 - 0.26, (u - 0.5) * 12)
			end)
		end
	else
		disc(f, top * CF(0, 0.2, 0), 100, 0.4, "F2FCFF")
		disc(f, top * CF(0, 0.05, 0), 112, 0.4, "5CE6DC", nil, { t = 0.5 })
	end
	breathe()
	-- маяк на своей скале: луч ходит по кругу
	local house = at(-33, 178, WATER)
	put(f, "fortlight1", house, 1.15, FAR, function(g, cf)
		disc(g, cf * CF(0, 9, 0), 15, 18, "6E6A70", M.Rock)
		for j = 0, 5 do
			disc(g, cf * CF(0, 18 + j * 8, 0), 6.4 - j * 0.35, 8, j % 2 == 0 and "FFF4DC" or "2C4B8C", M.Concrete)
		end
		disc(g, cf * CF(0, 72, 0), 5, 4, "4F72A8", M.Slate)
	end)
	local eye = CF((house * CF(0, 57.8 * 1.15, 0)).Position)
	add(f, V(4.6, 6, 4.6), eye, "FFF2B0", M.Neon, { shape = CYL }).CFrame = eye * A(0, 0, pi / 2)
	for i = 0, 1 do
		local p = add(f, V(3, 3, 150), eye, "FFF3C4", M.Neon, { t = 0.86, name = "Beam" })
		table.insert(live, function(t)
			p.CFrame = eye * A(0.04, t * 0.45 + i * pi, 0) * CF(0, 0, -78)
		end)
	end
	-- череп левиафана: вся крепость стоит на его костях. В глазницах горит то же пламя, что в жаровнях
	local skull = at(24, 196, WATER - 1.5)
	put(f, "fortskull1", skull, 1.25, FAR, function(g, cf)
		add(g, V(30, 24, 36), cf * CF(0, 20, 8), "E6DCC4", M.Sandstone)
		add(g, V(18, 12, 34), cf * CF(0, 17, -24), "DDD0B8", M.Sandstone)
		for _, x in { -1, 1 } do
			add(g, V(4, 26, 4), cf * CF(x * 14, 40, 18) * A(-0.5, 0, x * -0.3), "DDD0B8", M.Sandstone)
		end
	end)
	for _, x in { -1, 1 } do
		local p = add(f, Vector3.one * 4.6, skull * CF(x * 11.6, 24.4, -1), mood.flame, M.Neon, { shape = BALL, name = "Eye" })
		table.insert(tinted, { p, "flame", 1 })
	end
	for i, q in { { 18, 140, 0.9 }, { 21, 157, 1 }, { 183, 152, 0.95 }, { 190, 172, 0.8 }, { 199, 190, 0.66 }, { 209, 204, 0.5 } } do
		put(f, "fortspine1", at(q[1], q[2], WATER - 1.2) * A(0, i > 2 and rad(i * 12) or 0, 0.12 * sin(i * 2)), q[3] * 1.35, FAR, function(g, cf, k)
			add(g, V(5, 5, 6) * k, cf, "E6DCC4", M.Sandstone)
			add(g, V(1.6, 11, 2.4) * k, cf * CF(0, 6 * k, 0), "DDD0B8", M.Sandstone)
		end)
	end
	breathe()
	-- скалы-столбы поднимаются над стенами, дальше острова и корабли
	local rng = Random.new(77)
	for i, q in { { 76, 196, 0.5, 2 }, { 118, 196, 0.62, 2 }, { -58, 210, 0.6, 2 }, { -104, 172, 0.46, 2 }, { -136, 214, 0.55, 1 }, { 148, 230, 0.5, 1 }, { -8, 430, 1.1, 1 }, { 40, 560, 1.7, 3 }, { 88, 480, 1.4, 1 }, { 160, 620, 1.9, 2 }, { -160, 540, 1.5, 3 }, { -92, 500, 1.6, 2 }, { -46, 640, 2, 1 }, { 8, 760, 2.4, 2 } } do
		if FEW and i % 2 == 0 and i > 4 then
			continue
		end
		local cf = at(q[1], q[2], WATER)
		if Props.models.isle1 then
			disc(f, cf * CF(0, 0.15, 0), 63 * q[3], 0.5, "F2FCFF")
			Props.put(f, "isle" .. q[4], cf * A(0, q[4] == 3 and 0 or i * 1.9, 0), q[3], FAR)
		else
			disc(f, cf * CF(0, 0.2, 0), 26 * q[3], 0.5, "F2FCFF")
			Props.stack(f, cf, 22 * q[3], 60 * q[3], { "8C8676", "A39A86", "5FB04E" }, rng, { M.Slate, M.Slate, M.Grass }, 4)
		end
		breathe()
	end
	for i, q in FEW and { { -20, 300, 0.6 } } or { { -20, 330, 0.6 }, { 70, 300, 2.2 }, { -120, 340, 4 } } do
		local p = Props.ship(f, at(q[1], q[2], WATER - 0.6) * A(0, q[3], 0), 1.5, true)
		if p then
			local cf = p.CFrame
			table.insert(live, function(t)
				p.CFrame = cf * CF(0, sin(t * 0.8 + i) * 0.7, 0) * A(sin(t * 0.7 + i) * 0.025, 0, 0)
			end)
		end
		breathe()
	end
	-- красная луна: встаёт из моря за спиной короля в третьей фазе и в ярости
	for i, q in { { 62, "FF8A78", 0 }, { 78, "FF5A4E", 0.72 }, { 104, "FF3A3A", 0.88 } } do
		local p = add(f, Vector3.one * q[1], at(-14, 400, 128), q[2], M.Neon, { shape = BALL, t = 1, name = "Moon" })
		p.CastShadow = false
		table.insert(moon, { p, p.CFrame, q[3] })
		if FEW and i == 2 then
			break
		end
	end
	-- грозовые облака стеной у горизонта. Их цвет ведёт mood
	local list = {}
	for i = 1, FEW and 7 or 15 do
		local cf = at(i / (FEW and 7 or 15) * 360 + rng:NextNumber(-8, 8), i % 3 == 0 and rng:NextNumber(520, 700) or rng:NextNumber(840, 1000), i % 3 == 0 and rng:NextNumber(190, 260) or rng:NextNumber(40, 110))
		if Props.models.cloud1 then
			local p = Props.put(f, "cloud" .. (i % 3 == 0 and 2 or i % 2 * 2 + 1), cf * A(0, i % 2 * pi, 0), i % 3 == 0 and rng:NextNumber(1.3, 2) or rng:NextNumber(2.8, 4), { shadow = false })
			table.insert(list, { p, p.CFrame - C })
			table.insert(tinted, { p, "cloud", i % 3 == 0 and 0.92 or 1 })
		else
			for j = -1, 1 do
				local d = 120 - math.abs(j) * 40
				local p = add(f, Vector3.one * d, cf * CF(j * 80, 0, 0), "FFFFFF", M.SmoothPlastic, { shape = BALL })
				table.insert(tinted, { p, "cloud", 1 })
			end
		end
	end
	table.insert(live, function(t)
		local turn = A(0, t * 0.005, 0)
		for _, q in list do
			q[1].CFrame = turn * q[2] + C
		end
	end)
end

-------------------------------------------------------------------------------
-- собрать крепость. Работает по чуть-чуть, чтобы игра не замирала
function Fort.build()
	if state ~= "none" then
		return
	end
	base = workspace:FindFirstChild("Fortress")
	if not base then
		return
	end
	state = "work"
	task.spawn(function()
		local t0 = os.clock()
		local function breathe()
			if os.clock() - t0 > MeshKit.slice then
				task.wait()
				t0 = os.clock()
			end
		end
		local ok, err = pcall(function()
			local solid = Props.fort()
			local f = Instance.new("Folder")
			f.Name = "Fort"
			folder = f
			floor(f)
			walls(f, breathe)
			things(f, breathe)
			outside(f, breathe)
			around(f, breathe)
			-- модели на месте: простой пол и зубцы сервера больше не нужны, опора перил становится невидимой
			if solid then
				local lite = base:FindFirstChild("Lite")
				if lite then
					lite:Destroy()
				end
				for _, p in base:GetChildren() do
					if p.Name == "Rail" then
						p.Transparency, p.CastShadow = 1, false
					elseif p.Name == "Base" then
						p.Color = hex("8E8688")
					end
				end
			end
			-- море уходит вместе с крепостью: из порта вдали не должно быть видно чужой воды
			for _, name in { "Sea", "Bed" } do
				local p = base:FindFirstChild(name)
				if p then
					p.Parent = f
					if name == "Sea" then
						table.insert(tinted, { p, "sea", 1 })
					end
				end
			end
		end)
		state = "done"
		Fort.ready = ok
		moodK = 0 -- покрасить всё новое
		if not ok then
			warn("fortress: " .. tostring(err))
		end
	end)
end

-- настроение крепости. nil: спокойный вечер. o: { flame, sea, cloud, wind, moon }
function Fort.mood(o)
	local new = o or CALM
	if new == to then
		return
	end
	from, to, moodK = table.clone(mood), new, 0
end
-- сильный удар рядом: знамёна и огонь относит порывом. k: 0..1
function Fort.gust(k)
	wind = math.min(1, math.max(wind, k))
end

function Fort.step(dt, cam)
	if state == "none" then
		-- модели порта готовы (отсюда берутся и острова, и сундуки): потихоньку строим крепость
		if Props.ready then
			Fort.build()
		end
		return
	elseif not folder or state ~= "done" then
		return
	end
	local near = (cam.CFrame.Position - C).Magnitude < NEAR
	if near ~= shown then
		shown = near
		folder.Parent = near and workspace or nil
	end
	if not near then
		return
	end
	now += dt
	wind *= math.exp(-1.7 * dt)
	if moodK < 1 then
		moodK = math.min(1, moodK + dt / 1.6)
		for k, v in to do
			mood[k] = type(v) == "number" and from[k] + (v - from[k]) * moodK or from[k]:Lerp(v, moodK)
		end
		for _, q in tinted do
			q[1].Color = Props.shade(mood[q[2]], q[3])
		end
		for _, q in fires do
			q[1].Color = mood.flame
		end
		for _, q in moon do
			q[1].Transparency = 1 - mood.moon * (1 - q[3])
			q[1].CFrame = q[2] - V(0, 110 * (1 - mood.moon) ^ 2, 0)
		end
		for _, q in lamps do
			q[1].Color = mood.flame
		end
	end
	for _, fn in live do
		fn(now)
	end
	-- огонь: языки растут и опадают, порывом их прижимает
	for _, q in fires do
		local i = q[4]
		local up = 1 + 0.16 * sin(now * 9 + i * 2.1) + 0.1 * sin(now * 15.7 + i) - 0.4 * wind
		local fat = 1 + 0.09 * sin(now * 11 + i * 1.3) + 0.25 * wind
		local size = V(q[3].X * fat, q[3].Y * up, q[3].Z * fat)
		q[1].Size = size
		q[1].CFrame = q[2] * CF(0, (size.Y - q[3].Y) / 2, 0) * A(0.16 * wind * sin(now * 13 + i), sin(now * 1.7 + i) * 0.5, 0)
	end
	for _, q in lamps do
		q[1].Brightness = q[2] * (0.92 + 0.12 * sin(now * 10 + q[3] * 2) + 0.06 * sin(now * 17 + q[3]))
	end
end

-- для тестов: собрать сразу и показать
function Fort.now()
	local keep = MeshKit.slice
	MeshKit.slice = 1e9
	Fort.build()
	MeshKit.slice = keep
	if folder then
		shown, folder.Parent = true, workspace
	end
	return folder
end

return Fort
