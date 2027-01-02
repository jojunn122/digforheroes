--!native
--!optimize 2
-- КИСТЬ. Приёмы, которыми нарисована вся энергия Azure Slash (Tolm, Q): молния, язык, мазок, кольцо, искры. Чистая математика от времени, без деталей Roblox.
-- Лента сужается до нуля, поэтому ничего не мигает. Координаты мировые. Цвет несёт сама деталь, а не вершины.
local Paint = { N = 12, dense = 1 }
local N = Paint.N
local vec, cross, mag = vector.create, vector.cross, vector.magnitude
local sin, cos, clamp, exp, floor, max, min, sqrt, pi = math.sin, math.cos, math.clamp, math.exp, math.floor, math.max, math.min, math.sqrt, math.pi
local TAU, UP = pi * 2, vec(0, 1, 0)
local eye, put, sheet = UP, nil, nil
local pts, wid, B = table.create(N, UP), table.create(N, 0), table.create(N, 0)
-- краски: цвет, сколько лент сразу, сдвиг к камере (светлое поверх тёмного), прозрачность, точек в ленте, матовая
Paint.Ink = {
	core = { "E6FFFF", 480, 0.10 }, cyan = { "62E8FF", 480, 0.05 }, blue = { "009DFF", 480, 0 }, deep = { "0048D9", 240, -0.03 },
	dark = { "06142D", 120, -0.02, 0, nil, true }, void = { "02060D", 240, 0.02, 0, nil, true }, glow = { "1A8CFF", 240, -0.3, 0.8 }, air = { "CFE9F5", 240, 0, 0.62 },
	beam = { "4FC4FF", 60, 0, 0.42 }, spark = { "9AEBFF", 720, 0, 0, 2 }, ember = { "FF8A3C", 180, 0, 0, 2 },
	-- золото Celestial Annihilation
	sun = { "FFFFF2", 600, 0.14 }, gold = { "FFDA8C", 600, 0.07 }, amber = { "FF9A3A", 360, 0 }, mote = { "FFE2A0", 720, 0, 0, 2 },
	halo = { "FFC24A", 120, -0.3, 0.84 }, ray = { "FFE9AE", 120, 0.01, 0.5 }, rim = { "DCEEFF", 360, 0.05, 0.3 }, pane = { "A9CCF2", 120, 0, 0.84 }, storm = { "1C2836", 240, -0.4, 0.28, nil, true },
}
Paint.pts, Paint.wid = pts, wid

local function smooth(a, c, x)
	local k = clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
local function rnd(i, k)
	local v = sin(i * 127.1 + k * 311.7) * 43758.5453
	return v - floor(v)
end
local function unit(v)
	local m = mag(v)
	return m > 1e-6 and v / m or UP
end
local function curl(q, t, f)
	local x, y, z = q.x * f, q.y * f, q.z * f
	return vec(sin(y * 1.7 + t * 2.3 + sin(z * 1.3 + t)) + 0.3 * sin(y * 3.7 - t * 3.1 + x), sin(z * 1.9 - t * 1.9 + sin(x * 1.5 - t * 1.3)) + 0.3 * sin(x * 3.9 + t * 2.7 + z), sin(x * 1.8 + t * 2.1 + sin(y * 1.1 + t * 0.7)) + 0.3 * sin(z * 3.5 - t * 2.5 + y))
end
local function line(batch, w) -- рисует pts с шириной wid * w
	if w and w ~= 1 then
		for k = 1, N do
			B[k] = wid[k] * w
		end
		put(batch, pts, B)
	else
		put(batch, pts, wid)
	end
end
-- лента лежит на поверхности с нормалью n, приподнята на lift
local function flat(batch, w, n, lift)
	local side = vec(1, 0, 0)
	local a, c = table.create(N, UP), table.create(N, UP)
	for k = 1, N do
		local s = cross(pts[min(k + 1, N)] - pts[max(k - 1, 1)], n)
		if mag(s) > 1e-5 then
			side = unit(s)
		end
		local q = pts[k] + n * lift
		a[k], c[k] = q - side * (wid[k] * w), q + side * (wid[k] * w)
	end
	sheet(batch, a, c)
end

-- МОЛНИЯ. Угловатый канал, ветки и дочерние веточки; каждую 1/12 секунды новая, гаснет сужением
-- ink: { зарево, канал, сердцевина, веточки }
local COLD = { "glow", "blue", "core", "cyan" }
local function bolt(t, a, c, seed, amp, width, forks, rate, ink)
	ink = ink or COLD
	local beat = t * (rate or 12) + rnd(seed, 1)
	local n = floor(beat)
	local age = beat - n
	local id = seed * 7.3 + n * 3.1
	local k0 = (1 - age) ^ 0.7
	local d = c - a
	local long = mag(d)
	if long < 1e-3 then
		return
	end
	local x = unit(cross(d, math.abs(d.y) > long * 0.8 and vec(1, 0, 0) or UP))
	local y = cross(d, x) / long
	amp *= long
	local path = table.create(N, UP)
	for k = 1, N do
		local u = (k - 1) / (N - 1)
		local e = min(1, 4 * u, 4 * (1 - u))
		local big = sin(u * 5 + rnd(id, 2) * TAU) * 0.5
		path[k] = a + d * (u + (rnd(id + k, 3) - 0.5) * 0.07 * e) + x * (amp * e * (rnd(id + k, 4) * 2 - 1 + big)) + y * (amp * e * (rnd(id + k, 5) * 2 - 1))
		wid[k] = width * k0 * (0.45 + 0.9 * rnd(id + k, 6)) * (0.35 + 0.65 * min(1, 6 * u + 0.2, 5 * (1 - u) + 0.1))
	end
	for k = 1, N do
		pts[k] = path[k]
	end
	line(ink[1], 6)
	line(ink[2], 2.3)
	line(ink[3])
	for j = 1, forks do
		local from = 2 + floor(rnd(id + j, 7) * (N - 4))
		local o = path[from]
		local go = unit(d) * (0.5 + rnd(id + j, 8)) + x * (rnd(id + j, 9) * 2.6 - 1.3) + y * (rnd(id + j, 10) * 2.6 - 1.3)
		local l = long * (0.14 + 0.24 * rnd(id + j, 11))
		go = unit(go) * l
		for k = 1, N do
			local u = (k - 1) / (N - 1)
			pts[k] = o + go * u + x * (l * 0.16 * min(1, u * 5) * (rnd(id + k + j * 13, 12) * 2 - 1)) + y * (l * 0.16 * min(1, u * 5) * (rnd(id + k + j * 17, 13) * 2 - 1))
			wid[k] = width * 0.55 * k0 * (1 - u) ^ 0.8
		end
		line(ink[2], 2)
		line(ink[3], 0.8)
		if j % 2 == 0 then -- дочерний разряд
			local p = pts[6]
			for k = 1, N do
				local u = (k - 1) / (N - 1)
				pts[k] = p + (y * (rnd(id + j, 14) * 2 - 1) + x * 0.5 + unit(go) * 0.6) * (l * 0.5 * u) + x * (l * 0.07 * (rnd(id + k + j * 19, 15) * 2 - 1) * min(1, u * 5))
				wid[k] = width * 0.3 * k0 * (1 - u)
			end
			line(ink[4], 1.2)
		end
	end
end

-- язык энергии: корень помнит, где был, поэтому тянется за движением
local function tongue(t, from, i, life, up, amp, width, freq, batch, inner)
	local phase = (t / life * 0.9 + rnd(i, 9)) % 1
	local grow = smooth(0, 0.3, phase) * (1 - smooth(0.55, 1, phase))
	if grow < 0.03 then
		return
	end
	for k = 1, N do
		local u = (k - 1) / (N - 1)
		local age = u * life
		local q = from(t - age * 0.25)
		pts[k] = q + up * (age * (0.5 + 0.5 * grow)) + curl(q + vec(i * 0.6 / freq, -t * 1.7 - age * 1.5, i * 0.4 / freq), t * 1.3, freq) * (amp * u * (0.35 + u))
		wid[k] = width * grow * min(1, u * 5 + 0.25) * (1 - u) ^ 0.75 * (0.75 + 0.35 * sin(u * 8 - t * 15 + i * 2.1))
	end
	line(batch)
	if inner then
		line(inner, 0.4)
	end
end

-- мазок по дуге: центр, две оси, радиус, начало, длина, ширина
local function stroke(batch, mid, x, y, r, a0, len, w, lift)
	for k = 1, N do
		local u = (k - 1) / (N - 1)
		local a = a0 + len * u
		pts[k] = mid + x * (cos(a) * r) + y * (sin(a) * r) + (lift or UP * 0) * u
		wid[k] = w * sin(u * pi) ^ 0.8 * (0.55 + 0.9 * u * (1.3 - u))
	end
	line(batch)
end
-- кольцо кистью: пучок тонких мазков
local function ring(mid, axis, r, w, seed, k, turn, batch)
	local x = unit(cross(axis, math.abs(axis.y) > 0.9 and vec(1, 0, 0) or UP))
	local y = cross(axis, x)
	for i = 1, 9 do
		local a = rnd(seed + i, 1) * TAU + turn * (0.8 + 0.4 * rnd(seed + i, 5))
		local off = (rnd(seed + i, 2) - 0.6) * 0.24
		stroke(batch or "air", mid + axis * (off * r * 0.6), x, y, r * (1 + off), a, 0.7 + 2.1 * rnd(seed + i, 3), w * k * (0.07 + 0.3 * rnd(seed + i, 4) ^ 2))
	end
end
-- искры: вылетели разом, падают по дуге
local function burst(u, mid, count, speed, gravity, seed, life, size, flatness, batch, axis)
	if u < 0 or u > life * 1.3 then
		return
	end
	for i = 1, floor(count * Paint.dense) do
		local L = life * (0.4 + 0.9 * rnd(i, seed + 1))
		if u < L then
			local a, h = rnd(i, seed + 2) * TAU, rnd(i, seed + 3) * (1 + flatness) - flatness
			local v = speed * (0.25 + 0.9 * rnd(i, seed + 4))
			local c = sqrt(max(0, 1 - h * h))
			local d = (axis and axis[1] * (cos(a) * c) + axis[2] * h + axis[3] * (sin(a) * c) or vec(cos(a) * c, h, sin(a) * c)) * v
			local e = exp(-u * 1.8)
			local now = mid + d * ((1 - e) / 1.8 + 0.02) - vec(0, 0.5 * gravity * u * u, 0)
			local go = d * e - vec(0, gravity * u, 0)
			local s = size * (0.45 + rnd(i, seed + 5)) * (1 - u / L) ^ 0.5
			pts[1], pts[2], wid[1], wid[2] = now, now - go * min(u, 0.045), s, s * 0.15
			put(batch or "spark", pts, wid)
		end
	end
end


Paint.smooth, Paint.rnd, Paint.unit, Paint.line, Paint.flat, Paint.bolt, Paint.tongue, Paint.stroke, Paint.ring, Paint.burst = smooth, rnd, unit, line, flat, bolt, tongue, stroke, ring, burst
function Paint.lay(batch, a, c)
	sheet(batch, a, c)
end
function Paint.dot(batch)
	put(batch, pts, wid)
end
function Paint.eye()
	return eye
end
-- draw(краска, точки, ширины): лента к камере. lay(краска, край, край): готовая полоса
-- zoom(середина, во сколько раз): всё, что нарисуют дальше, сжато к точке. Взрыв нарисован под 38 стадов, а в игре он размером с удар
local zc, zk, zp, zw, za, zb = UP, nil, table.create(N, UP), table.create(N, 0), table.create(N, UP), table.create(N, UP)
function Paint.zoom(mid, k)
	zc, zk = mid, k
end
function Paint.begin(from, draw, lay)
	eye, zk = from, nil
	put = function(batch, p, w)
		if zk then
			for i = 1, N do
				zp[i], zw[i] = zc + (p[i] - zc) * zk, w[i] * zk
			end
			p, w = zp, zw
		end
		draw(batch, p, w)
	end
	sheet = function(batch, a, c)
		if zk then
			for i = 1, N do
				za[i], zb[i] = zc + (a[i] - zc) * zk, zc + (c[i] - zc) * zk
			end
			a, c = za, zb
		end
		lay(batch, a, c)
	end
end
return Paint
