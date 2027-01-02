-- SEISMIC DEVASTATION: все числа вида в одном месте. Урон и зоны в Balance, время, скорость и три волны в SkillShapes.Seis: их читает и сервер
local hex = Color3.fromHex
return {
	-- краски задания: главный цвет холодный белый, голубой только оттенок глубины
	WHITE = hex("FFFFFF"), ICE = hex("ECFAFF"), SILVER = hex("C9E5EF"), CYAN = hex("BDEFFF"), BLUE = hex("A6DFEF"), WARM = hex("FFF1D5"), STONE = hex("34383D"), DEEP = hex("171D22"),
	Night = 0.6, -- насколько темнеет вокруг, пока он бьёт: белое видно и на светлом песке
	Blast = 50, -- радиус взрыва, стадов. Ближе к герою он меньше: не должен накрыть камеру
	Shell = 1.5, -- наружная оболочка давления шире взрыва во столько раз
	Crater = 27.5, -- радиус воронки
	Web = 15, -- радиус трещины в воздухе перед кулаком
	-- НАСТРОЙКИ ИГРОКА. Тряска и вспышки: 1 как задумано, 0 выключены. Атрибуты игрока LessShake и LessFlash ставят сюда 0.35
	Shake = 1, Flash = 1,
	-- качество: plates: до какого радиуса встают плиты, under: до какого под ними тёмная щель, split: ломаются ли большие плиты, dust, rocks, shards: доля мелочи
	Quality = {
		LOW = { plates = 46, under = 30, split = false, dust = 0.35, rocks = 0.3, shards = 0.3 },
		MEDIUM = { plates = 72, under = 40, split = true, dust = 0.6, rocks = 0.55, shards = 0.55 },
		HIGH = { plates = 105, under = 60, split = true, dust = 0.85, rocks = 0.8, shards = 0.8 },
		ULTRA = { plates = 150, under = 85, split = true, dust = 1, rocks = 1, shards = 1 },
		CINEMATIC = { plates = 150, under = 150, split = true, dust = 1.3, rocks = 1.5, shards = 1 },
	},
}
