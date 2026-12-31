-- АЛЫЙ ЗАКАТ: чем бьёт Tolm. Всё красное, голубой только редкой искрой, огня нет совсем (слово владельца, 2026-12-31).
-- slash: взмах цельным полумесяцем. shock: ударная волна мазками.
-- dust: волна пыли одним телом. wisp: пыль уносит длинной мягкой полосой. Молнии, сеть и плиты лежат в Dusk.
-- blaze, sweep, rend, soot: удар E по ролику владельца: энергия на мече, взмах вокруг себя, рваный полумесяц, чёрный след. cut: чистый разрез. wall: из раскола в земле стеной бьёт свет. ember: место удара тлеет.
-- Ветра, смерчей и водоворотов у него нет: он мечник, а не маг воздуха (слово владельца, 2026-12-31).
-- Формы: FxDuskMightMesh (полумесяц, разрез, свет из раскола, кольцо), FxDuskCutMesh, FxDuskCoilMesh (клинок из света), FxDuskRendMesh, FxDuskDustMesh, их пишет tools/model/fx_forms.py. Краска уже в вершинах: край белый, тело алое, хвост чёрный.
return function(Fx, lib, Swell, Dusk)
	local S = {}
	local kit, Forms, Light = Fx.kit, Fx.Forms, Fx.Light
	local lie, flatDir = lib.lie, lib.flatDir
	local hold, ss, over = Swell.hold, Forms.ss, Forms.over
	local tone = Dusk.tone
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local CREAM, RED, DEEP, ICE = hex("FFF1EE"), hex("FF2032"), hex("8E0A1C"), hex("8FE9FF")
	local SAND, DUNE = hex("C79A78"), hex("9C6A58")
	local TAU, UP, HIDE = math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local MESH = Forms.solid("duskroll1") -- без Mesh API формы собраны из брусков: берём только главные слои
	-- цвет детали умножается на краску вершин: белый её не меняет, чёрный даёт тень-подложку. У брусков краски нет, поэтому красим их сами
	local HOT, BODY, BACK = Color3.new(1, 1, 1), MESH and Color3.new(1, 1, 1) or RED, MESH and hex("5A1420") or DEEP
	local rng = Random.new()
	S.CREAM, S.RED, S.DEEP, S.ICE = CREAM, RED, DEEP, ICE

	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 1e4, 0)
	end
	-- своя краска у формы; на листе туши всё, что светится, белое или чёрное
	local function set(h, cf, size, color, tr)
		if h then
			Forms.put(h, cf, size)
			tone(h, color)
			Forms.fade(h, math.clamp(tr, 0, 1))
		end
	end
	-- наклон к камере: ближний край вниз, дальний вверх. Так форма повёрнута лицом к игроку и не закрывает героя
	function S.toward(g, a)
		local lens = flatDir(eye() - g)
		return CFrame.fromAxisAngle(V(lens.Z, 0, -lens.X), a)
	end
	local function out3(k) -- быстро вылетело, потом тормозит
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end

	---------------------------------------------------------------------------
	-- ВОЛНА ПЕСКА от точки g: радиус r0 -> r1, гребень высотой high. o: life, wait, color, tilt (край у камеры прижат к земле, чтобы не закрыть героя)
	function S.dust(g, r0, r1, high, o)
		o = o or {}
		local life = o.life or 0.8
		local base = lie(g, life + (o.wait or 0) + 0.1)
		local color = o.color or kit.stuff(g):Lerp(SAND, 0.4):Lerp(hex("7E3638"), 0.42)
		local far = V(eye().X - g.X, 0, eye().Z - g.Z).Magnitude * 0.8 -- до камеры волна не докатывается: закрыла бы экран
		r1 = math.min(r1, math.max(far, r0 * 1.5))
		local cloud = Light.card("smoke_ring") -- мягкая пыль под волной, лежит на земле
		local b = MESH and (not LOW or r1 > 30) and hold("duskroll2", color:Lerp(HOT, 0.3), SMOOTH) or nil
		local turn, spin = rng:NextNumber(0, TAU), rng:NextNumber() < 0.5 and 1 or -1
		local slope = S.toward(g, o.tilt or 0.1)
		local a = MESH and hold("duskroll1", color, SMOOTH) or nil -- из брусков волна похожа на булыжники: там хватает мягкой пыли
		Forms.act(life, { cloud, a, b }, function(_, k)
			local go = out3(k)
			local r = r0 + (r1 - r0) * go
			local y = high / 0.3 * over(ss(0, 0.16, k)) * (1 - 0.7 * ss(0.25, 1, k))
			local tr = 0.42 + 0.58 * ss(0.2, 0.85, k) -- сквозь пыль видно землю: плотная она лежала блином
			local at = CF(base.p) * slope
			local cf = at * ANG(0, turn + spin * 0.7 * go, 0)
			if a then
				Forms.put(a, cf, V(r, y, r))
				Forms.fade(a, tr)
			end
			Light.putCard(cloud, CF(base.p + V(0, 0.6 + 0.6 * k, 0)) * ANG(0, turn, 0) * Light.FLAT, r * 2.5, r * 2.5, color, 0.62 + 0.38 * ss(0.3, 0.95, k), 1)
			if b then -- вторая волна ниже и чуть отстаёт
				local r2 = r * (0.66 + 0.14 * k)
				Forms.put(b, cf * ANG(0, 1.3 + spin * 0.4 * go, 0), V(r2, y * 0.8, r2))
				Forms.fade(b, math.min(1, tr + 0.15))
			end
		end, o.wait)
	end
	-- ПОЛОСА ПЫЛИ: из p летит по v, вытягивается, загибается вверх и тает. Вместо круглых клубов
	function S.wisp(p, v, size, life, wait)
		life = life or rng:NextNumber(0.5, 0.8)
		local h = Light.line("glow", { bright = 1, le = 0 })
		local color = rng:NextNumber() < 0.4 and DUNE or SAND
		local side = v:Cross(UP) * rng:NextNumber(-0.12, 0.12)
		Forms.act(life, { h }, function(_, k)
			local a, b = out3(math.max(0, k * 1.15 - 0.22)), out3(k * 1.05)
			local reach = v * life * 0.62
			local function at(u)
				return p + reach * u + side * life * u * u + V(0, size * 0.55 * u * u, 0)
			end
			local w = size * (0.5 + 0.8 * k)
			Light.put(h, at(a), at(b), w * 0.45, w, color, 0.35 + 0.65 * k ^ 1.5, 0.6 + 0.4 * k)
		end, wait)
	end

	---------------------------------------------------------------------------
	-- ВЗМАХ КИСТЬЮ. cf: место или функция(t), дуга в плоскости XY, нос идёт по часовой. r: радиус
	-- o: sweep (сколько радиан пролетает), wait, slim (узкий, для частых ударов), thick, glow = false. Слои: тень отстаёт, тело, белые волокна впереди
	function S.slash(cf, r, life, o)
		o = o or {}
		local name = "duskmoon1" -- цельное тело: пучок ниток терялся на фоне
		local body = hold(name, BODY, NEON)
		local hair = o.flat ~= 1 and hold("duskarc1", CREAM, NEON) or nil -- у взмаха по кругу своё белое лезвие, второе слепит
		local back = MESH and not (LOW and o.slim) and hold(name, BACK, NEON) or nil
		local glow = Light.card("soft_glow")
		local sweep, thick, flat = o.sweep or 2.2, o.thick or 1, o.flat or 0.74 -- flat: насколько дуга сплющена, иначе она похожа на радугу
		Forms.act(life, { body, glow, back, hair }, function(t, k)
			local at = typeof(cf) == "function" and cf(t) or cf
			if not at then
				return true
			end
			-- сорвался мгновенно, почти весь путь за первую четверть, потом долго докручивается
			local go = 1 - (1 - math.min(1, k * 1.12)) ^ 4.5
			local late = 1 - (1 - math.clamp(k * 1.12 - 0.05, 0, 1)) ^ 3
			local s = r * (0.78 + 0.24 * go + 0.05 * k)
			local thin = 1 - 0.75 * ss(0.4, 1, k)
			if o.cut then -- разрез: дуга проходит через саму точку, а не вокруг неё. Несколько таких скрещиваются, а не складываются в кольцо
				at *= CF(0, -s * flat * 0.62, 0)
			end
			-- камера вплотную (удар под себя): взмах тает, а не закрывает экран
			local shy = o.flat == 1 and 1 - ss(r * 0.95, r * 1.5, (eye() - at.Position).Magnitude) or 0
			set(body, at * ANG(0, 0, sweep * (0.5 - go)), V(s * 1.12, s * flat, s * 1.5 * thick * thin), BODY, math.max(shy, ss(0.42, 0.95, k)))
			set(hair, at * ANG(0, 0, sweep * (0.5 - go) - 0.06) * CF(0, 0, -0.012 * r), V(s * 1.13, s * flat, s * 0.9 * thin) * 1.03, CREAM, 0.35 + 0.65 * ss(0.22, 0.7, k))
			set(back, at * ANG(0, 0, sweep * (0.5 - late) + 0.1) * CF(0, 0, 0.02 * r), V(s * 1.1, s * flat, s * 1.2 * thin) * 0.96, BACK, math.max(shy, 0.12 + 0.88 * ss(0.55, 1, k)))
			Light.putCard(glow, at, s * 2.9, s * 2.9, RED, 0.72 + 0.28 * ss(0.1, 0.7, k), 1.1)
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- УДАРНАЯ ВОЛНА мазками. g: место на земле или CFrame (ось Y поперёк кольца), радиус r0 -> r1. o: life, wait, high (насколько стоит краем вверх), dir
	function S.shock(g, r0, r1, o)
		o = o or {}
		local free = typeof(g) == "CFrame"
		local life = o.life or 0.6
		local base = not free and lie(g, life + (o.wait or 0) + 0.1) or nil
		local a, b = hold("duskring1", BODY, NEON), hold("duskshock1", HOT, NEON)
		local c = MESH and not LOW and hold("duskshock1", BACK, NEON) or nil
		local turn, dir = rng:NextNumber(0, TAU), o.dir or 1
		if not free then -- до камеры волна не доезжает: ближний край закрыл бы пол-экрана
			local far = V(eye().X - g.X, 0, eye().Z - g.Z).Magnitude * 0.72
			r0, r1 = math.min(r0, far), math.min(r1, far)
		end
		Forms.act(life, { a, b, c }, function(_, k)
			local go = 1 - (1 - k) ^ 2.8
			local r = r0 + (r1 - r0) * go
			local at = (free and g or CF(base.p + V(0, 0.35, 0))) * ANG(0, turn, 0)
			local y = r * (o.high or 1) * (1 - 0.8 * ss(0.3, 1, k))
			local shy = r1 < r0 and 1 - ss(0, 0.3, k) or 0 -- волна к середине проступает, а не выскакивает
			local look = eye() - at.Position
			local gap = V(V(look.X, 0, look.Z).Magnitude - r, look.Y, 0).Magnitude
			shy = math.max(shy, 1 - ss(4, 9, gap)) -- кольцо прошло у самой камеры: тает, а не закрывает экран
			set(a, at * ANG(0, dir * 1.4 * go, 0), V(r, y, r), BODY, math.max(shy, ss(0.35, 0.95, k)))
			set(b, at * ANG(0, dir * 2.2 * go + 1, 0), V(r, y, r) * 1.05, HOT, math.max(shy, 0.05 + 0.95 * ss(0.2, 0.75, k)))
			set(c, at * ANG(0, dir * 1.0 * go + 2, 0), V(r, y * 0.6, r) * 0.88, BACK, math.max(shy, 0.15 + 0.85 * ss(0.4, 1, k)))
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- ЧИСТЫЙ РАЗРЕЗ: тонкий, оба конца острые, середина белая, по краям алый. Почти прямой. cf: середина, режет вдоль X, чуть выгнут в +Y
	-- Клинок пролетел от одного конца к другому за миг, потом хвост догоняет нос: видно, куда рубили. Из лучей, поэтому с ребра он не пропадает
	-- r: половина длины, o: wait, fly (скорость, куда несёт), wide (толщина, 1 обычная), bend (насколько выгнут), flip (рубит справа налево)
	function S.cut(cf, r, life, o)
		o = o or {}
		local list, FAT = {}, r * 0.085 * (o.wide or 1)
		local kinds = { { "glow", RED, 5.2, 0.35, 1.3 }, { "solid", RED, 1.7, 0.05, 1.4 }, { "solid", CREAM, 0.85, 0, 2 } }
		for i, e in kinds do -- каждый слой из двух половин: от середины к концам сходит на нет
			for j = 0, 1 do
				list[i * 2 - 1 + j] = Light.line(e[1], { bright = e[5], n = 6, z = 0.1 * i })
			end
		end
		local bend, dir = r * (o.bend or 0.2), o.flip and -1 or o.flip == nil and rng:NextNumber() < 0.5 and -1 or 1
		Forms.act(life, list, function(t, k)
			local at = cf + (o.fly or Vector3.zero) * t * (1 - 0.45 * k)
			local u1 = -1 + 2 * out3(t / 0.085)
			local u0 = -1 + 1.5 * ss(0.4, 1, k) ^ 1.3
			if u1 - u0 < 0.05 then
				u1 = u0 + 0.05
			end
			local function p(u)
				return at * V(dir * u * r, -bend * u * u, 0)
			end
			local um = (u0 + u1) / 2
			local slope = function(u) -- касательная
				return at:VectorToWorldSpace(V(dir * r, -2 * bend * u, 0))
			end
			local thin = (1 - 0.92 * ss(0.25, 0.9, k)) * FAT
			local shy = 1 - ss(r * 0.35, r * 0.8, (eye() - at.Position).Magnitude) -- у самой камеры не слепит
			for i, e in kinds do
				local w = thin * e[3]
				for j, q in { u0, u1 } do
					local h = (q - um) / 3
					local tr = math.max(shy, e[4] + (1 - e[4]) * ss(0.6, 1, k))
					Light.put(list[i * 2 - 2 + j], p(um), p(q), w, 0.02, e[2], tr, tr, p(um) + slope(um) * h, p(q) - slope(q) * h)
				end
			end
		end, o.wait)
	end
	---------------------------------------------------------------------------
	-- ЭНЕРГИЯ НА МЕЧЕ: рваные белые сгустки с алым краем дрожат у точки at(i, t), пока он копит удар. size: размер, from и till: когда. Перед ударом гаснут
	local INK = Color3.new(0.03, 0.01, 0.02)
	local function facing(p, along) -- форма лицом к камере, её X вдоль along
		local z = eye() - p
		z = z.Magnitude > 0.1 and z.Unit or Vector3.zAxis
		local x = along - z * along:Dot(z)
		x = x.Magnitude > 0.05 and x.Unit or z:Cross(UP).Unit
		return CFrame.fromMatrix(p, x, z:Cross(x), z)
	end
	function S.blaze(at, size, from, till)
		local n, list = LOW and 2 or 4, {}
		for i = 1, n do
			list[i] = hold("duskrend" .. i % 3 + 1, i % 2 == 0 and RED or HOT, NEON)
		end
		local glow = Light.board("glow", { bright = 1.7, z = 0.4 })
		list[n + 1] = glow
		Forms.act(till - from, list, function(t, k)
			local seen = ss(0, 0.25, k) * (1 - ss(0.86, 1, k))
			for i = 1, n do
				local p, along = at(i, t + from)
				if not p then
					return true
				end
				local z = size * (i % 2 == 0 and 1.25 or 0.85) * (0.8 + 0.25 * math.sin(t * 23 + i * 2.2)) * seen + 0.01
				set(list[i], facing(p, along) * ANG(0, 0, 0.5 * math.sin(t * 17 + i * 3)) * CF(0, 0, i % 2 == 0 and -0.25 or 0.1), V(z, z * 0.8, z * 0.5), i % 2 == 0 and RED or HOT, i % 2 == 0 and 0.35 or 0.02)
				if i == 1 then
					Light.show(glow, p, z * 5, RED, 1 - 0.7 * seen)
				end
			end
		end, from)
	end
	-- ШИРОКИЙ ВЗМАХ ВОКРУГ СЕБЯ на уровне пояса: белое лезвие, алое тело, чёрная окантовка. at(): где герой, f: куда смотрит удар, r: радиус. Край у камеры ниже: героя видно
	function S.sweep(at, f, r, life, o)
		o = o or {}
		local ink, body = hold("duskmoon1", INK, SMOOTH), hold("duskmoon1", HOT, NEON)
		local hair, thin = hold("duskarc1", CREAM, NEON), not LOW and hold("duskarc1", INK, SMOOTH) or nil
		local glow = Light.card("soft_glow")
		local turn = 5.4
		local phi = math.atan2(-f.X, -f.Z) + turn -- в конце тяжёлая часть дуги стоит перед ним
		Forms.act(life, { ink, body, hair, glow, thin }, function(t, k)
			local p = at()
			local go = 1 - (1 - math.min(1, t / 0.2)) ^ 3
			local flat = CF(p) * S.toward(p, o.tilt or 0.12) * ANG(-math.pi / 2, 0, 0)
			local x = r * (0.62 + 0.38 * go + 0.06 * k)
			local slim = 1 - 0.85 * ss(0.3, 1, k)
			local tr = ss(0.55, 1, k)
			local a = phi - turn * go - 0.25 * k
			set(ink, flat * ANG(0, 0, a + 0.07) * CF(0, 0, -0.25), V(x * 1.07, x * 1.07, r * 0.8 * slim), INK, 0.1 + 0.9 * ss(0.4, 0.95, k))
			set(body, flat * ANG(0, 0, a), V(x, x, r * 1.1 * slim), HOT, tr)
			set(hair, flat * ANG(0, 0, a - 0.35) * CF(0, 0, 0.35), V(x * 0.93, x * 0.93, r * 0.9 * slim), CREAM, 0.05 + 0.95 * ss(0.3, 0.8, k))
			set(thin, flat * ANG(0, 0, a + 1.5), V(x * 1.1, x * 1.1, r * 0.7 * slim), INK, 0.2 + 0.8 * ss(0.35, 0.9, k))
			Light.putCard(glow, flat, x * 2.9, x * 2.9, RED, 0.55 + 0.45 * ss(0.1, 0.8, k), 1.1)
		end, o.wait)
	end
	-- ПОЛУМЕСЯЦ РВЁТСЯ: толстая белая дуга энергии вспыхивает перед героем, миг стоит цельной, потом распадается на рваные куски, они плывут наружу и тают
	-- g(): середина круга, f: куда, r: радиус, span: дуга в радианах, size: толщина. over_: дуга давления над ней (false: не надо)
	function S.rend(g, f, r, span, size, life, o)
		o = o or {}
		local n = LOW and 5 or 9
		local list, info = {}, {}
		for i = 1, n do
			local u = (i - 0.5) / n * 2 - 1
			list[i] = hold("duskrend" .. i % 3 + 1, HOT, NEON)
			info[i] = { u = u, fat = math.max(0.45, math.cos(u * 1.15)) * rng:NextNumber(0.85, 1.2), way = rng:NextNumber(0.6, 1.5), up = rng:NextNumber(-0.2, 1), w = rng:NextNumber(-1, 1), i = i }
		end
		if not LOW then
			for i = 1, n do
				list[n + i] = hold("duskrend" .. (i + 1) % 3 + 1, RED, NEON)
			end
		end
		local glow, band = Light.board("glow", { bright = 1.7 }), o.band ~= false and hold("duskband1", hex("FFD9DC"), NEON) or nil
		table.insert(list, glow)
		table.insert(list, band)
		local side = V(-f.Z, 0, f.X)
		Forms.act(life, list, function(t, k)
			local c = g()
			local born = out3(t / 0.1)
			local apart = ss(0.2, 1, k)
			local far = r * (0.72 + 0.28 * born)
			for i, e in info do
				local a = e.u * span / 2 * (1 + 0.22 * apart)
				local o2 = f * math.cos(a) + side * math.sin(a)
				local p = c + o2 * (far + 10 * apart * e.way) + V(0, 1.2 * size * 0.3 + 3 * e.up * apart - 3 * apart * apart, 0)
				local z = size * e.fat * (0.4 + 0.6 * over(ss(0.012 * i, 0.012 * i + 0.09, t))) * (1 - 0.94 * ss(0.16, i % 3 == 2 and 0.5 or 0.95, k) ^ 0.6) * (1 + 0.07 * math.sin(t * 34 + i * 2))
				if o.clear then -- кольцом вокруг героя: между ним и камерой только мелочь
					z *= 1 - 0.85 * ss(-0.15, 0.5, o2:Dot(flatDir(eye() - c)))
				end
				z *= ss(4, 8, (eye() - p).Magnitude) -- у самой камеры не слепит
				local along = side * math.cos(a) - f * math.sin(a)
				local cf = facing(p, along) * ANG(0, 0, e.w * (0.25 + 1.2 * apart))
				set(list[i], cf, V(z * 1.15, z * 0.8, z) + Vector3.one * 0.01, HOT, ss(0.85, 1, k))
				if not LOW then
					set(list[n + i], cf * CF(0, 0, -0.4 * z) * ANG(0, 0, 0.4), V(z * 1.5, z * 1.15, z) + Vector3.one * 0.01, RED, 0.25 + 0.75 * ss(0.5, 1, k))
				end
			end
			Light.show(glow, c + f * far * 0.8 + V(0, size * 0.4, 0), r * 3 * born, RED, 0.25 + 0.75 * ss(0.05, 0.7, k))
			local b = 1 - (1 - math.min(1, t / 0.45)) ^ 2.5
			set(band, CFrame.fromMatrix(c + f * r * 1.15, side, UP) * ANG(-0.9 + 1.5 * b, 0, 0), V(r * 2.2, r * (0.35 + 0.75 * b), r * (0.35 + 0.75 * b)), hex("FFD9DC"), 0.62 + 0.38 * ss(0.05, 0.4, t))
		end, o.wait)
	end
	-- ЧЁРНЫЙ СЛЕД: дуга гари на земле там, где прошёл клинок. Лежит на полу и падает вместе с ним
	function S.soot(g, f, r, life) -- g: место или функция
		local base = typeof(g) ~= "function" and lie(g, life + 0.1)
		local a, b = hold("duskmoon1", INK, SMOOTH), MESH and hold("duskarc1", INK, SMOOTH) or nil
		local phi = math.atan2(-f.X, -f.Z)
		Forms.act(life, { a, b }, function(_, k)
			local at = CF((base and base.p or g()) + V(0, 0.35, 0)) * ANG(-math.pi / 2, 0, 0) * ANG(0, 0, phi)
			set(a, at, V(r, r, 0.25), INK, 0.15 + 0.7 * ss(0.3, 1, k))
			set(b, at * ANG(0, 0, 0.5) * CF(0, 0, 0.1), V(r * 1.15, r * 1.15, 0.2), INK, 0.35 + 0.65 * ss(0.2, 0.9, k))
		end)
	end
	-- СВЕТ ИЗ РАСКОЛА: разрез в земле от a до b разошёлся, и из него стеной бьёт красный свет, потом щель закрывается.
	-- a, b: места или функция(t), которая вернёт оба. high: высота. o: wait, wide (ширина щели), rise (за сколько поднялась), hold (доля жизни во весь рост), run (растёт от a к b за столько секунд), seen
	function S.wall(a, b, high, life, o)
		o = o or {}
		local fn = typeof(a) == "function" and a
		local w1 = hold("duskwall1", HOT, NEON)
		local w2 = MESH and not LOW and hold("duskwall1", BACK, NEON) or nil
		local line = Light.line("glow", { bright = 1.4 })
		-- сама стена это столбы мягкого света по всей длине, твёрдая только раскалённая щель: сплошная стена похожа на палатку
		local rays, SHAFT = {}, o.rays or LOW and 3 or 5
		for i = 1, SHAFT do
			rays[i] = { Light.line("glow", { bright = 1.6 }), rng:NextNumber(0.7, 1.2), rng:NextNumber(0, 6) }
		end
		local wide, rise, run = o.wide or 1.6, o.rise or 0.1, o.run or 0.05
		local list = { w1, line }
		for i, e in rays do
			list[i + 2] = e[1]
		end
		table.insert(list, w2)
		Forms.act(life, list, function(t, k)
			local p, q = a, b
			if fn then
				p, q = fn(t)
			end
			if not p then
				return true
			end
			q = p:Lerp(q, math.max(0.02, out3(t / run)))
			local way = q - p
			local len = math.max(0.1, way.Magnitude)
			local cf = CFrame.lookAt(p, p + way)
			local shut = ss(o.hold or 0.35, 1, k)
			local y = high * over(ss(0, rise, t)) * (1 - shut) * (1 + 0.05 * math.sin(t * 43))
			local x = wide * (0.3 + 0.7 * ss(0, rise * 1.5, t)) * (1 - 0.85 * shut)
			local slit = math.max(0.05, math.min(y * 0.07, x * 0.4))
			set(w1, cf, V(x, slit, len), HOT, ss(0.86, 1, k))
			set(w2, cf, V(x * 1.9, slit * 0.6, len * 0.97), BACK, 0.3 + 0.7 * ss(0.6, 1, k))
			for i, e in rays do
				local u = (i - 0.5) / SHAFT
				local foot = p + way * u
				local tall = y * math.sin(math.pi * (0.12 + 0.76 * u)) * e[2] * (1 + 0.08 * math.sin(t * 31 + e[3])) + 0.05
				local fat = math.max(len / SHAFT * 1.7, 2.2) * (0.5 + 0.5 * (1 - shut))
				Light.put(e[1], foot - V(0, 0.4, 0), foot + V(0, tall * 1.5, 0), fat, fat * 0.7, RED:Lerp(CREAM, 0.25), 0.05 + 0.95 * ss(0.55, 1, k), 1)
			end
			Light.put(line, p + V(0, 0.3, 0), q + V(0, 0.3, 0), 7 * (1 - 0.7 * shut), 7 * (1 - 0.7 * shut), RED, 0.35 + 0.65 * k)
		end, o.wait)
	end
	-- ВОРОНКА ТЛЕЕТ: сеть трещин остывает от алого к почти чёрному, над ней гаснет свет
	-- g: место или функция (герой проваливается вместе с полом: сеть едет под ним)
	function S.ember(g, r, life, turn)
		local live = typeof(g) == "function" and g
		local base = live and { p = live() } or lie(g, life + 0.1)
		if live then
			Forms.act(life, {}, function()
				base.p = live()
			end)
		end
		Dusk.web(base.p, r, { base = base, life = life, run = 0.05, turn = turn, red = true, hot = function(t)
			return 1 - ss(0.1, 1, t / life)
		end })
		Swell.lamp(life, 34, RED, function(t)
			return base.p + V(0, 5, 0), 2.6 * (1 - ss(0.1, 1, t / life))
		end)
	end

	-- КРАСНЫЙ СИЛУЭТ: копия героя одним цветом осталась там, где он пробежал, в конце её сдувает по way. life: сколько стоит, k: 0..1 насколько яркий
	function S.ghost(rig, life, way, k)
		if not rig.model or not rig.model.Parent then
			return
		end
		local from = {}
		for _, p in rig.bare and rig.realBody and rig.realBody() or rig.parts do
			if p.Transparency < 0.5 then
				table.insert(from, p)
			end
		end
		table.sort(from, function(a, b)
			return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
		end)
		local model, mark, list = Instance.new("Model"), Instance.new("Highlight"), {}
		for i = 1, math.min(#from, LOW and 8 or 14) do
			local p = from[i]:Clone()
			for _, o in p:GetChildren() do -- у скина форма лежит в SpecialMesh: её оставляем, картинку снимаем
				if o:IsA("SpecialMesh") then
					o.TextureId = ""
				else
					o:Destroy()
				end
			end
			if p:IsA("MeshPart") then
				p.TextureID = ""
			end
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			p.Color, p.Material, p.Transparency = DEEP, NEON, 0.4
			p.CFrame, p.Parent = from[i].CFrame, model
			list[i] = { p = p, at = p.CFrame, size = p.Size, late = rng:NextNumber(0, 0.2) }
		end
		local tone1 = hex("4A0812"):Lerp(DEEP, k)
		model.Parent = Fx.folder
		-- раскраска героя внутри сетки, поэтому цвет силуэту даёт заливка
		mark.FillColor, mark.OutlineColor, mark.FillTransparency, mark.OutlineTransparency, mark.DepthMode = tone1, RED, 0.35, 0.1, Enum.HighlightDepthMode.Occluded
		mark.Adornee, mark.Parent = model, Fx.folder
		Forms.act(life, { { give = function()
			model:Destroy()
			mark:Destroy()
		end } }, function(_, q)
			local gone = ss(0.5, 1, q)
			mark.FillTransparency, mark.OutlineTransparency = 0.35 + 0.65 * gone, 0.1 + 0.9 * gone
			for _, e in list do
				local u = ss(0.45 + e.late, 1, q)
				e.p.CFrame, e.p.Size = e.at + way * 6 * u * u, e.size * (1 - 0.6 * u)
				e.p.Transparency = 0.4 + 0.6 * gone
			end
		end)
	end
	return S
end
