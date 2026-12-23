-- UNDERTOW THROW (Selka), каменный куб. Главная картинка: Selka выдёргивает клинок, из пола вырывает настоящие камни, их тянет в одну точку, они сбиваются в ком.
-- Тяжесть сминает ком в тёсаный куб. Он вгоняет клинок обратно рывками, и на каждом куб меньше, плотнее и темнее. Щелчок до упора: куб падает как гора, плиты земли валятся внутрь.
-- ready: замах, burst: камни, куб, бросок и удар. Время ударов берём из фигур сервера: S.ShoalHold куб сжимается (рывки в S.ShoalCrush), S.ShoalFly куб летит.
-- Камень всегда цвета того места, откуда вырван. Фиолетовый тут только свет тяжести: в трещинах, вокруг куба и на клинке.
-- Формы из FxGravityMesh: gem1..14 (куски, из которых сложен куб), stone1..3 (камни), flag1..3 (плиты земли).
return function(Fx, kit, lib)
	local Cube = {}
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local ground, flatDir, alive, hand, ss, out3, hold = lib.ground, lib.flatDir, lib.alive, lib.hand, lib.ss, lib.out3, lib.hold
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local UP = V(0, 1, 0)
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, LILAC, ORCHID, VIOLET, NIGHT, INKY = hex("FFFAFF"), hex("E6CCFF"), hex("BE62FF"), hex("8A35F5"), hex("0B0416"), hex("050208")
	local COAL = hex("1C1428") -- камень, сжатый до предела
	local LOW = kit.QUALITY < 1
	local TAU = math.pi * 2
	local GEMS = 14
	local HIDE = CF(0, 1e4, 0)
	local rng = Random.new()

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	local function many(n, few)
		return LOW and few or n
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function spun()
		return ANG(rng:NextNumber(0, TAU), rng:NextNumber(0, TAU), 0)
	end
	-- камни одного места чуть разные
	local function shade(color)
		return rng:NextNumber() < 0.3 and color:Lerp(WHITE, rng:NextNumber(0, 0.12)) or color:Lerp(NIGHT, rng:NextNumber(0, 0.3))
	end
	-- где герой и не закроет ли его вещь в этой точке: рядом с ним или между ним и экраном
	local function blocks(rig, pos, near)
		if not alive(rig) then
			return false
		end
		local me = rig.frames.root * Vector3.zero
		local cam = workspace.CurrentCamera
		local d = V(pos.X - me.X, 0, pos.Z - me.Z)
		return d.Magnitude < near or cam ~= nil and d.Magnitude < 9 and d:Dot(flatDir(cam.CFrame.Position - me)) > 0.45 * d.Magnitude
	end
	-- вещь у самой камеры меньше: не закрывает героя
	local function clear(pos, near, far)
		local cam = workspace.CurrentCamera
		return cam and math.clamp(((cam.CFrame.Position - pos).Magnitude - near) / (far - near), 0, 1) or 1
	end
	-- живой свет: едет за вещью. put(место, сила), вернётся сам вместе со списком Forms.act
	local function lamp(range)
		local p = lib.part(Vector3.one * 0.1, CF(0, 1e4, 0), WHITE, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = LILAC, range, 0
		l.Parent = p
		return { give = function()
			p:Destroy()
		end, put = function(pos, power, color)
			p.CFrame, l.Brightness, l.Color = CF(pos), power, color or LILAC
		end }
	end
	-- пыль цвета земли
	local function dust(pos, n, size, speed, color)
		kit.puff(pos, n, { texture = kit.PUFF, color = color:Lerp(WHITE, 0.2), color2 = color:Lerp(NIGHT, 0.35), size = size, size2 = size * 2.4, tr = 0.5, life = 0.8, speed = speed, up = 2 })
	end
	-- крошка летит от места и падает
	local function crumbs(pos, n, r, speed, size, color, mat, floor)
		for _ = 1, n do
			local d = rng:NextUnitVector()
			Forms.fling("stone" .. rng:NextInteger(1, 3), pos + d * r, d * speed * rng:NextNumber(0.5, 1.2) + V(0, speed * 0.3, 0), size * rng:NextNumber(0.5, 1.4), shade(color), { mat = mat, g = 85, floor = floor, life = rng:NextNumber(0.55, 0.9) })
		end
	end
	-- КАМЕНЬ, который вырвало: выскочил из земли, на миг завис, и его срывает к середине. Отдаёт место и долю пути
	local function flight(from, born, dock, high)
		return { from = from, born = born, dock = dock, bend = round(rng:NextNumber(0, TAU)) * rng:NextNumber(0.5, 2.5) + V(0, high, 0), rot = spun(), axis = rng:NextUnitVector(), spin = rng:NextNumber(4, 9) }
	end
	local function fly(f, t, to)
		local u = math.clamp((t - f.born) / (f.dock - f.born), 0, 1)
		local q = u < 0.45 and 0.44 * out3(u / 0.45) or 0.44 + 0.56 * ((u - 0.45) / 0.55) ^ 2.2
		local mid = f.from + f.bend
		return f.from:Lerp(mid, q):Lerp(mid:Lerp(to, q), q), u
	end
	local function tumble(f, t)
		local w = f.spin * math.max(0, t - f.born)
		return ANG(f.axis.X * w, f.axis.Y * w, f.axis.Z * w) * f.rot
	end

	-- где соберётся куб: место на земле и сторона куба
	local function place(s, rig, k)
		local g = ground(s.a)
		local cam = workspace.CurrentCamera
		local f = cam and flatDir(cam.CFrame.LookVector) or alive(rig) and flatDir(rig.frames.root.LookVector) or V(0, 0, -1)
		local L = 8.2 * k
		if alive(rig) then
			local me = rig.frames.root * Vector3.zero
			local d = V(g.X - me.X, 0, g.Z - me.Z)
			local need = L * 0.7 + 2.2 * rig.scale
			if d.Magnitude < need then
				-- бьём себе под ноги: куб меньше и висит за героем, если смотреть с экрана
				L = 6.4 * k
				g += f * math.max(0, L * 0.7 + 2 * rig.scale - d:Dot(f))
			end
		end
		return { g = g, f = f, L = L }
	end

	---------------------------------------------------------------------------
	-- СВЕТ КЛИНКА между руками: чем дальше он вышел из трости, тем ярче. Живёт до щелчка
	local function edge(rig, life)
		local soft, core = Light.line("glow", { bright = 2, z = 0.4 }), Light.line("solid", { bright = 2.4, z = 0.5 })
		Forms.act(life, { soft, core }, function(t)
			if not alive(rig) then
				return true
			end
			local s = rig.scale
			local a, b = hand(rig, "R", 1.7), hand(rig, "L", 1.7)
			local d = a - b
			local open = math.clamp((d.Magnitude / s - 0.68) / 0.9, 0, 1.4)
			if open < 0.03 then
				Light.off(soft)
				Light.off(core)
				return
			end
			local u = d.Unit
			local p, q = b + u * 0.42 * s, a - u * 0.12 * s
			local w = (0.7 + 0.12 * math.sin(t * 50)) * math.min(1, open * 1.6) * s
			Light.put(soft, p - u * 0.5 * s, q + u * 0.4 * s, 1.5 * w, 1.5 * w, VIOLET, 0.1)
			Light.put(core, p, q, 0.13 * s, 0.13 * s, WHITE, 0)
		end)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: клинок чуть вышел, земля вздрогнула, мелкие камни всплыли
	function Cube.ready(c, s, wind, heroId, feet, focus)
		local rig = c.rig
		local k = math.clamp(s.r / 6.5, 0.8, 2)
		local box = place(s, rig, k)
		c.box = box
		local g = box.g
		local color, mat = kit.stuff(g)
		if focus then
			Cine.night(0.56, wind + 0.4)
		end
		Fx.heroSound(heroId, "w3", feet, 1.1)
		task.delay(wind * 0.52, function()
			if alive(rig) then
				Fx.heroSound(heroId, "k1", feet, 1.2)
				Light.flare(function()
					return alive(rig) and hand(rig, "R", 1.7) or nil
				end, 3.4 * rig.scale, VIOLET, 0.24, { long = 0.6 })
				edge(rig, wind * 0.48 + S.ShoalHold + 0.02)
				Light.ripple(CF(g + V(0, 0.3, 0)), s.r * 1.2, s.r * 0.35, 0.2 * k, VIOLET, 0.32, { bright = 1 })
				Fx.addShake(0.25, g)
			end
		end)
		-- камешки: подпрыгивают всё выше и зависают, потом их срывает вместе с остальными
		local list, info = {}, {}
		for i = 1, many(18, 6) do
			local at = g + round(i * 2.4) * s.r * 1.05 * math.sqrt((i - 0.4) / many(18, 6))
			if blocks(rig, at, 2.2) then
				at = g * 2 - at
			end
			local z = rng:NextNumber(0.3, 0.8) * k
			table.insert(list, hold("stone" .. i % 3 + 1, shade(color), mat))
			table.insert(info, { at = V(at.X, g.Y, at.Z), z = z, up = rng:NextNumber(0.8, 2.6) * k, wait = rng:NextNumber(0, 0.35), rot = spun(), spin = rng:NextNumber(-2, 2) })
		end
		local core = g + V(0, box.L * 0.8, 0)
		Forms.act(wind + 0.24, list, function(t)
			local q = t / wind
			for i, h in list do
				local e = info[i]
				local a = math.clamp((q - e.wait) / (1 - e.wait), 0, 1)
				-- два подскока, потом полёт
				local y = a < 0.5 and 0.35 * e.up * math.abs(math.sin(a * TAU)) or e.up * ss(0.5, 1, a)
				local pull = c.went and ss(0, 0.2, t - wind) ^ 2 or 0
				local z = e.z * (1 - (c.went and pull or ss(1, 1.3, q)))
				Forms.put(h, CF((e.at + V(0, y - 0.1, 0)):Lerp(core, pull)) * ANG(0, e.spin * t, e.spin * t * 0.6) * e.rot, V(z, z, z))
			end
			if focus then
				Cine.squeeze(0.3 * math.min(1, q) * (1 - ss(0.95, 1.05, q)))
			end
		end)
	end

	---------------------------------------------------------------------------
	-- УДАР: куб вошёл в землю. at: дно, куда он упал, top: высота земли вокруг ямы
	-- кольца плит: доля радиуса, сколько плит, наклон внутрь, на сколько садится
	local RINGS = LOW and { { 0.36, 4, 0.85, 2.2 }, { 0.88, 8, 0.6, -0.1 } } or { { 0.27, 5, 0.95, 3 }, { 0.62, 8, 0.75, 1.3 }, { 1, 11, 0.58, -0.3 } }
	local function smash(at, top, r, k, rig, heroId, focus, color, mat)
		local face = V(at.X, top, at.Z)
		-- 1. ПЛИТЫ: выбросило со дна, и они рухнули к середине, ближние глубже и круче. Держатся миг и осыпаются в яму
		for j, ring in RINGS do
			local d, n = ring[1] * r, ring[2]
			local turn = rng:NextNumber(0, TAU)
			for i = 1, n do
				local dir = round(turn + (i + rng:NextNumber(-0.16, 0.16)) / n * TAU)
				local pos = face + dir * d * rng:NextNumber(0.94, 1.06)
				if blocks(rig, pos, 2.6) then
					continue
				end
				local h, tone = hold("flag" .. rng:NextInteger(1, 3), color, mat), shade(color)
				Forms.paint(h, tone)
				local size = V(TAU * d / n * 1.02, 3 * k, r * (LOW and 0.46 or 0.36)) * rng:NextNumber(0.92, 1.08)
				local tilt, roll = ring[3] * rng:NextNumber(0.85, 1.15), rng:NextNumber(-0.14, 0.14)
				local hit, fall = (j - 1) * 0.035, 0.55 + 0.1 * (#RINGS - j) + rng:NextNumber(0, 0.16)
				local floor, look, y, v, drop = nil, 0, 0, 0, 0
				Forms.act(1.55, { h }, function(t, _, dt)
					if t > look then
						-- блоки под плитой уже сломаны или ещё целы: на целых она лежит сверху
						look = t + 0.1
						floor = ground(V(pos.X, top - 3.4, pos.Z)).Y
						local over = ground(pos).Y
						floor = over > top - 1 and over or math.min(floor, over)
					end
					local q = Forms.over((t - hit) / 0.15)
					local hop = 1.3 * k * j / #RINGS * math.sin(math.pi * math.clamp((t - hit) / 0.2, 0, 1))
					local rest = math.max(top - ring[4] * k * q, floor + 0.3 + math.sin(tilt) * size.Z * 0.42 * q)
					if t < fall then
						local from = math.min(floor, top) - 0.6 * k
						y = from + (rest - from) * q + hop
					else
						v += 95 * dt
						drop += 2.2 * dt
						y = math.max(floor + 0.3, y - v * dt)
					end
					local z = 1 - ss(1.2, 1.55, t)
					Forms.put(h, CFrame.lookAt(V(pos.X, y, pos.Z), V(pos.X, y, pos.Z) - dir) * ANG(-tilt * q - drop, 0, roll * q), size * math.max(0.01, z))
				end)
			end
		end
		-- 2. ТЯЖЕСТЬ сверху: короткие отвесные струи света вдавливают круг
		for i = 1, many(18, 6) do
			local h = Light.line(i % 3 == 0 and "glow" or "solid", { bright = 1.6 })
			local p = face + round(i * 2.4) * r * 0.95 * math.sqrt(i / many(18, 6))
			local len, w = rng:NextNumber(7, 14) * k, (i % 3 == 0 and 1.2 or 0.13) * k
			Forms.act(0.2, { h }, function(_, q)
				local y = (24 * k + len) * (1 - q ^ 1.5) - len
				Light.put(h, p + V(0, math.max(0, y), 0), p + V(0, math.max(0, y + len), 0), w, w * 0.3, i % 2 == 0 and ORCHID or VIOLET, 0.15, 1)
			end, 0.3 * (i - 1) / many(18, 6))
		end
		-- 3. ГЛАВНЫЙ МИГ
		do
			local low = V(at.X, math.max(at.Y + 1, top - 3 * k), at.Z)
			Light.flare(low + V(0, 1.5, 0), 11 * k, VIOLET, 0.28)
			local shine, jet, glow = Light.line("glow", { bright = 2.4 }), Light.line("glow", { bright = 1.5, z = -0.5 }), lamp(44)
			local pool = hold("ball1", VIOLET)
			Forms.act(0.75, { shine, jet, glow, pool }, function(t)
				local w, high = (1 - math.min(1, t / 0.4)) ^ 1.7, 26 * k
				if w > 0.001 then
					Light.put(jet, low - V(0, 5, 0), low + V(0, high, 0), 10 * k * w, 7 * k * w, VIOLET, 0.05, 1)
					Light.put(shine, low - V(0, 3, 0), low + V(0, high, 0), 3.4 * k * w, 1.4 * k * w, WHITE, 0, 1)
				else
					Light.off(jet)
					Light.off(shine)
				end
				-- на дне остывает след куба
				local cool = 1 - ss(0.1, 0.75, t)
				local z = r * 0.5 * (0.6 + 0.4 * cool) * cool
				Forms.put(pool, CF(low - V(0, 0.7, 0)), V(z, 0.5 * cool, z))
				Forms.paint(pool, VIOLET:Lerp(LILAC, cool ^ 6))
				glow.put(low + V(0, 3.5, 0), 4.5 * cool ^ 1.5, ORCHID:Lerp(LILAC, cool))
			end)
			Light.ripple(CF(face + V(0, 0.4, 0)), r * 0.6, r * 2.2, 0.5 * k, ORCHID, 0.42)
			Light.ripple(CF(face + V(0, 0.8, 0)), r * 0.4, r * 1.6, 0.3 * k, VIOLET, 0.5, { wait = 0.06 })
			-- трещины от края круга наружу
			for i = 1, many(11, 5) do
				local a = (i + rng:NextNumber(-0.3, 0.3)) / many(11, 5) * TAU
				local p, l = face + round(a) * r * 0.98 + V(0, 0.1, 0), r * rng:NextNumber(0.35, 0.8)
				for q = 1, 2 do
					local rot = CFrame.lookAt(Vector3.zero, round(a)).Rotation
					Forms.stay("needle", p + V(0, 0.06, 0), rot, V(0.3 * k / q, 0.14, l * 0.9), q == 1 and LILAC or ORCHID, rng:NextNumber(0.45, 0.65), { grow = 0.08, wait = (q - 1) * 0.04, mat = NEON })
					p += round(a) * l * 0.85
					a += rng:NextNumber(-0.6, 0.6)
					l *= 0.7
				end
			end
			-- камни: венец вверх и сразу вниз, тяжесть здесь втрое больше
			for i = 1, many(24, 8) do
				local d = round(i * 2.4)
				local p = face + d * r * rng:NextNumber(0.45, 1) + V(0, 0.5, 0)
				if not blocks(rig, p, 2.2) then
					Forms.fling("stone" .. i % 3 + 1, p, d * rng:NextNumber(6, 26) + V(0, rng:NextNumber(34, 62), 0), rng:NextNumber(0.6, i % 5 == 0 and 2.2 or 1.4) * k, shade(color), { mat = mat, g = 170, floor = top + 0.3, life = rng:NextNumber(0.8, 1.15) })
				end
			end
			-- низкая волна пыли
			dust(face + V(0, 0.6, 0), 34, 2.4 * k, 34, color)
			lib.hopWave(face, 2, many(2, 1), 1.7, alive(rig) and rig.frames.root * Vector3.zero or nil, 0.8)
			-- стоп-кадр чуть позже: сначала на экране должна появиться сама вспышка
			task.delay(0.04, lib.nudge, face, 1, 0.1, focus)
			Fx.heroSound(heroId, "h2", at, 0.9)
			Fx.heroSound(heroId, "x1", at, 0.85)
		end
	end

	---------------------------------------------------------------------------
	function Cube.burst(shapes, c, heroId, focus)
		local s, b = shapes[1], shapes[2]
		local rig = c and c.rig
		local k = math.clamp(b.r / 7.5, 0.8, 2)
		local box = c and c.box or place(s, rig, k)
		if c then
			c.went = true
		end
		local L0, g = box.L, box.g
		local color, mat = kit.stuff(g)
		local HOLD = b.go or S.ShoalHold
		local FLY = b.t - HOLD
		if focus then
			Cine.night(0.56, b.t + 0.8)
			Cine.hold(7, HOLD)
		end

		-- ВРЕМЯ: AT[1] ком смяло в куб, дальше три рывка
		local AT, SIZE, JERK = {}, { 1, 0.66, 0.42, 0.24 }, 0.09
		for i, q in S.ShoalCrush do
			AT[i] = HOLD * q
		end
		local QUIET = AT[4] + JERK
		local roof = math.max(3, kit.room(g + V(0, 1, 0), 24))
		local high = math.min(L0 * 0.8 + 0.6 * k, roof - 2)

		-- ОТКУДА летят камни: по кругу, не из-под героя
		local function start(i, n, far)
			local d = round(i * 2.4 + rng:NextNumber(-0.3, 0.3)) * s.r * far * math.sqrt((i - 0.3) / n)
			if blocks(rig, g + d, 2.6) then
				d = -d
			end
			return g + d - V(0, 1.2 * k, 0)
		end
		local list, gems = {}, {}
		for i = 1, GEMS do
			local h = hold("gem" .. i, color, mat)
			local born = 0.008 * i + rng:NextNumber(0, 0.03)
			local f = flight(start(i, GEMS, 1.45), born, math.min(AT[1] - 0.03, born + rng:NextNumber(0.24, 0.32)), rng:NextNumber(0.6, 1.5) * high)
			f.h, f.mid, f.tone, f.skew = h, Forms.mid("gem" .. i), shade(color), ANG(rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.7, 0.7), rng:NextNumber(-0.7, 0.7))
			gems[i] = f
			table.insert(list, h)
			task.delay(born, function()
				dust(f.from + V(0, 1.4 * k, 0), 3, 0.9 * k, 7, color)
			end)
		end
		-- камни вдогонку: к каждому рывку своя горсть, куб вминает их в себя
		local feed = {}
		for j, n in LOW and { 2, 2, 2, 1 } or { 6, 8, 8, 6 } do
			for i = 1, n do
				local dock = AT[j] - rng:NextNumber(0, 0.05)
				local f = flight(start(i + j * 3, n + j * 3, 1.7), math.max(0.02, dock - rng:NextNumber(0.26, 0.34)), dock, rng:NextNumber(0.3, 1.2) * high)
				f.h, f.z, f.j = hold("stone" .. i % 3 + 1, shade(color), mat), rng:NextNumber(1.1, 2.3) * k * (1.12 - 0.12 * j), j
				f.tail = not LOW and i % 2 == 0 and Light.line("glow", { bright = 1.4 }) or nil
				f.side = rng:NextUnitVector()
				table.insert(feed, f)
				table.insert(list, f.h)
				if f.tail then
					table.insert(list, f.tail)
				end
			end
		end

		Fx.heroSound(heroId, "l1", g)
		Fx.heroSound(heroId, "g2", g, 0.85)
		lib.nudge(g, 0.55, 0.04, focus)
		Light.ripple(CF(g + V(0, 0.4, 0)), s.r * 0.3, s.r * 1.3, 0.3 * k, ORCHID, 0.36, { bright = 1.1 })
		dust(g + V(0, 0.8, 0), 16, 1.6 * k, 16, color)

		-- core: чёрная точка, которая всё тянет. heart: свет внутри, виден в трещинах
		local core, heart, cage = hold("ball1", INKY, SMOOTH), hold("ball1", VIOLET), hold("cube1", VIOLET)
		local halo, tail, wake, mark = Light.board("glow", { bright = 1.3, z = -1 }), Light.line("glow", { bright = 1.6, z = -0.2 }), Light.line("solid", { bright = 2 }), Light.hoop("solid", { bright = 1.8 })
		local light = lamp(26 * k)
		for _, h in { core, heart, cage, halo, tail, wake, mark, light } do
			table.insert(list, h)
		end
		local P, L, sink, spin = g + V(0, high, 0), L0, 0, rng:NextNumber(0, TAU)
		local lean = ANG(0.2, 0, -0.14)
		local land, from, boom, jolt = nil, nil, nil, Vector3.zero
		Forms.act(b.t + 0.09, list, function(t, _, dt)
			-- СТОРОНА: каждый рывок короче, перед ним куб чуть раздувается и дрожит
			local size, flash, shiver = SIZE[1], 0, 0
			for i, at in AT do
				if t > at then
					flash = math.max(flash, 1 - (t - at) / 0.24)
					if i > 1 then
						size = SIZE[i - 1] + (SIZE[i] - SIZE[i - 1]) * Forms.over((t - at) / JERK)
					end
				elseif t > at - 0.08 then
					shiver = (t - at + 0.08) / 0.08
				end
			end
			flash = math.clamp(flash, 0, 1)
			L = L0 * size * (1 + 0.05 * shiver)
			local crush = Forms.over((t - AT[1]) / JERK) -- 0 ком, 1 куб
			local dark = ss(AT[1], AT[4] + JERK, t)
			local still = ss(QUIET, QUIET + 0.1, t)

			-- МЕСТО. Герой провалился в яму: куб опускается за ним. Под конец он тяжелеет и проседает
			if alive(rig) and t < HOLD then
				local me = rig.frames.torso * Vector3.zero
				if V(me.X - g.X, 0, me.Z - g.Z).Magnitude < 9 then
					sink = math.max(sink, sink + (math.max(0, g.Y - me.Y + 2.5) - sink) * math.min(1, dt * 6))
				end
			end
			jolt *= math.exp(-dt * 16)
			local shake = (0.05 * shiver + 0.035 * still) * k
			P = g + V(0, high - sink * ss(AT[1], AT[4], t) - 0.9 * k * still, 0) + jolt + V(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake))
			spin += dt * (1.1 + 2.4 * (1 - crush)) * (1 - 0.8 * still)
			if t >= HOLD then
				if not land then
					-- прицел запоминается в момент броска
					local aim = rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or b.a
					if alive(rig) then
						-- бьём себе под ноги: куб падает рядом с героем, а не в него
						local me = rig.frames.root * Vector3.zero
						if V(aim.X - me.X, 0, aim.Z - me.Z).Magnitude < 3.2 then
							aim = V(me.X, aim.Y, me.Z) + box.f * 3.2
						end
					end
					land, from = ground(aim), P
					-- яма уже есть: плиты стоят от её краёв, а не со дна
					local top = V(land.X - g.X, 0, land.Z - g.Z).Magnitude < s.r + 3 and math.clamp(g.Y, land.Y, land.Y + 9) or land.Y
					boom = top
					Fx.heroSound(heroId, "e4", from)
					Fx.heroSound(heroId, "k2", from, 0.8)
					if alive(rig) then
						-- щелчок: клинок вошёл до упора
						Light.flare(hand(rig, "R", 1.7), 4 * rig.scale, VIOLET, 0.2, { long = 0.8 })
						local feet = ground(rig.frames.root * Vector3.zero)
						Light.ripple(CF(feet + V(0, 0.25, 0)), 0.6, 4 * rig.scale, 0.26, LILAC, 0.3)
					end
					if focus then
						Cine.punch(5)
					end
				end
				local q = math.min(1, (t - HOLD) / FLY)
				P = from:Lerp(land + V(0, L * 0.5, 0), q ^ 2.8)
				if q >= 1 and boom then
					smash(land, boom, b.r, k, rig, heroId, focus, color, mat)
					boom = nil
				end
			end
			local Q = CF(P) * ANG(0, spin, 0) * lean

			-- КУСКИ КУБА: летят, садятся в ком, ком сминается
			local come = 0
			for _, f in gems do
				local loose = 1 - crush
				local at = Q * (f.mid * L * (1 + 0.42 * loose + 0.1 * dark))
				local pos, u = fly(f, t, at)
				local rot = Q.Rotation * CF():Lerp(f.skew, math.clamp(loose, 0, 1))
				if u < 1 then
					rot = tumble(f, t):Lerp(rot, u ^ 3)
				else
					come += 1
					if not f.home then
						f.home = true
						jolt += (P - (f.from + f.bend)).Unit * 0.45 * k
						dust(at, 2, 0.8 * k, 5, color)
						if come % 4 == 0 then
							Fx.heroSound(heroId, "b2", at, rng:NextNumber(1.2, 1.5))
							Fx.addShake(0.12, at)
						end
					end
				end
				Forms.put(f.h, CF(pos) * rot * CF(-f.mid * L), V(L, L, L))
				Forms.paint(f.h, f.tone:Lerp(COAL, 0.92 * dark))
			end
			for _, f in feed do
				if f.gone then
					continue
				end
				local pos, u = fly(f, t, P + f.side * L * 0.4)
				if u >= 1 then
					f.gone = true
					Forms.put(f.h, HIDE, Vector3.one)
					if f.tail then
						Light.off(f.tail)
					end
					continue
				end
				local z = f.z * math.min(1, u * 8)
				Forms.put(f.h, CF(pos) * tumble(f, t), V(z, z, z))
				if f.tail and u > 0.45 then
					local was = fly(f, t - 0.05, P + f.side * L * 0.4)
					Light.put(f.tail, was, pos, 0.1, f.z * 0.8, VIOLET, 1, 0.45)
				end
			end

			-- СВЕТ В ТРЕЩИНАХ: на рывке белый, потом остывает
			local heat = VIOLET:Lerp(ORCHID, dark):Lerp(WHITE, flash ^ 1.5)
			local first = 1.5 * k * out3(t / 0.12)
			if crush < 0.5 then
				local full = come / GEMS
				Forms.put(core, CF(P), Vector3.one * math.max(0.05, first * (1 - full)))
				Forms.put(heart, CF(P), Vector3.one * math.max(0.05, first * 1.25 * (1 - full) * (full > 0 and 1 or 0) + L * 0.95 * full))
				Forms.put(cage, HIDE, Vector3.one)
			else
				Forms.put(core, HIDE, Vector3.one)
				Forms.put(heart, HIDE, Vector3.one)
				Forms.put(cage, Q, Vector3.one * L * (0.9 + 0.1 * dark))
				Forms.paint(cage, heat)
			end
			Light.show(halo, P, (2.4 * k * (1 - crush) + L * (1.7 + 0.9 * dark)) * (1 + 0.4 * flash), VIOLET, 0.6 - 0.3 * flash - 0.25 * dark, 0)
			light.put(P - box.f * (L * 0.5 + 2.5) + V(0, 1.5, 0), 1.3 + 4 * flash + 0.8 * still, flash > 0.3 and WHITE or LILAC)
			Fx.keepGlow(0.15 + 0.25 * flash, P)

			-- КУДА УПАДЁТ: ровный круг по земле и отвесная нить
			if still > 0 then
				local aim = land or ground(rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or b.a)
				Light.putHoop(mark, CF(aim + V(0, 0.3, 0)), b.r * (1.25 - 0.3 * still), 0.16 * k, ORCHID, 0.15 + 0.5 * (1 - still), 1)
				if land then
					local q = math.min(1, (t - HOLD) / FLY)
					Light.put(tail, from:Lerp(P, math.max(0, q - 0.75)), P, 0.4 * k, L * 1.7, VIOLET, 1, 0.1)
					Light.put(wake, from:Lerp(P, math.max(0, q - 0.55)), P, 0.04, L * 0.5, LILAC, 1, 0.25)
				else
					Light.put(wake, P, P:Lerp(aim, still), 0.05, 0.05, LILAC, 0.3)
				end
			end
			if focus then
				Cine.squeeze(t < HOLD and 0.22 * dark + 0.3 * still or 0)
			end
		end)
		-- рывки: грохот, крошка сыплется вниз, пыль выдавило
		for i, at in AT do
			task.delay(at, function()
				Fx.heroSound(heroId, "b2", P, 1.15 - 0.1 * i)
				if i == 4 then
					Fx.heroSound(heroId, "c1", P, 0.8)
				end
				crumbs(P, many(9, 3), L * 0.5, 13, (0.75 - 0.1 * i) * k, color, mat, g.Y + 0.2)
				dust(P, 7, (1.6 - 0.25 * i) * k, 12, color:Lerp(NIGHT, 0.15 * i))
				Light.flare(P, (6.5 - 0.6 * i) * k * (0.5 + 0.5 * clear(P, 7, 15)), VIOLET, 0.16, { long = 0.5 })
				lib.nudge(P, 0.25 + 0.1 * i, 0.03, focus)
			end)
		end
	end

	return Cube
end
