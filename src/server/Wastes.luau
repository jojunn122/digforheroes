-- АРЕНА МИРОВОГО БОССА МИРА 2, PALE WASTES: круглая впадина белой пустыни под чёрным небом. Сервер ставит только опору: пол, гряду вокруг, невидимую ограду и портал домой.
-- Дюны, дворец, кости, маски и луну рисует клиент (client/Wasteland) поверх этой опоры. Папка Lite: простой вид, есть модели: клиент её убирает.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)
local Mine = require(script.Parent.Mine)
local Fortress = require(script.Parent.Fortress)

local Wastes = {}
local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local PI = math.pi
local R = Balance.WB.Plaza
local hex = Color3.fromHex
local SAND, PALE, DARK = hex("C9C6D6"), hex("DEDCE8"), hex("8B88A0")

function Wastes.build(c)
	local block, at = Mine.block, Fortress.at
	local f = Instance.new("Folder")
	f.Name = "Wastes"
	f:SetAttribute("At", c)
	local lite = Instance.new("Folder")
	lite.Name = "Lite"
	lite.Parent = f
	local function drum(parent, cf, r, h, color, mat)
		local p = block(parent, V(h, r * 2, r * 2), cf * CF(0, -h / 2, 0) * A(0, 0, PI / 2), color, mat)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	local function soft(p)
		p.CanCollide, p.CastShadow = false, false
		return p
	end
	soft(block(f, V(2040, 4, 2040), CF(c + V(0, -4.5, 0)), SAND, M.Sand)).Name = "Desert"
	drum(f, CF(c), R + 40, 8, PALE, M.Sand).Name = "Plaza"
	-- песок полосами: светлее к середине, след от ветра
	for i, q in { { R - 4, "D3D0DF" }, { R * 0.78, "DEDCE8" }, { R * 0.5, "E6E4EF" } } do
		soft(drum(lite, CF(c + V(0, 0.02 + i * 0.015, 0)), q[1], 0.2, hex(q[2]), M.Sand)).Name = "Band"
	end
	-- гряда вокруг: низкие плиты с наклоном, за ними ограда
	for i = 0, 35 do
		local w = (R + 9) * 2 * math.tan(PI / 36) + 3
		local h = 7 + 4 * math.sin(i * 1.7) + 3 * math.sin(i * 0.6)
		local p = block(lite, V(w, h, 16), at(c, i * 10, R + 11, h / 2 - 1.5) * A(-0.35, 0, 0), i % 3 == 0 and DARK or SAND, M.Sand)
		p.CastShadow = false
		p.Name = "Ridge"
	end
	for i = 1, 36 do
		local p = block(f, V((R + 4) * 2 * math.tan(PI / 36) + 1, 110, 2), at(c, i * 10, R + 4, 55), SAND)
		p.Name, p.Transparency, p.CastShadow = "Fence", 1, false
	end
	-- врата на юге: две колонны и перекладина, между ними портал домой
	for _, s in { -1, 1 } do
		block(f, V(8, 44, 8), at(c, 180, R + 3, 21) * CF(s * 17, 0, 0), PALE, M.Marble).Name = "Gate"
	end
	block(f, V(50, 7, 10), at(c, 180, R + 3, 46), PALE, M.Marble).Name = "Gate"
	Fortress.portal(f, at(c, 180, R - 1, 0), 1.9, { "C2142E", "FF8A92" })
	f.Parent = workspace
	return f
end

return Wastes
