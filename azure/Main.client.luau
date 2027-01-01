-- ТЕСТОВОЕ МЕСТО AzureCataclysm_Development. G: полная сцена 10 с. H: игровая версия 2.8 с (через сервер). J: вчетверо медленнее. K: пропустить. F и T: меньше вспышек, без тряски.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Storage = game:GetService("ReplicatedStorage")
local me = Players.LocalPlayer
local Show = require(Storage:WaitForChild("Azure"):WaitForChild("Show"))
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn = "AzureTest", true, false
gui.Parent = me:WaitForChild("PlayerGui")
local cover = Instance.new("Frame")
cover.Name, cover.Size, cover.BackgroundColor3, cover.BorderSizePixel, cover.ZIndex = "Cover", UDim2.fromScale(1, 1), Color3.new(), 0, 5
cover.Parent = gui
local tip = Instance.new("TextLabel")
tip.BackgroundTransparency, tip.Font, tip.TextColor3, tip.TextSize, tip.ZIndex = 1, Enum.Font.GothamBold, Color3.fromRGB(200, 235, 255), 18, 6
tip.Size, tip.Position, tip.AnchorPoint, tip.Text = UDim2.new(1, 0, 0, 30), UDim2.new(0.5, 0, 1, -44), Vector2.new(0.5, 0.5), "LOADING"
tip.Parent = gui
local HELP = "G  CINEMATIC     H  GAMEPLAY     J  SLOW     K  SKIP     F  LESS FLASH     T  LESS SHAKE"
local function button(name, text, y)
	local key = Instance.new("TextButton")
	key.Name, key.Text, key.Size, key.Position, key.AnchorPoint = name, text, UDim2.fromOffset(130, 46), UDim2.new(1, -24, 1, y), Vector2.new(1, 1)
	key.Font, key.TextSize, key.TextColor3, key.BackgroundColor3 = Enum.Font.GothamBlack, 16, Color3.new(1, 1, 1), Color3.fromRGB(0, 72, 217)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, 8)
	c.Parent = key
	key.Parent = gui
	return key
end
local go, play = button("Go", "CINEMATIC", -80), button("Play", "STRIKE", -134)

local mark = os.clock()
local function breathe() -- загрузка по кусочкам: игра не замирает
	if os.clock() - mark > 0.012 then
		task.wait()
		mark = os.clock()
	end
end
local stage = Instance.new("Folder")
stage.Name = "Stage"
stage.Parent = workspace
local ok, why = pcall(Show.load, Storage:WaitForChild("Data"), stage, breathe, true)
if not ok then
	tip.Text = "Can't build the scene: " .. tostring(why)
	warn(why)
	return
end

-- КАЧЕСТВО: сцена меряет FPS сама
local Ribbons = require(Storage.Azure.Ribbons)
local LEVELS = { { 0.5, 0.35 }, { 0.7, 0.55 }, { 0.85, 0.75 }, { 1, 1 }, { 1, 1 } }
local function quality(k)
	Show.level = math.clamp(k, 1, 5)
	Ribbons.share, Show.dense = LEVELS[Show.level][1], LEVELS[Show.level][2]
	stage:SetAttribute("Quality", Show.level)
end
quality(Input.TouchEnabled and 2 or 5)

local camera = workspace.CurrentCamera
local slow, kept, keptType = false, 70, nil
local function veil(body, on) -- скин игрока прячем, пока вместо него герой
	for _, o in body and body:GetDescendants() or {} do
		if o:IsA("BasePart") or o:IsA("Decal") then
			o.LocalTransparencyModifier = on and 1 or 0
		end
	end
end
local function finish()
	local r = Show.now()
	Show.stop()
	if r and r.body then
		veil(r.body, false)
	end
	if keptType then
		camera.CameraType, keptType = keptType, nil
	end
	camera.FieldOfView = kept
	cover.BackgroundTransparency = 1
	go.Text, tip.Text = "CINEMATIC", HELP
end
local function cinema()
	if Show.now() then
		finish()
		return
	end
	keptType, kept = camera.CameraType, camera.FieldOfView
	camera.CameraType = Enum.CameraType.Scriptable
	Show.cinema(CFrame.new(0, 0, 0))
	go.Text, tip.Text = "SKIP", ""
end
local remote = Storage:WaitForChild("AzureCast")
local function strike()
	if not Show.now() then
		local look = camera.CFrame.LookVector
		remote:FireServer(Vector3.new(look.X, 0, look.Z))
	end
end
remote.OnClientEvent:Connect(function(who, at, t0, reach)
	local r = Show.now()
	if r and r.cinema then
		return
	end
	finish()
	Show.cast(at, workspace:GetServerTimeNow() - t0, reach, who == me)
	Show.now().body = who.Character
	veil(who.Character, true)
end)
go.Activated:Connect(cinema)
play.Activated:Connect(strike)
Input.InputBegan:Connect(function(e, busy)
	if busy then
		return
	end
	if e.KeyCode == Enum.KeyCode.G then
		cinema()
	elseif e.KeyCode == Enum.KeyCode.H then
		strike()
	elseif e.KeyCode == Enum.KeyCode.K then
		finish()
	elseif e.KeyCode == Enum.KeyCode.J then
		slow = not slow
	elseif e.KeyCode == Enum.KeyCode.F then
		Show.calm = not Show.calm
	elseif e.KeyCode == Enum.KeyCode.T then
		Show.still = not Show.still
	end
end)
finish()
stage:SetAttribute("Ready", true)

local spent, frames, fell = 0, 0, false
Run.PreRender:Connect(function(dt)
	local r = Show.now()
	if not r then
		return
	end
	local pace = r.cinema and slow and 0.25 or 1
	local cf, fov = Show.step(dt * pace, camera.CFrame.Position)
	r = Show.now()
	if not r then
		finish()
		return
	end
	if cf then
		camera.CFrame, camera.FieldOfView = cf, fov
		cover.BackgroundTransparency = math.clamp(1 - (r.clock - 10) / 0.35, 0, 1)
	else
		if r.clock > r.long and r.body then -- управление вернулось, догорают следы
			veil(r.body, false)
			r.body = nil
		end
		if r.mine and not Show.still then
			local t = require(Storage.Azure.Track).warp(math.min(r.clock, r.long))
			camera.CFrame *= Show.shake(t)
			camera.FieldOfView = kept + 9 * math.exp(-((r.clock - 0.68) / 0.12) ^ 2) + 7 * math.exp(-((r.clock - 2.08) / 0.16) ^ 2)
		end
	end
	spent, frames = spent + dt, frames + 1
	if spent > 0.8 then
		local fps = frames / spent
		if fps < 40 and Show.level > 1 then
			quality(Show.level - 1)
			fell = true
		elseif fps > 57 and not fell and not Input.TouchEnabled then
			quality(Show.level + 1)
		end
		spent, frames = 0, 0
	end
end)
