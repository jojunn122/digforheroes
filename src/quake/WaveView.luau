--!strict
-- Applies WaveRig poses to an imported wave model and reports where its foot and lip are. Blender (x, y, z) is Roblox (x, z, -y) here.
local WaveRig = require(script.Parent.WaveRig)
local Fx = require(script.Parent.Fx)
local WaveFlow = require(script.Parent.WaveFlow)
local WaveView = {}
WaveView.__index = WaveView
local NCOL, NJ, SEA = 9, 7, -9

-- side: -1 = wave coming from -X, 1 = wave coming from +X
function WaveView.new(model: Model, origin: CFrame, side: number, phase: number)
	local K = Fx.K
	if K ~= 1 then model:ScaleTo(K) end
	local first = ((script.Parent.Assets:FindFirstChild(if side < 0 then "WaveA" else "WaveB") :: any).RootPart.Root) :: Bone -- кости в полный размер
	local rootPart = model:FindFirstChild("RootPart") :: BasePart
	local root = rootPart:FindFirstChild("Root") :: Bone
	local bones, rest, toe, water, crest, solid = {}, {}, {}, {}, {}, {}
	for c = 1, NCOL do
		bones[c], rest[c] = {}, {}
		for j = 1, NJ do
			local b = root:FindFirstChild(`C{c - 1}_J{j - 1}`) :: Bone
			local at = (first:FindFirstChild(b.Name) :: Bone).CFrame
			if K ~= 1 then b.CFrame = CFrame.new(at.Position * K) * at.Rotation end
			local p = at.Position
			bones[c][j] = b
			rest[c][j] = Vector3.new(p.X, -p.Z, p.Y)
		end
		toe[c] = 0.80 * rest[c][5].Z / 0.86 -- the visible foot stands this far ahead of the first joint
	end
	for _, p in model:GetChildren() do
		if p:IsA("MeshPart") then
			if p.Name:find("Water") then table.insert(water, p) elseif p.Name:find("Foam") or p.Name:find("Spray") then table.insert(crest, p) else table.insert(solid, p) end
		end
	end
	for _, l in { solid, crest } do for _, p in l do p:Destroy() end end -- modelled foam rode along frozen; WaveSpray and WaveCrest replace it with moving water
	-- light shell for the running foam: same rest skeleton, so it takes the same transforms
	local tag, other = if side < 0 then "A" else "B", if side < 0 then "B" else "A"
	local skin = (script.Parent.Assets:FindFirstChild("WaveSkin") :: Model):Clone()
	local skinRoot = skin:FindFirstChild("RootPart", true) :: BasePart
	local skinBones = skinRoot:FindFirstChild("Root") :: Bone
	for _, p in skin:GetDescendants() do if p:IsA("MeshPart") and p.Name:sub(1, 6) == "Skin_" .. other then p:Destroy() end end
	for _, d in skinBones:GetChildren() do if d.Name:sub(1, 2) == other .. "_" then d:Destroy() end end
	local shell = {}
	for c = 1, NCOL do
		shell[c] = {}
		for j = 1, NJ do shell[c][j] = skinBones:FindFirstChild(`{tag}_C{c - 1}_J{j - 1}`) :: Bone end
	end
	if K ~= 1 then
		local full = {}
		for c = 1, NCOL do full[c] = {}; for j = 1, NJ do full[c][j] = shell[c][j].CFrame end end
		skin:ScaleTo(K)
		for c = 1, NCOL do for j = 1, NJ do shell[c][j].CFrame = CFrame.new(full[c][j].Position * K) * full[c][j].Rotation end end
	end
	skin.Parent = model.Parent
	return setmetatable({ K = K, skinPart = skinRoot, shell = shell, part = rootPart, fix = root.CFrame:Inverse(), bones = bones, rest = rest, toe = toe, water = water, flow = WaveFlow.new(skin, if side > 0 then 1 else 0), origin = origin, side = side, phase = phase, foot = {}, lip = {}, tip = {}, crown = {}, back = {}, frame = origin }, WaveView)
end

function WaveView.update(self: any, t: number)
	local K = self.K
	local D = if self.distance then self.distance(t) else WaveRig.distance(t)
	self.D = D
	local pos, ang = WaveRig.pose(self.rest, t, self.phase, D)
	local frame = self.origin * CFrame.new(self.side * D * K, SEA * K, -(self.shift or WaveRig.curve(WaveRig.Shift, t)) * K) * CFrame.Angles(0, if self.side > 0 then math.pi else 0, 0)
	self.part.CFrame = frame * self.fix
	self.skinPart.CFrame = self.part.CFrame
	self.frame = frame
	for c = 1, NCOL do
		for j = 1, NJ do
			local d = pos[c][j] - self.rest[c][j]
			local move = CFrame.new(d.X * K, d.Z * K, -d.Y * K) * CFrame.Angles(0, 0, -ang[c][j])
			self.bones[c][j].Transform = move
			self.shell[c][j].Transform = move
		end
		local b, l = pos[c][1], pos[c][7]
		self.foot[c] = Vector3.new(math.min(b.X + self.toe[c], D + 6), 0, -b.Y)
		self.lip[c] = Vector3.new(l.X, l.Z, -l.Y)
		-- the visible edge reaches past the last joint and turns with the curl
		local turn = ang[c][7]
		self.tip[c] = Vector3.new(l.X + 17 * math.cos(turn) - 7 * math.sin(turn), l.Z - 17 * math.sin(turn) - 7 * math.cos(turn), -l.Y)
		local h, k = pos[c][5], pos[c][3]
		self.crown[c] = Vector3.new(h.X - 26, h.Z + 8, -h.Y)
		self.back[c] = Vector3.new(k.X - 92, k.Z - 4, -k.Y)
	end
	-- the body tears apart into spray once both waves have spent their speed
	local gone = math.clamp((t - 13.85) / 0.95, 0, 1)
	for _, p in self.water do p.Transparency = gone * gone * (3 - 2 * gone) end
	self.flow:update(t, math.clamp((t - 6.4) / 1.2, 0, 1) * (1 - gone), math.clamp((t - 13.30) / 0.55, 0, 1), gone)
end
return WaveView
