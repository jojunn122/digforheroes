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
}

-- s(имя из Lib, высота (PlaybackSpeed), громкость)
local function s(id, speed, vol)
	return { id = id, speed = speed, vol = vol }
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
	roar = s("ghost", 0.5, 0.6), -- рёв босса
}

-- Звуки героев: s1 = удар скилла 1, s2 = удар скилла 2, summon = призыв
Sounds.Hero = {
	Kenta = { s1 = s("punch", 0.8, 0.5), s2 = s("thud", 0.55, 0.7), summon = s("land", 0.7, 0.6) }, -- земля
	Mimi = { s1 = s("swoosh", 1.2, 0.45), s2 = s("swoosh", 0.75, 0.55), summon = s("zap", 1.4, 0.4) }, -- ветер
	Toru = { s1 = s("punch", 1.1, 0.5), s2 = s("flame", 1.3, 0.45), summon = s("flame", 1.7, 0.35) }, -- огонь
	Aoi = { s1 = s("splash", 1.2, 0.5), s2 = s("wave", 1, 0.55), summon = s("drip", 1, 0.5) }, -- вода
	Raiko = { s1 = s("zap", 1.8, 0.4), s2 = s("thunder", 1.4, 0.5), summon = s("zap", 0.9, 0.5) }, -- молния
	Hana = { s1 = s("swoosh", 1.4, 0.45), s2 = s("splat", 0.7, 0.6), summon = s("fanfare", 1.25, 0.35) }, -- природа
	Kurogane = { s1 = s("slash", 0.85, 0.5), s2 = s("steel", 0.8, 0.6), summon = s("steel", 1, 0.55) }, -- металл
	Shirase = { s1 = s("ice", 1.6, 0.35), s2 = s("ice", 0.9, 0.45), summon = s("zap", 1.2, 0.45) }, -- лёд
	Enkai = { s1 = s("slash", 1.2, 0.45), s2 = s("flame", 0.8, 0.5), summon = s("fanfare", 1.1, 0.4) }, -- феникс
	Dogan = { s1 = s("thud", 0.5, 0.7), s2 = s("bass", 0.5, 0.65), summon = s("bass", 0.6, 0.6) }, -- титан
	Akumo = { s1 = s("slash", 0.7, 0.5), s2 = s("ghost", 1.2, 0.45), summon = s("ghost", 0.8, 0.45) }, -- тень
	Seika = { s1 = s("ice", 2, 0.3), s2 = s("ice", 1.3, 0.4), summon = s("fanfare", 1.5, 0.35) }, -- кристалл
	Nullo = { s1 = s("bass", 0.75, 0.6), s2 = s("ghost", 0.6, 0.5), summon = s("bass", 0.4, 0.6) }, -- пустота
	Otone = { s1 = s("bass", 1.3, 0.55), s2 = s("bass", 1, 0.7), summon = s("zap", 0.7, 0.5) }, -- звук
	Novara = { s1 = s("punch", 0.65, 0.6), s2 = s("thunder", 0.8, 0.5), summon = s("fanfare", 0.9, 0.45) }, -- звезда
	Graviel = { s1 = s("thud", 0.8, 0.6), s2 = s("bass", 0.4, 0.7), summon = s("bass", 0.8, 0.6) }, -- гравитация
	Solarius = { s1 = s("flame", 1.4, 0.4), s2 = s("flame", 0.6, 0.55), summon = s("fanfare", 1, 0.5) }, -- солнце
	Eonix = { s1 = s("snap", 1.1, 0.5), s2 = s("zap", 0.6, 0.6), summon = s("fanfare", 0.8, 0.45) }, -- время
}

-- номер для записи: имя из Lib или сам номер
function Sounds.id(d)
	return Sounds.Lib[d.id] or d.id
end

return Sounds
