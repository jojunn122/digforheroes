--!strict
-- Living water around each wave: jets, drops and mist along the whole foot (the lip is WaveCrest).
-- Particles stay in the world while the wave runs on, so its speed is always visible.
local Fx = require(script.Parent.Fx)
local WaveSpray = {}
WaveSpray.__index = WaveSpray
local V, RGB = Vector3.new, Color3.fromRGB
local WATER = ColorSequence.new(RGB(240, 250, 255), RGB(186, 216, 226))
local FOOT0 = 17
local UP = Enum.ParticleOrientation.FacingCameraWorldUp

local function sheet(parent: Instance, props: { [string]: any }): ParticleEmitter
	local e = Fx.emitter(parent, props)
	e.Texture, e.FlipbookLayout, e.FlipbookMode, e.Orientation, e.LightInfluence = Fx.id("Splash"), Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookMode.OneShot, UP, 0.8
	return e
end
WaveSpray.sheet = sheet
function WaveSpray.new(view: any, side: number, budget: number, stage: Instance)
	local anchor = Fx.anchor(stage, view.frame)
	local FOOT, BODY = math.max(4, math.floor(FOOT0 * Fx.few)), math.max(6, math.floor(10 * Fx.few) ) * 2
	local self: any = { view = view, anchor = anchor, foot = {}, budget = budget, rng = Random.new(20 + side), heave = 0 }
	local back = -side -- world direction the wind drags the spray, against the run
	local function add(list: any, rate: number, e: ParticleEmitter) table.insert(list, { e = e, rate = rate }) end
	for i = 1, FOOT do
		local a, high = Instance.new("Attachment"), Instance.new("Attachment") -- tall jets start higher, or the sea would cut them off in a straight line
		a.Parent, high.Parent = anchor, anchor
		local em = {}
		add(em, 3.0, sheet(a, { Name = "Jet", Color = WATER, Size = Fx.seq(0, 20, 0.3, 46, 1, 62), Transparency = Fx.seq(0, 0.05, 0.6, 0.15, 1, 0.5), Lifetime = NumberRange.new(0.75, 1.25), Speed = NumberRange.new(16, 40), SpreadAngle = Vector2.new(24, 24), Acceleration = V(0, -34, 0), ZOffset = 6 }))
		add(em, 0.55, sheet(high, { Name = "BigJet", Color = WATER, Size = Fx.seq(0, 34, 0.35, 88, 1, 112), Transparency = Fx.seq(0, 0.08, 0.6, 0.2, 1, 0.6), Lifetime = NumberRange.new(1.1, 1.6), Speed = NumberRange.new(26, 58), SpreadAngle = Vector2.new(16, 16), Acceleration = V(0, -40, 0) }))
		add(em, 5.5, Fx.emitter(a, { Name = "Mist", Color = WATER, LightInfluence = 0.85, Size = Fx.seq(0, 20, 0.4, 48, 1, 78), Transparency = Fx.seq(0, 1, 0.1, 0.35, 0.55, 0.6, 1, 1), Lifetime = NumberRange.new(1.3, 2.4), Speed = NumberRange.new(16, 48), SpreadAngle = Vector2.new(55, 55), Drag = 1.3, Acceleration = V(back * 6, 3, 0) }, true))
		add(em, 24, Fx.emitter(a, { Name = "Drops", Color = WATER, LightInfluence = 0.7, Size = Fx.seq(0, 2.1, 1, 0.5), Transparency = Fx.seq(0, 0.1, 0.8, 0.3, 1, 1), Lifetime = NumberRange.new(0.8, 1.7), Speed = NumberRange.new(48, 118), SpreadAngle = Vector2.new(34, 34), Drag = 0.25, Acceleration = V(0, -112, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fx.seq(0, 1.3, 1, 0.4) }))
		self.foot[i] = { a = a, high = high, em = em, at = 1.3 + (i - 1) / (FOOT - 1) * 7.4, jitter = self.rng:NextNumber(0, 6) }
	end
	-- the body itself bursts: sheets and clouds torn out of the crown and the back while the solid wave dissolves
	self.burst = {}
	for i = 1, BODY do
		local a = Instance.new("Attachment")
		a.Parent = anchor
		local em = {}
		add(em, 2.8, sheet(a, { Name = "Tear", Color = WATER, Size = Fx.seq(0, 44, 0.3, 108, 1, 140), Transparency = Fx.seq(0, 0.12, 0.55, 0.32, 1, 0.8), Lifetime = NumberRange.new(0.9, 1.5), Speed = NumberRange.new(24, 66), SpreadAngle = Vector2.new(32, 32), Acceleration = V(0, -58, 0), ZOffset = 8 }))
		add(em, 4.2, Fx.emitter(a, { Name = "Cloud", Color = WATER, LightInfluence = 0.85, Size = Fx.seq(0, 40, 0.4, 92, 1, 138), Transparency = Fx.seq(0, 0.7, 0.12, 0.15, 0.55, 0.45, 1, 1), Lifetime = NumberRange.new(1.1, 2.0), Speed = NumberRange.new(14, 52), SpreadAngle = Vector2.new(80, 80), Drag = 1.1, Acceleration = V(0, -30, 0) }, true))
		add(em, 60, Fx.emitter(a, { Name = "Fall", Color = WATER, LightInfluence = 0.7, Size = Fx.seq(0, 3.2, 1, 0.8), Transparency = Fx.seq(0, 0, 0.8, 0.25, 1, 1), Lifetime = NumberRange.new(1.2, 2.4), Speed = NumberRange.new(30, 95), SpreadAngle = Vector2.new(70, 70), Drag = 0.25, Acceleration = V(0, -115, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fx.seq(0, 1, 1, 0.2) }))
		self.burst[i] = { a = a, em = em, crown = i <= BODY / 2, at = 1.3 + ((i - 1) % (BODY / 2)) / (BODY / 2 - 1) * 7.4 }
	end
	return setmetatable(self, WaveSpray)
end
local function pick(p: { Vector3 }, at: number): Vector3
	local i = math.clamp(math.floor(at), 1, #p - 1)
	return p[i]:Lerp(p[i + 1], at - i)
end
function WaveSpray.update(self: any, t: number)
	local v, b = self.view, self.budget
	if not Fx.rates(self, t) then return end
	self.anchor.CFrame = v.frame
	local on = Fx.fade(t, 6.3, 7.4)
	local foot = on * (1 - Fx.fade(t, 13.9, 14.5)) * (1 + 0.7 * Fx.fade(t, 11.5, 13.2))
	for _, s in self.foot do
		-- surf beats unevenly: every spot breathes on its own rhythm
		local beat = 0.45 + 0.9 * math.max(0, math.sin(t * 3.1 + s.jitter)) + 0.4 * math.noise(t * 1.7, s.at, 3)
		s.a.CFrame = CFrame.new((pick(v.foot, s.at) + V(0, 25 + 3 * math.sin(t * 4 + s.jitter), 0)) * v.K) * CFrame.Angles(0, 0, math.rad(-26))
		s.high.CFrame = s.a.CFrame + V(0, 24 * v.K, 0)
		for _, d in s.em do Fx.rate(d, d.rate * foot * b * math.max(beat, 0.15)) end
	end
	local tear = Fx.fade(t, 13.45, 13.7) * (1 - Fx.fade(t, 14.5, 14.95))
	for _, s in self.burst do
		s.a.CFrame = CFrame.new(pick(if s.crown then v.crown else v.back, s.at) * v.K) * CFrame.Angles(0, 0, math.rad(18))
		for _, d in s.em do Fx.rate(d, d.rate * tear * b) end
	end
end
return WaveSpray
