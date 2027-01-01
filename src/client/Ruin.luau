-- МЕЧ KORRAG. Общая мысль: сначала вес, потом удар, потом земля догоняет. Всё от огромного меча.
-- breaker: рывок плечом, земля выворачивается веером. sunder: рубит двумя руками сверху вниз, к цели один за другим лезут каменные зубы.
-- uproot: меч на миг вырастает в великанский и вырывает землю снизу вверх, она волной летит вперёд. warpath: три взмаха, каждый летит по дороге огромным полумесяцем, потом падает великанский клинок.
-- Цвет: белый край, тёмно-жёлтый (янтарь), бурая охра. Он уже в вершинах форм (FxRuinMesh, FxRuinRockMesh, пишет tools/model/fx_forms.py), камень красим в цвет блока.
-- Время берём из SkillShapes (Break*, Tooth*, Wave*, Path*), позы в Dances. Колокол и баранов владелец забраковал (2026-12-31).
-- mood = "fury": тот же меч в ярости после пробуждения, всё красное. К каждому скиллу добавлены свои взрывы (EXTRA, фигуры в SkillShapes.furious)
return function(Fx, lib, mood)
	local FURY = mood == "fury"
	local Ruin = {}
	local kit, Forms, Light, Cine, Swell = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine, Fx.Swell
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local ground, flatDir, alive, lie = lib.ground, lib.flatDir, lib.alive, lib.lie
	local hold, when, roll, ss, over = Swell.hold, Swell.when, Swell.roll, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local WHITE, PALE, AMBER, DEEP, NIGHT = Color3.new(1, 1, 1), hex(FURY and "FFC2BC" or "FFE39A"), hex(FURY and "FF2436" or "CF9208"), hex(FURY and "8E0A18" or "7A5204"), hex(FURY and "1A0407" or "1A1003")
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local rng = Random.new()
	local Dusk = require(script.Parent.Dusk)(Fx, lib, Swell, FURY and { "FFE6E0", "FF2436", "3A050B" } or { "FFF0C0", "C98A04", "332002" }) -- молнии, сеть трещин и плиты в своём цвете
	local casts = {}

	local function body() -- без Mesh API у форм нет своей краски
		-- краска в вершинах жёлтая: этот цвет множится на неё и даёт чистый красный
		return Forms.solid("ruinblade1") and (FURY and hex("FF1E5A") or WHITE) or AMBER
	end
	local function few(n)
		return LOW and math.ceil(n * 0.45) or n
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function look(p, d)
		return CFrame.lookAt(p, p + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or UP)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 1e4, 0)
	end
	local function out3(k)
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end
	-- точка у острия меча
	local function tip(rig)
		local h = rig.frames.handR
		return h and (h * CF(0, 0, -3.4 * rig.scale)).Position or rig.feetAt + V(0, 3, 0)
	end
	-- где герой стоит сейчас: пол под ним мог провалиться
	local function under(rig, p)
		return function()
			return rig and alive(rig) and rig.feetAt or p
		end
	end
	local function boom(p, k, focus)
		Fx.addShake(0.45 * k, p)
		Fx.addGlow(0.18 * k, p)
		kit.light(p + V(0, 3, 0), AMBER, 34, 5 * k, 0.6)
		if focus then
			Cine.punch(3.4 * k)
		end
	end
	local function flash(k)
		Forms.act(0.4, {}, function(t)
			Cine.night(k, 1, NIGHT:Lerp(hex(FURY and "80101A" or "80590A"), ss(0, 0.04, t) * (1 - ss(0.06, 0.38, t)) * 0.42))
		end)
	end

	---------------------------------------------------------------------------
	-- ВСПЫШКА языками огня
	local function star(p, size, life, wait)
		local a, glow = hold("ruinstar1", body(), NEON), Light.board("glow", { bright = 1.6, z = 0.5 })
		local r = ANG(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, 6), rng:NextNumber(-0.3, 0.3))
		Forms.act(life, { a, glow }, function(_, k)
			local s = math.min(size, (eye() - p).Magnitude * 0.6)
			local far, thin = s * (0.5 + 0.5 * out3(k * 5)), (1 - ss(0.12, 1, k)) ^ 1.3
			Forms.put(a, CF(p) * r, V(far, far, far) * (0.3 + 0.7 * thin))
			Forms.fade(a, ss(0.4, 1, k))
			Light.show(glow, p, s * 1.6 * (1 - 0.4 * k), AMBER, 0.35 + 0.65 * ss(0.1, 0.9, k))
		end, wait)
	end
	-- КОЛЬЦО по земле или в любой плоскости. at: место, функция или CFrame
	local function ring(at, r0, r1, o)
		o = o or {}
		local fn = typeof(at) == "function" and at
		local free = typeof(at) == "CFrame" and at
		local life = o.life or 0.6
		local base = not fn and not free and lie(at, life + (o.wait or 0) + 0.1)
		local a = hold("ruinring1", body(), NEON)
		local turn, dir = rng:NextNumber(0, TAU), o.dir or 1
		if not free then -- до камеры не докатывается
			local g = fn and fn() or at
			local far = V(eye().X - g.X, 0, eye().Z - g.Z).Magnitude * 0.75
			r0, r1 = math.min(r0, far), math.min(r1, far)
		end
		Forms.act(life, { a }, function(_, k)
			local go = 1 - (1 - k) ^ 2.8
			local r = r0 + (r1 - r0) * go
			local cf = free or CF((fn and fn() or base.p) + V(0, 0.35, 0))
			Forms.put(a, cf * ANG(0, turn + dir * 1.3 * go, 0), V(r, r * (o.high or 1) * (1 - 0.8 * ss(0.3, 1, k)), r))
			Forms.fade(a, math.max(r1 < r0 and 1 - ss(0, 0.3, k) or 0, ss(0.35, 1, k)))
		end, o.wait)
	end
	-- ПЫЛЬ полосой: летит по v, вытягивается и тает. lit: янтарный дым вместо песка
	local function dust(p, v, size, life, o)
		o = o or {}
		local h = Light.line("glow", { bright = 1, le = o.lit and 0.7 or 0 })
		local color = o.lit and (rng:NextNumber() < 0.4 and PALE or DEEP) or (o.color or kit.stuff(p)):Lerp(hex("C9B79A"), rng:NextNumber(0.3, 0.7))
		Forms.act(life, { h }, function(_, k)
			local reach = v * life * 0.62
			local near = ss(4, 12, (eye() - p).Magnitude)
			local a, b = p + reach * out3(math.max(0, k * 1.15 - 0.25)), p + reach * out3(k * 1.05) + V(0, size * 0.5 * k, 0)
			Light.put(h, a, b, size * 0.45, size * (0.6 + 0.8 * k), color, 1 - (1 - (0.4 + 0.6 * k ^ 1.4)) * near, 1 - 0.38 * (1 - k) * near)
		end, o.wait)
	end
	local function skirt(g, n, speed, size, o) -- пыль кругом из-под удара
		o = o or {}
		local lens = flatDir(eye() - g)
		for i = 1, few(n) do
			local d = round((i + rng:NextNumber(-0.3, 0.3)) / few(n) * TAU)
			local near = ss(0.4, 1, d:Dot(lens))
			dust(g + d * (o.r or 2) + V(0, 1, 0), d * speed * rng:NextNumber(0.7, 1.2) * (1 - 0.5 * near) + V(0, speed * 0.16, 0), size * (1 - 0.4 * near), o.life or 0.8, { lit = o.lit and i % 2 == 0, wait = o.wait })
		end
	end
	-- КАМЕННЫЙ ЗУБ: рваная скала лезет из земли, по ней светятся жилы, потом рассыпается. p: где, way: куда загнут, tall: высота
	local function tooth(p, way, tall, o)
		local stand = o.stand or 0.8
		local n = rng:NextInteger(1, 3)
		local color, mat = kit.stuff(p)
		local h, lit = hold("ruintooth" .. n, Swell.shade(color), mat), hold("ruincrack" .. n, AMBER, NEON)
		local base = lie(p, (o.wait or 0) + stand + 0.2)
		local face = look(Vector3.zero, way) * ANG(-(o.tilt or 0.25), rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.1, 0.1))
		local wide = tall * (o.wide or 0.95) * rng:NextNumber(0.9, 1.15)
		Forms.act(stand, { h, lit }, function(t)
			local up = over(ss(0, 0.13, t))
			local shake = 0.02 * math.sin(t * 80) * (1 - ss(0, 0.25, t)) + 0.03 * math.sin(t * 95) * ss(stand - 0.18, stand, t)
			local cf = CF(base.p - V(0, tall * (1 - up) * 0.9, 0)) * face * ANG(shake, 0, shake)
			if (eye() - base.p).Magnitude < tall * 0.6 + 5 then
				cf = HIDE
			end
			local size = V(wide, tall, wide)
			Forms.put(h, cf, size)
			Forms.put(lit, cf, size)
			local hot = math.max(1 - ss(0, 0.35, t), ss(stand - 0.2, stand, t))
			Forms.paint(lit, AMBER:Lerp(WHITE, hot))
			Forms.fade(lit, 0.35 * (1 - hot))
		end, o.wait)
		when((o.wait or 0) + stand, function()
			for i = 1, few(o.bits or 5) do
				local u = (i - 0.4) / few(o.bits or 5)
				Forms.fling((i % 2 == 0 and "flag" or "cobble") .. i % 3 + 1, base.p + V(0, tall * u, 0), (rng:NextUnitVector() + way * 0.5 + UP * 0.5) * rng:NextNumber(10, 24), tall * rng:NextNumber(0.13, 0.26), Swell.shade(color), { mat = mat, floor = base.p.Y + 0.2, life = rng:NextNumber(0.7, 1.1), hang = 0.05 })
			end
			dust(base.p + V(0, tall * 0.4, 0), way * 6 + V(0, 5, 0), tall * 0.5, 0.7, { color = color })
		end)
	end
	-- ВЗМАХ мечом: пучок острых прядей, поверх тонкое белое лезвие, сзади отстаёт чёрная тень
	local INK = Color3.new(0.02, 0.05, 0.06)
	local function swipe(cf, r, life, o)
		o = o or {}
		local a, e, shade = hold("ruinmoon1", body(), NEON), hold("ruinedge1", WHITE, NEON), nil
		if not LOW then
			shade = hold("ruinmoon1", INK, SMOOTH)
		end
		local sweep, flat = o.sweep or 3, o.flat or 0.85
		Forms.act(life, { a, e, shade }, function(_, k)
			local go, late = 1 - (1 - math.min(1, k * 1.12)) ^ 4.5, 1 - (1 - math.clamp(k * 1.12 - 0.05, 0, 1)) ^ 3
			local thin, big = 1 - 0.75 * ss(0.35, 1, k), r * (0.85 + 0.2 * go)
			Forms.put(a, cf * ANG(0, 0, sweep * (0.5 - go)), V(big, big * flat, big * 1.5 * thin))
			Forms.fade(a, ss(0.42, 0.95, k))
			Forms.put(e, cf * ANG(0, 0, sweep * (0.5 - go) - 0.05) * CF(0, 0, 0.08), V(big, big * flat, big * thin) * 1.05)
			Forms.fade(e, ss(0.25, 0.75, k))
			if shade then
				Forms.put(shade, cf * ANG(0, 0, sweep * (0.5 - late) + 0.12) * CF(0, 0, -0.25), V(big, big * flat, big * thin) * 0.97)
				Forms.fade(shade, 0.15 + 0.85 * ss(0.4, 1, k))
			end
		end, o.wait)
	end
	-- ВАЛ ПЫЛИ одним телом: гладкий подол катится от удара, край у камеры ниже
	local function wave(g, r0, r1, high, o)
		o = o or {}
		local life = o.life or 1
		local base = lie(g, life + (o.wait or 0) + 0.1)
		local far = V(eye().X - g.X, 0, eye().Z - g.Z).Magnitude * 0.8
		r1 = math.min(r1, math.max(far, r0 * 1.5))
		local color = kit.stuff(g):Lerp(hex("BBAF9A"), 0.45)
		local a, b, soft = Forms.solid("duskroll1") and hold("duskroll1", color, SMOOTH) or nil, nil, Light.card("smoke_ring")
		if a and not LOW then
			b = hold("duskroll2", color:Lerp(WHITE, 0.25), SMOOTH)
		end
		local turn, lens = rng:NextNumber(0, TAU), flatDir(eye() - g)
		local slope = CFrame.fromAxisAngle(V(lens.Z, 0, -lens.X), 0.15)
		Forms.act(life, { soft, a, b }, function(_, k)
			local go = out3(k)
			local rr = r0 + (r1 - r0) * go
			local y = high / 0.3 * over(ss(0, 0.16, k)) * (1 - 0.7 * ss(0.25, 1, k))
			local tr = 0.3 + 0.7 * ss(0.25, 0.9, k)
			local cf = CF(base.p) * slope * ANG(0, turn + 0.7 * go, 0)
			Light.putCard(soft, CF(base.p + V(0, 0.8 + k, 0)) * Light.FLAT, rr * 2.6, rr * 2.6, color, 0.5 + 0.5 * ss(0.3, 0.95, k), 1)
			if a then
				Forms.put(a, cf, V(rr, y, rr))
				Forms.fade(a, tr)
			end
			if b then
				Forms.put(b, cf * ANG(0, 1.3 + 0.4 * go, 0), V(rr * 0.7, y * 0.85, rr * 0.7))
				Forms.fade(b, math.min(1, tr + 0.12))
			end
		end, o.wait)
	end
	-- СВЕТ ИЗ ЗЕМЛИ: из точки в небо бьёт столб: белая нить, вокруг мягкое сияние, по нему вверх летят осколки
	local function geyser(p, high, wide, life, wait)
		local core, glow, wisp = Light.line("solid", { bright = 1.8, z = 0.2 }), Light.line("glow", { bright = 1.6 }), Light.line("glow", { bright = 1.2 })
		local base = lie(p, life + (wait or 0) + 0.1)
		local lean = V(rng:NextNumber(-0.12, 0.12), 1, rng:NextNumber(-0.12, 0.12))
		Forms.act(life, { core, glow, wisp }, function(t, k)
			local up = high * out3(t / 0.13)
			local thin = (1 - ss(0.15, 1, k)) * (0.9 + 0.1 * math.sin(t * 60))
			local a, b = base.p, base.p + lean * up
			Light.put(core, a, b, wide * 0.75 * thin, wide * 0.12 * thin, WHITE, 0, 0.6)
			Light.put(glow, a, b, wide * 3.4 * thin, wide * 1.4 * thin, AMBER, 0.05 + 0.4 * k, 0.95)
			Light.put(wisp, a, a + lean * up * 0.5, wide * 6.5 * thin, wide * 3, DEEP, 0.55 + 0.4 * k, 1)
		end, wait)
		when(wait or 0, function()
			local color, mat = kit.stuff(p)
			for i = 1, few(3) do
				Forms.fling("cobble" .. i, p, lean * rng:NextNumber(30, 60) + rng:NextUnitVector() * 9, rng:NextNumber(0.8, 1.9), Swell.shade(color), { mat = mat, g = 70, life = 1 })
				Forms.fling("needle", p + V(0, 1, 0), lean * rng:NextNumber(40, 80) + rng:NextUnitVector() * 10, V(0.22, 0.22, 2.4), i == 1 and WHITE or AMBER, { mat = NEON, g = 40, life = 0.5, spin = 0.001 })
			end
		end)
	end
	-- ВЗОРВАЛАСЬ ЗЕМЛЯ: одно и то же ядро у всех тяжёлых ударов: сеть горящих трещин, плиты, вал пыли, молнии, столбы света. hero: где герой, над ним ничего нет
	local function quake(g, r, o)
		o = o or {}
		local turn = rng:NextNumber(0, 6)
		Dusk.web(g, r * 1.1, { red = true, life = o.life or 1.7, run = 0.14, turn = turn, hot = function(t)
			return 1 - 0.85 * ss(0.35, 1.3, t)
		end })
		Dusk.tiles(g, r, { turn = turn, lift = o.lift or 9, hang = 0.2, out = 5, hero = o.hero, blast = o.blast or 34, lens = 0.9 })
		wave(g, r * 0.35, r * 1.75, r * 0.42, { life = 1.1 })
		local lens, n = flatDir(eye() - g), few(o.shafts or 6)
		for i = 1, n do
			local d = round(turn + (i + rng:NextNumber(-0.3, 0.3)) / n * TAU)
			if d:Dot(lens) < 0.45 then
				geyser(ground(g + d * r * rng:NextNumber(0.35, 0.85) + V(0, 4, 0)), (o.high or 18) * rng:NextNumber(0.6, 1.2), 1.5, 0.55, 0.03 * i)
			end
		end
		for i = 1, few(o.bolts or 5) do
			local d = round(turn + i * 2.4)
			if d:Dot(lens) < 0.3 then
				Dusk.bolt(g + V(0, 2.5, 0) + d * 2, ground(g + d * r * rng:NextNumber(0.8, 1.15) + V(0, 4, 0)), { w = 0.9, life = 0.36, wait = 0.03 * i })
			end
		end
	end
	-- МЕЧ КОПИТ СИЛУ: по клинку разгорается свет. big: призрачный клинок вокруг настоящего вырастает во столько раз
	local function charge(rig, from, till, big)
		local core, glow = Light.line("solid", { bright = 1.6, z = 0.3 }), Light.line("glow", { bright = 1.4 })
		local shell = hold("ruinblade1", body(), NEON, 1)
		Forms.act(till - from, { core, glow, shell }, function(t, k)
			local h = rig.frames.handR
			if not alive(rig) or not h then
				return true
			end
			local seen = ss(0, 0.35, k) * (1 - ss(0.86, 1, k))
			local z = 4.4 * rig.scale * (1 + ((big or 1) - 1) * over(ss(0.15, 0.7, k)))
			local p, q = (h * CF(0, 0, -0.5 * rig.scale)).Position, (h * CF(0, 0, -z)).Position
			Light.put(core, p, q, 0.3 * seen, 0.05, WHITE, 0.3, 0.05)
			Light.put(glow, p, q, 1.6 * seen, (1 + 0.25 * z) * seen, AMBER, 0.6, 0.45 + 0.1 * math.sin(t * 38))
			Forms.put(shell, h * CF(0, 0, -0.4 * rig.scale), V(z * 1.15, z * 1.25, z))
			Forms.fade(shell, 1 - (big and big > 1.2 and 0.92 or 0.45) * seen)
		end, from)
		if big and big > 1.2 then
			Dusk.arcs(till - from, 3, function()
				local h = rig.frames.handR
				if not alive(rig) or not h then
					return nil
				end
				local z = 4.4 * rig.scale * big
				return (h * CF(0, 0, -z * rng:NextNumber(0.1, 0.5))).Position, (h * CF(0, 0, -z * rng:NextNumber(0.6, 1))).Position + rng:NextUnitVector() * 2.5
			end, { gap = 0.06, w = 0.8, wait = from })
		end
	end
	-- камешки и пыль тянет вверх вокруг героя, пока он копит силу
	local function heave(c, life, n, r, high)
		local color, mat = kit.stuff(c.feet)
		local lens = flatDir(eye() - c.feet)
		local list, info = {}, {}
		for i = 1, few(n) do
			local o = round(i * 2.4)
			list[i] = hold((i % 3 == 0 and "flag" or "cobble") .. i % 3 + 1, Swell.shade(color), mat)
			info[i] = { o = o, r = r * (0.5 + 0.5 * (i * 0.618 % 1)), y = high * (0.4 + 0.6 * (i * 0.37 % 1)) * (1 - 0.8 * ss(0.35, 0.85, o:Dot(lens))), z = rng:NextNumber(0.7, 1.7), at = life * 0.5 * i / n, w = rng:NextNumber(-1, 1) }
		end
		Forms.act(life + 0.5, list, function(t)
			local u = math.max(0, t - life)
			for i, h in ipairs(list) do
				local e = info[i]
				local up = ss(e.at, life * 0.95, t)
				local z = e.z * ss(e.at, e.at + 0.12, t) * (1 - ss(0.28, 0.5, u)) + 0.001
				Forms.put(h, CF(c.feet + e.o * (e.r + 44 * u) + V(0, 0.2 + e.y * up + 0.1 * math.sin(t * 40 + i) * up + 10 * u - 40 * u * u, 0)) * ANG(e.w * (t + 7 * u), i, e.w * t), V(1.15, 0.65, 1) * z)
			end
		end)
	end

	-- ЛЕТЯЩИЙ ПОЛУМЕСЯЦ: срывается с меча, растёт и рвёт землю под собой. a -> b, r: половина ширины, tilt: наклон, fly: сколько летит
	local function crescent(a, b, r, tilt, fly, wait)
		local d = (b - a).Unit
		local face = look(Vector3.zero, d) * ANG(-PI / 2, 0, 0) * ANG(0, tilt, 0) -- +Y летит вперёд
		local list = { Light.board("glow", { bright = 1.5, z = 0.4 }) }
		for i = 1, LOW and 2 or 4 do
			list[i + 1] = hold(i == 1 and "ruinedge1" or "ruinmoon1", i == 1 and WHITE or i == 2 and body() or body():Lerp(DEEP, 0.45), NEON)
		end
		Forms.act(fly + 0.22, list, function(t)
			local u = math.min(1, t / fly)
			local q = math.max(0, t - fly) / 0.22
			local z = r * (0.45 + 0.55 * over(ss(0, 0.5, u))) * (1 + 0.15 * q)
			local p = a:Lerp(b, u)
			local near = 1 - ss(z * 0.5, z * 1.1, (eye() - p).Magnitude)
			Light.show(list[1], p, z * 2.4, AMBER, 0.45 + 0.55 * math.max(q, near))
			for i = 2, #list do
				local lag = math.max(0, i - 3)
				Forms.put(list[i], CF(p - d * lag * r * 0.16) * face * ANG(0, 0, 0.1) * CF(0, -z * 0.5, 0), V(z, z * 0.85, z * 1.6 * (1 - 0.8 * q)) * (i == 2 and 1.05 or 1 - 0.07 * lag))
				Forms.fade(list[i], math.min(1, math.max(near, lag * 0.24 + ss(0.2, 1, q))))
			end
		end, wait)
	end
	local READY, FIRE = {}, {}

	---------------------------------------------------------------------------
	-- ЯРОСТЬ: добавочные взрывы
	-- взрыв: звезда, кольца, столб света, камни, огненная крошка. big: самый большой, с сетью трещин и плитами
	local function blast(p, r, big, focus, heroId)
		local near = (eye() - p).Magnitude
		star(p + V(0, 1.5, 0), r * 1.35, big and 0.55 or 0.36)
		Light.flare(p + V(0, 2, 0), math.min(r * 1.7, near * 0.8), AMBER, big and 0.45 or 0.3)
		ring(p, r * 0.2, r * 1.3, { life = 0.5, high = 1.8 })
		ring(p, r * 0.1, r * 0.9, { life = 0.42, wait = 0.06, high = 2.6, dir = -1 })
		geyser(p, math.min(big and 60 or 26, kit.room(p + V(0, 5, 0), 70)), big and 6 or 2.6, big and 1 or 0.6)
		local color, mat = kit.stuff(p)
		Swell.rocks(p + V(0, 1, 0), color, mat, { n = few(big and 30 or 9), r = r * 0.3, speed = big and 74 or 48, size = big and 4.6 or 2.6, slab = 0.3, open = true })
		for i = 1, few(big and 26 or 10) do
			local o = (round(i * 2.4) + UP * rng:NextNumber(0.5, 2)).Unit
			Forms.fling("needle", p + o * 2, o * r * rng:NextNumber(2.4, 5), V(0.26, 0.26, 2.8), i % 3 == 0 and WHITE or AMBER, { mat = NEON, g = 46, life = rng:NextNumber(0.4, 0.9), spin = 0.001 })
		end
		skirt(p, big and 14 or 6, big and 42 or 24, big and 7 or 4, { r = r * 0.25, lit = true, life = big and 1 or 0.7 })
		if big then
			quake(p, r * 0.9, { hero = p, lift = 16, shafts = 12, high = 40, bolts = 10, life = 1.8, blast = 54 })
			wave(p, r * 0.5, r * 2.2, 13, { life = 1.4 })
		end
		boom(p, big and 3.6 or 0.9, focus)
		Fx.heroSound(heroId, big and "h5" or "h1", p)
	end
	-- красный клинок: пробивает землю остриём вверх, стоит и рассыпается светом
	-- home: где герой. Между ним и камерой клинки не встают: закрыли бы всё
	local function spear(p, way, tall, life, home)
		local lens = flatDir(eye() - home)
		if (p - home):Dot(lens) > 1 or (eye() - p).Magnitude < tall * 1.1 then
			return
		end
		local h, glow, core = hold("ruinblade1", body(), NEON, 1), Light.board("glow", { bright = 1.4 }), Light.line("solid", { bright = 1.8, z = tall * 0.12 })
		local base = lie(p, life + 0.1)
		local up = (UP + way * rng:NextNumber(0.15, 0.4)).Unit
		local turn = rng:NextNumber(0, TAU)
		Forms.act(life, { h, glow, core }, function(t, k)
			local go = over(ss(0, 0.12, t))
			Forms.put(h, look(base.p - up * tall * (1 - go), up) * ANG(0, 0, turn), V(tall * 1.35, tall * 1.2, tall) * math.max(0.01, go))
			Forms.fade(h, 0.22 + 0.78 * ss(0.45, 1, k))
			Light.put(core, base.p, base.p + up * tall * 0.94 * go, tall * 0.05 * (1 - k), 0.05, WHITE, ss(0.4, 0.9, k), 0.3)
			Light.show(glow, base.p + up * tall * 0.5, tall * 1.2, AMBER, 0.55 + 0.45 * ss(0.3, 1, k))
		end)
	end
	-- горящая глыба падает с неба, за ней хвост огня
	local function meteor(p, r, wait)
		local color = kit.stuff(p)
		local h, lit, tail, halo = hold("cobble" .. rng:NextInteger(1, 3), color:Lerp(NIGHT, 0.5):Lerp(AMBER, 0.5), SMOOTH, 1), Light.line("solid", { bright = 1.8 }), Light.line("glow", { bright = 1.7 }), Light.board("glow", { bright = 1.7, z = 0.5 })
		local high = math.min(58, kit.room(p + V(0, 3, 0), 60))
		local from = p + V(rng:NextNumber(-14, 14), high, rng:NextNumber(-14, 14))
		local z = r * 0.55
		Forms.act(S.FuryFall, { h, lit, tail, halo }, function(t, k)
			local q = from:Lerp(p, k * k)
			local back = (from - p).Unit
			Forms.put(h, CF(q) * ANG(t * 9, t * 6, 0), V(z, z * 0.9, z))
			Forms.fade(h, 1 - ss(0, 0.15, k))
			Light.put(lit, q, q + back * (4 + 16 * k), z * 0.5, 0, WHITE, 0.15, 1)
			Light.put(tail, q, q + back * (6 + 26 * k), z * 1.7, 0.4, AMBER, 0.2, 1)
			Light.show(halo, q, z * 2.6, AMBER, 0.35)
		end, wait)
	end
	local function extra(shapes, c, heroId, focus)
		local home = c and c.feet or ground(shapes[1].a)
		if focus then
			local stop = shapes[#shapes].t + 0.7
			when(0.45, function() -- после вспышки самого удара: она ставит свою короткую ночь
				Cine.night(0.72, stop - 0.45, NIGHT)
			end)
		end
		for _, e in shapes do
			if e.fury then
				if e.way == "meteor" then
					when(math.max(0, e.t - S.FuryFall), function()
						meteor(ground(e.a + V(0, 8, 0), 60) or e.a, e.r, 0)
					end)
				end
				when(e.t, function()
					local p = ground(e.a + V(0, 8, 0), 60) or e.a
					if math.abs(p.Y - e.a.Y) > 34 then
						p = e.a
					end
					if e.way == "blade" then
						local out = flatDir(p - home)
						spear(p, out, math.clamp(e.r * 1.5, 10, 26), 0.95, home)
						if not LOW then
							spear(p + round(e.fury * 2.4) * e.r * 0.45, out, math.clamp(e.r, 7, 18), 0.8, home)
						end
					elseif e.way == "nova" then
						if focus then
							flash(0.85)
							Cine.hold(20, 0.8)
							Cine.quake(1.8, 1)
						end
						for i = 1, LOW and 5 or 10 do
							local o = round(i / (LOW and 5 or 10) * TAU)
							spear(p + o * e.r * 0.55, o, rng:NextNumber(14, 24), 1.1, home)
						end
					elseif e.way == "step" then
						swipe(look(p + V(0, 3, 0), flatDir(e.d)) * ANG(0.1, 0, e.fury % 2 == 0 and 1.2 or -1.2), e.r * 0.95, 0.4, { sweep = 3.4 })
						for i = 1, LOW and 2 or 4 do
							local o = round(i * 1.57 + e.fury)
							tooth(p + o * e.r * 0.6, o, rng:NextNumber(6, 11), { tilt = -0.4, stand = 0.6, bits = 4 })
						end
					end
					blast(p, e.r, e.way == "nova", focus, heroId)
				end)
			end
		end
	end

	---------------------------------------------------------------------------
	-- WALL BREAKER
	function READY.breaker(c, shapes, wind, heroId, focus)
		local rig = c.rig
		heave(c, wind, 10, 9, 3.5)
		-- роет землю ногой: дважды выбивает назад комья
		for _, u in { 0.36, 0.64 } do
			when(wind * u, function()
				if alive(rig) then
					local color, mat = kit.stuff(c.feet)
					for i = 1, few(6) do
						Forms.fling("cobble" .. i % 3 + 1, c.feet - c.dir * 2, (-c.dir + rng:NextUnitVector() * 0.4) * rng:NextNumber(10, 20) + V(0, rng:NextNumber(8, 16), 0), rng:NextNumber(0.4, 1), Swell.shade(color), { mat = mat, floor = c.feet.Y + 0.2 })
					end
					dust(c.feet - c.dir * 2 + V(0, 0.8, 0), c.dir * -16 + V(0, 5, 0), 2.6, 0.6)
					Fx.addShake(0.12, c.feet)
				end
			end)
		end
		ring(c.feet, 10, 2.5, { life = wind * 0.6, wait = wind * 0.38, dir = -1, high = 0.8 })
		if focus then
			Cine.night(0.62, wind + 0.9, NIGHT)
			Cine.hold(-8, wind)
		end
	end
	function FIRE.breaker(shapes, c, heroId, focus)
		local s, last = shapes[1], shapes[#shapes]
		local rig, d, T, W = c and c.rig, s.d, S.BreakHit, last.r
		local a, b = s.a, last.a
		local steep = d.Y < -0.6
		local foot = c and c.feet or ground(a)
		local f = flatDir(d)
		-- оттолкнулся: воронка и пыль назад
		roll(foot, rig, { rows = 2, high = 3, speed = 46, life = 0.6 })
		skirt(foot, 9, 22, 3)
		ring(foot, 2, 11, { life = 0.5 })
		for i = -2, 2 do
			dust(foot + V(0, 1.4, 0), ANG(0, i * 0.3, 0) * -f * rng:NextNumber(22, 34) + V(0, 5, 0), 3, 0.65)
		end
		boom(a, 0.6, focus)
		if focus then
			Cine.hold(9, T + 0.4)
		end
		-- перед плечом сминается воздух: конус из колец едет вместе с ним
		for i = 1, LOW and 2 or 4 do
			local h = Light.hoop("solid", { bright = 1.3 })
			Forms.act(T + 0.1, { h }, function(t, k)
				local p = a + d * (math.min(1, t / T) * ((b - a).Magnitude - 2) + 3 - 1.7 * i) + V(0, 0.5, 0)
				Light.putHoop(h, CF(p) * look(Vector3.zero, d) * ANG(PI / 2, 0, 0), (1.2 + 1.5 * i) * ss(0, 0.3, k), 0.35, i % 2 == 0 and PALE or AMBER, 0.3 + 0.13 * i + 0.4 * ss(0.8, 1, k))
			end)
		end
		local tail = Light.line("glow", { bright = 1.2 })
		Forms.act(T + 0.3, { tail }, function(t)
			local p = a + d * math.min(1, t / T) * (b - a).Magnitude
			Light.put(tail, a:Lerp(p, 0.15 + 0.7 * ss(T * 0.6, T + 0.3, t)), p, 1, 6, PALE, 0.95, 0.5 + 0.5 * ss(T, T + 0.3, t))
		end)
		-- вдоль дороги землю разносит в стороны
		local side = V(-f.Z, 0, f.X)
		for i = 1, LOW and 3 or 6 do
			local p = a:Lerp(b, i / (LOW and 3 or 6))
			when(T * i / (LOW and 3 or 6), function()
				local g = ground(p)
				if math.abs(g.Y - p.Y) > 9 or steep then
					return
				end
				local color, mat = kit.stuff(g)
				for _, k in { -1, 1 } do
					Forms.fling("flag" .. i % 3 + 1, g + side * k * 3, side * k * rng:NextNumber(12, 24) + V(0, rng:NextNumber(18, 32), 0), rng:NextNumber(1.4, 2.8), Swell.shade(color), { mat = mat, floor = g.Y + 0.2 })
					dust(g + side * k * 2.4 + V(0, 0.8, 0), side * k * 15 + V(0, 5, 0), 2.6, 0.6)
				end
			end)
		end
		-- УДАР ПЛЕЧОМ
		when(T, function()
			local g = steep and V(b.X, foot.Y, b.Z) or ground(b)
			local low = math.abs(g.Y - b.Y) < W and g or b
			if focus then
				flash(0.62)
			end
			star(b + d * 2, W * 1.5, 0.4)
			Light.flare(b + d * 2, 18, AMBER, 0.35)
			for i = 0, LOW and 1 or 2 do -- сжатый воздух кольцами вперёд
				ring(CF(b + d * (2 + 5 * i)) * look(Vector3.zero, d) * ANG(PI / 2, 0, 0), 2, W * (0.95 - 0.2 * i), { life = 0.45, wait = 0.05 * i, high = 0.7 })
			end
			ring(low, W * 0.3, W * 1.35, { life = 0.6, high = 1.6 })
			local color, mat = kit.stuff(low)
			local lens = flatDir(eye() - low)
			local n = LOW and 5 or 9
			for i = 1, n do -- землю выворачивает веером вперёд
				local o = steep and round(i / n * TAU) or ANG(0, (i / n - 0.55) * 2.9, 0) * f
				if o:Dot(lens) < 0.5 then
					local p = ground(low + o * W * rng:NextNumber(0.6, 0.95) + V(0, 4, 0))
					tooth(math.abs(p.Y - low.Y) > 9 and V(p.X, low.Y, p.Z) or p, o, rng:NextNumber(5, 9), { tilt = -0.45, stand = 0.65, wait = 0.015 * i })
				end
			end
			roll(low, rig, { rows = 5, high = 9, speed = 58, life = 1.1 })
			Swell.rocks(low + V(0, 1, 0), color, mat, { n = few(24), r = 4, speed = 58, size = 3.4, slab = 0.3, open = true })
			skirt(low, 12, 30, 4.5, { r = W * 0.4, lit = true })
			quake(low, W * 0.95, { hero = c and rig and alive(rig) and rig.feetAt or foot, lift = 7, shafts = 5, high = 15 })
			-- воздух перед плечом лопнул: белый конус вперёд
			for i = 1, few(9) do
				local o = steep and round(i * 2.4) or ANG(0, (i / few(9) - 0.55) * 1.5, 0) * f
				dust(b + o * 3 + V(0, rng:NextNumber(-1, 3), 0), o * rng:NextNumber(46, 74) + V(0, rng:NextNumber(0, 12), 0), 5.5, 0.6, { lit = i % 3 == 0 })
			end
			Fx.heroSound(heroId, "h1", b)
			boom(b, 1.6, focus)
		end)
	end

	---------------------------------------------------------------------------
	-- GROUNDSPLITTER
	function READY.sunder(c, shapes, wind, heroId, focus)
		local rig = c.rig
		heave(c, wind, 12, 11, 7)
		charge(rig, wind * 0.25, wind + 0.12, 1.7)
		skirt(c.feet, 6, 12, 2, { wait = wind * 0.34 })
		for i = 0, 1 do
			ring(c.feet, 12, 3, { life = wind * 0.45, wait = wind * (0.15 + 0.3 * i), dir = -1, high = 0.8 })
		end
		if focus then
			Cine.night(0.66, wind + 1.2, NIGHT)
			Cine.hold(-9, wind)
		end
	end
	function FIRE.sunder(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, W, far = c and c.rig, s.d, s.r, s.far
		local steep = d.Y < -0.6
		local foot = c and c.feet or ground(s.a)
		local f = flatDir(d)
		local side = V(-f.Z, 0, f.X)
		local g = steep and foot + f * 2 or ground(foot + f * 6 + V(0, 4, 0))
		local spot = steep and under(rig, foot) or g
		if focus then
			flash(0.66)
			Cine.hold(12, 0.9)
		end
		star(g + V(0, 1, 0), W * 1.6, 0.4)
		Light.flare(g + V(0, 2, 0), 18, AMBER, 0.35)
		-- вертикальный разрез: дуга сверху вниз и светящаяся щель до самой цели
		local k0 = rig and rig.scale or 1
		swipe(CF(foot + V(0, 4 * k0, 0) + f * 2.5 * k0) * CFrame.fromMatrix(Vector3.zero, f, UP) * ANG(0, 0, 0.2), 9 * k0, 0.42, { sweep = 2.6 })
		if not steep then
			local slit, halo = Light.line("solid", { bright = 1.8 }), Light.line("glow", { bright = 1.5 })
			local e0, e1 = lie(g, 1.3), lie(ground(foot + f * far + V(0, 5, 0)), 1.3)
			Forms.act(1.15, { slit, halo }, function(t, q)
				local p = e0.p + V(0, 0.35, 0)
				local x = p:Lerp(e1.p + V(0, 0.35, 0), out3(t / 0.3))
				Light.put(slit, p, x, 1.3 * (1 - q), 0.5 * (1 - q), PALE, ss(0.5, 1, q))
				Light.put(halo, p, x, 5 * (1 - 0.6 * q), 2.5, AMBER, 0.35 + 0.65 * q)
			end)
		end
		for i = 0, 2 do
			ring(spot, 2, W * (1.1 + 0.35 * i), { life = 0.6 + 0.1 * i, wait = 0.1 * i, high = 1.8 - 0.4 * i, dir = i % 2 == 0 and 1 or -1 })
		end
		local color, mat = kit.stuff(g)
		roll(g, rig, { rows = 6, high = 10, speed = 54, life = 1.2 })
		Swell.rocks(g + V(0, 1, 0), color, mat, { n = few(24), r = 3, speed = 54, size = 3.4, slab = 0.3, up = { 0.8, 2 }, open = true })
		skirt(g, 13, 30, 4.5, { r = 4, lit = true })
		quake(g, W * 0.95, { hero = foot, lift = 10, shafts = 5 })
		-- РАСКОЛ: земля раздвигается в обе стороны вдоль разреза, плиты заваливаются наружу, из щели бьёт свет
		if not steep then
			local n = LOW and 5 or 10
			for i = 1, n do
				local u = i / n
				local p = ground(foot + f * (5 + (far - 5) * u) + V(0, 5, 0))
				if math.abs(p.Y - foot.Y) < 12 then
					geyser(p, 9 + 17 * u, 1.3 + 0.8 * u, 0.6, 0.34 * u)
					for _, q in { -1, 1 } do
						local color2, mat2 = kit.stuff(p)
						local h = hold("flag" .. i % 3 + 1, Swell.shade(color2), mat2)
						local z, spin = rng:NextNumber(5, 7.5), rng:NextNumber(-0.3, 0.3)
						local base = lie(p + side * q * 2.4, 1.7)
						Forms.act(1.25, { h }, function(t)
							local up, sink = over(ss(0, 0.16, t)), ss(0.8, 1.25, t)
							Forms.put(h, CF(base.p + side * q * 2.6 * up + V(0, 1.3 * up - 4 * sink, 0)) * look(Vector3.zero, f) * ANG(0, spin, -q * (0.95 * up + 0.25 * sink)), V(z, z * 0.6, z))
						end, 0.34 * u)
					end
				end
			end
		end
		boom(g, 2, focus)
		-- ЗУБЫ лезут к цели, каждый выше прошлого. Бьёт под себя: кольцом вокруг, ближе к камере их нет
		local lens = flatDir(eye() - g)
		for i = 2, #shapes do
			local e = shapes[i]
			when(e.t, function()
				local k = (i - 1) / (#shapes - 1)
				if steep then
					local n = LOW and 1 or 2
					for j = 1, n do
						local o = round((i * 2 + j) * 2.4)
						if o:Dot(lens) < 0.3 then
							local p = ground(foot + o * W * rng:NextNumber(0.75, 1) + V(0, 4, 0))
							tooth(math.abs(p.Y - foot.Y) > 9 and V(p.X, foot.Y, p.Z) or p, o, 6 + 4 * k, { stand = 0.7, tilt = -0.2, bits = 6 })
						end
					end
				else
					local p = ground(e.a + V(0, 4, 0))
					if math.abs(p.Y - e.a.Y) > e.r + 8 then
						return
					end
					tooth(p, f, 9 + 9 * k, { stand = 0.95 - e.t * 0.6, wide = 0.8, tilt = 0.05, bits = 8 })
					for _, q in { -1, 1 } do -- по бокам пониже, развалены в стороны
						tooth(ground(p + side * q * e.r * 0.62 - f * 1.5 + V(0, 4, 0)), (side * q + f * 0.4).Unit, 5 + 5 * k, { stand = 0.8 - e.t * 0.5, tilt = -0.35, wait = 0.03, bits = 4 })
					end
					star(p + V(0, 2, 0), e.r * 0.9, 0.26)
					ring(p, 1.5, e.r * 1.2, { life = 0.4, high = 1.4 })
					for q = -1, 1, 2 do
						dust(p + side * q * 2 + V(0, 1.5, 0), side * q * 18 + V(0, 10, 0), 4, 0.7)
					end
				end
				Fx.addShake(0.22 + 0.2 * k, e.a)
				if i == #shapes and not steep then
					local p = ground(e.a + V(0, 5, 0))
					quake(p, e.r * 1.3, { lift = 9, shafts = 6, high = 26 })
					boom(p, 1.5, focus)
				end
			end)
		end
	end

	---------------------------------------------------------------------------
	-- UPROOT
	function READY.uproot(c, shapes, wind, heroId, focus)
		local rig = c.rig
		heave(c, wind, 12, 12, 5)
		charge(rig, wind * 0.2, wind + 0.42, 3.4) -- меч на миг становится великанским
		-- волочит меч: из-под него борозда искр и пыли
		for i = 1, few(10) do
			when(wind * (0.4 + 0.055 * i), function()
				if alive(rig) then
					local p = ground(tip(rig) + V(0, 2, 0))
					Forms.fling("needle", p + V(0, 0.3, 0), flatDir(p - c.feet) * rng:NextNumber(10, 24) + V(rng:NextNumber(-4, 4), rng:NextNumber(6, 16), rng:NextNumber(-4, 4)), V(0.16, 0.16, 1.5), i % 2 == 0 and WHITE or AMBER, { mat = NEON, g = 30, life = 0.4, spin = 0.001 })
					dust(p + V(0, 0.8, 0), flatDir(p - c.feet) * 9 + V(0, 5, 0), 2.6, 0.55)
				end
			end)
		end
		ring(c.feet, 14, 4, { life = wind * 0.6, wait = wind * 0.35, dir = -1 })
		if focus then
			Cine.night(0.68, wind + 1.3, NIGHT)
			Cine.hold(-9, wind)
		end
	end
	function FIRE.uproot(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, W = c and c.rig, s.d, s.r
		local steep = d.Y < -0.6
		local foot = c and c.feet or ground(s.a)
		local f = flatDir(d)
		local side = V(-f.Z, 0, f.X)
		local k0 = rig and rig.scale or 1
		if focus then
			flash(0.68)
			Cine.hold(14, 1)
		end
		-- дуга меча снизу вверх, почти стоя
		swipe(look(foot + V(0, 4 * k0, 0) + f * 2.6 * k0, f) * ANG(0.1, 0, 1.2), 13 * k0, 0.5, { sweep = 3.6 })
		star(foot + f * 6 + V(0, 3, 0), W * 1.3, 0.42)
		Light.flare(foot + f * 6 + V(0, 3, 0), 20, AMBER, 0.35)
		ring(foot, 3, W * 1.2, { life = 0.6, high = 2 })
		local color, mat = kit.stuff(foot + f * 4)
		roll(foot + f * 4, rig, { rows = 6, high = 11, speed = 56, life = 1.2 })
		-- пласт земли вырвало целиком: огромные глыбы летят по дуге вперёд, дрожа, и тают вдали
		local n = LOW and 7 or 15
		for i = 1, n do
			local u = i / n * 2 - 1
			local z = rng:NextNumber(3.5, 7.5) * (1.1 - 0.35 * math.abs(u))
			local v = steep and (round(i * 2.4) * 16 + V(0, rng:NextNumber(30, 52), 0)) or (f * rng:NextNumber(34, 62) + side * u * 20 + V(0, rng:NextNumber(20, 44), 0))
			Forms.fling((i % 3 == 0 and "cobble" or "flag") .. i % 3 + 1, foot + f * 5 + side * u * W * 0.6 + V(0, 1, 0), v, V(z, z * 0.7, z), Swell.shade(color), { mat = mat, g = 62, life = rng:NextNumber(1.1, 1.6), spin = 4, hang = 0.05, floor = foot.Y + 0.2 })
		end
		skirt(foot + f * 4, 12, 30, 5, { r = 3, lit = true })
		quake(foot + f * 5, W * 0.85, { hero = foot, lift = 12, shafts = 6, high = 22 })
		-- огромный кусок земли взлетел, клинок прошёл сквозь него: две половины расходятся, между ними горит разрез
		do
			local at0 = foot + (steep and -flatDir(eye() - foot) * 9 or f * 13)
			local z = LOW and 11 or 14
			local cutline, halo = Light.line("solid", { bright = 1.9, z = 1 }), Light.line("glow", { bright = 1.7, z = 0.8 })
			local a1, a2 = hold("cobble1", Swell.shade(color), mat), hold("cobble2", Swell.shade(color), mat)
			local right = V(-flatDir(eye() - at0).Z, 0, flatDir(eye() - at0).X)
			Forms.act(1.35, { a1, a2, cutline, halo }, function(t, k)
				local up = 17 * out3(t / 0.4) - 26 * math.max(0, t - 0.75) ^ 2
				local mid = at0 + V(0, up, 0) + f * 10 * k
				local split = over(ss(0.16, 0.4, t)) * 3.4 + 7 * math.max(0, t - 0.4)
				local tilt = (UP * 0.9 + right * 0.55).Unit -- направление разреза
				local apart = (right * 0.9 - UP * 0.5).Unit
				local s0 = z * ss(0, 0.12, t) * (1 - 0.75 * ss(0.95, 1.35, t)) + 0.01
				Forms.put(a1, CF(mid + apart * split) * ANG(0.3 * t, 1, -0.7 * t), V(0.62, 0.95, 0.8) * s0)
				Forms.put(a2, CF(mid - apart * split) * ANG(-0.2 * t, 2.2, 0.8 * t), V(0.62, 0.95, 0.8) * s0)
				local seen = ss(0.1, 0.17, t) * (1 - ss(0.3, 0.62, t))
				Light.put(cutline, mid - tilt * z * 1.5, mid + tilt * z * 1.5, 0.05, 1.1 * seen, WHITE, 1 - seen)
				Light.put(halo, mid - tilt * z * 1.3, mid + tilt * z * 1.3, 2, 5 * seen, AMBER, 1 - 0.7 * seen)
			end)
		end
		boom(foot + f * 5, 2.2, focus)
		-- ВОЛНА: ряды зубов вырастают поперёк дороги и клонятся вперёд, каждый шире и выше
		local lens = flatDir(eye() - foot)
		for i = 2, #shapes do
			local e = shapes[i]
			when(e.t - 0.05, function()
				local m = LOW and 3 or 5
				local far = steep and foot or ground(e.a + V(0, 5, 0))
				if not steep and math.abs(far.Y - e.a.Y) > e.r + 8 then
					return
				end
				for j = 1, m do
					local u = m == 1 and 0 or (j - 1) / (m - 1) * 2 - 1
					local o = steep and round((i * m + j) / (3 * m) * TAU) or f
					if not steep or o:Dot(lens) < 0.35 then
						local p = steep and foot + o * W * 0.9 or far + side * u * e.r * 0.95 - f * 3 * u * u
						local q = ground(p + V(0, 4, 0))
						tooth(math.abs(q.Y - p.Y) > 9 and p or q, (o + (steep and Vector3.zero or side * u * 0.35)).Unit, (7 + 2.6 * i) * (1.15 - 0.4 * math.abs(u)), { stand = 0.55, tilt = 0.45, wide = 0.9, wait = 0.012 * j, bits = 5 })
					end
				end
				if not steep then
					ring(far, 3, e.r * 1.1, { life = 0.5, high = 1.6 })
					for q = -2, 2 do
						dust(far + side * q * 4 + V(0, 2, 0), f * 26 + side * q * 4 + V(0, 10, 0), 5.5, 0.8)
					end
				end
				if not steep then
					for q = 1, few(4) do
						geyser(ground(far + side * rng:NextNumber(-1, 1) * e.r * 0.8 + V(0, 4, 0)), 12 + 4 * i, 1.5, 0.5, 0.02 * q)
					end
					wave(far, 4, e.r * 1.5, 5 + i, { life = 0.9 })
				end
				Fx.heroSound(heroId, "h3", e.a)
				Fx.addShake(0.45, e.a)
			end)
		end
		-- проворот кончился: меч грохнул рядом
		when(0.5, function()
			if rig and alive(rig) then
				local g = ground(tip(rig) + V(0, 3, 0))
				roll(g, rig, { rows = 2, high = 3, speed = 44, life = 0.55 })
				ring(g, 1.5, 8, { life = 0.4 })
				skirt(g, 7, 16, 2.8)
				boom(g, 0.6, focus)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- WARPATH, микро-ульта
	function READY.warpath(c, shapes, wind, heroId, focus)
		local rig = c.rig
		heave(c, wind, 14, 13, 9)
		charge(rig, wind * 0.15, wind + S.PathRow[3] + 0.25, 2.1)
		-- столб силы вокруг него: свет бьёт из-под ног, кольца стягиваются
		local lines = {}
		for i = 1, LOW and 4 or 8 do
			lines[i] = Light.line("glow", { bright = 1.4 })
		end
		local lens = flatDir(eye() - c.feet)
		Forms.act(wind + 0.2, lines, function(t, k)
			local p = alive(rig) and rig.feetAt or c.feet
			local seen = ss(0.15, 0.6, k) * (1 - ss(0.88, 1, k))
			for i, h in ipairs(lines) do
				local o = round(i / #lines * TAU + t * 0.8)
				local near = ss(0.2, 0.8, o:Dot(lens))
				local high = (9 + 7 * (i * 0.618 % 1)) * (0.8 + 0.3 * math.sin(t * 17 + i * 2)) * seen * (1 - 0.75 * near)
				Light.put(h, p + o * 4, p + o * 4.8 + V(0, high + 0.1, 0), 2.2 * seen, 0.2, i % 3 == 0 and PALE or AMBER, 1 - 0.55 * seen, 1)
			end
		end)
		for i = 0, LOW and 1 or 2 do
			ring(c.feet, 15 - 2 * i, 3, { life = wind * 0.45, wait = wind * (0.1 + 0.25 * i), dir = -1, high = 0.8 })
		end
		if focus then
			Cine.night(0.78, wind + S.PathEnd + 1, NIGHT)
			Cine.hold(-9, wind)
		end
	end
	function FIRE.warpath(shapes, c, heroId, focus)
		local s, last = shapes[1], shapes[#shapes]
		local rig, d, far = c and c.rig, s.d, s.far
		local steep = d.Y < -0.6
		local foot = c and c.feet or ground(s.a)
		local here = under(rig, foot)
		local f = flatDir(d)
		local side = V(-f.Z, 0, f.X)
		local R, W, T = shapes[3].r, last.r, S.PathEnd
		local k0 = rig and rig.scale or 1
		if focus then
			Cine.hold(15, T + 0.8) -- вспышки мира тут нет: она укоротила бы ночь, и посреди удара настал бы день
		end
		ring(here, 3, R, { life = 0.6, high = 1.6 })
		skirt(foot, 10, 26, 4, { r = 3, lit = true })
		boom(foot, 0.6, focus)
		-- ТРИ ВЗМАХА: справа налево, слева направо, снизу вверх. С меча каждый раз срывается полумесяц, земля встаёт по обе стороны дороги
		for i, tilt in { 0.18, -0.18, 1.15 } do
			local e = shapes[i]
			when(e.t - 0.04, function()
				local me = here()
				local plane = i == 3 and look(me + V(0, 4 * k0, 0) + f * 2.4 * k0, f) * ANG(0.1, 0, 1.2) or CF(me + V(0, 3 * k0, 0)) * ANG(-PI / 2 + (i == 1 and 0.16 or -0.1), 0, 0) * ANG(0, i == 2 and PI or 0, math.atan2(-f.X, -f.Z) * (i == 2 and -1 or 1))
				swipe(plane, (8 + i) * k0, 0.42, { sweep = 3.6, flat = i == 3 and 0.85 or 1 })
				star(me + f * 5 + V(0, 3, 0), 8 + 2 * i, 0.3)
				if steep then
					ring(here, 3, e.r * 1.2, { life = 0.45, high = 2 })
				else
					crescent(me + f * 5 + V(0, 3.6, 0), me + d * far + V(0, 3.6, 0), e.r * 1.05, tilt, 0.34)
				end
				local lens = flatDir(eye() - me)
				local n = LOW and 3 or 6
				for j = 1, n do
					local u = j / n
					local o = round(u * TAU + i)
					when(steep and 0.02 * j or 0.3 * u, function()
						if steep then
							if o:Dot(lens) < 0.3 then
								tooth(ground(here() + o * e.r * 0.85 + V(0, 4, 0)), o, rng:NextNumber(5, 8), { tilt = -0.35, stand = 0.55, bits = 4 })
							end
							return
						end
						local q = j % 2 == 0 and 1 or -1
						local p0 = me + f * (6 + (far - 8) * u) + side * q * e.r * rng:NextNumber(0.55, 0.85)
						local p = ground(p0 + V(0, 5, 0))
						tooth(math.abs(p.Y - p0.Y) > 12 and p0 or p, (side * q + f * 0.7).Unit, rng:NextNumber(5, 8) + i, { tilt = -0.4, stand = 0.6, bits = 4 })
						dust(p + V(0, 1.5, 0), side * q * 16 + f * 12 + V(0, 9, 0), 5, 0.8)
					end)
				end
				local mid = steep and me or ground(me + f * far * 0.4 + V(0, 5, 0))
				roll(mid, rig, { rows = 5, high = 5 + 1.5 * i, speed = 66, life = 0.9 })
				local color, mat = kit.stuff(mid)
				Swell.rocks(mid + V(0, 1, 0), color, mat, { n = few(12), r = R * 0.5, speed = 44, size = 2.8, open = true })
				Fx.heroSound(heroId, "g4", me)
				wave(mid, 5, R * 1.5, 6 + i, { life = 0.95 })
				for j2 = 1, LOW and 3 or 7 do -- за полумесяцем по середине дороги рвутся столбы света
					local u = j2 / (LOW and 3 or 7)
					local p = steep and here() + round(j2 * 2.4 + i) * R * 0.7 or me + f * (6 + (far - 8) * u)
					if not steep or (p - here()):Dot(lens) < 2 then
						geyser(ground(p + V(0, 5, 0)), 10 + 5 * i + 8 * u, 1.6, 0.5, steep and 0.02 * j2 or 0.32 * u)
					end
				end
				boom(me + f * 6, 1.1 + 0.25 * i, focus)
			end)
		end
		-- над концом дороги встаёт великанский клинок и падает вместе с ним
		local spot = steep and foot - flatDir(eye() - foot) * W * 0.55 or V(last.a.X, foot.Y, last.a.Z)
		local giant, halo = hold("ruinblade1", body(), NEON, 1), Light.board("glow", { bright = 1.3 })
		local size = LOW and 32 or 36
		Forms.act(T + 0.75 - S.PathRow[3], { giant, halo }, function(t)
			local fall = T - S.PathRow[3] -- во сколько он вошёл в землю
			local born = ss(0.05, fall * 0.55, t)
			local drop = ss(fall - 0.13, fall, t) ^ 2
			local u = math.max(0, t - fall)
			local p = spot + V(0, size * (1.55 - 0.72 * drop) + 0.6 * math.exp(-u * 9) * math.sin(u * 70), 0)
			Forms.put(giant, look(p, -UP) * ANG(0, 0, 0.35), V(size * 1.5, size * 1.35, size))
			Forms.fade(giant, 1 - 0.92 * born * (1 - ss(0.2, 0.74, u)))
			Light.show(halo, p - V(0, size * 0.5, 0), size * 1.1, AMBER, 1 - 0.4 * born * (1 - ss(0.1, 0.7, u)))
		end, S.PathRow[3])
		-- ПОСЛЕДНИЙ УДАР: он обрушился вместе с великанским клинком, земля встаёт дыбом кольцом
		when(T, function()
			local g = steep and here() or ground(V(last.a.X, math.max(last.a.Y, foot.Y) + 6, last.a.Z))
			if math.abs(g.Y - foot.Y) > 26 then
				g = V(g.X, foot.Y, g.Z)
			end
			local lens = flatDir(eye() - g)
			if focus then
				flash(0.78)
				Cine.hold(18, 0.9)
			end
			local me = here()
			star(me + f * 5 + V(0, 1, 0), 13, 0.4)
			star(g + V(0, 6, 0), W * 1.7, 0.55, 0.04)
			Light.flare(g + V(0, 7, 0), 30, AMBER, 0.4)
			for i = 0, 2 do
				ring(steep and here or g, 4, W * (0.9 + 0.35 * i), { life = 0.65 + 0.12 * i, wait = 0.08 * i, high = 2.2 - 0.4 * i, dir = i % 2 == 0 and 1 or -1 })
			end
			local n = LOW and 7 or 14
			for i = 1, n do
				local o = round(i / n * TAU)
				if o:Dot(lens) < (steep and 0.2 or 0.75) then
					local p = ground(g + o * W * rng:NextNumber(0.55, 0.95) + V(0, 6, 0))
					tooth(math.abs(p.Y - g.Y) > 12 and V(p.X, g.Y, p.Z) or p, o, rng:NextNumber(8, 14), { tilt = -0.4, stand = 0.8, wait = 0.02 * (i * 5 % 7), bits = 5 })
				end
			end
			local color, mat = kit.stuff(g)
			roll(g, rig, { rows = 8, high = 16, speed = 68, life = 1.5 })
			Swell.rocks(g + V(0, 1, 0), color, mat, { n = few(34), r = W * 0.4, speed = 72, size = 4.6, slab = 0.4, open = true })
			skirt(g, 16, 46, 7, { r = W * 0.3, lit = true, life = 1 })
			quake(g, W * 0.95, { hero = me, lift = 16, shafts = 10, high = 38, bolts = 9, life = 1.7, blast = 50 })
			wave(g, W * 0.5, W * 2.1, 13, { life = 1.4, wait = 0.06 })
			-- столб до неба там, куда вошёл клинок
			geyser(steep and spot or g, math.min(60, kit.room(g + V(0, 5, 0), 70)), 7, 1)
			Fx.heroSound(heroId, "h4", g)
			boom(g, 3.4, focus)
		end)
	end

	---------------------------------------------------------------------------
	function Ruin.swing(rig, kind, shapes, wind, heroId, focus)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local d = shapes[1].d
		local dir = V(d.X, 0, d.Z).Magnitude < 0.12 and flatDir(stand.LookVector) or flatDir(d) -- бьёт под себя: смотрит, куда смотрел
		casts[shapes] = { rig = rig, kind = kind, t0 = os.clock(), dir = dir, feet = ground(stand.Position + V(0, 1, 0)) }
		rig:dance(kind, wind, dir, d.Y)
		-- добавочные взрывы ярости рисует extra, самому скиллу про них знать не надо
		local own = {}
		for _, e in shapes do
			if not e.fury then
				table.insert(own, e)
			end
		end
		casts[shapes].own = own
		READY[kind](casts[shapes], own, wind, heroId, focus)
		if FURY then
			Fx.Rage.sparks(casts[shapes].feet + V(0, 3, 0), 16, 16, { up = 1.4, g = 8, size = 0.9, r = 2, life = 0.7 })
		end
	end
	function Ruin.burst(shapes, kind, heroId, focus)
		local c = casts[shapes]
		local own = c and c.own
		if not own then
			own = {}
			for _, e in shapes do
				if not e.fury then
					table.insert(own, e)
				end
			end
		end
		FIRE[kind](own, c, heroId, focus)
		extra(shapes, c, heroId, focus)
	end
	function Ruin.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > 6 then
				casts[shapes] = nil
			end
		end
	end
	if not FURY then
		Fx.Ruin = Ruin
	end
	return Ruin
end
