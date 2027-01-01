-- ТЕСТОВОЕ МЕСТО Azure Slash. F или левая кнопка мыши: удар в точку под курсором, с земли и в прыжке. V: меньше вспышек. T: без сильной тряски.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Storage = game:GetService("ReplicatedStorage")
local me = Players.LocalPlayer
local Azure = Storage:WaitForChild("Azure")
local Controller, Config, Kit, Ribbons = require(Azure:WaitForChild("AzureSlashController")), require(Azure.AzureSlashConfig), require(Azure.Kit), require(Azure.Ribbons)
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
local mark = os.clock()
local function breathe() -- загрузка по кусочкам: игра не замирает
	if os.clock() - mark > 0.012 then
		task.wait()
		mark = os.clock()
	end
end
local folder = Instance.new("Folder")
folder.Name = "AzureFx"
folder.Parent = workspace
local ok, why = pcall(function()
	Controller.load(Storage:WaitForChild("Data"), folder, breathe)
	for _, n in Controller.show.ground do -- площадка только для теста
		local part = Kit.build(n, string.sub(n, 1, 3) == "sky" and Enum.Material.Neon or Enum.Material.Slate, breathe).part
		part.Parent = folder
	end
end)
if not ok then
	tip.Text = "Can't build the scene: " .. tostring(why)
	warn(why)
	return
end
Controller.connect(me, Storage:WaitForChild("AzureSlash"))

-- прицел: четыре штриха и точка
local cross = Instance.new("Frame")
cross.Name, cross.Size, cross.BackgroundTransparency, cross.AnchorPoint = "Cross", UDim2.fromOffset(40, 40), 1, Vector2.new(0.5, 0.5)
cross.Parent = gui
for _, e in { { 0.5, 0, 2, 11 }, { 0.5, 1, 2, 11 }, { 0, 0.5, 11, 2 }, { 1, 0.5, 11, 2 }, { 0.5, 0.5, 4, 4 } } do
	local bar = Instance.new("Frame")
	bar.Position, bar.AnchorPoint, bar.Size = UDim2.fromScale(e[1], e[2]), Vector2.new(e[1], e[2]), UDim2.fromOffset(e[3], e[4])
	bar.BackgroundColor3, bar.BorderSizePixel = Color3.fromRGB(150, 232, 255), 0
	bar.Parent = cross
end
local touch = Input.TouchEnabled and not Input.MouseEnabled
if touch then
	local key = Instance.new("TextButton")
	key.Name, key.Text, key.Size, key.Position, key.AnchorPoint = "Slash", "SLASH", UDim2.fromOffset(92, 92), UDim2.new(1, -130, 1, -120), Vector2.new(0.5, 0.5)
	key.Font, key.TextSize, key.TextColor3, key.BackgroundColor3 = Enum.Font.GothamBlack, 18, Color3.new(1, 1, 1), Color3.fromRGB(0, 72, 217)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(1, 0)
	c.Parent = key
	key.Parent = gui
	key.Activated:Connect(Controller.cast)
else
	Input.MouseIconEnabled = false
end
Input.InputBegan:Connect(function(e, busy)
	if busy then
		return
	end
	if e.KeyCode == Config.Key or e.UserInputType == Enum.UserInputType.MouseButton1 then
		Controller.cast()
	elseif e.KeyCode == Enum.KeyCode.V then
		Config.ReduceFlash = not Config.ReduceFlash
	elseif e.KeyCode == Enum.KeyCode.T then
		Config.ReduceShake = not Config.ReduceShake
	end
end)

-- КАЧЕСТВО: сцена меряет FPS сама
local LEVELS = { { 0.45, 0.3 }, { 0.6, 0.5 }, { 0.8, 0.75 }, { 1, 1 } }
local level, spent, frames = touch and 2 or 4, 0, 0
local function quality(k)
	level = math.clamp(k, 1, 4)
	Ribbons.share, Controller.dense = LEVELS[level][1], LEVELS[level][2]
	folder:SetAttribute("Quality", level)
end
quality(level)

cover.BackgroundTransparency = 1
tip.Text = touch and "TURN THE CAMERA TO AIM" or "F / CLICK  SLASH     AIM WITH THE CURSOR, EVEN IN THE AIR     V  LESS FLASH     T  LESS SHAKE"
folder:SetAttribute("Ready", true)
local hide, base = 0, 70
Run:BindToRenderStep("AzureSlash", Enum.RenderPriority.Camera.Value + 1, function(dt) -- сразу после камеры игрока, иначе она сотрёт тряску
	local camera = workspace.CurrentCamera
	hide -= dt
	if hide <= 0 then -- вместо скина стоит герой
		hide = 0.3
		for _, p in Players:GetPlayers() do
			for _, o in p.Character and p.Character:GetDescendants() or {} do
				if o:IsA("BasePart") or o:IsA("Decal") then
					o.Transparency = 1
				end
			end
		end
	end
	local at = touch and camera.ViewportSize / 2 or Input:GetMouseLocation()
	cross.Position = UDim2.fromOffset(at.X, at.Y)
	local shift, fov = Controller.step(dt) -- сначала кадр целиком считает прицел по ровной камере, потом она вздрагивает
	camera.CFrame *= shift
	camera.FieldOfView = base + fov
	spent, frames = spent + dt, frames + 1
	if spent > 0.8 then
		if frames / spent < 40 and level > 1 then
			quality(level - 1)
		end
		spent, frames = 0, 0
	end
end)
