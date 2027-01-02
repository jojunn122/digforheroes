--!strict
-- The lip of a tsunami as moving water. Nothing here is glued to the wave: thin streams fall off the edge,
-- foam tumbles over the edge with the speed of the wave and drops ahead of it, the wind tears the rest back.
local Fx = require(script.Parent.Fx)
local WaveRig = require(script.Parent.WaveRig)
local WaveCrest = {}
WaveCrest.__index = WaveCrest
local V, RGB = Vector3.new, Color3.fromRGB
local WATER = ColorSequence.new(RGB(242, 251, 255), RGB(190, 219, 229))
local STRIPS0, SPOTS0 = 30, 28
local DOWN, AHEAD = CFrame.Angles(0, 0, -math.pi / 2), CFrame.Angles(0, 0, math.rad(-34))

local function strip(parent: Instance, width: number, length: number, speed: number, alpha: NumberSequence): any
	width, length = width * Fx.K / math.sqrt(Fx.few), length * Fx.K
	local a, b, m = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	a.Parent, b.Parent = parent, parent
	m.Attachment0, m.Attachment1, m.Texture, m.TextureMode, m.TextureLength, m.TextureSpeed = a, b, Fx.id("Flow"), Enum.TextureMode.Static, length, speed
	m.Width0, m.Width1, m.FaceCamera, m.Segments, m.LightInfluence, m.LightEmission, m.Color, m.Transparency = width, width * 1.35, true, 9, 0.85, 0.1, WATER, alpha
	m.Parent = parent
	return { a = a, b = b, m = m }
end
function WaveCrest.new(view: any, side: number, budget: number, stage: Instance)
	local STRIPS, SPOTS = math.max(8, math.floor(STRIPS0 * Fx.few)), math.max(6, math.floor(SPOTS0 * Fx.few))
	local beams, dots = Fx.anchor(stage, view.frame), Fx.anchor(stage, view.frame)
	local self: any = { view = view, budget = budget, beams = beams, dots = dots, fall = {}, spots = {}, side = side }
	local rng = Random.new(60 + side)
	for i = 1, STRIPS do
		local at = 1.5 + (i - 1) / (STRIPS - 1) * 7
		-- two curtains of different depth, so the edge is never one clean line
		for layer = 1, 2 do
			local s = strip(beams, if layer == 1 then 24 else 15, if layer == 1 then 330 else 240, if layer == 1 then 0.42 else 0.66,
				Fx.seq(0, 0.55, 0.2, if layer == 1 then 0.4 else 0.25, 0.6, 0.62, 1, 1))
			s.at, s.reach, s.drop, s.beat, s.layer = at + (layer - 1) * 0.19, rng:NextNumber(5, 17), rng:NextNumber(34, 88) * (if layer == 1 then 1 else 0.6), rng:NextNumber(0, 6.28), layer
			table.insert(self.fall, s)
		end
	end
	for i = 1, SPOTS do
		local a = Instance.new("Attachment")
		a.Parent = dots
		local em = {}
		local function add(rate: number, slow: number, fast: number, e: ParticleEmitter) table.insert(em, { e = e, rate = rate, slow = slow, fast = fast }) end
		-- foam boiling over the edge: carried by the wave, a little faster than it, then falling
		add(17, -6, 24, Fx.emitter(a, { Name = "Tumble", Color = WATER, LightInfluence = 0.85, Size = Fx.seq(0, 9, 0.35, 18, 1, 29), Transparency = Fx.seq(0, 0.35, 0.12, 0.05, 0.55, 0.3, 1, 1), Lifetime = NumberRange.new(0.7, 1.25), SpreadAngle = Vector2.new(22, 22), Acceleration = V(0, -58, 0), ZOffset = 10 }, true))
		-- torn sheets thrown off the lip
		local torn = Fx.emitter(a, { Name = "Torn", Color = WATER, LightInfluence = 0.8, Size = Fx.seq(0, 12, 0.3, 26, 1, 36), Transparency = Fx.seq(0, 0.15, 0.55, 0.3, 1, 0.85), Lifetime = NumberRange.new(0.6, 1.05), SpreadAngle = Vector2.new(26, 26), Acceleration = V(0, -46, 0), ZOffset = 16 })
		torn.Texture, torn.FlipbookLayout, torn.FlipbookMode, torn.Orientation = Fx.id("Splash"), Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookMode.OneShot, Enum.ParticleOrientation.FacingCameraWorldUp
		add(3.4, 6, 36, torn)
		add(20, 0, 62, Fx.emitter(a, { Name = "Rain", Color = WATER, LightInfluence = 0.7, Size = Fx.seq(0, 2.1, 1, 0.5), Transparency = Fx.seq(0, 0.05, 0.8, 0.3, 1, 1), Lifetime = NumberRange.new(0.9, 1.9), SpreadAngle = Vector2.new(40, 40), Drag = 0.2, Acceleration = V(0, -98, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fx.seq(0, 0.9, 1, 0.2) }))
		-- spindrift stays behind while the wave runs on
		add(6, -44, -14, Fx.emitter(a, { Name = "Spindrift", Color = WATER, LightInfluence = 0.85, Size = Fx.seq(0, 9, 0.4, 27, 1, 50), Transparency = Fx.seq(0, 0.8, 0.12, 0.38, 0.55, 0.64, 1, 1), Lifetime = NumberRange.new(1.0, 2.0), SpreadAngle = Vector2.new(34, 34), Drag = 0.7, Acceleration = V(-side * -18, -10, 0) }, true))
		self.spots[i] = { a = a, em = em, at = 1.4 + (i - 1) / (SPOTS - 1) * 7.2, beat = rng:NextNumber(0, 6.28), out = if i % 3 == 0 then 0.35 else 1.1 }
	end
	return setmetatable(self, WaveCrest)
end
local function pick(p: { Vector3 }, at: number): Vector3
	local i = math.clamp(math.floor(at), 1, #p - 1)
	return p[i]:Lerp(p[i + 1], at - i)
end
function WaveCrest.update(self: any, t: number)
	local v = self.view
	local K = v.K
	local on = Fx.fade(t, 6.3, 7.2) * (1 - Fx.fade(t, 13.45, 13.85))
	local size = math.clamp(WaveRig.curve(WaveRig.Rise, t), 0.05, 1)
	-- curtains move every frame with the wave, their strands are scrolled by the engine
	self.beams.CFrame = v.frame
	local show = on > 0.02
	for _, s in self.fall do
		if s.m.Enabled ~= show then s.m.Enabled = show end
		if show then
			local lip = pick(v.tip, s.at)
			local swell = 0.78 + 0.30 * math.sin(t * 2.3 + s.beat) + 0.14 * math.sin(t * 5.1 + s.beat * 2)
			local reach, drop = s.reach * swell * size, s.drop * swell * size
			s.a.CFrame = CFrame.new((lip + V(-4, 0, 0)) * K) * AHEAD
			s.b.CFrame = CFrame.new((lip + V(reach, -drop, 5 * math.sin(t * 1.9 + s.beat))) * K) * DOWN
			s.m.CurveSize0, s.m.CurveSize1 = reach * 1.1 * K, drop * 0.5 * K
		end
	end
	if not Fx.rates(self, t) then return end
	self.dots.CFrame = v.frame
	-- particles live in the world, so they are launched with the speed of the wave added
	local far = v.distance or WaveRig.distance
	local run = math.max(0, (far(t) - far(t + 0.04)) / 0.04)
	local lively = on * self.budget * (1 + 0.5 * Fx.fade(t, 12.2, 13.1))
	local retune = not self.run or math.abs(run - self.run) > 7
	if retune then self.run = run end
	for _, s in self.spots do
		s.a.CFrame = CFrame.new((pick(v.lip, s.at):Lerp(pick(v.tip, s.at), s.out) + V(0, 2, 0)) * K) * CFrame.Angles(0, 0, math.rad(-80))
		local burst = 0.65 + 0.55 * math.max(0, math.sin(t * 4.2 + s.beat)) -- the edge breaks in gulps, not evenly
		for _, d in s.em do
			if retune then d.e.Speed = NumberRange.new(math.max(4, run + d.slow) * K, math.max(8, run + d.fast) * K) end
			Fx.rate(d, d.rate * lively * burst)
		end
	end
end
return WaveCrest
