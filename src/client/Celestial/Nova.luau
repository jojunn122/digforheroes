--!native
--!optimize 2
-- ОДИН ВЗРЫВ: вспышка, колючее ядро, лучи, купол сжатого воздуха, золотая плазма, одна ударная волна, угли и стекло. Ярость растёт 0.06 секунды и дальше только падает.
local Paint = require(script.Parent.Parent.Azure.Paint)
local Orb = require(script.Parent.Orb)
local Glass = require(script.Parent.Glass)
local Nova = { Life = 4 }
local N, pts, wid = Paint.N, Paint.pts, Paint.wid
local smooth, rnd, unit, line, bolt, stroke, ring, burst = Paint.smooth, Paint.rnd, Paint.unit, Paint.line, Paint.bolt, Paint.stroke, Paint.ring, Paint.burst
local vec, cross, dot = vector.create, vector.cross, vector.dot
local sin, cos, exp, floor, max, min, sqrt, pi = math.sin, math.cos, math.exp, math.floor, math.max, math.min, math.sqrt, math.pi
local TAU, UP = pi * 2, vec(0, 1, 0)
local R = 50 -- под такой радиус нарисован, до нужного сжимает Paint.zoom
local A, B = table.create(N, UP), table.create(N, UP)
local function V(q)
	return vec(q.X, q.Y, q.Z)
end
-- ground: стоит ли на земле. size: радиус купола
function Nova.new(at, ground, dir, now, size)
	return { at = at, ground = ground, dir = dir, t0 = now, size = size, seed = floor(math.abs(at.X * 7 + at.Z * 3 + now * 13)) % 997 }
end
function Nova.draw(e, now)
	local u = now - e.t0
	if u < 0 or u > Nova.Life then
		return
	end
	local seed, ground = e.seed, e.ground
	local c = V(e.at)
	Paint.zoom(c, e.size / R)
	local o = ground and c + UP * 4 or c
	local x, y, look = Orb.face(o)
	local low = ground and -0.02 or -1
	local zoom, look0 = e.size / R, c + (Paint.eye() - c) * (R / e.size) -- где камера в рисунке до сжатия
	-- лента, летящая прямо в камеру, превращается в плоскую полосу на весь экран: такие гасим
	local function aside(d)
		return 1 - smooth(0.25, 0.6, dot(d, look))
	end
	local axes = { vec(1, 0, 0), UP, vec(0, 0, 1) }
	burst(u, o, 220, 130, 44, seed + 1, 1.1, 0.34, ground and 0.05 or 1, "mote", axes)
	burst(u - 0.02, o, 170, 62, 20, seed + 9, 2.9, 0.19, ground and 0 or 1, "ember", axes)
	local function up(d)
		return d.y < low and unit(d - UP * (d.y - 0.04)) or d
	end
	-- стекло пространства: лопнуло вместе с миром, потом висит и тает
	if u > 0.04 and u < 3.2 then
		for i = 1, floor(46 * (0.35 + 0.65 * Paint.dense)) do
			local gone = 3.2 * (0.45 + 0.55 * rnd(i, 71))
			if u < gone then
				local a, h = rnd(i + seed, 72) * TAU, 0.05 + 0.9 * rnd(i + seed, 73)
				local d = vec(cos(a) * sqrt(1 - h * h), h, sin(a) * sqrt(1 - h * h))
				local far = (26 + 40 * rnd(i, 74)) * (1 - exp(-u * 5)) + u * 3
				Glass.one(i + seed, o + d * far - UP * (0.9 * u * u), (1.2 + 2.6 * rnd(i, 75) ^ 2), min(1, (gone - u) / (gone * 0.5)) * smooth(0.04, 0.12, u), now, nil)
			end
		end
	end
	if u > 1.9 then
		return Paint.zoom()
	end

	-- лучи: самые широкие полупрозрачные, в каждом белая жила
	local rays = smooth(0.006, 0.05, u) * (1 - smooth(0.14, 0.62, u))
	if rays > 0.01 then
		for i = 1, 15 do
			local a = i / 15 * TAU + (rnd(i + seed, 11) - 0.5) * 0.26
			local d = up(unit(x * cos(a) + y * sin(a) + look * (0.6 * (rnd(i + seed, 12) - 0.35))))
			local long = (46 + 62 * rnd(i + seed, 13)) * smooth(0, 0.07, u)
			local side = unit(cross(d, look))
			local w = (2.2 + 6.4 * rnd(i + seed, 14) ^ 2) * rays * aside(d)
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				local p, h = o + d * (2 + long * k), w * (0.06 + 1.1 * k) * min(1, (1 - k) * 4)
				A[q], B[q] = p - side * h, p + side * h
				pts[q], wid[q] = p, (0.3 + 0.4 * rnd(i, 15)) * rays * aside(d) * (1 - 0.7 * k)
			end
			Paint.lay("ray", A, B)
			line("sun")
			line("gold", 2)
		end
	end
	-- ядро: белая звезда
	local star = smooth(0, 0.05, u) * (1 - smooth(0.12, 0.62, u))
	if star > 0.01 then
		for i = 1, 80 do
			local a, h = rnd(i + seed, 21) * TAU, rnd(i + seed, 22) * 2 - 1
			local r = sqrt(1 - h * h)
			local d = up(x * (cos(a) * r) + y * (sin(a) * r) + look * (h * 0.6 + 0.35))
			local long = (8 + 20 * rnd(i, 23) ^ 2) * star
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				pts[q], wid[q] = o + d * (long * k), 4.6 * star * (1 - k) ^ 1.1
			end
			line(i % 4 == 0 and "gold" or i % 9 == 0 and "amber" or "sun")
		end
		for s = 1, 2 do -- длинный блик
			for q = 1, N do
				local k = (q - 1) / (N - 1) * 2 - 1
				pts[q], wid[q] = o + x * (k * 90 * star), (s == 1 and 0.9 or 0.4) * star * (1 - math.abs(k)) ^ 0.7
			end
			line(s == 1 and "gold" or "sun")
		end
	end
	-- КУПОЛ: край кистью с рваными мазками внутрь, по нему сеть разрядов. К 0.7 с рвётся
	local shell = smooth(0.02, 0.08, u) * (1 - smooth(0.24, 0.72, u))
	local r0 = R * (1 - exp(-u * 12)) + max(0, u - 0.3) * 20
	if shell > 0.01 then
		local overhead = ground and math.abs(look.y) > 0.7
		local rx = overhead and axes[1] or ground and unit(x - UP * x.y) or x
		local ry = overhead and axes[3] or ground and UP or y
		Orb.shell(c, rx, ry, r0, shell, seed, u)
		for i = 1, 60 do
			local a, h = rnd(i + seed, 31) * TAU, max(low, -0.99) + (0.95 - max(low, -0.99)) * rnd(i + seed, 32)
			local da, dh = (rnd(i, 33) - 0.5) * 1.5, (rnd(i, 34) - 0.5) * 0.8
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				local b = a + da * k + 0.06 * (rnd(i * 13 + q, 35) - 0.5)
				local g = math.clamp(h + dh * k + 0.05 * (rnd(i * 17 + q, 36) - 0.5), max(low, -0.99), 0.99)
				local r = sqrt(1 - g * g) * r0
				pts[q] = c + vec(cos(b) * r, g * r0, sin(b) * r)
				wid[q] = 0.2 * shell * (0.5 + rnd(i * 13 + q, 37)) * min(1, 6 * k, 6 * (1 - k))
			end
			line(i % 5 == 0 and "cyan" or i % 5 < 3 and "gold" or "sun")
		end
	end
	-- ПЛАЗМА рвётся наружу, концы закручиваются клубами
	local torn = smooth(0.03, 0.1, u) * (1 - smooth(0.2, 0.95, u)) ^ 1.5
	if torn > 0.01 then
		for i = 1, floor(210 * (0.42 + 0.58 * Paint.dense)) do
			local a, h = rnd(i + seed, 51) * TAU, low + (1 - low) * rnd(i + seed, 52) ^ 1.2
			local r = sqrt(max(0, 1 - h * h))
			local d = vec(cos(a) * r, h, sin(a) * r)
			local sx = unit(cross(d, math.abs(d.y) > 0.9 and vec(1, 0, 0) or UP))
			local sy = cross(d, sx)
			local r1, r2 = 3 + 38 * (1 - exp(-u * 2.8)), (17 + 27 * rnd(i, 53) ^ 1.6) * (1 - exp(-u * 9)) + u * 9
			local curl, big = (rnd(i, 54) - 0.5) * 7, 2 + 4.5 * rnd(i, 55)
			local w = (0.2 + 0.75 * rnd(i, 57) ^ 2) * torn * aside(d)
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				local hook = max(0, k - 0.5) * 2
				local b = hook * curl
				pts[q] = c + d * (r1 * 0.55 + max(0, r2 - r1 * 0.55) * min(1, k * 1.25) + big * sin(math.abs(b)) * 0.7) + sx * (big * (1 - cos(b)) * (curl > 0 and 1 or -1) + 1.4 * k * sin(k * 7 + i + u * 7)) + sy * (1.6 * k * cos(k * 6 + i * 2 - u * 6))
				wid[q] = w * sin(k * pi) ^ 0.8 * (1.25 - 0.7 * k) * (0.6 + 0.6 * rnd(i * 11 + q, 58))
			end
			local kind = i % 11
			line(kind < 4 and "sun" or kind < 7 and "gold" or "amber")
		end
	end
	-- КЛУБЫ огня: завитки по краю растущего облака, снаружи рыжие, внутри белые
	local boil = smooth(0.03, 0.12, u) * (1 - smooth(0.22, 0.72, u)) ^ 1.3
	if boil > 0.01 then
		for i = 1, floor(130 * (0.42 + 0.58 * Paint.dense)) do
			local a, h = rnd(i + seed, 81) * TAU, low + (1 - low) * rnd(i + seed, 82)
			local r = sqrt(max(0, 1 - h * h))
			local d = vec(cos(a) * r, h, sin(a) * r)
			local f = 0.3 + 0.7 * rnd(i, 83) ^ 0.6
			local mid = c + d * ((30 * (1 - exp(-u * 7)) + 5 * u) * f)
			local sx = unit(cross(d, look))
			local close = min(1, max(0, (vector.magnitude(look0 - mid) * zoom - 16) / 20)) -- рядом с камерой завитков нет
			local big = close * (2 + 3.6 * rnd(i, 84)) * (0.6 + 0.7 * u) * (1.2 - 0.4 * f)
			local way, a0 = i % 2 == 0 and 1 or -1, rnd(i, 85) * 2
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				local b = a0 + way * (2.3 * k + u * 2) -- язык пламени, а не колечко
				local rr = big * (1 - 0.45 * k)
				pts[q] = mid + sx * (cos(b) * rr) + d * (sin(b) * rr)
				wid[q] = big * 0.34 * boil * sin(k * pi) ^ 0.9 * (0.8 + 0.4 * rnd(i, 86))
			end
			line(f < 0.55 and "sun" or i % 3 == 0 and "gold" or "amber")
			if i % 2 == 0 then
				line(f < 0.55 and "gold" or "sun", 0.3)
			end
		end
	end
	-- сердце взрыва догорает маленькой звездой
	local rest = smooth(0.3, 0.6, u) * (1 - smooth(0.9, 1.85, u))
	if rest > 0.01 then
		for i = 1, 44 do
			local a = i / 44 * TAU + rnd(i, 76)
			local d = up(unit(x * cos(a) + y * sin(a) + look * 0.2))
			local long = (6 + 17 * rnd(i + floor(u * 14), 77) ^ 2) * rest
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				pts[q], wid[q] = o + d * (long * k), 0.9 * rest * (1 - k)
			end
			line(i % 3 == 0 and "gold" or "sun")
		end
	end
	-- молнии: сначала из центра золотые, потом синие остатки бегут по земле
	if u < 1.7 then
		for i = 1, 14 do
			local n = floor(u * 9 + rnd(i, 61))
			if rnd(n + i * 3 + seed, 62) < 0.95 - 0.5 * u then
				local a = (i + rnd(n + i, 63)) / 14 * TAU
				if u < 0.7 then
					local d = up(unit(x * cos(a) + y * sin(a)))
					bolt(u, o + d * (5 + r0 * 0.15), o + d * (r0 * (0.75 + 0.6 * rnd(n + i, 64)) + 5), i + seed, 0.1, 0.6 * (1 - u / 0.75), 3, 9, i % 4 == 0 and Orb.COLD or Orb.HOT)
				elseif ground and i % 2 == 0 then
					local b = a + 0.4 + 0.5 * rnd(n + i, 65)
					local q1, q2 = 12 + 32 * rnd(n + i, 66), 12 + 32 * rnd(n + i, 67)
					bolt(u, c + vec(cos(a) * q1, 1, sin(a) * q1), c + vec(cos(b) * q2, 1 + 4 * rnd(n, 68), sin(b) * q2), i + seed, 0.16, 0.26 * (1 - u / 1.75), 2, 9)
				end
			end
		end
	end
	-- одна ударная волна
	if u < 1.1 then
		local k = (1 - u / 1.1) * smooth(0, 0.05, u)
		local axis = ground and UP or V(e.dir)
		local r = 5 + 62 * (1 - exp(-u * 4.2)) -- дальше кольцо доходит до камеры и видно его грани
		ring(ground and c + UP or c, axis, r, 3.2, seed + 77, k, u * 0.4)
		ring(ground and c + UP * 2 or c, axis, r * 0.97, 1.3, seed + 131, k, -u * 0.3, "gold")
	end
	Paint.zoom()
end
return Nova
