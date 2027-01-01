-- ЛЁД NEVA. Общая мысль всех четырёх ударов: заморозила, миг тишины, и лёд лопнул. Поэтому каждый скилл бьёт дважды
-- Вид по ролику владельца (2026-12-31, «возьми там чисто эффекты»): белая звезда-вспышка, рваное кольцо и росчерки по полу, наклонные светящиеся кристаллы, завитки холода, заряд в кольцах, ледяной купол.
-- rime: с острия меча летит заряд холода и раскрывается куполом. pillar: у цели из земли встаёт столб льда. waltz: вонзила меч, вокруг раскрылся ледяной цветок. whiteout: иней тремя кольцами, тишина, всё взрывается.
-- Не как у Skarn: у него шипы из земли дорожкой и дух, у неё кристаллы стоят цветком, светятся изнутри и лопаются.
-- Цвета: белый край, голубое тело, синяя глубина, они уже в вершинах форм (FxRimeIceMesh, FxRimeColdMesh, пишет tools/model/fx_forms.py).
-- Время берём из SkillShapes (Rime*, Pillar*, Waltz*, Snow*), позы в Dances.
return function(Fx, lib)
	local Rime = {}
	local kit, Forms, Light, Cine = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Swell = Fx.Swell
	local ground, flatDir, alive, lie = lib.ground, lib.flatDir, lib.alive, lib.lie
	local hold, when, roll, ss, over = Swell.hold, Swell.when, Swell.roll, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local WHITE, PALE, COLD, BLUE, NIGHT = Color3.new(1, 1, 1), hex("CFEEFF"), hex("5CC8FF"), hex("2F7BFF"), hex("04102E")
	local VIOLET = hex("8E7BFF") -- редкая искра, как в ролике
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local rng = Random.new()
	local casts = {}

	-- без Mesh API у форм нет своей краски: красим бруски сами
	local function ice()
		return Forms.solid("rimegem1") and WHITE or COLD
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
	local function out3(k) -- быстро вылетело, потом тормозит
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end
	-- точка на клинке в руке, far: сколько от кисти
	local function mouth(rig, far)
		local h = rig.frames.handR
		return h and (h * CF(0, 0, -(far or 3) * rig.scale)).Position or rig.feetAt + V(0, 3, 0)
	end
	-- где герой стоит сейчас: пол под ним мог провалиться
	local function under(rig, p)
		return function()
			return rig and alive(rig) and rig.feetAt or p
		end
	end
	local function boom(p, k, focus)
		Fx.addShake(0.4 * k, p)
		Fx.addGlow(0.2 * k, p)
		kit.light(p + V(0, 3, 0), COLD, 34, 5 * k, 0.6)
		if focus then
			Cine.punch(3.2 * k)
		end
	end
	-- мир на миг стал голубым и ушёл обратно в ночь
	local function flash(k)
		Forms.act(0.4, {}, function(t)
			Cine.night(k, 1, NIGHT:Lerp(hex("2C6CE8"), ss(0, 0.04, t) * (1 - ss(0.06, 0.38, t)) * 0.7))
		end)
	end

	---------------------------------------------------------------------------
	-- ЗВЕЗДА: острые клинья во все стороны из белой середины. p: место или функция
	local function star(p, size, life, o)
		o = o or {}
		local a, b = hold("rimestar1", ice(), NEON), not LOW and hold("rimestar1", WHITE, NEON) or nil
		local glow = Light.board("glow", { bright = 1.6, z = 0.5 })
		local r1, r2 = ANG(0, rng:NextNumber(0, 6), 0), ANG(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0, 6), rng:NextNumber(-0.4, 0.4))
		Forms.act(life, { a, glow, b }, function(_, k) -- b на телефоне нет: пустое место в списке только последним, иначе остальное не уберётся
			local at = typeof(p) == "function" and p() or p
			if not at then
				return true
			end
			local s = math.min(size, (eye() - at).Magnitude * 0.6)
			local far, thin = s * (0.55 + 0.45 * out3(k * 5)) * (1 + 0.15 * k), (1 - ss(0.12, 1, k)) ^ 1.4
			-- клинья не гаснут, а истончаются: тело сжимается, кончики ещё в пути
			Forms.put(a, CF(at) * r1, V(far, far, far) * (0.35 + 0.65 * thin))
			Forms.fade(a, ss(0.45, 1, k))
			if b then
				Forms.put(b, CF(at) * r2, V(far, far, far) * 0.72 * thin + Vector3.one * 0.01)
				Forms.fade(b, ss(0.3, 0.8, k))
			end
			Light.show(glow, at, s * 1.5 * (1 - 0.4 * k), COLD, 0.3 + 0.7 * ss(0.1, 0.9, k))
		end, o.wait)
	end
	-- РВАНОЕ КОЛЬЦО по земле: белый край, голубые мазки. g: место или функция. o: wait, life, high, dir, tilt
	local function ring(g, r0, r1, o)
		o = o or {}
		local fn = typeof(g) == "function" and g
		local life = o.life or 0.6
		local base = not fn and lie(g, life + (o.wait or 0) + 0.1)
		local a, b = hold("rimering1", ice(), NEON), hold("rimering2", ice(), NEON)
		local glow = Light.card("soft_glow")
		local turn, dir = rng:NextNumber(0, TAU), o.dir or 1
		local at0 = fn and fn() or g
		local far = V(eye().X - at0.X, 0, eye().Z - at0.Z).Magnitude * 0.75 -- до камеры не докатывается
		r0, r1 = math.min(r0, far), math.min(r1, far)
		Forms.act(life, { a, b, glow }, function(_, k)
			local go = 1 - (1 - k) ^ 2.8
			local r = r0 + (r1 - r0) * go
			local p = (fn and fn() or base.p) + V(0, 0.35, 0)
			local at = CF(p) * ANG(o.tilt or 0, turn, 0)
			local y = r * (o.high or 1) * (1 - 0.8 * ss(0.3, 1, k))
			local shy = r1 < r0 and 1 - ss(0, 0.3, k) or 0
			Forms.put(a, at * ANG(0, dir * 1.3 * go, 0), V(r, y, r))
			Forms.fade(a, math.max(shy, ss(0.4, 1, k)))
			Forms.put(b, at * ANG(0, dir * 2.4 * go + 1, 0), V(r, y * 1.5, r) * 1.12)
			Forms.fade(b, math.max(shy, ss(0.25, 0.85, k)))
			Light.putCard(glow, CF(p) * Light.FLAT, r * 2.7, r * 2.7, COLD, math.max(shy, 0.5 + 0.5 * ss(0.1, 0.8, k)), 1.2)
		end, o.wait)
	end
	-- РОСЧЕРКИ по полу: белые лучи с изломом бегут от середины, потом гаснут с внутреннего конца
	local function streaks(g, r, life, o)
		o = o or {}
		local fn = typeof(g) == "function" and g
		local base = not fn and lie(g, life + (o.wait or 0) + 0.1)
		local a = hold("rimestreak1", ice(), NEON)
		local turn = o.turn or rng:NextNumber(0, TAU)
		Forms.act(life, { a }, function(t, k)
			local s = r * (0.3 + 0.7 * out3(t / 0.16))
			Forms.put(a, CF((fn and fn() or base.p) + V(0, 0.28, 0)) * ANG(0, turn, 0), V(s, r * (1 - ss(0.4, 1, k)) + 0.1, s))
			Forms.fade(a, ss(0.45, 1, k))
		end, o.wait)
	end
	-- ЛЕДЯНАЯ КОРКА: битые плиты разбегаются от середины, под ними синий свет. Лежит на полу и падает вместе с ним, в конце истончается
	local function frost(g, r, life, o)
		o = o or {}
		local fn = typeof(g) == "function" and g
		local base = not fn and lie(g, life + (o.wait or 0) + 0.1)
		local b = Light.card("soft_glow")
		local a = Forms.solid("rimefloor1") and hold("rimefloor1", WHITE, NEON, 1) or Light.card("frost")
		local turn = rng:NextNumber(0, TAU)
		Forms.act(life, { a, b }, function(t, k)
			local go = out3(t / (o.run or 0.35))
			local p = fn and fn() or base.p
			Light.putCard(b, CF(p + V(0, 0.18, 0)) * Light.FLAT, r * 3 * go, r * 3 * go, BLUE, 0.4 + 0.6 * ss(0.5, 1, k), 0.9)
			local at = CF(p + V(0, 0.2, 0)) * ANG(0, turn, 0)
			if a.k then
				Forms.put(a, at, V(r * go, 8, r * go))
				Forms.fade(a, 0.22 + 0.78 * ss(0.45, 1, k))
			else
				Light.putCard(a, at * Light.FLAT, r * 2.1 * go, r * 2.1 * go, PALE, 0.3 + 0.7 * ss(0.45, 1, k), 1.2)
			end
		end, o.wait)
	end
	-- СВЕТЯЩАЯСЯ НИТЬ: тонкая дуга огибает место, поднимается и гаснет с хвоста. out: от середины, size: размах
	local function curl(p, out, size, life, wait)
		local h = Light.line("solid", { bright = 1.6, n = 10, z = 0.2 })
		local way = (V(-out.Z, 0, out.X) * (rng:NextNumber() < 0.5 and -1 or 1) + out * 0.3).Unit
		local color = rng:NextNumber() < 0.3 and VIOLET or rng:NextNumber() < 0.5 and WHITE or COLD
		local up = size * rng:NextNumber(0.3, 0.9)
		Forms.act(life, { h }, function(_, k)
			local function at(u)
				return p + way * size * 1.5 * (u - 0.3) - out * size * (u - 0.4) ^ 2 * 1.6 + V(0, 0.4 + up * u * u, 0)
			end
			local a, b = out3(math.max(0, k * 1.25 - 0.3)), out3(k * 1.3)
			local m = (b - a) / 3
			local va, vb = at(a + 0.01) - at(a), at(b) - at(b - 0.01)
			Light.put(h, at(a), at(b), 0.02, 0.05 * size * (1 - k), color, 0.7, 0.05 + 0.95 * k * k, at(a) + va * 100 * m, at(b) - vb * 100 * m)
		end, wait)
	end
	-- ХОЛОДНАЯ ДЫМКА: стелется по земле вокруг c и расползается. r: до какого радиуса. Не клубами, а низким туманом
	local function haze(c, r, life, o)
		o = o or {}
		local fn = typeof(c) == "function" and c or function()
			return c
		end
		local n = few(o.n or 9)
		local list, info = {}, {}
		for i = 1, n do
			list[i] = i % 2 == 0 and Light.card("ghost_wisp") or Light.board("glow", { bright = 0.8, le = 0.6 })
			info[i] = { d = round(i * 2.4 + rng:NextNumber(0, 0.5)), r = rng:NextNumber(0.35, 0.8), z = rng:NextNumber(0.75, 1.25), w = rng:NextNumber(-0.3, 0.3), y = rng:NextNumber(0.6, 2.2) }
		end
		local ring_ = Light.card("smoke_ring")
		list[n + 1] = ring_
		Forms.act(life, list, function(t, k)
			local at = fn()
			local go = out3(k * 1.2)
			local tr = 1 - ss(0, 0.12, k) * (1 - ss(0.35, 1, k)) * (o.thick or 0.62)
			for i, e in info do
				local h = list[i]
				local p = at + e.d * r * e.r * (0.35 + 0.65 * go) + V(0, e.y + 1.5 * k, 0)
				local near = ss(6, 16, (eye() - p).Magnitude)
				local z = r * 0.62 * e.z * (0.6 + 0.5 * go)
				if h.p then
					local look_ = flatDir(eye() - p)
					Light.putCard(h, CF(p + V(0, z * 0.18, 0)) * look(Vector3.zero, -look_) * ANG(0, 0, e.w * (1 + k)), z * 1.7, z * 0.8, hex("A9D2FF"), 1 - (1 - tr) * near, 1.1)
				else
					Light.show(h, p, z * 0.7, hex("4F8EF2"), 1 - (1 - tr) * 0.75 * near, 0, 2.6)
				end
			end
			Light.putCard(ring_, CF(at + V(0, 0.7, 0)) * ANG(0, t * 0.4, 0) * Light.FLAT, r * 2.4 * (0.4 + 0.6 * go), r * 2.4 * (0.4 + 0.6 * go), hex("8FC2FF"), 1 - (1 - tr) * 0.9, 0.8)
		end, o.wait)
	end
	-- БЛЁСТКИ: на льду тут и там вспыхивают маленькие звёзды. at(): где
	local function twinkle(at, n, life, size, wait)
		for i = 1, few(n) do
			local h = Light.board("star", { bright = 2, z = 1 })
			local p, turn = nil, rng:NextNumber(-0.2, 0.2)
			Forms.act(rng:NextNumber(0.16, 0.3), { h }, function(_, k)
				p = p or at()
				if not p then
					return true
				end
				Light.show(h, p, size * math.sin(k * PI) * (1 + i % 3 * 0.4), i % 4 == 0 and hex("C9C2FF") or WHITE, 0, turn + k * 0.3)
			end, (wait or 0) + life * (i - rng:NextNumber()) / few(n))
		end
	end
	-- ДЫХАНИЕ: полоса белого холода летит по v и тает
	local function mist(p, v, size, life, wait)
		local h = Light.line("glow", { bright = 1.1 })
		local color = rng:NextNumber() < 0.5 and PALE or COLD
		Forms.act(life, { h }, function(_, k)
			local reach = v * life * 0.62
			local a, b = p + reach * out3(math.max(0, k * 1.15 - 0.25)), p + reach * out3(k * 1.05) + V(0, size * 0.5 * k, 0)
			Light.put(h, a, b, size * 0.4, size * (0.6 + 0.7 * k), color, 0.45 + 0.55 * k ^ 1.4, 0.65 + 0.35 * k)
		end, wait)
	end
	-- ОСКОЛКИ льда из точки. n, speed, size, o: way (куда в основном), up, life, floor
	local function shards(p, n, speed, size, o)
		o = o or {}
		local tint, lens = ice(), flatDir(eye() - p)
		for i = 1, n do
			local d = rng:NextUnitVector() + (o.way or Vector3.zero) + UP * (o.up or 0.5)
			local toward = d:Dot(lens)
			if toward > 0.2 then
				d -= lens * toward * 1.4 -- на камеру не летит
			end
			local z = size * rng:NextNumber(0.45, 1.35)
			Forms.fling("rimeshard" .. rng:NextInteger(1, 3), p + rng:NextUnitVector() * (o.r or 0.6), d * speed * rng:NextNumber(0.6, 1.2), V(z, z * rng:NextNumber(0.8, 1.6), z), tint, { mat = NEON, g = o.g or 62, life = (o.life or 0.95) * rng:NextNumber(0.75, 1.25), spin = 11, floor = o.floor, drag = 0.5 })
		end
	end
	-- СНЕГ: снежинки кружат вокруг c(). r, high: где идёт, n: сколько, pace(t): скорость падения, 0 значит застыли
	local function snow(c, r, high, life, n, o)
		o = o or {}
		local list, info = {}, {}
		n = few(n)
		for i = 1, n do
			list[i] = hold(i % 5 == 0 and "rimeflake1" or "rimeflake2", i % 3 == 0 and PALE or WHITE, NEON)
			local a = i * 2.4
			info[i] = { o = round(a) * r * (0.2 + 0.8 * (i * 0.618 % 1) ^ 0.6), y = rng:NextNumber(0, high), z = rng:NextNumber(0.22, 0.5) * (i % 5 == 0 and 1.7 or 1), w = rng:NextNumber(0.5, 2), v = rng:NextNumber(0.7, 1.4), a = a }
		end
		local fallen = 0
		Forms.act(life, list, function(t, k, dt)
			fallen += dt * (o.pace and o.pace(t) or 7)
			local at = c()
			local seen = ss(0, 0.12, k) * (1 - ss(0.8, 1, k))
			for i, h in ipairs(list) do
				local e = info[i]
				local y = (e.y - fallen * e.v) % high
				local p = at + e.o + V(math.sin(t * e.w + e.a) * 0.9, y, math.cos(t * e.w * 0.8 + e.a) * 0.9)
				local z = e.z * seen * math.min(1, y * 0.6, (high - y) * 0.6) * ss(4, 9, (eye() - p).Magnitude) + 0.005
				Forms.put(h, CF(p) * ANG(e.a + t * e.w * 0.6, e.a * 2 + t * e.w, 0), V(z, z, z))
			end
		end, o.wait)
	end

	-- КРИСТАЛЛ. p: где на земле, out: куда наклонён, tall: высота. Вылезает из пола за миг, стоит, белеет и лопается
	-- o: wait, stand (сколько стоит), tilt (наклон от вертикали), wide, name, shards (сколько осколков), keep (у камеры не уменьшать)
	local function gem(p, out, tall, o)
		local wait, stand = o.wait or 0, o.stand
		local name = o.name or "rimegem" .. rng:NextInteger(1, 3)
		local lens = flatDir(eye() - p)
		local near = o.keep and 0 or ss(0.25, 0.9, out:Dot(lens)) -- между камерой и героем ниже и положе: героя видно
		tall *= (1 - 0.55 * near) * ss(-6, 30, (eye() - p).Magnitude) -- у самой камеры мелкие
		local tilt = math.min(1.35, (o.tilt or 0.6) + 0.3 * near)
		local y = (UP * math.cos(tilt) + out * math.sin(tilt)).Unit
		local x = y:Cross(V(-out.Z, 0.01, out.X)).Unit
		local turn = ANG(0, rng:NextNumber(0, TAU), 0)
		local wide = tall * (o.wide or 1)
		local h, glow = hold(name, ice(), NEON, 0.04), not LOW and Light.board("glow", { bright = 1.1 }) or nil
		local white = Forms.solid(name) and hold(name .. "w", WHITE, NEON, 1) or nil
		local base = lie(p, wait + stand + 0.15)
		local shake = rng:NextNumber(0, 6)
		local function cf0()
			return CFrame.fromMatrix(Vector3.zero, x, y, x:Cross(y))
		end
		local list = { h }
		table.insert(list, glow)
		table.insert(list, white)
		Forms.act(stand, list, function(t)
			local up = over(ss(0, 0.17, t))
			local hot = math.max(0.75 * (1 - ss(0, 0.16, t)), 0.85 * ss(stand - 0.13, stand - 0.01, t)) -- родился белым и перед смертью побелел
			local j = 0.03 * ss(stand - 0.2, stand, t) * math.sin(t * 90 + shake)
			local cf = CFrame.fromMatrix(base.p - y * tall * 0.05, x, y, x:Cross(y)) * turn * ANG(j, 0, j)
			local size = V(wide * (0.55 + 0.45 * up), tall * math.max(0.02, up), wide * (0.55 + 0.45 * up))
			if (eye() - base.p).Magnitude < tall * 0.5 + 5 then
				cf = HIDE
			end
			Forms.put(h, cf, size)
			if white then
				Forms.put(white, cf, size * 1.02)
				Forms.fade(white, 1 - 0.9 * hot)
			end
			if glow then
				Light.show(glow, base.p + y * tall * 0.4, tall * 1.5, COLD, 0.72 - 0.3 * hot)
			end
		end, wait)
		if tall > 4 then -- на острие и рёбрах вспыхивают блёстки
			twinkle(function()
				return base.p + y * tall * rng:NextNumber(0.35, 0.98)
			end, tall > 16 and 7 or 2, stand * 0.75, math.min(3, 0.8 + tall * 0.1), wait + 0.15)
		end
		-- РАСКОЛ: глыба распалась на куски во всю свою толщину, они на миг зависли на местах и только потом разлетаются
		when(wait + stand, function()
			local tint = ice()
			local n = few(o.shards or 3)
			local fat = wide * 0.17
			for i = 1, n do
				local u = (i - 0.4) / n
				local thick = fat * (1.15 - 0.75 * u) * (o.chunk and o.chunk < 1 and 0.72 or 1)
				local p = base.p + y * tall * u + rng:NextUnitVector() * thick * 0.45
				local size = V(thick * 2.1, math.max(thick * 1.3, tall / n * 0.62), thick * 2.6) * rng:NextNumber(0.85, 1.15)
				local v = (out * rng:NextNumber(0.5, 1.2) * (1 - 1.6 * near) + UP * rng:NextNumber(0.35, 1) + rng:NextUnitVector() * 0.6) * (o.speed or 26)
				Forms.fling("rimeshard" .. rng:NextInteger(1, 3), p, v, size, tint, { mat = NEON, g = 60, hang = tall > 16 and 0.05 or 0.09, life = rng:NextNumber(0.75, 1.15), spin = 6, floor = base.p.Y + 0.2, cf = cf0() * ANG(rng:NextNumber(-0.3, 0.3), i * 2, rng:NextNumber(-0.3, 0.3)) })
				if not LOW and near < 0.5 then -- и мелкая крошка между ними
					local z = thick * rng:NextNumber(0.5, 0.9)
					Forms.fling("rimeshard" .. rng:NextInteger(1, 3), p, v * 1.3 + rng:NextUnitVector() * 10, V(z, z * 1.8, z), tint, { mat = NEON, g = 50, hang = 0.04, life = rng:NextNumber(0.5, 0.9), spin = 14, floor = base.p.Y + 0.2 })
				end
			end
			if not LOW then
				mist(base.p + y * tall * 0.4, (out + UP * 0.5) * 14, tall * 0.3, 0.6)
			end
		end)
	end
	-- СИНИЙ СВЕТ ото льда на блоки вокруг: разгорелся, дрожит, перед расколом вспыхнул
	local lit_ = -1
	local function shine(p, range, wait, stand)
		when(wait, function()
			if os.clock() < lit_ then
				return -- кольца идут подряд: лампа одна
			end
			lit_ = os.clock() + 0.3
			Swell.lamp(stand + 0.35, range, hex("4C9DFF"), function(t)
				return p, (3.4 + 0.2 * math.sin(t * 13) + 2.4 * ss(stand - 0.15, stand, t)) * ss(0, 0.12, t) * (1 - ss(stand + 0.05, stand + 0.33, t))
			end)
		end)
	end
	-- ЦВЕТОК из кристаллов вокруг c: n штук на радиусе r. skip(d): не ставить в эту сторону
	local function bloom(c, n, r, tall, o)
		shine(c + V(0, 3 + tall * 0.3, 0), 26 + r * 1.6, o.wait or 0, o.stand)
		local turn = o.turn or rng:NextNumber(0, TAU)
		n = LOW and math.max(4, math.ceil(n * 0.6)) or n
		for i = 1, n do
			local d = round(turn + (i + rng:NextNumber(-0.22, 0.22)) / n * TAU)
			local p = ground(c + d * r * rng:NextNumber(0.88, 1.12) + V(0, 4, 0))
			if math.abs(p.Y - c.Y) > 9 then -- там стена или обрыв
				p = V(p.X, c.Y, p.Z)
			end
			gem(p, d, tall * (i % 2 == 0 and 0.72 or 1) * rng:NextNumber(0.9, 1.12), { wait = (o.wait or 0) + 0.012 * (i * 3 % n), stand = o.stand + 0.02 * (i * 5 % n) / n, tilt = (o.tilt or 0.75) * rng:NextNumber(0.85, 1.15), wide = o.wide, shards = o.shards, speed = o.speed, chunk = o.chunk })
		end
	end
	-- СВЕТ НА МЕЧЕ: клинок горит холодом, с него стекает белый пар. from, till: когда
	local function wield(rig, from, till, long)
		local a, b = Light.line("solid", { bright = 1.7, z = 0.3 }), Light.line("glow", { bright = 1.5, z = 0.1 })
		local tick = 0
		Forms.act(till - from, { a, b }, function(t, k)
			if not alive(rig) or not rig.frames.handR then
				return true
			end
			local seen = ss(0, 0.2, k) * (1 - ss(0.85, 1, k))
			local p, q = mouth(rig, 0.7), mouth(rig, 0.7 + 3.4 * (long or 1) * (0.4 + 0.6 * ss(0, 0.5, k)))
			Light.put(a, p, q, 0.28 * seen, 0.04, WHITE, 0.15, 0)
			Light.put(b, p, q, 1.9 * seen, 0.9 * seen, COLD, 0.35, 0.5)
			if t > tick then
				tick = t + (LOW and 0.09 or 0.045)
				mist(p:Lerp(q, rng:NextNumber(0.2, 1)), V(rng:NextNumber(-3, 3), -5, rng:NextNumber(-3, 3)), 0.9, 0.45)
			end
		end, from)
	end
	-- ВЗМАХ мечом: ледяной полумесяц. cf: плоскость XY, r: радиус
	local function slash(cf, r, life, o)
		o = o or {}
		local a, b = hold("rimemoon1", ice(), NEON), not LOW and hold("rimemoon1", ice(), NEON, 0.4) or nil
		local sweep = o.sweep or 3
		Forms.act(life, { a, b }, function(_, k)
			local at = typeof(cf) == "function" and cf() or cf
			local go = 1 - (1 - math.min(1, k * 1.12)) ^ 4
			local thin = 1 - 0.8 * ss(0.35, 1, k)
			local flat = o.flat or 0.8
			Forms.put(a, at * ANG(0, 0, sweep * (0.5 - go)), V(r, r * flat, r * thin))
			Forms.fade(a, ss(0.4, 0.95, k))
			if b then
				Forms.put(b, at * ANG(0, 0, sweep * (0.5 - go * 0.9) + 0.2) * CF(0, 0, 0.1), V(r, r * flat, r * 0.7 * thin) * 0.9)
				Forms.fade(b, 0.4 + 0.6 * ss(0.3, 0.8, k))
			end
		end, o.wait)
	end
	-- холод тянется к точке: снежинки и искры со всех сторон. at(): куда, r: откуда
	local function draw(c, at, life, n, r)
		local list, info = {}, {}
		for i = 1, few(n) do
			local lit = i % 3 ~= 0
			list[i] = hold(lit and "needle" or "rimeflake2", i % 2 == 0 and WHITE or COLD, NEON)
			local a = i * 2.4
			info[i] = { p = c + round(a) * r * rng:NextNumber(0.5, 1) + V(0, rng:NextNumber(0.3, 6), 0), at = rng:NextNumber(0, 0.45), a = a, lit = lit }
		end
		Forms.act(life, list, function(_, k)
			local m = at()
			if not m then
				return true
			end
			for i, h in ipairs(list) do
				local e = info[i]
				local u = math.clamp((k - e.at) / 0.5, 0, 1)
				local q = u * u
				local p = e.p:Lerp(m, q) + round(e.a + 1.6) * math.sin(q * PI) * 2
				local d, w = m - p, 0.15 * math.sin(u * PI)
				Forms.put(h, d.Magnitude > 0.05 and look(p, d.Unit) or CF(p), e.lit and V(w, w, 0.4 + 2 * u) or Vector3.one * (w * 2.6 + 0.005))
			end
		end)
	end
	-- СНЕЖИНКА-ПЕЧАТЬ: большая, медленно крутится. cf(): место и плоскость XY, r(t): размер
	local function seal(cf, r, life, o)
		o = o or {}
		local a, rim = hold("rimeflake1", WHITE, NEON), Light.hoop("solid", { bright = 1.4 })
		Forms.act(life, { a, rim }, function(t, k)
			local at = cf(t)
			if not at then
				return true
			end
			local s = r(t) + 0.01
			local gone = ss(o.fade or 0.7, 1, k)
			Forms.put(a, at * ANG(0, 0, t * (o.spin or 1.5)), V(s, s, s * 0.6))
			Forms.fade(a, math.max(o.tr or 0, gone))
			Light.putHoop(rim, at * ANG(PI / 2, 0, 0), s * 1.12, 0.1 + 0.02 * s, COLD, math.max(0.2, gone))
		end, o.wait)
	end
	local READY, FIRE = {}, {}

	---------------------------------------------------------------------------
	-- WINTER BREATH. Холод со всех сторон стекается на остриё, перед ним раскрывается снежинка. Укол: заряд летит в кольцах, по дороге прорастают кристаллы, в конце купол, он стоит миг и лопается
	function READY.rime(c, shapes, wind, heroId, focus)
		local rig = c.rig
		local function tip()
			return alive(rig) and mouth(rig, 3.9) or nil
		end
		draw(c.feet, tip, wind, 22, 12)
		wield(rig, wind * 0.2, wind + 0.35, 1.15)
		ring(c.feet, 11, 2.5, { life = wind * 0.7, wait = wind * 0.25, dir = -1, high = 0.8 })
		frost(c.feet, 6, wind + 0.9, { run = wind })
		for i = 1, few(4) do
			local d = round(i / few(4) * TAU + 0.5)
			curl(c.feet + d * 4, d, rng:NextNumber(2, 3.2), 0.5, wind * (0.35 + 0.1 * i))
		end
		-- на острие зреет звезда
		local glow, core = Light.board("star", { bright = 1.8, z = 0.8 }), Light.board("glow", { bright = 1.6, z = 0.6 })
		Forms.act(wind, { glow, core }, function(_, k)
			local p = tip()
			if not p then
				return true
			end
			local s = 5.5 * k * k * (0.85 + 0.15 * math.sin(k * 50))
			Light.show(glow, p, s, WHITE, 0, k * 3)
			Light.show(core, p, s * 1.2, COLD, 0.3)
		end)
		if focus then
			Cine.night(0.68, wind + 1.9, NIGHT)
			Cine.hold(-7, wind)
		end
	end
	function FIRE.rime(shapes, c, heroId, focus)
		local s, last = shapes[1], shapes[#shapes]
		local a, d, far, R, W = s.a, s.d, s.far, s.r, last.r
		local fly = far / S.RimeSpeed
		local steep = d.Y < -0.75
		local rig = c and c.rig
		local start = rig and alive(rig) and mouth(rig, 3.6) or a
		local lift = V(0, steep and 0 or 1.6 * (1 - math.min(1, math.abs(d.Y) * 1.6)), 0)
		local function at(u)
			return (a + d * 2):Lerp(last.a, u) + lift
		end
		local function spot(t)
			local p = at(math.clamp(t / fly, 0, 1))
			return p:Lerp(start, 1 - ss(0, 0.1, t))
		end
		local face = look(Vector3.zero, d)
		-- выстрел: звезда на острие, снежинка-печать раскрылась поперёк удара, кольца
		star(start, 8, 0.32)
		seal(function()
			return CF(start + d * 1.5) * face
		end, function(t)
			return 5.2 * over(ss(0, 0.16, t)) * (1 + 0.5 * t)
		end, 0.55, { spin = 2.5, fade = 0.35 })
		for i = 0, LOW and 1 or 2 do
			Light.ripple(CF(start + d * (2 + 3 * i)) * face * ANG(PI / 2, 0, 0), 1, 5.5 - i, 0.7, i == 1 and WHITE or COLD, 0.35, { wait = 0.03 * i })
		end
		if c then
			streaks(c.feet, 11, 0.5)
			ring(c.feet, 2, 12, { life = 0.5 })
			roll(c.feet, rig, { rows = 2, high = 2, speed = 44, life = 0.6 })
			for i = -2, 2 do
				mist(start, ANG(0, i * 0.4, 0) * flatDir(d) * -16 + V(0, 3, 0), 2, 0.5)
			end
		end
		boom(a, 0.7, focus)
		if focus then
			Cine.hold(7, fly + 0.6)
		end
		-- ЗАРЯД: ледяное копьё в середине, вокруг вьётся холод, за ним белый хвост и кольца
		local head, coil = hold("rimeshard2", ice(), NEON), hold("rimecoil1", ice(), NEON)
		local coil2 = not LOW and hold("rimecoil1", ice(), NEON, 0.3) or nil
		local glow, core, tail = Light.board("glow", { bright = 1.7, z = 0.5 }), Light.board("star", { bright = 1.8, z = 0.8 }), Light.line("glow", { bright = 1.4 })
		local mark = 0
		Forms.act(fly, { head, coil, glow, core, tail, coil2 }, function(t)
			local p = spot(t)
			local grow = 0.15 + 0.85 * ss(0, 0.2, t)
			local z = R * 0.5 * grow
			Forms.put(head, CF(p) * face * ANG(-PI / 2, 0, 0) * ANG(0, t * 20, 0), V(z * 1.5, z * 2.6, z * 2.4))
			Forms.put(coil, CF(p - d * R * 0.5) * face * ANG(0, 0, t * 24), V(R * 0.8 * grow, R * 0.8 * grow, R * 2.2 * grow))
			if coil2 then
				Forms.put(coil2, CF(p - d * R * 1.3) * face * ANG(0, 0, -t * 17), V(R * 1.05 * grow, R * 1.05 * grow, R * 2.8 * grow))
			end
			Light.show(glow, p, R * 3.2, COLD, 0.25)
			Light.show(core, p + d * z, R * 2.2, WHITE, 0, t * 6)
			Light.put(tail, spot(math.max(0, t - 0.17)), p, 0.2, R * 0.9, PALE, 0.95, 0.15)
			if t >= mark then -- кольца остаются висеть на его пути
				mark = t + (LOW and 0.09 or 0.05)
				Light.ripple(CF(p) * face * ANG(PI / 2, 0, 0), R * 0.55, R * 1.15, 0.4, COLD, 0.42)
				shards(p, 1, 9, 0.7, { g = 20, life = 0.5 })
			end
		end)
		-- по дороге из пола встают кристаллы, наклонены по ходу
		if not steep and math.abs(d.Y) < 0.6 then
			local n = LOW and 4 or 7
			local side = V(-flatDir(d).Z, 0, flatDir(d).X)
			for i = 1, n do
				local u = (i - 0.4) / n
				local p = at(u)
				if (p - a).Magnitude > 6 and (at(1) - p).Magnitude > W * 0.8 then
					local g = ground(p)
					if math.abs(g.Y - p.Y) < R + 6 then
						local k = i % 2 == 0 and 1 or -1
						gem(g + side * k * R * 0.6, (flatDir(d) + side * k * 1.2).Unit, rng:NextNumber(4, 6.5), { wait = fly * u, stand = 0.55 + fly * (1 - u), tilt = 0.6, shards = 2, keep = true })
					end
				end
			end
		end
		-- КУПОЛ
		when(fly + 0.02, function()
			local p = at(1)
			local top = c and c.feet.Y or a.Y - 3
			if d.Y < -0.2 and p.Y < top - 2 then -- ушёл в землю: рисуем там, где вошёл
				p = at(math.clamp((at(0).Y - top + 2) / math.max(0.1, at(0).Y - p.Y), 0.05, 1))
			end
			local g = steep and V(p.X, top, p.Z) or ground(p)
			local near = math.abs(g.Y - p.Y) < R * 2.2
			if not near then
				g = p
			end
			local body = steep and under(rig, g) or nil
			local stand = 0.6
			star(g + V(0, 2, 0), W * 1.7, 0.42)
			Light.flare(g + V(0, 3, 0), 16, COLD, 0.4)
			local base = lie(g, 2)
			local function here()
				return body and body() or near and base.p or g
			end
			local glass, lines, inner, fog = hold("rimedome1", ice(), NEON, 1), hold("rimedome2", WHITE, NEON), Light.board("glow", { bright = 1.5 }), Light.board("swirl", { bright = 1.2 })
			local turn = rng:NextNumber(0, TAU)
			Forms.act(stand, { glass, lines, inner, fog }, function(t)
				local r = W * 1.02 * over(ss(0, 0.2, t))
				local hot = math.max(1 - ss(0, 0.25, t), ss(stand - 0.12, stand, t))
				local cf = CF(here()) * ANG(0, turn, 0)
				Forms.put(glass, cf, V(r, r * 0.92, r))
				Forms.fade(glass, (steep and 0.78 or 0.6) - 0.3 * hot)
				Forms.put(lines, cf, V(r, r * 0.92, r) * 1.01)
				Forms.fade(lines, 0.35 - 0.35 * hot)
				Light.show(inner, here() + V(0, r * 0.35, 0), r * 2.6, COLD, 0.35 - 0.2 * hot)
				Light.show(fog, here() + V(0, r * 0.4, 0), r * 1.3, PALE, 0.55, t * 5)
			end)
			ring(body or g, W * 0.4, W * 1.35, { life = 0.65, high = 1.4 })
			streaks(body or g, W * 1.6, 0.7)
			frost(body or g, W * 1.15, 2.2)
			haze(body or g, W * 1.7, 2)
			twinkle(function()
				return here() + V(rng:NextNumber(-1, 1), rng:NextNumber(0.3, 1.1), rng:NextNumber(-1, 1)).Unit * W
			end, 9, stand, 2.2, 0.1)
			if near then
				bloom(g, 9, W * 0.98, W * 0.62, { stand = stand + 0.12, tilt = 0.85, shards = 3 })
				roll(g, rig, { rows = 5, high = 7, life = 1.1 })
				local color, mat = kit.stuff(g)
				Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(16), r = R, speed = 46, size = 2.8, open = true })
			end
			for i = 1, few(5) do
				local o = round(i / few(5) * TAU + turn)
				curl(g + o * W * 0.8, o, W * rng:NextNumber(0.3, 0.5), 0.55, 0.04 * i)
			end
			snow(here, W * 1.1, W * 1.3, 1.7, 26, { pace = function(t)
				return t < stand and 1 or 6
			end })
			Fx.heroSound(heroId, "h1", g)
			boom(g, 1.4, focus)
			-- купол лопнул
			when(stand, function()
				local q = here() + V(0, W * 0.45, 0)
				star(q, W * 1.3, 0.35)
				for i = 1, few(30) do
					local o = V(rng:NextNumber(-1, 1), rng:NextNumber(0.05, 1), rng:NextNumber(-1, 1)).Unit
					if o:Dot(flatDir(eye() - q)) < 0.35 then
						local z = W * rng:NextNumber(0.09, 0.2)
						Forms.fling("rimeshard" .. rng:NextInteger(1, 3), here() + o * W, o * rng:NextNumber(18, 40) + V(0, 10, 0), V(z, z * 1.4, z), ice(), { mat = NEON, g = 48, life = rng:NextNumber(0.6, 1.1), spin = 9, floor = here().Y + 0.2 })
					end
				end
				ring(body or g, W * 0.9, W * 1.7, { life = 0.5, high = 1 })
				boom(q, 0.9, focus)
			end)
		end)
	end

	---------------------------------------------------------------------------
	-- GLASS PILLAR. Очертила мечом круг: такой же круг загорается у цели. Меч вверх: из круга в небо бьёт столб льда. Меч вниз: столб лопается по всей высоте
	function READY.pillar(c, shapes, wind, heroId, focus)
		local rig = c.rig
		local g = ground(shapes[1].a + V(0, 2, 0))
		if math.abs(g.Y - shapes[1].a.Y) > 14 then
			g = shapes[1].a
		end
		c.g, c.R = g, shapes[1].r
		wield(rig, wind * 0.15, wind + S.PillarUp + 0.3, 1.2)
		-- след меча: светящийся круг у её ног
		local list, base = { Light.hoop("solid", { bright = 1.5 }) }, lie(c.feet, wind + 0.4)
		Forms.act(wind + 0.3, list, function(t, k)
			Light.putHoop(list[1], CF(base.p + V(0, 0.35, 0)) * ANG(0, -1.2, 0), 5.6, 0.34 * (1 - k * k), WHITE, k * k, ss(wind * 0.3, wind, t))
		end)
		frost(c.feet, 6, wind + 0.8, { run = wind, wait = wind * 0.3 })
		-- у цели: рваное кольцо сжимается, внутри загорается снежинка, снег тянет вверх
		local R = c.R
		ring(g, R * 1.5, R * 0.9, { life = wind * 0.8, wait = wind * 0.35, dir = -1 })
		local mark = lie(g, wind + 1.2)
		seal(function()
			return CF(mark.p + V(0, 0.4, 0)) * ANG(-PI / 2, 0, 0)
		end, function(t)
			return R * 0.9 * out3(t / (wind * 0.6))
		end, wind * 0.7 + S.PillarUp + 0.1, { wait = wind * 0.3, spin = 2.2, fade = 0.85 })
		draw(g, function()
			return g + V(0, 1, 0)
		end, wind + S.PillarUp, 18, R * 1.6)
		if focus then
			Cine.night(0.7, wind + S.PillarBreak + 0.8, NIGHT)
			Cine.hold(-6, wind)
		end
	end
	function FIRE.pillar(shapes, c, heroId, focus)
		local g = c and c.g or shapes[1].a
		local R, rig = shapes[1].r, c and c.rig
		local T, B = S.PillarUp, S.PillarBreak
		local feet = c and c.feet or g + V(0, 0, 40)
		local lens = flatDir(eye() - g)
		local close = V(g.X - feet.X, 0, g.Z - feet.Z).Magnitude < R * 0.75 -- бьёт под себя: столбы встают за ней полукругом, она на виду
		local here = close and under(rig, g) or nil
		-- миг до столба: круг раскалился, пол трещит
		streaks(here or g, R * 1.5, T + 0.35)
		for i = 0, 1 do
			ring(here or g, R * 1.3, R * 0.5, { life = T, wait = 0.06 * i, dir = -1, high = 1.4 })
		end
		if focus then
			Cine.hold(12, B + 0.5)
		end
		when(T, function()
			local sky = math.clamp(kit.room(g + V(0, 6, 0), 60) + 4, 16, 44)
			local tall = LOW and math.min(sky, 36) or sky
			local stand = B - T
			if focus then
				flash(0.7)
			end
			star(g + V(0, 3, 0) - lens * (close and 5 or 0), R * 2.4, 0.45)
			Light.flare(g + V(0, 5, 0), 20, COLD, 0.4)
			if close then
				for i = -2, 2 do
					local d = ANG(0, i * 0.62, 0) * -lens
					local p = ground(g + d * R * 0.95 + V(0, 4, 0))
					gem(math.abs(p.Y - g.Y) > 9 and V(p.X, g.Y, p.Z) or p, d, tall * (0.85 - 0.16 * math.abs(i)), { name = "rimetower1", wide = 0.75, tilt = 0.1 + 0.05 * math.abs(i), stand = stand, wait = 0.03 * math.abs(i), shards = 9, chunk = 0.6, speed = 34, keep = true })
				end
				bloom(g, 6, R * 0.6, 5, { stand = stand, tilt = 1.05, shards = 2 })
			else
				gem(g, -lens, tall, { name = "rimetower1", wide = 0.8, tilt = 0.03, stand = stand, shards = 26, chunk = 0.55, speed = 36, keep = true })
				bloom(g, 9, R * 0.72, R * 1.15, { stand = stand, tilt = 0.55, shards = 4, wait = 0.03 })
				bloom(g, 8, R * 1.0, R * 0.6, { stand = stand, tilt = 0.95, shards = 2, wait = 0.07 })
			end
			-- вверх по столбу бегут кольца холода, вокруг него вьётся снег
			local shaft = Light.line("glow", { bright = 1.5 })
			Forms.act(stand + 0.25, { shaft }, function(t, k)
				local up = out3(t / 0.2)
				Light.put(shaft, g - (close and lens * R or Vector3.zero), g - (close and lens * R or Vector3.zero) + V(0, tall * 1.1 * up, 0), R * 1.9 * (1 - 0.5 * k), R * 0.5, BLUE, 0.55 + 0.4 * k, 0.95)
			end)
			for i = 1, LOW and 3 or 6 do
				Light.ripple(CF(g - (close and lens * R or Vector3.zero) + V(0, tall * (i - 0.5) / 7, 0)) * ANG(0.12, 0, 0.1), R * 0.35, R * (1.15 - 0.09 * i), 0.7, i % 2 == 0 and WHITE or COLD, 0.55, { wait = 0.03 * i })
			end
			for i = 1, few(5) do
				local o = round(i / few(5) * TAU + 0.4)
				curl(g + o * R * 0.95, o, R * rng:NextNumber(0.35, 0.6), 0.6, 0.04 * i)
			end
			snow(here or function()
				return g
			end, R * 1.5, 18, 2, 30, { pace = function(t)
				return t < stand and -5 or 8
			end })
			ring(here or g, R * 0.3, R * 1.7, { life = 0.65, high = 1.8 })
			frost(here or g, R * 1.4, 2.2)
			haze(here or g, R * 2.1, 2.3)
			roll(g, rig, { rows = 5, high = 8, speed = 52, life = 1.1 })
			local color, mat = kit.stuff(g)
			Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(18), r = R * 0.6, speed = 54, size = 3, up = { 0.8, 2 }, open = true })
			Fx.heroSound(heroId, "g2", g)
			boom(g, 1.5, focus)
		end)
		-- ЛОПНУЛ
		when(B, function()
			local mid = g + V(0, 9, 0) - (close and lens * R or Vector3.zero)
			if focus then
				flash(0.7)
			end
			star(mid, R * 2.6, 0.45)
			star(mid + V(0, 12, 0), R * 1.5, 0.35, { wait = 0.05 })
			Light.flare(mid, 22, COLD, 0.35)
			shards(mid, few(26), 34, 2.2, { r = 5, up = 0.35, way = -lens * 0.35, floor = g.Y + 0.2 })
			ring(here or g, R * 0.5, R * 1.9, { life = 0.6, high = 1.4 })
			roll(g, rig, { rows = 6, high = 9, speed = 56, life = 1.1 })
			for i = 1, few(9) do
				local o = round(i * 2.4)
				if o:Dot(lens) < 0.5 then
					mist(mid + V(0, i * 1.5 - 6, 0), o * 28, 4.5, 0.75)
				end
			end
			Fx.heroSound(heroId, "h2", g)
			boom(g, 1.5, focus)
		end)
	end

	---------------------------------------------------------------------------
	-- CRYSTAL WALTZ, главный кадр ролика. Кружится, за мечом тянется холод и снег поднимается спиралью. Вонзила меч: звезда, кольцо, росчерки, кристаллы раскрылись цветком. Раскинула руки: цветок лопнул
	function READY.waltz(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, c.rig.scale
		wield(rig, wind * 0.1, wind + 0.3, 1.3)
		-- за мечом ледяные дуги, каждая выше прошлой
		for i = 0, LOW and 1 or 2 do
			slash(function()
				return CF((alive(rig) and rig.feetAt or c.feet) + V(0, (1.6 + 1.1 * i) * k, 0)) * ANG(-PI / 2 + 0.16, 0, 0) * ANG(0, 0, -2.2 * i)
			end, (5.4 - 0.5 * i) * k, 0.42, { sweep = 5, flat = 1, wait = wind * (0.2 + 0.18 * i) })
		end
		-- снег и искры поднимает спиралью
		local n = few(26)
		local list = {}
		for i = 1, n do
			list[i] = hold(i % 3 == 0 and "rimeflake1" or "rimeflake2", i % 2 == 0 and WHITE or PALE, NEON)
		end
		Forms.act(wind, list, function(_, q)
			local p = alive(rig) and rig.feetAt or c.feet
			for i, h in ipairs(list) do
				local u = math.clamp(q * 1.5 - 0.5 * i / n, 0, 1)
				local a = i * 2.4 + u * 7
				local r = 8.5 * (1 - 0.55 * u)
				local z = 0.6 * math.sin(u * PI) + 0.005
				Forms.put(h, CF(p + round(a) * r + V(0, 9 * u * u, 0)) * ANG(a, a * 0.7, 0), V(z, z, z))
			end
		end)
		for i = 0, 1 do
			ring(c.feet, 3, 10, { life = 0.45, wait = wind * (0.3 + 0.25 * i), high = 0.8 })
		end
		frost(c.feet, 9, wind + 0.4, { run = wind })
		if focus then
			Cine.night(0.7, wind + S.WaltzBreak + 0.7, NIGHT)
			Cine.hold(-6, wind)
		end
	end
	function FIRE.waltz(shapes, c, heroId, focus)
		local R, rig = shapes[1].r, c and c.rig
		local g = c and c.feet or shapes[1].a
		local here, B = under(rig, g), S.WaltzBreak
		local turn = rng:NextNumber(0, TAU)
		if focus then
			flash(0.7)
			Cine.hold(11, B + 0.5)
		end
		star(function()
			return here() + V(0, 2.5, 0)
		end, R * 1.5, 0.42)
		Light.flare(g + V(0, 3, 0), 18, COLD, 0.35)
		ring(here, R * 0.25, R * 1.15, { life = 0.8, high = 1.2 })
		ring(here, R * 0.2, R * 0.8, { life = 0.95, wait = 0.08, dir = -1, high = 1.6 })
		streaks(here, R * 1.45, 0.9, { turn = turn })
		streaks(here, R * 0.9, 0.7, { turn = turn + 1.3, wait = 0.07 })
		frost(here, R * 1.2, 2.3)
		haze(here, R * 1.8, B + 1.4, { n = 11 })
		-- цветок: крупные снаружи, мелкие между ними ближе
		bloom(g, 10, R * 0.62, R * 0.72, { stand = B, tilt = 0.82, turn = turn, shards = 5, speed = 32, wide = 1.05 })
		bloom(g, 8, R * 0.86, R * 0.4, { stand = B - 0.05, tilt = 1.0, turn = turn + 0.3, shards = 2, wait = 0.07, wide = 1.1 })
		-- завитки над цветком, холодный пар бьёт вверх
		for i = 1, few(7) do
			local o = round(turn + i / few(7) * TAU)
			curl(g + o * R * rng:NextNumber(0.35, 0.8) + V(0, 0.5, 0), o, R * rng:NextNumber(0.2, 0.48), 0.6, 0.04 * i)
		end
		for i = 1, few(9) do
			local o = round(turn + i * 2.4)
			mist(here() + o * 3 + V(0, 2, 0), o * rng:NextNumber(5, 11) + V(0, rng:NextNumber(20, 34), 0), 3, 0.75, 0.02 * i)
		end
		-- тонкие дуги наклонно вокруг цветка, крутятся, пока он стоит
		for i = 1, LOW and 1 or 3 do
			local h = Light.hoop("solid", { bright = 1.5 })
			local tilt = ANG(0.16 * (i - 2), i, 0.14 * (i % 2 * 2 - 1))
			Forms.act(B, { h }, function(t, k)
				Light.putHoop(h, CF(here() + V(0, 1.2 + 1.2 * i, 0)) * tilt * ANG(0, t * (i % 2 == 0 and -5 or 6), 0), R * (0.5 + 0.14 * i) * out3(t / 0.2), 0.3 * (1 - k * k), i == 2 and WHITE or COLD, 0.15 + 0.85 * ss(0.6, 1, k), 0.55 - 0.3 * k)
			end)
		end
		snow(here, R * 1.2, 11, B + 1.2, 34, { pace = function(t)
			return t < B and 0.8 or 8
		end })
		roll(g, rig, { rows = 5, high = 6.5, speed = 50, life = 1 })
		boom(g, 1.5, focus)
		-- ЛОПНУЛ
		when(B, function()
			local p = here()
			if focus then
				flash(0.7)
			end
			star(p + V(0, 3, 0), R * 1.25, 0.36)
			ring(here, R * 0.6, R * 1.65, { life = 0.6, high = 1.5 })
			ring(here, R * 0.4, R * 1.3, { life = 0.65, wait = 0.07, dir = -1 })
			for i = 1, few(12) do
				local o = round(i / few(12) * TAU)
				mist(p + o * R * 0.6 + V(0, 2, 0), o * 30 + V(0, 8, 0), 3.6, 0.7)
			end
			roll(p, rig, { rows = 7, high = 9.5, speed = 60, life = 1.2 })
			local color, mat = kit.stuff(p)
			Swell.rocks(p + V(0, 0.5, 0), color, mat, { n = few(24), r = R * 0.7, speed = 56, size = 3.4, slab = 0.3, open = true })
			Fx.heroSound(heroId, "h3", p)
			boom(p, 1.7, focus)
		end)
	end

	---------------------------------------------------------------------------
	-- SILENT SNOWFALL, микро-ульта. Пошёл снег, стемнело. Коснулась мечом земли: иней кольцами уходит от неё, на каждом кольце встают кристаллы, всё выше и выше. Снег застыл в воздухе. Она отвернулась, взмах, и всё взорвалось разом
	function READY.whiteout(c, shapes, wind, heroId, focus)
		local rig = c.rig
		local R = shapes[3] and shapes[3].r or 17
		wield(rig, wind * 0.15, wind + 0.4, 1.4)
		snow(function()
			return alive(rig) and rig.feetAt or c.feet
		end, R * 1.1, 17, wind + S.SnowBreak, 46, { pace = function(t) -- к концу замирает прямо в воздухе
			return 6 * (1 - ss(wind + 0.5, wind + 1, t)) + 0.05
		end })
		-- над ней медленно раскрывается огромная снежинка и опускается на землю вместе с мечом
		seal(function(t)
			local k = rig.scale
			local p = alive(rig) and rig.feetAt or c.feet
			return CF(p + V(0, (7.5 * (1 - ss(wind * 0.72, wind, t)) + 0.12) * k, 0)) * ANG(-PI / 2, 0, 0)
		end, function(t)
			return R * (0.45 * out3(t / (wind * 0.7)) + 0.5 * ss(wind * 0.72, wind, t))
		end, wind + 0.55, { spin = 0.8, fade = 0.72 })
		draw(c.feet, function()
			return alive(rig) and mouth(rig, 3.6) or nil
		end, wind * 0.8, 26, 15)
		for i = 0, LOW and 1 or 2 do
			ring(c.feet, 14 - 2 * i, 3, { life = wind * 0.45, wait = wind * (0.12 + 0.24 * i), dir = -1, high = 0.8 })
		end
		if focus then
			Cine.night(0.78, wind + S.SnowBreak + 1.1, NIGHT)
			Cine.hold(-9, wind)
		end
	end
	function FIRE.whiteout(shapes, c, heroId, focus)
		local rig = c and c.rig
		local g = c and c.feet or shapes[1].a
		local here = under(rig, g)
		local B, last = S.SnowBreak, shapes[#shapes]
		local R, W = shapes[3].r, last.r
		local lens = flatDir(eye() - g)
		local turn = rng:NextNumber(0, TAU)
		if focus then
			Cine.hold(15, B + 0.8)
		end
		star(function()
			return here() + V(0, 1.5, 0)
		end, 11, 0.4)
		frost(here, R * 1.25, B + 1.2, { run = S.SnowRing[3] + 0.15 })
		haze(here, R * 1.7, B + 0.9, { n = 13, thick = 0.7 })
		-- ТРИ КОЛЬЦА, каждое шире и выше
		local rows = { { 7, 0.36, 6, 0.8 }, { 10, 0.62, 10, 0.62 }, { 13, 0.92, 15, 0.42 } }
		for i, e in rows do
			when(S.SnowRing[i], function()
				local at, r = here(), R * e[2]
				ring(here, r * 0.4, r * 1.35, { life = 0.6, high = 1.3, dir = i % 2 == 0 and -1 or 1 })
				streaks(here, r * 1.5, 0.75, { turn = turn + i })
				bloom(at, e[1], r, e[3], { stand = B - S.SnowRing[i] + 0.015 * (3 - i), tilt = e[4], turn = turn + i * 0.9, shards = 4, speed = 40, chunk = 1.1, wide = 0.95 })
				for j = 1, few(3 + i) do
					local o = round(turn + j / few(3 + i) * TAU + i)
					curl(at + o * r * rng:NextNumber(0.8, 1.2), o, (3 + 1.5 * i) * rng:NextNumber(0.6, 1.1), 0.55, 0.03 * j)
				end
				roll(at, rig, { rows = 2 + i, high = 3 + i, speed = 52, life = 0.8 })
				Light.flare(at + V(0, 3, 0), 9 + 3 * i, COLD, 0.3)
				Fx.heroSound(heroId, "s3", at)
				boom(at, 0.7 + 0.25 * i, focus)
			end)
		end
		-- ТИШИНА: от неё по льду в последний раз пробегает тонкая волна света
		when(B - 0.42, function()
			for i = 0, 1 do
				ring(here, W * 0.95, 4, { life = 0.4, wait = 0.05 * i, dir = -1, high = 0.7 })
			end
			if focus then
				Cine.hold(-6, 0.4)
			end
		end)
		-- ВСЁ ЛОПНУЛО
		when(B, function()
			local p = here()
			local back = -lens
			if focus then
				flash(0.78)
				Cine.hold(17, 0.9)
			end
			-- взмах, от которого всё рассыпалось
			if rig and alive(rig) then
				slash(CF(p + V(0, 2.6 * rig.scale, 0)) * ANG(-PI / 2 + 0.14, 0, 0) * ANG(0, 0, turn), 7.5 * rig.scale, 0.45, { sweep = 5.2, flat = 1 })
			end
			star(p + back * W * 0.45 + V(0, 9, 0), W * 2, 0.55)
			for i = 1, LOW and 2 or 5 do
				local o = ANG(0, (i - 3) * 0.75, 0) * back
				star(p + o * W * 0.75 + V(0, 5, 0), W * 0.8, 0.4, { wait = 0.03 * (i * 2 % 5) })
			end
			Light.flare(p + back * 8 + V(0, 8, 0), 30, COLD, 0.4)
			for i = 0, 2 do
				ring(here, 4, W * (0.9 + 0.3 * i), { life = 0.6 + 0.12 * i, wait = 0.08 * i, high = 2 - 0.4 * i, dir = i % 2 == 0 and 1 or -1 })
			end
			streaks(here, W * 1.4, 0.7)
			-- белые волны холода стеной уходят во все стороны
			for i = 1, few(20) do
				local o = round(i / few(20) * TAU)
				mist(p + o * W * 0.35 + V(0, 2 + i % 3 * 3, 0), o * rng:NextNumber(40, 62) + V(0, rng:NextNumber(4, 18), 0), 6, 0.9, 0.01 * (i % 5))
			end
			shards(p + back * W * 0.4 + V(0, 7, 0), few(34), 44, 2.6, { r = 9, way = back * 0.3, up = 0.5, floor = p.Y + 0.2, life = 1.2 })
			roll(p, rig, { rows = 8, high = 15, speed = 66, life = 1.5 })
			local color, mat = kit.stuff(p)
			Swell.rocks(p + V(0, 1, 0), color, mat, { n = few(34), r = R * 0.6, speed = 70, size = 4.4, slab = 0.4, open = true })
			-- тихий хвост: снег ещё сыплется на пустую делянку
			snow(here, W, 16, 1.9, 44, { pace = function()
				return 9
			end })
			Fx.heroSound(heroId, "h4", p)
			boom(p, 3, focus)
		end)
	end

	---------------------------------------------------------------------------
	function Rime.swing(rig, kind, shapes, wind, heroId, focus)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local way = s.d or (kind == "pillar" and s.a - stand.Position) or stand.LookVector
		local dir = V(way.X, 0, way.Z).Magnitude < 0.12 * way.Magnitude and flatDir(stand.LookVector) or flatDir(way) -- бьёт под себя: смотрит, куда смотрела
		local c = { rig = rig, kind = kind, heroId = heroId, t0 = os.clock(), dir = dir, feet = ground(stand.Position + V(0, 1, 0)) }
		casts[shapes] = c
		rig:dance(kind, wind, dir, s.d and s.d.Y or 0)
		READY[kind](c, shapes, wind, heroId, focus)
	end
	function Rime.burst(shapes, kind, heroId, focus)
		FIRE[kind](shapes, casts[shapes], heroId, focus)
	end
	function Rime.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > 6 then
				casts[shapes] = nil
			end
		end
	end
	Fx.Rime = Rime
	return Rime
end
