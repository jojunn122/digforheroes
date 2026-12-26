-- Мировые боссы на арене Ironclad Fortress: Morrow, the Crimson King и Coral Colossus, приходят по очереди (Balance.WBBosses).
-- Бьют все игроки сервера вместе. Здесь сам бой и скиллы колосса, скиллы Morrow лежат в Morrow.luau.
-- Модуль не знает про Players: всё общение через hooks, поэтому бой можно прогнать в тесте ботами.
-- hooks: pos(key) -> Vector3?, send(key, ...), push(key, Vector3), down(key), out(key),
--        reward(key, share, n, survived), maxHp(key), power(key), portal (деталь портала с табличкой)
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)
local SkillShapes = require(Shared.SkillShapes)
local Mine = require(script.Parent.Mine)
local Morrow = require(script.Parent.Morrow)

local B = Balance.WB
local TICK = 0.1

local WB = {}
WB.__index = WB

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-------------------------------------------------------------------------------
-- Арена: каменная площадь, стены с бастионами и пушками, флаги, маяк, причалы с кораблями, море
local function buildArena(c)
	local f = Instance.new("Folder")
	f.Name = "Fortress"
	local block = Mine.block
	local stone, dark, sand = Color3.fromHex("8C8F94"), Color3.fromHex("5C6066"), Color3.fromHex("C9B48A")
	local teal, gold = Color3.fromHex("1FC7B6"), Color3.fromHex("FFCF33")
	local R = B.Plaza
	local function cyl(size, cf, color, mat)
		local p = block(f, size, cf * CFrame.Angles(0, 0, math.pi / 2), color, mat)
		p.Shape = Enum.PartType.Cylinder
		return p
	end
	-- море вокруг
	local sea = block(f, Vector3.new(900, 1, 900), CFrame.new(c + Vector3.new(0, -7, 0)), Color3.fromHex("1E7FB8"), Enum.Material.Glass)
	sea.Transparency, sea.CanCollide, sea.CastShadow = 0.15, false, false
	block(f, Vector3.new(900, 2, 900), CFrame.new(c + Vector3.new(0, -40, 0)), Color3.fromHex("0E3550"), Enum.Material.Sand).CanCollide = false
	-- основание острова и площадь
	cyl(Vector3.new(30, (R + 26) * 2, (R + 26) * 2), CFrame.new(c + Vector3.new(0, -16, 0)), dark, Enum.Material.Rock)
	cyl(Vector3.new(6, R * 2 + 30, R * 2 + 30), CFrame.new(c + Vector3.new(0, -3, 0)), stone, Enum.Material.Cobblestone)
	-- узор: светлые кольца плит и роза ветров
	for i, rr in { R - 4, R * 0.62, R * 0.3 } do
		local ring = cyl(Vector3.new(0.2, rr * 2, rr * 2), CFrame.new(c + Vector3.new(0, 0.02 + i * 0.01, 0)), i % 2 == 1 and Color3.fromHex("A7AAAF") or stone, Enum.Material.Slate)
		ring.CanCollide = false
	end
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local p = block(f, Vector3.new(1.2, 0.2, R * (i % 2 == 0 and 0.55 or 0.35)), CFrame.new(c + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -R * (i % 2 == 0 and 0.275 or 0.175)), teal, Enum.Material.Neon)
		p.CanCollide = false
	end
	-- стена кругом из сегментов с зубцами
	local wallR, n = R + 10, 40
	for i = 1, n do
		local a = i / n * math.pi * 2
		local cf = CFrame.new(c) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -wallR)
		local len = wallR * 2 * math.pi / n + 0.6
		local gate = i == n / 2 -- проход к причалам на юге
		if not gate then
			block(f, Vector3.new(len, 14, 6), cf * CFrame.new(0, 7, 0), stone, Enum.Material.Brick)
			if i % 2 == 0 then
				block(f, Vector3.new(len * 0.5, 3, 6), cf * CFrame.new(0, 15.5, 0), stone, Enum.Material.Brick)
			end
		else
			block(f, Vector3.new(len, 4, 6), cf * CFrame.new(0, 18, 0), dark, Enum.Material.Brick)
		end
		-- невидимая стена повыше, чтобы не выпрыгнуть в море
		if not gate then
			block(f, Vector3.new(len, 70, 2), cf * CFrame.new(0, 45, 0), stone).Transparency = 1
		end
	end
	-- бастионы с пушками и флагами
	for i = 0, 7 do
		local a = (i + 0.5) / 8 * math.pi * 2
		local base = CFrame.new(c) * CFrame.Angles(0, a, 0) * CFrame.new(0, 0, -(wallR + 4))
		cyl(Vector3.new(20, 18, 18), base * CFrame.new(0, 10, 0), dark, Enum.Material.Brick)
		local top = base * CFrame.new(0, 20, 0)
		block(f, Vector3.new(16, 1, 16), top, stone, Enum.Material.Slate)
		-- пушка смотрит наружу
		local gun = top * CFrame.new(0, 2, -2)
		block(f, Vector3.new(2.6, 1.4, 4), gun * CFrame.new(0, -0.6, 0.8), Color3.fromHex("6B4A2F"), Enum.Material.Wood)
		for _, x in { -1.5, 1.5 } do
			cyl(Vector3.new(0.6, 2.2, 2.2), gun * CFrame.new(x, -0.8, 0.8) * CFrame.Angles(0, math.pi / 2, 0), Color3.fromHex("4A3220"), Enum.Material.Wood)
		end
		local barrel = block(f, Vector3.new(1.6, 1.6, 5.5), gun * CFrame.new(0, 0.6, -1.2) * CFrame.Angles(math.rad(8), 0, 0), Color3.fromHex("2B2E33"), Enum.Material.Metal)
		barrel.Shape = Enum.PartType.Cylinder
		barrel.Size = Vector3.new(5.5, 1.6, 1.6)
		barrel.CFrame = gun * CFrame.new(0, 0.6, -1.2) * CFrame.Angles(0, math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(8))
		-- флаг: бирюзовая волна на тёмно-синем
		block(f, Vector3.new(0.5, 12, 0.5), top * CFrame.new(5, 6, 5), Color3.fromHex("5A3A1E"), Enum.Material.Wood)
		block(f, Vector3.new(0.2, 3, 5), top * CFrame.new(5, 10.5, 7.5), Color3.fromHex("1B2B4A"), Enum.Material.Fabric)
		block(f, Vector3.new(0.25, 0.8, 4), top * CFrame.new(5, 10.3, 7.5), i % 2 == 0 and teal or gold, Enum.Material.Fabric)
	end
	-- маяк на севере за стеной
	local lh = CFrame.new(c + Vector3.new(0, 0, -(wallR + 34)))
	cyl(Vector3.new(14, 26, 26), lh * CFrame.new(0, -6, 0), dark, Enum.Material.Rock)
	for k = 0, 5 do
		local tower = block(f, Vector3.new(8, 9 - k * 0.4, 9 - k * 0.4), lh * CFrame.new(0, 5 + k * 8, 0) * CFrame.Angles(0, 0, math.pi / 2), k % 2 == 0 and Color3.fromHex("F4F1EA") or Color3.fromHex("C8323C"), Enum.Material.Concrete)
		tower.Shape = Enum.PartType.Cylinder
	end
	local lamp = block(f, Vector3.new(5, 5, 5), lh * CFrame.new(0, 53, 0), Color3.fromHex("FFF2B0"), Enum.Material.Neon)
	lamp.Shape = Enum.PartType.Ball
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 60, 3, lamp.Color
	light.Parent = lamp
	block(f, Vector3.new(7, 1, 7), lh * CFrame.new(0, 50, 0), Color3.fromHex("2B2E33"), Enum.Material.Metal)
	block(f, Vector3.new(6, 3, 6), lh * CFrame.new(0, 57, 0), Color3.fromHex("2B2E33"), Enum.Material.Metal)
	-- причал на юге и корабли
	local dock = CFrame.new(c + Vector3.new(0, 0, wallR))
	block(f, Vector3.new(12, 1, 60), dock * CFrame.new(0, -0.5, 30), Color3.fromHex("8B6B4A"), Enum.Material.WoodPlanks)
	for z = 6, 58, 13 do
		for _, x in { -6.5, 6.5 } do
			block(f, Vector3.new(1, 9, 1), dock * CFrame.new(x, -4, z), Color3.fromHex("5A3A1E"), Enum.Material.Wood)
		end
	end
	for _, sx in { -1, 1 } do
		local ship = dock * CFrame.new(sx * 22, -4, 40) * CFrame.Angles(0, sx * 0.08, 0)
		block(f, Vector3.new(12, 6, 40), ship, Color3.fromHex("6B3F22"), Enum.Material.WoodPlanks)
		block(f, Vector3.new(10, 1, 38), ship * CFrame.new(0, 3.2, 0), Color3.fromHex("9C7444"), Enum.Material.WoodPlanks)
		local bow = block(f, Vector3.new(12, 6, 8), ship * CFrame.new(0, 0, -24) * CFrame.Angles(0, math.pi, 0), Color3.fromHex("6B3F22"), Enum.Material.WoodPlanks, "WedgePart")
		bow.CanCollide = false
		for k, z in { -8, 8 } do
			block(f, Vector3.new(0.9, 26, 0.9), ship * CFrame.new(0, 16, z), Color3.fromHex("4A3220"), Enum.Material.Wood)
			block(f, Vector3.new(14 - k * 2, 10, 0.3), ship * CFrame.new(0, 17, z + 0.6), Color3.fromHex("EFE6D2"), Enum.Material.Fabric)
		end
		block(f, Vector3.new(0.2, 2.4, 3.6), ship * CFrame.new(0, 30, -8), sx > 0 and teal or gold, Enum.Material.Fabric)
	end
	-- песчаная отмель у причала
	cyl(Vector3.new(3, 40, 40), CFrame.new(c + Vector3.new(36, -6.5, wallR + 20)), sand, Enum.Material.Sand)
	f.Parent = workspace
	return f
end

-------------------------------------------------------------------------------
function WB.new(hooks)
	local self = setmetatable({}, WB)
	self.hooks = hooks
	self.center = B.Center
	self.arena = buildArena(self.center)
	self.rng = Random.new()
	self.players = {} -- [key] = { hp, max, power, alive }
	self.dmg = {} -- [key] = урон за этот бой
	self.mobs, self.nextId = {}, 1
	self.pending, self.time, self.acc = {}, 0, 0
	self.state, self.timer = "wait", B.First
	self.statusAt = 0
	self.R = B.Plaza
	self.turn = 1 -- чья очередь прийти
	self.def = Balance.WBBosses[1]
	self:buildReturn()
	return self
end

-- портал на арене ведёт домой
function WB:buildReturn()
	local c = self.center + Vector3.new(0, 0, B.Plaza + 4)
	local f = self.arena
	local ring = Color3.fromHex("1FC7B6")
	for i = 0, 15 do
		local a = i / 16 * math.pi * 2
		local p = Mine.block(f, Vector3.new(1.2, 2.4, 1.2), CFrame.new(c + Vector3.new(math.cos(a) * 5, 6 + math.sin(a) * 5, 0)) * CFrame.Angles(0, 0, a), ring, Enum.Material.Neon)
		p.CanCollide = false
	end
	local core = Mine.block(f, Vector3.new(8, 8, 0.4), CFrame.new(c + Vector3.new(0, 6, 0)), Color3.fromHex("8FF7EE"), Enum.Material.Neon)
	core.Transparency, core.CanCollide = 0.5, false
	core.Name = "ReturnPortal"
	local prompt = Instance.new("ProximityPrompt")
	prompt.ActionText = "Go home"
	prompt.ObjectText = "Portal"
	prompt.KeyboardKeyCode = Enum.KeyCode.E
	prompt.HoldDuration = 0
	prompt.MaxActivationDistance = 12
	prompt.RequiresLineOfSight = false
	prompt:SetAttribute("Send", "leave")
	prompt.Parent = core
end

function WB:entry()
	local p = self.center + Vector3.new(self.rng:NextNumber(-10, 10), 4, B.Plaza - 8)
	return CFrame.lookAt(p, self.center + Vector3.new(0, 4, 0))
end

function WB:count(aliveOnly)
	local n = 0
	for _, pl in self.players do
		if not aliveOnly or pl.alive then
			n += 1
		end
	end
	return n
end

function WB:each(fn)
	for key, pl in self.players do
		fn(key, pl)
	end
end

function WB:sendAll(...)
	for key in self.players do
		self.hooks.send(key, ...)
	end
end

function WB:canJoin()
	return self.state == "fight" or self.timer <= B.Lobby
end

-- сила, от которой считается здоровье: средняя у всех, кто пришёл в этот бой
function WB:avgPower()
	local sum, n = 0, 0
	for _, v in self.powers or {} do
		sum += v
		n += 1
	end
	return n > 0 and sum / n or 0
end

function WB:fullHp(n)
	return Balance.wbHp(math.max(1, n), self:avgPower()) * self.def.hp
end

function WB:rescale()
	local m = self.boss
	if not m then
		return
	end
	local n = 0
	for _ in self.powers do
		n += 1
	end
	local max = self:fullHp(math.max(n, self.peak or 1))
	if max ~= m.max then
		m.hp = m.hp * max / m.max
		m.max = max
		self:sendAll("dHit", m.id, 0, m.hp, false, m.max)
	end
end

function WB:join(key)
	if self.players[key] or not self:canJoin() then
		return false
	end
	local max = self.hooks.maxHp(key)
	self.players[key] = { hp = max, max = max, alive = true, safe = self.time + B.JoinSafe }
	self.powers = self.powers or {}
	self.powers[key] = self.hooks.power(key)
	self.peak = math.max(self.peak or 0, self:count())
	self.hooks.send(key, "dStart", { wb = true, center = self.center, hp = max, name = self.def.name, boss = self.def.id })
	-- показать уже живых мобов
	for _, m in self.mobs do
		self.hooks.send(key, "dSpawn", { id = m.id, kind = m.kind, pos = m.pos, hp = m.hp, max = m.max, scale = m.scale, name = m.name })
	end
	if self.boss then
		self.hooks.send(key, "wbPhase", self.phase or 1, self.rage == true, true)
		if self.shielded then
			self.hooks.send(key, "wbShield", true)
		end
	end
	self:rescale()
	return true
end

-- вышел сам, умер или ушёл с сервера
function WB:leave(key)
	local pl = self.players[key]
	if not pl then
		return
	end
	self.players[key] = nil
	self.hooks.send(key, "dGone")
	self:checkWipe()
end

-- все бойцы на арене пали: босс восстанавливает здоровье
function WB:checkWipe()
	if self.state ~= "fight" or not self.boss then
		return
	end
	if self:count(true) == 0 then
		local m = self.boss
		self.dmg, self.powers, self.peak = {}, {}, 0
		for key in self.players do
			self.powers[key] = self.hooks.power(key)
		end
		self.peak = self:count()
		m.max = self:fullHp(self.peak)
		m.hp = m.max
		for id, mob in self.mobs do
			if mob ~= m then
				self.mobs[id] = nil
				self:sendAll("dHit", id, 0, 0, false)
			end
		end
		self.pending = {}
		self.guardTill = nil
		self:shield()
		self:setPhase(1, false)
		self:sendAll("dHit", m.id, 0, m.hp, false, m.max)
	end
end

-- intro: столько секунд идёт сцена выхода. Кто войдёт позже, её не увидит (join её не шлёт)
function WB:spawnMob(kind, pos, hp, scale, name, intro)
	local m = { id = self.nextId, kind = kind, pos = pos, hp = hp, max = hp, scale = scale, name = name, alive = true, cd = 1, dir = Vector3.new(0, 0, 1) }
	self.nextId += 1
	self.mobs[m.id] = m
	self:sendAll("dSpawn", { id = m.id, kind = kind, pos = pos, hp = hp, max = hp, scale = scale, name = name, intro = intro })
	return m
end

function WB:spawnBoss()
	self.state = "fight"
	self.dmg, self.powers = {}, {}
	for key in self.players do
		self.powers[key] = self.hooks.power(key)
	end
	self.peak = self:count()
	local def = self.def
	self.boss = self:spawnMob(def.kind, self.center + Vector3.new(0, 0, -B.Plaza * 0.45), self:fullHp(self.peak), def.scale, def.name, def.intro)
	self.boss.cd = 3
	if def.intro then
		-- выход со сценой: пока она идёт, его не ранить, и он никого не трогает
		self.boss.busy, self.boss.cd = self.time + def.intro, 0.5
		for key in self.players do
			self:protect(key, def.intro + 0.5)
		end
	end
	self.guardTill, self.shielded, self.last, self.since = def.intro and self.time + def.intro or nil, false, nil, 99
	self.fightTime = 0
	self.phase, self.rage = 1, false
	self:sendAll("wbPhase", 1, false)
end

function WB:setPhase(phase, rage)
	if phase ~= self.phase or rage ~= self.rage then
		local up = phase > self.phase
		self.phase, self.rage = phase, rage
		self:sendAll("wbPhase", phase, rage)
		if up and self.def.guard and self.boss then
			self:wake()
		elseif rage then
			self.since = 99
		end
		self.ultIn, self.hush = 0, nil
	end
end

-- смена фазы у Morrow: встаёт на колено, его не ранить, потом рёв отбрасывает всех. Урона от рёва нет
function WB:wake()
	local m, def, fight = self.boss, self.def, self.fightId
	self.guardTill, self.since = self.time + def.guard, 99
	m.busy, m.cd = self.guardTill, 0.6
	self:later(def.guard * 0.5, function()
		if self.fightId ~= fight or not m.alive then
			return
		end
		for key in self.players do
			local p = self.hooks.pos(key)
			local d = p and flat(p - m.pos)
			if d and d.Magnitude < 45 then
				self.hooks.push(key, (d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, 1)) * def.push * (1 - d.Magnitude / 60) + Vector3.new(0, 30, 0))
			end
		end
	end)
end

-- команда жива: по боссу проходит только часть урона
function WB:shield()
	local on = false
	for _, mob in self.mobs do
		on = on or mob.guard == true and mob.alive
	end
	if on ~= (self.shielded == true) then
		self.shielded = on
		self:sendAll("wbShield", on)
	end
end

-------------------------------------------------------------------------------
-- урон по игрокам
function WB:protect(key, t)
	local pl = self.players[key]
	if pl then
		pl.safe = math.max(pl.safe, self.time + t)
	end
end
-- катсцену пропустили: защита не дольше t секунд от этого мига
function WB:unprotect(key, t)
	local pl = self.players[key]
	if pl then
		pl.safe = math.min(pl.safe, self.time + math.max(0, t))
	end
end
function WB:hurt(key, frac, push)
	local pl = self.players[key]
	if not pl or not pl.alive or self.time < pl.safe then
		return
	end
	if self.hooks.guard and self.hooks.guard(key) then
		return -- именная реликвия Selka: удар прошёл мимо
	end
	local dmg = pl.max * frac
	if self.hooks.braced and self.hooks.braced(key) then
		dmg *= Balance.CastGuard -- посреди скилла герой стоит и увернуться не может
	end
	pl.hitAt = self.time
	pl.hp = math.max(0, pl.hp - dmg)
	self.hooks.send(key, "dHp", pl.hp, pl.max, dmg)
	if push then
		self.hooks.push(key, push)
	end
	if pl.hp <= 0 then
		pl.alive = false
		self.players[key] = nil
		self.hooks.send(key, "dGone")
		self.hooks.down(key)
		self:checkWipe()
		return
	end
	-- именная реликвия Bramble: семечко проросло
	local heal = self.hooks.mend and self.hooks.mend(key, pl.hp / pl.max) or 0
	if heal > 0 then
		pl.hp = math.min(pl.max, pl.hp + pl.max * heal)
		self.hooks.send(key, "dHp", pl.hp, pl.max)
	end
end

-- урон по боссу и крабам
function WB:hurtMob(key, m, dmg)
	if not m.alive or self.state ~= "fight" then
		return
	end
	local crit = self.rng:NextNumber() < 0.1
	if crit then
		dmg *= 2
	end
	if m == self.boss then
		if self.guardTill and self.time < self.guardTill then
			return self:sendAll("dHit", m.id, 0, m.hp, false)
		end
		dmg *= self.shielded and self.def.shield or 1
	end
	dmg = math.min(dmg, m.hp)
	m.hp -= dmg
	if m == self.boss then
		self.dmg[key] = (self.dmg[key] or 0) + dmg
	end
	self:sendAll("dHit", m.id, dmg, math.max(0, m.hp), crit)
	if m.hp <= 0 then
		m.alive = false
		self.mobs[m.id] = nil
		if m == self.boss then
			self:win()
		else
			self:shield()
		end
	end
end

function WB:melee(key, pos, dmg)
	if not self.players[key] or not pos then
		return
	end
	for _, m in table.clone(self.mobs) do
		if flat(m.pos - pos).Magnitude < 9 + m.scale * 2 then
			self:hurtMob(key, m, dmg)
		end
	end
end

function WB:skill(key, shapes, dmg, tally)
	if not self.players[key] then
		return
	end
	for _, m in table.clone(self.mobs) do
		local d = SkillShapes.hits(shapes, m.pos, 1.5 * m.scale, true) and SkillShapes.capped(tally, m.id, dmg) or 0
		if d > 0 then
			self:hurtMob(key, m, d)
		end
		local to = m.alive and SkillShapes.pull(shapes, m, self.boss)
		if to then
			m.pos = to
		end
		local hold = m.alive and SkillShapes.pin(shapes, m, self.boss)
		if hold then
			m.busy = math.max(m.busy or 0, self.time + hold)
		end
	end
end

function WB:later(t, fn)
	table.insert(self.pending, { at = self.time + t, fn = fn })
end

-------------------------------------------------------------------------------
-- удар с предупреждением: красная зона горит tele секунд, потом урон всем, кто внутри
-- group: общий список задетых для многоударных скиллов, чтобы один скилл бил игрока один раз
-- o: что ещё знать рисунку (client/Crimson)
function WB:strike(shapes, tele, frac, name, kind, push, group, o)
	local m = self.boss
	if not m then
		return
	end
	self:sendAll("dCast", m.id, shapes, self.def.element, kind or "smash", name or "", tele, 1, o)
	local fight = self.fightId
	self:later(tele, function()
		if self.fightId ~= fight or not m.alive then
			return
		end
		for key in table.clone(self.players) do
			local p = self.hooks.pos(key)
			if p and SkillShapes.hits(shapes, p, 0.5, true) and not (group and group[key]) then
				if group then
					group[key] = true
				end
				self:hurt(key, frac, push and push(p))
			end
		end
	end)
end

local function away(from, speed, up)
	return function(p)
		local d = flat(p - from)
		d = d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, 1)
		return d * speed + Vector3.new(0, up or 25, 0)
	end
end

function WB:targets()
	local list = {}
	for key in self.players do
		local p = self.hooks.pos(key)
		if p then
			table.insert(list, { key = key, pos = Vector3.new(p.X, self.center.Y, p.Z) })
		end
	end
	return list
end

function WB:onPlaza(p)
	local r = flat(p - self.center)
	if r.Magnitude > B.Plaza - 4 then
		r = r.Unit * (B.Plaza - 4)
	end
	return Vector3.new(self.center.X + r.X, self.center.Y, self.center.Z + r.Z)
end

function WB:randomSpot(near, spread)
	local a = self.rng:NextNumber() * math.pi * 2
	local d = self.rng:NextNumber() * spread
	return self:onPlaza((near or self.center) + Vector3.new(math.cos(a) * d, 0, math.sin(a) * d))
end

-- сам скилл: собирает фигуры и ставит удары. Возвращает, сколько секунд он длится
function WB:cast(i, target, tele)
	local s, m = self.def.skills[i], self.boss
	if self.def.id == "morrow" then
		return Morrow.cast(self, s, target, tele)
	end
	local from = Vector3.new(m.pos.X, self.center.Y, m.pos.Z)
	local to = target and target.pos or self.center
	local dir = flat(to - from)
	dir = dir.Magnitude > 0.1 and dir.Unit or Vector3.new(0, 0, 1)
	local id = s.id
	local group = {}
	if id == "anchor" then
		self:strike({ { a = to, r = s.r } }, tele, s.frac, s.name)
	elseif id == "sweep" then
		self:strike({ { a = from, r = s.r, inner = s.inner } }, tele, s.frac, s.name, "storm")
	elseif id == "wave" then
		self:strike({ { a = from, b = from + dir * s.len, r = s.r } }, tele, s.frac, s.name, "beam", away(from, s.push))
	elseif id == "cannon" then
		-- залп с пушек на стенах: ядра падают у игроков по очереди
		local list = self:targets()
		for k = 1, s.n do
			local t = list[(k - 1) % math.max(1, #list) + 1]
			local spot = self:randomSpot(t and t.pos or to, 10)
			self:later((k - 1) * s.step, function()
				self:strike({ { a = spot, r = s.r } }, tele, s.frac, k == 1 and s.name or "", "meteor", nil, group)
			end)
		end
		return tele + s.n * s.step
	elseif id == "spikes" then
		for k = 1, s.n do
			local spot = self:onPlaza(from + dir * (8 + k * s.r * 1.5))
			self:later((k - 1) * s.step, function()
				self:strike({ { a = spot, r = s.r } }, tele, s.frac, k == 1 and s.name or "", "drill", nil, group)
			end)
		end
		return tele + s.n * s.step
	elseif id == "whirl" then
		-- водоворот в центре тянет к себе, потом бьёт
		local c = self.center
		for key in self.players do
			local p = self.hooks.pos(key)
			if p then
				local d = flat(c - p)
				if d.Magnitude > s.r then
					self.hooks.push(key, d.Unit * s.pull + Vector3.new(0, 12, 0))
				end
			end
		end
		self:strike({ { a = c, r = s.r } }, tele, s.frac, s.name, "storm")
	elseif id == "hook" then
		self:strike({ { a = from, b = from + dir * s.len, r = s.r } }, tele, s.frac, s.name, "beam", function(p)
			local d = flat(from - p)
			return (d.Magnitude > 0.1 and d.Unit or dir) * s.pull + Vector3.new(0, 20, 0)
		end)
	elseif id == "wreck" then
		local shapes = {}
		for _ = 1, s.n do
			table.insert(shapes, { a = self:randomSpot(nil, B.Plaza), r = s.r })
		end
		self:strike(shapes, tele, s.frac, s.name, "meteor")
	elseif id == "mines" then
		local shapes = {}
		for k, t in self:targets() do
			if k > s.n then
				break
			end
			table.insert(shapes, { a = self:randomSpot(t.pos, 6), r = s.r })
		end
		while #shapes < s.n do
			table.insert(shapes, { a = self:randomSpot(nil, B.Plaza), r = s.r })
		end
		-- мины горят долго, но не становятся короче с фазой
		self:strike(shapes, s.tele, s.frac, s.name)
		return 1.2
	elseif id == "crabs" then
		self:sendAll("dCast", m.id, {}, self.def.element, "smash", s.name, tele, 1)
		local fight = self.fightId
		self:later(tele, function()
			if self.fightId ~= fight then
				return
			end
			local alive = 0
			for _, mob in self.mobs do
				if mob.kind == "crab" then
					alive += 1
				end
			end
			for k = 1, math.max(0, s.n - alive) do
				local a = k / s.n * math.pi * 2
				local crab = self:spawnMob("crab", self:onPlaza(from + Vector3.new(math.cos(a), 0, math.sin(a)) * 18), m.max * B.CrabHp, 1.4, "Crab")
				crab.cd = 1.5
			end
		end)
	elseif id == "ink" then
		self:sendAll("ink", s.dur)
		local shapes = {}
		for _, t in self:targets() do
			table.insert(shapes, { a = t.pos, r = s.r })
		end
		if #shapes > 0 then
			self:strike(shapes, tele, s.frac, s.name)
		end
	elseif id == "roar" then
		self:strike({ { a = from, r = s.r } }, tele, s.frac, s.name, "storm", away(from, s.push, 35))
	end
	return tele
end

-- выбрать следующую атаку по фазе
function WB:think()
	local m = self.boss
	local phase = self.phase
	local count = 1
	if self.rng:NextNumber() < B.ComboChance[phase] then
		count = self.rng:NextInteger(2, B.Combo[phase])
	end
	local list = self:targets()
	local SK, many = self.def.skills, self.def.count[phase]
	local fight = self.fightId
	local t = 0
	-- удар ярости: первым в ней и потом раз в ultEvery ударов, всегда один, без связки
	local ult
	if self.rage and self.def.ult then
		self.ultIn = (self.ultIn or 0) - 1
		if self.ultIn < 0 then
			for k, s in SK do
				ult = s.id == self.def.ult and k or ult
			end
			count, self.ultIn = 1, self.def.ultEvery
		end
	end
	for _ = 1, count do
		local i
		repeat
			i = self.rng:NextInteger(1, many)
			-- вторую свиту поверх живой не зовёт
		until i ~= self.last and not (SK[i].id == "crew" and self.shielded) or many == 1
		i = ult or i
		-- главный скилл босса: первым в каждой фазе и не реже, чем раз в every ударов
		self.since = (self.since or 0) + 1
		if self.def.first and not ult and self.since > (self.def.every or 5) then
			for k = 1, many do
				i = SK[k].id == self.def.first and k or i
			end
		end
		if SK[i].id == self.def.first then
			self.since = 0
		end
		self.last = i
		local target = list[self.rng:NextInteger(1, math.max(1, #list))]
		local tele = math.max(B.MinTele, SK[i].tele * B.TeleMult[phase])
		self:later(t, function()
			-- пока меняет фазу, связку бросает
			if m.alive and self.fightId == fight and not (self.guardTill and self.time < self.guardTill) then
				-- цель могла убежать: целимся туда, где она сейчас
				local p = target and self.hooks.pos(target.key)
				self:cast(i, p and { pos = Vector3.new(p.X, self.center.Y, p.Z) } or target, tele)
			end
		end)
		t += Balance.wbLong(SK[i], tele, phase) + 0.35
	end
	m.busy = self.time + t
	m.cd = t + (self.rage and B.RageGap or B.Gap[phase])
	if ult then
		self.hush = self.time + t -- гром сверху в это время молчит: уворачиваться и так есть от чего
	end
end

-------------------------------------------------------------------------------
function WB:win()
	local fight = self.fightId
	self.state, self.timer = "wait", B.Every
	self.turn = self.turn % #Balance.WBBosses + 1
	self.guardTill, self.shielded = nil, false
	self.boss = nil
	self.fightId = (self.fightId or 0) + 1
	self.pending = {}
	for id in table.clone(self.mobs) do
		self.mobs[id] = nil
	end
	local total = 0
	for _, d in self.dmg do
		total += d
	end
	local n = 0
	for _ in self.dmg do
		n += 1
	end
	for key, d in self.dmg do
		if d > 0 then
			local survived = self.players[key] ~= nil
			self.hooks.reward(key, d / math.max(total, 1), n, survived, self.def)
		end
	end
	self.dmg, self.powers, self.peak = {}, {}, 0
	local keys = {}
	for key in self.players do
		table.insert(keys, key)
	end
	self:later(self.def.out or B.Out, function()
		if self.fightId ~= fight + 1 then
			return
		end
		for _, key in keys do
			if self.players[key] then
				self.players[key] = nil
				self.hooks.send(key, "dGone")
				self.hooks.out(key)
			end
		end
	end)
	return fight
end

-- кнопка TEST в Studio: босс прямо сейчас. id: какой именно ("morrow" | "colossus"), без него по очереди
function WB:spawnNow(id)
	if self.state == "wait" then
		for i, b in Balance.WBBosses do
			if b.id == id then
				self.turn = i
			end
		end
		self.def = Balance.WBBosses[self.turn]
		self.timer = 0
	end
end

function WB:status()
	local portal = self.hooks.portal
	local label = portal and portal:FindFirstChild("Timer", true)
	if not label then
		return
	end
	if self.state == "fight" then
		local m = self.boss
		label.Text = string.format("FIGHT NOW! %d%%", m and math.ceil(m.hp / m.max * 100) or 0)
	else
		local t = math.max(0, math.ceil(self.timer))
		label.Text = (t <= B.Lobby and "OPEN! " or "Next in ") .. string.format("%d:%02d", t // 60, t % 60)
	end
	local title = portal:FindFirstChild("Title", true)
	if title then
		title.Text = Balance.WBBosses[self.state == "fight" and table.find(Balance.WBBosses, self.def) or self.turn].short:upper()
	end
	portal:SetAttribute("BossIn", math.max(0, math.ceil(self.timer)))
	portal:SetAttribute("BossUp", self.state == "fight")
end

function WB:step(dt)
	self.acc += dt
	if self.acc < TICK then
		return
	end
	local step = math.min(self.acc, 0.3)
	self.acc = 0
	self.time += step
	if self.time >= self.statusAt then
		self.statusAt = self.time + 1
		self:status()
	end
	-- сначала забираем всё, что пора делать: удары могут добавлять новые или чистить очередь
	local due, keep = {}, {}
	for _, p in self.pending do
		table.insert(self.time >= p.at and due or keep, p)
	end
	self.pending = keep
	for _, p in due do
		p.fn()
	end
	if self.state == "wait" then
		-- победители ещё стоят на площади: имя следующего меняем, когда портал откроется снова
		if self.timer <= B.Lobby then
			self.def = Balance.WBBosses[self.turn]
		end
		self.timer -= step
		if self.timer <= 0 then
			self.fightId = (self.fightId or 0) + 1
			self:spawnBoss()
		end
		return
	end
	local m = self.boss
	if not m then
		return
	end
	self.fightTime += step
	-- кто давно не получал урона, понемногу лечится
	for key, pl in self.players do
		if pl.alive and pl.hp < pl.max and self.time - (pl.hitAt or -99) > B.RegenDelay then
			pl.hp = math.min(pl.max, pl.hp + pl.max * B.Regen * step)
			pl.regenSent = (pl.regenSent or 0) + step
			if pl.regenSent >= 1 or pl.hp >= pl.max then
				pl.regenSent = 0
				self.hooks.send(key, "dHp", pl.hp, pl.max, 0)
			end
		end
	end
	-- фаза по здоровью
	local frac = m.hp / m.max
	self:setPhase(frac > B.Phase2 and 1 or frac > B.Phase3 and 2 or 3, frac < B.Rage)
	local list = self:targets()
	if #list == 0 then
		return
	end
	-- в ярости сверху всё время сыплются обломки
	if self.rage and self.time >= (self.hush or 0) then
		self.debrisIn = (self.debrisIn or 0) - step
		if self.debrisIn <= 0 then
			self.debrisIn = B.RageDebris
			local t = list[self.rng:NextInteger(1, #list)]
			self:strike({ { a = self:randomSpot(t.pos, 14), r = B.DebrisR } }, math.max(B.MinTele, 1.2 * B.TeleMult[3]), B.DebrisFrac, "", "meteor")
		end
	end
	local speed = self.def.speed * (self.rage and B.RageSpeed or 1)
	local pos = {}
	-- время команды вышло: матросы уходят сами
	for id, mob in table.clone(self.mobs) do
		if mob.till and self.time >= mob.till then
			mob.alive, self.mobs[id] = false, nil
			self:sendAll("dHit", id, 0, 0, false)
			self:shield()
		end
	end
	for _, mob in self.mobs do
		-- ближайшая цель
		local best, bd
		for _, t in list do
			local d = flat(t.pos - mob.pos).Magnitude
			if not bd or d < bd then
				best, bd = t, d
			end
		end
		local d = flat(best.pos - mob.pos)
		if d.Magnitude > 0.1 then
			mob.dir = d.Unit
		end
		mob.cd -= step
		if mob == m then
			if not m.busy or self.time >= m.busy then
				m.busy = nil
				if bd > 16 then
					m.pos = self:onPlaza(m.pos + mob.dir * math.min(speed * step, bd - 16))
				end
				if m.cd <= 0 then
					self:think()
				end
			end
		else
			-- краб или матрос бежит к ближайшему и бьёт
			local near = 4
			if bd > near then
				mob.pos = self:onPlaza(mob.pos + mob.dir * math.min(13 * step, bd - near + 0.1))
			elseif mob.cd <= 0 then
				mob.cd = 1.4
				self:sendAll("dAtk", mob.id)
				local key = best.key
				self:later(0.35, function()
					local p = self.hooks.pos(key)
					if mob.alive and p and flat(p - mob.pos).Magnitude < near + 4 then
						self:hurt(key, B.CrabFrac)
					end
				end)
			end
		end
		table.insert(pos, mob.id)
		table.insert(pos, math.floor(mob.pos.X * 10) / 10)
		table.insert(pos, math.floor(mob.pos.Z * 10) / 10)
	end
	if #pos > 0 and self.hooks.sendPos then
		for key in self.players do
			self.hooks.sendPos(key, pos)
		end
	end
end

return WB
