-- ТРИ СЕЙСМИЧЕСКИЕ ВОЛНЫ после одного взрыва. Ground двигает саму землю, здесь фронт каждой: белая линия давления, стена сжатого воздуха, пыль, камни, длинные разломы от центра и толчок камеры, когда волна дошла до игрока.
return function(Fx, Config, env, Shake, Audio)
	local Forms, Light, kit, Swell, S = Fx.Forms, Fx.Light, Fx.kit, env.Swell, env.S
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local TAU = math.pi * 2
	local LOW = kit.QUALITY < 1
	local ss = Forms.ss
	local rng = Random.new()
	local PULSES = S.Seis.pulses

	-- o: hero, q, ground (Ground), flat: ровно ли вокруг, shake: трясти ли камеру, calm
	return function(at, o)
		local bag = env.bag()
		local calm = o.calm or S.Seis.calm
		local color, mat = kit.stuff(at)
		local soil = color:Lerp(Config.ICE, 0.18)
		-- РАЗЛОМЫ: рвутся от центра, с каждой волной длиннее. Там, где пол кончился, не висят
		local rifts = {}
		local from = o.q.plates * 0.85
		for i = 1, from > 120 and 0 or LOW and 5 or 9 do
			local a = (i + rng:NextNumber(-0.3, 0.3)) / (LOW and 5 or 9) * TAU
			local d = V(math.cos(a), 0, math.sin(a))
			local long = 0
			for s = from + 4, from + 74, 14 do
				local g = env.ground(at + d * s + V(0, 3, 0))
				if math.abs(g.Y - at.Y) > 1.2 then
					break
				end
				long = s
			end
			if long > from + 20 then
				local n = i % 3 + 1
				table.insert(rifts, {
					h = bag:keep(Forms.take("qrift" .. n, Config.DEEP, SMOOTH, 1)), g = bag:keep(Forms.take("qriftin" .. n, Config.WHITE, NEON, 1)),
					cf = CFrame.lookAt(at + d * from + V(0, 0.1, 0), at + d * (from + 40) + V(0, 0.1, 0)), long = (long - from) * rng:NextNumber(0.72, 1), w = rng:NextNumber(0.8, 1.3),
				})
			end
		end
		-- ФРОНТЫ
		local fronts = {}
		for i, p in PULSES do
			local f = { p = p, next = 6, felt = false, began = false, rims = {} }
			fronts[i] = f
			if Forms.solid("qrim1") then
				for j = 1, LOW and 2 or 4 do -- линия давления: впереди белая, за ней тает
					f.rims[j] = bag:keep(Forms.take("qrim" .. j, j == 1 and Config.WHITE or Config.CYAN, NEON, 1))
				end
				f.walls = {}
				for j = 1, LOW and 2 or 5 do -- стена сжатого воздуха: слои разной высоты, поэтому верх тает, а не обрезан
					f.walls[j] = bag:keep(Forms.take("qband", j % 2 == 0 and Config.CYAN or Config.ICE, NEON, 1))
				end
			else
				f.line = bag:keep(Light.hoop("solid", { bright = 1.9, n = LOW and 4 or 8 }))
			end
		end
		local hum
		Forms.act(calm + 0.6, { { give = function()
			bag:clean()
			Audio.stop(hum, 0.3)
		end } }, function(t)
			local cam = workspace.CurrentCamera
			local who = cam and cam.CFrame.Position or at
			local off = V(who.X - at.X, 0, who.Z - at.Z).Magnitude
			for i, f in fronts do
				local p = f.p
				local lt = t - p.at
				if lt < 0 then
					continue
				end
				if not f.began then
					f.began = true
					Audio.at(o.hero, "p1", at, 1.16 - 0.14 * i)
					if i == 1 then
						hum = Audio.loop(o.hero, "l1", at)
					end
				end
				-- волна дошла до этого игрока: толчок именно сейчас
				if not f.felt and lt >= off / p.speed then
					f.felt = true
					if o.shake then
						Shake.play("pulse" .. i, math.clamp(1.15 - off / (p.radius * 1.1), 0, 1))
						if i == 3 then
							Shake.play("aftershock", math.clamp(1.1 - off / 160, 0, 1))
						end
					end
				end
				local r = p.speed * lt
				local k = (1 - ss(p.radius * 0.55, p.radius, r)) * ss(0, 0.04, lt)
				-- у самой камеры фронт ложится на весь экран: гасим, пока проходит
				local show = k * math.clamp(math.abs(r - off) / 11, 0, 1)
				local rr = math.max(0.5, r)
				if f.line then
					Light.putHoop(f.line, CF(at + V(0, 0.9, 0)), rr, 0.35 + 0.28 * i, Config.WHITE, 1 - 0.95 * show)
				end
				for j, h in f.rims do
					Forms.put(h, CF(at + V(0, 0.5 + 0.25 * i, 0)) * ANG(-math.pi / 2, 0, 0), V(rr, rr, 10) / 10)
					Forms.fade(h, 1 - ({ 0.95, 0.5, 0.26, 0.13 })[j] * show)
				end
				for j, h in f.walls or {} do
					local tall = (4 + 3.4 * i) * ss(0, 0.15, lt) * (j / #f.walls) ^ 1.3
					local r3 = math.max(0.4, rr - 0.5 * (j - 1))
					Forms.put(h, CF(at + V(0, 0.2, 0)) * ANG(0, j * 1.3 + lt * 0.3, 0), V(r3 / 10, math.max(0.05, tall), r3 / 10))
					Forms.fade(h, 1 - (0.13 + 0.025 * i) * (LOW and 1.8 or 1) * show)
				end
				-- пыль и камни бегут вместе с фронтом
				while f.next < r and f.next < math.min(p.radius * 0.92, o.q.plates * 1.15) do
					local n = math.max(3, math.ceil((4 + f.next * 0.06) * o.q.dust))
					local a0 = rng:NextNumber(0, TAU)
					for j = 1, n do
						local a = a0 + j / n * TAU
						local d = V(math.cos(a), 0, math.sin(a))
						local q = env.ground(at + d * f.next + V(0, 4, 0))
						if math.abs(q.Y - at.Y) < 14 and (q - who).Magnitude > 10 then
							Fx.Dust.plume(q + V(0, 1, 0), (d + V(0, 0.35 + 0.2 * i, 0)).Unit, 2, { size = 7 + i, speed = 22 + 10 * i, life = 1.0 + 0.25 * i, spread = 20, color = soil, drag = 2.4, grain = j % 2 == 0 })
						end
					end
					f.next += 20 + 4 * i
				end
			end
			-- разломы: первая волна наметила, вторая раскрыла, третья разорвала во всю длину. Потом смыкаются
			local grow = 0.34 * Forms.over(math.clamp((t - PULSES[1].at) / 0.3, 0, 1)) + 0.3 * ss(PULSES[2].at, PULSES[2].at + 0.3, t) + 0.36 * ss(PULSES[3].at, PULSES[3].at + 0.4, t)
			local lit = 0
			for _, p in PULSES do
				lit = math.max(lit, t > p.at and math.exp(-(t - p.at) * 2.1) or 0)
			end
			local close = ss(calm - 0.9, calm + 0.3, t)
			for _, e in rifts do
				local z = math.max(0.02, grow) * e.long / 10
				local w = e.w * (0.9 + 1.9 * grow) * (1 - close)
				Forms.put(e.h, e.cf, V(w, 1, z))
				Forms.fade(e.h, t < PULSES[1].at and 1 or close)
				Forms.put(e.g, e.cf, V(w * (0.5 + 1.1 * lit), 1, z))
				Forms.fade(e.g, t < PULSES[1].at and 1 or 1 - lit * (1 - close))
			end
			if t > calm - 1 then
				Audio.stop(hum, 1.6)
				hum = nil
			end
		end)
		-- плита дёрнулась: из щели пыль, крошка, у крупных куски. Не на каждой, иначе это каша
		local budget = { 0, 0, 0 }
		return function(u, i, d)
			local far = (env.eye() - u.mid).Magnitude
			if far < 9 or far > 170 then
				return
			end
			budget[i] += 1
			local pos = V(u.mid.X, u.y + 0.6, u.mid.Z)
			if rng:NextNumber() < 0.34 * o.q.dust and budget[i] < 90 then
				Fx.Dust.plume(pos + d * u.w * 0.4, (V(0, 1, 0) + d * 0.3).Unit, 2, { size = 6 + 1.4 * i, speed = 16 + 11 * i, life = 1 + 0.35 * i, spread = 24, color = soil, area = V(u.w * 0.5, 0.4, u.w * 0.5), drag = 2.6, grain = false })
			end
			if rng:NextNumber() < (0.2 + 0.14 * i) * o.q.rocks then
				for _ = 1, i do
					local z = rng:NextNumber(0.7, far < 36 and 1.1 or 1 + 1.3 * i) -- рядом с камерой только мелочь: глыба закрыла бы героя
					local a = rng:NextNumber(0, TAU)
					Forms.fling("qrock" .. rng:NextInteger(1, 6), pos + V(math.cos(a), 0, math.sin(a)) * u.w * 0.45, d * rng:NextNumber(4, 12 + 5 * i) + V(0, rng:NextNumber(14, 22 + 14 * i), 0), z, Swell.shade(u.color), { mat = u.mat, g = 78, floor = u.y + z * 0.3, life = rng:NextNumber(1, 1.9), spin = 7 })
				end
				if rng:NextNumber() < 0.3 then
					Audio.at(o.hero, "t1", pos, rng:NextNumber(0.75, 1.15))
				end
			end
		end
	end
end
