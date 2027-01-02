-- Редкости и герои. Хочешь нового героя: скопируй запись, поменяй имя, мир, вид и скиллы.
-- Числа скиллов (урон, радиус, длина, кулдаун) лежат в Balance.HeroSkills, звуки в Sounds.Hero.
local function c(h)
	return Color3.fromHex(h)
end

local Heroes = {}

-- base: сила героя 1 уровня. Каждая ступень примерно на 30% сильнее прошлой: редкий герой заметно лучше, но не проходит мир за три минуты
Heroes.Rarities = {
	{ name = "Common", color = c("B8C0CC"), base = 5, weight = 55 },
	{ name = "Rare", color = c("4BA3FF"), base = 6.5, weight = 26 },
	{ name = "Super Rare", color = c("35D6A0"), base = 8.5, weight = 11 },
	{ name = "Epic", color = c("B45CFF"), base = 11, weight = 5 },
	{ name = "Legendary", color = c("FFB020"), base = 14, weight = 2.2 },
	{ name = "Mythic", color = c("FF3D6E"), base = 18, weight = 0.6 },
	{ name = "Secret", color = c("F4F4F4"), base = 23, weight = 0.16 },
	{ name = "Galactic", color = c("6A5CFF"), base = 30, weight = 0.03 },
	{ name = "GODLIUS", color = c("FFE95C"), base = 40, weight = 0.01 },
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
	Dusk = { c("FF2032"), c("FF6E7C") },
	Quake = { c("25C7C4"), c("EFFFFC") },
	Stone = { c("C98A04"), c("FFF3D6") },
}

-- world: в каком мире герой выпадает (призыв и данжи)
-- look: hair (стиль), hc (волосы), skin, top (верх), bot (низ), acc (акцент), cape (плащ),
--   mesh (готовая модель из сетки, имя модуля рядом; делает её tools/model/model.py, остальное в look остаётся запасным телом),
--   crew (тело с локтями и коленями: чья стойка и удары в Crew.luau; запасное тело лежит в самой модели, остальное в look только цвета),
--   ragged (бродяга: верёвка, обмотки, заплатка), cloak (рваный плащ), swords (длинный меч за спиной, короткий на поясе),
--   skull (череп, рёбра и костяные руки), sabre (ледяная сабля на поясе), lantern (фонарь на поясе),
--   band (цвет банданы или повязки), sleeve (две полосы на рукавах), shorts (шорты и сандалии), smile (широкая улыбка)
-- kind скилла: smash | beam | drill | storm | slash | meteor | cannon (линия) | stomp (круг перед собой)
--   | fang (рывок сквозь цель, крест раскрывается за спиной) | comet (взлетает в небо и падает звездой, вниз пробивает камень насквозь)
--   | wyrm (взмах вверх, смерч у прицела, чёрный дракон падает пастью в землю) | nine (дух с шестью руками, восемь разрезов звездой и девятый)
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
--   | needles (удар в землю, блоки взлетают, сжимаются в частицы и падают иглами) | shoal (камни вырвало из земли, тяжесть смяла их в куб, куб сжался и упал)
--   | leaden (рука из ночного неба тремя толчками вдавливает землю) | moonfall (4 шага, разрез, падает луна; у своего игрока катсцена)
--   titan (Hodrek: великан в 1.7 раза больше остальных, модель «Морской император»: капитанский плащ, бандана, белые усы, бисенто; тело и позы в Titan.luau, сетка в HodrekMesh.luau)
--   | airbreak (заносит бисенто двумя руками, на клинке надувается дрожащий шар; удар с разворота, воздух трескается, шар втрое больше героя катится к курсору, вырывает блоки и лопается) | maelstrom (крутит бисенто над головой, вокруг встаёт торнадо, носит и ломает блоки, 12 ровных ударов, потом рубит вниз)
--   | tremor (втыкает бисенто и трижды бьёт в землю одной и той же ногой, с каждым разом занося её выше: каждый удар шире, блоки взлетают, в конце встаёт стена и падает наружу) | tsunami (рвёт плащ, бьёт в обе стороны, сходятся две волны; у своего игрока катсцена)
--   | bonfire (сальто и пятка в землю, потом пожар) | cyclone (стойка на руках, огненное торнадо вокруг себя) | suns (завис в воздухе, три фаербола)
-- size: во сколько раз модель героя больше обычной (по умолчанию 1). Скин игрока не растёт
-- Скиллов может быть от двух до четырёх: третий на клавише R, четвёртый на F.
Heroes.List = {
	{ id = "Bozzo", title = "Rubber Captain", world = 1, rarity = 1, element = "Rubber",
		look = { mesh = "BozzoMesh", crew = "bozzo", hair = "none", hc = "2C2A32", skin = "F2C49A", top = "E8481C", bot = "4A7DB8", acc = "F2CB62" },
		skills = { { name = "Twin Spring Cannon", kind = "cannon" }, { name = "Heel Quake", kind = "stomp" } },
	},
	{ id = "Tazo", title = "Three-Blade Swordsman", world = 1, rarity = 1, element = "Blade",
		look = { mesh = "TazoMesh", crew = "tazo", hair = "none", hc = "6FC05E", skin = "EDBB8E", top = "3B3B42", bot = "2F4634", acc = "6DB038" },
		skills = { { name = "Crossfang Rush", kind = "fang" }, { name = "Comet Fang", kind = "comet" }, { name = "Wyrmspire", kind = "wyrm" }, { name = "Ninefold Wrath", kind = "nine" } },
	},
	{ id = "Skarn", title = "Phantom Musician", world = 1, rarity = 2, element = "Ice",
		look = { mesh = "SkarnMesh", crew = "skarn", hair = "none", hc = "2C2A2C", skin = "F4F3EE", top = "36363C", bot = "2E2E34", acc = "9A3CC8" },
		skills = { { name = "Frostbite Lunge", kind = "lunge" }, { name = "Glacier Spikes", kind = "spikes" }, { name = "Lantern Wail", kind = "wail" } },
	},
	{ id = "Tilda", title = "Storm Navigator", world = 1, rarity = 2, element = "Water",
		look = { mesh = "TildaMesh", crew = "tilda", hair = "none", hc = "FF7A48", skin = "FBD3AE", top = "E8FAFD", bot = "FBE468", acc = "3C9CF0" },
		skills = { { name = "Bubble Barrage", kind = "bubbles" }, { name = "Grumble Cloud", kind = "cloud" }, { name = "Skyfall Suds", kind = "skyfall" } },
	},
	{ id = "Bramble", title = "Trickshot Sniper", world = 1, rarity = 4, element = "Nature",
		look = { mesh = "BrambleMesh", crew = "bramble", hair = "none", hc = "222024", skin = "F0BE90", top = "7C5744", bot = "7C5744", acc = "E0C04A" },
		skills = { { name = "Seedling Siege", kind = "seedling" }, { name = "Harbor Breaker", kind = "harbor" }, { name = "Thousand Pip Storm", kind = "pips" } },
	},
	{ id = "Rukko", title = "Flame-Kick Cook", world = 1, rarity = 4, element = "Fire",
		look = { mesh = "RukkoMesh", crew = "rukko", hair = "none", hc = "FBE070", skin = "FAD2AC", top = "34344A", bot = "303044", acc = "74BDF8" },
		skills = { { name = "Falling Bonfire", kind = "bonfire" }, { name = "Carnival Cyclone", kind = "cyclone" }, { name = "Three Suns", kind = "suns" } },
	},
	{ id = "Brannok", title = "Magma Admiral", world = 1, rarity = 5, element = "Magma",
		look = { mesh = "BrannokMesh", crew = "brannok", hair = "none", hc = "26211F", skin = "E2B083", top = "94141F", bot = "8E1420", acc = "FFCB3A" },
		skills = { { name = "Slag Shot", kind = "slag" }, { name = "Molten Crawl", kind = "crawl" }, { name = "Dozen Cinders", kind = "rain" }, { name = "Worldforge", kind = "forge" } },
	},
	{ id = "Selka", title = "Gravity Swordsman", world = 1, rarity = 5, element = "Tide",
		look = { mesh = "SelkaMesh", crew = "selka", hair = "none", hc = "262224", skin = "E0AC80", top = "8E52B4", bot = "8E52B4", acc = "4A2A5E" },
		skills = { { name = "Needle Tide", kind = "needles" }, { name = "Undertow Throw", kind = "shoal" }, { name = "Leaden Sky", kind = "leaden" }, { name = "Moonfall", kind = "moonfall" } },
	},
	{ id = "Hodrek", title = "Faultline Titan", world = 1, rarity = 6, element = "Quake", size = 1.7,
		-- старый великан-капитан, под его ударами трескаются и земля, и воздух. Модель по листу владельца. Цвета ниже нужны запасному телу, у сетки краски свои
		look = { hair = "none", hc = "F7F7F3", skin = "DFA081", top = "F1F1EC", bot = "BBA679", acc = "EDB544",
			titan = true, mesh = "HodrekMesh" },
		skills = { { name = "Seismic Devastation", kind = "seismic" }, { name = "Maelstrom Crown", kind = "maelstrom" }, { name = "Deepquake", kind = "tremor" }, { name = "Twin Leviathans", kind = "tsunami" } },
	},
	-- МИР 2, HUECO MUNDO
	{ id = "Tolm", title = "Dusk Blade", world = 2, rarity = 1, element = "Dusk",
		look = { mesh = "TolmMesh", crew = "tolm", hair = "none", hc = "FFBE4A", skin = "F6CDAC", top = "30303C", bot = "30303C", acc = "FF2032" },
		skills = { { name = "Azure Slash", kind = "toll" }, { name = "Afterglow", kind = "breath" }, { name = "Still Blade", kind = "answer" }, { name = "Celestial Annihilation", kind = "celest" } },
	},
	{ id = "Neva", title = "Frost Dancer", world = 2, rarity = 1, element = "Ice",
		look = { mesh = "NevaMesh", crew = "neva", hair = "none", hc = "2B2C46", skin = "FBE3D2", top = "34406E", bot = "34406E", acc = "7FD0FF" },
		skills = { { name = "Winter Breath", kind = "rime" }, { name = "Glass Pillar", kind = "pillar" }, { name = "Crystal Waltz", kind = "waltz" }, { name = "Silent Snowfall", kind = "whiteout" } },
	},
	{ id = "Korrag", title = "Ruin Blade", world = 2, rarity = 2, element = "Stone",
		look = { mesh = "KorragMesh", crew = "korrag", hair = "none", hc = "9C9DA2", skin = "C98F68", top = "5B4236", bot = "5B4236", acc = "F0B02A" },
		skills = { { name = "Wall Breaker", kind = "breaker" }, { name = "Groundsplitter", kind = "sunder" }, { name = "Uproot", kind = "uproot" }, { name = "Warpath", kind = "warpath" }, { name = "Red Reckoning", kind = "reckon", awake = true } },
		evolve = { rarity = 5, item = "mask" }, -- эволюция: станет Legendary и откроет G. Цена и шанс вещи в Balance.Evolve
	},
}

-- пробуждение (awake, кнопка G) есть только у игрока: босс данжа бьёт обычными скиллами
function Heroes.fight(hero)
	local n = #hero.skills
	return n > 0 and hero.skills[n].awake and n - 1 or n
end
Heroes.ById = {}
for i, h in Heroes.List do
	h.index = i
	Heroes.ById[h.id] = h
end

-- ступень героя игрока. e: его запись в профиле, e.evo: эволюционировал
function Heroes.rank(id, e)
	local h = Heroes.ById[id]
	return e and e.evo and h.evolve and h.evolve.rarity or h.rarity
end
function Heroes.rarity(id, e)
	return Heroes.Rarities[Heroes.rank(id, e)]
end
-- пробуждение открывает только эволюция
function Heroes.sealed(id, e, i)
	local h = Heroes.ById[id]
	return h.evolve ~= nil and h.skills[i] ~= nil and h.skills[i].awake == true and not (e and e.evo)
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

-- из какого мира герои этого мира: сам мир, а если своих ещё нет, ближайший раньше
function Heroes.home(world)
	return Heroes.ofWorld(world)[1].world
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
