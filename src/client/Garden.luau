-- СНАЙПЕР С РОГАТКОЙ (Bramble): семя, из которого вырывается хищное растение (seedling, само растение в Snapper), рогатка вдвое выше героя
-- и раскалённое ядро (harbor), сплошная очередь с сетью рикошетов, которую последний выстрел стягивает в цветок (pips).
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
	local ANG, UP = CFrame.Angles, Vector3.yAxis
	local Forms, Creature = Fx.Forms, Fx.Creature
	local Snapper = require(script.Parent.Snapper)(Fx, kit)

	---------------------------------------------------------------------------
	-- ПУЛ: детали не удаляются, а прячутся и ждут следующего скилла
	local pools = {}
	local function take(key, make)
		local list = pools[key]
		local q = list and table.remove(list)
		return q or make()
	end
	local function give(key, q)
		if key == "seg" then
			Fx.hard(q)
		end
		q.Transparency, q.CFrame = 1, HIDE
		pools[key] = pools[key] or {}
		if #pools[key] < 90 then
			table.insert(pools[key], q)
		else
			q:Destroy()
		end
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
	local function newDisc()
		return part(V(0.08, 1, 1), HIDE, CRACK, 1, CYL, SMOOTH)
	end

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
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

	---------------------------------------------------------------------------
	-- КОЛЬЦО: лежит в плоскости XY у cf. Для земли cf = ground(pos), для воздуха cf смотрит по полёту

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

	-- БЛИК ПРИЦЕЛА: крест из четырёх тонких лучей вспыхивает и гаснет. at(): где он сейчас
	local glints = {}
	local function glint(at, size, sec, delay, color)
		local v = { at = at, size = size, sec = sec, t = -(delay or 0), parts = {} }
		for i = 1, 3 do
			local q = take("seg", newSeg)
			q.Color, q.Material, q.Transparency = i == 3 and AMBER or color or hex("FFFFFF"), NEON, 1
			Fx.soft(q) -- светящийся брусок виден квадратом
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
			cast.sling = newSling(rig, to, wind, heroId, focus)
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
	-- SEEDLING SIEGE. Главная картинка: из-под земли вырывается зубастое чудище выше героя, плюётся семенами, ныряет, и корни рвут землю
	local function blossom(pos, size, color, life, wait, up, stalk)
		-- бутон, раскрылся, перезрел, осыпался. pos двигается: блок сломали, цветок падает
		local at = { y = 0 }
		local drop = Fx.Drop.add({ pos = pos, life = life + (wait or 0), move = function(dy)
			at.y += dy
		end })
		local base = CFrame.lookAt(Vector3.zero, up and kit.look(Vector3.zero, up).LookVector or V(0.02, 1, 0)) * ANG(-math.pi / 2, rng:NextNumber(0, 6), 0)
		local list, stage = {}, 0
		Forms.act(life, list, function(t, k)
			local want = t < 0.06 and 1 or t < life * 0.72 and 2 or 3
			if want ~= stage then
				stage = want
				for q = 1, #list > 0 and 2 or 0 do
					Forms.give(list[q])
				end
				list[1] = Forms.take("bloom" .. stage, color, SMOOTH, 0)
				list[2] = Forms.take("heart1", GOLD, NEON, 0)
			end
			local s = size * (0.25 + 0.75 * Forms.over(math.min(1, t / 0.22))) * (1 - ss(life * 0.86, life, t))
			local high = (stalk or 0) * Forms.over(math.min(1, t / 0.2)) * (1 - ss(life * 0.86, life, t))
			if stalk then
				-- на стебле: из ямы цветок видно
				list[3] = list[3] or Forms.take("needle", STEM, SMOOTH, 0)
				Forms.put(list[3], CF(pos + V(0, at.y + high * 0.4, 0)) * ANG(math.pi / 2, 0, 0), V(size * 0.22, size * 0.22, high * 1.4 + 0.1))
			end
			local cf = CF(pos + V(0, at.y + 0.1 + high, 0)) * base * ANG(0, 0.6 * (1 - Forms.over(math.min(1, t / 0.3))), 0)
			Forms.put(list[1], cf, V(s, s * (stage == 1 and 1.25 or 1), s))
			Forms.put(list[2], cf * CF(0, 0.05 * s, 0), V(s, s, s) * 0.95)
			if k > 0.84 and not at.fell then
				at.fell = true
				for i = 1, LOW and 2 or 5 do
					local a = i * 1.3
					Forms.fling("petal1", pos + V(math.cos(a) * size * 0.4, at.y + size * 0.3, math.sin(a) * size * 0.4), V(math.cos(a) * 9, 9, math.sin(a) * 9), size * 0.55, color, { life = rng:NextNumber(0.8, 1.3), g = 22, spin = 7, drag = 1.5 })
				end
			end
		end, wait)
		return drop
	end

	local function podHit(s, heroId)
		local g = ground(s.a)
		local r = s.r
		Forms.blow("surge", { core = not LOW and PALE or nil, color = AMBER, edge = LEAF2, edgeTr = 0, life = 0.3, at = function(k)
			local q = r * (0.35 + 0.95 * (1 - (1 - k) ^ 3))
			return CF(g) * ANG(0, s.pod, 0), V(q, 3 * (1 - 0.7 * k), q)
		end })
		-- семя лопнуло колючками
		for i = 1, LOW and 3 or 6 do
			local a = i * 2.4 + s.pod
			Forms.fling("needle", g + V(0, 0.6, 0), V(math.cos(a) * 24, 18, math.sin(a) * 24), V(0.35, 0.35, 1.5), i % 2 == 0 and LIME or GOLD, { mat = NEON, life = 0.35, g = 70, cf = kit.look(g, V(math.cos(a), 0.8, math.sin(a))), spin = 1 })
		end
		Forms.glint(g + V(0, 1, 0), r * 2.6, GOLD, 0.13)
		local color, mat = kit.stuff(g)
		Fx.chunks(g + V(0, 0.8, 0), color, LOW and 2 or 5, 32, mat, 0.75)
		cracks(g, 5, r * 1.3, 1.2)
		mark(g, r * 0.75, CRACK, 0.3, 1.4)
		blossom(g, r * 0.7, FLOWER[s.pod % 3 + 1], 0.9, 0.06)
		Fx.addShake(0.25, g)
		Fx.heroSound(heroId, "h1", g, rng:NextNumber(0.9, 1.25))
	end

	-- кусок корня от a до b вырывается из земли горбом
	local function rootPiece(a, b, w, life, seed)
		local from, to = ground(a), ground(b)
		local d = to - from
		if d.Magnitude < 0.3 then
			return
		end
		local h = Forms.take(seed % 2 == 0 and "root1" or "root2", seed % 3 == 0 and BARK2 or hex("9A6A3C"), SMOOTH, 0)
		local at = { y = 0 }
		Fx.Drop.add({ pos = (from + to) / 2, life = life, move = function(dy)
			at.y += dy
		end })
		local cf = CFrame.lookAt(from, to)
		Forms.put(h, HIDE, Vector3.one)
		Forms.act(life, { h }, function(t)
			local grow, out = Forms.over(math.min(1, t / 0.14)), ss(life - 0.35, life, t)
			local fat = w * (0.3 + 0.7 * grow) * (1 - 0.6 * out)
			Forms.put(h, CF(0, at.y - out * w * 0.16, 0) * cf, V(fat, fat * 2 * (0.4 + 0.6 * grow), d.Magnitude * 1.12 * math.min(1, 0.3 + t / 0.12)))
		end)
	end

	local function seedling(shapes, cast, heroId, focus)
		local rig = cast and cast.rig
		local seed, pods = shapes[1], {}
		for _, s in shapes do
			if s.pod then
				table.insert(pods, s)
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
		-- выстрел навесом
		local out = (g - from).Magnitude > 0.1 and (g - from).Unit or V(0, -1, 0)
		Forms.glint(from, 5 * k, LIME, 0.14)
		local hoop = Forms.take("hoop1", PALE, NEON, 0)
		Forms.act(0.22, { hoop }, function(_, q)
			Forms.put(hoop, CFrame.lookAt(from + out * (1 + 4 * q), from + out * 9), V(2.4 * q + 0.5, 2.4 * q + 0.5, 1.5) * k * (1 - 0.3 * q))
		end)
		fire({ from = from, to = g + V(0, 0.3, 0), dur = Shapes.SeedFly, size = 1 * k, color = LIME, w = 0.6 * k, c1 = hex("FFFFFF"), c2 = LIME, life = 0.26, arc = (from - g).Magnitude * 0.25 + 2 })
		if focus then
			Fx.Cine.punch(2)
		end
		local color, mat = kit.stuff(g)
		local start = Shapes.PodFirst + (#pods - 1) * Shapes.PodStep + Shapes.PodFly + Shapes.Dive
		Snapper.grow(g, k, pods, flatDir((pods[1] and pods[1].a or c + V(0, 0, -1)) - c), start, function(mouth, s, n)
			if not s then
				-- нырнуло головой в землю
				dust(mouth.Position, 10, 1.8 * k, 1)
				Fx.chunks(mouth.Position + V(0, 1, 0), color, LOW and 4 or 12, 42, mat, 1)
				Forms.blow("surge", { color = hex("C9A27A"), edge = CRACK, life = 0.4, at = function(q)
					local r = 5.5 * k * (0.4 + 0.8 * q)
					return CF(ground(c)), V(r, 4 * k * (1 - 0.7 * q), r)
				end })
				Fx.addShake(0.5, mouth.Position)
				Fx.heroSound(heroId, "r1", mouth.Position)
				return
			end
			local p, look = mouth.Position, mouth.LookVector
			Forms.glint(p, 5.5 * k, GOLD, 0.12)
			kit.light(p, AMBER, 20, 5, 0.2)
			-- слюна и огонь из глотки
			for i = 1, LOW and 2 or 5 do
				Forms.fling("orb1", p, look * 26 + rng:NextUnitVector() * 8, 0.7 * k, i % 2 == 0 and GOLD or LIME, { life = 0.3, g = 60, mat = NEON })
			end
			Forms.puff(p + look, look * 10, 2 * k, PALE, { life = 0.35, tr = 0.3 })
			Fx.addShake(0.12, p)
			Fx.heroSound(heroId, "p1", p, rng:NextNumber(0.9, 1.2))
			fire({ from = p, to = ground(s.a) + V(0, 0.3, 0), dur = Shapes.PodFly, size = 0.85 * k, color = GOLD, w = 0.8 * k, c1 = hex("FFFFFF"), c2 = AMBER, life = 0.16, arc = 1.2, onHit = function()
				podHit(s, heroId)
			end })
		end)
		-- семя воткнулось: земля вспучилась и лопнула
		task.delay(Shapes.SeedFly, function()
			Forms.blow("crown", { core = not LOW and hex("D9B07A") or nil, color = hex("A87A48"), edge = CRACK, edgeTr = 0, life = 0.45, at = function(q)
				local r = 4.2 * k * (0.4 + 0.6 * Forms.over(math.min(1, q * 2)))
				return CF(g), V(r, 5 * k * (1 - 0.6 * q), r)
			end })
			Forms.glint(g + V(0, 2, 0), 9 * k, LIME, 0.16)
			cracks(g, 8, 6 * k, 1.8)
			dust(g, 10, 1.6 * k, 0.9)
			Fx.chunks(g + V(0, 0.8, 0), color, LOW and 5 or 14, 44, mat, 1)
			kit.light(g + V(0, 2, 0), LIME, 26, 6, 0.35)
			if focus then
				Fx.Cine.punch(4)
			end
			Fx.addShake(0.55, g)
			Fx.heroSound(heroId, "h1", g, 0.8)
			Fx.heroSound(heroId, "g1", g)
		end)
		-- корни: волна за волной от середины, на концах цветы
		local endT = start + 3 * Shapes.RootStep + Shapes.Bloom + 1
		for _, s in shapes do
			if s.root then
				task.delay(math.max(0, s.t - 0.05), function()
					rootPiece(s.a, s.b, (12.5 - s.q * 2) * k, endT - s.t, s.root + s.q)
					local at = ground(s.b)
					local c2, m2 = kit.stuff(at)
					Fx.chunks(at + V(0, 0.5, 0), c2, LOW and 1 or 3, 34, m2, 0.8)
					if s.root % 2 == 0 and not LOW then
						cracks(at, 1, 2.6 * k, 1.2)
					end
					if s.root == 1 then
						Fx.addShake(0.3 + 0.1 * s.q, at)
					end
				end)
			elseif s.bloom then
				task.delay(math.max(0, s.t - 0.06), function()
					local at = ground(s.a)
					blossom(at, s.r * 1.55, FLOWER[s.bloom % 3 + 1], 1.05, 0, nil, 2.6 * k)
					Forms.glint(at + V(0, 1.4, 0), s.r * 2.6, s.bloom % 2 == 0 and GOLD or LIP, 0.16, 0.06)
					if s.bloom == 1 then
						kit.light(g + V(0, 3, 0), LIP, 34 * k, 5, 0.5)
						Fx.heroSound(heroId, "f1", g)
						if focus then
							Fx.stopUntil = os.clock() + 0.06
							Fx.Cine.punch(-4)
						end
						-- пыльца волной по всему кругу
						Forms.blow("surge", { core = PALE, color = LIP, edge = LEAF2, life = 0.5, wait = 0.06, at = function(q)
							local r = (s.a - c).Magnitude * 1.25 * (0.3 + 0.8 * (1 - (1 - q) ^ 2))
							return CF(g), V(r, 3.4 * k * (1 - 0.7 * q), r)
						end })
						task.delay(0.75, Fx.heroSound, heroId, "z1", g)
						local S = Fx.Sprites
						if S and S.ready({ "bloom_sheet" }) then
							S.emit(g + V(0, 3, 0), 1, "bloom_sheet", { color = LIP, size = 13 * k, from = 0.6, life = 0.45, glow = 0.5 })
						end
					end
				end)
			end
		end
	end

	---------------------------------------------------------------------------
	-- HARBOR BREAKER. Главная картинка: рогатка вдвое выше героя, раскалённое ядро рвёт воздух в туннель, и в конце два взрыва подряд
	local HARBOR = Creature.load("HarborMesh")
	local TIP = V(3.5, 9.35, 0) -- верхушки рогов в осях модели
	function newSling(rig, to, wind, heroId, focus)
		local stand = rig.frames.root
		local k = scaleOf(rig)
		local dir = flatDir(to - stand.Position)
		local eye = stand.Position + V(0, 3 * k, 0)
		local down = math.asin(math.clamp((eye.Y - to.Y) / math.max(1, (to - eye).Magnitude), 0, 1))
		local steep = ss(0.6, 1.4, down)
		-- бьём вниз: рогатка ближе и наклонилась над целью
		local B = ground(stand.Position + dir * (4.8 - 1.4 * steep) * k)
		local room = kit.room(B + V(0, 1, 0), 14 * k)
		local z = k * math.clamp(room / (12 * k), 0.45, 1) * 0.92
		local v = { rig = rig, F = CFrame.lookAt(B, B + dir) * ANG(-0.6 * steep, 0, 0), k = k, z = z, t = 0, wind = wind, heroId = heroId, dir = dir, steep = steep }
		v.body, v.shot = Creature.new(HARBOR, { fork = true, pouch = true }), Creature.new(HARBOR, { shot = true })
		v.bands = {}
		for i = 1, 4 do
			v.bands[i] = Fx.soft(part(Vector3.one, HIDE, AMBER, 0, nil, i <= 2 and SMOOTH or NEON))
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = AMBER, math.min(Fx.LAMP_FAR, 18 * k), 0
		l.Parent = v.shot.parts[1]
		v.light = l
		kit.gather(B + V(0, 5 * k, 0), 7 * k, wind * 0.6, AMBER, PALE, k)
		task.delay(0.28, function()
			-- кулак в землю, и она лопается: рога рвутся наружу
			local color, mat = kit.stuff(B)
			Forms.blow("crown", { core = not LOW and hex("D9B07A") or nil, color = hex("A87A48"), edge = CRACK, edgeTr = 0, life = 0.5, at = function(q)
				local r = 5 * z * (0.4 + 0.6 * Forms.over(math.min(1, q * 2)))
				return CF(B), V(r, 6 * z * (1 - 0.6 * q), r)
			end })
			cracks(B, 6, 5 * k, 1.6)
			dust(B, 12, 1.8 * k, 1)
			Fx.chunks(B + V(0, 1, 0), color, LOW and 5 or 14, 46, mat, 1.1)
			Fx.addShake(0.6, B)
			Fx.heroSound(heroId, "k2", B)
			Fx.heroSound(heroId, "c2", B)
			if focus then
				Fx.Cine.punch(3)
				Fx.Cine.dim(0.5, wind)
			end
		end)
		-- чем сильнее тянет, тем дальше трещит земля
		for i = 1, 3 do
			task.delay(wind * (0.62 + i * 0.1), function()
				if not rig.dead then
					cracks(B, 3, (4 + 2.6 * i) * k, 1.2)
					Fx.addShake(0.12 + 0.08 * i, B)
				end
			end)
		end
		v.drop = Fx.Drop.add({ pos = B, move = function(dy)
			v.F += V(0, dy, 0)
			v.pulled = v.pulled and v.pulled + V(0, dy, 0)
		end })
		table.insert(slings, v)
		return v
	end

	local function placeCore(v, at, r, look, spin, heat)
		Creature.paint(v.shot, "gem", AMBER:Lerp(hex("FFFFFF"), heat))
		local J = { shot = (look and CFrame.lookAt(at, at + look, math.abs(look.Y) > 0.95 and Vector3.xAxis or UP) or CF(at)) * ANG(spin, spin * 0.3, 0) }
		Creature.pose(v.shot, J, function()
			return V(r, r, r)
		end, 0)
	end
	local function dropSling(v)
		v.drop.dead = true
		Creature.drop(v.body)
		Creature.drop(v.shot)
		for _, b in v.bands do
			b:Destroy()
		end
	end

	local function stepSlings(dt)
		for i = #slings, 1, -1 do
			local v = slings[i]
			v.t += dt
			local t, k, z, W = v.t, v.k, v.z, v.wind
			local rel = v.release and t - v.release or -1
			if t > W + 6 or v.rig.dead and rel < 0 or rel > 0.5 and not v.flying then
				table.remove(slings, i)
				dropSling(v)
				continue
			end
			-- рога вырастают с перелётом, после выстрела уходят обратно
			local rise = t > 0.28 and Forms.over(math.clamp((t - 0.28) / 0.26, 0, 1)) or 0
			local sink = rel > 0 and ss(0.1, 0.42, rel) or 0 -- быстро ныряет обратно, чтобы взрыв было видно
			if sink > 0 and not v.sank then
				v.sank = true
				dust(v.F.Position, 10, 1.7 * k, 1)
			end
			local pull = rel < 0 and ss(0.52, W, t) or 0
			local jit = pull > 0 and V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * 0.07 * pull * k or Vector3.zero
			-- тянут назад: рога гнутся к герою, после выстрела хлещут вперёд
			local bend = 0.13 * pull - (rel >= 0 and 0.2 * math.exp(-6 * rel) * math.cos(rel * 24) or 0)
			local F = v.F * CF(0, -13 * z * (1 - rise + sink), 0) * ANG(bend, 0, 0) + jit
			local rest = (F * CF(0, TIP.Y * z, 0)).Position
			v.rest = rest
			local stand = v.rig.frames.root
			local hands = stand and stand.Position + V(0, 2.9 * v.rig.scale, 0) + v.dir * 0.9 * v.rig.scale or rest
			local at
			if rel < 0 then
				at = rest:Lerp(hands, 1 - (1 - pull) ^ 2) + jit * 1.5
				v.pulled = at
			else
				at = rest + ((v.pulled or rest) - rest) * math.exp(-7 * rel) * math.cos(rel * 22)
			end
			local look = (rest - at).Magnitude > 0.3 and (rest - at).Unit or v.dir
			local J = { fork = F, pouch = CFrame.lookAt(at, at + look, UP) }
			Creature.paint(v.body, "gem", AMBER:Lerp(hex("FFFFFF"), pull * 0.7))
			Creature.pose(v.body, J, function(b)
				return b.joint == "fork" and V(z, z * (0.7 + 0.3 * rise), z) or V(k, k, k) * 0.95
			end, rise <= 0 and 1 or 0)
			for n, b in v.bands do
				local tip = (F * CF((n % 2 == 0 and 1 or -1) * TIP.X * z, TIP.Y * z, 0)).Position
				if rise <= 0 then
					b.Transparency = 1
				elseif n <= 2 then
					local thin = (0.5 - 0.14 * pull) * k
					beam(b, tip, at, thin, thin)
					b.Color, b.Transparency = hex("5A2A1E"):Lerp(hex("C8501E"), pull), 0
				else
					-- внутри резины бежит свет
					beam(b, tip, at, 0.62 * k * pull + 0.05, 0.16 * k)
					b.Color, b.Transparency = GOLD:Lerp(hex("FFFFFF"), pull * 0.5), pull > 0.05 and 0 or 1
				end
			end
			if not v.flying and rel < 0 and rise > 0 then
				local grow = 0.25 + 0.75 * ss(0.42, W * 0.9, t)
				placeCore(v, at + look * 0.5 * k, 1.35 * k * grow, look, t * 1.5, pull)
				v.light.Brightness = Fx.lux(7 * pull)
				-- воздух стягивается в ядро
				v.suck = (v.suck or 0) - dt
				if pull > 0.1 and pull < 1 and v.suck <= 0 then
					v.suck = LOW and 0.06 or 0.025
					local o = rng:NextUnitVector() * rng:NextNumber(5, 8) * k
					local h = Forms.take("needle", rng:NextNumber() < 0.5 and GOLD or PALE, NEON, 0)
					Forms.put(h, HIDE, Vector3.one)
					Forms.act(0.2, { h }, function(_, q)
						local p = at + o * (1 - q) ^ 1.3
						Forms.put(h, CFrame.lookAt(p, at - o * 0.01), V(0.16, 0.16, 2.2 * (1 - q) + 0.3) * k)
					end)
				end
			end
		end
	end

	-- ДВОЙНОЙ ВЗРЫВ: сначала ядро вбивается в землю, через миг изнутри рвёт всё вокруг
	local cores = {}
	local function impact(s, k, d, heroId, focus, from)
		local g = ground((kit.reach(from, s.a)))
		-- в упор взрыв меньше на вид: героя должно быть видно
		local r = s.r * math.clamp((g - from).Magnitude / (s.r * 1.6), 0.6, 1)
		local color, mat = kit.stuff(g)
		mark(g, r * 0.95, CRACK, 0.12, 3)
		cracks(g, 8, r * 1.6, 2.2)
		Forms.glint(g + V(0, 2, 0), r * 3, hex("FFFFFF"), 0.16)
		Forms.blow("surge", { core = PALE, color = AMBER, edge = CRACK, edgeTr = 0, life = 0.3, at = function(q)
			local w = r * (0.3 + 0.9 * (1 - (1 - q) ^ 3))
			return CF(g), V(w, 5 * (1 - 0.7 * q), w)
		end })
		Fx.chunks(g + V(0, 1.5, 0), color, LOW and 5 or 14, 56, mat, 1.3)
		kit.light(g + V(0, 3, 0), AMBER, 60, 8, 0.6)
		Fx.addShake(0.9, g)
		if focus then
			Fx.stopUntil = os.clock() + 0.08
			Fx.Cine.impact(0.75)
			glowEdges(0.4)
		end
		Fx.heroSound(heroId, "h2", g)
		task.delay(0.13, function()
			-- второй: огненная корона, столб по линии удара, камни стеной
			local back = V(-d.X, 0, -d.Z) * 0.35 + UP
			local axis = back.Unit
			local base = kit.look(g, axis) * ANG(-math.pi / 2, 0, 0)
			Forms.blow("crown", { core = hex("FFF6D8"), color = GOLD, edge = FLAME, edgeTr = 0, life = 0.7, at = function(q)
				local w = r * (0.4 + 0.95 * Forms.over(math.min(1, q * 1.9)))
				return base * CF(0, -0.6, 0), V(w, r * 1.9 * (0.4 + 0.6 * Forms.over(math.min(1, q * 2.4))) * (1 - 0.45 * q), w)
			end })
			Forms.blow("crown", { color = hex("A87A48"), edge = CRACK, edgeTr = 0, life = 0.85, wait = 0.05, at = function(q)
				local w = r * (0.8 + 0.9 * (1 - (1 - q) ^ 2.4))
				return CF(g) * ANG(0, 0.4, 0), V(w, r * 0.75 * math.sin(math.min(1, q * 1.25 + 0.15) * math.pi) + 0.3, w)
			end })
			Forms.blow("surge", { core = PALE, color = AMBER, edge = hex("6B3A1A"), life = 0.55, at = function(q)
				local w = r * (0.5 + 1.75 * (1 - (1 - q) ^ 2.6))
				return CF(g + V(0, 0.2, 0)), V(w, 6 * (1 - 0.75 * q), w)
			end })
			Fx.Wind.blast({ at = g, r = r * 1.15, high = 1.5, soil = hex("7A5836"), pale = hex("D9B27A"), life = 1.3 })
			for n = 1, LOW and 6 or 14 do
				local a = n * 2.4
				local o = V(math.cos(a), 0, math.sin(a))
				Forms.puff(g + o * r * 0.55 + V(0, 1, 0), o * 26 + V(0, 10, 0), rng:NextNumber(3, 5.5) * k, n % 3 == 0 and hex("6B5A44") or hex("A88B66"), { life = rng:NextNumber(0.7, 1.1), tr = 0.05, up = 5 })
				if n % 2 == 0 then
					Forms.fling("shard" .. n % 3 + 1, g + V(0, 1, 0), o * 34 + V(0, 46, 0), 1.6 * k, n % 4 == 0 and GOLD or FLAME, { mat = NEON, life = 0.8, g = 95, floor = g.Y + 0.2 })
				end
			end
			Fx.chunks(g + V(0, 1.5, 0), color, LOW and 8 or 24, 72, mat, 1.6)
			Fx.chunks(g + V(0, 1.5, 0), STEEL, LOW and 2 or 6, 60, METAL, 0.8)
			kit.light(g + V(0, 5, 0), FLAME, 60, 9, 0.5)
			local S = Fx.Sprites
			if S and S.ready({ "burst", "shock_white" }) then
				S.ground("shock_white", g, { r0 = r * 0.5, r1 = r * 2.3, grow = 0.35, hold = 0.05, fade = 0.3, lift = 0.2, glow = 2 })
			end
			Fx.addShake(1.3, g)
			if focus then
				Fx.stopUntil = os.clock() + 0.07
				Fx.Cine.punch(-9)
			end
			Fx.heroSound(heroId, "x3", g, 0.7)
		end)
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
		local fork = v and v.rest or from + d * 3
		-- выстрел: рогатка щёлкнула, перед ней хлопок воздуха
		kit.light(fork, AMBER, 40, 6, 0.3)
		Forms.glint(from:Lerp(fork, 0.4), 12 * k, hex("FFFFFF"), 0.15)
		local axis = kit.look(from + d * 2, d) * ANG(-math.pi / 2, 0, 0)
		Forms.blow("surge", { core = PALE, color = AMBER, life = 0.28, at = function(q)
			local w = 5.5 * k * (0.3 + 0.9 * (1 - (1 - q) ^ 3))
			return axis, V(w, 5 * k * (1 - 0.6 * q), w)
		end })
		Fx.addShake(0.7, from)
		if focus then
			Fx.stopUntil = os.clock() + 0.05
			Fx.Cine.punch(7)
		end
		-- ТУННЕЛЬ: ядро прошло, и воздух за ним раскрывается рваными кольцами, пыль тянет следом
		local far = (boom.a - from).Magnitude
		local count = math.clamp(math.floor(far / (LOW and 6 or 3.2)), 3, LOW and 5 or 12)
		for n = 0, count - 1 do
			local u = 0.22 + 0.78 * (n + 0.5) / count -- у самого героя колец нет: они закроют взрыв
			local at = from:Lerp(boom.a, u)
			local face = CFrame.lookAt(at, at + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or UP)
			local h = Forms.take("hoop1", n % 3 == 0 and hex("FFFFFF") or n % 3 == 1 and AMBER or PALE, NEON, 0)
			Forms.put(h, HIDE, Vector3.one)
			local big, turn = (2.6 + 1.5 * (n % 2)) * k, rng:NextNumber(0, 6)
			Forms.act(0.3, { h }, function(t, q)
				local r = big * (0.45 + 0.75 * (1 - (1 - q) ^ 3)) * (1 - ss(0.75, 1, q) * 0.2)
				local thin = 1 - ss(0.4, 1, q) * 0.97
				Forms.put(h, face * CF(0, 0, -5 * k * q) * ANG(0, 0, turn + t * 7), V(r, r, 5.5 * k * thin))
			end, boom.t * u)
			if n % 2 == 0 then
				local o = face:VectorToWorldSpace(V(math.cos(n * 2.4), math.sin(n * 2.4), 0))
				Forms.puff(at + o * 2 * k, d * 34 + o * 2, 2.4 * k, n % 2 == 0 and hex("A88B66") or hex("D8C6A0"), { life = 0.7, tr = 0.15, wait = boom.t * u + 0.03, drag = 5 })
			end
		end
		-- ядро: своё, если замаха не было (скилл пришёл издалека)
		local core = v or { k = k, shot = Creature.new(HARBOR, { shot = true }), own = true }
		local nose = { Forms.take("cone1", FLAME, NEON, 0.1), Forms.take("cone2", GOLD, NEON, 0), not LOW and Forms.take("cone2", hex("FFFFFF"), NEON, 0) or nil }
		for _, h in nose do
			Forms.put(h, HIDE, Vector3.one)
		end
		table.insert(cores, { v = core, from = from, to = boom.a, d = d, t = 0, dur = math.max(0.05, boom.t - 0.02), k = k, nose = nose })
		for _, s in shapes do
			if s.line then
				task.delay(s.t, function()
					local c2, m2 = kit.stuff(s.b)
					Fx.chunks(s.b, c2, LOW and 2 or 5, 38, m2, 0.9)
					Fx.addShake(0.25, s.b)
					if s.line % 2 == 1 then
						Fx.heroSound(heroId, "l2", s.b, rng:NextNumber(0.85, 1.1))
					end
				end)
			end
		end
		task.delay(boom.t, impact, boom, k, d, heroId, focus, from)
	end

	local function stepCores(dt)
		for i = #cores, 1, -1 do
			local c = cores[i]
			c.t += dt
			local q = math.min(1, c.t / c.dur)
			local v = c.v
			if q >= 1 then
				table.remove(cores, i)
				for _, h in c.nose do
					Forms.give(h)
				end
				if v.own then
					Creature.drop(v.shot)
				else
					v.flying = false
					v.light.Brightness = 0
					for _, p in v.shot.parts do
						p.Transparency, p.CFrame = 1, HIDE
					end
				end
				continue
			end
			local at = c.from:Lerp(c.to, q)
			placeCore(v, at, 1.35 * c.k, c.d, 0, 0.6)
			-- перед ядром горит воздух: остриё впереди, рваный хвост сзади
			local tip = CFrame.lookAt(at, at + c.d, math.abs(c.d.Y) > 0.95 and Vector3.xAxis or UP) * CF(0, 0, -2.6 * c.k)
			local grow = 0.4 + 0.6 * math.min(1, c.t / 0.06)
			for n, h in c.nose do
				local w = (n == 1 and 6.4 or n == 2 and 5.2 or 3.9) * c.k
				Forms.put(h, tip * CF(0, 0, (n - 1) * 0.3) * ANG(0, 0, c.t * (n == 2 and -26 or 18) + n), V(w, w, (n == 1 and 11 or n == 2 and 14 or 8) * c.k * grow))
			end
			if v.light then
				v.light.Brightness = Fx.lux(8)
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

	-- трасса: светящаяся игла растянута от a до b, гаснет с хвоста
	local function tracer(a, b, w, color, life)
		local h = Forms.take("needle", color, NEON, 0)
		Forms.put(h, HIDE, Vector3.one)
		local dir = (b - a).Magnitude > 0.05 and b - a or V(0, -0.1, 0)
		Forms.act(life, { h }, function(_, k)
			local tail = k ^ 1.4
			Forms.put(h, CFrame.lookAt(a + dir * ((1 + tail) / 2), b + dir * 0.01, math.abs(dir.Unit.Y) > 0.95 and Vector3.xAxis or UP), V(w * (1 - 0.6 * k), w * (1 - 0.6 * k), math.max(0.1, dir.Magnitude * (1 - tail) * 1.05)))
		end)
	end
	-- СЕТЬ: каждый рикошет летит к новому узлу купола над целью и оставляет нить. pull(): последний выстрел стягивает всё в точку
	local function newNet(R, color)
		local net = { at = nil, nodes = {}, lines = {}, t = 0 }
		function net.add(from, color2)
			local n = #net.nodes
			local a = n * 2.39996
			local y = 0.25 + 0.75 * ((n * 0.618) % 1)
			local q = math.sqrt(math.max(0, 1 - y * y))
			local node = V(math.cos(a) * q, y * 0.8, math.sin(a) * q) * R
			table.insert(net.nodes, node)
			table.insert(net.lines, { h = Forms.take("needle", color2, NEON, 0), a = from, b = node, t = 0 })
			-- вторая нить к прошлому узлу: получается сеть, а не ёж
			if n > 0 and (not LOW or n % 2 == 0) then
				table.insert(net.lines, { h = Forms.take("needle", color, NEON, 0), a = net.nodes[n], b = node, t = 0 })
			end
			Forms.put(net.lines[#net.lines].h, HIDE, Vector3.one)
			Forms.put(net.lines[math.max(1, #net.lines - 1)].h, HIDE, Vector3.one)
		end
		Forms.act(6, {}, function(t, _, dt)
			local pull = net.stop and ss(net.stop, net.stop + net.dur, t) or 0
			net.t = t
			if pull >= 1 or t > 5.9 then
				for _, l in net.lines do
					Forms.give(l.h)
				end
				net.lines = {}
				return true
			end
			if not net.at then
				return
			end
			for i, l in net.lines do
				l.t += dt
				local grow = math.min(1, l.t / 0.06)
				local turn = ANG(0, t * 0.5 + pull * pull * 5, 0)
				local s = (1 - pull ^ 2) * (1 + 0.04 * math.sin(t * 9 + i))
				local a, b = net.at + turn * (l.a * s), net.at + turn * (l.b * s)
				local d = b - a
				local w = (0.1 + 0.22 * math.max(0, 1 - l.t * 5) + 0.16 * pull) * (1 + 0.25 * math.sin(t * 24 + i * 1.7))
				Forms.put(l.h, CFrame.lookAt(a + d * 0.5 * grow, b + V(0, 0.001, 0.002)), V(w * 2, w * 2, math.max(0.1, d.Magnitude * grow)))
			end
		end)
		return net
	end

	-- финал: сеть стянулась, из точки распускается огромный цветок
	local function pipBloom(at, from, s, k, heroId, focus)
		local g = ground(at)
		local r = s.r
		local color, mat = kit.stuff(g)
		Forms.glint(g + V(0, 2, 0), r * 4, hex("FFFFFF"), 0.18)
		kit.light(g + V(0, 3, 0), GOLD, 54, 9, 0.6)
		Forms.blow("crown", { core = hex("FFF6D8"), color = GOLD, edge = FLAME, edgeTr = 0, life = 0.42, at = function(q)
			local w = r * (0.4 + 0.85 * Forms.over(math.min(1, q * 1.9)))
			return CF(g), V(w, r * 1.3 * (1 - 0.6 * q), w)
		end })
		Forms.blow("surge", { core = PALE, color = LIP, edge = hex("8A1A54"), life = 0.55, at = function(q)
			local w = r * (0.5 + 2 * (1 - (1 - q) ^ 2.6))
			return CF(g + V(0, 0.15, 0)), V(w, 5 * (1 - 0.75 * q), w)
		end })
		-- два цветка один в другом: розовый снаружи, золотой внутри
		blossom(g, r * 1.75, hex("FF5C9E"), 1.25, 0.03, nil, 2.4 * k) -- на стебле: в яме под ударом его не видно
		blossom(g, r * 1.05, GOLD, 1.1, 0.08, nil, 3.1 * k)
		for n = 1, LOW and 6 or 16 do
			local a = n * 2.4
			local o = V(math.cos(a), 0, math.sin(a))
			Forms.fling("petal1", g + V(0, 1.5, 0) + o * r * 0.5, o * rng:NextNumber(16, 34) + V(0, rng:NextNumber(18, 38), 0), r * rng:NextNumber(0.22, 0.4), FLOWER[n % 3 + 1], { life = rng:NextNumber(0.9, 1.5), g = 40, drag = 1.2, spin = 9 })
			if n % 3 == 0 then
				Forms.puff(g + o * r * 0.6, o * 22 + V(0, 5, 0), 2.6 * k, hex("FFD9B0"), { life = 0.7, tr = 0.2 })
			end
		end
		cracks(g, 8, r * 1.5, 1.8)
		mark(g, r * 0.9, CRACK, 0.2, 2.2)
		ricochet(g + V(0, 0.6, 0), from, LOW and 4 or 12, 2)
		Fx.chunks(g + V(0, 1, 0), color, LOW and 5 or 14, 52, mat, 1.1)
		local S = Fx.Sprites
		if S and S.ready({ "bloom_sheet", "star_white" }) then
			S.emit(g + V(0, r * 0.6, 0), 1, "bloom_sheet", { color = LIP, size = r * 4.2, from = 0.6, life = 0.5, glow = 0.6, z = 1 })
			S.emit(g + V(0, 2, 0), 1, "star_white", { color = GOLD, size = r * 5, from = 0.4, life = 0.18, tilt = 45, glow = 1, z = 2 })
		end
		Fx.addShake(1, g)
		if focus then
			Fx.stopUntil = os.clock() + 0.09
			Fx.Cine.impact(0.6)
			Fx.Cine.punch(-8)
			glowEdges(0.3)
		end
		Fx.heroSound(heroId, "x3", g)
		Fx.heroSound(heroId, "f1", g, 0.8)
	end

	local function pips(shapes, cast, heroId, focus)
		local rig = cast and cast.rig
		local base = shapes[1].a - shapes[1].off
		local k = math.clamp(shapes[1].r / 1.7, 0.8, 2.2)
		local n = #shapes
		local last = shapes[n]
		local blur = {}
		if rig and not rig.dead and rig.pouch then
			table.insert(blur, kit.trail(rig.pouch, V(0, 0.25, 0), V(0, -0.25, 0), AMBER, PALE, 0.08, 0.35))
		end
		local ret = cast and cast.ret
		if ret then
			ret.stop = ret.t + last.t + 0.1
		end
		if focus then
			Fx.Cine.dim(0.5, last.t)
		end
		local net = newNet(6.2 * k, LIP)
		net.stop, net.dur = last.go - 0.03, math.max(0.08, last.t - last.go + 0.03)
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
				local d1 = (to - from).Magnitude > 0.1 and (to - from).Unit or V(0, -1, 0)
				local hot = i / n -- чем дальше, тем ярче и толще поток
				if s.last then
					Forms.glint(function() return pouchOf(rig) or from end, 11 * k, GOLD, 0.2)
					kit.light(from, GOLD, 24, 5, 0.3)
					for q = 1, LOW and 1 or 3 do
						local h = Forms.take("hoop1", q == 2 and GOLD or PALE, NEON, 0)
						Forms.put(h, HIDE, Vector3.one)
						Forms.act(0.3, { h }, function(_, u)
							local r = (1 + (1.2 + q * 0.5) * (1 - (1 - u) ^ 2)) * k
							Forms.put(h, CFrame.lookAt(from + d1 * (q * 2.4 + 3 * u), from + d1 * 40) * ANG(0, 0, q), V(r, r, 4 * k * (1 - u)))
						end, q * 0.02)
					end
					Fx.heroSound(heroId, "s2", from, 1.4)
					tracer(from, to, 1.6 * k, GOLD, dur + 0.2)
					fire({ from = from, to = to, dur = dur, size = 1.5 * k, color = PALE, w = 1.1 * k, c1 = hex("FFFFFF"), c2 = LIP, life = 0.3, onHit = function(at)
						pipBloom(at, from, s, k, heroId, focus)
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
				if not LOW or i % 2 == 1 then
					Forms.glint(function() return pouchOf(rig) or from end, (2.2 + 2 * hot) * k, i % 3 == 0 and GOLD or PALE, 0.07)
				end
				if i % 2 == 1 then
					Fx.heroSound(heroId, "p3", from, 1.7 + 0.5 * i / n)
				end
				-- поток: белая жила и толстый янтарный шлейф, следующая трасса ложится раньше, чем гаснет прошлая
				tracer(from, to, (0.42 + 0.34 * hot) * k, i % 3 == 0 and hex("FFFFFF") or i % 3 == 1 and GOLD or AMBER, 0.14 + 0.08 * hot)
				fire({ from = from, to = to, dur = dur, size = 0.55 * k, color = hex("FFF6D8"), w = 0.4 * k, c1 = hex("FFFFFF"), c2 = AMBER, life = 0.14, onHit = function(at)
					local g = ground(at)
					net.at = net.at and net.at:Lerp(ground(aim), 0.4) or ground(aim)
					net.add(at - net.at, i % 3 == 0 and hex("FFFFFF") or i % 3 == 1 and LIP or AMBER)
					Forms.glint(at + V(0, 0.4, 0), s.r * (1.3 + 0.7 * hot), i % 2 == 0 and FLAME or GOLD, 0.09)
					if i % 3 == 0 then
						Forms.blow("surge", { color = AMBER, life = 0.2, at = function(q)
							local w = s.r * (0.3 + 0.8 * q)
							return CF(g) * ANG(0, i, 0), V(w, 2 * (1 - 0.7 * q), w)
						end })
						Fx.heroSound(heroId, "h3", at, rng:NextNumber(1.1, 1.5))
						Fx.addShake(0.1 + 0.12 * hot, at)
					end
					if not LOW or i % 2 == 0 then
						local c2, m2 = kit.stuff(g)
						Fx.chunks(g + V(0, 0.5, 0), c2, LOW and 1 or 2, 26, m2, 0.5)
						ricochet(at + V(0, 0.2, 0), from, 1, 1)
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
		Snapper.step(dt)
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
