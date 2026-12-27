-- ТРИ МЕЧА TAZO. Здесь общие приёмы всех четырёх скиллов (таблица T) и два ближних:
-- Crossfang Rush (fang): рывок сквозь цель, за ним остаются силуэты. Он уже стоит спиной, мир потемнел, поперёк экрана три волоска света. Щелчок, и раскрывается крест выше домов, земля лопается крестом.
-- Gyre Breaker (gyre): герой внутри туннеля из лезвий, впереди бур, по бокам фонтаны земли. В конце прыжок, вихрь срывается вперёд и раскрывается спиралью.
-- Каждый удар идёт ступенями: копит силу (глыбы поднимаются, темнеет), тишина, удар, потом земля отвечает. Разломы, плиты, тучи и волна блоков в Havoc.
-- Смерч с драконом в Wyrm, дух с шестью руками в Ninefold. Формы из FxFangMesh, позы в Dances, время ударов в SkillShapes.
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
				if not q.Parent then
					return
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
	-- o: color, dark, draw, life, v (1|2 рисунок), open (висит тонкой щелью и раскрывается на этой секунде), sink() (опускается вместе с ямой), rig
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
			Forms.puff(g + V(math.cos(a), 0.4, math.sin(a)) * 1.6, V(math.cos(a), 0.35, math.sin(a)) * speed * 0.35, rng:NextNumber(1.6, 2.8) * big, i % 2 == 0 and SAND or DUST, { life = rng:NextNumber(0.45, 0.75), up = 1.2 })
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
			Cine.night(c.d.Y < -0.7 and 0.45 or 0.74, w + Shapes.FangOpen + 0.5, hex("071634"), 2.2)
		end
		if c.d.Y > -0.7 then -- в шахте камере отъезжать некуда: герой ушёл бы за ступеньку блока
			away(c, 8, w + Shapes.FangOpen + 0.6, 5)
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
		-- земля под ногами лопается, глыбы поднимаются и дрожат. На рывке их сдувает назад
		Havoc.lift(feet, 4, 11, 13, { till = w, from = w * 0.12, high = 5.5, size = 1.5, live = live, tint = DEEP, go = function(_, out)
			return out * 26 - flat(c.d) * 30 + UP * rng:NextNumber(6, 20)
		end })
		when(w * 0.34, function()
			local g = live() and kit.ground(feet, 12)
			if g then
				if c.d.Y > -0.7 then -- вниз: он сейчас улетит в яму, и чёрный цветок останется перед самой камерой
					Forms.cracks(g, 7, 7, 1.1, INK, ICE)
				end
				Light.ripple(CF(g + UP * 0.4), 9, 1, 0.4, ICE, w * 0.5, { bright = 1.4 })
			end
		end)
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
		-- СРЫВ: воздух лопнул за спиной, по пути три кольца, каждое меньше прошлого
		Light.flare(a, 12, ICE, 0.18, { long = 1.6 })
		for i = 0, LOW and 1 or 3 do
			Light.ripple(CFrame.lookAt(a + d * len * i * 0.27, a + d * 99) * ANG(PI / 2, 0, 0), 0.8, 11 - 2 * i, 0.75 - 0.1 * i, i % 2 == 0 and WHITE or ICE, 0.32, { bright = 1.6, wait = go * i * 0.3 })
		end
		debris(a, steep and side or -d, steep and 4 or 12, steep and 7 or 22, steep and 1 or 1.7) -- вниз: камни низко, а не в камеру
		Fx.addShake(0.25, a)
		cutBlocks({ line }, steep and { { p = a, n = up }, { p = a, n = side } } or { { p = a, n = side } } --[[ поперёк верха не режем: блок сломался бы, а белый лист среза остался лежать на земле ]], a, d, len, ICE, go)
		-- ВСПОРОТАЯ ЗЕМЛЯ: по обе стороны пути встают плиты, пыль отваливает в стороны, как вода от лодки
		if not steep and g0 then
			local fd = flat(d)
			local fs = fd:Cross(UP)
			local n = LOW and 3 or 6
			for i = 1, n do
				for s = -1, 1, 2 do
					when(go * i / n, function()
						local g = kit.ground(V(a.X, g0.Y, a.Z) + fd * len * (i - 0.4) / n + fs * s * rng:NextNumber(4, 5.4) + UP * 6, 14)
						if g then
							local color, mat = kit.stuff(g)
							Havoc.slab(g, fs * s + fd * 0.8, { tall = rng:NextNumber(2, 3.8), lean = rng:NextNumber(0.5, 0.9), color = color, mat = mat, life = rng:NextNumber(0.9, 1.3) })
							Forms.puff(g + UP, fs * s * rng:NextNumber(16, 28) + fd * 6 + UP * 5, rng:NextNumber(3, 5), i % 2 == 0 and SAND or DUST, { life = rng:NextNumber(0.5, 0.8), up = 2.5, drag = 3 })
						end
					end)
				end
			end
		end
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
			for i, u in LOW and { 0.5 } or { 0.1, 0.5, 0.85 } do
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
		local lines = { { (vu + vs * 0.95).Unit, 18, 3.1, ICE, DEEP }, { (vu - vs * 0.95).Unit, 18, 3.1, ICE, DEEP }, { vs, 21, 1.5, WHITE, ICE } }
		for i, l in lines do
			local wait = go * 0.9 + (i - 1) * 0.05
			brush(p - view * 0.2 * i, i == 2 and -l[1] or l[1], -view, l[2] * k, l[3] * k * (steep and 0.75 or 1), { color = l[4], dark = l[5], v = i == 3 and 2 or 1, open = open - wait + (i == 3 and 0.03 or 0), life = 0.78, wait = wait, sink = sink, draw = 0.09, thin = 0.05 })
			if i < 3 then
				local n = l[1]:Cross(view).Unit
				-- эхо позади: тёмное, шире, на кадр позже. И два тонких пореза рядом: у него три меча
				brush(p + view * 3, i == 2 and -l[1] or l[1], -view, l[2] * 1.12 * k, l[3] * 1.7 * k, { color = hex("125A96"), dark = INK, core = ICE, v = 2, life = 0.5, wait = open + 0.04, sink = sink, draw = 0.05, small = true })
				for s = -1, (steep and -3) or LOW and -1 or 1, 2 do
					brush(p + n * s * 4.2 * k - view, i == 2 and -l[1] or l[1], -view, l[2] * 0.78 * k, 0.75 * k, { color = s > 0 and WHITE or RED, dark = DEEP, v = 1, life = 0.6, wait = open - 0.05, sink = sink, draw = 0.05, small = true })
				end
			end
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
			Forms.glint(p - view, 15 * k, WHITE, 0.22)
			Light.flare(p, 20 * k, ICE, 0.32, { long = 2 })
			Light.ripple(face, 2, 23 * k, 1.2, WHITE, 0.42, { bright = 1.8 })
			if not LOW then
				Light.ripple(face, 1, 16 * k, 1.8, ICE, 0.36, { bright = 1.4, wait = 0.05 })
			end
			kit.light(p, ICE, 60, 8, 0.6)
			-- из каждого разреза брызжут иглы поперёк него
			for i, l in lines do
				local out = l[1]:Cross(view).Unit
				for q = 1, LOW and 3 or 11 do
					local from = p + l[1] * rng:NextNumber(-0.85, 0.85) * l[2] * k
					local v = (out * (q % 2 * 2 - 1) + l[1] * rng:NextNumber(-0.35, 0.35) - view * rng:NextNumber(0, 0.35)).Unit
					Forms.fling("needle", from, v * rng:NextNumber(46, 96), V(0.34, 0.34, rng:NextNumber(4, 9)) * math.max(0.6, k), (q + i) % 3 == 0 and WHITE or ICE, { mat = NEON, g = 0, drag = 4.5, cf = kit.look(from, v), spin = 0.001, life = rng:NextNumber(0.28, 0.55) })
				end
			end
			-- ЗЕМЛЯ ОТВЕЧАЕТ: четыре разлома крестом, плиты дыбом, вал пыли, блоки волной
			local base = kit.ground(V(p.X, gp.Y + 3, p.Z), 26) or gp
			debris(base, view, steep and 14 or 30, steep and 22 or 40, steep and 1 or 2)
			if not steep then
				for i = 0, 3 do
					local dir = (vs * (i % 2 * 2 - 1) + view * (i < 2 and 0.75 or -0.35)).Unit
					Havoc.gash(base + dir * 3, dir, (i < 2 and 21 or 12) * k, 2.3 * k, { glow = ICE, fly = 0.14, life = 1.7, tall = 3.9 * k })
				end
				Havoc.ring(base, 6.5 * k, 13, { tall = 5 * k, life = 1.5, lean = 0.75 })
				Havoc.dust(base, 4, 27 * k, 22, { size = 6 * k, life = 1, tint = hex("BFE6F5") })
				Havoc.wave(base, 5, 4.6 * k, 62, rig)
				Light.ripple(CF(base + UP * 0.8), 2, 26 * k, 1.4, ICE, 0.5, { bright = 1.5 })
			else
				Forms.cracks(base, 8, 8, 1.4, INK, ICE)
				if not Havoc.rim(base, 6.5, ICE, { tint = hex("BFE6F5") }) then
					Havoc.ring(base, 4.6, 8, { tall = 2.4, life = 1.1 })
				end
			end
			Fx.addShake(0.7, p)
			Fx.heroSound(heroId, "h1", p)
			stop(focus, 0.09, 9)
		end)
		-- крест остыл: ледяная пыль осыпается с него ещё полсекунды
		for i = 1, LOW and 4 or 14 do
			when(open + 0.2 + i * 0.03, function()
				local l = lines[i % 2 + 1]
				local from = p + l[1] * rng:NextNumber(-0.8, 0.8) * l[2] * k
				Forms.fling("shard" .. i % 3 + 1, from, V(rng:NextNumber(-3, 3), rng:NextNumber(0, 5), rng:NextNumber(-3, 3)), rng:NextNumber(0.4, 1) * math.max(0.6, k), i % 3 == 0 and WHITE or ICE, { mat = NEON, g = 26, life = rng:NextNumber(0.5, 0.9) })
			end)
		end
	end

	---------------------------------------------------------------------------
	-- GYRE BREAKER: туннель из лезвий. Кольца стоят поперёк полёта, чем дальше вперёд, тем шире, поэтому герой всегда на их фоне. Впереди бур
	local RINGS = { -- форма, радиус, насколько впереди героя, скорость, толщина, цвет, материал
		{ "gyre1", 7.6, 2.4, 21, 2.4, BLUE, NEON }, { "gyre2", 7.0, 2.8, 26, 2.2, WHITE, NEON }, { "gyre1", 13.2, 8.2, 14, 2.6, BLUE, NEON }, { "gyre2", 9.8, 5.0, 19, 2.4, WHITE, NEON }, { "gyre2", 14, 8.8, 14, 2, RED, NEON },
		{ "gyre1", 10.6, 5.6, 18, 2.2, NAVY, SMOOTH }, { "gyre1", 10.2, 5.2, 18, 1.3, BLUE, NEON }, { "gyre1", 15, 9.4, 12, 2.4, NAVY, SMOOTH }, { "gyre1", 5.2, -0.4, 24, 1.8, WHITE, NEON }, { "gyre2", 12.2, 7.4, 16, 1.7, WHITE, NEON },
	}
	local function gyreWind(c)
		local rig, w = c.rig, c.windT
		local off = w + Shapes.GyreTime
		local size = math.clamp(rig.scale, 1, 1.5)
		local list, n = {}, LOW and 5 or #RINGS
		local feet = c.stand.Position
		local function live()
			return not rig.dead and rig.dancing == c.dance
		end
		if c.focus then
			Cine.night(c.d.Y < -0.7 and 0.4 or 0.7, off + Shapes.GyreOut + 0.45, hex("080F38"), 2.2)
		end
		if c.d.Y > -0.7 then
			away(c, 10, off + Shapes.GyreOut + 0.55, 4)
		end
		-- раскрутка: камни срывает с земли и несёт по кругу, на срыве их выбрасывает
		Havoc.lift(feet, 4.5, 10, 12, { till = w, from = w * 0.2, high = 5, size = 1.4, live = live, tint = NAVY, orbit = 9, go = function(_, out)
			return V(out.Z, 0, -out.X) * 30 + out * 16 + UP * rng:NextNumber(8, 20)
		end })
		for i = 1, n do
			list[i] = hold(Forms.take(RINGS[i][1], RINGS[i][6], RINGS[i][7], 0))
		end
		local bore, core, dark = n + 1, n + 2, n + 3
		list[bore] = hold(Forms.take("auger1", BLUE, NEON, 0.1))
		list[core] = hold(Forms.take("auger1", WHITE, NEON, 0))
		list[dark] = hold(Forms.take("auger1", NAVY, SMOOTH, 0))
		table.insert(list, Light.board("star", { bright = 2, z = 1.5 }))
		table.insert(list, Light.board("glow", { bright = 1.4, z = 1 }))
		local a, was, spark, trail, plume, go = 0, heart(rig), 0, 0, 0, c.d
		local run = 0 -- 0: крутится на месте, 1: летит
		-- free: вихрь сорвался. Между off и free весь туннель стянут в горящий клубок на клинках
		local free = off + Shapes.GyreOut
		-- ЖИВОЙ ВЕТЕР вокруг туннеля: пока раскручивается, кружит у ног, на лету ленты срывает с острия и уносит спиралью назад
		Fx.Wind.stream({
			at = function()
				return heart(rig) or feet
			end, unit = 17 * size, n = 54, life = free, fly = 0.34, long = 0.42, wide = 0.34 * size, color = hex("A8C4F2"), lit = true, tr = 0.1, loop = true, live = live,
			path = function(u, b)
				local mid = heart(rig) or feet
				local on = math.clamp(run, 0, 1)
				local q = b.a - (3.4 + 2 * b.z) * u
				-- у ног: лежачая спираль, стягивается и поднимается
				local r0 = (3 + (7 + 4 * b.q) * (1 - u)) * size
				local low = V(math.cos(q) * r0, (-2.6 + 5 * u ^ 1.6 * b.q) * size, math.sin(q) * r0)
				if on <= 0 then
					return mid + low
				end
				-- на лету: от острия наружу и назад. К камере не доходит
				local s1 = go:Cross(math.abs(go.Y) > 0.95 and Vector3.xAxis or UP).Unit
				local s2 = s1:Cross(go).Unit
				local r1 = (1.6 + (10 + 5 * b.q) * u ^ 0.8) * size
				local tube = (s1 * math.cos(q) + s2 * math.sin(q)) * r1 + go * ((14 - 15 * u) * size)
				return mid + low:Lerp(tube, on)
			end,
		})
		Forms.act(free, list, function(t, _, dt)
			run = ss(w * 0.8, w + 0.12, t)
			local mid = heart(rig)
			if not mid or rig.dancing ~= c.dance then
				return true
			end
			local moved = was and mid - was or Vector3.zero
			if moved.Magnitude > 0.05 and t > w then
				go = go:Lerp(moved.Unit, math.min(1, dt * 9))
				go = go.Magnitude > 0.1 and go.Unit or c.d
			end
			was = mid
			local pack = ss(off - 0.04, off + 0.14, t)
			local grow = Forms.over(ss(w * 0.4, w * 0.95, t)) * (1 - 0.6 * pack - 0.16 * ss(off + 0.14, free, t))
			a += dt * (ss(w * 0.35, w, t) + 0.9 * pack)
			if grow < 0.03 then
				return
			end
			-- пока раскручивается, кольца лежат вокруг него, потом встают поперёк полёта туннелем
			local turn = ss(w * 0.78, w + 0.14, t)
			local flatTo = CFrame.lookAt(mid, mid + flat(c.d)) * ANG(-0.2, 0, 0.12 * math.cos(t * 13))
			local frame = flatTo:Lerp(kit.look(mid, go) * ANG(PI / 2, 0, 0), turn)
			local throb = 1 + 0.05 * math.sin(t * 23)
			for i = 1, n do
				local o = RINGS[i]
				local r = o[2] * size * grow * throb * (0.62 + 0.38 * turn) * (1 + 0.04 * math.sin(t * 17 + i))
				-- ось Y у колец смотрит назад, поэтому вперёд это минус
				local ahead = -o[3] * turn * (1 - 0.75 * pack) + (1 - turn) * ((i % 4) * 1.5 - 2)
				Forms.put(list[i], frame * CF(0, ahead * size * grow, 0) * ANG((0.1 + 0.9 * pack) * math.sin(i * 2.1), -a * o[4] - i * 1.9, (0.1 + 0.9 * pack) * math.cos(i * 1.3)), V(r, r * o[5] * 0.55, r))
			end
			if t < w then
				for i = bore, dark do
					Forms.put(list[i], HIDE, Vector3.one)
				end
				return
			end
			-- БУР: стоит впереди по ходу, крутится втрое быстрее
			local on = ss(w, w + 0.14, t) * (1 - ss(off - 0.03, off + 0.08, t))
			local tip = kit.look(mid + go * 1.8, go)
			local R, L = 5.4 * size * on * throb, 12.5 * size * on
			Forms.put(list[bore], tip * ANG(0, 0, -a * 34), V(R, R, L))
			Forms.put(list[core], tip * ANG(0, 0, -a * 34 - 0.35) * CF(0, 0, -0.2), V(R * 0.8, R * 0.8, L * 1.04))
			Forms.put(list[dark], tip * ANG(0, 0, -a * 34 + 0.4) * CF(0, 0, 0.5), V(R * 1.12, R * 1.12, L * 0.94))
			local bite = mid + go * (1.8 + L * 0.85)
			local hot = on * rng:NextNumber(0.7, 1.2)
			Light.show(list[n + 4], bite, 9 * hot, WHITE, hot > 0.05 and 0 or 1, rng:NextNumber(0, 1))
			Light.show(list[n + 5], bite, 15 * hot, BLUE, hot > 0.05 and 0.35 or 1)
			-- крошку уносит назад по спирали
			spark += dt
			local step = LOW and 0.06 or 0.022
			local s1 = go:Cross(math.abs(go.Y) > 0.95 and Vector3.xAxis or UP).Unit
			local s2 = s1:Cross(go).Unit
			while spark > step and t < off do
				spark -= step
				local q = rng:NextNumber(0, TAU)
				local out, spin = s1 * math.cos(q) + s2 * math.sin(q), s2 * math.cos(q) - s1 * math.sin(q)
				local from = bite + out * rng:NextNumber(1, 4.5)
				local v = (out * 0.8 + spin * 0.9 - go * rng:NextNumber(0.5, 1.1)).Unit * rng:NextNumber(38, 72)
				Forms.fling("needle", from, v, V(0.34, 0.34, rng:NextNumber(3.4, 7.5)), rng:NextNumber() < 0.35 and WHITE or rng:NextNumber() < 0.3 and HOT or BLUE, { mat = NEON, g = 40, cf = kit.look(from, v), spin = 0.001, life = rng:NextNumber(0.22, 0.42) })
			end
			-- ФОНТАНЫ ЗЕМЛИ: там, где край туннеля пашет пол, по обе стороны летят комья и пыль
			plume += dt
			while plume > (LOW and 0.09 or 0.036) and t < off do
				plume -= LOW and 0.09 or 0.036
				local s = rng:NextNumber() < 0.5 and -1 or 1
				local g = kit.ground(mid + s1 * s * rng:NextNumber(5, 8.5) * size + go * rng:NextNumber(1, 7) + UP * 5, 16)
				if g then
					local color, mat = kit.stuff(g)
					local v = s1 * s * rng:NextNumber(10, 24) - flat(go) * rng:NextNumber(6, 20) + UP * rng:NextNumber(18, 40)
					Forms.fling("cobble" .. rng:NextInteger(1, 3), g + UP * 0.3, v, rng:NextNumber(0.6, 1.9), color, { mat = mat, floor = g.Y, life = rng:NextNumber(0.6, 1) })
					if rng:NextNumber() < 0.55 then
						Forms.puff(g + UP * 0.8, v * 0.42, rng:NextNumber(2.6, 4.6), rng:NextNumber() < 0.5 and SAND or DUST, { life = rng:NextNumber(0.45, 0.75), up = 3 })
					end
					if go.Y > -0.7 and rng:NextNumber() < 0.4 then
						Havoc.slab(g, s1 * s + flat(go) * 0.5, { tall = rng:NextNumber(1.8, 3.6), lean = rng:NextNumber(0.5, 0.95), color = color, mat = mat, life = rng:NextNumber(0.7, 1.1) })
					end
				end
			end
			-- за спиной остаются кольца туннеля: по ним видно путь
			trail += moved.Magnitude + dt * 6
			if trail > 3.4 and t < off then
				trail = 0
				local at, spin = kit.look(mid + go * 3, go) * ANG(PI / 2, 0, 0), rng:NextNumber(0, TAU)
				local ring = hold(Forms.take("gyre2", rng:NextNumber() < 0.5 and WHITE or BLUE, NEON, 0.1))
				Forms.act(0.38, { ring }, function(_, k)
					local r = 7 * size * (1 + 0.55 * k)
					Forms.put(ring, at * ANG(0, spin - k * 3.4, 0), V(r, r * 1.4 * (1 - k), r))
					Forms.fade(ring, 0.1 + 0.9 * k)
				end)
			end
		end)
	end
	local function gyre(shapes, c, heroId, focus)
		local rig, last = c and c.rig, shapes[#shapes]
		local d = last.d
		local steep = d.Y < -0.7
		local function here(k)
			return rig and heart(rig) or (k and shapes[k] or last).a
		end
		for k = 1, #shapes - 1 do
			when(shapes[k].t, function()
				if rig and rig.dead then
					return
				end
				Fx.addShake(0.18, here(k))
				if k % 3 == 1 then
					Fx.heroSound(heroId, "x2", here(k))
				end
			end)
		end
		-- тишина перед срывом: всё стягивается к герою
		when(last.t - Shapes.GyreOut + 0.06, function()
			if rig and rig.dead then
				return
			end
			local h = Light.hoop("solid", { bright = 1.6 })
			local face = kit.look(Vector3.zero, d) * ANG(PI / 2, 0, 0)
			Forms.act(Shapes.GyreOut - 0.12, { h }, function(_, k)
				Light.putHoop(h, face + here() + d * 2, 1 + 15 * (1 - k) ^ 2, 0.15 + 0.35 * k, k > 0.6 and WHITE or BLUE, 0.6 - 0.5 * k)
			end)
		end)
		-- ВИХРЬ СОРВАЛСЯ: бур летит вперёд, растёт и раскрывается спиралью
		local hit, fly = last.t, 0.13
		local k = last.r / 7.5
		when(hit - fly * 0.5, function()
			if rig and rig.dead then
				return
			end
			local from = here()
			local len = Shapes.GyreThrow * math.max(1, k)
			local g0 = not steep and kit.ground(from + d * len + UP * 5, 24)
			local to = from + d * len
			to = g0 and V(to.X, math.max(to.Y, g0.Y + 5), to.Z) or to
			local go = (to - from).Unit
			local base = kit.look(Vector3.zero, go)
			local list = { hold(Forms.take("auger1", BLUE, NEON, 0)), hold(Forms.take("auger1", WHITE, NEON, 0)), hold(Forms.take("auger1", NAVY, SMOOTH, 0)) }
			local fat = steep and 0.6 or 1
			Forms.act(fly + 0.2, list, function(t)
				local u, out = ss(0, fly, t), ss(fly, fly + 0.2, t)
				local r = 9.5 * k * fat * (0.5 + 0.5 * u) * (1 + 0.5 * out)
				local at = base * ANG(0, 0, -t * 40) + from + (to - from) * u * 0.8
				for i, q in { { 1, 18 }, { 0.8, 19 }, { 1.14, 16.5 } } do
					Forms.put(list[i], at * ANG(0, 0, 0.35 * i), V(r * q[1], r * q[1], q[2] * k * (1 - out) + 0.05))
				end
			end)
			-- кольца одно за другим, каждое шире прошлого
			for i = 1, LOW and 4 or 8 do
				local ring = hold(Forms.take(i % 2 == 0 and "gyre2" or "gyre1", i % 4 == 0 and RED or i % 2 == 0 and WHITE or BLUE, NEON, 0))
				local far, turn = i / (LOW and 4 or 8), rng:NextNumber(0, TAU)
				Forms.act(0.5, { ring }, function(t)
					local u, out = Forms.over(ss(0, 0.18, t)), ss(0.18, 0.5, t)
					local r = (5 + 8 * far) * k * u * (1 + 0.2 * out) * (steep and 0.75 or 1)
					-- вниз: кольца расходятся вокруг героя, под полом их не видно
					local at = steep and here() + d * (1.5 - 4 * far) or from + (to - from) * far
					Forms.put(ring, base * ANG(PI / 2, 0, 0) * ANG(0, turn - t * 15, 0) + at, V(r, r * 1.9 * (1 - out) + 0.05, r))
				end, fly * far * 0.9)
			end
			-- СПИРАЛЬ: рукава шире бура раскрываются за целью, лицом к игроку, и медленно тают
			for i = 1, steep and 0 or LOW and 3 or 7 do
				local arm = hold(Forms.take(i % 2 == 0 and "gyre2" or "gyre1", ({ BLUE, WHITE, NAVY, RED, BLUE, WHITE, NAVY })[i], i % 4 == 3 and SMOOTH or NEON, 0))
				local turn, wide = i * TAU / 3.5, 10 + 2 * i
				Forms.act(0.85, { arm }, function(t, u)
					local r = wide * k * (0.25 + 0.75 * (1 - (1 - math.min(1, t / 0.34)) ^ 3)) * (1 + 0.12 * u)
					Forms.put(arm, base * ANG(PI / 2, 0, 0) * ANG(0, turn - 9 * t / (1 + 1.6 * t), 0) + to + go * (1.5 + 0.5 * i), V(r, r * 2.1 * (1 - ss(0.25, 1, u)) + 0.04, r))
				end, fly * 0.6 + 0.012 * i)
			end
			-- лобовой прорыв: два длинных мазка по бокам лежат плашмя и сходятся в острие за целью
			local up = base.UpVector
			for i = -1, steep and -3 or 1, 2 do -- вниз их не рисуем: камера смотрит вдоль, и мазок лёг бы на весь экран
				local a, b = from + base.RightVector * i * 7 * k - go * 3 - up * 1.4, to + go * 14 * k + base.RightVector * i * 0.6 * k - up * 2
				brush((a + b) * 0.5, (b - a).Unit, up, (b - a).Magnitude * 0.54, 2.6 * k, { color = i > 0 and RED or BLUE, dark = NAVY, life = 0.5, draw = 0.09, v = i > 0 and 2 or 1 })
			end
			when(fly * 0.5, function()
				cutBlocks({ { a = from, b = to, r = last.r } }, { { p = from, n = base.RightVector }, steep and { p = from, n = base.UpVector } or nil }, from, go, len, BLUE, fly * 0.4)
				local pop = steep and here() + d or to
				local face = base * ANG(PI / 2, 0, 0) + pop
				Light.flare(pop, (steep and 17 or 24) * k, WHITE, 0.28, { long = 1.6 })
				Light.ripple(face, 1.5, (steep and 11 or 24) * k, 1.2, WHITE, 0.44, { bright = 1.8 })
				kit.light(pop, BLUE, 60, 8, 0.6)
				spray(pop, base.RightVector, base.UpVector, 34, 100, { WHITE, BLUE, BLUE, RED }, { push = -go * 0.2, long = 1.7 })
				local at = kit.ground(to + UP * 4, 26) or to
				debris(at, go, steep and 16 or 32, steep and 28 or 42, steep and 1 or 2.1)
				if not steep then
					-- разломы закручены по спирали, как сам вихрь
					for i = 1, LOW and 3 or 5 do
						local q = i / (LOW and 3 or 5) * TAU + 0.4
						local dir = V(math.cos(q), 0, math.sin(q))
						Havoc.gash(at + dir * 4 * k, (dir + V(-dir.Z, 0, dir.X) * 0.7).Unit, 15 * k, 2.2 * k, { glow = BLUE, fly = 0.14, life = 1.6, tall = 3.6 * k })
					end
					Havoc.ring(at, 8 * k, 14, { tall = 5.4 * k, life = 1.5, lean = 0.8 })
					Havoc.dust(at, 4, 30 * k, 24, { size = 6.8 * k, life = 1.05, tint = hex("C6D4FF") })
					Havoc.wave(at, 5, 5 * k, 62, rig)
					Light.ripple(CF(at + UP * 0.8), 2, 28 * k, 1.5, BLUE, 0.55, { bright = 1.5 })
				else
					Forms.cracks(at, 8, 8 * k, 1.5, INK, BLUE)
					if not Havoc.rim(here(), 6.5, BLUE, { tint = hex("C6D4FF") }) then
						Havoc.ring(at, 5, 8, { tall = 2.6, life = 1.1 })
					end
				end
				Fx.addShake(0.75, to)
				Fx.heroSound(heroId, "h2", to)
				stop(focus, 0.09, 9)
			end)
		end)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ и УДАР: дальние скиллы в своих файлах
	local WIND, HIT = { fang = fangWind, gyre = gyreWind }, { fang = fang, gyre = gyre }
	for kind, file in { wyrm = "Wyrm", nine = "Ninefold" } do
		local one = require(script.Parent[file])(Fx, part, tween, Blade, T)
		WIND[kind], HIT[kind] = one.wind, one.burst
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
		rig:dance(kind, wind, d, { tip = math.asin(math.clamp(-d.Y, -1, 1)) }) -- tip: насколько удар смотрит вниз
		local c = { rig = rig, kind = kind, windT = wind, heroId = heroId, focus = focus, d = d, dance = rig.dancing, stand = stand }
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
