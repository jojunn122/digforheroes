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

function hairs.none() end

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
		if look.shorts then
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
	-- тело
	add(self, "torso", V(1.95, 1.9, 1), CF(0, 0, 0), top, { shadow = true })
	add(self, "torso", V(2.02, 0.3, 1.07), CF(0, -0.78, 0), acc)
	if look.sleeve then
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
	if look.smile then
		add(self, "head", V(0.9, 0.3, 0.05), CF(0, -0.48, -0.71), "5A2320")
		add(self, "head", V(0.8, 0.17, 0.06), CF(0, -0.44, -0.72), "FFFFFF")
		for _, x in { -1, 1 } do
			add(self, "head", V(0.12, 0.2, 0.05), CF(x * 0.48, -0.36, -0.71) * CFrame.Angles(0, 0, rad(x * -30)), "5A2320")
		end
	else
		add(self, "head", V(0.3, 0.07, 0.05), CF(0, -0.47, -0.71), "7A3B35")
	end
	hairs[look.hair or "none"](self, look.hc, look)
	if look.hat then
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
	if look.pick then
		-- кирка в правой руке, смотрит вперёд
		add(self, "armR", V(0.24, 2.6, 0.24), CF(0, -1.45, -0.75) * CFrame.Angles(rad(90), 0, 0), "7A4A26", { mat = Enum.Material.Wood })
		add(self, "armR", V(0.34, 2.1, 0.42), CF(0, -1.45, -2.0), "FFCF33", { mat = Enum.Material.Metal })
		add(self, "armR", V(0.2, 0.5, 0.3), CF(0, -0.3, -2.0), "FFF2A6", { mat = Enum.Material.Neon })
		add(self, "armR", V(0.2, 0.5, 0.3), CF(0, -2.6, -2.0), "FFF2A6", { mat = Enum.Material.Neon })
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
	self.dead = true
	self.model:Destroy()
end

return Rig
