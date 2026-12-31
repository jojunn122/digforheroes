-- ЗАКАТНОЕ ПЛАМЯ: чем бьёт Tolm (слово владельца, 2026-12-30: острые шипы, разрезы в небе и пыль комками убрать).
-- dust: волна пыли одним телом катится по земле и заворачивается. wisp: пыль уносит длинной мягкой полосой.
-- bloom: взрыв раскрывается, как роза, лепестки круглые, край горит. gush: столб пламени. crown: стена пламени кольцом. halo: небо закручивается.
-- Формы: FxDuskDustMesh, FxDuskFireMesh, FxDuskGushMesh, их пишет tools/model/fx_forms.py.
return function(Fx, lib, Swell, Dusk)
	local E = {}
	local kit, Forms, Light = Fx.kit, Fx.Forms, Fx.Light
	local lie, flatDir = lib.lie, lib.flatDir
	local hold, ss, over = Swell.hold, Forms.ss, Forms.over
	local tone = Dusk.tone
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local CREAM, GOLD, ROSE = hex("FFF4EA"), hex("FFBE73"), hex("FF3F72")
	-- жар уже лежит в вершинах формы (кремовый корень, оранжевый, винный кончик): цвет детали его только подкрашивает. HOT, WARM и COLD ниже
	local SAND, DUNE = hex("E3C48C"), hex("C39C66")
	local TAU, UP, HIDE = math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local MESH = Forms.solid("duskroll1") -- без Mesh API формы собраны из брусков: берём только главные слои
	-- у брусков жара в вершинах нет, поэтому красим их сами
	local HOT, WARM, COLD = MESH and Color3.new(1, 1, 1) or hex("FFB45C"), MESH and hex("FFE2D0") or hex("FF7A45"), MESH and hex("FFB3C4") or ROSE
	local rng = Random.new()
	E.HOT, E.WARM, E.COLD = HOT, WARM, COLD

	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 1e4, 0)
	end
	-- наклон к камере: ближний край вниз, дальний вверх. Так форма повёрнута лицом к игроку и не закрывает героя
	function E.toward(g, a)
		local lens = flatDir(eye() - g)
		return CFrame.fromAxisAngle(V(lens.Z, 0, -lens.X), a)
	end
	local function out3(k) -- быстро вылетело, потом тормозит
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end

	---------------------------------------------------------------------------
	-- ВОЛНА ПЕСКА от точки g: радиус r0 -> r1, гребень высотой high. o: life, wait, color, tilt (край у камеры прижат к земле, чтобы не закрыть героя)
	function E.dust(g, r0, r1, high, o)
		o = o or {}
		local life = o.life or 0.8
		local base = lie(g, life + (o.wait or 0) + 0.1)
		local color = o.color or kit.stuff(g):Lerp(SAND, 0.7)
		local far = V(eye().X - g.X, 0, eye().Z - g.Z).Magnitude * 0.8 -- до камеры волна не докатывается: закрыла бы экран
		r1 = math.min(r1, math.max(far, r0 * 1.5))
		local cloud = Light.card("smoke_ring") -- мягкая пыль под волной, лежит на земле
		local b = MESH and (not LOW or r1 > 30) and hold("duskroll2", color:Lerp(HOT, 0.3), SMOOTH) or nil
		local turn, spin = rng:NextNumber(0, TAU), rng:NextNumber() < 0.5 and 1 or -1
		local slope = E.toward(g, o.tilt or 0.1)
		local a = MESH and hold("duskroll1", color, SMOOTH) or nil -- из брусков волна похожа на булыжники: там хватает мягкой пыли
		Forms.act(life, { cloud, a, b }, function(_, k)
			local go = out3(k)
			local r = r0 + (r1 - r0) * go
			local y = high / 0.3 * over(ss(0, 0.16, k)) * (1 - 0.7 * ss(0.25, 1, k))
			local tr = 0.18 + 0.82 * ss(0.3, 0.95, k)
			local at = CF(base.p) * slope
			local cf = at * ANG(0, turn + spin * 0.7 * go, 0)
			if a then
				Forms.put(a, cf, V(r, y, r))
				Forms.fade(a, tr)
			end
			Light.putCard(cloud, CF(base.p + V(0, 0.6 + 0.6 * k, 0)) * ANG(0, turn, 0) * Light.FLAT, r * 2.5, r * 2.5, color, 0.35 + 0.65 * ss(0.35, 1, k), 1)
			if b then -- вторая волна ниже и чуть отстаёт
				local r2 = r * (0.66 + 0.14 * k)
				Forms.put(b, cf * ANG(0, 1.3 + spin * 0.4 * go, 0), V(r2, y * 0.8, r2))
				Forms.fade(b, math.min(1, tr + 0.15))
			end
		end, o.wait)
	end
	-- ПОЛОСА ПЫЛИ: из p летит по v, вытягивается, загибается вверх и тает. Вместо круглых клубов
	function E.wisp(p, v, size, life, wait)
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
	-- одна форма и её горящий край. Без сеток край рисуем только у главных
	local function pair(name, k, color, edge, bare) -- bare: без края
		return hold(name .. k, color, NEON), not bare and MESH and hold(name .. "rim" .. k, edge, NEON) or nil
	end
	local function set(h, cf, size, color, tr)
		if h then
			Forms.put(h, cf, size)
			tone(h, color)
			Forms.fade(h, tr)
		end
	end
	-- ВЗРЫВ-РОЗА: бутон раскрывается, лепестки ложатся наружу и докручиваются. cf: где и куда смотрит (ось Y), r: радиус в раскрытом виде
	-- o: life, wait, small (бутон поменьше вокруг главного взрыва: без серединки и свечения)
	function E.bloom(cf, r, o)
		o = o or {}
		local life = o.life or 0.75
		local a, ar = pair("duskbloom", 1, COLD, GOLD)
		local b, br = pair("duskbloom", 2, WARM, CREAM)
		local c, cr = nil, nil
		if not LOW and MESH and not o.small then
			c, cr = pair("duskbloom", 2, HOT, CREAM)
		end
		local glow = not o.small and Light.board("glow", { bright = 1.7, z = 0.5 }) or nil
		local turn = rng:NextNumber(0, TAU)
		Forms.act(life, { a, b, ar, br, c, cr, glow }, function(_, k)
			local go = over(math.min(1, k / 0.34))
			local open = ss(0.02, 0.6, k)
			local gone = ss(0.5, 1, k)
			local spin = turn + 1.5 * out3(k)
			local s = r * (0.12 + 0.88 * go) * (1 + 0.12 * gone)
			local at = typeof(cf) == "function" and cf() or cf
			local low = at * CF(0, -0.04 * r, 0) * ANG(0, spin, 0)
			local sa = V(s * (0.45 + 0.55 * open), s * (1.5 - 0.65 * open), s * (0.45 + 0.55 * open))
			set(a, low, sa, COLD, gone ^ 1.2)
			set(ar, low, sa, GOLD, ss(0.62, 1, k))
			local mid = at * ANG(0, -spin * 1.2, 0)
			local sb = V(s * (0.42 + 0.4 * open), s * (1.35 - 0.5 * open), s * (0.42 + 0.4 * open)) * (1 - 0.25 * gone)
			set(b, mid, sb, WARM, ss(0.42, 0.9, k) ^ 1.2)
			set(br, mid, sb, CREAM, ss(0.55, 0.95, k))
			if c then
				local core = at * ANG(0, spin * 1.7 + 1, 0)
				local sc = sb * (0.62 - 0.2 * ss(0.3, 0.9, k))
				set(c, core, sc, HOT, ss(0.3, 0.72, k))
				set(cr, core, sc, CREAM, ss(0.4, 0.8, k))
			end
			local p = (at * CF(0, 0.3 * r, 0)).Position
			if glow then
				Light.show(glow, p, r * (1.4 + 1.2 * go), GOLD:Lerp(ROSE, ss(0.1, 0.6, k)), 0.25 + 0.75 * ss(0.05, 0.75, k))
			end
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- повернуть форму так, чтобы её верх смотрел вдоль d
	local function lay(d)
		return CFrame.lookAt(Vector3.zero, d, math.abs(d.Y) > 0.9 and Vector3.xAxis or UP) * ANG(-math.pi / 2, 0, 0)
	end
	E.lay = lay
	-- СТОЛБ ПЛАМЕНИ: p (место или функция времени), радиус у земли r, высота h. o: life, wait, blade (язык вокруг клинка: у корня узкий), thin (без внутреннего слоя), up (куда растёт, можно функцией), pull(t): 1 как есть, 0 сжался в нить
	function E.gush(p, r, h, o)
		o = o or {}
		local life = o.life or 0.7
		local name = o.blade and "duskflame" or "duskgush"
		local a, ar = pair(name, 1, COLD, GOLD, o.thin) -- у мелких языков светлая кромка читалась бы как иголки
		local b, br, c = nil, nil, nil
		if not o.thin and MESH then
			b, br = pair(name, 2, HOT, CREAM)
			c = not LOW and hold(name .. 2, HOT, NEON) or nil
		end
		local turn, dir, beat = rng:NextNumber(0, TAU), rng:NextNumber() < 0.5 and 1 or -1, rng:NextNumber(0, 6)
		local axis = o.up and typeof(o.up) ~= "function" and lay(o.up) or CF()
		local w = r / (o.blade and 0.5 or 0.46)
		Forms.act(life, { a, ar, b, br, c }, function(t, k)
			local rise = over(ss(0, 0.16, t))
			local gone = ss(life - 0.26, life, t)
			local pull = o.pull and o.pull(t) or 1
			local wide = w * (0.55 + 0.45 * rise) * (1 - 0.45 * gone ^ 1.5) * pull * (1 + 0.05 * math.sin(t * 31 + beat)) + 0.01
			local tall = h * rise * (1 + 0.06 * math.sin(t * 23 + beat) + 0.12 * gone)
			local at = p
			if typeof(p) == "function" then
				at = p(t)
				if not at then
					return true
				end
			end
			local base = CF(at) * (typeof(o.up) == "function" and lay(o.up(t)) or axis)
			local low = 0.1 * gone
			local fade = gone ^ 1.3
			local one = base * CF(0, tall * low, 0) * ANG(0, turn + dir * 5.5 * t, 0)
			local size = V(wide, tall * (1 - low), wide)
			local col = COLD:Lerp(WARM, 0.5 + 0.5 * math.sin(t * 9 + beat))
			set(a, one, size, col, fade)
			set(ar, one, size, GOLD, fade)
			if b then
				local two = base * CF(0, tall * low, 0) * ANG(0, -turn + dir * 8 * t, 0)
				local s2 = V(wide * 0.95, tall * 0.82, wide * 0.95) + V(0.01, 0.01, 0.01)
				set(b, two, s2, HOT, fade)
				set(br, two, s2, CREAM, fade)
				set(c, two * ANG(0, 2, 0), s2 * 0.62, HOT, fade)
			end
		end, o.wait)
	end

	-- СТЕНА ПЛАМЕНИ КОЛЬЦОМ бежит от r0 к r1, высота h. o: life, wait, n (какая форма), dir, color, edge, tilt: край у камеры уходит в землю, дальний встаёт, и герой виден
	function E.crown(g, r0, r1, h, o)
		o = o or {}
		local life = o.life or 0.65
		local base = lie(g, life + (o.wait or 0) + 0.1)
		local n = o.n or 1
		local a, ar = pair("duskcrown", n, o.color or WARM, o.edge or CREAM)
		local turn, dir = rng:NextNumber(0, TAU), o.dir or 1
		local slope = E.toward(g, o.tilt or 0)
		Forms.act(life, { a, ar }, function(_, k)
			local go = out3(k)
			local r = r0 + (r1 - r0) * go
			local y = h * over(ss(0, 0.2, k)) * (1 - 0.55 * ss(0.4, 1, k))
			local cf = CF(base.p + V(0, -0.2, 0)) * slope * ANG(0, turn + dir * 2.2 * go, 0)
			local size = V(r, y, r)
			set(a, cf, size, o.color or WARM, ss(0.4, 0.95, k))
			set(ar, cf, size, o.edge or CREAM, ss(0.5, 1, k))
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- НЕБО ЗАКРУЧИВАЕТСЯ над столбом: мазки облаков идут по кругу. o: life, wait, spin
	function E.halo(p, r, o)
		local life = o.life
		local slope = E.toward(p, o.tilt or 0.45) -- иначе видно только с ребра
		local a, b = hold("duskhalo1", COLD, NEON), hold("duskhalo2", HOT, NEON)
		local c = not LOW and MESH and hold("duskhalo1", HOT, NEON) or nil
		Forms.act(life, { a, b, c }, function(t, k)
			local go = over(ss(0, 0.4, t))
			local shut = ss(life - 0.16, life, t)
			local s = r * (0.35 + 0.65 * go + 0.12 * k) * (1 - 0.8 * shut)
			local cf = CF(p) * slope * ANG(0, (o.spin or 2.6) * t, 0)
			local tr = 1 - ss(0, 0.2, t) * (1 - shut)
			set(a, cf, V(s, s * 1.1, s), COLD, tr)
			set(b, cf * CF(0, -0.05 * r, 0) * ANG(0, 0.9 * t + 1, 0), V(s, s, s) * 0.86, HOT, tr)
			set(c, cf * CF(0, -0.02 * r, 0) * ANG(0, 1.6 * t + 2.4, 0), V(s, s, s) * 0.62, HOT, tr)
		end, o.wait)
	end
	return E
end
