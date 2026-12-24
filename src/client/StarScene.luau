-- РЕЖИССЁР НОВОЙ КАТСЦЕНЫ SELKA (черновик 2026-12-24): всё ОДНИМ КАДРОМ, без склеек, 9.5 секунды.
-- Владелец: «SELKA одним кадром». Ход: взмах по небу, тишина, щелчок ножен крупно, камера отъезжает за спину, небо расходится рваной щелью в космос,
-- из неё по одной прямой летит планета. Герой отворачивается от неё и идёт на камеру. Темнота, белый кадр, два кадра тушью, взрыв у него за спиной.
-- Враг стоит под планетой, его сносит. Потом лицо, корка планеты лопается, и герой стоит на фоне белого ядра, вокруг висят плиты земли.
-- Времена в SkillShapes (S.Star), поза starfall в Crew. Урон в мире идёт по старым временам Moonfall: сцена на него не влияет.
-- Правила: планета только разгоняется и встаёт намертво, хвост строго назад по пути, без волны по земле.
return function(Fx, part, FLOOR)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Lighting = game:GetService("Lighting")
	local S, Rig = require(Shared.SkillShapes), require(Shared.Rig)
	local T = S.Star
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local NEON, SLATE, SMOOTH = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.SmoothPlastic
	local BLOCK, WEDGE = Enum.PartType.Block, Enum.PartType.Wedge
	local PI, TAU = math.pi, math.pi * 2
	local HIDE = CF(0, 1e4, 0)
	local LOW = Fx.kit.QUALITY < 1
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local rng = Random.new(17)
	local Sprites -- картинки дыма: Fx.Drop к этой минуте ещё нет, поэтому берём при первом показе
	local function many(n)
		return LOW and math.ceil(n * 0.4) or n
	end
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	local function out3(k)
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end

	local D = { dark = "0B0716", ink = "1B0738", sub = "E0C2FF", line = "A24BFF", title = { "FFFFFF", "E0C2FF", "8A2BF0" }, FLASH = 0, dance = "starfall" }
	local HERO = "Selka"
	local R = 56 -- планета
	local HIT = FLOOR + V(24, 37, -124) -- где встаёт её середина
	local PIT = V(HIT.X, FLOOR.Y, HIT.Z)
	local GAP = FLOOR + V(34, 318, -640) -- середина щели в небе
	local GATE = GAP + V(math.cos(0.36), math.sin(0.36), 0) * 335 -- отсюда вылетает планета: справа сверху, чтобы хвост был виден сбоку
	local WAY = (HIT - GATE).Unit
	local NEAR = 136 -- от камеры до места удара
	local FOE = FLOOR + V(13.5, 0, -50)

	function D.length()
		return T.pre + T.len
	end
	function D.titleAt()
		return 99, 99
	end
	local CUT = -0.5 -- взмах
	local INK0, INK1, INK2 = T.hit + 0.034, T.hit + 0.084, T.hit + 0.134 -- белый кадр, тушь, тушь наоборот
	-- внутри сцены время считаем от лица героя: взмах идёт раньше, от -T.pre до нуля
	function D.white(t)
		t -= T.pre
		if t < T.hit then
			return 0
		elseif t < INK0 then
			return 1
		elseif t < INK2 then
			return 0
		end
		return 0.3 * math.exp(-16 * (t - INK2))
	end

	---------------------------------------------------------------------------
	-- ДЕКОРАЦИИ: строятся один раз
	local world, walls, slab, glowFloor = {}, {}, nil, nil
	local RING, WIDE = FLOOR + V(4, 0, -22), 56 -- расколотая земля: середина и радиус
	local rift = { slices = {}, stars = {} }
	local LONG, SLICES, HALF = 1700, LOW and 16 or 30, 156
	local AX = V(math.cos(0.36), math.sin(0.36), 0) -- вдоль щели
	local AY = V(-math.sin(0.36), math.cos(0.36), 0) -- поперёк
	local function edge(i, side)
		-- рваный край: крупный зубец и мелкий, верх и низ разные
		local q = i * 1.7 + (side > 0 and 0 or 40)
		return side * HALF * (0.8 + 0.3 * math.noise(q * 0.31, side * 3.1, 0.5) * 2 + 0.24 * ((i * 0.618 + (side > 0 and 0 or 0.37)) % 1 - 0.5) * 2)
	end

	function D.build(stage)
		local function put(size, cf, color, mat, shape, keep)
			local p = part(size, cf, typeof(color) == "Color3" and color or hex(color), 0, shape or BLOCK, mat or SLATE)
			p.CanQuery, p.CastShadow = false, false
			p.Parent = stage
			if not keep then
				table.insert(world, { p = p, color = p.Color, mat = p.Material })
			end
			return p
		end
		slab = put(V(1900, 4, 1900), CF(FLOOR - V(0, 2, 0)), "4A4356", SLATE)
		slab.CanQuery = true
		-- круг расколотой земли вокруг героя: светлое дно и плиты поверх. Плиты живут в n.slates, дно растёт от ног героя
		glowFloor = put(V(0.2, 1, 1), HIDE, "8A46FF", NEON, Enum.PartType.Cylinder, true)
		-- плоские треснувшие плиты
		for i = 1, many(60) do
			local a, d = i * 2.4, 5 + 100 * math.sqrt(i / many(60))
			local w = rng:NextNumber(6, 15)
			if (V(math.cos(a) * d, 0, math.sin(a) * d - 30) - (RING - FLOOR)).Magnitude < WIDE + 6 then
				continue
			end
			put(V(w, 0.5, w * rng:NextNumber(0.5, 0.9)), CF(FLOOR + V(math.cos(a) * d, rng:NextNumber(-0.14, 0), math.sin(a) * d - 30)) * ANG(rng:NextNumber(-0.03, 0.03), a, rng:NextNumber(-0.03, 0.03)), i % 2 == 0 and "565064" or "3E384B")
		end
		-- базальтовые столбы с двух сторон, в середине открытая долина. Группами, внахлёст
		for i = 1, many(17) do
			local side = i % 2 == 0 and 1 or -1
			local z = 20 - 330 * (i / many(17))
			local x = side * (58 + 0.24 * -z + rng:NextNumber(0, 30))
			for k = 1, LOW and 2 or 4 do
				local h, w = rng:NextNumber(14, 34) * (1 + i * 0.03), rng:NextNumber(9, 15)
				put(V(w, h, w), CF(FLOOR + V(x + side * (k - 1) * 9 + rng:NextNumber(-3, 3), h / 2 - 2, z + rng:NextNumber(-13, 13))) * ANG(rng:NextNumber(-0.05, 0.05), rng:NextNumber(0, 1.5), rng:NextNumber(-0.07, 0.07)), k % 2 == 0 and "2E293A" or "3A3447")
			end
		end
		-- небо: тёмная коробка, на вспышке белая
		for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, 1, 0) } do
			table.insert(walls, put(V(1, 1, 1) * 1900 - V(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 1896, CF(FLOOR + d * 930), D.dark, NEON, BLOCK, true))
		end
		-- ЩЕЛЬ В КОСМОС: дольки с косыми краями, внутри туманность и звёзды
		local N = -WAY -- плоскость смотрит на землю
		N = AX:Cross(AY)
		for i = 1, SLICES do
			local s = { x0 = (i - 1) / SLICES - 0.5, x1 = i / SLICES - 0.5 }
			s.u0, s.u1, s.d0, s.d1 = edge(i - 1, 1), edge(i, 1), edge(i - 1, -1), edge(i, -1)
			local tone = i % 3 == 0 and "160A3C" or i % 3 == 1 and "1C0B48" or "120833"
			s.mid, s.up, s.down = put(V(1, 1, 1), HIDE, tone, NEON, BLOCK, true), put(V(1, 1, 1), HIDE, tone, NEON, WEDGE, true), put(V(1, 1, 1), HIDE, tone, NEON, WEDGE, true)
			rift.slices[i] = s
		end
		for i = 1, many(150) do
			local z = rng:NextNumber(1.4, 3.2) * (i % 11 == 0 and 1.9 or 1)
			local q = put(V(z, z, z), HIDE, i % 5 == 0 and "FFB4F4" or i % 4 == 0 and "9FC2FF" or "FFFFFF", NEON, BLOCK, true)
			rift.stars[i] = { q = q, x = (i * 0.6180339) % 1 - 0.5, y = rng:NextNumber(-1, 1), tw = i * 1.9 }
		end
		rift.N = N
		return walls
	end

	local function wedge(p, a, b, tall, back)
		-- прямоугольный треугольник: стенка высотой tall стоит на стороне back
		local d = b - a
		if math.abs(tall) < 0.4 then
			p.CFrame = HIDE
			return
		end
		local y = AY * math.sign(tall)
		local z = d.Unit * back
		p.Size = V(1, math.abs(tall), d.Magnitude)
		p.CFrame = CFrame.fromMatrix((a + b) / 2 + y * math.abs(tall) / 2, y:Cross(z), y, z)
	end
	-- line: докуда долетела линия, open: насколько разошлось небо
	local function setRift(n, t, line, open)
		local step = LONG / SLICES
		for i, s in rift.slices do
			local on = open > 0.01
			for _, q in { s.mid, s.up, s.down } do
				q.Transparency = on and 0 or 1
			end
			-- раскрывается от того места, где прошла линия, чуть позже к концу
			local k0 = open * (0.86 + 0.14 * math.sin(s.x0 * 9 + 1))
			local k1 = open * (0.86 + 0.14 * math.sin(s.x1 * 9 + 1))
			local a, b = GAP + AX * s.x0 * LONG, GAP + AX * s.x1 * LONG
			local u0, u1, d0, d1 = s.u0 * k0, s.u1 * k1, s.d0 * k0, s.d1 * k1
			if on then
				local top, low = math.min(u0, u1), math.max(d0, d1)
				s.mid.Size, s.mid.CFrame = V(step, math.max(0.2, top - low), 1), CFrame.fromMatrix((a + b) / 2 + AY * (top + low) / 2, AX, AY, AX:Cross(AY))
				wedge(s.up, a + AY * top, b + AY * top, math.abs(u1 - u0), u1 > u0 and 1 or -1)
				wedge(s.down, a + AY * low, b + AY * low, -math.abs(d1 - d0), d1 < d0 and 1 or -1)
			end
			-- горящие края: белая нитка и мягкий ореол
			local e = n.edges[i]
			local show = line >= i / SLICES and 0 or 1
			local z = rift.N * 3
			local hum = (1 + 0.15 * math.sin(t * 13 + i * 2.1)) * (1 + 2.6 * (1 - ss(T.open + 0.1, T.open + 0.5, t))) -- удар толще, потом тоньше
			Light.put(e[1], a + AY * u0 + z, b + AY * u1 + z, 3.2 * hum, 3.2 * hum, WHITE, show, show)
			Light.put(e[2], a + AY * u0 + z, b + AY * u1 + z, (22 + 44 * open) * hum, (22 + 44 * open) * hum, hex("B45CFF"):Lerp(hex("FF5A1E"), n.red), show, show)
			if e[3] then
				local s2 = on and show or 1
				Light.put(e[3], a + AY * d0 + z, b + AY * d1 + z, 3.2 * hum, 3.2 * hum, WHITE, s2, s2)
				Light.put(e[4], a + AY * d0 + z, b + AY * d1 + z, 62 * hum, 62 * hum, hex("8A3CFF"):Lerp(hex("FF3A14"), n.red), s2, s2)
			end
		end
		for _, o in rift.stars do
			local h = HALF * 0.66 * open
			o.q.Transparency = open > 0.1 and math.abs(o.y) < open and 0.25 + 0.25 * math.sin(t * 5 + o.tw) or 1
			o.q.CFrame = CF(GAP + AX * o.x * LONG + AY * o.y * h + rift.N * 2) * ANG(0.8, 0.6, 0)
		end
		for i, h in n.fog do
			local w = n.fogAt[i]
			Light.show(h, GAP + AX * w[1] + AY * w[2] * open + rift.N * 2.5, w[3] * (0.3 + 0.7 * open), w[4]:Lerp(hex("FF3A1A"), n.red * 0.8), 1 - w[5] * open, w[6], 2.2)
		end
	end

	-- небо вокруг щели светлеет вместе с ней
	local function setSky(n, open, warm)
		local m = #n.sky
		for i, h in n.sky do
			local x = (i - 0.5) / m - 0.5
			Light.show(h, GAP + AX * x * LONG * 0.92 - rift.N * 8, 760, hex("5A22B8"):Lerp(hex("E0381A"), warm), 1 - (0.5 + 0.2 * warm) * open, 0.36, 1.2)
		end
	end

	---------------------------------------------------------------------------
	-- НАЧАЛО: всё, что берётся из пула на одну сцену
	local inker, glowCard
	function D.start(n)
		Sprites = Sprites or require(script.Parent.Sprites)(part, nil, Fx.kit, Fx.Drop)
		local function hold(name, color, mat, tr)
			local h = Forms.take(name, typeof(color) == "Color3" and color or hex(color), mat or SLATE, tr or 0)
			Forms.put(h, HIDE, Vector3.one)
			table.insert(n.held, h)
			return h
		end
		local function line(kind, o)
			local h = Light.line(kind, o)
			table.insert(n.held, h)
			return h
		end
		n.held, n.done, n.mode = {}, {}, nil
		n.edges, n.fog, n.fogAt = {}, {}, {}
		for i = 1, SLICES do
			n.edges[i] = { line("solid"), line("glow"), line("solid"), line("glow") }
		end
		for i = 1, LOW and 5 or 13 do
			n.fog[i] = line("glow", { z = 0 })
			n.fogAt[i] = { -520 + 1040 * (i - 0.5) / (LOW and 5 or 13), rng:NextNumber(-22, 22), rng:NextNumber(110, 170), hex(({ "8A2BFF", "FF4FC8", "3F6BFF", "B04BFF" })[i % 4 + 1]), rng:NextNumber(0.4, 0.62), 0.36 + rng:NextNumber(-0.3, 0.3) }
		end
		n.sky = {}
		for i = 1, LOW and 3 or 6 do
			n.sky[i] = line("glow", { z = -20 })
		end
		-- КОСМОС НА ВСЁ НЕБО: щель лопнула, и туманность со звёздами расходится от неё во все стороны
		n.space, n.dust = {}, {}
		local TONES = { "2A3CFF", "6A1CFF", "B02CFF", "FF3CB0", "3A6CFF", "8A2BFF" }
		for i = 1, LOW and 12 or 40 do
			local k = (i * 0.618) % 1
			local band = i % 3 ~= 0 -- две трети вдоль щели, остальное по всему небу
			local x, y = (i / (LOW and 12 or 40) - 0.5) * 1700, band and rng:NextNumber(-85, 85) or rng:NextNumber(-420, 420)
			n.space[i] = { b = line(i % 2 == 0 and "wisp" or "glow", { bright = i % 2 == 0 and 2.2 or 1.3 }), x = x, y = y, band = band, s = (band and 210 or 560) * (0.7 + 0.7 * k), c = hex(TONES[i % 6 + 1]), tr = (i % 2 == 0 and 0.2 or 0.5) + (band and 0 or 0.22), a = i * 2.4 }
		end
		for i = 1, LOW and 30 or 130 do
			local big = i % 9 == 0
			n.dust[i] = { b = line(big and "star" or "glow", { bright = 2.5 }), x = ((i * 0.618) % 1 - 0.5) * 1800, y = ((i * 0.7548) % 1 - 0.5) * 900, s = big and rng:NextNumber(26, 48) or rng:NextNumber(7, 15), c = hex(i % 5 == 0 and "FFB4F4" or i % 4 == 0 and "9FC2FF" or "FFFFFF"), w = i * 1.7 }
		end
		-- плиты вокруг героя: щёлкнул, и между ними пошёл свет; потом они дрожат, а взрыв поднимает их в воздух
		n.slates = {}
		for i, at in Forms.slate do
			local pos = RING + V(at[1] * WIDE, 0.3, at[2] * WIDE)
			local toHero = (V(pos.X, 0, pos.Z) - V(FLOOR.X, 0, FLOOR.Z + 2)).Magnitude
			local toEye = (V(pos.X, 0, pos.Z) - V(FLOOR.X + 2, 0, FLOOR.Z + 14)).Magnitude
			-- под героем и у камеры лежат спокойно
			local free = ss(7, 16, toHero) * ss(9, 19, toEye)
			-- между камерой и планетой почти не поднимаются, иначе встанут стеной перед взрывом
			local side = math.max(ss(-9, -20, pos.X - FLOOR.X), ss(30, 44, pos.X - FLOOR.X))
			local base = hex(({ "4A4356", "443D50", "524A5F" })[i % 3 + 1])
			n.slates[i] = { h = hold("slate" .. i, base), at = pos, base = base, free = free, far = toHero, r = i * 2.4, up = rng:NextNumber(4, 15) * free * side + 0.7 * free, turn = (0.1 + rng:NextNumber(0.2, 0.7) * side) * free, deep = rng:NextNumber(1.6, 3.4) }
		end
		-- камни вокруг: одни лежат, мелкие поднимаются, когда открылось небо
		n.rocks, n.floats = {}, {}
		for i = 1, many(46) do
			local a, d = i * 2.4 + 0.5, 9 + 90 * math.sqrt(i / many(46))
			local at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d - 26)
			if math.abs(at.X - 5) > 5 or at.Z < -20 then
				local h, s = hold("cobble" .. i % 3 + 1, i % 2 == 0 and "4B4457" or "383244"), rng:NextNumber(1, 3.6) * (1 + d / 80)
				Forms.put(h, CF(at + V(0, s * 0.25, 0)) * ANG(i, i * 2, 0), V(s, s, s))
				table.insert(n.rocks, h)
			end
		end
		for i = 1, many(64) do
			local a, d = i * 2.4, 4 + 46 * math.sqrt(i / many(64))
			local x, z = math.cos(a) * d, math.sin(a) * d - 12
			-- не перед самой камерой и не поперёк планеты
			if (V(x, 0, z) - V(4.5, 0, 12)).Magnitude < 9 then
				continue
			end
			local high = x > 4 and x < 26 and z > -40 and 2.4 or 11
			local h = hold("cobble" .. i % 3 + 1, i % 2 == 0 and "5B5368" or "443D52")
			table.insert(n.floats, { h = h, at = FLOOR + V(x, 0.2, z), s = rng:NextNumber(0.35, 1.3), top = rng:NextNumber(1.2, high), late = rng:NextNumber(0, 0.7), r = i })
		end
		-- ПЛАНЕТА: светящееся ядро, поверх корка из ста с лишним выпуклых плит (FxPlanetMesh, 18 деталей). Свет виден только в ровных щелях
		local core = part(Vector3.one * R * 1.9, HIDE, hex("FF8A2A"), 0, Enum.PartType.Ball, NEON)
		n.core, n.plates = core, {}
		for i = 1, 18 do
			local h = hold("crustA" .. i, "33222E")
			n.plates[i] = { h = h, d = Forms.mid("crustA" .. i).Unit, base = hex(({ "33222E", "3B2833", "2C1E2A" })[i % 3 + 1]) }
		end
		-- хвост кометы: ровные слои света один в другом, сужаются по пройденному пути. Без рваных языков
		n.tail = { line("glow", { bright = 1.2 }), line("glow", { bright = 1.6 }), line("glow", { bright = 2 }), line("glow", { bright = 2.4 }) }
		n.halo, n.spark, n.flash = line("glow", { bright = 1.3 }), line("star", { bright = 1.6 }), line("glow", { bright = 2.2, z = 40 })
		-- огненная оболочка вокруг планеты: светлый ободок и рыжий шире
		n.shell = { line("glow", { bright = 2.2 }), line("glow", { bright = 5 }) }
		-- искры срываются с плит и уходят назад вдоль хвоста
		n.sparks = {}
		for i = 1, LOW and 10 or 34 do
			n.sparks[i] = { b = line("glow", { bright = 2 }), a = i * 2.4, u = (i * 0.618) % 1, r = rng:NextNumber(0.75, 1.3), l = rng:NextNumber(0.25, 0.7), v = rng:NextNumber(0.9, 1.7) }
		end
		-- осколки планеты падают раньше неё, по таким же прямым
		n.rain = {}
		for i = 1, LOW and 4 or 11 do
			local at = PIT + V(i % 2 == 0 and rng:NextNumber(40, 74) or rng:NextNumber(-90, -48), 0, rng:NextNumber(20, 62))
			n.rain[i] = { h = hold("rock" .. i % 3 + 1, "33262C"), f = hold("lick" .. i % 3 + 1, "FF8A2A", NEON), at = at, s = rng:NextNumber(8, 16), t = 3.7 + 1.4 * ((i * 0.618) % 1), r = i }
		end
		-- НАЧАЛО: сила втягивается в клинок, на щелчке рвётся наружу за спиной героя
		n.pull, n.burst = {}, {}
		for i = 1, LOW and 6 or 14 do
			n.pull[i] = { h = hold("lick" .. i % 3 + 1, i % 3 == 0 and "E9D4FF" or i % 3 == 1 and "A65CFF" or "5A22C8", NEON), a = i * 2.4, u = (i * 0.618) % 1, s = rng:NextNumber(0.7, 1.3) }
		end
		for i = 1, LOW and 9 or 22 do
			local a = 0.05 + (PI - 0.1) * (i - 0.5) / (LOW and 9 or 22)
			n.burst[i] = { h = hold("lick" .. i % 3 + 1, i % 3 == 0 and "B06CFF" or i % 3 == 1 and "7A30F0" or "4216A8", NEON), a = a, l = rng:NextNumber(5, 11), w = rng:NextNumber(2.4, 4.4), late = rng:NextNumber(0, 0.05) }
		end
		-- разрез: полумесяц срывается с клинка и уходит в небо
		n.cut = { hold("crescent2", "7A2CF0", NEON), hold("crescent1", "B47CFF", NEON), hold("crescent1", "F6ECFF", NEON) }
		-- сам взмах: одна толстая дуга вокруг героя, тёмная снаружи, светлая внутри. Живёт четверть секунды
		n.arc = { hold("crescent1", "1A0838", SMOOTH), hold("crescent1", "8A34FF", NEON), hold("crescent1", "F4E4FF", NEON) }
		n.glint = line("star", { bright = 2.6, z = 2 })
		n.rays = { line("hit", { bright = 1.6 }), line("hit", { bright = 1.2 }), line("glow", { bright = 3 }) }
		n.edge = { line("glow", { bright = 1.6 }), line("solid") }
		-- ВЗРЫВ: стена рваных языков ЗА планетой, три слоя: тёмно-красный сзади, рыжий, жёлтый у корня. Планета и враг чернеют на её фоне.
		-- Второй залп (wave) бьёт через 0.4 секунды: раскололось ядро
		n.flames = {}
		for j, l in { { 17, 290, 140, "D23A12", "4A1218", -30 }, { 15, 230, 110, "FF7A1C", "8E2010", -18 }, { 11, 170, 80, "FFC850", "E2500F", -8 } } do
			local count = LOW and math.ceil(l[1] * 0.45) or l[1]
			for wave = 0, 1 do
				for i = 1, count do
					local a = 0.06 + (PI - 0.12) * (i - 0.5 + rng:NextNumber(-0.35, 0.35)) / count
					table.insert(n.flames, {
						h = hold("lick" .. (i + j) % 3 + 1, l[4], NEON), d = V(math.cos(a), math.sin(a), rng:NextNumber(-0.25, 0.3)).Unit, z = l[6], roll = rng:NextNumber(0, TAU),
						len = l[2] * rng:NextNumber(0.62, 1.2) * (wave == 1 and 1.12 or 1), w = l[3] * (0.3 + 0.7 * math.sin(a)) * rng:NextNumber(0.8, 1.25) * (LOW and 1.5 or 1), late = wave * 0.4 + rng:NextNumber(0, 0.05), life = rng:NextNumber(0.62, 1) + wave * 0.12 - j * 0.05, c0 = hex(l[4]), c1 = hex(l[5]), i = i,
					})
				end
			end
		end
		-- горящие глыбы: летят дугой, за каждой язык огня. Две последние проносятся мимо камеры справа
		n.comets = {}
		for i = 1, LOW and 5 or 13 do
			local a = 0.15 + (PI - 0.3) * ((i * 0.618) % 1)
			local v = V(math.cos(a) * rng:NextNumber(60, 110), 40 + math.sin(a) * rng:NextNumber(40, 74), rng:NextNumber(-10, 46))
			if i <= 2 then
				v = V(i == 1 and 8 or 26, i == 1 and 37 or 30, i == 1 and 132 or 112)
			end
			n.comets[i] = { h = hold("rock" .. i % 3 + 1, "33262C"), f = hold("lick" .. i % 3 + 1, "FF7A1C", NEON), v = v, s = rng:NextNumber(6, 13) * (i <= 2 and 0.6 or 1), late = i <= 2 and 0.12 or rng:NextNumber(0, 0.45), r = i }
		end
		n.jets = {}
		for i = 1, LOW and 8 or 20 do
			local f = i * 2.4
			n.jets[i] = { h = hold("needle", i % 3 == 0 and "FFC050" or i % 3 == 1 and "FF8A24" or "F0501A", NEON), d = V(math.cos(f), 0.25 + (i % 5) * 0.28, math.sin(f) * 0.7).Unit, len = rng:NextNumber(70, 135), w = rng:NextNumber(9, 19), late = rng:NextNumber(0, 0.06), life = rng:NextNumber(0.38, 0.7) }
		end
		n.slabs = {}
		for i = 1, many(62) do
			local a, d = i * 2.4, rng:NextNumber(0.4, 1.25) * 34 + 24 + i * 0.75
			local at = PIT + V(math.cos(a) * d, 0, math.sin(a) * d)
			if at.Z > FLOOR.Z - 58 then
				continue
			end
			-- перед камерой низкие, чтобы не закрыли взрыв
			local calm = 1 - 0.72 * ss(-70, -40, at.Z - FLOOR.Z)
			table.insert(n.slabs, { h = hold("flag" .. i % 3 + 1, i % 2 == 0 and "3E3444" or "2C2533"), at = at, a = a, s = V(rng:NextNumber(12, 24), rng:NextNumber(9, 17), rng:NextNumber(12, 24)) * calm, tilt = rng:NextNumber(0.6, 1.15), late = 0.1 * d / 100, up = rng:NextNumber(2, 9) * calm })
		end
		-- трещины лавы: одна уходит мимо героя прямо к камере
		n.veins = {}
		for i = 0, LOW and 6 or 13 do
			local a = i / (LOW and 7 or 14) * TAU + 0.2
			local from, goal = PIT, PIT + V(math.cos(a), 0, math.sin(a)) * rng:NextNumber(90, 170)
			if i == 0 then
				goal = FLOOR + V(2.6, 0, 15)
			end
			local dir = (goal - from).Unit
			local side = V(-dir.Z, 0, dir.X)
			local len, last, steps = (goal - from).Magnitude, from + dir * 24, i == 0 and 17 or 7
			for k = 1, steps do
				local u = k / steps
				local bend = ((k * 0.618 + i * 0.37) % 1 - 0.5) * (i == 0 and 15 * (1 - u * 0.7) or 26)
				local at = from + dir * (24 + (len - 24) * u) + side * bend
				local w = ((i == 0 and 2.6 or 4) * (1 - u) ^ 0.7 + 0.25) * (0.7 + 0.6 * ((k * 0.37 + i * 0.7) % 1))
				table.insert(n.veins, { p = part(V(1, 1, 1), HIDE, hex("FFB040"), 0, BLOCK, NEON), a = last, b = at, w = w, u0 = (k - 1) / steps, u1 = u, i = i })
				-- ветка
				if k % 2 == 0 and not LOW then
					local tip = at + (dir * 0.6 + side * (k % 4 == 0 and 1 or -1)).Unit * (i == 0 and 5 or 17) * (1.2 - u)
					table.insert(n.veins, { p = part(V(1, 1, 1), HIDE, hex("FF8420"), 0, BLOCK, NEON), a = at, b = tip, w = w * 0.45, u0 = u, u1 = u + 0.2, i = i })
				end
				last = at
			end
		end
		-- ВРАГ
		local foe = Rig.new({ beast = "golem", mesh = "GolemMesh", hair = "none", hc = hex("2A2436"), skin = hex("6C6478"), top = hex("4C4558"), bot = hex("2A2436"), acc = hex("FF4B6A"), evil = true, glow = true }, { hex("FF4B6A"), hex("7A2038") }, 3.3)
		foe.model.Parent = D.stage
		n.foe = foe
		for _, m in { "foeMark" } do
			local h = Instance.new("Highlight")
			h.FillTransparency, h.OutlineTransparency, h.Enabled = 0, 0, false
			h.Adornee, h.Parent = foe.model, foe.model
			n[m] = h
		end
		-- СВЕТ по краю героя: сзади яркий, спереди слабый
		local function lamp(range)
			local p = part(Vector3.one * 0.2, HIDE, WHITE, 1)
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Shadows = range, 0, false
			l.Parent = p
			return { p = p, l = l }
		end
		n.lamps = { lamp(26), lamp(22), lamp(60) }
		n.pool = Light.card("soft_glow")
		table.insert(n.held, n.pool)
		-- пыль в воздухе: до удара фиолетовая, после горячая
		local air = part(V(60, 14, 60), CF(FLOOR + V(4, 7, -14)), WHITE, 1)
		n.haze = air
		n.motes = Fx.kit.emitter(air, { color = hex("D9B8FF"), color2 = hex("8F3BFF"), size = 0.2, size2 = 0, life = 4, speed = 1.4, rate = 34, up = 1.2 })
		n.embers = Fx.kit.emitter(air, { color = hex("FFE08A"), color2 = hex("FF5A1A"), size = 0.34, size2 = 0, life = 2.4, speed = 16, rate = 150, up = 3 })
		n.ash = Fx.kit.emitter(part(V(R * 1.6, R * 1.6, R * 1.6), CF(HIT), WHITE, 1), { color = hex("FFA050"), color2 = hex("6A5058"), size = 1.7, size2 = 0.4, life = 1.6, speed = 10, rate = 170, up = 8 })
		n.ash.Acceleration = V(34, 7, 6)
		-- дым картинкой: мягкий, поднимается, пока огонь гаснет
		n.fume = Sprites.emitter(part(V(70, 16, 40), CF(PIT + V(0, 14, 0)), WHITE, 1), "smoke", { size = 34, life = 1.5, speed = 24, up = 12, color = hex("3A2226"), tr = 0.25, rate = 16, spin = 20 })
		n.embers.Enabled, n.ash.Enabled, n.fume.Enabled = false, false, false
		n.loose = { core, air, n.ash.Parent, n.fume.Parent, n.lamps[1].p, n.lamps[2].p, n.lamps[3].p }
		if not inker then
			inker = Instance.new("ColorCorrectionEffect")
			inker.Name, inker.Enabled, inker.Parent = "StarInk", false, Lighting
		end
		Fx.heroSound(HERO, "w4", FLOOR)
	end

	function D.stop(n)
		n.over = true
		D.paint(n, nil)
		for _, h in n.held do
			Forms.give(h)
		end
		for _, v in n.veins do
			v.p:Destroy()
		end
		for _, p in n.loose do
			p:Destroy()
		end
		n.foe:destroy()
		if n.loop then
			Fx.fadeLoop(n.loop, 0.2)
		end
		inker.Enabled = false
	end

	-- КАДР ТУШЬЮ. mode: nil обычный вид, 1 чёрное на белом, 2 белое на чёрном
	function D.paint(n, mode)
		if n.mode == mode then
			return
		end
		n.mode = mode
		local paper, body = mode == 2 and BLACK or WHITE, BLACK
		for _, o in world do
			o.p.Color, o.p.Material = mode and (o.p == slab and paper or body) or o.color, mode and NEON or o.mat
		end
		for _, w in walls do
			w.Color = mode and paper or hex(D.dark)
		end
		for _, h in n.rocks do
			Forms.paint(h, mode and body or hex("453E51"), mode and NEON or SLATE)
		end
		for _, o in n.floats do
			Forms.paint(o.h, mode and body or hex("4F485C"), mode and NEON or SLATE)
		end
		for _, list in { n.plates, n.slates } do
			for _, o in list do
				Forms.paint(o.h, mode and BLACK or o.base, mode and NEON or SLATE)
			end
		end
		glowFloor.Color = mode and paper or hex("8A46FF")
		n.core.Color = mode and WHITE or hex("FF8A2A")
		for _, s in rift.slices do
			for _, q in { s.mid, s.up, s.down } do
				q.LocalTransparencyModifier = mode and 1 or 0
			end
		end
		inker.Enabled, inker.Saturation, inker.Contrast = mode ~= nil, -1, 0.6
		if n.over then
			return -- копию героя уже убрали
		end
		n.mark.Enabled, n.foeMark.Enabled = mode ~= nil, mode ~= nil
		local ink = mode == 2 and WHITE or BLACK
		n.mark.FillColor, n.mark.OutlineColor, n.foeMark.FillColor, n.foeMark.OutlineColor = ink, ink, ink, ink
	end

	---------------------------------------------------------------------------
	local TINT = { -- свет всего мира по времени
		{ CUT - 0.04, "17142F" }, { CUT + 0.02, "9A66FF" }, { CUT + 0.3, "2A2352" }, { 0.2, "17142F" }, { T.click - 0.02, "17142F" }, { T.click + 0.04, "7A48E8" }, { T.click + 0.45, "5B3CC0" }, { T.open - 0.02, "4A34A0" }, { T.open + 0.06, "9A66FF" }, { T.open + 0.4, "5A34B0" }, { T.open + 0.9, "7C3FE0" }, { 3.6, "7A3CC0" }, { 4.7, "C0502E" }, { T.dark, "D8642A" }, { T.hit - 0.05, "120A1C" },
		{ T.hit, "FFB060" }, { T.hit + 0.6, "F07A34" }, { 6.88, "B45A40" }, { 6.96, "FFC090" }, { 7.4, "A05AC8" }, { T.len, "7A48D0" },
	}
	local function tint(t)
		for i = 1, #TINT - 1 do
			local a, b = TINT[i], TINT[i + 1]
			if t < b[1] then
				return hex(a[2]):Lerp(hex(b[2]), math.clamp((t - a[1]) / (b[1] - a[1]), 0, 1))
			end
		end
		return hex(TINT[#TINT][2])
	end
	local function once(n, key, on, fn)
		if on and not n.done[key] then
			n.done[key] = true
			fn()
		end
	end

	local SKYWARD = (GAP - FLOOR).Unit
	local SIGHT = (HIT - (FLOOR + V(0, 5, 4))).Unit -- с последнего кадра на планету
	local BACK, BACK_R = V(0.6, 0, 0.8), V(-0.8, 0, 0.6) -- от камеры сквозь героя в миг щелчка и вбок
	-- форма, которая растёт вдоль Y: корень в at, остриё по d
	local function along(at, d)
		return CFrame.lookAt(at, at + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis) * ANG(-PI / 2, 0, 0)
	end

	function D.step(n, t, _, dt)
		t -= T.pre
		local a = t - T.hit -- время после удара
		local mode = t >= INK0 and t < INK1 and 1 or t >= INK1 and t < INK2 and 2 or nil
		D.paint(n, mode)
		local blast = t >= INK0
		Cine.night(1, 0.4, tint(t))

		once(n, "slash", t >= CUT, function()
			Fx.heroSound(HERO, "s1", FLOOR)
			Fx.addShake(0.6)
		end)
		once(n, "click", t >= T.click, function()
			Fx.heroSound(HERO, "e4", FLOOR)
			Fx.addShake(0.5)
		end)
		once(n, "cut", t >= T.line, function()
			Fx.heroSound(HERO, "c4", FLOOR)
		end)
		once(n, "open", t >= T.open, function()
			Fx.heroSound(HERO, "g2", FLOOR)
			Fx.addShake(0.75)
			-- небо лопнуло: куски тёмного неба сыплются из щели
			for i = 1, many(46) do
				local x = ((i * 0.618) % 1 - 0.5) * 0.8
				local up = i % 2 == 0 and 1 or -1
				Forms.fling((i % 3 == 0 and "flag" or "rock") .. i % 3 + 1, GAP + AX * x * LONG + AY * up * 18 + rift.N * 14, AY * up * rng:NextNumber(160, 420) + AX * rng:NextNumber(-60, 60) + rift.N * rng:NextNumber(40, 200), rng:NextNumber(22, 78), hex(i % 7 == 0 and "B47CFF" or i % 2 == 0 and "2C1760" or "1B0F3C"), { mat = i % 7 == 0 and NEON or SMOOTH, g = 170, life = rng:NextNumber(0.6, 1.15), spin = 5 })
			end
		end)
		once(n, "fall", t >= T.star, function()
			n.loop = Fx.heroLoop(HERO, "f4", FLOOR)
		end)
		once(n, "hush", t >= T.dark, function()
			-- тишина перед ударом
			Fx.fadeLoop(n.loop or {}, 0.12)
			n.loop = nil
		end)

		-- блик бежит по ножнам к гарде
		if not n.gleam then
			n.gleam = Light.line("star", { bright = 1.5, z = 1 })
			table.insert(n.held, n.gleam)
		end
		local J = n.rig.frames
		local hand = J.handL and J.handL.Position or J.torso.Position
		local g = math.clamp(1 - math.abs(t - T.click - 0.03) / 0.16, 0, 1)
		if g > 0 then
			Light.show(n.gleam, hand:Lerp(J.handR and J.handR.Position or hand, 0.42), 0.95 * g, WHITE, 0, 0.3, 1.5)
		else
			Light.off(n.gleam)
		end

		-- небо наливается красным, пока планета летит; после удара остывает
		n.red = ss(3.5, 5, t) * (1 - 0.65 * ss(INK2, INK2 + 0.12, t) - 0.35 * ss(T.hit + 0.7, 7.2, t))
		if not mode then
			for _, w in walls do
				w.Color = hex(D.dark):Lerp(hex("1A0C46"), ss(T.open, T.open + 0.7, t)):Lerp(hex("4A100C"), n.red)
			end
		end
		-- клинок светится и сам освещает руки; к нему стягиваются фиолетовые языки
		local right = J.handR and J.handR.Position or hand
		local glow = ss(0.05, 0.5, t) * (t < T.click and 1 or 0)
		if glow > 0 then
			local tip = right:Lerp(hand, 0.96)
			local beat = 0.8 + 0.2 * math.sin(t * 38)
			Light.put(n.edge[1], right:Lerp(hand, 0.2), tip, 0.75 * glow * beat, 0.5 * glow, hex("9A4CFF"), 0.25, 0.1)
			Light.put(n.edge[2], right:Lerp(hand, 0.24), tip, 0.075, 0.05, WHITE, 1 - glow, 1 - glow)
		else
			Light.off(n.edge[1])
			Light.off(n.edge[2])
		end
		local mid = right:Lerp(hand, 0.8)
		local coil = t < CUT and ss(-T.pre, CUT - 0.1, t) or 0 -- присел и копит силу
		if t < 0.05 and t >= CUT and J.handR then
			-- клинок в поднятой руке горит
			local w = 1 - ss(-0.2, 0.05, t)
			Light.put(n.edge[1], right, right + J.handR.LookVector * 3.2, 0.9 * w, 0.4 * w, hex("9A4CFF"), 0.2, 0.2)
		end
		-- блик у гарды: последний миг перед взмахом, всё замерло
		local gl = math.clamp(1 - math.abs(t - CUT + 0.1) / 0.12, 0, 1)
		if gl > 0 then
			Light.show(n.glint, right:Lerp(hand, 0.5), 1.9 * gl, hex("F0E0FF"), 0, 0.2 + t, 1.3)
		else
			Light.off(n.glint)
		end
		-- взмах: дуга вырастает за один кадр, проворачивается следом за клинком и сразу тает
		for i, h in n.arc do
			local q = (t - CUT - 0.015 * (i - 1)) / 0.27
			if q > 0 and q < 1 then
				local thin = (1 - ss(0.35, 1, q))
				local size = ({ 5.3, 5.0, 4.75 })[i] * (0.82 + 0.3 * out3(q))
				Forms.put(h, CF(J.torso.Position + V(0, -0.1, 0)) * ANG(0, 0, -0.5) * ANG(0, 1.5 - 1.9 * out3(q * 1.3), 0), V(size, size * ({ 0.5, 0.9, 1.3 })[i] * thin, size))
			else
				Forms.put(h, HIDE, Vector3.one)
			end
		end
		local cq = t - CUT
		for i, h in n.cut do
			if cq > 0 and cq < 0.5 then
				local go = 7 + cq * cq * 520 + cq * 60
				local size = 4.6 + 0.55 * go
				local at = J.torso.Position + SKYWARD * (go - 1.5 + i * 0.15)
				local thin = 1 - ss(0.25, 0.5, cq)
				Forms.put(h, CFrame.lookAt(at, at + SKYWARD) * ANG(0, 0, 0.62) , V(size * ({ 1.08, 1, 0.94 })[i], size * 0.5 * ({ 0.8, 1.2, 1.7 })[i] * thin, size * ({ 1.2, 1, 0.62 })[i]))
			else
				Forms.put(h, HIDE, Vector3.one)
			end
		end
		-- начало кончилось: его формы возвращаем в пул, чтобы взрыву хватило деталей
		once(n, "spent", t >= T.open + 0.7, function()
			for _, list in { n.pull, n.burst } do
				for _, o in list do
					table.remove(n.held, table.find(n.held, o.h))
					Forms.give(o.h)
				end
			end
			n.pull, n.burst = {}, {}
		end)
		for _, o in n.pull do
			local k = (o.u + t * 1.9) % 1
			local dir = (BACK_R * math.cos(o.a) + V(0, math.sin(o.a), 0) + BACK * 0.12).Unit -- в плоскости кадра: к камере не летят
			local s0 = o.s * (0.5 * ss(0.55, 0.8, t) * glow + 1.1 * coil) * math.sin(k * PI)
			Forms.put(o.h, s0 > 0.02 and along(mid + dir * (1.7 + 2.6 * coil) * (1 - k) ^ 1.4 + dir * 0.15, dir) * ANG(0, t * 6 + o.a, 0) or HIDE, V(s0 * 0.55, s0 * 2.4, s0 * 0.55))
		end
		for _, o in n.burst do
			local q = t - T.click - 0.02 - o.late
			local k = q / 0.62
			local q2 = t - T.open - o.late * 2
			local k2 = q2 / 0.5
			if k2 > 0 and k2 < 1 then
				-- те же языки, теперь огромные: свет рвётся из щели вверх и вниз
				local x = (((o.a - 0.05) / (PI - 0.1)) - 0.5) * 0.86
				local up = math.floor(o.a * 7) % 2 == 0 and 1 or -1
				local d = (AY * up + AX * 0.35 + rift.N * 0.25).Unit
				local w = o.w * 46 * (1 - ss(0.2, 1, k2))
				Forms.put(o.h, along(GAP + AX * x * LONG - rift.N * 6 + d * 60 * k2, d) * ANG(0, o.a * 5, 0), V(w, o.l * 27 * (0.4 + 0.6 * out3(q2 / 0.16)) * (1 - ss(0.35, 1, k2)), w))
			elseif k <= 0 or k >= 1 then
				Forms.put(o.h, HIDE, Vector3.one)
			else
				-- камера в этот миг стоит перед героем, поэтому языки рвутся у него за спиной
				local d = (BACK_R * math.cos(o.a) + V(0, math.sin(o.a) * 1.05, 0) + BACK * 0.4).Unit
				local w = o.w * (1 - ss(0.3, 1, k))
				Forms.put(o.h, along(J.torso.Position + V(0, -1.2, 0) + BACK * 2 + d * (0.6 + 3 * k), d) * ANG(0, o.a * 5, 0), V(w, o.l * (0.45 + 0.55 * out3(q / 0.13)), w))
			end
		end
		local line = ss(T.line, T.line + 0.2, t)
		local open = 0.02 * line + 0.98 * (0.82 * Forms.over(math.clamp((t - T.open) / 0.17, 0, 1)) + 0.18 * ss(T.open + 0.15, T.open + 1.3, t))
		if mode then
			for _, e in n.edges do
				for _, h in e do
					Light.off(h)
				end
			end
			for _, list in { n.fog, n.sky } do
				for _, h in list do
					Light.off(h)
				end
			end
			for _, o in rift.stars do
				o.q.Transparency = 1
			end
		else
			setRift(n, t, line, t < T.open and 0 or open)
			setSky(n, t < T.open and 0 or open, n.red)
		end

		-- космос расходится от щели
		local far0 = mode and 0 or ss(T.open, T.open + 0.9, t)
		for _, o in n.space do
			local on = ss(0, 0.35, far0 - math.abs(o.y) / 900)
			if on > 0 then
				local at = GAP + AX * (o.x + 6 * t) + AY * o.y * (0.6 + 0.4 * far0) + rift.N * (o.band and 1.6 or -60)
				Light.show(o.b, at, o.s * (0.6 + 0.4 * on), o.c:Lerp(hex("FF4A1C"), n.red * 0.75), 1 - (1 - o.tr) * on * (1 - 0.35 * n.red), o.a + 0.03 * t, 1.5)
			else
				Light.off(o.b)
			end
		end
		for _, o in n.dust do
			local on = ss(0, 0.25, far0 - math.abs(o.y) / 900)
			if on > 0 then
				Light.show(o.b, GAP + AX * o.x + AY * o.y - rift.N * 40, o.s * (0.8 + 0.25 * math.sin(t * 6 + o.w)), o.c, 1 - on * (1 - 0.5 * n.red))
			else
				Light.off(o.b)
			end
		end

		-- ЗЕМЛЯ: свет бежит по щелям от ног героя, гаснет до тления, от планеты рыжеет и пульсирует
		local crackRun = out3((t - T.click - 0.03) / 0.75)
		local seam = t < T.click and 0 or (1 - 0.45 * ss(T.hit + 0.2, T.hit + 0.8, t)) * math.max(0.5 + 0.5 * math.exp(-1.6 * (t - T.click)), ss(4, 5, t))
		if crackRun > 0 then
			local wide = WIDE * 2 * 0.97 * crackRun
			glowFloor.Size = V(0.1, wide, wide)
			local from = FLOOR:Lerp(RING, crackRun)
			glowFloor.CFrame = CF(from + V(0, 0.08, 0)) * ANG(0, 0, PI / 2)
			if not mode then
				local warm = ss(3.6, 4.8, t) * (1 - 0.6 * ss(7, 7.8, t))
				local beat = 0.85 + 0.15 * math.sin(t * (6 + 8 * ss(4, 5, t)))
				glowFloor.Color = BLACK:Lerp(hex("A050FF"):Lerp(hex("FF7A24"), warm), math.min(1, seam * beat * (1 - 0.8 * ss(T.dark, T.hit - 0.05, t) * (blast and 0 or 1))))
			end
		else
			glowFloor.CFrame = HIDE
		end
		for _, o in n.slates do
			local pop = math.clamp((t - T.click - 0.03 - o.far * 0.009) / 0.3, 0, 1) -- волна прошла под плитой, она подпрыгнула
			local shiver = ss(4.0, 5.1, t) * (1 - ss(T.dark - 0.05, T.dark + 0.08, t))
			local y = 0.35 * math.sin(pop * PI) * (0.25 + o.free) + shiver * o.free * (0.2 + 0.15 * math.sin(t * 27 + o.r))
			local tilt = 0.035 * shiver * o.free * math.sin(t * 19 + o.r)
			if blast then
				-- подбросило и повисла: на концовке земля парит вокруг героя
				local q = math.max(0, a - 0.12 - (90 - o.far) * 0.001)
				local k = Forms.over(math.clamp(q / 0.5, 0, 1))
				y += o.up * k + 0.5 * o.free * math.sin(t * 1.7 + o.r) * k
				tilt = o.turn * k + 0.05 * o.free * t * k
			end
			Forms.put(o.h, CF(o.at + V(0, y, 0)) * ANG(tilt * math.sin(o.r), 0.3 * tilt, tilt * math.cos(o.r)), V(WIDE, o.deep * (0.2 + 0.8 * math.min(1, y / 2)), WIDE))
		end

		-- камешки: поднялись, а перед ударом упали разом
		local drop = ss(T.dark - 0.1, T.dark + 0.12, t)
		for _, o in n.floats do
			local up = ss(T.click + 0.1 + o.late * 0.6, T.click + 1.5 + o.late, t) -- щелчок снял тяжесть: камни всплывают
			local hop = math.clamp((t - T.click) / 0.5, 0, 1)
			local y = 1.5 * o.s * math.sin(hop * PI) + 1.2 * o.s * math.sin(math.clamp((t - CUT) / 0.4, 0, 1) * PI) + o.top * up * (1 - drop * drop) + 0.2 * math.sin(t * 2 + o.r) * up * (1 - drop)
			local push = blast and out3(a / 0.9) * 26 or 0 -- взрыв сметает их прочь
			local d = (o.at - PIT).Unit
			Forms.put(o.h, CF(o.at + V(0, y, 0) + V(d.X, blast and 0.25 * math.sin(math.min(a / 0.9, 1) * PI) or 0, d.Z) * push) * ANG(o.r + t * up, o.r * 2 + t * 0.7 * up, 0), Vector3.one * (blast and o.at.Z > FLOOR.Z - 16 and 0.01 or o.s)) -- ближние убираем: иначе летят прямо в камеру
		end

		-- ПЛАНЕТА летит по одной прямой, только разгон, в конце стоит намертво
		local u = math.clamp((t - T.star) / (T.hit - T.star), 0, 1)
		local far = (HIT - GATE).Magnitude
		-- на экране растёт всё быстрее: видимый размер идёт по показательной кривой, путь считаем из него
		local small = NEAR / (NEAR + far)
		local p = HIT - WAY * NEAR * (1 / small ^ (1 - u ^ 0.95) - 1)
		local grow = ss(0, 0.32, u)
		local seen = t >= T.star
		local r = R * math.max(0.02, grow) * (1.25 - 0.25 * u)
		local spin = ANG(0.5 * u, 0.9 * u, 0.2)
		local gone = ss(T.ash, T.len + 0.1, t)
		local hot = ss(0.3, 0.9, u) * (1 - ss(T.hit + 0.5, T.ash + 0.5, t))
		local bare = ss(T.ash, T.ash + 0.16, t) -- ядро открылось
		n.core.Size = Vector3.one * r * 1.88 * (1 - 0.42 * bare)
		n.core.CFrame = seen and CF(p) or HIDE
		if not mode then
			n.core.Color = hex("FF8A2A"):Lerp(hex("FFD070"), hot * 0.5):Lerp(hex("B03A18"), ss(6.4, 6.85, t)):Lerp(hex("FFF0E0"), bare)
		end
		for _, o in n.plates do
			local d = spin:VectorToWorldSpace(o.d)
			-- концовка: корку разнесло, куски повисли кольцом вокруг белого ядра и медленно кружат
			local k = 0
			local away = out3((t - T.ash - 0.03) / 0.55)
			local size = r * (1 - 0.3 * away)
			local at = p + d * (r - size)
			if away > 0 then
				local flat = (d - SIGHT * d:Dot(SIGHT)) -- в плоскости экрана, чтобы середина открылась
				local out = flat.Magnitude > 0.05 and flat.Unit or AX
				at += out * r * (0.62 * away + 0.12 * (t - T.ash)) * (1.25 - 0.5 * flat.Magnitude)
			end
			Forms.put(o.h, seen and k < 1 and CF(at) * spin or HIDE, Vector3.one * size)
			if not mode then
				-- передняя сторона чуть теплее, но плиты остаются тёмными: светятся щели
				Forms.paint(o.h, o.base:Lerp(hex("A8401C"), math.clamp(d:Dot(WAY) * 0.9, 0, 0.5) * hot))
			end
		end
		-- лучи от открытого ядра
		if bare > 0 and not mode then
			local pulse = 1 + 0.03 * math.sin(t * 9)
			local first = 1 + 0.8 * math.exp(-6 * (t - T.ash))
			Light.show(n.rays[1], p - SIGHT * r * 0.4, r * 7.5 * pulse * first, hex("FFB080"), 1 - 0.8 * bare, 0.12 * t)
			Light.show(n.rays[2], p - SIGHT * r * 0.4, r * 10 * first, hex("C060FF"), 1 - 0.7 * bare, 0.7 - 0.08 * t)
			Light.show(n.rays[3], p, r * 3.6 * pulse * first, hex("FFD0A0"), 1 - bare)
		else
			for _, h in n.rays do
				Light.off(h)
			end
		end
		-- хвост
		local burn = seen and not blast and ss(0.04, 0.3, u) or 0
		local back = -WAY
		-- по честному пути хвост уходит почти вдоль взгляда и прячется за планетой, поэтому на экране он чуть развёрнут вправо и вверх
		local wake = (back + V(1.15, 0.95, 0)).Unit
		local way = (p - GATE).Magnitude + r * 2 -- длиннее пройденного пути хвосту быть нельзя
		for i, l in { { 2.6, 13, "C42C10", 0.1 }, { 2.2, 9.5, "FF5A14", 0.05 }, { 1.7, 7, "FFA63A", 0 }, { 1.1, 5, "FFF0C0", 0 } } do
			if burn > 0 then
				local breath = 1 + 0.04 * math.sin(t * 23 + i * 2)
				-- слой начинается чуть впереди середины планеты: корень закрыт шаром, наружу выходит ровный конус
				local from = p - wake * r * l[2] * 0.12
				Light.put(n.tail[i], from, p + wake * math.min(way, r * l[2]) * (0.4 + 0.6 * burn), r * l[1] * 1.5 * breath, r * l[1] * 0.3, hex(l[3]), 1 - (1 - l[4]) * burn, 1)
			else
				Light.off(n.tail[i])
			end
		end
		for i, l in { { 4.4, "FF5A14", 0.1 }, { 3.6, "FFC060", 0 } } do
			if burn > 0 then
				Light.show(n.shell[i], p + back * r * 0.2, r * l[1] * (1 + 0.03 * math.sin(t * 29 + i)), hex(l[2]), 1 - (1 - l[3]) * burn)
			else
				Light.off(n.shell[i])
			end
		end
		local side = CFrame.lookAt(Vector3.zero, WAY)
		for _, o in n.sparks do
			local k = (o.u + t * o.v) % 1
			if burn > 0.15 then
				local ray = side:VectorToWorldSpace(V(math.cos(o.a), math.sin(o.a), 0))
				local at = p + ray * r * o.r * (1 - 0.5 * k) + wake * r * (0.2 + 7 * k)
				Light.put(o.b, at, at + wake * r * o.l, r * 0.1 * (1 - k), r * 0.04, hex("FFD890"):Lerp(hex("FF6A1E"), k), 0, 0.4)
			else
				Light.off(o.b)
			end
		end
		for _, o in n.rain do
			local q = t - o.t
			local fly = 0.75
			if q > 0 and q < fly and not blast then
				local at = o.at + back * 330 * (1 - q / fly)
				Forms.put(o.h, CF(at) * ANG(q * 9 + o.r, q * 5, 0), Vector3.one * o.s)
				Forms.put(o.f, along(at, back) * ANG(0, t * 8, 0), V(o.s * 1.4, o.s * 7, o.s * 1.4))
			else
				Forms.put(o.h, HIDE, Vector3.one)
				Forms.put(o.f, HIDE, Vector3.one)
			end
			if q >= fly and not o.done then
				o.done = true
				if not blast then
					Fx.addShake(0.16)
					for j = 1, LOW and 3 or 6 do
						local e = j * 2.4 + o.r
						Forms.fling("lick" .. j % 3 + 1, o.at, V(math.cos(e) * 16, rng:NextNumber(34, 56), math.sin(e) * 16), V(o.s, o.s * 2.6, o.s), hex(j % 2 == 0 and "FF9A2E" or "E0440F"), { mat = NEON, g = 90, life = 0.6, cf = ANG(math.sin(e) * 0.5, 0, -math.cos(e) * 0.5), spin = 1 })
					end
				end
			end
		end
		-- искра в щели, из которой вырастает планета
		local star = ss(T.star - 0.35, T.star, t) * (1 - ss(T.star + 0.5, T.star + 1.1, t))
		if star > 0 then
			Light.show(n.spark, GATE + rift.N * 6, 120 * star, hex("FFE2B0"), 0, 0, 1.6)
		else
			Light.off(n.spark)
		end
		local lit = seen and not mode and ss(0, 0.5, u) or 0
		if lit > 0 then
			local big = blast and 5 * math.exp(-2.2 * a) + 2.2 * (1 - gone) or 7.5 + 0.5 * math.sin(t * 27)
			Light.show(n.halo, p, r * big, hex(blast and "FF8A34" or "FF6A22"), blast and 1 - 0.75 * math.exp(-1.6 * a) or 1 - 0.95 * lit)
		else
			Light.off(n.halo)
		end

		-- пятно света на земле: сначала фиолетовое от неба, потом растёт оранжевое от планеты
		local tone, size, tr = hex("8A46FF"), 420, 1 - 0.34 * open * ss(T.open, T.open + 0.8, t)
		if t < T.open + 0.8 then
			-- пока неба ещё нет, землю освещают взмах и щелчок
			local flash = math.max(t >= CUT and math.exp(-6 * (t - CUT)) or 0, t >= T.click and 1 - 0.45 * ss(T.click, T.open, t) or 0)
			tr = math.min(tr, 1 - 0.42 * flash)
		end
		if u > 0.35 then
			local k = ss(0.35, 1, u) * (1 - 0.8 * ss(T.dark, T.hit, t))
			tone, size, tr = hex("8A46FF"):Lerp(hex("FF7A24"), ss(0.35, 0.7, u)), 420, 0.66 - 0.4 * k
		end
		if blast then
			tone, size, tr = hex("FF8A30"), 330, 0.12 + 0.75 * ss(0.4, 2.2, a)
		end
		if mode then
			n.pool:give()
			n.pool.gone = nil
		else
			Light.putCard(n.pool, CF(PIT + V(0, 0.75, 30)) * Light.FLAT, size, size, tone, tr, 1)
		end

		-- жар дошёл до земли: искры летят ещё до удара
		once(n, "heat", t >= 4.3, function()
			n.motes.Enabled, n.embers.Enabled, n.embers.Rate = false, true, LOW and 14 or 60
		end)
		-- ВЗРЫВ
		once(n, "boom", t >= INK2, function()
			Fx.heroSound(HERO, "h4", FLOOR)
			for i = 1, many(104) do
				local q = i * 2.4
				local at = PIT + V(math.cos(q) * 34, 4, math.sin(q) * 34)
				local toCam = i % 7 == 0
				local v = V(math.cos(q) * rng:NextNumber(26, 84), rng:NextNumber(44, 104), math.sin(q) * rng:NextNumber(26, 84))
				if toCam then
					at, v = PIT + V(rng:NextNumber(4, 30), 8, 26), V(rng:NextNumber(-8, 40), rng:NextNumber(30, 50), rng:NextNumber(60, 92))
				end
				Forms.fling((i % 3 == 0 and "flag" or "rock") .. i % 3 + 1, at, v, rng:NextNumber(1.6, 8.5) * (toCam and 0.4 or 1) * (i % 4 == 0 and 0.5 or 1), hex(i % 4 == 0 and "FF8A2A" or "2E2430"), { mat = i % 4 == 0 and NEON or SLATE, g = 74, life = rng:NextNumber(1.5, 2.5), floor = FLOOR.Y, spin = 7 })
			end
			n.motes.Enabled, n.embers.Enabled, n.fume.Enabled, n.embers.Rate = false, true, true, LOW and 60 or 150
			
			n.embers:Emit(LOW and 20 or 90)
		end)
		-- дым встаёт за огнём, когда языки начинают отрываться
		once(n, "soot", t >= T.hit + 0.5, function()
			n.fume:Emit(LOW and 8 or 24)
		end)
		once(n, "crack", t >= T.hit + 0.5, function()
			Fx.heroSound(HERO, "g2", FLOOR)
		end)
		once(n, "smoke", t >= T.hit + 1.1, function()
			n.fume.Enabled = false
		end)
		once(n, "calm", t >= T.hit + 1.2, function()
			n.embers.Rate = LOW and 12 or 46
		end)
		once(n, "bare", t >= T.ash, function()
			-- корка лопнула: ядро открылось
			Fx.heroSound(HERO, "h4", FLOOR)
			Fx.addShake(0.8)
			n.ash.Enabled = true
		end)
		-- вспышка в середине взрыва и толстые языки, которые рвутся во все стороны
		if blast and not mode and a < 0.75 then
			Light.show(n.flash, PIT + V(0, 26, 0), 210 * (0.7 + 0.5 * out3(a / 0.3)), hex("FF9A3C"), 0.25 + 0.75 * ss(0.12, 0.5, a), 0, 1.3)
		elseif t >= T.open and t < T.open + 0.5 then
			Light.show(n.flash, GAP + rift.N * 10, 560, hex("6A28E0"), 0.35 + 0.65 * ss(T.open, T.open + 0.5, t), 0.36, 2.4)
		else
			Light.off(n.flash)
		end
		for _, o in n.jets do
			local q = a - 0.1 - o.late
			if q <= 0 or q > o.life or mode then
				Forms.put(o.h, HIDE, Vector3.one)
				continue
			end
			local k = q / o.life
			local len, w = o.len * (0.35 + 0.65 * out3(k * 2)), o.w * (1 - k) ^ 1.2
			Forms.put(o.h, CFrame.lookAt(PIT + V(0, 12, 0) + o.d * (R * 0.4 + len * (0.42 + 0.4 * k)), PIT + V(0, 12, 0) + o.d * 500), V(w, w, len))
		end
		for _, o in n.flames do
			local q = a - 0.1 - o.late
			local k = q / o.life
			if q <= 0 or k >= 1 or mode then
				Forms.put(o.h, HIDE, Vector3.one)
				continue
			end
			-- вырвался сразу, потом тянется, отрывается от корня и истончается
			local off = ss(0.4, 1, k)
			local len = o.len * (0.4 + 0.6 * out3(q / 0.22) + 0.22 * q) * (1 - 0.35 * off)
			local w = o.w * (0.6 + 0.4 * out3(q / 0.16)) * (1 - off) * (1 + 0.1 * math.sin(t * 34 + o.i * 2))
			local d = (o.d + V(0.05 * math.sin(t * 11 + o.i), 0.45 * off, 0)).Unit
			local root = PIT + V(0, 22, o.z) + d * (8 + 26 * off)
			Forms.paint(o.h, o.c0:Lerp(o.c1, ss(0.2, 0.85, k)), NEON)
			Forms.put(o.h, along(root, d) * ANG(0, o.roll + q * 1.5, 0), V(w, len, w))
		end
		for _, o in n.comets do
			local q = a - 0.12 - o.late
			local at0 = PIT + V(0, 20, 10) + o.v * q - V(0, 34 * q * q, 0)
			if q <= 0 or mode or at0.Y < FLOOR.Y - 8 or at0.Z > FLOOR.Z + 20 then
				Forms.put(o.h, HIDE, Vector3.one)
				Forms.put(o.f, HIDE, Vector3.one)
				continue
			end
			local d = -(o.v - V(0, 68 * q, 0)).Unit
			local heat = 1 - ss(0.5, 1.5, q)
			Forms.put(o.h, CF(at0) * ANG(q * 5 + o.r, q * 3, o.r), Vector3.one * o.s)
			Forms.paint(o.f, hex("FFA030"):Lerp(hex("B02C10"), ss(0, 0.8, q)), NEON)
			Forms.put(o.f, heat > 0.02 and along(at0, d) * ANG(0, t * 9, 0) or HIDE, V(o.s * 1.3 * heat, o.s * 4.2 * heat, o.s * 1.3 * heat))
		end
		for _, o in n.slabs do
			local k = blast and Forms.over(math.clamp((a - o.late) / 0.13, 0, 1)) or 0
			Forms.put(o.h, k > 0 and CF(o.at + V(0, o.up * k - o.s.Y * 0.15 - 16 * ss(T.ash, T.ash + 0.6, t), 0)) * ANG(0, -o.a + PI / 2, 0) * ANG(o.tilt * k, 0, 0) or HIDE, o.s)
		end
		local run, cold = out3((a - 0.12) / 0.4), ss(0.9, 2.3, a)
		for _, o in n.veins do
			local k = math.clamp((run * 1.2 - o.u0) / math.max(0.01, o.u1 - o.u0), 0, 1)
			if not blast and o.i > 0 and not mode then
				-- до удара: трещины ползут от места падения и тлеют
				k = math.clamp((0.75 * ss(4.2, T.dark + 0.1, t) - o.u0) / math.max(0.01, o.u1 - o.u0), 0, 1)
			elseif not blast then
				k = 0
			end
			if k <= 0 or mode then
				o.p.CFrame = HIDE
				continue
			end
			local b = o.a:Lerp(o.b, k)
			local w = o.w * (1 - 0.45 * cold)
			o.p.Size = V(w, 0.5, (b - o.a).Magnitude + w * 0.5)
			o.p.CFrame = CFrame.lookAt((o.a + b) / 2 + V(0, 0.2, 0), b + V(0, 0.2, 0))
			o.p.Color = hex("FFD27A"):Lerp(hex("FF6A1C"), math.clamp(a * 1.4, 0, 1)):Lerp(hex("8A2412"), cold)
			if not blast then
				o.p.Color = hex("C23A12"):Lerp(hex("FF7A24"), 0.5 + 0.5 * math.sin(t * 13 + o.i))
			end
		end

		-- ВРАГ: стоит, поднимает голову, дрожит, потом его уносит мимо камеры
		local at, tilt = FOE, 0
		tilt = 0.24 * ss(T.open + 0.3, T.open + 1, t) - 0.3 * ss(4.5, 5.3, t)
		at += V(0, 0, 3 * ss(3.8, 5, t)) + V(0.18 * math.sin(t * 61), 0, 0) * ss(4, 5.2, t)
		local feet = CFrame.lookAt(at, at + V(0, 0, 1)) * ANG(tilt, 0, 0)
		if a > 0.1 then
			local q = a - 0.1
			feet = CF(at + V(11 * q, 4 + 34 * q - 30 * q * q, 92 * q)) * ANG(-q * 5, PI, q * 3)
		end
		if a > 1.25 then
			feet = HIDE
		end
		workspace:BulkMoveTo(n.foe.parts, n.foe:step(t >= T.hit and 0 or dt, feet, 0), Enum.BulkMoveMode.FireCFrameChanged)

		-- свет по краю фигуры
		local body = J.torso.Position
		local rim, fill, near = n.lamps[1], n.lamps[2], n.lamps[3]
		local c = t < 3.4 and hex("C58CFF") or hex("C58CFF"):Lerp(hex("FF9A4A"), ss(3.4, 4.6, t))
		rim.p.CFrame = CF(body + V(4.5, 3.6, -6.5))
		rim.l.Color = c
		rim.l.Brightness = blast and 9 * math.exp(-0.6 * a) or (2.6 + 3.4 * ss(T.open, 2.6, t) + 2 * ss(3.8, 5, t)) * (1 - 0.85 * ss(T.dark, T.hit, t))
		fill.p.CFrame = CF(body + (t < 1.8 and V(-5, 2, 4.5) or V(3, 2.6, 8)))
		if t < T.click + 0.4 then
			fill.p.CFrame = CF(mid + (body - mid) * -0.35 + V(-0.6, 0.4, -0.6))
			fill.l.Range = 9
		else
			fill.l.Range = 22
		end
		fill.l.Color = hex("C9C4FF"):Lerp(hex("FFC9A0"), ss(T.hit, T.hit + 0.3, t))
		fill.l.Brightness = (t < CUT and 1 + 3 * coil or t < 0 and 1.5 + 6 * math.exp(-8 * (t - CUT)) or t < T.click and 1.2 + 2.6 * glow or t < T.click + 0.4 and 7 - 10 * (t - T.click) or t < 1.8 and 3 or 1.7) * (1 - 0.7 * ss(T.dark, T.hit, t) * (blast and 0 or 1))
		near.p.CFrame = CF(p + WAY * r + V(0, 0, 6))
		near.l.Color, near.l.Brightness = hex("FF8A30"), seen and 7 * ss(0.6, 1, u) or 0

		-- дрожь: гул нарастает, перед ударом замирает, удар сильный и быстро гаснет
		if blast then
			Fx.addShake(1.1 * math.exp(-3 * a) + (a > 0.5 and 0.5 * math.exp(-5 * (a - 0.5)) or 0))
			Fx.keepGlow(0.5 * math.exp(-1.6 * a), body)
		elseif seen and t < T.dark then
			Fx.addShake(0.02 + 0.3 * u ^ 2.5)
		end
	end

	---------------------------------------------------------------------------
	-- КАМЕРА: одна гладкая дорожка. Время, откуда, куда, угол, наклон
	local KEYS = {
		-- присел перед ударом, взмах отбрасывает камеру, она возвращается к лицу
		{ -T.pre, V(-5.6, 1.5, -7.6), V(0.3, 2.7, 0), 48, -0.03 },
		{ CUT - 0.3, V(-4.3, 0.8, -6.0), V(0.2, 2.2, 0), 42, -0.09 },
		{ CUT - 0.03, V(-4.1, 0.75, -5.7), V(0.2, 2.1, 0), 40, -0.1 },
		{ CUT + 0.12, V(-4.9, 0.8, -7.0), V(0.2, 3.9, 0), 60, 0.12 },
		{ CUT + 0.3, V(-4.5, 2.0, -6.2), V(0.1, 4.0, 0), 50, 0.09 },
		-- лицо, вниз по руке к клинку, щелчок, рывок назад и облёт
		{ 0.05, V(-2.6, 4.9, -3.8), V(0, 4.5, 0), 36, 0.08 },
		{ 0.3, V(-2.4, 4.6, -3.6), V(0, 4.35, 0), 33, 0.07 },
		{ 0.72, V(-2.7, 3.1, -3.6), V(-0.35, 2.75, -0.5), 34, 0.03 },
		{ T.click, V(-2.8, 2.7, -3.3), V(-0.4, 2.6, -0.6), 32, 0.02 },
		{ T.click + 0.16, V(-4.2, 2.3, -5.4), V(-0.3, 3.2, -0.3), 52, -0.05 },
		{ 1.45, V(-7.2, 2.0, 0.6), V(0.6, 3.6, -2), 54, -0.03 },
		{ T.open - 0.06, V(-2.4, 1.6, 9.6), V(3, 9.5, -22), 62, 0 },
		{ T.open + 0.14, V(-1.6, 1.2, 11.4), V(4.6, 14.5, -28), 70, 0.06 },
		{ 2.65, V(4.0, 1.6, 12.4), V(8.5, 15, -40), 65, 0 },
		{ 3.8, V(5.1, 1.7, 12.8), V(11, 16.5, -40), 65, 0 },
		{ 4.6, V(5.0, 1.1, 13.6), V(11, 17.5, -40), 65, -0.05 },
		{ 5.15, V(4.9, 0.9, 13.8), V(11, 18, -40), 64, -0.08 },
		{ T.hit, V(4.8, 1.2, 13.4), V(10, 15.5, -40), 63, -0.05 },
		{ INK2, V(4.8, 1.3, 13.5), V(10, 15, -40), 63, -0.03 },
		{ INK2 + 0.13, V(5.6, 1.3, 17.2), V(9, 14.5, -40), 78, 0.1 },
		{ INK2 + 0.42, V(5.2, 1.9, 15.4), V(7.6, 10.5, -40), 68, -0.035 },
		{ 6.62, V(3.0, 3.9, 10.6), V(1.9, 5.4, -4), 51, 0.02 },
		{ 7.0, V(2.8, 4.2, 10.1), V(1.9, 5.3, -4), 48, 0.01 },
		-- последний кадр: низко за героем спереди, он чёрный на фоне раскрытого ядра
		{ 7.42, V(-1.2, 1.6, 15.4), V(1.4, 6.6, 0), 60, -0.03 },
		{ T.len + 0.1, V(-1.7, 1.2, 17.4), V(1.6, 7.4, 0), 63, 0.02 },
		{ T.len + 0.5, V(-1.8, 1.2, 17.8), V(1.6, 7.4, 0), 63, 0.02 },
	}
	local function curve(t, f)
		local i = 1
		while i < #KEYS - 1 and t >= KEYS[i + 1][1] do
			i += 1
		end
		local a, b = KEYS[i], KEYS[i + 1]
		local h = b[1] - a[1]
		local k = math.clamp((t - a[1]) / h, 0, 1)
		local before, after = KEYS[i - 1], KEYS[i + 2]
		local zero = (b[f] - a[f]) * 0
		local m0 = before and (b[f] - before[f]) / (b[1] - before[1]) or zero
		local m1 = after and (after[f] - a[f]) / (after[1] - a[1]) or zero
		local k2, k3 = k * k, k * k * k
		return a[f] * (2 * k3 - 3 * k2 + 1) + m0 * (h * (k3 - 2 * k2 + k)) + b[f] * (3 * k2 - 2 * k3) + m1 * (h * (k3 - k2))
	end
	function D.shot(t)
		t -= T.pre
		return FLOOR + curve(t, 2), FLOOR + curve(t, 3), curve(t, 4), curve(t, 5)
	end
	return D
end
