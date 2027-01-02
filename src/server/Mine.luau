-- Делянка игрока: шахта и блоки. Остров вокруг шахты строит Islands, порт и мостики Map.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Worlds = require(Shared.Worlds)
local Heroes = require(Shared.Heroes)
local Balance = require(Shared.Balance)
local SkillShapes = require(Shared.SkillShapes)
local Layout = require(Shared.Layout)
local Islands = require(script.Parent.Islands)
local Map = require(script.Parent.Map)
local Signs = require(script.Parent.Signs)

local CELL, N, DEEP, TOP = Config.Cell, Config.Grid, Config.Layers, Config.SurfaceY
local HALF = CELL * N / 2
local NEAR = Config.Near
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

Mine.origin, Mine.inMap, Mine.nearNpc, Mine.buildStreet = Layout.origin, Layout.inMap, Map.nearNpc, Map.build

-- стоит ли точка на своём острове или в своей шахте
function Mine:onIsland(p)
	local r = p - self.org
	return math.abs(r.X) <= Layout.BOX + 1 and math.abs(r.Z) <= Layout.BOX + 1
end

function Mine.new(player, slot, hooks)
	local self = setmetatable({}, Mine)
	self.player, self.slot, self.hooks = player, slot, hooks
	self.org, self.dir = Layout.origin(slot) -- dir: от порта к острову
	self.rng = Random.new()
	self.folder = folder("Plot" .. slot, workspace.Plots)
	self.folder:SetAttribute("Owner", player.UserId)
	self.folder:SetAttribute("Origin", self.org)
	Map.take(slot)
	Signs.set(slot, player)
	self:setWorld(1)
	return self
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

-- земля под точкой: верх первого целого блока. По ней падают пожар и лужи, когда блок под ними сломан
function Mine:floorAt(p)
	local x, y, z = self:cellAt(p + Vector3.new(0, 0.3, 0))
	if x < 0 or z < 0 or x >= N or z >= N then
		return p
	end
	for i = math.max(y, 0), DEEP do
		-- false: сломан. nil: до блока ещё не докопали, значит он цел
		if self.cells[key(x, i, z)] ~= false then
			return i > y and Vector3.new(p.X, self.org.Y - i * CELL, p.Z) or p
		end
	end
	return p
end
-- до какой точки можно дойти от a к b по прямой на одной высоте: упирается в первый целый блок
function Mine:walk(a, b)
	local d = b - a
	local far = d.Magnitude
	if far < 0.5 then
		return a
	end
	local u, go = d.Unit, 0
	while go < far do
		local at = math.min(far, go + 1)
		local x, y, z = self:cellAt(a + u * (at + 1.6))
		if y >= 0 and (x < 0 or z < 0 or x >= N or z >= N or self.cells[key(x, y, z)] ~= false) then
			break
		end
		go = at
	end
	return a + u * go
end

-- разлом World Splitter: ряды, которые целиком за краем делянки, не нужны
function Mine:fit(shapes)
	local out = {}
	for _, sh in shapes do
		local keep = not sh.chasm
		if not keep then
			local mid, side = (sh.a + sh.b) / 2, Vector3.new(-sh.ax.Z, 0, sh.ax.X)
			for k = -2, 2 do
				local x, _, z = self:cellAt(mid + side * sh.r * k / 2)
				keep = keep or x >= 0 and z >= 0 and x < N and z < N
			end
		end
		if keep then
			table.insert(out, sh)
		end
	end
	return out
end

-- КРУГ СТОЛБИКОВ шириной n блоков вокруг точки a (Leaden Sky): у каждого верхний целый блок, стены выше точки не считаем.
-- Блок сломался, и следующий удар достаёт уже до того, что был под ним
function Mine:columns(a, n)
	local cx, y0, cz = self:cellAt(a + Vector3.new(0, 0.3, 0))
	local out = {}
	for _, d in SkillShapes.disc(n) do
		local x, z = cx + d[1], cz + d[2]
		if x >= 0 and z >= 0 and x < N and z < N then
			for i = math.max(y0, 0), DEEP do
				if self.cells[key(x, i, z)] ~= false then
					table.insert(out, { a = self:pos(x, i, z), r = CELL / 2, box = CELL / 2 })
					break
				end
			end
		end
	end
	return out
end
function Mine:setWorld(world)
	self.world = world
	self.folder:SetAttribute("World", world) -- по нему клиент украшает остров
	self.cells, self.rows = {}, {} -- rows[слой][номер]: блоки, которые уже открыты и целы
	self.lo, self.hi = -NEAR, NEAR -- у этих слоёв есть детали, см. look
	self.gateYs = {} -- на каких слоях уже были данжи, и пройденные тоже
	self.chambers, self.gotFirst = {}, false
	self.gates, self.cut, self.cutAt, self.bottom = {}, {}, nil, -1 -- для settle: входы в данжи и руда без опоры, задетые блоки, когда ломали, самый нижний сломанный слой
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
	Islands.build(f, self.slot, self.world)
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
end

-- шанс данжа на слое y. Рядом по высоте уже есть другой: 0. Долго ни одного: в 5 раз больше
function Mine:gateChance(y, lucky)
	local near = y -- если данжей ещё не было, считаем от поверхности
	for i, other in self.gateYs do
		near = i == 1 and math.abs(other - y) or math.min(near, math.abs(other - y))
	end
	if y < 3 or (#self.gateYs > 0 and near < (lucky and Config.GateGapLucky or Config.GateGap)) then
		return 0
	end
	return Config.GateChance * (lucky and 1.5 or 1) * (near > Config.GateFar and 5 or 1)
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
		local cleared, lucky = self.hooks.gateInfo(self.player)
		local chance = self:gateChance(y, lucky)
		local first = cleared == 0 and not self.gotFirst and x > 2 and x < 6 and z > 2 and z < 6
		if chance > 0 and (first or rng:NextNumber() < chance) then
			self.gotFirst = true
			table.insert(self.gateYs, y)
			c.kind = "gate"
			c.hero = Heroes.roll(rng, Balance.luck(self.world, y, lucky), cleared == 0 and 1 or Balance.maxRarity(self.world), self.world)
		elseif rng:NextNumber() < Balance.OreChance then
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
					c.hp *= Balance.OreHp[o.tier]
					c.max = c.hp
					break
				end
			end
		end
	end
	self.cells[k] = c
	return c
end

function Mine:reveal(x, y, z)
	local c = self:get(x, y, z)
	if not c or c.open then
		return
	end
	c.open = true
	if c.kind == "gate" then
		self.gates[c] = true
	end
	local row = self.rows[y]
	if not row then
		row = {}
		self.rows[y] = row
	end
	row[c.k] = c
	if y >= self.lo and y <= self.hi then
		self:show(c)
	end
end

-- ДЕТАЛИ ТОЛЬКО РЯДОМ С ИГРОКОМ. Шахта глубокая, и открытых блоков в ней тысячи: дальние слои держим одними данными, а детали ставим,
-- когда игрок подходит. y: слой, где он сейчас. Перед телепортом зови заранее, иначе под ногами не будет пола
function Mine:look(y)
	y = math.clamp(math.floor(y), 0, DEEP)
	local lo, hi = y - NEAR, y + NEAR
	-- двигаем окно не каждый слой, а по несколько сразу
	if math.abs(lo - self.lo) < 4 then
		return
	end
	local lo0, hi0 = self.lo, self.hi
	self.lo, self.hi = lo, hi
	for i = math.max(0, lo0), math.min(DEEP, hi0) do
		if i < lo or i > hi then
			for _, c in self.rows[i] or {} do
				if c.part then
					c.part:Destroy()
					c.part = nil
				end
			end
		end
	end
	for i = math.max(0, lo), math.min(DEEP, hi) do
		if i < lo0 or i > hi0 then
			for _, c in self.rows[i] or {} do
				self:show(c)
			end
		end
	end
end

-- поставить деталь открытому блоку
function Mine:show(c)
	local x, y, z = c.x, c.y, c.z
	local w = Worlds.List[self.world]
	local layer = Worlds.layerAt(self.world, y)
	local cf = CFrame.new(self:pos(x, y, z))
	local p
	if c.kind == "core" then
		p = block(nil, Vector3.one * CELL, cf, w.core, Enum.Material.Neon)
	elseif c.kind == "gate" then
		local rar = Heroes.Rarities[c.hero.rarity]
		-- сервер ставит простой камень нужного размера, а святилище с порталом рисует клиент (client/Gates)
		p = block(nil, Vector3.one * CELL, cf, layer.color:Lerp(Color3.fromHex("17131F"), 0.45), Enum.Material.Slate)
		local light = Instance.new("PointLight")
		light.Color, light.Range, light.Brightness = rar.color, 22 + c.hero.rarity * 2, 2.4
		light.Parent = p
		local bb = Instance.new("BillboardGui")
		bb.Size = UDim2.fromOffset(170, 54)
		bb.StudsOffset = Vector3.new(0, 4.6, 0) -- над входом, а не поверх него
		bb.AlwaysOnTop = true
		bb.MaxDistance = 70
		local t = Instance.new("TextLabel")
		t.Size = UDim2.fromScale(1, 1)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.GothamBold
		t.TextScaled = true
		t.TextColor3 = rar.color
		t.TextStrokeTransparency = 0
		t.Text = "⚔️ DUNGEON\n" .. rar.name
		t.Parent = bb
		bb.Parent = p
		p:SetAttribute("gate", true)
		p:SetAttribute("rarity", rar.name)
		p:SetAttribute("rank", c.hero.rarity)
		p:SetAttribute("open", self:openSides(c))
		p:SetAttribute("deep", c.deep or c.y) -- на какой глубине нашли: по ней сила данжа, даже если вход потом упал
		p:AddTag("Gate")
	else
		-- оттенок у каждого блока свой и всегда один и тот же: блок может исчезнуть и появиться снова
		c.tone = c.tone or self.rng:NextNumber(0.9, 1.08)
		p = block(nil, Vector3.one * CELL, cf, shade(layer.color, c.tone), layer.mat)
		if c.ore then
			-- саму находку рисует клиент (client/Ores), сервер говорит только, какая руда и какие стороны открыты.
			-- Блок чуть окрашен в цвет руды: вдали, где находку не рисуем, она всё равно заметна
			p.Color = p.Color:Lerp(c.ore.color, 0.14)
			p:SetAttribute("ore", c.ore.id)
			p:SetAttribute("open", self:openSides(c))
			p:AddTag("Ore")
		end
	end
	p.Name = "B"
	p:SetAttribute("k", c.k)
	if c.hp < c.max then
		p:SetAttribute("h", c.hp / c.max)
	end
	p.Parent = self.blocks
	c.part = p
end

-- какие стороны блока уже открыты: сумма степеней двойки в порядке NEIGHBORS. По ней клиент рисует двери данжа и руду
function Mine:openSides(c)
	local sum = 0
	for i, d in NEIGHBORS do
		local x, y, z = c.x + d[1], c.y + d[2], c.z + d[3]
		if x >= 0 and z >= 0 and y >= 0 and x < N and z < N and self.cells[key(x, y, z)] == false then
			sum += 2 ^ (i - 1)
		end
	end
	return sum
end

function Mine:remove(c)
	self.cells[c.k] = false
	self.gates[c] = nil
	self.bottom, self.cutAt = math.max(self.bottom, c.y), os.clock()
	table.insert(self.cut, c)
	if self.rows[c.y] then
		self.rows[c.y][c.k] = nil
	end
	if c.part then
		c.part:Destroy()
		c.part = nil
	end
	for _, d in NEIGHBORS do
		local x, y, z = c.x + d[1], c.y + d[2], c.z + d[3]
		self:reveal(x, y, z)
		local n = self:get(x, y, z)
		if n and n.part and (n.kind == "gate" or n.ore) then
			n.part:SetAttribute("open", self:openSides(n))
		end
	end
end

-- НИЧЕГО НЕ ВИСИТ В ВОЗДУХЕ. Вход в данж ломать нельзя, и раньше после большого удара он оставался высоко над ямой.
-- Теперь он, как тяжёлый камень, падает на дно под собой. Порода, которая ни с чем не соединена, осыпается и отдаёт награду.
-- Руда не осыпается, а падает целой: она прочнее породы и висела чаще всего, и даром отданная ускоряла мир 2 на четверть (мерил бот, 2027-01-02).
Mine.Hang = 0.35 -- столько секунд всё держится после последнего удара
local LUMP = 400 -- кусок больше этого сам себя держит
-- feet: где стоят игроки. Никому на голову вход не падает, ждёт, пока под ним отойдут
function Mine:fall(feet, now)
	for c in self.gates do
		local y = c.y
		while y < DEEP and self.cells[key(c.x, y + 1, c.z)] == false do
			y += 1
		end
		if y == c.y then
			c.hang = nil
			if c.kind ~= "gate" then
				self.gates[c] = nil -- руда долетела
			end
			continue
		end
		c.hang = c.hang or now
		local at, clear = self:pos(c.x, c.y, c.z), now - c.hang >= Mine.Hang
		for _, p in feet do
			if p.Y < at.Y and p.Y > at.Y - (y - c.y + 1) * CELL and math.abs(p.X - at.X) < CELL / 2 + 2 and math.abs(p.Z - at.Z) < CELL / 2 + 2 then
				clear = false
			end
		end
		if clear then
			self:drop(c, y)
		end
	end
end
-- вход падает в клетку своего столбика на слое y
function Mine:drop(c, y)
	local y0, k0 = c.y, c.k
	self.cells[k0] = false
	self.rows[y0][k0] = nil
	c.deep, c.hang = c.deep or y0, nil
	c.y, c.k = y, key(c.x, y, c.z)
	self.cells[c.k] = c
	self.rows[y] = self.rows[y] or {}
	self.rows[y][c.k] = c
	if y < self.lo or y > self.hi then
		if c.part then
			c.part:Destroy()
			c.part = nil
		end
	elseif c.part and c.kind ~= "gate" then
		-- руда: на новом месте новая деталь, а падение рисует клиент (client/Crumble)
		local color = c.part.Color
		c.part:Destroy()
		self:show(c)
		if self.hooks.ore then
			self.hooks.ore(self:pos(c.x, y0, c.z), self:pos(c.x, y, c.z), color)
		end
	elseif c.part then
		-- деталь та же самая: клиент видит, что она переехала, и роняет святилище (client/Gates)
		c.part:SetAttribute("k", c.k)
		c.part:SetAttribute("deep", c.deep)
		c.part.CFrame = CFrame.new(self:pos(c.x, y, c.z))
	else
		self:show(c)
	end
	for _, d in NEIGHBORS do
		for _, from in { y0, y } do
			local x1, y1, z1 = c.x + d[1], from + d[2], c.z + d[3]
			self:reveal(x1, y1, z1)
			local n = self:get(x1, y1, z1)
			if n and n.part and (n.kind == "gate" or n.ore) then
				n.part:SetAttribute("open", self:openSides(n))
			end
		end
	end
	if c.part then
		c.part:SetAttribute("open", self:openSides(c))
	end
end

-- порода без опоры: идём по целым блокам от каждого задетого. Дошли до стены шахты или ниже всего сломанного: держится
function Mine:lumps()
	local firm, out = {}, {}
	for _, was in self.cut do
		for _, d in NEIGHBORS do
			local x, y, z = was.x + d[1], was.y + d[2], was.z + d[3]
			if x < 0 or z < 0 or y < 0 or x >= N or z >= N or y > DEEP or firm[key(x, y, z)] or self.cells[key(x, y, z)] == false then
				continue
			end
			local seen, list, todo, held = { [key(x, y, z)] = true }, {}, { { x, y, z } }, false
			while #todo > 0 and not held do
				local q = table.remove(todo)
				local qx, qy, qz = q[1], q[2], q[3]
				table.insert(list, q)
				if qx == 0 or qz == 0 or qx == N - 1 or qz == N - 1 or qy > self.bottom or #list > LUMP or firm[key(qx, qy, qz)] then
					held = true
					break
				end
				-- вниз смотрим первым: там опора ближе всего
				for _, e in { { 0, -1, 0 }, { 1, 0, 0 }, { -1, 0, 0 }, { 0, 0, 1 }, { 0, 0, -1 }, { 0, 1, 0 } } do
					local x1, y1, z1 = qx + e[1], qy + e[2], qz + e[3]
					local k1 = key(x1, y1, z1)
					if y1 >= 0 and not seen[k1] and self.cells[k1] ~= false then
						seen[k1] = true
						table.insert(todo, { x1, y1, z1 })
					end
				end
			end
			if held then
				for k1 in seen do
					firm[k1] = true
				end
			else
				for _, q in list do
					firm[key(q[1], q[2], q[3])] = true -- уже разобрали
					table.insert(out, q)
				end
			end
		end
	end
	self.cut = {}
	return out
end
-- зови раз в долю секунды. Отдаёт осыпавшиеся блоки, как damage
function Mine:settle(feet)
	local now, out = os.clock(), {}
	if self.cutAt and now - self.cutAt >= Mine.Hang then
		self.cutAt = nil
		for _, q in self:lumps() do
			local c = self:get(q[1], q[2], q[3])
			if c and c.ore then
				self.gates[c] = true
			elseif c and c.kind ~= "gate" and c.kind ~= "core" then
				self:damage(c, c.hp, out)
			end
		end
	end
	self:fall(feet, now)
	return out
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

-- блок, который уже видно (не сломан и показан)
function Mine:seen(x, y, z)
	if x < 0 or z < 0 or y < 0 or x >= N or z >= N or y > DEEP then
		return nil
	end
	local c = self.cells[key(x, y, z)]
	return c and c.part and c or nil
end

-- stand: точка, где стоит игрок: блоки прямо под ним не ломаем. ahead: куда он бьёт, тогда цело и всё рядом с ним и сзади
function Mine:damageShapes(shapes, dmg, out, tally, stand, ahead)
	local lo, hi = SkillShapes.bounds(shapes)
	local x0, y1, z0 = self:cellAt(lo)
	local x1, y0, z1 = self:cellAt(hi)
	local list = {}
	local first = shapes[1].a
	for y = math.max(y0, 0), math.min(y1, DEEP) do
		for z = math.max(z0, 0), math.min(z1, N - 1) do
			for x = math.max(x0, 0), math.min(x1, N - 1) do
				local p = self:pos(x, y, z)
				if not SkillShapes.spared(stand, ahead, p) and SkillShapes.hits(shapes, p, 1, false) then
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
		-- разлом World Splitter выламывает породу целиком, какой бы крепкой она ни была
		local d = c and (shapes[1].chasm and c.kind == "rock" and c.hp or SkillShapes.capped(tally, c.k, dmg)) or 0
		if d > 0 then
			self:damage(c, d, out)
		end
	end
end

-- комнатка, куда приезжает лифт
function Mine:chamber(y0)
	if y0 <= 0 then
		return self:spawnCFrame()
	end
	y0 = math.min(y0, DEEP - 3)
	self:look(y0)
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

-- у мостика, лицом к шахте
function Mine:spawnCFrame()
	self:look(0)
	local p = self.org - self.dir * 40 + Vector3.new(0, 4, 0)
	return CFrame.lookAt(p, self.org + Vector3.new(0, 4, 0))
end

function Mine:destroy()
	Signs.set(self.slot, nil)
	self.folder:Destroy()
	Map.free(self.slot)
end

return Mine
