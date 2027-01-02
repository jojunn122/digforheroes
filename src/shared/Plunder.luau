-- МОДЕЛИ СОКРОВИЩ мировых боссов (Treasures): три вещи, которые видно на игроке, и знаки трёх воль для меню.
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

	-- маска для эволюции Korrag: алое лицо великана с рогами, клыками и горящими глазами. Перёд -Z, сидит на лице
	Worn.mask = { tHead = function(b)
		local red, deep, bone, eye, gold = hex("D3122C"), hex("7C0A1A"), hex("F6E7CF"), hex("FFD23A"), hex("F0B02A")
		b.put("ball", V3(1.5, 1.78, 0.86), CF(0, 0.02, -0.5), red) -- лицо
		b.put("box", V3(0.94, 0.5, 0.34), CF(0, -0.66, -0.74) * ANG(-0.16, 0, 0), deep) -- челюсть
		for _, s in { -1, 1 } do
			b.put("ball", V3(0.5, 0.3, 0.2), CF(s * 0.34, 0.16, -0.88) * ANG(0, 0, s * 0.34), BLACK)
			b.put("ball", V3(0.3, 0.13, 0.14), CF(s * 0.33, 0.15, -0.97) * ANG(0, 0, s * 0.34), eye, M.Neon)
			b.put("box", V3(0.66, 0.2, 0.24), CF(s * 0.36, 0.4, -0.88) * ANG(0, s * -0.16, s * 0.4), deep) -- бровь
		end
		for _, s in { -1, 1 } do
			-- рог: три колена, к концу светлее
			b.put("cyl", V3(0.5, 0.42, 0.42), CF(s * 0.56, 0.84, -0.46) * ANG(0, 0, PI / 2 - s * 0.5), deep)
			b.put("cyl", V3(0.44, 0.31, 0.31), CF(s * 0.8, 1.18, -0.5) * ANG(0, 0, PI / 2 - s * 0.72), red)
			spike(b, CF(s * 0.93, 1.34, -0.52) * ANG(0, 0, s * -0.16), 0.15, 0.62, 0.26, bone, M.SmoothPlastic)
		end
		for _, s in { -1, 1 } do -- клыки снизу вверх
			spike(b, CF(s * 0.36, -0.68, -0.95), 0.1, 0.46, 0.16, bone, M.SmoothPlastic)
		end
		-- оскал: верхние зубы
		for i = -2, 2 do
			spike(b, CF(i * 0.15, -0.38, -0.93) * ANG(0, 0, PI), 0.07, 0.2, 0.12, bone, M.SmoothPlastic)
		end
		b.put("box", V3(0.8, 0.1, 0.16), CF(0, -0.36, -0.9), BLACK)
		spike(b, CF(0, -0.24, -0.94) * ANG(0.12, 0, 0), 0.13, 0.5, 0.2, deep:Lerp(red, 0.45), M.SmoothPlastic) -- острый нос
		-- чёрные полосы от глаз вниз и золотой знак на лбу
		for _, s in { -1, 1 } do
			b.put("box", V3(0.1, 0.42, 0.1), CF(s * 0.44, -0.16, -0.86) * ANG(0.1, 0, s * 0.14), BLACK)
			spike(b, CF(s * 0.66, -0.34, -0.6) * ANG(0, s * -0.7, s * -0.9), 0.1, 0.42, 0.14, deep, M.SmoothPlastic) -- острая скула
		end
		b.put("box", V3(0.24, 0.24, 0.12), CF(0, 0.58, -0.88) * ANG(0.3, 0, PI / 4), gold, M.Metal)
		b.put("box", V3(0.1, 0.4, 0.1), CF(0, 0.84, -0.74) * ANG(0.55, 0, 0), gold, M.Metal)
	end }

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
	-- железная воля: чёрный лаковый кулак с резкими бликами, перед ним холодная волна силы. Свечения нет: слой плотный, а не горящий
	function Sign.iron(b)
		local ink, soft, haze, glint = hex("11131A"), hex("262B3D"), hex("8FA6C8"), hex("DDE6F4")
		b.disc(0, 0, -0.9, 4.6, 0.1, hex("39405A"), M.SmoothPlastic)
		b.disc(0, 0, -0.8, 4.2, 0.12, hex("1B2030"), M.SmoothPlastic)
		b.ring(0, 0, -0.6, 1.92, 24, 0.1, 0.2, haze, M.Neon)
		for _, q in { { { -1.0, 1.0 }, { -1.5, 1.35 }, { -1.35, 1.75 }, { -2.1, 2.2 } }, { { 1.0, 0.9 }, { 1.6, 1.0 }, { 1.55, 1.5 }, { 2.25, 1.75 } }, { { 1.1, -0.7 }, { 1.7, -0.75 }, { 1.65, -1.25 }, { 2.3, -1.5 } }, { { -1.1, -0.6 }, { -1.65, -0.55 }, { -1.75, -1.1 }, { -2.35, -1.2 } } } do
			zig(b, q, 0.1, 0.17, glint, haze)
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
			b.put("box", V3(0.1, 0.8, 0.08), at * CF(x - 0.16, 0.6, 1.23), glint, M.Neon)
		end
		b.put("cyl", V3(1.7, 0.72, 0.6), at * CF(-0.35, -0.42, 1.25) * ANG(0, 0, 0.16), hex("39405A"))
		b.put("ball", V3(0.75, 0.74, 0.62), at * CF(0.5, -0.28, 1.25), hex("39405A"))
		b.put("box", V3(1.2, 0.1, 0.08), at * CF(-0.35, -0.22, 1.53) * ANG(0, 0, 0.16), WHITE, M.Neon)
		b.put("box", V3(0.12, 1.0, 0.08), at * CF(-0.4, -1.5, 0.72), glint, M.Neon)
	end
	-- воля провидца: бирюзовый глаз в волнах чутья и в уголках синего кадра. Красного нет: красным горит только угроза
	function Sign.seer(b)
		local teal, lit, dark, blue = hex("12A594"), hex("8ADCD0"), hex("05302C"), hex("3E63DD")
		b.disc(0, 0, -0.5, 4.6, 0.14, dark)
		b.ring(0, 0, -0.35, 2.22, 26, 0.2, 0.2, teal, M.Neon)
		b.ring(0, 0, -0.3, 1.84, 22, 0.09, 0.2, lit, M.Neon)
		for i = 0, 3 do
			local at = ANG(0, 0, i * PI / 2) * CF(1.95, 1.95, 0.1)
			b.put("box", V3(1.05, 0.24, 0.2), at * CF(-0.4, 0, 0), blue, M.Neon)
			b.put("box", V3(0.24, 1.05, 0.2), at * CF(0, -0.4, 0), blue, M.Neon)
		end
		-- глаз: гладкий овал, у углов сходит в остриё
		b.put("ball", V3(3.5, 2.15, 0.5), CF(0, 0, 0.1), hex("0A0508"))
		b.put("ball", V3(3.1, 1.75, 0.5), CF(0, 0, 0.24), hex("E9FFFB"))
		b.disc(0, 0, 0.42, 1.52, 0.2, hex("06463F"))
		b.disc(0, 0, 0.54, 1.3, 0.16, teal, M.Neon)
		b.disc(0, 0, 0.66, 0.6, 0.16, hex("0A0508"))
		b.ball(0.24, 0.26, 0.78, 0.26, WHITE, M.Neon)
		-- шлейф: свет глаза уходит вбок
		spike(b, CF(1.45, 0.05, 0.3) * ANG(0, 0, -1.25), 0.3, 1.35, 0.16, lit, M.Neon)
		spike(b, CF(-1.45, 0.05, 0.3) * ANG(0, 0, 1.25), 0.3, 1.35, 0.16, lit, M.Neon)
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

	---------------------------------------------------------------------------
	-- МИР 2: осколок сердца пустоты. Половина тёмного гранёного шара, внутри белый жар, из скола торчат кристаллы, вокруг треснувший обод и осколки на весу
	function Sign.shard(b)
		local void, deep, mid, lit, core = hex("150A33"), hex("2E1470"), hex("6A35E8"), hex("B79CFF"), hex("F6F0FF")
		b.ring(0, 0, -0.5, 2.35, 30, 0.13, 0.14, lit, M.Neon, 0.25, 0.2, 0.5, 5.1)
		b.ring(0, 0, -0.56, 2.35, 30, 0.3, 0.12, deep, nil, 0.25, 0.2, 0.5, 5.1)
		-- шар: скорлупа снизу и слева, гранями
		b.put("ball", V3(3.0, 3.0, 2.5), CF(-0.12, -0.24, -0.2), void, M.Glass)
		for i = 0, 6 do
			local a = 2.1 + i * 0.52
			b.put("box", V3(1.0, 1.0, 0.5), CF(math.cos(a) * 1.04 - 0.1, math.sin(a) * 1.04 - 0.2, 0.5) * ANG(-math.sin(a) * 0.62, math.cos(a) * 0.62, a), i % 2 == 0 and deep or void:Lerp(mid, 0.3), M.Glass)
			b.put("box", V3(0.07, 0.98, 0.09), CF(math.cos(a + 0.26) * 1.12 - 0.1, math.sin(a + 0.26) * 1.12 - 0.2, 0.76) * ANG(-math.sin(a) * 0.62, math.cos(a) * 0.62, a - 1.25), lit, M.Neon)
		end
		-- жар внутри
		b.put("ball", V3(1.62, 1.62, 0.9), CF(0.06, 0.02, 0.62), mid, M.Neon)
		b.put("ball", V3(1.02, 1.02, 0.7), CF(0.08, 0.05, 0.86), lit, M.Neon)
		b.put("ball", V3(0.54, 0.54, 0.6), CF(0.09, 0.07, 1.02), core, M.Neon)
		for i = 0, 3 do
			spike(b, CF(0.09, 0.07, 1.32) * ANG(0, 0, i * PI / 2 + 0.35), 0.14, i % 2 == 0 and 1.15 or 0.7, 0.08, core, M.Neon)
		end
		-- кристаллы из скола: вверх и вправо
		for i, q in { { 0.42, 0.62, -0.42, 2.0, 0.42 }, { 0.98, 0.36, -0.95, 1.7, 0.36 }, { -0.12, 0.88, 0.02, 1.65, 0.34 }, { 1.12, -0.3, -1.5, 1.25, 0.3 }, { -0.72, 0.78, 0.5, 1.1, 0.26 } } do
			local at = CF(q[1], q[2], 0.3 + 0.06 * i) * ANG(0.14, 0, q[3])
			spike(b, at, q[5], q[4], 0.34, i % 2 == 0 and mid or hex("8452FF"), M.Glass)
			spike(b, at * CF(0, 0.05, 0.12), q[5] * 0.42, q[4] * 0.86, 0.2, lit, M.Neon)
		end
		-- осколки на весу
		for i, q in { { 1.95, 1.55, 0.8, 0.5 }, { 2.15, 0.45, 1.9, 0.36 }, { -1.55, 1.75, -0.4, 0.4 }, { 0.62, 2.62, 0.2, 0.34 }, { -2.2, -0.2, 1.1, 0.32 }, { 1.7, -1.7, 2.5, 0.4 } } do
			local at = CF(q[1], q[2], 0.2 + 0.1 * (i % 3)) * ANG(0, 0, q[3])
			spike(b, at, q[4] * 0.42, q[4], 0.16, i % 2 == 0 and lit or mid, i % 2 == 0 and M.Neon or M.Glass)
			spike(b, at * ANG(0, 0, PI), q[4] * 0.42, q[4] * 0.7, 0.16, i % 2 == 0 and lit or mid, i % 2 == 0 and M.Neon or M.Glass)
		end
	end
	-- маска пробуждения: ложится на пол-лица, пока действует Awaken (client/Awaken). Лицо это -Z
	Worn.wake = { tHead = function(b)
		local bone, shade, dark, lit = hex("F4F0FA"), hex("BDB2D6"), hex("120A24"), hex("9A6BFF")
		local FACE = CF(0, 0.02, -0.66)
		b.put("box", V3(0.62, 0.5, 0.16), FACE * CF(-0.33, 0.36, 0.02) * ANG(-0.16, 0.3, 0.06), bone)
		b.put("box", V3(0.34, 0.62, 0.16), FACE * CF(-0.56, 0.0, 0.08) * ANG(0, 0.62, 0.04), bone)
		b.put("box", V3(0.56, 0.3, 0.16), FACE * CF(-0.32, -0.3, 0.02) * ANG(0.14, 0.34, -0.1), bone)
		b.put("box", V3(0.14, 0.62, 0.16), FACE * CF(-0.05, 0.1, -0.04) * ANG(0, 0, 0.05), shade)
		b.put("box", V3(0.44, 0.3, 0.08), FACE * CF(-0.32, 0.06, 0.0) * ANG(0, 0.3, 0.12), dark)
		b.put("ball", V3(0.17, 0.17, 0.12), FACE * CF(-0.31, 0.06, -0.06), lit, M.Neon)
		for i = 0, 3 do
			spike(b, FACE * CF(-0.12 - i * 0.13, -0.44, -0.03 + i * 0.03) * ANG(0, 0.1 * i, PI), 0.06, 0.2, 0.08, bone)
		end
		for i, q in { { -0.2, 0.42, 0.9, 0.16 }, { -0.46, 0.4, 0.62, 0.13 } } do
			spike(b, FACE * CF(q[1], q[2], 0.06) * ANG(0.42, 0, 0.16 * i), q[4], q[3], 0.2, bone)
		end
		for i, q in { { -0.42, 0.36, 0.5, -0.5 }, { -0.5, -0.12, 0.42, 0.35 } } do
			b.put("box", V3(0.05, q[3], 0.05), FACE * CF(q[1], q[2], i == 1 and -0.08 or 0.0) * ANG(0, 0.3 * i, q[4]), lit, M.Neon)
		end
	end }

	return Worn, Sign
end
