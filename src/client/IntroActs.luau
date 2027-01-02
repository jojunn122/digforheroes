-- ПОЯВЛЕНИЯ БОССОВ, у каждого героя своё. Каркас (камера, имя, SKIP, декорации) в Intro, позы в shared/Entrances. Режиссёр героя:
-- build(s): поставить декорации. idle(s, dt) -> CFrame: как ждёт. crack(s, k): прошла волна, тюрьма поддаётся.
-- start: когда начинается танец выхода (ноль поз в ARRIVE). cues: { { секунда, fn(s) } }. move(s, t) -> CFrame: где он в эту секунду.
-- tick(s, t, dt): каждый кадр. cam: ключи камеры (см. Intro). name: когда влетает имя. still: пока ждёт, не шевелится.
-- s: scale (рост), top (верх помоста), floor, exit (куда выйдет), W(x, y, z), face(p), prop, own, toss, every.
return function(Fx, part, Acts)
	local kit, Light, Forms, T = Fx.kit, Fx.Light, Fx.Forms, Fx.Foes.tools
	local LOW = kit.QUALITY < 1
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex, ss, over = Color3.fromHex, Forms.ss, Forms.over
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local SMOOTH, NEON, GLASS = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass
	local TAU, sin, cos = math.pi * 2, math.sin, math.cos
	local rng = Random.new()
	local STONE, DUST = hex("6A6576"), hex("8A8594")
	local ring, rocks, dust, mark = T.ring, T.rocks, T.dust, T.mark
	local R3 = function(a, b)
		return rng:NextNumber(a, b)
	end
	local function lite(n)
		return LOW and math.ceil(n * 0.45) or n
	end

	---------------------------------------------------------------------------
	-- ОБЩЕЕ
	-- прыжок по дуге из a в b
	local function arc(a, b, high, k)
		k = math.clamp(k, 0, 1)
		return a:Lerp(b, k) + V(0, high * 4 * k * (1 - k), 0)
	end
	-- два огонька глаз: вспыхнули, горят, гаснут. wide, y: где глаза на лице
	local function eyes(s, color, sec, wide, y)
		local u, list = s.scale, {}
		for i = 1, 2 do
			list[i] = Light.board("glow", { bright = 1.6, z = 1 })
			list[i + 2] = Light.board("star", { bright = 1.4, z = 1.2 })
		end
		Forms.act(sec, list, function(t, k)
			local head = s.rig.frames.head
			if s.rig.dead or not head then
				return true
			end
			local pop = 1 + 2.2 * math.exp(-t * 7)
			for i = 1, 2 do
				local p = (head * CF((i * 2 - 3) * (wide or 0.26) * u, (y or -0.17) * u, -0.72 * u)).Position
				local a = 1 - ss(0.75, 1, k)
				Light.show(list[i], p, 0.55 * u * pop * a, color, 0.25)
				Light.show(list[i + 2], p, 0.9 * u * (pop - 0.8) * a, WHITE, 0.1, 0.3)
			end
		end)
	end
	-- тяжёлое приземление: кратер, круги, камни, пыль
	local function land(p, r, c1, c2, k)
		mark("crater2", p, r * 0.62, hex("3A3642"), 4, 0.05)
		Forms.cracks(p, 9, r * 0.9, 3.6, hex("1E1B26"), c1)
		ring(p, 1, r * 1.5, 1.8 * k, c1, 0.5)
		ring(p, 1, r * 2.2, 0.8 * k, c2, 0.7, 0.06)
		rocks(p, 10, r * 0.6, STONE, 34)
		dust(p, 10, r * 0.8, DUST, 2.6 * k)
		Fx.addShake(0.9 * k, p)
		Fx.Cine.punch(4)
		Fx.sound("heavy", 0.8)
	end
	-- камни со свода падают вокруг
	local function rubble(s, n, wide)
		for i = 1, lite(n) do
			local a, r = R3(0, TAU), R3(0.35, 1) * wide
			local p = V(s.top.X + cos(a) * r, s.floor + R3(26, 36), s.top.Z + 14 + sin(a) * r * 0.7)
			Forms.fling("cobble" .. rng:NextInteger(1, 3), p, V(R3(-3, 3), R3(-14, 0), R3(-3, 3)), R3(1, 3.4), STONE:Lerp(BLACK, R3(0, 0.35)), { g = 60, life = R3(1.5, 2.1), floor = s.floor + 0.4 })
		end
	end
	-- столб: корона из трёх слоёв взлетает и рвётся
	local function geyser(p, r, h, core, color, edge, life, wait)
		local turn = R3(0, TAU)
		Forms.blow("crown", { core = core, color = color, edge = edge, life = life, wait = wait, at = function(k)
			local up = over(math.min(1, k * 2.4)) * (1 - 0.35 * ss(0.5, 1, k))
			return CF(p) * ANG(0, turn + k * 0.7, 0), V(r * (0.75 + 0.4 * k), h * up, r * (0.75 + 0.4 * k))
		end })
	end
	-- тонкая вспышка-разрез от a до b: пронеслась и истаяла
	local function slash(a, b, w, color, life, wait)
		local c, g = Light.line("solid", { bright = 1.8, z = 1 }), Light.line("glow", { bright = 1.5, z = 0.8 })
		Forms.act(life, { c, g }, function(_, k)
			local p = a:Lerp(b, math.min(1, k * 7))
			local thin = (1 - k) ^ 2
			Light.put(c, a, p, w * thin, w * 0.4 * thin, WHITE, 0, 0)
			Light.put(g, a, p, w * 5 * thin, w * 3 * thin, color, 0.3, 0.3)
		end, wait)
	end
	-- молния из a в b: белая жила, цветной ореол и два отростка, несколько раз меняет путь. o: w (ширина), color, life, flick, wait
	local function bolt(a, b, o)
		local len = (b - a).Magnitude
		local n = math.clamp(math.ceil(len / 3), 3, LOW and 5 or 10)
		local list, pts, last = {}, {}, -1
		for i = 1, n + 2 do
			list[i] = Light.line("solid", { bright = 2, z = 1 })
		end
		for i = 1, n do
			list[n + 2 + i] = Light.line("glow", { bright = 1.4, z = 0.5 })
		end
		local jag, w = math.min(2.6, len * 0.09), o.w * 0.24
		Forms.act(o.life, list, function(_, k)
			local turn = math.floor(k * (o.flick or 2))
			if turn > last then
				last = turn
				for i = 0, n do
					pts[i] = a:Lerp(b, i / n) + (i > 0 and i < n and rng:NextUnitVector() * jag * R3(0.4, 1) or Vector3.zero)
				end
				for i = 1, 2 do
					pts[-i] = pts[math.floor(n * i / 3)] + ((b - a).Unit + rng:NextUnitVector() * 0.9) * len * R3(0.12, 0.24)
				end
			end
			local thin = 1 - 0.75 * k
			for i = 1, n do
				Light.put(list[i], pts[i - 1], pts[i], w * thin, w * thin, WHITE, k * k, k * k)
				Light.put(list[n + 2 + i], pts[i - 1], pts[i], w * 6 * thin, w * 6 * thin, o.color, 0.3 + 0.6 * k, 0.3 + 0.6 * k)
			end
			for i = 1, 2 do
				Light.put(list[n + i], pts[math.floor(n * i / 3)], pts[-i], w * 0.7 * thin, 0.03, o.color:Lerp(WHITE, 0.5), k * k, k)
			end
		end, o.wait)
	end
	-- фигура обрывает эффект, если босса уже нет
	local function joint(s, name)
		local j = s.rig.frames[name]
		return j and j.Position or s.feet.Position + V(0, 3 * s.scale, 0)
	end
	local function say(s, key, pitch)
		Fx.heroSound(s.hero.id, key, nil, pitch)
	end

	---------------------------------------------------------------------------
	-- SKARN: вмёрз в глыбу льда посреди ноты. Бьётся сердце, загораются глаза, лёд лопается
	local ICE = { hex("9FE4FF"), hex("E9FBFF"), hex("3E8FD6") }
	Acts.Skarn = {
		start = 1.9, name = 3.15, still = true,
		build = function(s)
			local u = s.scale
			-- глыба: прозрачное тело, белые рёбра и иней. Вокруг острые кристаллы, по два отлетает с каждой волной
			s.core, s.frost = s.prop("ice"), s.prop("frost")
			for _, p in s.core.parts do
				p.Transparency, p.CastShadow = 0.58, false
			end
			s.core.put(s.face(s.W(0, -0.1, 0)))
			s.frost.put(s.face(s.W(0, -0.1, 0)))
			s.ice = {}
			for i = 1, 7 do
				local a = i / 7 * TAU + 0.25
				local front = sin(a) > 0.45 -- спереди кристаллы низкие: лицо видно
				local h = s.own(Forms.take("crystal" .. (i % 2 + 1), ICE[i % 3 + 1]:Lerp(ICE[1], 0.4), SMOOTH, 0.12))
				local k = (front and 1.3 or 3 + (i * 37 % 5) * 0.4) * u
				Forms.put(h, CF(s.W(cos(a) * 3.6 * u, -0.5, sin(a) * 2.9 * u)) * ANG(0, -a, 0) * ANG(0, 0, -0.4), V(k * 1.3, k, k * 1.3))
				s.ice[i] = { h = h, p = s.W(cos(a) * 3.6 * u, k * 0.4, sin(a) * 2.9 * u) }
			end
			-- иней расползся по помосту
			for i = 1, lite(6) do
				local a = i / lite(6) * TAU
				local h = s.own(Forms.take("fern" .. (i % 2 + 1), WHITE:Lerp(ICE[1], 0.35), SMOOTH, 0.15))
				Forms.put(h, CF(s.W(cos(a) * 5, 0.06, sin(a) * 5)) * ANG(0, -a - math.pi / 2, 0), V(6, 0.6, 7))
			end
			s.lamp = part(V(0.2, 0.2, 0.2), CF(s.W(0, 4, 3)), ICE[1], 1)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = ICE[1], 22, 0.9, s.lamp
			s.own({ give = function()
				s.lamp:Destroy()
			end })
		end,
		idle = function(s, dt)
			if s.every("mist", 0.5, dt) then
				Forms.puff(s.W(R3(-7, 7), 0.4, R3(2, 8)), V(R3(-1, 1), 0.2, R3(0.5, 2)), R3(1.6, 3), WHITE:Lerp(ICE[1], 0.3), { life = 1.8, up = 0.4, tr = 0.6, drag = 1 })
			end
			return s.face(s.W(0, 1, 0))
		end,
		crack = function(s, k)
			for _ = 1, 2 do
				local e = table.remove(s.ice, #s.ice > 4 and 3 or #s.ice)
				if e then
					s.free(e.h)
					Forms.give(e.h)
					for _ = 1, lite(9) do
						Forms.fling("shard" .. rng:NextInteger(1, 3), e.p, V(R3(-16, 16), R3(4, 22), R3(0, 20)), R3(0.6, 1.9), ICE[rng:NextInteger(1, 2)], { mat = GLASS, tr = 0.15, floor = s.top.Y + 0.2, life = 1.2 })
					end
				end
			end
			ring(s.top, 1, 14, 1.2, ICE[1], 0.5)
			kit.puff(s.W(0, 6, 4), 18, { color = WHITE, color2 = ICE[1], size = 0.8, life = 0.7, speed = 18 })
			Fx.addShake(0.4, s.top)
			Fx.sound("crunch", 1.3)
		end,
		cues = (function()
			local function beat(s)
				local at = s.W(0, 7.6, 3)
				Light.flare(at, 5, ICE[1], 0.3)
				ring(s.top, 6, 17, 0.9, ICE[1], 0.5)
				for _ = 1, lite(6) do
					Forms.fling("shard" .. rng:NextInteger(1, 3), s.W(R3(-5, 5), R3(3, 14), 5), V(R3(-6, 6), R3(0, 8), R3(4, 12)), R3(0.4, 1), WHITE, { mat = GLASS, tr = 0.2, floor = s.top.Y + 0.2 })
				end
				kit.puff(at, 14, { color = WHITE, color2 = ICE[1], size = 0.7, life = 0.8, speed = 12 })
				Fx.addShake(0.45, at)
				Fx.sound("crunch", 0.8)
			end
			return {
				{ 0.35, beat },
				{ 0.85, beat },
				{ 1.15, function(s)
					eyes(s, hex("6FE8FF"), 2.4, 0.215, -0.1)
					Fx.sound("warn", 0.7)
				end },
				{ 1.4, function(s)
					-- трещины разбегаются от груди к краям глыбы
					for i = 1, lite(9) do
						local a = i / lite(9) * TAU + R3(-0.2, 0.2)
						local from = s.W(cos(a) * 1.2, 8 + sin(a) * 1.4, 4.7)
						bolt(from, s.W(cos(a) * R3(5, 6.4), 8 + sin(a) * R3(5.5, 7), 3.8), { color = ICE[1], w = 0.7, life = 0.5, flick = 1 })
					end
					Fx.addShake(0.5, s.top)
					Fx.sound("crunch", 1.1)
				end },
				{ 1.9, function(s)
					local at = s.W(0, 7, 1)
					for _, e in s.ice do
						s.free(e.h)
						Forms.give(e.h)
					end
					for _, h in { s.core, s.frost } do
						s.free(h)
						Forms.give(h)
					end
					for i = 1, lite(44) do
						local d = rng:NextUnitVector()
						local k = R3(0.8, 3.2)
						Forms.fling(i % 3 == 0 and "crystal" .. rng:NextInteger(1, 3) or "shard" .. rng:NextInteger(1, 3), at + V(d.X * 4, d.Y * 6, d.Z * 3), V(d.X * 34, R3(4, 36), math.abs(d.Z) * 34 + 4), V(k * 0.6, k * 1.5, k * 0.6), ICE[rng:NextInteger(1, 3)]:Lerp(WHITE, R3(0, 0.4)), { mat = GLASS, tr = 0.12, floor = s.floor + 0.2, life = R3(1.1, 1.9), g = 60 })
					end
					Light.flare(at, 30, ICE[1], 0.4)
					ring(s.top, 2, 26, 2.4, ICE[1], 0.6)
					ring(s.top, 2, 36, 1, WHITE, 0.85, 0.08)
					dust(s.top, 14, 12, WHITE:Lerp(ICE[1], 0.35), 4)
					kit.puff(at, 60, { color = WHITE, color2 = ICE[1], size = 1.2, life = 1.1, speed = 46 })
					kit.light(at, ICE[1], 34, 3, 0.7)
					Fx.addShake(1.1, at)
					Fx.Cine.punch(6)
					say(s, "summon")
					Fx.sound("heavy", 0.9)
				end },
				{ 3.1, function(s)
					land(s.exit, 9, ICE[1], WHITE, 0.8)
					-- за спиной веером вырастают ледяные зубья
					for i = 1, LOW and 7 or 13 do
						local a = math.pi + (i - 0.5) / (LOW and 7 or 13) * math.pi
						local d = V(cos(a), 0, sin(a))
						local h, k = Forms.take("crystal" .. (i % 3 + 1), ICE[i % 3 + 1], SMOOTH, 0.08), R3(3.6, 6.4)
						local cf = CF(s.exit + d * R3(7.5, 9.5)) * ANG(0, -a, 0) * ANG(0, 0, -0.45)
						Forms.act(2.6, { h }, function(t, q)
							local g = over(math.min(1, t / 0.3)) * (1 - ss(0.82, 1, q))
							Forms.put(h, cf, V(k * 1.3, k * math.max(0.02, g), k * 1.3))
						end, i % 4 * 0.04)
					end
				end },
			}
		end)(),
		move = function(s, t)
			if t < 2.62 then
				return s.face(s.W(0, t < 1.9 and 1 or 1 - ss(1.9, 2.3, t), 0))
			end
			return s.face(arc(s.top, s.exit, 8, (t - 2.62) / 0.48))
		end,
		cam = {
			{ 0, -8, 6, 26, 0, 8.4, 0, 48 }, { 1.0, -4, 8, 23, 0, 9.6, 0, 44 }, { 1.4, -2.4, 9.4, 19.5, 0, 10.4, 0, 40 }, { 1.85, -2, 9.8, 18, 0, 10.8, 0, 38 },
			{ 1.9, 1, 5, 31, 0, 8, 0, 62, cut = true }, { 2.55, -3, 4.5, 34, 0, 9, 2, 62 }, { 2.85, -6, 3.6, 37, 0, 12, 9, 64 }, { 3.15, -8, 3, 38, 0, 6, 17, 60 }, { 4.7, -4.5, 6.6, 38, 0, 6.4, 17, 52 },
		},
	}

	---------------------------------------------------------------------------
	-- SELKA: сидит на летающей скале под сводом. Скала опускается и давит пол, он сходит по воздуху и ударом трости возвращает земле вес
	local VIOLET = { hex("A66BFF"), hex("E2CCFF"), hex("4A1F9E") }
	Acts.Selka = {
		pull = function(s, k)
			ring(s.top, 21, 3, 1.5 * k, VIOLET[1], 0.7)
			local high = s.feet.Position + V(0, 2, 0)
			for i = 0, 2 do
				Light.ripple(CF(high) * ANG(0.5 * (i - 1), 0, 0.4 * (i - 1)), 13 + 3 * i, 3, 1.1 * k, i == 1 and VIOLET[2] or VIOLET[1], 0.55, { wait = 0.07 * i })
			end
			for i = 1, lite(6) do
				local a = i / lite(6) * TAU + k
				bolt(s.W(cos(a) * 9, 0.3, sin(a) * 7), high + V(cos(a) * 2.5, -1, sin(a) * 2), { w = 0.5 * k, color = VIOLET[1], life = 0.35, flick = 3, wait = 0.05 * i })
				Forms.fling("cobble" .. rng:NextInteger(1, 3), s.W(cos(a) * 8, 0.4, sin(a) * 6), V(0, R3(14, 24) * k, 0), R3(0.5, 1.3), STONE, { g = 16, life = 1.2, floor = s.top.Y })
			end
		end,
		start = 2.0, name = 4.3,
		build = function(s)
			s.isle = s.prop("isle")
			s.isle.tint(VIOLET[1])
			s.high, s.y = 17, 17
			s.chips = {}
			for i = 1, LOW and 5 or 11 do
				s.chips[i] = { h = s.prop("chip", R3(0.5, 1.25)), a = i / (LOW and 5 or 11) * TAU, r = R3(8.5, 13), y = R3(-9, 4), w = R3(0.18, 0.34), spin = R3(-0.6, 0.6) }
			end
			s.halo = s.own(Light.hoop("solid", { bright = 1, le = 0.4 }))
			s.halo2 = s.own(Light.hoop("glow", { bright = 0.9, le = 0.6 }))
		end,
		-- скала, камни вокруг и светлые кольца под ней
		float = function(s, y, dt, lift)
			local t = s.now or 0
			s.now = t + dt
			t = s.now
			s.rock = CFrame.lookAt(s.W(0, y, 0), s.W(0, y, 1)) * ANG(0.03 * sin(t * 0.7), 0.05 * sin(t * 0.4), 0.03 * sin(t * 0.9))
			if not s.isle.gone and not s.fell then
				s.isle.put(s.rock)
				local k = (t * 0.55) % 1
				local low = s.rock * CF(0, -4 * s.scale - 3 * k, 1.2 * s.scale)
				Light.putHoop(s.halo, low, 2 + 7 * k, 0.5 * (1 - k), VIOLET[1], 0.2 + 0.6 * k)
				Light.putHoop(s.halo2, s.rock * CF(0, -4 * s.scale, 1.2 * s.scale), 3, 2.2, VIOLET[1], 0.6)
			end
			for _, c in s.chips do
				if not c.h.gone and not s.fell then
					local a = c.a + t * c.w
					c.h.put(CF(s.W(cos(a) * c.r, y + c.y + 0.7 * sin(t * 0.8 + c.a * 3) + (lift or 0) * (1 + 0.4 * sin(c.a * 5)), sin(a) * c.r - (lift or 0) * 0.3)) * ANG(t * c.spin, t * c.spin * 0.7, 0))
				end
			end
		end,
		sit = function(s)
			return s.rock * CF(0, -1.72 * s.scale, 0.1 * s.scale)
		end,
		idle = function(s, dt)
			s.y += (s.high - s.y) * math.min(1, dt * 1.6)
			Acts.Selka.float(s, s.y + 0.6 * sin(s.t * 0.8), dt)
			if s.every("dust", 0.7, dt) then
				kit.puff(s.W(R3(-8, 8), 0.4, R3(-6, 8)), 3, { color = VIOLET[2], color2 = VIOLET[1], size = 0.45, life = 1.8, speed = 2, up = 9 })
			end
			return Acts.Selka.sit(s)
		end,
		crack = function(s, k)
			-- тянет его вниз: скала проседает, камни с помоста подлетают
			s.high = 17 - 2 * (k - 1)
			ring(s.top, 16, 2, 1.6, VIOLET[1], 0.6)
			for _ = 1, lite(12) do
				Forms.fling("cobble" .. rng:NextInteger(1, 3), s.W(R3(-9, 9), 0.4, R3(-6, 9)), V(0, R3(9, 20), 0), R3(0.4, 1.1), STONE, { g = 14, life = 1.6 })
			end
			Fx.addShake(0.4, s.top)
			Fx.sound("warn", 0.6)
		end,
		cues = {
			{ 0.05, function(s)
				s.y0 = s.y
				say(s, "summon")
				Fx.Cine.quake(0.35, 2)
			end },
			{ 0.5, function(s)
				-- тяжесть стягивает свет к скале, камни рвутся вверх
				Acts.Selka.pull(s, 1)
			end },
			{ 1.1, function(s)
				Acts.Selka.pull(s, 1.4)
				Fx.addShake(0.45, s.top)
			end },
			{ 1.75, function(s)
				-- под скалой продавило помост
				mark("crater2", s.top, 6, hex("2E2840"), 6, 0.05)
				Forms.cracks(s.top, 11, 11, 5, hex("1B1428"), VIOLET[1])
				ring(s.top, 2, 22, 2, VIOLET[1], 0.6)
				dust(s.top, 12, 10, DUST, 2.8)
				Fx.addShake(0.8, s.top)
				Fx.sound("heavy", 0.6)
			end },
			{ 3.55, function(s)
				ring(s.exit, 1, 9, 0.7, VIOLET[2], 0.6)
				dust(s.exit, 6, 4, DUST, 1.4)
			end },
			{ 4.2, function(s)
				-- трость стукнула: всё, что висело, рухнуло
				local p = s.exit + V(0, 0, 2)
				ring(p, 1, 20, 2.4, VIOLET[1], 0.7)
				ring(p, 1, 32, 1, VIOLET[2], 0.95, 0.06)
				Forms.cracks(p, 13, 15, 4, hex("17101F"), VIOLET[1])
				mark("crater1", p, 5, hex("2E2840"), 4, 0.05)
				Light.flare(p + V(0, 1, 0), 16, VIOLET[1], 0.35)
				kit.light(p + V(0, 3, 0), VIOLET[1], 32, 3, 0.6)
				kit.puff(p + V(0, 1, 0), 40, { color = VIOLET[2], color2 = VIOLET[1], size = 0.9, life = 0.8, speed = 40 })
				s.fell = true
				Forms.give(s.halo)
				Forms.give(s.halo2)
				s.free(s.halo)
				s.free(s.halo2)
				for _, c in s.chips do
					s.toss(c.h, V(R3(-2, 2), -30, R3(-2, 2)), V(R3(-3, 3), 0, R3(-3, 3)), { floor = s.floor, r = 0.5 * s.scale * 0.4, life = 5, g = 140 })
				end
				s.toss(s.isle, V(3, 8, -1), V(0, 0, 0), { floor = s.top.Y, r = 1.75 * s.scale, life = 5, g = 90, mid = V(0, -1.4, 1.2) * s.scale, lay = ANG(0.25, 0, -1.35), laid = 0.55, thud = function(q)
					land(q, 13, VIOLET[1], VIOLET[2], 1)
					rocks(q, 14, 9, hex("5A5C74"), 40)
				end })
				Fx.Cine.punch(-5)
				Fx.Cine.quake(0.6, 0.9)
				Fx.addShake(1, p)
				Fx.sound("heavy", 0.7)
			end },
		},
		move = function(s, t)
			local A, u = Acts.Selka, s.scale
			local low = 4.45 * u
			local y = (s.y0 or s.y) + (low - (s.y0 or s.y)) * ss(0, 1.8, t)
			if not s.fell then
				A.float(s, y + 0.3 * sin(t * 2) * (1 - ss(1.4, 1.8, t)), t - (s.last or 0), 14 * ss(0.6, 2, t))
			end
			s.last = t
			local seat = s.rock and A.sit(s) or s.face(s.W(0, y, 0))
			if t < 2.05 then
				return seat
			end
			-- встал на край скалы, потом три ступени по воздуху
			local edge = s.W(0, low, 0.5 * u)
			if t < 2.6 then
				return s.face(seat.Position:Lerp(edge, ss(2.05, 2.55, t)))
			end
			local k = math.clamp((t - 2.6) / 0.95, 0, 1)
			local p = edge:Lerp(s.exit, k)
			-- на каждой ступени чуть задерживается
			local drop = (k * 3 - sin(k * 3 * TAU) / TAU * 0.8) / 3
			return s.face(V(p.X, edge.Y + (s.exit.Y - edge.Y) * drop, p.Z))
		end,
		tick = function(s, t, dt)
			-- пол отпускает мелкие камни, пока скала давит
			if t < 4.1 and s.every("rise", 0.09, dt) then
				local a, r = R3(0, TAU), R3(5, 19)
				Forms.fling("cobble" .. rng:NextInteger(1, 3), s.top + V(cos(a) * r, -0.4, sin(a) * r + 4), V(0, R3(5, 11), 0), R3(0.4, 1.3), STONE:Lerp(VIOLET[1], 0.12), { g = -5, life = R3(0.9, 1.7), spin = 4 })
			end
			-- ступени: круг под стопой
			for i, at in { 2.8, 3.05, 3.32 } do
				if t >= at and (s.steps or 0) < i then
					s.steps = i
					local p = s.feet.Position
					Light.ripple(CF(p), 0.5, 5.5, 0.7, VIOLET[1], 0.6, { bright = 1.3 })
					Light.ripple(CF(p), 0.5, 3.5, 0.35, WHITE, 0.5, { bright = 1.3 })
				end
			end
		end,
		cam = {
			{ 0, -9, 2, 25, 0, 20, 0, 66 }, { 1.0, -8, 2.6, 24, 0, 17, 0, 62 }, { 1.95, -6, 5, 23, 0, 14, 0, 58 },
			{ 2.0, 9, 13, 21, 0, 16.4, 2, 50, cut = true }, { 2.6, 12, 10, 25, 0, 15, 4, 54 }, { 3.55, 15, 4, 34, -0.5, 7.4, 14, 54 }, { 4.2, 15.5, 3.4, 34, -0.5, 8, 11, 56 }, { 5.4, 12, 6.4, 39, 0, 7.6, 12, 54 },
		},
	}

	---------------------------------------------------------------------------
	-- BOZZO: сидит в бочке. Руки выстреливают в стороны, хватаются за колонны, и он стреляет собой, как из рогатки
	local STAVES = 10
	Acts.Bozzo = {
		start = 0.7, name = 3.0,
		build = function(s)
			s.hoops = s.prop("hoops", 1.22)
			s.staves = {}
			for i = 1, STAVES do
				s.staves[i] = s.prop("stave", 1.22)
			end
			s.hop = 9
			Acts.Bozzo.tub(s, s.face(s.top))
		end,
		tub = function(s, cf)
			s.hoops.put(cf)
			for i, h in s.staves do
				h.put(cf * ANG(0, i / STAVES * TAU, 0))
			end
		end,
		idle = function(s, dt)
			s.hop += dt
			local t = s.t
			local j = math.max(0, 1 - s.hop / 0.5)
			local y = 3.2 * j * (1 - j) * 4 * 0.6
			local sway = 0.035 * sin(t * 1.3) + 0.16 * j * sin(s.hop * 30)
			local cf = s.face(s.W(0, y, 0)) * ANG(0, 0, sway)
			Acts.Bozzo.tub(s, cf)
			-- выглянул, осмотрелся, спрятался
			local peek = ss(0.1, 0.5, sin(t * 0.9))
			return cf * CF(0, (-1.5 + 0.95 * peek) * s.scale, 0)
		end,
		crack = function(s)
			s.hop = 0
			ring(s.top, 1, 9, 1, hex("E8493C"), 0.4)
			dust(s.top, 6, 5, DUST, 1.4)
			for _ = 1, lite(8) do
				Forms.fling("needle", s.W(R3(-3, 3), 5, 3.6), V(R3(-12, 12), R3(6, 18), R3(6, 16)), V(0.5, 0.4, R3(1.4, 3)), hex("B4763C"), { floor = s.top.Y + 0.2 })
			end
			Fx.addShake(0.4, s.top)
			Fx.sound("crunch", 0.9)
		end,
		cues = {
			{ 0.05, function(s) s.hop = 0; Fx.sound("crunch", 0.8) end },
			{ 0.4, function(s) s.hop = 0; Fx.sound("crunch", 1); dust(s.top, 6, 5, DUST, 1.4) end },
			{ 1.0, function(s)
				Fx.sound("stretch", 0.8)
				Fx.addShake(0.5, s.top)
				kit.puff(s.W(0, 8, 0), 20, { color = hex("FFE9C0"), color2 = hex("E8493C"), size = 0.8, life = 0.5, speed = 30 })
			end },
			{ 1.05, function(s)
				-- ладони вцепились
				for _, n in { "fistL", "fistR" } do
					local p = joint(s, n)
					Light.flare(p, 9, hex("FFD9A0"), 0.25)
					rocks(p, 5, 1.5, STONE, 14)
					dust(p, 5, 3, DUST, 1.6)
				end
				Fx.sound("crunch", 0.7)
			end },
			{ 1.74, function(s)
				-- выстрелил собой: клёпки веером, обручи катятся
				for i, h in s.staves do
					local a = i / STAVES * TAU
					-- вперёд не летят: доска падала прямо перед ним и закрывала его камере
					local side = sin(a) < 0 and -1 or 1
					local d = V(side * math.max(0.8, math.abs(sin(a))), 0, math.min(cos(a), -0.1))
					s.toss(h, d * R3(16, 26) + V(0, R3(16, 30), 0), V(d.Z, 0, -d.X) * R3(4, 9) + V(0, R3(-3, 3), 0), { floor = s.floor, r = 0.5, life = 4, mid = V(0, 1.75, -1.55) * s.scale })
				end
				table.clear(s.staves)
				s.toss(s.hoops, V(-9, 24, 12), V(3, 1, 5), { floor = s.floor, r = 0.6, life = 4, mid = V(0, 1.8, 0) * s.scale })
				ring(s.top, 1, 18, 1.8, hex("FFD9A0"), 0.5)
				dust(s.top, 12, 9, hex("CDB79A"), 3)
				kit.puff(s.W(0, 4, 0), 34, { color = hex("FFE9C0"), color2 = hex("B4763C"), size = 0.9, life = 0.7, speed = 40 })
				Fx.addShake(0.9, s.top)
				Fx.Cine.punch(6)
				Fx.sound("stretch", 1.3)
				Fx.sound("heavy", 1.1)
			end },
			{ 2.7, function(s)
				land(s.exit, 11, hex("FF5A46"), hex("FFE0A0"), 1.05)
				say(s, "summon")
			end },
			{ 3.2, function(s)
				-- раскинул руки: хлопок воздуха
				ring(s.exit, 2, 17, 1.4, hex("FFD34D"), 0.5)
				local mid = joint(s, "torso")
				for i = 1, LOW and 9 or 16 do
					local a = i / (LOW and 9 or 16) * TAU + R3(-0.1, 0.1)
					local d, far = V(cos(a), sin(a), 0), R3(11, 17)
					slash(mid + d * 6, mid + d * far, 0.4, hex(i % 2 == 0 and "FFD34D" or "FF7A5A"), 0.42)
				end
				kit.puff(joint(s, "torso"), 30, { color = hex("FFD34D"), color2 = hex("FF5A46"), size = 0.9, life = 0.8, speed = 34, up = -6 })
			end },
		},
		move = function(s, t)
			local u = s.scale
			if t < 1.74 then
				local y = -1.5 * u + 1.25 * u * ss(0.75, 1.0, t) - 0.75 * u * ss(1.05, 1.65, t)
				local j = math.max(0, 1 - (t < 0.4 and t or t - 0.4) / 0.35)
				local shake = t < 0.75 and j or ss(1.05, 1.7, t) * 0.8
				local cf = s.face(s.W(0, t < 0.75 and 1.3 * j * (1 - j) * 4 or 0, 0)) * ANG(0.05 * shake * sin(t * 47), 0, 0.09 * shake * sin(t * 39))
				if #s.staves > 0 then
					Acts.Bozzo.tub(s, cf)
				end
				return cf * CF(0, y, 0)
			end
			return s.face(arc(s.W(0, 1, 0), s.exit, 15, (t - 1.74) / 0.96))
		end,
		tick = function(s, t, dt)
			-- след полёта
			if t > 1.76 and t < 2.68 and s.every("trail", 0.035, dt) then
				Forms.puff(joint(s, "torso") + rng:NextUnitVector() * 1.2, V(0, 1, 0), R3(1.6, 2.8), WHITE:Lerp(hex("FFD9A0"), 0.4), { life = 0.5, up = 1, tr = 0.25 })
			end
		end,
		cam = {
			{ 0, 5, 7, 18, 0, 6.5, 0, 48 }, { 0.7, 3.5, 7, 17, 0, 7, 0, 48 }, { 0.98, 2.5, 5, 27, 0, 11, 0, 74 }, { 1.7, 2, 3.6, 30, 0, 9, 0, 76 }, { 2.15, -3, 5, 34, 0, 16, 8, 60 }, { 2.7, -8, 3, 38, 0, 6, 17, 62 },
			{ 3.3, -6.5, 4, 38, 0, 7, 17, 60 }, { 4.6, -4, 6.4, 39, 0, 7, 17, 54 },
		},
	}

	---------------------------------------------------------------------------
	-- TAZO: за каменной плитой с тремя клинками. Три разреза, тишина, плита разъезжается, а он уже стоит перед тобой
	local GREEN = { hex("5FE08A"), hex("D8FFE4"), hex("1E6A44") }
	local CUTS = { { 1.4, 0.2 }, { 3.5, -0.4 }, { 5.6, 0.3 } } -- высота посередине и наклон, как в модели
	Acts.Tazo = {
		start = 0.55, name = 3.35,
		build = function(s)
			local u = s.scale
			s.slabs, s.slide = {}, 0
			s.stone = s.face(s.W(0, 0, 2.1 * u))
			for i = 1, 4 do
				s.slabs[i] = s.prop("slab" .. i)
				s.slabs[i].tint(GREEN[1]:Lerp(GREEN[3], 0.45))
			end
			s.scars = {}
			Acts.Tazo.stack(s, 0)
			-- лепестки пыли на ветру и четыре свечи по краям помоста
			for i = 1, 4 do
				local a = (i - 0.5) / 4 * math.pi
				local h = s.own(T.round(hex("E9DFC8"), 0, true))
				T.setDisc(h, s.W(cos(a) * 9.4, 0.9, sin(a) * 9.4), 0.42, 1.8)
				local fire = s.own(Light.board("glow", { bright = 1.3, z = 0.6 }))
				s["fire" .. i] = { fire, s.W(cos(a) * 9.4, 2.5, sin(a) * 9.4) }
			end
		end,
		-- верх каждого разреза съезжает вдоль него: k доля роста
		stack = function(s, k)
			local dx, dy = 0, 0
			for i, h in s.slabs do
				if i > 1 then
					local b = CUTS[i - 1][2]
					local way = b > 0 and 1 or -1 -- вниз по наклону. У модели x смотрит в другую сторону
					dx, dy = dx + way * k, dy - math.abs(b) * k
				end
				if not h.gone and not h.free then
					h.put(s.stone * CF(dx * s.scale, dy * s.scale, 0) * CF(h.at))
				end
			end
		end,
		cut = function(s, i, wide)
			local u, c = s.scale, CUTS[i]
			local function at(x)
				return (s.stone * CF(-x * u, (c[1] + c[2] * x) * u, -0.72 * u)).Position
			end
			return at(-(wide or 2.7)), at(wide or 2.7)
		end,
		idle = function(s, dt)
			for i = 1, 4 do
				local f = s["fire" .. i]
				Light.show(f[1], f[2] + V(0.06 * sin(s.t * 7 + i), 0, 0), 1.7 + 0.25 * sin(s.t * 11 + i * 2), hex("FFC46A"), 0.2, math.pi / 2, 1.4)
			end
			if s.every("leaf", 0.6, dt) then
				kit.puff(s.W(R3(-10, 10), R3(3, 9), R3(3, 8)), 2, { color = GREEN[2], color2 = GREEN[1], size = 0.35, life = 2, speed = 3, up = -1 })
			end
			return s.face(s.W(0, 0, -0.4 * s.scale))
		end,
		crack = function(s, k)
			-- изнутри прилетел разрез: на плите остаётся светлая черта
			local i = math.clamp(k - 1, 1, 2)
			if s.scars[i] then
				return
			end
			local a, b = Acts.Tazo.cut(s, i)
			slash(a, b, 0.7, GREEN[1], 0.5)
			local h = s.own(Light.line("solid", { bright = 1, le = 0.3 }))
			Light.put(h, a, b, 0.16, 0.1, GREEN[2], 0.15, 0.15)
			s.scars[i] = h
			for _ = 1, lite(8) do
				Forms.fling("cobble" .. rng:NextInteger(1, 3), a:Lerp(b, R3(0, 1)), V(R3(-6, 6), R3(2, 12), R3(8, 18)), R3(0.4, 1), hex("7E8A86"), { floor = s.top.Y + 0.2 })
			end
			Fx.addShake(0.35, s.top)
			Fx.sound("slash", 1.1)
		end,
		cues = (function()
			local list = {}
			for i, at in { 0.75, 0.91, 1.07 } do
				list[i] = { at, function(s)
					local a, b = Acts.Tazo.cut(s, 4 - i, 3.6)
					if i % 2 == 0 then
						a, b = b, a
					end
					slash(a, b, 1.1, GREEN[1], 0.45)
					for _ = 1, lite(7) do
						Forms.fling("cobble" .. rng:NextInteger(1, 3), a:Lerp(b, R3(0.2, 0.8)), (b - a).Unit * R3(6, 18) + V(0, R3(2, 12), R3(6, 14)), R3(0.4, 1.1), hex("7E8A86"), { floor = s.top.Y + 0.2 })
					end
					Light.flare(a:Lerp(b, 0.5), 8, GREEN[1], 0.2)
					s.slide = 0.05 * i
					Fx.addShake(0.45, s.top)
					Fx.sound("slash", 0.95 + 0.12 * i)
				end }
			end
			table.insert(list, { 1.3, function(s) eyes(s, GREEN[1], 0.8) end })
			table.insert(list, { 1.74, function(s)
				-- прошёл насквозь: куски отлетают в стороны
				local u = s.scale
				local fly = { [2] = { V(24, 12, 10), V(1.5, -1, -4) }, [3] = { V(-22, 16, 8), V(2, 1, 5) }, [4] = { V(15, 24, 5), V(3, 1, -4) } }
				for i, f in fly do
					local h = s.slabs[i]
					h.free = true
					s.toss(h, f[1], f[2], { floor = s.floor, r = 0.6 * u, life = 5, thud = function(p)
						ring(p, 1, 7, 1, DUST, 0.4)
						dust(p, 7, 4, DUST, 2)
						rocks(p, 4, 3, hex("7E8A86"), 18)
						Fx.addShake(0.35, p)
						Fx.sound("heavy", 1.2)
					end })
				end
				for _, h in s.scars do
					s.free(h)
					Forms.give(h)
				end
				dust(s.stone.Position, 10, 7, DUST, 2.6)
				-- три полосы ветра до самого места остановки
				for i = -1, 1 do
					slash(s.W(i * 2.4, 4 + i * 1.6, 2), s.exit + V(i * 2.8, 5 + i * 1.8, 5), 0.5, GREEN[1], 0.5, 0.02 * (i + 1))
				end
				Fx.Cine.punch(5)
				Fx.sound("slash", 0.7)
				say(s, "summon")
			end })
			table.insert(list, { 1.97, function(s)
				ring(s.exit, 1, 14, 1.5, GREEN[1], 0.5)
				dust(s.exit, 10, 7, DUST, 2.4)
				mark("slit1", s.exit, 6, hex("1E2A26"), 3, 0.05)
				rocks(s.exit, 8, 5, STONE, 26)
				Fx.addShake(0.7, s.exit)
			end })
			table.insert(list, { 3.37, function(s)
				-- щелчок ножен
				local p = joint(s, "pelvis")
				Forms.glint(p + V(-1.6, 0, 2), 7, WHITE, 0.35)
				ring(s.exit, 1, 22, 0.8, GREEN[2], 0.6)
				Light.ripple(CF(p), 1, 16, 0.5, GREEN[1], 0.5, { bright = 1.3 })
				Fx.addShake(0.3, s.exit)
				Fx.sound("ui", 0.7)
			end })
			return list
		end)(),
		move = function(s, t)
			if t < 1.74 then
				-- в тишине верх начинает съезжать сам
				Acts.Tazo.stack(s, s.slide + 0.55 * ss(1.25, 1.74, t) ^ 2)
				return s.face(s.W(0, 0, -0.4 * s.scale))
			end
			local k = 1 - (1 - math.clamp((t - 1.74) / 0.24, 0, 1)) ^ 2
			return s.face(s.W(0, 0, -0.4 * s.scale):Lerp(s.exit, k))
		end,
		cam = {
			{ 0, 5, 6, 27, 0, 8.5, 4, 48 }, { 0.7, 2, 6.5, 24, 0, 8.4, 4, 46 }, { 1.7, 0.5, 6.8, 22.5, 0, 8.2, 4, 45 },
			{ 1.74, -15, 4.5, 33, 0, 6, 9, 64, cut = true }, { 2.1, -13, 4, 34, 0, 5.5, 15, 60 }, { 3.0, -9.5, 9, 34, 0, 7.4, 17, 50 }, { 3.6, -8, 10, 35, 0, 7, 17, 50 }, { 4.6, -5, 8, 38, 0, 6.8, 17, 53 },
		},
	}

	---------------------------------------------------------------------------
	-- TILDA: сидит на грозовой туче, свесив ноги. Созывает молнии и съезжает на туче, как на волне
	local STORM = { hex("5FC4FF"), hex("EAF8FF"), hex("2A4FA8") }
	local function strike(s, x, z, big)
		local p = V(s.top.X + x, s.floor, s.top.Z + z)
		local from = p + V(R3(-6, 6), 40, R3(-4, 4))
		bolt(from, p, { color = STORM[1], w = big and 3.4 or 2.4, life = big and 0.42 or 0.3, flick = 3 })
		Light.flare(p + V(0, 1.5, 0), big and 22 or 13, STORM[1], 0.3)
		kit.light(p + V(0, 4, 0), STORM[1], 34, 3, 0.3)
		ring(p, 1, big and 18 or 8, big and 1.8 or 1, STORM[1], 0.45)
		mark("crater1", p, big and 4 or 2.6, hex("20222E"), 3, 0.05)
		rocks(p, big and 9 or 5, big and 5 or 3, STONE, 28)
		kit.puff(p + V(0, 1, 0), big and 40 or 18, { color = WHITE, color2 = STORM[1], size = 0.8, life = 0.5, speed = 36 })
		Fx.addShake(big and 0.9 or 0.55, p)
		Fx.sound("dungeon", big and 0.8 or 1.2)
	end
	Acts.Tilda = {
		start = 0.5, name = 3.65,
		build = function(s)
			s.cloud = s.prop("storm")
			s.cloud.tint(STORM[1])
			s.high, s.y = 11, 11
		end,
		sky = function(s, cf, dt)
			s.at = cf
			if not s.cloud.gone then
				s.cloud.put(cf)
				if s.every("rain", 0.07, dt) then
					-- дождь тонкими нитями
					local h = Light.line("solid", { bright = 1, le = 0.3 })
					local p = (cf * CF(R3(-3.4, 3.4) * s.scale, -2.4 * s.scale, R3(-0.6, 1.4) * s.scale)).Position
					Forms.act(0.34, { h }, function(_, k)
						local a = p - V(0, k * 14, 0)
						Light.put(h, a, a - V(0, 2.2, 0), 0.1, 0.05, STORM[1]:Lerp(WHITE, 0.4), 0.3, 0.6)
					end)
				end
				if s.every("flash", 0.8, dt) then
					bolt(cf * (V(R3(-2.6, 0), -2.2, 0.2) * s.scale), cf * (V(R3(0, 2.6), -1.2, -1.5) * s.scale), { color = STORM[1], w = 1, life = 0.2 })
				end
			end
			return cf
		end,
		idle = function(s, dt)
			s.y += (s.high - s.y) * math.min(1, dt * 2)
			local cf = s.face(s.W(1.5 * sin(s.t * 0.4), s.y + 0.6 * sin(s.t * 0.9), 0)) * ANG(0, 0, 0.04 * sin(s.t * 0.7))
			return Acts.Tilda.sky(s, cf, dt) * CF(0, -1.72 * s.scale, 0)
		end,
		crack = function(s, k)
			s.high = 11 - 1.5 * (k - 1)
			strike(s, (k % 2 == 0 and -1 or 1) * 9, 6)
		end,
		cues = {
			{ 0.25, function(s) strike(s, 11, 2) end },
			{ 1.15, function(s) strike(s, -10, 7) end },
			{ 1.45, function(s) strike(s, 9, 10); say(s, "summon") end },
			{ 1.7, function(s)
				dust(s.at.Position, 8, 6, STORM[2]:Lerp(STORM[1], 0.3), 2.4)
				Fx.sound("warn", 1.1)
			end },
			{ 3.05, function(s)
				-- туча пролетела дальше и разошлась клубами
				local p = s.at.Position
				s.free(s.cloud)
				Forms.give(s.cloud)
				for _ = 1, lite(16) do
					local d = rng:NextUnitVector()
					Forms.puff(p + d * R3(1, 5), V(d.X, d.Y * 0.4, d.Z) * R3(8, 18), R3(3, 6), hex(rng:NextNumber() < 0.5 and "8E9CC0" or "566088"), { life = R3(0.6, 1.1), up = 1 })
				end
				kit.puff(p, 30, { color = WHITE, color2 = STORM[1], size = 0.8, life = 0.7, speed = 30 })
			end },
			{ 3.3, function(s)
				ring(s.exit, 1, 10, 1.1, STORM[1], 0.45)
				dust(s.exit, 8, 5, DUST, 1.8)
				Fx.addShake(0.4, s.exit)
			end },
			{ 3.6, function(s)
				-- главная молния бьёт в поднятый посох и растекается по полу
				local tip = joint(s, "handR") + V(0, 3.4 * s.scale, 0)
				bolt(tip + V(3, 34, -2), tip, { color = STORM[1], w = 4.4, life = 0.55, flick = 4 })
				Light.flare(tip, 26, STORM[1], 0.45)
				kit.light(tip, STORM[1], 34, 3.4, 0.6)
				ring(s.exit, 1, 24, 2.2, STORM[1], 0.65)
				ring(s.exit, 1, 34, 0.9, WHITE, 0.85, 0.06)
				for i = 1, lite(8) do
					local a = i / lite(8) * TAU + R3(-0.2, 0.2)
					bolt(s.exit + V(cos(a) * 2, 0.5, sin(a) * 2), s.exit + V(cos(a) * R3(11, 16), 0.5, sin(a) * R3(11, 16)), { color = STORM[1], w = 1.3, life = 0.4, flick = 3, wait = 0.04 })
				end
				kit.puff(tip, 50, { color = WHITE, color2 = STORM[1], size = 0.9, life = 0.8, speed = 44 })
				Fx.addShake(1, tip)
				Fx.Cine.punch(5)
				Fx.sound("dungeon", 0.7)
			end },
		},
		-- путь тучи: вверх и назад, широкой дугой мимо камеры, над местом выхода и прочь
		path = { { 1.7, 0, 11, 0 }, { 2.1, -13, 15, 5 }, { 2.5, -12, 9.5, 17 }, { 2.85, 0, 5.5, 19 }, { 3.1, 13, 9, 14 } },
		ride = function(s, t)
			local P = Acts.Tilda.path
			local i = 1
			while i < #P - 1 and t >= P[i + 1][1] do
				i += 1
			end
			local p0, a, b, p3 = P[i - 1] or P[i], P[i], P[i + 1], P[i + 2] or P[i + 1]
			local len = b[1] - a[1]
			local k = math.clamp((t - a[1]) / len, 0, 1)
			local q = {}
			for f = 2, 4 do
				local m0, m1 = (b[f] - p0[f]) / math.max(0.05, b[1] - p0[1]) * len, (p3[f] - a[f]) / math.max(0.05, p3[1] - a[1]) * len
				q[f] = a[f] * (2 * k ^ 3 - 3 * k * k + 1) + m0 * (k ^ 3 - 2 * k * k + k) + b[f] * (3 * k * k - 2 * k ^ 3) + m1 * (k ^ 3 - k * k)
			end
			return s.W(q[2], q[3], q[4])
		end,
		move = function(s, t)
			local A, u = Acts.Tilda, s.scale
			local dt = t - (s.last or 0)
			s.last = t
			local p = t < 1.7 and s.W(0, s.y + (11 - s.y) * ss(0, 1, t), 0) or A.ride(s, math.min(t, 3.1))
			local lean = t < 1.7 and 0 or 0.35 * sin((t - 1.7) / 1.4 * TAU)
			if t < 3.05 then
				A.sky(s, s.face(p) * ANG(0, 0, lean), dt)
			end
			local sit = -1.72 * u * (1 - ss(0.5, 0.85, t))
			if t < 2.72 then
				return s.at * CF(0, sit, 0)
			end
			s.off0 = s.off0 or s.at.Position
			return s.face(arc(s.off0, s.exit, 5, (t - 2.72) / 0.58))
		end,
		tick = function(s, t, dt)
			if t > 1.7 and t < 3.05 and s.every("wake", 0.04, dt) then
				Forms.puff((s.at * CF(R3(-3, 3) * s.scale, -1.4 * s.scale, 1.4 * s.scale)).Position, V(0, 0.5, -3), R3(2.6, 4.4), hex("7C8AB4"), { life = 0.7, tr = 0.15 })
			end
		end,
		cam = {
			{ 0, 7, 4, 23, 0, 13, 0, 58 }, { 0.9, 6, 5, 25, 0, 14.5, 0, 62 }, { 1.65, 6, 6, 29, 0, 15, 0, 60 }, { 2.1, 5, 6, 33, -9, 17, 5, 60 }, { 2.5, 4, 5, 38, -10, 13, 15, 64 }, { 2.95, 4, 4.4, 41, 1, 11.5, 17, 64 },
			{ 3.5, 5.5, 3.2, 41, 0, 10.5, 17, 66 }, { 3.95, 5, 4, 41, 0, 9, 17, 62 }, { 4.8, 3.5, 6, 40, 0, 7.6, 17, 56 },
		},
	}

	---------------------------------------------------------------------------
	-- BRAMBLE: спит в огромном бутоне. Лепестки раскрываются, он просыпается и салютует цветком под самый свод
	local LEAF = { hex("7EE05A"), hex("F4FFC0"), hex("2E7A34") }
	local PINK = { hex("FF8AB4"), hex("FFD6E4"), hex("E0487E") }
	Acts.Bramble = {
		start = 1.5, name = 3.75,
		build = function(s)
			local base = s.face(s.top)
			s.calyx = s.prop("calyx")
			s.calyx.put(base)
			s.petals = {}
			for i = 1, 5 do
				s.prop("sepal").put(base * ANG(0, (i + 0.5) / 5 * TAU, 0))
			end
			-- внутренний ряд смыкается, внешний держит его снаружи
			for i = 1, 10 do
				local out = i > 5
				s.petals[i] = { h = s.prop("petal", out and 1.06 or 0.98), a = (i % 5 + (out and 0.5 or 0)) / 5 * TAU, out = out, late = 0.13 * (1 - cos((i % 5 + (out and 0.5 or 0)) / 5 * TAU)) + (out and 0 or 0.08) }
			end
			s.wide, s.goal = 0.02, 0.02
			Acts.Bramble.bloom(s, function() return s.wide end)
		end,
		bloom = function(s, open)
			local base = s.face(s.top)
			for _, p in s.petals do
				if not p.h.gone then
					local q = open(p) + (p.out and 0.06 or 0)
					p.h.put(base * ANG(0, p.a, 0) * CF(0, 0.55 * s.scale, 0) * ANG(-q, 0, 0))
				end
			end
		end,
		idle = function(s, dt)
			s.wide += (s.goal - s.wide) * math.min(1, dt * 3)
			local breath = 0.02 * sin(s.t * 1.4)
			Acts.Bramble.bloom(s, function(p)
				return s.wide + breath + 0.01 * sin(s.t * 1.1 + p.a)
			end)
			if s.every("pollen", 0.45, dt) then
				kit.puff(s.W(R3(-6, 6), R3(3, 15), R3(0, 7)), 3, { color = hex("FFE98A"), color2 = LEAF[1], size = 0.45, life = 2.2, speed = 3, up = 1.4 })
			end
			return s.face(s.W(0, 0.72 * s.scale, 0))
		end,
		crack = function(s, k)
			s.goal = 0.02 + 0.15 * (k - 1)
			ring(s.top, 1, 12, 1.2, PINK[1], 0.5)
			kit.puff(s.W(0, 12, 0), 30, { color = hex("FFE98A"), color2 = PINK[1], size = 0.7, life = 1.4, speed = 16, up = -3 })
			Fx.addShake(0.3, s.top)
			Fx.sound("good", 0.7)
		end,
		cues = (function()
			local function pulse(s)
				ring(s.top, 4, 16, 1, LEAF[1], 0.5)
				kit.puff(s.W(0, 9, 3), 14, { color = LEAF[2], color2 = PINK[1], size = 0.6, life = 1, speed = 14 })
				Fx.addShake(0.3, s.top)
				Fx.sound("good", 0.6)
			end
			return {
				{ 0.15, pulse },
				{ 0.55, pulse },
				{ 0.9, function(s)
					s.open0 = s.wide
					Light.flare(s.W(0, 9, 0), 20, PINK[1], 0.5)
					kit.light(s.W(0, 8, 0), PINK[1], 34, 2.4, 0.9)
					kit.puff(s.W(0, 6, 0), 60, { color = hex("FFE98A"), color2 = PINK[1], size = 0.8, life = 1.6, speed = 30, up = 3 })
					say(s, "summon")
				end },
				{ 1.35, function(s)
					ring(s.top, 6, 24, 1.6, PINK[1], 0.6)
					Fx.addShake(0.5, s.top)
				end },
				{ 2.92, function(s)
					-- семя уходит под свод
					local a, b = joint(s, "handL"), s.W(0, 26, 6)
					local h, g = Light.line("solid", { bright = 1.6 }), Light.board("glow", { bright = 1.6, z = 1 })
					Light.flare(a, 9, LEAF[1], 0.2)
					Forms.act(0.32, { h, g }, function(_, k)
						local p = a:Lerp(b, k)
						Light.put(h, a:Lerp(b, math.max(0, k - 0.35)), p, 0.05, 0.7, LEAF[2], 0.9, 0)
						Light.show(g, p, 3, LEAF[1], 0.2)
					end)
					Fx.sound("stretch", 1.6)
				end },
				{ 3.24, function(s)
					-- цветок-салют: лепестки света по кругу, потом сыплются настоящие
					local p = s.W(0, 26, 6)
					Light.flare(p, 34, PINK[1], 0.5)
					kit.light(p, PINK[1], 34, 3, 0.8)
					for ring_ = 1, LOW and 1 or 2 do
						local n = ring_ == 1 and 12 or 7
						for i = 1, n do
							local a = i / n * TAU + ring_ * 0.2
							local d = V(cos(a), sin(a), 0)
							local h, c = Light.line("solid", { bright = 1.4 }), ring_ == 1 and PINK[1] or hex("FFE98A")
							local far = ring_ == 1 and 13 or 7
							Forms.act(1.1, { h }, function(_, k)
								local q = 1 - (1 - k) ^ 3
								local e = p + d * far * q - V(0, 5 * k * k, 0)
								Light.put(h, p + d * far * math.max(0, q - 0.45) - V(0, 5 * k * k, 0), e, 0.1, 1.7 * (1 - k), c, 0.5 + 0.5 * k, k * k)
							end)
						end
					end
					kit.puff(p, 70, { color = WHITE, color2 = PINK[1], size = 1, life = 1.3, speed = 34, up = -8 })
					for i = 1, lite(26) do
						local d = rng:NextUnitVector()
						Forms.fling("shard" .. rng:NextInteger(1, 3), p + V(d.X * 9, d.Y * 5 - 6, d.Z * 6), V(d.X * 5, 0, d.Z * 5), V(0.8, 1.3, 0.2), PINK[i % 2 + 1], { g = 9, life = R3(1.8, 2.4), spin = 5, drag = 0.5 })
					end
					Fx.sound("win", 1.2)
				end },
				{ 3.55, function(s)
					land(s.exit, 8, LEAF[1], PINK[1], 0.75)
					-- из трещин лезут ростки
					for i = 1, LOW and 5 or 9 do
						local a = i / (LOW and 5 or 9) * TAU + 0.3
						local h, k = Forms.take("cry1", LEAF[i % 2 == 0 and 3 or 1], SMOOTH, 0), R3(2.4, 4)
						local cf = CF(s.exit + V(cos(a), 0, sin(a)) * R3(6, 8.5)) * ANG(0, -a, 0) * ANG(0, 0, -0.35)
						Forms.act(2.2, { h }, function(t, q)
							Forms.put(h, cf, V(k * 0.7, k * math.max(0.02, over(math.min(1, t / 0.35)) * (1 - ss(0.8, 1, q))), k * 0.7))
						end, i % 3 * 0.05)
					end
				end },
			}
		end)(),
		move = function(s, t)
			local u = s.scale
			local from = s.open0 or s.wide
			local calm = t < 0.9 and 0.06 * sin(t * 13) * ss(0, 0.6, t) or 0
			Acts.Bramble.bloom(s, function(p)
				local k = math.clamp((t - 0.9 - p.late) / 0.6, 0, 1)
				return from + calm + ((p.out and 1.62 or 1.28) - from) * (k > 0 and over(k) or 0) + (t > 1.6 and 0.03 * sin(t * 5 + p.a) or 0)
			end)
			if t < 3.12 then
				return s.face(s.W(0, 0.72 * u, 0))
			end
			return s.face(arc(s.W(0, 0.72 * u, 0), s.exit, 7, (t - 3.12) / 0.43))
		end,
		cam = {
			{ 0, -8, 5, 25, 0, 8, 0, 58 }, { 0.85, -6, 8, 24, 0, 8, 0, 56 }, { 1.45, -3, 10, 22, 0, 8, 0, 54 }, { 1.85, 0, 8, 24, 0, 11, 0, 56 }, { 2.4, 3.5, 6, 23, 0, 9.6, 0, 52 }, { 2.9, 5, 3, 29, 0, 14, 2, 66 }, { 3.24, 6, 2.4, 35, 0, 17.5, 6, 74 }, { 3.5, 6.5, 2.4, 37, 0, 14.5, 11, 72 },
			{ 3.85, 7, 3.4, 39, 0, 8, 16, 60 }, { 4.8, 4, 6.2, 39, 0, 7.2, 17, 53 },
		},
	}

	---------------------------------------------------------------------------
	-- RUKKO: заперт в печи. Выносит раскалённую дверь ногой и огненным колесом скатывается вниз
	local FIRE = { hex("FFC54A"), hex("FF6A1C"), hex("C22A12") }
	-- клуб огня: рыжий снаружи, светлый внутри, с дымом
	local function flame(p, v, size, life)
		Forms.puff(p, v, size, FIRE[2], { life = life, mat = NEON, up = 4, tr = 0.05 })
		Forms.puff(p, v * 0.9, size * 0.6, FIRE[1], { life = life * 0.75, mat = NEON, up = 4 })
		if not LOW and rng:NextNumber() < 0.2 then
			Forms.puff(p, v * 0.8, size * 0.8, hex("6A5A60"), { life = life * 1.6, up = 7, tr = 0.45, wait = life * 0.4 })
		end
	end
	Acts.Rukko = {
		start = 0.15, name = 3.5,
		build = function(s)
			local u = s.scale
			s.oven, s.door = s.prop("oven"), s.prop("door")
			s.stove = s.face(s.W(0, -0.1, -1.0 * u))
			s.oven.put(s.stove)
			s.oven.tint(FIRE[2])
			s.shut = s.stove * CF(0, 3.2 * u, -2.6 * u)
			s.bang, s.bent = 9, 0
			Acts.Rukko.hatch(s)
			s.glow = s.own(Light.board("glow", { bright = 1, z = 0.2 }))
		end,
		hatch = function(s)
			local k = math.exp(-s.bang * 9)
			s.door.put(s.shut * CF(0, 0, -(0.32 * k + 0.05 * s.bent) * s.scale) * ANG(0.05 * s.bent + 0.05 * k * sin(s.bang * 60), 0, 0.03 * s.bent * (1 + k)))
		end,
		hot = function(s, k)
			s.door.tint(FIRE[3]:Lerp(FIRE[1], math.clamp(k, 0, 1)))
		end,
		knock = function(s, k)
			s.bang, s.bent = 0, s.bent + k
			local p = s.shut.Position
			ring(s.top + V(0, 0, 8), 1, 9, 0.9, FIRE[2], 0.4)
			kit.puff(p + V(0, 2, 1.5), lite(26), { color = FIRE[1], color2 = FIRE[3], size = 0.7, life = 0.7, speed = 34, up = -10 })
			Light.flare(p + V(0, 1, 1.5), 9 * k + 5, FIRE[1], 0.22)
			for i = -1, 1, 2 do
				flame(p + V(i * 1.9 * s.scale, R3(-3, 3), 1), V(i * 8, 3, 4), 2.6 * k, 0.4)
			end
			Fx.addShake(0.4 + 0.2 * k, p)
			Fx.sound("heavy", 1.4 - 0.2 * k)
		end,
		idle = function(s, dt)
			s.bang += dt
			Acts.Rukko.hatch(s)
			Acts.Rukko.hot(s, 0.5 + 0.35 * sin(s.t * 3) + 0.15 * sin(s.t * 11))
			Light.show(s.glow, s.shut.Position + V(0, 1.6 * s.scale, 1.2), 9 + 0.7 * sin(s.t * 9), FIRE[2], 0.72, 0, 1.1)
			if s.every("smoke", 0.4, dt) then
				local p = (s.stove * CF(0, 10.9 * s.scale, 0)).Position
				Forms.puff(p, V(R3(-1, 1), 5, R3(-1, 1)), R3(2.4, 4), hex("5A5260"), { life = 2, up = 5, tr = 0.25, drag = 0.6 })
				kit.puff(p, 3, { color = FIRE[1], color2 = FIRE[3], size = 0.4, life = 1.2, speed = 5, up = 8 })
			end
			return s.stove * CF(0, 0.2, 0)
		end,
		crack = function(s)
			Acts.Rukko.knock(s, 0.8)
		end,
		cues = {
			{ 0.45, function(s) Acts.Rukko.knock(s, 1) end },
			{ 0.9, function(s) Acts.Rukko.knock(s, 1.5) end },
			{ 1.35, function(s)
				local u, p = s.scale, s.shut.Position
				s.door.put(s.shut)
				s.toss(s.door, V(13, 15, 40), V(9, 1.5, 1), { floor = s.floor, r = 0.6, life = 4.5, g = 46, thud = function(q)
					ring(q, 1, 8, 1.1, FIRE[2], 0.4)
					rocks(q, 5, 3, STONE, 22)
					Fx.addShake(0.5, q)
					Fx.sound("heavy", 1.3)
				end })
				for i = 1, LOW and 7 or 16 do
					local a = i / (LOW and 7 or 16) * TAU
					flame(p + V(cos(a) * 2.6, sin(a) * 4 + 1, 0.5), V(cos(a) * 13, sin(a) * 10 + 2, R3(14, 30)), R3(2, 3.8), R3(0.4, 0.65))
				end
				Light.flare(p + V(0, 0, 2), 26, FIRE[1], 0.4)
				kit.light(p + V(0, 0, 4), FIRE[2], 34, 3.2, 0.8)
				ring(s.top, 6, 26, 2, FIRE[2], 0.55)
				kit.puff(p + V(0, 0, 2), 60, { color = FIRE[1], color2 = FIRE[3], size = 1, life = 0.9, speed = 50, up = 6 })
				s.free(s.glow)
				Forms.give(s.glow)
				Fx.addShake(1.1, p)
				Fx.Cine.punch(7)
				Fx.sound("heavy", 0.7)
				say(s, "summon")
			end },
			{ 3.0, function(s)
				land(s.exit, 11, FIRE[2], FIRE[1], 1)
				-- кольцо огня вокруг пятки
				for i = 1, LOW and 8 or 14 do
					local a = i / (LOW and 8 or 14) * TAU
					local d = V(cos(a), 0, sin(a))
					-- спереди огонь низкий: лицо видно
					geyser(s.exit + d * 9.5, 3, d.Z > 0.2 and R3(1.6, 2.6) or R3(8, 13), FIRE[1], FIRE[2], FIRE[3], R3(0.55, 0.8), i % 3 * 0.04)
				end
				Light.flare(s.exit + V(0, 2, 0), 22, FIRE[1], 0.35)
				kit.puff(s.exit + V(0, 1, 0), 50, { color = FIRE[1], color2 = FIRE[3], size = 1, life = 0.9, speed = 40, up = 14 })
			end },
		},
		move = function(s, t)
			local u = s.scale
			s.bang += t - (s.last or 0)
			s.last = t
			if t < 1.35 then
				Acts.Rukko.hatch(s)
				Acts.Rukko.hot(s, 0.4 + 0.6 * ss(0.3, 1.2, t))
			end
			-- перед пинком стоит вплотную к двери, потом выходит на порог
			local a = s.stove * CF(0, 0.2, -0.75 * u * ss(0, 0.3, t) - 1.2 * u * ss(1.75, 2.2, t))
			if t < 2.42 then
				return a
			end
			return s.face(arc(a.Position, s.exit, 8, (t - 2.42) / 0.58))
		end,
		tick = function(s, t, dt)
			-- в печи гудит огонь
			if t > 1.35 and s.every("roar", 0.16, dt) then
				geyser(s.stove * (V(R3(-1, 1), 0.1, R3(0.6, 1.4)) * s.scale), R3(2.4, 3.6), R3(5, 9.5), FIRE[1], FIRE[2], FIRE[3], 0.5)
			end
			if t > 2.42 and t < 3 then
				-- огненное колесо: обод вокруг тела и хвост
				if not s.rim then
					s.rim = { s.own(Light.hoop("solid", { bright = 1.4, z = 0.4 }), true), s.own(Light.hoop("glow", { bright = 1.2 }), true), s.own(Light.hoop("solid", { bright = 1, le = 0.2, z = 0.2 }), true) }
				end
				local mid = s.feet.Position + V(0, 2.8 * s.scale, 0)
				local cf = CF(mid) * ANG(0, 0, math.pi / 2) * ANG(0, t * 26, 0)
				Light.putHoop(s.rim[1], cf, 2.9 * s.scale, 0.7, FIRE[1], 0.05, 0.8)
				Light.putHoop(s.rim[2], cf, 2.8 * s.scale, 5.4, FIRE[2], 0.1, 0.95)
				Light.putHoop(s.rim[3], cf * ANG(0, 1.4, 0), 2.45 * s.scale, 1.5, FIRE[2], 0.25, 0.6)
				for _ = 1, LOW and 1 or 2 do
					local a = R3(0, TAU)
					flame(mid + V(R3(-0.6, 0.6), cos(a) * 2.7 * s.scale, sin(a) * 2.7 * s.scale), V(0, 1, -6), R3(1, 2), 0.35)
					kit.puff(mid + V(0, cos(a) * 2.8 * s.scale, sin(a) * 2.8 * s.scale), 5, { color = FIRE[1], color2 = FIRE[3], size = 1.1, life = 0.5, speed = 14, up = 12 })
				end
			elseif s.rim and t >= 3 then
				for _, h in s.rim do
					s.free(h)
					Forms.give(h)
				end
				s.rim = nil
				s.spent = true
			end
		end,
		cam = {
			{ 0, -5, 6, 27, 0, 9, 4, 52 }, { 0.9, -3.5, 6.5, 24, 0, 8.6, 4, 50 }, { 1.33, -3, 6.4, 23, 0, 8.4, 4, 50 },
			{ 1.35, -6, 4.6, 27, 0, 8.6, 2, 62, cut = true }, { 1.9, -7.5, 5, 24, 0, 8, 2, 50 }, { 2.35, -12, 5, 27, 0, 8.4, 5, 54 }, { 2.7, -18, 5.4, 29, 0, 11, 12, 56 }, { 3.05, -14, 4, 35, 0, 6.4, 17, 58 }, { 4.6, -4.5, 6.6, 39, 0, 7.2, 17, 54 },
		},
	}

	---------------------------------------------------------------------------
	-- BRANNOK: стоит по пояс в жерле. Уходит на дно, и вулкан выносит его на столбе магмы
	local LAVA = { hex("FFB24A"), hex("FF5A1C"), hex("9E1E10") }
	local function blobs(p, n, r, power)
		for i = 1, lite(n) do
			local a = R3(0, TAU)
			Forms.fling("cobble" .. rng:NextInteger(1, 3), p + V(cos(a), 0, sin(a)) * R3(0, r), V(cos(a) * R3(5, 16), R3(0.6, 1) * power, sin(a) * R3(5, 16)), R3(0.5, 1.5), i % 3 == 0 and hex("3A2E34") or LAVA[rng:NextInteger(1, 2)], { mat = i % 3 == 0 and SMOOTH or NEON, g = 62, life = R3(1, 1.7), floor = p.Y - 6 })
		end
	end
	Acts.Brannok = {
		start = 1.3, name = 3.95,
		build = function(s)
			local u = s.scale
			s.vent = s.prop("vent")
			s.vent.put(s.face(s.W(0, -0.3, 0)))
			s.vent.tint(LAVA[2])
			s.pool = s.own(T.round(LAVA[2], 0, true))
			s.pool.p.Material = NEON
			s.rim = s.own(T.round(LAVA[3], 0, true))
			s.crust = {}
			for i = 1, LOW and 4 or 7 do
				s.crust[i] = { h = s.own(Forms.take("cobble" .. (i % 3 + 1), hex("4A2A26"), SMOOTH, 0)), a = i * 2.4, r = (0.9 + 0.35 * (i % 4)) * u, k = R3(1.4, 2.6) }
			end
			s.level = 1.95
		end,
		-- магма дышит, корка плавает. y: уровень в росте героя
		boil = function(s, dt)
			local u, t = s.scale, (s.now or 0) + dt
			s.now = t
			local y = (s.level + 0.05 * sin(t * 2.1)) * u
			T.setDisc(s.rim, s.W(0, y - 0.1, 0), 2.62 * u, 0.4)
			T.setDisc(s.pool, s.W(0, y, 0), (2.3 + 0.06 * sin(t * 3)) * u, 0.4)
			s.pool.p.Color = LAVA[2]:Lerp(LAVA[1], 0.16 + 0.12 * sin(t * 1.7))
			for i, c in s.crust do
				local a = c.a + t * 0.12
				Forms.put(c.h, CF(s.W(cos(a) * c.r, y + 0.12, sin(a) * c.r)) * ANG(0.1 * sin(t + i), a, 0), V(c.k, 0.5, c.k * 0.8))
			end
			if s.every("bubble", 0.35, dt) then
				local a, r = R3(0, TAU), R3(1, 2.1) * u
				local p = s.W(cos(a) * r, y, sin(a) * r)
				Forms.puff(p, V(0, 1, 0), R3(1, 1.9), LAVA[1], { life = 0.45, mat = NEON, up = 1 })
				kit.puff(p, 5, { color = LAVA[1], color2 = LAVA[3], size = 0.5, life = 1, speed = 8, up = 10 })
			end
			return y
		end,
		idle = function(s, dt)
			Acts.Brannok.boil(s, dt)
			return s.face(s.W(0, 0.05 * s.scale, 0))
		end,
		crack = function(s)
			local p = s.W(0, 1.9 * s.scale, 0)
			blobs(p, 16, 4, 34)
			ring(s.top, 8, 20, 1.4, LAVA[2], 0.5)
			dust(p, 6, 6, hex("4A4048"), 3)
			Fx.addShake(0.5, p)
			Fx.sound("heavy", 0.8)
		end,
		cues = {
			{ 0.1, function(s)
				Fx.sound("warn", 0.5)
				ring(s.top, 13, 15, 0.8, LAVA[3], 0.7)
			end },
			{ 0.75, function(s)
				Fx.Cine.quake(0.5, 1.5)
				rubble(s, 8, 22)
			end },
			{ 1.3, function(s)
				-- извержение
				local u, p = s.scale, s.W(0, 1.6 * s.scale, 0)
				blobs(p, 34, 4, 62)
				geyser(p, 9, 30, LAVA[1], LAVA[2], LAVA[3], 0.9)
				geyser(p, 13, 15, nil, LAVA[2], hex("3A2024"), 0.8, 0.06)
				Light.flare(p + V(0, 8, 0), 30, LAVA[2], 0.45)
				kit.light(p + V(0, 8, 0), LAVA[2], 34, 3.4, 1)
				ring(s.top, 6, 30, 2.4, LAVA[2], 0.7)
				dust(p + V(0, 3, 0), 12, 12, hex("4A4048"), 5)
				kit.puff(p + V(0, 3, 0), 70, { color = LAVA[1], color2 = LAVA[3], size = 1.1, life = 1.3, speed = 56, up = 12 })
				Fx.addShake(1.2, p)
				Fx.Cine.punch(7)
				Fx.sound("heavy", 0.5)
				say(s, "summon")
				s.pillar = s.own(T.round(LAVA[2], 0, true), true)
				s.pillar.p.Material = NEON
				s.pillar2 = s.own(T.round(LAVA[3], 0.25, true), true)
			end },
			{ 1.75, function(s) geyser(s.feet.Position - V(0, 3, 0), 7, 7, LAVA[1], LAVA[2], LAVA[3], 0.7) end },
			{ 2.95, function(s)
				land(s.exit, 13, LAVA[2], LAVA[1], 1.25)
				blobs(s.exit + V(0, 1, 0), 14, 3, 30)
				Fx.Cine.quake(0.5, 0.6)
			end },
			{ 3.8, function(s)
				-- кулак в пол: из трещин по кругу бьют столбы
				local p = s.exit + V(0, 0, 3)
				Forms.cracks(p, 13, 17, 4, hex("1C1214"), LAVA[2])
				mark("crater2", p, 8, hex("2A1C20"), 4, 0.05)
				T.blast(p, 9, true)
				ring(p, 1, 26, 2.6, LAVA[2], 0.7)
				for i = 1, LOW and 6 or 10 do
					local a = i / (LOW and 6 or 10) * TAU + 0.3
					local q = p + V(cos(a) * 13, 0, sin(a) * 11)
					geyser(q, 4.4, sin(a) > 0.15 and R3(2.5, 4) or R3(13, 20), LAVA[1], LAVA[2], LAVA[3], R3(0.7, 1), 0.08 + 0.05 * (i % 3))
				end
				blobs(p + V(0, 1, 0), 22, 8, 46)
				Fx.addShake(1.2, p)
				Fx.Cine.punch(6)
				Fx.Cine.quake(0.8, 0.9)
				Fx.sound("heavy", 0.6)
			end },
		},
		move = function(s, t)
			local u = s.scale
			local dt = t - (s.last or 0)
			s.last = t
			-- магма проваливается, потом поднимается с ним вместе
			s.level = 1.95 - 0.9 * ss(0.3, 1.1, t) + 1.1 * ss(1.28, 1.45, t) - 0.25 * ss(2.4, 3, t)
			Acts.Brannok.boil(s, dt)
			if t < 1.3 then
				return s.face(s.W(0, (0.05 - 5.2 * ss(0, 0.9, t)) * u, 0))
			end
			local high = 4.7 * u
			if t < 2.45 then
				local y = -5.15 * u + (high + 5.15 * u) * (1 - (1 - math.clamp((t - 1.3) / 0.75, 0, 1)) ^ 2.4) + 0.3 * sin(t * 9)
				return s.face(s.W(0, y, 0))
			end
			return s.face(arc(s.W(0, high, 0), s.exit, 3, ((t - 2.45) / 0.5) ^ 1.25))
		end,
		tick = function(s, t, dt)
			if s.pillar and t < 2.9 then
				-- столб магмы держит его снизу, после прыжка опадает
				local u = s.scale
				local base, top = 1.7 * u, t < 2.45 and s.feet.Position.Y - s.top.Y or 4.7 * u * (1 - ss(2.45, 2.88, t))
				local h = math.max(0.1, top - base)
				local r = (1.45 + 0.12 * sin(t * 23)) * u
				T.setDisc(s.pillar, s.W(0, base + h / 2, 0), r, h)
				T.setDisc(s.pillar2, s.W(0, base + h / 2 - 0.4, 0), r * 1.22, math.max(0.1, h - 0.8))
				if top > base and s.every("wrap", 0.09, dt) then
					geyser(s.W(0, base - 0.6, 0), r * 1.5, h * R3(0.8, 1.15) + 1, LAVA[1], LAVA[2], LAVA[3], 0.32)
				end
				if top > base and s.every("spill", 0.05, dt) then
					local a = R3(0, TAU)
					Forms.puff(s.W(cos(a) * r, base + h * R3(0.3, 1), sin(a) * r), V(cos(a) * 3, -9, sin(a) * 3), R3(1.8, 3.2), LAVA[rng:NextInteger(1, 2)], { life = 0.5, mat = NEON, up = -6 })
				end
			elseif s.pillar then
				for _, h in { s.pillar, s.pillar2 } do
					s.free(h)
					Forms.give(h)
				end
				s.pillar = nil
			end
			if t > 1.3 and s.every("ash", 0.1, dt) then
				kit.puff(s.W(R3(-14, 14), R3(8, 24), R3(-4, 22)), 3, { color = LAVA[1], color2 = LAVA[3], size = 0.4, life = 1.6, speed = 4, up = -5 })
			end
		end,
		cam = {
			{ 0, -9, 11, 24, 0, 8.5, 0, 56 }, { 0.8, -7, 11, 21, 0, 6, 0, 54 }, { 1.25, -6.5, 10, 21, 0, 6, 0, 54 },
			{ 1.3, -4, 4, 33, 0, 11, 0, 68, cut = true }, { 2.1, -4, 5, 32, 0, 15, 0, 55 }, { 2.45, 0, 4.6, 34, 0, 15, 4, 58 }, { 2.7, 5, 3.6, 38, 0, 12, 12, 64 }, { 3.0, 8, 3, 39, 0, 6, 17, 62 }, { 3.75, 7, 4, 38, 0, 8, 17, 56 }, { 4.1, 6.5, 5, 41, 0, 7, 16, 62 }, { 5.2, 4, 6.6, 42, 0, 7.4, 16, 57 },
		},
	}

	---------------------------------------------------------------------------
	-- HODREK: сидит на троне из морской скалы. Встаёт, трон раскалывается за спиной, и кулак разбивает воздух
	local SEA = { hex("6FE6FF"), hex("EFFFFF"), hex("1B4F86") }
	Acts.Hodrek = {
		start = 0.9, name = 4.2,
		build = function(s)
			s.throne = s.face(s.W(0, -0.1, -0.6 * s.scale))
			s.seat, s.backs = s.prop("seat"), { s.prop("backL"), s.prop("backR") }
			for _, h in { s.seat, s.backs[1], s.backs[2] } do
				h.tint(SEA[1])
				h.put(s.throne * CF(h.at))
			end
			s.crackT = 9
		end,
		sit = function(s)
			return s.throne * CF(0, 0.36 * s.scale, -0.25 * s.scale)
		end,
		idle = function(s, dt)
			if s.every("mist", 0.5, dt) then
				Forms.puff(s.W(R3(-10, 10), 0.3, R3(4, 10)), V(R3(-2, 2), 0, 2), R3(2, 3.6), hex("A9C8D8"), { life = 1.9, tr = 0.6, up = 0.3, drag = 1 })
			end
			return Acts.Hodrek.sit(s)
		end,
		crack = function(s, k)
			-- топнул ногой, не вставая
			local p = s.W(0, 0, 6)
			ring(p, 1, 20, 1.8, SEA[1], 0.6)
			Forms.cracks(p, 7, 9, 3, hex("191C28"), SEA[1])
			dust(p, 8, 7, DUST, 2.4)
			rubble(s, 5 + 2 * k, 24)
			Fx.Cine.quake(0.35, 0.8)
			Fx.addShake(0.6, p)
			Fx.sound("heavy", 0.6)
		end,
		stomp = function(s, k)
			local p = V(s.feet.Position.X + (k % 2 == 0 and 1 or -1) * 0.6 * s.scale, s.feet.Position.Y, s.feet.Position.Z)
			ring(p, 1, 13 + 3 * k, 1.8, SEA[1], 0.55)
			mark("crater1", p, 3.2 + 0.5 * k, hex("262A38"), 3.5, 0.05)
			Forms.cracks(p, 6, 7 + k, 3, hex("191C28"))
			rocks(p, 7, 4, STONE, 26)
			dust(p, 8, 6, DUST, 2.4)
			rubble(s, 4, 24)
			Fx.addShake(0.75, p)
			Fx.sound("heavy", 0.75)
		end,
		cues = {
			{ 0.05, function(s)
				Fx.sound("roar", 0.8)
				Fx.Cine.quake(0.25, 1.6)
			end },
			{ 1.15, function(s) eyes(s, SEA[1], 1.6, 0.24, 0.24) end },
			{ 1.75, function(s)
				-- встал: трон не выдержал, трещина снизу доверху
				local u = s.scale
				local a = (s.throne * CF(0.05 * u, 1.9 * u, 1.35 * u)).Position
				for i = 1, 3 do
					bolt(a, (s.throne * CF((i - 2) * 0.4 * u, (6 + i % 2 * 2) * u, 1.3 * u)).Position, { color = SEA[1], w = 1.6, life = 0.4, flick = 1 })
				end
				dust((s.throne * CF(0, 5 * u, 2 * u)).Position, 8, 8, DUST, 3)
				s.split = true
				Fx.addShake(0.6, a)
				Fx.sound("crunch", 0.6)
				say(s, "summon")
			end },
			{ 2.1, function(s)
				local u = s.scale
				for i, h in s.backs do
					local way = i == 1 and -1 or 1
					s.toss(h, V(way * 9, 3, -2), V(-0.15, 0, -way * 0.75), { floor = s.floor, r = 0.7 * u, life = 6, g = 34, mid = V(0, 0.4, 0) * u, thud = function(p)
						ring(p, 1, 14, 1.6, DUST, 0.5)
						dust(p, 10, 9, DUST, 3.4)
						rocks(p, 8, 6, hex("5A5C74"), 30)
						Fx.addShake(0.7, p)
						Fx.sound("heavy", 0.9)
					end })
				end
			end },
			{ 2.35, function(s) Acts.Hodrek.stomp(s, 1) end },
			{ 2.85, function(s) Acts.Hodrek.stomp(s, 2) end },
			{ 3.3, function(s) Acts.Hodrek.stomp(s, 3) end },
			{ 3.91, function(s)
				-- воздух лопнул под кулаком (кулак уже долетел)
				local u = s.scale
				local p = joint(s, "fistL") + V(0.7 * u, 0, 0.3 * u)
				local cam = workspace.CurrentCamera
				local n = cam and (cam.CFrame.Position - p).Unit or V(0, 0, 1)
				-- плоскость трещин смотрит на камеру, но не заваливается
				local cf = CFrame.lookAt(p, p + n) * ANG(-math.pi / 2, 0, 0)
				Fx.Rift.star(cf, 5.8 * u, { life = 1.35, snap = 0.45, panes = 16, push = V(0, 10, 26), floor = s.floor + 0.4 })
				Fx.Rift.star(cf * CF(4.6 * u, 0, -1.6 * u), 3 * u, { life = 1.2, snap = 0.45, wait = 0.07, quick = true })
				Fx.Rift.star(cf * CF(-3.6 * u, 0, 2.6 * u), 2.4 * u, { life = 1.2, snap = 0.45, wait = 0.1, quick = true })
				Light.flare(p, 26, SEA[1], 0.35)
				kit.light(p, SEA[1], 34, 3, 0.7)
				ring(s.exit, 2, 34, 2.8, SEA[1], 0.8)
				ring(s.exit, 2, 46, 1.1, WHITE, 1, 0.08)
				kit.puff(p, 50, { color = WHITE, color2 = SEA[1], size = 0.9, life = 0.9, speed = 60 })
				rubble(s, 26, 34)
				Fx.Cine.crack(0.9, 1.1, 0.68, 0.5)
				Fx.Cine.quake(1.1, 1.5)
				Fx.Cine.punch(9)
				Fx.addShake(1.2, p)
				Fx.sound("heavy", 0.45)
				Fx.sound("dungeon", 0.6)
			end },
		},
		move = function(s, t)
			local u, sit = s.scale, Acts.Hodrek.sit(s)
			if s.split and t < 2.1 then
				-- половины спинки расходятся
				for i, h in s.backs do
					local way = i == 1 and -1 or 1
					h.put(s.throne * CF(h.at) * CF(way * 0.18 * u * ss(1.75, 2.1, t), 0, 0) * ANG(0, 0, -way * 0.07 * ss(1.75, 2.1, t)))
				end
			end
			if t < 1.5 then
				return sit
			end
			local up = s.W(0, 0, 1.6 * u)
			if t < 2.0 then
				return s.face(sit.Position:Lerp(up, ss(1.5, 1.95, t)))
			end
			-- шаги тяжёлые: между касаниями почти стоит
			local k = 0
			for _, q in { { 2.02, 2.35 }, { 2.52, 2.85 }, { 2.98, 3.3 } } do
				k += ss(q[1], q[2], t) / 3
			end
			local p = up:Lerp(s.exit, k)
			return s.face(V(p.X, s.exit.Y + 0.9 * (1 - ss(0.45, 0.9, k)), p.Z))
		end,
		cam = {
			{ 0, -6, 1.6, 25, 0, 13, 0, 64 }, { 1.1, -5, 3, 23, 0, 16, 0, 56 }, { 1.45, -4.6, 4, 22, 0, 16, 0, 54 }, { 1.8, -8, 3, 27, 0, 15, 0, 60 }, { 2.4, -15, 3, 31, 0, 13, 2, 64 }, { 2.95, -13, 2.6, 40, 0, 12, 12, 64 }, { 3.6, -10, 4, 43, 1, 12, 16, 62 },
			{ 3.95, -9, 5, 46, 0, 12, 17, 68 }, { 5.6, -6, 8.5, 49, 0, 11, 17, 60 },
		},
	}

	---------------------------------------------------------------------------
	-- TOLM: на колене посреди круга воткнутых клинков, под ним тлеет трещина. Клинки гаснут по одному, он вырывает меч, рушится перед игроком и рубит вокруг себя
	local DUSK = { hex("FF2032"), hex("FFD3D0"), hex("5C0612") }
	Acts.Tolm = {
		start = 1.7, name = 3.2,
		build = function(s)
			local u = s.scale
			s.swords = {}
			local n = LOW and 6 or 9
			for i = 1, n do
				local a = i / n * TAU + 0.35
				local low = sin(a) > 0.5 and 0.55 or 1 -- спереди короткие: его видно
				local l = (3.6 + (i * 37 % 5) * 0.35) * u * low
				local h = s.own(Forms.take("duskblade1", Forms.solid("duskblade1") and WHITE or DUSK[1], NEON, 0.12))
				local p = s.W(cos(a) * 5.4 * u, l * 0.72, sin(a) * 4 * u)
				Forms.put(h, CF(p) * ANG(0, -a, 0) * ANG(0, 0, R3(-0.16, 0.16)) * ANG(-math.pi / 2, 0, 0), V(l * 0.8, l * 0.5, l))
				s.swords[i] = { h = h, p = p }
			end
			s.crackle = {}
			for i = 1, LOW and 5 or 9 do -- тлеющие трещины от него к краям
				local a = i / (LOW and 5 or 9) * TAU
				local q = s.own(Light.line("solid", { bright = 1.5 }))
				s.crackle[i] = { h = q, a = s.W(cos(a) * 1.2, 0.12, sin(a) * 1.2), b = s.W(cos(a + 0.2) * R3(6, 9), 0.12, sin(a + 0.2) * R3(5, 8)) }
			end
		end,
		glow = function(s, k)
			for i, c in s.crackle do
				Light.put(c.h, c.a, c.b, 0.34 * k, 0.05, DUSK[1], 0.15 + 0.2 * sin(s.t * 3 + i), 0.9)
			end
		end,
		idle = function(s, dt)
			Acts.Tolm.glow(s, 1)
			if s.every("ash", 0.35, dt) then
				kit.puff(s.W(R3(-6, 6), 0.4, R3(-4, 7)), 2, { color = DUSK[2], color2 = DUSK[1], size = 0.4, life = 1.6, speed = 1.5, up = 7 })
			end
			return s.face(s.top)
		end,
		crack = function(s)
			for _ = 1, 2 do
				local e = table.remove(s.swords)
				if e then
					s.free(e.h)
					Forms.give(e.h)
					Light.flare(e.p, 6, DUSK[1], 0.3)
					kit.puff(e.p, 14, { color = DUSK[2], color2 = DUSK[1], size = 0.7, life = 0.7, speed = 16 })
				end
			end
			ring(s.top, 1, 13, 1.3, DUSK[1], 0.5)
			Fx.addShake(0.4, s.top)
			Fx.sound("crunch", 0.7)
		end,
		cues = {
			{ 0.4, function(s)
				ring(s.top, 15, 2, 1.4, DUSK[1], 0.6)
				Fx.sound("warn", 0.5)
			end },
			{ 0.9, function(s)
				eyes(s, DUSK[1], 2.2)
				ring(s.top, 17, 2, 1.8, DUSK[1], 0.6)
				Fx.addShake(0.4, s.top)
			end },
			{ 1.7, function(s) -- все клинки лопнули разом, он уже в воздухе
				for _, e in s.swords do
					s.free(e.h)
					Forms.give(e.h)
					for _ = 1, lite(4) do
						Forms.fling("needle", e.p, V(R3(-20, 20), R3(6, 30), R3(-4, 24)), V(0.3, 0.3, 2.2), rng:NextNumber() < 0.3 and WHITE or DUSK[1], { mat = NEON, g = 40, life = 0.7 })
					end
				end
				table.clear(s.swords)
				Light.flare(s.W(0, 4, 1), 22, DUSK[1], 0.4)
				geyser(s.top, 6, 15, WHITE, DUSK[1], DUSK[3], 0.8)
				rocks(s.top, 10, 5, STONE, 34)
				Fx.addShake(0.8, s.top)
				say(s, "s4")
			end },
			{ 2.65, function(s)
				land(s.exit, 11, DUSK[1], DUSK[2], 1.1)
				for i = 1, LOW and 5 or 9 do -- земля лопнула лучами
					local a = i / (LOW and 5 or 9) * TAU
					slash(s.exit + V(cos(a) * 2, 0.4, sin(a) * 2), s.exit + V(cos(a) * 13, 0.4, sin(a) * 13), 0.5, DUSK[1], 0.6, 0.02 * i)
				end
				geyser(s.exit, 5, 11, WHITE, DUSK[1], DUSK[3], 0.7)
				rubble(s, 8, 24)
				say(s, "h1")
			end },
			{ 3.4, function(s) -- взмах вокруг себя
				local p = s.exit + V(0, 3 * s.scale, 0)
				for i = 0, 2 do
					Light.ripple(CF(p) * ANG(0.1 * i, 0, 0.08), 3, 15 + 4 * i, 1.6 - 0.4 * i, i == 1 and WHITE or DUSK[1], 0.45, { wait = 0.05 * i })
				end
				dust(s.exit, 12, 9, DUST, 3)
				Fx.addShake(0.7, p)
				Fx.Cine.punch(5)
				say(s, "s3")
			end },
		},
		tick = function(s, t)
			Acts.Tolm.glow(s, 1 - ss(1.7, 2.1, t) + 1.5 * ss(0.9, 1.7, t) * (1 - ss(1.7, 2.1, t)))
		end,
		move = function(s, t)
			return s.face(arc(s.top, s.exit, 13, (t - 2.05) / 0.6))
		end,
		cam = {
			{ 0, -7, 4, 25, 0, 6, 0, 52 }, { 1.0, -4, 5, 20, 0, 6, 0, 44 }, { 1.65, -2.4, 5.4, 17, 0, 6.4, 0, 40 },
			{ 1.7, 3, 4, 31, 0, 9, 0, 62, cut = true }, { 2.35, 0, 3.6, 38, 0, 15, 9, 66 }, { 2.65, -7, 3, 39, 0, 5.5, 17, 64 }, { 3.4, -8, 4, 38, 0, 6, 17, 58 }, { 4.8, -4.5, 6.4, 37, 0, 6.2, 17, 52 },
		},
	}

	---------------------------------------------------------------------------
	-- NEVA: спит в бутоне из ледяных кристаллов, вокруг тихо идёт снег. Лепестки раскрываются, она сходит кружась, касается мечом пола, и вокруг расцветает лёд
	local FROST = { hex("8FE4FF"), hex("F4FBFF"), hex("2F78C8") }
	Acts.Neva = {
		start = 1.9, name = 3.6, still = true,
		build = function(s)
			local u = s.scale
			s.petals, s.wide = {}, 0
			local n = LOW and 7 or 12
			for i = 1, n do
				local h = s.own(Forms.take("rimegem" .. i % 3 + 1, Forms.solid("rimegem1") and WHITE or FROST[1], NEON, 0.12))
				s.petals[i] = { h = h, a = i / n * TAU + 0.2, l = (i % 2 == 0 and 6.6 or 4.6) * u, spin = R3(0, TAU) }
			end
			s.floorIce = s.own(Forms.take("rimefloor1", Forms.solid("rimefloor1") and WHITE or FROST[1], NEON, 0.25))
			Forms.put(s.floorIce, CF(s.W(0, 0.1, 0)), V(10, 6, 10))
			Acts.Neva.bud(s, 0)
		end,
		-- wide 0: бутон закрыт (спереди щель, лицо видно), 1: раскрылся цветком
		bud = function(s, wide)
			for _, e in s.petals do
				local front = ss(0.35, 0.95, sin(e.a))
				local tilt = -0.32 + 1.25 * wide + 0.45 * front
				local d = V(cos(e.a), 0, sin(e.a))
				local r = (2.7 + 1.1 * wide) * s.scale
				local l = e.l * (1 - 0.55 * front)
				local foot = s.W(d.X * r, -0.2, d.Z * r)
				local flat = s.W(d.X, 0, d.Z) - s.W(0, 0, 0)
				local y = (V(0, 1, 0) * cos(tilt) + flat.Unit * sin(tilt)).Unit
				local x = y:Cross(V(-flat.Z, 0.01, flat.X)).Unit
				Forms.put(e.h, CFrame.fromMatrix(foot, x, y, x:Cross(y)) * ANG(0, e.spin, 0), V(l * 0.95, l, l * 0.95))
			end
		end,
		flakes = function(s, dt, n)
			if s.every("snow", LOW and 0.24 or 0.12, dt) then
				for _ = 1, n or 1 do
					Forms.fling("rimeflake2", s.W(R3(-12, 12), R3(9, 15), R3(-5, 14)), V(R3(-1.5, 1.5), -3, R3(-1.5, 1.5)), R3(0.25, 0.55), WHITE, { mat = NEON, g = 1.2, life = 2.4, spin = 2, drag = 0.2 })
				end
			end
		end,
		idle = function(s, dt)
			s.wide += (0.08 * (s.waves or 1) - s.wide) * math.min(1, dt * 3)
			Acts.Neva.bud(s, s.wide + 0.012 * sin(s.t * 1.1))
			Acts.Neva.flakes(s, dt)
			return s.face(s.top)
		end,
		crack = function(s)
			ring(s.top, 1, 13, 1.2, FROST[1], 0.5)
			for _ = 1, lite(9) do
				Forms.fling("rimeshard" .. rng:NextInteger(1, 3), s.W(R3(-4, 4), R3(2, 7), 3), V(R3(-14, 14), R3(4, 18), R3(4, 18)), R3(0.4, 1.1), Forms.solid("rimegem1") and WHITE or FROST[1], { mat = NEON, floor = s.top.Y + 0.2, life = 1.1 })
			end
			Fx.addShake(0.35, s.top)
			Fx.sound("crunch", 1.4)
		end,
		cues = {
			{ 0.5, function(s)
				ring(s.top, 13, 2, 1, FROST[1], 0.6)
				Fx.sound("warn", 1.2)
			end },
			{ 1.2, function(s)
				eyes(s, FROST[1], 2.2, 0.27, -0.16)
				Light.flare(s.W(0, 5, 2), 8, FROST[1], 0.35)
			end },
			{ 1.9, function(s) -- раскрылся
				Light.flare(s.W(0, 5, 1), 24, FROST[1], 0.4)
				ring(s.top, 2, 22, 2, FROST[1], 0.6)
				ring(s.top, 2, 30, 0.8, WHITE, 0.8, 0.07)
				kit.puff(s.W(0, 4, 1), 50, { color = WHITE, color2 = FROST[1], size = 1, life = 1.2, speed = 30 })
				kit.light(s.W(0, 6, 2), FROST[1], 34, 2.6, 0.7)
				Fx.addShake(0.6, s.top)
				say(s, "summon")
			end },
			{ 3.8, function(s) -- точка мечом: вокруг расцвёл лёд
				land(s.exit, 9, FROST[1], WHITE, 0.7)
				local n = LOW and 7 or 14
				for i = 1, n do
					local a = math.pi + (i - 0.5) / n * math.pi -- веером за спиной
					local d = V(cos(a), 0, sin(a))
					local h, k, turn = Forms.take("rimegem" .. i % 3 + 1, Forms.solid("rimegem1") and WHITE or FROST[1], NEON, 0.06), R3(5, 9), R3(0, TAU)
					local y = (V(0, 1, 0) * 0.72 + d * 0.7).Unit
					local x = y:Cross(V(-d.Z, 0.01, d.X)).Unit
					local cf = CFrame.fromMatrix(s.exit + d * R3(6.5, 8.5), x, y, x:Cross(y)) * ANG(0, turn, 0)
					Forms.act(1.4 + 0.3, { h }, function(t, q)
						local g = over(math.min(1, t / 0.22)) * (1 - ss(0.85, 1, q))
						Forms.put(h, cf, V(k * 0.9, k * math.max(0.02, g), k * 0.9))
					end, i % 5 * 0.03)
				end
				Light.flare(s.exit + V(0, 3, 0), 18, FROST[1], 0.35)
				say(s, "h3")
			end },
		},
		tick = function(s, t, dt)
			Acts.Neva.flakes(s, dt, 2)
			if t < 3.6 then
				Acts.Neva.bud(s, s.wide + (1 - s.wide) * over(ss(1.88, 2.35, t)))
			end
		end,
		move = function(s, t)
			-- плывёт по воздуху: долго и мягко
			local k = ss(2.55, 3.78, t)
			return s.face(arc(s.top, s.exit, 4.5, k))
		end,
		cam = {
			{ 0, 7, 6, 26, 0, 6.5, 0, 50 }, { 1.1, 4, 6, 21, 0, 6.8, 0, 44 }, { 1.85, 2, 6.4, 18, 0, 7, 0, 40 },
			{ 1.9, -2, 5, 32, 0, 7.5, 0, 62, cut = true }, { 2.6, 5, 4.6, 36, 0, 8, 3, 62 }, { 3.4, 9, 4, 39, 0, 7.5, 12, 62 }, { 3.8, 8, 3.4, 38, 0, 5.6, 17, 58 }, { 5.2, 4.5, 6, 37, 0, 6, 17, 52 },
		},
	}

	---------------------------------------------------------------------------
	-- KORRAG: завален глыбами, из щелей тлеет янтарь. Глыбы отваливаются с каждой волной. Завал взрывается, он прыгает и раскалывает пол мечом, из трещины веером лезут каменные зубы
	local AMBER = { hex("FFB627"), hex("FFF0C4"), hex("6A4706") }
	local ROCK = hex("6B645C")
	local function tooth(s, i, p, rot, k, color)
		local h = s.own(Forms.take("ruintooth" .. i, color or ROCK:Lerp(BLACK, R3(0, 0.25)), SMOOTH))
		local lit = s.own(Forms.take("ruincrack" .. i, AMBER[1], NEON))
		local cf = CF(p) * rot
		Forms.put(h, cf, k)
		Forms.put(lit, cf, k)
		-- чтобы глыбу можно было бросить (s.toss), как куски декораций
		h.cf, h.put = cf, function(to)
			h.cf = to
			Forms.put(h, to, k)
		end
		return { h = h, lit = lit, cf = cf, k = k }
	end
	Acts.Korrag = {
		start = 1.75, name = 3.75,
		build = function(s)
			local u = s.scale
			s.rocks = {}
			-- глыбы сходятся над ним, как сжатые пальцы. Спереди низкие: лицо видно
			for i, q in { { 0.5, 3.1, 2.1 }, { 1.45, 3.5, 1.7 }, { 2.6, 3.1, 2.3 }, { 3.35, 2.9, 5.6 }, { 4.2, 2.7, 6.9 }, { 5.1, 2.7, 6.4 }, { 6.0, 3.0, 5.2 } } do
				local a, r, k = q[1], q[2] * u, q[3] * u
				s.rocks[i] = tooth(s, i % 3 + 1, s.W(cos(a) * r * 1.15, -0.4, sin(a) * r), ANG(0, -a - math.pi / 2, 0) * ANG(k > 3 * u and 0.36 or 0.5, 0, 0), V(k * 0.62, k, k * 0.62))
			end
			-- щебень вокруг
			for i = 1, lite(10) do
				local a = i / lite(10) * TAU
				local h = s.own(Forms.take("cobble" .. (i % 3 + 1), ROCK:Lerp(BLACK, R3(0, 0.3)), SMOOTH))
				Forms.put(h, CF(s.W(cos(a) * R3(4.6, 6.4), 0.2, sin(a) * R3(3.6, 5.4))) * ANG(R3(0, 6), R3(0, 6), 0), V(1, 1, 1) * R3(0.7, 1.7))
			end
			s.glowLamp = part(V(0.2, 0.2, 0.2), CF(s.W(0, 2.4, 1.5)), AMBER[1], 1)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = AMBER[1], 20, 1, s.glowLamp
			s.own({ give = function()
				s.glowLamp:Destroy()
			end })
		end,
		-- янтарь в щелях: k сила
		ember = function(s, k)
			for i, r in s.rocks do
				Forms.fade(r.lit, math.clamp(0.75 - 0.7 * k + 0.2 * sin(s.t * 2.2 + i), 0, 1))
			end
		end,
		idle = function(s, dt)
			Acts.Korrag.ember(s, 0.35)
			if s.every("grit", 0.45, dt) then
				-- он дышит, с плеч сыплется крошка
				Forms.fling("cobble" .. rng:NextInteger(1, 3), s.W(R3(-3, 3), 5 * s.scale, R3(-1, 2)), V(R3(-1, 1), 0, R3(0, 2)), R3(0.25, 0.6), ROCK, { g = 50, life = 1.2, floor = s.top.Y + 0.2 })
				kit.puff(s.W(R3(-4, 4), 0.5, R3(-1, 4)), 2, { color = AMBER[2], color2 = AMBER[1], size = 0.35, life = 1.5, speed = 1.5, up = 6 })
			end
			return s.face(s.top)
		end,
		crack = function(s)
			for _ = 1, 2 do
				local i = s.rocks[4] and #s.rocks > 4 and 4 or #s.rocks
				local r = table.remove(s.rocks, i)
				if r then
					for _, h in { r.h, r.lit } do
						s.free(h)
						Forms.give(h)
					end
					for _ = 1, lite(8) do
						Forms.fling("cobble" .. rng:NextInteger(1, 3), r.cf.Position + V(0, r.k.Y * 0.5, 0), V(R3(-16, 16), R3(6, 24), R3(0, 20)), R3(0.7, 2), ROCK:Lerp(BLACK, R3(0, 0.3)), { g = 65, life = 1.3, floor = s.top.Y + 0.3 })
					end
				end
			end
			ring(s.top, 1, 13, 1.3, AMBER[1], 0.5)
			dust(s.top, 8, 6, DUST, 2)
			Fx.addShake(0.5, s.top)
			Fx.sound("crunch", 0.6)
		end,
		cues = {
			{ 0.35, function(s) -- глухой удар сердца: завал вздрогнул
				ring(s.top, 2, 11, 1, AMBER[1], 0.5)
				Fx.addShake(0.35, s.top)
				Fx.sound("warn", 0.45)
				say(s, "w1")
			end },
			{ 0.95, function(s)
				eyes(s, AMBER[1], 1.6)
				ring(s.top, 2, 15, 1.5, AMBER[1], 0.5)
				rubble(s, 6, 16)
				Fx.addShake(0.6, s.top)
				Fx.sound("warn", 0.55)
				say(s, "eye5")
			end },
			{ 2.02, function(s) -- расправил плечи: глыбы разлетаются
				for _, r in s.rocks do
					local out = r.cf.Position - s.top
					out = V(out.X, 0, out.Z + 1.5).Unit
					s.toss(r.h, out * R3(20, 34) + V(0, R3(18, 30), 0), V(R3(-5, 5), R3(-3, 3), R3(-5, 5)), { r = 1, life = 2.6, mid = V(0, r.k.Y * 0.45, 0) })
					s.free(r.lit)
					Forms.give(r.lit)
				end
				table.clear(s.rocks)
				for _ = 1, lite(16) do
					Forms.fling("cobble" .. rng:NextInteger(1, 3), s.W(R3(-3, 3), R3(1, 6), R3(-1, 2)), V(R3(-34, 34), R3(8, 38), R3(-6, 34)), R3(0.8, 2.6), ROCK:Lerp(BLACK, R3(0, 0.35)), { g = 70, life = 1.6, floor = s.floor + 0.4 })
				end
				geyser(s.top, 6.5, 17, AMBER[2], AMBER[1], AMBER[3], 0.75)
				Light.flare(s.W(0, 5, 1), 24, AMBER[1], 0.4)
				for i = 0, 2 do
					Light.ripple(CF(s.W(0, 1 + i * 2.2, 0)), 3, 20 + 5 * i, 2 - 0.5 * i, i == 1 and WHITE or AMBER[1], 0.5, { wait = 0.06 * i })
				end
				Fx.Dust.ring(s.W(0, 0.3, -4), 9, 0.5)
				s.glowLamp:Destroy()
				Fx.addShake(1, s.top)
				Fx.Cine.punch(7)
				say(s, "roar5")
				say(s, "burst5")
			end },
			{ 3.3, function(s) -- клинок вошёл в пол
				land(s.exit, 12, AMBER[1], AMBER[2], 1.25)
				Fx.Dust.ring(s.exit - V(0, 0, 9), 8, 0.45) -- позади него
				geyser(s.exit + V(0, 0, 3.5), 4, 13, AMBER[2], AMBER[1], AMBER[3], 0.6)
				-- каменные зубы веером позади него: его самого видно
				local n = LOW and 5 or 9
				for i = 1, n do
					local a = math.pi + (i - 0.5) / n * math.pi
					local d, far = V(cos(a), 0, sin(a)), R3(7.5, 10)
					local high, turn, name = R3(5, 9.5), R3(-0.3, 0.3), i % 3 + 1
					local h, lit = Forms.take("ruintooth" .. name, ROCK:Lerp(BLACK, R3(0, 0.3)), SMOOTH), Forms.take("ruincrack" .. name, AMBER[1], NEON)
					local cf = CF(s.exit + d * far) * ANG(0, -a - math.pi / 2 + turn, 0) * ANG(-0.42, 0, 0)
					s.own(h, true)
					s.own(lit, true)
					Forms.put(h, CF(0, 1e4, 0), V(1, 1, 1))
					Forms.put(lit, CF(0, 1e4, 0), V(1, 1, 1))
					Forms.act(0.4, {}, function(_, k)
						if h.gone then
							return true
						end
						local up = over(k)
						local size = V(high * 0.6, high, high * 0.6)
						for _, q in { h, lit } do
							Forms.put(q, cf * CF(0, -high * (1 - up) - 0.4, 0), size)
						end
					end, 0.03 * math.abs(i - (n + 1) / 2))
				end
				for i = 1, LOW and 4 or 8 do
					local a = i / (LOW and 4 or 8) * TAU
					slash(s.exit + V(cos(a) * 2, 0.4, sin(a) * 2), s.exit + V(cos(a) * 15, 0.4, sin(a) * 15), 0.6, AMBER[1], 0.7, 0.02 * i)
				end
				rubble(s, 12, 26)
				say(s, "h4")
			end },
			{ 4.5, function(s) -- клинок лёг на плечо
				dust(s.exit, 6, 6, DUST, 2)
				Light.flare(s.exit + V(-2, 6 * s.scale, 1), 7, AMBER[2], 0.35)
				Fx.addShake(0.35, s.exit)
				say(s, "armor5")
			end },
		},
		tick = function(s, t)
			Acts.Korrag.ember(s, 0.35 + 0.65 * ss(0.3, 1.6, t))
		end,
		move = function(s, t)
			return s.face(arc(s.top, s.exit, 12, (t - 2.72) / 0.56))
		end,
		cam = {
			{ 0, -8, 3.4, 25, 0, 5.4, 0, 54 }, { 0.95, -5, 4, 20, 0, 5, 0, 46 }, { 1.95, -2.5, 4.4, 16.5, 0, 5.2, 0, 41 },
			{ 2.0, 5, 3.4, 30, 0, 8, 0, 64, cut = true }, { 2.7, 3, 3, 35, 0, 11, 3, 66 }, { 3.15, -5, 2.6, 41, 0, 11, 13, 66 }, { 3.35, -7, 3, 40, 0, 6, 17, 64 }, { 4.2, -6.5, 4.6, 38, 0, 6.4, 17, 58 }, { 5.4, -4, 6.6, 37, 0, 6.8, 17, 52 },
		},
	}

	---------------------------------------------------------------------------
	-- ИМЯ ВЛЕТЕЛО: общий финал у всех. За спиной вспыхивает свет и линии скорости, вокруг вверх закручиваются ленты, по полу бежит волна пыли. Самого героя ничего не закрывает
	function Acts.finale(s)
		local c1, c2, u = s.colors[1], s.colors[2], s.scale
		local foot = s.feet.Position
		local cam = workspace.CurrentCamera
		local glow, lines = Light.board("glow", { bright = 1.1, z = -4 }), Light.board("hit", { bright = 1.2, z = -4 })
		Forms.act(1.1, { glow, lines }, function(t, k)
			local chest = s.feet.Position + V(0, 3.6 * u, 0)
			local back = chest + (chest - cam.CFrame.Position).Unit * 7
			local a = ss(0, 0.08, t) * (1 - ss(0.35, 1, k))
			Light.show(glow, back, 30 * u * (0.7 + 0.3 * k), c1, 1 - 0.75 * a)
			Light.show(lines, back, 40 * u * (0.55 + 0.6 * over(math.min(1, k * 2))), c2:Lerp(WHITE, 0.4), 1 - 0.85 * a * a)
		end)
		-- ленты света вокруг него, снизу вверх
		for i = 1, LOW and 2 or 4 do
			local segs, list = LOW and 6 or 10, {}
			for q = 1, segs do
				list[q], list[q + segs] = Light.line("solid", { bright = 1.5, z = 0.2 }), Light.line("glow", { bright = 1.2 })
			end
			local a0, color = i / (LOW and 2 or 4) * TAU, i % 2 == 0 and c2 or c1
			Forms.act(1, list, function(_, k)
				local head = 1 - (1 - k) ^ 2
				local function at(x)
					local a, r = a0 + x * 4.6, (4.4 - 1.2 * x) * u
					return foot + V(cos(a) * r, 0.3 + x * 8 * u, sin(a) * r)
				end
				for q = 1, segs do
					local core, soft = list[q], list[q + segs]
					local x0, x1 = head - (q - 1) / segs * 0.45, head - q / segs * 0.45
					if x1 <= 0 then
						Light.off(core)
						Light.off(soft)
					else
						local w, p0, p1, tr = u * (1 - q / (segs + 1)) * (1 - k * k), at(x0), at(x1), 0.1 + 0.9 * k ^ 3
						Light.put(core, p0, p1, 0.14 * w, 0.12 * w, color:Lerp(WHITE, 0.5), tr, tr)
						Light.put(soft, p0, p1, 0.9 * w, 0.8 * w, color, tr, tr)
					end
				end
			end, 0.04 * i)
		end
		ring(foot, 2, 17, 1.3, c1, 0.6)
		ring(foot, 2, 24, 0.5, c2, 0.8, 0.08)
		dust(foot, LOW and 3 or 6, 11 * u, DUST, 1.5) -- низко по полу: героя пыль не прячет
		kit.puff(foot + V(0, 1, 0), 26, { color = WHITE, color2 = c1, size = 0.5, life = 1.3, speed = 13, up = 9 })
		kit.light(foot + V(0, 5 * u, 3), c1, 34, 4, 0.7)
	end

	---------------------------------------------------------------------------
	-- герой без своей сцены: свет в круге и короткий выход
	Acts.Any = {
		start = 0.2, name = 0.35,
		build = function() end,
		idle = function(s)
			return s.face(s.top)
		end,
		crack = function(s)
			ring(s.top, 1, 12, 1.2, s.colors[1], 0.5)
		end,
		cues = { { 0.55, function(s) land(s.exit, 9, s.colors[1], s.colors[2], 0.9); say(s, "summon") end } },
		move = function(s, t)
			return s.face(arc(s.top, s.exit, 7, (t - 0.1) / 0.45))
		end,
		cam = { { 0, -6, 5, 32, 0, 8, 2, 60 }, { 0.6, -7, 4, 37, 0, 6, 17, 60 }, { 1.2, -5, 6, 38, 0, 6.8, 17, 54 } },
	}
end
