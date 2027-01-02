-- Данж: 3 волны мобов (кто и чем бьёт: shared/Foes) и босс, который дерётся скиллами того героя, которого ты освобождаешь.
-- Босс быстрый: рывки к игроку, серии ударов вблизи, упреждение, две смены фазы.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Heroes = require(Shared.Heroes)
local SkillShapes = require(Shared.SkillShapes)
local Balance = require(Shared.Balance)
local Foes = require(Shared.Foes)
local Mine = require(script.Parent.Mine)
local Refuge = require(script.Parent.Refuge)

local Dungeon = {}
Dungeon.__index = Dungeon

local ARENA = 304
Dungeon.ARENA = ARENA -- поперечник круглого зала, нужен боту в tests/bot.luau
local TICK = 0.1

local V3 = Vector3.new
local function flat(v)
	return V3(v.X, 0, v.Z)
end

-- ТЮРЬМА ГЕРОЯ: огромный круглый затонувший зал (304 стада, просьба владельца 2026-12-30). Пол кругами, вокруг колонны и рёбра свода,
-- внутри укрытия: столбы, обломки стен, арки, стражи, кристаллы, чаши с огнём. В дальнем конце помост на ступенях, на нём ждёт тот, кого ты освобождаешь
-- (его самого и сцену вокруг ставит клиент: Intro). Мобы и босс держатся у игрока, поэтому бежать через весь зал не нужно.
-- Всё у стен вдвое крупнее, чем было в маленьком зале: K
local function buildArena(center, hero)
	local el = Heroes.Elements[hero.element]
	local rng = Random.new(hero.rarity * 31 + #hero.id)
	local f = Instance.new("Folder")
	f.Name = "Arena"
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	local M = Enum.Material
	local mix, white = Color3.fromHex("343246"), Color3.new(1, 1, 1)
	local dark = el[1]:Lerp(mix, 0.84)
	local stone, pale = dark:Lerp(white, 0.1), dark:Lerp(white, 0.24)
	local paint = el[1]:Lerp(mix, 0.35)
	local block = Mine.block
	local R, K = ARENA / 2, 2
	-- detail: только для вида, об него не спотыкаются и камера в него не упирается
	local function detail(size, cf, color, mat, shape)
		local p = block(f, size, cf, color, mat)
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		if shape then
			p.Shape = shape
		end
		return p
	end
	local function disc(r, y, color, mat)
		return detail(V(0.12, r * 2, r * 2), CF(center + V(0, y, 0)) * ANG(0, 0, math.pi / 2), color, mat, CYL)
	end
	local function lamp(parent, range, power)
		local l = Instance.new("PointLight")
		l.Range, l.Brightness, l.Color = range, power, el[1]:Lerp(white, 0.35)
		l.Parent = parent
	end
	block(f, V(ARENA + 24, 4, ARENA + 24), CF(center - V(0, 2, 0)), dark, M.Slate)
	-- пол: круги разного камня, один внутри другого
	for i, q in { { R, stone, M.Slate }, { R - 16, dark, M.Cobblestone }, { 112, paint, M.SmoothPlastic }, { 110.5, stone, M.Slate }, { 74, paint, M.SmoothPlastic },
		{ 72.5, dark, M.Cobblestone }, { 34, paint, M.SmoothPlastic }, { 32.5, stone, M.Slate }, { 13, paint, M.SmoothPlastic }, { 12, dark, M.Marble } } do
		disc(q[1], -0.05 + i * 0.012, q[2], q[3])
	end
	-- лучи узора: восемь длинных и между ними короткие
	for i = 0, 15 do
		local long = i % 2 == 0
		local at = CF(center) * ANG(0, i / 16 * math.pi * 2 + math.pi / 16, 0)
		detail(V(1.6, 0.12, long and 34 or 18), at * CF(0, 0.08, long and -53 or -92), paint, M.SmoothPlastic)
		detail(V(4.6, 0.12, 4.6), at * CF(0, 0.09, long and -73 or -111) * ANG(0, math.pi / 4, 0), el[1]:Lerp(mix, 0.15), M.SmoothPlastic)
	end
	-- стена из 32 плит, через одну колонна с ребром свода, между ними витражи
	local n = 32
	local wide = 2 * math.pi * (R + 2) / n + 1.2
	for i = 0, n - 1 do
		local at = CF(center) * ANG(0, i / n * math.pi * 2, 0)
		-- точка у стены: x вбок, y вверх, z от стены внутрь, всё в размерах маленького зала
		local function near(x, y, z)
			return at * CF(x * K, y * K, -R + z * K)
		end
		block(f, V(wide, 48, 4), at * CF(0, 22, -(R + 2)), i % 2 == 0 and dark or stone, M.Cobblestone)
		block(f, V(wide, 110, 2), at * CF(0, 100, -(R + 2)), dark).Transparency = 1 -- невидимая стена повыше, чтобы никто не выпрыгнул
		detail(V(wide, 3.2, 7), at * CF(0, 45.4, -(R + 1)), pale, M.Marble)
		detail(V(wide, 4, 6.6), at * CF(0, 2, -(R + 0.8)), pale, M.Marble)
		detail(V(wide, 1.4, 0.7), at * CF(0, 38, -(R - 0.3)), paint, M.SmoothPlastic)
		if i % 2 == 0 and i > 0 then
			-- витраж в цветах стихии: рама, круглый верх, переплёт
			local c, d = el[1]:Lerp(mix, 0.4), el[2]:Lerp(mix, 0.55)
			detail(V(0.5, 7.6 * K, 7.6 * K), near(0, 12.4, 0.1) * ANG(0, math.pi / 2, 0), pale, M.Marble, CYL)
			detail(V(7.6 * K, 8.6 * K, 0.5), near(0, 8.2, 0.1), pale, M.Marble)
			detail(V(0.5, 6.4 * K, 6.4 * K), near(0, 12.4, 0.2) * ANG(0, math.pi / 2, 0), d, M.SmoothPlastic, CYL)
			detail(V(6.4 * K, 7.6 * K, 0.5), near(0, 8.4, 0.22), c, M.SmoothPlastic)
			detail(V(2.6, 2.6, 0.2) * K, near(0, 12.6, 0.3) * ANG(0, 0, math.pi / 4), c:Lerp(el[2], 0.5), M.SmoothPlastic)
			detail(V(0.35 * K, 11 * K, 0.5), near(0, 10, 0.3), pale, M.Marble)
			detail(V(6.6 * K, 0.35 * K, 0.5), near(0, 9, 0.3), pale, M.Marble)
			detail(V(8.6, 0.8, 0.8) * K, near(0, 3.9, 0.4), pale, M.Marble)
		elseif i % 2 == 1 then
			local tall = rng:NextNumber() < 0.25 and rng:NextNumber(9, 14) or 21 -- часть колонн обломана
			detail(V(tall, 3.6, 3.6) * K, near(0, tall / 2, 1.4) * ANG(0, 0, math.pi / 2), pale, M.Marble, CYL)
			detail(V(4.8, 1.4, 4.8) * K, near(0, 0.7, 1.4), stone, M.Marble)
			if tall > 20 then
				detail(V(4.8, 1.4, 4.8) * K, near(0, 21, 1.4), stone, M.Marble)
				-- ребро свода: три звена к проёму в середине
				local a, b = V(0, 45, -(R - 2)), nil
				for _, q in { V(0, 74, -(R - 34)), V(0, 92, -(R - 88)), V(0, 98, -24) } do
					b = q
					detail(V(3, 4, (b - a).Magnitude + 2), at * CFrame.lookAt((a + b) / 2, b), stone, M.Slate)
					a = b
				end
			else
				-- обломки колонны лежат рядом, между ними проросли кристаллы
				detail(V(6, 3.4, 3.4) * K, near(5.4, 1.5, 5) * ANG(0, rng:NextNumber(-0.7, 0.7), 0), pale, M.Marble, CYL)
				for k = 1, 3 do
					local w = rng:NextNumber(1, 2) * K
					detail(V(w, w * 0.8, w), near(rng:NextNumber(-5, 5), w * 0.15, rng:NextNumber(5, 8)) * ANG(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), stone, M.Marble)
					local h = rng:NextNumber(2, 4.4) * K
					detail(V(1.8, h, 1.8), near(-4.4 + k * 1.1, h * 0.17, 3.4) * ANG(rng:NextNumber(-0.1, 0.5), rng:NextNumber(0, 1), (2 - k) * 0.4), el[1]:Lerp(mix, 0.12 * k), M.Glass).Transparency = 0.2
				end
			end
			if i % 4 == 1 then
				-- фонарь на цепи: круглый огонёк цвета стихии в клетке
				local p = near(0, 13.5, 6)
				detail(V(0.5, 18, 0.5), p * CF(0, 11.2, 0), mix, M.Metal)
				for y = -1, 1, 2 do
					detail(V(0.8, 4.4, 4.4), p * CF(0, y * 2.7, 0) * ANG(0, 0, math.pi / 2), mix, M.Metal, CYL)
				end
				for k = 0, 3 do
					detail(V(0.4, 5.2, 0.4), p * ANG(0, (k + 0.5) * math.pi / 2, 0) * CF(0, 0, -1.9), mix, M.Metal)
				end
				local ball = detail(V(3, 3, 3), p, el[1]:Lerp(el[2], 0.15), M.Neon, BALL)
				ball.Transparency = 0.1
				lamp(ball, 60, 0.9)
			end
		end
	end
	-- проём свода: кольцо из камней, в нём видно ночное небо
	for i = 0, 11 do
		detail(V(13.4, 4, 4), CF(center) * ANG(0, i / 12 * math.pi * 2, 0) * CF(0, 98.4, -24), pale, M.Marble)
	end
	-- УКРЫТИЯ И УБРАНСТВО (владелец 2026-12-31: «слишком пусто»). Место: градусы от помоста и расстояние от середины, перёд смотрит в середину.
	-- Дорога от входа к помосту (вбок до 20) свободна: там выходит босс и летает камера. Твёрдое пишем в cover: круги { a, r }, по ним сервер
	-- останавливает пули и рывки солдат и обводит мобов вокруг
	local cover = {}
	local function spot(deg, r, turn)
		local a = math.rad(deg)
		local p = center + V(math.sin(a) * r, 0, -math.cos(a) * r)
		return CFrame.lookAt(p, center) * ANG(0, turn or 0, 0)
	end
	local function hard(cf, r)
		table.insert(cover, { a = V(cf.X, center.Y, cf.Z), r = r })
	end
	local function solid(size, cf, color, mat, shape)
		local p = block(f, size, cf, color, mat)
		if shape then
			p.Shape = shape
		end
		return p
	end
	local UPRIGHT = ANG(0, 0, math.pi / 2)
	local function gem(at, h, lean, k)
		detail(V(h * 0.24, h, h * 0.24), at * ANG(lean, k, lean * 0.6) * CF(0, h * 0.32, 0), el[1]:Lerp(mix, 0.12 + 0.14 * (k % 3)), M.Glass).Transparency = 0.2
	end
	local function chips(at, n, far, size)
		for _ = 1, n do
			local w = rng:NextNumber(0.6, 1.2) * size
			detail(V(w * 1.2, w * 0.8, w), at * CF(rng:NextNumber(-far, far), w * 0.2, rng:NextNumber(-far, far)) * ANG(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0), rng:NextNumber() < 0.5 and pale or stone, M.Marble)
		end
	end
	local function bowl(at)
		solid(V(1.2, 7, 7), at * CF(0, 0.6, 0) * UPRIGHT, pale, M.Marble, CYL)
		solid(V(5, 2.6, 2.6), at * CF(0, 3.4, 0) * UPRIGHT, stone, M.Marble, CYL)
		solid(V(1.8, 6.4, 6.4), at * CF(0, 6.6, 0) * UPRIGHT, mix, M.Metal, CYL)
		local fire = detail(V(3.6, 3.6, 3.6), at * CF(0, 8.4, 0), el[1]:Lerp(el[2], 0.3), M.Neon, BALL)
		fire.Transparency = 0.15
		detail(V(2, 4.6, 2), at * CF(0.2, 10, 0) * ANG(0.12, 0.6, 0.1), el[2]:Lerp(white, 0.3), M.Neon).Transparency = 0.2
		lamp(fire, 48, 1)
		hard(at, 3.4)
	end
	-- столб. tall < 24: обломан, верх лежит рядом
	local function pillar(at, tall)
		solid(V(9, 2.4, 9), at * CF(0, 1.2, 0), stone, M.Marble)
		solid(V(tall, 6, 6), at * CF(0, 2 + tall / 2, 0) * UPRIGHT, pale, M.Marble, CYL)
		for _, k in { 0.3, 0.62 } do
			detail(V(0.8, 6.8, 6.8), at * CF(0, 2 + tall * k, 0) * UPRIGHT, paint, M.SmoothPlastic, CYL)
		end
		if tall > 24 then
			detail(V(9, 2.4, 9), at * CF(0, tall + 3, 0), stone, M.Marble)
			detail(V(11, 1.4, 11), at * CF(0, tall + 4.8, 0), pale, M.Marble)
			-- знамя стихии на цепях
			detail(V(4.4, 12, 0.3), at * CF(0, tall * 0.56, -3.5), el[1]:Lerp(mix, 0.3), M.Fabric)
			detail(V(2.4, 2.4, 0.4), at * CF(0, tall * 0.6, -3.6) * ANG(0, 0, math.pi / 4), el[2]:Lerp(mix, 0.3), M.Fabric)
			detail(V(5.4, 0.7, 0.7), at * CF(0, tall * 0.56 + 6, -3.6), mix, M.Metal)
		else
			detail(V(5, 5.6, 5.6), at * CF(0.6, 2 + tall, 0.3) * ANG(0.2, 0, math.pi / 2 - 0.25), pale, M.Marble, CYL)
			detail(V(12, 5.6, 5.6), at * CF(9.5, 2.6, 5) * ANG(0, rng:NextNumber(-0.6, 0.6), 0), pale, M.Marble, CYL)
			chips(at * CF(0, 0, -5), 4, 5, 2.4)
		end
		hard(at, 5)
	end
	-- обломок стены: три куска разной высоты, за ним прячутся вдвоём
	local function rampart(at)
		for i = -1, 1 do
			local h = i == 0 and 11 or rng:NextNumber(6, 9)
			solid(V(6.4, h, 4.4), at * CF(i * 6, h / 2, math.abs(i) * 0.8), i == 0 and stone or pale, M.Cobblestone)
			detail(V(7, 1.2, 5.2), at * CF(i * 6, h + 0.2, math.abs(i) * 0.8) * ANG(0, 0, rng:NextNumber(-0.12, 0.12)), pale, M.Marble)
			hard(at * CF(i * 6, 0, 0.6), 3.6)
		end
		detail(V(3, 3, 0.4), at * CF(0, 6, -2.3) * ANG(0, 0, math.pi / 4), paint, M.SmoothPlastic)
		detail(V(1.6, 1.6, 0.5), at * CF(0, 6, -2.4) * ANG(0, 0, math.pi / 4), el[1]:Lerp(el[2], 0.2), M.Neon)
		detail(V(19.5, 1.6, 6.4), at * CF(0, 0.8, 0.4), stone, M.Marble)
		chips(at * CF(0, 0, 5), 5, 8, 2)
	end
	-- арка: сквозь неё можно пройти, столбы держат пули
	local function arch(at)
		for _, s in { -1, 1 } do
			solid(V(4.6, 18, 4.6), at * CF(s * 8, 9, 0), pale, M.Marble)
			detail(V(6.4, 2, 6.4), at * CF(s * 8, 1, 0), stone, M.Marble)
			detail(V(6, 1.6, 6), at * CF(s * 8, 18, 0), stone, M.Marble)
			detail(V(8.6, 4, 4.4), at * CF(s * 5.2, 21, 0) * ANG(0, 0, -s * 0.5), pale, M.Marble)
			hard(at * CF(s * 8, 0, 0), 3.6)
		end
		detail(V(5, 5.4, 5.2), at * CF(0, 23.4, 0), stone, M.Marble)
		detail(V(2.2, 2.2, 0.6), at * CF(0, 23.4, -2.7) * ANG(0, 0, math.pi / 4), el[1]:Lerp(el[2], 0.2), M.Neon)
		detail(V(0.4, 6, 0.4), at * CF(0, 18, 0), mix, M.Metal)
		detail(V(3, 3, 3), at * CF(0, 14, 0), el[1]:Lerp(el[2], 0.15), M.Neon, BALL).Transparency = 0.1
	end
	-- каменный страж на коленях, меч воткнут в пол
	local function guardian(at)
		solid(V(11, 2.6, 11), at * CF(0, 1.3, 0), stone, M.Marble)
		solid(V(6.4, 8, 5), at * CF(0, 7.6, 1) * ANG(-0.12, 0, 0), pale, M.Slate)
		detail(V(9.6, 3, 5.6), at * CF(0, 11.6, 0.8), stone, M.Slate)
		detail(V(3.6, 4, 3.8), at * CF(0, 14.6, 0.2) * ANG(-0.25, 0, 0), pale, M.Slate)
		detail(V(2.6, 0.5, 0.3), at * CF(0, 14.6, -1.8) * ANG(-0.25, 0, 0), el[1]:Lerp(el[2], 0.3), M.Neon)
		detail(V(0.9, 5, 1.4), at * CF(0, 18.2, 1) * ANG(0.3, 0, 0), stone, M.Slate)
		for _, s in { -1, 1 } do
			detail(V(3, 3, 7), at * CF(s * 2.4, 4.2, -1.6), stone, M.Slate)
			detail(V(2.2, 2.2, 6.4), at * CF(s * 2.4, 9.6, -2) * ANG(0, s * 0.45, 0), pale, M.Slate)
		end
		detail(V(1.6, 11, 0.6), at * CF(0, 6.4, -5), mix, M.Metal)
		detail(V(5, 0.9, 1), at * CF(0, 11.4, -5), paint, M.Metal)
		hard(at, 6)
	end
	-- друза кристаллов
	local function druse(at)
		solid(V(7, 3.4, 6), at * CF(0, 1.2, 0) * ANG(0, 0.6, 0.08), dark, M.Slate)
		solid(V(3.4, 13, 3.4), at * CF(0, 6, 0) * ANG(0.08, 0.5, 0.06), el[1]:Lerp(mix, 0.25), M.Glass).Transparency = 0.15
		for k = 1, 6 do
			gem(at * ANG(0, k * 1.05, 0) * CF(0, 1, -2.4), rng:NextNumber(5, 10), -0.42, k)
		end
		chips(at, 3, 6, 1.8)
		hard(at, 4)
	end
	-- клетка на цепи со свода
	local function cage(at, y)
		detail(V(0.5, 90 - y, 0.5), at * CF(0, y + (90 - y) / 2, 0), mix, M.Metal)
		for _, h in { -4, 0, 4 } do
			detail(V(0.8, 8, 8), at * CF(0, y + h - 5, 0) * UPRIGHT, mix, M.Metal, CYL).Transparency = h == 0 and 1 or 0
		end
		for k = 0, 5 do
			detail(V(0.5, 8.4, 0.5), at * CF(0, y - 5, 0) * ANG(0, k / 6 * math.pi * 2, 0) * CF(0, 0, -3.6), mix, M.Metal)
		end
		detail(V(2, 2, 2), at * CF(0, y - 6, 0), el[1]:Lerp(el[2], 0.4), M.Neon, BALL).Transparency = 0.25
	end
	-- Перед помостом пусто на 50 стадов вокруг: там идёт бой с боссом, и среди столбов от его ударов не увернуться (мерил tests/duel.luau).
	-- Ближнее кольцо: рядом с боем волн. Дальнее: столбы, стражи и чаши. У стен: груды, кристаллы, клетки
	for _, s in { -1, 1 } do
		pillar(spot(s * 47, 72), s > 0 and 32 or 13)
		rampart(spot(s * 80, 62, s * 0.3))
		druse(spot(s * 112, 60))
		rampart(spot(s * 146, 66, -s * 0.35))
		for i, q in { { 36, 112 }, { 62, 98 }, { 98, 96 }, { 138, 94 } } do
			local at = spot(s * q[1], q[2])
			if i == 1 then
				bowl(at)
			elseif i == 2 then
				arch(at)
			elseif i == 3 then
				guardian(at)
			else
				pillar(at, s > 0 and 14 or 34)
			end
		end
		bowl(spot(s * 80, 106))
		bowl(spot(s * 120, 92))
		bowl(spot(s * 162, 88))
		druse(spot(s * 48, 128))
		pillar(spot(s * 68, 126), 34)
		pillar(spot(s * 112, 126), s > 0 and 34 or 16)
		arch(spot(s * 152, 122))
		for i, q in { { 50, 74, 34 }, { 90, 76, 40 }, { 128, 74, 32 } } do
			cage(spot(s * q[1], q[2]), q[3] + i)
		end
		for _, deg in { 56, 88, 134 } do -- груды у стен: камни, плиты, кристаллы
			local at = spot(s * deg, 134, 0.4)
			detail(V(9, 4, 7), at * CF(0, 1, 0) * ANG(0.15, 0.3, 0.1), stone, M.Marble)
			detail(V(7, 3, 6), at * CF(2, 3.6, 1) * ANG(-0.2, 1, 0.2), pale, M.Marble)
			chips(at * CF(0, 0, -4), 4, 7, 2.6)
			gem(at * CF(-4, 0.6, -2), 7, 0.2, deg)
			gem(at * CF(-5.6, 0.4, -1), 5, 0.5, deg + 1)
		end
	end
	-- лужи: зал затонувший, вода капает со свода
	for _ = 1, 14 do
		local a, q, r = rng:NextNumber(0, 6.28), rng:NextNumber(20, R - 22), rng:NextNumber(3, 9)
		local p = detail(V(0.12, r * 2, r * 1.6), CF(center + V(math.cos(a) * q, 0.09, math.sin(a) * q)) * ANG(0, a, 0) * ANG(0, 0, math.pi / 2), dark:Lerp(Color3.fromHex("4F7FA8"), 0.4), M.Glass, CYL)
		p.Transparency, p.Reflectance = 0.35, 0.12
	end
	-- ступени и помост: у дальней стены
	local cell = center + Foes.Cell
	for i, r in { 13, 10.5, 8 } do
		detail(V(0.5, r * 2, r * 2), CF(cell + V(0, 0.25 * i - 0.1, 0)) * ANG(0, 0, math.pi / 2), i % 2 == 1 and pale or stone, M.Marble, CYL)
	end
	-- место, где ждёт герой: метка для клиента. Сцену вокруг него (лёд, трон, печь...) строит client/Intro
	local g = Instance.new("Folder")
	g.Name = "Prison"
	local core = detail(V(1, 1, 1), CF(cell + V(0, 0.9, 0)), el[1])
	core.Name, core.Transparency, core.Parent = "Core", 1, g
	g.Parent = f
	f.Parent = workspace.Arenas
	return f, cover
end

-- opts: player, slot, hero, blockHp, worldIdx, maxHp, easy (первый данж), ease (доля урона и здоровья врагов, 1: обычная), send(type, ...), pos(list), finish(win)
function Dungeon.new(opts)
	local self = setmetatable({}, Dungeon)
	self.o = opts
	self.hero = opts.hero
	self.center = Vector3.new(opts.slot * 500, 1400, 4000)
	self.arena, self.cover = buildArena(self.center, opts.hero)
	self.mobs, self.nextId, self.wave = {}, 1, 0
	self.waves = opts.easy and 2 or 3
	self.hp, self.maxHp = opts.maxHp, opts.maxHp
	self.rng = Random.new()
	self.acc, self.wait, self.time = 0, 2, 0
	self.pending = {}
	self.nextCast, self.vel, self.raw, self.spin = 0, Vector3.zero, Vector3.zero, 0
	self.pools = {}
	self.zones = {} -- где и когда ударит: { shapes, at }. Нужны рывку Seer's Will
	self.free = {} -- порча -> до какого времени её нельзя повесить снова
	return self
end

function Dungeon:entry()
	return CFrame.lookAt(self.center + Vector3.new(0, 4, 40), self.center + Vector3.new(0, 4, 0))
end

-- intro: столько секунд босс появляется (клиент играет сцену)
function Dungeon:spawnMob(kind, pos, hp, dmg, speed, scale, elite, intro)
	local m = {
		id = self.nextId, kind = kind, pos = pos, hp = hp, max = hp, dmg = dmg, speed = speed, scale = scale, elite = elite,
		cd = 1 + self.rng:NextNumber(), dir = Vector3.new(0, 0, 1), alive = true, turn = 1,
	}
	self.nextId += 1
	self.mobs[m.id] = m
	self.o.send("dSpawn", { id = m.id, kind = kind, pos = pos, hp = hp, max = hp, scale = scale, elite = elite, intro = intro })
	return m
end

-- моб из Foes.List. k: доля обычного здоровья
function Dungeon:spawnFoe(kind, pos, elite, k)
	local f, e = Foes.List[kind], elite and Foes.Elite
	local ease = self.o.ease or 1
	local tough = (1 + 0.35 * (self.o.worldIdx - 1)) * ease
	pos = self:clear(pos, (f.scale or 1) * 1.3)
	local m = self:spawnMob(kind, pos, self.o.blockHp * ease * f.hp * (k or 1) * (e and e.hp or 1), f.dmg * tough * (e and e.dmg or 1) * (self.o.easy and 0.6 or 1),
		f.speed, (f.scale or 1) * (e and e.scale or 1), elite)
	m.foe, m.look = f, m.dir
	m.orbit = self.rng:NextNumber() < 0.5 and -1 or 1
	m.cd = 1.1 + self.rng:NextNumber() * 1.6
	m.healCd = f.healCd
	return m
end

function Dungeon:nextWave()
	self.wave += 1
	local rank = self.hero.rarity
	local ease = self.o.ease or 1
	local b = self.o.blockHp * ease
	local w = self.o.worldIdx
	local easy = self.o.easy
	local tough = (1 + 0.35 * (w - 1)) * ease
	local boss = self.wave > self.waves
	self.hp = math.min(self.maxHp, self.hp + self.maxHp * (self.wave == 1 and 1 or easy and 0.4 or Foes.Rest))
	self.o.send("dWave", { wave = self.wave, waves = self.waves, boss = boss, hp = self.hp, max = self.maxHp })
	if boss then
		local B = Foes.Boss
		local hp = b * (easy and B.easyHp or B.hp) * (1 + B.hpRank * (rank - 1))
		local at, len = self.center + Foes.IntroAt, Foes.Intro[self.hero.id] or Foes.IntroAny
		self.intro = self.time + len
		self:stepBack(at)
		self.boss = self:spawnMob("boss", at, hp, (easy and B.easyDmg or B.dmg + rank * B.dmgRank) * tough, (easy and B.easySpeed or B.speed + rank * B.perRank), Foes.bossScale(rank), nil, len)
		self.boss.cd, self.boss.dashCd, self.boss.flurryCd = 1.8, 2.5, 3
		self.boss.phase, self.boss.orbit = 1, 1
	else
		local list = Foes.wave(self.wave, rank, w, easy, self.rng)
		for i, q in list do
			local a = i / #list * math.pi * 2 + self.rng:NextNumber()
			-- зал огромный: волна выходит вокруг игрока, а не посреди пустого пола
			self:spawnFoe(q.kind, self:clampTo(self:middle() + Vector3.new(math.cos(a) * 30, 0, math.sin(a) * 26 - 8), 8), q.elite, easy and 0.7 or 1)
		end
	end
end

-- ПОЯВЛЕНИЕ БОССА: идёт ли оно ещё
function Dungeon:entering()
	return self.intro ~= nil and self.time < self.intro
end
-- клиент нажал SKIP. Этим можно только раньше начать бой, а полсекунды защиты остаются
function Dungeon:skipIntro()
	if self:entering() then
		self.intro = math.min(self.intro, self.time + 0.5)
	end
end
-- игрок стоит там, куда выйдет босс: отступает к середине зала, лицом к нему
function Dungeon:stepBack(at)
	local root = self:root()
	if not root then
		return
	end
	local d = flat(root.Position - at)
	if d.Magnitude < Foes.IntroFar then
		local p = at + V3(math.clamp(d.X, -8, 8), 0, Foes.IntroFar)
		root.CFrame = CFrame.lookAt(V3(p.X, root.Position.Y, p.Z), V3(at.X, root.Position.Y, at.Z))
		self.was = nil
	end
end

-- вокруг чего идёт бой: игрок, а пока его нет, середина зала
function Dungeon:middle()
	local root = self:root()
	return root and self:clampTo(V3(root.Position.X, self.center.Y, root.Position.Z), 30) or self.center
end

function Dungeon:root()
	local ch = self.o.player.Character
	return ch and ch:FindFirstChild("HumanoidRootPart")
end

-- вернёт true, если удар и правда прошёл
-- soft: яд и лужа под ногами, от них не увернуться
function Dungeon:hurtPlayer(dmg, soft)
	if self.done or self.hp <= 0 or os.clock() < (self.safeUntil or 0) or self:entering() then
		return
	end
	if self.o.guard and self.o.guard(soft) then
		return -- удар прошёл мимо: именная реликвия Selka или Seer's Will
	end
	dmg *= self.o.armor and self.o.armor() or 1
	if self.o.braced and self.o.braced() then
		dmg *= Balance.CastGuard
	end
	self.hp = math.max(0, self.hp - dmg)
	self.o.send("dHp", self.hp, self.maxHp, dmg)
	if self.hp <= 0 then
		return self:finish(false)
	end
	-- именная реликвия Bramble: семечко проросло
	local heal = self.o.mend and self.o.mend(self.hp / self.maxHp) or 0
	if heal > 0 then
		self.hp = math.min(self.maxHp, self.hp + self.maxHp * heal)
		self.o.send("dHp", self.hp, self.maxHp)
	end
	return true
end

-- вылечить на долю здоровья
function Dungeon:heal(part)
	if not self.done and self.hp > 0 then
		self.hp = math.min(self.maxHp, self.hp + self.maxHp * part)
		self.o.send("dHp", self.hp, self.maxHp)
	end
end

-- порча солдата m на игрока: числа в Foes.Curse
function Dungeon:curse(kind, m)
	local c = Foes.Curse[kind]
	if not c or self.done or self.time < (self.free[kind] or 0) or kind == "stun" and self.o.braced and self.o.braced() then
		return
	end
	if c.rest then
		self.free[kind] = self.time + c.time + c.rest
	end
	if kind == "poison" then
		-- яд не складывается: остаётся самый сильный, время отсчитывается заново
		local q = self.venom
		self.venom = { till = self.time + c.time, tick = q and q.tick or c.tick, dmg = math.max(q and q.dmg or 0, m.dmg * c.dmg) }
	elseif kind == "chain" then
		self.chained = self.time + c.time
	end
	if self.o.curse then
		self.o.curse(kind, c.time)
	end
	self.o.send("dCurse", kind, c.time)
end

-- щит щитоносца: удар спереди почти не проходит, пока он не замахнулся
function Dungeon:blocked(m)
	local f = m.foe
	local root = f and f.block and not (m.busy and self.time < m.busy) and self:root()
	local d = root and flat(root.Position - m.pos)
	return d and d.Magnitude > 0.1 and m.look:Dot(d.Unit) > math.cos(math.rad(f.arc)) and f.block or nil
end

function Dungeon:hurtMob(m, dmg)
	if not m.alive or self.done or m == self.boss and self:entering() then
		return
	end
	local crit = self.rng:NextNumber() < 0.1
	if crit then
		dmg *= 2
	end
	local block = self:blocked(m)
	dmg *= (block or 1) * (m == self.boss and self.o.versus and self.o.versus() or 1)
	m.hp -= dmg
	self.o.send("dHit", m.id, dmg, math.max(0, m.hp), crit, nil, block and true or nil)
	if m.hp <= 0 then
		m.alive = false
		self.mobs[m.id] = nil
		if m == self.boss then
			return self:finish(true)
		end
		if m.kind == "gunner" then
			-- бочонок за спиной: взрывается там, где мортирщик упал
			local f = m.foe
			self:foeCast(m, "last", { { a = m.pos, r = f.lastR } }, f.last, m.dmg, { dead = true })
		end
		if not self.boss and next(self.mobs) == nil then
			self.wait = 1.8
		end
	elseif m == self.boss then
		local list = self.o.easy and Foes.Boss.easyPhases or Foes.Boss.phases
		local phase = 1
		for i, k in list do
			phase = m.hp / m.max <= k and i + 1 or phase
		end
		if phase > m.phase then
			m.phase = phase
			m.roar = true -- закричит, как только закончит удар
		end
	end
end

-- обычный удар игрока: все рядом
function Dungeon:melee(dmg)
	local root = self:root()
	if not root then
		return
	end
	for _, m in table.clone(self.mobs) do
		if flat(m.pos - root.Position).Magnitude < 9 + m.scale * 2 then
			self:hurtMob(m, dmg)
		end
	end
end


-- stun: столько секунд обычные мобы после удара стоят (босса не держит)
function Dungeon:skill(shapes, dmg, tally, stun)
	for _, m in table.clone(self.mobs) do
		local d = SkillShapes.hits(shapes, m.pos, 1.5 * m.scale, true) and SkillShapes.capped(tally, m.id, dmg) or 0
		if d > 0 then
			self:hurtMob(m, d)
			if stun and m ~= self.boss then
				m.busy = math.max(m.busy or 0, self.time + stun)
			end
		end
		local to = m.alive and SkillShapes.pull(shapes, m, self.boss)
		if to then
			m.pos = to
		end
		local hold = m.alive and SkillShapes.pin(shapes, m, self.boss)
		if hold then
			-- вжало в пол: не идёт и не бьёт. Начатый удар и рывок сорваны
			m.pinned = self.time + hold
			m.busy, m.glide = math.max(m.busy or 0, m.pinned), nil
		end
	end
end

-- все мобы и босс замирают на t секунд (King's Will), начатые удары сорваны. Возвращает, кого задело, или nil, если бить пока некого
function Dungeon:freeze(t)
	if self.done or self.wait or self:entering() or next(self.mobs) == nil then
		return nil
	end
	local ids = {}
	for id, m in self.mobs do
		m.pinned = math.max(m.pinned or 0, self.time + t)
		m.busy, m.glide = math.max(m.busy or 0, m.pinned), nil
		if m == self.boss then
			-- долгий удар босса мог бы продолжиться после паузы: он отменён целиком
			m.busy = m.pinned
			m.cd = math.min(math.max(m.cd or 0, 0.6), 1.5)
		end
		m.stuns = (m.stuns or 0) + 1
		table.insert(ids, id)
	end
	return ids
end

-- Seer's Will: куда уйти рывком. Лужи под ногами тоже обходим
function Dungeon:refuge(cf)
	self.was = nil -- рывок не считаем скоростью игрока: босс целится с упреждением
	local zones = table.clone(self.zones)
	for _, q in self.pools do
		table.insert(zones, { shapes = { { a = q.a, r = q.r } }, at = self.time })
	end
	return Refuge.find(zones, self.time, cf, function(p)
		return self:clear(self:clampTo(p, 6), 1.5)
	end, self.mobs, self.rng:NextNumber() < 0.5)
end

function Dungeon:later(t, fn)
	table.insert(self.pending, { at = self.time + t, fn = fn })
end

-- удар моба или босса: красные зоны, потом урон. o: dead (бьёт, даже если хозяин уже мёртв), hit (что ещё сделать). Попал солдат: на игроке его порча
function Dungeon:foeCast(m, kind, shapes, delay, dmg, o)
	o = o or {}
	self.o.send("dFoe", m.id, kind, shapes, delay, o.n)
	local stuns = m.stuns
	for _, one in SkillShapes.strikes(shapes) do
		table.insert(self.zones, { shapes = one.shapes, at = self.time + delay + one.t })
		self:later(delay + one.t, function()
			local root = self:root()
			if (m.alive or o.dead) and m.stuns == stuns and self.time >= (m.pinned or 0) and root and SkillShapes.hits(one.shapes, root.Position, 0.5, true) then
				local landed = self:hurtPlayer(dmg * one.m)
				if landed and m.foe then
					self:curse(m.foe.curse, m)
				end
				if o.hit then
					o.hit()
				end
			end
		end)
	end
end

-- едет из a в b за time секунд, начиная через wait
function Dungeon:glide(m, to, wait, time)
	self:later(wait, function()
		if m.alive and self.time >= (m.pinned or 0) then
			m.glide = { a = m.pos, b = to, at = self.time, time = time }
		end
	end)
end

local SKILL = {}
-- бомба летит туда, где игрок будет. У элиты три, по очереди
function SKILL.gunner(self, m, f, target)
	local n = m.elite and Foes.Elite.n.gunner or 1
	local side = Vector3.new(-m.dir.Z, 0, m.dir.X)
	local shapes = {}
	for i = 1, n do
		local k = i == 1 and 0 or i % 2 == 0 and 1 or -1
		shapes[i] = { a = self:clampTo(target + side * k * 9), r = f.r, t = (i - 1) * 0.22 }
	end
	self:foeCast(m, "gunner", shapes, f.wind, m.dmg)
	return f.wind + (n - 1) * 0.22 + 0.3
end
-- веер пуль, укрытие их держит. У элиты шире, и через полсекунды второй залп в промежутки
function SKILL.rifle(self, m, f, target)
	local n = m.elite and Foes.Elite.n.rifle or f.n
	local d = flat(target - m.pos)
	d = d.Magnitude > 0.1 and d.Unit or m.dir
	local shapes = {}
	local function fan(count, t)
		for i = 1, count do
			local dir = CFrame.Angles(0, (i - (count + 1) / 2) * f.gap, 0) * d
			table.insert(shapes, { a = m.pos + dir * 2, b = self:cut(m.pos + dir * 2, m.pos + dir * f.len), r = f.r, t = t })
		end
	end
	fan(n, 0)
	if m.elite then
		fan(n - 1, 0.5)
	end
	self:foeCast(m, "rifle", shapes, f.wind, m.dmg)
	return f.wind + (m.elite and 0.8 or 0.35)
end
-- пролетает насквозь и дальше, потом секунду качается. Элита сразу разворачивается и летит ещё раз
function SKILL.saber(self, m, f, target, again)
	local from = m.pos
	local d = flat(target - from)
	local dir = d.Magnitude > 0.1 and d.Unit or m.dir
	local to = self:cut(from, self:clampTo(from + dir * math.min(d.Magnitude + f.over, 34)), m.scale) -- врезался в укрытие и стоит
	local shapes = {}
	for i = 1, 3 do
		shapes[i] = { a = from:Lerp(to, (i - 1) / 3), b = from:Lerp(to, i / 3), r = f.r, t = (i - 1) * f.go / 3 }
	end
	local wind = again and f.wind * 0.8 or f.wind
	self:foeCast(m, "saber", shapes, wind, m.dmg)
	self:glide(m, to, wind, f.go)
	if m.elite and not again then
		self:later(wind + f.go + 0.15, function()
			local root = self:root()
			if m.alive and root then
				m.busy = self.time + SKILL.saber(self, m, f, self:ahead(root.Position, 0.3), true)
			end
		end)
	end
	return wind + f.go + f.tired
end
-- удар якорем: круг, потом кольцо вокруг него. Можно выбежать наружу или шагнуть внутрь после первого
function SKILL.bulwark(self, m, f)
	self:foeCast(m, "bulwark", { { a = m.pos, r = f.r, t = 0 }, { a = m.pos, r = f.ring, inner = f.r, t = f.ringT, m = 0.7 } }, f.wind, m.dmg)
	return f.wind + f.ringT + 0.5
end
-- лужа зелья: тормозит и жжёт, пока стоишь в ней, и травит: яд жжёт и после
function SKILL.surgeon(self, m, f, target)
	local n = m.elite and Foes.Elite.n.surgeon or 1
	local shapes = {}
	for i = 1, n do
		local a = i / n * math.pi * 2 + self.rng:NextNumber()
		-- первая лужа под ногами, остальные рядом
		shapes[i] = { a = self:clampTo(target + (i > 1 and Vector3.new(math.cos(a), 0, math.sin(a)) * 9 or Vector3.zero)), r = f.r, t = 0 }
	end
	self:foeCast(m, "surgeon", shapes, f.wind, m.dmg)
	self:puddles(m, f, shapes)
	return f.wind + 0.4
end
-- на месте каждого круга остаётся лужа. t у круга: насколько позже первого он ударит
function Dungeon:puddles(m, f, shapes)
	for _, s in shapes do
		local stuns = m.stuns
		self:later(f.wind + (s.t or 0), function()
			if m.alive and m.stuns == stuns then
				table.insert(self.pools, { a = s.a, r = s.r, till = self.time + f.life, tick = 0, dmg = m.dmg, foe = f, by = m })
			end
		end)
	end
end

-- ПУСТЫЕ (мир 2). Ухмыляющийся: один широкий луч, у элиты следом ещё два по бокам
function SKILL.grinner(self, m, f, target)
	local d = flat(target - m.pos)
	d = d.Magnitude > 0.1 and d.Unit or m.dir
	local shapes = {}
	for i = 1, m.elite and Foes.Elite.n.grinner or 1 do
		local dir = CFrame.Angles(0, ({ 0, 0.42, -0.42 })[i], 0) * d
		shapes[i] = { a = m.pos + dir * 2, b = self:cut(m.pos + dir * 2, m.pos + dir * f.len), r = f.r, t = i == 1 and 0 or 0.55 }
	end
	self:foeCast(m, "grinner", shapes, f.wind, m.dmg)
	return f.wind + (m.elite and 1.25 or 0.75)
end
-- шакал: зигзаг через игрока. Сначала мимо сбоку, потом поперёк через него, потом насквозь
function SKILL.jackal(self, m, f, target)
	local d = flat(target - m.pos)
	d = d.Magnitude > 0.1 and d.Unit or m.dir
	local side = Vector3.new(-d.Z, 0, d.X) * (self.rng:NextNumber() < 0.5 and 1 or -1)
	local shapes, from = {}, m.pos
	for i = 1, m.elite and Foes.Elite.n.jackal or f.n do
		local way = i % 2 == 1 and 1 or -1
		-- точки по обе стороны игрока: каждая следующая чуть дальше за ним
		local to = target + side * way * f.side + d * (i * 3.5 - 6)
		to = self:clear(self:cut(from, self:clampTo(to), m.scale), m.scale)
		shapes[i] = { a = from, b = to, r = f.r, t = (i - 1) * f.step }
		self:glide(m, to, f.wind + (i - 1) * f.step, f.go)
		from = to
	end
	self:foeCast(m, "jackal", shapes, f.wind, m.dmg)
	return f.wind + #shapes * f.step + f.tired
end
-- утроба: прыгнул и упал брюхом, потом кольцо. Элита отскакивает и падает ещё раз
function SKILL.maw(self, m, f, target, again)
	local d = flat(target - m.pos)
	local to = self:clear(self:clampTo(m.pos + (d.Magnitude > 0.1 and d.Unit or m.dir) * math.min(d.Magnitude, f.reach + 4), 8), m.scale * 1.3)
	self:foeCast(m, "maw", { { a = to, r = f.r, t = 0 }, { a = to, r = f.ring, inner = f.r, t = f.ringT, m = 0.7 } }, f.wind, m.dmg)
	self:glide(m, to, f.wind - f.go, f.go)
	if m.elite and not again then
		self:later(f.wind + f.ringT + 0.2, function()
			local root = self:root()
			if m.alive and root and self.time >= (m.pinned or 0) then
				m.busy = self.time + SKILL.maw(self, m, f, self:ahead(root.Position, f.wind * self:lead()), true)
			end
		end)
	end
	return f.wind + f.ringT + 0.7
end
-- долгорукий: ладони растут из пола одна за другой, каждая там, где игрок будет к её времени
function SKILL.longarm(self, m, f, target)
	local n = m.elite and Foes.Elite.n.longarm or f.n
	local stuns = m.stuns
	self:foeCast(m, "longarm", { { a = self:clampTo(target), r = f.r } }, f.wind, m.dmg, { n = 1 })
	for i = 2, n do
		self:later((i - 1) * f.step, function()
			local root = self:root()
			if m.alive and m.stuns == stuns and self.time >= (m.pinned or 0) and root then
				self:foeCast(m, "longarm", { { a = self:ahead(root.Position, f.wind * self:lead()), r = f.r } }, f.wind, m.dmg, { n = i })
			end
		end)
	end
	return f.wind + (n - 1) * f.step + 0.7
end
-- плакальщик: первая слеза под ноги, остальные вокруг. Каждая оставляет лужу
function SKILL.weeper(self, m, f, target)
	local n = m.elite and Foes.Elite.n.weeper or f.n
	local turn, shapes = self.rng:NextNumber() * 6.28, {}
	for i = 1, n do
		local a = turn + i / (n - 1) * math.pi * 2
		shapes[i] = { a = self:clampTo(target + (i > 1 and Vector3.new(math.cos(a), 0, math.sin(a)) * 10 or Vector3.zero)), r = f.r, t = (i - 1) * f.step }
	end
	self:foeCast(m, "weeper", shapes, f.wind, m.dmg)
	self:puddles(m, f, shapes)
	return f.wind + n * f.step + 0.4
end

-- точка внутри арены
function Dungeon:clampTo(p, pad)
	local r = flat(p - self.center)
	local far = ARENA / 2 - (pad or 4)
	return self.center + (r.Magnitude > far and r.Unit * far or r)
end
-- УКРЫТИЯ. Выталкивает точку из всего твёрдого в зале. r: толщина того, кто там стоит
function Dungeon:clear(p, r)
	for _ = 1, 2 do -- вытолкнуло из одного в соседнее: ещё раз
		for _, q in self.cover do
			local d = flat(p - q.a)
			local want = q.r + (r or 1)
			if d.Magnitude < want then
				p = Vector3.new(q.a.X, p.Y, q.a.Z) + (d.Magnitude > 0.05 and d.Unit or Vector3.new(0, 0, 1)) * want
			end
		end
	end
	return p
end
-- прямая из a в b до первого укрытия: где кончится. r: толщина того, кто летит
function Dungeon:cut(a, b, r)
	local d = flat(b - a)
	local len = d.Magnitude
	if len < 0.1 then
		return b
	end
	local u, best = d.Unit, len
	for _, q in self.cover do
		local to = flat(q.a - a)
		local along, R = to:Dot(u), q.r + (r or 0)
		local side = (to - u * along).Magnitude
		-- тот, кто сам стоит вплотную к укрытию, стреляет мимо него
		if along > 0 and side < R and to.Magnitude > R then
			best = math.min(best, along - math.sqrt(R * R - side * side))
		end
	end
	return best < len and a + u * math.max(0, best) or b
end

-- какую долю замаха учесть: каждый раз другую, иначе хватает бегать по кругу и ни один удар не попадёт
function Dungeon:lead()
	return self.rng:NextNumber(Foes.Lead[1], Foes.Lead[2])
end
-- где игрок будет через t секунд, если продолжит так же. spin: бежит по дуге, и точка тоже ложится на дугу
function Dungeon:ahead(target, t)
	local v = self.vel
	for _ = 1, 4 do
		v = CFrame.Angles(0, self.spin * t / 4, 0) * v
		target += v * t / 4
	end
	return self:clampTo(target, 2)
end

-- какой скилл у босса следующий и его кости. Кости одни и те же и в прогнозе Seer's Will, и в самом ударе
function Dungeon:bossNext(m)
	m.seed = m.seed or self.rng:NextInteger(1, 1e6)
	return m.turn % Heroes.fight(self.hero) + 1, m.seed
end
-- фигуры скилла sk. target: где игрок сейчас
function Dungeon:bossShapes(m, sk, target, seed)
	local rush = Foes.Boss.rush[m.phase]
	local rng = Random.new(seed)
	local lead = rng:NextNumber(Foes.Lead[1], Foes.Lead[2])
	target = self.o.easy and target or self:ahead(target, SkillShapes.bossDelay(sk.kind) * rush * lead)
	local radius = math.clamp(sk.radius, 9, 16)
	local from = Vector3.new(m.pos.X, self.center.Y, m.pos.Z)
	local to = Vector3.new(target.X, self.center.Y, target.Z)
	local shapes = SkillShapes.make(sk.kind, radius, from, to, rng, nil, sk)
	if sk.kind == "cannon" then
		shapes = { SkillShapes.make("cannon", 5.5, from, to, rng, 60)[1] }
	elseif sk.kind == "fang" then
		-- пролетает сквозь место, где стоял игрок, крест раскрывается за спиной босса: уходить вбок
		shapes = SkillShapes.make("fang", 4.5, from, to, rng, 44, { dive = 0.4, finR = 9 })
	elseif sk.kind == "comet" then
		-- босс падает с неба туда, где стоял игрок: сначала узкий удар, через миг взрывается широкий круг
		shapes = SkillShapes.make("comet", 5, from, to, rng, 60, { bore = 4, finM = 0.5, finR = 9.5 })
	elseif sk.kind == "wyrm" then
		-- смерч встаёт у игрока. Ветер режет слабо, дракон падает позже: время выбежать есть. Игрока не тянет
		shapes = SkillShapes.make("wyrm", 10, from, to, rng, 60, { n = 6, lastM = 4, bloom = 1.15 })
	elseif sk.kind == "nine" then
		-- звезда из восьми разрезов у игрока, между ними можно встать. Девятый идёт от босса сквозь её середину
		shapes = SkillShapes.make("nine", 13, from, to, rng, 60, { cut = 2.2, finR = 6, lastM = 5 })
	elseif sk.kind == "lunge" then
		shapes = SkillShapes.make("lunge", 5, from, to, rng, 36)
	elseif sk.kind == "spikes" then
		shapes = SkillShapes.make("spikes", 11, from, to, rng)
	elseif sk.kind == "wail" then
		-- первая волна у ног босса, дальние приходят позже: от них можно отбежать
		shapes = SkillShapes.make("wail", 20, from, to, rng, nil, sk.waves)
	elseif sk.kind == "bubbles" then
		-- у босса пузыри летят насквозь: красная зона = полоса каждого пузыря
		shapes = SkillShapes.make("bubbles", 2.2, from, to, rng, 44, { n = 12 })
		for _, s in shapes do
			s.a, s.b = s.from, s.a
		end
	elseif sk.kind == "cloud" then
		shapes = SkillShapes.make("cloud", 13, from, to, rng, 60, { n = 8, bolt = 3.4, aim = 3 }, { to, to, to })
	elseif sk.kind == "skyfall" then
		shapes = SkillShapes.make("skyfall", 20, from, to, rng, nil, { n = 12, drop = 0.28 })
	elseif sk.kind == "seedling" then
		-- семя падает у игрока, растение бьёт вокруг, корни расходятся: от каждой красной зоны можно отойти
		shapes = SkillShapes.make("seedling", 3.2, from, to, rng, 60, { n = 6, root = 14, roots = 8 })
	elseif sk.kind == "harbor" then
		-- ядро шире, чем у героя, взрыв в конце линии
		shapes = SkillShapes.make("harbor", 4.5, from, to, rng, 70, { boom = 11, boomM = 4 })
	elseif sk.kind == "pips" then
		-- у босса меньше семян, но крупнее: каждую зону видно отдельно
		shapes = SkillShapes.make("pips", 3, from, to, rng, nil, { n = 12, spread = 9, last = 6, lastM = 3 })
	elseif sk.kind == "bonfire" then
		-- босс прыгает к игроку, пятка в землю. Пожар намного меньше арены: из него можно выйти
		shapes = SkillShapes.make("bonfire", 7, from, to, rng, 40, { ticks = 8, burn = 1.2, slamM = 4, ringM = 2 })
	elseif sk.kind == "cyclone" then
		-- торнадо вокруг босса. Игрока не тянет: от края можно отойти
		shapes = SkillShapes.make("cyclone", 11, from + Vector3.new(0, 2.5, 0), to, rng, nil, { n = 8, bloom = 1.4, lastM = 3 })
	elseif sk.kind == "suns" then
		-- три фаербола крупнее, чем у героя. Место падения видно заранее
		shapes = SkillShapes.make("suns", 6, from, to, rng, 60, { big = 9, side = 9, lastM = 2, emberM = 0.6 })
	elseif sk.kind == "slag" then
		-- лужи занимают малую часть арены: между ними и вокруг можно пройти
		shapes = SkillShapes.make("slag", 6.5, from, to, rng, 60, { pools = 5, pool = 3.4, ticks = 6, boomM = 4 })
	elseif sk.kind == "crawl" then
		-- босс-лужа ползёт по прямой через место, где стоит игрок: уходить вбок
		shapes = SkillShapes.make("crawl", 5, from + Vector3.new(0, 2.5, 0), to, rng, 46, { n = 10, rise = 1.8, lastM = 4 })
	elseif sk.kind == "rain" then
		shapes = SkillShapes.make("rain", 4.5, from, to, rng, nil, { n = 12, spread = 15, last = 7.5, lastM = 2.5, ticks = 3, pool = 3 })
	elseif sk.kind == "forge" then
		-- самый долгий красный круг: из него можно успеть выбежать
		shapes = SkillShapes.make("forge", 14, from, to, rng, 60, { slamM = 5, ringM = 2, pools = 6, pool = 4, ticks = 5 })
	elseif sk.kind == "needles" then
		-- иглы крупнее, но их меньше: каждую зону видно отдельно
		shapes = SkillShapes.make("needles", 7, from, to, rng, 60, { n = 10, needle = 3.4, slamM = 4, lastM = 3 })
	elseif sk.kind == "shoal" then
		-- круг у игрока, туда же прилетит глыба. Игрока не тянет
		shapes = SkillShapes.make("shoal", 7, from, to, rng, 60, { boom = 10, boomM = 3 })
	elseif sk.kind == "leaden" then
		-- небо трижды давит туда, где стоял игрок. Самого игрока не прижимает: после первого удара можно уйти от сильного
		shapes = SkillShapes.make("leaden", 11, from, to, rng, 60, { lastM = 2 })
	elseif sk.kind == "moonfall" then
		-- шаги бьют вокруг босса, луна летит в место, где стоял игрок: время выбежать есть
		shapes = SkillShapes.make("moonfall", 15, from + Vector3.new(0, 2.5, 0), to, rng, 60, { step = 7, stepUp = 3, cutM = 3, moonM = 7, ringM = 2, cut = 44 })
	elseif sk.kind == "seismic" then
		-- сфера летит через место, где стоял игрок, там и лопается: уходить вбок. Волны у босса только видно: от трёх колец во всю арену не увернуться
		shapes = SkillShapes.make("seismic", 4.5, from + Vector3.new(0, 2.5, 0), to, rng, 60, { punch = 7, boom = 11, firstM = 4, boomM = 7, waves = false })
	elseif sk.kind == "splitter" then
		-- трещина через всю арену туда, где стоял игрок: уходить вбок, обвал чуть позже
		shapes = SkillShapes.make("splitter", 4, from + Vector3.new(0, 2.5, 0), to, rng, 60, { far = 70, wide = 9, punch = 7, hitM = 4, fallM = 5, whole = true })
	elseif sk.kind == "maelstrom" then
		-- торнадо стоит вокруг босса. Игрока не тянет: от края можно отойти
		shapes = SkillShapes.make("maelstrom", 11, from + Vector3.new(0, 2.5, 0), to, rng, nil, { n = 12, bloom = 1.4, lastM = 3 })
	elseif sk.kind == "tremor" then
		-- долго заносит ногу: красные круги видно заранее, успеваешь выбежать до первого удара
		shapes = SkillShapes.make("tremor", 12, from + Vector3.new(0, 2.5, 0), to, rng, nil, { wide = 1.5, lastM = 2 })
	elseif sk.kind == "tsunami" then
		-- волны идут по полосе через место, где стоял игрок: уходить вперёд или назад, время есть
		shapes = SkillShapes.make("tsunami", 13, from + Vector3.new(0, 2.5, 0), to, rng, 60, { side = 24, n = 4, punchM = 2, crashM = 7 })
	elseif sk.kind == "beam" then
		-- луч босса бьёт через всю арену
		local d = flat(to - from)
		d = d.Magnitude > 0.1 and d.Unit or Vector3.new(0, 0, 1)
		shapes = { { a = from, b = from + d * 80, r = math.min(radius * 0.5, 7) } }
	end
	return shapes
end

-- ПРЕДВИДЕНИЕ (Seer's Will): что босс сделает следующим, где ударит и через сколько секунд начнёт
function Dungeon:foresee(m, target, step)
	self.seerIn = (self.seerIn or 0) - step
	local left = math.max(m.cd, (m.busy or 0) - self.time, 0)
	if self.seerIn > 0 or m.roar or left > Balance.Wills.seer.look or not self.o.seer or not self.o.seer() then
		return
	end
	self.seerIn = 0.2
	local turn, seed = self:bossNext(m)
	local sk = self.hero.skills[turn]
	local delay = self:bossDelay(m, sk)
	local zones = {}
	for _, one in SkillShapes.strikes(self:bossShapes(m, sk, target, seed)) do
		table.insert(zones, { shapes = one.shapes, t = delay + one.t })
	end
	self.o.send("foresee", { id = m.id, n = seed, name = sk.name, left = left, zones = zones })
end
-- злой босс замахивается быстрее, но не короче самой анимации
function Dungeon:bossDelay(m, sk)
	return math.max(SkillShapes.bossWind(sk.kind) + 0.05, SkillShapes.bossDelay(sk.kind) * (self.o.easy and 1 or Foes.Boss.rush[m.phase]))
end

function Dungeon:bossCast(m, target)
	local seed
	m.turn, seed = self:bossNext(m)
	m.seed = nil
	local sk = self.hero.skills[m.turn]
	local shapes = self:bossShapes(m, sk, target, seed)
	local delay = self:bossDelay(m, sk)
	local strikes = SkillShapes.strikes(shapes)
	m.busy = self.time + delay + strikes[#strikes].t + 0.3
	self.o.send("dCast", m.id, shapes, self.hero.element, sk.kind, sk.name, delay, m.turn)
	-- оглушили посреди удара (King's Will): он не доиграет
	local stuns = m.stuns
	local function able()
		return m.alive and m.stuns == stuns
	end
	if sk.kind == "lunge" or sk.kind == "fang" or sk.kind == "bonfire" or sk.kind == "forge" or sk.kind == "comet" then
		-- комета: едет к точке удара, пока падает, а не когда взлетает
		self:later(delay - 0.1 + (sk.kind == "comet" and SkillShapes.CometHit - 0.05 or 0), function()
			local d = flat((shapes[1].b or shapes[1].a) - m.pos)
			if able() and d.Magnitude > 5 then
				m.pos += d.Unit * (d.Magnitude - 5)
			end
		end)
	end
	if sk.kind == "crawl" then
		-- босс сам едет вместе с лужей
		for _, s in shapes do
			if s.b then
				self:later(delay + s.t, function()
					if able() then
						m.pos = Vector3.new(s.b.X, m.pos.Y, s.b.Z)
					end
				end)
			end
		end
	end
	-- скилл из многих мелких ударов (пузыри, семена, капли) раньше почти не ранил: у каждого удара есть нижний порог, а у всего скилла потолок
	local dmg = m.dmg * ({ 1, 1.35, 1.6, 1.9 })[m.turn]
	local left = dmg * Foes.Boss.most
	for _, one in strikes do
		table.insert(self.zones, { shapes = one.shapes, at = self.time + delay + one.t })
		self:later(delay + one.t, function()
			local root = self:root()
			if left > 0 and able() and root and SkillShapes.hits(one.shapes, root.Position, 0.5, true) then
				local d = math.min(left, dmg * math.max(one.m, Foes.Boss.least))
				left -= d
				self:hurtPlayer(d)
			end
		end)
	end
end

-- быстрые удары вблизи: каждый со своей красной зоной, босс шагает вслед
function Dungeon:flurry(m)
	local B = Foes.Boss.flurry
	local rush = Foes.Boss.rush[m.phase]
	local n = B.n + (m.phase == 3 and 1 or 0)
	local gap = B.gap * rush
	local stuns = m.stuns
	for i = 1, n do
		self:later((i - 1) * gap, function()
			local root = self:root()
			if not m.alive or m.stuns ~= stuns or not root then
				return
			end
			local d = flat(self:ahead(root.Position, B.wind * rush * self:lead()) - m.pos)
			local dir = d.Magnitude > 0.1 and d.Unit or m.dir
			if i > 1 and d.Magnitude > Foes.Boss.near then
				m.pos = self:clampTo(m.pos + dir * math.min(B.step, d.Magnitude - Foes.Boss.near))
			end
			self:foeCast(m, "flurry", { { a = m.pos + dir * math.clamp(d.Magnitude, B.at, B.far), r = B.r } }, B.wind * rush, m.dmg * B.dmg, { n = i })
		end)
	end
	return (n - 1) * gap + B.wind * rush + 0.25
end

-- смена фазы: крик, круг вокруг босса, подмога
function Dungeon:bossRoar(m)
	local B = Foes.Boss
	m.roar = nil
	self.o.send("dPhase", m.phase)
	self:foeCast(m, "roar", { { a = m.pos, r = B.roar.r } }, B.roar.wind, m.dmg * B.roar.dmg)
	if not self.o.easy then
		for i, kind in B.adds[m.phase - 1] do
			local side = i == 1 and -1 or 1
			self:spawnFoe(Foes.of(kind, self.o.worldIdx), self:clampTo(self:middle() + Vector3.new(side * 34, 0, -10), 8), false, B.addHp)
		end
	end
	m.cd, m.chain = 0.5, 0
	return B.roar.wind + 0.35
end

-- ход босса: что он делает, если свободен. Вернёт, сколько секунд занят (nil: просто идёт)
function Dungeon:bossTurn(m, target, dist)
	local B = Foes.Boss
	local haste = B.haste[m.phase] * (self.o.easy and 1.5 or 1)
	if m.roar then
		return self:bossRoar(m)
	end
	-- удар вокруг себя издалека никого не достанет: сначала рывок вплотную
	local next = self.hero.skills[m.turn % Heroes.fight(self.hero) + 1].kind
	local around = SkillShapes.Around[next] or next == "crawl"
	if m.cd <= 0 and around and dist > B.dash.around and m.leapt ~= m.turn and not self.o.easy then
		m.leapt = m.turn
		return self:bossDash(m, target, B.dash.close, SkillShapes.bossDelay(self.hero.skills[m.turn % Heroes.fight(self.hero) + 1].kind) * B.dash.cut)
	end
	if m.cd <= 0 then
		m.leapt = nil
		-- серия: сразу следующий скилл, потом передышка
		m.chain = (m.chain or 0) + 1
		local more = m.chain < m.phase and not self.o.easy and self.rng:NextNumber() < B.chain[m.phase]
		self:bossCast(m, target)
		-- отсчёт с конца удара, а не с начала: долгий скилл не съедает передышку
		m.cd = m.busy - self.time + (more and 0.1 or m.chain > 1 and B.rest + 0.5 or math.max(B.rest * 0.6, (B.cd - self.hero.rarity * 0.05) * haste))
		m.chain = more and m.chain or 0
		return m.busy - self.time
	end
	if self.o.easy then
		return nil
	end
	if dist < B.flurry.reach and m.flurryCd <= 0 and m.cd > 0.4 then
		m.flurryCd = B.flurry.cd * haste
		return self:flurry(m)
	end
	if dist > B.dash.from and m.dashCd <= 0 then
		m.dashCd = B.dash.cd * haste
		return self:bossDash(m, target, B.dash.stop)
	end
	return nil
end
-- рывок туда, где игрок окажется к его концу. stop: сколько не доезжает, more: ещё на столько секунд вперёд (перерезает дорогу)
function Dungeon:bossDash(m, target, stop, more)
	local B = Foes.Boss.dash
	local d = flat(self:ahead(target, B.wind + B.go + (more or 0)) - m.pos)
	local to = self:cut(m.pos, self:clampTo(m.pos + (d.Magnitude > stop and d.Unit * (d.Magnitude - stop) or Vector3.zero)), m.scale)
	self.o.send("dFoe", m.id, "dash", { { a = m.pos, b = to, r = 1 } }, B.wind)
	self:glide(m, to, B.wind, B.go)
	return B.wind + B.go + 0.05
end

-- ход моба
function Dungeon:foeTurn(m, target, dist, step)
	local f = m.foe
	if f.heal then
		m.healCd -= step
		if m.healCd <= 0 then
			m.healCd = f.healCd
			local ids = {}
			for _, n in self.mobs do
				if n ~= m and n ~= self.boss and n.hp < n.max and flat(n.pos - m.pos).Magnitude < f.healR then
					n.hp = math.min(n.max, n.hp + n.max * f.heal)
					table.insert(ids, n.id)
					table.insert(ids, n.hp)
				end
			end
			if #ids > 0 then
				self.o.send("dMend", m.id, ids)
			end
		end
	end
	if m.cd > 0 or dist > f.reach or self.time < self.nextCast then
		return nil
	end
	-- не все сразу: иначе от красных зон некуда уйти
	local now = 0
	for _, n in self.mobs do
		now += n.foe and n.busy and n.windTill and self.time < n.windTill and 1 or 0
	end
	if now >= (self.o.easy and Foes.Crowd.easy or Foes.Crowd.max) then
		return nil
	end
	self.nextCast = self.time + Foes.Crowd.gap * (self.o.easy and 2 or 1)
	m.cd = f.cd * (m.elite and Foes.Elite.cd or 1) * (self.o.easy and 1.4 or 1) * (0.85 + self.rng:NextNumber() * 0.4)
	m.windTill = self.time + f.wind
	local busy = SKILL[m.kind](self, m, f, self.o.easy and self:clampTo(target) or self:ahead(target, f.wind * self:lead()))
	m.cd += busy
	return busy
end

-- куда шагает: держит расстояние near..far и ходит по кругу
function Dungeon:walk(m, dist, step)
	local near, far = Foes.Boss.near, Foes.Boss.near + 3
	if m.foe then
		near, far = m.foe.near, m.foe.far
	end
	local side = Vector3.new(-m.dir.Z, 0, m.dir.X) * m.orbit
	local go = dist > far and m.dir or dist < near and m.foe and (side * 0.5 - m.dir) or side * (m.foe and 0.55 or 0.35)
	-- впереди укрытие: обходит его с той стороны, куда и так кружит
	local ahead = m.pos + m.dir * math.min(dist, 9)
	if dist > near and self:cut(m.pos, ahead, m.scale) ~= ahead then
		go = go * 0.4 + side
	end
	m.pos += go * m.speed * step
	if flat(m.pos - self.center).Magnitude > ARENA / 2 - 6 then
		m.orbit = -m.orbit
	end
end

function Dungeon:stepPools(root, step)
	local slow
	for i = #self.pools, 1, -1 do
		local q = self.pools[i]
		if self.time >= q.till then
			table.remove(self.pools, i)
		elseif flat(root.Position - q.a).Magnitude < q.r then
			slow = q.foe.slow
			q.tick -= step
			if q.tick <= 0 then
				q.tick = q.foe.tick
				if self:hurtPlayer(q.dmg * 0.5, true) then
					self:curse(q.foe.curse, q.by)
				end
			end
		end
	end
	local v = self.venom
	if v and self.time >= v.till then
		self.venom = nil
	elseif v and not slow then
		-- в самой луже жжёт она, яд ждёт снаружи
		v.tick -= step
		if v.tick <= 0 then
			v.tick = Foes.Curse.poison.tick
			self:hurtPlayer(v.dmg, true)
		end
	end
	if self.time < (self.chained or 0) then
		slow = math.min(slow or 1, Foes.Curse.chain.k)
	end
	if slow ~= self.slow then
		self.slow = slow
		if self.o.slow then
			self.o.slow(slow)
		end
	end
end

function Dungeon:step(dt)
	self.acc += dt
	if self.acc < TICK or self.done then
		return
	end
	local step = math.min(self.acc, 0.3)
	self.acc = 0
	self.time += step
	for i = #self.pending, 1, -1 do
		local p = self.pending[i]
		if self.time >= p.at then
			table.remove(self.pending, i)
			p.fn()
			if self.done then
				return
			end
		end
	end
	for i = #self.zones, 1, -1 do
		if self.time > self.zones[i].at + 0.3 then
			table.remove(self.zones, i)
		end
	end
	local root = self:root()
	if root then
		-- скорость игрока: по ней мобы и босс целятся с упреждением
		local v = flat(root.Position - (self.was or root.Position)) / step
		v = v.Magnitude < 40 and v or Vector3.zero
		local w = v.Magnitude > 4 and self.raw.Magnitude > 4 and math.atan2(self.raw:Cross(v).Y, self.raw:Dot(v)) / step or 0
		self.spin += (math.clamp(w, -1.5, 1.5) - self.spin) * 0.3
		self.vel, self.raw = self.vel:Lerp(v, 0.6), v
		self.was = root.Position
		self:stepPools(root, step)
		if self.done then
			return
		end
	end
	if self.wait then
		self.wait -= step
		-- у игрока ещё идёт его катсцена: босс ждёт, чтобы его выход было видно
		if self.wait <= 0 and self.wave == self.waves and os.clock() < (self.safeUntil or 0) then
			self.wait = TICK
		end
		if self.wait <= 0 then
			self.wait = nil
			self:nextWave()
		end
		return
	end
	if not root or self:entering() then
		return
	end
	local target = root.Position
	local list = {}
	for _, m in table.clone(self.mobs) do
		local d = flat(target - m.pos)
		local dist = d.Magnitude
		if dist > 0.1 then
			m.dir = d.Unit
		end
		for _, k in { "cd", "dashCd", "flurryCd" } do
			m[k] = m[k] and m[k] - step
		end
		local isBoss = m == self.boss
		if m.look and not m.busy then
			-- щитоносец поворачивается медленно: его можно обойти
			local turn = m.foe.turn and m.foe.turn * step or 9
			local a = math.atan2(m.look:Cross(m.dir).Y, m.look:Dot(m.dir))
			m.look = CFrame.Angles(0, math.clamp(a, -turn, turn), 0) * m.look
		end
		if m.glide then
			local g = m.glide
			local k = math.min(1, (self.time - g.at + step) / g.time)
			m.pos = g.a:Lerp(g.b, k)
			if k >= 1 then
				m.glide = nil
			end
		elseif not m.busy or self.time >= m.busy then
			m.busy = nil
			local busy
			if isBoss then
				busy = self:bossTurn(m, target, dist)
			else
				busy = self:foeTurn(m, target, dist, step)
			end
			if busy then
				m.busy = self.time + busy
			else
				self:walk(m, dist, step)
			end
		end
		if isBoss then
			self:foresee(m, target, step)
		end
		-- мобы не слипаются. Вжатого в пол соседи не сдвигают: он лежит, расходятся они
		for _, n in self.mobs do
			if n ~= m and not m.glide and self.time >= (m.pinned or 0) then
				local gap = flat(m.pos - n.pos)
				local want = (m.scale + n.scale) * 1.7
				if gap.Magnitude < want and gap.Magnitude > 0.01 then
					m.pos += gap.Unit * (want - gap.Magnitude) * 0.4
				end
			end
		end
		m.pos = self:clear(self:clampTo(m.pos), m.scale)
		table.insert(list, m.id)
		table.insert(list, math.floor(m.pos.X * 10) / 10)
		table.insert(list, math.floor(m.pos.Z * 10) / 10)
	end
	if #list > 0 then
		self.o.pos(list)
	end
end

function Dungeon:finish(win)
	if self.done then
		return
	end
	self.done = true
	self.o.finish(win)
end

function Dungeon:destroy()
	self.done = true
	self.arena:Destroy()
end

return Dungeon
