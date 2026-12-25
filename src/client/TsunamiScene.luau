-- РЕЖИССЁР TWIN LEVIATHANS (Hodrek): каменный остров из блоков посреди тёмно-синего моря. Вид тот же, что у Q, E и R: не кино и не мультик.
-- Владелец (2026-12-24): тёмно-синие цвета, но без ночи и звёзд, 6 секунд, удар в обе стороны и силуэт в начале оставить. Первая сцена была «слишком кинематографично»,
-- черновик с обводкой, шарами пены, облаками и пружинками «слишком мультяшно». Двигаться тяжело и мощно.
-- Потом: «волны намного больше, реально цунами», «две волны столкнулись и всё разнесли», «удар мощнее».
-- Теперь (2026-12-24): длинная продуманная сцена ОДНИМ КАДРОМ, «как будто оператор рядом стоит и снимает», без склеек. Поэтому камера идёт по одной гладкой дорожке KEYS.
-- Ход: силуэт, бисенто в камень, тяжёлый вдох и пар из носа, сжал кулаки, развёл руки (землетрясение), камера обходит героя, пока сзади плавно встают цунами,
-- остров качается, волны врезаются, ударная волна проходит через остров, камера взлетает над кольцом и возвращается к герою.
-- Чёрных полос нет. Время ударов в SkillShapes (S.Tsu*). Волны, пар, взрыв и удар кулаками рисует Leviathan.
return function(Fx, part, FLOOR)
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local rng = Random.new(23)
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local FLASH, TAIL = 0.32, 3
	local PI, TAU = math.pi, math.pi * 2
	local low = Fx.kit.QUALITY < 1
	local UP, C = V(0, 1, 0), S.Cell
	local SEA = FLOOR.Y - 2.6 -- уровень воды
	local HIGH, LONG = 90, 92 -- высота волны и размер в длину: вал тянется на LONG * 1.4 в обе стороны
	local NEAR = V(FLOOR.X, SEA, FLOOR.Z - 40) -- середина волн: герой и камера стоят между ними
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
		return w + S.TsuRise + 1.05, w + S.TsuSweep + 0.45
	end
	function D.white(t, w)
		local T = t - w
		local v = 0.7 * (1 - ss(0, 0.1, math.abs(t - FLASH)))
		return math.max(v, T >= S.TsuHit and 0.16 * (1 - ss(S.TsuHit, S.TsuHit + 0.12, T)) or 0)
	end

	local sea, foam, land, strips, tones = {}, {}, {}, {}, {} -- strips: светлая полоса неба у воды
	function D.build(stage)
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
		local n = low and 4 or 8
		local w = 200 / n
		for x = -n, n do
			for z = -n, n do
				table.insert(sea, { q = put(V(w, 6, w), CF(FLOOR.X + x * w, SEA - 3, FLOOR.Z + z * w), (x + z) % 2 == 0 and "1546AE" or "184DBC", SMOOTH), at = V(FLOOR.X + x * w, SEA - 3, FLOOR.Z + z * w), s = x * 1.3 + z * 0.7, near = math.max(math.abs(x), math.abs(z)) * w - w / 2 < 4.6 * C })
			end
		end
		-- пена: рваные узкие полосы вокруг острова и светлые блики на воде
		foam = {}
		for i = 1, low and 12 or 34 do
			local a = i / (low and 12 or 34) * TAU
			local far = 4.5 * C + rng:NextNumber(-1.5, 3)
			table.insert(foam, { q = put(V(rng:NextNumber(3, 8), 0.5, rng:NextNumber(0.5, 1.4)), CF(), i % 3 == 0 and "FFFFFF" or "B9D8FF", SMOOTH), at = V(FLOOR.X + math.cos(a) * far, SEA + 0.35, FLOOR.Z + math.sin(a) * far), a = -a + PI / 2 + rng:NextNumber(-0.3, 0.3), s = i * 1.7 })
		end
		for i = 1, low and 10 or 46 do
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
			s.Color, s.Brightness, s.Range, s.Shadows = hex(l[2]), 1.4 * Fx.lux(l[3] / 1.4), l[4], false
			s.Parent = p
		end
		return walls
	end

	function D.start(n)
		n.shapes[1].stage = true
		-- на первый миг всё небо белое: на нём чёрный силуэт
		for i, q in strips do
			tones[i] = tones[i] or q.Color
			q.Color = hex("B9C0CC")
		end
	end
	function D.stop(n)
		for _, w in n.waves or {} do
			w.drop()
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
	-- ОСТРОВ КАЧАЕТСЯ: чем ближе волны, тем сильнее. Наклон вбок и вперёд, после взрыва успокаивается. Герой стоит в середине, там блоки почти не ходят
	local function sway(T)
		local u = T - S.TsuRise
		if u <= 0 then
			return 0, 0
		end
		local hit = T - S.TsuHit
		local k = 0.072 * ss(0, S.TsuHit - S.TsuRise, u) + (hit > 0 and 0.05 * math.exp(-hit * 1.3) * (1 - math.exp(-hit * 9)) or 0)
		k *= hit > 0 and math.exp(-hit * 0.8) or 1
		return k * math.sin(u * 2.5), k * 0.6 * math.sin(u * 1.9 + 1)
	end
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
				local y = e.far < 4 and 0 or hop(e.at, FLOOR, T, 1.3, 34, 4.5) + hop(e.at, FLOOR, T - S.TsuBrace, 0.7, 34, 4.5) + hop(e.at, CRASH, hit, 2, 90, 9)
				if e.far >= 4 then
					for i = 0, 3 do
						y += hop(e.at, FLOOR, punch - 0.26 * i, (e.z < 0 and 1.2 or 4.5) * (1 - 0.22 * i), 46, 5)
					end
					-- пока он сжимает кулаки, камень мелко дрожит
					y += 0.16 * ss(S.TsuBrace, S.TsuPunch, T) * (punch < 0 and 1 or 0) * math.sin(t * 60 + e.far * 3)
				end
				local sunk = e.z >= 2 and 7 * math.max(0, hit - 0.7 - 0.12 * (4 - e.z)) ^ 2 or 0
				e.q.CFrame = CF(e.at + UP * (y + (e.at.X - FLOOR.X) * a + (e.at.Z - FLOOR.Z) * b - sunk)) * ANG(-b - 0.05 * math.min(6, sunk), 0, a)
			end
		end
		-- море: перед волнами вода уходит, потом под остров идёт длинная тяжёлая зыбь
		local ebb = 1.8 * ss(S.TsuPunch, S.TsuRise + 1.4, T) * (1 - ss(S.TsuHit, S.TsuHit + 0.3, T))
		local heave = ss(S.TsuRise, S.TsuHit, T) * (1 - 0.6 * ss(S.TsuHit + 1, S.TsuHit + 3, T))
		local function level(at, own, near)
			local x, z = at.X - FLOOR.X, at.Z - FLOOR.Z
			local y = own * math.sin(x * 0.05 + z * 0.03 + t * 1.5) - ebb + 2.6 * heave * math.sin(math.abs(x) * 0.055 + t * 2.1)
			if near then
				return math.min(0.2, y * 0.4) -- у самого острова вода только опускается, иначе плита вылезет сквозь камень или закроет героя
			end
			return y + hop(at, CRASH, hit, 24, 95, 24) + hop(at, FLOOR, punch, 6, 60, 12) + hop(at, FLOOR, punch - 0.3, 4, 60, 12)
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
			for _, x in { -1, 1 } do
				Lev.clash(V(FLOOR.X + x * 60, SEA, FLOOR.Z + 6), V(-x * 0.25, 0, 1).Unit, 60, 44, 1.25, { wide = 0.8, flip = x < 0, away = V(x, 0, 0) })
				Lev.drops(V(FLOOR.X + x * 46, SEA + 3, FLOOR.Z + 8), low and 5 or 16, { dir = V(x, 0, 0), speed = 30, up = 62, size = 2.6, r = 12, floor = SEA + 0.6, life = 1.4 })
			end
			Lev.surf(V(FLOOR.X, SEA, FLOOR.Z), 9, 120, 1.3)
		end
		-- ДВА ЦУНАМИ: на горизонте поднимается длинный вал, растёт в стену, нависает и всей массой идёт на остров. Всё плавно, без рывков
		if T >= S.TsuRise and T < S.TsuHit then
			if not n.waves then
				n.waves, n.spit = {}, 0
				for i = 1, low and 2 or 4 do
					n.waves[i] = Lev.wave() -- на компьютере по две с каждой стороны, внахлёст: стена до горизонта
				end
				n.loop = Fx.heroLoop(n.hero.id, "r4", FLOOR)
				Fx.heroSound(n.hero.id, "u4")
			end
			local u, span = T - S.TsuRise, S.TsuHit - S.TsuRise
			local go, k = S.tsuGo(u), math.clamp(u / (span * 0.76), 0, 1)
			local up = k * k * k * (k * (6 * k - 15) + 10)
			local h = HIGH * (0.03 + 0.97 * up) * (1 + 0.08 * go)
			local far = 60 + 84 * (1 - go)
			n.spit -= dt
			for i, v in n.waves do
				local x, back = i % 2 == 1 and -1 or 1, i > 2 and 1 or 0 -- вторая пара продолжает стену за спину героя, чуть дальше: шва в кадре не видно
				local at = NEAR + V(x * (far + back * 22), -1.5, back * 158)
				local cf = CFrame.lookAt(at, at - V(x, 0, 0))
				v.put(cf, h * (1 - 0.1 * back), -0.1 + 0.1 * up + 0.2 * go, dt, low and LONG * 1.5 or LONG)
				if n.spit <= 0 and up > 0.25 then
					Lev.drops(v.lip(cf, h, rng:NextNumber(-0.7, 0.7)), 2, { dir = V(-x, 0, 0), speed = 34, up = 12, size = 2.4, floor = SEA + 0.6, life = 1.3 })
				end
				if n.spit <= 0 then
					Lev.mist(at + V(-x * h * 0.6, 3, rng:NextNumber(-0.8, 0.8) * HIGH), 1, 0, 5 + 7 * up, 1)
				end
			end
			if n.spit <= 0 then
				n.spit = low and 0.26 or 0.07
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
			for _, v in n.waves or {} do
				v.fall(1.5)
			end
			n.waves = nil
			Lev.crash(CRASH, 118, { axis = V(1, 0, 0), long = 128, wide = 0.4, life = 2.9, floor = SEA + 0.6, surf = 40, away = V(0, 0, -1) })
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
			Lev.surf(V(FLOOR.X, SEA + 2, FLOOR.Z), 15, 165, 2)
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
		-- и ещё один выдох паром: он закончил
		if hit >= 2.02 and not n.last then
			n.last = true
			Lev.snort(n.rig, 0.5, 0.8)
			Fx.heroSound(n.hero.id, "n4", FLOOR)
		end
	end

	-- КАМЕРА: ОДИН КАДР ОТ НАЧАЛА ДО КОНЦА. Оператор обходит героя по кругу: спереди, к лицу, вниз к кулакам, ударом его отбрасывает, обход сбоку (за героем встаёт волна),
	-- за спину между двумя стенами воды, взрыв отбрасывает вверх, видно кольцо по всему морю, и спуск обратно к герою.
	-- { T, радиус, угол (0 спереди, -90 слева, -180 сзади), высота, смотрит x, y, z, угол обзора, наклон }. near: размеры у героя, умножаются на его рост
	local KEYS = {
		{ -0.9, 13, 6, 1.5, 0, 3.8, 0, 52, 0, near = true },
		{ -0.5, 12, 5, 1.7, 0, 3.8, 0, 52, 0, near = true },
		{ 0.05, 9.4, -4, 2.3, 0.2, 3.4, 0, 53, 0.01, near = true },
		{ 0.8, 5.9, -18, 4.1, 0, 4.4, -0.2, 46, -0.02, near = true },
		{ 1.3, 5.2, -26, 3.8, 0, 4.2, -0.5, 45, -0.03, near = true },
		{ 1.9, 5.5, -22, 3.3, 0, 3.8, -0.4, 47, -0.02, near = true },
		{ 2.5, 6.4, -11, 2.6, 0, 3.3, -0.2, 50, 0, near = true },
		{ 3.24, 5.6, -4, 2.2, 0, 3.3, 0, 47, 0.02, near = true },
		{ 3.5, 13, -4, 2.6, 0, 3.9, 0, 74, 0, near = true },
		{ 4.1, 16.5, -16, 3.1, 0, 4.4, 0, 72, 0 },
		{ 4.9, 17.5, -62, 3.3, 4, 7, 0, 70, 0.03 },
		{ 5.7, 16.5, -114, 3.5, 5, 10, -8, 75, 0.02 },
		{ 6.5, 14.5, -160, 3.5, 1, 14, -22, 81, 0 },
		{ 7.2, 12.6, -178, 3.2, 0, 18, -30, 86, 0 },
		{ 7.6, 12, -181, 3, 0, 19, -30, 88, 0 },
		{ 7.92, 19, -182, 6, 0, 22, -36, 93, 0.02 },
		{ 8.5, 34, -187, 18, 0, 18, -34, 86, 0.03 },
		{ 9.1, 38, -200, 22, 0, 11, -22, 76, 0.02 },
		{ 9.9, 21, -238, 8.5, 0, 5, -4, 62, 0 },
		{ 10.6, 9.6, -276, 3, 0, 4, -0.3, 50, -0.02, near = true },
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
