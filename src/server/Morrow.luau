-- СКИЛЛЫ MORROW, THE CRIMSON KING (мировой босс, капитан с саблей). Числа в Balance.MorrowSkills, бой ведёт WorldBoss, рисует client/Crimson.
-- cast(wb, s, target, tele): ставит удары через wb:strike и возвращает, сколько секунд скилл занимает босса.
-- Каждый скилл просит от игрока своё движение: уйти вбок, пройти в щель, шагнуть внутрь кольца, добежать до луча света, добить свиту.
local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Balance)
local Morrow = {}

local V = Vector3.new
local function flat(v)
	return V(v.X, 0, v.Z)
end
local function turn(d, a)
	local c, s = math.cos(a), math.sin(a)
	return V(d.X * c - d.Z * s, 0, d.X * s + d.Z * c)
end

function Morrow.cast(wb, s, target, tele)
	local m, P = wb.boss, wb.R -- P: радиус всей площади
	local from = V(m.pos.X, wb.center.Y, m.pos.Z)
	local to = target and target.pos or wb.center
	local C, R = wb:field(to), Balance.WB.Field -- круг боя: на него ложатся большие удары
	local dir = flat(to - from)
	dir = dir.Magnitude > 0.1 and dir.Unit or V(0, 0, 1)
	local id, name, phase = s.id, s.name, wb.phase
	local kind = "king_" .. id
	local group = {} -- один скилл бьёт игрока один раз
	-- act: клиент начинает позу. Остальные удары того же скилла приходят без неё
	local function hit(shapes, t, o, frac, push)
		o = o or {}
		wb:strike(shapes, t, frac or s.frac, o.act and name or "", kind, push, o.many and {} or group, o)
	end
	local function line(d, len)
		return { a = from, b = from + d * len, r = s.r }
	end

	if id == "cleave" then
		-- 1, 2 или 3 трещины веером: в середине веера из двух можно стоять
		local n, shapes = s.fan[phase], {}
		for i = 1, n do
			table.insert(shapes, line(turn(dir, (i - (n + 1) / 2) * (n == 2 and 0.5 or 0.46)), s.len))
		end
		hit(shapes, tele, { act = true })
	elseif id == "crescent" then
		-- туда по одной линии, обратно по другой: обе видно сразу, вторая горит дольше
		local side = wb.rng:NextNumber() < 0.5 and 1 or -1
		local far = from + dir * s.len
		local near = from + turn(dir, side * s.turn) * 6
		hit({ line(dir, s.len) }, tele, { act = true, back = s.back, side = side })
		hit({ { a = far, b = from + turn(dir, side * s.turn) * s.len * 0.75, r = s.r }, { a = from + turn(dir, side * s.turn) * s.len * 0.75, b = near, r = s.r } }, tele + s.back, { back = true, many = true })
		return tele + s.back + 0.2
	elseif id == "thunder" then
		-- чёрные молнии бьют туда, где игроки сейчас, потом рядом
		local list = wb:targets()
		for k = 1, s.n do
			wb:later((k - 1) * s.step, function()
				local t = list[(k - 1) % math.max(1, #list) + 1]
				local p = t and wb.hooks.pos(t.key)
				local spot = wb:randomSpot(p and V(p.X, C.Y, p.Z) or to, k <= #list and 1 or 13)
				hit({ { a = spot, r = s.r } }, tele, { act = k == 1, i = k })
			end)
		end
		return tele + s.n * s.step
	elseif id == "rows" then
		-- полосы поперёк площади. Со второй фазы следом бьют и промежутки: переступи на то место, куда уже ударило
		local a = wb.rng:NextNumber() * math.pi
		local d = V(math.cos(a), 0, math.sin(a))
		local e = V(-d.Z, 0, d.X)
		local function rows(shift)
			local list = {}
			for i = 1, s.n do
				local off = (i - (s.n + 1) / 2) * s.gap + shift
				local half = math.sqrt(math.max(0, R * R - off * off))
				if half > 8 then
					table.insert(list, { a = C + e * off - d * half, b = C + e * off + d * half, r = s.r })
				end
			end
			return list
		end
		hit(rows(0), tele, { act = true })
		if phase > 1 then
			wb:later(tele * 0.55, function()
				hit(rows(s.gap / 2), tele * 0.45 + s.again, { again = true, many = true })
			end)
			return tele + s.again + 0.1
		end
	elseif id == "aura" then
		-- воля короля идёт волнами: круг, кольцо, ещё кольцо, в третьей фазе потом обратно. Пропустил волну и шагнул туда, где она прошла
		local waves, step = Balance.willWaves(phase)
		for i, w in waves do
			local back = i > #s.rings -- обратные волны тянут к королю
			hit({ { a = from, r = w[2], inner = w[1] } }, tele + (i - 1) * step, { act = i == 1, i = i, back = back, phase = phase, many = true }, nil, function(p)
				local d = flat(p - from)
				return (d.Magnitude > 0.1 and d.Unit or dir) * (back and -26 or 30) + V(0, 28, 0)
			end)
		end
		return tele + (#waves - 1) * step + 0.2
	elseif id == "broadside" then
		-- его галеон встал в море за балюстрадой и даёт залп: ряды ядер идут по площади, в каждом ряду одна дыра, соседние дыры рядом.
		-- Море у крепости только на севере (-Z), с других сторон стены: оттуда корабль и бьёт, чуть наискосок
		local a = (wb.rng:NextNumber() - 0.5) * 0.4
		local go = V(math.sin(a), 0, math.cos(a))
		local side = V(-go.Z, 0, go.X)
		local gap = wb.rng:NextInteger(2, s.cols - 1)
		local wide, deep = R * 2 / s.cols, R * 2 / s.rows
		for i = 1, s.rows do
			local hole = gap
			local shapes = {}
			for j = 1, s.cols do
				local p = C + go * ((i - 0.5) * deep - R) + side * ((j - 0.5) * wide - R)
				if j ~= hole and flat(p - C).Magnitude < R + 3 then
					table.insert(shapes, { a = p, r = s.r })
				end
			end
			if #shapes > 0 then
				hit(shapes, tele + (i - 1) * s.step, { act = i == 1, go = go, i = i, at = C })
			end
			gap = math.clamp(gap + wb.rng:NextInteger(-1, 1), 1, s.cols)
		end
		return tele + s.rows * s.step
	elseif id == "sky" then
		-- небо чернеет. Целы только те, кто стоит в лучах света. Лучи по кругу: до любого можно добежать
		local a, safe = wb.rng:NextNumber() * math.pi * 2, {}
		for i = 1, s.n do
			local g = a + i / s.n * math.pi * 2
			safe[i] = { a = C + V(math.cos(g), 0, math.sin(g)) * s.ring, r = s.r }
		end
		hit({ { a = C, r = R + 8, safe = safe } }, s.tele, { act = true })
		return s.tele + 0.3
	elseif id == "crew" then
		wb:sendAll("dCast", m.id, {}, wb.def.element, kind, name, tele, 1, { act = true })
		wb:later(tele, function()
			local alive = 0
			for _, mob in wb.mobs do
				alive += mob ~= m and 1 or 0
			end
			for k = 1, s.n - alive do
				local g = k / s.n * math.pi * 2 + wb.rng:NextNumber()
				local mob = wb:spawnMob("mate", wb:onPlaza(from + V(math.cos(g), 0, math.sin(g)) * 32), m.max * wb.def.crewHp, 2.2, "Crimson Mate")
				mob.cd, mob.till, mob.guard = 1.5, wb.time + s.life, true
			end
			wb:shield()
		end)
	elseif id == "spiral" then
		-- молнии бьют двумя рукавами от короля наружу
		local a, way = wb.rng:NextNumber() * math.pi * 2, wb.rng:NextNumber() < 0.5 and 1 or -1
		for i = 1, s.n do
			local shapes = {}
			for k = 1, s.arms do
				local g = a + way * i * 0.5 + k / s.arms * math.pi * 2
				local p = from + V(math.cos(g), 0, math.sin(g)) * (8 + i * 6.4)
				if flat(p - wb.center).Magnitude < P then
					table.insert(shapes, { a = p, r = s.r })
				end
			end
			if #shapes > 0 then
				hit(shapes, tele + (i - 1) * s.step, { act = i == 1, i = i })
			end
		end
		return tele + s.n * s.step
	elseif id == "voyage" then
		-- галеон входит с моря через балюстраду, идёт по игроку через всю площадь и сметает вбок. Угол не круче 35 градусов: по бокам прохода башни
		local gate = wb.center + V((to.X - wb.center.X) * 0.5 + (wb.rng:NextNumber() - 0.5) * 30, 0, -P - 16)
		local d = flat(to - gate)
		local a = math.clamp(math.atan2(d.X, d.Z), -0.6, 0.6)
		local go = V(math.sin(a), 0, math.cos(a))
		local side = V(-go.Z, 0, go.X)
		local mid = wb.center + side * (gate - wb.center):Dot(side)
		hit({ { a = mid - go * (P + 10), b = mid + go * (P + 10), r = s.r } }, tele, { act = true }, nil, function(p)
			local x = (p - mid):Dot(side)
			return side * (x < 0 and -1 or 1) * s.push + go * 20 + V(0, 38, 0)
		end)
		return tele + 0.7
	elseif id == "fall" then
		-- прыгнул и упал на игрока, потом от него идёт кольцо: стой далеко или вбеги внутрь сразу после удара
		local spot = wb:onPlaza(to)
		hit({ { a = spot, r = s.r } }, tele, { act = true, hop = true }, nil, function(p)
			local d = flat(p - spot)
			return (d.Magnitude > 0.1 and d.Unit or dir) * 55 + V(0, 35, 0)
		end)
		hit({ { a = spot, r = s.wave, inner = s.r } }, tele + s.lag, { i = 2, many = true }, s.waveFrac)
		local fight = wb.fightId
		wb:later(tele * 0.62, function()
			if wb.fightId == fight and m.alive then
				m.pos = V(spot.X, m.pos.Y, spot.Z)
			end
		end)
		return tele + s.lag + 0.3
	elseif id == "cross" then
		-- крест, следом крест наискосок
		local a = math.atan2(dir.Z, dir.X)
		for i = 0, 1 do
			local shapes = {}
			for k = 0, 1 do
				local d = V(math.cos(a + i * math.pi / 4 + k * math.pi / 2), 0, math.sin(a + i * math.pi / 4 + k * math.pi / 2))
				table.insert(shapes, { a = from - d * R * 1.4, b = from + d * R * 1.4, r = s.r })
			end
			hit(shapes, tele + i * s.lag, { act = i == 0, i = i + 1, many = true })
		end
		return tele + s.lag + 0.35
	elseif id == "edge" then
		-- удар ярости: клинок до неба падает по линии через всю площадь, потом рвутся обе половины. Цел только сам разрез: беги туда, куда уже ударило
		local x = from - C
		local along, off = x:Dot(dir), x - dir * x:Dot(dir)
		local half = math.sqrt(math.max(0, (R + 6) ^ 2 - off:Dot(off)))
		local back, front = from - dir * (half + along), from + dir * (half - along)
		hit({ { a = from - dir * 4, b = front, r = s.r } }, s.tele, { act = true, back = back })
		local fight = wb.fightId
		wb:later(s.tele - 0.1, function()
			if wb.fightId == fight and m.alive then
				hit({ { a = C, r = R + 8, safe = { { a = back, b = front, r = s.scar } } } }, s.lag + 0.1, { rest = true, many = true }, s.restFrac, function(p)
					local d = flat(p - from)
					return (d - dir * d:Dot(dir)).Unit * 34 + V(0, 34, 0)
				end)
			end
		end)
		return s.tele + s.lag + 0.4
	end
	return tele
end

return Morrow
