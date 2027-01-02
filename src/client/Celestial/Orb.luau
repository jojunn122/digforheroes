--!native
--!optimize 2
-- ШАР ЭНЕРГИИ и всё, что он делает с миром, пока герой его держит: слои шара, воронка туч, молнии, жар под ногами, золотая спираль разворота.
-- Один цельный шар: растут и текут потоки внутри, сам он не мигает и не пульсирует.
local Paint = require(script.Parent.Parent.Azure.Paint)
local Orb = {}
local N, pts, wid = Paint.N, Paint.pts, Paint.wid
local smooth, rnd, unit, line, flat, bolt, tongue, stroke = Paint.smooth, Paint.rnd, Paint.unit, Paint.line, Paint.flat, Paint.bolt, Paint.tongue, Paint.stroke
local vec, cross, mag = vector.create, vector.cross, vector.magnitude
local sin, cos, exp, floor, max, min, sqrt, pi = math.sin, math.cos, math.exp, math.floor, math.max, math.min, math.sqrt, math.pi
local TAU, UP = pi * 2, vec(0, 1, 0)
local HOT, COLD = { "halo", "gold", "sun", "gold" }, { "glow", "blue", "core", "cyan" }
Orb.HOT, Orb.COLD = HOT, COLD
local A, B = table.create(N, UP), table.create(N, UP)

-- две оси поперёк взгляда: на них рисуем круглое
local function face(o)
	local look = unit(Paint.eye() - o)
	local x = unit(cross(math.abs(look.y) > 0.95 and vec(1, 0, 0) or UP, look))
	return x, cross(look, x), look
end
Orb.face = face
local function disc(ink, o, x, r)
	for q = 1, N do
		local k = (q - 1) / (N - 1) * 2 - 1
		pts[q], wid[q] = o + x * (k * r), r * sqrt(max(0, 1 - k * k))
	end
	line(ink)
end
Orb.disc = disc
-- ОБОЛОЧКА: кольцо сжатого воздуха кистью, внутрь торчат рваные мазки. Так она видна, но сквозь неё видно всё
function Orb.shell(o, x, y, r, k, seed, turn)
	if k < 0.02 then
		return
	end
	for i = 1, 15 do
		local off = (rnd(seed + i, 2) - 0.35) * 0.07
		stroke("air", o, x, y, r * (1 + off), rnd(seed + i, 1) * TAU + turn * (0.5 + rnd(i, 5)), 1 + 2 * rnd(seed + i, 3), r * k * (0.012 + 0.05 * rnd(seed + i, 4) ^ 2))
	end
	for i = 1, floor(64 * (0.4 + 0.6 * Paint.dense)) do
		local a = (i + rnd(seed + i, 6)) / 64 * TAU + turn * 0.15
		local d = x * cos(a) + y * sin(a)
		local long = r * (0.07 + 0.24 * rnd(seed + i, 7) ^ 2)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			pts[q], wid[q] = o + d * (r * 1.01 - long * u), r * 0.035 * k * (1 - u) ^ 1.2
		end
		line("air")
	end
end

-- o: центр, r: радиус плазмы, sh: радиус оболочки, k: насколько виден, p: ярость потоков 0..1
function Orb.draw(o, r, sh, k, p, now, seed)
	if k < 0.02 or r < 0.05 then
		return
	end
	local x, y, look = face(o)
	-- турбулентные потоки: каждый бежит по своему кругу со своей скоростью
	for i = 1, floor(76 * (0.45 + 0.55 * Paint.dense)) do
		local u1 = unit(vec(rnd(i + seed, 1) - 0.5, rnd(i + seed, 2) - 0.5, rnd(i + seed, 3) - 0.5))
		local u2 = unit(cross(u1, math.abs(u1.y) > 0.9 and vec(1, 0, 0) or UP))
		local u3 = cross(u1, u2)
		local f = 0.45 + 0.6 * rnd(i, 4)
		local pick = rnd(i, 5)
		local ink = f < 0.72 and (pick < 0.6 and "sun" or "gold") or pick < 0.42 and "gold" or pick < 0.72 and "amber" or pick < 0.9 and "sun" or "void"
		local a0 = rnd(i, 6) * TAU + now * (3 + 6 * rnd(i, 7)) * (i % 2 == 0 and 1 or -1)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = a0 + (0.7 + 1.5 * rnd(i, 8)) * u
			local rr = r * f * (1 + 0.13 * sin(a * 3 + now * 7 + i) * p)
			pts[q] = o + (u2 * cos(a) + u3 * sin(a)) * rr + u1 * (r * 0.22 * (rnd(i, 9) - 0.5) + 0.06 * r * sin(u * 9 + now * 11 + i))
			wid[q] = r * (0.022 + 0.1 * rnd(i, 10) ^ 2) * k * sin(u * pi) ^ 0.7
		end
		line(ink)
	end
	-- протуберанцы: рвутся с поверхности и закручиваются
	for i = 1, floor(46 * (0.5 + 0.5 * Paint.dense)) do
		local life = 0.3 + 0.35 * rnd(i, 11)
		local ph = (now / life + rnd(i, 12)) % 1
		local a = (rnd(i + floor(now / life + rnd(i, 12)) * 7, 13)) * TAU
		local d = x * cos(a) + y * sin(a) + look * (0.5 * (rnd(i, 14) - 0.3))
		local s = x * -sin(a) + y * cos(a)
		local long = r * (0.35 + 0.65 * rnd(i, 15) ^ 2) * (0.4 + 0.6 * p) * sin(ph * pi)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			pts[q] = o + d * (r * 0.72 + long * u) + s * (long * 0.55 * u * u * (i % 2 == 0 and 1 or -1))
			wid[q] = r * (0.05 + 0.09 * rnd(i, 16)) * k * sin(ph * pi) * (1 - u) ^ 0.8
		end
		line(i % 4 == 0 and "amber" or i % 4 == 1 and "sun" or "gold")
	end
	-- ядро: ослепительно белое, с золотым краем
	disc("gold", o, x, r * 0.54 * k)
	for i = 1, 26 do
		local a = i / 26 * TAU + now * 0.7
		local d = x * cos(a) + y * sin(a)
		local long = r * (0.55 + 0.5 * rnd(i + floor(now * 16), 17))
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			pts[q], wid[q] = o + d * (long * u), r * 0.13 * k * (1 - u) ^ 0.9
		end
		line("sun")
	end
	disc("sun", o + look * (r * 0.5), x, r * 0.37 * k)
	-- сеть разрядов по поверхности
	for i = 1, 3 + floor(5 * p) do
		local n = floor(now * 13 + rnd(i, 21))
		local a = rnd(n + i * 3, 22) * TAU
		local b = a + 0.6 + 1.2 * rnd(n + i, 23)
		local out = i % 3 == 0 and 1.7 or 1.02
		bolt(now, o + (x * cos(a) + y * sin(a)) * (r * 0.9) + look * (r * 0.3), o + (x * cos(b) + y * sin(b)) * (r * out) + look * (r * 0.3), i + seed, 0.16, r * 0.024 * k, 2, 13, i % 2 == 0 and COLD or HOT)
	end
	-- лучи света
	for i = 1, 13 do
		local a = i / 13 * TAU + (rnd(i + seed, 31) - 0.5) * 0.35 + now * 0.05
		local d = unit(x * cos(a) + y * sin(a))
		local long = r * (1.8 + 2.6 * rnd(i + seed, 32)) * (0.85 + 0.15 * sin(now * (4 + 3 * rnd(i, 33)) + i))
		local side = unit(cross(d, look))
		local w = r * (0.05 + 0.24 * rnd(i, 34) ^ 2) * k * (0.35 + 0.65 * p)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local at, h = o + d * (r * 0.3 + long * u), w * (1 - u) ^ 0.8
			A[q], B[q] = at - side * h, at + side * h
		end
		Paint.lay("ray", A, B)
	end
	for s = 1, 2 do -- длинный блик поперёк
		for q = 1, N do
			local u = (q - 1) / (N - 1) * 2 - 1
			pts[q], wid[q] = o + x * (u * r * (s == 1 and 5.5 or 3.4)), r * (s == 1 and 0.022 or 0.05) * k * (1 - math.abs(u)) ^ 0.8
		end
		line(s == 1 and "gold" or "sun")
	end
	Orb.shell(o, x, y, sh, k * smooth(1.15, 1.5, sh / r), seed, now * 0.4)
end

-- пыль и крошка втягиваются в ядро по спирали
function Orb.pull(o, r, k, now)
	for i = 1, floor(90 * Paint.dense) do
		local f = (now * (0.9 + 0.5 * rnd(i, 43)) + rnd(i, 41)) % 1
		local a, h = rnd(i, 42) * TAU + f * 2.4, rnd(i, 44) * 1.5 - 0.9
		local far = r * (1 + 3.4 * (1 - f) ^ 1.5)
		local d = unit(vec(cos(a), h, sin(a)))
		local go = unit(d * -1 + vec(-sin(a), 0, cos(a)) * 0.6)
		local at = o + d * far
		pts[1], pts[2], wid[1], wid[2] = at, at + go * (0.35 + r * 0.16), 0.05 * k * sin(f * pi), 0.015
		Paint.dot(i % 3 == 0 and "spark" or "mote")
	end
end

-- ВОРОНКА ТУЧ над мечом: медленный тяжёлый слой, быстрый и сама воронка. eyeAt: куда она стянута
function Orb.storm(eyeAt, k, now, size, seed)
	if k < 0.02 then
		return
	end
	local x, z = vec(1, 0, 0), vec(0, 0, 1)
	for i = 1, floor(96 * (0.45 + 0.55 * Paint.dense)) do
		local layer = i % 3
		local f = layer == 0 and 0.62 + 0.5 * rnd(i, 1) or layer == 1 and 0.34 + 0.4 * rnd(i, 1) or 0.08 + 0.24 * rnd(i, 1)
		local speed = layer == 0 and 0.35 or layer == 1 and 0.9 or 2.2
		local a0 = rnd(i, 2) * TAU + now * speed
		local long = 0.7 + 1.5 * rnd(i, 3)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = a0 + long * u
			local r = size * f * (1 - 0.22 * u) -- закручиваются внутрь
			pts[q] = eyeAt + (x * cos(a) + z * sin(a)) * r + UP * (size * (0.1 + 0.32 * f ^ 1.5) + sin(a * 2 + i) * size * 0.02)
			wid[q] = size * (layer == 2 and 0.006 + 0.03 * rnd(i, 4) or 0.018 + 0.06 * rnd(i, 4)) * k * sin(u * pi) ^ 0.7 * (0.5 + 0.7 * f)
		end
		line(rnd(i, 5) < (layer == 2 and 0.5 or 0.16) and "air" or "storm")
	end
	-- дальний ярус: тучи уходят к горизонту, поэтому их видно и с земли, а не только из прыжка
	for i = 1, floor(84 * (0.45 + 0.55 * Paint.dense)) do
		local f = 1.1 + 2.1 * rnd(i, 21)
		local a0 = rnd(i, 22) * TAU + now * (0.9 / f)
		local long = (0.5 + 0.8 * rnd(i, 23)) * (1.5 / f + 0.3)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = a0 + long * u
			local r = size * f * (1 - 0.16 * u)
			pts[q] = eyeAt + (x * cos(a) + z * sin(a)) * r + UP * (size * (0.05 + 0.08 * f + 0.1 * rnd(i, 24)) + sin(a * 3 + i) * size * 0.03)
			wid[q] = size * (0.045 + 0.11 * rnd(i, 25)) * k * sin(u * pi) ^ 0.7
		end
		line("storm")
		if i % 3 == 0 then -- подсвеченный край
			line(i % 2 == 0 and "air" or "halo", 0.3)
		end
	end
	for i = 1, 3 do -- зарницы вдали
		local n = floor(now * 6 + rnd(i, 26))
		if rnd(n + i * 9 + seed, 27) < 0.6 then
			local a = rnd(n + i, 28) * TAU
			local r = size * (1.3 + 1.2 * rnd(n + i, 29))
			local top = eyeAt + (x * cos(a) + z * sin(a)) * r + UP * (size * 0.36)
			bolt(now, top, top + vec(size * 0.3 * (rnd(n, 30) - 0.5), -size * (0.3 + 0.35 * rnd(n + i, 31)), size * 0.3 * (rnd(n, 32) - 0.5)), i + seed, 0.16, 0.24 * k, 3, 9, i % 2 == 0 and COLD or HOT)
		end
	end
	for i = 1, 4 do -- вспышки внутри туч
		local n = floor(now * 7 + rnd(i, 6))
		if rnd(n + i * 5 + seed, 7) < 0.55 then
			local a = rnd(n + i, 8) * TAU
			local b = a + 0.5 + rnd(n + i, 9)
			local r = size * (0.3 + 0.5 * rnd(n + i, 10))
			bolt(now, eyeAt + (x * cos(a) + z * sin(a)) * r + UP * (size * 0.22), eyeAt + (x * cos(b) + z * sin(b)) * (r * 0.8) + UP * (size * 0.16), i + seed, 0.16, 0.1 * k, 2, 9, i % 2 == 0 and COLD or HOT)
		end
	end
end
-- молнии сходятся из туч к острию и бьют с него в землю
function Orb.strikes(tip, feet, k, now, size, seed)
	for i = 1, 7 do
		local n = floor(now * 8 + rnd(i, 51))
		if rnd(n + i * 7 + seed, 52) < 0.35 + 0.5 * k then
			local a = (i + rnd(n + i, 53)) / 7 * TAU
			local far = size * (0.3 + 0.45 * rnd(n + i, 54))
			local down = i % 3 == 0
			local to = down and feet + vec(cos(a) * far * 0.6, 0.1, sin(a) * far * 0.6) or tip + vec(cos(a) * far, size * (0.18 + 0.22 * rnd(n, 55)), sin(a) * far)
			bolt(now, to, tip, i + seed, 0.1, (down and 0.1 or 0.15) * k, 3, 8, i % 2 == 0 and COLD or HOT)
		end
	end
end
-- жар в трещинах под ногами и столб воздуха вокруг героя
function Orb.heat(feet, k, now, seed)
	for i = 1, 13 do
		local a = (i + 0.7 * (rnd(i + seed, 61) - 0.5)) / 13 * TAU
		local long = (2.4 + 4.6 * rnd(i + seed, 62)) * k
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local b = a + (rnd(i * 13 + q, 63) - 0.5) * 0.5 * min(1, u * 3)
			pts[q], wid[q] = feet + vec(cos(b), 0, sin(b)) * (0.7 + long * u), (0.05 + 0.07 * rnd(i * 7 + q, 64)) * k * (1 - u) ^ 0.7
		end
		flat("halo", 5, UP, 0.05)
		flat("amber", 1, UP, 0.07)
		flat("gold", 0.35, UP, 0.09)
	end
	for i = 1, floor(26 * Paint.dense) do
		local g = rnd(i, 65) * TAU
		tongue(now, function()
			return feet + vec(cos(g) * 1.5, 0.2 + 2.6 * rnd(i, 66), sin(g) * 1.5)
		end, i + seed, 0.4 + 0.35 * rnd(i, 67), vec(cos(g) * 1.6, 5 + 4 * rnd(i, 68), sin(g) * 1.6), 1.1, 0.2 * k, 1, i % 5 == 0 and "void" or i % 5 < 3 and "air" or "amber", nil)
	end
end
-- ЗОЛОТАЯ СПИРАЛЬ вокруг тела в развороте. yaw: куда повёрнут корпус
function Orb.spiral(hub, yaw, k, now, seed)
	for i = 1, floor(30 * (0.5 + 0.5 * Paint.dense)) do
		local r = 4.2 + 5 * rnd(i + seed, 71)
		local a0 = yaw + 0.9 * (rnd(i, 72) - 0.5)
		local long = 1 + 1.8 * rnd(i, 73)
		local h = i % 4 == 0 and 2.6 + 1.6 * rnd(i, 74) or -2.6 + 1.7 * rnd(i, 74) -- лицо и грудь не закрываем
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = a0 - long * u
			pts[q] = hub + vec(cos(a) * r * (1 + 0.25 * u), h + 1.6 * u * (rnd(i, 75) - 0.3), sin(a) * r * (1 + 0.25 * u))
			wid[q] = (0.03 + 0.24 * rnd(i, 76) ^ 2) * k * (1 - u) ^ 0.7 * min(1, u * 9 + 0.2)
		end
		local pick = i % 7
		line(pick < 2 and "gold" or pick < 4 and "amber" or pick == 4 and "sun" or pick == 5 and "air" or "void")
	end
end
-- след шара: at(назад на столько секунд) даёт, где он был
function Orb.wake(at, r, k, seed)
	local x = {}
	for q = 1, N do
		x[q] = at((q - 1) / (N - 1) * 0.2)
	end
	if mag(x[1] - x[N]) < 1 then
		return
	end
	for i = 1, floor(44 * (0.5 + 0.5 * Paint.dense)) do
		local d = unit(vec(rnd(i + seed, 81) - 0.5, rnd(i + seed, 82) - 0.5, rnd(i + seed, 83) - 0.5)) * (r * 0.9 * rnd(i, 84) ^ 0.6)
		local cut = 0.5 + 0.5 * rnd(i, 85)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local f = u * cut * (N - 1)
			local j = min(floor(f), N - 2)
			pts[q] = x[j + 1] + (x[j + 2] - x[j + 1]) * (f - j) + d * (1 - 0.55 * u)
			wid[q] = r * (0.02 + 0.13 * rnd(i, 86) ^ 2) * k * (1 - u) ^ 0.9
		end
		local pick = i % 8
		line(pick < 3 and "gold" or pick < 5 and "sun" or pick < 7 and "amber" or "void")
	end
end
-- линии скорости: лучи от краёв кадра к центру. Только у того, кто бьёт
function Orb.rush(o, r, k, now, seed)
	local x, y = face(o)
	local n = floor(now * 15)
	for i = 1, 26 do
		local a = (i + rnd(n + i, 91)) / 26 * TAU
		local d = x * cos(a) + y * sin(a)
		local from = r * (4.2 + 3 * rnd(n + i, 92))
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			pts[q], wid[q] = o + d * (from + r * 5 * u), r * 0.02 * k * u
		end
		line("air")
	end
end
return Orb
