-- Все формулы в одном месте.
local Config = require(script.Parent.Config)
local Heroes = require(script.Parent.Heroes)
local Relics = require(script.Parent.Relics)
local Worlds = require(script.Parent.Worlds)

local B = {}

-- СКИЛЛЫ ГЕРОЕВ. radius: радиус удара, len: дальность (cannon: длина линии, stomp: как далеко от себя),
-- mult: урон в силах героя, cd: перезарядка в секундах
B.HeroSkills = {
	Bozzo = {
		{ radius = 4, len = 32, mult = 3, cd = 4 }, -- Twin Spring Cannon
		{ radius = 9, len = 22, mult = 5, cd = 11 }, -- Heel Quake
	},
	-- Bozzo бьёт по площади, Tazo сильнее по одной линии и вплотную
	Tazo = {
		-- radius: полоса рывка, len: дальше не летит, dive: доля урона самого рывка, остальное крест, finR: радиус креста
		{ radius = 3.4, len = 30, dive = 0.35, finR = 7.6, mult = 3.6, cd = 5.5 }, -- Crossfang Rush
		{ radius = 5, len = 26, bore = 18, finM = 0.45, finR = 8.6, mult = 4.6, cd = 10 }, -- Comet Fang. radius: дыра от падения, bore: на сколько стадов пробивает вниз, finR: кратер, finM: его доля
		-- radius: смерч, n: ударов ветра, pull: на сколько студов тянет мелкого моба за удар, lastM: доля укуса дракона против одного удара
		{ radius = 9, len = 32, n = 6, pull = 1.2, lastM = 5, mult = 7, cd = 17 }, -- Wyrmspire
		-- radius: половина длины разреза, cut: его толщина, finR: девятый удар, lastM: его доля против одного
		{ radius = 9, len = 26, cut = 2.2, finR = 7.2, lastM = 8, mult = 11, cd = 30 }, -- Ninefold Wrath
	},
	-- Tolm: Common из мира 2. Всё крупнее, чем в мире 1: так просил владелец (2026-12-30)
	Tolm = {
		{ radius = 6.5, len = 92, far = 90, boom = 15, tollM = 4, cap = 0.85, mult = 9, cd = 7 }, -- Azure Slash. far: как далеко от героя можно целить, boom: радиус взрыва в конце, tollM: его доля против одного куска пути
		{ radius = 6, len = 28, boom = 11, dive = 0.35, mult = 6, cd = 9 }, -- Afterglow. dive: доля урона, которой рывок пробивает дорогу, boom: радиус удара там, где он встал
		{ radius = 15, mult = 11, cd = 12 }, -- Still Blade
		{ radius = 9, len = 92, far = 90, boom = 27, burstM = 9, cap = 1, mult = 34, cd = 36 }, -- Celestial Annihilation, микро-ульта. boom: радиус взрыва, burstM: его доля против одного куска пути
	},
	-- Neva: Common из мира 2, лёд. Бьёт дважды: заморозила, потом лёд лопнул
	Neva = {
		{ radius = 5.5, len = 40, boom = 12.5, tollM = 4, cap = 0.85, mult = 8.5, cd = 7 }, -- Winter Breath. boom: радиус ледяного купола в конце
		{ radius = 10, len = 36, mult = 8.5, cd = 10 }, -- Glass Pillar
		{ radius = 14, mult = 10.5, cd = 12 }, -- Crystal Waltz
		{ radius = 17, shut = 1.3, cap = 1, mult = 28, cd = 36 }, -- Silent Snowfall, микро-ульта. shut: радиус последнего взрыва долей radius
	},
	-- Korrag: Rare из мира 2, base 6.5 против 5 у Common. Огромный меч, бьёт тяжело и редко, ломает больше всех в своей редкости
	Korrag = {
		{ radius = 7, len = 36, boom = 15, dive = 0.3, mult = 9.5, cd = 7 }, -- Wall Breaker. boom: радиус удара плечом, dive: доля, которой он пробивает дорогу
		{ radius = 8.5, len = 46, slam = 14, slamM = 3, cap = 0.85, mult = 16, cd = 12 }, -- Groundsplitter. slam: радиус самого меча, slamM: его доля против одного зуба
		{ radius = 17, len = 52, waveM = 0.55, mult = 17, cd = 15 }, -- Uproot. waveM: доля волны земли, что летит дальше
		{ radius = 16, len = 66, lastM = 5, last = 1.5, cap = 1, mult = 35, cd = 38 }, -- Warpath, микро-ульта. lastM и last: доля и радиус последнего удара
		{ radius = 37, len = 26, lastM = 4, cap = 0.9, mult = 115, cd = 90, mine = 0.66 }, -- Red Reckoning (G), катсцена 11.4 секунды. mine: в шахте радиус меньше во столько раз (слово владельца, 2027-01-02: «сделать слабее»), по боссам прежний. Было radius 31, mult 78 (слово владельца: удар намного мощнее). radius: последняя волна, lastM: доля самого удара против одной волны
	},
	-- Rare: base уже 8 против 5, поэтому mult лишь немного выше, чем у Common
	Skarn = {
		-- dive: доля урона, которой линию пробивает сам рывок. Остаток приходит со щелчком
		{ radius = 4, len = 26, dive = 0.7, mult = 3.8, cd = 4.5 }, -- Frostbite Lunge
		{ radius = 9, mult = 5, cd = 10 }, -- Glacier Spikes
		-- Lantern Wail. waves: r = доля радиуса, m = доля урона (в сумме 1), t = когда волна бьёт, секунды от начала крика
		{ radius = 14, mult = 12.5, cd = 24, waves = { { r = 0.5, m = 0.25, t = 0.2 }, { r = 0.75, m = 0.33, t = 0.55 }, { r = 1, m = 0.42, t = 0.9 } } },
	},
	-- Tilda равна Skarn по силе, но бьёт по площади: много мелких ударов в разные места.
	-- mult здесь на весь залп, одна цель получает не больше cap от него (блок обычно 1-3 удара)
	Tilda = {
		-- radius: радиус хлопка пузыря, n: пузырей, cap: больше этой доли залпа одна цель не получит
		{ radius = 2.6, len = 34, n = 18, cap = 0.22, mult = 24, cd = 5 }, -- Bubble Barrage
		-- radius: круг, куда бьют молнии, n: молний, bolt: радиус одной, aim: сколько молний наводится на мобов
		{ radius = 12, len = 30, n = 8, bolt = 3.2, aim = 4, cap = 0.27, mult = 26, cd = 12 }, -- Grumble Cloud
		-- radius: круг, n: пузырей, drop: радиус пузыря долей круга (последний в 1.7 раза больше)
		{ radius = 16, n = 13, drop = 0.3, cap = 0.27, mult = 36, cd = 22 }, -- Skyfall Suds
	},
	-- Epic: base 21 против 8 у Rare, поэтому mult ниже, чем у Rare. mult на весь залп, cap: доля залпа на одну цель
	Bramble = {
		-- radius: хлопок семени, len: куда долетает семя рогатки, n: выстрелов растения, root: длина корней, roots: сколько корней
		{ radius = 2.6, len = 30, n = 7, root = 10, roots = 8, cap = 0.3, mult = 14, cd = 6 }, -- Seedling Siege
		-- radius: толщина линии ядра, len: дальность, boom: радиус взрыва, boomM: доля взрыва против одного куска линии
		{ radius = 3, len = 42, boom = 8, boomM = 4, cap = 0.6, mult = 12, cd = 13 }, -- Harbor Breaker
		-- radius: одно семя, n: выстрелов, spread: разброс вокруг прицела, last: радиус последнего, lastM: его доля против одного
		{ radius = 1.7, n = 30, spread = 4.5, last = 4.5, lastM = 5, cap = 0.4, mult = 20, cd = 20 }, -- Thousand Pip Storm
	},
	-- Rukko: Epic, как Bramble. mult на весь скилл вместе с тиками пожара и ударами торнадо, cap: доля скилла на одну цель
	Rukko = {
		-- radius: удар пяткой, len: как далеко от себя, ticks: тиков пожара, burn: радиус пожара долей radius,
		-- slamM, ringM: доли удара и кольца огня против одного тика
		{ radius = 6, len = 22, ticks = 9, burn = 1.15, slamM = 4, ringM = 2, cap = 0.5, mult = 10.5, cd = 7 }, -- Falling Bonfire
		-- radius: торнадо вокруг себя, n: ударов за 2.5 с, pull: на сколько студов тянет мелкого моба за удар, bloom: радиус цветка долей radius
		{ radius = 8, len = 16, n = 10, pull = 1.2, bloom = 1.5, lastM = 4, cap = 0.45, mult = 10.5, cd = 12 }, -- Carnival Cyclone
		-- radius: взрыв фаербола, big: радиус третьего, side: как далеко в стороны падают первые два, lastM: доля третьего, emberM: кольцо углей
		{ radius = 5, len = 30, big = 7.5, side = 5.5, lastM = 3, emberM = 0.6, cap = 0.6, mult = 17, cd = 18 }, -- Three Suns
	},
	-- Brannok: Legendary, base 34 против 21 у Epic. mult на весь скилл вместе с лужами, cap: доля скилла на одну цель
	Brannok = {
		-- radius: взрыв сгустка, len: дальность, pools: сколько луж, pool: радиус лужи, ticks: сколько раз она жжёт, boomM: доля взрыва против одного тика
		{ radius = 5.5, len = 32, pools = 5, pool = 3, ticks = 8, boomM = 6, cap = 0.6, mult = 9, cd = 7 }, -- Slag Shot
		-- radius: лужа-герой, n: сколько раз жжёт (раз в S.CrawlTick), rise: радиус взрыва в конце долей radius, lastM: его доля
		{ radius = 4, len = 26, n = 14, rise = 2, lastM = 5, cap = 0.5, mult = 11, cd = 14 }, -- Molten Crawl
		-- radius: один кусок, n: сколько, spread: разброс вокруг прицела, last: радиус последнего, lastM: его доля, ticks: тиков от луж
		{ radius = 4, n = 12, spread = 8, last = 6.5, lastM = 3, ticks = 5, pool = 2.6, cap = 0.45, mult = 16, cd = 18 }, -- Dozen Cinders
		-- radius: удар молота, len: как далеко от себя, ringM: доля кольца, pools, pool, ticks: лужи в кратере
		{ radius = 12, len = 16, slamM = 9, ringM = 3, pools = 7, pool = 4, ticks = 6, cap = 0.7, mult = 24, cd = 45 }, -- Worldforge
	},
	-- Selka: Legendary, как Brannok. mult на весь скилл, cap: доля скилла на одну цель
	Selka = {
		-- radius: удар в землю, cubes: сколько блоков по стороне квадрата берут первый и последний удар, len: как далеко от себя, n: сколько игл,
		-- needle: радиус одной, slamM: доля удара, lastM: доля последней, большой
		{ radius = 9, cubes = 3, len = 22, n = 14, needle = 2.8, slamM = 5, lastM = 4, cap = 0.5, mult = 10, cd = 7 }, -- Needle Tide
		-- cubes: оба удара берут квадрат 3 на 3 блока, square: в данже, где блоков нет, это тоже квадрат. radius и boom: половина его стороны,
		-- pull: на сколько студов тянет мелкого моба, boomM: доля падения куба против рывка
		{ radius = 9, cubes = 3, square = true, len = 26, pull = 5, boom = 9, boomM = 3, cap = 0.8, mult = 8, cd = 11 }, -- Undertow Throw
		-- disc: в шахте круг в столько блоков шириной, radius: он же в данже, lastM: доля третьего удара против первых двух,
		-- pin: столько секунд мелкий моб лежит, вжатый в пол
		{ radius = 13, disc = 5, len = 26, lastM = 3, pin = 0.85, cap = 0.8, mult = 8, cd = 16 }, -- Leaden Sky
		-- radius: падение луны, len: как далеко от себя, step: радиус волны первого шага (каждая следующая шире на stepUp),
		-- cutM, moonM, ringM: доли разреза, луны и волны против одного шага
		{ radius = 17, len = 24, step = 9, stepUp = 4, cutM = 3, moonM = 14, ringM = 3, cap = 0.75, mult = 32, cd = 60 }, -- Moonfall
	},
	-- Hodrek: Mythic, base 55 против 34 у Legendary. mult на весь скилл, cap: доля скилла на одну цель
	Hodrek = {
		-- radius: сфера в полёте, punch: удар кулаком по воздуху, boom: взрыв, firstM, boomM, waveM: доли удара, взрыва и трёх волн против одного куска пути, far: докуда достаёт прицел
		-- Время и сила волн в SkillShapes.Seis
		{ radius = 5.5, punch = 5, boom = 16, firstM = 3, boomM = 8, waveM = 3, far = 300, cap = 0.6, mult = 11, cd = 7 }, -- Seismic Devastation
		-- radius: сама трещина, wide: полоса обвала (половина ширины), punch: место удара, far: длина трещины, hitM, fallM: доли удара и всех четырёх обвалов против одного куска трещины, pin: мелкий моб лежит
		-- Время в SkillShapes.Split
		{ radius = 4.5, wide = 14, punch = 7, far = 220, hitM = 3, fallM = 24, pin = 0.9, cap = 0.24, mult = 24, cd = 14,
			rift = { r = 14, foot = 0.6, deep = 30, high = 30, far = 54, len = 36, cd = 45 } }, -- World Splitter. rift: настоящий разлом на делянке (SkillShapes.chasm), порода в нём ломается вся, руда и вход падают на дно. cd: перезарядка на делянке
		-- radius: первый удар ногой, wide: радиус третьего долей radius, lastM: сила третьего против первого. Копает вдвое больше прежнего (mult 30 вместо 20), а мобам урон тот же: cap ниже во столько же раз
		-- mine, dig: в шахте уже и слабее втрое, владелец: «R ломает очень сильно блоки» (2027-01-02). По мобам прежний
		{ radius = 16, wide = 1.75, lastM = 2.2, cap = 0.47, mult = 30, cd = 24, mine = 0.7, dig = 0.35 }, -- Deepquake
		-- radius: место, где сошлись волны, len: как далеко от себя, side: откуда идёт каждая волна, n: сколько раз бьёт по пути, punchM, crashM: доли ударов по воздуху и столкновения
		-- mine, dig: в шахте намного шире и сильнее (владелец, 2027-01-02: «разрушение, как для ульты, намного больше»). По мобам прежняя
		{ radius = 20, len = 22, side = 27, n = 6, punchM = 2, crashM = 12, cap = 0.75, mult = 34, cd = 70, mine = 1.9, deep = 10, dig = 4 }, -- Twin Leviathans
	},
}
-- ПОЖАР (Falling Bonfire): max = сколько пожаров одного игрока горит сразу (старый гаснет),
-- gap = одна цель горит не чаще раза в столько секунд, даже если пожары перекрылись
B.Burn = { max = 2, gap = 0.4 }
-- пока герой делает скилл, он стоит и не может увернуться: урон по нему в столько раз меньше
B.CastGuard = 0.25
-- Still Blade: по нему ударили, пока он в стойке, и ответ бьёт во столько раз сильнее
B.Answer = 1.6
-- Molten Crawl: во сколько раз герой-лужа быстрее. Worldforge: столько секунд после удара герой ещё неуязвим (идёт конец катсцены)
B.CrawlSpeed = 1.6
B.ForgeSafe = 1.8
-- Moonfall: столько секунд после падения луны герой ещё неуязвим.
B.MoonSafe = 2.2
-- Deepquake: пока герой бьёт ногами, он стоит и неуязвим, потом сразу бьётся как обычно. Twin Leviathans: сколько неуязвим после удара волн
B.TremorSafe = 0.2
B.TsunamiSafe = 2.4
-- сколько секунд после последнего удара герой неуязвим (для скиллов из SkillShapes.Finale)
B.SafeAfter = { forge = B.ForgeSafe, moonfall = B.MoonSafe, tremor = B.TremorSafe, tsunami = B.TsunamiSafe, reckon = 2.5 }
-- катсцена длиннее удара: столько секунд после последнего удара герой неуязвим, пока она идёт. Пропустил её: остаётся SafeAfter
-- Twin Leviathans: вся сцена (src/quake) 17.8 секунды и ещё полсекунды темноты, волны на делянке сошлись на 6.6
B.SceneSafe = { moonfall = 10.8, tsunami = 11.7 }

for id, list in B.HeroSkills do
	for i, numbers in list do
		for k, v in numbers do
			Heroes.ById[id].skills[i][k] = v
		end
	end
end

-- общая глубина в метрах: её видно в таблице игроков
function B.absDepth(world, y)
	return (world - 1) * Config.Layers + y
end
-- ГЛУБИНА В ПРОЦЕНТАХ: 0 у поверхности, 100 у ядра. Все формулы ниже считают от неё, поэтому мир можно растянуть одним числом Config.Layers:
-- у ядра порода такая же прочная, данжи такие же сильные и монет за весь мир столько же, просто путь длиннее
function B.part(y)
	return y / Config.Layers * 100
end

-- УРОВНИ. Каждый даёт +9% силы и +1.8% здоровья, а каждый десятый это ПРОРЫВ: ещё +20% силы и скиллы чаще на 3% (до 15%).
-- Порода, данжи и цена уровней ниже растут вместе с этими числами: поменял их, перемерь миры ботом
B.Level = { power = 1.09, hp = 0.018, every = 10, jump = 1.2, haste = 0.03, hasteMax = 0.15 }
function B.levelPower(l)
	return B.Level.power ^ (l - 1) * B.Level.jump ^ (l // B.Level.every)
end
-- во сколько раз короче перезарядка скиллов на этом уровне
function B.recharge(l)
	return 1 - math.min(B.Level.hasteMax, l // B.Level.every * B.Level.haste)
end
-- на каком уровне герой с такой базой наберёт силу power (для тестов и ботов)
function B.levelFor(base, power)
	local l = 1
	while l < 999 and base * B.levelPower(l) < power do
		l += 1
	end
	return l
end

B.BaseHp = 40
-- Прочность растёт с каждым процентом глубины: к ядру мира 1 в 68 раз, дальше в 58. А следующий мир начинается не с конца прошлого, а в WorldStep раз выше его начала:
-- в новом мире первые метры снова идут легко, дно снова тяжёлое. WorldStep подобран под рост героя за мир (уровни, реликвии: примерно в 10 раз),
-- поэтому поздние миры длиннее, но проходимы любым героем
-- Deep: во сколько раз крепче дно мира против его верха, Step: во сколько раз верх мира крепче верха прошлого. Первое число для мира 1,
-- второе для остальных (в мире 1 герой берёт 29 уровней и три прорыва, дальше по 25 и два-три)
B.Deep = { 68, 58 }
B.WorldStep = { 38.5, 32.6 }

local function grow(list, world, part)
	return list[math.min(world, 2)] ^ (part / 100)
end
local function top(list, world)
	return world == 1 and 1 or list[1] * list[2] ^ (world - 2)
end
function B.rawHp(world, y)
	return B.BaseHp * top(B.WorldStep, world) * grow(B.Deep, world, B.part(y))
end

-- Во сколько раз блоки мира прочнее, чем "стоят". На монеты не влияет: меньше число, и порода мягче, копать быстрее.
-- 2026-12-26 мир стал в 6 раз глубже, а порода намного мягче: владелец просил копать быстро, но долго. Длину мира крути в Config.Layers.
-- Первые ToughFrom процентов первого мира совсем мягкие (ToughTop), к ToughFull множитель полный
B.Tough = { 0.8, 2, 0.52, 0.58, 0.48 }
-- верх мира мягче: новый герой ломает первый блок за 3-5 ударов, в каждом мире
B.ToughTop = { 0.5, 0.3, 0.52, 0.58, 0.48 }
B.ToughFrom = 5
B.ToughFull = 40

function B.tough(world, y)
	local k, soft = B.Tough[world], B.ToughTop[world]
	return soft + (k - soft) * math.clamp((B.part(y) - B.ToughFrom) / (B.ToughFull - B.ToughFrom), 0, 1)
end

-- прочность блока
function B.blockHp(world, y)
	local hp = B.rawHp(world, y) * B.tough(world, y)
	if y >= Config.Layers then
		return hp * 8
	end
	return hp * Worlds.layerAt(world, y).hp
end

-- монеты за блок: hp - его полная прочность. Блоков теперь в разы больше, поэтому за каждый платим меньше: за весь мир выходит столько же
B.Pay = 0.4 * 100 / Config.Layers
B.PayDeep = { 0, 9, 0, 0, 0 }
function B.blockCoins(hp, world, y)
	-- чем глубже в мире 2, тем меньше монет за ту же прочность (PayDeep): иначе потолок уровня берётся на середине мира и расти дальше некуда
	local d = B.part(y) / 100
	return math.max(1, math.ceil((hp / B.tough(world, y)) ^ 0.9 * B.Pay / (1 + B.PayDeep[world] * d * d)))
end

-- РУДА РЕДКАЯ: её надо искать. OreChance: доля блоков с рудой, OreHp: во сколько раз она прочнее породы (обычная ... самая редкая)
B.OreChance = 0.009
B.OreHp = { 2, 2.4, 2.8, 3.4, 4 }

-- кто собирает руду со стен, куёт за мир 2-4 реликвии, как и на 100 м (WALLS=1 у бота), поэтому и цена прежняя (B.Pay тут ни при чём)
function B.orePrice(ore)
	return math.ceil((B.blockHp(ore.world, ore.from) / B.tough(ore.world, ore.from)) ^ 0.9 * 0.5 * ore.val)
end

-- entry = { l = уровень, s = звёзды, r = { atk = "atk1", ... } }
-- СТАРОЕ В НОВОМ МИРЕ (слово владельца, 2026-12-31): героя и реликвии можно взять с собой, но там они намного слабее, качать надо героев и реликвии этого мира.
-- Во сколько раз слабее за каждый мир позади: power: сила героя, hp: его здоровье, relic: бонус обычной реликвии и вещи мирового босса.
-- Назад, в прошлый мир, всё работает в полную силу. У мира ещё нет своих героев: своими считаются герои ближайшего мира раньше
B.Old = { power = 0.2, hp = 0.6, relic = 0.5 }
-- world везде ниже: в каком мире игрок сейчас. nil: без поправки
function B.heroOld(id, world, kind)
	return B.Old[kind or "power"] ^ (world and math.max(0, Heroes.home(world) - Heroes.ById[id].world) or 0)
end
function B.relicOld(from, world)
	return B.Old.relic ^ (world and math.max(0, world - from) or 0)
end
function B.bonus(entry, slot, world)
	local id = entry.r and entry.r[slot]
	local relic = id and Relics.ById[id]
	return relic and relic.bonus / 100 * B.relicOld(relic.world, world) or 0
end

-- ПРОБУЖДЕНИЕ, механика мира 2 (слово владельца, 2026-12-31): с мирового босса падает осколок (Treasures.Shard), его тратят на героя, и герой пробуждён навсегда (entry.woke).
-- power, hp: насколько он сильнее всегда, только в мире world. Своя кнопка (Balance.Wills.wake) усиливает ещё, ненадолго
B.Awake = { world = 2, power = 1.3, hp = 1.3 }
function B.awake(entry, world, kind)
	return entry.woke and world == B.Awake.world and B.Awake[kind] or 1
end

B.StarPower = 0.2 -- звезда: +20% силы, пять звёзд вдвое сильнее
function B.power(id, entry, world)
	local base = Heroes.rarity(id, entry).base
	return base * B.levelPower(entry.l) * (1 + B.StarPower * entry.s) * (1 + B.bonus(entry, "atk", world)) * B.heroOld(id, world) * B.awake(entry, world, "power")
end

function B.skillDamage(id, entry, i, world)
	return B.power(id, entry, world) * Heroes.ById[id].skills[i].mult * (1 + B.bonus(entry, "skill", world))
end

-- ЯРОСТЬ: после пробуждения (G) все скиллы героя красные и намного сильнее (слово владельца, 2027-01-01).
-- time: сколько секунд после катсцены, power: во столько раз больше урон, wide и far: размер и дальность, cd: перезарядка, extra: урон одного добавочного взрыва от урона скилла
-- dig: какая доля этой силы достаётся породе. С полной он сносил слои за секунду (слово владельца, 2027-01-02: «сделать слабее»)
B.Fury = { time = 45, power = 10, dig = 0.16, wide = 1.45, wideDig = 1.15, far = 1.3, cd = 0.5, extra = 0.5, cap = 3 }
-- во сколько раз ярость сильнее. fight: бой, а не порода
function B.fury(fight)
	return B.Fury.power * (fight and 1 or B.Fury.dig)
end
-- скилл в шахте: размах там свой (mine), бой его не чувствует. dig у скилла: во сколько раз сильнее или слабее он бьёт по породе (digDamage)
function B.mining(sk)
	if not sk.mine then
		if not sk.rift then
			return sk
		end
		local o = table.clone(sk)
		o.hole, o.cd = sk.rift, sk.rift.cd or sk.cd
		return o
	end
	local o = table.clone(sk)
	o.radius *= sk.mine
	o.side = o.side and o.side * sk.mine -- волны Twin Leviathans встают дальше
	o.high = sk.deep -- яма шире, но не глубже стольких стадов: иначе ульта пробивала бы мир насквозь
	return o
end
-- скилл в ярости: та же запись, но крупнее
function B.furious(sk, mine) -- mine: бьёт по породе, там размах скромнее
	local F = B.Fury
	local o = table.clone(sk)
	for _, k in { "radius", "boom", "slam" } do
		o[k] = o[k] and o[k] * (mine and F.wideDig or F.wide)
	end
	o.len = o.len and o.len * F.far
	return o
end

-- УДАРЫ ПО БЛОКАМ. У редких героев скиллы огромные и ломают десятки блоков за раз, а порода мягкая, поэтому по породе они бьют слабее (доля урона по редкости).
-- Dig: скиллы, Hand: удар рукой. По мобам и боссам урон полный. Без Hand редкий герой ломал бы любой блок с одного удара и пролетал мир
B.Dig = { 1, 0.8, 0.75, 0.55, 0.4, 0.2, 0.18, 0.16, 0.15 }
B.Hand = { 1, 0.85, 0.75, 0.65, 0.55, 0.5, 0.45, 0.4, 0.35 }
-- у кого скиллы ломают породу заметно лучше, чем у героев той же редкости: своё число вместо Dig
B.DigHero = { Bozzo = 0.85, Tazo = 1.25, Tolm = 0.55, Neva = 0.55, Korrag = 0.37, Skarn = 0.48, Selka = 0.32, Hodrek = 0.065 }
B.HandHero = { Bozzo = 0.85, Tazo = 0.8, Skarn = 0.6, Hodrek = 0.42 }
-- звёзды помогают копать на четверть своей силы, а бить мобов и боссов полностью: иначе с пятью звёздами герой проходил бы мир 1 быстрее, чем за 40 минут
B.StarDig = 0.25
local function digStars(entry)
	return (1 + B.StarPower * B.StarDig * entry.s) / (1 + B.StarPower * entry.s)
end
function B.handDamage(id, entry, world)
	return B.power(id, entry, world) * (B.HandHero[id] or B.Hand[Heroes.rank(id, entry)]) * digStars(entry)
end
-- НИКТО НЕ ЗАСТРЯНЕТ: обычный блок поддаётся любому герою за Bite ударов рукой, даже если он пришёл слабым из прошлого мира. Ядро и руда считаются честно
B.Bite = 12
function B.bite(dmg, max)
	return math.max(dmg, max / B.Bite)
end
function B.digDamage(id, entry, i, world)
	local sk = Heroes.ById[id].skills[i]
	return B.skillDamage(id, entry, i, world) * (B.DigHero[id] or B.Dig[Heroes.rank(id, entry)]) * digStars(entry) * (sk and sk.dig or 1)
end

function B.maxHp(id, entry, world)
	return math.floor((100 + 12 * (Heroes.rank(id, entry) - 1)) * (1 + B.Level.hp * (entry.l - 1)) * (1 + B.bonus(entry, "hp", world)) * B.heroOld(id, world, "hp") * B.awake(entry, world, "hp"))
end

-- новый герой из данжа приходит не с 1 уровня, а с 60% уровня самого прокачанного: редкая находка полезна сразу
-- и не ниже FirstLevel своего мира: порода мира 2 в десятки раз крепче, и герой 1 уровня бил бы первый блок 200 раз
B.Join = 0.6
function B.firstLevel(id)
	return 1 + 30 * (Heroes.ById[id].world - 1)
end
function B.joinLevel(heroes, id)
	local best = 1
	for _, e in heroes do
		best = math.max(best, e.l)
	end
	return math.max(B.firstLevel(id), math.floor(best * B.Join))
end

-- НЕ ВЕЗЁТ С ДАНЖАМИ: каждый PityWins-й выигранный данж с чужим героем даёт звезду тому, кем играешь
B.PityWins = 3

-- потолок уровня растёт с каждым открытым миром
function B.levelCap(unlocked)
	return 5 + 25 * unlocked
end

-- ЭВОЛЮЦИЯ (кнопка EVOLVE в героях): герой из Heroes с полем evolve поднимается до его редкости и получает пробуждение на G.
-- EvoDrop: шанс его вещи с мирового босса и из данжа с этим героем, пока её нет. coins и cost: что ещё забирает эволюция
B.EvoDrop = 0.1
-- Бот, который выбивает всю руду, за мир 2 (45 минут) набрал 6 Sea Crystal, 7 Abyss Gem, и 273 тысячи монет остались лишними
B.Evolve = {
	Korrag = { coins = 120000, cost = { { ore = "seacrystal", n = 5 }, { ore = "abyss", n = 3 } } },
}
-- чего не хватает: "hero", "item", "coins", "ore" или nil, если можно. "done": уже эволюционировал
function B.evolveNeeds(p, id)
	local h, e = Heroes.ById[id], p.heroes[id]
	local q = h and h.evolve and B.Evolve[id]
	if not q or e and e.evo then
		return "done"
	elseif not e then
		return "hero"
	elseif not p.loot[h.evolve.item] then
		return "item"
	elseif p.coins < q.coins then
		return "coins"
	end
	for _, c in q.cost do
		if (p.ores[c.ore] or 0) < c.n then
			return "ore"
		end
	end
	return nil
end

-- цена подобрана так, чтобы уровни росли до самого низа мира, а не упирались в потолок на середине
-- entry: запись героя, без неё цена до эволюции
B.LevelPrice = 1.152
function B.levelCost(id, l, entry)
	return math.ceil(50 * Heroes.rank(id, entry) ^ 0.8 * B.LevelPrice ^ (l - 1))
end

-- ЧЕМ ГЛУБЖЕ, ТЕМ РЕЖЕ ДАНЖ (в смысле редкости). Удача растёт ровно от поверхности мира до ядра, с каждым миром ещё чуть выше.
-- Вес редкости умножается на удачу^(редкость - 1). В мире 1 у поверхности Common 71%, Legendary 1%, у ядра 36% и 15%
B.GateLuck = { top = 0.75, core = 1.8, world = 0.15 }
function B.luck(world, y, lucky)
	local g = B.GateLuck
	local l = g.top + (g.core - g.top) * math.clamp(y / Config.Layers, 0, 1) + g.world * (world - 1)
	return lucky and l * 1.15 or l
end

-- сколько силы советуем для данжа: за мир 1 растёт в 30 раз, за каждый следующий в 25, как сам герой
-- NeedSoft: у поверхности мира 2 и дальше данжи легче, к NeedFull процентам глубины сила полная: герой мира ещё не прокачан
B.Need = { 29.6, 25 }
B.NeedSoft, B.NeedFull = 0.75, 20
function B.recommended(world, y)
	local soft = world > 1 and math.min(1, B.NeedSoft + (1 - B.NeedSoft) * B.part(y) / B.NeedFull) or 1
	return 8 * top(B.Need, world) * grow(B.Need, world, B.part(y)) * soft
end

-- то же, но с учётом редкости босса: это число видит игрок
function B.recommendedFor(world, y, rarity)
	return B.recommended(world, y) * (1 + 0.22 * (rarity - 1))
end

-- здоровье мобов в данже считается от этого числа
function B.dungeonHp(world, y)
	return B.recommended(world, y) * 5
end

-- NPC и торговец
B.NpcRange = 16 -- дальше этого окно NPC закрывается, и сервер не принимает покупки
B.PotionTime = 300 -- зелье действует 5 минут
B.SpeedBoost = 1.5 -- зелье скорости
B.WalkSpeed = 16
B.PotionPrice = { speed = 300, luck = 1200, might = 900, gold = 1000 } -- в первом мире, дальше в 27 раз дороже за каждый открытый мир
B.WearPrice = { trail = 2500, hat = 6000, ember = 9000, pick = 20000, void = 60000 }
B.PotionMight, B.PotionGold = 1.25, 1.5 -- зелья силы (по блокам и врагам) и монет
-- СУНДУК С РУДОЙ: что внутри, по порядку руд мира. Всегда одно и то же, без случая. Стоит в CrateK раз дороже, чем продать эту руду: перепродать с выгодой нельзя
B.Crate, B.CrateK = { 6, 4, 2 }, 4
function B.cratePrice(world)
	local sum = 0
	for i, n in B.Crate do
		sum += n * B.orePrice(Worlds.List[world].ores[i])
	end
	return math.ceil(sum * B.CrateK)
end

-- world: в каком мире игрок, он решает, чья руда в сундуке
function B.shopPrice(id, unlocked, world)
	if id == "crate" then
		return B.cratePrice(world or unlocked)
	end
	if B.PotionPrice[id] then
		return math.ceil(B.PotionPrice[id] * 27 ^ (unlocked - 1))
	end
	return B.WearPrice[id]
end

-- самая высокая редкость в данжах мира
function B.maxRarity(world)
	return math.min(4 + world, #Heroes.Rarities)
end


-- МИРОВОЙ БОСС: Morrow, the Crimson King. Добавят других в WBBosses, будут приходить по очереди. Урон босса считается долей от здоровья игрока, поэтому одинаково честен в любом мире.
B.WB = {
	Center = Vector3.new(0, 1000, 2600), -- где стоит арена Ironclad Fortress
	Water = -6.5, -- море вокруг неё ниже площади на столько
	Plaza = 152, -- радиус площади, по которой ходит босс: 304 стада в поперечнике, как залы данжей (владелец, 2026-12-31). Крепость вокруг растёт вместе с ней
	-- удары «на всю площадь» (полосы, залп, небо, разрез) накрывают не весь пол, а круг такого радиуса вокруг боя: иначе от них было бы не добежать
	Field = 64,
	Start = -112, -- где босс выходит: столько от середины к морю. Игроки входят в 85 стадах от него
	Berth = 242, -- в стольких стадах от середины встаёт в море его галеон
	Chase = { from = 30, k = 2.6 }, -- игрок дальше from: босс идёт к нему в k раз быстрее
	Leap = 80, -- все дальше этого: вместо обычного удара он прыгает прямо на игрока (Kingfall)
	Every = 900, -- босс появляется раз в 15 минут после смерти
	First = 900, -- первый раз через 15 минут после запуска сервера
	Lobby = 60, -- за минуту до появления портал уже пускает на арену
	-- здоровье: HpPerPower * сила * (игроков + 1)^HpScale. Сила: средняя у бойцов, но не меньше RefPower (герой в середине 1 мира).
	-- «+1» делает одиночку заметно тяжелее группы: одному 1.9 доли, троим 3.5, шестерым 5.8.
	-- Рассчитано на бой 3-4 минуты для тройки, которая не ошибается. Меряет tests/boss.luau
	RefPower = 65,
	HpPerPower = 560,
	HpScale = 0.9,
	RageSpeed = 1.4, -- в ярости ходит и бьёт быстрее
	Phase2 = 0.7,
	Phase3 = 0.4,
	Rage = 0.15,
	Gap = { 3.0, 2.2, 1.6 }, -- пауза между атаками в фазах 1, 2, 3
	RageGap = 1.2,
	Combo = { 1, 2, 3 }, -- сколько скиллов подряд максимум
	ComboChance = { 0, 0.35, 0.6 },
	TeleMult = { 1, 0.9, 0.75 }, -- красная зона короче в поздних фазах
	MinTele = 0.75, -- но никогда не короче этого, чтобы можно было увернуться
	RageDebris = 0.8, -- в ярости обломки падают так часто
	DebrisR = 6,
	DebrisFrac = 0.1,
	MateFrac = 0.04, -- удар матроса из команды: доля здоровья игрока
	-- монеты за победу по числу открытых миров. Это 56 и 85% цены всех уровней мира в мирах 1-2 и по 60% в мирах 3-5 (выбор владельца, 2026-12-26)
	Reward = { 11000, 570000, 14000000, 470000000, 16000000000 },
	SurviveBonus = 0.3, -- доля награды за то, что дожил до конца
	Out = 6, -- через столько секунд после победы всех возвращает домой
	RegenDelay = 5, -- кто столько секунд не получал урона, лечится
	Regen = 0.04, -- доля здоровья в секунду
	JoinSafe = 3, -- первые секунды после входа на арену босс не бьёт
	Down = 25, -- упавший лежит столько секунд, потом уходит домой. Пока его поднимают, время стоит
	-- подъём: стоять не дальше r студов от упавшего time секунд, каждый следующий помощник ускоряет на more.
	-- Встаёт с долей здоровья hp, и safe секунд его не ранить
	Aid = { r = 9, time = 3, more = 0.6, hp = 0.5, safe = 3 },
	Stay = 30, -- сокровище может выпасть тому, кто простоял в бою столько секунд
	Sure = 10, -- осколок мира 2: не выпал девять полных побед подряд, десятая даёт его точно (profile.shardMiss)
	Drop = 0.05, -- шанс каждого сокровища, которого у игрока ещё нет (что падает, написано в Treasures)
}

-- ТРИ ВОЛИ: падают с мировых боссов, надеваются в окне TREASURES, у каждой своя кнопка (Treasures.Wills). Считает server/Wills.
-- cd: перезарядка, time: сколько действует
B.Wills = {
	iron = { time = 12, cd = 45, all = 1.5, boss = 2, color = "8A35FF" }, -- урон рукой и скиллами: по блокам и мобам all, по боссам boss
	-- n ударов проходят мимо, и каждый раз героя рывком уносит в ближайшее безопасное место: blink это на сколько стадов пробуем,
	-- ahead: каких ударов оно должно избежать, секунд вперёд. look: за сколько секунд до начала виден следующий удар босса
	seer = { time = 20, cd = 60, n = 10, look = 1.6, blink = { 10, 15, 21, 28, 38, 50, 64 }, ahead = 1.4 },
	wake = { time = 20, cd = 60, all = 1.6 }, -- мир 2: пробуждение героя (Balance.Awake), урон рукой и скиллами
	king = { cd = 60, blocks = 10, r = 10, stun = 5, rest = 20 }, -- ломает до blocks видимых блоков не дальше r, вокруг все замирают на stun секунд, и мировой босс тоже. rest: столько секунд после этого мировой босс не поддаётся, иначе толпа держала бы его вечно
}

-- цвет обводки Iron Will: шесть hex-знаков. Кривой код: strict вернёт nil (запрос игрока), иначе цвет по умолчанию (сохранение)
function B.ink(code, strict)
	if type(code) == "string" and #code == 6 and not code:find("%X") then
		return code:upper()
	end
	return not strict and B.Wills.iron.color or nil
end
-- образцы в окне мастера чернил
B.Inks = { "8A35FF", "2BE0FF", "2E6BFF", "5CFF7A", "B8FF3A", "FFD23F", "FF8A1E", "FF3A3A", "FF4FA8", "FFB7E1", "FFFFFF", "7A1024" }

-- СКИЛЛЫ МИРОВОГО БОССА: tele = сколько горит красная зона, frac = урон долей здоровья игрока
-- MORROW, THE CRIMSON KING: капитан пиратов с саблей в чёрных молниях. from: с какой фазы скилл в ходу. Рисует их client/Crimson
B.MorrowSkills = {
	{ id = "cleave", name = "King's Cleave", tele = 1.5, frac = 0.28, r = 7, len = 112, fan = { 1, 2, 3 }, from = 1 }, -- по линии на каждую фазу, веером
	{ id = "crescent", name = "Returning Crescent", tele = 1.4, frac = 0.22, r = 7, len = 100, back = 0.95, turn = 0.42, from = 1 }, -- лезвие летит туда и возвращается по другой линии
	{ id = "thunder", name = "Black Thunder", tele = 1.3, frac = 0.16, r = 7, n = 7, step = 0.22, from = 1 },
	{ id = "rows", name = "Deck Cutter", tele = 1.8, frac = 0.24, r = 6, n = 5, gap = 24, again = 1.1, from = 1 }, -- полосы, со второй фазы следом бьют и промежутки
	-- воля короля, его главная сила: с неё начинается каждая фаза. Волны по фазам: 3 кольца, потом 4 на всю площадь, потом туда и обратно
	{ id = "aura", name = "King's Will", tele = 1.5, frac = 0.16, rings = { 20, 38, 56, 74 }, step = 0.85, stepMin = 0.7, from = 1 },
	{ id = "broadside", name = "Crimson Broadside", tele = 1.5, frac = 0.2, r = 8.5, rows = 6, cols = 6, step = 0.42, from = 2 }, -- ряды ядер идут по площади, в каждом ряду дыра
	{ id = "sky", name = "Black Sky", tele = 3.6, frac = 0.45, r = 11, n = 3, ring = 32, from = 2 }, -- опасно везде, кроме трёх лучей света
	{ id = "crew", name = "All Hands", tele = 1.2, n = 3, life = 14, from = 2 }, -- пока команда жива, босс почти неуязвим
	{ id = "spiral", name = "Thunder Spiral", tele = 1.2, frac = 0.16, r = 6.5, n = 9, arms = 2, step = 0.13, from = 2 },
	{ id = "voyage", name = "Last Voyage", tele = 2.0, frac = 0.36, r = 15, push = 80, from = 3 }, -- галеон идёт через всю площадь
	{ id = "fall", name = "Kingfall", tele = 1.9, frac = 0.34, r = 17, wave = 40, lag = 0.6, waveFrac = 0.18, from = 3 }, -- прыжок на игрока, потом кольцо
	{ id = "cross", name = "Crossed Blades", tele = 1.5, frac = 0.24, r = 6, lag = 0.6, from = 3 },
	-- удар ярости: клинок до неба разрубает площадь по линии r, через lag рвутся обе половины, цел только разрез (scar в каждую сторону)
	{ id = "edge", name = "Edge of the World", tele = 3.4, frac = 0.5, r = 15, lag = 1.9, scar = 10, restFrac = 0.42, from = 4 },
}
-- МИР 2, MORTHUL, THE PALE COLOSSUS: башня в чёрном балахоне и белой маске. Фаза 1: топчет ногой, фаза 2: красный луч изо рта, фаза 3: кулак вбивает в песок и оглушает.
-- cd: свой отдых скилла, секунд. foot: в скольких стадах перед ним ложится удар, slide: на сколько он может шагнуть, пока замахивается. Удары ставит server/Colossus, рисует client/Colossus
B.ColossusSkills = {
	{ id = "stomp", name = "Grave Stomp", tele = 2.0, frac = 0.3, r = 15, wave = 42, lag = 0.55, waveFrac = 0.16, foot = 20, slide = 34, from = 1 }, -- нога, следом кольцо
	{ id = "march", name = "Death March", tele = 1.4, frac = 0.2, r = 13, n = { 3, 3, 4 }, step = 1.2, foot = 20, slide = 26, from = 1 }, -- топает подряд, каждый раз по игроку
	{ id = "fault", name = "Broken Earth", tele = 1.9, frac = 0.26, r = 5, n = { 5, 5, 5 }, len = 108, foot = 18, from = 1 }, -- от ноги трещины веером, между ними целы
	{ id = "rings", name = "Aftershock", tele = 1.9, frac = 0.22, rings = { 17, 36, 55, 74 }, lag = 1.15, foot = 20, from = 1 }, -- кольца через одно, потом остальные
	{ id = "cero", name = "Red Zero", tele = 2.6, frac = 0.46, r = 13, len = 175, hold = 1.2, foot = 17, from = 2 }, -- луч изо рта горит hold секунд
	{ id = "sweep", name = "Burning Horizon", tele = 1.9, frac = 0.32, r = 9, n = 13, arc = 1.25, step = 0.09, boom = 0.5, from = 2 }, -- луч чертит дугу по песку, черта взрывается
	{ id = "hail", name = "Red Hail", tele = 1.25, frac = 0.15, r = 6.5, n = 9, step = 0.2, from = 2 }, -- шары изо рта
	-- кулак: вбивает в песок, над головой звёзды, stun секунд не двинуться. Оглушённого он не добивает (safe секунд сверх того)
	{ id = "crush", name = "Coffin Nail", tele = 1.9, frac = 0.3, r = 11.5, wave = 30, lag = 0.5, waveFrac = 0.12, foot = 32, slide = 30, stun = 3, safe = 1, cd = 28, from = 3 },
	{ id = "abyss", name = "Last Zero", tele = 3.4, frac = 0.55, r = 34, len = 190, hold = 1.7, foot = 18, from = 4 }, -- ярость: луч шириной с улицу
}
-- какие боссы приходят через порталы: у каждого мира (world) свой. center: где его арена. scale: рост в ростах героя, phases: названия фаз на экране, guard: сколько секунд
-- он неуязвим, пока меняет фазу, shield: какая доля урона проходит, пока жива его команда
B.WBBosses = {
	{
		id = "morrow", kind = "morrow", world = 1, center = B.WB.Center, name = "Morrow, the Crimson King", short = "Crimson King", scale = 6, speed = 8, skills = B.MorrowSkills, hp = 0.95, element = "Fire",
		phases = { "I  THE CAPTAIN'S DUEL", "II  THE BLACK BLADE", "III  THE KING'S STORM" }, rageText = "NO QUARTER",
		colors = { { "FF2A3C", "FFE0D2" }, { "FF4A16", "FFE6B8" }, { "DE0A38", "FFC8D2" }, { "FF0A1E", "FFFFFF" } }, -- по фазам, последние для ярости
		guard = 2.8, push = 75, shield = 0.35, crewHp = 0.007, first = "aura", every = 5, leap = "fall", -- first: с этого скилла начинается фаза, и не реже чем раз в every ударов
		ult = "edge", ultEvery = 6, -- удар ярости: первым в ней и потом раз в столько ударов
		intro = 6.8, out = 9.5, -- сцена выхода (его не ранить, он не бьёт) и сколько ждать после победы: там сцена смерти
	},
	{
		id = "colossus", kind = "colossus", world = 2, center = Vector3.new(3000, 1000, 2600), name = "Morthul, the Pale Colossus", short = "Pale Colossus", scale = 10, speed = 9, skills = B.ColossusSkills, hp = 1.23, element = "Fire",
		phases = { "I  THE EARTH TREMBLES", "II  THE RED MOUTH", "III  THE BURIAL" }, rageText = "NOTHING REMAINS",
		colors = { { "FF3A46", "FFF1E8" }, { "FF1E36", "FFD9D2" }, { "E00A2E", "FFC8C8" }, { "FF0A1E", "FFFFFF" } },
		guard = 2.8, push = 75, open = { "stomp", "cero", "crush" }, every = 5, leap = "stomp", near = 24, prowl = true, -- open: первый удар каждой фазы, near: ближе не подходит, prowl: между ударами всё время ходит
		ult = "abyss", ultEvery = 6, intro = 7.4, out = 9.5,
	},
}
-- чей портал стоит в порту мира: своего босса у мира нет, приходит последний из тех, что есть
function B.wbOf(world)
	local best = B.WBBosses[1]
	for _, b in B.WBBosses do
		best = b.world <= world and b or best
	end
	return best
end
B.WBById = {}
for _, b in B.WBBosses do
	B.WBById[b.id] = b
	-- сколько первых скиллов списка в ходу в каждой фазе
	if not b.count then
		b.count = { 0, 0, 0 }
		for _, s in b.skills do
			for phase = s.from, 3 do
				b.count[phase] += 1
			end
		end
	end
end

-- волны King's Will: { внутренний край или nil, внешний }. Второе число: пауза между волнами
function B.willWaves(phase)
	local s
	for _, q in B.MorrowSkills do
		s = q.id == "aura" and q or s
	end
	local list, n = {}, phase == 1 and 3 or #s.rings
	for i = 1, n do
		list[i] = { s.rings[i - 1], s.rings[i] }
	end
	if phase == 3 then
		for i = n - 1, 1, -1 do
			table.insert(list, { s.rings[i - 1], s.rings[i] })
		end
	end
	return list, phase == 3 and s.stepMin or s.step
end
-- сколько секунд скилл занимает босса: следующий в связке начнётся после него, а не поверх
function B.wbLong(s, tele, phase)
	if s.id == "crescent" then
		return tele + s.back
	elseif s.id == "rows" then
		return tele + (phase > 1 and s.again or 0)
	elseif s.id == "aura" then
		local list, step = B.willWaves(phase)
		return tele + (#list - 1) * step
	elseif s.id == "broadside" then
		return tele + s.rows * s.step
	elseif s.id == "edge" then
		return s.tele + s.lag + 0.5
	elseif s.id == "sky" then
		return s.tele + 0.2
	elseif s.id == "spiral" or s.id == "thunder" then
		return tele + s.n * s.step
	elseif s.id == "march" then
		return tele + (s.n[math.min(phase, 3)] - 1) * s.step + 0.4
	elseif s.id == "sweep" then
		return tele + s.n * s.step + s.boom + 0.2
	elseif s.id == "hail" then
		return tele + s.n * s.step
	elseif s.hold then
		return tele + s.hold + 0.4
	elseif s.lag then
		return tele + s.lag + 0.2
	end
	return tele
end

function B.wbHp(players, power)
	return B.WB.HpPerPower * math.max(B.WB.RefPower, power) * (math.max(1, players) + 1) ^ B.WB.HpScale
end

-- share: доля урона игрока, n: сколько бойцов, survived: дожил до конца
function B.wbReward(unlocked, share, n, survived)
	local base = B.WB.Reward[math.clamp(unlocked, 1, #B.WB.Reward)]
	local part = math.min(2, share * math.max(1, n)) * (1 - B.WB.SurviveBonus)
	return math.ceil(base * (part + (survived and B.WB.SurviveBonus or 0)))
end
return B
