-- ОГОНЬ RUKKO: удар пяткой и пожар (bonfire), огненное торнадо (cyclone), три фаербола (suns).
-- Огонь собран слоями: золотое ядро, коралловые языки, малиновые края, искры, дым, свет на земле.
-- Время берём из фигур сервера (s.t, s.go, s.till), позу танца рисует Rig:dance. Частые детали из пула.
-- На телефоне частиц и деталей вдвое меньше (kit.QUALITY). Пожар и торнадо гаснут, если хозяин пропал или ушёл далеко.
local Players = game:GetService("Players")

return function(Fx, part, tween, Blade)
	local Bonfire = {}
	local kit = Blade.kit
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Balance)
	local Cine, Drop = Fx.Cine, Fx.Drop
	local Inferno = require(script.Parent.Inferno)(part, kit, nil, Fx.Drop)
	local Sprites = require(script.Parent.Sprites)(part, tween, kit, Fx.Drop) -- огонь картинками (пока только у Q)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF = Vector3.new, CFrame.new
	local NEON, SLATE, SMOOTH, BASALT = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.SmoothPlastic, Enum.Material.Basalt
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	-- огонь: золотой в центре, коралловый, по краям малиновый
	local CORE, GOLD, CORAL, CRIM = hex("FFE08A"), hex("FFC23D"), hex("FF7A4D"), hex("C2183F")
	local EMBER, ASH, SMOKE, SCORCH, ROCK = hex("FF9A3C"), hex("2E2624"), hex("5A4A46"), hex("1E1512"), hex("5C4A40")
	local Q = kit.QUALITY
	local LOW = Q < 1
	local HIDE = CF(0, 1e4, 0)
	local TAU = math.pi * 2

	---------------------------------------------------------------------------
	-- ПУЛ: детали не удаляются, а прячутся до следующего скилла
	local pools = {}
	local function take(key, make)
		local list = pools[key]
		return list and table.remove(list) or make()
	end
	local function give(key, q)
		q.Transparency, q.CFrame = 1, HIDE
		pools[key] = pools[key] or {}
		if #pools[key] < 120 then
			table.insert(pools[key], q)
		else
			q:Destroy()
		end
	end
	local function egg(color, mat)
		local q = part(Vector3.one, HIDE, color, 1, nil, mat or NEON)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = q
		return q
	end
	local function newFlame()
		return egg(CORAL)
	end
	local function newSeg()
		return part(Vector3.one, HIDE, CORAL, 1, nil, NEON)
	end
	local function newDisc()
		return part(V(0.08, 1, 1), HIDE, SCORCH, 1, CYL, SMOOTH)
	end
	local function newRock()
		return part(Vector3.one, HIDE, ROCK, 1, nil, BASALT)
	end
	-- фаербол: ядро-шар с лентой и искрами
	local function newSun()
		local q = part(Vector3.one, HIDE, CORE, 1, BALL)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = q, q
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.FaceCamera, t.LightEmission, t.MinLength, t.Enabled = true, 1, 0.05, false
		t.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, CORE), ColorSequenceKeypoint.new(0.35, CORAL), ColorSequenceKeypoint.new(1, CRIM) })
		t.Transparency = NumberSequence.new(0.05, 1)
		t.Parent = q
		local e = kit.emitter(q, { color = GOLD, color2 = CRIM, size = 0.5, size2 = 0, life = 0.45, speed = 6, rate = 60, up = 4 })
		e.Enabled = false
		return q
	end

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	-- ШУМ: огонь дёргается неровно, а не по синусу. n1: число -1..1, seed у каждого языка свой
	local gustT = 0 -- время ветра, стоит на паузе вместе с огнём
	local function n1(seed, t)
		return math.clamp(math.noise(seed + 0.37, t, 0.61) * 1.8, -1, 1)
	end
	-- порыв ветра в точке: соседние языки клонятся вместе, волна идёт через весь пожар
	local function gust(pos)
		local x, z = pos.X * 0.11, pos.Z * 0.11
		return math.clamp(math.noise(x, z, gustT * 1.1) * 1.8, -1, 1), math.clamp(math.noise(x + 31.7, z + 5.3, gustT * 1.1) * 1.8, -1, 1)
	end
	local function ground(pos)
		return kit.ground(pos + V(0, 3, 0)) or pos
	end
	local function flatAt(pos)
		return CF(pos) * CFrame.Angles(0, 0, math.pi / 2)
	end
	local function groundCF(pos)
		return CF(pos + V(0, 0.15, 0)) * CFrame.Angles(math.pi / 2, 0, 0)
	end
	local function flatDir(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	-- блок от a до b (длина по Z)
	local function beam(q, a, b, w, h)
		local len = math.max(0.05, (b - a).Magnitude)
		q.Size = V(w, h or w, len)
		q.CFrame = CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis)
	end
	local function alive(rig)
		return rig and not rig.dead and rig.frames.root ~= nil
	end
	local function scaleOf(rig)
		return rig and math.clamp(rig.scale, 1, 2.2) or 1
	end
	local function footOf(rig, side)
		local foot, leg = rig.crewOn and rig.frames["foot" .. side], rig.frames["leg" .. side]
		if foot then
			return (foot * CF(0, -0.2 * rig.scale, -0.2 * rig.scale)).Position -- настоящая ступня: колено сгибается
		end
		return leg and (leg * CF(0, -1.9 * rig.scale, -0.14 * rig.scale)).Position
	end
	local function sparks(pos, n, speed, size)
		kit.puff(pos, n, { color = CORE, color2 = CRIM, size = size or 0.35, life = 0.6, speed = speed or 18, up = 6 })
	end
	local function smoke(pos, n, size, life, tr)
		kit.puff(pos, n, { texture = kit.PUFF, color = SMOKE, color2 = ASH, size = size, size2 = size * 2.4, tr = tr or 0.55, life = life or 1.4, speed = size * 2.5, up = 4 })
	end

	---------------------------------------------------------------------------
	-- ЯЗЫКИ ПЛАМЕНИ: вытянутые неоновые шары, мерцают и тянутся вверх. owner: кому принадлежат (пожар, столб)
	local flames = {}
	-- o: pos, h (высота), w (ширина), color, tr, life (nil = пока не уберут), grow (время роста), up (скорость вверх)
	local function flame(o)
		local q = take("flame", newFlame)
		q.Color, q.Material, q.Transparency = o.color or CORAL, NEON, 1
		o.q, o.t, o.ph, o.k = q, 0, rng:NextNumber(0, 10), 1
		table.insert(flames, o)
		return o
	end
	local function stepFlames(dt)
		for i = #flames, 1, -1 do
			local o = flames[i]
			o.t += dt
			if o.dead or (o.life and o.t >= o.life) then
				table.remove(flames, i)
				give("flame", o.q)
				continue
			end
			local grow = ss(0, o.grow or 0.12, o.t)
			local fade = o.life and 1 - ss(o.life * 0.55, o.life, o.t) or 1
			local k = grow * fade * o.k
			-- высота: медленные всплески и мелкая дрожь
			local fl = 1 + 0.3 * n1(o.ph, o.t * 3.6) + 0.14 * n1(o.ph + 20, o.t * 10)
			local h, w = o.h * k * fl, o.w * math.max(0.2, k) * (2 - fl) * 0.9
			if o.up then
				o.pos += V(0, o.up * dt, 0)
			end
			-- основание стоит на месте, верхушку клонит ветром и немного своей дрожью
			local gx, gz = gust(o.pos)
			local lx, lz = gx * 0.42 + n1(o.ph + 40, o.t * 4) * 0.1, gz * 0.42 + n1(o.ph + 60, o.t * 4) * 0.1
			o.q.Size = V(w, math.max(0.05, h), w)
			o.q.CFrame = CF(o.pos) * CFrame.Angles(lz, 0, -lx) * CF(0, h * 0.42, 0)
			o.q.Transparency = 1 - (1 - (o.tr or 0)) * math.clamp(k * 1.4, 0, 1)
		end
	end
	-- три слоя: малиновый край, коралловый язык, золотое ядро
	local function tongue(pos, h, w, life, extra)
		local out = {}
		for i, l in { { CRIM, 1.2, 1.25, 0.45 }, { CORAL, 1, 1, 0.38 }, { CORE, 0.66, 0.55, 0 } } do
			if LOW and i == 1 then
				continue -- телефону хватает языка и ядра
			end
			local o = { pos = pos + V(0, (i - 1) * 0.04, 0), h = h * l[2], w = w * l[3], color = l[1], tr = l[4], life = life }
			if extra then
				for k, v in extra do
					o[k] = v
				end
			end
			table.insert(out, flame(o))
		end
		return out
	end

	---------------------------------------------------------------------------
	-- КОЛЬЦО огня: в плоскости XY у cf, растёт от r0 до r1
	local rings = {}
	local function ring(cf, r0, r1, life, color, n, thick)
		local v = { cf = cf, r0 = r0, r1 = r1, life = life, t = 0, parts = {}, thick = thick or 1 }
		for i = 1, LOW and math.min(n, r1 < 5 and 8 or 12) or n do -- у большого кольца меньше 12 кусков: видно углы
			local q = take("flame", newFlame)
			q.Color, q.Material = i % 3 == 0 and CORE or color, NEON
			v.parts[i] = q
		end
		table.insert(rings, v)
	end
	local function stepRings(dt)
		for i = #rings, 1, -1 do
			local v = rings[i]
			v.t += dt
			local k = math.min(1, v.t / v.life)
			if k >= 1 then
				table.remove(rings, i)
				for _, q in v.parts do
					give("flame", q)
				end
				continue
			end
			local rad = v.r0 + (v.r1 - v.r0) * (1 - (1 - k) ^ 3)
			local n = #v.parts
			for j, q in v.parts do
				local a = j / n * TAU
				q.Size = V((0.3 + 0.6 * (1 - k)) * v.thick, rad * TAU / n * 2.1 + 0.15, (0.25 + 0.9 * (1 - k)) * v.thick)
				q.CFrame = v.cf * CF(math.cos(a) * rad, math.sin(a) * rad, 0) * CFrame.Angles(0, 0, a)
				q.Transparency = 0.15 + 0.85 * k * k
			end
		end
	end

	-- раскалённые трещины: сначала светятся оранжевым, потом темнеют и гаснут
	local function cracks(pos, n, len, life)
		local g = pos + V(0, 0.07, 0)
		local w0 = 0.22 * math.sqrt(len / 4)
		local all = LOW and math.ceil(n * 0.4) or n
		for i = 1, all do
			local ang = i / all * TAU + rng:NextNumber(-0.3, 0.3)
			local at = g
			local L = len * rng:NextNumber(0.6, 1)
			for k = 1, 2 do
				ang += rng:NextNumber(-0.5, 0.5)
				local l = L * (k == 1 and 0.55 or 0.45)
				local to = at + V(math.cos(ang) * l, 0, math.sin(ang) * l)
				local q = take("seg", newSeg)
				q.Color, q.Material, q.Transparency = EMBER, NEON, 0.05
				local w = w0 * (k == 1 and 1 or 0.6)
				q.CFrame = CFrame.lookAt((at + to) / 2, to)
				q.Size = V(w, 0.06, 0.1)
				Drop.part(q, life)
				tween(q, 0.1 + 0.06 * k, { Size = V(w, 0.06, l) })
				task.delay(life * 0.35, tween, q, life * 0.3, { Color = CRIM })
				task.delay(life * 0.65, tween, q, life * 0.35, { Transparency = 1 })
				task.delay(life + 0.05, give, "seg", q)
				at = to
			end
		end
	end
	-- пятно на земле: тихо гаснет
	local function mark(pos, r, color, tr, life, mat)
		local d = take("disc", newDisc)
		d.Color, d.Material, d.Size, d.CFrame, d.Transparency = color, mat or SMOOTH, V(0.06, r * 2, r * 2), flatAt(pos + V(0, 0.05, 0)), tr
		Drop.part(d, life - 0.02)
		tween(d, life, { Transparency = 1 })
		task.delay(life, give, "disc", d)
		return d
	end
	-- огненный купол взрыва: золотое ядро и малиновая оболочка
	local function dome(pos, r, life)
		for i, l in { { CORE, 0.45, 0 }, { CORAL, 0.8, 0.2 }, { CRIM, 1, 0.5 } } do
			local q = take("flame", newFlame)
			q.Color, q.Material, q.Transparency = l[1], NEON, l[3]
			q.Size = V(r, r * 0.6, r) * 0.3 * l[2]
			q.CFrame = CF(pos)
			tween(q, life * (0.7 + i * 0.1), { Size = V(r * 2, r * 1.3, r * 2) * l[2], Transparency = 1 })
			task.delay(life + 0.05, give, "flame", q)
		end
	end
	-- раскалённые обломки: летят по дуге и гаснут
	local embers = {}
	local function hotRocks(pos, n, speed, size)
		for _ = 1, math.ceil(n * Q) do
			if #embers > 120 then
				return
			end
			local q = take("rock", newRock)
			local s = (size or 0.6) * rng:NextNumber(0.6, 1.3)
			q.Size, q.Color, q.Material, q.Transparency = Vector3.one * s, rng:NextNumber() < 0.5 and EMBER or ROCK, rng:NextNumber() < 0.5 and NEON or BASALT, 0
			local v = rng:NextUnitVector() * speed
			table.insert(embers, { q = q, key = "rock", pos = pos + rng:NextUnitVector(), v = V(v.X, math.abs(v.Y) + speed * 0.5, v.Z), t = 0, life = rng:NextNumber(0.6, 1), s = s, g = 80, spin = rng:NextUnitVector() * 8 })
		end
	end
	-- дождь углей: мелкие угольки разлетаются вверх и медленно падают, по дороге тускнеют
	local function emberRain(pos, n, speed)
		for _ = 1, math.ceil(n * Q) do
			if #embers > 160 then
				return
			end
			local q = take("flame", newFlame)
			local s = rng:NextNumber(0.22, 0.45)
			q.Size, q.Color, q.Material, q.Transparency = Vector3.one * s, rng:NextNumber() < 0.4 and CORE or EMBER, NEON, 0
			local v = rng:NextUnitVector() * speed * rng:NextNumber(0.4, 1)
			table.insert(embers, { q = q, key = "flame", pos = pos, v = V(v.X, math.abs(v.Y) * 0.8 + speed * 0.6, v.Z), t = 0, life = rng:NextNumber(1.1, 1.9), s = s, g = 14, drag = 1.6, dim = true })
		end
	end
	local function stepEmbers(dt)
		for i = #embers, 1, -1 do
			local o = embers[i]
			o.t += dt
			if o.t >= o.life then
				embers[i] = embers[#embers]
				embers[#embers] = nil
				give(o.key, o.q)
				continue
			end
			o.v = o.v * math.max(0, 1 - dt * (o.drag or 0)) - V(0, o.g * dt, 0)
			o.pos += o.v * dt
			local k = o.t / o.life
			o.q.CFrame = o.spin and CF(o.pos) * CFrame.Angles(o.spin.X * o.t, o.spin.Y * o.t, 0) or CF(o.pos)
			o.q.Size = Vector3.one * o.s * (1 - k ^ 3)
			if o.dim then
				o.q.Color = EMBER:Lerp(CRIM, k)
				o.q.Transparency = ss(0.6, 1, k)
			end
		end
	end

	-- мягкая коралловая вспышка по краям экрана (не белая)
	local edges
	local function glowEdges(strength)
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
		if not pg then
			return
		end
		if not edges then
			local gui = Instance.new("ScreenGui")
			gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "BonfireGlow", true, 4, false
			edges = {}
			for i, o in { { 0, 0, 1, 0.2, 90 }, { 0, 0.8, 1, 0.2, 270 }, { 0, 0, 0.14, 1, 0 }, { 0.86, 0, 0.14, 1, 180 } } do
				local f = Instance.new("Frame")
				f.Position, f.Size = UDim2.fromScale(o[1], o[2]), UDim2.fromScale(o[3], o[4])
				f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, CORAL, 1
				local g = Instance.new("UIGradient")
				g.Rotation, g.Transparency = o[5], NumberSequence.new(0, 1)
				g.Parent = f
				f.Parent = gui
				edges[i] = f
			end
			gui.Parent = pg
		end
		for _, f in edges do
			f.BackgroundTransparency = 1 - strength
			tween(f, 0.45, { BackgroundTransparency = 1 })
		end
	end
	local function impactFeel(pos, shake, stop, edge, focus)
		Fx.addShake(shake, pos)
		Fx.addGlow(shake * 0.8, pos)
		if focus then
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			glowEdges(edge)
			Cine.impact(math.min(1, shake * 0.85))
		end
	end

	-- огненные ленты за ногой: Trail на подошве модели
	local function footTrail(rig, side, w, life, c1, c2)
		local foot = rig.feet and rig.feet[side]
		if not foot then
			return nil
		end
		local s = rig.scale
		return kit.trail(foot, V(0, 0.1, -w * s), V(0, 0.1, w * s), c1, c2, life, 0.05)
	end
	local function dropTrail(list)
		for _, o in list or {} do
			o:Destroy()
		end
	end

	---------------------------------------------------------------------------
	-- ПОЖАР: горит на месте удара, раз в полсекунды вспыхивает (там же бьёт сервер), потом плавно гаснет
	local fires = {}
	-- блоки в пожаре краснеют (только у нас на экране, потом цвет возвращается)
	local function hotBlocks(f)
		if not OverlapParams or not workspace:FindFirstChild("Plots") then
			return
		end
		local ok, list = pcall(function()
			local op = OverlapParams.new()
			op.FilterType = Enum.RaycastFilterType.Include
			op.FilterDescendantsInstances = { workspace.Plots }
			op.MaxParts = 40
			return workspace:GetPartBoundsInRadius(f.c, f.r, op)
		end)
		if not ok then
			return
		end
		for _, q in list do
			if q:GetAttribute("k") and not f.tint[q] then
				f.tint[q] = q.Color
			end
		end
	end
	local function startFire(o)
		local s = o.k
		local f = {
			owner = o.rig, c = o.c, r = o.r, t = 0, till = o.till, tongues = {}, tint = {}, heroId = o.heroId,
		}
		-- всё в пожаре падает на землю само по себе: сломали блок под одним языком, упал только он
		f.drops = {}
		local function fall(at, move, land)
			table.insert(f.drops, Drop.add({ pos = at, move = move, land = land }))
		end
		local n = math.ceil((LOW and 5 or 16) * math.clamp(o.r / 6, 0.7, 1.6))
		local pics = Sprites.ready()
		for i = 1, pics and 0 or n do
			local ang = i / n * TAU + rng:NextNumber(-0.25, 0.25)
			local d = o.r * math.sqrt(rng:NextNumber(0.05, 0.85))
			local at = ground(o.c + V(math.cos(ang) * d, 0, math.sin(ang) * d))
			local big = 1 - d / o.r * 0.55
			local three = tongue(at, rng:NextNumber(3.2, 4.8) * big * s, rng:NextNumber(1.1, 1.6) * big * s, nil, { grow = 0.25 + i * 0.03 })
			for _, t in three do
				table.insert(f.tongues, t)
			end
			fall(at, function(dy)
				for _, t in three do
					t.pos += V(0, dy, 0)
				end
			end, function(v)
				if v > 14 then
					sparks(three[1].pos + V(0, 0.4, 0), 4, 10, 0.28)
				end
			end)
		end
		-- угли на земле, обожжённое пятно, тёплое свечение
		-- пятно собрано из кусков: каждый лежит на своём блоке
		f.scorch, f.glow = {}, {}
		for i = 0, LOW and 3 or 8 do
			local a = i / (LOW and 3 or 8) * TAU
			local d = i == 0 and 0 or o.r * 0.62
			local at = ground(o.c + V(math.cos(a) * d, 0, math.sin(a) * d))
			local w = o.r * (i == 0 and 1.1 or 0.85)
			local dark, warm = take("disc", newDisc), take("disc", newDisc)
			dark.Color, dark.Material, dark.Transparency = SCORCH, SMOOTH, 0.05
			dark.Size, dark.CFrame = V(0.05, w, w), flatAt(at + V(0, 0.04 + i * 0.004, 0))
			warm.Color, warm.Material, warm.Transparency = CORAL, NEON, 0.7
			warm.Size, warm.CFrame = V(0.05, w * 0.72, w * 0.72), flatAt(at + V(0, 0.09 + i * 0.004, 0))
			table.insert(f.scorch, dark)
			table.insert(f.glow, warm)
			fall(at, function(dy)
				dark.CFrame += V(0, dy, 0)
				warm.CFrame += V(0, dy, 0)
			end)
		end
		f.coals = {}
		for i = 1, LOW and 3 or 10 do
			local ang, d = rng:NextNumber(0, TAU), o.r * math.sqrt(rng:NextNumber())
			local q = take("rock", newRock)
			q.Size, q.Material, q.Color, q.Transparency = Vector3.one * rng:NextNumber(0.35, 0.7) * s, NEON, EMBER, 0
			local at = ground(o.c + V(math.cos(ang) * d, 0, math.sin(ang) * d))
			q.CFrame = CF(at + V(0, 0.15, 0)) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0)
			f.coals[i] = q
			fall(at, function(dy)
				q.CFrame += V(0, dy, 0)
			end)
		end
		-- искры и дым идут сами, пока горит
		f.holder = part(Vector3.one * 0.2, CF(ground(o.c) + V(0, 0.6, 0)), CORAL, 1)
		f.spark = kit.emitter(f.holder, { color = CORE, color2 = CRIM, size = 0.3, size2 = 0, life = 1.1, speed = 7, rate = 26, up = 9 })
		f.spark.Shape = Enum.ParticleEmitterShape.Disc
		f.holder.Size = V(o.r * 1.6, 0.2, o.r * 1.6)
		f.smoke = kit.emitter(f.holder, { texture = kit.PUFF, color = SMOKE, color2 = ASH, size = 1.4 * s, size2 = 3.2 * s, tr = 0.72, life = 2.2, speed = 2.5, rate = 4, up = 3 })
		if pics then
			-- пламя картинками: в середине высокое, по краям ниже
			f.smoke:Destroy()
			f.smoke = Sprites.emitter(f.holder, "smoke", { color = SMOKE, size = 5 * s, from = 0.5, tr = 0.45, life = 2, speed = 2, rate = 3, up = 4, tilt = 180, spin = 25, lit = 0.6, flat = true })
			f.pics = {}
			for _, l in { { 7 * s, 0.9, 9 }, { 4.4 * s, 1.75, 15 } } do
				local base = part(V(o.r * l[2], 0.2, o.r * l[2]), CF(ground(o.c) + V(0, l[1] * 0.34, 0)), CORAL, 1)
				local rate = l[3] * math.clamp(o.r / 6, 0.7, 1.6)
				local e = Sprites.emitter(base, "flame", { size = l[1], life = 0.95, speed = 0.8, up = 1.5, rate = rate, loop = true, tilt = 7, glow = 0.55, flat = true })
				table.insert(f.pics, { base = base, e = e, rate = rate })
			end
		end
		f.light = Instance.new("PointLight")
		f.light.Color, f.light.Range, f.light.Brightness, f.light.Shadows = CORAL, o.r * 3.2, 0, false
		f.light.Parent = f.holder
		-- середина: свет, искры, дым и картинки
		fall(ground(o.c), function(dy)
			f.c += V(0, dy, 0)
			f.holder.CFrame += V(0, dy, 0)
			for _, l in f.pics or {} do
				l.base.CFrame += V(0, dy, 0)
			end
		end)
		f.sound = Fx.heroLoop(o.heroId, "b1", o.c)
		for _, snd in f.sound do
			snd.Volume = 0
			tween(snd, 0.5, { Volume = snd:GetAttribute("vol") or 0.3 })
		end
		hotBlocks(f)
		table.insert(fires, f)
		-- у одного хозяина не больше пожаров, чем на сервере: старый гаснет
		local mine = {}
		for _, g in fires do
			if g.owner == f.owner and not g.out then
				table.insert(mine, g)
			end
		end
		for i = 1, #mine - Balance.Burn.max do
			mine[i].till = math.min(mine[i].till, os.clock() + 0.5)
		end
		return f
	end
	-- вспышка на тике пожара: там же сервер наносит урон
	local function fireTick(f, k)
		if f.out then
			return
		end
		local ang, d = rng:NextNumber(0, TAU), f.r * math.sqrt(rng:NextNumber()) * 0.8
		local at = ground(f.c + V(math.cos(ang) * d, 0, math.sin(ang) * d))
		local pics = Sprites.ready()
		if pics then
			Sprites.flame(at, f.r * rng:NextNumber(0.9, 1.25), 0.6)
		else
			tongue(at, rng:NextNumber(2.5, 3.8), rng:NextNumber(0.7, 1), 0.55)
		end
		sparks(at + V(0, 0.8, 0), 8, 14, 0.3)
		if k % 3 == 0 and not pics then
			cracks(at, 4, f.r * 0.5, 1.6)
		end
		if k % 2 == 1 and not LOW then
			Fx.chunks(at + V(0, 0.6, 0), EMBER, 1, 16, NEON, 0.4)
		end
	end
	local function stepFires(dt)
		local now = os.clock()
		for i = #fires, 1, -1 do
			local f = fires[i]
			f.t += dt
			-- хозяин пропал (смена героя, смерть, вышел) или ушёл далеко (другое место): пожар гаснет
			if not f.out then
				local owner = f.owner
				local gone = owner and (not alive(owner) or (owner.frames.root * Vector3.zero - f.c).Magnitude > 160)
				if gone then
					f.till = math.min(f.till, now + 0.45)
				end
			end
			local left = f.till - now
			local fade = math.clamp(left / 0.6, 0, 1) -- 1 = горит, 0 = погас
			local warm = ss(0, 0.35, f.t) * fade
			for _, t in f.tongues do
				t.k = 0.25 + 0.75 * fade
			end
			f.light.Brightness = (2.2 + 0.9 * n1(f.c.X, f.t * 5) + 0.4 * n1(f.c.Z + 9, f.t * 13)) * warm
			Fx.keepGlow(0.28 * warm, f.c)
			for j, q in f.glow do
				q.Transparency = 1 - (0.32 + 0.12 * n1(f.c.X + j * 3, f.t * 5)) * warm
			end
			f.spark.Rate = 26 * Q * fade
			f.smoke.Rate = (f.pics and 3 or 4 + 3 * (1 - fade)) * Q * math.min(1, f.t * 2)
			local gx, gz = gust(f.c)
			for _, l in f.pics or {} do
				l.e.Rate = l.rate * Q * fade
				l.e.Acceleration = V(gx * 5, 1.5, gz * 5)
			end
			for _, q in f.coals do
				q.Color = CRIM:Lerp(EMBER, 0.4 + 0.6 * fade * (0.75 + 0.25 * n1(q.Size.X * 50, f.t * 2.5)))
			end
			-- блоки в огне наливаются красным, потом остывают
			for q, c0 in f.tint do
				if q.Parent then
					q.Color = c0:Lerp(hex("C2412A"), 0.55 * warm)
				end
			end
			if left <= 0 and not f.out then
				f.out = true
				-- остывает ещё секунду с лишним и всё это время может падать
				for _, d in f.drops do
					d.till = os.clock() + 0.5
				end
				for _, t in f.tongues do
					t.dead = true
				end
				for q, c0 in f.tint do
					if q.Parent then
						q.Color = c0
					end
				end
				Fx.fadeLoop(f.sound, 0.8)
				-- остаётся лёгкий дымок, угли тускнеют
				if not f.pics then
					smoke(ground(f.c) + V(0, 0.8, 0), 4, 1.2, 2.4, 0.75)
				end
				f.spark.Enabled, f.smoke.Enabled = false, false
				for _, l in f.pics or {} do
					l.e.Enabled = false
					task.delay(1.1, function()
						l.base:Destroy()
					end)
				end
				for _, q in f.coals do
					tween(q, 0.9, { Color = ASH, Transparency = 1 })
					task.delay(0.95, give, "rock", q)
				end
				for _, q in f.scorch do
					tween(q, 1.6, { Transparency = 1 })
					task.delay(1.65, give, "disc", q)
				end
				for _, q in f.glow do
					tween(q, 0.5, { Transparency = 1 })
					task.delay(0.55, give, "disc", q)
				end
				task.delay(2.5, function()
					f.holder:Destroy()
				end)
				table.remove(fires, i)
			end
		end
	end

	---------------------------------------------------------------------------
	-- ТОРНАДО: три слоя спиралей с разной скоростью, внутри искры и камни. grow: 0..1, open: 0..1 (раскрылось цветком)
	local twisters = {}
	local LAYERS = {
		{ arms = 2, segs = 12, color = CORE, w = 0.55, tr = 0.05, speed = 9, r0 = 0.5, r1 = 0.55, twist = 0.3 },
		{ arms = 3, segs = 14, color = CORAL, w = 0.95, tr = 0.15, speed = 6.2, r0 = 0.75, r1 = 0.95, twist = 0.26 },
		{ arms = 3, segs = 14, color = CRIM, w = 1.4, tr = 0.45, speed = -4.2, r0 = 1.0, r1 = 1.25, twist = 0.22 },
	}
	local function newTwister(o)
		local v = { c = o.c, r = o.r, h = o.h, t0 = o.t0, spinAt = o.spinAt, openAt = o.openAt, owner = o.rig, layers = {}, rocks = {}, t = 0 }
		for _, L in LAYERS do
			local layer = { L = L, parts = {} }
			local segs = LOW and math.ceil(L.segs * 0.4) or L.segs
			for a = 1, L.arms do
				for j = 1, segs do
					local q = take("flame", newFlame)
					q.Color, q.Material = j % 5 == 0 and GOLD or L.color, NEON
					table.insert(layer.parts, { q = q, a = a, j = j, n = segs })
				end
			end
			table.insert(v.layers, layer)
		end
		for i = 1, LOW and 2 or 6 do
			local q = take("rock", newRock)
			q.Size, q.Material, q.Color = Vector3.one * rng:NextNumber(0.35, 0.7), i % 2 == 0 and NEON or BASALT, i % 2 == 0 and EMBER or ROCK
			v.rocks[i] = { q = q, ang = rng:NextNumber(0, TAU), hk = rng:NextNumber(0.15, 0.85), sp = rng:NextNumber(5, 8), rk = rng:NextNumber(0.35, 0.7) }
		end
		v.holder = part(Vector3.one * 0.2, CF(o.c + V(0, 1, 0)), CORAL, 1)
		v.spark = kit.emitter(v.holder, { color = CORE, color2 = CRIM, size = 0.35, size2 = 0, life = 0.9, speed = 12, rate = 0, up = 14 })
		v.dust = kit.emitter(v.holder, { texture = kit.PUFF, color = hex("8A6E5A"), color2 = ASH, size = 1.2, size2 = 3, tr = 0.7, life = 1.1, speed = 9, rate = 0, up = 2 })
		v.light = Instance.new("PointLight")
		v.light.Color, v.light.Range, v.light.Brightness, v.light.Shadows = CORAL, o.r * 3, 0, false
		v.light.Parent = v.holder
		v.glow = take("disc", newDisc)
		v.glow.Color, v.glow.Material = CORAL, NEON
		v.sound = Fx.heroLoop(o.heroId, "g2", o.c)
		for _, snd in v.sound do
			snd.Volume = 0
		end
		v.vol = v.sound[1] and (v.sound[1]:GetAttribute("vol") or 0.6) or 0
		-- блок под вихрем сломали: он опускается на новое дно
		v.drop = Drop.add({ pos = v.c, move = function(dy)
			v.c += V(0, dy, 0)
		end })
		table.insert(twisters, v)
		return v
	end
	local function dropTwister(v)
		v.drop.dead = true
		for _, layer in v.layers do
			for _, e in layer.parts do
				give("flame", e.q)
			end
		end
		for _, rk in v.rocks do
			give("rock", rk.q)
		end
		give("disc", v.glow)
		v.spark.Enabled, v.dust.Enabled = false, false
		task.delay(1.2, function()
			v.holder:Destroy()
		end)
		Fx.fadeLoop(v.sound, 0.5)
	end
	local function stepTwisters(dt)
		local now = os.clock()
		for i = #twisters, 1, -1 do
			local v = twisters[i]
			v.t += dt
			local t = now - v.t0
			-- рост за время раскрутки, раскрытие цветком в конце
			local grow = ss(0, v.spinAt, t)
			local open = ss(v.openAt, v.openAt + 0.45, t)
			if v.owner and not alive(v.owner) and t < v.openAt then
				v.openAt = t
			end
			if open >= 1 then
				table.remove(twisters, i)
				dropTwister(v)
				continue
			end
			-- скорость вращения тоже растёт плавно: угол как интеграл скорости, без скачков
			local spd = 0.25 + 0.75 * grow
			v.ang = (v.ang or 0) + dt * spd
			local H = v.h * (0.35 + 0.65 * grow) * (1 - 0.6 * open)
			-- столб изгибается, низ стоит на месте: чем выше, тем сильнее уводит
			local function bend(f)
				local b = v.r * 0.42 * f * grow
				return V(n1(f * 0.9, v.t * 1.3) * b, 0, n1(f * 0.9 + 50, v.t * 1.3) * b)
			end
			for _, layer in v.layers do
				local L = layer.L
				for _, e in layer.parts do
					local f0, f1 = (e.j - 1) / e.n, e.j / e.n
					local function at(f)
						local rad = v.r * (L.r0 + (L.r1 - L.r0) * f) * (0.45 + 0.55 * f ^ 0.8) * (0.4 + 0.6 * grow) * (1 + 2.6 * open)
						local a = v.ang * L.speed + e.a / L.arms * TAU + f * L.twist * TAU * 2.2
						-- край рваный: каждую ленту то втягивает, то выбрасывает
						rad *= 1 + 0.2 * n1(e.a * 7 + L.speed, f * 2.5 - v.t * 2.2)
						return v.c + bend(f) + V(math.cos(a) * rad, f * H + 0.3, math.sin(a) * rad)
					end
					local a, b = at(f0), at(f1)
					local over = (b - a) * 0.6
					beam(e.q, a - over, b + over, 0.3 + L.w * 0.2, L.w * (1 + 1.2 * f1) * (0.5 + 0.5 * grow) * (0.35 + 0.65 * math.sin(math.min(1, f1 * 1.05) * math.pi) ^ 0.5))
					e.q.Transparency = 1 - (1 - L.tr) * math.min(1, grow * 1.6) * (1 - open)
				end
			end
			for _, rk in v.rocks do
				rk.ang += dt * rk.sp * spd
				local hh = rk.hk * H
				local rad = v.r * rk.rk * (0.5 + 0.5 * rk.hk) * (1 + 2 * open)
				rk.q.CFrame = CF(v.c + bend(rk.hk) + V(math.cos(rk.ang) * rad, hh + 0.3, math.sin(rk.ang) * rad)) * CFrame.Angles(rk.ang * 2, rk.ang, 0)
				rk.q.Transparency = 1 - math.min(1, grow * 2) * (1 - open)
			end
			v.glow.Size, v.glow.CFrame = V(0.05, v.r * 2.2 * (0.6 + 0.4 * grow), v.r * 2.2 * (0.6 + 0.4 * grow)), flatAt(v.c + V(0, 0.07, 0))
			v.glow.Transparency = 1 - 0.35 * grow * (1 - open)
			v.holder.CFrame = CF(v.c + V(0, H * 0.4, 0))
			v.spark.Rate = 45 * Q * grow * (1 - open)
			v.dust.Rate = 10 * Q * grow * (1 - open)
			v.light.Brightness = (2 + 1.1 * n1(v.c.X, v.t * 6)) * grow * (1 - open)
			Fx.keepGlow(0.4 * grow * (1 - open), v.c)
			-- гул нарастает вместе с вихрем и выше по тону
			for _, snd in v.sound do
				snd.Volume = v.vol * grow * (1 - open)
				snd.PlaybackSpeed = 0.75 + 0.4 * grow
			end
		end
	end

	---------------------------------------------------------------------------
	-- СОЛНЕЧНЫЙ ДИСК за спиной и СТОЛБ огня под ногами (Three Suns)
	local discs = {}
	local function newDiscSun(rig, t0, till)
		local v = { rig = rig, t0 = t0, till = till, parts = {} }
		local function add(q, kind, k)
			table.insert(v.parts, { q = q, kind = kind, k = k })
		end
		local disc = take("disc", newDisc)
		disc.Color, disc.Material = GOLD, NEON
		add(disc, "disc", 1)
		local back = take("disc", newDisc)
		back.Color, back.Material = CRIM, NEON
		add(back, "back", 1)
		for i = 1, LOW and 5 or 14 do
			local q = take("seg", newSeg)
			q.Color, q.Material = i % 2 == 0 and CORAL or GOLD, NEON
			add(q, "ray", i)
		end
		v.n = LOW and 5 or 14
		table.insert(discs, v)
		return v
	end
	local function stepDiscs(dt)
		local now = os.clock()
		for i = #discs, 1, -1 do
			local v = discs[i]
			local t = now - v.t0
			local rig = v.rig
			if not alive(rig) or now > v.till + 0.5 then
				table.remove(discs, i)
				for _, e in v.parts do
					give(e.kind == "ray" and "seg" or "disc", e.q)
				end
				if alive(rig) then
					-- диск рассыпается искрами
					local at = (rig.frames.torso * CF(0, 0.4 * rig.scale, 1.3 * rig.scale)).Position
					sparks(at, 34, 20, 0.45)
					emberRain(at, 12, 10)
				end
				continue
			end
			local k = ss(0, 0.35, t) * (1 - ss(v.till, v.till + 0.5, now))
			local s = rig.scale
			local cf = rig.frames.torso * CF(0, 0.55 * s, 1.15 * s)
			local R = 1.35 * s * (0.3 + 0.7 * k) -- небольшой: главное теперь крылья
			for _, e in v.parts do
				if e.kind == "disc" then
					e.q.Size, e.q.CFrame, e.q.Transparency = V(0.08, R * 1.3, R * 1.3), cf * CFrame.Angles(0, math.pi / 2, 0), 1 - 0.65 * k
				elseif e.kind == "back" then
					e.q.Size, e.q.CFrame, e.q.Transparency = V(0.06, R * 2, R * 2), cf * CF(0, 0, 0.08) * CFrame.Angles(0, math.pi / 2, 0), 1 - 0.3 * k
				else
					local a = e.k / v.n * TAU + t * 0.8
					local len = (e.k % 2 == 0 and 0.5 or 0.85) * s * k
					e.q.Size = V(0.22 * s, 0.1 * s, len)
					e.q.CFrame = cf * CF(math.cos(a) * (R * 1.05 + len / 2), math.sin(a) * (R * 1.05 + len / 2), 0.04) * CFrame.Angles(0, 0, a) * CFrame.Angles(0, math.pi / 2, 0)
					e.q.Transparency = 1 - k * (0.8 + 0.2 * math.sin(t * 9 + e.k))
				end
			end
		end
	end

	---------------------------------------------------------------------------
	-- ФАЕРБОЛЫ: ядро, крутящаяся оболочка, хвост и искры. Летят от ноги до места падения
	local balls = {}
	local function launch(o)
		local q = take("sun", newSun)
		q.Size, q.Transparency = Vector3.one * o.size * 0.55, 0
		q.CFrame = CF(o.from)
		local tr = q:FindFirstChildOfClass("Trail")
		local atts = q:GetChildren()
		local a0, a1
		for _, c in atts do
			if c:IsA("Attachment") then
				if a0 then
					a1 = c
				else
					a0 = c
				end
			end
		end
		a0.Position, a1.Position = V(0, o.size * 0.55, 0), V(0, -o.size * 0.55, 0)
		tr.Lifetime = 0.3
		tr:Clear()
		tr.Enabled = true
		local em = q:FindFirstChildOfClass("ParticleEmitter")
		em.Rate = 70 * Q
		em.Enabled = true
		o.q = q
		o.shell = { take("flame", newFlame), take("flame", newFlame) }
		o.shell[1].Color, o.shell[1].Transparency = CORAL, 0.2
		o.shell[2].Color, o.shell[2].Transparency = CRIM, 0.5
		o.t = 0
		table.insert(balls, o)
	end
	local function stepBalls(dt)
		for i = #balls, 1, -1 do
			local o = balls[i]
			o.t += dt
			local k = math.min(1, o.t / o.dur)
			-- ускоряется к земле
			local e = k * k * (0.4 + 0.6 * k) + k * 0.0
			local pos = o.from:Lerp(o.to, e) + o.bend * math.sin(k * math.pi)
			local dir = (o.to - pos).Magnitude > 0.1 and (o.to - pos).Unit or V(0, -1, 0)
			o.q.CFrame = CF(pos)
			local s = o.size
			o.shell[1].Size = V(s, s, s * 1.35)
			o.shell[1].CFrame = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, o.t * 14)
			o.shell[2].Size = V(s * 1.3, s * 1.3, s * 1.9)
			o.shell[2].CFrame = CFrame.lookAt(pos - dir * s * 0.25, pos + dir) * CFrame.Angles(0, 0, -o.t * 9)
			if k >= 1 then
				table.remove(balls, i)
				o.q:FindFirstChildOfClass("Trail").Enabled = false
				o.q:FindFirstChildOfClass("ParticleEmitter").Enabled = false
				give("sun", o.q)
				give("flame", o.shell[1])
				give("flame", o.shell[2])
				if o.onHit then
					o.onHit(o.to)
				end
			end
		end
	end

	-- метка на земле: здесь упадёт фаербол (наш скилл). Пульсирует до удара
	local marks = {}
	local function target(pos, r, untilT)
		local v = { pos = ground(pos), r = r, till = untilT, a = take("disc", newDisc), b = take("seg", newSeg), t = 0 }
		v.a.Color, v.a.Material = CORAL, NEON
		table.insert(marks, v)
		ring(groundCF(v.pos), r * 0.3, r, 0.5, CORAL, 16, 0.8)
	end
	local function stepMarks(dt)
		local now = os.clock()
		for i = #marks, 1, -1 do
			local v = marks[i]
			v.t += dt
			if now >= v.till then
				table.remove(marks, i)
				give("disc", v.a)
				give("seg", v.b)
				continue
			end
			local k = 0.5 + 0.5 * math.sin(v.t * 10)
			v.a.Size, v.a.CFrame, v.a.Transparency = V(0.05, v.r * 2, v.r * 2), flatAt(v.pos + V(0, 0.1, 0)), 0.72 - 0.12 * k
			v.b.Size, v.b.CFrame, v.b.Transparency = V(0.3, v.r * 0.5, 0.3), CF(v.pos + V(0, v.r * 0.25 + 0.2, 0)), 0.5
			v.b.Color = GOLD:Lerp(CRIM, k)
		end
	end

	---------------------------------------------------------------------------
	-- ОБЩИЕ ПРИЁМЫ
	-- взрыв картинками, если номера вписаны. big: с трещинами и второй пачкой дыма
	local function picBoom(g, R, k, big)
		local up = V(0, R * 0.45, 0)
		Sprites.emit(g + up, 1, "flare", { size = R * 3.4, from = 0.4, life = 0.16, tilt = 180, glow = 1, z = 3 })
		Sprites.emit(g + up, 1, "burst", { size = R * 2.7, life = 0.75, tilt = 180, glow = 0.25, z = 2 })
		Sprites.emit(g + up * 0.7, LOW and 2 or 5, "burst", { size = R * 1.3, life = 0.65, speed = 26 * k, up = 6, tilt = 180, spin = 40, glow = 0.25, z = 1 })
		Sprites.emit(g + up * 0.5, LOW and 2 or big and 6 or 3, "smoke", { color = SMOKE, size = R * 1.1, from = 0.5, life = 1.3, speed = 20 * k, up = 5, tr = 0.2, tilt = 180, spin = 30, lit = 0.6 })
		Sprites.ground("cracks", g, { r0 = R * 0.5, r1 = R * 1.55, grow = 0.14, hold = 1.6, fade = 1.4, lift = 0.1, glow = 1.6 })
		Sprites.ground("ring", g, { r0 = R * 0.3, r1 = R * 1.9, grow = 0.5, hold = 0.14, fade = 0.36, lift = 0.2, glow = 2 })
	end
	-- угли стягиваются к герою перед ударом
	local function charge(rig, size, t)
		kit.gather((rig.frames.root * CF(0, 1.6 * rig.scale, 0)).Position, size, t, CORE, CRIM, rig.scale)
	end
	-- силуэты через равные паузы
	local function ghosts(rig, from, till, gap)
		local t = from
		while t < till do
			task.delay(t, function()
				if alive(rig) then
					Inferno.ghost(rig, 0.32)
				end
			end)
			t += LOW and gap * 2 or gap
		end
	end
	-- плоскость сальто: X вперёд, Y вверх
	local function plane(at, dir)
		return CFrame.lookAt(at, at + Vector3.yAxis:Cross(dir))
	end
	local function flipPlane(rig, h)
		return plane((rig.frames.root * CF(0, h * rig.scale, 0)).Position, (rig.dancing and rig.dancing.dir) or flatDir(rig.frames.root.LookVector))
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	local casts = {} -- [фигуры] = данные замаха, удар их находит
	local followers = {} -- огоньки, которые следуют за ногами модели

	local function followFeet(rig, life, h)
		local v = { rig = rig, till = os.clock() + life, list = {} }
		for _, side in { "L", "R" } do
			local pos = footOf(rig, side) or rig.frames.root * Vector3.zero
			for _, t in tongue(pos, h * rig.scale, 0.55 * rig.scale, nil, { grow = 0.15 }) do
				t.side = side
				table.insert(v.list, t)
			end
		end
		table.insert(followers, v)
	end
	local function stepFollowers()
		local now = os.clock()
		for i = #followers, 1, -1 do
			local v = followers[i]
			if now > v.till or not alive(v.rig) then
				for _, t in v.list do
					t.dead = true
				end
				table.remove(followers, i)
				continue
			end
			for _, t in v.list do
				local pos = footOf(v.rig, t.side)
				if pos then
					t.pos = pos + V(0, 0.25 * v.rig.scale, 0)
				end
			end
		end
	end

	function Bonfire.swing(rig, kind, shapes, wind, heroId, focus)
		local s = shapes[1]
		local stand = rig.frames.root
		if not stand then
			return
		end
		local k = scaleOf(rig)
		local feetPos = ground(stand.Position + V(0, 1, 0))
		local dir = flatDir((s.a or stand.Position) - stand.Position)
		local c = { rig = rig, t0 = os.clock(), heroId = heroId, focus = focus, wind = wind, trails = {} }
		casts[shapes] = c
		if kind == "bonfire" then
			rig:dance("bonfire", wind, dir)
			rig:setHeat(1)
			local fly = wind + Shapes.FlipUp
			charge(rig, 7 * k, wind)
			if focus then
				Cine.hold(-6, wind + Shapes.FlipUp * 0.8)
			end
			ghosts(rig, wind + 0.05, fly + Shapes.FlipDown, 0.07)
			-- огненный разрез: нога рисует круг в сальто, потом рубит сверху вниз
			task.delay(wind + 0.06, function()
				if alive(rig) then
					Inferno.arc({ cf = plane(feetPos + V(0, 5 * k, 0), dir), r = 3.4 * k, a0 = -1.2, a1 = 3.9, grow = 0.34, life = 0.72, thick = 1.15 * k })
				end
			end)
			task.delay(fly - 0.02, function()
				if alive(rig) then
					Inferno.arc({ cf = plane(feetPos + dir * 1.2 * k + V(0, 2.6 * k, 0), dir), r = 5 * k, a0 = 2.2, a1 = -0.75, grow = 0.17, life = 0.6, thick = 2.1 * k })
				end
			end)
			task.delay(wind + Shapes.FlipUp + Shapes.FlipDown + 0.5, function()
				if not rig.dead then
					rig:setHeat(0)
				end
			end)
			-- поножи вспыхнули, под ногами круг огня
			task.delay(wind * 0.55, function()
				if not alive(rig) then
					return
				end
				ring(groundCF(feetPos), 0.8 * k, 4.2 * k, 0.5, CORAL, 20, 1)
				mark(feetPos, 2.6 * k, CORAL, 0.55, 0.6, NEON)
				sparks(feetPos + V(0, 0.5, 0), 14, 16)
				kit.light(feetPos + V(0, 2, 0), CORAL, 18 * k, 3, 0.5)
				followFeet(rig, wind * 0.45 + Shapes.FlipUp + Shapes.FlipDown, 1.4)
			end)
			-- огненное колесо: лента за ногой, пока крутит сальто
			task.delay(wind - 0.05, function()
				if alive(rig) then
					c.trails = { footTrail(rig, "R", 0.5, 0.4, CORE, CRIM), footTrail(rig, "L", 0.3, 0.25, GOLD, CRIM) }
				end
			end)
			task.delay(wind + Shapes.FlipUp + Shapes.FlipDown + 0.25, function()
				for _, tr in c.trails do
					dropTrail(tr)
				end
			end)
		elseif kind == "cyclone" then
			local open = shapes[#shapes]
			rig:dance("cyclone", wind, dir, wind + open.t)
			charge(rig, 8 * k, wind + 0.2)
			ghosts(rig, wind * 0.3, wind + 0.2, 0.08)
			if focus then
				-- пока вихрь растёт, камера медленно отъезжает, перед цветком резко наезжает
				Cine.hold(5, wind + open.t - 0.3)
				task.delay(wind + open.t - 0.28, Cine.hold, -7, 0.26)
			end
			-- перед цветком всё втягивается внутрь
			task.delay(wind + open.t - 0.35, function()
				if alive(rig) then
					charge(rig, s.r * 1.6, 0.35)
				end
			end)
			rig:setHeat(1)
			task.delay(wind + open.t + 0.5, function()
				if not rig.dead then
					rig:setHeat(0)
				end
			end)
			-- две огненные ленты за поножами, пока ноги крутятся
			task.delay(wind * 0.8, function()
				if alive(rig) then
					c.trails = { footTrail(rig, "R", 0.45, 0.5, GOLD, CRIM), footTrail(rig, "L", 0.45, 0.5, CORE, CORAL) }
				end
			end)
			task.delay(wind + open.t + 0.3, function()
				for _, tr in c.trails do
					dropTrail(tr)
				end
			end)
			c.twister = newTwister({ c = ground(s.a + V(0, 2, 0)), r = s.r, h = s.r * 1.6, t0 = c.t0 + wind * 0.8, spinAt = wind * 0.2 + Shapes.SpinUp, openAt = wind * 0.2 + open.t, rig = rig, heroId = heroId })
		else
			rig:dance("suns", wind, dir)
			rig:setHeat(1)
			local last = shapes[3]
			charge(rig, 9 * k, wind * 0.6)
			ghosts(rig, wind * 0.4, wind + last.go, 0.11)
			if focus then
				Cine.bars(wind + last.t + 0.5)
				Cine.hold(6, wind + last.go - 0.35)
				task.delay(wind + last.go - 0.33, Cine.hold, -8, 0.33 + last.t - last.go)
			end
			task.delay(wind * 0.75, function()
				if alive(rig) then
					c.wings = Inferno.wings(rig, os.clock() + wind * 0.25 + last.t + 0.75)
				end
			end)
			task.delay(wind + last.t + 0.8, function()
				if not rig.dead then
					rig:setHeat(0)
				end
			end)
			-- столб огня поднимает вверх
			task.delay(wind * 0.3, function()
				if not alive(rig) then
					return
				end
				ring(groundCF(feetPos), 0.6 * k, 5 * k, 0.6, CORAL, 22, 1.2)
				Inferno.pillar(feetPos, 1.5 * k, 13 * k, 1.05)
				Inferno.crown(feetPos, 2.2 * k, 3.6 * k, { lean = 0.8 })
				mark(feetPos, 3 * k, SCORCH, 0.25, 2.5)
				kit.light(feetPos + V(0, 3, 0), GOLD, 30 * k, 4, 0.9)
				for j = 1, LOW and 3 or 7 do
					tongue(feetPos + V(rng:NextNumber(-0.6, 0.6), (j - 1) * 1.1 * k, rng:NextNumber(-0.6, 0.6)), 4 * k, 2.1 * k - j * 0.15, 0.95 + j * 0.05, { up = 4 * k, grow = 0.08 + j * 0.04 })
				end
				sparks(feetPos + V(0, 1, 0), 20, 22, 0.4)
				smoke(feetPos + V(0, 0.5, 0), 3, 1.4 * k, 1.6)
				Fx.heroSound(heroId, "p3", feetPos)
			end)
			task.delay(wind * 0.9, function()
				if alive(rig) then
					newDiscSun(rig, os.clock(), os.clock() + (last.t + 0.9))
				end
			end)
			-- куда упадут фаерболы, видно сразу
			if focus then
				for i = 1, 3 do
					target(shapes[i].a, shapes[i].r * 0.85, c.t0 + wind + shapes[i].t)
				end
			end
			followFeet(rig, wind + last.go + 0.4, 1)
		end
	end

	---------------------------------------------------------------------------
	-- УДАРЫ
	local function bonfire(shapes, c, heroId, focus)
		local rig = c and c.rig
		local slam, wave = shapes[1], shapes[2]
		local k = math.clamp(slam.r / 6, 0.8, 2.2)
		local g = ground(slam.a)
		task.delay(slam.t, function()
			-- пятка в землю: вспышка, взрыв, волна огня, раскалённые трещины, обломки
			if Sprites.ready() then
				picBoom(g, slam.r, k, true)
			else
				dome(g + V(0, 0.6, 0), slam.r * 0.6, 0.32)
				ring(groundCF(g), 0.8, slam.r * 1.6, 0.5, CORAL, 24, 1.6 * k)
				ring(groundCF(g + V(0, 0.2, 0)), 0.5, slam.r * 1.1, 0.32, GOLD, 18, 1.1 * k)
				cracks(g, 10, slam.r * 1.15, 2.4)
				mark(g, slam.r * 1.1, SCORCH, 0.1, 2.5)
				smoke(g + V(0, 1, 0), 6, 1.6 * k, 1.3, 0.6)
				for j = 1, LOW and 3 or 8 do
					local a = j / 8 * TAU
					tongue(g + V(math.cos(a), 0, math.sin(a)) * slam.r * 0.3, 3 * k, 0.9 * k, 0.4, { up = 6 })
				end
			end
			hotRocks(g + V(0, 0.8, 0), 9, 36 * math.sqrt(k), 0.7 * k)
			Fx.chunks(g + V(0, 0.8, 0), ROCK, LOW and 3 or 10, 38, SLATE, 0.9 * k)
			sparks(g + V(0, 1, 0), 34, 30, 0.45)
			-- разлом рвётся вперёд, вокруг встаёт венец, чуть позже второй, ниже и шире
			Inferno.rift(g, slam.d and flatDir(slam.d) or V(0, 0, -1), wave.r * 0.95, 5.5 * k, ground)
			Inferno.crown(g, slam.r * 0.5, 5.6 * k, { lean = 0.55, life = 0.8 })
			Inferno.crown(g, slam.r * 0.95, 3 * k, { lean = 0.95, delay = 0.1, life = 0.6, n = 16, lite = true })
			emberRain(g + V(0, 1, 0), 16, 22)
			kit.light(g + V(0, 3, 0), CORAL, 46 * k, 6, 0.6)
			impactFeel(g, 1.0 * math.min(k, 1.2), 0.07, 0.28, focus)
			Fx.heroSound(heroId, "h1", g)
		end)
		task.delay(wave.t, function()
			-- кольцо огня бежит по земле: языки по кругу
			local n = LOW and 5 or 14
			for j = 1, n do
				local a = j / n * TAU
				local at = ground(g + V(math.cos(a), 0, math.sin(a)) * wave.r * 0.85)
				if Sprites.ready() then
					Sprites.flame(at, 4.6 * k, 0.5)
				else
					tongue(at, 2.4 * k, 0.9 * k, 0.45, { grow = 0.06 })
				end
			end
			if Sprites.ready() then
				Sprites.ground("ring", g, { r0 = slam.r * 0.6, r1 = wave.r * 1.25, grow = 0.45, hold = 0.1, fade = 0.35, lift = 0.25, glow = 2 })
			else
				ring(groundCF(g), slam.r * 0.6, wave.r * 1.1, 0.45, CRIM, 26, 1.4 * k)
			end
		end)
		-- пожар: горит до till, каждый тик вспыхивает
		local first
		for _, s in shapes do
			if s.burn then
				first = first or s
				task.delay(s.t, function()
					if s.burn == 1 then
						c = c or {}
						c.fire = startFire({ rig = rig, c = slam.a, r = s.r, k = k, till = os.clock() + (s.till - s.t), heroId = heroId })
					end
					if c and c.fire then
						fireTick(c.fire, s.burn)
					end
				end)
			end
		end
	end

	local function cyclone(shapes, c, heroId, focus)
		local open = shapes[#shapes]
		local g = ground(shapes[1].a + V(0, 2, 0))
		local k = math.clamp(shapes[1].r / 8, 0.8, 2)
		if not c or not c.twister then
			-- удар без замаха (модель далеко): вихрь всё равно виден
			c = c or {}
			c.twister = newTwister({ c = g, r = shapes[1].r, h = shapes[1].r * 1.6, t0 = os.clock() - 0.1, spinAt = Shapes.SpinUp, openAt = open.t, rig = c.rig, heroId = heroId })
		end
		for _, s in shapes do
			if s.spin then
				task.delay(s.t, function()
					g = c.twister.c
					local a = rng:NextNumber(0, TAU)
					local at = g + V(math.cos(a) * s.r * 0.7, rng:NextNumber(1, 4), math.sin(a) * s.r * 0.7)
					sparks(at, 8, 18, 0.3)
					-- каждый удар ног виден: огненный разрез по кругу, то выше, то ниже
					local up = s.spin % 3
					Inferno.arc({ cf = CF(g + V(0, (1.4 + up * 1.5) * k, 0)) * CFrame.Angles(math.pi / 2 + (up - 1) * 0.24, 0, 0), r = s.r * (0.72 + 0.1 * up), a0 = a, a1 = a + (s.spin % 2 == 0 and 3.4 or -3.4), grow = 0.2, life = 0.5, thick = 1.25 * k })
					if s.spin % 2 == 0 then
						Fx.heroSound(heroId, "h2", g, 0.95 + s.spin * 0.03)
						Fx.addShake(0.12, g)
					end
					if s.spin % 3 == 0 and not LOW then
						hotRocks(at, 2, 18, 0.4)
					end
				end)
			end
		end
		task.delay(open.t, function()
			-- торнадо раскрывается огненным цветком там, где сейчас его низ
			g = c.twister.c
			local n = LOW and 4 or 10
			for j = 1, n do
				local a = j / n * TAU
				local d = V(math.cos(a), 0, math.sin(a))
				for _, t in tongue(g + d * open.r * 0.25, 2.6 * k, 1.5 * k, 0.6, { grow = 0.05 }) do
					t.vel = d * open.r * 1.6
				end
			end
			Inferno.lotus(g + V(0, 0.3, 0), open.r * 0.95)
			Inferno.pillar(g, 1.7 * k, 15 * k, 0.95)
			emberRain(g + V(0, 3, 0), 30, 26)
			if Sprites.ready() then
				picBoom(g, open.r * 0.65, k, true)
			else
				dome(g + V(0, 1, 0), open.r * 0.5, 0.35)
			end
			ring(groundCF(g), 1, open.r * 1.3, 0.55, CORAL, 26, 1.6 * k)
			ring(groundCF(g + V(0, 0.2, 0)), 0.6, open.r * 0.9, 0.38, GOLD, 18, 1.2 * k)
			cracks(g, 8, open.r * 0.9, 2)
			hotRocks(g + V(0, 1, 0), 8, 30, 0.6 * k)
			sparks(g + V(0, 1.5, 0), 36, 34, 0.45)
			smoke(g + V(0, 1, 0), 5, 1.6 * k, 1.2, 0.65)
			kit.light(g + V(0, 3, 0), GOLD, 50 * k, 6, 0.6)
			impactFeel(g, 1.1, 0.08, 0.28, focus)
			Fx.heroSound(heroId, "f2", g)
		end)
	end

	local function suns(shapes, c, heroId, focus)
		local rig = c and c.rig
		for i = 1, 3 do
			local s = shapes[i]
			local third = i == 3
			task.delay(s.go, function()
				local from = s.src
				if alive(rig) then
					from = footOf(rig, i == 2 and "R" or i == 1 and "R" or "L") or from
				end
				local k = math.clamp(s.r / 5, 0.8, 2.4)
				sparks(from, 14, 22, 0.4)
				if c and c.wings then
					Inferno.flap(c.wings)
				end
				if focus then
					Cine.punch(third and 5 or 2.5)
				end
				if alive(rig) then
					-- разрез за ногой: вбок, сверху вниз, крест-накрест
					local z = rig.scale
					local cf = flipPlane(rig, 2.2)
					if i == 1 then
						Inferno.arc({ cf = cf * CFrame.Angles(math.pi / 2 - 0.35, 0, 0), r = 3.6 * z, a0 = -2.3, a1 = 1.5, grow = 0.16, life = 0.5, thick = 1.5 * z })
					elseif i == 2 then
						Inferno.arc({ cf = cf, r = 3.7 * z, a0 = 2.9, a1 = -1.1, grow = 0.16, life = 0.5, thick = 1.6 * z })
					else
						for d = -1, 1, 2 do
							Inferno.arc({ cf = cf * CFrame.Angles(d * 0.7, 0, 0), r = 4.2 * z, a0 = 2.4, a1 = -1.2, grow = 0.16, life = 0.6, thick = 1.9 * z })
						end
					end
				end
				kit.light(from, GOLD, 24 * k, 4, 0.3)
				ring(CFrame.lookAt(from, s.a), 0.4 * k, 2.4 * k, 0.3, GOLD, 14, 0.8)
				Fx.heroSound(heroId, "k3", from, third and 0.85 or 1 + i * 0.05)
				local side = (s.a - from):Cross(Vector3.yAxis)
				launch({
					from = from, to = ground(s.a), dur = s.t - s.go, size = (third and 2.6 or 1.8) * k, bend = (side.Magnitude > 0.1 and side.Unit or Vector3.xAxis) * (i == 1 and 1.5 or i == 2 and -1.5 or 0) + V(0, 1.2, 0),
					onHit = function(g)
						-- взрыв: огненный купол, кратер, кольцо, обломки, дым
						local R = s.r
						if Sprites.ready() then
							picBoom(g, R, k, third)
						else
							dome(g + V(0, 0.8, 0), R * (third and 0.8 or 0.65), third and 0.42 or 0.34)
						end
						Inferno.crown(g, R * 0.6, (third and 7 or 4.6) * k, { lean = 0.6, life = third and 1 or 0.75, n = third and 18 or 12 })
						if third then
							Inferno.pillar(g, 2.1 * k, 17 * k, 1.15)
							Inferno.crown(g, R * 1.15, 3.6 * k, { lean = 1, delay = 0.12, life = 0.7, n = 18, lite = true })
						end
						ring(groundCF(g), 1, R * 1.7, third and 0.7 or 0.5, CORAL, third and 30 or 22, (third and 2 or 1.4) * k)
						ring(groundCF(g + V(0, 0.25, 0)), 0.6, R * 1.1, 0.35, GOLD, 18, 1.1 * k)
						cracks(g, third and 14 or 9, R * 1.25, third and 3 or 2.2)
						mark(g, R * 0.95, SCORCH, 0.05, third and 3.2 or 2.4)
						mark(g, R * 0.7, EMBER, 0.35, 0.9, NEON)
						hotRocks(g + V(0, 1, 0), third and 14 or 8, 40 * math.sqrt(k), 0.8 * k)
						Fx.chunks(g + V(0, 1, 0), ROCK, LOW and 3 or 9, 40, SLATE, 1 * k)
						sparks(g + V(0, 1.5, 0), third and 50 or 30, 34, 0.5)
						smoke(g + V(0, 1, 0), third and 8 or 5, 1.8 * k, 1.4, 0.6)
						for j = 1, LOW and 2 or 6 do
							local a = j / 6 * TAU + i
							tongue(ground(g + V(math.cos(a), 0, math.sin(a)) * R * 0.55), 3.5 * k, 1.2 * k, 0.55, { up = 5 })
						end
						kit.light(g + V(0, 4, 0), third and GOLD or CORAL, (third and 70 or 45) * k, third and 7 or 5, third and 0.8 or 0.55)
						if third then
							-- самый большой: дождь углей и второе кольцо
							emberRain(g + V(0, 2, 0), 30, 26)
							task.delay(0.12, ring, groundCF(g), R * 0.8, R * 2.3, 0.6, CRIM, 30, 1.6 * k)
							impactFeel(g, 1.2, 0.1, 0.32, focus)
							Fx.heroSound(heroId, "x3", g)
						else
							impactFeel(g, 0.75, 0.05, 0.2, focus)
							Fx.heroSound(heroId, "h3", g, 1 + i * 0.06)
						end
					end,
				})
			end)
		end
		-- кольцо углей вокруг третьего
		local ember = shapes[4]
		if ember then
			task.delay(ember.t, function()
				local g = ground(ember.a)
				local n = LOW and 5 or 16
				for j = 1, n do
					local a = j / n * TAU
					tongue(ground(g + V(math.cos(a), 0, math.sin(a)) * (ember.r + ember.inner) / 2), 2.2, 0.8, 0.6, { grow = 0.05 })
				end
			end)
		end
	end

	-- focus: свой удар или удар босса по нам
	function Bonfire.burst(shapes, kind, heroId, focus)
		local c = casts[shapes]
		casts[shapes] = nil
		if kind == "bonfire" then
			bonfire(shapes, c, heroId, focus)
		elseif kind == "cyclone" then
			cyclone(shapes, c, heroId, focus)
		else
			suns(shapes, c, heroId, focus)
		end
	end

	function Bonfire.step(dt)
		gustT += dt
		Inferno.step(dt)
		stepFollowers()
		stepFlames(dt)
		-- языки цветка разлетаются наружу
		for _, o in flames do
			if o.vel then
				o.pos += o.vel * dt
				o.vel *= math.max(0, 1 - dt * 3)
			end
		end
		stepRings(dt)
		stepEmbers(dt)
		stepFires(dt)
		stepTwisters(dt)
		stepDiscs(dt)
		stepBalls(dt)
		stepMarks(dt)
		-- замах без удара: чистим через 6 секунд
		for shapes, c in casts do
			if os.clock() - c.t0 > 6 then
				casts[shapes] = nil
				for _, tr in c.trails or {} do
					dropTrail(tr)
				end
			end
		end
	end

	-- сколько огня сейчас горит (для тестов)
	function Bonfire.count()
		return #fires, #twisters, #flames, Inferno.count()
	end

	return Bonfire
end
