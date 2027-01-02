-- МАЛЕНЬКИЕ МОДЕЛИ: 25 руд (здесь), 29 реликвий (Regalia) и сокровища мировых боссов (Plunder). Только данные: где какая деталь.
-- Их показывают: блок руды в шахте (client/Ores), иконки в меню (Ui), съёмка (tests/film.luau ores и relics).
-- Место: +Z смотрит на игрока, Z = 0 это поверхность блока. Руда занимает примерно 5 на 5 студов, реликвия около 4.
-- Детали идут от главных к мелочам: телефон рисует только первые (Trinkets.Phone).
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M, PI = Enum.Material, math.pi
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local Trinkets = { Phone = 12, PhoneRelic = 30, PhoneWorn = 16 }

-- набор кистей: каждая добавляет детали в список
local function brush(base)
	local out = {}
	local b = { out = out }
	local function add(shape, size, cf, color, mat, tr)
		local p = { shape = shape, size = size, cf = cf, color = color, mat = mat or M.SmoothPlastic, tr = tr or 0 }
		table.insert(out, p)
		return p
	end
	-- брусок
	function b.box(x, y, z, sx, sy, sz, color, mat, rx, ry, rz, tr)
		return add("box", V3(sx, sy, sz), CF(x, y, z) * ANG(rx or 0, ry or 0, rz or 0), color, mat, tr)
	end
	function b.ball(x, y, z, d, color, mat, tr)
		return add("ball", V3(d, d, d), CF(x, y, z), color, mat, tr)
	end
	-- монета: плоский круг лицом к игроку. rx, ry наклоняют его
	function b.disc(x, y, z, d, thick, color, mat, rx, ry, tr)
		return add("cyl", V3(thick, d, d), CF(x, y, z) * ANG(rx or 0, ry or 0, 0) * ANG(0, PI / 2, 0), color, mat, tr)
	end
	-- бревно: ось лежит в стене под углом rz, ry отрывает конец от стены
	function b.rod(x, y, z, len, d, color, mat, rz, ry, tr)
		return add("cyl", V3(len, d, d), CF(x, y, z) * ANG(0, 0, rz or 0) * ANG(0, ry or 0, 0), color, mat, tr)
	end
	-- кристалл: растёт из (x, y) наружу. ax, ay: наклон вправо и вверх. Гранёное тело и острая вершина
	function b.gem(x, y, w, h, ax, ay, color, mat, tr, tip)
		local cf = CF(x, y, -0.3) * ANG(-ay, ax, 0)
		add("box", V3(w, w, h), cf * CF(0, 0, h / 2) * ANG(0, 0, PI / 4), color, mat, tr)
		-- кубик на вершине: торчит углом вперёд
		add("box", V3(w, w, w) * 0.83, cf * CF(0, 0, h) * ANG(0, 0, PI / 4) * ANG(PI / 4, 0, 0) * ANG(0, 0.6155, 0), tip or color:Lerp(WHITE, 0.35), mat, tr)
	end
	-- кольцо из n брусков
	function b.ring(x, y, z, r, n, w, d, color, mat, rx, ry, from, to)
		from, to = from or 0, to or PI * 2
		local len = (to - from) * r / n * 1.12
		for i = 0, n - 1 do
			local a = from + (i + 0.5) / n * (to - from)
			add("box", V3(w, len, d), CF(x, y, z) * ANG(rx or 0, ry or 0, 0) * ANG(0, 0, a) * CF(r, 0, 0), color, mat)
		end
	end
	-- любая деталь прямо по CFrame
	b.put = add
	-- брусок от точки p до точки q
	function b.beam(p, q, w, color, mat)
		return add("box", V3(w, w, (q - p).Magnitude), CFrame.lookAt((p + q) / 2, q, V3(0, 0, 1)), color, mat)
	end
	-- порода вокруг находки: камни того же цвета, что блок, только темнее
	function b.bed(n, r, size)
		for i = 0, n - 1 do
			local a = i / n * PI * 2 + 0.5
			local k = size * (0.8 + 0.4 * ((i * 7) % 3) / 2)
			add("box", V3(k, k * 1.15, k * 0.8), CF(math.cos(a) * r, math.sin(a) * r, 0.05) * ANG(i * 1.7, i * 0.9, a), base:Lerp(BLACK, 0.22 + 0.1 * (i % 3)), M.Slate)
		end
	end
	return b
end

local Ore = {}

-- сердце: квадрат на ребре и два круга
local function heart(b, x, y, z, k, thick, color, mat, tr)
	b.box(x, y - 0.25 * k, z, 2.05 * k, 2.05 * k, thick, color, mat, 0, 0, PI / 4, tr)
	for _, s in { -1, 1 } do
		b.disc(x + s * 0.725 * k, y + 0.475 * k, z, 2.05 * k, thick, color, mat, 0, 0, tr)
	end
end
-- острый треугольник из двух клиньев. cf: середина основания, +Y к вершине
local function spike(b, cf, half, h, thick, color, mat, tr)
	for _, s in { -1, 1 } do
		table.insert(b.out, { shape = "wedge", size = V3(thick, h, half), cf = cf * CF(s * half / 2, h / 2, 0) * ANG(0, -s * PI / 2, 0), color = s < 0 and color or color:Lerp(BLACK, 0.12), mat = mat, tr = tr or 0 })
	end
end

-- МИР 1 -----------------------------------------------------------------------
-- выброшенные морем брёвна: спилы с кольцами, верёвка, гвоздь
function Ore.coal(b, c)
	local bark, cut, ring = c:Lerp(BLACK, 0.3), hex("E8C894"), hex("B98A52")
	-- бревно поперёк, под ним торчат два спила с кольцами
	b.rod(0, 1.15, 0.55, 5, 1.3, bark, M.Wood, 0.16, -0.1)
	for i, q in { { -1.15, -0.95, 2.15, 0.12, 0.18 }, { 1.2, -1.05, 1.85, 0.16, -0.22 } } do
		local cf = CF(q[1], q[2], 0.2) * ANG(q[4], q[5], 0)
		local function round(z, d, thick, color)
			table.insert(b.out, { shape = "cyl", size = V3(thick, d, d), cf = cf * CF(0, 0, z) * ANG(0, PI / 2, 0), color = color, mat = M.Wood, tr = 0 })
		end
		round(0.4, q[3], 1.5, c:Lerp(BLACK, 0.12))
		round(1.16, q[3] * 0.84, 0.08, cut)
		round(1.19, q[3] * 0.56, 0.08, ring)
		round(1.22, q[3] * 0.4, 0.08, cut)
		round(1.25, q[3] * 0.14, 0.08, ring)
	end
	-- верёвка, сучок и гвоздь
	for i = 0, 2 do
		local x = -0.55 + i * 0.32
		b.rod(x, 1.15 + x * 0.16, 0.55 + x * 0.1, 0.26, 1.46, i == 1 and hex("CDB98A") or hex("EAD9B0"), M.Fabric, 0.16, -0.1)
	end
	b.rod(1.75, 1.95, 0.75, 1.1, 0.5, bark, M.Wood, 1, -0.4)
	b.box(1.35, 1.35, 1.3, 0.22, 0.22, 0.4, hex("9AA6B2"), M.Metal, 0.2, 0.2, 0)
end

-- старые монеты с дыркой, на одной зелёная патина
function Ore.iron(b, c)
	local dark, green = c:Lerp(BLACK, 0.45), hex("5FA58A")
	for i, q in { { -1.15, 0.95, 0.45, 2, 0.2, 0.35 }, { 1.1, 0.55, 0.4, 1.8, -0.25, -0.4 }, { -0.35, -1.05, 0.5, 2.1, 0.45, -0.1 }, { 1.55, -1.35, 0.3, 1.35, -0.4, 0.5 }, { -2, -0.75, 0.3, 1.2, 0.2, -0.5 } } do
		local col = i == 2 and green or c:Lerp(i % 2 == 0 and BLACK or WHITE, 0.1)
		b.disc(q[1], q[2], q[3], q[4], 0.34, col, M.CorrodedMetal, q[5], q[6])
		local cf = CF(q[1], q[2], q[3]) * ANG(q[5], q[6], 0)
		table.insert(b.out, { shape = "box", size = V3(q[4] * 0.3, q[4] * 0.3, 0.44), cf = cf * ANG(0, 0, 0.3 * i), color = dark, mat = M.Slate, tr = 0 })
		if i <= 3 then
			table.insert(b.out, { shape = "cyl", size = V3(0.4, q[4] * 0.74, q[4] * 0.74), cf = cf * ANG(0, PI / 2, 0), color = col:Lerp(BLACK, 0.18), mat = M.Metal, tr = 0 })
		end
	end
end

-- россыпь толстых золотых монет с ободком и крестом
function Ore.gold(b, c)
	local rim, lit = c:Lerp(hex("B8720A"), 0.55), c:Lerp(WHITE, 0.35)
	for i, q in { { 0.1, 0.35, 0.8, 2.7, 0.15, 0.2 }, { -1.55, -0.95, 0.5, 2, 0.5, -0.45 }, { 1.6, -1, 0.5, 1.9, 0.45, 0.45 }, { -1.5, 1.5, 0.3, 1.5, -0.4, -0.5 }, { 1.75, 1.25, 0.3, 1.4, -0.3, 0.55 } } do
		local cf = CF(q[1], q[2], q[3]) * ANG(q[5], q[6], 0)
		b.disc(q[1], q[2], q[3], q[4], 0.4, rim, M.Metal, q[5], q[6])
		table.insert(b.out, { shape = "cyl", size = V3(0.5, q[4] * 0.78, q[4] * 0.78), cf = cf * ANG(0, PI / 2, 0), color = c, mat = M.Foil, tr = 0 })
		if i <= 3 then
			for k = 0, 1 do
				table.insert(b.out, { shape = "box", size = V3(q[4] * 0.16, q[4] * 0.52, 0.6), cf = cf * ANG(0, 0, 0.35 + k * PI / 2), color = lit, mat = M.Neon, tr = 0 })
			end
		end
	end
end

-- изумруд ступенчатой огранки в золотых лапках, рядом два маленьких
function Ore.ruby(b, c)
	local gold = hex("FFC83D")
	local function cut(x, y, z, k, rz)
		local cf = CF(x, y, z) * ANG(-0.12, 0.14, rz)
		for i, s in { { 2.5, 3.2, 0.7, c:Lerp(BLACK, 0.45), M.Glass }, { 2.05, 2.7, 1.15, c:Lerp(BLACK, 0.12), M.SmoothPlastic }, { 1.35, 1.95, 1.5, c:Lerp(WHITE, 0.3), M.Neon } } do
			table.insert(b.out, { shape = "box", size = V3(s[1], s[2], s[3]) * k, cf = cf, color = s[4], mat = s[5], tr = i == 1 and 0.1 or 0 })
		end
		return cf
	end
	local cf = cut(0, 0.2, 0.55, 1, 0.24)
	for _, s in { { -1, -1 }, { 1, -1 }, { -1, 1 }, { 1, 1 } } do
		table.insert(b.out, { shape = "box", size = V3(0.42, 0.42, 0.95), cf = cf * CF(s[1] * 1.2, s[2] * 1.55, 0.1) * ANG(0, 0, PI / 4), color = gold, mat = M.Metal, tr = 0 })
	end
	cut(-1.95, -1.6, 0.3, 0.46, -0.5)
	cut(1.95, 1.75, 0.3, 0.4, 0.9)
end

-- жемчужина в щупальцах кракена
function Ore.diamond(b, c)
	local skin, cup = hex("7A3F9E"), hex("E6A9E0")
	b.ball(0, 0.1, 0.75, 2.6, c, M.SmoothPlastic)
	b.ball(-0.42, 0.62, 1.55, 0.62, WHITE, M.Neon)
	for k = 0, 2 do
		local a = k * PI * 2 / 3 + 0.5
		for i = 0, 4 do
			local r, t = 2.55 - i * 0.28, a + i * 0.4
			local w = 1.02 - i * 0.16
			b.box(math.cos(t) * r, math.sin(t) * r + 0.05, 0.25 + i * 0.3, w, 1.15 - i * 0.08, w, i % 2 == 0 and skin or skin:Lerp(BLACK, 0.14), M.SmoothPlastic, 0, 0, t + 0.22)
		end
		for i = 1, 2 do
			local r, t = 2.42 - i * 0.28, a + i * 0.4
			b.ball(math.cos(t) * r, math.sin(t) * r + 0.05, 0.68 + i * 0.3, 0.36, cup)
		end
	end
end

-- МИР 2 -----------------------------------------------------------------------
-- череп: где, размер, цвет глаз. Кости мира 2 держатся на нём
local function skull(b, cf, k, eye, bone)
	local c, dark = bone or hex("F1EDE0"), hex("10131D")
	b.put("ball", V3(1, 1, 1) * 1.7 * k, cf * CF(0, 0.25 * k, 0), c)
	b.put("box", V3(0.95, 0.75, 0.9) * k, cf * CF(0, -0.62 * k, 0.32 * k), c:Lerp(BLACK, 0.06))
	for _, s in { -1, 1 } do
		b.put("box", V3(0.56, 0.4, 0.3) * k, cf * CF(s * 0.38 * k, 0.12 * k, 0.72 * k) * ANG(0, 0, s * 0.35), dark)
		b.put("ball", V3(1, 1, 1) * 0.24 * k, cf * CF(s * 0.36 * k, 0.1 * k, 0.86 * k), eye, M.Neon)
	end
	for i = -1, 1 do
		b.put("box", V3(0.1, 0.42, 0.1) * k, cf * CF(i * 0.24 * k, -0.78 * k, 0.76 * k), dark)
	end
end
-- рог из трёх сужающихся кусков. cf: основание, +Y куда растёт, bend: куда гнётся
local function horn(b, cf, k, bend, color)
	for i = 0, 2 do
		local w, l = (0.52 - i * 0.13) * k, 0.72 * k
		if i == 2 then
			spike(b, cf, w * 0.5, l * 1.25, w * 0.8, color:Lerp(WHITE, 0.3), M.SmoothPlastic)
		else
			b.put("box", V3(w, l * 1.1, w), cf * CF(0, l / 2, 0), color:Lerp(BLACK, 0.07 * i))
		end
		cf = cf * CF(0, l * 0.95, 0) * ANG(0, 0, bend)
	end
end

-- осколок маски: рогатая личина кричит, из глазниц бьёт красный свет, полголовы отколото
function Ore.shell(b, c)
	local dark, old, red = hex("10131D"), hex("C9C3B2"), hex("FF2E4D")
	b.disc(-0.15, 0.45, 0.4, 3.3, 0.75, c, M.SmoothPlastic, -0.08, 0.1)
	b.box(-0.35, -1.05, 0.42, 2.1, 1.7, 0.66, c:Lerp(BLACK, 0.05), M.SmoothPlastic, 0, 0, 0.05)
	for _, s in { -1, 1 } do
		b.box(s * 0.78 - 0.15, 0.4, 0.76, 1.2, 0.62, 0.24, dark, M.SmoothPlastic, 0, 0, s * 0.42)
		b.box(s * 0.74 - 0.15, 0.36, 0.86, 0.72, 0.22, 0.2, red, M.Neon, 0, 0, s * 0.42)
		b.box(s * 0.8 - 0.15, 0.82, 0.8, 1.5, 0.32, 0.46, c, M.SmoothPlastic, 0, 0, s * 0.42)
	end
	b.box(-0.35, -1.05, 0.72, 1.45, 0.95, 0.24, dark)
	for i = 0, 3 do -- зубы сверху и снизу
		spike(b, CF(-0.92 + i * 0.38, -0.62, 0.86) * ANG(0, 0, PI), 0.15, i % 3 == 0 and 0.72 or 0.42, 0.24, WHITE, M.SmoothPlastic)
		spike(b, CF(-0.92 + i * 0.38, -1.56, 0.86), 0.14, 0.34, 0.22, old, M.SmoothPlastic)
	end
	horn(b, CF(-1.3, 1.45, 0.4) * ANG(0, 0, 0.75), 1, -0.5, old)
	horn(b, CF(1.0, 1.65, 0.4) * ANG(0, 0, -0.6), 0.8, 0.45, old)
	b.box(1.6, -0.95, 0.35, 0.95, 1.2, 0.5, c:Lerp(BLACK, 0.08), M.SmoothPlastic, 0.2, -0.3, 0.6)
	b.box(0.45, 1.35, 0.82, 0.12, 0.85, 0.12, red, M.Neon, 0, 0, 0.5)
	b.box(0.72, 0.85, 0.84, 0.1, 0.5, 0.12, red, M.Neon, 0, 0, -0.4)
end

-- лунный кварц: костяная рука сжимает светящийся кристалл
function Ore.pearl(b, c)
	local bone = hex("EFEADB")
	b.gem(0, 0.1, 1.5, 3, 0, 0.35, c:Lerp(WHITE, 0.35), M.Glass, 0.05, WHITE)
	b.gem(-0.75, 0.9, 0.7, 2.3, -0.42, 0.6, c, M.Neon, 0.05, WHITE)
	b.gem(0.8, 0.85, 0.72, 2.3, 0.42, 0.6, c:Lerp(hex("5E8FD0"), 0.35), M.Glass, 0.05, WHITE)
	b.gem(0.15, 1.7, 0.55, 1.6, 0.1, 0.9, c:Lerp(WHITE, 0.4), M.Neon, 0.05, WHITE)
	b.box(0, -1.75, 0.45, 1.9, 0.75, 0.7, bone, M.SmoothPlastic)
	b.box(-0.35, -2.5, 0.35, 0.42, 1.0, 0.42, bone:Lerp(BLACK, 0.12), M.SmoothPlastic, 0, 0, 0.1)
	b.box(0.35, -2.5, 0.35, 0.42, 1.0, 0.42, bone:Lerp(BLACK, 0.12), M.SmoothPlastic, 0, 0, -0.1)
	for i, q in { { -1.55, 0.55 }, { -0.62, 0.16 }, { 0.32, -0.08 }, { 1.2, -0.38 } } do -- пальцы: три сустава, коготь
		local cf = CF(q[1] * 0.62, -1.4, 0.8) * ANG(0.5, 0, q[2])
		for j = 0, 1 do
			b.put("box", V3(0.4 - j * 0.06, 0.95, 0.4), cf * CF(0, 0.46, 0), bone:Lerp(BLACK, 0.05 * ((i + j) % 2)))
			b.put("ball", V3(0.5, 0.5, 0.5) * (1 - j * 0.12), cf * CF(0, 0.95, 0), bone)
			cf = cf * CF(0, 0.95, 0) * ANG(-0.42, 0, -q[2] * 0.55)
		end
		spike(b, cf, 0.17, 0.85, 0.3, hex("2A3346"), M.SmoothPlastic)
	end
end

-- духовный кристалл: внутри заперта кричащая душа, вокруг языки холодного огня
function Ore.aqua(b, c)
	local deep, dark = hex("0B6E78"), hex("06262C")
	b.box(0, 0.1, 0.8, 2.3, 2.3, 1.3, c:Lerp(deep, 0.45), M.Glass, 0, 0, PI / 4, 0.12)
	for _, y in { -1, 1 } do
		spike(b, CF(0, 0.1 + y * 0.95, 0.85) * ANG(0, 0, y < 0 and PI or 0), 0.92, 2.0, 1.1, c, M.Glass, 0.08)
	end
	b.ball(0, 0.35, 1.05, 1.5, c:Lerp(WHITE, 0.45), M.Neon)
	b.box(0, -0.45, 1.15, 0.95, 0.95, 0.9, c:Lerp(WHITE, 0.3), M.Neon)
	for _, s in { -1, 1 } do
		b.box(s * 0.36, 0.48, 1.72, 0.36, 0.52, 0.2, dark, M.SmoothPlastic, 0, 0, s * 0.35)
	end
	b.box(0, -0.42, 1.62, 0.46, 0.85, 0.2, dark)
	for i = 0, 7 do -- пламя кольцом
		local a = i / 8 * PI * 2 + 0.39
		local r = 1.75
		spike(b, CF(math.cos(a) * r, 0.1 + math.sin(a) * r, 0.3) * ANG(0, 0, a - PI / 2 + 0.45), 0.36, i % 2 == 0 and 1.15 or 0.75, 0.4, i % 2 == 0 and c or c:Lerp(WHITE, 0.4), M.Neon)
	end
	b.bed(5, 2.2, 0.8)
end

-- голодное око: глаз в пасти. Сверху и снизу ряды клыков, зрачок щелью, от глаза идут жилы
function Ore.seacrystal(b, c)
	local bone, dark, flesh = hex("EFEADB"), hex("140810"), hex("5E1226")
	b.disc(0, 0, 0.15, 4.3, 0.5, flesh, M.SmoothPlastic)
	b.disc(0, 0, 0.3, 3.5, 0.5, dark, M.SmoothPlastic)
	b.ball(0, 0, 0.8, 2.3, hex("FFE9E4"), M.SmoothPlastic)
	b.disc(0, 0, 1.5, 1.45, 0.9, c, M.Neon)
	b.box(0, 0, 1.95, 0.32, 1.25, 0.2, dark)
	for i = 0, 2 do
		local a = i / 3 * PI * 2 + 0.5
		b.box(math.cos(a) * 0.92, math.sin(a) * 0.92, 1.38, 0.5, 0.09, 0.2, c:Lerp(BLACK, 0.2), M.SmoothPlastic, 0, 0, a)
	end
	for i = -3, 3 do -- клыки сходятся к глазу
		local x = i * 0.52
		local y = math.sqrt(math.max(0, 1.98 ^ 2 - x * x))
		local long = i % 2 == 0 and 1.0 or 0.7
		spike(b, CF(x, y, 1.05) * ANG(0.18, 0, PI - i * 0.1), 0.24, long, 0.4, i % 2 == 0 and WHITE or bone, M.SmoothPlastic)
		spike(b, CF(x, -y, 1.05) * ANG(-0.18, 0, -i * 0.1), 0.24, long, 0.4, i % 2 == 0 and bone or WHITE, M.SmoothPlastic)
	end
	for _, s in { -1, 1 } do
		spike(b, CF(s * 2.0, 0, 0.4) * ANG(0, 0, -s * PI / 2), 0.42, 0.9, 0.5, flesh:Lerp(BLACK, 0.2), M.SmoothPlastic)
	end
end

-- чёрная луна: в серпе с шипами висит чёрный череп, глаза горят фиолетовым
function Ore.abyss(b, c)
	local night = hex("1A1430")
	b.disc(-0.15, 0.1, 0.2, 4.2, 0.3, c:Lerp(BLACK, 0.55), M.Glass, 0, 0, 0.15)
	skull(b, CF(0.35, -0.05, 1.1) * ANG(0, 0.12, 0), 1.3, c:Lerp(WHITE, 0.45), night:Lerp(WHITE, 0.2))
	for i = 0, 8 do -- серп
		local a = 0.75 + i / 8 * (PI * 2 - 1.5)
		local w = 0.3 + 0.75 * math.sin(i / 8 * PI)
		b.box(math.cos(a) * (2.15 - w / 2), math.sin(a) * (2.15 - w / 2), 0.55, w, 1.35, 0.6, i % 2 == 0 and c or c:Lerp(WHITE, 0.25), M.Neon, 0, 0, a)
	end
	for i = 0, 4 do
		local a = 1.25 + i * 0.95
		spike(b, CF(math.cos(a) * 2.05, math.sin(a) * 2.05, 0.45) * ANG(0, 0, a - PI / 2), 0.26, 0.85, 0.36, night:Lerp(c, 0.35), M.SmoothPlastic)
	end
end

-- МИР 3 -----------------------------------------------------------------------
-- железо от старых машин: ржавая шестерня, за ней стальная поменьше и болт
function Ore.rust(b, c)
	local steel, dark = hex("8B8F98"), hex("3A2018")
	local function gear(x, y, z, r, n, thick, color, mat, turn)
		local cf = CF(x, y, z) * ANG(-0.1, 0.16, turn)
		b.put("cyl", V3(thick, r * 2, r * 2), cf * ANG(0, PI / 2, 0), color, mat)
		for i = 0, n - 1 do
			b.put("box", V3(r * 0.5, r * 0.46, thick * 0.94), cf * ANG(0, 0, i / n * PI * 2) * CF(r * 1.12, 0, 0), color:Lerp(BLACK, 0.08 * (i % 2)), mat)
		end
		return cf
	end
	local cf = gear(-0.4, 0.2, 0.55, 1.45, 8, 0.8, c, M.CorrodedMetal, 0.2)
	b.put("cyl", V3(0.98, 1.6, 1.6), cf * ANG(0, PI / 2, 0), c:Lerp(WHITE, 0.25), M.Metal)
	b.put("cyl", V3(1.06, 0.85, 0.85), cf * ANG(0, PI / 2, 0), dark, M.Slate)
	gear(1.75, -1.4, 0.3, 0.82, 6, 0.55, steel, M.Metal, 0.5)
	b.put("cyl", V3(0.7, 0.5, 0.5), CF(1.75, -1.4, 0.3) * ANG(-0.1, 0.16, 0) * ANG(0, PI / 2, 0), dark, M.Slate)
	-- болт: шестигранная головка
	for i = 0, 2 do
		b.box(1.75, 1.45, 0.6, 1.02, 0.6, 0.55, steel:Lerp(WHITE, 0.1 * i), M.Metal, 0, 0, i * PI / 3 + 0.2)
	end
	b.disc(1.75, 1.45, 0.62, 0.52, 0.66, c, M.CorrodedMetal)
	b.box(-1.9, -1.75, 0.2, 0.95, 0.95, 0.95, c:Lerp(BLACK, 0.3), M.CorrodedMetal, 0.8, 0.2, 0.9)
end

-- короткий толстый кварц веером
function Ore.redquartz(b, c)
	local deep = hex("9E1230")
	b.gem(0, 0, 1.55, 2, 0, 0.1, c, M.Glass, 0.08)
	for i = 0, 5 do
		local a = i * PI / 3 + 0.35
		b.gem(math.cos(a) * 1.15, math.sin(a) * 1.15, 0.95 - 0.15 * (i % 2), 1.75 - 0.35 * (i % 2), math.cos(a) * 0.75, math.sin(a) * 0.75, i % 2 == 0 and c:Lerp(deep, 0.4) or c:Lerp(WHITE, 0.15), i % 2 == 0 and M.Glass or M.Neon, 0.05)
	end
	b.bed(5, 2.35, 0.9)
end

-- жеода: в каменном кольце разноцветные капли опала
function Ore.opal(b, c)
	b.disc(0, 0, 0.1, 4.2, 0.5, hex("5B2A4E"), M.Slate)
	b.ball(-0.35, 0.3, 0.5, 2.1, c, M.SmoothPlastic)
	b.ball(1.05, -0.45, 0.4, 1.5, hex("8FF0FF"), M.SmoothPlastic)
	b.ball(-0.75, -1.15, 0.4, 1.25, hex("FFE48F"), M.SmoothPlastic)
	b.ball(0.85, 1.05, 0.35, 1.1, hex("B79BFF"), M.SmoothPlastic)
	b.ball(-0.75, 0.75, 1.35, 0.4, WHITE, M.Neon)
	b.ball(0.85, -0.2, 1.02, 0.28, WHITE, M.Neon)
	b.ring(0, 0, 0.35, 2.2, 9, 0.95, 1.05, hex("B5745A"), M.Rock)
end

-- чёрный камень с неба, внутри горит зелёное
function Ore.meteor(b, c)
	local rock = hex("4A4C5C")
	b.box(0, 0, 0.55, 2.9, 2.9, 2.5, rock, M.Rock, 0.3, 0.4, 0.3)
	b.box(0.1, 0, 0.55, 2.5, 3.1, 2.7, rock:Lerp(WHITE, 0.08), M.Rock, -0.4, 0.2, 1.1)
	for i, q in { { -0.3, 0.9, 0.35, 1.7, 0.5 }, { 0.4, 0.1, 0.3, 1.9, -0.6 }, { -0.55, -0.45, 0.3, 1.5, 0.9 }, { 0.75, -0.95, 0.26, 1.2, 0.25 }, { 1.05, 0.95, 0.24, 1, -0.9 } } do
		b.box(q[1], q[2], 1.75, q[3], q[4], 0.75, i % 2 == 0 and c or c:Lerp(WHITE, 0.3), M.Neon, 0, 0, q[5])
	end
	b.box(-2, 1.3, 0.25, 0.85, 0.85, 0.85, rock, M.Rock, 0.5, 0.3, 0.2)
	b.box(2.05, -1.35, 0.25, 0.95, 0.95, 0.95, rock, M.Rock, 0.2, 0.6, 0.5)
	b.box(-1.7, -1.75, 0.3, 0.5, 0.5, 0.5, c, M.Neon, 0.5, 0.6, 0.2)
	b.box(1.95, 1.65, 0.3, 0.4, 0.4, 0.4, c, M.Neon, 0.2, 0.6, 0.7)
end

-- шар плазмы в железной клетке
function Ore.plasma(b, c)
	local steel = hex("56606E")
	b.ball(0, 0, 0.85, 2.1, c, M.Neon)
	b.ball(0, 0, 1.25, 1.45, WHITE, M.Neon)
	b.ring(0, 0, 0.85, 1.75, 10, 0.34, 0.5, steel, M.Metal)
	for _, s in { { -1, 0 }, { 1, 0 }, { 0, -1 }, { 0, 1 } } do
		b.box(s[1] * 2.15, s[2] * 2.15, 0.5, 0.95, 0.95, 0.9, steel:Lerp(BLACK, 0.2), M.DiamondPlate, 0, 0, PI / 4)
		b.box(s[1] * 2.15, s[2] * 2.15, 0.98, 0.4, 0.4, 0.2, c:Lerp(WHITE, 0.3), M.Neon, 0, 0, PI / 4)
	end
end

-- МИР 4 -----------------------------------------------------------------------
-- полумесяц и круглые камни
function Ore.moonstone(b, c)
	for i = 0, 8 do
		local a = PI * 0.3 + (i + 0.5) / 9 * PI * 1.4
		local w = 0.25 + 1.05 * math.sin((i + 0.5) / 9 * PI)
		local r = 1.95 - w / 2
		b.box(math.cos(a) * r + 0.3, math.sin(a) * r, 0.65, w, 0.98, 0.5 + w * 0.5, i % 2 == 0 and c or hex("C4DCFA"), M.SmoothPlastic, 0, 0, a)
	end
	b.ball(1.15, 0.2, 0.6, 1.35, hex("8FB8F5"), M.Neon)
	b.ball(1.8, -1.3, 0.4, 0.8, hex("C4DCFA"))
	b.ball(1.6, 1.75, 0.4, 0.65, c)
	b.ball(0.95, 0.5, 1.15, 0.3, WHITE, M.Neon)
	b.bed(4, 2.5, 0.8)
end

-- жеода с фиолетовой щёткой
function Ore.amethyst(b, c)
	local deep = hex("4B1C8C")
	b.disc(0, 0, 0.12, 4, 0.5, deep, M.Slate)
	for i = 0, 6 do
		local a = i * PI / 3
		local x, y = i == 6 and 0 or math.cos(a) * 1.05, i == 6 and 0 or math.sin(a) * 1.05
		b.gem(x, y, i == 6 and 1 or 0.78, i == 6 and 2.1 or 1.35 + 0.35 * (i % 2), x * 0.22, y * 0.22, i % 2 == 0 and c or c:Lerp(deep, 0.35), i % 3 == 0 and M.Neon or M.Glass, 0.05, c:Lerp(WHITE, 0.45))
	end
	b.ring(0, 0, 0.35, 2.2, 9, 0.9, 1.05, hex("9A9DBE"), M.Rock)
end

-- пятиконечная звезда
function Ore.starshard(b, c)
	for i = 0, 4 do
		spike(b, CF(0, -0.1, 0.65) * ANG(0, 0, i * PI * 2 / 5) * ANG(-0.06, 0, 0) * CF(0, 0.62, 0), 0.86, 1.85, 0.8, i % 2 == 0 and c or c:Lerp(hex("FFD03D"), 0.5), M.Neon)
	end
	b.disc(0, -0.1, 0.66, 2.05, 0.84, c, M.Neon)
	b.ball(0, -0.1, 0.85, 1.15, WHITE, M.Neon)
	for _, q in { { -1.95, 1.75, 0.5 }, { 2.05, 1.6, 0.36 }, { 1.9, -2, 0.42 } } do
		b.box(q[1], q[2], 0.3, q[3], q[3], q[3], c, M.Neon, 0, 0, PI / 4)
	end
end

-- кристалл-сердце
function Ore.lunar(b, c)
	local deep = c:Lerp(hex("A3124E"), 0.6)
	heart(b, 0, 0.1, 0.55, 1.22, 0.9, deep, M.Glass, 0.05)
	heart(b, 0, 0.1, 0.62, 0.95, 1.15, c, M.SmoothPlastic)
	heart(b, 0, 0.15, 0.75, 0.5, 1.3, c:Lerp(WHITE, 0.5), M.Neon)
	b.box(-1.1, 1.1, 1.24, 0.3, 0.75, 0.1, WHITE, M.Neon, 0, 0, -0.6)
	b.gem(-1.75, -1.6, 0.6, 1.2, -0.5, -0.4, c, M.Glass, 0.05)
	b.gem(1.75, -1.6, 0.6, 1.2, 0.5, -0.4, c, M.Glass, 0.05)
end

-- затмение: чёрный диск, вокруг огненная корона
function Ore.eclipse(b, c)
	b.disc(0, 0, 0.8, 2.75, 0.7, hex("0F0B18"), M.SmoothPlastic)
	b.disc(0, 0, 0.6, 3.3, 0.6, c:Lerp(hex("FFE9A8"), 0.6), M.Neon)
	-- длинные языки короны, потом короткие
	for i = 0, 9 do
		local long = i < 5
		local a = i % 5 * PI * 2 / 5 + (long and 0 or PI / 5)
		spike(b, CF(0, 0, 0.45) * ANG(0, 0, a) * CF(0, 1.5, 0), long and 0.5 or 0.42, long and 1.35 or 0.85, 0.4, long and c or c:Lerp(hex("FFD34D"), 0.6), M.Neon)
	end
	b.ball(0.98, 0.98, 1, 0.7, WHITE, M.Neon)
end

-- МИР 5 -----------------------------------------------------------------------
-- чёрный куб разорвало на восемь частей, из щелей бьёт фиолетовый свет
function Ore.darkmatter(b, c)
	local black = hex("0D0817")
	local at = CF(0, 0, 1) * ANG(0.6155, 0, 0) * ANG(0, PI / 4, 0)
	b.put("box", V3(1.35, 1.35, 1.35), at, c:Lerp(WHITE, 0.45), M.Neon)
	for i = 0, 7 do
		local d = V3(i % 2 * 2 - 1, i // 2 % 2 * 2 - 1, i // 4 * 2 - 1)
		-- один угол улетел дальше остальных
		local far = i == 7 and 1.5 or i == 2 and 1.22 or 1
		b.put("box", V3(1.12, 1.12, 1.12), at * CF(d * 0.8 * far) * ANG(0, 0, far > 1 and 0.25 or 0), i % 2 == 0 and black or black:Lerp(c, 0.12), M.SmoothPlastic)
	end
	for i = 0, 7 do
		local d = V3(i % 2 * 2 - 1, i // 2 % 2 * 2 - 1, i // 4 * 2 - 1)
		if i ~= 7 then
			b.put("box", V3(1.06, 1.06, 1.06), at * CF(d * 0.68), c, M.Neon)
		end
	end
	for i, q in { { -2.2, 1.35, 0.42 }, { 2.25, 0.5, 0.36 }, { -1.95, -1.55, 0.34 }, { 1.7, -1.95, 0.46 }, { 0.5, 2.35, 0.3 } } do
		b.box(q[1], q[2], 0.6, q[3], q[3], q[3], i % 2 == 0 and c or black, i % 2 == 0 and M.Neon or M.SmoothPlastic, i, i * 0.7, 0.4)
	end
end

-- чёрное стекло с раскалёнными красными краями, торчит из щели
function Ore.voidglass(b, c)
	local glass = hex("17101F")
	for i, q in { { 0, 0.4, 1.5, 4, 0.1, 0.25 }, { -1.3, 0.1, 1.15, 3.2, 0.5, -0.3 }, { 1.35, -0.1, 1.2, 3.3, -0.45, 0.4 }, { -0.7, -1, 0.9, 2.3, 0.95, 0.2 }, { 0.9, -1.15, 0.85, 2.2, -0.95, -0.2 } } do
		local cf = CF(q[1], q[2], 0.55 + (i % 2) * 0.35) * ANG(-0.25, q[6], q[5])
		-- светлая подложка чуть больше стекла: по краю остаётся горящая кромка
		b.put("box", V3(q[3] + 0.2, q[4], 0.2), cf * CF(0, 0, -0.03), c, M.Neon)
		spike(b, cf * CF(0, q[4] / 2 - 0.02, -0.03), q[3] / 2 + 0.1, q[3] * 0.72, 0.2, c, M.Neon)
		b.put("box", V3(q[3], q[4], 0.3), cf, i % 2 == 0 and glass or glass:Lerp(WHITE, 0.07), M.Glass)
		spike(b, cf * CF(0, q[4] / 2 - 0.04, 0), q[3] / 2, q[3] * 0.6, 0.3, glass:Lerp(WHITE, 0.05), M.Glass)
		if i <= 3 then
			b.put("box", V3(0.1, q[4] * 0.62, 0.34), cf * CF(-q[3] * 0.22, 0.1, 0) * ANG(0, 0, 0.12), c:Lerp(WHITE, 0.6), M.Neon)
		end
	end
	b.ball(0, -1.5, 0.35, 1.5, c, M.Neon)
end

-- маленькая галактика: два рукава закручены вокруг яркого ядра
function Ore.nebula(b, c)
	local blue, violet = hex("3F8CFF"), hex("9A4DFF")
	local at = CF(0, 0, 0.95) * ANG(-0.5, 0.38, 0.3)
	b.put("ball", V3(1.35, 1.35, 1.35), at, WHITE, M.Neon)
	for i = 0, 8 do
		for arm = 0, 1 do
			local a, r = arm * PI + i * 0.38, 0.7 + i * 0.17
			local w = 0.95 - i * 0.075
			local col = i < 4 and c:Lerp(WHITE, 0.5 - i * 0.14) or c:Lerp(arm == 0 and violet or blue, (i - 3) / 5)
			b.put("box", V3(w, 0.4 + r * 0.42, 0.3 - i * 0.015), at * ANG(0, 0, a) * CF(r, 0, 0) * ANG(0, 0, -0.18), col, M.Neon)
		end
	end
	b.put("cyl", V3(0.08, 4.6, 4.6), at * ANG(0, PI / 2, 0), violet, M.Neon, 0.72)
	for i, q in { { 1.5, 1.7, 0.34 }, { -1.8, 1.35, 0.26 }, { 1.95, -1.35, 0.28 }, { -1.35, -1.85, 0.36 } } do
		b.box(q[1], q[2], 0.9, q[3], q[3], q[3], i % 2 == 0 and hex("BFE0FF") or WHITE, M.Neon, 0, 0, PI / 4)
	end
end

-- чёрная дыра: светлое кольцо и два луча
function Ore.singularity(b, c)
	local hot = hex("FFC27A")
	b.ball(0, 0, 0.95, 2, hex("050308"), M.SmoothPlastic)
	b.disc(0, 0, 0.95, 4.7, 0.14, hot, M.Neon, 1.05, 0.25)
	b.disc(0, 0, 0.95, 3.9, 0.2, c, M.Neon, 1.05, 0.25)
	b.disc(0, 0, 0.95, 2.35, 0.24, hex("150D22"), M.SmoothPlastic, 1.05, 0.25)
	b.ring(0, 0, 0.9, 1.2, 12, 0.18, 0.18, c, M.Neon)
	b.box(-0.18, 1.75, 0.85, 0.26, 2.1, 0.26, hex("BFD4FF"), M.Neon, 0, 0, 0.12)
	b.box(0.18, -1.75, 0.95, 0.26, 2.1, 0.26, hex("BFD4FF"), M.Neon, 0, 0, 0.12)
	b.disc(0, 0, 0.12, 4.4, 0.4, hex("1A1230"), M.Slate)
end

-- осколок бога: золотой ромб, крылья и нимб
function Ore.godshard(b, c)
	local lit = c:Lerp(WHITE, 0.6)
	spike(b, CF(0, -0.25, 0.8), 1.05, 2.2, 0.9, c, M.Neon)
	spike(b, CF(0, -0.25, 0.8) * ANG(0, 0, PI), 1.05, 2.1, 0.9, c:Lerp(hex("FF9E1F"), 0.35), M.Neon)
	b.box(0, -0.2, 1, 0.75, 0.75, 1.05, WHITE, M.Neon, 0, 0, PI / 4)
	for _, s in { -1, 1 } do
		for i = 0, 3 do
			local a = 0.85 - i * 0.4
			local len = 2.15 - i * 0.32
			b.box(s * (0.6 + math.cos(a) * len / 2), -0.1 + math.sin(a) * len / 2, 0.45 + 0.09 * i, len, 0.5, 0.3, i == 0 and lit or c:Lerp(hex("E8930C"), 0.28 * i), M.Metal, 0, 0, s * a)
		end
	end
	b.ring(0, 2.3, 0.7, 0.72, 10, 0.2, 0.22, lit, M.Neon, 0.75, 0)
end

local Relic, Gear = require(script.Parent.Regalia)(spike, heart, skull, horn)
local Ware, WareOrder = require(script.Parent.Wares)(spike, heart)
Trinkets.Wares = WareOrder

-- края модели спереди: левый, правый, нижний, верхний
function Trinkets.bounds(list)
	local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
	for _, q in list do
		local r, u, l, h = q.cf.RightVector, q.cf.UpVector, q.cf.LookVector, q.size / 2
		local w = math.abs(r.X) * h.X + math.abs(u.X) * h.Y + math.abs(l.X) * h.Z
		local t = math.abs(r.Y) * h.X + math.abs(u.Y) * h.Y + math.abs(l.Y) * h.Z
		x0, x1 = math.min(x0, q.cf.X - w), math.max(x1, q.cf.X + w)
		y0, y1 = math.min(y0, q.cf.Y - t), math.max(y1, q.cf.Y + t)
	end
	return x0, x1, y0, y1
end
-- модель не влезает в иконку: ставим по центру и уменьшаем
local FRAME = 2.95
local function fit(list)
	local x0, x1, y0, y1 = Trinkets.bounds(list)
	if math.max(-x0, x1, -y0, y1) <= FRAME then
		return
	end
	local mid, k = Vector3.new((x0 + x1) / 2, (y0 + y1) / 2, 0), math.min(1, 2 * FRAME / math.max(x1 - x0, y1 - y0))
	for _, q in list do
		q.cf = CF((q.cf.Position - mid) * k) * q.cf.Rotation
		q.size *= k
	end
end

-------------------------------------------------------------------------------
local cache = {}
-- список деталей: { shape = box|ball|cyl|wedge, size, cf, color, mat, tr }. rock: цвет блока, в котором лежит руда
function Trinkets.ore(id, color, rock)
	rock = rock or Color3.fromHex("6B6470")
	local key = id .. rock:ToHex()
	if not cache[key] then
		local b = brush(rock)
		Ore[id](b, color)
		fit(b.out)
		cache[key] = b.out
	end
	return cache[key]
end

-- id: герой (его именная реликвия) или номер обычной реликвии из Relics.List (atk1, hp3...)
function Trinkets.relic(id)
	local make = Relic[id] or Gear[id]
	if make and not cache[id] then
		local b = brush(BLACK)
		make(b)
		fit(b.out)
		cache[id] = b.out
	end
	return cache[id]
end

-- иконки интерфейса и товары торговца (Wares)
function Trinkets.ware(id)
	local key = "ware" .. id
	if not cache[key] then
		local b = brush(BLACK)
		Ware[id](b)
		fit(b.out)
		cache[key] = b.out
	end
	return cache[key]
end

-- СОКРОВИЩА (Treasures). worn: { сустав -> детали } прямо по телу героя, их надевает Attire. treasure: то же иконкой, лицом к игроку
local Worn, Sign = require(script.Parent.Plunder)(spike)
local REST = { tHead = CF(), tBody = CF(), tCape = CF(0, 0.95, 0.62) * ANG(-0.1, 0, 0), tBack = CF(0, 0, 0.7) }
-- с какой стороны смотреть: вещи со спины видно сзади
local SIDE = { coat = PI * 0.86, saber = 0, anchor = 0 }
function Trinkets.worn(id)
	local key = "worn" .. id
	if Worn[id] and not cache[key] then
		local out = {}
		for joint, make in Worn[id] do
			local b = brush(BLACK)
			make(b)
			out[joint] = b.out
		end
		cache[key] = out
	end
	return cache[key]
end
function Trinkets.treasure(id)
	local key = "icon" .. id
	if cache[key] then
		return cache[key]
	end
	local list = {}
	if Sign[id] then
		local b = brush(BLACK)
		Sign[id](b)
		list = b.out
	else
		-- ремни на груди в иконке не нужны
		local only = id == "saber" and "tBack" or nil
		for _, joint in { "tHead", "tBody", "tBack", "tCape" } do
			for _, q in Trinkets.worn(id) and Trinkets.worn(id)[joint] or {} do
				if not only or only == joint then
					local c = table.clone(q)
					c.cf = ANG(0, SIDE[id] or PI, 0) * REST[joint] * q.cf
					table.insert(list, c)
				end
			end
		end
		-- по размеру иконки: мелкая вещь вырастает, большая уменьшается
		local x0, x1, y0, y1 = Trinkets.bounds(list)
		local mid, k = V3((x0 + x1) / 2, (y0 + y1) / 2, 0), 5.2 / math.max(x1 - x0, y1 - y0)
		for _, q in list do
			q.cf = CF((q.cf.Position - mid) * k) * q.cf.Rotation
			q.size *= k
		end
	end
	fit(list)
	cache[key] = list
	return list
end

local SHAPE = { ball = Enum.PartType.Ball, cyl = Enum.PartType.Cylinder }
-- собрать детали в parent. at: где центр. k: размер. max: не больше стольких деталей
function Trinkets.build(parent, list, at, k, max)
	local parts = {}
	for i, q in list do
		if max and i > max then
			break
		end
		if q.tr < 1 then
			local p = Instance.new(q.shape == "wedge" and "WedgePart" or "Part")
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if SHAPE[q.shape] then
				p.Shape = SHAPE[q.shape]
			end
			p.Size, p.Color, p.Material, p.Transparency = q.size * k, q.color, q.mat, q.tr
			p.CFrame = at * CF(q.cf.Position * k) * q.cf.Rotation
			p.Parent = parent
			table.insert(parts, p)
		end
	end
	return parts
end

return Trinkets
