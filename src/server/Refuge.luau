-- БЕЗОПАСНОЕ МЕСТО для Seer's Will: куда уйти рывком, чтобы не попасть под удары, которые сработают вот-вот.
-- zones: { { shapes = фигуры SkillShapes, at = когда сработают } }, время в тех же часах, что и now.
local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Balance)
local SkillShapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)

local Refuge = {}
-- в какие стороны пробуем: вправо и влево от взгляда, назад, вперёд, потом наискосок
local WAYS = { 90, -90, 180, 0, 135, -135, 45, -45 }

-- cf: где стоит и куда смотрит, clamp(p): ближайшая точка внутри арены, others: { [id] = { pos, scale } }, вплотную к ним не прыгаем
-- flip: true, если сначала пробовать влево. Вернёт точку на той же высоте или nil, если и так стоит хорошо некуда
function Refuge.find(zones, now, cf, clamp, others, flip)
	local soon = {}
	for _, z in zones do
		if z.at > now - 0.15 and z.at < now + Balance.Wills.seer.ahead then
			table.insert(soon, z.shapes)
		end
	end
	local from = cf.Position
	local look = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
	look = look.Magnitude > 0.1 and look.Unit or Vector3.new(0, 0, -1)
	local spare
	for _, far in Balance.Wills.seer.blink do
		for _, a in WAYS do
			local d = CFrame.Angles(0, math.rad(flip and -a or a), 0) * look
			local p = clamp(from + d * far)
			p = Vector3.new(p.X, from.Y, p.Z)
			-- у края арены точка могла вернуться почти на то же место
			if (p - from).Magnitude > 5 then
				local bad = false
				for _, shapes in soon do
					bad = bad or SkillShapes.hits(shapes, p, 1.5, true)
				end
				if not bad then
					local tight = false
					for _, m in others do
						local gap = Vector3.new(m.pos.X - p.X, 0, m.pos.Z - p.Z).Magnitude
						tight = tight or gap < 2 + 2.2 * (m.scale or 1)
					end
					if not tight then
						return p
					end
					spare = spare or p
				end
			end
		end
	end
	return spare
end

return Refuge
