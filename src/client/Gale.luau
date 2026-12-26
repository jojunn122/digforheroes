-- ТРИ МЕЧА TAZO: Count to Three (trio) и Living Saw (saw).
-- Trio: счёт до трёх. ONE: белый меч, разрез сверху вниз. TWO: чёрный, поперёк. Оба остаются висеть в воздухе тонкими щелями:
-- пока горят, следующее нажатие продолжит счёт. THREE: меч в зубах бьёт тройным когтем, и все щели раскрываются разом.
-- Saw: герой свернулся в колесо, три клинка стали зубьями пилы. Она катится за героем, из-под неё бьют искры и крошка,
-- в конце он раскрывается и рубит крест-накрест.
-- Волна, зуб пилы и щель: формы из FxInkMesh. Позы в Dances, время ударов в SkillShapes.
return function(Fx, part, tween, Blade)
	local Gale = {}
	local kit, Forms, Cine, Light = Blade.kit, Fx.Forms, Fx.Cine, Fx.Light
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Shapes, Balance = require(Shared.SkillShapes), require(Shared.Balance)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local WHITE, INK, DUST, SAND, HOT = hex("FFFFFF"), hex("0B1210"), hex("D9C6A0"), hex("A88F66"), hex("FFB04A")
	-- цвет разреза: белый меч, чёрный (светится красным), меч из зубов. Неон светлеет сам, поэтому цвета густые
	local TONE = { hex("9DB4FF"), hex("FF2B48"), hex("4FD63A") }
	local DARK = { hex("2A3F8F"), hex("5C0A1C"), hex("12521F") }
	local LOW = kit.QUALITY < 1
	local HIDE = CF(0, 1e4, 0)
	local UP, PI, TAU, ss = Vector3.yAxis, math.pi, math.pi * 2, Forms.ss
	local GAP = Balance.HeroSkills.Tazo[1].gap -- сколько щель ждёт следующего нажатия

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
	-- БЛОКИ РАСКАЛЫВАЮТСЯ ПО ЛИНИИ РЕЗА: сначала светящаяся линия, а когда сервер сломал блок, две половины разъезжаются
	local cuts = {}
	local function cutBlocks(group, a, tone, wait, fly)
		local plots = workspace:FindFirstChild("Plots")
		local d, out = group[1].d, {}
		for _, plot in plots and plots:GetChildren() or {} do
			local folder = plot:FindFirstChild("Blocks")
			for _, q in folder and folder:GetChildren() or {} do
				if q:IsA("BasePart") and Shapes.hits(group, q.CFrame.Position, 1, false) then
					table.insert(out, { q = q, along = (q.CFrame.Position - a):Dot(d) })
				end
			end
		end
		table.sort(out, function(x, y)
			return x.along < y.along
		end)
		local len = (group[1].b - group[1].a).Magnitude
		for i = 1, math.min(#out, LOW and 9 or 26) do
			local q = out[i].q
			when(wait + math.clamp(out[i].along / len, 0, 1) * fly, function()
				if not q.Parent then
					return
				end
				-- ближайший к блоку разрез (у когтя их три) и ось, поперёк которой он делит блок
				local best, off, e
				for _, s in group do
					local n = q.CFrame:VectorToObjectSpace(s.across:Cross(d).Unit)
					local axis = math.abs(n.X) > math.max(math.abs(n.Y), math.abs(n.Z)) and Vector3.xAxis or math.abs(n.Y) > math.abs(n.Z) and Vector3.yAxis or Vector3.zAxis
					local y = q.CFrame:PointToObjectSpace(s.a):Dot(n) / n:Dot(axis)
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

	---------------------------------------------------------------------------
	-- ПУТЬ РАЗРЕЗА: откуда, куда летит, где повиснет щель. Над самой землёй волна идёт поверх неё, а не внутри
	local function path(s)
		local d = s.d
		local a = s.a - d * (s.near or 0) -- летит от самого героя, хотя блоки режет чуть дальше
		local len = (s.b - a).Magnitude
		local steep = d.Y < -0.7
		local far = math.clamp(s.far or 18, 6, len)
		local p = a + d * far
		local g = kit.ground(p + UP * 5, 24)
		if steep then
			p = g and V(p.X, math.max(p.Y, g.Y + 1.1), p.Z) or p
		else
			p -= d * 1.5
			g = g or kit.ground(p + UP * 5, 24)
			local high = math.min(5.4, kit.room(p, 12) * 0.55 + 1) -- в тоннеле ниже
			p = g and V(p.X, math.max(p.Y, g.Y + high), p.Z) or p
		end
		local go = not steep and (p - a).Magnitude > 1 and (p - a).Unit or d
		return a, go, len, p, steep
	end
	-- ось разреза, поправленная под настоящий путь волны. lean: вертикальный чуть наклонён, иначе со спины он виден с ребра
	local function plane(go, across, lean)
		local x = (across - go * across:Dot(go)).Unit
		return CFrame.fromAxisAngle(go, lean or 0):VectorToWorldSpace(x)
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

	-- ЩЕЛЬ В ВОЗДУХЕ. cf: середина, -Z вдоль щели, X к герою. half: половина длины, wide: насколько раскрывается, tone: 1|2|3
	-- wait: ждёт третьего удара столько секунд (nil: раскрывается сразу). Возвращает щель, open(delay) раскрывает её
	local marks = setmetatable({}, { __mode = "k" }) -- по герою: щели, которые ещё ждут
	local function mark(cf, half, wide, tone, o)
		o = o or {}
		local m = { cf = cf, half = half, at = not o.wait and (o.open or 0.05) or nil, t = 0, wide = wide, tone = tone }
		local rim, core = hold(Forms.take("rift1", TONE[tone], NEON, 0)), hold(Forms.take("rift1", WHITE, NEON, 0))
		local shine = not LOW and Light.line("glow", { bright = 1.3 }) or nil
		Forms.act((o.wait or 0) + 1.6, { rim, core, shine }, function(t)
			m.t = t
			local sink = o.sink and o.sink() or 0
			local grow = ss(0, 0.07, t)
			-- раскрылась за пару кадров и сразу сходится обратно в нитку
			local gape = m.at and ss(m.at, m.at + 0.05, t) * (1 - ss(m.at + 0.07, m.at + 0.36, t)) or 0
			-- время вышло или уже закрылась: сошлась к середине и пропала
			local gone = m.at and ss(m.at + 0.24, m.at + 0.42, t) or ss(o.wait, o.wait + 0.16, t)
			if gone >= 1 or o.rig and o.rig.dead then
				m.over = true
				return true
			end
			local L = half * 2 * grow * (1 + 0.4 * (m.at and ss(m.at, m.at + 0.06, t) or 0)) * (1 - gone) + 0.02
			-- ждёт: дрожит и к концу окна становится тоньше
			local left = o.wait and 1 - 0.55 * math.min(1, t / o.wait) or 1
			local thin = (0.2 + 0.05 * math.sin(t * 47 + tone)) * left * (1 + 2.2 * (1 - ss(0, 0.16, t)))
			local high = thin + wide * Forms.over(gape)
			local at = cf * CF(0, 0, L / 2) + V(0, sink, 0)
			Forms.put(rim, at, V(0.3 + 0.25 * gape, high * 1.1 + 0.1, L))
			Forms.put(core, at * CF(0.14 + 0.1 * gape, 0, -L * 0.04), V(0.3 + 0.25 * gape, high * (0.6 - 0.24 * gape), L * 0.92))
			if shine then
				local w = (1.5 + 2.6 * gape) * left
				Light.put(shine, at.Position, at * V(0, 0, -L), w, w, TONE[tone], 0.45, 0.45)
			end
		end)
		function m.open(delay)
			m.at = m.at or m.t + delay
		end
		return m
	end

	-- ВОЛНА РАЗРЕЗА: летит от героя вдоль go. x: куда смотрит её плоскость, R: размах, fly: сколько летит путь len
	local function wave(a, go, x, len, R, tone, fly, wait, fat)
		local rot = CFrame.fromMatrix(Vector3.zero, x, (-go):Cross(x), -go)
		local list = { hold(Forms.take("gale1", TONE[tone], NEON, 0)), hold(Forms.take("galeedge1", WHITE, NEON, 0)), not LOW and tone > 1 and hold(Forms.take("gale1", DARK[tone], SMOOTH, 0)) or nil }
		local stay = fly + 0.13
		Forms.act(stay, list, function(t)
			local u = math.min(1, t / fly)
			local out = ss(fly * 0.9, stay, t)
			local r = R * (0.55 + 0.45 * ss(0, 0.6, u)) * (1 + 0.12 * out)
			-- середина круга позади острого края: край идёт точно по пути
			local at = rot + a + go * (len * u + 5 * out - r * 0.75)
			local thick = R * (fat or 2.3) * (1 - out) + 0.02
			Forms.put(list[1], at, V(r * (1 - 0.25 * out), thick, r))
			Forms.put(list[2], at, V(r * 1.01 * (1 - 0.25 * out), thick * 1.25, r * 1.01))
			if list[3] then
				-- тёмный край позади: на светлом песке разрез не теряется
				Forms.put(list[3], at * CF(0, 0, r * 0.13), V(r * 1.04, thick * 0.3, r))
			end
		end, wait)
		-- тонкие нитки ветра по краям пути: видно, как далеко достал разрез
		for i = 1, LOW and 2 or 5 do
			local side = rng:NextNumber(-0.85, 0.85)
			local h = Light.line("solid", { bright = 1.4 })
			local from, late = a + x * side * R, rng:NextNumber(0, 0.03)
			Forms.act(fly + 0.2, { h }, function(t)
				local head, tail = ss(late, late + fly, t), ss(late + 0.05, fly + 0.18, t)
				local w = 0.16 * (1 - tail)
				Light.put(h, from + go * len * tail, from + go * len * head, 0.02, w, i % 2 == 0 and WHITE or TONE[tone], 0.6, 0.1)
			end, wait)
		end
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
	-- борозда на земле под разрезом: тёмная щель, на дне остывает свет
	local function scar(a, go, len, tone, wide)
		if math.abs(go.Y) > 0.75 then
			return
		end
		local steps = LOW and 3 or 5
		local f = flat(go)
		for i = 1, steps do
			local at = kit.ground(a + go * len * (i - 0.5) / steps + UP * 2, 20)
			if at then
				local turn, l = CFrame.lookAt(Vector3.zero, f) * ANG(0, 0, PI / 2), len / steps
				Forms.stay("rift1", at + UP * 0.07 + f * -l * 0.55, turn, V(0.16, wide, l * 1.15), INK, 1.9, { tr = 0.1 })
				Forms.stay("rift1", at + UP * 0.12 + f * -l * 0.5, turn, V(0.16, wide * 0.35, l), TONE[tone], 0.7, { mat = NEON })
			end
		end
	end

	---------------------------------------------------------------------------
	-- COUNT TO THREE. group: фигуры одного удара (одно нажатие), hit: через сколько секунд они бьют
	local FLY = Shapes.TrioHit[1]
	local LEAN = { 0.24, -0.08, 0 }
	local function strike(group, rig, hit, heroId, focus)
		local s, n = group[1], group[1].cut
		local a, go, len, p, steep = path(s)
		local reach = len + (n == 2 and 0 or 2)
		local r = s.claw and s.r or s.r * 0.45 -- когти: у босса одна широкая полоса, у игрока три тонкие
		local R = n == 3 and r * 2.6 or s.w * 1.05
		local x = plane(go, s.across, LEAN[n])
		local launch = hit - FLY
		local key = rig or "none"
		local list = marks[key] or {}
		marks[key] = list
		local sink = steep and sinker(rig, 2.5) or function()
			return 0
		end
		-- щель стоит поперёк взгляда: вдоль линии удара клинка
		local view, vx = go, x
		if steep then
			view = facing(go)
			local side = view:Cross(UP).Unit
			local up = side:Cross(view).Unit
			vx = plane(view, n == 1 and up or n == 2 and side or side * 0.84 + up * 0.54, LEAN[n])
			p += UP * 2.4
		end
		local function slit(at, along, half, wide, tone, o)
			local z = -along
			local side = z:Cross(-view).Unit
			return mark(CFrame.fromMatrix(at, -view, side, z), half, wide, tone, o)
		end

		if n < 3 then
			if steep then
				wave(p - view * 9, view, vx, 10, R, n, FLY, launch) -- в яму не видно: разрез падает на землю со стороны камеры
			else
				wave(a, go, x, reach, R, n, FLY, launch)
			end
			when(launch, function()
				cutBlocks(group, a, TONE[n], 0, FLY)
			end)
			when(launch + FLY * 0.6, function()
				-- новый счёт: старые щели, которых уже не дождались, не нужны
				if n == 1 then
					table.clear(list)
				end
				table.insert(list, slit(p, vx, n == 1 and 6 or 7.5, 1.05, n, { wait = GAP, rig = rig, sink = sink }))
			end)
			when(hit, function()
				Light.flare(p, 5.5, TONE[n], 0.16, { turn = n == 1 and PI / 2 or 0 })
				kit.light(p, TONE[n], 26, 2.6, 0.22)
				debris(steep and p or a + go * math.min(len, (p - a).Magnitude + 2), go, 7, 15)
				scar(a, go, len, n, 0.2)
				Fx.addShake(0.22, p)
				if focus then
					Cine.punch(n == 1 and -2.5 or 2.5)
				end
				Fx.heroSound(heroId, "h1", p)
			end)
			return
		end

		-- ТРИ: коготь. Плоскость каждого разреза стоит поперёк смещения между ними
		local slash = go:Cross(x).Unit
		if slash.Y < 0 then
			slash = -slash
		end
		local vslash = view:Cross(vx).Unit
		local claws = {}
		for i = -1, 1 do
			if steep then
				wave(p - view * 9 + vx * i * r * 1.9, view, vslash, 10, R, 3, FLY, launch + math.abs(i) * 0.015, 2)
			else
				wave(a + x * i * r * 2.1, go, slash, reach, R, 3, FLY, launch + math.abs(i) * 0.015, 2)
			end
			claws[i + 2] = vx * i * r * 1.15
		end
		when(launch, function()
			cutBlocks(group, a, TONE[3], 0, FLY)
		end)
		when(launch + FLY * 0.6, function()
			for i, off in claws do
				table.insert(list, slit(p + off, vslash, i == 2 and 8 or 6, 0.8, 3, { open = FLY * 0.4 + 0.02 * i, sink = sink }))
			end
			-- все щели, что ждали, раскрываются разом
			for _, m in list do
				m.open(FLY * 0.4)
			end
			marks[key] = nil
		end)
		when(hit, function()
			local alive = {}
			for _, m in list do
				if not m.over then
					table.insert(alive, m)
				end
			end
			Light.flare(p, 10, WHITE, 0.2)
			Light.ripple(function()
				return CFrame.lookAt(p + V(0, sink(), 0), p + view + V(0, sink(), 0)) * ANG(PI / 2, 0, 0)
			end, 1.5, 11, 0.7, TONE[3], 0.36, { bright = 1.8 })
			kit.light(p, TONE[3], 40, 6, 0.4)
			-- из каждой щели рвётся ветер её цвета: в обе стороны поперёк неё
			for _, m in alive do
				local along, side = -m.cf.ZVector, m.cf.YVector
				for k = 1, LOW and 3 or 8 do
					local q = m.cf.Position + along * rng:NextNumber(-0.8, 0.8) * m.half
					local v = (side * (k % 2 * 2 - 1) + along * rng:NextNumber(-0.3, 0.3) - view * rng:NextNumber(0, 0.4)).Unit
					Forms.fling("needle", q, v * rng:NextNumber(34, 70), V(0.2, 0.2, rng:NextNumber(2.4, 5)), k % 3 == 0 and WHITE or TONE[m.tone], { mat = NEON, g = 0, drag = 4.5, cf = kit.look(q, v), spin = 0.001, life = rng:NextNumber(0.22, 0.4) })
				end
			end
			if steep then
				-- из ямы бьёт свет: удар видно и над краем
				for i = 1, LOW and 3 or 6 do
					local h, at = Light.line("glow", { bright = 1.6 }), a + V(rng:NextNumber(-5, 5), -2, rng:NextNumber(-5, 5))
					local tall, wide = rng:NextNumber(10, 20), rng:NextNumber(1, 2.2)
					Forms.act(0.4, { h }, function(_, k)
						Light.put(h, at + UP * tall * k * 0.5, at + UP * tall * (1 - (1 - k) ^ 3), wide * (1 - k), wide * 0.5 * (1 - k), TONE[i % 3 + 1], 0.2 + 0.5 * k, 0.9)
					end)
				end
			end
			local g = debris(steep and p or a + go * math.min(len, (p - a).Magnitude + 2), go, 20, 26)
			if g then
				Forms.cracks(g, 7, 7, 1.4, INK, TONE[3])
			end
			scar(a, go, len, 3, 0.32)
			Fx.addShake(0.6, p)
			Fx.heroSound(heroId, "k1", p)
			if focus then
				task.delay(0.04, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.08)
					Cine.punch(7)
				end)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- LIVING SAW: колесо вокруг свернувшегося героя. Едет за ним, поэтому упёрлось в блок и грызёт его на месте
	local swings = {}
	local WHEEL = 5.1 -- радиус пилы в стадах: зона удара и тоннель в один блок
	local function wheel(c)
		local rig, w = c.rig, c.windT
		local R = WHEEL * math.clamp(rig.scale, 1, 1.5)
		local off = w + Shapes.SawTime -- раскрылся
		local list = {}
		for i = 1, 3 do
			table.insert(list, hold(Forms.take("tooth1", TONE[i], NEON, 0)))
			table.insert(list, hold(Forms.take("toothedge1", WHITE, NEON, 0)))
			table.insert(list, hold(Forms.take("sweep1", TONE[i], NEON, 0.45)))
		end
		table.insert(list, Light.hoop("solid", { bright = 1.5 }))
		-- там, где зубья грызут камень, всё время горит
		table.insert(list, Light.board("star", { bright = 2, z = 1.5 }))
		table.insert(list, Light.board("glow", { bright = 1.4, z = 1 }))
		local a, was, spark, groove, mid = 0, heart(rig), 0, 0, nil
		-- на сколько повернуть диск: прочь от взгляда камеры, пока он не виден хотя бы на три четверти. Сбоку поворот не нужен
		local tilt
		local function turned(at)
			local cam = workspace.CurrentCamera
			local look = CFrame.lookAt(Vector3.zero, flat(c.d)):VectorToObjectSpace(flat(at - (cam and cam.CFrame.Position or at)))
			local side = math.atan2(-look.X, math.abs(look.Z))
			return (side > 0 and -1 or 1) * math.clamp(1 - math.abs(side), 0, 0.85)
		end
		local go = c.d
		Forms.act(off + 0.14, list, function(t, _, dt)
			local now = heart(rig)
			if not now or rig.dancing ~= c.dance then
				return true
			end
			mid = now
			if was and (now - was).Magnitude > 0.05 and t > w then
				go = go:Lerp((now - was).Unit, math.min(1, dt * 10))
				go = go.Magnitude > 0.1 and go.Unit or c.d
			end
			local moved = was and (now - was).Magnitude or 0
			was = now
			local grow = Forms.over(ss(w * 0.5, w, t)) * (1 - ss(off, off + 0.13, t))
			a += dt * (12 + 20 * ss(w * 0.5, w + 0.1, t))
			if grow < 0.02 then
				for i = 1, 9 do
					Forms.put(list[i], HIDE, Vector3.one)
				end
				return
			end
			tilt = tilt or turned(mid)
			-- колесо стоит вдоль хода, но повёрнуто к камере: сзади иначе видно одно ребро
			local base = CFrame.lookAt(mid, mid + flat(c.d)) * ANG(0, tilt, 0) * ANG(0, 0, -PI / 2)
			local r = R * grow
			for i = 1, 3 do
				local at = base * ANG(0, -a - i * TAU / 3, 0)
				Forms.put(list[i * 3 - 2], at, V(r * 1.14, r * 3.2, r * 1.14))
				Forms.put(list[i * 3 - 1], at, V(r * 1.15, r * 3.4, r * 1.15))
				-- след за остриём: хвост дуги тянется назад по ходу
				Forms.put(list[i * 3], at * ANG(0, 0.62, 0), V(r, r, r))
			end
			Light.putHoop(list[10], base, r, 0.12 * grow, WHITE, 0.3)

			if t < w then
				return
			end
			-- ИСКРЫ И КРОШКА: летят из-под колеса назад фонтаном
			spark += dt
			groove += moved
			local step = LOW and 0.07 or 0.022
			local steep = go.Y < -0.6
			local side = flat(c.d):Cross(UP)
			local bite = mid + go * r * 0.8 - (steep and Vector3.zero or UP * r * 0.5)
			local hot = t < off and rng:NextNumber(0.7, 1.2) or 0
			Light.show(list[11], bite, 5.5 * hot, WHITE, hot > 0 and 0 or 1, rng:NextNumber(0, 1))
			Light.show(list[12], bite, 8 * hot, HOT, hot > 0 and 0.35 or 1)
			while spark > step do
				spark -= step
				local back = steep and (UP * 1.5 + side * rng:NextNumber(-0.7, 0.7) - flat(c.d) * rng:NextNumber(-0.5, 0.6)) or (-flat(go) + UP * rng:NextNumber(0.25, 1.1) + side * rng:NextNumber(-0.6, 0.6))
				local v = back.Unit * rng:NextNumber(30, 58)
				local from = steep and bite or mid - UP * r * 0.8 + side * rng:NextNumber(-0.6, 0.6)
				Forms.fling("needle", from, v, V(0.26, 0.26, rng:NextNumber(2.4, 5)), rng:NextNumber() < 0.3 and TONE[rng:NextInteger(1, 3)] or HOT, { mat = NEON, g = 60, cf = kit.look(from, v), spin = 0.001, life = rng:NextNumber(0.22, 0.42) })
				local g = kit.ground(bite + UP * 2, 12)
				if g and rng:NextNumber() < 0.7 then
					local color, mat = kit.stuff(g)
					Forms.fling("cobble" .. rng:NextInteger(1, 3), from, v * 0.6 + side * rng:NextNumber(-7, 7), rng:NextNumber(0.3, 0.8), color, { mat = mat, floor = g.Y, life = rng:NextNumber(0.45, 0.8) })
				end
			end
			if groove > 3 then
				groove = 0
				local g = kit.ground(mid, 12)
				if g then
					if not steep then
						local turn = CFrame.lookAt(Vector3.zero, flat(go)) * ANG(0, 0, PI / 2)
						Forms.stay("rift1", g + UP * 0.07 + flat(go) * -2, turn, V(0.16, 0.24, 4.4), INK, 1.8, { tr = 0.1 })
						Forms.stay("rift1", g + UP * 0.12 + flat(go) * -1.8, turn, V(0.16, 0.16, 4), HOT, 0.6, { mat = NEON })
					end
					Forms.puff(g + UP * 0.6, -flat(go) * 5 + side * rng:NextNumber(-5, 5), rng:NextNumber(1.4, 2.2), SAND, { life = 0.5, tr = 0.3, up = 2 })
				end
			end
		end)
	end

	local function saw(shapes, c, heroId, focus)
		local rig, d = c and c.rig, shapes[1].d
		local last = shapes[#shapes]
		local steep = d.Y < -0.7
		local function here(k)
			return rig and heart(rig) or (k and shapes[k] or last).a
		end
		for k = 1, #shapes - 1 do
			when(shapes[k].t, function()
				if rig and rig.dead then
					return
				end
				Fx.addShake(0.16, here(k))
				if k % 3 == 1 then
					Fx.heroSound(heroId, "x2", here(k))
				end
			end)
		end
		-- раскрылся: крест. Белый и чёрный накрест, меч из зубов поперёк
		local hit = last.t
		local function cross()
			local p = here() + (steep and facing(d) * 1.6 or d * 3.4)
			local g = kit.ground(p + UP * 4, 14)
			return g and V(p.X, math.max(p.Y, g.Y + 4), p.Z) or p
		end
		when(hit - 0.07, function()
			if rig and rig.dead then
				return
			end
			local p = cross()
			local go = steep and facing(d) or flat(d)
			local side = go:Cross(UP).Unit
			local up = side:Cross(go).Unit
			local k = last.r / 6.4
			local sink = steep and sinker(rig, 1.5) or nil
			for i, o in { { (up - side).Unit, 9.5, 1.05, 0.05 }, { (up + side).Unit, 9.5, 1.05, 0.07 }, { side, 11, 0.85, 0.15 } } do
				local along = o[1]
				mark(CFrame.fromMatrix(p + go * i * 0.2, -go, (-along):Cross(-go).Unit, -along), o[2] * k, o[3] * k, i, { open = o[4], sink = sink })
				wave(p - go * 2, go, along, 11 * k, 6.5 * k, i, 0.12, (i - 1) * 0.03 + 0.03, 1.8)
			end
			when(0.07, function()
				Light.flare(p, 11 * k, WHITE, 0.2)
				Light.ripple(CFrame.lookAt(p, p + go) * ANG(PI / 2, 0, 0), 2, 12 * k, 0.4, WHITE, 0.4, { bright = 1.8 })
				kit.light(p, HOT, 40, 6, 0.4)
				local at = debris(p, go, 22, 30)
				if at then
					Forms.cracks(at, 8, 8 * k, 1.5, INK, TONE[2])
				end
				for i = 1, LOW and 6 or 18 do
					local q = i / (LOW and 6 or 18) * TAU
					local v = (up * math.sin(q) + side * math.cos(q) - go * 0.25).Unit
					Forms.fling("needle", p + v * 1.5, v * rng:NextNumber(40, 75), V(0.2, 0.2, rng:NextNumber(2.5, 5)), i % 4 == 0 and WHITE or TONE[i % 3 + 1], { mat = NEON, g = 0, drag = 4.5, cf = kit.look(p, v), spin = 0.001, life = rng:NextNumber(0.24, 0.42) })
				end
				Fx.addShake(0.7, p)
				Fx.heroSound(heroId, "h2", p)
				if focus then
					task.delay(0.04, function()
						Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.09)
						Cine.punch(8)
					end)
				end
			end)
		end)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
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
		local tip = math.asin(math.clamp(-d.Y, -1, 1)) -- насколько удар смотрит вниз
		-- cut: которое это нажатие. У босса его нет: он рубит все три подряд
		rig:dance(kind, wind, d, { cut = s.claw and s.cut or nil, tip = tip })
		local c = { rig = rig, kind = kind, windT = wind, heroId = heroId, focus = focus, d = d, dance = rig.dancing }
		table.insert(swings, c)
		local function glint(joint, tone, at, size)
			when(at, function()
				if rig.dead or rig.dancing ~= c.dance then
					return
				end
				Forms.glint(function()
					local h = rig.frames[joint]
					return h and (h * CF(joint == "jaw" and V(-2.2, 0, 0) * rig.scale or V(0, 0, -(rig.edgeLen or 2.5) * rig.scale))).Position or stand.Position
				end, size * rig.scale, TONE[tone]:Lerp(WHITE, 0.5), 0.16)
			end)
		end
		if kind == "saw" then
			for i, joint in { "handR", "handL", "jaw" } do
				glint(joint, i, wind * 0.2 + i * 0.03, 2.2)
			end
			wheel(c)
			if focus then
				Cine.dim(0.3, wind + 0.35)
			end
			return
		end
		local n = s.cut
		glint(n == 1 and "handR" or n == 2 and "handL" or "jaw", n, wind * 0.55, n == 3 and 3.4 or 2.4)
		if n == 3 and focus then
			Cine.dim(0.42, wind + 0.4)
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
		if kind == "saw" then
			return saw(shapes, c, heroId, focus)
		end
		-- у босса три удара подряд, у игрока один: собираем фигуры по номеру удара
		local groups = {}
		for _, s in shapes do
			groups[s.cut] = groups[s.cut] or {}
			table.insert(groups[s.cut], s)
		end
		for _, group in groups do
			strike(group, c and c.rig, group[1].t, heroId, focus)
		end
	end

	function Gale.step(dt)
		stepCuts(dt)
	end
	return Gale
end
