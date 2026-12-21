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
	stretch = s("swoosh", 0.7, 0.4), -- рука или нога растягивается
	roar = s("ghost", 0.5, 0.6), -- рёв босса
}

-- Звуки героев: s1 = удар скилла 1, s2 = удар скилла 2, summon = призыв
Sounds.Hero = {
	Bozzo = { s1 = s("smack", 0.8, 0.8), s2 = s("quake", 1, 0.8), summon = s("fanfare", 1.25, 0.4) }, -- резина
}

-- номер для записи: имя из Lib или сам номер
function Sounds.id(d)
	return Sounds.Lib[d.id] or d.id
end

return Sounds
