-- ДЕКОРАЦИИ ПОЯВЛЕНИЙ БЕЗ СЕТОК: если в Roblox выключен Mesh API, прозрачный лёд, пустую печь, жерло и плиту шарами не заменить,
-- босса за ними не видно. Здесь они собраны руками из досок. Берёт client/Intro. Остальным вещам хватает запасных деталей самой модели Stage.
-- Размеры и места как у модели (единица: рост героя, перёд: -Z), paints: свет и тень
local CF, ANG, V = CFrame.new, CFrame.Angles, Vector3.new
local TAU = math.pi * 2
local paints = {
	Ice = { "9FE0FF", "2F78C8" }, IceL = { "CDEFFF", "4C96DC" }, Snow = { "F4FCFF", "A9D6F0" },
	Brick = { "B4573C", "4A1C18" }, BrickD = { "8A3E30", "341412" }, BrickL = { "CC7050", "642820" }, Stone = { "A49A94", "4A4240" }, Ink = { "1A1014", "080406" },
	Iron = { "5E6674", "1C2028" }, IronD = { "444A58", "14161E" }, IronL = { "98A2B2", "3A4250" }, Glow = { "C48CFF", "7A3FE0" },
	Basalt = { "4A4048", "161016" }, BasaltL = { "625660", "221A22" }, Slate = { "7E8A86", "2A3634" }, SlateL = { "A3B0AA", "485654" },
}
-- joints[сустав]: строки как в поле simple модели. keep[сустав]: какие строки самой модели оставить
local joints, keep = {}, {}
local on
local function put(paint, form, size, cf, finish)
	local c = { cf:GetComponents() }
	table.insert(joints[on], { on, finish or "matte", paint, form, size.X, size.Y, size.Z, table.unpack(c) })
end
local function box(paint, w, h, d, x, y, z, finish)
	put(paint, "box", V(w, h, d), CF(x, y, z), finish)
end
local function open(joint, left)
	on, joints[joint], keep[joint] = joint, {}, left or {}
end

-- ЛЁД: гранёный столб, светлые рёбра, снег сверху и острые кристаллы по бокам. Спереди пусто: лицо видно
open("ice")
box("Ice", 5.4, 7.6, 3.4, 0, 3.9, -0.1)
put("Ice", "box", V(3.6, 7.2, 3.6), CF(0, 3.9, -0.1) * ANG(0, TAU / 8, 0))
open("frost")
for _, x in { -1, 1 } do
	for _, z in { -1, 1 } do
		put("Snow", "box", V(0.16, 7.7, 0.16), CF(x * 2.7, 3.9, -0.1 + z * 1.7))
		put("Snow", "wedge", V(0.7, 1.1, 1.6), CF(x * 2.4, 0.5, -0.1 + z * 2.1) * ANG(0, z > 0 and math.pi or 0, 0))
	end
	box("Snow", 0.14, 0.14, 3.4, x * 2.7, 7.7, -0.1)
	-- кристаллы растут наружу
	for i, q in { { 3.3, 5.6, 0.5, 0.34 }, { 4.1, 3.8, -0.6, 0.56 }, { 3.1, 6.8, 1.4, 0.2 }, { 3.7, 2.5, -1.7, 0.42 } } do
		local cf = CF(x * q[1], q[2] * 0.42, q[3]) * ANG(0, 0, -x * q[4])
		put(i % 2 == 0 and "IceL" or "Ice", "box", V(0.95, q[2], 0.95), cf * ANG(0, 0.6, 0))
		put("IceL", "wedge", V(0.94, 1.5, 0.94), cf * CF(0, q[2] / 2 + 0.7, 0) * ANG(0, 0.6, 0))
	end
end
box("Snow", 5.5, 0.14, 0.14, 0, 7.7, -1.8)
box("Snow", 5.5, 0.14, 0.14, 0, 7.7, 1.6)
put("IceL", "wedge", V(3.4, 1.7, 2.6), CF(-1, 8.4, -0.1) * ANG(0, 0.5, 0))
put("Snow", "wedge", V(2.2, 1.2, 2), CF(1.3, 8.2, 0.1) * ANG(0, 2.6, 0))

-- ПЕЧЬ: две стены, свод, труба, чёрное нутро с жаром. Проём пустой: из него выходят
open("oven")
box("Stone", 8.4, 0.5, 5.9, 0, 0.25, 0)
for _, x in { -1, 1 } do
	box("Brick", 2, 6.6, 5, x * 2.9, 3.8, 0)
	put("Brick", "wedge", V(5, 1.5, 2), CF(x * 2.9, 7.85, 0) * ANG(0, -x * math.pi / 2, 0))
	box("Stone", 0.5, 6.6, 0.5, x * 2.05, 3.6, -2.6)
	for _, y in { 2.1, 5.2 } do
		box("IronD", 2.12, 0.34, 5.12, x * 2.9, y, 0, "metal")
		box("IronL", 0.3, 0.3, 0.14, x * 3.3, y, -2.6, "metal")
	end
	for i, y in { 1.2, 3, 3.7, 4.4, 6.1 } do
		box(i % 2 == 0 and "BrickD" or "BrickL", 0.8, 0.42, 0.2, x * (2.75 + (i % 3) * 0.36), y, -2.48)
	end
end
box("BrickD", 3.9, 6.7, 0.5, 0, 3.7, 2.2)
box("Ink", 3.8, 6.4, 0.2, 0, 3.6, 1.86)
box("Ink", 3.7, 0.12, 4.6, 0, 0.54, 0)
box("Glow", 3.1, 2.1, 0.2, 0, 1.6, 1.7, "gem")
box("Glow", 2, 1.4, 0.2, -0.3, 3.1, 1.72, "gem")
box("Brick", 5.8, 1.5, 4.9, 0, 7.9, 0)
box("Stone", 4.6, 0.7, 0.6, 0, 7, -2.6)
box("BrickD", 4.4, 0.9, 3.8, 0, 8.9, 0)
box("BrickD", 1.9, 2, 1.8, 0, 9.9, 0)
box("Stone", 2.3, 0.4, 2.2, 0, 10.9, 0)

-- ДВЕРЬ печи: плита, рама, три щели с жаром, колесо, заклёпки
open("door")
box("Iron", 3.5, 6.3, 0.3, 0, 0, -0.15, "metal")
for _, x in { -1, 1 } do
	box("IronD", 0.36, 6.4, 0.2, x * 1.6, 0, -0.36, "metal")
	for _, y in { -2.6, -0.9, 0.9, 2.6 } do
		box("IronL", 0.2, 0.2, 0.14, x * 1.6, y, -0.5, "metal")
	end
end
for _, y in { -3, 2.5 } do
	box("IronD", 3.4, 0.36, 0.2, 0, y, -0.36, "metal")
end
for i = 0, 2 do
	box("Glow", 1.9, 0.24, 0.1, 0, 0.6 + i * 0.5, -0.33, "gem")
end
put("IronL", "cyl", V(1.2, 0.12, 1.2), CF(0, -1.2, -0.4) * ANG(TAU / 4, 0, 0), "metal")
put("IronD", "cyl", V(0.86, 0.12, 0.86), CF(0, -1.2, -0.43) * ANG(TAU / 4, 0, 0), "metal")
for i = 0, 1 do
	put("IronL", "box", V(1.2, 0.14, 0.12), CF(0, -1.2, -0.5) * ANG(0, 0, i * TAU / 4), "metal")
end

-- ЖЕРЛО: кольцо базальтовых глыб с наклоном наружу, между ними светятся щели
open("vent")
for i = 1, 12 do
	local a = i / 12 * TAU
	local cf = ANG(0, a, 0) * CF(0, 0.75 + (i * 5 % 4) * 0.12, -3.5) * ANG(0.42, 0, 0)
	put(i % 3 == 0 and "BasaltL" or "Basalt", "box", V(1.9, 2.5, 1.5), cf)
	put("Glow", "box", V(0.24, 2.1, 1.3), ANG(0, a + TAU / 24, 0) * CF(0, 0.7, -3.42) * ANG(0.42, 0, 0), "gem")
	if i % 2 == 0 then
		put("Basalt", "wedge", V(2.2, 1.1, 1.6), ANG(0, a + 0.2, 0) * CF(0, 0.5, -4.7))
	end
end

-- ПЛИТА Tazo: ровные плиты вместо яиц, знак остаётся от модели
for name, q in { slab2 = { 5.36, 2.7, 0.1 }, slab3 = { 5.24, 2.8, 0 }, slab4 = { 5, 2.2, -0.35 } } do
	open(name, { gem = true })
	box("SlateL", q[1], q[2], 1.1, 0, q[3], 0)
	box("Slate", q[1] - 0.3, q[2] - 0.1, 1.24, 0, q[3], 0.06)
end
-- знак модели тут сплошной: середину закрываем камнем, остаются два серпа
on = "slab2"
put("SlateL", "egg", V(2.7, 1.75, 0.16), CF(0.3, 0.12, -0.6))
on = "slab3"
put("SlateL", "egg", V(1.5, 1.95, 0.16), CF(0.36, 0.12, -0.59))

-- ОБРУЧИ бочки: два железных кольца, знак и дно остаются от модели
open("hoops", { matte = true })
for i = 1, 10 do
	for _, y in { 0.75, 2.75 } do
		put("Iron", "box", V(1.08, 0.3, 0.16), ANG(0, i / 10 * TAU, 0) * CF(0, y, -1.68), "metal")
	end
end

return { joints = joints, keep = keep, paints = paints }
