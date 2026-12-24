-- ПРИЦЕЛ СКИЛЛОВ: удар идёт в точку под курсором, в шахте и в данже. Курсор дальше, чем достаёт герой: бьём в его сторону.
-- В данже прицел чуть притягивается к мобу рядом с курсором. На телефоне первое нажатие выбирает скилл,
-- второе бьёт: тап по месту бьёт туда, повторный тап по кнопке бьёт в середину экрана.
local UserInputService = game:GetService("UserInputService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config, Shapes = require(Shared.Config), require(Shared.SkillShapes)

local V, CF = Vector3.new, CFrame.new
local MAGNET = { mouse = 5, touch = 8 } -- на столько стадов от моба прицел ещё притягивается
local WAIT = 8 -- выбранный на телефоне скилл ждёт второго нажатия столько секунд

local Aim = {}

local function flat(v)
	return V(v.X, 0, v.Z)
end

-- o: root, ray (начало, направление), hit (точка на блоке под лучом или nil), mobs (в данже список мобов, в шахте nil), touch
function Aim.point(o)
	local root, from, dir = o.root, o.from, o.dir.Unit
	-- луч никуда не попал: точка на высоте ступней, а если смотрим вверх, то просто вперёд
	local feet = root - V(0, 2.5, 0)
	local k = dir.Y < -0.01 and (feet.Y - from.Y) / dir.Y or -1
	local far = flat(dir).Magnitude > 0.01 and flat(dir).Unit or V(0, 0, -1)
	local ground = k > 0 and from + dir * k or feet + far * Config.Reach
	if not o.mobs then
		return o.hit or ground
	end
	local best, near
	for _, m in o.mobs do
		-- навёл на землю рядом с мобом или прямо на его тело
		local body = m.pos + V(0, 2, 0) - from
		local d = math.min(flat(m.pos - ground).Magnitude, (body - dir * math.max(0, body:Dot(dir))).Magnitude) - 1.5 * (m.scale or 1)
		if d < (o.touch and MAGNET.touch or MAGNET.mouse) and (not near or d < near) then
			best, near = m, d
		end
	end
	return best and best.pos or ground
end

-- ближайший к точке моб: очередь на телефоне ведёт его дальше сама
function Aim.near(mobs, at, max)
	local best, dist
	for _, m in mobs do
		local d = flat(m.pos - at).Magnitude
		if d < (max or math.huge) and (not dist or d < dist) then
			best, dist = m, d
		end
	end
	return best
end

-------------------------------------------------------------------------------
-- Телефон: выбранный скилл и отметка на земле, куда он ударит
local armed
local LINE = { cannon = true, crescent = true, lunge = true, harbor = true, airbreak = true, bubbles = true }

function Aim.armed()
	if armed and os.clock() > armed.till then
		Aim.drop()
	end
	return armed and armed.i, armed and armed.hero
end

function Aim.arm(i, hero, sk, color, folder)
	Aim.drop()
	armed = { i = i, hero = hero, sk = sk, till = os.clock() + WAIT, parts = {}, t = 0 }
	local function p(shape, tr)
		local q = Instance.new("Part")
		q.Anchored, q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = true, false, false, false, false
		q.Material, q.Color, q.Transparency, q.Shape, q.Parent = Enum.Material.Neon, color, tr, shape, folder
		table.insert(armed.parts, q)
		return q
	end
	armed.disc = p(Enum.PartType.Cylinder, 0.65)
	armed.core = p(Enum.PartType.Ball, 0.1)
	armed.line = LINE[sk.kind] and p(Enum.PartType.Block, 0.6) or nil
end

function Aim.drop()
	if armed then
		for _, q in armed.parts do
			q:Destroy()
		end
		armed = nil
	end
end

-- at: куда сейчас ударит, root: где герой, org: середина своей делянки (в данже nil)
function Aim.step(dt, root, at, org)
	if not armed or not root or not at then
		return
	end
	armed.t += dt
	local sk = armed.sk
	local d = at - root
	local reach = LINE[sk.kind] and (sk.len or Config.Reach) or math.min(sk.len or Config.Reach, Config.Reach)
	if d.Magnitude > reach then
		at = root + d.Unit * reach
	end
	local r = (LINE[sk.kind] and sk.radius * 0.8 or sk.spread or sk.radius) * (1 + 0.05 * math.sin(armed.t * 7))
	if sk.cubes and (org or sk.square) then
		-- зона в кубиках: квадрат лежит ровно по блокам, которые сломает
		local f = flat(d)
		at = org and Shapes.middle(org, at + (f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)) * 0.4, sk.cubes // 2) or at
		local wide = sk.cubes * Config.Cell - 0.6 + 0.4 * math.sin(armed.t * 7)
		armed.disc.Shape, armed.disc.Size, armed.disc.CFrame = Enum.PartType.Block, V(wide, 0.2, wide), CF(at + V(0, 0.15, 0))
	else
		armed.disc.Shape, armed.disc.Size, armed.disc.CFrame = Enum.PartType.Cylinder, V(0.2, r * 2, r * 2), CF(at + V(0, 0.15, 0)) * CFrame.Angles(0, 0, math.pi / 2)
	end
	armed.core.Size, armed.core.CFrame = Vector3.one * 0.9, CF(at)
	if armed.line then
		local a = root - V(0, 1.5, 0)
		local len = math.max(0.1, (at - a).Magnitude)
		armed.line.Size = V(0.5, 0.15, len)
		armed.line.CFrame = CFrame.lookAt(a, at + V(0.001, 0, 0.001)) * CF(0, 0, -len / 2)
	end
end

-- скиллу нужен прицел: остальные бьют вокруг героя и срабатывают сразу
function Aim.needs(kind)
	return not Shapes.Around[kind]
end

function Aim.gamepad()
	local t = UserInputService:GetLastInputType()
	return t == Enum.UserInputType.Gamepad1
end

return Aim
