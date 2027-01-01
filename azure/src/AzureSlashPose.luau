--!native
-- ТЕЛО. Записи из Blender (120 в секунду) и слои поверх: стойка, бег и падение внизу, удар сверху, наклон к цели.
-- Ноги могут бежать, пока корпус заканчивает взмах: управление возвращается раньше, чем кончилась анимация.
local Blob = require(script.Parent.Blob)
local AirCast = require(script.Parent.AzureSlashAirCast)
local Config = require(script.Parent.AzureSlashConfig)
local Pose = {}
Pose.__index = Pose
local raw, show, nb, where, index, LOWER, ARM
local r16 = buffer.readi16
local PI = math.pi
local function smooth(a, c, x)
	local k = math.clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end

function Pose.load(info)
	raw, show, nb, where, index = Blob.data, info, #info.bones, {}, {}
	for j, name in show.bones do
		index[name] = j
	end
	for name in show.clips do
		where[name] = (Blob.at("clip" .. name))
	end
	LOWER, ARM = {}, {}
	for j, name in show.bones do
		local part = string.sub(name, 1, 3)
		LOWER[j] = part == "leg" or part == "shi" or part == "foo" or name == "pelvis" or name == "flap"
		ARM[j] = name == "armR" or name == "foreR" or name == "fistR" or name == "handR" or name == "tassel"
	end
	Pose.index, Pose.count = index, nb
	local b = {}
	local hand = show.rest[index.handR]
	for i, p in show.blade do
		b[i] = Vector3.new(p[1] - hand[1], p[2] - hand[2], p[3] - hand[3])
	end
	Pose.edge = b
end
-- кость j в записи name на секунде t: место от ступней героя и поворот
local function bone(name, t, j)
	local clip = show.clips[name]
	t = clip.loop and t % clip.length or math.clamp(t, 0, clip.length)
	local f = math.min(t * 120, clip.frames - 1.001)
	local i = math.floor(f)
	local u = f - i
	local v = 1 - u
	local a = where[name] + (i * nb + j - 1) * 14
	local c = a + nb * 14
	local w0, x0, y0, z0 = r16(raw, a), r16(raw, a + 2), r16(raw, a + 4), r16(raw, a + 6)
	local w1, x1, y1, z1 = r16(raw, c), r16(raw, c + 2), r16(raw, c + 4), r16(raw, c + 6)
	if w0 * w1 + x0 * x1 + y0 * y1 + z0 * z1 < 0 then
		w1, x1, y1, z1 = -w1, -x1, -y1, -z1
	end
	local w, x, y, z = w0 * v + w1 * u, x0 * v + x1 * u, y0 * v + y1 * u, z0 * v + z1 * u
	local k = 1 / math.sqrt(w * w + x * x + y * y + z * z)
	local s = 16 / 32767
	return CFrame.new((r16(raw, a + 8) * v + r16(raw, c + 8) * u) * s, (r16(raw, a + 10) * v + r16(raw, c + 10) * u) * s, (r16(raw, a + 12) * v + r16(raw, c + 12) * u) * s, x * k, y * k, z * k, w * k)
end
Pose.bone = bone

function Pose.new()
	return setmetatable({ clock = math.random() * 2, run = 0, air = 0, stride = 0, yaw = nil }, Pose)
end
-- speed: скорость по земле, air: в воздухе ли, face: куда смотрит игрок
function Pose:move(dt, speed, air, face)
	local k = 1 - math.exp(-dt * 12)
	self.clock += dt
	self.run += (math.clamp(speed / 14, 0, 1) - self.run) * k
	self.air += ((air and 1 or 0) - self.air) * (1 - math.exp(-dt * 14))
	self.stride += dt * math.clamp(speed / 16, 0.6, 1.6)
	self.face = face
end
-- cast: { t, air, pitch, face }: секунда удара, воздушный ли, наклон цели (вверх +), лицо к цели
function Pose:slash(cast)
	self.cast = cast
end
local function around(pivot, turn, cf)
	return CFrame.new(pivot) * turn * CFrame.new(-pivot) * cf
end
-- кости list (или все) на секунде удара t. Место от ступней, лицо уже повёрнуто
function Pose:solve(t, list)
	local out = {}
	local cast = self.cast
	local moving, air = self.run, self.air
	local weight, legs, clip, yaw = 0, 0, nil, math.atan2(-self.face.X, -self.face.Z)
	if cast then
		clip = AirCast.clip(cast.air)
		local leave = (moving > 0.3 or air > 0.5 ~= cast.air) and 0.66 or 0.84
		weight = smooth(-0.02, 0.07, t) * (1 - smooth(leave, leave + 0.26, t))
		legs = cast.air and (1 - air) or math.max(moving, air) -- ноги отдаём бегу или падению, а приземлился в ударе: стойке
		local goal = math.atan2(-cast.face.X, -cast.face.Z)
		yaw += ((goal - yaw + PI) % (2 * PI) - PI) * smooth(0, 0.16, t) * (1 - smooth(0.75, 1.05, t))
	end
	local function base(j)
		local cf = bone("Idle", self.clock, j)
		if moving > 0.01 then
			cf = cf:Lerp(bone("Run", self.stride, j), moving)
		end
		if air > 0.01 then
			cf = cf:Lerp(bone("Fall", self.clock, j), air)
		end
		return cf
	end
	local hip0 = base(index.pelvis)
	local hipS, hip, shoulder = nil, hip0, nil
	if weight > 0 then
		hipS = bone(clip, t, index.pelvis)
		hip = hipS:Lerp(hip0, legs)
		shoulder = (hip * hipS:Inverse() * bone(clip, t, index.armR)).Position
	end
	local whole, chest, arm = 0, 0, 0
	if cast then
		local a, b, c = AirCast.split(cast.air)
		local lean = AirCast.lean(t) * cast.pitch
		whole, chest, arm = a * lean, b * lean, c * lean
	end
	local pivot = hip.Position
	for _, j in list or self:all() do
		local cf = base(j)
		if weight > 0 then
			local hit
			if LOWER[j] then
				hit = bone(clip, t, j)
				if legs > 0.001 then
					hit = hit:Lerp(j == index.pelvis and hip0 or cf, legs)
				end
			else
				hit = hip * hipS:Inverse() * bone(clip, t, j)
				if ARM[j] and arm ~= 0 then
					hit = around(shoulder, CFrame.Angles(arm, 0, 0), hit)
				end
				if chest ~= 0 then
					hit = around(pivot, CFrame.Angles(chest, 0, 0), hit)
				end
			end
			if whole ~= 0 then
				hit = around(pivot, CFrame.Angles(whole, 0, 0), hit)
			end
			cf = weight < 1 and cf:Lerp(hit, weight) or hit
		end
		out[j] = cf
	end
	return out, CFrame.Angles(0, yaw, 0)
end
local every
function Pose:all()
	if not every then
		every = {}
		for j = 1, nb do
			every[j] = j
		end
	end
	return every
end
-- лезвие в мире: рукоять, начало, середина, конец. feet: где ступни героя
function Pose:blade(t, feet)
	local j = index.handR
	self.only = self.only or { j }
	local set, turn = self:solve(t, self.only)
	local cf = CFrame.new(feet) * turn * set[j]
	local e = Pose.edge
	return cf.Position, cf * e[1], cf * e[2], cf * e[3]
end
-- отдача после выпуска: сдвиг всего вида против выстрела
function Pose.kick(cast)
	return cast and cast.dir * -AirCast.recoil(cast.t, Config.Release, cast.air) or Vector3.zero
end
return Pose
