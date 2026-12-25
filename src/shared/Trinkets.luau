-- МАЛЕНЬКИЕ МОДЕЛИ: 25 руд и 9 именных реликвий. Только данные: где какая деталь.
-- Их показывают: блок руды в шахте (client/Ores), иконки в меню (Ui), съёмка (tests/film.luau ores и relics).
-- Место: +Z смотрит на игрока, Z = 0 это поверхность блока. Руда занимает примерно 5 на 5 студов, реликвия около 4.
-- Детали идут от главных к мелочам: телефон рисует только первые (Trinkets.Phone).
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M, PI = Enum.Material, math.pi
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local Trinkets = { Phone = 12 }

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

local Ore, Relic = {}, {}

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
-- гребешок: рёбра веером из одной точки
function Ore.shell(b, c)
	local pink = hex("FF8F80")
	local function fan(x, y, k, n, turn)
		local cf = CF(x, y, 0) * ANG(0, 0, turn)
		local function put(shape, size, at, color)
			table.insert(b.out, { shape = shape, size = size * k, cf = cf * CF(at.Position * k) * at.Rotation, color = color, mat = M.SmoothPlastic, tr = 0 })
		end
		-- тело раковины: выпуклый круг, по краю бусины рёбер
		put("cyl", V3(0.7, 3.5, 3.5), CF(0, 1.75, 0.3) * ANG(0, PI / 2, 0), c)
		for i = 0, n - 1 do
			local a = (i / (n - 1) - 0.5) * 2.35
			local len = 3.5 * math.cos(a)
			local at = CF(0, 0.1, 0.62) * ANG(0, 0, -a) * ANG(-0.05, 0, 0)
			put("box", V3(0.3, len, 0.34), at * CF(0, len / 2, 0), i % 2 == 0 and pink or pink:Lerp(WHITE, 0.45))
			put("ball", V3(0.72, 0.72, 0.72), at * CF(0, len, -0.1), i % 2 == 0 and pink or c)
		end
		put("box", V3(1.7, 0.7, 0.75), CF(0, 0.05, 0.4), pink:Lerp(BLACK, 0.12))
		put("ball", V3(0.75, 0.75, 0.75), CF(0, 0.2, 0.75), c)
	end
	fan(-0.35, -1.85, 1, 7, 0.12)
	fan(1.95, -2.2, 0.36, 5, -0.4)
end

-- раковина открыта, внутри жемчуг
function Ore.pearl(b, c)
	local out, inn = hex("6E6A7C"), hex("F7D9E6")
	b.ball(0, -0.15, 1.3, 1.7, c, M.SmoothPlastic)
	b.disc(0, 0.75, 0.35, 4.1, 0.5, out, M.Slate, 0.28, 0)
	b.disc(0, 0.7, 0.62, 3.6, 0.2, inn, M.SmoothPlastic, 0.28, 0)
	b.disc(0, -1.5, 0.95, 4, 0.55, out:Lerp(BLACK, 0.12), M.Slate, -1.05, 0)
	b.disc(0, -1.28, 1.08, 3.5, 0.24, inn, M.SmoothPlastic, -1.05, 0)
	b.ball(-0.35, 0.2, 1.9, 0.42, WHITE, M.Neon)
	b.ball(1.25, -0.85, 1.35, 0.75, c)
	b.ball(-1.3, -0.8, 1.3, 0.62, c)
	for i = -2, 2 do
		b.box(i * 0.75, 2.05 - math.abs(i) * 0.32, 0.1, 0.5, 1.2, 0.5, out:Lerp(WHITE, 0.12), M.Slate, 0.28, 0, -i * 0.3)
	end
end

-- длинные прозрачные призмы одним пучком
function Ore.aqua(b, c)
	b.gem(0, -0.6, 1.15, 3.1, 0.05, 0.62, c, M.Glass, 0.12)
	b.gem(-1.2, -0.75, 0.9, 2.4, -0.38, 0.55, c:Lerp(hex("1BA8C9"), 0.45), M.Glass, 0.1)
	b.gem(1.25, -0.6, 0.92, 2.6, 0.4, 0.5, c:Lerp(hex("1BA8C9"), 0.3), M.Glass, 0.1)
	b.gem(0.45, 0.9, 0.75, 2.2, 0.2, 0.95, c:Lerp(WHITE, 0.25), M.Neon, 0.1)
	b.gem(-0.7, -1.7, 0.6, 1.5, -0.3, -0.2, c, M.Neon, 0.1)
	b.gem(1.4, -1.75, 0.55, 1.3, 0.45, -0.25, c:Lerp(hex("1BA8C9"), 0.45), M.Glass, 0.1)
	b.bed(5, 2.1, 1)
end

-- морской ёж из синих игл
function Ore.seacrystal(b, c)
	b.ball(0, 0, 0.35, 1.9, c:Lerp(WHITE, 0.45), M.Neon)
	for i = 0, 8 do
		local ring = i < 5 and 1 or 0.5
		local a = i * (i < 5 and PI * 2 / 5 or PI / 2) + (i < 5 and 0.3 or 0.9)
		b.gem(math.cos(a) * 0.35, math.sin(a) * 0.35, i < 5 and 0.62 or 0.5, i < 5 and 2.4 or 2.5, math.cos(a) * 1.15 * ring, math.sin(a) * 1.15 * ring, i % 2 == 0 and c or c:Lerp(hex("1B2F9E"), 0.45), M.Glass, 0.05)
	end
	b.gem(0, 0, 0.6, 2.7, 0, 0, c:Lerp(WHITE, 0.3), M.Neon)
end

-- гранёный камень бездны, его держат чёрные когти
function Ore.abyss(b, c)
	local claw = hex("3A2C5C")
	for i, s in { { 2.1, c:Lerp(BLACK, 0.35), M.Glass, 0.15, 0 }, { 1.75, c, M.Neon, 0, 0.5 } } do
		table.insert(b.out, { shape = "box", size = V3(s[1], s[1], s[1]), cf = CF(0, 0, 1) * ANG(0, 0, s[5]) * ANG(PI / 4, 0, 0) * ANG(0, 0.6155, 0), color = s[2], mat = s[3], tr = s[4] })
	end
	for k = 0, 3 do
		local cf = CF(0, 0, 0) * ANG(0, 0, k * PI / 2 + PI / 4)
		for i, s in { { 2.15, 0.15, 0.9, 1.3, 0.9 }, { 1.95, 1.05, 0.7, 1.2, 0.35 }, { 1.45, 1.75, 0.45, 0.95, -0.35 } } do
			table.insert(b.out, { shape = "box", size = V3(s[3], s[3], s[4]), cf = cf * CF(s[1], 0, s[2]) * ANG(0, -s[5] + 0.35, 0), color = claw:Lerp(c, i * 0.09), mat = M.Slate, tr = 0 })
		end
	end
	b.ball(-0.5, 0.75, 2.05, 0.3, WHITE, M.Neon)
end

-- МИР 3 -----------------------------------------------------------------------
-- кубики железа вросли друг в друга
function Ore.rust(b, c)
	local steel = hex("8B8F98")
	b.box(-0.6, 0.35, 0.55, 2.1, 2.1, 2.1, c, M.CorrodedMetal, 0.5, 0.6, 0.2)
	b.box(1.15, -0.5, 0.45, 1.7, 1.7, 1.7, steel, M.Metal, 0.3, -0.7, 0.5)
	b.box(-0.75, -1.5, 0.35, 1.35, 1.35, 1.35, c:Lerp(BLACK, 0.3), M.CorrodedMetal, 0.8, 0.2, 0.9)
	b.box(1, 1.45, 0.3, 1.25, 1.25, 1.25, c:Lerp(WHITE, 0.15), M.CorrodedMetal, 0.2, 0.9, 0.4)
	b.box(-2.1, -0.5, 0.2, 0.95, 0.95, 0.95, steel:Lerp(BLACK, 0.2), M.Metal, 0.6, 0.5, 0.1)
	b.box(2.05, 0.75, 0.2, 0.8, 0.8, 0.8, c, M.CorrodedMetal, 0.4, 0.3, 0.8)
	b.box(-1.65, 1.75, 0.15, 0.85, 0.85, 0.85, steel, M.Metal, 0.7, 0.4, 0.2)
	b.box(0.6, -2.1, 0.15, 0.7, 0.7, 0.7, c:Lerp(WHITE, 0.1), M.CorrodedMetal, 0.2, 0.7, 0.6)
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
-- чёрный шар, вокруг висят кубики
function Ore.darkmatter(b, c)
	b.ball(0, 0, 0.8, 2.5, hex("0B0714"), M.SmoothPlastic)
	b.ball(0, 0, 0.55, 2.9, c, M.Neon, 0.55)
	b.ball(-0.5, 0.55, 1.75, 0.34, c:Lerp(WHITE, 0.7), M.Neon)
	for i = 0, 7 do
		local a = i * PI / 4 + 0.2
		local r = i % 2 == 0 and 2.2 or 1.95
		local s = i % 2 == 0 and 0.72 or 0.46
		b.box(math.cos(a) * r, math.sin(a) * r, 0.7 + (i % 3) * 0.4, s, s, s, i % 2 == 0 and c or c:Lerp(WHITE, 0.45), M.Neon, i, i * 0.7, a)
	end
end

-- осколки стекла торчат из щели
function Ore.voidglass(b, c)
	for i, q in { { 0, 0.4, 1.5, 4, 0.1, 0.25 }, { -1.3, 0.1, 1.15, 3.2, 0.5, -0.3 }, { 1.35, -0.1, 1.2, 3.3, -0.45, 0.4 }, { -0.7, -1, 0.9, 2.3, 0.95, 0.2 }, { 0.9, -1.15, 0.85, 2.2, -0.95, -0.2 }, { 0.75, 1.45, 0.7, 1.9, -0.2, 0.5 } } do
		local cf = CF(q[1], q[2], 0.55 + (i % 2) * 0.35) * ANG(-0.25, q[6], q[5])
		local col = i % 2 == 1 and c or c:Lerp(hex("1457C8"), 0.4)
		table.insert(b.out, { shape = "box", size = V3(q[3], q[4], 0.26), cf = cf, color = col, mat = M.Glass, tr = 0.18 })
		table.insert(b.out, { shape = "box", size = V3(0.12, q[4] * 0.96, 0.34), cf = cf * CF(q[3] / 2, 0, 0), color = c:Lerp(WHITE, 0.6), mat = M.Neon, tr = 0 })
		if i <= 3 then
			table.insert(b.out, { shape = "box", size = V3(q[3] * 0.7, q[3] * 0.7, 0.24), cf = cf * CF(0, q[4] / 2, 0) * ANG(0, 0, PI / 4), color = col, mat = M.Glass, tr = 0.1 })
		end
	end
end

-- туманность: два рукава из пыли
function Ore.nebula(b, c)
	b.ball(0, 0, 0.8, 1.5, WHITE, M.Neon)
	b.ball(0, 0, 0.65, 2, c:Lerp(WHITE, 0.35), M.Neon, 0.35)
	local blue = hex("5B8CFF")
	for i = 0, 6 do
		for arm = 0, 1 do
			local a = arm * PI + i * 0.52
			local r = 1.05 + i * 0.24
			b.ball(math.cos(a) * r, math.sin(a) * r * 0.86, 0.6 + 0.12 * (i % 3), 1.05 - i * 0.1, i % 3 == 2 and hex("C79BFF") or arm == 0 and c or blue, i % 2 == 0 and M.Neon or M.SmoothPlastic)
		end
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

-- ИМЕННЫЕ РЕЛИКВИИ ------------------------------------------------------------
-- Bozzo, Snapback Coil: пружина между двумя резиновыми чашками
function Relic.Bozzo(b)
	local red, blue, gold = hex("E8481C"), hex("2F7BE5"), hex("FFC83D")
	for i = 0, 29 do
		-- пружина: три с половиной витка
		local a = i / 30 * PI * 7
		table.insert(b.out, { shape = "box", size = V3(0.3, 0.3, 0.78), cf = CF(math.cos(a), -1.3 + i * 0.09, math.sin(a)) * ANG(0, -a, 0) * ANG(-0.12, 0, 0), color = i % 2 == 0 and gold or gold:Lerp(WHITE, 0.15), mat = M.Metal, tr = 0 })
	end
	for _, s in { -1, 1 } do
		local col = s < 0 and blue or red
		table.insert(b.out, s < 0 and 1 or 2, { shape = "cyl", size = V3(0.75, 2.9, 2.9), cf = CF(0, s * 1.65, 0) * ANG(0, 0, PI / 2), color = col, mat = M.SmoothPlastic, tr = 0 })
		table.insert(b.out, { shape = "cyl", size = V3(0.34, 2.3, 2.3), cf = CF(0, s * 2.12, 0) * ANG(0, 0, PI / 2), color = col:Lerp(WHITE, 0.3), mat = M.SmoothPlastic, tr = 0 })
	end
	b.ball(0, 2.45, 0, 0.75, gold, M.Metal)
end

-- Tazo, Three-Cut Whetstone: точильный камень, три прорези светятся
function Relic.Tazo(b)
	local stone, glow = hex("6E8075"), hex("FF8A1E")
	b.box(0, 0, 0, 4, 1.55, 1.5, stone, M.Slate, 0, 0, 0.22)
	b.box(0, 0.05, 0, 3.7, 1.7, 1.3, stone:Lerp(WHITE, 0.14), M.Slate, 0, 0, 0.22)
	for i = -1, 1 do
		local cf = CF(0, 0, 0) * ANG(0, 0, 0.22) * CF(i * 0.85 - 0.25, 0.2, 0.62) * ANG(0, 0, -0.42)
		table.insert(b.out, { shape = "box", size = V3(0.2, 1.75, 0.5), cf = cf, color = glow, mat = M.Neon, tr = 0 })
		table.insert(b.out, { shape = "box", size = V3(0.08, 1.6, 0.56), cf = cf, color = hex("FFF1CF"), mat = M.Neon, tr = 0 })
	end
	-- зелёная повязка с узлом
	local cloth = hex("3E8E46")
	for i, w in { 0.6, 0.28 } do
		table.insert(b.out, { shape = "box", size = V3(w, 1.86 + i * 0.03, 1.66 + i * 0.03), cf = ANG(0, 0, 0.22) * CF(1.45, 0, 0), color = cloth:Lerp(BLACK, (i - 1) * 0.25), mat = M.Fabric, tr = 0 })
	end
	b.box(1.75, -1.15, 0.7, 0.42, 1.3, 0.14, cloth, M.Fabric, 0.2, 0, 0.35)
	b.box(1.2, -1.2, 0.72, 0.42, 1.1, 0.14, cloth:Lerp(BLACK, 0.2), M.Fabric, 0.2, 0, -0.1)
	b.ball(1.42, -0.62, 0.8, 0.55, cloth:Lerp(WHITE, 0.12), M.Fabric)
end

-- Skarn, Last Encore Box: музыкальная шкатулка, из неё поднимается огонёк
function Relic.Skarn(b)
	local wood, brass, ice = hex("3A2446"), hex("E2B04A"), hex("7FD8FF")
	b.box(0, -0.95, 0, 3.4, 1.6, 2.4, wood, M.Wood)
	b.box(0, 0.55, -1.15, 3.4, 2.1, 0.3, wood:Lerp(WHITE, 0.08), M.Wood, 0.32, 0, 0)
	b.box(0, 0.55, -0.98, 2.9, 1.65, 0.1, hex("9A3CC8"), M.Fabric, 0.32, 0, 0)
	b.rod(0, -0.1, 0.3, 2.5, 0.85, brass, M.Metal)
	for i = 0, 7 do
		local a = i * 1.3
		b.box(-1.05 + i * 0.3, -0.1 + math.cos(a) * 0.42, 0.3 + math.sin(a) * 0.42, 0.12, 0.16, 0.16, brass:Lerp(WHITE, 0.5), M.Metal)
	end
	b.ball(0, 1.05, 0.15, 1.05, ice, M.Neon, 0.15)
	b.box(0, 1.62, 0.15, 0.6, 0.6, 0.6, ice, M.Neon, PI / 4, 0, PI / 4)
	b.ball(0, 0.95, 0.3, 0.6, WHITE, M.Neon)
	b.rod(1.95, -0.85, 0, 0.6, 0.22, brass, M.Metal)
	b.box(2.2, -0.5, 0, 0.18, 0.9, 0.22, brass, M.Metal)
	b.ball(2.25, -0.05, 0, 0.4, hex("F4F3EE"))
	for _, x in { -1, 1 } do
		b.box(x * 1.62, -0.95, 1.12, 0.3, 1.7, 0.3, brass, M.Metal)
	end
	b.box(0, -0.75, 1.24, 0.6, 0.7, 0.12, brass, M.Metal)
	b.box(0, -0.8, 1.32, 0.16, 0.3, 0.08, wood)
end

-- Tilda, Stormglass: стеклянный шар с тучей и молнией в латунном кольце
function Relic.Tilda(b)
	local brass, cloud = hex("E2B04A"), hex("E9F3FF")
	b.ball(0, 0.35, 0, 3.3, hex("7CC4FF"), M.Glass, 0.62)
	b.ball(-0.5, 0.75, 0.1, 1.15, cloud)
	b.ball(0.45, 0.85, 0, 1.35, cloud)
	b.ball(1, 0.6, 0.15, 0.85, cloud:Lerp(BLACK, 0.12))
	b.ball(-0.95, 0.55, 0.1, 0.75, cloud:Lerp(BLACK, 0.12))
	b.box(0.12, 0.05, 0.45, 0.32, 0.85, 0.2, hex("FFE03D"), M.Neon, 0, 0, -0.5)
	b.box(0.02, -0.5, 0.45, 0.3, 0.75, 0.2, hex("FFE03D"), M.Neon, 0, 0, 0.55)
	b.box(-0.02, -0.92, 0.45, 0.2, 0.6, 0.18, hex("FFF6B0"), M.Neon, 0, 0, -0.45)
	b.ring(0, 0.35, 0, 1.8, 14, 0.28, 0.5, brass, M.Metal)
	b.box(0, -1.75, 0, 1.3, 0.7, 1.1, brass:Lerp(BLACK, 0.15), M.Metal)
	b.box(0, -2.2, 0, 2.3, 0.4, 1.6, hex("6B4326"), M.Wood)
	b.disc(0, 2.45, 0, 0.8, 0.22, brass, M.Metal)
	b.ball(-0.85, 1.35, 1.05, 0.35, WHITE, M.Neon, 0.1)
end

-- Bramble, Lucky Seed Pouch: мешочек, из него лезет четырёхлистник
function Relic.Bramble(b)
	local bag, leaf = hex("B98552"), hex("4FCB4A")
	b.ball(0, -0.85, 0, 2.9, bag, M.Fabric)
	b.box(0, -1.95, 0, 2.1, 0.75, 1.9, bag:Lerp(BLACK, 0.12), M.Fabric)
	b.rod(0, 0.55, 0, 0.75, 1.5, bag:Lerp(WHITE, 0.12), M.Fabric, PI / 2)
	b.rod(0, 0.42, 0, 0.26, 1.72, hex("E0C04A"), M.Fabric, PI / 2)
	b.box(0, 1.15, 0, 0.18, 1.1, 0.18, leaf:Lerp(BLACK, 0.3), M.Grass)
	for i = 0, 3 do
		local cf = CF(0, 1.85, 0.12) * ANG(-0.2, 0, i * PI / 2 + PI / 4)
		table.insert(b.out, { shape = "box", size = V3(0.62, 0.62, 0.18), cf = cf * CF(0, 0.5, 0) * ANG(0, 0, PI / 4), color = leaf, mat = M.SmoothPlastic, tr = 0 })
		for _, s in { -1, 1 } do
			table.insert(b.out, { shape = "cyl", size = V3(0.18, 0.64, 0.64), cf = cf * CF(s * 0.22, 0.74, 0) * ANG(0, PI / 2, 0), color = leaf:Lerp(WHITE, 0.14), mat = M.SmoothPlastic, tr = 0 })
		end
	end
	b.ball(0, 1.85, 0.25, 0.32, hex("E2FF9E"), M.Neon)
	b.ball(-1.45, -2.05, 0.75, 0.6, hex("7A4A26"), M.Wood)
	b.ball(1.5, -2.1, 0.6, 0.5, leaf, M.Neon)
	b.box(0, -0.85, 1.4, 0.95, 0.95, 0.2, hex("8A5A32"), M.Fabric, 0, 0, 0.1)
end

-- Rukko, Ember Mill: перечница, вместо перца угли
function Relic.Rukko(b)
	local wood, brass, fire = hex("7B2D1E"), hex("E2B04A"), hex("FF7A1F")
	b.rod(0, -1.5, 0, 1.3, 2.2, wood, M.Wood, PI / 2)
	b.rod(0, -0.35, 0, 1.5, 1.55, fire, M.Neon, PI / 2, 0, 0.1)
	b.rod(0, 0.85, 0, 1.1, 1.95, wood, M.Wood, PI / 2)
	b.ball(0, 1.6, 0, 1.6, wood:Lerp(WHITE, 0.1), M.Wood)
	b.rod(0, -2.2, 0, 0.35, 2.55, brass, M.Metal, PI / 2)
	b.rod(0, -0.95, 0, 0.26, 2, brass, M.Metal, PI / 2)
	b.rod(0, 0.32, 0, 0.26, 1.95, brass, M.Metal, PI / 2)
	b.ball(0, 2.5, 0, 0.55, brass, M.Metal)
	b.rod(0.75, 2.15, 0, 1.5, 0.2, brass, M.Metal, 0.12)
	b.ball(1.5, 2.25, 0, 0.45, hex("F4EBD8"))
	for i = 0, 3 do
		local a = i * PI / 2 + PI / 4
		b.box(math.cos(a) * 0.82, -0.35, math.sin(a) * 0.82, 0.2, 1.3, 0.2, brass:Lerp(BLACK, 0.2), M.Metal)
	end
	for i, q in { { -1.45, -1.85, 0.7, 0.4 }, { 1.55, -1.6, 0.6, 0.34 }, { -1.25, -0.9, 0.9, 0.26 }, { 1.35, -0.55, 0.8, 0.24 }, { -1.65, 0.1, 0.5, 0.2 } } do
		b.box(q[1], q[2], q[3], q[4], q[4], q[4], i % 2 == 0 and hex("FFD34D") or fire, M.Neon, i, i * 0.6, 0.4)
	end
end

-- Brannok, Caldera Heart: базальтовое сердце, в трещинах лава
function Relic.Brannok(b)
	local rock, lava = hex("40343A"), hex("FF6A1A")
	heart(b, 0, 0, 0, 1.35, 1.5, rock, M.Basalt)
	heart(b, 0, 0, 0, 1.15, 1.75, rock:Lerp(BLACK, 0.28), M.Basalt)
	-- трещина молнией сверху вниз и ветки
	for i, q in { { 0.12, 0.62, 0.4, 0.95, -0.35 }, { -0.1, -0.02, 0.4, 0.9, 0.5 }, { 0.1, -0.68, 0.36, 0.95, -0.4 }, { -0.02, -1.3, 0.28, 0.75, 0.2 }, { -0.75, 0.28, 0.26, 1.15, 1.05 }, { 0.85, 0.35, 0.26, 1.2, -1.15 }, { -1.25, 0.85, 0.2, 0.8, -0.3 }, { 1.3, 0.95, 0.2, 0.75, 0.4 }, { 0.6, -0.95, 0.22, 0.8, -1 } } do
		b.box(q[1], q[2], 0.5, q[3], q[4], 0.85, i <= 4 and hex("FFC14A") or lava, M.Neon, 0, 0, q[5])
	end
	b.ball(0, 0.1, 0.78, 0.8, hex("FFF0B8"), M.Neon)
	-- жерла сверху, из них капает магма
	for _, s in { -1, 1 } do
		b.box(s * 0.85, 1.95, 0, 0.95, 0.75, 0.95, rock:Lerp(WHITE, 0.08), M.Basalt, 0, 0, -s * 0.18)
		b.box(s * 0.9, 2.28, 0, 0.66, 0.3, 0.66, lava, M.Neon, 0, 0, -s * 0.18)
		b.box(s * 0.98, 1.85, 0.5, 0.26, 0.9, 0.16, lava, M.Neon, 0, 0, -s * 0.18)
	end
	b.box(-1.7, -1.55, 0.4, 0.42, 0.42, 0.42, lava, M.Neon, 0.5, 0.6, 0.2)
	b.box(1.65, -1.7, 0.4, 0.34, 0.34, 0.34, hex("FFC14A"), M.Neon, 0.3, 0.2, 0.7)
end

-- Selka, Fourth Moon: маленькая луна в серебряном кольце, вокруг неё ходит осколок
function Relic.Selka(b)
	local moon, silver = hex("B07BFF"), hex("D9D6EC")
	b.ball(0, 0, 0, 2.4, moon, M.SmoothPlastic)
	b.ball(0.1, -0.05, -0.1, 2.7, hex("7A2BE0"), M.Neon, 0.7)
	for _, q in { { -0.55, 0.45, 0.95, 0.62 }, { 0.5, -0.1, 1.02, 0.45 }, { -0.1, -0.65, 0.95, 0.36 }, { 0.35, 0.7, 0.88, 0.3 } } do
		b.disc(q[1], q[2], q[3], q[4], 0.12, moon:Lerp(BLACK, 0.28), nil, -q[2] * 0.85, q[1] * 0.85)
	end
	b.ring(0, 0, 0, 2.15, 16, 0.24, 0.3, silver, M.Metal, 1.15, 0.3)
	b.box(2.05, 0.55, 0.65, 0.62, 0.62, 0.62, hex("FF9DF5"), M.Neon, PI / 4, 0.6, 0.2)
	b.ball(-2, -0.45, 0.5, 0.5, hex("DDB8FF"), M.Neon)
	-- стрелка компаса сверху и снизу
	for _, s in { -1, 1 } do
		b.box(0, s * 1.85, 0, 0.6, 0.6, 0.3, silver, M.Metal, 0, 0, PI / 4)
		b.box(0, s * 2.25, 0, 0.36, 0.36, 0.26, s > 0 and hex("FF9DF5") or silver, s > 0 and M.Neon or M.Metal, 0, 0, PI / 4)
	end
end

-- Hodrek, Broken Keel: якорь, треснувший пополам, из трещины светит море
function Relic.Hodrek(b)
	local iron, sea = hex("4B5866"), hex("25C7C4")
	b.box(0, 0.75, 0, 0.7, 2.3, 0.6, iron, M.Metal)
	b.box(0.12, -1.0, 0, 0.7, 1.6, 0.6, iron:Lerp(BLACK, 0.12), M.Metal, 0, 0, -0.14)
	b.box(0.02, -0.28, 0.06, 1.15, 0.24, 0.7, sea, M.Neon, 0, 0, 0.5)
	b.box(0.04, -0.12, 0.1, 0.85, 0.12, 0.72, WHITE, M.Neon, 0, 0, 0.5)
	b.box(0, 1.35, 0, 2.5, 0.5, 0.5, hex("8A5A32"), M.Wood)
	for _, s in { -1, 1 } do
		b.ball(s * 1.3, 1.35, 0, 0.66, hex("EDB544"), M.Metal)
		for i = 0, 2 do
			local a = -PI / 2 + s * (0.3 + i * 0.42)
			b.box(math.cos(a) * 1.95 + 0.1, math.sin(a) * 1.95 + 0.1, 0, 0.95, 0.55, 0.55, iron:Lerp(BLACK, i * 0.06), M.Metal, 0, 0, a + PI / 2)
		end
		local a = -PI / 2 + s * 1.62
		b.box(math.cos(a) * 1.95 + 0.1, math.sin(a) * 1.95 + 0.15, 0, 0.95, 0.95, 0.5, iron, M.Metal, 0, 0, PI / 4)
		b.box(math.cos(a) * 1.95 + 0.1, math.sin(a) * 1.95 + 0.15, 0.05, 0.4, 0.4, 0.6, sea, M.Neon, 0, 0, PI / 4)
	end
	b.ring(0, 2.3, 0, 0.55, 8, 0.24, 0.26, hex("EDB544"), M.Metal)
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
		cache[key] = b.out
	end
	return cache[key]
end

function Trinkets.relic(heroId)
	if not Relic[heroId] then
		return nil
	end
	if not cache[heroId] then
		local b = brush(BLACK)
		Relic[heroId](b)
		cache[heroId] = b.out
	end
	return cache[heroId]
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
