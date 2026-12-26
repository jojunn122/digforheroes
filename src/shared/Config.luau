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
	Layers = 600, -- глубина мира до ядра в метрах (1 метр = 1 блок). Слои, руды, прочность, монеты и данжи растягиваются под неё сами
	Near = 30, -- блоки дальше стольких слоёв от игрока сервер прячет (Mine:look). Меньше 25 нельзя: пропажу входа в данж увидит клиент
	SurfaceY = 1000,
	Reach = 26,
	HitCooldown = 0.28,

	-- Данжи
	GateChance = 0.003, -- шанс, что открытый блок окажется данжем (только там, где рядом по высоте нет другого)
	GateFar = 42, -- если ближайший данж дальше стольких слоёв, шанс в 5 раз больше: и в узкой шахте не скучно
	GateGap = 20, -- данжи не ближе стольких слоёв друг к другу по высоте, даже если шахта выкопана целиком
	GateGapLucky = 15, -- то же с Luck Potion или LUCKY DIGGER: данжей больше примерно на треть

	MaxStars = 5,
	MaxPlots = 8,
	SaveEvery = 90,
	StoreName = "DigForHeroes_v1",
}
