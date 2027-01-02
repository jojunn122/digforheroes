--!strict
-- R15 performance on the cutscene clock: landing, crossed-arm charge, double side strike.
-- Works through joint.Transform (Motor6D or AnimationConstraint), limb lengths are read from the rig, parts are never resized.
local CasterAnim = {}
CasterAnim.__index = CasterAnim
CasterAnim.Events = { Stomp = 0.34, ChargeStart = 1.35, ChargePeak = 3.9, DualImpact = 4.4 }
local V = Vector3.new
local function mir(v: Vector3): Vector3 return V(-v.X, v.Y, v.Z) end

-- Reference rig units. RS / RH = where the arm leaves the torso and where the wrist goes (upper torso space, -Z is forward), RP = elbow direction.
type Pose = { [string]: any }
local HANG = { RS = V(1.47, 0.42, 0), LS = V(-1.47, 0.42, 0) }
local function pose(p: Pose): Pose
	p.LS = p.LS or mir(p.RS); p.LH = p.LH or mir(p.RH); p.LP = p.LP or mir(p.RP)
	return p
end
local AIR = pose { y = 0.35, z = 0, pitch = 8, yaw = -6, wx = 6, wy = 0, nx = -12, st = 0.95, lift = 6.4, tuck = 0.75, fz = 0.25, RS = HANG.RS, RH = V(2.5, 1.15, 0.15), RP = V(0.4, -1, 0.5) }
local LAND = pose { y = -0.35, z = 0, pitch = -4, yaw = 0, wx = -8, wy = 0, nx = 8, st = 1.7, lift = 0, tuck = 0, fz = 0.1, RS = HANG.RS, RH = V(2.65, 0.1, -0.1), RP = V(0.3, -0.6, 0.9) }
local CROUCH = pose { y = -1.0, z = 0.12, pitch = -13, yaw = 0, wx = -17, wy = 0, nx = 20, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = HANG.RS, RH = V(2.45, -0.5, -0.35), RP = V(0.6, 0.35, 0.8) }
local STANCE = pose { y = -0.62, z = 0, pitch = -5, yaw = 0, wx = -6, wy = 0, nx = 6, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = HANG.RS, RH = V(2.15, -0.78, -0.35), RP = V(0.7, 0.2, 0.8) }
local GATHER = pose { y = -0.72, z = 0, pitch = -4, yaw = 5, wx = -2, wy = 6, nx = 4, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = V(1.42, 0.42, 0), RH = V(2.1, -0.15, -0.75), RP = V(0.8, -0.1, 0.8) }
local CROSS = pose { y = -0.80, z = 0.05, pitch = -7, yaw = 0, wx = -9, wy = 0, nx = 9, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = V(1.21, 0.411, -0.95), RH = V(-0.658, 0.834, -1.35), RP = V(2.96, -0.212, 0.607), LS = V(-1.24, -0.13, -0.95), LH = V(0.475, -0.464, -1.18), LP = V(-1.73, 0.324, -0.572) }
local PEAK = pose { y = -0.92, z = 0.1, pitch = -10, yaw = 0, wx = -13, wy = 0, nx = 15, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = V(1.21, 0.408, -0.95), RH = V(-0.587, 0.827, -1.29), RP = V(3.09, -0.123, 0.537), LS = V(-1.25, -0.137, -0.944), LH = V(0.49, -0.463, -1.17), LP = V(-1.64, 0.293, -0.636) }
local WIND = pose { y = -1.04, z = 0.14, pitch = -11, yaw = 0, wx = -13, wy = 0, nx = 17, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = V(1.21, 0.377, -0.95), RH = V(-0.535, 0.796, -1.29), RP = V(3.64, -0.316, 0.658), LS = V(-1.07, -0.15, -0.95), LH = V(0.291, -0.451, -1.19), LP = V(-1.88, 0.352, -0.945) }
local STRIKE = pose { y = -0.66, z = -0.12, pitch = 5, yaw = 0, wx = 9, wy = 0, nx = -6, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = V(1.14, 0.35, 0), RH = V(2.72, 0.38, -0.02), RP = V(0, -0.35, 1) }
local RECOIL = pose { y = -0.82, z = 0.02, pitch = -2, yaw = 0, wx = -3, wy = 0, nx = 5, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = V(1.12, 0.33, 0), RH = V(2.55, 0.24, -0.34), RP = V(0.1, -0.45, 1) }
local HOLD = pose { y = -0.72, z = 0, pitch = 1, yaw = 0, wx = 2, wy = 0, nx = 0, st = 1.8, lift = 0, tuck = 0, fz = 0.1, RS = V(1.14, 0.35, 0), RH = V(2.70, 0.35, -0.08), RP = V(0, -0.35, 1) }
local AFTER = pose { y = -0.42, z = 0, pitch = -2, yaw = 0, wx = -3, wy = 0, nx = 9, st = 1.45, lift = 0, tuck = 0, fz = 0.1, RS = HANG.RS, RH = V(2.2, -0.82, -0.16), RP = V(0.7, 0.1, 0.9) }
CasterAnim.Keys = {
	{ 0.00, AIR, "smooth" }, { 0.34, LAND, "in" }, { 0.52, CROUCH, "out" }, { 1.05, STANCE, "smooth" }, { 1.55, GATHER, "smooth" },
	{ 2.20, CROSS, "smooth" }, { 3.80, PEAK, "smooth" }, { 4.26, WIND, "smooth" }, { 4.40, STRIKE, "in" }, { 4.52, RECOIL, "out" }, { 4.80, HOLD, "smooth" },
	{ 6.20, HOLD, "smooth" }, { 7.00, AFTER, "smooth" }, { 20.0, AFTER, "smooth" },
}
local EASE = {
	smooth = function(f: number) return f * f * (3 - 2 * f) end,
	["in"] = function(f: number) return f * f * f end,
	out = function(f: number) return 1 - (1 - f) ^ 3 end,
}
function CasterAnim.sample(t: number): Pose
	local K = CasterAnim.Keys
	if t <= K[1][1] then return K[1][2] end
	for i = 1, #K - 1 do
		local a, b = K[i], K[i + 1]
		if t <= b[1] then
			local f, r = (EASE :: any)[b[3]]((t - a[1]) / (b[1] - a[1])), {}
			for k, v in a[2] do
				local w = b[2][k]
				r[k] = if typeof(v) == "Vector3" then v:Lerp(w, f) else v + (w - v) * f
			end
			return r
		end
	end
	return K[#K][2]
end

function CasterAnim.new(model: Model, ground: CFrame)
	local J, P = {}, {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Parent == model then P[d.Name] = d end
		if d:IsA("AnimationConstraint") then
			J[d.Name] = { j = d, a = (d.Attachment0 :: Attachment).CFrame, b = (d.Attachment1 :: Attachment).CFrame }
		elseif d:IsA("Motor6D") then
			J[d.Name] = { j = d, a = d.C0, b = d.C1 }
		end
	end
	for _, n in { "Root", "Waist", "Neck", "LeftShoulder", "RightShoulder", "LeftElbow", "RightElbow", "LeftWrist", "RightWrist", "LeftHip", "RightHip", "LeftKnee", "RightKnee", "LeftAnkle", "RightAnkle" } do
		if not J[n] then return nil end -- not an R15 rig: keep it standing
	end
	local function len(n: string, m: string): number return J[n].b.Y - J[m].a.Y end
	local self = { J = J, ground = ground, thigh = len("RightHip", "RightKnee"), shin = len("RightKnee", "RightAnkle"), sole = J.RightAnkle.b.Y + P.RightFoot.Size.Y / 2, upper = len("RightShoulder", "RightElbow"), fore = len("RightElbow", "RightWrist"), out = {} }
	self.legs = (self.thigh + self.shin) / 1.93
	self.arms = (self.upper + self.fore) / 1.57
	self.wide = J.RightShoulder.a.X / 0.97
	self.stand = self.sole + self.thigh + self.shin - J.RightHip.a.Y -- pelvis centre above the floor with straight legs
	local rootUp = self.stand - J.Root.a.Y + J.Root.b.Y -- neutral height of HumanoidRootPart
	self.root = ground * CFrame.new(0, rootUp, 0)
	P.HumanoidRootPart.Anchored = true
	P.HumanoidRootPart.CFrame = self.root
	return setmetatable(self, CasterAnim)
end

local function bend(root: Vector3, goal: Vector3, l1: number, l2: number, pole: Vector3): (Vector3, Vector3)
	local d = goal - root
	local dist = math.clamp(d.Magnitude, 0.1, (l1 + l2) * 0.9995)
	local dir = d.Unit
	local a = (l1 * l1 - l2 * l2 + dist * dist) / (2 * dist)
	local side = pole - dir * pole:Dot(dir)
	side = if side.Magnitude < 1e-3 then V(0, 0, 1) else side.Unit
	return root + dir * a + side * math.sqrt(math.max(0, l1 * l1 - a * a)), root + dir * dist
end
-- frame of a limb part whose centreline runs from "from" (top) to "to"; top sits "up" above the part centre
local function limb(from: Vector3, to: Vector3, back: Vector3, up: number): CFrame
	local y = (from - to).Unit
	local z = back - y * back:Dot(y)
	z = if z.Magnitude < 1e-3 then V(0, 0, 1) else z.Unit
	return CFrame.fromMatrix(from - y * up, y:Cross(z), y, z)
end

function CasterAnim.update(self: any, t: number)
	local p, J = CasterAnim.sample(t), self.J
	local E = CasterAnim.Events
	-- tremble grows with the charge, dies right after the hit
	local tense = if t < E.DualImpact then math.clamp((t - E.ChargeStart) / 2.6, 0, 1) ^ 2 else 1.6 * math.exp(-(t - E.DualImpact) * 3.2)
	local function n(seed: number): number return math.noise(t * 17, seed, 0.5) * 0.055 * tense end
	local breathe = math.sin(t * 2.4) * 0.02
	local L = self.legs
	local fall = p.lift * (if t < E.Stomp then 1 else 0)
	local pelvis = CFrame.new(n(1), self.stand + (p.y + breathe) * L + fall + n(2), p.z * L) * CFrame.Angles(math.rad(p.pitch), math.rad(p.yaw), n(3) * 0.4)
	local world = {}
	world.LowerTorso = pelvis
	local function place(joint: string, parent: string, child: string, cf: CFrame)
		local j = J[joint]
		j.j.Transform = (world[parent] * j.a):Inverse() * cf * j.b
		world[child] = cf
	end
	world.HumanoidRootPart = CFrame.new(0, self.stand - J.Root.a.Y + J.Root.b.Y, 0)
	place("Root", "HumanoidRootPart", "LowerTorso", pelvis)
	place("Waist", "LowerTorso", "UpperTorso", pelvis * J.Waist.a * CFrame.Angles(math.rad(p.wx) + n(4) * 0.5, math.rad(p.wy), n(5) * 0.4) * J.Waist.b:Inverse())
	place("Neck", "UpperTorso", "Head", world.UpperTorso * J.Neck.a * CFrame.Angles(math.rad(p.nx) + n(6) * 0.4, n(7) * 0.4, 0) * J.Neck.b:Inverse())
	for _, s in { "Right", "Left" } do
		local sg = if s == "Right" then 1 else -1
		-- leg: feet stay planted, knees open outward
		local hip = (pelvis * J[s .. "Hip"].a).Position
		local foot = V(sg * p.st * L, self.sole + fall + p.tuck * L, sg * -p.fz * L)
		local out = CFrame.Angles(0, math.rad(-sg * 24), 0)
		local knee, ankle = bend(hip, foot, self.thigh, self.shin, V(sg * 0.85, 0, -0.75))
		place(s .. "Hip", "LowerTorso", s .. "UpperLeg", limb(hip, knee, out * V(0, 0, 1), J[s .. "Hip"].b.Y))
		place(s .. "Knee", s .. "UpperLeg", s .. "LowerLeg", limb(knee, ankle, out * V(0, 0, 1), J[s .. "Knee"].b.Y))
		place(s .. "Ankle", s .. "LowerLeg", s .. "Foot", CFrame.new(ankle) * out * CFrame.Angles(if fall > 0.2 then math.rad(-22) else 0, 0, 0) * CFrame.new(0, -J[s .. "Ankle"].b.Y, 0))
		-- arm: solved in torso space
		local ut, a = world.UpperTorso, self.arms
		local k = if s == "Right" then "R" else "L"
		local from = p[k .. "S"] * V(self.wide, a, a)
		local to = from + (p[k .. "H"] - p[k .. "S"]) * a + V(n(8 + sg), n(12 + sg), n(16 + sg))
		local elbow, wrist = bend(from, to, self.upper, self.fore, p[k .. "P"])
		local back = p[k .. "P"]
		place(s .. "Shoulder", "UpperTorso", s .. "UpperArm", ut * limb(from, elbow, back, J[s .. "Shoulder"].b.Y))
		place(s .. "Elbow", s .. "UpperArm", s .. "LowerArm", ut * limb(elbow, wrist, back, J[s .. "Elbow"].b.Y))
		place(s .. "Wrist", s .. "LowerArm", s .. "Hand", world[s .. "LowerArm"] * J[s .. "Wrist"].a * J[s .. "Wrist"].b:Inverse())
		self.out[s] = self.ground * world[s .. "Hand"]
	end
	self.world = world
end
return CasterAnim
