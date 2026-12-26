-- ЧЕРТЁЖ КАРТЫ: порт в центре, 8 островов кольцом вокруг него. Все острова на одном расстоянии от площади.
-- Отсюда берут размеры и сервер (Map, Islands, Mine), и клиент (Scenery). Числа карты больше нигде не пишем.
-- Шахты стоят ровно по осям мира: иначе сломается сетка блоков (Mine:cellAt).
local Config = require(script.Parent.Config)

local L = {}
local V = Vector3.new
local TAU = math.pi * 2

L.TOP = Config.SurfaceY
L.HALF = Config.Cell * Config.Grid / 2 -- половина шахты
L.HOLE = L.HALF + 4 -- шахта вместе со стенами: сюда не заходят вода и дно
L.LAND = 48 -- половина ровной земли острова, дальше берег
L.BOX = 64 -- от центра острова до невидимой стены
L.CUT = 75.5 -- то же по диагонали: углы у стены срезаны
L.PAD = 55 -- от центра острова до площадки, куда приходит мостик
L.SPREAD = 56 -- насколько дальше от порта стоит горизонт, чем при первых, маленьких островах
L.HUB = 84 -- от центра порта до невидимой стены
L.PAVE = 57 -- радиус мощёной площади
L.WATER = -1.2 -- верх воды от земли
L.WADE = -2.4 -- дно у берега: тут ходят по колено
L.GAP = 4.7 -- половина прохода по мостику
L.BRIDGE0, L.BRIDGE1 = 80, 149 -- начало и конец мостика от центра порта

-- центр острова: между соседями по стенам остаётся около 20 и 10. Больше остров: сдвинь их ещё дальше
local NEAR, FAR = 74, 188
local SPOTS = { { FAR, NEAR }, { NEAR, FAR }, { -NEAR, FAR }, { -FAR, NEAR }, { -FAR, -NEAR }, { -NEAR, -FAR }, { NEAR, -FAR }, { FAR, -NEAR } }
L.SLOTS = #SPOTS

-- центр острова и направление от порта к нему
function L.origin(slot)
	local s = SPOTS[slot]
	local flat = V(s[1], 0, s[2])
	return flat + V(0, L.TOP, 0), flat.Unit
end

-- точка порта: угол в градусах (0 = +X, 90 = +Z), расстояние от центра, высота над землёй
function L.at(deg, r, y)
	local a = math.rad(deg)
	return V(math.cos(a) * r, L.TOP + (y or 0), math.sin(a) * r)
end
-- то же, но повёрнуто: -Z смотрит от центра (out) или в центр
function L.face(deg, r, out, y)
	local p = L.at(deg, r, y)
	local d = V(math.cos(math.rad(deg)), 0, math.sin(math.rad(deg)))
	return CFrame.lookAt(p, p + (out and d or -d))
end

-- БЕРЕГ. Круги песка по краю земли: { x, z, r } от центра острова. Ни один не заходит в шахту.
-- nx, nz: куда смотрит берег. Мокрый песок, пену и отмель сдвигают туда же, иначе они вылезут в шахту
function L.coast(slot)
	local rng = Random.new(slot * 71)
	local list = {}
	local function add(x, z, r, nx, nz)
		table.insert(list, { x = x, z = z, r = r, nx = nx, nz = nz })
	end
	for _, s in { -1, 1 } do
		for _, along in { true, false } do
			-- у каждой стороны свой изгиб: где-то мыс, где-то заливчик
			local bend, turn = rng:NextNumber(0.8, 1.5), rng:NextNumber(0, TAU)
			for i = 0, 6 do
				local r = 9.4 + math.sin(i * bend + turn) * 2 + rng:NextNumber(-0.4, 0.4)
				local out, side = s * (L.LAND + 1.4), -39 + i * 13 + rng:NextNumber(-1.2, 1.2)
				add(along and side or out, along and out or side, r, along and 0 or s, along and s or 0)
			end
		end
		for _, q in { -1, 1 } do
			add(s * 47, q * 47, rng:NextNumber(7.4, 8.4), s * 0.7071, q * 0.7071)
		end
	end
	-- площадка, куда приходит мостик
	local _, d = L.origin(slot)
	add(-d.X * L.PAD, -d.Z * L.PAD, 8.2, -d.X, -d.Z)
	return list
end

-- места под украшения. Шахту не задевают, у мостика чисто.
-- big = 1..4: углы, там хватает места на крупное, и смотрит оно на шахту. mid: середина земли между шахтой и берегом, смотрит на шахту.
-- pier: берег напротив порта, там причал с лодкой, смотрит в море. Остальные стоят у воды и смотрят в море
function L.spots(slot)
	local o, d = L.origin(slot)
	local spots, corner = {}, 0
	-- p стоит в стороне от дорожки с мостика
	local function free(p, r)
		local along = -p:Dot(d)
		return along < 0 or (p + d * along).Magnitude > r
	end
	for _, s in { -1, 1 } do
		for _, q in { -1, 1 } do
			corner += 1
			local p = V(s * 43, 0, q * 43)
			table.insert(spots, { cf = CFrame.lookAt(o + p, o), big = corner })
		end
	end
	local sea = math.abs(d.X) > math.abs(d.Z) and V(math.sign(d.X), 0, 0) or V(0, 0, math.sign(d.Z))
	table.insert(spots, { cf = CFrame.lookAt(o + sea * 54, o + sea * 90), pier = true })
	for _, n in { V(1, 0, 0), V(0, 0, 1), V(-1, 0, 0), V(0, 0, -1) } do
		local side = V(-n.Z, 0, n.X)
		for _, a in { -14, 14 } do
			local p = n * 41 + side * a
			if free(p, 14) then
				table.insert(spots, { cf = CFrame.lookAt(o + p, o + p - n * 9), mid = true })
			end
		end
	end
	for i, c in L.coast(slot) do
		local p = V(c.x, 0, c.z)
		local n = V(c.nx, 0, c.nz)
		local a = math.abs(p:Dot(V(-c.nz, 0, c.nx)))
		if (c.nx == 0 or c.nz == 0) and a < 31 and free(p, 15) and (n ~= sea or a > 9) then
			table.insert(spots, { cf = CFrame.lookAt(o + p, o + p * 2) })
		end
	end
	return spots
end

-- берег порта
function L.hubCoast()
	local rng = Random.new(909)
	local list = {}
	for i = 0, 35 do
		local a = i / 36 * TAU
		local r = 10 + math.sin(a * 5 + 1) * 1.3 + math.sin(a * 11) * 0.9 + rng:NextNumber(-0.5, 0.5)
		table.insert(list, { x = math.cos(a) * 70, z = math.sin(a) * 70, r = r, nx = math.cos(a), nz = math.sin(a) })
	end
	return list
end

-- НЕВИДИМЫЕ СТЕНЫ: ломаные линии по краю суши. Каждая линия это список точек.
-- pockets: { [залив] = { ширина пополам, как далеко } }: выступ за линию порта, например на причал.
-- Без второго числа остаётся проход
function L.walls(pockets)
	local lines = {}
	local rails = {} -- [slot] = где мостик проходит сквозь стены порта и острова
	for slot = 1, L.SLOTS do
		local o, d = L.origin(slot)
		local side = V(-d.Z, 0, d.X)
		local along = math.sqrt(L.HUB ^ 2 - L.GAP ^ 2)
		-- сторона острова, которая смотрит на порт
		local byX = math.abs(d.X) > math.abs(d.Z)
		local r = { a = {}, b = {} }
		for _, s in { -1, 1 } do
			local from = side * (s * L.GAP)
			local wall = byX and o.X - math.sign(d.X) * L.BOX or o.Z - math.sign(d.Z) * L.BOX
			local t = byX and (wall - from.X) / d.X or (wall - from.Z) / d.Z
			table.insert(r.a, from + d * along)
			table.insert(r.b, from + d * t)
			table.insert(lines, { from + d * along, from + d * t })
		end
		rails[slot] = r

		-- восьмиугольник вокруг острова с проходом на мостик
		local B, C = L.BOX, L.CUT * math.sqrt(2) - L.BOX
		local flat = V(o.X, 0, o.Z)
		local ring = {}
		for _, p in { { B, -C }, { B, C }, { C, B }, { -C, B }, { -B, C }, { -B, -C }, { -C, -B }, { C, -B } } do
			table.insert(ring, flat + V(p[1], 0, p[2]))
		end
		local first -- ребро с проходом: его нормаль смотрит на порт
		for i = 1, 8, 2 do
			local n = ((ring[i] + ring[i + 1]) / 2 - flat).Unit
			if n:Dot(d) < -0.8 then
				first = i
			end
		end
		local p, q = r.b[1], r.b[2]
		if (p - ring[first]).Magnitude > (q - ring[first]).Magnitude then
			p, q = q, p
		end
		local line = { q }
		for k = 1, 8 do
			table.insert(line, ring[(first + k - 1) % 8 + 1])
		end
		table.insert(line, p)
		table.insert(lines, line)
	end

	-- порт: 8 заливов между мостиками. Залив k лежит между островами k-1 и k, залив 1 смотрит на +X
	for bay = 1, L.SLOTS do
		local before = rails[(bay - 2) % L.SLOTS + 1]
		local p, q = before.a[2], rails[bay].a[1]
		local a0, a1 = math.atan2(p.Z, p.X), math.atan2(q.Z, q.X)
		if a1 < a0 then
			a1 += TAU
		end
		local line = { p }
		local pocket = pockets and pockets[bay]
		local mid = (bay - 1) * TAU / 8
		if pocket then
			local d, s = V(math.cos(mid), 0, math.sin(mid)), V(-math.sin(mid), 0, math.cos(mid))
			local r = math.sqrt(L.HUB ^ 2 - pocket[1] ^ 2)
			table.insert(line, d * r - s * pocket[1])
			if pocket[2] then
				table.insert(line, d * pocket[2] - s * pocket[1])
				table.insert(line, d * pocket[2] + s * pocket[1])
			else
				table.insert(lines, line)
				line = {}
			end
			table.insert(line, d * r + s * pocket[1])
		else
			for k = 1, 3 do
				local a = a0 + (a1 - a0) * k / 4
				table.insert(line, V(math.cos(a) * L.HUB, 0, math.sin(a) * L.HUB))
			end
		end
		table.insert(line, q)
		table.insert(lines, line)
	end
	return lines
end

-- плоскость с восемью дырами под шахты, разбитая на прямоугольники { x0, x1, z0, z1 }. size: половина всей плоскости
function L.sheet(size)
	local cuts = { -size, size }
	for _, s in SPOTS do
		for _, e in { -L.HOLE, L.HOLE } do
			if not table.find(cuts, s[2] + e) then
				table.insert(cuts, s[2] + e)
			end
		end
	end
	table.sort(cuts)
	local list = {}
	for i = 1, #cuts - 1 do
		local z0, z1 = cuts[i], cuts[i + 1]
		local mid, holes = (z0 + z1) / 2, {}
		for _, s in SPOTS do
			if math.abs(s[2] - mid) < L.HOLE then
				table.insert(holes, s[1])
			end
		end
		table.sort(holes)
		local x = -size
		for _, h in holes do
			if h - L.HOLE > x then
				table.insert(list, { x, h - L.HOLE, z0, z1 })
			end
			x = math.max(x, h + L.HOLE)
		end
		table.insert(list, { x, size, z0, z1 })
	end
	return list
end

-- точка над картой (с запасом): дальше сервер возвращает игрока домой
function L.inMap(p)
	return p.X * p.X + p.Z * p.Z < 310 ^ 2 and p.Y < L.TOP + 150
end

return L
