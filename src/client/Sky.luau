-- SKYBREAKER (Hodrek), кулак из осколков неба. Главная картинка: ночь, небо лопается, и из дыры тянется огромная рука из кусков дневного неба. Она сжимается в кулак
-- и падает костяшками вниз туда, куда смотрит курсор. Земля вокруг встаёт краем воронки. Потом осколки уходят обратно вверх, и снова день.
-- Замах: он тянет небо за нити к своему кулаку. Удар: трещина бежит от кулака вверх, и небо лопается там, где он его натянул.
-- ready: замах, burst: удар и всё после него. Время общее с сервером, из SkillShapes: S.SkyOpen рука собралась, S.SkyShut сжалась, S.orbAt(far, доля пути) полёт, S.SkyAgain второй толчок, S.SkyFree кулак рассыпался.
-- Место кулака в любой миг считает одна функция pose: по ней живут осколки, хвост из обломков, кольца и волна по земле (Swell).
-- Формы из FxSkyMesh: sky1..50 (осколки руки, ноль у всех общий), skyarm1..4 (контур колец предплечья), skycore1, 2 (темнота в щелях), skyrim1 (контур сжатого кулака), skyhole1 (дыра в небе), skyprint1 (вмятина).
-- Осколки светятся сами и цвета настоящего дневного неба с облаками: ночью это окно в день, а не лёд.
return function(Fx, kit, lib, Swell)
	local Sky = {}
	local Forms, Light, Cine, Drop = Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local ground, flatDir, alive, ss, out3, lie = lib.ground, lib.flatDir, lib.alive, lib.ss, lib.out3, lib.lie
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, ICE = hex("FFFFFF"), hex("D6FFFA")
	-- дневное небо: зенит, середина, у горизонта, облако
	local ZENITH, DAY, HAZE, CLOUD = hex("16468C"), hex("2A6DB8"), hex("6E9FC6"), hex("AFC3D2")
	local DAWN = hex("B07A4E") -- у самого горизонта небо тёплое: рваный край руки и хвост
	local TINT = hex("0A1A33")
	local LOW = kit.QUALITY < 1
	local UP, HIDE, PI, TAU = V(0, 1, 0), CF(0, 1e4, 0), math.pi, math.pi * 2
	local SOFT = 0.15 -- какая доля тряски осталась: владелец просил почти убрать
	local rng = Random.new()
	local plan -- где лопнет небо и куда войдёт кулак: нужно и в замахе, и в ударе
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
	-- кусок неба: зенит у костяшек, к запястью светлее, местами облако. deep: 0 костяшки, 1 запястье
	local function sky(deep, cloud)
		local c = deep < 0.5 and ZENITH:Lerp(DAY, deep * 2) or DAY:Lerp(HAZE, deep * 2 - 1)
		return c:Lerp(DAWN, ss(0.72, 1, deep) * 0.75):Lerp(CLOUD, cloud)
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

	-- ОН ТЯНЕТ НЕБО: длинные нити идут от круга высоко в небе к его кулаку. Он оттягивает кулак, они натягиваются и дрожат, круги съезжают по ним вниз
	local function pull(c, wind, at, face, R)
		local rig, k = c.rig, c.k
		local n = many(14, 6)
		local lines, hoops, list = {}, {}, {}
		for i = 1, n do
			lines[i] = Light.line("solid", { bright = 1.4, n = LOW and 6 or 12 })
			table.insert(list, lines[i])
		end
		for i = 1, many(3, 1) do
			hoops[i] = Light.hoop("solid", { bright = 1.4 })
			table.insert(list, hoops[i])
		end
		local start = S.PlantAt + 0.04
		local span = wind - start
		Forms.act(span + 0.03, list, function(t)
			if not alive(rig) then
				return true
			end
			local q = math.min(1, t / span)
			local tip = fist(rig)
			local grow = 1 - (1 - math.clamp(q / 0.55, 0, 1)) ^ 2.2 -- нить бежит от кулака вверх
			local tight = ss(0.35, 0.95, q)
			for i, h in lines do
				local a = i / n * TAU
				local r = R * (0.62 + 0.3 * math.abs(math.sin(i * 2.4)))
				local top = at + (face * V(math.cos(a) * r, math.sin(a) * r, 0) - face.Position)
				-- провисают и натягиваются
				local mid = tip:Lerp(top, 0.5):Lerp(at, 0.25) + V(0, -3.2 * k * (1 - tight), 0)
				mid += rng:NextUnitVector() * 0.12 * k * tight * (1 - ss(0.84, 0.92, q))
				local function on(e)
					return tip:Lerp(mid, e):Lerp(mid:Lerp(top, e), e)
				end
				Light.put(h, tip, on(grow), 0.05 * k, (0.1 + 0.1 * tight) * k, WHITE, 0.05, 0.55 - 0.35 * tight, on(grow * 0.33), on(grow * 0.67))
			end
			for i, h in hoops do
				local u = ss(0.25, 1, q) * (0.3 + 0.22 * i)
				local mid = at:Lerp(tip, u ^ 1.2)
				Light.putHoop(h, face.Rotation * ANG(PI / 2, 0, 0) + mid, R * 0.8 * (1 - u) ^ 1.6 + 0.1, 0.09 * k, WHITE, 1 - 0.75 * ss(0.25, 0.6, q))
			end
		end, start)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Sky.ready(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, c.k
		local P = plan(shapes, c)
		if focus then
			task.delay(0.1, function()
				Cine.night(0.68, wind + 1.6, TINT)
			end)
			Cine.hold(P.drop and 4 or 7, wind + 1.4)
		end
		when(S.PlantAt, function()
			if not alive(rig) then
				return
			end
			-- бисенто в земле
			local at = rig.bisCf and ground(V(rig.bisCf.Position.X, c.feet.Y + 1, rig.bisCf.Position.Z)) or c.feet
			local color, mat = kit.stuff(at)
			Light.flare(at + V(0, 0.6, 0), 4 * k, ICE, 0.2)
			Swell.dust(at, many(7, 4), 0.8 * k, 11, 1.8 * k, color)
			Swell.rocks(at + V(0, 0.3, 0), color, mat, { n = many(10, 5), r = 0.9 * k, speed = 17, size = 0.8 * k, slab = 0.3 })
			Fx.heroSound(heroId, "pl", at)
			jolt(0.55, at)
		end)
		when(S.PlantAt + 0.1, function()
			if alive(rig) then
				Fx.heroSound(heroId, "c1", c.feet)
			end
		end)
		veins(c, wind)
		pull(c, wind, P.web, P.face0, P.R)
		-- небо уже трещит там, где он тянет: короткие белые сколы, всё чаще
		for i = 1, many(7, 3) do
			when(S.PlantAt + 0.16 + 0.36 * (i / many(7, 3)) ^ 0.7, function()
				if not alive(rig) then
					return
				end
				local a, r = rng:NextNumber(0, TAU), P.R * rng:NextNumber(0.05, 0.4)
				local p = P.face0 * V(math.cos(a) * r, math.sin(a) * r, 0)
				for q = 1, 3 do
					local b = a + (q - 2) * rng:NextNumber(0.7, 1.3)
					local e = P.face0 * (V(math.cos(a) * r, math.sin(a) * r, 0) + V(math.cos(b), math.sin(b), 0) * P.R * rng:NextNumber(0.12, 0.26))
					local h = Light.line("solid", { bright = 1.6 })
					Forms.act(wind - S.PlantAt - 0.1, { h }, function(t)
						local on = out3(t / 0.08)
						Light.put(h, p, p:Lerp(e, on), 0.2 * k, 0.03, WHITE, 0.05)
					end)
				end
			end)
		end
		-- кулак набрал силу
		when(wind - 0.3, function()
			if alive(rig) then
				Light.flare(Swell.track(function()
					return alive(rig) and fist(rig) or nil
				end), 4 * k, ICE, 0.3)
				kit.light(c.feet + V(0, 5 * k, 0) - P.f * 5 * k, WHITE, 26, 1.8, 0.4)
			end
		end)
		if focus then
			Forms.act(wind, nil, function(_, q)
				Cine.squeeze(0.35 * ss(0.5, 0.95, q))
			end)
		end
	end

	---------------------------------------------------------------------------
	-- НЕБО ЛОПНУЛО: трещина бежит от кулака вверх, там паутина на полнеба и чёрная дыра, откуда тянется рука. Зарастает, когда осколки вернулись
	-- low: на сколько герой уже провалился, небо едет вместе с ним. shutAt: когда дыра закрывается, thin: когда тонкие трещины гаснут
	local function crackle(face0, R, from, low, shutAt, thin)
		local lines, list = {}, {}
		local function line(a, b, t0, w, root)
			local h = Light.line("solid", { bright = 1.6, z = 0.1, n = 1 })
			table.insert(lines, { h = h, a = a, b = b, from = t0, w = w, root = root })
			table.insert(list, h)
		end
		local function at(p, f)
			return V(p[1], p[2], 0) * R * (f or 1)
		end
		-- луч с изломом: стекло трескается неровно, а не как сеть паука
		local function bent(a, b, t0, t1, w)
			if LOW then
				return line(a, b, t0, w)
			end
			local d = b - a
			local kink = a + d * rng:NextNumber(0.4, 0.62) + V(-d.Y, d.X, 0) * rng:NextNumber(0.07, 0.17) * (rng:NextNumber() < 0.5 and 1 or -1)
			line(a, kink, t0, w)
			line(kink, b, (t0 + t1) / 2, w * 0.8)
			if rng:NextNumber() < 0.6 then
				line(kink, kink + (kink - a) * rng:NextNumber(0.5, 0.9) + V(-d.Y, d.X, 0) * rng:NextNumber(-0.3, 0.3), (t0 + t1) / 2, w * 0.45)
			end
		end
		-- от кулака к дыре
		do
			local start = face0:PointToObjectSpace(from)
			local prev, n = start, many(5, 3)
			for i = 1, n do
				local p = start:Lerp(Vector3.zero, i / n)
				if i < n then
					p += V(rng:NextNumber(-1, 1), rng:NextNumber(-0.4, 0.4), 0) * R * 0.13
				end
				line(prev, p, 0.3 * (i - 1) / n, 0.46 - 0.05 * i, true)
				if i < n and not LOW then
					line(p, p + V(rng:NextNumber(-1, 1), rng:NextNumber(0, 0.7), 0) * R * 0.28, 0.3 * i / n, 0.14, true)
				end
				prev = p
			end
		end
		for i, ray in WEB do
			local nxt = WEB[i % #WEB + 1]
			local long = i % 3 == 0 and 1.5 or i % 3 == 1 and 1.05 or 0.76
			line(at(ray[1], 0.2), at(ray[1]), 0.3, 0.3)
			bent(at(ray[1]), at(ray[2]), 0.4, 0.65, 0.3)
			bent(at(ray[2]), at(ray[3], long), 0.65, 1, 0.22)
			if i % 5 ~= 2 then
				line(at(ray[2]), at(nxt[2]), 0.7, 0.2)
			end
			if not LOW and i % 3 == 0 then
				line(at(ray[3], 0.85), at(nxt[3], 0.7), 0.95, 0.12)
			end
		end
		local hole = hold("skyhole1", WHITE)
		table.insert(list, hole)
		local life = shutAt + 0.45
		Forms.act(life, list, function(t)
			local face = face0 + V(0, low(), 0)
			local front = 1.6 * out3(t / 0.13)
			local shut = ss(shutAt - 0.12, shutAt + 0.16, t)
			local bye = ss(shutAt - 0.05, life, t)
			for _, l in lines do
				local on = math.clamp((front - l.from) * 4, 0, 1)
				local gone = l.root and ss(0.2, 0.5, t) or l.from > 0.6 and math.max(bye, ss(thin, thin + 0.5, t) * (LOW and 1 or 0.45)) or bye
				local w = l.w * (1 + 1.2 * math.exp(-t * 14)) * (1 - ss(0, 1, gone * 1.7 - 0.7 * (1 - l.from)))
				if on > 0 and w > 0.004 then
					Light.put(l.h, face * l.a, face * l.a:Lerp(l.b, on), w, w * 0.7, WHITE:Lerp(ICE, ss(0.1, 0.4, t)), 0.02 + 0.5 * gone)
				else
					Light.off(l.h)
				end
			end
			local z = R * 1.08 * Forms.over(math.clamp((t - 0.05) / 0.1, 0, 1)) * (1 - shut)
			Forms.put(hole, z > 0.05 and face or HIDE, V(z, z, R * (1 - shut)))
		end)
	end

	---------------------------------------------------------------------------
	-- ГДЕ ЛОПНЕТ НЕБО И КУДА ВОЙДЁТ КУЛАК
	function plan(shapes, c)
		local rig = c and alive(c.rig) and c.rig or nil
		local boom = shapes[#shapes]
		local d, k = shapes[1].d or c and c.dir or V(0, 0, -1), c and c.k or 1
		local cam = eye()
		local me = rig and rig.frames.root * Vector3.zero or shapes[1].a - d * 3.5
		local feet = ground(V(me.X, me.Y + 1, me.Z))
		-- drop: бьёт под себя. Тогда рука тянется сверху экрана и бьёт прямо перед героем
		-- так же и наискосок, если камера смотрит круто вниз: дальнее место ушло бы за верх экрана
		local drop = d.Y < -0.82 or d.Y < -0.35 and cam.LookVector.Y < -0.72
		local f = d.Y < -0.94 and flatDir(cam.LookVector) or flatDir(d)
		local right = f:Cross(UP)
		local P = { me = me, feet = feet, f = f, right = right, k = k, drop = drop, d = d, boom = boom, eye = cam.Position }
		-- куда упрётся: пол под концом удара или стена на пути
		local to = boom.a or feet + d * 20
		local away = V(to.X - me.X, 0, to.Z - me.Z)
		local have, one = away:Dot(f), math.sqrt(k)
		to += f * (math.clamp(have, (drop and 4.6 or 9) * one, drop and 6.5 * one or 1e3) - have)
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
			end
		end
		P.goal = P.wall or ground(V(to.X, feet.Y + 2, to.Z))
		-- размер: рука собралась, кулак долетел. В шахте тесно: меньше
		local room = kit.room(feet + V(0, 3, 0), 30)
		local L = (drop and 5.6 or 8.6) * math.sqrt(k)
		L = math.clamp(room / 1.7, L * 0.55, L)
		P.L = L
		local gap = V(P.goal.X - me.X, 0, P.goal.Z - me.Z).Magnitude
		P.big = drop and 1.25 or 1.25 + 0.5 * ss(10, 26, gap)
		if room < 14 then
			P.big = math.min(P.big, 1.2)
		end
		-- дыра в небе почти над целью, рука идёт из неё по прямой в цель
		P.R = (drop and 1.05 or 1.25) * L
		if drop then
			P.web = feet + f * 1.35 * L + V(0, 1.75 * L, 0) + right * 0.1 * L
		elseif P.wall then
			P.web = feet + f * math.min(gap * 0.4, 0.9 * L) + V(0, 1.6 * L, 0)
		else
			P.web = V(P.goal.X, math.max(P.goal.Y, feet.Y) + 2.2 * L, P.goal.Z) - f * 0.3 * L - right * 0.16 * L
		end
		P.dig = (P.goal - P.web).Unit
		P.axis = P.dig
		P.at = P.web + P.axis * 0.6 * L
		local view = (P.web - cam.Position).Unit
		view = view:Dot(f) > 0.05 and view or f
		P.face0 = CFrame.lookAt(P.web, P.web + view:Lerp(f, 0.35):Lerp(-P.axis, 0.25))
		return P
	end

	---------------------------------------------------------------------------
	-- УДАР
	function Sky.burst(shapes, c, heroId, focus)
		local rig = c and c.rig
		local P = plan(shapes, c)
		local L, k, d = P.L, P.k, P.d
		local far = ((P.boom.a or P.goal) - (shapes[1].a - d * 3.5)).Magnitude
		local T0, T1 = S.OrbStart, S.orbAt(far, 1)
		-- вниз: первые блоки ломаются почти сразу. Кулак бьёт вместе с ними, на дно первой ямы, а последний удар и есть второй толчок
		local HIT = P.drop and S.orbAt(far, 0.2) or T1
		local AGAIN = P.drop and T1 or T1 + S.SkyAgain
		local over = AGAIN - S.SkyAgain + S.SkyFree
		local from = alive(rig) and fist(rig) or P.feet + V(0, 3 * k, 0) + P.f * 2
		-- блок под ногами сломался от удара, и герой падает: небо и рука опускаются с ним, пока кулак не сорвался
		local sink = 0
		crackle(P.face0, P.R, from, function()
			return sink
		end, over + 0.62, T0)
		Light.flare(from + P.f * 0.5, 5 * k, ICE, 0.16, { long = 0.5 })
		Light.ripple(CFrame.lookAt(from, P.web) * ANG(PI / 2, 0, 0), 0.6 * k, 5 * k, 0.3 * k, WHITE, 0.26)
		if focus then
			Cine.night(0.68, over + 1, TINT) -- с запасом: стоп-кадр держит рассвет, а ночь считает по обычным часам
			when(over + 0.08, function()
				Forms.act(0.9, nil, function(_, q)
					Cine.night(0.68 * (1 - ss(0, 1, q)), 0.1, TINT)
				end)
			end)
			Cine.hold(P.drop and 7 or 9, over + 0.3)
			Cine.punch(3)
			Fx.sync(HIT)
		end
		jolt(1, from)
		kit.light(from + P.f, WHITE, 26, 3, 0.25)
		-------------------------------------------------------------------------
		-- МЕСТО КУЛАКА: вытянулся из дыры, отошёл назад, рванул, вошёл, вошёл глубже
		local spot, drift = P.goal, 0 -- точка поверхности, куда он упёрся; с какой скоростью она уходит вниз
		local function big(t)
			return L * (1 + (P.big - 1) * ss(T0, HIT, t))
		end
		local function deepAt(t)
			local n, m = t - HIT, t - AGAIN
			return n <= 0 and 0 or 0.1 * math.min(1, n / 0.05) + 0.02 * math.exp(-n * 14) * math.sin(n * 50) + (P.drop and 0.32 or 0.1) * math.clamp(m / 0.06, 0, 1) ^ 1.5
		end
		local function pose(t)
			local side = P.eye - P.at
			local tilt = ANG(0, 0, 0.3)
			local base = P.at + V(0, sink, 0)
			local pull = 0.3 * L * ss(S.SkyShut - 0.05, T0, t)
			if t < T0 then
				local rise = out3(t / S.SkyOpen)
				return hand(base - P.axis * ((1 - rise) * 0.9 * L + pull), P.axis, side) * tilt
			end
			local u = math.clamp((t - T0) / (HIT - T0), 0, 1)
			local q = u ^ S.OrbPush
			local p0 = base - P.axis * pull
			local p2 = spot + P.dig * (deepAt(t) - 0.52) * big(t)
			-- дуга: сначала вперёд над землёй, потом отвесно вниз
			local p1 = P.wall and p0:Lerp(p2, 0.45) or V(p2.X, 0, p2.Z):Lerp(V(p0.X, 0, p0.Z), 0.15) + V(0, math.max(p0.Y, p2.Y) + 0.1 * L, 0)
			local p = p0:Lerp(p1, q):Lerp(p1:Lerp(p2, q), q)
			return hand(p, swing(P.axis, P.dig, ss(0, 0.8, u)), P.eye - p) * tilt
		end
		-- рука светит на землю, как день из окна: чем ближе кулак, тем ярче. И немного на героя, он не тонет в тени
		Swell.lamp(HIT, 56, hex("DDE4FF"), function(t)
			return pose(t).Position + flatDir(P.eye - P.goal) * 0.75 * L, (3.4 * ss(0.05, 0.4, t) + 2.4 * ss(T0, HIT, t)) * (P.drop and 0.5 or 1)
		end)
		Swell.lamp(HIT, 24, hex("E9ECFF"), function(t)
			if alive(rig) then
				return rig.frames.root * Vector3.zero + UP * 5 * k + flatDir(P.eye - P.feet) * 5 * k, 1.8 * ss(0, 0.3, t)
			end
		end)
		-- блоки под кулаком ломаются по пути и в ударе: каждый раз заново ищем, где пол
		local look, rest = 0, nil
		local function follow(t, dt)
			if t < T0 and alive(rig) then
				sink += math.clamp(math.min(0, (rig.frames.root * Vector3.zero).Y - P.me.Y) - sink, -60 * dt, 60 * dt)
			end
			if t > look and not (P.drop and t > HIT) then
				look = t + 0.06
				if P.wall then
					if P.block and not P.block.Parent then
						-- стену проломил: летит дальше, до следующей или до пола
						local h = kit.cast(P.goal, P.to - P.goal)
						P.goal, P.block = h and h.Position or P.to, h and h.Instance
					end
				else
					P.goal = kit.ground(V(P.goal.X, P.goal.Y + 2, P.goal.Z), 16) or V(P.goal.X, math.max(P.goal.Y - 14, math.min(P.goal.Y, P.to.Y)), P.goal.Z)
				end
			end
			-- после удара кулак оседает вместе с землёй, но не тонет: костяшки остаются на виду
			local to = P.goal
			if t > HIT and not P.wall then
				rest = rest or spot.Y
				to = V(to.X, math.max(to.Y, rest - 0.16 * big(t)), to.Z)
			end
			local off = to - spot
			if off.Magnitude > 0.05 then
				drift += 260 * dt
				spot += off.Unit * math.min(off.Magnitude, drift * dt)
			else
				drift = 0
			end
		end

		-------------------------------------------------------------------------
		-- ОСКОЛКИ. Плоскими кусками вылетают из дыры и садятся на свои места: ладонь, запястье, пальцы, большой палец последним
		local S0 = V(L, L, L)
		local list, info = {}, {}
		for i = 1, N do
			local g, n = WHO[i][1], WHO[i][2]
			if LOW and g == 4 and n == 3 then
				continue -- на телефоне рука короче
			end
			local mid = Forms.mid("sky" .. i)
			local a, r = i * 2.39996, math.sqrt((i - 0.5) / N)
			local deep = math.clamp((mid.Z + 0.55) / 2.5, 0, 1)
			-- облака плывут по руке пятнами, пальцы через один чуть светлее: видно, где кончился один и начался другой
			local function tint(t)
				local puff = math.noise(mid.X * 2.3 + 7, mid.Y * 2.3, mid.Z * 2.3 + 3 - t * 1.1) * 1.6 + 0.12
				local cloud = math.clamp(puff, 0, 0.6) * ((g == 0 or g == 4) and 1 or 0.4) + (g == 3 and 0.16 or g > 0 and n % 2 * 0.14 + (g == 1 and 0.12 or 0) or 0)
				return sky(deep, math.clamp(cloud, 0, 0.9))
			end
			local color = tint(0)
			local tr = V(math.cos(a) * r, math.sin(a) * r, 0) * P.R * 0.75
			local late = g == 0 and 0 or g == 4 and 0.25 + 0.3 * n or g == 3 and 0.22 or 0.08 + 0.07 * g + 0.02 * n
			info[i] = {
				g = g, n = n, mid = mid, color = color, tint = tint, look = 0.4 + 0.02 * (i % 6), was = nil,
				a = P.face0 * tr, rot = (P.face0 * ANG(0, 0, a)).Rotation, bend = P.face0:VectorToWorldSpace(tr) * 0.55 + V(0, rng:NextNumber(0, 2), 0),
				born = 0.05 + 0.05 * r, dock = S.SkyOpen * (0.72 + late), tip = rng:NextUnitVector(), z = L * rng:NextNumber(0.9, 1.25),
				free = over + (mid.Z + 0.6) * 0.05 + rng:NextNumber(0, 0.04), v = nil, p = nil, r = nil,
			}
			info[i].h = hold("sky" .. i, color, NEON)
			table.insert(list, info[i].h)
			info[i].h.free = true -- ставим по своей середине: в полёте каждый осколок крутится сам
		end
		-- суставы: где сгибается палец n. Раскрыт на open (1: ладонь, 0: кулак)
		local function joint(e, open)
			if e.g == 0 or e.g == 4 or open <= 0.001 then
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
		local core, claw, rim = hold("skycore1", TINT, SMOOTH), hold("skycore2", TINT, SMOOTH), hold("skyrim1", WHITE, NEON)
		table.insert(list, core)
		table.insert(list, claw)
		table.insert(list, rim)
		-- ХВОСТ: рваное предплечье из кусков неба, тянется за кулаком назад к дыре
		local tail = {}
		for j = 1, many(8, 3) do
			local a = j * 2.4
			local home = P.face0 * (V(math.cos(a), math.sin(a), 0) * P.R * 0.5)
			local e = { turn = a, a = home, rot = P.face0.Rotation, off = 0.2 + 0.11 * (j % 3), back = 1.7 + 0.9 * (j / many(8, 3)) ^ 1.3, size = rng:NextNumber(0.55, 0.8) * (1 - 0.6 * j / many(8, 3)), z = L * 0.4, tip = rng:NextUnitVector(), h = hold("glass" .. rng:NextInteger(1, Forms.glass), sky(0.7 + 0.3 * rng:NextNumber(), rng:NextNumber() < 0.3 and 0.6 or 0), NEON) }
			tail[j] = e
			table.insert(list, e.h)
		end
		-- кольцо n предплечья: сколько его уже вышло из дыры. Растёт от запястья назад, поэтому рука не рвётся
		local FROM, TILL = { [0] = 0.55, 0.98, 1.44, 1.9 }, { [0] = 0.98, 1.44, 1.9, 2.4 }
		local function outOf(n, _, cf, z0)
			local wrist = (cf * V(0, 0, FROM[n] * z0) - P.web - V(0, sink, 0)):Dot(P.dig)
			return math.clamp((wrist + 0.06 * L) / ((TILL[n] - FROM[n]) * z0), 0, 1)
		end
		local arms = {}
		for n = 0, LOW and 2 or 3 do
			arms[n] = hold("skyarm" .. n + 1, TINT, NEON)
			table.insert(list, arms[n])
		end
		local function paint(i, color)
			if info[i].was ~= color then
				info[i].was = color
				Forms.paint(info[i].h, color)
			end
		end
		-- осколок уходит обратно вверх и встаёт на своё место в небе: дыра зарастает ими же
		local function ascend(e, n, size, h)
			local q = math.clamp(n / 0.62, 0, 1)
			local u = q * q * (3 - 2 * q)
			local flat = 1 - (1 - math.clamp(n / 0.2, 0, 1)) ^ 2.5 -- кусок сразу становится плоским осколком неба, швы раскрываются: видно, что рука раскололась
			local home = e.a + V(0, sink, 0)
			e.out = e.out or (e.p - P.goal) * V(0.35, 0, 0.35) * rng:NextNumber(0.6, 1.3) + V(0, L * 0.3, 0)
			e.crack = e.crack or (e.p - e.axis).Unit * big(over) * 0.24
			local at = e.p + e.crack * flat
			local p = at:Lerp(at + e.out, u):Lerp((at + e.out):Lerp(home, u), u)
			local rot = e.r:Lerp(e.rot, u) * ANG(e.tip.X * (0.5 * flat * (1 - u) + 3 * q * (1 - q)), e.tip.Y * (0.5 * flat * (1 - u) + 3 * q * (1 - q)), 0)
			local bye = ss(0.62, 0.95, n)
			Forms.put(h, CF(p) * rot, size:Lerp(V(e.z, e.z, L * 0.1), math.max(u, 0.75 * flat)) * math.max(0.01, 1 - 0.18 * flat - 0.25 * bye))
			Forms.fade(h, bye)
		end
		Forms.act(over + 1.25, list, function(t, _, dt)
			follow(t, dt)
			local cf, z0 = pose(t), big(t)
			local now = V(z0, z0, z0)
			for i, e in info do
				local h = e.h
				if t < e.born then
					continue
				end
				if t >= e.free then
					e.axis = e.axis or cf * V(0, 0, (e.g == 4 and e.mid.Z or 0.1) * z0) - V(0, 0.01, 0)
					ascend(e, t - e.free, now, h)
					continue
				end
				-- кулак сжимается от указательного к мизинцу, большой палец ложится последним
				if t > e.look then
					e.look, e.color = t + 0.12, e.tint(t) -- облака внутри руки плывут: это небо, а не лёд
				end
				if e.g == 4 then
					local shown = outOf(e.n, t, cf, z0)
					if shown < 0.02 then
						Forms.put(h, HIDE, Vector3.one)
						e.p, e.r = P.web, cf.Rotation
						continue
					end
					local goal = cf * CF(V(e.mid.X, e.mid.Y, FROM[e.n] + (e.mid.Z - FROM[e.n]) * shown) * z0)
					Forms.put(h, goal, V(z0, z0, z0 * shown))
					paint(i, e.color)
					e.p, e.r = goal.Position, goal.Rotation
					continue
				end
				local w = e.g == 3 and 0.05 or 0.014 * e.n + (e.g == 2 and 0 or 0.008)
				local open = 1 - ss(S.SkyOpen + w, S.SkyShut - 0.05 + w, t)
				local goal = cf * joint(e, open) * CF(e.mid * now)
				local q = math.clamp((t - e.born) / (e.dock - e.born), 0, 1)
				if q < 1 then
					local u = q ^ 1.7
					local bend = e.a + e.bend
					local p = e.a:Lerp(bend, u):Lerp(bend:Lerp(goal.Position, u), u)
					local rot = e.rot:Lerp(goal.Rotation, u * u) * ANG(e.tip.X * 2.4 * u * (1 - u), e.tip.Y * 2.4 * u * (1 - u), 0)
					local z = math.min(1, (t - e.born) / 0.04)
					Forms.put(h, CF(p) * rot, V(e.z, e.z, L * 0.16):Lerp(S0, u) * math.max(0.05, z))
					paint(i, e.color)
				else
					-- встал на место: щелчок света
					local n = t - e.dock
					Forms.put(h, goal, now * (1 + 0.12 * math.max(0, 1 - n / 0.06)))
					paint(i, n < 0.05 and WHITE or e.color)
				end
				e.p, e.r = goal.Position, goal.Rotation
			end
			-- хвост: сходится к запястью, в полёте вытягивается, в ударе догоняет кулак
			for j, e in tail do
				local born = S.SkyShut + 0.015 * j
				if t < born then
					continue
				end
				local n = t - over - 0.05 - 0.012 * j
				local size = e.size * z0
				if n > 0 then
					e.axis = e.axis or cf.Position
					ascend(e, n, V(size, size, size), e.h)
					continue
				end
				local stretch = 1 + 0.5 * ss(T0, HIT, t) - 0.62 * ss(HIT, HIT + 0.14, t)
				local a = e.turn + t * 1.1
				local come = 1 + 1.4 * (1 - ss(born, born + 0.2, t))
				local p = cf * (V(math.cos(a) * e.off * come, math.sin(a) * e.off * come, 1.6 + (e.back - 1.6) * stretch) * z0)
				e.p, e.r = p, cf.Rotation * ANG(e.tip.X * 3 + t * e.tip.Y * 2, e.tip.Y * 3 + t * 1.3, a)
				local s1 = size * ss(born, born + 0.1, t)
				Forms.put(e.h, CF(p) * e.r, V(s1, s1, s1))
			end
			-- ТЕМНОТА В ЩЕЛЯХ, контур вспыхивает в щелчке и в ударе
			local snap = math.max(math.exp(-((t - S.SkyShut) / 0.05) ^ 2), 0.8 * math.exp(-((t - HIT) / 0.06) ^ 2), ss(over - 0.12, over - 0.02, t)) -- третий раз перед распадом: рука трескается
			local on = ss(0.18, S.SkyOpen + 0.02, t) * (1 - ss(over + 0.02, over + 0.12, t))
			Forms.put(core, on > 0.02 and cf or HIDE, now * (0.6 + 0.4 * on))
			local thaw = ss(over + 0.02, over + 0.1, t) -- контур тает, пока швы раскрываются
			local shut = t >= S.SkyShut and thaw < 1
			Forms.put(claw, shut and cf or HIDE, now)
			Forms.put(rim, shut and cf or HIDE, now)
			-- контур: белый в щелчке и в ударе, потом тёмный, как трещина в небе: пальцы видно по отдельности
			Forms.paint(rim, TINT:Lerp(WHITE, math.min(1, snap * 1.3)))
			Forms.fade(rim, thaw)
			for n, h in arms do
				local shown = thaw >= 1 and 0 or outOf(n, t, cf, z0)
				Forms.fade(h, thaw)
				Forms.put(h, shown > 0.02 and cf * CF(0, 0, FROM[n] * z0 * (1 - shown)) or HIDE, V(z0, z0, z0 * math.max(0.02, shown)))
				Forms.paint(h, TINT:Lerp(WHITE, math.min(1, snap * 1.3)))
			end
		end)
		when(S.SkyShut, function()
			local cf = pose(S.SkyShut)
			Fx.heroSound(heroId, "g1", cf.Position)
			Light.ripple(cf * ANG(PI / 2, 0, 0), L * 0.6, L * 1.35, 0.3 * k, WHITE, 0.24)
			jolt(0.6, cf.Position)
			if focus then
				Cine.punch(2)
			end
		end)

		-------------------------------------------------------------------------
		-- ПОЛЁТ: слои воздуха лопаются кольцами, за кулаком тянутся нити
		local loop
		when(T0, function()
			loop = Fx.heroLoop(heroId, "o1", P.at)
		end)
		local tails = {}
		for i = 1, many(8, 3) do
			tails[i] = Light.line("solid", { bright = 1.5 })
		end
		Forms.act(HIT - T0, tails, function(t)
			local cf = pose(t + T0)
			local z = big(t + T0)
			local v = (cf.Position - pose(math.max(T0, t + T0 - 0.03)).Position)
			for i, h in tails do
				local a = i / #tails * TAU + 0.4
				local p = cf * (V(math.cos(a) * 0.56, math.sin(a) * 0.56, 0.1 + 0.15 * (i % 3)) * z)
				Light.put(h, p, p - v * (1.8 + 0.8 * (i % 3)), 0.24 * k, 0.02, WHITE, 0.1, 1)
			end
		end, T0)
		for i = 1, P.drop and 1 or 4 do
			local t = P.drop and (T0 + HIT) / 2 or S.orbAt(far, i / 5)
			when(t, function()
				local cf, z = pose(t), big(t)
				local tip = cf * V(0, 0, -0.62 * z)
				local grow = (0.85 + 0.12 * i) * (P.drop and 0.7 or 1) -- в яме тесно: кольца меньше
				Light.ripple((cf * ANG(PI / 2, 0, 0)).Rotation + tip, 0.45 * z, grow * z, 0.34 * k, WHITE, 0.24, { bright = 2 })
			end)
		end

		-------------------------------------------------------------------------
		-- ПОПАДАНИЕ
		local EARLY = HIT - S.SkyShut + 0.05 -- земля чует кулак, как только он сжался
		local H = big(HIT) -- каким кулак долетел
		local C = S.Cell
		local lens = flatDir(eye().Position - P.goal)
		local lip = math.max(C * 1.3, 0.5 * H + C * 0.55) -- где встаёт край воронки
		local LAST = over + 1.1
		if not P.wall then
			when(HIT - EARLY, function()
				Swell.run({
					at = P.goal, rows = LOW and 3 or 6, life = LAST - HIT + EARLY, rig = rig, tall = C * 2.6, calm = P.drop and 1.3 or 1.6,
					seams = { n = LOW and 14 or 60, keep = LOW and 5 or 16, charge = function(e, t)
						-- из-под кулака по щелям бежит белый свет: в ударе и ещё раз, когда он дожал
						local on = 0
						if t < EARLY then
							-- кулак ещё в небе: свет по щелям сбегается к месту, куда он ударит
							local f = t / EARLY
							on = 0.75 * ss(0, 0.25, f) * math.exp(-((e.far - (LOW and 7 or 15) * (1 - ss(0.1, 0.85, f)) - 3) / 3.6) ^ 2)
						end
						for q = 0, 1 do
							local u = t - EARLY - q * (AGAIN - HIT)
							if u > 0 then
								on = math.max(on, (0.95 - 0.2 * q) * math.exp(-((e.far - 74 * u) / 7) ^ 2) * (1 - ss(14, 34, e.far)))
							end
						end
						return on
					end },
					move = function(col, t)
						local u = t - EARLY
						local near = 1 - (P.drop and ss(-0.35, 0.3, col.out:Dot(lens)) or 0.88 * ss(-0.35, 0.45, col.out:Dot(lens)) * ss(4, 9, col.far)) -- со стороны камеры ниже
						local bye = ss(over - HIT + 0.05, LAST - HIT - 0.1, u + 0.25 * col.n)
						-- под кулаком просело, сдалась чуть раньше касания
						local under = 1 - ss(lip - C * 0.9, lip - C * 0.2, col.far)
						local press = under * 2.6 * (u < 0 and 0.25 * ss(-0.1, 0, u) or 0.25 + 0.75 * math.min(1, u / 0.06) + (P.drop and 0.6 or 0.35) * math.clamp((u - (AGAIN - HIT)) / 0.06, 0, 1))
						if u < 0 then
							-- блоки вокруг приподнимаются и дрожат, перед самым касанием их прижимает воздухом
							local f = ss(-EARLY, -0.1, u) * (1 - ss(-0.08, 0, u)) * near * math.exp(-((col.far - 12) / 8) ^ 2)
							return f * (0.4 + 3 * col.n * col.n + 0.06 * math.sin(u * 60 + col.n * 40)) - press, f * 0.16 * (col.n - 0.5)
						end
						-- край воронки встаёт и валится наружу, во втором толчке ещё выше
						local edge = math.exp(-((col.far - lip) / (C * 0.62)) ^ 4)
						local up = Forms.over(math.min(1, math.max(0, u - 0.02) / 0.16)) + 0.35 * Forms.over(math.clamp((u - (AGAIN - HIT)) / 0.16, 0, 1))
						local tall = edge * up * (P.drop and 3.4 or 8.5) * (0.75 + 0.6 * col.n) * near
						local tilt = edge * math.min(1, up) * (P.drop and 0 or 0.3 + 0.22 * col.n) * near
						-- и две волны наружу
						for q = 0, 1 do
							local x = col.far - lip - 48 * (u - q * (AGAIN - HIT))
							if x < 12 and x > -20 and u > q * (AGAIN - HIT) then
								local w = x > 0 and 4.6 or 7.5
								local e = (q == 0 and 9 or 7.5) * math.exp(-(x / w) ^ 2) * (1 - ss(24, 40, col.far)) * ss(lip, lip + 4, col.far) * near
								tall += e
								tilt += e * 2 * x / (w * w) * 0.2
							end
						end
						return (tall - press) * (1 - bye), tilt * (1 - bye)
					end,
				})
			end)
		end
		when(HIT, function()
			Fx.fadeLoop(loop, 0.1)
			Fx.heroSound(heroId, "h1", P.goal)
			local at = P.goal
			local color, stone = kit.stuff(at)
			local n0 = P.face or UP
			local cf = pose(HIT)
			-- ОТПЕЧАТОК: остаётся на дне воронки
			local x = cf.RightVector - n0 * cf.RightVector:Dot(n0)
			local rot = CFrame.fromMatrix(Vector3.zero, x.Unit, n0).Rotation
			local block = (kit.cast(at + n0, n0 * -4) or {}).Instance
			local base = P.wall and { p = at } or lie(at, 3)
			local print_, w = hold("skyprint1", color, stone), H * 0.7
			Forms.act(2.5, { print_ }, function(t)
				if P.wall and block and not block.Parent then
					return true
				end
				local up = math.min(1, t / 0.05) + 0.3 * math.clamp((t - (AGAIN - HIT)) / 0.06, 0, 1)
				local bye = ss(1.9, 2.5, t)
				Forms.put(print_, CF(base.p + n0 * 0.12) * rot, V(w * (0.92 + 0.08 * up), math.max(0.05, 0.15 * H * up * (1 - bye)), w))
			end)
			-- вспышка под костяшками, свет и два кольца по земле
			Light.flare(function()
				return spot + n0 * 0.8 + lens * 0.45 * H
			end, 1.1 * H, WHITE, 0.24)
			Swell.rays(at + n0 * 0.3, many(18, 6), 0.8 * H, (P.drop and 1.2 or 1.9) * H, 0.62 * k)
			Swell.rocks(at + n0 * 0.5, color, stone, { n = many(24, 9), r = 0.5 * H, speed = P.drop and 26 or 38, size = 0.13 * H, slab = 0.4, up = { 0.7, 1.9 }, life = 1.5, open = true })
			Swell.dust(at, many(14, 6), 0.6 * H, 30, 0.36 * H, color)
			kit.light(at + n0 * 5 + lens * 0.6 * H, WHITE, 60, 8, 0.6)
			jolt(1.5, at)
			if focus then
				Cine.punch(6.5)
				Cine.quake(2 * SOFT, 0.35)
				when(0.06, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
				end)
			end
		end)
		when(AGAIN, function()
			-- ВТОРОЙ ТОЛЧОК: он дожал рукой, кулак ушёл глубже
			local at = P.goal
			local color, stone = kit.stuff(at)
			Fx.heroSound(heroId, "a1", at)
			Swell.rocks(at + (P.face or UP) * 0.5, color, stone, { n = many(14, 5), r = 0.7 * H, speed = P.drop and 20 or 28, size = 0.11 * H, slab = 0.5, up = { 0.8, 1.6 }, life = 1.2, open = true })
			Swell.rays(at + (P.face or UP) * 0.3, many(12, 4), 1.05 * H, (P.drop and 0.9 or 1.3) * H, 0.45 * k)
			if not P.wall then
				Swell.dust(at, many(8, 3), 0.8 * H, 20, 0.3 * H, color)
			end
			kit.light(at + UP * 5 + lens * 4, WHITE, 40, 3.5, 0.35)
			jolt(0.8, at)
			if focus then
				Cine.punch(3)
			end
		end)
		-- после удара не темнеет: пока рука стоит и уходит, свет от неё лежит на воронке и на герое
		when(HIT, function()
			local T = over + 0.7 - HIT
			local function soft(t)
				return ss(0, 0.12, t) * (1 - ss(T - 0.5, T, t))
			end
			Swell.lamp(T, 50, hex("F4F1FF"), function(t)
				return spot + UP * 7 + lens * 0.8 * H, (P.drop and 0.9 or 2.6) * soft(t)
			end)
			Swell.lamp(T, P.drop and 34 or 26, hex("E9ECFF"), function(t)
				if alive(rig) then
					return rig.frames.root * Vector3.zero + UP * 5 * k + lens * 4 * k, (P.drop and 1.5 or 2) * soft(t)
				end
			end)
		end)
		when(over, function()
			-- РАСПАЛСЯ: осколки уходят обратно в небо
			local cf = pose(over)
			Fx.heroSound(heroId, "r1", cf.Position)
			when(0.7, function()
				Fx.heroSound(heroId, "e1", P.web)
			end)
			local ups = {}
			for i = 1, many(10, 3) do
				ups[i] = Light.line("solid", { bright = 1.4 })
			end
			Forms.act(0.9, ups, function(t)
				for i, h in ups do
					local a = i * 2.4
					local q = math.clamp((t - 0.03 * i) / 0.6, 0, 1)
					local p = P.goal + V(math.cos(a), 0, math.sin(a)) * H * (0.25 + 0.12 * (i % 4)) + V(0, H * (0.3 + 2.6 * q * q), 0)
					Light.put(h, p, p - V(0, H * 0.9 * math.sin(q * PI) + 0.01, 0), 0.16 * k, 0.02, WHITE, 0.2 + 0.8 * q * q, 1)
				end
			end)
		end)
	end

	return Sky
end
