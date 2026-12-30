-- Миры, слои породы и руды.
local Config = require(script.Parent.Config)
local function c(h)
	return Color3.fromHex(h)
end
local M = Enum.Material

local Worlds = {}

-- layer: from = с какой глубины В ПРОЦЕНТАХ пути до ядра (внизу файла переводится в метры), mat = материал, hp = множитель прочности.
-- На каждом слое останавливается лифт. Больше 10 слоёв в окно Навигатора не влезет
local function L(from, name, color, mat, hp)
	return { from = from, name = name, color = c(color), mat = mat, hp = hp or 1 }
end
-- ore: from = с какой глубины, тоже в процентах, w = как часто, val = цена (в "блоках")
local function O(id, name, color, from, w, val)
	return { id = id, name = name, color = c(color), from = from, w = w, val = val }
end

Worlds.List = {
	{
		-- id руд не меняем (coal, iron...): по ним лежат руды в сохранениях
		name = "Pirate Isles", icon = "🏝️", props = "palms", sea = c("1E9BD7"),
		ground = c("EBD49A"), groundMat = M.Sand, core = c("FFB627"),
		sky = { clock = 13.5, ambient = c("98A4B0"), haze = c("BFEAFF"), density = 0.2 },
		layers = {
			L(0, "Beach Sand", "EBD49A", M.Sand, 0.7), L(1, "Packed Sand", "C9A46A", M.Sandstone, 0.85), L(8, "Coral Stone", "D98C7A", M.Limestone),
			L(16, "Tide Clay", "4F9A94", M.Sandstone), L(25, "Shipwreck Rock", "5E6B6E", M.Slate), L(35, "Barnacle Reef", "9A9A6C", M.Pebble),
			L(45, "Abyss Basalt", "243447", M.Basalt), L(57, "Drowned Marble", "9DB6C8", M.Marble), L(70, "Kraken Bedrock", "3B2F4A", M.Rock),
			L(85, "Ember Trench", "5C2B26", M.CrackedLava),
		},
		ores = { O("coal", "Driftwood", "8A6A45", 2, 10, 2), O("iron", "Rusty Coin", "C7783A", 8, 8, 4), O("gold", "Gold Doubloon", "FFCF33", 22, 5, 8),
			O("ruby", "Siren Emerald", "2EE59D", 42, 3.5, 14), O("diamond", "Kraken Pearl", "F4E8FF", 65, 2.5, 25) },
	},
	{
		-- белая пустыня под вечной ночью, вид по картинке владельца
		name = "Hueco Mundo", icon = "🌙", props = "dunes",
		ground = c("E6EFF8"), groundMat = M.Sand, core = c("5FE0FF"),
		sky = { clock = 0, ambient = c("A6BDD6"), haze = c("12303F"), density = 0.24, thick = 1.2, moon = 0 },
		layers = {
			L(0, "Pale Sand", "C2D1E0", M.Sand, 0.8), L(6, "Packed Dune", "9DB1C6", M.Sandstone), L(13, "Bone Drift", "E3DCC8", M.Limestone),
			L(22, "Mask Rubble", "7F8DA0", M.Pebble), L(33, "Petrified Forest", "5F7F86", M.Wood), L(45, "Palace Marble", "B4C8DE", M.Marble),
			L(57, "Midnight Slate", "2B3F63", M.Slate), L(70, "Hollow Deep", "2A2440", M.Basalt), L(84, "Howling Pit", "6A2138", M.CrackedLava),
		},
		ores = { O("shell", "Mask Shard", "F4F1E6", 0, 10, 2), O("pearl", "Moon Quartz", "9AD8FF", 10, 8, 4), O("aqua", "Spirit Crystal", "2FF0C8", 25, 5, 8),
			O("seacrystal", "Hunger Eye", "FF3B5C", 45, 3.5, 14), O("abyss", "Black Moon", "9A5BFF", 68, 2.5, 25) },
	},
	{
		name = "Mars", icon = "🔴", props = "rocks",
		ground = c("C2562E"), groundMat = M.Sand, core = c("FF3B1F"),
		sky = { clock = 17.2, ambient = c("A8705C"), haze = c("E08A5A"), density = 0.38 },
		layers = {
			L(0, "Red Dust", "C2562E", M.Sand, 0.8), L(8, "Rust Rock", "9A3F22", M.Sandstone), L(17, "Canyon Clay", "DB8C55", M.Limestone),
			L(26, "Iron Crust", "6E4638", M.Rock), L(37, "Dry Riverbed", "B8A592", M.Pebble), L(48, "Magma Shell", "3A1C18", M.CrackedLava),
			L(60, "Crater Glass", "6B3560", M.Glacier), L(72, "Alien Alloy", "4F5B57", M.DiamondPlate), L(86, "Reactor Rock", "3F7A4A", M.Basalt),
		},
		ores = { O("rust", "Rust Iron", "FF9A5C", 0, 10, 2), O("redquartz", "Red Quartz", "FF5577", 10, 8, 4), O("opal", "Mars Opal", "FFC8F0", 26, 5, 8),
			O("meteor", "Meteorite", "7DFF6B", 46, 3.5, 14), O("plasma", "Plasma Core", "FF4DF0", 70, 2.5, 25) },
	},
	{
		name = "Crystal Moon", icon = "🌙", props = "crystals",
		ground = c("B9BEDA"), groundMat = M.Salt, core = c("FF9BFF"),
		sky = { clock = 0, ambient = c("7C7CB0"), haze = c("6B62B5"), density = 0.26 },
		layers = {
			L(0, "Moon Dust", "C6CAE0", M.Salt, 0.8), L(8, "Moon Rock", "8A90AE", M.Rock), L(18, "Crater Gravel", "5F6482", M.Pebble),
			L(28, "Violet Glass", "7E5BC4", M.Glacier), L(39, "Comet Ice", "9FD8F0", M.Ice), L(50, "Star Marble", "DDD6F5", M.Marble),
			L(62, "Twilight Slate", "4B3F78", M.Slate), L(74, "Dark Side", "23203F", M.Slate), L(87, "Eclipse Rock", "8F4230", M.Basalt),
		},
		ores = { O("moonstone", "Moonstone", "E8F4FF", 0, 10, 2), O("amethyst", "Amethyst", "A64DFF", 10, 8, 4), O("starshard", "Star Shard", "FFF27A", 28, 5, 8),
			O("lunar", "Lunar Heart", "FF7AB8", 48, 3.5, 14), O("eclipse", "Eclipse Gem", "FF7A1F", 72, 2.5, 25) },
	},
	{
		name = "The Void", icon = "🕳️", props = "void",
		ground = c("2B2140"), groundMat = M.Slate, core = c("FFFFFF"),
		sky = { clock = 0, ambient = c("5A4A80"), haze = c("1C1033"), density = 0.45 },
		layers = {
			L(0, "Void Crust", "3A2C58", M.Slate, 0.8), L(10, "Null Stone", "1E1830", M.Basalt), L(20, "Echo Shale", "4B3A8C", M.Slate),
			L(30, "Broken Time", "14524C", M.Glacier), L(41, "Dead Star", "5E2030", M.CrackedLava), L(52, "God Bone", "E6DCC0", M.Marble),
			L(64, "Frozen Light", "86AEE0", M.Glacier), L(76, "End Rock", "0E0A16", M.Rock), L(89, "Last Horizon", "D9A542", M.Marble),
		},
		ores = { O("darkmatter", "Dark Matter", "7A3DFF", 0, 10, 2), O("voidglass", "Void Glass", "FF2E4D", 12, 8, 4), O("nebula", "Nebula Dust", "FF5CC8", 30, 5, 8),
			O("singularity", "Singularity", "FFFFFF", 50, 3.5, 14), O("godshard", "God Shard", "FFD83D", 74, 2.5, 25) },
	},
}

-- проценты в метры
local function metres(list)
	for _, v in list do
		v.from = v.from > 0 and math.max(1, math.round(v.from * Config.Layers / 100)) or 0
	end
end
Worlds.Ores = {}
for wi, w in Worlds.List do
	metres(w.layers)
	metres(w.ores)
	for oi, o in w.ores do
		o.world = wi
		o.tier = oi
		Worlds.Ores[o.id] = o
	end
end

function Worlds.layerAt(world, y)
	local w = Worlds.List[world]
	local idx = 1
	for i, l in w.layers do
		if y >= l.from then
			idx = i
		end
	end
	return w.layers[idx], idx
end

return Worlds
