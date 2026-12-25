-- УДАРЫ МЕЧОМ (Tazo): замах, летящий полумесяц (crescent) и крест-накрест с рывком (cross).
-- Всё собрано из деталей, Beam, Trail и ParticleEmitter. Позу и мечи в руках рисует Rig:slash.
-- Blade.kit: общие помощники, ими же пользуются Frost и Demon.
-- Fx отдаёт сюда свои помощники (part, tween, chunks, addShake), чтобы не писать их дважды.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

return function(Fx, folder, part, tween)
	local Blade = {}
	local rng = Random.new()
	local NEON = Enum.Material.Neon
	local BLOCK, CYL = Enum.PartType.Block, Enum.PartType.Cylinder
	local hex = Color3.fromHex
	local ORANGE, GOLD, SMOKE = hex("FF8A1E"), hex("FFD36B"), hex("6E5A4C")
	local WHITE, BLUE = hex("F4FBFF"), hex("6FC8FF")
	-- на телефоне частиц вдвое меньше
	local QUALITY = UserInputService.TouchEnabled and not UserInputService.MouseEnabled and 0.34 or 1
	local SPARK, PUFF = "rbxasset://textures/particles/sparkles_main.dds", "rbxasset://textures/particles/smoke_main.dds"

	local function look(pos, d)
		return CFrame.lookAt(pos, pos + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis)
	end
	local function fade(from, to)
		return NumberSequence.new(from, to or 1)
	end

	-- частицы: texture, color, color2, size, size2, tr, life, speed, rate, up
	local function emitter(parent, o)
		local e = Instance.new("ParticleEmitter")
		e.Texture = o.texture or SPARK
		e.Color = ColorSequence.new(o.color, o.color2 or o.color)
		e.Size = NumberSequence.new(o.size, o.size2 or 0)
		e.Transparency = fade(o.tr or 0)
		e.Lifetime = NumberRange.new(o.life * 0.6, o.life)
		e.Speed = NumberRange.new(o.speed * 0.4, o.speed)
		e.SpreadAngle = Vector2.new(180, 180)
		e.Rotation = NumberRange.new(0, 360)
		e.RotSpeed = NumberRange.new(-200, 200)
		e.Drag = 3
		e.Acceleration = Vector3.new(0, o.up or 0, 0)
		e.LightEmission = o.texture == PUFF and 0.1 or 0.6 -- при 1 искры складываются в белое пятно
		e.Rate = (o.rate or 0) * QUALITY
		e.Enabled = o.rate ~= nil
		e.Parent = parent
		return e
	end
	-- одна вспышка частиц в точке
	local function puff(pos, n, o)
		local p = part(Vector3.one * 0.2, CFrame.new(pos), WHITE, 1)
		emitter(p, o):Emit(math.ceil(n * QUALITY))
		Debris:AddItem(p, o.life + 0.1)
	end
	local function light(pos, color, range, power, t)
		local p = part(Vector3.one * 0.2, CFrame.new(pos), color, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, math.min(Fx.LAMP_FAR, range), Fx.lux(power)
		l.Parent = p
		tween(l, t, { Brightness = 0 })
		Debris:AddItem(p, t + 0.05)
	end
	local function trail(p, a, b, c1, c2, life, tr)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Position, a1.Position = a, b
		a0.Parent, a1.Parent = p, p
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.Color, t.Transparency = ColorSequence.new(c1, c2), fade(tr or 0.1)
		t.Lifetime, t.LightEmission, t.FaceCamera, t.MinLength = life, 0.6, false, 0.05
		t.Parent = p
		return { a0, a1, t }
	end

	-- луч мимо героев и эффектов: блоки, пол арены
	local function cast(pos, dir)
		local skip = { folder }
		for _, p in Players:GetPlayers() do
			table.insert(skip, p.Character)
		end
		local rp = RaycastParams.new()
		rp.FilterType = Enum.RaycastFilterType.Exclude
		rp.FilterDescendantsInstances = skip
		return workspace:Raycast(pos, dir, rp)
	end
	-- докуда удар долетел на самом деле: блок по пути устоял, значит взрыв на нём, а не под землёй. Спрашивай в миг удара
	local function reach(from, to)
		local d = to - from
		local hit = d.Magnitude > 0.5 and cast(from, d)
		return hit and hit.Position - d.Unit * 0.3 or to, hit ~= nil and hit ~= false
	end
	-- земля под точкой
	local function ground(pos, depth)
		local h = cast(pos + Vector3.new(0, 1, 0), Vector3.new(0, -(depth or 14), 0))
		return h and h.Position
	end
	-- цвет и материал блока под точкой: из него вырываем камни
	local function stuff(pos)
		local h = cast(pos + Vector3.new(0, 2, 0), Vector3.new(0, -14, 0))
		local p = h and h.Instance
		if p and p:IsA("BasePart") and p.Transparency < 0.5 then
			return p.Color, p.Material
		end
		return hex("A08A66"), Enum.Material.Slate
	end
	-- сколько свободного места над точкой, не больше max
	local function room(pos, max)
		local h = cast(pos, Vector3.new(0, max, 0))
		return h and h.Position.Y - pos.Y or max
	end

	-- белая вспышка по краям экрана
	local edges
	local function flashEdges()
		if not edges then
			local gui = Instance.new("ScreenGui")
			gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "BladeFlash", true, 4, false
			edges = {}
			for i, o in { { 0, 0, 1, 0.22, 90 }, { 0, 0.78, 1, 0.22, 270 }, { 0, 0, 0.16, 1, 0 }, { 0.84, 0, 0.16, 1, 180 } } do
				local f = Instance.new("Frame")
				f.Position, f.Size = UDim2.fromScale(o[1], o[2]), UDim2.fromScale(o[3], o[4])
				f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, WHITE, 1
				local g = Instance.new("UIGradient")
				g.Rotation, g.Transparency = o[5], fade(0)
				g.Parent = f
				f.Parent = gui
				edges[i] = f
			end
			gui.Parent = Players.LocalPlayer:FindFirstChild("PlayerGui")
		end
		for _, f in edges do
			f.BackgroundTransparency = 0.3
			tween(f, 0.25, { BackgroundTransparency = 1 })
		end
	end

	-- копия детали тела той же формы. Простая коробка по её размеру тут не годится: у скина игрока детали гладкие, и за рывком летели светящиеся кирпичи
	local function shade(p, color, tr)
		if typeof(p) ~= "Instance" then
			return Fx.soft(part(p.Size, p.CFrame, color, tr)) -- у нашей модели это только размеры частей тела
		end
		local g = p:Clone()
		for _, o in g:GetChildren() do
			if not o:IsA("SpecialMesh") then
				o:Destroy()
			end
		end
		g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
		if g:IsA("MeshPart") then
			g.TextureID = ""
		end
		g.Material, g.Color, g.Transparency, g.CFrame, g.Parent = NEON, color, tr, p.CFrame, folder
		return g
	end
	-- остаточный силуэт: только крупные детали модели
	local function ghost(rig, c1, c2, life)
		life = life or 0.35
		for _, p in rig:body() do
			-- телефону хватает торса, головы, плеч и бёдер
			if QUALITY < 1 and p.Size.X * p.Size.Y * p.Size.Z < 0.4 * rig.scale ^ 3 then
				continue
			end
			local g = shade(p, c1 or BLUE, 0.55)
			tween(g, life, { Transparency = 1, Color = c2 or WHITE })
			Debris:AddItem(g, life + 0.05)
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: мечи наливаются светом, вокруг кружатся ветер и искры
	local swings = {}
	-- hands: какие мечи светятся, orbs: огоньки вокруг, ghosts: силуэты при рывке, gap: пауза между ними
	local ICE = hex("7FD8FF")
	local STYLE = {
		crescent = { c1 = ORANGE, c2 = GOLD, hands = { "R" }, orbs = 3, ghosts = 0 },
		cross = { c1 = BLUE, c2 = WHITE, hands = { "R", "L" }, orbs = 2, ghosts = 3, gap = 0.055 },
		lunge = { c1 = ICE, c2 = WHITE, hands = { "R" }, orbs = 0, ghosts = 4, gap = 0.045, life = 0.7 },
		spikes = { c1 = ICE, c2 = WHITE, hands = { "R" }, orbs = 0, ghosts = 0 },
	}
	local AFTER = 0.45 -- сколько ещё держать следы после удара

	local function drop(s)
		for _, i in s.items do
			i:Destroy()
		end
		if not s.rig.dead then
			s.rig:glow(nil)
		end
	end

	function Blade.swing(rig, kind, shape, wind)
		if not rig.blades then
			return rig:castSkill()
		end
		for i = #swings, 1, -1 do
			if swings[i].rig == rig then
				drop(swings[i])
				table.remove(swings, i)
			end
		end
		local st = STYLE[kind]
		local c1, c2 = st.c1, st.c2
		local d = shape.d or Vector3.zero
		rig:slash(kind, wind, Vector3.new(d.X, 0, d.Z))
		rig:glow(c2)
		local s = { rig = rig, kind = kind, st = st, wind = wind, t = 0, items = {}, orbs = {}, ghosts = 0 }
		local k = rig.scale
		for _, hand in st.hands do
			local steel = rig.blades[hand][1]
			local z = steel.Size.Z / 2
			for _, i in trail(steel, Vector3.new(0, 0, z), Vector3.new(0, 0, -z), c2, c1, 0.16) do
				table.insert(s.items, i)
			end
			table.insert(s.items, emitter(steel, { color = c2, color2 = c1, size = 0.5 * k, life = 0.35, speed = 5, rate = 45 }))
		end
		local n = st.orbs
		for i = 1, n do
			local o = part(Vector3.one * 0.1, CFrame.new(shape.a), c2, 1)
			trail(o, Vector3.new(0, 0.25 * k, 0), Vector3.new(0, -0.25 * k, 0), c2, c1, 0.22, 0.35)
			emitter(o, { color = c1, size = 0.35 * k, life = 0.3, speed = 3, rate = 25 })
			table.insert(s.orbs, { p = o, a = i / n * math.pi * 2, h = i })
			table.insert(s.items, o)
		end
		table.insert(swings, s)
	end

	local function stepSwings(dt)
		for i = #swings, 1, -1 do
			local s = swings[i]
			s.t += dt
			local center = s.rig.frames.root
			if s.rig.dead or s.t > s.wind + AFTER then
				drop(s)
				table.remove(swings, i)
				continue
			end
			if not center then
				continue
			end
			local k = math.min(1, s.t / s.wind)
			for _, o in s.orbs do
				-- спираль сжимается к герою
				local a = o.a + s.t * 15
				local r = (4.6 - 3 * k) * s.rig.scale
				o.p.CFrame = CFrame.new(center.Position + Vector3.new(math.cos(a) * r, (0.6 + o.h * 0.9 + k * 1.5) * s.rig.scale, math.sin(a) * r))
			end
			if s.ghosts < s.st.ghosts and s.t > s.wind - 0.1 + s.ghosts * s.st.gap then
				s.ghosts += 1
				ghost(s.rig, s.st.c1, s.st.c2, s.st.life)
			end
		end
	end

	---------------------------------------------------------------------------
	-- ПОЛУМЕСЯЦ: дуга из неоновых кусков, за ней огненная лента, перья-искры и дымка
	local waves = {}
	local ARC = 9

	-- светящаяся борозда на земле, гаснет за секунду
	local function groove(a, b, w, c1, c2, c3)
		c1, c2, c3 = c1 or GOLD, c2 or ORANGE, c3 or hex("5A1E08")
		local d = b - a
		local n = 6
		local flat = Vector3.new(d.X, 0, d.Z)
		if flat.Magnitude < 6 then
			return
		end
		local len = flat.Magnitude / n
		for i = 1, n do
			local at = ground(a + d * ((i - 0.5) / n))
			if at then
				local cf = look(at + Vector3.new(0, 0.06, 0), flat.Unit) * CFrame.Angles(0, rng:NextNumber(-0.06, 0.06), 0)
				local hot = part(Vector3.new(w * 0.16, 0.1, len), cf, c1, 0)
				local rim = part(Vector3.new(w * 0.34, 0.06, len), cf, c2, 0.4)
				tween(hot, 1, { Size = Vector3.new(0.05, 0.1, len), Color = c2, Transparency = 1 })
				tween(rim, 1, { Size = Vector3.new(0.1, 0.06, len), Color = c3, Transparency = 1 })
				Debris:AddItem(hot, 1.05)
				Debris:AddItem(rim, 1.05)
			end
		end
	end

	local function crescent(s)
		local w = s.w or s.r
		local d = (s.b - s.a).Unit
		local v = { a = s.a, b = s.b, d = d, w = w, t = 0, life = math.clamp((s.b - s.a).Magnitude / 170, 0.12, 0.34), parts = {}, offs = {} }
		local r = w * 1.12
		for layer = 1, 2 do
			for i = 0, ARC - 1 do
				local ang = (i / (ARC - 1) - 0.5) * 2.5
				-- посередине толще, к концам острее
				local thick = math.max(0.15, (math.cos(ang) - 0.25) * w * (layer == 1 and 0.42 or 0.85))
				local size = Vector3.new(r * 2.5 / (ARC - 1) * 1.15, layer == 1 and 0.55 or 0.3, thick)
				table.insert(v.parts, part(size, CFrame.new(s.a), layer == 1 and hex("FFF3CF") or ORANGE, layer == 1 and 0 or 0.4))
				table.insert(v.offs, CFrame.new(math.sin(ang) * r, 0, -math.cos(ang) * r + w * 0.55 + thick * 0.5) * CFrame.Angles(0, -ang, 0))
			end
		end
		local h = part(Vector3.new(w * 2, 0.2, 0.2), look(s.a, d), GOLD, 1)
		v.holder = h
		trail(h, Vector3.new(-w, 0, 0), Vector3.new(w, 0, 0), GOLD, ORANGE, 0.4, 0.55)
		trail(h, Vector3.new(0, 0.9, 0), Vector3.new(0, -0.9, 0), WHITE, ORANGE, 0.3, 0.3)
		emitter(h, { color = GOLD, color2 = ORANGE, size = 1, life = 0.6, speed = 9, rate = 130, up = 9 })
		emitter(h, { texture = PUFF, color = SMOKE, size = 1.6, size2 = 3.4, tr = 0.7, life = 0.7, speed = 3, rate = 30, up = 4 })
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = ORANGE, math.min(Fx.LAMP_FAR, w * 5), Fx.lux(5)
		l.Parent = h
		-- яркий луч от меча до волны
		local start = part(Vector3.one * 0.1, CFrame.new(s.a), GOLD, 1)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = start, h
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1, beam.FaceCamera = a0, a1, true
		beam.Width0, beam.Width1, beam.LightEmission = 0.2, w * 0.5, 0.6
		beam.Color, beam.Transparency = ColorSequence.new(ORANGE, GOLD), fade(0.8, 0.2)
		beam.Parent = start
		v.beam, v.start = beam, start
		table.insert(waves, v)
	end

	local function stepWaves(dt)
		for i = #waves, 1, -1 do
			local v = waves[i]
			v.t += dt
			local k = math.min(1, v.t / v.life)
			local cf = look(v.a:Lerp(v.b, k), v.d)
			local grow = 0.55 + 0.45 * math.min(1, k * 3)
			v.holder.CFrame = cf
			for n, p in v.parts do
				local o = v.offs[n]
				p.CFrame = cf * (CFrame.new(o.Position * grow) * o.Rotation)
			end
			if k >= 1 then
				table.remove(waves, i)
				for _, p in v.parts do
					tween(p, 0.18, { Transparency = 1, Size = p.Size * 1.3 })
					Debris:AddItem(p, 0.2)
				end
				for _, e in v.holder:GetChildren() do
					if e:IsA("ParticleEmitter") then
						e.Enabled = false
					elseif e:IsA("PointLight") then
						tween(e, 0.25, { Brightness = 0 })
					end
				end
				tween(v.beam, 0.25, { Width0 = 0, Width1 = 0 })
				Debris:AddItem(v.start, 0.3)
				Debris:AddItem(v.holder, 0.8)
				-- попадание
				groove(v.a, v.b, v.w)
				puff(v.b, 24, { color = GOLD, color2 = ORANGE, size = 1.2, life = 0.5, speed = 34 })
				Fx.chunks(v.b, GOLD, 8, 38, NEON, 0.6)
				light(v.b, GOLD, 34, 7, 0.35)
				Fx.addShake(0.5, v.a)
			end
		end
	end

	---------------------------------------------------------------------------
	-- КРЕСТ: X висит полсекунды и взрывается осколками света, на земле трещины
	local function cracks(pos, r)
		local at = ground(pos)
		if not at then
			return
		end
		for i = 1, 7 do
			local ang = i / 7 * math.pi * 2 + rng:NextNumber(-0.25, 0.25)
			local cf = CFrame.new(at + Vector3.new(0, 0.05, 0)) * CFrame.Angles(0, ang, 0)
			for k = 0, 1 do
				-- трещина из двух кусков с изломом
				local len = r * rng:NextNumber(0.4, 0.55)
				local mid = cf * CFrame.new(0, 0, -len / 2)
				local dark = part(Vector3.new(0.5 - k * 0.2, 0.08, len), mid, hex("141A26"), 0, BLOCK, Enum.Material.Slate)
				local glow = part(Vector3.new(0.2 - k * 0.08, 0.12, len), mid, BLUE, 0)
				tween(glow, 0.7, { Transparency = 1 })
				tween(dark, 1.3, { Transparency = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				Debris:AddItem(glow, 0.75)
				Debris:AddItem(dark, 1.35)
				cf = cf * CFrame.new(0, 0, -len) * CFrame.Angles(0, rng:NextNumber(-0.6, 0.6), 0)
			end
		end
	end

	local function cross(s, focus)
		local r = s.r
		local d = s.d or Vector3.zAxis
		local pos = s.a + (math.abs(d.Y) < 0.7 and Vector3.new(0, r * 0.35, 0) or Vector3.zero)
		local cf = look(pos, d)
		local len = r * 2.5
		for i, turn in { -1, 1 } do
			task.delay((i - 1) * 0.07, function()
				local c = cf * CFrame.Angles(0, 0, turn * math.pi / 4)
				-- белая середина и голубое сияние
				for layer, o in { { WHITE, 0.07, 0 }, { BLUE, 0.2, 0.5 } } do
					local bar = part(Vector3.new(len * 0.15, r * o[2], 0.2 * layer), c, o[1], o[3])
					tween(bar, 0.07, { Size = Vector3.new(len, r * o[2], 0.2 * layer) })
					Debris:AddItem(bar, 0.5)
				end
				puff(pos, 10, { color = WHITE, color2 = BLUE, size = 0.9, life = 0.35, speed = 26 })
			end)
		end
		light(pos, BLUE, math.min(45, r * 6), 7, 0.5)
		cracks(s.a, r)
		Fx.addShake(1.15, s.a)
		if focus then
			Fx.stopUntil = os.clock() + 0.08
			flashEdges()
		end
		task.delay(0.5, function()
			for _, turn in { -1, 1 } do
				for k = -1, 1 do
					local at = cf * CFrame.Angles(0, 0, turn * math.pi / 4) * CFrame.new(k * len * 0.33, 0, 0)
					Fx.chunks(at.Position, k == 0 and WHITE or BLUE, 3, 30, NEON, 0.6)
				end
			end
			puff(pos, 26, { color = WHITE, color2 = BLUE, size = 1.3, life = 0.5, speed = 38 })
			local ring = part(Vector3.new(0.2, r, r), cf * CFrame.Angles(0, math.pi / 2, 0), WHITE, 0.3, CYL)
			tween(ring, 0.3, { Size = Vector3.new(0.05, r * 3, r * 3), Transparency = 1 })
			Debris:AddItem(ring, 0.35)
			light(pos, WHITE, math.min(40, r * 5), 5, 0.3)
		end)
	end

	-- focus: свой удар или удар босса по нам. Тогда есть пауза и вспышка на экране.
	function Blade.burst(shapes, kind, focus)
		if kind == "crescent" then
			crescent(shapes[1])
		else
			cross(shapes[1], focus)
		end
	end

	function Blade.step(dt)
		stepSwings(dt)
		stepWaves(dt)
	end

	-- капли или снежинки стягиваются к точке за время wind
	local function gather(pos, size, wind, c1, c2, scale)
		local p = part(Vector3.one * size, CFrame.new(pos), WHITE, 1)
		local e = emitter(p, { color = c1, color2 = c2, size = 0.1, size2 = 0.6 * (scale or 1), life = wind, speed = size * 0.9 / wind, rate = 90 })
		e.Shape, e.ShapeStyle, e.ShapeInOut = Enum.ParticleEmitterShape.Sphere, Enum.ParticleEmitterShapeStyle.Surface, Enum.ParticleEmitterShapeInOut.Inward
		e.Drag = 0
		task.delay(wind * 0.7, function()
			e.Enabled = false
		end)
		Debris:AddItem(p, wind * 1.8)
	end

	Blade.kit = {
		gather = gather, shade = shade,
		look = look, fade = fade, emitter = emitter, puff = puff, light = light, trail = trail, ground = ground, stuff = stuff, room = room, cast = cast, reach = reach, groove = groove,
		QUALITY = QUALITY, PUFF = PUFF, SPARK = SPARK,
	}
	return Blade
end
