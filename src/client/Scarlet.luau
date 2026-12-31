-- АЛЫЙ ЗАКАТ: чем бьёт Tolm. Всё красное, голубой только редкой искрой, огня нет совсем (слово владельца, 2026-12-31).
-- slash: взмах цельным полумесяцем. shock: ударная волна мазками.
-- dust: волна пыли одним телом. wisp: пыль уносит длинной мягкой полосой. Молнии, сеть и плиты лежат в Dusk.
-- whirl: ОДИН живой вихрь на весь скилл: рождается на клинке, летит, встаёт, крутится и сам раскрывается взрывом. Между частями скилла нет стыков.
-- jet: столб из земли. ember: воронка тлеет после удара.
-- Формы: FxDuskMightMesh (торнадо полотнищами, удар по земле), FxDuskBowlMesh (полумесяц, воронка), FxDuskCutMesh, FxDuskCoilMesh, FxDuskDustMesh, их пишет tools/model/fx_forms.py. Краска уже в вершинах: край белый, тело алое, хвост чёрный.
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
			set(a, at * ANG(0, dir * 1.4 * go, 0), V(r, y, r), BODY, math.max(shy, ss(0.35, 0.95, k)))
			set(b, at * ANG(0, dir * 2.2 * go + 1, 0), V(r, y, r) * 1.05, HOT, math.max(shy, 0.05 + 0.95 * ss(0.2, 0.75, k)))
			set(c, at * ANG(0, dir * 1.0 * go + 2, 0), V(r, y * 0.6, r) * 0.88, BACK, math.max(shy, 0.15 + 0.85 * ss(0.4, 1, k)))
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- ОДИН ВИХРЬ НА ВЕСЬ СКИЛЛ. Ничего не исчезает и не появляется заново: у вихря есть место, наклон, ширина, высота и воронка у земли,
	-- и каждое число плавно едет к новой цели, как на пружине без перелёта. Поэтому замах, полёт, торнадо и взрыв это одно движение.
	-- b.go(w, { ... }): куда ехать, w: как резко (4 лениво, 12 быстро, 30 почти сразу). Цели: p (место или функция), up (или функция), r (радиус), h (высота),
	-- crown и tall (радиус и высота воронки), body (0..1: насколько виден сам столб, 0: одна воронка), ring (кольцо по земле), seen (0..1), spin (оборотов: радиан в секунду), heat (свет внутри)
	-- b.close(w): растаял и убрался. o.live(): пока правда, вихрь живёт; если его бросили до удара, он тает сам
	function S.whirl(o)
		local b = { fired = false }
		local val = { p = V(0, 0, 0), up = UP, r = 0.1, h = 0.1, crown = 0.1, tall = 0.1, ring = 0.1, seen = 0, body = 1, spin = 12, heat = 0.4 }
		local vel, goal, rate = {}, {}, {}
		for f, v in val do
			vel[f], goal[f], rate[f] = v * 0, v, 10
		end
		function b.go(w, list)
			for f, v in list do
				if val[f] then
					goal[f], rate[f] = v, w
				end
			end
		end
		function b.close(w)
			b.over = true
			b.go(w, { seen = 0 })
		end
		b.val = val
		b.go(40, o)
		local first = true
		local parts = {
			{ hold("duskstorm1", BODY, NEON), "storm", 1, 1, 1, 0, 0, BODY },
			{ hold("duskbowl1", BODY, NEON), "crown", 1, 1, 0.8, 0, 0, BODY },
			{ hold("duskring1", BODY, NEON), "ring", 1, 1, 0.8, 0, 0, BODY },
		}
		if MESH then
			table.insert(parts, { hold("duskcoil2", HOT, NEON), "storm", 0.92, 1.1, 1.8, 1, 0.05, HOT })
			table.insert(parts, { hold("duskstorm1", BODY, NEON), "storm", 1.22, 0.62, 0.8, 2.6, 0, BODY })
		end
		if MESH and not LOW then
			table.insert(parts, { hold("duskstorm1", BACK, NEON), "storm", 0.72, 0.97, 0.6, 4, 0.05, BACK })
			table.insert(parts, { hold("duskbowl1", BACK, NEON), "crown", 0.86, 0.7, 0.5, 0.6, 0.05, BACK })
			table.insert(parts, { hold("duskbowl1", HOT, NEON), "crown", 0.72, 1.5, 1.15, 2, 0, HOT })
		end
		local list = {}
		for i, e in parts do
			list[i] = e[1]
		end
		local glow = Light.board("glow", { bright = 1.6 })
		table.insert(list, glow)
		local ang, turn, right = 0, rng:NextNumber(0, TAU), Vector3.xAxis
		Forms.act(o.life or 9, list, function(t, _, dt)
			if not b.fired and not b.over and (o.live and not o.live() or t > (o.wait or 3)) then
				b.close(9)
			end
			for f, to in goal do
				if typeof(to) == "function" then
					to = to(t)
				end
				if to then
					if first then
						val[f] = (f == "p" or f == "up") and to or val[f]
					end
					-- точный шаг пружины: не зависит от частоты кадров
					local w, x = rate[f], val[f] - to
					local a = vel[f] + x * w
					local e = math.exp(-w * dt)
					val[f], vel[f] = to + (x + a * dt) * e, (vel[f] - a * (w * dt)) * e
				end
			end
			first = false
			if b.over and val.seen < 0.02 then
				return true
			end
			local seen = math.clamp(val.seen, 0, 1)
			ang += val.spin * dt
			local up = val.up.Magnitude > 0.05 and val.up.Unit or UP
			local at = val.p
			-- ось «вправо» тянем за собой: вихрь наклоняется без рывка вокруг себя
			local x = right - up * right:Dot(up)
			right = x.Magnitude > 0.05 and x.Unit or up:Cross(Vector3.zAxis).Unit
			local face = CFrame.fromMatrix(at, right, up, right:Cross(up))
			local stand = ss(0.7, 1, up.Y)
			local room = math.max(4, (eye() - at).Magnitude * 0.85) -- воронка до камеры не доходит
			for i, e in parts do
				local h, kind = e[1], e[2]
				local dim = 1 - seen * (1 - e[7])
				local spin = ANG(0, turn + e[6] - ang * e[5], 0)
				if kind == "storm" then
					dim = 1 - (1 - dim) * math.clamp(val.body, 0, 1)
					local r, y = 2 * val.r * e[3], val.h * e[4]
					local breath = 1 + 0.05 * math.sin(t * 13 + i * 2)
					local sway = ANG(0.05 * stand * math.sin(t * 2.3 + i), 0, 0.05 * stand * math.cos(t * 1.9 + i))
					set(h, r < 0.3 and HIDE or face * sway * spin, V(r * breath, y, r * breath), e[8], dim)
				elseif kind == "crown" then
					local r = math.min(val.crown, room) * e[3]
					set(h, r < 0.5 and HIDE or face * spin, V(r, val.tall * e[4], r), e[8], dim)
				else
					local r = math.min(val.ring, room)
					set(h, r < 0.5 and HIDE or CF(at + V(0, 0.4, 0)) * spin, V(r, r * 0.9, r), e[8], dim)
				end
			end
			Light.show(glow, at + up * val.h * 0.4, math.max(val.r * 3.4, val.crown * 2.4) + 0.01, RED, 1 - seen * val.heat * (0.3 + 0.7 * math.clamp(val.body, 0, 1))) -- одна воронка: герой стоит в середине, свет его не закрывает
		end)
		return b
	end
	-- МАЛЫЙ СМЕРЧ из земли: вырос, крутится, раздаётся вширь и тает. Одним движением, без вспышек
	function S.jet(p, r, h, life, wait)
		local base = lie(p, life + (wait or 0) + 0.1)
		local a = hold("duskstorm1", BODY, NEON)
		local b = MESH and not LOW and hold("duskstorm1", BACK, NEON) or nil
		local turn = rng:NextNumber(0, TAU)
		Forms.act(life, { a, b }, function(t, k)
			local up = out3(k * 1.9)
			local y = h * up * (1 - 0.25 * ss(0.5, 1, k))
			local x = 2 * r * (0.35 + 0.65 * up + 0.5 * k * k)
			set(a, CF(base.p) * ANG(0, turn - 13 * t, 0), V(x, y, x), BODY, ss(0.45, 1, k))
			set(b, CF(base.p) * ANG(0, turn + 2 - 8 * t, 0), V(x * 0.75, y * 0.97, x * 0.75), BACK, 0.05 + 0.95 * ss(0.5, 1, k))
		end, wait)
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
