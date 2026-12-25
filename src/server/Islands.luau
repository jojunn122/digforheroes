-- ОСТРОВ ИГРОКА: земля с неровным берегом (build), бортик шахты и украшения мира (deco). Сами блоки и стены шахты строит Mine.
-- Пока остров свободен, вместо шахты лежит песок с крестом из досок.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Layout = require(Shared.Layout)
local Props = require(Shared.Props)
local Worlds = require(Shared.Worlds)

local Islands = {}
local M = Enum.Material
local V, CF, A = Vector3.new, CFrame.new, CFrame.Angles
local add, disc, shade = Props.add, Props.disc, Props.shade
local HALF, HOLE = Layout.HALF, Layout.HOLE
local GROUND = { solid = true, name = "Ground" }

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Islands.build(parent, slot, world)
	local w = Worlds.List[world]
	local o, d = Layout.origin(slot)
	local base = CF(o)
	local coast = Layout.coast(slot)

	-- земля: полосы вокруг шахты и круги по берегу. Высота у соседних чуть разная, чтобы не мерцали
	local S = 34
	for _, s in { -1, 1 } do
		add(parent, V(S * 2, 6, S - HALF), base * CF(0, -3, s * (S + HALF) / 2), w.ground, w.groundMat, GROUND)
		add(parent, V(S - HALF, 6, HALF * 2), base * CF(s * (S + HALF) / 2, -3, 0), w.ground, w.groundMat, GROUND)
	end
	for i, c in coast do
		disc(parent, base * CF(c.x, -0.05 - i % 3 * 0.05, c.z), c.r, 6, w.ground, w.groundMat, GROUND)
	end
	-- бортик из досок со столбиками по углам
	local wood = shade(w.ground, 0.5)
	for _, s in { -1, 1 } do
		add(parent, V(HALF * 2 + 4, 0.8, 2), base * CF(0, 0.2, s * (HALF + 1)), wood, M.WoodPlanks, Props.SOLID)
		add(parent, V(2, 0.8, HALF * 2), base * CF(s * (HALF + 1), 0.2, 0), wood, M.WoodPlanks, Props.SOLID)
		for _, q in { -1, 1 } do
			add(parent, V(1.6, 3.4, 1.6), base * CF(s * (HALF + 1.3), 1.2, q * (HALF + 1.3)), shade(w.ground, 0.38), M.Wood, Props.SOLID)
			add(parent, V(2, 0.5, 2), base * CF(s * (HALF + 1.3), 3.1, q * (HALF + 1.3)), w.core, M.Neon)
		end
	end
	-- дорожка от мостика к шахте
	local way = CFrame.lookAt(o, o - d)
	for i = 0, 2 do
		add(parent, V(7 - i % 2 * 0.7, 0.3, 2.5), way * CF(0, 0.02, -45 + i * 3) * A(0, (i - 1) * 0.05, 0), wood, M.WoodPlanks)
	end
end

function Islands.deco(parent, slot, world)
	Props.scatter(parent, folder("Detail", parent), Worlds.List[world].props, Layout.spots(slot), slot)
end

-- свободный остров. Украшения на нём ставит клиент: каждому под его мир
function Islands.vacant(parent, slot)
	local f = folder("Vacant" .. slot, parent)
	Islands.build(f, slot, 1)
	local w = Worlds.List[1]
	local base = CF((Layout.origin(slot)))
	add(f, V(HALF * 2, 6, HALF * 2), base * CF(0, -3.05, 0), shade(w.ground, 0.94), w.groundMat, GROUND)
	for _, s in { -1, 1 } do
		add(f, V(5, 0.5, 34), base * CF(0, 0.12 + s * 0.04, 0) * A(0, s * math.pi / 4, 0), "C8323A", M.WoodPlanks)
	end
	return f
end

-- невидимое дно у берега: по нему ходят по колено в воде
function Islands.floor(parent, slot)
	local base = CF((Layout.origin(slot)))
	local B, y = Layout.BOX + 1.5, Layout.WADE
	for _, s in { -1, 1 } do
		for _, p in {
			add(parent, V(B * 2, 2, B - HOLE), base * CF(0, y - 1, s * (B + HOLE) / 2), "FFFFFF", nil, Props.SOLID),
			add(parent, V(B - HOLE, 2, HOLE * 2), base * CF(s * (B + HOLE) / 2, y - 1, 0), "FFFFFF", nil, Props.SOLID),
		} do
			p.Transparency, p.CastShadow, p.Name = 1, false, "Shallow"
		end
	end
end

return Islands
