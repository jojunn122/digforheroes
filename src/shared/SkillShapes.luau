-- Форма удара. Одни и те же формы бьют по земле, по мобам и по игроку (когда скилл юзает босс).
local S = {}

-- у этих скиллов своя анимация: stretch рисует Fx.stretch, blade рисует client/Blade, frost рисует client/Frost
S.Anim = { cannon = "stretch", stomp = "stretch", crescent = "blade", cross = "blade", lunge = "frost", spikes = "frost", wail = "frost",
	bubbles = "storm", cloud = "storm", skyfall = "storm", seedling = "garden", harbor = "garden", pips = "garden" }
local LATE = 0.3 -- lunge: разрезы раскрываются через столько после рывка

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 0.05 and f.Unit or Vector3.new(0, 0, -1)
end

-- возвращает список фигур: { a = точка, r = радиус } (круг), { a =, b =, r = } (капсула)
-- или { a =, r =, inner = } (кольцо: внутри inner безопасно)
-- len: дальность для cannon, stomp и lunge
-- t: фигура бьёт позже на столько секунд, m: её доля урона (см. S.strikes)
-- o: числа скилла из Balance (waves, n, bolt, aim, drop), aims: точки, куда стоит навести (мобы)
function S.make(kind, radius, origin, target, rng, len, o, aims)
	o = o or {}
	local waves = o.waves or o
	local out = {}
	if kind == "beam" then
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		table.insert(out, { a = origin, b = origin + d * radius * 3.4, r = radius * 0.5 })
	elseif kind == "cannon" then
		-- узкая длинная линия от себя
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		table.insert(out, { a = origin, b = origin + d * (len or radius * 7), r = radius })
	elseif kind == "stomp" then
		-- круг перед собой, не дальше len
		local d = target - origin
		local far = len or radius * 1.5
		table.insert(out, { a = d.Magnitude > far and origin + d.Unit * far or target, r = radius })
	elseif kind == "crescent" then
		-- широкая плоская волна: три линии рядом, первая по центру. w: половина ширины, d: направление
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local side = d:Cross(math.abs(d.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis).Unit
		local r = radius / 2
		for _, k in { 0, -1, 1 } do
			local a = origin + side * k * r
			table.insert(out, { a = a, b = a + d * (len or radius * 7), r = r, w = radius, d = d })
		end
	elseif kind == "cross" then
		-- круг перед собой, не дальше len. d: куда рывок
		local d = target - origin
		local far = len or radius * 2
		table.insert(out, { a = d.Magnitude > far and origin + d.Unit * far or target, r = radius, d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0) })
	elseif kind == "lunge" then
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		table.insert(out, { a = origin, b = origin + d * (len or radius * 6), r = radius, d = d, t = LATE })
	elseif kind == "spikes" then
		-- круг вокруг себя, на уровне ног
		table.insert(out, { a = origin - Vector3.new(0, 2.5, 0), r = radius, d = flat(target - origin) })
	elseif kind == "wail" then
		-- каждая волна шире прошлой. Кто стоит близко, получает все
		for _, w in waves do
			table.insert(out, { a = origin, r = radius * w.r, d = flat(target - origin), t = w.t, m = w.m })
		end
	elseif kind == "bubbles" then
		-- веер: from = откуда летит, a = где лопнет (сервер потом укорачивает до первой преграды), go = когда вылетел
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local side = d:Cross(math.abs(d.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis).Unit
		local up = side:Cross(d).Unit
		local n = o.n or 18
		-- веер долетает чуть дальше прицела: тогда пузыри упираются в землю у цели
		local aim = math.clamp((target - origin).Magnitude * 1.25, 10, len or 30)
		for i = 1, n do
			local a = math.sin(i * 2.4) * 0.6 + rng:NextNumber(-0.1, 0.1)
			local dir = (d * math.cos(a) + side * math.sin(a) + up * rng:NextNumber(-0.12, 0.2)).Unit
			local go = (i - 1) / math.max(1, n - 1) * S.BubbleSpread
			local far = aim * rng:NextNumber(0.8, 1)
			table.insert(out, { from = origin, a = origin + dir * far, r = radius * rng:NextNumber(0.75, 1.25), go = go, t = go + S.flight(far), m = 1 / n })
		end
	elseif kind == "cloud" then
		-- молнии по очереди. a..b: столб молнии, g: точка на земле, c: середина круга (там висит туча)
		local c = target
		local d = c - origin
		if len and Vector3.new(d.X, 0, d.Z).Magnitude > len then
			c = origin + d.Unit * len
		end
		local n, pts = o.n or 8, {}
		for _, p in aims or {} do
			if #pts < (o.aim or 0) and #pts < n - 1 and (Vector3.new(p.X - c.X, 0, p.Z - c.Z)).Magnitude < radius * 1.3 then
				table.insert(pts, Vector3.new(p.X, c.Y, p.Z))
			end
		end
		while #pts < n - 1 do
			local ang, dist = rng:NextNumber(0, math.pi * 2), math.sqrt(rng:NextNumber()) * radius
			table.insert(pts, c + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist))
		end
		-- восьмая самая сильная и бьёт в середину
		table.insert(pts, c)
		local sum = n + 1
		for i, p in pts do
			local last = i == n
			table.insert(out, { a = p + Vector3.new(0, 7, 0), b = p - Vector3.new(0, 4, 0), g = p, c = c, r = (o.bolt or 3) * (last and 1.6 or 1), t = S.BoltFirst + (i - 1) * S.BoltStep, m = (last and 2 or 1) / sum })
		end
	elseif kind == "skyfall" then
		-- пузыри по кругу у ног, падают по одному всё чаще. Последний самый большой и прямо перед собой
		local base = origin - Vector3.new(0, 2.5, 0)
		local d = flat(target - origin)
		local n = o.n or 13
		local turn = rng:NextNumber(0, math.pi * 2)
		local at, gap = S.Rise + S.Hang, S.DropGap
		local sum = n - 1 + 2.5
		for i = 1, n do
			local last = i == n
			local p
			if last then
				p = base + d * radius * 0.25
			else
				local ang = turn + i / (n - 1) * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
				local dist = radius * (0.4 + 0.55 * rng:NextNumber())
				p = base + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist)
			end
			table.insert(out, { a = p, r = radius * (o.drop or 0.3) * (last and 1.7 or rng:NextNumber(0.85, 1.1)), fall = at, t = at + S.Fall, m = (last and 2.5 or 1) / sum })
			at += gap
			gap *= 0.9
		end
	elseif kind == "seedling" then
		-- семя летит дугой в точку c и вырастает в растение. Оно стреляет n раз (сначала по мобам),
		-- потом ныряет в землю, и корни расходятся от c: каждый кусок корня бьёт чуть позже, на концах цветы
		local c = target
		local d = target - origin
		local far = len or 30
		if d.Magnitude > far then
			c = origin + d.Unit * far
		end
		local R, n, k = o.root or 10, o.n or 7, o.roots or 8
		local sum = 1 + n * 2 + 3 * 3 + 3
		table.insert(out, { a = c, r = radius * 0.9, t = S.SeedFly, m = 1 / sum, seed = true })
		local pts = {}
		for _, q in aims or {} do
			if #pts < n and Vector3.new(q.X - c.X, 0, q.Z - c.Z).Magnitude < R * 1.6 then
				table.insert(pts, Vector3.new(q.X, c.Y, q.Z))
			end
		end
		local turn = rng:NextNumber(0, math.pi * 2)
		while #pts < n do
			local ang = turn + #pts * 2.4 + rng:NextNumber(-0.3, 0.3)
			local dist = R * rng:NextNumber(0.35, 0.85)
			table.insert(pts, c + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist))
		end
		for i, q in pts do
			local go = S.PodFirst + (i - 1) * S.PodStep
			table.insert(out, { a = q, r = radius, go = go, t = go + S.PodFly, m = 2 / sum, pod = i, c = c })
		end
		-- корни: одинаковое t у всех кусков одной волны, тогда это один удар (одна цель получает его один раз)
		local start = S.PodFirst + (n - 1) * S.PodStep + S.PodFly + S.Dive
		local dirs = {}
		for j = 1, k do
			local ang = turn + (j + 0.5) / k * math.pi * 2 + rng:NextNumber(-0.15, 0.15)
			dirs[j] = { Vector3.new(math.cos(ang), 0, math.sin(ang)), R * rng:NextNumber(0.85, 1.05) }
		end
		for q = 1, 3 do
			for j, v in dirs do
				table.insert(out, { a = c + v[1] * v[2] * (q - 1) / 3, b = c + v[1] * v[2] * q / 3, r = radius * 0.65, t = start + q * S.RootStep, m = 3 / sum, root = j, q = q, c = c })
			end
		end
		for j, v in dirs do
			table.insert(out, { a = c + v[1] * v[2], r = radius * 1.05, t = start + 3 * S.RootStep + S.Bloom, m = 3 / sum, bloom = j, c = c })
		end
	elseif kind == "harbor" then
		-- ядро огромной рогатки: летит по линии и пробивает всё насквозь, в конце большой взрыв
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp((target - origin).Magnitude * 1.4, 16, len or 42)
		local fly = far / S.CoreSpeed
		local n, big = 5, o.boomM or 4
		local sum = n + big
		for i = 1, n do
			table.insert(out, { a = origin + d * far * (i - 1) / n, b = origin + d * far * i / n, r = radius, t = fly * i / n, m = 1 / sum, line = i })
		end
		table.insert(out, { a = origin + d * far, r = o.boom or 8, t = fly + 0.03, m = big / sum, boom = true, d = d })
	elseif kind == "pips" then
		-- очередь: n семян всё чаще вокруг прицела, последнее крупное. off: сдвиг от прицела, по нему сервер ведёт очередь за новым прицелом
		local n, spread = o.n or 30, o.spread or 2.6
		local gap, at = S.PipGap, 0
		local big = o.lastM or 5
		local sum = n - 1 + big
		for i = 1, n do
			local last = i == n
			local off = Vector3.zero
			if last then
				at += S.PipLast
			else
				local ang = rng:NextNumber(0, math.pi * 2)
				off = Vector3.new(math.cos(ang), 0, math.sin(ang)) * spread * math.sqrt(rng:NextNumber(0.05, 1))
			end
			local dist = (target + off - origin).Magnitude
			table.insert(out, { a = target + off, off = off, r = last and (o.last or radius * 2.6) or radius, go = at, t = at + dist / S.PipSpeed, m = (last and big or 1) / sum, pip = i, last = last })
			if not last then
				at += gap
				gap *= S.PipFaster
			end
		end
	elseif kind == "drill" then
		table.insert(out, { a = target, b = target - Vector3.new(0, radius * 3.6, 0), r = radius * 0.5 })
	elseif kind == "storm" then
		table.insert(out, { a = target, r = radius * 0.6 })
		for i = 1, 5 do
			local ang = i / 5 * math.pi * 2 + rng:NextNumber() * 0.8
			local dist = radius * (0.8 + rng:NextNumber() * 0.4)
			table.insert(out, { a = target + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist), r = radius * 0.5 })
		end
	elseif kind == "slash" then
		local f = flat(target - origin)
		local side = Vector3.new(-f.Z, 0, f.X)
		for i = -2, 2 do
			table.insert(out, { a = target + side * i * radius * 0.62 - f * math.abs(i) * radius * 0.22, r = radius * 0.55 })
		end
	elseif kind == "meteor" then
		table.insert(out, { a = target, r = radius * 1.1 })
	else
		table.insert(out, { a = target, r = radius })
	end
	return out
end

function S.delay(kind)
	-- время замаха: пока тянутся руки или нога, пока наливается светом меч
	return kind == "seedling" and 0.45 or kind == "harbor" and 0.95 or kind == "pips" and 0.6 or kind == "bubbles" and 0.35 or kind == "cloud" and 0.5 or kind == "skyfall" and 0.7 or kind == "lunge" and 0.3 or kind == "spikes" and 0.45 or kind == "wail" and 0.8 or kind == "crescent" and 0.4 or kind == "cross" and 0.3 or kind == "meteor" and 0.55 or kind == "cannon" and 0.35 or kind == "stomp" and 0.45 or 0.12
end

-- босс: сколько горит красная зона до удара и сколько из этого длится сам замах
function S.bossDelay(kind)
	return (kind == "wail" or kind == "harbor") and 1.5 or 1.05
end
function S.bossWind(kind)
	return (kind == "wail" or kind == "skyfall") and 1 or kind == "harbor" and 0.95 or S.Anim[kind] and 0.6 or 0.3
end

-- ВРЕМЯ СКИЛЛОВ BRAMBLE (секунды после замаха)
S.SeedFly = 0.4 -- семя рогатки летит до земли
S.PodFirst, S.PodStep, S.PodFly = 1.05, 0.22, 0.2 -- первый выстрел растения, шаг, полёт семени
S.Dive, S.RootStep, S.Bloom = 0.3, 0.16, 0.12 -- растение ныряет, корень растёт на треть, цветы на концах
S.CoreSpeed = 95 -- ядро Harbor Breaker, студов в секунду
S.PipGap, S.PipFaster, S.PipLast, S.PipSpeed = 0.16, 0.93, 0.22, 170 -- первая пауза очереди, во сколько раз короче каждая следующая, пауза перед последним, скорость семени

-- ВРЕМЯ ПУЗЫРЕЙ И МОЛНИЙ: его видит клиент, по нему же бьёт сервер
S.BubbleSpread = 0.8 -- залп пузырей длится столько
S.BoltFirst, S.BoltStep = 0.15, 0.18 -- первая молния после замаха, шаг между молниями
S.Rise, S.Hang, S.Fall, S.DropGap = 0.6, 0.4, 0.32, 0.17 -- пузыри всплывают, висят, падают; пауза между падениями
function S.flight(dist)
	return 0.12 + dist / 42
end

-- tally: { got = { [цель] = урон }, cap = больше нельзя } для залпов из многих ударов
function S.capped(tally, key, dmg)
	if not tally then
		return dmg
	end
	local got = tally.got[key] or 0
	dmg = math.min(dmg, tally.cap - got)
	tally.got[key] = got + math.max(0, dmg)
	return dmg
end

-- пузырь летит до первой преграды. solid(p): есть ли там блок или моб
function S.trace(shapes, solid)
	for _, s in shapes do
		if s.from then
			local d = s.a - s.from
			local len = d.Magnitude
			local dir = len > 0.01 and d / len or Vector3.zero
			for k = 1.5, len, 1.2 do
				if solid(s.from + dir * k) then
					s.a = s.from + dir * math.max(0.5, k - 0.6)
					s.t = s.go + S.flight(k)
					break
				end
			end
		end
	end
	return shapes
end

-- удары по времени: список { t = через сколько после замаха, m = доля урона, shapes = фигуры }
function S.strikes(shapes)
	local out = {}
	for _, sh in shapes do
		local t, last = sh.t or 0, out[#out]
		if last and last.t == t then
			table.insert(last.shapes, sh)
		else
			table.insert(out, { t = t, m = sh.m or 1, shapes = { sh } })
		end
	end
	return out
end

local function dist(p, shape, is2d)
	local a, b = shape.a, shape.b
	if is2d then
		p = Vector3.new(p.X, 0, p.Z)
		a = Vector3.new(a.X, 0, a.Z)
		b = b and Vector3.new(b.X, 0, b.Z)
	end
	if not b then
		return (p - a).Magnitude
	end
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = len2 > 1e-6 and math.clamp((p - a):Dot(ab) / len2, 0, 1) or 0
	return (p - (a + ab * t)).Magnitude
end

-- pad: запас на размер цели
function S.hits(shapes, p, pad, is2d)
	for _, sh in shapes do
		local d = dist(p, sh, is2d)
		if d <= sh.r + pad and (not sh.inner or d >= sh.inner - pad) then
			return true
		end
	end
	return false
end

function S.bounds(shapes)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, sh in shapes do
		local r = Vector3.one * sh.r
		for _, p in { sh.a, sh.b or sh.a } do
			lo = lo:Min(p - r)
			hi = hi:Max(p + r)
		end
	end
	return lo, hi
end

return S
