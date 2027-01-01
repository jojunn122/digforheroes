-- ИКОНКИ ИНТЕРФЕЙСА И ТОВАРЫ ТОРГОВЦА: монета, сила, зелья, сундук с рудой, следы, значки кнопок. Только данные, как в Regalia:
-- кисти приходят из Trinkets, место около 5 студов, лицом к +Z, главные детали первыми. Рисует их меню (Ui, icon "wares").
-- Order: порядок в листе assets/icons/wares.png, новые добавляй в конец.
local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local M, PI = Enum.Material, math.pi
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local Order = {
	"coin", "power", "heart", "shop", "crown",
	"hero", "speed", "luck", "might", "gold",
	"crate", "trail", "ember", "void", "hat",
	"pick", "anvil", "compass", "ink", "gate",
	"star", "bolt", "clover", "up", "auto",
}

return function(spike, heart)
	local W = {}
	local GOLD, LIT, DARK = hex("FFB81F"), hex("FFE48A"), hex("B8740C")

	-- звезда из пяти лучей
	local function star(b, x, y, z, k, thick, color)
		for i = 0, 4 do
			spike(b, CF(x, y, z) * ANG(0, 0, i * PI * 2 / 5) * CF(0, 0.34 * k, 0), 0.42 * k, 0.86 * k, thick, i % 2 == 0 and color or color:Lerp(BLACK, 0.1), M.SmoothPlastic)
		end
		b.disc(x, y, z, 0.98 * k, thick * 1.04, color)
	end
	local function coin(b, x, y, z, d, rx, ry)
		b.disc(x, y, z, d, d * 0.16, GOLD, M.SmoothPlastic, rx, ry)
		b.disc(x, y, z + 0.02, d * 0.8, d * 0.175, DARK, M.SmoothPlastic, rx, ry)
		b.disc(x, y, z + 0.03, d * 0.72, d * 0.185, LIT, M.SmoothPlastic, rx, ry)
	end

	function W.coin(b)
		coin(b, 0, 0, 0, 5.2)
		star(b, 0, 0, 0.3, 1.25, 0.5, GOLD)
		b.ball(-1.5, 1.6, 0.6, 0.45, WHITE, M.Neon)
	end
	-- скрещённые клинки: сила
	function W.power(b)
		for _, s in { -1, 1 } do
			local at = CF(0, 0, s * 0.25) * ANG(0, 0, s * 0.72)
			b.put("box", V3(0.95, 3.4, 0.35), at * CF(0, 0.75, 0), hex("D7E4F5"))
			b.put("box", V3(0.3, 3.3, 0.42), at * CF(0, 0.75, 0), hex("8EA6C4"))
			spike(b, at * CF(0, 2.4, 0), 0.47, 0.95, 0.35, hex("F2F8FF"), M.SmoothPlastic)
			b.put("box", V3(2, 0.45, 0.6), at * CF(0, -1.05, 0), GOLD)
			b.put("box", V3(0.5, 1.2, 0.5), at * CF(0, -1.8, 0), hex("7A3B22"))
			b.put("ball", V3(0.75, 0.75, 0.75), at * CF(0, -2.5, 0), hex("FF4D5E"))
		end
	end
	function W.heart(b)
		heart(b, 0, -0.1, 0, 1.55, 1, hex("FF3B58"))
		b.ball(-1.1, 1.1, 0.5, 0.8, hex("FFC2CC"), M.Neon)
	end
	-- лавка с полосатым навесом
	function W.shop(b)
		b.box(0, -1.1, 0, 4, 2.6, 1.6, hex("A8683A"), M.Wood)
		b.box(0, -0.9, 0.5, 3.1, 1.6, 1.4, hex("3A2444"))
		b.box(0, -1.9, 0.9, 4.4, 0.5, 1.2, hex("D79A58"), M.Wood)
		for i = -2, 2 do
			local c = i % 2 == 0 and hex("FF4D5E") or hex("FFF3E2")
			b.box(i * 0.98, 1.05, 0.7, 0.98, 1.5, 0.35, c, nil, -0.55)
			b.disc(i * 0.98, 0.42, 1.08, 0.98, 0.35, c)
		end
		b.box(0, 1.8, 0.2, 5, 0.35, 1, GOLD)
		coin(b, -0.8, -0.8, 1.4, 1.2)
		b.ball(0.8, -0.95, 1.4, 1, hex("4BD1FF"))
	end
	function W.crown(b)
		b.box(0, -1.3, 0, 4.4, 1.1, 1.2, GOLD)
		b.box(0, -1.75, 0.1, 4.7, 0.45, 1.3, LIT)
		for i, q in { { 0, 2.5, 0.95 }, { -1.55, 2, 0.8 }, { 1.55, 2, 0.8 } } do
			spike(b, CF(q[1], -0.8, 0), q[3], q[2], 0.9, GOLD, M.SmoothPlastic)
			b.ball(q[1], -0.7 + q[2], 0, 0.75, i == 1 and hex("FF3B58") or LIT)
		end
		for i = -1, 1 do
			b.box(i * 1.35, -1.15, 0.62, 0.6, 0.6, 0.3, i == 0 and hex("FF3B58") or hex("4BD1FF"), nil, 0, 0, PI / 4)
		end
	end
	-- герой в плаще и шлеме
	function W.hero(b)
		b.box(0, -1.5, -0.3, 3.7, 2.4, 0.6, hex("E2314A"))
		b.box(0, -1.45, 0.1, 2.7, 2.1, 1.1, hex("3E9BFF"))
		b.box(0, -1.9, 0.65, 2.8, 0.45, 0.3, GOLD)
		star(b, 0, -0.95, 0.75, 0.55, 0.25, GOLD)
		b.ball(0, 0.9, 0.2, 2.6, hex("FFD2A8"))
		b.put("cyl", V3(1.2, 2.8, 2.8), CF(0, 1.7, 0.1) * ANG(0, 0, PI / 2), hex("3E9BFF"))
		b.box(0, 1.25, 0.9, 2.5, 0.35, 1.3, GOLD)
		spike(b, CF(0, 2.1, 0), 0.5, 1, 0.6, hex("E2314A"), M.SmoothPlastic)
		for _, s in { -1, 1 } do
			b.box(s * 0.5, 0.75, 1.45, 0.28, 0.5, 0.15, hex("221A33"))
		end
	end

	-- колба: стекло, жидкость, пробка, ярлык
	local function flask(b, liquid, lit, mark)
		b.ball(0, -0.8, 0, 3.7, liquid)
		b.ball(0, -0.8, 0, 4, hex("DDF3FF"), M.Glass, 0.6)
		b.put("cyl", V3(1.7, 1.4, 1.4), CF(0, 1.4, 0) * ANG(0, 0, PI / 2), liquid:Lerp(WHITE, 0.45))
		b.put("cyl", V3(0.4, 1.9, 1.9), CF(0, 1.35, 0) * ANG(0, 0, PI / 2), GOLD)
		b.put("cyl", V3(0.9, 1.15, 1.15), CF(0, 2.45, 0) * ANG(0, 0, PI / 2), hex("B07A46"), M.Wood)
		b.ball(-1, 0.05, 1.45, 0.65, WHITE, M.Neon)
		b.ball(1.1, -1.8, 1.1, 0.4, lit, M.Neon)
		b.ball(1.25, -0.2, 1.15, 0.3, lit, M.Neon)
		mark(1.95)
	end
	function W.speed(b)
		flask(b, hex("2FA8FF"), hex("C6F2FF"), function(z)
			for i = 0, 1 do
				for _, s in { -1, 1 } do
					b.box(-0.35 + i * 0.75, -0.8 + s * 0.36, z, 0.38, 1.05, 0.3, WHITE, nil, 0, 0, s * 0.75)
				end
			end
		end)
	end
	local function clover(b, x, y, z, k, color)
		for i = 0, 3 do
			local a = PI / 4 + i * PI / 2
			b.disc(x + math.cos(a) * 0.62 * k, y + math.sin(a) * 0.62 * k, z, 1.15 * k, 0.4 * k, i % 2 == 0 and color or color:Lerp(BLACK, 0.1))
		end
		b.disc(x, y, z + 0.1, 0.45 * k, 0.45 * k, color:Lerp(WHITE, 0.5))
	end
	function W.luck(b)
		flask(b, hex("2FC95A"), hex("D2FFC8"), function(z)
			clover(b, 0, -0.8, z, 0.85, WHITE)
		end)
	end
	function W.might(b)
		flask(b, hex("FF3550"), hex("FFD0B0"), function(z)
			spike(b, CF(0, -0.5, z), 0.42, 1.15, 0.3, WHITE, M.SmoothPlastic)
			b.box(0, -0.95, z, 0.84, 0.95, 0.3, WHITE)
			b.box(0, -1.45, z, 1.5, 0.3, 0.36, LIT)
			b.box(0, -1.85, z, 0.34, 0.6, 0.3, WHITE)
		end)
	end
	function W.gold(b)
		flask(b, hex("FFA914"), hex("FFF2B0"), function(z)
			coin(b, 0, -0.8, z, 1.7)
		end)
	end
	-- открытый сундук, полный руды
	function W.crate(b)
		b.box(0, -1.25, 0, 4.6, 2.1, 2.4, hex("9A5B2E"), M.Wood)
		b.box(0, 1.25, -1.2, 4.6, 2.2, 0.5, hex("7E4722"), M.Wood, -0.25)
		for _, x in { -1.9, 1.9 } do
			b.box(x, -1.25, 0.05, 0.5, 2.2, 2.55, GOLD)
			b.box(x, 1.25, -1.15, 0.5, 2.3, 0.55, GOLD, nil, -0.25)
		end
		b.box(0, -0.35, 1.2, 4.8, 0.35, 0.3, GOLD)
		b.box(0, -0.75, 1.35, 0.95, 1.05, 0.3, LIT)
		b.box(0, -0.85, 1.55, 0.25, 0.45, 0.15, hex("3A2444"))
		for i, q in { { -1.2, 0.2, 1.3, "4BD1FF" }, { 0, 0.5, 1.5, "C77BFF" }, { 1.2, 0.2, 1.3, "FF4D7A" }, { 0.6, 0, 1, "5EF08A" }, { -0.6, 0, 1, "FFD34D" } } do
			b.box(q[1], q[2], 0.1 + (i % 2) * 0.4, q[3] * 0.75, q[3], q[3] * 0.75, hex(q[4]), nil, 0.5, i, PI / 4 + i * 0.2)
		end
	end
	-- след: три хвоста за светящейся каплей
	local function comet(b, a, c, lit)
		for i = 0, 6 do
			local k = i / 6
			for j = -1, 1 do
				b.ball(-2.3 + 3.3 * k, -2.1 + 3.1 * k + j * (0.35 + 0.55 * (1 - k)) + 0.5 * math.sin(k * 4 + j), -0.4 * math.abs(j), 0.35 + 1.1 * k * (j == 0 and 1 or 0.7), a:Lerp(c, k), M.Neon)
			end
		end
		b.ball(1.3, 1.25, 0.3, 2.3, c, M.Neon)
		b.ball(1.5, 1.45, 0.9, 1.4, lit, M.Neon)
	end
	function W.trail(b)
		comet(b, hex("0E5AC8"), hex("47C8FF"), hex("EFFFFF"))
	end
	function W.ember(b)
		comet(b, hex("B3121E"), hex("FF8A1E"), hex("FFF0B0"))
	end
	function W.void(b)
		comet(b, hex("2B0F6E"), hex("9A4DFF"), hex("F3D8FF"))
	end
	function W.hat(b)
		b.put("cyl", V3(0.5, 5, 3.4), CF(0, -1.2, 0) * ANG(0.2, 0, PI / 2), hex("2A2338"))
		b.put("cyl", V3(2, 3, 2.6), CF(0, 0, 0) * ANG(0.1, 0, PI / 2), hex("352C48"))
		for _, s in { -1, 1 } do
			b.box(s * 1.15, 0.1, 1.15, 2.6, 1.9, 0.35, hex("2A2338"), nil, 0, 0, s * -0.35)
			b.box(s * 1.2, 1, 1.3, 2.7, 0.3, 0.35, GOLD, nil, 0, 0, s * -0.35)
		end
		b.ball(0, 0.15, 1.45, 1.1, WHITE)
		b.box(0, -0.4, 1.5, 0.65, 0.5, 0.6, WHITE)
		for _, s in { -1, 1 } do
			b.ball(s * 0.24, 0.1, 1.95, 0.3, hex("201830"))
		end
		b.box(-1.9, 1.5, 0.6, 0.5, 2.4, 0.2, hex("FF4D5E"), nil, 0, 0, 0.5)
	end
	function W.pick(b)
		b.put("box", V3(0.6, 5.2, 0.6), CF(0, -0.3, 0) * ANG(0, 0, -0.7), hex("8A5230"), M.Wood)
		b.put("box", V3(0.75, 0.5, 0.75), CF(-1.35, -1.9, 0) * ANG(0, 0, -0.7), GOLD)
		for _, s in { -1, 1 } do
			local at = CF(1.3, 1.25, 0) * ANG(0, 0, -0.7)
			b.put("box", V3(1.8, 0.95, 0.9), at * CF(s * 0.75, 0.1, 0) * ANG(0, 0, s * -0.25), GOLD)
			spike(b, at * CF(s * 1.5, -0.1, 0) * ANG(0, 0, s * (-PI / 2 - 0.45)), 0.45, 1.5, 0.8, LIT, M.SmoothPlastic)
		end
	end
	function W.anvil(b)
		local a, c = hex("65748F"), hex("93A5C4")
		b.box(0, 0.4, 0, 3.6, 1.3, 1.6, a)
		b.box(0, 1, 0.02, 3.8, 0.3, 1.7, c)
		spike(b, CF(-1.7, 0.6, 0) * ANG(0, 0, PI / 2), 0.55, 1.3, 1.1, c, M.SmoothPlastic)
		b.box(0, -0.7, 0, 1.7, 1.2, 1.2, a:Lerp(BLACK, 0.2))
		b.box(0, -1.6, 0, 3.4, 0.8, 1.7, a)
		b.put("box", V3(0.45, 3, 0.45), CF(1.1, 2.1, 0.4) * ANG(0, 0, -0.9), hex("8A5230"), M.Wood)
		b.put("box", V3(1.9, 1.1, 1.1), CF(0, 2.05, 0.4) * ANG(0, 0, 0.67), hex("FF8A3D"))
		for i = 0, 3 do
			b.ball(-1.2 + i * 0.4, 1.4 + (i % 2) * 0.4, 1, 0.3, hex("FFE48A"), M.Neon)
		end
	end
	function W.compass(b)
		b.disc(0, 0, 0, 5.1, 0.8, GOLD)
		b.disc(0, 0, 0.1, 4.2, 0.85, hex("1D3A5C"))
		b.disc(0, 0, 0.12, 3.9, 0.85, hex("E9F6FF"))
		for _, s in { 1, -1 } do
			spike(b, CF(0, 0, 0.65) * ANG(0, 0, -0.6 + (s < 0 and PI or 0)), 0.5, 1.75, 0.25, s > 0 and hex("FF3B58") or hex("3E6FA8"), M.SmoothPlastic)
		end
		b.disc(0, 0, 0.8, 0.7, 0.3, GOLD)
		for i = 0, 3 do
			local a = i * PI / 2
			b.box(math.cos(a) * 1.65, math.sin(a) * 1.65, 0.58, 0.3, 0.3, 0.1, hex("1D3A5C"), nil, 0, 0, PI / 4)
		end
	end
	function W.ink(b)
		b.ball(0, -0.7, 0, 3.8, hex("8A4BE0"))
		spike(b, CF(0, 0.3, 0), 1.45, 2.3, 1.4, hex("8A4BE0"), M.SmoothPlastic)
		b.ball(-0.8, -0.2, 1.5, 0.8, hex("F0DBFF"), M.Neon)
		b.ball(2, 1.1, 0.3, 1, hex("2BE0FF"))
		b.ball(-2, 1.3, 0.2, 0.8, hex("FF6FC0"))
	end
	function W.gate(b)
		for _, s in { -1, 1 } do
			b.box(s * 1.85, -0.5, 0, 1, 4, 1.2, hex("5B5578"))
			b.box(s * 1.85, -2.2, 0.1, 1.3, 0.6, 1.4, hex("7D76A0"))
		end
		b.box(0, 1.8, 0, 5, 1, 1.4, hex("7D76A0"))
		b.box(0, -0.45, -0.2, 2.8, 3.7, 0.3, hex("7A35FF"), M.Neon)
		b.box(0, -0.6, -0.1, 1.7, 2.6, 0.3, hex("D9B8FF"), M.Neon)
		b.ball(0, 2, 0.65, 1.3, WHITE)
		b.box(0, 1.35, 0.8, 0.8, 0.5, 0.6, WHITE)
		for _, s in { -1, 1 } do
			b.ball(s * 0.28, 1.95, 1.2, 0.36, hex("FF2A48"))
			spike(b, CF(s * 1.3, 2.3, 0.2) * ANG(0, 0, s * -0.3), 0.3, 0.9, 0.5, hex("F4E8D8"), M.SmoothPlastic)
		end
	end
	function W.star(b)
		star(b, 0, -0.15, 0, 2.2, 0.9, hex("FFC93D"))
		star(b, 0, -0.15, 0.35, 1.35, 0.6, LIT)
	end
	function W.bolt(b)
		local c = hex("FFD21F")
		b.box(0.45, 1.25, 0, 1.45, 2.7, 0.9, c, nil, 0, 0, -0.42)
		b.box(0, 0.05, 0, 2.7, 0.8, 0.95, LIT, nil, 0, 0, 0.1)
		spike(b, CF(0.2, -0.1, 0) * ANG(0, 0, PI - 0.38), 0.75, 2.8, 0.9, c, M.SmoothPlastic)
	end
	function W.clover(b)
		b.put("box", V3(0.45, 2.4, 0.4), CF(0.7, -1.9, -0.2) * ANG(0, 0, 0.4), hex("1F8A3E"))
		clover(b, 0, 0.4, 0, 1.95, hex("3FD862"))
	end
	function W.up(b)
		local c = hex("5EE0FF")
		spike(b, CF(0, 0.1, 0), 2.1, 2.3, 0.9, c, M.SmoothPlastic)
		b.box(0, -1.1, 0, 1.7, 2.6, 0.9, c)
		b.box(0, -2.3, 0.05, 1.7, 0.45, 1, hex("E8FCFF"))
	end
	-- кулак, который бьёт сам
	function W.auto(b)
		local skin = hex("FFCB9C")
		b.box(0, -1.9, 0, 1.9, 1.3, 1.5, hex("3E9BFF"))
		b.box(0, -1.25, 0.05, 2.3, 0.4, 1.7, GOLD)
		b.box(0, 0.2, 0, 3.2, 2.5, 1.7, skin)
		for i = 0, 3 do
			b.box(-1.2 + i * 0.8, 0.85, 0.85, 0.72, 1.35, 0.9, i % 2 == 0 and skin or skin:Lerp(BLACK, 0.07))
		end
		b.box(0.3, -0.25, 1.1, 2.3, 0.75, 0.8, skin:Lerp(BLACK, 0.12), nil, 0, 0, 0.15)
		for _, s in { -1, 1 } do
			b.box(s * 2.3, 1.7, 0, 0.35, 1, 0.3, LIT, M.Neon, 0, 0, s * -0.7)
		end
		b.box(0, 2.3, 0, 0.35, 0.95, 0.3, LIT, M.Neon)
	end
	return W, Order
end
