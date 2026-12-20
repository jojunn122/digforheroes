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
	GateChance = 0.008, -- шанс, что блок окажется данжем
	GatePity = 150, -- столько блоков без данжа максимум

	MaxStars = 5,
	MaxPlots = 8,
	SaveEvery = 90,
	StoreName = "DigForHeroes_v1",
}
