--!native
-- ЗАПИСЬ ИЗ BLENDER: тело (120 в секунду), плиты и камни (30), камера (120). Между записями считаем сами:
-- при любом FPS движение то же самое и длится ровно столько же.
local Blob = require(script.Parent.Blob)
local Track = { Length = 10 }
local raw, hero, solid, cam, nb, ns, lim
local r16, rf = buffer.readi16, buffer.readf32

function Track.load(show)
	raw = Blob.data
	hero, solid, cam = (Blob.at("hero")), (Blob.at("solid")), (Blob.at("camera"))
	nb, ns, lim = buffer.readu32(raw, hero + 4), buffer.readu32(raw, solid + 4), rf(raw, solid + 8)
	hero, solid = hero + 8, solid + 12
	Track.warps, Track.slopes, Track.play = show.warp, show.slopes, show.play
	local base = Blob.at("points")
	local out, n = { rate = 120 }, #show.points
	for j, name in show.points do
		local list = table.create(1201)
		for i = 0, 1200 do
			local a = base + (i * n + j - 1) * 12
			list[i + 1] = vector.create(rf(raw, a), rf(raw, a + 4), rf(raw, a + 8))
		end
		out[name] = list
	end
	Track.points = out
end
local function turn(a, c, u)
	local v = 1 - u
	local w0, x0, y0, z0 = r16(raw, a), r16(raw, a + 2), r16(raw, a + 4), r16(raw, a + 6)
	local w1, x1, y1, z1 = r16(raw, c), r16(raw, c + 2), r16(raw, c + 4), r16(raw, c + 6)
	if w0 * w1 + x0 * x1 + y0 * y1 + z0 * z1 < 0 then
		w1, x1, y1, z1 = -w1, -x1, -y1, -z1
	end
	local w, x, y, z = w0 * v + w1 * u, x0 * v + x1 * u, y0 * v + y1 * u, z0 * v + z1 * u
	local k = 1 / math.sqrt(w * w + x * x + y * y + z * z)
	return x * k, y * k, z * k, w * k
end
-- плавная кривая через четыре соседние записи
local function weights(u)
	local u2, u3 = u * u, u * u * u
	return -0.5 * u3 + u2 - 0.5 * u, 1.5 * u3 - 2.5 * u2 + 1, -1.5 * u3 + 2 * u2 + 0.5 * u, 0.5 * u3 - 0.5 * u2
end
local function body(base, count, last, rate, s, t, j, soft)
	local f = math.clamp(t * rate, 0, last - 0.001)
	local i = math.floor(f)
	local u = f - i
	local row = count * 14
	local a = base + i * row + (j - 1) * 14
	local c = a + row
	local k0, k1, k2, k3 = 0, 1 - u, u, 0
	if soft then
		k0, k1, k2, k3 = weights(u)
	end
	local b, d = i > 0 and a - row or a, i < last - 1 and c + row or c
	s /= 32767
	return CFrame.new(
		(r16(raw, b + 8) * k0 + r16(raw, a + 8) * k1 + r16(raw, c + 8) * k2 + r16(raw, d + 8) * k3) * s,
		(r16(raw, b + 10) * k0 + r16(raw, a + 10) * k1 + r16(raw, c + 10) * k2 + r16(raw, d + 10) * k3) * s,
		(r16(raw, b + 12) * k0 + r16(raw, a + 12) * k1 + r16(raw, c + 12) * k2 + r16(raw, d + 12) * k3) * s,
		turn(a, c, u)
	)
end
function Track.bone(t, j)
	return body(hero, nb, 1200, 120, 64, t, j, true)
end
-- камни летят дугой: кривая. Около ударов прямая, иначе плита дёрнется до толчка
function Track.solid(t, j)
	return body(solid, ns, 300, 30, lim, t, j, false)
end
function Track.camera(t)
	local f = math.clamp(t * 120, 0, 1199.999)
	local i = math.floor(f)
	local a = cam + i * 32
	local c = a + 32
	local u = f - i
	if math.abs(t - 5.1667) < 0.012 then -- склейка: между двумя планами не плывём
		u = t * 120 >= 620 and 1 or 0
		if i >= 620 then
			u = 0
		end
	end
	local v = 1 - u
	local q = table.create(8)
	for k = 0, 7 do
		q[k + 1] = rf(raw, a + k * 4) * v + rf(raw, c + k * 4) * u
	end
	local m = 1 / math.sqrt(q[4] * q[4] + q[5] * q[5] + q[6] * q[6] + q[7] * q[7])
	return CFrame.new(q[1], q[2], q[3], q[4] * m, q[5] * m, q[6] * m, q[7] * m), q[8]
end
-- игровая версия: 2.8 секунды проходят ту же сцену. Каждая фаза сжата по-своему, у удара скорость почти настоящая
function Track.warp(t)
	local W, M = Track.warps, Track.slopes
	t = math.clamp(t, 0, Track.play)
	local i = 1
	while i < #W - 1 and W[i + 1][1] <= t do
		i += 1
	end
	local x0, y0, x1, y1 = W[i][1], W[i][2], W[i + 1][1], W[i + 1][2]
	local h = x1 - x0
	local u = (t - x0) / h
	local v = 1 - u
	return y0 * (1 + 2 * u) * v * v + h * M[i] * u * v * v + y1 * u * u * (3 - 2 * u) + h * M[i + 1] * u * u * (u - 1)
end
return Track
