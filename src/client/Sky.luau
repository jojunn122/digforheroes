-- SKYBREAKER (Hodrek), кулак из осколков неба. Главная картинка: он бьёт в воздух, небо лопается паутиной, выбитые осколки слетаются в раскрытую ладонь,
-- она сжимается в кулак выше героя, и кулак впечатывается туда, куда смотрит курсор. В земле остаётся его отпечаток.
-- Сила идёт трещинами от одной точки: бисенто в земле, рука, воздух, небо, кулак, земля.
-- ready: замах, burst: удар и всё после него. Время общее с сервером, из SkillShapes: S.SkyOpen ладонь собралась, S.SkyShut сжалась, S.orbAt(far, доля пути) полёт, S.SkyAgain второй толчок, S.SkyFree кулак рассыпался.
-- Место кулака в любой миг считает одна функция pose: по ней живут осколки, свет, кольца и вмятина.
-- Формы из FxSkyMesh: sky1..38 (осколки, ноль у всех общий), skycore1, 2 (свет внутри), skyrim1 (контур сжатого кулака), skyhole1 (дыра в небе), skyprint1 (вмятина).
-- Свет белый, бирюза только в щелях. Камень всегда цвета того места, куда попал.
return function(Fx, kit, lib)
	local Sky = {}
	local Forms, Light, Cine, Drop = Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local ground, flatDir, alive, ss, out3, lie = lib.ground, lib.flatDir, lib.alive, lib.ss, lib.out3, lib.lie
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, ICE, SEA, NIGHT = hex("FFFFFF"), hex("D6FFFA"), hex("2FE3D6"), hex("04101C")
	local DEEP, PALE = hex("2F74B8"), hex("E6F7FF") -- небо у запястья и у костяшек
	local LOW = kit.QUALITY < 1
	local UP, HIDE, PI, TAU = V(0, 1, 0), CF(0, 1e4, 0), math.pi, math.pi * 2
	local SOFT = 0.15 -- какая доля тряски осталась: владелец просил почти убрать
	local rng = Random.new()
	local WHO, FINGERS, WEB = Forms.sky.skyfist, Forms.sky.fingers, Forms.sky.skyweb
	local N = #WHO

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	local function many(n, few)
		return LOW and few or n
	end
	local function hold(name, color, mat, tr)
		local h = Forms.take(name, color, mat or SMOOTH, tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	-- событие по часам кадров: в стоп-кадре ждёт вместе со всеми
	local function when(t, fn)
		Forms.act(t + 1, nil, function(now)
			if now >= t then
				fn()
				return true
			end
		end)
	end
	local function jolt(k, pos)
		Fx.addShake(k * math.sqrt(SOFT), pos)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame or CF(0, 20, 20)
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function spun()
		return ANG(rng:NextNumber(0, TAU), rng:NextNumber(0, TAU), 0)
	end
	local function fist(rig)
		local p, arm = rig.frames.gripL, rig.frames.foreL or rig.frames.armL
		return (p or (arm * CF(0, -1.5 * rig.scale, 0)).Position) - arm.UpVector * 0.25 * rig.scale
	end
	-- от направления a к направлению b по дуге
	local function swing(a, b, q)
		local w = math.acos(math.clamp(a:Dot(b), -1, 1))
		if w < 1e-3 or w > PI - 1e-3 then
			return q < 0.5 and a or b
		end
		return (a * math.sin((1 - q) * w) + b * math.sin(q * w)) / math.sin(w)
	end
	-- кулак в точке pos: костяшки смотрят по axis, сжатые пальцы в сторону side
	local function hand(pos, axis, side)
		local z = -axis.Unit
		local x = side - z * side:Dot(z)
		x = x.Magnitude > 0.05 and x.Unit or (math.abs(z.Y) > 0.9 and Vector3.xAxis or z:Cross(UP).Unit)
		return CFrame.fromMatrix(pos, x, z:Cross(x), z)
	end
	-- камни одного места чуть разные
	local function shade(color)
		return rng:NextNumber() < 0.3 and color:Lerp(WHITE, rng:NextNumber(0, 0.12)) or color:Lerp(NIGHT, rng:NextNumber(0, 0.3))
	end
	-- клуб пыли идёт от точки по земле
	local function dust(pos, n, r, speed, size, color)
		for i = 1, n do
			local d = round((i + rng:NextNumber(-0.3, 0.3)) / n * TAU)
			kit.puff(pos + d * r + V(0, size * 0.25, 0), 2, { texture = kit.PUFF, color = color:Lerp(WHITE, 0.25), color2 = color:Lerp(NIGHT, 0.3), size = size * 0.7, size2 = size * 1.8, tr = 0.55, life = 0.85, speed = speed * 0.5, up = 2 })
		end
	end
	-- камни вылетают из точки. n0: куда в среднем
	local function rocks(pos, n, r, speed, size, color, mat, n0, floor)
		for i = 1, n do
			local d = round((i + rng:NextNumber(-0.4, 0.4)) / n * TAU)
			local up = n0 or UP
			d = (d - up * d:Dot(up)) * 0.75 + up * rng:NextNumber(0.6, 1.5)
			Forms.fling("cobble" .. i % 3 + 1, pos + d * r, d * speed * rng:NextNumber(0.6, 1.1), size * rng:NextNumber(0.5, 1.5), shade(color), { mat = mat, g = 90, floor = floor, life = rng:NextNumber(0.7, 1.15) })
		end
	end

	-- трещины расходятся от края вмятины, а не через неё. r0: откуда, len: длина
	local function rifts(pos, n, r0, len, life, color, glow)
		for i = 1, n do
			local a = (i + rng:NextNumber(-0.3, 0.3)) / n * TAU
			local at = pos + round(a) * r0 + V(0, 0.08, 0)
			for q = 1, 3 do
				local l = len * rng:NextNumber(0.3, 0.45) * (1.15 - 0.2 * q)
				local d = round(a + (q % 2 * 2 - 1) * rng:NextNumber(0.1, 0.45))
				local rot, w = CFrame.lookAt(Vector3.zero, d), len * (0.075 - 0.018 * q)
				Forms.stay("needle", at, rot, V(w, 0.12, l), color, life * rng:NextNumber(0.85, 1), { grow = 0.08, wait = (q - 1) * 0.04 })
				if glow and not LOW and q == 1 then
					Forms.stay("needle", at + V(0, 0.05, 0), rot, V(w * 0.4, 0.12, l * 0.9), glow, life * 0.5, { grow = 0.08, wait = (q - 1) * 0.04, mat = NEON })
				end
				at += d * l * 0.9
			end
		end
	end

	-- ЗЕМЛЯ ПРОСЕЛА. Настоящий блок только прячем на этом экране и ставим такой же ниже. Под вмятиной (радиус r) все садятся ровно, чтобы она лежала целиком,
	-- дальше всё мельче и с наклоном к середине. down(t): доля глубины, rig: под его ногами и рядом с ним земля целая
	local function press(g, r, rows, deep, rig, life, early, down)
		local C = S.Cell
		local function near(p)
			local me = alive(rig) and rig.frames.root * Vector3.zero
			return me and me.Y > p.Y - 1 and V(me.X - p.X, 0, me.Z - p.Z).Magnitude or 1e3
		end
		for x = -rows, rows do
			for z = -rows, rows do
				local h = kit.cast(g + V(x * C, 5, z * C), V(0, -11, 0))
				local b = h and h.Instance
				-- сундуки, руда с табличкой и ворота данжа стоят как стояли. Цельный пол арены не прячем
				if not b or not b:IsA("BasePart") or b.Transparency > 0.05 or #b:GetChildren() > 0 or math.abs(b.Size.X - C) > 0.5 or math.abs(b.Size.Y - C) > 0.5 then
					continue
				end
				local at = V(b.Position.X, h.Position.Y, b.Position.Z)
				-- стена: над блоком стоит другой, проседать нечему. И не у самой камеры, иначе копия закроет экран
				local over = kit.cast(at + V(0, C + 0.5, 0), V(0, -C, 0))
				if near(at) < C * 0.75 or over and over.Position.Y > at.Y + 1 or (eye().Position - at).Magnitude < C * 1.8 then
					continue
				end
				local far = V(at.X - g.X, 0, at.Z - g.Z)
				local out = math.max(0, far.Magnitude - r) / C
				local low = deep * (out == 0 and 1 or math.max(0, 0.75 - 0.3 * out) * rng:NextNumber(0.8, 1.2))
				if low < 0.1 then
					continue
				end
				local tip = out > 0 and V(-far.Z, 0, far.X).Unit * -0.09 or Vector3.zero
				local base, q = lie(at, life), lib.take("box", b.Color, 1, b.Material)
				lib.act(life, function(t)
					if not b.Parent then
						q.Transparency = 1 -- блок сломали: копии тоже нет
						return
					end
					local k = down(t - early - far.Magnitude / 190) * ss(C * 0.7, C * 1.6, near(at))
					b.LocalTransparencyModifier = 1
					q.Size, q.CFrame, q.Transparency = V(C, C, C), CF(base.p + V(0, -low * k - C / 2, 0)) * ANG(tip.X * k, 0, tip.Z * k), 0
				end, function()
					if b.Parent then
						b.LocalTransparencyModifier = 0
					end
					lib.give("box", q)
				end)
			end
		end
	end

	---------------------------------------------------------------------------
	-- ТРЕЩИНЫ НА РУКЕ: белые нити зигзагом бегут от плеча к кулаку по настоящей руке скина (R15 и R6) или по руке модели
	local ARM = { ["Left Arm"] = 1, LeftUpperArm = 1, LeftLowerArm = 2, LeftHand = 3 }
	local function arm(rig)
		local out = {}
		if rig.bare and rig.realBody then
			for _, p in rig.realBody() do
				if ARM[p.Name] then
					table.insert(out, { cf = p.CFrame, s = p.Size / 2, n = ARM[p.Name] })
				end
			end
			table.sort(out, function(a, b)
				return a.n < b.n
			end)
		end
		if #out == 0 then
			local s = rig.scale
			local a, b, c = rig.frames.armL.Position, rig.frames.foreL and rig.frames.foreL.Position, fist(rig)
			for _, q in b and { { a, b }, { b, c } } or { { a, c } } do
				local d = q[1] - q[2]
				if d.Magnitude > 0.05 then
					local cf = CFrame.lookAt((q[1] + q[2]) / 2, q[1], math.abs(d.Unit.Y) > 0.95 and Vector3.xAxis or UP) * ANG(-PI / 2, 0, 0)
					table.insert(out, { cf = cf, s = V(0.44 * s, d.Magnitude / 2, 0.44 * s) })
				end
			end
		end
		return out
	end
	local function veins(c, wind)
		local rig = c.rig
		local k = rig.scale
		local first = arm(rig)
		local steps = #first == 1 and 6 or 2 -- у R6 рука одна и длинная
		local threads, list = {}, {}
		for j = 1, many(4, 2) do
			-- нить идёт по своей грани и не режет угол
			local th = { face = LOW and j * 2 - 1 or j, off = {} }
			local n = #first * steps
			for i = 0, n do
				th.off[i] = (i % 2 * 2 - 1) * rng:NextNumber(0.25, 0.8)
			end
			th.lines = {}
			for i = 1, n do
				th.lines[i] = Light.line("solid", { bright = 1.5, z = 0.12 })
				table.insert(list, th.lines[i])
			end
			threads[j] = th
		end
		local start = S.PlantAt + 0.02
		local span = wind - 0.14 - start
		Forms.act(wind + 0.42 - start, list, function(t)
			if not alive(rig) then
				return true
			end
			local parts = arm(rig)
			local bye = ss(wind + 0.12 - start, wind + 0.42 - start, t)
			local run = t / span
			-- в миг удара вспыхнули толще
			local beat = 1 + 0.7 * math.exp(-((t - (wind - start)) * 22) ^ 2)
			for j, th in threads do
				local n = #th.lines
				local prev
				for i = 0, n do
					local m = math.min(#parts, math.max(1, math.ceil(i / steps)))
					local q = parts[m]
					local v = i == 0 and 1 or 1 - 2 * ((i - 1) % steps + 1) / steps
					local o, f = th.off[i] or 0, th.face
					local x = f == 1 and q.s.X + 0.03 or f == 3 and -q.s.X - 0.03 or o * q.s.X
					local z = f == 2 and q.s.Z + 0.03 or f == 4 and -q.s.Z - 0.03 or o * q.s.Z
					local p = q.cf * V(x, v * q.s.Y * 0.98, z)
					if i > 0 then
						local on = math.clamp((run * 1.15 - j * 0.04) * n - (i - 1), 0, 1)
						if on > 0 and bye < 1 then
							local w = 0.085 * k * beat * (1 - bye)
							Light.put(th.lines[i], prev, prev:Lerp(p, on), w, w * 0.8, WHITE, bye * 0.7)
						else
							Light.off(th.lines[i])
						end
					end
					prev = p
				end
			end
		end, start)
	end

	-- ВОЗДУХ КАК ТКАНЬ: он схватил его кулаком и оттянул назад. Нити идут от круга перед ним к кулаку, круги на них сжимаются
	local function cloth(c, wind)
		local rig, k = c.rig, c.k
		local n = many(10, 5)
		local lines, hoops, list = {}, {}, {}
		for i = 1, n do
			lines[i] = Light.line("solid", { bright = 1.2, n = LOW and 6 or 12 })
			table.insert(list, lines[i])
		end
		for i = 1, many(3, 1) do
			hoops[i] = Light.hoop("solid", { bright = 1.2 })
			table.insert(list, hoops[i])
		end
		local start = S.PlantAt + 0.16
		local span = wind - start
		Forms.act(span + 0.05, list, function(t)
			if not alive(rig) then
				return true
			end
			local q = t / span
			local tip = fist(rig)
			local root = rig.frames.root * Vector3.zero
			local mid = V(root.X, c.feet.Y + 3.6 * k, root.Z) + c.view * 3.4 * k
			local axis = (tip - mid).Unit
			local side = axis:Cross(UP).Unit
			local top = side:Cross(axis)
			-- за 0.12 с до удара всё замирает
			local shiver = 0.05 * k * (1 - ss(0.62, 0.78, q))
			local tr = 1 - 0.75 * ss(0, 0.5, q)
			local gone = q > 1
			for i, h in lines do
				if gone then
					Light.off(h)
					continue
				end
				local a = i / n * TAU
				local r = (3.5 + 0.4 * math.sin(i * 2.4)) * k
				local p = mid + (side * math.cos(a) + top * math.sin(a)) * r
				Light.put(h, p, tip, 0.09 * k, 0.03 * k, WHITE, 0.55 + 0.45 * tr, tr, p:Lerp(mid, 0.75) + axis * shiver * math.sin(t * 60 + i), tip:Lerp(mid, 0.6))
			end
			for i, h in hoops do
				-- круг едет по нитям к кулаку и сжимается
				local u = gone and 1 or ss(0, 1, q) * (0.35 + 0.17 * i)
				Light.putHoop(h, CFrame.fromMatrix(mid + (tip - mid) * u ^ 1.3, side, axis), gone and 0 or 3.3 * k * (1 - u) ^ 2.2 + 0.1, 0.07 * k, WHITE, tr)
			end
		end, start)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Sky.ready(c, s, wind, heroId, focus)
		local rig, k = c.rig, c.k
		-- куда он бьёт: ровно вперёд или вниз, но небо всегда остаётся перед ним
		local d = s.d or c.dir
		c.pitch = math.clamp(math.asin(math.clamp(d.Y, -1, 1)), -1.1, 0.3)
		c.view = c.dir * math.cos(c.pitch) + UP * math.sin(c.pitch)
		if focus then
			task.delay(S.PlantAt, function()
				Cine.night(0.42, wind - S.PlantAt + S.SkyShut)
			end)
		end
		task.delay(S.PlantAt, function()
			if not alive(rig) then
				return
			end
			-- бисенто в земле: трещины от пятки, крошка, без колец и света
			local at = rig.bisCf and ground(V(rig.bisCf.Position.X, c.feet.Y + 1, rig.bisCf.Position.Z)) or c.feet
			local color, mat = kit.stuff(at)
			Forms.cracks(at, 6, 2.7 * k, 1.9, NIGHT, WHITE)
			rocks(at, many(7, 3), 0.4 * k, 13, 0.55 * k, color, mat, nil, at.Y + 0.15)
			dust(at, many(4, 2), 0.6 * k, 5, 1.5 * k, color)
			Fx.heroSound(heroId, "pl", at)
			jolt(0.55, at)
			task.delay(0.1, function()
				if alive(rig) then
					Fx.heroSound(heroId, "c1", c.feet)
				end
			end)
		end)
		veins(c, wind)
		cloth(c, wind)
		if focus then
			Forms.act(wind, nil, function(_, q)
				Cine.squeeze(0.35 * ss(0.5, 0.95, q))
			end)
		end
	end

	---------------------------------------------------------------------------
	-- ПАУТИНА В НЕБЕ: лопнула от точки удара, посередине тёмная дыра, откуда вырвало осколки. Дыра быстро зарастает, трещины гаснут от середины
	-- low: на сколько герой уже провалился, небо едет вместе с ним
	local function crackle(face0, R, low)
		local lines, list = {}, {}
		local function line(a, b, from, w, dark)
			local h = Light.line("solid", { bright = 1.5, z = 0.1, n = 1 })
			local ink = dark and not LOW and Light.line("solid", { le = 0, z = -0.1 }) or nil
			table.insert(lines, { h = h, ink = ink, a = a, b = b, from = from, w = w })
			table.insert(list, h)
			if ink then
				table.insert(list, ink)
			end
		end
		local function at(p, f)
			return V(p[1], p[2], 0) * R * (f or 1)
		end
		-- луч с изломом: стекло трескается неровно, а не как сеть паука
		local function bent(a, b, from, to, w, dark)
			local d = b - a
			local kink = a + d * rng:NextNumber(0.4, 0.62) + V(-d.Y, d.X, 0) * rng:NextNumber(0.07, 0.17) * (rng:NextNumber() < 0.5 and 1 or -1)
			if LOW then
				return line(a, b, from, w, dark)
			end
			line(a, kink, from, w, dark)
			line(kink, b, (from + to) / 2, w * 0.8, dark)
			if rng:NextNumber() < 0.6 then
				-- веточка вбок
				line(kink, kink + (kink - a) * rng:NextNumber(0.5, 0.9) + V(-d.Y, d.X, 0) * rng:NextNumber(-0.3, 0.3), (from + to) / 2, w * 0.45)
			end
		end
		for i, ray in WEB do
			local nxt = WEB[i % #WEB + 1]
			local long = i % 3 == 0 and 1.25 or i % 3 == 1 and 0.95 or 0.72
			line(Vector3.zero, at(ray[1]), 0, 0.17, true)
			bent(at(ray[1]), at(ray[2]), 0.24, 0.55, 0.15, true)
			bent(at(ray[2]), at(ray[3], long), 0.55, 0.95, 0.11, true)
			-- поперечные: у дыры почти все, дальше только местами
			if i % 5 ~= 2 then
				line(at(ray[2]), at(nxt[2]), 0.6, 0.11, true)
			end
			if not LOW and i % 3 == 0 then
				line(at(ray[3], 0.85), at(nxt[3], 0.7), 0.9, 0.07)
			end
		end
		local hole = hold("skyhole1", WHITE)
		table.insert(list, hole)
		Forms.act(0.78, list, function(t)
			local face = face0 + V(0, low(), 0)
			local front = 1.6 * out3(t / 0.09)
			local shut = ss(0.2, 0.44, t)
			local bye = ss(0.42, 0.78, t)
			for _, l in lines do
				local on = math.clamp((front - l.from) * 4, 0, 1)
				local w = l.w * (1 + 1.6 * math.exp(-t * 16)) * (1 - ss(0, 1, bye * 1.7 - 0.7 * (1 - l.from)))
				if on > 0 and w > 0.004 then
					local a, b = face * l.a, face * l.a:Lerp(l.b, on)
					Light.put(l.h, a, b, w, w * 0.75, t < 0.12 and WHITE or ICE, 0.05 + 0.6 * bye)
					if l.ink then
						Light.put(l.ink, a, b, w * 2.6, w * 2, NIGHT, 0.45 + 0.55 * bye)
					end
				else
					Light.off(l.h)
					if l.ink then
						Light.off(l.ink)
					end
				end
			end
			local z = R * 1.02 * math.clamp((t - 0.03) / 0.05, 0, 1) * (1 - shut)
			Forms.put(hole, z > 0.05 and face or HIDE, V(z, z, R * (1 - shut)))
		end)
	end

	---------------------------------------------------------------------------
	-- ГДЕ СОБЕРЁТСЯ КУЛАК И КУДА ОН ВОЙДЁТ
	local function plan(shapes, c)
		local rig = c and alive(c.rig) and c.rig or nil
		local boom = shapes[#shapes]
		local d, k = shapes[1].d, c and c.k or 1
		local cam = eye()
		local me = rig and rig.frames.root * Vector3.zero or shapes[1].a - d * 3.5
		local feet = ground(V(me.X, me.Y + 1, me.Z))
		-- drop: бьёт под себя. Тогда кулак ложится за героем, если смотреть с экрана, и виден сбоку
		local drop = d.Y < -0.82
		local f = drop and flatDir(cam.LookVector) or flatDir(d)
		local right = f:Cross(UP)
		local L = (drop and 6.6 or 8.6) * math.sqrt(k)
		L = math.clamp(kit.room(feet + V(0, 3, 0), 30) / 1.7, L * 0.55, L)
		local P = { me = me, feet = feet, f = f, right = right, L = L, k = k, drop = drop, d = d, boom = boom, eye = cam.Position }
		if drop then
			-- в узкой шахте сбоку стена: ближе к герою
			local wall = kit.cast(feet + V(0, 4, 0), f * 9)
			local free = wall and (wall.Position - me).Magnitude or 9
			P.at = feet + f * math.min(5.4, free) - right * 0.1 * L + V(0, 0.66 * L, 0)
			P.axis = (right * 0.95 - UP * 0.2 - f * 0.1).Unit
			P.dig = (right * 0.42 - UP * 0.9 - f * 0.12).Unit
		else
			P.at = feet + f * 0.92 * L + V(0, 1.12 * L, 0)
			P.axis = (f * 0.4 + UP * 0.92).Unit
			local a = math.min(math.asin(d.Y), -1.3)
			P.dig = f * math.cos(a) + UP * math.sin(a)
		end
		-- куда упрётся: пол под концом удара или стена на пути
		local to = boom.a
		local away = V(to.X - me.X, 0, to.Z - me.Z)
		local need = 0.42 * L + 1.6 * k - away:Dot(f)
		if drop and need > 0 then
			to += f * need
		end
		P.to = to
		local start = feet + V(0, 2.6 * k, 0)
		if not drop then
			local h = kit.cast(start, to - start)
			if h and h.Normal and h.Normal.Y > 0.5 then
				-- дошёл до пола: дальше вдоль него, нет ли там стены
				local low = h.Position + V(0, 2.5, 0)
				local along = V(to.X - low.X, 0, to.Z - low.Z)
				h = along.Magnitude > 0.5 and kit.cast(low, along) or nil
			end
			if h and h.Normal and math.abs(h.Normal.Y) < 0.5 then
				P.wall, P.face, P.block = h.Position, h.Normal, h.Instance
				P.dig = (d - UP * 0.15).Unit
			end
		end
		P.goal = P.wall or ground(V(to.X, feet.Y + 2, to.Z))
		P.hit = P.goal
		return P
	end

	---------------------------------------------------------------------------
	-- УДАР
	function Sky.burst(shapes, c, heroId, focus)
		local rig = c and c.rig
		local P = plan(shapes, c)
		local L, k, d = P.L, P.k, P.d
		local far = (P.boom.a - (shapes[1].a - d * 3.5)).Magnitude
		local T0, T1 = S.OrbStart, S.orbAt(far, 1)
		local from = alive(rig) and fist(rig) or P.feet + V(0, 3 * k, 0) + P.f * 2
		-- небо стоит поперёк удара. Бьёт вниз: лежит почти плашмя перед ним, чтобы не уйти под землю
		local pitch = math.clamp(math.asin(math.clamp(d.Y, -1, 1)), -0.95, 0.25)
		local view = P.f * math.cos(pitch) + UP * math.sin(pitch)
		local R = (P.drop and 5.2 or 7) * math.sqrt(k)
		local flat = CFrame.lookAt(from, from + view)
		local face = flat * CF(0, R * (P.drop and 0.62 or 0.34), -0.9 * k)
		-- блок под ногами сломался от удара, и герой падает: небо и кулак опускаются с ним, пока кулак не сорвался
		local sink = 0
		local function low()
			return sink
		end
		crackle(face, R, low)
		Light.flare(from + view * 0.5, 3.4 * k, ICE, 0.13, { long = 0.5 })
		if focus then
			Cine.hold(P.drop and 4 or 7, T1 + 0.25)
			Cine.punch(3)
			Fx.sync(T1)
		end
		jolt(1, from)
		kit.light(from + view, WHITE, 22, 3, 0.25)

		-------------------------------------------------------------------------
		-- МЕСТО КУЛАКА: собрался, отошёл назад, рванул, вошёл, вошёл глубже
		local spot, drift = P.goal, 0 -- точка поверхности, куда он упёрся; с какой скоростью она уходит вниз
		-- высота кулака: в полёте растёт
		local function big(t)
			return L * (1 + (P.drop and 0.1 or 0.35) * ss(T0, T1, t))
		end
		local function pose(t)
			local side = P.eye - P.at
			if t < T0 then
				-- растёт из дыры вверх, перед броском отходит назад
				local pull = ss(S.SkyShut, T0, t)
				local rise = out3(t / S.SkyOpen)
				local axis = P.drop and swing(P.axis, UP, 0.28 * pull) or swing(P.axis, UP, 0.5 * pull)
				local p = P.at + V(0, sink - 0.35 * L * (1 - rise), 0) - (P.drop and P.dig or P.f) * 0.16 * L * pull
				return hand(p, axis, side) * ANG(0, 0, 0.35)
			end
			local u = math.clamp((t - T0) / (T1 - T0), 0, 1)
			local q = u ^ S.OrbPush
			local p0 = P.at + V(0, sink, 0) - (P.drop and P.dig or P.f) * 0.16 * L
			local a0 = P.drop and swing(P.axis, UP, 0.28) or swing(P.axis, UP, 0.5)
			local deep = 0
			if t > T1 then
				local n, m = t - T1, t - T1 - S.SkyAgain
				-- сначала вошли костяшки, пальцы ещё видны. Второй толчок вбивает по запястье
				deep = (P.wall and 0.3 or 0.16) * math.min(1, n / 0.05) + 0.02 * math.exp(-n * 14) * math.sin(n * 50) + (P.wall and 0.17 or 0.3) * math.clamp(m / 0.06, 0, 1) ^ 1.5
			end
			local p2 = spot + P.dig * (deep - 0.52) * big(t)
			local p1 = p0:Lerp(p2, 0.42) + V(0, (P.drop and 0.05 or 0.16) * (p2 - p0).Magnitude, 0)
			local p = p0:Lerp(p1, q):Lerp(p1:Lerp(p2, q), q)
			return hand(p, swing(a0, P.dig, ss(0, 0.8, u)), P.eye - p) * ANG(0, 0, 0.35)
		end
		-- блоки под кулаком ломаются по пути и в ударе: каждый раз заново ищем, где пол
		local look = 0
		local function follow(t, dt)
			if t < T0 and alive(rig) then
				sink += math.clamp(math.min(0, (rig.frames.root * Vector3.zero).Y - P.me.Y) - sink, -60 * dt, 60 * dt)
			end
			if t > look then
				look = t + 0.06
				if P.wall then
					if P.block and not P.block.Parent then
						-- стену проломил: летит дальше, до следующей или до пола
						local h = kit.cast(P.goal, P.to - P.goal)
						P.goal, P.block = h and h.Position or P.to, h and h.Instance
					end
				else
					P.goal = kit.ground(V(P.goal.X, P.goal.Y + 2, P.goal.Z), 16) or V(P.goal.X, math.max(P.goal.Y - 14, math.min(P.goal.Y, P.boom.a.Y)), P.goal.Z)
				end
			end
			local off = P.goal - spot
			if off.Magnitude > 0.05 then
				drift += 260 * dt
				spot += off.Unit * math.min(off.Magnitude, drift * dt)
			else
				drift = 0
			end
		end

		-------------------------------------------------------------------------
		-- ОСКОЛКИ. Плоскими кусками вылетают из паутины и садятся на свои места: ладонь, запястье, пальцы, большой палец последним
		local S0 = V(L, L, L)
		local list, info = {}, {}
		for i = 1, N do
			local g, n = WHO[i][1], WHO[i][2]
			local mid = Forms.mid("sky" .. i)
			local a, r = i * 2.39996, math.sqrt((i - 0.5) / N)
			local deep = math.clamp((mid.Z + 0.55) / 1.5, 0, 1)
			local color = PALE:Lerp(DEEP, math.clamp(deep ^ 0.8 + rng:NextNumber(-0.1, 0.1), 0, 1))
			local tr = V(math.cos(a) * r, math.sin(a) * r, 0) * R * 0.9
			local late = g == 0 and (n == 1 and 0.1 or 0) or g == 3 and 0.22 or 0.08 + 0.07 * g + 0.02 * n
			info[i] = {
				g = g, n = n, mid = mid, color = color, was = nil,
				a = face * tr, rot = (face * ANG(0, 0, a)).Rotation, bend = view * rng:NextNumber(1, 4) + (face:VectorToWorldSpace(tr)) * 0.5,
				born = 0.03 + 0.05 * r, dock = S.SkyOpen * (0.72 + late), tip = rng:NextUnitVector(), z = L * rng:NextNumber(0.85, 1.15),
				free = T1 + S.SkyFree + (1.25 - mid.Z) * 0.09 + rng:NextNumber(0, 0.05), v = nil, p = nil, r = nil,
			}
			list[i] = hold("sky" .. i, color)
			list[i].free = true -- ставим по своей середине: в полёте каждый осколок крутится сам
		end
		-- суставы: где сгибается палец n. Раскрыт на open (1: ладонь, 0: кулак)
		local function joint(e, open)
			if e.g == 0 or open <= 0.001 then
				return CF()
			end
			if e.g == 3 then
				local b = CF(V(0.17, 0.34, 0.45) * S0)
				return b * ANG(0.1 * open, -0.95 * open, 0.35 * open) * b:Inverse()
			end
			local y, z = FINGERS[e.n + 1][1], FINGERS[e.n + 1][2]
			local a, b = CF(V(-0.3, y, z + 0.14) * S0), CF(V(0.3, y, z + 0.12) * S0)
			-- пальцы чуть врозь
			local m = a * ANG((0.6 - e.n * 0.4) * 0.22 * open, 1.32 * open, 0) * a:Inverse()
			return e.g == 1 and m or m * b * ANG(0, 1.15 * open, 0) * b:Inverse()
		end
		local core, claw, rim = hold("skycore1", ICE, NEON), hold("skycore2", ICE, NEON), hold("skyrim1", WHITE, NEON)
		table.insert(list, core)
		table.insert(list, claw)
		table.insert(list, rim)
		local function paint(i, color)
			if info[i].was ~= color then
				info[i].was = color
				Forms.paint(list[i], color)
			end
		end
		local over = T1 + S.SkyFree
		Forms.act(over + 0.95, list, function(t, _, dt)
			follow(t, dt)
			local cf, z0 = pose(t), big(t)
			local now = V(z0, z0, z0)
			local broke = t >= over
			for i = 1, N do
				local e, h = info[i], list[i]
				if t < e.born then
					continue
				end
				if t >= e.free then
					-- ОСЫПАЛСЯ: щели разошлись, куски упали и растаяли
					if not e.v then
						e.v = (e.p - cf.Position) * rng:NextNumber(0.8, 1.6) + V(rng:NextNumber(-2, 2), rng:NextNumber(1, 5), rng:NextNumber(-2, 2))
					end
					local n = t - e.free
					e.v -= V(0, 62 * dt, 0)
					e.p += e.v * dt
					e.r = ANG(e.tip.X * 5 * dt, e.tip.Y * 5 * dt, e.tip.Z * 5 * dt) * e.r
					Forms.put(h, CF(e.p) * e.r, now * math.max(0.01, 1 - ss(0.12, 0.55, n)))
					Forms.fade(h, 0.75 * ss(0.15, 0.5, n))
					continue
				end
				-- кулак сжимается от указательного к мизинцу, большой палец ложится последним
				local w = e.g == 3 and 0.045 or 0.012 * e.n + (e.g == 2 and 0 or 0.008)
				local open = 1 - ss(S.SkyOpen + w, S.SkyShut - 0.045 + w, t)
				local goal = cf * joint(e, open) * CF(e.mid * now)
				local q = math.clamp((t - e.born) / (e.dock - e.born), 0, 1)
				if q < 1 then
					local u = q ^ 1.7
					local bend = e.a + e.bend
					local p = e.a:Lerp(bend, u):Lerp(bend:Lerp(goal.Position, u), u)
					local rot = e.rot:Lerp(goal.Rotation, u * u) * ANG(e.tip.X * 2.4 * u * (1 - u), e.tip.Y * 2.4 * u * (1 - u), 0)
					local z = math.min(1, (t - e.born) / 0.03)
					Forms.put(h, CF(p) * rot, V(e.z, e.z, L * 0.16):Lerp(S0, u) * math.max(0.05, z))
					paint(i, e.color)
				else
					-- встал на место: щелчок света
					local n = t - e.dock
					local pop = 1 + 0.12 * math.max(0, 1 - n / 0.06)
					Forms.put(h, goal, now * pop)
					paint(i, n < 0.05 and WHITE or e.color)
				end
				e.p, e.r = goal.Position, goal.Rotation
			end
			-- СВЕТ В ЩЕЛЯХ: белый в щелчке, в полёте и в ударе, иначе бирюзовый
			local snap = math.exp(-((t - S.SkyShut) / 0.04) ^ 2)
			local flash = math.max(snap, 0.6 * math.exp(-((t - T1) / 0.05) ^ 2), 0.5 * math.exp(-((t - over) / 0.07) ^ 2))
			local on = ss(0.18, S.SkyOpen + 0.02, t) * (1 - ss(over + 0.03, over + 0.16, t))
			local tone = SEA:Lerp(WHITE, 0.4 + 0.45 * flash)
			Forms.put(core, on > 0.02 and cf or HIDE, now * (0.6 + 0.4 * on) * (1 + 0.05 * flash))
			Forms.paint(core, tone)
			local shut = t >= S.SkyShut and not broke
			Forms.put(claw, shut and cf or HIDE, now * (1 + 0.05 * flash))
			Forms.paint(claw, tone)
			Forms.put(rim, shut and cf or HIDE, now)
			Forms.paint(rim, ICE)
			Forms.fade(rim, 0.5 - 0.35 * snap)
		end)
		when(S.SkyShut, function()
			local cf = pose(S.SkyShut)
			Fx.heroSound(heroId, "g3", cf.Position, 1.25)
			Light.ripple(cf * ANG(PI / 2, 0, 0), L * 0.55, L * 0.95, 0.16 * k, WHITE, 0.22)
		end)

		-------------------------------------------------------------------------
		-- ПОЛЁТ: слои воздуха лопаются тонкими кольцами, за запястьем тянутся нити, внизу летят камни
		local loop
		when(T0, function()
			loop = Fx.heroLoop(heroId, "o1", P.at)
		end)
		local tails = {}
		for i = 1, many(7, 3) do
			tails[i] = Light.line("solid", { bright = 1.4 })
		end
		local shard = 0
		Forms.act(T1 - T0, tails, function(t, u)
			local cf = pose(t + T0)
			local v = (cf.Position - pose(math.max(T0, t + T0 - 0.03)).Position)
			for i, h in tails do
				local a = i / #tails * TAU + 0.4
				local p = cf * (V(math.cos(a) * 0.52, math.sin(a) * 0.52, 0.35 + 0.1 * (i % 3)) * L)
				p = cf.Position + (p - cf.Position) * (big(t + T0) / L)
				Light.put(h, p, p - v * (1.6 + 0.7 * (i % 3)), 0.14 * k, 0.02, WHITE, 0.25, 1)
			end
			if t >= shard and u < 0.95 then
				shard = t + (LOW and 0.09 or 0.035)
				local p = cf * (V(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.4, 0.4), 1.1) * L)
				Forms.fling("glass" .. rng:NextInteger(1, Forms.glass), p, v * 9 + rng:NextUnitVector() * 5, L * rng:NextNumber(0.1, 0.22), PALE:Lerp(DEEP, rng:NextNumber()), { g = 30, life = rng:NextNumber(0.4, 0.65), spin = 9 })
			end
		end, T0)
		local soil, mat = kit.stuff(P.feet)
		for i = 1, 4 do
			when(S.orbAt(far, i / 5), function()
				local t = S.orbAt(far, i / 5)
				local cf = pose(t)
				local L = big(t)
				local tip = cf * V(0, 0, -0.62 * L)
				local plane = cf * ANG(PI / 2, 0, 0)
				local grow = (0.7 + 0.12 * i) * (P.drop and 0.62 or 1) -- в яме тесно: кольца меньше
				Light.ripple(plane.Rotation + tip, 0.35 * L, grow * L, 0.2 * k, WHITE, 0.26, { bright = 2 })
				-- короткие трещины по слою
				local n = many(8, 4)
				for j = 1, n do
					local h = Light.line("solid", { bright = 2 })
					local a = (j + rng:NextNumber(-0.3, 0.3)) / n * TAU
					local e, r0, r1 = V(math.cos(a), math.sin(a), 0), rng:NextNumber(0.35, 0.5) * L, rng:NextNumber(0.85, 1.25) * grow * L
					local kink = e * (r0 + r1) / 2 + V(-e.Y, e.X, 0) * rng:NextNumber(-0.12, 0.12) * L
					local base = cf.Rotation + tip
					Forms.act(0.2, { h }, function(_, q)
						local out = out3(q * 2.5)
						Light.put(h, base * (e * r0):Lerp(kink, q), base * (e * r0):Lerp(e * r1, out), 0.13 * k * (1 - q), 0.02, WHITE, 0.1 + 0.6 * q)
					end)
				end
				for _ = 1, many(3, 1) do
					local e = rng:NextUnitVector()
					Forms.fling("glass" .. rng:NextInteger(1, Forms.glass), tip + e * 0.4 * L, e * 13 - cf.LookVector * 9, L * rng:NextNumber(0.12, 0.24), PALE:Lerp(DEEP, rng:NextNumber(0, 0.6)), { g = 45, life = rng:NextNumber(0.4, 0.7), spin = 10 })
				end
				-- низко над землёй: камни из блоков летят в стороны
				local g = ground(tip)
				if tip.Y - g.Y < 0.9 * L then
					rocks(g, many(6, 2), 0.3 * L, 14, 0.09 * L, soil, mat, nil, g.Y + 0.15)
					dust(g, many(3, 1), 0.3 * L, 9, 0.22 * L, soil)
				end
			end)
		end

		-------------------------------------------------------------------------
		-- ПОПАДАНИЕ
		local EARLY = 0.12
		local H = big(T1) -- каким кулак долетел
		-- насколько просела земля: сдаётся до касания, садится в ударе, во втором толчке глубже, потом медленно встаёт
		local function down(n)
			local a = n < 0 and 0.35 * ss(-EARLY, 0, n) or 0.35 + 0.65 * math.min(1, n / 0.06)
			return (a + 0.55 * math.clamp((n - S.SkyAgain) / 0.06, 0, 1)) * (1 + 0.1 * math.exp(-math.max(0, n) * 14) * math.sin(math.max(0, n) * 45)) * (1 - ss(1.35, 1.95, n))
		end
		local LOWER = (P.drop and 0.05 or 0.17) * H -- под собой садится чуть: рядом стоит герой
		when(T1 - EARLY, function()
			if not P.wall then
				press(P.goal, 0.75 * H, many(3, 2), LOWER, rig, EARLY + 2, EARLY, down)
			end
		end)
		when(T1, function()
			Fx.fadeLoop(loop, 0.1)
			Fx.heroSound(heroId, "h1", P.goal)
			local at = P.goal
			local color, stone = kit.stuff(at)
			local n0 = P.face or UP
			local cf = pose(T1)
			-- ОТПЕЧАТОК: лежит в земле так, как вошёл кулак. Земля просела, и он вместе с ней; блок сломали, и он падает на дно
			local x = cf.RightVector - n0 * cf.RightVector:Dot(n0)
			local rot = CFrame.fromMatrix(Vector3.zero, x.Unit, n0).Rotation
			local block = (kit.cast(at + n0, n0 * -4) or {}).Instance
			local base = P.wall and { p = at } or lie(at, 3)
			local print_, w = hold("skyprint1", color, stone), H * 0.7
			Forms.act(2.3, { print_ }, function(t)
				local whole = not block or block.Parent ~= nil
				if P.wall and not whole then
					return true
				end
				local up = math.min(1, t / 0.05) + 0.3 * math.clamp((t - S.SkyAgain) / 0.06, 0, 1)
				local bye = ss(1.75, 2.3, t)
				local low = (P.wall or P.drop or not whole or not block) and 0 or LOWER * down(t)
				Forms.put(print_, CF(base.p - n0 * (low - 0.12)) * rot, V(w * (0.92 + 0.08 * up), math.max(0.05, 0.15 * H * up * (1 - bye)), w))
			end)
			-- ПЛИТЫ по краю выдавило наружу
			if not P.wall then
				local n = many(9, 5)
				local turn = rng:NextNumber(0, TAU)
				for i = 1, n do
					local dir = round(turn + i / n * TAU)
					local spotAt = at + dir * H * rng:NextNumber(0.8, 0.95)
					local g = ground(spotAt)
					if math.abs(g.Y - at.Y) < 3 and (not alive(rig) or (V(g.X, 0, g.Z) - V(P.me.X, 0, P.me.Z)).Magnitude > 2.4 * k) then
						local z = H * rng:NextNumber(0.26, 0.42)
						Forms.stay("flag" .. rng:NextInteger(1, 3), g - V(0, 0.1 * z, 0), CFrame.lookAt(Vector3.zero, -dir) * ANG(rng:NextNumber(0.45, 0.8), rng:NextNumber(-0.25, 0.25), 0), V(z * 1.15, 0.36 * z, z), shade(color), 1.7, { mat = stone, grow = 0.08 })
					end
				end
				rifts(at, many(9, 5), 0.62 * H, 0.8 * H, 2.3, NIGHT, SEA)
				Light.ripple(CF(at + V(0, 0.5, 0)), H * 0.5, H * (P.drop and 1 or 1.9), 0.3 * k, WHITE, 0.4)
			end
			rocks(at, many(16, 6), 0.4 * H, 24, 0.13 * H, color, stone, P.face, at.Y + 0.15)
			dust(at, many(8, 4), 0.55 * H, 17, 0.42 * H, color)
			kit.light(at + n0 * 3, WHITE, 28, 3, 0.3)
			jolt(1.2, at)
			if focus then
				Cine.punch(3.5)
				Cine.quake(SOFT, 0.3)
				task.delay(0.04, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.06)
				end)
			end
		end)
		when(T1 + S.SkyAgain, function()
			-- ВТОРОЙ ТОЛЧОК: он дожал рукой, кулак ушёл глубже
			local at = P.goal
			local color, stone = kit.stuff(at)
			Fx.heroSound(heroId, "b3", at)
			rocks(at, many(9, 3), 0.6 * H, 17, 0.1 * H, color, stone, P.face, at.Y + 0.15)
			if not P.wall then
				Light.ripple(CF(at + V(0, 0.4, 0)), H * 0.6, H * (P.drop and 0.85 or 1.45), 0.18 * k, ICE, 0.32)
				dust(at, many(6, 2), 0.8 * H, 11, 0.3 * H, color)
				rifts(at, many(6, 3), 0.8 * H, 1.15 * H, 1.8, NIGHT)
			end
			jolt(0.7, at)
			if focus then
				Cine.punch(2)
			end
		end)
		when(over, function()
			-- РАСПАЛСЯ: звон, мелкие стёкла
			local cf = pose(over)
			Fx.heroSound(heroId, "c1", cf.Position, 1.5)
			for _ = 1, many(12, 4) do
				local e = rng:NextUnitVector()
				Forms.fling("glass" .. rng:NextInteger(1, Forms.glass), cf * (V(e.X * 0.4, e.Y * 0.4, 0.4 + e.Z * 0.7) * H), e * 7 + V(0, 4, 0), H * rng:NextNumber(0.06, 0.15), PALE:Lerp(DEEP, rng:NextNumber(0, 0.7)), { g = 40, life = rng:NextNumber(0.5, 0.85), spin = 8 })
			end
		end)
	end

	return Sky
end
