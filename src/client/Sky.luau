-- SKYBREAKER (Hodrek): бьёт кулаком по воздуху, воздух трескается, и из кулака вылетает огромный дрожащий шар. Он пашет землю, вырывает блоки и лопается там, куда смотрел курсор.
-- ready: замах, burst: удар и всё после него. Время общее с сервером, из SkillShapes: S.OrbStart шар сорвался с кулака, S.orbAt(far, доля пути) полёт, S.SkyAgain второй толчок.
-- Место и размер шара в любой миг считает одна функция pose: по ней живут сам шар, борозда в земле (Swell), камни, кольца и свет.
-- Шар собирает orb: прозрачная оболочка, белый туман, свет внутри, ровный край, два дрожащих края и бегущие по нему кольца и трещинки. Всё трясётся: это сгусток землетрясения, а не мыльный пузырь.
-- Движение: в замахе камера наезжает и шар сжимается, с ударом всё отлетает. Шар не катится ровно, а скачет: бьётся о землю на SLAM пути и в конце. Перед взрывом его стягивает внутрь.
-- Трещины в воздухе и на земле рисует Rift.
return function(Fx, kit, lib, Swell, Rift)
	local Sky = {}
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local ground, flatDir, alive, ss, out3 = lib.ground, lib.flatDir, lib.alive, lib.ss, lib.out3
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, FIELD = Enum.Material.Neon, Enum.Material.ForceField
	local hex = Color3.fromHex
	local WHITE, ICE, MIST = hex("FFFFFF"), hex("9AD0FF"), hex("1F74E0") -- голубой, без бирюзы: владелец просил заметно голубее (2026-12-24). MIST насыщенный: неон ярче своего цвета
	local BLUE, PALE = hex("3F9CFF"), hex("B4DAFF") -- края, кольца и трещины; самые светлые линии. Лампы сиреневатые (A9B2FF): от чисто голубой песок зеленеет
	local TINT = hex("082048")
	local LOW = kit.QUALITY < 1
	local UP, HIDE, PI, TAU = V(0, 1, 0), CF(0, 1e4, 0), math.pi, math.pi * 2
	local C = S.Cell
	local SOFT = 0.62 -- доля тряски. Была 0.15, владелец попросил у этого удара хорошее дрожание (2026-12-24)
	local rng = Random.new()

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	local function many(n, few)
		return LOW and few or n
	end
	local when = Swell.when
	local function jolt(k, pos)
		Fx.addShake(k * math.sqrt(SOFT), pos)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 20, 20)
	end
	local function fist(rig)
		local p, arm = rig.frames.gripL, rig.frames.foreL or rig.frames.armL
		return (p or (arm * CF(0, -1.5 * rig.scale, 0)).Position) - arm.UpVector * 0.25 * rig.scale
	end
	-- плоскость XZ лицом к камере: для края шара и трещин
	local function facing(p)
		return CFrame.lookAt(p, eye()) * ANG(-PI / 2, 0, 0)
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


	---------------------------------------------------------------------------
	-- ШАР. draw(место, радиус, куда летит, сила 0..1, на сколько растаял 0..1). Детали лежат в list, их убирает Forms.act
	local function orb()
		local list = {}
		local function put(h)
			table.insert(list, h)
			return h
		end
		local function round(color, tr, mat)
			local q = lib.take("ball", color, 1, mat)
			put({ give = function()
				lib.give("ball", q)
			end })
			return { q = q, tr = tr }
		end
		local shell, fog = round(BLUE, 0, FIELD), round(MIST, 0.5, NEON)
		local halo, heart = put(Light.board("glow", { bright = 1.2, z = -0.5 })), put(Light.board("glow", { bright = 2, z = 0.5 }))
		local rim = put(Light.hoop("solid", { bright = 2 }))
		local ghosts, bands, cracks = {}, {}, {}
		for i = 1, 1 do
			ghosts[i] = put(Light.hoop("solid", { bright = 1.4 }))
		end
		for i = 1, many(2, 1) do
			bands[i] = put(Light.hoop("solid", { bright = 1.3 }))
		end
		for i = 1, many(6, 3) do
			cracks[i] = { a = put(Light.line("solid", { bright = 1.8, z = 0.3 })), b = put(Light.line("solid", { bright = 1.8, z = 0.3 })), till = -1 }
		end
		local function ball(o, p, r, tr)
			o.q.Size, o.q.CFrame, o.q.Transparency = Vector3.one * math.max(0.05, r * 2), CF(p), tr
		end
		return list, function(t, p, R, dir, power, gone)
			local e = eye()
			-- дрожит весь: место, размер, края вразнобой
			local shake = R * (0.018 + 0.03 * power)
			p += rng:NextUnitVector() * shake
			R *= 1 + 0.022 * math.sin(t * 71) + rng:NextNumber(-0.012, 0.012) * power
			local far = (e - p).Magnitude
			local edge = far > R * 1.05 and R * far / math.sqrt(far * far - R * R) or R -- край шара, как его видит камера
			local face = facing(p)
			ball(shell, p, R, gone)
			ball(fog, p, R * 0.97, fog.tr + (1 - fog.tr) * gone)
			Light.show(halo, p, R * 3.1, BLUE, 0.55 + 0.45 * gone)
			Light.show(heart, p, R * (1.15 + 0.2 * math.sin(t * 53)), WHITE, 0.6 + 0.4 * gone)
			local w = math.clamp(R * 0.05, 0.05, 0.36)
			Light.putHoop(rim, face, edge, w, PALE, 0.05 + 0.95 * gone)
			for _, h in ghosts do
				Light.putHoop(h, face + rng:NextUnitVector() * shake * 2.6, edge * (1 + rng:NextNumber(0.01, 0.07) * (0.4 + power)), w * 0.4, BLUE, 0.3 + 0.7 * gone)
			end
			-- волны дрожи бегут по шару от носа к хвосту
			local axis = CFrame.lookAt(p, p + dir, math.abs(dir.Y) > 0.95 and Vector3.xAxis or UP) * ANG(PI / 2, 0, 0)
			for i, h in bands do
				local q = (t * 2.6 + i / #bands) % 1
				local a = q * PI
				Light.putHoop(h, axis * CF(0, -math.cos(a) * R, 0), math.sin(a) * R * 1.005, w * 0.7, BLUE, 1 - 0.75 * math.sin(a) * (1 - gone))
			end
			-- короткие трещинки: вспыхнула, пропала, уже в другом месте
			for _, c in cracks do
				if t > c.till then
					c.till = t + rng:NextNumber(0.1, 0.22)
					local v = ((e - p).Unit + rng:NextUnitVector() * 0.85).Unit
					local s = v:Cross(rng:NextUnitVector())
					s = s.Magnitude > 0.05 and s.Unit or UP
					local m = (v + s * rng:NextNumber(0.35, 0.6)).Unit
					c.v, c.m, c.e = v, m, (m + (s + rng:NextUnitVector() * 0.9).Unit * rng:NextNumber(0.35, 0.6)).Unit
				end
				local k = w * 1.15 * (0.4 + 0.6 * power)
				Light.put(c.a, p + c.v * R * 1.01, p + c.m * R * 1.01, 0.02, k, WHITE, 0.1 + 0.9 * gone)
				Light.put(c.b, p + c.m * R * 1.01, p + c.e * R * 1.01, k, 0.02, WHITE, 0.1 + 0.9 * gone)
			end
		end
	end

	---------------------------------------------------------------------------
	-- вырванные блоки: настоящие кубики того же цвета. o: n, r, out (вбок), up, along (куда ещё несёт), size, open (не лететь в камеру)
	local function cubes(pos, color, mat, o)
		local lens = flatDir(eye() - pos)
		for i = 1, o.n do
			local a = (i + rng:NextNumber(-0.4, 0.4)) / o.n * TAU
			local d = V(math.cos(a), 0, math.sin(a))
			if o.side then
				d = (o.side * (i % 2 * 2 - 1) + d * 0.35).Unit
			end
			if o.open and d:Dot(lens) > 0.45 then
				continue
			end
			local s = o.size * rng:NextNumber(0.55, 1.2)
			local v = d * o.out * rng:NextNumber(0.6, 1.2) + UP * o.up * rng:NextNumber(0.65, 1.2) + (o.along or Vector3.zero)
			Forms.fling("cube1", pos + d * o.r * rng:NextNumber(0.8, 1.1), v, V(s, s * rng:NextNumber(0.75, 1), s), Swell.shade(color), { mat = mat, g = 85, floor = pos.Y + 0.1, life = rng:NextNumber(1.1, 1.6), spin = 8 })
		end
	end

	---------------------------------------------------------------------------
	-- КУДА ЛЕТИТ ШАР
	local function plan(shapes, c)
		local rig = c and alive(c.rig) and c.rig or nil
		local boom = shapes[#shapes]
		local d, k = shapes[1].d or c and c.dir or V(0, 0, -1), c and c.k or 1
		local cam = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CF(0, 20, 20)
		local me = rig and rig.frames.root * Vector3.zero or shapes[1].a - d * 3.5
		local feet = ground(V(me.X, me.Y + 1, me.Z))
		-- drop: бьёт под себя. Шар вбивает себя в землю прямо перед героем, если смотреть с экрана: так его видно
		local drop = d.Y < -0.82 or d.Y < -0.35 and cam.LookVector.Y < -0.72
		local f = d.Y < -0.94 and flatDir(cam.LookVector) or flatDir(d)
		local P = { me = me, feet = feet, f = f, right = f:Cross(UP), k = k, drop = drop, d = d, boom = boom }
		local to = boom.a or feet + d * 20
		local have, one = V(to.X - me.X, 0, to.Z - me.Z):Dot(f), math.sqrt(k)
		to += f * (math.clamp(have, (drop and 6.6 or 11) * one, drop and 7 * one or 1e3) - have)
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
		-- радиусы: на кулаке, сорвался, долетел. Не шире настоящей зоны. В шахте тесно: меньше
		local room = kit.room(feet + V(0, 3, 0), 30)
		local fit = math.clamp(room / 16, 0.6, 1)
		P.r0, P.r1, P.r2 = 1.5 * k, (drop and 3.6 or 5.4) * fit, math.min((drop and 5.4 or 8.6) * fit * k ^ 0.25, (boom.r or 10) * 0.88)
		return P
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Sky.ready(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, c.k
		local P = plan(shapes, c)
		local start = S.PlantAt + 0.05
		local span = wind - start
		if focus then
			task.delay(0.1, function()
				Cine.night(0.6, wind + 1.4, TINT)
			end)
			Cine.hold(P.drop and -3 or -7, wind - 0.03) -- камера наезжает на кулак, а с ударом отлетает
			-- дрожь нарастает вместе с шаром
			for i, q in { 0.12, 0.2, 0.32 } do
				when(start + span * (i - 1) / 3, function()
					if alive(rig) then
						Cine.quake(q, span * 0.55)
					end
				end)
			end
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
			jolt(0.45, at)
		end)
		when(start, function()
			if alive(rig) then
				Fx.heroSound(heroId, "c1", c.feet)
			end
		end)
		veins(c, wind)
		-- ШАР НАДУВАЕТСЯ НА КУЛАКЕ
		local list, draw = orb()
		Forms.act(span, list, function(t, q)
			if not alive(rig) then
				return true
			end
			-- перед самым ударом его сжимает в кулаке, поэтому с ударом он вырывается
			draw(t, fist(rig), P.r0 * (0.12 + 0.98 * Forms.over(math.min(1, q * 1.2))) * (1 - 0.5 * ss(0.8, 0.96, q)), P.f, q, 0)
		end, start)
		Swell.lamp(wind, 30 * math.sqrt(k), hex("A9B2FF"), function(t)
			if alive(rig) then
				return fist(rig) + UP * 2 * k, 3.4 * ss(start, wind, t)
			end
		end)
		-- воздух затягивает в кулак: нити летят со всех сторон и сходятся
		local threads, info = {}, {}
		for i = 1, many(14, 5) do
			threads[i] = Light.line("solid", { bright = 1.5, n = LOW and 4 or 8 })
			info[i] = { d = rng:NextUnitVector(), at = rng:NextNumber(0, 0.3), spin = rng:NextNumber(0.5, 1) * (i % 2 * 2 - 1) }
		end
		Forms.act(span, threads, function(t)
			if not alive(rig) then
				return true
			end
			local tip = fist(rig)
			for i, h in threads do
				local e = info[i]
				local u = (t - e.at) / 0.3
				if u < 0 or t > span - 0.02 then
					Light.off(h)
					continue
				end
				local turn = math.floor(u)
				u -= turn
				local d = ANG(0, turn * 2.4 + e.at * 9, 0):VectorToWorldSpace(e.d)
				local swirl = d:Cross(UP)
				local function on(q)
					local r = 7.5 * k * (1 - q) ^ 1.5 + P.r0 * 0.9
					return tip + d * r + swirl * r * 0.55 * e.spin * (1 - q)
				end
				local a, b = math.max(0, u - 0.35), u
				Light.put(h, on(a), on(b), 0.02, 0.12 * k * math.sin(u * PI), PALE, 0.6, 0.05, on(a + (b - a) / 3), on(a + (b - a) * 2 / 3))
			end
		end, start)
		-- ЗЕМЛЯ ДРОЖИТ под ним, чем ближе удар, тем сильнее
		when(start, function()
			if not alive(rig) then
				return
			end
			Swell.run({
				at = c.feet, rows = many(3, 2), life = span, rig = rig, calm = 1.2,
				seams = { tint = BLUE, n = many(24, 6), charge = function(e, t)
					return 0.55 * ss(0.2, 1, t / span) * math.exp(-((e.far - 7) / 7) ^ 2) * (0.6 + 0.4 * math.sin(t * 47 + e.far))
				end },
				move = function(col, t)
					local on = ss(0, 1, t / span) * (1 - ss(span - 0.05, span, t)) * (1 - ss(16, 24, col.far))
					return on * (0.25 + 0.9 * col.n + 0.45 * math.abs(math.sin(t * (38 + 14 * col.n) + col.n * 40))), on * 0.09 * math.sin(t * 43 + col.n * 30)
				end,
			})
			-- камешки подпрыгивают и висят в воздухе
			local color, mat = kit.stuff(c.feet)
			for i = 1, many(9, 4) do
				when(span * 0.85 * (i / many(9, 4)), function()
					if alive(rig) then
						local a = i * 2.4
						local p = c.feet + V(math.cos(a), 0, math.sin(a)) * rng:NextNumber(3, 8) * k
						Forms.fling("cobble" .. i % 3 + 1, p + V(0, 0.3, 0), V(0, rng:NextNumber(9, 15), 0), rng:NextNumber(0.4, 0.95) * k, Swell.shade(color), { mat = mat, g = 26, floor = p.Y + 0.1, life = 1.1, spin = 6 })
					end
				end)
			end
		end)
		if focus then
			Forms.act(wind, nil, function(_, q)
				Cine.squeeze(0.4 * ss(0.5, 0.95, q))
			end)
		end
	end

	---------------------------------------------------------------------------
	-- УДАР
	function Sky.burst(shapes, c, heroId, focus)
		local rig = c and c.rig
		local P = plan(shapes, c)
		local k, d, f = P.k, P.d, P.f
		local far = ((P.boom.a or P.goal) - (shapes[1].a - d * 3.5)).Magnitude
		local T0, T1 = S.OrbStart, S.orbAt(far, 1)
		-- вниз: шар касается земли почти сразу, дальше сверлит её и лопается на дне. Вперёд: пашет и лопается в конце, потом ещё толчок
		local HIT = P.drop and S.orbAt(far, 0.2) or T1
		local AGAIN = P.drop and T1 or T1 + S.SkyAgain
		local over = T1 + 0.5
		local from = alive(rig) and fist(rig) or P.feet + V(0, 3 * k, 0) + f * 2
		local aim = P.drop and (f * 0.75 - UP * 0.65).Unit or f
		local lens = flatDir(eye() - P.goal)
		local H = P.r2
		local SLAM = 0.4 -- на какой доле пути шар бьётся о землю (второй удар сервера)

		-------------------------------------------------------------------------
		-- ГДЕ ШАР: надулся перед кулаком, сорвался, долетел
		local spot, drift = P.goal, 0 -- куда он упирается: пол или стена. Блоки ломаются, и он идёт следом
		local sink = 0 -- вниз: земля под героем сломана, он падает, и шар проваливается рядом с ним, иначе уйдёт за верх экрана
		local function size(t)
			if t < T0 then
				return P.r0 + (P.r1 - P.r0) * Forms.over(t / T0)
			end
			return (P.r1 + (P.r2 - P.r1) * ss(T0, P.drop and HIT or T1, t)) * (1 - 0.24 * ss(T1 - 0.09, T1 - 0.01, t)) -- перед взрывом его стягивает внутрь
		end
		local function pose(t)
			local R = size(t)
			local p0 = from + aim * (R * 0.95 + 0.2)
			p0 = V(p0.X, math.max(p0.Y, P.feet.Y + (P.drop and 0.3 or 0.62) * R) + sink, p0.Z)
			if t <= T0 then
				return p0, R
			end
			local p2 = spot + (P.face or UP) * R * (P.wall and 0.55 or P.drop and 0.3 or 0.42)
			local q = math.clamp((t - T0) / (HIT - T0), 0, 1) ^ S.OrbPush
			local p1 = V((p0.X + p2.X) / 2, math.max(p0.Y, p2.Y), (p0.Z + p2.Z) / 2)
			local at = p0:Lerp(p1, q):Lerp(p1:Lerp(p2, q), q)
			if not P.drop and not P.wall then
				-- не катится по линейке, а скачет: ударился о землю на втором куске пути и последний раз в конце
				at += UP * R * (q < SLAM and 0.34 * math.sin(q / SLAM * PI) or 0.6 * math.sin((q - SLAM) / (1 - SLAM) * PI))
			end
			return at, R
		end
		local look = 0
		local function follow(t, dt)
			if P.drop then
				if alive(rig) then
					local low = math.min(0, (rig.frames.root * Vector3.zero).Y - P.me.Y)
					sink += math.clamp(low - sink, -70 * dt, 70 * dt)
				end
				P.goal = V(P.goal.X, P.feet.Y + sink, P.goal.Z)
			elseif t > look then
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
			local off = P.goal - spot
			if off.Magnitude > 0.05 then
				drift += 200 * dt
				spot += off.Unit * math.min(off.Magnitude, drift * dt)
			else
				drift = 0
			end
		end

		-------------------------------------------------------------------------
		-- КУЛАК БЬЁТ ПО ВОЗДУХУ
		if focus then
			Cine.night(0.6, over + 1, TINT) -- с запасом: стоп-кадр держит рассвет, а ночь считает по обычным часам
			when(over - 0.1, function()
				Forms.act(0.8, nil, function(_, q)
					Cine.night(0.6 * (1 - ss(0, 1, q)), 0.1, TINT)
				end)
			end)
			Cine.hold(P.drop and 6 or 10, T1 + 0.4)
			Cine.punch(9)
			Cine.roll(-1.1)
			Cine.quake(0.95 * SOFT, 0.35)
			when(T0, function()
				Cine.quake(0.75 * SOFT, T1 - T0 + 0.15) -- пока шар катится, землю трясёт
			end)
			when(0.03, function()
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.08)
			end)
			Fx.sync(T1)
		end
		jolt(0.95, from)
		Fx.heroSound(heroId, "s1", from)
		Light.flare(from + f * 0.6, 7 * k, ICE, 0.2, { long = 0.7 })
		kit.light(from + f * 2, hex("C2C8FF"), 34, 2.4, 0.25)
		do
			-- трещины стоят в воздухе там, куда пришёлся кулак. Развёрнуты больше к камере, чем поперёк удара: с ребра их не видно
			local to = (eye() - from).Unit:Lerp(f, 0.25)
			local at = from + f * (P.drop and 3.5 or 0.8) + UP * (P.drop and 0 or 1.2)
			local plane = CFrame.lookAt(at, at + to) * ANG(-PI / 2, 0, 0)
			Rift.star(plane, (P.drop and 9.5 or 14) * math.sqrt(k), { life = 0.62, tint = BLUE, snap = 0.36, soft = P.drop and 0.3 or 0, panes = 12, push = f * 26, floor = P.feet.Y + 0.3 })
			Light.ripple(CFrame.lookAt(from, from + aim) * ANG(PI / 2, 0, 0), 1 * k, 6.5 * k, 0.34 * k, BLUE, 0.3)
		end
		do
			-- от удара пыль сносит назад и в стороны
			local color, mat = kit.stuff(P.feet)
			Swell.dust(P.feet + f * 2, many(9, 4), 1.6 * k, 22, 1.7 * k, color)
			Swell.rocks(P.feet + f * 3 + V(0, 0.4, 0), color, mat, { n = many(10, 4), r = 1.6 * k, speed = 24, size = 0.7 * k, slab = 0.4, open = true })
		end

		-------------------------------------------------------------------------
		-- ШАР ЛЕТИТ
		local loop
		when(T0, function()
			loop = Fx.heroLoop(heroId, "o1", from)
			Fx.heroSound(heroId, "g1", from)
		end)
		local list, draw = orb()
		-- он летит быстрее, чем успевает глаз: за ним остаются два прошлых шара
		local past = {}
		for i = 1, many(2, 0) do
			local q = lib.take("ball", MIST, 1, NEON)
			past[i] = q
			table.insert(list, { give = function()
				lib.give("ball", q)
			end })
		end
		local tails = {}
		for i = 1, many(12, 4) do
			tails[i] = Light.line("solid", { bright = 1.5 })
			table.insert(list, tails[i])
		end
		local going, popped = aim, false
		Forms.act(T1 + 0.2, list, function(t, _, dt)
			if popped then
				return true -- шар лопнул: дальше его рисует взрыв
			end
			follow(t, dt)
			local p, R = pose(t)
			local back = pose(math.max(0, t - 0.035))
			local v = p - back
			if v.Magnitude > 0.2 then
				going = v.Unit
			end
			draw(t, p, R, going, math.min(1, 0.55 + t / T1 * 0.45), 0)
			-- хвост: воздух срывает с краёв
			local cf = CFrame.lookAt(p, p + going, math.abs(going.Y) > 0.95 and Vector3.xAxis or UP)
			for i, h in tails do
				local a = i / #tails * TAU + 0.3
				local e = p + cf:VectorToWorldSpace(V(math.cos(a), math.sin(a), 0.12) * R * 1.03)
				Light.put(h, e, e - v * (2 + 1.6 * (i % 3)), 0.34, 0.02, i % 3 == 0 and PALE or BLUE, t < T0 and 1 or 0.15, 1)
			end
			for i, q in past do
				local was, wasR = pose(math.max(T0, t - 0.045 * i))
				q.Size, q.CFrame, q.Transparency = Vector3.one * wasR * (1.9 - 0.22 * i), CF(was), (t < T0 + 0.05 or P.drop) and 1 or 0.74 + 0.1 * i
			end
		end)
		-- свет от шара едет по земле вместе с ним
		Swell.lamp(T1, 46, hex("98A6FF"), function(t)
			local p, R = pose(t)
			return p + UP * R * 0.8 + lens * R * 0.7, (P.drop and 1.7 or 2.6) * ss(0, 0.12, t)
		end)
		Swell.lamp(T1, 24, hex("A9B2FF"), function(t)
			if alive(rig) then
				return rig.frames.root * Vector3.zero + UP * 5 * k + lens * 5 * k, 1.8
			end
		end)
		-- пять раз за полёт: сервер ломает кусок пути, и блоки летят из-под шара
		for i = 1, 5 do
			local t = S.orbAt(far, i / 5)
			if P.drop and t < HIT - 0.01 or t > T1 - 0.02 then
				continue
			end
			when(t, function()
				local p, R = pose(t)
				local at = P.wall and p or V(p.X, math.min(p.Y, spot.Y + R), p.Z)
				local color, mat = kit.stuff(ground(p))
				cubes(P.drop and p + UP * R * 0.35 or at - UP * R * 0.35, color, mat, {
					n = many(P.drop and 7 or 8, 3), r = R * (P.drop and 0.55 or 0.8), out = P.drop and 19 or 30, up = P.drop and 45 or 38, size = P.drop and 1.9 or 2.9, open = P.drop,
					side = not P.drop and P.right or nil, along = not P.drop and f * 9 or nil,
				})
				Swell.dust(V(p.X, spot.Y, p.Z), many(5, 2), R * 0.8, 18, 2.4, color)
				Light.ripple(CFrame.lookAt(p, p + going, math.abs(going.Y) > 0.95 and Vector3.xAxis or UP) * ANG(PI / 2, 0, 0), R * 0.9, R * 1.75, 0.34, BLUE, 0.26)
				jolt(0.55 + 0.05 * i, p)
				if i % 2 == 1 then
					Fx.heroSound(heroId, "a1", p, 1.15 - 0.05 * i)
				end
				if i == 2 and not P.drop and not P.wall then
					-- ОТСКОК: ударился о землю, она треснула звездой, блоки взлетели кругом, шар пошёл выше и быстрее
					local low = V(p.X, spot.Y, p.Z)
					Rift.floor(low, R * 1.9, { n = 7, life = 1, wide = 0.85, hole = 0.25, tint = BLUE })
					Light.ripple(CF(low + UP * 0.6), R * 0.8, R * 2.6, 0.5, BLUE, 0.36)
					cubes(low + UP * 0.6, color, mat, { n = many(12, 4), r = R * 0.9, out = 26, up = 44, size = 2.6, open = true })
					Swell.rays(low + UP * 0.3, many(12, 4), R, R * 1.3, 0.5, PALE)
					jolt(0.75, p)
					if focus then
						Cine.punch(5)
						Cine.roll(0.9)
					end
				end
			end)
		end

		-------------------------------------------------------------------------
		-- ЗЕМЛЯ: перед шаром блоки прижимает, по бокам встаёт борозда, в конце воронка и две волны
		local lip = math.max(C * 1.3, 0.62 * H + C * 0.55)
		local LAST = over + 0.95
		local p0 = pose(0)
		local L0 = V(p0.X, 0, p0.Z)
		local way = V(P.goal.X, 0, P.goal.Z) - L0
		local long = math.max(1, way.Magnitude)
		local run = long > 1 and way.Unit or f
		local flank = V(-run.Z, 0, run.X)
		if not P.wall then
			local ball, ballR, ballT, ballY = 0, P.r0, -1, p0.Y -- где шар вдоль пути: считаем раз за кадр
			Swell.run({
				at = P.goal, rows = LOW and 3 or 6, life = LAST, rig = rig, tall = C * 2.6, calm = P.drop and 0.8 or 1.6,
				seams = { tint = BLUE, n = LOW and 14 or 34, keep = LOW and 5 or 12, charge = function(e, t)
					local on = 0
					if t < T1 and not P.drop then
						-- свет в щелях бежит рядом с шаром
						local r = V(e.at.X, 0, e.at.Z) - L0
						local s, w = r:Dot(run), math.abs(r:Dot(flank))
						on = 0.9 * math.exp(-((s - ball - 2) / 7) ^ 2 - (w / 11) ^ 2)
					end
					for q = 0, 1 do
						local u = t - HIT - q * (AGAIN - HIT)
						if u > 0 then
							on = math.max(on, (0.95 - 0.2 * q) * math.exp(-((e.far - 74 * u) / 7) ^ 2) * (1 - ss(14, 34, e.far)))
						end
					end
					return on
				end },
				move = function(col, t)
					if ballT ~= t then
						ballT = t
						local p
						p, ballR = pose(math.min(t, T1))
						ball, ballY = (V(p.X, 0, p.Z) - L0):Dot(run), p.Y
					end
					col.ray = col.ray or col.out
					local u = t - HIT
					local near = 1 - (P.drop and ss(-0.35, 0.3, col.ray:Dot(lens)) or 0.88 * ss(-0.35, 0.45, col.ray:Dot(lens)) * ss(4, 9, col.far)) -- со стороны камеры ниже
					local y, tilt = 0, Vector3.zero
					-- борозда
					if not P.drop then
						local r = V(col.x, 0, col.z) - L0
						local s, w = r:Dot(run), r:Dot(flank)
						local x = ball - s -- насколько шар уже проехал этот блок
						local side = math.max(C * 1.05, ballR * 0.9 + C * 0.35)
						local wall = math.exp(-((math.abs(w) - side) / (C * 0.75)) ^ 4) + 0.35 * math.exp(-((math.abs(w) - side - C) / C) ^ 2)
						local came = ss(-7, 1, x) * (s > 0 and 1 or ss(-6, 0, s)) * (1 - ss(long - 1, long + 5, s))
						local stay = math.exp(-math.max(0, x - 3) / 13) * (1 - ss(0.05, 0.35, u))
						local rise = wall * came * stay * ss(1, 9, s)
						y += rise * (3.4 + 4.6 * col.n + 0.5 * math.sin(t * 57 + col.n * 40))
						tilt += flank * (w > 0 and 1 or -1) * rise * (0.22 + 0.25 * col.n)
						-- вокруг всё мелко дрожит
						local hum = math.exp(-((s - ball) / 12) ^ 2 - (w / 16) ^ 2) * (1 - ss(0, 0.3, u))
						y += hum * 0.55 * math.abs(math.sin(t * (41 + 9 * col.n) + col.n * 50))
						-- под шаром продавлено
						y -= 1.6 * math.exp(-(w / (ballR * 0.8)) ^ 4) * ss(-4, 1, x) * ss(0, 5, s) * (s < long and 1 or 0)
					end
					local bye = ss(over - HIT + 0.05, LAST - HIT - 0.1, u + 0.25 * col.n)
					if u > -0.1 then
						-- воронка: в середине просело, край встаёт и валится наружу
						local under = 1 - ss(lip - C * 0.9, lip - C * 0.2, col.far)
						y -= under * (P.drop and 0 or 2.6) * (0.25 + 0.75 * ss(-0.1, 0.06, u) + 0.35 * math.clamp((u - (AGAIN - HIT)) / 0.06, 0, 1))
						local rim = math.exp(-((col.far - lip) / (C * 0.62)) ^ 4)
						local up = Forms.over(math.min(1, math.max(0, u - 0.02) / 0.16)) + 0.4 * Forms.over(math.clamp((u - (AGAIN - HIT)) / 0.16, 0, 1))
						y += rim * up * (P.drop and 3.4 or 8.5) * (0.75 + 0.6 * col.n) * near
						tilt += col.ray * rim * math.min(1, up) * (P.drop and 0 or 0.3 + 0.22 * col.n) * near
						-- и две волны наружу
						for q = 0, 1 do
							local x = col.far - lip - 48 * (u - q * (AGAIN - HIT))
							if x < 12 and x > -20 and u > q * (AGAIN - HIT) then
								local w = x > 0 and 4.6 or 7.5
								local e = (q == 0 and 9 or 7.5) * math.exp(-(x / w) ^ 2) * (1 - ss(24, 40, col.far)) * ss(lip, lip + 4, col.far) * near
								y += e
								tilt += col.ray * e * 2 * x / (w * w) * 0.2
							end
						end
						-- после взрыва всё ещё дрожит и затихает
						y += 0.7 * math.exp(-math.max(0, u) * 3.2) * math.abs(math.sin(t * 46 + col.n * 50)) * (1 - ss(22, 36, col.far)) * ss(0, 0.1, u)
					end
					if P.drop and col.p then
						-- шар вдавливает блоки, которых касается: верх столба не выше его низа. Соседи съезжают воронкой, чтобы не закрывать его. У дальних открылся бок, поэтому и они встают столбами
						local x, z = math.max(0, math.abs(col.x - P.goal.X) - C / 2), math.max(0, math.abs(col.z - P.goal.Z) - C / 2)
						local gap = math.sqrt(x * x + z * z)
						if gap < ballR + C and u < 0.12 + T1 - HIT then
							local top = gap < ballR and ballY - math.sqrt(ballR * ballR - gap * gap) or ballY + (gap - ballR) * 1.3
							y = -math.clamp(col.p.Y - top, 0.06, C * 1.7)
						end
					end
					local a = tilt.Magnitude
					if a > 0.001 then
						col.out = tilt / a
					end
					return y * (1 - bye), a * (1 - bye)
				end,
			})
		end

		-------------------------------------------------------------------------
		-- вниз: шар вошёл в землю и сверлит её
		if P.drop then
			when(HIT, function()
				local at = P.goal
				local color, mat = kit.stuff(at)
				Fx.heroSound(heroId, "a1", at)
				Light.flare(at + UP * 1.5 + lens * H * 0.6, 1.1 * H, WHITE, 0.2)
				Light.ripple(CF(at + UP * 0.6), 0.7 * H, 1.9 * H, 0.36, BLUE, 0.3)
				Swell.rocks(at + UP * 0.5, color, mat, { n = many(12, 5), r = 0.7 * H, speed = 24, size = 0.12 * H, slab = 0.4, up = { 0.8, 1.7 }, life = 1.2, open = true })
				jolt(0.95, at)
				if focus then
					Cine.punch(3)
				end
			end)
		end

		-------------------------------------------------------------------------
		-- ШАР ЛОПНУЛ
		when(T1, function()
			Fx.fadeLoop(loop, 0.1)
			local p = pose(T1)
			local R = H -- сжался и рванул: взрыв считаем от полного размера
			local at = P.goal
			local n0 = P.face or UP
			local color, stone = kit.stuff(at)
			Fx.heroSound(heroId, "h1", at)
			-- оболочка раздувается и рвётся, край уходит кольцом
			local bits, pop = orb()
			Forms.act(0.3, bits, function(t, q)
				popped = true
				pop(t + T1, p, R * (0.76 + 1.25 * out3(q)), going, 1, ss(0.05, 0.9, q))
			end)
			Light.flare(p + lens * R * 0.5, 1.7 * R, WHITE, 0.24)
			-- воздух трескается на полнеба
			local crackAt = P.drop and p + UP * R * 1.3 or p + UP * R * 0.25
			Rift.star(facing(crackAt), H * (P.drop and 1.9 or 2.6), { life = P.drop and 0.6 or 1, tint = BLUE, snap = 0.3, soft = P.drop and 0.3 or 0, panes = 13, push = lens * 16, floor = P.drop and at.Y - 9 or at.Y + 0.4 })
			Light.ripple(function()
				return facing(p)
			end, R, R * 2.7, 0.55, BLUE, 0.4)
			Light.ripple(CF(at + n0 * 0.6) * (P.wall and CFrame.lookAt(Vector3.zero, n0) * ANG(-PI / 2, 0, 0) or CF()), R * 0.8, R * 3, 0.5, BLUE, 0.5, { wait = 0.05 })
			Swell.rays(at + n0 * 0.3, many(18, 6), 0.8 * R, (P.drop and 1.3 or 2.2) * R, 0.62, PALE)
			cubes(P.drop and p + UP * R * 0.5 or at + n0 * 0.6, color, stone, { n = many(20, 7), r = 0.55 * R, out = P.drop and 24 or 30, up = P.drop and 50 or 48, size = P.drop and 2 or 3.3, open = true })
			if not P.drop and not P.wall and not LOW then
				-- три блока пролетают мимо камеры, по краям экрана: взрыв достаёт до игрока, а героя не закрывает
				local e = eye()
				local side = (e - at).Unit:Cross(UP)
				for i = -1, 1 do
					local aim2 = e + side * (i == 0 and 15 or i * 12) + UP * (i == 0 and 3 or 6)
					local T = 0.62 + 0.08 * i
					Forms.fling("cube1", at + UP * 2, (aim2 - at) / T + UP * 0.5 * 60 * T, Vector3.one * (2.4 + 0.5 * i), Swell.shade(color), { mat = stone, g = 60, life = 1.1, spin = 9 })
				end
			end
			if P.drop then
				-- вниз первые кубики сразу уходят за верх экрана. Эти летят низко, перед героем: видно, что блоки сломались
				local me = alive(rig) and rig.frames.root * Vector3.zero or P.me
				local low = ground(V(me.X, me.Y + 1, me.Z) + f * 3.5) -- герой мог провалиться глубже шара: кубики летят с того пола, где он стоит
				cubes(low + UP * 0.6, color, stone, { n = many(14, 6), r = 1.4, out = 8, up = 34, size = 1.25, open = true })
			end
			Swell.rocks(at + n0 * 0.5, color, stone, { n = many(20, 7), r = 0.6 * R, speed = P.drop and 26 or 40, size = 0.12 * R, slab = 0.4, up = { 0.7, 1.9 }, life = 1.5, open = true })
			Swell.dust(at, many(14, 6), 0.7 * R, 32, 0.4 * R, color)
			kit.light(at + n0 * 5 + lens * 0.8 * R, hex("C2C8FF"), 60, P.drop and 2.4 or 4.5, 0.55)
			jolt(1.15, at)
			if focus then
				Cine.punch(11)
				Cine.roll(-1.3)
				Cine.quake(1.5 * SOFT, 0.85)
				when(0.05, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
				end)
			end
			-- после взрыва не темнеет сразу: свет лежит на воронке и на герое
			local T = 0.95
			local function soft(t)
				return ss(0, 0.1, t) * (1 - ss(T - 0.55, T, t))
			end
			Swell.lamp(T, 50, hex("C2C8FF"), function(t)
				return spot + UP * 7 + lens * R, (P.drop and 0.9 or 2.6) * soft(t)
			end)
			Swell.lamp(T, P.drop and 34 or 26, hex("A9B2FF"), function(t)
				if alive(rig) then
					return rig.frames.root * Vector3.zero + UP * 5 * k + lens * 4 * k, (P.drop and 1.5 or 2) * soft(t)
				end
			end)
		end)
		when(T1 + S.SkyAgain, function()
			-- ВТОРОЙ ТОЛЧОК идёт следом по земле
			local at = P.goal
			local color, stone = kit.stuff(at)
			Fx.heroSound(heroId, "r1", at)
			Swell.rocks(at + (P.face or UP) * 0.5, color, stone, { n = many(12, 5), r = 0.9 * H, speed = P.drop and 20 or 28, size = 0.11 * H, slab = 0.5, up = { 0.8, 1.6 }, life = 1.2, open = true })
			Swell.rays(at + (P.face or UP) * 0.3, many(12, 4), 1.2 * H, (P.drop and 0.9 or 1.4) * H, 0.45, PALE)
			if not P.wall then
				Light.ripple(CF(at + UP * 0.6), H, 3.4 * H, 0.34, BLUE, 0.45)
				Swell.dust(at, many(8, 3), 1.1 * H, 20, 0.34 * H, color)
			end
			jolt(0.8, at)
			if focus then
				Cine.punch(3)
			end
		end)
	end

	return Sky
end
