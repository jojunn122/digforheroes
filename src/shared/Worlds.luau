-- Миры, слои породы и руды.
local function c(h)
	return Color3.fromHex(h)
end
local M = Enum.Material

local Worlds = {}

-- layer: from = с какой глубины, mat = материал, hp = множитель прочности
local function L(from, name, color, mat, hp)
	return { from = from, name = name, color = c(color), mat = mat, hp = hp or 1 }
end
-- ore: from = с какой глубины, w = как часто, val = цена (в "блоках")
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
			L(25, "Shipwreck Rock", "5E6B6E", M.Slate), L(45, "Abyss Basalt", "243447", M.Basalt), L(70, "Kraken Bedrock", "3B2F4A", M.Rock),
		},
		ores = { O("coal", "Driftwood", "8A6A45", 2, 10, 2), O("iron", "Rusty Coin", "C7783A", 8, 8, 4), O("gold", "Gold Doubloon", "FFCF33", 22, 5, 8),
			O("ruby", "Siren Emerald", "2EE59D", 42, 3.5, 14), O("diamond", "Kraken Pearl", "F4E8FF", 65, 2.5, 25) },
	},
	{
		name = "Kelp World", icon = "🌿", props = "kelp",
		ground = c("2F9E7A"), groundMat = M.Sand, core = c("2BFFC6"),
		sky = { clock = 10, ambient = c("5FA8A0"), haze = c("3FB7A8"), density = 0.42 },
		layers = {
			L(0, "Sea Moss", "3FB68B", M.Grass, 0.8), L(6, "Wet Sand", "D8C48A", M.Sand), L(22, "Coral Rock", "E0698A", M.Limestone),
			L(45, "Prism Stone", "3E8F96", M.Slate), L(70, "Abyss Clay", "1B3A4B", M.Basalt),
		},
		ores = { O("shell", "Shell", "FFE3D0", 0, 10, 2), O("pearl", "Pearl", "FFFFFF", 10, 8, 4), O("aqua", "Aquamarine", "3DFFE0", 25, 5, 8),
			O("seacrystal", "Sea Crystal", "4D8BFF", 45, 3.5, 14), O("abyss", "Abyss Gem", "B04DFF", 68, 2.5, 25) },
	},
	{
		name = "Mars", icon = "🔴", props = "rocks",
		ground = c("C2562E"), groundMat = M.Sand, core = c("FF3B1F"),
		sky = { clock = 17.2, ambient = c("A8705C"), haze = c("E08A5A"), density = 0.38 },
		layers = {
			L(0, "Red Dust", "C2562E", M.Sand, 0.8), L(8, "Rust Rock", "9A3F22", M.Sandstone), L(26, "Iron Crust", "6E4638", M.Rock),
			L(48, "Magma Shell", "3A1C18", M.CrackedLava), L(72, "Alien Alloy", "4F5B57", M.DiamondPlate),
		},
		ores = { O("rust", "Rust Iron", "FF9A5C", 0, 10, 2), O("redquartz", "Red Quartz", "FF5577", 10, 8, 4), O("opal", "Mars Opal", "FFC8F0", 26, 5, 8),
			O("meteor", "Meteorite", "7DFF6B", 46, 3.5, 14), O("plasma", "Plasma Core", "FF4DF0", 70, 2.5, 25) },
	},
	{
		name = "Crystal Moon", icon = "🌙", props = "crystals",
		ground = c("B9BEDA"), groundMat = M.Salt, core = c("FF9BFF"),
		sky = { clock = 0, ambient = c("7C7CB0"), haze = c("6B62B5"), density = 0.26 },
		layers = {
			L(0, "Moon Dust", "C6CAE0", M.Salt, 0.8), L(8, "Moon Rock", "8A90AE", M.Rock), L(28, "Violet Glass", "7E5BC4", M.Glacier),
			L(50, "Star Marble", "DDD6F5", M.Marble), L(74, "Dark Side", "23203F", M.Slate),
		},
		ores = { O("moonstone", "Moonstone", "E8F4FF", 0, 10, 2), O("amethyst", "Amethyst", "A64DFF", 10, 8, 4), O("starshard", "Star Shard", "FFF27A", 28, 5, 8),
			O("lunar", "Lunar Heart", "FF7AB8", 48, 3.5, 14), O("eclipse", "Eclipse Gem", "FF7A1F", 72, 2.5, 25) },
	},
	{
		name = "The Void", icon = "🕳️", props = "void",
		ground = c("2B2140"), groundMat = M.Slate, core = c("FFFFFF"),
		sky = { clock = 0, ambient = c("5A4A80"), haze = c("1C1033"), density = 0.45 },
		layers = {
			L(0, "Void Crust", "3A2C58", M.Slate, 0.8), L(10, "Null Stone", "1E1830", M.Basalt), L(30, "Broken Time", "14524C", M.Glacier),
			L(52, "God Bone", "E6DCC0", M.Marble), L(76, "End Rock", "0E0A16", M.Rock),
		},
		ores = { O("darkmatter", "Dark Matter", "7A3DFF", 0, 10, 2), O("voidglass", "Void Glass", "3DF5FF", 12, 8, 4), O("nebula", "Nebula Dust", "FF5CC8", 30, 5, 8),
			O("singularity", "Singularity", "FFFFFF", 50, 3.5, 14), O("godshard", "God Shard", "FFD83D", 74, 2.5, 25) },
	},
}

Worlds.Ores = {}
for wi, w in Worlds.List do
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
