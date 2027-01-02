--!strict
-- The arena breaks from the caster outward: slabs, light in the fissures, debris, dust, travelling shock rings.
local Fx = require(script.Parent.Fx)
local QuakeGround = {}
QuakeGround.__index = QuakeGround
local V, RGB = Vector3.new, Color3.fromRGB
QuakeGround.Speed = 72 -- studs per second of the seismic front
local G = 62

function QuakeGround.new(stage: Instance, origin: CFrame, E: any, budget: number)
	local rng = Random.new(7)
	local f = Instance.new("Folder")
	f.Name, f.Parent = "QuakeGround", stage
	local self: any = { E = E, origin = origin, slabs = {}, rocks = {}, floats = {}, rings = {}, dust = {}, prev = -1, budget = budget }
	for _, p in (stage:FindFirstChild("Arena") :: Instance):GetChildren() do
		local home = p:GetAttribute("Home")
		if p:IsA("MeshPart") and p.Name:find("Slab") and home then
			local r = V(home.X, 0, home.Z).Magnitude
			local lane = (home.Z > 2 and home.Z < 56 and math.abs(home.X) < 17) or (home.Z < -2 and home.Z > -34 and math.abs(home.X) < 19) -- cameras 03, 05 and 07 stand here
			local k = math.clamp(r / 26, 0, 1)
			table.insert(self.slabs, { p = p, home = home, r = r, at = E.DualImpact + 0.02 + r / QuakeGround.Speed + rng:NextNumber(0, 0.07), dir = if r > 1 then V(home.X, 0, home.Z).Unit else V(0, 0, 0), up = (if lane then rng:NextNumber(-1.3, -0.3) else rng:NextNumber(-1.5, 2.3)) * k, tilt = V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * math.rad(if lane then 2.5 else 8.5) * k, kick = (if lane then rng:NextNumber(0.2, 0.7) else rng:NextNumber(1.6, 4.4)) * k, twist = math.rad(rng:NextNumber(-3, 3)) * k, seed = rng:NextNumber(0, 90) })
		end
	end
	local glow = Instance.new("Part")
	glow.Name, glow.Shape, glow.Size, glow.Material, glow.Anchored, glow.CanCollide, glow.CanQuery, glow.CastShadow = "FissureGlow", Enum.PartType.Cylinder, V(1, 177, 177), Enum.Material.Neon, true, false, false, false
	glow.CFrame, glow.Parent = origin * CFrame.new(0, -2.9, 0) * CFrame.Angles(0, 0, math.pi / 2), f
	self.glow = glow
	local function rock(i: number, size: number): any
		local p = Fx.mesh("Rocks", "Rock_" .. (i % 8 + 1), f)
		p.Size *= size / math.max(p.Size.X, p.Size.Y, p.Size.Z)
		p.CastShadow = size > 1.6
		return p
	end
	-- ballistic debris: stomp chips, then the big wave
	local function throw(i: number, size: number, from: Vector3, vel: Vector3, at: number)
		table.insert(self.rocks, { p = rock(i, size), from = from, v = vel, at = at, size = size, spin = rng:NextUnitVector() * rng:NextNumber(2, 8) / math.max(1, size * 0.35), base = CFrame.Angles(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0) })
	end
	for i = 1, math.floor(26 * budget) do
		local a, r = rng:NextNumber(0, 6.283), rng:NextNumber(1.4, 4.2)
		throw(i, rng:NextNumber(0.12, 0.55), V(math.cos(a) * r, 0, math.sin(a) * r), V(math.cos(a) * rng:NextNumber(7, 17), rng:NextNumber(8, 21), math.sin(a) * rng:NextNumber(7, 17)), E.Stomp + rng:NextNumber(0, 0.05))
	end
	for i = 1, math.floor(70 * budget) do
		local a, r = rng:NextNumber(0, 6.283), 6 + 80 * rng:NextNumber() ^ 0.8
		local size = if i % 9 == 0 then rng:NextNumber(5, 9.5) elseif i % 3 == 0 then rng:NextNumber(2, 4.2) else rng:NextNumber(0.6, 1.8)
		if size > 4 and (r < 34 or (math.sin(a) > 0.6 and r < 60)) then r = 62 + rng:NextNumber(0, 22) end
		throw(i, size, V(math.cos(a) * r, -0.5, math.sin(a) * r), V(math.cos(a) * rng:NextNumber(2, 15), rng:NextNumber(20, 50) / (0.8 + size * 0.07), math.sin(a) * rng:NextNumber(2, 15)), E.DualImpact + 0.04 + r / QuakeGround.Speed + rng:NextNumber(0, 0.25))
	end
	for i = 1, math.floor(30 * budget) do -- pebbles lifted by the pressure
		local a, r = rng:NextNumber(-0.35, 3.5), rng:NextNumber(3.6, 12) -- never between the charge cameras and the caster
		table.insert(self.floats, { p = rock(i, rng:NextNumber(0.14, 0.55)), a = a, r = r, h = rng:NextNumber(0.8, 6.5), at = E.ChargeStart + rng:NextNumber(0.1, 1.8), spin = rng:NextUnitVector() * rng:NextNumber(0.6, 2.5) })
	end
	for i, d in { { 0.0, 1.0, 0.62 }, { 0.13, 0.78, 0.42 }, { 0.30, 0.56, 0.32 } } do
		local p = Fx.mesh("VFX", "Fx_Shock", f)
		p.Transparency = 1
		self.rings[i] = { p = p, size = p.Size, home = p:GetAttribute("Home"), delay = d[1], speed = QuakeGround.Speed * 1.15 * d[2], alpha = d[3] }
	end
	local DUST = ColorSequence.new(RGB(176, 184, 192), RGB(112, 124, 136))
	local function puff(at: Vector3, when: number, n: number, size: number)
		local a = Fx.anchor(f, origin * CFrame.new(at))
		table.insert(self.dust, { at = when, n = math.max(1, math.floor(n * budget)), e = Fx.emitter(a, { Color = DUST, LightInfluence = 0.9, Size = Fx.seq(0, size * 0.35, 0.3, size, 1, size * 1.9), Transparency = Fx.seq(0, 0.4, 0.5, 0.66, 1, 1), Lifetime = NumberRange.new(0.9, 2.3), Speed = NumberRange.new(size * 0.6, size * 2.1), SpreadAngle = Vector2.new(78, 78), Drag = 2.2, Acceleration = V(0, -1.5, 0) }, true) })
	end
	for i = 0, 5 do puff(V(math.cos(i * 1.047) * 2.2, 0.2, math.sin(i * 1.047) * 2.2), E.Stomp, 4, 2.3) end
	for i = 1, 26 do
		local a, r = i * 2.4, 9 + 78 * math.sqrt(i / 26)
		puff(V(math.cos(a) * r, 0.5, math.sin(a) * r), E.DualImpact + 0.05 + r / QuakeGround.Speed, 7, 10)
	end
	self.fog = {}
	return setmetatable(self, QuakeGround)
end

function QuakeGround.update(self: any, t: number)
	local E, o = self.E, self.origin
	local charge = Fx.fade(t, E.ChargeStart, E.DualImpact)
	local a = t - E.DualImpact
	local s = t - E.Stomp
	for _, d in self.slabs do
		local b = t - d.at
		local shake = if b < 0 then 0.055 * charge * math.clamp(1.3 - d.r / 80, 0.2, 1) else 0.16 * math.exp(-b * 1.1)
		local y = shake * math.noise(t * 16, d.seed)
		local out, tx, tz, ry = 0, 0, 0, 0
		if s > 0 and d.r > 1 and d.r < 27 then -- first cracks from the landing, opened further by the charge
			local k = (1 - math.exp(-s * 9)) * (1 - d.r / 40)
			out = 0.32 * k + 0.45 * charge * k
			y += 0.8 * k * math.exp(-s * 5) + (d.up * 0.10) * k
			tx, tz = d.tilt.X * 0.18 * k, d.tilt.Z * 0.18 * k
		end
		if b > 0 and d.r > 1 then
			local settle = 1 - math.exp(-b * 3.4)
			local wave = math.exp(-b * 2.3) * math.sin(math.min(b * 6.5, math.pi))
			out += (1.3 + d.r * 0.046) * settle
			y += d.kick * wave + d.up * settle
			tx += d.tilt.X * settle + d.dir.Z * 0.17 * wave
			tz += d.tilt.Z * settle - d.dir.X * 0.17 * wave
			ry = d.twist * settle
		end
		d.p.CFrame = o * CFrame.new(d.home + d.dir * out + V(0, y, 0)) * CFrame.Angles(tx, ry, tz) * Fx.Flip
	end
	local flood = Fx.fade(t, 13.3, 13.9)
	local g = 0.10 * Fx.fade(s, 0, 0.2) + 0.34 * charge * (0.8 + 0.2 * math.sin(t * 13))
	if a > 0 then g = 0.62 + 0.38 * math.exp(-a * 1.0) end
	self.glow.Color = RGB(3, 12, 18):Lerp(RGB(58, 186, 232), math.clamp(g, 0, 1) * (1 - flood))
	for _, d in self.rocks do
		local b = t - d.at
		if b <= 0 then d.p.CFrame = o * CFrame.new(d.from - V(0, d.size + 14, 0)) else
			local rest = d.size * 0.22
			local land = (d.v.Y + math.sqrt(d.v.Y * d.v.Y + 2 * G * math.max(0, d.from.Y - rest + 0.8))) / G
			local q = math.min(b, land)
			local pos = d.from + d.v * q - V(0, 0.5 * G * q * q, 0)
			d.p.CFrame = o * CFrame.new(pos.X, math.max(pos.Y, rest - 0.3), pos.Z) * CFrame.Angles(d.spin.X * q, d.spin.Y * q, d.spin.Z * q) * d.base
		end
	end
	for _, d in self.floats do
		local b = t - d.at
		if b <= 0 or a > 0.9 then d.p.CFrame = o * CFrame.new(0, -20, 0) else
			local up = d.h * (1 - math.exp(-b * 0.75)) + 0.12 * math.sin(t * 3 + d.a * 5)
			local r = d.r + (if a > 0 then 62 * a else 0)
			local ang = d.a + b * 0.12
			d.p.CFrame = o * CFrame.new(math.cos(ang) * r, up + (if a > 0 then 9 * a else 0), math.sin(ang) * r) * CFrame.Angles(d.spin.X * b, d.spin.Y * b, d.spin.Z * b)
		end
	end
	for _, d in self.rings do
		local b = a - d.delay
		local r = d.speed * b
		if b <= 0 or r > 150 then d.p.Transparency = 1 else
			local k = r / 50
			local v = V(k, 0.35 + 0.25 * math.min(k, 1), k)
			d.p.Size, d.p.CFrame = d.size * v, o * CFrame.new(V(0, 0.5, 0) + d.home * v) * Fx.Flip
			d.p.Transparency = 1 - d.alpha * Fx.fade(r, 26, 46) * (1 - Fx.fade(r, 66, 150))
		end
	end
	for _, d in self.dust do
		if self.prev < d.at and t >= d.at and t - self.prev < 0.5 then d.e:Emit(d.n) end
	end
	self.prev = t
end
return QuakeGround
