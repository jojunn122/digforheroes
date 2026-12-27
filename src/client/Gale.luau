-- ТРИ МЕЧА TAZO. Здесь общие приёмы всех четырёх скиллов (таблица T) и два ближних:
-- Crossfang Rush (fang): рывок сквозь цель, за ним остаются силуэты, а когда он уже стоит спиной, раскрывается крест из трёх мазков.
-- Gyre Breaker (gyre): герой волчок внутри спирального шквала, впереди крутится бур. В конце шквал срывается вперёд и лопается.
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
		local y0 = rig and heart(rig)
		return function()
			local now = y0 and heart(rig)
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
	local function debris(p, d, n, speed)
		local g = kit.ground(p + UP * 2, 16)
		if not g then
			return
		end
		local color, mat = kit.stuff(g)
		for i = 1, LOW and math.ceil(n * 0.45) or n do
			local a = i * 2.4
			local out = V(math.cos(a), 0, math.sin(a))
			Forms.fling("cobble" .. i % 3 + 1, g + out * rng:NextNumber(0.4, 2.4) + UP * 0.3, (out * 0.7 + flat(d) * 0.5) * speed * rng:NextNumber(0.4, 1) + UP * speed * rng:NextNumber(0.6, 1.3), rng:NextNumber(0.3, 0.95), color:Lerp(WHITE, rng:NextNumber(0, 0.18)), { mat = mat, floor = g.Y })
		end
		for i = 1, LOW and 2 or math.ceil(n / 3) do
			local a = i * 2.1
			Forms.puff(g + V(math.cos(a), 0.4, math.sin(a)) * 1.6, V(math.cos(a), 0.35, math.sin(a)) * speed * 0.35, rng:NextNumber(1.6, 2.8), i % 2 == 0 and SAND or DUST, { life = rng:NextNumber(0.45, 0.75), tr = 0.1, up = 1.2 })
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
	local T = { take = take, melt = melt, hold = hold, when = when, flat = flat, heart = heart, cutBlocks = cutBlocks, facing = facing, sinker = sinker, brush = brush, ghost = ghost, debris = debris, spray = spray, stop = stop, LOW = LOW, HIDE = HIDE }

	---------------------------------------------------------------------------
	-- CROSSFANG RUSH
	local swings = {}
	local function fangWind(c)
		local rig, w = c.rig, c.windT
		local function cross()
			return rig.frames.torso and (rig.frames.torso * CF(0, 0.55 * rig.scale, -2.1 * rig.scale)).Position or c.stand.Position
		end
		local function live()
			return not rig.dead and rig.dancing == c.dance
		end
		-- воздух втягивает в скрещение клинков
		for i = 1, LOW and 5 or 12 do
			local h, late = Light.line("solid", { bright = 1.4 }), w * 0.2 + i * 0.016
			local dir = (rng:NextUnitVector() + V(0, 0.25, 0)).Unit
			local far = rng:NextNumber(4, 8) * rig.scale
			Forms.act(0.22, { h }, function(_, k)
				if not live() then
					return true
				end
				local p, q = cross(), 1 - k * k
				Light.put(h, p + dir * far * q, p + dir * far * math.max(0, q - 0.42), 0.02, 0.13, i % 3 == 0 and WHITE or ICE, 0.7, 0.1)
			end, late)
		end
		local ring = Light.hoop("solid", { bright = 1.6 })
		Forms.act(w - 0.06, { ring }, function(_, k)
			if not live() then
				return true
			end
			local cam = workspace.CurrentCamera
			local p = cross()
			Light.putHoop(ring, CFrame.lookAt(p, cam and cam.CFrame.Position or p + UP) * ANG(PI / 2, 0, 0), 0.4 + 3.4 * (1 - k) ^ 2, 0.05 + 0.1 * k, ICE, 0.75 - 0.6 * k)
		end)
		when(w - 0.16, function()
			if live() then
				Forms.glint(cross, 4.6 * rig.scale, WHITE, 0.2)
				Light.flare(cross, 6 * rig.scale, ICE, 0.2, { long = 1.8 })
			end
		end)
	end
	local function fang(shapes, c, heroId, focus)
		local line, x = shapes[1], shapes[2]
		local rig, d = c and c.rig, line.d
		local steep = d.Y < -0.7
		local a, len = line.a, (line.b - line.a).Magnitude
		local go = Shapes.FangDash
		local side = d:Cross(math.abs(d.Y) > 0.95 and Vector3.xAxis or UP).Unit
		local up = side:Cross(d).Unit
		-- СРЫВ: пыль кольцом, воздух лопнул за спиной
		Light.flare(a, 7, ICE, 0.16)
		Light.ripple(CFrame.lookAt(a, a + d) * ANG(PI / 2, 0, 0), 0.8, 6.5, 0.5, WHITE, 0.28, { bright = 1.5 })
		debris(a, steep and side or -d, steep and 4 or 7, steep and 7 or 16) -- вниз: камни низко, а не в камеру
		Fx.addShake(0.2, a)
		cutBlocks({ line }, { { p = a, n = up }, { p = a, n = side } }, a, d, len, ICE, go)
		-- три клинка пишут путь: белый, ледяной и тонкий красный от чёрного меча
		for i, one in { { 0, 0, 1.5, ICE, 0.34 }, { 1.5, 0.7, 0.6, WHITE, 0.26 }, { -1.5, -0.5, 0.6, RED, 0.3 } } do
			local h, g = Light.line("solid", { bright = 1.5 }), not LOW and Light.line("glow", { bright = 1.2 }) or nil
			local off = side * one[1] + up * one[2]
			Forms.act(one[5], { h, g }, function(t)
				local head, tail = ss(0, go, t), ss(go * 0.7, one[5], t) ^ 1.5
				local p, q = a + off + d * len * tail, a + off * 0.4 + d * len * head
				local w = one[3] * (1 - ss(go, one[5], t))
				Light.put(h, p, q, 0.02, w * 0.4, i == 1 and WHITE or one[4], 0.5, 0)
				if g then
					Light.put(g, p, q, w * 0.4, w * 2, one[4], 0.7, 0.35)
				end
			end)
		end
		for _ = 1, LOW and 5 or 14 do
			local off = side * rng:NextNumber(-2.6, 2.6) + up * rng:NextNumber(-2.2, 2.2)
			local at, l = rng:NextNumber(0, 0.6), rng:NextNumber(0.2, 0.45)
			local h = Light.line("solid", { bright = 1.3 })
			Forms.act(0.24, { h }, function(_, k)
				Light.put(h, a + off + d * len * math.min(1, at + l * k * 1.6), a + off + d * len * math.min(1, at + l * (0.4 + k)), 0.01, 0.13 * (1 - k), k < 0.4 and WHITE or ICE, 0.7, 0.15)
			end, at * go)
		end
		if rig then
			for i, u in LOW and { 0.5 } or { 0.1, 0.5, 0.85 } do
				when(go * u, function()
					if not rig.dead then
						ghost(rig, i % 2 == 0 and ICE or hex("1E8FC8"), 0.3 + 0.05 * i, 0.45)
					end
				end)
			end
		end

		-- КРЕСТ у цели: сначала три волоска света, на щелчке раскрываются
		local view = steep and facing(d) or flat(d)
		local vs = view:Cross(UP).Unit
		local vu = vs:Cross(view).Unit
		local p = x.a
		local g = kit.ground(p + UP * 5, 24)
		local k = x.r / 6.2
		if steep then
			p = g and V(p.X, math.max(p.Y, g.Y + 1.2), p.Z) + UP * 2 or p
		else
			local high = math.min(3.9 * k, kit.room(p, 12) * 0.55 + 1)
			p = g and V(p.X, math.max(p.Y, g.Y + high), p.Z) or p
		end
		-- крест горит ЗА героем, если смотреть со спины: на его фоне виден силуэт, и вблизи он не закрывает экран
		p += (a + d * len - x.a) + view * 1.8
		local sink = steep and sinker(rig, 2.5) or nil
		local open = x.t
		k *= steep and 0.62 or 1 -- в шахте камера висит у самой головы, большой крест ушёл бы за экран
		local lines = { { (vu + vs * 0.95).Unit, 7.6, 1.5, ICE, DEEP }, { (vu - vs * 0.95).Unit, 7.6, 1.5, ICE, DEEP }, { vs, 8.4, 0.95, WHITE, ICE } }
		for i, l in lines do
			local wait = go * 0.9 + (i - 1) * 0.045
			brush(p - view * 0.15 * i, i == 2 and -l[1] or l[1], -view, l[2] * k, l[3] * k, { color = l[4], dark = l[5], v = i == 3 and 2 or 1, open = open - wait + (i == 3 and 0.03 or 0), life = 0.46, wait = wait, sink = sink, draw = 0.06 })
		end
		when(open - 0.05, function()
			local planes = {}
			for i, l in lines do
				planes[i] = { p = p, n = l[1]:Cross(view).Unit }
			end
			cutBlocks({ x }, planes, p, view, 1, ICE, 0)
		end)
		when(open, function()
			Forms.glint(p - view, 6.5 * k, WHITE, 0.16)
			Light.flare(p, 8.5 * k, ICE, 0.24, { long = 1.8 })
			Light.ripple(CFrame.lookAt(p, p + view) * ANG(PI / 2, 0, 0), 1, 9.5 * k, 0.55, WHITE, 0.32, { bright = 1.8 })
			if not LOW then
				Light.ripple(CFrame.lookAt(p, p + view) * ANG(PI / 2, 0, 0), 0.5, 6.5 * k, 0.9, ICE, 0.26, { bright = 1.4, wait = 0.05 })
			end
			kit.light(p, ICE, 40, 6, 0.4)
			-- из каждого разреза брызжут иглы поперёк него
			for i, l in lines do
				local out = l[1]:Cross(view).Unit
				for q = 1, LOW and 3 or 9 do
					local from = p + l[1] * rng:NextNumber(-0.85, 0.85) * l[2] * k
					local v = (out * (q % 2 * 2 - 1) + l[1] * rng:NextNumber(-0.35, 0.35) - view * rng:NextNumber(0, 0.35)).Unit
					Forms.fling("needle", from, v * rng:NextNumber(30, 64), V(0.2, 0.2, rng:NextNumber(2.2, 5)), (q + i) % 3 == 0 and WHITE or ICE, { mat = NEON, g = 0, drag = 4.5, cf = kit.look(from, v), spin = 0.001, life = rng:NextNumber(0.22, 0.42) })
				end
			end
			local at = debris(p, view, 18, 26)
			if at then
				Forms.cracks(at, 7, 6.5 * k, 1.4, INK, ICE)
			end
			Fx.addShake(0.5, p)
			Fx.heroSound(heroId, "h1", p)
			stop(focus, 0.08, 7)
		end)
	end

	---------------------------------------------------------------------------
	-- GYRE BREAKER: мазки вихря вокруг героя на разной высоте, все наклонены по-разному и крутятся. Впереди бур
	local RINGS = { -- форма, радиус, высота, наклон, скорость, толщина, цвет, материал
		{ "gyre1", 5.1, 0.1, 0.3, 21, 2.6, BLUE, NEON }, { "gyre1", 5.0, 0.16, 0.3, 21, 1.2, WHITE, NEON }, { "gyre2", 3.9, 1.9, -0.32, 27, 2.6, WHITE, NEON },
		{ "gyre2", 4.3, -1.5, 0.2, -24, 2.6, BLUE, NEON }, { "gyre2", 5.5, 0.9, -0.5, 18, 2, RED, NEON }, { "gyre1", 5.4, -0.2, 0.3, 21, 1.6, NAVY, SMOOTH }, { "gyre1", 3.0, 3.3, 0.12, 31, 2.4, BLUE, NEON },
	}
	local function gyreWind(c)
		local rig, w = c.rig, c.windT
		local off = w + Shapes.GyreTime
		local size = math.clamp(rig.scale, 1, 1.5)
		local list, n = {}, LOW and 5 or #RINGS
		for i = 1, n do
			list[i] = hold(Forms.take(RINGS[i][1], RINGS[i][7], RINGS[i][8], 0))
		end
		local bore, core = n + 1, n + 2
		list[bore] = hold(Forms.take("auger1", BLUE, NEON, 0.1))
		list[core] = hold(Forms.take("auger1", WHITE, NEON, 0))
		table.insert(list, Light.board("star", { bright = 2, z = 1.5 }))
		table.insert(list, Light.board("glow", { bright = 1.4, z = 1 }))
		local a, was, spark, trail, go = 0, heart(rig), 0, 0, c.d
		Forms.act(off + 0.1, list, function(t, _, dt)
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
			local grow = Forms.over(ss(w * 0.45, w * 0.95, t)) * (1 - 0.65 * ss(off - 0.02, off + 0.1, t))
			a += dt * ss(w * 0.4, w, t)
			if grow < 0.03 then
				return
			end
			-- ось вихря чуть завалена туда, куда летит
			local lean = CFrame.lookAt(mid, mid + flat(c.d)) * ANG(-0.22 - 0.1 * math.sin(t * 13), 0, 0.12 * math.cos(t * 13))
			for i = 1, n do
				local o = RINGS[i]
				local r = o[2] * size * grow * (1 + 0.05 * math.sin(t * 17 + i))
				Forms.put(list[i], lean * CF(0, o[3] * size * grow, 0) * ANG(o[4], 0, o[4] * 0.6) * ANG(0, -a * o[5] - i * 1.9, 0), V(r, r * o[6] * 0.55, r * (i % 2 == 0 and 0.94 or 1)))
			end
			if t < w then
				Forms.put(list[bore], HIDE, Vector3.one)
				Forms.put(list[core], HIDE, Vector3.one)
				return
			end
			-- БУР: стоит впереди по ходу, крутится втрое быстрее
			local on = ss(w, w + 0.12, t) * (1 - ss(off - 0.03, off + 0.08, t))
			local tip = kit.look(mid + go * 1.6, go)
			local R, L = 3.9 * size * on, 7.4 * size * on
			Forms.put(list[bore], tip * ANG(0, 0, -a * 34), V(R, R, L))
			Forms.put(list[core], tip * ANG(0, 0, -a * 34 - 0.35) * CF(0, 0, -0.2), V(R * 0.82, R * 0.82, L * 1.04))
			local bite = mid + go * (1.6 + L * 0.85)
			local hot = on * rng:NextNumber(0.7, 1.2)
			Light.show(list[n + 3], bite, 5 * hot, WHITE, hot > 0.05 and 0 or 1, rng:NextNumber(0, 1))
			Light.show(list[n + 4], bite, 8 * hot, BLUE, hot > 0.05 and 0.35 or 1)
			-- крошку уносит назад по спирали
			spark += dt
			local step = LOW and 0.06 or 0.02
			local s1 = go:Cross(math.abs(go.Y) > 0.95 and Vector3.xAxis or UP).Unit
			local s2 = s1:Cross(go).Unit
			while spark > step do
				spark -= step
				local q = rng:NextNumber(0, TAU)
				local out, turn = s1 * math.cos(q) + s2 * math.sin(q), s2 * math.cos(q) - s1 * math.sin(q)
				local from = bite + out * rng:NextNumber(0.6, 2.6)
				local v = (out * 0.8 + turn * 0.9 - go * rng:NextNumber(0.5, 1.1)).Unit * rng:NextNumber(26, 50)
				Forms.fling("needle", from, v, V(0.24, 0.24, rng:NextNumber(2, 4.4)), rng:NextNumber() < 0.35 and WHITE or rng:NextNumber() < 0.3 and HOT or BLUE, { mat = NEON, g = 40, cf = kit.look(from, v), spin = 0.001, life = rng:NextNumber(0.2, 0.38) })
				local g = kit.ground(bite + UP * 2, 12)
				if g and rng:NextNumber() < 0.6 then
					local color, mat = kit.stuff(g)
					Forms.fling("cobble" .. rng:NextInteger(1, 3), from, v * 0.55 + UP * 8, rng:NextNumber(0.3, 0.85), color, { mat = mat, floor = g.Y, life = rng:NextNumber(0.45, 0.8) })
				end
			end
			-- за спиной остаются кольца туннеля: по ним видно путь
			trail += moved.Magnitude + dt * 6
			if trail > 3.4 and t < off then
				trail = 0
				local at, spin = kit.look(mid, go) * ANG(PI / 2, 0, 0), rng:NextNumber(0, TAU)
				local ring = hold(Forms.take("gyre2", rng:NextNumber() < 0.5 and WHITE or BLUE, NEON, 0.1))
				Forms.act(0.34, { ring }, function(_, k)
					local r = 4.4 * size * (1 + 0.45 * k)
					Forms.put(ring, at * ANG(0, spin - k * 3.4, 0), V(r, r * 1.4 * (1 - k), r))
					Forms.fade(ring, 0.1 + 0.9 * k)
				end)
				local g = kit.ground(mid, 12)
				if g then
					Forms.puff(g + UP * 0.6, -flat(go) * 6 + s1 * rng:NextNumber(-7, 7), rng:NextNumber(1.6, 2.6), SAND, { life = 0.5, tr = 0.25, up = 2.5 })
				end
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
				Fx.addShake(0.15, here(k))
				if k % 3 == 1 then
					Fx.heroSound(heroId, "x2", here(k))
				end
			end)
		end
		-- ВИХРЬ СОРВАЛСЯ: бур и кольца летят вперёд, растут и лопаются спиралью
		local hit, fly = last.t, 0.11
		local k = last.r / 6
		when(hit - fly * 0.5, function()
			if rig and rig.dead then
				return
			end
			local from = here()
			local len = Shapes.GyreThrow * math.max(1, k)
			local g0 = not steep and kit.ground(from + d * len + UP * 5, 20)
			local to = from + d * len
			to = g0 and V(to.X, math.max(to.Y, g0.Y + 3.4), to.Z) or to
			local go = (to - from).Unit
			local base = kit.look(Vector3.zero, go)
			local list = { hold(Forms.take("auger1", BLUE, NEON, 0)), hold(Forms.take("auger1", WHITE, NEON, 0)) }
			Forms.act(fly + 0.16, list, function(t)
				local u, out = ss(0, fly, t), ss(fly, fly + 0.16, t)
				local r = 5.8 * k * (0.5 + 0.5 * u) * (1 + 0.45 * out)
				local at = base * ANG(0, 0, -t * 40) + from + (to - from) * u * 0.8
				Forms.put(list[1], at, V(r, r, 11 * k * (1 - out) + 0.05))
				Forms.put(list[2], at, V(r * 0.8, r * 0.8, 11.6 * k * (1 - out) + 0.05))
			end)
			-- кольца одно за другим, каждое шире прошлого
			for i = 1, LOW and 3 or 6 do
				local ring = hold(Forms.take(i % 2 == 0 and "gyre2" or "gyre1", i % 3 == 0 and RED or i % 2 == 0 and WHITE or BLUE, NEON, 0))
				local far, turn = i / (LOW and 3 or 6), rng:NextNumber(0, TAU)
				Forms.act(0.44, { ring }, function(t)
					local u, out = Forms.over(ss(0, 0.18, t)), ss(0.16, 0.44, t)
					local r = (2.8 + 4.8 * far) * k * u * (1 + 0.2 * out) * (steep and 0.72 or 1)
					-- вниз: кольца расходятся вокруг героя, под полом их не видно
					local at = steep and here() + d * (1.5 - 4 * far) or from + (to - from) * far
					Forms.put(ring, base * ANG(PI / 2, 0, 0) * ANG(0, turn - t * 15, 0) + at, V(r, r * 2.1 * (1 - out) + 0.05, r))
				end, fly * far * 0.9)
			end
			-- лобовой прорыв: два длинных мазка по бокам лежат плашмя и сходятся в острие за целью
			local up = base.UpVector
			for i = -1, steep and -3 or 1, 2 do -- вниз их не рисуем: камера смотрит вдоль, и мазок лёг бы на весь экран
				local a, b = from + base.RightVector * i * 4.2 * k - go * 2.5 - up * 0.6, to + go * 5 * k + base.RightVector * i * 0.4 * k
				brush((a + b) * 0.5, (b - a).Unit, up, (b - a).Magnitude * 0.54, 1.7 * k, { color = i > 0 and RED or BLUE, dark = NAVY, life = 0.42, draw = 0.08, v = i > 0 and 2 or 1 })
			end
			when(fly * 0.5, function()
				cutBlocks({ { a = from, b = to, r = last.r } }, { { p = from, n = base.RightVector }, { p = from, n = base.UpVector } }, from, go, len, BLUE, fly * 0.4)
				local pop = steep and here() + d or to
				Light.flare(pop, 12 * k, WHITE, 0.22)
				Light.ripple(base * ANG(PI / 2, 0, 0) + pop, 1.5, 11 * k, 0.6, WHITE, 0.36, { bright = 1.8 })
				kit.light(pop, BLUE, 42, 6, 0.4)
				spray(pop, base.RightVector, base.UpVector, 24, 66, { WHITE, BLUE, BLUE, RED }, { push = -go * 0.2 })
				local at = debris(to, go, 22, 30)
				if at then
					Forms.cracks(at, 8, 8 * k, 1.5, INK, BLUE)
				end
				Fx.addShake(0.6, to)
				Fx.heroSound(heroId, "h2", to)
				stop(focus, 0.08, 8)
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
		if focus and (kind == "fang" or kind == "gyre") then
			Cine.dim(kind == "fang" and 0.4 or 0.3, wind + 0.3)
		end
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
