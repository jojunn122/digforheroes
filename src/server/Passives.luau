-- ПАССИВКИ ИМЕННЫХ РЕЛИКВИЙ (числа и тексты в shared/Relics.Sig). Всё считает сервер, клиенту уходят только события:
-- tell(player, ev, ...) всем вокруг (рисует client/Charms), hud(player, ev, n) только самому игроку (значок у скиллов).
-- Состояние лежит в s.charm и сбрасывается, когда игрок сменил героя.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Relics = require(Shared.Relics)
local Balance = require(Shared.Balance)

local Passives = {}
local rng = Random.new()
-- o.strike(player, s, shapes, dmg, o): удар по земле, мобам или боссу, смотря где игрок. o.stand: не ломать пол под этой точкой, o.stun: на сколько секунд замирают мобы, o.floor: удар лежит на земле, в шахте он упал вместе с ней. o.tell, o.hud: см. выше. o.fight(s): список мобов или nil. o.heal(player, s, доля): вылечить
local o
function Passives.setup(hooks)
	o = hooks
	Passives.tell = hooks.tell
end

-- число пассивки или nil, если реликвии ещё нет
local function value(id, e)
	local d = id and Relics.Sig[id]
	local n = e and e.sig or 0
	return d and n > 0 and d.v[math.min(n, #d.v)] or nil
end
Passives.value = value

local function state(s, id)
	if not s.charm or s.charm.id ~= id then
		s.charm = { id = id, n = 0, at = 0 }
	end
	return s.charm
end

-- удар рукой. Возвращает урон и что сделать после удара (after получает место удара)
function Passives.hit(player, s, id, e, dmg)
	s.busyAt = os.clock()
	local v = value(id, e)
	if not v then
		return dmg
	end
	local c, now = state(s, id), os.clock()
	if id == "Bozzo" then
		c.n = c.n % 5 + 1
		o.hud(player, "count", c.n)
		if c.n == 5 then
			return dmg * v, function(at)
				o.tell(player, "snap", at)
				-- соседям достаётся меньше: главный урон уже получила цель
				o.strike(player, s, { { a = at, r = o.fight(s) and 15 or Config.Cell + 1 } }, dmg * v * 0.4)
			end
		end
	elseif id == "Tazo" then
		local bonus = Passives.flow(s, id, v)
		c.n, c.at = math.min(c.n + 1, math.ceil(v / 4)), now
		o.hud(player, "flow", math.min(v, c.n * 4))
		return dmg * bonus, bonus >= 1 + v / 100 - 1e-6 and function(at)
			o.tell(player, "flow", at)
		end or nil
	elseif id == "Tilda" and now >= c.at then
		c.at = now + 6
		o.hud(player, "wait", 6)
		return dmg, function(at)
			local list = {}
			for _, m in o.fight(s) or {} do
				table.insert(list, m.pos)
			end
			if not o.fight(s) then
				-- блоки, которые уже видно, не дальше двух клеток от удара
				local x0, y0, z0 = s.mine:cellAt(at)
				for x = x0 - 2, x0 + 2 do
					for y = y0 - 2, y0 + 2 do
						for z = z0 - 2, z0 + 2 do
							local b = s.mine:seen(x, y, z)
							if b and b.kind ~= "gate" then
								table.insert(list, s.mine:pos(x, y, z))
							end
						end
					end
				end
			end
			table.sort(list, function(a, b)
				return (a - at).Magnitude < (b - at).Magnitude
			end)
			local hit = {}
			for i = 1, math.min(v, #list) do
				if (list[i] - at).Magnitude < 40 then
					table.insert(hit, list[i])
				end
			end
			if #hit > 0 then
				o.tell(player, "bolt", hit)
				local shapes = {}
				for _, q in hit do
					table.insert(shapes, { a = q, r = 1 })
				end
				o.strike(player, s, shapes, dmg * 2)
			end
		end
	elseif id == "Tolm" then
		return dmg * Passives.mask(player, s, id, v, 1)
	elseif id == "Rukko" and now < c.at then
		return dmg * (1 + v / 100), function(at)
			o.tell(player, "burn", at)
		end
	end
	return dmg
end

-- TOLM, маска. Каждый удар кормит её (рука 1, скилл 3). Наелась: просыпается на time секунд, весь урон сильнее, а каждый удар в бою лечит.
-- Пока не спит, не ест: накормить снова можно, когда уснула. Возвращает, во сколько раз сильнее удар
Passives.Mask = { full = 10, time = 8, heal = 0.03 }
function Passives.mask(player, s, id, v, food)
	local c, now, K = state(s, id), os.clock(), Passives.Mask
	if now < c.at then
		if o.fight(s) then
			o.heal(player, s, K.heal)
		end
		return 1 + v / 100
	end
	c.n = math.min(K.full, c.n + food)
	if c.n < K.full then
		o.hud(player, "hunger", c.n)
		return 1
	end
	c.n, c.at = 0, now + K.time
	o.hud(player, "awake", K.time)
	o.tell(player, "awake", K.time)
	return 1 + v / 100
end

-- разгон Tazo действует и на скиллы
function Passives.flow(s, id, v)
	local c = state(s, id)
	if os.clock() - c.at > 1.5 then
		c.n = 0
	end
	return 1 + math.min(v, c.n * 4) / 100
end

-- KORRAG: за сколько секунд без скиллов удар набирает полный вес
Passives.Weight = 6
-- применил скилл i. Возвращает, во сколько раз он сильнее. wind: через сколько секунд скилл ударит
function Passives.skill(player, s, id, e, i, wind)
	s.busyAt = os.clock()
	local v = value(id, e)
	if not v then
		return 1
	end
	local c, now = state(s, id), os.clock()
	if id == "Tazo" then
		return Passives.flow(s, id, v)
	elseif id == "Tolm" then
		return Passives.mask(player, s, id, v, 3)
	elseif id == "Neva" then
		-- каждый третий скилл промёрз насквозь: бьёт сильнее
		c.n = c.n % 3 + 1
		o.hud(player, "chill", c.n)
		if c.n == 3 then
			o.tell(player, "frozen")
			return 1 + v / 100
		end
	elseif id == "Korrag" then
		-- чем дольше не бил скиллами, тем тяжелее следующий: полный вес через Weight секунд. Первый скилл сразу полный
		local k = math.clamp((now - c.at) / Passives.Weight, 0, 1)
		c.at = now
		o.hud(player, "weight", { Passives.Weight, v })
		if k >= 0.5 then
			o.tell(player, "weight", k)
		end
		return 1 + v / 100 * k
	elseif id == "Rukko" then
		c.at = now + wind + 4
		o.hud(player, "hot", wind + 4)
	elseif id == "Skarn" then
		c.n = c.n % 4 + 1
		o.hud(player, "verse", c.n)
		if c.n == 4 then
			local left = (s.cds[i] - now) * v / 100
			s.cds[i] -= left
			o.hud(player, "refund", { i, left })
			o.tell(player, "encore")
		end
	end
	return 1
end

-- HODREK. Скилл оставляет трещину. Следующий скилл, который её задел, взрывает её: доля урона того скилла, что её оставил, и мобы замирают.
-- Поэтому скиллы выгодно класть в одно место. where: где это было (данж, босс или шахта мира), в другом месте старых трещин нет
Passives.Crack = { life = 10, max = 4, stun = 1.2 }
function Passives.crack(player, s, id, e, where, shapes, at, r, dmg)
	local v = id == "Hodrek" and value(id, e)
	if not v then
		return
	end
	s.cracks = s.cracks or {}
	table.insert(s.cracks, { where = where, shapes = shapes, at = at, r = r, dmg = dmg * v / 100, till = os.clock() + Passives.Crack.life })
	if #s.cracks > Passives.Crack.max then
		table.remove(s.cracks, 1)
	end
	o.tell(player, "crack", { at, r, Passives.Crack.life })
	o.hud(player, "cracks", { #s.cracks, Passives.Crack.life })
end
-- hits(at, pad): где трещина сейчас, если удар её задел, иначе nil
function Passives.burst(player, s, where, hits)
	local left, now = {}, os.clock()
	local list = s.cracks or {}
	s.cracks = left
	for _, c in list do
		if c.where ~= where or now > c.till then
			continue
		end
		local at = hits(c.at, c.r * 0.5)
		if not at then
			table.insert(left, c)
			continue
		end
		o.tell(player, "quake", { at, c.r })
		task.delay(0.15, function()
			o.strike(player, s, c.shapes, c.dmg, { stun = Passives.Crack.stun, floor = true })
		end)
	end
	if #list > #left then
		o.hud(player, "cracks", { #left, Passives.Crack.life })
	end
end

-- Selka: этот удар прошёл мимо?
function Passives.guard(player, s, id, e)
	if id ~= "Selka" or not value(id, e) then
		return false
	end
	local c, now = state(s, id), os.clock()
	if now < c.at then
		return false
	end
	c.at = now + 8
	o.hud(player, "wait", 8)
	o.tell(player, "bend")
	return true
end

-- BRAMBLE. Каждая выкопанная руда откладывает семечко (s.seeds, не больше max). В бою, когда здоровья меньше половины, семечко прорастает и лечит.
-- left: сколько здоровья осталось (доля). Возвращает, сколько вылечить (доля)
Passives.Seed = { max = 5, heal = 0.12, below = 0.5 }
function Passives.mend(player, s, id, e, left)
	if id ~= "Bramble" or not value(id, e) or (s.seeds or 0) < 1 or left >= Passives.Seed.below then
		return 0
	end
	s.seeds -= 1
	o.hud(player, "seeds", s.seeds)
	o.tell(player, "sprout")
	return Passives.Seed.heal
end

-- сломанные блоки до подсчёта награды. Selka вытягивает ещё одну руду поблизости
function Passives.broke(player, s, id, e, broken)
	local v = id == "Selka" and value(id, e)
	if not v then
		return
	end
	for _, b in broken do
		if b.c.ore and rng:NextNumber() < v / 100 then
			for x = b.c.x - 3, b.c.x + 3 do
				for y = b.c.y - 3, b.c.y + 3 do
					for z = b.c.z - 3, b.c.z + 3 do
						local c = s.mine:seen(x, y, z)
						if c and c.ore then
							local color, at = c.part.Color, s.mine:pos(x, y, z)
							s.mine:remove(c)
							table.insert(broken, { c = c, pos = at, color = color })
							o.tell(player, "pull", at)
							return -- не больше одной за раз
						end
					end
				end
			end
		end
	end
end

-- Bramble: сколько руды выпадет вместо n
function Passives.ore(player, s, id, e, n, at)
	local v = id == "Bramble" and value(id, e)
	if v and (s.seeds or 0) < Passives.Seed.max then
		s.seeds = (s.seeds or 0) + 1
		o.hud(player, "seeds", s.seeds)
	end
	if v and rng:NextNumber() < v / 100 then
		o.tell(player, "double", at)
		return n * 2
	end
	return n
end

-- Brannok: раз в секунду жжёт всё рядом, пока игрок сам копает или дерётся (стоять без дела не поможет).
-- Пол под ногами не трогает: провалиться можно только по своей воле
function Passives.tick(player, s, id, e, at)
	local v = id == "Brannok" and value(id, e)
	local now = os.clock()
	if not v or now - (s.busyAt or 0) > 3 then
		return
	end
	local c = state(s, id)
	if now < c.at then
		return
	end
	c.at = now + 1
	o.tell(player, "heat", at)
	o.strike(player, s, { { a = at, r = o.fight(s) and 14 or Config.Cell + 1 } }, Balance.power(id, e, s.mine.world) * v / 100, { stand = at })
end

return Passives
