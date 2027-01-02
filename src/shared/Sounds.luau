-- ВСЕ ЗВУКИ ИГРЫ ЛЕЖАТ ЗДЕСЬ.
-- Lib: имя -> номер. Чтобы заменить звук, впиши в Lib "rbxassetid://123456" вместо встроенного:
-- поменяется везде, где стоит это имя. Встроенные "rbxasset://sounds/..." есть в любой Studio.
-- Номера rbxassetid сейчас только из библиотеки Pro Sound Effects, которую Roblox лицензировал для всех игр.
-- Взрывов нет: владелец попросил их убрать.
local Sounds = {}

Sounds.Lib = {
	punch = "rbxasset://sounds/hit.wav",
	thud = "rbxasset://sounds/collide.wav",
	land = "rbxasset://sounds/action_jump_land.mp3",
	swoosh = "rbxasset://sounds/SWOOSH.wav",
	slash = "rbxasset://sounds/swordslash.wav",
	steel = "rbxasset://sounds/unsheath.wav",
	flame = "rbxasset://sounds/Launching rocket.wav",
	splash = "rbxassetid://9125703162", -- Mud Puddle Splash (Pro Sound Effects)
	wave = "rbxassetid://9120585252", -- Water Splash Big (Pro Sound Effects)
	drip = "rbxasset://sounds/Kerplunk.wav",
	thunder = "rbxasset://sounds/HalloweenThunder.wav",
	ice = "rbxasset://sounds/glassbreak.wav",
	ghost = "rbxasset://sounds/HalloweenGhost.wav",
	bass = "rbxasset://sounds/bass.mp3",
	splat = "rbxasset://sounds/splat.wav",
	snap = "rbxasset://sounds/snap.mp3",
	zap = "rbxasset://sounds/electronicpingshort.wav",
	fanfare = "rbxasset://sounds/victory.wav",
	click = "rbxasset://sounds/clickfast.wav",
	button = "rbxasset://sounds/button.wav",
	ouch = "rbxasset://sounds/uuhhh.mp3",
	smack = "rbxassetid://9113895614", -- Construction Cone Impact 9, шлепок резины (Pro Sound Effects)
	quake = "rbxassetid://9114036511", -- Deep Impacts 7, глухой удар (Pro Sound Effects)
	swish = "rbxassetid://9126283592", -- Wood Swish 17, быстрый свист (Pro Sound Effects)
	scrape = "rbxassetid://9113453966", -- Blade Scrape 1, звон лезвия (Pro Sound Effects)
	icecrack = "rbxassetid://9114858583", -- Ice Crackle Large Block Cracks 1 (Pro Sound Effects)
	shards = "rbxassetid://9118763011", -- Safety Glass 2, звон осколков (Pro Sound Effects)
	hum = "rbxassetid://9112795295", -- Hollow Rumble 1, низкий гул (Pro Sound Effects)
	howl = "rbxassetid://9120052193", -- Timber Wolves Sustained Howling 6, замедлен до воя духа (Pro Sound Effects)
	zap2 = "rbxassetid://9116279560", -- Lightning Flashes Quick Electrical Bursts 56, сухой разряд (Pro Sound Effects)
	splash2 = "rbxassetid://9117940939", -- Puddle Impact Big Puddle Splash 7, сочный шлепок (Pro Sound Effects)
	dribble = "rbxassetid://9120548809", -- Water Exit Light Dribble Drip 2, капли (Pro Sound Effects)
	clang = "rbxassetid://9113224751", -- Axe Clang Twice 1, тяжёлый удар по металлу (Pro Sound Effects)
	bow = "rbxassetid://9125405903", -- Bow Stretches Wood Creaking 9, натяжение резинки (Pro Sound Effects)
	sling = "rbxassetid://9119215650", -- Slingshot Firing Snap 1 (Pro Sound Effects)
	foliage = "rbxassetid://9114518386", -- Foliage Movement 4, шорох листьев (Pro Sound Effects)
	pod = "rbxassetid://9116146300", -- Kelp Impact Small 401, мягкий «пуф» (Pro Sound Effects)
	woodcrack = "rbxassetid://9126240826", -- Wood Crack Thick Splintering Bursts Creaking 4, треск корней (Pro Sound Effects)
	rock = "rbxassetid://9118614058", -- Rock Impact 23, тяжёлый удар камня с обломками (Pro Sound Effects)
	pebble = "rbxassetid://9118624415", -- Rock Impacts 2, мелкий камешек (Pro Sound Effects)
	dirt = "rbxassetid://9118680950", -- Rocks Dirt Impacts In Ground 13, удар в землю (Pro Sound Effects)
	sand = "rbxassetid://9118770617", -- Sand Silt 2, осыпается земля (Pro Sound Effects)
	crackle = "rbxassetid://9112780462", -- Fireplace Constant Burning Flame 4, треск огня по кругу (Pro Sound Effects)
	torch = "rbxassetid://9114446852", -- Fire Whoosh 15, короткая вспышка пламени (Pro Sound Effects)
	fireblast = "rbxassetid://9114444052", -- Fire Whoosh 5, плотный удар огня (Pro Sound Effects)
	sear = "rbxassetid://9114439212", -- Fire Whoosh 1, долгий шипящий выдох огня (Pro Sound Effects)
	roar = "rbxassetid://9112780561", -- Fire Whoosh 1 Loop, гул пламени по кругу (Pro Sound Effects)
	breath = "rbxassetid://9125629904", -- Lung Wind Whoosh Breathy Blasts Arctic Chill 2, вдох ветра (Pro Sound Effects)
	draw = "rbxassetid://9119744718", -- Sword Draw Clang Unsheathing Two Sabers 30, звонкий выхват (Pro Sound Effects)
	sharp = "rbxassetid://9126013644", -- Swish Med High End Sharp Swords Fast Punches 13, свист разреза (Pro Sound Effects)
	sheath = "rbxassetid://9119748925", -- Sword Slide Into Scabbard 2, меч в ножны (Pro Sound Effects)
}

-- СВОИ звуки игры: посчитаны с нуля (tools/sound_azure.py, файлы в assets/sounds). Загрузи файл в Roblox и впиши сюда номер
-- строкой "rbxassetid://123456". Пока номера нет, играет сборка из Lib, и ничего не молчит
Sounds.Own = {
	azureCharge = nil, -- azure_charge.ogg: заряд на мече Tolm
	azureSwing = nil, -- azure_swing.ogg: удар и отрыв полумесяца
	azureFly = nil, -- azure_fly.ogg: полёт, по кругу
	azureBlast = nil, -- azure_blast.ogg: удар в конце
	-- Celestial Annihilation
	sunCharge = nil, -- sun_charge.ogg
	sunSwing = nil, -- sun_swing.ogg
	sunFly = nil, -- sun_fly.ogg, по кругу
	sunBlast = nil, -- sun_blast.ogg
	-- Seismic Devastation (Hodrek)
	quakeCharge = nil, -- quake_charge.ogg: воздух сжимается вокруг кулака
	quakePunch = nil, -- quake_punch.ogg: удар и раскол пространства
	quakeFly = nil, -- quake_fly.ogg, по кругу
	quakeBlast = nil, -- quake_blast.ogg
	quakePulse = nil, -- quake_pulse.ogg: волна земли, три раза, каждая ниже
	quakeRumble = nil, -- quake_rumble.ogg, по кругу: гул пластов
	-- World Splitter (Hodrek)
	splitCharge = nil, -- split_charge.ogg: воздух сжимается вокруг клинка
	splitStrike = nil, -- split_strike.ogg: лезвие в землю
	splitRun = nil, -- split_run.ogg, по кругу: трещина бежит
	splitHeave = nil, -- split_heave.ogg: плиты пошли
	splitFall = nil, -- split_fall.ogg: плита упала на дно
}

-- s(имя из Lib, высота (PlaybackSpeed), громкость, длина в секундах: потом плавно стихает)
local function s(id, speed, vol, len)
	return { id = id, speed = speed, vol = vol, len = len }
end

-- Звуки игры
Sounds.Game = {
	hit = s("snap", 0.7, 0.25), -- удар по блоку
	crunch = s("thud", 0.9, 0.5), -- блок сломан
	ore = s("drip", 1.5, 0.45), -- выпала руда
	good = s("zap", 1.2, 0.35), -- хорошая новость
	dungeon = s("thunder", 1.4, 0.35), -- открылся данж
	win = s("fanfare", 1, 0.5), -- победа
	buy = s("button", 1.2, 0.5), -- покупка
	ui = s("click", 1, 0.4), -- кнопка
	hurt = s("ouch", 1.2, 0.35), -- игрока ударили
	slash = s("slash", 0.9, 0.35), -- удар без героя
	beam = s("flame", 1.2, 0.3), -- луч без героя
	heavy = s("thud", 0.6, 0.55), -- тяжёлый удар без героя (вместо взрыва)
	warn = s("swoosh", 0.6, 0.35), -- босс замахнулся
	stretch = s("swoosh", 0.7, 0.4), -- рука или нога растягивается
	roar = s("ghost", 0.5, 0.6), -- рёв босса
}

-- Звуки героев: s1 = удар скилла 1, s2 = удар скилла 2, summon = призыв.
-- w1, w2, w3 = замах, h1, h2, h3 = попадание, c1 = щелчок сабли, g2 = рост шипов (по желанию). Вместо одного звука можно дать список: сыграют вместе.
Sounds.Hero = {
	Bozzo = { s1 = s("smack", 0.8, 0.8), s2 = s("quake", 1, 0.8), summon = s("fanfare", 1.25, 0.4) }, -- резина
	Tazo = { -- три меча. h1 = крест раскрылся, s2 = сорвался в небо, x2 = зажглась звезда, c2 = встал клинок, g2 = тишина, h2 = упал, k2 = воронка взорвалась,
		-- h3 = смерч встал, g3 = рёв дракона, k3 = дракон вошёл в землю, g4 = дух вырвался, x4 = разрез, c4 = тишина перед девятым, k4 = девятый, h4 = второй толчок
		w1 = { s("breath", 1.35, 0.4, 0.55), s("scrape", 1.4, 0.12) },
		s1 = { s("draw", 1.1, 0.45), s("sharp", 1.05, 0.55) },
		h1 = { s("rock", 1.05, 0.5, 0.9), s("clang", 1.5, 0.18), s("sharp", 0.8, 0.35) },
		w2 = { s("breath", 1.6, 0.3, 0.4), s("draw", 1.25, 0.35) },
		s2 = { s("swoosh", 1.15, 0.55), s("rock", 1.3, 0.35, 0.6) },
		x2 = { s("zap", 0.7, 0.35), s("clang", 1.6, 0.16) },
		c2 = { s("draw", 1.3, 0.35), s("clang", 1.9, 0.08) },
		g2 = s("breath", 1.7, 0.4, 0.4),
		h2 = { s("sharp", 0.7, 0.45), s("thud", 0.6, 0.5), s("clang", 0.9, 0.18) },
		k2 = { s("quake", 0.9, 0.7), s("rock", 0.9, 0.55, 1) },
		w3 = { s("breath", 1.1, 0.4, 0.6), s("scrape", 0.9, 0.2) },
		s3 = { s("draw", 0.9, 0.4), s("swoosh", 0.8, 0.5) },
		h3 = { s("swoosh", 0.6, 0.55), s("rock", 1.1, 0.35, 0.8) },
		g3 = { s("roar", 0.8, 0.6), s("howl", 0.75, 0.35) },
		k3 = { s("quake", 0.85, 0.75), s("rock", 0.8, 0.6, 1), s("clang", 0.8, 0.15) },
		w4 = { s("breath", 0.8, 0.45, 0.9), s("ghost", 0.8, 0.35) },
		g4 = { s("quake", 1.1, 0.5), s("draw", 0.7, 0.5) },
		s4 = { s("draw", 1.2, 0.45), s("sharp", 0.95, 0.4) },
		x4 = { s("sharp", 1.2, 0.35), s("swish", 1.4, 0.3) },
		c4 = s("breath", 1.7, 0.4, 0.5),
		k4 = { s("quake", 0.8, 0.8), s("rock", 0.85, 0.6, 1), s("sharp", 0.7, 0.5), s("clang", 0.9, 0.2) },
		h4 = { s("quake", 0.6, 0.8), s("bass", 0.6, 0.6), s("rock", 0.7, 0.5, 1.4) },
		summon = { s("draw", 1, 0.5), s("breath", 1.2, 0.25, 0.8) },
	},
	Tilda = { -- вода и гроза. b2 = одна молния, t2 = гром в конце, l2 = хихиканье тучи (играет несколько раз подряд)
		w1 = { s("swoosh", 1.35, 0.45), s("dribble", 1.2, 0.4, 0.6) },
		s1 = s("drip", 0.7, 0.5),
		h1 = s("drip", 1.6, 0.3), -- хлопок пузыря, высота каждый раз своя
		w2 = { s("ghost", 0.35, 0.5, 1.1), s("bass", 0.6, 0.3) },
		b2 = { s("zap2", 1.1, 0.45, 0.45), s("snap", 1.6, 0.25) },
		t2 = s("thunder", 0.9, 0.5),
		l2 = s("drip", 2.2, 0.28),
		w3 = s("swoosh", 0.8, 0.5),
		s3 = { s("quake", 1.6, 0.5), s("wave", 0.9, 0.4, 1.1) },
		h3 = { s("splash2", 1.05, 0.65, 1), s("splat", 0.9, 0.3) },
		summon = { s("dribble", 1, 0.5, 1.2), s("swoosh", 0.6, 0.45) },
	},
	Bramble = { -- рогатка и сад. g1 = рост растения, p1 = выстрел бутона, r1 = треск корней, f1 = цветы и лепестки,
		-- c2 = огромная рогатка растёт из земли, h2 = попадание ядра, p3 = один выстрел очереди, h3 = попадание семени (играют не каждое, иначе шум)
		w1 = s("bow", 1.3, 0.55, 0.5),
		s1 = { s("snap", 1.3, 0.5), s("swish", 1.4, 0.45) },
		h1 = { s("dirt", 1, 0.55), s("pod", 1.2, 0.4, 0.5) },
		g1 = { s("foliage", 0.85, 0.7, 1.2), s("sand", 1.2, 0.3, 1) },
		p1 = { s("pod", 0.9, 0.55, 0.5), s("snap", 1.8, 0.25) },
		r1 = s("woodcrack", 1.1, 0.6, 1.6),
		f1 = { s("foliage", 1.35, 0.5, 1), s("drip", 2.2, 0.2) },
		w2 = s("swish", 0.6, 0.5),
		k2 = { s("quake", 1.1, 0.7), s("dirt", 0.8, 0.5) }, -- кулак в землю
		c2 = { s("woodcrack", 0.8, 0.45, 1), s("bow", 0.75, 0.7, 0.6), s("sling", 0.8, 0.35, 0.9) },
		l2 = s("dirt", 0.8, 0.4), -- ядро пробивает блоки по пути
		s2 = { s("snap", 0.75, 0.7), s("swish", 0.7, 0.8), s("bass", 0.9, 0.3) },
		h2 = { s("rock", 0.95, 0.85, 2), s("quake", 0.8, 0.6) },
		w3 = { s("bow", 1.6, 0.45, 0.6), s("click", 1.4, 0.35) },
		s3 = s("swish", 1.5, 0.35),
		p3 = s("snap", 2, 0.22),
		h3 = s("pebble", 1.3, 0.28),
		x3 = { s("rock", 1.25, 0.55, 1.2), s("foliage", 1.2, 0.5, 1) }, -- последнее золотое семя
		z1 = s("sand", 1.4, 0.35, 1), -- цветы рассыпаются
		summon = { s("foliage", 1, 0.6, 1.4), s("bow", 1, 0.4, 0.6) },
	},
	Rukko = { -- огонь и танец. b1 = пожар (по кругу, гаснет плавно), g2 = гул торнадо (по кругу, растёт вместе с вихрем),
		-- h2 = удар торнадо (играет через раз), k3 = удар ногой и запуск фаербола, h3 = взрыв первых двух, x3 = третий: ниже и мощнее
		w1 = { s("torch", 1.3, 0.5), s("crackle", 1.6, 0.25, 0.4) }, -- поножи вспыхнули
		s1 = { s("swoosh", 1.25, 0.5), s("torch", 0.95, 0.35) }, -- сальто
		h1 = { s("quake", 1.05, 0.75), s("fireblast", 0.85, 0.6, 1.1), s("rock", 1.15, 0.4, 1) }, -- пятка в землю
		b1 = s("crackle", 1, 0.32),
		w2 = s("swish", 0.9, 0.45), -- колесо
		s2 = { s("swoosh", 1.5, 0.4), s("swish", 1.3, 0.3) }, -- ноги раскручиваются
		g2 = s("roar", 0.8, 0.55),
		h2 = s("torch", 1.4, 0.22),
		f2 = { s("fireblast", 1, 0.7, 1.1), s("bass", 1.1, 0.3) }, -- огненный цветок
		w3 = s("sear", 0.9, 0.55, 1.3), -- столб огня
		p3 = s("torch", 0.8, 0.45),
		k3 = { s("fireblast", 1.3, 0.45, 0.9), s("swish", 1.3, 0.3) },
		h3 = { s("quake", 1.15, 0.6), s("fireblast", 0.95, 0.5, 1), s("rock", 1.25, 0.35, 0.9) },
		x3 = { s("quake", 0.72, 0.9), s("rock", 0.8, 0.6, 1.6), s("bass", 0.75, 0.45), s("sear", 0.7, 0.5, 1.6) },
		summon = { s("torch", 1, 0.55), s("crackle", 1.2, 0.35, 1.4) },
	},
	Brannok = { -- магма и камень. b1 = лужи кипят (по кругу), p1 = глыба упала лужей, d1 = пушка осыпалась
		-- g2 = акула плывёт в лаве (по кругу), q2 = затихла под землёй, j2 = вырвалась, h2 = пасть захлопнулась, c2 = каменная туша рухнула
		-- k3 = кусок вылетел, h3 = кусок упал, q3 = тишина перед последним, x3 = извержение, f3 = лава течёт по склонам (по кругу), t3 = толчок, c3 = вулкан осыпался
		-- p4 = взлёт на столбе лавы, h4 = удар молота, самый низкий и долгий
		w1 = { s("splat", 0.55, 0.5), s("dribble", 0.6, 0.45, 0.8), s("sear", 1.5, 0.18, 0.5) }, -- рука оплыла
		k1 = { s("clang", 0.62, 0.4, 0.7), s("pebble", 0.8, 0.45) }, -- пластины пушки сомкнулись
		s1 = { s("quake", 1.35, 0.6), s("bass", 1.2, 0.4), s("rock", 1.3, 0.35, 0.6) }, -- выстрел
		u1 = { s("dirt", 0.75, 0.6), s("hum", 1.3, 0.45, 0.6) }, -- ядро ушло в землю, она вздувается
		h1 = { s("quake", 0.8, 0.85), s("rock", 0.8, 0.6, 1.3), s("splash2", 0.5, 0.7) }, -- корка лопнула
		b1 = { s("crackle", 0.75, 0.3), s("dribble", 0.45, 0.18) },
		p1 = { s("splash2", 0.6, 0.35), s("sear", 1.3, 0.2, 0.6) },
		d1 = { s("pebble", 0.65, 0.45), s("sand", 0.8, 0.3, 0.7) },
		w2 = { s("splat", 0.5, 0.6), s("sear", 0.8, 0.45, 1) }, -- растёкся
		g2 = { s("roar", 0.6, 0.45), s("dribble", 0.4, 0.3) },
		q2 = { s("hum", 0.7, 0.45, 0.8), s("sand", 0.8, 0.3, 0.6) },
		j2 = { s("rock", 0.8, 0.6, 1), s("splash2", 0.55, 0.45), s("quake", 1.2, 0.4) },
		h2 = { s("quake", 0.8, 0.85), s("splash2", 0.5, 0.7), s("fireblast", 0.7, 0.6, 1.3) },
		c2 = { s("rock", 0.6, 0.7, 2), s("quake", 0.95, 0.5), s("pebble", 0.6, 0.35) },
		w3 = { s("hum", 0.9, 0.4, 1.2), s("sear", 0.9, 0.4, 1) },
		k3 = { s("fireblast", 1.15, 0.35, 0.6), s("swoosh", 0.8, 0.35) },
		h3 = { s("quake", 1.05, 0.55), s("rock", 0.9, 0.45, 1), s("splash2", 0.6, 0.3) },
		x3 = { s("quake", 0.68, 0.95), s("rock", 0.7, 0.65, 1.7), s("fireblast", 0.65, 0.6, 1.4), s("bass", 0.7, 0.45) },
		q3 = { s("hum", 0.6, 0.5, 0.9), s("pebble", 0.7, 0.25) },
		f3 = { s("dribble", 0.4, 0.3), s("roar", 0.5, 0.25) },
		t3 = { s("splash2", 0.65, 0.35), s("quake", 1.3, 0.3) },
		c3 = { s("rock", 0.7, 0.45, 1.6), s("sand", 0.7, 0.3, 1) },
		w4 = { s("hum", 0.65, 0.6, 2.6), s("sear", 0.65, 0.5, 2), s("clang", 0.6, 0.4) }, -- молот растёт
		p4 = { s("fireblast", 0.8, 0.7, 1.3), s("roar", 0.8, 0.4, 1.4) },
		s4 = { s("clang", 0.45, 0.7), s("quake", 0.55, 1), s("bass", 0.6, 0.6) },
		h4 = { s("rock", 0.6, 0.9, 2.4), s("fireblast", 0.55, 0.8, 2), s("splash2", 0.4, 0.6), s("sear", 0.55, 0.6, 2.4) },
		summon = { s("hum", 0.8, 0.5, 1.4), s("clang", 0.7, 0.45), s("torch", 0.7, 0.5) },
	},
	Selka = { -- камень, вода и колокольный звон металла. k1 = пульс заряда, l1 = блоки взлетели, c1 = сжались, n1 = вырвал камень, j1 = камень встал в меч, x1 = меч в земле, p1 = вдавило по гарду,
		-- g2 = камни вырвало, b2 = куб сжался, k2 = бросок, s3 и k3 = щелчок клинка и небо на ступень ниже, x3 = тишина, h3 = небо рухнуло, p4 = шаг, u4 = рука вверх, d4 = меч,
		-- c4 = разрез, e4 = меч убран, f4 = гул падающей луны (по кругу), h4 = луна упала
		w1 = { s("hum", 1.1, 0.5, 1), s("breath", 0.8, 0.4, 0.9) },
		k1 = { s("bass", 0.7, 0.4), s("swoosh", 0.6, 0.25) },
		s1 = { s("quake", 0.75, 1), s("rock", 0.8, 0.7, 1.4) },
		l1 = { s("sand", 0.9, 0.4, 0.8), s("breath", 1.1, 0.3, 0.6) },
		c1 = { s("zap", 0.45, 0.35), s("shards", 0.8, 0.35, 0.6) },
		n1 = { s("rock", 1.5, 0.3, 0.5), s("pebble", 0.9, 0.3) }, j1 = { s("rock", 1.9, 0.18, 0.3), s("clang", 1.5, 0.1) },
		x1 = { s("quake", 0.9, 0.8), s("shards", 0.75, 0.55, 1.2), s("clang", 0.8, 0.35) },
		p1 = { s("rock", 0.65, 0.7, 1), s("bass", 0.6, 0.45) },
		w2 = { s("breath", 0.9, 0.5, 0.8), s("hum", 1.3, 0.4, 0.9) },
		s2 = { s("rock", 1, 0.6, 1.1), s("sand", 0.8, 0.45, 1) },
		g2 = { s("rock", 1.3, 0.35, 0.7), s("swoosh", 0.55, 0.35) },
		k2 = { s("swish", 0.6, 0.6), s("swoosh", 0.7, 0.45) },
		h2 = { s("quake", 0.72, 0.95), s("rock", 0.75, 0.8, 1.8), s("bass", 0.7, 0.4) },
		b2 = { s("rock", 1.1, 0.5, 0.8), s("bass", 0.9, 0.3), s("pebble", 0.8, 0.3) },
		q2 = { s("hum", 0.9, 0.5, 1.2), s("sand", 0.7, 0.4, 1) },
		w3 = { s("hum", 0.55, 0.5, 1.4), s("breath", 0.6, 0.4, 1.1) },
		s3 = { s("click", 0.75, 0.5), s("bass", 0.8, 0.45), s("rock", 0.9, 0.5, 0.9), s("sand", 0.8, 0.3, 0.6) },
		k3 = { s("click", 0.6, 0.6), s("bass", 0.7, 0.55), s("rock", 0.8, 0.65, 1.1), s("quake", 1.1, 0.4) },
		x3 = { s("breath", 0.9, 0.45, 0.7), s("hum", 0.75, 0.3, 0.7) },
		h3 = { s("click", 0.5, 0.6), s("quake", 0.6, 1), s("rock", 0.62, 0.9, 2), s("bass", 0.55, 0.65) },
		w4 = { s("hum", 0.6, 0.55, 2.2), s("breath", 0.6, 0.4, 1.4) },
		p4 = { s("quake", 0.7, 0.95), s("bass", 0.55, 0.6), s("hum", 0.8, 0.4, 0.5) },
		u4 = { s("breath", 1.3, 0.5, 0.6), s("hum", 1.4, 0.35, 0.8) },
		d4 = { s("draw", 0.85, 0.65), s("scrape", 0.8, 0.25) },
		c4 = { s("sharp", 0.6, 0.8), s("shards", 0.6, 0.6, 1.4), s("thunder", 1.2, 0.3) },
		e4 = { s("sheath", 1.1, 0.6), s("click", 0.6, 0.5) },
		f4 = { s("roar", 0.5, 0.4), s("hum", 0.6, 0.4) },
		h4 = { s("quake", 0.45, 1), s("rock", 0.5, 1, 2.6), s("bass", 0.45, 0.8), s("wave", 0.5, 0.6, 2.4), s("fireblast", 0.5, 0.6, 2) },
		summon = { s("wave", 0.8, 0.4, 1.4), s("draw", 0.9, 0.45), s("hum", 1.2, 0.35, 1.2) },
	},
	Morrow = { -- мировой босс: сталь, гром и низкий гул воли. w1..w11 = замахи скиллов по порядку, s = сами удары, h3 = молния, h6 = ядро,
		-- h10 = кольцо после прыжка, j10 = оттолкнулся, up и down = щит, kneel = смена фазы, roar = рёв
		w1 = { s("draw", 0.6, 0.6), s("breath", 0.6, 0.5, 1.2) },
		s1 = { s("sharp", 0.45, 0.8), s("quake", 0.55, 1), s("thunder", 1.2, 0.5, 1.2), s("rock", 0.7, 0.6, 1.4) },
		w2 = { s("draw", 0.75, 0.55), s("swoosh", 0.45, 0.5) },
		s2 = { s("sharp", 0.55, 0.8), s("swoosh", 0.6, 0.6), s("zap2", 0.7, 0.4, 0.6) },
		w3 = { s("hum", 0.7, 0.6, 1.4), s("zap2", 0.8, 0.35, 0.8) },
		h3 = { s("zap2", 0.65, 0.7, 0.6), s("thunder", 1.1, 0.6, 1.2), s("rock", 0.9, 0.45, 0.9) },
		w4 = { s("scrape", 0.5, 0.5), s("breath", 0.7, 0.4, 1) },
		s4 = { s("sharp", 0.5, 0.8), s("rock", 0.65, 0.8, 1.6), s("quake", 0.7, 0.7) },
		w5 = { s("bass", 0.4, 0.8), s("hum", 0.45, 0.9, 2.4), s("breath", 0.45, 0.6, 1.8) },
		s5 = { s("quake", 0.4, 1), s("bass", 0.42, 0.9), s("thunder", 0.8, 0.6, 1.6), s("zap2", 0.5, 0.4, 0.8) },
		w6 = { s("woodcrack", 0.6, 0.5, 1.4), s("wave", 0.6, 0.5, 2) },
		s6 = { s("quake", 1.1, 0.7, 0.8), s("fireblast", 1.1, 0.5, 0.7) },
		h6 = { s("rock", 0.8, 0.7, 1.2), s("fireblast", 0.8, 0.5, 0.9) },
		w7 = { s("ghost", 0.35, 0.5, 2.6), s("hum", 0.4, 0.8, 3.2), s("thunder", 0.6, 0.4, 2) },
		s7 = { s("thunder", 0.7, 1, 2.4), s("quake", 0.42, 1), s("bass", 0.45, 0.8) },
		w8 = { s("fanfare", 0.55, 0.3, 1.2), s("draw", 0.7, 0.5) },
		w9 = { s("woodcrack", 0.5, 0.6, 1.8), s("wave", 0.5, 0.6, 2.2) },
		s9 = { s("wave", 0.7, 0.9, 2), s("quake", 0.5, 0.9), s("woodcrack", 0.7, 0.7, 1.2) },
		w10 = { s("breath", 0.5, 0.6, 1), s("draw", 0.65, 0.5) },
		j10 = { s("quake", 0.8, 0.8), s("swoosh", 0.4, 0.7) },
		s10 = { s("quake", 0.36, 1), s("rock", 0.5, 1, 2.2), s("thunder", 0.75, 0.8, 2), s("bass", 0.4, 0.8) },
		h10 = { s("rock", 0.7, 0.7, 1.4), s("quake", 0.6, 0.7) },
		w11 = { s("draw", 0.8, 0.6), s("scrape", 0.7, 0.4) },
		-- Edge of the World: w12 собрал силу, j12 клинок упёрся в небо, s12 разрубил, k12 половины дрожат, x12 рванули. l12 небо открылось, m12 рассыпается
		w12 = { s("draw", 0.4, 0.8), s("bass", 0.36, 0.8), s("hum", 0.4, 0.9, 3) },
		j12 = { s("thunder", 0.5, 0.7, 2), s("clang", 0.4, 0.6) },
		s12 = { s("quake", 0.32, 1), s("sharp", 0.35, 1), s("rock", 0.45, 1, 2.4), s("bass", 0.34, 0.9) },
		k12 = { s("scrape", 0.4, 0.7), s("rock", 0.6, 0.5, 1.8) },
		x12 = { s("quake", 0.42, 1), s("rock", 0.6, 0.9, 1.8), s("thunder", 0.8, 0.5, 1.6) },
		l12 = { s("wave", 0.5, 0.5, 3), s("breath", 0.4, 0.4, 2) },
		m12 = { s("ghost", 0.6, 0.4, 2.6), s("hum", 0.8, 0.4, 2.4) },
		summon = { s("thunder", 0.6, 1, 2.6), s("quake", 0.4, 1), s("draw", 0.5, 0.5) },
		roar = { s("thunder", 0.55, 0.9, 2.4), s("quake", 0.38, 1), s("bass", 0.36, 0.9), s("breath", 0.4, 0.7, 1.6) },
		kneel = { s("clang", 0.5, 0.7), s("hum", 0.5, 0.8, 2) },
		fallen = { s("clang", 0.45, 0.8), s("breath", 0.4, 0.6, 2.2), s("hum", 0.4, 0.6, 3) },
		up = { s("hum", 0.9, 0.6, 1.2), s("zap2", 0.7, 0.4, 0.8) },
		down = { s("shards", 0.6, 0.9, 1.6), s("zap2", 0.9, 0.5, 0.6) },
	},
	Morthul = { -- мировой босс мира 2: вес, песок и луч. lift, raise = замахи, stomp = нога, break = трещины, load, abyssload = копит луч, cero, abyss = луч, burn = полоса догорает,
		-- blast = черта рванула, spit, pop = красный град, fist, crush = кулак, rumble, burst, rise = выход из песка, calm = пал
		lift = { s("breath", 0.4, 0.7, 1.6), s("scrape", 0.45, 0.4, 1.4) },
		raise = { s("breath", 0.36, 0.8, 1.8), s("hum", 0.4, 0.6, 1.6) },
		stomp = { s("quake", 0.34, 1), s("rock", 0.45, 1, 2.2), s("bass", 0.36, 0.9) },
		["break"] = { s("rock", 0.6, 0.9, 2), s("scrape", 0.5, 0.6, 1.4) },
		load = { s("hum", 0.6, 0.9, 2.6), s("breath", 0.45, 0.7, 2), s("zap2", 0.5, 0.3, 1.2) },
		abyssload = { s("hum", 0.45, 1, 3.4), s("breath", 0.36, 0.8, 3), s("thunder", 0.6, 0.4, 2) },
		cero = { s("fireblast", 0.5, 1, 1.8), s("zap2", 0.55, 0.7, 1.4), s("bass", 0.42, 1), s("thunder", 0.7, 0.8, 1.6) },
		abyss = { s("fireblast", 0.38, 1, 2.4), s("quake", 0.32, 1), s("thunder", 0.5, 1, 2.6), s("bass", 0.34, 1) },
		burn = { s("fireblast", 0.8, 0.4, 1.4), s("breath", 0.6, 0.4, 1.4) },
		blast = { s("quake", 0.45, 1), s("fireblast", 0.6, 0.9, 1.4), s("rock", 0.6, 0.7, 1.4) },
		spit = { s("fireblast", 1.2, 0.4, 0.6), s("swoosh", 0.6, 0.4) },
		pop = { s("quake", 0.8, 0.6, 0.8), s("fireblast", 0.9, 0.6, 0.8) },
		fist = { s("breath", 0.34, 0.9, 1.8), s("swoosh", 0.35, 0.7), s("hum", 0.5, 0.7, 1.8) },
		crush = { s("quake", 0.28, 1), s("rock", 0.4, 1, 2.6), s("thunder", 0.6, 0.9, 2), s("clang", 0.35, 0.6), s("bass", 0.3, 1) },
		rumble = { s("scrape", 0.35, 0.7, 2.2), s("hum", 0.35, 0.9, 2.6), s("rock", 0.4, 0.5, 2.4) },
		burst = { s("quake", 0.5, 0.9), s("rock", 0.6, 0.9, 1.8) },
		rise = { s("rock", 0.36, 1, 2.6), s("scrape", 0.4, 0.6, 2), s("breath", 0.34, 0.8, 2.2) },
		roar = { s("ghost", 0.35, 1, 2.8), s("breath", 0.3, 1, 2.4), s("thunder", 0.5, 0.8, 2.4), s("bass", 0.32, 1) },
		kneel = { s("quake", 0.5, 0.7), s("hum", 0.42, 0.9, 2.2), s("ghost", 0.5, 0.5, 2) },
		fallen = { s("ghost", 0.3, 0.9, 3), s("breath", 0.32, 0.8, 2.6), s("quake", 0.4, 0.9) },
		calm = { s("wave", 0.45, 0.5, 3), s("breath", 0.4, 0.4, 2.4) },
	},
	Hodrek = { -- глухая земля, треск неба и большая вода. pl = бисенто воткнулась
		-- Q: w1 = гул сжатия, k1 = дрожит воздух, s1 = удар, x1 = пространство раскололось, f1 = полёт (по кругу), b1 = взрыв, p1 = волна земли (каждая ниже), l1 = гул пластов (по кругу), t1 = падают камни
		-- E: см. World Splitter ниже
		-- R: g3 = сжимает кулаки, s3 = удар, l3 = гул земли (по кругу), b3 = толчок (ниже с каждым), h3 = последний, встала стена, f3 = стена рухнула
		-- t4 и z4 остались от старой сцены, сейчас не звучат, c4 = удар в обе стороны, u4 = вода отошла, r4 = волны идут (по кругу), h4 = волны сошлись, i4 = вдох, n4 = выдох паром, d4 = ударная волна дошла до героя
		-- Seismic Devastation. Тихо и низко, без резкого верха: громкий звук владельца разозлил (2027-01-01). Громкость растёт только к взрыву и третьей волне
		w1 = { s("hum", 0.5, 0.42, 0.7), s("breath", 0.42, 0.24, 0.7) },
		k1 = s("icecrack", 0.75, 0.08, 0.25),
		s1 = { s("quake", 0.55, 0.5), s("bass", 0.42, 0.34), s("swoosh", 0.4, 0.22) },
		x1 = { s("shards", 0.42, 0.24, 1.6), s("icecrack", 0.5, 0.26, 1.1), s("quake", 0.42, 0.3) },
		f1 = { s("breath", 0.5, 0.26), s("hum", 0.75, 0.24) },
		b1 = { s("quake", 0.34, 0.7), s("bass", 0.32, 0.42), s("rock", 0.4, 0.36, 2.4), s("shards", 0.34, 0.2, 1.8) },
		p1 = { s("quake", 0.42, 0.55), s("dirt", 0.5, 0.3, 1.4), s("rock", 0.46, 0.24, 1.6) },
		l1 = { s("hum", 0.38, 0.4), s("sand", 0.45, 0.16) },
		t1 = s("rock", 0.8, 0.12, 0.6),
		-- pl: бисенто воткнулось. Берут и другие скиллы
		pl = { s("clang", 0.62, 0.7), s("quake", 0.95, 0.75), s("rock", 1.1, 0.35, 0.8) },
		-- World Splitter. Тоже тихо и низко. w2 сжимается воздух у клинка, k2 он дрожит, s2 лезвие в землю, x2 воздух лопнул, l2 гул земли (по кругу), r2 плиты пошли, b2 плита упала на дно
		w2 = { s("hum", 0.45, 0.4, 0.9), s("breath", 0.4, 0.24, 0.9) },
		k2 = s("icecrack", 0.7, 0.08, 0.25),
		s2 = { s("quake", 0.38, 0.66), s("bass", 0.34, 0.4), s("clang", 0.4, 0.2, 0.9), s("rock", 0.45, 0.34, 1.8) },
		x2 = { s("shards", 0.4, 0.2, 1.5), s("icecrack", 0.48, 0.22, 1) },
		l2 = { s("hum", 0.34, 0.4), s("sand", 0.4, 0.16) },
		r2 = { s("rock", 0.36, 0.42, 2.6), s("quake", 0.36, 0.5), s("dirt", 0.45, 0.28, 2) },
		b2 = { s("quake", 0.5, 0.3, 1.2), s("rock", 0.55, 0.2, 1) },
		w3 = { s("hum", 0.65, 0.6, 2), s("breath", 0.6, 0.4, 1.4) },
		g3 = { s("bass", 0.6, 0.55), s("quake", 1.1, 0.45, 0.6), s("icecrack", 1.3, 0.3, 0.4) },
		s3 = { s("quake", 0.42, 1), s("rock", 0.5, 1, 2.6), s("bass", 0.42, 0.85), s("shards", 0.5, 0.6, 1.8), s("thunder", 0.7, 0.4) },
		l3 = { s("hum", 0.5, 0.7), s("roar", 0.38, 0.35) },
		b3 = { s("quake", 0.72, 0.85), s("bass", 0.6, 0.5), s("rock", 0.9, 0.4, 0.9) },
		h3 = { s("quake", 0.4, 1), s("rock", 0.46, 1, 3), s("bass", 0.4, 0.85), s("woodcrack", 0.4, 0.5, 1.4) },
		f3 = { s("quake", 0.46, 1), s("rock", 0.42, 1, 3), s("dirt", 0.6, 0.7, 1.4), s("sand", 0.5, 0.6, 2.4) },
		w4 = { s("hum", 0.55, 0.55, 2), s("breath", 0.6, 0.4, 1.4) },
		s4 = { s("clang", 0.5, 0.7), s("quake", 0.65, 0.9) },
		t4 = { s("scrape", 0.45, 0.55, 0.7), s("swoosh", 0.45, 0.65), s("howl", 0.42, 0.45, 1.3), s("quake", 0.8, 0.6) },
		c4 = { s("quake", 0.42, 1), s("shards", 0.45, 1, 2.2), s("icecrack", 0.55, 0.9, 1.6), s("bass", 0.42, 0.85) },
		u4 = { s("sand", 0.45, 0.5, 1.4), s("breath", 0.4, 0.5, 1.4) },
		i4 = { s("breath", 0.6, 0.7, 0.9), s("hum", 0.5, 0.35, 0.9) },
		n4 = { s("breath", 0.36, 1, 1.5), s("sand", 0.8, 0.3, 0.9) },
		d4 = { s("breath", 0.3, 0.9, 2), s("quake", 0.5, 0.9), s("sand", 0.4, 0.6, 1.8) },
		z4 = s("thunder", 0.55, 0.3),
		r4 = { s("roar", 0.42, 0.6), s("hum", 0.45, 0.6) },
		h4 = { s("wave", 0.42, 1, 3.4), s("splash2", 0.4, 0.8, 2.2), s("quake", 0.38, 1), s("bass", 0.38, 0.9), s("thunder", 0.6, 0.45) },
		summon = { s("quake", 0.6, 0.8), s("wave", 0.7, 0.5, 1.6), s("icecrack", 0.8, 0.5, 0.9), s("clang", 0.6, 0.45) },
	},
	Tolm = { -- меч: тихо, потом острый рез и тяжёлый удар по земле
		-- Тихо и низко нарочно: громкое и звонкое владельцу било по ушам (2027-01-01)
		-- Azure Slash: w1 заряд, k1 разряды на мече (каждый выше прежнего), s1 удар и отрыв, f1 полёт по кругу, b1 взрыв, t1 разряды в воронке
		w1 = { s("hum", 0.7, 0.35, 0.55), s("breath", 0.6, 0.2, 0.6) },
		k1 = s("zap2", 0.5, 0.1, 0.3),
		s1 = { s("thunder", 0.9, 0.2, 0.7), s("zap2", 0.45, 0.16), s("swish", 0.45, 0.35), s("quake", 0.7, 0.35) },
		f1 = { s("crackle", 1.3, 0.2), s("hum", 1.1, 0.2) },
		b1 = { s("thunder", 0.6, 0.35), s("zap2", 0.38, 0.18), s("quake", 0.5, 0.45), s("rock", 0.55, 0.25, 1.6) },
		t1 = s("zap2", 0.6, 0.08, 0.35),
		h1 = { s("clang", 0.32, 0.9), s("bass", 0.6, 0.6), s("quake", 0.8, 0.55) },
		w2 = s("breath", 1.5, 0.45, 0.4),
		s2 = { s("swish", 0.8, 0.8), s("sand", 1.4, 0.35, 0.5) },
		h2 = { s("clang", 0.62, 0.75), s("sharp", 0.6, 0.6), s("rock", 1.1, 0.4) },
		w3 = s("clang", 0.8, 0.3),
		g3 = { s("thud", 0.5, 0.6), s("hum", 0.6, 0.35, 0.8) },
		k3 = { s("clang", 1.4, 0.7), s("zap", 0.7, 0.3) },
		h3 = { s("clang", 0.36, 1), s("quake", 0.6, 0.75), s("bass", 0.5, 0.6) },
		-- Celestial Annihilation: w4 заряд, k4 разряды, s4 выброс, f4 полёт по кругу, b4 взрыв, t4 остатки. Тоже тихо и низко
		w4 = { s("hum", 0.5, 0.4, 1.1), s("breath", 0.45, 0.25, 1.1) },
		k4 = s("zap2", 0.45, 0.1, 0.35),
		s4 = { s("thunder", 0.7, 0.24, 0.8), s("swish", 0.36, 0.4), s("quake", 0.55, 0.4) },
		f4 = { s("roar", 0.9, 0.2), s("hum", 0.9, 0.22) },
		b4 = { s("thunder", 0.45, 0.42), s("quake", 0.38, 0.55), s("rock", 0.42, 0.35, 2.4), s("bass", 0.34, 0.3) },
		t4 = s("zap2", 0.5, 0.08, 0.4),
		h4 = { s("clang", 0.24, 1), s("quake", 0.42, 1), s("rock", 0.5, 0.9, 2.2), s("bass", 0.4, 0.8), s("sand", 0.5, 0.5, 2) },
		summon = { s("clang", 0.4, 0.9), s("sand", 0.8, 0.4, 1.4) },
	},
	Neva = { -- тонкий лёд: звон, хруст, тишина
		w1 = { s("breath", 1.5, 0.45, 0.6), s("draw", 1.5, 0.3) },
		s1 = { s("swish", 1.4, 0.7), s("breath", 0.9, 0.5, 0.7) },
		h1 = { s("shards", 1, 0.7, 1.4), s("ice", 0.9, 0.5), s("bass", 0.7, 0.45) },
		w2 = { s("scrape", 1.6, 0.35, 0.7), s("icecrack", 1.5, 0.3, 0.7) },
		s2 = { s("icecrack", 0.8, 0.8, 1), s("hum", 1.2, 0.3, 0.8) },
		g2 = { s("ice", 0.6, 0.8), s("quake", 0.8, 0.6) },
		h2 = { s("shards", 0.85, 0.8, 1.6), s("bass", 0.6, 0.5) },
		w3 = { s("swish", 1.1, 0.5), s("breath", 1.3, 0.35, 0.8) },
		s3 = { s("icecrack", 1, 0.9, 1), s("clang", 1.5, 0.35), s("quake", 0.9, 0.5) },
		h3 = { s("shards", 1.1, 0.8, 1.6), s("ice", 1.2, 0.45) },
		w4 = { s("hum", 0.9, 0.45, 1.6), s("breath", 0.8, 0.5, 1.4) },
		s4 = { s("icecrack", 0.6, 0.9, 1.6), s("breath", 0.6, 0.5, 1.4) },
		h4 = { s("shards", 0.6, 1, 2.2), s("ice", 0.5, 0.8), s("quake", 0.55, 0.9), s("bass", 0.45, 0.8) },
		summon = { s("icecrack", 1.2, 0.6, 1.4), s("draw", 1.4, 0.4) },
	},
	Korrag = { -- тяжёлое железо и камень
		w1 = { s("scrape", 0.6, 0.5, 0.7), s("breath", 0.6, 0.5, 0.6) },
		s1 = { s("swish", 0.6, 0.8), s("dirt", 0.8, 0.7) },
		h1 = { s("quake", 0.8, 0.9), s("rock", 0.8, 0.8), s("bass", 0.6, 0.5) },
		w2 = { s("breath", 0.55, 0.5, 0.9), s("draw", 0.6, 0.4) },
		s2 = { s("sharp", 0.55, 0.8), s("quake", 0.7, 1), s("rock", 0.7, 0.9) },
		w3 = { s("scrape", 0.45, 0.7, 1), s("hum", 0.8, 0.5, 1) },
		s3 = { s("swish", 0.45, 0.9), s("rock", 0.55, 1), s("quake", 0.55, 0.9), s("bass", 0.5, 0.7) },
		h3 = { s("dirt", 0.6, 0.8), s("sand", 0.7, 0.6, 1.4) },
		w4 = { s("hum", 0.6, 0.6, 1.4), s("breath", 0.5, 0.5, 1.1) },
		s4 = { s("bass", 0.45, 0.7), s("quake", 0.9, 0.5) },
		g4 = { s("sharp", 0.5, 0.9), s("swish", 0.5, 0.7), s("rock", 0.8, 0.7) }, -- каждый из трёх взмахов
		h4 = { s("quake", 0.45, 1, 1.8), s("rock", 0.5, 1), s("clang", 0.4, 0.6), s("bass", 0.35, 0.9) },
		-- пробуждение (G): глаза, крик, взрыв силы, молнии, подъём меча, замах, удар
		w5 = { s("hum", 0.5, 0.6, 2.2), s("breath", 0.45, 0.6, 1.6) },
		eye5 = { s("sear", 0.7, 0.5, 1), s("bass", 0.5, 0.5) },
		roar5 = { s("howl", 0.42, 0.7, 1.6), s("ghost", 0.45, 0.35, 1.4) },
		burst5 = { s("quake", 0.5, 1, 1.8), s("fireblast", 0.55, 0.8), s("rock", 0.55, 0.9) },
		armor5 = { s("rock", 1.1, 0.7), s("clang", 0.55, 0.5) },
		volt5 = { s("thunder", 0.9, 0.55), s("zap2", 0.7, 0.4) },
		lift5 = { s("scrape", 0.5, 0.7, 1.4), s("torch", 0.6, 0.6) },
		coil5 = { s("swish", 0.4, 0.9), s("breath", 0.5, 0.5, 0.8) },
		h5 = { s("quake", 0.38, 1.1, 2.4), s("thunder", 0.6, 0.9), s("rock", 0.42, 1), s("clang", 0.35, 0.7), s("bass", 0.3, 1) },
		r5 = { s("roar", 0.7, 0.4), s("hum", 0.6, 0.35) },
		summon = { s("draw", 0.55, 0.7), s("dirt", 0.8, 0.5) },
	},
	Skarn = { -- лёд и дух из фонаря
		w1 = s("swish", 0.8, 0.5),
		s1 = { s("swish", 1.15, 0.8), s("slash", 1.1, 0.4) },
		c1 = { s("click", 0.8, 0.6), s("steel", 1.9, 0.35) },
		h1 = { s("swish", 1.9, 0.4), s("ice", 1.9, 0.25, 0.4) }, -- играет на каждый разрез
		w2 = s("icecrack", 1.4, 0.35, 0.8),
		s2 = { s("clang", 1.25, 0.35), s("quake", 1.3, 0.5) },
		g2 = s("icecrack", 1, 0.8, 1),
		h2 = { s("shards", 1.15, 0.5, 1.4), s("ice", 1.1, 0.35) },
		w3 = s("hum", 0.8, 0.8, 1.6),
		s3 = { s("howl", 0.55, 0.6, 1.7), s("ghost", 0.8, 0.45, 1.7) },
		h3 = s("quake", 0.75, 0.6), -- играет на каждую волну
		summon = { s("icecrack", 0.9, 0.6, 1.5), s("howl", 0.6, 0.25, 2.2) },
	},
}

-- свой звук вписан: он играет вместо сборки, а мелкие разряды k1 и t1 уже внутри него
function Sounds.adopt()
	local own, set = Sounds.Own, Sounds.Hero.Tolm
	for key, d in { w1 = { "azureCharge", 0.8, "k1" }, s1 = { "azureSwing", 1 }, f1 = { "azureFly", 0.55 }, b1 = { "azureBlast", 1.1, "t1" },
		w4 = { "sunCharge", 0.9, "k4" }, s4 = { "sunSwing", 1.1 }, f4 = { "sunFly", 0.6 }, b4 = { "sunBlast", 1.3, "t4" } } do
		local id = own[d[1]]
		if id then
			set[key] = s(id, 1, d[2])
			if d[3] then
				set[d[3]] = nil
			end
		end
	end
	set = Sounds.Hero.Hodrek
	for key, d in { w1 = { "quakeCharge", 0.8, "k1" }, s1 = { "quakePunch", 1, "x1" }, f1 = { "quakeFly", 0.55 }, b1 = { "quakeBlast", 1.1 }, p1 = { "quakePulse", 0.95 }, l1 = { "quakeRumble", 0.6 },
		w2 = { "splitCharge", 0.8, "k2" }, s2 = { "splitStrike", 1.1, "x2" }, l2 = { "splitRun", 0.6 }, r2 = { "splitHeave", 1 }, b2 = { "splitFall", 0.6 } } do
		local id = own[d[1]]
		if id then
			set[key] = s(id, 1, d[2])
			if d[3] then
				set[d[3]] = nil
			end
		end
	end
end
Sounds.adopt()

-- номер для записи: имя из Lib или сам номер
function Sounds.id(d)
	return Sounds.Lib[d.id] or d.id
end

return Sounds
