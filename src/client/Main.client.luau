-- Главный клиентский скрипт: управление, модели героев, данж, атмосфера.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local StarterGui = game:GetService("StarterGui")
local ProximityPromptService = game:GetService("ProximityPromptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared.Config)
local Heroes = require(Shared.Heroes)
local Worlds = require(Shared.Worlds)
local Balance = require(Shared.Balance)
local Rig = require(Shared.Rig)
local Npcs = require(Shared.Npcs)
local Shapes = require(Shared.SkillShapes)
local Anim = Shapes.Anim
local fmt = require(Shared.Fmt)
local Fx = require(script.Parent.Fx)
local Ui = require(script.Parent.Ui)
local Aim = require(script.Parent.Aim)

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

local rigFolder = Instance.new("Folder")
rigFolder.Name = "Rigs"
rigFolder.Parent = workspace

local state
local dungeon -- { hero, center, mobs, boss }
local rigs = {} -- [player] = { rig, hero }
local holding, auto = false, false
local promptsShown = 0 -- сколько подсказок E сейчас на экране: тогда E не скилл
local cds = { 0, 0, 0, 0 }
local cdLen = { 1, 1, 1, 1 }
local lockUntil = 0 -- Molten Crawl и долгие удары (Shapes.Finale): пока идут, другие скиллы ждут (как на сервере)

local function rootOf(p)
	local ch = p.Character
	return ch and ch:FindFirstChild("HumanoidRootPart"), ch and ch:FindFirstChildOfClass("Humanoid")
end

-------------------------------------------------------------------------------
-- Атмосфера
local atmo = Lighting:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere")
atmo.Parent = Lighting
local bloom = Instance.new("BloomEffect")
local BLOOM = { 0.5, 20, 1.4 } -- обычные Intensity, Size, Threshold
bloom.Intensity, bloom.Size, bloom.Threshold = BLOOM[1], BLOOM[2], BLOOM[3]
bloom.Parent = Lighting
local ambienceKey
local function ambience()
	local key = dungeon and "d" .. dungeon.bossName or state and "w" .. state.world
	if not key or key == ambienceKey then
		return
	end
	ambienceKey = key
	Fx.Cine.dawn() -- свет ставим от дня, а не от ночи посреди удара
	local clock, ambient, haze, density
	if dungeon and not dungeon.wb then
		local el = dungeon.colors
		clock, ambient, haze, density = 0, el[1]:Lerp(Color3.fromRGB(170, 170, 190), 0.75), el[1]:Lerp(Color3.fromRGB(30, 26, 44), 0.7), 0.2
	else
		-- арена мирового босса: светлое морское небо первого мира
		local s = Worlds.List[dungeon and 1 or state.world].sky
		clock, ambient, haze, density = s.clock, s.ambient, s.haze, s.density
	end
	Lighting.ClockTime = clock
	Lighting.Ambient = ambient
	Lighting.OutdoorAmbient = ambient
	atmo.Color, atmo.Decay = haze, haze
	atmo.Density = density
end

local lamp = Instance.new("PointLight")
lamp.Range, lamp.Brightness, lamp.Color = 34, 1.5, Color3.fromRGB(255, 240, 214)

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
	-- на летающей скале до земли дальше
	return blockOf(cast(root.Position, Vector3.new(0, -14 - Fx.Tide.height(rigs[player] and rigs[player].rig), 0)))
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
tag.Size, tag.AlwaysOnTop, tag.StudsOffsetWorldSpace = UDim2.fromOffset(130, 40), true, Vector3.new(0, 4.4, 0)
tag.ResetOnSpawn = false
local tagText = Instance.new("TextLabel")
tagText.Size, tagText.BackgroundTransparency, tagText.Font, tagText.TextSize = UDim2.new(1, 0, 0, 22), 1, Enum.Font.FredokaOne, 18
tagText.TextColor3, tagText.TextStrokeTransparency = Color3.new(1, 1, 1), 0.2
tagText.Parent = tag
local tagBack = Instance.new("Frame")
tagBack.Position, tagBack.Size, tagBack.BackgroundColor3, tagBack.BorderSizePixel = UDim2.fromOffset(10, 26), UDim2.new(1, -20, 0, 10), Color3.fromRGB(15, 12, 25), 0
tagBack.Parent = tag
local tagFill = Instance.new("Frame")
tagFill.Size, tagFill.BackgroundColor3, tagFill.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(90, 230, 110), 0
tagFill.Parent = tagBack
tag.Parent = player:WaitForChild("PlayerGui")

local function showTarget(b)
	box.Adornee = b
	tag.Adornee = b
	tag.Enabled = b ~= nil and not b:GetAttribute("gate") -- у данжа своя табличка
	if b then
		local ore = b:GetAttribute("ore")
		local y = math.floor(b:GetAttribute("k") / (Config.Grid * Config.Grid))
		tagText.Text = ore and Worlds.Ores[ore].name or y >= Config.Layers and "THE CORE" or Worlds.layerAt(state.world, y).name
		tagText.TextColor3 = ore and Worlds.Ores[ore].color:Lerp(Color3.new(1, 1, 1), 0.55) or Color3.new(1, 1, 1)
		tagFill.Size = UDim2.fromScale(b:GetAttribute("h") or 1, 1)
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

local nextHit = 0
local function hit(screen, useMouse)
	if not state or Ui.busy or Fx.Scene.active or os.clock() < nextHit then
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
		mine.rig:punch()
	end
	send("hit", b:GetAttribute("k"))
	local root = rootOf(player)
	local dir = root and (root.Position - b.Position).Unit or Vector3.yAxis
	Fx.chunks(b.Position + dir * 3, b.Color, 3, 18, b.Material, 0.7)
	Fx.sound("hit")
end

-- куда бьёт скилл: точка под курсором (screen: место на экране, на телефоне это тап, без него середина экрана)
local function skillTarget(root, screen)
	if dungeon and Aim.gamepad() then
		local m = nearestMob(root.Position)
		return m and m.pos or root.Position + root.CFrame.LookVector * 14
	end
	if Ui.hitButton and not screen then
		screen = workspace.CurrentCamera.ViewportSize / 2
	end
	local from, dir = mouseRay(screen)
	local on = not dungeon and cast(from, dir) or nil
	return Aim.point({ root = root.Position, from = from, dir = dir, hit = on and on.Position, mobs = dungeon and dungeon.mobs, touch = Ui.hitButton ~= nil })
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
	if not state or Ui.busy or Fx.Scene.active then
		return
	end
	local root = rootOf(player)
	local hero = Heroes.ById[state.equipped]
	if not root or not hero or not hero.skills[i] then
		return
	end
	-- Drifting Skerry: второе нажатие роняет скалу. Остальное в воздухе ждёт, работает только бросок глыбы
	if Fx.Tide.riding(rigs[player] and rigs[player].rig) then
		if hero.skills[i].kind == "skerry" then
			send("skill", i, root.Position)
		end
		if hero.skills[i].kind ~= "shoal" then
			return
		end
	end
	if os.clock() < math.max(cds[i], lockUntil) then
		return
	end
	-- телефон: первое нажатие только выбирает скилл, которому нужен прицел
	if Ui.hitButton and Aim.needs(hero.skills[i].kind) and Aim.armed() ~= i then
		Aim.arm(i, state.equipped, hero.skills[i], Heroes.Elements[hero.element][2], Fx.folder)
		return
	end
	Aim.drop()
	local target = skillTarget(root, screen)
	local cd = hero.skills[i].cd * (state.passes.Skills and 0.7 or 1)
	cds[i], cdLen[i] = os.clock() + cd, cd
	if rigs[player] and not Anim[hero.skills[i].kind] then
		rigs[player].rig:castSkill()
	end
	Fx.text(root.Position + Vector3.new(0, 5, 0), hero.skills[i].name .. "!", Heroes.Elements[hero.element][2], 26)
	send("skill", i, target)
	local sk = hero.skills[i]
	if sk.kind == "crawl" then
		flowTill, flowTo = os.clock() + Shapes.delay("crawl") + Shapes.CrawlIn + (sk.n - 1) * Shapes.CrawlTick, target
		lockUntil = os.clock() + Shapes.delay("crawl") + Shapes.CrawlIn + (sk.n - 1) * Shapes.CrawlTick + 0.35
	elseif Shapes.Finale[sk.kind] then
		lockUntil = os.clock() + Shapes.delay(sk.kind) + Shapes.Finale[sk.kind] + 0.35
	end
	if sk.kind == "pips" or sk.kind == "rain" or sk.kind == "shoal" then
		-- очередь можно вести: в данже за ближайшим мобом, в шахте за мышью (на телефоне прицел остаётся прежним)
		local follow = dungeon ~= nil or not Ui.hitButton
		task.spawn(function()
			local stop = os.clock() + Shapes.delay(sk.kind) + (sk.kind == "shoal" and Shapes.ShoalHold or 2.6)
			local spot = target
			while follow and os.clock() < stop and state do
				task.wait(0.1)
				local r = rootOf(player)
				local to = r and not Ui.hitButton and skillTarget(r)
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
		if Fx.Scene.active then
			Fx.Scene.skip()
		else
			skill(4)
		end
	elseif input.KeyCode == Enum.KeyCode.ButtonR2 then
		holding = true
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
-- земля под ступнями скина. Высоту скалы сюда не считаем: персонаж уже поднят вместе с ней
-- обычная высота корня. Рост скина может прийти позже персонажа, поэтому запоминаем её только в начале полёта
local function hipOf(hum)
	return hum:GetAttribute("Hip0") or hum.HipHeight
end
local function feetOf(root, hum)
	local legs = hum.RigType == Enum.HumanoidRigType.R6 and 2 or hipOf(hum)
	return root.CFrame * CFrame.new(0, -(root.Size.Y / 2 + legs), 0)
end
-- свой персонаж держится выше земли, пока под ним скала
local function stepRide(hum, rig)
	if not hum then
		return
	end
	local up, base = Fx.Tide.height(rig), hum:GetAttribute("Hip0")
	if up > 0.01 then
		if not base then
			base = hum.HipHeight
			hum:SetAttribute("Hip0", base)
		end
		hum.HipHeight = base + up
	elseif base then
		hum.HipHeight = base
		hum:SetAttribute("Hip0", nil)
	end
end

local ROBLOX = { [Enum.HumanoidStateType.Swimming] = true, [Enum.HumanoidStateType.Climbing] = true, [Enum.HumanoidStateType.Seated] = true, [Enum.HumanoidStateType.Dead] = true, [Enum.HumanoidStateType.Ragdoll] = true, [Enum.HumanoidStateType.Physics] = true }
local function stepPlayers(dt, cam)
	for _, p in Players:GetPlayers() do
		local root, hum = rootOf(p)
		local id = p:GetAttribute("Hero")
		local hero = id and Heroes.ById[id]
		-- шляпа и кирка от торговца: другая вещь = новая модель. m: у великана собралась настоящая сетка
		local key = id and id .. (p:GetAttribute("Hat") and "h" or "") .. (p:GetAttribute("Pick") and "p" or "") .. (p:GetAttribute("Costume") and "c" or "") .. (hero and Rig.meshReady(hero.look) and "m" or "")
		local r = rigs[p]
		if r and (not root or r.hero ~= key) then
			dropRig(p)
			r = nil
		end
		if root and hum and hero then
			if not r then
				local look = table.clone(hero.look)
				look.hat = look.hat or p:GetAttribute("Hat") == true
				look.pick = look.pick or p:GetAttribute("Pick") == true
				r = { hero = key, look = look, rig = Rig.new(look, Heroes.Elements[hero.element], p:GetAttribute("Costume") and hero.size or 1) }
				rigs[p] = r
				r.rig.human, r.rig.mine = true, p == player
				if p == player then
					Fx.Scene.prepare(hero)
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
				stepRide(hum, r.rig)
				-- в модели великана камера смотрит выше, иначе видно только спину
				local up = Vector3.new(0, 2.6 * (r.rig.scale - 1), 0)
				if hum.CameraOffset ~= up then
					hum.CameraOffset = up
				end
			end
			local far = (root.Position - cam.CFrame.Position).Magnitude
			local show = far < 350 and (p ~= player or far > 2.5) or p == player and Fx.Scene.active
			r.rig.model.Parent = show and rigFolder or nil
			if show then
				local feet = feetOf(root, hum)
				r.feet = feet
				local v = root.AssemblyLinearVelocity
				-- плывёт, лезет или сидит: это умеет только анимация Roblox. В остальное время стойка, бег и прыжок свои
				local st = hum:GetState()
				r.rig.own = r.skin ~= nil and not ROBLOX[st]
				r.rig.inAir = st == Enum.HumanoidStateType.Freefall or st == Enum.HumanoidStateType.Jumping
				local cfs = r.rig:step(dt, feet, Vector3.new(v.X, 0, v.Z).Magnitude)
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
	g.Size, g.StudsOffset, g.MaxDistance = UDim2.fromOffset(260, 64), Vector3.new(0, 5, 0), 60
	g.AlwaysOnTop = true -- иначе фразу закроет крыша будки
	local f = Instance.new("TextLabel")
	f.Size, f.BackgroundColor3, f.BackgroundTransparency = UDim2.fromScale(1, 1), Color3.new(1, 1, 1), 0.05
	f.Font, f.TextScaled, f.TextWrapped, f.TextColor3 = Enum.Font.FredokaOne, true, true, Color3.fromRGB(30, 26, 44)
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

local function addNpc(key, part)
	local npc = Npcs.ById[part:GetAttribute("Npc")]
	if not npc or npcRigs[key] then
		return
	end
	local r = { npc = npc, part = part, rig = Rig.new(npc.look, npc.colors, 1) }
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
			say(part, npc.lines[math.random(1, #npc.lines)])
			Ui.openNpc(npc.panel, part)
		end)
	end
	local g = Instance.new("BillboardGui")
	g.Size, g.StudsOffset, g.MaxDistance, g.Enabled = UDim2.fromOffset(40, 40), Vector3.new(0, 14, 0), 200, false
	local t = Instance.new("TextLabel")
	t.Size, t.BackgroundTransparency, t.Font, t.TextScaled = UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne, true
	t.Text, t.TextColor3, t.TextStrokeTransparency = "!", Color3.fromRGB(255, 200, 60), 0
	t.Parent = g
	g.Parent = part
	r.alert = g
end

-- гирлянды на будках: раз в BLINK секунд цвета сдвигаются на один огонёк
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
		if list[1] and (list[1].CFrame.Position - cam.CFrame.Position).Magnitude < 180 then
			for _, b in list do
				local i = tonumber(b.Name) or 0
				b.Color = LIGHTS[(i + blinkTurn) % 4 + 1]
				b.Transparency = (i + blinkTurn) % 2 == 0 and 0 or 0.35
			end
		end
	end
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
				t.BackgroundTransparency, t.Font, t.TextScaled = 1, Enum.Font.FredokaOne, true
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
local function mobLook(kind, hero)
	local el = Heroes.Elements[hero.element]
	local dark = el[1]:Lerp(Color3.fromHex("1A1622"), 0.55)
	if kind == "slime" then
		return { beast = "blob", mesh = "BlobMesh", slime = true }
	elseif kind == "golem" then
		local stone = Color3.fromHex("6C7080"):Lerp(el[1], 0.25)
		return { beast = "golem", mesh = "GolemMesh", hair = "none", hc = dark, skin = stone, top = stone:Lerp(Color3.new(), 0.25), bot = dark, acc = el[1], evil = true, glow = true }
	end
	return { beast = "imp", mesh = "ImpMesh", hair = "horns", hc = dark, skin = el[1]:Lerp(Color3.new(1, 1, 1), 0.15), top = dark, bot = dark, acc = el[2], evil = true }
end

local function addMob(info)
	local hero = dungeon.hero
	local boss = info.kind == "boss" or info.kind == "colossus"
	local look
	if info.kind == "colossus" then
		look = { beast = "colossus", mesh = "ColossusMesh", colossus = true }
	elseif info.kind == "crab" then
		look = { beast = "crab", mesh = "CrabMesh", crab = true }
	else
		look = boss and hero.look or mobLook(info.kind, hero)
	end
	-- великан и боссом выше остальных
	local scale = info.scale * (boss and hero and hero.size and 1.3 or 1)
	local rig = Rig.new(look, dungeon.colors, scale)
	rig.model.Parent = rigFolder
	local m = { id = info.id, rig = rig, pos = info.pos, to = info.pos, hp = info.hp, max = info.max, scale = scale, boss = boss, face = Vector3.new(0, 0, 1) }
	dungeon.mobs[info.id] = m
	if boss then
		dungeon.boss = m
		Ui.bossBar(dungeon.bossName, m.hp, m.max, dungeon.bossColor)
		Ui.toast("BOSS: " .. dungeon.bossName, dungeon.bossColor)
		Fx.addShake(1)
		if hero then
			Fx.heroSound(hero.id, "summon")
		else
			Fx.sound("roar")
		end
		if dungeon.wb then
			rig:setCracks(dungeon.phase == 3 and Color3.fromRGB(255, 50, 40) or dungeon.colors[1])
		end
	else
		local g = Instance.new("BillboardGui")
		g.Size, g.AlwaysOnTop, g.StudsOffsetWorldSpace = UDim2.fromOffset(70, 9), true, Vector3.new(0, info.kind == "slime" and 3 or 4.4 * info.scale, 0)
		local back = Instance.new("Frame")
		back.Size, back.BackgroundColor3, back.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(15, 12, 25), 0
		back.Parent = g
		local fill = Instance.new("Frame")
		fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(1, 1), Color3.fromRGB(255, 77, 94), 0
		fill.Parent = back
		m.bar = fill
		g.Parent = rig.parts[5] or rig.parts[1]
	end
	Fx.burst({ { a = info.pos + Vector3.new(0, 2, 0), r = 3 * math.min(info.scale, 3) } }, dungeon.colors, "smash")
end

local dying = {} -- мобы, которые доигрывают смерть
local function dropMob(id, boom)
	local m = dungeon and dungeon.mobs[id]
	if m then
		dungeon.mobs[id] = nil
		if boom then
			Fx.burst({ { a = m.pos + Vector3.new(0, 2 * m.scale, 0), r = 4 * math.min(m.scale, 3) } }, dungeon.colors, "smash")
		end
		if boom then
			-- своя смерть: ещё немного видно, но в бою его уже нет
			local left = m.rig:die()
			if m.bar then
				m.bar.Parent.Parent.Enabled = false
			end
			if left > 0 then
				table.insert(dying, { rig = m.rig, at = CFrame.lookAt(m.pos, m.pos + m.face), left = left })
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
			workspace:BulkMoveTo(d.rig.parts, d.rig:step(dt, d.at, 0), Enum.BulkMoveMode.FireCFrameChanged)
		end
	end
end

local function stepMobs(dt)
	stepDying(dt)
	if not dungeon then
		return
	end
	local root = rootOf(player)
	for _, m in dungeon.mobs do
		local old = m.pos
		m.pos = m.pos:Lerp(m.to, 1 - math.exp(-dt * 12))
		local move = (m.pos - old).Magnitude / math.max(dt, 1e-3)
		if root then
			local d = root.Position - m.pos
			d = Vector3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.5 then
				local f = m.face:Lerp(d.Unit, 1 - math.exp(-dt * 9))
				m.face = f.Magnitude > 0.01 and f or d.Unit
			end
		end
		local cfs = m.rig:step(dt, CFrame.lookAt(m.pos, m.pos + m.face), move > 1 and move or 0)
		workspace:BulkMoveTo(m.rig.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local function clearDungeon()
	if dungeon then
		for id in table.clone(dungeon.mobs) do
			dropMob(id, false)
		end
		dungeon = nil
		Ui.dungeon(false)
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
		rigs[p].rig:punch()
	end
end
-- рывок своего героя: толкаем скоростью, поэтому сквозь стены не пройти
local DASH_SPEED, DASH_MAX = { cross = 85, lunge = 140 }, { cross = 9, lunge = 22 }
local DIVE_TIME = 0.4 -- пике ждёт, пока сервер сломает блоки впереди, но не дольше
local dash
local function startDash(kind, shape, delay)
	local root = rootOf(player)
	local d = root and (shape.b or shape.a) - root.Position
	if d and kind == "lunge" then
		-- пике: летит точно по линии удара, хоть прямо вниз. Блок не сломался: упёрся и встал
		local at = os.clock() + delay
		dash = { v = d.Unit * DASH_SPEED[kind], from = at, to = at + DIVE_TIME, start = root.Position, far = math.min(d.Magnitude - 3, DASH_MAX[kind]) }
		return
	end
	d = d and Vector3.new(d.X, 0, d.Z)
	if d and d.Magnitude > 4 then
		local at = os.clock() + delay - 0.1
		dash = { v = d.Unit * DASH_SPEED[kind], from = at, to = at + math.min(d.Magnitude - 3, DASH_MAX[kind]) / DASH_SPEED[kind] }
	end
end
local function stepDash(root)
	if not dash or os.clock() < dash.from then
		return
	end
	local over = os.clock() > dash.to or dash.far and root and (root.Position - dash.start):Dot(dash.v.Unit) >= dash.far
	if root and dash.far then
		root.AssemblyLinearVelocity = over and Vector3.zero or dash.v
	elseif root then
		local v = over and Vector3.zero or dash.v
		root.AssemblyLinearVelocity = Vector3.new(v.X, root.AssemblyLinearVelocity.Y, v.Z)
	end
	if over then
		dash = nil
	end
end
-- скала пошла вниз (r: радиус удара) или пропала без удара (false)
function on.ride(userId, r)
	local p = Players:GetPlayerByUserId(userId)
	local rig = p and rigs[p] and rigs[p].rig
	if rig and r then
		Fx.Tide.drop(rig, r)
	elseif rig then
		Fx.Tide.cancel(rig)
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
			if p == player and DASH_MAX[kind] then
				startDash(kind, shapes[1], delay)
			end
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
function on.broke(userId, list, coins)
	local cam = workspace.CurrentCamera
	local per = math.clamp(math.floor(40 / #list), 1, 6)
	for _, b in list do
		if (b[1] - cam.CFrame.Position).Magnitude < 140 then
			Fx.chunks(b[1], b[2], per, 22)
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
			Fx.sound("ore")
		end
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
	dungeon = { hero = hero, center = info.center, mobs = {}, wb = info.wb, phase = 1 }
	if hero then
		dungeon.colors = Heroes.Elements[hero.element]
		dungeon.bossName = hero.id:upper() .. ", " .. hero.title
		dungeon.bossColor = Heroes.Rarities[hero.rarity].color
	else
		dungeon.colors = { Color3.fromHex("1FC7B6"), Color3.fromHex("FF8A7A") }
		dungeon.bossName = (info.name or "World Boss"):upper()
		dungeon.bossColor = Color3.fromHex("1FC7B6")
	end
	Ui.dungeon(true)
	Fx.sound("dungeon")
	Ui.dungeonHp(info.hp, info.hp)
	if info.wb then
		Ui.dungeonWave({ text = "WORLD BOSS" })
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
function on.dHit(id, dmg, hp, crit, max)
	local m = dungeon and dungeon.mobs[id]
	if not m then
		return
	end
	m.hp = hp
	m.max = max or m.max
	if dmg > 0 then Fx.text(m.pos + Vector3.new(0, 4.5 * m.scale, 0), fmt(dmg) .. (crit and "!" or ""), crit and Color3.fromRGB(255, 200, 60) or Color3.new(1, 1, 1), crit and 36 or 25) end
	Fx.chunks(m.pos + Vector3.new(0, 2.5 * m.scale, 0), dungeon.colors[2], 2, 20, Enum.Material.Neon, 0.5)
	if m.boss then
		Ui.bossBar(dungeon.bossName, hp, m.max, dungeon.bossColor)
	elseif m.bar then
		m.bar.Size = UDim2.fromScale(math.clamp(hp / m.max, 0, 1), 1)
	end
	if dmg > 0 then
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
function on.dCast(id, shapes, element, kind, name, delay, turn)
	local d = dungeon
	local m = d and d.mobs[id]
	if not m then
		return
	end
	Fx.warn(shapes, delay)
	if name ~= "" then
		Fx.text(m.pos + Vector3.new(0, 6.4 * m.scale, 0), name .. "!", Heroes.Elements[element][2], 32)
	end
	if #shapes == 0 then
		return m.rig:castSkill()
	end
	if d.wb and name ~= "" then
		Fx.sound("warn")
	end
	if kind == "meteor" then
		Fx.fall(shapes[1].a, shapes[1].r, Heroes.Elements[element], delay)
	end
	local anim = d.hero and Anim[kind]
	local wind = Shapes.bossWind(kind)
	task.delay(delay - wind, function()
		if dungeon == d and d.mobs[id] and anim then
			Fx.blade(m.rig, kind, shapes, wind, d.hero.id, "w" .. turn)
		elseif dungeon == d then
			m.rig:castSkill()
		end
	end)
	task.delay(delay, function()
		if dungeon == d and d.mobs[id] then
			Fx.burst(shapes, Heroes.Elements[element], kind, d.hero and d.hero.id, "s" .. turn, true)
		end
	end)
end
function on.dEnd(win, id, kind, n)
	if win then
		local sub = kind == "new" and "New hero unlocked!" or kind == "star" and "Duplicate! Star " .. tostring(n) .. ": power +30%" or "Max stars! You got " .. fmt(n) .. " coins"
		if rigs[player] then
			rigs[player].rig:show("win")
		end
		task.wait(1.6)
		Ui.reveal(id, "HERO FREED!", sub, "AWESOME")
	else
		Ui.toast("Defeated! Level up and try again", "bad")
	end
end

-- мировой босс
local inkFrame
function on.wbPhase(phase, rage)
	if not dungeon or not dungeon.wb then
		return
	end
	local changed = dungeon.phase ~= phase
	dungeon.phase = phase
	local red = Color3.fromRGB(255, 50, 40)
	if dungeon.boss then
		dungeon.boss.rig:setCracks(phase == 3 and red or dungeon.colors[1])
	end
	Ui.dungeonWave({ text = rage and "RAGE!" or "PHASE " .. phase .. " / 3" })
	if rage then
		Ui.toast("The Colossus is enraged! Debris is falling!", "bad")
		Fx.sound("roar", 0.8)
	elseif changed and phase > 1 then
		Ui.toast("PHASE " .. phase .. "! Faster attacks!", "bad")
		Fx.sound("roar")
		Fx.addShake(1)
	end
end
function on.wbEnd(coins, share, survived)
	Fx.sound("win")
	Ui.toast("CORAL COLOSSUS DEFEATED! +" .. fmt(coins) .. " coins (" .. share .. "% damage" .. (survived and ", survived!)" or ")"), "good")
end
-- удар отбросил или подтянул игрока
function on.push(v)
	local root = rootOf(player)
	if root and typeof(v) == "Vector3" then
		root.AssemblyLinearVelocity = v
	end
end
-- чернила: экран темнеет, красные зоны всё равно видно
function on.ink(t)
	if not inkFrame then
		local g = Instance.new("ScreenGui")
		g.Name, g.IgnoreGuiInset, g.DisplayOrder = "Ink", true, -1
		inkFrame = Instance.new("Frame")
		inkFrame.Size, inkFrame.BorderSizePixel = UDim2.fromScale(1, 1), 0
		inkFrame.BackgroundColor3 = Color3.fromRGB(10, 8, 30)
		inkFrame.BackgroundTransparency = 1
		inkFrame.Parent = g
		g.Parent = player:WaitForChild("PlayerGui")
	end
	inkFrame.BackgroundTransparency = 0.4
	game:GetService("TweenService"):Create(inkFrame, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { BackgroundTransparency = 1 }):Play()
end
function on.dGone()
	clearDungeon()
	closedGate = nil
	if inkFrame then
		inkFrame.BackgroundTransparency = 1
	end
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
	local y = math.floor(k / (Config.Grid * Config.Grid))
	local e = state.heroes[state.equipped]
	Ui.showGate(near, { rarity = near:GetAttribute("rarity"), power = Balance.power(state.equipped, e), need = Balance.recommendedFor(state.world, y, near:GetAttribute("rank")) }, function(what)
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
RunService.RenderStepped:Connect(function(dt)
	local cam = workspace.CurrentCamera
	local root = rootOf(player)
	stepDash(root)
	local move = Fx.pace(dt) -- пауза на попадании
	stepPlayers(move, cam)
	stepMobs(move)
	stepNpcs(dt, cam)
	stepLights(cam)
	Fx.Gates.step(dt, cam.CFrame.Position)
	Ui.step(dt)
	local shake = Fx.step(move)
	-- рядом с огнём светится сильнее, потом возвращается к обычному. Потолок невысокий, чтобы не слепило
	local g = Fx.glow
	bloom.Intensity, bloom.Size, bloom.Threshold = BLOOM[1] + 0.6 * g, BLOOM[2] + 14 * g, BLOOM[3] - 0.35 * g
	if shake then
		cam.CFrame *= shake
	end
	if not state then
		return
	end
	local air
	if Fx.Tide.riding(rigs[player] and rigs[player].rig) then
		for i, sk in Heroes.ById[state.equipped].skills do
			air = sk.kind == "skerry" and i or air
		end
	end
	Ui.setDrop(air)
	local pick, pickHero = Aim.armed()
	if pick and (pickHero ~= state.equipped or Ui.busy) then
		Aim.drop()
		pick = nil
	end
	Ui.setArmed(pick)
	if pick and root then
		local mine = not dungeon and blocks()
		Aim.step(dt, root.Position, skillTarget(root), mine and mine.Parent:GetAttribute("Origin"))
	end
	flow(root)
	for i = 1, #cds do
		Ui.setCooldown(i, i == air and 0 or (cds[i] - os.clock()) / cdLen[i])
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
