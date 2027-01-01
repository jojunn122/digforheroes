-- СОКРОВИЩА МИРОВЫХ БОССОВ: три воли и вещи. Воли и вещи падают со своего босса (шанс Balance.WB.Drop на каждое).
-- ВОЛИ ЭТО МЕХАНИКА МИРА 1 и работают только в нём (слово владельца, 2026-12-31): у каждого мира своя особенность. Вещи берутся с собой, но в новых мирах слабеют (Balance.Old.relic).
-- Воля включается своей кнопкой, числа в Balance.Wills. Вещь надевается на персонажа и даёт один бонус stat, модели в Plunder.
-- В профиле: loot[id] = есть, worn[id] = надето. В одном месте (slot) одна вещь, воли надеваются все три сразу.
local Balance = require(script.Parent.Balance)

local hex = Color3.fromHex
local W = Balance.Wills
local T = { Slots = { "head", "body", "back" }, SlotName = { head = "HEAD", body = "BODY", back = "BACK" } }

-- key: клавиша, pad: кнопка геймпада, color: краска, lit: её свет
T.Wills = {
	{ id = "iron", name = "Iron Will", key = "Z", pad = "DPadLeft", color = hex("4C5F8A"), lit = hex("DDE6F4"),
		text = "+" .. math.floor((W.iron.all - 1) * 100 + 0.5) .. "% damage to blocks and foes, x" .. W.iron.boss .. " to bosses for " .. W.iron.time .. " s" },
	{ id = "seer", name = "Seer's Will", key = "X", pad = "DPadUp", color = hex("12A88F"), lit = hex("A8FFE9"),
		text = "See where the boss strikes next. The next " .. W.seer.n .. " hits miss: you blink to a safe spot (" .. W.seer.time .. " s)" },
	{ id = "king", name = "King's Will", key = "C", pad = "DPadRight", color = hex("C2142E"), lit = hex("FF9AA0"),
		text = "A pulse of pure will. Shatters up to " .. W.king.blocks .. " blocks around you and stuns every foe for " .. W.king.stun .. " s, even world bosses" },
}
-- stat: coins монеты с блоков, ore руда, dig урон по блокам, boss урон по боссам, hp здоровье, guard меньше урона от врагов
T.Gear = {
	{ id = "crown", boss = "morrow", slot = "head", name = "Crimson Crown", stat = "coins", v = 0.15, color = hex("E8B23A"), text = "+15% coins from blocks" },
	{ id = "coat", boss = "morrow", slot = "body", name = "King's Coat", stat = "guard", v = 0.15, color = hex("C2142E"), text = "-15% damage taken in fights" },
	{ id = "saber", boss = "morrow", slot = "back", name = "Black Saber", stat = "boss", v = 0.15, color = hex("FF2A3C"), text = "+15% damage to bosses" },
}
-- ВЕЩИ ДЛЯ ЭВОЛЮЦИИ: не надеваются и силы не дают, их забирает кнопка EVOLVE (Balance.Evolve). Лежат в loot, как сокровища.
-- После эволюции вещь видно на модели своего героя
T.Evo = {
	{ id = "mask", hero = "Korrag", slot = "face", evo = true, name = "Mask of Ruin", color = hex("D3122C"), lit = hex("FF8A8F"), text = "Korrag's true face. He needs it to evolve" },
}
T.List, T.ById = {}, {}
for _, w in T.Wills do
	w.will, w.boss, w.world = true, "morrow", 1
end
for _, list in { T.Wills, T.Gear } do
	for _, t in list do
		table.insert(T.List, t)
		T.ById[t.id] = t
	end
end

-- МИР 2: осколок падает с Morthul (тот же шанс Drop, копится: profile.shards). Один осколок пробуждает одного героя навсегда (Balance.Awake), и у героя появляется кнопка Awaken.
-- В List их нет: осколок это не вещь, а счёт, и надеть его нельзя
local A = Balance.Awake
T.Shard = { id = "shard", boss = "colossus", world = A.world, name = "Voidheart Shard", color = hex("5B2BD6"), lit = hex("CDB8FF"),
	text = "Fuse it with a hero to awaken them forever: +" .. math.floor((A.power - 1) * 100 + 0.5) .. "% power and health in world 2, and a new button: AWAKEN" }
T.Awake = { id = "wake", will = true, hero = true, world = A.world, boss = "colossus", name = "Awaken", key = "Z", pad = "DPadLeft", color = hex("6A35E8"), lit = hex("CDB8FF"),
	text = "x" .. W.wake.all .. " damage for " .. W.wake.time .. " s" }
T.ById.shard, T.ById.wake = T.Shard, T.Awake
-- всё, у чего есть своя кнопка у скиллов
T.Buttons = { T.Wills[1], T.Wills[2], T.Wills[3], T.Awake }
-- есть ли у игрока эта кнопка. p: профиль или то, что от него видит клиент
function T.ready(p, t)
	if not T.works(t, p.world) then
		return false
	elseif t.hero then
		local e = p.heroes and p.heroes[p.equipped]
		return e ~= nil and e.woke == true
	end
	return p.loot ~= nil and p.loot[t.id] == true and p.worn[t.id] == true
end
for _, t in T.Evo do
	T.ById[t.id] = t
end
-- какие вещи для эволюции ещё могут выпасть игроку. hero: только этого героя (его данж), nil: любого (мировой босс)
function T.evoFrom(p, hero)
	local out = {}
	for _, t in T.Evo do
		local e = p.heroes[t.hero]
		if (hero == nil or t.hero == hero) and not p.loot[t.id] and not (e and e.evo) then
			table.insert(out, t)
		end
	end
	return out
end

-- что может выпасть с босса id
function T.from(id)
	local out = {}
	for _, t in T.List do
		if t.boss == id then
			table.insert(out, t)
		end
	end
	return out
end

-- работает ли вещь или воля в этом мире
function T.works(t, world)
	return not t.will or t.world == world
end

-- бонус надетых вещей, доля. p: профиль с loot, worn и world
function T.bonus(p, stat)
	local sum = 0
	for _, t in T.Gear do
		if t.stat == stat and p.worn[t.id] and p.loot[t.id] then
			sum += t.v * Balance.relicOld(Balance.WBById[t.boss].world, p.world)
		end
	end
	return sum
end

-- надеть или снять. Вещь занимает место другой вещи
function T.wear(p, id, on)
	local t = T.ById[id]
	if not t or t.evo or not p.loot[id] then
		return false
	end
	if on and not t.will then
		for _, o in T.Gear do
			if o.slot == t.slot then
				p.worn[o.id] = nil
			end
		end
	end
	p.worn[id] = on or nil
	return true
end

-- что видно на игроке, одной строкой для атрибута: "crown,coat,"
function T.outfit(p)
	local s = ""
	for _, t in T.Gear do
		if p.worn[t.id] and p.loot[t.id] then
			s ..= t.id .. ","
		end
	end
	return s
end

return T
