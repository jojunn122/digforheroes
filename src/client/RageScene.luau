-- ЗАПАСНОЙ РЕЖИССЁР RED RECKONING: играет, пока большая сцена (ReckonScene) не загрузилась или если Mesh API выключен. Дорожка камеры общая.
-- РЕЖИССЁР RED RECKONING (Korrag, кнопка G): 10 секунд одним кадром по ролику владельца (2026-12-31): 240 кадров по 24 в секунду, кадр ролика это секунда * 24.
-- 0.0 стойка, голова опущена. 0.9 глаза зажглись, камера едет к лицу. 1.5 крик. 2.05 взрыв силы, камеру отбросило. 2.5 обручи, он меняется, растёт каменная броня.
-- 3.4 встал другим, молнии по горизонту. 5.0 меч идёт вверх. 6.6 меч над головой, камера ползёт к лицу. 8.35 замах, камера обходит сбоку. 9.0 удар: столб, шипы, кольцо, обломки.
-- ОДНО ВРЕМЯ НА ВСЁ: каждый кадр считается из t (секунды), событие срабатывает, когда t его прошло. Пропали кадры: сцена просто встаёт туда, где должна быть, и длится те же 10 секунд.
-- Равнина, небо и молнии здесь, всё, что на герое и вокруг него, в Rage. Облик, меч и броня свои.
return function(Fx, part, FLOOR)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local S = require(Shared.SkillShapes)
	local T = S.Rage
	local kit, Forms, Light, Cine = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex, ss = Color3.fromHex, Forms.ss
	local NEON, SMOOTH, SLATE = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Slate
	local PI, TAU, UP = math.pi, math.pi * 2, Vector3.yAxis
	local sin, cos, rad = math.sin, math.cos, math.rad
	local LOW = kit.QUALITY < 1
	local rng = Random.new(31)
	local SKY, HAZE, EARTH, FAR = hex("1A2326"), hex("35423F"), hex("8C8484"), hex("3A4547")
	local RED = hex("FF2436")
	local D = { FLASH = 0, from = Color3.new(), dark = "1A2326", ink = "1C0206", sub = "FFB8B0", line = "FF2436", title = { "FFFFFF", "FFB0A8", "FF2436" }, titleY = 0.8, titleW = 0.6, stroke = 4 }

	function D.length()
		return T.all
	end
	function D.titleAt()
		return T.proud + 0.35, T.lift - 0.1
	end
	-- вспышки: взрыв силы и удар. Белым экран не заливаем: видно, что происходит
	function D.white(t)
		return math.max(0.36 * math.exp(-math.max(0, t - T.burst) * 14) * (t >= T.burst and 1 or 0), 0.5 * math.exp(-math.max(0, t - T.hit) * 13) * (t >= T.hit and 1 or 0))
	end
	function D.prepare()
		Fx.Rage.prepare()
	end

	---------------------------------------------------------------------------
	-- РАВНИНА
	local built = false
	function D.stale()
		return Forms.solid("rageland1") and not built
	end
	local clouds, rims, land = {}, {}, nil
	function D.build(stage)
		built = Forms.solid("rageland1")
		clouds, rims = {}, {}
		local function put(size, cf, color, mat, solid)
			local p = part(size, cf, typeof(color) == "string" and hex(color) or color, 0, nil, mat)
			p.CanQuery, p.CastShadow = solid == true, false
			p.Parent = stage
			return p
		end
		-- форма из сетки остаётся на сцене навсегда, поэтому в пул не идёт
		local function form(name, cf, size, color)
			local h = Forms.take(name, color, SLATE, 0)
			Forms.put(h, cf, size)
			for _, p in h.parts do
				p.CastShadow, p.CanQuery, p.Parent = false, false, stage
			end
			return h
		end
		put(V(420, 4, 420), CF(FLOOR - V(0, 2.25, 0)), "3A3234", SLATE, true)
		form("rageland1", CF(FLOOR), V(46, 8, 46), EARTH)
		form("rageland1", CF(FLOOR - V(0, 0.35, 0)) * ANG(0, 0.7, 0), V(125, 14, 125), EARTH:Lerp(HAZE, 0.35))
		-- горы в два ряда: дальние светлее, как в дымке
		for i = 0, LOW and 6 or 11 do
			local a = i / (LOW and 7 or 12) * TAU
			local far = i % 2 == 0 and 118 or 150
			form("ragehill" .. i % 2 + 1, CF(FLOOR + V(sin(a) * far, -2, cos(a) * far)) * ANG(0, a, 0), V(120, rng:NextNumber(48, 76) * (far > 130 and 1.5 or 1), 70), FAR:Lerp(HAZE, far > 130 and 0.7 or 0.25))
		end
		-- руины: сзади справа и слева подальше
		for _, e in { { -36, 46, 26, 0.5 }, { 58, 62, 19, 2 }, { -66, -28, 22, 1.2 }, { 46, -44, 17, 4 } } do
			form("ragetower1", CF(FLOOR + V(e[1], -0.5, e[2])) * ANG(0, e[4], 0), V(e[3], e[3], e[3]), hex("6A6466"))
		end
		-- валуны
		for i = 1, LOW and 8 or 26 do
			local a, far, z = i * 2.4, 13 + 34 * math.sqrt(i / 26), rng:NextNumber(0.7, 2.6)
			form("cobble" .. i % 3 + 1, CF(FLOOR + V(cos(a) * far, z * 0.15, sin(a) * far)) * ANG(i, i * 2, 0), V(z, z * 0.7, z), hex("7A7274"))
		end
		-- НЕБО: коробка и тучи. Туча это картинка дыма, повёрнутая к середине, плывёт и краснеет, когда рядом бьёт молния
		local walls = {}
		for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, 1, 0) } do
			table.insert(walls, put(V(1, 1, 1) * 430 - V(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 428, CF(FLOOR + d * 200), D.dark, NEON))
		end
		-- у горизонта небо светлее: дымка полосами
		local m = LOW and 5 or 18
		for i = 0, m - 1 do
			local k = i / m
			for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1) } do
				put(V(math.abs(d.Z) * 392 + 1, 10 + 74 * k, math.abs(d.X) * 392 + 1), CF(FLOOR + d * (196 + i * 0.12) + V(0, 4 + 36 * k, 0)), hex("56625F"):Lerp(SKY, k ^ 0.6), NEON)
			end
		end
		for i = 1, LOW and 10 or 26 do
			local a = i * 2.4
			local low = (i * 0.618) % 1
			local h = Light.card("smoke")
			h.p.Parent = stage
			local cell = 256
			for k, f in h.faces do
				f.m.ImageRectOffset, f.m.ImageRectSize = Vector2.new((i % 4 + (k == 1 and 1 or 0)) * cell, (i // 4 % 3) * cell), Vector2.new(k == 1 and -cell or cell, cell)
			end
			clouds[i] = { h = h, a = a, far = 168 - 20 * low, y = 34 + 78 * low, w = rng:NextNumber(150, 250), tall = rng:NextNumber(80, 130), tone = HAZE:Lerp(hex("5A6B6C"), (i * 0.37) % 1), go = rng:NextNumber(-0.02, 0.02), hot = 0 }
		end
		-- СВЕТ: холодный сверху спереди, красный по контуру сзади. Красный разгорается вместе с силой
		for _, l in { { V(-9, 13, -15), "C6D6DA", 2.6, 58, 0 }, { V(10, 6, -13), "9DB0B6", 1.1, 46, 0 }, { V(-11, 9, 11), "FF3040", 2.6, 46, 1 }, { V(12, 8, 10), "FF3040", 2.6, 46, 1 }, { V(0, 2.2, -8), "FF2A3A", 1.6, 34, 2 }, { V(0, 17, 9), "A9C2CA", 2.4, 56, 0 } } do
			local p = put(V(0.2, 0.2, 0.2), CF(FLOOR + l[1]), l[2], NEON)
			p.Transparency = 1
			local q = Instance.new("PointLight")
			q.Color, q.Range, q.Shadows, q.Brightness = hex(l[2]), l[4], false, 0
			q.Parent = p
			table.insert(rims, { q = q, k = l[3], kind = l[5] })
		end
		return walls
	end

	---------------------------------------------------------------------------
	-- МОЛНИИ: { секунда, угол по горизонту (0 за спиной, + вправо на экране), высота начала, угол конца, высота конца }. y1 > 0: летит поперёк неба
	local BOLTS = {
		{ 3.3, 24, 60, 27, 0 }, { 3.55, 20, 58, 16, 0 }, { 3.72, -62, 26, -4, 22, 1 }, { 3.78, -36, 66, -34, 0 }, { 4.02, -40, 70, -38, 0 }, { 4.34, -34, 64, -39, 0 }, { 4.38, -60, 24, 44, 22, 1 }, { 4.66, 30, 70, 33, 0 },
		{ 4.98, 26, 66, 29, 0 }, { 5.08, 40, 60, 41, 0 }, { 5.34, -20, 60, -24, 0 }, { 5.42, 36, 62, 34, 0 }, { 5.66, -40, 72, -42, 0 }, { 5.98, 38, 60, 42, 0 }, { 6.25, -36, 70, -34, 0 }, { 6.62, -30, 58, -33, 0 }, { 7.15, 34, 62, 37, 0 },
		{ 7.55, 30, 66, 32, 0 }, { 8.0, 34, 62, 36, 0 }, { 8.45, 30, 60, 33, 0 }, { 8.62, -24, 70, -28, 0 }, { 8.8, 22, 64, 24, 0 }, { 9.75, 20, 64, 22, 0 },
	}
	local volt = 0 -- насколько сейчас светло от молнии
	local yaw = 0 -- куда смотрит камера: молнии бьют в кадре, а не за ним
	local function sky(deg, y)
		local a = yaw + rad(deg)
		return FLOOR + V(-sin(a) * 104, y, cos(a) * 104)
	end
	local function events(n)
		local here = function()
			return n.rig.feetAt or FLOOR
		end
		local id = n.hero.id
		local list = {
			{ 0.02, function() Fx.heroSound(id, "w5", FLOOR) end },
			{ T.eye, function() Fx.heroSound(id, "eye5", FLOOR) end },
			{ T.roar, function()
				Fx.Rage.roar(n.rig, T.burst - T.roar + 0.12)
				Fx.heroSound(id, "roar5", FLOOR)
				Fx.addShake(0.35)
			end },
			{ T.burst, function()
				n.rig.gust = 1.8
				Fx.Rage.power(n.rig, here, { color = EARTH:Lerp(Color3.new(), 0.35), mat = SLATE, dust = hex("6A5C5E") })
				Fx.heroSound(id, "burst5", FLOOR)
				Cine.quake(1, 0.7)
				n.loop = Fx.heroLoop(id, "r5", FLOOR)
			end },
			{ T.armor, function()
				Fx.heroSound(id, "armor5", FLOOR)
				Fx.addShake(0.4)
			end },
			{ T.armor + 0.34, function()
				Fx.Rage.sparks(FLOOR + V(0, 3.4, 0) * n.rig.scale, 26, 15, { g = 14, size = 0.6, r = 1.4, life = 0.8 })
			end },
			{ T.lift, function() Fx.heroSound(id, "lift5", FLOOR) end },
			{ T.coil, function() Fx.heroSound(id, "coil5", FLOOR) end },
			{ T.hit - 0.09, function() Fx.Rage.arc(n.rig, 0.4) end },
			{ T.hit, function()
				local tip = n.wake.blade(0.9) or FLOOR
				local g = V(tip.X, FLOOR.Y, tip.Z)
				n.at = g
				n.rig.gust = 2
				Fx.Rage.struck()
				Fx.Rage.strike(g, 17, { color = EARTH:Lerp(Color3.new(), 0.35), high = 120, dust = hex("5E5557") })
				Fx.heroSound(id, "h5", g)
				Cine.quake(1.6, 1)
				Fx.fadeLoop(n.loop or {}, 0.7)
				n.loop = nil
			end },
		}
		for _, b in BOLTS do
			table.insert(list, { b[1], function()
				Fx.Rage.volt(sky(b[2], b[3]), sky(b[4], b[5]), { w = b[6] and 0.42 or 0.85, life = 0.36, cloud = b[6] and 0.7 or 1.2 })
				volt = 1
				for _, c in clouds do -- ближние тучи краснеют
					local d = math.abs((c.a - (PI / 2 + yaw + rad(b[2])) + PI) % TAU - PI)
					c.hot = math.max(c.hot, 1 - ss(0.1, 0.75, d))
				end
				Fx.heroSound(id, "volt5", FLOOR)
			end })
		end
		table.sort(list, function(a, b)
			return a[1] < b[1]
		end)
		return list
	end

	function D.start(n)
		n.shapes[1].stage = true
		volt = 0
		n.wake = Fx.Rage.wake(n.rig, { double = n.double })
		n.list, n.next, n.ember = events(n), 1, 0
		Cine.night(0.72, T.all + 0.5, hex("2C383A"))
	end
	function D.stop(n)
		if n.wake then
			n.wake.drop()
		end
		Fx.fadeLoop(n.loop or {}, 0.4)
		Cine.dawn()
	end
	D.dance = "reckon"
	D.glare = hex("FF9C92") -- вспышка тёплая, а не серая
	D.out = Color3.new() -- сцена уходит в чёрное, а не в белое

	function D.step(n, t, _, dt)
		Fx.Rage.adapt(dt)
		n.wake.step(t, dt)
		while n.list[n.next] and t >= n.list[n.next][1] do
			local e = n.list[n.next]
			n.next += 1
			-- кадры пропали надолго: старые молнии догонять не нужно, главное не теряем
			if t - e[1] < 0.5 or e[1] == T.hit then
				e[2]()
			end
		end
		-- СВЕТ
		volt *= math.exp(-7 * dt)
		local power = 0.05 + 0.5 * ss(T.eye, T.roar, t) + 0.45 * ss(T.burst, T.burst + 0.1, t)
		local blast = math.exp(-math.max(0, t - T.burst) * 2.6) * (t >= T.burst and 1 or 0) + 1.6 * math.exp(-math.max(0, t - T.hit) * 3) * (t >= T.hit and 1 or 0)
		for _, e in rims do
			e.q.Brightness = Fx.lux(e.k * (e.kind == 0 and 1 - 0.25 * power or e.kind == 1 and power * (0.65 + 1.3 * volt) + blast or 0.35 * power + 1.6 * blast))
		end
		-- ТУЧИ плывут
		local lens = workspace.CurrentCamera.CFrame
		local cam = lens and lens.Position or FLOOR
		for _, c in clouds do
			c.a += c.go * dt
			c.hot *= math.exp(-2.6 * dt)
			local p = FLOOR + V(cos(c.a) * c.far, c.y, sin(c.a) * c.far)
			local red = math.min(1, c.hot + 0.36 * power + 0.4 * blast)
			Light.putCard(c.h, CFrame.lookAt(p, V(cam.X, p.Y - 20, cam.Z)), c.w, c.tall, c.tone:Lerp(hex("A01C28"), red), 0.42, 1)
		end
		-- ИСКРЫ в воздухе: медленно плывут всю сцену, чем больше силы, тем их больше
		n.ember -= dt
		if n.ember <= 0 and t < T.hit then
			n.ember = 0.09 / (1 + 2 * power)
			local look = lens or CF(FLOOR)
			local p = look.Position + look.LookVector * rng:NextNumber(5, 26) + look.RightVector * rng:NextNumber(-13, 13) + UP * rng:NextNumber(-6, 5)
			local z = rng:NextNumber(0.05, 0.1)
			if p.Y > FLOOR.Y then
				Forms.fling("needle", p, V(rng:NextNumber(1, 4), rng:NextNumber(0.5, 3), rng:NextNumber(-1, 1)) * (1 + power), V(z, z, z * 3.4), rng:NextNumber() < 0.6 and hex("FF8A3A") or RED:Lerp(hex("FF8A3A"), 0.4), { mat = NEON, g = -1.5, life = rng:NextNumber(1, 2), spin = 2 })
			end
		end
	end

	---------------------------------------------------------------------------
	-- КАМЕРА. Слои: 1 дорожка (KEYS), 2 слежение за головой, 3 угол обзора, 4 толчок от взрывов, 5 дрожь, 6 пружина возвращает на место.
	-- { секунда, радиус, угол (0 спереди, + к его левому боку), высота глаза, куда смотрит x, y, z, обзор, наклон }: размеры на рост героя 1
	local KEYS = {
		{ 0, 8.6, 5, 3.6, 0, 3.75, 0, 40, 0 },
		{ 0.75, 7.7, 3, 3.7, 0, 3.85, 0, 39, 0 },
		{ 1.12, 5.2, 1, 4.2, 0, 4.15, 0, 37, 0.01 },
		{ 1.42, 3.9, 0, 4.25, 0, 4.2, -0.3, 38, 0.02 },
		{ 1.86, 3.5, -1, 4.1, 0, 4.15, -0.3, 40, -0.015 },
		{ 2.0, 4.6, -1, 3.8, 0, 3.9, -0.1, 46, -0.01 },
		{ 2.26, 13.5, 0, 2.0, 0, 3.5, 0, 55, 0 },
		{ 2.8, 14.8, 1, 2.3, 0, 3.6, 0, 52, 0 },
		{ 3.3, 13.6, 3, 2.3, 0.2, 3.4, 0, 49, 0 },
		{ 3.8, 11.2, 7, 2.5, 1.2, 3.1, 0, 47, 0.01 },
		{ 4.6, 10.8, 10, 2.5, 1.2, 3.1, 0, 46, 0.01 },
		{ 5.3, 10, 8, 2.7, 0.9, 3.6, 0, 47, 0 },
		{ 6.1, 8.4, 4, 3.0, 0.2, 4.6, 0, 47, -0.01 },
		{ 6.9, 7.5, -4, 3.2, -0.1, 5.1, 0, 48, -0.02 },
		{ 7.7, 6.5, -14, 3.2, -0.1, 5.05, 0, 49, -0.03 },
		{ 8.25, 6.2, -24, 3.1, -0.1, 4.95, 0, 50, -0.03 },
		{ 8.55, 7.6, -36, 2.7, 0, 4.4, -0.2, 50, -0.01 },
		{ 8.85, 12.5, -50, 2.2, 0, 3.6, -1, 53, 0.01 },
		{ 9.05, 15.5, -55, 1.9, 0, 3.4, -2.8, 57, 0 },
		{ 9.35, 20, -56, 2.5, 0, 5.2, -3.4, 60, 0 },
		{ 10, 24, -58, 3.4, 0, 5.6, -3.4, 58, 0 },
		{ 11.4, 27, -61, 4.6, 0, 5.2, -3.4, 56, 0 },
	}
	-- гладкая кривая через все точки без перелёта: скорость камеры нигде не рвётся
	local function smooth(rows, col, x)
		local n, i = #rows, 1
		while i < n - 1 and x >= rows[i + 1][1] do
			i += 1
		end
		local function slope(j)
			return (rows[j + 1][col] - rows[j][col]) / (rows[j + 1][1] - rows[j][1])
		end
		local function bend(j)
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
		local k = math.clamp((x - a[1]) / h, 0, 1)
		local k2, k3 = k * k, k * k * k
		return a[col] * (2 * k3 - 3 * k2 + 1) + bend(i) * h * (k3 - 2 * k2 + k) + b[col] * (3 * k2 - 2 * k3) + bend(i + 1) * h * (k3 - k2)
	end
	-- затухающая пружина от удара в момент 0: толкнуло, качнулась, встала. Без случайных скачков
	local function spring(u, fast, back)
		return u > 0 and math.exp(-u * back) * sin(u * fast) or 0
	end
	D.keys, D.smooth = KEYS, smooth
	function D.shot(t, _, n)
		local s = n.rig.scale
		local v = {}
		for c = 2, 9 do
			v[c] = smooth(KEYS, c, t)
		end
		local turn = rad(v[3])
		yaw = turn
		local far = s * v[2]
		local eye = FLOOR + V(-sin(turn) * far, v[4] * s, -cos(turn) * far)
		local at = FLOOR + V(v[5], v[6], v[7]) * s
		-- 2: на крупных планах камера идёт за головой, но мягко
		local head = n.rig.frames.head
		if head then
			local want = head.Position - (FLOOR + V(0, 4.45, 0) * s)
			n.track = (n.track or want):Lerp(want, 0.12)
			local near = 1 - ss(6.5, 11, v[2])
			at += n.track * 0.75 * near
			eye += n.track * 0.35 * near
		end
		-- рука оператора: живая, но тихая
		local live = 0.018 * far ^ 0.6
		eye += V(sin(t * 1.3) + 0.5 * sin(t * 2.9 + 1), 0.8 * sin(t * 1.7 + 2) + 0.4 * sin(t * 3.3), 0) * live
		-- 4: волна силы толкает камеру назад и вверх. 5: дрожь двух частот гаснет сама
		local b, h = t - T.burst, t - T.hit
		local out = (eye - at).Magnitude > 0.1 and (eye - at).Unit or -Vector3.zAxis
		eye += out * (0.9 * spring(b, 9, 3.2) + 1.6 * spring(h, 8, 2.6)) * s
		local roar = ss(T.roar, T.roar + 0.1, t) * (1 - ss(T.burst - 0.1, T.burst, t))
		local tremble = 0.02 * roar * s
		local jolt = V(spring(b, 41, 5) + spring(h, 37, 4), spring(b, 53, 5) + 1.3 * spring(h, 47, 4), 0) * 0.32 * s
		eye += V(sin(t * 61), sin(t * 73 + 1), 0) * tremble + jolt
		at += jolt * 0.5
		return V(eye.X, math.max(eye.Y, FLOOR.Y + 0.9), eye.Z), at, v[8] + 5 * spring(b, 7, 3) + 7 * spring(h, 7, 3), v[9] + 0.02 * spring(h, 23, 4) + 0.012 * spring(b, 25, 4)
	end
	return D
end
