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
	-- молния знака: ломаная из брусков в плоскости экрана. pts: { x, y }, w: толщина у корня. Сзади горящий край, спереди тело
	local function zig(b, pts, z, w, body, rim)
		for i = 1, #pts - 1 do
			local a, c = V3(pts[i][1], pts[i][2], z), V3(pts[i + 1][1], pts[i + 1][2], z)
			local d, k = c - a, 1 - (i - 1) / (#pts - 1) * 0.72
			local cf = CF((a + c) / 2) * ANG(0, 0, math.atan2(d.Y, d.X))
			b.put("box", V3(d.Magnitude + w * k * 0.7, w * k * 1.9, 0.14), cf * CF(0, 0, -0.1), rim, M.Neon)
			b.put("box", V3(d.Magnitude + w * k * 0.3, w * k, 0.2), cf, body, body == WHITE and M.Neon or M.SmoothPlastic)
		end
	end
	-- железная воля: чёрный лаковый кулак, вокруг фиолетовые молнии
	function Sign.iron(b)
		local ink, soft, vio, lilac = hex("15111F"), hex("2B2440"), hex("8A35FF"), hex("E3CCFF")
		b.disc(0, 0, -0.9, 4.5, 0.1, hex("3B1470"), M.Neon)
		b.disc(0, 0, -0.8, 4.1, 0.12, hex("1A0B33"), M.SmoothPlastic)
		for _, q in { { { -1.0, 1.0 }, { -1.5, 1.35 }, { -1.35, 1.75 }, { -2.1, 2.2 } }, { { 1.0, 0.9 }, { 1.6, 1.0 }, { 1.55, 1.5 }, { 2.25, 1.75 } }, { { 1.1, -0.7 }, { 1.7, -0.75 }, { 1.65, -1.25 }, { 2.3, -1.5 } }, { { -1.1, -0.6 }, { -1.65, -0.55 }, { -1.75, -1.1 }, { -2.35, -1.2 } } } do
			zig(b, q, 0.1, 0.17, lilac, vio)
		end
		-- кулак лицом к нам: запястье, ладонь, четыре пальца столбиками, поверх них большой палец
		local at = ANG(0, 0.22, 0)
		b.put("cyl", V3(1.5, 1.5, 1.4), at * CF(0, -1.45, 0) * ANG(0, 0, PI / 2), ink)
		b.put("box", V3(2.75, 2.3, 1.2), at * CF(0, 0.2, 0.1), ink)
		for i = 0, 3 do
			local x = -1.02 + i * 0.68
			b.put("cyl", V3(1.35, 0.7, 0.8), at * CF(x, 0.55, 0.85) * ANG(0, 0, PI / 2), soft)
			b.put("ball", V3(0.7, 0.75, 0.8), at * CF(x, 1.2, 0.85), soft)
			b.put("ball", V3(0.7, 0.6, 0.8), at * CF(x, -0.1, 0.85), soft)
			b.put("ball", V3(0.36, 0.2, 0.1), at * CF(x - 0.06, 1.36, 1.17), WHITE, M.Neon)
			b.put("box", V3(0.1, 0.8, 0.08), at * CF(x - 0.16, 0.6, 1.23), lilac, M.Neon)
		end
		b.put("cyl", V3(1.7, 0.72, 0.6), at * CF(-0.35, -0.42, 1.25) * ANG(0, 0, 0.16), hex("3D3363"))
		b.put("ball", V3(0.75, 0.74, 0.62), at * CF(0.5, -0.28, 1.25), hex("3D3363"))
		b.put("box", V3(1.2, 0.1, 0.08), at * CF(-0.35, -0.22, 1.53) * ANG(0, 0, 0.16), WHITE, M.Neon)
		b.put("box", V3(0.12, 1.0, 0.08), at * CF(-0.4, -1.5, 0.72), lilac, M.Neon)
	end
	-- воля провидца: горящий красный глаз, от него бирюзовые волны и красное перекрестие
	function Sign.seer(b)
		local teal, lit, dark, red = hex("12C9A8"), hex("B9FFE8"), hex("05302C"), hex("FF1F33")
		b.disc(0, 0, -0.5, 4.6, 0.14, dark)
		b.ring(0, 0, -0.35, 2.22, 26, 0.2, 0.2, teal, M.Neon)
		b.ring(0, 0, -0.3, 1.84, 22, 0.09, 0.2, lit, M.Neon)
		for i = 0, 3 do
			local at = ANG(0, 0, i * PI / 2)
			b.put("box", V3(0.09, 0.85, 0.12), at * CF(0, 1.95, 0.0), red, M.Neon)
		end
		-- глаз: гладкий овал, у углов сходит в остриё
		b.put("ball", V3(3.5, 2.15, 0.5), CF(0, 0, 0.1), hex("0A0508"))
		b.put("ball", V3(3.1, 1.75, 0.5), CF(0, 0, 0.24), hex("FFE9E6"))
		b.disc(0, 0, 0.42, 1.52, 0.2, hex("6E0010"))
		b.disc(0, 0, 0.54, 1.3, 0.16, red, M.Neon)
		b.disc(0, 0, 0.66, 0.6, 0.16, hex("0A0508"))
		b.ball(0.24, 0.26, 0.78, 0.26, WHITE, M.Neon)
		-- шлейф: свет глаза уходит вбок
		spike(b, CF(1.45, 0.05, 0.3) * ANG(0, 0, -1.25), 0.3, 1.35, 0.16, red, M.Neon)
		spike(b, CF(-1.45, 0.05, 0.3) * ANG(0, 0, 1.25), 0.3, 1.35, 0.16, red, M.Neon)
	end
	-- воля короля: белая звезда в алом шаре, во все стороны чёрные молнии с горящим краем
	function Sign.king(b)
		local red, black, deep = hex("FF1A34"), hex("12060A"), hex("3A0410")
		b.disc(0, 0, -0.6, 4.6, 0.12, deep)
		for i = 0, 6 do
			local a = i / 7 * PI * 2 + 0.25
			local x, y = math.cos(a), math.sin(a)
			local s = i % 2 == 0 and 1 or -1
			local at = function(r, o)
				return { x * r - y * o * s, y * r + x * o * s }
			end
			zig(b, { at(0.8, 0), at(1.25, 0.2), at(1.5, -0.16), at(1.95, 0.12), at(2.5, 0) }, 0.05, 0.36, black, red)
		end
		b.disc(0, 0, 0.3, 2.15, 0.2, red, M.Neon)
		b.disc(0, 0, 0.42, 1.86, 0.2, black)
		b.disc(0, 0, 0.52, 1.35, 0.16, red, M.Neon)
		for i = 0, 3 do
			spike(b, CF(0, 0, 0.72) * ANG(0, 0, i * PI / 2 + 0.2) * CF(0, 0.1, 0), 0.3, 0.98, 0.18, WHITE, M.Neon)
		end
		b.ball(0, 0, 0.78, 0.56, WHITE, M.Neon)
	end

	return Worn, Sign
end
