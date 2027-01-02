-- МОДЕЛИ РЕЛИКВИЙ для Trinkets: 9 именных (у каждого героя его собственная вещь) и 20 обычных (по 4 на мир).
-- Только данные, кисти приходят из Trinkets. Место: около 4.4 студа в высоту, лицом к +Z. Главные детали первыми.
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M, PI = Enum.Material, math.pi
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local Bisento = require(script.Parent.BisentoMesh).build

-- skull, horn: череп и рог, их рисует Trinkets
return function(spike, heart, skull, horn)
	local Relic, Gear = {}, {}

	-- круг, лежащий плашмя (ось вверх)
	local function flat(b, cf, y, d, thick, color, mat, tr)
		return b.put("cyl", V3(thick, d, d), cf * CF(0, y, 0) * ANG(0, 0, PI / 2), color, mat, tr)
	end
	-- пятиконечная звезда
	local function star(b, cf, k, thick, color, mat)
		for i = 0, 4 do
			spike(b, cf * ANG(0, 0, i * PI * 2 / 5) * CF(0, 0.34 * k, 0), 0.42 * k, 0.86 * k, thick, i % 2 == 0 and color or color:Lerp(BLACK, 0.08), mat)
		end
		b.put("cyl", V3(thick * 1.04, 0.98 * k, 0.98 * k), cf * ANG(0, PI / 2, 0), color, mat)
	end
	-- месяц рогами вправо. from, to: углы дуги
	local function crescent(b, cf, r, w, thick, color, mat, n, open)
		n, open = n or 9, open or 0.3
		for i = 0, n - 1 do
			local k = (i + 0.5) / n
			local a = PI * open + k * PI * (2 - 2 * open)
			local wide = w * (0.16 + 0.84 * math.sin(k * PI))
			b.put("box", V3(wide, r * PI * (2 - 2 * open) / n * 1.12, thick), cf * ANG(0, 0, a) * CF(r - wide / 2, 0, 0), i % 2 == 0 and color or color:Lerp(BLACK, 0.07), mat)
		end
	end
	-- обмотка рукояти: ромбы
	local function wrap(b, cf, y0, y1, n, size, color, mat)
		for i = 0, n - 1 do
			b.put("box", V3(size, size, 0.1), cf * CF(0, y0 + (y1 - y0) * (n == 1 and 0.5 or i / (n - 1)), 0.2) * ANG(0, 0, PI / 4), color, mat)
		end
	end

	-- ИМЕННЫЕ --------------------------------------------------------------------
	-- Bozzo: соломенная шляпа с красной лентой
	function Relic.Bozzo(b)
		local straw, dark, red = hex("F2C64E"), hex("C98F26"), hex("D9301C")
		local at = CF(0, -0.15, 0) * ANG(0.44, 0, 0.14)
		flat(b, at, -0.72, 4.75, 0.2, dark, M.Fabric)
		flat(b, at, -0.66, 4.5, 0.2, straw, M.Fabric)
		flat(b, at, 0.1, 2.62, 1.5, straw, M.Fabric)
		flat(b, at, -0.28, 2.78, 0.72, red, M.Fabric)
		flat(b, at, 0.92, 2.36, 0.3, straw:Lerp(WHITE, 0.1), M.Fabric)
		flat(b, at, 1.12, 1.9, 0.24, straw:Lerp(WHITE, 0.18), M.Fabric)
		flat(b, at, 1.26, 1.15, 0.16, straw:Lerp(WHITE, 0.28), M.Fabric)
		flat(b, at, 0.52, 2.67, 0.08, dark, M.Fabric)
		flat(b, at, 0.76, 2.58, 0.08, dark, M.Fabric)
		flat(b, at, -0.6, 3.75, 0.2, dark:Lerp(straw, 0.45), M.Fabric)
		flat(b, at, -0.57, 3.6, 0.2, straw:Lerp(WHITE, 0.1), M.Fabric)
		flat(b, at, 0.06, 2.8, 0.08, red:Lerp(BLACK, 0.35), M.Fabric)
		flat(b, at, -0.52, 2.82, 0.1, red:Lerp(BLACK, 0.35), M.Fabric)
		-- плетение: лучи по полям
		for i = 0, 17 do
			local a = i / 18 * PI * 2
			b.put("box", V3(0.86, 0.06, 0.07), at * ANG(0, a, 0) * CF(1.82, -0.5, 0) * ANG(0, 0.25, -0.02), dark, M.Fabric)
		end
		-- узел ленты и хвостики, выбившаяся солома
		b.put("box", V3(0.5, 0.5, 0.3), at * ANG(0, 0.55, 0) * CF(0, -0.26, 1.42), red:Lerp(WHITE, 0.12), M.Fabric)
		b.put("box", V3(0.34, 1.05, 0.1), at * ANG(0, 0.42, 0) * CF(0, -0.42, 1.78) * ANG(-0.95, 0, -0.3), red, M.Fabric)
		b.put("box", V3(0.34, 1.2, 0.1), at * ANG(0, 0.72, 0) * CF(0, -0.42, 1.82) * ANG(-1.05, 0, 0.35), red:Lerp(BLACK, 0.18), M.Fabric)
		for _, q in { { 2.3, 0.3 }, { 2.75, -0.25 }, { -0.6, 0.2 } } do
			b.put("box", V3(0.62, 0.07, 0.07), at * ANG(0, q[1], 0) * CF(2.5, -0.62, 0) * ANG(0, q[2], 0.25), straw, M.Fabric)
		end
	end

	-- Tazo: три меча веером, связаны зелёным поясом
	function Relic.Tazo(b)
		local gold, cloth = hex("E9B43A"), hex("4FA83A")
		for i, q in { { 0.74, -0.42, hex("F4F1EA"), hex("DDE6EE"), hex("F7FBFF") }, { -0.74, 0.42, hex("33333C"), hex("9AA2B2"), hex("FF5A3C") }, { 0, 0, hex("C0242E"), hex("DDE6EE"), hex("F7FBFF") } } do
			local at = CF(0, -0.55, q[2]) * ANG(0, 0, q[1])
			b.put("box", V3(0.46, 2.0, 0.16), at * CF(0, 1.55, 0), q[4], M.Metal)
			spike(b, at * CF(0, 2.53, 0), 0.23, 0.6, 0.16, q[4], M.Metal)
			b.put("box", V3(0.13, 2.0, 0.2), at * CF(0.2, 1.55, 0), q[5], M.Neon)
			flat(b, at, 0.52, 0.92, 0.18, gold, M.Metal)
			b.put("cyl", V3(2.1, 0.4, 0.4), at * CF(0, -0.6, 0) * ANG(0, 0, PI / 2), q[3], M.Fabric)
			wrap(b, at, -0.6, -1.4, 3, 0.22, i == 1 and hex("3E8E46") or gold, M.Metal)
			flat(b, at, -1.68, 0.5, 0.2, gold, M.Metal)
		end
		-- зелёный пояс держит все три
		b.box(0, -0.55, 0, 0.92, 0.5, 1.4, cloth, M.Fabric, 0, 0, 0.06)
		b.ball(0.1, -0.55, 0.78, 0.52, cloth:Lerp(WHITE, 0.15), M.Fabric)
		b.box(0.38, -1.15, 0.85, 0.32, 1.1, 0.12, cloth, M.Fabric, 0.1, 0, 0.4)
		b.box(-0.12, -1.2, 0.85, 0.32, 1.0, 0.12, cloth:Lerp(BLACK, 0.2), M.Fabric, 0.1, 0, -0.18)
	end

	-- Skarn: скрипка со смычком, вокруг голубые огоньки души
	function Relic.Skarn(b)
		local wood, lit, black, ice = hex("9C3F16"), hex("D9742A"), hex("1D1A22"), hex("7FD8FF")
		local at = CF(-0.15, -0.35, 0) * ANG(0, 0, -0.3)
		local function disc(x, y, z, d, thick, color, mat)
			b.put("cyl", V3(thick, d, d), at * CF(x, y, z) * ANG(0, PI / 2, 0), color, mat)
		end
		disc(0, -0.95, 0, 2.5, 0.62, wood, M.Wood)
		disc(0, 0.55, 0, 1.95, 0.62, wood, M.Wood)
		b.put("box", V3(1.35, 1.3, 0.6), at * CF(0, -0.15, 0), wood, M.Wood)
		disc(0, -0.95, 0.04, 2.24, 0.62, lit, M.Wood)
		disc(0, 0.55, 0.04, 1.7, 0.62, lit, M.Wood)
		b.put("box", V3(1.12, 1.3, 0.62), at * CF(0, -0.15, 0.04), lit, M.Wood)
		b.put("box", V3(0.34, 2.5, 0.16), at * CF(0, 1.15, 0.5), black)
		b.put("box", V3(0.3, 1.5, 0.3), at * CF(0, 2, 0.3), wood, M.Wood)
		b.put("ball", V3(0.52, 0.52, 0.52), at * CF(0, 2.78, 0.3), wood:Lerp(WHITE, 0.08), M.Wood)
		b.put("box", V3(0.5, 0.75, 0.14), at * CF(0, -1.45, 0.42), black)
		b.put("box", V3(0.86, 0.16, 0.3), at * CF(0, -0.68, 0.48), hex("F0DDB0"), M.Wood)
		for _, s in { -1, 1 } do
			b.put("box", V3(0.1, 0.78, 0.06), at * CF(s * 0.5, -0.42, 0.36) * ANG(0, 0, s * 0.18), black)
			for k = 0, 1 do
				b.put("cyl", V3(0.4, 0.2, 0.2), at * CF(s * 0.3, 2.28 + k * 0.28, 0.3), black)
			end
		end
		for i = -1, 1 do
			b.put("box", V3(0.05, 3.5, 0.05), at * CF(i * 0.1, 0.35, 0.64), hex("F7FBFF"), M.Neon)
		end
		-- смычок поперёк
		local bow = CF(0.1, -0.55, 0.95) * ANG(0, 0, -1.02)
		b.put("cyl", V3(4.5, 0.14, 0.14), bow * ANG(0, 0, PI / 2), hex("5A2A12"), M.Wood)
		b.put("box", V3(0.09, 4.1, 0.05), bow * CF(-0.2, 0, 0), hex("F4EBD8"), M.Fabric)
		b.put("box", V3(0.34, 0.42, 0.16), bow * CF(-0.1, -1.95, 0), black)
		-- огоньки и нота
		for i, q in { { 1.75, 1.35, 0.62, 0.95 }, { -1.85, 0.75, 0.42, 0.65 } } do
			b.ball(q[1], q[2], 0.3, q[3], ice, M.Neon)
			spike(b, CF(q[1], q[2] + q[3] * 0.18, 0.3) * ANG(0, 0, i == 1 and -0.2 or 0.25), q[3] * 0.44, q[4], q[3] * 0.5, ice, M.Neon)
			b.ball(q[1], q[2] - 0.04, 0.42, q[3] * 0.6, WHITE, M.Neon)
		end
	end

	-- Tolm: маска пустого. Закатные полосы через глаз, оскал, один рог целый, второй обломан
	function Relic.Tolm(b)
		local bone, dark, pink, gold = hex("F6F2E6"), hex("120C14"), hex("FF3F72"), hex("FFB35C")
		b.disc(0, 0.25, 0, 3.4, 0.8, bone, M.SmoothPlastic)
		b.box(0, -1.05, 0.02, 2.3, 1.9, 0.78, bone, M.SmoothPlastic)
		b.box(0, -2.0, 0.06, 1.3, 0.6, 0.7, bone:Lerp(BLACK, 0.05), M.SmoothPlastic)
		for i, y in { 1.35, 0.85, -0.55, -1.05 } do -- полосы
			b.box(-0.72, y, 0.42, 0.62, 0.26, 0.14, i % 2 == 1 and pink or gold, M.SmoothPlastic, 0, 0, 0.18)
		end
		for _, s in { -1, 1 } do
			b.box(s * 0.75, 0.2, 0.44, 1.12, 0.52, 0.16, dark, M.SmoothPlastic, 0, 0, s * 0.36)
			b.box(s * 0.72, 0.18, 0.54, 0.44, 0.2, 0.12, pink, M.Neon, 0, 0, s * 0.36)
			spike(b, CF(s * 1.3, 0.55, 0.45) * ANG(0, 0, -s * 0.9), 0.16, 0.8, 0.16, pink, M.Neon)
			b.box(s * 0.75, 0.66, 0.5, 1.3, 0.24, 0.34, bone, M.SmoothPlastic, 0, 0, s * 0.36)
		end
		b.box(0, -1.32, 0.42, 1.9, 0.62, 0.16, dark, M.SmoothPlastic)
		for i = -2, 2 do -- оскал
			spike(b, CF(i * 0.36, -1.02, 0.52) * ANG(0, 0, PI), 0.17, 0.36, 0.2, WHITE, M.SmoothPlastic)
			spike(b, CF(i * 0.36, -1.62, 0.52), 0.17, 0.34, 0.2, bone, M.SmoothPlastic)
		end
		horn(b, CF(-1.15, 1.45, 0) * ANG(0, 0, 0.62), 1.05, -0.5, hex("E6DFCE"))
		b.box(1.2, 1.6, 0, 0.55, 0.75, 0.5, hex("E6DFCE"), M.SmoothPlastic, 0, 0, -0.62)
		b.box(0.55, 1.55, 0.44, 0.1, 0.7, 0.12, dark, M.SmoothPlastic, 0, 0, 0.35)
	end

	-- Neva: гребень из льда. Белая дуга с зубцами, сверху веер кристаллов, посередине снежинка
	function Relic.Neva(b)
		local ice, deep, snow = hex("8FE4FF"), hex("3E8FD6"), hex("F4FBFF")
		for i, q in { { 0, 2.5, 0 }, { 0.62, 1.95, 0.34 }, { -0.62, 1.95, 0.34 }, { 1.2, 1.35, 0.68 }, { -1.2, 1.35, 0.68 } } do
			local s = q[1] < 0 and 1 or -1
			spike(b, CF(q[1], 0.1, 0) * ANG(0, 0, s * q[3]), 0.52 - 0.05 * i, q[2], 0.42, i % 2 == 1 and ice or deep:Lerp(ice, 0.45), M.Glass)
			spike(b, CF(q[1], 0.1, 0.1) * ANG(0, 0, s * q[3]), 0.16, q[2] * 0.82, 0.3, snow, M.Neon)
		end
		for i = -3, 3 do -- дуга
			b.box(i * 0.56, -0.05 - i * i * 0.045, 0, 0.62, 0.62, 0.62, i % 2 == 0 and snow or snow:Lerp(ice, 0.35), M.SmoothPlastic, 0, 0, -i * 0.09)
		end
		for i = -4, 4 do -- зубцы
			spike(b, CF(i * 0.4, -0.3 - i * i * 0.03, 0) * ANG(0, 0, PI), 0.2, 1.75 - math.abs(i) * 0.12, 0.24, i % 2 == 0 and snow or ice, M.SmoothPlastic)
		end
		for i = 0, 2 do -- снежинка
			b.box(0, 0.02, 0.42, 0.13, 1.15, 0.12, WHITE, M.Neon, 0, 0, i * PI / 3)
		end
		b.disc(0, 0.02, 0.44, 0.42, 0.2, deep, M.Neon)
	end

	-- Korrag: каменное сердце в железных обручах, из трещин тлеет янтарь, в нём торчит обломок его меча
	function Relic.Korrag(b)
		local stone, dark, amber, pale, iron = hex("7A7064"), hex("4E463E"), hex("F0A52A"), hex("FFE7AE"), hex("8B93A0")
		-- две доли и острый низ
		b.ball(-0.72, 0.62, 0, 2.1, stone, M.Slate)
		b.ball(0.72, 0.62, 0, 2.1, stone:Lerp(BLACK, 0.1), M.Slate)
		b.box(0, -0.25, 0, 1.95, 1.95, 1.5, stone, M.Slate, 0, 0, PI / 4)
		b.box(0, -0.95, 0, 1.25, 1.25, 1.2, dark, M.Slate, 0, 0, PI / 4)
		-- янтарные трещины: ломаная сверху вниз с отростками
		for _, q in { { -0.15, 0.95, 0.8, 0.5 }, { 0.1, 0.35, 0.75, -0.55 }, { -0.1, -0.3, 0.8, 0.4 }, { 0.08, -0.95, 0.65, -0.3 }, { 0.75, 0.55, 0.8, -1.05 }, { -0.72, 0.1, 0.75, 1.0 }, { 0.5, -0.45, 0.6, -0.95 } } do
			b.box(q[1], q[2], 1.0, 0.17, q[3], 0.14, amber, M.Neon, 0, 0, q[4])
		end
		b.ball(0, 0.1, 0.92, 0.5, pale, M.Neon)
		-- обломок меча
		local at = CF(0.95, 1.35, -0.2) * ANG(0, 0, -0.62)
		b.put("box", V3(0.62, 1.7, 0.24), at, iron, M.Metal)
		b.put("box", V3(0.14, 1.7, 0.28), at * CF(-0.28, 0, 0), WHITE:Lerp(iron, 0.35), M.Metal)
		b.put("box", V3(0.95, 0.26, 0.42), at * CF(0, 0.95, 0), amber, M.Metal)
		b.put("cyl", V3(0.75, 0.3, 0.3), at * CF(0, 1.4, 0) * ANG(0, 0, PI / 2), hex("5B4236"), M.Fabric)
		-- обручи с заклёпками
		for _, s in { -1, 1 } do
			b.box(s * 0.05, -0.2, 0.92, 3.3, 0.3, 0.2, iron, M.Metal, 0, 0, s * 0.62)
			for _, x in { -1.2, 1.2 } do
				local r = CF(s * 0.05, -0.2, 1.06) * ANG(0, 0, s * 0.62) * CF(x, 0, 0)
				b.put("ball", V3(0.26, 0.26, 0.2), r, amber, M.Metal)
			end
		end
	end

	-- Tilda: посох погоды, на верхнем конце туча с молнией
	function Relic.Tilda(b)
		local blue, gold, cloud, zap = hex("2F7FD8"), hex("EDB740"), hex("E9F3FF"), hex("FFE03D")
		local at = CF(-0.25, -0.25, 0) * ANG(0, 0, -0.62)
		b.put("cyl", V3(4.3, 0.42, 0.42), at * ANG(0, 0, PI / 2), blue, M.SmoothPlastic)
		b.put("ball", V3(0.86, 0.86, 0.86), at * CF(0, -2.3, 0), gold, M.Metal)
		b.put("ball", V3(0.86, 0.86, 0.86), at * CF(0, 2.3, 0), gold, M.Metal)
		for _, y in { -1.85, -0.72, 0.72 } do
			flat(b, at, y, 0.66, 0.3, gold, M.Metal)
		end
		b.put("box", V3(0.1, 3.4, 0.1), at * CF(-0.08, 0, 0.2), blue:Lerp(WHITE, 0.55), M.SmoothPlastic)
		-- туча у верхнего конца
		for i, q in { { 1.05, 1.35, 0.35, 1.3 }, { 0.25, 1.15, 0.3, 1.05 }, { 1.85, 1.1, 0.3, 1 }, { 0.65, 1.78, 0.1, 1 }, { 1.5, 1.75, 0.1, 0.95 } } do
			b.ball(q[1], q[2], q[3], q[4], i > 3 and cloud or cloud:Lerp(hex("8FA6C8"), 0.22 * (i % 3)))
		end
		b.box(1.05, 0.95, 0.42, 1.9, 0.5, 0.8, hex("A9BCD8"))
		-- молния
		b.box(1.18, 0.38, 0.55, 0.36, 0.95, 0.24, zap, M.Neon, 0, 0, -0.45)
		b.box(1.02, -0.2, 0.55, 0.34, 0.8, 0.24, zap, M.Neon, 0, 0, 0.62)
		spike(b, CF(1.2, -0.42, 0.55) * ANG(0, 0, PI - 0.42), 0.2, 1.05, 0.24, hex("FFF3A0"), M.Neon)
		-- ветер вьётся вокруг древка
		for k = 0, 1 do
			local cf = at * CF(0, -1.3 + k * 1.05, 0) * ANG(0.85, 0, k * 0.5)
			for i = 0, 8 do
				b.put("box", V3(0.05 + 0.17 * math.sin((i + 0.5) / 9 * PI), 0.44, 0.1), cf * ANG(0, 0, -PI + 0.15 + i * 0.36) * CF(1.02 - k * 0.12, 0, 0), hex("BFEBFF"), M.Neon)
			end
		end
	end

	-- Bramble: рогатка, в кожанке светится семя
	function Relic.Bramble(b)
		local wood, leaf, seed = hex("8A5228"), hex("4FCB4A"), hex("9BFF6B")
		b.rod(0, -1.35, 0, 2.1, 0.68, wood, M.Wood, PI / 2)
		for _, s in { -1, 1 } do
			b.beam(V3(0, -0.45, 0), V3(s * 1.3, 1.3, 0), 0.52, wood:Lerp(WHITE, s < 0 and 0.06 or 0), M.Wood)
			b.beam(V3(s * 1.3, 1.2, 0), V3(s * 1.42, 2.1, 0), 0.5, wood:Lerp(WHITE, 0.05), M.Wood)
		end
		b.ball(0, -0.42, 0, 0.78, wood, M.Wood)
		b.ball(0, 0.95, 1.2, 0.9, seed, M.Neon)
		for _, s in { -1, 1 } do
			b.beam(V3(s * 1.42, 1.85, 0.1), V3(s * 0.5, 0.92, 1.1), 0.24, hex("FFD84A"), M.SmoothPlastic)
			b.rod(s * 1.4, 1.82, 0, 0.3, 0.68, hex("E9B43A"), M.Metal, PI / 2 - s * 0.13)
			b.ball(s * 1.43, 2.15, 0, 0.52, wood:Lerp(WHITE, 0.14), M.Wood)
		end
		b.box(0, 0.88, 1, 1.25, 0.7, 0.4, hex("6E3E1E"), M.Fabric)
		-- росток из семени и повязка с клевером
		spike(b, CF(0.05, 1.3, 1.25) * ANG(0, 0, -0.75), 0.2, 0.78, 0.14, leaf, M.SmoothPlastic)
		spike(b, CF(-0.05, 1.3, 1.25) * ANG(0, 0, 0.75), 0.2, 0.7, 0.14, leaf:Lerp(WHITE, 0.15), M.SmoothPlastic)
		for i = 0, 3 do
			b.rod(0, -1.05 - i * 0.3, 0, 0.2, 0.8, i % 2 == 0 and hex("3E8E46") or hex("E9E2C8"), M.Fabric, PI / 2 + 0.1)
		end
		for i = 0, 3 do
			local cf = CF(0.62, -1.75, 0.5) * ANG(0, 0, i * PI / 2 + PI / 4 + 0.2)
			b.put("box", V3(0.36, 0.36, 0.14), cf * CF(0, 0.3, 0) * ANG(0, 0, PI / 4), leaf, M.SmoothPlastic)
			for _, s in { -1, 1 } do
				b.put("cyl", V3(0.14, 0.38, 0.38), cf * CF(s * 0.13, 0.44, 0) * ANG(0, PI / 2, 0), leaf:Lerp(WHITE, 0.14), M.SmoothPlastic)
			end
		end
	end

	-- Rukko: чёрный ботинок в огне, носком вправо
	function Relic.Rukko(b)
		local shoe, sole, navy, fire, hot = hex("22222E"), hex("4A2C1C"), hex("2E3150"), hex("FF6A14"), hex("FFD23D")
		local at = CF(0, 0.2, 0) * ANG(0, 0, -0.14)
		b.put("box", V3(1.25, 2, 1.3), at * CF(-1.05, -0.3, 0), shoe)
		b.put("box", V3(2.6, 0.7, 1.4), at * CF(-0.2, -1.02, 0), shoe)
		-- подъём: скос от щиколотки к носку, носок круглый
		b.put("wedge", V3(1.16, 1.15, 1.75), at * CF(0.42, -0.15, 0) * ANG(0, -PI / 2, 0), shoe:Lerp(WHITE, 0.07))
		b.put("cyl", V3(1.42, 1, 1), at * CF(1.12, -0.87, 0) * ANG(0, PI / 2, 0), shoe:Lerp(WHITE, 0.1))
		b.put("cyl", V3(1.36, 0.74, 0.74), at * CF(1.55, -1, 0) * ANG(0, PI / 2, 0), shoe:Lerp(WHITE, 0.16))
		b.put("box", V3(3.25, 0.2, 1.56), at * CF(0.2, -1.45, 0), sole, M.Wood)
		b.put("box", V3(0.95, 0.55, 1.48), at * CF(-0.98, -1.74, 0), sole:Lerp(BLACK, 0.2), M.Wood)
		-- штанина в полоску
		b.put("box", V3(1.55, 1.25, 1.6), at * CF(-1.05, 1.2, 0), navy, M.Fabric)
		for i = -1, 1 do
			b.put("box", V3(0.06, 1.27, 1.64), at * CF(-1.05 + i * 0.45, 1.2, 0), hex("7C86C8"), M.Fabric)
		end
		b.put("box", V3(1.62, 0.2, 1.68), at * CF(-1.05, 0.62, 0), navy:Lerp(BLACK, 0.35), M.Fabric)
		for i = 0, 2 do
			b.put("box", V3(0.14, 0.12, 1.22), at * CF(-0.18 + i * 0.36, 0.2 - i * 0.24, 0) * ANG(0, 0, -0.58), hex("E9EEF6"), M.Fabric)
		end
		b.put("box", V3(0.55, 0.12, 0.1), at * CF(1.1, -0.62, 0.72) * ANG(0, 0, -0.25), WHITE, M.Neon)
		-- языки пламени: сзади большие, спереди малые от подошвы
		for i, q in { { -1.75, -1.3, 0.62, 2.7, 0.42, -0.5 }, { -0.9, -0.6, 0.6, 3, 0.18, -0.95 }, { 0.35, -0.7, 0.55, 2.3, -0.12, -0.9 }, { 1.45, -1, 0.5, 1.9, -0.35, -0.7 } } do
			local cf = CF(q[1], q[2], q[6]) * ANG(0, 0, q[5])
			spike(b, cf, q[3], q[4], 0.3, fire, M.Neon)
			spike(b, cf * CF(0, 0, 0.14), q[3] * 0.55, q[4] * 0.7, 0.3, hot, M.Neon)
		end
		for i, q in { { -1.6, 0.4, 1.05, 0.35 }, { -0.65, 0.34, 0.8, 0.1 }, { 0.3, 0.38, 0.95, -0.15 }, { 1.15, 0.32, 0.75, -0.3 }, { 1.8, 0.26, 0.9, -0.55 } } do
			spike(b, at * CF(q[1], -1.62, 0.86) * ANG(0, 0, q[4]), q[2], q[3], 0.16, i % 2 == 0 and hot or fire, M.Neon)
		end
		for i, q in { { 1.75, 1.3, 0.3 }, { 0.75, 2.05, 0.24 }, { 2.15, 0.5, 0.2 } } do
			b.box(q[1], q[2], 0, q[3], q[3], q[3], i == 2 and hot or fire, M.Neon, i, i * 0.6, 0.4)
		end
	end

	-- Brannok: сжатый магмовый кулак в красном рукаве
	function Relic.Brannok(b)
		local rock, lava, hot, red, gold = hex("3A2C30"), hex("FF5A12"), hex("FFC14A"), hex("9C1722"), hex("F2C14B")
		b.box(0, 0.25, 0, 2.5, 2.1, 1.7, lava, M.Neon)
		for i = 0, 3 do
			local x = -0.98 + i * 0.65
			local up = (i == 1 or i == 2) and 0.14 or 0
			b.box(x, 0.98 + up, 0.5, 0.56, 1.0, 1.5, rock:Lerp(WHITE, 0.04 * (i % 2)), M.Basalt, 0.1)
			b.box(x, 0.12, 0.98, 0.54, 0.86, 0.62, rock:Lerp(BLACK, 0.12 * (i % 2)), M.Basalt, -0.08)
		end
		b.box(0.35, -0.52, 1.12, 1.95, 0.6, 0.62, rock:Lerp(WHITE, 0.08), M.Basalt, 0, 0, 0.2)
		b.box(-1.18, -0.35, 0.35, 0.5, 1.05, 1.3, rock, M.Basalt, 0, 0, 0.1)
		b.box(0, 0.1, -0.7, 2.55, 2.3, 0.7, rock, M.Basalt)
		-- рукав: красное сукно, золотая кайма
		b.rod(0, -1.72, 0, 0.95, 2.45, red, M.Fabric, PI / 2)
		b.rod(0, -1.24, 0, 0.26, 2.66, gold, M.Metal, PI / 2)
		b.rod(0, -2.16, 0, 0.18, 2.6, gold, M.Metal, PI / 2)
		-- трещины с лавой на пальцах
		for i, q in { { -0.98, 1.15, 1.27, 0.5, 0.5 }, { -0.33, 1.42, 1.27, 0.55, -0.4 }, { 0.32, 1.1, 1.27, 0.5, 0.35 }, { 0.97, 1.05, 1.27, 0.48, -0.5 }, { 0.1, -0.5, 1.44, 0.7, 1.35 }, { 0.9, -0.36, 1.44, 0.5, 0.9 } } do
			b.box(q[1], q[2], q[3], 0.13, q[4], 0.08, i % 2 == 0 and hot or lava, M.Neon, 0, 0, q[5])
		end
		-- лава стекает вниз и пышет сверху
		for _, q in { { -1.05, -0.8, 0.95, 0.17, 0.95 }, { 1.2, -0.8, 0.8, 0.15, 0.7 } } do
			spike(b, CF(q[1], q[2], q[3]) * ANG(0, 0, PI), q[4], q[5], 0.26, lava, M.Neon)
		end
		for i, q in { { -0.95, 1.4, 0.34, 0.8, 0.25 }, { -0.25, 1.55, 0.42, 1.15, -0.06 }, { 0.5, 1.5, 0.36, 0.9, -0.16 }, { 1.05, 1.35, 0.28, 0.65, -0.35 } } do
			spike(b, CF(q[1], q[2], -0.1) * ANG(0, 0, q[5]), q[3], q[4], 0.4, i % 2 == 0 and hot or lava, M.Neon)
		end
		b.box(1.75, 1.75, 0.2, 0.28, 0.28, 0.28, hot, M.Neon, 0.5, 0.6, 0.2)
		b.box(-1.75, 1.3, 0.3, 0.22, 0.22, 0.22, lava, M.Neon, 0.3, 0.2, 0.7)
	end

	-- Selka: трость, наполовину вынутый клинок, вокруг кольца тяжести и камни
	function Relic.Selka(b)
		local wood, steel, purple, pink = hex("6E3A22"), hex("E6ECFA"), hex("8A3DFF"), hex("D79BFF")
		local at = ANG(0, 0, -0.55)
		b.put("cyl", V3(2.35, 0.5, 0.5), at * CF(0, -1.35, 0) * ANG(0, 0, PI / 2), wood, M.Wood)
		b.put("box", V3(0.3, 1.5, 0.16), at * CF(0, 0.35, 0), steel, M.Metal)
		b.put("cyl", V3(1.3, 0.5, 0.5), at * CF(0, 1.65, 0) * ANG(0, 0, PI / 2), wood:Lerp(WHITE, 0.05), M.Wood)
		b.put("box", V3(0.1, 1.5, 0.2), at * CF(0.12, 0.35, 0), WHITE, M.Neon)
		flat(b, at, 1.02, 0.66, 0.18, hex("EDB740"), M.Metal)
		flat(b, at, -0.24, 0.62, 0.18, hex("EDB740"), M.Metal)
		flat(b, at, 2.3, 0.58, 0.2, hex("EDB740"), M.Metal)
		flat(b, at, -2.5, 0.42, 0.24, hex("9AA6B2"), M.Metal)
		-- кольца тяжести
		b.ring(0, 0, 0, 1.62, 18, 0.2, 0.2, purple, M.Neon, 1.2, 0.35)
		b.ring(0.05, 0.1, 0, 1.18, 14, 0.12, 0.12, pink, M.Neon, 1.2, 0.35)
		for i = 0, 2 do
			b.put("cyl", V3(0.14, 0.58, 0.58), at * CF(0, 1.35 + i * 0.3, 0) * ANG(0, 0, PI / 2 + 0.25), purple:Lerp(BLACK, 0.35), M.Fabric)
		end
		-- камни висят в воздухе
		for i, q in { { -1.55, 1.25, 0.4, 0.78 }, { 1.7, -1.05, 0.5, 0.7 }, { -1.1, -0.25, 1.35, 0.42 }, { 1.05, 0.75, 1.3, 0.38 }, { -2, -0.75, 0, 0.4 } } do
			b.box(q[1], q[2], q[3], q[4], q[4] * 0.85, q[4], hex("6D6480"):Lerp(BLACK, 0.12 * (i % 3)), M.Slate, i * 0.8, i * 0.5, i)
			b.box(q[1], q[2] - q[4] * 0.42, q[3], q[4] * 0.4, q[4] * 0.3, q[4] * 0.4, purple, M.Neon, i * 0.8, i * 0.5, i)
		end
	end

	-- Hodrek: верх его бисенто, профиль тот же, что у самого оружия (BisentoMesh)
	function Relic.Hodrek(b)
		local steel, edge, gold, cord, wood = hex("8FA3BA"), hex("FFFFFF"), hex("E9B24A"), hex("4A3A5C"), hex("2A2033")
		local rows, base, k = Bisento.blade, Bisento.base, 3.35 / (Bisento.tip - Bisento.base) -- длина под размер иконки
		local at = CF(-0.62, -0.72, 0) * ANG(0, 0, -0.42)
		-- точка клинка: высота от гарды и место поперёк (лезвие слева)
		local function spot(y, z)
			return V3(z * 1.25, (y - base) * k, 0)
		end
		local function strip(p1, p2, wide, thick, color, mat)
			local d = p2 - p1
			b.put("box", V3(wide, d.Magnitude * 1.08, thick), at * CF((p1 + p2) / 2) * ANG(0, 0, math.atan2(-d.X, d.Y)), color, mat)
		end
		for i = 1, #rows - 2 do
			local p, q = rows[i], rows[i + 1]
			local w = ((p[4] - p[3]) + (q[4] - q[3])) / 2 * 1.25
			strip(spot(p[1], (p[3] + p[4]) / 2), spot(q[1], (q[3] + q[4]) / 2), math.max(0.1, w), 0.24, steel, M.Metal)
			strip(spot(p[1], (p[2] + p[3]) / 2), spot(q[1], (q[2] + q[3]) / 2), math.max(0.1, ((p[3] - p[2]) + (q[3] - q[2])) / 2 * 1.35), 0.14, edge, M.Neon)
		end
		-- острый кончик: сталь и светлая кромка из клиньев
		local r, tip = rows[#rows - 1], rows[#rows]
		for _, e in { { 3, 4, 0.24, steel, M.Metal, 0 }, { 2, 3, 0.14, edge, M.Neon, 0.04 } } do
			local p, q = spot(r[1], (r[e[1]] + r[e[2]]) / 2), spot(tip[1], tip[4])
			local d, half = q - p, (r[e[2]] - r[e[1]]) * 0.72
			for side = -1, 1, 2 do
				b.put("wedge", V3(e[3] - 0.01 * side, d.Magnitude + 0.1 + e[6], half), at * CF(p) * ANG(0, 0, math.atan2(-d.X, d.Y)) * CF(side * half / 2, d.Magnitude / 2, 0) * ANG(0, -side * PI / 2, 0), e[4], e[5])
			end
		end
		-- гарда, муфта, древко с кольцами
		b.put("box", V3(1.5, 0.22, 0.75), at * CF(0, -0.08, 0), gold, M.Metal)
		b.put("cyl", V3(0.5, 0.5, 0.5), at * CF(0, -0.42, 0) * ANG(0, 0, PI / 2), gold, M.Metal)
		b.put("cyl", V3(1.5, 0.36, 0.36), at * CF(0, -1.3, 0) * ANG(0, 0, PI / 2), wood, M.Wood)
		b.put("cyl", V3(0.75, 0.44, 0.44), at * CF(0, -1.45, 0) * ANG(0, 0, PI / 2), cord, M.Fabric)
		for _, y in { -1.04, -1.86 } do
			b.put("cyl", V3(0.13, 0.52, 0.52), at * CF(0, y, 0) * ANG(0, 0, PI / 2), gold, M.Metal)
		end
		-- дол и блик на стали
		for i = 3, 7 do
			local p, q = rows[i], rows[i + 1]
			strip(spot(p[1], p[4] - 0.2), spot(q[1], q[4] - 0.2), 0.12, 0.27, hex("4A5868"), M.Metal)
		end
	end

	-- ОБЫЧНЫЕ --------------------------------------------------------------------
	-- atk, оружие: клинком вверх и вправо
	local TILT = ANG(0, 0, -0.62)
	local function hilt(b, at, grip, metal, y)
		b.put("cyl", V3(1.15, 0.38, 0.38), at * CF(0, y - 0.72, 0) * ANG(0, 0, PI / 2), grip, M.Fabric)
		b.put("ball", V3(0.55, 0.55, 0.55), at * CF(0, y - 1.38, 0), metal, M.Metal)
	end
	function Gear.atk1(b)
		-- ржавая сабля
		local rust, brass = hex("C7783A"), hex("D9A441")
		local at = CF(-0.2, -0.3, 0) * TILT
		for i = 0, 4 do
			b.put("box", V3(0.62 + 0.1 * math.sin(i / 4 * PI), 0.78, 0.18), at * CF(3.6, -0.55, 0) * ANG(0, 0, -i * 0.17) * CF(-3.6, 0, 0), i % 2 == 0 and hex("B9BEC6") or rust, M.CorrodedMetal)
		end
		spike(b, at * CF(3.6, -0.55, 0) * ANG(0, 0, -0.78) * CF(-3.58, 0, 0), 0.32, 0.8, 0.18, hex("B9BEC6"), M.CorrodedMetal)
		hilt(b, at, hex("5A3420"), brass, -1.05)
		b.put("box", V3(1.35, 0.24, 0.6), at * CF(0.05, -1.05, 0), brass, M.Metal)
		for i = 0, 3 do
			local a = -0.95 + i * 0.62
			b.put("box", V3(0.18, 0.55, 0.42), at * CF(0.02, -1.72, 0) * ANG(0, 0, a) * CF(0.75, 0, 0), brass:Lerp(BLACK, 0.12 * (i % 2)), M.Metal)
		end
	end
	function Gear.atk2(b)
		-- меч из клыка: пила из зубов по спинке, вдоль клинка горит дух, вместо гарды рогатый череп
		local bone, soul, night = hex("F4F1E6"), hex("2FF0C8"), hex("1E2A3E")
		local at = CF(-0.2, -0.35, 0) * TILT
		for i = 0, 5 do
			local c = at * CF(4.4, -0.2, 0) * ANG(0, 0, -i * 0.135) * CF(-4.4, 0, 0)
			b.put("box", V3(1.15 - i * 0.1, 0.72, 0.3), c, i % 2 == 0 and bone or bone:Lerp(BLACK, 0.07), M.SmoothPlastic)
			b.put("box", V3(0.2, 0.66, 0.42), c * CF(0.16, 0, 0), soul, M.Neon)
			spike(b, c * CF(-0.48 + i * 0.05, 0.1, 0) * ANG(0, 0, 1.15), 0.24, 0.72 - i * 0.06, 0.24, i % 2 == 0 and WHITE or bone, M.SmoothPlastic)
		end
		spike(b, at * CF(4.4, -0.2, 0) * ANG(0, 0, -0.75) * CF(-4.38, 0, 0), 0.32, 1.0, 0.28, WHITE, M.SmoothPlastic)
		hilt(b, at, night, hex("C9D6E6"), -1.15)
		skull(b, at * CF(0, -0.78, 0.25), 0.78, soul, bone)
		for _, s in { -1, 1 } do
			horn(b, at * CF(s * 0.5, -0.62, 0.1) * ANG(0, 0, -s * 1.35), 0.62, s * 0.55, hex("CFC9B8"))
		end
	end
	function Gear.atk3(b)
		-- чёрный камень с неба вместо клинка
		local rock, glow = hex("7A7F98"), hex("7DFF6B")
		local at = CF(-0.15, -0.3, 0) * TILT
		for i, q in { { 0, 0, 1.25, 1.3 }, { 0.1, 0.95, 1.4, 1.2 }, { -0.05, 1.8, 1.2, 1.1 } } do
			b.put("box", V3(q[3], q[4], 0.55), at * CF(q[1], q[2], 0) * ANG(0, 0.1 * i, (i - 2) * 0.12), rock:Lerp(BLACK, 0.12 * (i % 2)), M.Rock)
		end
		spike(b, at * CF(0, 2.2, 0), 0.58, 0.95, 0.5, rock, M.Rock)
		for i, q in { { -0.15, -0.1, 0.95, 0.35 }, { 0.15, 0.65, 0.9, -0.45 }, { -0.08, 1.35, 0.9, 0.4 }, { 0.12, 2.05, 0.8, -0.3 } } do
			b.put("box", V3(0.2, q[3], 0.66), at * CF(q[1], q[2], 0) * ANG(0, 0, q[4]), i % 2 == 0 and glow:Lerp(WHITE, 0.4) or glow, M.Neon)
		end
		b.put("box", V3(1.75, 0.34, 0.62), at * CF(0, -0.85, 0), hex("D9703A"), M.Metal)
		hilt(b, at, hex("4A4C5C"), hex("D9703A"), -0.9)
		b.box(1.75, -0.4, 0.2, 0.4, 0.4, 0.4, glow, M.Neon, 0.5, 0.6, 0.2)
		b.box(-1.2, 1.5, 0.1, 0.5, 0.5, 0.5, rock, M.Rock, 0.4, 0.2, 0.6)
	end
	function Gear.atk4(b)
		-- коса, лезвие: месяц
		local at = CF(0.1, -0.1, 0) * ANG(0, 0, -0.42)
		b.put("cyl", V3(4.7, 0.3, 0.3), at * CF(0, -0.15, 0) * ANG(0, 0, PI / 2), hex("4A3A72"), M.Wood)
		crescent(b, at * CF(-0.75, 1.15, 0.05) * ANG(0, 0, PI + 0.95), 1.62, 0.9, 0.24, hex("DCEBFF"), M.SmoothPlastic, 9, 0.4)
		b.put("ball", V3(0.7, 0.7, 0.7), at * CF(0, 2.0, 0.05), hex("B18CFF"), M.Neon)
		for i = 0, 2 do
			flat(b, at, -1.9 + i * 0.35, 0.44, 0.14, hex("DCEBFF"), M.Metal)
		end
		star(b, at * CF(-0.75, 1.15, 0.3), 0.55, 0.2, hex("FFF27A"), M.Neon)
		b.box(1.55, 0.9, 0, 0.3, 0.3, 0.3, hex("FFF27A"), M.Neon, 0, 0, PI / 4)
		b.box(-1.7, -1.2, 0, 0.24, 0.24, 0.24, hex("FFF27A"), M.Neon, 0, 0, PI / 4)
	end
	function Gear.atk5(b)
		-- золотой меч с крыльями и нимбом
		local gold, lit = hex("FFC42E"), hex("FFF6CF")
		local at = CF(-0.1, -0.2, 0) * TILT
		b.put("box", V3(0.95, 2.6, 0.26), at * CF(0, 0.75, 0), gold, M.Metal)
		spike(b, at * CF(0, 2.05, 0), 0.475, 0.85, 0.26, gold, M.Metal)
		b.put("box", V3(0.32, 2.75, 0.36), at * CF(0, 0.85, 0), WHITE, M.Neon)
		b.put("box", V3(0.62, 0.62, 0.6), at * CF(0, -0.75, 0) * ANG(0, 0, PI / 4), hex("FF5CC8"), M.Neon)
		hilt(b, at, hex("3A2C58"), gold, -0.95)
		for _, s in { -1, 1 } do
			for i = 0, 2 do
				spike(b, at * CF(s * 0.25, -0.7 - i * 0.2, 0.05 * i) * ANG(0, 0, -s * (0.95 + i * 0.38)), 0.3, 1.75 - i * 0.35, 0.24, i == 0 and lit or gold:Lerp(hex("E8930C"), 0.3 * i), M.Metal)
			end
		end
		local halo = at * CF(0, 1.55, 0) * ANG(1.2, 0, 0)
		for i = 0, 11 do
			b.put("box", V3(0.14, 0.52, 0.14), halo * ANG(0, 0, i / 12 * PI * 2) * CF(0.95, 0, 0), lit, M.Neon)
		end
	end

	-- hp, броня
	function Gear.hp1(b)
		-- капитанский камзол
		local navy, gold, red = hex("26407A"), hex("F2C14B"), hex("B3202A")
		b.box(0, 0.1, 0, 2.3, 2.6, 1.1, navy, M.Fabric)
		b.box(0, -1.55, 0, 2.7, 1, 1.2, navy:Lerp(BLACK, 0.1), M.Fabric)
		for _, s in { -1, 1 } do
			b.box(s * 1.55, 0.25, 0, 0.8, 2.2, 0.95, navy:Lerp(WHITE, 0.05), M.Fabric, 0, 0, s * 0.24)
			b.box(s * 1.8, -0.85, 0, 0.95, 0.42, 1.08, gold, M.Fabric, 0, 0, s * 0.24)
			b.box(s * 1.2, 1.45, 0, 1.15, 0.34, 1.2, gold, M.Metal, 0, 0, -s * 0.14)
			b.box(s * 0.42, 0.65, 0.58, 0.42, 1.7, 0.14, red, M.Fabric, 0, 0, -s * 0.22)
			for i = 0, 2 do
				b.box(s * (1.42 + i * 0.16), 1.12, 0.3 - i * 0.3, 0.13, 0.5, 0.2, gold:Lerp(BLACK, 0.12), M.Metal)
				b.ball(s * 0.72, 0.45 - i * 0.62, 0.58, 0.24, gold, M.Metal)
			end
		end
		b.box(0, 0.45, 0.56, 0.6, 1.9, 0.1, hex("F4F0E4"), M.Fabric)
		b.box(0, -0.98, 0.05, 2.45, 0.34, 1.2, hex("5A3420"), M.Fabric)
		b.box(0, -0.98, 0.66, 0.6, 0.5, 0.14, gold, M.Metal)
	end
	function Gear.hp2(b)
		-- костяной панцирь: рёбра обнимают чёрную пустоту, внутри горит чёрная луна, на плечах рогатые черепа
		local bone, night, glow = hex("F1EDE0"), hex("121828"), hex("9A5BFF")
		b.box(0, -0.35, -0.2, 2.3, 2.9, 0.8, night, M.Fabric)
		b.ball(0, 0.35, 0.35, 1.15, glow, M.Neon)
		b.box(0, -0.75, 0.62, 0.36, 1.5, 0.4, bone, M.SmoothPlastic)
		for i = 0, 3 do
			for _, s in { -1, 1 } do
				b.box(s * 0.72, 0.62 - i * 0.55, 0.58, 1.05 - i * 0.1, 0.26, 0.36, i % 2 == 0 and bone or bone:Lerp(BLACK, 0.08), M.SmoothPlastic, 0, s * 0.45, s * 0.34)
			end
		end
		for _, s in { -1, 1 } do
			skull(b, CF(s * 1.45, 1.0, 0.25) * ANG(0, s * 0.3, 0), 0.72, glow, bone)
			horn(b, CF(s * 1.75, 1.45, 0) * ANG(0, 0, -s * 0.75), 0.7, s * 0.6, hex("CFC9B8"))
			spike(b, CF(s * 0.6, -1.7, 0.1) * ANG(0, 0, PI - s * 0.12), 0.45, 1.0, 0.3, hex("7C1C30"), M.Fabric)
		end
		spike(b, CF(0, -1.7, 0.15) * ANG(0, 0, PI), 0.5, 1.3, 0.3, hex("5E1226"), M.Fabric)
		b.box(0, -1.65, 0.1, 2.2, 0.34, 1.0, hex("9FB2C8"), M.Metal)
	end
	function Gear.hp3(b)
		-- нагрудник из марсианского железа
		local iron, dark, glow = hex("C2562E"), hex("6E3422"), hex("FF9A3D")
		b.box(0, -0.1, -0.1, 2.5, 3, 1.1, dark, M.Metal)
		for _, s in { -1, 1 } do
			b.box(s * 0.68, 0.6, 0.45, 1.2, 1.25, 0.7, iron, M.CorrodedMetal, -0.08, s * 0.18, 0)
			b.ball(s * 1.72, 1.1, 0, 1.45, iron:Lerp(WHITE, 0.08), M.Metal)
			b.rod(s * 1.72, 0.72, 0, 0.3, 1.5, hex("D9A441"), M.Metal, PI / 2 + s * 0.3)
			spike(b, CF(s * 1.95, 1.62, 0) * ANG(0, 0, -s * 0.5), 0.3, 0.85, 0.5, hex("D9A441"), M.Metal)
			for i = 0, 1 do
				b.box(s * 0.52, -0.5 - i * 0.62, 0.45, 0.92, 0.52, 0.5, iron:Lerp(BLACK, 0.1 + 0.1 * i), M.CorrodedMetal)
			end
		end
		b.box(0, 0.35, 0.86, 0.72, 0.72, 0.4, glow, M.Neon, 0, 0, PI / 4)
		b.box(0, 0.35, 0.95, 0.38, 0.38, 0.4, WHITE, M.Neon, 0, 0, PI / 4)
		b.box(0, -1.62, 0.1, 2.2, 0.5, 1.2, hex("D9A441"), M.Metal)
	end
	function Gear.hp4(b)
		-- щит луны: месяц и звезда
		local blue, silver = hex("3A4488"), hex("DCEBFF")
		b.box(0, 0.6, 0, 3.4, 2.5, 0.4, silver, M.Metal)
		spike(b, CF(0, -0.62, 0) * ANG(0, 0, PI), 1.7, 1.9, 0.4, silver, M.Metal)
		b.box(0, 0.62, 0.1, 2.95, 2.1, 0.4, blue, M.SmoothPlastic)
		spike(b, CF(0, -0.42, 0.1) * ANG(0, 0, PI), 1.475, 1.6, 0.4, blue, M.SmoothPlastic)
		crescent(b, CF(-0.05, 0.3, 0.4), 1.12, 0.72, 0.3, hex("F4F8FF"), M.Neon, 9, 0.26)
		star(b, CF(0.55, 0.35, 0.42), 0.62, 0.24, hex("FFF27A"), M.Neon)
		b.box(0, 1.92, 0.05, 1.1, 0.5, 0.5, silver, M.Metal, 0, 0, 0)
		b.box(0, 1.98, 0.3, 0.42, 0.42, 0.3, hex("FF9BFF"), M.Neon, 0, 0, PI / 4)
		for _, s in { -1, 1 } do
			spike(b, CF(s * 1.45, 1.75, 0) * ANG(0, 0, -s * 0.35), 0.34, 0.75, 0.38, silver, M.Metal)
		end
	end
	function Gear.hp5(b)
		-- шлем пустоты: рога и горящая прорезь
		local dark, glow = hex("3D2F60"), hex("C06BFF")
		b.ball(0, 0.45, 0, 3, dark, M.Metal)
		b.box(0, -0.55, 0.15, 2.5, 1.7, 2.1, dark:Lerp(WHITE, 0.05), M.Metal)
		spike(b, CF(0, -1.3, 0.95) * ANG(0, 0, PI), 1, 0.95, 0.5, dark:Lerp(WHITE, 0.1), M.Metal)
		for _, s in { -1, 1 } do
			b.box(s * 0.62, 0.1, 1.42, 0.98, 0.36, 0.3, glow, M.Neon, 0, s * 0.2, s * 0.24)
			b.box(s * 0.6, 0.1, 1.5, 0.5, 0.14, 0.3, WHITE, M.Neon, 0, s * 0.2, s * 0.24)
			-- рог из трёх колен
			b.beam(V3(s * 1.15, 1.1, 0), V3(s * 2, 1.55, 0), 0.62, hex("5B4A80"), M.Slate)
			b.beam(V3(s * 1.95, 1.45, 0), V3(s * 2.25, 2.15, 0), 0.46, hex("6E5B98"), M.Slate)
			spike(b, CF(s * 2.24, 2.05, 0) * ANG(0, 0, s * 0.35), 0.2, 0.75, 0.36, hex("8A76B8"), M.Slate)
			b.box(s * 0.95, -0.95, 1.1, 0.62, 0.95, 0.42, dark:Lerp(glow, 0.16), M.Metal, 0, s * 0.35, s * 0.12)
		end
		b.box(0, 0.95, 1.2, 0.26, 1.7, 0.6, hex("5B4A80"), M.Metal, -0.35)
		b.box(0, 1.35, 1.2, 0.42, 0.42, 0.4, glow, M.Neon, -0.3, 0, PI / 4)
		b.box(0, -0.5, 1.28, 0.2, 1.1, 0.3, glow:Lerp(BLACK, 0.45), M.Neon)
	end

	-- skill, кольца: сначала украшение, потом ободок (телефон рисует только первые детали), в конце мелочи
	local function band(b, metal, mat, inner)
		b.box(0, 0.98, 0, 1.15, 0.42, 0.85, metal:Lerp(BLACK, 0.12), mat or M.Metal)
		b.ring(0, -0.6, 0, 1.45, 16, 0.42, 0.72, metal, mat or M.Metal)
		b.ring(0, -0.6, 0, 1.2, 12, 0.12, 0.76, inner or metal:Lerp(WHITE, 0.45), M.Metal)
	end
	function Gear.skill1(b)
		local gold = hex("FFCF33")
		b.disc(0, 1.55, 0.15, 1.95, 0.42, hex("B8720A"), M.Metal)
		b.disc(0, 1.55, 0.18, 1.6, 0.48, gold, M.Foil)
		for k = 0, 1 do
			b.box(0, 1.55, 0.2, 0.3, 1, 0.6, gold:Lerp(WHITE, 0.45), M.Neon, 0, 0, 0.35 + k * PI / 2)
		end
		band(b, hex("D9982A"))
	end
	function Gear.skill2(b)
		-- кольцо: пасть с клыками держит живой глаз, над ним рога
		local red, bone, dark = hex("FF3B5C"), hex("F1EDE0"), hex("140810")
		band(b, hex("5C6880"), M.Metal, red)
		b.disc(0, 1.45, 0.05, 2.0, 0.55, dark, M.SmoothPlastic)
		b.ball(0, 1.45, 0.4, 1.35, hex("FFE9E4"), M.SmoothPlastic)
		b.disc(0, 1.45, 0.86, 0.82, 0.5, red, M.Neon)
		b.box(0, 1.45, 1.14, 0.18, 0.7, 0.1, dark, M.SmoothPlastic)
		for i = -1, 1 do
			local y = math.sqrt(1 - (i * 0.6) ^ 2 * 0.95)
			spike(b, CF(i * 0.6, 1.45 + y, 0.62) * ANG(0, 0, PI - i * 0.2), 0.25, i == 0 and 0.42 or 0.66, 0.34, WHITE, M.SmoothPlastic)
			spike(b, CF(i * 0.6, 1.45 - y, 0.62) * ANG(0, 0, -i * 0.2), 0.25, i == 0 and 0.42 or 0.66, 0.34, bone, M.SmoothPlastic)
		end
		for _, s in { -1, 1 } do
			horn(b, CF(s * 0.85, 1.85, 0) * ANG(0, 0, -s * 0.7), 0.5, s * 0.6, bone)
		end
	end
	function Gear.skill3(b)
		b.disc(0, 1.55, 0.1, 1.95, 0.5, hex("8E4A34"), M.Metal)
		b.ball(-0.12, 1.65, 0.3, 1.25, hex("FFC8F0"))
		b.ball(0.45, 1.3, 0.35, 0.8, hex("8FF0FF"))
		b.ball(-0.42, 1.18, 0.35, 0.62, hex("FFE48F"))
		b.ball(0.38, 1.95, 0.3, 0.58, hex("B79BFF"))
		b.ball(-0.32, 1.9, 0.82, 0.24, WHITE, M.Neon)
		band(b, hex("B5745A"), M.Metal, hex("FFD7B0"))
		for i = 0, 7 do
			local a = i / 8 * PI * 2
			b.ball(math.cos(a) * 1, 1.55 + math.sin(a) * 1, 0.2, 0.3, hex("FFD7B0"), M.Metal)
		end
	end
	function Gear.skill4(b)
		star(b, CF(0, 1.6, 0.15), 1.22, 0.55, hex("FFE94D"), M.Neon)
		b.ball(0, 1.6, 0.35, 0.62, WHITE, M.Neon)
		band(b, hex("B9C2E8"))
		for _, s in { -1, 1 } do
			crescent(b, CF(s * 0.98, 0.85, 0.1) * ANG(0, 0, s < 0 and -0.4 or PI + 0.4), 0.46, 0.3, 0.3, hex("DCEBFF"), M.SmoothPlastic, 6, 0.3)
		end
	end
	function Gear.skill5(b)
		-- вместо камня чёрная дыра: раскалённый диск и дуга света над ней
		b.ball(0, 1.62, 0.1, 1.25, hex("0B0714"))
		b.disc(0, 1.62, 0.1, 2.5, 0.12, hex("FF5CC8"), M.Neon, 1.12, 0.28)
		b.disc(0, 1.62, 0.1, 2.05, 0.16, WHITE, M.Neon, 1.12, 0.28)
		band(b, hex("3A2C58"), M.Metal, hex("8A5CFF"))
		b.ring(0, 1.62, 0.05, 0.72, 14, 0.12, 0.12, hex("BFA6FF"), M.Neon)
		for _, s in { -1, 1 } do
			spike(b, CF(s * 0.62, 0.98, 0) * ANG(0, 0, -s * 0.75), 0.2, 0.85, 0.34, hex("5B4A80"), M.Metal)
		end
		b.box(1.35, 2.2, 0.2, 0.24, 0.24, 0.24, hex("7FA6FF"), M.Neon, 0, 0, PI / 4)
		b.box(-1.3, 1.05, 0.3, 0.2, 0.2, 0.2, hex("FF5CC8"), M.Neon, 0, 0, PI / 4)
	end

	-- luck, амулеты: шнурок петлёй и подвеска
	local function cord(b, color, bead)
		for i = 0, 11 do
			local a = PI * 0.08 + i / 11 * PI * 0.84
			b.put("box", V3(0.14, 0.5, 0.14), CF(0, 0.55, -0.15) * ANG(0, 0, a) * CF(1.45, 0, 0), color, M.Fabric)
		end
		for _, s in { -1, 1 } do
			b.beam(V3(s * 1.42, 0.95, -0.15), V3(s * 0.3, -0.1, 0), 0.14, color, M.Fabric)
			b.ball(s * 0.98, 0.52, -0.05, 0.42, bead, M.SmoothPlastic)
			b.ball(s * 0.66, 0.2, 0, 0.34, bead:Lerp(BLACK, 0.25), M.SmoothPlastic)
		end
	end
	function Gear.luck1(b)
		-- спил плавника, на нём вырезан якорь
		b.disc(0, -1, 0.1, 2.5, 0.6, hex("6B4A2C"), M.Wood, 0, 0)
		b.disc(0, -1, 0.14, 2.2, 0.62, hex("E0B87E"), M.Wood)
		cord(b, hex("CDB98A"), hex("C7783A"))
		local cut = hex("5A3818")
		b.box(0, -1, 0.44, 0.2, 1.35, 0.12, cut)
		b.box(0, -0.62, 0.44, 0.8, 0.18, 0.12, cut)
		b.ring(0, -0.28, 0.44, 0.2, 8, 0.1, 0.12, cut)
		for i = 0, 4 do
			b.put("box", V3(0.18, 0.34, 0.12), CF(0, -1.05, 0.44) * ANG(0, 0, -PI / 2 + (i - 2) * 0.48) * CF(0.62, 0, 0), cut)
		end
	end
	function Gear.luck2(b)
		-- рогатый череп на цепи: глаза горят луной, в зубах косточка, по бокам клыки
		local bone, moon, old = hex("F4F1E6"), hex("7FD0FF"), hex("CFC9B8")
		skull(b, CF(0, -0.75, 0.2), 1.25, moon, bone)
		for _, s in { -1, 1 } do
			horn(b, CF(s * 0.8, -0.05, 0.1) * ANG(0, 0, -s * 0.95), 0.72, s * 0.75, old)
			spike(b, CF(s * 1.32, 0.0, 0) * ANG(0, 0, PI), 0.16, 0.7, 0.24, WHITE, M.SmoothPlastic)
			b.ball(s * 0.85, -1.62, 1.0, 0.36, bone)
		end
		b.rod(0, -1.62, 1.0, 1.7, 0.24, bone, M.SmoothPlastic)
		b.box(0, 0.42, 1.1, 0.4, 0.4, 0.25, moon, M.Neon, 0, 0, PI / 4)
		cord(b, hex("5C6E88"), hex("1E2A3E"))
	end
	function Gear.luck3(b)
		-- ржавая подкова
		local rust = hex("C7683A")
		for i = 0, 10 do
			local a = PI * 0.72 + i / 10 * PI * 1.56
			b.put("box", V3(0.62, 0.62, 0.4), CF(0, -0.85, 0.1) * ANG(0, 0, a) * CF(1.12, 0, 0), i % 2 == 0 and rust or rust:Lerp(BLACK, 0.14), M.CorrodedMetal)
		end
		cord(b, hex("6E4638"), hex("FFD23D"))
		for i = 0, 5 do
			local a = PI * 0.82 + i / 5 * PI * 1.36
			b.ball(math.cos(a) * 1.12, -0.85 + math.sin(a) * 1.12, 0.32, 0.24, hex("E9E2D0"), M.Metal)
		end
		b.box(0, -0.85, 0.15, 0.62, 0.62, 0.3, hex("FF9A3D"), M.Neon, 0, 0, PI / 4)
	end
	function Gear.luck4(b)
		-- ловец снов: паутинка, месяц и перья
		local violet, silver = hex("8A6BE0"), hex("DCEBFF")
		b.ring(0, 0.35, 0, 1.4, 16, 0.24, 0.26, violet, M.Fabric)
		for i = 0, 7 do
			local a, c = i / 8 * PI * 2, (i + 2) / 8 * PI * 2
			b.beam(V3(math.cos(a) * 1.32, 0.35 + math.sin(a) * 1.32, 0), V3(math.cos(c) * 1.32, 0.35 + math.sin(c) * 1.32, 0), 0.08, silver, M.Neon)
		end
		crescent(b, CF(0, 0.35, 0.15), 0.6, 0.4, 0.24, hex("FFF6C8"), M.Neon, 7, 0.28)
		for i = -1, 1 do
			local y = i == 0 and -1.05 or -0.75
			b.ball(i * 0.85, y, 0, 0.3, hex("FF9BFF"), M.Neon)
			b.put("box", V3(0.4, 0.85, 0.1), CF(i * 0.9, y - 0.55, 0) * ANG(0, 0, i * 0.12), i == 0 and hex("F4F8FF") or hex("B9A6F2"), M.Fabric)
			spike(b, CF(i * 0.95, y - 0.95, 0) * ANG(0, 0, PI + i * 0.12), 0.2, 0.5, 0.1, i == 0 and hex("F4F8FF") or hex("B9A6F2"), M.Fabric)
		end
		b.ring(0, 1.98, 0, 0.26, 8, 0.12, 0.14, silver, M.Metal)
	end
	function Gear.luck5(b)
		-- золотая кость судьбы в кольце пустоты
		local gold, pip = hex("FFC42E"), hex("3A1C6E")
		local at = CF(0, -0.05, 0) * ANG(0.5, 0.68, 0)
		b.put("box", V3(2, 2, 2), at, gold, M.Metal)
		for _, s in { -1, 1 } do
			for _, q in { -1, 1 } do
				b.put("cyl", V3(0.1, 0.46, 0.46), at * CF(s * 0.5, q * 0.5, 1) * ANG(0, PI / 2, 0), pip, M.Neon)
			end
			b.put("cyl", V3(0.1, 0.46, 0.46), at * CF(-1, s * 0.5, s * 0.5), pip, M.Neon)
		end
		b.put("cyl", V3(0.1, 0.46, 0.46), at * CF(0, 0, 1) * ANG(0, PI / 2, 0), pip, M.Neon)
		b.put("cyl", V3(0.1, 0.62, 0.62), at * CF(0, 1, 0) * ANG(0, 0, PI / 2), hex("FF5CC8"), M.Neon)
		b.ring(0, -0.05, 0, 2.05, 18, 0.16, 0.18, hex("8A3DFF"), M.Neon, 1.2, 0.25)
		for i, q in { { 1.75, 1.35, 0.32 }, { -1.7, 1.2, 0.24 }, { -1.5, -1.6, 0.3 }, { 1.65, -1.45, 0.22 } } do
			b.box(q[1], q[2], 0.3, q[3], q[3], q[3], i % 2 == 0 and hex("FF5CC8") or WHITE, M.Neon, 0, 0, PI / 4)
		end
	end

	return Relic, Gear
end
