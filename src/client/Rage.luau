-- ПРОБУЖДЕНИЕ KORRAG (кнопка G, «Red Reckoning»). Порядок, время и энергия по ролику владельца (2026-12-31), облик и броня свои: он обрастает камнем, камень раскалён изнутри.
-- wake: всё, что живёт на самом герое (глаза, пасть, трещины, каменная броня, пламя на мече). Каждый кадр считается из времени t, поэтому на 30 и на 240 FPS одно и то же.
-- roar, power, volt, strike: крик, взрыв силы, молния, главный удар. Их зовут и катсцена (RageScene), и мир: остальные игроки видят пробуждение без камеры.
-- Время в SkillShapes (S.Rage), поза в Dances (reckon), формы FxRageMesh, FxRageRingMesh, FxRageStoneMesh, FxRageLandMesh.
-- КАЧЕСТВО: пять уровней (Q). Сам выбирает по устройству и по тому, успевает ли компьютер. Меняет только мелочь: искры, камни, дым, вторые молнии. Время, поза, камера и главные эффекты одинаковы всегда.
return function(Fx, part, lib)
	local Rage = {}
	local kit, Forms, Light, Cine, Swell = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine, Fx.Swell
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Dusk = require(script.Parent.Dusk)(Fx, lib, Swell, { "FFE6E0", "FF2436", "3A050B" })
	local T = S.Rage
	local ground, flatDir, alive = lib.ground, lib.flatDir, lib.alive
	local hold, when, ss, over = Swell.hold, Swell.when, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH, SLATE = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Slate
	local WHITE, CREAM, RED, DEEP, INK = Color3.new(1, 1, 1), hex("FFE6E0"), hex("FF2436"), hex("8E0A18"), hex("0A0406")
	local FIRE, GOLD, DUST = hex("FF7A22"), hex("FFC36A"), hex("5A5254")
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local sin, cos, max, min, clamp = math.sin, math.cos, math.max, math.min, math.clamp
	local LOW = kit.QUALITY < 1
	local rng = Random.new()

	---------------------------------------------------------------------------
	-- КАЧЕСТВО
	Rage.Names = { "LOW", "MEDIUM", "HIGH", "ULTRA", "CINEMATIC" }
	local Q = { 0.3, 0.5, 0.75, 1, 1.3 } -- доля мелочи
	local level, slow, quick = LOW and 1.4 or 4, 0, 0
	-- ось поменяли плавно: доля между уровнями тоже считается. Зовётся каждый кадр катсцены
	function Rage.adapt(dt)
		if dt <= 0 then
			return
		end
		slow = slow * 0.9 + (dt > 1 / 38 and 0.1 or 0)
		quick = quick * 0.98 + (dt < 1 / 100 and 0.02 or 0)
		if slow > 0.6 then
			level = max(1, level - 2.5 * dt)
		elseif quick > 0.9 then
			level = min(LOW and 2 or 5, level + 0.4 * dt)
		end
	end
	function Rage.level()
		return level
	end
	local function few(n)
		local i = clamp(math.floor(level), 1, 4)
		local k = Q[i] + (Q[i + 1] - Q[i]) * clamp(level - i, 0, 1)
		return max(1, math.ceil(n * k))
	end
	Rage.few = few

	local function eye()
		local cam = workspace.CurrentCamera
		local cf = cam and cam.CFrame
		return cf and cf.Position or V(0, 1e4, 0)
	end
	local function out3(k)
		return 1 - (1 - clamp(k, 0, 1)) ^ 3
	end
	local function round(a)
		return V(cos(a), 0, sin(a))
	end
	-- форма лицом к камере, её +Y вдоль up
	local function facing(p, up)
		local z = eye() - p
		z = z.Magnitude > 0.05 and z.Unit or Vector3.zAxis
		local y = up - z * up:Dot(z)
		y = y.Magnitude > 0.05 and y.Unit or Vector3.xAxis
		return CFrame.fromMatrix(p, y:Cross(z).Unit, y, z)
	end
	local function set(h, cf, size, tr)
		if h then
			if tr >= 0.99 then
				Forms.put(h, HIDE, Vector3.one)
			else
				Forms.put(h, cf, size)
			end
			Forms.fade(h, clamp(tr, 0, 1))
		end
	end
	Rage.facing, Rage.set = facing, set
	-- форма с краской в вершинах: белый её не меняет. Из брусков (без Mesh API) красим сами
	local function hot(name)
		return Forms.solid(name) and WHITE or RED
	end

	---------------------------------------------------------------------------
	-- ВСЁ, ЧТО НА ГЕРОЕ. o.double: копия скина игрока (её красим тоже). o.calm: в мире, без пасти и трещин на лице
	-- o.pure: только глаза, пасть и красный цвет. Огонь рисует Blaze
	function Rage.wake(rig, o)
		o = o or {}
		local W, all, s = {}, {}, rig.scale
		local function own(h)
			table.insert(all, h)
			return h
		end
		local function at(j) -- у скина настоящие части тела стоят чуть иначе, чем у модели
			return rig.bare and rig.G and rig.G[j] or rig.frames[j]
		end
		local bare = rig.bare
		local eyes, wisps, flames, soots = {}, {}, {}, {}
		for i = 1, 2 do
			eyes[i] = { own(hold("rageeye1", CREAM, NEON, 1)), own(hold("rageeye1", RED, NEON, 1)), own(Light.board("glow", { bright = 1.6, z = 0.5 })) }
			for k = 1, o.pure and 0 or LOW and 1 or 2 do
				table.insert(wisps, { h = own(hold("ragewisp1", hot("ragewisp1"), NEON, 1)), side = i == 1 and -1 or 1, k = k })
			end
		end
		local mouth, upper, lower = own(hold("ragemouth1", hex("2A0508"), SMOOTH, 1)), own(hold("rageteeth1", hex("E9DED2"), SMOOTH, 1)), own(hold("rageteeth1", hex("D8CABC"), SMOOTH, 1))
		local throat = own(Light.board("glow", { bright = 1.3, z = 0.3 }))
		-- пламя на мече: каждый язык рождается на клинке, поднимается, вытягивается и тает, за ним следующий
		for i = 1, o.pure and 0 or LOW and 9 or 16 do
			flames[i] = { h = own(hold("rageflame" .. i % 3 + 1, hot("rageflame1"), NEON, 1)), u = 0.06 + 0.92 * ((i * 0.618) % 1), ph = (i * 0.382) % 1, z = 0.7 + 0.6 * ((i * 0.271) % 1) }
		end
		for i = 1, o.pure and 0 or LOW and 1 or 4 do -- чёрные языки сзади: от них пламя глубже
			soots[i] = { h = own(hold("rageflame" .. (i + 1) % 3 + 1, INK, SMOOTH, 1)), u = 0.3 + 0.66 * ((i * 0.618) % 1), ph = (i * 0.47) % 1, z = 1.05 }
		end
		-- чёрно-алые языки с плеч и головы
		local aura = {}
		for i = 1, o.pure and 0 or LOW and 3 or 8 do
			aura[i] = { h = own(hold("rageflame" .. i % 3 + 1, i % 2 == 0 and INK or hot("rageflame1"), i % 2 == 0 and SMOOTH or NEON, 1)), a = i / (LOW and 3 or 8) * TAU, ph = (i * 0.618) % 1 }
		end
		local vein, heat = own(Light.line("solid", { bright = 1.6, z = 0.15 })), own(Light.line("glow", { bright = 1.3 }))
		-- кожа темнеет и краснеет постепенно. Краска у сетки в вершинах, цвет детали на неё умножается
		local skins = {}
		if o.double then
			for _, p in o.double.parts do
				if p.Transparency < 1 then
					table.insert(skins, { p, p.Color, p.Color:Lerp(hex("8E1218"), 0.8) }) -- одежду ещё видно
				end
			end
		end
		if bare then -- камни и руны на мече
			for i, p in rig.parts do
				if p.Material == NEON and p.Transparency < 1 then
					table.insert(skins, { p, p.Color, RED })
				end
			end
		else
			for i, p in rig.parts do
				if p.Material == SMOOTH and p.Transparency < 1 then
					local j = rig.joints[i]
					local flesh = j:find("arm") or j:find("fore") or j:find("fist") or j == "torso" or j == "head"
					table.insert(skins, { p, p.Color, flesh and hex("D23A34") or hex("A8343A") })
				elseif p.Material == NEON and p.Transparency < 1 then
					table.insert(skins, { p, p.Color, RED }) -- камни и руны на мече
				elseif p.Material == Enum.Material.Metal and p.Transparency < 1 and rig.joints[i] ~= "handR" then
					table.insert(skins, { p, p.Color, hex("9A3438") }) -- железо брони
				end
			end
		end
		local tone, last, swift = -1, nil, V(0, 0, 0)

		-- точка на клинке: u 0 у гарды, 1 у острия
		function W.blade(u, lift)
			local h = rig.frames.handR
			return h and (h * CF(0, (lift or 0) * s, -(0.75 + 4.0 * u) * s)).Position
		end
		function W.tint(k)
			if math.abs(k - tone) < 0.01 and k ~= 0 then
				return
			end
			tone = k
			for _, e in skins do
				if e[1].Parent then
					e[1].Color = e[2]:Lerp(e[3], k)
				end
			end
		end
		-- t: секунды от нажатия. at: застыть на этом месте сцены (ярость в мире), left: 1..0, сколько осталось силы
		function W.step(t, dt, at_, left)
			local q = at_ or t
			local head, torso = at("head"), at("torso")
			if not head or not torso then
				return
			end
			local gone = left or 1 - ss(T.all - 0.05, T.all + 0.35, q)
			-- ГЛАЗА: искра, разгорелись, дальше дышат
			local lit = ss(T.eye, T.eye + 0.28, q) * gone
			local beat = 1 + 0.12 * sin(t * 21) + 0.07 * sin(t * 37)
			local face = bare and -0.63 or -0.655
			for i, e in eyes do
				local x = (i == 1 and -1 or 1) * (bare and 0.23 or 0.27)
				local spot = head * CF(x * s, (bare and 0.1 or -0.13) * s, face * s)
				local flip = i == 1 and ANG(0, PI, 0) or CF()
				set(e[1], spot * flip, V(0.27, 0.27 * lit, 0.5) * s, 1 - lit)
				set(e[2], spot * CF(0, 0, 0.012 * s) * flip, V(0.38, 0.44 * lit, 0.42) * s, 1 - 0.85 * lit)
				local seen = head.LookVector:Dot((eye() - spot.Position).Unit)
				Light.show(e[3], spot.Position + head.LookVector * 0.08 * s, (0.9 + 0.5 * ss(T.roar, T.roar + 0.2, q)) * s * beat, RED, 1 - 0.62 * lit * ss(-0.1, 0.3, seen), 0, 1.5)
			end
			for _, e in wisps do
				local x = e.side * (bare and 0.33 or 0.4)
				local p = (head * CF(x * s, (bare and 0.12 or -0.1) * s, (face + 0.04) * s)).Position
				local ph = (t * 2.3 + e.k * 0.5 + (e.side > 0 and 0.2 or 0)) % 1
				local out = head.RightVector * e.side + UP * (0.45 + 0.2 * sin(t * 5 + e.k)) - head.LookVector * 0.5
				local cf = facing(p, UP)
				local a = math.atan2(out:Dot(cf.UpVector), out:Dot(cf.RightVector))
				local l = (0.6 + 0.5 * ph) * s * lit * (e.k == 1 and 1 or 0.65)
				set(e.h, cf * ANG(0, 0, a) * ANG(e.side > 0 and 0 or PI, 0, 0), V(l, l * (0.9 + 0.25 * sin(t * 13 + e.k * 2)), l * 0.5) + Vector3.one * 0.01, 1 - lit * (1 - 0.75 * ss(0.55, 1, ph)))
			end
			-- ПАСТЬ: крик в начале и оскал перед замахом
			local open = 0
			for _, e in { { T.eye + 0.22, T.roar, 0.4 }, { T.roar, T.shape, 1 }, { 7.3, 8.0, 0.34 }, { 8.0, T.hit + 0.3, 0.8 } } do
				open = max(open, e[3] * ss(e[1], e[1] + 0.14, q) * (1 - ss(e[2] - 0.05, e[2] + 0.25, q)))
			end
			open *= 1 + 0.06 * sin(t * 47)
			local jaw = head * CF(0, (bare and -0.24 or -0.52) * s, (bare and -0.6 or -0.74) * s)
			local shown = open > 0.03 and 0 or 1
			set(mouth, jaw * CF(0, -0.12 * open * s, 0), V(0.5 + 0.06 * open, 0.12 + 0.36 * open, 0.5) * s, shown)
			set(upper, jaw * CF(0, (-0.12 * open + 0.05 + 0.15 * open) * s, -0.055 * s), V(0.46, 0.34, 0.5) * s, shown)
			set(lower, jaw * CF(0, (-0.12 * open - 0.05 - 0.15 * open) * s, -0.05 * s) * ANG(0, 0, PI), V(0.42, 0.3, 0.5) * s, shown)
			Light.show(throat, jaw.Position, 0.8 * open * s, RED, 1 - 0.35 * open * lit)

			-- ТЕЛО: вся модель становится красной (слово владельца: просто перекрасить). Каменной брони, рогов и трещин больше нет
			local body = ss(T.burst + 0.1, T.proud, q) * gone
			W.tint(body)
			-- МЕЧ ГОРИТ
			local burn = gone * ss(T.proud - 0.45, T.proud + 0.1, q) * (1 - ss(T.hit + 0.05, T.hit + 0.35, q))
			local rich = burn * (1 + 0.55 * ss(T.lift, T.held, q))
			local a, b = W.blade(0), W.blade(1)
			if a and b and not o.pure then
				local now = b
				if last and dt and dt > 0 then
					swift = swift:Lerp((now - last) / dt, 1 - math.exp(-18 * dt))
				end
				last = now
				local drift = UP * 1.5 - swift * (0.05 / s)
				drift = drift.Magnitude > 0.05 and drift.Unit or UP
				for _, list in { flames, soots } do
					for i, e in list do
						local ph = (t * (1.55 + 0.35 * (i % 3)) + e.ph) % 1
						local grow = ss(0, 0.3, ph) * (1 - 0.25 * ph)
						local z = (list == soots and 2.0 or 1.6) * e.z * s * rich * grow
						local p = a:Lerp(b, e.u) + drift * (0.1 + 0.5 * ph) * s
						local lean = facing(p, drift + (b - a).Unit * 0.35 * sin(i * 2.4)) * ANG(0, 0, 0.22 * sin(t * 7 + i * 1.9))
						set(e.h, lean * CF(0, 0, list == soots and -0.2 * s or 0.03 * i), V(z * (i % 2 == 0 and -0.85 or 0.85), z, z * 0.6), burn < 0.02 and 1 or 0.04 + 0.96 * ss(0.62, 1, ph) + 0.5 * (1 - burn))
					end
				end
				Light.put(vein, a, b, 0.16 * burn * s, 0.05 * s * burn, CREAM, 0.35, 0.1)
				Light.put(heat, a, b, 1.7 * rich * s, 1.4 * rich * s, RED, 0.62, 0.5)
			end
			-- АУРА: языки с плеч и головы, пока он меняется и пока копит удар
			local rise = gone * max(ss(T.shape, T.armor, q) * (1 - ss(T.proud, T.proud + 0.6, q)), 0.55 * ss(T.proud, T.proud + 0.5, q)) * (1 - ss(T.hit - 0.1, T.hit, q))
			for i, e in aura do
				local ph = (t * 1.3 + e.ph) % 1
				local d = round(e.a + 0.5 * sin(t + i))
				local p = torso.Position + (d * 0.95 + UP * (0.55 + 0.4 * sin(i * 2.1))) * s + (UP * 1.1 * ph + d * 0.3 * ph) * s
				local back = ss(-0.2, 0.5, d:Dot(flatDir(eye() - torso.Position))) -- спереди почти нет: не закрывают тело
				local z = 1.6 * s * rise * ss(0, 0.3, ph) * (1 - 0.8 * back)
				set(e.h, facing(p, UP + d * 0.5) * CF(0, 0, -0.35 * s), V(z * (i % 2 == 0 and -0.7 or 0.7), z, z * 0.5) + Vector3.one * 0.01, rise < 0.02 and 1 or 0.25 + 0.75 * ss(0.5, 1, ph))
			end
		end
		function W.drop()
			if W.gone then
				return
			end
			W.gone = true
			W.tint(0)
			for _, h in all do
				Forms.give(h)
			end
		end
		return W
	end

	---------------------------------------------------------------------------
	-- ИСКРЫ длинными иглами из точки. o: up (доля вверх), life, g, size, color, flat
	local function sparks(p, n, speed, o)
		o = o or {}
		for i = 1, few(n) do
			local d = rng:NextUnitVector()
			d = V(d.X, o.up and math.abs(d.Y) * o.up + 0.1 or d.Y, d.Z).Unit
			local v = d * speed * rng:NextNumber(0.35, 1.1)
			local l = (o.size or 1) * rng:NextNumber(0.6, 1.5)
			Forms.fling("needle", p + d * (o.r or 1) * rng:NextNumber(0.5, 1.5), v, V(0.09 * (o.size or 1), 0.09 * (o.size or 1), l), i % 4 == 0 and CREAM or i % 3 == 0 and GOLD or hex("FF5A3A"), { mat = NEON, g = o.g or 6, drag = o.drag or 1.4, life = (o.life or 0.9) * rng:NextNumber(0.6, 1.3), spin = 0.001, cf = CFrame.lookAt(Vector3.zero, d, math.abs(d.Y) > 0.95 and Vector3.xAxis or UP) })
		end
	end
	Rage.sparks = sparks
	-- ОБРУЧ: name у сетки, радиус r0 -> r1 вокруг at(), высота y0 -> y1. o: life, wait, thick, color, mat, spin, tilt
	local function hoop(name, at, r0, r1, y0, y1, o)
		o = o or {}
		local h, dark = hold(name, o.color or hot(name), o.mat or NEON, 1), o.dark and hold(name, INK, SMOOTH, 1) or nil
		local turn, tilt = rng:NextNumber(0, TAU), o.tilt or 0
		Forms.act(o.life or 1, { h, dark }, function(t, k)
			local go = o.even and k or 1 - (1 - k) ^ 2.2
			local r = r0 + (r1 - r0) * go
			local cf = CF(at() + V(0, y0 + (y1 - y0) * go, 0)) * ANG(tilt * cos(turn), turn + (o.spin or 2) * t, tilt * sin(turn))
			local thin = (o.thick or 1) * (1 - 0.7 * ss(0.45, 1, k))
			local tr = (o.tr or 0) + (1 - (o.tr or 0)) * max(ss(o.fade or 0.55, 1, k), 1 - ss(0, 0.08, k))
			set(h, cf, V(r, r * thin, r), tr)
			set(dark, cf * ANG(0, 0.5 + 0.4 * t, 0), V(r * 1.03, r * thin * 1.25, r * 1.03), min(1, tr + 0.08))
		end, o.wait)
	end
	Rage.hoop = hoop
	-- МОЛНИЯ с неба или поперёк кадра: жила, ореол и вспышка в туче, у земли второй удар
	function Rage.volt(a, b, o)
		o = o or {}
		local life = o.life or 0.34
		Dusk.bolt(a, b, { life = life, w = o.w or 0.8 })
		if level > 2.4 and not o.lean then
			Dusk.bolt(a, b, { life = life * 0.6, w = (o.w or 0.8) * 1.3, wait = 0.07 })
		end
		local cloud, foot = Light.board("glow", { bright = 1.4 }), Light.board("glow", { bright = 1.3 })
		local l = (b - a).Magnitude
		Forms.act(life * 1.5, { cloud, foot }, function(t, k)
			local seen = (1 - k) * (0.75 + 0.25 * sin(t * 90))
			Light.show(cloud, a, l * (o.cloud or 1.5), RED, 1 - 0.7 * seen, 0, 1.7)
			Light.show(foot, b, l * 0.5, RED, 1 - 0.5 * seen, 0, 1.6)
		end)
	end

	-- КРИК: чёрная паутина силы расходится за головой, от лица летят искры
	function Rage.roar(rig, till)
		local s = rig.scale
		local a, b, glow = hold("rageveil1", INK, SMOOTH, 1), hold("rageveil1", RED, NEON, 1), Light.board("glow", { bright = 1.5, z = -1 })
		Forms.act(till, { a, b, glow }, function(t, k)
			local head = rig.frames.head
			if not head then
				return true
			end
			local p = head.Position
			local away = (p - eye())
			away = away.Magnitude > 0.1 and away.Unit or -Vector3.zAxis
			local r = (0.8 + 3.2 * over(ss(0, 0.4, k)) + 1.6 * ss(0.62, 1, k) ^ 2) * s
			local tr = max(1 - ss(0, 0.15, k), ss(0.72, 0.92, k))
			local cf = facing(p + away * 0.9 * s, UP)
			set(a, cf * ANG(0, 0, 0.12 * sin(t * 9)), V(r, r * 0.9, r), tr)
			set(b, cf * CF(0, 0, -0.5 * s) * ANG(0, 0, 0.03 + 0.12 * sin(t * 9)), V(r * 1.03, r * 0.94, r), max(tr, 0.45 + 0.3 * math.abs(sin(t * 31))))
			Light.show(glow, p + away * 1.4 * s, r * 2.4, RED, 1 - 0.6 * (1 - tr))
		end)
		for i = 0, 5 do
			when(0.06 * i + 0.05, function()
				local head = rig.frames.head
				if head then
					sparks(head.Position, 7, 13 * s, { g = 0, size = 0.45 * s, r = 0.9 * s, life = 0.5, drag = 0.4 })
				end
			end)
		end
	end

	-- ВЗРЫВ СИЛЫ: сфера с горящим краем, веер чёрных шипов, обручи, вырванная земля. at(): где герой
	function Rage.power(rig, at, o)
		o = o or {}
		local s = rig.scale
		local g = at()
		local color, mat = o.color or kit.stuff(g), o.mat or select(2, kit.stuff(g))
		-- СФЕРА: раскалённый край лицом к камере, внутри мягкий свет
		local halo = Light.board("glow", { bright = 1.8, z = -1.5 })
		local rim, rim2, fill, core = hold("rageorb1", hot("rageorb1"), NEON, 1), not LOW and hold("rageorb1", RED, NEON, 1) or nil, Light.board("glow", { bright = 1.1, z = -2 }), Light.board("star", { bright = 1.8, z = 1 })
		Forms.act(0.85, { rim, fill, core, halo, rim2 }, function(t, k)
			local p = at() + V(0, 2.6 * s, 0)
			local r = (0.8 + 9.5 * out3(k * 1.15)) * s
			local tr = ss(0.45, 1, k)
			local cf = facing(p, UP)
			set(rim, cf * ANG(0, 0, 0.5 * t), V(r, r, r * 0.7), tr)
			set(rim2, cf * CF(0, 0, -0.2) * ANG(0, 0, 1.7 - 0.8 * t), V(r * 1.02, r * 1.02, r * 0.7), 0.3 + 0.7 * tr)
			Light.show(fill, p, r * 3, RED, 0.25 + 0.75 * k)
			Light.show(halo, p, min(r * 1.7, 9 * s), RED, 0.05 + 0.95 * ss(0.3, 1, k))
			Light.show(core, p, 4.5 * s * (1 - k) ^ 3, CREAM, k)
		end)
		-- ШИПЫ: выстрелили, стоят веером за спиной, втянулись
		local fan, dome = hold("ragespikes2", hot("ragespikes2"), NEON, 1), hold("ragespikes1", hot("ragespikes1"), NEON, 1)
		local turn = rng:NextNumber(0, TAU)
		Forms.act(1.5, { fan, dome }, function(t, k)
			local p = at() + V(0, 2.4 * s, 0)
			local away = -flatDir(eye() - p)
			local grow = over(ss(0, 0.14, t)) * (1 + 0.12 * k) * (1 - 0.35 * ss(0.6, 1, k))
			local shake = 0.02 * sin(t * 70)
			local tr = ss(0.68, 1, k)
			set(fan, facing(p + away * 1.2 * s, UP) * ANG(0, 0, shake), V(8.2, 8.2, 5) * s * grow + Vector3.one * 0.01, tr)
			set(dome, CF(p + away * 0.8 * s - V(0, 1.6 * s, 0)) * ANG(0, turn, shake), V(4.6, 6.4, 4.6) * s * grow + Vector3.one * 0.01, tr)
		end)
		sparks(g + V(0, 2.6 * s, 0), 70, 26 * s, { g = 3, size = 0.75 * s, r = 1.2 * s, life = 1.5, drag = 1.6 })
		when(0.12, function()
			sparks(g + V(0, 2 * s, 0), 34, 17 * s, { g = 2, up = 1.4, size = 0.6 * s, r = 2 * s, life = 1.9, drag = 1.2 })
		end)
		-- ОБРУЧИ: дымный взлетает вверх, чёрно-алые крутятся на уровне пояса
		local ash = o.ash or hex("A89EA0")
		hoop("ragehoop2", at, 1.5 * s, 9 * s, 2.2 * s, 5.6 * s, { life = 1.15, wait = 0.14, thick = 1.2, color = ash, mat = SMOOTH, tr = 0.35, spin = 1.2, tilt = 0.05 })
		hoop("ragehoop1", at, 2 * s, 10 * s, 1.5 * s, 1.1 * s, { life = 1.5, wait = 0.24, thick = 0.38, dark = true, spin = 2.6, tilt = 0.05, fade = 0.6 })
		if level > 2 then
			hoop("ragehoop1", at, 1.5 * s, 7 * s, 3 * s, 3.7 * s, { life = 1.3, wait = 0.42, thick = 0.3, dark = true, spin = -2.2, tilt = -0.07, fade = 0.6 })
		end
		-- ЗЕМЛЯ
		Dusk.web(g, 6.5 * s, { red = true, life = 1.7, run = 0.16, hot = function(t)
			return 1 - 0.8 * ss(0.7, 1.8, t)
		end })
		Dusk.tiles(g, 8 * s, { color = color, lift = 3.2 * s, hang = 0.55, out = 1.4 * s, hero = g, blast = 5, lens = 0.95, run = 0.1 })
		-- камни взлетели и висят в силе, потом опадают
		for i = 1, few(34) do
			local d = round(i * 2.4)
			local z = rng:NextNumber(0.18, 0.62) * s
			Forms.fling((i % 3 == 0 and "flag" or "cobble") .. i % 3 + 1, g + d * rng:NextNumber(1.6, 5.5) * s, (d * rng:NextNumber(2, 7) + UP * rng:NextNumber(6, 15)) * s, z, Swell.shade(color), { mat = mat, g = 9 * s, drag = 1.1, life = rng:NextNumber(1.3, 2.3), spin = 5, floor = g.Y + 0.1 })
		end
		Rage.smoke(g, 16, 5 * s, 3 * s, 1.7, o.dust or DUST, 9)
		for i = 1, few(3) do
			local d = round(turn + i * 2.2)
			Dusk.bolt(g + d * 1.5 * s + V(0, 4 * s, 0), g + d * 7 * s, { life = 0.4, w = 0.7, wait = 0.05 * i })
		end
		Fx.addShake(1, g)
		Fx.addGlow(0.35, g)
		kit.light(g + V(0, 4 * s, 0), RED, 58, 7, 0.9)
	end
	-- КЛУБ ДЫМА картинкой лицом к камере: цвет не зависит от ночи вокруг. p, v: место и скорость, size -> size2
	local function puff(p, v, size, size2, life, color, tr, wait)
		local h = Light.card("smoke")
		local cell, pick, turn = 256, rng:NextInteger(0, 11), rng:NextNumber(-0.5, 0.5)
		for i, f in h.faces do
			f.m.ImageRectOffset, f.m.ImageRectSize = Vector2.new((pick % 4 + (i == 1 and 1 or 0)) * cell, pick // 4 * cell), Vector2.new(i == 1 and -cell or cell, cell)
		end
		Forms.act(life, { h }, function(_, k, dt)
			v *= 1 - min(0.9, 2.2 * dt)
			p += v * dt
			local z = size + (size2 - size) * out3(k)
			local near = 1 - ss(size2 * 0.4, size2 * 0.9, (eye() - p).Magnitude) -- у самой камеры тает
			Light.putCard(h, facing(p, UP) * ANG(0, 0, turn + 0.25 * k), z, z * 0.85, color, clamp((tr or 0.35) + near + (1 - (tr or 0.35)) * max(ss(0.4, 1, k), 1 - ss(0, 0.07, k)), 0, 1), 1)
		end, wait)
	end
	-- ДЫМ низко по земле кольцом. n клубов, r откуда, size, life
	function Rage.smoke(g, n, r, size, life, color, speed)
		n = few(n)
		local lens = flatDir(eye() - g)
		for i = 1, n do
			local d = round(i / n * TAU + rng:NextNumber(-0.2, 0.2))
			if d:Dot(lens) > 0.55 then
				continue -- перед камерой дым закрыл бы героя
			end
			puff(g + d * r * rng:NextNumber(0.7, 1.2) + V(0, size * 0.28, 0), d * (speed or 6) * rng:NextNumber(0.7, 1.5) + V(0, 1.6, 0), size * 0.6, size * rng:NextNumber(1.3, 2.1), life * rng:NextNumber(0.8, 1.2), color:Lerp(RED, rng:NextNumber(0.05, 0.3)), 0.4, rng:NextNumber(0, 0.08))
		end
	end

	-- СЛЕД ЗАМАХА: пылающая дуга за клинком, от верха до земли. turn: как далеко клинок прошёл
	function Rage.arc(rig, life)
		local s = rig.scale
		local a, b, c = hold("duskmoon1", hot("duskmoon1"), NEON, 1), hold("duskmoon1", INK, SMOOTH, 1), hold("duskarc1", CREAM, NEON, 1)
		Forms.act(life, { a, b, c }, function(t, k)
			local torso = rig.frames.torso
			local root = rig.frames.root
			if not torso or not root then
				return true
			end
			local p = torso.Position + V(0, 0.4 * s, 0)
			local go = out3(t / (life * 0.42))
			-- плоскость взмаха: вперёд и вверх. +X формы смотрит вперёд, +Y вверх
			local f = flatDir(root.LookVector)
			local cf = CFrame.fromMatrix(p, f, UP) * ANG(0, 0, 1.25 - 2.05 * go)
			local r = 5.4 * s * (0.9 + 0.12 * go)
			local tr = max(ss(0.4, 1, k), 1 - ss(0, 0.1, k))
			set(b, cf * ANG(0, 0, 0.14), V(r * 1.05, r * 1.05, r * 0.5), min(1, tr + 0.15))
			set(a, cf, V(r, r, r * 0.8), tr)
			set(c, cf * ANG(0, 0, -0.1), V(r * 0.98, r * 0.98, r * 0.8), min(1, tr + 0.1))
		end)
	end

	-- сюда заглядывает тест: в этот миг сцена ударила
	function Rage.struck() end
	-- ГЛАВНЫЙ УДАР. g: куда вошёл меч, R: насколько широко
	function Rage.strike(g, R, o)
		o = o or {}
		local color, mat = kit.stuff(g)
		color = o.color or color
		-- СТОЛБ до неба: ударил толстым, истончился в нитку
		local core, body, wide = Light.line("solid", { bright = 2, z = 0.4 }), Light.line("glow", { bright = 1.8, z = 0.2 }), Light.line("glow", { bright = 1.2 })
		local high = o.high or 80
		Forms.act(0.95, { core, body, wide }, function(t, k)
			local thin = (1 - ss(0.04, 0.42, t)) * 0.9 + 0.1 * (1 - ss(0.45, 0.95, t))
			local top = g + V(0, high * out3(t / 0.07), 0)
			Light.put(core, g - V(0, 1, 0), top, R * 0.17 * thin, R * 0.12 * thin, CREAM, 0, 0.15)
			Light.put(body, g - V(0, 1, 0), top, R * 0.55 * thin, R * 0.4 * thin, RED, 0, 0.2)
			Light.put(wide, g - V(0, 1, 0), g + V(0, high * 0.45, 0), R * 2.6 * thin, R * 1.5 * thin, RED, 0.25 + 0.6 * k, 1)
		end)
		-- ШИПЫ: чёрные копья с раскалённым нутром рвутся из земли
		local a, b, c = hold("ragespikes1", hot("ragespikes1"), NEON, 1), hold("ragespikes2", hot("ragespikes2"), NEON, 1), hold("ragespikes1", INK, SMOOTH, 1)
		local turn = rng:NextNumber(0, TAU)
		Forms.act(0.95, { a, b, c }, function(t, k)
			local grow = over(ss(0, 0.1, t)) * (1 + 0.1 * k)
			local tr = ss(0.42, 0.95, k)
			local away = -flatDir(eye() - g)
			set(a, CF(g) * ANG(0, turn, 0), V(R * 0.72, R * 0.85, R * 0.72) * grow + Vector3.one * 0.01, tr)
			set(c, CF(g) * ANG(0, turn + 1.3, 0), V(R * 0.8, R * 0.66, R * 0.8) * grow + Vector3.one * 0.01, tr)
			set(b, facing(g + away * R * 0.1, UP), V(R, R * 1.1, R * 0.6) * grow + Vector3.one * 0.01, min(1, tr + 0.05))
		end)
		-- КОЛЬЦА: горящий мазок над землёй уходит за край кадра, второй ниже
		local here = function()
			return g
		end
		-- до камеры кольцо не долетает: иначе оно закрыло бы кадр
		local reach = min(R * 1.5, max(R * 0.7, V(eye().X - g.X, 0, eye().Z - g.Z).Magnitude * 0.72))
		hoop("ragering1", here, R * 0.2, reach, 1.2, R * 0.5, { life = 0.85, thick = 0.8, spin = 1.1, tilt = 0.07, fade = 0.55 })
		hoop("ragehoop1", here, R * 0.15, reach * 0.8, 0.8, R * 0.24, { life = 0.75, wait = 0.04, thick = 0.4, spin = -0.9, tilt = -0.05, fade = 0.5 })
		hoop("ragehoop2", here, R * 0.3, reach * 1.1, 0.6, 1.5, { life = 1.1, wait = 0.1, thick = 0.9, color = hex("8A8082"), mat = SMOOTH, tr = 0.35, spin = 0.8 })
		-- ОГОНЬ у подножия и дымные столбы
		for i = 1, few(20) do -- огненные клубы
			local d = round(i * 2.4 + 1)
			local z = R * rng:NextNumber(0.2, 0.44)
			puff(g + d * R * rng:NextNumber(0.2, 0.55) + V(0, z * 0.35, 0), d * R * 0.35 + V(0, 4, 0), z * 0.4, z, rng:NextNumber(0.45, 0.8), i % 3 == 0 and hex("FFD27A") or hex("FF8A34"), 0.05, rng:NextNumber(0.02, 0.16))
		end
		for i = 1, few(10) do
			local d = round(i * 2.4)
			local p = g + d * R * rng:NextNumber(0.25, 0.62)
			local lick, z, wait = hold("lick" .. i % 3 + 1, i % 3 == 0 and GOLD or FIRE, NEON, 1), R * rng:NextNumber(0.07, 0.17), rng:NextNumber(0.05, 0.22)
			Forms.act(rng:NextNumber(0.7, 1.25), { lick }, function(t, k)
				local y = z * over(ss(0, 0.2, k)) * (1 - ss(0.35, 1, k)) * (1 + 0.15 * sin(t * 26 + i))
				set(lick, CF(p + d * 3 * k) * ANG(0, i + t, 0), V(z * 0.9 * (1 - 0.5 * k), y, z * 0.9 * (1 - 0.5 * k)) + Vector3.one * 0.01, ss(0.75, 1, k))
				Forms.paint(lick, (i % 3 == 0 and GOLD or FIRE):Lerp(hex("7A1408"), ss(0.3, 0.95, k)))
			end, wait)
		end
		sparks(g + V(0, 1, 0), 90, R * 2.4, { up = 1.8, g = 26, size = 1.25, r = 2, life = 1.35, drag = 1.1 })
		when(0.1, function()
			sparks(g + V(0, 2, 0), 40, R * 1.6, { up = 2.4, g = 16, size = 1, r = 3, life = 1.5, drag = 0.8 })
		end)
		-- ОБЛОМКИ: у каждого своя масса и своё вращение, у земли отскакивают
		local lens = flatDir(eye() - g)
		for i = 1, few(64) do
			local d = round(i * 2.4 + rng:NextNumber(-0.3, 0.3))
			local z = rng:NextNumber(0.5, 1) ^ 2.2 * R * 0.15
			local v = d * R * rng:NextNumber(0.35, 1.5) + UP * R * rng:NextNumber(0.9, 2.3) * (1.25 - 0.5 * z / (R * 0.15))
			if d:Dot(lens) > 0.75 then
				v *= 0.45
			end
			local slab = i % 4 == 0
			Forms.fling(slab and "flag" .. i % 3 + 1 or "cobble" .. i % 3 + 1, g + d * R * rng:NextNumber(0.06, 0.3) + V(0, 0.5, 0), v, slab and V(z * 1.5, z * 0.5, z * 1.3) or z, Swell.shade(color), { mat = mat, g = 46, drag = 0.35, life = rng:NextNumber(1.1, 2), spin = 13 - 8 * z / (R * 0.15), floor = g.Y + 0.1 })
		end
		Dusk.web(g, R * 0.8, { red = true, life = 1.3, run = 0.12, hot = function(t)
			return 0.75 - 0.7 * ss(0.15, 1, t)
		end })
		Dusk.tiles(g, R * 0.85, { color = color, lift = R * 0.3, hang = 0.22, out = 4, blast = 20, lens = 0.95 })
		Rage.smoke(g, 22, R * 0.45, R * 0.34, 1.7, o.dust or DUST, 13)
		for i = 0, few(5) do -- столб дыма посередине
			when(0.12 + 0.05 * i, function()
				puff(g + V(rng:NextNumber(-1.5, 1.5), R * 0.1 * i, rng:NextNumber(-1.5, 1.5)), V(rng:NextNumber(-2, 2), 15 + 4 * i, 0), R * 0.2, R * 0.55, 1.3, hex("5C5456"), 0.3)
			end)
		end
		for i = 1, few(5) do
			local d = round(turn + i * 1.7)
			if d:Dot(lens) > 0.1 then
				d = d - lens * 2 * d:Dot(lens) -- к камере не бьёт
			end
			Dusk.bolt(g + d * R * 0.3 + V(0, R * 0.6, 0), g + d * R * rng:NextNumber(0.8, 1.15), { life = 0.42, w = 0.8, wait = 0.05 * i })
		end
		Light.flare(g + V(0, 2, 0), R * 1.5, RED, 0.45)
		kit.light(g + V(0, 7, 0), RED, 60, 9, 0.8)
		Fx.addShake(o.focus == false and 0.9 or 1.7, g)
		Fx.addGlow(0.5, g)
	end

	---------------------------------------------------------------------------
	-- В МИРЕ: так его видят остальные игроки (и сам он, если в Roblox включено «меньше движения»)
	local casts = {}
	function Rage.swing(rig, kind, shapes, wind, heroId, focus, lite)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local d = shapes[1].d
		local dir = V(d.X, 0, d.Z).Magnitude < 0.12 and flatDir(stand.LookVector) or flatDir(d)
		rig:dance(kind, wind, dir, d.Y)
		local c = { t0 = os.clock(), rig = rig, feet = ground(stand.Position + V(0, 1, 0)) or stand.Position }
		casts[shapes] = c
		if lite then
			return -- у самого героя сейчас катсцена, в мире хватит удара
		end
		local function at()
			return rig.feetAt or c.feet
		end
		local W = Rage.wake(rig, {})
		Forms.act(T.all + 0.4, { { give = W.drop } }, function(t, _, dt)
			if not alive(rig) or rig.dancing == nil and t > 0.5 and t < T.hit then
				return true
			end
			W.step(t, dt)
		end)
		local function go(t, fn)
			when(t, function()
				if alive(rig) and not W.gone then
					fn()
				end
			end)
		end
		go(T.eye, function()
			Fx.heroSound(heroId, "eye5", at())
		end)
		go(T.roar, function()
			Rage.roar(rig, 0.62)
			Fx.heroSound(heroId, "roar5", at())
		end)
		go(T.burst, function()
			Rage.power(rig, at)
			Fx.heroSound(heroId, "burst5", at())
			if focus then
				Cine.punch(6)
			end
		end)
		go(T.armor, function()
			Fx.heroSound(heroId, "armor5", at())
		end)
		for i = 0, 5 do -- молнии рядом с ним: в шахте небо может быть закрыто, поэтому бьют из потолка
			go(T.proud + 0.7 * i, function()
				local o = round(i * 2.4) * 11 * rig.scale
				local foot = ground(at() + o + V(0, 6, 0)) or at() + o
				Rage.volt(foot + V(rng:NextNumber(-4, 4), min(26, kit.room(foot + V(0, 1, 0), 26)), 0), foot, { w = 0.7, lean = true, cloud = 0.7 })
				Fx.heroSound(heroId, "volt5", foot)
			end)
		end
		go(T.lift, function()
			Fx.heroSound(heroId, "lift5", at())
		end)
		go(T.coil, function()
			Fx.heroSound(heroId, "coil5", at())
		end)
		go(T.hit - 0.13, function()
			Rage.arc(rig, 0.42)
		end)
		if focus then
			Cine.night(0.55, T.all, hex("16080B"))
			Cine.hold(-6, T.hit)
		end
	end
	function Rage.burst(shapes, _, heroId, focus, lite)
		local a, R = shapes[1].a, shapes[#shapes].r
		when(S.RageHit, function()
			local g = ground(a + V(0, 8, 0), 26) or a
			if lite and Fx.Scene.active then
				return -- пока идёт катсцена, хозяин мира не видит: не рисуем
			end
			Rage.strike(g, R, { focus = focus })
			Fx.heroSound(heroId, "h5", g)
			if focus then
				Cine.punch(9)
				Cine.quake(1.2, 0.9)
			end
		end)
	end
	function Rage.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > T.all + 2 then
				casts[shapes] = nil
			end
		end
	end
	-- ЯРОСТЬ: после пробуждения он остаётся красным, глаза и меч горят, пока действует сила. get(): его модель сейчас, skin(): персонаж, если игрок в своём скине
	local angry = {}
	function Rage.fury(id, time, get, skin)
		local old = angry[id]
		if old then
			old.till = 0
		end
		if time <= 0 then
			return
		end
		local me = { till = os.clock() + time }
		angry[id] = me
		local W, rig, mark
		local function clean()
			if W then
				rig.angry = nil
				W.drop()
				W = nil
			end
			if mark then
				mark:Destroy()
				mark = nil
			end
		end
		local t0, spit = os.clock() + T.all - T.hit + 0.45, 0 -- пробуждение в мире само гаснет к этому времени
		Forms.act(time + 1, { { give = clean } }, function(t, _, dt)
			local now = os.clock()
			if now >= me.till then
				return true
			end
			if now < t0 then
				return
			end
			local r = get()
			if r ~= rig then -- модель собралась заново
				clean()
				rig = r
			end
			if not r or not alive(r) or Fx.Scene.active then
				return
			end
			W = W or Rage.wake(r, {})
			r.angry = true
			local left = clamp((me.till - now) / 1.2, 0, 1)
			W.step(t, dt, min(4.5, 2.4 + (now - t0) * 2.5), left)
			local ch = skin and skin()
			if ch and r.bare then
				if not mark then -- свой скин перекрасить нельзя: он красный сквозь подсветку
					mark = Instance.new("Highlight")
					mark.FillColor, mark.OutlineColor, mark.DepthMode = hex("C8101C"), RED, Enum.HighlightDepthMode.Occluded
					mark.Adornee, mark.Parent = ch, Fx.folder
				end
				mark.FillTransparency, mark.OutlineTransparency = 1 - 0.55 * left, 1 - 0.8 * left
			end
			spit -= dt
			if spit <= 0 and r.feetAt then
				spit = 0.16
				sparks(r.feetAt + V(0, 2.5, 0) * r.scale, 2, 5, { up = 1.6, g = -4, size = 0.5, r = 1.2, life = 0.9 })
			end
		end)
	end
	-- ЗАРАНЕЕ: взять из пула и вернуть всё, что понадобится, понемногу в кадр. В сцене остаётся только включать готовое
	local warm = false
	function Rage.prepare()
		if warm then
			return
		end
		warm = true
		local list = { rageflame1 = 6, rageflame2 = 9, rageflame3 = 9, ragewisp1 = 4, ragespikes1 = 2, ragespikes2 = 2, rageveil1 = 2, ragehoop1 = 5, ragehoop2 = 2, ragering1 = 1, rageorb1 = 2, rageeye1 = 4, ragemouth1 = 1, rageteeth1 = 2,
			needle = 40, cobble1 = 16, cobble2 = 16, cobble3 = 10, flag1 = 8, flag2 = 8, flag3 = 8, lick1 = 6, lick2 = 6, lick3 = 6, duskvolt1 = 4, duskvolt2 = 4, duskvolt3 = 4, duskvolt4 = 4 }
		for name, n in list do
			local got = {}
			for i = 1, few(n) do
				got[i] = Forms.take(name, WHITE, SMOOTH, 1)
				Forms.put(got[i], HIDE, Vector3.one)
				if i % 6 == 0 then
					task.wait()
				end
			end
			for _, h in got do
				Forms.give(h)
			end
			task.wait()
		end
	end
	return Rage
end
