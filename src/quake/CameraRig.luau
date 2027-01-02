--!strict
-- Editable camera timeline. p / l = position and look-at in stage space (X right, Y up, -Z is where the caster faces).
local CameraRig = {}
export type Key = { t: number, p: Vector3, l: Vector3, fov: number, roll: number }
local V = Vector3.new
CameraRig.Shots = {
	{ name = "01 Stomp", shake = 0.22, keys = { { t = 0.0, p = V(-1.5, 1.5, -17), l = V(0, 6.4, 0), fov = 50, roll = -2 }, { t = 0.4, p = V(-1.7, 1.3, -14.5), l = V(0, 2.7, 0), fov = 52, roll = -3 }, { t = 1.5, p = V(-2.6, 1.6, -12.2), l = V(0, 3.1, 0), fov = 47, roll = -4 } } },
	{ name = "02 Charge", shake = 0.13, keys = { { t = 1.5, p = V(7.2, 1.3, -13.2), l = V(0, 2.9, 0), fov = 44, roll = 4 }, { t = 3.0, p = V(4.2, 2.0, -11.2), l = V(0, 3.1, -0.4), fov = 41, roll = 2 }, { t = 4.02, p = V(1.6, 2.6, -9.0), l = V(0, 2.95, -0.6), fov = 41, roll = -1 } } },
	{ name = "03 Double strike", shake = 0.34, keys = { { t = 4.02, p = V(0.6, 1.9, -12.6), l = V(0, 3.2, 0), fov = 50, roll = 0 }, { t = 4.38, p = V(0.5, 1.8, -11.8), l = V(0, 3.3, 0), fov = 48, roll = 0 }, { t = 4.56, p = V(0.3, 2.0, -16.6), l = V(0, 4.3, 0), fov = 66, roll = 2 }, { t = 5.35, p = V(-0.6, 2.7, -18.6), l = V(0, 4.6, 0), fov = 63, roll = -1.5 } } },
	{ name = "04 Earthquake", shake = 0.8, keys = { { t = 5.35, p = V(16, 26, -58), l = V(0, 1, 4), fov = 58, roll = 3 }, { t = 7.0, p = V(30, 56, -104), l = V(0, 0, 14), fov = 60, roll = -1.5 } } },
	{ name = "05 Over shoulder", shake = 0.16, keys = { { t = 7.0, p = V(3.4, 1.9, 15), l = V(-10, 7, -40), fov = 60, roll = 0 }, { t = 9.0, p = V(2.4, 1.5, 13.4), l = V(-16, 30, -40), fov = 68, roll = -2 } } },
	{ name = "06 Aerial", shake = 1.6, keys = { { t = 9.0, p = V(104, 196, 350), l = V(8, 36, -60), fov = 50, roll = 5 }, { t = 11.0, p = V(-34, 168, 306), l = V(0, 46, -60), fov = 55, roll = -3 } } },
	{ name = "07 Between", shake = 0.3, keys = { { t = 11.0, p = V(1, 1.7, 42), l = V(0, 26, -60), fov = 70, roll = 0 }, { t = 12.98, p = V(0, 1.4, 31), l = V(0, 50, -60), fov = 82, roll = 1.5 } } },
	{ name = "08 Collision", shake = 1.5, keys = { { t = 12.98, p = V(12, 112, 246), l = V(0, 66, -60), fov = 62, roll = 0 }, { t = 13.7, p = V(10, 122, 262), l = V(0, 74, -60), fov = 70, roll = -1 }, { t = 15.8, p = V(4, 142, 300), l = V(0, 40, -40), fov = 62, roll = 0 }, { t = 17.4, p = V(1, 146, 316), l = V(0, 30, -30), fov = 61, roll = 0 } } },
}
-- amount(t): slow swell of the rumble, plus short hits that decay fast
CameraRig.Rumble = { { 0, 0 }, { 1.4, 0 }, { 4.3, 0.75 }, { 4.42, 1.5 }, { 5.6, 1.5 }, { 7.0, 0.55 }, { 8.5, 0.7 }, { 11.0, 1.0 }, { 13.2, 1.7 }, { 14.2, 1.2 }, { 15.4, 0.5 }, { 17.4, 0.1 } }
CameraRig.Hits = { { t = 0.34, power = 5.5, decay = 6.5 }, { t = 4.40, power = 10, decay = 4.2 }, { t = 13.05, power = 3.0, decay = 7 }, { t = 13.42, power = 8.0, decay = 3.4 }, { t = 13.75, power = 5.0, decay = 3.0 } }

local function smooth(f: number): number return f * f * (3 - 2 * f) end
local function at(keys: { Key }, t: number): (Vector3, Vector3, number, number)
	local n = #keys
	if t <= keys[1].t then local k = keys[1]; return k.p, k.l, k.fov, k.roll end
	for i = 1, n - 1 do
		local a, b = keys[i], keys[i + 1]
		if t <= b.t then
			local f = smooth((t - a.t) / (b.t - a.t))
			return a.p:Lerp(b.p, f), a.l:Lerp(b.l, f), a.fov + (b.fov - a.fov) * f, a.roll + (b.roll - a.roll) * f
		end
	end
	local k = keys[n]; return k.p, k.l, k.fov, k.roll
end
function CameraRig.evaluate(origin: CFrame, t: number): (CFrame, number, Vector3, string)
	local shot = CameraRig.Shots[1]
	for _, s in CameraRig.Shots do if t >= s.keys[1].t then shot = s end end
	local p, l, fov, roll = at(shot.keys, t)
	local amp, kick = 0, 0
	for i = 1, #CameraRig.Rumble - 1 do
		local a, b = CameraRig.Rumble[i], CameraRig.Rumble[i + 1]
		if t >= a[1] and t <= b[1] then amp = a[2] + (b[2] - a[2]) * (t - a[1]) / (b[1] - a[1]) end
	end
	for _, h in CameraRig.Hits do if t >= h.t then kick += h.power * math.exp(-(t - h.t) * h.decay) end end
	local e = (amp + kick) * shot.shake
	local n = function(seed: number, speed: number) return math.noise(t * speed, seed, 0.37) end
	local offset = V(n(1, 9) + 0.5 * n(2, 23), n(3, 10) + 0.5 * n(4, 25), 0.6 * n(5, 8)) * e
	local turn = math.min(amp + kick, 7)
	local base = CFrame.lookAt(origin * p, origin * l)
	return base * CFrame.new(offset) * CFrame.Angles(math.rad(0.55 * turn * n(6, 11)), math.rad(0.55 * turn * n(7, 12)), math.rad(roll + 0.9 * turn * n(8, 9))),
		fov + math.min(kick, 6) * 1.1 * math.cos(t * 27), origin * l, shot.name
end
return CameraRig
