-- Редкости и герои. Хочешь нового героя: скопируй строку, поменяй имя, цвета и скиллы.
local function c(h)
	return Color3.fromHex(h)
end

local Heroes = {}

Heroes.Rarities = {
	{ name = "Common", color = c("B8C0CC"), base = 5, weight = 55 },
	{ name = "Rare", color = c("4BA3FF"), base = 8, weight = 26 },
	{ name = "Super Rare", color = c("35D6A0"), base = 13, weight = 11 },
	{ name = "Epic", color = c("B45CFF"), base = 21, weight = 5 },
	{ name = "Legendary", color = c("FFB020"), base = 34, weight = 2.2 },
	{ name = "Mythic", color = c("FF3D6E"), base = 55, weight = 0.6 },
	{ name = "Secret", color = c("F4F4F4"), base = 90, weight = 0.16 },
	{ name = "Galactic", color = c("6A5CFF"), base = 150, weight = 0.03 },
	{ name = "GODLIUS", color = c("FFE95C"), base = 260, weight = 0.01 },
}

Heroes.Elements = {
	Earth = { c("C98A4B"), c("FFD9A0") },
	Wind = { c("8CF0C8"), c("F0FFFA") },
	Fire = { c("FF5A1F"), c("FFD34D") },
	Water = { c("2E8BFF"), c("B5F1FF") },
	Lightning = { c("FFE03D"), c("FFFFFF") },
	Nature = { c("4FCB4A"), c("E2FF9E") },
	Metal = { c("8A97AD"), c("FFFFFF") },
	Ice = { c("7FD8FF"), c("FFFFFF") },
	Phoenix = { c("FF3A2E"), c("FFC34A") },
	Titan = { c("B0552C"), c("FFB45E") },
	Shadow = { c("5B2A9E"), c("D08CFF") },
	Crystal = { c("FF6FD8"), c("FFE3FB") },
	Void = { c("2A1052"), c("9B6BFF") },
	Sound = { c("19E0E0"), c("FFFFFF") },
	Star = { c("6A7BFF"), c("FFF6C8") },
	Gravity = { c("7A2BE0"), c("FF9DF5") },
	Sun = { c("FFB300"), c("FFFBE0") },
	Time = { c("12E6A8"), c("FFF3A6") },
}

-- ЗВУКИ ГЕРОЕВ.
-- Библиотека: имя -> номер звука. Чтобы поставить свой звук, впиши сюда "rbxassetid://123456"
-- (поменяется у всех героев с этим именем) или впиши номер прямо в sfx героя вместо имени.
-- Сейчас это встроенные звуки Roblox, они есть в любой Studio.
Heroes.Sounds = {
	slash = "rbxasset://sounds/swordslash.wav",
	boom = "rbxasset://sounds/impact_explosion_03.mp3",
	splash = "rbxasset://sounds/impact_water.mp3",
	thud = "rbxasset://sounds/collide.wav",
	punch = "rbxasset://sounds/hit.wav",
	bass = "rbxasset://sounds/bass.mp3",
	splat = "rbxasset://sounds/splat.wav",
	snap = "rbxasset://sounds/snap.mp3",
	zap = "rbxasset://sounds/electronicpingshort.wav",
	rocket = "rbxasset://sounds/Rocket shot.wav",
	land = "rbxasset://sounds/action_jump_land.mp3",
	fanfare = "rbxasset://sounds/victory.wav",
	click = "rbxasset://sounds/switch.wav",
}
-- snd(имя или номер, высота (PlaybackSpeed), громкость)
local function snd(id, speed, vol)
	return { id = id, speed = speed, vol = vol }
end

-- номер звука для записи из sfx
function Heroes.soundId(sfx)
	return Heroes.Sounds[sfx.id] or sfx.id
end

-- look: hair (стиль), hc (волосы), skin, top (верх), bot (низ), acc (акцент), cape (плащ)
-- sfx: s1 = удар скилла 1, s2 = удар скилла 2, summon = призыв героя
-- скиллы: kind = smash | beam | drill | storm | slash | meteor
local function s(name, kind, radius, mult, cd)
	return { name = name, kind = kind, radius = radius, mult = mult, cd = cd }
end

Heroes.List = {
	{ id = "Kenta", title = "Stone Fist", rarity = 1, element = "Earth",
		look = { hair = "short", hc = "5A3B26", skin = "F2C9A1", top = "D9733A", bot = "3B3F4D", acc = "F5E6C8" },
		skills = { s("Rock Punch", "smash", 7, 3, 4), s("Ground Breaker", "drill", 8, 5, 11) },
		sfx = { s1 = snd("punch", 0.8, 0.5), s2 = snd("thud", 0.6, 0.7), summon = snd("land", 0.7, 0.6) } },
	{ id = "Mimi", title = "Breeze Blade", rarity = 1, element = "Wind",
		look = { hair = "twin", hc = "7BE0B0", skin = "FFE0C8", top = "F4F7F5", bot = "2F8F73", acc = "FFD25E" },
		skills = { s("Gust Slash", "slash", 7, 3, 4), s("Spin Storm", "storm", 7, 4, 11) },
		sfx = { s1 = snd("slash", 1.35, 0.4), s2 = snd("splash", 1.6, 0.35), summon = snd("zap", 1.4, 0.4) } },
	{ id = "Toru", title = "Ember Kid", rarity = 2, element = "Fire",
		look = { hair = "spiky", hc = "E23B22", skin = "F2C9A1", top = "2B2B33", bot = "B42B1E", acc = "FFC940" },
		skills = { s("Flame Jab", "smash", 8, 3, 4), s("Fire Cannon", "beam", 8, 5, 10) },
		sfx = { s1 = snd("punch", 1.1, 0.5), s2 = snd("rocket", 1.2, 0.4), summon = snd("boom", 1.5, 0.35) } },
	{ id = "Aoi", title = "Tide Caller", rarity = 2, element = "Water",
		look = { hair = "long", hc = "2F6BE0", skin = "FFE0C8", top = "E8F3FF", bot = "1F3F8F", acc = "7FE3FF" },
		skills = { s("Water Cutter", "beam", 7, 3, 4), s("Tidal Crash", "smash", 11, 5, 11) },
		sfx = { s1 = snd("splash", 1.3, 0.45), s2 = snd("splash", 0.75, 0.6), summon = snd("splat", 1.1, 0.5) } },
	{ id = "Raiko", title = "Thunder Step", rarity = 3, element = "Lightning",
		look = { hair = "spiky", hc = "FFE45C", skin = "F2C9A1", top = "20356B", bot = "20356B", acc = "FFE45C" },
		skills = { s("Bolt Rush", "storm", 8, 3.2, 4), s("Sky Spear", "drill", 10, 6, 11) },
		sfx = { s1 = snd("zap", 1.8, 0.4), s2 = snd("snap", 0.7, 0.6), summon = snd("zap", 0.9, 0.5) } },
	{ id = "Hana", title = "Wild Bloom", rarity = 3, element = "Nature",
		look = { hair = "bob", hc = "FF8FB8", skin = "FFE0C8", top = "4FA84A", bot = "F4F1DE", acc = "FF8FB8" },
		skills = { s("Vine Whip", "slash", 8, 3.2, 4), s("Root Eruption", "storm", 10, 6, 11) },
		sfx = { s1 = snd("slash", 1.1, 0.4), s2 = snd("splat", 0.7, 0.6), summon = snd("fanfare", 1.25, 0.35) } },
	{ id = "Kurogane", title = "Iron Ronin", rarity = 4, element = "Metal",
		look = { hair = "long", hc = "20222B", skin = "E8BE98", top = "59657A", bot = "23262F", acc = "D8343F", cape = true },
		skills = { s("Steel Arc", "slash", 9, 3.4, 4), s("Thousand Blades", "storm", 12, 6.5, 11) },
		sfx = { s1 = snd("slash", 0.85, 0.5), s2 = snd("slash", 0.65, 0.55), summon = snd("click", 0.6, 0.6) } },
	{ id = "Shirase", title = "Frost Queen", rarity = 4, element = "Ice",
		look = { hair = "twin", hc = "DDF4FF", skin = "FFF0E6", top = "8FD6F7", bot = "F7FCFF", acc = "3C78C8", cape = true },
		skills = { s("Ice Lance", "beam", 9, 3.4, 4), s("Absolute Winter", "smash", 14, 6.5, 12) },
		sfx = { s1 = snd("snap", 1.6, 0.45), s2 = snd("splash", 1.9, 0.4), summon = snd("zap", 1.2, 0.45) } },
	{ id = "Enkai", title = "Phoenix Heir", rarity = 5, element = "Phoenix",
		look = { hair = "flame", hc = "FF6A1F", skin = "F2C9A1", top = "8F1526", bot = "2A1015", acc = "FFC940", cape = true },
		skills = { s("Wing Slash", "slash", 10, 3.6, 4), s("Phoenix Dive", "meteor", 14, 7.5, 12) },
		sfx = { s1 = snd("slash", 1.2, 0.45), s2 = snd("rocket", 0.8, 0.5), summon = snd("fanfare", 1.1, 0.4) } },
	{ id = "Dogan", title = "Walking Mountain", rarity = 5, element = "Titan",
		look = { hair = "horns", hc = "6B3A20", skin = "C98E62", top = "4A3325", bot = "2B2119", acc = "FFB45E" },
		skills = { s("Titan Fist", "smash", 12, 3.6, 4), s("Continental Drill", "drill", 15, 7.5, 12) },
		sfx = { s1 = snd("thud", 0.5, 0.7), s2 = snd("boom", 0.6, 0.6), summon = snd("bass", 0.6, 0.6) } },
	{ id = "Akumo", title = "Night Sovereign", rarity = 6, element = "Shadow",
		look = { hair = "flame", hc = "2A1440", skin = "E6D6E8", top = "17121F", bot = "17121F", acc = "C05CFF", cape = true },
		skills = { s("Umbra Claw", "slash", 11, 4, 4), s("Midnight Ray", "beam", 14, 8.5, 12) },
		sfx = { s1 = snd("slash", 0.7, 0.5), s2 = snd("bass", 0.5, 0.7), summon = snd("boom", 0.45, 0.5) } },
	{ id = "Seika", title = "Prism Dancer", rarity = 6, element = "Crystal",
		look = { hair = "long", hc = "FF9BE6", skin = "FFE9DF", top = "FFFFFF", bot = "D94FB8", acc = "8CF4FF", cape = true },
		skills = { s("Shard Rain", "storm", 12, 4, 4), s("Prism Comet", "meteor", 16, 8.5, 12) },
		sfx = { s1 = snd("zap", 2, 0.35), s2 = snd("snap", 1.3, 0.5), summon = snd("fanfare", 1.5, 0.35) } },
	{ id = "Nullo", title = "The Forgotten", rarity = 7, element = "Void",
		look = { hair = "short", hc = "FFFFFF", skin = "C9C3DB", top = "0E0A18", bot = "0E0A18", acc = "9B6BFF", cape = true },
		skills = { s("Erase", "smash", 13, 4.4, 4), s("Black Horizon", "beam", 16, 9.5, 12) },
		sfx = { s1 = snd("bass", 0.75, 0.6), s2 = snd("boom", 0.4, 0.65), summon = snd("bass", 0.4, 0.6) } },
	{ id = "Otone", title = "Silent Chorus", rarity = 7, element = "Sound",
		look = { hair = "twin", hc = "19D3D3", skin = "FFE9DF", top = "1C2530", bot = "1C2530", acc = "FF4F9A", cape = true },
		skills = { s("Bass Drop", "drill", 14, 4.4, 4), s("Final Encore", "storm", 17, 9.5, 12) },
		sfx = { s1 = snd("bass", 1.3, 0.55), s2 = snd("bass", 1, 0.7), summon = snd("zap", 0.7, 0.5) } },
	{ id = "Novara", title = "Star Eater", rarity = 8, element = "Star",
		look = { hair = "flame", hc = "8FA2FF", skin = "DCD4FF", top = "141B4D", bot = "0B0F2E", acc = "FFF0A0", cape = true, glow = true },
		skills = { s("Star Breaker", "smash", 15, 5, 4), s("Supernova", "meteor", 20, 11, 12) },
		sfx = { s1 = snd("punch", 0.65, 0.6), s2 = snd("boom", 0.8, 0.6), summon = snd("fanfare", 0.9, 0.45) } },
	{ id = "Graviel", title = "Orbit Tyrant", rarity = 8, element = "Gravity",
		look = { hair = "horns", hc = "E7C8FF", skin = "BFA3E0", top = "2E0F57", bot = "1B0836", acc = "FF7DF0", cape = true, glow = true },
		skills = { s("Orbit Crush", "storm", 15, 5, 4), s("Singularity Drill", "drill", 20, 11, 12) },
		sfx = { s1 = snd("thud", 0.8, 0.6), s2 = snd("rocket", 0.55, 0.55), summon = snd("bass", 0.8, 0.6) } },
	{ id = "Solarius", title = "God of the Sun", rarity = 9, element = "Sun",
		look = { hair = "flame", hc = "FFF1A8", skin = "FFD9A8", top = "FFFFFF", bot = "E0A020", acc = "FFC400", cape = true, glow = true, halo = true },
		skills = { s("Dawn Strike", "smash", 17, 6, 4), s("Falling Sun", "meteor", 24, 14, 12) },
		sfx = { s1 = snd("boom", 1.3, 0.5), s2 = snd("boom", 1, 0.7), summon = snd("fanfare", 1, 0.5) } },
	{ id = "Eonix", title = "God of Time", rarity = 9, element = "Time",
		look = { hair = "long", hc = "E8FFF6", skin = "F7E6D4", top = "0F3D38", bot = "F2E6B8", acc = "12E6A8", cape = true, glow = true, halo = true },
		skills = { s("Second Zero", "slash", 17, 6, 4), s("End of Eras", "beam", 21, 14, 12) },
		sfx = { s1 = snd("snap", 1.1, 0.5), s2 = snd("zap", 0.6, 0.6), summon = snd("fanfare", 0.8, 0.45) } },
}

Heroes.ById = {}
for i, h in Heroes.List do
	h.index = i
	Heroes.ById[h.id] = h
end

function Heroes.rarity(id)
	return Heroes.Rarities[Heroes.ById[id].rarity]
end

-- luck >= 1: чем больше, тем чаще выпадают высокие редкости
function Heroes.weights(luck)
	local out, total = {}, 0
	for i, r in Heroes.Rarities do
		out[i] = r.weight * luck ^ (i - 1)
		total += out[i]
	end
	return out, total
end

function Heroes.roll(rng, luck, maxRarity)
	local w, total = Heroes.weights(luck)
	local x = rng:NextNumber() * total
	local rar = 1
	for i, v in w do
		x -= v
		if x <= 0 then
			rar = i
			break
		end
	end
	if maxRarity then
		rar = math.min(rar, maxRarity)
	end
	local pool = {}
	for _, h in Heroes.List do
		if h.rarity == rar then
			table.insert(pool, h)
		end
	end
	return pool[rng:NextInteger(1, #pool)]
end

return Heroes
