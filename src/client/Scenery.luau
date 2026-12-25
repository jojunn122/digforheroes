-- ОКРУЖЕНИЕ МИРА: море или равнина, берег, горизонт и растения порта. Каждый видит окружение своего мира:
-- в мире 1 вокруг пиратское море, в мире 3 марсианская пустыня. Сервер про это не знает.
-- Порт, мостики и острова игроков ставит сервер (Map, Islands).
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Props = require(Shared.Props)
local Worlds = require(Shared.Worlds)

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
		sea = { "1B9FE0", M.Glass, 0.3 }, bed = { "0F4F86", M.Sand }, wet = "C9A86C", foam = "F2FCFF", shallow = "4FD8DC",
	},
	kelp = {
		sea = { "18A894", M.Glass, 0.3 }, bed = { "0B4F52", M.Sand }, wet = "237A5E", foam = "CFFFE8", shallow = "57E0B0",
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

local folder, live, token = nil, {}, 0
local vacants = {} -- [остров] = украшения свободного острова

local function sub(name)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = folder
	return f
end
local function polar(deg, r, y)
	return CF(Layout.at(deg, r, y)) * A(0, rad(-deg) + math.pi / 2, 0)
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
end

local function buildShore(t)
	local f = sub("Shore")
	-- e: насколько полоса шире берега. Сдвигаем её в море на половину, чтобы она не заходила в шахту
	local function band(o, list, e, y, h, color, mat, hub, step)
		for i = 1, #list, step or 1 do
			local c = list[i]
			local k = hub and 0 or e / 2
			local p = disc(f, CF(o + V(c.x + c.nx * k, y - i % 3 * 0.03, c.z + c.nz * k)), c.r + (hub and e or e / 2), h, color, mat)
			p.CanCollide = h > 1
		end
	end
	for slot = 0, Layout.SLOTS do
		local hub = slot == 0
		local list = hub and Layout.hubCoast() or Layout.coast(slot)
		local o = hub and V(0, TOP, 0) or Layout.origin(slot)
		if not (FEW and t.foam) then
			band(o, list, 2.6, -0.8, 3, t.wet, M.Sand, hub)
		end
		if t.foam then
			band(o, list, FEW and 1.8 or 4.2, -1.08, 0.3, t.foam, nil, hub)
		end
		if t.shallow and not FEW then
			band(o, list, 13, -1.9, 0.8, t.shallow, M.Sand, hub, 2)
		end
	end
end

-------------------------------------------------------------------------------
-- Горизонт у каждого мира свой
local function clouds(f, n, color, rng)
	local list = {}
	for i = 1, FEW and math.ceil(n / 2) or n do
		local c = polar(i / n * 360 + rng:NextNumber(-14, 14), rng:NextNumber(420, 820), rng:NextNumber(170, 290))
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

local HORIZON = {}

function HORIZON.palms(f, rng, breathe)
	-- далёкие острова: песок, зелень, скала
	for i, s in { { 12, 430, 74, 62 }, { 38, 640, 120, 118 }, { 83, 520, 82, 54 }, { 128, 720, 150, 150 }, { 152, 400, 58, 46 }, { 196, 600, 110, 96 }, { 232, 480, 76, 70 }, { 300, 690, 140, 132 }, { 336, 520, 88, 64 } } do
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
	-- скалы в море рядом, у подножия пена
	for i = 0, 8, FEW and 2 or 1 do
		local at = polar(i * 40 + 22 + rng:NextNumber(-7, 7), rng:NextNumber(248, 330), -3)
		local k = rng:NextNumber(1.3, 2.6)
		disc(f, at * CF(0, 1.92, 0), 9.5 * k, 0.4, "F2FCFF")
		Props.cliff(f, at, k, rng, "8F8574", i % 2 == 0 and "5DAE4B" or nil)
	end
	-- арка из камня
	local arch = polar(262, 300, -4)
	for i = 0, 8 do
		local a = i / 8 * math.pi
		add(f, V(17, 19 - i % 2 * 3, 17), arch * CF(cos(a) * 40, sin(a) * 52, 0) * A(0.1 * i, 0.4 * i, a), i % 2 == 0 and "9A8E7C" or "857A69", M.Slate)
	end
	breathe()
	for i, s in { { 58, 330, 0.7 }, { 168, 300, 2.4 }, { 284, 420, 4 }, { 350, 380, 1.2 } } do
		if FEW and i > 2 then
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

function HORIZON.kelp(f, rng, breathe)
	for i = 0, FEW and 9 or 17 do
		Props.kelp(f, polar(i * 20 + rng:NextNumber(-6, 6), rng:NextNumber(235, 480), -8), rng:NextNumber(4, 8), rng)
	end
	breathe()
	for i = 0, 9, FEW and 2 or 1 do
		local at = polar(i * 36 + 18, rng:NextNumber(260, 420), -4)
		disc(f, at * CF(0, 2.9, 0), 24, 0.4, "CFFFE8")
		Props.coral(f, at, rng:NextNumber(5, 9), rng, ({ "FF6F91", "FFA24D", "B07BFF", "FF8AD0" })[i % 4 + 1])
	end
	breathe()
	for _, s in { { 20, 640, 130, 110 }, { 95, 560, 96, 84 }, { 160, 700, 150, 140 }, { 240, 590, 110, 96 }, { 310, 660, 130, 120 } } do
		Props.stack(f, polar(s[1], s[2], -4), s[3], s[4], { "2F9E7A", "3FB68B", "C9628A", "3E8F96", "57C79A" }, rng, { M.Sand, M.Grass, M.Limestone, M.Slate, M.Grass }, 5)
	end
	Props.clam(f, polar(270, 250, -3), 13)
	clouds(f, 8, "D8FFF0", rng)
	-- светящиеся медузы плывут над водой, со дна поднимаются пузыри
	for i = 0, FEW and 3 or 6 do
		local list = {}
		local k = rng:NextNumber(2.6, 4.4)
		local tone = i % 2 == 0 and "FF9BE0" or "8FF0FF"
		table.insert(list, { add(f, V(4, 4, 4) * k, CENTER, tone, M.Neon, { shape = BALL, t = 0.25 }), CF(0, 0, 0) })
		table.insert(list, { add(f, V(2, 2, 2) * k, CENTER, "FFFFFF", M.Neon, { shape = BALL }), CF(0, 0.4 * k, 0) })
		for j = 0, 4 do
			local a = j / 5 * TAU
			table.insert(list, { add(f, V(0.35, 5, 0.35) * k, CENTER, shade(tone, 0.85), M.Neon, { t = 0.2 }), CF(cos(a) * 1.2 * k, -3.6 * k, sin(a) * 1.2 * k), j })
		end
		local R, y = 190 + i * 32, 44 + i % 3 * 26
		table.insert(live, function(now)
			local a = i * 0.95 + now * 0.012
			local c = CF(cos(a) * R, TOP + y + sin(now * 0.7 + i) * 6, sin(a) * R)
			for _, q in list do
				q[1].CFrame = q[3] and c * A(sin(now * 1.4 + q[3]) * 0.14, 0, cos(now * 1.2 + q[3]) * 0.14) * q[2] or c * q[2]
			end
		end)
	end
	for i = 0, FEW and 7 or 17 do
		local p = add(f, Vector3.one * rng:NextNumber(1, 2.6), CENTER, "D8FFF6", M.Glass, { shape = BALL, t = 0.45 })
		local at, speed = Layout.at(i * 47, 94 + i % 4 * 5, -2), rng:NextNumber(3, 6)
		table.insert(live, function(now)
			local y = (now * speed + i * 9) % 46
			p.CFrame = CF(at + V(sin(now + i) * 1.4, y, cos(now * 0.8 + i) * 1.4))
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

function HORIZON.rocks(f, rng, breathe)
	for i = 0, 17 do
		local r = rng:NextNumber(50, 120)
		hill(f, polar(i * 20 + rng:NextNumber(-8, 8), 262 + r + i % 3 * 70, -3), r, r * rng:NextNumber(0.1, 0.17), i % 2 == 0 and "BE5630" or "AA4A27", M.Sand)
	end
	for i = 0, 12 do
		local h = rng:NextNumber(70, 170)
		Props.stack(f, polar(i * 27.7 + rng:NextNumber(-7, 7), rng:NextNumber(440, 860), -4), h * rng:NextNumber(0.5, 0.8), h, { "8F3B20", "A64A28", "7E3319", "C05E36", "95401F", "B5532F" }, rng, M.Sandstone, 6)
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
			local at = V(cos(a) * (270 + i * 40), TOP - 1, sin(a) * (270 + i * 40))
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
		Props.stack(f, polar(i * 45 + 20, rng:NextNumber(560, 820), -4), rng:NextNumber(60, 110), rng:NextNumber(70, 150), { "7F85A6", "959BBB", "6E7394", "A9AFCC", "8389A9" }, rng, M.Rock, 5)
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
		for j = 0, 4 do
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
		local last = Layout.at(a, 205, -5)
		for j = 1, 4 do
			r = 205 + j * rng:NextNumber(38, 60)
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
local function buildFlora(kit)
	local f = sub("Flora")
	local rng = Random.new(77)
	for bay = 0, 7 do
		for _, s in { -1, 1 } do
			local deg = bay * 45 + s * 13.5
			local at = Layout.face(deg, 74, true)
			local k = rng:NextNumber(1, 1.45)
			if kit == "palms" then
				Props.palm(f, at, k, rng, FEW)
				if not FEW then
					Props.bush(f, at * CF(s * 2.6, 0, 1.5), 0.9, rng)
				end
				if bay % 2 == 1 and not FEW then
					Props.palm(f, Layout.face(deg - s * 5, 69, true), k * 0.75, rng)
				end
			elseif kit == "kelp" then
				Props.kelp(f, at, k, rng)
				if FEW then
					continue
				end
				Props.coral(f, at * CF(s * 3, 0, 1), 0.8, rng, bay % 2 == 0 and "FF6F91" or "FFA24D")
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
		end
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

-- свободные острова: землю ставит сервер, а украшения каждый видит под свой мир
local function dressVacant()
	local street = workspace:FindFirstChild("Street")
	for slot = 1, Layout.SLOTS do
		local isle = street and street:FindFirstChild("Vacant" .. slot)
		if isle and not vacants[slot] and folder then
			local f = sub("Free" .. slot)
			vacants[slot] = f
			paint(isle)
			Props.scatter(f, f, Worlds.List[Scenery.world].props, Layout.spots(slot), slot, FEW)
			return true -- по одному за раз, чтобы не было рывка
		elseif not isle and vacants[slot] then
			vacants[slot]:Destroy()
			vacants[slot] = nil
		end
	end
	return false
end

-- телефон: мелочи с сервера не нужны
local function dropDetail()
	local street, plots = workspace:FindFirstChild("Street"), workspace:FindFirstChild("Plots")
	for _, f in street and street:GetChildren() or {} do
		local d = f:FindFirstChild("Detail")
		if d then
			d:Destroy()
		end
	end
	for _, plot in plots and plots:GetChildren() or {} do
		local deco = plot:FindFirstChild("Deco")
		local d = deco and deco:FindFirstChild("Detail")
		if d then
			d:Destroy()
		end
	end
end

-- луч маяка и кольцо портала: детали сервера, но крутит их каждый у себя
local function bindPort()
	local street = workspace:FindFirstChild("Street")
	local house = street and street:FindFirstChild("Lighthouse")
	local beacon = house and house:FindFirstChild("Beacon")
	if beacon then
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
	if folder then
		folder:Destroy()
	end
	folder, live, vacants = Instance.new("Folder"), {}, {}
	folder.Name = "Scenery"
	folder.Parent = workspace
	local kit = Worlds.List[world].props
	local t = THEME[kit]
	buildSea(t)
	buildShore(t)
	buildFlora(kit)
	bindPort()
	local street = workspace:FindFirstChild("Street")
	paint(street and street:FindFirstChild("Square"))
	-- горизонт строим частями, чтобы игра не замирала
	task.spawn(function()
		HORIZON[kit](sub("Horizon"), Random.new(world * 31), function()
			task.wait()
			if token ~= mine then
				coroutine.yield() -- мир сменили на полпути: эта сборка больше не нужна
			end
		end)
	end)
end

local slow = 0
function Scenery.step(dt, cam)
	if not folder then
		return
	end
	-- в данже и у мирового босса карта далеко: ничего не двигаем
	local p = cam.CFrame.Position
	if p.X * p.X + p.Z * p.Z > 900 ^ 2 or p.Y > TOP + 300 then
		return
	end
	slow -= dt
	if slow <= 0 then
		slow = dressVacant() and 0.05 or 0.5
		if FEW then
			dropDetail()
		end
	end
	if p.Y < TOP - 30 then
		return -- глубоко в шахте моря не видно
	end
	local now = os.clock()
	for _, f in live do
		f(now)
	end
end

return Scenery
