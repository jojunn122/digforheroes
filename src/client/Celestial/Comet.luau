--!native
--!optimize 2
-- СНАРЯД: золотая комета. Белое ядро, плазма, синяя сеть, фронт сжатого воздуха спереди, хвост, кольца воздуха, чёрные клочья.
-- Хвост не длиннее пройденного пути и гаснет сам: связи с героем нет.
local Paint = require(script.Parent.Parent.Azure.Paint)
local Orb = require(script.Parent.Orb)
local Comet = { R = 6.2 }
local N, pts, wid = Paint.N, Paint.pts, Paint.wid
local smooth, rnd, unit, line, bolt, ring, burst = Paint.smooth, Paint.rnd, Paint.unit, Paint.line, Paint.bolt, Paint.ring, Paint.burst
local vec, cross = vector.create, vector.cross
local sin, cos, exp, floor, max, min, pi = math.sin, math.cos, math.exp, math.floor, math.max, math.min, math.pi
local TAU, UP = pi * 2, vec(0, 1, 0)
local function V(q)
	return vec(q.X, q.Y, q.Z)
end
-- где ядро в секунду age
function Comet.at(p, age)
	return p.from:Lerp(p.to, math.clamp(age / p.fly, 0, 1))
end
-- p: { from, to, dir, fly, t0, seed, born: с каким радиусом вылетел }
function Comet.draw(p, now)
	local age = now - p.t0
	local over = max(0, age - p.fly) -- уже взорвался: хвост дотаивает
	local left = 1 - smooth(0, 0.34, over)
	if age < 0 or left <= 0 then
		return
	end
	local long = (p.to - p.from).Magnitude
	local gone = long * min(1, age / p.fly)
	local o, dir = V(Comet.at(p, age)), V(p.dir)
	local R = (p.born + (Comet.R - p.born) * smooth(0, 0.12, age)) * (over > 0 and 0.8 or 1)
	local x = unit(cross(dir, math.abs(dir.y) > 0.9 and vec(1, 0, 0) or UP))
	local y = cross(dir, x)
	local seed = p.seed
	local tail = min(gone, 52)
	-- тело и хвост одной струёй: обтекает ядро спереди и сходится сзади
	for i = 1, floor(230 * (0.45 + 0.55 * Paint.dense)) do
		local a0, f = rnd(i, 1) * TAU, 0.18 + 0.82 * rnd(i, 2) ^ 0.7
		local l = (R * 1.2 + tail * (0.35 + 0.65 * rnd(i, 3))) * (1.15 - 0.35 * f)
		local flow = now * (9 + 8 * rnd(i, 4)) + i
		local twist = (rnd(i, 5) - 0.3) * 1.6
		local pick = rnd(i, 6)
		local ink = f < 0.42 and (pick < 0.75 and "sun" or "gold") or f < 0.75 and (pick < 0.3 and "sun" or pick < 0.75 and "gold" or "amber") or pick < 0.35 and "gold" or pick < 0.7 and "amber" or pick < 0.82 and "void" or pick < 0.93 and "air" or "cyan"
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local s = u ^ 1.5
			local r = R * f * sin(min(1, s * 5 + 0.06) * pi / 2) * (1 - 0.72 * s) + 0.5 * sin(u * 8 - flow) * u
			local a = a0 + twist * s + 0.12 * sin(u * 6 - flow * 0.7)
			pts[q] = o + dir * (R * (1 - 0.35 * f) * 0.9 - l * s) + (x * cos(a) + y * sin(a)) * r
			wid[q] = R * (0.014 + 0.06 * rnd(i, 7) ^ 2) * (1 + 1.1 * max(0, 1 - u * 4)) * left * min(1, u * 7 + 0.15) * (1 - u) ^ 0.8 * (f < 0.42 and 1.5 or 1)
		end
		line(ink)
	end
	-- чёрные жгуты вьются вокруг хвоста
	for i = 1, 9 do
		for q = 1, N do
			local u = (q - 1) / (N - 1)
			local a = i / 9 * TAU + u * 4 - now * 9
			local r = R * (0.75 + 0.5 * sin(u * 5 + i)) * (1 - 0.3 * u)
			pts[q] = o - dir * (tail * 1.05 * u) + (x * cos(a) + y * sin(a)) * r
			wid[q] = R * 0.02 * left * sin(u * pi) ^ 0.7
		end
		line(i % 3 == 0 and "dark" or "void")
	end
	if over <= 0 then
		local fx = Orb.face(o)
		local look = unit(Paint.eye() - o)
		Orb.disc("gold", o + look * (R * 0.8), fx, R * 0.66)
		Orb.disc("sun", o + look * (R * 0.9), fx, R * 0.56)
		local fy = cross(look, fx)
		for i = 1, 34 do -- ослепительная голова: иглы во все стороны, длиннее назад
			local a = i / 34 * TAU + now * 2
			local d = fx * cos(a) + fy * sin(a)
			d = unit(d - dir * 0.35)
			local l = R * (0.9 + 0.9 * rnd(i + floor(now * 20), 17))
			for q = 1, N do
				local u = (q - 1) / (N - 1)
				pts[q], wid[q] = o + look * (R * 0.7) + d * (l * u), R * 0.1 * (1 - u)
			end
			line(i % 3 == 0 and "gold" or "sun")
		end
		-- фронт сжатого воздуха: чаша впереди
		for i = 1, 22 do
			local a = i / 22 * pi + 0.1 * rnd(i, 11)
			local side = x * cos(a) + y * sin(a)
			local from, to = -1.25 + 1.4 * rnd(i, 12), 1.25 - 1.4 * rnd(i, 13)
			local r = R * (1.5 + 0.25 * rnd(i, 14))
			for q = 1, N do
				local u = (q - 1) / (N - 1)
				local b = from + (to - from) * u
				pts[q] = o + dir * (r * cos(b)) + side * (r * sin(b))
				wid[q] = R * 0.03 * sin(u * pi) ^ 0.8 * (0.4 + rnd(i, 15))
			end
			line("air")
		end
		for i = 1, 6 do -- сеть разрядов вокруг ядра
			local n = floor(now * 15 + rnd(i, 21))
			local a = rnd(n + i * 5, 22) * TAU
			local b = a + 1 + rnd(n + i, 23) * 1.4
			bolt(now, o + dir * (R * 0.7) + (x * cos(a) + y * sin(a)) * (R * 0.6), o - dir * (R * (0.4 + 2 * rnd(n, 24))) + (x * cos(b) + y * sin(b)) * (R * 1.15), i + seed, 0.17, 0.12, 2, 15, i % 3 == 0 and Orb.HOT or Orb.COLD)
		end
	end
	-- кольца воздуха остаются позади и расходятся
	for i = 0, 2 do
		local back = long * min(1, (i * 0.085 + 0.03) / p.fly)
		local u = age - back / long * p.fly
		if u > 0 and u < 0.42 then
			ring(V(p.from) + dir * back, dir, R * (0.9 + 1.5 * (1 - exp(-u * 7))), 1.5, seed + i * 9, (1 - u / 0.42) * left, age * 3)
		end
	end
	-- искры отрываются и остаются там, где их бросили
	for i = 1, floor(130 * Paint.dense) do
		local life = 0.3 + 0.5 * rnd(i, 41)
		local u = age - rnd(i, 42) * p.fly
		if u > 0 and u < life then
			local a = rnd(i, 43) * TAU
			local v = (x * cos(a) + y * sin(a)) * (8 + 26 * rnd(i, 44)) + dir * (30 * (rnd(i, 45) - 0.2))
			local e = (1 - exp(-u * 3)) / 3
			local at = V(p.from) + dir * (long * rnd(i, 42)) + v * e - UP * (9 * u * u)
			local s = 0.11 * (0.4 + rnd(i, 46)) * (1 - u / life) ^ 0.6
			pts[1], pts[2], wid[1], wid[2] = at, at - v * (0.05 * exp(-u * 3)), s, s * 0.2
			Paint.dot(i % 4 == 0 and "ember" or "mote")
		end
	end
	if age < 0.2 then -- выпуск: рвётся кольцо оболочки, хлопок воздуха
		local u = age / 0.2
		ring(V(p.from), dir, 3 + 15 * (1 - exp(-age * 16)), 1, seed, 1 - u, age * 4)
		burst(age, V(p.from), 90, 60, 14, seed, 0.35, 0.09, 1, "mote")
	end
end
return Comet
