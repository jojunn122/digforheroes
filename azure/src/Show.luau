--!native
-- СПОСОБНОСТЬ AZURE CATACLYSM целиком: тело, земля, камни, энергия, дым, свет, экран. Всё считается от одного времени t (контроллер таймлайна).
-- Самостоятельный модуль: Show.load(папка с данными, куда класть, breathe), потом Show.cinema(место) или Show.cast(место, момент сервера, дальность).
-- В чужие способности, свет и скрипты не лезет: свои эффекты экрана выключает, когда сцена кончилась.
local Lighting = game:GetService("Lighting")
local Blob, Kit, Core, Ribbons, Track = require(script.Parent.Blob), require(script.Parent.Kit), require(script.Parent.Core), require(script.Parent.Ribbons), require(script.Parent.Track)
local Show = { dense = 1, level = 5, calm = false, still = false } -- calm: меньше вспышек, still: без сильной тряски
local folder, T, show
local hero, plates, rocks, copies, emit, lamps = {}, {}, {}, {}, {}, {}
local tone, bloom, blur, depth
local V3, C3 = Vector3.new, Color3.new
local exp, clamp, floor = math.exp, math.clamp, math.floor
local function smooth(a, c, x)
	local k = clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end
Show.smooth = smooth

local SMOKE, SPARK = "rbxassetid://80726160372195", "rbxassetid://115487616549922"
local function seq(list)
	local out = {}
	for i, e in list do
		out[i] = NumberSequenceKeypoint.new(e[1], e[2])
	end
	return NumberSequence.new(out)
end
local function particles(name, box, set)
	local part = Kit.calm(Instance.new("Part"))
	part.Name, part.Size, part.Transparency = name, box, 1
	part.Parent = folder
	local e = Instance.new("ParticleEmitter")
	e.Texture, e.Enabled, e.Rate = set.glow and SPARK or SMOKE, false, 0
	set.glow = nil
	for k, v in set do
		e[k] = v
	end
	e.Parent = part
	emit[name] = { e = e, part = part, debt = 0 }
end
local function lamp(name, kind, color, range, shadow)
	local part = Kit.calm(Instance.new("Part"))
	part.Name, part.Transparency, part.Size = "Lamp", 1, Vector3.one * 0.2
	part.Parent = folder
	local l = Instance.new(kind)
	l.Color, l.Range, l.Shadows, l.Brightness = color, range, shadow or false, 0
	l.Parent = part
	lamps[name] = { part = part, light = l }
end

function Show.load(data, parent, breathe, arena)
	folder = parent
	Blob.load(data, breathe)
	show = Blob.json("show")
	T = show.T
	Show.T, Show.info = T, show
	Track.load(show)
	local function V(p)
		return vector.create(p[1], p[2], p[3])
	end
	local d = Track.points
	d.hit, d.ball, d.boom, d.R, d.cracks = V(show.hit), V(show.ball), V(show.boom), show.R, show.cracks
	for _, c in d.cracks do
		for i, p in c.pts do
			c.pts[i] = V(p)
		end
	end
	Core.bind(d, T)
	for _, e in show.hero do
		local kit = Kit.build(e[1], e[3] and Enum.Material.Neon or Enum.Material.SmoothPlastic, breathe)
		kit.part.CastShadow = true
		if e[3] then -- янтарь героя: прежний цвет
			kit.part.Transparency = 0
		end
		table.insert(hero, { part = kit.part, mid = CFrame.new(kit.mid), bone = e[2] })
	end
	if arena then -- площадка тестового места
		for _, n in show.ground do
			local part = Kit.build(n, string.sub(n, 1, 3) == "sky" and Enum.Material.Neon or Enum.Material.Slate, breathe).part
			part.CastShadow = string.sub(n, 1, 5) == "crags"
			part.Parent = folder
		end
	end
	for j = 1, show.plates do
		local kit = Kit.build("plate" .. j - 1, Enum.Material.Slate, breathe)
		local mid, home = CFrame.new(kit.mid), Track.solid(0, j)
		local top = 0
		for k = 0, 40 do -- насколько плита вообще двигается: в игровой версии нужны только заметные
			local cf = Track.solid(2.2 + k * 0.2, j)
			top = math.max(top, cf.Position.Y - home.Position.Y)
		end
		if arena then
			kit.part.CastShadow = true
			kit.part.Parent = folder
			kit.part.CFrame = home * mid
			plates[j] = { part = kit.part, mid = mid, home = home, id = j }
		end
		if top > 0.14 then
			local part = kit.part:Clone()
			part.CastShadow = false
			table.insert(copies, { part = part, mid = mid, home = home, id = j })
		end
	end
	local stock = {}
	for k = 0, 5 do
		stock[k] = Kit.build("stone" .. k, Enum.Material.Slate, breathe)
	end
	for j = show.plates + 1, #show.born do -- камни лежат наготове, в миг удара ничего не создаётся
		local kit = stock[show.kind[j]]
		local part = kit.part:Clone()
		part.Size = kit.size * show.size[j]
		part.CastShadow = show.size[j] > 0.5
		table.insert(rocks, { part = part, mid = CFrame.new(kit.mid * show.size[j]), id = j, born = show.born[j], small = show.size[j] < 0.3 })
	end
	breathe()
	Ribbons.load(folder, breathe)
	local NR = NumberRange.new
	local cold = ColorSequence.new(Color3.fromRGB(92, 106, 124), Color3.fromRGB(38, 46, 58))
	local lit = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(120, 200, 255)), ColorSequenceKeypoint.new(0.15, Color3.fromRGB(84, 102, 124)), ColorSequenceKeypoint.new(1, Color3.fromRGB(34, 42, 54)) })
	particles("step", V3(1, 0.3, 1), { Color = cold, Transparency = seq({ { 0, 1 }, { 0.1, 0.55 }, { 1, 1 } }), Size = seq({ { 0, 0.8 }, { 1, 3.4 } }), Lifetime = NR(0.5, 0.9), Speed = NR(2, 7), SpreadAngle = Vector2.new(80, 80), Drag = 4, Rotation = NR(0, 360), RotSpeed = NR(-30, 30), LightInfluence = 0.8 })
	particles("hit", V3(2, 0.4, 2), { Color = lit, Transparency = seq({ { 0, 1 }, { 0.08, 0.5 }, { 0.5, 0.75 }, { 1, 1 } }), Size = seq({ { 0, 1.6 }, { 0.3, 4.4 }, { 1, 7.5 } }), Lifetime = NR(0.9, 1.9), Speed = NR(5, 15), SpreadAngle = Vector2.new(85, 85), Drag = 3.2, Acceleration = V3(0, 0.8, 0), Rotation = NR(0, 360), RotSpeed = NR(-30, 30), LightInfluence = 0.7 })
	particles("swirl", V3(13, 0.4, 13), { Shape = Enum.ParticleEmitterShape.Cylinder, ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface, Color = cold, Transparency = seq({ { 0, 1 }, { 0.2, 0.78 }, { 1, 1 } }), Size = seq({ { 0, 1.8 }, { 1, 5 } }), Lifetime = NR(0.8, 1.5), Speed = NR(3, 9), Drag = 2.5, Rotation = NR(0, 360), RotSpeed = NR(-40, 40), LightInfluence = 0.8 })
	particles("wall", V3(4, 3, 4), { Color = lit, Transparency = seq({ { 0, 1 }, { 0.06, 0.28 }, { 0.45, 0.5 }, { 1, 1 } }), Size = seq({ { 0, 3 }, { 0.3, 8 }, { 1, 12 } }), Lifetime = NR(1.1, 2.3), Speed = NR(14, 42), SpreadAngle = Vector2.new(95, 95), Drag = 3.9, Acceleration = V3(0, 0.6, 0), Rotation = NR(0, 360), RotSpeed = NR(-20, 20), LightInfluence = 0.85 })
	particles("fog", V3(24, 0.6, 16), { Color = cold, Transparency = seq({ { 0, 1 }, { 0.3, 0.86 }, { 0.7, 0.9 }, { 1, 1 } }), Size = seq({ { 0, 4 }, { 1, 9 } }), Lifetime = NR(2.2, 3.4), Speed = NR(0.3, 1), SpreadAngle = Vector2.new(80, 80), Rotation = NR(0, 360), RotSpeed = NR(-8, 8), LightInfluence = 0.8 })
	particles("flash", V3(0.1, 0.1, 0.1), { glow = true, Color = ColorSequence.new(Color3.fromRGB(90, 200, 255)), Transparency = seq({ { 0, 0.3 }, { 1, 1 } }), Size = seq({ { 0, 5 }, { 0.25, 17 }, { 1, 22 } }), Lifetime = NR(0.34, 0.34), Speed = NR(0, 0), LightEmission = 1, LightInfluence = 0, Brightness = 1.6 })
	local BLUE, CYAN = Color3.fromRGB(40, 150, 255), Color3.fromRGB(120, 225, 255)
	lamp("key", "SpotLight", Color3.fromRGB(205, 226, 255), 34, true)
	lamps.key.light.Angle, lamps.key.light.Face = 75, Enum.NormalId.Front
	lamp("rim", "PointLight", BLUE, 13)
	lamp("ring", "PointLight", BLUE, 12)
	lamp("hit", "PointLight", CYAN, 32)
	lamp("ball", "PointLight", CYAN, 44, true)
	tone, bloom, blur, depth = Instance.new("ColorCorrectionEffect"), Instance.new("BloomEffect"), Instance.new("BlurEffect"), Instance.new("DepthOfFieldEffect")
	for _, e in { tone, bloom, blur, depth } do
		e.Name, e.Enabled = "Azure" .. e.ClassName, false
		e.Parent = Lighting
	end
	bloom.Intensity, bloom.Size, bloom.Threshold, blur.Size = 0.8, 26, 0.92, 0
	depth.InFocusRadius, depth.NearIntensity, depth.FarIntensity = 14, 0, 0.16
	Show.screen = { tone, bloom, blur, depth }
end

local function puff(name, count, at)
	local e = emit[name]
	e.part.CFrame = at
	e.e:Emit(math.max(1, math.round(count * Show.dense)))
end
local function flow(name, rate, dt, at)
	local e = emit[name]
	e.debt += rate * Show.dense * dt
	local n = floor(e.debt)
	if n > 0 then
		e.debt -= n
		e.part.CFrame = at
		e.e:Emit(n)
	end
end

-- импульсы камеры: шаг, удар, сфера, взрыв. Затухают по времени, от FPS не зависят
local function shake(t)
	local y, x, r = 0, 0, 0
	local function push(t0, amp, damp, rate, n)
		local u = t - t0
		if u > 0 and u < 3 then
			local e = amp * exp(-damp * u) * math.min(1, u * 60)
			y -= e * math.cos(u * rate) * 0.6
			x += e * math.sin(u * rate * 1.31 + n) * 0.28
			r += e * math.sin(u * rate * 0.83 + n * 2) * 0.022
		end
	end
	push(T.LAND, 0.07, 9, 30, 0)
	push(T.HIT, 0.55, 6, 24, 1)
	push(T.COLLAPSE, 0.35, 5, 26, 2)
	push(T.PEAK, 0.4, 5, 30, 3)
	push(T.BLAST, 1, 3.2, 21, 4)
	for i, p in T.PULSES do
		push(p, 0.12, 7, 20, 5 + i)
	end
	return CFrame.new(x, y, 0) * CFrame.Angles(0, 0, r)
end
Show.shake = shake

-- один кадр. run: что идёт сейчас, t: время мастера, body: время тела (в миг удара тело на мгновение замирает), dt: сколько прошло времени мастера
local function frame(run, t, pose, dt, eye)
	local k = run.reach
	local function slide(q) -- стена ближе 15 стадов: весь рывок короче, остальное едет вместе с ним
		return k >= 1 and CFrame.identity or CFrame.new(0, 0, -Track.points.root[clamp(floor(math.min(q, 2.34) * 120), 0, 1200) + 1].z * (1 - k))
	end
	local here, origin = run.at * slide(pose), run.at * slide(t)
	local parts, cfs = {}, {}
	for _, e in hero do
		table.insert(parts, e.part)
		table.insert(cfs, here * Track.bone(pose, e.bone) * e.mid)
	end
	for _, e in run.cinema and plates or copies do
		local cf = Track.solid(t, e.id)
		local awake = t > T.HIT and t < 9 and (t < 2.9 or t > T.LOAD - 1.2 and t < 7.2)
		if run.cinema then
			if awake or e.busy or not run.began then
				table.insert(parts, e.part)
				table.insert(cfs, origin * cf * e.mid)
			end
			e.busy = awake
		else -- в игре плита выходит из земли, только когда её подняло, и потом уходит обратно
			local sink = smooth(run.fade, run.fade + 1.4, run.clock) * 1.6
			local up = cf.Position.Y - e.home.Position.Y > 0.06 and sink < 1.55
			if up then
				table.insert(parts, e.part)
				table.insert(cfs, origin * CFrame.new(0, 0.05 - sink, 0) * cf * e.mid)
			end
			if up ~= (e.on or false) then
				e.on = up
				e.part.Parent = up and folder or nil
			end
		end
	end
	for i, e in rocks do
		local on = t >= e.born and not (e.small and Show.level < 3 and i % 2 == 0) and (run.cinema or run.clock < run.fade + 1)
		if on then
			table.insert(parts, e.part)
			table.insert(cfs, origin * Track.solid(t, e.id) * e.mid)
		end
		if on ~= (e.on or false) then
			e.on = on
			e.part.Parent = on and folder or nil
		end
	end
	workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	run.began = true

	Core.dense, Core.alone = Show.dense, run.clock > run.long and not run.cinema
	Core.frame(t, Ribbons.aim(origin:PointToObjectSpace(eye)), Ribbons.draw, Ribbons.lay)
	Ribbons.flush(origin)

	local P = Track.points
	local hit, ball, boom = CFrame.new(P.hit.x, 0.3, P.hit.z), CFrame.new(P.ball.x, 0.4, P.ball.z), CFrame.new(P.boom.x, 1.6, P.boom.z)
	local function once(name, when, act)
		if t >= when and not run.did[name] then
			run.did[name] = true
			if t < when + 0.35 then
				act()
			end
		end
	end
	once("push", T.STEP + 0.06, function()
		puff("step", 9, origin * CFrame.new(0.6, 0.3, 0.6))
	end)
	once("land", T.LAND, function()
		puff("step", 10, origin * CFrame.new(-0.4, 0.3, -15.4))
	end)
	once("hit", T.HIT + 0.02, function()
		puff("hit", 30, origin * hit)
		puff("flash", 1, origin * hit * CFrame.new(0, 1, 0))
	end)
	for i, p in T.PULSES do
		once("pulse" .. i, p, function()
			puff("swirl", 14, origin * ball)
		end)
	end
	once("collapse", T.COLLAPSE, function()
		puff("swirl", 26, origin * ball)
		puff("flash", 1, origin * boom * CFrame.new(0, 1, 0))
	end)
	once("peak", T.PEAK - 0.06, function()
		puff("flash", 1, origin * boom * CFrame.new(0, 1, 0))
	end)
	once("blast", T.BLAST + 0.02, function()
		puff("wall", run.cinema and 120 or 46, origin * boom)
	end)
	if t > 2.7 and t < 5.1 then
		flow("swirl", 11, dt, origin * ball)
	elseif run.cinema and t > 6.5 and t < 8.8 then
		flow("fog", 9, dt, origin * CFrame.new(0, 0.6, -10))
	end

	-- свет
	local chest = (here * CFrame.new(P.chest[clamp(floor(pose * 120), 0, 1200) + 1].x, 0, P.chest[clamp(floor(pose * 120), 0, 1200) + 1].z)).Position + V3(0, 3, 0)
	local function side(f, r, u)
		return (run.at - run.at.Position):VectorToWorldSpace(V3(r, u, -f))
	end
	lamps.key.part.CFrame = CFrame.lookAt(chest + side(5.5, 6.5, 8), chest)
	lamps.key.light.Brightness = (run.cinema and 2.3 or 0.8) * (1 - 0.3 * smooth(2.2, 3, t) + 0.6 * smooth(7, 8, t))
	lamps.rim.part.CFrame = CFrame.new(chest + side(-3, -2.5, 2))
	lamps.rim.light.Brightness = 2.6 * smooth(0.3, 1, t) * (1 - 0.5 * smooth(2.2, 2.6, t)) * (1 - 0.6 * smooth(8.8, 9.8, t))
	lamps.ring.part.CFrame = origin * CFrame.new(0, 0.9, -0.3)
	lamps.ring.light.Brightness = 2.2 * smooth(0.6, 1.1, t) * (1 - smooth(1.6, 2.1, t))
	lamps.hit.part.CFrame = origin * hit * CFrame.new(0, 1.4, 0)
	local u = t - T.HIT
	lamps.hit.light.Brightness = u >= 0 and t < T.COLLAPSE and 9 * exp(-u * 6) + 0.5 or 0
	local pulse = 0
	for _, p in T.PULSES do
		pulse += t > p and exp(-(t - p) * 7) or 0
	end
	local core = exp(-((t - T.PEAK - 0.05) / 0.2) ^ 2)
	lamps.ball.part.CFrame = origin * (t < T.COLLAPSE and CFrame.new(P.ball.x, P.ball.y - 0.6, P.ball.z) or boom)
	lamps.ball.light.Brightness = 3.2 * smooth(2.25, 2.9, t) * (1 - smooth(T.BLAST, 6.9, t)) + 1.8 * pulse + 2 * smooth(T.LOAD, 5.1, t) * (1 - smooth(6, 6.3, t)) + 7 * core

	-- экран: темнеет перед ударом, бело-синий силуэт, цвет возвращается
	local quiet = Show.calm and 0.3 or run.cinema and 1 or 0.5
	local before = smooth(T.HIT - 0.07, T.HIT - 0.015, t) * (1 - smooth(T.HIT - 0.004, T.HIT, t))
	local beat = run.cinema and run.clock - T.HIT or run.clock - 0.85
	local snap = beat >= 0 and (beat < 0.045 and 1 or exp(-(beat - 0.045) * 16)) * quiet or 0
	tone.Brightness = -0.14 * before * quiet + 0.1 * snap + 0.1 * core * quiet
	tone.Contrast = 0.1 + 0.9 * snap + 0.2 * before * quiet
	tone.Saturation = 0.08 - 0.9 * snap - 0.4 * before
	tone.TintColor = C3(1, 1, 1):Lerp(C3(0.72, 0.9, 1), math.max(snap, 0.5 * core))
	bloom.Intensity = 0.8 + 0.5 * math.max(snap, core) * quiet
	blur.Size = Show.calm and 0 or 7 * exp(-((t - 1.66) / 0.05) ^ 2) + 6 * snap * 0.5 + 4 * exp(-((t - T.BLAST - 0.02) / 0.035) ^ 2)
	local head = P.head[clamp(floor(pose * 120), 0, 1200) + 1]
	depth.FocusDistance = (eye - (origin * CFrame.new(head.x, head.y, head.z)).Position).Magnitude
end

local run
local function screen(on, cinema)
	for _, e in Show.screen do
		e.Enabled = on and (cinema or e ~= depth) and (e ~= depth or Show.level > 2)
	end
end
function Show.stop()
	if not run then
		return
	end
	for _, list in { copies, rocks } do
		for _, e in list do
			e.part.Parent, e.on = nil, false
		end
	end
	for _, e in lamps do
		e.light.Brightness = 0
	end
	for _, e in emit do
		e.debt = 0
	end
	Ribbons.flush(CFrame.identity)
	screen(false)
	local was = run
	run = nil
	if was.cinema then -- площадка снова целая
		for _, e in plates do
			e.part.CFrame, e.busy = was.at * e.home * e.mid, false
		end
	end
	for _, e in hero do
		e.part.Parent = nil
	end
end
local function begin(r)
	Show.stop()
	r.clock, r.did = r.clock or 0, {}
	run = r
	for _, e in hero do
		e.part.Parent = folder
	end
	screen(true, r.cinema)
end
-- полная сцена, 10 секунд, своя камера
function Show.cinema(at)
	begin({ at = at, cinema = true, reach = 1, long = Track.Length, fade = 99 })
end
-- удар в бою: 2.8 секунды, камера игрока. late: сколько секунд прошло с начала на сервере, reach: 0..1 сколько пути разрешил сервер
function Show.cast(at, late, reach, mine)
	begin({ at = at, clock = math.max(0, late), reach = reach, long = Track.play, mine = mine, fade = 3.4 })
end
function Show.now()
	return run
end
-- двигает сцену на dt секунд и рисует. Возвращает CFrame и обзор камеры для полной сцены
function Show.step(dt, eye)
	if not run then
		return nil
	end
	run.clock += dt
	if run.cinema then
		if run.clock >= run.long + 0.45 then
			Show.stop()
			return nil
		end
		local t = math.min(run.clock, run.long - 0.01)
		local cf, fov = Track.camera(t)
		if Show.still then
			cf *= shake(t):Inverse()
		end
		cf = run.at * cf
		frame(run, t, t, dt, cf.Position)
		return cf, fov
	end
	if run.clock >= run.fade + 1.5 then
		Show.stop()
		return nil
	end
	local c = math.min(run.clock, run.long)
	local t, last = Track.warp(c), Track.warp(math.max(0, c - dt))
	t = math.min(t + math.max(0, run.clock - run.long), Track.Length - 0.01)
	local pose = Track.warp(c)
	local u = c - 0.85 -- стоп-кадр тела 0.035 с, потом догоняет. Эффекты и физика игры не стоят
	if u > 0 and u < 0.16 then
		pose = Track.warp(0.85 + (u < 0.035 and u * 0.1 or 0.0035 + (u - 0.035) * (0.1565 / 0.125)))
	end
	frame(run, t, pose, math.max(t - last, 0), eye)
	if run.clock > run.long then -- герой уже свободен, догорают только следы
		for _, e in hero do
			e.part.Parent = nil
		end
	end
	return nil
end
return Show
