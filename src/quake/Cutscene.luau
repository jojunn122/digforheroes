--!strict
-- Катсцена владельца (файл QuakeUltimate.rbxm, 2027-01-02). Здесь добавлено только то, без чего она не живёт в нашей игре:
-- opts.origin: где стоит сцена. opts.caster(stage, origin): кто в главной роли, если не персонаж R15. opts.manual: кадры зовёт игра, h.step(dt).
-- One clock drives everything. local h = Cutscene.play({ character = char }); h.cancel(); h.finished:Wait(); h.seek(12.4) freezes on a frame.
local Players, RunService, ContentProvider = game:GetService("Players"), game:GetService("RunService"), game:GetService("ContentProvider")
local R = script.Parent
local WaveFlow = require(R.WaveFlow)
local WaveView, PlumeView, WaveSpray, WaveCrash = require(R.WaveView), require(R.PlumeView), require(R.WaveSpray), require(R.WaveCrash)
local CasterAnim, StrikeFX, QuakeGround = require(R.CasterAnim), require(R.StrikeFX), require(R.QuakeGround)
local SoundBed = require(R.SoundBed)
local WaveCrest = require(R.WaveCrest)
local CameraRig, Storm, Stage = require(R.CameraRig), require(R.Storm), require(R.Stage)
local Cutscene = {}
Cutscene.StageOrigin = CFrame.new(0, 500, 0) -- scenery stands above the map, nothing below is touched
Cutscene.Start, Cutscene.Finish = 0, 17.4
Cutscene.SlowFrame = 1 / 45 -- average frame during the charge above this switches to the light version
Cutscene.Blinks = { 7.0, 9.0, 11.0, 12.98 } -- the engine shows a teleported wave two frames late, so these cuts blink
Cutscene.HitStop = { [CasterAnim.Events.DualImpact] = 0.07 } -- the clock stands still for a few frames on the punch; water never stops
local active: any = nil

function Cutscene.preload()
	ContentProvider:PreloadAsync({ R.Assets, R.Assets:GetAttribute("Smoke"), R.Assets:GetAttribute("Lace"), R.Assets:GetAttribute("Flow"), R.Assets:GetAttribute("Swirl"), R.Assets:GetAttribute("Splash") } :: { any })
	local gui = Instance.new("ScreenGui")
	gui.Name, gui.ResetOnSpawn = "QuakeWarmup", false
	local view = Instance.new("ViewportFrame")
	view.Size, view.BackgroundTransparency = UDim2.fromOffset(2, 2), 1
	local cam = Instance.new("Camera")
	cam.CFrame, cam.FieldOfView, cam.Parent, view.CurrentCamera = CFrame.new(0, 0, 700), 70, view, cam
	local seen = {}
	for _, d in R.Assets:GetDescendants() do
		if not d:IsA("SurfaceAppearance") then continue end
		-- texture ids are not readable from game scripts, so one part per family is picked by name
		local owner = d.Parent :: Instance
		local key = if owner.Name:find("Water") then owner.Name else owner.Name:gsub("%d+", "")
		if not seen[key] then
			seen[key] = true
			local p = (d.Parent :: MeshPart):Clone()
			p.CFrame, p.Transparency, p.Parent = CFrame.new(), 0, view
		end
	end
	(R.Assets:FindFirstChild("StormSky") :: Sky):Clone().Parent = view
	-- the same six faces as plain images, so they are already decoded when the sky is swapped
	for _, face in { "Ft", "Bk", "Lf", "Rt", "Up", "Dn" } do
		local im = Instance.new("ImageLabel")
		im.Size, im.BackgroundTransparency, im.ImageTransparency, im.Image = UDim2.fromOffset(2, 2), 1, 0.98, (R.Assets.StormSky :: any)["Skybox" .. face]
		im.Parent = gui
	end
	for _, name in { "Smoke", "Splash", "Flow", "Swirl", "Lace" } do
		local im = Instance.new("ImageLabel")
		im.Size, im.BackgroundTransparency, im.ImageTransparency, im.Image = UDim2.fromOffset(2, 2), 1, 0.98, R.Assets:GetAttribute(name)
		im.Parent = gui
	end
	view.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.delay(6, function() gui:Destroy() end)
	task.wait(1.5)
end
local function controls(player: Player): any
	local ok, c = pcall(function() return (require((player:FindFirstChild("PlayerScripts") :: any).PlayerModule) :: any):GetControls() end)
	return if ok then c else nil
end
-- сцена сорвалась на полпути сборки: убрать всё, что уже поставлено
local built: any = {}
function Cutscene.clean()
	local b = built
	built = {}
	if b.relight then b.relight() end
	if b.stage then b.stage:Destroy() end
	if b.cover then b.cover:Destroy() end
	if b.sound then b.sound:stop() end
	if b.ctl then b.ctl:Enable() end
	if b.type then workspace.CurrentCamera.CameraType = b.type end
	active = nil
end
function Cutscene.play(opts: { character: Model?, startAt: number?, speed: number?, origin: CFrame?, caster: any, manual: boolean? }?)
	if active then active.cancel() end
	local o = opts or {}
	local player, camera, origin = Players.LocalPlayer, workspace.CurrentCamera, o.origin or Cutscene.StageOrigin
	local t, speed, hold, alive = o.startAt or Cutscene.Start, o.speed or 1, false, true
	local done = Instance.new("BindableEvent")
	local saved = { type = camera.CameraType, cf = camera.CFrame, fov = camera.FieldOfView, subject = camera.CameraSubject }
	local stage = Stage.build(origin, R.Assets)
	built = { stage = stage, type = saved.type }
	local char, anim = o.character or player.Character, nil
	if o.caster then
		anim = o.caster(stage, origin)
	elseif char then -- a stand-in on the stage; the real character stays where it was
		local was = char.Archivable
		char.Archivable = true
		local double = char:Clone()
		char.Archivable = was
		for _, d in double:GetDescendants() do
			if d:IsA("LuaSourceContainer") then d:Destroy() elseif d:IsA("BasePart") then d.CanCollide = false; d.Anchored = d.Name == "HumanoidRootPart" end
		end
		local hum = double:FindFirstChildOfClass("Humanoid")
		local root = double:FindFirstChild("HumanoidRootPart") :: BasePart?
		if hum and root then
			hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
			hum.EvaluateStateMachine = false
			local animator = hum:FindFirstChildOfClass("Animator")
			if animator then animator:Destroy() end
			double:PivotTo(origin * CFrame.new(0, hum.HipHeight + root.Size.Y / 2, 0))
		end
		double.Name = "Caster"
		double.Parent = stage
		anim = CasterAnim.new(double, origin)
	end
	stage.Parent = workspace
	local post, relight = Storm.apply()
	built.relight = relight
	local budget = 1
	pcall(function() budget = math.clamp((UserSettings():GetService("UserGameSettings") :: any).SavedQualityLevel.Value / 8, 0.45, 1) end)
	WaveFlow.Rate = if budget < 0.7 then 15 else 30
	local a, b = WaveView.new(stage.WaveA, origin, -1, 0.4), WaveView.new(stage.WaveB, origin, 1, 2.6)
	local plume = PlumeView.new(stage.Plume, origin)
	local sa, sb = WaveSpray.new(a, -1, budget, stage), WaveSpray.new(b, 1, budget, stage)
	local ca, cb = WaveCrest.new(a, -1, budget, stage), WaveCrest.new(b, 1, budget, stage)
	local crash = WaveCrash.new(stage, origin, budget)
	local strike = StrikeFX.new(stage, origin, CasterAnim.Events, budget)
	local ground = QuakeGround.new(stage, origin, CasterAnim.Events, budget)
	local idle = { Right = origin * CFrame.new(2, 2.4, -0.5), Left = origin * CFrame.new(-2, 2.4, -0.5) }
	local ctl = controls(player)
	if ctl then ctl:Disable() end
	built.ctl = ctl
	camera.CameraType = Enum.CameraType.Scriptable

	-- dark dip in and out: hides the moment the set appears and the return to the map
	local HOLD, real = 0.24, 0
	local cover = Instance.new("ScreenGui")
	cover.Name, cover.IgnoreGuiInset, cover.DisplayOrder, cover.ResetOnSpawn = "QuakeCover", true, 1000, false
	local dark = Instance.new("Frame")
	dark.Size, dark.BorderSizePixel, dark.BackgroundColor3, dark.Parent = UDim2.fromScale(1, 1), 0, Color3.fromRGB(2, 5, 9), cover
	cover.Parent = player:WaitForChild("PlayerGui")
	built.cover = cover
	local freeze = HOLD
	local sound = SoundBed.new(speed)
	built.sound = sound
	local h = { finished = done.Event, shot = "", light = false, fov = 70 }
	function h.now(): number return t end
	function h.alive(): boolean return alive end
	local spent, frames = 0, 0
	local function lighten()
		h.light = true
		a.flow.still, b.flow.still = true, true
		for _, s in { sa, sb, ca, cb, crash } do s.budget *= 0.5 end
	end
	h.lighten = lighten
	local function draw()
		if anim then anim:update(t) end
		strike:update(t, if anim then anim.out else idle, post)
		ground:update(t)
		a:update(t); b:update(t); plume:update(t); sa:update(t); sb:update(t); ca:update(t); cb:update(t); crash:update(t)
		local near = math.clamp((t - 1.5) / 0.3, 0, 1) * math.clamp((4.02 - t) / 0.02, 0, 1)
		post.focus.FarIntensity = 0.32 * near
		local cf, fov, focus, name = CameraRig.evaluate(origin, t)
		camera.CFrame, camera.Focus = cf, CFrame.new(focus)
		h.fov = fov
		if not o.manual then camera.FieldOfView = fov end
		h.shot = name
		sound:update(t, hold, Cutscene.Finish)
	end
	function h.cancel()
		if not alive then return end
		alive = false
		RunService:UnbindFromRenderStep("QuakeCutscene")
		if anim and anim.destroy then anim:destroy() end
		stage:Destroy(); relight(); sound:stop()
		-- stay dark until the map's own sky is back
		dark.BackgroundTransparency = 0
		task.delay(0.55, function()
			game:GetService("TweenService"):Create(dark, TweenInfo.new(0.3), { BackgroundTransparency = 1 }):Play()
			task.wait(0.32)
			cover:Destroy()
		end)
		camera.CameraType = saved.type
		if saved.subject then camera.CameraSubject = saved.subject end
		if not o.manual then camera.FieldOfView = saved.fov end
		camera.CFrame = saved.cf
		if ctl then ctl:Enable() end
		if active == h then active = nil end
		done:Fire(); done:Destroy()
	end
	function h.seek(at: number) t, hold, real = at, true, 1; draw() end
	function h.resume() hold = false end
	function h.slow(rate: number) speed = rate end -- for inspecting effects in slow motion
	active = h
	local ok, err = pcall(draw)
	if not ok then h.cancel(); error(err) end
	function h.step(dt: number)
		if not alive then return end
		real += dt
		if t > 1 and t < 4 then spent += dt; frames += 1 elseif t >= 4 and frames > 20 then
			if spent / frames > Cutscene.SlowFrame then lighten() end
			frames = 0
		end
		local blink = 1
		for _, at in Cutscene.Blinks do if t >= at and t < at + 0.17 then blink = math.clamp((t - at - 0.07) / 0.10, 0, 1) end end
		dark.BackgroundTransparency = math.min(blink, math.clamp((real - HOLD) / 0.22, 0, 1), math.clamp((Cutscene.Finish - t) / 0.28, 0, 1))
		if not hold then
			if freeze > 0 then freeze -= dt else
				local nxt = t + math.min(dt, 0.1) * speed
				for at, len in Cutscene.HitStop do if t < at and nxt >= at then nxt = at + 0.001; freeze = len end end
				t = nxt
			end
		end
		if t >= Cutscene.Finish then h.cancel() else draw() end
	end
	if not o.manual then RunService:BindToRenderStep("QuakeCutscene", Enum.RenderPriority.Camera.Value + 1, h.step) end
	return h
end
return Cutscene
