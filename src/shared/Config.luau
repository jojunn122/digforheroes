-- НАСТРОЙКИ ИГРЫ. Тут можно спокойно всё крутить.
return {
	GameName = "DIG FOR HEROES",

	-- ID геймпассов: создай их на create.roblox.com и впиши номера вместо 0.
	Passes = {
		Coins = { id = 0, title = "x2 COINS", desc = "Double coins from every block, forever", icon = "💰" },
		Luck = { id = 0, title = "LUCKY DIGGER", desc = "More dungeons and rarer heroes inside", icon = "🍀" },
		Skills = { id = 0, title = "FAST SKILLS", desc = "Skills recharge 30% faster", icon = "⚡" },
	},

	MusicId = 0, -- ID музыки (0 = без музыки)

	-- Копание
	Cell = 6, -- размер блока
	Grid = 9, -- ширина делянки в блоках
	Layers = 100, -- глубина мира до ядра
	SurfaceY = 1000,
	Reach = 26,
	HitCooldown = 0.28,

	-- Данжи
	GateChance = 0.01, -- шанс, что открытый блок окажется данжем (только там, где рядом по высоте нет другого)
	GateFar = 12, -- если ближайший данж дальше стольких слоёв, шанс в 5 раз больше: и в узкой шахте не скучно
	GateGap = 5, -- данжи не ближе стольких слоёв друг к другу по высоте, даже если шахта выкопана целиком
	GateGapLucky = 4, -- то же с Luck Potion или LUCKY DIGGER: данжей больше примерно на треть

	MaxStars = 5,
	MaxPlots = 8,
	SaveEvery = 90,
	StoreName = "DigForHeroes_v1",
}
