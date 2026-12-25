-- МОБЫ ДАНЖА: кто выходит, чем бьёт и насколько силён. Модели: assets/models/<ключ>, движение: Beast.luau,
-- поведение: server/Dungeon, эффекты: client/FoesFx. Каждый скилл слабый, но мешает: вместе они не дают стоять на месте.
-- hp: доля от здоровья мобов данжа (Balance.dungeonHp), dmg: урон при силе мира 1, speed: стадов в секунду.
-- near..far: на таком расстоянии держится, reach: с такого начинает скилл, wind: сколько горит красная зона, cd: пауза между скиллами.
local Foes = {}

Foes.List = {
	-- крыса-подрывник: бомба туда, куда ты бежишь. Умерла: бочонок под ней взрывается через секунду
	fuse = { name = "Fuse Rat", mesh = "FuseMesh", skill = "Keg Toss", hp = 1.0, dmg = 9, speed = 12, near = 14, far = 23, reach = 32, wind = 1.05, cd = 3.2,
		r = 5.5, fly = 0.45, last = 0.95, lastR = 6, scale = 1.25 },
	-- ёж-стрелок: веер игл, между ними можно встать
	quill = { name = "Quill Urchin", mesh = "QuillMesh", skill = "Quill Fan", hp = 1.0, dmg = 7, speed = 9, near = 15, far = 27, reach = 34, wind = 0.8, cd = 2.8,
		r = 1.5, len = 40, n = 3, gap = 0.3, scale = 1.3 },
	-- рыба-меч: пролетает насквозь. Промахнулась: секунду стоит, это время её бить
	skewer = { name = "Skewer Marlin", mesh = "SkewerMesh", skill = "Skewer", hp = 1.2, dmg = 10, speed = 17, near = 9, far = 17, reach = 24, wind = 0.65, cd = 2.9,
		r = 2.2, over = 9, go = 0.24, tired = 1.1, scale = 1.2 },
	-- черепаха-страж: щит держит удары спереди, обойди или дождись замаха. Бьёт кругом, потом волной вокруг
	shellback = { name = "Shellback", mesh = "ShellbackMesh", skill = "Anchor Slam", hp = 2.4, dmg = 12, speed = 9, near = 5, far = 8, reach = 11, wind = 0.95, cd = 3.4,
		r = 8, ring = 14, ringT = 0.45, block = 0.25, arc = 65, turn = 1.5, scale = 1.5 },
	-- медуза-колдунья: лужа чернил тормозит и жжёт, раз в несколько секунд лечит остальных. Её бить первой
	inky = { name = "Ink Jelly", mesh = "InkyMesh", skill = "Ink Pool", hp = 1.1, dmg = 3, speed = 11, near = 17, far = 27, reach = 34, wind = 0.85, cd = 4.2,
		r = 6, life = 4.5, tick = 0.5, slow = 0.5, heal = 0.12, healR = 30, healCd = 5, scale = 1.3 },
}

-- элита: крупнее, крепче и бьёт чаще. n: сколько снарядов вместо одного (fuse, inky), игл (quill), выпадов подряд (skewer)
Foes.Elite = { hp = 1.8, dmg = 1.2, cd = 0.75, scale = 1.25, n = { fuse = 3, quill = 5, skewer = 2, inky = 3 } }
-- сколько мобов могут замахиваться одновременно и пауза между замахами: иначе красным залит весь пол
Foes.Crowd = { max = 3, gap = 0.45, easy = 1 }
-- после первого, лёгкого данжа сложность растёт за три следующих: столько от обычных урона и здоровья врагов. Ключ: сколько данжей уже пройдено
Foes.Ramp = { 0.72, 0.82, 0.92 }
-- бьют с упреждением: туда, где игрок будет через такую долю замаха (от и до). Кто бежит не сворачивая, в того попадут
Foes.Lead = { 0.35, 1.05 }
Foes.Rest = 0.25 -- столько здоровья возвращается между волнами

-- волны: по три набора на выбор. Первый данж игрока короче и мягче
local EASY = { { { "skewer", "quill" } }, { { "fuse", "skewer", "quill" } } }
local WAVES = {
	{ { "skewer", "quill", "fuse", "skewer" }, { "quill", "fuse", "quill", "skewer" }, { "skewer", "skewer", "inky", "quill" } },
	{ { "shellback", "quill", "inky", "fuse" }, { "shellback", "skewer", "fuse", "quill" }, { "shellback", "skewer", "inky", "skewer" } },
	{ { "shellback", "inky", "skewer", "fuse", "quill" }, { "shellback", "shellback", "inky", "quill", "fuse" }, { "skewer", "skewer", "fuse", "inky", "quill", "shellback" } },
}
-- кто выходит. Чем реже босс и дальше мир, тем больше мобов и элиты
function Foes.wave(i, rarity, world, easy, rng)
	local list = (easy and EASY or WAVES)[i]
	local out = {}
	for _, kind in list[rng:NextInteger(1, #list)] do
		table.insert(out, { kind = kind })
	end
	if not easy then
		if world >= 3 then
			table.insert(out, { kind = ({ "skewer", "quill", "fuse" })[i] })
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
	adds = { { "quill", "skewer" }, { "fuse", "skewer" } }, addHp = 0.6,
}

return Foes
