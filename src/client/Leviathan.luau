-- TWIN LEVIATHANS (Hodrek), ульта. Главная картинка: он бьёт кулаками в обе стороны, с двух сторон встают огромные круглые волны и врезаются друг в друга: воду рвёт вверх стеной.
-- Язык тот же, что у Q, E и R: тёмно-синяя вода складками, как у торнадо, светлые нити по краям, рваная пена, треснувший воздух, настоящий камень.
-- Владелец (2026-12-24): первая сцена «слишком кинематографично», черновик с обводкой, шарами пены, звёздами и облаками «слишком мультяшно». Двигаться тяжело и мощно, без пружинок.
-- Формы воды: FxRollerMesh (волна) и FxGushMesh (стена воды), FxSurfMesh (кольцо волны, осколок воды).
-- Катсцену ставит TsunamiScene: волны и всплеск она берёт отсюда же (wave, crash). Здесь ещё то, что видят остальные игроки в мире и сам герой после SKIP.
-- Время в SkillShapes (S.Tsu*). Замах, присед и удар кулаками идут одинаково в сцене и в мире.
return function(Fx, kit, lib, Swell, Rift, fist)
	local Lev = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S, TRACK = require(Shared.SkillShapes), require(Shared.FxRollerMesh).track
	local hold, when = Swell.hold, Swell.when
	local ss, ground, flatDir, alive = lib.ss, lib.ground, lib.flatDir, lib.alive
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local SMOOTH, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
	local WIND, SKY, PALE, WHITE = hex("1E5FD6"), hex("86B8F8"), hex("B9D8FF"), hex("FFFFFF") -- те же краски, что у торнадо
	local THREAD, FOAM = hex("3F7DE6"), hex("9CC6FF") -- нити и пена на воде: мягкий синий, без белого. От белых и ярких в огромных волнах режет глаза
	local BLUE, LAMP = hex("3A86FF"), hex("7FA8FF")
	local LOW = kit.QUALITY < 1
	local UP, PI, TAU = V(0, 1, 0), math.pi, math.pi * 2
	local rng = Random.new()
	local SOFT = 0.5 -- какую долю тряски оставить: владелец просил ульту потише
	local function jolt(k, pos)
		Fx.addShake(k * math.sqrt(SOFT), pos)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 20, 20)
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function out3(k)
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end

	---------------------------------------------------------------------------
	-- ВОЛНА. put(cf, h, lean, dt): cf низ волны, она идёт к -Z. h: высота, lean: насколько клонится вперёд
	-- По внутренней стороне от подошвы к губе бегут светлые мазки, как у торнадо: видно, что вода крутится
	local function along(x, q)
		local f = math.clamp(q, 0, 1) * (#TRACK - 1) + 1
		local i = math.min(#TRACK - 1, math.floor(f))
		local a, b = TRACK[i], TRACK[i + 1]
		local y, z = a[1] + (b[1] - a[1]) * (f - i), a[2] + (b[2] - a[2]) * (f - i)
		-- та же формула, что у rollerdot в tools/model/fx_forms.py
		local s = (1 - math.abs(x) ^ 2.7) ^ 0.55 * (1 + 0.05 * math.sin(x * 5 + 0.6) + 0.035 * math.sin(x * 11))
		y, z = y + (0.42 - y) * 0.16, z + (-0.35 - z) * 0.16 -- чуть внутрь завитка, иначе мазок утонет в складках
		return V(x * 1.4, y * s, (z < 0 and z * (0.55 + 0.45 * s) or z) * (0.35 + 0.65 * s) + 0.06 * math.sin(x * 4.2))
	end
	-- long: длина волны, доля обычной
	function Lev.wave(long)
		long = long or 1
		local w = {}
		local list = { hold("roller", WIND:Lerp(SKY, 0.26), SMOOTH), hold("rolleredge", THREAD, NEON), hold("rollerfoam", FOAM, SMOOTH) }
		local runs, m = {}, LOW and 2 or 5
		for i = 1, m do
			local h = Light.line("solid", { bright = 1.5, n = LOW and 5 or 9 })
			table.insert(list, h)
			runs[i] = { h = h, x = ((i - 0.5) / m * 2 - 1) * 0.84, q = i * 0.618 % 1, v = rng:NextNumber(0.7, 1.2), w = rng:NextNumber(0.012, 0.024), color = THREAD }
		end
		function w.put(cf, h, lean, dt)
			local at = cf * ANG(-(lean or 0), 0, 0)
			w.at, w.h = cf, h
			for i = 1, 3 do
				Forms.put(list[i], at, V(h * long, h, h))
			end
			for _, e in runs do
				e.q = (e.q + dt * e.v) % 1.35
				local q0, q1 = math.max(0, e.q - 0.35), math.min(1, e.q)
				if q1 - q0 < 0.04 then
					Light.off(e.h)
					continue
				end
				local function on(q)
					return at * (along(e.x + 0.06 * q, q) * V(h * long, h, h))
				end
				local a, b = q0 + (q1 - q0) / 3, q0 + (q1 - q0) * 2 / 3
				Light.put(e.h, on(q0), on(q1), 0.02, e.w * h, e.color, 1, 0.55, on(a), on(b))
			end
		end
		-- УДАРИЛИСЬ: волна с разгона вминается в другую, её отбрасывает назад, и вся масса рушится. put после этого не звать. gone: как у clash
		function w.fall(life, gone)
			local cf, h = w.at, w.h
			if not cf or w.gone then
				return w.drop()
			end
			for i = 4, #list do
				Light.off(list[i])
			end
			w.gone = true
			Forms.act(life, list, function(t, k)
				if gone and gone() then
					return true
				end
				local hit = out3(t / 0.12)
				local back = out3(math.max(0, t - 0.07) / (life * 0.75))
				local tall = h * (1 + 0.1 * hit) * (1 - 0.92 * ss(0.25, 1, k))
				local at = cf * CF(0, -h * 0.06 * k, -h * (0.12 * hit - 0.95 * back)) * ANG(-0.24 + 0.2 * hit, 0, 0)
				for i = 1, 3 do
					Forms.put(list[i], at, V(h * long, math.max(0.1, tall), h * (1 - 0.2 * hit + 0.4 * back)))
				end
			end)
		end
		-- где у волны губа: оттуда летят капли
		function w.lip(cf, h, x)
			return cf * (along(x, 1) * V(h * long, h, h))
		end
		function w.drop()
			if w.gone then
				return
			end
			w.gone = true
			for _, h in list do
				Forms.give(h)
			end
		end
		return w
	end

	---------------------------------------------------------------------------
	-- ОСКОЛКИ ВОДЫ: острые, летят остриём назад, на земле пропадают. o: speed, up, size, r, floor, life, dir (летят в одну сторону), g, wait
	function Lev.drops(pos, n, o)
		local list, info = {}, {}
		for i = 1, n do
			local d = round((i + rng:NextNumber(-0.4, 0.4)) / n * TAU)
			local v = (o.dir and o.dir * rng:NextNumber(0.4, 1) + d * 0.4 or d * rng:NextNumber(0.3, 1)) * o.speed + UP * o.up * rng:NextNumber(0.45, 1.15)
			list[i] = hold("drip", i % 3 == 0 and WHITE or i % 3 == 1 and SKY or BLUE, i % 3 == 2 and SMOOTH or NEON)
			info[i] = { p = pos + d * (o.r or 0) * rng:NextNumber(0.3, 1), v = v, s = o.size * rng:NextNumber(0.4, 1.4) }
		end
		local g = o.g or 90
		Forms.act(o.life or 1.6, list, function(t, k, dt)
			for i, h in list do
				local e = info[i]
				e.v -= UP * g * dt
				e.p += e.v * dt
				if o.floor and e.p.Y < o.floor then
					e.s = 0
				end
				local s = e.s * (1 - k ^ 4)
				Forms.put(h, s <= 0 and CF(0, 1e4, 0) or CFrame.lookAt(e.p, e.p - e.v, math.abs(e.v.Unit.Y) > 0.98 and V(1, 0, 0) or UP) * ANG(-PI / 2, 0, 0), V(s, s * 1.5, s))
			end
		end, o.wait)
	end

	-- ВОДЯНАЯ ПЫЛЬ: частицы, поэтому мягкая и дешёвая
	function Lev.mist(pos, n, r, size, life, up)
		for i = 1, n do
			local d = round((i + rng:NextNumber(-0.3, 0.3)) / n * TAU)
			kit.puff(pos + d * r, 2, { texture = kit.PUFF, color = PALE, color2 = WIND:Lerp(SKY, 0.4), size = size * 0.5, size2 = size * 1.5, tr = 0.6, life = life, speed = size * 1.2, up = up or 3 })
		end
	end

	-- СТЕНА ВОДЫ: две волны выдавили её между собой. Взлетела разом, её рвёт в обе стороны, зависла и рухнула.
	-- g: середина низа, axis: вдоль чего она стоит, h: высота, long: половина длины. o: wait, from (начать не с нуля), wide (толщина, доля обычной), gone (вернёт true, когда сцена сменила план)
	function Lev.clash(g, axis, h, long, life, o)
		o = o or {}
		local list = { hold("clash", WIND:Lerp(SKY, 0.6), SMOOTH), hold("clashedge", THREAD, NEON), hold("clashfoam", FOAM, SMOOTH) }
		local base = CFrame.lookAt(g, g + axis) * ANG(0, (o.flip and PI or 0), 0)
		Forms.act(life, list, function(t)
			if o.gone and o.gone() then
				return true
			end
			t += o.from or 0
			local up = 1 - (1 - math.min(1, t / 0.26)) ^ 3
			local fall = ss(life * 0.42, life + (o.from or 0), t)
			local tall = h * math.max(0.02, (0.88 * up + 0.12 * math.min(1, t / 0.8)) * (1 - fall ^ 1.8))
			local wide = h * (o.wide or 1) * (0.3 + 0.55 * up + 0.4 * math.min(1, t) + 0.5 * fall)
			for _, q in list do
				Forms.put(q, base * CF(0, -h * 0.05 * fall, 0), V(wide, tall, long * (0.7 + 0.3 * up + 0.1 * t)))
			end
		end, o.wait)
	end

	-- КОЛЬЦО ВОЛНЫ: бежит от места удара и ложится. h: высота гребня, r: докуда
	function Lev.surf(g, h, r, life, o)
		o = o or {}
		local turn = rng:NextNumber(0, TAU)
		local ring = { hold("surf", WIND:Lerp(SKY, 0.15), SMOOTH), hold("surfedge", THREAD, NEON), hold("surffoam", FOAM, SMOOTH) }
		Forms.act(life, ring, function(t, k)
			if o.gone and o.gone() then
				return true
			end
			local wide = r * (0.22 + 0.78 * out3(k)) / 0.86
			local tall = h / 0.33 * math.min(1, t / 0.1) * (1 - k ^ 1.7)
			for _, q in ring do
				Forms.put(q, CF(g) * ANG(0, turn, 0), V(wide, math.max(0.05, tall), wide))
			end
		end, o.wait)
	end

	-- ДВЕ ВОЛНЫ ВРЕЗАЛИСЬ ДРУГ В ДРУГА. Воду между ними рвёт вверх сплошной стеной: взрывы бегут от середины к краям, воздух лопается, вода летит во все стороны.
	-- o: axis (вдоль чего стена, лучше поперёк взгляда), long (половина длины), life, floor (где пропадают осколки воды), gone (как у clash), surf (докуда бежит кольцо), wide (как у clash)
	function Lev.crash(g, h, o)
		local axis, long, life = o.axis, o.long, o.life or 1.5
		local floor, lens = o.floor or g.Y + 0.3, flatDir(eye() - g)
		local across = V(-axis.Z, 0, axis.X)
		across = across:Dot(lens) < 0 and -across or across
		-- высокая середина и две стены пониже по краям, повёрнуты к камере
		Lev.clash(g, axis, h, long * 0.62, life, { gone = o.gone, wide = o.wide })
		for i, x in { 1, -1 } do
			Lev.clash(g + axis * x * long * 0.72 + across * long * 0.12, (axis + across * x * 0.45).Unit, h * (0.76 - 0.1 * i), long * 0.46, life * 0.94, { wait = 0.04 * i, gone = o.gone, flip = i == 1, wide = o.wide })
		end
		for i = 0, LOW and 1 or 4 do
			local x = (i % 2 == 0 and -0.5 or 0.5) * i / 2
			local p = g + axis * x * long
			when(0.03 * i, function()
				if o.gone and o.gone() then
					return
				end
				if i == 0 then
					Light.flare(p + UP * h * 0.3 + lens * h * 0.15, h * 0.9, BLUE, 0.3)
				end
				Lev.drops(p + UP * h * 0.2, LOW and 8 or 16, { speed = h * 0.8, up = h * rng:NextNumber(1.5, 2.1), size = h * 0.05, r = h * 0.15, floor = floor, life = 1.9, g = h * 1.8 })
			end)
		end
		Rift.star(Rift.behind(g + UP * h * 0.55 + lens * h * 0.12), o.star or h * 0.8, { tint = BLUE, life = 1.1, snap = 0.36, panes = 16, push = lens * h * 0.4, floor = floor })
		for _, x in LOW and {} or { -1, 1 } do
			Rift.star(Rift.behind(g + UP * h * 0.4 + axis * x * long * 0.75 + across * h * 0.1), h * 0.42, { tint = BLUE, life = 0.95, snap = 0.34, panes = 8, push = axis * x * h * 0.3, floor = floor })
			Lev.drops(g + axis * x * h * 0.3 + UP * h * 0.2, 12, { dir = axis * x, speed = h * 1.5, up = h * 0.7, size = h * 0.045, r = h * 0.2, floor = floor, life = 1.4, g = h * 1.6 })
		end
		Rift.rays(g + UP * h * 0.3 + lens * h * 0.15, h * 1.1, LOW and 9 or 26)
		-- ударная волна: кольцо в воздухе лицом к камере и кольцо по земле
		Light.ripple(Rift.behind(g + UP * h * 0.4), h * 0.15, h * 1.5, h * 0.035, WHITE, 0.45)
		Light.ripple(CF(g + UP * 0.4), h * 0.2, h * 1.7, h * 0.025, WHITE, 0.7)
		Lev.surf(g, h * 0.17, o.surf or h * 0.9, life * 0.85, { wait = 0.08, gone = o.gone })
		for i = -1, 1 do
			Lev.mist(g + axis * i * long * 0.6 + UP * h * 0.06, LOW and 3 or 7, h * 0.35, h * 0.18, 1.4, h * 0.14)
		end
		Lev.mist(g + UP * h * 0.55, LOW and 2 or 5, h * 0.14, h * 0.16, 1.2, h * 0.1)
		kit.light(g + UP * h * 0.3, LAMP, 60, 3.6, 0.7)
	end

	---------------------------------------------------------------------------
	-- Одна волна по земле от точки at: блоки поднимаются и садятся, лишнего ничего не появляется
	local function shove(at, rig, high, rows, speed)
		Swell.run({ at = at, rows = rows, life = rows * S.Cell / speed + 0.5, rig = rig, tall = S.Cell * 3, calm = 1.4, clear = true, pale = 0.4, rim = 0.4, quick = true, move = function(col, t)
			local x = col.far - speed * t
			local y = high * math.exp(-(x / (x > 0 and 3.6 or 6)) ^ 2) * (1 - 0.6 * col.far / (rows * S.Cell + 6))
			return y, 0.02 * y * (x > 0 and 1 or -1)
		end })
	end

	-- shapes[1].stage: идёт на сцене, там волны и столкновение ставит TsunamiScene. shapes[1].off: сцену закрыли
	-- lite: этот же удар прямо сейчас показывает катсцена. Закрыли её (SKIP), и в мире снова видно всё
	function Lev.ready(c, shapes, wind, heroId, focus, lite)
		local rig = c.rig
		local s = math.clamp(rig.scale, 1, 2.2)
		local stage = shapes[1].stage
		local crash = shapes[#shapes]
		focus = focus or stage
		local function quiet()
			return shapes[1].off or not alive(rig) or lite and Fx.Scene.active
		end
		local function feet()
			return ground(rig.frames.root * Vector3.zero)
		end
		local function side(x) -- кулак и куда он бьёт
			return fist(rig, x < 0 and "L" or "R"), rig.frames.root.RightVector * x
		end
		-- БИСЕНТО В ЗЕМЛЮ
		when(wind - 0.02, function()
			if quiet() then
				return
			end
			local g = feet()
			local at = rig.bisCf and ground(V(rig.bisCf.Position.X, g.Y + 1, rig.bisCf.Position.Z)) or g
			local tint, stuff = kit.stuff(at)
			Light.flare(at + UP * 0.5 * s, 3.2 * s, BLUE, 0.22)
			Rift.floor(at, 6 * s, { n = 7, life = 1.6, wide = 0.6, hole = 0.12, tint = BLUE })
			Swell.rocks(at + UP * 0.4, tint, stuff, { n = LOW and 4 or 8, r = 1.2 * s, speed = 17, size = 0.6 * s, life = 0.9 })
			Swell.dust(at, LOW and 3 or 6, 1.5 * s, 12, 1.6 * s, tint)
			Fx.heroSound(heroId, "pl", at)
			jolt(0.45, at)
			if focus then
				Cine.punch(3)
			end
			if not stage then
				shove(g, rig, 1.6, LOW and 3 or 4, 34)
			end
		end)
		-- ПРИСЕЛ: сила идёт из земли в кулаки. Светлые нити выходят из щелей и втягиваются, в кулаке горит точка
		when(wind + S.TsuBrace, function()
			if quiet() then
				return
			end
			local span, g = S.TsuPunch - S.TsuBrace, feet()
			local lines, info = {}, {}
			for i = 1, LOW and 6 or 14 do
				lines[i] = Light.line("solid", { bright = 1.5, n = LOW and 5 or 9 })
				info[i] = { x = i % 2 == 0 and 1 or -1, d = round(i * 2.4) * rng:NextNumber(4, 8) * s, at = rng:NextNumber(0, span * 0.5), w = rng:NextNumber(0.05, 0.13) * s, color = i % 3 == 0 and SKY or WHITE }
			end
			local orbs = { lib.take("ball", WHITE), lib.take("ball", WHITE), lib.take("ball", BLUE, 0.55, SMOOTH), lib.take("ball", BLUE, 0.55, SMOOTH) }
			table.insert(lines, { give = function()
				for _, q in orbs do
					lib.give("ball", q)
				end
			end })
			Rift.floor(g, 8 * s, { n = LOW and 6 or 9, life = span + 0.2, wide = 0.45, hole = 0.3, tint = BLUE })
			Forms.act(span, lines, function(t, k)
				if quiet() then
					return true
				end
				local hands = { side(-1), (side(1)) }
				for i, q in orbs do
					local r = s * (0.1 + 0.32 * k) * (i > 2 and 1.7 or 1) * (1 + 0.06 * math.sin(t * 50 + i))
					q.Size, q.CFrame = Vector3.one * r * 2, CF(hands[(i - 1) % 2 + 1])
				end
				for i, e in info do
					local q = (t - e.at) / (span * 0.5)
					if q <= 0 or q >= 1 then
						Light.off(lines[i])
						continue
					end
					local to = hands[e.x < 0 and 1 or 2]
					local p = V(to.X, g.Y + 0.2, to.Z) + e.d
					local mid = p:Lerp(to, 0.35) + V(-e.d.Z, 0, e.d.X) * 0.35
					local function on(u)
						u = math.clamp(u, 0, 1)
						return p:Lerp(mid, u):Lerp(mid:Lerp(to, u), u)
					end
					local e1, e0 = 1 - (1 - q) ^ 1.6, math.max(0, 1.4 * q - 0.4)
					Light.put(lines[i], on(e0), on(e1), 0.02, e.w * math.sin(q * PI) + 0.02, e.color, 0.7, 0.05, on(e0 + (e1 - e0) / 3), on(e0 + (e1 - e0) * 2 / 3))
				end
				jolt(0.1 + 0.25 * k, g)
			end)
			Fx.heroSound(heroId, "g3", g, 0.8)
			if focus and not stage then
				Cine.hold(-4, span)
			end
		end)
		-- УДАР В ОБЕ СТОРОНЫ: воздух трескается слева и справа
		when(wind + S.TsuPunch, function()
			if quiet() then
				return
			end
			local g = feet()
			local tint, stuff = kit.stuff(g)
			for _, x in { -1, 1 } do
				local p, d = side(x)
				local face = CFrame.lookAt(p, p + d) * ANG(-PI / 2, 0, 0)
				Light.flare(p + d * 0.8 * s, 9.5 * s, BLUE, 0.28)
				Rift.star(Rift.behind(p + d * 6 * s + UP * 1.8 * s), 13 * s, { tint = BLUE, life = stage and 1.1 or 0.95, snap = 0.42, panes = LOW and 10 or 18, push = d * 44, floor = g.Y + 0.4 })
				-- воздух рвётся вслед за кулаком: длинные светлые полосы летят наружу
				local streaks, info = {}, {}
				for i = 1, LOW and 4 or 11 do
					local a = i * 2.4
					streaks[i] = Light.line("solid", { bright = 1.6 })
					info[i] = { o = face:VectorToWorldSpace(round(a)) * rng:NextNumber(0.4, 3.4) * s, v = rng:NextNumber(70, 130) * s, w = rng:NextNumber(0.1, 0.32) * s, at = rng:NextNumber(0, 0.07) }
				end
				Forms.act(0.34, streaks, function(t)
					for i, h in streaks do
						local e = info[i]
						local q = math.max(0, t - e.at)
						local head, k = e.v * q * (1 - q), q / 0.27
						if q <= 0 or k >= 1 then
							Light.off(h)
						else
							Light.put(h, p + e.o + d * math.max(0, head - 13 * s * (1 - 0.5 * k)), p + e.o * 1.15 + d * head, 0.02, e.w * (1 - k), i % 3 == 0 and SKY or WHITE, 0.6, 0)
						end
					end
				end)
				for i = 0, LOW and 1 or 3 do
					Light.ripple(face * CF(0, (1 + 3 * i) * s, 0), 0.6 * s, (5 + 2.4 * i) * s, 0.36 * s, i % 2 == 0 and WHITE or SKY, 0.36 + 0.08 * i, { wait = 0.03 * i })
				end
				Lev.drops(p + d * 2 * s, LOW and 6 or 22, { dir = d, speed = 80 * s ^ 0.5, up = 20, size = 1.1 * s, r = s, floor = g.Y + 0.3, life = 0.9 })
				Swell.rocks(g + d * 3 * s + UP * 0.6, tint, stuff, { n = LOW and 5 or 15, r = 2.4 * s, speed = 40, size = 1.15 * s, slab = 0.3, life = 1.3 })
				Swell.dust(g + d * 6 * s, LOW and 3 or 7, 3 * s, 24, 3.4 * s, tint)
			end
			Rift.floor(g, 20 * s, { n = LOW and 9 or 15, life = 2, wide = 0.75, hole = 0.2, tint = BLUE })
			Swell.dust(g, LOW and 5 or 10, 4 * s, 20, 2.6 * s, tint)
			kit.light(g + UP * 5, LAMP, 56, 5, 0.45)
			jolt(1.2, g)
			if focus then
				task.delay(0.03, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.09)
				end)
				Cine.punch(12)
				Cine.hold(7, 0.6)
				Cine.quake(0.6, 0.6)
			end
			Fx.heroSound(heroId, "c4", g)
			if not stage then
				shove(g, rig, 5.5, LOW and 4 or 6, 50)
			end
		end)
		if stage then
			return
		end
		-- ВОЛНЫ В МИРЕ: тяжело встают по бокам и идут навстречу друг другу
		local g0, across, W = nil, nil, crash.W
		when(wind + S.TsuRise, function()
			if shapes[1].off or not alive(rig) then
				return
			end
			g0 = ground(crash.a)
			local fwd = flatDir(crash.d)
			across = V(-fwd.Z, 0, fwd.X)
			local span, run = S.TsuHit - S.TsuRise, S.TsuSweep - S.TsuRise
			local loop, list = Fx.heroLoop(heroId, "r4", g0), nil
			local spit, ys = 0, {}
			Forms.act(span, { { give = function()
				for _, w in list or {} do
					if alive(rig) and not quiet() then
						w.fall(0.6)
					else
						w.drop()
					end
				end
				Fx.fadeLoop(loop, 0.4)
			end } }, function(t, _, dt)
				if not alive(rig) then
					return true
				end
				if quiet() then
					return
				end
				list = list or { Lev.wave(0.6), Lev.wave(0.6) }
				local go = math.clamp((t - run) / (span - run), 0, 1)
				local h = 27 * (0.2 + 0.8 * ss(0, 0.65, t)) * (1 + 0.1 * go)
				local far = W * (1 - go ^ 1.5) + h * 0.62
				spit -= dt
				for i, w in list do
					local x = i == 1 and -1 or 1
					local p = g0 + across * x * far + fwd * 9 -- чуть впереди героя: сзади стоит камера
					local gp = kit.ground(p + UP * 6, 30) or p
					ys[i] = ys[i] and ys[i] + (gp.Y - ys[i]) * math.min(1, dt * 8) or gp.Y
					local at = V(p.X, ys[i] - 0.4, p.Z)
					local cf = CFrame.lookAt(at, at - across * x)
					w.put(cf, h, 0.24 * go, dt)
					if spit <= 0 then
						Lev.drops(w.lip(cf, h, rng:NextNumber(-0.7, 0.7)), 2, { dir = -across * x, speed = 16, up = 9, size = 0.9, floor = at.Y + 0.5, life = 0.8 })
						Lev.mist(at - across * x * h * 0.5 + fwd * h * rng:NextNumber(-1, 1) + UP, 1, 0, 2.6, 0.8)
					end
				end
				if spit <= 0 then
					spit = LOW and 0.3 or 0.12
				end
				jolt(0.15 + 0.3 * go, g0)
			end)
		end)
		when(wind + crash.t, function()
			if shapes[1].off or not alive(rig) then
				return
			end
			local g = ground(crash.a)
			Rift.floor(g, crash.r * 1.2, { n = LOW and 9 or 14, life = 2.2, wide = 0.8, hole = 0.2, tint = BLUE })
			if quiet() then
				return -- под катсценой в мире остаются только трещины
			end
			Lev.crash(g + flatDir(crash.d) * 6, crash.r * 2, { axis = across or V(1, 0, 0), long = 32, wide = 0.5, life = 1.4, surf = crash.r * 1.7 })
			Swell.rocks(g + UP, (kit.stuff(g)), select(2, kit.stuff(g)), { n = LOW and 8 or 22, r = crash.r * 0.5, speed = 44, size = 1.7, slab = 0.4, up = { 0.7, 1.9 }, life = 1.5, open = true })
			local tint = kit.stuff(g)
			Swell.dust(g, LOW and 6 or 12, crash.r * 0.8, 20, 4, tint)
			shove(g, rig, 8, LOW and 4 or 7, 46)
			jolt(1.4, g)
			if focus then
				task.delay(0.03, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
				end)
				Cine.punch(14)
				Cine.hold(7, 0.7)
				Cine.quake(0.5, 0.9)
			end
			Fx.heroSound(heroId, "h4", g)
		end)
	end

	return Lev
end
