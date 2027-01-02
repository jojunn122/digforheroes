-- Записывает скилл или катсцену героя для рисования: lune run tests/film.luau Герой файл.bin что [от] [до]
-- что: 1..4 (скилл в шахте, камера за спиной игрока), scene (катсцена), model (герой со всех сторон),
-- sheet (восемь видов: стойка, лицо, портрет из меню, бег), jab (удары по блоку, ЛКМ: стоит, потом бежит), life (прыжок, боль, выход, победа). Вместо героя можно назвать модель (ИмяMesh), которой в Heroes ещё нет.
-- gate: входы в данжи по редкостям в вырытой шахте, герой стоит рядом для масштаба. RANKS=1,2,4,5 (какие), EYE=top|side|front|below.
-- ores: все руды в блоках породы, по миру в ряд (WORLDS=1,2). relics: именные реликвии героев, loot: сокровища мировых боссов. Сцены с ICON=1 без породы, для иконок. TOUCH=1: как на телефоне.
-- mine: руды в стенах шахты, как в игре (WORLDS=3, DEEP=20, SEED=4, EYE=down). ui: макет меню (EYE=forge|heroes|evolve|loot|found|down|bars (FACE=👑: мировой босс), LOOT=iron,crown: что есть, иначе обычный экран, SIG=2: уровень именной реликвии).
-- LOOT=crown,coat,anchor: на герое вещи мировых боссов. SHOW=down вместе с life: выбит из боя и поднят
-- fight: настоящий данж этого героя, сервер и клиент вместе. PLAYER=Tazo (кем играем), WAVE=1..4 (4: босс), FOES=rifle,saber+ (кто выйдет, + элита),
-- WALK=1 (игрок бегает по кругу), SKILL=1 (бьёт скиллами), CURSE=stun|poison|soot|chain|disarm (порча на герое, EYE=near: вблизи), HP=0.5 (сколько здоровья у босса), EYE=intro|stage|cell (появление босса его камерой, оно же сбоку, босс ждёт на помосте), ACT=flurry|dash|roar (что он повторяет), EYE=hall|top|foe|boss (иначе камера за спиной игрока).
-- Рисует и собирает видео tools/film.py. Настройки через окружение: SKIN=1 (скин игрока R15), SKIN=6 (R6), NOMESH=1 (запасное тело), PICK=1 (с киркой), TOUCH=1 (телефон), FPS, EYE=side|show|front|close|tight|far (камера),
-- VIEW=1280x720. В отличие от shot.luau тут видны частицы, ленты, свечение, цвет экрана и интерфейс.
local fs, process, serde, roblox = require("@lune/fs"), require("@lune/process"), require("@lune/serde"), require("@lune/roblox")
local badOnce
local E = require("./env")
E.touch = process.env.TOUCH ~= nil
if process.env.SKIN then E.body = process.env.SKIN == "6" and E.r6 or E.r15 end
local HERO, OUT, WHAT = process.args[1], process.args[2], process.args[3]
local T0, T1 = tonumber(process.args[4]), tonumber(process.args[5])
local FPS = tonumber(process.env.FPS or 30)
local game = E.load(process.env.PLACE or "DigForHeroes.rbxl")
local PLAYER = process.env.PLAYER or "Tazo" -- fight: кем играет игрок

local function lum(q) return 0.3 * q.R + 0.59 * q.G + 0.11 * q.B end
-- ЧАСТИЦЫ: своя маленькая имитация
local rng = E.Random.new(5)
local bits, emitters = {}, {}
local function spawnBit(e)
	local p = e.Parent
	if not p then return end
	local cf = p:IsA("Attachment") and p.Parent.CFrame * p.CFrame or p.CFrame
	local s = p:IsA("BasePart") and p.Size or E.env.Vector3.zero
	local sp, life = e.Speed, e.Lifetime
	local dir = rng:NextUnitVector()
	if e.SpreadAngle.X < 100 then
		local a = math.rad(e.SpreadAngle.X)
		dir = (cf * E.CF.Angles(rng:NextNumber(-a, a), 0, rng:NextNumber(-a, a))).UpVector
	end
	local V = E.env.Vector3
	local off = V.new(s.X * rng:NextNumber(-0.5, 0.5), s.Y * rng:NextNumber(-0.5, 0.5), s.Z * rng:NextNumber(-0.5, 0.5))
	local shape, rim = e.Shape.Name, e.ShapeStyle.Name == "Surface"
	if shape == "Disc" or shape == "Cylinder" then
		local a, r = rng:NextNumber(0, 6.2832), rim and 0.5 or 0.5 * math.sqrt(rng:NextNumber())
		off = V.new(math.cos(a) * r * s.X, shape == "Disc" and 0 or off.Y, math.sin(a) * r * s.Z)
		if e.SpreadAngle.X < 100 and shape == "Disc" then dir = (cf * E.CF.Angles(math.rad(e.SpreadAngle.X) * rng:NextNumber(-1, 1), 0, math.rad(e.SpreadAngle.Y) * rng:NextNumber(-1, 1))).UpVector end
	elseif shape == "Sphere" then
		local u = rng:NextUnitVector() * (rim and 0.5 or 0.5 * rng:NextNumber() ^ (1 / 3))
		off = V.new(u.X * s.X, u.Y * s.Y, u.Z * s.Z)
		if u.Magnitude > 0.01 then dir = cf:VectorToWorldSpace(u.Unit) end
	end
	local way = e.ShapeInOut.Name
	if way == "Inward" and shape ~= "Box" then dir = shape == "Sphere" and -dir or off.Magnitude > 0.01 and -cf:VectorToWorldSpace(off.Unit) or dir end
	table.insert(bits, { e = e, sq = e.Size.Keypoints, tq = e.Transparency.Keypoints, cq = e.Color.Keypoints, em = e.LightEmission, soft = e.Texture:find("smoke") and 1 or 0,
		p = (cf * E.CF.new(off)).Position, tex = E.texOf(e.Texture), qq = e.Squash.Keypoints, rot = math.rad(rng:NextNumber(e.Rotation.Min, e.Rotation.Max)), spin = math.rad(rng:NextNumber(e.RotSpeed.Min, e.RotSpeed.Max)),
		face = e.Orientation.Name, z = e.ZOffset, bright = e.Brightness, lock = e.LockedToPart and cf or nil, grid = e.FlipbookLayout.Name, loop = e.FlipbookMode.Name == "Loop" and rng:NextNumber(e.FlipbookFramerate.Min, e.FlipbookFramerate.Max) or nil, phase = e.FlipbookStartRandom and rng:NextInteger(0, 15) or 0,
		v = dir * rng:NextNumber(sp.Min, sp.Max), acc = e.Acceleration, drag = e.Drag, t = 0, life = rng:NextNumber(life.Min, life.Max) })
end
E.emit = function(e, n) for _ = 1, n do spawnBit(e) end end
local function seq(k, t)
	for i = 1, #k - 1 do
		if t <= k[i + 1].Time then
			local a, b = k[i], k[i + 1]
			local u = (t - a.Time) / math.max(1e-4, b.Time - a.Time)
			if typeof(a.Value) == "number" then return a.Value + (b.Value - a.Value) * u end
			return a.Value:Lerp(b.Value, u)
		end
	end
	return k[#k].Value
end

-- номер картинки для film.c: по имени ключа в Shared/Textures (тот же порядок в film.py). nil: у картинки нет номера или она встроенная
do
	local lib = E.req(game.ReplicatedStorage.Shared.Textures).Lib
	local names, byId = {}, {}
	for k in lib do table.insert(names, k) end
	table.sort(names)
	for i, k in names do local n = tostring(lib[k]):match("%d+"); if n then byId[n] = i - 1 end end
	E.texOf = function(id) return byId[tostring(id):match("(%d+)$") or ""] end
end

-- собираем только нужную модель: остальные в кадр не попадут, а времени берут много
do
	local Sh = game.ReplicatedStorage.Shared
	local Kit, List = E.req(Sh.MeshKit), E.req(Sh.Heroes)
	local h = List.ById[HERO]
	local want = h and h.look.mesh or HERO
	local load = Kit.load
	local FOES = { [PLAYER .. "Mesh"] = true, GrinnerMesh = true, JackalMesh = true, MawMesh = true, LongarmMesh = true, WeeperMesh = true }
	for _, f in WHAT == "fight" and E.req(Sh.Foes).List or {} do FOES[f.mesh] = true end
	do local q = List.ById[PLAYER]; if q and q.look.mesh then FOES[q.look.mesh] = true end end
	local EFFECTS = { FxForms = true, FxWater = true, FxGarden = true, FxRubber = true, FxInk = true, FxFire = true, FxBall = true, FxMagma = true, FxVoid = true, FxGravity = true, FxSky = true, FxTwister = true, FxRoller = true, FxGush = true, FxPlanet = true, FxSlate = true, FxSurf = true, FxRift = true, FxWebA = true, FxWebB = true, HaymakerMesh = HERO == "Bozzo", SnapperMesh = HERO == "Bramble", HarborMesh = HERO == "Bramble", WraithMesh = HERO == "Skarn", ThunderMesh = HERO == "Tilda", [process.env.KIT or "-"] = true }
	EFFECTS.FxSlag, EFFECTS.TolmMaskMesh = true, process.env.MASK ~= nil
	EFFECTS.BisentoMesh = want == "HodrekMesh" -- его бисенто лежит отдельной сеткой
	EFFECTS.FxShark, EFFECTS.SharkMesh = true, HERO == "Brannok"
	EFFECTS.FxFang, EFFECTS.FxSpire, EFFECTS.WyrmMesh, EFFECTS.OniMesh = true, true, HERO == "Tazo", HERO == "Tazo"
	EFFECTS.FxWisp = true
	EFFECTS.FxHavoc, EFFECTS.FxComet = true, HERO == "Tazo"
	EFFECTS.FxVolcano, EFFECTS.FxKing, EFFECTS.FxWill, EFFECTS.MapInkMesh = true, true, true, WHAT == "ui"
	EFFECTS.FxToll, EFFECTS.FxRiftDusk, EFFECTS.FxDusk = true, true, true
	EFFECTS.FxDuskDust, EFFECTS.FxDuskCut, EFFECTS.FxDuskCoil, EFFECTS.FxDuskMight, EFFECTS.FxDuskRend = true, true, true, true, true
	for _, n in { "Air", "Shell", "Land", "Far" } do EFFECTS["FxQuake" .. n] = HERO == "Hodrek" end
	for _, n in { "Near", "Far", "Wall" } do EFFECTS["FxSplit" .. n] = HERO == "Hodrek" end
	EFFECTS.FxRimeIce, EFFECTS.FxRimeCold, EFFECTS.FxRimeDome = true, true, true
	EFFECTS.FxRuin, EFFECTS.FxRuinRock, EFFECTS.FxRage, EFFECTS.FxRageStone, EFFECTS.FxRageLand, EFFECTS.FxRageRing = true, true, true, true, true, true
	EFFECTS.MapShrineMesh = true
	if HERO == "morrow" then EFFECTS.MorrowMesh, EFFECTS.MateMesh = true, true end
	if HERO == "colossus" then EFFECTS.ColossusMesh = true end
	Kit.load = function(name, ...) if EFFECTS[name] or WHAT == "boss" and name:sub(1, 3) == "Map" and not process.env.BARE or WHAT == "fight" and (FOES[name] or name == "StageMesh" or name:sub(1, 2) == "Fx" or name:find("Snapper") or name:find("Harbor") or name == "BisentoMesh" or name:find("Wraith") or name:find("Thunder") or name:find("Shark") or name:find("Haymaker")) or name == want or name:lower() == want:lower() .. "mesh" then return load(name, ...) end end
end
E.join()
E.camFixed = true
local V3, CF, C3 = E.env.Vector3, E.CF, E.env.Color3
local S = game.ReplicatedStorage.Shared
local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
if process.env.NOPIC then for k in E.req(S.Textures).Lib do E.req(S.Textures).Lib[k] = "" end end -- без картинок: видно одни формы
E.req(S.Balance).WBById.colossus.center = roblox.Vector3.new(0, 1000, 0); E.req(S.Balance).WB.Center = roblox.Vector3.new(0, 1000, 0) -- крепость мирового босса стоит прямо в середине съёмки
local ws = game.Workspace
local cam = ws.CurrentCamera
cam.CFrame, cam.FieldOfView = CF.new(0, 1010, 20), 70
local VW, VH = 1280, 720
if process.env.VIEW then local a, b = process.env.VIEW:match("(%d+)x(%d+)"); VW, VH = tonumber(a), tonumber(b) end
cam.ViewportSize = roblox.Vector2.new(VW, VH)
E.floorY = 1000

-- ЗЕМЛЯ: блоки по 6 студов, как на делянке. Удары их ломают
local EYE = process.env.EYE
local bodySide, camY, camFree, camAim
local CELL, GRID = 6, tonumber(process.env.GRID) or 7 -- GRID=17: земля шире, для ударов на полострова
local cells, ground = {}, E.env.Instance.new("Folder")
local function colOf(p) return math.floor(p.X / CELL + 0.5), math.floor((p.Z + 9) / CELL + 0.5) end
local function buildGround()
	-- сцена Seismic Devastation: длинное каменное поле, взрыв далеко от героя, вокруг равнина и скалы
	local long = WHAT == "cine" and HERO == "Hodrek"
	local x1, z0, z1 = long and 21 or GRID, long and -54 or -GRID, long and 8 or GRID
	if long then
		local plain = function(x, z, sx, sz) local p = E.env.Instance.new("Part"); p.Size, p.CFrame, p.Color = V3.new(sx, 6, sz), CF.new(x, 996.98, z), C3.fromHex("9C9283"); p.Parent = ground end
		local wx, zc, wz = (x1 + 0.5) * CELL, (z0 + z1) / 2 * CELL - 9, (z1 - z0 + 1) / 2 * CELL
		plain(-wx - 600, zc, 1200, 2600); plain(wx + 600, zc, 1200, 2600); plain(0, zc - wz - 400, wx * 2, 800); plain(0, zc + wz + 400, wx * 2, 800)
	end
	for x = -x1, x1 do
		cells[x] = {}
		for z = z0, z1 do
			cells[x][z] = { top = 0 }
			for y = 0, 3 do
				local b = E.env.Instance.new("Part")
				b.Size = V3.new(1, 1, 1) * CELL * 0.985
				b.CFrame = CF.new(x * CELL, 1000 - CELL * (y + 0.5), z * CELL - 9)
				if (long or GRID > 12) and y > 1 then break end
				local c = long and C3.fromHex(y == 0 and "B3A896" or "6B6156") or C3.fromHex(y == 0 and "D8BE86" or y == 1 and "B5925E" or "8E6F4B")
				b.Color = c:Lerp(C3.new(), 0.05 + 0.09 * ((x * 7 + z * 13 + y * 5) % 3))
				b.Parent = ground
				cells[x][z][y] = b
			end
		end
	end
	E.floorAt = function(o)
		local x, z = colOf(o)
		local c = cells[x] and cells[x][z]
		return 1000 - CELL * (c and c.top or 0)
	end
end
-- сколько слоёв можно сломать: глубже камера уходит в яму вслед за героем и ничего не видно
local DEPTH = tonumber(process.env.DEPTH) or 1
-- какого цвета земля под эффектом: блок, а в катсцене тёмный пол
local stageFloor = E.env.Instance.new("Part")
stageFloor.Color, stageFloor.Material = C3.fromHex("22363D"), E.env.Enum.Material.Slate
E.groundPart = function(o)
	if o.Y > 4000 then return stageFloor end
	local x, z = colOf(o)
	local c = cells[x] and cells[x][z]
	return c and c[c.top] or nil
end
E.inBox = function(cf, size)
	local out = {}
	for x = math.floor((cf.Position.X - size.X / 2) / CELL), math.ceil((cf.Position.X + size.X / 2) / CELL) do
		for z = math.floor((cf.Position.Z + 9 - size.Z / 2) / CELL), math.ceil((cf.Position.Z + 9 + size.Z / 2) / CELL) do
			local c = cells[x] and cells[x][z]
			for y = c and c.top or 9, 3 do -- тонкий ящик берёт только верх, глубокий (каньон) и то, что под ним
				if c[y] and math.abs(c[y].CFrame.Position.Y - cf.Position.Y) < (size.Y > 4 and size.Y / 2 + 3 or 4) then table.insert(out, c[y]) end
			end
		end
	end
	return out
end
-- круг столбиков: у каждого ломается верхний целый блок, как Mine:columns на сервере
local function dig(s)
	for _, d in Shapes.disc(s.disc) do
		local x, z = colOf(s.a + V3.new(d[1] * CELL, 0, d[2] * CELL))
		local c = cells[x] and cells[x][z]
		if c and c.top < DEPTH and c[c.top] then c[c.top]:Destroy(); c[c.top] = false; c.top += 1 end
	end
end
local function smash(shapes, stand, ahead) -- stand: пол под ногами цел, как в Mine:damageShapes
	for x, col in cells do for z, c in col do
		for y = c.top, DEPTH - 1 do
			local b = c[y]
			if b and Shapes.spared(stand, ahead, b.CFrame.Position) then break end
			if b and Shapes.hits(shapes, b.CFrame.Position, 1, false) then b:Destroy(); c[y] = false else break end
		end
		while c.top < 4 and c[c.top] == false do c.top += 1 end
	end end
end

-- GLARE=1: не снимаем, а ищем пересвет и квадраты: светящиеся коробки, силу точечного света и лучей. Кто создал деталь, видно по строке кода
local GLARE = process.env.GLARE and { box = {}, lamp = 0, bright = 0, white = 0 }
local born = {}
if GLARE then
	local make = E.env.Instance.new
	E.env.Instance.new = function(c, ...)
		local i = make(c, ...)
		if c == "Part" or c == "PointLight" then
			local at = {}
			for line in debug.traceback():gmatch("[^\n]+") do
				local f, n = line:match("([%w_]+)%.?l?u?a?u?[^%w]*:(%d+)")
				if f and f ~= "film" and f ~= "env" then table.insert(at, f .. ":" .. n) end
			end
			born[E.idOf(i)] = table.concat(at, " < ", 1, math.min(4, #at))
		end
		return i
	end
end

local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local hero = Heroes.ById[HERO]
if Rig.Beasts[HERO] then
	-- моб: gunner rifle saber bulwark surgeon morrow mate. Своя стихия: EL=имя
	local soldier = Rig.Beasts[HERO] and E.req(S.Foes).List[HERO]
	hero = { look = { beast = HERO, mesh = Rig.Beasts[HERO], elite = process.env.ELITE ~= nil, [soldier and "x" or HERO] = true, hair = "none", hc = "2A2436", skin = "6CA0D8", top = "2A2436", bot = "2A2436", acc = "FFB43B" }, element = process.env.EL or next(Heroes.Elements), skills = {} }
	if E.req(S.Balance).WBById[HERO] then
		-- мировой босс: цвет лезвия по фазе, PHASE=1..4 (4: ярость)
		hero = { look = { beast = HERO, mesh = Rig.Beasts[HERO] }, element = "boss", skills = {} }
		Heroes.Elements.boss = {}
		for i, c in E.req(S.Balance).WBById[HERO].colors[tonumber(process.env.PHASE) or 1] do Heroes.Elements.boss[i] = C3.fromHex(c) end
	end
	if HERO == "mate" then hero.look = { beast = HERO, mesh = "MateMesh" } end
	Rig.loadMesh(Rig.Beasts[HERO])
end
for _, n in E.req(S.Npcs).All do if n.id == HERO then hero = { look = n.look, element = next(Heroes.Elements), skills = {} } end end
if not hero then
	assert(S:FindFirstChild(HERO), "no hero and no model named " .. HERO)
	hero = { look = { mesh = HERO, hair = "none", hc = "4A3A34", skin = "E8B48C", top = "3E6E8E", bot = "4B4640", acc = "EDB544" }, element = next(Heroes.Elements), skills = {} }
	Rig.loadMesh(HERO)
end
local char, skin, rig
if E.body then
	E.player:LoadCharacter()
	char = E.player.Character
	if HERO == "Hodrek" and WHAT == "scene" then E.name15(char) end
	for _, p in char:GetChildren() do if p:IsA("BasePart") then local n = p.Name; p.Color = C3.fromHex((n:find("Leg") or n:find("Foot") or n == "LowerTorso") and "3A3F4A" or n:find("Torso") and "2E63C8" or "E3B58F") end end
end
local base = V3.new(0, 1000, 0)
local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
local SIZE = E.body and 1 or tonumber(process.env.SIZE) or WHAT == "boss" and E.req(S.Balance).WBById[HERO].scale or hero.size or 1
if WHAT ~= "scene" then
	if process.env.PICK then hero = table.clone(hero); hero.look = table.clone(hero.look); hero.look.pick = true end
	if process.env.HAT then hero = table.clone(hero); hero.look = table.clone(hero.look); hero.look.hat = true end
	local look = table.clone(hero.look)
	if process.env.LOOT then look.loot = process.env.LOOT:split(",") end
	-- MASK=1: на герое именная маска Tolm
	if process.env.MASK then E.req(S.MeshKit).slice = 1e9; E.req(S.Props).mask(); look.mask = true end
	rig = Rig.new(look, Heroes.Elements[hero.element], SIZE)
	rig.model.Parent = ws
	if char then
		rig:setBare()
		skin = Fx.Avatar.clone(char)
		rig.reach = Fx.Avatar.reach(skin)
		rig.realBody = function() return Fx.Avatar.body(skin) end
		rig.onHide = function(j, on) Fx.Avatar.hide(skin, j, on) end
		rig.onGone = function(g) Fx.Avatar.vanish(skin, g) end
		rig.tone = function() return C3.fromHex("E3B58F") end
	end
end
if WHAT ~= "scene" and WHAT ~= "model" and WHAT ~= "sheet" and WHAT ~= "gate" and WHAT ~= "ores" and WHAT ~= "relics" and WHAT ~= "gear" and WHAT ~= "loot" and WHAT ~= "wares" and WHAT ~= "mine" and WHAT ~= "ui" and WHAT ~= "boss" then buildGround() end
-- MOBS=1: три солдата и щитоносец там, куда бьёт скилл. Нужно для ударов, которые что-то делают с мобами
local mobs = {}
if process.env.MOBS then
	for k, m in { { "gunner", -4, -12, 1 }, { "saber", 3, -18, 1 }, { "rifle", 5, -9, 1 }, { "bulwark", -5, -20, 1.4 } } do
		local look = E.req(S.Foes).List[m[1]]
		Rig.loadMesh(look.mesh)
		look = { beast = m[1], mesh = look.mesh, hair = "none", hc = "2A2436", skin = "6CA0D8", top = "2A2436", bot = "2A2436", acc = "FFB43B", evil = true }
		local r = Rig.new(look, Heroes.Elements[hero.element], m[4])
		r.model.Parent = ws
		mobs[k] = { rig = r, at = CF.lookAt(base + V3.new(m[2], 0, m[3]), base) }
	end
end
local speed = tonumber(process.env.SPEED) or 0 -- SPEED=22: герой бежит на месте

local shake
local function tick(dt)
	E.now += dt
	local due = {}
	for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
	table.sort(due, function(a, b) return a.t < b.t end)
	for _, q in due do local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n)); if not ok then print("ERR", err, debug.traceback(q.c)) end end
	local move = if Fx.pace then Fx.pace(dt) else (E.now < Fx.stopUntil and 0 or dt) -- в старых сборках (--was) нагона нет
	if rig then
		local fy = E.floorAt and E.floorAt(feet.Position) or 1000
		if fy < feet.Position.Y - 0.01 then feet += V3.new(0, math.max(fy - feet.Position.Y, -45 * dt), 0) end
		local cfs = rig:step(move, feet, speed)
		for i, p in rig.parts do p.CFrame = cfs[i] end
		if skin then Fx.Avatar.place(skin, rig.frames, feet) end
	end
	for _, m in mobs do
		local fy = E.floorAt and E.floorAt(m.at.Position) or 1000
		if fy < m.at.Y - 0.01 then m.at += V3.new(0, math.max(fy - m.at.Y, -45 * dt), 0) end
		for i, c in Fx.Tide.stepMob(m.rig, move, m.at, 0) do m.rig.parts[i].CFrame = c end
	end
	shake = Fx.step(move)
	E.stepTweens()
end

-- ЗАПИСЬ КАДРА
local KIND = { Block = 0, Ball = 1, Cylinder = 2, Wedge = 3, CornerWedge = 4 }
local MAT = { Neon = 1, ForceField = 2, Glass = 3, Metal = 4, SmoothPlastic = 5, Plastic = 5, Foil = 4, DiamondPlate = 4, CorrodedMetal = 4, Ice = 5, Marble = 5 }
local chunks, texts, count, busy = {}, {}, 0, {}
local buf = buffer.create(2 ^ 24)
local trails = {} -- [номер] = прошлые точки
-- гладкие нормали живой сетки: сумма площадей соседних граней. Строка: место (от -1 до 1) и нормаль каждой вершины
local function smooth(em, v)
	local m, h, sum, out = em.m, em.size / 2, {}, {}
	for i in v do sum[i] = V3.zero end
	for _, f in m.f do
		local a, b, c = v[f[1]], v[f[2]], v[f[3]]
		local n = (b - a):Cross(c - a)
		sum[f[1]] += n; sum[f[2]] += n; sum[f[3]] += n
	end
	-- у вершины может быть и своя нормаль, заданная числом: тогда форма на неё не влияет
	if not em.own then
		em.own = {}
		for _, f in m.f do for k = 1, 3 do em.own[f[k]] = f.n and m.n[f.n[k]] or nil end end
	end
	for i, p in v do
		local n, q = em.own[i] or sum[i], p - em.mid
		n = n.Magnitude > 1e-12 and n.Unit or V3.yAxis
		out[i] = string.pack("<ffffff", q.X / h.X, q.Y / h.Y, q.Z / h.Z, n.X, n.Y, n.Z)
	end
	return table.concat(out), sum
end
local function record()
	count += 1
	local at = 34 * 4
	local n = { 0, 0, 0, 0, 0 }
	local function w(...) for _, v in { ... } do buffer.writef32(buf, at, v); at += 4 end end
	local view = shake and cam.CFrame * shake or cam.CFrame
	local eye = view.Position
	local all, lamps, ems, trs, beams, sheets = {}, {}, {}, {}, {}, {}
	local BLACK = process.env.BLACK ~= nil -- только герой, чёрным силуэтом: поза должна читаться без красок и эффектов
	local roots = BLACK and {} or { ws.Fx }
	if BLACK then elseif ws:FindFirstChild("Stage") then table.insert(roots, ws.Stage) end
	local cast = ws:FindFirstChild("QuakeStage") and ws.QuakeStage:FindFirstChild("Caster")
	if cast then E.pullBody(cast) end
	if ws:FindFirstChild("QuakeStage") then table.insert(roots, ws.QuakeStage) end -- ульта Hodrek: модели её волн лежат в Roblox, здесь видно только героя, сферы, молнии и плиты коробками
	if WHAT == "pit" then table.insert(roots, ws.Plots) end
	if WHAT == "gate" or WHAT == "break" then table.insert(roots, ws.Gates) end
	if WHAT == "break" then table.insert(roots, ws.Plots) end
	if WHAT == "mine" then table.insert(roots, ws.Ores) end
	if WHAT == "fight" then table.insert(roots, ws.Arenas); table.insert(roots, ws.Rigs) end
	if ws:FindFirstChild("Shelf") then table.insert(roots, ws.Shelf) end
	if rig then table.insert(roots, rig.model) end
	if skin then table.insert(roots, skin.model) end
	if not BLACK then for _, m in mobs do table.insert(roots, m.rig.model) end end
	if cells[0] and not BLACK then table.insert(roots, ground) end
	local marks = {}
	-- копия детали унаследовала номер оригинала: даём ей свой, иначе подсветится и сам герой
	for _, m in ws.Fx:GetChildren() do if m.ClassName == "Highlight" and m.Adornee and m.Adornee.Parent == ws.Fx and not m:GetAttribute("own") then
		m:SetAttribute("own", true)
		for _, q in m.Adornee:GetDescendants() do q:SetAttribute("__id", nil) end
	end end
	for _, r in roots do
		for _, p in r:GetDescendants() do
			local c = p.ClassName
			if c == "Part" or c == "WedgePart" or c == "CornerWedgePart" then table.insert(all, p)
			elseif c == "MeshPart" then if p:GetAttribute("Mesh") or p.Name:find("Slab") or r.Name ~= "QuakeStage" and not p.Name:find("^Fx_") and not p.Name:find("^Plume") and p.Name ~= "Copy" and not p.Name:find("^Wave") and not p.Name:find("^Skin_") then table.insert(all, p) end
			elseif c == "PointLight" then table.insert(lamps, p)
			elseif c == "ParticleEmitter" then table.insert(ems, p)
			elseif c == "Trail" then table.insert(trs, p)
			elseif c == "Beam" then table.insert(beams, p)
			elseif c == "SurfaceGui" then table.insert(sheets, p)
			elseif c == "Highlight" and p.Enabled and p.Adornee then for _, q in p.Adornee:GetDescendants() do if q:IsA("BasePart") then marks[E.idOf(q)] = p end end end
		end
	end
	for _, m in ws.Fx:GetChildren() do if m.ClassName == "Highlight" and m.Enabled and m.Adornee then
		for _, q in m.Adornee:GetDescendants() do if q:IsA("BasePart") then marks[E.idOf(q)] = m end end end end
	local function hidden(p) return p.LocalTransparencyModifier end -- спрятано только на этом экране; пока не трогали, имитация отдаёт ошибку
	for _, p in all do
		local tr = p.Transparency
		if tr < 0.05 then local ok, m = pcall(hidden, p); if ok and m then tr = math.max(tr, m) end end
		if tr < 0.985 then
			local cl = p.ClassName
			local egg = cl == "Part" and p:FindFirstChildOfClass("SpecialMesh")
			egg = egg and egg.MeshType.Name ~= "Brick" and egg
			local mesh = cl == "MeshPart" and p:GetAttribute("Mesh")
			local em = mesh and E.meshes[mesh]
			if em and em.m.moved and next(em.m.moved) then
				-- сетку гнут на ходу: кладём в файл только сдвинутые треугольники, один раз на каждое изменение
				if em.ver ~= em.m.ver and em.m.auto then
					-- живая вода: двигаются все точки, нормали гладкие. Кладём место и нормаль каждой вершины
					table.insert(E.meshes, { live = mesh, data = smooth(em, em.m.v) })
					em.ver, em.now = em.m.ver, #E.meshes
				elseif em.ver ~= em.m.ver then
					local list = {}
					if em.m.batch then -- ленты (Azure): двигаются все точки разом, пустые ленты сжаты в точку и не нужны
						local v, known = em.m.v, {}
						local function at(k) local q = known[k]; if not q then q = v[k]; q = type(q) == "vector" and V3.new(q.x, q.y, q.z) or q; known[k] = q end; return q end
						for i, f in em.m.f do if v[f[1]] ~= v[f[2]] and v[f[2]] ~= v[f[3]] and v[f[1]] ~= v[f[3]] then table.insert(list, { i, at(f[1]), at(f[2]), at(f[3]) }) end end
					else for i, f in em.m.f do
						if em.m.moved[f[1]] or em.m.moved[f[2]] or em.m.moved[f[3]] then table.insert(list, { i, em.m.v[f[1]], em.m.v[f[2]], em.m.v[f[3]] }) end
					end end
					table.insert(E.meshes, { base = mesh, list = list })
					em.ver, em.now = em.m.ver, #E.meshes
				end
				mesh = em.now
			end
			local k = mesh and 9 + mesh or cl == "WedgePart" and 3 or cl == "CornerWedgePart" and 4 or egg and 1 or KIND[(cl == "MeshPart" and roblox.Enum.PartType.Block or p.Shape).Name] or 0
			local cf, sz, col, mat = p.CFrame, p.Size, p.Color, MAT[p.Material.Name] or 0
			local halo = marks[E.idOf(p)]
			if next(marks) then local h = halo; if h and h.FillTransparency > 0.98 then elseif h and tr > 0.3 then col, mat, tr = h.FillColor, 6, math.min(tr, h.FillTransparency) elseif h then col, mat = h.FillColor:Lerp(col, h.FillTransparency), h.FillTransparency < 0.5 and 6 or mat end end -- прозрачная деталь под подсветкой: видно ровную заливку
			if BLACK then col, mat = C3.new(), 0 end
			if mat == 5.5 then mat = 0; if col.R + col.G + col.B > 1 then mat = 1 end end
			local x, y, z, a, b, c, d, e, f, g, h, i = cf:GetComponents()
			w(k, mat, x, y, z, a, b, c, d, e, f, g, h, i, sz.X, sz.Y, sz.Z, col.R, col.G, col.B, 1 - tr)
			n[1] += 1
			-- обводка подсветки: та же деталь ещё раз, film.c рисует по её краю линию (mat 8)
			if halo and halo.OutlineTransparency < 0.98 and not BLACK then
				local q = halo.OutlineColor
				w(k, 8, x, y, z, a, b, c, d, e, f, g, h, i, sz.X, sz.Y, sz.Z, q.R, q.G, q.B, 1 - halo.OutlineTransparency)
				n[1] += 1
			end
		end
	end
	if BLACK then lamps, ems, trs, bits, beams, sheets = {}, {}, {}, {}, {}, {} end
	local quads, live = {}, 0
	-- a..d: углы по кругу, у каждого своя u, v и видимость
	local function quad(a, b, c, d, u0, v0, u1, v1, col, a0, a1, tex, le, bright, z)
		table.insert(quads, { a.X, a.Y, a.Z, b.X, b.Y, b.Z, c.X, c.Y, c.Z, d.X, d.Y, d.Z, u0, v0, u0, v1, u1, v1, u1, v0, col.R, col.G, col.B, a0, a0, a1, a1, tex or -1, le, bright, z })
	end
	-- частицы
	local dt = 1 / FPS
	for _, e in ems do
		if e.Enabled and e.Rate > 0 then
			local id = E.idOf(e)
			emitters[id] = (emitters[id] or 0) + e.Rate * dt
			while emitters[id] >= 1 do emitters[id] -= 1; spawnBit(e) end
		end
	end
	for i = #bits, 1, -1 do
		local b = bits[i]
		b.t += dt
		if b.t >= b.life then bits[i] = bits[#bits]; bits[#bits] = nil; continue end
		b.v = b.v * 2 ^ (-b.drag * dt) + b.acc * dt
		b.p += b.v * dt
		local k = b.t / b.life
		local s, tr, c = seq(b.sq, k), seq(b.tq, k), seq(b.cq, k)
		live += 1
		if not b.tex then
			w(b.p.X, b.p.Y, b.p.Z, s, c.R, c.G, c.B, 1 - tr, b.em, b.soft)
			n[2] += 1
			continue
		end
		local at = b.p
		if b.lock and b.e.Parent then
			local h = b.e.Parent
			at = (h:IsA("Attachment") and h.Parent.CFrame * h.CFrame or h.CFrame) * b.lock:Inverse() * at
		end
		local q = seq(b.qq, k)
		local sx, sy = s / 2, s / 2 -- Squash: сколько точно, Roblox не пишет, это на глаз
		if q > 0 then sx /= 1 + q; sy *= 1 + q elseif q < 0 then sx *= 1 - q; sy /= 1 - q end
		local r, u = view.RightVector, view.UpVector
		if b.face == "FacingCameraWorldUp" then u = V3.new(0, 1, 0); r = (view.LookVector:Cross(u)).Unit
		elseif b.face == "VelocityParallel" and b.v.Magnitude > 0.01 then r = b.v.Unit; u = r:Cross(eye - at); u = u.Magnitude > 0.01 and u.Unit or view.UpVector
		elseif b.face == "VelocityPerpendicular" and b.v.Magnitude > 0.01 then local f = CF.lookAt(V3.zero, b.v); r, u = f.RightVector, f.UpVector end
		local a = -(b.rot + b.spin * b.t)
		if b.face == "VelocityParallel" then a = 0 end
		local ca, sa = math.cos(a), math.sin(a)
		local X, Y = (r * ca + u * sa) * sx, (u * ca - r * sa) * sy
		local u0, v0, z = 0, 0, 1
		if b.grid == "Grid4x4" then
			local f = b.loop and math.floor(b.t * b.loop + b.phase) % 16 or math.min(15, math.floor(k * 16))
			u0, v0, z = f % 4 / 4, f // 4 / 4, 0.25
		end
		quad(at - X + Y, at - X - Y, at + X - Y, at + X + Y, u0 + 0.002, v0 + 0.002, u0 + z - 0.002, v0 + z - 0.002, c, 1 - tr, 1 - tr, b.tex, b.em, b.bright, b.z)
	end
	-- ленты
	local alive = {}
	for _, t in trs do
		local id = E.idOf(t)
		alive[id] = true
		local h = trails[id] or {}
		trails[id] = h
		local a0, a1 = t.Attachment0, t.Attachment1
		if a0 and a1 and a0.Parent and t.Enabled ~= false then
			table.insert(h, 1, { E.now, (a0.Parent.CFrame * a0.CFrame).Position, (a1.Parent.CFrame * a1.CFrame).Position })
		end
		while h[1] and E.now - h[#h][1] > t.Lifetime do table.remove(h) end
		local cq, tq = t.Color.Keypoints, t.Transparency.Keypoints
		for i = 1, #h - 1 do
			local k0, k1 = (E.now - h[i][1]) / t.Lifetime, (E.now - h[i + 1][1]) / t.Lifetime
			local c = seq(cq, k0)
			local p, q, r, s = h[i][2], h[i][3], h[i + 1][3], h[i + 1][2]
			local wq = t.WidthScale.Keypoints
			local m0, m1, g0, g1 = (p + q) / 2, (r + s) / 2, seq(wq, k0), seq(wq, k1)
			p, q, r, s = m0 + (p - m0) * g0, m0 + (q - m0) * g0, m1 + (r - m1) * g1, m1 + (s - m1) * g1
			if t.FaceCamera then
				local d = m1 - m0
				local x0, x1 = d:Cross(eye - m0), d:Cross(eye - m1)
				if x0.Magnitude > 1e-4 and x1.Magnitude > 1e-4 then
					local w0, w1 = (p - q).Magnitude / 2, (r - s).Magnitude / 2
					p, q, r, s = m0 + x0.Unit * w0, m0 - x0.Unit * w0, m1 - x1.Unit * w1, m1 + x1.Unit * w1
				end
			end
			quad(p, q, r, s, k0, 0, k1, 1, c, 1 - seq(tq, k0), 1 - seq(tq, k1), E.texOf(t.Texture), t.LightEmission, t.Brightness, 0)
		end
	end
	-- лучи: кривая Безье между двумя Attachment
	for _, b in beams do
		local a0, a1 = b.Attachment0, b.Attachment1
		if not (b.Enabled and a0 and a1 and a0.Parent and a1.Parent) or b.Width0 + b.Width1 < 1e-3 then continue end
		local c0, c1 = a0.Parent.CFrame * a0.CFrame, a1.Parent.CFrame * a1.CFrame
		local p0, p3 = c0.Position, c1.Position
		local p1, p2 = p0 + c0.RightVector * b.CurveSize0, p3 - c1.RightVector * b.CurveSize1
		local N = math.max(1, b.Segments)
		local cq, tq, tex = b.Color.Keypoints, b.Transparency.Keypoints, E.texOf(b.Texture)
		local reps = b.TextureMode.Name == "Stretch" and b.TextureLength or (p3 - p0).Magnitude / math.max(0.01, b.TextureLength)
		local shift = tex and -E.now * b.TextureSpeed or 0
		local last
		for i = 0, N do
			local k = i / N
			local m = 1 - k
			local at = p0 * m ^ 3 + p1 * (3 * m * m * k) + p2 * (3 * m * k * k) + p3 * k ^ 3
			local d = (p1 - p0) * (m * m) + (p2 - p1) * (2 * m * k) + (p3 - p2) * (k * k)
			if d.Magnitude < 1e-4 then d = p3 - p0 end
			local x = b.FaceCamera and d:Cross(eye - at) or d:Cross(c0.UpVector:Lerp(c1.UpVector, k))
			x = x.Magnitude > 1e-4 and x.Unit or view.RightVector
			local now = { at, x * (b.Width0 * m + b.Width1 * k) / 2, 1 - seq(tq, k), k * reps + shift }
			if last and (last[3] > 0.003 or now[3] > 0.003) then
				quad(last[1] + last[2], last[1] - last[2], now[1] - now[2], now[1] + now[2], last[4], 0, now[4], 1, seq(cq, k - 0.5 / N), last[3], now[3], tex, b.LightEmission, b.Brightness, b.ZOffset)
			end
			last = now
		end
	end
	-- картинки на плоских деталях (Sprites.ground, Light.card)
	for _, g in sheets do
		local p, im = g.Parent, g:FindFirstChildOfClass("ImageLabel")
		if p and p:IsA("BasePart") and im and im.ImageTransparency < 0.99 and E.texOf(im.Image) then
			local cf, x, y, z = p.CFrame, p.Size.X / 2, p.Size.Y / 2, p.Size.Z / 2
			local face, flip = g.Face.Name, im.ImageRectSize.X < 0
			local a, b, c, d
			if face == "Top" then a, b, c, d = V3.new(-x, y, -z), V3.new(-x, y, z), V3.new(x, y, z), V3.new(x, y, -z)
			elseif face == "Front" then a, b, c, d = V3.new(x, y, -z), V3.new(x, -y, -z), V3.new(-x, -y, -z), V3.new(-x, y, -z)
			elseif face == "Back" then a, b, c, d = V3.new(-x, y, z), V3.new(-x, -y, z), V3.new(x, -y, z), V3.new(x, y, z) end
			local n = face == "Top" and cf.UpVector or face == "Front" and cf.LookVector or -cf.LookVector
			if a and n:Dot(eye - cf.Position) > 0 then
				-- один кадр из листа 1024 (клуб дыма) или вся картинка
				local u0, v0, u1, v1 = flip and 1 or 0, 0, flip and 0 or 1, 1
				local o, z2 = im.ImageRectOffset, im.ImageRectSize
				if z2.X ~= 0 and math.abs(z2.X) < 512 then u0, v0, u1, v1 = o.X / 1024, o.Y / 1024, (o.X + z2.X) / 1024, (o.Y + z2.Y) / 1024 end
				quad(cf * a, cf * b, cf * c, cf * d, u0, v0, u1, v1, im.ImageColor3, 1 - im.ImageTransparency, 1 - im.ImageTransparency, E.texOf(im.Image), 0, g.Brightness, 0.02)
			end
		end
	end
	for _, q in quads do w(table.unpack(q)); n[3] += 1 end
	for id in trails do if not alive[id] then trails[id] = nil end end
	for _, l in lamps do
		local p = l.Parent
		if l.Brightness > 0.02 and p and p:IsA("BasePart") and (p.CFrame.Position - eye).Magnitude < 160 and n[4] < 24 then
			local q, c = p.CFrame.Position, l.Color
			w(q.X, q.Y, q.Z, c.R, c.G, c.B, l.Range, l.Brightness)
			n[4] += 1
		end
	end
	-- интерфейс эффектов
	local AX = { [0] = 1, [90] = 2, [180] = 3, [270] = 4 }
	local function gui(o, f, pw, ph, scale)
		if not o:IsA("GuiObject") or not o.Visible then return end
		local us = o:FindFirstChildOfClass("UIScale")
		local sc = scale * (us and us.Scale or 1)
		local P, Z, A = o.Position, o.Size, o.AnchorPoint
		local sw, sh = (Z.X.Scale * pw + Z.X.Offset * scale) * (us and us.Scale or 1), (Z.Y.Scale * ph + Z.Y.Offset * scale) * (us and us.Scale or 1)
		local cx, cy = P.X.Scale * pw + P.X.Offset * scale + (0.5 - A.X) * sw, P.Y.Scale * ph + P.Y.Offset * scale + (0.5 - A.Y) * sh
		local a = math.rad(o.Rotation)
		local co, si = math.cos(a), math.sin(a)
		-- точка внутри элемента -> экран
		local function map(x, y) x -= sw / 2; y -= sh / 2; return f(cx + x * co - y * si, cy + x * si + y * co) end
		if o.BackgroundTransparency < 0.99 and sw > 0.05 and sh > 0.05 then
			local g = o:FindFirstChildOfClass("UIGradient")
			local a0, a1, ax = 1 - o.BackgroundTransparency, 1 - o.BackgroundTransparency, 0
			if g then local k = g.Transparency.Keypoints; ax = AX[g.Rotation % 360] or 0; a0 *= 1 - k[1].Value; a1 *= 1 - k[#k].Value end
			local round = o:FindFirstChildOfClass("UICorner")
			local rad = round and math.min(math.min(sw, sh) / 2, round.CornerRadius.Scale * math.min(sw, sh) + round.CornerRadius.Offset * sc) or 0
			-- скруглённые края и перелив сверху вниз режем на полоски. out: на сколько шире самого элемента (обводка)
			local tall = g and g.Rotation % 360 == 90 and (#g.Color.Keypoints > 2 or g.Color.Keypoints[1].Value ~= g.Color.Keypoints[#g.Color.Keypoints].Value)
			local function slab(out, color, shaded)
				local r, h2, w2 = rad > 0 and rad + out or 0, sh + out * 2, sw + out * 2
				local edge = math.clamp(math.ceil(r / 1.4), 0, 14)
				local ys = { 0 }
				for i = 1, edge do table.insert(ys, r * (1 - math.cos(i / edge * math.pi / 2))) end
				local mid = shaded and tall and math.max(1, math.ceil((h2 - 2 * r) / (h2 > 300 and 6 or 2))) or 1
				if h2 - 2 * r > 0.1 then for i = 1, mid do table.insert(ys, r + (h2 - 2 * r) * i / mid) end end
				for i = edge - 1, 0, -1 do table.insert(ys, h2 - r * (1 - math.cos(i / edge * math.pi / 2))) end
				for i = 1, #ys - 1 do
					local y0, y1 = ys[i], ys[i + 1]
					local ym = (y0 + y1) / 2
					local d = r > 0 and math.max(0, r - math.min(ym, h2 - ym)) or 0
					local cut = d > 0 and r - math.sqrt(math.max(0, r * r - d * d)) or 0
					local c = shaded and tall and C3.new(color.R, color.G, color.B) or color
					if shaded and tall then local K, at_ = g.Color.Keypoints, ym / h2; local j = 1; while j < #K - 1 and K[j + 1].Time < at_ do j += 1 end; local q = K[j].Value:Lerp(K[j + 1].Value, math.clamp((at_ - K[j].Time) / math.max(1e-4, K[j + 1].Time - K[j].Time), 0, 1)); c = C3.new(c.R * q.R, c.G * q.G, c.B * q.B) end
					for _, v in { { cut, y0 }, { w2 - cut, y0 }, { w2 - cut, y1 }, { cut, y1 } } do local x, y = map(v[1] - out, v[2] - out); w(x, y) end
					w(c.R, c.G, c.B, a0, a1, ax)
					n[5] += 1
				end
			end
			for _, st in o:GetChildren() do
				if st.ClassName == "UIStroke" and st.Enabled and st.Transparency < 0.5 and st.ApplyStrokeMode.Name == "Border" and a0 > 0.8 then slab(st.Thickness * sc, st.Color, false) end
			end
			slab(0, o.BackgroundColor3, true)
			-- перелив слева направо из многих цветов (полоса оттенков): поверх столбиками
			if g and g.Rotation % 360 == 0 and #g.Color.Keypoints > 2 then
				local K = g.Color.Keypoints
				for i = 1, #K - 1 do for q = 0, 5 do
					local c = K[i].Value:Lerp(K[i + 1].Value, (q + 0.5) / 6)
					local x0, x1 = K[i].Time + (K[i + 1].Time - K[i].Time) * q / 6, K[i].Time + (K[i + 1].Time - K[i].Time) * (q + 1) / 6
					for _, v in { { x0, 0 }, { x1, 0 }, { x1, 1 }, { x0, 1 } } do local x, y = map(v[1] * sw, v[2] * sh); w(x, y) end
					w(c.R, c.G, c.B, a0, a1, ax); n[5] += 1
				end end
			end
		end
		if (o.ClassName == "TextLabel" or o.ClassName == "TextButton" or o.ClassName == "TextBox") and o.Text ~= "" and o.TextTransparency < 0.98 then
			local x, y = map(sw / 2, sh / 2)
			local x2, y2 = map(sw, sh / 2)
			local g = o:FindFirstChildOfClass("UIGradient")
			local c1, c2 = o.TextColor3, o.TextColor3
			if g then c1, c2 = g.Color.Keypoints[1].Value, g.Color.Keypoints[#g.Color.Keypoints].Value end
			local st = o:FindFirstChildOfClass("UIStroke")
			table.insert(texts, { f = count - 1, ax = o.TextXAlignment.Name, ay = o.TextYAlignment.Name, wrap = o.TextWrapped, s = o.Text, n = o.MaxVisibleGraphemes, x = x, y = y, w = sw, h = sh, a = math.deg(math.atan2(y2 - y, x2 - x)), t = 1 - o.TextTransparency, font = o.Font.Name, fit = o.TextScaled, size = o.TextSize * sc,
				c1 = { c1.R, c1.G, c1.B }, c2 = { c2.R, c2.G, c2.B }, st = st and { st.Color.R, st.Color.G, st.Color.B, st.Thickness * sc } or nil })
		end
		-- живые модельки в меню (ViewportFrame): вместо них film.py вклеит готовую иконку
		if o.ClassName == "ViewportFrame" and o.Name:find(":") then
			local x, y = map(sw / 2, sh / 2)
			table.insert(texts, { f = count - 1, pic = o.Name, dark = o.ImageTransparency > 0.1, x = x, y = y, w = sw, h = sh })
		end
		local kids = {}
		for i, k in o:GetChildren() do if k:IsA("GuiObject") then table.insert(kids, { k, k.ZIndex, i }) end end
		table.sort(kids, function(p, q) return p[2] < q[2] or p[2] == q[2] and p[3] < q[3] end)
		-- сетка и список: Lune их не раскладывает, считаем сами. Что не влезло в прокрутку, не рисуем
		local grid, line, pad = o:FindFirstChildOfClass("UIGridLayout"), o:FindFirstChildOfClass("UIListLayout"), o:FindFirstChildOfClass("UIPadding")
		if line and line.FillDirection.Name == "Horizontal" then
			-- ряд: карточки порчи. На компьютере по середине над здоровьем, на телефоне слева, сразу за своей полоской
			local U2, wide, list = E.env.UDim2, -line.Padding.Offset, {}
			for _, k in kids do if k[1].Visible then table.insert(list, k[1]); wide += k[1].Size.X.Offset + line.Padding.Offset end end
			table.sort(list, function(p, q) return p.LayoutOrder < q.LayoutOrder end)
			local x = line.HorizontalAlignment.Name == "Left" and 0 or (sw / sc - wide) / 2
			local mid = line.VerticalAlignment.Name == "Center" and 0.5 or 1
			for _, k in list do k.Position = U2.fromOffset(x, (sh / sc - k.Size.Y.Offset) * mid); x += k.Size.X.Offset + line.Padding.Offset; gui(k, map, sw, sh, sc) end
			return
		end
		if grid or line and line.VerticalAlignment.Name == "Bottom" then
			table.sort(kids, function(p, q) return p[1].LayoutOrder < q[1].LayoutOrder or p[1].LayoutOrder == q[1].LayoutOrder and p[3] < q[3] end)
			local ox, oy = pad and pad.PaddingLeft.Offset or 0, pad and pad.PaddingTop.Offset or 0
			local U2, bottom = E.env.UDim2, sh / sc
			if grid then
				local cw, ch = grid.CellSize.X.Offset + grid.CellPadding.X.Offset, grid.CellSize.Y.Offset + grid.CellPadding.Y.Offset
				local cols = math.max(1, math.floor((sw / sc - ox + grid.CellPadding.X.Offset) / cw))
				for i, k in kids do
					local x, y = ox + (i - 1) % cols * cw, oy + ((i - 1) // cols - (tonumber(process.env.SCROLL) or 0)) * ch -- SCROLL=1: список прокручен на столько рядов
					if y >= 0 and y + ch * 0.8 <= bottom then k[1].Size, k[1].Position = grid.CellSize, U2.fromOffset(x, y); gui(k[1], map, sw, sh, sc) end
				end
			else
				for i = #kids, 1, -1 do local k = kids[i][1]; bottom -= k.Size.Y.Offset + line.Padding.Offset; k.Position = U2.fromOffset(sw / sc - k.Size.X.Offset, bottom); gui(k, map, sw, sh, sc) end
			end
			return
		end
		for _, k in kids do gui(k[1], map, sw, sh, sc) end
	end
	-- таблички над головами (полоски здоровья, цифры урона, имена)
	local function over(g)
		local p = g.Adornee or g.Parent
		if not g.Enabled or not p or not p:IsA("BasePart") then return end
		local q = view:PointToObjectSpace(p.CFrame.Position + g.StudsOffsetWorldSpace)
		if q.Z > -1 or g.MaxDistance > 0 and q.Magnitude > g.MaxDistance then return end
		local f = VH / 2 / math.tan(math.rad(cam.FieldOfView) / 2)
		local x, y, bw, bh = VW / 2 + q.X / -q.Z * f, VH / 2 - q.Y / -q.Z * f, g.Size.X.Offset, g.Size.Y.Offset
		if bw < 1 then return end
		for _, k in g:GetChildren() do if k:IsA("GuiObject") then gui(k, function(a, b) return x - bw / 2 + a, y - bh / 2 + b end, bw, bh, 1) end end
	end
	if not BLACK then
		local seen = {}
		for _, r in roots do for _, g in r:GetDescendants() do if g.ClassName == "BillboardGui" then table.insert(seen, g) end end end
		for _, g in seen do over(g) end
	end
	local pg = E.player:FindFirstChild("PlayerGui")
	local screens = {}
	for _, g in pg and not BLACK and pg:GetChildren() or {} do if g.ClassName == "ScreenGui" and g.Enabled then table.insert(screens, g) end end
	table.sort(screens, function(a, b) return a.DisplayOrder < b.DisplayOrder end)
	for _, g in screens do
		local kids = {}
		for i, k in g:GetChildren() do if k:IsA("GuiObject") then table.insert(kids, { k, k.ZIndex, i }) end end
		table.sort(kids, function(p, q) return p[2] < q[2] or p[2] == q[2] and p[3] < q[3] end)
		for _, k in kids do gui(k[1], function(x, y) return x, y end, VW, VH, 1) end
	end
	-- цвет экрана
	local b, c, s, tint = 0, 0, 0, C3.new(1, 1, 1)
	for _, e in BLACK and {} or game:GetService("Lighting"):GetChildren() do
		if e.ClassName == "ColorCorrectionEffect" and e.Enabled then
			b += e.Brightness; c += e.Contrast; s += e.Saturation; tint = C3.new(tint.R * e.TintColor.R, tint.G * e.TintColor.G, tint.B * e.TintColor.B)
		end
	end
	s = math.max(-1, s)
	local stop = at
	at = 0
	local R, U, L = view.RightVector, view.UpVector, view.LookVector
	-- первое число: во сколько раз прикрыта яркость экрана (Daylight). 70: старая сборка без него
	w(Fx.Day and 2 ^ ((Fx.Day.SQUINT or -0.35) * Fx.glow) or 70, n[1], n[2], n[3], n[4], n[5], eye.X, eye.Y, eye.Z, R.X, R.Y, R.Z, U.X, U.Y, U.Z, L.X, L.Y, L.Z, cam.FieldOfView, Fx.glow, b, c, s, tint.R, tint.G, tint.B)
	-- ночь: насколько слабее солнце и тени и во что красит небо дымка
	local Lt = game:GetService("Lighting")
	local air = Lt:FindFirstChildOfClass("Atmosphere")
	E.day = E.day or { math.max(0.01, Lt.Brightness), math.max(0.01, lum(Lt.OutdoorAmbient)) } -- sheet снимает без run
	local o, m = Lt.OutdoorAmbient, 1 / E.day[2]
	w(o.R * m, o.G * m, o.B * m, Lt.Brightness / E.day[1], air and air.Color.R or 0, air and air.Color.G or 0, air and air.Color.B or 0, air and math.clamp(air.Haze / 10, 0, 1) or 0)
	-- сколько деталей именно у эффектов
	local fx = 0
	for _, p in ws.Fx:GetDescendants() do
		if p:IsA("BasePart") then
			local q, z = p.CFrame.Position, p.Size
			local x = q.X + q.Y + q.Z + z.X + z.Y + z.Z + p.CFrame.LookVector.X
			if x ~= x and not badOnce then badOnce = true; print("ERR nan part", E.now, p.ClassName, p.Name, tostring(p.Color), tostring(z), tostring(p.CFrame)) end
		end
	end
	for _, p in ws.Fx:GetChildren() do if p:IsA("BasePart") and p.Transparency < 0.985 then fx += 1 end end
	table.insert(busy, fx)
	if GLARE then
		for _, p in all do
			if p.ClassName == "Part" and p.Shape.Name == "Block" and p.Material.Name == "Neon" and p.Transparency < 0.85 and not p:GetAttribute("Mesh") and not p:FindFirstChildOfClass("SpecialMesh") then
				local d = { p.Size.X, p.Size.Y, p.Size.Z }
				table.sort(d)
				if d[2] > 0.45 and d[3] / d[2] < 2.6 and (p.CFrame.Position - eye).Magnitude < 160 then
					local k = born[E.idOf(p)] or p:GetFullName()
					local g = GLARE.box[k] or { n = 0, size = 0, tr = 1 }
					g.n += 1; g.size = math.max(g.size, d[2]); g.tr = math.min(g.tr, p.Transparency); GLARE.box[k] = g
				end
			end
		end
		local sum = 0
		for _, l in lamps do local p = l.Parent; if l.Enabled and p and p:IsA("BasePart") and (p.CFrame.Position - eye).Magnitude < 120 then sum += l.Brightness * math.min(1, l.Range / 30) end end
		GLARE.lamp = math.max(GLARE.lamp, sum)
		for _, b in beams do if b.Enabled and b.LightEmission > 0.5 then GLARE.bright = math.max(GLARE.bright, b.Brightness) end end
	end
	peakFx, peakBits = math.max(peakFx or 0, fx), math.max(peakBits or 0, live)
	peakBeams = math.max(peakBeams or 0, #beams)
	table.insert(chunks, buffer.readstring(buf, 0, stop))
	return n
end

local most, mostP = 0, 0
local function run(from, till, each)
	local Lt = game:GetService("Lighting")
	if not Lt:FindFirstChildOfClass("Atmosphere") then
		-- в игре её ставит Main.client, без неё ночь не затемнит небо
		local air = roblox.Instance.new("Atmosphere")
		air.Haze, air.Parent = 0, Lt
	end
	E.day = E.day or { math.max(0.01, Lt.Brightness), math.max(0.01, lum(Lt.OutdoorAmbient)) }
	local t0, nextAt = E.now, from
	while E.now - t0 < till do
		tick(1 / math.max(60, FPS)) -- FPS=240: плавно для замедленного показа
		if each then each(E.now - t0) end
		if E.now - t0 >= nextAt - 1e-6 then
			nextAt += 1 / FPS
			local n = record()
			most, mostP = math.max(most, n[1]), math.max(mostP, n[2])
		end
	end
end
if process.env.KIT then
	-- KIT=ThunderMesh: существо со своими суставами (дух, туча) в покое, со всех сторон
	local Kit, Data = E.req(S.MeshKit), E.req(S[process.env.KIT])
	Kit.load(process.env.KIT, Data)
	local at = { torso = V3.new(0, 0, 0) }
	for _ = 1, 4 do for _, f in Data.build.follow do if at[f.of] then at[f.name] = at[f.of] + f.at end end end
	rig.model.Parent = nil
	local lo, hi = math.huge, -math.huge
	for _, k in Kit.kits[process.env.KIT] do
		local y = (at[k.joint] + k.at).Y
		lo, hi = math.min(lo, y - k.size.Y / 2), math.max(hi, y + k.size.Y / 2)
	end
	local far, mid = math.max(12, (hi - lo) * 2.1), (hi + lo) / 2
	for _, k in Kit.kits[process.env.KIT] do
		local p = k.part:Clone()
		p.Material = k.finish == "matte" and E.env.Enum.Material.SmoothPlastic or E.env.Enum.Material.Neon
		p.Size, p.CFrame, p.Parent = k.size, CF.new(V3.new(80, 1005 - mid, 0) + at[k.joint] + k.at), Fx.folder
	end
	cam.FieldOfView = 36
	run(0, 1, function(t)
		local a = t * math.pi * 2
		cam.CFrame = CF.lookAt(V3.new(80 + math.sin(a) * far, 1005.5, -math.cos(a) * far), V3.new(80, 1005, 0))
	end)
elseif WHAT == "model" or WHAT == "sheet" then
	-- EYE=bust|full: портрет для меню той же камерой, что в Ui.portrait, без пола (макет ui вклеивает такие картинки, папка HEROPICS)
	local SHOT = EYE == "bust" and { V3.new(2.2, 5.2, -8.2), V3.new(0, 4.5, 0) } or EYE == "full" and { V3.new(3.4, 4.6, -13), V3.new(0, 3.3, 0) }
	if SHOT and SIZE > 1.3 then SHOT = EYE == "bust" and { V3.new(2.6, 5.4, -9.6), V3.new(0, 4.3, 0) } or { V3.new(4, 5.4, -15.4), V3.new(0.7, 4.1, 0) } end
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color, fl.Transparency = V3.new(60, 1, 60), CF.new(0, 999.5, 0), C3.fromHex("6F7F88"), SHOT and 1 or 0; fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 36
	for _ = 1, 60 do tick(1 / 60) end
	local k = SIZE
	if WHAT == "sheet" then
		-- вид: откуда, куда, угол камеры, скорость героя. Портрет: та же камера, что в Ui.luau
		local dt = 1 / 60
		for _, v in {
			{ V3.new(-4.4, 4.6, -12.2), V3.new(0, 2.9, 0), 36, 0 }, { V3.new(0, 3.4, -13), V3.new(0, 2.9, 0), 36, 0 },
			{ V3.new(13, 3.6, 0), V3.new(0, 2.9, 0), 36, 0 }, { V3.new(3.6, 4.6, 12.4), V3.new(0, 2.9, 0), 36, 0 },
			{ V3.new(-1.2, 4.9, -6), V3.new(0, 4.5, 0), 26, 0 }, { V3.new(2.2, 5.2, -8.2), V3.new(0, 4.5, 0), 30, 0 },
			{ V3.new(-8, 4.2, -10), V3.new(0, 2.9, 0), 36, 22 }, { V3.new(8, 6, 10), V3.new(0, 2.9, 0), 36, 22 },
		} do
			speed = v[4]
			-- бежит по-настоящему, чтобы плащ и ленты отставали
			for _ = 1, 50 do feet += V3.new(0, 0, -speed * dt); base = feet.Position; tick(dt) end
			cam.FieldOfView = v[3]
			cam.CFrame = CF.lookAt(base + v[1] * k, base + v[2] * k)
			record()
		end
	elseif SHOT then run(0, 0.05, function() cam.FieldOfView = 30; cam.CFrame = CF.lookAt(base + SHOT[1] * k, base + SHOT[2] * k) end)
	else run(T0 or 0, T1 or 1, function(t)
		local a = -0.35 + t / (T1 or 1) * math.pi * 2
		local far = EYE == "far" and 17 or 13
		cam.CFrame = CF.lookAt(base + V3.new(math.sin(a) * far * k, 4.6 * k, -math.cos(a) * far * k), base + V3.new(0, (EYE == "far" and 4.2 or 3.3) * k, 0))
	end) end
elseif WHAT == "gate" then
	-- яма в породе: пол, задняя стена и по камню между входами. Открыты перед, верх и правый бок
	local ranks = {}
	for r in (process.env.RANKS or "1,2,4,5,6"):gmatch("%d+") do table.insert(ranks, tonumber(r)) end
	cells[0] = {}
	local layer = C3.fromHex(process.env.ROCK or "8C7A5C")
	local function rock(x, y, z)
		local b = E.env.Instance.new("Part")
		b.Size, b.CFrame, b.Color = V3.new(1, 1, 1) * CELL, CF.new(x * CELL, 1003 + y * CELL, z * CELL), layer:Lerp(C3.new(), 0.05 + 0.08 * ((x * 7 + z * 13 + y * 5) % 3))
		b.Parent = ground
	end
	local n = #ranks
	for x = -1, n * 2 do for z = -2, 2 do rock(x, -1, z) end; for y = 0, 1 do rock(x, y, -1) end end
	local nest = ws
	for _, name in { "Plots", "Plot1", "Blocks" } do local f = E.env.Instance.new("Folder"); f.Name = name; f.Parent = nest; nest = f end
	nest.Parent:SetAttribute("World", tonumber(process.env.WORLD or 1)) -- WORLD=2: маска пустого вместо черепа
	for i, r in ranks do
		local p = E.env.Instance.new("Part")
		p.Name, p.Size, p.CFrame, p.Color = "B", V3.new(1, 1, 1) * CELL, CF.new((i - 1) * 2 * CELL, 1003, 0), layer:Lerp(C3.fromHex("17131F"), 0.45)
		p:SetAttribute("rank", r); p:SetAttribute("open", 1 + (EYE == "below" and 4 or 8) + 16)
		local l = E.env.Instance.new("PointLight"); l.Color, l.Range, l.Brightness, l.Parent = Heroes.Rarities[r].color, 22 + r * 2, 2.4, p
		p:AddTag("Gate")
		p.Parent = nest
	end
	feet = CF.lookAt(V3.new((n - 1) * CELL + 6, 1000, 7), V3.new((n - 1) * CELL + 6, 1000, 20))
	cam.FieldOfView = 40
	run(T0 or 0, T1 or 2, function(t)
		local c = V3.new((n - 1) * CELL, 1003.4, 0)
		local far = 12 + n * 8
		local e = EYE == "top" and V3.new(4, far, far * 0.45) or EYE == "side" and V3.new(far * 0.75, 5, far * 0.75) or EYE == "front" and V3.new(0, 1.5, far) or EYE == "below" and V3.new(4, -far * 0.6, far * 0.7) or V3.new(far * 0.35, far * 0.42, far * 0.85)
		cam.CFrame = CF.lookAt(c + e, c)
		Fx.Gates.step(1 / 60, c)
	end)
elseif WHAT == "break" then
	-- обвал: яма 7x7, в неё бьёт большой удар, вход в данж падает на дно (сервер настоящий). EYE=near: один блок и трещины
	local Mine = E.req(game.ServerScriptService.Server.Mine)
	if not ws:FindFirstChild("Plots") then local f = E.env.Instance.new("Folder"); f.Name = "Plots"; f.Parent = ws end
	local m = Mine.new(E.player, 8, { gateInfo = function() return 5, false end })
	m:setWorld(tonumber(process.env.WORLD or 2))
	E.req(S.Props).shrine()
	for y = -3, 90 do table.insert(m.gateYs, y) end
	local hero = table.clone(Heroes.List[1]); hero.rarity = tonumber(process.env.RANK or 4)
	local k = Mine.key(4, 3, 4)
	m.cells[k] = { x = 4, y = 3, z = 4, k = k, hp = 1, max = 1, kind = "gate", hero = hero }
	for y = 0, 2 do for x = 1, 7 do for z = 0, 7 do local c = m:get(x, y, z); if c and c.kind ~= "gate" then m:remove(c) end end end end
	m.cut, m.cutAt = {}, nil
	local at, done = m:pos(4, 4, 4), false
	feet = CF.lookAt(m:pos(4, 2, 1) - V3.new(0, 3, 0), m:pos(4, 2, 4) - V3.new(0, 3, 0))
	rig = nil
	local function show(out) if #out == 0 then return end; local l = {}; for _, b in out do table.insert(l, { b.pos, b.color }) end; Fx.Crumble.burst(l, at + V3.new(0, 20, 0), #l, function() return E.env.Enum.Material.Slate end) end
	run(T0 or 0, T1 or 3, function(t)
		if t > 0.3 and not done then
			done = true
			local out = {}
			for y = 3, 7 do for x = 1, 7 do for z = 1, 7 do
				local c = m:get(x, y, z)
				if c and c.kind ~= "gate" and (x - 4) ^ 2 + (z - 4) ^ 2 + (y - 3) ^ 2 * 0.5 < 11 and not (x == 2 and z == 4 and y == 4) then m:damage(c, 1e18, out) end
			end end end
			show(out)
		end
		show(m:settle({})); if m.deco.Parent then m.deco.Parent = nil end
		cam.CFrame = CF.lookAt(at + V3.new(9, 27, 25), at + V3.new(0, -5, 0))
		Fx.Gates.step(1 / 60, at)
	end)
elseif WHAT == "pit" then
	-- World Splitter на настоящей делянке с настоящей шахтой сервера: python3 tools/film.py Hodrek pit имя. EYE=play|side|top|in, DUG=2: сколько раз уже бил, AIMY=-30: целит вниз, TURN=градусы, потом он прыгает в разлом
	local Mine, B = E.req(game.ServerScriptService.Server.Mine), E.req(S.Balance)
	for _, c in ground:GetChildren() do c:Destroy() end
	if not ws:FindFirstChild("Plots") then local f = E.env.Instance.new("Folder"); f.Name = "Plots"; f.Parent = ws end
	local wn = tonumber(process.env.WORLD or 1)
	local m = Mine.new(E.player, 8, { gateInfo = function() return 5, false end })
	m:setWorld(wn)
	for y = -3, 90 do table.insert(m.gateYs, y) end
	local W = E.req(S.Worlds)
	-- первый целый блок под точкой
	local function under(o)
		local x, _, z = m:cellAt(o)
		for y = math.max(0, math.ceil((m.org.Y - o.Y) / CELL - 0.01)), 60 do
			local c = m.cells[Mine.key(x, y, z)]
			if x < 0 or z < 0 or x > 8 or z > 8 then return m.org.Y, nil end
			if c and c.open then return m.org.Y - y * CELL, c.part end
		end
		return m.org.Y - 400, nil
	end
	E.floorAt, E.groundPart = function(o) return (under(o)) end, function(o) local _, p = under(o); return p end
	local turn = CF.Angles(0, math.rad(tonumber(process.env.TURN or 0)), 0)
	local way = turn:VectorToWorldSpace(V3.new(0, 0, -1))
	local sk, hp = B.mining(hero.skills[2]), nil
	local function cast(at)
		local o = at + V3.new(0, 3, 0)
		local sh = Shapes.make("splitter", sk.radius, o, process.env.AIMY and o + V3.new(0, tonumber(process.env.AIMY), 0) + way * 2 or o + way * 40, E.Random.new(2), sk.len, sk)
		return m:fit(sh), Shapes.stand("splitter", o, sh)
	end
	local p0 = m:pos(4, 0, 4) + V3.new(0, 3, 0) - way * 20
	for _ = 1, tonumber(process.env.DUG or 0) do
		local sh, stand, ahead = cast(p0)
		for _, one in Shapes.strikes(sh) do m:damageShapes(one.shapes, 0, {}, nil, stand, ahead) end
		p0 += way * 12; p0 = V3.new(p0.X, under(p0 + V3.new(0, 1, 0)), p0.Z)
	end
	feet = CF.lookAt(p0, p0 + way)
	for _ = 1, 30 do tick(1 / 60) end
	local wind = Shapes.delay("splitter")
	local sh, stand, ahead = cast(p0)
	Fx.blade(rig, "splitter", sh, wind, HERO, "w2", true)
	E.task.delay(wind, Fx.burst, sh, Heroes.Elements[hero.element], "splitter", HERO, "s2", true)
	local all = 0
	local LAG = tonumber(process.env.LAG or 0.05) -- сервер узнал и ответил позже
	for _, one in Shapes.strikes(sh) do E.task.delay(wind + one.t + LAG, function()
		local out = {}
		m:damageShapes(one.shapes, 1, out, nil, stand, ahead)
		all += #out
		local l = {}
		for _, b in out do table.insert(l, { b.pos, b.color }) end
		if l[1] then Fx.Crumble.burst(l, p0, #l, function(q) return W.layerAt(wn, math.max(0, math.floor((m.org.Y - q.Y) / CELL))).mat end) end
	end) end
	local vel, pos = 0, p0
	local back = V3.new(-way.Z, 0, way.X)
	local top0 = m:pos(4, 0, 4) + V3.new(0, 3, 0)
	run(T0 or 0, T1 or 5.5, function(t)
		if t > 3 then -- побежал и прыгнул
			local nx = pos + way * (t < 4.3 and 18 / 60 or 0)
			local x, y1, z = m:cellAt(nx + way * 2 + V3.new(0, 1, 0))
			if y1 < 0 or m.cells[Mine.key(x, y1, z)] == false then pos = nx end -- упёрся в стену
			local y = under(V3.new(pos.X, pos.Y + 1, pos.Z))
			if vel == 0 and t < 3.05 then vel = 40 end
			vel -= 120 / 60
			local ny = pos.Y + vel / 60
			if ny < y then ny, vel = y, 0 end
			pos = V3.new(pos.X, ny, pos.Z)
			rig.inAir = ny > y + 0.3
			feet = CF.lookAt(pos, pos + way)
		end
		local head = pos + V3.new(0, 5, 0)
		if EYE == "side" then cam.CFrame = CF.lookAt(top0 + back * 52 + V3.new(0, 42, 0) - way * 14, top0 + V3.new(0, -8, 0))
		elseif EYE == "top" then cam.CFrame = CF.lookAt(top0 + V3.new(0, 75, 0) - way * 22, top0)
		elseif EYE == "in" then cam.CFrame = CF.lookAt(head - way * 9 + V3.new(0, 19, 0) + back * 3, head + way * 9 - V3.new(0, 9, 0))
		else cam.CFrame = CF.lookAt(head - way * 17 + V3.new(0, 9, 0) + back * 3, head + way * 16 - V3.new(0, 5, 0)) end
	end)
	print("BLOCKS", all, "fell", math.floor(p0.Y - pos.Y), "left", Fx.Splitter.count())
elseif WHAT == "mine" then
	-- настоящая шахта: колодец, руды в стенах строит client/Ores, как в игре. WORLDS=3: какой мир, DEEP=20: глубина, ORE=0.055: доля руды (в игре Balance.OreChance)
	local W = E.req(S.Worlds)
	local wn, deep, half = tonumber(process.env.WORLDS or 1), tonumber(process.env.DEEP or 30), 2
	local nest = ws
	for _, name in { "Plots", "Plot1", "Blocks" } do local f = E.env.Instance.new("Folder"); f.Name = name; f.Parent = nest; nest = f end
	cells[0] = {}
	local r = E.Random.new(tonumber(process.env.SEED or 4))
	for y = 0, 5 do
		local layer = W.layerAt(wn, deep + 5 - y)
		for x = -half - 1, half + 1 do for z = -half - 1, half + 1 do
			local wall = math.abs(x) > half or math.abs(z) > half
			if (wall or y == 0) and z > -half - 1 then
				local p = E.env.Instance.new("Part")
				p.Name, p.Size, p.CFrame, p.Material = "B", V3.new(1, 1, 1) * CELL, CF.new(x * CELL, 997 + y * CELL, z * CELL), layer.mat
				p.Color = layer.color:Lerp(C3.new(), r:NextNumber() * 0.14)
				local ore, open = nil, (x == -half - 1 and 1 or 0) + (x == half + 1 and 2 or 0) + (y == 0 and not wall and 8 or 0) + (z == half + 1 and 32 or 0)
				if r:NextNumber() < tonumber(process.env.ORE or 0.3) and open > 0 then ore = W.List[wn].ores[r:NextInteger(1, 5)] end
				if ore then
					p.Color = p.Color:Lerp(ore.color, 0.14)
					p:SetAttribute("ore", ore.id); p:SetAttribute("open", open); p:SetAttribute("k", x * 9 + y * 81 + z + 500)
					p:AddTag("Ore"); p.Parent = nest
					local q = p:Clone(); q.Parent = ground
				else p.Parent = ground end
			end
		end end
	end
	feet = CF.lookAt(V3.new(3, 1000, 4), V3.new(-8, 1000, 12))
	cam.FieldOfView = 58
	run(T0 or 0, T1 or 2, function(t)
		local c = V3.new(0, 1006, 3)
		if EYE == "down" then cam.CFrame = CF.lookAt(V3.new(0, 1034, -14), V3.new(0, 1000, 3)) else cam.CFrame = CF.lookAt(V3.new(-2, 1019, -22), c) end
		Fx.Ores.step(1 / 60, c)
	end)
elseif WHAT == "charm" then
	-- эффект пассивки именной реликвии: EV=snap|flow|encore|bolt|burn|heat|bend|pull|double|sprout|quake|crack|weight
	local root = E.env.Instance.new("Part"); root.CFrame = feet * CF.new(0, 3, 0)
	local ev, at = process.env.EV or "snap", V3.new(4, 1002, -6)
	local arg = ev == "bolt" and { at, at + V3.new(-9, 0, -4), at + V3.new(5, 0, -8), at + V3.new(-3, 0, -13) } or (ev == "quake" or ev == "crack") and { at + V3.new(0, -2, -3), 9, 10 } or at
	if ev == "heat" then arg = root.CFrame.Position elseif ev == "weight" then arg = 1 end
	local fired
	cam.FieldOfView = 46
	for _ = 1, 40 do tick(1 / 60) end
	run(0, T1 or 0.6, function(t)
		if not fired and t >= 0.05 then fired = true; rig:punch(); Fx.Charms.play(ev, arg, root) end
		cam.CFrame = CF.lookAt(V3.new(-15, 1010, 6), V3.new(2, 1002, -4))
	end)
elseif WHAT == "will" then
	-- воля: EV=iron|seer|king|both|dodge|help|wake (wake: пробуждение героя в мире 2). KING=mine: ломает блоки, KING=boss: среди врагов сильный, иначе только солдаты. EYE=far|side|front|near
	-- both: Iron Will и сразу King's Will, потом удары
	local root = E.env.Instance.new("Part"); root.CFrame = feet * CF.new(0, 3, 0); root.Parent = ws
	local ev, done = process.env.EV or "iron", {}
	if process.env.COLOR then Fx.Wills.tint(1, C3.fromHex(process.env.COLOR)) end -- COLOR=FF3A4C: обводка Iron Will
	local function get() return root end
	local function rigOf() return rig end
	local foes = {}
	if (ev == "king" or ev == "both" or ev == "seer") and process.env.KING ~= "mine" then
		for i, q in { { "rifle", -7, -9 }, { "saber", 3, -12 }, { "gunner", 10, -5 } } do
			local r = Rig.new({ beast = q[1], mesh = E.req(S.Foes).List[q[1]].mesh }, Heroes.Elements[hero.element], 1.1)
			r.model.Parent = ws
			mobs[i] = { rig = r, at = CF.lookAt(base + V3.new(q[2], 0, q[3]), base) }
			foes[i] = { rig = r, pos = base + V3.new(q[2], 0, q[3]), scale = 1.1 }
		end
		if process.env.KING == "boss" then
			local h = Heroes.ById.Hodrek
			local r = Rig.new(h.look, Heroes.Elements[h.element], 1.6)
			r.model.Parent = ws
			local at = base + V3.new(1, 0, -24)
			mobs[4] = { rig = r, at = CF.lookAt(at, base) }
			foes[4] = { rig = r, pos = at, scale = 1.6, boss = true }
		end
	end
	local function once(k, t, at, f) if t >= at and not done[k] then done[k] = true; f() end end
	cam.FieldOfView = 46
	for _ = 1, 40 do tick(1 / 60) end
	run(T0 or 0, T1 or 1.6, function(t)
		root.CFrame = feet * CF.new(0, 3, 0)
		once("go", t, 0.05, function()
			if ev == "help" then rig:show("down", 25); Fx.Rescue.down(1, "Diver_77", get, 25, false)
			elseif ev == "dodge" then Fx.Wills.play(1, "seer", 20, get, rigOf, nil, true)
			elseif ev == "king" or ev == "both" then
				if ev == "both" then Fx.Wills.play(1, "iron", 12, get, rigOf, nil, true) end
				Fx.Wills.play(1, "king", process.env.KING == "mine" and { blocks = { V3.new(6, 1003, 0), V3.new(-6, 1003, 0), V3.new(0, 1003, -6), V3.new(6, 1003, -6), V3.new(-6, 1003, -6), V3.new(6, 1009, 0), V3.new(-6, 1009, 0) } } or { stun = 5, ids = process.env.KING == "boss" and { 1, 2, 3, 4 } or { 1, 2, 3 } }, get, rigOf, foes, true)
			else Fx.Wills.play(1, ev, ev == "iron" and 12 or 20, get, rigOf, foes, true) end
		end)
		if ev == "king" or ev == "both" then for i, m in mobs do m.rig.felled = i < 4 and t > 0.2 and t < 5.05 and 1 or 0 end end
		if (ev == "iron" or ev == "both" or ev == "king") and t > 1.6 then for i = 0, 5 do once("hit" .. i, t, 1.7 + i * 0.3, function() rig:punch(); Fx.Wills.impact(1, base + V3.new(1.5, 3, -5)) end) end end
		if ev == "dodge" then for i = 1, 3 do once("d" .. i, t, 0.9 + i * 0.6, function()
			local from = root.CFrame.Position
			local to = from + (i == 1 and V3.new(11, 0, -3) or i == 2 and V3.new(-14, 0, -8) or V3.new(3, 0, 11))
			feet = CF.lookAt(to - V3.new(0, 3, 0), base + V3.new(0, 0, -40)); root.CFrame = feet * CF.new(0, 3, 0)
			Fx.Wills.dodge(1, 10 - i, get, rigOf, from, to, true)
		end) end end
		if ev == "help" then
			if t > 1 then Fx.Rescue.aid(1, math.min(1, (t - 1) / 2), 24 - t, 1) end
			once("up", t, 3.05, function() Fx.Rescue.up(1, true); rig:show("rise") end)
		end
		local far = EYE == "far" and 2 or 1
		cam.CFrame = EYE == "side" and CF.lookAt(base + V3.new(17, 6, 0), base + V3.new(0, 3.4, 0)) or EYE == "front" and CF.lookAt(base + V3.new(6, 4.6, -13), base + V3.new(0, 3.2, 0)) or EYE == "near" and CF.lookAt(base + V3.new(3.2, 3.8, -6), base + V3.new(0, 3.2, 0)) or CF.lookAt(base + V3.new(-7, 8, 17) * far, base + V3.new(0, 3.4, 0))
	end)
elseif WHAT == "ui" then
	-- меню игры с придуманным сохранением: EYE=forge|heroes|dig. Это макет: шрифты, скругления и прокрутка не как в Roblox
	local Ui = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Ui)
	local W, R = E.req(S.Worlds), E.req(S.Relics)
	rig = nil
	Ui.init(function() end)
	local ores, heroes = {}, {}
	-- LOOT=iron,seer,crown: какие сокровища есть и надеты
	local HAVE, ON = {}, {}
	for _, id in (process.env.LOOT or ""):split(",") do if id ~= "" then HAVE[id], ON[id] = true, true end end
	for i, o in W.List[1].ores do ores[o.id] = ({ 412, 96, 31, 9, 2 })[i] end
	for i, o in W.List[2].ores do ores[o.id] = ({ 120, 14, 3, 1, 0 })[i] end
	for i, h in Heroes.List do heroes[h.id] = { l = 12 + i, s = i % 4, r = { atk = R.List[2].id, hp = R.List[3] and R.List[3].id }, sig = i % 3 == 0 and 0 or i % 3 } end
	heroes[HERO].sig = tonumber(process.env.SIG or 2)
	Ui.setState({ coins = 48200, ores = ores, relics = {}, heroes = heroes, equipped = HERO, rolled = true, world = tonumber(process.env.WORLD) or 1, shards = tonumber(process.env.SHARDS) or 0, unlocked = 2, best = { 100, 12 }, cleared = 7, passes = {}, slot = 1, shop = {}, wear = {}, boosts = {}, costume = {}, loot = HAVE, worn = ON, ink = process.env.COLOR or E.req(S.Balance).Wills.iron.color })
	Ui.setDepth(37)
	-- WORLD=2 SHARDS=1: осколок мира 2, WOKE=1: герой уже пробуждён, EYE=awaken: вопрос перед пробуждением
	if process.env.WOKE then heroes[HERO].woke = true end
	if EYE == "awaken" then Ui.askAwaken(HERO) end
	-- EYE=gate: вход в данж, roll: первый призыв, reveal: новый герой, clear: мир пройден
	if EYE == "gate" then Ui.showGate(1, { rarity = process.env.RARITY or "Epic", power = 486, need = 540 }, print)
	elseif EYE == "roll" then Ui.askRoll() elseif EYE == "reveal" then Ui.reveal(HERO, "HERO FREED!", "New hero! Play as " .. HERO .. " or keep digging", "AWESOME") elseif EYE == "clear" then Ui.worldClear(1) end
	if EYE == "found" then Ui.treasure({ (next(HAVE)) }) elseif EYE == "down" then
		-- бой с мировым боссом: выбили, помощник рядом
		Ui.dungeon(true); Ui.dungeonHp(0, 480); Ui.dungeonWave({ text = "PHASE 2 / 3" }); Ui.bossBar("MORROW, THE CRIMSON KING", 41200, 90000, C3.fromHex("E3263F")); Ui.fallen(18, 0.4, tonumber(process.env.HELP or 0))
	elseif EYE == "fist" then -- кулак из окна мастера чернил: то, что видит камера его ViewportFrame
		local Kit, Props = E.req(S.MeshKit), E.req(S.Props)
		Kit.load("MapInkMesh", E.req(S.MapInkMesh))
		for _, k in Kit.kits.MapInkMesh or {} do Props.models[k.joint] = k end
		Ui.toggle("ink")
	elseif EYE == "evolve" then -- EVO=card: окно эволюции, done: герой уже эволюционировал, play: превращение (T1=5), lock: кнопка G под замком, full: всего хватает
		local how = process.env.EVO or "card"
		if how == "play" then heroes[HERO].evo = true; E.task.spawn(Ui.evolve, HERO)
		elseif how ~= "lock" then
			if how == "done" then heroes[HERO].evo = true end
			if how == "full" then ores.seacrystal, ores.abyss = 8, 4; Ui.state.coins = 148000; HAVE.mask = true end
			Ui.toggle("heroes")
			for _ = 1, 12 do Ui.step(1 / 60) end -- иконки должны собраться до нажатия
			if how ~= "done" then
				for _, k in E.player.PlayerGui:GetDescendants() do
					if k:IsA("TextLabel") and k.Text == "EVOLVE" and k.Parent.Parent:IsA("ScrollingFrame") then E.sig(k.Parent, "Activated"):Fire(); break end
				end
			end
		end
	elseif EYE == "merchant" or EYE == "shop" or EYE == "worlds" or EYE == "forge" or EYE == "heroes" or EYE == "loot" or EYE == "ink" then Ui.toggle(EYE) elseif EYE ~= "awaken" then
		if HAVE.iron then Ui.willCd("iron", 45, 12); Ui.willCd("seer", 60, 20); Ui.willLeft("seer", 7) end
		for i, o in W.List[1].ores do if i < 5 then Ui.loot(o.id, o.name, o.color:Lerp(C3.new(1, 1, 1), 0.55), 5 - i) end end
		Ui.charm("count", 4); Ui.charm("verse", 3)
	end
	-- большой экран закрывает игру, а макет рисует надписи поверх всего: убираем лишнее
	if EYE == "roll" or EYE == "reveal" or EYE == "clear" or EYE == "found" or EYE == "awaken" or process.env.EVO == "play" then
		for _, k in E.player.PlayerGui.DigUi:GetDescendants() do if k:IsA("Frame") and k.ZIndex == 50 then for _, o in k.Parent:GetChildren() do if o:IsA("GuiObject") and o ~= k then o.Visible = false end end end end
	end
	if EYE == "bars" then
		-- полоски в бою: босс вышел, удары, лечение, мало здоровья. CURSE=stun,poison: карточки порчи
		for k in (process.env.CURSE or ""):gmatch("%a+") do Ui.curse(k, 9) end
		local boss, my, i = 1, 1, 0
		Ui.dungeon(true); Ui.dungeonHp(480, 480, true)
		Ui.dungeonWave({ text = process.env.FACE and "PHASE 1 / 3" or "" })
		if process.env.FACE then Ui.bossLook(nil, process.env.FACE, C3.fromHex("E3263F"), { 0.7, 0.4, 0.15 }) else Ui.bossLook("Rukko", nil, Heroes.Rarities[Heroes.ById.Rukko.rarity].color, { 0.62, 0.3 }) end
		local name, color = process.env.FACE and "MORROW, THE CRIMSON KING" or "RUKKO", process.env.FACE and C3.fromHex("E3263F") or Heroes.Elements[Heroes.ById.Rukko.element][1]
		Ui.bossBar(name, 90000, 90000, color)
		local plan = { { 1, function() boss = 0.86; my = 0.8 end }, { 1.5, function() boss = 0.66; my = 0.42 end }, { 2.2, function() my = 0.7; Ui.bossShield(true) end }, { 3, function() boss = 0.5; my = 0.18; Ui.bossShield(false) end } }
		run(0, 4, function(t)
			while plan[i + 1] and t >= plan[i + 1][1] do i += 1; plan[i][2](); Ui.dungeonHp(480 * my, 480); Ui.bossBar(name, 90000 * boss, 90000, color) end
			if process.env.NEXT and t < 3 then Ui.foresee(process.env.NEXT, 3 - t) end -- NEXT="DECK CUTTER": плашка Seer's Will
			Ui.step(1 / 30); cam.CFrame = CF.lookAt(V3.new(0, 1003, 40), V3.new(0, 1003, 0))
		end)
	else
		local view = EYE == "fist" and E.player.PlayerGui:FindFirstChild("InkFist", true)
		run(0, (view or process.env.EVO == "play") and T1 or 0.05, function()
			Ui.step(1 / 60); cam.CFrame = CF.lookAt(V3.new(0, 1003, 40), V3.new(0, 1003, 0))
			if view then
				local box = ws.Fx:FindFirstChild("FistView") or E.env.Instance.new("Folder"); box.Name, box.Parent = "FistView", ws.Fx
				box:ClearAllChildren()
				for _, p in view:GetChildren() do if p:IsA("BasePart") then p:Clone().Parent = box end end
				local eye = view:FindFirstChildOfClass("Camera"); cam.CFrame, cam.FieldOfView = eye.CFrame, eye.FieldOfView
				for _, g in E.player.PlayerGui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
			end
		end)
	end
elseif WHAT == "ores" or WHAT == "relics" or WHAT == "gear" or WHAT == "loot" or WHAT == "wares" then
	-- витрина. Руды: блок породы своего слоя, находка на передней грани. Реликвии: на подставке
	local Tr, W = E.req(S.Trinkets), E.req(S.Worlds)
	local ICON, PHONE = process.env.ICON, process.env.TOUCH and Tr.Phone or nil
	local shelf = E.env.Instance.new("Folder"); shelf.Name = "Shelf"; shelf.Parent = ws
	rig = nil -- героя в кадре нет
	local list, cols = {}, 5
	local FACE = CF.Angles(0, math.pi, 0) -- солнце светит со стороны -Z: витрину ставим к нему лицом
	if WHAT == "ores" then
		for w in (process.env.WORLDS or "1,2,3,4,5"):gmatch("%d+") do for _, o in W.List[tonumber(w)].ores do table.insert(list, o) end end
	else
		if WHAT == "wares" then
			for _, id in Tr.Wares do table.insert(list, { id = id }) end
		elseif WHAT == "loot" then
			-- сокровища мировых боссов: знаки воль и вещи
			for _, t in E.req(S.Treasures).List do table.insert(list, t) end
			table.insert(list, E.req(S.Treasures).Shard)
			for _, t in E.req(S.Treasures).Evo do table.insert(list, t) end -- вещи для эволюции последние
			if process.env.ONLY then list = { E.req(S.Treasures).ById[process.env.ONLY] }; cols = 1 end -- ONLY=shard: одна вещь крупно
		elseif WHAT == "gear" then
			-- обычные реликвии: ряд это вид (как в Relics.Slots), столбик это мир
			local R = E.req(S.Relics)
			for _, slot in R.Slots do for w = 1, #W.List do table.insert(list, R.ById[slot .. w]) end end
		else
			for _, h in Heroes.List do table.insert(list, h) end
		end
	end
	local STEP = ICON and 6.6 or WHAT == "ores" and 7.4 or 6.6
	local rows = math.ceil(#list / cols)
	for i, o in list do
		local x, y = ((i - 1) % cols - (cols - 1) / 2) * STEP, ((rows - 1) / 2 - (i - 1) // cols) * STEP
		local at = CF.new(-x, 1003 + y, 0) * FACE
		if WHAT == "ores" then
			local layer = W.layerAt(o.world, math.min(E.req(S.Config).Layers - 1, o.from + 4))
			if not ICON then
				local b = E.env.Instance.new("Part"); b.Size, b.CFrame, b.Color, b.Material = V3.new(6, 6, 6), at * CF.new(0, 0, -3), layer.color, layer.mat; b.Parent = shelf
			end
			Tr.build(shelf, Tr.ore(o.id, o.color, layer.color), ICON and at * CF.Angles(0.12, -0.2, 0) or at, 1, PHONE)
		else
			Tr.build(shelf, WHAT == "wares" and Tr.ware(o.id) or WHAT == "loot" and Tr.treasure(o.id) or Tr.relic(o.id), at * CF.Angles(0.18, ICON and -0.35 or -0.45, 0), 1, PHONE and Tr.PhoneRelic)
		end
	end
	print("parts", #shelf:GetDescendants(), "icons", #list, "cols", cols, "rows", rows, "step", STEP)
	cam.FieldOfView = 8
	run(0, 0.05, function()
		local h = rows * STEP / 2 / math.tan(math.rad(4)) * (ICON and 1 or 1.06)
		local c = V3.new(0, 1003, 0)
		cam.CFrame = CF.lookAt(c + (ICON and V3.new(0, 0, -h) or V3.new(h * 0.16, h * 0.14, -h)), c)
	end)
elseif WHAT == "forms" then
	-- все формы эффектов в ряд (Shared/Fx*Mesh). ONLY=splash,bolt: только эти, TILT=1.4: плоские лицом к камере
	local F, names = Fx.Forms, {}
	for k in Fx.Forms.names do if process.env.ONLY and not ("," .. process.env.ONLY .. ","):find("," .. k:gsub("%d", "") .. ",", 1, true) then continue end; if not k:find("mirror") or k == "mirror1" then table.insert(names, k) end end
	table.sort(names)
	rig.model.Parent = nil
	cam.FieldOfView = 40
	run(0, 0.05, function()
		if names.done then return end
		names.done = true
		for i, n in ipairs(names) do
			local h = F.take(n, C3.fromHex(n:find("crystal") and "FFFFFF" or "9FDCFF"), n:find("cloud") and E.env.Enum.Material.SmoothPlastic or E.env.Enum.Material.SmoothPlastic, 0)
			F.put(h, CF.new(((i - 1) % 7 - 3) * 2.5, 1006.5 - (i - 1) // 7 * 2.6, 0) * CF.Angles(tonumber(process.env.TILT) or n:find("fern") and 1.2 or n:find("pane") and 0.9 or 0.5, 0.4, 0), V3.new(1, n:find("pane") and 0.1 or n:find("fern") and 0.03 or 1, 1))
		end
		cam.CFrame = CF.lookAt(V3.new(0, 1003.5, 24), V3.new(0, 1002.8, 0))
	end)
elseif WHAT == "jab" then
	-- держит ЛКМ: удар каждые 0.28 с. Первые три стоя, дальше на бегу. Камера сбоку-спереди, EYE=side|front|back|play|near|top (play: издалека со спины, как в игре,
	-- near: то же ближе, top: сверху, когда копает вниз). STAND=1: не бежит, REST=1.5: сколько секунд в конце не бьёт, DOWN=1: бьёт блок под ногами
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color = V3.new(300, 1, 300), CF.new(0, 999.5, 0), C3.fromHex("6F7F88"); fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 40
	for _ = 1, 40 do tick(1 / 60) end
	local next, t1 = 0, T1 or 1.7
	run(T0 or 0, t1, function(t)
		if t >= next and t < t1 - (tonumber(process.env.REST) or 0.6) then next += 0.28; rig:punch(process.env.DOWN and feet.Position + V3.new(0, -4, -1.5) or nil) end
		speed = t > 0.84 and t < 5 and not process.env.STAND and 20 or 0
		feet += V3.new(0, 0, -speed / 60)
		local f = feet.Position
		local e = EYE == "side" and V3.new(12, 4, -2) or EYE == "back" and V3.new(4, 6, 10) or EYE == "front" and V3.new(0, 4, -13) or EYE == "play" and V3.new(5, 11, 21) or EYE == "near" and V3.new(1.5, 6.5, 12) or EYE == "top" and V3.new(0.5, 13, 6) or V3.new(-7, 4.4, -9)
		cam.CFrame = CF.lookAt(f + e * SIZE, f + V3.new(0, 3, -0.8) * SIZE)
	end)
elseif WHAT == "fight" then
	-- быстро прокапываемся до входа, дальше всё как в игре
	E.skipRigs = true
	E.saved = {
		coins = 0, ores = {}, relics = {}, equipped = PLAYER, rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = tonumber(process.env.CLEARED or 5), blocks = 0,
		heroes = { [PLAYER] = { l = 40, s = 0, r = {} } }, costume = { [PLAYER] = true },
		loot = { iron = true, seer = true, king = true }, worn = { iron = true, seer = true, king = true },
	}
	local Srv = game.ServerScriptService.Server
	E.run(Srv.Main)
	E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
	for _ = 1, 30 do E.step(0.1) end
	local Foes = E.req(S.Foes)
	local root, C2S = E.player.Character.HumanoidRootPart, game.ReplicatedStorage.C2S
	if process.env.FOES then
		local list = {}
		for k in process.env.FOES:gmatch("[^,]+") do table.insert(list, { kind = k:gsub("%+", ""), elite = k:find("%+") ~= nil or nil }) end
		Foes.wave = function() return list end
	end
	local made = require("./enter")(E, game, hero)
	E.skipRigs = false
	local WAVE = tonumber(process.env.WAVE or 1)
	made.wave = WAVE - 1
	if WAVE > 1 then made.hp = made.maxHp end
	-- пол зала под эффектами: шахты тут нет
	E.floorAt, E.floorY = nil, made.center.Y
	local c = made.center
	root.CFrame = CF.lookAt(c + V3.new(0, 3, 14), c + V3.new(0, 3, 0))
	tick = function(dt)
		E.freeze = true
		made.hp = made.maxHp
		E.step(dt)
	end
	local walk, castAt, k = process.env.WALK, 2.5, 0
	local lone
	local cut, lit
	-- WAVE=4 EYE=intro: появление босса его же камерой, ноль времени: начало появления. EYE=stage: то же сбоку, чтобы судить позы. EYE=cell: босс ждёт на помосте
	local INTRO = EYE == "intro" or EYE == "stage"
	if INTRO then
		for _ = 1, 1200 do if not Fx.Intro.playing() then tick(1 / 60) end end
		assert(Fx.Intro.playing(), "no intro")
	elseif EYE == "cell" then
		for _ = 1, 60 do tick(1 / 60) end
	end
	-- CURSE=stun|poison|soot|chain|disarm: солдат стоит без дела, порча уже на герое. EYE=near: камера ближе к герою, спереди
	local ill = process.env.CURSE
	run(T0 or 0, T1 or 10, function(t)
		local p = root.CFrame.Position
		if ill and next(made.mobs) then
			local _, m = next(made.mobs)
			for _, o in made.mobs do o.cd = 99; o.pos = c + V3.new(-4, 0, -6) end
			made.ill = made.ill or t
			if t > made.ill + 0.3 and made.ill >= 0 then made.ill = -1; made:curse(ill, m) end
			if made.ill >= 0 then walk = nil else walk = process.env.WALK end
		end
		if walk then
			local a = t * 0.75
			p = c + V3.new(math.sin(a) * 15, 3, math.cos(a) * 15)
			local ahead = V3.new(math.cos(a), 0, -math.sin(a))
			root.CFrame = CF.lookAt(p, p + ahead)
		end
		-- WILL=king WILLAT=3: игрок включает волю на этой секунде
		if process.env.WILL and not lit and t >= (tonumber(process.env.WILLAT) or 3) then lit = true; C2S:FireServer("will", process.env.WILL) end
		if made.boss and process.env.HP and not cut then cut = true; made.boss.hp = made.boss.max * tonumber(process.env.HP) + 1; made:hurtMob(made.boss, 1) end
		-- ACT=flurry|dash|roar: босс повторяет только это
		local b, act = made.boss, process.env.ACT
		if b and act then
			b.cd, b.flurryCd, b.dashCd = 99, act == "flurry" and b.flurryCd or 99, 99
			if t > (made.actAt or 3) and not (b.busy and made.time < b.busy) then
				made.actAt = t + 2
				if act == "flurry" then b.flurryCd = 0 elseif act == "dash" then b.dashCd = 0; b.pos = made:clampTo(p + V3.new(0, 0, -30)) else b.phase = 2; b.roar = true end
			end
		end
		if made.boss and not process.env.HP then made.boss.hp = made.boss.max end
		if process.env.SKILL and t > castAt then
			castAt = t + 2.2; k = k % 4 + 1
			local _, m = next(made.mobs)
			if m then C2S:FireServer("skill", k, m.pos) end
		end
		local mid, n = V3.new(0, 0, 0), 0
		for _, m in made.mobs do mid += m.pos; n += 1 end
		mid = n > 0 and mid / n or c
		if INTRO and Fx.Intro.playing() then
			if EYE == "stage" then local at = c + V3.new(0, 0, -30); cam.CFrame = CF.lookAt(at + V3.new(40, 13, 14), at + V3.new(0, 9, 0)); cam.FieldOfView = 50 end
		elseif EYE == "cell" then local at = c + V3.new(0, 0, -125); cam.CFrame = CF.lookAt(at + V3.new(-9, 9, 30), at + V3.new(0, 9, 0)); cam.FieldOfView = 55
		elseif EYE == "hall" then cam.CFrame = CF.lookAt(c + V3.new(0, 34, 118), c + V3.new(0, 14, -60)); cam.FieldOfView = 78
		elseif EYE == "top" then cam.CFrame = CF.lookAt(c + V3.new(0, 44, 30), c + V3.new(0, 0, 2))
		elseif EYE == "foe" then
			-- сбоку: и моб, и игрок
			lone = lone or select(2, next(made.mobs))
			local at = lone and lone.pos or c
			local q = (at + p - V3.new(0, 3, 0)) / 2
			local d = V3.new(at.X - p.X, 0, at.Z - p.Z); d = d.Magnitude > 1 and d.Unit or V3.new(0, 0, -1)
			camAim = camAim and camAim:Lerp(d, 0.05) or d
			cam.CFrame = CF.lookAt(q + V3.new(-camAim.Z, 0, camAim.X).Unit * 21 + V3.new(0, 10, 0), q + V3.new(0, 2.5, 0))
		elseif EYE == "near" then
			local d = root.CFrame.LookVector
			cam.CFrame = CF.lookAt(p + (walk and V3.new(-d.Z, 0, d.X) * 12 - d * 5 or d * 11 + V3.new(5, 0, 0)) + V3.new(0, 4.5, 0), p + V3.new(0, 0.8, 0)); cam.FieldOfView = 60
		elseif EYE == "boss" then local at = made.boss and made.boss.pos or c + V3.new(0, 0, -36); cam.CFrame = CF.lookAt(at + V3.new(10, 9, 22), at + V3.new(0, 5, 0))
		else
			local d = V3.new(mid.X - p.X, 0, mid.Z - p.Z)
			d = d.Magnitude > 1 and d.Unit or V3.new(0, 0, -1)
			camAim = camAim and camAim:Lerp(d, 0.05) or d
			cam.CFrame = CF.lookAt(p - camAim.Unit * 17 + V3.new(0, 12, 0), p + camAim.Unit * 8)
		end
	end)
elseif WHAT == "beast" then
	-- моб: стоит 0-0.8, идёт до 2, удар 2.2, боль 3.0, скилл 3.4, смерть 5
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color = V3.new(300, 1, 300), CF.new(0, 999.5, 0), C3.fromHex("B9A07A"); fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 40
	for _ = 1, 40 do tick(1 / 60) end
	local done = {}
	local function once(k, t, at, f) if t >= at and not done[k] then done[k] = true; f() end end
	run(T0 or 0, T1 or 6.5, function(t)
		speed = t > 0.8 and t < 2 and 10 or 0
		feet += V3.new(0, 0, -speed / 60)
		once("bite", t, 2.2, function() rig:punch() end)
		once("hurt", t, 3.0, function() rig:hurt(1) end)
		once("cast", t, 3.4, function() rig:act(0.7) end)
		once("shot", t, 4.1, function() rig:kick() end)
		once("die", t, 5, function() rig:die() end)
		local f = feet.Position
		cam.CFrame = CF.lookAt(f + V3.new(-6.5, 5, -10) * SIZE, f + V3.new(0, 2.4, 0) * SIZE)
	end)
elseif WHAT == "life" then
	-- прыжок с приземлением (0-0.8), боль (1.3), выход (1.8), победа (4.0): см. shared/Life
	local fl = E.env.Instance.new("Part"); fl.Size, fl.CFrame, fl.Color = V3.new(300, 1, 300), CF.new(0, 999.5, 0), C3.fromHex("6F7F88"); fl.Parent = ground; cells[0] = {}
	cam.FieldOfView = 40
	for _ = 1, 40 do tick(1 / 60) end
	local done = {}
	local function once(k, t, at, f) if t >= at and not done[k] then done[k] = true; f() end end
	run(T0 or 0, T1 or 7.4, function(t)
		local h = not process.env.SHOW and t < 0.8 and math.max(0, 60 * t - 75 * t * t) or 0
		feet = CF.new(base.X, base.Y + h, base.Z) * feet.Rotation; rig.inAir = h > 0
		once("hurt", t, 1.3, function() rig:hurt(1) end)
		if process.env.SHOW == "down" then
			-- выбит, лежит и поднялся
			once("down", t, 0.2, function() rig:show("down", 8) end)
			once("rise", t, 5, function() rig:show("rise") end)
			cam.CFrame = CF.lookAt(feet.Position + V3.new(-6, 4.4, -12) * SIZE, feet.Position + V3.new(0, 2.2, 0) * SIZE)
			return
		end
		once("enter", t, 1.8, function() rig:show("enter") end)
		once("win", t, 4.0, function() rig:show("win") end)
		local f = feet.Position - V3.new(0, h * 0.4, 0)
		cam.CFrame = CF.lookAt(f + V3.new(-6, 4.4, -12) * SIZE, f + V3.new(0, 3.1, 0) * SIZE)
	end)
elseif WHAT == "aura" then
	-- аура и горящий меч (client/Aura) на тёмной сцене. Камера и времена как в ролике владельца, 14.5 секунды по кругу
	local function wall(size, cf, color, mat) local p = E.env.Instance.new("Part"); p.Size, p.CFrame, p.Color, p.Material = size, cf, C3.fromHex(color), mat; p.Parent = ground; return p end
	local SLATE, NEON = E.env.Enum.Material.SmoothPlastic, E.env.Enum.Material.Neon
	for x = -9, 9 do for z = -9, 9 do wall(V3.new(6, 1, 6), CF.new(x * 6 + 2, 999.5, z * 6 + 1), (x + z) % 2 == 0 and "30366E" or "252A58", SLATE) end end
	for _, d in { V3.new(1, 0, 0), V3.new(-1, 0, 0), V3.new(0, 0, 1), V3.new(0, 0, -1), V3.new(0, 1, 0) } do wall(V3.new(1, 1, 1) * 400 - V3.new(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 398, CF.new(base + d * 190), "03030C", NEON) end
	feet = CF.lookAt(base, base + V3.new(0, 0, 1))
	local KEYS = {
		{ 0, 3.5, 3.6, 13, 3.5, 3.2 }, { 0.45, 5, 3.6, 12, 6, 3.3 }, { 0.9, 5.5, 3.4, 13, 8, 3.2 }, { 1.4, 7.5, 3.2, 9, 8.2, 3.9 }, { 2.3, 7.2, 3.4, 8.6, 8.5, 4.2 }, { 2.75, 7.4, 4.5, 9, 8.6, 5.6 }, { 3.2, 7.6, 3.6, 9, 8, 4 }, { 3.65, 6.5, 3.4, 10, 7.5, 3.6 },
		{ 4.05, 1.2, 4.6, 9, 0.4, 2.6 }, { 4.5, 0.5, 4.8, 12, 0.4, 2.8 }, { 5, 1, 5.2, 17, 0.6, 2.8 }, { 5.5, 1, 6, 18, 0.8, 2.8 }, { 6, 1.5, 6, 18, 1, 2.8 }, { 6.8, -4, 6, 14, 1.5, 3 }, { 7.3, -9.5, 6.5, 10, 0.5, 2.6 }, { 7.75, -13, 6.6, 2.2, 0.5, 2.6 },
		{ 8.2, -11.5, 6.6, 6, 0.8, 2.7 }, { 8.6, -5, 6.5, 13, 1.5, 3 }, { 9.1, -2, 6, 13.5, 3, 3 }, { 9.5, 1, 5.5, 14.5, 3, 3 }, { 10, 1.5, 5, 15.5, 4, 3 }, { 10.4, 5.5, 4.2, 11.5, 6.2, 3.4 }, { 10.9, 7, 3.6, 9.5, 8, 4 }, { 11.35, 5, 3.8, 11, 6.5, 3.8 },
		{ 11.8, 3, 4, 13, 3.8, 3.2 }, { 12.25, 2.5, 5, 18, 3.5, 3.2 }, { 14.6, 2.7, 5, 17.4, 3.6, 3.2 },
	}
	local aura = Fx.Aura.new({ sword = true })
	cam.FieldOfView = 60
	for _ = 1, 30 do tick(1 / 60) end
	-- первые 0.3 секунды сцена ещё темнеет, их не пишем
	run((T0 or 0) + 0.3, (T1 or 14.5) + 0.3, function(t)
		t -= 0.3
		local i = 1
		while i < #KEYS - 1 and t >= KEYS[i + 1][1] do i += 1 end
		local p0, a, b, p3 = KEYS[i - 1] or KEYS[i], KEYS[i], KEYS[i + 1], KEYS[i + 2] or KEYS[i + 1]
		local h = b[1] - a[1]
		local k = math.clamp((t - a[1]) / h, 0, 1)
		local function at(f)
			local m0, m1 = (b[f] - p0[f]) / math.max(0.01, b[1] - p0[1]), (p3[f] - a[f]) / math.max(0.01, p3[1] - a[1])
			return a[f] * (2 * k ^ 3 - 3 * k * k + 1) + m0 * h * (k ^ 3 - 2 * k * k + k) + b[f] * (3 * k * k - 2 * k ^ 3) + m1 * h * (k ^ 3 - k * k)
		end
		cam.CFrame = CF.lookAt(base + V3.new(at(2), at(3), at(4)), base + V3.new(at(5), at(6), 0))
		Fx.Cine.night(1, 0.4, C3.fromHex("1A1450"))
		aura.step(t + 5, feet, 1, CF.new(base + V3.new(8.8, 1.95 + 0.12 * math.sin(t * 1.6), -1)) * CF.Angles(0.05, 0.3 * t, -0.03))
	end)
	aura.stop()
elseif WHAT == "boss" then
	-- мировой босс Morrow на своей площади, удары ставит настоящий сервер (server/Morrow). HALT=1.2: удар сорвала King's Will. SKILL=имя из Balance.MorrowSkills | enter | phase2 | phase3 | rage | die,
	-- PHASE=1..4 (4: ярость), EYE=far|side|top|close|fly (облёт), иначе глазами игрока (WALK: куда он идёт). enter и die снимает своя камера сцены. Герой для film.py: morrow
	local Cr, Bal = Fx.Bosses[HERO], E.req(S.Balance)
	local DEF, PALE = Bal.WBById[HERO], HERO == "colossus"
	local Decor = PALE and Fx.Wasteland or Fx.Fort
	local WB = E.req(game.ServerScriptService.Server.WorldBoss)
	local skill, at = process.env.SKILL or DEF.skills[1].id, tonumber(process.env.PHASE) or 1
	local R = Bal.WB.Plaza
	cells[0] = {}
	-- настоящая крепость: опору ставит сервер, всё остальное клиент. BARE=1: без неё
	local fort = E.req(game.ServerScriptService.Server[PALE and "Wastes" or "Fortress"]).build(base)
	fort.Parent = ground
	local floor = fort.Plaza
	if not process.env.BARE then
		fort.Parent = ws
		E.req(S.MeshKit).slice = 1e9
		E.req(S.Props).load()
		Decor.now().Parent = ground
		fort.Parent = ground
	end
	E.groundPart = function() return floor end
	-- выход снимаем там, где он и правда выходит: у моря
	local start = skill == "enter" and Bal.WB.Start or PALE and -34 or -22
	local me = base + V3.new(0, 0, start + (PALE and (skill == "enter" and 85 or 40) or 42))
	local d = { center = base, mobs = {}, wb = true, phase = 1 }
	local m = { id = 1, rig = rig, pos = base + V3.new(0, 0, start), kind = HERO, face = V3.new(0, 0, 1), scale = SIZE, boss = true }
	d.mobs[1] = m
	local wb = setmetatable({ boss = { id = 1, pos = m.pos, alive = true, max = 1e5, hp = 1e5, scale = SIZE }, center = base, R = R, phase = math.min(3, at), rage = at == 4, time = 0, fightId = 1, pending = {}, zones = {}, coming = {}, players = { me = { alive = true, hp = 100, max = 100, safe = 1e9 } }, mobs = {}, nextId = 2,
		rng = E.Random.new(tonumber(process.env.SEED) or 3), def = DEF, state = "fight", hooks = { pos = function() return me + V3.new(0, 3, 0) end, send = function() end, push = function() end } }, WB)
	wb.sendAll = function(_, kind, a, b, c, k, name, tele, _, o)
		if kind == "dCast" then
			if not process.env.NOWARN then Cr.warn(k, b, tele, o) end
			Cr.cast(m, k, b, tele, o)
		elseif kind == "dSpawn" then
			local r = Rig.new({ beast = "mate", mesh = "MateMesh", hair = "none", hc = "B4562A", skin = "DDA27A", top = "C2303C", bot = "5A4638", acc = "FFCB3A" }, Heroes.Elements[hero.element], a.scale)
			r.model.Parent = ws
			local q = { rig = r, at = CF.lookAt(a.pos, V3.new(me.X, a.pos.Y, me.Z)) }
			table.insert(mobs, q)
			d.mobs[a.id] = { id = a.id, rig = r, pos = a.pos, kind = a.kind, scale = a.scale }
		elseif kind == "wbShield" then
			Cr.shield(a)
		end
	end
	Rig.loadMesh("MateMesh")
	cam.FieldOfView = 70
	-- пол вокруг виден с любой высоты, поэтому камера ставится каждый кадр до рисования
	-- WALK="2:0,20;3:24,20": игрок ходит, секунда:x,z от середины площади
	local path = {}
	for t, x, z in (process.env.WALK or ""):gmatch("([%d.]+):([%-%d.]+),([%-%d.]+)") do table.insert(path, { tonumber(t), V3.new(tonumber(x), 0, tonumber(z)) }) end
	local walked = 0
	local function place()
		for i, q in path do
			local n = path[i + 1]
			if walked >= q[1] and n and walked < n[1] then me = base + q[2]:Lerp(n[2], (walked - q[1]) / (n[1] - q[1])) end
		end
		local to = V3.new(wb.boss.pos.X, base.Y, wb.boss.pos.Z)
		local stood = m.pos
		m.pos = m.pos:Lerp(to, 1 - math.exp(-12 / 60))
		if PALE then speed = (m.pos - stood).Magnitude * 60 end
		local way = V3.new(me.X - m.pos.X, 0, me.Z - m.pos.Z)
		if PALE then
			-- как в игре: поворачивается медленно, смотрит на игрока, в стойке бродит (BARE=1 не мешает, STILL=1 стоит)
			rig.eye = me + V3.new(0, 3, 0)
			if skill == "stand" and not process.env.STILL then wb:prowl(1 / 60, way.Unit, way.Magnitude, DEF.speed) end
			if way.Magnitude > 1 then m.face = m.face:Lerp(way.Unit, 1 - math.exp(-2.2 / 60)).Unit end
		elseif way.Magnitude > 1 then m.face = way.Unit end -- упал прямо на игрока: смотрит куда смотрел
		feet = CF.lookAt(m.pos, m.pos + m.face)
		local e, l = me + V3.new(5, 11, 25), m.pos:Lerp(me, 0.35) + V3.new(0, 15, 0)
		local free = EYE and EYE:find(",") and EYE:split(",") -- EYE=x,y,z,x,y,z: откуда и куда смотреть, от середины арены
		if free then e, l = base + V3.new(tonumber(free[1]), tonumber(free[2]), tonumber(free[3])), base + V3.new(tonumber(free[4]), tonumber(free[5]), tonumber(free[6]))
		elseif EYE == "far" then e, l = base + V3.new(30, 62, 74), base + V3.new(0, 4, -10)
		elseif EYE == "fly" then -- облёт крепости за девять секунд: с моря, над башнями и вниз на площадь
			local k = math.clamp(walked / 9, 0, 1); k = k * k * (3 - 2 * k)
			local a, r = math.rad(15 + 180 * k), 165 - 112 * k
			e, l = base + V3.new(math.sin(a) * r, 16 + 84 * math.sin(k * math.pi) ^ 0.9 - 4 * k, -math.cos(a) * r), base + V3.new(0, 9 + 4 * k, -12)
		elseif EYE == "side" then e, l = m.pos + V3.new(52, 20, 26) * (PALE and 2.3 or 1), m.pos + V3.new(0, 16, 12) * (PALE and 2.4 or 1)
		elseif EYE == "top" then e, l = base + V3.new(0, 125, 40), base
		elseif EYE == "close" and PALE then e, l = m.pos + V3.new(-34, 62, 88), m.pos + V3.new(0, 56, 0)
		elseif EYE == "close" then e, l = m.pos + V3.new(-16, 20, 42), m.pos + V3.new(0, 19, 0) end
		cam.CFrame = CF.lookAt(e, l)
	end
	-- небо фазы, как его ставит Main.client. Светлее или темнее оно считается от мира 1
	E.day = { 1.9, math.max(0.01, lum(E.req(S.Worlds).List[1].sky.ambient)) }
	local function sky()
		Fx.Cine.dawn()
		Fx.Day.world(Cr.sky())
		Fx.Day.step(0, nil, 0)
	end
	local function serve(dt)
		wb.time += dt
		local due, keep = {}, {} -- как на сервере: удар может добавить новые или очистить очередь
		for _, q in wb.pending do table.insert(q.at <= wb.time and due or keep, q) end
		wb.pending = keep
		for _, q in due do q.fn() end
	end
	local function fortStep(dt) if not process.env.BARE then Decor.step(dt, cam); Decor.now().Parent = ground end end
	Cr.begin(d)
	Cr.onSky = sky
	sky()
	place()
	local entry, fore = skill == "enter", nil
	if entry then rig.model.Parent = ws end
	Cr.phase(1, false, true)
	Cr.enter(m, entry and DEF.intro or nil, function() end)
	-- прогноз видит и удар срывает герой: он стоит на месте игрока, лицом к боссу
	local seerRig, seerAt
	if process.env.FORE or process.env.HALT then
		local h = Heroes.ById[HERO] or Heroes.ById.Selka
		seerRig, seerAt = Rig.new(h.look, Heroes.Elements[h.element], 1), CF.lookAt(me + V3.new(0, 3, 0), V3.new(m.pos.X, me.Y + 3, m.pos.Z))
		seerRig.model.Parent = ws
		mobs[99] = { rig = seerRig, at = seerAt * CF.new(0, -3, 0) }
	end
	if not entry then
		for _ = 1, 240 do place(); fortStep(1 / 60); tick(1 / 60) end
		local before = tonumber(skill:match("^phase(%d)")) and tonumber(skill:match("%d")) - 1 or skill == "rage" and 3 or math.min(at, 3)
		Cr.phase(before, at == 4, true)
		for _ = 1, 120 do place(); fortStep(1 / 60); tick(1 / 60) end
		if skill:match("^phase") then Cr.phase(before + 1, false)
		elseif skill == "rage" then Cr.phase(3, true)
		elseif skill == "die" then rig:die(); Cr.fallen(m, function() end)
		elseif skill ~= "stand" then
			-- HALT=секунда: King's Will сорвала удар
			if process.env.HALT then E.task.delay(tonumber(process.env.HALT), function()
				wb.pending = {}; Cr.halt(m, 5)
				local root = { CFrame = seerAt, Parent = ws }
				Fx.Wills.play(1, "king", { stun = 5, ids = { 1 } }, function() return root end, function() return seerRig end, { m }, true)
			end) end
			for i, s in DEF.skills do
				if s.id == skill and process.env.FORE then
					-- FORE=1.6: столько секунд до замаха Seer's Will показывает этот удар
					fore = { left = tonumber(process.env.FORE), id = 1, n = 3, name = s.name, q = { i = i, seed = 3, target = { pos = me }, tele = math.max(Bal.WB.MinTele, s.tele * Bal.WB.TeleMult[wb.phase]) } }
					T1 = T1 or fore.left + fore.q.tele + 1
				elseif s.id == skill then
					local long = wb:cast(i, { pos = me }, math.max(Bal.WB.MinTele, s.tele * Bal.WB.TeleMult[wb.phase]))
					if process.env.HIT then
						-- HIT=1 вместе с crush: кулак попал, герой в песке и видит звёзды
						local h = Heroes.ById.Tolm
						local r = Rig.new(h.look, Heroes.Elements[h.element], 1)
						r.model.Parent = ws
						mobs[99] = { rig = r, at = CF.lookAt(me, V3.new(m.pos.X, me.Y, m.pos.Z)) }
						local root = { CFrame = CF.new(me + V3.new(0, 3, 0)), Parent = ws }
						E.task.delay(math.max(Bal.WB.MinTele, s.tele * Bal.WB.TeleMult[wb.phase]), Cr.buried, function() return root end, function() return r end, 3)
					end
					print("HIT " .. math.max(Bal.WB.MinTele, s.tele * Bal.WB.TeleMult[wb.phase]), "long", long)
					T1 = T1 or long + 1
				end
			end
		end
	end
	-- выход и смерть снимает их собственная камера (Intro.reel). EYE=...: смотреть со стороны
	run(T0 or 0, T1 or 4, function(t)
		walked = t
		if fore then
			local left = fore.left - t
			if left > 0 then
				if (fore.at or 0) <= t then fore.at = t + 0.2; Fx.Wills.foresee({ id = 1, n = 3, name = fore.name, left = left, zones = wb:dream(fore.q) }, m, function() return { CFrame = seerAt } end, function() return seerRig end) end
			else
				Fx.Wills.unsee(); wb.rng = E.Random.new(3); wb:cast(fore.q.i, { pos = me }, fore.q.tele); fore = nil
			end
		end
		serve(1 / 60)
		Fx.Day.step(0, nil, Fx.glow or 0)
		place()
		fortStep(1 / 60)
		if EYE then Fx.Intro.active = false else Fx.Intro.step(1 / 60); cam.FieldOfView = 70 + (Fx.fov.scene or 0) end
	end)
	print("LEFT", Fx.Forms.busy())
	Cr.stop()
elseif WHAT == "cine" then
	-- Celestial Annihilation целиком, 10 секунд с камерой: python3 tools/film.py Tolm cine папка/имя
	require(HERO == "Hodrek" and (process.env.SKILL2 and "../splitter/film" or "../seismic/film") or "../celestial/film")(E, { S = game.ReplicatedStorage.Shared, Fx = Fx, rig = rig, hero = hero, cam = cam, base = base, tick = tick, smash = smash, run = function(each) run(T0 or 0, T1 or 10, each) end })
elseif WHAT == "scene" then
	local i = #hero.skills
	local wind = Shapes.delay(hero.skills[i].kind)
	Fx.Scene.prepare(hero)
	for _ = 1, 400 do tick(1 / 60) end -- формы катсцены собираются по чуть-чуть, как в игре
	Fx.Scene.play({ hero = hero, i = i, wind = wind, ch = char, size = hero.size })
	run(T0 or 0, math.min(T1 or 99, Fx.Scene.length(hero.skills[i].kind, wind)))
else
	local i = tonumber(WHAT)
	local sk = hero.skills[i]
	tick(1 / 60)
	local o = base + V3.new(0, 3, 0)
	-- DOWN=1: курсор почти под собой, DOWN=2: наискосок в пол, DOWN=3: ровно вниз. FAR=стадов: вперёд на столько
	local to = process.env.DOWN == "3" and V3.new(0, -20, 0) or process.env.DOWN == "1" and V3.new(0.5, -20, -3) or process.env.DOWN and V3.new(0, -9, -11) or V3.new(0, -3, -(tonumber(process.env.FAR) or 14))
	local Bal = E.req(game.ReplicatedStorage.Shared.Balance)
	if process.env.FURY then sk = Bal.furious(sk) end -- FURY=1: скилл Korrag в ярости после пробуждения
	local shapes = Shapes.make(sk.kind, sk.radius, o, o + to, E.Random.new(3), sk.len, sk)
	if process.env.FURY then Shapes.furious(sk.kind, shapes, Bal.Fury.extra) end
	-- ROUND=1: зона босса, без кубиков. AIM=x,z: герой увёл прицел на столько стадов, пока удар летит
	if process.env.ROUND then sk = table.clone(sk); sk.cubes, sk.square, sk.disc = nil, nil, nil; shapes = Shapes.make(sk.kind, sk.kind == "leaden" and 11 or 7, o, o + to, E.Random.new(3), sk.len, { boom = 10, boomM = 3 }) end
	-- зона в кубиках встаёт ровно по блокам, как на сервере. Середина этой земли: x 0, z -9
	if sk.cubes or sk.disc then
		local org = V3.new(0, 1000, -9)
		Shapes.shift(shapes, Shapes.middle(org, shapes[1].a, (sk.cubes or sk.disc) // 2) - shapes[1].a)
		for _, sh in shapes do if sh.go then sh.org, sh.home = org, shapes[1].a end end
		if process.env.AIM then
			local x, z = process.env.AIM:match("([^,]+),([^,]+)")
			local at = shapes[1].a + V3.new(tonumber(x), 0, tonumber(z))
			for q = 0.1, 1.2, 0.1 do E.task.delay(Shapes.delay(sk.kind) + q, Fx.aimAt, rig, at) end
			E.task.delay(Shapes.delay(sk.kind) + 1.4, function() for _, sh in shapes do if sh.go then sh.a = Shapes.square(sh, at, o) end end end)
		end
	end
	local wind = Shapes.delay(sk.kind)
	-- HURT=секунда: по Tolm ударили, пока он в стойке (R), ответ громче
	if process.env.HURT then E.task.delay(tonumber(process.env.HURT), function() Fx.Toll.guarded(rig) end) end
	-- глыбы вулкана: прицел приходит всё время, пока удар идёт. AIM=x,z: игрок постепенно уводит его на столько стадов
	local rainAt = {}
	if sk.kind == "rain" then
		local x, z = (process.env.AIM or "0,0"):match("([^,]+),([^,]+)")
		local a0 = shapes[1].a - shapes[1].off
		local function aimAt(q) return a0 + V3.new(tonumber(x), 0, tonumber(z)) * math.clamp(q / 1.6, 0, 1) end
		for q = 0, 3.4, 0.1 do E.task.delay(wind + q, Fx.aimAt, rig, aimAt(q)) end
		for _, sh in shapes do if sh.fall then rainAt[sh.lob] = aimAt(sh.fall) + sh.off end end
	end
	-- Tazo раскалывает блоки по линии реза: ищет их там же, где они лежат в игре
	if Shapes.Anim[sk.kind] == "gale" then
		local nest = E.env.workspace
		for _, name in { "Plots", "Plot1" } do local f = E.env.Instance.new("Folder"); f.Name = name; f.Parent = nest; nest = f end
		ground.Name = "Blocks"; ground.Parent = nest
	end
	-- камера уже стоит там, где в игре: скиллы спрашивают у неё, что видно (Cine.view)
	if EYE == "zoom" or EYE == "zoomdown" then cam.CFrame = CF.lookAt(feet.Position + (EYE == "zoom" and V3.new(2.5, 10.2, 11) or V3.new(1.5, 16.2, 5.6)), feet.Position + V3.new(0, 4.6, 0)) end
	if process.env.FURY then
		rig.angry = true
		local W = Fx.Rage.wake(rig, {})
		Fx.Forms.act(60, { { give = W.drop } }, function(t, _, dt) W.step(t, dt, 4.5, 1) end)
	end
	-- AIR=высота: прыгнул с уступа на столько стадов выше и бьёт в полёте
	local AIR = tonumber(process.env.AIR)
	local airV, airH, airT = 45, AIR, -1 / 3 -- подлетел, завис до удара (client/Dash float), упал
	local function flight(t)
		while airT < t - 1e-6 do
			airV -= 196 / 60
			if airT >= 0 and airT < wind + 0.12 then airV = math.max(airV, -1.2) * math.exp(-9 / 60) end
			airH += airV / 60; airT += 1 / 60
		end
		local h = math.max(0, airH); rig.inAir = h > 0; return base.Y + h end
	if AIR then for q = -20, 0 do feet = CF.new(base.X, flight(q / 60), base.Z) * feet.Rotation; tick(1 / 60) end end
	if hero.skills[1].kind == "toll" then Fx.Toll.warm(); for _ = 1, 40 do tick(1 / 60) end end -- в игре сетки собраны заранее
	Fx.blade(rig, sk.kind, shapes, wind, HERO, "w" .. i, true)
	E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, HERO, "s" .. i, true)
	for _, one in Shapes.strikes(shapes) do E.task.delay(wind + one.t + 0.03, function()
		local list = {}
		for k, s in one.shapes do list[k] = table.clone(s); if (s.sink or s.spin) and E.floorAt then list[k].a = V3.new(s.a.X, E.floorAt(s.a), s.a.Z); if s.b then list[k].b = V3.new(s.b.X, E.floorAt(s.b), s.b.Z) end end end
		if sk.kind == "rain" then for k, sh in one.shapes do list[k] = { a = V3.new(rainAt[sh.lob].X, E.floorAt and E.floorAt(rainAt[sh.lob]) or rainAt[sh.lob].Y, rainAt[sh.lob].Z), r = sh.r } end end
		if sk.kind == "crawl" then list = { { a = feet.Position + V3.new(0, 0.5, 0), r = list[1].r } } end
		if one.m >= (tonumber(process.env.HARD) or 0) then if list[1].disc then dig(list[1]) else smash(list, Shapes.stand(sk.kind, rig.feetNow or shapes[1].a, shapes)) end end
	end) end
	-- рывок: в игре героя ведёт client/Dash по Shapes.leap, тут едем по тем же числам
	local LEAP = Shapes.leap and Shapes.leap(sk.kind, shapes)
	local feet0 = feet
	-- Molten Crawl: плывёт к цели волной, доплыл и стоит (в игре его ведёт курсор). WAY=скорость,секунд
	local way = sk.kind == "crawl" and { 20, 1.6 }
	if way and process.env.WAY then local a, b = process.env.WAY:match("([^,]+),([^,]+)"); way = { tonumber(a), tonumber(b) } end
	do local d = rig.dancing and rig.dancing.keys; if d and d.hit then print(string.format("HIT %.3f", d.hit)) end end
	local last = (shapes[#shapes].t or 0)
	run(T0 or 0, T1 or wind + last + 1.8, function(t)
		if AIR and flight(t) > base.Y then feet = CF.new(base.X, flight(t), base.Z) * feet.Rotation; camY = feet.Position.Y; elseif AIR then rig.inAir = false; camY = feet.Position.Y end
		if LEAP and t >= LEAP.from then
			local q = math.min(1, (t - LEAP.from) / LEAP.time)
			local e = (LEAP.high or LEAP.lin) and q or 1 - (1 - q) ^ 1.6
			local by = V3.new(LEAP.by.X, (sk.kind == "lunge" or sk.kind == "fang" or sk.kind == "breath" or LEAP.lin) and LEAP.by.Y or 0, LEAP.by.Z)
			local p = feet0.Position + by * e + V3.new(0, (LEAP.high or 0) * 4 * q * (1 - q), 0)
			local y = E.floorAt and E.floorAt(p + V3.new(0, 3, 0)) or 1000
			feet = feet0.Rotation + V3.new(p.X, math.max(p.Y, y), p.Z)
		end
		if way and t > wind and t < wind + way[2] then
			local q = t - wind
			local a = 0.75 * math.sin(q * 3.6)
			feet += V3.new(math.sin(a), 0, -math.cos(a)) * way[1] / 60 * math.min(1, q * 5) * math.min(1, (way[2] - q) * 5)
		end
		-- FOLLOW=1: камера едет за героем вниз, как в игре (с небольшим отставанием)
		if process.env.FOLLOW then camY = (camY or feet.Position.Y) + (feet.Position.Y - (camY or feet.Position.Y)) * 0.12 end
		local f, k = V3.new(feet.Position.X, camY or 1000, feet.Position.Z), math.sqrt(SIZE)
		if process.env.STAY then f = V3.new(feet0.Position.X, 1000, feet0.Position.Z) end -- STAY=1: камера стоит, видно, куда уехал герой
		local e, a = V3.new(8, 15, 19) * k, V3.new(0, 2, -9)
		if EYE == "side" then e, a = V3.new(24, 9, -7) * k, V3.new(0, 5, -7)
		elseif EYE == "show" then
			-- для показа: ближе, чем side, и едет за героем вверх. Видно и тело, и удар
			local up = math.max(0, rig.frames.torso.Position.Y - 1003 * 1) * 0.7
			e, a = V3.new(12.5, 6.5 + up, 1.5) * SIZE ^ 0.8, V3.new(-0.5, 3.4 * SIZE + up, -4.6); cam.FieldOfView = 58
		elseif EYE == "front" then e, a = V3.new(-9, 5, -20) * k, V3.new(0, 5, 0)
		elseif EYE == "close" then e, a = V3.new(-6, 5.5, -10) * k, V3.new(0, 5, 0)
		elseif EYE == "tight" then e, a = V3.new(-8, 5, -9) * k, V3.new(0, 3.4, -1.5); cam.FieldOfView = 45
		elseif EYE == "body" then
			-- вплотную за героем: видно всё тело, даже в прыжке и выпаде. LEFT=1: с другой стороны
			local at = V3.new(rig.frames.torso.Position.X, math.max(rig.frames.torso.Position.Y, feet.Position.Y + 2.6 * SIZE) - 2.95 * (SIZE - 1), rig.frames.torso.Position.Z)
			-- камера с той стороны, которой бьёт: иначе удар закрыт телом
			local d = rig.dancing and rig.dancing.keys
			if d and d.tool then bodySide = (d.tool:sub(-1) == "R" or d.tool == "blade" or d.tool == "bis") and 1 or -1 end
			local x = process.env.LEFT and -(bodySide or -1) or bodySide or -1
			e, a = V3.new(9.2 * x, 3.0, -7.0) * SIZE + V3.new(0, at.Y - 1003, at.Z - f.Z), V3.new(0, 2.9 * SIZE + (at.Y - 1003), at.Z - f.Z); cam.FieldOfView = 36
			-- SPINE=1: тоже вплотную, но со спины, как видит игрок. Нужно для ударов вбок
			if process.env.SPINE then e = V3.new(3.2, 5.4, 10) * SIZE + V3.new(0, at.Y - 1003, at.Z - f.Z) end
		elseif EYE == "dive" then
			-- следом за героем сверху, как камера игры в узкой шахте
			local y = feet.Position.Y - 1000
			e, a = V3.new(2, 17 + y, 7), V3.new(0, 1 + y, -0.5)
		elseif EYE == "zoom" then e, a = V3.new(2.5, 10.2, 11), V3.new(0, 4.6, 0) -- обычная камера Roblox: 12.5 стада от головы
		elseif EYE == "zoomdown" then e, a = V3.new(1.5, 16.2, 5.6), V3.new(0, 4.6, 0) -- она же, игрок смотрит в шахту
		elseif EYE == "play" then e, a = V3.new(3.5, 8.5, 15) * k, V3.new(0.5, 3, -16) -- как видит игрок: за спиной, смотрит вдоль удара
		elseif EYE == "top" then local z = -(tonumber(process.env.FAR) or 14); e, a = V3.new(0, 104, z + 62), V3.new(0, 0, z + 4) -- сверху на место удара: видно, как бежит волна
		elseif EYE == "blast" then local z = -(tonumber(process.env.FAR) or 14); e, a = V3.new(74, 17, z + 30), V3.new(0, 5, z) -- сбоку на место удара
		elseif EYE == "far" then e, a = V3.new(26, 24, 34), V3.new(0, 5, -8) end
		if process.env.FOLLOW and E.floorAt then
			-- и, как у Roblox, подъезжает к голове, если упёрлась в стену ямы
			local head, turn = f + V3.new(0, 4.6, 0) * SIZE, CF.lookAt(f + e, f + a).Rotation
			local way = f + e - head
			local free = way.Magnitude
			for d = 1, free, 0.5 do
				local p = head + way.Unit * d
				if p.Y < E.floorAt(p) + 0.6 then free = d - 1; break end
			end
			camFree = math.min(free, (camFree or free) + 0.5) -- наезжает сразу, отъезжает плавно
			cam.CFrame = turn + head + way.Unit * camFree
			return
		end
		cam.CFrame = CF.lookAt(f + e, f + a)
	end)
end
if GLARE then
	print(string.format("GLARE lamps %.1f, beam bright %.1f", GLARE.lamp, GLARE.bright))
	for k, g in GLARE.box do print(string.format("BOX %4d frames, size %.1f, tr %.2f  %s", g.n, g.size, g.tr, k)) end
	process.exit(0)
end
if process.env.COUNT then print(string.format("PEAK %d %d", peakFx or 0, peakBits or 0)); process.exit(0) end
fs.writeFile(OUT, table.concat(chunks))
fs.writeFile(OUT .. ".json", serde.encode("json", texts))
-- сетки: число, потом у каждой число треугольников и по 27 чисел на каждый (места от -1 до 1, нормали, цвета)
do
	local out = { string.pack("<f", #E.meshes) }
	local told = {}
	for _, e in E.meshes do
		if e.live then
			-- живая сетка: минус миллион и её номер, сколько вершин, сколько граней (номера вершин пишем один раз), сами вершины
			local m = E.meshes[e.live].m
			table.insert(out, string.pack("<fff", -1e6 - e.live, #m.v, told[e.live] and 0 or #m.f))
			if not told[e.live] then for _, f in m.f do table.insert(out, string.pack("<fff", f[1] - 1, f[2] - 1, f[3] - 1)) end end
			told[e.live] = true
			table.insert(out, e.data)
			continue
		end
		if e.base then
			-- поправка к сетке base: минус её номер, сколько треугольников, потом номер и 9 чисел на каждый
			local b = E.meshes[e.base]
			local h = b.size / 2
			table.insert(out, string.pack("<ff", -e.base, #e.list))
			for _, q in e.list do
				table.insert(out, string.pack("<f", q[1] - 1))
				for k = 2, 4 do local p = q[k] - b.mid; table.insert(out, string.pack("<fff", p.X / h.X, p.Y / h.Y, p.Z / h.Z)) end
			end
			continue
		end
		local m, h = e.m, e.size / 2
		local v = m.v0 or m.v
		local auto = m.auto and select(2, smooth(e, v))
		table.insert(out, string.pack("<f", #m.f))
		for _, f in m.f do
			for k = 1, 3 do local p = v[f[k]] - e.mid; table.insert(out, string.pack("<fff", p.X / h.X, p.Y / h.Y, p.Z / h.Z)) end
			for k = 1, 3 do local q = m.n[f.n[k]] or auto[f[k]]; q = q.Magnitude > 1e-12 and q.Unit or V3.yAxis; table.insert(out, string.pack("<fff", q.X, q.Y, q.Z)) end
			for k = 1, 3 do local q = f.c and m.c[f.c[k]] or C3.new(1, 1, 1); table.insert(out, string.pack("<fff", q.R, q.G, q.B)) end
		end
	end
	fs.writeFile(OUT .. ".mesh", table.concat(out))
end
print(string.format("frames %d, most parts %d, most particles %d, fx parts: %s", count, most, mostP, table.concat(busy, " ")))
print(string.format("PEAK %d %d", peakFx or 0, peakBits or 0))
for e in E.errors do print("ERR", e) end
