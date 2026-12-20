-- Эффекты: взрывы скиллов, осколки, цифры урона, звуки, тряска камеры.
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")
local SoundService = game:GetService("SoundService")

local Fx = { shake = 0 }

local folder = Instance.new("Folder")
folder.Name = "Fx"
folder.Parent = workspace

local rng = Random.new()
local NEON = Enum.Material.Neon

local function part(size, cf, color, tr, shape, mat)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Shape = shape or Enum.PartType.Block
	p.Size, p.CFrame, p.Color, p.Transparency, p.Material = size, cf, color, tr or 0, mat or NEON
	p.Parent = folder
	return p
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(o, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	tw:Play()
	return tw
end

local sounds = {
	hit = { "rbxasset://sounds/snap.mp3", 0.25, 0.7 },
	crunch = { "rbxasset://sounds/collide.wav", 0.5, 0.9 },
	boom = { "rbxasset://sounds/impact_explosion_03.mp3", 0.45, 1 },
	slash = { "rbxasset://sounds/swordslash.wav", 0.35, 0.9 },
	beam = { "rbxasset://sounds/Rocket shot.wav", 0.35, 1.2 },
	ui = { "rbxasset://sounds/clickfast.wav", 0.4, 1 },
	good = { "rbxasset://sounds/electronicpingshort.wav", 0.35, 1.2 },
	win = { "rbxasset://sounds/victory.wav", 0.5, 1 },
	hurt = { "rbxasset://sounds/uuhhh.mp3", 0.35, 1.2 },
}
local last = {}
function Fx.sound(name, pitch)
	local d = sounds[name]
	if not d or os.clock() - (last[name] or 0) < 0.05 then
		return
	end
	last[name] = os.clock()
	local s = Instance.new("Sound")
	s.SoundId, s.Volume = d[1], d[2]
	s.PlaybackSpeed = d[3] * (pitch or rng:NextNumber(0.9, 1.1))
	s.Parent = SoundService
	s:Play()
	Debris:AddItem(s, 4)
end

function Fx.addShake(k, pos)
	local cam = workspace.CurrentCamera
	if pos and cam then
		k *= math.clamp(1 - (cam.CFrame.Position - pos).Magnitude / 90, 0, 1)
	end
	Fx.shake = math.min(1.2, math.max(Fx.shake, k))
end

-- осколки летят по дуге без физики
local chunks = {}
function Fx.chunks(pos, color, n, power, mat, size)
	for _ = 1, n do
		if #chunks > 160 then
			return
		end
		local s = rng:NextNumber(0.5, 1.3) * (size or 1)
		local p = part(Vector3.one * s, CFrame.new(pos + rng:NextUnitVector() * 2), color, 0, nil, mat or Enum.Material.Slate)
		local v = rng:NextUnitVector() * power
		table.insert(chunks, { p = p, v = Vector3.new(v.X, math.abs(v.Y) + power * 0.5, v.Z), r = rng:NextUnitVector() * 9, t = 0, life = rng:NextNumber(0.45, 0.8), s = s })
	end
end

function Fx.step(dt)
	for i = #chunks, 1, -1 do
		local c = chunks[i]
		c.t += dt
		if c.t >= c.life then
			c.p:Destroy()
			chunks[i] = chunks[#chunks]
			chunks[#chunks] = nil
		else
			c.v -= Vector3.new(0, 90 * dt, 0)
			c.p.CFrame = (c.p.CFrame + c.v * dt) * CFrame.Angles(c.r.X * dt, c.r.Y * dt, c.r.Z * dt)
			c.p.Size = Vector3.one * c.s * (1 - (c.t / c.life) ^ 3)
		end
	end
	Fx.shake = math.max(0, Fx.shake - dt * 2.6)
	local k = Fx.shake * Fx.shake * 0.9
	return k > 0.001 and CFrame.new(rng:NextNumber(-k, k), rng:NextNumber(-k, k), 0) * CFrame.Angles(0, 0, rng:NextNumber(-k, k) * 0.03) or nil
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
	l.Color, l.Range, l.Brightness = color, math.min(60, r * 3), 6
	l.Parent = p
	tween(l, 0.45, { Brightness = 0 })
	Debris:AddItem(p, 0.5)
end

local seaEffects = {
	Earth = { smash = true, drill = true },
	Wind = { slash = true, storm = true },
	Water = { beam = true, smash = true },
}

local function streak(a, b, width, height, color, duration)
	local delta = b - a
	if delta.Magnitude < 0.05 then
		return
	end
	local up = math.abs(delta.Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
	local size = Vector3.new(width, height, delta.Magnitude + 0.04)
	local p = part(size, CFrame.lookAt((a + b) / 2, b, up), color, 0.08)
	tween(p, duration, { Transparency = 1, Size = Vector3.new(width * 0.25, height, size.Z) })
	Debris:AddItem(p, duration)
end

local function wake(s, c1, c2, element)
	local count = element == "Wind" and 7 or 9
	local rise = element == "Water" and 0.42 or 0.16
	for i = 1, count do
		local angle = i / count * math.pi * 2
		local forward = Vector3.new(math.cos(angle), 0, math.sin(angle))
		local side = Vector3.new(-forward.Z, 0, forward.X)
		local start = s.a + forward * s.r * 0.27
		local foot = s.a + (forward * 0.72 + side * 0.33) * s.r
		local crest = foot + Vector3.yAxis * s.r * rise * (i % 3 + 1) / 3
		streak(start, crest, s.r * 0.17, 0.16, c1, 0.33)
		streak(crest, foot + side * s.r * 0.18, s.r * 0.09, 0.1, c2, 0.29)
	end
end

local function current(s, c1, c2, kind)
	local axis = s.b - s.a
	local up = math.abs(axis.Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
	local frame = CFrame.lookAt(s.a, s.b, up)
	local previous
	for i = 0, 14 do
		local t = i / 14
		local turn = t * math.pi * (kind == "drill" and 7 or 4)
		local r = s.r * (kind == "drill" and (0.76 - 0.42 * t) or (0.48 + 0.22 * math.sin(t * math.pi)))
		local point = s.a + axis * t + (frame.RightVector * math.cos(turn) + frame.UpVector * math.sin(turn)) * r
		if previous then
			streak(previous, point, s.r * 0.22, s.r * 0.12, i % 3 == 0 and c2 or c1, 0.4)
		end
		previous = point
	end
	streak(s.a, s.b, s.r * 0.26, s.r * 0.16, c2, 0.28)
end

local function sailArc(shapes, c1, c2)
	for i = 2, #shapes do
		local a, b = shapes[i - 1], shapes[i]
		local r = (a.r + b.r) / 2
		local lift = Vector3.yAxis * r
		streak(a.a + lift * 0.23, b.a + lift * 0.23, r * 0.58, r * 0.13, c1, 0.37)
		streak(a.a + lift * 0.37, b.a + lift * 0.37, r * 0.38, r * 0.1, c2, 0.3)
	end
end

function Fx.burst(shapes, colors, kind, element)
	local c1, c2 = colors[1], colors[2]
	local theme = seaEffects[element]
	local useSeaEffect = theme and theme[kind]
	if useSeaEffect and kind == "slash" then
		sailArc(shapes, c1, c2)
	end
	for i, s in shapes do
		task.delay(kind == "storm" and (i - 1) * 0.05 or 0, function()
			if useSeaEffect then
				if s.b then
					current(s, c1, c2, kind)
				elseif kind ~= "slash" then
					wake(s, c1, c2, element)
				end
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
	flash(shapes[1].a, c1, shapes[1].r * (useSeaEffect and 0.85 or 2))
	Fx.addShake(0.45 + shapes[1].r * 0.03, shapes[1].a)
	Fx.sound(kind == "slash" and "slash" or kind == "beam" and "beam" or "boom")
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

-- красная зона, из которой надо убежать
function Fx.warn(shapes, t)
	local red = Color3.fromRGB(255, 45, 45)
	for _, s in shapes do
		local size, cf
		if s.b and (Vector3.new(s.b.X, 0, s.b.Z) - Vector3.new(s.a.X, 0, s.a.Z)).Magnitude > 1 then
			local len = (s.b - s.a).Magnitude
			cf = CFrame.lookAt((s.a + s.b) / 2 + Vector3.new(0, 0.25, 0), s.b + Vector3.new(0, 0.25, 0))
			size = Vector3.new(s.r * 2, 0.2, len)
			local p = part(size, cf, red, 0.65)
			local f = part(Vector3.new(0.2, 0.24, len), cf, red, 0.35)
			tween(f, t, { Size = Vector3.new(s.r * 2, 0.24, len) }, Enum.EasingStyle.Linear)
			Debris:AddItem(p, t)
			Debris:AddItem(f, t)
		else
			cf = CFrame.new(s.a + Vector3.new(0, 0.25, 0)) * CFrame.Angles(0, 0, math.pi / 2)
			local p = part(Vector3.new(0.2, s.r * 2, s.r * 2), cf, red, 0.65, Enum.PartType.Cylinder)
			local f = part(Vector3.new(0.24, 0.2, 0.2), cf, red, 0.35, Enum.PartType.Cylinder)
			tween(f, t, { Size = Vector3.new(0.24, s.r * 2, s.r * 2) }, Enum.EasingStyle.Linear)
			Debris:AddItem(p, t)
			Debris:AddItem(f, t)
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
