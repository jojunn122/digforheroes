-- Модельки героев, боссов и мобов. Собираются из деталей и анимируются кодом, поэтому чужие ассеты не нужны.
local Rig = {}
Rig.__index = Rig

local function hex(h)
	return typeof(h) == "Color3" and h or Color3.fromHex(h)
end

local rad = math.rad
local CF, V = CFrame.new, Vector3.new

local function add(self, joint, size, offset, color, opts)
	opts = opts or {}
	local s = self.scale
	local p = Instance.new(opts.class or "Part")
	p.Size = size * s
	p.Color = hex(color)
	p.Material = opts.mat or Enum.Material.SmoothPlastic
	p.Transparency = opts.tr or 0
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = opts.shadow or false
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	if opts.shape then
		p.Shape = opts.shape
	end
	p.Parent = self.model
	table.insert(self.parts, p)
	table.insert(self.joints, joint)
	table.insert(self.offsets, CF(offset.Position * s) * offset.Rotation)
	return p
end

local function spike(self, x, y, z, rx, ry, rz, w, h, color)
	-- клин, острый конец смотрит вверх
	add(self, "head", V(w, h, w), CF(x, y, z) * CFrame.Angles(rad(rx), rad(ry), rad(rz)) * CF(0, h / 2, 0), color, { class = "WedgePart" })
end

local hairs = {}

local function cap(self, c)
	add(self, "head", V(1.66, 0.5, 1.66), CF(0, 0.62, 0.04), c, { shadow = true })
	add(self, "head", V(1.66, 1.1, 0.4), CF(0, 0.2, 0.67), c)
	add(self, "head", V(0.3, 0.75, 1.0), CF(-0.72, 0.28, 0.25), c)
	add(self, "head", V(0.3, 0.75, 1.0), CF(0.72, 0.28, 0.25), c)
end

local function bangs(self, c)
	for i = -2, 2 do
		add(self, "head", V(0.36, 0.42 + (i % 2) * 0.16, 0.2), CF(i * 0.32, 0.42 - (i % 2) * 0.08, -0.76) * CFrame.Angles(0, 0, rad(i * 5)), c)
	end
end

function hairs.short(self, c)
	cap(self, c)
	bangs(self, c)
	spike(self, 0.1, 0.8, 0.1, 10, 0, 15, 0.6, 0.5, c)
end

function hairs.spiky(self, c)
	cap(self, c)
	bangs(self, c)
	for i = -2, 2 do
		spike(self, i * 0.34, 0.7, -0.15, -12, 0, -i * 20, 0.55, 1.15 - math.abs(i) * 0.12, c)
		spike(self, i * 0.36, 0.55, 0.5, 45, 0, -i * 22, 0.6, 1.15, c)
	end
end

function hairs.flame(self, c)
	cap(self, c)
	bangs(self, c)
	for i = -1, 1 do
		spike(self, i * 0.42, 0.7, -0.1, 8, 0, -i * 10, 0.75, 1.9 - math.abs(i) * 0.5, c)
		spike(self, i * 0.5, 0.6, 0.5, 35, 0, -i * 16, 0.75, 1.6, c)
	end
	spike(self, -0.75, 0.3, 0.3, 30, 0, 50, 0.5, 1, c)
	spike(self, 0.75, 0.3, 0.3, 30, 0, -50, 0.5, 1, c)
end

function hairs.long(self, c)
	cap(self, c)
	bangs(self, c)
	add(self, "head", V(1.6, 2.4, 0.35), CF(0, -0.95, 0.78) * CFrame.Angles(rad(6), 0, 0), c, { shadow = true })
	add(self, "head", V(0.26, 1.5, 0.35), CF(-0.8, -0.35, -0.4), c)
	add(self, "head", V(0.26, 1.5, 0.35), CF(0.8, -0.35, -0.4), c)
end

function hairs.bob(self, c)
	cap(self, c)
	bangs(self, c)
	add(self, "head", V(0.32, 1.25, 1.35), CF(-0.8, -0.05, 0.1), c)
	add(self, "head", V(0.32, 1.25, 1.35), CF(0.8, -0.05, 0.1), c)
end

function hairs.twin(self, c)
	cap(self, c)
	bangs(self, c)
	for _, x in { -1, 1 } do
		add(self, "head", V(0.5, 0.5, 0.5), CF(x * 0.95, 0.55, 0.25), c)
		add(self, "head", V(0.5, 1.9, 0.5), CF(x * 1.2, -0.45, 0.35) * CFrame.Angles(rad(8), 0, rad(x * 14)), c)
	end
end

function hairs.horns(self, c, look)
	cap(self, c)
	bangs(self, c)
	for _, x in { -1, 1 } do
		add(self, "head", V(0.36, 0.7, 0.36), CF(x * 0.78, 0.85, -0.1) * CFrame.Angles(0, 0, rad(-x * 40)), look.acc)
		spike(self, x * 1.0, 1.05, -0.1, 0, x * 90, 0, 0.32, 0.8, look.acc)
	end
end

function hairs.none() end

local outfits = {}

function outfits.salvager(self, glow)
	local copper, iron, canvas = "A86437", "2B3739", "E7CE9C"
	local brim = CF(0, 0.88, -0.08) * CFrame.Angles(0, 0, math.pi / 2)
	add(self, "head", V(0.34, 1.83, 1.75), brim, iron, { shape = Enum.PartType.Cylinder })
	add(self, "head", V(1.04, 0.11, 0.57), CF(0, 0.76, -0.91), copper)
	add(self, "torso", V(0.23, 1.95, 0.12), CF(0, 0, -0.57) * CFrame.Angles(0, 0, rad(-26)), canvas)
	add(self, "torso", V(0.64, 0.74, 0.6), CF(-0.84, -0.55, 0.54), iron)
	add(self, "torso", V(0.62, 0.12, 0.18), CF(-0.52, 0.3, -0.59), copper)
	for _, joint in { "armL", "armR" } do
		add(self, joint, V(1.12, 1.12, 1.14), CF(0, -1.12, -0.03), iron, { shadow = true })
		add(self, joint, V(1.19, 0.25, 1.2), CF(0, -0.66, -0.03), copper)
		add(self, joint, V(1.19, 0.33, 1.2), CF(0, -1.55, -0.03), copper)
		for x = -1, 1 do
			add(self, joint, V(0.13, 0.44, 0.08), CF(x * 0.29, -1.1, -0.63), glow, { mat = Enum.Material.Neon })
		end
	end
end

function outfits.sailcutter(self, glow)
	local teal, linen, violet = "226F62", "E5EEE7", "563349"
	add(self, "head", V(1.76, 0.19, 1.63), CF(0, 0.53, -0.02) * CFrame.Angles(0, 0, rad(-8)), teal)
	add(self, "head", V(0.34, 1.0, 0.15), CF(0.73, 0.12, 0.75) * CFrame.Angles(rad(30), 0, rad(24)), teal)
	add(self, "torso", V(1.0, 0.22, 1.22), CF(0, 0.82, 0.02), violet)
	add(self, "torso", V(1.85, 0.26, 1.13), CF(0, -0.69, -0.03) * CFrame.Angles(0, 0, rad(-8)), teal)
	add(self, "armL", V(1.12, 0.3, 1.02), CF(-0.03, 0.25, 0), linen, { shadow = true })
	add(self, "armL", V(0.45, 1.45, 0.15), CF(-0.46, -0.72, 0.24) * CFrame.Angles(0, 0, rad(-18)), teal, { class = "WedgePart" })
	add(self, "armR", V(0.83, 0.22, 0.43), CF(0.05, -1.42, -0.17), violet)
	local blade = CF(0.26, -1.85, -0.18) * CFrame.Angles(0, 0, rad(24))
	add(self, "armR", V(0.45, 1.45, 0.16), blade, linen, { class = "WedgePart", shadow = true })
	add(self, "armR", V(0.1, 0.8, 0.19), blade * CF(0.12, 0.02, 0), glow, { mat = Enum.Material.Neon })
end

function outfits.diver(self, glow)
	local brass, deep, cloth = "B9854B", "16364A", "90BDBA"
	local upright = CFrame.Angles(0, 0, math.pi / 2)
	add(self, "head", V(1.8, 0.6, 1.62), CF(0, 0.63, 0.11), deep, { shadow = true })
	add(self, "head", V(1.78, 0.18, 1.65), CF(0, 0.39, 0.1), brass)
	add(self, "head", V(0.46, 0.54, 0.46), CF(0.88, 0.04, 0.26), brass, { shape = Enum.PartType.Ball })
	add(self, "torso", V(0.24, 1.38, 1.27), CF(0, 0.9, 0) * upright, brass, { shape = Enum.PartType.Cylinder })
	for _, x in { -0.52, 0.52 } do
		add(self, "torso", V(1.65, 0.63, 0.63), CF(x, -0.02, 0.77) * upright, deep, { shape = Enum.PartType.Cylinder })
		add(self, "torso", V(0.22, 0.7, 0.7), CF(x, 0.6, 0.77) * upright, brass, { shape = Enum.PartType.Cylinder })
		add(self, "torso", V(0.21, 1.55, 0.12), CF(x, 0.02, -0.55), cloth)
	end
	add(self, "torso", V(0.55, 0.47, 0.2), CF(0, 0.18, -0.63), deep)
	add(self, "torso", V(0.35, 0.1, 0.06), CF(0, 0.18, -0.75), glow, { mat = Enum.Material.Neon })
	add(self, "armR", V(1.06, 0.8, 1.22), CF(0, -1.11, -0.08), deep)
	add(self, "armR", V(0.18, 0.62, 0.62), CF(0, -1.11, -0.74) * CFrame.Angles(0, math.pi / 2, 0), brass, { shape = Enum.PartType.Cylinder })
	add(self, "armR", V(0.28, 0.28, 0.09), CF(0, -1.11, -0.86), glow, { mat = Enum.Material.Neon })
end

-- look: см. Heroes.List; colors: { c1, c2 } стихии; scale: размер
function Rig.new(look, colors, scale)
	local self = setmetatable({}, Rig)
	self.scale = scale or 1
	self.parts, self.joints, self.offsets = {}, {}, {}
	self.model = Instance.new("Model")
	self.phase, self.attack, self.cast, self.side = 0, 1, 1, 1
	self.frames = {}
	self.slime = look.slime
	local neon = Enum.Material.Neon
	local c1, c2 = colors[1], colors[2]

	if look.slime then
		add(self, "root", V(3, 2.4, 3), CF(0, 1.2, 0), c1, { shadow = true, tr = 0.15, mat = Enum.Material.Glass })
		add(self, "root", V(1.7, 1.3, 1.7), CF(0, 1.1, 0), c2, { mat = neon })
		for _, x in { -0.6, 0.6 } do
			add(self, "root", V(0.5, 0.75, 0.2), CF(x, 1.5, -1.5), "101018")
			add(self, "root", V(0.2, 0.25, 0.1), CF(x - 0.1, 1.68, -1.6), "FFFFFF", { mat = neon })
		end
		add(self, "root", V(0.9, 0.2, 0.2), CF(0, 0.85, -1.5), "101018")
		return self
	end

	local skin, top, bot, acc = look.skin, look.top, look.bot, look.acc
	-- ноги
	for _, side in { { "legL", -1 }, { "legR", 1 } } do
		add(self, side[1], V(0.92, 1.5, 0.95), CF(0, -0.75, 0), bot, { shadow = true })
		add(self, side[1], V(1, 0.5, 1.2), CF(0, -1.75, -0.1), acc)
	end
	-- тело
	add(self, "torso", V(1.95, 1.9, 1), CF(0, 0, 0), top, { shadow = true })
	add(self, "torso", V(2.02, 0.3, 1.07), CF(0, -0.78, 0), acc)
	add(self, "torso", V(0.32, 1.15, 0.1), CF(-0.28, 0.4, -0.5) * CFrame.Angles(0, 0, rad(24)), acc)
	add(self, "torso", V(0.32, 1.15, 0.1), CF(0.28, 0.4, -0.5) * CFrame.Angles(0, 0, rad(-24)), acc)
	-- руки
	for _, side in { { "armL", -1 }, { "armR", 1 } } do
		add(self, side[1], V(0.8, 0.95, 0.85), CF(0, -0.2, 0), top, { shadow = true })
		add(self, side[1], V(0.72, 0.7, 0.75), CF(0, -0.95, 0), skin)
		add(self, side[1], V(0.9, 0.5, 0.92), CF(0, -1.42, 0), look.glow and c2 or acc, { mat = look.glow and neon or nil })
	end
	-- голова
	add(self, "head", V(1.5, 1.4, 1.4), CF(0, 0, 0), skin, { shadow = true })
	for _, x in { -0.34, 0.34 } do
		add(self, "head", V(0.34, 0.5, 0.06), CF(x, -0.08, -0.71), "FFFFFF")
		add(self, "head", V(0.26, 0.42, 0.06), CF(x, -0.1, -0.73), look.evil and "FF2020" or c1, { mat = look.evil and neon or nil })
		add(self, "head", V(0.13, 0.22, 0.06), CF(x, -0.14, -0.75), "101018")
		add(self, "head", V(0.1, 0.1, 0.06), CF(x - 0.06, 0.02, -0.77), "FFFFFF", { mat = neon })
		add(self, "head", V(0.42, 0.09, 0.08), CF(x, 0.25, -0.73) * CFrame.Angles(0, 0, rad(x > 0 and 12 or -12)), look.hc)
	end
	add(self, "head", V(0.3, 0.07, 0.05), CF(0, -0.47, -0.71), "7A3B35")
	hairs[look.hair or "none"](self, look.hc, look)
	local outfit = outfits[look.outfit]
	if outfit then
		outfit(self, c2)
	end
	if look.cape then
		add(self, "cape", V(2, 2.9, 0.14), CF(0, -1.45, 0), acc, { shadow = true })
		add(self, "torso", V(2.3, 0.35, 1.2), CF(0, 0.95, 0), acc)
	end
	if look.halo then
		for i = 0, 11 do
			local a = i / 12 * math.pi * 2
			add(self, "head", V(0.75, 0.16, 0.16), CFrame.Angles(0, 0, a) * CF(0, 1.5, 1.05), c1, { mat = neon })
			if i % 3 == 0 then
				add(self, "head", V(0.18, 0.7, 0.16), CFrame.Angles(0, 0, a) * CF(0, 1.95, 1.05), c2, { mat = neon })
			end
		end
	end
	return self
end

function Rig:punch()
	self.attack = 0
	self.side = -self.side
end

function Rig:castSkill()
	self.cast = 0
end

-- feet: CFrame точки между ступнями, лицо смотрит в LookVector
function Rig:step(dt, feet, speed)
	local s = self.scale
	self.attack = math.min(1, self.attack + dt / 0.24)
	self.cast = math.min(1, self.cast + dt / 0.6)
	self.phase += dt * (speed > 0.5 and 4 + speed * 0.42 / math.sqrt(s) or 2)
	local J = self.frames
	local ph = self.phase
	if self.slime then
		local b = math.abs(math.sin(ph * (speed > 0.5 and 1 or 0.6)))
		local lunge = math.sin(self.attack * math.pi)
		J.root = feet * CF(0, b * (speed > 0.5 and 1.4 or 0.25) * s, -lunge * 2 * s) * CFrame.Angles(-lunge * 0.5, 0, 0)
	else
		local moving = speed > 0.5
		local sw = moving and math.sin(ph) * 0.8 or 0
		local bob = moving and math.abs(math.cos(ph)) * 0.18 or math.sin(ph) * 0.05
		local hit = math.sin(self.attack * math.pi)
		local cast = self.cast < 1 and math.sin(self.cast * math.pi) or 0
		local root = feet * CF(0, bob * s, 0)
		local lean = (moving and -0.16 or 0) - hit * 0.22
		local torso = root * CF(0, 2 * s, 0) * CFrame.Angles(lean, self.side * hit * 0.45, 0) * CF(0, 0.95 * s, 0)
		J.root = root
		J.torso = torso
		J.head = torso * CF(0, 1.65 * s, 0) * CFrame.Angles(-lean * 0.6 + cast * 0.2, -self.side * hit * 0.35, 0)
		J.legL = root * CF(-0.5 * s, 2 * s, 0) * CFrame.Angles(sw, 0, 0)
		J.legR = root * CF(0.5 * s, 2 * s, 0) * CFrame.Angles(-sw, 0, 0)
		local l, r = -sw * 0.9, sw * 0.9
		if self.side > 0 then
			r += hit * 1.9
			l -= hit * 0.5
		else
			l += hit * 1.9
			r -= hit * 0.5
		end
		l += cast * 2.7
		r += cast * 2.7
		J.armL = torso * CF(-1.4 * s, 0.6 * s, 0) * CFrame.Angles(l, 0, -0.1 - cast * 0.3)
		J.armR = torso * CF(1.4 * s, 0.6 * s, 0) * CFrame.Angles(r, 0, 0.1 + cast * 0.3)
		J.cape = torso * CF(0, 0.95 * s, 0.62 * s) * CFrame.Angles(0.12 + (moving and 0.6 or 0) + math.sin(ph * 0.7) * 0.06, 0, 0)
	end
	local cfs = self.cfs or {}
	self.cfs = cfs
	for i, joint in self.joints do
		cfs[i] = J[joint] * self.offsets[i]
	end
	return cfs
end

function Rig:destroy()
	self.model:Destroy()
end

return Rig
