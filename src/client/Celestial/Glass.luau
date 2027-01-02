--!native
--!optimize 2
-- СТЕКЛО ПРОСТРАНСТВА: неровные прозрачные осколки со светящейся кромкой. Пока шар держат, они плывут вокруг него, во взмахе тянутся за мечом, в выпуске разлетаются.
-- Место каждого осколка считается от времени, поэтому ничего не хранится и не копится.
local Paint = require(script.Parent.Parent.Azure.Paint)
local Glass = {}
local N, pts, wid = Paint.N, Paint.pts, Paint.wid
local rnd, unit, line = Paint.rnd, Paint.unit, Paint.line
local vec, cross = vector.create, vector.cross
local sin, cos, exp, floor, max, min, pi = math.sin, math.cos, math.exp, math.floor, math.max, math.min, math.pi
local TAU, UP = pi * 2, vec(0, 1, 0)
local A, B = table.create(N, UP), table.create(N, UP)

-- двадцать разных осколков: обход по кромке и верхний с нижним край для заливки
local MOLD = {}
for i = 1, 20 do
	local n = 3 + floor(rnd(i, 1) * 4)
	local thin = 0.45 + 0.55 * rnd(i, 2)
	local c = {}
	for k = 1, n do
		local a = (k + 0.55 * (rnd(i * 9 + k, 3) - 0.5)) / n * TAU
		local r = 0.6 + 0.4 * rnd(i * 9 + k, 4)
		c[k] = { cos(a) * r, sin(a) * r * thin }
	end
	local rim, lo, hi = {}, 9, -9
	for q = 1, N do
		local f = (q - 1) / (N - 1) * n
		local k = floor(f) % n
		local u = f - floor(f)
		local p, e = c[k + 1], c[(k + 1) % n + 1]
		rim[q] = { p[1] + (e[1] - p[1]) * u, p[2] + (e[2] - p[2]) * u }
	end
	for k = 1, n do
		lo, hi = min(lo, c[k][1]), max(hi, c[k][1])
	end
	local top, low = {}, {}
	for q = 1, N do
		local x = lo + (hi - lo) * (q - 1) / (N - 1) * 0.999 + 0.0005
		local a, b = -9, 9
		for k = 1, n do
			local p, e = c[k], c[k % n + 1]
			if (p[1] - x) * (e[1] - x) <= 0 and math.abs(p[1] - e[1]) > 1e-5 then
				local y = p[2] + (e[2] - p[2]) * (x - p[1]) / (e[1] - p[1])
				a, b = max(a, y), min(b, y)
			end
		end
		top[q], low[q] = { x, a < -8 and 0 or a }, { x, b > 8 and 0 or b }
	end
	MOLD[i] = { rim = rim, top = top, low = low }
end

-- один осколок: at центр, size, k видимость, pull: вектор, вдоль которого он вытянут
function Glass.one(i, at, size, k, now, pull)
	local m = MOLD[i % 20 + 1]
	local near = vector.magnitude(Paint.eye() - at) -- у самой камеры осколок мельче: экран он не закроет
	size *= min(1, max(0.08, (near - 4) / 16))
	local s = 0.5 + 1.1 * rnd(i, 11)
	local a, b = now * s + i * 1.7, now * s * 0.7 + i * 2.9
	local x = vec(cos(a) * cos(b), sin(b), sin(a) * cos(b))
	local y = unit(cross(x, vec(sin(i * 3.1), cos(i * 1.3), 0.4)))
	local function spot(p)
		local v = x * (p[1] * size) + y * (p[2] * size)
		if pull then
			v += pull * vector.dot(v, pull)
		end
		return at + v
	end
	for q = 1, N do
		A[q], B[q] = spot(m.top[q]), spot(m.low[q])
	end
	if k > 0.3 then
		Paint.lay("pane", A, B)
	end
	for q = 1, N do
		pts[q] = spot(m.rim[q])
		wid[q] = (0.02 + 0.03 * size) * k * (0.6 + 0.6 * rnd(i * 5 + q, 12))
	end
	line(i % 5 == 0 and "gold" or "rim")
	-- толщина: вторая кромка чуть сзади
	local deep = cross(x, y) * (size * 0.09)
	for q = 1, N do
		pts[q] += deep
		wid[q] *= 0.45
	end
	line(i % 5 == 0 and "amber" or "rim")
end

-- ПОКА ДЕРЖИТ: o центр шара, r его радиус, k сколько проявилось, go: куда и как сильно тянет взмах
function Glass.orbit(o, r, k, now, seed, go)
	local pull = go and vector.magnitude(go) > 0.05 and go or nil
	for i = 1, floor(58 * (0.45 + 0.55 * Paint.dense)) do
		local born = rnd(i + seed, 21) * 0.7
		local e = min(1, max(0, (k - born) / 0.3))
		if e > 0 then
			Glass.one(i, Glass.place(i, o, r, now, seed) + (pull and pull * (r * (0.5 + rnd(i, 22))) or UP * 0), (0.35 + 1.15 * rnd(i, 23) ^ 2) * (0.5 + 0.12 * r), e, now, pull)
		end
	end
end
function Glass.place(i, o, r, now, seed)
	local a = rnd(i + seed, 24) * TAU + now * (0.12 + 0.3 * rnd(i, 25))
	local h = rnd(i + seed, 26) * 1.7 - 0.75
	local far = r * (1.7 + 3.1 * rnd(i + seed, 27)) + 1.5
	return o + vec(cos(a) * far, h * r * 1.9, sin(a) * far)
end
-- ПОСЛЕ ВЫПУСКА: разлетаются от точки o, тормозят и медленно тают. dir: куда ушёл выстрел, часть летит навстречу
function Glass.burst(u, o, r, now, seed, dir, life)
	if u < 0 or u > life then
		return
	end
	for i = 1, floor(58 * (0.45 + 0.55 * Paint.dense)) do
		local gone = life * (0.55 + 0.45 * rnd(i, 31))
		if u < gone then
			local at = Glass.place(i, o, r, now, seed)
			local v = unit(at - o) * (10 + 22 * rnd(i, 32)) + dir * ((i % 3 == 0 and -14 or 20) * rnd(i, 33))
			local e = (1 - exp(-u * 3)) / 3
			at += v * e + UP * (1.2 * u * (rnd(i, 34) - 0.6) * u)
			Glass.one(i, at, (0.35 + 1.15 * rnd(i, 23) ^ 2) * (0.5 + 0.12 * r), min(1, (gone - u) / (gone * 0.5)), now, nil)
		end
	end
end
return Glass
