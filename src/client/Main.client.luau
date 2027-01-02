-- Главный клиентский скрипт: управление, модели героев, данж, атмосфера.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Heroes = require(Shared.Heroes)
local Worlds = require(Shared.Worlds)
local Balance = require(Shared.Balance)
local Treasures = require(Shared.Treasures)
local Rig = require(Shared.Rig)
local Npcs = require(Shared.Npcs)
local Dread = require(Shared.Dread)
local Props = require(Shared.Props)
local Shapes = require(Shared.SkillShapes)
local Anim = Shapes.Anim
local fmt = require(Shared.Fmt)
local Fx = require(script.Parent.Fx)
local Ui = require(script.Parent.Ui)
local Scenery = require(script.Parent.Scenery)
local Aim = require(script.Parent.Aim)
local Bars = require(script.Parent.Bars)

local S2C = ReplicatedStorage:WaitForChild("S2C")
local C2S = ReplicatedStorage:WaitForChild("C2S")
local PosEvent = ReplicatedStorage:WaitForChild("Pos")
local player = Players.LocalPlayer

local function send(...)
	C2S:FireServer(...)
end
Ui.init(send)
pcall(function()
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Health, false)
end)

-- картинки эффектов грузим сразу: см. Textures.load
task.spawn(function()
	local pins = Instance.new("ScreenGui")
	pins.Name, pins.DisplayOrder, pins.ResetOnSpawn, pins.IgnoreGuiInset = "Pins", -100, false, true
	pins.Parent = player:WaitForChild("PlayerGui")
	require(Shared.Textures).load(pins, function(name)
		warn("Textures: picture " .. name .. " did not load, the effect is drawn without it")
	end)
end)
-- модели собираются по очереди (MeshGate): пока идёт, внизу видно, сколько осталось. Не собралось: владельцу говорим что и почему
task.spawn(function()
	local kit, gate = require(Shared.MeshKit), require(Shared.MeshGate)
	task.wait(1)
	while gate.left() > 0 do
		Ui.loading(gate.left())
		task.wait(0.25)
	end
	Ui.loading(0)
	local name, why = next(kit.failed)
	why = tostring(why)
	if name and (RunService:IsStudio() or game.CreatorType == Enum.CreatorType.User and player.UserId == game.CreatorId) then
		local off = string.find(why, "not enabled") or string.find(why, "ermission")
		Ui.toast(off and "OWNER ONLY: turn on Game Settings > Security > Allow Mesh / Image APIs. Now heroes and skills are built from simple parts"
			or "OWNER ONLY: model " .. name .. " did not build: " .. string.sub(why, 1, 90), Color3.fromHex("FFB43B"))
	end
end)

local rigFolder = Instance.new("Folder")
rigFolder.Name = "Rigs"
rigFolder.Parent = workspace

local state
local dungeon -- { hero, center, mobs, boss }
local rigs = {} -- [player] = { rig, hero }
local downs = {} -- [UserId] = до какого времени выбитый в бою с мировым боссом ждёт помощи
local holding, auto = false, false
local promptsShown = 0 -- сколько подсказок E сейчас на экране: тогда E не скилл
local cds = { 0, 0, 0, 0, 0 }
local furyTill = 0 -- до какого времени мои скиллы в ярости (после пробуждения)
local cdLen = { 1, 1, 1, 1, 1 }
local lockUntil = 0 -- Molten Crawl и долгие удары (Shapes.Finale): пока идут, другие скиллы ждут (как на сервере)

local function rootOf(p)
	local ch = p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
end

-------------------------------------------------------------------------------
-- Атмосфера
local ambienceKey
-- пока сервер не прислал профиль, горел бы свет места по умолчанию, он ярче нашего. Поэтому берём свет в руки с первого кадра
Fx.Day.world(Worlds.List[1].sky)
Fx.Day.step(0, nil, 0)
local function ambience()
	if state then
		Scenery.set(state.world)
		-- портал один, а боссы у миров разные: видна табличка своего
		local street = workspace:FindFirstChild("Street")
		local gate = street and street:FindFirstChild("Portal", true)
		if gate and gate:FindFirstChild("Tag2") then
			local second = table.find(Balance.WBBosses, Balance.wbOf(state.world)) == 2
			gate.Tag.Enabled, gate.Tag2.Enabled = not second, second
		end
	end
	local foe = dungeon and dungeon.wb and Fx.Bosses[dungeon.def.id]
	local sky = foe and foe.live() and foe.sky() -- у мировых боссов небо темнеет с каждой фазой
	local key = dungeon and "d" .. dungeon.bossName .. (sky and tostring(sky) or "") or state and "w" .. state.world
	if not key or key == ambienceKey then
		return
	end
	ambienceKey = key
	Fx.Cine.dawn() -- свет ставим от дня, а не от ночи посреди удара
	if dungeon and not dungeon.wb then
		Fx.Day.arena(dungeon.colors[1])
	elseif sky then
		Fx.Day.world(sky)
	else
		-- арена мирового босса: светлое морское небо первого мира
		Fx.Day.world(Worlds.List[dungeon and 1 or state.world].sky)
	end
end

for _, b in Fx.Bosses do
	b.onSky = ambience
end

local lamp = Instance.new("PointLight")
lamp.Range, lamp.Brightness, lamp.Color = 38, 0.85, Color3.fromRGB(255, 243, 224)

if Config.MusicId ~= 0 then
	local m = Instance.new("Sound")
	m.SoundId = "rbxassetid://" .. Config.MusicId
	m.Looped, m.Volume = true, 0.25
	m.Parent = workspace
	m:Play()
end

-------------------------------------------------------------------------------
-- Моя делянка
local function blocks()
	local plots = workspace:FindFirstChild("Plots")
	local plot = plots and state and plots:FindFirstChild("Plot" .. state.slot)
	return plot and plot:FindFirstChild("Blocks")
end

local function cast(origin, dir)
	local b = blocks()
	if not b then
		return nil
	end
	local rp = RaycastParams.new()
	rp.FilterType = Enum.RaycastFilterType.Include
	rp.FilterDescendantsInstances = { b }
	return workspace:Raycast(origin, dir, rp)
end

local function mouseRay(screen)
	local cam = workspace.CurrentCamera
	local m = screen or UserInputService:GetMouseLocation()
	local r = cam:ViewportPointToRay(m.X, m.Y)
	return r.Origin, r.Direction * 400
end

local function blockOf(hit)
	local p = hit and hit.Instance
	while p and p:GetAttribute("k") == nil do
		p = p.Parent
		if p == workspace or p == nil then
			return nil
		end
	end
	return p
end

local function below(root)
	return blockOf(cast(root.Position, Vector3.new(0, -14, 0)))
end

-- куда целимся: мышь, а если она не на блоке, то под ноги
local function aim(screen, useMouse)
	local root = rootOf(player)
	if not root then
		return nil
	end
	if useMouse then
		local hit = cast(mouseRay(screen))
		local b = blockOf(hit)
		if b and (b.Position - root.Position).Magnitude <= Config.Reach then
			return b, hit.Position
		end
	end
	local b = below(root)
	return b, b and root.Position - Vector3.new(0, 4, 0)
end

local box = Instance.new("SelectionBox")
box.LineThickness, box.Color3, box.SurfaceTransparency = 0.08, Color3.new(1, 1, 1), 1
box.Parent = workspace
local tag = Instance.new("BillboardGui")
tag.Size, tag.AlwaysOnTop, tag.StudsOffsetWorldSpace = UDim2.fromOffset(170, 48), true, Vector3.new(0, 4.4, 0)
tag.ResetOnSpawn, tag.ZIndexBehavior = false, Enum.ZIndexBehavior.Sibling
local tagText = Instance.new("TextLabel")
tagText.Size, tagText.BackgroundTransparency, tagText.Font, tagText.TextSize = UDim2.new(1, 0, 0, 24), 1, Enum.Font.GothamBold, 20
tagText.TextColor3, tagText.TextStrokeTransparency = Color3.new(1, 1, 1), 0.2
tagText.Parent = tag
local tagBar = Bars.new(tag, { w = 150, h = 17, pos = UDim2.fromOffset(10, 27), life = true })
local tagOf -- блок, чья сейчас полоска
tag.Parent = player:WaitForChild("PlayerGui")

local function showTarget(b)
	box.Adornee = b
	tag.Adornee = b
	if not b then
		tagOf = nil
	end
	tag.Enabled = b ~= nil and not b:GetAttribute("gate") -- у данжа своя табличка
	if b then
		local ore = b:GetAttribute("ore")
		local y = math.floor(b:GetAttribute("k") / (Config.Grid * Config.Grid))
		tagText.Text = ore and Worlds.Ores[ore].name or y >= Config.Layers and "THE CORE" or Worlds.layerAt(state.world, y).name
		tagText.TextColor3 = ore and Worlds.Ores[ore].color:Lerp(Color3.new(1, 1, 1), 0.55) or Color3.new(1, 1, 1)
		tagBar:set(b:GetAttribute("h") or 1, tagOf ~= b)
	end
end

-------------------------------------------------------------------------------
-- Удары и скиллы
local function nearestMob(pos)
	local best, dist
	for _, m in dungeon and dungeon.mobs or {} do
		local d = (m.pos - pos).Magnitude
		if not dist or d < dist then
			best, dist = m, d
		end
	end
	return best, dist
end

-- рывки и стойка своего героя, пока идёт скилл
local Dash = require(script.Parent.Dash)(function()
	local list = { rigFolder, Fx.folder }
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	return list
end)

-- идёт катсцена или появление босса: игрок только смотрит
local function watching()
	return Fx.Scene.active or Fx.Intro.active
end
Fx.Intro.root = function()
	return rootOf(player)
end
Fx.Curses.root = Fx.Intro.root

local nextHit = 0
local function hit(screen, useMouse)
	if not state or Ui.busy or watching() or os.clock() < math.max(nextHit, lockUntil) or Dash.busy() then
		return
	end
	local mine = rigs[player]
	if dungeon then
		nextHit = os.clock() + Config.HitCooldown
		if mine then
			mine.rig:punch()
		end
		send("hit")
		Fx.sound("slash", 1.5)
		return
	end
	local b = aim(screen, useMouse)
	if not b or b:GetAttribute("gate") then
		return
	end
	nextHit = os.clock() + Config.HitCooldown
	if mine then
		mine.rig:punch(b.Position)
	end
	send("hit", b:GetAttribute("k"))
	Fx.Crumble.watch(b)
	local root = rootOf(player)
	local dir = root and (root.Position - b.Position).Unit or Vector3.yAxis
	local heavy = mine and mine.rig.titanOn -- Hodrek рубит бисенто: свист клинка и втрое больше крошки
	Fx.chunks(b.Position + dir * 3, b.Color, heavy and 9 or 3, heavy and 27 or 18, b.Material, 0.7)
	Fx.sound("hit")
	if heavy then
		Fx.sound("slash", 0.75)
	elseif mine and mine.rig.crewOn == "tazo" then
		-- свист меча: в серии каждый удар чуть выше, последний ниже и тяжелее
		local n, all = mine.rig.combo or 1, mine.rig.comboN or 1
		Fx.sound("slash", n == all and 1.1 or 1.35 + 0.12 * n)
	end
end

-- куда бьёт скилл sk: точка под курсором. screen: место на экране (тап). На телефоне и геймпаде курсора нет, целит середина экрана
local function skillTarget(root, sk, screen)
	local center = Ui.hitButton ~= nil or Aim.gamepad()
	local from, dir = mouseRay(screen or center and workspace.CurrentCamera.ViewportSize / 2 or nil)
	local on = not dungeon and cast(from, dir) or nil
	local p = Aim.point({
		root = root.Position, from = from, dir = dir, hit = on and on.Position, mobs = dungeon and dungeon.mobs, touch = center,
		reach = sk and Aim.reach(sk), far = sk and sk.far, floor = dungeon and dungeon.center.Y or nil,
		down = function(at)
			local g = cast(at + Vector3.new(0, 4, 0), Vector3.new(0, -60, 0))
			return g and g.Position
		end,
	})
	if center and not screen and dungeon and (p - root.Position).Magnitude > 30 then
		-- в середине экрана пусто: ближайший моб
		local m = nearestMob(root.Position)
		return m and m.pos or p
	end
	return p
end

-- Molten Crawl: пока игрок не жмёт ходьбу, лужа сама течёт к курсору (на телефоне к выбранной точке)
local flowTill, flowTo = 0, nil
local controls
local function flow(root)
	if os.clock() > flowTill or not root then
		return
	end
	if controls == nil then
		local ok, c = pcall(function()
			return require(player.PlayerScripts.PlayerModule):GetControls()
		end)
		controls = ok and c or false
	end
	local hum = root.Parent and root.Parent:FindFirstChildOfClass("Humanoid")
	if not controls or not hum or controls:GetMoveVector().Magnitude > 0.1 then
		return
	end
	local to = (Ui.hitButton and flowTo or skillTarget(root)) - root.Position
	to = Vector3.new(to.X, 0, to.Z)
	if to.Magnitude > 2 then
		hum:Move(to.Unit, false)
	end
end

local function skill(i, screen)
	if not state or Ui.busy or watching() then
		return
	end
	local root = rootOf(player)
	local hero = Heroes.ById[state.equipped]
	if not root or not hero or not hero.skills[i] then
		return
	end
	if Heroes.sealed(state.equipped, state.heroes[state.equipped], i) then
		-- пробуждение откроет только эволюция
		return Ui.locked(i)
	end
	if os.clock() < math.max(cds[i], lockUntil) then
		return
	end
	if Fx.Curses.on("disarm") then
		-- офицер выбил оружие: скиллы заперты, перезарядка не тратится
		return Ui.locked(i)
	end
	local sk = hero.skills[i]
	-- телефон: первое нажатие только выбирает скилл, которому нужен прицел
	if Ui.hitButton and Aim.needs(sk.kind) and Aim.armed() ~= i then
		Aim.arm(i, state.equipped, sk, Heroes.Elements[hero.element][2], Fx.folder)
		return
	end
	Aim.drop()
	local target = skillTarget(root, sk, screen)
	local mine = state.heroes[state.equipped]
	local cd = player:GetAttribute("NoCooldown") and 0.2 or (dungeon and sk or Balance.mining(sk)).cd * (state.passes.Skills and 0.7 or 1) * Balance.recharge(mine and mine.l or 1) * (not sk.awake and os.clock() < furyTill and Balance.Fury.cd or 1)
	cds[i], cdLen[i] = os.clock() + cd, cd
	if rigs[player] and not Anim[hero.skills[i].kind] then
		rigs[player].rig:castSkill()
	end
	Fx.text(root.Position + Vector3.new(0, 5, 0), hero.skills[i].name .. "!", Heroes.Elements[hero.element][2], 26)
	send("skill", i, target)
	if not Shapes.Walks[sk.kind] then
		-- встал сразу по нажатию. Точное время придёт вместе с фигурами удара (on.fx)
		Dash.hold(Shapes.delay(sk.kind) + 0.3, root, target)
		if Shapes.Hangs[sk.kind] and rigs[player] and rigs[player].rig.inAir then
			Dash.hover(Shapes.delay(sk.kind) + 0.3, Shapes.Hangs[sk.kind]) -- точное время придёт с on.fx
		end
	end
	if sk.kind == "crawl" then
		flowTill, flowTo = os.clock() + Shapes.delay("crawl") + Shapes.CrawlIn + (sk.n - 1) * Shapes.CrawlTick, target
		lockUntil = os.clock() + Shapes.delay("crawl") + Shapes.CrawlIn + (sk.n - 1) * Shapes.CrawlTick + 0.35
	elseif Shapes.Finale[sk.kind] then
		lockUntil = os.clock() + Shapes.delay(sk.kind) + Shapes.Finale[sk.kind] + 0.35
	end
	if sk.kind == "pips" or sk.kind == "rain" or sk.kind == "shoal" then
		-- очередь можно вести за курсором (на телефоне за ближайшим мобом, в шахте прицел остаётся прежним)
		local follow = dungeon ~= nil or not Ui.hitButton
		task.spawn(function()
			local stop = os.clock() + Shapes.delay(sk.kind) + (sk.kind == "shoal" and Shapes.ShoalHold or 2.6)
			local spot = target
			while follow and os.clock() < stop and state do
				task.wait(0.1)
				local r = rootOf(player)
				local to = r and not Ui.hitButton and skillTarget(r, sk)
				if r and Ui.hitButton then
					-- на телефоне очередь сама держит моба, в которого попал прицел
					local m = Aim.near(dungeon and dungeon.mobs or {}, spot, 14)
					spot = m and m.pos or spot
					to = m and spot
				end
				if to then
					send("aim", to)
					if rigs[player] then
						Fx.aimAt(rigs[player].rig, to)
					end
				end
			end
		end)
	end
end
Ui.onSkill = skill

-- воли мировых боссов: Iron, Seer's, King's. Включить можно и посреди скилла, что получилось, решает сервер
local function will(id)
	if not state or Ui.busy or watching() or downs[player.UserId] or not Treasures.ready(state, Treasures.ById[id]) then
		return
	end
	if Ui.willReady(id) then
		send("will", id)
	end
end
Ui.onWill = will
local WILL_KEYS = {}
for _, t in Treasures.Buttons do
	for _, k in { t.key, t.pad } do
		-- у миров клавиши общие: сработает то, что есть в этом мире
		WILL_KEYS[k] = WILL_KEYS[k] or {}
		table.insert(WILL_KEYS[k], t.id)
	end
end
function Ui.onAuto()
	auto = not auto
	Ui.setAuto(auto)
end

UserInputService.InputBegan:Connect(function(input, processed)
	if processed then
		return
	end
	if input.UserInputType == Enum.UserInputType.MouseButton1 then
		holding = true
	elseif input.KeyCode == Enum.KeyCode.Q or input.KeyCode == Enum.KeyCode.ButtonL1 then
		skill(1)
	elseif (input.KeyCode == Enum.KeyCode.E and promptsShown == 0) or input.KeyCode == Enum.KeyCode.ButtonR1 then
		skill(2)
	elseif input.KeyCode == Enum.KeyCode.R or input.KeyCode == Enum.KeyCode.ButtonL2 then
		skill(3)
	elseif input.KeyCode == Enum.KeyCode.F or input.KeyCode == Enum.KeyCode.ButtonY then
		-- во время катсцены та же кнопка её пропускает
		if Fx.Intro.active then
			Fx.Intro.skip()
		elseif Fx.Scene.active then
			Fx.Scene.skip()
		else
			skill(4)
		end
	elseif input.KeyCode == Enum.KeyCode.G or input.KeyCode == Enum.KeyCode.DPadDown then
		-- пробуждение: пятая кнопка, есть не у всех
		if Fx.Scene.active then
			Fx.Scene.skip()
		else
			skill(5)
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		holding = true
	elseif WILL_KEYS[input.KeyCode.Name] then
		for _, id in WILL_KEYS[input.KeyCode.Name] do
			will(id)
		end
	end
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.KeyCode == Enum.KeyCode.ButtonR2 then
		holding = false
	end
end)
UserInputService.TouchTapInWorld:Connect(function(pos, processed)
	if not processed then
		local inset = game:GetService("GuiService"):GetGuiInset()
		local i, id = Aim.armed()
		if i and state and state.equipped == id then
			return skill(i, pos + inset)
		end
		hit(pos + inset, true)
	end
end)
if Ui.hitButton then
	Ui.hitButton.InputBegan:Connect(function()
		holding = true
	end)
	Ui.hitButton.InputEnded:Connect(function()
		holding = false
	end)
end

-------------------------------------------------------------------------------
-- Модели героев у всех игроков. Обычно видно собственный скин игрока: модель невидима (bare), она считает позы,
-- а Avatar переносит их на скин. Если на героя надета его модель (кнопка в окне HEROES), сервер прячет скин и видно модель
local Avatar = Fx.Avatar
local function dropRig(p)
	if rigs[p] then
		if p == player then
			lamp.Parent = nil
		end
		if rigs[p].skin then
			Avatar.vanish(rigs[p].skin, false)
		end
		rigs[p].rig:destroy()
		if rigs[p].bar then
			rigs[p].bar.gui:Destroy()
		end
		rigs[p] = nil
	end
end
Players.PlayerRemoving:Connect(dropRig)

local REBIND = 2 -- одежда и суставы скина приходят не сразу: раз в столько секунд смотрим заново
local function bindSkin(r, ch)
	local gone = r.rig.gone
	if r.skin and r.skin.ch ~= ch then
		Avatar.vanish(r.skin, false)
	end
	r.skin = Avatar.bind(ch)
	r.rig.follow, r.rig.reach = Avatar.follow(r.skin), Avatar.reach(r.skin)
	if gone then
		Avatar.vanish(r.skin, true)
	end
end
-- земля под ступнями скина
local function feetOf(root, hum)
	local legs = hum.RigType == Enum.HumanoidRigType.R6 and 2 or hum.HipHeight
	return root.CFrame * CFrame.new(0, -(root.Size.Y / 2 + legs), 0)
end
local ROBLOX = { [Enum.HumanoidStateType.Swimming] = true, [Enum.HumanoidStateType.Climbing] = true, [Enum.HumanoidStateType.Seated] = true, [Enum.HumanoidStateType.Dead] = true, [Enum.HumanoidStateType.Ragdoll] = true, [Enum.HumanoidStateType.Physics] = true }
local maskAsked = false -- модель маски Tolm уже грузится
local frame = 0
local AFAR = 110 -- чужих героев дальше этого двигаем раз в три кадра: на таком расстоянии разницы не видно, а кадр легче
local tall -- насколько камера поднята рядом с великаном, 0..1. nil: великана нет, зум обычный
local function stepPlayers(dt, cam)
	frame += 1
	for i, p in Players:GetPlayers() do
		local root, hum = rootOf(p)
		local id = p:GetAttribute("Hero")
		local hero = id and Heroes.ById[id]
		-- шляпа и кирка от торговца: другая вещь = новая модель. m: у великана собралась настоящая сетка
		local loot = p:GetAttribute("Loot") or ""
		local masked = p:GetAttribute("SigMask") == true
		local key = id and id .. loot .. (p:GetAttribute("Evo") and "e" or "") .. (masked and (Dread.maskReady() and "M" or "m") or "") .. (p:GetAttribute("Hat") and "h" or "") .. (p:GetAttribute("Pick") and "p" or "") .. (p:GetAttribute("Costume") and "c" or "") .. (hero and Rig.meshReady(hero.look) and "m" or "")
		local r = rigs[p]
		local ink = p:GetAttribute("WillColor")
		if r and r.ink ~= ink then
			r.ink = ink
			Fx.Wills.tint(p.UserId, ink and Color3.fromHex(ink)) -- цвет обводки Iron Will
		end
		if r and (not root or r.hero ~= key) then
			dropRig(p)
			r = nil
		end
		if root and hum and hero then
			if not r then
				local look = table.clone(hero.look)
				look.hat = look.hat or p:GetAttribute("Hat") == true
				look.pick = look.pick or p:GetAttribute("Pick") == true
				look.loot = loot ~= "" and loot:split(",") or nil -- вещи мировых боссов
				look.mask = masked -- именная маска Tolm
				if masked and not maskAsked then
					maskAsked = true
					task.spawn(Props.mask) -- модель приедет, и ключ rigs поменяется сам
				end
				-- эволюционировал: на модели героя его маска. На скин игрока её не надеваем
				if hero.evolve and p:GetAttribute("Evo") and p:GetAttribute("Costume") then
					look.loot = look.loot or {}
					table.insert(look.loot, hero.evolve.item)
				end
				r = { hero = key, look = look, rig = Rig.new(look, Heroes.Elements[hero.element], p:GetAttribute("Costume") and hero.size or 1) }
				rigs[p] = r
				r.rig.human, r.rig.mine = true, p == player
				if downs[p.UserId] then
					-- модель собралась заново, а игрок всё ещё выбит
					r.rig:show("down", math.max(1, downs[p.UserId] - os.clock()))
				end
				if p == player then
					Fx.Forms.first(hero)
				end
				if p == player and (not hero.evolve or p:GetAttribute("Evo")) then
					Fx.Scene.prepare(hero)
					if hero.skills[1].kind == "toll" then
						Fx.Toll.warm()
					end
				end
				if not p:GetAttribute("Costume") then
					r.rig:setBare()
					bindSkin(r, p.Character)
					r.rig.realBody = function()
						return Avatar.body(r.skin)
					end
					r.rig.onHide = function(joint, on)
						Avatar.hide(r.skin, joint, on)
					end
					r.rig.onGone = function(gone)
						Avatar.vanish(r.skin, gone)
					end
					r.rig.tone = function()
						return Avatar.tone(r.skin) or Color3.fromHex(look.skin)
					end
				end
				if p == player then
					lamp.Parent = r.rig.parts[5]
				end
			end
			if r.skin and (r.skin.ch ~= p.Character or os.clock() - r.skin.at > REBIND) then
				bindSkin(r, p.Character)
			end
			if p == player then
				-- в модели великана камера смотрит выше, иначе видно только спину
				-- Morthul ростом с дом: чем ближе к нему, тем выше и дальше камера, иначе пасть с лучом за верхом экрана
				local want = 0
				if dungeon and dungeon.wb and dungeon.def and dungeon.def.id == "colossus" then
					for _, m in dungeon.mobs do
						want = 1 - math.clamp((((m.pos - root.Position) * Vector3.new(1, 0, 1)).Magnitude - 30) / 70, 0, 1)
					end
					tall = tall or 0
				end
				if tall then
					tall += (want - tall) * math.min(1, dt * 2.5)
					local near = dungeon and 20 + 20 * tall or 0.5
					if math.abs(player.CameraMinZoomDistance - near) > 0.2 then
						player.CameraMinZoomDistance = near
					end
					if not dungeon and tall < 0.01 then
						tall = nil
					end
				end
				local up = Vector3.new(0, 2.6 * (r.rig.scale - 1) + 12 * (tall or 0), 0)
				if (hum.CameraOffset - up).Magnitude > 0.02 then
					hum.CameraOffset = up
				end
			end
			-- союзник в бою с мировым боссом: полоска над головой, видно, кого пора спасать. Упал: вместо неё табличка Rescue
			local hp = p ~= player and dungeon and dungeon.wb and p:GetAttribute("InBoss") and p:GetAttribute("Hp") or nil
			if hp and not downs[p.UserId] then
				if not r.bar or r.bar.gui.Parent ~= root then
					r.bar = Bars.over(root, { w = 104, h = 16, up = 5.4, life = true, far = 220 })
					r.bar:set(hp, true)
				end
				r.bar.gui.Enabled = true
				r.bar:set(hp)
			elseif r.bar then
				r.bar.gui.Enabled = false
			end
			local far = (root.Position - cam.CFrame.Position).Magnitude
			local show = far < 350 and (p ~= player or far > 2.5) or p == player and Fx.Scene.active
			r.rig.model.Parent = show and rigFolder or nil
			r.wait = (r.wait or 0) + dt
			if show and (p == player or far < AFAR or r.rig.dancing or (frame + i) % 3 == 0) then
				local past = r.wait
				r.wait = 0
				local feet = feetOf(root, hum)
				r.feet = feet
				local v = root.AssemblyLinearVelocity
				-- плывёт, лезет или сидит: это умеет только анимация Roblox. В остальное время стойка, бег и прыжок свои
				local st = hum:GetState()
				r.rig.own = r.skin ~= nil and not ROBLOX[st]
				r.rig.inAir = st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
				local cfs = r.rig:step(math.min(past, 0.1), feet, Vector3.new(v.X, 0, v.Z).Magnitude)
				workspace:BulkMoveTo(r.rig.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
		end
	end
end

-- позы на скин: после анимаций Roblox и до физики, иначе их перезапишет обычная ходьба
RunService.Stepped:Connect(function(_, dt)
	for _, r in rigs do
		if r.skin and r.feet and r.rig.model.Parent and r.skin.root and r.skin.root.Parent then
			Avatar.pose(r.skin, r.rig, dt or 1 / 60, r.feet)
		end
	end
end)

-------------------------------------------------------------------------------
-- NPC у спавна: сервер ставит опору с ProximityPrompt, тут рисуем модель, фразу и «!»
local npcRigs = {} -- ["smith"] = { part, rig, npc, alert }


ProximityPromptService.PromptShown:Connect(function()
	promptsShown += 1
end)
-- порталы: в подсказке записано, какую команду послать серверу
ProximityPromptService.PromptTriggered:Connect(function(prompt)
	local v = prompt:GetAttribute("Send")
	if type(v) == "string" and not Ui.busy then
		send(v)
	end
end)
ProximityPromptService.PromptHidden:Connect(function()
	promptsShown = math.max(0, promptsShown - 1)
end)

local function say(part, text)
	local old = part:FindFirstChild("Bubble")
	if old then
		old:Destroy()
	end
	local g = Instance.new("BillboardGui")
	g.Name = "Bubble"
	g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromOffset(260, 64), Vector3.new(0, 5.6, 0), 60
	g.AlwaysOnTop = true -- иначе фразу закроет крыша таверны
	local f = Instance.new("TextLabel")
	f.Size, f.BackgroundColor3, f.BackgroundTransparency = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 0.05
	f.Font, f.TextScaled, f.TextWrapped, f.TextColor3 = Enum.Font.GothamBold, true, true, Color3.fromRGB(30, 26, 44)
	f.Text = text
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 14)
	c.Parent = f
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft, pad.PaddingRight, pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 8), UDim.new(0, 8), UDim.new(0, 4), UDim.new(0, 4)
	pad.Parent = f
	f.Parent = g
	g.Parent = part
	task.delay(3.5, function()
		if g.Parent then
			g:Destroy()
		end
	end)
end

-- как одеты торговцы: 0 обычно, 1 страшно, но модели ещё едут, 2 страшно
local function npcDress()
	return Npcs.spooky(Scenery.world) and (Dread.ready() and 2 or 1) or 0
end
local function addNpc(key, part)
	local npc = Npcs.ById[part:GetAttribute("Npc")]
	if not npc or npcRigs[key] then
		return
	end
	local r = { npc = npc, part = part, rig = Rig.new(Npcs.look(npc, Scenery.world), npc.colors, Npcs.SIZE), dress = npcDress() }
	npcRigs[key] = r
	local prompt = part:FindFirstChildOfClass("ProximityPrompt")
	if prompt then
		-- NPC общие: сервер всё равно проверяет расстояние
		prompt.Enabled = true
		prompt.Triggered:Connect(function()
			if dungeon or Ui.busy then
				return
			end
			if not r.rig:show("enter") then
				r.rig:castSkill()
			end
			Fx.sound("ui")
			local lines = Npcs.spooky(Scenery.world) and npc.dread or npc.lines
			say(part, lines[math.random(1, #lines)])
			Ui.openNpc(npc.panel, part)
		end)
	end
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffsetWorldSpace, g.MaxDistance, g.Enabled = UDim2.fromOffset(40, 40), part.CFrame.LookVector * 9.5 + Vector3.new(0, 14.6, 0), 200, false
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Font, t.TextScaled = UDim2.fromScale(1, 1), 1, Enum.Font.GothamBold, true
	t.Text, t.TextColor3, t.TextStrokeTransparency = "!", Color3.fromRGB(255, 200, 60), 0
	t.Parent = g
	g.Parent = part
	r.alert = g
end

-- гирлянды таверны: раз в BLINK секунд цвета сдвигаются на один огонёк
local LIGHTS = { Color3.fromHex("FF4B4B"), Color3.fromHex("FFD23F"), Color3.fromHex("4BE36B"), Color3.fromHex("4BB8FF") }
local BLINK = 0.8
local blinkAt, blinkTurn = 0, 0
local function stepLights(cam)
	if os.clock() < blinkAt then
		return
	end
	blinkAt = os.clock() + BLINK
	blinkTurn += 1
	local street = workspace:FindFirstChild("Street")
	local booths = street and street:FindFirstChild("Booths")
	for _, booth in booths and booths:GetChildren() or {} do
		local bulbs = booth:FindFirstChild("Bulbs")
		local list = bulbs and bulbs:GetChildren() or {}
		-- в мире 2 гирлянд нет: их спрятал Haunt
		if list[1] and list[1]:GetAttribute("Haunt") == nil and (list[1].CFrame.Position - cam.CFrame.Position).Magnitude < 180 then
			for _, b in list do
				local i = tonumber(b.Name) or 0
				b.Color = LIGHTS[(i + blinkTurn) % 4 + 1]
				b.Transparency = (i + blinkTurn) % 2 == 0 and 0 or 0.35
			end
		end
	end
end

-- кулак над шатром мастера чернил светится твоим цветом Iron Will
local fistLine
local function stepFist(cam)
	if fistLine and not fistLine.Parent then
		fistLine = nil
	end
	local street = workspace:FindFirstChild("Street")
	local swaps = street and street:FindFirstChild("Swaps")
	local f = swaps and swaps:FindFirstChild("inkfist1")
	local part = f and f:FindFirstChildWhichIsA("BasePart")
	local close = part ~= nil and (part.CFrame.Position - cam.CFrame.Position).Magnitude < 150
	if not close then
		if fistLine then
			fistLine.Enabled = false
		end
		return
	end
	if not fistLine then
		fistLine = Instance.new("Highlight")
		fistLine.FillTransparency, fistLine.DepthMode = 1, Enum.HighlightDepthMode.Occluded
		fistLine.Parent = Fx.folder
	end
	fistLine.Enabled, fistLine.Adornee = true, part
	fistLine.OutlineColor = Color3.fromHex(player:GetAttribute("WillColor") or Balance.Wills.iron.color)
	fistLine.OutlineTransparency = 0.12 + 0.12 * math.sin(os.clock() * 2.4)
end

-- свой остров: зелёная рамка и стрелка. Видит только хозяин.
local function markSigns()
	local street = workspace:FindFirstChild("Street")
	local signs = street and street:FindFirstChild("Signs")
	for _, f in signs and signs:GetChildren() or {} do
		local mine = f:GetAttribute("Owner") == player.UserId
		local board = f:FindFirstChild("Board")
		local mark = board and board:FindFirstChild("Mine")
		if board and mine and not mark then
			mark = Instance.new("BillboardGui")
			mark.Name = "Mine"
			mark.Size, mark.StudsOffsetWorldSpace, mark.MaxDistance, mark.LightInfluence = UDim2.fromOffset(210, 84), Vector3.new(0, 7, 0), 600, 0
			for i, text in { "YOUR ISLAND", "⬇" } do
				local t = Instance.new("TextLabel")
				t.Position, t.Size = UDim2.fromScale(0, i == 1 and 0 or 0.5), UDim2.fromScale(1, 0.5)
				t.BackgroundTransparency, t.Font, t.TextScaled = 1, Enum.Font.GothamBold, true
				t.TextColor3, t.TextStrokeTransparency, t.Text = Color3.fromRGB(90, 255, 120), 0, text
				t.Parent = mark
			end
			mark.Parent = board
		elseif mark and not mine then
			mark:Destroy()
		else
			continue
		end
		local color = mine and Color3.fromRGB(70, 255, 110) or Color3.fromHex("FFD98A")
		for _, p in f:GetChildren() do
			if p.Name == "Glow" then
				p.Color = color
			end
		end
		local light = board:FindFirstChildOfClass("PointLight")
		if light then
			light.Color = color
		end
	end
end

local function stepNpcs(dt, cam)
	local street = workspace:FindFirstChild("Street")
	local f = street and street:FindFirstChild("Npcs")
	for _, part in f and f:GetChildren() or {} do
		if not npcRigs[part.Name] and state then
			addNpc(part.Name, part)
		end
	end
	for key, r in npcRigs do
		local part = r.part
		if not part.Parent then
			r.rig:destroy()
			npcRigs[key] = nil
		else
			if r.dress ~= npcDress() then -- игрок в другом мире: торговцы там одеты по-другому
				r.dress = npcDress()
				r.rig:destroy()
				r.rig = Rig.new(Npcs.look(r.npc, Scenery.world), r.npc.colors, Npcs.SIZE)
			end
			local show = (part.CFrame.Position - cam.CFrame.Position).Magnitude < 160
			r.rig.model.Parent = show and rigFolder or nil
			if show then
				local cfs = r.rig:step(dt, part.CFrame * CFrame.new(0, -part.Size.Y / 2, 0), 0)
				workspace:BulkMoveTo(r.rig.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
			if r.alert then
				r.alert.Enabled = Ui.alerts[r.npc.id] == true and Ui.open ~= r.npc.panel
			end
		end
	end
	-- отошёл от NPC: окно закрывается
	local root = rootOf(player)
	if Ui.npcPart and Ui.open and (not root or (root.Position - Ui.npcPart.CFrame.Position).Magnitude > Balance.NpcRange - 1) then
		Ui.toggle(nil)
	end
end

-------------------------------------------------------------------------------
-- Данж
-- матрос из команды Morrow
local MATE = { beast = "mate", mesh = "MateMesh" }
local Foes = require(Shared.Foes)
local FoeList, Boss = Foes.List, Foes.Boss
-- запасное тело, пока сетки нет, лежит в самой модели. elite: видны накидка и эполеты
local function mobLook(kind, elite)
	return { beast = kind, mesh = FoeList[kind].mesh, elite = elite }
end

-- СЦЕНА МИРОВОГО БОССА (выход и смерть Morrow): пока камера у неё, меню спрятано и герой стоит. afterScene: то, что покажем, когда она кончится
local waiting = {}
local function afterScene(fn)
	if Fx.Intro.active then
		table.insert(waiting, fn)
	else
		fn()
	end
end
local function sceneOver()
	Ui.hide(false)
	Dash.free()
	local list = waiting
	waiting = {}
	for _, fn in list do
		fn()
	end
end
local function sceneOn(on, len)
	if on then
		Ui.hide(true)
		Dash.stop()
		Dash.hold(len)
	end
end

local function addMob(info)
	local hero = dungeon.hero
	local lord = Fx.Bosses[info.kind] -- мировой босс
	local boss = info.kind == "boss" or lord ~= nil
	local look
	if lord then
		look = { beast = info.kind, mesh = Rig.Beasts[info.kind] }
	elseif info.kind == "mate" then
		look = MATE
	else
		look = boss and hero.look or mobLook(info.kind, info.elite)
	end
	-- великан и боссом выше остальных
	local scale = info.scale * (boss and hero and hero.size and Boss.giant or 1)
	-- босс это та самая фигура, что ждала на помосте (Intro). Зал ещё не пришёл: собираем новую
	local stage = boss and dungeon.stage
	local waited = stage and stage.take()
	local rig = waited or Rig.new(look, dungeon.colors, scale)
	rig.model.Parent = rigFolder
	local m = { id = info.id, rig = rig, pos = info.pos, to = info.pos, hp = info.hp, max = info.max, scale = scale, boss = boss, kind = info.kind, elite = info.elite, face = Vector3.new(0, 0, 1) }
	dungeon.mobs[info.id] = m
	if boss then
		dungeon.boss = m
		local here = dungeon
		local function fight(seen) -- seen: имя он уже видел крупно, второй раз не пишем поверх полосок
			if dungeon == here and here.boss == m then
				local W = Balance.WB
				if here.wb then
					Ui.bossLook(nil, "👑", here.bossColor, { W.Phase2, W.Phase3, W.Rage })
				else
					Ui.bossLook(hero.id, nil, here.bossColor, here.easy and Boss.easyPhases or Boss.phases)
				end
				Ui.bossBar(here.bossName, m.hp, m.max, here.barColor)
				if not seen then
					Ui.toast("BOSS: " .. here.bossName, here.bossColor)
				end
			end
		end
		if waited then
			-- появление: камера, имя, SKIP. Герой игрока в это время стоит, полоса босса придёт в конце
			local watched = false
			stage.play(m, info.intro or 1, { hero.id:upper(), hero.title:upper() }, function(skipped)
				Ui.hide(false)
				Dash.free()
				if skipped then
					C2S:FireServer("bossSkip")
				end
				fight(watched and not skipped)
			end)
			watched = Fx.Intro.active
			if Fx.Intro.active then
				Ui.hide(true)
				Dash.stop()
				Dash.hold(info.intro or 1)
			end
		elseif lord then
			-- выход с камерой, полоса босса придёт в конце
			sceneOn(lord.enter(m, info.intro, function()
				sceneOver()
				fight()
			end), info.intro)
			return
		else
			fight()
			Fx.addShake(1)
			if hero then
				Fx.heroSound(hero.id, "summon")
			else
				Fx.sound("roar")
			end
		end
		if dungeon.wb then
			rig:setCracks(dungeon.phase == 3 and Color3.fromRGB(255, 50, 40) or dungeon.colors[1])
		end
	else
		-- полоска здоровья и имя: у элиты больше, золотая и со звездой
		local foe = FoeList[info.kind]
		local elite = info.elite
		m.bar = Bars.over(rig.parts[5] or rig.parts[1], {
			w = elite and 150 or 114, h = elite and 21 or 17, up = 4.7 * info.scale, color = elite and Bars.GOLD or Bars.RED, rim = elite and Color3.fromHex("A8741A") or nil,
			name = foe and (elite and "⭐ " or "") .. foe.name:upper() or nil, nameColor = elite and Color3.fromRGB(255, 214, 100) or Color3.fromRGB(235, 238, 250),
		})
		m.bar:set(info.hp / info.max, true)
	end
	if FoeList[info.kind] then
		Fx.Foes.arrive(m, dungeon.colors)
	elseif not waited then
		Fx.burst({ { a = info.pos + Vector3.new(0, 2, 0), r = 3 * math.min(info.scale, 3) } }, dungeon.colors, "smash")
	end
end

local dying = {} -- мобы, которые доигрывают смерть
local function dropMob(id, boom)
	local m = dungeon and dungeon.mobs[id]
	if m then
		dungeon.mobs[id] = nil
		m.gone = true -- удар, который он готовил, отменён: зона гаснет
		Fx.unwarn(m.zone)
		if boom and not FoeList[m.kind] then
			Fx.burst({ { a = m.pos + Vector3.new(0, 2 * m.scale, 0), r = 4 * math.min(m.scale, 3) } }, dungeon.colors, "smash")
		end
		if boom then
			local lord = Fx.Bosses[m.kind]
			if lord then
				sceneOn(lord.fallen(m, sceneOver), lord.FallLen)
			end
			-- своя смерть: ещё немного видно, но в бою его уже нет
			local left = m.rig:die()
			if m.bar then
				m.bar.gui.Enabled = false
			end
			if left > 0 then
				table.insert(dying, { rig = m.rig, at = CFrame.lookAt(m.pos, m.pos + m.face), left = left, boss = m.boss })
				return
			end
		end
		m.rig:destroy()
	end
end
local function stepDying(dt)
	for i = #dying, 1, -1 do
		local d = dying[i]
		d.left -= dt
		if d.left <= 0 then
			table.remove(dying, i)
			d.rig:destroy()
		else
			workspace:BulkMoveTo(d.rig.parts, Fx.Tide.stepMob(d.rig, dt, d.at, 0, d.boss), Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

local function stepMobs(dt)
	stepDying(dt)
	if not dungeon then
		return
	end
	if dungeon.stage then
		dungeon.stage.step(dt)
	end
	Fx.Intro.step(dt)
	local root = rootOf(player)
	for _, m in dungeon.mobs do
		if m.stage then
			continue -- появляется: его ведёт Intro
		end
		local old = m.pos
		if m.fly then
			-- рывок рисуем сами, плавно: сервер присылает место только 10 раз в секунду
			local f = m.fly
			f.t += dt
			m.pos = f.a:Lerp(f.b, math.min(1, f.t / f.time))
			if f.t > f.time + 0.15 then
				m.fly = nil
			end
		else
			m.pos = m.pos:Lerp(m.to, 1 - math.exp(-dt * 12))
		end
		local move = (m.pos - old).Magnitude / math.max(dt, 1e-3)
		local held = os.clock() < (m.held or 0)
		if root then
			local d = root.Position - m.pos
			d = Vector3.new(d.X, 0, d.Z)
			local foe = FoeList[m.kind]
			if held then
				-- King's Will: замер, за игроком не поворачивается
			elseif m.lock and os.clock() < m.lock.till then
				m.face = m.face:Lerp(m.lock.face, 1 - math.exp(-dt * (m.kind == "colossus" and 5 or 16))) -- уже прицелился: за игроком не поворачивается
			elseif foe and foe.turn then
				-- щитоносец разворачивается медленно, как на сервере: его щит можно обойти
				local u = m.face.Unit
				local turn = os.clock() < (m.still or 0) and 0 or foe.turn * dt
				if d.Magnitude > 0.5 then
					m.face = CFrame.Angles(0, math.clamp(math.atan2(u:Cross(d.Unit).Y, u:Dot(d.Unit)), -turn, turn), 0) * u
				end
			elseif d.Magnitude > 0.5 then
				-- великан разворачивается медленно, переступая
				local f = m.face:Lerp(d.Unit, 1 - math.exp(-dt * (m.kind == "colossus" and 2.2 or 9)))
				m.rig.eye = m.kind == "colossus" and root.Position or nil -- провожает игрока головой
				m.face = f.Magnitude > 0.01 and f or d.Unit
			end
		end
		-- Leaden Sky вжимает моба в пол. King's Will: солдат падает и дрожит, пока она держит, остальные просто замерли
		local lies = held and not m.boss and m.rig.soldier
		m.rig.felled = lies and 1 or 0
		local cfs = Fx.Tide.stepMob(m.rig, held and not m.boss and not lies and 0 or dt, CFrame.lookAt(m.pos, m.pos + m.face), move > 1 and move or 0, m.boss)
		workspace:BulkMoveTo(m.rig.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function clearDungeon()
	if dungeon then
		for id in table.clone(dungeon.mobs) do
			dropMob(id, false)
		end
		if dungeon.stage then
			dungeon.stage.stop()
			Ui.hide(false)
		end
		if Fx.Intro.active then
			Fx.Intro.stop(true)
			sceneOver()
		end
		dungeon = nil
		Fx.Rescue.clear()
		if downs[player.UserId] then
			Dash.free()
			lockUntil = 0
			if rigs[player] then
				rigs[player].rig.dancing = nil
			end
		end
		downs = {}
		Ui.fallen(nil)
		for _, b in Fx.Bosses do
			b.stop()
		end
		Fx.Fort.mood(nil)
		Ui.dungeon(false)
		Fx.Curses.clear()
		Ui.curse(nil)
	end
end

PosEvent.OnClientEvent:Connect(function(list)
	if not dungeon then
		return
	end
	for i = 1, #list, 3 do
		local m = dungeon.mobs[list[i]]
		if m then
			m.to = Vector3.new(list[i + 1], dungeon.center.Y, list[i + 2])
		end
	end
end)

-------------------------------------------------------------------------------
-- События с сервера
local on = {}
local closedGate -- данж, окно которого закрыли крестиком
local rolling = false

function on.state(s)
	-- сменил героя: звучит его призыв (первый призыв озвучивает окно героя)
	if state and state.equipped ~= "" and s.equipped ~= state.equipped then
		Fx.heroSound(s.equipped, "summon")
	end
	state = s
	Ui.setState(s)
	if not s.rolled and not rolling then
		Ui.askRoll()
	end
end
function on.rolled(id)
	rolling = true
	Ui.playRoll(id)
	rolling = false
end
-- первый раз в новом мире: подарили героя этого мира
function on.recruit(id)
	task.delay(0.6, Ui.recruit, id)
end
function on.note(text, color)
	Ui.toast(text, color)
	if color == "good" and text:sub(1, 7) == "Bought " then
		Fx.sound("buy")
	elseif color == "good" then
		Fx.sound("good")
	end
end
function on.act(userId, kind, pos)
	local p = Players:GetPlayerByUserId(userId)
	if p and rigs[p] then
		rigs[p].rig:punch(typeof(pos) == "Vector3" and pos or nil)
	end
end
-- другой игрок ведёт очередь семян
function on.aim(userId, target)
	local p = Players:GetPlayerByUserId(userId)
	if p and p ~= player and rigs[p] and typeof(target) == "Vector3" then
		Fx.aimAt(rigs[p].rig, target)
	end
end
function on.fx(userId, shapes, element, kind, delay, heroId, i)
	local cam = workspace.CurrentCamera
	if (shapes[1].a - cam.CFrame.Position).Magnitude > 260 then
		return
	end
	local p = Players:GetPlayerByUserId(userId)
	local hero = Heroes.ById[heroId]
	local mine = p == player
	if mine then
		-- герой стоит до конца скилла, рывки делает сам. Лужа и торнадо ходят вместе с героем
		Dash.stop()
		local busy = Shapes.busy(kind, shapes)
		if not Shapes.Walks[kind] and not Balance.SceneSafe[kind] then
			Dash.hold(busy)
		end
		if Dash.hovering() then
			Dash.hover(delay + 0.12)
		end
		lockUntil = math.max(lockUntil, os.clock() + busy)
		Dash.start(kind, shapes)
	end
	-- у своего игрока самый сильный скилл идёт катсценой, остальные видят удар в мире
	if mine and rigs[p] and hero and Fx.Scene.has(kind) then
		Ui.hide(true)
		Fx.Scene.play({ hero = hero, look = rigs[p].look, i = i, wind = delay, ch = rigs[p].skin and p.Character or nil, size = not rigs[p].skin and hero.size or nil, onEnd = function()
			Ui.hide(false)
			C2S:FireServer("awake")
		end })
	elseif mine and Balance.SceneSafe[kind] then
		C2S:FireServer("awake") -- сцены не будет (в Roblox включено «меньше движения»)
	end
	if p and rigs[p] then
		if hero and Anim[kind] then
			Fx.blade(rigs[p].rig, kind, shapes, delay, heroId, "w" .. i, mine, Fx.Scene.active and mine)
		elseif p ~= player then
			rigs[p].rig:castSkill()
		end
	end
	local colors = Heroes.Elements[element]
	if kind == "meteor" then
		Fx.fall(shapes[1].a, shapes[1].r, colors, delay)
	end
	task.delay(delay, function()
		-- катсцену могли уже пропустить: тогда взрыв в мире полный
		Fx.burst(shapes, colors, kind, heroId, "s" .. i, mine, Fx.Scene.active and mine)
	end)
end
-- пробуждение сработало: герой красный, его скиллы другие. time 0: сила ушла
function on.fury(userId, time)
	local p = Players:GetPlayerByUserId(userId)
	if not p then
		return
	end
	if p == player then
		furyTill = os.clock() + time
		if time > 0 then
			for i, sk in Heroes.ById[state.equipped].skills do
				if not sk.awake then
					cds[i] = 0
				end
			end
		end
		Ui.fury(time)
	end
	Fx.Rage.fury(userId, time, function()
		return rigs[p] and rigs[p].rig
	end, function()
		return rigs[p] and rigs[p].skin and p.Character
	end)
end
function on.broke(userId, list, coins, total)
	local cam = workspace.CurrentCamera
	local who = Players:GetPlayerByUserId(userId)
	local from = who and rootOf(who)
	local world = userId == player.UserId and state and state.world
	Fx.Crumble.burst(list, from and from.CFrame.Position or list[1][1], total or #list, function(pos)
		return world and Worlds.layerAt(world, math.max(0, math.floor((Config.SurfaceY - pos.Y) / Config.Cell))).mat or Enum.Material.Slate
	end)
	for _, b in list do
		if (b[1] - cam.CFrame.Position).Magnitude < 140 then
			Fx.Wills.impact(userId, b[1]) -- под Iron Will и после King's Will удар бьёт волной и рвёт изнутри
			if b[3] then
				Fx.chunks(b[1], Worlds.Ores[b[3]].color, 3, 26, Enum.Material.Neon, 0.6)
			end
		end
	end
	if userId ~= player.UserId then
		return
	end
	Fx.sound("crunch")
	if coins then
		Ui.loot("coins", "coins", Ui.P.yellow, coins)
	end
	for _, b in list do
		if b[3] then
			local ore = Worlds.Ores[b[3]]
			Ui.loot(ore.id, ore.name, ore.color:Lerp(Color3.new(1, 1, 1), 0.55), b[4] or 1)
			Fx.Ores.fly(b[3], b[1], function()
				local r = rootOf(player)
				return r and r.Position
			end)
			Fx.sound("ore")
		end
	end
end
-- кусок руды остался без опоры и упал на дно ямы
function on.sink(from, to, color)
	if (from - workspace.CurrentCamera.CFrame.Position).Magnitude < 140 then
		Fx.Crumble.sink(from, to, color)
	end
end
-- пассивка именной реликвии: у кого угодно видно эффект, свой значок обновляется отдельно
function on.charm(userId, ev, a)
	local who = Players:GetPlayerByUserId(userId)
	local root = who and rootOf(who)
	if root and not Fx.Scene.active then
		Fx.Charms.play(ev, a, root)
	end
	if ev == "awake" and who and rigs[who] and rigs[who].rig.wakeMask then
		rigs[who].rig:wakeMask(a)
	end
end
-- по Tolm ударили, пока он в стойке
function on.parry(userId)
	local who = Players:GetPlayerByUserId(userId)
	if who and rigs[who] and not Fx.Scene.active then
		Fx.Toll.guarded(rigs[who].rig)
	end
end
function on.charmHud(ev, n)
	if ev == "refund" then
		cds[n[1]] -= n[2]
	else
		Ui.charm(ev, n)
	end
end
function on.worldClear(w)
	auto = false
	Ui.setAuto(false)
	Ui.worldClear(w)
end

function on.dStart(info)
	clearDungeon()
	Ui.showGate(nil)
	local hero = info.hero and Heroes.ById[info.hero]
	dungeon = { hero = hero, center = info.center, mobs = {}, wb = info.wb, easy = info.easy, phase = 1 }
	if hero then
		dungeon.colors = Heroes.Elements[hero.element]
		dungeon.bossName = hero.id:upper() .. ", " .. hero.title
		dungeon.bossColor = Heroes.Rarities[hero.rarity].color
		dungeon.barColor = dungeon.colors[1] -- полоска цвета стихии, ободок портрета цвета редкости
		-- в дальнем конце зала помост, на нём ждёт сам герой: сначала видно, за кем пришёл, потом с ним же и дерёшься
		local colors, center = dungeon.colors, info.center
		dungeon.stage = Fx.Intro.hall(hero, colors, function()
			for _, a in workspace.Arenas:GetChildren() do
				local core = a:FindFirstChild("Prison") and a.Prison:FindFirstChild("Core")
				if core and (core.CFrame.Position - center - Foes.Cell).Magnitude < 20 then
					return a
				end
			end
			return nil
		end, function(scale)
			local rig = Rig.new(hero.look, colors, scale)
			rig.model.Parent = rigFolder
			return rig
		end)
	else
		dungeon.def = Balance.WBById[info.boss]
		dungeon.colors = { Color3.fromHex("FF2A3C"), Color3.fromHex("FFE0D2") } -- до первого wbPhase, дальше их ведёт Crimson
		dungeon.bossName = (info.name or "World Boss"):upper()
		dungeon.bossColor = Color3.fromHex("E3263F")
		dungeon.barColor = dungeon.bossColor
	end
	Ui.dungeon(true)
	Fx.sound("dungeon")
	Ui.dungeonHp(info.hp, info.hp, true)
	if info.wb then
		Ui.dungeonWave({ text = "WORLD BOSS" })
		Fx.Bosses[dungeon.def.id].begin(dungeon) -- краски и небо дальше ведёт он
	end
	showTarget(nil)
end
function on.dSpawn(info)
	if dungeon then
		addMob(info)
	end
end
function on.dWave(i)
	if dungeon then
		if dungeon.stage and i.wave > 1 and not i.boss then
			dungeon.stage.crack(i.wave)
		end
		Ui.dungeonWave(i)
		Ui.dungeonHp(i.hp, i.max)
	end
end
function on.dHp(hp, max, dmg)
	Ui.dungeonHp(hp, max)
	if not dmg or dmg <= 0 then
		return
	end
	Fx.addShake(0.6)
	Fx.sound("hurt")
	if rigs[player] then
		rigs[player].rig:hurt(dmg / math.max(1, max) * 6)
	end
	local root = rootOf(player)
	if root then
		Fx.text(root.Position + Vector3.new(0, 4, 0), "-" .. math.ceil(dmg), Color3.fromRGB(255, 70, 70), 26)
	end
end
-- порча солдата: kind из Foes.Curse, t: сколько секунд
function on.dCurse(kind, t)
	if not dungeon then
		return
	end
	Fx.Curses.show(kind, t)
	Ui.curse(kind, t)
	if kind == "stun" then
		-- герой стоит, шатается и ничего не может
		Dash.stop()
		Dash.hold(t)
		lockUntil = math.max(lockUntil, os.clock() + t)
		Aim.drop()
		if rigs[player] then
			rigs[player].rig:show("dizzy", t)
		end
		Fx.sound("heavy", 1.4)
	elseif kind == "disarm" then
		Aim.drop()
		Fx.sound("slash", 0.7)
	elseif kind == "chain" then
		Fx.sound("heavy", 2)
	end
end
function on.dHit(id, dmg, hp, crit, max, blocked)
	local m = dungeon and dungeon.mobs[id]
	if not m then
		return
	end
	m.hp = hp
	m.max = max or m.max
	if blocked then
		Fx.Foes.block(m)
	end
	if dmg > 0 then Fx.text(m.pos + Vector3.new(0, 4.5 * m.scale, 0), fmt(dmg) .. (crit and "!" or ""), crit and Color3.fromRGB(255, 200, 60) or Color3.new(1, 1, 1), crit and 36 or 25) end
	Fx.chunks(m.pos + Vector3.new(0, 2.5 * m.scale, 0), dungeon.colors[2], 2, 20, Enum.Material.Neon, 0.5)
	if m.boss then
		Ui.bossBar(dungeon.bossName, hp, m.max, dungeon.barColor)
	elseif m.bar then
		m.bar:set(hp / m.max)
	end
	if dmg > 0 then
		local root = rootOf(player)
		if root and (root.Position - m.pos).Magnitude < 34 then
			Fx.Wills.impact(player.UserId, m.pos + Vector3.new(0, 2.6 * m.scale, 0))
		end
		m.rig:hurt(m.boss and 0.4 or 1)
	end
	if hp <= 0 then
		dropMob(id, true)
	end
end
function on.dAtk(id)
	local m = dungeon and dungeon.mobs[id]
	if m then
		m.rig:punch()
	end
end
-- скилл моба, рывок, серия или крик босса
function on.dFoe(id, kind, shapes, delay, n)
	local m = dungeon and dungeon.mobs[id]
	if kind == "last" then
		-- мортирщик уже убит: взрывается его бочонок
		Fx.warn(shapes, delay)
		return Fx.Foes.cast(m or { pos = shapes[1].a, scale = 1 }, kind, shapes, delay, { colors = dungeon and dungeon.colors })
	end
	if not m then
		return
	end
	if kind ~= "dash" then
		m.zone = Fx.warn(shapes, delay)
	end
	m.still = os.clock() + delay + 0.4
	Fx.Foes.cast(m, kind, shapes, delay, { colors = dungeon.colors, n = n })
end
function on.dMend(id, list)
	local m = dungeon and dungeon.mobs[id]
	local who = {}
	for i = 1, #list, 2 do
		local n = dungeon and dungeon.mobs[list[i]]
		if n then
			n.hp = list[i + 1]
			if n.bar then
				n.bar:set(n.hp / n.max)
			end
			table.insert(who, n)
		end
	end
	if m then
		Fx.Foes.mend(m, who)
	end
end
function on.dPhase(phase)
	local m = dungeon and dungeon.boss
	if m then
		local name = dungeon.bossName:match("^[^,]+")
		Ui.toast(phase == 3 and "LAST STAND: " .. name .. "!" or name .. " IS ANGRY!", "bad")
		Fx.Foes.aura(m, phase == 3 and Color3.fromRGB(255, 60, 50) or dungeon.colors[1], 2.2 * m.scale)
	end
end
function on.dCast(id, shapes, element, kind, name, delay, turn, o)
	local d = dungeon
	local m = d and d.mobs[id]
	if not m then
		return
	end
	local stuns = m.stuns -- King's Will сорвал удар: дальше его не рисуем
	if m.boss and name ~= "" then
		-- удар начался: вместо прогноза настоящая красная зона
		Fx.Wills.unsee()
		Ui.foresee(nil)
	end
	local lord = Fx.Bosses[m.kind]
	if lord then
		lord.warn(kind, shapes, delay, o)
	else
		m.zone = Fx.warn(shapes, delay)
	end
	if name ~= "" then
		Fx.text(m.pos + Vector3.new(0, 6.4 * m.scale, 0), name .. "!", Heroes.Elements[element][2], 32)
	end
	if lord then
		if name ~= "" then
			Fx.sound("warn")
		end
		return lord.cast(m, kind, shapes, delay, o)
	end
	if #shapes == 0 then
		return m.rig:castSkill()
	end
	local anim = d.hero and Anim[kind]
	local wind = Shapes.bossWind(kind)
	task.delay(delay - wind, function()
		if m.stuns ~= stuns then
			return
		elseif dungeon == d and d.mobs[id] and anim then
			Fx.blade(m.rig, kind, shapes, wind, d.hero.id, "w" .. turn)
		elseif dungeon == d then
			m.rig:castSkill()
		end
	end)
	task.delay(delay, function()
		if dungeon == d and d.mobs[id] and m.stuns == stuns then
			Fx.burst(shapes, Heroes.Elements[element], kind, d.hero and d.hero.id, "s" .. turn, true)
		end
	end)
end
-- got: выпавшие вещи для эволюции, их показываем после героя
function on.dEnd(win, id, kind, n, extra, got)
	if win then
		local sub = kind == "new" and "New hero unlocked!" or kind == "star" and "Duplicate! Star " .. tostring(n) .. ": power +" .. math.floor(Balance.StarPower * 100 + 0.5) .. "%" or "Max stars! You got " .. fmt(n) .. " coins"
		if extra then
			sub ..= "  ·  " .. extra
		end
		if rigs[player] then
			rigs[player].rig:show("win")
		end
		task.wait(1.6)
		Ui.reveal(id, "HERO FREED!", sub, "AWESOME", got and #got > 0 and function()
			Ui.treasure(got)
		end or nil)
	else
		Ui.toast("Defeated! Level up and try again", "bad")
	end
end

-------------------------------------------------------------------------------
-- ВОЛИ. who: UserId, id: какая, info: сколько действует или что сломано и кто замер
local function getters(who)
	local p = Players:GetPlayerByUserId(who)
	return function()
		return p and rootOf(p)
	end, function()
		return p and rigs[p] and rigs[p].rig
	end, p
end
function on.will(who, id, info)
	local get, rigOf, p = getters(who)
	if not p then
		return
	end
	-- замирают только мобы своего боя: в чужом данже нас нет
	local mobs = dungeon and (p == player or dungeon.wb) and dungeon.mobs or nil
	for _, k in mobs and type(info) == "table" and info.ids or {} do
		local m = mobs[k]
		if m then
			local turn = (m.stuns or 0) + 1
			m.stuns = turn
			m.gone, m.fly, m.lock = true, nil, nil -- начатый удар не дорисовываем
			Fx.unwarn(m.zone)
			m.held = os.clock() + info.stun
			if Fx.Bosses[m.kind] then
				Fx.Bosses[m.kind].halt(m, info.stun)
			elseif m.boss then
				m.rig:show("dizzy", info.stun)
			end
			if m.boss then
				Fx.Wills.unsee()
				Ui.foresee(nil)
			end
			task.delay(info.stun, function()
				-- второй игрок мог заморозить его ещё раз
				if dungeon and dungeon.mobs[k] == m and m.stuns == turn then
					m.gone = nil
				end
			end)
		end
	end
	Fx.Wills.play(who, id, info, get, rigOf, mobs, p == player)
end
function on.willOff(who, id)
	Fx.Wills.off(who, id)
	if who == player.UserId then
		Ui.willLeft(id)
	end
end
-- from, to: сервер перенёс героя из-под удара (Seer's Will)
function on.willDodge(who, left, from, to)
	local get, rigOf = getters(who)
	Fx.Wills.dodge(who, left, get, rigOf, from, to, who == player.UserId)
	if who == player.UserId then
		Ui.willLeft("seer", left)
	end
end
-- у меня включена Seer's Will: босс ещё не замахнулся, а я уже вижу, куда он ударит
function on.foresee(info)
	local m = dungeon and dungeon.mobs[info.id]
	if m then
		local get, rigOf = getters(player.UserId)
		Fx.Wills.foresee(info, m, get, rigOf)
		Ui.foresee(info.name, info.left)
	end
end
function on.willCd(id, cd, time)
	Ui.willCd(id, cd, time)
end
-- осколок потрачен: герой пробуждён
function on.awaken(id)
	Ui.awakened(id)
end
function on.evolved(id)
	Ui.evolve(id)
end
-- выпали сокровища
function on.loot(list)
	afterScene(function()
		task.wait(1.6)
		Ui.treasure(list)
	end)
end

-- ВЫБИТ В БОЮ С МИРОВЫМ БОССОМ. down: упал и ждёт left секунд, иначе встал сам, подняли (raised) или ушёл
function on.wbDown(who, down, left, raised)
	local get, rigOf, p = getters(who)
	if not p or not dungeon then
		return
	end
	local rig, mine = rigOf(), p == player
	if down then
		downs[who] = os.clock() + left
		if rig then
			rig:show("down", left)
		end
		Fx.Rescue.down(who, p.DisplayName, get, left, mine)
		if mine then
			Dash.stop()
			Dash.hold(left + 1)
			lockUntil = os.clock() + left + 1
			Aim.drop()
			Ui.fallen(nil)
			Ui.fallen(left)
		elseif not downs[player.UserId] then
			Ui.toast(p.DisplayName .. " is down! Stand close to revive", "bad")
		end
		return
	end
	downs[who] = nil
	Fx.Rescue.up(who, raised)
	if rig then
		if raised then
			rig:show("rise")
		elseif rig.dancing and rig.dancing.show == "down" then
			rig.dancing = nil
		end
	end
	if mine then
		Dash.free()
		lockUntil = os.clock()
		Ui.fallen(nil)
	end
end
function on.wbAid(who, k, left, n)
	if not downs[who] then
		return
	end
	downs[who] = os.clock() + left
	Fx.Rescue.aid(who, k, left, n)
	if who == player.UserId then
		Ui.fallen(left, k, n)
		lockUntil = os.clock() + left + 1
	end
end

-- мировой босс
-- silent: игрок только вошёл в идущий бой, показать без рёва
function on.wbPhase(phase, rage, silent)
	if not dungeon or not dungeon.wb then
		return
	end
	local changed = dungeon.phase ~= phase
	dungeon.phase = phase
	dungeon.rage = rage
	local def = dungeon.def
	-- название фазы на экране, рёв и цвета рисует модуль босса
	Fx.Bosses[def.id].phase(phase, rage, silent)
	local text = rage and def.rageText or def.phases[phase]
	Ui.dungeonWave({ text = text })
	if dungeon.boss then
		Ui.bossBar(dungeon.bossName, dungeon.boss.hp, dungeon.boss.max, dungeon.barColor)
	end
	if not silent and (changed or rage) then
		Ui.toast(text, dungeon.bossColor)
	end
end
-- кулак Morthul вбил кого-то в песок: видят все
function on.wbBuried(who, t)
	local get, rigOf = getters(who)
	Fx.Colossus.buried(get, rigOf, t, who == player.UserId)
end
-- команда жива: король под куполом
function on.wbShield(on_)
	Ui.bossShield(on_)
	if dungeon and dungeon.wb then
		Fx.Bosses[dungeon.def.id].shield(on_)
	end
	if on_ then
		Ui.toast("Defeat his crew to break the shield!", "bad")
	end
end
function on.wbEnd(coins, share, survived, id)
	Fx.sound("win")
	afterScene(function()
		Ui.toast((Balance.WBById[id].short:upper()) .. " DEFEATED! +" .. fmt(coins) .. " coins (" .. share .. "% damage" .. (survived and ", survived!)" or ")"), "good")
	end)
end
-- удар отбросил или подтянул игрока
function on.push(v)
	local root = rootOf(player)
	if root and typeof(v) == "Vector3" then
		root.AssemblyLinearVelocity = v
	end
end
function on.dGone()
	clearDungeon()
	closedGate = nil
end

S2C.OnClientEvent:Connect(function(kind, ...)
	if on[kind] then
		on[kind](...)
	end
end)

-------------------------------------------------------------------------------
-- Подсказка данжа, когда стоишь рядом
local function checkGate(root)
	if dungeon or Ui.busy or Ui.open or not root then
		return Ui.showGate(nil)
	end
	local b = blocks()
	local near, dist
	for _, p in b and Fx.Gates.all() or {} do
		if p.Parent == b then
			local d = (p.Position - root.Position).Magnitude
			if d < 11 and (not dist or d < dist) then
				near, dist = p, d
			end
		end
	end
	if near ~= closedGate then
		closedGate = nil
	end
	if not near or near == closedGate then
		return Ui.showGate(nil)
	end
	local k = near:GetAttribute("k")
	local y = near:GetAttribute("deep") or math.floor(k / (Config.Grid * Config.Grid))
	local e = state.heroes[state.equipped]
	Ui.showGate(near, { rarity = near:GetAttribute("rarity"), power = Balance.power(state.equipped, e, state.world), need = Balance.recommendedFor(state.world, y, near:GetAttribute("rank")) }, function(what)
		if what == "enter" then
			send("gate", k)
		elseif what == "skip" then
			send("skip", k)
		end
		closedGate = near
		Ui.showGate(nil)
	end)
end

local slow = 0
-- камера Roblox каждый кадр считает новый взгляд от прошлого. Поэтому тряску и отъезд удара перед ней снимаем: иначе они бы копились и уводили взгляд игрока
local clean
pcall(function()
	RunService:BindToRenderStep("CleanCamera", Enum.RenderPriority.Camera.Value - 1, function()
		local cam = workspace.CurrentCamera
		if clean and cam and cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CFrame = clean
		end
		clean, Fx.Cine.clean = nil, nil
	end)
end)
local FALL = 190 -- быстрее не падаем, студов в секунду
RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local root, hum = rootOf(player)
	Dash.step(root, hum, dt)
	if root and not dungeon then
		-- шахта глубокая: без предела он разгоняется в ней так, что пролетает дно насквозь
		local v = root.AssemblyLinearVelocity
		if v.Y < -FALL then
			root.AssemblyLinearVelocity = Vector3.new(v.X, -FALL, v.Z)
		end
	end
	local move = Fx.pace(dt) -- пауза на попадании
	stepPlayers(move, cam)
	stepMobs(move)
	stepNpcs(dt, cam)
	stepLights(cam)
	stepFist(cam)
	Fx.Gates.step(dt, cam.CFrame.Position)
	Fx.Ores.step(dt, cam.CFrame.Position)
	Scenery.step(dt, cam)
	Fx.Fort.step(dt, cam)
	Fx.Wasteland.step(dt, cam)
	Ui.step(dt)
	local shake = Fx.step(move)
	-- солнце, тени, дымка и яркость экрана: по глубине и по тому, как ярко сейчас бьют
	Fx.Day.step(root and not dungeon and Config.SurfaceY + 3 - root.Position.Y or 0, lamp, Fx.glow)
	if shake then
		clean = cam.CFrame
		Fx.Cine.clean = clean
		cam.CFrame = clean * shake
	end
	if not state then
		return
	end
	local pick, pickHero = Aim.armed()
	if pick and (pickHero ~= state.equipped or Ui.busy) then
		Aim.drop()
		pick = nil
	end
	Ui.setArmed(pick)
	local free = root and not Ui.busy and not watching()
	if pick and root then
		local mine = not dungeon and blocks()
		Aim.step(dt, root.Position, skillTarget(root, state.equipped and Heroes.ById[state.equipped].skills[pick]), mine and mine.Parent:GetAttribute("Origin"))
	end
	-- с курсором отметка на земле видна всегда: сюда придёт удар. На телефоне её рисует выбранный скилл (Aim.step)
	local aimAt = free and not Ui.hitButton and state.equipped and (dungeon or root.Position.Y < Config.SurfaceY + 30) and skillTarget(root) or nil
	Aim.show(aimAt, dungeon and dungeon.colors[2] or Color3.new(1, 1, 1), rigFolder)
	flow(root)
	for i = 1, #cds do
		Ui.setCooldown(i, (cds[i] - os.clock()) / cdLen[i], cds[i] - os.clock())
	end
	if holding or auto then
		hit(nil, holding and not Ui.hitButton)
	end
	slow += dt
	if slow > 0.1 then
		slow = 0
		ambience()
		markSigns()
		if root and not dungeon then
			local y = math.floor((Config.SurfaceY - (root.Position.Y - 3.2)) / Config.Cell)
			Ui.setDepth(root.Position.Y - 3 > Config.SurfaceY - 1 and -1 or y)
			showTarget(not Ui.busy and (aim(nil, not Ui.hitButton and not auto)) or nil)
			checkGate(state.heroes[state.equipped] and root)
		end
	end
end)

-- просим состояние, пока сервер не ответит
while not state do
	send("ready")
	task.wait(0.5)
end
