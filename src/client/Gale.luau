-- ТРИ МЕЧА TAZO. Здесь общие приёмы всех четырёх скиллов (таблица T) и рывок с крестом:
-- Crossfang Rush (fang): рывок сквозь цель, за ним остаются силуэты. Он уже стоит спиной, мир потемнел, поперёк экрана три волоска света. Щелчок, и раскрывается крест выше домов, земля лопается крестом.
-- В шахте крест ложится на дно, и порезы бегут вверх по стенам.
-- Каждый удар идёт ступенями: копит силу (глыбы поднимаются, темнеет), тишина, удар, потом земля отвечает. Разломы, плиты, тучи и волна блоков в Havoc.
-- Падающая звезда в Comet, смерч с драконом в Wyrm, дух с шестью руками в Ninefold. Формы из FxFangMesh, позы в Dances, время ударов в SkillShapes.
return function(Fx, part, tween, Blade)
	local Gale = {}
	local kit, Forms, Cine, Light = Blade.kit, Fx.Forms, Fx.Cine, Fx.Light
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Shapes = require(Shared.SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local WHITE, INK, DUST, SAND, HOT = hex("FFFFFF"), hex("0B1210"), hex("D9C6A0"), hex("A88F66"), hex("FFB04A")
	-- у каждого скилла свои цвета: рывок ледяной, вихрь синий с красной ниткой чёрного меча. Неон светлеет сам, поэтому цвета густые
	local ICE, DEEP = hex("38C8F0"), hex("0C3A5C")
	local BLUE, NAVY, RED = hex("4F86FF"), hex("142A6B"), hex("FF2B48")
	local LOW = kit.QUALITY < 1
	local HIDE = CF(0, 1e4, 0)
	local UP, PI, TAU, ss = Vector3.yAxis, math.pi, math.pi * 2, Forms.ss

	local pools = {}
	local function take(key)
		local list = pools[key]
		return list and table.remove(list) or part(Vector3.one, HIDE, DUST, 1, nil, SMOOTH)
	end
	local function melt(key, q, t, props)
		props = props or {}
		props.Transparency = 1
		tween(q, t, props)
		task.delay(t + 0.03, function()
			q.Transparency, q.CFrame = 1, HIDE
			pools[key] = pools[key] or {}
			if #pools[key] < 160 then
				table.insert(pools[key], q)
			else
				q:Destroy()
			end
		end)
	end
	local function flat(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	local function hold(h)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	-- событие по часам кадров: в стоп-кадре ждёт вместе со всеми
	local function when(t, fn)
		Forms.act(t + 1, {}, function(now)
			if now >= t then
				fn()
				return true
			end
		end)
	end
	-- середина тела героя: вокруг неё же он крутит сальто
	local function heart(rig)
		local root = not rig.dead and rig.frames.root
		return root and (root * CF(0, 2 * rig.scale, 0)).Position or nil
	end

	---------------------------------------------------------------------------
	-- БЛОКИ РАСКАЛЫВАЮТСЯ ПО ЛИНИИ РЕЗА: сначала светящаяся линия, а когда сервер сломал блок, две половины разъезжаются.
	-- zone: фигуры удара, planes: плоскости разрезов { p: точка, n: нормаль }, from и d: откуда и куда бежит, len за fly секунд
	local cuts = {}
	local function cutBlocks(zone, planes, from, d, len, tone, fly)
		local plots, out = workspace:FindFirstChild("Plots"), {}
		for _, plot in plots and plots:GetChildren() or {} do
			local folder = plot:FindFirstChild("Blocks")
			for _, q in folder and folder:GetChildren() or {} do
				if q:IsA("BasePart") and Shapes.hits(zone, q.CFrame.Position, 1, false) then
					table.insert(out, { q = q, along = (q.CFrame.Position - from):Dot(d) })
				end
			end
		end
		table.sort(out, function(x, y)
			return x.along < y.along
		end)
		for i = 1, math.min(#out, LOW and 8 or 24) do
			local q = out[i].q
			when(math.clamp(out[i].along / len, 0, 1) * fly, function()
				local cam = workspace.CurrentCamera
				if not q.Parent or cam and (q.CFrame.Position - cam.CFrame.Position).Magnitude < 9 then
					return -- блок у самой камеры: белый срез закрыл бы пол-экрана
				end
				-- ближайший к блоку разрез и ось, поперёк которой он делит блок
				local best, off, e
				for _, s in planes do
					local n = q.CFrame:VectorToObjectSpace(s.n)
					local axis = math.abs(n.X) > math.max(math.abs(n.Y), math.abs(n.Z)) and Vector3.xAxis or math.abs(n.Y) > math.abs(n.Z) and Vector3.yAxis or Vector3.zAxis
					local y = q.CFrame:PointToObjectSpace(s.p):Dot(n) / n:Dot(axis)
					if not best or math.abs(y) < best then
						best, off, e = math.abs(y), y, axis
					end
				end
				local half = q.Size:Dot(e) / 2
				off = math.clamp(off, 0.35 - half, half - 0.35)
				local glow = take("solid")
				glow.Color, glow.Material, glow.Transparency = WHITE, NEON, 0
				glow.Size, glow.CFrame = q.Size + Vector3.one * 0.08 - e * (q.Size:Dot(e) - 0.02), q.CFrame * CF(e * off)
				tween(glow, 0.2, { Color = tone })
				table.insert(cuts, { q = q, cf = q.CFrame, size = q.Size, off = off, e = e, color = q.Color, mat = q.Material, glow = glow, t = 0, d = d })
			end)
		end
	end
	local function split(cut)
		local half = cut.size:Dot(cut.e) / 2
		for _, side in { -1, 1 } do
			local h, tall = take("solid"), half - side * cut.off
			h.Color, h.Material, h.Transparency = cut.color, cut.mat, 0
			h.Size, h.CFrame = cut.size - cut.e * (cut.size:Dot(cut.e) - math.max(0.1, tall - 0.05)), cut.cf * CF(cut.e * (cut.off + side * tall / 2))
			local away = (cut.cf:VectorToWorldSpace(cut.e) * side * 1.5 + cut.d * 1.1) * rng:NextNumber(0.7, 1.2)
			tween(h, 0.42, { CFrame = (h.CFrame + away) * ANG(rng:NextNumber(-0.25, 0.25), rng:NextNumber(-0.2, 0.2), rng:NextNumber(-0.25, 0.25)) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
			task.delay(0.2, melt, "solid", h, 0.26)
		end
		if not LOW or rng:NextNumber() < 0.5 then
			Fx.chunks((cut.cf * CF(cut.e * cut.off)).Position, cut.color, 2, 22, cut.mat, 0.35)
		end
	end
	local function stepCuts(dt)
		for i = #cuts, 1, -1 do
			local cut = cuts[i]
			cut.t += dt
			local broke = cut.q.Parent == nil and cut.t >= 0.06
			if broke then
				split(cut)
			end
			if broke or cut.t > 0.8 then
				melt("solid", cut.glow, broke and 0.2 or 0.6)
				table.remove(cuts, i)
			end
		end
	end

	-- бьёт себе под ноги: щели и крест не лежат на дне ямы, а стоят наклонно, лицом к камере
	local function facing(d)
		local cam = workspace.CurrentCamera
		return cam and (flat(cam.CFrame.LookVector) * 0.8 - UP * 0.6).Unit or d
	end
	-- на сколько герой уже провалился в яму. Щели уходят за ним, но держатся на keep выше
	local function sinker(rig, keep)
		local function here() -- home: место на земле, даже когда само тело мелькает вокруг цели
			return rig and not rig.dead and rig.frames.home and (rig.frames.home * CF(0, 2 * rig.scale, 0)).Position or nil
		end
		local y0 = here()
		return function()
			local now = y0 and here()
			return now and math.clamp(now.Y - y0.Y + keep, -14, 0) or 0
		end
	end

	---------------------------------------------------------------------------
	-- МАЗОК КИСТЬЮ: разрез в три слоя, тёмный край, цвет, белая жила. Проносится за draw секунд, потом хвост догоняет голову.
	-- mid: середина, along: вдоль разреза, n: к кому повёрнут плашмя. half: половина длины, wide: половина высоты.
	-- o: color, dark, draw, life, v (1|2 рисунок), open (висит тонкой щелью и раскрывается на этой секунде), sink() (опускается вместе с ямой), fly (на сколько стадов улетит, вектор: раскрылась и понеслась вперёд, растёт на grow), rig
	local function brush(mid, along, n, half, wide, o)
		local v = o.v or rng:NextInteger(1, 2)
		local draw, open, life = o.draw or 0.05, o.open, o.life or 0.42
		local z = -along.Unit
		local x = (n - z * n:Dot(z)).Unit
		local cf = CFrame.fromMatrix(mid, x, z:Cross(x), z)
		local list = { hold(Forms.take("brush" .. v, o.color, NEON, 0)), hold(Forms.take("brushcore" .. v, o.core or WHITE, NEON, 0)), not (LOW and o.small) and hold(Forms.take("brush" .. v, o.dark, SMOOTH, 0)) or nil }
		local shut = (open or 0) + life
		Forms.act(shut, list, function(t)
			if o.rig and o.rig.dead then
				return true
			end
			local head = ss(0, draw, t)
			local u = open and t - open or t - draw * 0.5
			-- пока ждёт, тонкая и дрожит. Раскрылась рывком и сразу сходится
			local fat = open and u < 0 and (o.thin or 0.1) * (1 + 0.25 * math.sin(t * 61 + half)) or Forms.over(ss(0, 0.07, u)) * (1 - ss(life * 0.3, life, u)) + 0.02
			local tail = ss(life * 0.35, life, u) * 0.75
			local L = half * 2 * math.max(0.02, head - tail) * (1 + 0.12 * ss(0, life, u))
			local at = cf * CF(0, 0, half * (1 - 2 * tail)) + V(0, o.sink and o.sink() or 0, 0)
			if o.fly then
				local far = math.clamp(u / life, 0, 1) ^ 0.8
				at += o.fly * far
				L *= 1 + (o.grow or 0) * far
			end
			local thick = 0.35 + 0.5 * fat
			Forms.put(list[1], at, V(thick, wide * fat, L))
			Forms.put(list[2], at * CF(0.12 + thick * 0.25, 0, -L * 0.03), V(thick, wide * fat * 0.8 + 0.05, L * 0.94))
			if list[3] then
				Forms.put(list[3], at * CF(-0.16, 0, L * 0.02), V(thick, wide * fat * 1.32 + 0.1, L * 1.05))
			end
		end, o.wait)
	end
	-- СИЛУЭТ героя: на миг остаётся там, где он был. Так видно путь рывка
	local function ghost(rig, color, life, tr)
		local list = {}
		-- у своего скина это части персонажа, у модели гладкие бруски по телу: её сетки раскрашены и светлыми не станут
		for _, p in rig:body() do
			if #list >= 20 then
				break
			else
				local q
				if typeof(p) == "table" then
					q = part(p.Size, p.CFrame, color, tr, nil, NEON)
				else
					q = p:Clone()
					q:ClearAllChildren()
					q.Color, q.Material, q.Transparency = color, NEON, tr
					q.Anchored, q.CanCollide, q.CanQuery, q.CastShadow, q.LocalTransparencyModifier = true, false, false, false, 0
					q.Parent = Fx.folder
				end
				table.insert(list, q)
			end
		end
		Forms.act(life, {}, function(_, u)
			for _, q in list do
				q.Transparency = tr + (1 - tr) * u
			end
		end)
		task.delay(life + 0.4, function()
			for _, q in list do
				q:Destroy()
			end
		end)
	end
	-- пыль и камешки из-под удара, цвет земли этого места
	local function debris(p, d, n, speed, big)
		big = big or 1
		local g = kit.ground(p + UP * 2, 16)
		if not g then
			return
		end
		local color, mat = kit.stuff(g)
		for i = 1, LOW and math.ceil(n * 0.45) or n do
			local a = i * 2.4
			local out = V(math.cos(a), 0, math.sin(a))
			Forms.fling("cobble" .. i % 3 + 1, g + out * rng:NextNumber(0.4, 2.4) + UP * 0.3, (out * 0.7 + flat(d) * 0.5) * speed * rng:NextNumber(0.4, 1) + UP * speed * rng:NextNumber(0.6, 1.3), rng:NextNumber(0.3, 0.95) * big, color:Lerp(WHITE, rng:NextNumber(0, 0.18)), { mat = mat, floor = g.Y })
		end
		for i = 1, LOW and 2 or math.ceil(n / 3) do
			local a = i * 2.1
			Forms.wisp(g + V(math.cos(a), 0.4, math.sin(a)) * 1.6, V(math.cos(a), 0.35, math.sin(a)) * speed * 0.35, rng:NextNumber(1.6, 2.8) * big, i % 2 == 0 and SAND or DUST, { life = rng:NextNumber(0.45, 0.75), up = 1.2 })
		end
		return g
	end
	-- иглы света от точки во все стороны плоскости (a, b)
	local function spray(p, a, b, n, speed, colors, o)
		o = o or {}
		for i = 1, LOW and math.ceil(n * 0.4) or n do
			local q = i / n * TAU * (LOW and 2.5 or 1) + rng:NextNumber(-0.2, 0.2)
			local v = (a * math.cos(q) + b * math.sin(q) + (o.push or Vector3.zero)).Unit
			Forms.fling("needle", p + v * (o.from or 1.4), v * speed * rng:NextNumber(0.55, 1.1), V(0.22, 0.22, rng:NextNumber(2.4, 5.4) * (o.long or 1)), colors[i % #colors + 1], { mat = NEON, g = 0, drag = 4.5, cf = kit.look(p, v), spin = 0.001, life = rng:NextNumber(0.24, 0.42) })
		end
	end
	-- удар дошёл: стоп-кадр и рывок обзора, только у того, кто бил
	local function stop(focus, sec, deg)
		if focus then
			task.delay(0.04, function()
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + sec)
				Cine.punch(deg)
			end)
		end
	end
	-- большой скилл самого игрока: камеру отводим только ему, а не тому, в кого бьёт босс
	local function mine(c)
		return c ~= nil and c.focus and c.rig.scale < 2
	end
	-- отъезд камеры на sec секунд. Герой погиб: возвращается раньше
	local function away(c, dist, sec, up)
		if mine(c) then
			Cine.pull(dist, sec, up)
			Forms.act(sec, nil, function()
				if c.rig.dead then
					Cine.back()
					return true
				end
			end)
		end
	end
	local T = { mine = mine, away = away, take = take, melt = melt, hold = hold, when = when, flat = flat, heart = heart, cutBlocks = cutBlocks, facing = facing, sinker = sinker, brush = brush, ghost = ghost, debris = debris, spray = spray, stop = stop, LOW = LOW, HIDE = HIDE }
	local Havoc = require(script.Parent.Havoc)(Fx, kit, T)
	T.Havoc = Havoc

	---------------------------------------------------------------------------
	-- CROSSFANG RUSH
	local swings = {}
	local function fangWind(c)
		local rig, w = c.rig, c.windT
		local feet = c.stand.Position
		local function cross()
			return rig.frames.torso and (rig.frames.torso * CF(0, 0.55 * rig.scale, -2.1 * rig.scale)).Position or feet
		end
		local function live()
			return not rig.dead and rig.dancing == c.dance
		end
		if c.focus then
			Cine.night(c.d.Y < -0.7 and 0.82 or 0.88, w + Shapes.FangOpen + 0.55, hex("04102C"), 1.8)
		end
		if c.d.Y > -0.7 then -- в шахте камере отъезжать некуда: герой ушёл бы за ступеньку блока
			away(c, 11, w + Shapes.FangOpen + 0.75, 8)
		end
		-- ВЕТЕР стягивается в скрещённые клинки: живые ленты идут по земле, закручиваются и ныряют в крест
		Fx.Wind.stream({
			at = function()
				return cross() or feet
			end, unit = 13 * rig.scale, n = 34, life = w + 0.05, fly = 0.36, long = 0.5, wide = 0.2 * rig.scale, color = hex("A9DCEC"), lit = true, tr = 0.15, loop = true, live = live,
			path = function(u, b)
				local mid = cross()
				local r = (0.5 + (9 + 4 * b.q) * (1 - u) ^ 1.5) * rig.scale
				local q = b.a + 2.6 * u ^ 1.4
				return mid + V(math.cos(q) * r, (-2.4 + 3.4 * b.q) * (1 - u) ^ 1.2 * rig.scale, math.sin(q) * r)
			end,
		})
		when(w * 0.34, function()
			local g = live() and kit.ground(feet, 12)
			if g then
				if c.d.Y > -0.7 then -- вниз: он сейчас улетит в яму, и чёрный цветок останется перед самой камерой
					Forms.cracks(g, 7, 7, 1.1, INK, ICE)
				end
				Light.ripple(CF(g + UP * 0.4), 9, 1, 0.4, ICE, w * 0.5, { bright = 1.4 })
			end
		end)
		-- живой свет едет с ним: ночью героя видно
		if Fx.Swell then
			Fx.Swell.lamp(w + Shapes.FangOpen + 0.7, 22, hex("DCE8FF"), function(t)
				local p = not rig.dead and heart(rig)
				local cam = workspace.CurrentCamera
				if not p or not cam then
					return nil
				end
				return p + (cam.CFrame.Position - p).Unit * 5 + UP * 2, 1.9 * ss(0, w * 0.5, t) * (1 - ss(w + Shapes.FangOpen + 0.4, w + Shapes.FangOpen + 0.7, t))
			end)
		end
		-- воздух втягивает в скрещение клинков
		for i = 1, LOW and 7 or 20 do
			local h, late = Light.line("solid", { bright = 1.4 }), w * 0.12 + i * (LOW and 0.03 or 0.014)
			local dir = (rng:NextUnitVector() + V(0, 0.3, 0)).Unit
			local far = rng:NextNumber(7, 17) * rig.scale
			Forms.act(0.24, { h }, function(_, k)
				if not live() then
					return true
				end
				local p, q = cross(), 1 - k * k
				Light.put(h, p + dir * far * q, p + dir * far * math.max(0, q - 0.4), 0.02, 0.22, i % 3 == 0 and WHITE or ICE, 0.7, 0.1)
			end, late)
		end
		local ring = Light.hoop("solid", { bright = 1.6 })
		Forms.act(w - 0.06, { ring }, function(_, k)
			if not live() then
				return true
			end
			local cam = workspace.CurrentCamera
			local p = cross()
			Light.putHoop(ring, CFrame.lookAt(p, cam and cam.CFrame.Position or p + UP) * ANG(PI / 2, 0, 0), 0.4 + 8 * (1 - k) ^ 2, 0.06 + 0.16 * k, ICE, 0.75 - 0.6 * k)
		end)
		when(w - 0.2, function()
			if live() then
				Forms.glint(cross, 7.5 * rig.scale, WHITE, 0.24)
				Light.flare(cross, 10 * rig.scale, ICE, 0.24, { long = 2 })
				kit.light(cross(), ICE, 30, 3, 0.3)
			end
		end)
	end
	local function fang(shapes, c, heroId, focus)
		local line, x = shapes[1], shapes[2]
		local rig, d = c and c.rig, line.d
		local steep = d.Y < -0.7
		local a, len = line.a, (line.b - line.a).Magnitude
		local go, open = Shapes.FangDash, x.t
		local side = d:Cross(math.abs(d.Y) > 0.95 and Vector3.xAxis or UP).Unit
		local up = side:Cross(d).Unit
		local g0 = kit.ground(a + UP * 3, 14)
		-- СРЫВ: щелчок света за спиной, кольца воздуха летят впереди героя, а не у камеры. Камней и пыли на пути нет: рывок чистый, как росчерк
		Light.flare(a, 9, ICE, 0.16, { long = 2.2 })
		for i = 1, LOW and 1 or 3 do
			Light.ripple(CFrame.lookAt(a + d * len * (0.25 + i * 0.25), a + d * 99) * ANG(PI / 2, 0, 0), 0.6, 7.5 - 1.2 * i, 0.5, i % 2 == 0 and WHITE or ICE, 0.24, { bright = 1.6, wait = go * (0.25 + i * 0.25) })
		end
		Fx.addShake(0.25, a)
		cutBlocks({ line }, steep and { { p = a, n = up }, { p = a, n = side } } or { { p = a, n = side } } --[[ поперёк верха не режем: блок сломался бы, а белый лист среза остался лежать на земле ]], a, d, len, ICE, go)
		-- три клинка пишут путь: белый, ледяной и тонкий красный от чёрного меча
		for i, one in { { 0, 0, 2.6, ICE, 0.44 }, { 2.1, 1.1, 1, WHITE, 0.32 }, { -2.1, -0.8, 1, RED, 0.38 } } do
			local h, g = Light.line("solid", { bright = 1.5 }), not LOW and Light.line("glow", { bright = 1.2 }) or nil
			local off = side * one[1] + up * one[2]
			Forms.act(one[5], { h, g }, function(t)
				local head, tail = ss(0, go, t), ss(go * 0.7, one[5], t) ^ 1.5
				local p, q = a + off + d * len * tail, a + off * 0.4 + d * len * head
				local w = one[3] * (1 - ss(go, one[5], t))
				Light.put(h, p, q, 0.02, w * 0.4, i == 1 and WHITE or one[4], 0.5, 0)
				if g then
					Light.put(g, p, q, w * 0.4, w * 2.2, one[4], 0.7, 0.3)
				end
			end)
		end
		for _ = 1, LOW and 6 or 20 do
			local off = side * rng:NextNumber(-6, 6) + up * rng:NextNumber(-3, 5)
			local at, l = rng:NextNumber(-0.2, 0.6), rng:NextNumber(0.25, 0.6)
			local h = Light.line("solid", { bright = 1.3 })
			Forms.act(0.28, { h }, function(_, k)
				Light.put(h, a + off + d * len * (at + l * k * 1.6), a + off + d * len * (at + l * (0.4 + k)), 0.01, 0.2 * (1 - k), k < 0.4 and WHITE or ICE, 0.7, 0.15)
			end, math.max(0, at) * go)
		end
		if rig then
			for i, u in (steep and { 0.1 }) or LOW and { 0.5 } or { 0.1, 0.5, 0.85 } do -- в шахте силуэты закрыли бы самого героя
				when(go * u, function()
					if not rig.dead then
						ghost(rig, i % 2 == 0 and ICE or hex("1E8FC8"), 0.36 + 0.06 * i, 0.4)
					end
				end)
			end
		end

		-- КРЕСТ у цели: сначала три волоска света через весь экран, на щелчке раскрываются
		local view = steep and facing(d) or flat(d)
		local vs = view:Cross(UP).Unit
		local vu = vs:Cross(view).Unit
		local p = x.a
		local g = kit.ground(p + UP * 5, 24)
		local k = x.r / 7.6
		local gp = g or p
		if steep then
			p = (g and V(p.X, math.max(p.Y, g.Y + 1.2), p.Z) or p) + UP * 1.6
			k *= 0.6 -- в шахте камера висит у самой головы, большой крест ушёл бы за экран
		else
			-- середина креста высоко: нижние концы упираются в землю, и там она лопается
			local high = math.min(9 * k, kit.room(p, 26) * 0.5 + 0.5)
			k *= math.clamp(high / (9 * k), 0.45, 1)
			p = g and V(p.X, math.max(p.Y, g.Y + high), p.Z) or p
		end
		-- крест горит ЗА героем, если смотреть со спины: на его фоне виден силуэт
		p += (a + d * len - x.a) + view * (steep and 3 or 4)
		local sink = steep and sinker(rig, 2.5) or nil
		-- вдоль, половина длины, половина высоты, цвет, край
		-- два ледяных разреза и третий, тонкий и красный: у него три меча
		local lines = { { (vu + vs * 0.95).Unit, 27, 4.6, ICE, DEEP }, { (vu - vs * 0.95).Unit, 27, 4.6, ICE, DEEP }, { vs, 34, 1.7, RED, DEEP } }
		for i, l in lines do
			local wait = go * 0.9 + (i - 1) * 0.05
			local along = i == 2 and -l[1] or l[1]
			brush(p - view * 0.2 * i, along, -view, l[2] * k, l[3] * k * (steep and 0.75 or 1), { color = l[4], dark = l[5], v = i == 3 and 2 or 1, open = open - wait + (i == 3 and 0.03 or 0), life = 0.62, wait = wait, sink = sink, draw = 0.09, thin = 0.035 })
			-- тот же разрез волоском через всё небо: крест больше экрана. На щелчке вспыхивает и гаснет
			local hair = Light.line("solid", { bright = 1.7 })
			Forms.act(open - wait + 0.42, { hair }, function(t)
				local far = (steep and 34 or 130) * ss(0, 0.1, t)
				local u = t - (open - wait)
				local at = p + view * 1.5 + UP * (sink and sink() or 0)
				Light.put(hair, at - along * far, at + along * far, 0.16 + (u > 0 and 1.3 * (1 - ss(0, 0.42, u)) or 0), nil, u > 0 and WHITE or l[4], 1, u > 0 and ss(0.1, 0.42, u) or 0.25)
			end, wait)
		end
		-- ВТОРОЙ КРЕСТ срывается с первого и летит дальше, рассекая всё на пути
		local far = steep and 16 or 46
		local wall = kit.cast(p + view, view * far)
		far = wall and math.max(8, (wall.Position - p).Magnitude - 2) or far
		for i = 1, 2 do
			brush(p + view * 2, i == 2 and -lines[i][1] or lines[i][1], -view, 17 * k, 3 * k, { color = i == 1 and hex("2C8CFF") or ICE, dark = INK, v = i, life = 0.62, wait = open + 0.2, sink = sink, draw = 0.04, fly = view * far, grow = 0.9 })
		end
		when(open - 0.05, function()
			local planes = {}
			for i, l in lines do
				planes[i] = { p = p, n = l[1]:Cross(view).Unit }
			end
			cutBlocks({ x }, planes, p, view, 1, ICE, 0)
		end)
		if focus then
			Fx.sync(open)
		end
		when(open, function()
			local face = CFrame.lookAt(p, p + view) * ANG(PI / 2, 0, 0)
			Forms.glint(p - view, 13 * k, WHITE, 0.2)
			Light.flare(p, 26 * k, ICE, 0.3, { long = 3 })
			Light.ripple(face, 2, steep and 7.5 or 30 * k, 1, WHITE, 0.4, { bright = 1.8 })
			kit.light(p, ICE, 60, 8, 0.6)
			-- из каждого разреза брызжут иглы поперёк него
			for i, l in lines do
				local out = l[1]:Cross(view).Unit
				for q = 1, LOW and 3 or 8 do
					local from = p + l[1] * rng:NextNumber(-0.85, 0.85) * l[2] * k
					local v = (out * (q % 2 * 2 - 1) + l[1] * rng:NextNumber(-0.35, 0.35) - view * rng:NextNumber(0, 0.35)).Unit
					Forms.fling("needle", from, v * rng:NextNumber(46, 96), V(0.34, 0.34, rng:NextNumber(4, 9)) * math.max(0.6, k), (q + i) % 3 == 0 and WHITE or ICE, { mat = NEON, g = 0, drag = 4.5, cf = kit.look(from, v), spin = 0.001, life = rng:NextNumber(0.28, 0.55) })
				end
			end
			-- ЗЕМЛЯ РАЗРЕЗАНА: крест светится и на ней. Ни плит, ни вала пыли: порез ровный, края чистые
			local base = kit.ground(V(p.X, gp.Y + 3, p.Z), 26) or gp
			if not steep then
				debris(base, view, 7, 26, 0.9)
				for i = 0, 3 do
					local dir = (vs * (i % 2 * 2 - 1) + view * (i < 2 and 0.9 or -0.5)).Unit
					Havoc.gash(base + dir * 2, dir, (i < 2 and 34 or 15) * k, 1.7 * k, { glow = ICE, fly = 0.13, life = 1.6, tall = 0 })
				end
				Havoc.wave(base, 6, 5.4 * k, 66, rig)
				Light.ripple(CF(base + UP * 0.8), 2, 30 * k, 1.1, ICE, 0.45, { bright = 1.5 })
				-- второй крест долетел: вспышка вдали
				when(0.66, function()
					Light.flare(p + view * far, 16, WHITE, 0.26, { long = 2.4 })
					Light.ripple(CFrame.lookAt(p + view * far, p) * ANG(PI / 2, 0, 0), 2, 17, 0.9, ICE, 0.34, { bright = 1.6 })
				end)
			else
				-- в шахте крест ложится на дно, а порезы бегут от него вверх по стенам
				for i = 1, 2 do
					local dir = (vs * (i * 2 - 3) + view * 0.95).Unit
					brush(base + UP * (0.5 + 0.12 * i), dir, UP, 17, 2.3, { color = ICE, dark = DEEP, v = i, life = 0.75, draw = 0.05, small = LOW })
					for s = -1, 1, 2 do
						if (dir * s):Dot(view) < 0 then
							continue -- к камере порез не бежит: белый лист закрыл бы экран
						end
						local h, g1 = Light.line("solid", { bright = 1.8 }), not LOW and Light.line("glow", { bright = 1.2 }) or nil
						local foot, wall1
						Forms.act(0.7, { h, g1 }, function(t)
							if not foot then
								local low0 = base + UP * (2.5 + (sink and sink() or 0))
								wall1 = kit.cast(low0, dir * s * 26)
								foot = wall1 and wall1.Position - dir * s * 0.25 or low0 + dir * s * 17
							end
							local tall, w = 26 * ss(0, 0.16, t) ^ 0.7, 1.5 * (1 - ss(0.12, 0.7, t))
							local low1 = foot - UP * 4
							Light.put(h, low1, low1 + UP * tall, w, 0.05, t < 0.14 and WHITE or ICE, 0, 0.3)
							if g1 then
								Light.put(g1, low1, low1 + UP * tall, w * 4, w, ICE, 0.35, 0.8)
							end
						end, 0.16)
					end
				end
				Forms.cracks(base, 8, 11, 1.2, INK, ICE)
				if not Havoc.rim(base, 6.5, ICE, { tint = hex("BFE6F5"), tall = 2.4 }) then
					Light.ripple(CF(base + UP * 0.8), 1, 17, 1, ICE, 0.4, { bright = 1.5 })
				end
			end
			Fx.addShake(0.7, p)
			Fx.heroSound(heroId, "h1", p)
			stop(focus, 0.09, 9)
		end)
		-- крест остыл: ледяная пыль осыпается с него ещё полсекунды
		for i = 1, LOW and 3 or 8 do
			when(open + 0.2 + i * 0.04, function()
				local l = lines[i % 2 + 1]
				local from = p + l[1] * rng:NextNumber(-0.8, 0.8) * l[2] * k
				Forms.fling("shard" .. i % 3 + 1, from, V(rng:NextNumber(-3, 3), rng:NextNumber(0, 5), rng:NextNumber(-3, 3)), rng:NextNumber(0.4, 1) * math.max(0.6, k), i % 3 == 0 and WHITE or ICE, { mat = NEON, g = 26, life = rng:NextNumber(0.5, 0.9) })
			end)
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ и УДАР: дальние скиллы в своих файлах
	local WIND, HIT, HIGH = { fang = fangWind }, { fang = fang }, nil
	for kind, file in { comet = "Comet", wyrm = "Wyrm", nine = "Ninefold" } do
		local one = require(script.Parent[file])(Fx, part, tween, Blade, T)
		WIND[kind], HIT[kind], HIGH = one.wind, one.burst, one.high or HIGH
	end
	function Gale.swing(rig, kind, shapes, wind, heroId, focus)
		local s = shapes[1]
		local stand = rig.frames.root
		if not rig.blades or not stand then
			return rig:castSkill()
		end
		for i = #swings, 1, -1 do
			if swings[i].rig == rig or swings[i].rig.dead then
				table.remove(swings, i)
			end
		end
		local d = s.d or flat((s.b or s.a) - stand.Position)
		local c = { rig = rig, kind = kind, windT = wind, heroId = heroId, focus = focus, d = d, stand = stand }
		c.high = kind == "comet" and HIGH(c, shapes) or nil -- на сколько стадов взлетит
		rig:dance(kind, wind, d, { tip = math.asin(math.clamp(-d.Y, -1, 1)), high = c.high and c.high / rig.scale }) -- tip: насколько удар смотрит вниз
		c.dance = rig.dancing
		table.insert(swings, c)
		WIND[kind](c, shapes)
	end

	-- focus: свой удар или удар босса по нам
	function Gale.burst(shapes, kind, heroId, focus)
		local c
		for _, sw in swings do
			if sw.kind == kind and sw.d == (shapes[1].d or sw.d) then
				c = sw
			end
		end
		HIT[kind](shapes, c, heroId, focus)
	end

	function Gale.step(dt)
		stepCuts(dt)
	end
	return Gale
end
