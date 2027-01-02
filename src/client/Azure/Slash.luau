--!native
--!optimize 2
-- ВИД УДАРА И ПОЛЁТА: энергия на клинке, след взмаха, летящий полумесяц со всеми слоями, дорожка по земле.
-- Полумесяц ровный по размеру всю дорогу: движется энергия вдоль него, а не он сам.
local Paint = require(script.Parent.Paint)
local VFX = {}
local N, pts, wid = Paint.N, Paint.pts, Paint.wid
local smooth, rnd, unit, line, flat, bolt, tongue, stroke, ring, burst = Paint.smooth, Paint.rnd, Paint.unit, Paint.line, Paint.flat, Paint.bolt, Paint.tongue, Paint.stroke, Paint.ring, Paint.burst
local vec, cross, mag = vector.create, vector.cross, vector.magnitude
local sin, cos, clamp, exp, floor, max, min, pi = math.sin, math.cos, math.clamp, math.exp, math.floor, math.max, math.min, math.pi
local REL = 0.8 -- выпуск разреза, как в AzureClip
local function V(q)
	return vec(q.X, q.Y, q.Z)
end

-- ------------------------------------------------ замах: энергия копится на клинке. blade(t) даёт рукоять и три точки лезвия
function VFX.charge(t, blade, chest, seed, rel)
	local REL = rel or REL
	local k = smooth(0, 0.16, t) * (1 - smooth(REL + 0.1, 1.3, t))
	if k < 0.02 then
		return
	end
	local _, a, m, c = blade(t)
	a, m, c = V(a), V(m), V(c)
	local reach = smooth(0, 0.34, t)
	local function at(s)
		s *= reach
		return s < 0.5 and a + (m - a) * (s * 2) or m + (c - m) * (s * 2 - 1)
	end
	for q = 1, N do
		local u = (q - 1) / (N - 1)
		pts[q] = at(u)
		wid[q] = (0.045 + 0.018 * sin(u * 9 - t * 40)) * k * min(1, (1 - u) * 6 + 0.1, u * 8 + 0.3)
	end
	line("glow", 7)
	line("cyan", 1.8)
	line("core", 0.8)
	local many = t < REL and 2 + floor(5 * smooth(0.15, 0.7, t)) or 2
	for i = 1, many do
		local n = floor(t * 14 + rnd(i, 2))
		local s = rnd(n + i * 5, 3) * 0.55
		bolt(t, at(s), at(min(1, s + 0.3 + 0.4 * rnd(n + i, 4))) + vec(rnd(n + i, 5) - 0.5, rnd(n + i, 6) - 0.3, rnd(n + i, 7) - 0.5) * 0.5, i + seed, 0.14, 0.03 * k, 1, 14)
	end
	if t < REL then -- сила стягивается к мечу
		local pull = smooth(0.06, 0.45, t) * (1 - smooth(REL - 0.06, REL, t))
		for i = 1, floor(26 * Paint.dense) do
			local f = (t * 2.6 + rnd(i, 8)) % 1
			local d = unit(vec(rnd(i, 9) - 0.5, rnd(i, 10) - 0.4, rnd(i, 11) - 0.5))
			local to = at(rnd(i, 12))
			local r = (1 - f) ^ 1.6 * (2.5 + 3 * rnd(i, 13))
			pts[1], pts[2] = to + d * r, to + d * (r + 0.5 + r * 0.25)
			wid[1], wid[2] = 0.035 * pull * sin(f * pi), 0.006
			Paint.dot("spark")
		end
		local o = V(chest)
		for i = 1, floor(18 * Paint.dense) do
			local g = rnd(i, 14) * pi * 2
			tongue(t, function()
				return o + vec(cos(g) * 0.9, -1.6 + 2 * rnd(i, 15), sin(g) * 0.9)
			end, i + seed, 0.35 + 0.3 * rnd(i, 16), vec(cos(g) * 1.4, 4 + 3 * rnd(i, 17), sin(g) * 1.4), 1, 0.16 * pull, 1.2, i % 4 == 0 and "void" or i % 4 == 1 and "deep" or "blue", i % 4 == 3 and "cyan" or nil)
		end
	end
end

-- ------------------------------------------------ след взмаха: поверхность, которую прошло лезвие. Гаснет, как только разрез ушёл
local T0 = 0.67
-- from и rel: когда начался взмах и когда выпуск, если это не Azure Slash
function VFX.swing(t, blade, from, rel)
	local T0, REL = from or T0, rel or REL
	if t < T0 + 0.01 or t > REL + 0.14 then
		return
	end
	local now = min(t, REL)
	local fade = 1 - smooth(REL, REL + 0.13, t)
	local grid = table.create(N)
	for k = 1, N do
		local q = T0 + (now - T0) * (k - 1) / (N - 1)
		local g, a, _, c = blade(q)
		g, a, c = V(g), V(a), V(c)
		local ext = 1 + 0.55 * smooth(T0, REL, q)
		grid[k] = { g + (a - g) * 1.1, g + (c - g) * ext }
	end
	local function place(a, s)
		local f = clamp(a, 0, 1) * (N - 1)
		local i = min(floor(f), N - 2)
		local p, c = grid[i + 1], grid[i + 2]
		local u = f - i
		return (p[1] + (p[2] - p[1]) * s) * (1 - u) + (c[1] + (c[2] - c[1]) * s) * u
	end
	local birth = smooth(T0, T0 + 0.05, t) * fade
	for i = 1, floor(130 * (0.5 + 0.5 * Paint.dense)) do
		local s = 1 - rnd(i, 1) ^ 1.5
		local long = 0.3 + 0.5 * rnd(i, 2)
		local a0 = (rnd(i, 3) + t * 2.2) % 1 * (1 + long) - long
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = clamp(a0 + long * u, 0, 1)
			pts[q] = place(a, s)
			wid[q] = (0.05 + 0.2 * rnd(i, 4) ^ 2) * birth * a ^ 0.7 * sin(u * pi) ^ 0.55
		end
		local pick = rnd(i, 5)
		line(s > 0.84 and (pick < 0.65 and "core" or "cyan") or s > 0.5 and (pick < 0.3 and "cyan" or pick < 0.75 and "blue" or "void") or pick < 0.35 and "blue" or pick < 0.7 and "deep" or "void")
	end
	for i = 1, 4 do
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			pts[q], wid[q] = place(u, 1 - 0.03 * (i - 1)), (0.2 - 0.03 * i) * birth * u ^ 0.8
		end
		line(i < 3 and "core" or "cyan")
	end
end

-- ------------------------------------------------ летящий полумесяц
local H, LONG, THICK = 11, 10, 1.2
-- НАКЛОН (владелец, 2027-01-01: «сильнее»): ROLL кладёт дугу набок, FACE поворачивает её плоскостью к тому, кто стоит сзади, иначе видна только тонкая кромка
local ROLL, FACE = 0.85, 0.72
-- a 0..1 сверху вниз, s 0 внутренний край, 1 режущая кромка, side: в какую сторону разошлись слои
local function arc(o, a, s, side)
	local ph = (0.5 - a) * pi * 0.98
	local w = max(0, cos(ph)) ^ 0.75
	local depth = (1 - min(s, 1)) * w
	return o.at + o.up * (sin(ph) * H * (1 - 0.1 * depth)) + o.deep * ((cos(ph) - 0.62) * LONG - depth * LONG * 0.72) + o.right * (side * 1.5 * THICK * depth ^ 0.8), w
end
-- p: { from, to, dir, right, fly, t0, seed, lift }: летит из руки прямо в точку удара
function VFX.slash(p, now)
	local age = now - p.t0
	if age < 0 then
		return
	end
	local speed = (p.to - p.from).Magnitude / p.fly
	local gone = min(age, p.fly) * speed
	local tilt = CFrame.fromAxisAngle(p.dir, -ROLL)
	local side = tilt * p.right
	local up = side:Cross(p.dir).Unit
	local lie = CFrame.fromAxisAngle(up, side.Y > 0 and FACE or -FACE) -- рога дуги уходят назад и вверх: сзади и сверху видно её всю
	local o = { at = V(p.from + p.dir * gone) + vec(0, p.lift * smooth(0, 0.5, age / p.fly), 0), dir = V(p.dir), up = V(up), right = V(lie * side), deep = V(lie * p.dir) }
	local S = H / 6
	local flow, seed = now * 2.4, p.seed
	local dir = o.dir
	-- зарево
	for i = 1, 3 do
		for q = 1, N do
			local c, w = arc(o, 0.02 + 0.96 * (q - 1) / (N - 1), 1 - 0.12 * i, 0)
			pts[q], wid[q] = c, (0.5 + 0.4 * i) * w * S
		end
		line("glow")
	end
	-- струи: каждая скользит вдоль дуги и сносится назад
	for i = 1, floor(250 * (0.45 + 0.55 * Paint.dense)) do
		local s = 1 - rnd(i, 1) ^ 1.6
		local long = 0.12 + 0.3 * rnd(i, 2)
		local a0 = (rnd(i, 3) + flow * (0.7 + 0.6 * rnd(i, 4))) % 1 * (1 + long) - long
		local side = (i % 2 == 0 and 1 or -1) * (0.75 + 0.25 * rnd(i, 5))
		local pick = rnd(i, 6)
		local fine = i % 2 == 0
		local ink
		if s > 0.86 then
			ink = pick < 0.6 and "core" or "cyan"
		elseif s > 0.62 then
			ink = pick < 0.2 and "core" or pick < 0.6 and "cyan" or pick < 0.9 and "blue" or "void"
		elseif s > 0.34 then
			ink = pick < 0.28 and "cyan" or pick < 0.68 and "blue" or pick < 0.9 and "deep" or "void"
		else
			ink = pick < 0.1 and "cyan" or pick < 0.42 and "blue" or pick < 0.78 and "deep" or pick < 0.9 and "dark" or "void"
		end
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local c, w = arc(o, clamp(a0 + long * u, 0, 1), s, side)
			pts[q] = c - dir * ((1 - s) * 0.8 * u)
			wid[q] = 0.3 * (fine and 0.16 or 0.18 + 0.62 * rnd(i, 7) ^ 2) * S * w * sin(u * pi) ^ 0.55
		end
		line(ink)
	end
	-- режущая кромка: спереди резкая, белая
	for i = 1, 7 do
		for q = 1, N do
			local a = 0.02 + 0.96 * (q - 1) / (N - 1)
			local c, w = arc(o, a, 1 - 0.045 * (i - 1), i % 2 == 0 and 1 or -1)
			pts[q], wid[q] = c, (0.34 - 0.03 * i) * w ^ 1.5 * S * (0.88 + 0.12 * sin(a * 30 - now * 50 + i))
		end
		line(i < 5 and "core" or "cyan")
	end
	-- длинные следы позади: сначала коротки, он только что родился
	local long = min(gone, 24)
	if long > 0.5 then
		for i = 1, floor(64 * (0.4 + 0.6 * Paint.dense)) do
			local a = 0.03 + 0.94 * rnd(i, 11)
			local c, w = arc(o, a, 0.15 + 0.75 * rnd(i, 12), (rnd(i, 13) - 0.5) * 2)
			local l = long * (0.3 + 0.7 * rnd(i, 14)) * (0.5 + 0.5 * w)
			for q = 1, N do
				local u = (q - 1) / (N - 1)
				local wave = sin(u * 7 + now * 31 + i * 2) * 0.35 * u
				pts[q] = c - dir * (l * u) + o.up * (wave * (1 + rnd(i, 15))) + o.right * (sin(u * 5 - now * 27 + i) * 0.35 * u)
				wid[q] = (0.05 + 0.2 * rnd(i, 16) ^ 2) * S * (0.35 + w) * (1 - u) ^ 1.1 * min(1, u * 8 + 0.4)
			end
			local k = i % 6
			line(k == 0 and "void" or k == 1 and "cyan" or k == 2 and "dark" or k == 3 and "deep" or "blue")
		end
	end
	-- воздух: расходится скулами от кромки
	for i = 1, 16 do
		local side = i % 2 == 0 and 1 or -1
		local a = 0.14 + 0.72 * rnd(i, 21)
		local c = arc(o, a, 1, 0)
		local l = min(long + 2, 9 + 8 * rnd(i, 22))
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			pts[q] = c + dir * (0.5 - l * u) + o.right * (side * (0.3 + 3.4 * u ^ 0.6)) + o.up * ((0.5 - a) * 5 * u)
			wid[q] = 0.05 * S * sin(u * pi) ^ 0.8 * (0.4 + rnd(i, 23))
		end
		line("air")
	end
	-- молнии по кромке
	for i = 1, 5 do
		local n = floor(now * 11 + rnd(i, 31))
		if rnd(n + i * 7 + seed, 32) < 0.7 then
			local a = 0.06 + 0.66 * rnd(n + i, 33)
			local c, d = arc(o, a, 1, 0), arc(o, min(0.97, a + 0.14 + 0.18 * rnd(n + i, 34)), 1, 0)
			bolt(now, c + dir * 0.5, d + dir * 0.5, i + seed, 0.15, 0.065, 2, 14)
		end
	end
	for i = 1, 2 do
		local n = floor(now * 9 + i * 0.4)
		if rnd(n + i * 3 + seed, 35) < 0.6 then
			local c = arc(o, rnd(n + i, 36), 0.5, 1)
			bolt(now, c, c - dir * min(long + 1, 9) + o.right * ((rnd(n, 37) - 0.5) * 7) + o.up * ((rnd(n, 38) - 0.5) * 4), i + seed + 7, 0.13, 0.06, 2, 12)
		end
	end
	-- частицы отрываются и остаются в воздухе там, где их бросили
	for i = 1, floor(90 * Paint.dense) do
		local life = 0.25 + 0.3 * rnd(i, 41)
		local u = (now / life + rnd(i, 42)) % 1 * life
		local then_ = age - u
		if then_ > 0 then
			local c = arc(o, rnd(i, 43), 0.3 + 0.7 * rnd(i, 44), 0) - dir * (gone - min(age - u, p.fly) * speed)
			local v = dir * (22 + 26 * rnd(i, 45)) + o.right * ((rnd(i, 46) - 0.5) * 16) + o.up * ((rnd(i, 47) - 0.5) * 12)
			local q = c + v * u
			local s = 0.075 * (0.4 + rnd(i, 48)) * (1 - u / life) ^ 0.6
			pts[1], pts[2], wid[1], wid[2] = q, q - v * 0.03, s, s * 0.2
			Paint.dot("spark")
		end
	end
	if age < 0.16 then -- выпуск: хлопок воздуха, дальше ничего не ждёт
		local u = age / 0.16
		ring(V(p.from), dir, 1.5 + 7 * (1 - exp(-age * 24)), 0.34, seed, 1 - u, age * 4)
		burst(age, V(p.from), 70, 34, 10, seed, 0.3, 0.05, 1)
	end
end

-- ------------------------------------------------ дорожка по земле: marks это точки под разрезом, которые он уже прошёл
function VFX.wake(marks, now)
	for k, m in marks do
		local u = now - m.t
		if u >= 0 and u < 1.7 then
			local glow = min(1, u * 40) * (1 - smooth(0.25, 1.6, u))
			local n, at = V(m.normal), V(m.at)
			local back = k > 1 and marks[k - 1].piece == m.piece and V(marks[k - 1].at) or at - V(m.dir) * 2
			local d = at - back
			local side = unit(cross(d, n))
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				local e = min(1, 5 * f, 5 * (1 - f))
				pts[q] = back + d * f + side * ((rnd(k * 13 + q, 1) - 0.5) * 0.7 * e)
				wid[q] = 0.2 * m.power * glow * (0.5 + rnd(k * 17 + q, 2))
			end
			flat("glow", 4.5, n, 0.05)
			flat("blue", 1.5, n, 0.07)
			flat("core", 0.5, n, 0.1)
			for s = -1, 1, 2 do -- короткие боковые трещины
				local r = (1.6 + 3.4 * rnd(k, 3 + s)) * m.power
				local go = unit(side * s + unit(d) * (0.5 - rnd(k, 6 + s)))
				for q = 1, N do
					local f = (q - 1) / (N - 1)
					pts[q] = at + go * (r * f) + unit(d) * ((rnd(k * 19 + q + s, 4) - 0.5) * 0.5 * min(1, f * 4))
					wid[q] = 0.1 * glow * (1 - f) * m.power
				end
				flat("blue", 1.6, n, 0.06)
				flat("cyan", 0.7, n, 0.08)
			end
			if u < 0.5 then
				burst(u, at + n * 0.1, 7, 13, 42, k * 7, 0.45, 0.05, 0, "spark")
				if k % 2 == 0 then
					local g = rnd(k, 9) * pi * 2
					bolt(now, at, at + side * (cos(g) * 3.4) + n * (0.3 + 1.4 * rnd(k, 10)) + unit(d) * (sin(g) * 2), k, 0.17, 0.045 * (1 - u * 2), 1, 15)
				end
			end
		end
	end
end
VFX.Release, VFX.Swing = REL, T0
return VFX
