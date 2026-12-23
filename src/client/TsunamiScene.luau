-- РЕЖИССЁР TWIN LEVIATHANS (Hodrek): каменная отмель посреди ночного моря, шторм, дождь, вдалеке молнии.
-- Порядок: силуэт, бисенто в камень, тишина и лицо, рвёт шубу, сжимает кулаки, удар в обе стороны (воздух трескается),
-- белый кадр с чёрным силуэтом, вода уходит, с двух сторон встают волны выше неба, название, волны сходятся, столб воды, финальный кадр.
-- Время ударов в SkillShapes (S.Tsu*), трещины, волны и всплеск рисует client/Quake.
return function(Fx, part, FLOOR)
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE = Color3.new(1, 1, 1)
	local rng = Random.new(23)
	local NEON, SLATE, SMOOTH = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.SmoothPlastic
	local FLASH, TAIL = 0.32, 2.2
	local PI, TAU = math.pi, math.pi * 2
	local low = Fx.kit.QUALITY < 1
	local CRASH = FLOOR + V(0, 0, -58) -- здесь сойдутся волны
	local HIGH = 62 -- высота волны
	local D = { dark = "04141B", ink = "02262E", sub = "BFFAF4", line = "2FE3D6", title = { "FFFFFF", "D6FFFA", "2FE3D6" }, FLASH = FLASH, font = Enum.Font.Garamond, stroke = 2, letters = 0.04, titleY = 0.25, titleW = 0.62 }
	-- буквы вразрядку
	function D.name(s)
		return (s:gsub("(.)", "%1 "):gsub(" $", ""))
	end

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	local function n1(a, b)
		return math.clamp(math.noise(a + 0.37, b, 0.61) * 1.8, -1, 1)
	end
	function D.length(wind)
		return wind + S.TsuHit + TAIL
	end
	function D.titleAt(w)
		return w + S.TsuRise + 0.75, w + S.TsuHit - 0.35
	end
	function D.white(t, w)
		local T = t - w
		local v = 0.8 * (1 - ss(0, 0.1, math.abs(t - FLASH)))
		v = math.max(v, T >= S.TsuTear and 0.4 * (1 - ss(S.TsuTear, S.TsuTear + 0.12, T)) or 0)
		v = math.max(v, T >= S.TsuPunch + 0.3 and 0.9 * (1 - ss(S.TsuPunch + 0.3, S.TsuPunch + 0.55, T)) or 0)
		return math.max(v, T >= S.TsuHit and 1 - ss(S.TsuHit + 0.05, S.TsuHit + 0.5, T) or 0)
	end

	local sea, rain, bolts, swell, clouds = {}, {}, {}, {}, {}
	function D.build(stage)
		local function put(size, cf, color, mat, solid, shape, class)
			local p = part(size, cf, typeof(color) == "Color3" and color or hex(color), 0, shape, mat, class)
			p.CanQuery, p.CastShadow = solid == true, false
			p.Parent = stage
			return p
		end
		-- отмель: плоские чёрные плиты, между ними лужи
		put(V(400, 4, 400), CF(FLOOR - V(0, 2, 0)), "0A1A20", SLATE, true)
		for i = 1, low and 18 or 46 do
			local a, d = i * 2.4, 3 + 24 * math.sqrt(i / (low and 18 or 46))
			local at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d)
			local w = rng:NextNumber(4, 9)
			if i % 4 == 0 then
				local q = put(V(0.1, w, w * 0.8), CF(at + V(0, 0.05, 0)) * ANG(0, 0, PI / 2), "0F5C66", SMOOTH, false, Enum.PartType.Cylinder)
				q.Reflectance = 0.35
			else
				put(V(w, 0.5, w * rng:NextNumber(0.5, 0.9)), CF(at) * ANG(rng:NextNumber(-0.05, 0.05), a, rng:NextNumber(-0.05, 0.05)), i % 2 == 0 and "1C343B" or "13262C", SLATE)
			end
		end
		-- острые камни по краю
		for i = 1, low and 10 or 26 do
			local a = i / (low and 10 or 26) * TAU + rng:NextNumber(-0.1, 0.1)
			local d, h = rng:NextNumber(25, 34), rng:NextNumber(2, 6)
			if math.abs(math.sin(a)) < 0.93 then
				put(V(rng:NextNumber(2, 5), h, rng:NextNumber(2, 5)), CF(FLOOR + V(math.cos(a) * d, h * 0.3, math.sin(a) * d)) * ANG(rng:NextNumber(-0.3, 0.3), a, rng:NextNumber(-0.3, 0.3)), "0B1B21", SLATE)
			end
		end
		-- море: полосы воды, которые ходят вверх и вниз
		sea = {}
		local n = low and 5 or 9
		for x = -n, n do
			for z = -n, n do
				local at = V(x * (150 / n), 0, z * (150 / n))
				if at.Magnitude > 30 then
					local q = put(V(150 / n * 1.1, 3, 150 / n * 1.1), CF(FLOOR + at), (x + z) % 2 == 0 and "0A3A44" or "0D4652", SMOOTH)
					q.Reflectance = 0.12
					table.insert(sea, { q = q, at = FLOOR + at, s = x * 1.3 + z * 0.7 })
				end
			end
		end
		-- гребешки пены
		swell = {}
		for i = 1, low and 16 or 50 do
			local a, d = i * 2.4, 34 + 100 * math.sqrt(i / (low and 16 or 50))
			table.insert(swell, { q = put(V(rng:NextNumber(5, 14), 0.3, 0.7), CF(), i % 3 == 0 and "2FA9A8" or "9FDCD8", NEON), at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d), s = i * 1.9 })
		end
		-- небо
		local walls = {}
		for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, 1, 0) } do
			table.insert(walls, put(V(1, 1, 1) * 460 - V(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 458, CF(FLOOR + d * 200), D.dark, NEON))
		end
		-- светлая полоса у горизонта: на ней читаются силуэты
		for i = 0, 3 do
			for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
				put(V(math.abs(d.Z) * 396 + 1, 7 + i * 9, math.abs(d.X) * 396 + 1), CF(FLOOR + d * (198 - i * -0.4) + V(0, 1 + i * 5, 0)), ({ "4FB7BD", "26757F", "124751", "0A2B35" })[i + 1], NEON)
			end
		end
		-- тучи: тяжёлые, крутятся над отмелью
		clouds = {}
		for i = 1, low and 18 or 54 do
			local a, d = i * 2.4, 30 + 140 * math.sqrt(i / (low and 18 or 54))
			local s = rng:NextNumber(34, 70)
			local q = put(V(s * 1.6, s * 0.4, s), CF(), ({ "12303A", "0B222B", "1A434E" })[i % 3 + 1], SMOOTH)
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = q
			table.insert(clouds, { q = q, a = a, d = d, y = rng:NextNumber(96, 124), color = q.Color })
		end
		-- дождь: длинные косые штрихи вокруг героя
		rain = {}
		for i = 1, low and 26 or 80 do
			rain[i] = { q = put(V(0.05, rng:NextNumber(2.5, 5), 0.05), CF(), i % 3 == 0 and "8FE9E4" or "D9FFFC", NEON), x = rng:NextNumber(-26, 26), z = rng:NextNumber(-34, 26), p = rng:NextNumber(), v = rng:NextNumber(1.4, 2.2) }
			rain[i].q.Transparency = 0.55
		end
		bolts = {}
		for i = 1, 9 do
			bolts[i] = put(V(1, 1, 1), CF(), WHITE, NEON)
			bolts[i].Transparency = 1
		end
		-- свет: холодный спереди, бирюзовые сзади по контуру
		for _, l in { { V(-7, 10, -12), "DDF8FF", 1.5, 44 }, { V(10, 9, 10), "2FE3D6", 2.6, 40 }, { V(-10, 9, 10), "2FE3D6", 2.6, 40 }, { V(0, 22, -6), "DDF8FF", 0.9, 50 } } do
			local p = put(V(0.2, 0.2, 0.2), CF(FLOOR + l[1]), l[2], NEON)
			p.Transparency = 1
			local s = Instance.new("PointLight")
			s.Color, s.Brightness, s.Range, s.Shadows = hex(l[2]), l[3], l[4], false
			s.Parent = p
		end
		return walls
	end

	function D.start(n)
		n.shapes[1].stage = true
		if n.double then
			-- поверх своего скина накинута шуба героя: в сцене он рвёт её, сам скин не трогаем
			n.rig:showCoat(true)
		end
		n.boltAt = 0.9
	end
	function D.stop(n)
		for _, w in n.waves or {} do
			w.drop()
		end
		n.waves = nil
		Fx.Quake.inked = false
		Fx.fadeLoop(n.loop or {}, 0.4)
	end
	-- картинка застывает: белый лист, чёрный герой и трещины (тот же приём, что в начале)
	local function sheet(n, on)
		if n.sheet == on then
			return
		end
		n.sheet = on
		n.mark.Enabled = on
		for _, q in n.D.walls do
			q.Color = on and WHITE or hex(D.dark)
		end
		for _, c in clouds do
			c.q.Transparency = on and 1 or 0
		end
		Fx.Quake.inked = on
	end
	function D.step(n, t, w, dt)
		local T = t - w
		-- море дышит. Перед волнами вода уходит от отмели
		local ebb = ss(S.TsuPunch + 0.5, S.TsuRise + 0.7, T)
		for _, e in sea do
			e.q.CFrame = CF(e.at + V(0, -1.6 - 3.5 * ebb + 1.1 * n1(e.s, t * 0.7), 0)) * ANG(0.05 * n1(e.s + 3, t * 0.6), 0, 0.05 * n1(e.s + 6, t * 0.6))
		end
		for _, e in swell do
			e.q.CFrame = CF(e.at + V(6 * n1(e.s, t * 0.3), 0.2 - 3.4 * ebb + 0.9 * n1(e.s, t * 0.7), 6 * n1(e.s + 5, t * 0.3))) * ANG(0, 0.6 * n1(e.s, 1), 0)
			e.q.Transparency = 0.25 + 0.75 * math.max(0, n1(e.s, t * 0.9))
		end
		for i, e in clouds do
			local a = e.a + t * 0.05
			e.q.CFrame = CF(FLOOR + V(math.cos(a) * e.d, e.y + 2 * math.sin(t + i), math.sin(a) * e.d)) * ANG(0, -a, 0)
		end
		-- дождь замирает в миг удара и потом бьёт от героя в стороны
		local eye = workspace.CurrentCamera.CFrame.Position
		local still = T > S.TsuPunch and T < S.TsuPunch + 0.3
		for _, e in rain do
			if not still then
				e.p = (e.p + dt * e.v) % 1
			end
			local blow = T > S.TsuPunch + 0.3 and T < S.TsuPunch + 1.4 and 16 * (1 - ss(S.TsuPunch + 0.3, S.TsuPunch + 1.4, T)) or 0
			local at = FLOOR + V(e.x + (e.x > 0 and 1 or -1) * blow * e.p, 30 * (1 - e.p), e.z)
			-- капля у самой камеры выглядит столбом: не рисуем
			e.q.Transparency = (eye - at).Magnitude < 7 and 1 or 0.55
			e.q.CFrame = CF(at) * ANG(0, 0, e.x > 0 and -0.05 * blow - 0.12 or 0.05 * blow - 0.12)
		end
		-- молния вдалеке
		if t > n.boltAt then
			n.boltAt = t + rng:NextNumber(0.7, 1.5)
			local a = rng:NextNumber(0, TAU)
			local p = FLOOR + V(math.cos(a) * 150, 108, math.sin(a) * 150)
			for i, q in bolts do
				local p2 = p + V(rng:NextNumber(-9, 9), -12, rng:NextNumber(-9, 9))
				q.Size, q.CFrame, q.Transparency = V(1.5 - i * 0.1, 1.5 - i * 0.1, (p2 - p).Magnitude), CFrame.lookAt((p + p2) / 2, p2), 0
				p = p2
			end
			n.lit2 = 1
			if T > 0 and T < S.TsuRise then
				Fx.heroSound(n.hero.id, "z4")
			end
		end
		n.lit2 = math.max(0, (n.lit2 or 0) - dt * 4)
		for _, q in bolts do
			q.Transparency = 1 - n.lit2
		end
		for i, e in clouds do
			e.q.Color = e.color:Lerp(hex("BFF4F2"), n.lit2 * (i % 3 == 0 and 0.45 or 0.15))
		end

		sheet(n, t < FLASH or T >= S.TsuPunch + 0.02 and T < S.TsuPunch + 0.3)
		if T >= S.TsuPunch and not n.punched then
			n.punched = true
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.05)
			Fx.Cine.crack(1.2, 1.3, 0.5, 0.45)
		end
		if T >= S.TsuPunch + 0.75 and not n.ebbed then
			n.ebbed = true
			Fx.heroSound(n.hero.id, "u4")
			n.loop = Fx.heroLoop(n.hero.id, "r4", FLOOR)
		end
		-- ВОЛНЫ
		if T >= S.TsuRise and T < S.TsuHit then
			if not n.waves then
				n.waves = {}
				for i = 1, 2 do
					n.waves[i] = Fx.Quake.wave(210, low and 9 or 20, { rows = 12, streaks = 74 })
				end
			end
			local u = T - S.TsuRise
			local up = ss(0, 1.7, u)
			local go = math.clamp((T - S.TsuSweep) / (S.TsuHit - S.TsuSweep), 0, 1)
			local h = HIGH * (0.05 + 0.95 * up)
			local far = 118 - 24 * ss(0, S.TsuSweep - S.TsuRise, u) - 94 * go ^ 1.7
			for i, v in n.waves do
				local x = i == 1 and -1 or 1
				local at = FLOOR + V(x * (far + h * 0.62), -2, -30)
				v.put(CFrame.lookAt(at, at - V(x, 0, 0)), h, 0.1 + 0.9 * math.max(0.75 * up ^ 2, go), u * 0.8, math.min(1, u * 3))
				if rng:NextNumber() < 0.7 then
					Fx.Quake.spray(at + V(-x * h * 0.1, h, rng:NextNumber(-60, 60)), 2, h * 0.09, 20)
				end
			end
			Fx.addShake(0.2 + 0.5 * up + 0.3 * go)
			Fx.keepGlow(0.12, FLOOR)
		elseif T >= S.TsuHit and not n.crashed then
			n.crashed = true
			for _, v in n.waves or {} do
				v.drop()
			end
			n.waves = nil
			local at = CRASH
			Fx.Quake.splash(at, 34, 2.4)
			Fx.Quake.column(at, 26, 130, 2.3, WHITE)
			Fx.Quake.seismo(FLOOR, 6, 60, 1.4, 7)
			Fx.Quake.starburst(at + V(0, 40, 0), 46, 1.3, { n = 30, shards = 34 })
			Fx.addShake(1.2)
			Fx.Cine.quake(2.2, 2)
			Fx.Cine.impact(0.7)
			Fx.fadeLoop(n.loop or {}, 0.6)
			n.loop = nil
			Fx.heroSound(n.hero.id, "h4")
		elseif n.crashed and T < S.TsuHit + 1.5 then
			-- вода долетает до отмели и огибает героя
			if rng:NextNumber() < 0.6 then
				local x = rng:NextNumber() < 0.5 and -1 or 1
				Fx.Quake.spray(FLOOR + V(x * rng:NextNumber(9, 20), 1, rng:NextNumber(-22, 4)), 3, 2.6, 16)
			end
			Fx.addShake(0.4 * (1 - (T - S.TsuHit) / 1.5))
		end
	end

	-- КАМЕРА. Герой стоит лицом к -Z. Размер модели бывает разный: все точки считаем от его роста
	local function shot(t, w, n)
		local J, k = n.rig.frames, n.rig.scale
		local body, head = J.torso.Position, J.head.Position
		local function P(x, y, z)
			return FLOOR + V(x, y, z) * k
		end
		local T = t - w
		if t < FLASH then
			-- чёрный силуэт на белом
			return P(1.5, 1.4, -13 + t * 3), P(0, 3.8, 0), 52
		elseif T < 0.42 then
			-- пята бисенто бьёт в камень прямо перед камерой
			local u = ss(FLASH, w, t)
			return P(5.4 - 0.6 * u, 1.1, -9.4 + 0.3 * u), P(0.6, 3.3 - 0.3 * u, -0.4), 60, 0.05
		elseif T < S.TsuTear - 0.42 then
			-- тишина: дождь, медленный наезд на лицо
			local u = ss(0.42, S.TsuTear - 0.42, T)
			return head + V(-1.9 + 0.7 * u, -0.5 + 0.2 * u, -6.6 + 1.5 * u) * k, head + V(0.1, -0.35, 0) * k, 40, -0.03
		elseif T < S.TsuTear + 0.92 then
			-- рвёт шубу: снизу вверх, на рывке камеру отбрасывает
			local u, b = ss(S.TsuTear - 0.42, S.TsuTear, T), 1 - (1 - math.clamp((T - S.TsuTear) / 0.92, 0, 1)) ^ 3
			return body + V(0.5 + 0.5 * b, -0.8 - 0.3 * b, -5.9 - 0.4 * u - 2.7 * b) * k, body + V(0, 0.8 + 0.1 * b, 0) * k, 56 + 6 * b, 0.05 * b
		elseif T < S.TsuTear + 1.55 then
			-- кулак крупно: сила сжимается
			local u = ss(S.TsuTear + 0.92, S.TsuTear + 1.55, T)
			local g = (J.gripL or J.armL.Position):Lerp(J.gripR or J.armR.Position, 0.5)
			return g + V(2.5 - 0.6 * u, 0.9, -5.6 + 0.6 * u) * k, g + V(0, 0.75, 0.3) * k, 48, 0.05
		elseif T < S.TsuPunch - 0.14 then
			-- лицо поверх кулаков, медленно ближе
			local u = ss(S.TsuTear + 1.55, S.TsuPunch, T)
			return head + V(0.3, 0.1, -7.6 + 1.8 * u) * k, head + V(0, -0.7, 0) * k, 46 - 5 * u
		elseif T < S.TsuPunch + 0.95 then
			-- удар в обе стороны: фронтально, трещины на весь кадр
			local u = 1 - (1 - math.clamp((T - S.TsuPunch) / 0.95, 0, 1)) ^ 3
			return P(0, 2.6, -9.5 - 4.2 * u), P(0, 4.1, 0), 72
		elseif T < S.TsuSweep + 0.2 then
			-- из-за спины: море уходит, с двух сторон встают стены воды, человек между ними маленький
			local u = ss(S.TsuPunch + 0.95, S.TsuSweep + 0.2, T)
			return P(0.6 - 0.6 * u, 1.9 - 0.5 * u, 9.5 + 7.5 * u), P(0, 5.4 + 5.6 * u, -14), 72 + 12 * u
		elseif T < S.TsuHit - 0.42 then
			-- спереди издалека, как из ущелья: гребни загибаются над отмелью
			local u = ss(S.TsuSweep + 0.2, S.TsuHit - 0.42, T)
			return FLOOR + V(-2, 5 + 2 * u, -44 + 8 * u), FLOOR + V(0, 16 - 2 * u, 0), 86, 0.03
		elseif T < S.TsuHit + 0.06 then
			-- лицо, за спиной смыкается вода
			local u = ss(S.TsuHit - 0.42, S.TsuHit, T)
			return head + V(1.1, -0.3, -7 + 0.6 * u) * k, head + V(0, -0.1, 0) * k, 62
		elseif T < S.TsuHit + 1.15 then
			-- столкновение: из-за спины, столб воды до туч
			local u = 1 - (1 - math.clamp((T - S.TsuHit) / 1.15, 0, 1)) ^ 2
			return P(3 + 0.8 * u, 1.4, 9.5 + 3.5 * u), P(0, 9 + 2 * u, -20), 76, -0.03
		end
		-- финал: спокойное лицо, вода падает вокруг дождём, узор на груди ещё светится
		local u = ss(S.TsuHit + 1.15, S.TsuHit + TAIL, T)
		return head + V(-2.6 + 0.7 * u, -1.1 + 0.2 * u, -8.8 + 0.8 * u) * k, head + V(0.25, -0.35, 0) * k, 52, -0.02
	end
	-- камера не опускается в плиты отмели: у игрока на своём скине рост меньше, и она оказывалась внутри камня
	function D.shot(t, w, n)
		local eye, at, fov, roll = shot(t, w, n)
		return V(eye.X, math.max(eye.Y, FLOOR.Y + 1.7), eye.Z), at, fov, roll
	end
	return D
end
