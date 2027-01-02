-- Главный серверный скрипт: игроки, копание, скиллы, крафт, данжи.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local MarketplaceService = game:GetService("MarketplaceService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Heroes = require(Shared.Heroes)
local Worlds = require(Shared.Worlds)
local Relics = require(Shared.Relics)
local Balance = require(Shared.Balance)
local Treasures = require(Shared.Treasures)
local SkillShapes = require(Shared.SkillShapes)
local Npcs = require(Shared.Npcs)
local Data = require(script.Parent.Data)
local Mine = require(script.Parent.Mine)
local Dungeon = require(script.Parent.Dungeon)
local Foes = require(Shared.Foes)

Players.CharacterAutoLoads = false

local function new(class, name, parent)
	local i = Instance.new(class)
	i.Name = name
	i.Parent = parent
	return i
end

new("Folder", "Plots", workspace)
new("Folder", "Arenas", workspace)
Mine.buildStreet()
local S2C = new("RemoteEvent", "S2C", ReplicatedStorage)
local PosEvent = new("UnreliableRemoteEvent", "Pos", ReplicatedStorage)
local C2S = new("RemoteEvent", "C2S", ReplicatedStorage)

local rng = Random.new()
local sessions = {} -- [player] = { mine, slot, passes, dungeon, cds }
local slots = {}

local function note(player, text, color)
	S2C:FireClient(player, "note", text, color)
end

-- зелья: в профиле лежит os.time(), до которого действует
local function boosted(p, id)
	return (p.boosts[id] or 0) > os.time()
end

local function boostsLeft(p)
	local out = {}
	for id, t in p.boosts do
		if t > os.time() then
			out[id] = t - os.time()
		end
	end
	return out
end

-- купленное у торговца: шляпа и кирка видны на модели героя, след висит на персонаже
local function applyLooks(player, p)
	player:SetAttribute("Hat", p.wear.hat == true)
	player:SetAttribute("Pick", p.wear.pick == true)
	player:SetAttribute("Loot", Treasures.outfit(p))
	-- именная маска Tolm видна на лице
	local h = p.heroes[p.equipped]
	player:SetAttribute("SigMask", p.equipped == "Tolm" and h ~= nil and (h.sig or 0) > 0 or nil)
	player:SetAttribute("WillColor", Balance.ink(p.ink))
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not root then
		return
	end
	local trail = root:FindFirstChild("ShopTrail")
	local look
	for _, it in Npcs.Items do
		if it.trail and p.wear[it.id] then
			look = it.trail
		end
	end
	if look and not trail then
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Name, a1.Name = "TrailA", "TrailB"
		a0.Position, a1.Position = Vector3.new(0, 0.6, 0.4), Vector3.new(0, -2.2, 0.4)
		a0.Parent, a1.Parent = root, root
		trail = Instance.new("Trail")
		trail.Name = "ShopTrail"
		trail.Attachment0, trail.Attachment1 = a0, a1
		trail.Lifetime = 0.6
		trail.LightEmission = 0.8
		trail.Transparency = NumberSequence.new(0.2, 1)
		trail.Parent = root
	elseif not look and trail then
		trail:Destroy()
		for _, n in { "TrailA", "TrailB" } do
			local a = root:FindFirstChild(n)
			if a then
				a:Destroy()
			end
		end
	end
	if look then
		trail.Color = ColorSequence.new(look[1], look[2])
	end
end

-- СКИН ИГРОКА. Обычно видно его собственный персонаж. Если на героя надета его модель (costume), персонаж прячем,
-- а модель рисует клиент. Прежняя прозрачность лежит в атрибуте самой детали, чтобы вернуть всё как было
local looks = {} -- [игрок] = { ch, hidden }
local function hidePart(d)
	if (d:IsA("BasePart") or d:IsA("Decal")) and d:GetAttribute("SkinT") == nil then
		d:SetAttribute("SkinT", d.Transparency)
		d.Transparency = 1
	end
end
local function dress(player, p)
	local ch = player.Character
	if not ch then
		return
	end
	local look = looks[player]
	if not look or look.ch ~= ch then
		look = { ch = ch, hidden = false }
		looks[player] = look
		-- одежда и волосы приходят не сразу
		ch.DescendantAdded:Connect(function(d)
			if look.hidden then
				hidePart(d)
			end
		end)
	end
	local want = p.costume[p.equipped] == true
	if want == look.hidden then
		return
	end
	look.hidden = want
	if want then
		for _, d in ch:GetDescendants() do
			hidePart(d)
		end
	else
		for _, d in ch:GetDescendants() do
			local tr = d:GetAttribute("SkinT")
			if tr ~= nil then
				d.Transparency = tr
				d:SetAttribute("SkinT", nil)
			end
		end
	end
end

-- мировой босс: один на сервер
local WorldBoss = require(script.Parent.WorldBoss)
local Passives = require(script.Parent.Passives)
local Wills = require(script.Parent.Wills)
-- оглушён: t секунд не ходит, не бьёт и не применяет скиллы
local function stunned(player, s, t)
	local till = os.clock() + t
	s.stun = till
	s.still, s.lock = math.max(s.still or 0, till), math.max(s.lock or 0, till)
	local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if hum then
		hum.WalkSpeed = 0
	end
end

local bosses = {} -- мировые боссы по миру: [1] Morrow, [2] Morthul. s.wb: в чьём бою игрок
local function bossAt(world)
	return bosses[Balance.wbOf(world).world]
end
local function rootPos(player)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root and root.Position
end
local function sendState(player)
	local p, s = Data.get(player), sessions[player]
	if p and s then
		S2C:FireClient(player, "state", {
			coins = p.coins, ores = p.ores, relics = p.relics, heroes = p.heroes, equipped = p.equipped, rolled = p.rolled,
			world = p.world, unlocked = p.unlocked, best = p.best, cleared = p.cleared, passes = s.passes, slot = s.slot,
			shop = p.shop, wear = p.wear, boosts = boostsLeft(p), costume = p.costume, loot = p.loot, worn = p.worn, shards = p.shards, shardMiss = p.shardMiss, ink = Balance.ink(p.ink),
		})
	end
end

local function publish(player)
	local p = Data.get(player)
	if not p then
		return
	end
	player:SetAttribute("Hero", p.equipped)
	player:SetAttribute("Costume", p.costume[p.equipped] == true)
	player:SetAttribute("Evo", p.heroes[p.equipped] ~= nil and p.heroes[p.equipped].evo == true)
	applyLooks(player, p)
	dress(player, p)
	local stats = player:FindFirstChild("leaderstats")
	if stats then
		local deepest = 0
		for w, d in p.best do
			if d > 0 then
				deepest = math.max(deepest, Balance.absDepth(w, d))
			end
		end
		stats.Depth.Value = deepest
		stats.Heroes.Value = (function()
			local n = 0
			for _ in p.heroes do
				n += 1
			end
			return n
		end)()
	end
	Data.touch(player)
end

local function current(p)
	local e = p.heroes[p.equipped]
	return e and p.equipped or nil, e
end

local function grant(player, id)
	local p = Data.get(player)
	local e = p.heroes[id]
	if not e then
		p.heroes[id] = { l = Balance.joinLevel(p.heroes, id), s = 0, r = {} }
		return "new", 0
	elseif e.s < Config.MaxStars then
		e.s += 1
		return "star", e.s
	end
	local bonus = Balance.levelCost(id, math.max(10, e.l), e)
	p.coins += bonus
	return "coins", bonus
end

-- НОВЫЙ МИР, НОВЫЙ ГЕРОЙ: старые герои тут слабы, поэтому первый раз в мире со своими героями игрок сразу получает одного из них, как в начале игры.
-- Приходит как из данжа: 60% уровня самого прокачанного
local function welcome(player, p)
	if not p.rolled or Heroes.home(p.world) ~= p.world or p.world == 1 then
		return
	end
	for id in p.heroes do
		if Heroes.ById[id].world == p.world then
			return
		end
	end
	local hero = Heroes.roll(rng, 1, nil, p.world)
	grant(player, hero.id)
	p.equipped = hero.id
	S2C:FireClient(player, "recruit", hero.id)
end

-- в данже был не тот герой, которым играешь: каждый третий такой данж даёт своему герою звезду.
-- Возвращает строку для экрана победы или nil
local function pity(p, id)
	local mine, e = current(p)
	if not e or mine == id then
		p.pity = 0
		return nil
	elseif e.s >= Config.MaxStars then
		return nil
	end
	p.pity += 1
	if p.pity < Balance.PityWins then
		return mine .. " bonus star: " .. p.pity .. "/" .. Balance.PityWins
	end
	p.pity = 0
	e.s += 1
	return "Bonus star for " .. mine .. "! ★" .. e.s
end

local function teleport(player, cf)
	local ch = player.Character
	if ch and ch:FindFirstChild("HumanoidRootPart") then
		ch:PivotTo(cf)
		ch.HumanoidRootPart.AssemblyLinearVelocity = Vector3.zero
	end
end

-- награда за сломанные блоки
local function reward(player, broken)
	if #broken == 0 then
		return
	end
	local p, s = Data.get(player), sessions[player]
	local id, hero = current(p)
	Passives.broke(player, s, id, hero, broken)
	local mult = (1 + Balance.bonus(hero, "luck", p.world))
	local coins, show, coreBroken, deepest = 0, {}, false, 0
	local finds, plain = {}, {}
	for _, b in broken do
		local c = b.c
		coins += Balance.blockCoins(c.max, p.world, c.y)
		deepest = math.max(deepest, c.y + 1)
		local n
		if c.ore then
			local rich = mult * (1 + Treasures.bonus(p, "ore"))
			n = math.floor(rich)
			if rng:NextNumber() < rich - n then
				n += 1
			end
			n = Passives.ore(player, s, id, hero, n, b.pos)
			p.ores[c.ore.id] = (p.ores[c.ore.id] or 0) + n
		elseif c.kind == "core" then
			coreBroken = true
		end
		table.insert(c.ore and finds or plain, { b.pos, b.color, c.ore and c.ore.id, n })
	end
	-- клиенту: сначала все находки, потом порода. От сотен блоков сразу берём каждый второй или третий, чтобы крошка летела со всей ямы
	table.move(finds, 1, math.min(#finds, 60), 1, show)
	local step = math.max(1, #plain / 80)
	for i = 1, math.min(#plain, 80) do
		table.insert(show, plain[math.floor((i - 1) * step) + 1])
	end
	coins = math.ceil(coins * mult * (s.passes.Coins and 2 or 1) * (1 + Treasures.bonus(p, "coins")) * (boosted(p, "gold") and Balance.PotionGold or 1))
	p.coins += coins
	p.blocks += #broken
	local w = p.world
	if deepest > p.best[w] then
		p.best[w] = math.min(deepest, Config.Layers)
	end
	for _, other in Players:GetPlayers() do
		S2C:FireClient(other, "broke", player.UserId, show, other == player and coins or nil, #broken)
	end
	if coreBroken and p.unlocked == w then
		if Worlds.List[w + 1] then
			p.unlocked = w + 1
			s.flyTo = w + 1
			S2C:FireClient(player, "worldClear", w)
		elseif not p.won then
			p.won = true
			S2C:FireClient(player, "worldClear", w)
		end
	end
	publish(player)
end

-- вещь для эволюции: шанс Balance.EvoDrop, пока её нет. hero: чей данж, nil: мировой босс. Возвращает, что выпало
local function dropEvo(p, hero)
	local got = {}
	for _, t in Treasures.evoFrom(p, hero) do
		if rng:NextNumber() < Balance.EvoDrop then
			p.loot[t.id] = true
			table.insert(got, t.id)
		end
	end
	return got
end

local function endDungeon(player, win)
	local s, p = sessions[player], Data.get(player)
	local d = s and s.dungeon
	if not d then
		return
	end
	local gate, hero = s.gate, d.hero
	s.mute = nil
	if win and p then
		p.cleared += 1
		local kind, n = grant(player, hero.id)
		local extra = pity(p, hero.id)
		if gate.kind == "gate" and s.mine.cells[gate.k] == gate then
			s.mine:remove(gate)
		end
		S2C:FireClient(player, "dEnd", true, hero.id, kind, n, extra, dropEvo(p, hero.id))
	else
		S2C:FireClient(player, "dEnd", false, hero.id)
	end
	task.delay(win and 2.2 or 1.2, function()
		d:destroy()
		if sessions[player] == s and s.dungeon == d then
			s.dungeon, s.gate = nil, nil
			player:SetAttribute("InDungeon", false)
			teleport(player, s.back or s.mine:spawnCFrame())
			S2C:FireClient(player, "dGone")
		end
	end)
	if p then
		publish(player)
	end
end

-- Still Blade: пока он в стойке, удар по герою гаснет, а ответ выйдет сильнее (Balance.Answer)
local function poised(player, s)
	local b, now = s.poise, os.clock()
	if not b or now < b.from or now > b.till then
		return false
	end
	if not b.hit then
		b.hit = true
		for _, other in Players:GetPlayers() do
			S2C:FireClient(other, "parry", player.UserId)
		end
	end
	return true
end
local function startDungeon(player, gate)
	local s, p = sessions[player], Data.get(player)
	local id, e = current(p)
	local ch = player.Character
	local root = ch and ch:FindFirstChild("HumanoidRootPart")
	if s.dungeon or s.wb or not id or not root then
		return
	end
	s.back = root.CFrame
	s.gate = gate
	s.dungeon = Dungeon.new({
		player = player, slot = s.slot, hero = gate.hero, worldIdx = p.world, easy = p.cleared == 0, ease = Foes.Ramp[p.cleared],
		blockHp = Balance.dungeonHp(p.world, gate.deep or gate.y), maxHp = Balance.maxHp(id, e, p.world) * (1 + Treasures.bonus(p, "hp")),
		send = function(...)
			S2C:FireClient(player, ...)
		end,
		pos = function(list)
			PosEvent:FireClient(player, list)
		end,
		finish = function(win)
			endDungeon(player, win)
		end,
		guard = function(soft)
			return not soft and poised(player, s) or not soft and Wills.dodge(player, s) or Passives.guard(player, s, id, e)
		end,
		armor = function()
			return Wills.armor(p)
		end,
		seer = function()
			return Wills.on(s, "seer")
		end,
		versus = function()
			return Wills.versus(s, p)
		end,
		mend = function(left)
			return Passives.mend(player, s, id, e, left)
		end,
		-- герой посреди скилла стоит и увернуться не может
		braced = function()
			return os.clock() < (s.still or 0) and os.clock() >= (s.stun or 0)
		end,
		-- порча солдата: оглушён (стоит и ничего не может) или обезоружен (скиллы заперты). Остальное считает сам данж
		curse = function(kind, t)
			local till = os.clock() + t
			if kind == "stun" then
				stunned(player, s, t)
			elseif kind == "disarm" then
				s.mute = till
			end
		end,
		-- лужа чернил: сразу, не дожидаясь общей проверки скорости
		slow = function(k)
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				local speed = Balance.WalkSpeed * (boosted(p, "speed") and Balance.SpeedBoost or 1) * (k or 1)
				hum:SetAttribute("Speed", speed)
				if os.clock() >= (s.still or 0) then
					hum.WalkSpeed = speed
				end
			end
		end,
	})
	player:SetAttribute("InDungeon", true)
	S2C:FireClient(player, "dStart", { hero = gate.hero.id, center = s.dungeon.center, hp = s.dungeon.hp, easy = p.cleared == 0 })
	teleport(player, s.dungeon:entry())
end


local function leaveBoss(player, s, text)
	if s and s.wb then
		s.wb, s.down = nil, nil
		player:SetAttribute("InBoss", false)
		teleport(player, s.mine:spawnCFrame())
		if text then
			note(player, text, "bad")
		end
	end
end

-- новое сокровище. Место свободно: сразу надето
local function give(p, t)
	p.loot[t.id] = true
	for _, one in Treasures.Gear do
		if not t.will and one.slot == t.slot and p.worn[one.id] then
			return
		end
	end
	p.worn[t.id] = true
end

local bossHooks = {
	portal = workspace.Street:FindFirstChild("Portal", true),
	pos = rootPos,
	send = function(player, ...)
		S2C:FireClient(player, ...)
	end,
	sendPos = function(player, list)
		PosEvent:FireClient(player, list)
	end,
	push = function(player, v)
		S2C:FireClient(player, "push", v)
	end,
	id = function(player)
		return player.UserId
	end,
	-- доля здоровья, шагом в 2%: чаще сеть дёргать незачем
	vital = function(player, k)
		player:SetAttribute("Hp", math.ceil(k * 50) / 50)
	end,
	-- упал: лежит, не ходит и не бьёт, пока не поднимут. Начатое им больше не держит
	fall = function(player)
		local s = sessions[player]
		if s then
			s.down, s.pips = true, nil
			s.crawl = 0
			local hum = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.WalkSpeed = 0
			end
		end
	end,
	rise = function(player)
		local s = sessions[player]
		if s then
			s.down = nil
			s.still, s.lock = 0, 0
		end
	end,
	-- left: сколько здоровья осталось у босса. Оно не восстановится: можно вернуться и добить
	down = function(player, left)
		leaveBoss(player, sessions[player], string.format("Knocked out! The boss stays at %d%%. Come back and finish it", math.ceil(left * 100)))
	end,
	out = function(player)
		leaveBoss(player, sessions[player])
	end,
	-- вбит в песок: стоит, не бьёт и не ходит. Остальным это видно
	stun = function(player, t)
		local s = sessions[player]
		if s then
			stunned(player, s, t)
			S2C:FireClient(player, "dCurse", "stun", t)
			for _, other in Players:GetPlayers() do
				if sessions[other] and sessions[other].wb == s.wb then
					S2C:FireClient(other, "wbBuried", player.UserId, t)
				end
			end
		end
	end,
	guard = function(player)
		local p, s = Data.get(player), sessions[player]
		if not p or not s then
			return false
		end
		return poised(player, s) or Wills.dodge(player, s) or Passives.guard(player, s, current(p))
	end,
	armor = function(player)
		local p = Data.get(player)
		return p and Wills.armor(p) or 1
	end,
	seer = function(player)
		local s = sessions[player]
		return s ~= nil and Wills.on(s, "seer")
	end,
	versus = function(player)
		local p, s = Data.get(player), sessions[player]
		return p and s and Wills.versus(s, p) or 1
	end,
	braced = function(player)
		local s = sessions[player]
		return s ~= nil and os.clock() < (s.still or 0)
	end,
	mend = function(player, left)
		local p, s = Data.get(player), sessions[player]
		if not p or not s then
			return 0
		end
		local id, e = current(p)
		return Passives.mend(player, s, id, e, left)
	end,
	maxHp = function(player)
		local p = Data.get(player)
		local id, e = current(p)
		return id and Balance.maxHp(id, e, p.world) * (1 + Treasures.bonus(p, "hp")) or 100
	end,
	power = function(player)
		local p = Data.get(player)
		local id, e = current(p)
		return id and Balance.power(id, e, p.world) or 0
	end,
	-- full: дрался, а не ударил раз и ушёл. Только ему может выпасть сокровище
	reward = function(player, share, n, survived, def, full)
		local p = Data.get(player)
		if not p then
			return
		end
		local coins = Balance.wbReward(p.unlocked, share, n, survived)
		p.coins += coins
		S2C:FireClient(player, "wbEnd", coins, math.floor(share * 100 + 0.5), survived, def.id)
		local got = {}
		for _, t in full and Treasures.from(def.id) or {} do
			if not p.loot[t.id] and rng:NextNumber() < Balance.WB.Drop then
				give(p, t)
				table.insert(got, t.id)
			end
		end
		-- осколок мира 2 копится: может выпасть и второй раз
		if full and def.id == Treasures.Shard.boss then
			p.shardMiss += 1
			if p.shardMiss >= Balance.WB.Sure or rng:NextNumber() < Balance.WB.Drop then
				p.shards += 1
				p.shardMiss = 0
				table.insert(got, "shard")
			end
		end
		for _, id in full and dropEvo(p) or {} do
			table.insert(got, id)
		end
		if #got > 0 then
			S2C:FireClient(player, "loot", got)
			for _, other in Players:GetPlayers() do
				if other ~= player then
					for _, id in got do
						note(other, player.DisplayName .. " found " .. Treasures.ById[id].name .. "!", "good")
					end
				end
			end
		end
		publish(player)
	end,
}
for i, def in Balance.WBBosses do
	-- у второго босса своя табличка на портале: Tag2 (Map.buildPortal)
	bosses[def.world] = WorldBoss.new(setmetatable({ tag = i > 1 and tostring(i) or "" }, { __index = bossHooks }), def)
end
local function act(player, kind, pos)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			S2C:FireClient(other, "act", player.UserId, kind, pos)
		end
	end
end

-- удар там, где игрок сейчас: по мобам данжа, по мировому боссу или по блокам. o: см. Passives (stand, stun, floor)
local function hitAt(player, s, shapes, dmg, o)
	if sessions[player] ~= s then
		return
	end
	if s.dungeon then
		s.dungeon:skill(shapes, dmg, nil, o and o.stun)
	elseif s.wb then
		s.wb:skill(player, shapes, dmg)
	else
		local out = {}
		if o and o.floor then
			shapes = table.clone(shapes)
			for k, sh in shapes do
				shapes[k] = table.clone(sh)
				shapes[k].a, shapes[k].b = s.mine:floorAt(sh.a), sh.b and s.mine:floorAt(sh.b)
			end
		end
		s.mine:damageShapes(shapes, dmg, out, nil, o and o.stand)
		reward(player, out)
	end
end
Passives.setup({
	strike = hitAt,
	fight = function(s)
		return s.dungeon and s.dungeon.mobs or s.wb and s.wb.mobs or nil
	end,
	tell = function(player, ev, ...)
		for _, other in Players:GetPlayers() do
			S2C:FireClient(other, "charm", player.UserId, ev, ...)
		end
	end,
	hud = function(player, ev, n)
		S2C:FireClient(player, "charmHud", ev, n)
	end,
	-- вылечить на долю здоровья: в данже и у мирового босса
	heal = function(player, s, part)
		if s.dungeon then
			s.dungeon:heal(part)
		elseif s.wb then
			s.wb:heal(player, part)
		end
	end,
})

Wills.setup({
	all = function(...)
		for _, other in Players:GetPlayers() do
			S2C:FireClient(other, ...)
		end
	end,
	own = function(player, ...)
		S2C:FireClient(player, ...)
	end,
	pos = rootPos,
	reward = reward,
	boss = function(s)
		return s.wb
	end,
	-- Seer's Will: рывок от удара. Посреди своего скилла герой стоит: клиент ведёт его по точному пути, и рывок бы его сбил
	blink = function(player, s)
		local ch = player.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		if not root or os.clock() < (s.still or 0) then
			return nil
		end
		local from, to = root.Position, nil
		if s.dungeon then
			to = s.dungeon:refuge(root.CFrame)
		elseif s.wb then
			to = s.wb:refuge(root.CFrame)
		end
		if not to then
			return nil
		end
		root.CFrame = root.CFrame.Rotation + to
		return from, to
	end,
})

local function isVec(v)
	return typeof(v) == "Vector3" and v == v and v.Magnitude < 1e5
end

local H = {}

-- окна NPC работают, только когда игрок стоит рядом с этим NPC на своей делянке
local function near(player, s, id)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	return root ~= nil and not s.dungeon and not s.wb and Mine.nearNpc(id, root.Position, Balance.NpcRange)
end

-- все видят, что герой игрока в ярости. time 0: сила ушла
local function tellFury(player, time)
	for _, other in Players:GetPlayers() do
		S2C:FireClient(other, "fury", player.UserId, time)
	end
end
function H.ready(player, s, p)
	s.ready = true
	welcome(player, p)
	sendState(player)
end

function H.roll(player, s, p)
	if p.rolled then
		return
	end
	local hero = Heroes.roll(rng, 1, nil, p.world)
	p.rolled = true
	p.heroes[hero.id] = { l = Balance.firstLevel(hero.id), s = 0, r = {} }
	p.equipped = hero.id
	publish(player)
	S2C:FireClient(player, "rolled", hero.id)
end

function H.hit(player, s, p, k)
	local now = os.clock()
	local id, e = current(p)
	-- пока идёт катсцена, герой неуязвим, поэтому и бить не может
	-- то же, пока идёт любой скилл: анимация должна закончиться
	if not id or s.down or now < (s.hitAt or 0) or now < (s.still or 0) then
		return
	end
	s.hitAt = now + Config.HitCooldown * 0.85
	local at = rootPos(player)
	if s.wb or s.dungeon then
		local dmg, after = Passives.hit(player, s, id, e, Balance.power(id, e, p.world) * Wills.power(s, p))
		act(player, "hit")
		if s.wb then
			s.wb:melee(player, at, dmg)
		else
			s.dungeon:melee(dmg)
		end
		if after and at then
			after(at)
		end
		return
	end
	local c = s.mine:byKey(k)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if not c or not root then
		return
	end
	local pos = s.mine:pos(c.x, c.y, c.z)
	if (pos - root.Position).Magnitude > Config.Reach + 6 then
		return
	end
	act(player, "hit", pos)
	local dmg, after = Passives.hit(player, s, id, e, Balance.handDamage(id, e, p.world) * Wills.power(s, p, true))
	local out = {}
	if not c.ore and c.y < Config.Layers then
		dmg = Balance.bite(dmg, c.max)
	end
	s.mine:damage(c, dmg, out)
	reward(player, out)
	if after then
		after(pos)
	end
end

-- прицел не дальше, чем достаёт герой. В арене всё на высоте пола
local function reachOf(s, root, target, far)
	local origin = root.Position
	local arenaC = s.dungeon and s.dungeon.center or s.wb and s.wb.center
	local reach = math.max(arenaC and 50 or Config.Reach, far or 0) -- far: скилл, который летит дальше обычного (Azure Slash)
	local d = target - origin
	if d.Magnitude > reach then
		target = origin + d.Unit * reach
	end
	if arenaC then
		local y = arenaC.Y + 1.5
		target = Vector3.new(target.X, y, target.Z)
		origin = Vector3.new(origin.X, y, origin.Z)
	end
	return origin, target, arenaC
end

-- Thousand Pip Storm, Dozen Cinders, Undertow Throw: пока идёт очередь, клиент присылает новый прицел, и сервер бьёт уже туда
function H.aim(player, s, p, target)
	local v = s.pips
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local now = os.clock()
	if not v or now > v.stop or not isVec(target) or not root or now - v.last < 0.05 then
		return
	end
	v.last = now
	local _, to = reachOf(s, root, target)
	v.aim = to
	for _, other in Players:GetPlayers() do
		if other ~= player then
			S2C:FireClient(other, "aim", player.UserId, to)
		end
	end
end

function H.skill(player, s, p, i, target)
	local id, e = current(p)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local hero = id and Heroes.ById[id]
	-- у героя от двух до четырёх скиллов
	local sk = hero and type(i) == "number" and hero.skills[i]
	if not sk or not isVec(target) or not root then
		return
	end
	if Heroes.sealed(id, e, i) then
		return note(player, "Evolve " .. id .. " to use " .. sk.name, "bad")
	end
	local now = os.clock()
	-- во время Molten Crawl и долгих ударов (SkillShapes.Finale) другие скиллы ждут
	if s.down or now < (s.cds[i] or 0) or now < (s.lock or 0) or now < (s.mute or 0) then
		return
	end
	-- ярость после пробуждения: скиллы крупнее, чаще и со своими добавочными взрывами
	local fury = s.fury and s.fury.id == id and now < s.fury.till and not sk.awake
	if fury then
		sk = Balance.furious(sk, not s.dungeon and not s.wb)
	end
	if not s.dungeon and not s.wb then
		sk = Balance.mining(sk)
	end
	s.cds[i] = now + (s.free and 0.2 or sk.cd * (s.passes.Skills and 0.7 or 1) * Balance.recharge(p.heroes[p.equipped].l) * (fury and Balance.Fury.cd or 1)) - 0.15
	local origin, arenaC
	origin, target, arenaC = reachOf(s, root, target, sk.far)
	-- мобы рядом с целью: на них наводятся молнии тучи, об них лопаются пузыри
	local mobs = s.dungeon and s.dungeon.mobs or s.wb and s.wb.mobs or {}
	local aims = {}
	for _, m in mobs do
		table.insert(aims, m.pos)
	end
	table.sort(aims, function(a, b)
		return (a - target).Magnitude < (b - target).Magnitude
	end)
	local shapes = SkillShapes.make(sk.kind, sk.radius, origin, target, rng, sk.len, sk, aims)
	if fury then
		SkillShapes.furious(sk.kind, shapes, Balance.Fury.extra, not s.dungeon and not s.wb)
	end
	local wide = sk.cubes or sk.disc
	if wide and not arenaC then
		-- зона в кубиках встаёт ровно по блокам
		SkillShapes.shift(shapes, SkillShapes.middle(s.mine.org, shapes[1].a, wide // 2) - shapes[1].a)
		for _, sh in shapes do
			if sh.go then
				-- второй удар летит за прицелом: по этим двум точкам и сервер, и клиент одинаково найдут его квадрат
				sh.org, sh.home = s.mine.org, shapes[1].a
			end
		end
	elseif sk.disc then
		-- на арене блоков нет: зона простой круг
		for _, sh in shapes do
			sh.disc = nil
		end
	end
	if sk.hole then
		-- глубину меряем от земли под героем, даже если он в прыжке. Ряды за краем делянки не нужны
		local feet = origin - Vector3.new(0, 3, 0)
		SkillShapes.shift(shapes, s.mine:floorAt(feet) - feet)
		shapes = s.mine:fit(shapes)
	end
	if sk.kind == "cyclone" and not arenaC then
		-- герой едет к прицелу по земле и упирается в первый целый блок: торнадо встаёт там же
		local base = shapes[1].a
		local at = s.mine:walk(origin, Vector3.new(base.X, origin.Y, base.Z))
		SkillShapes.shift(shapes, Vector3.new(at.X - base.X, 0, at.Z - base.Z))
	end
	if sk.kind == "bubbles" then
		local mine, N = s.mine, Config.Grid
		SkillShapes.trace(shapes, function(q)
			if arenaC then
				if (Vector3.new(q.X - arenaC.X, 0, q.Z - arenaC.Z)).Magnitude > (s.wb and Balance.WB.Plaza or Dungeon.ARENA / 2 - 2) then
					return true
				end
				for _, m in mobs do
					if (Vector3.new(q.X - m.pos.X, 0, q.Z - m.pos.Z)).Magnitude < 1.5 * m.scale + 1 then
						return true
					end
				end
				return false
			end
			local x, y, z = mine:cellAt(q)
			if x < 0 or z < 0 or x >= N or z >= N or y < 0 then
				return false
			end
			-- false: блок сломан. nil: до блока ещё не докопали, значит он цел
			return mine.cells[Mine.key(x, y, z)] ~= false
		end)
	end
	local delay = SkillShapes.delay(sk.kind)
	-- ГЕРОЙ ЗАНЯТ: пока удар не закончен, он стоит, не бьёт рукой и не начинает другой скилл. Долгие удары (Finale) ставят своё время ниже
	local busy = SkillShapes.busy(sk.kind, shapes)
	s.lock = now + busy - 0.1
	if not SkillShapes.Walks[sk.kind] then
		s.still = now + busy
		local hum = player.Character:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = 0
		end
	end
	for _, other in Players:GetPlayers() do
		S2C:FireClient(other, "fx", player.UserId, shapes, hero.element, sk.kind, delay, id, i)
	end
	local dungeon, mine, world, inBoss = s.dungeon, s.mine, p.world, s.wb
	-- по блокам скиллы редких героев бьют слабее, чем по мобам (Balance.Dig)
	local dmg = (dungeon or inBoss) and Balance.skillDamage(id, e, i, p.world) or Balance.digDamage(id, e, i, p.world)
	dmg *= Passives.skill(player, s, id, e, i, delay) * Wills.power(s, p, not dungeon and not inBoss) * (fury and Balance.fury(dungeon or inBoss) or 1)
	-- стойка держит от конца замаха до самого ответа
	local poise
	if shapes[1].guard then
		poise = { from = now + delay, till = now + delay + shapes[1].t, hit = false }
		s.poise = poise
	end
	-- cap: сколько урона залпа может получить одна цель
	local tally = sk.cap and { got = {}, cap = sk.cap * dmg * (fury and Balance.Fury.cap or 1) } or nil
	local stand, ahead = SkillShapes.stand(sk.kind, origin, shapes) -- пол под ногами цел, у Tolm и всё сзади
	local lastHit -- куда пришёлся последний удар: там останется трещина Hodrek
	local where = dungeon or inBoss and "boss" or world
	local function strike(shapes, dmg, tally)
		if sessions[player] ~= s then
			return
		end
		if not shapes[1].pulse and (shapes[1].chasm or 0) < 4 then -- у разлома: в начале ямы, а не у края делянки
			lastHit = shapes -- волны Seismic Devastation широкие: трещина остаётся там, где был взрыв
		end
		if s.cracks and id == "Hodrek" then
			-- удар задел старую трещину: она взрывается. В шахте она могла уже упасть ниже
			Passives.burst(player, s, where, function(at, pad)
				local arena = dungeon ~= nil or inBoss == true
				at = arena and at or mine:floorAt(at)
				return SkillShapes.hits(shapes, at, pad, arena) and at or nil
			end)
		end
		if dungeon then
			if s.dungeon == dungeon then
				dungeon:skill(shapes, dmg, tally)
			end
		elseif inBoss then
			if s.wb then
				s.wb:skill(player, shapes, dmg, tally)
			end
		elseif not s.dungeon and not s.wb and p.world == world then
			local out = {}
			mine:damageShapes(shapes, dmg, out, tally, stand, ahead)
			reward(player, out)
		end
	end
	if sk.awake then
		-- пробуждение ударило: с этого мига и ещё Fury.time секунд после катсцены он в ярости, все скиллы готовы
		task.delay(delay + SkillShapes.RageHit, function()
			if sessions[player] ~= s or current(p) ~= id then
				return
			end
			local time = Balance.Fury.time + SkillShapes.Rage.all - SkillShapes.Rage.hit
			s.fury = { id = id, till = os.clock() + time }
			for k = 1, #hero.skills do
				if k ~= i then
					s.cds[k] = 0
				end
			end
			tellFury(player, time)
		end)
	end
	-- очередь семян: каждое бьёт туда, куда игрок целится сейчас (тот же разброс вокруг нового прицела)
	local pips
	if sk.kind == "pips" or sk.kind == "rain" or sk.kind == "shoal" then
		pips = { aim = target, base = target, last = 0, stop = now + delay + shapes[#shapes].t + 0.1 }
		s.pips = pips
	end
	-- куски магмы: прицел запоминается, когда кусок начал падать. Там же потом горит его лужа
	local landed = {}
	if sk.kind == "rain" then
		for _, sh in shapes do
			if sh.fall then
				task.delay(delay + sh.fall, function()
					landed[sh.lob] = pips.aim + sh.off
				end)
			end
		end
	end
	if sk.kind == "crawl" then
		s.lock = now + delay + shapes[#shapes].t
		s.crawl = s.lock
	elseif SkillShapes.Finale[sk.kind] then
		-- удар уже не отменить, поэтому до конца катсцены герой стоит на месте и неуязвим
		local last = delay + SkillShapes.Finale[sk.kind]
		local safe = last + (Balance.SceneSafe[sk.kind] or Balance.SafeAfter[sk.kind])
		s.lock = now + busy
		s.still = s.lock
		s.scene = nil
		if Balance.SceneSafe[sk.kind] then
			-- катсцена длиннее удара: пока она идёт, герой стоит, иначе игрок ушёл бы вслепую. Раньше отпускает H.awake
			s.scene = { short = now + last + Balance.SafeAfter[sk.kind], lock = s.lock, dungeon = dungeon, boss = inBoss }
			s.lock = now + safe - 0.5
			s.still = s.lock
		end
		if dungeon then
			dungeon.safeUntil = now + safe
		elseif inBoss then
			s.wb:protect(player, safe)
		end
	end
	-- на делянке огонь и лужи лежат на земле: блок под ними сломали, значит они уже ниже
	local function settle(list)
		if dungeon or inBoss then
			return list
		end
		local out = {}
		for k, sh in list do
			out[k] = table.clone(sh)
			out[k].a = mine:floorAt(sh.a)
			out[k].b = sh.b and mine:floorAt(sh.b)
		end
		return out
	end
	local trail = {}
	-- пожар Falling Bonfire: у игрока горит не больше Balance.Burn.max пожаров, самый старый гаснет
	local burn
	if shapes[#shapes].burn then
		burn = { on = true }
		s.burns = s.burns or {}
		s.burnSeen = s.burnSeen or {}
		table.insert(s.burns, burn)
		while #s.burns > Balance.Burn.max do
			table.remove(s.burns, 1).on = false
		end
		task.delay(delay + shapes[#shapes].till, function()
			burn.on = false
			local at = table.find(s.burns, burn)
			if at then
				table.remove(s.burns, at)
			end
		end)
	end
	local strikes = SkillShapes.strikes(shapes)
	if id == "Hodrek" then
		-- после последнего удара на земле остаётся трещина: герой тот же и всё ещё там, где начал скилл
		task.delay(delay + strikes[#strikes].t + 0.1, function()
			if lastHit and current(p) == id and s.dungeon == dungeon and s.wb == inBoss and p.world == world and sessions[player] == s then
				local left = settle(lastHit)
				Passives.crack(player, s, id, e, where, left, left[1].b or left[1].a, left[1].r, dmg * (sk.cap or 1))
			end
		end)
	end
	for _, one in strikes do
		task.delay(delay + one.t, function()
			local list = one.shapes
			local first = list[1]
			if poise and poise.hit then
				return strike(list, dmg * one.m * Balance.Answer, tally)
			end
			-- пожар, торнадо и лужи гаснут, если игрок сменил героя
			if (first.burn or first.spin or first.aura or first.crawl or first.rise or first.storm) and current(p) ~= id then
				return
			end
			if first.crawl or first.rise then
				-- герой-лужа: бьём там, где игрок сейчас, и по свежему следу за ним
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not r then
					return
				end
				local at = r.Position - Vector3.new(0, 2.5, 0)
				if arenaC then
					at = Vector3.new(at.X, arenaC.Y + 1.5, at.Z)
				end
				if first.rise then
					return strike({ { a = at, r = first.r } }, dmg * one.m, tally)
				end
				local from = trail[1] or at
				table.insert(trail, 1, (from - at).Magnitude < 20 and at or from)
				trail[7] = nil
				list = {}
				for k, q in trail do
					table.insert(list, { a = trail[k + 1] or q, b = q, r = first.r * (k == 1 and 1 or 0.7) })
				end
				return strike(list, dmg * one.m, tally)
			end
			if first.aura then
				-- торнадо идёт за героем: бьём там, где игрок сейчас
				local r = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if not r then
					return
				end
				list = table.clone(first)
				list.a = arenaC and Vector3.new(r.Position.X, arenaC.Y + 1.5, r.Position.Z) or r.Position - Vector3.new(0, 2.5, 0)
				list = { list }
			end
			if first.lob then
				list = {}
				for k, sh in one.shapes do
					list[k] = { a = landed[sh.lob] or sh.a, r = sh.r }
				end
			end
			if (first.burn or first.spin or first.sink or first.lob or first.storm or first.fury) and not first.go then
				list = settle(list)
			end
			if first.burn then
				if not burn.on then
					return
				end
				-- одна цель горит не чаще раза в Burn.gap, даже если пожары перекрылись. Общий cap скилла тот же
				return strike(list, dmg * one.m, {
					got = tally and tally.got or {}, cap = tally and tally.cap or math.huge,
					seen = s.burnSeen, now = os.clock(), gap = Balance.Burn.gap,
				})
			end
			-- рывок камней (gather) остаётся там, где его показали
			if pips and not first.lob and not first.gather and pips.aim ~= pips.base then
				list = {}
				local from = rootPos(player) or origin
				for _, sh in one.shapes do
					local at = pips.aim + sh.off
					table.insert(list, { a = sh.org and SkillShapes.square(sh, at, from) or at, r = sh.r, box = sh.box, square = sh.square })
				end
			end
			if first.go and first.sink then
				list = settle(list)
			end
			if first.press and current(p) ~= id then
				return
			end
			if first.disc then
				-- небо давит сверху: у каждого столбика круга страдает верхний целый блок
				list = mine:columns(first.a, first.disc)
			end
			strike(list, dmg * one.m, tally)
		end)
	end
end

function H.gate(player, s, p, k)
	local c = s.mine:byKey(k)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if c and c.kind == "gate" and root and not s.dungeon and not s.wb and (s.mine:pos(c.x, c.y, c.z) - root.Position).Magnitude < Config.Reach + 10 then
		startDungeon(player, c)
	end
end

-- сломать данж, если не хочется в него идти
function H.skip(player, s, p, k)
	local c = s.mine:byKey(k)
	if c and c.kind == "gate" and not s.dungeon then
		s.mine:remove(c)
	end
end

-- пропустил появление босса: бой начинается раньше
function H.bossSkip(_, s)
	if s.dungeon then
		s.dungeon:skipIntro()
	end
end

-- катсцена у игрока кончилась или он её пропустил. Клиент этим может только укоротить себе защиту
function H.awake(player, s)
	local sc = s.scene
	if not sc then
		return
	end
	s.scene = nil
	s.lock = math.min(s.lock or 0, sc.lock)
	s.still = math.min(s.still or 0, sc.lock)
	if sc.dungeon then
		sc.dungeon.safeUntil = math.min(sc.dungeon.safeUntil or 0, math.max(os.clock() + 0.5, sc.short))
	elseif sc.boss then
		sc.boss:unprotect(player, math.max(0.5, sc.short - os.clock()))
	end
end
function H.leave(player, s)
	if s.dungeon then
		s.dungeon:finish(false)
	elseif s.wb then
		s.wb:leave(player)
		leaveBoss(player, s)
	end
end

-- портал к мировому боссу на площади
function H.wb(player, s, p)
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	local boss = bossAt(p.world)
	local portal = bossHooks.portal
	if s.dungeon or s.wb or not root or not current(p) or not portal or (portal.Position - root.Position).Magnitude > 20 then
		return
	end
	if not boss:join(player) then
		local t = math.max(0, math.ceil(boss.timer - Balance.WB.Lobby))
		return note(player, string.format("The portal opens in %d:%02d", t // 60, t % 60))
	end
	s.wb = boss
	player:SetAttribute("InBoss", true)
	teleport(player, boss:entry())
end

function H.equip(player, s, p, id)
	if type(id) == "string" and p.heroes[id] and not s.dungeon and not s.wb then
		if id ~= p.equipped then
			Wills.off(player, s, "wake") -- пробуждён был прошлый герой
		end
		if s.fury and s.fury.id ~= id then
			s.fury = nil
			tellFury(player, 0)
		end
		p.equipped = id
		publish(player)
	end
end

-- потратить осколок на героя: он пробуждён навсегда
function H.awaken(player, s, p, id)
	local e = type(id) == "string" and p.heroes[id]
	if not e or e.woke or s.dungeon or s.wb then
		return
	elseif p.shards < 1 then
		return note(player, "You need a " .. Treasures.Shard.name, "bad")
	end
	p.shards -= 1
	e.woke = true
	S2C:FireClient(player, "awaken", id)
	publish(player)
end

-- надеть модель героя или вернуть свой скин. У каждого героя свой выбор, на силу не влияет
function H.costume(player, s, p, id, on)
	if type(id) == "string" and p.heroes[id] and type(on) == "boolean" then
		p.costume[id] = on or nil
		publish(player)
	end
end

function H.level(player, s, p, id, n)
	local e = type(id) == "string" and p.heroes[id]
	if not e or (n ~= 1 and n ~= "max") then
		return
	end
	local was = e.l // Balance.Level.every
	-- "max": сразу до потолка или пока хватает монет
	for _ = 1, n == "max" and Balance.levelCap(p.unlocked) or 1 do
		local cost = Balance.levelCost(id, e.l, e)
		if e.l >= Balance.levelCap(p.unlocked) or p.coins < cost then
			break
		end
		p.coins -= cost
		e.l += 1
	end
	if e.l // Balance.Level.every > was then
		-- прорыв: видят все вокруг
		Passives.tell(player, "breakthrough")
	end
	publish(player)
end

-- ЭВОЛЮЦИЯ: забирает вещь героя, монеты и руду, герой навсегда становится выше редкостью и получает пробуждение
function H.evolve(player, s, p, id)
	if type(id) ~= "string" or not Heroes.ById[id] or s.dungeon or s.wb then
		return
	end
	local why = Balance.evolveNeeds(p, id)
	if why then
		local item = why == "item" and Treasures.ById[Heroes.ById[id].evolve.item].name
		return why ~= "done" and note(player, item and "You need the " .. item or why == "hero" and "Free " .. id .. " first" or why == "coins" and "Not enough coins!" or "Not enough ore!", "bad") or nil
	end
	local q = Balance.Evolve[id]
	p.coins -= q.coins
	for _, c in q.cost do
		p.ores[c.ore] -= c.n
	end
	p.loot[Heroes.ById[id].evolve.item] = nil
	p.heroes[id].evo = true
	publish(player)
	sendState(player)
	S2C:FireClient(player, "evolved", id)
	for _, other in Players:GetPlayers() do
		if other ~= player then
			note(other, player.DisplayName .. " evolved " .. id .. "!", "good")
		end
	end
end

function H.craft(player, s, p, rid)
	local r = type(rid) == "string" and Relics.ById[rid]
	if not r or r.world > p.unlocked or not near(player, s, "smith") then
		return
	end
	for _, c in r.cost do
		if (p.ores[c.ore] or 0) < c.n then
			return note(player, "Not enough ore!", "bad")
		end
	end
	for _, c in r.cost do
		p.ores[c.ore] -= c.n
	end
	p.relics[rid] = (p.relics[rid] or 0) + 1
	note(player, "Crafted " .. r.name .. "!", "good")
	-- сразу надеваем на текущего героя, если это лучше
	local _, e = current(p)
	if e then
		local old = e.r[r.slot] and Relics.ById[e.r[r.slot]]
		if not old or old.bonus < r.bonus then
			if old then
				p.relics[old.id] = (p.relics[old.id] or 0) + 1
			end
			e.r[r.slot] = rid
			p.relics[rid] -= 1
		end
	end
	publish(player)
end

-- именная реликвия героя: следующий уровень
function H.sig(player, s, p, id)
	local e = type(id) == "string" and p.heroes[id]
	if not e or not Relics.Sig[id] or not near(player, s, "smith") then
		return
	end
	local hero, level = Heroes.ById[id], (e.sig or 0) + 1
	if level > Relics.SigMax or Relics.sigWorld(hero, level) > p.unlocked then
		return
	end
	local cost = Relics.sigCost(hero, level)
	for _, c in cost do
		if (p.ores[c.ore] or 0) < c.n then
			return note(player, "Not enough ore!", "bad")
		end
	end
	for _, c in cost do
		p.ores[c.ore] -= c.n
	end
	e.sig = level
	note(player, (level == 1 and "Forged " or "Upgraded ") .. Relics.Sig[id].name .. "! " .. id .. " learned " .. Relics.Sig[id].passive, "good")
	publish(player)
end

-- надеть лучшее из сумки
function H.best(player, s, p, id)
	local e = type(id) == "string" and p.heroes[id]
	if not e then
		return
	end
	for _, slot in Relics.Slots do
		local old = e.r[slot]
		local best = old and Relics.ById[old]
		for _, r in Relics.List do
			if r.slot == slot and (p.relics[r.id] or 0) > 0 and (not best or r.bonus > best.bonus) then
				best = r
			end
		end
		if best and best.id ~= old then
			if old then
				p.relics[old] = (p.relics[old] or 0) + 1
			end
			p.relics[best.id] -= 1
			e.r[slot] = best.id
		end
	end
	publish(player)
end

function H.unslot(player, s, p, id, slot)
	local e = type(id) == "string" and p.heroes[id]
	if e and type(slot) == "string" and e.r[slot] then
		p.relics[e.r[slot]] = (p.relics[e.r[slot]] or 0) + 1
		e.r[slot] = nil
		publish(player)
	end
end

function H.sell(player, s, p, oid)
	local ore = type(oid) == "string" and Worlds.Ores[oid]
	local n = ore and p.ores[oid] or 0
	if n > 0 and near(player, s, "smith") then
		local got = n * Balance.orePrice(ore)
		p.ores[oid] = 0
		p.coins += got
		publish(player)
	end
end

function H.world(player, s, p, w)
	if type(w) ~= "number" or not Worlds.List[w] or w > p.unlocked or s.dungeon or s.wb or os.clock() < (s.worldAt or 0) then
		return
	end
	-- лететь можно от Навигатора или сразу после ядра (кнопка FLY THERE)
	if w ~= s.flyTo and not near(player, s, "navigator") then
		return
	end
	s.flyTo = nil
	s.worldAt = os.clock() + 4
	p.world = w
	for _, t in Treasures.Buttons do
		if not Treasures.works(t, w) then
			Wills.off(player, s, t.id)
		end
	end
	s.mine:setWorld(w)
	teleport(player, s.mine:spawnCFrame())
	welcome(player, p)
	publish(player)
	if p.rolled and Balance.heroOld(p.equipped, w) < 1 then
		note(player, p.equipped .. " is weak in this world. Play a hero from " .. Worlds.List[Heroes.home(w)].name, "bad")
	end
end

function H.lift(player, s, p, i)
	if s.dungeon or s.wb or os.clock() < (s.liftAt or 0) then
		return
	end
	s.liftAt = os.clock() + 1
	if i == 0 then
		teleport(player, s.mine:spawnCFrame())
		return
	end
	local layer = type(i) == "number" and Worlds.List[p.world].layers[i]
	if layer and p.best[p.world] >= layer.from and near(player, s, "navigator") then
		teleport(player, s.mine:chamber(layer.from))
	end
end

-- надеть или снять купленное. Из одного места (slot) надета одна вещь: новый след снимает прежний
local function putOn(p, item, on)
	for _, it in on and item.slot and Npcs.Items or {} do
		if it.slot == item.slot then
			p.wear[it.id] = nil
		end
	end
	p.wear[item.id] = on or nil
end

-- торговец: покупка за монеты. Цену и правила считает сервер.
function H.buy(player, s, p, id)
	local item = type(id) == "string" and Npcs.ItemById[id]
	if not item or not near(player, s, "merchant") then
		return
	end
	if item.kind == "wear" and p.shop[id] then
		return
	end
	local price = Balance.shopPrice(id, p.unlocked, p.world)
	if p.coins < price then
		return note(player, "Not enough coins!", "bad")
	end
	p.coins -= price
	if item.kind == "potion" then
		p.boosts[id] = math.max(p.boosts[id] or 0, os.time()) + Balance.PotionTime
	elseif item.kind == "crate" then
		for i, n in Balance.Crate do
			local ore = Worlds.List[p.world].ores[i].id
			p.ores[ore] = (p.ores[ore] or 0) + n
		end
	else
		p.shop[id] = true
		putOn(p, item, true)
	end
	note(player, "Bought " .. item.name .. "!", "good")
	publish(player)
end

-- надеть или снять купленную вещь
function H.wear(player, s, p, id, on)
	local item = type(id) == "string" and Npcs.ItemById[id]
	if item and item.kind == "wear" and p.shop[id] and type(on) == "boolean" then
		putOn(p, item, on)
		publish(player)
	end
end

-- включить волю: iron, seer или king
function H.will(player, s, p, id)
	local why = current(p) and Wills.use(player, s, p, id)
	if why then
		note(player, why, "bad")
	end
end

-- мастер чернил: цвет обводки Iron Will, шесть hex-знаков. Бесплатно, на силу не влияет
function H.willColor(player, s, p, code)
	local good = Balance.ink(code, true)
	if not good or good == p.ink or not near(player, s, "inker") then
		return
	end
	p.ink = good
	note(player, "New will color!", "good")
	publish(player)
end

-- надеть или снять сокровище
function H.treasure(player, s, p, id, on)
	if type(id) ~= "string" or type(on) ~= "boolean" or not Treasures.wear(p, id, on) then
		return
	end
	if not on then
		Wills.off(player, s, id)
	end
	publish(player)
end

-- кнопка TEST, работает только в Roblox Studio
-- id: какой герой нужен (только для проверки в Studio), иначе случайный
function H.test(player, s, p, what, id)
	id = type(id) == "string" and (Heroes.ById[id] or Balance.WBById[id]) and id or nil
	if not RunService:IsStudio() then
		return
	end
	if what == "coins" then
		p.coins += 1000 + p.coins * 4
		for _, o in Worlds.List[p.world].ores do
			p.ores[o.id] = (p.ores[o.id] or 0) + 20
		end
	elseif what == "hero" then
		local h = Heroes.ById[id] or Heroes.List[rng:NextInteger(1, #Heroes.List)]
		grant(player, h.id)
		p.equipped = h.id
	elseif what == "nocd" then
		-- NO COOLDOWN: скиллы и воли без перезарядки, пока не выключишь
		s.free = not s.free or nil
		player:SetAttribute("NoCooldown", s.free)
		table.clear(s.cds)
		if s.wills then
			table.clear(s.wills.cd)
		end
	elseif what == "world" then
		p.unlocked = #Worlds.List
		for i in p.best do
			p.best[i] = Config.Layers
		end
	elseif what == "boss" then
		bossAt(p.world):spawnNow()
	elseif what == "loot" then
		local got = {}
		for _, t in Treasures.List do
			if not p.loot[t.id] then
				give(p, t)
				table.insert(got, t.id)
			end
		end
		if p.world == Treasures.Shard.world then
			p.shards += 1
			table.insert(got, "shard")
		end
		if #got > 0 then
			S2C:FireClient(player, "loot", got)
		end
	elseif what == "evo" then
		-- всё для эволюции Korrag сразу; уже эволюционировал: вернуть как было и пройти ещё раз
		local e = p.heroes.Korrag
		if not e then
			grant(player, "Korrag")
		elseif e.evo then
			e.evo = nil
		end
		local q = Balance.Evolve.Korrag
		p.equipped, p.loot.mask = "Korrag", true
		p.coins += q.coins
		for _, c in q.cost do
			p.ores[c.ore] = (p.ores[c.ore] or 0) + c.n
		end
	elseif what == "gate" and not s.dungeon and not s.wb then
		local h = Heroes.ById[id] or Heroes.roll(rng, 5, nil, p.world)
		startDungeon(player, { kind = "test", hero = h, y = p.best[p.world], k = -1 })
	end
	publish(player)
end

C2S.OnServerEvent:Connect(function(player, kind, ...)
	local s, p = sessions[player], Data.get(player)
	local fn = type(kind) == "string" and H[kind]
	if s and p and fn then
		fn(player, s, p, ...)
	end
end)

local function onCharacter(player, ch)
	local look = Data.get(player)
	if look then
		dress(player, look)
	end
	local hum = ch:WaitForChild("Humanoid", 10)
	local root = ch:WaitForChild("HumanoidRootPart", 10)
	if not hum or not root then
		return
	end
	local s = sessions[player]
	if s then
		if s.wb then
			s.wb:leave(player)
			s.wb, s.down = nil, nil
			player:SetAttribute("InBoss", false)
		end
		if s.dungeon then
			s.dungeon:finish(false)
		end
		task.wait(0.1)
		teleport(player, s.mine:spawnCFrame())
	end
	local p = Data.get(player)
	if p then
		applyLooks(player, p)
	end
	hum.Died:Connect(function()
		task.wait(2)
		if player.Parent and sessions[player] then
			player:LoadCharacter()
		end
	end)
end

local function onPlayer(player)
	if sessions[player] then
		return
	end
	local slot
	for i = 1, Config.MaxPlots do
		if not slots[i] then
			slot = i
			break
		end
	end
	if not slot then
		player:Kick("Server is full, try again!")
		return
	end
	slots[slot] = player
	local p = Data.load(player)
	if not p then
		slots[slot] = nil
		player:Kick("Could not load your save. Please rejoin!")
		return
	end
	if not player.Parent then
		slots[slot] = nil
		return
	end
	local stats = new("Folder", "leaderstats", player)
	new("IntValue", "Depth", stats)
	new("IntValue", "Heroes", stats)
	local s = { slot = slot, passes = {}, cds = {} }
	s.mine = Mine.new(player, slot, {
		gateInfo = function()
			return p.cleared, s.passes.Luck or boosted(p, "luck")
		end,
		ore = function(from, to, color)
			for _, other in Players:GetPlayers() do
				S2C:FireClient(other, "sink", from, to, color)
			end
		end,
	})
	sessions[player] = s
	if p.world ~= 1 then
		s.mine:setWorld(p.world)
	end
	player.CharacterAdded:Connect(function(ch)
		onCharacter(player, ch)
	end)
	publish(player)
	player:LoadCharacter()
	for key, pass in Config.Passes do
		if pass.id ~= 0 then
			task.spawn(function()
				local ok, owns = pcall(function()
					return MarketplaceService:UserOwnsGamePassAsync(player.UserId, pass.id)
				end)
				if ok and owns then
					s.passes[key] = true
					Data.touch(player)
				end
			end)
		end
	end
end

local function onLeave(player)
	local s = sessions[player]
	sessions[player], looks[player] = nil, nil
	if s then
		if s.wb then
			s.wb:leave(player)
		end
		if s.dungeon then
			s.dungeon:destroy()
		end
		s.mine:destroy()
		slots[s.slot] = nil
	end
	Data.release(player)
end

MarketplaceService.PromptGamePassPurchaseFinished:Connect(function(player, id, bought)
	local s = sessions[player]
	for key, pass in Config.Passes do
		if bought and s and pass.id == id then
			s.passes[key] = true
			Data.touch(player)
			note(player, pass.title .. " activated!", "good")
		end
	end
end)

Players.PlayerAdded:Connect(onPlayer)
Players.PlayerRemoving:Connect(onLeave)
for _, player in Players:GetPlayers() do
	task.spawn(onPlayer, player)
end

local acc = 0
RunService.Heartbeat:Connect(function(dt)
	for _, b in bosses do
		b:step(dt)
	end
	for _, s in sessions do
		if s.dungeon then
			s.dungeon:step(dt)
		end
	end
	acc += dt
	if acc >= 0.15 then
		acc = 0
		for player in Data.dirty do
			Data.dirty[player] = nil
			sendState(player)
		end
		-- кто упал с острова, возвращается домой
		for player, s in sessions do
			local ch = player.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			local prof = Data.get(player)
			if root and prof then
				local id, e = current(prof)
				Passives.tick(player, s, id, e, root.Position)
			end
			if root and not s.wb and not s.dungeon then
				-- блоки есть только вокруг игрока
				s.mine:look((Config.SurfaceY - root.Position.Y) / Config.Cell)
				-- что осталось без опоры: вход в данж падает на дно, порода осыпается
				local feet = {}
				for _, other in Players:GetPlayers() do
					local r = other.Character and other.Character:FindFirstChild("HumanoidRootPart")
					if r then
						table.insert(feet, r.Position)
					end
				end
				reward(player, s.mine:settle(feet))
			end
			if root and s.wb then
				-- упал с арены в море: обратно на площадь
				if root.Position.Y < s.wb.center.Y - 12 then
					teleport(player, s.wb:entry())
				end
			elseif root and s.dungeon then
				-- выпал из арены данжа: обратно ко входу
				if root.Position.Y < s.dungeon.center.Y - 12 then
					teleport(player, s.dungeon:entry())
				end
			elseif root and (root.Position.Y < Config.SurfaceY - (Config.Layers + 12) * Config.Cell or not Mine.inMap(root.Position)) then
				teleport(player, s.mine:spawnCFrame())
			elseif root and root.Position.Y < Config.SurfaceY - 3 and not s.mine:onIsland(root.Position) then
				-- упал в море (или в чужую шахту): домой
				teleport(player, s.mine:spawnCFrame())
			end
			-- зелья: скорость и конец действия
			local p = Data.get(player)
			local hum = ch and ch:FindFirstChildOfClass("Humanoid")
			if p then
				for id, t in p.boosts do
					if t <= os.time() then
						p.boosts[id] = nil
						note(player, Npcs.ItemById[id] and Npcs.ItemById[id].name .. " wore off" or "Potion wore off")
						Data.touch(player)
					end
				end
				local speed = Balance.WalkSpeed * (boosted(p, "speed") and Balance.SpeedBoost or 1) * (s.dungeon and s.dungeon.slow or 1)
				if hum and hum:GetAttribute("Speed") ~= speed then
					hum:SetAttribute("Speed", speed) -- с этой скоростью клиент отпускает героя после скилла
				end
				-- лужа ползёт быстрее, а с молотом в небе герой стоит
				speed *= os.clock() < (s.crawl or 0) and Balance.CrawlSpeed or 1
				speed *= (s.down or os.clock() < (s.still or 0)) and 0 or 1
				if hum and hum.WalkSpeed ~= speed then
					hum.WalkSpeed = speed
				end
			end
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(Config.SaveEvery)
		for player in sessions do
			task.spawn(Data.save, player)
		end
	end
end)

game:BindToClose(function()
	if RunService:IsStudio() then
		return
	end
	local left = 0
	for player in sessions do
		left += 1
		task.spawn(function()
			Data.save(player)
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
end)
