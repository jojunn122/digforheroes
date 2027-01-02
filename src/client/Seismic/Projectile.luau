-- СФЕРА ЛЕТИТ. Место считается одной строкой: откуда + направление * скорость * время. Ни тяжести, ни покачивания, ни наведения: на любой частоте кадров она там же.
-- Диаметр постоянный. Позади остаются кольца давления и короткие линии, они сразу тают. Земля под ней приподнимается, трескается и опускается.
return function(Fx, Config, env, Fist)
	local Projectile = {}
	local Forms, Light, kit, Swell, S = Fx.Forms, Fx.Light, Fx.kit, env.Swell, env.S
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local HIDE = CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local ss = Forms.ss
	local rng = Random.new()

	-- где центр через age секунд после выпуска
	function Projectile.at(p, age)
		return p.from + p.dir * p.speed * math.clamp(age, 0, p.fly)
	end

	-- o: from, to, fly (сколько лететь), R, hero, q
	function Projectile.launch(o)
		local way = o.to - o.from
		local dir = way.Magnitude > 0.05 and way.Unit or V(0, 0, -1)
		local p = { from = o.from, to = o.to, dir = dir, fly = o.fly, speed = way.Magnitude / o.fly, R = o.R }
		local bag = env.bag()
		local draw = Fist.ball(bag)
		local up = math.abs(dir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
		local frame = CFrame.lookAt(Vector3.zero, dir, up)
		-- наружные трещины: идут за сферой и гаснут
		local outer = {}
		for i = 1, LOW and 1 or 2 do
			outer[i] = { h = bag:keep(Forms.take("qskin" .. i, Config.WHITE, NEON, 1)), till = -1, r = CF() }
		end
		local tails = {}
		for i = 1, LOW and 5 or 12 do
			local a = i / (LOW and 5 or 12) * math.pi * 2
			tails[i] = { h = bag:keep(Light.line("solid", { bright = 1.3 })), d = frame:VectorToWorldSpace(V(math.cos(a), math.sin(a), 0)), n = rng:NextNumber(0.4, 1) }
		end
		-- земля: плитки приподнимаются перед сферой и ложатся за ней
		local slabs, nextRing, nextSoil = {}, 3, 2
		local long = way.Magnitude
		Forms.act(o.fly + 1.1, { { give = function()
			bag:clean()
		end } }, function(t)
			local at = Projectile.at(p, t)
			local gone = ss(o.fly - 0.02, o.fly + 0.01, t)
			draw(at, o.R, 1, gone, t)
			local s = math.min(long, p.speed * t)
			for _, e in outer do
				if t > e.till then
					e.till = t + rng:NextNumber(0.05, 0.09)
					e.r = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
				end
				Forms.put(e.h, gone < 0.5 and CF(at) * e.r or HIDE, Vector3.one * o.R * 0.118)
				Forms.fade(e.h, gone < 0.5 and 0.5 or 1)
			end
			for i, e in tails do
				local edge = at + e.d * o.R * (0.94 + 0.05 * math.sin(t * 40 + i * 2))
				if gone > 0.5 or s < 3 then
					Light.off(e.h)
				else
					Light.put(e.h, edge - dir * 0.5, edge - dir * math.min(s, (5 + 9 * e.n)) , 0.16, 0.01, i % 3 == 0 and Config.WHITE or Config.CYAN, 0.35, 1)
				end
			end
			-- кольца давления остаются позади
			while nextRing < s and gone < 0.5 do
				local q = p.from + dir * nextRing
				Light.ripple(CF(q) * frame * ANG(math.pi / 2, 0, 0), o.R * 0.9, o.R * 1.9, 0.16, Config.CYAN, 0.28)
				if not LOW then -- от стенки отлетают прозрачные куски
					local d = frame:VectorToWorldSpace(V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0))
					Forms.fling("qpane" .. rng:NextInteger(1, 17), q + (d.Magnitude > 0.1 and d.Unit or up) * o.R, d * 14 + dir * 20, rng:NextNumber(0.12, 0.25), Config.ICE, { mat = SMOOTH, tr = 0.55, g = 20, life = 0.5, spin = 9 })
				end
				nextRing += 11
			end
			-- ЗЕМЛЯ под сферой
			while nextSoil < s + 5 and nextSoil < long - 3 and gone < 0.5 do
				local q = p.from + dir * nextSoil
				local g = env.ground(q)
				if q.Y - g.Y < 15 and q.Y - g.Y > 0.5 and math.abs(dir.Y) < 0.7 then
					local color, mat = kit.stuff(g)
					local flat = env.flatDir(dir)
					local side = V(-flat.Z, 0, flat.X)
					for i = -1, 1 do
						if not LOW or i == 0 then
							local w = rng:NextNumber(3.2, 5.4)
							table.insert(slabs, {
								h = bag:keep(Forms.take("qrock" .. (rng:NextNumber() < 0.5 and 4 or 6), Swell.shade(color), mat, 0)), s = nextSoil + rng:NextNumber(-1.5, 1.5), g = g + side * (i * 4 + rng:NextNumber(-1, 1)) - V(0, 0.55, 0),
								size = V(w, 1.9, w * rng:NextNumber(0.8, 1.2)), r = ANG(0, rng:NextNumber(0, 6), 0), k = i == 0 and 1 or 0.7, side = side * i, n = rng:NextNumber(),
							})
						end
					end
					if nextSoil % 16 < 4 then
						local n = rng:NextInteger(1, 3)
						local h, glow = Forms.take("qrift" .. n, Config.DEEP, SMOOTH, 0), Forms.take("qriftin" .. n, Config.ICE, NEON, 0)
						local base = env.lie(g, 1.5)
						local cf = ANG(0, rng:NextNumber(-0.35, 0.35), 0)
						local face = CFrame.lookAt(Vector3.zero, flat)
						Forms.act(1.5, { h, glow }, function(u, k)
							local z = math.min(1, u / 0.09)
							local w = 1.5 * (1 - ss(0.5, 1, k))
							local c2 = CF(base.p + V(0, 0.06, 0)) * face * cf
							Forms.put(h, c2, V(w, 1, 1.7 * z))
							Forms.put(glow, c2, V(w * 1.1 * (1 - k), 1, 1.7 * z))
							Forms.fade(glow, ss(0.15, 0.6, k))
						end)
						Fx.Dust.plume(g + side * 2 + V(0, 0.6, 0), (side + V(0, 0.25, 0)).Unit, 2, { size = 6, speed = 30, life = 0.9, spread = 14, color = color, grain = false })
						Fx.Dust.plume(g - side * 2 + V(0, 0.6, 0), (-side + V(0, 0.25, 0)).Unit, 2, { size = 6, speed = 30, life = 0.9, spread = 14, color = color, grain = false })
					end
					Swell.rocks(g + V(0, 0.3, 0), color, mat, { n = LOW and 1 or 3, r = 3.5, speed = 15, size = 0.7, up = { 1, 2.2 }, life = 0.8 })
				end
				nextSoil += 4
			end
			for i = #slabs, 1, -1 do
				local e = slabs[i]
				local x = e.s - (gone > 0.5 and p.speed * t or s) -- больше нуля: сфера ещё не дошла
				if x < -60 then
					bag:drop(e.h)
					table.remove(slabs, i)
				else
					-- перед сферой приподнялась, под ней прижало, за ней подпрыгнула и легла
					local y = 1.1 * math.exp(-((x - 4) / 4) ^ 2) + 1.5 * e.k * math.exp(-((x + 9) / 8) ^ 2) - 0.5 * math.exp(-(x / 3) ^ 2)
					local sink = ss(-34, -58, x)
					local tilt = 0.24 * e.k * math.exp(-((x + 7) / 9) ^ 2)
					Forms.put(e.h, CF(e.g + V(0, y * (0.6 + 0.7 * e.n) - 1.4 * (sink + ss(9, 16, x)), 0)) * CFrame.fromAxisAngle(dir, e.side:Dot(frame.RightVector) * -tilt) * CFrame.fromAxisAngle(frame.RightVector, tilt * 0.5) * e.r, e.size)
				end
			end
			return gone > 0.5 and #slabs == 0
		end)
		return p
	end
	return Projectile
end
