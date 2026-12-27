-- WYRMSPIRE (R у Tazo): взмах клинками поднимает смерч у цели, из земли выходит чёрный дракон, обвивает его, ревёт наверху
-- и падает пастью вниз сквозь середину. Весь дракон уходит в землю, смерч лопается.
-- Дракон: модель WyrmMesh (assets/models/wyrm). Тело это много одинаковых звеньев torso на пути головы, поэтому изгибается как угодно.
-- Смерч: живой (Wind.twister), стенки и ленты двигаются по точкам. Дракон летит по ветру: в ту же сторону, качается вместе с осью смерча.
-- Нет Mesh API или сетка занята: прежние ярусы spireout и spirein из FxSpireMesh.
return function(Fx, part, tween, Blade, T)
	local kit, Forms, Cine, Light, Creature = Blade.kit, Fx.Forms, Fx.Cine, Fx.Light, Fx.Creature
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local UP, PI, TAU, ss = Vector3.yAxis, math.pi, math.pi * 2, Forms.ss
	local LOW, HIDE, when, hold, flat = T.LOW, T.HIDE, T.when, T.hold, T.flat
	local WHITE, INK, SOOT = hex("FFFFFF"), hex("07100C"), hex("22332B")
	local GREEN, PALE, ASH = hex("4FD63A"), hex("C9F7CF"), hex("8FA89A")
	local kind = Creature.load("WyrmMesh")
	local WINDWAY = -1 -- куда крутит ветер: угол убывает. Смерч, камни, пыль и дракон идут в одну сторону

	---------------------------------------------------------------------------
	-- ЗАМАХ: клинки у земли собирают ветер вокруг героя, потом он уходит вверх спиралью
	local function wind(c)
		local rig, w = c.rig, c.windT
		local function live()
			return not rig.dead and rig.dancing == c.dance
		end
		local list = { hold(Forms.take("gyre1", PALE, NEON, 0)), hold(Forms.take("gyre2", WHITE, NEON, 0)), hold(Forms.take("gyre1", SOOT, SMOOTH, 0)), not LOW and hold(Forms.take("gyre2", GREEN, NEON, 0)) or nil }
		-- ветер стягивается к герою с земли, обвивает его и уходит вверх
		Fx.Wind.stream({
			at = function()
				return T.heart(rig) or c.stand.Position
			end, unit = 11 * rig.scale, n = 34, life = w + 0.34, fly = 0.42, long = 0.5, wide = 0.2 * rig.scale, color = PALE, tr = 0.15, loop = true, live = live,
			path = function(u, b)
				local mid = T.heart(rig) or c.stand.Position
				local r = (1.7 + (6.5 + 2.5 * b.q) * (1 - u) ^ 1.8) * rig.scale
				local q = b.a + WINDWAY * (1.2 + 4.6 * u ^ 1.2)
				return mid + V(math.cos(q) * r, (-2.7 + 0.5 * b.q + (5.5 + 3 * b.z) * u ^ 2.4) * rig.scale, math.sin(q) * r)
			end,
		})
		local a = 0
		Forms.act(w + 0.32, list, function(t, _, dt)
			local mid = T.heart(rig)
			if not mid or not live() then
				return true
			end
			-- сначала медленно у ног, на взмахе раскручивается и летит вверх
			local go = ss(w * 0.6, w, t)
			a += dt * (4 + 30 * go)
			local grow, out = ss(w * 0.15, w * 0.55, t), ss(w + 0.04, w + 0.32, t)
			local lift = -2.6 + 5.2 * ss(w * 0.66, w + 0.1, t) + 6 * out
			for i, h in ipairs(list) do
				local r = (3.4 + 0.5 * i) * rig.scale * grow * (1 + 0.5 * out)
				Forms.put(h, CF(mid + UP * (lift + (i - 2) * 0.5) * rig.scale) * ANG(0.12 * math.sin(i * 2), a * (i % 2 == 0 and 1.15 or 1) + i * 1.7, 0) * CFrame.Angles(0, 0, 0.1 * i), V(-r, r * 1.5 * (1 - out) + 0.02, r))
			end
		end)
		when(w * 0.62, function()
			if live() then
				local at = c.stand.Position
				-- мелкие камешки отрывает от земли и закручивает
				for i = 1, LOW and 5 or 14 do
					local q = i * 2.4
					local o = V(math.cos(q), 0, math.sin(q))
					local color, mat = kit.stuff(at + o * 2)
					Forms.fling("cobble" .. i % 3 + 1, at + o * rng:NextNumber(1.6, 3.6) + UP * 0.3, V(-o.Z, 0, o.X) * rng:NextNumber(9, 15) + UP * rng:NextNumber(12, 24), rng:NextNumber(0.2, 0.5), color, { mat = mat, g = 22, life = rng:NextNumber(0.5, 0.8) })
				end
			end
		end)
	end

	---------------------------------------------------------------------------
	-- ПУТЬ ДРАКОНА: точки через равные шаги, чтобы по длине находить место и направление
	local STEP = 0.5
	local function track(knots)
		local pts, total = { knots[1] }, 0
		local carry = 0
		for i = 1, #knots - 1 do
			local p0, p1, p2, p3 = knots[math.max(1, i - 1)], knots[i], knots[i + 1], knots[math.min(#knots, i + 2)]
			local was, n = p1, 14
			for k = 1, n do
				local u = k / n
				local q = (p1 * 2 + (p2 - p0) * u + (p0 * 2 - p1 * 5 + p2 * 4 - p3) * (u * u) + (p1 * 3 - p0 - p2 * 3 + p3) * u ^ 3) * 0.5
				local l = (q - was).Magnitude
				while l > 1e-4 and carry + l >= STEP do
					local e = (STEP - carry) / l
					was = was:Lerp(q, e)
					table.insert(pts, was)
					l = (q - was).Magnitude
					carry = 0
				end
				carry += l
				was = q
			end
		end
		total = (#pts - 1) * STEP
		return function(s)
			local x = math.clamp(s / STEP, 0, #pts - 1.001)
			local i = math.floor(x)
			local a, b = pts[i + 1], pts[i + 2]
			return a:Lerp(b, x - i), (b - a).Unit
		end, total
	end

	local function burst(shapes, c, heroId, focus)
		local last = shapes[#shapes]
		local rig = c and c.rig
		local R = last.r / 1.15
		local size = R / 7.5
		local ground = kit.ground(last.a + UP * 5, 24) or last.a
		local at = V(last.a.X, ground.Y, last.a.Z)
		local cam = workspace.CurrentCamera
		local stand = rig and rig.frames.root
		local eye = stand and stand.Position or cam and cam.CFrame.Position or at - last.d * 10
		local toHero = flat(eye - at)
		-- бьёт себе под ноги: он сам стоит в середине смерча, дракон поднимается за ним, если смотреть с экрана, и ниже камеры
		local under = V(eye.X - at.X, 0, eye.Z - at.Z).Magnitude < R
		if under and cam then
			toHero = flat(cam.CFrame.Position - eye)
		end
		local side = toHero:Cross(UP).Unit
		-- высота: сколько есть места над целью
		local H = math.clamp(kit.room(at + UP * 2, 26 * size), 9, 17 * size)
		local k = 1.95 * size * math.clamp(H / (15 * size), 0.6, 1) -- размер дракона: в низком тоннеле меньше
		if cam and focus then
			-- дракон ревёт наверху: держим голову в кадре. top: докуда видно на этом расстоянии
			local look = cam.CFrame.LookVector
			local far = V(at.X - cam.CFrame.Position.X, 0, at.Z - cam.CFrame.Position.Z).Magnitude
			local top = cam.CFrame.Position.Y + far * math.tan(math.asin(math.clamp(look.Y, -1, 1)) + math.rad(33))
			H = math.clamp(top - at.Y - 5.4 * k, 6.5, H)
			if under then
				H = math.min(H, math.clamp((cam.CFrame.Position.Y - at.Y) * 0.42, 4.5, 9))
				k *= 0.62
			end
		end
		-- axis: где дракон наверху и куда падает. Обычно середина смерча, а если там стоит герой, то за ним
		local axis = under and at - toHero * R * 0.8 or at
		local bite, roar = Shapes.WyrmBite, Shapes.WyrmRoar
		-- яма под смерчем углубляется, он опускается вместе с ней
		local floorY, look = at.Y, 0
		local function sag(t)
			if t > look then
				look = t + 0.12
				local g = kit.ground(V(at.X, floorY + 3, at.Z), 20)
				if g and g.Y < floorY and t < bite then
					floorY = g.Y
				end
			end
		end
		local low = at.Y -- плавная высота пола

		if focus then
			Cine.night(0.42, bite + 0.35, hex("0A1A14"))
			Cine.hold(9, bite + 0.25)
		end

		-----------------------------------------------------------------------
		-- СМЕРЧ
		local tiers = (LOW or under) and 3 or 5
		local gale -- живой смерч; nil: рисуем ярусами
		-- герой в середине: вихрь низкий и широкий, чаша по пояс. Высокая стена закрывала его, как шина
		local HS = under and 3.4 * size or math.min(H * 1.75, math.max(9, kit.room(at + UP * 2, 26 * size)), 19 * size) -- смерч выше дракона: морда спереди, на его фоне
		local tall = HS / tiers
		local walls = {}
		local function wide(y) -- радиус смерча на высоте y (доля)
			return under and R * (0.62 + 0.42 * y) or R * (0.32 + 0.14 * y + 0.44 * y * y)
		end
		local breath = 1 -- встал и дышит
		gale = Fx.Wind.twister({
			dir = WINDWAY, bend = R * (under and 0.06 or 0.42), body = SOOT:Lerp(ASH, 0.5), band = PALE:Lerp(ASH, 0.25), tr = 0.05, seed = rng:NextNumber(0, 20),
			wide = function(y)
				return wide(y) * breath
			end,
			-- герой внутри: между ним и камерой лент нет
			clear = under and function(x, z)
				return 1 - 0.9 * ss(-0.1, 0.45, x * toHero.X + z * toHero.Z)
			end or nil,
			bare = under,
		})
		for i = 1, gale and 0 or tiers do
			local v = i % 2 + 1
			local dim = (under and 0.6 or 0.45) + (under and 0.4 or 0.5) * (i / tiers) -- смерч светлее дракона: чёрное на сером читается
			walls[i] = { body = hold(Forms.take("spireout" .. v, SOOT:Lerp(ASH, dim), SMOOTH, 0)), edge = hold(Forms.take("spireoutedge" .. v, i % 2 == 0 and PALE or ASH:Lerp(WHITE, 0.4), NEON, 0)) }
			if i > tiers - 2 then
				walls[i].back = hold(Forms.take("spirein" .. v, SOOT:Lerp(ASH, dim * 0.7), SMOOTH, 0))
			end
		end
		local list = {}
		for _, o in walls do
			for _, h in o do
				table.insert(list, h)
			end
		end
		-- вокруг стены ходят мазки разрезов: это клинки, а не просто ветер
		local cutsAt = {}
		for i = 1, gale and 0 or LOW and 2 or 5 do
			local h = hold(Forms.take(i % 2 == 0 and "gyre2" or "gyre1", i % 3 == 0 and GREEN or i % 2 == 0 and WHITE or PALE, NEON, 0))
			table.insert(list, h)
			cutsAt[i] = { h = h, y = i / (LOW and 2.4 or 5.4), w = rng:NextNumber(11, 16), a = i * 2.2, tilt = rng:NextNumber(-0.3, 0.3) }
		end
		if gale then
			table.insert(list, gale)
		end
		local spin, rocks, soot = 0, 0, 0
		Forms.act(bite + 0.34, list, function(t, _, dt)
			if rig and rig.dead and t < bite then
				return true
			end
			sag(t)
			low += (floorY - low) * math.min(1, dt * 9)
			local grow, out = Forms.over(ss(0, 0.3, t)), ss(bite - 0.02, bite + 0.26, t)
			spin += dt
			-- перед падением дракона смерч стягивается, на ударе его рвёт в стороны
			local squeeze = 1 - 0.28 * ss(roar, bite, t) + (under and 0.25 or 1.15) * out -- герой внутри: стена не раздаётся на камеру, а оседает
			if gale then
				breath = grow
				gale.step(dt, V(at.X, low, at.Z), HS * (0.25 + 0.75 * ss(0, 0.34, t)), under and 1 or 1 - 0.28 * ss(roar, bite, t), out)
			end
			for i, o in walls do
				local up = (i - 0.5) / tiers
				local rise = ss(0.03 * i, 0.16 + 0.05 * i, t)
				local r = math.max(0.05, wide(up) * grow * rise * squeeze)
				local bend = V(math.sin(t * 2.3 + up * 2.6), 0, math.cos(t * 1.9 + up * 2.2)) * R * 0.13 * up
				local p = V(at.X, low + (i - 0.5) * tall * (0.5 + 0.5 * grow) - 2 * out, at.Z) + bend
				local turn = CF(p) * ANG(0.06 * math.sin(t * 3 + i), -spin * (15 - 7 * up) - i, 0.06 * math.cos(t * 3 + i))
				local thin = (1 - out) ^ (under and 3 or 1.4)
				local sz = V(r, tall * 1.35 * thin * rise + 0.05, r)
				Forms.put(o.body, turn, sz)
				Forms.put(o.edge, turn, V(sz.X * 1.01, sz.Y, sz.Z * 1.01))
				if o.back then
					Forms.put(o.back, turn, sz * V(0.98, 1, 0.98))
				end
			end
			for _, o in cutsAt do
				local r = wide(o.y) * 1.22 * grow * squeeze
				Forms.put(o.h, CF(at.X, low + o.y * HS, at.Z) * ANG(o.tilt, 0, o.tilt * 0.7) * ANG(0, o.a + spin * o.w, 0), V(-r, r * 0.9 * (1 - out) + 0.03, r))
			end
			if t > bite then
				return
			end
			-- камни и пыль засасывает по кругу вверх
			rocks += dt
			while rocks > (LOW and 0.09 or 0.035) do
				rocks -= LOW and 0.09 or 0.035
				local q = rng:NextNumber(0, TAU)
				local o = V(math.cos(q), 0, math.sin(q))
				local from = V(at.X, low + 0.4, at.Z) + o * R * rng:NextNumber(0.5, 0.95)
				local color, mat = kit.stuff(from)
				local near = under and o:Dot(toHero) > 0.2 -- между героем и камерой: только мелочь и низко
				Forms.fling("cobble" .. rng:NextInteger(1, 3), from, V(o.Z, 0, -o.X) * rng:NextNumber(13, 22) - o * 8 + UP * rng:NextNumber(18, 34) * (near and 0.35 or 1), rng:NextNumber(0.35, 1.1) * (near and 0.5 or 1), color:Lerp(WHITE, 0.06), { mat = mat, g = 16, life = rng:NextNumber(0.5, 0.9) })
			end
			soot += dt
			if soot > (LOW and 0.16 or 0.07) then
				soot = 0
				local q = rng:NextNumber(0, TAU)
				local o = V(math.cos(q), 0, math.sin(q))
				Forms.puff(V(at.X, low + 0.6, at.Z) + o * R * 0.7, V(o.Z, 0.15, -o.X) * 14 + o * 3, rng:NextNumber(1.8, 3.2), rng:NextNumber() < 0.5 and SOOT or ASH, { life = 0.55, tr = 0.25, up = 3 })
			end
		end)
		-- каждый удар ветра: мазок поперёк смерча
		for k = 1, #shapes - 1 do
			when(shapes[k].t, function()
				if rig and rig.dead then
					return
				end
				local y = low + H * rng:NextNumber(0.12, 0.45)
				local tilt = rng:NextNumber(0.15, 0.6) * (k % 2 * 2 - 1)
				local along = (side * math.cos(tilt) + UP * math.sin(tilt)).Unit
				T.brush(V(at.X, y, at.Z) + toHero * R * (under and -0.85 or 0.85), along, toHero, R * 0.95, 0.8 * size, { color = k % 3 == 0 and GREEN or PALE, dark = SOOT, life = 0.24, draw = 0.06, small = true })
				Fx.addShake(k == 1 and 0.35 or 0.14, at)
				if k == 1 then
					Fx.heroSound(heroId, "h3", at)
					T.debris(at, -toHero, 12, 24)
					Light.ripple(CF(at + UP * 0.6), 1, R * 1.1, 0.8, PALE, 0.4, { bright = 1.4 })
					kit.light(at + UP * 3, GREEN, 34, 3, 0.5)
				end
			end)
		end

		-----------------------------------------------------------------------
		-- ДРАКОН
		local solid = Forms.solid("spireout1") -- есть ли настоящие сетки
		local gap, n = 1.36 * k, solid and (LOW and 12 or 21) or (LOW and 8 or 14)
		if LOW or not solid then
			gap *= solid and 1.45 or 1.6
		end
		local knots = {}
		local top = axis + UP * (H + 1.5 * k)
		-- вышел из земли за смерчем, полтора витка вверх, наверху перегнулся к герою, потом свечкой вниз
		local a0 = math.atan2(-toHero.Z, -toHero.X)
		local LOOPS = 1.4
		for i = 0, 26 do
			local u = i / 26
			local q = a0 + WINDWAY * u * LOOPS * TAU
			local r = R * (0.98 + 0.12 * math.sin(u * PI)) * (1 - 0.35 * ss(0.78, 1, u))
			table.insert(knots, V(at.X + math.cos(q) * r, at.Y - 5 * k + (H + 5.5 * k) * u ^ 0.92, at.Z + math.sin(q) * r))
		end
		local climb = #knots
		-- цель близко: морда тянется к игроку меньше и держится выше, иначе она закроет самого героя
		local away = V(eye.X - at.X, 0, eye.Z - at.Z).Magnitude
		local reach = under and 1 or math.clamp((away - 7) / (4.4 * k), 0.25, 1)
		table.insert(knots, top + toHero * 2.4 * reach * k + UP * 1.0 * k)
		table.insert(knots, top + toHero * 4.4 * reach * k + UP * (1.2 - 1.8 * reach) * k)
		local roarKnot = #knots
		table.insert(knots, top + toHero * 3.6 * reach * k + UP * 2.9 * k)
		table.insert(knots, top + toHero * 0.9 * k + UP * 2.6 * k)
		table.insert(knots, top - UP * 2.5 * k)
		for i = 1, 5 do
			table.insert(knots, V(axis.X, at.Y + H * (1 - i / 5) * 0.8, axis.Z))
		end
		table.insert(knots, axis - UP * 20)
		table.insert(knots, axis - UP * 80)
		local where, _ = track(knots)
		-- длина пути до рёва и до земли
		local sRoar, sLand = 0, 0
		do
			local best = math.huge
			for s = 0, 400, STEP do
				local p = where(s)
				local d = (p - knots[roarKnot]).Magnitude
				if d < best and sLand == 0 then
					best, sRoar = d, s
				end
				if s > sRoar + 8 * k and best < 1 and p.Y <= at.Y + 1 then
					sLand = s
					break
				end
			end
		end
		local START = 0.12
		local function along(t)
			if t < roar then
				local u = math.clamp((t - START) / (roar - START), 0, 1)
				-- порывы: рванул, придержал, снова рванул
				return sRoar * (1 - (1 - u) ^ 1.7 + 0.022 * math.sin(u * TAU * 2.5) * (1 - u))
			elseif t < roar + 0.3 then
				return sRoar + 0.4 * k * (t - roar) / 0.3 -- завис и ревёт
			end
			local u = (t - roar - 0.3) / (bite - roar - 0.3)
			local s0 = sRoar + 0.4 * k
			if u < 1 then
				return s0 + (sLand - s0) * u ^ 2.1
			end
			return sLand + (t - bite) * (n * gap + 14 * k) / 0.42
		end
		local head = Creature.new(kind, { head = true, jaw = true, whiskL = true, whiskR = true })
		local tail = Creature.new(kind, { tail = true })
		local legs, body = {}, {}
		for i = 1, n do
			body[i] = Creature.new(kind, { torso = true })
		end
		for i, on in LOW and { math.floor(n * 0.2) } or { math.floor(n * 0.17), math.floor(n * 0.52) } do
			legs[i] = { at = on, c = Creature.new(kind, { armL = true, armR = true }) }
		end
		local J, upWas, seen = {}, UP, false
		local function kill()
			Creature.drop(head)
			Creature.drop(tail)
			for _, o in body do
				Creature.drop(o)
			end
			for _, o in legs do
				Creature.drop(o.c)
			end
		end
		local gone = false
		-- ПОТОК, на котором летит дракон: ленты обгоняют его по тому же витку и уходят вверх
		if not under then
			Fx.Wind.stream({
				at = V(at.X, at.Y + H * 0.5, at.Z), unit = math.max(H, R) * 1.6, n = 46, life = roar + 0.45, fly = 0.62, long = 0.34, wide = 0.42 * size, color = PALE, tr = 0.2, loop = true, live = function()
					return not gone and not (rig and rig.dead)
				end,
				path = function(u, b)
					local q = a0 + WINDWAY * (u * 1.05 + 0.15 * b.q) * LOOPS * TAU + b.z * 0.5
					local r = R * (1.12 + 0.34 * b.q + 0.5 * u ^ 3)
					local y = math.clamp(u ^ 0.92 + 0.12 * b.z, 0, 1.2)
					local sway = gale and gale.lean(math.min(1, y)) or Vector3.zero
					return V(at.X + math.cos(q) * r, low + 0.4 + y * (H + 2 * k), at.Z + math.sin(q) * r) + sway
				end,
			})
		end
		Forms.act(bite + 0.62, {}, function(t, _, dt)
			if gone then
				return true
			end
			if rig and rig.dead and t < bite or t > bite + 0.55 then
				gone = true
				kill()
				return true
			end
			local s = along(t)
			local drop = V(0, low - at.Y, 0) * ss(roar, bite, t)
			-- ПО ВЕТРУ: кольца тела несёт вокруг смерча, он качается, и дракон качается с ним. По телу бежит волна, к хвосту сильнее.
			-- Голова на рёве и падение вниз идут точно по пути
			local carry = WINDWAY * (under and 0.7 or 1.5) * (t - roar)
			local function ride(si, f)
				local q, d = where(si)
				local free = 1 - ss(sRoar - (t < roar and 2 or 9) * k, sRoar + (t < roar and 3 or 1) * k, si)
				local x = d:Cross(UP)
				x = x.Magnitude > 0.05 and x.Unit or side
				local swim = (0.25 + 1.1 * f) * k * ss(0, 2, si) * (0.35 + 0.65 * free)
				q += x * (swim * math.sin(si * 0.3 / size - t * 9)) + UP * (0.6 * swim * math.sin(si * 0.21 / size - t * 6.5 + 1.2))
				if free > 0 then
					local w = carry * free
					local ox, oz = q.X - at.X, q.Z - at.Z
					local cw, sw = math.cos(w), math.sin(w)
					local lean = gale and gale.lean(math.clamp((q.Y - at.Y) / HS, 0, 1)) * free or Vector3.zero
					q = V(at.X + ox * cw - oz * sw, q.Y, at.Z + ox * sw + oz * cw) + lean
				end
				return q + drop
			end
			local spine = { [0] = ride(s, 0) }
			for i = 1, n + 1 do
				spine[i] = ride(s - 0.5 * k - (i - 0.4) * gap, i / (n + 1))
			end
			local p = spine[0]
			local dir = (ride(s + 0.6 * k, 0) - p)
			dir = dir.Magnitude > 1e-3 and dir.Unit or UP
			-- рёв: шея выгнулась, морда смотрит на героя
			local roaring = ss(roar - 0.14, roar, t) * (1 - ss(roar + 0.24, roar + 0.38, t))
			local face = kit.look(p, dir)
			local out = V(p.X - at.X, 0, p.Z - at.Z)
			local want = t < roar and (out.Magnitude > 0.2 and out.Unit * 0.9 + UP * 0.7 or UP) or UP * 0.6 - toHero * (t > roar + 0.35 and 1 or 0)
			upWas = upWas:Lerp(want, math.min(1, dt * 9))
			local function frame(pos, d, u)
				local x = d:Cross(u)
				if x.Magnitude < 0.05 then
					x = d:Cross(math.abs(d.Y) > 0.9 and Vector3.xAxis or UP)
				end
				x = x.Unit
				return CFrame.fromMatrix(pos, x, x:Cross(d).Unit, -d), x:Cross(d).Unit
			end
			local u
			face, u = frame(p, dir, upWas)
			if roaring > 0 then
				local aim = ((eye + UP * 4 - p).Unit + toHero * 0.5).Unit
				face = face:Lerp(CFrame.lookAt(p, p + aim), roaring) * ANG(0.12 * math.sin(t * 46) * roaring, 0.1 * math.sin(t * 39) * roaring, 0.06 * math.sin(t * 33) * roaring)
			end
			local jaw = 0.2 + 0.1 * math.sin(t * 9) + 0.75 * roaring + 0.8 * ss(roar + 0.35, bite - 0.06, t) * (1 - ss(bite - 0.03, bite, t))
			local hk = k * (1.12 + 0.14 * roaring)
			local buried = t > bite -- всё, что ниже земли, прячем
			local function show(cf)
				return not (buried and cf.Position.Y < low - 1.2 * k) and cf.Position.Y > low - 5 * k
			end
			if show(face) then
				J.head = face
				J.jaw = face * CF(0, -0.36 * hk, -0.1 * hk) * ANG(-jaw, 0, 0)
				J.whiskL = not solid and HIDE or face * CF( -- без сеток усы вышли бы двумя досками
					-0.42 * hk, 0.24 * hk, -2.6 * hk) * ANG(0.3 * math.sin(t * 9), -0.3 - 0.45 * math.sin(t * 7), 0.2 * math.sin(t * 11))
				J.whiskR = not solid and HIDE or face * CF(0.42 * hk, 0.24 * hk, -2.6 * hk) * ANG(0.3 * math.sin(t * 9 + 1), 0.3 + 0.45 * math.sin(t * 7 + 1), 0.2 * math.sin(t * 11 + 1))
				Creature.pose(head, J, function()
					return V(hk, hk, hk)
				end, 0)
			else
				Creature.pose(head, { head = HIDE, jaw = HIDE, whiskL = HIDE, whiskR = HIDE }, function()
					return Vector3.zero
				end, 1)
			end
			-- ТЕЛО: каждое звено там, где голова была раньше. По нему бежит волна, как у змеи
			for i = 1, n + 1 do
				local si = s - 0.5 * k - (i - 0.4) * gap
				-- звено смотрит от следующего к предыдущему: изгиб гладкий, щелей нет
				local q, d = spine[i], spine[i - 1] - (spine[i + 1] or ride(si - gap, 1))
				local pull = math.clamp(d.Magnitude / (2 * gap), 0.75, 1.35)
				d = d.Magnitude > 1e-3 and d.Unit or UP
				local cf
				cf, u = frame(q, d, u)
				local f = i / (n + 1)
				local fat = k * (0.8 + 0.34 * ss(0, 0.2, f) - 0.6 * ss(0.4, 1, f))
				-- тело чуть кренится в вираж
				cf *= ANG(0, 0, 0.22 * math.sin(si * 0.3 / size - t * 9 + 0.8) * f)
				local ok = si > 0.2 and show(cf)
				local long = gap / 1.36 * 1.08 * pull
				if i <= n then
					Creature.pose(body[i], { torso = ok and cf or HIDE }, function()
						return ok and V(fat, fat, long) or Vector3.zero
					end, ok and 0 or 1)
					for _, o in legs do
						if o.at == i then
							local swing = 0.7 * math.sin(t * 9 + i)
							Creature.pose(o.c, { armL = ok and cf * CF(-0.55 * fat, -0.2 * fat, 0) * ANG(swing, 0, 0.25) or HIDE, armR = ok and cf * CF(0.55 * fat, -0.2 * fat, 0) * ANG(-swing, 0, -0.25) or HIDE }, function()
								return ok and V(fat, fat, fat) * 1.25 or Vector3.zero
							end, ok and 0 or 1)
						end
					end
				else
					Creature.pose(tail, { tail = ok and cf * ANG(0.25 * math.sin(t * 8 + 1), 0.6 * math.sin(t * 10), 0) or HIDE }, function()
						return ok and V(fat, fat, k) * 1.15 or Vector3.zero
					end, ok and 0 or 1)
				end
			end
			-- вышел из земли
			if not seen and p.Y > low then
				seen = true
				T.debris(p, toHero, 9, 22)
			end
		end)

		-- РЁВ: кольца воздуха из пасти
		when(roar + 0.02, function()
			if gone then
				return
			end
			local p = where(sRoar)
			local aim = (eye + UP * 4 - p).Unit
			for i = 1, LOW and 2 or 4 do
				Light.ripple(CFrame.lookAt(p + aim * (1.2 + 0.3 * i) * k, p + aim * 40) * ANG(PI / 2, 0, 0), 1, (2 + 1.05 * i) * k, 0.3, i % 2 == 0 and GREEN or PALE, 0.34, { bright = 1.5, wait = (i - 1) * 0.05 })
			end
			Forms.glint(p + aim * 2 * k, 5 * k, PALE, 0.2)
			kit.light(p + aim * 5, GREEN, 40, 5, 0.45)
			Fx.addShake(0.45, at)
			Fx.heroSound(heroId, "g3", p)
			if focus then
				Cine.punch(-4)
			end
		end)

		-----------------------------------------------------------------------
		-- УКУС: дракон вошёл в землю
		when(bite, function()
			if rig and rig.dead then
				return
			end
			local g = kit.ground(V(axis.X, low + 4, axis.Z), 24) or V(axis.X, low, axis.Z)
			local p = g + UP * 1.5
			-- челюсти из света смыкаются над местом укуса
			Light.flare(p + UP * 2, 15 * size, WHITE, 0.22, { long = 1.8 })
			Light.ripple(CF(g + UP * 0.8), 2, R * 1.5, 1.3, WHITE, 0.42, { bright = 1.8 })
			Light.ripple(CF(g + UP * 0.6), 1, R * 1.15, 1.8, GREEN, 0.5, { bright = 1.4, wait = 0.05 })
			kit.light(p + UP * 3, GREEN, 60, 8, 0.6)
			-- столб: три мазка до неба на месте, куда он вошёл
			for i = -1, 1 do
				local dir = (UP + side * 0.16 * i).Unit
				local tallness = (i == 0 and 2.3 or 1.6) * R
				T.brush(g + side * i * R * 0.24 + dir * tallness * 0.46, dir, toHero, tallness * 0.5, (i == 0 and 2.6 or 1.8) * size, { color = i == 0 and PALE or GREEN, dark = INK, life = 0.6, draw = 0.06, v = i < 0 and 2 or 1, wait = 0.02 * math.abs(i) })
			end
			-- землю рвёт вверх и закручивает по ветру. Круглых клубов нет
			local dirt = kit.stuff(g)
			local torn = Fx.Wind.blast({ at = g, r = R * (under and 1 or 1.25), high = under and 0.8 or 1.55, soil = dirt:Lerp(INK, 0.5), pale = dirt:Lerp(PALE, 0.45), swirl = WINDWAY * 0.22, away = toHero, life = 1.4 })
			for i = 1, torn and (LOW and 0 or 4) or LOW and 5 or 11 do
				local q = i / (torn and 4 or LOW and 5 or 11) * TAU + rng:NextNumber(-0.15, 0.15)
				local o = V(math.cos(q), 0, math.sin(q))
				-- со стороны героя ниже, чтобы его не закрыть
				local tallness = (o:Dot(toHero) > 0.3 and 0.55 or 1) * rng:NextNumber(0.9, 1.35) * R
				local dir = (UP + o * 0.8).Unit
				T.brush(g + o * R * 0.45 + dir * tallness * 0.5, dir, toHero, tallness * 0.62, 1.5 * size, { color = i % 3 == 0 and WHITE or i % 3 == 1 and GREEN or PALE, dark = INK, life = 0.4 + 0.1 * (i % 2), draw = 0.05, small = true })
			end
			for i = 1, LOW and 3 or 8 do
				local q = i * 2.4
				local o = V(math.cos(q), 0, math.sin(q))
				if under and o:Dot(toHero) > 0 then
					o = -o -- пыль только за героем
				end
				Forms.puff(g + o * R * 0.6 + UP, (o + V(-o.Z, 0, o.X) * WINDWAY * -0.7) * rng:NextNumber(12, 24) + UP * 7, rng:NextNumber(2.6, 4.4) * size, i % 3 == 0 and ASH or SOOT, { life = rng:NextNumber(0.6, 0.95), tr = 0.12, up = 3 })
			end
			T.spray(p, toHero, side, 26, 70, { WHITE, GREEN, PALE }, { push = UP * 0.5, long = 1.2 })
			T.debris(p, -toHero, 26, 36)
			Forms.cracks(g, 10, R * 1.1, 1.8, INK, GREEN)
			Fx.addShake(0.8, at)
			Fx.heroSound(heroId, "k3", at)
			T.stop(focus, 0.1, 10)
		end)
	end

	return { wind = wind, burst = burst }
end
