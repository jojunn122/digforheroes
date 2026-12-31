-- ПРОБУЖДЕНИЕ. Отдельная сцена на 10 секунд, с Dig For Heroes не связана. G или кнопка: пустить. H: вчетверо медленнее. K: пропустить.
-- Всё время считается в секундах, а не в кадрах: на 30, 60, 144 и 240 FPS сцена идёт одинаково.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Input = game:GetService("UserInputService")
local Lighting = game:GetService("Lighting")
local Storage = game:GetService("ReplicatedStorage")
local Show = Storage:WaitForChild("Show")
local gui = Instance.new("ScreenGui")
gui.Name, gui.IgnoreGuiInset, gui.ResetOnSpawn = "Awakening", true, false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

local function label(text, size, at, anchor)
	local o = Instance.new("TextLabel")
	o.BackgroundTransparency, o.Font, o.TextColor3, o.TextSize = 1, Enum.Font.GothamBold, Color3.fromRGB(235, 225, 222), size
	o.Text, o.Position, o.AnchorPoint, o.Size = text, at, anchor or Vector2.new(0.5, 0.5), UDim2.fromOffset(700, size * 2)
	o.Parent = gui
	return o
end
local cover = Instance.new("Frame")
cover.Name, cover.Size, cover.BackgroundColor3, cover.BorderSizePixel, cover.ZIndex = "Cover", UDim2.fromScale(1, 1), Color3.new(), 0, 0
cover.Parent = gui
local note = label("LOADING", 20, UDim2.fromScale(0.5, 0.5))

-- тяжёлую загрузку делим на короткие куски, чтобы игра не замирала
local mark = os.clock()
local function breathe()
	if os.clock() - mark > 0.012 then
		task.wait()
		mark = os.clock()
	end
end

local Blob, Track, Body, World, Fx = require(Show.Blob), require(Show.Track), require(Show.Body), require(Show.World), require(Show.Fx)
local stage = Instance.new("Folder")
stage.Name = "Stage"
stage.Parent = workspace
local ok, why = pcall(function()
	Blob.load(Storage:WaitForChild("Data"), breathe)
	local show = Blob.json("show")
	Track.load(show)
	note.Text = "LOADING BODY"
	Body.load(show, stage, breathe)
	note.Text = "LOADING LAND"
	World.load(show, stage, breathe)
	note.Text = "LOADING FIRE"
	Fx.load(show, stage, breathe)
	Fx.bind(Body)
	Fx.hit = Vector3.new(show.hit[1], show.hit[2], show.hit[3])
end)
if not ok then
	note.Text = "Can't build the scene: " .. tostring(why)
	warn(why)
	return
end

-- СВЕТ. Холодный ключ слева сверху, дальше всё красное: грудь, меч, молния, удар
Lighting.ClockTime, Lighting.GeographicLatitude = 8.2, 0
local function lamp(kind, color, range, shadow)
	local part = Instance.new("Part")
	part.Name, part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.Transparency, part.Size = "Lamp", true, false, false, false, 1, Vector3.one * 0.2
	part.Parent = stage
	local l = Instance.new(kind)
	l.Color, l.Range, l.Shadows, l.Brightness = color, range, shadow or false, 0
	l.Parent = part
	return { part = part, light = l }
end
local RED = Color3.fromRGB(255, 40, 44)
local key = lamp("SpotLight", Color3.fromRGB(190, 214, 224), 40, true)
key.light.Angle, key.light.Face = 70, Enum.NormalId.Front
local glow, rimL, rimR, fire, sky, boom = lamp("PointLight", RED, 14), lamp("PointLight", RED, 9), lamp("PointLight", RED, 9), lamp("PointLight", RED, 13, true), lamp("PointLight", RED, 60), lamp("PointLight", Color3.fromRGB(255, 90, 60), 46, true)

local bloom, tone, focus, blur = Instance.new("BloomEffect"), Instance.new("ColorCorrectionEffect"), Instance.new("DepthOfFieldEffect"), Instance.new("BlurEffect")
bloom.Intensity, bloom.Size, bloom.Threshold = 0.9, 28, 0.95
tone.Contrast, tone.Saturation = 0.12, 0.05
focus.InFocusRadius, focus.NearIntensity, focus.FarIntensity = 9, 0, 0.3
blur.Size = 0
for _, e in { bloom, tone, focus, blur } do
	e.Parent = Lighting
end

-- КАЧЕСТВО. Сцена сама меряет FPS и убирает лишнее: LOW, MEDIUM, HIGH, ULTRA, CINEMATIC
local LEVELS = {
	{ name = "LOW", ribbons = 0.45, dense = 0.35, shadows = false },
	{ name = "MEDIUM", ribbons = 0.65, dense = 0.55, shadows = false },
	{ name = "HIGH", ribbons = 0.85, dense = 0.8, shadows = false },
	{ name = "ULTRA", ribbons = 1, dense = 1, shadows = true },
	{ name = "CINEMATIC", ribbons = 1, dense = 1.25, shadows = true },
}
local level = Input.TouchEnabled and 2 or 5
local function quality(k)
	level = math.clamp(k, 1, 5)
	local q = LEVELS[level]
	World.quality, Fx.dense = level, q.dense
	for _, r in Fx.batches do
		r.share = q.ribbons
	end
	key.light.Shadows, fire.light.Shadows, boom.light.Shadows = q.shadows, q.shadows, q.shadows
	focus.Enabled = level > 1
	stage:SetAttribute("Quality", q.name)
end
quality(level)

local camera = workspace.CurrentCamera
camera.CameraType = Enum.CameraType.Scriptable
local smooth = World.smooth
local playing, clock, slow, idle = false, 0, false, 0
local tip = label("G  AWAKEN      H  SLOW MOTION", 18, UDim2.new(0.5, 0, 1, -48))
local go = Instance.new("TextButton")
go.Name, go.Size, go.Position, go.AnchorPoint = "Go", UDim2.fromOffset(120, 48), UDim2.new(1, -24, 1, -24), Vector2.new(1, 1)
go.Font, go.TextSize, go.TextColor3, go.BackgroundColor3 = Enum.Font.GothamBlack, 18, Color3.new(1, 1, 1), Color3.fromRGB(150, 20, 28)
go.Text = "AWAKEN"
local round = Instance.new("UICorner")
round.CornerRadius = UDim.new(0, 8)
round.Parent = go
go.Parent = gui

local function draw(t, dt, pace)
	local cf, fov = Track.camera(t)
	camera.CFrame, camera.FieldOfView = cf, fov
	Body.pose(t)
	World.pose(t)
	Fx.step(t, dt, cf.Position, true, pace or 1)

	local wake, blade, look = Track.face(t, 5), Track.face(t, 6), Track.face(t, 4)
	local blast = t >= 2.04 and math.exp(-(t - 2.04) * 3.2) or 0
	local strike = t >= 9 and math.exp(-(t - 9) * 3.4) or 0
	local storm = Fx.flash
	local chest = Track.bone(t, Track.index.spine_03).Position
	local rise = smooth(1.2, 1.9, t)
	key.part.CFrame = CFrame.lookAt(chest + Vector3.new(9, 9, -13), chest)
	key.light.Brightness = 2.6 - 0.2 * wake
	glow.part.CFrame = CFrame.new(chest + Vector3.new(0, -1.6, -3.2))
	glow.light.Brightness = 0.5 * rise + 7 * blast + 0.12 * wake * (0.8 + 0.2 * math.sin(t * 9))
	rimL.part.CFrame, rimR.part.CFrame = CFrame.new(chest + Vector3.new(4.5, 1.6, 4)), CFrame.new(chest + Vector3.new(-4.5, 1.6, 4))
	rimL.light.Brightness = 2.0 * rise * (1 - 0.7 * wake) + 1.1 * wake + 6 * blast + 1.6 * storm
	rimR.light.Brightness = rimL.light.Brightness
	fire.part.CFrame = Track.sword(t) * CFrame.new(0, 0.4, 2.6)
	fire.light.Brightness = 1.9 * blade * (0.85 + 0.15 * math.sin(t * 23) + 0.1 * math.sin(t * 37))
	sky.part.CFrame = CFrame.new(chest + (Fx.flashAt and (Fx.flashAt - chest).Unit * 14 or Vector3.new(0, 8, 14)) + Vector3.new(0, 5, 0))
	sky.light.Brightness = 1.1 * storm
	boom.part.CFrame = CFrame.new(Fx.hit + Vector3.new(0, 1.6, 0))
	boom.light.Brightness = 15 * strike
	local power = 0.2 * smooth(3.2, 3.7, t) + 0.14 * smooth(5, 6.4, t)
	World.sky(math.clamp((power + 0.3 * storm + 0.2 * blast) * (1 - 0.75 * smooth(9.15, 9.8, t)) + 0.2 * strike, 0, 0.96), 0.25 * wake)
	focus.FocusDistance = (cf.Position - Track.point(t, Track.index.head, Vector3.new(0, 5.3, 0))).Magnitude
	focus.FarIntensity = 0.12 + 0.4 * smooth(9, 4, focus.FocusDistance)
	blur.Size = 7 * math.exp(-((t - 1.93) / 0.07) ^ 2) + 5 * math.exp(-((t - 8.5) / 0.1) ^ 2)
	tone.TintColor = Color3.new(1, 1, 1):Lerp(Color3.new(1, 0.8, 0.8), math.clamp(blast + strike * 0.7, 0, 1))
	tone.Brightness = 0.06 * math.max(blast, strike)
	bloom.Intensity = 0.9 + 0.5 * math.max(blast, strike)
	return look
end

local function finish()
	playing, clock = false, 0
	Fx.reset()
	cover.BackgroundTransparency = 1
	tip.Visible, go.Text = true, "AWAKEN"
end
local function start()
	if playing then
		return
	end
	playing, clock = true, 0
	Fx.reset()
	tip.Visible, go.Text = false, "SKIP"
end
go.Activated:Connect(function()
	if playing then
		finish()
	else
		start()
	end
end)
Input.InputBegan:Connect(function(e, busy)
	if busy then
		return
	end
	if e.KeyCode == Enum.KeyCode.G then
		start()
	elseif e.KeyCode == Enum.KeyCode.H then
		slow = not slow
		tip.Text = slow and "G  AWAKEN      H  NORMAL SPEED" or "G  AWAKEN      H  SLOW MOTION"
	elseif e.KeyCode == Enum.KeyCode.K and playing then
		finish()
	end
end)

-- первый кадр показываем целиком до конца загрузки: в ролике ничего не подгружается
draw(9.1, 0)
task.wait()
draw(2.3, 0)
task.wait()
note:Destroy()
finish()
stage:SetAttribute("Ready", true)

local spent, frames, fell = 0, 0, false
Run.RenderStepped:Connect(function(dt)
	if playing then
		clock += dt * (slow and 0.25 or 1)
		if clock >= Track.Length then
			cover.BackgroundTransparency = math.clamp(1 - (clock - Track.Length) / 0.35, 0, 1)
			if clock >= Track.Length + 0.5 then
				finish()
			end
		end
		draw(math.min(clock, Track.Length - 0.02), dt * (slow and 0.25 or 1), slow and 0.25 or 1)
		spent, frames = spent + dt, frames + 1
		if spent > 0.8 then
			local fps = frames / spent
			if fps < 38 and level > 1 then
				quality(level - 1)
				fell = true -- один раз не потянуло: обратно не поднимаем, иначе качество прыгает туда и обратно
			elseif fps > 57 and level < 5 and not fell and not Input.TouchEnabled then
				quality(level + 1)
			end
			spent, frames = 0, 0
		end
	else
		-- ждёт: дышит, камера чуть плывёт
		idle += dt
		draw(0.3 - 0.3 * math.cos(idle * 1.1), dt)
	end
end)
