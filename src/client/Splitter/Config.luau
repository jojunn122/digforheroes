-- WORLD SPLITTER: все числа вида в одном месте. Урон и зоны в Balance, время, скорость и длина трещины в SkillShapes.Split: их читает и сервер
local hex = Color3.fromHex
return {
	WHITE = hex("FFFFFF"), ICE = hex("ECFAFF"), SILVER = hex("C9E5EF"), CYAN = hex("BDEFFF"), BLUE = hex("A6DFEF"), WARM = hex("FFF1D5"), STONE = hex("4A443F"), DEEP = hex("14161A"),
	Night = 0.62,
	Orb = 2.35, -- радиус сферы на лезвии, в размерах героя
	Web = 15, -- радиус трещины в воздухе
	Flash = 1,
	Mine = 0.62, -- на делянке каньон уже: вся она 54 стада. На арене размер полный
	Jolt = 0.045, -- остановка в миг удара
	-- ПЛИТЫ. wait: через сколько после прихода трещины сорвётся (от, разброс), g: как быстро падает
	Centre = { wait = { 0.12, 0.26 }, open = 1.3, tilt = { 6, 14 } }, -- зона A: до 10 стадов от трещины
	Near = { wait = { 0.34, 0.31 }, open = 1.6, tilt = { 10, 22 } }, -- зона B: до 23
	Fall = 62,
	Lift = { 5, 15 }, LiftOut = { 3, 9 }, LiftTilt = { 12, 34 }, -- зона C слева: поднялась и откинулась наружу
	Drop = { 6, 18 }, DropIn = { 1, 4 }, DropTilt = { 14, 36 }, -- зона C справа: осела и накренилась в каньон
	-- качество: far: до какого места вдоль трещины рисуем плиты, big: есть ли зона C, dust, rocks: доля мелочи, arms: боковых трещин с каждой стороны
	Quality = {
		LOW = { far = 84, big = true, dust = 0.35, rocks = 0.3, arms = 2 },
		MEDIUM = { far = 130, big = true, dust = 0.6, rocks = 0.55, arms = 3 },
		HIGH = { far = 180, big = true, dust = 0.85, rocks = 0.8, arms = 5 },
		ULTRA = { far = 220, big = true, dust = 1, rocks = 1, arms = 6 },
		CINEMATIC = { far = 220, big = true, dust = 1.5, rocks = 1.6, arms = 7 },
	},
}
