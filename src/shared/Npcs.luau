-- NPC в начале дороги (общие для всех игроков) и товары торговца. Цены лежат в Balance.
local Npcs = {}

-- hex: цвет вывески будки. x, z: где стоит на дороге. panel: какое окно открывает.
Npcs.List = {
	{
		id = "smith", hex = "FF8A3D", name = "Relic Smith", sub = "Relics", panel = "forge", x = -192, z = -13, color = Color3.fromHex("FF8A3D"),
		colors = { Color3.fromHex("FF8A3D"), Color3.fromHex("FFD9A0") },
		look = { mesh = "SmithMesh", crew = "smith", hair = "short", hc = "2B1A10", skin = "C98E62", top = "5A3A24", bot = "2B2B33", acc = "FF8A3D" },
		lines = { "Bring me ore and I'll forge you a relic!", "Sharp steel, strong heart!", "Driftwood, doubloons... I can work with anything!" },
	},
	{
		id = "navigator", hex = "4BD15F", name = "Navigator", sub = "Worlds", panel = "worlds", x = -192, z = 13, color = Color3.fromHex("4BD15F"),
		colors = { Color3.fromHex("2E8BFF"), Color3.fromHex("B5F1FF") },
		look = { mesh = "NavigatorMesh", crew = "navigator", hair = "long", hc = "3B2416", skin = "F2C9A1", top = "1F3F8F", bot = "F4EBD8", acc = "FFCF33" },
		lines = { "Where to, captain?", "The sea is wide and the core is deep!", "Break a core and I'll chart the next world!" },
	},
	{
		id = "merchant", hex = "FFC83D", name = "Merchant", sub = "Shop", panel = "merchant", x = -174, z = -13, color = Color3.fromHex("FFC83D"),
		colors = { Color3.fromHex("FFC83D"), Color3.fromHex("FFF6C8") },
		look = { mesh = "MerchantMesh", crew = "merchant", hair = "bob", hc = "8F1526", skin = "FFE0C8", top = "8F1526", bot = "3B2F4A", acc = "FFC940" },
		lines = { "Fresh potions! Shiny hats! Best prices on the isles!", "Coins for treasure, treasure for coins!", "Looking sharp? Look sharper!" },
	},
}
Npcs.ById = {}
for _, n in Npcs.List do
	Npcs.ById[n.id] = n
end

-- где стоит NPC: в начале дороги у края, лицом к середине дороги
function Npcs.feet(npc, top)
	local p = Vector3.new(npc.x, top, npc.z)
	return CFrame.lookAt(p, p + Vector3.new(0, 0, npc.z > 0 and -1 or 1))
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
