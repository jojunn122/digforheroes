--!native
--!optimize 2
-- ОДИН ВЗРЫВ. Вспышка, сфера, лучи, одна ударная волна, распад. Яркость растёт 0.05 секунды и дальше только падает: второго пика нет.
-- normal: нормаль поверхности или nil, если взорвался в воздухе. Тогда шар целый, а на земле ничего не рисуем.
local Paint = require(script.Parent.AzurePaint)
local Config = require(script.Parent.AzureSlashConfig)
local Explosion = { Life = 3.6 }
local N, pts, wid = Paint.N, Paint.pts, Paint.wid
local smooth, rnd, unit, line, flat, bolt, tongue, stroke, ring, burst = Paint.smooth, Paint.rnd, Paint.unit, Paint.line, Paint.flat, Paint.bolt, Paint.tongue, Paint.stroke, Paint.ring, Paint.burst
local vec, cross = vector.create, vector.cross
local sin, cos, clamp, exp, floor, max, min, sqrt, pi = math.sin, math.cos, math.clamp, math.exp, math.floor, math.max, math.min, math.sqrt, math.pi
local TAU = pi * 2
local R = Config.ExplosionRadius
local A, B = table.create(N), table.create(N)
local function V(q)
	return vec(q.X, q.Y, q.Z)
end

-- яркость всего взрыва: от неё берут силу и ленты, и свет, и экран
function Explosion.light(u)
	return u < 0 and 0 or u < 0.05 and u / 0.05 or exp(-(u - 0.05) * 5.2)
end
-- радиус энергетической сферы
function Explosion.reach(u)
	return R * (1 - exp(-max(0, u) * 13))
end
-- оси взрыва: верх по нормали, а в воздухе по полёту
function Explosion.new(id, at, normal, kind, dir, now)
	local up = normal or Vector3.yAxis
	local side = math.abs(up.Y) > 0.95 and Vector3.xAxis or up:Cross(Vector3.yAxis).Unit
	return { id = id, at = at, normal = normal, kind = kind, dir = dir, t0 = now, frame = CFrame.fromMatrix(at, side, up, side:Cross(up)), seed = (#id * 37 + math.floor(math.abs(at.X * 7 + at.Z * 3))) % 997 }
end

function Explosion.draw(e, now)
	local u = now - e.t0
	if u < 0 or u > Explosion.Life then
		return
	end
	local seed = e.seed
	local f = e.frame
	local ex, ey, ez = V(f.RightVector), V(f.UpVector), V(f.LookVector)
	local ground = e.normal ~= nil
	local c = V(e.at)
	local o = ground and c + ey * 3 or c
	local look = unit(Paint.eye() - o)
	local x = unit(cross(math.abs(look.y) > 0.95 and vec(1, 0, 0) or vec(0, 1, 0), look))
	local y = cross(look, x)
	local power = Explosion.light(u)
	local low = ground and -0.04 or -1 -- ниже земли не рисуем
	local S = R / 9

	-- тёмная выжженная земля и трещины
	if ground then
		local burn = smooth(0.03, 0.12, u) * (1 - smooth(2.3, 3.5, u))
		for i = 1, 34 do
			local a = i / 34 * TAU + rnd(i + seed, 1) * 0.2
			local d = ex * cos(a) + ez * sin(a)
			local l = (7 + 11 * rnd(i + seed, 2)) * smooth(0, 0.16, u)
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				pts[q], wid[q] = c + d * (l * k), 1.5 * burn * (1 - k) ^ 0.7 * min(1, k * 3 + 0.3)
			end
			flat("void", 1, ey, 0.05)
		end
		local glow = smooth(0.02, 0.06, u) * (0.22 + 0.78 * exp(-u * 1.7)) * (1 - smooth(1.5, 2.6, u))
		if glow > 0.01 then
			for i = 1, 19 do
				local a = i / 19 * TAU + rnd(i + seed, 3) * 0.28
				local long = 15 + 21 * rnd(i + seed, 4)
				local front = u * 190
				local p, bend = c, a
				for part = 1, 3 do -- ломаный путь из трёх кусков, у второго отходит ветка
					local from = p
					local l = long / 3
					local dir = ex * cos(bend) + ez * sin(bend)
					local away = ex * -sin(bend) + ez * cos(bend)
					for q = 1, N do
						local k = (q - 1) / (N - 1)
						local far = (part - 1 + k) * l
						pts[q] = from + dir * (l * k) + away * ((rnd(i * 31 + part * 7 + q + seed, 5) - 0.5) * 1.1 * min(1, 5 * k, 5 * (1 - k)))
						wid[q] = 0.3 * glow * smooth(0, 3, front - far) * (1.1 - far / long) * (0.55 + 0.9 * rnd(i * 17 + q + part, 6))
					end
					p = pts[N]
					flat("glow", 4, ey, 0.09)
					flat("blue", 1.5, ey, 0.11)
					flat("cyan", 0.8, ey, 0.13)
					if glow > 0.4 then
						flat("core", 0.4, ey, 0.15)
					end
					if part == 2 then
						local g = bend + (rnd(i, 7) < 0.5 and 0.8 or -0.8)
						local go = ex * cos(g) + ez * sin(g)
						for q = 1, N do
							local k = (q - 1) / (N - 1)
							pts[q] = from + go * (l * 0.9 * k) + dir * ((rnd(i * 23 + q, 8) - 0.5) * 0.9 * min(1, k * 4))
							wid[q] = 0.16 * glow * smooth(0, 3, front - l * (1 + k)) * (1 - k)
						end
						flat("blue", 1.5, ey, 0.1)
						flat("cyan", 0.7, ey, 0.12)
					end
					bend += (rnd(i * 5 + part + seed, 9) - 0.5) * 0.9
				end
			end
		end
	end

	-- искры: вылетают один раз
	burst(u, o, 340, 95, 38, seed + 1, 1.0, 0.16, ground and 0.05 or 1, "spark", { ex, ey, ez })
	burst(u - 0.03, o, 120, 46, 24, seed + 9, 2.2, 0.12, ground and 0 or 1, "ember", { ex, ey, ez })
	if u > 1.5 then
		return
	end
	local function up(d) -- направление выше земли
		local h = vector.dot(d, ey)
		return h < low and unit(d - ey * (h - 0.05)) or d
	end

	-- лучи из ядра
	local rays = smooth(0.008, 0.05, u) * (1 - smooth(0.16, 0.5, u))
	if rays > 0.01 then
		for i = 1, 17 do
			local a = i / 17 * TAU + (rnd(i + seed, 11) - 0.5) * 0.3
			local d = up(unit(x * cos(a) + y * sin(a) + look * (0.6 * (rnd(i + seed, 12) - 0.35))))
			local long = (34 + 44 * rnd(i + seed, 13)) * smooth(0, 0.07, u)
			local side = unit(cross(d, look))
			local w = (0.6 + 3.4 * rnd(i + seed, 14) ^ 2) * rays
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				local p, h = o + d * (1 + long * k), w * (0.05 + 1.1 * k) * min(1, (1 - k) * 5) -- к концу луч сходится
				A[q], B[q] = p - side * h, p + side * h
				pts[q], wid[q] = p, (0.1 + 0.16 * rnd(i, 15)) * rays * (1 - 0.6 * k)
			end
			Paint.lay("beam", A, B)
			line("core", 0.9)
			line("cyan", 2)
		end
	end

	-- ослепительное ядро: колючая звезда, одна
	local star = smooth(0, 0.045, u) * (1 - smooth(0.1, 0.46, u))
	if star > 0.01 then
		for i = 1, 96 do
			local a, h = rnd(i + seed, 21) * TAU, rnd(i + seed, 22) * 2 - 1
			local r = sqrt(1 - h * h)
			local d = up(x * (cos(a) * r) + y * (sin(a) * r) + look * (h * 0.6 + 0.35))
			local long = (5.5 + 12 * rnd(i, 23) ^ 2) * star
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				pts[q], wid[q] = o + d * (long * k), 2.1 * star * (1 - k) ^ 1.1
			end
			line(i % 5 == 0 and "cyan" or "core")
		end
		for q = 1, N do
			local k = (q - 1) / (N - 1) * 2 - 1
			pts[q], wid[q] = o + x * (k * 13 * star), 13 * star * sqrt(max(0, 1 - k * k))
		end
		line("glow")
	end

	-- сфера: рваная сеть, чёрные и синие потоки, край из мазков воздуха. К 0.65 с рассыпается
	local shell = smooth(0.02, 0.07, u) * (1 - smooth(0.26, 0.66, u))
	local r0 = Explosion.reach(u) + max(0, u - 0.3) * 16
	if shell > 0.01 then
		for i = 1, 58 do
			local a, h = rnd(i + seed, 31) * TAU, low + (0.95 - low) * rnd(i + seed, 32)
			local da, dh = (rnd(i, 33) - 0.5) * 1.5, (rnd(i, 34) - 0.5) * 0.9
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				local b = a + da * k + 0.07 * (rnd(i * 13 + q, 35) - 0.5)
				local g = clamp(h + dh * k + 0.05 * (rnd(i * 17 + q, 36) - 0.5), max(low, -0.99), 0.99)
				local r = sqrt(1 - g * g) * r0
				pts[q] = c + ex * (cos(b) * r) + ey * (g * r0) + ez * (sin(b) * r)
				wid[q] = 0.16 * shell * (0.5 + rnd(i * 13 + q, 37)) * min(1, 6 * k, 6 * (1 - k))
			end
			line(i % 3 == 0 and "core" or i % 3 == 1 and "cyan" or "deep")
		end
		for i = 1, 46 do
			local h = low + (0.9 - low) * rnd(i + seed, 41)
			local r = sqrt(1 - h * h) * r0 * (0.55 + 0.42 * rnd(i, 42))
			local kind = i % 4
			stroke(kind == 0 and "blue" or kind == 1 and "deep" or "void", c + ey * (h * r0 * 0.9), unit(ex + ey * (0.4 * sin(i * 2.2))), unit(ez + ey * (0.4 * cos(i * 1.7))), r, rnd(i + seed, 43) * TAU + u * (5 + 4 * rnd(i, 44)), 0.5 + 0.9 * rnd(i, 45), 0.75 * shell * (0.3 + rnd(i, 46)))
		end
		local flatOn = ground and math.abs(vector.dot(look, ey)) > 0.6 -- смотрим прямо в стену или сверху в кратер: край рисуем кругом
		local rx = flatOn and ex or ground and unit(x - ey * vector.dot(x, ey)) or x
		local ry = flatOn and ez or ground and ey or y
		for i = 1, 22 do
			local a0 = ground and not flatOn and pi * (0.02 + 0.86 * rnd(i + seed, 47)) or TAU * rnd(i + seed, 47)
			stroke("air", c, rx, ry, r0 * (0.98 + 0.13 * rnd(i, 48)), a0, 0.25 + 0.5 * rnd(i, 49), (0.25 + 0.7 * rnd(i, 50) ^ 2) * shell)
		end
		for i = 1, 9 do -- зарево внутри
			local a = i / 9 * (ground and not flatOn and pi or TAU)
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				pts[q] = c + (rx * cos(a) + ry * sin(a)) * (r0 * (0.1 + 0.8 * k))
				wid[q] = r0 * 0.2 * shell * sin(k * pi) ^ 0.7
			end
			line("glow")
		end
	end

	-- плазма рвётся наружу: чёрные, синие и белые клочья
	local torn = smooth(0.03, 0.09, u) * (1 - smooth(0.22, 0.85, u))
	if torn > 0.01 then
		for i = 1, floor(260 * (0.45 + 0.55 * Paint.dense)) do
			local a, h = rnd(i + seed, 51) * TAU, low + (1 - low) * rnd(i + seed, 52)
			local r = sqrt(max(0, 1 - h * h))
			local d = ex * (cos(a) * r) + ey * h + ez * (sin(a) * r)
			local sx = unit(cross(d, math.abs(d.y) > 0.9 and vec(1, 0, 0) or vec(0, 1, 0)))
			local sy = cross(d, sx)
			local r1, r2 = 2 + 34 * (1 - exp(-u * 3.4)), (18 + 32 * rnd(i, 53)) * (1 - exp(-u * 10)) + u * 12
			for q = 1, N do
				local k = (q - 1) / (N - 1)
				local z = 2.2 * k * (1 + rnd(i, 54))
				pts[q] = c + d * (r1 * 0.6 + max(0, r2 - r1 * 0.6) * k) + sx * (z * sin(k * 7 + i + u * 9) + (rnd(i * 7 + q, 55) - 0.5) * 2.6 * sin(k * pi)) + sy * (z * cos(k * 6 + i * 2 - u * 8) + (rnd(i * 9 + q, 56) - 0.5) * 2.6 * sin(k * pi))
				wid[q] = (0.14 + 0.62 * rnd(i, 57) ^ 2) * torn * sin(k * pi) ^ 0.6 * (0.6 + 0.6 * rnd(i * 11 + q, 58))
			end
			local kind = i % 7
			line(kind == 0 and "core" or kind < 3 and "cyan" or kind == 3 and "blue" or kind == 4 and "deep" or kind == 5 and "void" or "dark")
		end
	end

	-- разветвлённые молнии из центра, только пока взрыв живёт
	if u < 0.75 then
		for i = 1, 11 do
			local n = floor(u * 9 + rnd(i, 61))
			if rnd(n + i * 3 + seed, 62) < 0.9 - 0.8 * u then
				local a = (i + rnd(n + i, 63)) / 11 * TAU
				local d = up(unit(x * cos(a) + y * sin(a)))
				bolt(u, o + d * (3 + r0 * 0.2), o + d * (r0 * (0.7 + 0.55 * rnd(n + i, 64)) + 4), i + seed, 0.1, 0.42 * (1 - u / 0.8), 3, 9)
			end
		end
	end

	-- одна ударная волна. В воздухе кольцо встаёт поперёк полёта
	if u < 0.95 then
		local k = 1 - u / 0.95
		local axis = ground and ey or V(e.dir)
		ring(ground and c + ey * 0.8 or c, axis, 4 + 62 * (1 - exp(-u * 4.2)), 2.1, seed + 77, k * smooth(0, 0.05, u), u * 0.5)
	end
	return power, S
end
return Explosion
