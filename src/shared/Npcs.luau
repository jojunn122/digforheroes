-- NPC на площади порта (общие для всех игроков) и товары торговца. Цены лежат в Balance.
local Layout = require(script.Parent.Layout)
local Npcs = {}

-- hex: цвет вывески. at: с какой стороны таверны стоит, в градусах. panel: какое окно открывает.
Npcs.List = {
	{
		id = "smith", hex = "FF8A3D", name = "Relic Smith", sub = "Relics", panel = "forge", at = 210, color = Color3.fromHex("FF8A3D"),
		colors = { Color3.fromHex("FF8A3D"), Color3.fromHex("FFD9A0") },
		look = { mesh = "SmithMesh", crew = "smith", hair = "none", hc = "47627E", skin = "7FA0BC", top = "7A4A2C", bot = "3A3C48", acc = "FF8A3D" },
		lines = { "Bring me ore and I'll forge you a relic!", "Sharp steel, sharper teeth!", "Driftwood, doubloons... I can chew through anything!" },
	},
	{
		id = "navigator", hex = "4BD15F", name = "Navigator", sub = "Worlds", panel = "worlds", at = 330, color = Color3.fromHex("4BD15F"),
		colors = { Color3.fromHex("2E8BFF"), Color3.fromHex("B5F1FF") },
		look = { mesh = "NavigatorMesh", crew = "navigator", hair = "short", hc = "E8403A", skin = "E8403A", top = "2E4C8C", bot = "F4EBD8", acc = "FFCF33" },
		lines = { "Squawk! Where to, captain?", "The sea is wide and the core is deep!", "Break a core and I'll chart the next world!" },
	},
	{
		id = "merchant", hex = "FFC83D", name = "Merchant", sub = "Shop", panel = "merchant", at = 90, color = Color3.fromHex("FFC83D"),
		colors = { Color3.fromHex("FFC83D"), Color3.fromHex("FFF6C8") },
		look = { mesh = "MerchantMesh", crew = "merchant", hair = "short", hc = "F29A3C", skin = "FBF3E4", top = "8F1526", bot = "3B2F4A", acc = "FFC940" },
		lines = { "Fresh potions! Shiny hats! Purr-fect prices!", "Coins for treasure, treasure for coins!", "Looking sharp? Look sharper, meow!" },
	},
}
Npcs.ById = {}
for _, n in Npcs.List do
	Npcs.ById[n.id] = n
end

-- где стоит NPC: за прилавком таверны, спиной к залу, лицом к островам. R: от центра порта, DECK: пол таверны
-- над землёй, STEP: помост за прилавком, SIZE: NPC чуть крупнее игрока
Npcs.R, Npcs.DECK, Npcs.STEP, Npcs.SIZE = 14, 1, 0.6, 1.25
function Npcs.feet(npc)
	return Layout.face(npc.at, Npcs.R, true, Npcs.DECK + Npcs.STEP)
end

-- kind: potion (действует 5 минут) или wear (носится всегда, можно снять)
Npcs.Items = {
	{ id = "speed", kind = "potion", name = "Speed Potion", icon = "🧪", desc = "Run 50% faster for 5 minutes" },
	{ id = "luck", kind = "potion", name = "Luck Potion", icon = "🍀", desc = "More dungeons and rarer heroes for 5 minutes" },
	{ id = "trail", kind = "wear", name = "Sea Spray Trail", icon = "🌊", desc = "A sparkly trail follows you" },
	{ id = "hat", kind = "wear", name = "Pirate Hat", icon = "🎩", desc = "A captain's hat for your hero" },
	{ id = "pick", kind = "wear", name = "Gold Pickaxe", icon = "⛏️", desc = "A shiny pickaxe in your hero's hand" },
}
Npcs.ItemById = {}
for _, it in Npcs.Items do
	Npcs.ItemById[it.id] = it
end

return Npcs
