--!native
-- ДВИЖЕНИЕ. 60 записей в секунду, между ними считаем сами: при любом FPS движение то же и длится ровно 10 секунд.
local Blob = require(script.Parent.Blob)
local Track = { Length = 10 }
local raw, base, n, nb, asw, acam, face

function Track.load(show)
	raw, base = Blob.data, (Blob.at("track"))
	n, nb = buffer.readu32(raw, base), buffer.readu32(raw, base + 4)
	base += 8
	asw = base + n * nb * 14
	acam = asw + n * 28
	face = show.face
	Track.names, Track.heads, Track.index = show.rig.bones, {}, {}
	for j, name in Track.names do
		local h = show.rig.heads[j]
		Track.heads[j], Track.index[name] = Vector3.new(h[1], h[2], h[3]), j
	end
end
local function cut(t)
	local f = math.clamp(t * 60, 0, n - 1.001)
	local i = math.floor(f)
	return i, f - i
end
-- кость j: место её головы и поворот от позы покоя
function Track.bone(t, j)
	local i, u = cut(t)
	local a = base + (i * nb + j - 1) * 14
	local c, v, r16 = a + nb * 14, 1 - u, buffer.readi16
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
-- точка тела: place это место в позе покоя
function Track.point(t, j, place)
	return Track.bone(t, j) * (place - Track.heads[j])
end
-- плавная кривая через четыре соседние записи: камера и меч идут без рывков даже в замедлении
local buf = {}
local function smooth(at, wide, t)
	local i, u = cut(t)
	local a, c, d, e = math.max(0, i - 1), i, i + 1, math.min(n - 1, i + 2)
	local u2, u3 = u * u, u * u * u
	local k0, k1, k2, k3 = -0.5 * u3 + u2 - 0.5 * u, 1.5 * u3 - 2.5 * u2 + 1, -1.5 * u3 + 2 * u2 + 0.5 * u, 0.5 * u3 - 0.5 * u2
	local f32 = buffer.readf32
	for q = 0, wide - 1 do
		local o = q * 4
		buf[q + 1] = f32(raw, at + a * wide * 4 + o) * k0 + f32(raw, at + c * wide * 4 + o) * k1 + f32(raw, at + d * wide * 4 + o) * k2 + f32(raw, at + e * wide * 4 + o) * k3
	end
	local w, x, y, z = buf[4], buf[5], buf[6], buf[7]
	local k = 1 / math.sqrt(w * w + x * x + y * y + z * z)
	return CFrame.new(buf[1], buf[2], buf[3], x * k, y * k, z * k, w * k), buf[8]
end
-- меч: ось Z вдоль клинка, лезвие смотрит в -Y
function Track.sword(t)
	return (smooth(asw, 7, t))
end
function Track.camera(t)
	return smooth(acam, 8, t)
end
-- лицо и силы: 1 злость, 2 оскал, 3 рот, 4 глаза, 5 пробуждение, 6 огонь меча
function Track.face(t, k)
	local i, u = cut(t)
	return face[i + 1][k] * (1 - u) + face[i + 2][k] * u
end
return Track
