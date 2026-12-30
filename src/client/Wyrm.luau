-- WYRMSPIRE (R у Tazo). Ступени: глыбы отрывает от земли и темнеет; взмах, и от земли до туч встаёт смерч, над ним крутится воронка туч, бьют зелёные молнии;
-- из земли выходит чёрный дракон и ровно, без остановок, летит вокруг смерча по широкому кругу: между ними воздух. Ревёт на лету, заходит сверху внутрь смерча и растворяется,
-- смерч наливается его светом и сам бьёт в землю. Земля встаёт кратером, тучи рвёт в стороны и в дыру светит солнце. Камера на это время отъезжает (Cine.pull), крутит её игрок.
-- Дракон: модель WyrmMesh (assets/models/wyrm). Тело это много одинаковых звеньев torso на пути головы, поэтому изгибается как угодно.
-- Смерч: живой (Wind.twister), стенки и ленты двигаются по точкам. Дракон летит по ветру, в ту же сторону. Плавность меряет tests/drake.luau.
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
	local Havoc = T.Havoc
	local WHITE, INK, SOOT = hex("FFFFFF"), hex("07100C"), hex("22332B")
	local GREEN, PALE, ASH = hex("3FD02C"), hex("C9F7CF"), hex("A9C4B4")
	local MIST = hex("8FD8BC") -- смерч тёмный, а дракон на нём светится
	local FAR, TILT = 15, 17 -- на сколько отъезжает камера и на сколько градусов поднимает взгляд
	local kind = Creature.load("WyrmMesh")
	local WINDWAY = -1 -- куда крутит ветер: угол убывает. Смерч, глыбы, пыль и дракон идут в одну сторону

	---------------------------------------------------------------------------
	-- ЗАМАХ: клинки у земли собирают ветер вокруг героя, потом он уходит вверх спиралью
	local function wind(c)
		local rig, w = c.rig, c.windT
		local function live()
			return not rig.dead and rig.dancing == c.dance
		end
		local last = w + Shapes.WyrmBite
		local down = c.d.Y < -0.7
		if c.focus then
			Cine.night(down and 0.84 or 0.9, last + 0.8, hex("02140F"), 1.2)
		end
		T.away(c, down and 11 or FAR, last + 0.75, down and 0 or TILT)
		-- земля вокруг него рвётся вверх, глыбы ходят по кругу, на взмахе их уносит к цели
		Havoc.lift(c.stand.Position, 4.5, 13, 9, { till = w + 0.04, from = w * 0.1, high = 8, size = 2, live = live, tint = hex("3E6A58"), orbit = 3.4, go = function(_, out)
			return flat(c.d) * rng:NextNumber(24, 46) + V(out.Z, 0, -out.X) * 16 + UP * rng:NextNumber(14, 34)
		end })
		-- живой свет едет с ним: ночью героя видно всё время
		if Fx.Swell then
			Fx.Swell.lamp(last + 0.8, 24, hex("F2FFE8"), function(t)
				local p = not rig.dead and T.heart(rig)
				local cam = workspace.CurrentCamera
				if not p or not cam then
					return nil
				end
				return p + (cam.CFrame.Position - p).Unit * 5 + UP * 2.5, 2.4 * ss(0, w * 0.6, t) * (1 - ss(last + 0.5, last + 0.8, t))
			end)
		end
		when(w * 0.45, function()
			local g = live() and kit.ground(c.stand.Position, 12)
			if g then
				Forms.cracks(g, 7, 9, 1.1, INK, GREEN)
				Light.ripple(CF(g + UP * 0.4), 12, 1, 0.5, GREEN, w * 0.45, { bright = 1.4 })
			end
		end)
		when(w, function()
			if live() then
				-- взмах: от клинков по земле уходит разлом к цели
				local g = kit.ground(c.stand.Position, 12)
				if g and not down then
					Havoc.gash(g + flat(c.d) * 3, c.d, 16, 2.2, { glow = GREEN, fly = 0.1, life = 2, tall = 3 })
				end
				Havoc.dust(c.stand.Position, 2, 13, 5, { size = 2.8, life = 0.6, tint = PALE })
			end
		end)
		local list = { hold(Forms.take("gyre1", PALE, NEON, 0)), hold(Forms.take("gyre2", WHITE, NEON, 0)), hold(Forms.take("gyre1", SOOT, SMOOTH, 0)), not LOW and hold(Forms.take("gyre2", GREEN, NEON, 0)) or nil }
		-- ветер стягивается к герою с земли, обвивает его и уходит вверх
		local wind = Fx.Wind.stream({
			at = function()
				return T.heart(rig) or c.stand.Position
			end, unit = 16 * rig.scale, n = 44, life = w + 0.34, fly = 0.42, long = 0.5, wide = 0.27 * rig.scale, color = PALE, tr = 0.15, loop = true, live = live,
			path = function(u, b)
				local mid = T.heart(rig) or c.stand.Position
				local r = (2 + (9 + 4 * b.q) * (1 - u) ^ 1.8) * rig.scale
				local q = b.a + WINDWAY * (1.2 + 4.6 * u ^ 1.2)
				return mid + V(math.cos(q) * r, (-2.7 + 0.5 * b.q + (8 + 4 * b.z) * u ^ 2.4) * rig.scale, math.sin(q) * r)
			end,
		})
		if wind then -- тонкие ровные дуги больше не нужны
			for _, h in ipairs(list) do
				Forms.give(h)
			end
			table.clear(list)
		end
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
			local lift = -2.6 + 5.2 * ss(w * 0.66, w + 0.1, t) + 14 * out
			for i, h in ipairs(list) do
				local r = (5.4 + 0.9 * i) * rig.scale * grow * (1 + 0.8 * out)
				Forms.put(h, CF(mid + UP * (lift + (i - 2) * 0.5) * rig.scale) * ANG(0.12 * math.sin(i * 2), a * (i % 2 == 0 and 1.15 or 1) + i * 1.7, 0) * CFrame.Angles(0, 0, 0.1 * i), V(-r, r * 1.5 * (1 - out) + 0.02, r))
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
		local sky = kit.room(at + UP * 2, 40 * size)
		local H = math.clamp(sky, 9, 21 * size)
		local k = 2.4 * size * math.clamp(H / (19 * size), 0.42, 1) -- размер дракона: в низком тоннеле меньше
		if cam and focus then
			-- дракон ревёт наверху: держим голову в кадре. top: докуда видно на этом расстоянии
			local cf = cam.CFrame
			if T.mine(c) then
				cf = Cine.view(under and 11 or FAR, under and 0 or TILT) -- камера ещё едет: считаем оттуда, где она остановится
			end
			local look = cf.LookVector
			local far = V(at.X - cf.Position.X, 0, at.Z - cf.Position.Z).Magnitude
			local top = cf.Position.Y + far * math.tan(math.asin(math.clamp(look.Y, -1, 1)) + math.rad(33))
			H = math.clamp(top - at.Y - 4.6 * k, 7.5, H)
			if under then
				H = math.min(H, math.clamp((cf.Position.Y - at.Y) * 0.4, 4.5, 10))
				k *= 0.5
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
			Cine.hold(6, bite + 0.25)
		end

		-----------------------------------------------------------------------
		-- СМЕРЧ
		local tiers = under and 3 or LOW and 4 or 6
		-- герой в середине: вихрь низкий и широкий, чаша по пояс. Высокая стена закрывала его, как шина
		local HS = under and 3.4 * size or math.min(H * 2.3, math.max(9, sky), 36 * size) -- смерч выше дракона: морда спереди, на его фоне
		local tall = HS / tiers
		local walls = {}
		local function wide(y) -- радиус смерча на высоте y (доля)
			return under and R * (0.62 + 0.42 * y) or R * (0.36 + 0.16 * y + 0.95 * y * y)
		end
		local breath = 1 -- встал и дышит
		local tIn = bite -- когда голова дракона входит в смерч
		-- смерч проглотил дракона: раздался, потом сжался перед ударом
		local function gulp(t)
			return 1 + (under and 0.06 or 0.16) * ss(tIn, bite - 0.22, t) - (under and 0.06 or 0.46) * ss(bite - 0.2, bite, t)
		end
		-- живой смерч; nil: рисуем ярусами
		local gale = Fx.Wind.twister({
			dir = WINDWAY, bend = R * (under and 0.06 or 0.6), body = SOOT:Lerp(MIST, 0.44), band = MIST, tr = 0.05, seed = rng:NextNumber(0, 20),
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
			local dim = 0.12 + 0.3 * (i / tiers) -- смерч темнее дракона и светлеет к тучам
			walls[i] = { body = hold(Forms.take("spireout" .. v, SOOT:Lerp(MIST, dim), SMOOTH, 0)), edge = hold(Forms.take("spireoutedge" .. v, i % 2 == 0 and PALE or hex("63E88F"), NEON, 0)) }
			if i > tiers - 2 then
				walls[i].back = hold(Forms.take("spirein" .. v, SOOT:Lerp(MIST, dim * 0.62), SMOOTH, 0))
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
		-- глыбы с домик ходят по кругу внутри ветра и медленно поднимаются
		local orbit = {}
		for i = 1, (under or Havoc.poor()) and 0 or LOW and 4 or 8 do
			local color, mat = kit.stuff(at)
			local h = hold(Forms.take("cobble" .. i % 3 + 1, color:Lerp(SOOT, rng:NextNumber(0.1, 0.4)), mat, 0))
			table.insert(list, h)
			orbit[i] = { h = h, y = i / (LOW and 4 or 8), a = i * 2.4, w = rng:NextNumber(3.2, 5), s = rng:NextNumber(1.1, 3.3) * size, axis = rng:NextUnitVector(), far = rng:NextNumber(1.25, 1.7) }
		end
		if gale then
			table.insert(list, gale)
		end
		local spin, rocks, soot, bolt = 0, 0, 0, 0
		-- ТУЧИ: воронка над смерчем, на укусе её рвёт в стороны
		local cloudy = not under and Havoc.vault(at - toHero * R * 1.2, R * 4.4, math.min(sky, HS * 0.96), { life = bite + 1.1, open = bite + 0.02, live = function()
			return not (rig and rig.dead)
		end, dark = hex("06130F"), mid = hex("2C6A52"), lit = GREEN, spin = 1.1 * WINDWAY, size = R * 2.5 })
		Forms.act(bite + 0.34, list, function(t, _, dt)
			if rig and rig.dead and t < bite then
				return true
			end
			sag(t)
			low += (floorY - low) * math.min(1, dt * 9)
			local grow, out = Forms.over(ss(0, 0.3, t)), ss(bite - 0.02, bite + 0.26, t)
			spin += dt
			local squeeze = gulp(t) + (under and 0.25 or 1.15) * out -- герой внутри: стена не раздаётся на камеру, а оседает
			if gale then
				breath = grow
				gale.step(dt, V(at.X, low, at.Z), HS * (0.25 + 0.75 * ss(0, 0.34, t)), gulp(t), out)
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
			for i, o in orbit do
				local y = (o.y + t * 0.16) % 1
				local r = wide(y) * o.far * grow * squeeze + 9 * out
				local q = o.a + WINDWAY * spin * o.w
				local s0 = o.s * grow * ss(0, 0.08, y) * (1 - ss(0.92, 1, y)) * (1 - out)
				local sway = gale and gale.lean(y) or Vector3.zero
				Forms.put(o.h, CF(at.X + math.cos(q) * r + sway.X, low + 1 + y * HS * 0.9, at.Z + math.sin(q) * r + sway.Z) * CFrame.fromAxisAngle(o.axis, t * 3 + i), V(s0, s0, s0) + Vector3.one * 0.004)
			end
			if t > bite then
				return
			end
			-- молнии из туч: по смерчу и в землю вокруг
			bolt += dt
			if cloudy and t > 0.25 and bolt > (LOW and 0.42 or 0.21) then
				bolt = 0
				local q = rng:NextNumber(0, TAU)
				local o = V(math.cos(q), 0, math.sin(q))
				if o:Dot(toHero) > 0.4 then
					o = -o
				end
				local from = at + o * R * rng:NextNumber(1.6, 3) + UP * (HS * 0.95)
				local hit = kit.ground(V(at.X, low + 5, at.Z) + o * R * rng:NextNumber(1.3, 2.6), 26)
				if hit then
					Forms.bolt(from, hit, { w = 3.4 * size, color = GREEN, life = 0.2 })
					Light.flare(hit + UP, 6 * size, PALE, 0.16)
					kit.light(hit + UP * 3, GREEN, 40, 4, 0.2)
					T.debris(hit, o, 3, 18)
				end
			end
			-- камни и пыль засасывает по кругу вверх
			rocks += dt
			while rocks > (LOW and 0.12 or 0.06) do
				rocks -= LOW and 0.12 or 0.06
				local q = rng:NextNumber(0, TAU)
				local o = V(math.cos(q), 0, math.sin(q))
				local from = V(at.X, low + 0.4, at.Z) + o * R * rng:NextNumber(0.5, 0.95)
				local color, mat = kit.stuff(from)
				local near = under and o:Dot(toHero) > 0.2 -- между героем и камерой: только мелочь и низко
				Forms.fling("cobble" .. rng:NextInteger(1, 3), from, V(o.Z, 0, -o.X) * rng:NextNumber(13, 22) - o * 8 + UP * rng:NextNumber(24, 48) * (near and 0.35 or 1), rng:NextNumber(0.5, 1.7) * (near and 0.4 or 1), color:Lerp(WHITE, 0.06), { mat = mat, g = 12, life = rng:NextNumber(0.6, 1) })
			end
			soot += dt
			if soot > (LOW and 0.2 or 0.12) then
				soot = 0
				local q = rng:NextNumber(0, TAU)
				local o = V(math.cos(q), 0, math.sin(q))
				Forms.puff(V(at.X, low + 0.6, at.Z) + o * R * 0.95, V(o.Z, 0.15, -o.X) * 14 + o * 3, rng:NextNumber(3.4, 6) * (o:Dot(toHero) > 0.4 and 0.5 or 1), rng:NextNumber() < 0.5 and SOOT:Lerp(ASH, 0.3) or ASH, { life = 0.6, tr = 0.12, up = 3 })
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
				T.brush(V(at.X, y, at.Z) + toHero * R * (under and -0.85 or 1.05), along, toHero, R * (under and 0.95 or 1.6), (under and 0.8 or 1.35) * size, { color = k % 3 == 0 and GREEN or PALE, dark = SOOT, life = 0.24, draw = 0.06, small = true })
				if k == 1 then -- на остальных тряски нет: от неё дёргался и дракон
					Fx.addShake(0.35, at)
				end
				if k == 1 then
					Fx.heroSound(heroId, "h3", at)
					T.debris(at, -toHero, 10, 32, under and 1 or 1.6)
					Light.ripple(CF(at + UP * 0.6), 1, R * (under and 1.1 or 2), 1.1, PALE, 0.45, { bright = 1.4 })
					if not under then
						Havoc.ring(at, R * 0.95, 14, { tall = 5 * size, life = bite, lean = 0.7 })
						Havoc.dust(at, R * 0.5, R * 2.6, 7, { size = 4.4 * size, life = 0.8, tint = PALE })
						Havoc.wave(at, 4, 3.4 * size, 50, rig)
					end
					kit.light(at + UP * 3, GREEN, 34, 3, 0.5)
				end
			end)
		end

		-----------------------------------------------------------------------
		-- ДРАКОН
		local solid = Forms.solid("spireout1") -- есть ли настоящие сетки
		local gap, n = 1.36 * k, solid and (LOW and 11 or 19) or (LOW and 6 or 13)
		if LOW or not solid then
			gap *= solid and 1.45 or 1.6
		end
		-- КРУГ ШИРОКИЙ: по бокам и сзади шире всего, со стороны героя уже, чтобы не задеть его самого. В узкой яме круг прижимается к смерчу
		local away = V(eye.X - at.X, 0, eye.Z - at.Z).Magnitude
		local wideR = R * (under and 1.2 or 2.5)
		if not under then
			local open = 0
			for i = 1, 6 do
				local q = i / 6 * TAU
				local g = kit.ground(V(at.X + math.cos(q) * wideR, at.Y + H * 0.8, at.Z + math.sin(q) * wideR), H + 6)
				open += g and g.Y < at.Y + 4 * size and 1 / 6 or 0
			end
			wideR = R * 1.3 + (wideR - R * 1.3) * open
		end
		local nearR = under and wideR or math.clamp(away - 1.6 * k, math.min(wideR * 0.85, R * 1.35), wideR * 0.85)
		local a0 = math.atan2(-toHero.Z, -toHero.X) -- начало за смерчем
		local TURNS, PEAK = 1.42, H + (under and 1.2 or 2.4) * k -- сколько кругов до входа, выше чего не летит
		-- место на пути, u от 0 (под землёй) до 1 (внутри, у самого низа). Всё одной гладкой формулой: нигде не ломается и не встаёт
		local IN = 0.74 -- с этой доли круг сходится к середине
		local function orbit(u, more)
			local q = a0 + WINDWAY * TAU * TURNS * u / 0.86
			local o = V(math.cos(q), 0, math.sin(q))
			local front = math.max(0, o:Dot(toHero))
			local r = (wideR + (nearR - wideR) * front * front) * (more or 1)
			local shut = ss(IN, 0.97, u)
			local y = -4.5 * k + (PEAK + 4.5 * k) * ss(-0.1, 0.72, u) - PEAK * 0.85 * ss(0.76, 1.04, u)
			-- первый виток перед героем проходит выше его головы
			y += (under and 0 or 3.2) * k * front * ss(0.1, 0.3, u) * (1 - ss(0.45, 0.7, u))
			return at:Lerp(axis, shut) + o * r * (1 - shut) + UP * y
		end
		local knots = {}
		for i = 0, 72 do
			knots[i + 1] = orbit(i / 72)
		end
		local where, whole = track(knots)
		-- sIn: на каком стаде пути голова проходит стенку смерча
		local sIn = whole
		for s = whole * 0.5, whole, STEP do
			local p = where(s)
			local y = math.clamp((p.Y - at.Y) / HS, 0, 1)
			if V(p.X - axis.X, 0, p.Z - axis.Z).Magnitude < (under and R * 0.4 or wide(y) * 0.9) then
				sIn = s
				break
			end
		end
		-- СКОРОСТЬ ОДНА на весь полёт: к удару хвост уже внутри
		local START, LONG, MELT = 0.02, 0.5 * k + (n + 1) * gap, 2.6 * k -- MELT: на скольких стадах тает звено
		local speed = (sIn + LONG + MELT) / (bite - 0.03 - START)
		tIn = START + sIn / speed
		local function along(t)
			return (t - START) * speed
		end
		-- зарево за мордой: чёрный дракон на нём виден целиком
		local aura = { Light.board("glow", { bright = 1.5 }), not LOW and Light.board("glow", { bright = 1.2 }) or nil }
		local head = Creature.new(kind, { head = true, jaw = true, whiskL = true, whiskR = true })
		local tail = Creature.new(kind, { tail = true })
		local legs, body = {}, {}
		for i = 1, n do
			body[i] = Creature.new(kind, { torso = true })
		end
		for i, on in LOW and { math.floor(n * 0.2) } or { math.floor(n * 0.17), math.floor(n * 0.52) } do
			legs[i] = { at = on, c = Creature.new(kind, { armL = true, armR = true }) }
		end
		-- лампа у морды: чешуя ночью не чёрная, свет едет вместе с головой, пока она не ушла в смерч
		local headAt
		if Fx.Swell then
			Fx.Swell.lamp(tIn + 0.1, 46, hex("C8FFD8"), function(t)
				return headAt and headAt + toHero * 2.6 * k + UP * 0.4 * k or at, 4 * ss(START, 0.5, t) * (1 - ss(tIn - 0.05, tIn + 0.1, t))
			end)
		end
		local J, ups, seen = {}, {}, false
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
		-- ПОТОК, на котором летит дракон: ленты обгоняют его по тому же кругу
		if not under then
			Fx.Wind.stream({
				at = V(at.X, at.Y + H * 0.5, at.Z), unit = math.max(H, wideR) * 1.7, n = 50, life = tIn + 0.1, fly = 0.7, long = 0.34, wide = 0.55 * size, color = MIST, tr = 0.25, loop = true, live = function()
					return not gone and not (rig and rig.dead)
				end,
				path = function(u, b)
					local p = orbit(0.12 + 0.66 * u + 0.1 * b.q, 1.04 + 0.16 * b.q)
					return V(p.X, math.max(low + 0.5, p.Y + 2.4 * k * b.z), p.Z)
				end,
			})
		end
		-- СВЕТ ВНУТРИ СМЕРЧА: дракон растворился, его сила спускается по смерчу и бьёт в землю
		local core = { Light.board("glow", { bright = 1.6 }), not LOW and Light.board("glow", { bright = 1.4 }) or nil }
		Forms.act(bite + 0.05, core, function(t)
			if gone and t < bite then
				return true
			end
			local on, fall = ss(tIn, bite - 0.25, t), ss(bite - 0.34, bite, t) ^ 1.6
			local y = (PEAK * 0.8) * (1 - fall) + 2 * fall
			local r = (under and 0.7 or 1) * R
			Light.show(core[1], V(axis.X, low + y, axis.Z) + toHero * r * 0.7, r * (1.4 + 1.8 * on), GREEN, 1 - 0.75 * on, PI / 2, 1.5)
			if core[2] then
				Light.show(core[2], V(axis.X, low + y, axis.Z) + toHero * r * 0.75, r * (0.5 + 0.9 * on), PALE, 1 - 0.8 * on * on, PI / 2, 1.8)
			end
		end)
		Forms.act(bite + 0.1, aura, function(t, _, dt)
			if gone then
				return true
			end
			if rig and rig.dead and t < bite or t > bite + 0.04 then
				gone = true
				kill()
				return true
			end
			local s = along(t)
			-- по телу бежит спокойная волна, к хвосту сильнее. У входа в смерч тело идёт точно по пути и качается вместе со смерчем
			local function ride(si, f)
				local q, d = where(si)
				local free = 1 - ss(sIn - 9 * k, sIn - 1 * k, si)
				local x = d:Cross(UP)
				x = x.Magnitude > 0.05 and x.Unit or side
				local swim = (0.12 + 0.55 * f) * k * free * ss(0, 6 * k, si)
				q += x * (swim * math.sin(si * 0.4 / k - t * 3)) + UP * (0.7 * swim * math.sin(si * 0.29 / k - t * 2.2 + 1.2))
				return gale and q + gale.lean(math.clamp((q.Y - at.Y) / HS, 0, 1)) * (1 - 0.7 * free) or q
			end
			local spine = { [0] = ride(s, 0) }
			for i = 1, n + 1 do
				spine[i] = ride(s - 0.5 * k - (i - 0.4) * gap, i / (n + 1))
			end
			local p = spine[0]
			headAt = p
			local dir = (ride(s + 0.6 * k, 0) - p)
			dir = dir.Magnitude > 1e-3 and dir.Unit or UP
			-- рёв на лету: пасть раскрылась, морда повернулась к герою, а скорость та же
			local roaring = ss(roar - 0.24, roar + 0.02, t) * (1 - ss(roar + 0.16, roar + 0.42, t))
			local face = kit.look(p, dir)
			local function frame(pos, d, u)
				local x = d:Cross(u)
				if x.Magnitude < 0.05 then
					x = d:Cross(math.abs(d.Y) > 0.9 and Vector3.xAxis or UP)
				end
				x = x.Unit
				return CFrame.fromMatrix(pos, x, x:Cross(d).Unit, -d), x:Cross(d).Unit
			end
			-- СПИНА наружу и вверх. Каждое звено помнит, как стояло в прошлом кадре, и доворачивает плавно: внутри смерча тело не переворачивается
			local function back(i, q, d)
				local o = V(q.X - at.X, 0, q.Z - at.Z)
				local far = ss(R * 0.2, R * 0.8, o.Magnitude)
				local want = o.Magnitude > 0.2 and o.Unit * 0.8 + UP * 0.8 or UP
				want -= d * want:Dot(d)
				local was = ups[i]
				if was and want.Magnitude > 0.2 then
					was = was:Lerp(want.Unit, math.min(1, dt * 9) * far)
				end
				local cf, u = frame(q, d, was or want)
				ups[i] = u
				return cf
			end
			face = back(0, p, dir)
			if roaring > 0 then
				local aim = ((eye + UP * 4 - p).Unit * 0.6 + dir).Unit
				face = face:Lerp((frame(p, aim, ups[0])), 0.7 * roaring)
			end
			local jaw = 0.2 + 0.1 * math.sin(t * 9) + 0.8 * roaring
			local hk = k * (1.12 + 0.14 * roaring)
			do
				local eye2 = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or eye
				local back = (p - eye2).Unit
				local on = ss(0.3, roar, t) * (1 - ss(tIn - 0.05, tIn + 0.06, t)) * (0.75 + 0.25 * roaring)
				Light.show(aura[1], p + back * 1.6 * k, (11 + 5 * roaring) * k, GREEN, 1 - 0.85 * on)
				if aura[2] then
					Light.show(aura[2], p + back * 1.4 * k, (5 + 3 * roaring) * k, PALE, 1 - 0.6 * on * roaring)
				end
			end
			-- melt: 0 снаружи, 1 растворился внутри смерча
			local function melt(si)
				return ss(sIn, sIn + MELT, si)
			end
			local function show(cf, si)
				return melt(si) < 0.98 and cf.Position.Y > low - 5 * k
			end
			local gulped = melt(s)
			hk *= 1 - 0.45 * gulped
			if show(face, s) then
				J.head = face
				J.jaw = face * CF(0, -0.36 * hk, -0.1 * hk) * ANG(-jaw, 0, 0)
				J.whiskL = not solid and HIDE or face * CF( -- без сеток усы вышли бы двумя досками
					-0.42 * hk, 0.24 * hk, -2.6 * hk) * ANG(0.3 * math.sin(t * 9), -0.3 - 0.45 * math.sin(t * 7), 0.2 * math.sin(t * 11))
				J.whiskR = not solid and HIDE or face * CF(0.42 * hk, 0.24 * hk, -2.6 * hk) * ANG(0.3 * math.sin(t * 9 + 1), 0.3 + 0.45 * math.sin(t * 7 + 1), 0.2 * math.sin(t * 11 + 1))
				Creature.pose(head, J, function()
					return V(hk, hk, hk)
				end, gulped)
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
				local cf = back(i, q, d)
				local f = i / (n + 1)
				local fat = k * (0.8 + 0.34 * ss(0, 0.2, f) - 0.6 * ss(0.4, 1, f))
				-- тело кренится в вираж
				cf *= ANG(0, 0, 0.22 * math.sin(si * 0.45 / k - t * 3 + 0.8) * f)
				local gulp1 = melt(si)
				fat *= 1 - 0.45 * gulp1
				local ok = si > 0.2 and show(cf, si)
				local long = gap / 1.36 * 1.08 * pull
				if i <= n then
					Creature.pose(body[i], { torso = ok and cf or HIDE }, function()
						return ok and V(fat, fat, long) or Vector3.zero
					end, ok and gulp1 or 1)
					for _, o in legs do
						if o.at == i then
							local swing = 0.5 * math.sin(t * 5.5 + i)
							Creature.pose(o.c, { armL = ok and cf * CF(-0.55 * fat, -0.2 * fat, 0) * ANG(swing, 0, 0.25) or HIDE, armR = ok and cf * CF(0.55 * fat, -0.2 * fat, 0) * ANG(-swing, 0, -0.25) or HIDE }, function()
								return ok and V(fat, fat, fat) * 1.25 or Vector3.zero
							end, ok and gulp1 or 1)
						end
					end
				else
					Creature.pose(tail, { tail = ok and cf * ANG(0.18 * math.sin(t * 4.5 + 1), 0.4 * math.sin(t * 5.5), 0) or HIDE }, function()
						return ok and V(fat, fat, k) * 1.15 or Vector3.zero
					end, ok and gulp1 or 1)
				end
			end
			-- вышел из земли
			if not seen and p.Y > low then
				seen = true
				T.debris(p, toHero, 14, 30, 1.8)
				if not under then
					Havoc.ring(V(p.X, low, p.Z), 1.7 * k, 9, { tall = 1.5 * k, life = 1.1 })
				end
			end
		end)

		-- РЁВ: кольца воздуха из пасти
		when(roar + 0.02, function()
			if gone then
				return
			end
			local p = where(along(roar + 0.02))
			local lookAt = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or eye + UP * 4
			local aim = (lookAt - p).Unit
			for i = 1, LOW and 2 or 3 do
				Light.ripple(CFrame.lookAt(p + aim * (0.6 + 0.3 * i) * k, p + aim * 40) * ANG(PI / 2, 0, 0), 1, (2 + 1.1 * i) * k, 0.5, i % 2 == 0 and GREEN or PALE, 0.28, { bright = 1.5, wait = (i - 1) * 0.06 })
			end
			Forms.glint(p + aim * 2 * k, 5 * k, PALE, 0.2)
			-- за мордой вспыхивает зелёная звезда, из пасти бьёт свет
			local star, maw = { hold(Forms.take("nova1", GREEN, NEON, 0)), hold(Forms.take("nova2", PALE, NEON, 0)) }, Light.board("glow", { bright = 1.6 })
			table.insert(star, maw)
			Forms.act(0.46, star, function(t, u)
				if gone then
					return true
				end
				local e = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or eye
				local mid = headAt or p
				local on = Forms.over(ss(0, 0.1, t)) * (1 - ss(0.55, 1, u))
				local back = (mid - e).Unit
				for i = 1, 2 do
					local r1 = (i == 1 and 6.4 or 4) * k * on * (1 + 0.05 * math.sin(t * 50 + i)) + 0.01
					Forms.put(star[i], CFrame.lookAt(mid + back * (1.1 - 0.3 * i) * k, e) * ANG(0, 0, (i == 1 and 0.5 or -0.8) * t + i), V(r1, r1, r1 * 0.3))
				end
				Light.show(maw, mid - back * 1.5 * k - UP * 0.6 * k, 3.4 * k * on, PALE, 0.35)
			end)
			kit.light(p + aim * 5, GREEN, 60, 7, 0.5)
			for i = 1, cloudy and (LOW and 2 or 6) or 0 do -- на рёв бьют сразу несколько молний
				local o = (side * (i % 2 * 2 - 1) * rng:NextNumber(0.6, 1) - toHero * rng:NextNumber(0.1, 1)).Unit
				local hit = kit.ground(V(at.X, low + 5, at.Z) + o * R * rng:NextNumber(1.8, 3), 26)
				if hit then
					Forms.bolt(hit + o * 6 + UP * HS * 0.95, hit, { w = 4.4 * size, color = GREEN, life = 0.26, wait = 0.03 * i })
				end
			end
			Fx.addShake(0.45, at)
			Fx.heroSound(heroId, "g3", p)
			if focus then
				Cine.punch(-4)
			end
		end)

		-----------------------------------------------------------------------
		-- УДАР: дракон растворился в смерче, и смерч бьёт в землю
		when(bite, function()
			if rig and rig.dead then
				return
			end
			local g = kit.ground(V(axis.X, low + 4, axis.Z), 24) or V(axis.X, low, axis.Z)
			local p = g + UP * 1.5
			local big = under and 1 or 2.1 -- под ногами героя всё меньше: он стоит в середине
			Light.flare(p + UP * 2, (under and 15 or 30) * size, WHITE, 0.26, { long = 1.8 })
			Light.ripple(CF(g + UP * 0.8), 2, R * 1.7 * big, 1.7, WHITE, 0.46, { bright = 1.8 })
			Light.ripple(CF(g + UP * 0.6), 1, R * 1.25 * big, 2.2, GREEN, 0.55, { bright = 1.4, wait = 0.05 })
			kit.light(p + UP * 3, GREEN, 60, 9, 0.7)
			-- столб: мазки до самых туч на месте, куда ударил смерч
			for i = -1, 1 do
				local dir = (UP + side * 0.13 * i).Unit
				local tallness = (i == 0 and 2.4 or 1.7) * R * big
				T.brush(g + side * i * R * 0.34 + dir * tallness * 0.46, dir, toHero, tallness * 0.5, (i == 0 and 3 or 2) * size * big, { color = i == 0 and PALE or GREEN, dark = INK, life = 0.72, draw = 0.06, v = i < 0 and 2 or 1, wait = 0.02 * math.abs(i) })
			end
			-- землю рвёт вверх и закручивает по ветру. Круглых клубов нет
			local dirt = kit.stuff(g)
			local torn = Fx.Wind.blast({ at = g, r = R * (under and 1 or 1.9), high = under and 0.8 or 1.5, soil = dirt:Lerp(INK, 0.4), pale = dirt:Lerp(WHITE, 0.45), swirl = WINDWAY * 0.16, away = toHero, life = under and 1.2 or 1.6 })
			-- короной вверх: тёмные и светлые мазки, наклонены наружу
			local m = torn and (LOW and 0 or 5) or LOW and 5 or 12
			for i = 1, m do
				local q = i / m * TAU + rng:NextNumber(-0.15, 0.15)
				local o = V(math.cos(q), 0, math.sin(q))
				-- со стороны героя ниже, чтобы его не закрыть
				local tallness = (o:Dot(toHero) > 0.3 and 0.5 or 1) * rng:NextNumber(0.9, 1.35) * R * big
				local dir = (UP + o * 0.85).Unit
				T.brush(g + o * R * 0.45 + dir * tallness * 0.5, dir, toHero, tallness * 0.62, 1.6 * size * big, { color = i % 3 == 0 and WHITE or i % 3 == 1 and GREEN or PALE, dark = INK, life = 0.46 + 0.1 * (i % 2), draw = 0.05, small = true })
			end
			T.spray(p, toHero, side, under and 26 or 40, under and 70 or 110, { WHITE, GREEN, PALE }, { push = UP * 0.5, long = 1.2 * big })
			T.debris(p, -toHero, under and 14 or 22, under and 36 or 52, under and 1 or 2)
			Forms.cracks(g, 10, R * 1.3, 2.2, INK, GREEN)
			if under then
				Havoc.ring(g, R * 0.75, 9, { tall = 3, life = 1.4 })
				Havoc.dust(g, R * 0.6, R * 1.6, 8, { size = 3.4 * size, life = 0.9, tint = PALE })
			else
				-- КРАТЕР: два кольца плит, разломы лучами, вал пыли, земля идёт волной
				Havoc.ring(g, R * 0.85, 14, { tall = 8 * size, life = 2, lean = 0.6 })
				Havoc.ring(g, R * 1.45, 18, { tall = 5.4 * size, life = 1.7, lean = 0.9, wait = 0.07 })
				local rays = LOW and 4 or 7
				local turn = rng:NextNumber(0, 1)
				for i = 1, rays do
					local q = (i + turn) / rays * TAU
					local o = V(math.cos(q), 0, math.sin(q))
					Havoc.gash(g + o * R * 0.5, o, R * (o:Dot(toHero) > 0.5 and 1.1 or 2.3), 2.8 * size, { glow = GREEN, fly = 0.16, life = 2.2, tall = i % 2 == 0 and 3.6 * size or 0 })
				end
				Havoc.dust(g, R * 0.5, R * 4.4, 13, { size = 7 * size, life = 1.1, tint = PALE, up = 3, bare = torn })
				Havoc.wave(g, 6, 6.2 * size, 70, rig)
				-- ветер дракона выходит обратно: кольца разрезов бегут по столбу вверх, до самых туч
				for i = 1, LOW and 2 or 5 do
					local h = hold(Forms.take(i % 2 == 0 and "gyre2" or "gyre1", i % 3 == 0 and WHITE or i % 2 == 0 and PALE or GREEN, NEON, 0))
					local q = rng:NextNumber(0, TAU)
					Forms.act(0.62, { h }, function(t, u)
						local r = R * (0.7 + 0.22 * i) * (0.5 + 1.1 * u)
						Forms.put(h, CF(g + UP * (HS * 0.9 * (1 - (1 - u) ^ 2) + i)) * ANG(0.1, q + t * 17, 0.06 * i), V(-r, r * 1.3 * (1 - ss(0.35, 1, u)) + 0.03, r))
					end, 0.05 * (i - 1))
				end
				if cloudy then
					for i = 1, LOW and 3 or 7 do -- из туч разом бьют молнии, кругом
						local q = (i + rng:NextNumber(-0.2, 0.2)) / (LOW and 3 or 7) * TAU
						local o = V(math.cos(q), 0, math.sin(q))
						local hit = o:Dot(toHero) < 0.5 and kit.ground(g + o * R * rng:NextNumber(2.2, 3.4) + UP * 5, 26)
						if hit then
							Forms.bolt(hit + o * 5 + UP * HS * 0.95, hit, { w = 5 * size, color = GREEN, life = 0.3, wait = 0.035 * i })
							when(0.035 * i, function()
								Light.flare(hit + UP, 9 * size, PALE, 0.2)
							end)
						end
					end
					Havoc.rays(g, HS, 5, 6 * size, hex("E6FFD2"), 1.1, 0.12)
				end
			end
			Fx.addShake(0.8, at)
			Fx.heroSound(heroId, "k3", at)
			T.stop(focus, 0.12, 12)
		end)
	end

	return { wind = wind, burst = burst }
end
