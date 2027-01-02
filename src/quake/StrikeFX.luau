--!strict
-- Glassy spheres that beat out of both fists, lightning, impact flash and broken air.
local Fx = require(script.Parent.Fx)
local OrbBolts = require(script.Parent.OrbBolts)
local StrikeFX = {}
StrikeFX.__index = StrikeFX
local V, RGB = Vector3.new, Color3.fromRGB
local CYAN, WHITE, BLUE = RGB(96, 208, 255), RGB(236, 251, 255), RGB(36, 120, 220)
local WAVES, WAVE_LIFE = 4, 0.62

-- Heartbeat of the charge. Same phase as the pulsing in the Charge sound (starts at ChargeStart, 7 -> 22 rad/s), so picture and sound beat together.
local BEATS = {}
for n = 0, 12 do
	local ph = math.pi / 2 - 0.6 + 2 * math.pi * n
	local s = if ph <= 36.97 then (-7 + math.sqrt(49 + 11.765 * ph)) / 5.8824 else 2.55 + (ph - 36.97) / 22
	if s < 3.0 then BEATS[n + 1] = s end
end
StrikeFX.Beats = BEATS
-- Everything in the sphere is real geometry: a glass ball that bends the world behind it, a white-hot core around the fist
-- and live lightning between the fist and the glass (OrbBolts).
local function ball(parent: Instance, name: string, mat: Enum.Material, color: Color3): Part
	local p = Instance.new("Part")
	p.Name, p.Shape, p.Material, p.Color, p.Transparency = name, Enum.PartType.Ball, mat, color, 1
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Parent = true, false, false, false, false, parent
	return p
end
local CRACK = 0.33 -- scale of the fracture meshes

function StrikeFX.new(stage: Instance, origin: CFrame, E: any, budget: number)
	local K = Fx.K
	local f = Instance.new("Folder")
	f.Name, f.Parent = "StrikeFX", stage
	local self = { K = K, E = E, origin = origin, hands = {}, prev = -1, rng = Random.new(11), nextArc = 0, budget = budget }
	for _, s in { "Right", "Left" } do
		local sg = if s == "Right" then 1 else -1
		local a = Fx.anchor(f, origin)
		local h: any = { side = sg, anchor = a, waves = {}, cracks = {}, arcs = {} }
		h.ball = ball(f, "Glass", Enum.Material.Glass, RGB(120, 222, 245))
		h.ball.Reflectance = 0.06
		h.core = ball(f, "Core", Enum.Material.Neon, WHITE)
		h.bolts = OrbBolts.new(f, 70 + sg)
		for i = 0, WAVES do -- 0 is the cracked shell of the sphere, the others are thrown outward by the beats
			local p = Fx.mesh("VFX", "Fx_Orb", f)
			p.TextureID, p.Color, p.Transparency, p.DoubleSided = Fx.id("Swirl"), if i == 0 then RGB(190, 244, 255) else CYAN, 1, true
			h.waves[i] = p
		end
		h.rim = Fx.mesh("VFX", "Fx_Orb", f)
		h.rim.TextureID, h.rim.Color, h.rim.Transparency = "", CYAN, 1
		-- the fist itself is lit through by the charge
		local caster = stage:FindFirstChild("Caster")
		local fist = caster and caster:FindFirstChild(s .. "Hand")
		if fist then h.fist3, h.skin = fist, fist.Color end
		local n = if sg > 0 then 1 else 2
		for g = 1, 3 do local p = Fx.mesh("VFX", `Fx_Crack{n}_{g}`, f); h.cracks[g] = { p = p, size = p.Size, home = p:GetAttribute("Home") }; p.Transparency = 1 end
		local gl = Fx.mesh("VFX", `Fx_Glass{n}`, f); h.glass = { p = gl, size = gl.Size, home = gl:GetAttribute("Home") }; gl.Transparency = 1
		local ring = Fx.mesh("VFX", "Fx_Shock", f); h.ring = { p = ring, size = ring.Size, home = ring:GetAttribute("Home") }; ring.Transparency = 1
		local flash = Instance.new("Part"); flash.Shape, flash.Material, flash.Color, flash.Anchored, flash.CanCollide, flash.CanQuery, flash.CastShadow, flash.Transparency = Enum.PartType.Ball, Enum.Material.Neon, WHITE, true, false, false, false, 1; flash.Parent = f; h.flash = flash
		local l = Instance.new("PointLight"); l.Color, l.Shadows, l.Brightness, l.Range, l.Parent = CYAN, false, 0, 16, a; h.light = l
		h.spark = Fx.emitter(a, { Name = "Sparks", Color = ColorSequence.new(WHITE, CYAN), LightEmission = 1, LightInfluence = 0, Size = Fx.seq(0, 0.32, 1, 0), Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(5, 15), SpreadAngle = Vector2.new(180, 180), Drag = 2, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fx.seq(0, 1.6, 1, 2.4) })
		h.burst = Fx.emitter(a, { Name = "Burst", Color = ColorSequence.new(WHITE, CYAN), LightEmission = 1, LightInfluence = 0, Size = Fx.seq(0, 0.9, 0.5, 0.5, 1, 0), Lifetime = NumberRange.new(0.35, 1.3), Speed = NumberRange.new(26, 110), SpreadAngle = Vector2.new(180, 180), Drag = 2.6, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fx.seq(0, 2.4, 1, 1.4) })
		h.mist = Fx.emitter(a, { Name = "Pressure", Color = ColorSequence.new(RGB(190, 232, 255)), LightEmission = 0.1, LightInfluence = 0.6, Size = Fx.seq(0, 2, 0.3, 7, 1, 12), Transparency = Fx.seq(0, 0.72, 0.4, 0.86, 1, 1), Lifetime = NumberRange.new(0.5, 1.1), Speed = NumberRange.new(14, 38), SpreadAngle = Vector2.new(180, 180), Drag = 3 }, true)
		for i = 1, 3 do
			local pts, beams = {}, {}
			for k = 1, 6 do local at = Instance.new("Attachment"); at.Parent = a; pts[k] = at end
			for k = 1, 5 do
				local b = Instance.new("Beam")
				b.Attachment0, b.Attachment1, b.FaceCamera, b.LightEmission, b.LightInfluence, b.Segments, b.CurveSize0, b.CurveSize1 = pts[k], pts[k + 1], true, 1, 0, 1, 0, 0
				b.Width0, b.Width1, b.Color, b.Enabled, b.Parent = 0.075 * (1.15 - k * 0.17), 0.075 * (0.98 - k * 0.17), ColorSequence.new(WHITE, CYAN), false, a
				beams[k] = b
			end
			h.arcs[i] = { pts = pts, beams = beams }
		end
		self.hands[s] = h
	end
	-- thin flare that joins both fists on contact
	local fa = Fx.anchor(f, origin)
	local p0, p1 = Instance.new("Attachment"), Instance.new("Attachment")
	p0.Position, p1.Position, p0.Parent, p1.Parent = V(-46, 3.6, 0) * K, V(46, 3.6, 0) * K, fa, fa
	local flare = Instance.new("Beam")
	flare.Attachment0, flare.Attachment1, flare.FaceCamera, flare.LightEmission, flare.LightInfluence, flare.Color, flare.Enabled = p0, p1, true, 1, 0, ColorSequence.new(CYAN, CYAN), false
	flare.Transparency, flare.Parent = Fx.seq(0, 1, 0.42, 0.1, 0.5, 0, 0.58, 0.1, 1, 1), fa
	self.flare = flare
	-- shards of broken air
	self.shards = {}
	for i = 1, math.floor(54 * budget) do
		local w = Instance.new("WedgePart")
		w.Material, w.Color, w.Anchored, w.CanCollide, w.CanQuery, w.CastShadow, w.Transparency = Enum.Material.Neon, if i % 3 == 0 then WHITE else CYAN, true, false, false, false, 1
		w.Size = V(0.06, self.rng:NextNumber(0.25, 1.1), self.rng:NextNumber(0.2, 0.7)) * K; w.Parent = f
		local dir = self.rng:NextUnitVector() * V(1, 0.8, 0.8)
		self.shards[i] = { p = w, side = if i % 2 == 0 then 1 else -1, v = dir.Unit * self.rng:NextNumber(9, 46), spin = self.rng:NextUnitVector() * self.rng:NextNumber(3, 13), life = self.rng:NextNumber(0.7, 2.1) }
	end
	return setmetatable(self, StrikeFX)
end

function StrikeFX.update(self: any, t: number, hands: { [string]: CFrame }, post: any)
	local E, K = self.E, self.K
	local hit = E.DualImpact
	local a = t - hit
	local grow = Fx.fade(t, E.ChargeStart, E.ChargeStart + 0.7)
	local charge = Fx.fade(t, E.ChargeStart, E.ChargePeak)
	local crossed = self.prev < hit and t >= hit and t - self.prev < 0.5
	local arcs = t > 2.4 and a < 0.12 and t >= self.nextArc
	if t < self.prev then self.nextArc = 0 end
	for s, h in self.hands do
		local hand = hands[s]
		local at = hand.Position + hand.UpVector * -0.05
		h.anchor.CFrame = CFrame.new(at)
		-- the sphere grows out of the fist and beats like a heart; every beat throws a new sphere outward
		local s0 = t - E.ChargeStart
		local beat, age = 0, 9
		for n, at0 in BEATS do if s0 >= at0 then beat, age = n, s0 - at0 end end
		local swell = math.exp(-age * 6.5) * (1 - math.exp(-age * 70))
		local gone = Fx.fade(a, 0, 0.16)
		local vis = grow * (1 - gone)
		local base = (0.30 + 0.92 * charge ^ 0.75) * grow * K
		local r = base * (0.88 + 0.40 * swell + 0.02 * math.sin(t * 31 + h.side)) * (1 + 1.9 * gone)
		local other = hands[if s == "Right" then "Left" else "Right"].Position
		at += (at - other).Unit * 0.30 * K * grow * (1 - gone) -- keep the two spheres readable on crossed arms
		h.anchor.CFrame = CFrame.new(at)
		local live = vis > 0.01
		local c = CFrame.new(at)
		h.ball.Transparency = if live and a < 0 then 1 - 0.42 * vis else 1
		h.rim.Transparency = if live then 1 - 0.65 * vis else 1
		h.waves[0].Transparency = if live then 1 - vis * (0.50 + 0.40 * swell) else 1
		if h.fist3 and grow > 0 then -- the fist is only tinted: the light belongs to the lightning
			h.fist3.Color = h.skin:Lerp(RGB(150, 214, 240), (0.25 * grow + 0.25 * charge + 0.3 * swell) * (1 - Fx.fade(a, 0.1, 0.9)))
		end
		h.core.Transparency = if live and a < 0 then 0 else 1
		if live then
			h.ball.Size, h.ball.CFrame = Vector3.one * (2 * r), c
			h.rim.Size, h.rim.CFrame = Vector3.one * (2.05 * r), c
			h.waves[0].Size, h.waves[0].CFrame = Vector3.one * (2.02 * r), c * CFrame.Angles(0.5 * math.sin(t * 0.9), t * 1.5 * h.side, 0.35)
			h.core.Size, h.core.CFrame, h.core.Color = Vector3.one * (2 * r * (0.045 + 0.03 * swell)), c, CYAN:Lerp(WHITE, 0.2 + 0.5 * swell)
		end
		h.bolts:update(t, at, r, -hand.UpVector, charge, swell, live and a < 0) -- the glass is gone the instant the fists land: it would hide the fractures behind it
		for i = 1, WAVES do
			local p, n = h.waves[i], beat - ((beat - i) % WAVES)
			local b = if n >= 1 then s0 - BEATS[n] else 9
			if b >= WAVE_LIFE or a > 0 then p.Transparency = 1 else
				local k = b / WAVE_LIFE
				local wide = base * (0.55 + 1.75 * (1 - (1 - k) ^ 2.4))
				local turn = CFrame.new(at) * CFrame.Angles(n * 1.7, n * 2.9 + b * 2.2 * h.side, n * 0.9)
				p.Transparency, p.Size, p.CFrame = 0.15 + 0.85 * k, Vector3.one * (2 * wide), turn
			end
		end
		h.light.Brightness = (0.16 + 0.75 * swell) * charge * grow * (1 - gone) + (if a >= 0 then 2.6 * math.exp(-a * 9) else 0)
		h.light.Range = 8 + 7 * charge + (if a >= 0 then 26 * math.exp(-a * 5) else 0)
		h.spark.Rate = (18 + 90 * charge) * vis * self.budget
		if crossed then h.burst:Emit(math.floor(80 * self.budget)); h.mist:Emit(math.floor(6 * self.budget)) end
		-- lightning jumps to a new path about 18 times a second
		if arcs or a >= 0.12 or t <= 2.4 then
			for i, arc in h.arcs do
				local on = arcs and swell > 0.3 and self.rng:NextNumber() < 0.35 + 0.4 * charge -- sparks jump on the beat
				if on then
					local dir = (self.rng:NextUnitVector() + V(h.side * 0.35, 0.1, -0.15)).Unit
					local len = K * self.rng:NextNumber(1.4, 2.4 + 3.2 * charge)
					for k, pt in arc.pts do pt.Position = dir * (r * 0.9 + len * (k - 1) / 5) + (if k > 1 then self.rng:NextUnitVector() * len * 0.13 else Vector3.zero) end
				end
				for _, b in arc.beams do b.Enabled = on end
			end
		end
		-- broken air: three growth stages on two tilted layers, outer branches die first
		local fist = self.origin * V(h.side * 3.95 * K, 0, 0) + V(0, (self.origin:Inverse() * at).Y, 0)
		if a < 0 then h.fist = nil elseif not h.fist then h.fist = fist end
		local c0 = CFrame.new(h.fist or fist) * CFrame.Angles(0, h.side * 0.92, 0) -- inner branches run away behind the caster, outer ones come at the camera
		for g, d in h.cracks do
			local g0 = (g - 1) * 0.045
			local open = Fx.fade(a, g0, g0 + 0.085)
			local out = Fx.fade(a, 1.25 - g * 0.14, 2.05 - g * 0.18)
			local flick = if a > 0.5 then 0.12 * math.noise(t * 22, g, h.side) else 0
			if a < 0 or open <= 0 or out >= 1 then d.p.Transparency = 1 else
				local k = K * CRACK * (0.45 + 0.55 * open) * (1 + 0.035 * a)
				d.p.Size, d.p.CFrame = d.size * k, c0 * CFrame.new(d.home * k) * Fx.Flip
				d.p.Transparency = math.clamp(out + flick + 0.22 * Fx.fade(a, 0.12, 0.5), 0, 1)
				d.p.Color = WHITE:Lerp(CYAN, Fx.fade(a, 0.1, 0.8)):Lerp(BLUE, out)
			end
		end
		local gk = K * CRACK * (0.6 + 0.4 * Fx.fade(a, 0, 0.1))
		h.glass.p.Transparency = if a < 0 or a > 1.6 then 1 else 0.35 + 0.65 * Fx.fade(a, 0.3, 1.6)
		if a >= 0 and a <= 1.6 then h.glass.p.Size, h.glass.p.CFrame = h.glass.size * gk, c0 * CFrame.new(h.glass.home * gk) * Fx.Flip end
		-- pressure disc facing the camera
		local rr = K * 0.02 + K * 0.24 * (1 - math.exp(-math.max(a, 0) * 7))
		h.ring.p.Transparency = if a < 0 or a > 0.75 then 1 else 0.55 + 0.45 * Fx.fade(a, 0.04, 0.42)
		if a >= 0 and a <= 0.75 then h.ring.p.Size, h.ring.p.CFrame = h.ring.size * rr, CFrame.new(h.fist or fist) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.new(h.ring.home * rr) * Fx.Flip end
		local fl = if a < 0 or a > 0.15 then 0 else 1 - a / 0.15
		h.flash.Transparency = if fl <= 0 then 1 else 1 - fl * 0.95
		if fl > 0 then h.flash.Size = Vector3.one * K * (1.5 + 2.4 * (1 - fl) ^ 0.5); h.flash.CFrame = CFrame.new(h.fist or fist) end
	end
	if arcs then self.nextArc = t + 0.055 end
	local f = if a < 0 then 0 else math.exp(-a * 11)
	self.flare.Enabled = f > 0.03
	self.flare.Width0, self.flare.Width1 = 1.1 * f * K, 1.1 * f * K
	for _, d in self.shards do
		if a < 0 or a > d.life then d.p.Transparency = 1 else
			local far = (1 - math.exp(-a * 2.4)) / 2.4
			d.p.CFrame = self.origin * CFrame.new((V(d.side * 3.9, 3.6, 0) + d.v * far + V(0, -3 * a * a, 0)) * K) * CFrame.Angles(d.spin.X * a, d.spin.Y * a, d.spin.Z * a)
			d.p.Transparency = (a / d.life) ^ 2
		end
	end
	if post then
		local k = if a < 0 then 0 else math.exp(-a * 6)
		local lit = charge * (1 - Fx.fade(a, 0, 0.1))
		post.bloom.Intensity = 0.32 + 0.10 * lit + 0.22 * k
		post.bloom.Threshold = 1.6 - 0.12 * lit - 0.35 * k
		post.color.Brightness = post.base - 0.05 * charge * (1 - Fx.fade(a, 0, 1.2)) + 0.07 * (if a < 0 then 0 else math.exp(-a * 22))
		post.color.Contrast = 0.14 + 0.10 * charge * (1 - Fx.fade(a, 0.3, 1.5))
	end
	self.prev = t
end
return StrikeFX
