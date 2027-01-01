-- ОКРУЖЕНИЕ МИРА: море или равнина, берег, горизонт, облака, растения и постройки порта. Каждый видит окружение своего мира:
-- в мире 1 вокруг пиратское море, в мире 3 марсианская пустыня. Сервер про это не знает.
-- Порт, мостики и землю островов ставит сервер (Map, Islands). Украшения всех восьми островов рисуем тут: занятый остров под мир
-- хозяина, свободный под мир игрока. Гладкие модели берём из Props.models, без Mesh API то же самое собирается из деталей.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Props = require(Shared.Props)
local Worlds = require(Shared.Worlds)
local MeshKit = require(Shared.MeshKit)
local Shore = require(script.Parent.Shore)
local Haunt = require(script.Parent.Haunt)

local Scenery = { world = nil }
local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local add, disc, rod, ring, shade = Props.add, Props.disc, Props.rod, Props.ring, Props.shade
local TOP, TAU, sin, cos, rad = Layout.TOP, math.pi * 2, math.sin, math.cos, math.rad
local FEW = UserInputService.TouchEnabled and not UserInputService.MouseEnabled -- телефон: деталей меньше
local BALL = Enum.PartType.Ball
local CENTER = CF(0, TOP, 0)
local SIZE = 1000 -- половина моря: край уходит за горизонт

-- sea: поверхность (solid: по ней можно ходить), bed: дно, wet и foam: полосы у берега, shallow: отмель, sand: земля порта
local THEME = {
	palms = {
		sea = { "1B9FE0", M.Glass, 0.48 }, bed = { "0E62A8", M.Sand }, wet = "D2B47A", foam = "F2FCFF", shallow = "5CE6DC",
	},
	dunes = {
		sea = { "CBDAE9", M.Sand, 0, solid = true }, wet = "9DB3CA",
	},
	rocks = {
		sea = { "B34E29", M.Sand, 0, solid = true }, wet = "A34523",
	},
	crystals = {
		sea = { "9197B6", M.Salt, 0, solid = true }, wet = "A3A9C6",
	},
	void = {
		sea = { "160C2B", M.Glass, 0.25 }, bed = { "0A0614", M.Basalt }, wet = "1E1433", foam = "8A5BFF", shallow = "3A1F70",
	},
}

-- какие файлы моделей нужны миру раньше остальных. Последний нужен островам
local WANTS, WILD = { palms = { "MapTownMesh" }, dunes = { "MapHuecoMesh", "MapWildMesh", "MapPalaceMesh" } }, { "MapWildMesh" }

local folder, live, token = nil, {}, 0
local isles = {} -- [остров] = { папка, ключ, что в нём движется }
local groups = {} -- папки окружения: глубоко в шахте и в данже их снимаем с карты, см. curtain
local busy = false -- украшаем острова по одному
local loading = false -- модели уже грузятся
local crypt = false -- модели страшного порта собраны (или их не будет)

local function sub(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = folder
	table.insert(groups, f)
	return f
end
-- всё, что дальше 170, это горизонт: острова выросли, и он отодвинут вместе с ними
local function polar(deg, r, y)
	if r > 170 then
		r += Layout.SPREAD
	end
	return CF(Layout.at(deg, r, y)) * A(0, rad(-deg) + math.pi / 2, 0)
end

-- долгую работу делим на кадры. Мир сменили на полпути: эта сборка больше не нужна, бросаем её
local function pacer(mine)
	local t0 = os.clock()
	return function()
		if os.clock() - t0 > MeshKit.slice then
			task.wait()
			t0 = os.clock()
		end
		if token ~= mine then
			coroutine.yield()
		end
	end
end

-- кроны, флаги: качаются вокруг своей точки
local function wind(list, crown, top, k)
	local off, i = top:ToObjectSpace(crown.CFrame), #list
	table.insert(list, function(now)
		local gust = 0.6 + 0.4 * sin(now * 0.35 + i)
		crown.CFrame = top * A(sin(now * 1.15 + i) * 0.035 * k * gust, sin(now * 0.7 + i * 2) * 0.05 * k, cos(now * 0.95 + i * 1.7) * 0.035 * k * gust) * off
	end)
end
local function flag(list, f, cf, k, pole)
	local cloth, at = Props.flag(f, cf, k, pole)
	if cloth and not FEW then
		wind(list, cloth, at, 2.6)
	end
end

-------------------------------------------------------------------------------
-- Поверхность и берег
local function buildSea(t)
	local f = sub("Sea")
	local tide = {}
	for _, r in Layout.sheet(SIZE) do
		local size, mid = V(r[2] - r[1], 1, r[4] - r[3]), V((r[1] + r[2]) / 2, TOP, (r[3] + r[4]) / 2)
		local p = add(f, size, CF(mid + V(0, Layout.WATER - 0.5, 0)), t.sea[1], t.sea[2], { t = t.sea[3], name = "Sea" })
		p.CanCollide = t.sea.solid == true
		if not t.sea.solid then
			table.insert(tide, { p, p.CFrame })
		end
		if t.bed then
			add(f, V(size.X, 2, size.Z), CF(mid + V(0, -11, 0)), t.bed[1], t.bed[2])
		end
	end
	if #tide > 0 and not FEW then
		-- прилив: вода то накрывает пену у берега, то открывает
		table.insert(live, function(now)
			local y = sin(now * 0.8) * 0.09
			for _, q in tide do
				q[1].CFrame = q[2] + V(0, y, 0)
			end
		end)
	end
	-- гребни волн: светлые дуги появляются, проходят немного и тонут
	if t.foam then
		local part, mid = Shore.crest(t.foam)
		local rng = Random.new(5)
		for i = 1, part and (FEW and 8 or 26) or 0 do
			local p = i == 1 and part or part:Clone()
			local at = polar(i * 137.5, 214 + (i * 61) % 190, Layout.WATER - 0.05) * CF(mid) * A(0, rng:NextNumber(-0.4, 0.4), 0)
			local k, size, speed = rng:NextNumber(0.8, 1.7), p.Size, rng:NextNumber(0.1, 0.16)
			p.Name, p.Size, p.CFrame, p.Parent = "Crest", size * k, at, f
			table.insert(live, function(now)
				local q = (now * speed + i * 0.37) % 1
				p.CFrame = at * CF(0, sin(q * math.pi) * 0.3 - 0.24, (q - 0.5) * 9)
			end)
		end
	end
end

-- берег одного куска суши: порта (slot 0) или острова. Невидимые круги держат игрока у воды, сверху гладкий песок и пена.
-- Без Mesh API круги видны, а по краю лежат полосы пены и отмели, как раньше
local function buildShore(f, slot, w, t, moves, breathe)
	local hub = slot == 0
	local coast = hub and Layout.hubCoast() or Layout.coast(slot)
	local o = hub and V(0, TOP, 0) or Layout.origin(slot)
	local waves = next(Props.models) and Shore.beach(f, CF(o), coast, not hub and Layout.LAND or nil, w.ground, w.groundMat, t, FEW, breathe)
	-- e: насколько полоса шире берега. Сдвигаем её в море на половину, чтобы она не заходила в шахту
	local function band(e, y, h, color, mat, step)
		for i = 1, #coast, step or 1 do
			local c = coast[i]
			local k = hub and 0 or e / 2
			local p = disc(f, CF(o + V(c.x + c.nx * k, y - i % 3 * 0.03, c.z + c.nz * k)), c.r + (hub and e or e / 2), h, color, mat)
			if h > 1 then
				p.CanCollide = true
				if waves then
					p.Transparency = 1
				end
			end
		end
	end
	if not (FEW and t.foam) or waves then
		band(2.6, -0.8, 3, t.wet, M.Sand)
	end
	if waves then
		for _, q in waves do
			table.insert(moves, function(now)
				local k = 1 + sin(now * (q[4] == 1 and 0.8 or 0.55) + slot + q[4] * 2) * (q[4] == 1 and 0.007 or 0.016)
				q[1].Size = V(q[3].X * k, q[3].Y, q[3].Z * k)
			end)
		end
		return
	end
	if t.foam then
		band(FEW and 1.8 or 4.2, -1.08, 0.3, t.foam, nil)
	end
	if t.shallow and not FEW then
		band(13, -1.9, 0.8, t.shallow, M.Sand, 2)
	end
end

-------------------------------------------------------------------------------
-- Горизонт у каждого мира свой
-- облака: далеко у горизонта стоят высокие башни, над головой плывут поменьше
local function clouds(f, n, color, rng)
	local list = {}
	local solid = Props.models.cloud4 ~= nil
	for i = 1, FEW and math.ceil(n / 2) or n do
		local turn = i / n * 360 * (FEW and 2 or 1) + rng:NextNumber(-9, 9)
		if solid then
			local far = i % 3 ~= 0
			local c = polar(turn, far and rng:NextNumber(980, 1250) or rng:NextNumber(480, 720), far and rng:NextNumber(70, 150) or rng:NextNumber(210, 300))
			local k = far and rng:NextNumber(2.9, 4.2) or rng:NextNumber(1.2, 1.9)
			local p = Props.put(f, "cloud" .. (far and i % 2 * 2 + 1 or i % 2 * 2 + 2), c * A(0, i % 2 * math.pi, 0), k, { color = color, shadow = false })
			table.insert(list, { p, p.CFrame })
			continue
		end
		local c = polar(turn, rng:NextNumber(420, 820), rng:NextNumber(170, 290))
		local k = rng:NextNumber(0.8, 1.5)
		for j = -2, 2 do
			local r = (52 - math.abs(j) * 14) * k * rng:NextNumber(0.85, 1.1)
			local p = add(f, V(r, r, r), c * CF(j * 25 * k, r * 0.16, rng:NextNumber(-8, 8)), color, M.SmoothPlastic, { shape = BALL })
			table.insert(list, { p, p.CFrame })
		end
	end
	-- облака плывут по кругу очень медленно
	table.insert(live, function(now)
		local turn = A(0, now * 0.004, 0)
		for _, q in list do
			q[1].CFrame = turn * q[2]
		end
	end)
end

-- гора на горизонте: гладкая модель нужного роста, без моделей сложенная из плит
local function mountain(f, name, at, r, h, color, plates, rng, mat, n)
	local m = Props.models[name]
	if m then
		local p = Props.put(f, name, at * A(0, rng:NextNumber(0, TAU), 0), 1, { color = color, shadow = false })
		p.Size = V(r * 2.3, h * 1.1, r * 2.3)
		p.CFrame = CF(at.Position + V(0, h * 0.5, 0)) * p.CFrame.Rotation
		return
	end
	Props.stack(f, at, r, h, plates, rng, mat, n)
end

local HORIZON = {}

function HORIZON.palms(f, rng, breathe)
	-- далёкие острова: водопад, каменный столб и череп. { угол, расстояние, радиус, высота, модель, куда смотрит }
	local FAR = { { 12, 430, 74, 62, 1 }, { 38, 640, 120, 118, 2 }, { 83, 520, 82, 54, 3 }, { 128, 720, 150, 150, 1 }, { 152, 400, 58, 46, 2 }, { 196, 600, 110, 96, 1 }, { 232, 470, 92, 70, 3 }, { 300, 690, 140, 132, 2 }, { 336, 520, 88, 64, 1 } }
	local solid = Props.models.isle3 ~= nil
	for i, s in FAR do
		if solid then
			if not FEW or i % 2 == 1 then
				local at = polar(s[1], s[2], Layout.WATER)
				disc(f, at * CF(0, 0.1, 0), s[3] * 1.1, 0.6, "F2FCFF")
				Props.put(f, "isle" .. s[5], at * A(0, s[5] == 3 and 0.25 or i * 1.9, 0), s[3] / 60, { shadow = false })
				breathe()
			end
			continue
		end
		local at = polar(s[1], s[2], -3)
		disc(f, at * CF(0, 1.9, 0), s[3] * 1.16, 1, "F2FCFF")
		local top = Props.stack(f, at, s[3], s[4], { "E6CF97", "5FB04E", "4C9C45", "8C8676", "A39A86", "57A84B" }, rng, { M.Sand, M.Grass, M.Grass, M.Slate, M.Slate, M.Grass }, 6)
		if s[2] < 530 then
			for j = 0, FEW and 0 or 2 do
				Props.palm(f, at * A(0, j * 2.1 + i, 0) * CF(s[3] * 0.84, s[4] * 0.12, 0), 3.4, rng, true)
			end
		elseif i % 2 == 0 then
			Props.cliff(f, top * CF(0, -8, 0), 3, rng, "8C8676", "57A84B")
		end
	end
	breathe()
	-- островки рядом, у подножия пена
	for i = 0, solid and FEW and -1 or 8, (solid or FEW) and 2 or 1 do
		local at = polar(i * 40 + 22 + rng:NextNumber(-7, 7), rng:NextNumber(252, 330), solid and Layout.WATER or -3)
		if solid then
			local k = rng:NextNumber(0.24, 0.36)
			disc(f, at * CF(0, 0.1, 0), 65 * k, 0.5, "F2FCFF")
			Props.put(f, "isle" .. (i % 4 == 0 and 2 or 1), at * A(0, i, 0), k, { shadow = false })
			continue
		end
		local k = rng:NextNumber(1.3, 2.6)
		disc(f, at * CF(0, 1.92, 0), 9.5 * k, 0.4, "F2FCFF")
		Props.cliff(f, at, k, rng, "8F8574", i % 2 == 0 and "5DAE4B" or nil)
	end
	breathe()
	for i, s in { { 58, 330, 0.7 }, { 168, 300, 2.4 }, { 284, 420, 4 }, { 350, 380, 1.2 } } do
		if FEW and i > (solid and 0 or 2) or solid and i > 3 then
			break
		end
		Props.ship(f, polar(s[1], s[2], -1.4) * A(0, s[3], 0), 1.5, true)
	end
	Props.rowboat(f, CF(-93, TOP - 1.2, 12) * A(0, 1.9, 0), 1.2)
	Props.rowboat(f, CF(-99, TOP - 1.2, -13) * A(0, 1.2, 0), 1.2)
	Props.rowboat(f, CF(92, TOP - 1.2, 15) * A(0, 0.4, 0), 1.2)
	clouds(f, 11, "FFFFFF", rng)
	-- буйки качаются, чайки кружат
	for i = 0, 5 do
		local at = CF(Layout.at(45 * i + 45, 108, -1.1))
		local list = {}
		for _, q in { { V(2.4, 2.4, 2.4), 0, "E0383E", BALL }, { V(0.5, 2.6, 0.5), 1.9, "F4EBD8" }, { V(0.9, 0.9, 0.9), 3.4, "FFE27A", BALL } } do
			table.insert(list, { add(f, q[1], at * CF(0, q[2], 0), q[3], q[3] == "FFE27A" and M.Neon or nil, { shape = q[4] or Enum.PartType.Block }), CF(0, q[2], 0) })
		end
		table.insert(live, function(now)
			local c = at * CF(0, sin(now * 1.3 + i) * 0.25, 0) * A(sin(now * 1.1 + i) * 0.13, 0, cos(now * 0.9 + i * 2) * 0.13)
			for _, q in list do
				q[1].CFrame = c * q[2]
			end
		end)
	end
	for i = 0, FEW and 3 or 7 do
		local body = add(f, V(0.9, 0.7, 2.6), CENTER, "FFFFFF")
		local l, r = add(f, V(3, 0.2, 1.2), CENTER, "F1F5F8"), add(f, V(3, 0.2, 1.2), CENTER, "F1F5F8")
		local R, y, speed, turn = 40 + i * 17, 46 + i % 3 * 14, 0.16 + i % 3 * 0.05, i * 2.4
		table.insert(live, function(now)
			local a = now * speed + turn
			local c = CF(cos(a) * R, TOP + y + sin(now * 0.6 + i) * 3, sin(a) * R) * A(0, -a + math.pi, 0) * A(0, 0, 0.25)
			local flap = sin(now * 7 + i) * 0.55 * math.clamp(sin(now * 0.7 + i) + 0.6, 0, 1)
			body.CFrame = c
			l.CFrame = c * A(0, 0, -flap - 0.12) * CF(-1.7, 0.1, 0)
			r.CFrame = c * A(0, 0, flap + 0.12) * CF(1.7, 0.1, 0)
		end)
	end
end

-- пологий холм: приплюснутый шар. Обычный Ball не сплющить, а целый такого размера достал бы под землёй до шахт
local function hill(f, at, r, h, color, mat)
	local p = add(f, V(r * 2.4, h * 3.2, r * 2.4), at * CF(0, -h * 0.6, 0), color, mat)
	local m = Instance.new("SpecialMesh")
	m.MeshType = Enum.MeshType.Sphere
	m.Parent = p
end

-- угол от порта к своему острову: туда ставим дворец, чтобы игрок видел его за своей шахтой. Острова ещё нет: первый
local function homeward()
	local me, plots = Players.LocalPlayer, workspace:FindFirstChild("Plots")
	for slot = 1, me and plots and Layout.SLOTS or 0 do
		local p = plots:FindFirstChild("Plot" .. slot)
		if p and p:GetAttribute("Owner") == me.UserId then
			local _, d = Layout.origin(slot)
			return math.deg(math.atan2(d.Z, d.X))
		end
	end
	local _, d = Layout.origin(1)
	return math.deg(math.atan2(d.Z, d.X))
end

-- БЕЛАЯ ПУСТЫНЯ. Дюны рядами до горизонта, дворец с куполом в светлом тумане, над ним тонкий месяц и тёмные полосы туч
function HORIZON.dunes(f, rng, breathe)
	local solid = Props.models.dune1 ~= nil
	local home = homeward()
	-- ближние ряды ниже, дальние выше. К порту смотрит то светлый склон, то тёмный
	for row, q in { { 262, 0.62, 10 }, { 345, 0.95, 10 }, { 470, 1.35, 9 }, { 640, 1.8, 8 } } do
		for i = 1, q[3], FEW and row > 1 and 2 or 1 do
			local deg = home + (i + row * 0.5) / q[3] * 360 + rng:NextNumber(-7, 7)
			local off = math.abs((deg - home + 180) % 360 - 180)
			local k = q[2] * rng:NextNumber(0.85, 1.2) * (off < 34 and row > 1 and 0.72 or 1) -- перед дворцом дюны ниже
			local at = polar(deg, q[1] + rng:NextNumber(-22, 22), -1.6)
			if solid then
				Props.put(f, i % 3 == 0 and "dune1" or "dune2", at * A(0, rng:NextNumber(-0.3, 0.3) + ((i + row) % 3 == 0 and 0 or math.pi), 0), k, { shadow = false })
			else
				local r = 46 * k
				hill(f, at * CF(0, -1.4, 0), r, 13 * k, (i + row) % 3 == 0 and "D5E3F0" or "9FB4C9", M.Sand)
			end
		end
		breathe()
	end
	-- дворец
	local at = polar(home + 6, 800, -3)
	if solid then
		Props.put(f, "palace1", at, 1.6, { shadow = false }).Material = M.Neon -- светится сам: туман, а не камень
		Props.put(f, "palace1rim", at, 1.6, { color = "7FB8CC", shadow = false }).Material = M.Neon
	else
		add(f, V(290, 290, 290), at * CF(0, -64, 0), "4F86A0", M.SmoothPlastic, { shape = BALL })
		for _, q in { { -120, 20, 205 }, { -175, 13, 160 }, { 120, 19, 200 }, { 172, 14, 150 } } do
			disc(f, at * CF(q[1], q[3], 0), q[2], q[3], "3F7890", M.SmoothPlastic)
			disc(f, at * CF(q[1], q[3] + 1.5, 0), q[2] * 1.05, 2, "A9DDED", M.Neon)
		end
	end
	-- светлый туман у подножия
	for i = 0, FEW and 2 or 5 do
		add(f, V(560 - i * 40, 22 + i * 12, 6), at * CF((i % 2 - 0.5) * 90, 11 + i * 5, -176 - i * 9), "A5D4E6", M.SmoothPlastic, { t = 0.8 + i * 0.025 })
	end
	breathe()
	-- месяц висит левее дворца, вокруг бледный ореол
	local moon = CFrame.lookAt(Layout.at(home - 33, 900, 236), V(0, TOP, 0))
	local r = 52
	if solid then
		Props.put(f, "moon1", moon * A(0, 0, rad(20)), r, { color = "E9FAFF", shadow = false }).Material = M.Neon
	else
		for i = 1, 13 do
			local a = 0.75 + (i - 1) / 12 * (TAU - 1.5)
			add(f, V(13 * sin((i - 0.5) / 13 * math.pi) + 1.5, 20, 2), moon * A(0, 0, a + rad(20)) * CF(r, 0, 0), "E9FAFF", M.Neon)
		end
	end
	for i, q in { { 1, "2E5A73", 0.55 }, { 1.5, "8FD3EA", 0.93 }, { 2.3, "6FB9D6", 0.96 } } do
		add(f, V(1, r * 2 * q[1], r * 2 * q[1]), moon * CF(0, 0, 3 + i * 2) * A(0, math.pi / 2, 0), q[2], M.SmoothPlastic, { shape = Enum.PartType.Cylinder, t = q[3] })
	end
	-- тучи: длинные тёмные полосы, плывут очень медленно
	local list = {}
	for i = 1, FEW and 5 or 22 do
		local c = polar(i * 137.5, rng:NextNumber(760, 1100), rng:NextNumber(150, 420))
		local w, h = rng:NextNumber(300, 520), rng:NextNumber(26, 60)
		local tone = i % 3 == 0 and "34637A" or i % 3 == 1 and "214A60" or "152D3C"
		local p
		if Props.models.cloud1 then
			p = Props.put(f, "cloud" .. i % 2 * 2 + 1, c, 1, { color = tone, shadow = false })
			p.Size, p.CFrame = V(w, h, 90), c
		else
			p = add(f, V(w, h * 0.5, 60), c, tone, M.SmoothPlastic, { t = 0.25 })
		end
		table.insert(list, { p, p.CFrame })
	end
	table.insert(live, function(now)
		local turn = A(0, now * 0.003, 0)
		for _, q in list do
			q[1].CFrame = turn * q[2]
		end
	end)
	breathe()
	-- за оградой: редкие деревья, белые кубы, рёбра и маска, которую видно издалека
	for i = 0, FEW and 6 or 15 do
		Props.bare(f, polar(home + i * 22.5 + 11 + rng:NextNumber(-6, 6), rng:NextNumber(212, 330), -1.4), rng:NextNumber(1.6, 3), rng, FEW or i % 2 == 0)
	end
	for i, q in { { 24, 300, 2 }, { -22, 340, 2.6 }, { 78, 360, 3 }, { 150, 310, 2.2 }, { 215, 350, 2.8 }, { 290, 320, 2.4 } } do
		if not FEW or i < 4 then
			Props.whitegate(f, polar(home + q[1], q[2], -1.8) * A(0, rng:NextNumber(-0.5, 0.5), 0), q[3])
		end
	end
	Props.bonemask(f, polar(home + 118, 268, -8) * A(0, 0.2, 0.12), 4.2)
	if not FEW then
		Props.ribs(f, polar(home + 190, 270, -4) * A(0, 0.5, 0), 4)
	end
	Props.bonemask(f, polar(home - 64, 282, -10) * A(0, -0.2, -0.16), 5)
	Props.ribs(f, polar(home + 46, 262, -4) * A(0, 1, 0), 3.4)
	Props.ruin(f, polar(home - 100, 250, -2), 2.6)
	breathe()
	-- духовные огоньки плывут над песком
	for i = 0, FEW and 7 or 21 do
		local p = add(f, V(0.5, 0.5, 0.5) * rng:NextNumber(0.7, 1.7), CENTER, i % 3 == 0 and "FFFFFF" or "9FE4FF", M.Neon, { shape = BALL })
		local R, y, speed = 40 + i * 9, rng:NextNumber(5, 22), rng:NextNumber(0.012, 0.03)
		table.insert(live, function(now)
			local a = i * 2.4 + now * speed
			p.CFrame = CF(cos(a) * R + sin(now * 0.4 + i) * 3, TOP + y + sin(now * 0.7 + i) * 2.2, sin(a) * R)
		end)
	end
end

function HORIZON.rocks(f, rng, breathe)
	for i = 0, 17 do
		local r = rng:NextNumber(50, 120)
		hill(f, polar(i * 20 + rng:NextNumber(-8, 8), 262 + r + i % 3 * 70, -3), r, r * rng:NextNumber(0.1, 0.17), i % 2 == 0 and "BE5630" or "AA4A27", M.Sand)
	end
	for i = 0, 12 do
		local h = rng:NextNumber(70, 170)
		mountain(f, "mesa1", polar(i * 27.7 + rng:NextNumber(-7, 7), rng:NextNumber(440, 860), -4), h * rng:NextNumber(0.5, 0.8), h, i % 2 == 0 and "D2693C" or "B9532F", { "8F3B20", "A64A28", "7E3319", "C05E36", "95401F", "B5532F" }, rng, M.Sandstone, 6)
	end
	breathe()
	for i = 0, 7 do
		Props.crater(f, polar(i * 45 + 12, rng:NextNumber(236, 330), -1.2), rng:NextNumber(12, 22), "A84B27", M.Sandstone, i % 3 == 0 and "FF7A2E" or nil)
	end
	for i = 0, 9 do
		Props.rocks(f, polar(i * 36 + 5, rng:NextNumber(222, 280), -2), rng:NextNumber(2, 3.6), rng, i % 2 == 0 and "8F3B20" or "9C4526", M.Rock)
	end
	-- колония под куполами
	local c = polar(285, 330, -1.2)
	for _, q in { { 0, 0, 34 }, { 52, 12, 20 }, { -48, 16, 17 } } do
		local at = c * CF(q[1], 0, q[2])
		disc(f, at * CF(0, 3, 0), q[3] * 1.06, 6, "D9DEE6", M.Metal)
		add(f, Vector3.one * q[3] * 1.9, at * CF(0, 2, 0), "BFE8FF", M.Glass, { shape = BALL, t = 0.45 })
		for j = 0, 3 do
			add(f, V(4, 6 + j * 4, 4) * (q[3] / 34), at * A(0, j * 1.6, 0) * CF(q[3] * 0.4, 5 + j, 0), j % 2 == 0 and "F2F4F8" or "FF9A3D", M.SmoothPlastic)
		end
		add(f, V(1.4, 1.4, 1.4) * q[3] / 12, at * CF(0, q[3] * 0.98, 0), "FF3B3B", M.Neon, { shape = BALL })
	end
	rod(f, c * V(30, 3, 4), c * V(36, 3, 6), 8, "D9DEE6", M.Metal)
	Props.probe(f, polar(48, 240, -1.4) * A(0, 1, 0), 3.4)
	-- два спутника в небе
	add(f, Vector3.one * 60, polar(210, 900, 420), "E6B79A", M.Rock, { shape = BALL })
	add(f, Vector3.one * 26, polar(236, 900, 340), "C99A80", M.Rock, { shape = BALL })
	clouds(f, 6, "F0B48E", rng)
	-- пыльные вихри бродят по пустыне
	for i = 0, FEW and 0 or 2 do
		local list = {}
		for j = 0, 8 do
			table.insert(list, add(f, V(1.2, (5 + j * 2.6) * 2, (5 + j * 2.6) * 2), CENTER, j % 2 == 0 and "D9824F" or "C86E3E", M.SmoothPlastic, { shape = Enum.PartType.Cylinder, t = 0.62 + j * 0.03 }))
		end
		table.insert(live, function(now)
			local a = i * 2.1 + now * 0.02
			local at = V(cos(a) * (326 + i * 40), TOP - 1, sin(a) * (326 + i * 40))
			for j, p in list do
				p.CFrame = CF(at + V(sin(now * 1.7 + j * 0.7) * j * 0.7, j * 5, cos(now * 1.5 + j * 0.7) * j * 0.7)) * A(0.12, now * 3, math.pi / 2)
			end
		end)
	end
end

function HORIZON.crystals(f, rng, breathe)
	for i = 0, 15 do
		local r = rng:NextNumber(60, 130)
		hill(f, polar(i * 22.5, 270 + r + i % 3 * 80, -3), r, r * rng:NextNumber(0.1, 0.18), i % 2 == 0 and "9EA4C2" or "888EAD", M.Salt)
	end
	for i = 0, 11 do
		Props.crater(f, polar(i * 30 + 8, rng:NextNumber(232, 380), -1.2), rng:NextNumber(12, 30), "9AA0BE", M.Rock)
	end
	breathe()
	for i = 0, 10 do
		local k = rng:NextNumber(3.5, 8)
		Props.crystal(f, polar(i * 33 + 3, rng:NextNumber(240, 460), -3), k, rng, ({ "FF9BFF", "8FB8FF", "B48CFF" })[i % 3 + 1], ({ "A88BFF", "D9E6FF", "FF7AB8" })[i % 3 + 1])
	end
	for i = 0, 7 do
		mountain(f, "peak1", polar(i * 45 + 20, rng:NextNumber(560, 820), -4), rng:NextNumber(60, 110), rng:NextNumber(70, 150), i % 2 == 0 and "A9AFCC" or "8E94B8", { "7F85A6", "959BBB", "6E7394", "A9AFCC", "8389A9" }, rng, M.Rock, 5)
	end
	breathe()
	-- планета с кольцом над горизонтом
	local c = CFrame.lookAt(Layout.at(205, 900, 330), V(0, TOP, 0))
	add(f, Vector3.one * 270, c, "5B6BD6", M.SmoothPlastic, { shape = BALL })
	add(f, Vector3.one * 262, c * CF(0, 14, 10), "8FA4FF", M.SmoothPlastic, { shape = BALL })
	for i, q in { { 190, 24, "C9B4E8" }, { 222, 18, "8F74D6" } } do
		ring(f, c * A(0, 0, rad(-18)) * A(rad(68), 0, 0), q[1], FEW and 24 or 40, q[2], 2, q[3], M.Neon)
	end
	-- осколки медленно кружат над равниной
	for i = 0, FEW and 5 or 11 do
		local s = rng:NextNumber(3, 8)
		local p = add(f, V(s * 0.6, s * 1.7, s * 0.6), CENTER, i % 2 == 0 and "FF9BFF" or "8FB8FF", M.Neon)
		local R, y = 205 + i * 9, 30 + i % 4 * 20
		table.insert(live, function(now)
			local a = i * 0.7 + now * 0.015
			p.CFrame = CF(cos(a) * R, TOP + y + sin(now * 0.5 + i) * 4, sin(a) * R) * A(now * 0.2 + i, now * 0.3, 0.4)
		end)
	end
end

function HORIZON.void(f, rng, breathe)
	-- летающие острова: сверху плоские, снизу сужаются
	for i = 0, 13 do
		local r, y = rng:NextNumber(22, 60), rng:NextNumber(10, 130)
		local at = polar(i * 25.7, rng:NextNumber(270, 620), y)
		local q = r
		if Props.models.float1 then
			Props.put(f, "float1", at * A(0, i, 0), r / 30, { color = i % 2 == 0 and "6A52A0" or "57428A", shadow = false })
		end
		for j = 0, Props.models.float1 and -1 or 4 do
			disc(f, at * CF(rng:NextNumber(-3, 3), -j * r * 0.3, rng:NextNumber(-3, 3)), q, r * 0.34, j == 0 and "3A2C58" or j % 2 == 0 and "1E1636" or "271C45", M.Slate)
			q *= 0.7
		end
		if i % 2 == 0 then
			Props.crystal(f, at, r / 9, rng, "9B6BFF", "FF5CC8")
		else
			Props.obelisk(f, at, r / 11)
		end
	end
	breathe()
	-- трещины светятся сквозь тёмную гладь
	for i = 0, FEW and 11 or 23 do
		local a, r = i * 15 + rng:NextNumber(-5, 5), 100
		local last = Layout.at(a, 261, -5)
		for j = 1, 4 do
			r = 261 + j * rng:NextNumber(38, 60)
			local b = Layout.at(a + rng:NextNumber(-7, 7), r, -5)
			rod(f, last, b, 2.6 - j * 0.5, i % 3 == 0 and "FF5CC8" or "8A4DFF", M.Neon)
			last = b
		end
	end
	-- чёрное солнце
	local c = CFrame.lookAt(Layout.at(230, 880, 330), V(0, TOP, 0))
	add(f, Vector3.one * 210, c, "050308", M.SmoothPlastic, { shape = BALL })
	ring(f, c, 128, 36, 9, 6, { "FFFFFF", "E3C8FF" }, M.Neon)
	ring(f, c * CF(0, 0, 4), 146, 36, 14, 4, { "9B6BFF", "7A3DFF" }, M.Neon)
	-- разорванный портал и осколки, которые к нему тянутся
	local g = polar(60, 330, 46)
	for i = 0, 19 do
		if i % 7 ~= 3 then
			add(f, V(9, 15, 9), g * A(0, 0, i / 20 * TAU) * CF(44 + i % 3 * 3, 0, 0) * A(0, i, 0), i % 2 == 0 and "2A1E46" or "3D2B66", M.Slate)
			add(f, V(3, 14, 3), g * A(0, 0, i / 20 * TAU) * CF(35, 0, 0), i % 2 == 0 and "FF5CC8" or "9B6BFF", M.Neon)
		end
	end
	for i = 0, FEW and 7 or 17 do
		local s = rng:NextNumber(2, 7)
		local p = add(f, V(s, s * 1.4, s), CENTER, i % 3 == 0 and "9B6BFF" or "2A1E46", i % 3 == 0 and M.Neon or M.Slate)
		local R, y = 100 + i % 5 * 28, 34 + i % 6 * 12
		table.insert(live, function(now)
			local a = i * 1.13 + now * 0.03
			p.CFrame = CF(cos(a) * R, TOP + y + sin(now * 0.4 + i) * 5, sin(a) * R) * A(now * 0.15 + i, now * 0.2, i)
		end)
	end
end

-------------------------------------------------------------------------------
-- Растения порта: стоят в промежутках между мостиками
local GREEN = { palms = "7CC653" }
local function buildFlora(kit, breathe)
	local f = sub("Flora")
	local rng = Random.new(77)
	for bay = 0, 7 do
		for _, s in { -1, 1 } do
			local deg = bay * 45 + s * 13.5
			local at = Layout.face(deg, 74, true)
			local k = rng:NextNumber(1, 1.45)
			if GREEN[kit] and next(Props.models) then
				Shore.lawn(f, Layout.face(deg - s * 1.5, 69.5, true, -0.02), rng:NextNumber(6.4, 8), (bay * 2 + s) % 3 + 1, GREEN[kit])
			end
			if kit == "palms" then
				local crown, top = Props.palm(f, at, k, rng, FEW)
				if crown and not FEW then
					wind(live, crown, top, 1)
				end
				Props.grass(f, at, 5, FEW and 2 or 7, rng)
				if not FEW then
					Props.bush(f, at * CF(s * 2.6, 0, 1.5), 0.9, rng)
				end
				if bay % 2 == 1 and not FEW then
					local c2, t2 = Props.palm(f, Layout.face(deg - s * 3.1, 75.7, true), k * 0.8, rng) -- парой к первой, сбоку от палаток и домов
					if c2 then
						wind(live, c2, t2, 1.2)
					end
				end
			elseif kit == "dunes" then
				Props.bare(f, at, k * 0.95, rng, FEW)
				if FEW then
					continue
				end
				Props.twig(f, at * CF(s * 3, 0, 1), 1, rng)
			elseif kit == "rocks" then
				Props.rocks(f, at, k * 1.1, rng, "A64A28", M.Rock)
				if bay % 2 == 1 then
					Props.mesa(f, at * CF(s * 2, 0, 2.5), 0.8, rng)
				end
			elseif kit == "crystals" then
				Props.crystal(f, at, k * 0.9, rng, bay % 2 == 0 and "FF9BFF" or "8FB8FF")
			else
				Props[bay % 2 == 0 and "shards" or "obelisk"](f, at, bay % 2 == 0 and k or 0.85, rng)
			end
			breathe()
		end
	end
end

-- Уголки порта: четыре широких промежутка между мостиками. В мире 1 там пиратский посёлок, в остальных скамейки с видом на море
local CORNERS = { 45, 135, 225, 315 }
local TOWN = {
	function(f, base, rng) -- рыбацкая хижина
		Props.put(f, "tavern1", base * CF(0, 0, 3.4), 0.96)
		Props.barrel(f, base * CF(-9.6, 0, -3.4), 0.95)
		Props.barrel(f, base * CF(-10.2, 0, -0.6), 0.8)
		Props.crate(f, base * CF(9.8, 0, -3) * A(0, 0.3, 0), 0.9)
		flag(live, f, base * CF(11, 0, 4), 0.9, 17)
	end,
	function(f, base, rng) -- шатёр капитана и гора золота
		Props.put(f, "tent2", base * CF(-1, 0.2, 2.6), 0.86)
		Props.put(f, "loot1", base * CF(10.4, 0, -1) * A(0, 0.5, 0), 0.72)
		Props.chest(f, base * CF(7, 0, -6.4) * A(0, -0.3, 0), 0.9, true)
		flag(live, f, base * CF(-12.4, 0, -2), 0.9, 16)
	end,
	function(f, base, rng) -- вышка и палатка
		Props.put(f, "tower1", base * CF(-6.6, 0, 3.4), 0.92)
		local cloth, at = Props.flag(f, base * CF(-6.6, 24 * 0.92, 3.4), 0.7, 7)
		if cloth and not FEW then
			wind(live, cloth, at, 2.6)
		end
		Props.put(f, "tent1", base * CF(6.6, 0.2, 3) * A(0, 0.3, 0), 0.92)
		Props.crate(f, base * CF(0.4, 0, -2.6) * A(0, 0.5, 0), 0.8)
	end,
	function(f, base, rng) -- лагерь у костра
		Props.put(f, "tent1", base * CF(-6.5, 0.2, 3.2) * A(0, -0.5, 0), 0.92)
		Props.put(f, "tent1", base * CF(6.5, 0.2, 3.2) * A(0, 0.5, 0), 0.92)
		local fire, core = Props.fire(f, base * CF(0, 0, -5), 1)
		if not FEW then -- пламя дышит
			local a, b, s1, s2 = fire.CFrame, core.CFrame, fire.Size, core.Size
			table.insert(live, function(now)
				local q, w = 1 + sin(now * 9) * 0.08 + sin(now * 14.3) * 0.05, 1 + cos(now * 11) * 0.1
				fire.Size, fire.CFrame = V(s1.X, s1.Y * q, s1.Z), a * CF(0, s1.Y * (q - 1) / 2, 0) * A(0, now * 1.6, 0)
				core.Size, core.CFrame = V(s2.X, s2.Y * w, s2.Z), b * CF(0, s2.Y * (w - 1) / 2, 0)
			end)
		end
		Props.chest(f, base * CF(0, 0, 4.6), 0.9, true)
		Props.barrel(f, base * CF(1, 0, 8.4), 0.9)
		flag(live, f, base * CF(0, 0, 9.4), 1, 18)
	end,
}
-- то же для белой пустыни
local WASTE = {
	function(f, base, rng) -- ворота и дерево
		Props.whitegate(f, base * CF(-3.4, 0, 2.6), 0.95)
		Props.bare(f, base * CF(8.6, 0, 1), 1.25, rng, FEW)
		Props.crystal(f, base * CF(-11.4, 0, -1.6), 0.45, rng, "CFE9FF", "8FCBFF")
	end,
	function(f, base, rng) -- маска
		Props.bonemask(f, base * CF(0, 0, 3), 1.2)
		Props.bare(f, base * CF(-10, 0, 1.6), 1, rng, FEW)
		Props.twig(f, base * CF(8, 0, -1), 1.2, rng)
	end,
	function(f, base, rng) -- развалины
		Props.ruin(f, base * CF(0, 0, 1.6), 1.1)
		Props.twig(f, base * CF(-9.6, 0, -2), 1.1, rng)
		Props.crystal(f, base * CF(10.4, 0, 0), 0.5, rng, "CFE9FF", "8FCBFF")
	end,
	function(f, base, rng) -- рёбра
		Props.ribs(f, base * CF(0, 0, 2.4) * A(0, rad(90), 0), 1.05)
		Props.bare(f, base * CF(11.6, 0, 3), 0.9, rng, FEW)
		Props.rocks(f, base * CF(-11, 0, -1), 0.8, rng, "A9BACB")
	end,
}
local function buildCorners(kit, breathe)
	local f = sub("Corners")
	for i, deg in CORNERS do
		local rng = Random.new(40 + i)
		if kit == "palms" and Props.models.tavern1 then
			local base = Layout.face(deg, 69.5, false)
			Shore.lawn(f, base * CF(0, -0.02, 1.5), 13.5, i % 3 + 1, GREEN.palms)
			TOWN[i](f, base, rng)
			Props.grass(f, base * CF(0, 0, 2), 14, FEW and 4 or 16, rng, 1.1)
			breathe()
			continue
		end
		if kit == "dunes" then
			local base = Layout.face(deg, 69.5, false)
			WASTE[i](f, base, rng)
			breathe()
			continue
		end
		local base = Layout.face(deg, 66, true)
		Props.rocks(f, base * CF(-9, 0, -6), 1.1, rng, "938B7C")
		Props.rocks(f, base * CF(9, 0, -7), 0.8, rng, "8A8276")
		add(f, V(7, 0.5, 2), base * CF(0, 1.9, -3), "A97448", M.WoodPlanks, Props.SOLID)
		add(f, V(7, 1.6, 0.4), base * CF(0, 3.2, -1.9) * A(rad(-10), 0, 0), "A97448", M.WoodPlanks)
		for _, s in { -1, 1 } do
			add(f, V(0.6, 1.8, 1.8), base * CF(s * 2.8, 0.9, -3), "5A3A1E", M.Wood, Props.SOLID)
		end
		Props.torch(f, base * CF(5.4, 0, -2.4), 1)
		if i % 2 == 0 then
			Props.barrel(f, base * CF(-5.6, 0, -2.4), 0.9)
		else
			Props.crate(f, base * CF(-5.8, 0, -2.6) * A(0, 0.4, 0), 0.8)
		end
		breathe()
	end
end

-- сервер сложил корабль, бочки и ящики из деталей. Модель готова: детали прячем (опора остаётся), модель ставим
local function swapServer()
	local street = workspace:FindFirstChild("Street")
	local swaps = street and street:FindFirstChild("Swaps")
	for _, s in swaps and swaps:GetChildren() or {} do
		if not Props.models[s.Name] or s:GetAttribute("Done") then
			continue
		end
		s:SetAttribute("Done", true)
		for _, p in s:GetDescendants() do
			if p:IsA("BasePart") then
				if p.CanCollide then
					p.Transparency, p.CastShadow = 1, false
				else
					p:Destroy()
				end
			end
		end
		Props.put(s, s.Name, s:GetAttribute("At"), s:GetAttribute("K"), { soft = true })
	end
end
-- флаг на мачте, свет фонарей и окон корабля: своё у каждого клиента
local function dressShip(f)
	local street = workspace:FindFirstChild("Street")
	local swaps = Props.models.ship1 and street and street:FindFirstChild("Swaps")
	local ship = swaps and swaps:FindFirstChild("ship1")
	if not ship then
		return
	end
	local at = ship:GetAttribute("At")
	local top = at * CF(-6.45, 42.6, 0) * A(0, 2.6, 0)
	wind(live, Props.put(f, "flag1", top, 1.05), top, 2.6)
	for _, s in { -1, 1 } do
		local p = add(f, V(0.5, 0.5, 0.5), at * CF(-23.7, 13.4, s * 5.4), "FFD98A", M.Neon)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = 18, 1.2, p.Color
		l.Parent = p
	end
end

-- земля порта и свободных островов под цвет мира
local function paint(root)
	local w = Worlds.List[Scenery.world]
	for _, p in root and root:GetChildren() or {} do
		if p.Name == "Ground" then
			p.Color, p.Material = w.ground, w.groundMat
		end
	end
end

-- острова: землю ставит сервер, берег и украшения мы. Делаем по одному и по чуть-чуть, чтобы не было рывка
local function dressIsle()
	if busy then
		return
	end
	local street, plots = workspace:FindFirstChild("Street"), workspace:FindFirstChild("Plots")
	for slot = 1, Layout.SLOTS do
		local free = street and street:FindFirstChild("Vacant" .. slot)
		local plot = plots and plots:FindFirstChild("Plot" .. slot)
		local world = plot and plot:GetAttribute("World") or free and Scenery.world
		local wants = world and WANTS[Worlds.List[world].props] or WILD
		if world and not Props.have(wants[#wants]) then
			continue -- модели для этого острова ещё грузятся
		end
		local own = plot ~= nil and plot:GetAttribute("Owner") == (Players.LocalPlayer and Players.LocalPlayer.UserId)
		local key = world and world .. (plot and "p" or "v") .. (own and "o" or "")
		local old = isles[slot]
		if (old and old.key) == key then
			continue
		end
		if old then
			table.remove(groups, table.find(groups, old.f))
			old.f:Destroy()
			old.fine:Destroy()
			isles[slot] = nil
		end
		if key then
			busy = true
			local mine, f = token, sub("Isle" .. slot)
			local moves = {}
			local fine = Instance.new("Folder") -- трава, кусты и мелочи: ставим на карту, когда игрок рядом (Scenery.step)
			fine.Name = "Fine"
			isles[slot] = { f = f, fine = fine, key = key, live = moves, at = (Layout.origin(slot)) }
			if free and not plot then
				paint(free)
			end
			task.spawn(function()
				local ok, err = pcall(function()
					local breathe = pacer(mine)
					local w = Worlds.List[world]
					buildShore(f, slot, w, THEME[Worlds.List[Scenery.world].props], moves, breathe)
					if GREEN[w.props] and next(Props.models) then
						for i, s in Layout.spots(slot) do
							if s.big or s.mid or not s.pier and i % 3 == 0 then
								Shore.lawn(s.big and f or fine, s.cf * CF(0, -0.02, 0), s.big and 12.5 or s.mid and 8.5 or 5, i % 3 + 1, GREEN[w.props])
							end
						end
					end
					breathe()
					local sway = Props.scatter(f, fine, w.props, Layout.spots(slot), slot, FEW, not own)
					if own and not FEW then
						for _, q in sway do
							wind(moves, q[1], q[2], 1)
						end
					end
				end)
				busy = false
				if not ok then
					warn("island " .. slot .. ": " .. tostring(err))
				end
			end)
		end
		return
	end
end

-- телефон: мелочи с сервера не нужны
local function dropDetail()
	local street = workspace:FindFirstChild("Street")
	for _, f in street and street:GetChildren() or {} do
		local d = f:FindFirstChild("Detail")
		if d then
			d:Destroy()
		end
	end
end

-- луч маяка и кольцо портала: детали сервера, но крутит их каждый у себя
local function bindPort(kit)
	local street = workspace:FindFirstChild("Street")
	local house = street and street:FindFirstChild("Lighthouse")
	local beacon = house and house:FindFirstChild("Beacon")
	if beacon and kit ~= "dunes" then
		local at = CF(beacon.CFrame.Position)
		local beams = {}
		for _, s in { 0, 1 } do
			local p = add(folder, V(2.4, 2.4, 110), at, "FFF3C4", M.Neon, { t = 0.84, name = "Beam" })
			table.insert(beams, { p, A(0, s * math.pi, 0) * CF(0, 0, -58) })
		end
		table.insert(live, function(now)
			local turn = at * A(0, now * 0.5, 0)
			for _, q in beams do
				q[1].CFrame = turn * q[2]
			end
		end)
	end
	local gate = street and street:FindFirstChild("Gate")
	local spin = gate and gate:FindFirstChild("Spin")
	local core = gate and gate:FindFirstChild("Portal")
	if spin and core then
		local mid, list = core.CFrame, {}
		for _, p in spin:GetChildren() do
			table.insert(list, { p, p:GetAttribute("At") or mid:ToObjectSpace(p.CFrame) })
			p:SetAttribute("At", list[#list][2])
		end
		table.insert(live, function(now)
			local turn = mid * A(0, 0, now * 0.35)
			for _, q in list do
				q[1].CFrame = turn * q[2]
			end
		end)
	end
end

-------------------------------------------------------------------------------
function Scenery.set(world)
	if world == Scenery.world then
		return
	end
	Scenery.world = world
	token += 1
	local mine = token
	Haunt.off()
	for _, q in isles do
		q.fine:Destroy()
	end
	for _, f in groups do -- снятые с карты вместе с folder не удалятся
		f:Destroy()
	end
	if folder then
		folder:Destroy()
	end
	folder, live, isles, groups, busy = Instance.new("Folder"), {}, {}, {}, false
	folder.Name = "Scenery"
	folder.Parent = workspace
	local w = Worlds.List[world]
	local kit = w.props
	local t = THEME[kit]
	buildSea(t)
	bindPort(kit)
	local street = workspace:FindFirstChild("Street")
	paint(street and street:FindFirstChild("Square"))
	-- остальное строим частями, чтобы игра не замирала. Сначала ждём модели: без Mesh API они «готовы» сразу и пустые
	task.spawn(function()
		local breathe = pacer(mine)
		if not loading then
			loading = true
			local Gate = require(game:GetService("ReplicatedStorage").Shared.MeshGate)
			Gate.hurry(WANTS[kit] or WILD, 2)
			task.spawn(Props.load, kit ~= "palms" and (WANTS[kit] or WILD) or nil)
		end
		local function need(file)
			while not Props.have(file) do
				task.wait()
			end
			breathe()
		end
		need(kit == "palms" and "MapPalmMesh" or (WANTS[kit] or WILD)[1])
		buildShore(sub("Shore"), 0, w, t, live, breathe)
		if kit == "dunes" then
			require(game:GetService("ReplicatedStorage").Shared.MeshGate).hurry(Props.CRYPT, 3)
			Props.crypt()
			crypt = true
			breathe()
		end
		buildFlora(kit, breathe)
		need("MapTownMesh")
		buildCorners(kit, breathe)
		need("MapShipMesh")
		if kit ~= "dunes" then
			dressShip(sub("Ship"))
		end
		need(kit == "dunes" and "MapWildMesh" or "MapLandMesh")
		HORIZON[kit](sub("Horizon"), Random.new(world * 31), breathe)
	end)
end

-- крыша таверны и кракен: игрок под крышей, а камера над ней. Тогда крыша тает, и видно зал. Только у себя
local ROOF, roofK = { "tavroof1", "kraken1", "xmas1" }, 0
function Scenery.roof(dt, cam)
	local me = Players.LocalPlayer
	local root = me and me.Character and me.Character:FindFirstChild("HumanoidRootPart")
	local q = root and root.CFrame.Position
	local under = q ~= nil and q.X * q.X + q.Z * q.Z < 22.5 ^ 2 and q.Y < TOP + 9 and q.Y > TOP - 5 and cam.CFrame.Position.Y > TOP + 9.5
	local k = math.clamp(roofK + (under and dt or -dt) * 4, 0, 1)
	if k == roofK then
		return
	end
	roofK = k
	local street = workspace:FindFirstChild("Street")
	local swaps = street and street:FindFirstChild("Swaps")
	for _, name in ROOF do
		local f = swaps and swaps:FindFirstChild(name)
		for _, p in f and f:GetDescendants() or {} do
			if p:IsA("BasePart") then
				p.LocalTransparencyModifier = k * 0.93
			end
		end
	end
	for _, name in Haunt.folder and Haunt.ROOF or {} do
		local p = Haunt.folder:FindFirstChild(name)
		if p then
			p.LocalTransparencyModifier = k * 0.93
		end
	end
end

-- ЗАНАВЕС. Глубоко в шахте, в данже и у мирового босса карту не видно, а игра всё равно считает её тени и детали.
-- Снимаем окружение с карты по папке за кадр, на обратном пути ставим по три, ближний остров первым
local shut = false
local function curtain(p)
	local away = p.X * p.X + p.Z * p.Z > 900 ^ 2 or p.Y > TOP + 300
	shut = away or p.Y < TOP - (shut and 120 or 160)
	local want, left = nil, 1
	if not shut then
		want, left = folder, 3
	end
	local best, far
	while left > 0 do
		best, far = nil, math.huge
		for i, f in groups do
			if f.Parent ~= want then
				local slot = tonumber(f.Name:match("^Isle(%d+)"))
				local d = slot and (isles[slot].at - p).Magnitude or 90 + i
				if d < far then
					best, far = f, d
				end
			end
		end
		if not best then
			break
		end
		best.Parent = want
		left -= 1
	end
	return away
end

local slow = 0
local FINE = FEW and 105 or 150 -- с какого расстояния на острове видна мелочь
local turn = 0
function Scenery.step(dt, cam)
	if not folder then
		return
	end
	local p = cam.CFrame.Position
	if curtain(p) then
		return -- в данже и у мирового босса карта далеко: ничего не двигаем
	end
	slow -= dt
	if slow <= 0 then
		slow = 0.1
		dressIsle()
		swapServer()
		if crypt and Worlds.List[Scenery.world].props == "dunes" then
			Haunt.step(workspace:FindFirstChild("Street"), folder)
		end
		if FEW then
			dropDetail()
		end
		for _, q in isles do
			local d = (q.at - p).Magnitude
			local on = d < (q.fine.Parent and FINE + 15 or FINE)
			if on ~= (q.fine.Parent ~= nil) then
				q.fine.Parent = on and q.f or nil
			end
		end
	end
	if p.Y < TOP - 30 then
		return -- глубоко в шахте моря не видно
	end
	Scenery.roof(dt, cam)
	local now = os.clock()
	-- за кадр двигается половина карты, в следующий кадр вторая: всё тут медленное, глазу хватает 30 раз в секунду
	turn += 1
	for i, f in live do
		if (i + turn) % 2 == 0 then
			f(now)
		end
	end
	-- на чужих островах качается только то, что рядом
	for _, q in isles do
		if (q.at - p).Magnitude < 150 then
			for i, f in q.live do
				if (i + turn) % 2 == 0 then
					f(now)
				end
			end
		end
	end
end

return Scenery
