-- РЕЖИССЁР MOONFALL (Selka): ночная каменная долина, около 17 секунд одним кадром, камера ни разу не режется.
-- ДВОЕ ЧАСОВ. Всё ниже считает в секундах сюжета (T), а на экране время течёт по T.pace: меч выходит и машет в сильном замедлении,
-- разрез рывком возвращает время, потом так же медленно ножны. Щелчок: семь кадров тушью и ВСПЛЕСК, чёрные молнии и ударная волна.
-- Взмах рассекает столбы долины, после щелчка ножен их верхушки съезжают. Небо рвётся по прямой линии, внутри космос, оттуда летит планета.
-- Герой идёт на камеру и не оборачивается. Удар: белый кадр, пять кадров тушью (FRAMES), стена огня за планетой, второй залп.
-- В конце корка планеты лопается, внутри белое ядро. Герой выходит из света на камеру, и на каждый удар трости мир вздрагивает (TAPS):
-- пузырь силы, плиты вдавило, всё, что висит, просело. Последний удар роняет всё разом.
-- Всё из Part, MeshPart, Beam и PointLight. Формы считает client/SelkaShapes, время в S.MoonShot, позы в DANCES.moonshot (Dances).
-- Каждый кадр собирается заново из времени t: SKIP и остановка в любой миг ничего не оставляют.
local Lighting = game:GetService("Lighting")

return function(Fx, part, FLOOR)
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local T = require(Shared.SkillShapes).MoonShot
	local Textures = require(Shared.Textures)
	local Shapes = require(script.Parent.SelkaShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	-- чисто белое из неона в игре выгорает и слепит, а в этой сцене белым залит весь экран. Поэтому светлее этого порога красок тут нет
	local TOP = 0.8
	local function hex(s)
		local c = Color3.fromHex(s)
		local l = 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
		return l > TOP and Color3.new(c.R * TOP / l, c.G * TOP / l, c.B * TOP / l) or c
	end
	local sin, cos, abs, max, min, exp, clamp = math.sin, math.cos, math.abs, math.max, math.min, math.exp, math.clamp
	local PI, TAU = math.pi, math.pi * 2
	local NEON, SLATE, BASALT = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Basalt
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local HIDE = CF(0, 1e4, 0)
	local PHONE = Fx.kit.QUALITY < 1
	local LOW = PHONE -- меньше деталей: на телефоне и когда сеток нет, там каждая форма из нескольких брусков
	local ORIGIN = CF(FLOOR)
	local D = { dark = "000000", ink = "120422", sub = "E0C2FF", line = "A24BFF", title = { "FFFFFF", "E0C2FF", "8A2BF0" }, FLASH = 0, dance = "moonshot", from = BLACK, under = true }

	-- планета: куда падает, откуда летит, радиус
	local LAND, FROM, R = V(0, 40, -126), V(0.92, 0.36, -0.12).Unit, 54
	local GOLEM = V(19, 0, -50)
	-- разрыв неба: середина линии и её наклон
	local TEAR = CF(FLOOR + V(-10, 190, -420)) * ANG(0, 0, 0.3)

	local function ss(a, b, t)
		local k = clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	local function ramp(a, b, t)
		return clamp((t - a) / (b - a), 0, 1)
	end
	-- вспышка: мгновенно до 1, потом гаснет за time
	local function pulse(at, time, t)
		return t < at and 0 or max(0, 1 - (t - at) / time) ^ 2
	end
	local function mix(a, b, k)
		return a:Lerp(b, clamp(k, 0, 1))
	end

	-- поворот вокруг любой оси
	local function around(axis, a)
		local b = CFrame.lookAt(Vector3.zero, axis)
		return b * ANG(0, 0, -a) * b:Inverse()
	end

	function D.length()
		return T.real
	end
	D.clock = T.at
	-- сколько сейчас замедления, 0..1: мир темнеет, чёрные полосы сходятся, светится только клинок
	local function dusk(t)
		return max(ss(T.glint + 0.08, T.cut - 0.15, t) * (1 - ss(T.slash - 0.004, T.slash, t)), ss(T.face + 0.15, T.click - 0.2, t) * (t < T.click and 1 or 0))
	end
	function D.bars(real)
		local t = T.at(real)
		return 1 + 0.35 * (t < T.slash and ss(T.glint + 0.08, T.cut - 0.15, t) or t < T.click and 1 - ss(T.slash, T.slash + 0.2, t) + ss(T.face + 0.1, T.click - 0.2, t) or 1 - ss(T.free, T.free + 0.35, t))
	end
	function D.titleAt()
		return 99, 99
	end
	function D.white(real)
		local t = T.at(real)
		-- первый кадр удара белый целиком, взрыв ядра засвечивает, но героя видно
		local v = t >= T.hit and t < T.hit + 0.034 and 1 or 0
		return max(v, 0.1 * pulse(T.burst + 0.05, 0.25, t), 0.05 * pulse(T.free, 0.2, t))
	end

	-- УДАРНЫЕ КАДРЫ: сцена на миг нарисована тушью в два-три цвета, каждый кадр новый рисунок.
	-- a: когда, len: сколько, fg: фигуры и мазки, bg: фон, core: щели земли и ядро, kind: откуда бьют мазки, edge: доля мазков от краёв экрана, long: длина, turn: поворот, crown: корона вокруг планеты
	-- Больше трёх вспышек в секунду нельзя: у части людей это вызывает приступ. Поэтому соседние кадры идут от светлого к тёмному и обратно не чаще
	-- lit: цвет освещённой стороны планеты, sun: сколько её освещено (больше: меньше света), col: столбы, bare: героя не закрашивать (крупный план). bolt, rim: молнии всплеска и их край, gale: ударная волна такой величины
	local FRAMES = {
		{ a = T.slash, len = 0.034, fg = "14041F", bg = "EADBFF", core = "8A2BF0", col = "C3A6F2", kind = "cut", edge = 0.4, long = 0.75, turn = 0.2 },
		{ a = T.slash + 0.034, len = 0.034, fg = "F6ECFF", bg = "0A0216", core = "8A2BF0", col = "3A1470", kind = "cut", edge = 0.5, long = 0.9, turn = 0.7 },
		-- щелчок и всплеск силы: две крупных кадра у ножен, камеру отбрасывает, дальше весь герой. Светлых кадров только два, первый и пятый
		{ a = T.click, len = 0.05, fg = "10031C", bg = "F2E6FF", core = "FFFFFF", col = "C3A6F2", kind = "click", edge = 0.25, long = 1.3, turn = 0.1, bare = true, bolt = "10031C", rim = "B45CFF" },
		{ a = T.click + 0.05, len = 0.05, fg = "FFFFFF", bg = "0A0014", core = "FF2E88", col = "1E0838", kind = "click", edge = 0.3, long = 0.9, turn = 0.9, bare = true, bolt = "FFFFFF", rim = "FF2E88" },
		{ a = T.click + 0.1, len = 0.05, fg = "08000E", bg = "A80E4C", core = "FFD6EE", col = "4E0626", kind = "click", edge = 0.5, long = 0.8, turn = 1.7, bolt = "08000E", rim = "FF8CC4", gale = 0.8 },
		{ a = T.click + 0.15, len = 0.06, fg = "FFFFFF", bg = "06000C", core = "FF2E88", col = "2A0A4A", kind = "click", edge = 0.45, long = 1, turn = 2.3, bolt = "FFFFFF", rim = "FF2E88", gale = 1.2 },
		{ a = T.click + 0.21, len = 0.066, fg = "05000A", bg = "FFFFFF", core = "05000A", col = "B9A4D8", kind = "click", edge = 0.5, long = 1.2, turn = 0.6, bolt = "05000A", rim = "FF2E88", gale = 1.7 },
		{ a = T.click + 0.276, len = 0.05, fg = "0A0014", bg = "5A12C8", core = "FFE0F4", col = "24065A", kind = "click", edge = 0.4, long = 1.6, turn = 1.3, bolt = "0A0014", rim = "FFB0E4", gale = 2.4 },
		{ a = T.click + 0.326, len = 0.034, fg = "FFFFFF", bg = "14002A", core = "FF5CB0", col = "3A1470", kind = "click", edge = 0.35, long = 1.4, turn = 2.9, bolt = "FFFFFF", rim = "D23CFF", gale = 3.2 },
		{ a = T.open, len = 0.05, fg = "000000", bg = "B7A4E6", core = "000000", kind = "tear", edge = 0, long = 1, turn = 0 },
		{ a = T.hit + 0.034, len = 0.05, fg = "000000", bg = "FFFFFF", core = "000000", kind = "hit", edge = 0.35, long = 0.8, turn = 0, crown = 1.02, lit = "FFFFFF", sun = 0.02 },
		{ a = T.hit + 0.084, len = 0.05, fg = "FFFFFF", bg = "000000", core = "FFFFFF", kind = "hit", edge = 0.35, long = 1.1, turn = 0.35, crown = 1.1, lit = "000000", sun = 0.1 },
		{ a = T.hit + 0.134, len = 0.05, fg = "0C0002", bg = "DE1410", core = "FFE9A8", kind = "hit", edge = 0.4, long = 1.4, turn = 0.8, crown = 1.16, lit = "A00A0C", sun = 0.1 },
		{ a = T.hit + 0.184, len = 0.05, fg = "FF5A14", bg = "080002", core = "FFFFFF", kind = "hit", edge = 0.25, long = 1.9, turn = 1.2, crown = 1.25, lit = "FFD27A", sun = 0.1 },
		{ a = T.hit + 0.234, len = 0.046, fg = "7E0C04", bg = "FFF1C0", core = "FFFFFF", kind = "hit", edge = 0.2, long = 2.6, turn = 1.7, crown = 1.4, lit = "FF9A2A", sun = 0.1 },
		{ a = T.again, len = 0.034, fg = "1A0204", bg = "FF9A2E", core = "FFF3C4", kind = "hit", edge = 0.4, long = 2, turn = 2.4, lit = "8E1A06", sun = 0.1 },
		{ a = T.burst, len = 0.05, fg = "000000", bg = "FFFFFF", core = "000000", kind = "hit", edge = 0.3, long = 2.4, turn = 0.5, lit = "FFFFFF", sun = -2, bare = true },
		{ a = T.crush, len = 0.045, fg = "12001F", bg = "EFE2FF", core = "FFFFFF", col = "7A34E0", kind = "click", edge = 0.75, long = 1.3, turn = 0.4, lit = "B79AE8", sun = -0.2, bare = true },
	}
	for i, f in FRAMES do
		f.fg, f.bg, f.core, f.lit, f.col, f.seed, f.bolt, f.rim = hex(f.fg), hex(f.bg), hex(f.core), f.lit and hex(f.lit), hex(f.col or f.fg), i, f.bolt and hex(f.bolt), f.rim and hex(f.rim)
	end
	local function frameAt(t)
		for _, f in FRAMES do
			if t >= f.a - 1e-3 and t < f.a + f.len - 1e-3 then
				return f
			end
		end
		return nil
	end

	---------------------------------------------------------------------------
	-- ДЕКОРАЦИИ. Строятся один раз, сцена их двигает и красит
	local stage, anchor
	local walls, slabs, rocks, columns, golem, plates, stars, shards, motes, boulders, veins = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
	local clickFire, wallFire, spikes = {}, {}, {}
	local cosmos, haze, pull, tail, rays, halo, streaks = {}, {}, {}, {}, {}, {}, {}
	local strokes, echo, flames, sparks, chunks = {}, {}, {}, {}, {}
	local spare, starFire, soot, dust, scars, embers = {}, {}, {}, {}, {}, {}
	local bolts, gales, trail = {}, {}, {}
	local corona, bow, gusts, drafts = {}, {}, {}, {}
	local licks = {}
	local domes, falls, cracks = {}, {}, {}
	local pillar, blast, flood, front2, glare = {}, {}, {}, {}, {}
	local lava, rims
	local lamps = {}
	local sky
	local meshed = false -- декорации собраны из сеток, а не из запасных брусков
	local valley, disc, front, pit, slash, slashcore, wave, crown, glint, line, core, skyUp, skyDown, edges
	local seed

	local function put(size, cf, color, mat, shape)
		local p = part(size, cf, typeof(color) == "Color3" and color or hex(color), 0, shape, mat)
		p.Parent = stage
		if mat == NEON and not shape then
			Fx.soft(p) -- искры и звёзды: капли, а не кубики
		end
		return p
	end
	local function new(name, color, mat)
		return Shapes.new(name, typeof(color) == "Color3" and color or hex(color), mat, stage)
	end

	-- ЛУЧ: Beam между двумя точками, всегда лицом к камере. Мягкий край даёт своя картинка soft_glow
	local SOFT = Textures.id("soft_glow") or ""
	local function fade(a, b, c)
		return NumberSequence.new({ NumberSequenceKeypoint.new(0, a), NumberSequenceKeypoint.new(0.5, b), NumberSequenceKeypoint.new(1, c) })
	end
	local function beam(o)
		local a0, a1, b = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
		a0.Parent, a1.Parent = anchor, anchor
		b.Attachment0, b.Attachment1, b.FaceCamera, b.Segments = a0, a1, true, o.seg or 1
		b.LightEmission, b.LightInfluence, b.Brightness, b.ZOffset = (o.add or 1) * 0.7, 0, 1, o.z or 0
		if o.soft ~= false then
			b.Texture, b.TextureMode, b.TextureLength, b.TextureSpeed = SOFT, Enum.TextureMode.Stretch, 1, 0
		end
		local c0, c1 = hex(o.c0), hex(o.c1 or o.c0)
		b.Color, b.Transparency = ColorSequence.new(c0, c1), o.tr or fade(0, 0, 0)
		b.CurveSize0, b.CurveSize1 = 0, 0
		b.Enabled, b.Parent = false, anchor
		return { b = b, a0 = a0, a1 = a1, c0 = c0, c1 = c1, on = false, soft = o.soft ~= false }
	end
	local function show(o, on)
		-- без картинки мягкое сияние стало бы огромным светящимся квадратом
		on = on and not (o.soft and not Textures.live("soft_glow"))
		if o.on ~= on then
			o.on, o.b.Enabled = on, on
		end
	end
	-- точки в осях сцены (от FLOOR)
	local function lay(o, p0, p1, w0, w1, k)
		if k and k < 0.01 then
			return show(o, false)
		end
		show(o, true)
		o.a0.CFrame, o.a1.CFrame = CF(p0), CF(p1)
		o.b.Width0, o.b.Width1 = w0, w1 or w0
		if k then
			o.b.Brightness = k <= 1 and k or 1 + (k - 1) * 0.25 -- ярче 1 в игре выгорает в белое
		end
	end
	-- круглое сияние: квадратный луч, стоит вертикально
	local function shine(o, at, size, k)
		lay(o, at - V(0, size / 2, 0), at + V(0, size / 2, 0), size, size, k)
	end
	local function lamp(name, color, range)
		local p = put(V(0.2, 0.2, 0.2), HIDE, "000000", SLATE)
		p.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = hex(color), range, 0, false
		l.Parent = p
		lamps[name] = { p = p, l = l }
	end
	local function light(name, at, k, color, range)
		local o = lamps[name]
		o.p.CFrame = CF(FLOOR + at)
		o.l.Brightness, o.l.Enabled = 1.4 * Fx.lux(k / 1.4), k > 0.01
		if color then
			o.l.Color = color
		end
		if range then
			o.l.Range = range
		end
	end

	-- ПЛАМЯ ПО ФАЗАМ. Язык листает десять фаз, двадцать в секунду. Детали общие: отлистал фазу, она свободна для других
	local function snuff(o)
		if o.h then
			o.h:hide()
			spare[o.name] = spare[o.name] or {}
			table.insert(spare[o.name], o.h)
			o.h, o.name = nil, nil
		end
	end
	local function blaze(o, t, tr)
		local name = o.kind .. o.v .. "_" .. (meshed and math.floor(t * 20 + o.beat) % Shapes.FLIP + 1 or 1)
		if o.name ~= name then
			snuff(o)
			local free = spare[name]
			o.h, o.name = free and table.remove(free) or new(name, o.color, NEON), name
		end
		o.h:paint(o.color)
		o.h:alpha(tr or 0)
		return o.h
	end
	-- новый язык: огонь или сила, у каждого своя форма и свой сдвиг по фазе
	local function fire(kind, i, color, o)
		o.kind, o.v, o.beat, o.color = "flame_" .. kind, i % Shapes.FLAMES + 1, i * 3.7, typeof(color) == "Color3" and color or hex(color)
		return o
	end

	local function buildGround(r)
		-- яма под плитами, над ней диск света: он виден только в щелях
		pit = put(V(3, 96, 96), CF(FLOOR - V(0, 6.2, 0)) * ANG(0, 0, PI / 2), "07050C", SLATE, Enum.PartType.Cylinder)
		front = put(V(0.05, 1, 1), HIDE, "FFE3FF", NEON, Enum.PartType.Cylinder)
		disc = put(V(0.05, 1, 1), HIDE, "9A35FF", NEON, Enum.PartType.Cylinder)
		valley = new("valley", "3C3654", SLATE)
		valley:set(ORIGIN)
		for i = 1, Shapes.SLABS do
			local at = Shapes.ground[i]
			local far = V(at.X, 0, at.Z - 3).Magnitude
			slabs[i] = {
				h = new("slab" .. i, mix(hex("4A4358"), hex("352F42"), r:NextNumber()), SLATE), at = at, far = far, tilt = V(r:NextNumber(-1, 1), 0, r:NextNumber(-1, 1)) * 0.012,
				lane = 0.06 + 0.94 * ss(9, 27, abs(at.X - 1)), up = r:NextNumber(0, 0.1), axis = r:NextUnitVector(), ph = r:NextNumber(0, TAU), jump = r:NextNumber(0.55, 1.35),
			}
		end
		-- базальтовые столбы по бокам. Те, что поближе, рассечены взмахом: пень, верхушка и светящийся шов
		for i, at in Shapes.spots do
			if not PHONE or i % 2 == 1 then
				local hue, cut = mix(hex("4A4268"), hex("322C4C"), r:NextNumber()), meshed and Shapes.sliced[i]
				local o = { cf = ORIGIN * CF(at[1], -2, at[2]) * ANG(0, i * 1.7, 0), size = V(at[3], at[4], at[3]), wide = at[3], hue = hue, haze = clamp((V(at[1], 0, at[2]).Magnitude - 45) / 120, 0, 0.8) }
				if cut then
					o.low, o.top, o.seam = new("low" .. i, hue, BASALT), new("top" .. i, hue, BASALT), new("seam" .. i, "FFFFFF", NEON)
					o.at, o.side, o.far = cut.at, at[1] < 0 and -1 or 1, V(at[1], 0, at[2]).Magnitude
					o.down = V(o.side, -0.42, 0).Unit
					o.top:set(o.cf, o.size)
					if not LOW then
						o.puffs = { new("dust" .. i % 3 + 1, "6E5CA8", NEON), new("dust" .. (i + 1) % 3 + 1, "584A8C", NEON) }
					end
				else
					o.low = new("basalt" .. i % 4 + 1, hue, BASALT)
				end
				o.low:set(o.cf, o.size)
				table.insert(columns, o)
			end
		end
		for i = 1, LOW and 16 or 44 do
			-- мелкие камни лежат на плитах, потом поднимаются
			local a, d = i * 2.4 + r:NextNumber(-0.4, 0.4), 4.5 + 30 * (i / 44) ^ 0.7
			local z = r:NextNumber(0.35, 1) * (i % 6 == 0 and 1.9 or 1)
			local x, back = cos(a) * d, sin(a) * d
			if back > 5 and abs(x) < 11 then
				x = (x < 0 and -1 or 1) * (11 + abs(x) * 0.5)
			end
			rocks[i] = {
				h = new("rock" .. i % 5 + 1, mix(hex("5B5468"), hex("3C3648"), r:NextNumber()), SLATE), at = V(x, z * 0.3, back), s = V(z, z, z), up = r:NextNumber(1.6, 8.5),
				wait = r:NextNumber(0, 0.7), spin = r:NextUnitVector() * r:NextNumber(0.4, 1.3), ph = r:NextNumber(0, TAU), rest = ANG(0, a, 0),
			}
		end
	end

	local function buildGolem()
		-- имя камня, место (в ростах), поворот, размер, часть тела. Правая рука голема это +X
		local G = {
			{ "foot", V(-0.55, 0.22, 0.1), 0, 1, "low" }, { "foot", V(0.6, 0.22, -0.05), 0.2, 1, "low" }, { "thigh", V(-0.5, 0.75, 0), 0.1, 1, "low" }, { "thigh", V(0.52, 0.75, 0), -0.1, 1, "low" },
			{ "belly", V(0, 1.28, 0), 0, 1, "body" }, { "chest", V(0, 1.95, 0), 0, 1.05, "body" }, { "pauldron", V(-1.05, 2.3, 0), 0.4, 1, "body" }, { "pauldron", V(1.08, 2.35, 0), -0.5, 1.12, "body" },
			{ "arm", V(-1.3, 1.62, 0.05), 0, 0.95, "armL" }, { "fist", V(-1.36, 0.92, 0.2), 0, 1, "armL" }, { "arm", V(1.36, 1.6, 0.05), 0, 1, "armR" }, { "fist", V(1.42, 0.86, 0.2), 0, 1.12, "armR" },
			{ "skull", V(0, 2.78, 0.12), 0, 0.92, "head" }, { "brow", V(0, 2.98, 0.5), 0, 0.92, "head" }, { "jaw", V(0, 2.52, 0.34), 0, 0.92, "head" },
		}
		for i, g in G do
			golem[i] = { h = new("golem_" .. g[1], i % 2 == 0 and "5A5070" or "4A4260", SLATE), at = g[2], yaw = g[3], s = g[4], of = g[5], spin = Random.new(i):NextUnitVector() }
		end
		-- глаза горят под бровью, на груди трещина с тем же светом
		for _, e in { { V(-0.19, 2.82, 0.5), V(0.17, 0.08, 0.1), "head" }, { V(0.19, 2.82, 0.5), V(0.17, 0.08, 0.1), "head" }, { V(0.06, 2.0, 0.5), V(0.07, 0.42, 0.08), "body" }, { V(-0.08, 1.8, 0.49), V(0.06, 0.26, 0.08), "body" },
			{ V(0.22, 2.12, 0.49), V(0.26, 0.06, 0.08), "body" }, { V(-0.24, 1.98, 0.5), V(0.22, 0.055, 0.08), "body" }, { V(-1.1, 2.35, 0.5), V(0.3, 0.06, 0.08), "body" }, { V(1.12, 2.4, 0.56), V(0.07, 0.34, 0.08), "body" },
			{ V(1.4, 0.9, 0.66), V(0.3, 0.06, 0.08), "armR" }, { V(-1.34, 0.96, 0.62), V(0.06, 0.28, 0.08), "armL" }, { V(1.36, 1.7, 0.32), V(0.06, 0.4, 0.06), "armR" }, { V(-1.3, 1.7, 0.32), V(0.06, 0.34, 0.06), "armL" } } do
			table.insert(golem, { p = put(V(1, 1, 1), HIDE, "C98AFF", NEON), at = e[1], size = e[2], of = e[3], yaw = 0, s = 1, spin = V(1, 0, 0) })
		end
	end

	local function buildSky(r)
		-- закрытая чёрная коробка. На передней стене космос, перед ним две чёрные половины неба
		-- бока и верх дальше передней стены: иначе край туманности упирается в них и виден срезом
		for _, d in { V(900, 0, 0), V(-900, 0, 0), V(0, 0, 500), V(0, 0, -500), V(0, 900, 0) } do
			local size = d.X ~= 0 and V(4, 1840, 1010) or d.Y ~= 0 and V(1810, 4, 1010) or V(1810, 1840, 4)
			local wall = put(size, CF(FLOOR + d), "000000", NEON)
			Fx.hard(wall)
			table.insert(walls, wall)
		end
		skyUp, skyDown = { new("up1", "000000", NEON), new("up2", "000000", NEON) }, { new("down1", "000000", NEON), new("down2", "000000", NEON) }
		local function soft(h)
			h:alpha(0.35)
			return h
		end
		-- [1] белая кромка, [2] фиолетовый ореол за ней, без сеток его нет
		edges = { up = { new("edgeup", "FFFFFF", NEON) }, down = { new("edgedown", "FFFFFF", NEON) } }
		if meshed then
			edges.up[2], edges.down[2] = soft(new("burnup", "7A2CFF", NEON)), soft(new("burndown", "7A2CFF", NEON))
		end
		line = put(V(1, 1, 1), HIDE, "FFFFFF", NEON)
		if meshed then
			sky = { new("nebula", "000000", NEON), new("nebulared", "000000", NEON) }
			for i, h in sky do
				h:set(CF(FLOOR + V(0, 190, -458 + i * 2)) * ANG(0, 0, 0.3))
				h:hide()
			end
		end
		-- туманность: широкие мягкие полосы, изогнутые вдоль разрыва. x вдоль линии, y поперёк, ширина, длина, изгиб, цвет, сила
		local N = {
			-- основа
			{ 0, 40, 700, 1700, 0, "16227A", 0.7 }, { 160, -200, 520, 1400, 0.1, "24106A", 0.75 }, { -200, 250, 480, 1300, -0.1, "121E66", 0.7 },
			-- облака: длина почти как ширина
			{ -250, 10, 300, 420, 0.2, "2D5CFF", 0.62 }, { -90, 40, 260, 380, -0.3, "5A2CF0", 0.8 }, { 60, 12, 240, 340, 0.3, "A62CF0", 0.85 }, { 190, 60, 260, 360, -0.2, "FF3FB0", 0.72 }, { 330, 10, 280, 420, 0.2, "7A2CE8", 0.7 },
			{ -10, 110, 220, 420, 0.3, "3050E8", 0.6 }, { 250, 170, 260, 400, -0.2, "5A2CD8", 0.6 }, { -380, 90, 300, 420, 0.1, "3A2CC8", 0.6 }, { 90, -90, 230, 420, 0.2, "8A24C8", 0.55 },
			-- яркая нить вдоль разрыва
			{ -120, 30, 90, 560, 0.24, "7FA0FF", 0.75 }, { 110, 34, 100, 480, -0.26, "FF8AE0", 0.85 }, { 20, 26, 40, 620, 0.2, "FFE2FA", 0.7 }, { 240, 44, 44, 320, -0.2, "FFD0F0", 0.65 }, { -300, 40, 110, 420, 0.3, "4F7BFF", 0.6 },
		}
		for i, n in N do
			-- облака рисует сетка nebula, лучи добавляют только яркие нити. Без сеток вся туманность из лучей
			if (i > 12 or not meshed) and (not LOW or i <= 8 or i == 13 or i == 14) then
				local b = beam({ c0 = n[6], tr = fade(1, 0.25, 1), seg = LOW and 8 or 16, z = 0 })
				local at = CF(0, 190, -452 - i * 0.6) * ANG(0, 0, 0.3) * CF(n[1], n[2], 0) * ANG(0, 0, n[5] * 0.6)
				b.a0.CFrame, b.a1.CFrame = at * CF(-n[4] / 2, 0, 0) * ANG(0, 0, n[5]), at * CF(n[4] / 2, 0, 0) * ANG(0, 0, -n[5])
				b.b.CurveSize0, b.b.CurveSize1 = n[4] * 0.36, n[4] * 0.36
				b.b.Width0, b.b.Width1 = n[3] * (i > 3 and i < 13 and 1.15 or 0.7), n[3] * (i > 3 and i < 13 and 1.5 or 1)
				b.k = n[7] * (meshed and 0.7 or 1.35)
				table.insert(cosmos, b)
			end
		end
		-- тёмная пыль поперёк туманности: без неё космос похож на туман
		for i, n in { { 60, 26, 34, 620, 0.24 }, { -190, 44, 40, 520, 0.3 }, { 200, 96, 46, 460, -0.2 }, { -40, -40, 30, 560, 0.16 }, { 300, 0, 36, 380, 0.28 } } do
			if not LOW or i < 4 then
				local b = beam({ c0 = "070316", tr = fade(1, 0.2, 1), seg = LOW and 6 or 12, add = 0 })
				local at = CF(0, 190, -446) * ANG(0, 0, 0.3) * CF(n[1], n[2], 0) * ANG(0, 0, n[5] * 0.5)
				b.a0.CFrame, b.a1.CFrame = at * CF(-n[4] / 2, 0, 0) * ANG(0, 0, n[5]), at * CF(n[4] / 2, 0, 0) * ANG(0, 0, -n[5])
				b.b.CurveSize0, b.b.CurveSize1, b.b.Width0, b.b.Width1 = n[4] * 0.36, n[4] * 0.36, n[3], n[3] * 0.6
				b.dust = true
				table.insert(cosmos, b)
			end
		end
		for i = 1, LOW and 46 or 150 do
			local x, y = r:NextNumber(-560, 560), r:NextNumber(-170, 330)
			local z = r:NextNumber(0.8, 1.9) * (i % 11 == 0 and 2 or 1)
			-- гуще вдоль линии разрыва
			if i % 2 == 0 then
				y = r:NextNumber(-1, 1) * r:NextNumber(0, 110)
			end
			local at = CF(FLOOR + V(0, 190, -444)) * ANG(0, 0, 0.3) * CF(x, y, 0)
			stars[i] = { p = put(V(z, z, z), HIDE, i % 5 == 0 and "FFC7F2" or i % 3 == 0 and "A9C4FF" or "FFFFFF", NEON), cf = CF(at.Position) * ANG(0.7, 0.5, 0.78), z = z, ph = r:NextNumber(0, TAU) }
		end
		-- слабое свечение у горизонта: на нём читаются чёрные столбы
		for _, o in { { V(-420, 6, 300), V(420, 6, 300), 130, "4A2A86", 0.75 }, { V(-420, 4, 290), V(420, 4, 290), 54, "7A4AC8", 0.6 }, { V(-430, 6, -330), V(430, 6, -330), 120, "4A2A86", 0.4 }, { V(-430, 4, -320), V(430, 4, -320), 46, "7A4AC8", 0.32 } } do
			local b = beam({ c0 = o[4], tr = fade(0.4, 0, 0.4) })
			b.p0, b.p1, b.w, b.k = o[1], o[2], o[3], o[5]
			table.insert(haze, b)
		end
		for i = 1, LOW and 8 or 22 do
			shards[i] = {
				h = new("shard" .. i % 3 + 1, "05020C", NEON), x = r:NextNumber(-330, 330), v = V(r:NextNumber(-60, 60), (i % 2 * 2 - 1) * r:NextNumber(60, 210), r:NextNumber(40, 150)),
				s = r:NextNumber(12, 44), spin = r:NextUnitVector() * r:NextNumber(0.6, 2.2), wait = r:NextNumber(0, 0.18),
			}
		end
	end

	local function buildPlanet(r)
		core = put(V(1, 1, 1), HIDE, "FF7A1E", NEON, Enum.PartType.Ball)
		if meshed then
			-- лава под коркой с пятнами жара и раскалённые стенки щелей
			lava, rims = new("planetlava", "FFFFFF", NEON), new("planetrim", "FFFFFF", NEON)
		end
		for i, d in Shapes.planet do
			plates[i] = { h = new("plate" .. i, mix(hex("4A3230"), hex("2C1D22"), r:NextNumber()), SLATE), d = d, fly = r:NextNumber(0.42, 0.95), axis = r:NextUnitVector(), turn = r:NextNumber(0.25, 0.7), wait = r:NextNumber(0, 0.05) }
			plates[i].dark = plates[i].h.color
			-- раскалённая изнанка: видна, когда корка лопнула
			plates[i].hot = not LOW and new("plate" .. i, "FFB45A", NEON) or nil
		end
		-- хвост: три ровных слоя и тонкие струи вокруг, все строго назад
		for i, o in { { 3.0, 15, "C8240C", 1.3 }, { 2.1, 11, "FF5A14", 1.15 }, { 1.05, 7, "FFCF80", 1.25 } } do
			local b = beam({ c0 = o[3], tr = fade(0, 0, 0) })
			-- половина мягкой картинки: у планеты самое яркое место, к концу ноль
			b.b.TextureLength = 0.5
			b.w, b.len, b.k, b.side = o[1], o[2], o[4], Vector3.zero
			tail[i] = b
		end
		local x = FROM:Cross(V(0, 1, 0)).Unit
		local y = x:Cross(FROM)
		for i = 1, LOW and 5 or 11 do
			local a = i / (LOW and 5 or 11) * TAU + 0.3
			local b = beam({ c0 = i % 2 == 0 and "FFD08A" or "FF8A3A", c1 = "C8200A", tr = fade(0.1, 0.4, 1), soft = false })
			b.w, b.len, b.k, b.side = r:NextNumber(0.03, 0.07), r:NextNumber(5, 10), 1, (x * cos(a) + y * sin(a)) * 0.93
			table.insert(tail, b)
		end
		-- тёмный дым между струями: огонь рядом с ним ярче
		for i = 1, LOW and 3 or 7 do
			local a = i / (LOW and 3 or 7) * TAU + 0.9
			local b = beam({ c0 = "3A0E12", c1 = "12060E", tr = fade(1, 0.25, 1), add = 0 })
			b.w, b.len, b.k, b.side, b.smoke = r:NextNumber(0.22, 0.42), r:NextNumber(9, 13), 1, (x * cos(a) + y * sin(a)) * r:NextNumber(0.98, 1.2), true
			table.insert(tail, b)
		end
		-- языки пламени срываются с края и уходят назад вдоль полёта. Каждый рождается с нулевого размера и в ноль уходит: поток без рывков
		local n = not meshed and 8 or LOW and 12 or 24
		for i = 1, n do
			local row = i % 3 -- 0 снаружи, 2 у самой корки
			flames[i] = {
				a = i / n * TAU * 5 + r:NextNumber(-0.2, 0.2), ring = ({ [0] = 0.86, 0.76, 0.62 })[row] + r:NextNumber(-0.04, 0.04),
				len = ({ [0] = 3.4, 2.5, 1.6 })[row] * r:NextNumber(0.8, 1.2), w = ({ [0] = 1.05, 1.1, 0.95 })[row] * r:NextNumber(0.8, 1.15), rate = r:NextNumber(1.05, 1.5), ph = i * 0.618,
			}
			fire("f", i, ({ [0] = i % 2 == 0 and "B8200E" or "E8380E", "FF7A1C", "FFC866" })[row], flames[i])
		end
		-- клочья огня оторвались и несутся назад
		for i = 1, not meshed and 5 or LOW and 8 or 20 do
			licks[i] = { h = new("lick" .. i % 3 + 1, ({ [0] = "FFE0A0", "FF9A3A", "FF5A1C", "D8300E" })[i % 4], NEON), a = i * 2.4 + 0.4, ring = r:NextNumber(0.35, 1.12), len = r:NextNumber(1.8, 3.6), w = r:NextNumber(1.6, 3), rate = r:NextNumber(0.75, 1.15), ph = i * 0.618 }
		end
		-- корона: огонь рождается у носа, обтекает планету с двух сторон и срывается назад
		local m = not meshed and 6 or LOW and 10 or 22
		for i = 1, m do
			corona[i] = { side = i % 2 * 2 - 1, ph = i * 0.618, rate = r:NextNumber(1.15, 1.6), far = r:NextNumber(0.98, 1.05), w = r:NextNumber(0.34, 0.55), len = r:NextNumber(0.6, 1.05), lift = r:NextNumber(-0.05, 0.2) }
			fire("f", i, ({ [0] = "FFE6A8", "FF9A34", "FF5A18" })[i % 3], corona[i])
		end
		-- серп сжатого воздуха перед носом: четыре рисунка сменяют друг друга
		for v = 1, meshed and 4 or 1 do
			bow[v] = new("crescent" .. v, meshed and "FFFFFF" or "FFA04A", NEON)
		end
		for i = 1, LOW and 8 or 26 do
			sparks[i] = { p = put(V(1, 1, 1), HIDE, i % 3 == 0 and "FFE6B0" or "FF9A3A", NEON), a = i * 2.4, ring = r:NextNumber(0.75, 1.5), rate = r:NextNumber(0.7, 1.2), ph = i * 0.618, z = r:NextNumber(0.03, 0.07) }
		end
		-- обломки летят рядом тем же строем, строго по той же прямой
		for i = 1, LOW and 3 or 9 do
			chunks[i] = {
				h = new("rock" .. i % 5 + 1, "4A2C28", SLATE), a = i * 2.4 + 0.5, ring = r:NextNumber(1.25, 2.1), back = r:NextNumber(-0.4, 2.6), z = r:NextNumber(0.07, 0.17), spin = r:NextUnitVector() * r:NextNumber(1, 2.5),
				b = beam({ c0 = "FFA04A", c1 = "C8200A", tr = fade(0.15, 0.5, 1), soft = false }),
			}
		end
		-- ВОЛНЫ ВЕТРА: мягкое кольцо из четырёх лучей и рваные пряди в нём
		for i = 1, LOW and 4 or 8 do
			-- сжатый воздух: светлая кромка и сразу за ней тёмная. Обе широкие и мягкие
			local o = { arc = {}, dusk = {} }
			for k = 1, 2 do
				o.arc[k] = beam({ c0 = "FFD9CC", tr = fade(0.35, 0, 0.35), seg = LOW and 10 or 18 })
				o.dusk[k] = beam({ c0 = "0A0208", tr = fade(0.6, 0.45, 0.6), seg = LOW and 10 or 18, add = 0 })
			end
			if meshed then
				o.h = new("gust" .. i % 3 + 1, "FFE4D8", NEON)
			end
			gusts[i] = o
		end
		-- те же волны доходят до земли: широкие мягкие полосы ветра проносятся мимо героя
		for i = 1, LOW and 4 or 9 do
			drafts[i] = { b = beam({ c0 = i % 2 == 0 and "FFE2D2" or "D9C2FF", tr = fade(1, 0.3, 1), seg = 6 }), z = -26 + i * (LOW and 8 or 3.8), y = r:NextNumber(0.6, 5.5), w = r:NextNumber(0.7, 1.9), len = r:NextNumber(12, 24), late = r:NextNumber(0, 0.12), bend = r:NextNumber(-2, 2) }
		end
		halo[1] = beam({ c0 = "FF6A1E", tr = fade(0, 0, 0) })
		halo[2] = beam({ c0 = "FFF0D0", tr = fade(0, 0, 0) })
		halo[3] = beam({ c0 = "FFFFFF", tr = fade(0, 0, 0) })
		halo[4] = beam({ c0 = "FFB45A", tr = fade(0, 0, 0) })
		-- лучи белого ядра
		local m = LOW and 12 or 28
		for i = 1, m do
			-- через один: широкий мягкий и тонкий резкий
			local wide = i % 2 == 0
			local b = beam({ c0 = "FFF6DC", c1 = wide and "FF9A3A" or "FFE0A0", tr = wide and fade(0.35, 0.6, 1) or fade(0, 0.25, 1), soft = false, z = 2 })
			b.a, b.w, b.len, b.spin = i / m * TAU + r:NextNumber(-0.09, 0.09), wide and r:NextNumber(0.5, 0.95) or r:NextNumber(0.07, 0.2), r:NextNumber(3.4, 5.6), (i % 4 < 2 and 1 or -1) * r:NextNumber(0.03, 0.09)
			rays[i] = b
		end
	end

	local function buildFire(r)
		-- СИЛА ЗА СПИНОЙ после щелчка: от тёмно-фиолетовых сзади до почти белых у корня
		local n = not meshed and 18 or LOW and 27 or 39
		for i = 1, n do
			local k = i / n
			local row = i % 3 -- 0 дальний, 1 средний, 2 ближний
			local a = r:NextNumber(-1, 1)
			clickFire[i] = {
				x = a * (row == 0 and 21 or row == 1 and 15 or 9), z = ({ [0] = 15, 9.5, 5.5 })[row] + r:NextNumber(-1.5, 1.5) + a * a * 3,
				s = ({ [0] = 44, 29, 13 })[row] * r:NextNumber(0.6, 1.15) * (1 - 0.35 * abs(a)), slim = 0.85, lean = -a * 0.42, yaw = r:NextNumber(-0.5, 0.5), wait = r:NextNumber(0, 0.05) + (row == 0 and 0.03 or 0), ph = k * 9,
			}
			fire("a", i, mix(hex(({ [0] = "4A1CE0", "8A2CFF", "FF8AE8" })[row]), hex(({ [0] = "6A2CFF", "C04CFF", "FFD0F6" })[row]), r:NextNumber()), clickFire[i])
		end
		-- СТЕНА ОГНЯ за планетой: три ряда и второй залп выше первого
		for wave = 1, 2 do
			local m = not meshed and (wave == 1 and 18 or 9) or LOW and (wave == 1 and 27 or 15) or (wave == 1 and 45 or 27)
			for i = 1, m do
				local row = i % 3
				local a = ((i // 3) + 0.5 + r:NextNumber(-0.35, 0.35)) / (m // 3) * 2 - 1
				table.insert(wallFire, fire("f", i, ({ [0] = "E8380C", "FF8C1E", "FFE9A0" })[row], {
					wave = wave, row = row,
					x = LAND.X + a * ({ [0] = 175, 150, 125 })[row], z = ({ [0] = -205, -182, -164 })[row] + r:NextNumber(-7, 7) + a * a * 46,
					s = ({ [0] = 250, 178, 104 })[row] * r:NextNumber(0.72, 1.12) * (wave == 2 and 1.2 or 1) * (1 - 0.35 * a * a), lean = -a * 0.5, yaw = r:NextNumber(-0.4, 0.4),
					wait = abs(a) * 0.06 + r:NextNumber(0, 0.03), ph = r:NextNumber(0, TAU),
				}))
			end
		end
		-- ЗВЕЗДА ОГНЯ: в миг взрыва языки бьют из-за планеты во все стороны и втягиваются
		local m = not meshed and 5 or LOW and 9 or 19
		for wave = 1, 2 do
			for i = 1, m do
				local a = -0.35 + (i - 0.5 + r:NextNumber(-0.3, 0.3)) / m * (PI + 0.7)
				table.insert(starFire, fire("f", i, i % 2 == 0 and "FFFAE0" or i % 3 == 0 and "FFC24A" or "FFE48A", {
					wave = wave, d = V(cos(a), sin(a), 0), s = R * r:NextNumber(1.25, 2.1) * (i % 3 == 0 and 1.6 or 1), z = -R * (0.35 + 0.12 * (i % 3)), wait = r:NextNumber(0, 0.03), w = r:NextNumber(0.9, 1.3),
				}))
			end
		end
		-- ДЫМ: чёрные клубы с огненным подбоем катятся от места удара в стороны и вверх
		for i = 1, not meshed and 5 or LOW and 9 or 26 do
			local a = (i % 2 * 2 - 1) * (0.5 + 1.25 * r:NextNumber() ^ 0.8) -- 0 к камере, больше: вбок и назад
			local far = V(sin(a), 0, cos(a))
			soot[i] = {
				h = new("soot" .. i % 3 + 1, "FFFFFF", NEON), at = V(LAND.X, 0, LAND.Z) + far * r:NextNumber(34, 46), v = far * r:NextNumber(40, 150) + V(0, r:NextNumber(4, 34), 0), s = r:NextNumber(5, 12) * (0.6 + 0.6 * abs(sin(a))),
				wave = i % 3 == 0 and 2 or 1, wait = r:NextNumber(0, 0.12), spin = r:NextNumber(-0.7, 0.7), turn = r:NextNumber(-0.5, 0.5),
			}
		end
		-- пыль у ног героя: от взмаха и от щелчка
		for i = 1, not meshed and 4 or LOW and 8 or 18 do
			local a = i * 2.4 + r:NextNumber(-0.3, 0.3)
			dust[i] = { h = new("dust" .. i % 3 + 1, "5E4E9C", NEON), d = V(cos(a), 0, sin(a)), far = r:NextNumber(5, 15), s = r:NextNumber(0.35, 0.95), wave = i % 2 + 1, wait = r:NextNumber(0, 0.05), spin = r:NextNumber(-2, 2) }
		end
		-- шрамы света на земле: их оставил взмах, на щелчке они вспыхивают ещё раз
		for i = 1, LOW and 4 or 9 do
			local a = i / (LOW and 4 or 9) * TAU + r:NextNumber(-0.2, 0.2)
			scars[i] = { h = new("vein" .. i % 4 + 1, "C77BFF", NEON), at = CF(FLOOR + V(0, 0.13, 0)) * ANG(0, a, 0) * CF(0, 0, -2.4), len = r:NextNumber(8, 17), w = r:NextNumber(4, 7), wait = r:NextNumber(0, 0.05) }
		end
		-- ИСКРЫ в воздухе: сперва фиолетовые пылинки, потом рыжие угли, после взрыва летят мимо камеры
		for i = 1, LOW and 18 or 60 do
			embers[i] = { p = put(V(0.1, 0.1, 0.1), HIDE, "FFFFFF", NEON), x = r:NextNumber(-1, 1), y = r:NextNumber(), z = r:NextNumber(-1, 1), s = r:NextNumber(0.05, 0.13), ph = r:NextNumber(0, TAU), go = r:NextNumber(0.6, 1.4) }
		end
		-- тушь ударных кадров: мазки кистью, на каждый кадр ложатся заново
		for i = 1, LOW and 14 or 34 do
			spikes[i] = new("brush" .. i % 4 + 1, "000000", NEON)
		end
		crown = new("crown", "000000", NEON)
		-- горящие глыбы летят от удара мимо камеры
		for i = 1, LOW and 9 or 27 do
			local a = (i / (LOW and 9 or 27) * 2 - 1)
			local s = r:NextNumber(2.4, 6) * (i % 5 == 0 and 1.6 or 1)
			boulders[i] = {
				h = new("rock" .. i % 5 + 1, "2A1512", SLATE), hot = new("rock" .. i % 5 + 1, "FF7A1E", NEON), s = i % 9 == 4 and s * 1.7 or s, at = V(LAND.X + a * 60, r:NextNumber(2, 26), -84 + r:NextNumber(-12, 8)),
				v = V(a * r:NextNumber(40, 120) + (a < 0 and -14 or 14), r:NextNumber(38, 88), r:NextNumber(70, 165)), wave = i % 3 == 0 and 2 or 1, wait = r:NextNumber(0, 0.12), spin = r:NextUnitVector() * r:NextNumber(3, 8),
				b = beam({ c0 = "FFB04A", c1 = "C81E08", tr = fade(0.05, 0.4, 1), soft = false }),
			}
		end
		-- трещины лавы бегут от планеты к герою
		for i = 1, LOW and 7 or 15 do
			local a = i / (LOW and 7 or 15) * 2 - 1
			local base = V(LAND.X + a * 40, 0, -84 - 10 * (1 - a * a))
			veins[i] = { h = new("vein" .. i % 4 + 1, "FF6A14", NEON), at = CF(FLOOR + base + V(0, 0.12, 0)) * ANG(0, PI + a * 0.95 + r:NextNumber(-0.1, 0.1), 0), len = r:NextNumber(48, 82) * (1 - 0.2 * abs(a)), w = r:NextNumber(26, 46), wait = r:NextNumber(0, 0.1) + (i % 3 == 0 and 0.28 or 0) }
		end
	end

	-- ТОЛЧКИ ГРАВИТАЦИИ и всё, чем взрыв стал больше
	local function buildForce(r)
		-- пузырь: светлая кромка, мягкий ореол и тёмная полоса за ней, полукругом от земли до земли
		local function bubble(core, glow, dark)
			local seg = LOW and 10 or 20
			return { beam({ c0 = glow, tr = fade(0.3, 0, 0.3), seg = seg }), beam({ c0 = core, tr = fade(0.2, 0, 0.2), seg = seg, z = 0.2 }), beam({ c0 = dark, tr = fade(0.4, 0.25, 0.4), seg = seg, add = 0, z = -0.2 }) }
		end
		for i = 1, 2 do
			domes[i] = bubble("F0DCFF", "8A2CFF", "3C0E9A")
		end
		front2[1] = bubble("FFF6DC", "FF9A3A", "2A0806")
		-- тяжесть падает сверху: широкие мягкие полосы
		for i = 1, LOW and 6 or 14 do
			local a = i * 2.4
			falls[i] = { b = beam({ c0 = i % 2 == 0 and "9A4BFF" or "4A18B8", tr = fade(1, 0.25, 0.6), add = i % 2 == 0 and 1 or 0.2 }), at = V(cos(a), 0, sin(a) * 0.8) * r:NextNumber(5, 19), w = r:NextNumber(1.2, 3), len = r:NextNumber(9, 18), wait = r:NextNumber(0, 0.07) }
		end
		for i = 1, LOW and 4 or 9 do
			cracks[i] = { h = new("vein" .. i % 4 + 1, "C77BFF", NEON), a = i / (LOW and 4 or 9) * TAU + r:NextNumber(-0.25, 0.25), len = r:NextNumber(9, 17), w = r:NextNumber(1.7, 3.2) }
		end
		-- СТОЛБ СВЕТА из места удара до самого верха неба
		for i, o in { { 190, "9E1A08", 0.75 }, { 112, "FF6A1E", 0.95 }, { 50, "FFD890", 1.2 } } do
			pillar[i] = beam({ c0 = o[2], tr = fade(0, 0.1, 0.5) })
			pillar[i].w, pillar[i].k = o[1], o[3]
		end
		-- зарево: взрыв красит всё небо, а не только место удара
		glare[1], glare[2] = beam({ c0 = "FF4A12" }), beam({ c0 = "FFB054" })
		-- ОГНЕННЫЕ КЛУБЫ: 0 стелются по земле в стороны, 1 встают шапкой над планетой, 2 катятся по бокам
		for i = 1, not meshed and 5 or LOW and 10 or 32 do
			local row, side = i % 3, i % 2 * 2 - 1
			local far = r:NextNumber()
			blast[i] = {
				h = new("blast" .. i % 3 + 1, "FFFFFF", NEON), wave = i % 4 == 0 and 2 or 1, wait = r:NextNumber(0, 0.05) + 0.06 * far, spin = -side * r:NextNumber(0.3, 1), turn = r:NextNumber(0, TAU),
				at = LAND + ({ [0] = V(side * 40, -34, 16), V(side * 12, 34, -34), V(side * 46, r:NextNumber(-22, 14), -14) })[row] + V(0, 0, r:NextNumber(-12, 8)),
				v = ({ [0] = V(side * (70 + 190 * far), r:NextNumber(4, 20), 22), V(side * (20 + 170 * far), 150 - 70 * far, 0), V(side * (60 + 170 * far), 30 + 60 * r:NextNumber(), 10) })[row],
				s = ({ [0] = 28, 46, 38 })[row] * r:NextNumber(0.75, 1.25),
			}
		end
		-- ОГНЕННЫЙ ВАЛ: катится от планеты по земле и обтекает героя с двух сторон
		local m = not meshed and 6 or LOW and 12 or 30
		for i = 1, m do
			local a = ((i - 0.5) / m * 2 - 1)
			flood[i] = { x = a * 64 + r:NextNumber(-2, 2), wait = r:NextNumber(0, 0.14) + 0.04 * abs(a), s = r:NextNumber(13, 22) * (0.8 + 0.7 * abs(a)), w = r:NextNumber(0.9, 1.4), lean = r:NextNumber(0.45, 0.8) }
			fire("f", i, ({ [0] = "FFD27A", "FF7A1C", "E8380E" })[i % 3], flood[i])
		end
	end

	local function buildHero(r)
		-- взмах: 14 стадий одного мазка, в каждой три слоя. Без сеток одна простая дуга
		if meshed then
			for i = 1, Shapes.STROKE do
				strokes[i] = { new("stroke_d" .. i, "3A0A9E", NEON), new("stroke_m" .. i, "8A2CFF", NEON), new("stroke_e" .. i, "F6E6FF", NEON) }
				if not PHONE and i % 2 == 0 then
					echo[i / 2] = new("stroke_m" .. i, "D25CFF", NEON)
				end
			end
		else
			slash, slashcore = new("slash", "5E10DC", NEON), new("slashcore", "E2BCFF", NEON)
		end
		wave = new("slashcore", "E8CCFF", NEON)
		-- всплеск: молнии (сердцевина и светящийся край) и две ударные волны
		for i = 1, LOW and 9 or 20 do
			local v = i % Shapes.BOLTS + 1
			bolts[i] = { h = new("bolt" .. v, "0A0014", NEON), rim = new("rim" .. v, "FF4FB4", NEON) }
		end
		for i = 1, 2 do
			gales[i] = new("gale" .. i, "FFFFFF", NEON)
		end
		-- след клинка в замедленном взмахе: белая нить за кончиком и две светящиеся полосы там, где прошло лезвие
		for i = 1, PHONE and 14 or 30 do
			trail[i] = { thin = beam({ c0 = "FFFFFF", soft = false, z = 0.4 }), edge = beam({ c0 = "D9A6FF", soft = false }), wide = beam({ c0 = "7A24F0", soft = false }) }
			for _, b in trail[i] do
				b.b.FaceCamera = false
			end
			trail[i].thin.b.FaceCamera = true
		end
		glint = new("glint", "FFFFFF", NEON)
		for i = 1, LOW and 8 or 18 do
			-- сила стягивается к рукояти: запятые закручиваются внутрь, каждая в своей плоскости
			pull[i] = {
				h = new("wisp" .. i % 3 + 1, i % 3 == 0 and "FFC2F4" or i % 3 == 1 and "B45CFF" or "8A4BFF", NEON), a = i * 2.4, far = r:NextNumber(4.5, 9), wait = (i - 1) / (LOW and 8 or 18) * 0.42,
				tilt = ANG(PI / 2 + r:NextNumber(-0.5, 0.5), 0, 0) * ANG(0, r:NextNumber(-0.45, 0.45), 0), turn = r:NextNumber(2.6, 4),
			}
		end
		for i = 1, LOW and 8 or 26 do
			local z = r:NextNumber(0.06, 0.16)
			motes[i] = { p = put(V(z, z, z), HIDE, i % 3 == 0 and "FFC2F4" or "B45CFF", NEON), a = i * 2.4, y = r:NextNumber(-0.3, 1), far = r:NextNumber(3, 9), wait = r:NextNumber(0, 0.45), z = z }
		end
		streaks.hilt = beam({ c0 = "A24BFF", z = 1.5 })
		streaks.back = beam({ c0 = "C04BFF" })
		streaks.back2 = beam({ c0 = "FF6AD0" })
		streaks.edge = beam({ c0 = "C99BFF", c1 = "FFFFFF", tr = fade(0.6, 0.1, 0), z = 0.6 })
		streaks.sheen = beam({ c0 = "FFFFFF", z = 0.8 })
		streaks.tip = beam({ c0 = "FFFFFF", z = 1 })
		streaks.head = beam({ c0 = "FFFFFF" })
		streaks.star = beam({ c0 = "FFFFFF" })
		streaks.star2 = beam({ c0 = "FFB07A" })
		streaks.starW = beam({ c0 = "FFFFFF", tr = fade(1, 0, 1) })
	end

	function D.build(folder)
		stage, meshed, sky, slash, slashcore = folder, Shapes.ready, nil, nil, nil
		LOW = PHONE or not meshed
		for _, list in { walls, slabs, rocks, columns, golem, plates, stars, shards, motes, boulders, veins, clickFire, wallFire, spikes, corona, bow, licks, gusts, drafts, cosmos, haze, pull, tail, rays, halo, streaks, lamps, strokes, echo, flames, sparks, chunks, spare, starFire, soot, dust, scars, embers, bolts, gales, trail, domes, falls, cracks, pillar, blast, flood, front2, glare } do
			table.clear(list)
		end
		seed = Random.new(41)
		anchor = put(V(1, 1, 1), ORIGIN, "000000", SLATE)
		anchor.Transparency = 1
		buildGround(seed)
		buildGolem()
		buildSky(seed)
		buildPlanet(seed)
		buildFire(seed)
		buildHero(seed)
		buildForce(seed)
		lamp("key", "D9CCFF", 30)
		lamp("rim", "8A4BFF", 30)
		lamp("power", "A24BFF", 30)
		lamp("sky", "8F6BFF", 60)
		lamp("golem", "9A6BFF", 40)
		lamp("fire", "FF7A2A", 60)
		lamp("fire2", "FF5A1A", 60)
		return {}
	end

	---------------------------------------------------------------------------
	-- ПЛАНЕТА В ПОЛЁТЕ. Далёкое рисуем ближе и меньше: с камеры это одно и то же, а деталь не улетает за край мира
	local FAR = 385
	local function near(eye, p)
		local d = p - eye
		local m = d.Magnitude
		local k = m > FAR and FAR / m or 1
		return eye + d * k, k
	end
	-- где планета и какой она величины. Прямая одна, скорость только растёт, на экране она растёт всё быстрее. В T.hit встаёт намертво
	local function flight(t)
		local u = clamp((t - T.star) / (T.hit - T.star), 0, 1)
		return LAND + FROM * 228 * (1 - u ^ 1.5), R * exp(2.3 * (u - 1))
	end

	-- ВОЛНЫ ВЕТРА: планета проламывает воздух толчками. Чем она быстрее, тем чаще и сильнее. at: когда толчок, k: сила
	local GUSTS = {}
	do
		local at = T.star + 0.62
		while at < T.dark - 0.05 do
			local u = (at - T.star) / (T.dark - T.star)
			table.insert(GUSTS, { at = at, k = 0.25 + 0.75 * u ^ 1.6 })
			at += 0.5 - 0.35 * u ^ 0.8
		end
	end
	-- насколько сильно дует сейчас, 0..1.3: каждый толчок мягко нарастает и отпускает. late: на сколько позже волна дошла
	local function blow(t, late)
		local sum = 0
		for _, g in GUSTS do
			local u = t - g.at - (late or 0)
			if u > 0 and u < 1.4 then
				sum += g.k * (1 - exp(-u * 16)) * exp(-u * 5.2) * 1.5
			end
		end
		return sum * (1 - ss(T.dark + 0.1, T.dark + 0.4, t))
	end

	-- ТОЛЧКИ ГРАВИТАЦИИ: каждый удар трости. at: когда, p: куда, k: сила
	local TAPS = {}
	for _, c in T.cane do
		if c[5] > 0 then
			table.insert(TAPS, { at = c[2], p = V(c[3], 0, c[4]), k = c[5] })
		end
	end
	-- как сильно давит сейчас: удар приходит сразу, потом упруго отпускает (чуть уходит в минус). p: где, волна бежит от трости
	local function press(t, p)
		local sum = 0
		for _, o in TAPS do
			local u = t - o.at - (p and (p - o.p).Magnitude / 150 or 0)
			if u > 0 and u < 0.9 then
				sum += o.k * exp(-5.5 * u) * (1 - exp(-60 * u)) * cos(u * 11)
			end
		end
		return sum
	end
	-- то, что повисло после вспышки ядра: каждый толчок сдёргивает вниз, а потом оно медленно всплывает, но не до конца
	local function sag(t, p)
		local sum = 0
		for _, o in TAPS do
			local u = t - o.at - (p - o.p).Magnitude / 420
			if o.at > T.burst and o.at < T.crush and u > 0 then
				sum += o.k * (1 - exp(-15 * u)) * (0.5 + 0.5 * exp(-3 * u))
			end
		end
		return sum
	end
	-- последний удар: сколько секунд это место уже падает
	local function drop(t, p)
		return max(0, t - T.crush - 0.02 - p.Magnitude / 2200)
	end
	-- какой величины пузырь силы через u после удара
	local function swell(o, u)
		return 1.2 + (13 + 26 * o.k) * (1 - exp(-3.6 * u))
	end

	-- КАМЕРА: один непрерывный пролёт через точки. В точке: время, где камера, куда смотрит, угол, наклон, стоять (скорость в точке ноль)
	local function path(n)
		local J = n.rig.frames
		local function at(j)
			return J[j] and J[j].Position - FLOOR or V(0, 3, 0)
		end
		local head, hilt = at("head"), at("fistR")
		local guard = J.sheath and (J.sheath.Position - FLOOR) or hilt
		local arm = at("foreR")
		return {
			{ 0, V(-8.6, 1.05, -7.6), V(0.2, 2.1, 0), 47, 0.02 },
			{ 0.45, V(-7.2, 1.05, -6.9), V(0.15, 2.1, -0.1), 44, 0 },
			{ T.glint, V(-6.2, 1.1, -6.05), V(0.1, 2.1, -0.2), 41.5, -0.02 },
			-- медленно к рукояти: клинок выходит прямо перед камерой, за ним лицо
			{ T.glint + 0.22, V(-3.9, 1.7, -5.2), V(0.35, 2.35, -0.3), 43, -0.03 },
			{ T.cut - 0.12, V(-3.3, 1.75, -5.5), V(0.4, 2.5, -0.4), 44, -0.02 },
			-- взмах почти стоит, камера поднимается перед героем: клинок описывает полукруг прямо под ней
			{ T.cut + 0.01, V(-2.6, 3.9, -8.6), V(0, 2.4, -1.2), 54, 0.02 },
			{ T.slash - 0.004, V(-1.4, 5.9, -10.4), V(-0.3, 2.2, -1.4), 57, 0.06 },
			-- разрез отбрасывает камеру: быстро, потом она долго плывёт по инерции
			{ T.slash + 0.09, V(-7.1, 2.2, -10), V(0, 2.65, 0), 63, 0.05 },
			{ T.slash + 0.24, V(-6.5, 2.75, -10.2), V(0, 3, 0), 60, 0.04 },
			{ T.flick + 0.2, V(-4, 2.9, -7.6), V(0.05, 3.5, 0), 50, 0.01 },
			{ T.face, head + V(-1.15, 0.08, -3.4), head + V(0.08, -0.08, 0), 38, 0 },
			{ T.face + 0.3, arm + V(-1.65, 0.9, -4), arm + V(0.2, -0.4, 0), 40, 0 },
			{ T.click - 0.2, guard + V(-2, 0.95, -3.3), guard + V(-0.1, 0, 0), 38, 0 },
			{ T.click - 0.01, guard + V(-1.9, 0.86, -3), guard + V(-0.1, 0, 0), 36.5, 0, true },
			-- всплеск: камеру отшвыривает низко перед героем, он весь в кадре, вокруг молнии
			{ T.click + 0.06, guard + V(-2, 0.95, -3.4), guard + V(-0.1, 0.1, 0), 42, 0 },
			{ T.click + 0.15, V(-3, 0.95, -9.2), V(0, 3.9, 0), 70, 0.07 },
			{ T.free, V(-3.6, 1.05, -10.4), V(0, 4.1, 0), 72, 0.05 },
			{ T.free + 0.3, V(-6.4, 1.5, -9.4), V(0, 4.4, 0), 70, 0.03 },
			{ T.click + 0.8, V(-9.6, 2.2, -3), V(0, 4.7, 0.4), 66, 0.02 },
			{ T.click + 0.95, V(-9, 2.2, 5), V(-0.4, 4.7, -1.6), 64, 0 },
			{ T.open + 0.04, V(-0.6, 1.8, 13.2), V(-1.2, 7, -12), 60, 0 },
			{ T.open + 0.5, V(2.6, 1.5, 15), V(-1.6, 9.4, -12), 68, -0.02 },
			-- камера отъезжает, угол сужается: герой той же величины, а планета за ним растёт
			{ T.star, V(5.6, 1.05, 11.6), V(4.7, 9.4, -12), 71, -0.035 },
			{ T.star + 0.9, V(4.9, 0.95, 13), V(5.2, 9.5, -12), 68, -0.015 },
			{ T.star + 1.7, V(4.1, 1.1, 15.4), V(4.6, 9, -12), 62.5, 0.008 },
			{ T.dark, V(3.6, 1.3, 17.6), V(3.4, 8, -12), 56.5, 0.015 },
			{ T.hit, V(3.4, 1.35, 18.2), V(2.7, 7.2, -12), 53.5, 0, true },
			{ T.hit + 0.1, V(3.5, 1.4, 19.2), V(2.6, 7.3, -12), 58, 0.012 },
			{ T.boom, V(3.6, 1.5, 19.7), V(2.6, 7.4, -12), 59, 0.02 },
			{ T.boom + 0.14, V(4.3, 1.6, 22.8), V(2.6, 8.2, -12), 75, 0.05 },
			{ T.again, V(4, 1.8, 21.6), V(2.5, 8, -12), 70, 0.005 },
			{ T.again + 0.14, V(3.9, 2.3, 20.8), V(2.2, 8.4, -11), 74, -0.03 },
			{ T.near, V(2.6, 3.4, 15.2), V(1.3, 6, -4), 54, 0 },
			{ T.burst - 0.06, head + V(1.3, 0.06, 3.75), head + V(0.75, 0.1, 0), 40, 0 },
			{ T.burst + 0.08, head + V(1.25, 0.05, 3.9), head + V(0.75, 0.12, 0), 41, 0 },
			-- камера низко отступает перед ним: он идёт из белого света прямо на неё
			{ T.burst + 0.44, V(2, 0.95, 15.6), V(0.25, 5.2, 0), 60, 0 },
			{ T.go + T.stride * 0.9, V(2, 0.9, 19.5), V(0.1, 3.7, 7.2), 53, 0.01 },
			{ T.go + T.stride * 2.4, V(0.9, 0.85, 22.1), V(0, 3.6, 9.2), 48, -0.008 },
			{ T.crush - 0.06, V(-0.6, 0.85, 23.4), V(0, 3.6, 11), 45, 0 },
			{ T.crush + 0.1, V(-0.62, 0.8, 23.9), V(0, 3.45, 11), 51, 0.012 },
			{ T.len, V(-0.4, 0.85, 21.4), V(0, 3.55, 11), 45, 0 },
		}
	end
	local function glide(k, i, t)
		local a, b = k[i], k[i + 1]
		local h = b[1] - a[1]
		local u = clamp((t - a[1]) / h, 0, 1)
		local p, q = k[i - 1], k[i + 2]
		local u2, u3 = u * u, u * u * u
		local function f(j)
			local m1 = p and not a[6] and (b[j] - p[j]) / (b[1] - p[1]) or a[j] * 0
			local m2 = q and not b[6] and (q[j] - a[j]) / (q[1] - a[1]) or a[j] * 0
			return a[j] * (2 * u3 - 3 * u2 + 1) + m1 * (h * (u3 - 2 * u2 + u)) + b[j] * (3 * u2 - 2 * u3) + m2 * (h * (u3 - u2))
		end
		return f(2), f(3), f(4), f(5)
	end
	local function along(k, t)
		local i = 1
		while i < #k - 1 and k[i + 1][1] <= t do
			i += 1
		end
		return glide(k, i, t)
	end
	-- толчки должны бить сразу, всё остальное сглаживаем: камера это среднее по короткому окну времени
	local KICKS = { T.slash, T.click + 0.1, T.boom, T.again, T.crush }
	local BELL = { 1, 3, 5, 6, 5, 3, 1 }
	function D.shot(real, _, n)
		local t = T.at(real)
		local k = path(n)
		local w = 0.085
		for _, c in KICKS do
			w = min(w, 0.012 + 0.073 * ss(0.03, 0.22, abs(t - c)))
		end
		local eye, at, fov, roll = V(0, 0, 0), V(0, 0, 0), 0, 0
		for i, m in BELL do
			local a, b, c, d = along(k, clamp(t + (i - 4) / 3 * w, 0, T.len))
			m /= 24
			eye, at, fov, roll = eye + a * m, at + b * m, fov + c * m, roll + d * m
		end
		-- гул: планета близко, земля дрожит. Плавная волна, а не дёрганье
		local hum = 0.05 * ss(T.star + 1.2, T.dark, t) * (1 - ss(T.dark, T.dark + 0.1, t)) + (t >= T.boom and 0.34 * exp(-3.6 * (t - T.boom)) or 0) + (t >= T.again and 0.2 * exp(-4 * (t - T.again)) or 0) + (t >= T.slash and 0.12 * exp(-9 * (t - T.slash)) or 0) + (t >= T.click and 0.2 * exp(-5 * (t - T.click)) or 0) + (t >= T.crush and 0.2 * exp(-6 * (t - T.crush)) or 0)
		if hum > 0.002 then
			local q = V(sin(t * 41) + 0.6 * sin(t * 67 + 1), sin(t * 47 + 2) + 0.6 * sin(t * 73), 0) * hum
			eye, at, roll = eye + q * 0.5, at + q, roll + 0.012 * hum * sin(t * 39)
		end
		-- волна ветра дошла до камеры: чуть качнуло и угол вздохнул
		local gust = blow(t, 0.06)
		eye, at, fov, roll = eye + V(-0.05, 0.02, 0.06) * gust, at + V(-0.09, 0.03, 0) * gust, fov + 0.7 * gust, roll + 0.004 * gust
		-- толчок гравитации: камеру на миг придавило к земле
		local down = press(t)
		eye, at, fov = eye - V(0, 0.14, 0) * down, at - V(0, 0.2, 0) * down, fov + 1.5 * down
		eye = V(eye.X, max(0.7, eye.Y), eye.Z)
		n.eye, n.look, n.fov = eye, at, fov
		return FLOOR + eye, FLOOR + at, fov, roll
	end

	---------------------------------------------------------------------------
	-- ТУШЬ. inked: какой ударный кадр сейчас на экране, nil: обычная сцена
	local inked
	local function spinAt(t)
		return around(V(0.4, 0.8, 0.3).Unit, 0.35 * min(t, T.hit)) * ANG(0.4, 0.9, 0)
	end
	local function ink(n, f)
		if inked == f then
			return
		end
		inked = f
		local function dye(h, c)
			if f then
				h.was = h.was or { h.color, h.mat }
				h:paint(c, NEON)
			elseif h.was then
				h:paint(h.was[1], h.was[2])
			end
		end
		local fg, bg = f and f.fg, f and f.bg
		dye(valley, bg)
		for _, o in slabs do
			dye(o.h, bg)
		end
		for _, o in columns do
			dye(o.low, f and f.col)
			if o.top then
				dye(o.top, f and f.col)
			end
		end
		for _, o in rocks do
			dye(o.h, fg)
		end
		-- на планете свет и тень: одна сторона корки другим цветом, граница рваная, по плитам
		local spin, sun = spinAt(T.hit), V(-0.55, -0.35, 0.75).Unit
		for _, o in plates do
			dye(o.h, f and (f.lit and (spin * o.d):Dot(sun) > f.sun and f.lit or fg))
		end
		for _, o in golem do
			if o.h then
				dye(o.h, fg)
			else
				o.p.Color = f and f.core or hex("C98AFF")
			end
		end
		n.mark.Enabled = f ~= nil and not f.bare
		if f then
			n.mark.FillColor, n.mark.OutlineColor = fg, bg
		end
	end
	-- мазки кистью. Часть бьёт от краёв экрана к середине, остальные от места удара наружу
	local function drawInk(n, t)
		local f = inked
		local eye, look = n.eye, n.look
		if not f or not eye then
			for _, h in spikes do
				h:hide()
			end
			return crown:hide()
		end
		local cam = CFrame.lookAt(eye, look)
		local grow = 0.88 + 0.24 * (t - f.a) / f.len
		local function rnd(i, k)
			return (sin(i * 127.1 + k * 311.7 + f.seed * 74.7) * 43758.5453) % 1
		end
		local high = math.tan(math.rad(n.fov or 60) / 2) -- половина высоты экрана на расстоянии 1
		local N = #spikes
		local rim = math.floor(N * f.edge)
		local c = f.kind == "hit" and LAND or n.guard or V(0, 3, 0)
		local unit = (c - eye).Magnitude * high
		for i, h in spikes do
			h:paint(f.fg)
			if i <= rim then
				local a = (i + 0.7 * (rnd(i, 1) - 0.5)) / rim * TAU + f.turn
				local d = 24
				local x, y = cos(a) * d * high * 2.05, sin(a) * d * high * 1.22
				local len = math.sqrt(x * x + y * y) * (0.34 + 0.34 * rnd(i, 2)) * grow
				h:set(CF(FLOOR) * cam * CF(x, y, -d) * ANG(0, 0, math.atan2(-y, -x) - PI / 2), V(len * (0.7 + 0.9 * rnd(i, 3)), len, 1))
			elseif f.kind == "tear" then
				-- одна рваная черта через всё небо
				local j = i - rim
				if j <= 6 then
					local way = j % 2 * 2 - 1
					local len = (620 - 70 * j) * grow
					h:set(TEAR * CF(way * (j > 2 and (j - 1) * 26 or -80), (rnd(i, 1) - 0.5) * 12, 6) * ANG(0, 0, -way * PI / 2), V(len * (j <= 2 and 0.95 or 0.4), len, 1))
				else
					h:hide()
				end
			elseif f.kind == "cut" then
				h:hide()
			else
				local m = N - rim
				local a = (i - rim + 0.8 * (rnd(i, 4) - 0.5)) / m * TAU + f.turn
				local len, start, back
				if f.kind == "hit" then
					len, start, back = R * (0.7 + 1.5 * rnd(i, 5) ^ 2) * f.long * grow, R * 0.98, R * 0.7
				else
					len, start, back = unit * (0.5 + 1.1 * rnd(i, 5)) * f.long * grow, unit * 0.4, unit * 0.6
				end
				h:set(CF(FLOOR + c) * cam.Rotation * ANG(0, 0, a - PI / 2) * CF(0, start, -back), V(len * (0.7 + 0.8 * rnd(i, 6)), len, 1))
			end
		end
		if f.crown then
			crown:paint(f.fg)
			crown:set(CF(FLOOR + LAND) * cam.Rotation * ANG(0, 0, f.turn * 3) * CF(0, 0, -R * 0.35), V(R, R, R) * f.crown * (0.97 + 0.03 * grow))
		else
			crown:hide()
		end
	end

	---------------------------------------------------------------------------
	-- ШАГИ СЦЕНЫ
	local beat = 0
	local function stepSky(t, eye, inkOn)
		beat += 1
		local open = t < T.open and 0 or 36 * (1 - exp(-(t - T.open) * 26)) + 62 * ss(T.open + 0.08, T.open + 0.5, t) + 760 * ss(T.open + 0.3, T.star + 0.35, t) ^ 1.6
		local shut = t < T.open or open < 780
		-- тонкая белая линия пробегает по небу справа налево
		if t >= T.line and t < T.open + 0.05 then
			local k = 1 - (1 - ramp(T.line, T.line + 0.2, t)) ^ 2
			local w = 1.5 + 5 * pulse(T.open, 0.1, t)
			line.Size = V(1000 * k, w, 1)
			line.CFrame = TEAR * CF(500 - 500 * k, 0, 6)
			-- у бегущего конца линии горит точка, как у сварки
			local tip = (TEAR * CF(500 - 1000 * k, 0, 8)).Position - FLOOR
			shine(streaks.head, tip, 70, inkOn and 0 or 1.1 * (1 - ss(T.line + 0.16, T.line + 0.3, t)))
		else
			line.CFrame = HIDE
			show(streaks.head, false)
		end
		if inkOn then
			line.CFrame = HIDE
		end
		for i, side in { 1, -1 } do
			local half, edge = i == 1 and skyUp or skyDown, i == 1 and edges.up or edges.down
			if shut and not inkOn then
				local cf = TEAR * ANG(0, 0, side * 0.05 * ss(T.open, T.open + 0.7, t)) * CF(0, side * open, 0)
				for _, h in half do
					h:set(cf)
				end
				if t >= T.open then
					local hot = 1 - ss(T.open + 0.55, T.star + 0.2, t)
					for j, h in edge do
						h:set(cf * CF(0, 0, j == 1 and 0.4 or 0.2))
						h:paint(j == 1 and mix(hex("9A5CFF"), WHITE, hot) or mix(hex("2A0A5C"), hex("7A2CFF"), hot))
					end
				else
					for _, h in edge do
						h:hide()
					end
				end
			else
				for _, h in half do
					h:hide()
				end
				for _, h in edge do
					h:hide()
				end
			end
		end
		-- осколки чёрного неба летят от разрыва
		for _, o in shards do
			local u = t - T.open - o.wait
			if u > 0 and u < 1.25 and not inkOn then
				local at = TEAR * CF(o.x, 0, 14) * CF(o.v * u)
				o.h:set(CF(at.Position) * ANG(o.spin.X * u, o.spin.Y * u, o.spin.Z * u * 2), V(o.s, o.s, o.s) * (1 - ss(0.75, 1.25, u)))
			else
				o.h:hide()
			end
		end
		-- космос: разгорается, краснеет перед планетой, гаснет перед ударом
		local red = ss(T.star + 1, T.dark - 0.1, t)
		local dim = t < T.hit and 1 - 0.86 * ss(T.dark, T.dark + 0.22, t) or (0.28 + 1.3 * pulse(T.boom, 0.5, t) + 0.6 * pulse(T.again, 0.45, t))
		-- корка лопнула: космоса больше не видно, вокруг свет
		local lit = t >= T.open and t < T.burst and not inkOn and (1 + 0.9 * pulse(T.open, 0.5, t)) * dim or 0
		for _, b in cosmos do
			if b.dust then
				show(b, lit > 0.05)
			else
				show(b, lit > 0.02)
				b.b.Brightness = b.k * lit
				local step = math.floor(red * 16)
				if b.tone ~= step then
					b.tone = step
					b.b.Color = ColorSequence.new(mix(b.c0, hex("E0301A"), step / 16 * 0.78))
				end
			end
		end
		-- волна ветра искажает всё, что за ней: туманность вздрагивает, звёзды расходятся от кольца, как в горячем воздухе
		local gust = blow(t)
		local lens = {}
		if lit > 0.02 then
			-- пузырь гравитации и ударный фронт гнут небо так же
			for _, o in TAPS do
				local u, far = t - o.at, (o.p - eye).Magnitude
				local r = swell(o, u)
				if u > 0 and u < 0.5 and r < far * 0.95 then
					table.insert(lens, { way = (o.p - eye).Unit, wide = r / far, k = 1.5 * o.k * (1 - u / 0.5) })
				end
			end
			local u = t - T.boom
			if u > 0 and u < 0.3 then
				table.insert(lens, { way = (LAND - eye).Unit, wide = 0.4 + 2.4 * u, k = 2.2 * (1 - u / 0.3) })
			end
		end
		if lit > 0.02 and gust > 0.01 then
			for _, g in GUSTS do
				local u = t - g.at
				if u > 0 and u < 0.8 then
					local p, size = flight(g.at)
					local mid = near(eye, p - FROM * size * 0.9) - eye
					table.insert(lens, { way = mid.Unit, wide = size / (p - eye).Magnitude * (1 + 1.4 * (1 - exp(-2.6 * u))), k = g.k * (1 - u / 0.8) })
				end
			end
		end
		if sky then
			-- синяя туманность, поверх неё проступает красная
			for i, h in sky do
				local k = min(1, lit * 0.95)
				if lit > 0.02 and (i == 1 and red < 0.99 or i == 2 and red > 0.01) then
					local at = CF(FLOOR + V(0, 190, -458 + i * 2)) * ANG(0, 0, 0.3)
					h:set(at)
					-- волны на плоскости неба: куда глаз видит кольцо, там картинка и гнётся
					local from, list = at:PointToObjectSpace(FLOOR + eye), {}
					for j, o in lens do
						local ray = at:VectorToObjectSpace(o.way)
						if ray.Z < -0.05 then
							local long = -from.Z / ray.Z
							local r = o.wide * long
							list[j] = { x = from.X + ray.X * long, y = from.Y + ray.Y * long, r = r, w = 16 + 0.36 * r, k = (12 + 0.27 * r) * o.k }
						end
					end
					-- за кадр гнём один слой из двух: так вдвое легче, а глаз разницы не видит
					if (beat + i) % 2 == 0 or #list == 0 then
						h:bend(list)
					end
					h:paint(Color3.new(k, k, k))
					h:alpha(i == 2 and math.floor((1 - red) * 40) / 40 or 0)
				else
					h:hide()
					h:bend({}) -- спрятали согнутым: выпрямить, эту же сетку возьмёт следующая сцена
				end
			end
		end
		for _, s in stars do
			if lit > 0.02 then
				local z = s.z * (0.8 + 0.35 * sin(t * 5 + s.ph)) * min(1, 0.35 + lit)
				local cf = s.cf
				for _, o in lens do
					local ray = cf.Position - FLOOR - eye
					local d = ray.Unit
					local off = d - o.way
					local far = off.Magnitude
					if far > 0.01 and far < o.wide * 2.2 then
						-- у самого кольца сдвиг больше всего
						local q = (far - o.wide) / (0.4 * o.wide)
						cf += off / far * (ray.Magnitude * 0.075 * o.k * exp(-q * q))
					end
				end
				s.p.Size, s.p.CFrame = V(z, z, z), cf
			else
				s.p.CFrame = HIDE
			end
		end
		-- стены коробки и свет у горизонта
		local wall = BLACK
		if t >= T.open and t < T.hit then
			wall = mix(mix(BLACK, hex("0A0626"), ss(T.open, T.star, t)), hex("2E0608"), red):Lerp(BLACK, 0.8 * ss(T.dark, T.dark + 0.2, t))
		elseif t >= T.hit then
			wall = mix(mix(hex("5A1206"), hex("2C0806"), ss(T.hit + 0.2, T.burst, t)), hex("B4551C"), t >= T.burst and 1 or 0)
			-- взрыв на миг освещает всё небо
			wall = mix(wall, hex("FF9A3C"), 0.95 * pulse(T.boom, 0.45, t) + 0.5 * pulse(T.again, 0.4, t))
		end
		for _, w in walls do
			w.Color = inkOn and inked.bg or wall
		end
		for i, b in haze do
			local k = b.k * (t < T.hit and 1 - 0.85 * ss(T.dark, T.dark + 0.2, t) or 1.6)
			if inkOn or i <= 2 and t > T.open then
				show(b, false)
			else
				lay(b, b.p0, b.p1, b.w, b.w, k)
				local warm = t < T.hit and red or 1
				local step = math.floor(warm * 12)
				if b.tone ~= step then
					b.tone = step
					b.b.Color = ColorSequence.new(mix(b.c0, hex("E0501A"), step / 12))
				end
			end
		end
	end

	local function stepGround(t, inkOn)
		-- свет бежит по щелям от ног
		local run = t - T.click
		if run > 0 and run < 60 then
			local d = min(92, 200 * run)
			local on = (1 - 0.72 * ss(0.5, 1.2, run)) * (1 - ss(T.dark, T.dark + 0.2, t))
			local hot = t >= T.hit and 1 or 0
			local red = max(hot, 0.8 * ss(T.star + 1.2, T.dark - 0.2, t))
			local c = mix(mix(hex("0C0716"), hex("A63CFF"), on), hex("FF6A14"), hot > 0 and 1 or red * on)
			disc.Size, disc.CFrame = V(0.05, d, d), CF(FLOOR + V(0, hot > 0 and -0.6 or -0.05, 0)) * ANG(0, 0, PI / 2)
			disc.Color = inkOn and inked.core or c
			if run < 0.62 and not inkOn then
				local f = min(94, d + 9)
				front.Size, front.CFrame = V(0.05, f, f), CF(FLOOR + V(0, -0.075, 0)) * ANG(0, 0, PI / 2)
			else
				front.CFrame = HIDE
			end
		else
			disc.CFrame, front.CFrame = HIDE, HIDE
		end
		local shake = ss(T.star + 1.2, T.dark - 0.1, t) * (t < T.dark and 1 or 0)
		for _, o in slabs do
			local y, turn = o.up, 0
			local w = run - o.far / 100
			if w > 0 and w < 0.7 then
				-- у ног не прыгают: закрывают героя. Дальше плиты встают дыбом, край от него
				local k = sin(w / 0.7 * PI) * exp(-1.5 * w) * max(0, 1 - o.far / 80) * ss(7, 20, o.far)
				y += 1.5 * k
				turn = 0.3 * k
			end
			y += 0.07 * shake * sin(t * 47 + o.ph)
			if t > T.boom - 0.02 then
				-- волна от планеты: чем ближе к ней, тем раньше и выше. Под героем земля цела
				local safe = ss(7, 20, (o.at - V(0, 0, clamp(o.at.Z, 7, 16))).Magnitude)
				local d = (o.at - V(LAND.X, 0, -76)).Magnitude
				local u = t - T.boom + 0.02 - d / 800
				if u > 0 and safe > 0 then
					local high = (5 + 19 * max(0, 1 - d / 110)) * o.jump * safe * o.lane
					local u2 = max(0, t - T.again - d / 420)
					y += high * (1 - exp(-8 * u)) * (1 - 0.22 * ss(0.5, 1.2, u)) + high * 0.4 * (1 - exp(-6 * u2))
					turn = safe * o.jump * (0.25 + 0.75 * o.lane) * (0.55 * (1 - exp(-3 * u)) + 0.16 * u + 0.35 * (1 - exp(-4 * u2)))
				end
			end
			-- толчок гравитации вдавливает плиты, дальние позже. После последнего всё, что вздыбилось, рушится обратно
			y -= 0.34 * press(t, o.at) * (0.25 + 0.75 * ss(2, 9, o.at.Magnitude))
			local f = drop(t, o.at)
			if f > 0 and y > 0.2 then
				local was = y
				y = max(o.up, y - 230 * f * f)
				turn *= (y - o.up) / max(0.01, was - o.up)
				local after = f - math.sqrt(max(0, was - o.up) / 230)
				if after > 0 and after < 0.16 then
					y += 0.5 * sin(after / 0.16 * PI)
				end
			end
			local cf = CF(FLOOR + o.at + V(0, y, 0))
			o.h:set(turn > 0 and cf * around(o.axis, turn) or cf * ANG(o.tilt.X, 0, o.tilt.Z))
		end
		for _, o in rocks do
			local p, a = o.at, 0
			local close = 1 - ss(9, 17, o.at.Magnitude)
			if close > 0 and t < T.open + 0.1 + o.wait then
				local lift = close * (0.5 + 0.22 * o.up)
				local v = t - T.slash
				local out = o.at.Magnitude > 0.1 and (o.at * V(1, 0, 1)).Unit or V(1, 0, 0)
				if v < 0 then
					-- сила собирается: камни дрожат и всплывают, за миг до удара замирают
					local q = t
					p += V(0, lift * ss(0.12 + 0.2 * o.wait, 0.75, q) + 0.05 * sin(q * 17 + o.ph) * close, 0)
					a = q * 1.6
				else
					local fall = max(0, lift + 5 * v - 26 * v * v)
					p += V(0, fall, 0)
					a = T.slash * 1.6 + 5 * min(v, 0.45)
				end
				p += out * (v > 0 and 4.5 * close * (1 - exp(-5 * v)) or 0)
			elseif close > 0 then
				p += (o.at * V(1, 0, 1)).Unit * 4.5 * close
			end
			if t > T.open + 0.1 + o.wait and t < T.boom then
				local u = t - T.open - 0.1 - o.wait
				local free = min(u, T.dark - T.open - 0.1 - o.wait)
				local h = o.up * (1 - exp(-0.75 * free)) * ss(0, 0.6, free) + 0.12 * sin(free * 2 + o.ph)
				a = free
				if t > T.dark then
					-- свет погас: всё падает разом и один раз подпрыгивает
					local f = t - T.dark
					local y = h - 75 * f * f
					local land = math.sqrt(max(0, h) / 75)
					h = f < land and y or max(0, 0.3 * sin(min(1, (f - land) / 0.13) * PI))
				end
				p += V(0, max(0, h), 0)
				-- планета уже близко и тянет их к себе
				p += V(1.6, 0, -3.4) * (ss(T.star + 1.2, T.dark, t) * o.up / 8.5)
				-- каждая волна ветра толкает камни прочь от неё и подкручивает, дальние раньше
				local push = blow(t, 0.05 + (o.at.Z + 60) / 700)
				p += V(-1.5, 0.35, 0.8) * (push * min(1, h / 2) * (0.6 + 0.4 * sin(o.ph)))
				a += 0.5 * push
				-- толчок гравитации сдёргивает их вниз
				p -= V(0, max(0, h) * min(0.8, 0.95 * max(0, press(t, o.at))), 0)
			elseif t >= T.boom then
				-- ударная волна сметает их к камере и в стороны
				local u = t - T.boom
				p += V((o.at.X < 0 and -1 or 1) * 26 * u, 16 * u - 6 * u * u + o.up * 0.6 * u, 34 * u)
				a = 4 * u + 1
			end
			-- всплеск подбрасывает все камни разом, дальние чуть позже
			local hop = t - T.click - o.at.Magnitude / 150
			if hop > 0 and hop < 0.8 then
				p += V(0, (1.4 + 0.35 * o.up) * sin(hop / 0.8 * PI) * exp(-1.2 * hop), 0)
				a += 2.4 * (1 - exp(-6 * hop)) * (1 - ss(0.5, 0.8, hop))
			end
			o.h:set(CF(FLOOR + p) * o.rest * ANG(o.spin.X * a, o.spin.Y * a, o.spin.Z * a), o.s)
		end
		for _, o in veins do
			local u = t - T.boom - o.wait
			if u > 0 and not inkOn then
				local k = 1 - (1 - min(1, u / 0.34)) ^ 2
				o.h:set(o.at, V(o.w * (0.4 + 0.6 * k), 0.3, o.len * k))
				o.h:paint(mix(hex("FFE0A0"), hex("FF5A0E"), ss(0, 0.5, u)))
			else
				o.h:hide()
			end
		end
	end

	-- СТОЛБЫ: волна взмаха прошла, на камне горит косой шов. Щелчок ножен, и верхушки поехали вниз: сперва чуть, потом всё быстрее
	local function stepColumns(t, inkOn)
		local red = ss(T.star + 1, T.dark - 0.1, t)
		local air = mix(mix(hex("241C46"), hex("4A3C9C"), ss(T.open, T.star, t)), hex("8A2C24"), red)
		if t >= T.hit then
			air = mix(mix(hex("7A2E18"), hex("C8501C"), pulse(T.boom, 0.6, t) + 0.6 * pulse(T.again, 0.5, t)), hex("8A3E1A"), ss(T.burst, T.burst + 0.3, t))
		else
			air = mix(air, hex("06040C"), 0.9 * ss(T.dark, T.dark + 0.2, t))
		end
		for i, o in columns do
			-- взрыв: фронт дошёл, и столб вырвало из земли, повалило прочь от планеты
			local b = t - T.boom - (o.cf.Position - FLOOR - LAND).Magnitude / 900
			if b > 0 then
				local side = o.cf.X < 0 and -1 or 1
				local base, a = CF(o.cf.Position), (0.35 + 0.9 * ((i * 0.618) % 1)) * (1 - exp(-3.4 * b)) + 0.05 * min(1, b)
				local away = base + V(side * 14, 0, 4) * (1 - exp(-3.6 * b)) + V(0, 5 * sin(min(PI, b * 3.4)) - 2 * ss(0.5, 1, b), 0)
				o.blown = away * ANG(0.35 * a, 0, -side * a) * base:Inverse()
				o.low:set(o.blown * o.cf, o.size)
				o.moved = true
			elseif o.moved then
				o.moved, o.blown = nil, nil
				o.low:set(o.cf, o.size)
			end
			if not inkOn then
				local c = mix(o.hue, air, o.haze)
				o.low:paint(c)
				if o.top then
					o.top:paint(c)
				end
			end
			if not o.top then
				continue
			end
			local s = t - T.slash - 0.03 - o.far / 330
			local u = t - T.click - 0.05 - o.far / 420
			local glow = s > 0 and max(0.24, 1 - s / 0.45) * (1 - ss(0.2, 1.1, u)) or 0
			glow = max(glow, u > 0 and pulse(0, 0.7, u) or 0)
			if glow > 0.02 and not inkOn then
				o.seam:set(o.cf, o.size)
				o.seam:paint(mix(hex("5A18D8"), hex("F0D8FF"), glow * 1.5 - 0.5))
				o.seam:alpha(math.floor((1 - min(1, glow * 1.6)) * 20) / 20)
			else
				o.seam:hide()
			end
			if u > 0 then
				local edge = o.wide * 0.36 -- столько проедет по срезу, потом перевесит
				local slide = 0.9 * ss(0, 0.1, u) + 17 * u * u
				local over = 0
				if slide > edge then
					local at = math.sqrt(max(0, edge - 0.9) / 17)
					over = u - at
					slide = edge + 34 * at * over / (1 + 1.1 * over)
				end
				local drop, land = 50 * over * over, max(1, o.at.Y - 1 - slide * 0.38)
				local hit = math.sqrt(land / 50)
				local after = over - hit
				if after > 0 then
					drop = land - 1.6 * max(0, sin(min(1, after / 0.3) * PI)) * (1 - min(1, after / 0.3))
				end
				local tilt = 0.75 * ss(0, hit * 1.25, over) + 0.1 * ss(0, 0.5, after)
				local spot = FLOOR + o.at
				local lies = CF(spot + o.down * slide - V(0, drop, 0)) * ANG(0, 0, -o.side * tilt) * CF(-spot) * o.cf
				o.top:set(o.blown and o.blown * lies or lies, o.size)
				-- упала: клубы пыли
				for j, h in o.puffs or {} do
					local w = after - j * 0.06
					if w > 0 and w < 1.3 and not inkOn then
						local z = o.wide * (0.16 + 0.2 * (1 - exp(-5 * w))) * (1 - ss(0.35, 1.3, w))
						h:set(CF(FLOOR + o.at * V(1, 0, 1) + V(o.side * slide + (j * 2 - 3) * o.wide * 0.4 * (1 - exp(-3 * w)), z * 0.7 + 2 * w, 8)) * ANG(0.5 * w, j * 2 + w, 0), z)
					else
						h:hide()
					end
				end
			end
		end
	end

	local function stepGolem(t, inkOn)
		local S = 5
		local up = ss(T.star + 0.7, T.star + 1.5, t) -- поднял голову и повернулся к планете
		local fear = ss(T.star + 1.1, T.dark, t) * (t < T.hit and 1 or 0)
		local breath = sin(t * 1.6) * 0.02
		local lean = 0.07 * blow(t, 0.04) -- волна ветра отталкивает его назад
		local jit = fear * 0.05
		local u = t - T.boom
		local flung, spin = Vector3.zero, 0
		if u > 0 then
			-- сносит мимо камеры справа от неё
			if t > T.boom + 0.02 and not inkOn then
				for i, o in golem do
					if o.h then
						o.h:paint(mix(hex(i % 2 == 0 and "D8622A" or "B04A24"), hex(i % 2 == 0 and "3A2A34" or "2E222C"), u / 0.3))
					end
				end
			end
			flung = V(-4 * u, 30 * u - 22 * u * u, 150 * u)
			spin = u * 5
			if u > 1.1 then
				for _, o in golem do
					if o.h then
						o.h:hide()
					else
						o.p.CFrame = HIDE
					end
				end
				return
			end
		end
		local yaw = 0.12 + 1.15 * up
		local root = CF(FLOOR + GOLEM + flung + V(0, 0, -2 * up)) * CF(0, 8, 0) * ANG(-spin, spin * 0.3, 0) * CF(0, -8, 0)
		local body = root * ANG(0, yaw * 0.8 + jit * sin(t * 61), -0.05 * up + lean + jit * 0.5 * sin(t * 53))
		local chest = body * CF(0, 1.2 * S, 0) * ANG(0.16 * up + breath, 0, 0) * CF(0, -1.2 * S, 0)
		local head = chest * CF(0, 2.45 * S, 0) * ANG(0.2 - 0.85 * up + jit * sin(t * 71), 0.35 * up, 0) * CF(0, -2.45 * S, 0)
		for i, o in golem do
			local base = o.of == "low" and root * ANG(0, yaw * 0.35, 0) or o.of == "head" and head or chest
			if o.of == "armL" or o.of == "armR" then
				local x = o.of == "armL" and -1 or 1
				-- руки приподнимаются, будто он хочет закрыться
				base = chest * CF(x * 1.15 * S, 2.2 * S, 0) * ANG(-0.75 * up * (x > 0 and 1.25 or 0.8) + jit * 2 * sin(t * 57 + i), 0, x * (0.1 + 0.14 * up)) * CF(-x * 1.15 * S, -2.2 * S, 0)
			end
			local cf = base * CF(o.at * S) * ANG(0, o.yaw, 0)
			if u > 0 then
				-- разваливается на лету
				cf = cf + (cf.Position - (root * CF(0, 8, 0)).Position) * (1.3 * u)
				cf *= ANG(o.spin.X * u * 5, o.spin.Y * u * 5, o.spin.Z * u * 5)
			end
			if o.h then
				o.h:set(cf, S * o.s)
			else
				o.p.Size, o.p.CFrame = o.size * S, cf
			end
		end
	end

	local function stepPlanet(t, eye, inkOn)
		local born = T.star + 0.12
		if t < born then
			core.CFrame = HIDE
			if lava then
				lava:hide()
				rims:hide()
			end
			for _, h in bow do
				h:hide()
			end
			for _, o in corona do
				snuff(o)
			end
			for _, o in plates do
				o.h:hide()
				if o.hot then
					o.hot:hide()
				end
			end
			for _, b in tail do
				show(b, false)
			end
			for _, b in halo do
				show(b, false)
			end
			for _, b in rays do
				show(b, false)
			end
			for _, o in flames do
				snuff(o)
			end
			for _, o in licks do
				o.h:hide()
			end
			for _, o in sparks do
				o.p.CFrame = HIDE
			end
			for _, o in chunks do
				o.h:hide()
				show(o.b, false)
			end
			return
		end
		local real, r0 = flight(t)
		local c, k = near(eye, real)
		local r = r0 * k
		local spin = spinAt(t)
		local broke = max(0, t - T.burst)
		-- ядро: рыжее, перед ударом тускнеет, в конце белое
		local dim = t < T.hit and ss(T.dark, T.dark + 0.22, t) or 0
		core.Shape = Enum.PartType.Ball
		local z = r * 2 * (0.925 + 0.05 * (1 - exp(-6 * broke)))
		core.Size, core.CFrame = V(z, z, z), CF(FLOOR + c)
		if inkOn then
			core.Color = inked.core
		elseif broke > 0 then
			core.Color = mix(hex("FFC45A"), hex("FFE2A6"), broke / 0.1)
		else
			core.Color = mix(mix(hex("FF7A1E"), hex("FFA23A"), ss(T.star + 1, T.dark, t)), hex("6A1E08"), 0.85 * dim)
		end
		local glow = 1 - 0.8 * dim
		if lava then
			if inkOn or broke > 0 then
				lava:hide()
				rims:hide()
			else
				-- ядро дышит, пятна жара медленно ползут под коркой
				local beat = glow * (0.86 + 0.14 * sin(t * 7.3) * sin(t * 3.1))
				lava:set(CF(FLOOR + c) * spin * ANG(0, 0.12 * t, 0.07 * t), r * 0.945)
				lava:paint(Color3.new(beat, beat, beat))
				rims:set(CF(FLOOR + c) * spin, r)
				rims:paint(Color3.new(glow, glow, glow))
			end
		end
		-- корка раскаляется с той стороны, которой планета проламывает воздух
		local rush = t < T.hit and ss(T.star + 0.5, T.dark - 0.3, t) * glow or 0.35 * (1 - ss(T.hit, T.burst, t))
		for _, o in plates do
			if not inkOn then
				local face = max(0, -(spin * o.d):Dot(FROM) + 0.25) / 1.25
				local k = math.floor(face ^ 1.5 * rush * 16 + 0.5) / 16
				if o.k ~= k then
					o.k = k
					o.h:paint(k < 0.5 and mix(o.dark, hex("8A2A14"), k * 2) or mix(hex("8A2A14"), hex("E8641E"), k * 2 - 1))
				end
			end
			if broke > 0 then
				-- куски разлетаются, повисают и медленно кружат вокруг ядра
				local u = max(0, broke - o.wait)
				local out = r * o.fly * (1 - exp(-6.5 * u)) + r * 0.05 * u
				local orbit = around(V(0.15, 1, 0.1).Unit, 0.16 * u)
				local dir = orbit * (spin * o.d)
				local mid = c + dir * (r + out)
				-- толчки сдёргивают куски вниз, последний роняет: летят до земли и вбиваются в неё
				local low = 9 * sag(t, mid)
				local f = drop(t, mid * V(1, 0, 1))
				if f > 0 then
					low += 420 * f * f + 60 * f
				end
				if mid.Y > 4 then
					low = min(low, mid.Y - 4)
					local after = f > 0 and f - (math.sqrt(3600 + 1680 * max(0, mid.Y - 4 - 9 * sag(t, mid))) - 60) / 840 or 0
					if after > 0 and after < 0.18 then
						low -= 2.5 * sin(after / 0.18 * PI)
					end
				else
					low = 0
				end
				local at, z = CF(FLOOR + mid - V(0, low, 0)) * orbit * around(o.axis, o.turn * (1 - exp(-5 * u)) + 0.35 * u) * spin * CF(-o.d * r), r * (1 - 0.12 * min(1, u * 4))
				o.h:set(at, z)
				if o.hot then
					if inkOn then
						o.hot:hide()
					else
						-- тот же кусок, чуть меньше и сдвинут к ядру: торцы и низ светятся
						o.hot:set(at * CF(-o.d * z * 0.028), z * 0.995)
						o.hot:paint(mix(hex("FFC46A"), hex("FF7A1E"), ss(0, 0.7, u)))
					end
				end
			else
				if o.hot then
					o.hot:hide()
				end
				o.h:set(CF(FLOOR + c) * spin, r)
			end
		end
		-- хвост ровно назад по пути полёта: та же прямая, поэтому на экране он не гнётся
		local on = t < T.hit and ss(born, born + 0.4, t) * (1 - 0.8 * dim) or 0
		for i, b in tail do
			if on > 0.01 and not inkOn then
				local p0, k0 = near(eye, real + b.side * r0 + FROM * r0 * (i <= 3 and 0.1 or b.smoke and 1 or 0.25))
				local p1, k1 = near(eye, real + b.side * r0 * 0.9 + FROM * r0 * b.len)
				if i <= 3 then
					lay(b, p1, p0, b.w * r0 * k1 * 0.85, b.w * r0 * k0 * (1 + 0.03 * sin(t * 11 + i * 2)), b.k * on)
				else
					lay(b, p0, p1, b.w * r0 * k0, b.w * r0 * k1 * 0.3, b.k * on)
				end
			else
				show(b, false)
			end
		end
		-- языки пламени: поток вдоль той же прямой
		local X = FROM:Cross(V(0, 1, 0)).Unit
		local Y = X:Cross(FROM)
		local heat = inkOn and 0 or on * (1 - dim) * (0.5 + 0.5 * ss(T.star + 0.6, T.dark - 0.2, t))
		-- волна ветра бежит по хвосту назад: там, где она сейчас, огонь раздувает наружу. s: сколько радиусов от планеты
		local function puff(s)
			local sum = 0
			for _, g in GUSTS do
				local u = t - g.at
				if u > 0 and u < 1.1 then
					local d = s - (7.5 * u + 0.3)
					sum += g.k * exp(-d * d * 1.6) * (1 - ss(0.7, 1.1, u))
				end
			end
			return sum
		end
		for _, o in flames do
			if heat > 0.02 then
				local q = (t * o.rate + o.ph) % 1
				local a = o.a + 0.35 * q
				local fat = sin(PI * q) ^ 0.75 * heat + 1e-3
				local side = X * cos(a) + Y * sin(a)
				local across = FROM:Cross(side)
				-- корень языка сидит внутри планеты и виден только там, где язык вышел сзади: срезанного края нет
				local wind = puff(0.5 + 1.2 * q)
				local ring = o.ring * (1 - 0.35 * q * q) + 0.16 * wind * q
				fat *= 1 + 0.35 * wind
				local from = c + side * (r * ring) + FROM * (r * (0.35 * math.sqrt(max(0, 1 - ring * ring)) + 0.7 * q ^ 3))
				blaze(o, t, 0.1):set(CFrame.fromMatrix(FLOOR + from, across, FROM, side), V(r * o.w * fat, r * o.len * (0.5 + q) * fat, r * o.w * fat))
			else
				snuff(o)
			end
		end
		for _, o in licks do
			if heat > 0.02 then
				-- летит назад и отстаёт всё быстрее
				local q = (t * o.rate + o.ph) % 1
				local side = X * cos(o.a) + Y * sin(o.a)
				local far = 0.2 + 6.5 * q ^ 1.4
				local fat = sin(PI * min(1, 0.06 + 0.94 * q)) ^ 0.8 * heat
				local from = c + side * (r * o.ring * (1 - 0.25 * q + 0.4 * puff(far))) + FROM * (r * far)
				o.h:set(CFrame.fromMatrix(FLOOR + from, FROM:Cross(side), FROM, side), V(r * o.w * fat, r * o.len * (0.35 + 0.65 * fat), r * o.w * fat))
			else
				o.h:hide()
			end
		end
		for _, o in sparks do
			if heat > 0.02 then
				local q = (t * o.rate + o.ph) % 1
				local z = max(0.05, r * o.z * (1 - q) * min(1, q * 8) * heat)
				local far = 0.1 + 7 * q ^ 1.3
				local spot = c + (X * cos(o.a) + Y * sin(o.a)) * (r * o.ring * (1 + 0.45 * puff(far))) + FROM * (r * far)
				o.p.Size, o.p.CFrame = V(z, z, z), CF(FLOOR + spot) * ANG(q * 9, o.a, 0)
			else
				o.p.CFrame = HIDE
			end
		end
		for _, o in chunks do
			if heat > 0.02 then
				local spot = c + (X * cos(o.a) + Y * sin(o.a)) * (r * o.ring) + FROM * (r * o.back)
				o.h:set(CF(FLOOR + spot) * ANG(o.spin.X * t, o.spin.Y * t, o.spin.Z * t), r * o.z * min(1, heat * 1.3))
				lay(o.b, spot, spot + FROM * (r * 2.2), r * o.z * 0.9, r * o.z * 0.1, 0.9 * heat)
			else
				o.h:hide()
				show(o.b, false)
			end
		end
		-- нос планеты: воздух сжат и горит. Всё плоское и лицом к камере, центр чуть позади планеты, поэтому корка его закрывает
		local see = (eye - c).Unit
		local nose = -FROM + see * FROM:Dot(see)
		nose = nose.Magnitude > 0.05 and nose.Unit or V(-1, 0, 0)
		local flank = nose:Cross(see)
		local hot = heat * ss(T.star + 0.9, T.dark - 0.5, t)
		for _, o in corona do
			if hot > 0.03 then
				-- a: угол от носа. Поток едет вокруг планеты и отрывается от неё сзади
				local q = (t * o.rate + o.ph) % 1
				local a = o.side * (0.12 + 2.0 * q ^ 1.15)
				local out = nose * cos(a) + flank * sin(a)
				local along = (flank * cos(a) - nose * sin(a)) * o.side
				local up = (along + out * (0.16 + o.lift + 0.2 * blow(t)) - nose * 0.5 * q).Unit
				local fat = sin(PI * q) ^ 0.7 * hot + 1e-3
				local at = c + out * r * (o.far + 0.05 * q) - see * r * 0.12
				blaze(o, t, 0.12):set(CFrame.fromMatrix(FLOOR + at, up:Cross(see), up, see), V(r * o.w * fat, r * o.len * (0.6 + 0.6 * q) * fat, r * o.w * 0.6 * fat))
			else
				snuff(o)
			end
		end
		local pick = math.floor(t * 18) % #bow + 1
		for v, h in bow do
			if v == pick and hot > 0.05 then
				local k = 1.0 + 0.03 * blow(t) + 0.006 * sin(t * 23)
				h:set(CFrame.fromMatrix(FLOOR + c - see * r * 0.1, nose:Cross(see), nose, see), r * k)
				h:alpha(math.floor((1 - 0.9 * hot) * 20) / 20)
			else
				h:hide()
			end
		end
		-- ВОЛНЫ ВЕТРА: кольцо рождается у носа, планета пролетает сквозь него, а оно висит в воздухе, растёт и тает
		for i, o in gusts do
			local g = GUSTS[i + max(0, #GUSTS - #gusts)]
			local u = g and t - g.at or -1
			local k = u > 0 and u < 0.95 and not inkOn and (1 - exp(-u * 14)) * (1 - u / 0.95) ^ 1.6 * g.k * (1 - ss(T.dark, T.dark + 0.18, t)) or 0
			if k > 0.015 then
				local p, size = flight(g.at)
				local grown = (r0 / size) ^ 0.55 -- издалека планета растёт на глазах, кольцо растёт вместе с ней
				local mid, m = near(eye, p - FROM * size * 0.9)
				local d = size * grown * m * (0.95 + 1.25 * (1 - exp(-2.6 * u)))
				local wide = size * grown * m * (0.16 + 0.5 * u)
				local function round(list, size, w, on)
					for j, b in list do
						-- половина круга одним изогнутым лучом
						local a = j * PI + i
						local out, way = X * cos(a) + Y * sin(a), Y * cos(a) - X * sin(a)
						lay(b, mid + out * size, mid - out * size, w, w, on)
						b.a0.CFrame = CFrame.fromMatrix(b.a0.CFrame.Position, way, FROM)
						b.a1.CFrame = CFrame.fromMatrix(b.a1.CFrame.Position, -way, FROM)
						b.b.CurveSize0, b.b.CurveSize1 = size * 4 / 3, size * 4 / 3
					end
				end
				round(o.arc, d, wide, 0.62 * k)
				round(o.dusk, d * 0.86, wide * 1.1, k)
				for _, b in o.dusk do
					-- тёмный луч гаснет не яркостью, а прозрачностью
					local step = math.floor((1 - 0.5 * k) * 20) / 20
					if b.step ~= step then
						b.step, b.b.Transparency = step, fade(min(1, step + 0.1), step, min(1, step + 0.1))
					end
				end
				if o.h then
					o.h:set(CFrame.fromMatrix(FLOOR + mid, -X, Y, FROM) * ANG(0, 0, i * 1.3 + 0.5 * u), V(d, d, d))
					o.h:alpha(math.floor((1 - 0.34 * k) * 50) / 50)
				end
			else
				for j = 1, 2 do
					show(o.arc[j], false)
					show(o.dusk[j], false)
				end
				if o.h then
					o.h:hide()
				end
			end
		end
		-- сияние вокруг: рыжее в полёте, белое в конце
		if inkOn then
			for _, b in halo do
				show(b, false)
			end
		else
			local hot = t < T.hit and on * 0.9 or 0.8 * (1 - 0.5 * ss(T.again + 0.2, T.burst, t))
			shine(halo[1], c - FROM * r * 0.2, r * 5, hot)
			local w = 1 - exp(-7 * broke)
			shine(halo[2], c, r * (3 + 3.4 * w), broke > 0 and 0.55 * w or 0)
			shine(halo[3], c + (eye - c).Unit * r * 0.5, r * (2 + 1.4 * w), broke > 0 and 0.3 * w or 0)
			-- взрыв: из-за планеты бьёт свет, гаснет плавно
			local bang = max(t >= T.boom and exp(-13 * (t - T.boom)) or 0, t >= T.again + 0.034 and 0.55 * exp(-11 * (t - T.again)) or 0) * (1 - w)
			-- свет залпа стоит за планетой: она остаётся тёмной, горит её край
			shine(halo[4], c - (eye - c).Unit * r * 0.2, r * (6.2 + 5 * (1 - bang)), bang > 0.02 and 2.2 * bang or 0)
		end
		for _, b in rays do
			if broke > 0 then
				local w = 1 - exp(-8 * broke)
				local a = b.a + b.spin * broke
				local d = V(cos(a), sin(a), -0.45)
				lay(b, c + d * r * 0.3, c + d * r * b.len * (0.4 + 0.6 * w), r * 0.03, r * b.w * w, 1.1 * w * (0.85 + 0.15 * sin(t * 7 + b.a * 5)))
			else
				show(b, false)
			end
		end
	end

	local function tongue(o, at, u, hold, gone, t)
		-- язык выстреливает с перелётом, качается и сжимается
		if u <= 0 or u >= hold + gone then
			return snuff(o)
		end
		-- вырывается за четверть секунды и дальше всё ещё медленно растёт: движение не останавливается
		local grow = 1 - exp(-13 * u) + 0.12 * exp(-5 * u) * sin(min(PI, u * 11)) + 0.16 * u
		local out = 1 - ss(hold, hold + gone, u)
		local sway = 0.08 * sin(t * 5 + o.ph)
		local s = o.s
		blaze(o, t):set(at * ANG(0, o.yaw, 0) * ANG(0, 0, o.lean + sway), V(s * (o.slim or 1) * (0.55 + 0.45 * out) * (1.05 + 0.1 * sin(t * 6.5 + o.ph)), max(0.02, s * grow * (out + (1 - out) * 0.15) * (1 + 0.07 * sin(t * 8 + o.ph * 1.7))), s * 0.6 * out + 0.01))
	end

	local function stepSmoke(t, eye, inkOn)
		for _, o in starFire do
			local u = t - (o.wave == 1 and T.boom - 0.02 or T.again + 0.03) - o.wait
			if u > 0 and u < 0.62 and not inkOn then
				local k = (1 - exp(-15 * u)) * (1 + 0.5 * u) * (1 - ss(0.2, 0.62, u) ^ 1.4)
				local w = o.s * o.w * (0.7 + 0.3 * k) * (1 - ss(0.3, 0.62, u) * 0.6)
				local z = V(0, 0, 1)
				blaze(o, t):set(CFrame.fromMatrix(FLOOR + LAND + o.d * (R * 0.72) + V(0, 0, o.z), o.d:Cross(z), o.d, z), V(w, max(0.05, o.s * 1.5 * k), w * 0.6))
			else
				snuff(o)
			end
		end
		-- после вспышки ядра всё повисает
		local held = t > T.burst and (t - T.burst) * 0.86 or 0
		for _, o in soot do
			local u = t - held - (o.wave == 1 and T.boom or T.again) - o.wait
			if u > 0 and u < 1.34 and not inkOn then
				local go = (1 - exp(-2.2 * u)) / 2.2
				local z = o.s * (0.3 + 0.9 * (1 - exp(-4 * u)) + 0.22 * u) * (1 - ss(0.55, 1.35, u))
				o.h:set(CF(FLOOR + o.at + o.v * go + V(0, z * 0.45 + 5 * u, 0)) * ANG(0, 0, o.spin * u) * ANG(0, o.turn, 0), z)
			else
				o.h:hide()
			end
		end
		for _, o in dust do
			local u = t - T.slash - o.wait
			if u > 0 and u < 0.5 and not inkOn then
				local z = o.s * (0.35 + 1.1 * (1 - exp(-9 * u))) * (1 - ss(0.08, 0.5, u))
				local at = V(0, 0, -0.3) + o.d * (1.8 + o.far * (1 - exp(-6.5 * u))) + V(0, z * 0.3 + 1.6 * u, 0)
				-- у самой камеры клуб закрыл бы героя
				z *= ss(3, 7, (at - eye).Magnitude) * ss(0.9, 0.5, (at * V(1, 0, 1)).Unit:Dot((eye * V(1, 0, 1)).Unit)) + 0.001
				-- вытянут по ходу: видно, что его сдуло
				o.h:set(CFrame.lookAt(FLOOR + at, FLOOR + at + o.d) * ANG(-0.25 - 0.9 * u, 0, o.spin * u), V(z, z * 0.8, z * (1.2 + 0.8 * exp(-5 * u))))
				o.h:paint(mix(hex("C08CFF"), hex("6A52C0"), ss(0, 0.28, u)))
			else
				o.h:hide()
			end
		end
		for _, o in scars do
			local u, v = t - T.slash - 0.03 - o.wait, t - T.free + 0.03 - o.wait
			local k = max(u > 0 and 0.35 + 0.65 * pulse(0, 0.6, u) or 0, v > 0 and pulse(0, 0.5, v) or 0) * (1 - ss(0.25, 0.8, v))
			if k > 0.02 and not inkOn then
				o.h:set(o.at, V(o.w * (0.3 + 0.7 * k), 0.12, o.len * (1 - exp(-16 * u))))
				o.h:paint(mix(hex("2A0E70"), hex("C27AFF"), k * 1.2 - 0.2))
			else
				o.h:hide()
			end
		end
	end
	local function stepEmbers(t, eye, inkOn)
		local red = ss(T.star + 0.8, T.dark - 0.2, t)
		local up = 0.7 * t + 1.6 * max(0, t - T.open) + 1.5 * max(0, t - T.star - 0.8) ^ 2
		local calm = (1 - ss(T.dark, T.dark + 0.25, t)) * ss(0, 0.5, t)
		local fly = t - T.boom
		if t > T.burst then
			fly -= (t - T.burst) * 0.88 -- вспышка ядра: угли повисают
		end
		for i, o in embers do
			local at, dir, z = nil, nil, 0
			if inkOn then
				z = 0
			elseif t < T.hit then
				local q = (o.y + up * o.go / 15) % 1
				at = V(o.x * 20 + 0.7 * sin(t * 0.9 + o.ph), q * 15 - 0.4, o.z * 19 + 1)
				z = o.s * sin(PI * q) ^ 0.6 * calm * (0.75 + 0.35 * sin(t * 6 + o.ph))
			elseif fly > 0 then
				local go = (1 - exp(-1.1 * fly * o.go)) / 1.1
				local v = V(o.x * 62, 14 + 34 * o.y, 104 + 40 * o.z)
				at = V(LAND.X + o.x * 58, 3 + 46 * o.y, -82 + 14 * o.z) + v * go - V(0, 9 * fly * fly, 0)
				if t > T.burst then
					local f = drop(t, at)
					at -= V(0, 2.4 * sag(t, at) + 240 * f * f, 0)
				end
				dir, z = v, o.s * 2.6 * min(1, fly * 8) * (0.8 + 0.3 * sin(t * 14 + o.ph))
			end
			if at and z > 0.012 and (at - eye).Magnitude > 2.6 then
				o.p.Size = dir and V(z, z, z * (1.5 + 5 * exp(-1.6 * fly))) or V(z, z, z)
				o.p.CFrame = dir and CFrame.lookAt(FLOOR + at, FLOOR + at + dir) or CF(FLOOR + at) * ANG(t * o.go, o.ph + t, 0)
				o.p.Color = t < T.hit and mix(hex(i % 3 == 0 and "FFC8F6" or "A06BFF"), hex(i % 3 == 0 and "FFD08A" or "FF6A22"), red) or mix(hex("FFD27A"), hex(i % 3 == 0 and "FF5A1A" or "FF9A3A"), min(1, fly * 1.4))
			else
				o.p.CFrame = HIDE
			end
		end
	end

	local function stepFire(t, eye, inkOn)
		for _, o in clickFire do
			tongue(o, CF(FLOOR + V(o.x, -0.6, o.z)), inkOn and 0 or t - T.free + 0.02 - o.wait, 0.34, 0.3, t)
		end
		for _, o in wallFire do
			local u = t - (o.wave == 1 and T.boom - 0.1 or T.again - 0.02) - o.wait
			tongue(o, CF(FLOOR + V(o.x, -2, o.z)), inkOn and 0 or u, (o.wave == 1 and 0.75 or 0.95) - o.wait - (o.wave == 2 and T.again - 0.02 + 0.95 - T.burst - 0.02 or 0), o.wave == 1 and 0.5 or 0.4, t)
		end
		for _, o in boulders do
			local u = t - (o.wave == 1 and T.boom or T.again) - o.wait
			local slow = t > T.burst and 0.07 or 1
			-- после вспышки ядра повисают вместе со всем остальным
			local v = t > T.burst and u - (t - T.burst) * (1 - slow) or u
			local p = o.at + o.v * v - V(0, 46 * v * v, 0)
			if t > T.burst then
				local f = drop(t, p)
				p -= V(0, 3.2 * sag(t, p) + 230 * f * f, 0)
			end
			if u > 0 and v < 1.9 and p.Y > -7 and not inkOn then
				local cf = CF(FLOOR + p) * ANG(o.spin.X * v, o.spin.Y * v, o.spin.Z * v)
				o.h:set(cf, o.s)
				-- спереди тёмный камень, сзади его догоняет жар
				local dir = (o.v - V(0, 92 * v, 0)).Unit
				o.hot:set(cf - dir * o.s * 0.16, o.s * 0.95)
				lay(o.b, p - dir * o.s * 0.2, p - dir * min(o.s * 7, 60 * v), o.s * 0.8, 0.1, 0.9 * (1 - ss(T.burst, T.burst + 0.3, t)))
			else
				o.h:hide()
				o.hot:hide()
				show(o.b, false)
			end
		end
	end

	-- СЛЕД КЛИНКА: живёт только в замедлении, после разреза сразу тает
	local function stepTrail(n, t, inkOn)
		local mem = n.trail
		local on = inkOn and 0 or 1 - ss(T.slash + 0.02, T.slash + 0.12, t)
		-- точек может быть больше, чем лучей: делим весь путь на равные доли
		local last = #mem
		for i, o in trail do
			local a, b = 1 + (last - 1) * (i - 1) / #trail, 1 + (last - 1) * i / #trail
			if last > 2 and on > 0.02 then
				local function at(k, key)
					local j = clamp(math.floor(k), 1, last - 1)
					return mem[j][key]:Lerp(mem[j + 1][key], k - j)
				end
				local v, w = ((i - 1) / #trail) ^ 1.3, (i / #trail) ^ 1.3
				lay(o.thin, at(a, "at"), at(b, "at"), 0.02 + 0.09 * v, 0.02 + 0.09 * w, on * (0.2 + 1.1 * w))
				-- полоса лежит там, где прошло лезвие: поперёк пути и вдоль клинка
				local function band(q, key, wide, k)
					local p0, p1 = at(a, key), at(b, key)
					if (p1 - p0).Magnitude < 1e-3 then
						return show(q, false)
					end
					lay(q, p0, p1, wide * v, wide * w, k)
					for h, c in { [q.a0] = at(a, "across"), [q.a1] = at(b, "across") } do
						local x = (p1 - p0).Unit
						h.CFrame = CFrame.fromMatrix(h.CFrame.Position, x, c:Cross(x).Unit)
					end
				end
				band(o.edge, "far", mem[1].long * 0.32, on * 1.5 * w)
				band(o.wide, "mid", mem[1].long * 0.36, on * 1.1 * w)
			else
				show(o.thin, false)
				show(o.edge, false)
				show(o.wide, false)
			end
		end
	end

	-- ВСПЛЕСК СИЛЫ на щелчке ножен: чёрные молнии с горящим краем бьют от героя во все стороны, от него уходит ударная волна
	local HEART = V(0, 3.4, -0.2)
	local function rnd(i, k, s)
		return (sin(i * 127.1 + k * 311.7 + s * 74.7) * 43758.5453) % 1
	end
	-- молния от p0 до p1, повёрнута плоскостью к камере
	local function strike(o, p0, p1, eye, fat, core, rim)
		local y = (p1 - p0).Unit
		local x = y:Cross(eye - (p0 + p1) / 2)
		x = x.Magnitude > 1e-3 and x.Unit or V(1, 0, 0)
		local cf, len = CFrame.fromMatrix(FLOOR + p0, x, y, x:Cross(y)), (p1 - p0).Magnitude
		o.h:set(cf, V(len * fat, len, len * fat))
		o.rim:set(cf, V(len * fat, len, len * fat * 0.6))
		o.h:paint(core)
		o.rim:paint(rim)
	end
	local function stepBurst(n, t, inkOn)
		local eye = n.eye
		local f = inkOn and inked.bolt and inked or nil
		local u = t - T.free
		if not eye then
			return
		end
		local cam = CFrame.lookAt(eye, n.look or HEART)
		-- перед щелчком у устья ножен уже потрескивает
		local eve = ss(T.click - 0.2, T.click - 0.03, t) * (t < T.click and 1 or 0)
		for i, o in bolts do
			local on = false
			if f then
				-- в кадрах тушью: в плоскости экрана, от рукояти или от груди до самых краёв
				local close = f.bare
				local c = close and n.guard or HEART
				local far = (c - eye).Magnitude
				local many = close and 6 or 11
				if i <= many then
					local a = (i + 0.7 * rnd(i, 1, f.seed)) / many * TAU
					local d = cam.RightVector * cos(a) * 1.5 + cam.UpVector * sin(a)
					local back = cam.LookVector * (i % 3 == 0 and -0.6 or 1.2)
					strike(o, c + back + d * far * 0.05, c + back + d * far * (0.55 + 0.65 * rnd(i, 2, f.seed)), eye, 1.3 + 0.9 * rnd(i, 3, f.seed), f.bolt, f.rim)
					on = true
				end
			elseif inkOn then
				on = false
			elseif eve > 0 and i <= 3 then
				local k = math.floor(n.real * 14 + i / 3)
				if rnd(i, k, 1) < 0.35 + 0.5 * eve then
					local J = n.rig.frames
					local c = J.handL.Position:Lerp(J.handR.Position, 0.45) - FLOOR + (eye - n.guard).Unit * 0.5
					local d = (V(rnd(i, k, 2) - 0.5, rnd(i, k, 3) - 0.35, rnd(i, k, 4) - 0.8)).Unit
					strike(o, c, c + d * (0.5 + 0.9 * eve * rnd(i, k, 5)), eye, 1.6, hex("1A0430"), hex("E08CFF"))
					on = true
				end
			elseif u >= 0 and u < 0.62 then
				-- каждая живёт около десятой доли секунды и бьёт в новое место. К концу их всё меньше
				local beat = u / 0.1 + i * 0.37
				local k = math.floor(beat)
				if rnd(i, k, 6) < 0.85 - 1.1 * u then
					local a = rnd(i, k, 7) * TAU
					local d = V(cos(a), 0, sin(a))
					local r0, r1 = 0.9 + 6 * u, 7 + 13 * rnd(i, k, 8) * (0.5 + u)
					local p0, p1
					if i % 5 < 2 then
						-- ползёт по земле
						p0, p1 = d * r0 + V(0, 0.35, 0), d * (r1 * 1.3) + V(0, 0.25, 0)
					else
						local up = 0.15 + 1.1 * rnd(i, k, 9)
						p0 = HEART + (d + V(0, up * 0.6, 0)).Unit * r0
						p1 = HEART + (d + V(0, up, 0)).Unit * r1
					end
					-- мимо камеры и не перед лицом героя
					local ahead = ((p1 - p0) * V(1, 0, 1)).Unit:Dot(((eye - HEART) * V(1, 0, 1)).Unit)
					if ahead < 0.45 and (p1 - eye).Magnitude > 7 and ((p0 + p1) / 2 - eye).Magnitude > 6 then
						local hot = 1 - (beat - k)
						strike(o, p0, p1, eye, (1 + 0.8 * rnd(i, k, 10)) * (0.4 + 0.6 * hot), hex("0A0014"), mix(hex("8A2CFF"), i % 2 == 0 and hex("FF3E96") or hex("E9A6FF"), hot))
						on = true
					end
				end
			end
			if not on then
				o.h:hide()
				o.rim:hide()
			end
		end
		for i, h in gales do
			local w = u - (i - 1) * 0.09
			if f and f.gale and i == 1 then
				local z = 4.6 * f.gale
				h:paint(f.fg)
				h:alpha(0)
				h:set(CF(FLOOR + HEART) * cam.Rotation * ANG(0, 0, f.turn * 2) * CF(0, 0, -2.5), V(z, z, z))
			elseif w > 0 and w < 0.42 and not inkOn then
				local k = 1 - (1 - w / 0.42) ^ 2.4
				local z = 4 + (i == 1 and 40 or 27) * k
				h:paint(WHITE)
				h:alpha(math.floor((0.05 + 0.95 * ss(0.12, 0.42, w)) * 20) / 20)
				h:set(CF(FLOOR + HEART) * cam.Rotation * ANG(0, 0, i * 2 + 0.6 * k) * CF(0, 0, -4 - 10 * k), V(z, z, z))
			else
				h:hide()
			end
		end
	end

	-- пузырь радиуса r вокруг точки p на земле: три дуги, лицом к камере
	local function bubble(o, p, r, w, k, eye)
		if k < 0.015 then
			for _, b in o do
				show(b, false)
			end
			return
		end
		local to = (eye - p) * V(1, 0, 1)
		local side = V(to.Z, 0, -to.X).Unit
		for i, b in o do
			local d = i == 3 and r - w * 0.7 or r
			local wide = i == 1 and w * 2 or i == 2 and w * 0.34 or w * 1.5
			lay(b, p - side * d, p + side * d, wide, wide, i == 3 and 1 or k * (i == 1 and 1.15 or 0.9))
			b.a0.CFrame = CFrame.fromMatrix(p - side * d, V(0, 1, 0), side)
			b.a1.CFrame = CFrame.fromMatrix(p + side * d, V(0, -1, 0), side)
			b.b.CurveSize0, b.b.CurveSize1 = d * 4 / 3, d * 4 / 3
			if i == 3 then
				-- тёмный луч гаснет не яркостью, а прозрачностью
				local step = math.floor((1 - 0.8 * min(1, k)) * 20) / 20
				if b.step ~= step then
					b.step, b.b.Transparency = step, fade(min(1, step + 0.15), step, min(1, step + 0.15))
				end
			end
		end
	end
	local function stepTaps(t, eye, inkOn)
		-- сейчас живут не больше двух толчков
		local last
		for i, o in TAPS do
			if t >= o.at then
				last = i
			end
		end
		for j, d in domes do
			local i = last and last - (last - j) % 2
			local o = i and i >= 1 and TAPS[i]
			local u = o and t - o.at or -1
			local r = o and swell(o, max(0, u)) or 1
			bubble(d, o and o.p or Vector3.zero, r, 0.5 + 0.12 * r, u > 0 and u < 0.62 and not inkOn and (0.45 + 0.55 * o.k) * (1 - u / 0.62) ^ 1.3 or 0, eye)
		end
		local o = last and TAPS[last]
		local u = o and t - o.at or -1
		-- тяжесть приходит сверху чуть раньше трости и ложится вместе с ней
		local come = TAPS[(last or 0) + 1]
		if come and t > come.at - 0.12 then
			o, u = come, t - come.at
		end
		for _, f in falls do
			local q = (u + 0.12 - f.wait) / 0.26
			if q > 0 and q < 1 and o and not inkOn then
				local y = 24 * (1 - q) ^ 1.6
				local p = o.p + f.at
				-- не перед самой камерой
				local clear = ss(4, 9, (V(p.X, eye.Y, p.Z) - eye).Magnitude)
				lay(f.b, p + V(0, y + f.len, 0), p + V(0, y, 0), f.w, f.w * 1.3, 2.4 * (0.5 + 0.5 * o.k) * sin(PI * q) * clear)
			else
				show(f.b, false)
			end
		end
		u = last and t - TAPS[last].at or -1
		o = last and TAPS[last]
		for _, c in cracks do
			local hot = u > 0 and u < 0.8 and (1 - u / 0.8) ^ 1.4 * (o.at < T.hit and 1 - ss(T.hit, T.boom, t) or 1) or 0
			if hot > 0.02 and not inkOn then
				local z = (0.45 + 0.75 * o.k) * (1 - exp(-20 * u))
				c.h:set(CF(FLOOR + o.p + V(0, 0.14, 0)) * ANG(0, c.a + last, 0) * CF(0, 0, -0.15), V(c.w * z * (0.12 + 0.88 * hot), 0.12, c.len * z))
				c.h:paint(mix(hex("3A1490"), hex("9A48FF"), hot * 1.2))
			else
				c.h:hide()
			end
		end
	end

	-- ВЗРЫВ: ударный фронт, столб света, клубы огня и вал, который обтекает героя
	local function stepBlast(t, eye, inkOn)
		local u, v = t - T.boom, t - T.again
		local calm = 1 - ss(T.burst - 0.05, T.burst + 0.22, t)
		-- фронт: воздух срывается с места удара и проходит сквозь камеру
		local r = 46 + 420 * u
		bubble(front2[1], V(LAND.X, 0, LAND.Z), r, 5 + 0.09 * r, u > 0 and u < 0.34 and not inkOn and 0.85 * (1 - u / 0.34) or 0, eye)
		shine(glare[1], V(LAND.X, 50, -178), 820, inkOn and 0 or calm * (1.5 * pulse(T.boom, 0.8, t) + 1.2 * pulse(T.again, 0.8, t)))
		shine(glare[2], V(LAND.X, 40, -174), 430, inkOn and 0 or calm * (1.3 * pulse(T.boom, 0.32, t) + 0.9 * pulse(T.again, 0.3, t)))
		for i, b in pillar do
			-- вырвался с перелётом, сжался, второй залп снова раздул
			local k = u > 0 and (1 - exp(-22 * u)) * (0.62 + 0.75 * exp(-5 * u)) + (v > 0 and 0.55 * (1 - exp(-20 * v)) * exp(-3.5 * v) or 0) or 0
			k *= calm
			if k > 0.02 and not inkOn then
				local w = b.w * k * (1 + 0.05 * sin(t * (17 + i * 5) + i))
				lay(b, V(LAND.X, -6, LAND.Z - 24 - i), V(LAND.X, 30 + 430 * (1 - exp(-9 * u)), LAND.Z - 24 - i), w * 1.15, w * 0.9, b.k * min(1, k * 1.2))
			else
				show(b, false)
			end
		end
		for _, o in blast do
			local q = (o.wave == 1 and u or v) - o.wait
			if q > 0 and calm > 0.02 and not inkOn then
				-- разлетается рывком, дальше медленно катится и растёт
				local go = (1 - exp(-6 * q)) / 3.4 + 0.05 * q
				local z = o.s * (0.3 + 0.85 * (1 - exp(-13 * q)) + 0.24 * q) * (0.25 + 0.75 * calm)
				local cool = ss(0.12, 1, q)
				o.h:set(CF(FLOOR + o.at + o.v * go + V(0, 9 * q, 0)) * ANG(0, 0, o.turn + o.spin * q) * ANG(0, o.turn, 0), z)
				-- у сетки цвет в вершинах, краска его только гасит. Простой шар красим сами
				o.h:paint(mix(hex(meshed and "FFC488" or "FF7A1C"), hex(meshed and "945052" or "7E1C10"), math.floor(cool * 14) / 14))
				o.h:alpha(calm < 1 and math.floor((1 - calm) * 10) / 10 or 0)
			else
				o.h:hide()
			end
		end
		for _, o in flood do
			local q = u - 0.02 - o.wait
			local z = -76 + 250 * q
			if q > 0 and z < 40 and not inkOn then
				-- у героя вал расступается: гравитация держит его в стороне. Дальше обходит и камеру
				local way = o.x < 0 and -1 or 1
				local part2 = ss(-30, 2, z)
				local x = o.x + way * (way > 0 and 13 or 11) * part2 * exp(-(o.x / 17) ^ 2)
				local big = o.s * ss(0, 0.12, q) * (1 - 0.5 * ss(8, 40, z)) * (1 - 0.35 * part2 * exp(-(o.x / 20) ^ 2))
				blaze(o, t):set(CF(FLOOR + V(x, -0.6, z)) * ANG(o.lean, 0, -way * 0.4 * part2 * (1 - ss(6, 24, z))), V(big * o.w, big, big * 0.7))
			else
				snuff(o)
			end
		end
	end

	local function stepHero(n, t, inkOn)
		local J = n.rig.frames
		local hilt = (J.fistR or J.handR).Position - FLOOR
		local guard = hilt + V(-0.35, 0.05, -0.25)
		n.guard = guard
		-- ветер тянет плащ: после щелчка порыв, перед планетой всё сильнее
		local wind = max(0.3 * ss(0, 0.6, t) * (t < T.glint and 1 or 0), 0.45 * dusk(t) * (t < T.slash and 1 or 0), 0.9 * pulse(T.slash, 0.5, t), 1.5 * pulse(T.click, 1.2, t), 0.95 * pulse(T.open, 0.9, t), 0.75 * ss(T.star + 0.6, T.dark, t) * (1 - ss(T.dark, T.dark + 0.15, t)), 1.4 * pulse(T.boom, 1.4, t), t > T.burst and 0.8 - 0.35 * ss(T.burst + 0.3, T.len, t) + 0.12 * sin(t * 5) or 0)
		-- волны ветра от планеты бьют в плащ одна за другой
		local gust = blow(t, 0.08)
		-- свет ядра дует ему в спину, пока он идёт на камеру
		if t > T.burst then
			wind = max(wind, (0.62 + 0.14 * sin(t * 5.1)) * ss(T.burst, T.go, t), 1.5 * pulse(T.crush, 0.8, t))
		end
		n.rig.gust = max(n.rig.gust or 0, wind, 1.5 * abs(press(t, V(0, 0, t < T.go and 7 or 12))), 0.25 + 0.95 * gust > 0.3 and 0.25 + 0.95 * gust or 0)
		for _, o in drafts do
			-- полоса ветра проносится справа налево вместе с волной
			local best, k = 0, 0
			for _, g in GUSTS do
				local u = (t - g.at - 0.03 - o.late) / 0.42
				if u > 0 and u < 1 then
					best, k = u, g.k
				end
			end
			if k > 0 and not inkOn then
				local x = 46 - 92 * best
				local on = 0.16 * k * sin(PI * best) * (1 - ss(T.dark, T.dark + 0.1, t))
				lay(o.b, V(x + o.len / 2, o.y + 0.9, o.z), V(x - o.len / 2, o.y, o.z + o.bend), o.w, o.w * 1.3, on)
				o.b.b.CurveSize0, o.b.b.CurveSize1 = 0, 0
			else
				show(o.b, false)
			end
		end
		-- сила стягивается к рукояти, за миг до удара всё гаснет
		local still = min(t, T.glint)
		for _, o in pull do
			local u = (still - o.wait) / 0.44
			if u > 0 and u < 1 and t < T.cut and not inkOn then
				local d = o.far * (1 - u) ^ 1.5 + 0.35 * u
				o.h:set(CF(FLOOR + hilt) * ANG(0, o.a, 0) * o.tilt * ANG(0, 0, o.turn * u * u), V(d, d, d * 1.2 + 0.3))
				o.h:alpha(math.floor((1 - ss(0, 0.3, u)) * 12) / 12)
			else
				o.h:hide()
			end
		end
		for _, m in motes do
			local u = (still - m.wait) / 0.4
			if u > 0 and u < 1 and t < T.cut then
				local d = m.far * (1 - u ^ 1.6)
				local a = m.a + 1.9 * u
				local z = m.z * (0.4 + 0.6 * u)
				m.p.Size, m.p.CFrame = V(z, z, z), CF(FLOOR + hilt + V(cos(a) * d, m.y * d * 0.6, sin(a) * d)) * ANG(a, u * 5, 0)
			else
				m.p.CFrame = HIDE
			end
		end
		local charge = ss(0.1, T.glint, t) * (1 - 0.8 * ss(T.glint + 0.05, T.glint + 0.16, t)) * (1 - ss(T.cut - 0.12, T.cut, t))
		shine(streaks.hilt, hilt, 2 + 5 * charge, charge * 1.1)
		-- белый блик у гарды
		local g = ss(T.glint - 0.02, T.glint + 0.03, t) * (1 - ss(T.glint + 0.06, T.glint + 0.16, t))
		local spark = t >= T.click and t < T.click + 0.1 and pulse(T.click, 0.3, t) or 0
		if g + spark > 0.02 and n.eye then
			local at = guard
			glint:set(CFrame.lookAt(FLOOR + at + (n.eye - at).Unit * 0.7, FLOOR + n.eye) * ANG(0, 0, 0.2 + t), max(g * 1.9, spark * 1.5))
		else
			glint:hide()
		end
		-- КЛИНОК: свет течёт по лезвию
		local steel = n.rig.blades and n.rig.blades.R and n.rig.blades.R[1]
		local open = t >= T.glint and t < T.click
		if steel and open and not inkOn then
			local z = steel.Size.Z / 2
			local heel, tip = (steel.CFrame * CF(0, 0, z * (n.rig.held == "iai" and 0.95 or 0.4))).Position - FLOOR, (steel.CFrame * CF(0, 0, -z)).Position - FLOOR
			-- в ножнах светится только та часть, что уже вышла: сколько вышло, столько между кистями
			local mouth
			if n.rig.held == "iai" and n.rig.mouthAt then -- mouthAt считает поза: до первого её кадра его ещё нет
				local gap = max(0.02, (n.rig.mouthAt - FLOOR - heel):Dot((tip - heel).Unit))
				mouth = heel + (tip - heel).Unit * min(gap, (tip - heel).Magnitude)
				tip = mouth
			end
			local hot = max(ss(T.glint, T.glint + 0.12, t) * (t < T.slash and 1 or 0), pulse(T.slash, 0.7, t), 0.8 * pulse(T.flick + 0.16, 0.5, t), 0.35 + 0.5 * dusk(t) * (t > T.face and 1 or 0))
			lay(streaks.edge, heel, tip, 0.1 + 0.25 * hot, 0.05 + 0.12 * hot, hot)
			-- блик пробегает от рукояти к кончику после стряхивания, потом обратно к устью, пока клинок входит в ножны
			local q = mouth and 1 or t < T.face + 0.2 and ss(T.flick + 0.2, T.face - 0.05, t) or 1 - ss(T.face + 0.25, T.click - 0.18, t)
			local k = max(0.9 * sin(PI * ramp(T.flick + 0.2, T.face - 0.05, t)), (mouth or t > T.face + 0.2) and 1 or 0)
			shine(streaks.sheen, heel:Lerp(tip, q), 0.7 + 0.5 * k, k)
			shine(streaks.tip, tip, 1.4, mouth and 0 or max(1.2 * pulse(T.slash, 0.35, t), t < T.slash and 0.8 or 0))
			-- след: запоминаем, где был кончик, и тянем за ним нить
			local mem = n.trail
			if not mouth and t < T.slash + 0.02 and (not mem[1] or t - mem[#mem].t > 0.0034) and #mem < 400 then
				table.insert(mem, { t = t, at = tip, far = heel:Lerp(tip, 0.84), mid = heel:Lerp(tip, 0.5), across = (tip - heel).Unit, long = (tip - heel).Magnitude })
			end
		else
			show(streaks.edge, false)
			show(streaks.sheen, false)
			show(streaks.tip, false)
		end
		-- ВЗМАХ: мазок рисует себя сам. Голова дуги бежит за клинком, хвост рвётся на волоски и догоняет её
		stepTrail(n, t, inkOn)
		local u = (t - T.slash) / 0.3
		local flat = CF(FLOOR + V(0, 3.2, -0.3)) * ANG(-0.85, 0, 0) * ANG(0, 0, -0.42)
		local wide = 4.7 + 2.5 * (1 - (1 - clamp(u, 0, 1)) ^ 2.5)
		if meshed then
			local stage = u >= 0 and u < 1 and math.floor(u * #strokes) + 1 or 0
			for i, set in strokes do
				for _, h in set do
					if i == stage then
						h:set(flat * ANG(0, 0.12 - 0.3 * u, 0), V(wide, wide, wide))
					else
						h:hide()
					end
				end
			end
			-- эхо: второй мазок чуть позже, уже и под другим углом
			local v = (t - T.slash - 0.05) / 0.26
			local late = v >= 0 and v < 1 and not inkOn and math.floor(v * #echo) + 1 or 0
			for i, h in echo do
				if i == late then
					local z = 4.1 + 4.6 * (1 - (1 - v) ^ 2.5)
					h:set(flat * ANG(0.16, 0, 0.1) * ANG(0, 0.1 - 0.4 * v, 0), V(z, z * 0.6, z))
					h:alpha(math.floor((0.35 + 0.6 * v) * 20) / 20)
				else
					h:hide()
				end
			end
		elseif u >= 0 and u < 1 then
			local at = flat * ANG(0, 0.5 - 0.85 * (1 - (1 - u) ^ 3), 0)
			slash:set(at, V(wide, wide * (1 - ss(0.45, 1, u) * 0.9), wide))
			slash:alpha(0.85 * ss(0.55, 1, u))
			slashcore:set(at, V(wide * 1.02, wide * (1 - ss(0.2, 0.8, u) * 0.95), wide * 1.02))
			slashcore:alpha(ss(0.35, 0.85, u))
		else
			slash:hide()
			slashcore:hide()
		end
		-- волна уходит от взмаха через всю долину и режет столбы
		local w = (t - T.slash - 0.05) / 0.32
		if w >= 0 and w < 1 and not inkOn then
			local z = 7 + 170 * w ^ 1.35
			wave:set(CF(FLOOR + V(0, 3.2 + 13 * w, 0)) * ANG(0.03, 0, -0.05) * ANG(0, 2.6, 0), V(z, 9 + z * 0.16, z))
			wave:alpha(math.floor((0.1 + 0.9 * ss(0.25, 1, w)) * 24) / 24)
		else
			wave:hide()
		end
		-- сияние позади героя после щелчка
		local back = t >= T.click and 1 - ss(T.free + 0.2, T.free + 0.5, t) or 0
		shine(streaks.back, V(0, 8, 13), 42 * ss(T.free - 0.05, T.free + 0.12, t) + 1, back * 0.75)
		shine(streaks.back2, V(0, 3, 8), 22 * ss(T.free - 0.05, T.free + 0.08, t) + 1, back * 0.35)
		-- искра в разрыве, из неё выйдет планета
		local s = t >= T.star and t < T.star + 1.5 and ss(T.star, T.star + 0.14, t) * (1 - ss(T.star + 0.3, T.star + 1.4, t)) or 0
		if s > 0.01 and n.eye and not inkOn then
			local real, r0 = flight(t)
			local c, k = near(n.eye, real)
			local at = c - (c - n.eye).Unit * (r0 * k + 3)
			shine(streaks.star, at, 46 * s, 1.2)
			shine(streaks.star2, at, 130 * s, 0.9)
			lay(streaks.starW, at - V(130 * s, 0, 0), at + V(130 * s, 0, 0), 9 * s, 9 * s, 1.1)
		else
			show(streaks.star, false)
			show(streaks.star2, false)
			show(streaks.starW, false)
		end
	end

	-- СВЕТ: тень, солнце и лампы. Цвет в тени это половина настроения
	local function stepLight(n, t)
		local red = ss(T.star + 0.9, T.dark - 0.1, t)
		local dark = t < T.hit and ss(T.dark, T.dark + 0.16, t) or 0
		local open = pulse(T.open, 0.9, t)
		local ambient, sun = mix(hex("4A3E70"), hex("6A5AA8"), ss(T.open, T.star, t)), 0.55
		ambient = mix(ambient, hex("7C5A80"), red)
		if t >= T.hit then
			ambient = mix(hex("8E7690"), hex("6C567A"), ss(T.boom, T.burst, t)):Lerp(hex("8A7468"), ss(T.burst, T.burst + 0.3, t))
			sun = 0.4
		end
		ambient = mix(ambient, hex("100C1C"), dark)
		local slow = dusk(t)
		ambient = mix(ambient, hex("140E26"), 0.72 * slow)
		Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = ambient, ambient, n.light.b * sun * (1 - 0.9 * dark) * (1 - 0.5 * slow)
		local at = n.rig.frames.torso and n.rig.frames.torso.Position - FLOOR or V(0, 3, 0)
		local eye = n.eye or V(-4, 1, -8)
		local side = (eye - at) * V(1, 0, 1)
		side = side.Magnitude > 0.1 and side.Unit or V(0, 0, -1)
		-- свет рядом с камерой, чуть сбоку и сверху: лицо всегда видно
		local key = at + side * 6 + V(-side.Z, 0, side.X) * 4.5 + V(0, 4.5, 0)
		local late = t >= T.burst and 0.35 or 1
		light("key", key, (2.1 + 1.4 * open) * (1 - 0.88 * dark) * (1 - 0.45 * slow) * late, mix(hex("D9CCFF"), hex("FFB98A"), red * (t < T.hit and 0.25 or 0.1)))
		local rim = t < T.open and 3.2 or 2.6
		-- рыжий огонь красит фиолетовое кимоно в розовый: спереди подсвечиваем героя холодным
		light("rim", at - side * 6 + V(0, 5, 0), (rim + (t >= T.hit and 3.5 or 0)) * (1 - 0.9 * dark), t >= T.hit and mix(hex("FF8A3A"), hex("FFF3E0"), ss(T.burst, T.burst + 0.1, t)) or mix(hex("9A5CFF"), hex("FF6A2A"), red))
		local J = n.rig.frames
		local hilt = (J.fistR or J.handR).Position - FLOOR
		local p = t < T.slash and 4 * ss(0.05, T.glint, t) * (1 - 0.6 * ss(T.glint + 0.05, T.glint + 0.16, t)) or max(9 * pulse(T.slash, 0.3, t), 2.2 * slow, 10 * pulse(T.click, 1.3, t))
		local spot = V(0, 5, 5)
		for _, o in TAPS do
			if t >= o.at then
				p, spot = (t > T.burst and 2.6 or 6) * min(1, o.k) * pulse(o.at, 0.5, t), o.p + V(0, 2, 0.6)
			end
		end
		light("power", t < T.click and hilt + side * 0.8 or spot, p, hex("B45CFF"), t < T.slash and 14 or 44)
		light("sky", V(0, 26, -26), 3.2 * open + (t > T.open and 1.6 or 0) * (1 - dark) * (1 - red * 0.6) * (t < T.hit and 1 or 0), hex("A98BFF"))
		light("golem", GOLEM + V(-12, 16, 16), (t < T.hit and 2.6 or 1) * (1 - 0.9 * dark), mix(hex("A98BFF"), hex("FF7A3A"), red), 44)
		local fire = t >= T.boom and 5 + 5 * pulse(T.boom, 0.4, t) + 5 * pulse(T.again, 0.4, t) or 9 * red * (1 - dark)
		light("fire", V(12, 18, -38), fire, t >= T.burst and hex("FFE9CF") or hex("FF7A2A"))
		light("fire2", V(-20, 14, -20), fire * 0.8, t >= T.burst and hex("FFE0BC") or hex("FF5A1A"))
	end

	---------------------------------------------------------------------------
	-- звуки и тряска: каждая один раз
	local CUES = {
		{ 0.04, "w4" }, { T.glint, "k1", nil, 0.12 }, { T.glint + 0.1, "d4" }, { T.cut - 0.02, "k2" }, { T.slash, "c4", 0.25 }, { T.flick + 0.18, "k2" }, { T.face + 0.2, "d4" }, { T.click - 0.3, "w4" }, { T.click, "e4", 0.2 }, { T.click + 0.03, "c4" }, { T.click + 0.1, "h3", 0.25 }, { T.free, "u4" }, { T.open, "c4", 0.25 }, { T.open + 0.04, "g2" },
		{ T.hit, "c4", 0.25 }, { T.boom, "h4", 0.5 }, { T.again, "h3", 0.3 }, { T.burst, "x1", 0.25 }, { T.burst + 0.04, "u4" },
		{ T.boom + 0.05, "h2" }, { T.again + 0.05, "h2" }, { T.crush, "h4", 0.35 }, { T.crush + 0.2, "x1" },
	}
	for _, o in TAPS do
		table.insert(CUES, { o.at, "p4", 0.12 * o.k })
	end
	function D.start(n)
		n.light = { a = Lighting.Ambient, o = Lighting.OutdoorAmbient, b = Lighting.Brightness }
		n.eye = nil
		n.loops, n.trail, n.real = {}, {}, 0
		inked = nil
		D.step(n, 0, 0, 0)
	end
	function D.step(n, real)
		local t = T.at(real)
		n.real = real
		local id = n.hero.id
		for i, c in CUES do
			if t >= c[1] and not n[c] then
				n[c] = true
				if t - c[1] < 0.2 then
					Fx.heroSound(id, c[2])
					if c[3] then
						Fx.addShake(c[3])
					end
				end
			end
		end
		if t >= T.star + 0.2 and not n.roar then
			-- планета гудит всё громче, пока не погаснет свет
			n.roar = Fx.heroLoop(id, "f4") or {}
		end
		if t >= T.dark and n.roar and not n.hush then
			n.hush = true
			Fx.fadeLoop(n.roar, 0.15)
		end
		local f = frameAt(t)
		ink(n, f)
		local eye, inkOn = n.eye or V(-4.6, 1.15, -8.2), f ~= nil
		stepSky(t, eye, inkOn)
		stepGround(t, inkOn)
		stepColumns(t, inkOn)
		stepGolem(t, inkOn)
		stepPlanet(t, eye, inkOn)
		stepFire(t, eye, inkOn)
		stepSmoke(t, eye, inkOn)
		stepEmbers(t, eye, inkOn)
		stepHero(n, t, inkOn)
		stepBurst(n, t, inkOn)
		stepTaps(t, eye, inkOn)
		stepBlast(t, eye, inkOn)
		stepLight(n, t)
		drawInk(n, t)
		-- свечение экрана: сильнее там, где светится само небо или огонь
		local glow = max(0.5 * pulse(T.slash, 0.3, t), 0.35 * dusk(t), 0.8 * pulse(T.click, 1, t), 0.6 * pulse(T.open, 0.8, t), t >= T.boom and 0.45 or 0, t >= T.burst and 0.8 or 0, 0.7 * max(0, press(t)))
		if glow > 0.02 and not inkOn then
			Fx.keepGlow(glow, FLOOR + eye)
		end
	end
	function D.stop(n)
		Lighting.Ambient, Lighting.OutdoorAmbient, Lighting.Brightness = n.light.a, n.light.o, n.light.b
		if n.roar then
			Fx.fadeLoop(n.roar, 0.2)
		end
		ink(n, nil)
	end

	-- формы готовим заранее, по чуть-чуть: к первой ульте всё уже собрано. Не успели: сцена идёт из простых деталей
	D.prepare = Shapes.load
	function D.stale()
		return Shapes.ready and not meshed
	end
	return D
end
