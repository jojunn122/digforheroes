-- Редкости и герои. Хочешь нового героя: скопируй запись, поменяй имя, мир, вид и скиллы.
-- Числа скиллов (урон, радиус, длина, кулдаун) лежат в Balance.HeroSkills, звуки в Sounds.Hero.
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
	Magma = { c("FF4A12"), c("FFC14A") },
	Titan = { c("B0552C"), c("FFB45E") },
	Shadow = { c("5B2A9E"), c("D08CFF") },
	Crystal = { c("FF6FD8"), c("FFE3FB") },
	Void = { c("2A1052"), c("9B6BFF") },
	Sound = { c("19E0E0"), c("FFFFFF") },
	Star = { c("6A7BFF"), c("FFF6C8") },
	Tide = { c("8F3BFF"), c("DDB8FF") },
	Gravity = { c("7A2BE0"), c("FF9DF5") },
	Sun = { c("FFB300"), c("FFFBE0") },
	Rubber = { c("2F7BE5"), c("FFFFFF") },
	Blade = { c("FF8A1E"), c("FFE3A6") },
	Time = { c("12E6A8"), c("FFF3A6") },
	Quake = { c("25C7C4"), c("EFFFFC") },
}

-- world: в каком мире герой выпадает (призыв и данжи)
-- look: hair (стиль), hc (волосы), skin, top (верх), bot (низ), acc (акцент), cape (плащ),
--   mesh (готовая модель из сетки, имя модуля рядом; делает её tools/model/model.py, остальное в look остаётся запасным телом),
--   crew (тело с локтями и коленями: чья стойка и удары в Crew.luau; запасное тело лежит в самой модели, остальное в look только цвета),
--   ragged (бродяга: верёвка, обмотки, заплатка), cloak (рваный плащ), swords (длинный меч за спиной, короткий на поясе),
--   skull (череп, рёбра и костяные руки), sabre (ледяная сабля на поясе), lantern (фонарь на поясе),
--   band (цвет банданы или повязки), sleeve (две полосы на рукавах), shorts (шорты и сандалии), smile (широкая улыбка)
-- kind скилла: smash | beam | drill | storm | slash | meteor | cannon (линия) | stomp (круг перед собой)
--   | crescent (широкая летящая линия) | cross (рывок и круг вплотную)
--   | lunge (рывок по линии) | spikes (круг вокруг себя) | wail (волны вокруг себя, одна за другой)
--   | bubbles (веер пузырей, каждый лопается там, где упёрся) | cloud (туча бьёт молниями по точкам) | skyfall (пузыри падают кругом)
--   | seedling (семя вырастает в растение-пушку, потом корни) | harbor (огромная рогатка, ядро по линии и взрыв)
--   | pips (очередь семян из рогатки, прицел можно вести)
--   staff (жёлтый посох всегда в руке), coat (дождевик с капюшоном, сапоги, барометр)
--   gardener (Bramble: борода в косах, шляпа-лист, камзол, деревянная нога, теплица за спиной, рогатка)
--   dancer (Rukko: длинная коса с тлеющим кончиком, накидка из лоскутов на одно плечо, полосатые штаны, кушак с маской солнца, поножи-печки)
--   forge (Brannok: кузнец вулкана, каменное тело с трещинами лавы, борода из магмы, горн в груди, базальтовая корона)
--   | slag (сгусток магмы, взрыв и лужи) | crawl (сам становится лужей и ползёт) | rain (12 кусков магмы вверх, падают в прицел)
--   | forge (взлёт и удар огромным молотом из магмы, у своего игрока это катсцена client/Scene)
--   tidal (Selka: фиолетовый плащ с картой звёзд, серебряная коса, за спиной сиреневое кольцо с тремя лунами, меч-стрелка компаса)
--   | needles (удар в землю, блоки взлетают, сжимаются в частицы и падают иглами) | shoal (высосал камни в руку и швырнул)
--   | skerry (летает на камне, второе нажатие роняет его) | moonfall (4 шага, разрез, падает луна; у своего игрока катсцена)
--   titan (Hodrek: великан в 1.7 раза больше остальных, модель «Морской император»: капитанский плащ, бандана, белые усы, бисенто; тело и позы в Titan.luau, сетка в HodrekMesh.luau)
--   | airbreak (бисенто в землю, левый кулак ломает воздух, летит шар землетрясения) | maelstrom (крутит бисенто над головой, торнадо идёт за ним)
--   | tremor (2 секунды сжимает кулаки, бьёт в землю, 3 секунды толчков) | tsunami (рвёт плащ, бьёт в обе стороны, сходятся две волны; у своего игрока катсцена)
--   | bonfire (сальто и пятка в землю, потом пожар) | cyclone (стойка на руках, огненное торнадо вокруг себя) | suns (завис в воздухе, три фаербола)
-- size: во сколько раз модель героя больше обычной (по умолчанию 1). Скин игрока не растёт
-- Скиллов может быть от двух до четырёх: третий на клавише R, четвёртый на F.
Heroes.List = {
	{ id = "Bozzo", title = "Rubber Captain", world = 1, rarity = 1, element = "Rubber",
		look = { mesh = "BozzoMesh", crew = "bozzo", hair = "none", hc = "2C2A32", skin = "F2C49A", top = "E8481C", bot = "4A7DB8", acc = "F2CB62" },
		skills = { { name = "Twin Spring Cannon", kind = "cannon" }, { name = "Heel Quake", kind = "stomp" } },
	},
	{ id = "Tazo", title = "Ragged Wanderer", world = 1, rarity = 1, element = "Blade",
		-- бродячий мечник: халат индиго без левого рукава, тёмно-красный пояс, бинты и железный наплечник, два меча
		look = { hair = "messy", hc = "7A2E18", skin = "E3B48C", top = "2D3B7C", bot = "3E4147", acc = "8E1F24",
			band = "2A2F4A", wanderer = true, swords = true },
		skills = { { name = "Gale Crescent", kind = "crescent" }, { name = "Twin Cross Cut", kind = "cross" } },
	},
	{ id = "Skarn", title = "Icebound Lookout", world = 1, rarity = 2, element = "Ice",
		look = { hair = "crystals", hc = "8FE3FF", skin = "E9E4D2", top = "0F5560", bot = "26343F", acc = "17232B",
			skull = true, sabre = true, lantern = true },
		skills = { { name = "Frostbite Lunge", kind = "lunge" }, { name = "Glacier Spikes", kind = "spikes" }, { name = "Lantern Wail", kind = "wail" } },
	},
	{ id = "Tilda", title = "Lighthouse Stormcaller", world = 1, rarity = 2, element = "Water",
		look = { hair = "bob", hc = "E4EBF0", skin = "F3D3B5", top = "6E2A5C", bot = "3E2D4C", acc = "1FB5A6",
			coat = true, staff = true },
		skills = { { name = "Bubble Barrage", kind = "bubbles" }, { name = "Grumble Cloud", kind = "cloud" }, { name = "Skyfall Suds", kind = "skyfall" } },
	},
	{ id = "Bramble", title = "Shipwreck Gardener", world = 1, rarity = 4, element = "Nature",
		look = { hair = "none", hc = "C0662B", skin = "E9B98F", top = "1E9C8F", bot = "4E3B2A", acc = "B87333",
			gardener = true },
		skills = { { name = "Seedling Siege", kind = "seedling" }, { name = "Harbor Breaker", kind = "harbor" }, { name = "Thousand Pip Storm", kind = "pips" } },
	},
	{ id = "Rukko", title = "Bonfire Dancer", world = 1, rarity = 4, element = "Fire",
		look = { hair = "none", hc = "241612", skin = "8A5536", top = "6B2A57", bot = "EAD9B8", acc = "C98A3A",
			dancer = true },
		skills = { { name = "Falling Bonfire", kind = "bonfire" }, { name = "Carnival Cyclone", kind = "cyclone" }, { name = "Three Suns", kind = "suns" } },
	},
	{ id = "Brannok", title = "Volcano Smith", world = 1, rarity = 5, element = "Magma",
		look = { hair = "none", hc = "2A1B18", skin = "4A3A36", top = "3A2C29", bot = "33261F", acc = "8A5A2C",
			forge = true },
		skills = { { name = "Slag Shot", kind = "slag" }, { name = "Molten Crawl", kind = "crawl" }, { name = "Dozen Cinders", kind = "rain" }, { name = "Worldforge", kind = "forge" } },
	},
	{ id = "Selka", title = "Tide Astronomer", world = 1, rarity = 5, element = "Tide",
		-- свой герой: гравитация здесь это притяжение луны и прилив
		look = { hair = "none", hc = "E2D6F5", skin = "9A6B4F", top = "2E1757", bot = "40246F", acc = "9A86C8",
			tidal = true },
		skills = { { name = "Needle Tide", kind = "needles" }, { name = "Undertow Throw", kind = "shoal" }, { name = "Drifting Skerry", kind = "skerry" }, { name = "Moonfall", kind = "moonfall" } },
	},
	{ id = "Hodrek", title = "Faultline Titan", world = 1, rarity = 6, element = "Quake", size = 1.7,
		-- старый великан-капитан, под его ударами трескаются и земля, и воздух. Модель по листу владельца. Цвета ниже нужны запасному телу, у сетки краски свои
		look = { hair = "none", hc = "F7F7F3", skin = "DFA081", top = "F1F1EC", bot = "BBA679", acc = "EDB544",
			titan = true, mesh = "HodrekMesh" },
		skills = { { name = "Skybreaker", kind = "airbreak" }, { name = "Maelstrom Crown", kind = "maelstrom" }, { name = "Deepquake", kind = "tremor" }, { name = "Twin Leviathans", kind = "tsunami" } },
	},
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

-- герои этого мира. Если для мира их ещё не придумали, берём ближайший мир раньше, где герои есть.
function Heroes.ofWorld(world)
	for w = world, 1, -1 do
		local out = {}
		for _, h in Heroes.List do
			if h.world == w then
				table.insert(out, h)
			end
		end
		if #out > 0 then
			return out
		end
	end
	return Heroes.List
end

-- случайный герой мира: шанс зависит от редкости, но только среди тех редкостей, что есть в этом мире
function Heroes.roll(rng, luck, maxRarity, world)
	local w = Heroes.weights(luck)
	local pool, count, total = {}, {}, 0
	local all = Heroes.ofWorld(world or 1)
	for _, h in all do
		if h.rarity <= (maxRarity or #Heroes.Rarities) then
			table.insert(pool, h)
			count[h.rarity] = (count[h.rarity] or 0) + 1
		end
	end
	if #pool == 0 then
		pool = all
		for _, h in pool do
			count[h.rarity] = (count[h.rarity] or 0) + 1
		end
	end
	for r in count do
		total += w[r]
	end
	local x = rng:NextNumber() * total
	for _, h in pool do
		x -= w[h.rarity] / count[h.rarity]
		if x <= 0 then
			return h
		end
	end
	return pool[#pool]
end

return Heroes
