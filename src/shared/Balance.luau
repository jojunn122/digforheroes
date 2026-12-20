-- Все формулы в одном месте.
local Config = require(script.Parent.Config)
local Heroes = require(script.Parent.Heroes)
local Relics = require(script.Parent.Relics)
local Worlds = require(script.Parent.Worlds)

local B = {}

function B.absDepth(world, y)
	return (world - 1) * Config.Layers + y
end

B.BaseHp = 20
B.Growth = 1.032 -- прочность растёт на 3.2% с каждым метром

function B.rawHp(world, y)
	return B.BaseHp * B.Growth ^ B.absDepth(world, y)
end

-- прочность блока
function B.blockHp(world, y)
	local hp = B.rawHp(world, y)
	if y >= Config.Layers then
		return hp * 8
	end
	return hp * Worlds.layerAt(world, y).hp
end

function B.blockCoins(hp)
	return math.max(1, math.ceil(hp ^ 0.9 * 0.5))
end

function B.orePrice(ore)
	return math.ceil(B.blockCoins(B.blockHp(ore.world, ore.from)) * ore.val)
end

-- entry = { l = уровень, s = звёзды, r = { atk = "atk1", ... } }
function B.bonus(entry, slot)
	local id = entry.r and entry.r[slot]
	local relic = id and Relics.ById[id]
	return relic and relic.bonus / 100 or 0
end

function B.power(id, entry)
	local base = Heroes.rarity(id).base
	return base * 1.07 ^ (entry.l - 1) * (1 + 0.3 * entry.s) * (1 + B.bonus(entry, "atk"))
end

function B.skillDamage(id, entry, i)
	return B.power(id, entry) * Heroes.ById[id].skills[i].mult * (1 + B.bonus(entry, "skill"))
end

function B.maxHp(id, entry)
	return math.floor((100 + 12 * (Heroes.ById[id].rarity - 1)) * (1 + 0.012 * (entry.l - 1)) * (1 + B.bonus(entry, "hp")))
end

-- потолок уровня растёт с каждым открытым миром
function B.levelCap(unlocked)
	return 5 + 25 * unlocked
end

function B.levelCost(id, l)
	return math.ceil(20 * Heroes.ById[id].rarity ^ 1.3 * 1.098 ^ (l - 1))
end

function B.luck(world, y, lucky)
	local l = 1 + 1.4 * (B.absDepth(world, y) / (Config.Layers * #Worlds.List)) ^ 0.8
	return lucky and l * 1.15 or l
end

-- сколько силы советуем для данжа: в 10 раз больше с каждым миром
function B.recommended(world, y)
	return 11 * 1.0233 ^ B.absDepth(world, y)
end

-- то же, но с учётом редкости босса: это число видит игрок
function B.recommendedFor(world, y, rarity)
	return B.recommended(world, y) * (1 + 0.22 * (rarity - 1))
end

-- здоровье мобов в данже считается от этого числа
function B.dungeonHp(world, y)
	return B.recommended(world, y) * 5
end

-- NPC и торговец
B.NpcRange = 16 -- дальше этого окно NPC закрывается, и сервер не принимает покупки
B.PotionTime = 300 -- зелье действует 5 минут
B.SpeedBoost = 1.5 -- зелье скорости
B.WalkSpeed = 16
B.PotionPrice = { speed = 300, luck = 1200 } -- в первом мире, дальше в 15 раз дороже за каждый открытый мир
B.WearPrice = { trail = 2500, hat = 6000, pick = 20000 }

function B.shopPrice(id, unlocked)
	if B.PotionPrice[id] then
		return math.ceil(B.PotionPrice[id] * 15 ^ (unlocked - 1))
	end
	return B.WearPrice[id]
end

-- самая высокая редкость в данжах мира
function B.maxRarity(world)
	return math.min(4 + world, #Heroes.Rarities)
end

return B
