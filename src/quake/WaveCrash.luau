--!strict
-- The two waves ram each other: water shoots up along the whole meeting line, then falls and rolls outward as white surf.
local Fx = require(script.Parent.Fx)
local WaveSpray = require(script.Parent.WaveSpray)
local WaveCrash = {}
WaveCrash.__index = WaveCrash
local V, RGB = Vector3.new, Color3.fromRGB
local WATER = ColorSequence.new(RGB(236, 248, 253), RGB(138, 180, 196))
WaveCrash.Hit = 13.42

function WaveCrash.new(stage: Instance, origin: CFrame, budget: number)
	local K = Fx.K
	local self: any = { line = {}, surf = {}, budget = budget, origin = origin, K = K }
	local LINE, SURF = math.max(5, math.floor(13 * Fx.few)), math.max(4, math.floor(9 * Fx.few))
	for i = 1, LINE do
		local z = 120 - (i - 1) * 480 / (LINE - 1)
		for level = 1, 2 do
			local a = Fx.anchor(stage, origin * CFrame.new(0, ((level - 1) * 85 + 34) * K, (z + (Fx.mid or 0)) * K))
			a.Size = V(44, 8, 74) * K -- emit from a volume, so the sprites never line up
			local k = if level == 1 then 1 else 0.8
			table.insert(self.line, { at = WaveCrash.Hit + math.abs(z + 60) * 0.0013 + (2 - level) * 0.10, a = a, level = level, z = z, em = {
				{ rate = 1.9, e = WaveSpray.sheet(a, { Color = WATER, Size = Fx.seq(0, 46 * k, 0.35, 116 * k, 1, 156 * k), Transparency = Fx.seq(0, 0.10, 0.5, 0.34, 1, 0.85), Lifetime = NumberRange.new(1.2, 1.9), Speed = NumberRange.new(70, 135), SpreadAngle = Vector2.new(20, 20), Acceleration = V(0, -78, 0) }) },
				{ rate = 3.2, e = Fx.emitter(a, { Color = WATER, LightInfluence = 0.85, Size = Fx.seq(0, 34, 0.35, 92, 1, 150), Transparency = Fx.seq(0, 0.6, 0.15, 0.38, 0.6, 0.66, 1, 1), Lifetime = NumberRange.new(1.6, 3.0), Speed = NumberRange.new(36, 120), SpreadAngle = Vector2.new(62, 62), Drag = 1.1, Acceleration = V(0, -16, 0) }, true) },
				{ rate = 85, e = Fx.emitter(a, { Color = WATER, LightInfluence = 0.7, Size = Fx.seq(0, 3.4, 1, 0.8), Transparency = Fx.seq(0, 0, 0.8, 0.25, 1, 1), Lifetime = NumberRange.new(1.8, 3.3), Speed = NumberRange.new(80, 205), SpreadAngle = Vector2.new(42, 42), Drag = 0.2, Acceleration = V(0, -118, 0), Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = Fx.seq(0, 1.2, 1, 0.2) }) },
			} })
		end
	end
	for _, side in { -1, 1 } do
		for i = 1, SURF do
			local a = Fx.anchor(stage, origin)
			a.Size = V(34, 8, 70) * K
			table.insert(self.surf, { a = a, side = side, z = 105 - (i - 1) * 368 / (SURF - 1) + (Fx.mid or 0), lag = (i % 3) * 0.09, em = {
				{ rate = 4.6, e = WaveSpray.sheet(a, { Color = WATER, Size = Fx.seq(0, 22, 0.3, 50, 1, 64), Transparency = Fx.seq(0, 0.05, 0.6, 0.2, 1, 0.7), Lifetime = NumberRange.new(0.8, 1.3), Speed = NumberRange.new(10, 28), SpreadAngle = Vector2.new(20, 20), Acceleration = V(0, -30, 0), ZOffset = 4 }) },
				{ rate = 9, e = Fx.emitter(a, { Color = WATER, LightInfluence = 0.85, Size = Fx.seq(0, 22, 0.4, 50, 1, 84), Transparency = Fx.seq(0, 0.8, 0.12, 0.3, 0.6, 0.6, 1, 1), Lifetime = NumberRange.new(1.3, 2.4), Speed = NumberRange.new(10, 32), SpreadAngle = Vector2.new(70, 70), Drag = 1.2, Acceleration = V(0, 2, 0) }, true) },
			} })
		end
	end
	return setmetatable(self, WaveCrash)
end
function WaveCrash.update(self: any, t: number)
	local b = self.budget
	if not Fx.rates(self, t) then return end
	for _, s in self.line do
		local a = t - s.at
		local on = if a <= 0 then 0 else math.min(a / 0.05, 1) * math.exp(-math.max(0, a - 0.55) * 2.1)
		if a > 1.45 then on = 0 end -- let the last sheets fall together instead of leaving a lone column
		for _, d in s.em do Fx.rate(d, d.rate * on * b * 1.6) end
	end
	for _, s in self.surf do -- the fallen mass rolls away from the middle and loses height
		local a = t - 14.0 - s.lag
		local x = 14 + 210 * (1 - math.exp(-math.max(a, 0) * 0.75))
		s.a.CFrame = self.origin * CFrame.new(s.side * x * self.K, (if x < 92 then 24 else 16) * self.K, s.z * self.K)
		local on = if a <= 0 then 0 else math.min(a / 0.2, 1) * (1 - Fx.fade(t, 15.7, 17.2))
		for _, d in s.em do Fx.rate(d, d.rate * on * b * 1.3) end
	end
end
return WaveCrash
