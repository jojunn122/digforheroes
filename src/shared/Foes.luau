-- МОБЫ ДАНЖА: солдаты флота, а в мире 2 пустые в масках (Foes.Cast). Кто выходит, чем бьёт и насколько силён. Модели: assets/models/<ключ>, движение: Beast.luau,
-- поведение: server/Dungeon, эффекты: client/FoesFx. Каждый скилл слабый, но мешает: вместе они не дают стоять на месте.
-- curse: чем ещё плох удар этого солдата, если попал (Foes.Curse ниже).
-- hp: доля от здоровья мобов данжа (Balance.dungeonHp), dmg: урон при силе мира 1, speed: стадов в секунду.
-- near..far: на таком расстоянии держится, reach: с такого начинает скилл, wind: сколько горит красная зона, cd: пауза между скиллами.
local Foes = {}

Foes.List = {
	-- мортирщик: бомба навесом туда, куда ты бежишь, сажа залепляет глаза. Упал: бочонок за его спиной взрывается через секунду
	gunner = { name = "Powder Gunner", mesh = "GunnerMesh", curse = "soot", skill = "Mortar Shot", hp = 1.0, dmg = 7.5, speed = 12, near = 14, far = 23, reach = 32, wind = 1.05, cd = 3.2,
		r = 5.5, fly = 0.45, last = 0.95, lastR = 6, scale = 1.25 },
	-- стрелок: залп из трёх стволов веером, между пулями можно встать. Попал: на ноге цепь с ядром, бежишь медленнее
	rifle = { name = "Volley Rifleman", mesh = "RifleMesh", curse = "chain", skill = "Triple Volley", hp = 1.0, dmg = 5, speed = 9, near = 15, far = 27, reach = 34, wind = 0.8, cd = 2.8,
		r = 1.5, len = 40, n = 3, gap = 0.3, scale = 1.3 },
	-- офицер с саблей: пролетает насквозь и выбивает оружие: скиллы заперты. Промахнулся: секунду переводит дух, это время его бить
	saber = { name = "Saber Lieutenant", mesh = "SaberMesh", curse = "disarm", skill = "Piercing Dash", hp = 1.2, dmg = 8, speed = 17, near = 9, far = 17, reach = 24, wind = 0.65, cd = 2.9,
		r = 2.2, over = 9, go = 0.24, tired = 1.1, scale = 1.2 },
	-- щитоносец: щит держит удары спереди, обойди или дождись замаха. Бьёт кругом, потом волной вокруг: кто попался, оглушён
	bulwark = { name = "Bulwark Guard", mesh = "BulwarkMesh", curse = "stun", skill = "Anchor Slam", hp = 2.4, dmg = 9, speed = 9, near = 5, far = 8, reach = 11, wind = 0.95, cd = 3.4,
		r = 8, ring = 14, ringT = 0.45, block = 0.25, arc = 65, turn = 1.5, scale = 1.5 },
	-- врач: лужа зелья тормозит, а яд жжёт ещё несколько секунд после неё. Раз в несколько секунд лечит остальных. Его бить первым
	surgeon = { name = "Fleet Surgeon", mesh = "SurgeonMesh", curse = "poison", skill = "Toxic Flask", hp = 1.1, dmg = 3, speed = 11, near = 17, far = 27, reach = 34, wind = 0.85, cd = 4.2,
		r = 6, life = 4.5, tick = 0.5, slow = 0.5, heal = 0.12, healR = 30, healCd = 5, scale = 1.3 },

	-- ПУСТЫЕ В МАСКАХ, мир 2 (четверо по картинке владельца, пятый свой; удары придуманы здесь). Каждый стоит на месте одного солдата и примерно равен ему по силе
	-- ухмыляющийся: втягивает воздух и выплёвывает луч изо рта через ползала. Луч широкий и один: шаг вбок. Укрытие его держит. Попал: скиллы заперты
	grinner = { name = "Grin Howler", mesh = "GrinnerMesh", curse = "disarm", skill = "Hollow Howl", hp = 1.15, dmg = 9, speed = 10, near = 14, far = 25, reach = 34, wind = 1.0, cd = 3.1,
		r = 2.6, len = 46, scale = 1.35 },
	-- шакал: три пролёта зигзагом через игрока, каждый режет когтями и травит. После третьего стоит и дышит
	jackal = { name = "Jackal Stalker", mesh = "JackalMesh", curse = "poison", skill = "Triple Fang", hp = 1.1, dmg = 5, speed = 18, near = 9, far = 18, reach = 25, wind = 0.7, cd = 3.2,
		r = 2.1, side = 8, over = 8, n = 3, go = 0.15, step = 0.3, tired = 1.0, scale = 1.25 },
	-- утроба: прыгает брюхом туда, где игрок будет, потом по полу идёт волна. Круг видно с начала. Попал: оглушён. Щита нет, зато очень толстый
	maw = { name = "Hollow Maw", mesh = "MawMesh", curse = "stun", skill = "Belly Quake", hp = 3.3, dmg = 9, speed = 9, near = 6, far = 13, reach = 24, wind = 1.25, cd = 3.8,
		r = 7.5, ring = 13, ringT = 0.45, go = 0.55, scale = 1.5 },
	-- долгорукий: вгоняет руки в пол, и под игроком одна за другой вырастают три ладони, каждая целится заново. Стоять нельзя, беги не сворачивая тоже нельзя. Попал: бежишь медленнее
	longarm = { name = "Long Reach", mesh = "LongarmMesh", curse = "chain", skill = "Grave Grasp", hp = 1.4, dmg = 7, speed = 8, near = 15, far = 26, reach = 36, wind = 0.95, cd = 3.6,
		r = 4.6, n = 3, step = 0.6, scale = 1.7 },
	-- плакальщик: слёзы падают вокруг игрока, на их месте чёрные лужи: тормозят и жгут. Лечит остальных, его бить первым. Попал: темно в глазах
	weeper = { name = "Hollow Weeper", mesh = "WeeperMesh", curse = "soot", skill = "Requiem Tears", hp = 1.0, dmg = 3.4, speed = 11, near = 17, far = 27, reach = 34, wind = 0.95, cd = 4.4,
		r = 4.8, n = 3, step = 0.2, life = 4.2, tick = 0.5, slow = 0.55, heal = 0.12, healR = 30, healCd = 5, scale = 1.35 },
}
-- кто выходит вместо солдат в этом мире
Foes.Cast = { [2] = { rifle = "grinner", saber = "jackal", bulwark = "maw", gunner = "longarm", surgeon = "weeper" } }
function Foes.of(kind, world)
	local cast = Foes.Cast[world]
	return cast and cast[kind] or kind
end

-- ПОРЧА: у каждого солдата своя, вешается, когда его удар попал. time: сколько секунд, rest: столько потом такую же повесить нельзя
-- (иначе несколько солдат держали бы игрока без конца). Без rest порча продлевается каждым попаданием. Вид на экране: client/Curses
Foes.Curse = {
	stun = { name = "STUNNED", time = 1.5, rest = 4 }, -- стоит, не бьёт и не колдует. Посреди своего скилла героя не оглушить
	poison = { name = "POISONED", time = 4, tick = 0.5, dmg = 0.6 }, -- dmg: доля урона врача за каждый tick
	soot = { name = "BLINDED", time = 2.6, rest = 2 }, -- экран в саже, красные зоны сквозь неё видно
	chain = { name = "CHAINED", time = 1.8, k = 0.6 }, -- k: во сколько раз медленнее бежит
	disarm = { name = "DISARMED", time = 2, rest = 4 }, -- скиллы заперты, кулаком бить можно
}

-- элита: крупнее, крепче и бьёт чаще. n: сколько снарядов вместо одного (gunner, surgeon), пуль (rifle), выпадов подряд (saber), лучей, пролётов, ладоней и слёз у пустых. Утроба прыгает дважды
Foes.Elite = { hp = 1.8, dmg = 1.2, cd = 0.75, scale = 1.25, n = { gunner = 3, rifle = 5, saber = 2, surgeon = 3, grinner = 3, jackal = 5, longarm = 5, weeper = 5 } }
-- сколько мобов могут замахиваться одновременно и пауза между замахами: иначе красным залит весь пол
Foes.Crowd = { max = 3, gap = 0.45, easy = 1 }
-- после первого, лёгкого данжа сложность растёт за три следующих: столько от обычных урона и здоровья врагов. Ключ: сколько данжей уже пройдено
Foes.Ramp = { 0.72, 0.82, 0.92 }
-- бьют с упреждением: туда, где игрок будет через такую долю замаха (от и до). Кто бежит не сворачивая, в того попадут
Foes.Lead = { 0.35, 1.05 }
Foes.Rest = 0.25 -- столько здоровья возвращается между волнами

-- волны: по три набора на выбор. Первый данж игрока короче и мягче
local EASY = { { { "saber", "rifle" } }, { { "gunner", "saber", "rifle" } } }
local WAVES = {
	{ { "saber", "rifle", "gunner", "saber" }, { "rifle", "gunner", "rifle", "saber" }, { "saber", "saber", "surgeon", "rifle" } },
	{ { "bulwark", "rifle", "surgeon", "gunner" }, { "bulwark", "saber", "gunner", "rifle" }, { "bulwark", "saber", "surgeon", "saber" } },
	{ { "bulwark", "surgeon", "saber", "gunner", "rifle" }, { "bulwark", "bulwark", "surgeon", "rifle", "gunner" }, { "saber", "saber", "gunner", "surgeon", "rifle", "bulwark" } },
}
-- кто выходит. Чем реже босс и дальше мир, тем больше мобов и элиты
function Foes.wave(i, rarity, world, easy, rng)
	local list = (easy and EASY or WAVES)[i]
	local out = {}
	for _, kind in list[rng:NextInteger(1, #list)] do
		table.insert(out, { kind = Foes.of(kind, world) })
	end
	if not easy then
		if world >= 3 then
			table.insert(out, { kind = Foes.of(({ "saber", "rifle", "gunner" })[i], world) })
		end
		local elite = i == 3 and math.min(2, rarity // 2) or i == 2 and rarity >= 4 and 1 or 0
		for k = 1, elite do
			out[k].elite = true
		end
	end
	return out
end

-- БОСС. phases: на этой доле здоровья он злится. По фазам: haste (паузы), rush (замах), chain (шанс сразу ударить ещё раз)
Foes.Boss = {
	-- здоровье: доля от здоровья мобов, dmg: урон при силе мира 1. За каждую ступень редкости прибавка
	hp = 14, hpRank = 0.4, dmg = 13, dmgRank = 3, easyHp = 7, easyDmg = 10, easySpeed = 12,
	phases = { 0.62, 0.3 }, easyPhases = { 0.5 },
	haste = { 1, 0.75, 0.55 }, rush = { 0.92, 0.84, 0.76 }, chain = { 0, 0.45, 0.75 },
	least = 0.3, most = 1.2, -- один удар скилла не слабее такой доли, весь скилл не сильнее такой
	cd = 1.5, rest = 1.1, -- пауза между скиллами и передышка после серии: время бить босса
	near = 7, speed = 15, perRank = 0.8,
	-- рывок к игроку, если тот далеко. around, close: перед ударом вокруг себя подскакивает уже с такого расстояния и ближе
	dash = { from = 17, stop = 6, around = 10, close = 4, cut = 0.7, wind = 0.35, go = 0.25, cd = 4 },
	-- серия быстрых ударов вблизи
	flurry = { n = 3, reach = 11, r = 5.2, at = 4.5, far = 9, wind = 0.72, gap = 0.45, step = 3.5, dmg = 0.42, cd = 5.5 },
	-- крик на смене фазы: круг вокруг босса и подмога
	roar = { r = 13, wind = 1.0, dmg = 0.7 },
	adds = { { "rifle", "saber" }, { "gunner", "saber" } }, addHp = 0.6,
	-- рост: обычный герой в 2.2-2.5 раза крупнее игрока, великан (Heroes.size) ещё крупнее
	tall = 2.1, tallRank = 0.08, giant = 1.3,
}

-- ПОЯВЛЕНИЕ БОССА: у каждого героя своё (сцены: client/Intro и IntroActs, позы: Entrances). Здесь только длина в секундах.
-- Пока оно идёт, босс не бьёт и урона не получает, игрок тоже цел. SKIP обрывает его раньше
Foes.Intro = { Bozzo = 4.6, Tazo = 4.6, Skarn = 4.7, Tilda = 4.8, Bramble = 4.8, Rukko = 4.6, Brannok = 5.2, Selka = 5.4, Hodrek = 5.6, Tolm = 4.8, Neva = 5.2, Korrag = 5.4 }
Foes.IntroAny = 1.2 -- у героя без своей сцены
Foes.Cell = Vector3.new(0, 0, -125) -- помост, где босс ждёт, от середины зала
Foes.IntroAt = Vector3.new(0, 0, -108) -- сюда босс выходит: пол перед помостом, от середины зала
Foes.IntroFar = 30 -- игрок стоит не ближе: босс приземляется не на голову, и камера снимает из-за спины игрока

function Foes.bossScale(rarity)
	return Foes.Boss.tall + rarity * Foes.Boss.tallRank
end

return Foes
