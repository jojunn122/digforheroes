-- Реликвии: по 4 на каждый мир. Крафтятся из руд этого мира.
local Worlds = require(script.Parent.Worlds)

local Relics = { List = {}, ById = {} }

Relics.Slots = { "atk", "hp", "skill", "luck" }
Relics.SlotInfo = {
	atk = { name = "Weapon", icon = "⚔️", text = "Power +%d%%" },
	hp = { name = "Armor", icon = "🛡️", text = "Health +%d%%" },
	skill = { name = "Ring", icon = "💍", text = "Skill damage +%d%%" },
	luck = { name = "Charm", icon = "🍀", text = "Coins and ore +%d%%" },
}

local bonus = {
	atk = { 40, 100, 220, 450, 900 },
	hp = { 30, 70, 120, 190, 280 },
	skill = { 20, 45, 80, 130, 200 },
	luck = { 25, 60, 110, 180, 280 },
}
local names = {
	atk = { "Rusty Cutlass", "Pale Fang", "Meteor Edge", "Moon Reaper", "Godslayer" },
	hp = { "Captain's Coat", "Bone Carapace", "Mars Shell", "Lunar Aegis", "Null Armor" },
	skill = { "Doubloon Ring", "Spirit Ring", "Opal Ring", "Star Ring", "Infinity Ring" },
	luck = { "Driftwood Charm", "Mask Charm", "Rust Charm", "Dream Charm", "Fate Charm" },
}
-- { номер руды в мире, сколько }
local recipe = {
	luck = { { 1, 6 }, { 2, 3 } },
	atk = { { 2, 8 }, { 3, 3 } },
	skill = { { 3, 6 }, { 4, 2 } },
	hp = { { 4, 4 }, { 5, 2 } },
}

for w, world in Worlds.List do
	for _, slot in { "luck", "atk", "skill", "hp" } do
		local cost = {}
		for _, r in recipe[slot] do
			table.insert(cost, { ore = world.ores[r[1]].id, n = r[2] })
		end
		local relic = {
			id = slot .. w, slot = slot, world = w, name = names[slot][w],
			bonus = bonus[slot][w], cost = cost, color = world.ores[recipe[slot][2][1]].color,
		}
		table.insert(Relics.List, relic)
		Relics.ById[relic.id] = relic
	end
end

-- ИМЕННЫЕ РЕЛИКВИИ: по одной на героя. Надеть их можно только на своего героя, поэтому в сумку они не попадают:
-- в профиле у героя лежит одно число sig (уровень, 0 или nil: ещё нет). Каждый уровень куётся из руд следующего мира.
-- Силы они не дают, только пассивку. Числа по уровням: v. Что именно происходит, считает server/Passives, модели в Regalia, эффекты в client/Charms.
Relics.SigMax = 5
Relics.Sig = {
	Bozzo = { name = "Captain's Straw Hat", passive = "Rubber Rhythm", color = Color3.fromHex("FFC83D"),
		text = "Every 5th punch hits x%s and splashes around", v = { 2.5, 2.8, 3.1, 3.5, 4 } },
	Tazo = { name = "Three Oath Blades", passive = "Flow State", color = Color3.fromHex("FF8A1E"),
		text = "Keep punching: each punch adds 4%% damage, up to +%s%%", v = { 20, 25, 30, 35, 40 } },
	Skarn = { name = "Soul Violin", passive = "Encore", color = Color3.fromHex("7FD8FF"),
		text = "Every 4th skill gives back %s%% of its cooldown", v = { 50, 55, 60, 65, 70 } },
	Tilda = { name = "Tempest Staff", passive = "Static Charge", color = Color3.fromHex("FFE03D"),
		text = "Every 6 s your punch calls lightning on %s targets", v = { 3, 4, 5, 6, 7 } },
	Bramble = { name = "Lucky Slingshot", passive = "Green Thumb", color = Color3.fromHex("4FCB4A"),
		text = "%s%% double ore. Ore saves seeds (max 5): heal 12%% in fights", v = { 15, 20, 25, 30, 35 } },
	Rukko = { name = "Blazing Shoe", passive = "Preheat", color = Color3.fromHex("FF7A1F"),
		text = "After a skill your punches burn for 4 s: +%s%% damage", v = { 50, 60, 70, 85, 100 } },
	Brannok = { name = "Magma Fist", passive = "Living Furnace", color = Color3.fromHex("FF6A1A"),
		text = "Dig or fight: all around you burns, not your floor. %s%% power a second", v = { 25, 30, 35, 40, 50 } },
	Selka = { name = "Gravity Cane", passive = "Bent Space", color = Color3.fromHex("B07BFF"),
		text = "Every 8 s one attack bends past you. %s%% chance to pull out one more ore", v = { 20, 25, 30, 35, 40 } },
	Tolm = { name = "Hollow Dusk Mask", passive = "Feed the Mask", color = Color3.fromHex("FF3F72"),
		text = "10 hits wake the mask for 8 s: +%s%% damage, each hit heals 3%%", v = { 40, 50, 60, 70, 85 } },
	Neva = { name = "Snowglass Comb", passive = "Cold Snap", color = Color3.fromHex("8FE4FF"),
		text = "Every 3rd skill is frozen through: +%s%% damage", v = { 30, 38, 46, 54, 65 } },
	Korrag = { name = "Heart of Ruin", passive = "Dead Weight", color = Color3.fromHex("F0A52A"),
		text = "Hold your skills for 6 s: the next one hits up to +%s%% harder", v = { 40, 50, 60, 70, 85 } },
	Hodrek = { name = "Titan's Bisento", passive = "Aftershock", color = Color3.fromHex("25C7C4"),
		text = "Skills leave cracks, the next bursts them: %s%% damage, stun", v = { 25, 30, 35, 40, 50 } },
}

-- руды какого мира нужны на уровень level
function Relics.sigWorld(hero, level)
	return math.min(hero.world + level - 1, #Worlds.List)
end
function Relics.sigCost(hero, level)
	local ores = Worlds.List[Relics.sigWorld(hero, level)].ores
	return { { ore = ores[2].id, n = 6 }, { ore = ores[3].id, n = 4 }, { ore = ores[4].id, n = 2 } }
end
-- next: показать и число следующего уровня («18 → 21»)
function Relics.sigText(id, level, next)
	local d = Relics.Sig[id]
	local n = tostring(d.v[math.clamp(level, 1, Relics.SigMax)])
	if next and level > 0 and level < Relics.SigMax then
		n ..= " → " .. d.v[level + 1]
	end
	return string.format(d.text, n)
end

function Relics.describe(relic)
	return string.format(Relics.SlotInfo[relic.slot].text, relic.bonus)
end

return Relics
