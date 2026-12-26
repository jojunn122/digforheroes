-- Мировые боссы на арене Ironclad Fortress: Morrow, the Crimson King и Coral Colossus, приходят по очереди (Balance.WBBosses).
-- Бьют все игроки сервера вместе. Здесь сам бой и скиллы колосса, скиллы Morrow лежат в Morrow.luau.
-- Модуль не знает про Players: всё общение через hooks, поэтому бой можно прогнать в тесте ботами.
-- hooks: pos(key) -> Vector3?, send(key, ...), push(key, Vector3), out(key), id(key) -> UserId,
--        fall(key), rise(key): упал и встал, down(key, left): выбит с арены, left: сколько здоровья осталось у босса, доля,
--        reward(key, share, n, survived, def, full), maxHp(key), power(key), portal (деталь портала с табличкой)
-- УПАВШИЙ (pl.down): здоровье кончилось, но рядом ещё кто-то стоит. Он лежит Balance.WB.Down секунд, и любой, кто постоит
-- рядом, поднимает его. Упали все: идут домой, а босс остаётся с теми ранами, что успели нанести.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)
local SkillShapes = require(Shared.SkillShapes)
local Mine = require(script.Parent.Mine)
local Morrow = require(script.Parent.Morrow)
local Fortress = require(script.Parent.Fortress)

local B = Balance.WB
local TICK = 0.1

local WB = {}
WB.__index = WB

local function flat(v)
	return Vector3.new(v.X, 0, v.Z)
end

-------------------------------------------------------------------------------
function WB.new(hooks)
	local self = setmetatable({}, WB)
	self.hooks = hooks
	self.center = B.Center
	self.arena = Fortress.build(self.center)
	self.rng = Random.new()
	self.players = {} -- [key] = { hp, max, power, alive, down }
	self.dmg = {} -- [key] = урон за этот бой, в долях здоровья босса: оно меняется, когда кто-то входит или уходит
	self.stay = {} -- [key] = сколько секунд он в этом бою стоял на ногах
	self.mobs, self.nextId = {}, 1
	self.pending, self.time, self.acc = {}, 0, 0
	self.state, self.timer = "wait", B.First
	self.statusAt = 0
	self.R = B.Plaza
	self.turn = 1 -- чья очередь прийти
	self.def = Balance.WBBosses[1]
	return self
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

-- здоровье считается от тех, кто сейчас на арене: их числа и средней силы
function WB:fullHp()
	local sum, n = 0, 0
	for _, pl in self.players do
		sum += pl.power
		n += 1
	end
	return Balance.wbHp(math.max(1, n), n > 0 and sum / n or 0) * self.def.hp
end

-- кто-то вошёл или вышел: здоровья становится больше или меньше, а доля остаётся
function WB:rescale()
	local m = self.boss
	if not m or next(self.players) == nil then
		return
	end
	local max = self:fullHp()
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
	self.players[key] = { hp = max, max = max, alive = true, power = self.hooks.power(key), safe = self.time + B.JoinSafe }
	if self.hooks.vital then
		self.hooks.vital(key, 1)
	end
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
	for other, pl in self.players do
		if pl.down then
			self.hooks.send(key, "wbDown", self:id(other), true, pl.down.left)
		end
	end
	self:rescale()
	return true
end

-- здоровье бойца: ему самому точно, остальным долей (полоска над головой)
function WB:tell(key, pl, dmg)
	self.hooks.send(key, "dHp", pl.hp, pl.max, dmg)
	if self.hooks.vital then
		self.hooks.vital(key, pl.hp / pl.max)
	end
end

function WB:id(key)
	return self.hooks.id and self.hooks.id(key) or key
end

-- вышел сам или ушёл с сервера
function WB:leave(key)
	local pl = self.players[key]
	if not pl then
		return
	end
	self.players[key] = nil
	if pl.down then
		self:sendAll("wbDown", self:id(key), false)
	end
	self.hooks.send(key, "dGone")
	self:rescale()
	self:checkWipe()
end

-- УПАЛ: лежит и ждёт, пока кто-нибудь постоит рядом
function WB:fall(key, pl)
	pl.alive, pl.down = false, { left = B.Down, k = 0, sent = 0 }
	self:sendAll("wbDown", self:id(key), true, B.Down)
	if self.hooks.fall then
		self.hooks.fall(key)
	end
end
function WB:rise(key, hp)
	local pl = self.players[key]
	if not pl or not pl.down then
		return
	end
	pl.alive, pl.down = true, nil
	pl.hp, pl.hitAt = pl.max * hp, self.time
	pl.safe = math.max(pl.safe, self.time + B.Aid.safe)
	self:tell(key, pl)
	self:sendAll("wbDown", self:id(key), false, 0, true)
	if self.hooks.rise then
		self.hooks.rise(key)
	end
end
-- стоят ли рядом с упавшими. Пока кто-то поднимает, время лежащего не идёт
function WB:aid(step)
	for key, pl in table.clone(self.players) do
		local d = pl.down
		local at = d and self.hooks.pos(key)
		if d then
			local n = 0
			for other, q in self.players do
				local p = at and q.alive and self.hooks.pos(other)
				if p and flat(p - at).Magnitude <= B.Aid.r then
					n += 1
				end
			end
			local was = d.k
			if n > 0 then
				d.k += step / B.Aid.time * (1 + (n - 1) * B.Aid.more)
			else
				d.k = math.max(0, d.k - step / B.Aid.time * 0.5)
				d.left -= step
			end
			d.sent += step
			if d.k >= 1 then
				self:rise(key, B.Aid.hp)
			elseif d.left <= 0 then
				self:out(key)
			elseif d.k ~= was and d.sent >= 0.2 or d.sent >= 1 then
				d.sent = 0
				self:sendAll("wbAid", self:id(key), d.k, d.left, n)
			end
		end
	end
end
-- не дождался помощи или упали все: домой
function WB:out(key)
	self.players[key] = nil
	self:sendAll("wbDown", self:id(key), false)
	self.hooks.send(key, "dGone")
	self.hooks.down(key, self.boss and self.boss.hp / self.boss.max or 0)
	self:rescale()
end

-- на ногах никого: лежащие уходят домой, свита и начатые удары пропадают. Здоровье босса остаётся, сколько снесли
function WB:checkWipe()
	local m = self.boss
	if self.state ~= "fight" or not m or self:count(true) > 0 then
		return
	end
	for key in table.clone(self.players) do
		self:out(key)
	end
	for id, mob in table.clone(self.mobs) do
		if mob ~= m then
			mob.alive, self.mobs[id] = false, nil
		end
	end
	self.pending, self.guardTill = {}, nil
	-- первым ударом против новой команды снова будет главный скилл, а ярость начнётся со своей ульты
	m.busy, m.cd, self.since, self.ultIn, self.hush = nil, 1.5, 99, 0, nil
	self:shield()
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
	self.dmg, self.stay = {}, {}
	local def = self.def
	self.boss = self:spawnMob(def.kind, self.center + Vector3.new(0, 0, -B.Plaza * 0.45), self:fullHp(), def.scale, def.name, def.intro)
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
		for key, pl in self.players do
			local p = pl.alive and self.hooks.pos(key)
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
		return -- удар прошёл мимо: именная реликвия Selka или Seer's Will
	end
	local dmg = pl.max * frac * (self.hooks.armor and self.hooks.armor(key) or 1)
	if self.hooks.braced and self.hooks.braced(key) then
		dmg *= Balance.CastGuard -- посреди скилла герой стоит и увернуться не может
	end
	pl.hitAt = self.time
	pl.hp = math.max(0, pl.hp - dmg)
	self:tell(key, pl, dmg)
	if push then
		self.hooks.push(key, push)
	end
	if pl.hp <= 0 then
		if self:count(true) > 1 then
			return self:fall(key, pl)
		end
		pl.alive = false
		return self:checkWipe()
	end
	-- именная реликвия Bramble: семечко проросло
	local heal = self.hooks.mend and self.hooks.mend(key, pl.hp / pl.max) or 0
	if heal > 0 then
		pl.hp = math.min(pl.max, pl.hp + pl.max * heal)
		self:tell(key, pl)
	end
end

-- King's Will: свита замирает на t секунд, сам мировой босс нет. Возвращает, кого задело, и есть ли на площади босс
function WB:freeze(t)
	local ids = {}
	if self.state ~= "fight" or not self.boss then
		return ids, nil
	end
	for id, m in self.mobs do
		if m ~= self.boss then
			m.pinned = self.time + t
			table.insert(ids, id)
		end
	end
	return ids, self.boss.id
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
		dmg *= (self.shielded and self.def.shield or 1) * (self.hooks.versus and self.hooks.versus(key) or 1)
	end
	dmg = math.min(dmg, m.hp)
	m.hp -= dmg
	if m == self.boss then
		self.dmg[key] = (self.dmg[key] or 0) + dmg / m.max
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
	if not self.players[key] or not self.players[key].alive or not pos then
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

-- только те, кто на ногах: лежащих босс не добивает
function WB:targets()
	local list = {}
	for key, pl in self.players do
		local p = pl.alive and self.hooks.pos(key)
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
		for key, pl in self.players do
			local p = pl.alive and self.hooks.pos(key)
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
	-- кто лежал, встаёт вместе с победой
	for key, pl in table.clone(self.players) do
		if pl.down then
			self:rise(key, B.Aid.hp)
		end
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
			-- full: дрался по-настоящему, а не ударил раз и ушёл. Только такой получает право на вещь босса
			local full = (self.stay[key] or 0) >= math.min(B.Stay, (self.fightTime or 0) * 0.4)
			self.hooks.reward(key, d / math.max(total, 1e-9), n, survived, self.def, full)
		end
	end
	self.dmg, self.stay = {}, {}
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
	if next(self.players) ~= nil then
		self.fightTime += step
	end
	self:aid(step)
	-- кто давно не получал урона, понемногу лечится
	for key, pl in self.players do
		if pl.alive then
			self.stay[key] = (self.stay[key] or 0) + step
		end
		if pl.alive and pl.hp < pl.max and self.time - (pl.hitAt or -99) > B.RegenDelay then
			pl.hp = math.min(pl.max, pl.hp + pl.max * B.Regen * step)
			pl.regenSent = (pl.regenSent or 0) + step
			if pl.regenSent >= 1 or pl.hp >= pl.max then
				pl.regenSent = 0
				self:tell(key, pl, 0)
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
			if self.time < (mob.pinned or 0) then
				mob.cd = math.max(mob.cd, 0.4)
			elseif bd > near then
				mob.pos = self:onPlaza(mob.pos + mob.dir * math.min(13 * step, bd - near + 0.1))
			elseif mob.cd <= 0 then
				mob.cd = 1.4
				self:sendAll("dAtk", mob.id)
				local key = best.key
				self:later(0.35, function()
					local p = self.hooks.pos(key)
					if mob.alive and self.time >= (mob.pinned or 0) and p and flat(p - mob.pos).Magnitude < near + 4 then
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
