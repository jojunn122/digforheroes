-- Данж: 3 волны мобов и босс, который дерётся скиллами того героя, которого ты освобождаешь.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.Heroes)
local SkillShapes = require(Shared.SkillShapes)
local Mine = require(script.Parent.Mine)

local Dungeon = {}
Dungeon.__index = Dungeon

local ARENA = 104
Dungeon.ARENA = ARENA -- нужна боту в tests/bot.luau
local TICK = 0.1

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

local function buildArena(center, hero)
	local el = Heroes.Elements[hero.element]
	local f = Instance.new("Folder")
	f.Name = "Arena"
	local dark = el[1]:Lerp(Color3.fromHex("3A3850"), 0.8)
	local block = Mine.block
	block(f, Vector3.new(ARENA, 4, ARENA), CFrame.new(center - Vector3.new(0, 2, 0)), dark, Enum.Material.Slate)
	-- узор на полу
	for i = 0, 23 do
		local a = i / 24 * math.pi * 2
		local p = block(f, Vector3.new(8.2, 0.2, 0.7), CFrame.new(center + Vector3.new(math.cos(a) * 30, 0.02, math.sin(a) * 30)) * CFrame.Angles(0, -a + math.pi / 2, 0), el[1], Enum.Material.Neon)
		p.CanCollide = false
	end
	local half = ARENA / 2
	for _, s in { -1, 1 } do
		block(f, Vector3.new(ARENA + 8, 26, 4), CFrame.new(center + Vector3.new(0, 11, s * (half + 2))), dark, Enum.Material.Cobblestone)
		block(f, Vector3.new(4, 26, ARENA), CFrame.new(center + Vector3.new(s * (half + 2), 11, 0)), dark, Enum.Material.Cobblestone)
		block(f, Vector3.new(ARENA, 0.6, 0.6), CFrame.new(center + Vector3.new(0, 22, s * (half - 0.2))), el[1], Enum.Material.Neon)
		block(f, Vector3.new(0.6, 0.6, ARENA), CFrame.new(center + Vector3.new(s * (half - 0.2), 22, 0)), el[1], Enum.Material.Neon)
		-- невидимые стены повыше, чтобы никто не выпрыгнул
		for _, w in { { Vector3.new(ARENA + 8, 80, 4), Vector3.new(0, 64, s * (half + 2)) }, { Vector3.new(4, 80, ARENA), Vector3.new(s * (half + 2), 64, 0) } } do
			block(f, w[1], CFrame.new(center + w[2]), dark).Transparency = 1
		end
		for _, t in { -1, 1 } do
			for _, k in { 0.42, 0.9 } do
				local pos = center + Vector3.new(s * half * 0.9, 0, t * half * k)
				block(f, Vector3.new(5, 20, 5), CFrame.new(pos + Vector3.new(0, 10, 0)), dark:Lerp(Color3.new(1, 1, 1), 0.12), Enum.Material.Marble)
				local orb = block(f, Vector3.new(3.4, 3.4, 3.4), CFrame.new(pos + Vector3.new(0, 22.5, 0)) * CFrame.Angles(0.6, 0.6, 0), el[1], Enum.Material.Neon)
				local l = Instance.new("PointLight")
				l.Range, l.Brightness, l.Color = 40, 1.6, el[1]
				l.Parent = orb
			end
		end
	end
	f.Parent = workspace.Arenas
	return f
end

-- opts: player, slot, hero, blockHp, worldIdx, maxHp, easy, send(type, ...), pos(list), finish(win)
function Dungeon.new(opts)
	local self = setmetatable({}, Dungeon)
	self.o = opts
	self.hero = opts.hero
	self.center = Vector3.new(opts.slot * 500, 1400, 4000)
	self.arena = buildArena(self.center, opts.hero)
	self.mobs, self.nextId, self.wave = {}, 1, 0
	self.waves = opts.easy and 2 or 3
	self.hp, self.maxHp = opts.maxHp, opts.maxHp
	self.rng = Random.new()
	self.acc, self.wait, self.time = 0, 2, 0
	self.pending = {}
	return self
end

function Dungeon:entry()
	return CFrame.lookAt(self.center + Vector3.new(0, 4, 40), self.center + Vector3.new(0, 4, 0))
end

function Dungeon:spawnMob(kind, pos, hp, dmg, speed, scale)
	local m = {
		id = self.nextId, kind = kind, pos = pos, hp = hp, max = hp, dmg = dmg, speed = speed, scale = scale,
		cd = 1 + self.rng:NextNumber(), dir = Vector3.new(0, 0, 1), alive = true, turn = 1,
	}
	self.nextId += 1
	self.mobs[m.id] = m
	self.o.send("dSpawn", { id = m.id, kind = kind, pos = pos, hp = hp, max = hp, scale = scale })
	return m
end

function Dungeon:nextWave()
	self.wave += 1
	local rank = self.hero.rarity
	local b = self.o.blockHp
	local w = self.o.worldIdx
	local easy = self.o.easy
	local tough = 1 + 0.35 * (w - 1)
	local boss = self.wave > self.waves
	self.hp = math.min(self.maxHp, self.hp + self.maxHp * (self.wave == 1 and 1 or 0.35))
	self.o.send("dWave", { wave = self.wave, waves = self.waves, boss = boss, hp = self.hp, max = self.maxHp })
	if boss then
		local hp = b * (easy and 6 or 13) * (1 + 0.3 * (rank - 1))
		self.boss = self:spawnMob("boss", self.center + Vector3.new(0, 0, -30), hp, (easy and 11 or 16 + rank * 2) * tough, 11 + rank * 0.5, 2.1 + rank * 0.08)
		self.boss.cd = 2.2
	else
		local n = (easy and 2 or 3) + self.wave
		for i = 1, n do
			local a = i / n * math.pi * 2 + self.rng:NextNumber()
			local golem = self.wave >= 2 and i % 3 == 0
			local pos = self.center + Vector3.new(math.cos(a) * 30, 0, math.sin(a) * 26 - 8)
			self:spawnMob(golem and "golem" or (i % 2 == 0 and "imp" or "slime"), pos,
				b * (golem and 2.3 or 0.9) * (easy and 0.7 or 1), (golem and 10 or 5) * tough, golem and 8 or 13, golem and 1.5 or 1)
		end
	end
end

function Dungeon:root()
	local ch = self.o.player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

function Dungeon:hurtPlayer(dmg)
	if self.done or self.hp <= 0 or os.clock() < (self.safeUntil or 0) then
		return
	end
	if self.o.guard and self.o.guard() then
		return -- именная реликвия Selka: удар прошёл мимо
	end
	self.hp = math.max(0, self.hp - dmg)
	self.o.send("dHp", self.hp, self.maxHp, dmg)
	if self.hp <= 0 then
		return self:finish(false)
	end
	-- именная реликвия Bramble: семечко проросло
	local heal = self.o.mend and self.o.mend(self.hp / self.maxHp) or 0
	if heal > 0 then
		self.hp = math.min(self.maxHp, self.hp + self.maxHp * heal)
		self.o.send("dHp", self.hp, self.maxHp)
	end
end

function Dungeon:hurtMob(m, dmg)
	if not m.alive or self.done then
		return
	end
	local crit = self.rng:NextNumber() < 0.1
	if crit then
		dmg *= 2
	end
	m.hp -= dmg
	self.o.send("dHit", m.id, dmg, math.max(0, m.hp), crit)
	if m.hp <= 0 then
		m.alive = false
		self.mobs[m.id] = nil
		if m == self.boss then
			self:finish(true)
		elseif next(self.mobs) == nil then
			self.wait = 1.6
		end
	end
end

-- обычный удар игрока: все рядом
function Dungeon:melee(dmg)
	local root = self:root()
	if not root then
		return
	end
	for _, m in table.clone(self.mobs) do
		if flat(m.pos - root.Position).Magnitude < 9 + m.scale * 2 then
			self:hurtMob(m, dmg)
		end
	end
end


-- stun: столько секунд обычные мобы после удара стоят (босса не держит)
function Dungeon:skill(shapes, dmg, tally, stun)
	for _, m in table.clone(self.mobs) do
		local d = SkillShapes.hits(shapes, m.pos, 1.5 * m.scale, true) and SkillShapes.capped(tally, m.id, dmg) or 0
		if d > 0 then
			self:hurtMob(m, d)
			if stun and m ~= self.boss then
				m.busy = math.max(m.busy or 0, self.time + stun)
			end
		end
		local to = m.alive and SkillShapes.pull(shapes, m, self.boss)
		if to then
			m.pos = to
		end
	end
end

function Dungeon:later(t, fn)
	table.insert(self.pending, { at = self.time + t, fn = fn })
end

function Dungeon:bossCast(m, target)
	m.turn = m.turn % #self.hero.skills + 1
	local sk = self.hero.skills[m.turn]
	local radius = math.clamp(sk.radius, 9, 16)
	local from = Vector3.new(m.pos.X, self.center.Y, m.pos.Z)
	local to = Vector3.new(target.X, self.center.Y, target.Z)
	local shapes = SkillShapes.make(sk.kind, radius, from, to, self.rng, nil, sk)
	if sk.kind == "cannon" then
		shapes = { SkillShapes.make("cannon", 5.5, from, to, self.rng, 60)[1] }
	elseif sk.kind == "crescent" then
		-- у босса одна широкая линия, чтобы красная зона была цельной
		local s = SkillShapes.make("crescent", 6.5, from, to, self.rng, 60)[1]
		s.r = s.w
		shapes = { s }
	elseif sk.kind == "cross" then
		-- босс рывком достаёт дальше героя
		shapes = SkillShapes.make("cross", 9, from, to, self.rng, 26)
	elseif sk.kind == "lunge" then
		shapes = SkillShapes.make("lunge", 5, from, to, self.rng, 36)
	elseif sk.kind == "spikes" then
		shapes = SkillShapes.make("spikes", 15, from, to, self.rng)
	elseif sk.kind == "wail" then
		-- первая волна у ног босса, дальние приходят позже: от них можно отбежать
		shapes = SkillShapes.make("wail", 26, from, to, self.rng, nil, sk.waves)
	elseif sk.kind == "bubbles" then
		-- у босса пузыри летят насквозь: красная зона = полоса каждого пузыря
		shapes = SkillShapes.make("bubbles", 2.2, from, to, self.rng, 44, { n = 12 })
		for _, s in shapes do
			s.a, s.b = s.from, s.a
		end
	elseif sk.kind == "cloud" then
		shapes = SkillShapes.make("cloud", 13, from, to, self.rng, 60, { n = 8, bolt = 3.4, aim = 3 }, { to, to, to })
	elseif sk.kind == "skyfall" then
		shapes = SkillShapes.make("skyfall", 20, from, to, self.rng, nil, { n = 12, drop = 0.28 })
	elseif sk.kind == "seedling" then
		-- семя падает у игрока, растение бьёт вокруг, корни расходятся: от каждой красной зоны можно отойти
		shapes = SkillShapes.make("seedling", 3.2, from, to, self.rng, 60, { n = 6, root = 14, roots = 8 })
	elseif sk.kind == "harbor" then
		-- ядро шире, чем у героя, взрыв в конце линии
		shapes = SkillShapes.make("harbor", 4.5, from, to, self.rng, 70, { boom = 11, boomM = 4 })
	elseif sk.kind == "pips" then
		-- у босса меньше семян, но крупнее: каждую зону видно отдельно
		shapes = SkillShapes.make("pips", 3, from, to, self.rng, nil, { n = 12, spread = 9, last = 6, lastM = 3 })
	elseif sk.kind == "bonfire" then
		-- босс прыгает к игроку, пятка в землю. Пожар намного меньше арены: из него можно выйти
		shapes = SkillShapes.make("bonfire", 7, from, to, self.rng, 40, { ticks = 8, burn = 1.2, slamM = 4, ringM = 2 })
	elseif sk.kind == "cyclone" then
		-- торнадо вокруг босса. Игрока не тянет: от края можно отойти
		shapes = SkillShapes.make("cyclone", 11, from + Vector3.new(0, 2.5, 0), to, self.rng, nil, { n = 8, bloom = 1.4, lastM = 3 })
	elseif sk.kind == "suns" then
		-- три фаербола крупнее, чем у героя. Место падения видно заранее
		shapes = SkillShapes.make("suns", 6, from, to, self.rng, 60, { big = 9, side = 9, lastM = 2, emberM = 0.6 })
	elseif sk.kind == "slag" then
		-- лужи занимают малую часть арены: между ними и вокруг можно пройти
		shapes = SkillShapes.make("slag", 6.5, from, to, self.rng, 60, { pools = 5, pool = 3.4, ticks = 6, boomM = 4 })
	elseif sk.kind == "crawl" then
		-- босс-лужа ползёт по прямой через место, где стоит игрок: уходить вбок
		shapes = SkillShapes.make("crawl", 5, from + Vector3.new(0, 2.5, 0), to, self.rng, 46, { n = 10, rise = 1.8, lastM = 4 })
	elseif sk.kind == "rain" then
		shapes = SkillShapes.make("rain", 4.5, from, to, self.rng, nil, { n = 12, spread = 15, last = 7.5, lastM = 2.5, ticks = 3, pool = 3 })
	elseif sk.kind == "forge" then
		-- самый долгий красный круг: из него можно успеть выбежать
		shapes = SkillShapes.make("forge", 14, from, to, self.rng, 60, { slamM = 5, ringM = 2, pools = 6, pool = 4, ticks = 5 })
	elseif sk.kind == "needles" then
		-- иглы крупнее, но их меньше: каждую зону видно отдельно
		shapes = SkillShapes.make("needles", 7, from, to, self.rng, 60, { n = 10, needle = 3.4, slamM = 4, lastM = 3 })
	elseif sk.kind == "shoal" then
		-- круг у игрока, туда же прилетит глыба. Игрока не тянет
		shapes = SkillShapes.make("shoal", 7, from, to, self.rng, 60, { boom = 10, boomM = 3 })
	elseif sk.kind == "skerry" then
		-- босс взлетает и через полторы секунды падает туда, где стоял игрок
		shapes = SkillShapes.make("skerry", 12, from + Vector3.new(0, 2.5, 0), to, self.rng, nil, { rise = 8, landM = 3, hold = 1.5 })
	elseif sk.kind == "moonfall" then
		-- шаги бьют вокруг босса, луна летит в место, где стоял игрок: время выбежать есть
		shapes = SkillShapes.make("moonfall", 15, from + Vector3.new(0, 2.5, 0), to, self.rng, 60, { step = 7, stepUp = 3, cutM = 3, moonM = 7, ringM = 2, cut = 44 })
	elseif sk.kind == "airbreak" then
		-- шар летит через место, где стоял игрок: уходить вбок
		shapes = SkillShapes.make("airbreak", 7, from + Vector3.new(0, 2.5, 0), to, self.rng, 46, { orb = 4.5, boom = 10, firstM = 4, boomM = 5 })
	elseif sk.kind == "maelstrom" then
		-- торнадо стоит вокруг босса. Игрока не тянет: от края можно отойти
		shapes = SkillShapes.make("maelstrom", 11, from + Vector3.new(0, 2.5, 0), to, self.rng, nil, { n = 12, bloom = 1.4, lastM = 3 })
	elseif sk.kind == "tremor" then
		-- долго заносит ногу: красные круги видно заранее, успеваешь выбежать до первого удара
		shapes = SkillShapes.make("tremor", 12, from + Vector3.new(0, 2.5, 0), to, self.rng, nil, { wide = 1.5, lastM = 2 })
	elseif sk.kind == "tsunami" then
		-- волны идут по полосе через место, где стоял игрок: уходить вперёд или назад, время есть
		shapes = SkillShapes.make("tsunami", 13, from + Vector3.new(0, 2.5, 0), to, self.rng, 60, { side = 24, n = 4, punchM = 2, crashM = 7 })
	elseif sk.kind == "beam" then
		-- луч босса бьёт через всю арену
		local d = flat(to - from)
		d = d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, 1)
		shapes = { { a = from, b = from + d * 80, r = math.min(radius * 0.5, 7) } }
	end
	local delay = SkillShapes.bossDelay(sk.kind)
	local strikes = SkillShapes.strikes(shapes)
	m.busy = self.time + delay + strikes[#strikes].t + 0.4
	self.o.send("dCast", m.id, shapes, self.hero.element, sk.kind, sk.name, delay, m.turn)
	if sk.kind == "cross" or sk.kind == "lunge" or sk.kind == "bonfire" or sk.kind == "forge" then
		self:later(delay - 0.1, function()
			local d = flat((shapes[1].b or shapes[1].a) - m.pos)
			if m.alive and d.Magnitude > 5 then
				m.pos += d.Unit * (d.Magnitude - 5)
			end
		end)
	end
	if sk.kind == "skerry" then
		-- летит над ареной к месту падения
		local go = shapes[#shapes]
		for k = 1, 10 do
			self:later(delay + go.t * k / 10, function()
				if m.alive then
					m.pos += flat(go.a - m.pos) / (11 - k)
				end
			end)
		end
	end
	if sk.kind == "crawl" then
		-- босс сам едет вместе с лужей
		for _, s in shapes do
			if s.crawl then
				self:later(delay + s.t, function()
					if m.alive then
						m.pos = Vector3.new(s.b.X, m.pos.Y, s.b.Z)
					end
				end)
			end
		end
	end
	local dmg = m.dmg * ({ 1, 1.35, 1.6, 1.9 })[m.turn]
	for _, one in strikes do
		self:later(delay + one.t, function()
			local root = self:root()
			if m.alive and root and SkillShapes.hits(one.shapes, root.Position, 0.5, true) then
				self:hurtPlayer(dmg * one.m)
			end
		end)
	end
end

function Dungeon:step(dt)
	self.acc += dt
	if self.acc < TICK or self.done then
		return
	end
	local step = math.min(self.acc, 0.3)
	self.acc = 0
	self.time += step
	for i = #self.pending, 1, -1 do
		local p = self.pending[i]
		if self.time >= p.at then
			table.remove(self.pending, i)
			p.fn()
			if self.done then
				return
			end
		end
	end
	if self.wait then
		self.wait -= step
		if self.wait <= 0 then
			self.wait = nil
			self:nextWave()
		end
		return
	end
	local root = self:root()
	if not root then
		return
	end
	local target = root.Position
	local half = ARENA / 2 - 4
	local list = {}
	for _, m in self.mobs do
		local d = flat(target - m.pos)
		local dist = d.Magnitude
		if dist > 0.1 then
			m.dir = d.Unit
		end
		m.cd -= step
		local isBoss = m == self.boss
		local near = isBoss and 8 or 4 + m.scale
		if not m.busy or self.time >= m.busy then
			m.busy = nil
			if dist > near then
				m.pos += m.dir * math.min(m.speed * step, dist - near + 0.1)
			end
			if m.cd <= 0 and (isBoss or dist < near + 2.5) then
				if isBoss then
					m.cd = 3.1 - self.hero.rarity * 0.1
					self:bossCast(m, target)
				else
					m.cd = 1.5
					m.busy = self.time + 0.5
					self.o.send("dAtk", m.id)
					self:later(0.35, function()
						local r = self:root()
						-- lifted: игрок летит на скале, рукой до него не достать
						if m.alive and r and not self.lifted and flat(r.Position - m.pos).Magnitude < near + 4 then
							self:hurtPlayer(m.dmg)
						end
					end)
				end
			end
		end
		-- мобы не слипаются
		for _, n in self.mobs do
			if n ~= m then
				local gap = flat(m.pos - n.pos)
				local want = (m.scale + n.scale) * 1.7
				if gap.Magnitude < want and gap.Magnitude > 0.01 then
					m.pos += gap.Unit * (want - gap.Magnitude) * 0.4
				end
			end
		end
		local r = m.pos - self.center
		m.pos = self.center + Vector3.new(math.clamp(r.X, -half, half), 0, math.clamp(r.Z, -half, half))
		table.insert(list, m.id)
		table.insert(list, math.floor(m.pos.X * 10) / 10)
		table.insert(list, math.floor(m.pos.Z * 10) / 10)
	end
	if #list > 0 then
		self.o.pos(list)
	end
end

function Dungeon:finish(win)
	if self.done then
		return
	end
	self.done = true
	self.o.finish(win)
end

function Dungeon:destroy()
	self.done = true
	self.arena:Destroy()
end

return Dungeon
