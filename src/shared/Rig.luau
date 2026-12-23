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

local chainStep -- цепочка точек, сама функция ниже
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

-- меч странника (Tazo): обмотка рукояти с красными ромбами. long: волнистая гарда, иначе овальная гарда и красная кисть.
-- Лезвие смотрит в -Z. steel: рисовать лезвие. Возвращает лезвие { сталь, кончик, светлая кромка } для Rig:glow
local function katana(self, joint, at, len, steel, long)
	local metal = { mat = Enum.Material.Metal }
	local grip = long and 0.95 or 0.7
	add(self, joint, V(0.2, 0.25, grip), at * CF(0, 0, grip / 2 - 0.05), "1C1C22", { mat = Enum.Material.Fabric })
	for k = 0, long and 3 or 2 do
		add(self, joint, V(0.13, 0.04, 0.13), at * CF(0, 0.13, 0.12 + k * 0.22) * CFrame.Angles(0, rad(45), 0), "A8262D")
		add(self, joint, V(0.13, 0.04, 0.13), at * CF(0, -0.13, 0.12 + k * 0.22) * CFrame.Angles(0, rad(45), 0), "A8262D")
	end
	add(self, joint, V(0.24, 0.29, 0.1), at * CF(0, 0, grip - 0.02), "8C8F96", metal)
	if long then
		-- волнистая гарда: восемь лепестков через один шире, по кругу
		add(self, joint, V(0.42, 0.42, 0.07), at * CF(0, 0, -0.08), "2B2A2E", metal)
		for k = 0, 7 do
			local a = k / 8 * math.pi * 2
			local r = k % 2 == 0 and 0.27 or 0.2
			add(self, joint, V(0.2, 0.2, 0.08), at * CF(math.cos(a) * r, math.sin(a) * r, -0.08), k % 2 == 0 and "B89A5A" or "8A7444", { shape = Enum.PartType.Ball, mat = Enum.Material.Metal })
		end
	else
		add(self, joint, V(0.3, 0.42, 0.08), at * CF(0, 0, -0.08), "8A7444", metal)
		-- красная кисть на навершии
		add(self, joint, V(0.12, 0.12, 0.12), at * CF(0, -0.08, grip + 0.06), "C8323A", { shape = Enum.PartType.Ball })
		for k = -1, 1 do
			add(self, joint, V(0.05, 0.46, 0.05), at * CF(k * 0.04, -0.32, grip + 0.08 + math.abs(k) * 0.02) * CFrame.Angles(rad(-14), 0, rad(k * 12)), k == 0 and "E0434B" or "A8262D", { mat = Enum.Material.Fabric })
		end
	end
	add(self, joint, V(0.16, 0.3, 0.12), at * CF(0, 0, -0.16), "C9D3E0", metal)
	if not steel then
		return nil
	end
	return {
		add(self, joint, V(0.09, 0.32, len), at * CF(0, 0, -0.22 - len / 2), "C9D1D9", metal),
		add(self, joint, V(0.09, 0.32, 0.5), at * CF(0, 0, -0.22 - len - 0.25), "C9D1D9", { mat = Enum.Material.Metal, class = "WedgePart" }),
		add(self, joint, V(0.11, 0.07, len * 0.9), at * CF(0, -0.13, -0.22 - len * 0.47), "E8EEF4", metal),
	}
end

-- вещи от торговца
local function tricorn(self)
	-- пиратская треуголка
	local dark, gold = "1E1A22", "FFCF33"
	add(self, "hat", V(2.3, 0.18, 2.1), CF(0, 0.92, 0.05), dark, { shadow = true })
	add(self, "hat", V(1.6, 0.75, 1.5), CF(0, 1.35, 0.05), dark)
	add(self, "hat", V(1.64, 0.14, 1.54), CF(0, 1.05, 0.05), gold, { mat = Enum.Material.Metal })
	for _, a in { 0, 120, 240 } do
		add(self, "hat", V(1.7, 0.55, 0.14), CFrame.Angles(0, rad(a), 0) * CF(0, 1.15, -1.0) * CFrame.Angles(rad(-25), 0, 0), dark)
	end
	add(self, "hat", V(0.4, 0.4, 0.06), CF(0, 1.4, -0.79), "F4F4F4")
end
local function pickaxe(self)
	-- кирка в правой руке, смотрит вперёд
	add(self, "pick", V(0.24, 2.6, 0.24), CF(0, -1.45, -0.75) * CFrame.Angles(rad(90), 0, 0), "7A4A26", { mat = Enum.Material.Wood })
	add(self, "pick", V(0.34, 2.1, 0.42), CF(0, -1.45, -2.0), "FFCF33", { mat = Enum.Material.Metal })
	add(self, "pick", V(0.2, 0.5, 0.3), CF(0, -0.3, -2.0), "FFF2A6", { mat = Enum.Material.Neon })
	add(self, "pick", V(0.2, 0.5, 0.3), CF(0, -2.6, -2.0), "FFF2A6", { mat = Enum.Material.Neon })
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

	if look.titan then
		-- Hodrek: всё тело своё, в Titan.luau
		self:titan(look)
		if look.hat then
			tricorn(self)
		end
		if look.pick then
			pickaxe(self)
		end
		return self
	end

	if look.crew then
		-- тело из 15 частей: локти, колени, своя стойка и удар (Crew.luau). Сетка не готова: те же формы из обычных деталей
		if look.hat then
			tricorn(self)
		end
		if look.pick then
			pickaxe(self)
		end
		self:crew(look)
		return self
	end
	if Rig.meshReady(look) then
		-- герой с готовой сеткой: всё тело из неё (MeshBody.luau). Не готова: собираем из деталей ниже
		self:meshBody(look)
		if look.hat then
			tricorn(self)
		end
		if look.pick then
			pickaxe(self)
		end
		return self
	end

	local skin, top, bot, acc = look.skin, look.top, look.bot, look.acc
	if look.dancer then
		-- у танцора голый торс: top (сливовый) идёт на накидку
		top = skin
	end
	-- ноги
	for _, side in { { "legL", -1 }, { "legR", 1 } } do
		if look.wanderer then
			-- свободные тёмно-серые штаны, поверх них полы индиго-халата с серебряной вышивкой,
			-- обмотки на голенях крест-накрест и тканевые сапоги
			local j, x = side[1], side[2]
			local fabric = { mat = Enum.Material.Fabric }
			add(self, j, V(1.08, 1.15, 1.08), CF(0, -0.55, 0), bot, { shadow = true, mat = Enum.Material.Fabric })
			add(self, j, V(1.12, 0.16, 1.12), CF(0, -1.08, 0), "34373D", fabric)
			-- пола халата: спереди и сбоку, до колена
			add(self, j, V(1.14, 0.95, 0.12), CF(0, -0.45, -0.58), top, fabric)
			add(self, j, V(0.12, 0.95, 1.06), CF(x * 0.58, -0.45, 0.02), top, fabric)
			add(self, j, V(1.16, 0.1, 0.14), CF(0, -0.92, -0.6), "1E2A5E", fabric)
			-- серебряный порыв ветра на поле: изогнутые штрихи
			for k, o in { { -0.22, -0.62, 18 }, { 0.05, -0.7, -10 }, { 0.28, -0.6, -34 } } do
				add(self, j, V(0.34 - k * 0.04, 0.05, 0.04), CF(o[1] * x, o[2], -0.65) * CFrame.Angles(0, 0, rad(o[3] * x)), "C9D3E0", { mat = Enum.Material.Metal })
			end
			add(self, j, V(0.9, 0.62, 0.92), CF(0, -1.45, 0), "D2C6AC", fabric)
			for k, y in { -1.24, -1.42, -1.6 } do
				add(self, j, V(0.95, 0.07, 0.97), CF(0, y, 0) * CFrame.Angles(0, 0, rad((k % 2 * 2 - 1) * 14)), "9C8E72", fabric)
			end
			add(self, j, V(0.96, 0.3, 1.3), CF(0, -1.86, -0.14), "2A2B31", fabric)
			add(self, j, V(0.98, 0.06, 1.32), CF(0, -1.99, -0.14), "17181C")
			add(self, j, V(0.4, 0.24, 0.12), CF(-0.2 * x, -1.84, -0.8), "34363D", fabric)
			continue
		end
		if look.forge then
			-- каменные ноги: базальтовые плиты, в щелях светится лава. Сапоги окованы бронзой
			local j, x = side[1], side[2]
			local stone, bronze = { mat = Enum.Material.Basalt }, { mat = Enum.Material.Metal }
			add(self, j, V(1.06, 1.1, 1.06), CF(0, -0.5, 0), bot, { shadow = true, mat = Enum.Material.Fabric })
			self:vein(j, V(0.98, 0.12, 1.02), CF(0, -1.06, 0))
			add(self, j, V(1.14, 0.6, 1.14), CF(0, -1.4, 0), "2B2322", { shadow = true, mat = Enum.Material.Basalt })
			add(self, j, V(0.8, 0.52, 0.24), CF(0, -1.3, -0.58) * CFrame.Angles(rad(-8), 0, 0), "4A3D39", stone)
			self:vein(j, V(0.08, 0.42, 0.05), CF(x * 0.14, -1.32, -0.71) * CFrame.Angles(rad(-8), 0, rad(x * 24)))
			add(self, j, V(1.16, 0.12, 1.16), CF(0, -1.12, 0), acc, bronze)
			add(self, j, V(1.12, 0.36, 1.46), CF(0, -1.82, -0.16), "2B2322", stone)
			add(self, j, V(1.0, 0.26, 0.3), CF(0, -1.84, -0.88), acc, bronze)
			add(self, j, V(0.6, 0.3, 0.36), CF(x * 0.44, -0.24, 0) * CFrame.Angles(0, 0, rad(x * 14)), "3A302D", stone)
			continue
		end
		if look.dancer then
			-- широкие полосатые штаны, бронзовые поножи-печки: в прорезях видно пламя. Сандалия с ремешком
			local j, x = side[1], side[2]
			local fabric, metal = { mat = Enum.Material.Fabric }, { mat = Enum.Material.Metal }
			add(self, j, V(1.12, 1.2, 1.14), CF(0, -0.55, 0), bot, { shadow = true, mat = Enum.Material.Fabric })
			for k, y in { -0.18, -0.55, -0.92 } do
				add(self, j, V(1.16, 0.12, 1.18), CF(0, y, 0), k == 2 and "6B2A57" or "C8452F", fabric)
			end
			add(self, j, V(1.24, 0.22, 1.24), CF(0, -1.12, 0), bot, fabric)
			add(self, j, V(0.94, 0.6, 0.96), CF(0, -1.5, 0), "A66A2E", { shadow = true, mat = Enum.Material.Metal })
			add(self, j, V(1.02, 0.09, 1.04), CF(0, -1.22, 0), "D29A4A", metal)
			add(self, j, V(1.0, 0.08, 1.02), CF(0, -1.79, 0), "6E421C", metal)
			self.stoves = self.stoves or {}
			for _, y in { -1.38, -1.5, -1.62 } do
				table.insert(self.stoves, add(self, j, V(0.56, 0.055, 0.05), CF(0, y, -0.485), "FF8A2E", { mat = neon }))
			end
			for _, z in { -0.18, 0.18 } do
				table.insert(self.stoves, add(self, j, V(0.05, 0.34, 0.1), CF(x * 0.475, -1.5, z), "FF8A2E", { mat = neon }))
			end
			for _, sx in { -0.36, 0.36 } do
				add(self, j, V(0.1, 0.1, 0.1), CF(sx, -1.3, -0.49), "D29A4A", { shape = Enum.PartType.Ball, mat = Enum.Material.Metal })
			end
			add(self, j, V(0.32, 0.17, 0.17), CF(x * 0.36, -1.22, 0.4) * CFrame.Angles(0, 0, rad(90)), "6E421C", { shape = Enum.PartType.Cylinder, mat = Enum.Material.Metal })
			add(self, j, V(0.8, 0.22, 1.22), CF(0, -1.88, -0.14), skin)
			self.feet = self.feet or {}
			self.feet[x < 0 and "L" or "R"] = add(self, j, V(0.86, 0.08, 1.3), CF(0, -1.97, -0.14), "5A2E1E")
			add(self, j, V(0.84, 0.07, 0.2), CF(0, -1.8, -0.5), "C9963A", fabric)
			continue
		end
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
	if look.wanderer then
		-- запашной халат индиго: левый рукав снят, левое плечо и грудь открыты
		local fabric, silver = { mat = Enum.Material.Fabric }, { mat = Enum.Material.Metal }
		add(self, "torso", V(0.9, 0.95, 0.08), CF(-0.53, 0.5, -0.5), skin)
		add(self, "torso", V(0.42, 0.95, 0.9), CF(-0.79, 0.5, 0.02), skin)
		add(self, "torso", V(0.6, 0.06, 0.05), CF(-0.55, 0.42, -0.55) * CFrame.Angles(0, 0, rad(-6)), "C49A76")
		-- край халата идёт от правого плеча к левому боку, по нему серебряная вышивка
		local lap = CF(-0.1, 0.32, -0.53) * CFrame.Angles(0, 0, rad(-38))
		add(self, "torso", V(0.34, 1.75, 0.08), lap, "1E2A5E", fabric)
		for k = -2, 2 do
			add(self, "torso", V(0.07, 0.22, 0.04), lap * CF(0.02, k * 0.32, -0.05) * CFrame.Angles(0, 0, rad(k % 2 * 50 - 25)), "C9D3E0", silver)
		end
		-- снятый рукав завязан на поясе
		add(self, "torso", V(0.5, 0.36, 1.06), CF(-0.86, -0.42, 0) * CFrame.Angles(0, 0, rad(12)), top, fabric)
		-- широкий тёмно-красный пояс, узел справа
		add(self, "torso", V(2.06, 0.46, 1.1), CF(0, -0.72, 0), acc, fabric)
		add(self, "torso", V(2.08, 0.07, 1.12), CF(0, -0.5, 0), "5E1218", fabric)
		add(self, "torso", V(2.08, 0.07, 1.12), CF(0, -0.94, 0), "5E1218", fabric)
		add(self, "torso", V(0.42, 0.42, 0.3), CF(0.72, -0.72, -0.62), acc, fabric)
		for _, a in { -1, 1 } do
			add(self, "torso", V(0.5, 0.3, 0.24), CF(0.72 + a * 0.36, -0.68, -0.64) * CFrame.Angles(0, 0, rad(a * 28)), "A8262D", fabric)
		end
		-- на спине: серебряный полумесяц в вихре
		local emb = CF(0, 0.25, 0.52)
		for k = 0, 6 do
			local a = rad(-120 + k * 40)
			local r = 0.42 - math.abs(k - 3) * 0.02
			add(self, "torso", V(0.24, 0.15 - math.abs(k - 3) * 0.03, 0.05), emb * CF(math.cos(a) * r, math.sin(a) * r, 0) * CFrame.Angles(0, 0, a + math.pi / 2), "D7E0EA", silver)
		end
		for k = 0, 7 do
			local a = rad(30 + k * 38)
			local r = 0.22 + k * 0.05
			add(self, "torso", V(0.17, 0.05, 0.04), emb * CF(math.cos(a) * r + 0.06, math.sin(a) * r, 0.01) * CFrame.Angles(0, 0, a + math.pi / 2), "6F84A8", silver)
		end
	elseif look.ragged then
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
	elseif look.dancer then
		-- голый торс с узорами углём. Накидка из лоскутов на левое плечо: спереди наискось до бедра, сзади полы (они на цепочке,
		-- двигаются сами в Rig:dancerStep). Широкий золотой кушак с узлом и маской солнца
		local plum, plum2, plum3, coral, ochre = look.top, "8E3B72", "4A1C3C", "B8503F", "C9963A"
		local coal, gold, gold2 = "2B2220", "E2A93B", "B07A22"
		local fabric, metal = { mat = Enum.Material.Fabric }, { mat = Enum.Material.Metal }
		for _, x in { -1, 1 } do
			add(self, "torso", V(0.78, 0.5, 0.06), CF(x * 0.47, 0.38, -0.5), "7C4A2E")
		end
		add(self, "torso", V(0.07, 0.95, 0.05), CF(0, -0.15, -0.51), "7C4A2E")
		-- угольные узоры на правой стороне груди и на животе
		for _, o in { { 0.56, 0.05, 26, 0.6 }, { 0.78, 0.18, -22, 0.45 }, { 0.32, -0.35, 60, 0.5 }, { 0.62, -0.42, -55, 0.36 } } do
			add(self, "torso", V(0.07, o[4], 0.05), CF(o[1], o[2], -0.53) * CFrame.Angles(0, 0, rad(o[3])), coal)
		end
		-- накидка спереди: три лоскута наискось, золотая застёжка на плече, кайма
		for i, o in { { -0.55, 0.55, plum, 0.75 }, { -0.18, 0.05, plum2, 0.66 }, { 0.12, -0.38, coral, 0.5 } } do
			add(self, "torso", V(0.66, o[4], 0.08), CF(o[1], o[2], -0.54) * CFrame.Angles(0, 0, rad(-38)), o[3], fabric)
			if i < 3 then
				add(self, "torso", V(0.05, o[4] * 0.8, 0.09), CF(o[1] + 0.3, o[2] + 0.08, -0.55) * CFrame.Angles(0, 0, rad(-38)), ochre, fabric)
			end
		end
		add(self, "torso", V(1.0, 0.36, 1.2), CF(-0.62, 0.9, 0.02) * CFrame.Angles(0, 0, rad(10)), plum, { shadow = true, mat = Enum.Material.Fabric })
		add(self, "torso", V(0.6, 0.18, 1.24), CF(-0.95, 0.72, 0.02) * CFrame.Angles(0, 0, rad(28)), plum3, fabric)
		add(self, "torso", V(0.3, 0.3, 0.3), CF(-0.3, 0.78, -0.6), gold, { shape = Enum.PartType.Ball, mat = Enum.Material.Metal })
		add(self, "torso", V(0.14, 0.14, 0.14), CF(-0.3, 0.78, -0.76), "FF8A2E", { shape = Enum.PartType.Ball, mat = neon })
		-- кушак: широкая лента, две тёмные полосы, узел на правом боку
		add(self, "torso", V(2.12, 0.5, 1.14), CF(0, -0.74, 0), gold, { mat = Enum.Material.Fabric })
		for _, y in { -0.53, -0.95 } do
			add(self, "torso", V(2.15, 0.07, 1.17), CF(0, y, 0), gold2, fabric)
		end
		add(self, "torso", V(0.44, 0.44, 0.44), CF(0.82, -0.78, -0.42), gold2, { shape = Enum.PartType.Ball, mat = Enum.Material.Fabric })
		-- маска солнца на кушаке: диск, восемь лучей, глаза и улыбка
		local mask = CF(0, -0.74, -0.62)
		add(self, "torso", V(0.08, 0.6, 0.6), mask * CFrame.Angles(0, rad(90), 0), "F2C14E", { shape = Enum.PartType.Cylinder, mat = Enum.Material.Metal })
		for i = 0, 7 do
			local a = i / 8 * math.pi * 2
			add(self, "torso", V(0.11, 0.2, 0.05), mask * CF(math.cos(a) * 0.4, math.sin(a) * 0.4, 0.01) * CFrame.Angles(0, 0, a - math.pi / 2), "FFD86B", metal)
		end
		for _, x in { -0.1, 0.1 } do
			add(self, "torso", V(0.11, 0.045, 0.04), mask * CF(x, 0.06, -0.05) * CFrame.Angles(0, 0, rad(x > 0 and -15 or 15)), "5A2A12")
			add(self, "torso", V(0.07, 0.07, 0.04), mask * CF(x * 1.6, -0.06, -0.045), "E0683A")
		end
		add(self, "torso", V(0.2, 0.045, 0.04), mask * CF(0, -0.12, -0.05), "5A2A12")
	elseif look.skull then
		-- белый ворот, куртка распахнута, видны рёбра
		add(self, "torso", V(2.15, 0.4, 1.25), CF(0, 0.92, 0), "F2F6F7", { mat = Enum.Material.Fabric })
		add(self, "torso", V(0.95, 1.25, 0.06), CF(0, 0.08, -0.5), "0B1418")
		for i = 0, 2 do
			add(self, "torso", V(0.85 - i * 0.12, 0.17, 0.1), CF(0, 0.45 - i * 0.34, -0.54), skin)
		end
	elseif look.forge then
		-- грудь, фартук и пояс: Rig:forger
	elseif look.ragged or look.wanderer or look.tidal then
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
		if look.forge then
			-- правая рука огромная: кулак-наковальня из базальта с лавой в щелях. Левая каменная, с бронзовым наручем
			local j, x = side[1], side[2]
			local stone, bronze = { mat = Enum.Material.Basalt }, { mat = Enum.Material.Metal }
			local big = x > 0 and 1.28 or 1
			add(self, j, V(0.86 * big, 1.0, 0.9 * big), CF(x * 0.04, -0.2, 0), skin, { shadow = true, mat = Enum.Material.Slate })
			self:vein(j, V(0.07, 0.62, 0.05), CF(x * 0.1, -0.2, -0.47 * big) * CFrame.Angles(0, 0, rad(x * 26)))
			self:vein(j, V(0.05, 0.5, 0.08), CF(x * (0.05 + 0.44 * big), -0.3, 0.1) * CFrame.Angles(rad(28), 0, 0))
			self:vein(j, V(0.74 * big, 0.12, 0.78 * big), CF(x * 0.04, -0.74, 0))
			add(self, j, V(0.98 * big, 0.62, 1.0 * big), CF(x * 0.06, -1.08, 0), "2B2322", { shadow = true, mat = Enum.Material.Basalt })
			add(self, j, V(1.04 * big, 0.12, 1.06 * big), CF(x * 0.06, -0.86, 0), acc, bronze)
			add(self, j, V(0.94 * big, 0.56, 0.96 * big), CF(x * 0.06, -1.6, 0), "3A302D", stone)
			for k = -1, 1 do
				add(self, j, V(0.26 * big, 0.3, 0.2), CF(x * 0.06 + k * 0.3 * big, -1.76, -0.46 * big), "4A3D39", stone)
			end
			self:vein(j, V(0.86 * big, 0.07, 0.05), CF(x * 0.06, -1.46, -0.49 * big))
			-- плечо: три острые глыбы и раскалённая щель
			add(self, j, V(1.2 * big, 0.5, 1.2 * big), CF(x * 0.12, 0.36, 0) * CFrame.Angles(0, 0, rad(-x * 14)), "2B2322", { shadow = true, mat = Enum.Material.Basalt })
			self:vein(j, V(1.06 * big, 0.1, 1.08 * big), CF(x * 0.12, 0.08, 0) * CFrame.Angles(0, 0, rad(-x * 14)))
			for k, o in { { 0.1, 0.62, -0.28, 0.7 }, { 0.36, 0.55, 0.12, 0.95 }, { 0.02, 0.6, 0.36, 0.55 } } do
				add(self, j, V(0.4 * big, o[4] * big, 0.42 * big), CF(x * o[1], o[2] + 0.12, o[3]) * CFrame.Angles(rad(o[3] * 40), rad(k * 40), rad(-x * 24)), k == 2 and "4A3D39" or "3A302D", { class = "WedgePart", mat = Enum.Material.Basalt })
			end
			continue
		end
		if look.dancer then
			-- голые руки с узорами углём, три латунных кольца на запястье
			local j, x = side[1], side[2]
			add(self, j, V(0.78, 1.32, 0.8), CF(0, -0.46, 0), skin, { shadow = true })
			add(self, j, V(0.05, 0.5, 0.1), CF(x * 0.39, -0.28, -0.1) * CFrame.Angles(0, 0, rad(x * 12)), "2B2220")
			add(self, j, V(0.05, 0.36, 0.1), CF(x * 0.39, -0.74, 0.14) * CFrame.Angles(0, 0, rad(-x * 16)), "2B2220")
			add(self, j, V(0.56, 0.05, 0.05), CF(0, -0.58, -0.41) * CFrame.Angles(0, 0, rad(20)), "2B2220")
			add(self, j, V(0.4, 0.05, 0.05), CF(0, -0.82, -0.41) * CFrame.Angles(0, 0, rad(-20)), "2B2220")
			for k, y in { -1.08, -1.22, -1.36 } do
				add(self, j, V(0.84, 0.08, 0.86), CF(0, y, 0) * CFrame.Angles(0, 0, rad((k - 2) * 6)), "D8B04A", { mat = Enum.Material.Metal })
			end
			add(self, j, V(0.72, 0.5, 0.75), CF(0, -1.6, 0), skin)
			continue
		end
		if look.wanderer then
			local j, x = side[1], side[2]
			local fabric = { mat = Enum.Material.Fabric }
			if x < 0 then
				-- открытая рука: бинты и потёртый железный наплечник
				add(self, j, V(0.78, 1.25, 0.8), CF(0, -0.42, 0), skin, { shadow = true })
				for k = 0, 4 do
					add(self, j, V(0.84, 0.13, 0.86), CF(0, -0.55 - k * 0.2, 0) * CFrame.Angles(0, 0, rad((k % 2 * 2 - 1) * 9)), k % 2 == 0 and "D9CDB4" or "BBAE92", fabric)
				end
				add(self, j, V(1.02, 0.34, 1.0), CF(-0.04, 0.2, 0) * CFrame.Angles(0, 0, rad(14)), "5C6168", { shadow = true, mat = Enum.Material.Metal })
				add(self, j, V(0.94, 0.26, 0.92), CF(-0.1, -0.06, 0) * CFrame.Angles(0, 0, rad(22)), "6E737A", { mat = Enum.Material.Metal })
				add(self, j, V(1.04, 0.06, 1.02), CF(-0.04, 0.38, 0) * CFrame.Angles(0, 0, rad(14)), "3D4146", { mat = Enum.Material.Metal })
				for _, z in { -0.36, 0.36 } do
					add(self, j, V(0.1, 0.1, 0.1), CF(-0.5, 0.12, z), "A3A8AE", { shape = Enum.PartType.Ball, mat = Enum.Material.Metal })
				end
				add(self, j, V(0.08, 0.3, 0.04), CF(-0.2, 0.18, -0.51) * CFrame.Angles(0, 0, rad(40)), "8A8F96", { mat = Enum.Material.Metal }) -- царапина
				add(self, j, V(0.74, 0.42, 0.76), CF(0, -1.5, 0), skin)
			else
				-- широкий рукав индиго, по краю серебряный порыв ветра
				add(self, j, V(0.92, 1.05, 0.94), CF(0, -0.28, 0), top, { shadow = true, mat = Enum.Material.Fabric })
				add(self, j, V(1.08, 0.55, 1.1), CF(0, -1.02, 0.04), top, fabric)
				add(self, j, V(1.1, 0.1, 1.12), CF(0, -1.27, 0.04), "1E2A5E", fabric)
				for k, o in { { -0.25, -0.98, 20 }, { 0.05, -1.08, -12 }, { 0.3, -0.96, -30 } } do
					add(self, j, V(0.3, 0.05, 0.04), CF(o[1], o[2], -0.56) * CFrame.Angles(0, 0, rad(o[3])), "C9D3E0", { mat = Enum.Material.Metal })
				end
				add(self, j, V(0.68, 0.3, 0.7), CF(0, -1.34, 0), "D9CDB4", fabric)
				add(self, j, V(0.72, 0.36, 0.74), CF(0, -1.55, 0), skin)
			end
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
	for _, x in (look.skull or look.forge) and {} or { -0.34, 0.34 } do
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
	elseif look.forge then
		-- рот закрыт бородой из лавы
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
	if look.dancer then
		self:dancer(look)
	end
	if look.forge then
		self:forger(look)
	end
	if look.tidal then
		self:tidal(look)
	end
	if look.hat and not look.gardener then
		tricorn(self)
	end
	if look.swords and look.wanderer then
		-- длинный меч в лаковых ножнах на левом боку (выхват снизу), короткий заткнут за пояс сзади справа.
		-- Ножны всегда видны, рукояти в ножнах на суставах hip и back прячутся, когда меч в руке
		local lacquer, metal = "1A1F33", { mat = Enum.Material.Metal }
		local hip = CFrame.lookAt(V(-0.78, -0.62, -0.78), V(-1.05, -1.0, 1.2), Vector3.yAxis)
		add(self, "torso", V(0.26, 0.4, 3.0), hip * CF(0, 0, -1.7), lacquer, { shadow = true })
		add(self, "torso", V(0.3, 0.44, 0.16), hip * CF(0, 0, -0.26), "C9D3E0", metal)
		add(self, "torso", V(0.3, 0.44, 0.2), hip * CF(0, 0, -3.15), "C9D3E0", metal)
		add(self, "torso", V(0.08, 0.1, 2.4), hip * CF(0, 0.21, -1.7), "3A4BA8")
		katana(self, "hip", hip, 3, false, true)
		local back = CFrame.lookAt(V(0.7, -0.66, 0.7), V(-0.9, -0.2, 0.9), Vector3.yAxis)
		add(self, "torso", V(0.22, 0.34, 1.75), back * CF(0, 0, -1.1), lacquer)
		add(self, "torso", V(0.26, 0.38, 0.14), back * CF(0, 0, -1.95), "C9D3E0", metal)
		katana(self, "back", back, 1.8, false, false)
		self.blades = { R = katana(self, "handR", CF(0, 0, 0), 3, true, true), L = katana(self, "handL", CF(0, 0, 0), 1.8, true, false) }
		self.wandererOn = true
		self:wanderer(look)
		self:draw(nil)
	elseif look.swords then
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
		pickaxe(self)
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

-- RUKKO: гладко зачёсанные тёмные волосы, длинная коса до пояса с тлеющим кончиком, серьги-кольца, угольные штрихи на щеках.
-- Коса, полы накидки и концы кушака: цепочки точек (self.chains), они тянутся за телом с запозданием
function Rig:dancer(look)
	local hc = look.hc
	local neon = Enum.Material.Neon
	local gold = { mat = Enum.Material.Metal }
	add(self, "head", V(1.56, 0.36, 1.48), CF(0, 0.6, 0.02), hc)
	add(self, "head", V(1.56, 1.0, 0.3), CF(0, 0.12, 0.62), hc)
	add(self, "head", V(1.5, 0.16, 0.32), CF(0, 0.7, -0.58), hc)
	for _, x in { -1, 1 } do
		add(self, "head", V(0.16, 0.62, 1.05), CF(x * 0.76, 0.24, 0.18), hc)
		add(self, "head", V(0.05, 0.24, 0.24), CF(x * 0.79, -0.32, -0.02), "E2A93B", { shape = Enum.PartType.Cylinder, mat = Enum.Material.Metal })
		add(self, "head", V(0.22, 0.05, 0.04), CF(x * 0.5, -0.3, -0.71) * CFrame.Angles(0, 0, rad(x * 10)), "2B2220")
	end
	add(self, "head", V(0.22, 0.3, 0.16), CF(0, -0.18, -0.78), "7A4A2E")
	add(self, "head", V(0.42, 0.3, 0.3), CF(0, 0.05, 0.82), "E2A93B", gold) -- золотое кольцо у основания косы
	-- коса: 6 кусков, у каждого второй слой под углом, чтобы читалось плетение
	local braid = { n = 7, len = 0.5, damp = 0.9, grav = 46, joints = {}, p = {}, o = {} }
	for i = 1, 6 do
		local j = "braid" .. i
		local w = 0.38 - i * 0.025
		braid.joints[i] = j
		add(self, j, V(w, w, 0.54), CF(), hc)
		add(self, j, V(w * 0.8, w * 1.12, 0.36), CF(0, 0, 0.06) * CFrame.Angles(0, 0, rad(45)), "3A2419")
		if i == 3 or i == 5 then
			add(self, j, V(w + 0.08, w + 0.08, 0.1), CF(0, 0, 0.12), "E2A93B", gold)
		end
	end
	-- кончик тлеет, как уголь
	add(self, "braidTip", V(0.3, 0.3, 0.3), CF(), "3A2A22", { shape = Enum.PartType.Ball })
	self.ember = add(self, "braidTip", V(0.24, 0.24, 0.24), CF(0, 0, 0.1), "FF6A1E", { shape = Enum.PartType.Ball, mat = neon })
	-- полы накидки сзади: 3 куска по два лоскута, по краю бахрома
	local cloth = { mat = Enum.Material.Fabric }
	local mantle = { n = 4, len = 0.72, damp = 0.88, grav = 34, joints = {}, p = {}, o = {}, wide = true }
	local patches = { { look.top, "8E3B72" }, { "4A1C3C", "B8503F" }, { "8E3B72", look.top } }
	for i = 1, 3 do
		local j = "mantle" .. i
		mantle.joints[i] = j
		add(self, j, V(0.66, 0.1, 0.8), CF(-0.32, 0, 0), patches[i][1], { shadow = i == 1, mat = Enum.Material.Fabric })
		add(self, j, V(0.62, 0.1, 0.78), CF(0.3, 0, 0.02), patches[i][2], cloth)
		add(self, j, V(0.04, 0.12, 0.7), CF(-0.01, 0, 0), "C9963A", cloth)
	end
	for _, x in { -0.45, -0.15, 0.15, 0.45 } do
		add(self, "mantle3", V(0.12, 0.08, 0.3), CF(x, 0, 0.5), "C9963A", cloth)
	end
	-- два конца кушака на правом боку
	local sashA = { n = 3, len = 0.44, damp = 0.86, grav = 40, joints = { "sashA1", "sashA2" }, p = {}, o = {} }
	local sashB = { n = 3, len = 0.36, damp = 0.86, grav = 40, joints = { "sashB1", "sashB2" }, p = {}, o = {} }
	for _, c in { sashA, sashB } do
		for i, j in c.joints do
			add(self, j, V(0.3, 0.08, c.len + 0.06), CF(), i == 1 and "E2A93B" or "B07A22", cloth)
		end
	end
	add(self, "sashA2", V(0.34, 0.1, 0.12), CF(0, 0, 0.24), "F2C14E", gold)
	self.chains = { braid = braid, mantle = mantle, sashA = sashA, sashB = sashB }
	self.dancerOn, self.heat = true, 0
end

-- светящаяся щель с лавой: горит вместе с self.heat
function Rig:vein(joint, size, at, base)
	self.veins = self.veins or {}
	local p = add(self, joint, size, at, "FF6A1E", { mat = Enum.Material.Neon })
	table.insert(self.veins, { p = p, k = base or 1, ph = #self.veins * 1.7 })
	return p
end

-- BRANNOK, кузнец вулкана. Грудь: горн с решёткой, внутри горит лава. Кожаный фартук с бронзой, корона из базальта,
-- борода из тягучей магмы (три цепочки капель), на спине остывшая плита с трещинами и две дымовые трубы
function Rig:forger(look)
	local neon, ball = Enum.Material.Neon, Enum.PartType.Ball
	local stone, bronze, leather = { mat = Enum.Material.Basalt }, { mat = Enum.Material.Metal }, { mat = Enum.Material.Leather }
	local dark, mid, light, acc = "352B29", "4A3E3A", "5E4F49", look.acc
	-- грудные плиты и горн
	for _, x in { -1, 1 } do
		add(self, "torso", V(0.74, 0.8, 0.3), CF(x * 0.72, 0.48, -0.5) * CFrame.Angles(0, rad(x * -10), rad(x * 6)), mid, { shadow = true, mat = Enum.Material.Basalt })
		add(self, "torso", V(0.46, 0.4, 0.2), CF(x * 0.8, 0.66, -0.64) * CFrame.Angles(0, rad(x * -10), rad(x * -12)), light, stone)
		self:vein("torso", V(0.06, 0.7, 0.05), CF(x * 0.96, 0.02, -0.52) * CFrame.Angles(0, 0, rad(x * 18)))
		self:vein("torso", V(0.05, 0.9, 0.3), CF(x * 0.99, 0.1, 0.1) * CFrame.Angles(rad(20), 0, 0))
	end
	add(self, "torso", V(0.2, 0.92, 0.92), CF(0, 0.02, -0.5) * CFrame.Angles(0, rad(90), 0), acc, { shape = Enum.PartType.Cylinder, mat = Enum.Material.Metal })
	self.furnace = add(self, "torso", V(0.24, 0.72, 0.72), CF(0, 0.02, -0.51) * CFrame.Angles(0, rad(90), 0), "FFB03A", { shape = Enum.PartType.Cylinder, mat = neon })
	for k = -1, 1 do
		add(self, "torso", V(0.07, 0.78 - math.abs(k) * 0.14, 0.08), CF(k * 0.2, 0.02, -0.65), dark, bronze)
	end
	add(self, "torso", V(0.78, 0.07, 0.08), CF(0, 0.02, -0.66), dark, bronze)
	for i = 0, 5 do
		local a = i / 6 * math.pi * 2 + 0.5
		add(self, "torso", V(0.12, 0.12, 0.12), CF(math.cos(a) * 0.42, 0.02 + math.sin(a) * 0.42, -0.61), "D9A24A", { shape = ball, mat = Enum.Material.Metal })
	end
	-- пояс с клещами и фартук
	add(self, "torso", V(2.12, 0.4, 1.16), CF(0, -0.74, 0), "4A2E1E", { shadow = true, mat = Enum.Material.Leather })
	add(self, "torso", V(0.6, 0.5, 0.14), CF(0, -0.74, -0.62), acc, bronze)
	self:vein("torso", V(0.3, 0.22, 0.06), CF(0, -0.74, -0.69))
	add(self, "torso", V(1.36, 1.25, 0.1), CF(0, -1.45, -0.62) * CFrame.Angles(rad(5), 0, 0), "5A3826", leather)
	add(self, "torso", V(1.42, 0.12, 0.13), CF(0, -2.05, -0.67) * CFrame.Angles(rad(5), 0, 0), acc, bronze)
	for k = -1, 1 do
		add(self, "torso", V(0.1, 0.1, 0.1), CF(k * 0.52, -1.02, -0.68), "D9A24A", { shape = ball, mat = Enum.Material.Metal })
	end
	-- прожжённая дыра на фартуке: край тлеет
	self:vein("torso", V(0.34, 0.26, 0.05), CF(0.3, -1.6, -0.69) * CFrame.Angles(rad(5), 0, rad(24)), 0.7)
	add(self, "torso", V(0.24, 0.16, 0.06), CF(0.3, -1.6, -0.7) * CFrame.Angles(rad(5), 0, rad(24)), "1A1210")
	for _, r in { -9, 9 } do
		add(self, "torso", V(0.09, 1.1, 0.09), CF(-1.12, -1.05, 0.1) * CFrame.Angles(rad(r), 0, 0), "6E6A68", bronze)
	end
	-- спина: плита с трещинами и две трубы, из жерла светится
	add(self, "torso", V(1.7, 1.5, 0.36), CF(0, 0.2, 0.62), dark, { shadow = true, mat = Enum.Material.Basalt })
	for _, o in { { -0.3, 0.45, 34, 0.7 }, { 0.12, 0.12, -28, 0.75 }, { -0.12, -0.24, 40, 0.55 }, { 0.5, 0.5, -50, 0.45 } } do
		self:vein("torso", V(0.08, o[4], 0.05), CF(o[1], o[2] + 0.1, 0.81) * CFrame.Angles(0, 0, rad(o[3])))
	end
	for _, x in { -0.5, 0.5 } do
		local at = CF(x, 1.05, 0.72) * CFrame.Angles(rad(18), 0, rad(-x * 24))
		add(self, "torso", V(1.0, 0.44, 0.44), at * CFrame.Angles(0, 0, rad(90)), mid, { shape = Enum.PartType.Cylinder, mat = Enum.Material.Basalt })
		add(self, "torso", V(0.16, 0.56, 0.56), at * CF(0, 0.46, 0) * CFrame.Angles(0, 0, rad(90)), acc, { shape = Enum.PartType.Cylinder, mat = Enum.Material.Metal })
		self:vein("torso", V(0.3, 0.1, 0.3), at * CF(0, 0.52, 0))
	end
	-- лицо: тяжёлый лоб, горящие глаза, нос
	add(self, "head", V(1.56, 0.34, 0.36), CF(0, 0.32, -0.66), dark, stone)
	for _, x in { -1, 1 } do
		add(self, "head", V(0.44, 0.24, 0.06), CF(x * 0.36, 0.06, -0.71), "120B0A")
		self.eyes = self.eyes or {}
		table.insert(self.eyes, add(self, "head", V(0.32, 0.14, 0.07), CF(x * 0.36, 0.05, -0.74) * CFrame.Angles(0, 0, rad(x * 10)), "FFD25A", { mat = neon }))
		add(self, "head", V(0.62, 0.2, 0.2), CF(x * 0.38, 0.26, -0.82) * CFrame.Angles(0, 0, rad(x * 16)), mid, stone)
		self:vein("head", V(0.05, 0.36, 0.05), CF(x * 0.62, -0.16, -0.71) * CFrame.Angles(0, 0, rad(x * -18)))
		add(self, "head", V(0.22, 0.7, 0.9), CF(x * 0.78, -0.02, 0.05), mid, stone)
	end
	add(self, "head", V(0.26, 0.34, 0.24), CF(0, -0.1, -0.78), light, stone)
	-- корона из базальтовых столбов разной высоты, у основания светится лава
	add(self, "head", V(1.6, 0.26, 1.5), CF(0, 0.62, 0), dark, { shadow = true, mat = Enum.Material.Basalt })
	self:vein("head", V(1.5, 0.1, 1.4), CF(0, 0.78, 0))
	for i = 0, 8 do
		local a = i / 9 * math.pi * 2
		local h = ({ 0.95, 0.5, 0.72, 0.42, 0.62, 0.46, 0.7, 0.4, 0.56 })[i + 1]
		add(self, "head", V(0.4, h, 0.4), CFrame.Angles(0, a, 0) * CF(0, 0.74 + h / 2, -0.58) * CFrame.Angles(rad(-9), rad(i * 25), 0), i % 2 == 0 and mid or light, stone)
	end
	-- борода: капли магмы на цепочках. Верх раскалённый, к концу темнеет
	self.beard = {}
	self.chains = {}
	for c, x in { -0.36, 0, 0.36 } do
		local n = c == 2 and 5 or 4
		local ch = { n = n + 1, len = 0.19, damp = 0.84, grav = 30, joints = {}, p = {}, o = {}, x = x }
		for i = 1, n do
			local j = "beard" .. c .. i
			ch.joints[i] = j
			local w = (c == 2 and 0.6 or 0.5) * (1.1 - i * 0.15)
			table.insert(self.beard, { p = add(self, j, V(w, w * 0.8, 0.42), CF(), "FF7A1C", { shape = nil, mat = neon }), f = i / n })
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = self.parts[#self.parts]
			if i % 2 == 0 then
				-- корка на бороде
				add(self, j, V(w * 0.62, w * 0.3, 0.24), CF(0, w * 0.32, 0) * CFrame.Angles(0, rad(i * 40), 0), dark, stone)
			end
		end
		self.chains[c] = ch
	end
	add(self, "head", V(1.2, 0.28, 0.3), CF(0, -0.46, -0.66), "FF8A24", { mat = neon })
	for k = -1, 1 do
		add(self, "head", V(0.34, 0.13, 0.12), CF(k * 0.38, -0.36, -0.8) * CFrame.Angles(0, 0, rad(k * -14)), dark, stone)
	end
	self.dancerOn, self.forgeOn, self.heat = true, true, 0
end
-- лава в щелях, горн, глаза и борода: дышат, а в скиллах разгораются
function Rig:forgeStep(dt, P)
	local s, J, ph = self.scale, self.frames, self.phase
	local goal = math.max(P.heat or 0, self.heatGoal or 0, 0.3)
	self.heat += (goal - self.heat) * math.min(1, dt * 6)
	local cold, warm, hot = Color3.fromHex("8E1E0A"), Color3.fromHex("FF6A1E"), Color3.fromHex("FFE08A")
	local function lava(k)
		return k < 0.5 and cold:Lerp(warm, math.max(0, k) * 2) or warm:Lerp(hot, math.min(1, k * 2 - 1))
	end
	for _, v in self.veins do
		v.p.Color = lava((0.2 + 0.75 * self.heat + 0.16 * math.sin(ph * 1.6 + v.ph)) * v.k)
	end
	self.furnace.Color = lava(0.55 + 0.4 * self.heat + 0.12 * math.sin(ph * 4 + math.sin(ph * 7)))
	for _, e in self.eyes do
		e.Color = lava(0.7 + 0.4 * self.heat)
	end
	for _, b in self.beard do
		b.p.Color = lava(0.92 - b.f * 0.62 + 0.3 * self.heat + 0.08 * math.sin(ph * 3 - b.f * 5))
	end
	local head, torso = J.head, J.torso
	local function front(p)
		local r = torso:PointToObjectSpace(p)
		if r.Z > -0.86 * s and r.Y < 1.0 * s and r.Y > -1.2 * s and math.abs(r.X) < 1.1 * s then
			return torso * V(r.X, r.Y, -0.86 * s)
		end
		return p
	end
	for _, c in self.chains do
		local pts = chainStep(c, (head * CF(c.x * s, -0.52 * s, -0.68 * s)).Position, math.min(dt, 1 / 30), c.len * s, front)
		for i, j in c.joints do
			local a, b = pts[i], pts[i + 1]
			local up = torso.LookVector
			if math.abs((b - a).Unit:Dot(up)) > 0.97 then
				up = torso.UpVector
			end
			J[j] = CFrame.lookAt((a + b) / 2, b, up)
		end
	end
end

-- SELKA, астроном приливов. Фиолетовый плащ со светлой картой звёзд, по подолу яркая волна. Серебряная коса до пояса.
-- За спиной латунная армиллярная сфера: два кольца крутятся, по ним ходят три маленькие луны. На бедре меч-стрелка компаса
function Rig:tidal(look)
	local neon, ball, cyl = Enum.Material.Neon, Enum.PartType.Ball, Enum.PartType.Cylinder
	local cloth, metal = { mat = Enum.Material.Fabric }, { mat = Enum.Material.Metal }
	local violet, orchid, steel, night, deep, silver = "A24BFF", "E27BFF", look.acc, look.top, "1A0D33", look.hc
	self.glows = {}
	local function glow(joint, size, at, color, shape)
		table.insert(self.glows, add(self, joint, size, at, color or violet, { mat = neon, shape = shape }))
	end
	-- высокий ворот с латунным краем и застёжка-полумесяц
	add(self, "torso", V(1.5, 0.5, 1.16), CF(0, 0.98, 0.04), deep, cloth)
	add(self, "torso", V(1.56, 0.08, 1.22), CF(0, 1.22, 0.04), steel, metal)
	for k = 0, 5 do
		local a = rad(200 + k * 28)
		add(self, "torso", V(0.16, 0.09, 0.06), CF(math.cos(a) * 0.2, 0.62 + math.sin(a) * 0.2, -0.56) * CFrame.Angles(0, 0, a + math.pi / 2), orchid, metal)
	end
	glow("torso", V(0.15, 0.15, 0.15), CF(0.03, 0.66, -0.55), nil, ball)
	-- планка плаща, пуговицы и созвездие: точки, соединённые тонкими золотыми линиями
	add(self, "torso", V(0.12, 1.5, 0.06), CF(0, -0.2, -0.52), steel, metal)
	local stars = { V(-0.75, 0.55, 0), V(-0.45, 0.2, 0), V(-0.7, -0.15, 0), V(-0.35, -0.42, 0), V(0.4, 0.4, 0), V(0.72, 0.1, 0), V(0.42, -0.25, 0) }
	for i, p in stars do
		glow("torso", V(0.1, 0.1, 0.07), CF(p.X, p.Y, -0.52) * CFrame.Angles(0, 0, rad(45)), i % 3 == 0 and violet or orchid)
		local q = stars[i + 1]
		if q and i ~= 4 then
			local d = q - p
			add(self, "torso", V(d.Magnitude, 0.025, 0.03), CF((p.X + q.X) / 2, (p.Y + q.Y) / 2, -0.515) * CFrame.Angles(0, 0, math.atan2(d.Y, d.X)), "C08BFF", metal)
		end
	end
	-- пояс: латунная пряжка-циферблат, на ней стрелка
	add(self, "torso", V(2.06, 0.34, 1.12), CF(0, -0.78, 0), deep, { mat = Enum.Material.Leather })
	add(self, "torso", V(0.12, 0.5, 0.5), CF(0, -0.78, -0.58) * CFrame.Angles(0, rad(90), 0), steel, { shape = cyl, mat = Enum.Material.Metal })
	glow("torso", V(0.05, 0.36, 0.05), CF(0, -0.78, -0.66) * CFrame.Angles(0, 0, rad(35)))
	-- наплечники-ракушки: три сиреневые пластины, под ними яркая кромка
	for _, side in { { "armL", -1 }, { "armR", 1 } } do
		local j, x = side[1], side[2]
		for k = 0, 2 do
			add(self, j, V(1.1 - k * 0.12, 0.16, 1.08 - k * 0.1), CF(x * (0.02 + k * 0.06), 0.36 - k * 0.16, 0) * CFrame.Angles(0, 0, rad(-x * (10 + k * 9))), k == 1 and "C7B5EE" or steel, metal)
		end
		glow(j, V(0.92, 0.05, 0.94), CF(x * 0.04, -0.06, 0) * CFrame.Angles(0, 0, rad(-x * 16)))
		-- отворот рукава и перчатка с кольцом
		add(self, j, V(0.94, 0.34, 0.98), CF(0, -0.6, 0), deep, cloth)
		add(self, j, V(0.97, 0.06, 1.01), CF(0, -0.78, 0), steel, metal)
		add(self, j, V(0.94, 0.52, 0.96), CF(0, -1.42, 0), "4A2C82", cloth)
		glow(j, V(0.97, 0.06, 0.99), CF(0, -1.2, 0))
	end
	-- сапоги: яркая волна по голенищу
	for _, j in { "legL", "legR" } do
		add(self, j, V(1.02, 0.12, 1.06), CF(0, -1.18, 0), steel, metal)
		for k = -1, 1 do
			glow(j, V(0.26, 0.06, 0.05), CF(k * 0.26, -1.42 + (k == 0 and 0.06 or 0), -0.5) * CFrame.Angles(0, 0, rad(k * 24)))
		end
		add(self, j, V(1.0, 0.72, 1.02), CF(0, -1.5, 0), "331C5E", cloth)
	end
	-- лицо: латунный монокль-линза на цепочке, серьга-луна
	add(self, "head", V(0.08, 0.5, 0.5), CF(0.34, -0.06, -0.78) * CFrame.Angles(0, rad(90), 0), steel, { shape = cyl, mat = Enum.Material.Metal })
	add(self, "head", V(0.09, 0.4, 0.4), CF(0.34, -0.06, -0.79) * CFrame.Angles(0, rad(90), 0), "D9B8FF", { shape = cyl, mat = Enum.Material.Glass, tr = 0.35 })
	for k = 1, 4 do
		add(self, "head", V(0.05, 0.13, 0.05), CF(0.58 + k * 0.045, -0.12 - k * 0.1, -0.74 + k * 0.1), "C7B5EE", metal)
	end
	glow("head", V(0.18, 0.18, 0.18), CF(-0.82, -0.42, -0.05), orchid, ball)
	-- волосы: гладкие, зачёсаны назад волнами, спереди две пряди и обруч с полумесяцем
	add(self, "head", V(1.62, 0.5, 1.6), CF(0, 0.62, 0.05), silver, { shadow = true })
	add(self, "head", V(1.62, 1.15, 0.45), CF(0, 0.15, 0.64), silver)
	for _, x in { -1, 1 } do
		add(self, "head", V(0.26, 0.9, 1.05), CF(x * 0.74, 0.22, 0.25), silver)
		add(self, "head", V(0.2, 1.0, 0.2), CF(x * 0.7, -0.08, -0.68) * CFrame.Angles(0, 0, rad(x * 7)), "F3EBFF")
		for k = 0, 2 do
			add(self, "head", V(0.62 - k * 0.1, 0.3, 0.6), CF(x * (0.36 - k * 0.05), 0.86 + k * 0.03, -0.45 + k * 0.48) * CFrame.Angles(rad(-14), rad(x * 18), rad(x * -10)), k == 1 and "F3EBFF" or silver, { class = "WedgePart" })
		end
	end
	add(self, "head", V(1.68, 0.1, 1.66), CF(0, 0.46, 0.02), steel, metal)
	for k = 0, 6 do
		local a = rad(180 + k * 30)
		add(self, "head", V(0.17, 0.1, 0.07), CF(math.cos(a) * 0.25, 0.7 + math.sin(a) * 0.25, -0.84) * CFrame.Angles(0, 0, a + math.pi / 2), orchid, metal)
	end
	glow("head", V(0.16, 0.16, 0.16), CF(0, 0.72, -0.84), nil, ball)
	-- армиллярная сфера за спиной: кольцо из дуг, второе наклонено, на ободе деления
	for i = 0, 17 do
		local a = i / 18 * math.pi * 2
		add(self, "ringA", V(0.56, 0.12, 0.14), CFrame.Angles(0, 0, a) * CF(0, 1.5, 0), i % 2 == 0 and steel or "C7B5EE", metal)
		if i % 3 == 0 then
			glow("ringA", V(0.06, 0.26, 0.08), CFrame.Angles(0, 0, a) * CF(0, 1.66, 0))
		end
	end
	for i = 0, 13 do
		local a = i / 14 * math.pi * 2
		add(self, "ringB", V(0.52, 0.08, 0.1), CFrame.Angles(0, 0, a) * CF(0, 1.12, 0), "C7B5EE", metal)
	end
	for i, o in { { 0.42, "E4D6FF" }, { 0.3, violet }, { 0.24, orchid } } do
		add(self, "moon" .. i, V(o[1], o[1], o[1]), CF(), o[2], { shape = ball, mat = neon })
	end
	-- меч-стрелка на левом боку: видны ножны и кольцо-гарда
	local hip = CFrame.lookAt(V(-1.08, -0.62, -0.62), V(-1.3, -1.5, 1.6), Vector3.yAxis)
	add(self, "torso", V(0.2, 0.36, 2.9), hip * CF(0, 0, -1.4), deep, { shadow = true, mat = Enum.Material.Leather })
	for _, z in { -0.1, -1.4, -2.8 } do
		add(self, "torso", V(0.25, 0.42, 0.14), hip * CF(0, 0, z), steel, metal)
	end
	add(self, "torso", V(0.16, 0.18, 0.7), hip * CF(0, 0, 0.42), "4A2C82", cloth)
	add(self, "torso", V(0.1, 0.62, 0.62), hip * CF(0, 0, 0.06) * CFrame.Angles(0, rad(90), 0), "C7B5EE", { shape = cyl, mat = Enum.Material.Metal })
	-- коса и две полы плаща: цепочки с инерцией
	local braid = { n = 7, len = 0.36, damp = 0.88, grav = 36, joints = {}, p = {}, o = {} }
	for i = 1, 6 do
		braid.joints[i] = "selkaB" .. i
		add(self, braid.joints[i], V(0.44 - i * 0.03, 0.4 - i * 0.025, 0.4), CF(), i % 2 == 0 and silver or "F3EBFF")
		if i % 2 == 0 then
			add(self, braid.joints[i], V(0.46 - i * 0.03, 0.42 - i * 0.025, 0.08), CF(0, 0, 0.1), steel, metal)
		end
	end
	glow("selkaB6", V(0.16, 0.16, 0.3), CF(0, 0, -0.28))
	self.chains = { braid = braid }
	for _, side in { { "L", -1 }, { "R", 1 } } do
		local tail = { n = 4, len = 0.56, damp = 0.86, grav = 32, joints = {}, p = {}, o = {}, x = side[2] }
		for i = 1, 3 do
			local j = "selka" .. side[1] .. i
			tail.joints[i] = j
			add(self, j, V(0.98 + i * 0.05, 0.1, 0.62), CF(), night, { shadow = i == 1, mat = Enum.Material.Fabric })
			glow(j, V(0.07, 0.12, 0.07), CF((i * 0.5) % 0.6 - 0.3, 0, 0.1), orchid)
		end
		-- волна по подолу
		for k = -1, 1 do
			glow(tail.joints[3], V(0.32, 0.12, 0.08), CF(k * 0.34, 0, -0.26 - (k == 0 and 0.06 or 0)) * CFrame.Angles(0, rad(k * 22), 0))
		end
		self.chains["tail" .. side[1]] = tail
	end
	self.dancerOn, self.tidalOn, self.heat = true, true, 0
end
function Rig:tidalStep(dt, P)
	local s, J, ph = self.scale, self.frames, self.phase
	local torso = J.torso
	local goal = math.max(P.heat or 0, self.heatGoal or 0, 0.15)
	self.heat += (goal - self.heat) * math.min(1, dt * 6)
	-- кольца крутятся быстрее, когда скилл набирает силу
	self.ringT = (self.ringT or 0) + dt * (0.5 + 5 * self.heat * self.heat)
	local r = self.ringT
	local hub = torso * CF(0, 0.55 * s, 1.0 * s)
	J.ringA = hub * CFrame.Angles(0.12, 0, r)
	J.ringB = hub * CFrame.Angles(0.5 * math.sin(r * 0.7), 0.9 + r * 0.6, -r * 0.8)
	for i = 1, 3 do
		local a = r * (1.5 - i * 0.25) + i * math.pi * 2 / 3
		J["moon" .. i] = hub * CFrame.Angles(0.35 * i, 0.3 * i, 0) * CF(math.cos(a) * (1.5 - i * 0.12) * s, math.sin(a) * (1.5 - i * 0.12) * s, 0)
	end
	local cold, hot = Color3.fromHex("5B1FB8"), Color3.fromHex("EBD4FF")
	-- розоватые детали не меняются, фиолетовые дышат. Какие из них какие, запоминаем один раз
	if not self.breath then
		self.breath = {}
		for i, p in self.glows do
			self.breath[i] = p.Color.R < 0.75
		end
	end
	for i, p in self.glows do
		if self.breath[i] then
			p.Color = cold:Lerp(hot, math.clamp(0.35 + 0.6 * self.heat + 0.12 * math.sin(ph * 2 + i), 0, 1))
		end
	end
	local function behind(z)
		return function(p)
			local q = torso:PointToObjectSpace(p)
			if q.Z < z * s and q.Y > -3.4 * s and q.Y < 1.4 * s and math.abs(q.X) < 1.3 * s then
				return torso * V(q.X, q.Y, z * s)
			end
			return p
		end
	end
	local C = self.chains
	for _, v in {
		{ C.braid, (J.head * CF(0, -0.2 * s, 0.88 * s)).Position, behind(0.66), torso.UpVector },
		{ C.tailL, (torso * CF(-0.52 * s, -0.86 * s, 0.56 * s)).Position, behind(0.56), torso.LookVector },
		{ C.tailR, (torso * CF(0.52 * s, -0.86 * s, 0.56 * s)).Position, behind(0.56), torso.LookVector },
	} do
		local c = v[1]
		local pts = chainStep(c, v[2], math.min(dt, 1 / 30), c.len * s, v[3])
		for i, j in c.joints do
			local a, b = pts[i], pts[i + 1]
			local up = v[4]
			if math.abs((b - a).Unit:Dot(up)) > 0.97 then
				up = torso.UpVector
			end
			J[j] = CFrame.lookAt((a + b) / 2, b, up)
		end
	end
end

-- TAZO: два длинных конца пояса от узла справа и задняя пола халата. Это цепочки точек, как у Rukko:
-- в рывке и выхвате они летят следом за телом и мягко догоняют
function Rig:wanderer(look)
	local cloth = { mat = Enum.Material.Fabric }
	local sashA = { n = 4, len = 0.5, damp = 0.88, grav = 38, joints = { "tazoA1", "tazoA2", "tazoA3" }, p = {}, o = {} }
	local sashB = { n = 4, len = 0.42, damp = 0.88, grav = 38, joints = { "tazoB1", "tazoB2", "tazoB3" }, p = {}, o = {} }
	for _, c in { sashA, sashB } do
		for i, j in c.joints do
			add(self, j, V(0.32 - i * 0.03, 0.08, c.len + 0.08), CF(), i % 2 == 1 and look.acc or "A8262D", cloth)
		end
	end
	add(self, "tazoA3", V(0.36, 0.1, 0.08), CF(0, 0, 0.26), "5E1218", cloth)
	add(self, "tazoB3", V(0.3, 0.1, 0.08), CF(0, 0, 0.22), "5E1218", cloth)
	-- задняя пола халата: широкая, по краю серебряный порыв ветра
	local hem = { n = 4, len = 0.5, damp = 0.86, grav = 34, joints = { "tazoH1", "tazoH2", "tazoH3" }, p = {}, o = {} }
	for i, j in hem.joints do
		add(self, j, V(1.9 - i * 0.06, 0.1, 0.56), CF(), look.top, { shadow = i == 1, mat = Enum.Material.Fabric })
	end
	add(self, "tazoH3", V(1.8, 0.12, 0.1), CF(0, 0, 0.26), "1E2A5E", cloth)
	for k, x in { -0.55, -0.15, 0.3, 0.65 } do
		add(self, "tazoH3", V(0.3, 0.13, 0.05), CF(x, 0, 0.12) * CFrame.Angles(0, rad(k % 2 * 40 - 20), 0), "C9D3E0", { mat = Enum.Material.Metal })
	end
	self.chains = { sashA = sashA, sashB = sashB, hem = hem }
end

-- огонь в поножах: 0 = тлеет, 1 = раскалились. Fx ставит цель, модель плавно доводит
function Rig:setHeat(k)
	self.heatGoal = k
end

-- трещины колосса: бирюзовые, в третьей фазе красные
function Rig:setCracks(color)
	for _, p in self.cracks or {} do
		p.Color = color
	end
end

-- СВОЙ СКИН. bare: тело модели не видно, вместо него обычный персонаж игрока (позу на него переносит client/Avatar).
-- Видны только вещи, без которых скилл не понять: меч в руке, посох, рогатка, фонарь, кирка и шляпа
local GEAR = { handR = true, handL = true, staff = true, storm = true, vane = true, sling = true, pouch = true, bandL = true, bandR = true, lantern = true, pick = true, hat = true, bis = true }
function Rig:setBare()
	self.bare = true
	for i, p in self.parts do
		if not (GEAR[self.joints[i]] or self.gear and self.gear[self.joints[i]]) then
			p.Transparency, p.CastShadow = 1, false
		end
	end
	-- шинель на скине: у него плечи и руки шире, чем у модели
	for _, f in self.fits or {} do
		for _, i in self.at[f] or {} do
			local k = V(1.1, 1.03, 1.12)
			self.parts[i].Size *= k
			self.offsets[i] = CF(self.offsets[i].Position * k) * self.offsets[i].Rotation
		end
	end
end
-- идёт ли сейчас поза: upper = руки и корпус, lower = ноги. Если нет, у скина играет обычная анимация Roblox
function Rig:acting()
	if self.dancing or self.swing or self.riding or (self.fadeOut or 1) < 1 then
		return 1, self.dancing and self.dancing.keys.legs and 1 - (self.walkW or 0) or 1
	end
	if self.jab then
		-- удар рукой не мешает ногам скина бежать, а удар ногой ведёт всё тело
		return 1, self.jab.keys.kick and 1 or 0
	end
	return (self.attack < 1 or self.cast < 1) and 1 or 0, 0
end
-- крупные части тела для силуэтов: у скина это его собственные части
function Rig:body()
	if self.bare then
		return self.realBody and self.realBody() or {}
	end
	if self.crewOn then
		return self:crewBody()
	end
	local out = {}
	for _, p in self.parts do
		if p.CastShadow and p.Transparency < 1 then
			table.insert(out, p)
		end
	end
	return out
end

-- спрятать часть тела, пока вместо неё Fx рисует растянутую
function Rig:hide(joint, on)
	if self.bare and not GEAR[joint] and not (self.gear and self.gear[joint]) then
		if self.onHide then
			self.onHide(joint, on)
		end
		return
	end
	-- у героя с локтями рука это три сустава
	for _, one in self.crewOn and Rig.LIMB[joint] or { joint } do
		for i, p in self.parts do
			if self.joints[i] == one then
				p.Transparency = on and 1 or 0
			end
		end
	end
end

-- достать мечи: nil = оба в ножнах, "crescent" = длинный, "cross" = оба, "wail" = сабля остаётся в ножнах
function Rig:draw(kind)
	if self.crewOn then
		return self:equip(kind)
	end
	if self.wandererOn then
		-- длинный в правой руке в обоих скиллах, короткий в левой только в кресте. Рукоять в ножнах прячется, когда меч в руке
		self:hide("handR", not kind)
		self:hide("hip", kind ~= nil)
		self:hide("handL", kind ~= "cross")
		self:hide("back", kind == "cross")
		self.drawn = kind
		return
	end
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
	-- выхват снизу: низко присел, правая рука на рукояти у левого бедра, левая держит ножны.
	-- Рывок клинка с поворотом корпуса слева направо, меч по инерции чуть уходит дальше и мягко возвращается в ножны
	crescent = {
		{ tw = 0.55, lean = 0.34, ry = 1.3, rp = 1.0, rw = -0.4, rt = 0, ly = 0.4, lp = 0.5, lw = -0.4, lt = 0, roll = 1.57, leg = -0.55, crouch = 1 },
		{ tw = -0.8, lean = -0.12, ry = -0.45, rp = 1.5, rw = -1.45, rt = 0, ly = 0.55, lp = -0.5, lw = -0.4, lt = 0, roll = 1.57, leg = 0.65, crouch = 0.45 },
		{ 0.08, 0.26, 0.45, soft = true },
		pre = { { tw = 0.4, lean = 0.3, ry = 1.25, rp = 0.95, rw = -0.3, rt = 0, ly = 0.35, lp = 0.45, lw = -0.4, lt = 0, roll = 0, leg = -0.5, crouch = 0.9 }, 0.18 },
	},
	cross = {
		{ tw = 0, lean = -0.12, ry = 0.75, rp = 1.35, rw = 0, rt = 0.75, ly = -0.75, lp = 1.35, lw = 0, lt = -0.75, roll = 0, leg = -0.3, crouch = 0.3 },
		{ tw = 0, lean = -0.4, ry = -0.95, rp = 0.75, rw = -1.3, rt = 0, ly = 0.95, lp = 0.75, lw = -1.3, lt = 0, roll = 0, leg = 0.8, crouch = 0.5 },
		{ 0.08, 0.3, 0.45, soft = true },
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
	if self.crewOn then
		return self:dance(kind, wind, dir)
	end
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
	if time and time.soft then
		-- мягкие переходы: замах плавно разгоняется и тормозит, удар резко начинается и гаснет по инерции,
		-- меч немного уходит дальше позы удара, возврат в стойку тоже плавный
		local function ss(x)
			x = math.clamp(x, 0, 1)
			return x * x * (3 - 2 * x)
		end
		if t < 0 and pre and w.t < pre[2] then
			a, b, k = REST, pre[1], ss(w.t / pre[2])
		elseif t < 0 and pre then
			a, b, k = pre[1], wind, ss((w.t - pre[2]) / math.max(0.05, w.wind - pre[2]))
		elseif t < 0 then
			a, b, k = REST, wind, ss(w.t / math.max(0.05, w.wind))
		elseif t < CUT then
			a, b, k = wind, cut, 1 - (1 - t / CUT) ^ 3
		elseif t < CUT + HOLD then
			a, b, k = wind, cut, 1 + 0.08 * math.sin((t - CUT) / HOLD * math.pi)
		elseif t < CUT + HOLD + SHEATHE then
			a, b, k = cut, REST, ss((t - CUT - HOLD) / SHEATHE)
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
	if self.crewOn then
		self:jabStart()
	end
end

function Rig:castSkill()
	self.cast = 0
end

-------------------------------------------------------------------------------
-- ТАНЕЦ RUKKO. Поза = числа: y (подъём), z (вперёд), flip (сальто, + = назад), yaw (вращение), roll (колесо),
-- eL/eR (сгиб локтя), kL/kR (сгиб колена): видны на скине игрока и у Hodrek, у остальных моделей руки и ноги цельные.
-- iL/iR (только Hodrek): рука крутится вокруг себя, согнутый локоть уходит внутрь.
-- lean (наклон вперёд), tw (поворот торса), head (кивок), lL/lR (нога вперёд), sL/sR (нога в сторону),
-- aL/aR (рука вперёд, 3.14 = вверх), oL/oR (рука в сторону), heat (жар поножей 0..1).
-- Ключевые кадры соединяет плавная кривая: в каждом кадре скорость общая для соседних отрезков, на концах ноль
local PI, TAU = math.pi, math.pi * 2
local DFIELDS = { "y", "z", "flip", "yaw", "roll", "lean", "tw", "head", "lL", "lR", "sL", "sR", "aL", "aR", "oL", "oR", "heat", "eL", "eR", "kL", "kR", "iL", "iR", "fL", "fR", "hL", "hR", "xL", "xR", "wpL", "wyL", "wrL", "wpR", "wyR", "wrR", "up", "pull", "jit", "gog", "out" }
local DSTAND = { aL = 0.2, aR = 0.15, oL = 0.38, oR = 0.42, sL = 0.12, sR = 0.12 }
local function K(t, pose)
	local out = table.clone(DSTAND)
	for k, v in pose do
		out[k] = v
	end
	return { t, out }
end
local Shapes = require(script.Parent.SkillShapes)
local S0 = Shapes -- короче в длинных позах
-- w: замах, e: когда торнадо раскрывается цветком (только cyclone)
local DANCES = {
	-- присел, поножи разгорелись, прыжок, сальто назад, нога рисует колесо и пяткой в землю
	bonfire = function(w)
		local hit = w + Shapes.FlipUp + Shapes.FlipDown
		local up = w + Shapes.FlipUp
		return {
			K(0, {}),
			K(w * 0.8, { y = -0.6, lean = 0.7, head = -0.25, tw = -0.3, aL = -1.2, aR = -1.35, oL = 0.45, oR = 0.45, lL = 0.45, lR = -0.35, sL = 0.3, sR = 0.3, heat = 1 }),
			K(w + 0.06, { y = 1.3, flip = 0.5, lean = -0.1, aL = 2.7, aR = 2.7, oL = 0.25, oR = 0.25, lL = -0.15, lR = -0.15, heat = 1 }),
			K(w + Shapes.FlipUp * 0.55, { y = 4.7, flip = PI, aL = 1.3, aR = 1.3, oL = 0.6, oR = 0.6, lL = 1.9, lR = 1.7, heat = 1 }),
			K(up, { y = 4.3, flip = TAU - 0.35, lR = 2.5, lL = -0.1, aL = 0.6, aR = -0.4, oL = 1.0, oR = 0.9, heat = 1 }),
			K(hit, { y = 0.05, flip = TAU - 0.45, lean = 0.35, lR = 0.95, lL = -0.55, aL = -0.9, aR = -0.9, oL = 0.9, oR = 0.9, sL = 0.25, heat = 1 }),
			-- приземлился на колено, кулак в землю, замер, медленно встал
			K(hit + 0.12, { y = -0.6, flip = TAU, lean = 0.75, head = -0.3, tw = 0.25, lR = 1.2, lL = -0.95, sL = 0.2, sR = 0.2, aR = 1.0, oR = 0.15, aL = -1.4, oL = 1.0, heat = 1 }),
			K(hit + 0.55, { y = -0.58, flip = TAU, lean = 0.66, head = -0.1, tw = 0.2, lR = 1.15, lL = -0.9, sL = 0.2, sR = 0.2, aR = 0.95, oR = 0.15, aL = -1.2, oL = 1.0, heat = 0.9 }),
			K(hit + 1.05, { y = 0, flip = TAU, lean = -0.08, head = 0.1, aL = -0.3, aR = -0.3, oL = 0.75, oR = 0.75, heat = 0.5 }),
			K(hit + 1.4, { flip = TAU, heat = 0.4 }),
		}
	end,
	-- колесо, встал на руки, ноги раскручиваются, в конце резко в стороны и мягко на ноги
	cyclone = function(w, e)
		local t0, t1 = w + 0.15, e - 0.08
		local revs = math.max(3, math.floor((t1 - t0) * 3.6 + 0.5))
		local keys = {
			K(0, {}),
			K(w * 0.35, { roll = -0.9, y = 0.35, oL = 1.5, oR = 1.5, sL = 0.5, sR = 0.5, lean = 0.1 }),
			K(w * 0.75, { roll = -2.3, y = 1.1, oL = 2.8, oR = 2.8, sL = 0.75, sR = 0.75, heat = 0.6 }),
			K(t0, { roll = -PI, y = 1.35, oL = PI - 0.2, oR = PI - 0.2, sL = 0.95, sR = 0.95, aL = 0, aR = 0, heat = 0.9 }),
		}
		-- скорость растёт плавно: угол как степень времени, кадры часто, поэтому без рывков на стыке кругов
		for i = 1, 6 do
			local f = i / 6
			table.insert(keys, K(t0 + (t1 - t0) * f, { roll = -PI, y = 1.35 + 0.08 * math.sin(i * 1.7), yaw = TAU * revs * f ^ 1.5, oL = PI - 0.2, oR = PI - 0.2,
				sL = 0.95 + 0.3 * f, sR = 0.95 + 0.3 * f, lL = 0.25 * math.sin(i * 2.1), lR = -0.25 * math.sin(i * 2.1), aL = 0, aR = 0, heat = 1 }))
		end
		table.insert(keys, K(e, { roll = -PI, y = 1.3, yaw = TAU * revs + 1.2, oL = PI - 0.3, oR = PI - 0.3, sL = 1.6, sR = 1.6, aL = 0, aR = 0, heat = 1 }))
		table.insert(keys, K(e + 0.28, { roll = -1.6 * PI, y = 1.0, yaw = TAU * revs + 2.6, oL = 2.0, oR = 2.0, sL = 0.8, sR = 0.8, heat = 0.8 }))
		table.insert(keys, K(e + 0.55, { roll = -TAU, y = -0.2, yaw = TAU * (revs + 1), lean = 0.25, oL = 0.8, oR = 0.8, sL = 0.3, sR = 0.3, heat = 0.6 }))
		-- поклон танцора: руки в стороны, грудь вперёд
		table.insert(keys, K(e + 0.85, { roll = -TAU, yaw = TAU * (revs + 1), lean = -0.16, head = 0.12, aL = 0.3, aR = 0.3, oL = 1.35, oR = 1.35, sL = 0.2, sR = 0.2, heat = 0.7 }))
		table.insert(keys, K(e + 1.3, { roll = -TAU, yaw = TAU * (revs + 1), heat = 0.4 }))
		return keys
	end,
	-- взлёт на столбе огня, три удара ногами в воздухе: с разворота, с сальто, двумя сразу. Потом плавно вниз
	suns = function(w)
		local L1 = w + Shapes.SunGo
		local L2, L3 = L1 + Shapes.SunGap, L1 + 2 * Shapes.SunGap
		local H = Shapes.Hover - 0.5
		return {
			K(0, {}),
			K(w * 0.4, { y = -0.45, lean = 0.35, aL = -0.6, aR = -0.6, oL = 0.4, oR = 0.4, heat = 1 }),
			K(w, { y = H - 0.8, lean = -0.05, aL = 0.5, aR = 0.5, oL = 1.3, oR = 1.3, lL = 0.25, lR = -0.25, heat = 1 }),
			K(L1 - 0.16, { y = H, yaw = -1.0, lR = -0.5, lL = 0.3, oL = 1.4, oR = 1.1, heat = 1 }),
			K(L1, { y = H + 0.2, yaw = TAU - 0.3, lR = 1.7, sR = 0.9, lean = -0.25, oL = 1.5, oR = 0.8, heat = 1 }),
			K(L1 + 0.22, { y = H, yaw = TAU, lR = 0.3, sR = 0.2, oL = 1.2, oR = 1.2, heat = 1 }),
			K(L2 - 0.2, { y = H + 0.3, yaw = TAU, lL = 0.6, lR = 0.6, heat = 1 }),
			K(L2 - 0.1, { y = H + 0.6, yaw = TAU, flip = -PI, lL = 1.7, lR = 1.7, aL = 1.0, aR = 1.0, heat = 1 }),
			K(L2, { y = H + 0.3, yaw = TAU, flip = -TAU + 0.55, lR = 2.1, lL = 0.2, aL = -0.5, aR = -0.5, oL = 1, oR = 1, heat = 1 }),
			K(L2 + 0.22, { y = H, yaw = TAU, flip = -TAU, lR = 0.3, lL = 0.1, heat = 1 }),
			K(L3 - 0.2, { y = H + 0.8, yaw = TAU, flip = -TAU, lL = 1.5, lR = 1.5, lean = 0.3, aL = 2.5, aR = 2.5, oL = 0.4, oR = 0.4, heat = 1 }),
			K(L3, { y = H, yaw = TAU, flip = -TAU, lL = -0.15, lR = -0.15, sL = 0.15, sR = 0.15, lean = -0.15, aL = -0.7, aR = -0.7, oL = 1.0, oR = 1.0, heat = 1 }),
			K(L3 + 0.3, { y = H + 0.35, yaw = TAU, flip = -TAU, lean = -0.22, head = 0.15, lL = 0.35, lR = -0.25, oL = 1.5, oR = 1.5, heat = 1 }),
			K(L3 + 0.6, { y = H + 0.3, yaw = TAU, flip = -TAU, lean = -0.2, head = 0.12, lL = 0.35, lR = -0.25, oL = 1.45, oR = 1.45, heat = 1 }),
			K(L3 + 1.15, { y = -0.5, yaw = TAU, flip = -TAU, lean = 0.55, head = -0.15, lR = 0.9, lL = -0.7, aR = 0.8, oR = 0.2, aL = -1.1, oL = 0.9, heat = 0.8 }),
			K(L3 + 1.5, { y = -0.4, yaw = TAU, flip = -TAU, lean = 0.4, lR = 0.75, lL = -0.55, aR = 0.6, aL = -0.9, oL = 0.8, heat = 0.6 }),
			K(L3 + 1.95, { yaw = TAU, flip = -TAU, heat = 0.4 }),
		}
	end,
}

-- BRANNOK. slag: зачерпнул магму снизу и швырнул. crawl: осел и растёкся (само таяние: Rig.melt), потом вырвался из лужи.
-- rain: двумя руками выталкивает куски вверх. forge: присел, взлетел, завис с молотом за спиной и рухнул с размаха
function DANCES.slag(w)
	return {
		K(0, {}),
		K(w * 0.45, { y = -0.5, lean = 0.5, tw = -0.55, aR = -0.7, oR = 0.5, aL = 0.9, oL = 0.4, lL = 0.45, lR = -0.4, sL = 0.25, sR = 0.25, heat = 0.9 }),
		K(w * 0.82, { y = -0.25, lean = -0.18, tw = -0.8, aR = -1.35, oR = 0.75, aL = 1.5, oL = 0.25, lL = 0.6, lR = -0.45, sR = 0.2, heat = 1 }),
		K(w, { y = -0.2, z = -0.4, lean = 0.5, tw = 0.65, aR = 1.65, oR = 0.05, aL = -0.7, oL = 0.7, lL = 0.75, lR = -0.6, heat = 1 }),
		K(w + 0.16, { y = -0.35, z = -0.5, lean = 0.68, tw = 0.85, aR = 1.2, oR = -0.15, aL = -0.95, oL = 0.7, lL = 0.8, lR = -0.65, heat = 1 }),
		K(w + 0.5, { y = -0.2, z = -0.2, lean = 0.4, tw = 0.45, aR = 0.8, aL = -0.4, lL = 0.45, lR = -0.35, heat = 0.7 }),
		K(w + 0.85, {}),
	}
end
-- e: когда вырывается из лужи
function DANCES.crawl(w, e)
	return {
		K(0, {}),
		K(w * 0.6, { y = -0.3, lean = 0.5, aL = 0.9, aR = 0.9, oL = 0.7, oR = 0.7, sL = 0.35, sR = 0.35, heat = 1 }),
		K(w + 0.1, { y = -0.6, lean = 1.1, head = -0.3, aL = 1.4, aR = 1.4, oL = 1.0, oR = 1.0, sL = 0.6, sR = 0.6, heat = 1 }),
		K(e - 0.08, { y = -0.6, lean = 0.9, aL = -0.6, aR = -0.6, oL = 0.4, oR = 0.4, heat = 1 }),
		K(e + 0.14, { y = 2.2, lean = -0.28, head = 0.2, aL = 2.4, aR = 3.0, oL = 0.7, oR = 0.35, lL = 0.5, lR = -0.15, heat = 1 }),
		K(e + 0.42, { y = -0.5, lean = 0.5, aL = -0.6, aR = 0.9, oL = 0.9, oR = 0.4, lL = 0.6, lR = -0.5, sL = 0.25, sR = 0.25, heat = 1 }),
		K(e + 0.9, { heat = 0.5 }),
	}
end
function DANCES.rain(w)
	local keys = {
		K(0, {}),
		K(w * 0.6, { y = -0.55, lean = 0.75, head = -0.2, aL = -0.5, aR = -0.5, oL = 0.6, oR = 0.6, sL = 0.3, sR = 0.3, lL = 0.2, lR = -0.2, heat = 1 }),
	}
	-- по очереди то левой, то правой: каждый толчок отправляет кусок
	for i = 0, 11 do
		local up = i % 2 == 0
		table.insert(keys, K(w + i * Shapes.LobGap, { y = 0.12, lean = -0.22, head = 0.3, tw = up and 0.28 or -0.28, aR = up and 3.0 or 2.0, aL = up and 2.0 or 3.0, oL = 0.3, oR = 0.3, sL = 0.25, sR = 0.25, heat = 1 }))
	end
	local t = w + 11 * Shapes.LobGap
	table.insert(keys, K(t + 0.35, { y = 0.1, lean = -0.3, head = 0.35, aL = 2.7, aR = 2.7, oL = 0.8, oR = 0.8, sL = 0.25, sR = 0.25, heat = 1 }))
	-- рывок вниз: куски падают
	table.insert(keys, K(t + 0.7, { y = -0.4, lean = 0.55, aL = 0.5, aR = 0.5, oL = 0.5, oR = 0.5, sL = 0.3, sR = 0.3, heat = 1 }))
	table.insert(keys, K(t + 1.3, { heat = 0.5 }))
	return keys
end
function DANCES.forge(w)
	local H = 12
	return {
		K(0, {}),
		K(w * 0.2, { y = -0.6, lean = 0.75, head = -0.3, aL = -0.7, aR = -0.7, oL = 0.6, oR = 0.6, sL = 0.35, sR = 0.35, lL = 0.2, lR = -0.2, heat = 0.8 }),
		K(w * 0.3, { y = -0.5, lean = 0.2, head = -0.25, aL = 0.4, aR = 1.5, oL = 0.5, oR = 0.35, sL = 0.35, sR = 0.35, heat = 1 }),
		K(w * 0.42, { y = 1.5, lean = -0.12, head = 0.15, aL = 0.3, aR = 2.7, oL = 0.8, oR = 0.2, lL = 0.15, lR = -0.15, heat = 1 }),
		K(w * 0.62, { y = H, lean = -0.2, head = 0.05, aL = 1.4, aR = 3.05, oL = 0.7, oR = 0.15, lL = 0.45, lR = -0.35, heat = 1 }),
		K(w * 0.78, { y = H + 0.7, lean = -0.4, head = -0.1, tw = -0.3, aL = 2.6, aR = 3.5, oL = 0.15, oR = 0.15, lL = 0.7, lR = -0.7, heat = 1 }),
		K(w * 0.89, { y = H + 1, z = -0.6, lean = -0.55, head = -0.2, tw = -0.35, aL = 3.1, aR = 3.8, oL = 0.1, oR = 0.15, lL = 0.95, lR = -0.95, heat = 1 }),
		K(w, { y = -0.2, z = -3.2, lean = 0.95, head = -0.35, tw = 0.25, aL = 1.2, aR = 1.35, oL = 0.15, oR = 0.05, lL = 0.95, lR = -0.7, sL = 0.25, sR = 0.25, heat = 1 }),
		K(w + 0.5, { y = -0.5, z = -3.2, lean = 0.88, head = -0.3, tw = 0.2, aL = 1.1, aR = 1.25, oL = 0.15, oR = 0.05, lL = 0.95, lR = -0.7, sL = 0.25, sR = 0.25, heat = 1 }),
		-- медленно выпрямился, расправил плечи
		K(w + 1.05, { y = 0, z = -2.6, lean = -0.12, head = -0.05, aL = 0.25, aR = 0.5, oL = 0.55, oR = 0.5, sL = 0.25, sR = 0.25, heat = 1 }),
		K(w + 1.9, { y = 0, z = -1.6, lean = -0.08, aL = 0.2, aR = 0.35, oL = 0.5, oR = 0.45, sL = 0.2, sR = 0.2, heat = 0.8 }),
		K(w + 2.5, {}),
	}
end

-- SELKA. needles: рука назад, заряд толчками, кулак в землю, потом ладонь ведёт камни вверх, сжимает и роняет иглы
function DANCES.needles(w)
	local keys = { K(0, {}), K(w * 0.16, { y = -0.3, lean = 0.12, tw = -0.6, aR = -0.7, oR = 0.75, eR = 1.2, aL = 1.0, oL = 0.35, eL = 0.5, lL = 0.4, lR = -0.4, sL = 0.2, sR = 0.25, heat = 0.6 }) }
	-- три толчка: с каждым кулак уходит дальше назад, тело проседает
	for i = 1, 3 do
		local f = i / 3
		table.insert(keys, K(w * (0.2 + 0.2 * i), { y = -0.34 - 0.1 * f, lean = -0.08 - 0.12 * f, tw = -0.7 - 0.25 * f, head = 0.05, aR = -1.0 - 0.5 * f, oR = 0.8, eR = 1.3 + 0.3 * f, aL = 1.2 + 0.25 * f, oL = 0.3, eL = 0.3, lL = 0.5 + 0.1 * f, lR = -0.45, sL = 0.25, sR = 0.3, heat = 0.7 + 0.3 * f }))
	end
	for _, k in {
		K(w * 0.93, { y = 0.9, z = -0.5, lean = -0.3, tw = -0.5, head = -0.1, aR = 2.9, oR = 0.25, eR = 0.8, aL = 1.5, oL = 0.5, lL = 0.9, lR = -0.2, kL = 1.2, kR = 0.8, heat = 1 }),
		K(w, { y = -0.6, z = -1.1, lean = 0.95, tw = 0.5, head = -0.35, aR = 0.95, oR = 0.05, aL = -1.0, oL = 0.8, lL = 1.0, lR = -0.75, sL = 0.2, sR = 0.25, heat = 1 }),
		K(w + 0.2, { y = -0.6, z = -1.1, lean = 1.0, tw = 0.5, head = -0.3, aR = 0.9, oR = 0.05, aL = -1.1, oL = 0.85, lL = 1.0, lR = -0.75, sL = 0.2, sR = 0.25, heat = 1 }),
		-- ладонь вверх: камни поднимаются за ней
		K(w + S0.LiftUp, { y = -0.15, z = -0.7, lean = -0.12, head = 0.2, aR = 2.5, oR = 0.35, eR = 0.25, aL = 0.4, oL = 0.7, eL = 0.4, lL = 0.45, lR = -0.4, sL = 0.2, sR = 0.2, heat = 1 }),
		-- сжал кулак
		K(w + S0.LiftUp + S0.Crush, { y = -0.25, z = -0.7, lean = -0.05, head = 0.15, tw = -0.2, aR = 2.1, oR = 0.2, eR = 1.3, aL = 0.2, oL = 0.6, eL = 0.8, lL = 0.45, lR = -0.4, sL = 0.2, sR = 0.2, heat = 1 }),
		K(w + S0.NeedleAt - 0.12, { y = 0.05, z = -0.7, lean = -0.22, head = 0.2, aR = 3.05, oR = 0.2, eR = 0.1, aL = 0.2, oL = 0.7, lL = 0.35, lR = -0.35, heat = 1 }),
		-- рука вниз: иглы бьют в землю
		K(w + S0.NeedleAt + 0.05, { y = -0.45, z = -0.8, lean = 0.5, head = -0.15, tw = 0.35, aR = 0.75, oR = 0.15, aL = -0.7, oL = 0.7, lL = 0.7, lR = -0.6, sL = 0.2, sR = 0.2, heat = 1 }),
		K(w + S0.NeedleAt + 0.85, { y = -0.4, z = -0.8, lean = 0.42, head = -0.1, tw = 0.3, aR = 0.65, oR = 0.2, aL = -0.6, oL = 0.65, lL = 0.65, lR = -0.55, sL = 0.2, sR = 0.2, heat = 0.9 }),
		K(w + S0.NeedleAt + 1.35, { heat = 0.4 }),
	} do
		table.insert(keys, k)
	end
	return keys
end
-- shoal: тянет камни к себе, поднимает глыбу над головой и швыряет
function DANCES.shoal(w)
	local a, b = w + S0.ShoalHold, w + S0.ShoalHold + S0.ShoalFly
	return {
		K(0, {}),
		K(w * 0.75, { y = -0.2, lean = 0.3, tw = 0.35, aR = 1.6, oR = 0.05, aL = 0.5, oL = 0.6, eL = 0.7, lL = 0.45, lR = -0.35, sL = 0.2, sR = 0.2, heat = 0.7 }),
		-- рывок на себя
		K(w + 0.14, { y = -0.35, z = 0.3, lean = -0.28, tw = -0.55, head = 0.05, aR = 1.0, oR = 0.65, eR = 1.7, aL = 1.3, oL = 0.3, lL = 0.6, lR = -0.4, sL = 0.25, sR = 0.25, heat = 1 }),
		K(w + 0.4, { y = -0.25, z = 0.3, lean = -0.2, tw = -0.4, head = 0.2, aR = 2.6, oR = 0.3, eR = 0.35, aL = 1.6, oL = 0.4, lL = 0.5, lR = -0.4, sL = 0.25, sR = 0.25, heat = 1 }),
		K(a - 0.12, { y = -0.4, z = 0.5, lean = -0.42, tw = -0.6, head = 0.15, aR = 3.4, oR = 0.35, eR = 0.3, aL = 1.7, oL = 0.35, lL = 0.75, lR = -0.45, sL = 0.25, sR = 0.25, heat = 1 }),
		K(a + 0.04, { y = -0.2, z = -0.7, lean = 0.6, tw = 0.6, head = -0.1, aR = 1.5, oR = 0.0, aL = -0.7, oL = 0.7, lL = 0.85, lR = -0.6, sL = 0.2, sR = 0.2, heat = 1 }),
		K(b, { y = -0.45, z = -0.9, lean = 0.75, tw = 0.75, head = -0.2, aR = 0.9, oR = -0.1, aL = -0.9, oL = 0.75, lL = 0.9, lR = -0.65, sL = 0.2, sR = 0.2, heat = 1 }),
		K(b + 0.4, { y = -0.3, z = -0.7, lean = 0.5, tw = 0.5, aR = 0.7, aL = -0.6, oL = 0.6, lL = 0.65, lR = -0.5, heat = 0.7 }),
		K(b + 0.85, {}),
	}
end
-- skerry: ладони тянут скалу вверх. Дальше стойка на скале (Rig.riding), падение отдельной позой skerrydrop
function DANCES.skerry(w)
	return {
		K(0, {}),
		K(w * 0.7, { y = -0.6, lean = 0.45, head = -0.1, aL = 0.25, aR = 0.25, oL = 0.5, oR = 0.5, eL = 0.2, eR = 0.2, sL = 0.35, sR = 0.35, heat = 0.8 }),
		K(w + 0.12, { y = -0.5, lean = 0.2, aL = 0.9, aR = 0.9, oL = 0.6, oR = 0.6, eL = 1.0, eR = 1.0, sL = 0.35, sR = 0.35, heat = 1 }),
		K(w + 0.5, { y = -0.15, lean = -0.15, head = 0.15, aL = 1.9, aR = 1.9, oL = 0.75, oR = 0.75, eL = 0.5, eR = 0.5, sL = 0.3, sR = 0.3, heat = 1 }),
		K(w + 0.95, { y = -0.22, lean = 0.12, tw = -0.55, aL = 0.75, oL = 0.85, aR = -0.45, oR = 0.75, lL = 0.32, lR = -0.32, sL = 0.3, sR = 0.3, eL = 0.4, eR = 0.35, heat = 0.7 }),
	}
end
function DANCES.skerrydrop(w)
	return {
		K(0, { y = -0.1, lean = -0.1, aL = 2.6, aR = 2.6, oL = 0.5, oR = 0.5, sL = 0.3, sR = 0.3, heat = 1 }),
		K(w, { y = -0.6, lean = 0.8, head = -0.3, tw = 0.2, aR = 0.95, oR = 0.1, aL = -1.0, oL = 0.8, lL = 0.95, lR = -0.7, sL = 0.25, sR = 0.25, heat = 1 }),
		K(w + 0.45, { y = -0.6, lean = 0.75, head = -0.2, tw = 0.2, aR = 0.9, oR = 0.1, aL = -0.9, oL = 0.8, lL = 0.95, lR = -0.7, sL = 0.25, sR = 0.25, heat = 1 }),
		K(w + 0.95, { heat = 0.5 }),
	}
end
-- moonfall: четыре уверенных шага вперёд, рука вверх, из света выходит меч, выпад с разрезом, меч в ножны,
-- разворот и четыре шага назад. Луна падает у него за спиной, он не оборачивается
function DANCES.moonfall(w)
	local STEP, keys = 1.35, { K(0, {}) }
	table.insert(keys, K(w * 0.5, { lean = -0.06, head = -0.28, aL = 0.05, aR = 0.05, oL = 0.2, oR = 0.2, heat = 0.6 }))
	for k = 1, 4 do
		local t, left = w + (k - 1) * S0.MoonStep, k % 2 == 1
		local z = -STEP * k
		-- нога поднята
		local up = { y = 0.1, z = z + STEP * 0.55, lean = -0.04, head = -0.12, tw = left and 0.12 or -0.12, oL = 0.2, oR = 0.2, heat = 0.8 }
		up[left and "lL" or "lR"], up[left and "kL" or "kR"] = 1.05, 1.25
		up[left and "lR" or "lL"] = -0.12
		up[left and "aR" or "aL"], up[left and "aL" or "aR"] = 0.55, -0.45
		up[left and "eR" or "eL"] = 0.5
		table.insert(keys, K(t - 0.2, up))
		-- удар ногой: тело чуть проседает и замирает
		local down = { y = -0.16, z = z, lean = 0.06, head = -0.1, tw = left and 0.16 or -0.16, oL = 0.26, oR = 0.26, heat = 1 }
		down[left and "lL" or "lR"], down[left and "lR" or "lL"] = 0.42, -0.42
		down[left and "aR" or "aL"], down[left and "aL" or "aR"] = 0.4, -0.35
		table.insert(keys, K(t, down))
		local rest = table.clone(down)
		rest.y, rest.lean = -0.08, 0
		table.insert(keys, K(t + 0.2, rest))
	end
	local z = -STEP * 4
	local cut, sheath = w + S0.MoonCut, w + S0.MoonSheath
	for _, k in {
		-- рука медленно вверх, ладонь раскрыта
		K(w + S0.MoonDraw - 0.2, { y = 0.05, z = z, lean = -0.12, head = 0.32, aR = 3.0, oR = 0.14, aL = -0.15, oL = 0.4, sL = 0.12, sR = 0.12, heat = 1 }),
		K(w + S0.MoonDraw + 0.12, { y = 0.08, z = z, lean = -0.14, head = 0.3, aR = 3.1, oR = 0.1, aL = -0.2, oL = 0.45, sL = 0.12, sR = 0.12, heat = 1 }),
		-- замах через плечо, выпад на камеру
		K(cut - 0.3, { y = -0.5, z = z + 0.5, lean = -0.2, tw = -1.0, head = 0, aR = 2.5, oR = 0.9, eR = 0.9, aL = 1.3, oL = 0.2, lL = 0.6, lR = -0.55, sL = 0.25, sR = 0.3, heat = 1 }),
		K(cut - 0.1, { y = -0.5, z = z + 0.6, lean = -0.24, tw = -1.15, head = 0, aR = 2.7, oR = 1.0, eR = 1.0, aL = 1.4, oL = 0.2, lL = 0.65, lR = -0.6, sL = 0.25, sR = 0.3, heat = 1 }),
		K(cut + 0.03, { y = -0.5, z = z - 2.6, lean = 0.55, tw = 1.0, head = -0.2, aR = 1.1, oR = -0.5, aL = -0.9, oL = 0.9, lL = 1.0, lR = -0.85, sL = 0.15, sR = 0.2, heat = 1 }),
		K(cut + 0.5, { y = -0.52, z = z - 2.7, lean = 0.5, tw = 1.12, head = -0.2, aR = 1.0, oR = -0.6, aL = -0.95, oL = 0.95, lL = 1.0, lR = -0.85, sL = 0.15, sR = 0.2, heat = 1 }),
		-- выпрямился, меч уходит к левому бедру
		K(sheath - 0.2, { y = -0.05, z = z - 2.2, lean = 0.05, tw = 0.45, head = -0.3, aR = 1.0, oR = -0.55, eR = 0.9, aL = 0.35, oL = 0.25, eL = 0.6, lL = 0.2, lR = -0.2, heat = 1 }),
		K(sheath, { y = -0.08, z = z - 2.2, lean = 0.1, tw = 0.6, head = -0.35, aR = 0.65, oR = -0.6, eR = 0.9, aL = 0.4, oL = 0.2, eL = 0.7, lL = 0.15, lR = -0.15, heat = 1 }),
		K(sheath + 0.2, { y = 0, z = z - 2.2, yaw = PI * 0.45, tw = 0.2, head = -0.2, aR = 0.2, oR = 0.15, aL = 0.1, oL = 0.2, lL = 0.2, lR = -0.2, heat = 0.9 }),
	} do
		table.insert(keys, k)
	end
	-- обратно: лицом от удара, шаг ровный
	local z0 = z - 2.2
	local BACK = -z0 / 4
	for k = 1, 4 do
		local t, left = w + S0.MoonBack + (k - 1) * S0.MoonBackStep, k % 2 == 1
		local up = { y = 0.06, z = z0 + BACK * (k - 0.45), yaw = PI, lean = 0.02, head = -0.12, tw = left and 0.08 or -0.08, oL = 0.18, oR = 0.18, heat = 0.8 }
		up[left and "lL" or "lR"], up[left and "kL" or "kR"] = 0.75, 0.8
		up[left and "lR" or "lL"] = -0.25
		up[left and "aR" or "aL"], up[left and "aL" or "aR"] = 0.4, -0.35
		table.insert(keys, K(t - 0.2, up))
		local down = { y = -0.07, z = z0 + BACK * k, yaw = PI, lean = 0.03, head = -0.12, tw = left and 0.12 or -0.12, oL = 0.2, oR = 0.2, heat = 0.8 }
		down[left and "lL" or "lR"], down[left and "lR" or "lL"] = 0.42, -0.42
		down[left and "aR" or "aL"], down[left and "aL" or "aR"] = 0.35, -0.3
		table.insert(keys, K(t, down))
	end
	local hit = w + S0.MoonHit
	-- волна от луны толкает в спину: качнулся, но не обернулся
	table.insert(keys, K(hit + 0.2, { y = -0.16, yaw = PI, lean = 0.26, head = -0.2, aL = 0.35, aR = 0.3, oL = 0.45, oR = 0.45, lL = 0.35, lR = -0.35, sL = 0.12, sR = 0.12, heat = 1 }))
	table.insert(keys, K(hit + 0.9, { y = 0, yaw = PI, lean = -0.05, head = -0.1, aL = 0.05, aR = 0.1, oL = 0.25, oR = 0.25, heat = 0.8 }))
	table.insert(keys, K(hit + 1.9, { yaw = PI, lean = -0.05, head = 0.05, oL = 0.22, oR = 0.22, heat = 0.6 }))
	table.insert(keys, K(hit + 2.3, { yaw = TAU, heat = 0.4 }))
	return keys
end

-- kind: bonfire | cyclone | suns | slag | crawl | rain | forge | needles | shoal | skerry | skerrydrop | moonfall | airbreak | maelstrom | tremor | tsunami, wind: замах, dir: куда смотреть, e: см. DANCES
function Rig:dance(kind, wind, dir, e)
	local make = DANCES[kind]
	if not make or not self.dancerOn then
		return self:castSkill()
	end
	local keys = make(wind, e)
	self.dancing = { keys = keys, t = 0, stop = keys[#keys][1], dir = dir and dir.Magnitude > 0.2 and Vector3.new(dir.X, 0, dir.Z).Unit or nil }
end

-- поза в момент t
local function sample(keys, t)
	local n = #keys
	if t <= keys[1][1] then
		return keys[1][2]
	elseif t >= keys[n][1] then
		return keys[n][2]
	end
	local i = 1
	while keys[i + 1][1] < t do
		i += 1
	end
	local k0, k1, k2, k3 = keys[i - 1], keys[i], keys[i + 1], keys[i + 2]
	local t1, t2 = k1[1], k2[1]
	local h = t2 - t1
	local u = (t - t1) / h
	local u2, u3 = u * u, u * u * u
	local a, b, c, d = 2 * u3 - 3 * u2 + 1, u3 - 2 * u2 + u, -2 * u3 + 3 * u2, u3 - u2
	local out = {}
	for _, f in DFIELDS do
		local v1, v2 = k1[2][f] or 0, k2[2][f] or 0
		local m1 = k0 and ((v2 - (k0[2][f] or 0)) / (t2 - k0[1])) or 0
		local m2 = k3 and (((k3[2][f] or 0) - v1) / (k3[1] - t1)) or 0
		out[f] = a * v1 + b * h * m1 + c * v2 + d * h * m2
	end
	return out
end

local function mix(p, q, k)
	if k <= 0 then
		return p
	elseif k >= 1 then
		return q
	end
	local out = {}
	for _, f in DFIELDS do
		local a, b = p[f] or 0, q[f] or 0
		out[f] = a + (b - a) * k
	end
	return out
end

-- цепочка точек за anchor: инерция, тяжесть, длина звена. keep(p): не пускает внутрь тела
function chainStep(c, anchor, dt, len, keep)
	local pts, old = c.p, c.o
	if not pts[1] or (pts[1] - anchor).Magnitude > 25 then
		for i = 1, c.n do
			pts[i] = anchor - V(0, len * (i - 1), 0)
			old[i] = pts[i]
		end
	end
	pts[1], old[1] = anchor, anchor
	if dt <= 0 then
		return pts
	end
	local g = V(0, -c.grav * len * dt * dt, 0)
	for i = 2, c.n do
		local p = pts[i]
		local v = (p - old[i]) * c.damp
		old[i] = p
		pts[i] = p + v + g
	end
	for _ = 1, 2 do
		for i = 2, c.n do
			local d = pts[i] - pts[i - 1]
			local m = d.Magnitude
			if m > 1e-4 then
				pts[i] = pts[i - 1] + d * (len / m)
			end
			if keep then
				pts[i] = keep(pts[i])
			end
		end
	end
	return pts
end

-- поза танцора: стойка, шаг, удар по блоку и танец скилла плавно перетекают друг в друга
function Rig:dancerStep(dt, feet, speed)
	local s, J, ph = self.scale, self.frames, self.phase
	local moving = speed > 0.5
	self.walkW = (self.walkW or 0) + ((moving and 1 or 0) - (self.walkW or 0)) * math.min(1, dt * 8)
	local sw = math.sin(ph)
	-- танцующая стойка: качается с ноги на ногу, руки ведут
	local idle = {
		y = 0.05 * math.sin(ph * 2) - 0.05, tw = 0.16 * sw, roll = 0.05 * sw, lean = 0.04, head = -0.05 * sw,
		aL = 0.35 + 0.12 * math.sin(ph + 1), aR = -0.2 + 0.12 * sw, oL = 0.45, oR = 0.55 + 0.1 * math.sin(ph * 2),
		lL = 0.12 * sw, lR = -0.12 * sw, sL = 0.14, sR = 0.14,
	}
	if self.forgeOn then
		-- тяжёлая стойка: ноги широко, кулаки внизу, грудь медленно дышит
		idle = { y = 0.03 * math.sin(ph) - 0.06, lean = 0.1 + 0.03 * math.sin(ph), head = -0.05, aL = 0.15, aR = 0.1, oL = 0.3, oR = 0.24, sL = 0.16, sR = 0.16, tw = 0.04 * math.sin(ph * 0.5) }
	end
	if self.tidalOn then
		-- спокойная стойка: спина прямая, одна рука за спиной, чуть парит на вдохе. На скале ноги шире и колени мягкие
		idle = { y = 0.05 * math.sin(ph) + 0.02, lean = -0.05, head = 0.02 * math.sin(ph * 0.7), aL = -0.35, oL = 0.16, aR = 0.12 + 0.05 * math.sin(ph), oR = 0.24, sL = 0.08, sR = 0.08, tw = 0.05 * math.sin(ph * 0.5) }
	end
	if self.titanOn then
		idle = self:titanIdle(ph)
	elseif self.crewOn then
		idle = self:crewIdle(ph)
	end
	if self.riding then
		local r = 0.06 * math.sin(ph * 1.4)
		idle = { y = -0.22 + 0.06 * math.sin(ph * 1.1), lean = 0.12 + r * 0.5, tw = -0.55, roll = r, head = -0.05, aL = 0.75 + r, oL = 0.85, aR = -0.45 - r, oR = 0.75, lL = 0.32, lR = -0.32, sL = 0.3, sR = 0.3, eL = 0.4, eR = 0.35, heat = 0.7 }
	end
	local walk = { y = math.abs(math.cos(ph)) * 0.18, lean = 0.16, lL = sw * 0.8, lR = -sw * 0.8, aL = -sw * 0.75, aR = sw * 0.75, oL = 0.15, oR = 0.15, tw = 0.1 * sw }
	if self.titanOn then
		walk = self:titanWalk(ph, sw)
	elseif self.crewOn then
		walk = self:crewWalk(ph, sw)
	end
	-- на скале ноги стоят, едет сама скала
	local base = mix(idle, walk, self.riding and 0 or self.walkW)
	-- удар по блоку: рука вперёд, поворот плеч
	local hit = self.crewOn and 0 or math.sin(self.attack * math.pi)
	local cast = self.cast < 1 and math.sin(self.cast * math.pi) or 0
	if self.crewOn then
		base = self:crewJab(dt, base)
	end
	if hit > 0 or cast > 0 then
		base = table.clone(base)
		base.tw += self.side * hit * 0.45
		base.lean += hit * 0.22
		if self.titanOn then
			-- правая занята бисенто: блоки бьёт левым кулаком
			base.tw -= (1 + self.side) * hit * 0.45
			base.aL += hit * 1.6
			base.eL *= 1 - hit
			base.oL *= 1 - hit
		elseif self.side > 0 then
			base.aR += hit * 1.9
		else
			base.aL += hit * 1.9
		end
		base.aL += cast * 2.7
		base.aR += cast * 2.7
	end
	local d = self.dancing
	local P = base
	if d then
		d.t += dt
		local q = sample(d.keys, d.t)
		self.lastDance = q
		P = mix(base, q, math.min(1, d.t / 0.12))
		if d.keys.legs and not self.riding then
			-- руки заняты, а ноги свободны: герой ходит (Maelstrom Crown)
			P = table.clone(P)
			for _, f in { "lL", "lR", "sL", "sR", "kL", "kR", "y" } do
				P[f] = (P[f] or 0) + ((walk[f] or 0) - (P[f] or 0)) * self.walkW
			end
		end
		if d.dir then
			feet = CFrame.lookAt(feet.Position, feet.Position + d.dir)
			self.danceDir = d.dir
		end
		-- free: с этого времени позу можно прервать шагом
		if d.t >= d.stop or d.keys.free and d.t > d.keys.free and speed > 4 then
			self.dancing, self.fadeOut = nil, 0
		end
	elseif self.lastDance and (self.fadeOut or 1) < 1 then
		-- после танца плавно возвращаемся в стойку (углы в кадрах кратны полному обороту: тот же вид)
		self.fadeOut += dt / 0.25
		local last = table.clone(self.lastDance)
		for _, f in { "flip", "yaw", "roll" } do
			last[f] = ((last[f] or 0) + PI) % TAU - PI
		end
		P = mix(last, base, self.fadeOut)
		if self.danceDir then
			local k = math.clamp(self.fadeOut, 0, 1)
			local dir = feet.LookVector:Lerp(self.danceDir, 1 - k)
			if dir.Magnitude > 0.1 then
				feet = CFrame.lookAt(feet.Position, feet.Position + dir)
			end
		end
	end
	local h = 2 * s
	local root = feet * CF(0, math.max(P.y or 0, -0.6) * s + h, (P.z or 0) * s) * CFrame.Angles(0, P.yaw or 0, 0) * CFrame.Angles(P.flip or 0, 0, 0) * CFrame.Angles(0, 0, P.roll or 0) * CF(0, -h, 0)
	local torso = root * CF(0, 2 * s, 0) * CFrame.Angles(-(P.lean or 0), P.tw or 0, 0) * CF(0, 0.95 * s, 0)
	J.root, J.torso = root, torso
	J.head = torso * CF(0, 1.65 * s, 0) * CFrame.Angles((P.head or 0) + (P.lean or 0) * 0.4, -(P.tw or 0) * 0.4, 0)
	J.legL = root * CF(-0.5 * s, 2 * s, 0) * CFrame.Angles(P.lL or 0, 0, -(P.sL or 0))
	J.legR = root * CF(0.5 * s, 2 * s, 0) * CFrame.Angles(P.lR or 0, 0, P.sR or 0)
	-- wide, high: плечи шире и выше обычных (у скина игрока они обычные)
	local arm, up = (1.4 + (not self.bare and self.wide or 0)) * s, (0.6 + (not self.bare and self.high or 0)) * s
	J.armL = torso * CF(-arm, up, 0) * CFrame.Angles(P.aL or 0, 0, -(P.oL or 0))
	J.armR = torso * CF(arm, up, 0) * CFrame.Angles(P.aR or 0, 0, P.oR or 0)
	J.cape, J.pick = torso, J.armR
	J.bend = P
	if self.forgeOn then
		self:forgeStep(dt, P)
		return root, torso
	elseif self.tidalOn then
		self:tidalStep(dt, P)
		return root, torso
	elseif self.titanOn then
		self:titanStep(dt, P)
		return root, torso
	elseif self.crewOn then
		self:crewStep(dt, P)
		return root, torso
	end
	-- жар поножей: из танца или от Fx, плавно, с мерцанием
	local goal = math.max(P.heat or 0, self.heatGoal or 0, 0.18)
	self.heat += (goal - self.heat) * math.min(1, dt * 6)
	local fl = 0.85 + 0.15 * math.sin(ph * 13 + math.sin(ph * 7))
	local hot = Color3.fromHex("6E2A10"):Lerp(Color3.fromHex("FFC24A"), math.clamp(self.heat * fl, 0, 1))
	for _, p in self.stoves do
		p.Color = hot
	end
	self.ember.Color = Color3.fromHex("C2183F"):Lerp(Color3.fromHex("FFB347"), 0.5 + 0.5 * math.sin(ph * 5 + math.sin(ph * 3)))
	-- коса, полы накидки и концы кушака
	local function behind(z)
		return function(p)
			local r = torso:PointToObjectSpace(p)
			if r.Z < z * s and r.Y > -2.6 * s and r.Y < 1.4 * s and math.abs(r.X) < 1.2 * s then
				return torso * V(r.X, r.Y, z * s)
			end
			return p
		end
	end
	local function outside(x)
		return function(p)
			local r = torso:PointToObjectSpace(p)
			if r.X < x * s and r.Y < -0.6 * s then
				return torso * V(x * s, r.Y, r.Z)
			end
			return p
		end
	end
	local C = self.chains
	local list = {
		{ C.braid, (J.head * CF(0, 0.05 * s, 0.9 * s)).Position, behind(0.62), torso.UpVector },
		{ C.mantle, (torso * CF(-0.3 * s, 0.88 * s, 0.64 * s)).Position, behind(0.62), torso.LookVector },
		{ C.sashA, (torso * CF(1.04 * s, -0.86 * s, -0.3 * s)).Position, outside(1.04), torso.RightVector },
		{ C.sashB, (torso * CF(0.98 * s, -0.9 * s, -0.52 * s)).Position, outside(0.98), torso.RightVector },
	}
	local step = math.min(dt, 1 / 30)
	for _, v in list do
		local c = v[1]
		local pts = chainStep(c, v[2], step, c.len * s, v[3])
		for i, j in c.joints do
			local a, b = pts[i], pts[i + 1]
			local up = v[4]
			if math.abs((b - a).Unit:Dot(up)) > 0.97 then
				up = torso.LookVector
			end
			J[j] = CFrame.lookAt((a + b) / 2, b, up)
		end
		if c == C.braid then
			local a, b = pts[#pts - 1], pts[#pts]
			J.braidTip = CFrame.lookAt(b, b + (b - a), torso.UpVector)
		end
	end
	return root, torso
end

-- TAZO: меч выходит из ножен только в момент удара, ноги в приседе расставлены, пояс и пола халата летят следом
function Rig:wandererStep(dt, root, torso, pose)
	local s, J = self.scale, self.frames
	local w = self.swing
	-- выхват снизу: пока рука на рукояти, меч ещё в ножнах. После удара он возвращается в ножны чуть раньше конца позы
	if w and w.kind == "crescent" then
		local inHand = w.t >= w.wind - 0.02 and w.t < w.wind + 0.08 + 0.26 + 0.45 * 0.8
		if inHand ~= self.inHand then
			self.inHand = inHand
			self:hide("handR", not inHand)
			self:hide("hip", inHand)
		end
	elseif self.inHand ~= nil then
		self.inHand = nil
		self:draw(self.drawn)
	end
	local cr = pose and pose.crouch or 0
	J.legL *= CFrame.Angles(-0.25 * cr, 0, -0.28 * cr)
	J.legR *= CFrame.Angles(0.35 * cr, 0, 0.28 * cr)
	J.hip, J.back = torso, torso
	-- концы пояса держатся снаружи правого бока, пола халата позади ног
	local function outside(x)
		return function(p)
			local r = torso:PointToObjectSpace(p)
			if r.X < x * s and r.Y < -0.5 * s and r.Y > -3.2 * s and math.abs(r.Z) < 0.8 * s then
				return torso * V(x * s, r.Y, r.Z)
			end
			return p
		end
	end
	local function behind(z)
		return function(p)
			local r = torso:PointToObjectSpace(p)
			if r.Z < z * s and r.Y > -3.4 * s then
				return torso * V(r.X, r.Y, z * s)
			end
			return p
		end
	end
	local C = self.chains
	local list = {
		{ C.sashA, (torso * CF(1.0 * s, -0.8 * s, -0.5 * s)).Position, outside(1.05), torso.RightVector },
		{ C.sashB, (torso * CF(0.95 * s, -0.86 * s, -0.7 * s)).Position, outside(1.0), torso.RightVector },
		{ C.hem, (torso * CF(0, -0.95 * s, 0.56 * s)).Position, behind(0.56), torso.LookVector },
	}
	local step = math.min(dt, 1 / 30)
	for _, v in list do
		local c = v[1]
		local pts = chainStep(c, v[2], step, c.len * s, v[3])
		for i, j in c.joints do
			local a, b = pts[i], pts[i + 1]
			local up = v[4]
			if math.abs((b - a).Unit:Dot(up)) > 0.97 then
				up = torso.UpVector
			end
			J[j] = CFrame.lookAt((a + b) / 2, b, up)
		end
	end
end

-- feet: CFrame точки между ступнями, лицо смотрит в LookVector
-- lift: на сколько героя подняла скала (Drifting Skerry). У живого игрока поднят сам персонаж, поэтому там lift нет
function Rig:step(dt, feet, speed)
	local s = self.scale
	if self.lift then
		feet += V(0, self.lift, 0)
	end
	self.feetAt, self.feetNow = feet.Position, feet
	self.attack = math.min(1, self.attack + dt / 0.24)
	self.cast = math.min(1, self.cast + dt / 0.6)
	self.phase += dt * (speed > 0.5 and 4 + speed * 0.42 / math.sqrt(s) or 2)
	local J = self.frames
	local pose = self:swingPose(dt)
	if self.wandererOn then
		-- Tazo поворачивается к цели плавно, а не скачком
		local goal = pose and self.swing.dir and CFrame.lookAt(feet.Position, feet.Position + self.swing.dir) or feet
		self.face = self.face and self.face:Lerp(goal.Rotation, math.min(1, dt * 22)) or goal.Rotation
		feet = CF(feet.Position) * self.face
	elseif pose and self.swing.dir then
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
		if self.dancerOn then
			root, torso = self:dancerStep(dt, feet, speed)
		else
			J.bend = nil
		end
		-- скин стоит или идёт сам: вещи держатся за его настоящие руки и голову
		if self.follow and not self.crewOn and self:acting() == 0 then
			self.follow(J)
			torso, J.pick = J.torso, J.armR
		end
		-- у новых героев макушка ниже, треуголка садится на волосы
		J.hat = self.crewOn and self.G.head * CF(0, self.bare and 0 or -0.3 * s, 0) or J.head
		if self.titanOn then
			self:bisStep(dt)
		end
		if self.follows then
			self:followStep(dt)
		end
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
		if self.staff and not self.crewOn then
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
		if not self.crewOn then
			local belt = torso * CF(0.62 * s, -0.8 * s, -0.84 * s)
			local up = pose and pose.up or 0
			J.lantern = up > 0 and belt:Lerp(root.Rotation + (J.armL * CF(0, -1.75 * s, 0)).Position, up) or belt
		end
		if self.blades and not self.crewOn then
			local q = pose or REST
			J.back, J.hip = J.cape, torso
			J.handR = J.armR * CF(0, -1.5 * s, 0) * CFrame.Angles(0, q.rt, 0) * CFrame.Angles(q.rw, 0, 0) * CFrame.Angles(0, 0, q.roll)
			J.handL = J.armL * CF(0, -1.5 * s, 0) * CFrame.Angles(0, q.lt, 0) * CFrame.Angles(q.lw, 0, 0)
		end
		if self.wandererOn then
			self:wandererStep(dt, root, torso, pose)
		end
	end
	local cfs = self.cfs or {}
	self.cfs = cfs
	for i, joint in self.joints do
		cfs[i] = J[joint] * self.offsets[i]
	end
	-- таяние (Molten Crawl): тело оседает к земле и исчезает под лужей. melt: 0 = стоит, 1 = одна лужа
	local m = self.melt or 0
	if m > 0 then
		local y0 = feet.Position.Y
		for i, c in cfs do
			local at = c.Position
			cfs[i] = CF(at.X, y0 + (at.Y - y0) * (1 - m) - 0.3 * m, at.Z) * c.Rotation
		end
	end
	local gone = m > 0.8
	if gone ~= (self.gone or false) then
		self.gone = gone
		self.solid = self.solid or {}
		for i, p in self.parts do
			if gone then
				self.solid[i] = p.Transparency
			end
			p.Transparency = gone and 1 or self.solid[i]
		end
		if self.onGone then
			self.onGone(gone)
		end
	end
	return cfs
end

require(script.Parent.MeshBody)(Rig, { chainStep = chainStep })
require(script.Parent.Titan)(Rig, { add = add, chainStep = chainStep, K = K, DANCES = DANCES, Shapes = Shapes })
require(script.Parent.Crew)(Rig, { add = add, chainStep = chainStep, K = K, DANCES = DANCES, Shapes = Shapes, sample = sample, mix = mix })

function Rig:destroy()
	self.dead = true
	self.model:Destroy()
end

return Rig
