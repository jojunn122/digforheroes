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
		dread = { "Bring me shards... I will forge them into your bones.", "The furnace is hungry tonight.", "Hear that? The metal is still screaming." },
	},
	{
		id = "navigator", hex = "4BD15F", name = "Navigator", sub = "Worlds", panel = "worlds", at = 330, color = Color3.fromHex("4BD15F"),
		colors = { Color3.fromHex("2E8BFF"), Color3.fromHex("B5F1FF") },
		look = { mesh = "NavigatorMesh", crew = "navigator", hair = "short", hc = "E8403A", skin = "E8403A", top = "2E4C8C", bot = "F4EBD8", acc = "FFCF33" },
		lines = { "Squawk! Where to, captain?", "The sea is wide and the core is deep!", "Break a core and I'll chart the next world!" },
		dread = { "The moon never moves here. I stopped counting nights.", "All paths lead down... only one leads out.", "Break the core, before the dunes learn your name." },
	},
	{
		id = "merchant", hex = "FFC83D", name = "Merchant", sub = "Shop", panel = "merchant", at = 90, color = Color3.fromHex("FFC83D"),
		colors = { Color3.fromHex("FFC83D"), Color3.fromHex("FFF6C8") },
		look = { mesh = "MerchantMesh", crew = "merchant", hair = "short", hc = "F29A3C", skin = "FBF3E4", top = "8F1526", bot = "3B2F4A", acc = "FFC940" },
		lines = { "Fresh potions! Shiny hats! Purr-fect prices!", "Coins for treasure, treasure for coins!", "Looking sharp? Look sharper, meow!" },
		dread = { "Every mask had a face once. Want one, meow?", "Fair prices... your shadow would do too.", "Nine lives, and I sold eight of them." },
	},
}
-- Мастер чернил: красит обводку Iron Will. Стоит не в таверне, а в своём шатре на площади (server/InkDen): r стадов от центра,
-- лицом к таверне
Npcs.Ink = {
	id = "inker", hex = "C77BFF", name = "Ink Master", sub = "Will Colors", panel = "ink", at = 135, r = 43, color = Color3.fromHex("C77BFF"),
	colors = { Color3.fromHex("2BE0FF"), Color3.fromHex("FF8AD0") },
	look = { mesh = "InkerMesh", crew = "inker", hair = "none", hc = "6E42C4", skin = "9A6BE8", top = "5A3E34", bot = "33405E", acc = "2BE0FF" },
	lines = { "Black is only the base. Pick your glow!", "Eight arms, a million colors!", "Hold still... this ink never fades!" },
	dread = { "This ink was dug from the dark. It remembers.", "Hold still... the last one moved.", "What color is your soul? Let me see." },
}
-- В мире 2 те же торговцы одеты страшнее (Dread) и говорят другое (dread)
function Npcs.spooky(world)
	return world == 2
end
function Npcs.look(npc, world)
	if not Npcs.spooky(world) then
		return npc.look
	end
	local look = table.clone(npc.look)
	look.dread = npc.id
	return look
end
-- все NPC порта: трое в таверне и мастер чернил
Npcs.All = table.clone(Npcs.List)
table.insert(Npcs.All, Npcs.Ink)
Npcs.ById = {}
for _, n in Npcs.All do
	Npcs.ById[n.id] = n
end

-- где стоит NPC: за прилавком таверны, спиной к залу, лицом к островам. R: от центра порта, DECK: пол таверны
-- над землёй, STEP: помост за прилавком, SIZE: NPC чуть крупнее игрока
Npcs.R, Npcs.DECK, Npcs.STEP, Npcs.SIZE = 14, 1, 0.6, 1.25
function Npcs.feet(npc)
	if npc.r then
		return Layout.face(npc.at, npc.r, false, Npcs.STEP)
	end
	return Layout.face(npc.at, Npcs.R, true, Npcs.DECK + Npcs.STEP)
end

-- kind: potion (действует 5 минут), crate (сразу даёт руду этого мира, Balance.Crate) или wear (носится всегда, можно снять).
-- color: цвет карточки, картинка: Wares[id]. slot: из одного места надета одна вещь. trail: два цвета следа
local hex = Color3.fromHex
Npcs.Items = {
	{ id = "speed", kind = "potion", name = "Speed Potion", icon = "🧪", color = hex("2FA8FF"), desc = "Run 50% faster" },
	{ id = "luck", kind = "potion", name = "Luck Potion", icon = "🍀", color = hex("2FC95A"), desc = "More dungeons, rarer heroes" },
	{ id = "might", kind = "potion", name = "Might Potion", icon = "⚔️", color = hex("FF3550"), desc = "+25% damage to blocks and foes" },
	{ id = "gold", kind = "potion", name = "Gold Potion", icon = "💰", color = hex("FFA914"), desc = "+50% coins from blocks" },
	{ id = "crate", kind = "crate", name = "Ore Crate", icon = "📦", color = hex("C77B3E"), desc = "Ore of your world" },
	{ id = "trail", kind = "wear", slot = "trail", name = "Sea Spray Trail", icon = "🌊", color = hex("2BB6E8"), desc = "A sparkling wave follows you", trail = { hex("7FE3FF"), hex("FFFFFF") } },
	{ id = "ember", kind = "wear", slot = "trail", name = "Ember Trail", icon = "🔥", color = hex("FF6A1E"), desc = "Burning sparks follow you", trail = { hex("FFC04A"), hex("E0261E") } },
	{ id = "void", kind = "wear", slot = "trail", name = "Void Trail", icon = "🌌", color = hex("8A3DFF"), desc = "A rift of dark light follows you", trail = { hex("D9A6FF"), hex("4A12C8") } },
	{ id = "hat", kind = "wear", name = "Pirate Hat", icon = "🎩", color = hex("6C5AA8"), desc = "A captain's hat for your hero" },
	{ id = "pick", kind = "wear", name = "Gold Pickaxe", icon = "⛏️", color = hex("E0A21E"), desc = "A shiny pickaxe in your hand" },
}
Npcs.ItemById = {}
for _, it in Npcs.Items do
	Npcs.ItemById[it.id] = it
end

return Npcs
