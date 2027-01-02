--!strict
-- Motion of a tsunami's bone grid on the cutscene clock.
-- Wave space: X = travel direction, Y = along the crest, Z = up. 1 unit = 1 stud. The wave starts at X = 0 and its target is D studs ahead.
local WaveRig = {}
export type Curve = { { number } }

local NCOL, NJ = 9, 7
local BACK = { 0, 3, 8, 17, 34, 58 } -- tilt of an uncurled wall, degrees per segment
local FWD = { 10, 22, 38, 58, 80, 104 } -- tilt when the crest throws itself forward
WaveRig.Rise = { { 6.0, 0.03 }, { 7.0, 0.27 }, { 8.2, 0.68 }, { 9.4, 0.94 }, { 10.8, 1.0 }, { 12.8, 1.08 }, { 13.5, 1.06 }, { 14.1, 0.94 }, { 14.8, 0.66 }, { 15.6, 0.40 }, { 17.4, 0.26 } } :: Curve
WaveRig.Curl = { { 6.0, -0.10 }, { 8.2, 0.14 }, { 9.6, 0.46 }, { 11.2, 0.78 }, { 12.6, 1.0 }, { 13.3, 1.08 }, { 17.4, 1.08 } } :: Curve
WaveRig.Crash = { { 12.4, 0 }, { 12.98, 0.10 }, { 13.4, 0.42 }, { 13.8, 0.68 }, { 14.6, 0.92 }, { 15.6, 1.04 }, { 17.4, 1.08 } } :: Curve
-- Distance of the wave root from the centre. One curve per shot: the jump between shots is hidden by the cut, inside a shot the wave never slows down.
WaveRig.Travel = {
	{ { 5.9, 455 }, { 7.0, 398 }, { 9.0, 288 } },
	{ { 9.0, 322 }, { 11.0, 214 } },
	{ { 11.0, 268 }, { 12.98, 152 } },
	{ { 12.98, 232 }, { 13.35, 188 }, { 13.7, 128 }, { 14.0, 88 }, { 14.5, 60 }, { 15.4, 46 }, { 17.4, 40 } },
} :: { Curve }
WaveRig.Shift = { { 10.999, 40 }, { 11.0, 125 }, { 12.979, 125 }, { 12.98, 168 } } :: Curve
WaveRig.Push = { { 12.9, 0.35 }, { 13.35, 0.7 }, { 13.7, 1.12 }, { 14.05, 1.18 }, { 14.6, 0.72 }, { 15.3, 0.26 }, { 16.2, 0.06 }, { 17.4, 0 } } :: Curve -- how much of the blocked water climbs

-- monotone cubic: passes through the keys without stopping at them
local slopes: { [any]: { number } } = setmetatable({}, { __mode = "k" }) :: any
local function slope(K: Curve): { number }
	local m = slopes[K]
	if m then return m end
	m = {}
	local n, d = #K, {}
	for i = 1, n - 1 do d[i] = (K[i + 1][2] - K[i][2]) / (K[i + 1][1] - K[i][1]) end
	m[1], m[n] = d[1], d[n - 1]
	for i = 2, n - 1 do m[i] = if d[i - 1] * d[i] <= 0 then 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]) end
	slopes[K] = m
	return m
end
function WaveRig.curve(K: Curve, t: number): number
	local n = #K
	if t <= K[1][1] then return K[1][2] end
	if t >= K[n][1] then return K[n][2] end
	local m = slope(K)
	for i = 1, n - 1 do
		local a, b = K[i], K[i + 1]
		if t <= b[1] then
			local h = b[1] - a[1]
			local f = (t - a[1]) / h
			local f2, f3 = f * f, f * f * f
			return (2 * f3 - 3 * f2 + 1) * a[2] + (f3 - 2 * f2 + f) * h * m[i] + (3 * f2 - 2 * f3) * b[2] + (f3 - f2) * h * m[i + 1]
		end
	end
	return K[n][2]
end
function WaveRig.distance(t: number): number
	local s = WaveRig.Travel[1]
	for _, k in WaveRig.Travel do if t >= k[1][1] then s = k end end
	return WaveRig.curve(s, t)
end

local BULGE = { 0, 0.7, 1, 1, 0.85, 0.7, 0.8 } -- swell that runs up the face, per joint
local CHOP = { 0, 0.05, 0.2, 0.45, 0.8, 1, 1 } -- restless crest line, per joint
-- rest[c][j] : rest joints, c = 1..9 along the crest, j = 1..7 from base to lip. D = distance to the meeting plane.
function WaveRig.pose(rest: { { Vector3 } }, t: number, phase: number, D: number): ({ { Vector3 } }, { { number } })
	local pos, ang = table.create(NCOL), table.create(NCOL)
	local curve, sin, cos = WaveRig.curve, math.sin, math.cos
	local push = curve(WaveRig.Push, t)
	for c = 1, NCOL do
		local J = rest[c]
		local tt = t - 0.26 * sin((c - 1) * 1.7 + phase) + (c - 5) * 0.028 -- the crest breaks in sequence, never all at once
		local r, cr = curve(WaveRig.Rise, tt), curve(WaveRig.Crash, tt)
		local live = math.min(r, 1)
		local k = curve(WaveRig.Curl, tt) + 0.17 * live * sin(t * 2.7 - c * 0.95 + phase) -- throws of the lip run along the crest
		local phi, P, A = table.create(NJ - 1), table.create(NJ), table.create(NJ)
		for j = 1, NJ - 1 do phi[j] = -(1 - k) * math.rad(BACK[j]) + cr * math.rad(FWD[j]) + math.rad(5.5) * live * (j / 6) * sin(t * 3.5 - j * 0.9 + c * 1.3 + phase) end
		P[1] = J[1]
		for j = 1, NJ - 1 do
			local s, a = J[j + 1] - J[j], phi[j]
			P[j + 1] = P[j] + Vector3.new(s.X * cos(a) + s.Z * sin(a), 0, -s.X * sin(a) + s.Z * cos(a))
		end
		local z0 = J[1].Z
		local surge = 7 * live * sin(t * 1.6 + c * 1.1 + phase)
		for j = 1, NJ do
			local x = P[j].X + surge + 8.5 * live * BULGE[j] * sin(t * 4.2 - j * 1.5 + c * 0.9 + phase)
			local z = z0 + (P[j].Z - z0) * r + live * CHOP[j] * (8 * sin(t * 2.3 + c * 2.2 + phase) + 4.5 * sin(t * 4.1 - c * 1.6))
			local a = if j == 1 then 0 else (phi[j - 1] + phi[math.min(j, NJ - 1)]) / 2
			-- the other wave is a wall: water that would cross the middle is thrown upward instead
			local over = x - D + 5 - (if j >= 6 then 9 else 0)
			if over > 0 then
				x -= over - 10 * (1 - math.exp(-over / 40))
				z += math.min(over, 105) * push * ((j - 1) / 6) ^ 0.7
				a *= 1 - 0.62 * math.clamp(over / 80, 0, 1)
			end
			A[j] = a
			P[j] = Vector3.new(x, J[1].Y, math.max(z, z0 - 1))
		end
		pos[c], ang[c] = P, A
	end
	return pos, ang
end
return WaveRig
