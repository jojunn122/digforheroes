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
	atk = { "Rusty Cutlass", "Tide Blade", "Meteor Edge", "Moon Reaper", "Godslayer" },
	hp = { "Captain's Coat", "Pearl Guard", "Mars Shell", "Lunar Aegis", "Null Armor" },
	skill = { "Doubloon Ring", "Aqua Ring", "Opal Ring", "Star Ring", "Infinity Ring" },
	luck = { "Driftwood Charm", "Shell Charm", "Rust Charm", "Dream Charm", "Fate Charm" },
}
-- { номер руды в мире, сколько }
local recipe = {
	luck = { { 1, 12 }, { 2, 5 } },
	atk = { { 2, 14 }, { 3, 5 } },
	skill = { { 3, 12 }, { 4, 4 } },
	hp = { { 4, 8 }, { 5, 4 } },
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

function Relics.describe(relic)
	return string.format(Relics.SlotInfo[relic.slot].text, relic.bonus)
end

return Relics
