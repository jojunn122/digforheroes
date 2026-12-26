-- МОДЕЛИ СОКРОВИЩ мировых боссов (Treasures): шесть вещей, которые видно на игроке, и знаки трёх воль для меню.
-- Только данные, кисти приходят из Trinkets. Вещи нарисованы сразу по телу героя: перёд это -Z, место у каждого сустава своё:
-- tHead середина головы, tBody середина груди, tCape верх плаща за плечами, tBack вещь за спиной. Одевает и качает их Attire.
-- Главные детали первыми: телефон показывает только первые (Trinkets.PhoneWorn).
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M, PI = Enum.Material, math.pi
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

return function(spike)
	local Worn, Sign = {}, {}

	-- обруч вокруг оси Y: n брусков радиуса r на высоте y
	local function band(b, y, r, n, tall, thick, color, mat, lean)
		for i = 0, n - 1 do
			b.put("box", V3(PI * 2 * r / n * 1.08, tall, thick), ANG(0, i / n * PI * 2, 0) * CF(0, y, -r) * ANG(lean or 0, 0, 0), color, mat)
		end
	end
	-- брусок между двумя точками
	local function limb(b, p, q, w, color, mat)
		local d = q - p
		b.put("cyl", V3(d.Magnitude, w, w), CFrame.lookAt((p + q) / 2, q, math.abs(d.Unit.Y) > 0.95 and V3(1, 0, 0) or V3(0, 1, 0)) * ANG(0, PI / 2, 0), color, mat)
	end

	---------------------------------------------------------------------------
	-- MORROW
	-- корона: золотой обруч, шесть зубцов с рубинами, алый бархат внутри
	Worn.crown = { tHead = function(b)
		local gold, lit, ruby, cloth = hex("E8B23A"), hex("FFE08A"), hex("FF2A3C"), hex("9C1226")
		b.put("ball", V3(1.55, 1.55, 1.55), CF(0, 0.72, 0), cloth, M.Fabric)
		band(b, 0.82, 0.86, 10, 0.36, 0.16, gold, M.Metal, -0.06)
		for i = 0, 5 do
			spike(b, ANG(0, i / 6 * PI * 2, 0) * CF(0, 0.94, -0.88) * ANG(-0.14, 0, 0), 0.27, i == 0 and 0.95 or 0.72, 0.14, gold, M.Metal)
		end
		b.put("box", V3(0.4, 0.4, 0.16), CF(0, 0.86, -0.95) * ANG(0, 0, PI / 4), ruby, M.Neon)
		for i = 0, 5 do
			local h = i == 0 and 0.95 or 0.72
			b.put("ball", V3(0.2, 0.2, 0.2), ANG(0, i / 6 * PI * 2, 0) * CF(0, 0.94, -0.88) * ANG(-0.14, 0, 0) * CF(0, h, 0), ruby, M.Neon)
		end
		band(b, 0.64, 0.9, 10, 0.09, 0.13, lit, M.Metal)
		for i = 1, 5 do
			b.put("box", V3(0.17, 0.17, 0.1), ANG(0, i / 6 * PI * 2, 0) * CF(0, 0.83, -0.95) * ANG(0, 0, PI / 4), i % 2 == 0 and ruby or hex("FFF3C8"), M.Neon)
		end
	end }

	-- шинель: эполеты с бахромой, алые борта в золоте, стоячий ворот, плащ со скрещёнными саблями
	Worn.coat = {
		tBody = function(b)
			local red, deep, gold, lit = hex("C2142E"), hex("7E0E22"), hex("E8B23A"), hex("FFE08A")
			for _, s in { -1, 1 } do
				b.put("cyl", V3(0.3, 1.24, 1.24), CF(s * 1.3, 1.08, 0) * ANG(0, 0, PI / 2 + s * 0.16), gold, M.Metal)
				b.put("ball", V3(0.82, 0.82, 0.82), CF(s * 1.26, 1.1, 0), lit, M.Metal)
				b.put("box", V3(0.5, 1.8, 0.12), CF(s * 0.66, 0.06, -0.57), red, M.Fabric)
				b.put("box", V3(0.1, 1.84, 0.15), CF(s * 0.4, 0.06, -0.58), gold, M.Metal)
				b.put("box", V3(0.14, 0.62, 0.86), CF(s * 0.68, 1.12, 0.08) * ANG(0, 0, s * -0.22), red, M.Fabric)
			end
			b.put("box", V3(1.42, 0.72, 0.14), CF(0, 1.18, 0.5) * ANG(0.2, 0, 0), red, M.Fabric)
			-- бахрома по наружному краю эполет
			for _, s in { -1, 1 } do
				for i = 0, 4 do
					local a = (i - 2) * 0.52
					b.put("box", V3(0.13, 0.42, 0.22), CF(s * 1.3, 0.86, 0) * ANG(0, -a * s, 0) * CF(s * 0.56, 0, 0) * ANG(0, 0, s * 0.14), i % 2 == 0 and gold or lit, M.Metal)
				end
			end
			b.put("box", V3(1.46, 0.1, 0.18), CF(0, 1.53, 0.57) * ANG(0.2, 0, 0), gold, M.Metal)
			b.put("box", V3(2.12, 0.26, 1.14), CF(0, -0.74, 0), deep, M.Fabric)
			b.put("box", V3(0.46, 0.4, 0.12), CF(0, -0.74, -0.6), gold, M.Metal)
			for _, s in { -1, 1 } do
				for i = 0, 2 do
					b.put("ball", V3(0.17, 0.17, 0.17), CF(s * 0.62, 0.62 - i * 0.48, -0.65), lit, M.Metal)
				end
			end
		end,
		tCape = function(b)
			local red, deep, gold, lit = hex("B5122A"), hex("7E0E22"), hex("E8B23A"), hex("FFE08A")
			b.put("box", V3(2.3, 3.1, 0.12), CF(0, -1.56, 0.04), red, M.Fabric)
			b.put("box", V3(2.36, 0.2, 0.17), CF(0, -3.08, 0.04), gold, M.Metal)
			for _, s in { -1, 1 } do
				b.put("box", V3(0.11, 3.1, 0.16), CF(s * 1.14, -1.56, 0.04), gold, M.Metal)
			end
			-- складки, внизу глубже
			for _, x in { -0.62, 0, 0.62 } do
				b.put("box", V3(0.12, 1.5, 0.15), CF(x, -2.25, 0.05), deep, M.Fabric)
			end
			-- знак короля: кольцо и две сабли крест-накрест
			for i = 0, 9 do
				local a = i / 10 * PI * 2
				b.put("box", V3(0.09, 0.42, 0.08), CF(0, -1.08, 0.13) * ANG(0, 0, a) * CF(0.6, 0, 0), gold, M.Metal)
			end
			for _, s in { -1, 1 } do
				b.put("box", V3(0.14, 1.5, 0.07), CF(0, -1.08, 0.14) * ANG(0, 0, s * 0.72), lit, M.Metal)
				b.put("box", V3(0.42, 0.11, 0.09), CF(0, -1.08, 0.15) * ANG(0, 0, s * 0.72) * CF(0, -0.5, 0), gold, M.Metal)
			end
		end,
	}

	-- чёрная сабля наискось за спиной: клинок гнутый, край горит и зазубрен
	Worn.saber = {
		tBack = function(b)
			local black, hot, gold = hex("1B181E"), hex("FF2A3C"), hex("E8B23A")
			local at = CF(0.62, 0.72, 0.12) * ANG(0, 0, -0.72)
			-- рукоять вверху справа, клинок уходит вниз влево
			local cf = at * CF(0, -0.18, 0)
			local n = 6
			for i = 1, n do
				local w, len = 0.5 - (i > 4 and (i - 4) * 0.12 or 0), 0.62
				cf *= ANG(0, 0, 0.055)
				b.put("box", V3(w, len * 1.06, 0.13), cf * CF(0, -len / 2, 0), i % 2 == 0 and black or black:Lerp(WHITE, 0.05), M.Metal)
				b.put("box", V3(0.13, len * 1.02, 0.09), cf * CF(w / 2 + 0.02, -len / 2, 0), hot, M.Neon)
				cf *= CF(0, -len, 0)
			end
			spike(b, cf * ANG(0, 0, PI), 0.16, 0.5, 0.12, black, M.Metal)
			b.put("cyl", V3(0.14, 0.86, 0.86), at * CF(0, -0.1, 0) * ANG(0, 0, PI / 2), gold, M.Metal)
			b.put("cyl", V3(0.95, 0.24, 0.24), at * CF(0, 0.44, 0) * ANG(0, 0, PI / 2), hex("7E0E22"), M.Fabric)
			b.put("ball", V3(0.36, 0.36, 0.36), at * CF(0, 1.0, 0), gold, M.Metal)
			-- дужка гарды и искра в навершии
			b.put("box", V3(0.09, 0.62, 0.12), at * CF(0.36, 0.3, 0) * ANG(0, 0, -0.3), gold, M.Metal)
			b.put("box", V3(0.4, 0.09, 0.12), at * CF(0.22, 0.66, 0) * ANG(0, 0, 0.3), gold, M.Metal)
			b.put("ball", V3(0.16, 0.16, 0.16), at * CF(0, 1.0, 0.16), hot, M.Neon)
		end,
		tBody = function(b)
			-- ремень через грудь
			b.put("box", V3(0.28, 2.5, 0.08), CF(0, 0, -0.55) * ANG(0, 0, -0.7), hex("3A2417"), M.Leather)
			b.put("box", V3(0.4, 0.34, 0.1), CF(-0.1, 0.12, -0.59) * ANG(0, 0, -0.7), hex("E8B23A"), M.Metal)
		end,
	}

	---------------------------------------------------------------------------
	-- CORAL COLOSSUS
	-- венец: тёмный камень, из него растут коралловые ветки, между ними жемчуг
	Worn.coral = { tHead = function(b)
		local rock, coral, lit, pearl = hex("3B4452"), hex("E8483F"), hex("FF9A86"), hex("FFF1E6")
		band(b, 0.74, 0.84, 9, 0.38, 0.24, rock, M.Slate, -0.05)
		local function branch(a, h, k)
			local cf = ANG(0, a, 0) * CF(0, 0.86, -0.84) * ANG(-0.2, 0, 0)
			local function at(x, y)
				return (cf * CF(x, y, 0)).Position
			end
			limb(b, at(0, -0.1), at(0.03, h * 0.55), 0.24 * k, coral, M.SmoothPlastic)
			limb(b, at(0.03, h * 0.5), at(0.24 * k, h), 0.17 * k, coral, M.SmoothPlastic)
			limb(b, at(0.03, h * 0.42), at(-0.27 * k, h * 0.82), 0.16 * k, coral, M.SmoothPlastic)
			b.put("ball", V3(0.2, 0.2, 0.2) * k, CF(at(0.24 * k, h)), lit, M.Neon)
			b.put("ball", V3(0.17, 0.17, 0.17) * k, CF(at(-0.27 * k, h * 0.82)), lit, M.Neon)
		end
		branch(0, 1.35, 1.2)
		branch(0.95, 1.0, 1)
		branch(-0.95, 1.0, 1)
		branch(2.1, 0.9, 1)
		branch(-2.1, 0.9, 1)
		branch(PI, 1.05, 1.05)
		for i = 0, 5 do
			b.put("ball", V3(0.26, 0.26, 0.26), ANG(0, 0.48 + i * PI / 3, 0) * CF(0, 0.74, -0.95), i % 2 == 0 and pearl or hex("7FE3D6"), i % 2 == 0 and M.SmoothPlastic or M.Neon)
		end
	end }

	-- сердце-штурвал на груди, витые раковины на плечах, сзади водоросли
	Worn.shells = {
		tBody = function(b)
			local wood, dark, shell, tip, hot = hex("9A6234"), hex("5F3A1E"), hex("EBC3A6"), hex("C98B73"), hex("FF5A4A")
			-- раковины: витки один за другим уходят вверх и наружу
			for _, s in { -1, 1 } do
				local cf = CF(s * 1.12, 0.98, 0) * ANG(0, 0, s * -0.75)
				for i = 0, 4 do
					local d = 1.08 - i * 0.2
					b.put("cyl", V3(0.32, d, d), cf * ANG(0, 0, PI / 2), i % 2 == 0 and shell or tip, M.SmoothPlastic)
					cf *= CF(0, 0.25, 0) * ANG(0, 0, s * 0.1)
				end
				spike(b, cf, 0.13, 0.42, 0.24, shell, M.SmoothPlastic)
			end
			b.put("ball", V3(0.56, 0.56, 0.56), CF(0, 0.12, -0.62), hot, M.Neon)
			for i = 0, 7 do
				b.put("box", V3(0.13, 0.46, 0.14), CF(0, 0.12, -0.63) * ANG(0, 0, i * PI / 4 + PI / 8) * CF(0.55, 0, 0), wood, M.Wood)
			end
			for i = 0, 7 do
				b.put("box", V3(0.09, 0.95, 0.09), CF(0, 0.12, -0.6) * ANG(0, 0, i * PI / 4) * CF(0, 0.42, 0), i % 2 == 0 and dark or wood, M.Wood)
			end
			for _, s in { -1, 1 } do
				b.put("box", V3(0.2, 1.7, 0.08), CF(s * 0.62, 0.2, -0.54) * ANG(0, 0, s * -0.42), hex("8C8A6A"), M.Fabric)
				b.put("ball", V3(0.24, 0.24, 0.24), CF(s * 0.72, -0.5, -0.56), hex("FFF1E6"))
			end
		end,
		tCape = function(b)
			local weed, lit = hex("2F6B3C"), hex("4E9A4F")
			b.put("box", V3(2.0, 0.24, 0.2), CF(0, -0.1, 0.04), hex("8C8A6A"), M.Fabric)
			for i, q in { { -0.8, 2.3, 0.05 }, { -0.4, 2.9, -0.04 }, { 0.02, 2.5, 0.03 }, { 0.42, 3.0, -0.05 }, { 0.82, 2.2, 0.04 } } do
				b.put("box", V3(0.36, q[2], 0.08), CF(q[1], -0.1 - q[2] / 2, 0.05 + (i % 2) * 0.07) * ANG(0, 0, q[3]), i % 2 == 0 and lit or weed, M.Fabric)
				b.put("ball", V3(0.22, 0.22, 0.22), CF(q[1] + q[3] * 2, -0.1 - q[2] * 0.7, 0.14), i % 2 == 0 and hex("FF9A86") or hex("FFF1E6"))
			end
		end,
	}

	-- якорь за спиной: ржавый, с цепью и ракушками
	Worn.anchor = {
		tBack = function(b)
			local iron, rust, teal = hex("4A5561"), hex("8A5234"), hex("57B8AE")
			local at = CF(0, 0.12, 0.16) * ANG(0, 0, 0.3)
			b.put("box", V3(0.36, 3.1, 0.3), at, iron, M.CorrodedMetal)
			b.put("box", V3(1.6, 0.28, 0.28), at * CF(0, 1.0, 0), rust, M.CorrodedMetal)
			for _, s in { -1, 1 } do
				b.put("box", V3(0.98, 0.36, 0.3), at * CF(s * 0.42, -1.44, 0) * ANG(0, 0, s * 0.34), iron, M.CorrodedMetal)
				b.put("box", V3(0.84, 0.32, 0.28), at * CF(s * 1.08, -1.0, 0) * ANG(0, 0, s * 0.95), iron, M.CorrodedMetal)
				spike(b, at * CF(s * 1.24, -0.78, 0) * ANG(0, 0, s * 0.35), 0.34, 0.72, 0.3, rust, M.CorrodedMetal)
			end
			for i = 0, 7 do
				b.put("box", V3(0.12, 0.3, 0.14), at * CF(0, 1.82, 0) * ANG(0, 0, i * PI / 4) * CF(0.32, 0, 0), rust, M.CorrodedMetal)
			end
			for i, q in { { 0.12, -0.6, 0.24 }, { -0.1, 0.3, 0.2 }, { 0.62, -1.4, 0.26 } } do
				b.put("ball", V3(q[3], q[3], q[3]), at * CF(q[1], q[2], 0.16), i == 2 and teal or hex("EBC3A6"), i == 2 and M.Neon or M.SmoothPlastic)
			end
			-- цепь обвивает древко
			for i = 0, 5 do
				b.put("box", V3(0.62, 0.15, 0.12), at * CF(0, 0.72 - i * 0.36, 0.15) * ANG(0, 0, i % 2 == 0 and 0.42 or -0.42), i % 2 == 0 and hex("9AA6B2") or hex("77828E"), M.Metal)
			end
		end,
		tBody = function(b)
			b.put("box", V3(0.24, 2.5, 0.08), CF(0, 0, -0.55) * ANG(0, 0, 0.7), hex("77828E"), M.Metal)
			b.put("ball", V3(0.34, 0.34, 0.34), CF(0, 0, -0.58), hex("57B8AE"), M.Neon)
		end,
	}

	---------------------------------------------------------------------------
	-- ЗНАКИ ВОЛЬ, только для меню. Лицом к +Z, как все иконки
	-- железный кулак в раскалённых трещинах
	function Sign.iron(b)
		local steel, dark, hot = hex("4B4F5C"), hex("2A2C36"), hex("FF7A2A")
		b.box(0, -1.35, 0, 1.75, 1.3, 1.4, dark, M.Metal, 0, 0.3, 0)
		b.box(0, -0.75, 0.05, 2.15, 0.4, 1.7, hot, M.Neon, 0, 0.3, 0)
		b.box(0, 0.45, 0.1, 2.7, 1.9, 1.7, steel, M.Metal, 0, 0.3, 0)
		-- пальцы: три сустава, костяшки круглые, между ними светится жар
		for i = 0, 3 do
			local x, c = -1.02 + i * 0.68, i % 2 == 0 and steel:Lerp(WHITE, 0.16) or steel:Lerp(WHITE, 0.04)
			local at = ANG(0, 0.3, 0) * CF(x, 0, 0)
			b.put("ball", V3(0.8, 0.8, 0.8), at * CF(0, 1.32, 0.78), c:Lerp(WHITE, 0.12), M.Metal)
			b.put("cyl", V3(0.95, 0.66, 0.66), at * CF(0, 0.95, 1.12) * ANG(0, 0, PI / 2), c, M.Metal)
			b.put("ball", V3(0.66, 0.66, 0.66), at * CF(0, 0.45, 1.18), c, M.Metal)
			b.put("box", V3(0.62, 0.5, 0.6), at * CF(0, 0.18, 0.98), dark, M.Metal)
			if i > 0 then
				b.put("box", V3(0.09, 0.9, 0.3), at * CF(-0.34, 0.95, 1.1), hot, M.Neon)
			end
		end
		b.put("cyl", V3(1.35, 0.62, 0.62), ANG(0, 0.3, 0) * CF(-0.45, 0.02, 1.36) * ANG(0, 0, 0.2), steel:Lerp(WHITE, 0.24), M.Metal)
		b.put("ball", V3(0.64, 0.64, 0.64), ANG(0, 0.3, 0) * CF(0.22, 0.16, 1.36), steel:Lerp(WHITE, 0.3), M.Metal)
		b.put("ball", V3(0.72, 0.72, 0.72), ANG(0, 0.3, 0) * CF(-1.1, -0.14, 1.2), steel:Lerp(WHITE, 0.14), M.Metal)
		for i, q in { { -0.7, -0.45, 0.7, 0.5 }, { 0.75, -0.3, 0.8, -0.45 }, { 0.2, -0.5, 0.5, 0.9 } } do
			b.put("box", V3(0.12, q[3], 0.1), ANG(0, 0.3, 0) * CF(q[1], q[2], 0.96) * ANG(0, 0, q[4]), hot, M.Neon)
		end
		for _, q in { { -1.95, 1.9, 0.3 }, { 1.95, 1.5, 0.24 }, { 1.75, -1.5, 0.28 } } do
			b.box(q[1], q[2], 0.3, q[3], q[3], q[3], hot, M.Neon, 0, 0, PI / 4)
		end
	end
	-- глаз провидца: веки-полумесяцы, радужка, лучи
	function Sign.seer(b)
		local teal, lit, dark = hex("16A9A0"), hex("A8FFE9"), hex("0B3A42")
		b.disc(0, 0, 0.1, 2.7, 0.4, hex("EFFFFB"), M.SmoothPlastic)
		b.disc(0, 0, 0.32, 1.75, 0.3, teal, M.Neon)
		b.disc(0, 0, 0.5, 0.85, 0.3, dark)
		b.ball(0.24, 0.28, 0.68, 0.3, WHITE, M.Neon)
		for _, s in { -1, 1 } do
			for i = 0, 6 do
				local k = (i / 6) * 2 - 1
				b.put("box", V3(0.86, 0.46 - math.abs(k) * 0.16, 0.7), CF(k * 2.05, s * (1.42 * (1 - k * k * 0.92)), 0.3) * ANG(0, 0, -s * k * 0.92), dark:Lerp(teal, 0.25), M.Metal)
			end
		end
		for i = -2, 2 do
			spike(b, CF(i * 0.95, 1.95 - math.abs(i) * 0.4, 0.1) * ANG(0, 0, -i * 0.3), 0.17, i % 2 == 0 and 0.85 or 0.6, 0.24, lit, M.Neon)
		end
		b.box(0, -2.1, 0.1, 0.45, 0.45, 0.3, lit, M.Neon, 0, 0, PI / 4)
	end
	-- воля короля: чёрное сердце бури, вокруг алые клыки и золотое кольцо
	function Sign.king(b)
		local red, gold, black = hex("E01C38"), hex("FFC94A"), hex("190D16")
		b.ball(0, 0, 0.5, 2.0, black)
		b.ball(0, 0, 0.62, 1.86, red, M.Neon, 0.72)
		for i = 0, 7 do
			local long = i % 2 == 0
			spike(b, CF(0, 0, 0.35) * ANG(0, 0, i * PI / 4) * CF(0, 1.05, 0), long and 0.42 or 0.34, long and 1.85 or 1.15, 0.36, long and black:Lerp(red, 0.25) or red, long and M.Metal or M.Neon)
		end
		b.ring(0, 0, 0.45, 1.42, 14, 0.16, 0.4, gold, M.Metal)
		-- маленькая корона в середине
		b.box(0, -0.34, 1.5, 1.0, 0.24, 0.16, gold, M.Metal)
		for i = -1, 1 do
			spike(b, CF(i * 0.36, -0.24, 1.5), 0.2, i == 0 and 0.72 or 0.5, 0.14, gold, M.Metal)
		end
	end

	return Worn, Sign
end
