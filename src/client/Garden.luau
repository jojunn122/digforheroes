-- СНАЙПЕР С РОГАТКОЙ (Bramble): шарик, из которого вырастает зубастое растение-пушка (seedling), огромная рогатка и один
-- пробивающий выстрел с туннелем воздуха (harbor), очередь с рикошетами и взрывом в конце (pips). Везде блик прицела, дым и гильзы света.
-- Время берём из фигур сервера: s.go, s.t. Семена, сегменты, лепестки и камни из пула готовых деталей.
-- Частицы, свет, лента и «стягивание» берём из Blade.kit. На телефоне частиц и деталей меньше (kit.QUALITY).
local Players = game:GetService("Players")

return function(Fx, part, tween, Blade)
	local Garden = {}
	local kit = Blade.kit
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF = Vector3.new, CFrame.new
	local NEON, SLATE, WOOD, SMOOTH, FABRIC, METAL = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Wood, Enum.Material.SmoothPlastic, Enum.Material.Fabric, Enum.Material.Metal
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	local AMBER, GOLD, PALE = hex("FFB43B"), hex("FFD84D"), hex("FFE7B0")
	local LEAF, LEAF2, LIME, STEM = hex("3FA34D"), hex("2E8B3E"), hex("B6F25A"), hex("4E9B3A")
	local BARK, BARK2, DIRT, CRACK, STONE = hex("5C3B1E"), hex("7A5232"), hex("6B4A2B"), hex("24170D"), hex("6E6A64")
	local BUD, LIP, COPPER, CREAM = hex("C8384E"), hex("FF8FB8"), hex("B87333"), hex("E8DCC0")
	local STEEL, TOOTH, SMOKE, FLAME, ROPE = hex("8E949C"), hex("FFF8E6"), hex("D8D2C6"), hex("FF7A2A"), hex("D9C7A0")
	local FLOWER = { hex("FF8FB8"), hex("FFE38A"), hex("C9A2FF"), hex("FFFFFF") }
	local LOW = kit.QUALITY < 1 -- телефон
	local HIDE = CF(0, 1e4, 0)
	local TAU = math.pi * 2

	---------------------------------------------------------------------------
	-- ПУЛ: детали не удаляются, а прячутся и ждут следующего скилла
	local pools = {}
	local function take(key, make)
		local list = pools[key]
		local q = list and table.remove(list)
		return q or make()
	end
	local function give(key, q)
		q.Transparency, q.CFrame = 1, HIDE
		if key == "seg" or key == "rock" then
			Fx.hard(q)
		end
		pools[key] = pools[key] or {}
		if #pools[key] < 90 then
			table.insert(pools[key], q)
		else
			q:Destroy()
		end
	end
	-- шар, который можно сплющить: деталь-блок с мешем-сферой
	local function egg(color, mat)
		local q = part(Vector3.one, HIDE, color, 1, nil, mat or SMOOTH)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = q
		return q
	end
	local function newSeed()
		local q = part(Vector3.one, HIDE, AMBER, 1, BALL)
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = q, q
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a0, a1
		t.FaceCamera, t.LightEmission, t.MinLength, t.Enabled = true, 0.6, 0.05, false
		t.Parent = q
		return q
	end
	local function newSeg()
		return part(Vector3.one, HIDE, BARK, 1, nil, SMOOTH)
	end
	local function newPetal()
		return egg(LIP)
	end
	local function newDisc()
		return part(V(0.08, 1, 1), HIDE, CRACK, 1, CYL, SMOOTH)
	end
	local function newRock()
		return part(Vector3.one, HIDE, STONE, 1, nil, SLATE)
	end

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	-- пружинка: перелёт и возврат
	local function spring(x)
		if x <= 0 then
			return 0
		end
		x = math.min(x, 1)
		return 1 - math.exp(-6 * x) * math.cos(x * 9)
	end
	local function ground(pos)
		return kit.ground(pos + V(0, 3, 0)) or pos
	end
	local function flatAt(pos)
		return CF(pos) * CFrame.Angles(0, 0, math.pi / 2)
	end
	local function flatDir(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	-- цилиндр от a до b
	local function rod(q, a, b, w)
		local len = math.max(0.05, (b - a).Magnitude)
		q.Size = V(len, w, w)
		q.CFrame = CFrame.lookAt((a + b) / 2, b) * CFrame.Angles(0, math.pi / 2, 0)
	end
	-- блок от a до b (длина по Z)
	local function beam(q, a, b, w, h)
		local len = math.max(0.05, (b - a).Magnitude)
		q.Size = V(w, h or w, len)
		q.CFrame = CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis)
	end

	---------------------------------------------------------------------------
	-- СНАРЯДЫ: семя с лентой летит дугой от from к to за dur, в конце onHit
	local shots = {}
	local function fire(o)
		local q = take("seed", newSeed)
		q.Size, q.Color, q.Material, q.Transparency = Vector3.one * o.size, o.color, NEON, 0
		q.CFrame = CF(o.from)
		local tr = q:FindFirstChildOfClass("Trail")
		tr.Attachment0.Position, tr.Attachment1.Position = V(0, o.w / 2, 0), V(0, -o.w / 2, 0)
		tr.Color, tr.Lifetime = ColorSequence.new(o.c1, o.c2), o.life
		tr.Transparency = NumberSequence.new(o.tr or 0, 1)
		tr:Clear()
		tr.Enabled = true
		o.q, o.t = q, 0
		table.insert(shots, o)
	end
	local function stepShots(dt)
		for i = #shots, 1, -1 do
			local o = shots[i]
			o.t += dt
			local k = math.min(1, o.t / o.dur)
			local pos = o.from:Lerp(o.to, k) + V(0, math.sin(k * math.pi) * (o.arc or 0), 0)
			o.q.CFrame = CF(pos) * CFrame.Angles(o.t * 9, o.t * 6, 0)
			if k >= 1 then
				table.remove(shots, i)
				o.q:FindFirstChildOfClass("Trail").Enabled = false
				give("seed", o.q)
				if o.onHit then
					o.onHit(o.to)
				end
			end
		end
	end

	---------------------------------------------------------------------------
	-- ЛЕПЕСТКИ: разлетаются, кружатся и медленно падают
	local petals = {}
	local function burstPetals(pos, n, speed, colors, size)
		for i = 1, math.ceil(n * kit.QUALITY) do
			if #petals > 150 then
				return
			end
			local q = take("petal", newPetal)
			q.Color, q.Material, q.Transparency = colors[i % #colors + 1], SMOOTH, 0
			local v = rng:NextUnitVector() * speed * rng:NextNumber(0.4, 1)
			table.insert(petals, {
				q = q, pos = pos + rng:NextUnitVector() * 0.4, v = V(v.X, math.abs(v.Y) * 0.7 + speed * 0.35, v.Z), t = 0,
				life = rng:NextNumber(1, 1.8), spin = rng:NextUnitVector() * 7, s = (size or 0.5) * rng:NextNumber(0.7, 1.2), ph = rng:NextNumber(0, 6),
			})
		end
	end
	local function stepPetals(dt)
		for i = #petals, 1, -1 do
			local v = petals[i]
			v.t += dt
			if v.t >= v.life then
				petals[i] = petals[#petals]
				petals[#petals] = nil
				give("petal", v.q)
				continue
			end
			v.v = v.v * math.max(0, 1 - dt * 2.4) - V(0, 18 * dt, 0)
			v.pos += (v.v + V(math.sin(v.t * 5 + v.ph) * 1.6, 0, math.cos(v.t * 4 + v.ph) * 1.6)) * dt
			v.q.CFrame = CF(v.pos) * CFrame.Angles(v.spin.X * v.t, v.spin.Y * v.t, v.spin.Z * v.t)
			v.q.Size = V(v.s, v.s * 0.14, v.s * 0.72)
			v.q.Transparency = ss(v.life * 0.65, v.life, v.t)
		end
	end

	---------------------------------------------------------------------------
	-- КОЛЬЦО: лежит в плоскости XY у cf. Для земли cf = ground(pos), для воздуха cf смотрит по полёту
	local rings = {}
	local function groundCF(pos)
		return CF(pos + V(0, 0.15, 0)) * CFrame.Angles(math.pi / 2, 0, 0)
	end
	-- smoke: не свет, а дым: матовое, толще, медленно тает. go: на сколько уезжает вперёд по своей оси
	local function ring(cf, r0, r1, life, color, n, thick, smoke, go)
		if not smoke then
			return Fx.hoop(cf * CFrame.Angles(math.pi / 2, 0, 0), r0, r1, life, color, 1.1 * (thick or 1))
		end
		local v = { cf = cf, r0 = r0, r1 = r1, life = life, t = 0, parts = {}, thick = thick or 1, smoke = smoke, go = go or 0 }
		for i = 1, LOW and math.min(n, r1 < 5 and 8 or 12) or n do -- у большого кольца меньше 12 кусков: видно углы
			local q = take("seg", newSeg)
			q.Color, q.Material = color, SMOOTH
			Fx.soft(q)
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
					give("seg", q)
				end
				continue
			end
			local r = v.r0 + (v.r1 - v.r0) * (1 - (1 - k) ^ 3)
			local n = #v.parts
			for j, q in v.parts do
				local a = j / n * TAU
				q.Size = v.smoke and V((0.5 + 0.7 * k) * v.thick, r * 6.6 / n + 0.2, (0.5 + 0.7 * k) * v.thick) or V((0.3 + 0.5 * (1 - k)) * v.thick, r * 6.6 / n + 0.15, (0.2 + 0.8 * (1 - k)) * v.thick)
				q.CFrame = v.cf * CF(math.cos(a) * r, math.sin(a) * r, -v.go * (1 - (1 - k) ^ 2)) * CFrame.Angles(0, 0, a + (v.smoke and k * 0.8 or 0))
				q.Transparency = v.smoke and 0.45 + 0.55 * k or 0.2 + 0.8 * k * k
			end
		end
	end

	-- ТРЕЩИНЫ в земле: ломаные из двух кусков, растут и гаснут
	local function cracks(pos, n, len, life)
		local g = pos + V(0, 0.07, 0)
		local w0 = 0.2 * math.sqrt(len / 4)
		local all = LOW and math.ceil(n * 0.3) or n
		for i = 1, all do
			local ang = i / all * TAU + rng:NextNumber(-0.3, 0.3)
			local at = g
			local L = len * rng:NextNumber(0.6, 1)
			for k = 1, 2 do
				ang += rng:NextNumber(-0.5, 0.5)
				local l = L * (k == 1 and 0.55 or 0.45)
				local to = at + V(math.cos(ang) * l, 0, math.sin(ang) * l)
				local q = take("seg", newSeg)
				q.Color, q.Material, q.Transparency = CRACK, SMOOTH, 0.05
				local w = w0 * (k == 1 and 1 or 0.6)
				q.CFrame = CFrame.lookAt((at + to) / 2, to)
				q.Size = V(w, 0.06, 0.1)
				tween(q, 0.1 + 0.06 * k, { Size = V(w, 0.06, l) })
				Fx.Drop.part(q, life) -- блок сломали: трещина падает вместе с землёй
				task.delay(life * 0.6, tween, q, life * 0.4, { Transparency = 1 })
				task.delay(life + 0.05, give, "seg", q)
				at = to
			end
		end
	end

	-- пятно на земле: тихо гаснет
	local function mark(pos, r, color, tr, life, mat)
		local d = take("disc", newDisc)
		d.Color, d.Material, d.Size, d.CFrame, d.Transparency = color, mat or SMOOTH, V(0.06, r * 2, r * 2), flatAt(pos + V(0, 0.05, 0)), tr
		tween(d, life, { Transparency = 1 })
		Fx.Drop.part(d, life - 0.02)
		task.delay(life, give, "disc", d)
	end

	local function dust(pos, n, size, life)
		kit.puff(pos, n, { texture = kit.PUFF, color = hex("A88B66"), color2 = hex("6B5A44"), size = size, size2 = size * 2.2, tr = 0.45, life = life or 1, speed = size * 4, up = 2 })
	end
	local function pollen(pos, n, speed)
		kit.puff(pos, n, { color = GOLD, color2 = LIME, size = 0.35, life = 0.9, speed = speed or 8, up = 3 })
	end

	-- БЛИК ПРИЦЕЛА: крест из четырёх тонких лучей вспыхивает и гаснет. at(): где он сейчас
	local glints = {}
	local function glint(at, size, sec, delay, color)
		local v = { at = at, size = size, sec = sec, t = -(delay or 0), parts = {} }
		for i = 1, 3 do
			local q = take("seg", newSeg)
			q.Color, q.Material, q.Transparency = i == 3 and AMBER or color or hex("FFFFFF"), NEON, 1
			Fx.soft(q)
			v.parts[i] = q
		end
		table.insert(glints, v)
	end
	local function stepGlints(dt)
		for i = #glints, 1, -1 do
			local v = glints[i]
			v.t += dt
			local pos = v.t >= 0 and v.at()
			if v.t >= v.sec or v.t >= 0 and not pos then
				table.remove(glints, i)
				for _, q in v.parts do
					give("seg", q)
				end
				continue
			end
			if pos then
				local k = v.t / v.sec
				local f = math.sin(math.min(1, k * 1.05) * math.pi) ^ 0.6
				local cam = workspace.CurrentCamera
				local face = CFrame.lookAt(pos, cam and cam.CFrame.Position or pos + V(0, 0, 1)) * CFrame.Angles(0, 0, 0.3 + k * 1.2)
				for n, q in v.parts do
					local l = v.size * f * (n == 1 and 1 or n == 2 and 0.62 or 0.3)
					q.Size = n == 3 and V(l, l, 0.05) or V(math.max(0.03, 0.07 * v.size * f), math.max(0.05, l), 0.05)
					q.CFrame = face * CFrame.Angles(0, 0, n == 2 and math.pi / 2 or n == 3 and math.pi / 4 or 0)
					q.Transparency = 0.05 + 0.6 * (1 - f)
				end
			end
		end
	end
	-- короткий рикошет: искра отскакивает от удара и гаснет в полёте
	local function ricochet(at, from, n, size)
		local back = flatDir(from - at)
		for _ = 1, n do
			local d = (V(rng:NextNumber(-1, 1), rng:NextNumber(0.5, 1.4), rng:NextNumber(-1, 1)) - back * rng:NextNumber(0, 0.9)).Unit
			local len = rng:NextNumber(3, 7) * size
			fire({ from = at + V(0, 0.2, 0), to = at + d * len, dur = rng:NextNumber(0.12, 0.2), size = 0.16 * size, color = PALE, w = 0.13 * size, c1 = hex("FFFFFF"), c2 = FLAME, life = 0.1, arc = len * 0.12 })
		end
	end

	-- мягкая янтарная вспышка по краям экрана (без белого)
	local edges
	local function glowEdges(strength)
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
		if not pg then
			return
		end
		if not edges then
			local gui = Instance.new("ScreenGui")
			gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "GardenGlow", true, 4, false
			edges = {}
			for i, o in { { 0, 0, 1, 0.2, 90 }, { 0, 0.8, 1, 0.2, 270 }, { 0, 0, 0.14, 1, 0 }, { 0.86, 0, 0.14, 1, 180 } } do
				local f = Instance.new("Frame")
				f.Position, f.Size = UDim2.fromScale(o[1], o[2]), UDim2.fromScale(o[3], o[4])
				f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, AMBER, 1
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
			tween(f, 0.4, { BackgroundTransparency = 1 })
		end
	end

	-- камера чуть приближается, пока целимся очередью
	local zoom = { cur = 0, goal = 0, stop = 0 }
	local function stepZoom(dt)
		if os.clock() > zoom.stop then
			zoom.goal = 0
		end
		if zoom.cur == 0 and zoom.goal == 0 then
			return
		end
		zoom.cur += (zoom.goal - zoom.cur) * math.min(1, dt * 7)
		if math.abs(zoom.cur - zoom.goal) < 0.003 then
			zoom.cur = zoom.goal
		end
		-- сам угол обзора ставит Cine: там складываются сдвиги от всех эффектов
		Fx.fov.garden = zoom.cur ~= 0 and -7 * zoom.cur or nil
	end

	-- где сейчас кармашек рогатки
	local function pouchOf(rig)
		return rig and not rig.dead and rig.pouch and rig.pouch.CFrame.Position
	end
	local function scaleOf(rig)
		return rig and math.clamp(rig.scale, 1, 2.2) or 1
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	local casts = {} -- [фигуры] = { rig, ... }: удар находит свой замах по тем же фигурам
	local slings, reticles = {}, {}
	local newSling, newReticle

	function Garden.swing(rig, kind, shapes, wind, heroId, focus)
		local s = shapes[1]
		local stand = rig.frames.root
		local to = kind == "pips" and s.a - s.off or s.boom and s.a or s.a
		if kind == "harbor" then
			to = shapes[#shapes].a
		end
		local dir = stand and to - stand.Position or nil
		rig:slash(kind, wind, dir and V(dir.X, 0, dir.Z) or nil)
		local cast = { rig = rig, t0 = os.clock(), heroId = heroId, focus = focus }
		casts[shapes] = cast
		local at = pouchOf(rig) or s.a
		if kind == "seedling" then
			-- особый шарик ложится в кармашек, вокруг собираются искры, перед выстрелом блик
			kit.gather(at, 5 * rig.scale, wind, AMBER, LIME, rig.scale)
			glint(function() return pouchOf(rig) end, 3.4 * rig.scale, 0.2, wind - 0.2, LIME)
			local seed = take("seed", newSeed)
			seed.Size, seed.Color, seed.Material, seed.Transparency = Vector3.one * 0.55 * rig.scale, AMBER, NEON, 0
			cast.held = seed
		elseif kind == "harbor" and stand then
			cast.sling = newSling(rig, flatDir(to - stand.Position), wind, heroId)
			-- блик на очках: прицелился
			glint(function() return not rig.dead and rig.frames.head and (rig.frames.head * CF(0.2 * rig.scale, 0, -0.8 * rig.scale)).Position end, 4 * rig.scale, 0.24, wind - 0.3)
		elseif kind == "pips" then
			kit.gather(at, 4 * rig.scale, wind, AMBER, GOLD, rig.scale)
			cast.ret = newReticle(cast, s.a - s.off, wind)
			glint(function() return not rig.dead and rig.frames.head and (rig.frames.head * CF(0.2 * rig.scale, 0, -0.8 * rig.scale)).Position end, 3.6 * rig.scale, 0.3, wind * 0.45)
			if focus then
				zoom.goal, zoom.stop = 1, os.clock() + wind + shapes[#shapes].t + 0.25
			end
		end
	end

	-- семя в кармашке ждёт выстрела
	local function stepHeld()
		for _, c in casts do
			if c.held then
				local at = pouchOf(c.rig)
				if at then
					c.held.CFrame = CF(at)
				end
			end
		end
	end

	---------------------------------------------------------------------------
	-- SEEDLING SIEGE: семя дугой, растение-пушка с бутоном, выстрелы, нырок, корни и цветы
	local plants = {}

	local function podHit(s, heroId)
		local g = ground(s.a)
		ring(groundCF(g), 0.4, s.r * 1.3, 0.28, LIME, 10)
		kit.puff(g + V(0, 0.5, 0), 10, { color = GOLD, color2 = LIME, size = 0.45, life = 0.4, speed = 22 })
		Fx.chunks(g + V(0, 0.6, 0), DIRT, LOW and 2 or 4, 26, SLATE, 0.6)
		cracks(g, 4, s.r * 1.1, 1.2)
		burstPetals(g + V(0, 0.6, 0), 3, 9, FLOWER, 0.4)
		mark(g, s.r * 0.7, CRACK, 0.35, 1.4)
		Fx.addShake(0.15, g)
		Fx.heroSound(heroId, "h1", g, rng:NextNumber(0.9, 1.25))
	end

	local function buildPlant(g, k)
		local v = { parts = {}, stem = {}, leaves = {}, lips = {} }
		local function add(q)
			table.insert(v.parts, q)
			return q
		end
		v.mound = add(egg(DIRT, SLATE))
		v.clods = {}
		for i = 1, 3 do
			v.clods[i] = add(part(Vector3.one * 0.6 * k, HIDE, BARK2, 0, nil, SLATE))
		end
		for i = 1, 4 do
			v.stem[i] = add(part(Vector3.one, HIDE, i % 2 == 0 and STEM or LEAF2, 0, CYL, SMOOTH))
		end
		for i = 1, 4 do
			v.leaves[i] = { add(egg(i % 2 == 0 and LEAF or LEAF2)), add(part(Vector3.one, HIDE, LIME, 0, nil, SMOOTH)) }
		end
		-- голова-капкан: верхняя и нижняя челюсть, зубы по краю, внутри светится глотка
		v.jaws = { add(egg(BUD)), add(egg(BUD)) }
		v.lipsJ = { add(egg(LIP)), add(egg(LIP)) }
		v.core = add(egg(AMBER, NEON))
		v.teeth = {}
		for i = 1, LOW and 6 or 14 do
			v.teeth[i] = add(part(Vector3.one, HIDE, TOOTH, 1, nil, SMOOTH, "WedgePart"))
		end
		v.spots = {}
		for i = 1, LOW and 2 or 4 do
			v.spots[i] = add(egg(GOLD))
		end
		v.sepals = {}
		for i = 1, 3 do
			v.sepals[i] = add(egg(LEAF2))
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = AMBER, 12 * k, Fx.lux(1.5)
		l.Parent = v.core
		v.light = l
		return v
	end

	local function seedling(shapes, cast, heroId, focus)
		local rig = cast and cast.rig
		local seed, pods, roots, blooms = shapes[1], {}, {}, {}
		for _, s in shapes do
			if s.pod then
				table.insert(pods, s)
			elseif s.root then
				roots[s.root] = roots[s.root] or {}
				roots[s.root][s.q] = s
			elseif s.bloom then
				blooms[s.bloom] = s
			end
		end
		local c = seed.a
		local g = ground(c)
		local k = math.clamp(seed.r / 2.34, 0.8, 2.2)
		local from = pouchOf(rig) or g + V(0, 8, 0)
		if cast and cast.held then
			give("seed", cast.held)
			cast.held = nil
		end
		kit.puff(from, 8, { color = AMBER, color2 = GOLD, size = 0.35, life = 0.3, speed = 14 })
		local out = (g - from).Magnitude > 0.1 and (g - from).Unit or V(0, -1, 0)
		ring(CFrame.lookAt(from, from + out), 0.4 * k, 2.6 * k, 0.55, SMOKE, 12, 0.6 * k, true, 3 * k)
		fire({ from = from, to = g + V(0, 0.3, 0), dur = Shapes.SeedFly, size = 0.95 * k, color = LIME, w = 0.5 * k, c1 = hex("FFFFFF"), c2 = LIME, life = 0.26, arc = (from - g).Magnitude * 0.25 + 2 })
		local v = buildPlant(g, k)
		v.t, v.g, v.k, v.pods, v.heroId, v.focus = 0, g, k, pods, heroId, focus
		v.dir = flatDir((pods[1] and pods[1].a or c + V(0, 0, -1)) - c)
		v.start = Shapes.PodFirst + (#pods - 1) * Shapes.PodStep + Shapes.PodFly + Shapes.Dive
		v.bloomT = v.start + 3 * Shapes.RootStep + Shapes.Bloom
		v.endT = v.bloomT + 1.2
		v.roots, v.blooms = roots, blooms
		v.fired = {}
		table.insert(plants, v)
		-- семя воткнулось: трещины, комья, пыльца, растение пошло в рост
		task.delay(Shapes.SeedFly, function()
			cracks(g, 6, 3.6 * k, 1.6)
			dust(g, 10, 1.4 * k, 0.9)
			Fx.chunks(g + V(0, 0.8, 0), DIRT, LOW and 3 or 10, 30, SLATE, 0.8)
			pollen(g + V(0, 1, 0), 14, 9)
			-- шарик лопнул: скорлупа в стороны, зелёная вспышка
			Fx.chunks(g + V(0, 1, 0), STEEL, LOW and 2 or 6, 40, METAL, 0.45)
			kit.light(g + V(0, 2, 0), LIME, 26, 6, 0.35)
			ring(groundCF(g), 0.5, 4.5 * k, 0.4, LIME, 14)
			Fx.addShake(0.3, g)
			Fx.heroSound(heroId, "h1", g, 0.8)
			Fx.heroSound(heroId, "g1", g)
		end)
	end

	-- рисуем корень по точкам: f = какая доля корня уже выросла
	local function buildRoot(v, j)
		local segs = v.roots[j]
		local tip = v.blooms[j] and v.blooms[j].a or segs[3].b
		local c = segs[1].a
		local d = tip - c
		local side = V(-d.Z, 0, d.X).Unit
		local pts, M = {}, LOW and 4 or 7
		local ph = rng:NextNumber(0, 6)
		for i = 0, M do
			local u = i / M
			local pos = c:Lerp(tip, u) + side * math.sin(u * 6 + ph) * 0.55 * v.k * u
			table.insert(pts, ground(pos) + V(0, 0.12, 0))
		end
		local list = {}
		for i = 1, M do
			local q = take("seg", newSeg)
			q.Color, q.Material, q.Transparency = i % 2 == 0 and BARK or BARK2, WOOD, 1
			list[i] = q
		end
		-- корешки в стороны
		local twigs = {}
		for n, u in { 0.45, 0.75 } do
			local base = pts[math.floor(u * M) + 1]
			local q = take("seg", newSeg)
			q.Color, q.Material, q.Transparency = BARK2, WOOD, 1
			twigs[n] = { q = q, a = base, b = base + (side * (n == 1 and 1 or -1) + d.Unit * 0.6).Unit * 1.6 * v.k, u = u }
		end
		local glow = take("seg", newSeg)
		glow.Color, glow.Material = LIME, NEON
		Fx.soft(glow)
		return { pts = pts, segs = list, twigs = twigs, glow = glow, tip = pts[#pts] }
	end

	local function flower(pos, k, color)
		local f = { pos = pos, petals = {}, k = k }
		for i = 1, LOW and 4 or 6 do
			local q = take("petal", newPetal)
			q.Color, q.Material, q.Transparency = i % 2 == 0 and color or FLOWER[4]:Lerp(color, 0.55), SMOOTH, 0
			f.petals[i] = q
		end
		f.center = take("petal", newPetal)
		f.center.Color, f.center.Material, f.center.Transparency = AMBER, NEON, 0
		return f
	end

	local function stepPlants(dt)
		for i = #plants, 1, -1 do
			local v = plants[i]
			v.t += dt
			local t, k, g = v.t, v.k, v.g
			if t > v.endT then
				table.remove(plants, i)
				for _, q in v.parts do
					q:Destroy()
				end
				for _, rt in v.built or {} do
					for _, q in rt.segs do
						give("seg", q)
					end
					for _, tw in rt.twigs do
						give("seg", tw.q)
					end
					give("seg", rt.glow)
				end
				for _, f in v.flowers or {} do
					for _, q in f.petals do
						give("petal", q)
					end
					if f.center then give("petal", f.center) end
				end
				continue
			end
			-- РАСТЕНИЕ: растёт с пружинкой, потом ныряет в землю
			local grow = spring((t - Shapes.SeedFly) / 0.6)
			local sink = ss(v.start - Shapes.Dive, v.start, t)
			local alive = grow > 0.001 and sink < 0.999
			if alive then
				local H = 11 * k * grow
				local down = V(0, -H * sink * 0.9, 0)
				local sway = math.sin(t * 2.2) * 0.12
				-- куда смотрит бутон: на ближайший следующий выстрел
				local nextPod
				for _, s in v.pods do
					if s.go + 0.02 > t then
						nextPod = s
						break
					end
				end
				local want = nextPod and flatDir(nextPod.a - g) or v.dir
				v.dir = v.dir:Lerp(want, math.min(1, dt * 10))
				v.dir = v.dir.Magnitude > 0.01 and v.dir.Unit or want
				local function stemAt(u)
					local bend = (0.9 * k * math.sin(u * 1.6) + sway * u * H * 0.3)
					return g + down + V(0, u * H, 0) - v.dir * bend * grow
				end
				-- холмик земли
				v.mound.Size = V(3.4, 0.9, 3.4) * k * math.max(0.05, 1 - sink * 0.5)
				v.mound.CFrame = CF(g + V(0, 0.1, 0))
				v.mound.Transparency = 0
				for n, q in v.clods do
					local a = n * 2.1
					q.CFrame = CF(g + V(math.cos(a) * 1.5 * k, 0.25, math.sin(a) * 1.5 * k)) * CFrame.Angles(a, a * 2, 0)
					q.Transparency = 0
				end
				for n, q in v.stem do
					rod(q, stemAt((n - 1) / 4), stemAt(n / 4), (2.1 - n * 0.2) * k * math.max(0.2, grow))
					q.Transparency = 0
				end
				-- листья: появляются чуть позже стебля и качаются
				for n, lf in v.leaves do
					local u = 0.22 + n * 0.14
					local open = spring((t - Shapes.SeedFly - 0.1 - n * 0.05) / 0.5) * (1 - sink)
					local yaw = n * 2.3 + math.sin(t * 1.8 + n) * 0.08
					local len = 4.2 * k * math.max(0.05, open)
					local cf = CF(stemAt(u)) * CFrame.Angles(0, yaw, 0) * CFrame.Angles(0, 0, -0.35 + math.sin(t * 2.4 + n) * 0.06) * CF(len / 2, 0, 0)
					lf[1].Size, lf[1].CFrame, lf[1].Transparency = V(len, 0.16 * k, len * 0.45), cf, 0
					lf[2].Size, lf[2].CFrame, lf[2].Transparency = V(len * 0.9, 0.18 * k, 0.07 * k), cf, 0
				end
				-- бутон-пушка: сжимается перед выстрелом, раздувается и вспыхивает на выстреле
				local squeeze, kick = 0, 0
				for _, s in v.pods do
					local d = t - s.go
					squeeze = math.max(squeeze, ss(-0.15, 0, d) * (1 - ss(0, 0.03, d)))
					if d > 0 and d < 0.4 then
						kick = math.max(kick, math.exp(-d * 11))
					end
				end
				local top = stemAt(1)
				local look = (v.dir * 0.85 + V(0, -0.35, 0)).Unit
				local bud = CFrame.lookAt(top + V(0, 1.3 * k, 0), top + V(0, 1.3 * k, 0) + look) * CF(0, 0, 0.6 * k * kick)
				local bs = 1.4 * k * grow * (1 - sink)
				local sx, sz = 1 + 0.18 * squeeze + 0.22 * kick, 1 - 0.22 * squeeze + 0.3 * kick
				-- пасть: перед выстрелом захлопнута, на выстреле распахивается, в паузах щёлкает
				local chew = 0.5 + 0.5 * math.sin(t * 7)
				local open = (0.16 + 0.1 * chew) * (1 - squeeze) + 0.85 * kick
				local hinge = bud * CF(0, 0, 1.1 * bs)
				local L = 3.6 * bs * sz
				for m = 1, 2 do
					local sign = m == 1 and 1 or -1
					local jaw = hinge * CFrame.Angles(sign * open, 0, 0)
					local h = (m == 1 and 1.7 or 1.25) * bs
					v.jaws[m].Size, v.jaws[m].CFrame, v.jaws[m].Transparency = V(3.3 * sx * bs, h, L), jaw * CF(0, sign * h * 0.42, -L * 0.42), 0
					v.lipsJ[m].Size, v.lipsJ[m].CFrame, v.lipsJ[m].Transparency = V(3.42 * sx * bs, 0.34 * bs, L * 1.03), jaw * CF(0, sign * 0.12 * bs, -L * 0.42), 0
					local half = #v.teeth / 2
					for n = 1, half do
						local q = v.teeth[(m - 1) * half + n]
						local a = ((n - 0.5) / half - 0.5) * math.pi * 1.15
						local len = (n % 2 == 0 and 0.62 or 0.85) * bs
						q.Size, q.Transparency = V(0.34 * bs, len, 0.34 * bs), 0
						q.CFrame = jaw * CF(math.sin(a) * 1.5 * sx * bs, -sign * (len / 2 - 0.12 * bs), -L * 0.42 - math.cos(a) * L * 0.46) * CFrame.Angles(0, -a, 0) * CFrame.Angles(0, 0, m == 1 and math.pi or 0)
					end
				end
				v.core.Size, v.core.CFrame, v.core.Transparency = V(1.9, 1.0 + 1.6 * kick, 1.6) * bs, hinge * CF(0, 0, -1.3 * bs), 0.05
				v.light.Brightness = Fx.lux(1.5 + 6 * kick)
				for n, q in v.spots do
					local a = n * 2.4
					q.Size = V(0.55, 0.3, 0.55) * bs
					q.CFrame = hinge * CFrame.Angles(open, 0, 0) * CF(math.sin(a) * 0.9 * bs, 1.42 * bs, -L * 0.42 + math.cos(a) * 0.8 * bs)
					q.Transparency = 0
				end
				for n, q in v.sepals do
					local a = n / 3 * TAU
					q.Size = V(1.2, 0.4, 2.1) * bs
					q.CFrame = bud * CF(math.cos(a) * 1.2 * bs, math.sin(a) * 1.2 * bs, 1.2 * bs) * CFrame.Angles(0, 0, a) * CFrame.Angles(-0.5, 0, 0)
					q.Transparency = 0
				end
				-- выстрел: вспышка у рта, семя летит в цель
				for n, s in v.pods do
					if not v.fired[n] and t >= s.go then
						v.fired[n] = true
						local mouth = (bud * CF(0, 0, -2.1 * bs)).Position
						ring(CFrame.lookAt(mouth, mouth + look), 0.5 * k, 2.2 * k, 0.5, SMOKE, 10, 0.55 * k, true, 2.5 * k)
						kit.light(mouth, AMBER, 18, 5, 0.25)
						kit.puff(mouth, 8, { color = GOLD, color2 = AMBER, size = 0.5, life = 0.3, speed = 18 })
						pollen(mouth, 4, 6)
						Fx.heroSound(v.heroId, "p1", mouth, rng:NextNumber(0.9, 1.2))
						local hitAt = ground(s.a) + V(0, 0.3, 0)
						fire({ from = mouth, to = hitAt, dur = Shapes.PodFly, size = 0.55 * k, color = AMBER, w = 0.3 * k, c1 = GOLD, c2 = LIME, life = 0.15, arc = 1.5, onHit = function()
							podHit(s, v.heroId)
						end })
					end
				end
			else
				for _, q in v.parts do
					q.Transparency = 1
				end
				v.light.Brightness = 0
			end
			if sink > 0 and not v.dived then
				-- нырок: земля вздыбилась, пошёл треск корней
				v.dived = true
				dust(g, 12, 1.6 * k, 1)
				Fx.chunks(g + V(0, 1, 0), DIRT, LOW and 4 or 12, 34, SLATE, 0.9)
				Fx.addShake(0.35, g)
				Fx.heroSound(v.heroId, "r1", g)
			end
			-- КОРНИ: ползут от середины к краям, волной
			if t >= v.start - 0.02 and not v.built then
				v.built = {}
				for j in v.roots do
					v.built[j] = buildRoot(v, j)
				end
			end
			for j, rt in v.built or {} do
				local f = math.clamp((t - v.start) / (3 * Shapes.RootStep), 0, 1)
				local crumble = ss(v.bloomT + 0.6, v.bloomT + 1.05, t)
				local M = #rt.segs
				for n, q in rt.segs do
					local a, b = rt.pts[n], rt.pts[n + 1]
					local u0 = (n - 1) / M
					local part1 = math.clamp((f - u0) * M, 0, 1)
					if part1 <= 0 then
						q.Transparency = 1
						continue
					end
					local w = (0.8 - 0.55 * u0) * k * (1 - crumble)
					beam(q, a, a:Lerp(b, part1), math.max(0.02, w), math.max(0.02, w * 0.7))
					q.Transparency = crumble * 0.6
				end
				for _, tw in rt.twigs do
					local g2 = math.clamp((f - tw.u) * 3, 0, 1)
					if g2 > 0 then
						beam(tw.q, tw.a, tw.a:Lerp(tw.b, g2), 0.25 * k * (1 - crumble) + 0.02, 0.2 * k)
						tw.q.Transparency = crumble * 0.6
					end
				end
				-- светящийся кончик, пока корень растёт
				if f > 0 and f < 1 then
					local idx = math.clamp(math.floor(f * M) + 1, 1, M)
					local at = rt.pts[idx]:Lerp(rt.pts[idx + 1], f * M - idx + 1)
					rt.glow.Size, rt.glow.CFrame, rt.glow.Transparency = Vector3.one * 0.45 * k, CF(at + V(0, 0.15, 0)), 0.1
				else
					rt.glow.Transparency = 1
				end
				-- каждый кусок бьёт: комья и трещинка в этом месте
				for qn = 1, 3 do
					local s = v.roots[j][qn]
					rt.hit = rt.hit or {}
					if s and not rt.hit[qn] and t >= s.t then
						rt.hit[qn] = true
						local at = rt.pts[math.clamp(math.floor(qn / 3 * M) + 1, 1, M + 1)]
						Fx.chunks(at + V(0, 0.5, 0), DIRT, LOW and 1 or 3, 22, SLATE, 0.55)
						if not LOW or qn ~= 2 then
							cracks(at, 1, 2.4 * k, 1.4)
						end
					end
				end
			end
			-- ЦВЕТЫ на концах корней, потом всё рассыпается лепестками
			if t >= v.bloomT and not v.flowers then
				v.flowers = {}
				for j, rt in v.built or {} do
					v.flowers[j] = flower(rt.tip, k, FLOWER[(j - 1) % 3 + 1])
					pollen(rt.tip + V(0, 0.6, 0), 6, 7)
				end
				kit.light(g + V(0, 3, 0), LIP, 10 * 3 * k, 3, 0.6)
				Fx.heroSound(v.heroId, "f1", g)
			end
			for j, f in v.flowers or {} do
				if f.gone then
					continue
				end
				local open = spring((t - v.bloomT) / 0.35)
				local fall = t >= v.bloomT + 0.65
				if fall then
					f.gone = true
					burstPetals(f.pos + V(0, 0.5, 0), LOW and 2 or 6, 10, { f.petals[1].Color, f.petals[2].Color, FLOWER[4] }, 0.55 * k)
					for _, q in f.petals do
						give("petal", q)
					end
					give("petal", f.center)
					f.petals, f.center = {}, nil
					if j == 1 then
						Fx.heroSound(v.heroId, "z1", g)
					end
					continue
				end
				local base = CF(f.pos + V(0, 0.35 * k, 0))
				local n = #f.petals
				for m, q in f.petals do
					local tilt = 1.3 * (1 - open) + 0.12
					local len = 1.15 * k * math.max(0.1, open)
					q.Size = V(0.62 * k, 0.1 * k, len)
					q.CFrame = base * CFrame.Angles(0, m / n * TAU + j, 0) * CFrame.Angles(tilt, 0, 0) * CF(0, 0, -len / 2)
				end
				f.center.Size, f.center.CFrame = Vector3.one * 0.5 * k * math.max(0.1, open), base * CF(0, 0.08, 0)
			end
		end
	end

	---------------------------------------------------------------------------
	-- HARBOR BREAKER: огромная рогатка из двух мачт, лоза и медь. Ядро из камня и корней
	function newSling(rig, dir, wind, heroId)
		local stand = rig.frames.root
		local k = scaleOf(rig)
		local B = ground(stand.Position + dir * 4.6 * k)
		local F = CFrame.lookAt(B, B + dir)
		local v = { rig = rig, F = F, k = k, t = 0, wind = wind, parts = {}, fixed = {}, heroId = heroId, dir = dir }
		local function fixed(q, at)
			table.insert(v.parts, q)
			table.insert(v.fixed, { q, at })
			return q
		end
		local tips = {}
		for _, x in { -1, 1 } do
			local mast = CF(x * 1.05 * k, 0, 0) * CFrame.Angles(0, 0, -x * 0.3)
			fixed(part(V(7.6 * k, 0.9 * k, 0.9 * k), HIDE, hex("8A5238"), 0, CYL, WOOD), mast * CF(0, 3.6 * k, 0) * CFrame.Angles(0, 0, math.pi / 2))
			for _, h in { 2.1, 5.4 } do
				fixed(part(V(0.32 * k, 1.08 * k, 1.08 * k), HIDE, COPPER, 0, CYL, METAL), mast * CF(0, h * k, 0) * CFrame.Angles(0, 0, math.pi / 2))
			end
			for n, h in { 1.3, 3.1, 4.4, 6.3 } do
				fixed(part(V(1.12 * k, 0.17 * k, 0.17 * k), HIDE, n % 2 == 0 and CREAM or ROPE, 0, nil, FABRIC), mast * CF(0, h * k, 0) * CFrame.Angles(0, n * 0.9, 0.45))
			end
			fixed(part(V(1.7 * k, 1.12 * k, 1.12 * k), HIDE, CREAM, 0, CYL, FABRIC), mast * CF(0, 6.35 * k, 0) * CFrame.Angles(0, 0, math.pi / 2))
			fixed(part(V(1.1 * k, 0.4 * k, 1.1 * k), HIDE, COPPER, 0, CYL, METAL), mast * CF(0, 7.35 * k, 0) * CFrame.Angles(0, 0, math.pi / 2))
			table.insert(tips, F * mast * CF(0, 7.1 * k, 0))
			-- корни-упоры у основания
			for n = 1, 2 do
				fixed(part(V(0.5 * k, 1.3 * k, 1.6 * k), HIDE, BARK, 0, nil, WOOD, "WedgePart"), CF(x * (1.5 + n * 0.4) * k, 0.5 * k, (n - 1.5) * 1.2 * k) * CFrame.Angles(0, x * (n * 0.7), 0))
			end
		end
		-- перекладина и рваный парус на левой мачте
		fixed(part(V(2.6 * k, 0.5 * k, 0.5 * k), HIDE, hex("5A3A20"), 0, nil, WOOD), CF(0, 1.5 * k, 0))
		fixed(part(V(0.08 * k, 1.5 * k, 1.2 * k), HIDE, CREAM, 0, nil, FABRIC), CF(-2.75 * k, 6.1 * k, 0.5 * k) * CFrame.Angles(0.1, 0, 0.3))
		fixed(part(V(0.1 * k, 0.4 * k, 0.4 * k), HIDE, hex("C9A34E"), 0, nil, FABRIC), CF(-2.7 * k, 6.3 * k, 0.55 * k) * CFrame.Angles(0.1, 0, 0.3))
		v.tips = { tips[1].Position, tips[2].Position }
		v.rest = (v.tips[1] + v.tips[2]) / 2
		v.bands = {}
		for i = 1, 2 do
			v.bands[i] = Fx.soft(part(Vector3.one, HIDE, AMBER, 0, nil, NEON))
			table.insert(v.parts, v.bands[i])
		end
		v.pouch = part(Vector3.one, HIDE, hex("5A3A20"), 0, nil, FABRIC)
		table.insert(v.parts, v.pouch)
		-- ядро: стальной шар в обручах, внутри светятся янтарные щели
		v.core = part(Vector3.one, HIDE, STEEL, 0, BALL, METAL)
		v.coreParts = {}
		for n = 1, 3 do
			table.insert(v.coreParts, { part(Vector3.one, HIDE, hex("4A5058"), 0, CYL, METAL), CFrame.Angles(n * 1.1, n * 0.7, 0) * CFrame.Angles(0, 0, math.pi / 2), "ring" })
		end
		for n = 1, 3 do
			table.insert(v.coreParts, { Fx.soft(part(Vector3.one, HIDE, AMBER, 0, nil, NEON)), CFrame.Angles(n * 2, n * 1.3, 0.4), "crack" })
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = AMBER, 16 * k, 0
		l.Parent = v.core
		v.light = l
		kit.gather(v.rest:Lerp(stand.Position + V(0, 2.5 * k, 0), 0.6), 7 * k, wind * 0.6, AMBER, PALE, k)
		task.delay(0.28, function()
			-- кулак в землю: трещины, пыль, и мачты рвутся из-под земли
			cracks(B, 7, 4.5 * k, 1.8)
			dust(B, 14, 1.6 * k, 1)
			ring(groundCF(B), 0.8, 6 * k, 0.45, AMBER, 16)
			Fx.chunks(B + V(0, 1, 0), DIRT, LOW and 4 or 12, 36, SLATE, 0.9)
			Fx.addShake(0.45, B)
			Fx.heroSound(heroId, "k2", B)
			Fx.heroSound(heroId, "c2", B)
		end)
		-- землю под рогаткой сломали: она опускается целиком
		v.drop = Fx.Drop.add({ pos = B, move = function(dy)
			local d = V(0, dy, 0)
			v.F += d
			v.rest += d
			v.tips[1] += d
			v.tips[2] += d
			v.pulled = v.pulled and v.pulled + d
		end })
		table.insert(slings, v)
		return v
	end

	local function placeCore(v, at, d, spin)
		local cf = CF(at) * CFrame.Angles(spin, spin * 0.6, 0)
		v.core.Size, v.core.CFrame, v.core.Transparency = Vector3.one * d, cf, 0
		for _, o in v.coreParts do
			if o[3] == "ring" then
				o[1].Size = V(0.22 * d / 2.4, d * 1.04, d * 1.04)
			else
				o[1].Size = V(0.12, 0.12, d * 0.7) * math.max(0.4, d / 2.4)
			end
			o[1].CFrame = cf * o[2] * (o[3] == "crack" and CF(0, d * 0.47, 0) or CF())
			o[1].Transparency = 0
		end
	end

	local function dropSling(v)
		v.drop.dead = true
		for _, q in v.parts do
			q:Destroy()
		end
		v.core:Destroy()
		for _, o in v.coreParts do
			o[1]:Destroy()
		end
	end

	local function stepSlings(dt)
		for i = #slings, 1, -1 do
			local v = slings[i]
			v.t += dt
			local t, k, W = v.t, v.k, v.wind
			if t > W + 6 then
				table.remove(slings, i)
				dropSling(v)
				continue
			end
			-- мачты растут из земли с пружинкой, после выстрела уходят обратно
			local rise = spring((t - 0.3) / 0.4)
			local rel = v.release and t - v.release or -1
			local sink = rel > 0 and ss(0.65, 1.05, rel) or 0
			if rel > 1.1 and not v.flying then
				table.remove(slings, i)
				dropSling(v)
				continue
			end
			if sink > 0 and not v.sank then
				v.sank = true
				dust(v.F.Position, 12, 1.6 * k, 1)
			end
			local pullK = rel < 0 and ss(0.5, W, t) or 0
			local shake = pullK > 0 and V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * 0.06 * pullK * k or Vector3.zero
			local F = v.F * CF(0, -8.5 * k * (1 - rise + sink), 0)
			local lift = F.Position - v.F.Position
			for _, o in v.fixed do
				o[1].CFrame = F * o[2] + shake
				o[1].Transparency = 0
			end
			-- кармашек: тянем к рукам героя, после выстрела он щёлкает вперёд и дрожит
			local stand = v.rig.frames.root
			local hands = stand and stand.Position + V(0, 2.9 * v.rig.scale, 0) + v.dir * 0.9 * v.rig.scale or v.rest
			local at
			if rel < 0 then
				at = v.rest:Lerp(hands, 1 - (1 - pullK) ^ 2) + shake * 2
				v.pulled = at
			else
				at = v.rest + (v.pulled - v.rest) * math.exp(-7 * rel) * math.cos(rel * 22)
			end
			at += lift
			local thin = (0.6 - 0.3 * pullK) * k
			for n, b in v.bands do
				local tip = v.tips[n] + lift + shake
				beam(b, tip, at, thin, thin)
				b.Color = hex("C9822A"):Lerp(hex("FFD36B"), pullK)
				b.Transparency = 0.05
			end
			v.pouch.Size = V(1.6, 1.2, 0.5) * k
			v.pouch.CFrame = CFrame.lookAt(at, at + v.dir)
			v.pouch.Transparency = 0
			-- ядро наливается в кармашке
			if not v.flying and rel < 0 then
				local grow = 0.3 + 0.7 * ss(0.45, W, t)
				placeCore(v, at, 2.4 * k * grow, t * 1.2)
				v.light.Brightness = Fx.lux(5 * pullK)
			end
		end
	end

	-- ядро летит, крутится, тянет толстый след; в конце большой удар
	local cores = {}
	local function impact(s, k, heroId, focus)
		local g = ground(s.a)
		local r = s.r
		mark(g, r * 0.95, CRACK, 0.12, 3)
		mark(g + V(0, 0.02, 0), r * 0.6, hex("3A2614"), 0.05, 3.2)
		-- край кратера из камней
		for n = 1, LOW and 4 or 11 do
			local a = n / (LOW and 4 or 11) * TAU + rng:NextNumber(-0.2, 0.2)
			local q = take("rock", newRock)
			local sz = rng:NextNumber(0.8, 1.6) * k
			q.Color, q.Size, q.Transparency = n % 3 == 0 and BARK2 or STONE, V(sz, sz * 0.7, sz * 1.1), 0
			local at = g + V(math.cos(a) * r * 0.8, sz * 0.15, math.sin(a) * r * 0.8)
			q.CFrame = CF(at - V(0, sz, 0)) * CFrame.Angles(rng:NextNumber(0, 1), a, rng:NextNumber(0, 1))
			tween(q, 0.18, { CFrame = q.CFrame + V(0, sz, 0) }, Enum.EasingStyle.Back)
			-- поднялся из земли, дальше лежит и падает вместе с ней, потом уходит вниз
			task.delay(0.2, Fx.Drop.part, q, 2.15)
			task.delay(2.4, function()
				tween(q, 0.6, { CFrame = q.CFrame - V(0, sz * 0.6, 0), Transparency = 1 })
			end)
			task.delay(3.05, give, "rock", q)
		end
		cracks(g, 11, r * 1.7, 2.6)
		ring(groundCF(g), 1, r * 1.6, 0.45, AMBER, 24, 1.4)
		ring(groundCF(g + V(0, 0.2, 0)), r * 0.6, r * 2.1, 0.7, hex("C9A27A"), 20, 1.6)
		Fx.chunks(g + V(0, 1.5, 0), DIRT, LOW and 7 or 24, 58, SLATE, 1.2)
		Fx.chunks(g + V(0, 1.5, 0), STONE, LOW and 3 or 10, 48, SLATE, 1.5)
		Fx.chunks(g + V(0, 1.5, 0), BARK2, LOW and 2 or 6, 40, WOOD, 0.8)
		dust(g + V(0, 1, 0), 22, 3 * k, 1.4)
		kit.puff(g + V(0, 1.5, 0), 26, { color = AMBER, color2 = GOLD, size = 0.6, life = 0.5, speed = 40 })
		ricochet(g + V(0, 1, 0), g + V(rng:NextNumber(-1, 1), 0, 1), LOW and 3 or 12, 2.4)
		ring(CF(g + V(0, 2 * k, 0)) * CFrame.Angles(math.pi / 2, 0, 0), r * 0.4, r * 1.1, 1.3, SMOKE, 14, 1.6 * k, true, -5 * k)
		kit.light(g + V(0, 3, 0), AMBER, 60, 7, 0.55)
		Fx.addShake(1.2, g)
		if focus then
			Fx.stopUntil = os.clock() + 0.09
			glowEdges(0.45)
		end
		Fx.heroSound(heroId, "h2", g)
	end

	local function harbor(shapes, cast, heroId, focus)
		local boom = shapes[#shapes]
		local v = cast and cast.sling
		local k = v and v.k or math.clamp(boom.r / 8, 1, 2.2)
		local from = v and v.pulled or shapes[1].a
		local d = (boom.a - from).Magnitude > 0.1 and (boom.a - from).Unit or V(0, 0, -1)
		if v then
			v.release, v.flying = v.t, true
		end
		-- выстрел: янтарная вспышка у вилки, кольца воздуха, отдача
		local fork = v and v.rest or from + d * 3
		kit.light(fork, AMBER, 40, 6, 0.3)
		kit.puff(fork, 18, { color = AMBER, color2 = PALE, size = 0.7, life = 0.35, speed = 34 })
		-- ТУННЕЛЬ: ядро рвёт воздух, за ним остаются кольца, каждое раскрывается в тот миг, когда ядро его прошло
		local far = (boom.a - from).Magnitude
		local count = math.clamp(math.floor(far / (LOW and 7 or 4)), 3, LOW and 3 or 10)
		for n = 0, count - 1 do
			local u = (n + 0.4) / count
			task.delay(boom.t * u, function()
				local at = from:Lerp(boom.a, u)
				local face = CFrame.lookAt(at, at + d)
				ring(face, 1.3 * k, (n == 0 and 6.5 or 3.4 + 1.2 * (n % 2)) * k, n == 0 and 0.4 or 0.3, n % 2 == 0 and PALE or AMBER, n == 0 and 18 or 12, 1.1, false, -1.5 * k)
				if n % 2 == 0 then
					ring(face, 1.5 * k, 4.4 * k, 0.9, SMOKE, 11, 1.1 * k, true, 2 * k)
				end
			end)
		end
		Fx.chunks(from, STEEL, LOW and 2 or 4, 26, METAL, 0.3)
		Fx.addShake(0.55, from)
		if focus then
			Fx.stopUntil = os.clock() + 0.04
		end
		-- ядро: своё, если замаха не было (скилл пришёл издалека)
		local core = v or { k = k, core = part(Vector3.one, HIDE, STEEL, 0, BALL, METAL), coreParts = {}, own = true }
		local l1 = kit.trail(core.core, V(0, 0.9 * k, 0), V(0, -0.9 * k, 0), hex("FFFFFF"), AMBER, 0.28, 0.05)
		local l2 = kit.trail(core.core, V(0, 1.8 * k, 0), V(0, -1.8 * k, 0), hex("B89A74"), hex("6B5A44"), 0.45, 0.55)
		l2[3].LightEmission = 0
		local em = kit.emitter(core.core, { texture = kit.PUFF, color = hex("A88B66"), size = 1 * k, size2 = 2.2 * k, tr = 0.5, life = 0.6, speed = 2, rate = 40 })
		table.insert(cores, { v = core, from = from, to = boom.a, t = 0, dur = math.max(0.05, boom.t - 0.03), k = k, trails = { l1, l2 }, em = em })
		-- кусок линии бьёт: обломки и щепки в этом месте
		for _, s in shapes do
			if s.line then
				task.delay(s.t, function()
					local mid = s.b
					Fx.chunks(mid, DIRT, LOW and 2 or 4, 30, SLATE, 0.7)
					Fx.chunks(mid, BARK2, LOW and 1 or 2, 26, WOOD, 0.5)
					Fx.addShake(0.2, mid)
					if s.line % 2 == 1 then
						Fx.heroSound(heroId, "l2", mid, rng:NextNumber(0.85, 1.1))
					end
				end)
			end
		end
		task.delay(boom.t, impact, boom, k, heroId, focus)
	end

	local function stepCores(dt)
		for i = #cores, 1, -1 do
			local c = cores[i]
			c.t += dt
			local k = math.min(1, c.t / c.dur)
			local v = c.v
			if k >= 1 then
				table.remove(cores, i)
				for _, tr in c.trails do
					for _, o in tr do
						o:Destroy()
					end
				end
				c.em:Destroy()
				if v.own then
					v.core:Destroy()
				else
					v.flying = false
					v.core.Transparency = 1
					v.light.Brightness = 0
					for _, o in v.coreParts do
						o[1].Transparency = 1
					end
					v.core.CFrame = HIDE
				end
				continue
			end
			placeCore(v, c.from:Lerp(c.to, k), 2.4 * c.k, c.t * 22)
			if v.light then
				v.light.Brightness = Fx.lux(6)
			end
		end
	end

	---------------------------------------------------------------------------
	-- THOUSAND PIP STORM: снайперский прицел, очередь стальных шариков с рикошетами, последний взрывается
	function newReticle(cast, at, wind)
		local v = { cast = cast, t = 0, wind = wind, ticks = {}, arcs = {}, at = at, pulse = 0 }
		for i = 1, 4 do
			local q = take("seg", newSeg)
			q.Color, q.Material = hex("FFFFFF"), NEON
			Fx.soft(q)
			v.ticks[i] = q
		end
		for i = 1, LOW and 6 or 14 do
			local q = take("seg", newSeg)
			q.Color, q.Material = i % 2 == 0 and AMBER or GOLD, NEON
			Fx.soft(q)
			v.arcs[i] = q
		end
		v.disc = take("disc", newDisc)
		v.disc.Color, v.disc.Material = AMBER, NEON
		v.dot = take("disc", newDisc)
		v.dot.Color, v.dot.Material = hex("FF4A2A"), NEON
		table.insert(reticles, v)
		return v
	end

	local function stepReticles(dt)
		for i = #reticles, 1, -1 do
			local v = reticles[i]
			v.t += dt
			local rig = v.cast.rig
			if rig and rig.aim and rig.aimT and rig.aimT >= v.cast.t0 then
				v.at = v.at:Lerp(rig.aim, math.min(1, dt * 14))
			end
			local stop = v.stop and v.t > v.stop
			if stop or v.t > 6 then
				table.remove(reticles, i)
				for _, list in { v.ticks, v.arcs } do
					for _, q in list do
						give("seg", q)
					end
				end
				give("disc", v.disc)
				give("disc", v.dot)
				continue
			end
			local g = v.at + V(0, 0.2, 0)
			local conv = ss(0, v.wind, v.t)
			v.pulse = math.max(0, v.pulse - dt * 8)
			local r = 7 * (1 - conv) + 1.9 + 0.4 * v.pulse
			local fade = v.stop and ss(v.stop - 0.25, v.stop, v.t) or 0
			-- крест из четырёх штрихов сходится к точке, вокруг крутится пунктирное кольцо
			local spin = v.t * (1.2 - conv) + 0.4 * (1 - conv)
			for n, q in v.ticks do
				local a = n / 4 * TAU
				q.Size = V(1.7 + 0.5 * v.pulse, 0.08, 0.2)
				q.CFrame = CF(g + V(0, 0.1, 0)) * CFrame.Angles(0, a, 0) * CF(r + 0.5, 0, 0)
				q.Transparency = 0.05 + 0.95 * fade
			end
			for n, q in v.arcs do
				local a = n / #v.arcs * TAU + spin
				q.Size = V(0.16, 0.08, r * TAU / #v.arcs * 0.62)
				q.CFrame = CF(g + V(0, 0.06, 0)) * CFrame.Angles(0, a, 0) * CF(r, 0, 0)
				q.Transparency = 0.15 + 0.85 * fade
			end
			local rr = r * 2 + 0.3
			v.disc.Size, v.disc.CFrame, v.disc.Transparency = V(0.05, rr, rr), flatAt(g), 0.7 + 0.3 * fade
			v.dot.Size, v.dot.CFrame, v.dot.Transparency = V(0.07, 0.6 + v.pulse, 0.6 + v.pulse), flatAt(g + V(0, 0.02, 0)), 0.15 + 0.85 * fade
		end
	end

	local function pips(shapes, cast, heroId, focus)
		local rig = cast and cast.rig
		local base = shapes[1].a - shapes[1].off
		local k = math.clamp(shapes[1].r / 1.7, 0.8, 2.2)
		local n = #shapes
		local last = shapes[n]
		-- руки смазываются: короткие ленты за кистью и кармашком
		local blur = {}
		if rig and not rig.dead and rig.pouch then
			table.insert(blur, kit.trail(rig.pouch, V(0, 0.25, 0), V(0, -0.25, 0), AMBER, PALE, 0.08, 0.35))
			for idx = #rig.parts, 1, -1 do
				if rig.joints[idx] == "armR" then
					local hand = rig.parts[idx]
					table.insert(blur, kit.trail(hand, V(0, 0.45, 0), V(0, -0.45, 0), hand.Color, hand.Color, 0.07, 0.55))
					break
				end
			end
		end
		local ret = cast and cast.ret
		if ret then
			ret.stop = ret.t + last.t + 0.35
		end
		local t0 = cast and cast.t0 or os.clock()
		for i, s in shapes do
			task.delay(s.go, function()
				local aim = base
				if rig and rig.aim and rig.aimT and rig.aimT >= t0 then
					aim = rig.aim
				end
				local to = aim + s.off
				local from = pouchOf(rig) or to + V(0, 6, 6)
				if rig then
					rig:kickSling()
					local stand = rig.frames.root
					local pose = rig.dancing or rig.swing
					if pose and stand then
						local d = V(to.X - stand.Position.X, 0, to.Z - stand.Position.Z)
						pose.dir = d.Magnitude > 0.2 and d.Unit or pose.dir
					end
				end
				if ret then
					ret.pulse = 1
				end
				local dur = math.max(0.03, s.t - s.go)
				if s.last then
					kit.light(from, GOLD, 20, 4, 0.3)
					local d1 = (to - from).Magnitude > 0.1 and (to - from).Unit or V(0, -1, 0)
					ring(CFrame.lookAt(from, from + d1), 0.5 * k, 4 * k, 0.35, PALE, 14, 0.9 * k)
					ring(CFrame.lookAt(from, from + d1), 0.6 * k, 3 * k, 0.9, SMOKE, 12, 0.8 * k, true, 4 * k)
					glint(function() return pouchOf(rig) or from end, 6 * k, 0.22, 0)
					Fx.heroSound(heroId, "s2", from, 1.4)
					fire({ from = from, to = to, dur = dur, size = 1.1 * k, color = GOLD, w = 0.55 * k, c1 = GOLD, c2 = AMBER, life = 0.3, onHit = function(at)
						local g = ground(at)
						-- взрыв: огненный шар, грибок дыма, кольца, рикошеты во все стороны
						local r1 = s.r
						for n = 1, LOW and 2 or 6 do
							local q = take("petal", newPetal)
							local a, up = n * 2.4, n / 6
							q.Color, q.Material, q.Transparency = n % 3 == 0 and hex("FFF2C2") or n % 3 == 1 and GOLD or FLAME, NEON, 0.05
							q.CFrame, q.Size = CF(g + V(0, 0.8, 0)), Vector3.one * r1 * 0.5
							tween(q, 0.32, { Size = Vector3.one * r1 * (1.35 - 0.5 * up), CFrame = CF(g + V(math.cos(a) * r1 * 0.5, 0.8 + up * r1 * 1.1, math.sin(a) * r1 * 0.5)) }, Enum.EasingStyle.Quad)
							task.delay(0.16, tween, q, 0.22, { Transparency = 1 })
							task.delay(0.42, give, "petal", q)
						end
						dust(g + V(0, 2, 0), 16, 2.2, 1.2)
						ring(groundCF(g), 0.6, r1 * 2, 0.4, GOLD, 18, 1.2)
						ring(CF(g + V(0, 1.5, 0)) * CFrame.Angles(math.pi / 2, 0, 0), r1 * 0.4, r1 * 1.2, 1.1, SMOKE, 12, 1.3, true, -6)
						cracks(g, 6, r1 * 1.2, 1.6)
						mark(g, r1 * 0.9, CRACK, 0.2, 2.2)
						ricochet(g + V(0, 0.6, 0), from, LOW and 4 or 14, 2)
						kit.puff(g + V(0, 1, 0), 20, { color = GOLD, color2 = FLAME, size = 0.6, life = 0.5, speed = 34 })
						Fx.chunks(g + V(0, 1, 0), DIRT, LOW and 3 or 8, 40, SLATE, 0.9)
						kit.light(g + V(0, 2, 0), FLAME, 46, 8, 0.45)
						Fx.addShake(0.7, g)
						if focus then
							Fx.stopUntil = os.clock() + 0.05
							glowEdges(0.3)
						end
						Fx.heroSound(heroId, "x3", g)
					end })
					for _, b in blur do
						task.delay(0.2, function()
							for _, o in b do
								o:Destroy()
							end
						end)
					end
					return
				end
				kit.puff(from, 3, { color = GOLD, size = 0.3, life = 0.15, speed = 14 })
				if not LOW or i % 2 == 1 then
					glint(function() return pouchOf(rig) or from end, 1.7 * k, 0.08, 0)
				end
				if i % 4 == 1 then
					-- дымное колечко от рогатки
					local d1 = (to - from).Magnitude > 0.1 and (to - from).Unit or V(0, -1, 0)
					ring(CFrame.lookAt(from, from + d1), 0.25 * k, 1.1 * k, 0.45, SMOKE, 8, 0.3 * k, true, 2.2 * k)
				end
				if i % 2 == 1 then
					Fx.heroSound(heroId, "p3", from, 1.7 + 0.5 * i / n)
				end
				fire({ from = from, to = to, dur = dur, size = 0.5 * k, color = hex("FFF6D8"), w = 0.36 * k, c1 = hex("FFFFFF"), c2 = AMBER, life = 0.2, onHit = function(at)
					kit.puff(at + V(0, 0.3, 0), 5, { color = GOLD, color2 = FLAME, size = 0.4, life = 0.25, speed = 20 })
					if i % 2 == 0 then
						dust(at + V(0, 0.4, 0), 2, 0.7, 0.6)
					end
					local d = take("disc", newDisc)
					d.Color, d.Material, d.Size, d.CFrame, d.Transparency = AMBER, NEON, V(0.05, 0.4, 0.4), flatAt(at + V(0, 0.12, 0)), 0.2
					tween(d, 0.18, { Size = V(0.05, s.r * 2.1, s.r * 2.1), Transparency = 1 })
					task.delay(0.2, give, "disc", d)
					if not LOW or i % 2 == 0 then
						Fx.chunks(at + V(0, 0.4, 0), STEEL, 1, 18, METAL, 0.25)
						ricochet(at + V(0, 0.2, 0), from, (LOW or i % 2 == 0) and 1 or 2, 1)
					end
					if i % 3 == 0 then
						Fx.heroSound(heroId, "h3", at, rng:NextNumber(1.1, 1.5))
						Fx.addShake(0.08, at)
					end
				end })
			end)
		end
	end

	---------------------------------------------------------------------------
	-- focus: свой удар или удар босса по нам
	function Garden.burst(shapes, kind, heroId, focus)
		local cast = casts[shapes]
		casts[shapes] = nil
		if kind == "seedling" then
			seedling(shapes, cast, heroId, focus)
		elseif kind == "harbor" then
			harbor(shapes, cast, heroId, focus)
		else
			pips(shapes, cast, heroId, focus)
		end
	end

	function Garden.step(dt)
		stepHeld()
		stepGlints(dt)
		stepShots(dt)
		stepPetals(dt)
		stepRings(dt)
		stepPlants(dt)
		stepSlings(dt)
		stepCores(dt)
		stepReticles(dt)
		stepZoom(dt)
		-- замах без удара (удар не пришёл): чистим через 5 секунд
		for shapes, c in casts do
			if os.clock() - c.t0 > 5 then
				casts[shapes] = nil
				if c.held then
					give("seed", c.held)
				end
			end
		end
	end

	return Garden
end
