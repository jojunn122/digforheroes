-- КОЛОКОЛ TOLM. Общая мысль всех четырёх ударов: сначала тишина, потом звон.
-- toll: колокол из звука летит устьем вперёд, за ним в воздухе остаются кольца. breath: проскочил, песок завис, линия зазвенела позже.
-- answer: накрылся призрачным колоколом, ждёт и отвечает ударом вокруг. valley: тонкая линия, тишина, земля раскрывается, как книга.
-- Время берём из SkillShapes (Toll*, HushT, Answer*, Valley*), позы в Dances. Формы: FxTollMesh (knell, knellrim, tollcut, page, pagerim).
return function(Fx, part, lib)
	local Toll = {}
	local kit, Forms, Light, Cine, Drop = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Swell = Fx.Swell
	local ground, flatDir, alive, lie = lib.ground, lib.flatDir, lib.alive, lib.lie
	local hold, when, ss, over = Swell.hold, Swell.when, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local CREAM, GOLD, AMBER = hex("FFF3D6"), hex("FFC766"), hex("E8952E")
	local SAND, DUNE, SHADE, NIGHT = hex("E3C48C"), hex("B08C54"), hex("1C120C"), hex("20140E")
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local rng = Random.new()
	local casts = {}

	local function few(n)
		return LOW and math.ceil(n * 0.4) or n
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function look(p, d)
		return CFrame.lookAt(p, p + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or UP)
	end
	-- плоскость кольца поперёк d
	local function across(p, d)
		return look(p, d) * ANG(PI / 2, 0, 0)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 1e4, 0)
	end
	-- устье настоящего колокола в руке
	local function mouth(rig, far)
		local h = rig.frames.handR
		return h and (h * CF(0, 0, -(far or 3) * rig.scale)).Position or rig.frames.root.Position + V(0, 3, 0)
	end
	-- ПРИЗРАЧНЫЙ КОЛОКОЛ: прозрачная стенка и яркие пояса. cf: середина, вперёд смотрит устье. r: радиус устья, l: длина
	local function knell(tr)
		local a, b = hold("knell1", AMBER, NEON, tr or 0.72), hold("knellrim1", CREAM, NEON, 0)
		return { a, b }, function(cf, r, l, fade, rim)
			local size = V(r * 2, r * 2, l)
			Forms.put(a, cf, size)
			Forms.put(b, cf, size)
			Forms.fade(a, math.clamp(fade or 0.72, 0, 1))
			Forms.fade(b, math.clamp(rim or 0, 0, 1))
		end
	end
	local MOUTH_DOWN = ANG(-PI / 2, 0, 0)
	-- песчаная пыль веером
	local function sand(p, v, size, life, wait)
		Forms.puff(p, v, size, rng:NextNumber() < 0.4 and DUNE or SAND, { life = life or rng:NextNumber(0.6, 1), tr = 0.12, up = 1.2, wait = wait })
	end
	-- крупинки: светятся или из земли
	local function grit(p, v, size, life, lit)
		Forms.fling(lit and "needle" or "cobble" .. rng:NextInteger(1, 3), p, v, lit and V(size * 0.35, size * 0.35, size * 3) or size, lit and GOLD or SAND,
			{ mat = lit and NEON or SMOOTH, g = lit and 10 or 60, life = life, cf = lit and v.Magnitude > 0.1 and look(p, v.Unit) or nil, spin = lit and 0.001 or 10, drag = lit and 2 or 0.6 })
	end
	local function boom(p, k, focus, stop)
		Fx.addShake(0.5 * k, p)
		Fx.addGlow(0.22 * k, p)
		kit.light(p + V(0, 2, 0), GOLD, 26, 5 * k, 0.45)
		if focus then
			Cine.punch(4 * k)
			if stop then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			end
		end
	end
	local READY, FIRE = {}, {}

	---------------------------------------------------------------------------
	-- AMBER TOLL
	function READY.toll(c, shapes, wind, heroId, focus)
		local rig = c.rig
		-- песок с земли всасывает в устье, пока он тянет колокол назад
		local n = few(16)
		local list, info = {}, {}
		for i = 1, n do
			list[i] = hold("needle", i % 3 == 0 and CREAM or GOLD, NEON)
			local a = i * 2.4
			info[i] = { p = c.feet + round(a) * rng:NextNumber(3, 8) + V(0, rng:NextNumber(0.2, 1.2), 0), at = rng:NextNumber(0, 0.45), a = a }
		end
		Forms.act(wind, list, function(_, k)
			if not alive(rig) then
				return true
			end
			local m = mouth(rig, 2.9)
			for i, h in ipairs(list) do
				local e = info[i]
				local u = math.clamp((k - e.at) / 0.5, 0, 1)
				local q = u * u
				local p = e.p:Lerp(m, q) + V(0, math.sin(q * PI) * 1.6, 0) + round(e.a + 1.6) * math.sin(q * PI) * 1.4
				local d = m - p
				local w = 0.16 * math.sin(u * PI)
				Forms.put(h, d.Magnitude > 0.05 and look(p, d.Unit) or CF(p), V(w, w, 0.5 + 2.4 * u))
			end
		end)
		-- устье дрожит светом
		local ring = Light.hoop("solid", { bright = 1.6 })
		Forms.act(wind - 0.02, { ring }, function(t, k)
			local h = rig.frames.handR
			if not alive(rig) or not h then
				return true
			end
			Light.putHoop(ring, h * CF(0, 0, -3.1 * rig.scale) * ANG(PI / 2, 0, 0), (0.95 + 0.12 * math.sin(t * 70) * k) * rig.scale, 0.05 + 0.16 * k, GOLD, 1 - k)
		end)
		if focus then
			Cine.night(0.5, wind + 0.5, NIGHT)
			Cine.hold(-3, wind)
		end
	end
	function FIRE.toll(shapes, c, heroId, focus)
		local s, last = shapes[1], shapes[#shapes]
		local a, d, far, R = s.a, s.d, s.far, s.r
		local fly = S.tollFly(far)
		local steep = d.Y < -0.75
		-- почти вровень с полом колокол идёт чуть выше, чтобы не тонуть в нём
		local lift = V(0, steep and 0 or 1.6 * (1 - math.min(1, math.abs(d.Y) * 1.6)), 0)
		local start = c and alive(c.rig) and mouth(c.rig, 3) or a
		local function at(u)
			return (a + d * (steep and 1 or 3)):Lerp(last.a, u) + lift
		end
		local long = R * 2.5
		local list, set = knell(0.62)
		local heart = Light.board("glow", { bright = 1.3 })
		list[3] = heart
		Forms.act(fly + 0.5, list, function(t)
			local u = math.min(1, t / fly)
			local after = math.max(0, t - fly)
			local grow = 0.35 + 0.65 * over(ss(0, 0.13, t))
			local q = 1 - (1 - math.min(1, after / 0.5)) ^ 3
			local r = R * grow * (1 + 0.85 * q)
			-- в конце колокол качнулся на месте и разошёлся звоном
			local sway = 0.16 * math.sin(after * 30) * math.exp(-after * 7)
			local cf = look(at(u):Lerp(start, (1 - ss(0, 0.06, t)) * 0.8), d) * ANG(sway, 0, t * 5) * CF(0, 0, -1.2 * q)
			set(cf, r, long * grow * (1 - 0.55 * q), 0.62 + 0.38 * q ^ 0.7, ss(0.25, 1, q))
			Light.show(heart, cf * V(0, 0, long * 0.1), R * 1.7 * grow * (1 - q), AMBER, 0.35 + 0.5 * q)
		end)
		-- кольца звука остаются висеть за ним
		local n = LOW and 4 or 8
		for i = 1, n do
			local u = (i - 0.5) / n
			local p = at(u)
			Light.ripple(across(p, d), R * 0.75, R * (1.25 + 0.35 * u), 0.42, i % 2 == 0 and GOLD or CREAM, 0.42 + 0.14 * u, { wait = fly * u })
			when(fly * u, function()
				local g = ground(p)
				if math.abs(g.Y - p.Y) > R + 5 then
					return
				end
				local side = V(-d.Z, 0, d.X)
				local color, mat = kit.stuff(g)
				for _, k in { -1, 1 } do
					sand(g + side * k * R * 0.7 + V(0, 0.5, 0), side * k * 11 + flatDir(d) * 8, 2.2 + 1.2 * u, 0.75)
					if not LOW then
						Forms.fling("cobble" .. rng:NextInteger(1, 3), g + side * k * R * 0.5, side * k * rng:NextNumber(6, 12) + V(0, rng:NextNumber(14, 26), 0), rng:NextNumber(0.5, 1.1), Swell.shade(color), { mat = mat, floor = g.Y + 0.2 })
					end
				end
			end)
		end
		for i = 1, few(10) do
			local o = round(i * 2.4) * R * 0.8
			local side = look(Vector3.zero, d)
			grit(start + side * V(o.X, o.Z, 0), d * rng:NextNumber(80, 150), rng:NextNumber(0.35, 0.6), rng:NextNumber(0.18, 0.32), true)
		end
		if c and alive(c.rig) then
			Light.flare(start, 5.5, GOLD, 0.2)
			for i = -2, 2 do
				sand(c.feet + V(0, 0.4, 0), ANG(0, i * 0.5, 0) * flatDir(d) * -13, steep and 1.3 or 2.2, 0.7)
			end
		end
		boom(a, 0.55, focus)
		-- ЗВОН
		when(fly + 0.02, function()
			local p = at(1)
			local g = ground(p)
			local near = math.abs(g.Y - p.Y) < R * 2.2
			local color, mat = kit.stuff(g)
			Light.flare(p, 11, GOLD, 0.28)
			for i = 1, 3 do
				Light.ripple(across(p - d * (i - 1) * 1.2, d), R * 0.7, last.r * (1.15 + 0.3 * i), 0.75 - 0.15 * i, i == 2 and CREAM or GOLD, 0.42 + 0.08 * i, { wait = 0.05 * (i - 1) })
			end
			if near then
				local base = lie(g, 1.2)
				Light.ripple(function()
					return CF(base.p + V(0, 0.35, 0))
				end, R * 0.5, last.r * 1.5, 0.6, AMBER, 0.55)
				Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(16), r = R * 0.6, speed = 24, size = 1.15, slab = 0.2, open = true })
				for i = 1, few(9) do
					local o = round(i / few(9) * TAU)
					sand(g + o * R * 0.7 + V(0, 0.8, 0), o * 17, 3.4, 0.95)
				end
				Forms.cracks(g, 7, last.r * 0.9, 1.1, SHADE, AMBER)
			end
			for i = 1, few(16) do
				grit(p, (rng:NextUnitVector() + d * 0.4) * rng:NextNumber(26, 58), rng:NextNumber(0.3, 0.55), rng:NextNumber(0.3, 0.5), true)
			end
			Fx.heroSound(heroId, "h1", p)
			boom(p, 1, focus, 0.045)
		end)
	end

	---------------------------------------------------------------------------
	-- HELD BREATH
	function READY.breath(c, shapes, wind, heroId, focus)
		local rig = c.rig
		-- звук уходит: кольцо у ног сжимается, пыль ползёт к нему
		local base = lie(c.feet, wind + 0.1)
		local ring = Light.hoop("solid", { bright = 1.4 })
		Forms.act(wind, { ring }, function(_, k)
			Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), 7.5 * (1 - k * k) + 0.6, 0.12 + 0.2 * k, k > 0.8 and CREAM or AMBER, 0.75 - 0.7 * k)
		end)
		for i = 1, few(7) do
			local o = round(i / few(7) * TAU)
			sand(c.feet + o * 6 + V(0, 0.4, 0), o * -10, 1.6, 0.5, 0.05)
		end
		if focus then
			Cine.night(0.52, wind + S.HushT, NIGHT)
			Cine.hold(-4, wind)
		end
	end
	function FIRE.breath(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, R = c and c.rig, s.d, s.r
		local from = s.a
		local run = math.max(0.08, (s.b - s.a).Magnitude / 140)
		local q = S.HushT
		local steep = d.Y < -0.6
		-- пыль веером назад из-под ног
		local foot = c and c.feet or ground(from)
		for i = -3, 3 do
			sand(foot + V(0, 0.5, 0), ANG(0, i * 0.32, 0) * flatDir(d) * -rng:NextNumber(14, 24), 2.6, 0.8)
		end
		Light.ripple(across(from, d), 1, R * 1.3, 0.5, CREAM, 0.3)
		-- песочные силуэты стоят там, где он пробежал, и осыпаются вместе с ударом
		for i = 0, 2 do
			when(0.012 + run * 0.42 * i, function()
				if not rig or not alive(rig) then
					return
				end
				for _, b in rig:body() do
					if b.Size.X * b.Size.Y * b.Size.Z < (LOW and 0.4 or 0.14) * rig.scale ^ 3 then
						continue
					end
					local g = kit.shade(b, i == 1 and SAND or DUNE, 0.35 + 0.1 * i)
					g.Material = SMOOTH
					local at, size, drift = g.CFrame, g.Size, rng:NextNumber(0.6, 1.4)
					local left = q - 0.012 - run * 0.42 * i
					Forms.act(left + 0.3, { { give = function()
						g:Destroy()
					end } }, function(t)
						local u = ss(left, left + 0.28, t)
						if u > 0 then
							g.CFrame, g.Size = at + V(0, -2.4 * drift * u * u, 0), size * (1 - 0.8 * u)
							g.Transparency = 0.35 + 0.65 * u
						end
					end)
				end
			end)
		end
		-- ТИШИНА: тёмная нить по пути и песчинки, которые висят и не падают
		local function path()
			if not rig or not alive(rig) then
				return s.b
			end
			local far = (rig.frames.root * V(0, 3 * rig.scale, 0) - from):Dot(d)
			return far > 4 and from + d * far or s.b
		end
		local dark, thread = hold("tollcut1", SHADE, SMOOTH), Light.line("solid", { bright = 1.5 })
		local grains, info = {}, {}
		for i = 1, few(26) do
			grains[i] = hold("cobble" .. i % 3 + 1, i % 4 == 0 and GOLD or SAND, i % 4 == 0 and NEON or SMOOTH)
			local side = look(Vector3.zero, d)
			info[i] = { u = (i + rng:NextNumber(-0.4, 0.4)) / few(26), o = side * V(rng:NextNumber(-1, 1) * R * 0.75, rng:NextNumber(-0.7, 0.9) * R * 0.7, 0), z = rng:NextNumber(0.16, 0.42), w = rng:NextUnitVector() }
		end
		local all = { dark, thread }
		for _, h in grains do
			table.insert(all, h)
		end
		local a0, b0 = from, nil
		Forms.act(q + 0.55, all, function(t)
			b0 = t < q and path() or b0 or path()
			local len = (b0 - a0).Magnitude
			local go = math.min(1, t / run)
			local calm = t < q
			if calm then
				local tense = ss(q - 0.14, q, t)
				Forms.put(dark, look(a0, d), V(1.2, 0.5 + 0.5 * tense + 0.12 * math.sin(t * 90) * tense, len * go))
				Light.put(thread, a0, a0 + d * len * go, 0.05, 0.05 + 0.1 * tense, CREAM, 0.8, 0.25 * (1 - tense))
			else
				Forms.put(dark, HIDE, Vector3.one)
				Light.off(thread)
			end
			for i, h in ipairs(grains) do
				local e = info[i]
				local seen = ss(e.u * run, e.u * run + 0.05, t)
				local u = math.max(0, t - q - e.u * 0.05)
				local out = e.o.Magnitude > 0.05 and e.o.Unit or UP
				local p = a0 + d * len * e.u + e.o + out * 30 * u * math.exp(-u * 2) + V(0, u > 0 and 6 * u - 34 * u * u or 0, 0)
				local z = e.z * seen * (1 - ss(0.3, 0.52, u)) + 0.001
				Forms.put(h, CF(p) * ANG(e.w.X * 6 + u * 9, e.w.Y * 6, u * 7), Vector3.one * z)
			end
		end)
		boom(from, 0.4, focus)
		-- ЗВОН: линия вспыхнула вся разом
		when(q, function()
			local b = path()
			local len = (b - a0).Magnitude
			local across_ = look(a0 - d * 1.5, d)
			-- сердце: узкая белая линза, она вспыхнула и схлопнулась в нить
			local core, shell = hold("tollcut1", CREAM, NEON), hold("tollcut1", GOLD, NEON, 0.6)
			Forms.act(0.4, { core, shell }, function(t)
				local open = over(ss(0, 0.06, t)) * (1 - ss(0.08, 0.36, t))
				Forms.put(core, across_, V(2.5 + 6 * open, 0.25 + R * 0.55 * open, len + 3))
				Forms.put(shell, across_, V(4 + 14 * open, 0.3 + R * 1.15 * open, len + 4))
				Forms.fade(shell, 0.55 + 0.45 * ss(0.05, 0.34, t))
			end)
			-- два лепестка расходятся от неё в стороны, между ними остаётся пустой коридор
			for _, k in { -1, 1 } do
				local wing, edge = hold("tollcut1", AMBER, NEON, 0.35), hold("tollcut1", CREAM, NEON)
				local long = k > 0 and 1 or 0.86
				Forms.act(0.5, { wing, edge }, function(t)
					local go = 1 - (1 - math.min(1, t / 0.5)) ^ 3
					local cf = across_ * CF(k * (0.4 + R * (steep and 0.7 or 1.15) * go), 0.4 * go, -len * (1 - long) * 0.5) * ANG(0, 0, k * -0.5 * go)
					local tall = R * (0.5 + 0.9 * go) * (steep and 0.6 or 1)
					Forms.put(wing, cf, V(5 * (1 - go) + 0.6, tall, len * long + 3))
					Forms.put(edge, cf * CF(k * 0.25, 0, 0), V(3.5 * (1 - go) + 0.3, tall * 0.8 * (1 - go * 0.6), len * long + 2))
					Forms.fade(wing, 0.35 + 0.65 * ss(0.1, 0.5, t))
					Forms.fade(edge, ss(0.12, 0.42, t))
				end)
			end
			for i = 1, LOW and 3 or 5 do
				local u = (i - 0.5) / (LOW and 3 or 5)
				Light.ripple(across(a0 + d * len * u, d), R * 0.4, R * (1.35 + 0.25 * (i % 2)), 0.55, i % 2 == 0 and CREAM or GOLD, 0.42, { wait = 0.035 * i })
			end
			local side = V(-flatDir(d).Z, 0, flatDir(d).X)
			for i = 1, LOW and 3 or 6 do
				local g = ground(a0 + d * len * (i - 0.5) / (LOW and 3 or 6))
				local color, mat = kit.stuff(g)
				for _, k in { -1, 1 } do
					sand(g + side * k * 1.4 + V(0, 0.6, 0), side * k * rng:NextNumber(14, 22) + V(0, 3, 0), 2.7, 0.85, 0.02 * i)
					Forms.fling("flag" .. rng:NextInteger(1, 3), g + side * k * 1.6, side * k * rng:NextNumber(9, 17) + V(0, rng:NextNumber(12, 24), 0), V(1.6, 0.6, 1.4) * rng:NextNumber(0.6, 1.2), Swell.shade(color), { mat = mat, floor = g.Y + 0.2, life = 1.1 })
				end
			end
			if rig and alive(rig) then
				Light.flare(function()
					return alive(rig) and mouth(rig, 2.4) or b
				end, 6, GOLD, 0.24)
			end
			Fx.heroSound(heroId, "h2", (a0 + b) / 2)
			boom((a0 + b) / 2, 0.95, focus, 0.05)
		end)
	end

	---------------------------------------------------------------------------
	-- QUIET ANSWER
	-- hit: по колоколу ударили, пока он закрыт
	function READY.answer(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local base = lie(c.feet, wind + 3)
		c.base = base
		local r0, l0 = 4.6 * k, 8.4 * k
		local over_ = wind + S.AnswerAt
		local R = shapes[1].r
		-- колокол из света падает на него сверху и закрывает
		local list, set = knell(0.8)
		c.ring = 0 -- дрожь стенки от удара по ней
		Forms.act(over_ + 0.42, list, function(t, _, dt)
			if t < over_ and not alive(rig) then
				return true
			end
			c.ring = math.max(0, c.ring - dt * 3)
			local fall = 1 - ss(wind * 0.35, wind, t) ^ 2
			local out = math.max(0, t - over_)
			local q = 1 - (1 - math.min(1, out / 0.42)) ^ 3
			local tense = ss(over_ - 0.3, over_, t)
			local shiver = (0.05 * tense + 0.14 * c.ring) * math.sin(t * 95)
			local r, l = r0 * (1 - 0.05 * tense) + (R * 1.25 - r0) * q, l0 * (1 - 0.6 * q)
			local cf = CF(base.p + V(0, l / 2 + fall * 9 * k + 0.1, 0)) * ANG(shiver, t * 0.5, 0) * MOUTH_DOWN
			local born = ss(wind * 0.2, wind * 0.7, t)
			set(cf, r + 0.25 * c.ring * math.sin(t * 60), l, 1 - (0.2 + 0.16 * tense + 0.3 * c.ring) * born * (1 - q), 1 - born * (1 - q ^ 2) * (0.55 + 0.45 * math.max(tense, c.ring)))
		end)
		when(wind, function()
			if not alive(rig) then
				return
			end
			Fx.heroSound(heroId, "g3", base.p)
			Light.ripple(function()
				return CF(base.p + V(0, 0.3, 0))
			end, r0, r0 * 1.5, 0.3, AMBER, 0.4)
			for i = 1, few(10) do
				local o = round(i / few(10) * TAU)
				sand(base.p + o * r0 + V(0, 0.4, 0), o * 9, 1.8, 0.7)
			end
			Fx.addShake(0.25, base.p)
		end)
		-- тишина: пыль вокруг повисла, тонкое кольцо дрожит на полу
		local n = few(24)
		local dust, info = {}, {}
		for i = 1, n do
			dust[i] = hold("cobble" .. i % 3 + 1, i % 5 == 0 and GOLD or SAND, i % 5 == 0 and NEON or SMOOTH)
			info[i] = { d = round(i * 2.4), r = r0 * rng:NextNumber(1.15, 2.1), y = rng:NextNumber(0.6, 6.5), z = rng:NextNumber(0.14, 0.4), a = i }
		end
		local ring = Light.hoop("solid", { bright = 1.4 })
		table.insert(dust, ring)
		Forms.act(over_ + 0.5 - wind * 0.6, dust, function(t)
			t += wind * 0.6
			if not alive(rig) then
				return true
			end
			local out = math.max(0, t - over_)
			local rise = ss(wind * 0.6, wind + 0.15, t)
			for i = 1, n do
				local e = info[i]
				local p = base.p + e.d * (e.r + 46 * out) + V(0, e.y * rise + 5 * out, 0)
				local z = e.z * rise * (1 - ss(0.2, 0.45, out)) + 0.001
				if (eye() - p).Magnitude < 5 then
					z = 0.001
				end
				Forms.put(dust[i], CF(p) * ANG(e.a, e.a * 2 + out * 9, out * 6), Vector3.one * z)
			end
			local tense = ss(wind, over_, t)
			if out > 0 then
				Light.off(ring)
			else
				Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), r0 * (1.75 - 0.6 * tense) + 0.1 * math.sin(t * 80) * tense, 0.06 + 0.16 * tense, tense > 0.8 and CREAM or GOLD, 0.7 - 0.6 * tense)
			end
		end, wind * 0.6)
		if focus then
			Cine.night(0.56, over_, NIGHT)
			Cine.hold(-5, over_ - 0.02)
		end
	end
	function FIRE.answer(shapes, c, heroId, focus)
		local s, wave = shapes[1], shapes[2]
		local q = S.AnswerAt
		when(q, function()
			local g = c and c.base and c.base.p or ground(s.a)
			local color, mat = kit.stuff(g)
			local loud = c and c.answered -- его ударили: ответ громче, лишние кольца и столб света
			local base = lie(g, 1.4)
			local function floor(y)
				return function()
					return CF(base.p + V(0, y, 0))
				end
			end
			-- звон уходит кольцами: по полу и двумя поясами в воздухе
			Light.ripple(floor(0.35), 2, wave.r * 1.05, 1, GOLD, 0.6)
			Light.ripple(floor(0.45), 1, s.r * 1.1, 0.5, CREAM, 0.45, { wait = 0.05 })
			Light.ripple(floor(3.2), 2, s.r * 1.25, 0.5, CREAM, 0.5)
			Light.ripple(floor(6), 1.5, s.r, 0.34, GOLD, 0.55, { wait = 0.06 })
			Light.ripple(floor(0.4), 2, wave.r * 0.95, 0.7, AMBER, 0.6, { wait = S.AnswerLag })
			-- земля подпрыгивает следом за кольцом
			Swell.run({ at = g, rows = LOW and 2 or 3, life = 0.75, rig = c and c.rig, tall = 9, clear = true, rim = 0.35, pale = 0.5, move = function(col, t)
				local x = col.far - 44 * t
				local u = t - col.far / 44
				if u < -0.06 or u > 0.4 then
					return 0, 0
				end
				local h = 2.6 * math.exp(-(x / (x > 0 and 2.6 or 5)) ^ 2) * (1 - ss(0.5, 0.75, t))
				return h, 0.05 * h
			end })
			for i = 1, few(18) do
				local o = round((i + rng:NextNumber(-0.3, 0.3)) / few(18) * TAU)
				local lens = flatDir(eye() - g)
				sand(g + o * 5 + V(0, 0.8, 0), o * rng:NextNumber(24, 34), o:Dot(lens) > 0.5 and 1.8 or 3.6, 1)
			end
			Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(18), r = 5, speed = 23, size = 1.1, slab = 0.25, open = true })
			for i = 1, few(20) do
				local o = round(i * 2.4)
				grit(g + o * 4 + V(0, rng:NextNumber(1, 6), 0), o * rng:NextNumber(40, 75), rng:NextNumber(0.35, 0.6), rng:NextNumber(0.25, 0.45), true)
			end
			Forms.cracks(g, 9, s.r * 0.8, 1.2, SHADE, AMBER)
			Light.flare(g + V(0, 3.4, 0), loud and 14 or 9, loud and CREAM or GOLD, 0.26)
			if loud then
				Swell.rays(g, few(16), 4, 20, 0.5, GOLD)
				for i = 1, 3 do
					Light.ripple(floor(1.5 + 2.4 * i), 2, s.r * (1.7 - 0.25 * i), 0.7, i == 2 and CREAM or GOLD, 0.55, { wait = 0.04 * i })
				end
			end
			Fx.heroSound(heroId, "h3", g)
			boom(g, loud and 1.4 or 1.1, focus, 0.05)
		end)
	end
	-- по закрытому колоколу ударили: стенка вспыхнула и задрожала. from: откуда били
	function Toll.guarded(rig, from)
		for _, c in casts do
			if c.rig == rig and c.kind == "answer" and c.base then
				c.ring, c.answered = 1, true
				local d = from and flatDir(from - c.base.p) or V(0, 0, -1)
				local p = c.base.p + d * 4.2 + V(0, 3.4, 0)
				Light.flare(p, 5, CREAM, 0.22)
				Light.ripple(across(p, d), 0.4, 3.2, 0.3, GOLD, 0.35)
				Fx.heroSound(c.heroId, "k3", p)
			end
		end
	end

	---------------------------------------------------------------------------
	-- VALLEY OF THE LAST BELL
	function READY.valley(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local feet = c.feet
		-- огромный колокол проступает над ним и вместе с замахом рушится в клинок
		local high = math.min(kit.room(feet + V(0, 6, 0), 26) + 6, 13.5 * k)
		local list, set = knell(1)
		local top = feet + V(0, high, 0) + c.dir * 1.5
		Forms.act(wind + 0.02, list, function(t)
			if not alive(rig) then
				return true
			end
			local born = ss(0.12, wind * 0.75, t)
			local fall = math.clamp((t - (wind - 0.1)) / 0.1, 0, 1) ^ 2
			local r, l = 5.4 * k * (0.7 + 0.3 * born) * (1 - 0.9 * fall), 9.5 * k * (0.7 + 0.3 * born) * (1 - 0.5 * fall)
			local sway = 0.13 * math.sin(t * 5.2) * born
			local p = top:Lerp(mouth(rig, 2.4), fall)
			set(CF(p) * CFrame.lookAt(Vector3.zero, c.dir).Rotation * ANG(sway, 0, 0) * MOUTH_DOWN, r, l, 1 - 0.28 * born, 1 - 0.95 * born)
		end)
		-- песок поднимается с земли столбиками
		local n = few(22)
		local lines, info = {}, {}
		for i = 1, n do
			lines[i] = hold("needle", i % 3 == 0 and CREAM or (i % 3 == 1 and GOLD or SAND), NEON)
			info[i] = { p = feet + round(i * 2.4) * rng:NextNumber(3.2, 11), at = rng:NextNumber(0, 0.5), v = rng:NextNumber(7, 14), l = rng:NextNumber(1, 2.6) }
		end
		Forms.act(wind, lines, function(t, q)
			for i, h in ipairs(lines) do
				local e = info[i]
				local u = math.max(0, t - e.at)
				local w = 0.13 * ss(0, 0.1, u) * (1 - ss(0.86, 1, q))
				Forms.put(h, look(e.p + V(0, u * e.v, 0), UP), V(w, w, e.l))
			end
		end)
		for i = 1, few(8) do
			local o = round(i / few(8) * TAU)
			sand(feet + o * 7 + V(0, 0.4, 0), o * -6 + V(0, 2, 0), 2, 0.9, 0.1 + 0.05 * i)
		end
		if focus then
			Cine.night(0.5, wind + S.ValleyOpen + 0.06, NIGHT)
			Cine.hold(5, wind + 0.1)
		end
	end
	function FIRE.valley(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, far, R = c and c.rig, s.d, s.far, shapes[2].r
		local f = c and c.dir or flatDir(d)
		if V(d.X, 0, d.Z).Magnitude > 0.3 then
			f = flatDir(d)
		end
		local side = V(-f.Z, 0, f.X)
		local feet = c and c.feet or ground(s.a)
		local T, RUN = S.ValleyOpen, S.ValleyRun
		-- где идёт линия: вперёд от ног до конца удара. Бьёт вниз: через точку под прицелом, вокруг героя
		local flatLen = far * V(d.X, 0, d.Z).Magnitude
		local steep = flatLen < 14
		local from, len = 3, flatLen - 3
		if steep then
			from, len = -9, 24
		end
		local N = LOW and 6 or 10
		local step = len / N
		local spots = {}
		for i = 1, N do
			local p = feet + f * (from + step * (i - 0.5))
			-- земля под точкой линии: удар наискосок спускается вместе с ямой
			local y = steep and feet.Y or feet.Y + (from + step * (i - 0.5)) / math.max(1, flatLen) * far * d.Y
			local g = kit.ground(V(p.X, math.max(y, feet.Y - 20) + 7, p.Z), 26) or V(p.X, feet.Y, p.Z)
			local color, mat = kit.stuff(g + V(0, 0.5, 0))
			spots[i] = { base = lie(g, T + 2.6), color = color, mat = mat, far = steep and math.abs(i - 0.5 - 9 / step) * step / 14 or (i - 0.5) / N, hero = (V(g.X, 0, g.Z) - V(feet.X, 0, feet.Z)).Magnitude }
		end
		local function spine(u) -- точка линии, u от 0 до 1
			local x = math.clamp(u * N + 0.5, 1, N)
			local i = math.min(N - 1, math.floor(x))
			local a, b = spots[i].base.p, spots[i + 1].base.p
			local p = a:Lerp(b, x - i)
			local want = feet + f * (from + len * u)
			return V(want.X, p.Y, want.Z)
		end
		-- ЛИНИЯ: пробежала и осталась. До раскрытия больше ничего не происходит
		local list = {}
		for i = 1, N do
			list[i] = Light.line("solid", { bright = 1.7, z = 0.2 })
			list[N + i] = Light.line("glow", { bright = 1 })
		end
		Forms.act(T + 0.9, list, function(t)
			local run = ss(0, 0.09, t)
			local hush = ss(0.1, T, t)
			local gone = ss(T + 0.45, T + 0.9, t)
			for i = 1, N do
				local a, b = (i - 1) / N, math.min(i / N, run)
				if b <= a then
					Light.off(list[i])
					Light.off(list[N + i])
				else
					local p, q = spine(a) + V(0, 0.25, 0), spine(b) + V(0, 0.25, 0)
					local w = (0.5 - 0.26 * hush + 0.05 * math.sin(t * 120 + i) * hush) * (1 - gone)
					Light.put(list[i], p, q, w, w, CREAM, 0.05)
					Light.put(list[N + i], p, q, 4.5 * (1 - hush * 0.6), 4.5 * (1 - hush * 0.6), AMBER, 0.35 + 0.3 * hush)
				end
			end
		end)
		local tip = spine(0) + V(0, 0.6, 0) -- сюда воткнулся колокол
		Light.flare(tip, 7, GOLD, 0.22)
		for i = 1, few(8) do
			sand(tip, ANG(0, i / few(8) * TAU, 0) * f * 9, 1.8, 0.6)
		end
		boom(tip, 0.6, focus, 0.03)
		if focus then
			Cine.hold(-4, T - 0.04)
		end
		-- песчинки над линией замерли
		local n = few(26)
		local grains, info = {}, {}
		for i = 1, n do
			grains[i] = hold("cobble" .. i % 3 + 1, i % 4 == 0 and GOLD or SAND, i % 4 == 0 and NEON or SMOOTH)
			info[i] = { u = (i - 0.5) / n, x = rng:NextNumber(-4, 4), y = rng:NextNumber(0.8, 5), z = rng:NextNumber(0.15, 0.42) }
		end
		Forms.act(T + 0.8, grains, function(t)
			for i, h in ipairs(grains) do
				local e = info[i]
				local u = math.max(0, t - T - RUN * e.u)
				local p = spine(e.u) + side * (e.x + (e.x > 0 and 34 or -34) * u) + V(0, e.y * ss(0, 0.16, t) + 16 * u - 30 * u * u, 0)
				Forms.put(h, CF(p) * ANG(i + u * 8, i * 2, u * 5), Vector3.one * (e.z * ss(0.02, 0.12, t) * (1 - ss(0.25, 0.5, u)) + 0.001))
			end
		end)

		-- ЗЕМЛЯ РАСКРЫВАЕТСЯ: плиты с двух сторон встают, как страницы, посередине остаётся пустая линия
		local wide = R * 1.5
		for i, e in spots do
			local at = T + RUN * e.far
			when(at, function()
				local p = e.base.p
				if e.hero < 3 then
					return -- под самим героем земля цела
				end
				for q, k in { -1, 1 } do
					local id = (i + q) % 3 + 1
					local slab, rim = hold("page" .. id, e.color, e.mat), hold("pagerim" .. id, i % 2 == 0 and GOLD or CREAM, NEON)
					local tall = 0.92 + rng:NextNumber(-0.14, 0.2)
					local size = V(wide * rng:NextNumber(0.9, 1.25), 9, step * 1.2)
					local face = CFrame.fromMatrix(Vector3.zero, side * k, UP, (side * k):Cross(UP))
					local wob = rng:NextNumber(0, 6)
					Forms.act(1.6, { slab, rim }, function(t)
						local open = over(ss(0, 0.17, t))
						local fall = ss(0.95, 1.5, t) ^ 2
						local a = tall * open + 0.025 * math.sin(t * 60 + wob) * math.exp(-t * 6) + 0.55 * fall
						local cf = CF(e.base.p + side * k * (0.75 + 0.5 * open) + V(0, -0.4 * open - 5.5 * fall, 0)) * face * ANG(0, 0, a)
						if (eye() - cf * V(size.X * 0.5, 0, 0)).Magnitude < 9 then
							cf = HIDE -- плита встала прямо у камеры: закрыла бы весь экран
						end
						Forms.put(slab, cf, size * (1 - 0.35 * fall))
						Forms.put(rim, cf, V(size.X, size.Y, size.Z) * (1 - 0.35 * fall))
						Forms.fade(rim, ss(0.75, 1.45, t))
					end)
					-- за плитами уходит песчаный вал и летят камни
					for _ = 1, LOW and 1 or 2 do
						sand(p + side * k * wide * rng:NextNumber(0.7, 1.2) + f * rng:NextNumber(-0.6, 0.6) * step + V(0, rng:NextNumber(0.4, 2), 0), side * k * rng:NextNumber(10, 34) + f * rng:NextNumber(-7, 7) + V(0, rng:NextNumber(2, 11), 0), rng:NextNumber(1.1, 2.9), rng:NextNumber(0.6, 1.1), rng:NextNumber(0.04, 0.14))
					end
					if not LOW or i % 2 == 0 then
						Forms.fling("cobble" .. rng:NextInteger(1, 3), p + side * k * 3, side * k * rng:NextNumber(12, 24) + V(0, rng:NextNumber(20, 38), 0), rng:NextNumber(0.8, 1.9), Swell.shade(e.color), { mat = e.mat, floor = p.Y + 0.2, life = 1.4 })
						Forms.fling("flag" .. rng:NextInteger(1, 3), p + side * k * 2, side * k * rng:NextNumber(8, 16) + V(0, rng:NextNumber(24, 40), 0), V(2, 0.8, 1.7) * rng:NextNumber(0.6, 1.1), Swell.shade(e.color), { mat = e.mat, floor = p.Y + 0.2, life = 1.4 })
					end
				end
				local seam = Light.line("glow", { bright = 1.7 })
				Forms.act(1.35, { seam }, function(t)
					local k = over(ss(0, 0.16, t)) * (1 - ss(0.8, 1.35, t))
					Light.put(seam, e.base.p - f * step * 0.75 + V(0, 0.5, 0), e.base.p + f * step * 0.75 + V(0, 0.5, 0), 9 * k + 0.05, 9 * k + 0.05, AMBER, 0.12 + 0.5 * ss(0.5, 1.35, t))
				end)
				-- свет встаёт из щели
				local beam = { Light.line("glow", { bright = 1.5 }), Light.line("solid", { bright = 1.6 }) }
				local high = rng:NextNumber(12, 20)
				Forms.act(0.7, beam, function(t, q)
					local h = high * (1 - (1 - math.min(1, t / 0.2)) ^ 3)
					Light.put(beam[1], e.base.p, e.base.p + V(0, h, 0), step * 2.4 * (1 - 0.5 * q), step * 0.9, AMBER, 0.15 + 0.85 * q, 1)
					Light.put(beam[2], e.base.p, e.base.p + V(0, h * 0.8, 0), 0.4 * (1 - q), 0.04, CREAM, 0.1 + 0.9 * q, 1)
				end)
				if i % 4 == 0 then
					Light.ripple(across(p + V(0, 2.5, 0), f), 2.5, R * (1.5 + 0.5 * e.far), 0.5, i % 8 == 0 and CREAM or GOLD, 0.4)
				end
				Fx.addShake(0.3, p)
			end)
		end
		when(T, function()
			Fx.heroSound(heroId, "h4", spine(0.4))
			boom(spine(0.35), 1.2, focus, 0.05)
			if steep then
				Swell.rays(feet + f * 3, few(12), 4, 16, 0.5, GOLD)
			end
		end)
		-- в конце линии один раз бьёт большой колокол
		when(T + RUN, function()
			local p = steep and spine(0.55) + V(0, 4, 0) or spine(1) + V(0, 4.5, 0)
			local go = steep and -UP or f
			local bell, set = knell(0.5)
			Forms.act(0.6, bell, function(t)
				local q = 1 - (1 - math.min(1, t / 0.6)) ^ 3
				set(look(p + go * 3 * q, go) * ANG(0.12 * math.sin(t * 34) * math.exp(-t * 6), 0, t * 2), R * (0.9 + 1.3 * q), R * 2.8 * (0.7 + 0.2 * q), 0.5 + 0.5 * q, ss(0.3, 1, q))
			end)
			Light.flare(p, 12, GOLD, 0.3)
			for i = 1, 3 do
				Light.ripple(across(p, go), R * 0.7, R * (1.6 + 0.6 * i), 0.8 - 0.16 * i, i == 2 and CREAM or GOLD, 0.45 + 0.1 * i, { wait = 0.05 * i })
			end
			boom(p, 0.7, focus)
		end)
	end

	---------------------------------------------------------------------------
	function Toll.swing(rig, kind, shapes, wind, heroId, focus)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local dir = flatDir(s.d or stand.LookVector)
		if s.d and V(s.d.X, 0, s.d.Z).Magnitude < 0.12 then
			dir = flatDir(stand.LookVector) -- бьёт под себя: смотрит, куда смотрел
		end
		local c = { rig = rig, kind = kind, heroId = heroId, t0 = os.clock(), dir = dir, feet = ground(stand.Position + V(0, 1, 0)) }
		casts[shapes] = c
		rig:dance(kind, wind, dir, s.d and s.d.Y or 0)
		READY[kind](c, shapes, wind, heroId, focus)
	end
	function Toll.burst(shapes, kind, heroId, focus)
		FIRE[kind](shapes, casts[shapes], heroId, focus)
	end
	function Toll.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > 6 then
				casts[shapes] = nil
			end
		end
	end
	Fx.Toll = Toll
	return Toll
end
