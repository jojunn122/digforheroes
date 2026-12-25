-- ПРИЦЕЛ СКИЛЛОВ: удар идёт ровно в точку под курсором, в шахте и в данже. На телефоне и геймпаде курсор стоит в середине экрана.
-- Точка дальше, чем достаёт скилл: бьём в ту же сторону, но в землю на краю его дальности, а не в воздух.
-- В данже прицел чуть притягивается к мобу рядом с курсором.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config, Shapes = require(Shared.Config), require(Shared.SkillShapes)

local V, CF = Vector3.new, CFrame.new
local MAGNET = { mouse = 4, touch = 9 } -- на столько стадов от моба прицел ещё притягивается
local ARENA = 50 -- дальность прицела в данже, как на сервере

local Aim = {}

local function flat(v)
	return V(v.X, 0, v.Z)
end

-- o: root (где герой), from, dir (луч из камеры), hit (точка на блоке под лучом), mobs (мобы данжа, в шахте nil), touch,
-- reach (дальность скилла), down (функция: точка -> земля под ней), floor (высота пола арены)
function Aim.point(o)
	local root, from, dir = o.root, o.from, o.dir.Unit
	local far = flat(dir).Magnitude > 0.01 and flat(dir).Unit or V(0, 0, -1)
	local feet = o.floor or root.Y - 2.5
	-- луч никуда не попал: точка на высоте ступней, а если смотрим вверх, то просто вперёд
	local k = dir.Y < -0.01 and (feet - from.Y) / dir.Y or -1
	local p = o.hit or k > 0 and from + dir * k or V(root.X, feet, root.Z) + far * 200
	if o.mobs then
		local best, near
		for _, m in o.mobs do
			-- навёл на землю рядом с мобом или прямо на его тело
			local body = m.pos + V(0, 2 * (m.scale or 1), 0) - from
			local d = math.min(flat(m.pos - p).Magnitude, (body - dir * math.max(0, body:Dot(dir))).Magnitude) - 1.6 * (m.scale or 1)
			if d < (o.touch and MAGNET.touch or MAGNET.mouse) and (not near or d < near) then
				best, near = m, d
			end
		end
		p = best and best.pos or p
	end
	local reach = math.min(o.reach or 1e3, o.mobs and ARENA or Config.Reach)
	local d = p - root
	if d.Magnitude > reach then
		p = root + d.Unit * reach
		-- край дальности висит в воздухе: бьём в землю под ним
		p = o.mobs and V(p.X, feet, p.Z) or o.down and o.down(p) or p
	end
	return p
end

-- ОТМЕТКА под курсором: видно, куда ударит скилл. Круглая и тонкая, не светит
local disc, dot
function Aim.show(at, color, folder)
	if not at then
		if disc and disc.Parent then
			disc.Parent, dot.Parent = nil, nil
		end
		return
	end
	if not disc then
		for i = 1, 2 do
			local q = Instance.new("Part")
			q.Name = "Aim"
			q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
			q.Material, q.Shape = Enum.Material.SmoothPlastic, Enum.PartType.Cylinder
			q.Size, q.Transparency = i == 1 and V(0.06, 2.6, 2.6) or V(0.1, 0.55, 0.55), i == 1 and 0.72 or 0.15
			if i == 1 then
				disc = q
			else
				dot = q
			end
		end
	end
	disc.Color, dot.Color = color, Color3.new(1, 1, 1)
	if not disc.Parent then
		disc.Parent, dot.Parent = folder, folder
	end
	local cf = CF(at + V(0, 0.12, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	disc.CFrame, dot.CFrame = cf, cf
end

-- на сколько стадов достаёт скилл от героя
Aim.reach = Shapes.reach

return Aim
