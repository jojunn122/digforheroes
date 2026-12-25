-- РЕЖИССЁР TWIN LEVIATHANS (Hodrek): каменный остров из блоков посреди тёмно-синего моря. Вид тот же, что у Q, E и R: не кино и не мультик.
-- Владелец (2026-12-24): тёмно-синие цвета, но без ночи и звёзд, 6 секунд, удар в обе стороны и силуэт в начале оставить. Первая сцена была «слишком кинематографично»,
-- черновик с обводкой, шарами пены, облаками и пружинками «слишком мультяшно». Двигаться тяжело и мощно.
-- Потом: «волны намного больше, реально цунами», «две волны столкнулись и всё разнесли», «удар мощнее».
-- 2026-12-25: «движения живее, волны реалистичнее, финал эффектнее, короче». Море, волны и взрыв из живой воды (Ocean), сцена 9 секунд.
-- С 2026-12-24: сцена ОДНИМ КАДРОМ, «как будто оператор рядом стоит и снимает», без склеек. Поэтому камера идёт по одной гладкой дорожке KEYS.
-- Ход: силуэт, бисенто в камень, тяжёлый вдох и пар из носа, сжал кулаки, развёл руки (землетрясение), камера обходит героя, пока сзади плавно встают цунами,
-- остров качается, волны врезаются, ударная волна проходит через остров, камера взлетает и падает вниз к герою: он выдернул бисенто, повернулся спиной к взрыву,
-- и за ним рушится стена воды. Удар древком в камень ставит точку.
-- Чёрных полос нет. Время ударов в SkillShapes (S.Tsu*). Волны, пар, взрыв и удар кулаками рисует Leviathan.
return function(Fx, part, FLOOR)
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local kit = Fx.kit
	local hex = Color3.fromHex
	local rng = Random.new(23)
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local FLASH, TAIL = 0.32, S.TsuTail
	local PI, TAU = math.pi, math.pi * 2
	local low = Fx.kit.QUALITY < 1
	local UP, C = V(0, 1, 0), S.Cell
	local SEA = FLOOR.Y - 2.6 -- уровень воды
	local HIGH, LONG = 90, 116 -- высота волны и размер в длину: вал тянется на LONG * 1.7 в обе стороны, до самого неба
	local NEAR = V(FLOOR.X, SEA, FLOOR.Z - 26) -- середина волн: герой и камера стоят между ними
	local CRASH = V(FLOOR.X, SEA, FLOOR.Z - 54) -- здесь рванёт стена воды
	local D = { bars = false, dark = "0A1D5A", ink = "061342", sub = "CFE4FF", line = "6FA8FF", title = { "FFFFFF", "DCEBFF", "8DBBFF" }, FLASH = FLASH, font = Enum.Font.Garamond, stroke = 2, letters = 0.035, titleY = 0.2, titleW = 0.62 }
	-- буквы вразрядку
	function D.name(s)
		return (s:gsub("(.)", "%1 "):gsub(" $", ""))
	end
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	local function out3(k)
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end
	-- удар: камеру толкнуло в момент 0, тяжело вернулась, без качания
	local function push(t, back)
		return t > 0 and math.min(1, t / 0.05) * math.exp(-t / back) or 0
	end
	function D.length(wind)
		return wind + S.TsuHit + TAIL
	end
	function D.titleAt(w)
		return w + S.TsuRise + 0.75, w + S.TsuSweep + 0.35
	end
	function D.white(t, w)
		local T = t - w
		local v = 0.7 * (1 - ss(0, 0.1, math.abs(t - FLASH)))
		return math.max(v, T >= S.TsuHit and 0.16 * (1 - ss(S.TsuHit, S.TsuHit + 0.12, T)) or 0)
	end

	local sea, foam, land, strips, tones = {}, {}, {}, {}, {}
	local live -- живое море одним полотном. Не собралось: море из плит
	local built = false
	function D.prepare()
		Fx.Quake.lev.ocean.load()
	end
	-- вода собралась уже после первой ульты: строим сцену заново
	function D.stale()
		return Fx.Quake.lev.ocean.ready and not built
	end
	-- strips: светлая полоса неба у воды
	function D.build(stage)
		live = Fx.Quake.lev.ocean.sea(stage)
		built = live ~= nil
		local function put(size, cf, color, mat, solid, shape)
			local p = part(size, cf, hex(color), 0, shape, mat)
			p.CanQuery, p.CastShadow = solid == true, false
			p.Parent = stage
			return p
		end
		put(V(420, 4, 420), CF(FLOOR.X, SEA - 7, FLOOR.Z), "0A2472", SMOOTH, true)
		-- остров из таких же каменных блоков, как в шахте, к краю ниже
		land = {}
		for x = -4, 4 do
			for z = -4, 4 do
				local far = math.sqrt(x * x + z * z)
				if far < 4.3 then
					local down = far < 2.9 and 0 or far < 3.7 and 1.1 or 2
					local q = put(V(C - 0.12, 8, C - 0.12), CF(FLOOR + V(x * C, -4 - down, z * C)), ({ "4C5C80", "425173", "57688E" })[(x * 7 + z * 3) % 3 + 1], Enum.Material.Slate, true)
					table.insert(land, { q = q, at = q.CFrame.Position, far = far * C, x = x, z = z })
				end
			end
		end
		-- море из крупных плит: ходят вверх и вниз
		sea = {}
		local n = live and -1 or low and 4 or 8
		local w = 200 / n
		for x = -n, n do
			for z = -n, n do
				table.insert(sea, { q = put(V(w, 6, w), CF(FLOOR.X + x * w, SEA - 3, FLOOR.Z + z * w), (x + z) % 2 == 0 and "1546AE" or "184DBC", SMOOTH), at = V(FLOOR.X + x * w, SEA - 3, FLOOR.Z + z * w), s = x * 1.3 + z * 0.7, near = math.max(math.abs(x), math.abs(z)) * w - w / 2 < 4.6 * C })
			end
		end
		-- пена: рваные узкие полосы вокруг острова и светлые блики на воде
		foam = {}
		for i = 1, live and 0 or low and 12 or 34 do
			local a = i / (low and 12 or 34) * TAU
			local far = 4.5 * C + rng:NextNumber(-1.5, 3)
			table.insert(foam, { q = put(V(rng:NextNumber(3, 8), 0.5, rng:NextNumber(0.5, 1.4)), CF(), i % 3 == 0 and "FFFFFF" or "B9D8FF", SMOOTH), at = V(FLOOR.X + math.cos(a) * far, SEA + 0.35, FLOOR.Z + math.sin(a) * far), a = -a + PI / 2 + rng:NextNumber(-0.3, 0.3), s = i * 1.7 })
		end
		for i = 1, live and 0 or low and 10 or 46 do
			local a, far = i * 2.4, 36 + 105 * math.sqrt(i / (low and 10 or 46))
			table.insert(foam, { q = put(V(rng:NextNumber(6, 18), 0.3, rng:NextNumber(0.25, 0.6)), CF(), i % 4 == 0 and "B9D8FF" or "3A78E0", SMOOTH), at = V(FLOOR.X + math.cos(a) * far, SEA + 0.4, FLOOR.Z + math.sin(a) * far), a = 0, s = i * 1.9, wide = true })
		end
		-- небо: глубокий тёмно-синий, к воде чуть светлее. Ни облаков, ни звёзд: владелец просил ничего не придумывать
		local walls = {}
		for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, 1, 0) } do
			table.insert(walls, put(V(1, 1, 1) * 460 - V(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 458, CF(FLOOR + d * 200), D.dark, NEON))
		end
		local m = low and 5 or 10
		for i = 0, m - 1 do
			local k = i / m
			for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
				strips[#strips + 1] = put(V(math.abs(d.Z) * 396 + 1, 12 + 75 * k, math.abs(d.X) * 396 + 1), CF(FLOOR + d * (197 + i * 0.25) + V(0, 6 + 37 * k, 0)), hex("2C62C4"):Lerp(hex(D.dark), k ^ 0.7):ToHex(), NEON)
			end
		end
		-- свет: белый спереди, голубой сзади по контуру
		for _, l in { { V(-7, 10, -12), "FFFFFF", 1.2, 46 }, { V(10, 9, 10), "5C97FF", 2.2, 40 }, { V(-10, 9, 10), "5C97FF", 2.2, 40 }, { V(0, 20, 18), "DCE9FF", 1.2, 60 }, { V(-26, 18, -22), "A9CBFF", 1.2, 60 }, { V(26, 18, -22), "A9CBFF", 1.2, 60 } } do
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
		-- на первый миг всё небо белое: на нём чёрный силуэт
		for i, q in strips do
			tones[i] = tones[i] or q.Color
			q.Color = Color3.new(1, 1, 1)
		end
	end
	function D.stop(n)
		if n.waves then
			n.waves.drop()
		end
		n.waves = nil
		Fx.fadeLoop(n.loop or {}, 0.4)
	end
	-- волна по острову и по морю от точки from: u секунд назад там ударило
	local function hop(at, from, u, high, speed, wide)
		if u <= 0 then
			return 0
		end
		local far = V(at.X - from.X, 0, at.Z - from.Z).Magnitude
		local x = far - speed * u
		return high * math.exp(-(x / wide) ^ 2) * math.exp(-far / 70)
	end
	local sway = S.tsuSway -- остров качается: чем ближе волны, тем сильнее
	function D.step(n, t, w, dt)
		local T = t - w
		local Lev = Fx.Quake.lev
		local punch, hit = T - S.TsuPunch, T - S.TsuHit
		local a, b = sway(T)
		if t >= FLASH and not n.sky then
			n.sky = true
			for i, q in strips do
				q.Color = tones[i]
			end
		end
		-- блоки острова ходят волной, как в Deepquake: от бисенто, от кулаков и от каждого повторного толчка. Крайние слева и справа удар выбивает наружу,
		-- столкновение срывает почти все остальные. Под героем и за ним блоки целы, дальние потом тонут
		for _, e in land do
			if not e.v and (punch > 0.02 + 0.004 * e.far and math.abs(e.x) >= 3 and math.abs(e.z) <= 2 or hit > 0.05 + 0.0045 * (e.at.Z - FLOOR.Z + 40) and e.far > 1.6 * C and (e.z < 1 or math.abs(e.x) >= 2)) then
				local out = V(e.x, 0, hit > 0 and e.z * 0.6 or 0).Unit
				e.v = out * rng:NextNumber(30, 72) + UP * rng:NextNumber(36, hit > 0 and 98 or 62)
				e.w = V(rng:NextNumber(-4, 4), rng:NextNumber(-3, 3), rng:NextNumber(-4, 4))
				e.p, e.r = e.q.CFrame.Position, CF()
			end
			if e.v then
				e.v -= UP * 78 * dt
				e.p += e.v * dt
				e.r *= ANG(e.w.X * dt, e.w.Y * dt, e.w.Z * dt)
				if e.p.Y < SEA - 2 and e.v.Y < 0 and not e.wet then
					e.wet = true
					Lev.drops(V(e.p.X, SEA + 1, e.p.Z), low and 2 or 4, { speed = 12, up = 34, size = 1.3, floor = SEA, life = 0.8 })
				end
				e.q.CFrame = CF(e.p) * e.r
			else
				local y = e.far < 4 and 0 or hop(e.at, FLOOR, T, 1.3, 34, 4.5) + hop(e.at, FLOOR, T - S.TsuStomp, 0.8, 34, 4.5) + hop(e.at, FLOOR, T - S.TsuBrace, 1.3, 34, 4.5) + hop(e.at, CRASH, hit, 2, 90, 9)
				if e.far >= 4 then
					for i = 0, 3 do
						y += hop(e.at, FLOOR, punch - 0.26 * i, (e.z < 0 and 1.2 or 4.5) * (1 - 0.22 * i), 46, 5)
					end
					-- пока он сжимает кулаки, камень мелко дрожит
					y += 0.26 * ss(S.TsuBrace, S.TsuPunch, T) * (punch < 0 and 1 or 0) * math.sin(t * 60 + e.far * 3)
				end
				local sunk = e.z >= 2 and 7 * math.max(0, hit - 0.7 - 0.12 * (4 - e.z)) ^ 2 or 0
				e.q.CFrame = CF(e.at + UP * (y + (e.at.X - FLOOR.X) * a + (e.at.Z - FLOOR.Z) * b - sunk)) * ANG(-b - 0.05 * math.min(6, sunk), 0, a)
			end
		end
		-- море: перед волнами вода уходит, потом под остров идёт длинная тяжёлая зыбь
		local ebb = 1.8 * ss(S.TsuPunch, S.TsuRise + 1, T) * (1 - ss(S.TsuHit, S.TsuHit + 0.3, T))
		local heave = ss(S.TsuRise, S.TsuHit, T) * (1 - 0.6 * ss(S.TsuHit + 1, S.TsuHit + 3, T))
		local function level(at, own, near)
			local x, z = at.X - FLOOR.X, at.Z - FLOOR.Z
			local y = own * math.sin(x * 0.05 + z * 0.03 + t * 1.5) - ebb + 2.6 * heave * math.sin(math.abs(x) * 0.055 + t * 2.1)
			if near then
				return math.min(0.2, y * 0.4) -- у самого острова вода только опускается, иначе плита вылезет сквозь камень или закроет героя
			end
			return y + hop(at, CRASH, hit, 24, 95, 24) + hop(at, FLOOR, punch, 6, 60, 12) + hop(at, FLOOR, punch - 0.3, 4, 60, 12)
		end
		if live then
			-- то же море, но гладкое: далеко от острова ходит во весь рост, у камней тише
			local wash, boil = hit > 0 and hit < 3, punch > 0 and punch < 2.4
			local sea0, tm = 2.6 * heave, t * 1.5
			live.step(CF(FLOOR.X, SEA, FLOOR.Z), function(x, z)
				local ax, az = math.abs(x), math.abs(z)
				local y = 0.9 * math.sin(x * 0.05 + z * 0.03 + tm) + 0.5 * math.sin(x * 0.13 - z * 0.17 + t * 2.3) + 0.3 * math.sin(z * 0.31 + x * 0.09 - t * 2.9) - ebb + sea0 * math.sin(ax * 0.055 + t * 2.1)
				if wash then
					local far = math.sqrt(x * x + (z + 54) ^ 2)
					local q = (far - 95 * hit) / 24
					y += q * q < 6 and (z > 0 and 7 or 15) * math.exp(-q * q - far / 70) or 0
				end
				if boil then
					local far = math.sqrt(x * x + z * z)
					local q, r = (far - 60 * punch) / 12, (far - 60 * (punch - 0.3)) / 12
					y += (q * q < 6 and 7 * math.exp(-q * q - far / 70) or 0) + (r * r < 6 and punch > 0.3 and 4 * math.exp(-r * r - far / 70) or 0)
				end
				local near = 1 - ss(4.4 * C, 8 * C, math.max(ax, az))
				return near > 0 and y * (1 - near) + near * math.min(0.2, y * 0.4) or y
			end)
		end
		for _, e in sea do
			e.q.CFrame = CF(e.at + UP * level(e.at, 0.8, e.near))
		end
		for _, e in foam do
			if hit > 0 and not e.wide then -- острова больше нет: пену вокруг него уносит
				e.at += V(e.at.X - FLOOR.X, 0, e.at.Z - FLOOR.Z) * 1.6 * dt
			end
			e.q.CFrame = CF(e.at + V(e.wide and 5 * math.sin(e.s + t * 0.9) or 0, level(e.at, 0.8, not e.wide and hit <= 0), 0)) * ANG(0, e.a, 0)
		end
		-- удар кулаками дошёл до моря и взорвал его с двух сторон
		if punch >= 0.07 and not n.sea then
			n.sea = true
			local sides = {}
			for i, x in { -1, 1 } do
				sides[i] = { g = V(FLOOR.X + x * 58, SEA - 2, FLOOR.Z - 2), axis = V(-x * 0.2, 0, 1).Unit, face = V(-x, 0, -0.4) }
			end
			local real = Lev.spout(sides, 58, 46, { rush = 0.32, hang = 0.95 })
			for _, x in { -1, 1 } do
				if not real then
					Lev.clash(V(FLOOR.X + x * 60, SEA, FLOOR.Z + 6), V(-x * 0.25, 0, 1).Unit, 60, 44, 1.25, { wide = 0.8, flip = x < 0, away = V(x, 0, 0) })
				end
				Lev.mist(V(FLOOR.X + x * 56, SEA + 22, FLOOR.Z - 2), low and 3 or 8, 20, 9, 1.3, 6)
				Lev.drops(V(FLOOR.X + x * 46, SEA + 3, FLOOR.Z + 8), low and 5 or 16, { dir = V(x, 0, 0), speed = 30, up = 62, size = 1.6, r = 12, floor = SEA + 0.6, life = 1.4 })
			end
			if not live then
				Lev.surf(V(FLOOR.X, SEA, FLOOR.Z), 9, 120, 1.3)
			end
		end
		-- ДВА ЦУНАМИ: на горизонте поднимается длинный вал, растёт в стену, нависает и всей массой идёт на остров. Всё плавно, без рывков
		if T >= S.TsuRise and T < S.TsuHit then
			if not n.waves then
				n.waves, n.spit = Lev.twins(2), 0
				n.loop = Fx.heroLoop(n.hero.id, "r4", FLOOR)
				Fx.heroSound(n.hero.id, "u4")
			end
			local u, span = T - S.TsuRise, S.TsuHit - S.TsuRise
			local go, q = S.tsuGo(u), u / span
			local k = math.clamp(q / 0.8, 0, 1)
			local up = 0.05 + 0.95 * k * k * k * (k * (6 * k - 15) + 10)
			local h = HIGH * (1 + 0.08 * go)
			local far = 76 + 68 * (1 - go)
			-- сначала пологий вал на горизонте, потом стена, и только вблизи гребень падает вперёд
			local curl = 0.15 + 1.1 * ss(0.12, 0.55, q) + 1.75 * ss(0.5, 0.98, q)
			n.waves.step(dt, up, curl)
			n.spit -= dt
			for i, x in { -1, 1 } do
				local at = NEAR + V(x * far, -1.5, 0)
				local cf = CFrame.lookAt(at, at - V(x, 0, 0))
				n.waves.put(i, cf, h, LONG)
				if n.spit <= 0 then
					-- ветер срывает с гребня водяную пыль и уносит назад, у подошвы кипит пена
					for _ = 1, low and 1 or 2 do
						local lip = n.waves.lip(i, rng:NextNumber(-0.62, 0.5))
						kit.puff(lip + V(x * 3, 1, 0), 1, { texture = kit.PUFF, color = hex("DCE9FB"), color2 = hex("6FA3E8"), size = 3 + 6 * up, size2 = 9 + 14 * up, tr = 0.5, life = 1.1, speed = 7, up = 9 * up })
					end
					if curl > 1.6 then
						Lev.drops(n.waves.lip(i, rng:NextNumber(-0.6, 0.45)), 2, { dir = V(-x, 0, 0), speed = 30, up = 9, size = 1.1, floor = SEA + 0.6, life = 1.3 })
					end
					Lev.mist(at + V(-x * h * 0.42, 2 + 3 * up, rng:NextNumber(-0.8, 0.8) * HIGH), 1, 0, 4 + 8 * up, 1.1, 5)
				end
			end
			if n.spit <= 0 then
				n.spit = low and 0.22 or 0.05
			end
			Fx.addShake(0.04 + 0.5 * go)
			-- остров качнуло: через низкий край переплёскивает вода
			n.slop = (n.slop or 0.9) - dt
			if n.slop <= 0 and math.abs(a) > 0.012 then
				n.slop = low and 0.8 or 0.34
				local x = a > 0 and -1 or 1
				local p = FLOOR + V(x * 17, -1.5, rng:NextNumber(-10, 10))
				Lev.drops(p, low and 3 or 7, { dir = V(-x, 0, 0), speed = 9, up = 17, size = 0.9, r = 3, floor = FLOOR.Y - 1.8, life = 0.9, g = 46 })
				Lev.mist(p, low and 1 or 2, 2, 2.6, 0.9, 3)
			end
		end
		if hit >= 0 and not n.crashed then
			n.crashed = true
			if n.waves then
				n.waves.fall(1.7)
			end
			n.waves = nil
			-- вода взлетает за 0.75 с и падает ещё две: последний кадр идёт на фоне падающей стены
			Lev.crash(CRASH, 118, { axis = V(1, 0, 0), long = 128, wide = 0.4, life = 2.9, rush = 0.75, hang = 2.1, floor = SEA + 0.6, surf = live and 0 or 40, drop = live and 0.2 or 1, away = V(0, 0, -1) })
			Lev.blast(CRASH, 215, { life = 1.5, mist = 13 })
			Lev.blast(CRASH + UP * 6, 150, { life = 1.7, mist = 0, wait = 0.24 })
			-- обломки камня летят прямо из взрыва: вверх и в стороны, мимо камеры
			for i = 1, low and 5 or 20 do
				local a2, big = rng:NextNumber(-1, 1), rng:NextNumber(3, 9)
				Fx.Forms.fling((i % 3 == 0 and "flag" or "cobble") .. i % 3 + 1, CRASH + V(a2 * 44, 6, rng:NextNumber(4, 16)), V(a2 * 74, rng:NextNumber(52, 112), rng:NextNumber(12, 66)), i % 3 == 0 and V(big * 1.3, big * 0.45, big * 1.3) or big, hex(({ "4C5C80", "425173", "2E3B5C" })[i % 3 + 1]), { mat = Enum.Material.Slate, g = 78, floor = SEA - 1, life = 1.8, spin = 7 })
			end
			Fx.Cine.quake(1.4, 1.1)
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.07)
			Fx.fadeLoop(n.loop or {}, 0.5)
			n.loop = nil
			Fx.heroSound(n.hero.id, "h4")
		end
		-- УДАРНАЯ ВОЛНА дошла до героя: ветер и рваная вода летят мимо, от острова по морю уходит кольцо
		if hit >= 0.4 and not n.blown then
			n.blown = true
			n.rig.gust = 1.6
			Lev.gale(FLOOR + V(0, 1, 4), V(0, 0, 1), 24, { speed = 130, life = 0.9 })
			Lev.mist(FLOOR + V(0, 1, -6), low and 4 or 10, 12, 5, 1.2, 6)
			Lev.drops(FLOOR + V(0, 9, -16), low and 6 or 26, { dir = V(0, 0, 1), speed = 85, up = 9, size = 0.9, r = 16, floor = FLOOR.Y + 0.15, life = 0.9, g = 40 })
			-- кольцо воды расходится от острова по всему морю: его видно сверху
			if not live then
				Lev.surf(V(FLOOR.X, SEA + 2, FLOOR.Z), 15, 165, 2)
			end
			for i = 0, 2 do
				Fx.Light.ripple(CF(FLOOR.X, SEA + 7 + i, FLOOR.Z), 20, 175 - 30 * i, 1.5 - 0.3 * i, hex("6FA6F5"), 1.7, { wait = 0.16 * i, bright = 1 })
			end
			Fx.addShake(1.1)
			Fx.Cine.quake(0.8, 0.8)
			Fx.heroSound(n.hero.id, "d4", FLOOR)
		end
		-- вода, которую подбросило, долго падает дождём: капли, кольца на камне
		if hit >= 0.9 and not n.pour then
			n.pour = true
			for i = 0, 4 do
				Lev.drops(FLOOR + V(0, 34, 0), low and 5 or 20, { speed = 10, up = -8, size = 0.8, r = 26, floor = FLOOR.Y + 0.15, life = 1.3, g = 70, wait = 0.24 * i })
			end
		end
		if hit > 1.1 and t < n.wind + S.TsuHit + TAIL - 0.3 then
			n.rain = (n.rain or 0) - dt
			if n.rain <= 0 then
				n.rain = low and 0.16 or 0.045
				local turn, far = rng:NextNumber(0, TAU), rng:NextNumber(1, 9)
				Fx.Light.ripple(CF(FLOOR + V(math.cos(turn) * math.min(far, 5), 0.15, math.abs(math.sin(turn)) * far)), 0.2, rng:NextNumber(1, 2.2), 0.12, hex("B9D8FF"), 0.32)
			end
		end
		-- за спиной героя рушится вода: тяжёлые капли сыплются с неба до самого конца
		if hit > 0.9 and t < n.wind + S.TsuHit + TAIL - 0.25 then
			n.sheet = (n.sheet or 0) - dt
			if n.sheet <= 0 then
				n.sheet = low and 0.2 or 0.07
				Lev.drops(FLOOR + V(rng:NextNumber(-26, 26), rng:NextNumber(24, 40), rng:NextNumber(-34, -14)), low and 2 or 4, { speed = 5, up = -30, size = 0.34, r = 7, floor = SEA + 0.5, life = 1, g = 70 })
				-- у подножия стены стоит белая водяная пыль: вода бьёт в море
				for _ = 1, low and 1 or 3 do
					kit.puff(FLOOR + V(rng:NextNumber(-62, 62), rng:NextNumber(-3, 3), rng:NextNumber(-36, -19)), 1, { texture = kit.PUFF, color = hex("E6F1FF"), color2 = hex("7FB4F2"), size = 7, size2 = 20, tr = 0.28, life = 1.3, speed = 8, up = 9 })
				end
			end
		end
		-- ТОЧКА: удар пятой древка в камень. Щели вспыхнули, воздух дрогнул, воду вокруг сдуло
		if hit >= S.TsuStaff and not n.last then
			n.last = true
			local s = n.rig.scale
			local at = n.rig.bisCf and V(n.rig.bisCf.Position.X, FLOOR.Y, n.rig.bisCf.Position.Z) or FLOOR
			n.rig.gust = 1.8
			Fx.Light.flare(at + V(0, 0.6 * s, 0), 7 * s, hex("7FB2FF"), 0.3)
			Lev.rift.floor(at, 9 * s, { n = low and 7 or 12, life = 1.2, wide = 0.6, hole = 0.12, tint = hex("3A86FF") })
			for i = 0, low and 1 or 2 do
				Fx.Light.ripple(CF(at + V(0, 0.2 + 0.15 * i, 0)), 0.8 * s, (13 + 8 * i) * s, 0.34 * s, i == 0 and Color3.new(1, 1, 1) or hex("9CC6FF"), 0.45 + 0.12 * i, { wait = 0.05 * i, bright = 1.2 })
			end
			Lev.drops(at + V(0, 0.4, 0), low and 8 or 26, { speed = 34, up = 17, size = 0.36, r = 1.6 * s, floor = FLOOR.Y + 0.1, life = 0.8, g = 60 })
			Lev.mist(at + V(0, 0.6, 0), low and 4 or 9, 2.6 * s, 2.2, 0.8, 2)
			Fx.addShake(0.8)
			Fx.Cine.quake(0.5, 0.45)
			Fx.heroSound(n.hero.id, "pl", at)
			Fx.heroSound(n.hero.id, "n4", FLOOR)
		end
	end

	-- КАМЕРА: ОДИН КАДР ОТ НАЧАЛА ДО КОНЦА. Оператор обходит героя по кругу: спереди, к лицу, вниз к кулакам, ударом его отбрасывает, обход сбоку (за героем встаёт волна),
	-- за спину между двумя стенами воды, взрыв отбрасывает вверх, видно кольцо по всему морю, и падение вниз, к самому камню: герой стоит над камерой, за ним рушится вода.
	-- { T, радиус, угол (0 спереди, -90 слева, -180 сзади), высота, смотрит x, y, z, угол обзора, наклон }. near: размеры у героя, умножаются на его рост
	local KEYS = {
		{ -0.9, 13, 8, 1.5, 0, 3.8, 0, 52, 0, near = true },
		{ -0.5, 12, 6, 1.7, 0, 3.8, 0, 52, 0, near = true },
		{ 0.05, 9.4, -4, 2.2, 0.2, 3.3, 0, 54, 0.01, near = true },
		{ 0.62, 5.9, -18, 4, 0, 4.5, -0.2, 47, -0.02, near = true },
		{ 1.0, 5.3, -25, 3.6, 0, 4, -0.5, 46, -0.03, near = true },
		{ 1.5, 7.2, -16, 2.2, 0, 3.4, -0.2, 53, -0.01, near = true },
		{ 1.95, 6.6, -9, 2.2, 0, 3.2, -0.2, 50, 0.01, near = true },
		{ 2.34, 5.7, -4, 2.2, 0, 3.3, 0, 47, 0.02, near = true },
		{ 2.62, 12.6, -4, 2.6, 0, 3.9, 0, 74, 0, near = true },
		{ 3.0, 16, -20, 3.1, 0, 4.6, 0, 72, 0 },
		{ 3.5, 17, -64, 3.3, 3, 7.5, -1, 71, 0.03 },
		{ 4.05, 16.4, -116, 3.5, 5, 11, -9, 76, 0.02 },
		{ 4.65, 14.5, -161, 3.5, 1, 15, -22, 82, 0 },
		{ 5.3, 12.8, -178, 3.2, 0, 19, -30, 87, 0 },
		{ 5.7, 12.2, -181, 3, 0, 20, -30, 89, 0 },
		{ 5.98, 19, -182, 6, 0, 22, -36, 93, 0.02 },
		{ 6.36, 29, -185, 15, 0, 18, -34, 87, 0.03 },
		{ 6.72, 26, -191, 13.4, 0, 12, -22, 79, 0.02 },
		{ 7.17, 12.6, -202, 4.4, 0, 6.4, -5, 68, -0.01, near = true },
		{ 7.48, 8.6, -205, 1.6, 0, 4.7, 0, 63, -0.03, near = true },
		{ 8.15, 7.2, -198, 1.5, 0, 4.8, 0, 60, -0.02, near = true },
	}
	-- гладкая кривая через все точки без перелёта (наклон у каждой точки один слева и справа): скорость камеры нигде не рвётся
	local function smooth(rows, col, T)
		local n = #rows
		local i = 1
		while i < n - 1 and T >= rows[i + 1][1] do
			i += 1
		end
		local function slope(j) -- средний наклон отрезка j
			return (rows[j + 1][col] - rows[j][col]) / (rows[j + 1][1] - rows[j][1])
		end
		local function bend(j) -- наклон в точке j
			if j == 1 or j == n then
				return 0
			end
			local a, b = slope(j - 1), slope(j)
			if a * b <= 0 then
				return 0
			end
			local h0, h1 = rows[j][1] - rows[j - 1][1], rows[j + 1][1] - rows[j][1]
			local w0, w1 = 2 * h1 + h0, h1 + 2 * h0
			return (w0 + w1) / (w0 / a + w1 / b)
		end
		local a, b = rows[i], rows[i + 1]
		local h = b[1] - a[1]
		local k = math.clamp((T - a[1]) / h, 0, 1)
		local k2, k3 = k * k, k * k * k
		return a[col] * (2 * k3 - 3 * k2 + 1) + bend(i) * h * (k3 - 2 * k2 + k) + b[col] * (3 * k2 - 2 * k3) + bend(i + 1) * h * (k3 - k2)
	end
	local tracks = {} -- дорожка под рост героя
	local function track(size)
		if not tracks[size] then
			local rows = {}
			for i, e in KEYS do
				rows[i] = table.clone(e)
				for _, c in { 2, 4, 5, 6, 7 } do
					rows[i][c] *= e.near and size or c == 4 and 1 + (size - 1) * 0.5 or 1
				end
			end
			tracks[size] = rows
		end
		return tracks[size]
	end
	function D.shot(t, w, n)
		local T = t - w
		local rows = track(n.rig.scale)
		local v = {}
		for c = 2, 9 do
			v[c] = smooth(rows, c, T)
		end
		-- рука оператора: живая, но спокойная, на взрывах сильнее
		local live = 0.05 + 0.03 * v[2] ^ 0.5 + 0.12 * push(T - S.TsuPunch, 0.5) + 0.3 * push(T - S.TsuHit - 0.4, 0.5)
		local hx, hy = math.sin(t * 1.7) + 0.6 * math.sin(t * 3.1 + 1), math.sin(t * 2.1 + 2) + 0.5 * math.sin(t * 3.7)
		local a, b = sway(T)
		local turn = math.rad(v[3])
		local eye = FLOOR + V(math.sin(turn) * v[2] + hx * live * 0.5, v[4] + hy * live * 0.5, -math.cos(turn) * v[2])
		-- оператор стоит на том же острове и качается вместе с ним
		local near = 1 - ss(17, 26, v[2])
		eye += UP * near * 0.7 * ((eye.X - FLOOR.X) * a + (eye.Z - FLOOR.Z) * b)
		local at = FLOOR + V(v[5] + hx * live * 0.4, v[6] - hy * live * 0.3, v[7])
		return V(eye.X, math.max(eye.Y, FLOOR.Y + 1), eye.Z), at, v[8] + 7 * push(T - S.TsuPunch, 0.2) + 5 * push(T - S.TsuHit, 0.25), v[9] + 0.8 * near * a
	end
	return D
end
