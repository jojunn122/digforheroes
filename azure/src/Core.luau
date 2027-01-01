--!native
--!optimize 2
-- ЭНЕРГИЯ. Формы всех эффектов Azure Cataclysm: чистая математика от времени t, без деталей Roblox.
-- Один и тот же файл рисует сцену в Blender (blender/fx.py берёт отсюда ленты) и в Roblox (Fx.luau), поэтому картинка совпадает.
-- Оси: X вправо от героя, Y вверх, -Z вперёд. F(вперёд, вправо, вверх). Лента сужается до нуля, поэтому ничего не мигает.
local Core = { N = 12, dense = 1, alone = false }
local N = Core.N
local vec, cross, mag = vector.create, vector.cross, vector.magnitude
local sin, cos, clamp, exp, floor, max, min, sqrt, pi = math.sin, math.cos, math.clamp, math.exp, math.floor, math.max, math.min, math.sqrt, math.pi
local TAU, UP = pi * 2, vec(0, 1, 0)
local T, D, eye, put, sheet -- моменты, данные, глаз, куда рисовать
local pts, wid, A, B = table.create(N, UP), table.create(N, 0), table.create(N, UP), table.create(N, UP)
-- краски. Последнее число: насколько сдвинуть к камере, чтобы светлое лежало поверх тёмного
Core.Paint = {
	core = { "E6FFFF", 300, 0.10 }, cyan = { "62E8FF", 300, 0.05 }, blue = { "009DFF", 240, 0 }, deep = { "0048D9", 120, -0.03 },
	dark = { "06142D", 60, -0.02 }, void = { "02060D", 120, 0.02 }, glow = { "1A8CFF", 120, -0.3, 0.8 }, air = { "CFE9F5", 120, 0, 0.62 },
	beam = { "4FC4FF", 60, 0, 0.42 }, spark = { "9AEBFF", 540, 0, 0, 2 }, ember = { "FF8A3C", 180, 0, 0, 2 },
}

local function F(f, r, u)
	return vec(r, u, -f)
end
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
local function flat(batch, w, y) -- лента лежит на земле
	local side = vec(1, 0, 0)
	local a, c = table.create(N, UP), table.create(N, UP)
	for k = 1, N do
		local d = pts[min(k + 1, N)] - pts[max(k - 1, 1)]
		local s = vec(-d.z, 0, d.x)
		if mag(s) > 1e-5 then
			side = unit(s)
		end
		local q = vec(pts[k].x, y, pts[k].z)
		a[k], c[k] = q - side * (wid[k] * w), q + side * (wid[k] * w)
	end
	sheet(batch, a, c)
end
local function at(track, t) -- точка следа: записи D.rate раз в секунду
	local f = clamp(t * D.rate, 0, #track - 1.001)
	local i = floor(f)
	return track[i + 1] + (track[i + 2] - track[i + 1]) * (f - i)
end
local function blade(t, s) -- точка лезвия: s 0 у рукояти, 1 на конце
	if s < 0.5 then
		local a = at(D.base, t)
		return a + (at(D.mid, t) - a) * (s * 2)
	end
	local a = at(D.mid, t)
	return a + (at(D.tip, t) - a) * (s * 2 - 1)
end

-- МОЛНИЯ. Угловатый канал, ветки и дочерние веточки; каждую 1/12 секунды новая, гаснет сужением
local function bolt(t, a, c, seed, amp, width, forks, rate)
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
	line("glow", 6)
	line("blue", 2.3)
	line("core")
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
		line("blue", 2)
		line("core", 0.8)
		if j % 2 == 0 then -- дочерний разряд
			local p = pts[6]
			for k = 1, N do
				local u = (k - 1) / (N - 1)
				pts[k] = p + (y * (rnd(id + j, 14) * 2 - 1) + x * 0.5 + unit(go) * 0.6) * (l * 0.5 * u) + x * (l * 0.07 * (rnd(id + k + j * 19, 15) * 2 - 1) * min(1, u * 5))
				wid[k] = width * 0.3 * k0 * (1 - u)
			end
			line("cyan", 1.2)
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
-- кольцо кистью: несколько мазков разной толщины и тонкий двойник
local function ring(mid, axis, r, w, seed, k, turn)
	local x = unit(cross(axis, math.abs(axis.y) > 0.9 and vec(1, 0, 0) or UP))
	local y = cross(axis, x)
	for i = 1, 9 do
		local a = rnd(seed + i, 1) * TAU + turn * (0.8 + 0.4 * rnd(seed + i, 5))
		local off = (rnd(seed + i, 2) - 0.6) * 0.24
		stroke("air", mid + axis * (off * r * 0.6), x, y, r * (1 + off), a, 0.7 + 2.1 * rnd(seed + i, 3), w * k * (0.07 + 0.3 * rnd(seed + i, 4) ^ 2))
	end
end
-- искры: вылетели разом, падают по дуге
local function burst(t, t0, mid, count, speed, gravity, seed, life, size, flatness, batch)
	local u = t - t0
	if u < 0 or u > life * 1.3 then
		return
	end
	for i = 1, floor(count * Core.dense) do
		local L = life * (0.4 + 0.9 * rnd(i, seed + 1))
		if u < L then
			local a, h = rnd(i, seed + 2) * TAU, rnd(i, seed + 3) * (1 + flatness) - flatness
			local v = speed * (0.25 + 0.9 * rnd(i, seed + 4))
			local c = sqrt(max(0, 1 - h * h))
			local d = vec(cos(a) * c, h, sin(a) * c) * v
			local e = exp(-u * 1.8)
			local now = mid + d * ((1 - e) / 1.8 + 0.02) - vec(0, 0.5 * gravity * u * u, 0)
			if now.y > 0.05 then
				local go = d * e - vec(0, gravity * u, 0)
				local s = size * (0.45 + rnd(i, seed + 5)) * (1 - u / L) ^ 0.5
				pts[1], pts[2], wid[1], wid[2] = now, now - go * min(u, 0.045), s, s * 0.15
				put(batch or "spark", pts, wid)
			end
		end
	end
end

-- ------------------------------------------------------------------ меч, тело, ветер
local function sword(t)
	local k = smooth(0.08, 0.6, t) * (1 - 0.5 * smooth(7.5, 9.8, t)) * (1 + 0.5 * smooth(1.2, 1.5, t) * (1 - smooth(2.4, 2.9, t)))
	local reach = smooth(0.05, 0.5, t) -- линия бежит от рукояти к концу
	for q = 1, N do
		local u = (q - 1) / (N - 1)
		pts[q] = blade(t, u * reach)
		wid[q] = (0.03 + 0.012 * sin(u * 9 - t * 17)) * k * min(1, (1 - u) * 6 + 0.1, u * 8 + 0.3)
	end
	line("glow", 6)
	line("cyan", 1.7)
	line("core", 0.75)
	local many = t < 0.35 and 0 or t < 0.7 and 1 or t < 1 and 3 or t < 2.3 and 5 or t < 5.2 and 3 or t < 6.4 and 2 or 1
	for i = 1, many do
		local n = floor(t * 9 + rnd(i, 2))
		local a = rnd(n + i * 5, 3) * 0.55
		local from, to = blade(t, a), blade(t, min(1, a + 0.3 + 0.4 * rnd(n + i, 4)))
		local off = vec(rnd(n + i, 5) - 0.5, rnd(n + i, 6) - 0.2, rnd(n + i, 7) - 0.5) * 0.5
		bolt(t, from, to + off * 0.4, i + 40, 0.13, 0.022 * (many > 1 and 1.2 or 0.9), many > 2 and 1 or 0, 9)
	end
	-- клинок и тело разряжаются в землю и воздух
	if t > 0.55 and t < 1.6 then
		for i = 1, 3 do
			local n = floor(t * 5 + i * 0.37)
			if rnd(n + i * 9, 1) < 0.35 + 0.5 * smooth(0.6, 1.4, t) then
				local o = blade(t, 0.5 + 0.5 * rnd(n + i, 2))
				local to = vec(o.x + (rnd(n + i, 3) - 0.5) * 5, 0.05, o.z + (rnd(n + i, 4) - 0.5) * 5)
				bolt(t, o, to, i + 50, 0.13, 0.035, 2, 10)
			end
		end
		for i = 1, 2 do
			local n = floor(t * 3.3 + i * 0.5)
			if rnd(n + i * 3, 11) < 0.62 then
				local o = at(D.chest, t) + vec(i == 1 and 1.3 or -1.3, 0.1, 0)
				bolt(t, o, o + vec((i == 1 and 1 or -1) * (1.8 + 2 * rnd(n, 5)), 1.5 + 2 * rnd(n, 6), (rnd(n, 7) - 0.5) * 2), i + 55, 0.14, 0.04, 3, 9)
			end
		end
	end
	if t > 3 and t < 5.15 then
		for i = 1, 2 do
			local n = floor(t * 3 + i * 0.4)
			if rnd(n + i * 3, 12) < 0.5 + 0.4 * smooth(4.5, 5, t) then
				local o = at(D.chest, t)
				bolt(t, o + vec(0, 0, 0.5), o + vec((rnd(n, 1) - 0.5) * 3, rnd(n, 2) * 4 - 2.4, 1.6 + 2.4 * rnd(n, 3)), i + 60, 0.16, 0.04, 3, 10)
			end
		end
	end
end

local function aura(t)
	local k = smooth(0.35, 1.0, t) * (1 - smooth(2.1, 2.6, t))
	if k > 0.02 then
		for i = 1, floor(46 * Core.dense) do
			local a, h = rnd(i, 1) * 2 - 1, rnd(i, 2)
			local from = function(q)
				local c, p = at(D.chest, q), at(D.hip, q)
				return p + (c - p) * (h * 1.25) + at(D.back, q) * 0.45 + at(D.side, q) * (a * (0.9 + 0.5 * h))
			end
			local kind = i % 5
			tongue(t, from, i, 0.5 + 0.45 * rnd(i, 3), at(D.back, t) * (1.1 + 1.2 * rnd(i, 4)) + vec(0, 1.6 + 2.4 * rnd(i, 5), 0), 1.05, (0.16 + 0.26 * rnd(i, 6)) * k, 1.25, kind == 0 and "void" or kind == 1 and "deep" or kind == 2 and "glow" or "blue", kind > 2 and "cyan" or nil)
		end
	end
	-- остаток силы в конце: голубые завитки вокруг героя
	local w = smooth(7.75, 8.15, t) * (1 - smooth(8.5, 9.6, t))
	if w > 0.02 then
		local c = at(D.hip, t)
		for i = 1, 10 do
			local side = i % 2 == 0 and 1 or -1
			local r, turn = 0.5 + 1.3 * rnd(i, 1), side * (1.5 + 2.6 * rnd(i, 3))
			local o = c + vec(side * (1.5 + 1.5 * rnd(i, 2)), -1.9 + 3.6 * rnd(i, 5) + (t - 7.8) * (0.5 + 0.6 * rnd(i, 6)), 0.4 - 1.2 * rnd(i, 7))
			for q = 1, N do
				local u = (q - 1) / (N - 1)
				local a = i * 1.9 + t * side * 0.7 + u * turn
				local rr = r * (1 - 0.62 * u)
				pts[q] = o + vec(cos(a) * rr, sin(a) * rr * 1.25, 0.3 * sin(u * 4 + i))
				wid[q] = (0.05 + 0.05 * rnd(i, 4)) * w * sin(u * pi) * (1.3 - u)
			end
			line("glow", 4)
			line("blue")
			line("cyan", 0.4)
		end
	end
end

local function groundRing(t)
	local k = smooth(0.6, 1.0, t) * (1 - smooth(1.75, 2.15, t))
	if k < 0.02 then
		return
	end
	local mid, R = F(0.3, 0, 0), 1.2 + 4.6 * smooth(0.55, 1.35, t)
	local function rim(a)
		return R * (1 + 0.07 * sin(a * 3 + 1) + 0.05 * sin(a * 7 - t * 1.3) + 0.03 * sin(a * 17 + 2))
	end
	local parts = 16
	for p = 0, parts - 1 do
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = (p + u) / parts * TAU
			local r = rim(a) + (rnd(p * 12 + q, 3) - 0.5) * 0.3 * min(1, 5 * u, 5 * (1 - u))
			pts[q] = mid + vec(cos(a) * r, 0, sin(a) * r)
			local run = max(0, sin(a * 2 - t * 9)) ^ 3 -- светлые участки бегут по кругу
			local gap = smooth(-0.55, -0.1, sin(a * 5 + 1.3 * sin(a * 2) + t * 1.1)) -- разрывы
			wid[q] = k * (0.05 + 0.1 * run) * gap * (0.6 + 0.7 * rnd(p * 12 + q, 4))
		end
		flat("glow", 5, 0.05)
		flat("blue", 2.2, 0.07)
		flat("core", 0.9, 0.09)
	end
	for i = 1, 20 do -- ответвления по земле
		local a = (i + rnd(i, 5)) / 20 * TAU
		local o = rim(a)
		local out = (i % 3 == 0 and -1 or 1) * (0.9 + 2.2 * rnd(i, 6)) * k
		local n = floor(t * 7 + rnd(i, 7))
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local b = a + (rnd(n + i * 31 + q, 8) - 0.5) * 0.16 * min(1, u * 4)
			pts[q] = mid + vec(cos(b), 0, sin(b)) * (o + out * u)
			wid[q] = 0.05 * k * (1 - u)
		end
		flat("blue", 1.8, 0.07)
		flat("core", 0.7, 0.09)
	end
end

local function dash(t)
	local k = smooth(1.52, 1.6, t) * (1 - smooth(1.84, 2.02, t))
	if k > 0.02 then
		for i = 1, 44 do -- струи воздуха за спиной
			local lag = 0.02 + 0.12 * ((t * 7 + rnd(i, 1)) % 1)
			local a, r = rnd(i, 2) * TAU, 0.5 + 1.7 * rnd(i, 3)
			local p0, p1 = at(D.root, t - lag), at(D.root, t - lag - 0.05 - 0.1 * rnd(i, 4))
			for q = 1, N do
				local u = (q - 1) / (N - 1)
				pts[q] = p0 + (p1 - p0) * u + vec(cos(a) * r * (1 + 0.5 * u), max(0.15, 2.3 + sin(a) * r * 1.25), 0)
				wid[q] = (0.022 + 0.04 * rnd(i, 5)) * k * sin(u * pi) ^ 0.7
			end
			line(i % 3 == 0 and "cyan" or i % 7 == 0 and "void" or "air")
		end
		for i, track in { D.fistL, D.fistR, D.footL, D.footR, D.chest, D.head } do -- следы тела
			for c = 1, 2 do
				for q = 1, N do
					local u = (q - 1) / (N - 1)
					pts[q] = at(track, t - u * 0.13) + vec(0.15 * sin(i * 3 + c * 2), 0.18 * (c - 1.5), 0)
					wid[q] = (c == 1 and 0.12 or 0.05) * k * (1 - u) ^ 1.2
				end
				line(c == 1 and "deep" or "cyan")
			end
		end
		for i = 1, 3 do
			local o = at(D.root, t - 0.03 * i) + vec((rnd(floor(t * 20) + i, 1) - 0.5) * 2, 1 + 3 * rnd(floor(t * 20) + i, 2), 0)
			bolt(t, o, o + vec((rnd(i + floor(t * 20), 3) - 0.5) * 3, (rnd(i, 4) - 0.5) * 2, 2.5 + 2 * rnd(i, 5)), i + 70, 0.14, 0.03, 1, 20)
		end
	end
	for i, e in { { 1.585, 2.6, 0.3 }, { 1.65, 2.2, 0.24 }, { 1.73, 1.8, 0.18 } } do -- герой пробивает воздух: кольца остаются позади
		local u = t - e[1]
		if u > 0 and u < 0.55 then
			ring(at(D.root, e[1]) + vec(0, 2.6, 0), vec(0, 0, 1), 0.7 + e[2] * (1 - exp(-u * 7)), e[3], i * 11, (1 - u / 0.55) * smooth(0, 0.05, u), u * 3)
		end
	end
end

local function windup(t) -- воздух закручивается вокруг меча перед ударом и в самом взмахе
	for i = 1, 9 do
		local t0 = 1.28 + i * 0.1
		local u = (t - t0) / 0.6
		if u > 0 and u < 1 then
			local o = at(D.chest, t0 + 0.1) + vec(0, 0.3, 0.6)
			local x, y = unit(vec(0.25 * sin(i), 0.1, -1)), unit(vec(0.3 * cos(i * 2), 1, 0.1))
			stroke("air", o, x, y, 1.9 + 2.6 * rnd(i, 1) + u * 1.4, pi * 0.9 - u * 3.2 + i, 2.2 + 1.6 * rnd(i, 2), 0.14 * sin(u * pi) * (0.5 + rnd(i, 3)))
		end
	end
	local u = t - 1.93 -- вспышка на мече: начало удара
	if u > 0 and u < 0.5 then
		local o = blade(1.95, 0.55)
		local k = exp(-u * 9)
		burst(t, 1.93, o, 130, 17, 4, 21, 0.42, 0.045, 1)
		for i = 1, 26 do
			local d = unit(vec(rnd(i, 1) - 0.5, rnd(i, 2) - 0.5, rnd(i, 3) - 0.5))
			for q = 1, N do
				local w = (q - 1) / (N - 1)
				pts[q] = o + d * (0.1 + (0.7 + 1.9 * rnd(i, 4)) * w * (0.5 + u * 5))
				wid[q] = 0.12 * k * (1 - w)
			end
			line(i % 3 == 0 and "core" or "cyan")
		end
		ring(o, unit(eye - o), 0.6 + 3.4 * (1 - exp(-u * 8)), 0.2, 33, 1 - u / 0.5, u * 2)
	end
end

-- ------------------------------------------------------------------ след меча, который становится полумесяцем
local SWING0, SPAN0, SPAN1 = 1.955, math.rad(122), math.rad(-128)
local function shell(t) -- центр и радиус сферы со всеми толчками
	local r = D.R * (0.62 + 0.38 * smooth(T.HIT + 0.05, 2.95, t))
	for _, p in T.PULSES do
		if t > p then
			r *= 1 + 0.07 * exp(-(t - p) * 5) * sin(min((t - p) * 22, pi))
		end
	end
	local wild = smooth(T.LOAD, 5.1, t)
	r *= 1 + wild * 0.022 * (sin(t * 41) + sin(t * 67 + 1)) + 0.012 * sin(t * 5)
	r *= 1 - 0.2 * smooth(5.06, T.COLLAPSE, t) -- перед взрывом сжалась
	return D.ball, r, wild
end
Core.shell = shell
local function swingPoint(a, s, t) -- a 0..1 вдоль взмаха, s 0 внутренний край, 1 внешний
	local now = min(t, T.HIT)
	local q = SWING0 + (now - SWING0) * a
	local g = at(D.grip, q)
	local p = blade(q, 0.25 + 0.75 * s)
	local ext = 1 + (0.1 + 0.5 * s) * smooth(SWING0, T.HIT, q)
	p = g + (p - g) * ext
	return p.y < 0.06 and vec(p.x, 0.06, p.z) or p
end
local function crescentPoint(a, s, side, mid, R, t) -- чаша: внешний край в плоскости удара, внутренние слои расходятся в стороны
	local th = SPAN0 + (SPAN1 - SPAN0) * a
	local w = max(0, cos(clamp((th + 0.12) / 2.2, -1, 1) * pi / 2)) ^ 0.75
	local depth = (1 - min(s, 1)) * w
	local rho = R * (1 - 0.5 * depth + 0.012 * sin(th * 9 + t * 7))
	local lat = side * R * (0.62 * depth ^ 0.8) + sin(th * 1.4) * 0.05 * R
	return mid + vec(lat, sin(th) * rho, -cos(th) * rho), w
end
local function crescent(t)
	if t < SWING0 + 0.02 or t > T.COLLAPSE - 0.005 then
		return
	end
	local mid, R, wild = shell(t)
	local m = smooth(T.HIT + 0.02, T.HIT + 0.5, t)
	local out = 1 - smooth(T.COLLAPSE - 0.035, T.COLLAPSE - 0.005, t)
	local birth = smooth(SWING0, 2.16, t)
	local flow = t * (0.42 + 0.0 * wild) + 0.35 * max(0, t - T.LOAD) ^ 2
	local function place(a, s, side)
		local c, w = crescentPoint(a, s, side, mid, R, t)
		if m < 1 then
			local p = swingPoint(a, s, t)
			local taper = sin(clamp(a, 0, 1) * pi * 0.5) ^ 0.6 * birth
			return p + (c - p) * m, taper + (w - taper) * m
		end
		return c, w
	end
	local size = (0.5 + 0.5 * m) * R / 6 * out
	-- мягкое зарево за ободом
	for i = 1, 3 do
		for q = 1, N do
			local a = 0.02 + 0.96 * (q - 1) / (N - 1)
			local p, w = place(a, 1 - 0.1 * i, 0)
			pts[q], wid[q] = p, (0.5 + 0.35 * i) * w * size
		end
		line("glow")
	end
	-- слои: s ближе к 1 светлее. Каждая струя скользит вдоль дуги
	local count = floor(420 * (0.5 + 0.5 * Core.dense))
	for i = 1, count do
		local h = rnd(i, 1)
		local s = 1 - h ^ 1.6
		local long = 0.12 + 0.3 * rnd(i, 2)
		local phase = (rnd(i, 3) + flow * (0.7 + 0.6 * rnd(i, 4))) % 1
		local a0 = phase * (1 + long) - long
		local side = (i % 2 == 0 and 1 or -1) * (0.75 + 0.25 * rnd(i, 5))
		local pick = rnd(i, 6)
		local batch, thick
		local fine = i % 2 == 0 -- каждая третья струя тонкая и лежит поверх
		if s > 0.86 then
			batch, thick = pick < 0.6 and "core" or "cyan", 0.3
		elseif s > 0.62 then
			batch, thick = pick < 0.2 and "core" or pick < 0.6 and "cyan" or pick < 0.9 and "blue" or "void", 0.3
		elseif s > 0.34 then
			batch, thick = pick < 0.16 and "cyan" or pick < 0.5 and "blue" or pick < 0.78 and "deep" or "void", 0.32
		else
			batch, thick = pick < 0.12 and "blue" or pick < 0.4 and "deep" or pick < 0.72 and "dark" or "void", 0.3
		end
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = clamp(a0 + long * u, 0, 1)
			local p, w = place(a, s + 0.02 * sin(u * 6 + i), side)
			pts[q] = p
			wid[q] = thick * (fine and 0.16 or 0.18 + 0.62 * rnd(i, 7) ^ 2) * size * w * sin(u * pi) ^ 0.55
		end
		line(batch)
	end
	-- обод: белое лезвие полумесяца, спереди резкое
	for i = 1, 7 do
		for q = 1, N do
			local a = 0.03 + 0.94 * (q - 1) / (N - 1)
			local p, w = place(a, 1 - 0.045 * (i - 1), (i % 2 == 0 and 1 or -1))
			pts[q], wid[q] = p, (0.36 - 0.03 * i) * w ^ 1.5 * size * (0.85 + 0.15 * sin(a * 30 - t * 20 + i))
		end
		line(i < 5 and "core" or "cyan")
	end
	-- мазки, сорвавшиеся с обода наружу
	for i = 1, floor(56 * Core.dense) do
		local phase = (rnd(i, 21) + flow * 1.2) % 1
		local off = 0.03 + 0.13 * rnd(i, 22) ^ 2 * (1 + wild)
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = clamp(phase + 0.07 * u * (0.5 + rnd(i, 23)), 0, 1)
			local p, w = place(a, 1, 0)
			local o = m > 0.3 and unit(p - mid) * (R * off * m) or UP * 0
			pts[q], wid[q] = p + o + vec((rnd(i, 24) - 0.5) * 0.5, 0, 0), 0.05 * w * size * sin(u * pi) * (0.5 + rnd(i, 25))
		end
		line(i % 3 == 0 and "core" or i % 3 == 1 and "cyan" or "blue")
	end
	-- молнии: угловатая сеть по ободу, хорды внутри, разряды в землю
	local live = (m > 0.15 and 1 or 0)
	if live > 0 then
		for i = 1, 6 + floor(4 * wild) do
			local n = floor(t * 6 + rnd(i, 31))
			if rnd(n + i * 7, 32) < 0.55 + 0.4 * wild then
				local a = 0.1 + 0.62 * rnd(n + i, 33)
				local p = place(a, 1, 0)
				local c = place(min(0.95, a + 0.1 + 0.16 * rnd(n + i, 34)), 1, 0)
				bolt(t, p + unit(p - mid) * (0.3 * R / 6), c + unit(c - mid) * (0.3 * R / 6), i + 80, 0.16, 0.05, 2, 11)
			end
		end
		for i = 1, 4 + floor(3 * wild) do
			local n = floor(t * 4.5 + rnd(i, 35))
			if rnd(n + i * 5, 36) < 0.5 + 0.4 * wild then
				local p = place(0.12 + 0.76 * rnd(n + i, 37), 0.45, i % 2 == 0 and 1 or -1)
				local c = place(0.12 + 0.76 * rnd(n + i, 38), 0.45, i % 2 == 0 and -1 or 1)
				bolt(t, p, c, i + 95, 0.1, 0.055, 3, 10)
			end
		end
		for i = 1, 4 do
			local n = floor(t * 5 + rnd(i, 39))
			if rnd(n + i * 3, 40) < 0.6 then
				local p = place(0.7 + 0.2 * rnd(n + i, 41), 1, 0)
				local g = rnd(n + i, 42) * TAU
				bolt(t, p, vec(p.x + cos(g) * (2 + 3 * rnd(n, 43)), 0.06, p.z + sin(g) * (2 + 3 * rnd(n, 44))), i + 105, 0.13, 0.045, 2, 11)
			end
		end
	end
end

local function pressure(t) -- кольца давления идут от меча сквозь сферу
	local k = smooth(2.5, 3.0, t) * (1 - smooth(5.05, 5.17, t))
	if k > 0.02 then
		local mid, R, wild = shell(t)
		for i = 1, 6 do
			local speed = 0.42 + 0.35 * wild
			local u = (t * speed + i / 6) % 1
			local z = -1.15 + 1.75 * u
			local r = R * (0.12 + 0.8 * sqrt(max(0, 1 - min(1, z * z)))) * (0.35 + 0.65 * smooth(0, 0.5, u))
			local axis = unit(vec(0.22 * sin(i * 2 + t), 0.12 * cos(i * 3), 1))
			ring(mid + vec(0, -0.05 * R, -z * R), axis, r, 0.2 * R / 6, i * 17, k * sin(u * pi) ^ 0.7, t * (1.2 + wild) * (i % 2 == 0 and 1 or -1))
		end
		for i = 1, 5 do -- воздух и пыль по земле кругом
			local a = t * (1.1 + 0.9 * wild) + i * 1.26
			stroke("air", vec(mid.x, 0.3 + 0.25 * rnd(i, 1), mid.z), vec(1, 0, 0), vec(0, 0, 1), R * (0.75 + 0.5 * rnd(i, 2)), a, 1.5 + rnd(i, 3), 0.13 * k)
		end
		for i = 1, 30 do -- чёрные струи по оболочке
			local y = rnd(i, 4) * 2 - 1
			local r = sqrt(1 - y * y) * R * 0.97
			local a = rnd(i, 5) * TAU + t * (1.5 + rnd(i, 6) + wild)
			stroke(i % 3 == 0 and "deep" or "void", mid + vec(0, y * R * 0.9, 0), unit(vec(1, 0.5 * sin(i * 2.2), 0)), unit(vec(0, 0.6 * cos(i * 1.7), 1)), r, a, 0.5 + 0.7 * rnd(i, 7), 0.045 * k)
		end
	end
	for i, p in T.PULSES do -- толчок: волна по земле
		local u = t - p
		if u > 0 and u < 0.6 then
			local mid = shell(t)
			ring(vec(mid.x, 0.35, mid.z), UP, 4 + 9 * (1 - exp(-u * 5)), 0.3, i * 29, 1 - u / 0.6, u)
		end
	end
end

-- ------------------------------------------------------------------ земля
local function cracks(t)
	for i, c in D.cracks do
		local u = t - c.t
		if u > 0 then
			local live = c.set == 1 and (0.25 + 0.75 * exp(-max(0, t - 2.7) * 1.1) + 0.45 * smooth(2.9, 3.4, t)) * (1 - 0.3 * smooth(5.1, 5.2, t)) or 1
			live *= 1 - 0.78 * smooth(6.2, 8.4, t) + 0.5 * exp(-((t - T.PEAK) / 0.15) ^ 2)
			live *= 1 + 0.25 * sin(t * 13 + i)
			local front = u * c.speed
			for q = 1, N do
				local p = c.pts[q]
				pts[q] = p
				wid[q] = c.w * live * smooth(0, 1.2, front - c.far[q]) * c.taper[q]
			end
			if front > c.far[1] then
				flat("glow", 4.5, 0.04)
				flat("blue", 1.5, 0.06)
				flat("cyan", 0.85, 0.075)
				if live > 0.45 then
					flat("core", 0.4, 0.09)
				end
			end
		end
	end
end

local function impact(t)
	burst(t, T.LAND, at(D.footL, T.LAND + 0.03), 26, 9, 22, 61, 0.4, 0.03, 0, "spark")
	local u = t - T.HIT
	if u < 0 or u > 1.3 then
		return
	end
	local o = D.hit
	burst(t, T.HIT, o + vec(0, 0.2, 0), 240, 30, 26, 71, 0.85, 0.06, 0)
	local k = exp(-u * 7)
	for i = 1, 54 do -- веер света и чёрные клинья из разреза
		local a = (i + rnd(i, 1)) / 54 * pi
		local d = unit(vec(cos(a), sin(a) * 0.85 + 0.05, -0.55 + rnd(i, 2)))
		local r0, r1 = 0.2 + u * 7, (2.2 + 5.5 * rnd(i, 3) ^ 2) * (0.25 + 0.75 * (1 - exp(-u * 24))) + u * 7
		for q = 1, N do
			local f = (q - 1) / (N - 1)
			pts[q] = o + d * (r0 + (r1 - r0) * f)
			wid[q] = (0.1 + 0.1 * rnd(i, 4)) * (k + 0.25 * (1 - min(1, u * 2.4))) * sin(f * pi) ^ 0.6 * (1.15 - 0.7 * f)
		end
		line(i % 4 == 0 and "void" or i % 4 == 1 and "core" or i % 4 == 2 and "cyan" or "blue")
	end
	if u < 0.6 then
		ring(o + vec(0, 0.3, 0), UP, 1 + 11 * (1 - exp(-u * 5.5)), 0.34, 51, 1 - u / 0.6, u)
		ring(o + vec(0, 1, 0), vec(0, 0.15, 1), 0.8 + 6 * (1 - exp(-u * 6)), 0.26, 57, 1 - u / 0.6, u * 2)
	end
	for i = 1, 6 do
		local n = floor(t * 9 + i * 0.3)
		if u < 0.75 then
			local g = rnd(n + i, 5) * TAU
			bolt(t, o + vec(0, 0.3, 0), o + vec(cos(g) * (3 + 4 * rnd(n + i, 6)), 0.3 + 2.2 * rnd(n + i, 7), sin(g) * (3 + 4 * rnd(n + i, 8))), i + 120, 0.14, 0.06 * (1 - u), 2, 12)
		end
	end
end

-- ------------------------------------------------------------------ коллапс и взрыв
local function collapse(t)
	local u = t - T.COLLAPSE
	if u < -0.02 or t > 7.7 then
		return
	end
	local o = D.boom
	local look = unit(eye - o)
	local x = unit(cross(UP, look))
	local y = cross(look, x)
	local open = smooth(0, 0.12, u)
	local peak = exp(-((t - T.PEAK) / 0.17) ^ 2)
	local gone = 1 - smooth(T.BLAST - 0.02, T.BLAST + 0.2, t)
	burst(t, T.COLLAPSE, o, 200, 30, 6, 81, 0.9, 0.07, 0.3)
	burst(t, T.PEAK - 0.05, o, 160, 40, 6, 91, 0.8, 0.08, 0.5)
	burst(t, T.BLAST, o, 260, 46, 14, 101, 1.3, 0.08, 0.4)
	burst(t, T.BLAST + 0.02, o, 110, 26, 7, 111, 2.3, 0.06, 0.2, "ember")
	-- лучи: плоские клинья от ядра, к пику шире
	local rays = open * (0.42 + 0.3 * smooth(0.1, 0.5, u) + 1.25 * peak) * (1 - smooth(T.BLAST + 0.05, T.BLAST + 0.4, t))
	if rays > 0.02 then
		for i = 1, 15 do
			local a = i / 15 * TAU * 0.98 + (rnd(i, 1) - 0.5) * 0.3 + u * 0.1 * (rnd(i, 2) - 0.5)
			local d = x * cos(a) + y * (sin(a) * 0.9 + 0.18) + look * (0.5 * (rnd(i, 3) - 0.35))
			d = unit(d)
			local long = (13 + 22 * rnd(i, 4)) * open
			if d.y < -0.02 then
				long = min(long, (o.y - 0.1) / -d.y)
			end
			local side = unit(cross(d, look))
			local w = (0.25 + 1.5 * rnd(i, 5) ^ 2) * rays * (0.85 + 0.15 * sin(t * 30 + i * 2))
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				local p, h = o + d * (0.3 + long * f), w * (0.06 + 1.1 * f) * long / 20
				A[q], B[q] = p - side * h, p + side * h
				pts[q], wid[q] = p, (0.03 + 0.05 * rnd(i, 6)) * rays * (1 - 0.6 * f)
			end
			sheet("beam", A, B)
			line("core", 0.9)
			line("cyan", 2)
		end
	end
	if gone > 0.02 and u > 0 then
		local R = (D.R * 1.18) * (0.75 + 0.25 * smooth(0, 0.25, u)) * (1 + 0.04 * sin(t * 23) * smooth(0.3, 0.6, u) + 0.16 * smooth(T.PEAK, T.BLAST + 0.1, t))
		-- купол: рваная сеть нитей
		for i = 1, 46 do
			local a, h = rnd(i, 11) * TAU, 0.05 + 0.9 * rnd(i, 12)
			local da, dh = (rnd(i, 13) - 0.5) * 1.6, (rnd(i, 14) - 0.5) * 0.9
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				local b, g = a + da * f + 0.08 * (rnd(i * 13 + q, 15) - 0.5), clamp(h + dh * f + 0.05 * (rnd(i * 17 + q, 16) - 0.5), 0.01, 0.99)
				local r = sqrt(1 - g * g) * R
				pts[q] = vec(o.x + cos(b) * r, g * R, o.z + sin(b) * r)
				wid[q] = 0.035 * open * gone * (0.5 + rnd(i * 13 + q, 17)) * min(1, 6 * f, 6 * (1 - f))
			end
			line(i % 3 == 0 and "core" or i % 3 == 1 and "cyan" or "deep")
		end
		for i = 1, 16 do -- край оболочки: мазки воздуха
			stroke("air", vec(o.x, 0, o.z), x, UP, R * (0.99 + 0.17 * rnd(i, 18)), pi * (0.05 + 0.8 * rnd(i, 19)) + 0.3 * u, 0.3 + 0.7 * rnd(i, 20), (0.05 + 0.13 * rnd(i, 33) ^ 2) * open * gone)
		end
		for i = 1, 40 do -- чёрно-синий водоворот внутри
			local a = rnd(i, 21) * TAU - t * (2.2 + rnd(i, 22))
			local r = R * (0.45 + 0.5 * rnd(i, 23))
			stroke(i % 3 == 0 and "blue" or i % 3 == 1 and "void" or "deep", o + vec(0, 0.9, 0) - look * (0.4 * R * rnd(i, 24)), x, y, r, a, 0.5 + 0.9 * rnd(i, 25), 0.16 * open * gone * (0.4 + rnd(i, 26)))
		end
		-- пламя энергии у земли
		for i = 1, floor(170 * (0.5 + 0.5 * Core.dense)) do
			local a, r = rnd(i, 27) * TAU, R * 0.95 * sqrt(rnd(i, 28))
			local base = vec(o.x + cos(a) * r, -0.1, o.z + sin(a) * r)
			local kind = i % 7
			local lean = vec(cos(a), 0, sin(a)) * (1.5 * r / R)
			tongue(t, function()
				return base
			end, i + 300, 0.38 + 0.3 * rnd(i, 29), vec((rnd(i, 30) - 0.5) * 3, (2.6 + 5.5 * (1 - r / R)) * (1 + 0.7 * peak), (rnd(i, 31) - 0.5) * 3) + lean, 2.4, (0.2 + 0.5 * rnd(i, 32) ^ 2) * open * gone, 0.85, kind == 0 and "void" or kind == 1 and "deep" or kind < 4 and "blue" or "cyan", kind > 4 and "core" or kind == 3 and "cyan" or nil)
		end
		for i = 1, 14 do -- зарево внутри купола
			local a = i / 14 * pi
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				pts[q] = vec(o.x, 0.2, o.z) + (x * cos(a) + UP * sin(a)) * (R * (0.15 + 0.8 * f))
				wid[q] = R * 0.2 * open * gone * sin(f * pi) ^ 0.7 * (0.8 + 0.2 * sin(t * 19 + i * 3))
			end
			line("glow")
		end
	end
	-- ядро: колючая звезда
	local star = (0.3 * open * gone + 1.0 * smooth(5.52, 5.75, t)) * (1 - smooth(T.BLAST - 0.1, T.BLAST + 0.3, t))
	if star > 0.02 then
		local o = o + look * (3.5 * smooth(5.5, 5.72, t)) + UP * 0.5
		for i = 1, 90 do
			local a, h = rnd(i, 41) * TAU, rnd(i, 42) * 2 - 1
			local c = sqrt(1 - h * h)
			local d = x * (cos(a) * c) + y * (sin(a) * c) + look * (h * 0.6 + 0.3)
			local long = (1.5 + 2.9 * rnd(i, 43) ^ 2) * star * (0.9 + 0.1 * sin(t * 45 + i * 3))
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				pts[q] = o + d * (long * f)
				wid[q] = 0.62 * star * (1 - f) ^ 1.1
			end
			line(i % 5 == 0 and "cyan" or "core")
		end
		for q = 1, N do
			local f = (q - 1) / (N - 1) * 2 - 1
			pts[q], wid[q] = o + x * (f * 5 * star), 5 * star * sqrt(max(0, 1 - f * f))
		end
		line("glow")
	end
	-- оболочка лопнула: плазма рвётся во все стороны
	local v = t - T.BLAST
	if v > -0.03 and v < 0.6 then
		local k = smooth(-0.03, 0.04, v) * (1 - smooth(0.1, 0.55, v))
		for i = 1, floor(190 * (0.5 + 0.5 * Core.dense)) do
			local a, h = rnd(i, 51) * TAU, rnd(i, 52) * 1.25 - 0.25
			local c = sqrt(max(0, 1 - h * h))
			local d = vec(cos(a) * c, h, sin(a) * c)
			local sx = unit(cross(d, UP + vec(0.1, 0, 0)))
			local sy = cross(d, sx)
			local r0, r1 = 0.5 + 9 * (1 - exp(-v * 3)), 3 + (6 + 7 * rnd(i, 53)) * (1 - exp(-v * 9)) + v * 5
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				local z = 0.55 * f * (1 + rnd(i, 56))
				local p = o + d * (r0 + (r1 - r0) * f) + sx * (z * sin(f * 7 + i + t * 6)) + sy * (z * cos(f * 6 + i * 2 - t * 5))
				p += (sx * (rnd(i * 7 + q, 57) - 0.5) + sy * (rnd(i * 9 + q, 58) - 0.5)) * (0.7 * sin(f * pi))
				pts[q] = p.y < 0.05 and vec(p.x, 0.05, p.z) or p
				wid[q] = (0.06 + 0.24 * rnd(i, 54) ^ 2) * k * sin(f * pi) ^ 0.6 * (0.6 + 0.6 * rnd(i * 11 + q, 55))
			end
			local kind = i % 6
			line(kind == 0 and "core" or kind < 3 and "cyan" or kind == 3 and "blue" or kind == 4 and "deep" or "void")
		end
		for i = 1, 3 do
			local w = v - 0.05 * (i - 1)
			if w > 0 then
				ring(vec(o.x, 0.4 * i, o.z), UP, 3 + (24 - 5 * i) * (1 - exp(-w * 3.4)), 0.75, i * 41, 1 - w / 0.8, w * 0.6)
			end
		end
		ring(o, look, 2 + 13 * (1 - exp(-v * 4)), 0.5, 77, 1 - max(0, v) / 0.75, v)
	end
	if v > 0 and v < 1.6 then -- крупные разряды из центра, последние идут сквозь дым
		local many = v < 0.5 and 8 or 4
		for i = 1, many do
			local n = floor(t * 6 + rnd(i, 61))
			if rnd(n + i * 3, 62) < 0.85 - 0.35 * v then
				local a = (i + rnd(n + i, 63)) / many * TAU
				local d = x * cos(a) + y * (sin(a) * 0.7 + 0.25)
				bolt(t, o + d * (1 + v * 2), o + d * (7 + 8 * rnd(n + i, 64)), i + 140, 0.11, 0.11 * (1 - v / 1.7), 3, 8)
			end
		end
	end
end

local function motes(t) -- искры в воздухе: синие всю сцену, оранжевые после взрыва
	local k = smooth(0.4, 1, t)
	local o = at(D.root, t) * 0.5 + (t > 2.2 and D.hit * 0.5 or UP * 0)
	for i = 1, floor(80 * Core.dense) do
		local hotOne = i % 2 == 0 and t > T.BLAST + 0.3
		local a, r = rnd(i, 1) * TAU, 2 + 13 * sqrt(rnd(i, 2))
		local rise = (rnd(i, 3) * 9 + t * (0.5 + 1.3 * rnd(i, 4))) % 9
		local q = vec(o.x + cos(a) * r + 0.4 * sin(t + i), rise, o.z + sin(a) * r + 0.4 * cos(t * 0.8 + i))
		local s = (0.018 + 0.03 * rnd(i, 5) ^ 2) * k * sin(rise / 9 * pi) * (0.65 + 0.35 * sin(t * 11 + i * 5)) * (t > 7.5 and 1 - 0.6 * smooth(7.5, 10, t) or 1)
		pts[1], pts[2], wid[1], wid[2] = q, q + vec(0.3 * sin(i), 1, 0.3) * (s * 6), s, s * 0.2
		put(hotOne and "ember" or "spark", pts, wid)
	end
end

function Core.bind(data, moments)
	D, T = data, moments
end
-- draw(краска, точки, ширины): лента к камере. lay(краска, край, край): готовая полоса
function Core.frame(t, from, draw, lay)
	eye, put, sheet = from, draw, lay
	motes(t)
	groundRing(t)
	if not Core.alone then -- герой уже ушёл: горят только следы на земле
		aura(t)
	end
	dash(t)
	windup(t)
	cracks(t)
	crescent(t)
	pressure(t)
	impact(t)
	collapse(t)
	if not Core.alone then
		sword(t)
	end
end
return Core
