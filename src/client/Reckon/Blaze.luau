--!native
-- ЭФФЕКТЫ Red Reckoning. Всё нарисовано лентами и считается от времени t: пауза, замедление и любой FPS дают ту же картинку.
-- Дым, туман и огненные клубы делают частицы (картинки из Textures).
local Kit = require(script.Parent.Kit)
local Track = require(script.Parent.Hero)
local Ribbon = require(script.Parent.Ribbon)
local Fx = {}
local V3, C3 = Vector3.new, Color3.new
local TAU, N = math.pi * 2, 16
local sin, cos, clamp, exp, floor = math.sin, math.cos, math.clamp, math.exp, math.floor
local core, hot, ink, haze, white, spark, ember, edge
local eye, folder, bolts, hit = Vector3.zero, nil, nil, nil
local pts, wid = table.create(N), table.create(N)

local function smooth(a, c, x)
	local k = clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
local function rnd(i, k) -- постоянное случайное число для ленты i
	local v = sin(i * 127.1 + k * 311.7) * 43758.5453
	return v - floor(v)
end
local function ramp(list)
	return function(k)
		local f = k * (#list - 1)
		local i = math.min(floor(f), #list - 2)
		return list[i + 1]:Lerp(list[i + 2], f - i)
	end
end
-- завихрения: точку сносит плавно, соседние ленты сносит похоже, как в дыму
local function curl(q, t, f)
	local x, y, z = q.X * f, q.Y * f, q.Z * f
	return V3(sin(y * 1.7 + t * 2.3 + sin(z * 1.3 + t)) + 0.22 * sin(y * 3.3 - t * 3.1 + x), sin(z * 1.9 - t * 1.9 + sin(x * 1.5 - t * 1.3)) + 0.22 * sin(x * 3.6 + t * 2.7 + z), sin(x * 1.8 + t * 2.1 + sin(y * 1.1 + t * 0.7)) + 0.22 * sin(z * 3.4 - t * 2.5 + y))
end

local emit = {}
local TEX = { burst = "86228427108925", puff = "80726160372195", glow = "115487616549922", flame = "75032925288666", dirt = "104802176074132", jet = "76298472910276" }
local function seq(list)
	local out = {}
	for i, e in list do
		out[i] = NumberSequenceKeypoint.new(e[1], e[2])
	end
	return NumberSequence.new(out)
end
local function particles(name, tex, set)
	local part = Kit.calm(Instance.new("Part"))
	part.Name, part.Transparency = name, 1
	Kit.put(part, set.at or CFrame.identity, set.box or V3(1, 1, 1))
	local K = Kit.K
	local sizes = {}
	for i, q in set.Size.Keypoints do
		sizes[i] = NumberSequenceKeypoint.new(q.Time, q.Value * K)
	end
	set.Size = NumberSequence.new(sizes)
	set.Speed = NumberRange.new(set.Speed.Min * K, set.Speed.Max * K)
	set.box, set.at = nil, nil
	part.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Enabled, e.Rate = "rbxassetid://" .. TEX[tex], false, 0
	if tex == "flame" or tex == "burst" then
		e.FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
	end
	for k, v in set do
		e[k] = v
	end
	e.Parent = part
	emit[name] = { e = e, part = part, debt = 0 }
	return e
end

function Fx.load(show, parent, breathe)
	folder, bolts, hit = parent, show.bolts, V3(show.hit[1], show.hit[2], show.hit[3])
	Fx.hit = hit
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	core = Ribbon.new(parent, "core", 420, N, ramp({ C3(1, 0.86, 0.85), C3(1, 0.6, 0.6), C3(1, 0.3, 0.32) }), NEON)
	core.push = -0.07
	breathe()
	hot = Ribbon.new(parent, "hot", 600, N, ramp({ C3(1, 0.2, 0.22), C3(1, 0.09, 0.13), C3(0.72, 0.02, 0.06) }), NEON)
	breathe()
	haze = Ribbon.new(parent, "haze", 180, N, ramp({ C3(1, 0.08, 0.12), C3(0.9, 0.04, 0.08), C3(0.5, 0.01, 0.03) }), NEON, 0.74)
	haze.push = 0.3
	breathe()
	ink = Ribbon.new(parent, "ink", 180, N, ramp({ C3(0.05, 0.008, 0.012), C3(0.03, 0.006, 0.01), C3(0.02, 0.005, 0.008) }), SMOOTH)
	breathe()
	white = Ribbon.new(parent, "white", 60, N, ramp({ C3(0.95, 0.97, 1), C3(0.95, 0.97, 1) }), SMOOTH, 0.5)
	edge = Ribbon.new(parent, "edge", 60, N, ramp({ C3(1, 0.5, 0.5), C3(1, 0.16, 0.2), C3(0.8, 0.02, 0.06) }), NEON, 0.12)
	spark = Ribbon.new(parent, "spark", 540, 2, ramp({ C3(1, 0.56, 0.42), C3(1, 0.14, 0.1) }), NEON)
	ember = Ribbon.new(parent, "ember", 120, 2, ramp({ C3(1, 0.62, 0.25), C3(1, 0.36, 0.1) }), NEON)
	breathe()
	Fx.batches = { core, hot, haze, ink, white, edge, spark, ember }
	Fx.web, Fx.webglow = Kit.build("web", { material = SMOOTH }, breathe), Kit.build("webglow", { material = NEON, color = C3(0.62, 0.3, 0.34) }, breathe)
	for _, kit in { Fx.web, Fx.webglow } do
		kit.part.Transparency = 1
		kit.part.Parent = parent
	end

	local grey, warm = ColorSequence.new(Color3.fromRGB(120, 116, 116), Color3.fromRGB(58, 58, 62)), ColorSequence.new(Color3.fromRGB(126, 104, 104), Color3.fromRGB(58, 54, 58))
	local soft = seq({ { 0, 1, }, { 0.12, 0.62 }, { 0.5, 0.82 }, { 1, 1 } })
	local range = NumberRange.new
	particles("mist", "puff", { box = V3(70, 1, 34), at = CFrame.new(0, 1.2, 14), Color = ColorSequence.new(Color3.fromRGB(74, 80, 84)), Transparency = seq({ { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.88 }, { 1, 1 } }), Size = seq({ { 0, 7 }, { 1, 13 } }), Lifetime = range(5, 8), Speed = range(0.4, 1.2), SpreadAngle = Vector2.new(80, 80), Rotation = range(0, 360), RotSpeed = range(-8, 8), LightInfluence = 0.6 })
	particles("ring", "puff", { box = V3(7, 0.4, 7), at = CFrame.new(0, 0.5, 0), Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Color = warm, Transparency = soft, Size = seq({ { 0, 1.2 }, { 0.3, 3.6 }, { 1, 6 } }), Lifetime = range(0.9, 2), Speed = range(5, 12), Drag = 2.6, Acceleration = V3(0, 0.8, 0), Rotation = range(0, 360), RotSpeed = range(-40, 40), LightInfluence = 0.7, LightEmission = 0.05 })
	particles("dust", "puff", { box = V3(5, 0.4, 5), at = CFrame.new(0, 0.4, 1), Color = grey, Transparency = seq({ { 0, 1 }, { 0.2, 0.72 }, { 0.6, 0.82 }, { 1, 1 } }), Size = seq({ { 0, 2 }, { 1, 5.5 } }), Lifetime = range(1.4, 2.8), Speed = range(1, 3), SpreadAngle = Vector2.new(75, 75), Drag = 1, Rotation = range(0, 360), RotSpeed = range(-20, 20), LightInfluence = 0.8 })
	particles("boom", "puff", { box = V3(4, 1, 4), at = CFrame.new(hit + V3(0, 0.6, 0)), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 150, 110)), ColorSequenceKeypoint.new(0.12, Color3.fromRGB(104, 82, 80)), ColorSequenceKeypoint.new(1, Color3.fromRGB(38, 40, 44)) }), Transparency = seq({ { 0, 0.6 }, { 0.1, 0.25 }, { 0.5, 0.5 }, { 1, 1 } }), Size = seq({ { 0, 1.1 }, { 0.2, 3 }, { 1, 5.6 } }), Lifetime = range(1.1, 2.4), Speed = range(6, 26), SpreadAngle = Vector2.new(48, 48), Drag = 2.8, Acceleration = V3(0, 1.6, 0), Rotation = range(0, 360), RotSpeed = range(-35, 35), LightInfluence = 0.75 })
	particles("low", "puff", { box = V3(9, 0.5, 9), at = CFrame.new(hit + V3(0, 0.8, 0)), Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Color = grey, Transparency = seq({ { 0, 0.75 }, { 0.1, 0.3 }, { 0.5, 0.55 }, { 1, 1 } }), Size = seq({ { 0, 1.8 }, { 0.3, 4.4 }, { 1, 7 } }), Lifetime = range(1.2, 2.2), Speed = range(8, 20), Drag = 3, Acceleration = V3(0, 1, 0), Rotation = range(0, 360), RotSpeed = range(-30, 30), LightInfluence = 0.8 })
	-- дымный столб: поднимается из воронки и расползается шапкой
	particles("plume", "puff", { box = V3(2.6, 1, 2.6), at = CFrame.new(hit + V3(0, 1, 0)), Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(190, 92, 72)), ColorSequenceKeypoint.new(0.2, Color3.fromRGB(92, 76, 76)), ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 35, 40)) }), Transparency = seq({ { 0, 0.6 }, { 0.1, 0.08 }, { 0.6, 0.35 }, { 1, 1 } }), Size = seq({ { 0, 2 }, { 0.3, 5.5 }, { 1, 10 } }), Lifetime = range(1.4, 2.4), Speed = range(8, 24), SpreadAngle = Vector2.new(11, 11), Drag = 1.3, Acceleration = V3(0, 1.5, 0), Rotation = range(0, 360), RotSpeed = range(-45, 45), LightInfluence = 0.6 })
	particles("fire", "burst", { box = V3(11, 1, 11), at = CFrame.new(hit + V3(0, 1, 0)), Color = ColorSequence.new(C3(1, 0.9, 0.86), C3(0.8, 0.66, 0.62)), Transparency = seq({ { 0, 0.15 }, { 0.6, 0.3 }, { 1, 1 } }), Size = seq({ { 0, 0.9 }, { 0.3, 2.4 }, { 1, 3.4 } }), RotSpeed = range(-90, 90), Lifetime = range(0.45, 0.95), Speed = range(3, 10), SpreadAngle = Vector2.new(80, 80), Drag = 3, Rotation = range(0, 360), LightEmission = 0.35, LightInfluence = 0, Brightness = 1.3, ZOffset = 2.5 })
	particles("dirt", "dirt", { box = V3(2, 0.4, 2), at = CFrame.new(hit + V3(0, 1, 0)), Color = ColorSequence.new(Color3.fromRGB(70, 58, 56)), Transparency = seq({ { 0, 0 }, { 0.6, 0.2 }, { 1, 1 } }), Size = seq({ { 0, 3 }, { 0.4, 10 }, { 1, 13 } }), Lifetime = range(0.5, 0.9), Speed = range(4, 10), SpreadAngle = Vector2.new(24, 24), Drag = 2, LightInfluence = 0.7 })
	particles("blade", "flame", { box = V3(0.15, 0.4, 3.4), Color = ColorSequence.new(C3(1, 0.3, 0.32), C3(0.9, 0.06, 0.1)), Transparency = seq({ { 0, 0.6 }, { 0.5, 0.55 }, { 1, 1 } }), Size = seq({ { 0, 0.7 }, { 0.4, 1.5 }, { 1, 0.7 } }), Lifetime = range(0.22, 0.42), Speed = range(0.6, 1.6), SpreadAngle = Vector2.new(20, 20), Acceleration = V3(0, 4, 0), Rotation = range(-25, 25), LightEmission = 0.8, LightInfluence = 0, Brightness = 1, ZOffset = -0.1 })
	particles("jet", "jet", { box = V3(0.05, 0.05, 0.05), at = CFrame.new(hit + V3(0, 4.6, 0)), Color = ColorSequence.new(C3(1, 0.3, 0.3)), Transparency = seq({ { 0, 0.1 }, { 0.4, 0.4 }, { 1, 1 } }), Size = seq({ { 0, 9 }, { 0.2, 14 }, { 1, 16 } }), Lifetime = range(0.3, 0.3), Speed = range(0, 0), LightEmission = 1, LightInfluence = 0, Brightness = 1.5, ZOffset = 1.5 })
	-- мягкий свет: вспышки, зарево в тучах, глаза
	particles("flash", "glow", { Color = ColorSequence.new(C3(1, 0.22, 0.24)), Transparency = seq({ { 0, 0.25 }, { 0.3, 0.45 }, { 1, 1 } }), Size = seq({ { 0, 6 }, { 0.2, 24 }, { 1, 30 } }), Lifetime = range(0.45, 0.45), Speed = range(0, 0), LightEmission = 1, LightInfluence = 0, Brightness = 2 })
	particles("glare", "glow", { box = V3(0.05, 0.05, 0.05), Color = ColorSequence.new(C3(1, 0.1, 0.13)), Transparency = seq({ { 0, 1 }, { 0.3, 0.8 }, { 1, 1 } }), Size = NumberSequence.new(1.1), Lifetime = range(0.12, 0.16), Speed = range(0, 0), LightEmission = 1, LightInfluence = 0, LockedToPart = true, ZOffset = 0.4 })
	Fx.emit = emit
end

local function puff(name, count, at)
	local e = emit[name]
	if at then
		Kit.put(e.part, CFrame.new(at))
	end
	e.e:Emit(math.max(1, math.round(count * Fx.dense)))
end
-- частицы ровным потоком: сколько в секунду
local function flow(name, rate, dt)
	local e = emit[name]
	e.debt += rate * Fx.dense * dt
	local n = floor(e.debt)
	if n > 0 then
		e.debt -= n
		e.e:Emit(n)
	end
end

-- язык пламени: корень from(время) помнит, где был раньше, поэтому огонь тянется за движением
local function tongue(from, t, life, i, up, amp, width, freq, inside, outer)
	local rate = 1 / life
	local phase = (t * rate * 0.9 + rnd(i, 9)) % 1
	local grow = smooth(0, 0.3, phase) * (1 - smooth(0.6, 1, phase))
	if grow < 0.02 then
		return
	end
	for k = 1, N do
		local u = (k - 1) / (N - 1)
		local age = u * life * (0.55 + 0.45 * grow)
		local q = from(t - age * 0.22) -- тянется за движением, но не волосами
		local d = curl(q + V3(i * 0.6 / freq, -t * 1.6 - age * 1.5, i * 0.4 / freq), t * 1.3, freq)
		pts[k] = q + up * age + d * (amp * u * (0.35 + u))
		wid[k] = width * grow * (math.min(1, u * 5 + 0.25) * (1 - u) ^ 0.75) * (0.8 + 0.3 * sin(u * 8 - t * 16 + i * 2.1))
	end
	outer:draw(pts, wid, eye)
	if inside then
		for k = 1, N do
			wid[k] *= 0.42
			pts[k] += (eye - pts[k]).Unit * 0.02
		end
		inside:draw(pts, wid, eye)
	end
end

-- кольцо из нескольких лент подряд. at(a) место, w(a) толщина
local function circle(batch, parts, at, w, from, to)
	from, to = from or 0, to or TAU
	for q = 0, parts - 1 do
		for k = 1, N do
			local a = from + (to - from) * (q + (k - 1) / (N - 1)) / parts
			local j = q % 2 == 0 and k or N + 1 - k -- каждый второй кусок наоборот: цвет вдоль кольца без швов
			pts[j], wid[j] = at(a), w(a)
		end
		batch:draw(pts, wid, eye)
	end
end

local EYES = { V3(-0.28, -0.13, -0.7), V3(0.28, -0.13, -0.7) } -- от середины головы Korrag

local function eyes(t)
	local k = Track.face(t, 4)
	if k < 0.05 then
		return
	end
	local head = Track.index.head
	local near = clamp(3.6 / (eye - Track.point(t, head, EYES[1])).Magnitude, 0.45, 1)
	for side = 1, 2 do
		local s = side == 1 and -1 or 1
		local from = function(q)
			return Track.point(q, head, EYES[side])
		end
		local cf = Track.bone(t, head)
		local out, back = cf.RightVector * s, -cf.LookVector
		for i = 1, 8 do
			tongue(from, t, 0.4 + 0.14 * rnd(i, 3), i + side * 20, out * (0.42 + 0.4 * rnd(i, 1)) + V3(0, 0.05 + 0.6 * rnd(i, 2), 0) + back * 0.12, 0.06, (0.026 + 0.026 * rnd(i, 5)) * k / near ^ 0.7, 4, i % 4 == 0 and core or nil, hot)
		end
		tongue(from, t, 0.45, side * 33, out * 0.5 + V3(0, 0.4, 0) + back * 0.4, 0.08, 0.07 * k / near, 3, nil, haze)
		if t > 2.6 then
			tongue(from, t, 0.7, side * 41, out * 0.8 + V3(0, 0.9, 0) + back * 0.8, 0.16, 0.035, 2, nil, ink)
		end
		-- тонкий горизонтальный блик
		local at = from(t) + (eye - from(t)).Unit * 0.06
		for q = 1, N do
			local u = (q - 1) / (N - 1) * 2 - 1
			pts[q], wid[q] = at + out * (u * 0.14 * math.min(k, 1.1) / near ^ 0.5), 0.0045 * math.min(k, 1.1) / near ^ 0.5 * (1 - u * u)
		end
		core:draw(pts, wid, eye)
	end
end

-- искры на ветру: спокойный фон всю сцену
local function embers(t)
	for i = 1, 70 do
		local far = 3 + 26 * rnd(i, 1)
		local side = (rnd(i, 2) * 2 - 1) * (4 + far * 0.75)
		local rise = (rnd(i, 3) * 11 + t * (0.7 + 1.5 * rnd(i, 4))) % 11
		local q = V3(side + sin(t * 0.9 + i) * 0.5 - t * 0.35, rise, -4 + far + cos(t * 0.8 + i * 2) * 0.4)
		local d = V3(cos(t * 0.9 + i) * 0.5 - 0.35, 1.1, -sin(t * 0.8 + i * 2) * 0.3).Unit
		local s = (0.0011 + 0.0016 * rnd(i, 5) ^ 3) * (0.7 + 0.3 * sin(t * 13 + i * 5)) * (q - eye).Magnitude
		pts[1], pts[2], wid[1], wid[2] = q, q + d * s * (3 + 5 * rnd(i, 6)), s, s * 0.3
		ember:draw(pts, wid, eye)
	end
end

-- сноп искр: вылетели разом из точки, падают по дуге
local function burst(t, t0, at, count, speed, gravity, seed, life, size, flat)
	local u = t - t0
	if u < 0 or u > life * 1.3 then
		return
	end
	for i = 1, count do
		local L = life * (0.45 + 0.85 * rnd(i, seed + 1))
		if u < L then
			local a, h = rnd(i, seed + 2) * TAU, rnd(i, seed + 3)
			local v = speed * (0.35 + 0.8 * rnd(i, seed + 4))
			local d = V3(cos(a) * (1 - h * 0.75), h * 1.1 + flat, sin(a) * (1 - h * 0.75)).Unit * v
			local slow = (1 - exp(-u * 1.6)) / 1.6
			local now = at + d.Unit * 0.9 + d * slow - V3(0, 0.5 * gravity * u * u, 0)
			local go = d * exp(-u * 1.6) - V3(0, gravity * u, 0)
			if now.Y > 0.05 then
				local s = size * (0.5 + rnd(i, seed + 5)) * (1 - u / L) ^ 0.6
				pts[1], pts[2], wid[1], wid[2] = now, now - go * math.min(u, 0.06), s, s * 0.2
				spark:draw(pts, wid, eye)
			end
		end
	end
end

-- паутина за головой в крике
local function web(t)
	local k = smooth(1.28, 1.62, t) * (1 - smooth(1.93, 2.08, t))
	local a, c = Fx.web.part, Fx.webglow.part
	if k < 0.01 then
		a.Transparency, c.Transparency = 1, 1
		return
	end
	local head = Track.point(t, "head", Vector3.zero)
	local look = (head - eye).Unit
	local s = 1.5 * (0.35 + 0.55 * smooth(1.28, 1.95, t) + 0.6 * smooth(1.85, 2.08, t)) * (1 + 0.012 * sin(t * 31))
	local cf = CFrame.lookAt(head + look * 1.1, head + look * 4) * CFrame.Angles(0, 0, t * 0.25)
	Kit.put(a, cf * CFrame.new(Fx.web.mid * s), Fx.web.size * V3(s, s, 1))
	Kit.put(c, cf * CFrame.new(Fx.webglow.mid * s * 3) * CFrame.new(0, 0, -0.05), Fx.webglow.size * V3(s * 3, s * 3, 1)) -- зарево шире кадра: края не видно
	a.Transparency, c.Transparency = 0, 0.68
	-- красные клочья в дырах паутины
	for i = 1, 26 do
		local g = i / 26 * TAU + rnd(i, 1)
		local r0 = s * (0.7 + 1.5 * rnd(i, 2))
		local x, y = cf.RightVector, cf.UpVector
		local from = function(q)
			return head + look * 1.4 + (x * cos(g + (q - t) * 0.6) + y * sin(g + (q - t) * 0.6)) * r0
		end
		tongue(from, t, 0.4, i + 60, V3(0, 1.1, 0) + x * cos(g) * 0.8, 0.2, 0.09 * k, 1.6, i % 3 == 0 and core or nil, i % 2 == 0 and hot or haze)
	end
end

-- взрыв силы: огненная сфера, чёрные шипы, лучи
local function wake(t)
	local u = t - 2.04
	if u < 0 or u > 1.5 then
		return
	end
	local mid = V3(0, 3.1, 0)
	local look = (mid - eye).Unit
	local x = look:Cross(Vector3.yAxis).Unit
	local y = x:Cross(look)
	local radius = 0.8 + 4.1 * (1 - exp(-u * 13)) + u * 1.6
	local k = smooth(0, 0.05, u) * (1 - smooth(0.24, 0.5, u))
	if k > 0.12 then
		-- край сферы: рваное пламя внутрь
		local rim = function(a)
			return mid + (x * cos(a) + y * sin(a)) * radius * (1 + 0.012 * sin(a * 9 + t * 30) + 0.01 * sin(a * 23 - t * 41))
		end
		circle(hot, 6, rim, function(a)
			return (0.1 + 0.05 * sin(a * 7 + t * 23) + 0.04 * sin(a * 17 - t * 31)) * k
		end)
		circle(core, 6, rim, function(a)
			return math.max(0, 0.035 + 0.03 * sin(a * 11 - t * 27)) * k
		end)
		for pass = 1, 4 do
			circle(haze, 6, function(a)
				return mid + (x * cos(a) + y * sin(a)) * radius * (1 - 0.035 * pass)
			end, function(a)
				return (0.12 + 0.2 * pass + 0.08 * sin(a * 9 + pass * 2 + t * 19)) * k
			end)
		end
		for i = 1, 120 do
			local a = (i + rnd(i, 7)) / 120 * TAU
			local long = radius * (0.08 + 0.3 * rnd(i, 8) * (0.7 + 0.3 * sin(t * 40 + i))) * k
			local dir = x * cos(a) + y * sin(a)
			local side = y * cos(a) - x * sin(a)
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				pts[q] = mid + dir * (radius - long * f) + side * (sin(f * 5 + i * 1.7 + t * 25) * 0.14 * f * radius * 0.25)
				wid[q] = 0.075 * k * (1 - f) ^ 0.8
			end
			(i % 3 == 0 and core or hot):draw(pts, wid, eye)
		end
	end
	-- лучи и чёрные шипы из середины
	local g = smooth(0, 0.09, u) * (1 - smooth(0.42, 1.1, u))
	mid += look * 1.3
	if g > 0.01 then
		for i = 1, 54 do
			local a = i / 54 * TAU + rnd(i, 3) * 0.2
			if sin(a) > -0.45 then
				local dir = (x * cos(a) + y * (sin(a) + 0.25) + look * rnd(i, 4) * 0.6).Unit
				local r0, r1 = 0.8 + u * 4, radius * (0.45 + 0.6 * rnd(i, 5)) * g + u * 3
				for q = 1, N do
					local f = (q - 1) / (N - 1)
					pts[q] = mid + dir * (r0 + (r1 - r0) * f)
					wid[q] = 0.05 * g * sin(f * math.pi) * (0.4 + rnd(i, 6))
				end
				(i % 4 == 0 and core or hot):draw(pts, wid, eye)
			end
		end
		for i = 1, 36 do
			local a = i / 36 * TAU + rnd(i, 13) * 0.24
			if sin(a) > -0.3 then
				local dir = (x * cos(a) * 1.1 + y * (sin(a) + 0.2) + look * (rnd(i, 14) - 0.1) * 0.7).Unit
				local r1 = radius * (0.85 + 0.65 * rnd(i, 15)) * smooth(0, 0.1, u)
				for q = 1, N do
					local f = (q - 1) / (N - 1)
					pts[q] = mid + dir * (0.5 + r1 * f) + curl(dir * 3 + V3(i, f * 3, 0), t * 0.8, 1) * (0.1 + 0.5 * u) * f
					wid[q] = 0.17 * g * (1 - f) ^ 0.8 * smooth(0, 0.25, f) * (0.35 + 0.8 * rnd(i, 16)) * (1 + 0.6 * sin(f * 26 + i * 3))
				end
				ink:draw(pts, wid, eye)
			end
		end
		-- пламя от земли вокруг ног
		for i = 1, 20 do
			local a, r0 = rnd(i, 21) * TAU, 0.5 + 1.6 * rnd(i, 22) + u * 1.5
			local at = V3(cos(a) * r0, 0.1, sin(a) * r0)
			tongue(function()
				return at
			end, t, 0.34, i + 90, V3(cos(a) * 1.6, 3.5 + 5 * rnd(i, 23), sin(a) * 1.6), 0.5, 0.16 * g * (1 - smooth(0.22, 0.5, u)), 1.2, i % 2 == 0 and core or nil, hot)
		end
	end
	-- дымное кольцо поднимается, под ним ходят чёрно-красные обручи
	local w = smooth(0.12, 0.3, u) * (1 - smooth(0.62, 0.95, u))
	if w > 0.01 then
		local r1, h = 6.2 + 2.4 * smooth(0.1, 0.8, u), 2.4 + 4.2 * smooth(0.1, 0.7, u)
		for pass = 0, 2 do
			circle(white, 8, function(a)
				return V3(cos(a) * (r1 + pass * 0.16), h + 0.18 * sin(a * 2 + t * 3 + pass) + pass * 0.13, sin(a) * (r1 + pass * 0.16))
			end, function(a)
				return w * (0.06 + 0.055 * sin(a * 3 + pass * 2 + t * 5))
			end)
		end
	end
	local o = smooth(0.24, 0.42, u) * (1 - smooth(0.85, 1.2, u))
	if o > 0.15 then
		for pass = 0, 5 do
			local r1 = 3.4 + pass * 0.5 + 1.4 * smooth(0.3, 1.3, u)
			local h = 2.5 + 0.34 * sin(pass * 2.4) + 0.5 * u
			local tilt, spin = 0.11 * sin(pass * 1.7), t * (3.2 - pass * 0.3) + pass * 1.3
			local dark = pass % 2 == 0
			circle(dark and ink or hot, 6, function(a)
				local b1 = a + spin
				return V3(cos(b1) * r1, h + sin(b1 + pass) * r1 * tilt + 0.12 * sin(b1 * 3 + t * 4), sin(b1) * r1)
			end, function(a)
				return o * (dark and 0.1 or 0.06) * math.max(0, 0.5 + 0.6 * sin(a * 2 + pass) + 0.3 * sin(a * 7 + pass * 3)) * smooth(0, 0.5, a) * (1 - smooth(TAU - 0.5, TAU, a))
			end)
		end
	end
	burst(t, 2.05, mid + look * 0.6, 170, 30, 5, 40, 1.15, 0.03, 0.2)
end

-- аура на теле: чёрная копоть с плеч и редкие красные языки
local function aura(t)
	local k = Track.face(t, 5)
	if k < 0.08 then
		return
	end
	local back = { { "head", V3(0, 0.7, 0.3) }, { "armL", V3(0, 0.4, 0.2) }, { "armR", V3(0, 0.4, 0.2) }, { "torso", V3(0, 0.9, 0.6) }, { "foreL", V3(0, 0, 0.2) } }
	for i = 1, 26 do
		local e = back[i % 5 + 1]
		local j = e[1]
		local place = e[2] + V3(rnd(i, 1) - 0.5, rnd(i, 2) * 0.5 - 0.1, rnd(i, 3) * 0.35) * 1.1
		local from = function(q)
			return Track.point(q, j, place)
		end
		tongue(from, t, 0.7, i + 200, V3((rnd(i, 4) - 0.5) * 0.9, 1.7, 0.6), 0.26, (i % 3 == 0 and 0.045 or 0.06) * k, 1.3, nil, i % 3 == 0 and hot or ink)
	end
end

-- огонь на мече
local function sword(t)
	local k = Track.face(t, 6)
	if k < 0.03 then
		return
	end
	local fast = (Track.sword(t).Position - Track.sword(t - 0.03).Position).Magnitude / 0.03
	local life = math.min(0.4, 2.2 / math.max(fast, 1)) -- язык не длиннее полутора стадов, как бы быстро ни шёл клинок
	for i = 1, 112 do
		local z = 1 + 3.9 * rnd(i, 1)
		local low = i % 5 < 2
		local place = V3((rnd(i, 3) - 0.5) * 0.06, low and -0.42 or 0.3, z)
		local from = function(q)
			return Track.sword(q) * place
		end
		local cf = Track.sword(t)
		local up = V3(0, 1.5 + 3.6 * rnd(i, 4) ^ 2, 0) + cf.LookVector * -(0.3 + 1.7 * rnd(i, 5))
		if low then
			up = up * 0.35 + cf:VectorToWorldSpace(V3(0, -0.9 + 0.6 * smooth(6, 6.6, t), 0.5)) -- меч над головой: огонь не закрывает лицо
		end
		tongue(from, t, life * (0.7 + 0.7 * rnd(i, 2)), i + 300, up, 0.26, (0.085 + 0.16 * rnd(i, 6) ^ 2) * k, 1.9, i % 5 < 2 and core or nil, hot)
		if i % 6 == 0 then
			tongue(from, t, life * 1.1, i + 400, up, 0.2, 0.5 * k, 1.6, nil, haze)
		end
		if i % 3 == 0 then
			tongue(from, t, life * 1.7, i + 500, up * 1.05, 0.42, (0.02 + 0.04 * rnd(i, 7)) * k, 1.7, nil, ink)
		end
	end
	-- кромка клинка раскалена
	for _, y in { -0.44, 0.3 } do
		local cf = Track.sword(t)
		for q = 1, N do
			local f = (q - 1) / (N - 1)
			pts[q] = cf * V3(0, y + 0.02 * sin(q * 2.3), 0.85 + 4.05 * f)
			wid[q] = 0.022 * k * (0.7 + 0.5 * sin(f * 19 - t * 14)) * (1 - f ^ 8)
		end
		hot:draw(pts, wid, eye)
	end
	-- разряды перескакивают по клинку
	if t > 5.3 and t < 8.9 then
		local step = floor(t * 15)
		for i = 1, 3 do
			local s = step * 7 + i * 31
			if rnd(s, 1) < 0.62 then
				local z0 = 0.9 + 2.2 * rnd(s, 2)
				local z1, high = z0 + 0.8 + 1.2 * rnd(s, 3), (rnd(s, 4) - 0.35) * 1.5
				local cf = Track.sword(t)
				local fade = 1 - (t * 15 % 1) * 0.6
				for q = 1, N do
					local f = (q - 1) / (N - 1)
					pts[q] = cf * V3((rnd(s + q, 5) - 0.5) * 0.16, high * sin(f * math.pi) + (rnd(s + q, 6) - 0.5) * 0.18, z0 + (math.min(z1, 4.4) - z0) * f)
					wid[q] = 0.045 * fade * (0.4 + 0.6 * sin(f * math.pi))
				end
				hot:draw(pts, wid, eye)
				for q = 1, N do
					wid[q] *= 0.45
				end
				core:draw(pts, wid, eye)
			end
		end
	end
end

-- молнии вдали. az считаем от того, куда смотрела камера в миг удара
local function path(s, from, to, jag, into, wide, fade)
	for q = 0, into - 1 do
		for k = 1, N do
			local n = q * (N - 1) + k
			local f = (n - 1) / (into * (N - 1))
			local j = q % 2 == 0 and k or N + 1 - k
			local w = sin(math.min(1, f * 8, (1 - f) * 8 + 0.15) * math.pi / 2)
			local function knot(step, seed)
				local a = n / step
				local i, u = floor(a), a % 1
				return V3(rnd(s, i + seed) * (1 - u) + rnd(s, i + 1 + seed) * u - 0.5, (rnd(s, i + seed + 9) * (1 - u) + rnd(s, i + 10 + seed) * u - 0.5) * 0.8, 0)
			end
			local bend = (knot(7, 0) * 0.62 + knot(3, 100) * 0.24 + knot(1, 200) * 0.06) * jag * w
			pts[j] = from:Lerp(to, f) + bend
			wid[j] = wide * (1 - 0.62 * f) * fade
		end
		haze:draw(pts, (function()
			local out = table.create(N)
			for k = 1, N do
				out[k] = wid[k] * 5
			end
			return out
		end)(), eye)
		hot:draw(pts, wid, eye)
		for k = 1, N do
			wid[k] *= 0.5
		end
		core:draw(pts, wid, eye)
	end
end
Fx.path = path
Fx.flash = 0
local function storm(t)
	Fx.flash = 0
	for i, e in bolts do
		local u = t - e[1]
		local L = 0.46
		if u >= 0 and u < L then
			local cf = Track.camera(e[1])
			local yaw = math.atan2(cf.LookVector.X, cf.LookVector.Z)
			local dir = function(az, far)
				local a = yaw - math.rad(az)
				return V3(sin(a) * far, 0, cos(a) * far) + V3(cf.X, 0, cf.Z)
			end
			local far = 250
			local flat = e[3] < 30
			local at = dir(e[2] * 0.62, far) + V3(0, flat and 34 or e[3] * 0.95, 0)
			local to = dir(e[4] * 0.62 + (rnd(i, 1) - 0.5) * 5, far) + V3(0, flat and 26 or 0, 0)
			-- две вспышки подряд, потом гаснет
			local flick = u < 0.05 and 1 or u < 0.09 and 0.35 or u < 0.2 and 1 or (1 - (u - 0.2) / (L - 0.2)) ^ 1.3
			local s = i * 13 + (u < 0.07 and 0 or 5)
			local power = e[5]
			path(s, at, to, flat and 17 or 19, flat and 4 or 3, 0.75 * power, flick)
			for q = 1, 5 do
				local f = 0.15 + 0.7 * rnd(s, 30 + q)
				local a = at:Lerp(to, f)
				local out = (rnd(s, 40 + q) - 0.5) * 2
				local c = a + (dir(90, 1) - V3(cf.X, 0, cf.Z)) * (out * 34) 
				path(s + q * 17, a, V3(c.X, a.Y * (0.25 + 0.5 * rnd(s, 60 + q)), c.Z), 9, 1, 0.42 * power, flick)
			end
			Fx.flash = math.max(Fx.flash, flick * power)
			Fx.flashAt = at
			if Fx.boltSeen ~= i then
				Fx.boltSeen = i
			end
		end
	end
end

-- след клинка в ударе
local function slash(t)
	local k = smooth(8.62, 8.8, t) * (1 - smooth(9.02, 9.16, t))
	if k < 0.01 then
		return
	end
	local a, c = table.create(N), table.create(N)
	for i = 1, 11 do
		local z0 = 1.2 + 3.3 * rnd(i, 1)
		local z1 = math.min(4.95, z0 + 0.25 + 0.9 * rnd(i, 2))
		local long = (0.09 + 0.11 * rnd(i, 3)) * k
		if i <= 3 then
			z0, z1, long = 3.4 + i * 0.3, 4.95, 0.2 * k
		end
		for q = 1, N do
			local f = (q - 1) / (N - 1)
			local cf = Track.sword(math.min(t, 9.0) - long * f)
			local m = (z0 + z1) / 2
			local h = (z1 - z0) / 2 * (1 - f) ^ 0.6
			a[q], c[q] = cf * V3(0, -0.3, m - h), cf * V3(0, -0.3, m + h)
		end
		edge:sheet(a, c, true)
	end
end

-- удар: столб света, шипы, кольца, искры
local function strike(t)
	local u = t - 9.0
	if u < 0 then
		return
	end
	local k = 1 - smooth(0.4, 0.95, u)
	if k > 0 then
		local tall = 130 * smooth(0, 0.05, u)
		for pass, b1 in { haze, hot, core } do
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				pts[q] = hit + V3(sin(f * 9 + t * 50) * 0.05, tall * f ^ 2.6, 0) + (eye - hit) * 0.12
				wid[q] = ({ 3.4, 1.05, 0.55 })[pass] * k ^ 1.5 * (1 + 0.2 * sin(f * 30 - t * 90)) * (1 + 1.4 * (1 - f) ^ 6)
			end
			b1:draw(pts, wid, eye)
			if pass == 1 then
				b1:draw(pts, wid, eye)
			end
		end
	end
	local g = smooth(0, 0.05, u) * (1 - smooth(0.45, 1.15, u))
	if g > 0.01 then
		for i = 1, 60 do
			local a, h = i / 60 * TAU + rnd(i, 61) * 0.3, 0.45 + 1.3 * rnd(i, 62)
			local dir = V3(cos(a), h, sin(a)).Unit
			local long = (8 + 13 * rnd(i, 63)) * smooth(0, 0.08, u) * (1 + u * 0.3)
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				pts[q] = hit + dir * (0.4 + long * f) + curl(dir * 4, 0, 1) * 0.25 * f * f
				wid[q] = (0.2 + 0.62 * rnd(i, 64) ^ 2) * g * (1 - f) ^ 0.9 * smooth(-0.05, 0.22, f) * (1 + 0.45 * sin(f * 24 + i * 3))
			end
			ink:draw(pts, wid, eye)
			-- раскалённая кромка за шипом
			for q = 1, N do
				pts[q] -= (eye - pts[q]).Unit * 0.25
				wid[q] = wid[q] * 1.1 + 0.05 * g * (1 - (q - 1) / (N - 1))
			end
			hot:draw(pts, wid, eye)
		end
		for i = 1, 90 do
			local a, h = i / 90 * TAU + rnd(i, 71), 0.35 + 1.8 * rnd(i, 72)
			local dir = V3(cos(a), h, sin(a)).Unit
			local long = (5 + 15 * rnd(i, 73)) * smooth(0, 0.07, u)
			local r0 = u * 13
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				pts[q] = hit + dir * (0.3 + r0 + long * f)
				wid[q] = 0.085 * g ^ 1.6 * sin(f * math.pi * 0.92 + 0.12) * (0.5 + rnd(i, 74))
			end
			(i % 3 == 0 and core or hot):draw(pts, wid, eye)
		end
	end
	-- кольца света тремя волнами: рваные, с хвостами
	for pass = 0, 4 do
		local q0 = u - ({ 0, 0.04, 0.16, 0.2, 0.32 })[pass + 1]
		local r = smooth(0, 0.03, q0) * (1 - smooth(0.42, 0.72, q0))
		if r > 0.01 then
			local far = 1.5 + 9.5 * (1 - exp(-q0 * 9)) + q0 * 5
			local h = 0.9 + pass * 1.1 + q0 * (5 + pass * 2)
			local at = function(a)
				return hit + V3(cos(a) * far, h + sin(a * 2 + pass * 2 + t * 6) * 0.25 + sin(a + pass) * 0.5 * pass, sin(a) * far)
			end
			local w = function(a)
				return math.max(0.02, 0.2 + 0.15 * sin(a * 3 + pass * 2 - t * 11) + 0.08 * sin(a * 8 + t * 17)) * r
			end
			circle(haze, 6, at, function(a)
				return w(a) * 2.3
			end)
			circle(hot, 8, at, w)
			circle(core, 8, at, function(a)
				return w(a) * 0.42
			end)
		end
	end
	burst(t, 9.0, hit + V3(0, 0.4, 0), 260, 50, 24, 80, 1.7, 0.055, 0.5)
	burst(t, 9.06, hit + V3(0, 0.6, 0), 90, 24, 16, 140, 1.8, 0.07, 0.9)
	burst(t, 9.28, hit + V3(0, 0.6, 0), 150, 42, 24, 180, 1.6, 0.05, 0.8)
end

-- перед ударом: сила стекается в меч, молнии бьют прямо в клинок
local function gather(t)
	local k = smooth(8.3, 8.75, t) * (1 - smooth(8.94, 9.0, t))
	if k < 0.02 then
		return
	end
	local tip = Track.sword(t) * V3(0, 0, 3.6)
	for i = 1, 46 do
		local ph = (t * 2.6 + rnd(i, 201)) % 1
		local a, h = rnd(i, 202) * TAU, rnd(i, 203) * 2 - 0.7
		local d = V3(cos(a), h, sin(a)).Unit
		local far = (1 - ph) ^ 1.6 * (5 + 7 * rnd(i, 204))
		for q = 1, N do
			local f = (q - 1) / (N - 1)
			local r = far + f * 2.4 * (0.3 + 1 - ph)
			local turn = r * 0.16
			pts[q] = tip + V3(d.X * cos(turn) - d.Z * sin(turn), d.Y, d.X * sin(turn) + d.Z * cos(turn)) * r
			wid[q] = 0.05 * k * smooth(0, 0.25, ph) * (1 - f)
		end
		(i % 3 == 0 and core or hot):draw(pts, wid, eye)
	end
	local step = floor(t * 14)
	for i = 1, 3 do
		local s = step * 5 + i * 71
		if rnd(s, 1) < 0.75 then
			local up = tip + V3((rnd(s, 2) - 0.5) * 34, 46, (rnd(s, 3) - 0.3) * 30)
			Fx.path(s, up, tip, 7, 2, 0.16 * k, 1 - (t * 14 % 1) * 0.5)
		end
	end
end

-- после удара: земля лопается лучами до горизонта, из трещин бьёт огонь, купол силы раздувается
local rents
local function ruin(t)
	local u = t - 9.0
	if u < 0 then
		return
	end
	if not rents then
		rents = {}
		for i = 1, 16 do
			local a = i / 16 * TAU + rnd(i, 220) * 0.3
			local line, at = {}, hit
			for q = 1, N * 2 - 1 do
				line[q] = V3(at.X, 0.16, at.Z)
				a += (rnd(i * 40 + q, 221) - 0.5) * 0.75
				at += V3(cos(a), 0, sin(a)) * (0.8 + 1.1 * rnd(i, 222))
			end
			rents[i] = line
		end
	end
	local run, cool = smooth(0, 0.22, u), 1 - smooth(0.9, 2.2, u)
	local L, R = table.create(N), table.create(N)
	for i, line in rents do
		for part = 0, 1 do
			for pass, e in { { hot, 1 }, { core, 0.42 } } do
				for q = 1, N do
					local n = part * (N - 1) + q
					local f = (n - 1) / (N * 2 - 2)
					local p0, p1 = line[math.max(1, n - 1)], line[math.min(#line, n + 1)]
					local side = (p1 - p0):Cross(Vector3.yAxis)
					side = side.Magnitude > 0.001 and side.Unit or Vector3.xAxis
					local w = f < run and (0.34 * (1 - f) ^ 0.7 + 0.05) * e[2] * (0.25 + 0.75 * cool) * (0.7 + 0.5 * sin(n * 2.7 + i)) * smooth(0, 0.1, run - f) or 0
					local lift = V3(0, pass * 0.03, 0)
					L[q], R[q] = line[n] + lift - side * w, line[n] + lift + side * w
				end
				e[1]:sheet(L, R)
			end
		end
	end
	-- гейзеры огня вдоль трещин: первая волна рядом, дальше всё шире
	for i = 1, 40 do
		local far = rnd(i, 231)
		local t1 = u - 0.08 - 0.55 * far
		local k = smooth(0, 0.07, t1) * (1 - smooth(0.25, 0.75, t1))
		if k > 0.02 then
			local line = rents[i % 16 + 1]
			local at = line[2 + floor(far * (#line - 3))]
			tongue(function()
				return at
			end, t, 0.4, i + 700, V3((rnd(i, 232) - 0.5) * 6, 12 + 20 * rnd(i, 233), (rnd(i, 234) - 0.5) * 6), 0.7, (0.24 + 0.24 * rnd(i, 235)) * k, 0.7, core, hot)
		end
	end
	-- КУПОЛ: край шара силы, как в пробуждении, только вдвое больше
	local k = smooth(0, 0.04, u) * (1 - smooth(0.3, 0.62, u))
	if k > 0.1 then
		local mid = hit + V3(0, 0.5, 0)
		local look = (mid - eye).Unit
		local x = look:Cross(Vector3.yAxis).Unit
		local y = x:Cross(look)
		local radius = 1.5 + 7.6 * (1 - exp(-u * 11)) + u * 3
		local rim = function(a)
			return mid + (x * cos(a) + y * math.max(-0.05, sin(a))) * radius * (1 + 0.014 * sin(a * 9 + t * 30))
		end
		circle(hot, 6, rim, function(a)
			return (0.2 + 0.1 * sin(a * 7 + t * 23)) * k
		end, 0, math.pi)
		circle(core, 6, rim, function(a)
			return (0.08 + 0.05 * sin(a * 11 - t * 27)) * k
		end, 0, math.pi)
		circle(haze, 6, function(a)
			return mid + (x * cos(a) + y * sin(a)) * radius * 0.9
		end, function()
			return 0.9 * k
		end, 0, math.pi)
		for i = 1, 70 do
			local a = (i + rnd(i, 7)) / 70 * math.pi
			local dir, side = x * cos(a) + y * sin(a), y * cos(a) - x * sin(a)
			local long = radius * (0.1 + 0.3 * rnd(i, 8)) * k
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				pts[q] = mid + dir * (radius - long * f) + side * (sin(f * 5 + i * 1.7 + t * 25) * 0.05 * f * radius)
				wid[q] = 0.11 * k * (1 - f) ^ 0.8
			end
			(i % 3 == 0 and core or hot):draw(pts, wid, eye)
		end
	end
	-- вихрь вокруг столба света
	local s = 1 - smooth(0.4, 0.95, u)
	if s > 0.02 then
		for i = 1, 8 do
			for q = 1, N do
				local f = (q - 1) / (N - 1)
				local a = i / 8 * TAU + f * 5 - t * 16
				local r = (1.1 + 1.6 * f) * (1 + u * 2)
				pts[q] = hit + V3(cos(a) * r, f * 22 * smooth(0, 0.12, u), sin(a) * r)
				wid[q] = 0.16 * s * sin(f * math.pi * 0.9 + 0.2)
			end
			(i % 2 == 0 and core or hot):draw(pts, wid, eye)
		end
	end
end

-- разовые выбросы частиц: { секунда, что }
local EVENTS = {
	{ 0.0, function() puff("mist", 30) end },
	{ 2.05, function() puff("flash", 1, V3(0, 3, 1.4)) end },
	{ 2.08, function() puff("ring", 46) end },
	{ 2.2, function() puff("ring", 22) end },
	{ 9.0, function()
		puff("flash", 6, hit + V3(0, 2, 0))
		puff("dirt", 9)
		puff("jet", 3)
		puff("fire", 80)
	end },
	{ 9.03, function()
		puff("boom", 90)
		puff("plume", 44)
		puff("low", 90)
	end },
	{ 9.14, function()
		puff("flash", 3, hit + V3(0, 3, 0))
		puff("jet", 2)
		puff("dirt", 6)
		puff("fire", 70)
		puff("boom", 40)
	end },
	{ 9.28, function()
		puff("flash", 3, hit + V3(0, 4, 0))
		puff("jet", 2)
		puff("dirt", 6)
		puff("fire", 60)
		puff("low", 30)
	end },
}
local next_ = 1
function Fx.reset()
	next_, Fx.boltSeen = 1, nil
	for _, e in emit do
		e.debt = 0
		e.e:Clear()
	end
end
function Fx.step(t, dt, camera, live, pace)
	eye = camera
	if pace and pace ~= Fx.pace then -- замедление: частицы замедляются вместе со сценой
		Fx.pace = pace
		for _, e in emit do
			e.e.TimeScale = pace
		end
	end
	if live then
		while EVENTS[next_] and t >= EVENTS[next_][1] do
			EVENTS[next_][2]()
			next_ += 1
		end
		flow("mist", 5, dt)
		if t > 2.2 and t < 4.6 then
			flow("dust", 16 * (1 - smooth(3.2, 4.6, t)), dt)
		end
		if t > 9.3 then
			flow("boom", 40 * (1 - smooth(10.4, 11.3, t)), dt)
			flow("plume", 60 * (1 - smooth(10.4, 11.3, t)), dt)
			flow("low", 55 * (1 - smooth(10.2, 11.2, t)), dt)
			flow("fire", 60 * (1 - smooth(10, 10.9, t)), dt)
		end
		if Track.face(t, 6) > 0.1 then
			Kit.put(emit.blade.part, Track.sword(t) * CFrame.new(0, 0.15, 2.9))
			flow("blade", 120 * Track.face(t, 6), dt)
		end
		if Track.face(t, 4) > 0.2 then
			local at = Track.point(t, Track.index.head, (EYES[1] + EYES[2]) / 2)
			Kit.put(emit.glare.part, CFrame.new(at))
			flow("glare", 14, dt)
		end
	end
	embers(t)
	eyes(t)
	web(t)
	wake(t)
	aura(t)
	sword(t)
	storm(t)
	slash(t)
	gather(t)
	strike(t)
	ruin(t)
	for _, q in Fx.batches do
		q:flush()
	end
end
Fx.dense = 1
return Fx
