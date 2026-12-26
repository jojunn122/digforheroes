-- UNDERTOW THROW (Selka), каменный куб. Главная картинка: Selka выдёргивает клинок, из пола вырывает настоящие камни, их тянет в одну точку, они сбиваются в ком.
-- Тяжесть сминает ком в тёсаный куб. Он вгоняет клинок обратно рывками, и на каждом куб меньше, плотнее и темнее, а земля под ним проседает ступенями. Щелчок до упора: меч вниз, и куб падает как гора.
-- Всё давит вниз, вверх ничего не бьёт: на рывках с куба на землю падают кольца, в ударе тёмный купол сплющивается о пол, плиты валятся внутрь.
-- ready: замах, burst: камни, куб, бросок и удар. Время ударов берём из фигур сервера: S.ShoalHold куб сжимается (рывки в S.ShoalCrush), S.ShoalFly куб летит.
-- У игрока зона это квадрат 3 на 3 блока (box в фигурах), и всё лежит по нему: камни вылетают из этих девяти блоков, куб встаёт ровно по ним, купол и след квадратные. У босса зона круглая, как была.
-- Камень всегда цвета того места, откуда вырван. Фиолетовый тут только свет тяжести: в трещинах, вокруг куба и на клинке.
-- Формы из FxGravityMesh: gem1..14 (куски, из которых сложен куб), cobble1..3 (камни), flag1..3 (плиты земли).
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
	local COLD = hex("8E6CFF") -- свет на земле. Белый и сиреневый на песке выходят жёлтыми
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
	-- точка i из n внутри зоны: q квадрат, иначе круг. half: половина стороны или радиус
	local function inside(i, n, half, q, turn)
		if q then
			return V((i * 0.7549 + turn) % 1 * 2 - 1, 0, (i * 0.5698 + turn * 1.7) % 1 * 2 - 1) * half
		end
		return round(turn * TAU + i * 2.4) * half * math.sqrt((i - 0.4) / n)
	end
	-- направление от середины до края зоны: у квадрата к углам дальше
	local function brink(a, q)
		local d = round(a)
		return q and d / math.max(math.abs(d.X), math.abs(d.Z)) or d
	end
	-- КРАЙ ЗОНЫ: четыре тонкие линии или кольцо. put(место, половина стороны, толщина, цвет, прозрачность)
	local function outline(q, o)
		if not q then
			local h = Light.hoop("solid", o)
			return { give = h.give, put = function(pos, half, w, color, tr)
				Light.putHoop(h, CF(pos), half, w, color, tr)
			end }
		end
		local list = {}
		for i = 1, 4 do
			list[i] = Light.line("solid", { bright = o.bright, z = o.z })
		end
		return { give = function()
			for _, h in list do
				h.give(h)
			end
		end, put = function(pos, half, w, color, tr)
			for i, h in list do
				local a, b = CF(pos) * ANG(0, i * math.pi / 2, 0) * V(-half, 0, half), CF(pos) * ANG(0, i * math.pi / 2, 0) * V(half, 0, half)
				Light.put(h, a, b, w, w, color, tr)
			end
		end }
	end
	-- во сколько раз крупнее рисунок. Квадрат шире прежнего круга, но куб растёт меньше, чтобы не закрыть героя
	local function scaleOf(sh, usual)
		return sh.box and 1.15 or math.clamp(sh.r / usual, 0.8, 2)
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
		l.Color, l.Range, l.Brightness = COLD, math.min(Fx.LAMP_FAR, range), 0
		l.Parent = p
		return { give = function()
			p:Destroy()
		end, put = function(pos, power, color)
			p.CFrame, l.Brightness, l.Color = CF(pos), Fx.lux(power), color or COLD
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
			Forms.fling("cobble" .. rng:NextInteger(1, 3), pos + d * r, d * speed * rng:NextNumber(0.5, 1.2) + V(0, speed * 0.3, 0), size * rng:NextNumber(0.5, 1.4), shade(color), { mat = mat, g = 85, floor = floor, life = rng:NextNumber(0.55, 0.9) })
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
		local L, c = 8.2 * k, g -- c: над какой точкой висит куб
		if alive(rig) then
			local me = rig.frames.root * Vector3.zero
			local d = V(g.X - me.X, 0, g.Z - me.Z)
			local need = L * 0.7 + 2.2 * rig.scale
			if d.Magnitude < need then
				-- бьём себе под ноги: куб меньше и висит за героем, если смотреть с экрана
				L = 6.4 * k
				c = g + f * math.max(0, L * 0.7 + 2 * rig.scale - d:Dot(f))
				-- у квадрата зона остаётся по блокам, отходит только куб
				g = s.box and g or c
			end
		end
		return { g = g, c = c, f = f, L = L }
	end

	---------------------------------------------------------------------------
	-- СВЕТ КЛИНКА между руками: чем дальше он вышел из трости, тем ярче. На рывке (times) вдоль него к устью пробегает блик. Живёт до щелчка
	local function edge(rig, life, times)
		local soft, body, core = Light.line("glow", { bright = 2.2, z = 1 }), Light.line("solid", { bright = 2, z = 1.1 }), Light.line("solid", { bright = 3, z = 1.2 })
		local star, long = Light.board("star", { bright = 2.6, z = 1.4 }), Light.board("glow", { bright = 2.4, z = 1.5 })
		Forms.act(life, { soft, body, core, star, long }, function(t)
			if not alive(rig) then
				return true
			end
			local s = rig.scale
			local a, b = hand(rig, "R", 1.7), hand(rig, "L", 1.7)
			local d = a - b
			local open = math.clamp((d.Magnitude / s - 0.68) / 0.9, 0, 2.2)
			local run
			for _, at in times do
				if t > at - 0.05 and t < at + 0.12 then
					run = (t - at + 0.05) / 0.17
				end
			end
			if open < 0.03 or d.Magnitude < 0.05 then
				for _, h in { soft, body, core, star, long } do
					Light.off(h)
				end
				return
			end
			local u = d.Unit
			local p, q = b + u * 0.42 * s, a - u * 0.12 * s
			local w = (0.8 + 0.1 * math.sin(t * 50) + (run and 0.5 * (1 - run) or 0)) * math.min(1, open * 1.6) * s
			Light.put(soft, p - u * 0.7 * s, q + u * 0.5 * s, 1.5 * w, 1.5 * w, VIOLET, 0.1)
			Light.put(body, p, q, 0.3 * s, 0.3 * s, ORCHID, 0.1)
			Light.put(core, p, q, 0.12 * s, 0.12 * s, WHITE, 0)
			if run then
				local at = q:Lerp(p, run)
				Light.show(star, at, 1.5 * s * (1 - 0.5 * run), WHITE, 0, run)
				Light.show(long, at, 0.16 * s, WHITE, 0.2 + 0.6 * run, 0, 14)
			else
				Light.off(star)
				Light.off(long)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: клинок чуть вышел, земля вздрогнула, мелкие камни всплыли
	function Cube.ready(c, s, wind, heroId, feet, focus)
		local rig = c.rig
		local k = scaleOf(s, 6.5)
		local box = place(s, rig, k)
		c.box = box
		local g = box.g
		local color, mat = kit.stuff(g)
		if focus then
			Cine.night(0.56, wind + 0.4)
		end
		Fx.heroSound(heroId, "q2", feet, 1.1)
		task.delay(wind * 0.52, function()
			if alive(rig) then
				Fx.heroSound(heroId, "k1", feet, 1.2)
				Light.flare(function()
					return alive(rig) and hand(rig, "R", 1.7) or nil
				end, 1.8 * rig.scale, VIOLET, 0.2, { long = 0.6 })
				local times = { wind * 0.48 }
				for _, q in S.ShoalCrush do
					table.insert(times, wind * 0.48 + S.ShoalHold * q)
				end
				edge(rig, wind * 0.48 + S.ShoalHold + 0.02, times)
				-- края зоны проступают и гаснут
				local rim = outline(s.box, { bright = 1 })
				Forms.act(wind * 0.48 + 0.1, { rim }, function(_, q)
					rim.put(g + V(0, 0.25, 0), s.r * (1.12 - 0.12 * out3(q * 2)), 0.14 * k, VIOLET, 0.25 + 0.75 * q * q)
				end)
				Fx.addShake(0.25, g)
			end
		end)
		-- камешки: подпрыгивают всё выше и зависают, потом их срывает вместе с остальными
		local list, info = {}, {}
		for i = 1, many(18, 6) do
			local at = g + inside(i, many(18, 6), s.r * 0.95, s.box, 0)
			if blocks(rig, at, 2.2) then
				at = g * 2 - at
			end
			local z = rng:NextNumber(0.3, 0.8) * k
			table.insert(list, hold("cobble" .. i % 3 + 1, shade(color), mat))
			table.insert(info, { at = V(at.X, g.Y, at.Z), z = z, up = rng:NextNumber(0.8, 2.6) * k, wait = rng:NextNumber(0, 0.35), rot = spun(), spin = rng:NextNumber(-2, 2) })
		end
		local core = box.c + V(0, box.L * 0.8, 0)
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
	-- ОТВЕСНЫЕ СТРУИ: тяжесть, которую видно. Падают на круг и гаснут в земле. high: с какой высоты, sec: за сколько все начнут
	local function rain(face, r, n, high, k, sec, sq)
		local turn = rng:NextNumber()
		for i = 1, n do
			local h = Light.line(i % 3 == 0 and "glow" or "solid", { bright = 1.6 })
			local p = face + inside(i, n, r, sq, turn)
			local len, w = rng:NextNumber(0.3, 0.55) * high, (i % 3 == 0 and 1.1 or 0.12) * k
			Forms.act(0.17, { h }, function(_, q)
				local y = (high + len) * (1 - q ^ 1.5) - len
				Light.put(h, p + V(0, math.max(0, y), 0), p + V(0, math.max(0, y + len), 0), w, w * 0.3, i % 2 == 0 and ORCHID or VIOLET, 0.15, 1)
			end, sec * (i - 1) / n)
		end
	end

	---------------------------------------------------------------------------
	-- УДАР: куб вошёл в землю. at: дно, куда он упал, top: высота земли вокруг ямы
	-- кольца плит: доля радиуса, сколько плит, наклон внутрь, на сколько садится
	local RINGS = LOW and { { 0.36, 4, 0.85, 2.2 }, { 0.88, 8, 0.6, -0.1 } } or { { 0.27, 5, 0.95, 3 }, { 0.62, 8, 0.75, 1.3 }, { 1, 11, 0.58, -0.3 } }
	local AGAIN = 0.2 -- через сколько земля просядет второй раз
	-- ПЛИТЫ: выбросило со дна, и они рухнули к середине, ближние глубже и круче. Держатся миг и осыпаются в яму face: середина на высоте земли, rings: свои кольца (Sky.luau)
	local function slabs(face, r, k, rig, color, mat, sq, rings)
		rings = rings or RINGS
		local top = face.Y
		for j, ring in rings do
			local d, n = ring[1] * r, ring[2]
			local turn = rng:NextNumber(0, TAU)
			for i = 1, n do
				local a = turn + (i + rng:NextNumber(-0.16, 0.16)) / n * TAU
				local dir = round(a)
				local pos = face + brink(a, sq) * d * (sq and 0.9 or 1) * rng:NextNumber(0.94, 1.06)
				if sq then
					-- плиты стоят вдоль сторон квадрата, а не по кругу
					dir = math.abs(dir.X) > math.abs(dir.Z) and V(math.sign(dir.X), 0, 0) or V(0, 0, math.sign(dir.Z))
				end
				if blocks(rig, pos, 2.6) then
					continue
				end
				local h, tone = hold("flag" .. rng:NextInteger(1, 3), color, mat), shade(color)
				Forms.paint(h, tone)
				local size = V(TAU * d / n * 1.02, 3 * k, r * (LOW and 0.46 or 0.36)) * rng:NextNumber(0.92, 1.08)
				local tilt, roll = ring[3] * rng:NextNumber(0.85, 1.15), rng:NextNumber(-0.14, 0.14)
				-- держатся миг и рассыпаются от середины к краю: плита ложится плашмя, уходит в пол и крошится
				local hit, fall = (j - 1) * 0.035, 0.5 + 0.12 * (j - 1) + rng:NextNumber(0, 0.1)
				local floor, look, y, v, flat, broke = nil, 0, 0, 0, 1, false
				Forms.act(fall + 0.3, { h }, function(t, _, dt)
					-- первый кадр бывает ровно в ноль, и пол нужен уже в нём
					if not floor or t > look then
						-- блоки под плитой уже сломаны или ещё целы: на целых она лежит сверху
						look = t + 0.1
						floor = ground(V(pos.X, top - 3.4, pos.Z)).Y
						local over = ground(pos).Y
						floor = over > top - 1 and over or math.min(floor, over)
					end
					local q = Forms.over((t - hit) / 0.15)
					local hop = 1.3 * k * j / #rings * math.sin(math.pi * math.clamp((t - hit) / 0.2, 0, 1))
					local rest = math.max(top - ring[4] * k * q, floor + 0.3 + math.sin(tilt) * size.Z * 0.42 * q)
					if t < fall then
						local from = math.min(floor, top) - 0.6 * k
						y = from + (rest - from) * q + hop
					else
						v += 110 * dt
						flat = 1 - ss(fall, fall + 0.16, t)
						y = math.max(floor - 0.2, y - v * dt)
						if not broke and t > fall + 0.1 then
							broke = true
							crumbs(V(pos.X, y + 0.3, pos.Z), many(3, 1), size.X * 0.3, 7, 0.5 * k, color, mat, floor + 0.2)
							if i % 2 == 0 then
								dust(V(pos.X, y + 0.4, pos.Z), 2, 1 * k, 5, color)
							end
						end
					end
					local z = 1 - ss(fall + 0.08, fall + 0.3, t)
					Forms.put(h, CFrame.lookAt(V(pos.X, y, pos.Z), V(pos.X, y, pos.Z) - dir) * ANG(-tilt * q * flat, 0, roll * q * flat), size * math.max(0.01, z))
				end)
			end
		end
	end
	-- mid: середина зоны (куб мог упасть рядом с героем, а зона стоит по блокам), sq: квадрат
	local function smash(at, mid, top, r, k, rig, heroId, focus, color, mat, sq)
		local face = V(mid.X, top, mid.Z)
		slabs(face, r, k, rig, color, mat, sq)
		-- 2. ТЯЖЕСТЬ сверху: короткие отвесные струи света вдавливают круг, второй раз слабее (первые падали вместе с кубом)
		rain(face, r * 0.95, many(12, 4), 24 * k, k, 0.1, sq)
		task.delay(AGAIN, function()
			rain(face, r * (sq and 0.95 or 1.2), many(12, 4), 18 * k, k, 0.16, sq)
			dust(face + V(0, 0.4, 0), 18, 1.8 * k, 26, color)
			Fx.addShake(0.5, face)
			Fx.heroSound(heroId, "b2", at, 0.7)
		end)
		-- 3. ГЛАВНЫЙ МИГ: тёмный купол накрыл место и сплющился о землю, по краю тонкая светлая кромка
		do
			local low = V(at.X, math.max(at.Y + 1, top - 3 * k), at.Z)
			Light.flare(low + V(0, 1.5, 0), 7 * k, VIOLET, 0.2, { long = 1.4 })
			-- у квадрата край тонкий и гаснет раньше: толстая рамка смотрелась неоновым контуром
			local rim, glow = outline(sq, { bright = sq and 1 or 1.8 }), lamp(40)
			local dome, pool = hold(sq and "cube1" or "ball1", NIGHT, SMOOTH), hold("ball1", VIOLET)
			Forms.act(0.75, { rim, glow, dome, pool }, function(t)
				-- квадрат ложится ровно в свои границы, круг чуть шире
				local wide = sq and r * (0.8 + 0.2 * out3(t / 0.12)) or r * (0.72 + 0.48 * out3(t / 0.2))
				local tall = r * 0.62 * (1 - ss(0, 0.2, t)) + 0.12
				local gone = ss(0.16, 0.36, t)
				Forms.put(dome, gone < 1 and CF(face + V(0, 0.15, 0)) or HIDE, V(wide * 2, tall * 2, wide * 2))
				Forms.fade(dome, 0.35 + 0.65 * gone)
				rim.put(face + V(0, 0.35, 0), wide * (1.01 + (sq and 0.12 or 0.5) * gone), (sq and 0.1 or 0.26) * k * (1 - gone) + 0.01, sq and VIOLET or LILAC, sq and math.min(1, 0.25 + t * 2.2) or 0.1 + 0.9 * gone)
				-- на дне остывает след куба
				local cool = 1 - ss(0.1, 0.75, t)
				local z = r * 0.45 * (0.6 + 0.4 * cool) * cool
				Forms.put(pool, CF(low - V(0, 0.7, 0)), V(z, 0.5 * cool, z))
				Forms.paint(pool, VIOLET:Lerp(LILAC, cool ^ 6))
				glow.put(low + V(0, 3.5, 0), 3.4 * cool ^ 1.5, COLD)
			end)
			-- трещины от края круга наружу
			for i = 1, many(11, 5) do
				local a = (i + rng:NextNumber(-0.3, 0.3)) / many(11, 5) * TAU
				local p, l = face + brink(a, sq) * r * 0.98 + V(0, 0.1, 0), (sq and 6.8 or r) * rng:NextNumber(0.35, 0.8)
				for q = 1, 2 do
					local rot = CFrame.lookAt(Vector3.zero, round(a)).Rotation
					Forms.stay("needle", p + V(0, 0.06, 0), rot, V(0.3 * k / q, 0.14, l * 0.9), q == 1 and LILAC or ORCHID, rng:NextNumber(0.45, 0.65), { grow = 0.08, wait = (q - 1) * 0.04, mat = NEON })
					p += round(a) * l * 0.85
					a += rng:NextNumber(-0.6, 0.6)
					l *= 0.7
				end
			end
			-- камни: чуть оторвались от земли, и их тут же вбило обратно. Тяжесть здесь вчетверо больше
			for i = 1, many(24, 8) do
				local d = round(i * 2.4)
				local p = face + brink(i * 2.4, sq) * r * rng:NextNumber(0.45, 1) + V(0, 0.5, 0)
				if not blocks(rig, p, 2.2) then
					Forms.fling("cobble" .. i % 3 + 1, p, d * rng:NextNumber(14, 34) + V(0, rng:NextNumber(20, 38), 0), rng:NextNumber(0.6, i % 5 == 0 and 2.2 or 1.4) * k, shade(color), { mat = mat, g = 210, floor = top + 0.3, life = rng:NextNumber(0.7, 1.05) })
				end
			end
			-- низкая волна пыли
			dust(face + V(0, 0.6, 0), 34, 2.4 * k, 38, color)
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
		local k, sq = scaleOf(b, 7.5), b.box
		local box = c and c.box or place(s, rig, k)
		if c then
			c.went = true
		end
		local L0, g, C = box.L, box.g, box.c
		local color, mat = kit.stuff(g)
		local HOLD = b.go or S.ShoalHold
		local FLY = b.t - HOLD
		if focus then
			Fx.sync(b.t) -- стоп-кадры на рывках не должны задержать падение: урон придёт по часам сервера
			Cine.night(0.56, b.t + 0.8)
			Cine.hold(4, HOLD)
		end

		-- ВРЕМЯ: AT[1] ком смяло в куб, дальше три рывка
		local AT, SIZE, JERK = {}, { 1, 0.68, 0.45, 0.27 }, 0.09
		for i, q in S.ShoalCrush do
			AT[i] = HOLD * q
		end
		local roof = math.max(3, kit.room(C + V(0, 1, 0), 24))
		local high = math.min(L0 * 0.8 + 0.6 * k, roof - 2)

		-- на какую долю проседает земля в каждом рывке. press.hit: когда упал куб
		local STEP, press = { 0.1, 0.1, 0.13, 0.15 }, {}
		-- глубина по рядам от середины. У квадрата девять блоков уходят вниз целиком, соседи только наклоняются
		local function deepOf(row)
			return (sq and { 1, 1, 0.35 } or { 1, 1, 0.72, 0.34 })[row + 1]
		end
		local function me()
			return alive(rig) and rig.frames.root * Vector3.zero or nil
		end

		-- ОТКУДА летят камни: по кругу, не из-под героя
		local function start(i, n, far)
			local d = sq and inside(i, n, s.r * 0.92, true, far) or round(i * 2.4 + rng:NextNumber(-0.3, 0.3)) * s.r * far * math.sqrt((i - 0.3) / n)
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
				f.h, f.z, f.j = hold("cobble" .. i % 3 + 1, shade(color), mat), rng:NextNumber(1.1, 2.3) * k * (1.12 - 0.12 * j), j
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
		if not sq then
			Light.ripple(CF(g + V(0, 0.4, 0)), s.r * 0.3, s.r * 1.3, 0.3 * k, ORCHID, 0.36, { bright = 1.1 })
		end
		dust(g + V(0, 0.8, 0), 16, 1.6 * k, 16, color)

		-- core: чёрная точка, которая всё тянет. heart: свет внутри, виден в трещинах
		local core, heart, cage = hold("ball1", INKY, SMOOTH), hold("ball1", VIOLET), hold("cube1", VIOLET)
		local halo, tail, wake, mark = Light.board("glow", { bright = 1.3, z = -1 }), Light.line("glow", { bright = 1.6, z = -0.2 }), Light.line("solid", { bright = 2 }), outline(sq, { bright = 1 })
		local light = lamp(26 * k)
		for _, h in { core, heart, cage, halo, tail, wake, mark, light } do
			table.insert(list, h)
		end
		local P, L, sink, spin = C + V(0, high, 0), L0, 0, rng:NextNumber(0, TAU)
		local lean = ANG(0.2, 0, -0.14)
		local land, from, mid, boom, jolt = nil, nil, nil, nil, Vector3.zero
		-- середина зоны удара: у квадрата по той же формуле, что на сервере
		local function goal()
			local raw = rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or b.a
			return ground(sq and S.square(b, raw, me() or s.a) or raw)
		end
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
			local still = ss(AT[3] + 0.05, AT[4], t) -- замер и целится

			-- МЕСТО. Герой провалился в яму: куб опускается за ним. Под конец он тяжелеет и проседает
			if alive(rig) and t < HOLD then
				local me = rig.frames.torso * Vector3.zero
				if V(me.X - g.X, 0, me.Z - g.Z).Magnitude < 9 then
					sink = math.max(sink, sink + (math.max(0, g.Y - me.Y + 2.5) - sink) * math.min(1, dt * 6))
				end
			end
			jolt *= math.exp(-dt * 16)
			local shake = (0.05 * shiver + 0.035 * still) * k
			P = C + V(0, high - sink * ss(AT[1], AT[4], t) - 0.9 * k * still, 0) + jolt + V(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake))
			spin += dt * (1.1 + 2.4 * (1 - crush)) * (1 - (sq and 1 or 0.8) * (still > 0 and sq and 1 or still))
			if t >= HOLD then
				if not land then
					-- прицел запоминается в момент броска
					local aim = goal()
					mid = aim
					if alive(rig) then
						-- бьём себе под ноги: куб падает рядом с героем, а не в него
						local me = rig.frames.root * Vector3.zero
						if V(aim.X - me.X, 0, aim.Z - me.Z).Magnitude < 3.2 then
							aim = V(me.X, aim.Y, me.Z) + box.f * 3.2
						end
					end
					land, from = ground(aim), P
					mid = sq and mid or land
					-- яма уже есть: плиты стоят от её краёв, а не со дна
					local top = V(mid.X - g.X, 0, mid.Z - g.Z).Magnitude < (sq and 3 or s.r + 3) and math.clamp(g.Y, land.Y, land.Y + 9) or land.Y
					boom = top
					task.delay(FLY * 0.4, rain, V(mid.X, top, mid.Z), b.r * 0.95, many(16, 5), 26 * k, k, FLY * 0.6, sq)
					Fx.heroSound(heroId, "e4", from)
					Fx.heroSound(heroId, "k2", from, 0.8)
					if focus then
						Cine.punch(5)
					end
				end
				local q = math.min(1, (t - HOLD) / FLY)
				P = from:Lerp(land + V(0, L * 0.5, 0), q ^ 3.4)
				if q >= 1 and boom then
					smash(land, mid, boom, b.r, k, rig, heroId, focus, color, mat, sq)
					press.hit = os.clock()
					if V(mid.X - g.X, 0, mid.Z - g.Z).Magnitude > (sq and 3 or S.Cell * 1.5) then
						-- герой увёл прицел: там земля просядет сама
						lib.sag(V(mid.X, boom, mid.Z), sq and 0 or 1, sq and many(3, 2) or many(3, 1), 2.2 * k, nil, { me = me, dark = true, fall = sq and deepOf or nil })
					end
					boom = nil
				end
			end
			-- перед падением куб встаёт ровно по блокам
			local even = sq and still or 0
			local turn = spin + (math.round(spin / (math.pi / 2)) * math.pi / 2 - spin) * even
			local Q = CF(P) * ANG(0, turn, 0) * lean:Lerp(CF(), even)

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
			local heat = VIOLET:Lerp(ORCHID, dark):Lerp(LILAC, flash ^ 1.5)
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
			light.put(P - box.f * (L * 0.5 + 2.5) + V(0, 1.5, 0), 0.9 + 2.2 * flash + 0.6 * still)
			Fx.keepGlow(0.15 + 0.25 * flash, P)

			-- КУДА УПАДЁТ: тонкий край зоны по земле
			if still > 0 then
				local aim = mid or goal()
				-- над ямой он лежит вровень с её краем, иначе его закроют стенки
				local rimY = V(aim.X - g.X, 0, aim.Z - g.Z).Magnitude < (sq and 3 or s.r + 3) and math.max(g.Y, aim.Y) or aim.Y
				mark.put(V(aim.X, rimY + 0.3, aim.Z), b.r * (sq and 1.15 - 0.15 * still or 1.25 - 0.3 * still), 0.08 * k, VIOLET, boom == nil and land and 1 or 0.4 + 0.6 * (1 - still))
				if land then
					local q = math.min(1, (t - HOLD) / FLY)
					Light.put(tail, from:Lerp(P, math.max(0, q - 0.75)), P, 0.4 * k, L * 1.7, VIOLET, 1, 0.1)
					Light.put(wake, from:Lerp(P, math.max(0, q - 0.55)), P, 0.04, L * 0.5, LILAC, 1, 0.25)
				end
			end
			if focus then
				Cine.squeeze(t < HOLD and 0.22 * dark + 0.3 * still or 0)
			end
		end)
		-- ЗЕМЛЯ ПОД ТЯЖЕСТЬЮ: на каждом рывке проседает на ступень глубже, в ударе продавлена дважды, потом медленно встаёт
		local FIRST = AT[1] - 0.03
		task.delay(FIRST, function()
			lib.sag(g, 0, sq and many(3, 2) or many(4, 3), 2.7 * k, nil, { dark = true, me = me, life = b.t - FIRST + 1.35, fall = deepOf, down = function(u)
				local t, deep = u + FIRST, 0
				for i, at in AT do
					deep += STEP[i] * Forms.over((t - at) / 0.1)
				end
				if press.hit then
					local h = os.clock() - press.hit
					deep += 0.3 * Forms.over(h / 0.08) + 0.22 * Forms.over((h - AGAIN) / 0.1)
					deep *= 1 - ss(0.5, 1.15, h)
				elseif t > b.t + 0.5 then
					deep *= 1 - ss(b.t + 0.5, b.t + 1.1, t)
				end
				return deep
			end })
		end)
		-- мелкие камни у ямы: между рывками подскакивают всё ниже, на рывке их вбивает в пол
		local pins, stuck = {}, {}
		for i = 1, many(18, 6) do
			local at = g + brink(i * 2.4 + 0.7, sq) * s.r * (sq and rng:NextNumber(1.06, 1.5) or rng:NextNumber(1.05, 1.9))
			if not blocks(rig, at, 2) then
				local e = { at = at, z = rng:NextNumber(0.5, 1.3) * k, up = rng:NextNumber(0.9, 2) * k, rot = spun(), h = hold("cobble" .. i % 3 + 1, shade(color), mat) }
				table.insert(pins, e)
				table.insert(stuck, e.h)
			end
		end
		Forms.act(b.t + 0.7, stuck, function(t)
			local was, nxt, low = 0.05, AT[1], 0
			for i, at in AT do
				if t >= at then
					was, nxt, low = at, AT[i + 1] or b.t, i
				end
			end
			local q = math.clamp((t - was) / (nxt - was), 0, 1)
			-- медленно всплыл, резко вниз
			local y = low < 4 and math.sin(math.min(1, q / 0.8) * math.pi / 2) * (1 - ss(0.86, 1, q)) * (1 - 0.24 * low) or 0
			for _, e in pins do
				if not e.look or t > e.look then
					e.look = t + 0.15
					e.y = ground(e.at + V(0, 2, 0)).Y
				end
				local z = e.z * ss(0, 0.12, t) * (1 - ss(b.t + 0.35, b.t + 0.7, t))
				Forms.put(e.h, CF(V(e.at.X, e.y + e.up * y + z * (0.3 - 0.09 * low), e.at.Z)) * ANG(y * 0.5, y * 0.8, 0) * e.rot, V(z, z, z))
			end
		end)

		-- рывки: грохот, с куба на землю падает кольцо и вдавливает её, крошка сыплется вниз, пыль выдавило из-под него
		for i, at in AT do
			task.delay(at, function()
				Fx.heroSound(heroId, "b2", P, 1.15 - 0.1 * i)
				if i == 4 then
					Fx.heroSound(heroId, "c1", P, 0.8)
				end
				crumbs(P, many(7, 2), L * 0.5, 11, (0.75 - 0.1 * i) * k, color, mat, g.Y + 0.2)
				dust(g + V(0, 0.7, 0), 10, (1.2 + 0.2 * i) * k, 18 + 4 * i, color)
				Light.flare(P, (5 - 0.5 * i) * k * (0.5 + 0.5 * clear(P, 7, 15)), VIOLET, 0.14, { long = 0.5 })
				rain(g, s.r * 0.9, many(3 + 2 * i, 1 + i // 2), P.Y - g.Y, k, 0.06, sq)
				local ring, y0, r0 = outline(sq, { bright = 0.9 }), P.Y - g.Y - L * 0.4, L * (sq and 0.5 or 0.62)
				Forms.act(0.2, { ring }, function(t)
					local q = math.min(1, t / 0.12)
					local w = (0.05 + 0.02 * i) * k * (1 - ss(0.12, 0.2, t))
					-- квадрат садится ровно в край зоны, круг разбегается дальше
					local half = r0 + (s.r * (sq and 1 or 1.15) - r0) * q + (sq and 0 or 12 * math.max(0, t - 0.12))
					ring.put(g + V(0, math.max(0.3, y0 * (1 - q * q)), 0), half, w + 0.01, VIOLET, 0.45)
				end)
				lib.nudge(P, 0.25 + 0.1 * i, i == 4 and 0.05 or 0.02, focus)
				if i == 4 and alive(rig) then
					-- щелчок: клинок вошёл до упора
					Light.flare(hand(rig, "L", 1.7):Lerp(hand(rig, "R", 1.7), 0.5), 3.4 * rig.scale, VIOLET, 0.2, { long = 1 })
				end
			end)
		end
	end

	-- общие помощники для Leaden.luau
	Cube.lib = { round = round, blocks = blocks, clear = clear, lamp = lamp, dust = dust, crumbs = crumbs, shade = shade, spun = spun, slabs = slabs }
	return Cube
end
