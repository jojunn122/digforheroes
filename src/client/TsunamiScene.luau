-- РЕЖИССЁР TWIN LEVIATHANS (Hodrek): каменный остров из блоков посреди тёмно-синего моря. Вид тот же, что у Q, E и R: не кино и не мультик.
-- Владелец (2026-12-24): тёмно-синие цвета, но без ночи и звёзд, 6 секунд, удар в обе стороны и силуэт в начале оставить. Первая сцена была «слишком кинематографично»,
-- черновик с обводкой, шарами пены, облаками и пружинками «слишком мультяшно». Двигаться тяжело и мощно.
-- Потом: «волны намного больше, реально цунами», «две волны столкнулись и всё разнесли», «удар мощнее», «волны ближе сразу», «богаче последний план».
-- Планы: чёрный силуэт, замах и присед, удар в обе стороны, герой между двумя стенами воды, волны врезаются друг в друга и рвут остров, герой на обломке на фоне падающей воды.
-- Чёрных полос нет. Время ударов в SkillShapes (S.Tsu*). Волны и всплеск рисует Leviathan, он же рисует замах и удар кулаками.
return function(Fx, part, FLOOR)
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local rng = Random.new(23)
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local FLASH, TAIL = 0.32, 1.7
	local LAST = 1 -- через сколько после столкновения последний план
	local PI, TAU = math.pi, math.pi * 2
	local low = Fx.kit.QUALITY < 1
	local UP, C = V(0, 1, 0), S.Cell
	local SEA = FLOOR.Y - 2.6 -- уровень воды
	local HIGH, LONG = 80, 0.8 -- высота волны и длина (доля обычной)
	local NEAR = V(FLOOR.X, SEA, FLOOR.Z - 58) -- середина волн: герой и камера стоят между ними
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
		return w + S.TsuRise + 0.12, w + S.TsuHit - 0.02
	end
	function D.white(t, w)
		local T = t - w
		local v = 0.7 * (1 - ss(0, 0.1, math.abs(t - FLASH)))
		return math.max(v, T >= S.TsuHit and 0.16 * (1 - ss(S.TsuHit, S.TsuHit + 0.12, T)) or 0)
	end

	local sea, foam, land = {}, {}, {}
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
				put(V(math.abs(d.Z) * 396 + 1, 12 + 75 * k, math.abs(d.X) * 396 + 1), CF(FLOOR + d * (197 + i * 0.25) + V(0, 6 + 37 * k, 0)), hex("2C62C4"):Lerp(hex(D.dark), k ^ 0.7):ToHex(), NEON)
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
	function D.step(n, t, w, dt)
		local T = t - w
		local Lev = Fx.Quake.lev
		local punch, hit = T - S.TsuPunch, T - S.TsuHit
		-- блоки острова ходят волной, как в Deepquake: от бисенто и от кулаков. Крайние слева и справа удар выбивает наружу, столкновение срывает почти все остальные.
		-- Под героем и между ним и камерой блоки целы
		for _, e in land do
			if not e.v and (punch > 0.02 + 0.004 * e.far and math.abs(e.x) >= 3 and math.abs(e.z) <= 2 or hit > 0.05 + 0.0025 * (e.at.Z - FLOOR.Z + 40) and e.far > 1.6 * C and (e.z < 1 or math.abs(e.x) >= 2)) then
				local out = V(e.x, 0, hit > 0 and e.z * 0.6 or 0).Unit
				e.v = out * rng:NextNumber(26, 60) + UP * rng:NextNumber(34, hit > 0 and 88 or 52)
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
				local y = e.far < 4 and 0 or hop(e.at, FLOOR, T, 1.3, 34, 4.5) + hop(e.at, FLOOR, punch, e.z < 0 and 1.2 or 4.5, 46, 5) + hop(e.at, CRASH, hit, 2, 90, 9)
				e.q.CFrame = CF(e.at + UP * y)
			end
		end
		-- вода качается, перед волнами чуть отступает
		local ebb = 1.2 * ss(S.TsuPunch, S.TsuRise + 0.4, T) * (1 - ss(S.TsuHit, S.TsuHit + 0.3, T))
		for _, e in sea do
			-- у самого острова вода только опускается, иначе плита вылезет сквозь камень или закроет героя
			e.q.CFrame = CF(e.at + UP * (e.near and 0.3 * math.sin(e.s + t * 1.5) - 0.5 * ebb or 0.8 * math.sin(e.s + t * 1.5) - ebb + hop(e.at, CRASH, hit, 16, 95, 22) + hop(e.at, FLOOR, punch, 6, 60, 12)))
		end
		for _, e in foam do
			local y = 0.5 * math.sin(e.s + t * 1.5) - ebb * (e.wide and 1 or 0.4) + hop(e.at, CRASH, hit, 16, 95, 22) + hop(e.at, FLOOR, punch, 6, 60, 12)
			if hit > 0 and not e.wide then -- острова больше нет: пену вокруг него уносит
				e.at += V(e.at.X - FLOOR.X, 0, e.at.Z - FLOOR.Z) * 1.6 * dt
			end
			e.q.CFrame = CF(e.at + V(e.wide and 5 * math.sin(e.s + t * 0.9) or 0, y, 0)) * ANG(0, e.a, 0)
		end
		-- удар кулаками дошёл до моря и взорвал его с двух сторон
		if punch >= 0.12 and not n.sea then
			n.sea = true
			for _, x in { -1, 1 } do
				Lev.clash(V(FLOOR.X + x * 62, SEA, FLOOR.Z - 8), V(0, 0, 1), 34, 30, 0.9)
			end
		end
		-- ДВА ЦУНАМИ: сразу рядом, тяжело нависли по обе стороны от героя и всей массой пошли друг на друга
		if T >= S.TsuRise and T < S.TsuHit then
			if not n.waves then
				n.waves, n.spit = { Lev.wave(LONG), Lev.wave(LONG) }, 0
				n.loop = Fx.heroLoop(n.hero.id, "r4", FLOOR)
				Fx.heroSound(n.hero.id, "u4")
			end
			local u = T - S.TsuRise
			local go = math.clamp((T - S.TsuSweep) / (S.TsuHit - S.TsuSweep), 0, 1)
			local h = HIGH * (0.3 + 0.7 * ss(-0.1, 0.75, u)) * (1 + 0.08 * go)
			local far = 118 - 14 * ss(0, S.TsuSweep - S.TsuRise, u) - (104 - 0.66 * HIGH) * go ^ 1.6
			n.spit -= dt
			for i, v in n.waves do
				local x = i == 1 and -1 or 1
				local at = NEAR + V(x * far, -1.5, 0)
				local cf = CFrame.lookAt(at, at - V(x, 0, 0))
				v.put(cf, h, 0.24 * go - 0.05, dt)
				if n.spit <= 0 then
					Lev.drops(v.lip(cf, h, rng:NextNumber(-0.7, 0.7)), 2, { dir = V(-x, 0, 0), speed = 34, up = 12, size = 2.4, floor = SEA + 0.6, life = 1.3 })
					Lev.mist(at + V(-x * h * 0.6, 3, rng:NextNumber(-0.8, 0.8) * h), 1, 0, 11, 1)
				end
			end
			if n.spit <= 0 then
				n.spit = low and 0.26 or 0.07
			end
			Fx.addShake(0.16 + 0.4 * go)
		end
		n.cut = hit > LAST
		if n.cut then
			-- капли бьют по камню вокруг героя: маленькие светлые кольца
			n.rain = (n.rain or 0) - dt
			if n.rain <= 0 then
				n.rain = low and 0.16 or 0.035
				local a, far = rng:NextNumber(0, TAU), rng:NextNumber(3, 11)
				Fx.Light.ripple(CF(FLOOR + V(math.cos(a) * far, 0.15, math.sin(a) * far)), 0.2, rng:NextNumber(1.2, 2.6), 0.14, hex("B9D8FF"), 0.32)
			end
			if not n.back then
				-- за спиной героя рушится стена воды во весь экран
				n.back = true
				Lev.clash(FLOOR + V(-14, SEA - FLOOR.Y, 74), V(1, 0, 0.12).Unit, 78, 74, 1.1, { from = 0.42 })
				Lev.clash(FLOOR + V(70, SEA - FLOOR.Y, 92), V(1, 0, -0.2).Unit, 62, 56, 1.2, { from = 0.36, flip = true })
				Lev.mist(FLOOR + V(0, 2, 44), low and 4 or 10, 34, 15, 1.3, 6)
			end
		end
		if hit >= 0 and not n.crashed then
			n.crashed = true
			local function gone()
				return n.cut
			end
			for _, v in n.waves or {} do
				v.fall(0.95, gone)
			end
			n.waves = nil
			Lev.crash(CRASH, 118, { axis = V(1, 0, 0), long = 128, wide = 0.4, life = 1.7, floor = SEA + 0.6, surf = 44, gone = gone })
			-- вода долетает до острова и падает вокруг героя
			for i = 0, 2 do
				Lev.drops(FLOOR + V(0, 34, 2), low and 6 or 28, { speed = 14, up = -4, size = 0.85, r = 22, floor = FLOOR.Y + 0.15, life = 1.3, g = 70, wait = 0.42 + 0.2 * i })
			end
			Lev.mist(FLOOR + V(0, 1, 0), low and 4 or 9, 15, 6, 1.4, 5)
			Fx.Cine.quake(1.3, 1.1)
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
			Fx.fadeLoop(n.loop or {}, 0.5)
			n.loop = nil
			Fx.heroSound(n.hero.id, "h4")
		end
	end

	-- КАМЕРА. Герой стоит лицом к -Z. Размер модели бывает разный: точки рядом с ним считаем от его роста
	local function shot(t, w, n)
		local k = n.rig.scale
		local function P(x, y, z)
			return FLOOR + V(x, y, z) * k
		end
		local T = t - w
		if t < FLASH then
			-- чёрный силуэт на белом
			return P(1.5, 1.4, -13 + t * 3), P(0, 3.8, 0), 52
		elseif T < S.TsuPunch - 0.1 then
			-- замах, бисенто в камень, присед: один план спереди, камера вздрагивает от удара и медленно подъезжает к кулакам
			local a, b = ss(FLASH - w, 0, T), ss(S.TsuBrace - 0.1, S.TsuPunch - 0.1, T)
			local y = -0.4 * push(T, 0.12)
			return P(4.2 - 1 * a - 2.6 * b, 2.6 + y, -13.4 + 1.2 * a + 2.6 * b), P(0.5 * (1 - b), 3.7 - 0.7 * b + 0.5 * y, 0), 58 - 7 * b, 0.03 * (1 - b)
		elseif T < S.TsuRise + 0.02 then
			-- удар в обе стороны: камеру отбросило назад
			local u = math.max(0, T - S.TsuPunch)
			return P(0, 2.7, -9.6 - 5.4 * out3(u / 0.2)), P(0, 3.8, 0), 70 + 10 * push(u, 0.16)
		elseif T < S.TsuHit then
			-- со спины, низко: по обе стороны нависли две стены воды и закрывают небо
			local u, go = ss(S.TsuRise, S.TsuSweep, T), ss(S.TsuSweep, S.TsuHit, T)
			return P(0, 3.4 + 0.8 * u - 0.6 * go, 12 + 3 * u - 2.5 * go), FLOOR + V(0, 15 + 5 * u + 3 * go, -30), 82 + 4 * u + 6 * go
		elseif T < S.TsuHit + LAST then
			-- взрыв: камеру отбросило далеко назад, за героем стена воды во весь экран, волны отлетают в стороны, блоки острова летят мимо
			local u = math.max(0, T - S.TsuHit)
			return FLOOR + V(4 + 3 * u, 7 + 3 * out3(u / 0.4), 24 + 15 * out3(u / 0.35) + 4 * u), FLOOR + V(0, 20 + 9 * out3(u / 0.4), -40), 82 + 8 * push(u, 0.2), 0.02
		end
		-- герой на обломке острова, спереди снизу, спокойный наезд
		local u = ss(S.TsuHit + LAST, S.TsuHit + TAIL, T)
		return P(-3 + 1 * u, 1.7 + 0.3 * u, -12.5 + 2 * u), P(0.6, 4.4, 0), 62, -0.02
	end
	function D.shot(t, w, n)
		local eye, at, fov, roll = shot(t, w, n)
		return V(eye.X, math.max(eye.Y, FLOOR.Y + 1.2), eye.Z), at, fov, roll
	end
	return D
end
