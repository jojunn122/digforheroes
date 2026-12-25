-- TWIN LEVIATHANS (Hodrek), ульта. Главная картинка: он бьёт кулаками в обе стороны, с двух сторон встают огромные круглые волны и врезаются друг в друга: воду рвёт вверх стеной.
-- Язык тот же, что у Q, E и R: тёмно-синяя вода складками, как у торнадо, светлые нити по краям, рваная пена, треснувший воздух, настоящий камень.
-- Владелец (2026-12-24): первая сцена «слишком кинематографично», черновик с обводкой, шарами пены, звёздами и облаками «слишком мультяшно». Двигаться тяжело и мощно, без пружинок.
-- Формы воды: FxRollerMesh (волна) и FxGushMesh (стена воды), FxSurfMesh (кольцо волны, осколок воды).
-- Катсцену ставит TsunamiScene: волны, пар из носа, столкновение и ударную волну она берёт отсюда же (wave, snort, crash, blast). Здесь ещё то, что видят остальные игроки в мире и сам герой после SKIP.
-- Время в SkillShapes (S.Tsu*). Замах, присед и удар кулаками идут одинаково в сцене и в мире.
return function(Fx, kit, lib, Swell, Rift, fist)
	local Lev = { rift = Rift } -- трещины нужны и катсцене
	local Ocean = require(script.Parent.Ocean)(Fx, kit)
	Lev.ocean = Ocean
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S, TRACK = require(Shared.SkillShapes), require(Shared.FxRollerMesh).track
	local hold, when = Swell.hold, Swell.when
	local ss, ground, flatDir, alive = lib.ss, lib.ground, lib.flatDir, lib.alive
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local SMOOTH, NEON = Enum.Material.SmoothPlastic, Enum.Material.Neon
	local WIND, SKY, PALE, WHITE = hex("1E5FD6"), hex("86B8F8"), hex("B9D8FF"), hex("FFFFFF") -- те же краски, что у торнадо
	local THREAD, FOAM = hex("3F7DE6"), hex("8FBCF8") -- нити и пена на воде: мягкий синий, без белого. От белых и ярких в огромных волнах режет глаза
	local VEIN = hex("4C8AF0") -- струи внутри складок: почти цвет воды и не светятся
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
	-- ВОЛНА. put(cf, h, lean, dt, wide): cf низ волны, она идёт к -Z. h: высота, lean: насколько клонится вперёд, wide: размер в длину (без него растёт вместе с высотой)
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
		local list = { hold("roller", WIND:Lerp(SKY, 0.26), SMOOTH), hold("rolleredge", THREAD, NEON), hold("rollerfoam", FOAM, SMOOTH), not LOW and hold("rollervein", VEIN, SMOOTH) or nil }
		local parts = #list
		local runs, m = {}, LOW and 2 or 5
		for i = 1, m do
			local h = Light.line("solid", { bright = 1.5, n = LOW and 5 or 9 })
			table.insert(list, h)
			runs[i] = { h = h, x = ((i - 0.5) / m * 2 - 1) * 0.84, q = i * 0.618 % 1, v = rng:NextNumber(0.7, 1.2), w = rng:NextNumber(0.012, 0.024), color = THREAD }
		end
		function w.put(cf, h, lean, dt, wide)
			local at = cf * ANG(-(lean or 0), 0, 0)
			wide = wide or h * long
			w.at, w.h, w.wide = cf, h, wide
			for i = 1, parts do
				Forms.put(list[i], at, V(wide, h, h))
			end
			for _, e in runs do
				e.q = (e.q + dt * e.v) % 1.35
				local q0, q1 = math.max(0, e.q - 0.35), math.min(1, e.q)
				if q1 - q0 < 0.04 then
					Light.off(e.h)
					continue
				end
				local function on(q)
					return at * (along(e.x + 0.06 * q, q) * V(wide, h, h))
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
			for i = parts + 1, #list do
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
				for i = 1, parts do
					Forms.put(list[i], at, V(w.wide, math.max(0.1, tall), h * (1 - 0.2 * hit + 0.4 * back)))
				end
			end)
		end
		-- где у волны губа: оттуда летят капли
		function w.lip(cf, h, x)
			return cf * (along(x, 1) * V(w.wide or h * long, h, h))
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

	-- ДВЕ ВОЛНЫ НАВСТРЕЧУ. Живая вода (Ocean), а если её нет, прежние складчатые. Порядок в кадре: step(dt, up, curl), потом put каждой.
	-- up: насколько поднялась (0..1), curl: насколько завернулась (0..3), put(n, cf, h, wide): n-я волна, h: полная высота, wide: размер в длину
	function Lev.twins(n)
		local live, at, w = Ocean.wave(), {}, {}
		local up, curl = 0, 0
		if live then
			function w.step(dt, u, c)
				up, curl = u, c
				live.shape(dt, u, c)
			end
			function w.put(i, cf, h, wide)
				at[i] = { cf = cf, s = V(wide, h, h) }
				live.put(i, cf, at[i].s)
			end
			function w.lip(i, x)
				return at[i].cf * (live.lip(x) * at[i].s)
			end
			w.drop = live.give
			-- УДАРИЛИСЬ: гребень проваливается вперёд, вся масса оседает пеной и расходится
			function w.fall(life, gone)
				Forms.act(life, { live }, function(t, k, dt)
					if gone and gone() then
						return true
					end
					live.shape(dt, up, curl, k)
					for i, e in at do
						live.put(i, e.cf * CF(0, -0.12 * e.s.Y * k * k, e.s.Z * (0.85 * out3(t / life) - 0.12 * out3(t / 0.12))), e.s)
					end
				end)
			end
			return w
		end
		local list = {}
		for i = 1, n do
			list[i] = Lev.wave()
		end
		local step = 0
		function w.step(dt, u, c)
			step, up, curl = dt, u, c
		end
		function w.put(i, cf, h, wide)
			at[i] = { cf = cf, h = h * (0.04 + 0.96 * up) }
			list[i].put(cf, at[i].h, -0.1 + 0.1 * curl, step, wide * 1.2)
		end
		function w.lip(i, x)
			return list[i].lip(at[i].cf, at[i].h, x)
		end
		function w.fall(life, gone)
			for _, q in list do
				q.fall(life, gone)
			end
		end
		function w.drop()
			for _, q in list do
				q.drop()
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

	-- ВЗРЫВ ЖИВОЙ ВОДЫ (Ocean.burst): стена и струи рвутся вверх, зависают и падают под своей тяжестью. at: список { g: середина низа, axis: вдоль чего стоит },
	-- h: высота, long: половина длины. o: rush (за сколько взлетела), hang (сколько падает), away (куда сносит), gone. Вернёт false, если живой воды нет
	function Lev.spout(at, h, long, o)
		local live = Ocean.burst({ rush = o.rush, hang = o.hang })
		if not live then
			return false
		end
		local put = {}
		for i, e in at do
			local face = V(-e.axis.Z, 0, e.axis.X)
			local lens = o.away and -o.away or flatDir(eye() - e.g)
			face = face:Dot(e.face or lens) < 0 and -face or face -- лицом к камере
			put[i] = CFrame.lookAt(e.g, e.g - face)
		end
		-- ВОДЯНАЯ ПЫЛЬ: большие мягкие пятна едут вместе с верхом стены и клубятся у подножия. Край растворяется в пыли, а не вырезан:
		-- острый край похож на лёд, гладкий на снежные горы
		-- o.fog: густота, 1 обычная. В катсцене гуще: у подножия ещё ряд пятен, он выползает по воде вперёд
		local thick = o.fog or 0
		local bag, haze = { live }, {}
		for i, e in thick > 0 and put or {} do
			local n = LOW and 4 or 10
			local base = n // 2
			for m = 1, n + base * ((thick > 1 and i == 1) and 3 or 1) do
				local low = m > n
				local a = { cf = e, k = at[i].k or 1, veil = (LOW or m % 3 > 0) and 1 or 2, foot = low, roll = low and (m - n - 1) // base or 0, x = low and ((m - n - 1) % base + 0.5) / base * 1.6 - 0.8 or (m - 0.5) / n * 1.6 - 0.8, ph = rng:NextNumber(0, TAU), size = rng:NextNumber(0.75, 1.25), tone = rng:NextNumber() }
				a.h = Light.board("glow", { le = 0 })
				table.insert(haze, a)
				table.insert(bag, a.h)
			end
		end
		Forms.act(12, bag, function(t, _, dt)
			if o.gone and o.gone() then
				return true
			end
			for _, a in haze do
				local p = live.top(a.veil, math.clamp(a.x + 0.05 * math.sin(t * 0.9 + a.ph), -1, 1))
				local up = math.clamp(p.Y * 4, 0, 1) * math.clamp(t * 4, 0, 1) * (1 - 0.85 * math.abs(a.x) ^ 3) -- к краям стены пыль сходит на нет, иначе пятна висят сами по себе
				if up <= 0.02 then
					Light.off(a.h)
				elseif a.foot then
					-- у подножия: шире, чем выше, и медленно растёт. roll: дальние ряды выползают по воде к герою
					local go = a.roll * math.min(1, t * 0.55)
					local calm = 1 - 0.45 * ss(1.1, 2, t) * math.min(1, 2.5 * (thick - 1)) -- к последнему кадру туман оседает: герой стоит на синем, а не на белом
					Light.show(a.h, a.cf * V(p.X * long, h * (0.05 + 0.015 * math.sin(t * 1.7 + a.ph)), h * (0.2 + 0.07 * go)), h * (0.36 + 0.08 * math.min(2, t)) * a.size * (0.7 + 0.3 * thick), hex("A9CFFF"):Lerp(hex("DCEBFF"), 1.2 * (thick - 1)), 1 - math.min(0.85, 0.55 * thick) * up * calm * (1 - 0.18 * a.roll), 0, 2.3)
				else
					Light.show(a.h, a.cf * V(p.X * long, (p.Y - 0.03 + 0.03 * math.sin(t * 2.3 + a.ph)) * h * a.k, (p.Z + 0.05) * h), h * (0.42 + 0.08 * math.min(2, t)) * a.size * (0.7 + 0.3 * thick), hex("BCD9FF"):Lerp(hex("6FA6F0"), a.tone / thick), 1 - math.min(0.85, 0.55 * thick) * up, a.ph, 1.5)
				end
			end
			for i, cf in put do
				local k = at[i].k or 1
				live.put(i, cf, V(long, h * k, h))
			end
			return live.step(dt)
		end)
		return true
	end

	-- СТЕНА ВОДЫ: две волны выдавили её между собой. Взлетела разом, её рвёт в обе стороны, зависла и рухнула.
	-- g: середина низа, axis: вдоль чего она стоит, h: высота, long: половина длины. o: wait, from (начать не с нуля), wide (толщина, доля обычной), away (куда её сносит, пока падает: в мире от камеры, иначе она ляжет на экран), gone (вернёт true, когда сцена сменила план)
	function Lev.clash(g, axis, h, long, life, o)
		o = o or {}
		if o.live and Lev.spout({ { g = g, axis = axis } }, h, long, o) then
			return
		end
		local list = { hold("clash", WIND:Lerp(SKY, 0.6), SMOOTH), hold("clashedge", THREAD, NEON), hold("clashfoam", FOAM, SMOOTH), not LOW and hold("clashvein", VEIN, SMOOTH) or nil }
		local base = CFrame.lookAt(g, g + axis) * ANG(0, (o.flip and PI or 0), 0)
		Forms.act(life, list, function(t)
			if o.gone and o.gone() then
				return true
			end
			t += o.from or 0
			local up = 1 - (1 - math.min(1, t / 0.26)) ^ 3
			local fall = ss(life * 0.42, life + (o.from or 0), t)
			local tall = h * math.max(0.02, (0.88 * up + 0.12 * math.min(1, t / 0.8)) * (1 - fall ^ 1.8))
			local wide = h * (o.wide or 1) * (0.3 + 0.55 * up + 0.4 * math.min(1, t) + (o.away and -0.35 or 0.5) * fall)
			for _, q in list do
				Forms.put(q, base * CF(0, -h * 0.05 * fall, 0) + (o.away and o.away * h * 0.5 * fall or Vector3.zero), V(wide, tall, long * (0.7 + 0.3 * up + 0.1 * t)))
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
	-- За первым взрывом через миг второй, выше. o: away (как у clash), axis (вдоль чего стена, лучше поперёк взгляда), long (половина длины), life, floor (где пропадают осколки воды), gone (как у clash), surf (докуда бежит кольцо), wide (как у clash)
	function Lev.crash(g, h, o)
		local axis, long, life = o.axis, o.long, o.life or 1.5
		local floor, lens = o.floor or g.Y + 0.3, flatDir(eye() - g)
		local across = V(-axis.Z, 0, axis.X)
		across = across:Dot(lens) < 0 and -across or across
		-- одна и та же вода трижды, повёрнута и сдвинута: стена густая, а считается как одна
		local walls = { { g = g, axis = axis, face = across }, { g = g - across * h * 0.12 + axis * long * 0.16, axis = axis, face = -across, k = 1.08 }, { g = g - across * h * 0.05 - axis * long * 0.24, axis = axis, face = -across, k = 0.86 } }
		if Lev.spout(LOW and { walls[1], walls[2] } or walls, h * 1.15, long * 0.8, { rush = o.rush or life * 0.24, hang = o.hang or life * 0.62, gone = o.gone, fog = o.fog or 1 }) then
			-- белая водяная пыль над стеной: край взрыва мягкий, а не вырезанный
			for i = 0, LOW and 1 or 4 do
				when(0.1 + 0.09 * i, function()
					if not (o.gone and o.gone()) then
						for x = -1, 1, LOW and 2 or 1 do
							Lev.mist(g + axis * x * long * 0.38 + UP * h * (0.35 + 0.16 * i) + across * h * 0.12, LOW and 2 or 4, h * 0.16, h * 0.13, 1.5, h * 0.05)
						end
					end
				end)
			end
			return Lev.shock(g, h, o, axis, across, lens, floor, long, life)
		end
		-- высокая середина и две стены пониже по краям, повёрнуты к камере
		Lev.clash(g, axis, h, long * 0.62, life, { gone = o.gone, wide = o.wide, away = o.away })
		-- второй взрыв: выше первого, за ним
		Lev.clash(g - across * h * 0.16 + axis * long * 0.08, (axis - across * 0.12).Unit, h * 1.45, long * 0.4, life * 0.95, { wait = 0.13, gone = o.gone, flip = true, wide = (o.wide or 1) * 0.75, away = o.away })
		for i, x in { 1, -1 } do
			Lev.clash(g + axis * x * long * 0.72 + across * long * 0.12, (axis + across * x * 0.45).Unit, h * (0.76 - 0.1 * i), long * 0.46, life * 0.94, { wait = 0.04 * i, gone = o.gone, flip = i == 1, wide = o.wide, away = o.away })
		end
		Lev.shock(g, h, o, axis, across, lens, floor, long, life)
	end
	-- всё вокруг столкновения: брызги, треснувший воздух, кольца, пыль. Общее для живой и складчатой воды
	function Lev.shock(g, h, o, axis, across, lens, floor, long, life)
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
				Lev.drops(p + UP * h * 0.2, LOW and 8 or 16, { speed = h * 0.8, up = h * rng:NextNumber(1.5, 2.1), size = h * 0.05 * (o.drop or 1), r = h * 0.15, floor = floor, life = 1.9, g = h * 1.8 })
			end)
		end
		Rift.star(Rift.behind(g + UP * h * 0.55 + lens * h * 0.12), o.star or h * 0.8, { tint = BLUE, life = 1.1, snap = 0.36, panes = 16, push = lens * h * 0.4, floor = floor })
		for _, x in LOW and {} or { -1, 1 } do
			Rift.star(Rift.behind(g + UP * h * 0.4 + axis * x * long * 0.75 + across * h * 0.1), h * 0.42, { tint = BLUE, life = 0.95, snap = 0.34, panes = 8, push = axis * x * h * 0.3, floor = floor })
			Lev.drops(g + axis * x * h * 0.3 + UP * h * 0.2, 12, { dir = axis * x, speed = h * 1.5, up = h * 0.7, size = h * 0.045 * (o.drop or 1), r = h * 0.2, floor = floor, life = 1.4, g = h * 1.6 })
		end
		Rift.rays(g + UP * h * 0.3 + lens * h * 0.15, h * 1.1, LOW and 9 or 26)
		-- ударная волна: кольцо в воздухе лицом к камере и кольцо по земле
		Light.ripple(Rift.behind(g + UP * h * 0.4), h * 0.15, h * 1.5, h * 0.035, WHITE, 0.45)
		Light.ripple(CF(g + UP * 0.4), h * 0.2, h * 1.7, h * 0.025, WHITE, 0.7)
		if o.surf ~= 0 then
			Lev.surf(g, h * 0.17, o.surf or h * 0.9, life * 0.85, { wait = 0.08, gone = o.gone })
		end
		for i = -1, 1 do
			Lev.mist(g + axis * i * long * 0.6 + UP * h * 0.06, LOW and 3 or 7, h * 0.35, h * 0.18, 1.4, h * 0.14)
		end
		Lev.mist(g + UP * h * 0.55, LOW and 2 or 5, h * 0.14, h * 0.16, 1.2, h * 0.1)
		kit.light(g + UP * h * 0.3, LAMP, 60, 3.6, 0.7)
	end

	---------------------------------------------------------------------------
	-- ВЫДОХ ПАРОМ ИЗ НОСА, как на морозе: две тугие струи вниз и в стороны, быстро тормозят и расползаются облаком. span: сколько дует, k: сила
	local function nose(rig, x)
		local s = rig.scale
		return rig.frames.head * CF(0.13 * x * s, 0.16 * s, -0.66 * s)
	end
	function Lev.snort(rig, span, k)
		local s, list, jets = rig.scale, {}, {}
		for i, x in { -1, 1 } do
			local p = lib.take("ball", WHITE, 1)
			p.Size = V(1, 1, 1) * 0.06 * s
			local e = kit.emitter(p, { texture = kit.PUFF, color = WHITE, color2 = PALE, size = 0.24 * s, size2 = 2 * s, tr = 0.22, life = 1.35, speed = 12 * s * k, rate = LOW and 190 or 110 })
			e.SpreadAngle, e.Drag, e.LightEmission, e.Acceleration = Vector2.new(7, 7), 3.6, 0.45, V(0, 0.7 * s, 0)
			jets[i] = { p = p, e = e, x = x }
			list[i] = { give = function()
				e:Destroy()
				lib.give("ball", p)
			end }
		end
		Forms.act(span + 1.3, list, function(t)
			if not alive(rig) then
				return true
			end
			for _, j in jets do
				local at = nose(rig, j.x)
				local d = at:VectorToWorldSpace(V(0.5 * j.x, -0.62, -0.75)).Unit
				j.p.CFrame = CFrame.lookAt(at.Position, at.Position + d) * ANG(-PI / 2, 0, 0) -- частицы летят из верхней грани
				j.e.Enabled = t < span
				local now = math.max(0.15, 1 - (t / span) ^ 2)
				j.e.Speed = NumberRange.new(9 * s * k * now, 13 * s * k * now)
			end
		end)
	end
	-- ВДОХ: воздух тонкими нитями тянется к лицу
	function Lev.inhale(rig, span)
		local s, lines, info = rig.scale, {}, {}
		for i = 1, LOW and 5 or 12 do
			lines[i] = Light.line("solid", { bright = 1.2, n = LOW and 5 or 9 })
			info[i] = { d = V(math.cos(i * 2.4) * rng:NextNumber(1.2, 3.4), rng:NextNumber(-1.8, 1.6), -rng:NextNumber(2.6, 5)) * s, at = rng:NextNumber(0, span * 0.55), w = rng:NextNumber(0.02, 0.06) * s }
		end
		Forms.act(span, lines, function(t)
			if not alive(rig) then
				return true
			end
			local at = nose(rig, 0)
			for i, e in info do
				local q = (t - e.at) / (span * 0.45)
				if q <= 0 or q >= 1 then
					Light.off(lines[i])
					continue
				end
				local from = at.Position + rig.frames.root:VectorToWorldSpace(e.d)
				local mid = from:Lerp(at.Position, 0.5) + UP * 0.5 * s * math.sin(i)
				local function on(u)
					u = math.clamp(u, 0, 1)
					return from:Lerp(mid, u):Lerp(mid:Lerp(at.Position, u), u)
				end
				local a, b = math.max(0, 1.5 * q - 0.5) ^ 1.4, q ^ 1.4
				Light.put(lines[i], on(a), on(b), 0.01, e.w * math.sin(q * PI), PALE, 0.85, 0.35, on(a + (b - a) / 3), on(a + (b - a) * 2 / 3))
			end
		end)
	end

	-- УДАРНАЯ ВОЛНА от столкновения: купол сжатого воздуха, кольца по нему и стена водяной пыли по земле. R: докуда, o: life, mist (высота пыли), wait, gone
	function Lev.blast(g, R, o)
		o = o or {}
		local life = o.life or 1.2
		local rings = {}
		for i = 1, LOW and 2 or 5 do
			rings[i] = Light.hoop("solid", { bright = 1 })
		end
		local ball = lib.take("ball", SKY, 1, Enum.Material.ForceField)
		local all = table.clone(rings)
		table.insert(all, { give = function()
			lib.give("ball", ball)
		end })
		local spit, mist = 0, o.mist or R * 0.06
		Forms.act(life, all, function(t, k, dt)
			if o.gone and o.gone() then
				return true
			end
			local r = math.max(1, R * (1 - (1 - k) ^ 1.7))
			local soft = ss(0.35, 1, k)
			ball.Size, ball.CFrame, ball.Transparency = V(2, 2, 2) * r, CF(g), 0.72 + 0.28 * soft
			for i, h in rings do
				local a = (i - 1) / #rings * PI * 0.42 -- от земли к макушке купола
				Light.putHoop(h, CF(g + UP * (math.sin(a) * r + 0.6)), math.cos(a) * r, R * (i == 1 and 0.024 or 0.01) * (1 - k) ^ 0.8 + 0.05, i == 1 and SKY or VEIN, 0.3 + 0.7 * soft)
			end
			spit -= dt
			if spit <= 0 and k < 0.7 and mist > 0 then
				spit = LOW and 0.12 or 0.07
				local turn = rng:NextNumber(0, TAU)
				for i = 1, LOW and 5 or 11 do
					local d = round(turn + i / (LOW and 5 or 11) * TAU)
					kit.puff(g + d * r + UP * mist * 0.4, 1, { texture = kit.PUFF, color = WHITE, color2 = SKY, size = mist * 0.9, size2 = mist * 2.4, tr = 0.25 + 0.4 * k, life = 1, speed = mist * 0.8, up = mist * 0.3 })
				end
			end
		end, o.wait)
	end
	-- ВЕТЕР УДАРНОЙ ВОЛНЫ летит мимо героя: длинные полосы и рваная вода. from: откуда, at: середина, r: как широко, o: speed, life
	function Lev.gale(at, dir, r, o)
		local lines, info = {}, {}
		local side = V(-dir.Z, 0, dir.X)
		for i = 1, LOW and 8 or 26 do
			lines[i] = Light.line("solid", { bright = 1.4 })
			info[i] = { o = side * rng:NextNumber(-1, 1) * r + UP * rng:NextNumber(0.02, 0.8) * r, at = rng:NextNumber(0, o.life * 0.6), w = rng:NextNumber(0.08, 0.34), v = rng:NextNumber(0.8, 1.3) * o.speed }
		end
		Forms.act(o.life, lines, function(t)
			for i, e in info do
				local q = (t - e.at) / (o.life * 0.4)
				if q <= 0 or q >= 1 then
					Light.off(lines[i])
				else
					local p = at + e.o + dir * (e.v * (t - e.at) - r * 1.4)
					Light.put(lines[i], p - dir * e.v * 0.12, p, 0.02, e.w * math.sin(q * PI), i % 4 == 0 and WHITE or SKY, 0.9, 0.35)
				end
			end
		end)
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
		task.spawn(Ocean.load) -- кто-то рядом начал эту ульту: до первой волны вода успеет собраться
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
		-- ТЯЖЁЛЫЙ ВДОХ, потом выдох: пар из носа, как в мороз
		when(wind + S.TsuIn, function()
			if not quiet() then
				Lev.inhale(rig, S.TsuOut - S.TsuIn)
				Fx.heroSound(heroId, "i4", feet())
			end
		end)
		when(wind + S.TsuOut, function()
			if not quiet() then
				Lev.snort(rig, 0.62, 1)
				Fx.heroSound(heroId, "n4", feet())
				if focus and not stage then
					Cine.hold(-3, 0.8)
				end
			end
		end)
		-- камни вокруг отрываются от земли и дрожат, пока он сжимает кулаки. Удар их разбросает
		local loose = {}
		when(wind + S.TsuBrace + 0.15, function()
			if quiet() then
				return
			end
			local g, span = feet(), S.TsuPunch - S.TsuBrace - 0.15
			local tint, stuff = kit.stuff(g)
			local lens = flatDir(eye() - g)
			local list = {}
			for i = 1, LOW and 6 or 16 do
				local size = rng:NextNumber(0.3, 1) * s
				local color = Swell.shade(tint)
				local name = "cobble" .. i % 3 + 1
				list[i] = hold(name, color, stuff)
				local d = round(i * 2.4)
				if d:Dot(lens) > 0.25 then
					d -= lens * d:Dot(lens) * 2 -- камень между камерой и героем переставляем ему за спину: в миг удара героя видно
				end
				loose[i] = { name = name, size = size, color = color, stuff = stuff, at = g + d * (2.6 + 5 * math.sqrt(i / 16)) * s, high = rng:NextNumber(0.5, 3) * s, turn = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), late = rng:NextNumber(0, 0.35) }
			end
			Forms.act(span, list, function(t, k)
				if quiet() then
					return true
				end
				for i, h in list do
					local e = loose[i]
					local up = ss(e.late, 1, k)
					e.p = e.at + V(rng:NextNumber(-1, 1) * 0.05 * k * s, -e.size * 0.5 + (e.high + e.size * 0.5) * up + rng:NextNumber(-1, 1) * 0.05 * k * s, 0)
					Forms.put(h, CF(e.p) * e.turn * ANG(up * 1.5, up, 0), V(e.size, e.size, e.size))
				end
			end)
		end)
		-- СВЁЛ КУЛАКИ: сила идёт из земли в кулаки. Светлые нити выходят из щелей и втягиваются, в кулаке горит точка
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
			Rift.floor(g, 9 * s, { n = LOW and 6 or 9, life = span + 0.2, wide = 0.45, hole = 0.3, tint = BLUE })
			-- кулаки стукнулись: глухой толчок
			local knock = (side(-1) + (side(1))) / 2
			Light.flare(knock, 4 * s, BLUE, 0.2)
			Light.ripple(Rift.behind(knock), 0.4 * s, 5 * s, 0.16 * s, SKY, 0.4)
			Light.ripple(CF(g + UP * 0.2), 1.5 * s, 11 * s, 0.22 * s, PALE, 0.5)
			Swell.dust(g, LOW and 4 or 8, 2.4 * s, 13, 1.4 * s, (kit.stuff(g)))
			jolt(0.5, g)
			Forms.act(span, lines, function(t, k)
				if quiet() then
					return true
				end
				local hands = { side(-1), (side(1)) }
				for i, q in orbs do -- у скина игрока кулак толще: маленький шар утонул бы в нём
					local r = s * (0.1 + (rig.bare and 0.36 or 0.16) * k) * (i > 2 and 1.6 or 1) * (1 + 0.06 * math.sin(t * 50 + i))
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
				if stage or k > 0.5 then
					jolt(0.08 + 0.3 * k, g)
				end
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
			-- камни, что висели вокруг, сносит ударом
			for _, e in loose do
				if e.p then
					local out, lens = flatDir(e.p - g), flatDir(eye() - g)
					if out:Dot(lens) > 0.2 then -- мимо камеры
						out = (out - lens * out:Dot(lens) * 1.4).Unit
					end
					Forms.fling(e.name, e.p, out * rng:NextNumber(34, 70) + UP * rng:NextNumber(6, 26), e.size, e.color, { mat = e.stuff, g = 70, floor = g.Y + 0.15, life = 1.2, spin = 12 })
				end
			end
			rig.gust = 1.2
			Lev.snort(rig, 0.3, 1.5)
			for _, x in { -1, 1 } do
				local p, d = side(x)
				local face = CFrame.lookAt(p, p + d) * ANG(-PI / 2, 0, 0)
				Light.flare(p + d * 0.8 * s, 9.5 * s, BLUE, 0.28)
				Rift.star(Rift.behind(p + d * 6 * s + UP * 1.8 * s), 13 * s, { tint = BLUE, life = stage and 1.1 or 0.95, snap = 0.42, panes = LOW and 10 or 18, push = d * 44, floor = g.Y + 0.4 })
				-- воздух рвётся вслед за кулаком: длинные светлые полосы летят наружу
				local streaks, info = {}, {}
				for i = 1, LOW and 4 or 15 do
					local a = i * 2.4
					streaks[i] = Light.line("solid", { bright = 1.6 })
					info[i] = { o = face:VectorToWorldSpace(round(a)) * rng:NextNumber(0.4, 3.4) * s, v = rng:NextNumber(80, 160) * s, w = rng:NextNumber(0.1, 0.36) * s, at = rng:NextNumber(0, 0.07) }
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
					Light.ripple(face * CF(0, (1 + 3 * i) * s, 0), 0.6 * s, (6 + 3.2 * i) * s, 0.3 * s, i == 0 and WHITE or SKY, 0.36 + 0.08 * i, { wait = 0.03 * i, bright = i == 0 and 1.4 or 1 })
				end
				-- трещина бежит дальше кулака: воздух лопается ещё и ещё, всё дальше
				for i = 1, LOW and 1 or 2 do
					local q = p + d * (6 + 9.5 * i) * s + UP * (1.8 + 0.8 * i) * s
					Rift.star(Rift.behind(q), (13 - 3 * i) * s, { tint = BLUE, life = 0.9, snap = 0.36, panes = 9, push = d * 50, floor = g.Y + 0.4, wait = 0.055 * i })
				end
				Rift.rays(p + d * 1.5 * s, 13 * s, LOW and 6 or 16)
				Lev.drops(p + d * 2 * s, LOW and 6 or 22, { dir = d, speed = 80 * s ^ 0.5, up = 20, size = 1.1 * s, r = s, floor = g.Y + 0.3, life = 0.9 })
				Swell.rocks(g + d * 3 * s + UP * 0.6, tint, stuff, { n = LOW and 6 or 18, r = 2.4 * s, speed = 50, size = 1.35 * s, slab = 0.35, life = 1.4, open = stage })
				Swell.dust(g + d * 6 * s, LOW and 3 or 7, 3 * s, 24, 3.4 * s, tint)
			end
			Rift.floor(g, 20 * s, { n = LOW and 9 or 15, life = 2, wide = 0.75, hole = 0.2, tint = BLUE })
			Swell.dust(g, LOW and 5 or 10, 4 * s, 20, 2.6 * s, tint)
			kit.light(g + UP * 5, LAMP, 56, 5, 0.45)
			jolt(1.5, g)
			if focus then
				task.delay(0.03, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.12)
				end)
				Cine.punch(15)
				Cine.hold(8, 0.6)
				Cine.quake(stage and 1 or 0.7, 0.7)
			end
			Fx.heroSound(heroId, "c4", g)
			-- ЗЕМЛЕТРЯСЕНИЕ: ещё три толчка вслед за ударом, каждый глуше
			for i = 1, 3 do
				when(0.26 * i, function()
					if quiet() then
						return
					end
					Swell.dust(g, LOW and 3 or 8, (5 + 4 * i) * s, 14, 2.4 * s, tint)
					Fx.heroSound(heroId, "b3", g, 1 - 0.08 * i)
					jolt(0.95 - 0.2 * i, g)
					if not stage then
						shove(g, rig, 4 - i, LOW and 3 or 6, 48)
					end
				end)
			end
			if not stage then
				shove(g, rig, 7, LOW and 4 or 6, 54)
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
			local span = S.TsuHit - S.TsuRise
			local loop, list = Fx.heroLoop(heroId, "r4", g0), nil
			local spit, ys = 0, {}
			Forms.act(span, { { give = function()
				if list and alive(rig) and not quiet() then
					list.fall(0.7)
				elseif list then
					list.drop()
				end
				Fx.fadeLoop(loop, 0.4)
			end } }, function(t, _, dt)
				if not alive(rig) then
					return true
				end
				if quiet() then
					return
				end
				list = list or Lev.twins(2)
				local go = S.tsuGo(t)
				local up = ss(0, 0.8, t / span)
				local h = 27 * (1 + 0.1 * go)
				list.step(dt, 0.05 + 0.95 * up, 0.3 + 2.7 * ss(0.3, 0.95, t / span))
				local far = W * 1.25 * (1 - go) + h * 0.66
				spit -= dt
				for i = 1, 2 do
					local x = i == 1 and -1 or 1
					local p = g0 + across * x * far + fwd * 9 -- чуть впереди героя: сзади стоит камера
					local gp = kit.ground(p + UP * 6, 30) or p
					ys[i] = ys[i] and ys[i] + (gp.Y - ys[i]) * math.min(1, dt * 8) or gp.Y
					local at = V(p.X, ys[i] - 0.4, p.Z)
					local cf = CFrame.lookAt(at, at - across * x)
					list.put(i, cf, h, 27 * 0.55)
					if spit <= 0 then
						Lev.drops(list.lip(i, rng:NextNumber(-0.7, 0.7)), 2, { dir = -across * x, speed = 16, up = 9, size = 0.9, floor = at.Y + 0.5, life = 0.8 })
						Lev.mist(at - across * x * h * 0.5 + fwd * h * rng:NextNumber(-1, 1) + UP, 1, 0, 2.6, 0.8)
					end
				end
				if spit <= 0 then
					spit = LOW and 0.3 or 0.12
				end
				if go > 0.3 then
					jolt(0.05 + 0.4 * go, g0)
				end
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
			Lev.crash(g + flatDir(crash.d) * 6, crash.r * 2, { axis = across or V(1, 0, 0), long = 32, wide = 0.5, life = 1.4, surf = crash.r * 1.7, away = flatDir(g - eye()) })
			Lev.blast(g, crash.r * 3.2, { life = 0.9, mist = 3 })
			rig.gust = 1.4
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
