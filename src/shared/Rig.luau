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

-- бандана с узлом сзади, из-под неё торчит чёлка
function hairs.bandana(self, c, look)
	bangs(self, c)
	cap(self, look.band)
	add(self, "head", V(1.7, 0.3, 1.7), CF(0, 0.45, 0), look.band)
	for _, x in { -0.5, 0, 0.5 } do
		add(self, "head", V(0.2, 0.2, 0.05), CF(x, 0.66 + (x == 0 and 0.08 or 0), -0.82) * CFrame.Angles(0, 0, rad(45)), "FFFFFF")
	end
	add(self, "head", V(0.45, 0.4, 0.4), CF(0, 0.3, 1.0), look.band)
	for _, x in { -1, 1 } do
		add(self, "head", V(0.35, 0.95, 0.15), CF(x * 0.3, -0.1, 1.15) * CFrame.Angles(rad(-20), 0, rad(x * 25)), look.band)
	end
end

-- короткие растрёпанные волосы и повязка из старой тряпки
function hairs.messy(self, c, look)
	cap(self, c)
	bangs(self, c)
	for i, o in { { -0.55, -0.35, 35, 25 }, { -0.15, -0.2, -30, 8 }, { 0.35, -0.3, -20, -30 }, { 0.6, 0.2, 10, -45 }, { -0.6, 0.35, 25, 50 }, { 0.1, 0.45, 45, -12 } } do
		spike(self, o[1], 0.72, o[2], o[3], 0, o[4], 0.5, 0.55 + i % 3 * 0.15, c)
	end
	for _, x in { -1, 1 } do
		spike(self, x * 0.72, 0.1, 0.55, 80, 0, x * -30, 0.4, 0.55, c)
	end
	-- повязка с узлом сбоку
	add(self, "head", V(1.74, 0.28, 1.74), CF(0, 0.42, 0) * CFrame.Angles(0, 0, rad(3)), look.band, { mat = Enum.Material.Fabric })
	add(self, "head", V(0.45, 0.26, 0.05), CF(0.35, 0.44, -0.89) * CFrame.Angles(0, 0, rad(-8)), "7F735C")
	add(self, "head", V(0.3, 0.34, 0.34), CF(0.7, 0.4, 0.9), look.band, { mat = Enum.Material.Fabric })
	add(self, "head", V(0.24, 0.8, 0.1), CF(0.62, -0.05, 1.05) * CFrame.Angles(rad(-18), 0, rad(14)), look.band)
	add(self, "head", V(0.22, 0.6, 0.1), CF(0.86, 0.02, 1.0) * CFrame.Angles(rad(-12), 0, rad(34)), look.band)
end

-- лысый череп, сзади торчат три ледяных кристалла
function hairs.crystals(self, c)
	for i = -1, 1 do
		add(self, "head", V(0.55, 1.5 - math.abs(i) * 0.4, 0.55), CF(i * 0.45, 0.45, 0.5) * CFrame.Angles(rad(48), 0, rad(-i * 24)) * CF(0, 0.6, 0), i == 0 and "D9F6FF" or c, { class = "WedgePart", mat = Enum.Material.Neon })
	end
end

function hairs.none() end

-- ледяная сабля: лезвие смотрит в -Z. steel: рисовать лезвие, иначе только рукоять
local function sabre(self, joint, at, steel)
	add(self, joint, V(0.2, 0.24, 0.8), at * CF(0, 0, 0.25), "17232B")
	add(self, joint, V(0.3, 0.8, 0.14), at * CF(0, 0, -0.16), "8FA3AD", { mat = Enum.Material.Metal })
	if not steel then
		return nil
	end
	return {
		add(self, joint, V(0.12, 0.4, 2.7), at * CF(0, 0, -1.55), "8FE3FF"),
		add(self, joint, V(0.12, 0.4, 0.9), at * CF(0, 0.07, -3.3) * CFrame.Angles(rad(9), 0, 0), "8FE3FF", { class = "WedgePart" }),
		add(self, joint, V(0.14, 0.1, 2.7), at * CF(0, -0.18, -1.55), "F4FDFF", { mat = Enum.Material.Neon }),
	}
end

-- меч: лезвие смотрит в -Z от рукояти. steel: рисовать лезвие (в ножнах его не видно)
local function sword(self, joint, at, len, steel)
	local metal, wood, brass = Enum.Material.Metal, Enum.Material.Wood, "A9834B"
	add(self, joint, V(0.2, 0.24, 0.8), at * CF(0, 0, 0.3), "3B2A1F", { mat = wood })
	add(self, joint, V(0.23, 0.27, 0.12), at * CF(0, 0, 0.18), "8C7A5E")
	add(self, joint, V(0.23, 0.27, 0.12), at * CF(0, 0, 0.44), "8C7A5E")
	add(self, joint, V(0.28, 0.32, 0.18), at * CF(0, 0, 0.76), brass, { mat = metal })
	add(self, joint, V(0.3, 0.86, 0.14), at * CF(0, 0, -0.16), brass, { mat = metal })
	if not steel then
		return nil
	end
	return {
		add(self, joint, V(0.1, 0.36, len), at * CF(0, 0, -0.2 - len / 2), "C9D1D9", { mat = metal }),
		add(self, joint, V(0.1, 0.36, 0.55), at * CF(0, 0, -0.2 - len - 0.27), "C9D1D9", { mat = metal, class = "WedgePart" }),
		add(self, joint, V(0.13, 0.08, len * 0.85), at * CF(0, 0.04, -0.2 - len * 0.43), "7E8A96", { mat = metal }),
	}
end

-- look: см. Heroes.List; colors: { c1, c2 } стихии; scale: размер
function Rig.new(look, colors, scale)
	local self = setmetatable({}, Rig)
	self.scale = scale or 1
	self.parts, self.joints, self.offsets = {}, {}, {}
	self.model = Instance.new("Model")
	self.phase, self.attack, self.cast, self.side = 0, 1, 1, 1
	self.frames = {}
	self.slime = look.slime or look.crab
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

	if look.crab then
		-- краб из свиты колосса: одно тело, прыгает как слизень
		local shell, light = "E4572E", "FF9A6B"
		add(self, "root", V(2.6, 1, 2), CF(0, 0.9, 0), shell, { shadow = true })
		add(self, "root", V(2, 0.5, 1.6), CF(0, 1.5, 0), light)
		for _, x in { -1, 1 } do
			add(self, "root", V(0.25, 0.7, 0.25), CF(x * 0.4, 1.8, -0.8), shell)
			add(self, "root", V(0.35, 0.35, 0.35), CF(x * 0.4, 2.2, -0.8), "101018")
			add(self, "root", V(1.1, 0.7, 0.8), CF(x * 1.7, 1.1, -1.1) * CFrame.Angles(0, rad(x * 25), 0), shell)
			add(self, "root", V(0.5, 0.35, 0.9), CF(x * 1.9, 1.3, -1.7), light)
			for i = -1, 1 do
				add(self, "root", V(1.1, 0.2, 0.25), CF(x * 1.5, 0.45, i * 0.55) * CFrame.Angles(0, 0, rad(x * -30)), shell)
			end
		end
		return self
	end

	if look.colossus then
		-- Coral Colossus: камень, коралл и обломки кораблей, бирюзовые трещины, якорь на цепи
		local stone, dark, coral, coral2 = "5E6B73", "3B464D", "FF6F61", "FFB38A"
		local rust, wood, weed = "8A4B2A", "6B4A2F", "3E8E4F"
		local crack = c1
		self.cracks = {}
		local function glow(joint, size, offset)
			table.insert(self.cracks, add(self, joint, size, offset, crack, { mat = neon }))
		end
		-- ноги-валуны
		for _, side in { "legL", "legR" } do
			add(self, side, V(1.25, 1.6, 1.3), CF(0, -0.8, 0), stone, { shadow = true, mat = Enum.Material.Slate })
			add(self, side, V(1.5, 0.55, 1.6), CF(0, -1.75, -0.1), dark, { mat = Enum.Material.Slate })
			glow(side, V(0.12, 1.1, 0.06), CF(0.2, -0.7, -0.66) * CFrame.Angles(0, 0, rad(14)))
			add(self, side, V(0.6, 0.6, 0.6), CF(-0.45, -1.2, 0.5), coral, { class = "WedgePart" })
		end
		-- корпус
		add(self, "torso", V(2.5, 2.3, 1.7), CF(0, 0.05, 0), stone, { shadow = true, mat = Enum.Material.Slate })
		add(self, "torso", V(2.1, 0.9, 1.5), CF(0, -0.95, 0.05), dark, { mat = Enum.Material.Slate })
		glow("torso", V(0.14, 1.6, 0.06), CF(-0.35, 0.1, -0.86) * CFrame.Angles(0, 0, rad(20)))
		glow("torso", V(0.12, 1.1, 0.06), CF(0.45, 0.3, -0.86) * CFrame.Angles(0, 0, rad(-28)))
		glow("torso", V(0.9, 0.12, 0.06), CF(0.1, -0.45, -0.86) * CFrame.Angles(0, 0, rad(8)))
		add(self, "torso", V(0.75, 0.75, 0.75), CF(0, 0.2, -0.88) * CFrame.Angles(0, 0, rad(45)), crack, { mat = neon })
		-- коралловые наросты и обломки корабля на спине
		for i, o in { { -0.9, 0.9, 0.7, -20 }, { 0.8, 1.0, 0.75, 25 }, { -0.2, 1.25, 0.6, 5 }, { 1.05, -0.2, 0.6, 50 } } do
			add(self, "torso", V(0.45, 1.2 - i * 0.1, 0.45), CF(o[1], o[2], o[3]) * CFrame.Angles(0, 0, rad(o[4])), i % 2 == 0 and coral2 or coral, { mat = Enum.Material.Rock })
		end
		add(self, "torso", V(0.3, 2.8, 0.5), CF(-0.5, 0.6, 1.0) * CFrame.Angles(rad(-10), 0, rad(30)), wood, { mat = Enum.Material.WoodPlanks })
		add(self, "torso", V(0.3, 2.4, 0.5), CF(0.6, 0.4, 1.0) * CFrame.Angles(rad(-8), 0, rad(-22)), wood, { mat = Enum.Material.WoodPlanks })
		add(self, "torso", V(0.8, 1, 0.8), CF(0.2, -0.3, 1.05), "7A5230", { class = "Part", shape = Enum.PartType.Cylinder, mat = Enum.Material.Wood })
		-- голова вросла в плечи
		add(self, "head", V(1.35, 1.05, 1.25), CF(0, -0.35, -0.1), dark, { shadow = true, mat = Enum.Material.Slate })
		for _, x in { -0.32, 0.32 } do
			table.insert(self.cracks, add(self, "head", V(0.32, 0.18, 0.06), CF(x, -0.3, -0.75), crack, { mat = neon }))
		end
		add(self, "head", V(1.45, 0.3, 0.4), CF(0, 0.05, -0.62), stone, { mat = Enum.Material.Slate })
		for i = -1, 1 do
			add(self, "head", V(0.3, 0.9 - math.abs(i) * 0.3, 0.3), CF(i * 0.45, 0.35, 0), coral, { class = "WedgePart" })
		end
		-- руки: ракушки и водоросли на плечах, в правой якорь
		for _, side in { { "armL", -1 }, { "armR", 1 } } do
			local j, x = side[1], side[2]
			add(self, j, V(1.15, 1.2, 1.15), CF(0, -0.2, 0), stone, { shadow = true, mat = Enum.Material.Slate })
			add(self, j, V(1.0, 0.9, 1.0), CF(0, -1.0, 0), dark, { mat = Enum.Material.Slate })
			add(self, j, V(1.25, 0.75, 1.25), CF(0, -1.65, 0), stone, { mat = Enum.Material.Slate })
			glow(j, V(0.06, 0.9, 0.1), CF(x * 0.6, -0.6, -0.2))
			add(self, j, V(0.7, 0.7, 0.7), CF(0, 0.55, 0), "F2E2C9", { shape = Enum.PartType.Ball, mat = Enum.Material.Marble })
			add(self, j, V(0.45, 0.45, 0.45), CF(x * 0.35, 0.45, 0.4), "FFD1DC", { shape = Enum.PartType.Ball })
			for k = -1, 1 do
				add(self, j, V(0.14, 1.3, 0.1), CF(k * 0.3, -0.25, -0.62) * CFrame.Angles(0, 0, rad(k * 8)), weed, { mat = Enum.Material.Grass })
			end
		end
		-- цепь и якорь
		for i = 1, 4 do
			add(self, "armR", V(0.16, 0.42, 0.3), CF(0.62, -1.6 + i * 0.36, 0.25) * CFrame.Angles(0, rad(i * 90), 0), "4A4F55", { mat = Enum.Material.Metal })
		end
		-- якорь в кулаке, лапы почти у земли
		local anchor = CF(0, -2.1, -0.45)
		add(self, "armR", V(0.3, 2.4, 0.3), anchor, rust, { mat = Enum.Material.CorrodedMetal })
		add(self, "armR", V(1.4, 0.25, 0.3), anchor * CF(0, 0.9, 0), rust, { mat = Enum.Material.CorrodedMetal })
		add(self, "armR", V(0.6, 0.6, 0.2), anchor * CF(0, 1.3, 0), rust, { shape = Enum.PartType.Cylinder, mat = Enum.Material.CorrodedMetal })
		for _, x in { -1, 1 } do
			add(self, "armR", V(1.1, 0.28, 0.3), anchor * CF(x * 0.5, -1.05, 0) * CFrame.Angles(0, 0, rad(x * 35)), rust, { mat = Enum.Material.CorrodedMetal })
			add(self, "armR", V(0.3, 0.5, 0.3), anchor * CF(x * 0.95, -0.75, 0), rust, { class = "WedgePart", mat = Enum.Material.CorrodedMetal })
		end
		return self
	end

	local skin, top, bot, acc = look.skin, look.top, look.bot, look.acc
	-- ноги
	for _, side in { { "legL", -1 }, { "legR", 1 } } do
		if look.gardener then
			-- левая нога в сапоге, правая деревянная: из неё растёт живая веточка
			local wood, boot = { mat = Enum.Material.Wood }, "3B2A1E"
			if side[2] < 0 then
				add(self, "legL", V(0.98, 1.0, 1), CF(0, -0.5, 0), bot, { shadow = true, mat = Enum.Material.Fabric })
				add(self, "legL", V(1.06, 0.16, 1.08), CF(0, -1.02, 0), acc, { mat = Enum.Material.Metal })
				add(self, "legL", V(1.0, 0.7, 1.04), CF(0, -1.4, 0), boot)
				add(self, "legL", V(1.0, 0.34, 1.32), CF(0, -1.83, -0.14), boot)
			else
				add(self, "legR", V(0.98, 0.95, 1), CF(0, -0.47, 0), bot, { shadow = true, mat = Enum.Material.Fabric })
				add(self, "legR", V(1.04, 0.2, 1.06), CF(0, -0.98, 0), "5E4A35", { mat = Enum.Material.Fabric })
				add(self, "legR", V(0.2, 0.62, 0.62), CF(0, -1.12, 0) * CFrame.Angles(0, 0, rad(90)), acc, { shape = Enum.PartType.Cylinder, mat = Enum.Material.Metal })
				add(self, "legR", V(0.9, 0.44, 0.44), CF(0, -1.55, 0) * CFrame.Angles(0, 0, rad(90)), "9A6A3A", { shape = Enum.PartType.Cylinder, mat = wood.mat })
				add(self, "legR", V(0.14, 0.52, 0.52), CF(0, -1.95, 0) * CFrame.Angles(0, 0, rad(90)), "5A3A20", { shape = Enum.PartType.Cylinder, mat = wood.mat })
				local twig = CF(0.18, -1.45, -0.16) * CFrame.Angles(rad(-35), 0, rad(-30))
				add(self, "legR", V(0.08, 0.6, 0.08), twig * CF(0, 0.3, 0), "4E8F3A")
				add(self, "legR", V(0.3, 0.05, 0.18), twig * CF(0.1, 0.5, 0) * CFrame.Angles(0, rad(20), rad(-25)), "6BCB4E")
				add(self, "legR", V(0.24, 0.05, 0.15), twig * CF(-0.1, 0.36, 0) * CFrame.Angles(0, rad(-30), rad(30)), "8FDB6A")
				add(self, "legR", V(0.2, 0.05, 0.13), twig * CF(0.02, 0.62, 0) * CFrame.Angles(rad(40), 0, 0), "6BCB4E")
			end
		elseif look.shorts then
			add(self, side[1], V(0.98, 0.95, 1), CF(0, -0.45, 0), bot, { shadow = true })
			add(self, side[1], V(0.7, 0.8, 0.72), CF(0, -1.25, 0), skin)
			add(self, side[1], V(0.8, 0.25, 1.15), CF(0, -1.7, -0.12), skin)
			add(self, side[1], V(0.94, 0.18, 1.3), CF(0, -1.91, -0.12), acc)
			add(self, side[1], V(0.86, 0.1, 0.3), CF(0, -1.55, -0.3), acc)
		else
			add(self, side[1], V(0.92, 1.5, 0.95), CF(0, -0.75, 0), bot, { shadow = true })
			add(self, side[1], V(1, 0.5, 1.2), CF(0, -1.75, -0.1), acc)
		end
	end
	if look.coat then
		-- высокие резиновые сапоги
		for _, side in { "legL", "legR" } do
			add(self, side, V(1.02, 0.6, 1.04), CF(0, -1.32, 0), acc)
		end
	end
	-- тело
	add(self, "torso", V(1.95, 1.9, 1), CF(0, 0, 0), top, { shadow = true })
	if look.ragged then
		-- верёвка вместо пояса, ворот рубахи, заплатка
		local rope = "C8A871"
		for i = 0, 1 do
			add(self, "torso", V(2.04, 0.12, 1.09), CF(0, -0.72 - i * 0.15, 0) * CFrame.Angles(0, 0, rad(i * 4 - 2)), rope, { mat = Enum.Material.Fabric })
		end
		add(self, "torso", V(0.3, 0.3, 0.2), CF(0.35, -0.78, -0.58), rope)
		add(self, "torso", V(0.1, 0.7, 0.1), CF(0.28, -1.15, -0.6) * CFrame.Angles(0, 0, rad(8)), rope)
		add(self, "torso", V(0.1, 0.5, 0.1), CF(0.46, -1.05, -0.6) * CFrame.Angles(0, 0, rad(-12)), rope)
		add(self, "torso", V(0.5, 0.5, 0.06), CF(0, 0.82, -0.49) * CFrame.Angles(0, 0, rad(45)), skin)
		add(self, "torso", V(0.5, 0.42, 0.06), CF(-0.5, -0.1, -0.5) * CFrame.Angles(0, 0, rad(7)), "6A6D73")
	else
		add(self, "torso", V(2.02, 0.3, 1.07), CF(0, -0.78, 0), acc)
	end
	if look.coat then
		-- дождевик: ворот, капюшон за спиной, подол, латунные пуговицы и круглый барометр
		local dark, brass = "4A1C3E", "C9A043"
		add(self, "torso", V(2.12, 0.36, 1.16), CF(0, 0.84, 0), "84467A")
		add(self, "torso", V(1.6, 1.05, 0.45), CF(0, 0.62, 0.68) * CFrame.Angles(rad(-12), 0, 0), dark, { shadow = true })
		add(self, "torso", V(1.25, 0.3, 0.3), CF(0, 1.1, 0.82), dark)
		add(self, "torso", V(2.2, 0.75, 1.18), CF(0, -1.1, 0), top, { shadow = true })
		for _, y in { 0.35, -0.4 } do
			add(self, "torso", V(0.16, 0.16, 0.08), CF(-0.32, y, -0.53), brass, { mat = Enum.Material.Metal })
		end
		local face = CF(0.42, 0.2, -0.56) * CFrame.Angles(0, rad(90), 0)
		add(self, "torso", V(0.14, 0.68, 0.68), face, brass, { shape = Enum.PartType.Cylinder, mat = Enum.Material.Metal })
		add(self, "torso", V(0.06, 0.52, 0.52), face * CF(-0.06, 0, 0), "F4F1E6", { shape = Enum.PartType.Cylinder })
		add(self, "torso", V(0.04, 0.05, 0.26), CF(0.47, 0.25, -0.64) * CFrame.Angles(0, 0, rad(35)), "2A2230")
	elseif look.gardener then
		-- коренастый: камзол шире книзу, кремовая рубаха, двубортные медные пуговицы, ремень с пряжкой, рваные полы
		local dark, cream, brass = "157568", "F2E6C8", { mat = Enum.Material.Metal }
		add(self, "torso", V(2.2, 0.95, 1.16), CF(0, -0.55, 0), top, { shadow = true })
		add(self, "torso", V(0.72, 1.35, 0.06), CF(0, 0.28, -0.52), cream, { mat = Enum.Material.Fabric })
		add(self, "torso", V(0.55, 0.34, 0.1), CF(0, 0.82, -0.54) * CFrame.Angles(0, 0, rad(45)), cream)
		for _, x in { -1, 1 } do
			add(self, "torso", V(0.36, 1.15, 0.08), CF(x * 0.45, 0.38, -0.55) * CFrame.Angles(0, 0, rad(x * 10)), dark)
			for _, y in { 0.45, 0.05, -0.35 } do
				add(self, "torso", V(0.15, 0.15, 0.08), CF(x * 0.72, y, -0.6), acc, brass)
			end
		end
		add(self, "torso", V(2.26, 0.24, 1.2), CF(0, -0.74, 0), "3B2A1E")
		add(self, "torso", V(0.38, 0.32, 0.1), CF(0, -0.74, -0.62), acc, brass)
		add(self, "torso", V(0.2, 0.16, 0.12), CF(0, -0.74, -0.63), "3B2A1E")
		-- рваные полы камзола спереди по бокам и сзади
		for i, o in { { -0.78, -0.58, 0.75 }, { 0.78, -0.58, 0.6 }, { -0.55, 0.56, 0.95 }, { 0, 0.58, 0.7 }, { 0.55, 0.56, 1.0 } } do
			add(self, "torso", V(0.6, o[3], 0.1), CF(o[1], -1.05 - o[3] / 2, o[2]) * CFrame.Angles(0, 0, rad((i % 2) * 6 - 3)), i % 2 == 0 and top or dark, { mat = Enum.Material.Fabric })
		end
		add(self, "torso", V(0.42, 0.4, 0.06), CF(-0.62, -0.4, -0.6) * CFrame.Angles(0, 0, rad(8)), "C9A34E", { mat = Enum.Material.Fabric })
		-- ремни теплицы на плечах
		for _, x in { -0.55, 0.55 } do
			add(self, "torso", V(0.24, 0.1, 1.15), CF(x, 0.97, 0.15), "5A3A20")
		end
	elseif look.skull then
		-- белый ворот, куртка распахнута, видны рёбра
		add(self, "torso", V(2.15, 0.4, 1.25), CF(0, 0.92, 0), "F2F6F7", { mat = Enum.Material.Fabric })
		add(self, "torso", V(0.95, 1.25, 0.06), CF(0, 0.08, -0.5), "0B1418")
		for i = 0, 2 do
			add(self, "torso", V(0.85 - i * 0.12, 0.17, 0.1), CF(0, 0.45 - i * 0.34, -0.54), skin)
		end
	elseif look.ragged then
		-- ремней на груди нет
	elseif look.sleeve then
		-- расстёгнутый ворот
		add(self, "torso", V(0.55, 0.55, 0.1), CF(0, 0.85, -0.47) * CFrame.Angles(0, 0, rad(45)), skin)
	else
		add(self, "torso", V(0.32, 1.15, 0.1), CF(-0.28, 0.4, -0.5) * CFrame.Angles(0, 0, rad(24)), acc)
		add(self, "torso", V(0.32, 1.15, 0.1), CF(0.28, 0.4, -0.5) * CFrame.Angles(0, 0, rad(-24)), acc)
	end
	-- руки
	for _, side in { { "armL", -1 }, { "armR", 1 } } do
		if look.sleeve then
			for i = 0, 3 do
				add(self, side[1], V(0.8, 0.32, 0.85), CF(0, 0.12 - i * 0.32, 0), look.sleeve[i % 2 + 1])
			end
			add(self, side[1], V(0.72, 0.6, 0.76), CF(0, -1.3, 0), skin)
			continue
		end
		if look.gardener then
			-- рукав камзола с отворотом и медной пуговкой
			add(self, side[1], V(0.84, 1.15, 0.88), CF(0, -0.3, 0), top, { shadow = true })
			add(self, side[1], V(0.92, 0.12, 0.95), CF(0, 0.32, 0), acc, { mat = Enum.Material.Metal })
			add(self, side[1], V(0.92, 0.3, 0.96), CF(0, -0.98, 0), "157568")
			add(self, side[1], V(0.13, 0.13, 0.06), CF(0, -0.98, -0.5), acc, { mat = Enum.Material.Metal })
			add(self, side[1], V(0.72, 0.55, 0.75), CF(0, -1.38, 0), skin)
			continue
		end
		add(self, side[1], V(0.8, 0.95, 0.85), CF(0, -0.2, 0), top, { shadow = true })
		if look.ragged then
			-- обмотки от локтя до кисти
			add(self, side[1], V(0.7, 0.75, 0.74), CF(0, -0.98, 0), "D8CBB0", { mat = Enum.Material.Fabric })
			for i = 0, 2 do
				add(self, side[1], V(0.76, 0.08, 0.8), CF(0, -0.78 - i * 0.22, 0) * CFrame.Angles(0, 0, rad(i % 2 * 16 - 8)), "A8997A")
			end
			add(self, side[1], V(0.74, 0.36, 0.78), CF(0, -1.48, 0), skin)
			continue
		end
		add(self, side[1], V(0.72, 0.7, 0.75), CF(0, -0.95, 0), skin)
		add(self, side[1], V(0.9, 0.5, 0.92), CF(0, -1.42, 0), look.glow and c2 or look.skull and skin or acc, { mat = look.glow and neon or nil })
	end
	-- голова
	add(self, "head", V(1.5, 1.4, 1.4), CF(0, 0, 0), skin, { shadow = true })
	for _, x in look.skull and { -0.34, 0.34 } or {} do
		add(self, "head", V(0.46, 0.5, 0.06), CF(x, 0.05, -0.71), "10181C")
		add(self, "head", V(0.2, 0.22, 0.06), CF(x, 0.03, -0.74), "2CE6CF", { mat = neon })
	end
	for _, x in look.skull and {} or { -0.34, 0.34 } do
		add(self, "head", V(0.34, 0.5, 0.06), CF(x, -0.08, -0.71), "FFFFFF")
		add(self, "head", V(0.26, 0.42, 0.06), CF(x, -0.1, -0.73), look.evil and "FF2020" or c1, { mat = look.evil and neon or nil })
		add(self, "head", V(0.13, 0.22, 0.06), CF(x, -0.14, -0.75), "101018")
		add(self, "head", V(0.1, 0.1, 0.06), CF(x - 0.06, 0.02, -0.77), "FFFFFF", { mat = neon })
		add(self, "head", V(0.42, 0.09, 0.08), CF(x, 0.25, -0.73) * CFrame.Angles(0, 0, rad(x > 0 and 12 or -12)), look.hc)
	end
	if look.skull then
		add(self, "head", V(0.16, 0.18, 0.06), CF(0, -0.24, -0.71), "10181C")
		add(self, "head", V(0.9, 0.26, 0.05), CF(0, -0.5, -0.71), "FFFFFF")
		for i = -1, 1 do
			add(self, "head", V(0.05, 0.26, 0.06), CF(i * 0.24, -0.5, -0.72), "10181C")
		end
	elseif look.smile then
		add(self, "head", V(0.9, 0.3, 0.05), CF(0, -0.48, -0.71), "5A2320")
		add(self, "head", V(0.8, 0.17, 0.06), CF(0, -0.44, -0.72), "FFFFFF")
		for _, x in { -1, 1 } do
			add(self, "head", V(0.12, 0.2, 0.05), CF(x * 0.48, -0.36, -0.71) * CFrame.Angles(0, 0, rad(x * -30)), "5A2320")
		end
	else
		add(self, "head", V(0.3, 0.07, 0.05), CF(0, -0.47, -0.71), "7A3B35")
	end
	hairs[look.hair or "none"](self, look.hc, look)
	if look.gardener then
		self:gardener(look)
	end
	if look.hat and not look.gardener then
		-- пиратская треуголка
		local dark, gold = "1E1A22", "FFCF33"
		add(self, "head", V(2.3, 0.18, 2.1), CF(0, 0.92, 0.05), dark, { shadow = true })
		add(self, "head", V(1.6, 0.75, 1.5), CF(0, 1.35, 0.05), dark)
		add(self, "head", V(1.64, 0.14, 1.54), CF(0, 1.05, 0.05), gold, { mat = Enum.Material.Metal })
		for _, a in { 0, 120, 240 } do
			add(self, "head", V(1.7, 0.55, 0.14), CFrame.Angles(0, rad(a), 0) * CF(0, 1.15, -1.0) * CFrame.Angles(rad(-25), 0, 0), dark)
		end
		add(self, "head", V(0.4, 0.4, 0.06), CF(0, 1.4, -0.79), "F4F4F4")
	end
	if look.swords then
		-- длинный меч висит на плаще, короткий на левом боку. Копии в руках видны только в ударе.
		local back = CFrame.lookAt(V(0.85, 0.45, 0.34), V(-0.75, -2.5, 0.34), Vector3.zAxis)
		sword(self, "back", back, 3)
		add(self, "cape", V(0.24, 0.5, 3.2), back * CF(0, 0, -1.85), "3A2C22", { mat = Enum.Material.Wood, shadow = true })
		add(self, "cape", V(0.28, 0.54, 0.2), back * CF(0, 0, -1), "A9834B", { mat = Enum.Material.Metal })
		local hip = CFrame.lookAt(V(-1.12, -0.5, -0.65), V(-1.16, -1.2, 1), Vector3.yAxis)
		sword(self, "hip", hip, 1.7)
		add(self, "torso", V(0.22, 0.44, 1.7), hip * CF(0, 0, -1.05), "4A3322", { mat = Enum.Material.Wood })
		self.blades = { R = sword(self, "handR", CF(0, 0, 0), 3, true), L = sword(self, "handL", CF(0, 0, 0), 1.8, true) }
		self:draw(nil)
	end
	if look.sabre then
		-- ножны на левом боку, сабля в руке видна только в ударе
		local hip = CFrame.lookAt(V(-1.12, -0.5, -0.65), V(-1.16, -1.2, 1), Vector3.yAxis)
		sabre(self, "hip", hip)
		add(self, "torso", V(0.22, 0.46, 2.3), hip * CF(0, 0, -1.35), "17232B")
		self.blades = { R = sabre(self, "handR", CF(0, 0, 0), true) }
		self.steel = { "8FE3FF", "F4FDFF" }
		self:draw(nil)
	end
	if look.staff then
		-- ярко-жёлтый посох всегда в правой руке: две белые полосы, сверху флюгер и стеклянный шарик со штормом
		local yellow, brass = "FFD21F", "C9A043"
		self.staffParts = {
			add(self, "staff", V(0.28, 7.2, 0.28), CF(0, 1.4, 0), yellow, { shadow = true }),
		}
		for _, y in { 3.55, 4.1 } do
			add(self, "staff", V(0.32, 0.22, 0.32), CF(0, y, 0), "FFFFFF")
		end
		add(self, "staff", V(0.42, 0.3, 0.42), CF(0, 5.08, 0), brass, { mat = Enum.Material.Metal })
		self.orb = add(self, "staff", V(1.05, 1.05, 1.05), CF(0, 5.72, 0), "CFEFFF", { shape = Enum.PartType.Ball, mat = Enum.Material.Glass, tr = 0.45 })
		add(self, "storm", V(0.5, 0.5, 0.5), CF(0, 0, 0), "6E5E9E", { shape = Enum.PartType.Ball })
		add(self, "storm", V(0.07, 0.36, 0.07), CF(0.16, -0.08, 0) * CFrame.Angles(0, 0, rad(25)), "FFE23D", { mat = neon })
		add(self, "vane", V(0.07, 0.9, 0.07), CF(0, 0.2, 0), brass, { mat = Enum.Material.Metal })
		add(self, "vane", V(0.07, 0.07, 1.15), CF(0, 0.55, 0), brass, { mat = Enum.Material.Metal })
		add(self, "vane", V(0.05, 0.38, 0.36), CF(0, 0.55, 0.52), brass, { class = "WedgePart", mat = Enum.Material.Metal })
		self.staff, self.spinA = true, 0
	end
	if look.lantern then
		-- начало сустава: колечко сверху. На поясе или в поднятой руке
		add(self, "lantern", V(0.1, 0.26, 0.3), CF(0, -0.06, 0), "8FA3AD", { mat = Enum.Material.Metal })
		add(self, "lantern", V(0.56, 0.14, 0.56), CF(0, -0.24, 0), "17232B")
		add(self, "lantern", V(0.42, 0.5, 0.42), CF(0, -0.55, 0), "2CE6CF", { mat = neon })
		add(self, "lantern", V(0.56, 0.14, 0.56), CF(0, -0.86, 0), "17232B")
	end
	if look.pick then
		-- кирка в правой руке, смотрит вперёд
		add(self, "pick", V(0.24, 2.6, 0.24), CF(0, -1.45, -0.75) * CFrame.Angles(rad(90), 0, 0), "7A4A26", { mat = Enum.Material.Wood })
		add(self, "pick", V(0.34, 2.1, 0.42), CF(0, -1.45, -2.0), "FFCF33", { mat = Enum.Material.Metal })
		add(self, "pick", V(0.2, 0.5, 0.3), CF(0, -0.3, -2.0), "FFF2A6", { mat = Enum.Material.Neon })
		add(self, "pick", V(0.2, 0.5, 0.3), CF(0, -2.6, -2.0), "FFF2A6", { mat = Enum.Material.Neon })
	end
	if look.cape then
		add(self, "cape", V(2, 2.9, 0.14), CF(0, -1.45, 0), acc, { shadow = true })
		add(self, "torso", V(2.3, 0.35, 1.2), CF(0, 0.95, 0), acc)
	end
	if look.cloak then
		-- потёртый плащ: рваный край и заплатки
		local cloth = { shadow = true, mat = Enum.Material.Fabric }
		add(self, "torso", V(2.3, 0.4, 1.25), CF(0, 0.95, 0.02), look.cloak, cloth)
		add(self, "cape", V(2.15, 2.3, 0.14), CF(0, -1.15, 0), look.cloak, cloth)
		for i, h in { 0.75, 0.4, 0.9, 0.55 } do
			add(self, "cape", V(0.5, h, 0.13), CF(-1.34 + i * 0.535, -2.28 - h / 2, 0), look.cloak, { mat = Enum.Material.Fabric })
		end
		for _, o in { { 0.6, -1.5, 0.6, "8E6E48", 8 }, { -0.6, -0.7, 0.5, "57606B", -12 }, { -0.35, -2, 0.42, "9A7F55", 20 } } do
			local at = CF(o[1], o[2], 0.09) * CFrame.Angles(0, 0, rad(o[5]))
			add(self, "cape", V(o[3], o[3], 0.05), at, o[4], { mat = Enum.Material.Fabric })
			add(self, "cape", V(0.05, o[3] * 0.7, 0.07), at * CF(o[3] / 2, 0, 0), "D8CBB0")
		end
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

-- BRAMBLE: медная борода в двух косах с цветами, треуголка из листа, теплица за спиной, рогатка из коряги
local FLOWERS = { "FF8FB8", "FFF2A6", "C9A2FF", "FF8FB8" }
function Rig:gardener(look)
	local hc, skin, acc = look.hc, look.skin, look.acc
	local metal, wood = { mat = Enum.Material.Metal }, { mat = Enum.Material.Wood }
	local neon = Enum.Material.Neon
	-- лицо: густые брови, короткий круглый нос, румянец
	for _, x in { -1, 1 } do
		add(self, "head", V(0.52, 0.17, 0.12), CF(x * 0.35, 0.3, -0.74) * CFrame.Angles(0, 0, rad(x * -8)), hc)
		add(self, "head", V(0.22, 0.13, 0.04), CF(x * 0.53, -0.26, -0.71), "E8907A")
	end
	add(self, "head", V(0.34, 0.3, 0.24), CF(0, -0.2, -0.8), "D99E76")
	-- волосы на затылке и над ушами, из-под шляпы
	add(self, "head", V(1.58, 1.0, 0.32), CF(0, 0.05, 0.62), hc)
	for _, x in { -1, 1 } do
		add(self, "head", V(0.3, 0.55, 1.0), CF(x * 0.74, 0.32, 0.25), hc)
	end
	-- усы и борода
	for _, x in { -1, 1 } do
		add(self, "head", V(0.52, 0.2, 0.16), CF(x * 0.25, -0.4, -0.78) * CFrame.Angles(0, 0, rad(x * -16)), hc)
		add(self, "head", V(0.26, 0.85, 0.62), CF(x * 0.72, -0.28, -0.3), hc)
	end
	add(self, "head", V(1.36, 0.55, 0.5), CF(0, -0.72, -0.52), hc, { shadow = true })
	add(self, "head", V(1.05, 0.5, 0.46), CF(0, -1.05, -0.56), hc)
	-- две косы с медными кольцами
	for _, x in { -1, 1 } do
		for k = 0, 2 do
			add(self, "head", V(0.3 - k * 0.03, 0.4, 0.3 - k * 0.03), CF(x * (0.28 + k * 0.03), -1.38 - k * 0.36, -0.6 + k * 0.04) * CFrame.Angles(0, 0, rad(x * (k % 2 * 14 - 7))), k == 1 and "A85521" or hc)
		end
		add(self, "head", V(0.36, 0.12, 0.36), CF(x * 0.31, -1.56, -0.58), acc, metal)
		add(self, "head", V(0.3, 0.12, 0.3), CF(x * 0.36, -2.08, -0.52), acc, metal)
		add(self, "head", V(0.24, 0.3, 0.24), CF(x * 0.37, -2.3, -0.5), "E08A4A", { class = "WedgePart" })
	end
	-- мелкие цветы в бороде
	for i, o in { { -0.45, -0.75, -0.8 }, { 0.3, -0.95, -0.82 }, { -0.1, -1.15, -0.8 }, { 0.56, -0.55, -0.76 } } do
		add(self, "head", V(0.22, 0.22, 0.08), CF(o[1], o[2], o[3]) * CFrame.Angles(0, 0, rad(i * 30)), FLOWERS[i])
		add(self, "head", V(0.1, 0.1, 0.06), CF(o[1], o[2], o[3] - 0.05), "FFC233", { mat = neon })
	end
	-- треуголка из огромного листа: поля, тулья, загнутые края, светлые прожилки и черенок
	local leaf, leaf2, vein = "3FA34D", "2E8B3E", "9BE07A"
	add(self, "head", V(2.3, 0.14, 2.1), CF(0, 0.92, 0.05), leaf, { shadow = true })
	add(self, "head", V(1.55, 0.72, 1.45), CF(0, 1.33, 0.05), leaf2)
	add(self, "head", V(1.6, 0.12, 1.5), CF(0, 1.02, 0.05), "6E4A2A")
	for k, a in { 0, 120, 240 } do
		local wall = CFrame.Angles(0, rad(a), 0) * CF(0, 1.15, -1.02) * CFrame.Angles(rad(-28), 0, 0)
		add(self, "head", V(1.9, 0.6, 0.12), wall, k == 1 and leaf or leaf2)
		add(self, "head", V(1.6, 0.07, 0.14), wall * CF(0, 0.05, 0), vein)
		add(self, "head", V(0.12, 0.45, 0.55), wall * CF(0.95, 0.08, 0) * CFrame.Angles(0, rad(90), 0), leaf, { class = "WedgePart" })
	end
	add(self, "head", V(0.12, 0.6, 0.12), CF(0.1, 1.85, -0.25) * CFrame.Angles(rad(-25), 0, rad(-20)), "6B4A2F", wood)
	add(self, "head", V(0.1, 0.1, 0.3), CF(0.22, 2.12, -0.42) * CFrame.Angles(rad(30), 0, 0), "6B4A2F", wood)
	-- стеклянная теплица-рюкзак в медной раме, внутри светится росток
	local glass = { mat = Enum.Material.Glass, tr = 0.55 }
	for _, x in { -0.72, 0.72 } do
		for _, z in { 0.56, 1.36 } do
			add(self, "torso", V(0.1, 1.75, 0.1), CF(x, 0.12, z), acc, metal)
		end
		add(self, "torso", V(0.1, 0.1, 0.9), CF(x, 1.0, 0.96), acc, metal)
		add(self, "torso", V(0.04, 1.6, 0.78), CF(x, 0.12, 0.96), "CFF5EA", glass)
	end
	add(self, "torso", V(1.44, 1.6, 0.04), CF(0, 0.12, 1.37), "CFF5EA", glass)
	add(self, "torso", V(1.6, 0.26, 0.96), CF(0, -0.72, 0.96), "8A5A32", wood)
	add(self, "torso", V(1.4, 0.08, 0.76), CF(0, -0.56, 0.96), "3B2A1E")
	for _, x in { -1, 1 } do
		add(self, "torso", V(0.86, 0.05, 0.96), CF(x * 0.37, 1.24, 0.96) * CFrame.Angles(0, 0, rad(x * -34)), "CFF5EA", glass)
	end
	add(self, "torso", V(0.1, 0.1, 0.98), CF(0, 1.48, 0.96), acc, metal)
	add(self, "torso", V(0.1, 0.85, 0.1), CF(0, -0.12, 0.96), "5FD35A", { mat = neon })
	for _, x in { -1, 1 } do
		add(self, "torso", V(0.42, 0.05, 0.22), CF(x * 0.2, 0.08 + x * 0.08, 0.96) * CFrame.Angles(0, 0, rad(x * 28)), "9BFF6A", { mat = neon })
	end
	self.sprout = add(self, "torso", V(0.26, 0.26, 0.26), CF(0, 0.36, 0.96), "FFB43B", { mat = neon, shape = Enum.PartType.Ball })
	local glow = Instance.new("PointLight")
	glow.Color, glow.Range, glow.Brightness = Color3.fromHex("9BFF6A"), 7 * self.scale, 1.2
	glow.Parent = self.sprout
	-- рогатка в левой руке. Вилка смотрит вверх (+Y), резинку тянут назад (+Z)
	local drift = "8C6B4A"
	add(self, "sling", V(0.24, 0.95, 0.24), CF(0, -0.1, 0), drift, wood)
	add(self, "sling", V(0.36, 0.32, 0.32), CF(0, 0.42, 0), "7A5A3C", wood)
	for _, x in { -1, 1 } do
		add(self, "sling", V(0.2, 0.9, 0.2), CF(x * 0.22, 0.85, 0) * CFrame.Angles(0, 0, rad(-x * 24)), drift, wood)
		add(self, "sling", V(0.25, 0.2, 0.25), CF(x * 0.41, 1.27, 0), acc, metal)
	end
	for k, y in { -0.38, -0.12, 0.14 } do
		add(self, "sling", V(0.29, 0.07, 0.29), CF(0, y, 0) * CFrame.Angles(0, 0, rad(k * 9 - 9)), "4E9B3A")
	end
	add(self, "sling", V(0.06, 0.75, 0.06), CF(0.3, 0.82, -0.1) * CFrame.Angles(0, 0, rad(-24)), "4E9B3A")
	add(self, "sling", V(0.26, 0.04, 0.16), CF(-0.42, 1.02, -0.1) * CFrame.Angles(0, rad(30), rad(20)), "6BCB4E")
	self.pouch = add(self, "pouch", V(0.38, 0.26, 0.18), CF(0, 0, 0), "5A3A20")
	self.bands = {
		add(self, "bandL", V(0.09, 0.09, 1), CF(0, 0, 0), "FFB43B", { mat = neon }),
		add(self, "bandR", V(0.09, 0.09, 1), CF(0, 0, 0), "FFB43B", { mat = neon }),
	}
	self.gardenerOn, self.kick = true, 1
end

-- выстрел очереди: резинка щёлкает вперёд и тут же снова натянута
function Rig:kickSling()
	self.kick = 0
end

-- трещины колосса: бирюзовые, в третьей фазе красные
function Rig:setCracks(color)
	for _, p in self.cracks or {} do
		p.Color = color
	end
end

-- спрятать часть тела, пока вместо неё Fx рисует растянутую
function Rig:hide(joint, on)
	for i, p in self.parts do
		if self.joints[i] == joint then
			p.Transparency = on and 1 or 0
		end
	end
end

-- достать мечи: nil = оба в ножнах, "crescent" = длинный, "cross" = оба, "wail" = сабля остаётся в ножнах
function Rig:draw(kind)
	self:hide("handR", not kind or kind == "wail")
	self:hide("back", kind ~= nil)
	self:hide("handL", kind ~= "cross")
	self:hide("hip", kind == "cross" or kind == "lunge" or kind == "spikes")
	self:hide("pick", kind ~= nil)
end

-- лезвия светятся цветом; nil = снова сталь
function Rig:glow(color)
	for _, list in self.blades or {} do
		for i, p in list do
			local steel = self.steel
			p.Color = color or hex(steel and steel[i == 3 and 2 or 1] or i == 3 and "7E8A96" or "C9D1D9")
			p.Material = (color or steel and i == 3) and Enum.Material.Neon or steel and Enum.Material.SmoothPlastic or Enum.Material.Metal
		end
	end
end

-- позы удара мечом. tw: поворот тела, lean: наклон, y и p: куда смотрит рука (вбок и вверх),
-- w: кисть (-1.57 = меч продолжает руку), t: наклон меча вбок, roll: поворот лезвия, leg: выпад,
-- up: фонарь в левой руке (0 = на поясе). grip: наклон посоха в кулаке, spin: скорость кручения посоха. Третья таблица: взмах, задержка, возврат в секундах
-- рогатка Bramble: sg = наклон рогатки в кулаке, pull = насколько натянута резинка (0..1), crouch = присел, jit = дрожь рук.
-- pre = { поза, секунды }: первая часть замаха (удар рукой в землю перед большой рогаткой)
local REST = { tw = 0, lean = 0, ry = 0, rp = 0, rw = -0.4, rt = 0, ly = 0, lp = 0, lw = -0.4, lt = 0, roll = 0, leg = 0, up = 0, grip = 0, spin = 0, sg = -0.5, pull = 0, crouch = 0, jit = 0 }
local POSES = {
	-- натянул рогатку и выстрелил: отдача откидывает назад
	seedling = {
		{ tw = -0.3, lean = -0.12, ry = 0.75, rp = 1.5, rw = 0, rt = 0, ly = -0.35, lp = 1.6, lw = 0, lt = 0, roll = 0, leg = -0.35, sg = 0, pull = 1, crouch = 0.2, jit = 0.5 },
		{ tw = -0.15, lean = -0.32, ry = 0.2, rp = 0.5, rw = 0, rt = 0, ly = -0.3, lp = 1.85, lw = 0, lt = 0, roll = 0, leg = 0.25, sg = 0.15, pull = 0, crouch = 0, jit = 0 },
		{ 0.06, 0.3, 0.3 },
	},
	-- удар кулаком в землю, потом упёрся ногами и тянет огромную резинку обеими руками, выстрел с отдачей
	harbor = {
		{ tw = 0, lean = -0.42, ry = 0.25, rp = 1.35, rw = 0, rt = 0, ly = -0.25, lp = 1.35, lw = 0, lt = 0, roll = 0, leg = -0.75, sg = -0.9, pull = 0, crouch = 0.7, jit = 1 },
		{ tw = 0, lean = -0.55, ry = -0.6, rp = 2.3, rw = 0, rt = 0, ly = 0.6, lp = 2.3, lw = 0, lt = 0, roll = 0, leg = 0.5, sg = -0.5, pull = 0, crouch = 0, jit = 0 },
		{ 0.08, 0.35, 0.45 },
		pre = { { tw = 0, lean = 0.6, ry = 0, rp = 0.45, rw = 0, rt = 0, ly = 0, lp = 0.35, lw = 0, lt = 0, roll = 0, leg = 0.55, sg = -0.9, pull = 0, crouch = 0.8, jit = 0 }, 0.3 },
	},
	-- присел и прицелился, потом очередь: резинка ходит туда-сюда на каждом выстреле
	pips = {
		{ tw = -0.3, lean = 0.1, ry = 0.75, rp = 1.5, rw = 0, rt = 0, ly = -0.35, lp = 1.6, lw = 0, lt = 0, roll = 0, leg = -0.45, sg = 0, pull = 1, crouch = 0.6, jit = 1 },
		{ tw = -0.3, lean = 0.05, ry = 0.75, rp = 1.5, rw = 0, rt = 0, ly = -0.35, lp = 1.6, lw = 0, lt = 0, roll = 0, leg = -0.45, sg = 0, pull = 1, crouch = 0.55, jit = 0.3 },
		{ 0.05, 2.45, 0.35 },
	},
	crescent = {
		{ tw = -0.75, lean = 0.08, ry = -1.25, rp = 1.5, rw = -1.4, rt = 0, ly = -0.5, lp = 1.1, lw = -0.4, lt = 0, roll = 1.57, leg = -0.35 },
		{ tw = 0.85, lean = -0.22, ry = 1.15, rp = 1.4, rw = -1.45, rt = 0, ly = 0.5, lp = -0.7, lw = -0.4, lt = 0, roll = 1.57, leg = 0.6 },
	},
	cross = {
		{ tw = 0, lean = -0.12, ry = 0.75, rp = 1.35, rw = 0, rt = 0.75, ly = -0.75, lp = 1.35, lw = 0, lt = -0.75, roll = 0, leg = -0.3 },
		{ tw = 0, lean = -0.4, ry = -0.95, rp = 0.75, rw = -1.3, rt = 0, ly = 0.95, lp = 0.75, lw = -1.3, lt = 0, roll = 0, leg = 0.8 },
	},
	lunge = {
		{ tw = -0.9, lean = -0.18, ry = -0.35, rp = -1.15, rw = -1.5, rt = 0, ly = -0.2, lp = 1.2, lw = 0, lt = 0, roll = 0, leg = -0.5 },
		{ tw = 0.55, lean = -0.42, ry = -0.35, rp = 1.75, rw = -1.5, rt = 0, ly = 0, lp = -1, lw = 0, lt = 0, roll = 0, leg = 0.95 },
		{ 0.08, 0.1, 0.12 }, -- замер и сразу убрал саблю: щелчок в 0.3 с
	},
	spikes = {
		{ tw = 0, lean = 0.14, ry = 0.35, rp = 2.75, rw = 1.96, rt = 0, ly = -0.35, lp = 2.6, lw = 0, lt = 0, roll = 0, leg = -0.15 },
		{ tw = 0, lean = -0.5, ry = 0.45, rp = 0.95, rw = 3.76, rt = 0, ly = -0.45, lp = 0.95, lw = 0, lt = 0, roll = 0, leg = 0.7 },
		{ 0.08, 0.5, 0.3 },
	},
	-- посох: крутится колесом перед собой и выстреливает пузырями вперёд
	bubbles = {
		{ tw = -0.15, lean = 0.06, ry = -0.35, rp = 1.45, rw = 0, rt = 0, ly = 0.3, lp = 0.7, lw = 0, lt = 0, roll = 0, leg = -0.2, grip = -1.57, spin = 24 },
		{ tw = 0.2, lean = -0.16, ry = -0.1, rp = 1.5, rw = 0, rt = 0, ly = 0.2, lp = 0.9, lw = 0, lt = 0, roll = 0, leg = 0.35, grip = -3.0, spin = 0 },
		{ 0.1, 0.75, 0.3 },
	},
	-- посох поднят над головой, туча бьёт
	cloud = {
		{ tw = 0.1, lean = 0.12, ry = 0.1, rp = 2.75, rw = 0, rt = 0, ly = -0.2, lp = 0.5, lw = 0, lt = 0, roll = 0, leg = -0.1, grip = -2.75, spin = 0 },
		{ tw = 0, lean = 0.05, ry = 0.05, rp = 2.95, rw = 0, rt = 0, ly = -0.3, lp = 0.9, lw = 0, lt = 0, roll = 0, leg = 0.1, grip = -2.95, spin = 0 },
		{ 0.15, 1.65, 0.4 },
	},
	-- раскрутка над головой и удар посохом об землю
	skyfall = {
		{ tw = 0, lean = 0.12, ry = 0, rp = 3.05, rw = 0, rt = 0, ly = 0.3, lp = 1.9, lw = 0, lt = 0, roll = 0, leg = -0.2, grip = 1.57, spin = 26 },
		{ tw = 0, lean = -0.38, ry = 0.25, rp = 0.95, rw = 0, rt = 0, ly = -0.3, lp = 0.8, lw = 0, lt = 0, roll = 0, leg = 0.6, grip = -0.95, spin = 0 },
		{ 0.1, 0.6, 0.35 },
	},
	wail = {
		{ tw = 0.15, lean = 0.1, ry = -0.5, rp = 0.7, rw = 0, rt = 0, ly = 0.15, lp = 2.7, lw = 0, lt = 0, roll = 0, leg = -0.15, up = 1 },
		{ tw = -0.1, lean = -0.2, ry = -0.8, rp = 1.2, rw = 0, rt = 0, ly = 0.1, lp = 2.5, lw = 0, lt = 0, roll = 0, leg = 0.45, up = 1 },
		{ 0.18, 1.45, 0.4 },
	},
}
local CUT, HOLD, SHEATHE = 0.1, 0.16, 0.2 -- взмах, задержка, меч обратно

-- dir: куда бьём, герой на время удара поворачивается туда
function Rig:slash(kind, wind, dir)
	if not self.blades and not self.staff and not self.gardenerOn then
		return self:castSkill()
	end
	self.swing = { kind = kind, wind = wind, t = 0, dir = dir and dir.Magnitude > 0.2 and dir.Unit or nil }
	self:draw(kind)
end

-- текущая поза удара или nil
function Rig:swingPose(dt)
	local w = self.swing
	if not w then
		return nil
	end
	w.t += dt
	local wind, cut = POSES[w.kind][1], POSES[w.kind][2]
	local t = w.t - w.wind
	local a, b, k
	local time = POSES[w.kind][3]
	local CUT, HOLD, SHEATHE = CUT, HOLD, SHEATHE
	if time then
		CUT, HOLD, SHEATHE = time[1], time[2], time[3]
	end
	local pre = POSES[w.kind].pre
	if t < 0 and pre and w.t < pre[2] then
		a, b, k = REST, pre[1], 1 - (1 - w.t / pre[2]) ^ 3
	elseif t < 0 and pre then
		a, b, k = pre[1], wind, 1 - (-t / math.max(0.05, w.wind - pre[2])) ^ 3
	elseif t < 0 then
		a, b, k = REST, wind, 1 - (-t / w.wind) ^ 3
	elseif t < CUT then
		a, b, k = wind, cut, (t / CUT) ^ 1.5
	elseif t < CUT + HOLD then
		a, b, k = cut, cut, 1
	elseif t < CUT + HOLD + SHEATHE then
		a, b, k = cut, REST, (t - CUT - HOLD) / SHEATHE
	else
		self.swing = nil
		self:draw(nil)
		return nil
	end
	local out = {}
	for name, v in a do
		out[name] = v + ((b[name] or 0) - v) * k
	end
	return out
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
	local pose = self:swingPose(dt)
	if pose and self.swing.dir then
		feet = CFrame.lookAt(feet.Position, feet.Position + self.swing.dir)
	end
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
		local root = feet * CF(0, (bob - (pose and pose.crouch or 0) * 0.35) * s, 0)
		local lean = (moving and -0.16 or 0) - hit * 0.22
		local twist = self.side * hit * 0.45
		if pose then
			lean, twist, hit, sw = pose.lean, pose.tw, 0, -pose.leg
		end
		local torso = root * CF(0, 2 * s, 0) * CFrame.Angles(lean, twist, 0) * CF(0, 0.95 * s, 0)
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
		if pose then
			J.armR = torso * CF(1.4 * s, 0.6 * s, 0) * CFrame.Angles(0, pose.ry, 0) * CFrame.Angles(pose.rp, 0, 0)
			J.armL = torso * CF(-1.4 * s, 0.6 * s, 0) * CFrame.Angles(0, pose.ly, 0) * CFrame.Angles(pose.lp, 0, 0)
		end
		J.cape = torso * CF(0, 0.95 * s, 0.62 * s) * CFrame.Angles(0.12 + (moving and (self.blades and 0.3 or 0.6) or 0) + math.sin(ph * 0.7) * 0.06, 0, 0)
		J.pick = J.armR
		if self.gardenerOn then
			-- присел: ноги расставлены шире
			local cr = pose and pose.crouch or 0
			J.legL *= CFrame.Angles(0, 0, -0.3 * cr)
			J.legR *= CFrame.Angles(0, 0, 0.3 * cr)
			local q = pose or REST
			self.kick = math.min(1, self.kick + dt / 0.07)
			local jit = (q.jit or 0) * 0.05
			local shake = jit > 0 and CFrame.Angles(math.sin(ph * 41) * jit, 0, math.cos(ph * 37) * jit) or CF()
			J.sling = J.armL * CF(0, -1.55 * s, 0) * CFrame.Angles(-math.pi / 2 + (q.sg or REST.sg), 0, 0) * shake
			-- резинка: от концов вилки к кожаному кармашку. Натянута: кармашек в правой руке
			local tipL, tipR = (J.sling * CF(-0.41 * s, 1.3 * s, 0)).Position, (J.sling * CF(0.41 * s, 1.3 * s, 0)).Position
			local rest = (J.sling * CF(0, 1.2 * s, 0.3 * s)).Position
			local hand = (J.armR * CF(0, -1.5 * s, 0)).Position
			local pull = (q.pull or 0) * math.sqrt(self.kick)
			local at = rest:Lerp(hand, pull)
			J.pouch = CFrame.lookAt(at, at + (tipL + tipR) / 2 - at)
			for i, tip in { tipL, tipR } do
				local len = math.max(0.05, (at - tip).Magnitude)
				self.bands[i].Size = V(0.09 * s, 0.09 * s, len)
				J[i == 1 and "bandL" or "bandR"] = CFrame.lookAt((tip + at) / 2, at)
			end
			-- резинка светится тем ярче, чем сильнее натянута
			local glow = 0.15 + 0.85 * pull
			for _, b in self.bands do
				b.Color = Color3.fromHex("8A5A20"):Lerp(Color3.fromHex("FFC34D"), glow)
			end
			if self.sprout then
				self.sprout.Size = Vector3.one * 0.26 * s * (1 + 0.12 * math.sin(ph * 1.3))
			end
		end
		if self.staff then
			-- крутим посох вокруг руки, а потом мягко доводим до ближайшего целого оборота
			local q = pose or REST
			if (q.spin or 0) > 0.5 then
				self.spinA += q.spin * dt
			else
				local goal = math.round(self.spinA / (math.pi * 2)) * math.pi * 2
				self.spinA += (goal - self.spinA) * math.min(1, dt * 25)
			end
			J.staff = J.armR * CF(0, -1.5 * s, 0) * CFrame.Angles(0, self.spinA, 0) * CFrame.Angles(q.grip or 0, 0, 0) * CF(0, 0, -0.45 * s)
			J.storm = J.staff * CF(0, 5.72 * s, 0) * CFrame.Angles(0, ph * 2.5, math.sin(ph) * 0.3)
			J.vane = J.staff * CF(0, 6.25 * s, 0) * CFrame.Angles(0, math.sin(ph * 0.31) * 1.3, 0)
		end
		-- фонарь висит на поясе, а в крике плавно переходит в поднятую руку
		local belt = torso * CF(0.62 * s, -0.8 * s, -0.84 * s)
		local up = pose and pose.up or 0
		J.lantern = up > 0 and belt:Lerp(root.Rotation + (J.armL * CF(0, -1.75 * s, 0)).Position, up) or belt
		if self.blades then
			local q = pose or REST
			J.back, J.hip = J.cape, torso
			J.handR = J.armR * CF(0, -1.5 * s, 0) * CFrame.Angles(0, q.rt, 0) * CFrame.Angles(q.rw, 0, 0) * CFrame.Angles(0, 0, q.roll)
			J.handL = J.armL * CF(0, -1.5 * s, 0) * CFrame.Angles(0, q.lt, 0) * CFrame.Angles(q.lw, 0, 0)
		end
	end
	local cfs = self.cfs or {}
	self.cfs = cfs
	for i, joint in self.joints do
		cfs[i] = J[joint] * self.offsets[i]
	end
	return cfs
end

function Rig:destroy()
	self.dead = true
	self.model:Destroy()
end

return Rig
