-- UNDERTOW THROW (Selka), сжатый куб. Главная картинка: на земле чертится развёртка куба, шесть плит складываются в огромный куб со светящимися рёбрами,
-- он рывками ужимается до игральной кости. Стук трости, кость падает, и земля садится ровными ступенями.
-- ready: замах (чертёж), burst: куб, бросок и удар. Время ударов берём из фигур сервера: S.ShoalHold куб сжимается, S.ShoalFly кость летит.
-- Куб стоит по сторонам света, как блоки. Всё из ровных линий (Light) и двух форм: plate1 (плита из девяти плиток) и cube1 (кубик).
return function(Fx, kit, lib)
	local Cube = {}
	local Forms, Light, Cine, Drop = Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local ground, flatDir, alive, hand, ss, out3, hold, lie = lib.ground, lib.flatDir, lib.alive, lib.hand, lib.ss, lib.out3, lib.hold, lib.lie
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local UP, DOWN = V(0, 1, 0), V(0, -1, 0)
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, LILAC, ORCHID, VIOLET, NIGHT, INKY = hex("FFFAFF"), hex("E6CCFF"), hex("BE62FF"), hex("8A35F5"), hex("0B0416"), hex("050208")
	local STONE = hex("6A45B4") -- плиты под светом шва: ночью камень иначе сливается с землёй
	local LOW = kit.QUALITY < 1
	local PI = math.pi
	local rng = Random.new()
	local SIDES = { V(1, 0, 0), V(0, 0, 1), V(-1, 0, 0), V(0, 0, -1) }

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	-- взгляд камеры по земле, повёрнутый к ближайшей стороне света
	local function facing(rig)
		local cam = workspace.CurrentCamera
		local f = cam and flatDir(cam.CFrame.LookVector) or alive(rig) and flatDir(rig.frames.root.LookVector) or V(0, 0, -1)
		return math.abs(f.X) > math.abs(f.Z) and V(math.sign(f.X), 0, 0) or V(0, 0, f.Z > 0 and 1 or -1)
	end
	local function lines(n, o)
		local t = {}
		for i = 1, n do
			t[i] = Light.line("solid", o)
		end
		return t
	end
	local function join(...)
		local out = {}
		for _, t in { ... } do
			for _, h in t do
				table.insert(out, h)
			end
		end
		return out
	end
	local function hide(list)
		for _, h in list do
			Light.off(h)
		end
	end
	-- рёбра куба со стороной l у cf. hs: 12 линий
	local EDGES = {}
	for _, a in { -0.5, 0.5 } do
		for _, b in { -0.5, 0.5 } do
			table.insert(EDGES, { V(-0.5, a, b), V(0.5, a, b) })
			table.insert(EDGES, { V(a, -0.5, b), V(a, 0.5, b) })
			table.insert(EDGES, { V(a, b, -0.5), V(a, b, 0.5) })
		end
	end
	local function wire(hs, cf, l, w, color, tr)
		for i, e in EDGES do
			Light.put(hs[i], cf * (e[1] * l), cf * (e[2] * l), w, w, color, tr or 0)
		end
	end
	-- квадрат в плоскости XZ у cf, r: половина стороны. part: какая часть каждой стороны нарисована
	local function quad(hs, from, cf, r, w, color, tr, part)
		for i = 1, 4 do
			local a, b = SIDES[i] + SIDES[i % 4 + 1], SIDES[i % 4 + 1] + SIDES[(i + 1) % 4 + 1]
			local p, q = cf * (a * r), cf * (b * r)
			Light.put(hs[from + i - 1], p, p:Lerp(q, part or 1), w, w, color, tr or 0)
		end
	end
	-- квадратная волна: вылетела и истончилась
	local function ripple(cf, r0, r1, w, color, life, wait)
		local hs = lines(4, { bright = 1.8 })
		Forms.act(life, hs, function(_, k)
			quad(hs, 1, cf, r0 + (r1 - r0) * out3(k), w * (1 - k) ^ 1.3, color, k * k * 0.6)
		end, wait)
	end
	-- вещь у самой камеры меньше: не закрывает героя
	local function clear(pos, near, far)
		local cam = workspace.CurrentCamera
		return cam and math.clamp(((cam.CFrame.Position - pos).Magnitude - near) / (far - near), 0, 1) or 1
	end
	-- СВЕТЯЩИЕСЯ ШВЫ по земле: от квадрата наружу, только прямые углы, как стыки блоков
	local function seams(g, half, reach, life)
		local step = LOW and 1 or 0.66
		for _, d in SIDES do
			local t = V(-d.Z, 0, d.X)
			for u = -step, step, step do
				if LOW and u ~= 0 then
					continue
				end
				local at, way = g + d * half + t * (u * half) + V(0, 0.12, 0), d
				local turn = u == 0 and (rng:NextNumber() < 0.5 and 1 or -1) or math.sign(u)
				for q = 1, 3 do
					local l = reach * (q == 2 and 0.24 or 0.42) * rng:NextNumber(0.75, 1.1)
					local to = at + way * l
					local w = 0.34 - q * 0.07
					Forms.stay("cube1", (at + to) / 2, CFrame.lookAt(Vector3.zero, way), V(w, 0.08, l + w), q == 1 and WHITE or q == 2 and LILAC or ORCHID, life * rng:NextNumber(0.8, 1), { grow = 0.06, wait = (q - 1) * 0.05, mat = NEON })
					at = to
					way = q == 1 and t * turn or d
				end
			end
		end
	end

	-- живой свет: едет за вещью. put(место, сила), вернётся сам вместе со списком Forms.act
	local function lamp(range)
		local p = lib.part(Vector3.one * 0.1, CF(0, 1e4, 0), WHITE, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = ORCHID, range, 0
		l.Parent = p
		return { give = function()
			p:Destroy()
		end, put = function(pos, power, color)
			p.CFrame, l.Brightness, l.Color = CF(pos), power, color or ORCHID
		end }
	end

	-- где встанет куб: место на земле, сторона, куда от экрана
	local function place(s, rig, k)
		local g, f = ground(s.a), facing(rig)
		local L = 8.4 * k
		if alive(rig) then
			local me = rig.frames.root * Vector3.zero
			local need = L / 2 + 1.9 * rig.scale
			local d = V(g.X - me.X, 0, g.Z - me.Z)
			if math.max(math.abs(d.X), math.abs(d.Z)) < need then
				-- бьём себе под ноги: куб меньше и встаёт за героем, если смотреть с экрана
				L = 6 * k
				need = L / 2 + 1.7 * rig.scale
				local along = d:Dot(f)
				g = V(g.X, g.Y, g.Z) + f * math.max(0, need - along)
			end
		end
		return { g = g, f = f, L = L, k = k }
	end

	-- ПЛИТЫ. Q: середина куба, L: сторона, a: насколько сложены стенки 0..1, b: крышка, wall: эта стенка встаёт из земли (герой стоит на её развёртке).
	-- out(i, cf): куда поставить плиту i. Рёбра считаются тут же: каждая плита отдаёт свои
	local function fold(Q, L, f, a, b, wall, out, edge)
		local h = L / 2
		out(1, Q * CF(0, -h, 0))
		local n = 0
		local function line(p, q)
			n += 1
			edge(n, Q * p, Q * q)
		end
		local a0, b0 = a * PI / 2, b * PI / 2
		-- дальняя от экрана стенка первая: на ней крышка
		local x = f
		for i = 1, 4 do
			local t = V(-x.Z, 0, x.X)
			local hinge, v, nrm = x * h - V(0, h, 0), x * math.cos(a0) + UP * math.sin(a0), UP * math.cos(a0) - x * math.sin(a0)
			if wall and x:Dot(wall) > 0.5 then
				hinge, v, nrm = hinge - V(0, L * (1 - a), 0), UP, -x
			end
			local function board(root, dir, up)
				return CFrame.fromMatrix(root + dir * h, up:Cross(dir), up, dir)
			end
			out(1 + i, Q * board(hinge, v, nrm))
			local e = hinge + v * L
			line(x * h - V(0, h, 0) + t * h, x * h - V(0, h, 0) - t * h) -- у земли
			line(e + t * h, e - t * h) -- верхний край
			line(hinge + t * h, e + t * h) -- бок
			if i == 1 then
				-- крышка: продолжает стенку и складывается следом
				local v2 = v * math.cos(b0) + nrm * math.sin(b0)
				local n2 = nrm * math.cos(b0) - v * math.sin(b0)
				out(6, Q * board(e, v2, n2))
				if b < 1 then
					local e2 = e + v2 * L
					line(e2 + t * h, e2 - t * h)
					line(e + t * h, e2 + t * h)
					line(e - t * h, e2 - t * h)
				else
					n += 3
				end
			end
			if a < 1 then
				-- пока открыт, у стенки виден и второй бок
				edge(15 + i, Q * (hinge - t * h), Q * (e - t * h))
			end
			x = t
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: темнеет, под целью чертится развёртка куба
	function Cube.ready(c, s, wind, heroId, feet, focus)
		local rig = c.rig
		local k = math.clamp(s.r / 6.5, 0.8, 2)
		local box = place(s, rig, k)
		c.box = box
		local L, f = box.L, box.f
		local base = lie(box.g, wind)
		if focus then
			Cine.night(0.85, wind + 0.4)
		end
		Fx.heroSound(heroId, "k1", feet, 1.1)
		-- шесть квадратов: середина, четыре стороны, крышка дальше всех от экрана. { откуда, куда, когда началась }
		local h, plan = L / 2, {}
		for i, d in SIDES do
			local t = V(-d.Z, 0, d.X)
			table.insert(plan, { d * h - t * h, d * h + t * h, 0.05 * i })
			table.insert(plan, { d * h - t * h, d * (h + L) - t * h, 0.3 })
			table.insert(plan, { d * h + t * h, d * (h + L) + t * h, 0.3 })
			table.insert(plan, { d * (h + L) - t * h, d * (h + L) + t * h, 0.48 })
			if d:Dot(f) > 0.5 then
				table.insert(plan, { d * (h + L) - t * h, d * (h + L * 2) - t * h, 0.56 })
				table.insert(plan, { d * (h + L) + t * h, d * (h + L * 2) + t * h, 0.56 })
				table.insert(plan, { d * (h + L * 2) - t * h, d * (h + L * 2) + t * h, 0.68 })
			end
		end
		local hs = lines(#plan, { bright = 2 })
		local wash = Light.card("soft_glow")
		Forms.act(wind + 0.06, join(hs, { wash }), function(t)
			if not alive(rig) then
				return true
			end
			local q = math.min(1, t / wind)
			local cf = CF(base.p + V(0, 0.24, 0))
			for i, e in plan do
				local go = out3((q - e[3]) / 0.3)
				if go > 0 then
					local w = 0.15 * k * (1 + 0.8 * (1 - go))
					Light.put(hs[i], cf * e[1], cf * e[1]:Lerp(e[2], go), w, w, WHITE:Lerp(ORCHID, i % 2 == 0 and go * 0.55 or 0), 0)
				end
			end
			Light.putCard(wash, cf * Light.FLAT, L * 1.9, L * 1.9, VIOLET, 1 - 0.55 * q, 1)
			Fx.keepGlow(0.25 * q, base.p)
			if focus then
				Cine.squeeze(0.35 * q * (1 - ss(0.9, 1, q)))
			end
		end)
	end

	---------------------------------------------------------------------------
	-- УДАР КОСТИ: рамки тяжести падают с неба одна за другой, каждая вдавливает свою ступень.
	-- at: дно, куда упала кость, top: высота земли вокруг ямы. Зовут за LEAD до удара: столб уже стоит, когда кость влетает
	local LEAD, GAP = 0.15, 0.07
	local DEPTH = { [0] = 4.6, 2.7, 0.9 } -- на сколько садится ступень: середина глубже всех
	local function smash(at, top, r, k, rig, heroId, focus, color, mat)
		local half = r * 0.92
		local face = V(at.X, top + 0.3, at.Z)
		local flat = CF(face)
		-- 1. рамки: самая широкая первой
		for i = 1, 3 do
			local hs = lines(4, { bright = 2.4 })
			local w = half * (4 - i) / 3
			local low = DEPTH[3 - i] * k - 0.4
			Forms.act(LEAD + 0.2, hs, function(t)
				if t < LEAD then
					local y = 32 * k * (1 - (t / LEAD) ^ 2)
					quad(hs, 1, flat + V(0, y, 0), w, (0.22 + 0.05 * i) * k, i == 3 and WHITE or LILAC, 0.5 * (1 - t / LEAD))
				else
					local q = (t - LEAD) / 0.2
					quad(hs, 1, flat - V(0, low * out3(q * 2.5), 0), w, 0.55 * k * (1 - q), WHITE, 0)
				end
			end, (i - 1) * GAP)
			task.delay(LEAD + (i - 1) * GAP, function()
				Fx.addShake(0.3 + 0.15 * i, at)
				Fx.heroSound(heroId, i == 3 and "h2" or "g2", at, 1.25 - 0.2 * i)
			end)
		end
		-- 2. столб тяжести: четыре отвесные линии по углам, внутри вниз летят нити
		local posts = lines(4, { bright = 2 })
		Forms.act(0.78, posts, function(t)
			local a, b = ss(0, 0.12, t), ss(0.42, 0.78, t)
			for i, h in posts do
				local p = flat * ((SIDES[i] + SIDES[i % 4 + 1]) * half)
				Light.put(h, p + V(0, 38 * k * (1 - a), 0), p + V(0, 38 * k, 0), 0.22 * k * (1 - b), 0.05, WHITE, 0, 1)
			end
		end)
		for i = 1, LOW and 9 or 30 do
			local soft = i % 3 == 0
			local h = Light.line(soft and "glow" or "solid", { bright = 1.8 })
			local p = face + V((rng:NextInteger(0, 10) / 5 - 1) * half * 0.92, 0, (rng:NextInteger(0, 10) / 5 - 1) * half * 0.92)
			local len, fat = rng:NextNumber(9, 20) * k, (soft and 1.1 or 0.16) * k
			Forms.act(0.26, { h }, function(_, q)
				local y = (38 * k + len) * (1 - q ^ 1.4) - len
				Light.put(h, p + V(0, math.max(0, y), 0), p + V(0, math.max(0, y + len), 0), fat, fat * 0.3, soft and VIOLET or i % 2 == 0 and LILAC or ORCHID, 0, 1)
			end, 0.55 * (i - 1) / (LOW and 9 or 30))
		end
		-- 3. ступени: ровные плитки держит столб тяжести, рамка вдавливает своё кольцо. Столб погас, и они рушатся на дно
		local n = LOW and 3 or 5
		local mid, c = (n + 1) / 2, half * 2 / n
		local cam = workspace.CurrentCamera
		local eye = cam and cam.CFrame.Position or at + V(0, 9, 14)
		for i = 1, n do
			for j = 1, n do
				local ring = math.max(math.abs(i - mid), math.abs(j - mid)) * (n == 3 and 2 or 1)
				local pos = V(at.X + (i - mid) * c, top, at.Z + (j - mid) * c)
				if alive(rig) then
					local me = rig.frames.root * Vector3.zero
					local d = V(pos.X - me.X, 0, pos.Z - me.Z)
					-- под героем и между ним и экраном плиток нет
					if d.Magnitude < c * 0.5 + 1.4 or d.Magnitude < 8 and d:Dot(flatDir(eye - me)) > 0.5 then
						continue
					end
				end
				local hit = LEAD + (2 - ring) * GAP
				local fall = 0.95 + 0.05 * (2 - ring) + rng:NextNumber(0, 0.08)
				local thick = 1.5 * k
				local floor, y, v = nil, 0, 0
				local body, lit = hold("cube1", color:Lerp(STONE, 0.45), mat), hold("cube1", WHITE, NEON)
				local shade = 0.1 * ((i + j) % 2)
				Forms.act(1.5, { body, lit }, function(t, _, dt)
					if t < hit - 0.05 then
						return
					end
					if not floor or t < fall then
						-- блоки под плиткой уже сломаны или ещё целы: на целых она лежит сверху
						floor = ground(V(pos.X, top - 3.4, pos.Z)).Y
						floor = math.min(floor, ground(pos).Y)
						if ground(pos).Y > top - 1 then
							floor = ground(pos).Y
						end
					end
					local rest = math.max(top - DEPTH[ring] * k, floor + (0.25 + 0.45 * ring) * k)
					if t < fall then
						-- вздулась и просела под рамкой
						y = rest + (top + 1.1 * k - rest) * (1 - out3((t - hit) / 0.09))
						if t < hit then
							y = top + 1.1 * k * ss(hit - 0.05, hit, t)
						end
					else
						v += 90 * dt
						y = math.max(floor + 0.2, y - v * dt)
					end
					local s = 1 - ss(1.2, 1.5, t)
					Forms.put(body, CF(pos.X, y - thick / 2, pos.Z), V(c * 0.94 * s, thick * s, c * 0.94 * s))
					Forms.paint(body, color:Lerp(STONE, 0.45):Lerp(NIGHT, 0.25 + shade))
					-- щели между плитками светятся и остывают
					Forms.put(lit, CF(pos.X, y - 0.42 * k, pos.Z), V(c * s, 0.16 * k * s, c * s))
					Forms.paint(lit, WHITE:Lerp(VIOLET, ss(hit + 0.05, hit + 0.4, t)))
				end)
			end
		end
		-- 4. ГЛАВНЫЙ МИГ: последняя рамка дошла до дна
		task.delay(LEAD + GAP * 2, function()
			local up = V(at.X, math.max(at.Y + 1, top - DEPTH[0] * k + 1), at.Z)
			Light.flare(up, 17 * k, VIOLET, 0.36)
			ripple(flat, half * 0.7, half * 2.7, 1.1 * k, WHITE, 0.55)
			ripple(flat + V(0, 0.3, 0), half * 0.6, half * 1.9, 0.7 * k, ORCHID, 0.66, 0.07)
			local shine, jet, lamp1 = Light.line("glow", { bright = 2.4 }), Light.line("glow", { bright = 1.5, z = -0.5 }), lamp(46)
			Forms.act(0.5, { shine, jet, lamp1 }, function(_, q)
				local w, high = (1 - q) ^ 1.7, 38 * k
				Light.put(jet, up - V(0, 6, 0), up + V(0, high, 0), 13 * k * w, 13 * k * w, VIOLET, 0.05)
				Light.put(shine, up - V(0, 4, 0), up + V(0, high, 0), 4.6 * k * w, 4.6 * k * w, WHITE, 0)
				lamp1.put(face + V(0, 4, 0), 8 * w, LILAC)
			end)
			local wash = Light.card("soft_glow")
			Forms.act(0.55, { wash }, function(_, q)
				local z = half * (2.4 + 4 * out3(q))
				Light.putCard(wash, (flat + V(0, 0.15, 0)) * Light.FLAT, z, z, VIOLET, 0.25 + 0.75 * q, 1.2)
			end)
			seams(V(at.X, top, at.Z), half * 1.08, r * 1.7, 1.7)
			-- кубики земли подпрыгнули и тут же рухнули: тяжесть здесь впятеро больше
			for i = 1, LOW and 7 or 20 do
				local a = i * 2.4
				local d = V(math.cos(a), 0, math.sin(a))
				Forms.fling("cube1", face + d * half * rng:NextNumber(0.6, 1.1) + V(0, 0.6, 0), d * rng:NextNumber(6, 24) + V(0, rng:NextNumber(38, 66), 0), rng:NextNumber(0.5, 1.3) * k, color:Lerp(STONE, 0.3), { mat = mat, g = 190, floor = top + 0.2, life = rng:NextNumber(0.8, 1.1) })
			end
			lib.sparks(face + V(0, 1, 0), LOW and 10 or 34, 46, 0.24)
			Forms.act(0.6, {}, function()
				if not LOW or rng:NextNumber() < 0.4 then
					lib.motes(face + V(rng:NextNumber(-half, half), 0.4, rng:NextNumber(-half, half)), LOW and 1 or 3)
				end
			end)
			lib.nudge(face, 1, 0.1, focus)
			Fx.heroSound(heroId, "x1", at)
		end)
	end

	---------------------------------------------------------------------------
	function Cube.burst(shapes, c, heroId, focus)
		local s, b = shapes[1], shapes[2]
		local rig = c and c.rig
		local k = math.clamp(b.r / 7.5, 0.8, 2)
		local box = c and c.box or place(s, rig, k)
		local L0, f, g = box.L, box.f, box.g
		local color, mat = kit.stuff(g)
		local HOLD = b.go or S.ShoalHold
		local FLY = b.t - HOLD
		if focus then
			Cine.night(0.85, b.t + 1.1)
			Cine.hold(7, HOLD)
		end
		-- земля вырвана
		Fx.heroSound(heroId, "l1", g)
		Fx.heroSound(heroId, "g2", g, 0.9)
		lib.nudge(g, 0.5, 0.04, focus)
		ripple(CF(g + V(0, 0.3, 0)), L0 * 0.5, L0 * 1.35, 0.5 * k, WHITE, 0.4)
		kit.light(g + V(0, 3, 0), ORCHID, 26, 4, 0.5)
		for i = 1, LOW and 5 or 12 do
			local a = i * 2.4
			local d = V(math.cos(a), 0, math.sin(a))
			Forms.fling("cube1", g + d * L0 * 0.62 + V(0, 0.5, 0), d * rng:NextNumber(5, 14) + V(0, rng:NextNumber(16, 30), 0), rng:NextNumber(0.35, 0.8) * k, color:Lerp(NIGHT, 0.2), { mat = mat, g = 70, floor = g.Y + 0.2, life = rng:NextNumber(0.6, 0.9) })
		end

		-- стенка, на развёртке которой стоит герой, встаёт из земли, а не откидывается
		local wall
		if alive(rig) then
			local d = rig.frames.root * Vector3.zero - g
			for _, x in SIDES do
				local t = V(-x.Z, 0, x.X)
				if d:Dot(x) > 0 and d:Dot(x) < L0 * 1.5 + 1.5 and math.abs(d:Dot(t)) < L0 / 2 + 1.5 then
					wall = x
				end
			end
		end

		-- время: сложился, три рывка, тишина
		local SHUT = HOLD * 0.3
		local AT, SIZE = { HOLD * 0.4, HOLD * 0.555, HOLD * 0.7 }, { 1, 0.66, 0.4, 0.2 }
		local JERK = 0.1
		local QUIET = AT[3] + JERK + 0.03
		local roof = math.max(3, kit.room(g + V(0, 1, 0), 24))
		local high = math.min(7 * k, roof - 1.8) -- на какой высоте повиснет кость
		local P, L, Q = g + V(0, L0 / 2 + 0.2, 0), L0, CF(g)
		local sink = 0
		local land, from

		local plates, sheets = {}, {}
		for i = 1, 6 do
			plates[i] = hold("plate1", color, mat)
			sheets[i] = hold("cube1", VIOLET, NEON)
		end
		local glow, orbit = lamp(24 * k), lines(8, { bright = 1.8 })
		local palm = lines(12, { bright = 2 }) -- маленький куб в ладони: она сжимает его, большой повторяет
		local core = hold("cube1", INKY, SMOOTH)
		local rim = lines(19, { bright = 2.2, z = 0.12 })
		local clamp, clampOn = lines(12, { bright = 1.8 }), false
		local halo, tail, plumb = Light.board("glow", { bright = 1.2, z = -1 }), Light.line("solid", { bright = 1.6, z = -0.2 }), Light.line("solid", { bright = 2 })
		local mark = lines(LOW and 8 or 12, { bright = 2 })
		local shut = false
		Forms.act(b.t + 0.02, join(plates, sheets, rim, clamp, mark, orbit, palm, { core, halo, tail, plumb, glow }), function(t, _, dt)
			-- СТОРОНА И ПОВОРОТ: каждый рывок короче и с поворотом на четверть
			local size, turn, flash = SIZE[1], CF(), 0
			for i, at in AT do
				local e = Forms.over(math.clamp((t - at) / JERK, 0, 1))
				if t > at then
					size = SIZE[i] + (SIZE[i + 1] - SIZE[i]) * e
					flash = math.max(flash, 1 - (t - at) / 0.22)
					local q = PI / 2 * e
					turn = (i == 1 and ANG(0, q, 0) or i == 2 and ANG(q, 0, 0) or ANG(0, 0, q)) * turn
				elseif t > at - 0.07 then
					-- перед рывком дрожит
					turn = ANG(rng:NextNumber(-1, 1) * 0.012, 0, rng:NextNumber(-1, 1) * 0.012) * turn
				end
			end
			L = L0 * size
			-- МЕСТО: стоит на земле, с рывками поднимается. Герой провалился в яму: опускается за ним
			if alive(rig) and t < HOLD then
				local me = rig.frames.torso * Vector3.zero
				if V(me.X - g.X, 0, me.Z - g.Z).Magnitude < 9 then
					sink = math.max(sink, sink + (math.max(0, g.Y - me.Y + 2.5) - sink) * math.min(1, dt * 6))
				end
			end
			local lift = ss(AT[1], AT[3] + JERK, t)
			local y = (L0 / 2 + 0.25) * (1 - lift) + high * lift - sink * lift
			P = V(g.X, g.Y + y, g.Z)
			if t >= HOLD then
				if not land then
					-- прицел запоминается в момент броска
					local aim = rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or b.a
					if alive(rig) then
						-- бьём себе под ноги: кость падает рядом с героем, а не в него
						local me = rig.frames.root * Vector3.zero
						local d = V(aim.X - me.X, 0, aim.Z - me.Z)
						if d.Magnitude < 3.2 then
							aim = V(me.X, aim.Y, me.Z) + f * 3.2
						end
					end
					land, from = ground(aim), P
					-- яма уже есть: столб и ступени стоят от её краёв, а не со дна
					local near = V(land.X - g.X, 0, land.Z - g.Z).Magnitude < s.r + 3
					local top = near and math.clamp(g.Y, land.Y, land.Y + 9) or land.Y
					task.delay(math.max(0, FLY - LEAD), smash, land, top, b.r, k, rig, heroId, focus, color, mat)
					Fx.heroSound(heroId, "k2", from)
					Light.flare(from, 5 * k, VIOLET, 0.2, { long = 0.6 })
					if alive(rig) then
						-- стук трости
						local tip = ground(hand(rig, "R", 1.6))
						ripple(CF(tip + V(0, 0.2, 0)), 0.4, 3.4 * rig.scale, 0.28, WHITE, 0.34)
						Light.flare(tip + V(0, 0.3, 0), 3.4 * rig.scale, VIOLET, 0.2, { long = 0.5 })
					end
					if focus then
						Cine.punch(5)
					end
				end
				local q = math.min(1, (t - HOLD) / FLY)
				P = from:Lerp(land + V(0, L * 0.6, 0), q ^ 2.6)
				turn = ANG(q * 5, 0, q * 3) * turn
			end
			-- встала на угол и медленно вертится
			local tip = ss(QUIET, QUIET + 0.12, t)
			Q = CF(P) * ANG(0, t * 1.4 * tip, 0) * ANG(0.6155 * tip, 0, PI / 4 * tip) * turn

			-- ПЛИТЫ
			local a = out3(t / (SHUT * 0.62)) ^ 2
			a = a * 0.86 + 0.14 * math.clamp((t - SHUT * 0.45) / (SHUT * 0.3), 0, 1) ^ 2
			local lid = math.clamp((t - SHUT * 0.4) / (SHUT * 0.6), 0, 1) ^ 2
			local dark = ss(AT[1], AT[3], t)
			local whole = size > SIZE[4] * 1.4 -- мельче плиты не нужны: остаётся чёрная кость
			local tone = color:Lerp(STONE, 0.5):Lerp(NIGHT, 0.05 + 0.7 * dark)
			local heat = VIOLET:Lerp(WHITE, math.clamp(flash, 0, 1) * 0.9)
			if whole then
				for _, h in ipairs(plates) do
					Forms.paint(h, tone)
				end
				for _, h in ipairs(sheets) do
					Forms.paint(h, heat)
				end
			end
			local small = clear(P, 6, 11)
			local w = 0.15 * k * (0.75 + 0.5 * flash) * (0.55 + 0.45 * small)
			hide(rim)
			fold(Q, L, f, math.min(1, a), lid, wall, function(i, cf)
				local z = whole and L or 0.05
				local spot = whole and cf or CF(P)
				Forms.put(plates[i], spot, V(z, z, z))
				Forms.put(sheets[i], spot, V(z * 0.97, z * 0.03, z * 0.97))
			end, function(i, p, q)
				Light.put(rim[i], p, q, w, w, WHITE:Lerp(LILAC, 0.5 * (1 - flash)), 0)
			end)
			-- внутри чернота, чтобы сквозь щели не было видно насквозь
			local inner = t < SHUT and 0.02 or L * (whole and 0.9 or 1)
			Forms.put(core, Q, Vector3.one * math.max(0.02, inner))

			-- ТИСКИ: рамка-куб налетает снаружи на каждом рывке
			local on
			for i, at in AT do
				local q = (t - at + 0.05) / (JERK + 0.04)
				if q > 0 and q < 1 then
					on = true
					local far = L0 * SIZE[i] * 1.9
					wire(clamp, Q, far + (L * 1.03 - far) * q ^ 1.6, 0.12 * k, i == 3 and WHITE or ORCHID, 0.75 * (1 - q))
				end
			end
			if clampOn and not on then
				hide(clamp)
			end
			clampOn = on

			-- СВЕТ вокруг
			Light.show(halo, P, L * (1.9 + 0.9 * flash) + 1.2 * k, VIOLET, 0.55 - 0.35 * flash, 0)
			Fx.keepGlow(0.25 + 0.25 * flash, P)
			if t >= SHUT and not shut then
				shut = true
				Fx.heroSound(heroId, "c1", P, 0.75)
				ripple(CF(g + V(0, 0.35, 0)), L0 * 0.5, L0 * 1.15, 0.4 * k, ORCHID, 0.35)
				lib.nudge(P, 0.35, 0.03, focus)
			end

			glow.put(P + V(0, L * 0.5 + 1.5, 0) - f * (L * 0.5 + 2), 2.2 + 5 * flash, flash > 0.3 and LILAC or ORCHID)
			if alive(rig) and t < HOLD then
				local z = (0.35 + 1.15 * (size - SIZE[4]) / (1 - SIZE[4])) * rig.scale * math.min(1, t / 0.08)
				wire(palm, CF(hand(rig, "L", 1.6) + V(0, 0.55 * rig.scale + z * 0.5, 0)) * (Q.Rotation), z, 0.07 * rig.scale * (1 + flash), WHITE:Lerp(ORCHID, 0.4 * (1 - flash)), 0)
			else
				hide(palm)
			end
			-- вокруг кости два квадрата, как кольца волчка
			local whirl = ss(QUIET - 0.04, QUIET + 0.1, t) * (t < HOLD and 1 or 1 - ss(HOLD, HOLD + 0.12, t))
			if whirl > 0 then
				quad(orbit, 1, CF(P) * ANG(0.5, 0, 0.3) * ANG(0, t * 7, 0), L * (2.6 - 1.2 * whirl), 0.09 * k, ORCHID, 1 - whirl)
				quad(orbit, 5, CF(P) * ANG(-0.7, 0, 0.9) * ANG(0, -t * 5, 0), L * (3.4 - 1.5 * whirl), 0.07 * k, LILAC, 1 - whirl)
			else
				hide(orbit)
			end

			-- ТИШИНА: отвесная линия и чертёж ступеней там, куда упадёт
			local still = ss(QUIET, QUIET + 0.1, t)
			if t >= HOLD then
				local q = math.min(1, (t - HOLD) / FLY)
				Light.put(tail, from:Lerp(P, math.max(0, q - 0.8)), P, 0.1, 1.7 * k, VIOLET, 1, 0.15)
				Light.put(plumb, from:Lerp(P, math.max(0, q - 0.6)), P, 0.03, 0.7 * k, WHITE, 0.6, 0)
			end
			if still > 0 then
				local aim = land
				if not aim then
					aim = ground(rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or b.a)
					Light.put(plumb, P, P:Lerp(aim, still), 0.05, 0.05, LILAC, 0.1)
				end
				local half = b.r * 0.92
				for i = 1, #mark / 4 do
					local go = out3((t - QUIET - 0.03 * i) / 0.14)
					quad(mark, i * 4 - 3, CF(aim + V(0, 0.28, 0)), half * i / (#mark / 4), 0.11 * k, i % 2 == 0 and ORCHID or WHITE, 0, math.max(0.001, go))
				end
			end
			if focus then
				Cine.squeeze(t < HOLD and 0.25 * lift + 0.45 * still or 0)
			end
		end)
		-- рывки: блик, искры, звон всё выше
		for i, at in AT do
			task.delay(at, function()
				Light.flare(P, (8 - i) * k * (0.5 + 0.5 * clear(P, 7, 15)), VIOLET, 0.2, { long = 0.8 })
				Fx.heroSound(heroId, "c1", P, 0.8 + 0.25 * i)
				lib.sparks(P, LOW and 4 or 10, 14 + 6 * i, 0.18)
				lib.nudge(P, 0.25 + 0.1 * i, 0.025, focus)
				if alive(rig) then
					Light.flare(hand(rig, "L", 1.7), 2.2 * rig.scale, VIOLET, 0.16, { long = 0.4 })
				end
			end)
		end
	end

	return Cube
end
