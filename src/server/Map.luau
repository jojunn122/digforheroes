-- ОБЩАЯ КАРТА: порт в центре (площадь, корабль, маяк, портал босса, причал), мостики к островам и невидимые стены.
-- Размеры и места берёт из Shared.Layout. Море, берег и горизонт рисует клиент (client/Scenery): у каждого мира они свои.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Props = require(Shared.Props)
local Npcs = require(Shared.Npcs)
local Booths = require(script.Parent.Booths)
local Signs = require(script.Parent.Signs)
local Islands = require(script.Parent.Islands)

local Map = {}
local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local add, disc, rod, ring, shade = Props.add, Props.disc, Props.rod, Props.ring, Props.shade
local SOLID, SHADOW = Props.SOLID, Props.SHADOW
local TOP, TAU, rad = Layout.TOP, math.pi * 2, math.rad
local CENTER = CF(0, TOP, 0)
local STONE, DARK = "8C8F94", "5C6066"

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

local function lamp(part, range, power)
	local l = Instance.new("PointLight")
	l.Range, l.Brightness, l.Color = range, power, part.Color
	l.Parent = part
end

-- стена по ломаной линии
local WALL = 60
local function wall(parent, line)
	for i = 1, #line - 1 do
		local a, b = line[i], line[i + 1]
		local at = V(0, TOP - 4 + WALL / 2, 0)
		local p = add(parent, V(1, WALL, (b - a).Magnitude + 0.9), CFrame.lookAt((a + b) / 2 + at, b + at), "FFFFFF", nil, SOLID)
		p.Name, p.Transparency, p.CastShadow = "Barrier", 1, false
	end
end

-------------------------------------------------------------------------------
-- Площадь
local function buildSquare(f)
	-- Ground: землю клиент перекрашивает под мир игрока
	local GROUND = { solid = true, name = "Ground" }
	disc(f, CENTER, 73, 6, "EBD49A", M.Sand, GROUND)
	for i, c in Layout.hubCoast() do
		disc(f, CENTER * CF(c.x, -0.05 - i % 3 * 0.05, c.z), c.r, 6, "EBD49A", M.Sand, GROUND)
	end
	local floor = disc(f, CENTER * CF(0, Layout.WADE, 0), Layout.HUB + 1.5, 2, "FFFFFF", nil, SOLID)
	floor.Name, floor.Transparency, floor.CastShadow = "Shallow", 1, false

	-- мостовая кругами
	for i, r in { { Layout.PAVE, "8A7B66", M.Slate }, { Layout.PAVE - 2.4, "CDB88F", M.Cobblestone }, { 38, "8A7B66", M.Slate }, { 36, "DCCAA2", M.Cobblestone }, { 17.5, "8A7B66", M.Slate }, { 16, "B9A47A", M.Cobblestone } } do
		disc(f, CENTER * CF(0, 0.04 + i * 0.07, 0), r[1], 1, r[2], r[3], SOLID)
	end
	-- роза ветров: лучи показывают на острова, широкие дощатые дорожки ведут к мостикам
	for slot = 1, Layout.SLOTS do
		local _, d = Layout.origin(slot)
		local way = CFrame.lookAt(CENTER.Position, CENTER.Position + d)
		add(f, V(8, 1, 46), way * CF(0, 0.06, -58), "A97448", M.WoodPlanks, SOLID)
		for _, s in { -1, 1 } do
			add(f, V(0.7, 1.2, 46), way * CF(s * 4.3, 0.1, -58), "6B4526", M.Wood, SOLID)
		end
		-- стрелка компаса: два клина лежат на мостовой остриём к острову
		for _, s in { -1, 1 } do
			local flat = way * CF(s * 1.9, 0.3, -27) * CFrame.fromMatrix(Vector3.zero, V(0, s, 0), V(s, 0, 0), V(0, 0, 1))
			add(f, V(0.4, 3.8, 15), flat, (s > 0) == (slot % 2 == 0) and "C8323A" or "F1E7D0", M.SmoothPlastic, { class = "WedgePart" })
		end
	end
	-- фонари по сторонам дорожек, между ними гирлянды с флажками
	local bright = folder("Lamps", f)
	local flags = folder("Detail", f)
	local FLAG = { "D8323C", "FFCF33", "2E8BFF", "3FBF6B" }
	local posts = {}
	for slot = 1, Layout.SLOTS do
		local a = math.deg(math.atan2(select(2, Layout.origin(slot)).Z, select(2, Layout.origin(slot)).X))
		for _, s in { -1, 1 } do
			table.insert(posts, a + s * 8.5)
		end
	end
	for i, a in posts do
		local at = Layout.face(a, 54, false)
		disc(bright, at * CF(0, 1.4, 0), 1.1, 1.4, DARK, M.Slate, SOLID)
		add(bright, V(0.7, 11, 0.7), at * CF(0, 6, 0), "3A3F4D", M.Metal, SOLID)
		add(bright, V(0.4, 0.4, 3), at * CF(0, 11.2, -1), "3A3F4D", M.Metal)
		local glass = add(bright, V(1.5, 1.9, 1.5), at * CF(0, 9.9, -2.2), "FFE1A0", M.Neon)
		add(bright, V(2.1, 0.4, 2.1), at * CF(0, 11, -2.2), "3A3F4D", M.Metal)
		if i % 2 == 0 then
			lamp(glass, 26, 1.1)
		end
		local p, q = at.Position + V(0, 11.4, 0), Layout.at(posts[i % #posts + 1], 54, 11.4)
		local n = i % 2 == 1 and 5 or 6
		local last = p
		for k = 1, n do
			local t = k / n
			local b = p:Lerp(q, t) - V(0, 2.2 * math.sin(math.pi * t), 0)
			rod(flags, last, b, 0.14, "E9DFC8", M.Fabric)
			local mid = (last + b) / 2
			add(flags, V(1.1, 1.1, 0.12), CFrame.lookAt(mid, mid + (b - last)) * A(0, math.pi / 2, 0) * CF(0, -0.55, 0) * A(0, 0, rad(45)), FLAG[(i + k) % 4 + 1], M.Fabric)
			last = b
		end
	end
end

-- памятник: золотой якорь в щупальцах каменного кракена
local function buildAnchor(f)
	for i = 0, 2 do
		disc(f, CENTER * CF(0, 1.2 + i * 0.9, 0), 11 - i * 1.7, 1.4, i % 2 == 0 and "B7AB97" or "9A8E7C", M.Slate, SOLID)
	end
	local rng = Random.new(5)
	for i = 0, 5 do
		add(f, V(4, 3.4, 3.6), CENTER * A(0, i / 6 * TAU, 0) * CF(3.6, 3.4, 0) * A(rng:NextNumber(-0.4, 0.4), i, rng:NextNumber(-0.4, 0.4)), i % 2 == 0 and "5E6B6E" or "4C585C", M.Slate, SOLID)
	end
	local a = CENTER * CF(0, 3, 0) * A(0, 0.4, rad(7))
	local GOLD, DEEP = "FFC933", "D99A1E"
	add(f, V(2.1, 19, 2.1), a * CF(0, 11, 0), GOLD, M.Metal, SOLID)
	add(f, V(11, 1.6, 1.6), a * CF(0, 17.4, 0), DEEP, M.Metal, SOLID)
	for _, s in { -1, 1 } do
		add(f, V(2.4, 2.4, 2.4), a * CF(s * 5.8, 17.4, 0), GOLD, M.Metal, { shape = Enum.PartType.Ball })
		-- лапа острым концом вверх
		add(f, V(1.7, 5, 3.6), a * CF(s * 9.2, 9.4, 0) * A(0, -s * math.pi / 2, 0), GOLD, M.Metal, { class = "WedgePart", solid = true })
	end
	ring(f, a * CF(0, 22.6, 0), 2.1, 10, 0.9, 0.9, GOLD, M.Metal)
	for i = -4, 4 do
		local q = i / 4 * rad(66)
		add(f, V(3.1, 2, 2), a * CF(0, 11.5, 0) * A(0, 0, q) * CF(0, -9.8, 0), i % 2 == 0 and GOLD or DEEP, M.Metal, SHADOW)
	end
	-- щупальца выходят из камней, обвивают якорь и загибаются наружу
	for i = 0, 3 do
		local a0 = i * TAU / 4 + 0.5
		local tall = 13 + i % 2 * 5
		Props.tentacle(f, function(t)
			local r = 7.4 - 5 * math.sin(math.min(1, t * 1.35) * math.pi / 2) + math.max(0, t - 0.68) * 15
			local q = a0 + t * 2.7
			return CENTER * V(math.cos(q) * r, 2 + tall * math.sin(t * math.pi * 0.62), math.sin(q) * r)
		end, 11, 1.35, 0.3, i % 2 == 0 and "7B4FA8" or "6A4396")
	end
end

-------------------------------------------------------------------------------
-- Корабль у северного края. На палубу можно зайти по трапу
local SHIP = CF(-1.5, TOP, -98)
local function buildShip(f)
	Props.ship(f, SHIP, 1, false, { -1.6, 4.6 })
	local side = SHIP.Position.Z + 6.5
	local a, b = V(0, TOP + 0.1, -79), V(0, TOP + 4.05, side - 0.6)
	local cf = CFrame.lookAt((a + b) / 2, b)
	add(f, V(5, 0.4, (b - a).Magnitude + 0.6), cf, "B98A55", M.WoodPlanks, SOLID)
	for i = -3, 3 do
		add(f, V(5, 0.15, 0.3), cf * CF(0, 0.25, i * 1.7), "7E552F", M.Wood)
	end
	for _, s in { -1, 1 } do
		add(f, V(0.5, 4, 0.5), CF(a) * CF(s * 3, 1.6, 0), "5A3A1E", M.Wood, SOLID)
		rod(f, a + V(s * 3, 3.2, 0), b + V(s * 3, 2.2, 0), 0.2, "D9C29A", M.Fabric)
	end
end

-- Маяк на скале
local function buildLighthouse(f)
	local base = Layout.face(0, 69, false)
	local rng = Random.new(12)
	for i = 0, 7 do
		local s = rng:NextNumber(5, 7.5)
		add(f, V(s, s * 0.9, s), base * A(0, i / 8 * TAU, 0) * CF(8.2, 0.6, 0) * A(rng:NextNumber(-0.4, 0.4), i, rng:NextNumber(-0.4, 0.4)), i % 2 == 0 and "7E776B" or "938B7C", M.Slate, SOLID)
	end
	disc(f, base * CF(0, 4, 0), 8.6, 6, "8A8276", M.Slate, SOLID)
	local y = 4
	for i = 0, 6 do
		disc(f, base * CF(0, y + 6, 0), 5.9 - i * 0.34, 6, i % 2 == 0 and "F3EEE4" or "D43A3F", M.SmoothPlastic, SOLID)
		y += 6
	end
	-- дверь, окна
	add(f, V(3, 5.4, 0.6), base * CF(0, 6.7, -5.8), "5A3A1E", M.WoodPlanks)
	add(f, V(3.8, 0.7, 0.8), base * CF(0, 9.6, -5.8), DARK, M.Slate)
	for i = 0, 2 do
		add(f, V(4.4 + i * 0.8, 1.4, 2), base * CF(0, 3.4 - i * 1.3, -8.6 - i * 1.5), "A59C8C", M.Slate, SOLID)
	end
	for i = 1, 3 do
		add(f, V(1.5, 2.2, 0.5), base * CF(0, 9 + i * 9, -5.5 + i * 0.5), "FFD98A", M.Neon)
	end
	-- галерея, фонарь и крыша
	disc(f, base * CF(0, y + 1, 0), 6.4, 1, DARK, M.Slate, SOLID)
	for i = 0, 11 do
		add(f, V(0.3, 2.4, 0.3), base * A(0, i / 12 * TAU, 0) * CF(6, y + 2.2, 0), "2F3440", M.Metal)
	end
	ring(f, base * CF(0, y + 3.4, 0) * A(math.pi / 2, 0, 0), 6, 12, 0.3, 0.3, "2F3440", M.Metal)
	disc(f, base * CF(0, y + 6.6, 0), 3, 5.6, "FFF1B8", M.Neon).Name = "Beacon"
	for i = 0, 5 do
		add(f, V(0.4, 5.8, 0.4), base * A(0, i / 6 * TAU, 0) * CF(3.3, y + 3.8, 0), "2F3440", M.Metal)
	end
	for i = 0, 3 do
		disc(f, base * CF(0, y + 7.7 + i * 1.1, 0), 4.6 - i * 1.25, 1.2, i % 2 == 0 and "D43A3F" or "B82F36", M.SmoothPlastic, SHADOW)
	end
	add(f, V(0.3, 3, 0.3), base * CF(0, y + 12, 0), "FFCF33", M.Metal)
end

-- Причал с краном и лодками
local PIER = 100 -- докуда тянется причал
local function buildDock(f)
	local base = Layout.face(180, 0, true)
	add(f, V(13, 0.7, PIER - 70), base * CF(0, 0.05, -(PIER + 70) / 2), "A97448", M.WoodPlanks, SOLID)
	for i = 0, 9 do
		add(f, V(13.2, 0.12, 0.25), base * CF(0, 0.45, -71 - i * 3), "7E552F", M.Wood)
	end
	for i = 0, 3 do
		for _, s in { -1, 1 } do
			disc(f, base * CF(s * 6.4, 2.6, -73 - i * 8.6), 0.65, 9, "5A3A1E", M.Wood, SOLID)
			disc(f, base * CF(s * 6.4, 2.9, -73 - i * 8.6), 0.85, 0.4, "D9C29A", M.Fabric)
		end
	end
	-- кран
	local c = base * CF(-9, 0, -66)
	disc(f, c * CF(0, 1.6, 0), 3.4, 2.6, "7E776B", M.Slate, SOLID)
	add(f, V(1.8, 19, 1.8), c * CF(0, 10, 0), "7A5230", M.Wood, SOLID)
	rod(f, c * V(0, 5, 0), c * V(3, 23, -14), 1.3, "8B6239", M.Wood, SHADOW)
	rod(f, c * V(0, 19, 0), c * V(3, 23, -14), 0.25, "D9C29A", M.Fabric)
	rod(f, c * V(3, 23, -14), c * V(3, 9.4, -14), 0.22, "D9C29A", M.Fabric)
	Props.crate(f, c * CF(3, 6.4, -14) * A(0, 0.5, 0), 1.15)
	disc(f, c * CF(1.6, 4.6, 0) * A(0, 0, math.pi / 2), 1.6, 1.4, "5A3A1E", M.Wood)
	-- товар
	for i, p in { { 8.4, -64, 1.1 }, { 11.4, -63, 1 }, { 9.2, -60.6, 0.9 } } do
		Props.crate(f, base * CF(p[1], 0, p[2]) * A(0, i * 0.5, 0), p[3])
	end
	Props.crate(f, base * CF(9.6, 2.8, -63) * A(0, 0.9, 0), 0.9)
	for i, p in { { -4.6, -90 }, { -4.8, -87 }, { 4.8, -78 } } do
		Props.barrel(f, base * CF(p[1], 0.4, p[2]), 0.85 + i % 2 * 0.1)
	end
	Props.chest(f, base * CF(4.2, 0.4, -95) * A(0, 0.6, 0), 1, true)
	for i = 0, 2 do -- мешки
		add(f, V(2.2, 1.3, 1.6), base * CF(4.6, 1 + i % 2 * 0.2, -84 - i * 1.7) * A(0, i * 0.6, 0.1), i % 2 == 0 and "D8C49A" or "C9B07F", M.Fabric, SOLID)
	end
	Props.torch(f, base * CF(-5.4, 0.4, -98.6), 1)
	Props.torch(f, base * CF(5.4, 0.4, -98.6), 1)
end

-- Портал к мировому боссу на южном краю. Таймер на табличке обновляет WorldBoss.
local function buildPortal(f)
	local face = Layout.face(90, 66, false)
	local TEAL, DEEP = "1FC7B6", "0B3D4A"
	for i = 0, 2 do
		disc(f, face * CF(0, 0.8 + i * 0.8, 0), 15 - i * 2, 1.2, i % 2 == 0 and "6E747C" or DARK, M.Slate, SOLID)
	end
	local mid = face * CF(0, 15.6, 0)
	-- каменная арка из грубых глыб
	for i = 0, 15 do
		local a = i / 16 * TAU
		local s = 4.2 + i % 3 * 0.5
		add(f, V(s, 5.4, 4.4 + i % 2), mid * A(0, 0, a) * CF(13.2, 0, 0) * A(i % 2 * 0.12, 0.1, 0), i % 2 == 0 and DARK or "72777F", M.Slate, SOLID)
	end
	ring(folder("Spin", f), mid * CF(0, 0, -0.6), 10.6, 24, 1.3, 2, { TEAL, "FFCF33" }, M.Neon)
	-- рога-кораллы и щупальца по бокам
	for _, s in { -1, 1 } do
		for i = 0, 2 do
			local a = mid * A(0, 0, s * rad(-22 - i * 26)) * CF(0, 15, 0) * A(-0.25, 0, 0)
			add(f, V(1.8 - i * 0.3, 6 - i, 1.8 - i * 0.3), a * CF(0, 2 - i * 0.4, 0), "C94F6D", M.Limestone, SHADOW)
			add(f, V(1, 2.6, 1), a * CF(0, 5.6 - i * 0.9, 0), "FF7D9C", M.Neon)
		end
		for i = 0, 1 do
			Props.tentacle(f, function(t)
				return face * V(s * (15 + i * 3 + math.sin(t * 5 + i) * 2.4), -1 + (15 - i * 5) * math.sin(t * 2), (i == 0 and -3 or 5) - t * 5)
			end, 9, 1.8 - i * 0.4, 0.35, i == 0 and "2F8F8A" or "277A78")
		end
		Props.torch(f, face * CF(s * 9, 2.4, -8), 1.2)
	end
	local core = add(f, V(20, 20, 0.6), mid, DEEP, M.Neon, { t = 0.35, name = "Portal" })
	lamp(core, 44, 2)
	core.PointLight.Color = Color3.fromHex(TEAL)
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Enter"
	prompt.ObjectText = "World Boss"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 22
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Send", "wb")
	prompt.Parent = core
	local bb = Instance.new("BillboardGui")
	bb.Name = "Tag"
	bb.Size = UDim2.fromOffset(300, 90)
	bb.StudsOffset = V(0, 21, 0)
	bb.MaxDistance = 400
	bb.LightInfluence = 0
	for _, info in { { "Title", "WORLD BOSS", Color3.fromHex("FF5A5A"), 0, 0.6 }, { "Timer", "Next in 15:00", Color3.new(1, 1, 1), 0.6, 0.4 } } do
		local t = Instance.new("TextLabel")
		t.Name = info[1]
		t.BackgroundTransparency = 1
		t.Position = UDim2.fromScale(0, info[4])
		t.Size = UDim2.fromScale(1, info[5])
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = info[3]
		t.TextStrokeTransparency = 0
		t.Text = info[2]
		t.Parent = bb
	end
	bb.Parent = core
end

-- Тихие уголки между мостиками: скалы и скамейка с видом на море. Пальмы туда ставит клиент под мир игрока
local function buildCorners(f)
	for i, deg in { 45, 135, 225, 315 } do
		local base = Layout.face(deg, 66, true)
		local rng = Random.new(40 + i)
		Props.rocks(f, base * CF(-9, 0, -6), 1.1, rng, "938B7C")
		Props.rocks(f, base * CF(9, 0, -7), 0.8, rng, "8A8276")
		add(f, V(7, 0.5, 2), base * CF(0, 1.9, -3), "A97448", M.WoodPlanks, SOLID)
		add(f, V(7, 1.6, 0.4), base * CF(0, 3.2, -1.9) * A(rad(-10), 0, 0), "A97448", M.WoodPlanks)
		for _, s in { -1, 1 } do
			add(f, V(0.6, 1.8, 1.8), base * CF(s * 2.8, 0.9, -3), "5A3A1E", M.Wood, SOLID)
		end
		Props.torch(f, base * CF(5.4, 0, -2.4), 1)
		if i % 2 == 0 then
			Props.barrel(f, base * CF(-5.6, 0, -2.4), 0.9)
		else
			Props.crate(f, base * CF(-5.8, 0, -2.6) * A(0, 0.4, 0), 0.8)
		end
	end
end

-------------------------------------------------------------------------------
-- Мостик: доски дугой, столбики и провисшие верёвки
local function buildBridge(f, fine, slot)
	local _, d = Layout.origin(slot)
	local way = CFrame.lookAt(CENTER.Position, CENTER.Position + d)
	local r0, r1, n = Layout.BRIDGE0, Layout.BRIDGE1, 15
	local function y(t)
		return 0.42 * (1 - t) + 1.7 * math.sin(math.pi * t)
	end
	local function point(t, x, up)
		return way * V(x, y(t) + (up or 0), -(r0 + (r1 - r0) * t))
	end
	for i = 0, n - 1 do
		local a, b = point(i / n, 0, -0.4), point((i + 1) / n, 0, -0.4)
		add(f, V(8.4 - i % 2 * 0.4, 0.8, (b - a).Magnitude + 0.12), CFrame.lookAt((a + b) / 2, b), i % 2 == 0 and "A97B48" or "93683B", M.WoodPlanks, SOLID)
	end
	for _, s in { -1, 1 } do
		for i = 0, 4 do
			local t = 0.02 + i * 0.24
			local p = point(t, s * 4.3)
			add(f, V(0.8, 6.4, 0.8), CFrame.lookAt(p, p + d) * CF(0, 0.4, 0), "5A3A1E", M.Wood, SHADOW)
			add(fine, V(1.05, 0.4, 1.05), CFrame.lookAt(p, p + d) * CF(0, 3.7, 0), i % 2 == 0 and "FFCF33" or "8B5E3C", i % 2 == 0 and M.Metal or M.Wood)
			if i < 4 then
				local q = point(t + 0.12, s * 4.3, 2.1)
				rod(fine, p + V(0, 3.1, 0), q, 0.28, "D9C29A", M.Fabric)
				rod(fine, q, point(t + 0.24, s * 4.3, 3.1), 0.28, "D9C29A", M.Fabric)
			end
		end
	end
end

-------------------------------------------------------------------------------
-- NPC вокруг памятника, общие для всех. Сервер ставит невидимую опору с ProximityPrompt и табличкой,
-- модель рисует клиент через Rig. Вокруг каждого своя будка (Booths).
local npcParts = {}
local function buildNpcs(parent)
	local f = folder("Npcs", parent)
	local booths = folder("Booths", parent)
	for _, n in Npcs.List do
		local feet = Npcs.feet(n) * CF(0, 0.4, 0) -- на мостовой
		local p = add(nil, V(2.6, 5.4, 2.6), feet * CF(0, 2.7, 0), "FFFFFF", nil, { solid = true, t = 1, name = n.id })
		p.CastShadow = false
		p:SetAttribute("Npc", n.id)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Talk"
		prompt.ObjectText = n.name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
		local bb = Instance.new("BillboardGui")
		bb.Name = "Tag"
		bb.Size = UDim2.fromOffset(240, 64)
		bb.StudsOffset = V(0, 11.4, 0) -- над крышей будки
		bb.MaxDistance = 320
		bb.LightInfluence = 0
		for i, text in { n.name, n.sub } do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Position = UDim2.fromScale(0, i == 1 and 0 or 0.6)
			t.Size = UDim2.fromScale(1, i == 1 and 0.6 or 0.4)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = i == 1 and n.color or Color3.new(1, 1, 1)
			t.TextStrokeTransparency = 0
			t.Text = text
			t.Parent = bb
		end
		bb.Parent = p
		p.Parent = f
		npcParts[n.id] = p
		Booths.build(booths, n, feet)
	end
end

-- стоит ли игрок рядом с NPC
function Map.nearNpc(id, pos, range)
	local p = npcParts[id]
	return p ~= nil and (p.Position - pos).Magnitude <= range
end

-------------------------------------------------------------------------------
local vacant = {} -- [slot] = украшения свободного острова
function Map.build()
	local f = folder("Street", workspace)
	buildSquare(folder("Square", f))
	buildAnchor(folder("Anchor", f))
	buildShip(folder("Ship", f))
	buildLighthouse(folder("Lighthouse", f))
	buildDock(folder("Dock", f))
	buildPortal(folder("Gate", f))
	buildCorners(folder("Corners", f))
	buildNpcs(f)
	local bridges, signs, walls = folder("Bridges", f), folder("Signs", f), folder("Barriers", f)
	local ropes = folder("Detail", bridges) -- Detail: мелочи, на телефоне клиент их убирает
	for slot = 1, Layout.SLOTS do
		local _, d = Layout.origin(slot)
		buildBridge(bridges, ropes, slot)
		Islands.floor(walls, slot)
		local at = CENTER.Position + d * (Layout.BRIDGE0 - 4)
		Signs.build(signs, slot, CFrame.lookAt(at, at - d))
		Map.free(slot)
	end
	-- в стене порта проход на трап (залив 7) и выступ под причал (залив 5)
	for _, line in Layout.walls({ [7] = { 3.2 }, [5] = { 6.9, PIER + 0.5 } }) do
		wall(walls, line)
	end
	-- борта корабля: с палубы не упасть
	local z = SHIP.Position.Z
	for _, line in {
		{ V(3.2, 0, z + 6.4), V(15.5, 0, z + 6.4), V(26.6, 0, z), V(15.5, 0, z - 6.4), V(-23.5, 0, z - 6.4), V(-23.5, 0, z + 6.4), V(-3.2, 0, z + 6.4) },
		{ V(-3.2, 0, z + 6.4), V(-3.2, 0, -82) },
		{ V(3.2, 0, z + 6.4), V(3.2, 0, -82) },
	} do
		wall(walls, line)
	end
end

-- остров освободился: снова песок с крестом
function Map.free(slot)
	if not vacant[slot] then
		vacant[slot] = Islands.vacant(workspace.Street, slot)
	end
end
-- остров занял игрок: его остров построит Mine
function Map.take(slot)
	if vacant[slot] then
		vacant[slot]:Destroy()
		vacant[slot] = nil
	end
end

return Map
