--!native
-- МЕСТО для Red Reckoning. Треснувшая равнина, скалы, башни, тучи, плиты и камни, которые поднимает и разбрасывает сила.
-- Плиты и камни считаются формулой от времени: сцену можно пустить с любой секунды, и она всегда одинаковая.
local Kit = require(script.Parent.Kit)
local Blob = require(script.Parent.Blob)
local World = { quality = 5, length = 10 }
local plates, stones, sky, red = {}, {}, {}, {}
local MIGHT = 1.4 -- удар рвёт землю во столько раз сильнее, чем в исходной сцене (слово владельца: намного мощнее)
local G = 9.8

local function turn(q)
	return Vector3.new(-q[1], q[3] or 0, q[2])
end
local function smooth(a, c, x)
	local k = math.clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
World.smooth = smooth

function World.load(show, parent, breathe)
	World.length = show.length
	local S = show.scale
	World.scale = S
	local NEON = Enum.Material.Neon
	for _, q in { "a", "b", "c", "d", "e", "f" } do
		local grey, hot = Kit.build("sky_" .. q, { material = NEON }, breathe).part, Kit.build("red_" .. q, { material = NEON }, breathe).part
		grey.Size, hot.Size = grey.Size / Kit.K, hot.Size / Kit.K -- небо не растёт вместе со сценой: деталь больше 2048 Roblox не даст
		grey.CFrame, hot.CFrame = CFrame.new(Kit.floor + (grey.CFrame.Position - Kit.floor) / Kit.K), CFrame.new(Kit.floor + (hot.CFrame.Position - Kit.floor) / Kit.K)
		grey.Parent, hot.Parent = parent, parent
		hot.Transparency = 1
		table.insert(sky, grey)
		table.insert(red, hot)
	end
	for _, q in show.lands do
		local part = Kit.build(q, {}, breathe).part
		part.CastShadow = q == "rocks0" or q == "tower0"
		part.Parent = parent
	end
	for i, d in show.plates do
		local kit = Kit.build("mv" .. i - 1, {}, breathe)
		kit.part.CastShadow, kit.part.Parent = true, parent
		plates[i] = {
			part = kit.part, mid = CFrame.new(kit.mid), base = turn(d.base) * S, rest = CFrame.fromAxisAngle(Vector3.new(-1, 0, 0), d.e[1]) * CFrame.fromAxisAngle(Vector3.zAxis, d.e[2]),
			dirb = turn(d.dirb), ax1 = turn(d.ax1), dirh = turn(d.dirh), axh = turn(d.axh), v0 = turn(d.v0) * S * MIGHT, side = Vector3.yAxis:Cross(turn(d.dirh)),
			kb = d.kb, kh = d.kh, up = d.up * S, tilt = d.tilt, w0 = d.w0, fly = d.fly, t0 = d.t0, t1 = d.t1, size = d.size * S,
		}
	end
	-- камни: путь каждого считаем один раз на 60 шагов в секунду
	local stock = {}
	for k = 0, 4 do
		stock[k] = Kit.build("deb" .. k, {}, breathe)
	end
	-- к камням сцены добавлены глыбы главного удара: они крупнее и летят дальше, вторая и третья волна вслед за первой
	local rng = Random.new(77)
	for i = 1, 90 do
		local a, wave = rng:NextNumber(0, math.pi * 2), i % 3
		local far, up = rng:NextNumber(2, 11), rng:NextNumber(5, 15)
		if math.cos(a) * 0.94 - math.sin(a) * 0.33 < -0.75 then -- в сторону камеры летит слабее
			far *= 0.4
		end
		table.insert(show.debris, {
			p = { math.cos(a) * rng:NextNumber(0.2, 1.4), -1.62 + math.sin(a) * rng:NextNumber(0.2, 1.4), 0.02 }, v = { math.cos(a) * far, math.sin(a) * far, up },
			ax = { rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1) }, w = rng:NextNumber(2, 9), s = rng:NextNumber(0.35, 1) ^ 2.4 * 0.62, t = 9 + wave * 0.14 + rng:NextNumber(0, 0.05), set = 23,
		})
	end
	for i, d in show.debris do
		local hang = d.set == 21
		local kit = stock[i % 5]
		local part = kit.part:Clone()
		local size = d.s
		part.Size = kit.size * size * Kit.K
		part.CastShadow = true
		local steps = math.floor((World.length + 0.2 - d.t) * 60)
		local path = buffer.create((steps + 1) * 16)
		local at, v, w, ang, dt = turn(d.p), turn(d.v), d.w, 0, 1 / 60
		local g, drag = G * (hang and 0.32 or 1), hang and 1.4 or 0.35
		for q = 0, steps do
			buffer.writef32(path, q * 16, at.X * S)
			buffer.writef32(path, q * 16 + 4, at.Y * S)
			buffer.writef32(path, q * 16 + 8, at.Z * S)
			buffer.writef32(path, q * 16 + 12, ang)
			v = v * (1 - drag * dt) - Vector3.new(0, g * dt, 0)
			at += v * dt
			if at.Y < size * 0.4 and v.Y < 0 then
				at = Vector3.new(at.X, size * 0.4, at.Z)
				v = Vector3.new(v.X * 0.45, v.Y * -0.28, v.Z * 0.45)
				w *= 0.5
			end
			ang += w * dt
		end
		stones[i] = { part = part, t = d.t, path = path, steps = steps, ax = turn(d.ax).Unit, parent = parent }
		if i % 20 == 0 then
			breathe()
		end
	end
	World.stock = stock
end

local function plateAt(e, t)
	local at, rot = e.base, e.rest
	if t > e.t0 and e.kb > 0 then
		local u = t - e.t0
		local q = (1 - math.exp(-u * 14)) * (1 - 0.55 * smooth(0.5, 1.6, u))
		at += e.dirb * (0.1 * World.scale * e.kb * q) + Vector3.new(0, e.up * 0.42 * q, 0)
		rot = CFrame.fromAxisAngle(e.ax1, -e.tilt * q) * rot
	end
	if t > e.t1 and e.kh > 0 then
		local u = t - e.t1
		if e.fly then
			at += e.v0 * u
			at = Vector3.new(at.X, math.max(at.Y - 0.5 * G * World.scale * u * u, e.size * 0.12 - 0.32), at.Z)
			rot = CFrame.fromAxisAngle(e.axh.Unit, e.w0 * math.min(u, 1.6)) * rot
		else
			local q = 1 - math.exp(-u * 13)
			at += e.dirh * (0.12 * World.scale * e.kh * q) + Vector3.new(0, 0.22 * World.scale * e.kh * q, 0)
			rot = CFrame.fromAxisAngle(e.side.Unit, -0.55 * e.kh * q) * rot
		end
	end
	return Kit.at(CFrame.new(at) * rot * e.mid)
end

local last = -1
function World.pose(t)
	local parts, cfs = {}, {}
	local fresh = t < last or last < 0
	for _, e in plates do
		local moving = t > e.t0 and t < e.t0 + 2.2 or t > e.t1 and t < e.t1 + 2.2
		if fresh or moving or e.busy then
			table.insert(parts, e.part)
			table.insert(cfs, plateAt(e, t))
		end
		e.busy = moving
	end
	for i, e in stones do
		local on = t >= e.t and (World.quality > 2 or i % 2 == 0)
		if on then
			local f = math.min((t - e.t) * 60, e.steps - 0.001)
			local a = math.floor(f)
			local u, o, f32, path = f - a, a * 16, buffer.readf32, e.path
			local c = o + 16
			local at = Vector3.new(f32(path, o) + (f32(path, c) - f32(path, o)) * u, f32(path, o + 4) + (f32(path, c + 4) - f32(path, o + 4)) * u, f32(path, o + 8) + (f32(path, c + 8) - f32(path, o + 8)) * u)
			table.insert(parts, e.part)
			table.insert(cfs, Kit.at(CFrame.new(at) * CFrame.fromAxisAngle(e.ax, f32(path, o + 12) + (f32(path, c + 12) - f32(path, o + 12)) * u)))
		end
		if on ~= (e.on or false) then
			e.on = on
			e.part.Parent = on and e.parent or nil
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	last = t
end
-- power 0..1: насколько небо налилось красным, dim: насколько оно темнее обычного
function World.sky(power, dim)
	local tr = math.clamp(1 - power, 0, 1)
	for i, part in red do
		part.Transparency = tr > 0.985 and 1 or tr
		local k = 1 - dim
		sky[i].Color = Color3.new(k, k, k)
	end
end
return World
