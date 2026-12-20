-- Делянка игрока: остров, шахта, блоки.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Worlds = require(Shared.Worlds)
local Heroes = require(Shared.Heroes)
local Balance = require(Shared.Balance)
local SkillShapes = require(Shared.SkillShapes)
local Npcs = require(Shared.Npcs)

local CELL, N, DEEP, TOP = Config.Cell, Config.Grid, Config.Layers, Config.SurfaceY
local HALF = CELL * N / 2
local BORDER = 14
local NEIGHBORS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local Mine = {}
Mine.__index = Mine

local function block(parent, size, cf, color, mat, class)
	local p = Instance.new(class or "Part")
	p.Anchored = true
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = mat or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
Mine.block = block

local function shade(color, k)
	local h, s, v = color:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v * k, 0, 1))
end

local function folder(name, parent)
	local f = Instance.new("Folder")
	f.Name = name
	f.Parent = parent
	return f
end

function Mine.origin(slot)
	local col = (slot - 1) % 4
	local row = slot <= 4 and -1 or 1
	return Vector3.new((col - 1.5) * 100, TOP, row * (18 + BORDER + HALF)), row
end

-- общая дорога между делянками
function Mine.buildStreet()
	local f = folder("Street", workspace)
	block(f, Vector3.new(400, 6, 36), CFrame.new(0, TOP - 3, 0), Color3.fromHex("D9C9A3"), Enum.Material.Cobblestone)
	for _, z in { -17, 17 } do
		block(f, Vector3.new(400, 1, 2), CFrame.new(0, TOP + 0.3, z), Color3.fromHex("8B6B4A"), Enum.Material.WoodPlanks)
	end
	for i = -4, 4 do
		for _, z in { -13.5, 13.5 } do
			local x = i * 44
			block(f, Vector3.new(1, 10, 1), CFrame.new(x, TOP + 5, z), Color3.fromHex("3A3F4D"), Enum.Material.Metal)
			local lamp = block(f, Vector3.new(2.2, 2.2, 2.2), CFrame.new(x, TOP + 11, z), Color3.fromHex("FFE7A0"), Enum.Material.Neon)
			local l = Instance.new("PointLight")
			l.Range, l.Brightness, l.Color = 22, 1, lamp.Color
			l.Parent = lamp
		end
	end
end

function Mine.new(player, slot, hooks)
	local self = setmetatable({}, Mine)
	self.player, self.slot, self.hooks = player, slot, hooks
	self.org, self.row = Mine.origin(slot)
	self.rng = Random.new()
	self.folder = folder("Plot" .. slot, workspace.Plots)
	self.folder:SetAttribute("Owner", player.UserId)
	self:buildNpcs()
	self:setWorld(1)
	return self
end

-- NPC у спавна. Сервер ставит невидимую опору с ProximityPrompt и табличкой, модель рисует клиент через Rig.
function Mine:buildNpcs()
	local f = folder("Npcs", self.folder)
	self.npcs = {}
	for _, n in Npcs.List do
		local feet = Npcs.feet(self.org, self.row, n)
		local p = block(nil, Vector3.new(2.6, 5.4, 2.6), feet * CFrame.new(0, 2.7, 0), Color3.new(1, 1, 1))
		p.Name = n.id
		p.Transparency = 1
		p.CastShadow = false
		p:SetAttribute("Npc", n.id)
		local prompt = Instance.new("ProximityPrompt")
		prompt.ActionText = "Talk"
		prompt.ObjectText = n.name
		prompt.KeyboardKeyCode = Enum.KeyCode.E
		prompt.HoldDuration = 0
		prompt.MaxActivationDistance = 10
		prompt.RequiresLineOfSight = false
		prompt.Parent = p
		local bb = Instance.new("BillboardGui")
		bb.Name = "Tag"
		bb.Size = UDim2.fromOffset(200, 52)
		bb.StudsOffset = Vector3.new(0, 4.6, 0)
		bb.MaxDistance = 90
		for i, text in { n.name, n.sub } do
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency = 1
			t.Position = UDim2.fromScale(0, i == 1 and 0 or 0.58)
			t.Size = UDim2.fromScale(1, i == 1 and 0.58 or 0.42)
			t.Font = Enum.Font.FredokaOne
			t.TextScaled = true
			t.TextColor3 = i == 1 and n.color or Color3.new(1, 1, 1)
			t.TextStrokeTransparency = 0
			t.Text = text
			t.Parent = bb
		end
		bb.Parent = p
		p.Parent = f
		self.npcs[n.id] = p
	end
end

-- стоит ли игрок рядом с NPC
function Mine:nearNpc(id, pos, range)
	local p = self.npcs[id]
	return p ~= nil and (p.Position - pos).Magnitude <= range
end

function Mine:pos(x, y, z)
	return self.org + Vector3.new((x - (N - 1) / 2) * CELL, -CELL / 2 - y * CELL, (z - (N - 1) / 2) * CELL)
end

function Mine:cellAt(p)
	local r = p - self.org
	return math.floor((r.X + HALF) / CELL), math.floor(-r.Y / CELL), math.floor((r.Z + HALF) / CELL)
end

local function key(x, y, z)
	return y * N * N + z * N + x
end
Mine.key = key

function Mine:setWorld(world)
	self.world = world
	self.cells, self.parts, self.sinceGate = {}, {}, 0
	self.chambers, self.gotFirst = {}, false
	if self.blocks then
		self.blocks:Destroy()
		self.deco:Destroy()
	end
	self.deco = folder("Deco", self.folder)
	self.blocks = folder("Blocks", self.folder)
	self:buildIsland()
	for x = 0, N - 1 do
		for z = 0, N - 1 do
			self:reveal(x, 0, z)
		end
	end
end

function Mine:buildIsland()
	local w = Worlds.List[self.world]
	local f, o = self.deco, self.org
	local wide = HALF * 2 + BORDER * 2
	local mid = HALF + BORDER / 2
	for _, s in { -1, 1 } do
		block(f, Vector3.new(wide, 6, BORDER), CFrame.new(o + Vector3.new(0, -3, s * mid)), w.ground, w.groundMat)
		block(f, Vector3.new(BORDER, 6, HALF * 2), CFrame.new(o + Vector3.new(s * mid, -3, 0)), w.ground, w.groundMat)
		-- бортик
		block(f, Vector3.new(HALF * 2 + 4, 0.8, 2), CFrame.new(o + Vector3.new(0, 0.2, s * (HALF + 1))), shade(w.ground, 0.55), Enum.Material.WoodPlanks)
		block(f, Vector3.new(2, 0.8, HALF * 2), CFrame.new(o + Vector3.new(s * (HALF + 1), 0.2, 0)), shade(w.ground, 0.55), Enum.Material.WoodPlanks)
	end
	-- стены шахты по слоям
	for i, l in w.layers do
		local from = l.from == 0 and 1 or l.from
		local to = w.layers[i + 1] and w.layers[i + 1].from or DEEP + 1
		if to > from then
			local h = (to - from) * CELL
			local y = -from * CELL - h / 2
			local col = shade(l.color, 0.6)
			for _, s in { -1, 1 } do
				block(f, Vector3.new(HALF * 2 + 8, h, 4), CFrame.new(o + Vector3.new(0, y, s * (HALF + 2))), col, l.mat)
				block(f, Vector3.new(4, h, HALF * 2), CFrame.new(o + Vector3.new(s * (HALF + 2), y, 0)), col, l.mat)
			end
		end
	end
	block(f, Vector3.new(HALF * 2 + 8, 6, HALF * 2 + 8), CFrame.new(o + Vector3.new(0, -(DEEP + 1) * CELL - 3, 0)), shade(w.core, 0.35), Enum.Material.DiamondPlate)
	if w.sea then
		self:buildSea(w)
	end
	-- табличка
	local front = -self.row
	local sign = block(f, Vector3.new(16, 5, 1), CFrame.new(o + Vector3.new(-18, 6, front * (mid + 3))), Color3.fromHex("2A2438"), Enum.Material.WoodPlanks)
	for _, x in { -6, 6 } do
		block(f, Vector3.new(1, 5, 1), CFrame.new(o + Vector3.new(-18 + x, 1.5, front * (mid + 3))), Color3.fromHex("6B4A2F"), Enum.Material.Wood)
	end
	for _, face in { Enum.NormalId.Front, Enum.NormalId.Back } do
		local g = Instance.new("SurfaceGui")
		g.Face = face
		g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		g.PixelsPerStud = 30
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = Color3.new(1, 1, 1)
		t.Text = self.player.DisplayName .. "\n" .. w.icon .. " " .. w.name
		t.Parent = g
		g.Parent = sign
	end
	self:buildProps(w)
end

-- море вокруг острова: сзади и по бокам, спереди дорога.
-- Соседние делянки стоят через 100, поэтому море каждой занимает свою полосу и не перекрывается.
function Mine:buildSea(w)
	local f, o, back = self.deco, self.org, self.row
	local edge = HALF + BORDER
	local col = (self.slot - 1) % 4
	local x0, x1 = -50 - (col == 0 and 250 or 0), 50 + (col == 3 and 250 or 0)
	local depth = 220
	local y = -1.7
	local function water(a, b, z0, z1, color, tr)
		local p = block(f, Vector3.new(b - a, 1, math.abs(z1 - z0)), CFrame.new(o + Vector3.new((a + b) / 2, y, (z0 + z1) / 2)), color, Enum.Material.Glass)
		p.Transparency = tr
		p.CastShadow = false
		return p
	end
	water(x0, x1, back * edge, back * (edge + depth), w.sea, 0.2)
	water(x0, -edge, -edge, edge, w.sea, 0.2)
	water(edge, x1, -edge, edge, w.sea, 0.2)
	-- пена у берега
	local foam = Color3.fromHex("E8FBFF")
	for _, s in { -1, 1 } do
		local p = block(f, Vector3.new(2.5, 0.3, edge * 2), CFrame.new(o + Vector3.new(s * (edge + 1.25), y + 0.55, 0)), foam, Enum.Material.SmoothPlastic)
		p.Transparency, p.CanCollide = 0.35, false
	end
	local p = block(f, Vector3.new(edge * 2 + 5, 0.3, 2.5), CFrame.new(o + Vector3.new(0, y + 0.55, back * (edge + 1.25))), foam, Enum.Material.SmoothPlastic)
	p.Transparency, p.CanCollide = 0.35, false
	-- лодка вдалеке
	local boat = CFrame.new(o + Vector3.new(18, y + 1, back * (edge + 40))) * CFrame.Angles(0, 0.4, 0)
	block(f, Vector3.new(5, 1.6, 12), boat, Color3.fromHex("7A4A26"), Enum.Material.WoodPlanks)
	block(f, Vector3.new(0.6, 12, 0.6), boat * CFrame.new(0, 6.5, 0), Color3.fromHex("5A3A1E"), Enum.Material.Wood)
	block(f, Vector3.new(0.3, 7, 6), boat * CFrame.new(0, 7.5, 0.6), Color3.fromHex("F4EBD8"), Enum.Material.Fabric)
	block(f, Vector3.new(0.3, 1.2, 2), boat * CFrame.new(0, 12.6, 0), Color3.fromHex("1E1E24"), Enum.Material.Fabric)
end

function Mine:buildProps(w)
	local f, o = self.deco, self.org
	local rng = Random.new(self.slot * 100 + self.world)
	local mid = HALF + BORDER / 2 + 2
	local spots = {}
	for i = -2, 2 do
		table.insert(spots, Vector3.new(i * 15, 0, self.row * mid))
		table.insert(spots, Vector3.new(-mid, 0, i * 13))
		table.insert(spots, Vector3.new(mid, 0, i * 13))
	end
	for _, s in spots do
		local base = CFrame.new(o + s + Vector3.new(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2))) * CFrame.Angles(0, rng:NextNumber(0, 6), 0)
		local k = rng:NextNumber(0.8, 1.25)
		if w.props == "palms" and rng:NextNumber() < 0.22 then
			-- бочки и сундук
			for j = 0, 1 do
				local b = block(f, Vector3.new(3.2, 2.6, 2.6), base * CFrame.new(j * 3, 1.6, 0) * CFrame.Angles(0, 0, math.pi / 2), Color3.fromHex("8A5A32"), Enum.Material.WoodPlanks)
				b.Shape = Enum.PartType.Cylinder
			end
			block(f, Vector3.new(3, 2, 2), base * CFrame.new(1.5, 1, 3), Color3.fromHex("6B3F1F"), Enum.Material.WoodPlanks)
			block(f, Vector3.new(3.1, 0.6, 2.1), base * CFrame.new(1.5, 2.2, 3), Color3.fromHex("FFCF33"), Enum.Material.Metal)
		elseif w.props == "palms" then
			-- пальма: изогнутый ствол, листья, кокосы
			local lean = rng:NextNumber(0.08, 0.2)
			local cf = base
			for j = 0, 4 do
				block(f, Vector3.new(1.4 - j * 0.12, 2.6, 1.4 - j * 0.12) * k, cf * CFrame.new(0, 1.3 * k, 0), Color3.fromHex(j % 2 == 0 and "9C7444" or "7E5A32"), Enum.Material.Wood)
				cf = cf * CFrame.new(0, 2.5 * k, 0) * CFrame.Angles(lean, 0, 0)
			end
			for j = 0, 5 do
				local leaf = cf * CFrame.Angles(0, j * math.pi / 3, 0) * CFrame.Angles(-0.35, 0, 0) * CFrame.new(0, 0, -2.6 * k)
				block(f, Vector3.new(1.6, 0.25, 5.4) * k, leaf, Color3.fromHex(j % 2 == 0 and "3FAE45" or "2E8F3A"), Enum.Material.Grass)
			end
			for j = 0, 2 do
				local nut = block(f, Vector3.one * 0.9 * k, cf * CFrame.Angles(0, j * 2.1, 0) * CFrame.new(0, -0.5, -0.6), Color3.fromHex("5A3B1E"), Enum.Material.Wood)
				nut.Shape = Enum.PartType.Ball
			end
		elseif w.props == "trees" then
			block(f, Vector3.new(1.6, 7, 1.6) * k, base * CFrame.new(0, 3.5 * k, 0), Color3.fromHex("7A5230"), Enum.Material.Wood)
			block(f, Vector3.new(7, 4, 7) * k, base * CFrame.new(0, 8 * k, 0), Color3.fromHex("4FA63E"), Enum.Material.Grass)
			block(f, Vector3.new(4.6, 3, 4.6) * k, base * CFrame.new(0, 11 * k, 0) * CFrame.Angles(0, 0.6, 0), Color3.fromHex("66C04E"), Enum.Material.Grass)
		elseif w.props == "kelp" then
			for j = 0, 5 do
				block(f, Vector3.new(1.6, 3.2, 0.5) * k, base * CFrame.new(math.sin(j * 1.1) * 1.1, (1.5 + j * 2.8) * k, 0) * CFrame.Angles(0, j * 0.5, math.cos(j * 1.1) * 0.4),
					j % 2 == 0 and Color3.fromHex("2FBF6B") or Color3.fromHex("1F8F5C"), Enum.Material.Grass)
			end
			block(f, Vector3.new(1.2, 1.2, 1.2), base * CFrame.new(0, 18 * k, 0), Color3.fromHex("D7FF6B"), Enum.Material.Neon)
		elseif w.props == "rocks" then
			block(f, Vector3.new(6, 5, 5) * k, base * CFrame.new(0, 1.6, 0) * CFrame.Angles(0.5, 0.3, 0.4), Color3.fromHex("8F3B20"), Enum.Material.Rock)
			block(f, Vector3.new(3, 8, 3) * k, base * CFrame.new(2, 3, 1) * CFrame.Angles(0.2, 0, -0.25), Color3.fromHex("A64A28"), Enum.Material.Rock)
		else
			local void = w.props == "void"
			for j = -1, 1 do
				block(f, Vector3.new(1.8, 8 - math.abs(j) * 3, 1.8) * k, base * CFrame.new(j * 1.6, 3, 0) * CFrame.Angles(0, 0.7, -j * 0.4),
					void and Color3.fromHex(j == 0 and "9B6BFF" or "2A1052") or Color3.fromHex(j == 0 and "FF9BFF" or "A88BFF"),
					(void and j ~= 0) and Enum.Material.Slate or Enum.Material.Neon)
			end
		end
	end
end

-- данные блока создаются только когда до него дошли
function Mine:get(x, y, z)
	if x < 0 or z < 0 or y < 0 or x >= N or z >= N or y > DEEP then
		return nil
	end
	local k = key(x, y, z)
	local c = self.cells[k]
	if c ~= nil then
		return c or nil
	end
	local hp = Balance.blockHp(self.world, y)
	c = { x = x, y = y, z = z, k = k, hp = hp, max = hp, kind = "rock" }
	local rng = self.rng
	if y >= DEEP then
		c.kind = "core"
	else
		self.sinceGate += 1
		local cleared, lucky = self.hooks.gateInfo(self.player)
		local chance = Config.GateChance * (lucky and 1.5 or 1)
		local first = cleared == 0 and y >= 3 and not self.gotFirst
		if (y >= 3 and (rng:NextNumber() < chance or self.sinceGate > Config.GatePity)) or (first and x > 2 and x < 6 and z > 2 and z < 6) then
			self.sinceGate = 0
			self.gotFirst = true
			c.kind = "gate"
			c.hero = Heroes.roll(rng, Balance.luck(self.world, y, lucky), cleared == 0 and 1 or Balance.maxRarity(self.world))
		elseif rng:NextNumber() < 0.13 then
			local pool, total = {}, 0
			for _, o in Worlds.List[self.world].ores do
				if y >= o.from then
					table.insert(pool, o)
					total += o.w
				end
			end
			local r = rng:NextNumber() * total
			for _, o in pool do
				r -= o.w
				if r <= 0 then
					c.kind, c.ore = "ore", o
					c.hp *= 1.5
					c.max = c.hp
					break
				end
			end
		end
	end
	self.cells[k] = c
	return c
end

local studs = { { 1, 0.28, 0.2 }, { 1, -0.25, -0.3 }, { 2, 0.22, -0.24 }, { 2, -0.3, 0.26 }, { 3, 0.26, 0.28 }, { 3, -0.22, -0.2 } }

function Mine:reveal(x, y, z)
	local c = self:get(x, y, z)
	if not c or c.part then
		return
	end
	local w = Worlds.List[self.world]
	local layer = Worlds.layerAt(self.world, y)
	local cf = CFrame.new(self:pos(x, y, z))
	local p
	if c.kind == "core" then
		p = block(nil, Vector3.one * CELL, cf, w.core, Enum.Material.Neon)
	elseif c.kind == "gate" then
		local rar = Heroes.Rarities[c.hero.rarity]
		p = block(nil, Vector3.one * CELL, cf, Color3.fromHex("17131F"), Enum.Material.Slate)
		for axis = 1, 3 do
			for _, a in { -1, 1 } do
				for _, b in { -1, 1 } do
					local e = CELL / 2 - 0.3
					local size = axis == 1 and Vector3.new(CELL + 0.2, 0.8, 0.8) or axis == 2 and Vector3.new(0.8, CELL + 0.2, 0.8) or Vector3.new(0.8, 0.8, CELL + 0.2)
					local off = axis == 1 and Vector3.new(0, a * e, b * e) or axis == 2 and Vector3.new(a * e, 0, b * e) or Vector3.new(a * e, b * e, 0)
					local bar = block(p, size, cf + off, rar.color, Enum.Material.Neon)
					bar.CanCollide, bar.CanQuery = false, false
				end
			end
		end
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = rar.color, 26, 3
		light.Parent = p
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(170, 54)
		bb.AlwaysOnTop = true
		bb.MaxDistance = 70
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.TextColor3 = rar.color
		t.TextStrokeTransparency = 0
		t.Text = "⚔️ DUNGEON\n" .. rar.name
		t.Parent = bb
		bb.Parent = p
		p:SetAttribute("gate", true)
		p:SetAttribute("rarity", rar.name)
		p:SetAttribute("rank", c.hero.rarity)
	else
		p = block(nil, Vector3.one * CELL, cf, shade(layer.color, self.rng:NextNumber(0.9, 1.08)), layer.mat)
		if c.ore then
			-- бруски насквозь: торчат из граней и смотрятся как вкрапления руды
			local glow = c.ore.tier >= 3
			for _, s in studs do
				local a, u, v = s[1], s[2] * CELL, s[3] * CELL
				local t = 1 + ((x + y + z + a) % 3) * 0.25
				local size = a == 1 and Vector3.new(CELL + 0.16, t, t) or a == 2 and Vector3.new(t, CELL + 0.16, t) or Vector3.new(t, t, CELL + 0.16)
				local off = a == 1 and Vector3.new(0, u, v) or a == 2 and Vector3.new(u, 0, v) or Vector3.new(u, v, 0)
				local o = block(p, size, cf + off, c.ore.color, glow and Enum.Material.Neon or Enum.Material.Metal)
				o.CanCollide, o.CanQuery, o.CanTouch, o.CastShadow = false, false, false, false
			end
			p:SetAttribute("ore", c.ore.id)
		end
	end
	p.Name = "B"
	p:SetAttribute("k", c.k)
	p.Parent = self.blocks
	c.part = p
end

function Mine:remove(c)
	self.cells[c.k] = false
	if c.part then
		c.part:Destroy()
		c.part = nil
	end
	for _, d in NEIGHBORS do
		self:reveal(c.x + d[1], c.y + d[2], c.z + d[3])
	end
end

-- бьём блок. out собирает сломанные блоки
function Mine:damage(c, dmg, out)
	if c.kind == "gate" then
		return
	end
	c.hp -= dmg
	if c.hp > 0 then
		if c.part then
			c.part:SetAttribute("h", c.hp / c.max)
		end
		return
	end
	local color = c.part and c.part.Color or Worlds.layerAt(self.world, c.y).color
	self:remove(c)
	table.insert(out, { c = c, pos = self:pos(c.x, c.y, c.z), color = color })
end

function Mine:byKey(k)
	if type(k) ~= "number" or k ~= k or k % 1 ~= 0 or k < 0 then
		return nil
	end
	local c = self.cells[k]
	return c and c.part and c or nil
end

function Mine:damageShapes(shapes, dmg, out)
	local lo, hi = SkillShapes.bounds(shapes)
	local x0, y1, z0 = self:cellAt(lo)
	local x1, y0, z1 = self:cellAt(hi)
	local list = {}
	local first = shapes[1].a
	for y = math.max(y0, 0), math.min(y1, DEEP) do
		for z = math.max(z0, 0), math.min(z1, N - 1) do
			for x = math.max(x0, 0), math.min(x1, N - 1) do
				local p = self:pos(x, y, z)
				if SkillShapes.hits(shapes, p, 1, false) then
					table.insert(list, { x, y, z, (p - first).Magnitude })
				end
			end
		end
	end
	table.sort(list, function(a, b)
		return a[4] < b[4]
	end)
	for _, v in list do
		local c = self:get(v[1], v[2], v[3])
		if c then
			self:damage(c, dmg, out)
		end
	end
end

-- комнатка, куда приезжает лифт
function Mine:chamber(y0)
	if y0 <= 0 then
		return self:spawnCFrame()
	end
	y0 = math.min(y0, DEEP - 3)
	if not self.chambers[y0] then
		self.chambers[y0] = true
		for y = y0, y0 + 1 do
			for x = 3, 5 do
				for z = 3, 5 do
					local c = self:get(x, y, z)
					if c then
						self:remove(c)
					end
				end
			end
		end
	end
	-- ищем пол под точкой, чтобы не падать далеко
	return CFrame.new(self:pos(4, y0 + 1, 4) + Vector3.new(0, 1, 0))
end

function Mine:spawnCFrame()
	local p = self.org + Vector3.new(0, 4, -self.row * (HALF + BORDER / 2 + 1))
	return CFrame.lookAt(p, self.org + Vector3.new(0, 4, 0))
end

function Mine:destroy()
	self.folder:Destroy()
end

return Mine
