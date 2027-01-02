-- Форма удара. Одни и те же формы бьют по земле, по мобам и по игроку (когда скилл юзает босс).
local Config = require(script.Parent.Config)
local CELL, GRID = Config.Cell, Config.Grid
local S = {}

-- у этих скиллов своя анимация: rubber рисует client/Rubber, frost рисует client/Frost и так далее
S.Anim = { cannon = "rubber", stomp = "rubber", fang = "gale", comet = "gale", wyrm = "gale", nine = "gale", lunge = "frost", spikes = "frost", wail = "frost",
	bubbles = "storm", cloud = "storm", skyfall = "storm", seedling = "garden", harbor = "garden", pips = "garden",
	bonfire = "fire", cyclone = "fire", suns = "fire",
	slag = "magma", crawl = "magma", rain = "magma", forge = "magma",
	needles = "tide", shoal = "tide", leaden = "tide", moonfall = "tide",
	airbreak = "quake", seismic = "quake", splitter = "quake", maelstrom = "quake", tremor = "quake", tsunami = "quake",
	toll = "toll", breath = "toll", answer = "toll", celest = "toll",
	rime = "rime", pillar = "rime", waltz = "rime", whiteout = "rime",
	breaker = "ruin", sunder = "ruin", uproot = "ruin", warpath = "ruin", reckon = "rage" }
-- бьют вокруг героя, целиться не нужно (на телефоне срабатывают с первого нажатия). Carnival Cyclone и Molten Crawl едут к прицелу, поэтому их тут нет
S.Around = { spikes = true, wail = true, skyfall = true, maelstrom = true, tremor = true, answer = true, waltz = true, whiteout = true }
local LATE = 0.3 -- lunge: щелчок трости через столько после рывка

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 0.05 and f.Unit or Vector3.new(0, 0, -1)
end

-- лужи магмы: одна в середине, остальные кругом. Все лужи одного тика бьют вместе. till = когда лужа остыла
local function puddles(out, c, count, wide, r, ticks, from, m, rng)
	local pts, turn = {}, rng:NextNumber(0, math.pi * 2)
	for i = 1, count do
		local a = turn + i / math.max(1, count - 1) * math.pi * 2
		local dist = i == 1 and 0 or wide * rng:NextNumber(0.75, 1.15)
		pts[i] = { c + Vector3.new(math.cos(a) * dist, 0, math.sin(a) * dist), r * (i == 1 and 1.25 or rng:NextNumber(0.8, 1.1)) }
	end
	for k = 1, ticks do
		for i, p in pts do
			table.insert(out, { a = p[1], r = p[2], t = from + (k - 1) * S.BurnTick, m = m, burn = k, pool = i, till = from + (ticks - 1) * S.BurnTick + S.BurnFade })
		end
	end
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
	elseif kind == "fang" then
		-- Crossfang Rush: рывок сквозь цель пробивает линию (доля dive), а крест раскрывается у него за спиной там, куда целились
		local d = target - origin
		local dist = d.Magnitude
		d = dist > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp(dist + S.FangPast, 14, len or 30)
		local dive = o.dive or 0.35
		table.insert(out, { a = origin, b = origin + d * far, r = radius, d = d, t = 0, m = dive, dive = true })
		table.insert(out, { a = origin + d * (far - S.FangPast), r = o.finR or radius * 2, d = d, t = S.FangOpen, m = 1 - dive, cross = true })
	elseif kind == "comet" then
		-- Comet Fang: взлетел и упал звездой в точку прицела. star пробивает камень туда, куда падает: вниз насквозь на bore стадов, вперёд неглубоко.
		-- boom: через миг кратер взрывается второй раз, шире (finR, доля finM). hop: откуда прыгнул
		local d = target - origin
		local dist, far = d.Magnitude, len or 26
		d = dist > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local c = dist > far and origin + d * far or target
		local fin, bore = o.finM or 0.45, o.bore or 18
		local steep = d.Y < S.Steep
		local into = steep and d or (flat(d) * 0.5 - Vector3.yAxis).Unit
		-- вниз режет от самых ног: между героем и точкой прицела камня тоже не остаётся
		table.insert(out, { a = steep and origin + d * math.min(dist, 3) or c, b = c + into * bore * (steep and 1 or 0.3), r = radius, d = into, t = S.CometHit, m = 1 - fin, star = true, hop = origin, steep = steep })
		table.insert(out, { a = c, r = o.finR or radius * 2.4, d = into, t = S.CometHit + S.CometBoom, m = fin, boom = true })
	elseif kind == "wyrm" then
		-- Wyrmspire: смерч стоит в точке прицела и режет по кругу (storm = номер удара), потом дракон падает сверху (bite)
		local d = target - origin
		local far = len or 30
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local n, fin = o.n or 6, o.lastM or 4
		local f = flat(d)
		for k = 1, n do
			table.insert(out, { a = c, r = radius * (k == 1 and 0.7 or 1), t = S.wyrmAt(k), m = 1 / (n + fin), storm = k, pull = o.pull, d = f })
		end
		table.insert(out, { a = c, r = radius * (o.bloom or 1.15), t = S.WyrmBite, m = fin / (n + fin), bite = true, sink = true, d = f })
	elseif kind == "nine" then
		-- Ninefold Wrath: восемь разрезов звездой через точку прицела (cut = номер, v: куда смотрит), девятый от героя сквозь неё
		local d = target - origin
		local far = len or 26
		local dist = math.min(d.Magnitude, far)
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local c = origin + d * dist
		local side = d:Cross(math.abs(d.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis).Unit
		-- плоскость звезды наклонена: достаёт и вверх по стене, и вглубь
		local up = (side:Cross(d).Unit * 0.72 + d * 0.7).Unit
		local fin = o.lastM or 6
		for k = 1, 8 do
			local a = S.NineTurn[k] * math.pi / 8
			local v = side * math.cos(a) + up * math.sin(a)
			table.insert(out, { a = c - v * radius, b = c + v * radius, r = o.cut or 1.9, d = d, v = v, c = c, t = S.nineAt(k), m = 1 / (8 + fin), cut = k })
		end
		table.insert(out, { a = origin + d * math.min(3, dist * 0.5), b = c + d * 5, r = o.finR or radius * 0.68, d = d, c = c, t = S.NineLast, m = fin / (8 + fin), cut = 9, last = true })
	elseif kind == "lunge" then
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = len or radius * 6
		if o.dive then
			-- игрок: пике сразу пробивает линию (доля dive) и открывает герою дорогу, щелчок добивает остаток. Дальше прицела не летит
			far = math.clamp((target - origin).Magnitude + 5, 16, far)
			table.insert(out, { a = origin, b = origin + d * far, r = radius, d = d, t = 0, m = o.dive, dive = true })
		end
		table.insert(out, { a = origin, b = origin + d * far, r = radius, d = d, t = LATE, m = o.dive and 1 - o.dive or nil })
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
	elseif kind == "bonfire" then
		-- прыжок с сальто, пятка в землю в точке c, кольцо огня, потом пожар: тик раз в S.BurnTick.
		-- burn = номер тика, till = когда пожар погас (все тики одного пожара в одном месте)
		local d = target - origin
		local far = len or 8
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local n, big, wave = o.ticks or 9, o.slamM or 4, o.ringM or 2
		local sum = big + wave + n
		local hit = S.FlipUp + S.FlipDown
		table.insert(out, { a = c, r = radius, t = hit, m = big / sum, slam = true, d = flat(d), hop = origin })
		table.insert(out, { a = c, r = radius * 1.8, inner = radius * 0.7, t = hit + S.WaveLag, m = wave / sum, wave = true })
		local till = hit + S.BurnStart + (n - 1) * S.BurnTick + S.BurnFade
		for k = 1, n do
			table.insert(out, { a = c, r = radius * (o.burn or 1.15), t = hit + S.BurnStart + (k - 1) * S.BurnTick, m = 1 / sum, burn = k, till = till })
		end
	elseif kind == "cyclone" then
		-- стойка на руках и вращение: торнадо вокруг себя бьёт n раз, потом раскрывается цветком.
		-- spin = номер удара, pull = насколько тянет мелких мобов к центру за удар
		-- len: сначала рывок к прицелу, торнадо встаёт там. Высоту не меняем: герой едет по земле
		local base = origin - Vector3.new(0, 2.5, 0)
		local go = Vector3.new(target.X - origin.X, 0, target.Z - origin.Z)
		if len and go.Magnitude > 0.5 then
			base += go.Unit * math.min(len, go.Magnitude)
		end
		local n, fin = o.n or 10, o.lastM or 4
		local sum = n + fin
		local till = S.SpinUp + (n - 1) * S.SpinTick + 0.1
		for k = 1, n do
			table.insert(out, { a = base, r = radius, t = S.SpinUp + (k - 1) * S.SpinTick, m = 1 / sum, spin = k, pull = o.pull, till = till, hop = len and origin or nil })
		end
		table.insert(out, { a = base, r = radius * (o.bloom or 1.5), t = S.SpinUp + n * S.SpinTick + 0.05, m = fin / sum, bloom = true, sink = true })
	elseif kind == "suns" then
		-- завис над землёй и тремя ударами ног отправил вниз три фаербола: два по бокам, третий в прицел и самый большой.
		-- src = откуда летит, go = когда вылетел, sun = номер. В конце кольцо углей вокруг третьего
		local d = flat(target - origin)
		local side = Vector3.new(-d.Z, 0, d.X)
		local c = target
		local far = len or 30
		if (target - origin).Magnitude > far then
			c = origin + (target - origin).Unit * far
		end
		local src = origin + Vector3.new(0, S.Hover, 0)
		local big, ember = o.lastM or 3, o.emberM or 0.6
		local sum = 2 + big + ember
		local w = o.side or radius * 0.9
		local pts = { c - d * radius * 0.5 + side * w, c - d * radius * 0.25 - side * w, c }
		for i, p in pts do
			local go = S.SunGo + (i - 1) * S.SunGap
			local last = i == 3
			table.insert(out, { src = src, a = p, r = last and (o.big or radius * 1.5) or radius, go = go, t = go + S.SunFly, m = (last and big or 1) / sum, sun = i, sink = true })
		end
		local r3 = o.big or radius * 1.5
		table.insert(out, { a = c, r = r3 * 1.7, inner = r3 * 0.9, t = S.SunGo + 2 * S.SunGap + S.SunFly + S.WaveLag, m = ember / sum, ember = true, sink = true })
	elseif kind == "slag" then
		-- сгусток летит из руки в точку c, взрывается, капли разлетаются и становятся лужами. burn = номер тика луж
		local d = target - origin
		local far = len or 32
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local n, big, P = o.ticks or 8, o.boomM or 6, o.pools or 5
		local sum = big + n
		local fly = S.slagFly((c - origin).Magnitude)
		table.insert(out, { a = c, r = radius, t = fly, m = big / sum, boom = true, d = flat(d) })
		puddles(out, c, P, radius, o.pool or radius * 0.55, n, fly + S.PoolStart, 1 / sum, rng)
	elseif kind == "crawl" then
		-- герой-лужа ползёт и жжёт всё под собой. Здесь путь прямой (так ползёт босс),
		-- а за живым игроком сервер идёт сам: он подставляет настоящее место (Main.server)
		local base = origin - Vector3.new(0, 2.5, 0)
		local d = flat(target - origin)
		local n, fin, far = o.n or 14, o.lastM or 5, len or 26
		local sum = n + fin
		local till = S.CrawlIn + (n - 1) * S.CrawlTick + 0.2
		for k = 1, n do
			table.insert(out, { a = base + d * far * (k - 1) / n, b = base + d * far * k / n, r = radius, t = S.CrawlIn + (k - 1) * S.CrawlTick, m = 1 / sum, crawl = k, till = till })
		end
		table.insert(out, { a = base + d * far, r = radius * (o.rise or 2), t = till, m = fin / sum, rise = true })
	elseif kind == "rain" then
		-- куски магмы по одному улетают вверх и падают вокруг прицела, последний самый большой.
		-- off: сдвиг от прицела, lob: номер, go: когда вылетел, fall: когда начал падать (тут прицел запоминается)
		local n, spread, big = o.n or 12, o.spread or 8, o.lastM or 3
		local ticks = o.ticks or 5
		local sum = n - 1 + big + ticks
		local turn, lastT = rng:NextNumber(0, math.pi * 2), 0
		local offs = {}
		for i = 1, n do
			local last = i == n
			local a, dist = turn + i * 2.4, spread * math.sqrt((i - 0.5) / n) * rng:NextNumber(0.85, 1.1)
			offs[i] = last and Vector3.zero or Vector3.new(math.cos(a) * dist, 0, math.sin(a) * dist)
			local go = (i - 1) * S.LobGap
			local fall = go + S.LobUp + (last and 0.25 or 0)
			lastT = fall + S.LobFall
			table.insert(out, { a = target + offs[i], off = offs[i], r = last and (o.last or radius * 1.6) or radius, go = go, fall = fall, t = lastT, m = (last and big or 1) / sum, lob = i, last = last })
		end
		local t0 = lastT + S.PoolStart
		for k = 1, ticks do
			for i = 1, n do
				table.insert(out, { a = target + offs[i], off = offs[i], r = o.pool or radius * 0.65, t = t0 + (k - 1) * S.BurnTick, m = 1 / sum, burn = k, lob = i, till = t0 + (ticks - 1) * S.BurnTick + S.BurnFade })
			end
		end
	elseif kind == "forge" then
		-- удар огромным молотом с неба, ударная волна лавы и кратер с лужами
		local d = target - origin
		local far = len or 9
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local n, big, wave = o.ticks or 6, o.slamM or 9, o.ringM or 3
		local sum = big + wave + n
		table.insert(out, { a = c, r = radius, t = 0, m = big / sum, slam = true, d = flat(d) })
		table.insert(out, { a = c, r = radius * 1.45, inner = radius * 0.75, t = S.WaveLag, m = wave / sum, wave = true })
		puddles(out, c, o.pools or 7, radius * 0.75, o.pool or radius * 0.35, n, 0.7, 1 / sum, rng)
	elseif kind == "needles" then
		-- удар в землю, потом n игл падают по кругу. Последняя самая большая и в середину. needle = номер
		-- cubes: первый и последний удар берут ровно cubes на cubes блоков, а каждая малая игла ровно один
		local d = target - origin
		local far = len or 9
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local n, big, slam = o.n or 14, o.lastM or 4, o.slamM or 5
		local sum = slam + n - 1 + big
		local wide = o.cubes and o.cubes * CELL / 2
		if wide then
			-- навёл на стену: чуть вглубь, чтобы квадрат лёг в неё, а не в пустоту перед ней
			c += flat(d) * 0.4
		end
		table.insert(out, { a = c, r = radius, t = 0, m = slam / sum, slam = true, d = flat(d), box = wide })
		local turn = rng:NextNumber(0, math.pi * 2)
		for i = 1, n do
			local last = i == n
			local a, dist = turn + i * 2.4, last and 0 or radius * 1.35 * math.sqrt(i / n) * rng:NextNumber(0.9, 1.1)
			if wide and not last then
				-- ровным кольцом, одна за другой: задевает все восемь блоков вокруг середины
				a, dist = turn + i / (n - 1) * math.pi * 2, wide * rng:NextNumber(0.68, 0.76)
			end
			table.insert(out, { a = c + Vector3.new(math.cos(a) * dist, 0, math.sin(a) * dist), r = last and radius * 0.75 or o.needle or 2.8,
				t = S.NeedleAt + (i - 1) * S.NeedleGap + (last and 0.16 or 0), m = (last and big or 1) / sum, needle = i, last = last, sink = true,
				box = wide and (last and wide or CELL / 2) })
		end
	elseif kind == "shoal" then
		-- рывок: камни вокруг цели летят в руку, мелких мобов стягивает. Потом глыба летит туда, куда сейчас целится герой.
		-- off: сдвиг от прицела (как у очереди семян, сервер ведёт удар за прицелом)
		local d = target - origin
		local far = len or 26
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local big = o.boomM or 3
		-- cubes: оба удара берут ровно cubes на cubes блоков. Второй ложится на дно ямы (sink). Куда он встанет, решает S.square
		local wide = o.cubes and o.cubes * CELL / 2
		if wide then
			c += flat(d) * 0.4
		end
		table.insert(out, { a = c, off = Vector3.zero, r = radius, t = 0, m = 1 / (1 + big), pull = o.pull, gather = true, d = flat(d), box = wide, square = o.square })
		table.insert(out, { a = c, off = Vector3.zero, r = o.boom or radius * 1.15, go = S.ShoalHold, t = S.ShoalHold + S.ShoalFly, m = big / (1 + big), boom = true, d = flat(d), box = wide, square = o.square, sink = wide and true or nil })
	elseif kind == "leaden" then
		-- небо давит на одно место три раза (press = номер), последний раз самый сильный. disc: сколько блоков в ширину берёт круг,
		-- каждый удар бьёт верхний целый блок каждого столбика (Mine:columns). pin: столько секунд мелкий моб лежит, вжатый в пол
		local d = target - origin
		local far = len or 26
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local big = o.lastM or 3
		if o.disc then
			c += flat(d) * 0.4
		end
		for i, t in S.LeadenAt do
			local last = i == #S.LeadenAt
			table.insert(out, { a = c, r = radius, t = t, m = (last and big or 1) / (#S.LeadenAt - 1 + big), press = i, last = last, disc = o.disc, pin = o.pin, d = flat(d) })
		end
	elseif kind == "moonfall" then
		-- 4 шага: волна от каждого шире прошлой (step = номер), разрез по линии, потом луна и волна от неё
		local base = origin - Vector3.new(0, 2.5, 0)
		local d = target - origin
		local far = len or 13
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local f = flat(d)
		local cut, moon, ring = o.cutM or 3, o.moonM or 14, o.ringM or 3
		local sum = 4 + cut + moon + ring
		for k = 1, 4 do
			table.insert(out, { a = base, r = (o.step or 9) + (k - 1) * (o.stepUp or 4), t = (k - 1) * S.MoonStep, m = 1 / sum, step = k, d = f, sink = true })
		end
		table.insert(out, { a = base + f * 2, b = base + f * (o.cut or 30), r = 3.5, t = S.MoonCut, m = cut / sum, cut = true, d = f })
		table.insert(out, { a = c, r = radius, t = S.MoonHit, m = moon / sum, moon = true, d = f, sink = true })
		table.insert(out, { a = c, r = radius * 1.4, inner = radius * 0.75, t = S.MoonHit + S.WaveLag, m = ring / sum, wave = true, sink = true })
	elseif kind == "airbreak" then
		-- клинок ломает воздух перед собой, с него срывается огромный шар, катится по линии с разгоном (orb = номер куска пути) и лопается в конце
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp((target - origin).Magnitude + 12, 22, len or 34)
		local n, first, big = 5, o.firstM or 4, o.boomM or 6
		local sum = first + n + big
		table.insert(out, { a = origin + d * 3.5, r = radius, t = 0, m = first / sum, punch = true, d = d })
		for i = 1, n do
			table.insert(out, { a = origin + d * far * (i - 1) / n, b = origin + d * far * i / n, r = o.orb or 4.5, t = S.orbAt(far, i / n), m = 1 / sum, orb = i, d = d })
		end
		table.insert(out, { a = origin + d * far, r = o.boom or 9, t = S.orbAt(far, 1) + 0.03, m = big / sum, boom = true, d = d })
	elseif kind == "seismic" then
		-- Seismic Devastation: кулак ломает воздух, сфера летит идеально ровно, в конце один взрыв давления, потом по земле расходятся три волны.
		-- Волна бьёт кольцом и только верхний слой (high): это удар по поверхности, а не второй взрыв
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp((target - origin).Magnitude + 1.5, 9, len or S.Seis.far)
		local n, first, big, wave = 4, o.firstM or 3, o.boomM or 8, o.waveM or 3
		local sum = first + n + big + wave
		local hit = S.Seis.out + far / S.Seis.speed
		table.insert(out, { a = origin + d * 4, r = o.punch or 5, t = 0, m = first / sum, punch = true, d = d, far = far, hit = hit })
		for i = 1, n do
			table.insert(out, { a = origin + d * far * (i - 1) / n, b = origin + d * far * i / n, r = radius, t = S.Seis.out + far / S.Seis.speed * i / n, m = 1 / sum, orb = i, d = d, far = far })
		end
		local top = origin + d * far
		table.insert(out, { a = top, r = o.boom or radius * 2.5, t = hit + 0.03, m = big / sum, boom = true, d = d, far = far })
		for i, p in (o.waves == false and {} or S.Seis.pulses) do
			local r = (o.boom or radius * 2.5) * (1 + 0.55 * i)
			table.insert(out, { a = top, r = r, inner = (o.boom or radius * 2.5) * (0.45 + 0.55 * i) - 2, high = 5, t = hit + p.at + r / p.speed, m = wave / sum * p.m, pulse = i, d = d })
		end
	elseif kind == "splitter" then
		-- World Splitter: бисенто в землю, от него бежит трещина, за ней обваливается широкая полоса. Вперёд трещина идёт по полу, прямо вниз уходит вглубь
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		if o.hole then
			return S.chasm(out, origin, d, o)
		end
		local down = d.Y < -0.6
		d = down and d or flat(d)
		local wide = o.wide or 14
		local L = down and wide * 2 or o.far or S.Split.len
		local from = origin + d * (down and 3 or S.Split.reach) - (down and Vector3.zero or Vector3.new(0, 3, 0))
		local n, m, hit, big = 5, 4, o.hitM or 3, o.fallM or 6
		local sum = hit + n + big
		table.insert(out, { a = from, r = o.punch or 7, t = 0, m = hit / sum, strike = true, d = d, far = L, pin = o.pin })
		for i = 1, n do
			table.insert(out, { a = from + d * L * (i - 1) / n, b = from + d * L * i / n, r = radius, t = L * i / n / S.Split.speed, m = 1 / sum, crack = i, d = d, far = L })
		end
		local low = down and Vector3.zero or Vector3.new(0, wide * 0.4, 0)
		for i = 1, m do
			table.insert(out, { a = from + d * L * (i - 1) / m - low, b = from + d * L * i / m - low, r = wide, t = L * (i - 0.5) / m / S.Split.speed + S.Split.fall, m = big / sum * (o.whole and 1 or 1 / m), fall = i, d = d, far = L, pin = o.pin }) -- whole: каждый обвал в полную силу (босс)
		end
	elseif kind == "maelstrom" then
		-- торнадо идёт за героем (aura): сервер подставляет место игрока. Босс крутит его на месте
		local base = origin - Vector3.new(0, 2.5, 0)
		local n, fin = o.n or 12, o.lastM or 4
		local sum = n + fin
		local till = S.maelAt(n) + 0.1
		for k = 1, n do
			table.insert(out, { a = base, r = radius, t = S.maelAt(k), m = 1 / sum, spin = k, pull = o.pull, till = till, aura = true })
		end
		table.insert(out, { a = base, r = radius * (o.bloom or 1.4), t = S.maelAt(n) + S.MaelLast, m = fin / sum, bloom = true, sink = true, aura = true })
	elseif kind == "tremor" then
		-- три удара ногой, каждый шире и сильнее. От каждого по земле расходится кольцо: бьёт ещё StompRings раз, глубже (sink). stomp = номер удара, ring = 0 сама нога, дальше кольцо
		local d = flat(target - origin)
		local c = origin - Vector3.new(0, 2.5, 0) + d * 1.5
		local grow, power, sum = { 1, 1.3, o.wide or 1.7 }, { 1, 1.4, o.lastM or 2.2 }, 0
		for k in S.StompAt do
			sum += power[k]
		end
		for k, at in S.StompAt do
			for ring = 0, S.StompRings do
				local share = ring == 0 and 0.5 or 0.5 / S.StompRings
				table.insert(out, { a = c, r = radius * grow[k] * (ring == 0 and 0.85 or 1), t = at + ring * S.RingGap, m = power[k] * share / sum, stomp = k, ring = ring, last = k == #S.StompAt, sink = true, d = d })
			end
		end
	elseif kind == "tsunami" then
		-- бисенто в землю, присел (brace), бьёт кулаками влево и вправо (punch), с двух сторон идут волны (sweep = номер) и сходятся в c
		local base = origin - Vector3.new(0, 2.5, 0)
		local d = target - origin
		local far = len or 12
		local c = d.Magnitude > far and origin + d.Unit * far or target
		local f = flat(d)
		local side = Vector3.new(-f.Z, 0, f.X)
		local n, W, punch, crash = o.n or 6, o.side or 27, o.punchM or 2, o.crashM or 12
		local sum = 2 + punch + n + crash
		table.insert(out, { a = base, r = radius * 0.4, t = 0, m = 1 / sum, plant = true, d = f })
		table.insert(out, { a = base, r = radius * 0.5, t = S.TsuBrace, m = 1 / sum, brace = true, d = f })
		for _, x in { -1, 1 } do
			table.insert(out, { a = base + side * x * radius * 0.45, r = radius * 0.4, t = S.TsuPunch, m = punch / sum, punch = x, d = f })
		end
		for k = 1, n do
			for _, x in { -1, 1 } do
				local at = c + side * x * W * (1 - (k - 0.5) / n)
				table.insert(out, { a = at - f * radius * 0.7, b = at + f * radius * 0.7, r = W / n * 0.75, t = S.TsuSweep + (S.TsuHit - S.TsuSweep) * (k - 1) / n, m = 1 / sum, sweep = k, side = x, d = f, sink = true, high = o.high })
			end
		end
		table.insert(out, { a = c, r = radius, t = S.TsuHit, m = crash / sum, crash = true, d = f, W = W, sink = true, high = o.high })
	elseif kind == "toll" then
		-- Azure Slash: полумесяц летит точно в прицел, там один большой взрыв. В шахте достаёт дальше руки (sk.far)
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp((target - origin).Magnitude + 1.5, 8, len or 40)
		local n, big, fly = 4, o.tollM or 3, S.tollFly(far)
		local sum = n + big
		for i = 1, n do
			table.insert(out, { a = origin + d * far * (i - 1) / n, b = origin + d * far * i / n, r = radius, t = fly * i / n, m = 1 / sum, line = i, d = d, far = far })
		end
		table.insert(out, { a = origin + d * far, r = o.boom or radius * 1.7, t = fly + 0.04, m = big / sum, boom = true, d = d, far = far })
	elseif kind == "breath" then
		-- рывок пробивает дорогу, а сам удар звенит позже, когда герой уже стоит
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far, dive = math.clamp((target - origin).Magnitude + 5, 14, len or 24), o.dive or 0.4
		table.insert(out, { a = origin, b = origin + d * far, r = radius, d = d, t = 0, m = dive, dive = true })
		table.insert(out, { a = origin, b = origin + d * far, r = radius, d = d, t = S.HushT, m = 1 - dive })
		table.insert(out, { a = origin + d * (far - 2), r = o.boom or radius * 1.6, d = d, t = S.HushT, m = 1 - dive, boom = true }) -- там, где он встал, шире: тот же удар, не второй
	elseif kind == "answer" then
		-- герой встал в стойку и ждёт, потом отвечает: удар вокруг и кольцо следом
		local base = origin - Vector3.new(0, 2.5, 0)
		table.insert(out, { a = base, r = radius, t = S.AnswerAt, m = 2 / 3, d = flat(target - origin), guard = true })
		table.insert(out, { a = base, r = radius * 1.5, inner = radius * 0.6, t = S.AnswerAt + S.AnswerLag, m = 1 / 3, wave = true })
	elseif kind == "celest" then
		-- Celestial Annihilation: шар энергии летит точно в прицел, по пути рвёт узкую дорогу, в конце один огромный взрыв
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp((target - origin).Magnitude + 2, 10, len or 60)
		local n, big, fly = 3, o.burstM or 9, S.sunFly(far)
		local sum = n + big
		for i = 1, n do
			table.insert(out, { a = origin + d * far * (i - 1) / n, b = origin + d * far * i / n, r = radius, t = fly * i / n, m = 1 / sum, line = i, d = d, far = far })
		end
		-- взрыв сидит чуть глубже точки удара: вырывает вглубь. top: где его видно
		local top, wide = origin + d * far, o.boom or radius * 2.5
		table.insert(out, { a = top - Vector3.new(0, math.abs(d.Y) < 0.6 and wide * 0.25 or 0, 0), top = top, r = wide, t = fly + 0.04, m = big / sum, boom = true, d = d, far = far })
	elseif kind == "breaker" then
		-- плечом вперёд: дорогу пробивает телом, в конце удар
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far, dive = math.clamp((target - origin).Magnitude + 4, 14, len or 30), o.dive or 0.3
		table.insert(out, { a = origin, b = origin + d * far, r = radius, d = d, t = 0, m = dive, dive = true })
		table.insert(out, { a = origin + d * (far - 1), r = o.boom or radius * 1.8, d = d, t = S.BreakHit, m = 1 - dive, boom = true })
	elseif kind == "sunder" then
		-- меч сверху вниз, земля лопается, и от него к цели один за другим лезут каменные зубы
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp((target - origin).Magnitude * 1.2, 18, len or 36)
		local n, big = 5, o.slamM or 3
		local wide = o.slam or radius * 1.5
		table.insert(out, { a = origin + d * math.min(6, far * 0.3) - Vector3.new(0, wide * 0.35, 0), r = wide, t = 0, m = big / (big + n), d = d, far = far, slam = true })
		for i = 1, n do
			table.insert(out, { a = origin + d * (8 + (far - 8) * i / n) - Vector3.new(0, radius * 0.35, 0), r = radius * (0.85 + 0.09 * i), t = S.ToothGap * i, m = 1 / (big + n), d = d, far = far, tooth = i })
		end
	elseif kind == "uproot" then
		-- меч вырвал землю снизу вверх, и она волной летит вперёд
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far, m = math.clamp((target - origin).Magnitude * 1.2, 22, len or 40), o.waveM or 0.5
		table.insert(out, { a = origin + d * radius * 0.5 - Vector3.new(0, 2, 0), r = radius, t = 0, m = 1 - m, d = d, far = far, rip = true })
		for i = 1, 3 do
			table.insert(out, { a = origin + d * (radius * 0.7 + (far - radius * 0.7) * i / 3), r = radius * (0.72 + 0.1 * i), t = S.WaveGap * i, m = m / 3, d = d, far = far, wave = i })
		end
	elseif kind == "warpath" then
		-- три огромных взмаха, каждый летит полумесяцем по дороге, в конце добивает в прыжке
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far, big = math.clamp((target - origin).Magnitude * 1.4, 30, len or 50), o.lastM or 5
		for i = 1, 3 do
			table.insert(out, { a = origin + d * 5, b = origin + d * far, r = radius * (0.8 + 0.1 * i), t = S.PathRow[i], m = 1 / (3 + big), d = d, far = far, row = i })
		end
		local wide = radius * (o.last or 1.4)
		table.insert(out, { a = origin + d * (far * 0.6) - Vector3.new(0, wide * 0.3, 0), r = wide, t = S.PathEnd, m = big / (3 + big), d = d, far = far, last = true })
	elseif kind == "reckon" then
		-- ПРОБУЖДЕНИЕ: удар мечом в землю, потом её рвёт ещё дважды, каждый раз шире
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local at = origin + d * math.min((target - origin).Magnitude, len or 26) - Vector3.new(0, radius * 0.2, 0)
		local big = o.lastM or 4
		table.insert(out, { a = at, r = radius * 0.7, t = S.RageHit, m = big / (big + 2), d = d, rage = 1 })
		table.insert(out, { a = at, r = radius * 0.86, t = S.RageHit + S.RageGap, m = 1 / (big + 2), d = d, rage = 2 })
		table.insert(out, { a = at, r = radius, t = S.RageHit + S.RageGap * 2, m = 1 / (big + 2), d = d, rage = 3 })
	elseif kind == "rime" then
		-- заряд холода летит с острия меча по линии и раскрывается ледяным куполом
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local far = math.clamp((target - origin).Magnitude * 1.12, 14, len or 40)
		local n, big, fly = 3, o.tollM or 4, far / S.RimeSpeed
		for i = 1, n do
			table.insert(out, { a = origin + d * far * (i - 1) / n, b = origin + d * far * i / n, r = radius, t = fly * i / n, m = 1 / (n + big), d = d, far = far })
		end
		table.insert(out, { a = origin + d * far, r = o.boom or radius * 2, t = fly + 0.04, m = big / (n + big), boom = true, d = d, far = far })
	elseif kind == "pillar" then
		-- круг на земле у цели, из него встаёт столб льда, потом столб лопается
		local d = target - origin
		local far = len or 34
		local c = d.Magnitude > far and origin + d.Unit * far or target
		table.insert(out, { a = c, b = c - Vector3.new(0, radius * 0.7, 0), r = radius, t = S.PillarUp, m = 0.55, from = origin })
		table.insert(out, { a = c - Vector3.new(0, radius * 0.4, 0), r = radius * 1.3, t = S.PillarBreak, m = 0.45, broke = true })
	elseif kind == "waltz" then
		-- вонзила меч: вокруг раскрылся ледяной цветок, потом он лопнул
		local c = origin - Vector3.new(0, 2.5, 0)
		table.insert(out, { a = c, r = radius, t = 0, m = 0.55 })
		table.insert(out, { a = c, r = radius * 1.25, t = S.WaltzBreak, m = 0.45, broke = true })
	elseif kind == "whiteout" then
		-- иней расходится тремя кольцами, тишина, и всё замёрзшее лопается
		local c = origin - Vector3.new(0, 3, 0)
		for i, k in { 0.5, 0.78, 1 } do
			table.insert(out, { a = c, r = radius * k, t = S.SnowRing[i], m = 0.08, ring = i })
		end
		table.insert(out, { a = c - Vector3.new(0, radius * 0.3, 0), r = radius * (o.shut or 1.3), t = S.SnowBreak, m = 0.76, broke = true })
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

---------------------------------------------------------------------------
-- ДВИЖЕНИЕ ГЕРОЯ ВО ВРЕМЯ СКИЛЛА. Одни числа для сервера (не даёт ходить) и клиента (двигает героя)

-- на сколько стадов от героя достаёт удар: дальше прицел не уходит
S.Line = { cannon = true, fang = true, lunge = true, harbor = true, airbreak = true, seismic = true, bubbles = true, toll = true, breath = true, celest = true, splitter = true, rime = true, breaker = true, sunder = true, uproot = true, warpath = true } -- летят и рубят по линии: дальность не режем
function S.reach(sk)
	return S.Line[sk.kind] and 1e3 or sk.len or Config.Reach
end
-- бьёт вперёд, а не себе под ноги: пол под героем остаётся, иначе он сам проваливается в свою траншею (владелец, 2027-01-02)
-- вернёт точку, где он стоит (её ждёт Mine:damageShapes), или nil: бьёт вниз, тогда копаем и под собой
S.Ledge = { toll = true, celest = true, seismic = true, splitter = true }
-- эти рвут землю только перед героем: рядом и сзади всё цело (владелец, 2027-01-02: «Только впереди»)
S.Ahead = { toll = true, celest = true, splitter = true }
function S.stand(kind, origin, shapes)
	local d = shapes[1] and shapes[1].d
	if S.Ledge[kind] and d and d.Y > -0.8 then
		return origin, S.Ahead[kind] and flat(d) or nil -- второе: куда бьёт, по полу
	end
	return nil
end
-- p: середина блока. Он под ногами, а если дано ahead, то и рядом с героем или за ним: такой не ломаем
function S.spared(stand, ahead, p)
	if not stand then
		return false
	end
	local x, z, half = p.X - stand.X, p.Z - stand.Z, Config.Cell / 2 + 1.5
	return p.Y < stand.Y and math.abs(x) < half and math.abs(z) < half or ahead ~= nil and x * ahead.X + z * ahead.Z < half
end
-- двигаться во время этих скиллов и есть их смысл: лужа ползёт, торнадо идёт за героем
S.Walks = { crawl = true, maelstrom = true }
-- начал в прыжке: висит в воздухе до самого удара (слово владельца, 2027-01-01)
-- число: с какой скоростью при этом опускается. Azure Slash висит, Celestial Annihilation медленно падает (владелец, 2027-01-02: «без длительного зависания»)
S.Hangs = { toll = 1.2, celest = 7, seismic = 2, splitter = 14 }
-- TAIL: сколько герой ещё занят после последнего удара (досматривает позу). BURN и растение живут сами, их не ждём
local TAIL = { cannon = 0.55, stomp = 0.55, fang = 0.3, comet = 0.42, wyrm = 0.42, nine = 0.5, lunge = 0.4, spikes = 0.65, wail = 0.3, bubbles = 0.1, cloud = 0.2, skyfall = 0.1,
	harbor = 0.62, pips = 0.45, bonfire = 0.7, cyclone = 0.72, suns = 0.85, slag = 0.4, rain = 0.45, needles = 0.6, shoal = 0.3, leaden = 0.5, airbreak = 0.35, maelstrom = 0.45, toll = 0.45, breath = 0.35, answer = 0.45, celest = 0.5, rime = 0.45, pillar = 0.4, waltz = 0.45, whiteout = 0.6, breaker = 0.35, sunder = 0.45, uproot = 0.5, warpath = 0.6 }
function S.busy(kind, shapes)
	local w = S.delay(kind)
	if kind == "seedling" then
		return w + 0.55 -- бросил семя и свободен: дальше стреляет растение
	elseif kind == "seismic" then
		return w + S.Seis.free -- сфера ушла, герой свободен: полёт, взрыв и землетрясение идут сами
	elseif kind == "splitter" then
		return w + S.Split.free -- поднял бисенто и свободен: земля рушится сама
	elseif S.Finale[kind] then
		return w + S.Finale[kind] + (kind == "tremor" and 0.42 or 0.2)
	end
	local last = 0
	for _, sh in shapes do
		if not sh.burn and not sh.ember and not sh.fury then
			last = math.max(last, sh.t or 0)
		end
	end
	return w + math.max(last + (TAIL[kind] or 0.4), 0.5)
end

-- РЫВОК: куда и когда едет сам герой. by: на сколько сдвинется, from: через сколько секунд после нажатия, time: сколько едет,
-- high: высота дуги прыжка, wait: ждёт, пока удар сломает блоки на пути. nil: герой стоит на месте
function S.leap(kind, shapes)
	local s = shapes[1]
	local w = S.delay(kind)
	local function level(v)
		return Vector3.new(v.X, 0, v.Z)
	end
	if kind == "breaker" then
		local d = s.b - s.a
		return { by = d.Unit * math.max(0, d.Magnitude - 5), from = w, time = S.BreakHit, wait = true }
	elseif kind == "lunge" or kind == "breath" then
		local d = s.b - s.a
		local far = math.max(0, d.Magnitude - 4.5)
		return { by = d.Unit * far, from = w, time = math.max(0.08, far / 140), wait = true }
	elseif kind == "fang" then
		local d = s.b - s.a
		return { by = d.Unit * (d.Magnitude - 0.5), from = w, time = S.FangDash, wait = true }
	elseif kind == "comet" then
		if s.steep then
			-- вниз: стоит, пока он в небе, а на ударе проваливается сквозь пробитые блоки. lin: ровная скорость, chase: ждал у крепкого блока и потом навёрстывает
			return { by = s.b - s.hop - s.d * 3, from = w + S.CometHit - 0.03, time = 0.16, wait = true, lin = true, chase = true }
		end
		-- вперёд: едет к точке удара, пока падает. Точка лежит на земле, а корень персонажа выше неё на 3. В арене обе на одной высоте
		local d = s.a - s.hop
		return { by = math.abs(d.Y) < 0.05 and d or d + Vector3.new(0, 3, 0), from = w + S.CometHit - S.CometFall, time = S.CometFall, high = 3 }
	elseif kind == "bonfire" and s.hop then
		-- в шахте точка лежит на земле, а корень персонажа выше неё на 3. В арене обе точки на одной высоте
		local d = s.a - s.hop
		return { by = math.abs(d.Y) < 0.05 and d or d + Vector3.new(0, 3, 0), from = w, time = S.FlipUp + S.FlipDown, high = 5 }
	elseif kind == "cyclone" and s.hop then
		local d = level(s.a - s.hop)
		return d.Magnitude > 1 and { by = d, from = 0.12, time = w - 0.14 } or nil
	end
	return nil
end

function S.delay(kind)
	-- время замаха: пока тянутся руки или нога, пока наливается светом меч
	return S.QuakeWind[kind] or S.TollWind[kind] or S.RimeWind[kind] or S.RuinWind[kind] or kind == "needles" and 0.95 or kind == "shoal" and 0.45 or kind == "leaden" and S.LeadenWind or kind == "moonfall" and S.MoonWind or kind == "slag" and 0.6 or kind == "crawl" and 0.35 or kind == "rain" and 0.55 or kind == "forge" and S.ForgeWind or kind == "bonfire" and 0.4 or kind == "cyclone" and 0.55 or kind == "suns" and 0.75 or kind == "seedling" and 0.45 or kind == "harbor" and 0.95 or kind == "pips" and 0.6 or kind == "bubbles" and 0.35 or kind == "cloud" and 0.5 or kind == "skyfall" and 0.7 or kind == "lunge" and 0.5 or kind == "spikes" and 0.65 or kind == "wail" and 0.9 or kind == "fang" and S.FangWind or kind == "comet" and S.CometWind or kind == "wyrm" and S.WyrmWind or kind == "nine" and S.NineWind or kind == "meteor" and 0.55 or kind == "cannon" and 0.6 or kind == "stomp" and 0.7 or 0.12
end

-- босс: сколько горит красная зона до удара и сколько из этого длится сам замах
function S.bossDelay(kind)
	return (kind == "celest" or kind == "whiteout" or kind == "warpath") and 2 or kind == "maelstrom" and 1.2 or kind == "tremor" and 2.2 or S.QuakeWind[kind] and S.QuakeWind[kind] + 0.35 or kind == "needles" and 1.4 or (kind == "moonfall" or kind == "leaden") and 1.3 or kind == "forge" and 2.2 or kind == "rain" and 1.2 or (kind == "wail" or kind == "harbor") and 1.5 or (kind == "cyclone" or kind == "suns" or kind == "wyrm" or kind == "nine") and 1.3 or 1.05
end
function S.bossWind(kind)
	return S.QuakeWind[kind] or S.TollWind[kind] or S.RimeWind[kind] or S.RuinWind[kind] or kind == "needles" and 0.95 or kind == "shoal" and 0.45 or kind == "leaden" and S.LeadenWind or kind == "moonfall" and S.MoonWind or kind == "forge" and 1.7 or kind == "crawl" and 0.35 or (kind == "wail" or kind == "skyfall") and 1 or kind == "spikes" and 0.65 or kind == "harbor" and 0.95 or kind == "bonfire" and 0.4 or kind == "cyclone" and 0.55 or kind == "suns" and 0.75 or kind == "fang" and S.FangWind or kind == "comet" and S.CometWind or kind == "wyrm" and S.WyrmWind or kind == "nine" and S.NineWind or S.Anim[kind] and 0.6 or 0.3
end

-- ВРЕМЯ СКИЛЛОВ TAZO (секунды после замаха). По нему бьёт сервер, движется тело и летит разрез
S.FangWind = 0.5 -- Crossfang Rush: присел, мечи крестом на груди, блик на скрещении
S.FangDash = 0.1 -- сам рывок
S.FangOpen = 0.44 -- герой уже стоит спиной к цели, и только тут крест раскрывается
S.FangPast = 2.5 -- на сколько стадов пролетает за цель
S.CometWind = 0.5 -- Comet Fang: присел до земли, над ним зажглись звёзды
S.CometUp, S.CometFall = 0.32, 0.17 -- взлетел, упал
S.CometHit = 0.96 -- удар: между взлётом и падением он висит в небе, и три клинка сходятся в один
S.CometBoom = 0.16 -- земля секунду терпит, потом кратер взрывается
S.Steep = -0.7 -- прицел смотрит вниз круче этого: удар идёт в шахту
S.WyrmWind = 0.75 -- Wyrmspire: закрутился с мечами у земли
S.WyrmTicks, S.WyrmStep = 6, 0.22
function S.wyrmAt(k) -- первый удар: взмах вверх, дальше режет ветер
	return (k - 1) * S.WyrmStep
end
S.WyrmRoar = 1.2 -- дракон вышел из верха смерча и ревёт
S.WyrmBite = 1.95 -- упал сквозь смерч пастью в землю
S.NineWind = 1.2 -- Ninefold Wrath: дух поднимается, шесть рук расходятся веером
S.NineTurn = { 1, 5, 3, 7, 0, 4, 2, 6 } -- в каком порядке ложатся разрезы: соседние не рядом
S.NineGap = 0.075
function S.nineAt(k)
	return (k - 1) * S.NineGap
end
S.NineLast = 1.3 -- все девять мечей сошлись над головой, замер, один удар
-- ВРЕМЯ СКИЛЛОВ TOLM. TollWind: замах, от нажатия. Остальное после замаха. У всех одна мысль: сначала тишина, потом звон
S.TollWind = { toll = 0.8, breath = 0.74, answer = 0.62, celest = 1.25 }
S.TollStomp = { toll = 0.5, breath = 0.5, answer = 0.36 } -- доля замаха, на которой он топнул
S.TollSpeed = 165 -- летящий полумесяц Azure Slash, стадов в секунду. Замах 0.8 это выпуск в записи (AzureClip.Release)
function S.tollFly(far)
	return far / S.TollSpeed
end
S.SunSpeed = 220 -- летящий шар Celestial Annihilation
function S.sunFly(far)
	return far / S.SunSpeed
end
S.HushT = 0.42 -- Afterglow: рывок кончился, герой стоит, и только теперь линия звенит
S.AnswerAt, S.AnswerLag = 0.75, 0.14 -- Still Blade: сколько он стоит в стойке до ответа, кольцо следом
-- ВРЕМЯ СКИЛЛОВ NEVA (после замаха). У всех одно: заморозила, миг тишины, лёд лопнул
S.RimeWind = { rime = 0.7, pillar = 0.72, waltz = 0.86, whiteout = 1.3 }
S.RimeSpeed = 78 -- летящий заряд, студов в секунду
S.PillarUp, S.PillarBreak = 0.26, 1.4
S.WaltzBreak = 1.2
S.SnowRing, S.SnowBreak = { 0.08, 0.34, 0.6 }, 2.1
-- ВРЕМЯ СКИЛЛОВ KORRAG (после замаха). Он тяжёлый: сначала вес, потом удар, потом земля догоняет
S.RuinWind = { breaker = 0.6, sunder = 0.9, uproot = 0.95, warpath = 1.15, reckon = 1 }
S.BreakHit = 0.24 -- за сколько добегает до удара плечом
S.ToothGap = 0.075 -- каменные зубы лезут друг за другом
S.WaveGap = 0.14 -- волна земли летит дальше
S.PathRow, S.PathEnd = { 0.55, 0.85, 1.15 }, 1.75 -- три взмаха и добивание
-- ПРОБУЖДЕНИЕ KORRAG (G), ролик владельца: 10 секунд, 240 кадров по 24. Секунды от нажатия, кадр ролика это секунда * 24
S.Rage = { eye = 0.9, roar = 1.5, burst = 2.05, shape = 2.5, armor = 2.75, proud = 3.35, lift = 5, held = 6.6, coil = 8.35, hit = 9, all = 11.4 } -- после удара ещё 2.4 секунды: столб, гейзеры, камни опадают (слово владельца: удар намного мощнее)
S.RageHit = S.Rage.hit - S.RuinWind.reckon -- то же после замаха: столько считает сервер
S.RageGap = 0.14 -- земля рвётся дальше
-- ВРЕМЯ СКИЛЛОВ RUKKO (секунды после замаха). Их видит клиент, по ним же бьёт сервер
S.FlipUp, S.FlipDown = 0.42, 0.16 -- сальто вверх, падение пяткой
S.WaveLag = 0.12 -- кольцо огня бежит позже удара
S.BurnStart, S.BurnTick, S.BurnFade = 0.35, 0.5, 0.45 -- пожар: первый тик после удара, шаг тиков, сколько гаснет после последнего
S.SpinUp, S.SpinTick = 0.5, 0.25 -- торнадо: раскрутка до первого удара, шаг ударов
S.SunGo, S.SunGap, S.SunFly = 0.3, 0.55, 0.42 -- первый фаербол, пауза между ними, полёт до земли
-- ВРЕМЯ СКИЛЛОВ BRANNOK (секунды после замаха)
S.PoolStart = 0.45 -- капли долетели и растеклись, лужа начинает жечь
S.CrawlIn, S.CrawlTick = 0.15, 0.25 -- растёкся в лужу, шаг ударов
S.LobGap, S.LobUp, S.LobFall = 0.11, 0.85, 0.5 -- пауза между кусками, полёт вверх, падение
S.ForgeWind = 2.75 -- от нажатия до удара молота (столько идёт начало катсцены)
S.SlagSwell = 0.25 -- ядро Slag Shot ушло в землю, она вздувается, потом взрыв и урон
function S.slagFly(dist) -- от выстрела до взрыва: полёт ядра и пузырь
	return 0.08 + dist / 62 + S.SlagSwell
end
-- ВРЕМЯ СКИЛЛОВ SELKA (секунды после замаха)
S.Cell = CELL
S.LiftUp, S.Crush = 0.5, 0.3 -- блоки взлетают, сжимаются в точку
S.NeedleAt, S.NeedleGap = 1.2, 0.045 -- первая игла в земле, шаг между иглами
S.NeedleSeal = S.NeedleAt + 13 * S.NeedleGap + 0.16 -- последний, большой удар
S.NeedlePush = S.NeedleSeal + 0.2 -- тяжесть наваливается второй раз и вдавливает меч по гарду (только вид)
S.NeedleShut = S.NeedleSeal + 0.55 -- щелчок ножен: удар закончен, всё рассыпается (только вид)
S.ShoalHold, S.ShoalFly = 1.2, 0.3 -- камни сбиваются в куб и сжимаются, куб падает
S.ShoalCrush = { 0.36, 0.56, 0.76, 0.95 } -- доли ShoalHold: когда ком смяло в куб и три рывка сжатия. На каждом клинок глубже входит в трость, последний и есть щелчок: куб падает сразу
-- Leaden Sky: замах, три удара неба, второй толчок после последнего и когда земля отпускает (два последних только вид)
S.LeadenWind, S.LeadenAt, S.LeadenPush, S.LeadenFree = 0.75, { 0, 0.5, 1.3 }, 0.2, 0.75
S.MoonWind = 0.95 -- от нажатия до первого шага (начало катсцены)
S.MoonStep = 0.62 -- шаг ритма: удары ног
S.MoonDraw, S.MoonCut, S.MoonSheath = 2.7, 3.45, 4.35 -- меч появился в поднятой руке, разрез, меч убран
S.MoonBack, S.MoonBackStep = 4.85, 0.5 -- пошёл обратно: первый шаг и ритм
S.MoonHit = 6.6 -- луна упала
-- Катсцена этого же удара (client/SelkaScene), секунды сюжета. На урон не влияет: сервер бьёт по S.Moon* выше
S.MoonShot = {
	-- блик, клинок вышел из ножен и пошёл взмах, разрез лопнул, стряхнул, лицо, щелчок ножен, конец ударных кадров щелчка, линия на небе, небо раскрылось
	glint = 0.8, cut = 1.45, slash = 1.52, flick = 1.85, face = 2.35, click = 3.05, free = 3.41, line = 3.95, open = 4.25,
	-- искра, пошёл, шаг, свет погас, удар и ударные кадры, взрыв, второй залп, лицо, корка лопнула
	star = 5.25, walk = 5.77, step = 0.47, dark = 7.65, hit = 8.05, boom = 8.33, again = 8.8, near = 9.2, burst = 9.58,
	-- выходит из света на камеру: пошёл, шаг, последний удар трости (всё, что висело, рухнуло), конец
	go = 9.88, stride = 0.56, crush = 12.16, len = 13.3,
	-- где он стоит до первой ходьбы, длина шага в первой и во второй
	from = -0.4, way = 1.7, way2 = 1.55,
}
-- ТРОСТЬ: { оторвалась от земли, встала, где (x, z в осях сцены), сила толчка гравитации, как высоко поднял }. Между строчками конец трости стоит намертво.
-- Каждый удар трости это толчок гравитации. Четвёртый в полной тишине: через 0.15 с падает планета. Последний роняет всё, что висит в воздухе
do
	local T = S.MoonShot
	-- первый шаг из стойки вдвое короче, и в конце задняя нога приставляется ещё на полшага
	local z1, z2 = T.from + T.way / 2, T.from + T.way * 4
	T.cane = {
		{ T.star + 0.1, T.star + 0.4, -1.5, T.from + 0.95, 0, 0.3 },
		{ T.walk + T.step * 0.1, T.walk + T.step, -1.5, z1 + 1, 0.5, 0.5 },
		{ T.walk + T.step * 2.05, T.walk + T.step * 3, -1.5, z1 + T.way * 2 + 1, 0.65, 0.55 },
		{ T.dark + 0.02, T.hit - 0.15, -1.45, z2 + 0.95, 0.8, 0.5 },
		{ T.go + T.stride * 0.1, T.go + T.stride, -1.5, z2 + T.way2 * 0.5 + 1, 0.8, 0.6 },
		{ T.go + T.stride * 2.05, T.go + T.stride * 3, -1.5, z2 + T.way2 * 2.5 + 1, 0.95, 0.65 },
		{ T.go + T.stride * 3.2, T.crush, -0.08, z2 + T.way2 * 3 + 1.05, 1.6, 0.42 },
	}
end
-- ЗАМЕДЛЕНИЕ: { миг сюжета, скорость }, между точками скорость меняется плавно, две точки в один миг дают рывок.
-- Меч выходит медленно, взмах почти стоит, разрез возвращает время рывком. Потом так же медленно ножны и рывок на щелчке
do
	local T = S.MoonShot
	T.pace = {
		{ 0, 1 }, { T.glint + 0.04, 1 }, { T.glint + 0.12, 0.4 }, { T.cut - 0.1, 0.4 }, { T.cut - 0.03, 0.08 }, { T.slash, 0.07 }, { T.slash, 1 },
		{ T.face - 0.1, 1 }, { T.face + 0.2, 0.32 }, { T.click - 0.14, 0.26 }, { T.click - 0.03, 0.17 }, { T.click, 0.17 }, { T.click, 1 },
		{ T.free, 1 }, { T.free + 0.04, 0.55 }, { T.free + 0.2, 0.6 }, { T.free + 0.35, 1 },
		-- взрыв: рывок, и ударный фронт проходит мимо героя в замедлении. То же на последнем ударе трости
		{ T.boom + 0.1, 1 }, { T.boom + 0.16, 0.5 }, { T.boom + 0.28, 0.55 }, { T.boom + 0.38, 1 },
		{ T.crush + 0.02, 1 }, { T.crush + 0.07, 0.7 }, { T.crush + 0.2, 0.8 }, { T.len, 1 },
	}
	-- clock[i]: какой миг сюжета через (i - 1) / 480 с после начала
	local clock, t, i = { 0 }, 0, 1
	while t < T.len do
		while T.pace[i + 1][1] <= t do
			i += 1
		end
		local a, b = T.pace[i], T.pace[i + 1]
		t = math.min(T.len, t + (a[2] + (b[2] - a[2]) * (t - a[1]) / (b[1] - a[1])) / 480)
		clock[#clock + 1] = t
	end
	-- секунды на экране -> секунды сюжета, и сколько вся сцена идёт на экране
	T.real = (#clock - 1) / 480
	function T.at(real)
		local k = math.clamp(real, 0, T.real) * 480
		local n = math.min(math.floor(k), #clock - 2)
		return clock[n + 1] + (clock[n + 2] - clock[n + 1]) * (k - n)
	end
end
S.Cell = require(script.Parent.Config).Cell -- сторона блока, нужна эффектам, где ходят настоящие блоки
-- ВРЕМЯ СКИЛЛОВ HODREK (секунды). QuakeWind: от нажатия до первого удара, остальное после него
S.QuakeWind = { airbreak = 0.95, seismic = 0.85, splitter = 1, maelstrom = 0.6, tremor = 0.95, tsunami = 0.9 }
S.PlantAt = 0.38 -- бисенто воткнулась в землю, а в Skybreaker он топнул (от нажатия)
-- SKYBREAKER: шар надулся на клинке и сорвался (OrbStart), летит far студов со средней скоростью OrbSpeed и разгоняется (OrbPush)
S.OrbStart, S.OrbSpeed, S.OrbPush = 0.16, 52, 1.7
S.SkyAgain = 0.2 -- после взрыва: второй толчок по земле (только вид)
-- когда шар прошёл долю пути q
function S.orbAt(far, q)
	return S.OrbStart + far / S.OrbSpeed * q ^ (1 / S.OrbPush)
end
-- SEISMIC DEVASTATION. Замах 0.85 (QuakeWind, был 0.6: владелец просил дольше), дальше от удара кулака: out сфера ушла, free герой свободен, speed летит, far дальше сама взрывается.
-- pulses: три волны после взрыва. at: когда пошла, radius докуда, speed как быстро бежит, lift на сколько поднимает землю, tilt наклон плит в градусах, gap на сколько расходятся, m доля урона волн
S.Seis = {
	out = 0.08, free = 0.45, speed = 145, far = 300, orb = 5.5, -- orb: радиус сферы
	pulses = {
		{ at = 0.3, radius = 100, speed = 125, lift = 4, tilt = { 8, 15 }, gap = { 0.5, 1.5 }, m = 0.2 },
		{ at = 0.7, radius = 150, speed = 145, lift = 8, tilt = { 15, 35 }, gap = { 2, 5 }, m = 0.3 },
		{ at = 1.15, radius = 210, speed = 175, lift = 15, tilt = { 25, 65 }, gap = { 5, 12 }, m = 0.5 },
	},
	calm = 3.2, -- через столько после взрыва земля успокоилась (было 5: владелец просил волны короче)
}
-- WORLD SPLITTER. Замах 1 с (QuakeWind), дальше от удара: speed бежит трещина, len докуда, reach где от героя клинок входит в землю, fall через сколько после трещины обваливается полоса,
-- free герой свободен, calm земля возвращается (только вид)
S.Split = { speed = 280, len = 220, reach = 9.5, fall = 0.45, free = 0.65, calm = 4.4 }
-- ОН ЖЕ НА ДЕЛЯНКЕ: настоящий разлом в блоках, в него можно прыгнуть (владелец, 2027-01-02: «чтобы он реально ломал столько»). Ряд за рядом, по блоку в ряду, и каждый ряд сервер выламывает целиком.
-- speed: трещина бежит медленнее, её видно. fall: ряд стоит надломленный столько секунд после трещины, потом рушится. calm: края успокоились
S.Chasm = { speed = 85, fall = 0.42, calm = 2.9 }
-- o.hole (rift в Balance): r половина ширины сверху, foot во сколько раз уже у дна, deep глубина от ног, high на сколько выше ног он режет стену впереди, far длина вперёд, len длина, когда бьёт себе под ноги
-- ax: куда идёт разлом по полу. d остаётся настоящим: по нему видно, стоит ли герой на целом
function S.chasm(out, origin, d, o)
	local H, ax = o.hole, flat(d)
	local down = d.Y < -0.8 -- тот же порог, что в S.stand
	local base = origin - Vector3.new(0, 3, 0)
	local from, L = down and -H.len / 2 or 3, down and H.len or H.far
	local n, hit, big = math.ceil(L / S.Cell), o.hitM or 3, o.fallM or 6
	table.insert(out, { a = base + ax * (down and 0 or S.Split.reach), r = o.punch or 7, t = 0, m = hit / (hit + big), strike = true, d = d, ax = ax, far = L })
	for i = 1, n do
		local s = from + (i - 0.5) * S.Cell
		-- у ног и у дальнего конца мельче: спуск ступенями
		local step = math.min(i - 1, down and n - i or 9)
		table.insert(out, { a = base + ax * (s - S.Cell / 2), b = base + ax * (s + S.Cell / 2), r = H.r, foot = H.foot, deep = H.deep - S.Cell * math.max(0, 2 - step), high = H.high,
			t = math.abs(s) / S.Chasm.speed + S.Chasm.fall, m = big / (hit + big) / n, chasm = i, d = d, ax = ax })
	end
	return out
end
-- середина блока внутри этого ряда разлома. Края рваные, но у сервера и у игрока одинаковые: неровность считается из места
function S.inChasm(p, sh)
	local v = p - sh.a
	local s, low = v:Dot(sh.ax), -v.Y
	if s < 0 or s >= (sh.b - sh.a).Magnitude or low > sh.deep or low < -sh.high then
		return false
	end
	local q = math.sin(math.floor(p.X + 0.5) * 12.99 + math.floor(p.Z + 0.5) * 78.23) * 43758.5
	local side = math.abs(v.X * sh.ax.Z - v.Z * sh.ax.X)
	return side <= sh.r * (1 - (1 - sh.foot) * math.clamp(low / sh.deep, 0, 1)) + (q - math.floor(q) - 0.5) * 3.5
end
-- MAELSTROM CROWN: крутит бисенто над головой, вокруг растёт торнадо и бьёт ровно, раз в MaelGap секунд. MaelUp: первый удар, MaelLast: от последнего ровного удара до большого
S.MaelUp, S.MaelGap, S.MaelLast = 0.4, 0.32, 0.6
S.MaelTurns = 11 -- сколько полных оборотов делает бисенто
S.MaelChop = 0.3 -- за сколько до большого удара клинок останавливается за спиной и идёт вверх
S.MaelCut = 0.066 -- сколько длится сам рубящий удар
function S.maelAt(k)
	return S.MaelUp + S.MaelGap * (k - 1)
end
-- на какой угол повёрнуто бисенто в момент u после замаха: разогналось, крутится ровно, остановилось клинком назад. 0: клинок смотрит вперёд
function S.maelSpin(u, n)
	local a, b, c = -0.4, 0.45, S.maelAt(n) -- разгон от a до b, тормозит от c до d
	local d = c + S.MaelLast - S.MaelChop
	local function ramp(x) -- путь за плавный разгон от 0 до 1
		x = math.clamp(x, 0, 1)
		return x ^ 3 - x ^ 4 / 2
	end
	local way = (b - a) * ramp((u - a) / (b - a)) + math.clamp(u - b, 0, c - b) + (d - c) * (0.5 - ramp((d - u) / (d - c)))
	local full = (b - a) / 2 + (c - b) + (d - c) / 2
	local start = -0.9 -- замах: клинок справа впереди
	return start + (math.pi - start + math.pi * 2 * S.MaelTurns) * way / full
end
-- DEEPQUAKE: три удара ногой. StompAt: когда бьёт каждый, StompRings и RingGap: сколько раз и как часто ещё бьёт кольцо, которое расходится от ноги
S.StompAt = { 0, 0.62, 1.42 } -- владелец просил быстрее (2026-12-24): от нажатия до последнего удара 2.4 с вместо 3.4
S.StompRings, S.RingGap = 2, 0.14
-- TWIN LEVIATHANS в мире, секунды после замаха. Катсцена идёт по своим часам (src/quake)
S.TsuBrace = 1.55 -- свёл кулаки, в них копится сила
S.TsuPunch = 2.4 -- развёл руки со всей силы: удар влево и вправо
S.TsuRise = 2.5 -- с двух сторон плавно встают волны. Сразу за ударом: пустой паузы нет
S.TsuSweep, S.TsuHit = 4.65, 5.7 -- волны дошли до края удара, волны столкнулись
-- когда случается последний удар долгого скилла (секунды после замаха): до этого герой стоит и неуязвим
S.Finale = { forge = 0, moonfall = S.MoonHit, tremor = S.StompAt[3], tsunami = S.TsuHit, reckon = S.RageHit + S.RageGap * 2 }
S.Hover = 6.5 -- на какой высоте висит Rukko в Three Suns

-- ВРЕМЯ СКИЛЛОВ BRAMBLE (секунды после замаха)
S.SeedFly = 0.4 -- семя рогатки летит до земли
S.PodFirst, S.PodStep, S.PodFly = 1.05, 0.22, 0.2 -- первый выстрел растения, шаг, полёт семени
S.Dive, S.RootStep, S.Bloom = 0.3, 0.16, 0.12 -- растение ныряет, корень растёт на треть, цветы на концах
S.CoreSpeed = 95 -- ядро Harbor Breaker, студов в секунду
S.PipGap, S.PipFaster, S.PipLast, S.PipSpeed = 0.16, 0.93, 0.22, 170 -- первая пауза очереди, во сколько раз короче каждая следующая, пауза перед последним, скорость семени

-- когда вылетает последнее, большое семя очереди (секунды после замаха). То же считает S.make, здесь для поз
function S.pipLast(n)
	return S.PipGap * (1 - S.PipFaster ^ (n - 1)) / (1 - S.PipFaster) + S.PipLast
end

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
	-- seen: пожар. Одна цель горит не чаще раза в gap секунд, даже если два пожара перекрылись
	local seen = tally.seen
	if seen and seen[key] and tally.now - seen[key] < tally.gap then
		return 0
	end
	local got = tally.got[key] or 0
	dmg = math.min(dmg, tally.cap - got)
	tally.got[key] = got + math.max(0, dmg)
	if seen and dmg > 0 then
		seen[key] = tally.now
	end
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

-- ЯРОСТЬ KORRAG: к обычному скиллу добавлены свои взрывы. Они идут в конце списка с пометкой fury и героя не держат.
-- way: step (ударная волна шагает дальше), blade (красные клинки рвутся из земли двумя расколами), meteor (вырванные глыбы падают горящими), nova (кольцо клинков, потом всё сразу)
S.FuryStep, S.FuryFall = 0.16, 0.55 -- шаг ударной волны, сколько падает глыба
-- mine: бьёт по породе. Последний взрыв Warpath там меньше, иначе он один стирал всю яму
function S.furious(kind, shapes, extra, mine)
	local s, n = shapes[1], #shapes
	local d = s.d
	if not d then
		return shapes
	end
	local f = Vector3.new(d.X, 0, d.Z)
	f = f.Magnitude > 0.12 and f.Unit or Vector3.new(0, 0, -1)
	local side = Vector3.new(-f.Z, 0, f.X)
	local steep = d.Y < -0.6
	local function add(way, at, r, t, m)
		table.insert(shapes, { a = at, r = r, t = t, m = extra * (m or 1), d = d, fury = #shapes - n + 1, way = way })
	end
	s.angry = true
	if kind == "breaker" then
		local last = shapes[n]
		for i = 1, 4 do
			local at = last.a + (steep and Vector3.new(0, -5 * i, 0) or d * last.r * 0.8 * i)
			add("step", at, last.r * (0.75 + 0.12 * i), last.t + S.FuryStep * i)
		end
	elseif kind == "sunder" then
		for i = 1, 3 do
			for q = -1, 1, 2 do
				local way = (f + side * q * 0.75).Unit
				local at = steep and s.a + (CFrame.Angles(0, i * 2.1 + q * 1.5, 0) * f) * s.r * 0.8 or s.a + way * (s.far * 0.28 * i)
				add("blade", at, s.r * 0.75, 0.22 + 0.15 * i + (q > 0 and 0.05 or 0), 0.7)
			end
		end
		local tail = shapes[n]
		add("nova", tail.a, s.r * 1.3, 0.85, 1.6)
	elseif kind == "uproot" then
		for i = 1, 8 do
			local u = (i * 0.618) % 1
			local at = steep and s.a + (CFrame.Angles(0, i * 2.4, 0) * f) * s.r * (0.4 + 0.5 * u) or s.a + f * (s.far * (0.35 + 0.75 * u)) + side * s.r * 0.9 * (((i * 0.382) % 1) * 2 - 1)
			add("meteor", at, s.r * (i % 3 == 0 and 0.75 or 0.55), 0.7 + 0.13 * i, 0.8)
		end
	elseif kind == "warpath" then
		local last = shapes[n]
		for i = 1, 6 do
			add("blade", last.a + (CFrame.Angles(0, i / 6 * math.pi * 2, 0) * f) * last.r * 0.85, last.r * 0.5, last.t + 0.25 + 0.08 * i, 0.7)
		end
		add("nova", last.a - Vector3.new(0, last.r * 0.15, 0), last.r * (mine and 0.8 or 1.35), last.t + 1.05, mine and 1.2 or 2.4)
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

-- торнадо тянет мелкого моба к центру: новая позиция или nil. Босса и крупных не тянет
function S.pull(shapes, m, boss)
	if m == boss or m.scale >= 1.6 then
		return nil
	end
	for _, sh in shapes do
		if sh.pull then
			local g = Vector3.new(sh.a.X - m.pos.X, 0, sh.a.Z - m.pos.Z)
			local d = g.Magnitude
			if d > 2.5 and d <= sh.r + 1.5 * m.scale then
				return m.pos + g.Unit * math.min(sh.pull, d - 2.5)
			end
		end
	end
	return nil
end

-- небо вжало мелкого моба в пол: сколько секунд он лежит, или nil. Босса и крупных не держит
function S.pin(shapes, m, boss)
	if m ~= boss and m.scale < 1.6 then
		for _, sh in shapes do
			if sh.pin and S.hits({ sh }, m.pos, 1.5 * m.scale, true) then
				return sh.pin
			end
		end
	end
	return nil
end

-- КРУГ ИЗ БЛОКОВ шириной n: сдвиги столбиков от середины { x, z }. 5 это квадрат без четырёх углов
function S.disc(n)
	local out, half = {}, n // 2
	for x = -half, half do
		for z = -half, half do
			if x * x + z * z <= (n / 2) ^ 2 then
				table.insert(out, { x, z })
			end
		end
	end
	return out
end

-- box: квадрат по блокам. Полуинтервал шириной в три блока накрывает ровно три середины, куда ни наведи. Вниз на один слой
local function inBox(p, sh)
	local d = p - sh.a
	return d.X > -sh.box and d.X <= sh.box and d.Z > -sh.box and d.Z <= sh.box and math.abs(d.Y) < CELL * 0.8
end

-- та же точка, но ровно над серединой своего блока. org: середина делянки, edge: на сколько блоков отойти от края, чтобы квадрат влез целиком
function S.middle(org, p, edge)
	local x, z = math.floor((p.X - org.X) / CELL + GRID / 2), math.floor((p.Z - org.Z) / CELL + GRID / 2)
	if x < 0 or z < 0 or x >= GRID or z >= GRID then
		return p
	end
	local at = function(i)
		return (math.clamp(i, edge, GRID - 1 - edge) - (GRID - 1) / 2) * CELL
	end
	return Vector3.new(org.X + at(x), p.Y, org.Z + at(z))
end

-- куда встанет квадрат, который летит за прицелом. sh.org: середина делянки, sh.home: где был первый удар (в данже их нет). from: где герой.
-- Пока прицел над первым квадратом, второй ложится точно в него: курсор проваливается в яму, и без этого квадрат уехал бы на блок вперёд
function S.square(sh, p, from)
	if not sh.org then
		return p
	end
	local d = p - sh.home
	if math.max(math.abs(d.X), math.abs(d.Z)) <= sh.box + 0.5 then
		return sh.home
	end
	local f = flat(p - from)
	return S.middle(sh.org, p + f * 0.4, math.floor(sh.box / CELL))
end

-- сдвинуть весь удар: так сервер ставит квадрат ровно по блокам
function S.shift(shapes, by)
	for _, sh in shapes do
		sh.a += by
		sh.b = sh.b and sh.b + by
	end
end

-- pad: запас на размер цели
function S.hits(shapes, p, pad, is2d)
	for _, sh in shapes do
		if sh.chasm then
			if S.inChasm(p, sh) then
				return true
			end
			continue
		end
		if sh.box and not is2d then
			if inBox(p, sh) then
				return true
			end
			continue
		end
		if sh.square then
			-- в данже нет блоков, но зона та же: квадрат на полу
			local d = p - sh.a
			if math.max(math.abs(d.X), math.abs(d.Z)) <= sh.box + pad then
				return true
			end
			continue
		end
		-- safe: круги света (Black Sky) или полоса a-b (Edge of the World), внутри которых не бьёт. Край отдан игроку: стоишь в свете, значит цел
		if sh.safe then
			local lit = false
			for _, q in sh.safe do
				if dist(p, q, true) <= q.r + 0.5 - pad then
					lit = true
					break
				end
			end
			if lit then
				continue
			end
		end
		if sh.high and not is2d and math.abs(p.Y - sh.a.Y) > sh.high then
			continue -- волна по земле: вглубь не бьёт
		end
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
		local r = Vector3.one * math.max(sh.r, sh.box or 0)
		for _, p in { sh.a, sh.b or sh.a } do
			lo = lo:Min(p - r)
			hi = hi:Max(p + r)
			if sh.chasm then
				lo, hi = lo:Min(p - Vector3.new(0, sh.deep, 0)), hi:Max(p + Vector3.new(0, sh.high, 0))
			end
		end
	end
	return lo, hi
end

return S
