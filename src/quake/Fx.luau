--!strict
-- Small helpers shared by the effect modules.
local Assets = script.Parent.Assets
local Fx = {}
-- K: во сколько раз уменьшена сцена, пока строятся её части (client/Billow: те же волны на делянке). few: какая доля источников брызг
Fx.K, Fx.few = 1, 1
local function scaled(s: NumberSequence, k: number): NumberSequence
	local out = {}
	for _, p in s.Keypoints do table.insert(out, NumberSequenceKeypoint.new(p.Time, p.Value * k, p.Envelope * k)) end
	return NumberSequence.new(out)
end
Fx.Spark = "rbxasset://textures/particles/sparkles_main.dds"
function Fx.id(name: string): string return Assets:GetAttribute(name) or "" end
function Fx.seq(...: number): NumberSequence
	local a, k = { ... }, {}
	for i = 1, #a, 2 do table.insert(k, NumberSequenceKeypoint.new(a[i], a[i + 1])) end
	return NumberSequence.new(k)
end
function Fx.smoke(e: ParticleEmitter)
	e.Texture, e.FlipbookLayout, e.FlipbookMode = Fx.id("Smoke"), Enum.ParticleFlipbookLayout.Grid8x8, Enum.ParticleFlipbookMode.OneShot
	e.Rotation, e.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-22, 22)
end
function Fx.emitter(parent: Instance, props: { [string]: any }, smoke: boolean?): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Rate = 0
	if smoke then Fx.smoke(e) else e.Texture = Fx.Spark end
	for k, v in props do (e :: any)[k] = v end
	local K = Fx.K
	if K ~= 1 then
		e.Size, e.Acceleration, e.ZOffset = scaled(e.Size, K), e.Acceleration * K, e.ZOffset * K
		e.Speed = NumberRange.new(e.Speed.Min * K, e.Speed.Max * K)
	end
	e.Parent = parent
	return e
end
function Fx.anchor(parent: Instance, cf: CFrame): Part
	local p = Instance.new("Part")
	p.Name, p.Size, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = "Anchor", Vector3.one, 1, true, false, false, false, false
	p.CFrame, p.Parent = cf, parent
	return p
end
function Fx.mesh(folder: string, name: string, parent: Instance): MeshPart
	local p = ((Assets:FindFirstChild(folder) :: Instance):FindFirstChild(name) :: MeshPart):Clone()
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, folder == "Rocks"
	p.Parent = parent
	return p
end
-- Moving or retuning an emitter is costly for the engine, so spray is steered 20 times a second instead of every frame.
function Fx.rates(owner: any, t: number): boolean
	if owner.rateAt and t >= owner.rateAt and t - owner.rateAt < 0.05 then return false end
	owner.rateAt = t
	return true
end
function Fx.rate(d: any, rate: number)
	if rate < 0.02 then
		if d.on ~= false then d.on = false; d.e.Enabled = false end
		return
	end
	if d.on ~= true then d.on = true; d.e.Enabled = true; d.last = nil end
	if not d.last or math.abs(rate - d.last) > 0.08 * d.last then d.last = rate; d.e.Rate = rate end
end
function Fx.fade(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end
Fx.Flip = CFrame.Angles(0, math.pi, 0) -- imported meshes are turned 180 degrees against their source axes
return Fx
