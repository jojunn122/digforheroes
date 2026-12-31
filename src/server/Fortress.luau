-- АРЕНА МИРОВОГО БОССА, IRONCLAD FORTRESS: круглая площадь старой морской крепости. Стены с запада, востока и юга, на севере балюстрада и открытое море:
-- оттуда приходит корабль Morrow. Сервер ставит только опору: пол, ядро стен и башен, перила, невидимую ограду и портал домой.
-- Всё красивое (мозаика, кладка, знамёна, огни, скалы, кости левиафана, море) рисует клиент (client/Fort) поверх этой опоры.
-- Папка Lite: простой вид для игры без Mesh API. Есть модели: клиент её убирает.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Mine = require(script.Parent.Mine)

local Fortress = {}
local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local R = Balance.WB.Plaza
local K = R / 64 -- вся крепость нарисована под площадь радиусом 64 и растёт вместе с ней
local block = Mine.block
local hex = Color3.fromHex
local STONE, DARK, PALE = hex("8D8A9C"), hex("565469"), hex("A8A5B4")

-- место на круге: deg от севера по часовой, r от середины, перёд смотрит в середину
function Fortress.at(c, deg, r, y)
	local a = math.rad(deg)
	local p = c + V(math.sin(a) * r, y or 0, -math.cos(a) * r)
	return CFrame.lookAt(p, V(c.X, p.Y, c.Z))
end

function Fortress.build(c)
	local f = Instance.new("Folder")
	f.Name = "Fortress"
	f:SetAttribute("At", c)
	local lite = Instance.new("Folder")
	lite.Name = "Lite"
	lite.Parent = f
	local at = Fortress.at
	local function drum(parent, cf, r, h, color, mat) -- круглая плита: верх на cf
		local p = block(parent, V(h, r * 2, r * 2), cf * CF(0, -h / 2, 0) * A(0, 0, PI / 2), color, mat)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function soft(p)
		p.CanCollide, p.CastShadow = false, false
		return p
	end
	-- море и дно
	local sea = soft(block(f, V(2040, 1, 2040), CF(c + V(0, Balance.WB.Water - 0.5, 0)), hex("1E7FB8"), M.Glass))
	sea.Name, sea.Transparency = "Sea", 0.15
	soft(block(f, V(2040, 2, 2040), CF(c + V(0, -30, 0)), hex("0E3550"), M.Sand)).Name = "Bed"
	-- остров и площадь
	drum(f, CF(c + V(0, -1, 0)), 90 * K, 30, DARK, M.Rock).Name = "Base"
	drum(f, CF(c), R + 15 * K, 6, STONE, M.Slate).Name = "Plaza"
	-- простой пол: кольца и роза ветров
	for i, q in { { R, "9A98AA" }, { R - 2, "8D8A9C" }, { R * 0.72, "4D5E8A" }, { R * 0.65, "9A98AA" }, { R * 0.18, "3D4C74" } } do
		soft(drum(lite, CF(c + V(0, 0.03 + i * 0.015, 0)), q[1], 0.2, hex(q[2]), M.Slate))
	end
	for i = 0, 7 do
		local long = R * (i % 2 == 0 and 0.42 or 0.28)
		soft(block(lite, V(2.4 * K, 0.2, long), CF(c + V(0, 0.05, 0)) * A(0, i / 8 * PI * 2, 0) * CF(0, 0, -R * 0.19 - long / 2), i % 2 == 0 and hex("F2C257") or hex("35DCC8"), M.Slate))
	end
	-- швы плит: круги и лучи вразбежку, медные гвозди на синем кольце, череп в середине
	for i, r in { 0.3, 0.42, 0.54, 0.8, 0.9 } do
		for j = 0, 35 do
			local p = soft(block(lite, V(R * r * 2 * math.tan(PI / 36) + 0.1, 0.1, 0.34), CF(c + V(0, 0.09, 0)) * A(0, (j + i % 2 / 2) / 36 * PI * 2, 0) * CF(0, 0, -R * r), DARK, M.Slate))
			p.Name = "Seam"
		end
		for j = 0, 11 + i * 2 do
			local long = R * ({ 0.12, 0.12, 0.11, 0.1, 0.1 })[i]
			soft(block(lite, V(0.34, 0.1, long), CF(c + V(0, 0.09, 0)) * A(0, (j + i * 0.37) / (12 + i * 2) * PI * 2, 0) * CF(0, 0, -R * r - long / 2), DARK, M.Slate))
		end
	end
	for j = 0, 23 do
		soft(block(lite, V(1.7 * K, 0.1, 1.7 * K), CF(c + V(0, 0.14, 0)) * A(0, j / 24 * PI * 2, 0) * CF(0, 0, -R * 0.685) * A(0, PI / 4, 0), j % 2 == 0 and hex("F2C257") or hex("35DCC8"), M.Slate))
	end
	soft(drum(lite, CF(c + V(0, 0.16, 0)), R * 0.185, 0.2, hex("F2C257"), M.Slate))
	soft(drum(lite, CF(c + V(0, 0.2, 0)), R * 0.17, 0.2, hex("3D4C74"), M.Slate))
	soft(drum(lite, CF(c + V(0, 0.24, -1.2 * K)), 5.2 * K, 0.2, hex("F4EEDC"), M.Slate))
	soft(block(lite, V(6 * K, 0.2, 5 * K), CF(c + V(0, 0.15, 3.6 * K)), hex("F4EEDC"), M.Slate))
	for _, s in { -1, 1 } do
		soft(drum(lite, CF(c + V(s * 2.2 * K, 0.28, -0.6 * K)), 1.4 * K, 0.2, hex("2A3350"), M.Slate))
		soft(block(lite, V(0.5 * K, 0.2, 2.6 * K), CF(c + V(s * 1.1 * K, 0.19, 4.8 * K)), hex("2A3350"), M.Slate))
	end
	-- стены: 60..150 градусов с обеих сторон, на 100 бастион
	local RI = 71 * K
	local len = RI * 2 * math.tan(PI / 36) + 1
	for _, s in { -1, 1 } do
		for deg = 60, 150, 10 do
			if deg ~= 100 then
				block(f, V(len, 13.3 * K, 4 * K), at(c, s * deg, RI + 4 * K, 6.65 * K), STONE, M.Slate).Name = "Wall"
				for i = -1, 1, 2 do
					block(lite, V(3.6 * K, 3 * K, 1.7 * K), at(c, s * deg, RI + 2.9 * K, 14.8 * K) * CF(i * len / 4, 0, 0), i > 0 and PALE or STONE, M.Slate)
				end
				block(lite, V(2.6 * K, 11.6 * K, 1.6 * K), at(c, s * (deg + 5), RI + 1.4 * K, 5.8 * K), DARK, M.Slate)
			end
		end
		-- башни: большие у моря и у ворот, бастион посередине. Модель чуть толще ядра и закрывает его
		for _, q in { { 50, 7.6, 26.5 }, { 100, 7.2, 17 }, { 161, 7.2, 24 } } do
			local w, h = q[2] * K, q[3] * K
			local top = at(c, s * q[1], RI + 9 * K, h)
			drum(f, top, w, h + 6, STONE, M.Slate).Name = "Tower"
			drum(lite, top * CF(0, 1.4 * K, 0), w + 1.6 * K, 1.4 * K, PALE, M.Slate)
			for i = 0, 7 do
				block(lite, V(2.6, 2.4, 1.2) * K, top * A(0, i / 8 * PI * 2, 0) * CF(0, 2.6 * K, -w - 0.9 * K), STONE, M.Slate)
			end
			if q[1] ~= 100 then
				drum(lite, top * CF(0, 12 * K, 0), w * 0.62, 12 * K, STONE, M.Slate)
				for i = 0, 4 do -- крыша ступенями
					drum(lite, top * CF(0, (14 + i * 2) * K, 0), w * (0.8 - 0.17 * i), 2 * K, i % 2 == 0 and hex("4F72A8") or hex("42629A"), M.Slate)
				end
			end
		end
	end
	-- перила у моря
	for deg = -40, 40, 10 do
		local p = block(f, V(len, 5, 2), at(c, deg, RI + 0.5 * K, 2.5), PALE, M.Slate)
		p.Name = "Rail"
		block(lite, V(3, 6.4, 3), at(c, deg + 5, RI + 0.4 * K, 3.2), DARK, M.Slate)
	end
	-- ворота на юге: две опоры и перемычка. В арке портал домой
	for _, s in { -1, 1 } do
		block(f, V(6.4, 23.5, 7) * K, at(c, 180, RI + 5.4 * K, 11.75 * K) * CF(s * 11.4 * K, 0, 0), STONE, M.Slate).Name = "Gate"
	end
	block(f, V(16.4, 6, 7) * K, at(c, 180, RI + 5.4 * K, 20.6 * K), STONE, M.Slate).Name = "Gate"
	-- невидимая ограда повыше: с площади в море не выпрыгнуть и бой в стороне не переждать
	for i = 1, 36 do
		local p = block(f, V(len, 110, 2), at(c, i * 10, RI + 3, 55), STONE)
		p.Name, p.Transparency, p.CastShadow = "Fence", 1, false
	end
	Fortress.portal(f, at(c, 180, RI + 1.4, 0), K * 0.8)
	f.Parent = workspace
	return f
end

-- портал в арке ворот ведёт домой. ink: цвета кольца и середины
function Fortress.portal(f, cf, k, ink)
	ink = ink or { "1FC7B6", "8FF7EE" }
	for i = 0, 17 do
		local a = i / 18 * PI * 2
		local p = block(f, V(1, 2.5, 0.8) * k, cf * CF(math.cos(a) * 6.4 * k, (7.4 + math.sin(a) * 6.4) * k, 0) * A(0, 0, a), hex(ink[1]), M.Neon)
		p.CanCollide, p.CastShadow = false, false
	end
	local core = block(f, V(0.3, 12 * k, 12 * k), cf * CF(0, 7.4 * k, 0) * A(0, PI / 2, 0), hex(ink[2]), M.Neon)
	core.Shape = Enum.PartType.Cylinder
	core.Transparency, core.CanCollide, core.CastShadow = 0.5, false, false
	core.Name = "ReturnPortal"
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Go home"
	prompt.ObjectText = "Portal"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 24
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Send", "leave")
	prompt.Parent = core
end

return Fortress
