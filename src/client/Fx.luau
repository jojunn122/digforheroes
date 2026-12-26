-- Эффекты: взрывы скиллов, осколки, цифры урона, звуки, тряска камеры.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

-- stopUntil: до этого времени модели замерли (короткая пауза на попадании)
-- glow: насколько сейчас усилен Bloom, 0..1 (ставит Main.client)
local Fx = { shake = 0, stopUntil = 0, glow = 0 }

local folder = Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace
Fx.folder = folder

local rng = Random.new()
local NEON = Enum.Material.Neon

local function part(size, cf, color, tr, shape, mat, class)
	local p = Instance.new(class or "Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	if not class then
		p.Shape = shape or Enum.PartType.Block
	end
	p.Size, p.CFrame, p.Color, p.Transparency, p.Material = size, cf, color, tr or 0, mat or NEON
	p.Parent = folder
	return p
end

-- СВЕТЯЩАЯСЯ КОРОБКА в свечении экрана читается как квадратный блик. Поэтому всё неоновое рисуем каплей, вытянутой по размеру детали,
-- а камень и металл остаются брусками. Зови после того, как поставил материал: деталь из пула могла быть и тем, и другим
local EGG, BRICK = Enum.MeshType.Sphere, Enum.MeshType.Brick
function Fx.soft(p)
	local m = p:FindFirstChildOfClass("SpecialMesh")
	local want = p.Material == NEON and EGG or BRICK
	if not m and want == EGG then
		m = Instance.new("SpecialMesh")
		m.MeshType, m.Parent = EGG, p
	elseif m and m.MeshType ~= want then
		m.MeshType = want
	end
	return p
end
-- вернулась в пул: снова обычный брусок
function Fx.hard(p)
	local m = p:FindFirstChildOfClass("SpecialMesh")
	if m then
		m.MeshType = BRICK
	end
end
-- СИЛА ТОЧЕЧНОГО СВЕТА: слабый почти не меняется, а сильный упирается в потолок. Иначе в тесной шахте стены от вспышки белые
local LUX = 1.7
function Fx.lux(b)
	return LUX * (1 - math.exp(-math.max(0, b) / LUX))
end
Fx.LAMP_FAR = 34 -- и светит не дальше этого

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

-- все номера звуков лежат в Shared/Sounds
local Sounds = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Sounds)
local Anim = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes).Anim
local last = {}
local function play(d, vol, speed, life)
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = Sounds.id(d), vol
	s.PlaybackSpeed = speed
	s.Parent = SoundService
	s:Play()
	if d.len then
		task.delay(d.len, tween, s, 0.35, { Volume = 0 })
		life = d.len + 0.4
	end
	Debris:AddItem(s, life)
end
function Fx.sound(name, pitch)
	local d = Sounds.Game[name]
	if not d or os.clock() - (last[name] or 0) < 0.05 then
		return
	end
	last[name] = os.clock()
	play(d, d.vol, d.speed * (pitch or rng:NextNumber(0.9, 1.1)), 4)
end

-- звук героя: key = s1 | s2 | summon... pos: где звучит (тише вдали), pitch: выше или ниже обычного
function Fx.heroSound(id, key, pos, pitch)
	local set = Sounds.Hero[id]
	local d = set and set[key]
	if not d then
		return
	end
	local far = 1
	local cam = workspace.CurrentCamera
	if pos and cam then
		far = math.clamp(1.15 - (cam.CFrame.Position - pos).Magnitude / 160, 0, 1)
		if far < 0.04 then
			return
		end
	end
	for _, one in d.id and { d } or d do
		play(one, one.vol * far, one.speed * (pitch or 1) * rng:NextNumber(0.97, 1.03), 4)
	end
end

-- долгий звук героя (пожар, гул торнадо): играет по кругу, пока скилл сам его плавно не погасит через Fx.fadeLoop.
-- На всякий случай он сам исчезнет через 12 секунд, чтобы не зависнуть
function Fx.heroLoop(id, key, pos)
	local set = Sounds.Hero[id]
	local d = set and set[key]
	local out = {}
	if not d then
		return out
	end
	local far = 1
	local cam = workspace.CurrentCamera
	if pos and cam then
		far = math.clamp(1.15 - (cam.CFrame.Position - pos).Magnitude / 160, 0, 1)
	end
	for _, one in d.id and { d } or d do
		local s = Instance.new("Sound")
		s.SoundId, s.PlaybackSpeed, s.Looped = Sounds.id(one), one.speed, true
		s.Volume = one.vol * far
		s:SetAttribute("vol", one.vol * far)
		s.Parent = SoundService
		s:Play()
		Debris:AddItem(s, 12)
		table.insert(out, s)
	end
	return out
end
function Fx.fadeLoop(list, t)
	for _, s in list do
		-- звук живёт 12 секунд: к этому времени его могло уже не стать
		if s.Parent then
			tween(s, t, { Volume = 0 })
			Debris:AddItem(s, t + 0.1)
		end
	end
end

function Fx.addShake(k, pos)
	local cam = workspace.CurrentCamera
	if pos and cam then
		k *= math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / 90, 0, 1)
	end
	Fx.shake = math.min(1.2, math.max(Fx.shake, k))
end

-- СВЕЧЕНИЕ ЭКРАНА (Bloom). addGlow: вспышка от удара, быстро гаснет. keepGlow: зовут каждый кадр, пока рядом горит
local flashGlow, keep = 0, 0
local function near(k, pos)
	local cam = workspace.CurrentCamera
	return cam and k * math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / 90, 0, 1) or 0
end
function Fx.addGlow(k, pos)
	flashGlow = math.min(1, math.max(flashGlow, near(k, pos)))
end
function Fx.keepGlow(k, pos)
	keep = math.max(keep, near(k, pos))
end
local function stepGlow(dt)
	flashGlow = math.max(0, flashGlow - dt * 2.2)
	-- к новому уровню идёт плавно, вспышка видна сразу
	local want = math.max(flashGlow, keep)
	Fx.glow = want > Fx.glow and flashGlow >= keep and want or Fx.glow + (want - Fx.glow) * math.min(1, dt * 8)
	if want == 0 and Fx.glow < 0.005 then
		Fx.glow = 0
	end
	keep = 0
end

-- РЕЗИНОВЫЕ УДАРЫ. Настоящую руку или ногу модели прячем и рисуем вместо неё длинную из кусочков.
-- cannon: обе ладони уходят назад и бьют вперёд. stomp: нога тянется вверх и падает пяткой.
local limbs = {}
local SEGMENTS = 8

local function dropLimb(l)
	for _, a in l.arms do
		for _, p in a.parts do
			p:Destroy()
		end
		for _, p in a.tip do
			p:Destroy()
		end
		for _, h in a.hand or {} do
			h.p:Destroy()
		end
		if not l.rig.dead then
			l.rig:hide(a.joint, false)
		end
	end
end

function Fx.stretch(rig, look, kind, shape, wind)
	for i = #limbs, 1, -1 do
		if limbs[i].rig == rig then
			dropLimb(limbs[i])
			table.remove(limbs, i)
		end
	end
	-- у обычного скина рука тянется его цветом
	local skin = rig.tone and rig.tone() or Color3.fromHex(look.skin)
	local l = { rig = rig, kind = kind, shape = shape, wind = wind, t = 0, arms = {} }
	local mat = Enum.Material.SmoothPlastic
	for _, side in kind == "cannon" and { -1, 1 } or { 1 } do
		local a = { side = side, joint = kind == "stomp" and "legR" or side < 0 and "armL" or "armR", parts = {}, tip = {} }
		for i = 1, SEGMENTS do
			local c = rig.bare and skin or kind == "stomp" and (i <= 2 and Color3.fromHex(look.bot) or skin) or look.sleeve and Color3.fromHex(look.sleeve[i % 2 + 1]) or skin
			a.parts[i] = part(Vector3.one, CFrame.new(shape.a), c, 1, Enum.PartType.Cylinder, mat)
		end
		-- ладонь с большим пальцем или ступня с подошвой
		a.tip[1] = part(Vector3.one, CFrame.new(shape.a), skin, 1, nil, mat)
		a.tip[2] = part(Vector3.one, CFrame.new(shape.a), kind == "stomp" and Color3.fromHex(look.acc) or skin, 1, nil, mat)
		if rig.crewOn and not rig.bare then
			-- на конце настоящая кисть или ступня героя, только огромная
			a.hand = {}
			local name = kind == "stomp" and "footR" or side < 0 and "fistL" or "fistR"
			for n, p in rig.parts do
				if rig.joints[n] == name then
					local c = p:Clone()
					c.Transparency, c.CastShadow, c.Parent = 1, true, folder
					table.insert(a.hand, { p = c, at = rig.offsets[n], size = p.Size })
				end
			end
		end
		rig:hide(a.joint, true)
		table.insert(l.arms, a)
	end
	table.insert(limbs, l)
	if rig.crewOn then
		-- всё тело участвует: замах, выпад, отдача
		rig:dance(kind, wind, shape.b and shape.b - shape.a or nil)
	end
	Fx.sound("stretch")
end

local HIT, BACK = 0.1, 0.32 -- удар и возврат, секунды
local function stepLimbs(dt)
	for n = #limbs, 1, -1 do
		local l = limbs[n]
		l.t += dt
		local t, s = l.t, l.rig.scale
		if l.rig.dead or t > l.wind + HIT + BACK then
			dropLimb(l)
			table.remove(limbs, n)
			continue
		end
		for _, a in l.arms do
			local joint = l.rig.frames[a.joint]
			local root = l.rig.frames.root
			if not joint or not root then
				continue
			end
			local base = joint.Position
			local fwd = root.LookVector
			local rest, high, goal, aim
			if l.kind == "cannon" then
				aim = (l.shape.b - l.shape.a).Unit
				local shift = root.RightVector * a.side * 0.9 * s
				rest = base + aim * 1.4 * s
				high = base - fwd * 6 * s + shift + Vector3.new(0, 0.8 * s, 0)
				goal = l.shape.b + shift
			else
				aim = Vector3.new(0, -1, 0)
				rest = base - Vector3.new(0, 1.7 * s, 0)
				high = base + Vector3.new(0, 11 * s, 0) + fwd * 1.5 * s
				goal = l.shape.a
			end
			local tip, wave, big = nil, 0, 1
			if t < l.wind then
				local k = 1 - (1 - t / l.wind) ^ 2
				tip = rest:Lerp(high, k)
				if l.kind == "stomp" then
					tip += fwd * math.sin(k * math.pi) * 3 * s -- нога идёт дугой, а не сквозь тело
				end
				big = 1 + k * 0.4
			elseif t < l.wind + HIT then
				local k = ((t - l.wind) / HIT) ^ 2
				tip = high:Lerp(goal, k) + (l.kind == "stomp" and fwd * math.sin(k * math.pi) * 4 * s or Vector3.zero)
				big = 1.4 + k * 1.2
			else
				local k = (t - l.wind - HIT) / BACK
				tip = goal:Lerp(rest, k * k)
				wave = math.sin(k * math.pi) * 1.1 * s -- на обратном пути дрожит, как пружина
				big = 2.6 - k * 1.6
			end
			local len = (tip - base).Magnitude
			local dir = len > 0.05 and (tip - base).Unit or aim
			local up = math.abs(dir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
			local side = dir:Cross(up).Unit
			local width = 0.8 * s * math.clamp(1.1 - len / (90 * s), 0.55, 1)
			local prev = base
			for i, p in a.parts do
				local k = i / SEGMENTS
				local at = base:Lerp(tip, k) + side * math.sin(k * math.pi * 4) * wave * (1 - k)
				local d = (at - prev).Magnitude
				if d > 0.02 then
					p.Size = Vector3.new(d + 0.15 * s, width, width)
					p.CFrame = CFrame.lookAt((prev + at) / 2, at, math.abs((at - prev).Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(0, math.pi / 2, 0)
				end
				p.Transparency = 0
				prev = at
			end
			local k = big * s
			local cf
			if l.kind == "cannon" then
				cf = CFrame.lookAt(tip, tip + aim, math.abs(aim.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis)
				a.tip[1].Size, a.tip[1].CFrame = Vector3.new(0.9, 1.2, 0.4) * k, cf
				a.tip[2].Size, a.tip[2].CFrame = Vector3.new(0.3, 0.7, 0.35) * k, cf * CFrame.new(-a.side * 0.55 * k, -0.2 * k, 0) * CFrame.Angles(0, 0, a.side * 0.6)
			else
				cf = CFrame.lookAt(tip, tip + fwd)
				a.tip[1].Size, a.tip[1].CFrame = Vector3.new(0.85, 0.4, 1.4) * k, cf * CFrame.new(0, 0.35 * k, -0.3 * k)
				a.tip[2].Size, a.tip[2].CFrame = Vector3.new(1, 0.2, 1.55) * k, cf * CFrame.new(0, 0.1 * k, -0.3 * k)
			end
			local tr = a.hand and 1 or 0
			a.tip[1].Transparency, a.tip[2].Transparency = tr, tr
			if a.hand then
				-- кисть продолжает руку (-Y вдоль удара), ступня стоит подошвой вниз
				local f = l.kind == "cannon" and CFrame.lookAt(tip - aim * 0.2 * k, tip + aim, math.abs(aim.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(math.pi / 2, 0, 0) or CFrame.lookAt(tip + Vector3.new(0, 0.32 * k, 0), tip + Vector3.new(0, 0.32 * k, 0) + fwd)
				for _, h in a.hand do
					h.p.Size = h.size * big
					h.p.CFrame = f * CFrame.new(h.at.Position * big) * h.at.Rotation
					h.p.Transparency = 0
				end
			end
		end
	end
end

-- осколки летят по дуге без физики
local chunks = {}
function Fx.chunks(pos, color, n, power, mat, size)
	local low = Fx.kit and Fx.kit.QUALITY < 1 -- телефон: осколков меньше, но хотя бы один на удар
	for _ = 1, low and math.ceil(n * 0.55) or n do
		if #chunks > (low and 60 or 160) then
			return
		end
		local s = rng:NextNumber(0.5, 1.3) * (size or 1)
		local hot = mat == NEON
		local p = part(hot and Vector3.new(0.3, 0.3, 1.5) * s or Vector3.one * s, CFrame.new(pos + rng:NextUnitVector() * 2), color, 0, nil, mat or Enum.Material.Slate)
		local v = rng:NextUnitVector() * power
		if hot then
			Fx.soft(p) -- искра: тонкая и летит вдоль своего пути
		end
		table.insert(chunks, { p = p, v = Vector3.new(v.X, math.abs(v.Y) + power * 0.5, v.Z), r = rng:NextUnitVector() * 9, t = 0, life = rng:NextNumber(0.45, 0.8), s = s, hot = hot })
	end
end

Fx.Day = require(script.Parent.Daylight)(Fx) -- солнце, тени, дымка и яркость экрана
local Cine = require(script.Parent.Cine)(Fx)
Fx.Cine = Cine
local Blade = require(script.Parent.Blade)(Fx, folder, part, tween)
Fx.kit = Blade.kit
local Forms = require(script.Parent.Forms)(Fx, part, Blade.kit)
Fx.Light = require(script.Parent.Light)(Fx, part, Blade.kit) -- точный свет: линии, нити, кольца, блики
Fx.Forms = Forms -- гладкие формы: камни, осколки, кратеры, вода, трещины
-- КОЛЬЦО удара: ровная полоса света и мягкий край вокруг неё. Раньше его складывали из светящихся брусков, и вблизи было видно квадраты.
-- cf: кольцо лежит в его плоскости XZ. w: толщина в начале. o: tr (прозрачность с начала), wait, thin (без мягкого края)
function Fx.hoop(cf, r0, r1, life, color, w, o)
	o = o or {}
	local core, soft = Fx.Light.hoop("solid", { le = 0.5, z = 0.2 }), not o.thin and Fx.Light.hoop("glow", { le = 0.8 }) or nil
	local pale = color:Lerp(Color3.new(1, 1, 1), 0.25)
	Forms.act(life, { core, soft }, function(_, k)
		local r = r0 + (r1 - r0) * (1 - (1 - k) ^ 3)
		local tr = math.max(o.tr or 0.08, k * k)
		local at = typeof(cf) == "function" and cf() or cf
		Fx.Light.putHoop(core, at, r, w * 0.55 * (1 - k) + 0.05, pale, tr)
		if soft then
			Fx.Light.putHoop(soft, at, r, w * 2.4 * (1 - 0.6 * k), color, 0.35 + 0.65 * tr)
		end
	end, o.wait)
end
local Frost = require(script.Parent.Frost)(Fx, part, tween, Blade)
local Storm = require(script.Parent.Storm)(Fx, part, tween, Blade)
local Garden = require(script.Parent.Garden)(Fx, part, tween, Blade)
-- падение на землю: лужи, огонь и трещины не висят в воздухе, когда блок под ними сломали
local Drop = require(script.Parent.Drop)(Blade.kit)
Fx.Drop = Drop
Fx.Gates = require(script.Parent.Gates)(Fx, tween) -- входы в данжи под землёй
Fx.Ores = require(script.Parent.Ores)(Fx) -- находки в стенах шахты
Fx.Charms = require(script.Parent.Charms)(Fx) -- пассивки именных реликвий
Fx.Foes = require(script.Parent.FoesFx)(Fx, part, tween) -- мобы данжа, рывки босса
local Bonfire = require(script.Parent.Bonfire)(Fx, part, tween, Blade)
local Gale = require(script.Parent.Gale)(Fx, part, tween, Blade)
local Magma = require(script.Parent.Magma)(Fx, part, tween, Blade)
local Tide = require(script.Parent.Tide)(Fx, part, tween, Blade)
Fx.Tide = Tide
local Quake = require(script.Parent.Quake)(Fx, part, Tide.lib)
Fx.Quake = Quake
Fx.Avatar = require(script.Parent.Avatar)()
local Mods = { quake = Quake, tide = Tide, magma = Magma, frost = Frost, storm = Storm, garden = Garden, fire = Bonfire, gale = Gale }
Fx.Bonfire = Bonfire
Fx.Magma = Magma
Fx.Scene = require(script.Parent.Scene)(Fx, part)
Fx.Intro = require(script.Parent.Intro)(Fx, part) -- босс ждёт на помосте и выходит биться, у каждого своё появление
require(script.Parent.Motion)(Fx) -- пыль из-под ног и толчки камеры в такт движению

-- новый прицел игрока во время очереди (Thousand Pip Storm)
function Fx.aimAt(rig, target)
	rig.aim, rig.aimT = target, os.clock()
end

-- замах мечом или саблей. key: "w1" | "w2" | "w3". focus: свой скилл
-- lite: у нас сейчас идёт катсцена, в мире хватит самого главного
function Fx.blade(rig, kind, shapes, wind, heroId, key, focus, lite)
	if Mods[Anim[kind]] then
		Mods[Anim[kind]].swing(rig, kind, shapes, wind, heroId, focus, lite)
	else
		Blade.swing(rig, kind, shapes[1], wind)
	end
	if not lite then
		Fx.heroSound(heroId, key, shapes[1].a)
	end
end

-- СКОЛЬКО ВРЕМЕНИ проходит в этом кадре для моделей и эффектов. В стоп-кадре ноль. Сервер стоп-кадров не знает и бьёт по своим часам,
-- поэтому каждый стоп-кадр до удара отодвигает картинку от урона. Fx.sync(sec): ближайшие sec секунд пропущенное нагоняем,
-- после паузы кадры идут в полтора раза быстрее, пока картинка не догонит сервер
local owe, syncTill = 0, 0
function Fx.sync(sec)
	syncTill = os.clock() + sec
end
function Fx.pace(dt)
	if os.clock() < Fx.stopUntil then
		owe += os.clock() < syncTill and dt or 0
		return 0
	end
	local more = math.min(owe, dt * 0.5)
	owe -= more
	return dt + more
end

function Fx.step(dt)
	Fx.Scene.step(dt)
	stepLimbs(dt)
	Drop.step(dt)
	Blade.step(dt)
	Forms.step(dt)
	Frost.step(dt)
	Storm.step(dt)
	Garden.step(dt)
	Bonfire.step(dt)
	stepGlow(dt)
	Gale.step(dt)
	Magma.step(dt)
	Tide.step(dt)
	Quake.step(dt)
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		c.t += dt
		if c.t >= c.life then
			c.p:Destroy()
			chunks[i] = chunks[#chunks]
			chunks[#chunks] = nil
		else
			c.v -= Vector3.new(0, 90 * dt, 0)
			local s = c.s * (1 - (c.t / c.life) ^ 3)
			if c.hot then
				local at = c.p.CFrame.Position + c.v * dt
				c.p.CFrame, c.p.Size = CFrame.lookAt(at, at + c.v + Vector3.new(0.01, 0, 0)), Vector3.new(0.3, 0.3, 1.5) * s
			else
				c.p.CFrame = (c.p.CFrame + c.v * dt) * CFrame.Angles(c.r.X * dt, c.r.Y * dt, c.r.Z * dt)
				c.p.Size = Vector3.one * s
			end
		end
	end
	Fx.shake = math.max(0, Fx.shake - dt * 2.6)
	local k = Fx.shake * Fx.shake * 0.9
	local tilt = Cine.step()
	if k <= 0.001 then
		return tilt
	end
	return CFrame.new(rng:NextNumber(-k, k), rng:NextNumber(-k, k), 0) * CFrame.Angles(0, 0, rng:NextNumber(-k, k) * 0.03) * (tilt or CFrame.new())
end

local function ball(pos, r, c1, c2)
	local a = part(Vector3.one * r * 0.6, CFrame.new(pos), c2, 0, Enum.PartType.Ball)
	tween(a, 0.22, { Size = Vector3.one * r * 1.5 })
	tween(a, 0.34, { Transparency = 1 })
	local b = part(Vector3.one * r * 0.8, CFrame.new(pos), c1, 0.25, Enum.PartType.Ball)
	tween(b, 0.4, { Size = Vector3.one * r * 2.1, Transparency = 1 })
	local ring = part(Vector3.new(0.4, r * 0.8, r * 0.8), CFrame.new(pos) * CFrame.Angles(0, 0, math.pi / 2), c2, 0.2, Enum.PartType.Cylinder)
	tween(ring, 0.45, { Size = Vector3.new(0.2, r * 3, r * 3), Transparency = 1 })
	for _, p in { a, b, ring } do
		Debris:AddItem(p, 0.5)
	end
end

local function capsule(a, b, r, c1, c2)
	local len = (b - a).Magnitude
	local up = math.abs((b - a).Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
	local cf = CFrame.lookAt((a + b) / 2, b, up) * CFrame.Angles(0, math.pi / 2, 0)
	local inner = part(Vector3.new(len, r * 0.9, r * 0.9), cf, c2, 0, Enum.PartType.Cylinder)
	local outer = part(Vector3.new(len, r * 2, r * 2), cf, c1, 0.4, Enum.PartType.Cylinder)
	tween(inner, 0.4, { Size = Vector3.new(len, 0.1, 0.1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	tween(outer, 0.45, { Size = Vector3.new(len, r * 2.6, r * 2.6), Transparency = 1 })
	Debris:AddItem(inner, 0.45)
	Debris:AddItem(outer, 0.5)
	for i = 0, 3 do
		local ring = part(Vector3.new(0.4, r, r), cf * CFrame.new((i / 3 - 0.5) * len * 0.9, 0, 0), c2, 0.2, Enum.PartType.Cylinder)
		tween(ring, 0.35 + i * 0.05, { Size = Vector3.new(0.2, r * 3.4, r * 3.4), Transparency = 1 })
		Debris:AddItem(ring, 0.55)
	end
end

local function flash(pos, color, r)
	local p = part(Vector3.one * 0.2, CFrame.new(pos), color, 1)
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = color, math.min(Fx.LAMP_FAR, r * 3), Fx.lux(6)
	l.Parent = p
	tween(l, 0.45, { Brightness = 0 })
	Debris:AddItem(p, 0.5)
end

-- heroId, key: чей это скилл; тогда звучит звук героя вместо общего
-- focus: удар свой или направлен в нас
function Fx.burst(shapes, colors, kind, heroId, key, focus, lite)
	if Mods[Anim[kind]] then
		if not lite then
			Fx.heroSound(heroId, key, shapes[1].a)
		end
		return Mods[Anim[kind]].burst(shapes, kind, heroId, focus, lite)
	end
	local c1, c2 = colors[1], colors[2]
	for i, s in shapes do
		task.delay(kind == "storm" and (i - 1) * 0.05 or 0, function()
			if s.inner then
				for k = 1, 10 do
					local ang = k / 10 * math.pi * 2
					ball(s.a + Vector3.new(math.cos(ang), 0, math.sin(ang)) * (s.r + s.inner) / 2, (s.r - s.inner) * 0.4, c1, c2)
				end
			elseif kind == "cannon" and s.b then
				-- воздушные кольца вдоль удара
				local up = math.abs((s.b - s.a).Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
				local cf = CFrame.lookAt(s.a, s.b, up) * CFrame.Angles(0, math.pi / 2, 0)
				for k = 1, 5 do
					local at = CFrame.new(s.a:Lerp(s.b, k / 5)) * cf.Rotation
					local ring = part(Vector3.new(0.3, s.r * 0.6, s.r * 0.6), at, k % 2 == 0 and c1 or c2, 0.3, Enum.PartType.Cylinder)
					tween(ring, 0.25 + k * 0.05, { Size = Vector3.new(0.1, s.r * 2.2, s.r * 2.2), Transparency = 1 })
					Debris:AddItem(ring, 0.6)
				end
			elseif kind == "stomp" then
				-- волна по земле и камни
				for k = 1, 2 do
					local ring = part(Vector3.new(0.5, s.r * 0.5, s.r * 0.5), CFrame.new(s.a + Vector3.new(0, 0.3 * k, 0)) * CFrame.Angles(0, 0, math.pi / 2), k == 1 and c2 or c1, 0.25, Enum.PartType.Cylinder)
					tween(ring, 0.3 + k * 0.12, { Size = Vector3.new(0.1, s.r * 2, s.r * 2), Transparency = 1 })
					Debris:AddItem(ring, 0.6)
				end
				Fx.chunks(s.a, Color3.fromHex("B08A5A"), 14, 40, Enum.Material.Slate, 1.2)
				Fx.addShake(1.1, s.a)
			elseif s.b then
				capsule(s.a, s.b, s.r, c1, c2)
			elseif kind == "slash" then
				local p = part(Vector3.new(s.r * 0.35, 0.5, s.r * 2), CFrame.new(s.a) * CFrame.Angles(0, (i - 3) * 0.5 + math.pi / 2, 0), c2, 0)
				tween(p, 0.32, { Size = Vector3.new(0.1, 0.2, s.r * 3.4), Transparency = 1 })
				Debris:AddItem(p, 0.4)
				local q = part(Vector3.new(0.4, s.r, s.r), CFrame.new(s.a) * CFrame.Angles(0, 0, math.pi / 2), c1, 0.35, Enum.PartType.Cylinder)
				tween(q, 0.36, { Size = Vector3.new(0.2, s.r * 2.2, s.r * 2.2), Transparency = 1 })
				Debris:AddItem(q, 0.4)
			else
				ball(s.a, s.r, c1, c2)
			end
			Fx.chunks(s.b and (s.a + s.b) / 2 or s.a, c2, 4, 34, NEON, 0.7)
		end)
	end
	flash(shapes[1].a, c1, shapes[1].r * 2)
	Fx.addShake(0.45 + shapes[1].r * 0.03, shapes[1].a)
	if heroId then
		Fx.heroSound(heroId, key, shapes[1].a)
	else
		Fx.sound(kind == "slash" and "slash" or kind == "beam" and "beam" or "heavy")
	end
end

-- летящий вниз метеор перед взрывом
function Fx.fall(target, r, colors, t)
	local from = target + Vector3.new(12, 70, 8)
	local a = part(Vector3.one * r * 0.6, CFrame.new(from), colors[2], 0, Enum.PartType.Ball)
	local b = part(Vector3.one * r * 0.9, CFrame.new(from), colors[1], 0.5, Enum.PartType.Ball)
	for _, p in { a, b } do
		tween(p, t, { CFrame = CFrame.new(target) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Debris:AddItem(p, t)
	end
end

-- КРАСНАЯ ЗОНА, из которой надо убежать: тёмная подложка, по ней растёт заливка (заполнилась: удар), по краю чёткая линия.
-- Это краска, а не свет: зон теперь много, и светящиеся слепили. Вернёт список: моба убили раньше удара, и зона гаснет сразу (Fx.unwarn)
local zone = part
local PAINT = Enum.Material.SmoothPlastic
function Fx.warn(shapes, delay)
	local made = { parts = {}, dead = false }
	local function part(size, cf, color, tr, shape)
		local p = zone(size, cf, color, tr, shape, PAINT)
		table.insert(made.parts, p)
		return p
	end
	local red, rim = Color3.fromRGB(235, 40, 45), Color3.fromRGB(255, 120, 95)
	local few = #shapes <= (Fx.kit.QUALITY < 1 and 3 or 6) -- край только пока зон немного: иначе рябит
	local function edge(at, r, life)
		if few then
			local h = Fx.Light.hoop("solid", { bright = 1.1, le = 0, n = Fx.kit.QUALITY < 1 and 4 or 7 })
			Fx.Light.putHoop(h, CFrame.new(at.X, at.Y + 0.36, at.Z), r - 0.12, 0.26, rim, 0.1)
			Forms.act(life, { h }, function()
				return made.dead
			end)
		end
	end
	for i, s in shapes do
		local size, cf
		-- пожар и торнадо бьют много раз в одном месте: одна зона, она горит до конца (till)
		if (s.burn and s.burn > 1) or (s.spin and s.spin > 1) then
			continue
		end
		local t = delay + (s.t or 0) -- поздние волны горят дольше
		local hold = s.till and delay + s.till or t
		if s.inner then
			-- кольцо: красные сегменты между inner и r, в центре безопасно
			local n = Fx.kit.QUALITY < 1 and 18 or 28
			local w, mid = s.r - s.inner, (s.r + s.inner) / 2
			for i = 1, n do
				local ang = i / n * math.pi * 2
				local cf = CFrame.new(s.a + Vector3.new(math.cos(ang) * mid, 0.25, math.sin(ang) * mid)) * CFrame.Angles(0, -ang, 0)
				local p = part(Vector3.new(w, 0.2, mid * 2 * math.pi / n + 0.3), cf, red, 0.68)
				local f = part(Vector3.new(0.2, 0.24, mid * 2 * math.pi / n + 0.3), cf * CFrame.new(-w / 2, 0, 0), red, 0.4)
				tween(f, t, { Size = Vector3.new(w, 0.24, f.Size.Z), CFrame = cf }, Enum.EasingStyle.Linear)
				Debris:AddItem(p, t)
				Debris:AddItem(f, t)
			end
			edge(s.a, s.r, t)
			continue
		end
		if s.b and (Vector3.new(s.b.X, 0, s.b.Z) - Vector3.new(s.a.X, 0, s.a.Z)).Magnitude > 1 then
			local len = (s.b - s.a).Magnitude
			cf = CFrame.lookAt((s.a + s.b) / 2 + Vector3.new(0, 0.25, 0), s.b + Vector3.new(0, 0.25, 0))
			size = Vector3.new(s.r * 2, 0.2, len)
			local p = part(size, cf, red, 0.68)
			local f = part(Vector3.new(0.2, 0.24, len), cf, red, 0.4)
			tween(f, t, { Size = Vector3.new(s.r * 2, 0.24, len) }, Enum.EasingStyle.Linear)
			Debris:AddItem(p, t)
			Debris:AddItem(f, t)
			if few then
				for k = -1, 1, 2 do
					Debris:AddItem(part(Vector3.new(0.24, 0.26, len), cf * CFrame.new(k * s.r, 0.02, 0), rim, 0.1), t)
				end
			end
		else
			local g = s.g or s.a -- молния: зона на земле, а не в воздухе
			cf = CFrame.new(g.X, g.Y + (s.m and 0.25 - i * 0.01 or 0.25), g.Z) * CFrame.Angles(0, 0, math.pi / 2)
			local p = part(Vector3.new(0.2, s.r * 2, s.r * 2), cf, red, 0.68, Enum.PartType.Cylinder)
			local f = part(Vector3.new(0.24, 0.2, 0.2), cf, red, 0.4, Enum.PartType.Cylinder)
			tween(f, t, { Size = Vector3.new(0.24, s.r * 2, s.r * 2) }, Enum.EasingStyle.Linear)
			Debris:AddItem(p, hold)
			Debris:AddItem(f, hold)
			edge(g, s.r, hold)
		end
	end
	return made
end
function Fx.unwarn(made)
	if made then
		made.dead = true
		for _, p in made.parts do
			p:Destroy()
		end
	end
end

function Fx.text(pos, text, color, size)
	local p = part(Vector3.one * 0.2, CFrame.new(pos + Vector3.new(rng:NextNumber(-1.5, 1.5), 0, rng:NextNumber(-1.5, 1.5))), color, 1)
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(160, 40)
	g.AlwaysOnTop = true
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextSize = size or 24
	t.TextColor3 = color
	t.TextStrokeTransparency = 0.2
	t.Text = text
	t.Parent = g
	g.Parent = p
	tween(p, 0.8, { CFrame = p.CFrame + Vector3.new(0, 5, 0) })
	tween(t, 0.8, { TextTransparency = 1, TextStrokeTransparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Debris:AddItem(p, 0.85)
end

return Fx
