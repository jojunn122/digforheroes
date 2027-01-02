-- МОЛНИИ И БИТАЯ ЗЕМЛЯ TOLM: общие приёмы его ударов, по роликам владельца (2026-12-30). Взмахи, купол, вихрь и пыль лежат в Scarlet.
-- web и tiles: по земле бежит горящая сеть трещин, и пол расходится плитами ровно по ней. bolt, arcs: ветвистые молнии. spark: искра-ёж на острие.
-- arc: след клинка из волокон. frames: чёрно-белые кадры в миг удара (Cine.frames).
-- Формы: FxRiftDuskMesh и FxDuskMesh, их пишет tools/model/fx_forms.py.
return function(Fx, lib, Swell, ink) -- ink: { светлый, основной, остывший } для другого героя, без него красный Tolm
	local D = {}
	local kit, Forms, Light, Cine = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine
	local lie, flatDir = lib.lie, lib.flatDir
	local hold, ss, over = Swell.hold, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON = Enum.Material.Neon
	local CREAM, ROSE = hex(ink and ink[1] or "FFF1EE"), hex(ink and ink[2] or "FF2032") -- белый и алый. Другого цвета у Tolm нет, голубой приходит редкой искрой через o.color
	local EMBER = hex(ink and ink[3] or "5C0612") -- остывшая трещина
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local SOLID = Forms.solid
	local rng = Random.new()

	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 1e4, 0)
	end
	-- на листе туши всё, что светится, становится чёрным или белым, иначе его там не видно
	local function tone(h, color)
		local paper = Cine.paper()
		local want = paper == "white" and BLACK or paper == "black" and WHITE or color
		if h.now ~= want then
			h.now = want
			Forms.paint(h, want)
		end
	end
	D.tone = tone
	-- поставить форму вдоль a -> b (её +Y), лицом к камере. flip: зеркально
	local function facing(a, b, flip)
		local y = b - a
		y = y.Magnitude > 0.01 and y.Unit or UP
		local z = eye() - a
		z -= y * z:Dot(y)
		z = z.Magnitude > 0.05 and z.Unit or (math.abs(y.Y) > 0.9 and Vector3.zAxis or y:Cross(UP).Unit)
		local x = y:Cross(z)
		if flip then
			x, z = -x, -z
		end
		return CFrame.fromMatrix(a, x, y, z)
	end
	-- кого обвести на листе туши: модель героя или скин игрока
	function D.who(rig)
		if rig.bare then
			local body = rig.realBody and rig.realBody()
			local one = body and body[1]
			return { one and one.Parent or nil }
		end
		return { rig.model }
	end

	---------------------------------------------------------------------------
	-- МОЛНИЯ от a к b. o: life, w (толщина), wait, color. Каждые 0.05 с дёргается и переворачивается
	function D.bolt(a, b, o)
		o = o or {}
		local n = rng:NextInteger(1, 4)
		local core, rim = hold("duskvolt" .. n, CREAM, NEON), not LOW and SOLID("duskvolt1") and hold("duskvoltrim" .. n, o.color or ROSE, NEON) or nil
		local life, l = o.life or 0.26, (b - a).Magnitude
		local flip, tick, wide = rng:NextNumber() < 0.5, 0, 1
		Forms.act(life, { core, rim }, function(t, k)
			if t >= tick then
				tick = t + 0.05
				flip, wide = not flip, rng:NextNumber(0.75, 1.25)
			end
			local thin = (o.w or 1) * (1 - 0.7 * k * k)
			local cf = facing(a, b, flip)
			Forms.put(core, cf, V(l * wide * thin, l, l * 0.7 * thin))
			tone(core, rim and CREAM or (o.color or ROSE):Lerp(CREAM, 0.4)) -- на телефоне каймы нет: цвет держит сама молния
			local seen = k > 0.35 and k < 0.45 and 0.9 or ss(0.55, 1, k)
			Forms.fade(core, seen)
			if rim then
				Forms.put(rim, cf, V(l * wide * thin, l, l * 0.7 * thin))
				tone(rim, o.color or ROSE)
				Forms.fade(rim, 0.1 + 0.9 * seen)
			end
		end, o.wait)
	end
	-- РАЗРЯДЫ, которые всё время перескакивают. n: сколько сразу, fn(i, t): откуда и куда (nil: сейчас нет). o: w, gap (как часто), color
	function D.arcs(life, n, fn, o)
		o = o or {}
		n = LOW and math.ceil(n * 0.5) or n
		local list, info = {}, {}
		for i = 1, n do
			local k = (i + rng:NextInteger(0, 3)) % 4 + 1
			local e = { core = hold("duskvolt" .. k, CREAM, NEON), next = 0.02 * i, wide = 1 }
			table.insert(list, e.core)
			if not LOW and SOLID("duskvolt1") then
				e.rim = hold("duskvoltrim" .. k, o.color or ROSE, NEON, 0.1)
				table.insert(list, e.rim)
			end
			info[i] = e
		end
		Forms.act(life, list, function(t)
			for i, e in info do
				if t >= e.next then
					e.next = t + (o.gap or 0.09) * rng:NextNumber(0.7, 1.4)
					e.flip, e.wide = not e.flip, rng:NextNumber(0.7, 1.35)
					e.a, e.b = fn(i, t)
				end
				if e.a and e.b then
					local l = (e.b - e.a).Magnitude
					local cf, size = facing(e.a, e.b, e.flip), V(l * e.wide * (o.w or 1), l, l * 0.7 * (o.w or 1))
					Forms.put(e.core, cf, size)
					tone(e.core, e.rim and CREAM or (o.color or ROSE):Lerp(CREAM, 0.4))
					if e.rim then
						Forms.put(e.rim, cf, size)
						tone(e.rim, o.color or ROSE)
					end
				else
					Forms.put(e.core, HIDE, Vector3.one)
					if e.rim then
						Forms.put(e.rim, HIDE, Vector3.one)
					end
				end
			end
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- ИСКРА-ЁЖ: иглы во все стороны. pos: место или функция, size: длина самых длинных. o: hold (сначала растёт столько секунд), wait
	function D.spark(pos, size, life, o)
		o = o or {}
		local a, b = hold("duskburst1", CREAM, NEON), hold("duskburst1", ROSE, NEON, 0.35)
		local glow = Light.board("glow", { bright = 1.6, z = 0.6 })
		local r1, r2, tick = ANG(1, 2, 3), ANG(2, 0.5, 1), 0
		Forms.act(life, { a, b, glow }, function(t)
			local p = pos
			if typeof(pos) == "function" then
				p = pos(t)
			end
			if not p then
				return true
			end
			if t >= tick then
				tick = t + 0.055
				r1, r2 = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0)
			end
			local k = o.hold and t < o.hold and ss(0, o.hold, t) ^ 1.5 * rng:NextNumber(0.8, 1.05) or over(ss(0, 0.06, t - (o.hold or 0))) * (1 - ss(0.2, 1, (t - (o.hold or 0)) / (life - (o.hold or 0))))
			local s = math.min(size, (eye() - p).Magnitude * 0.55) * k + 0.01
			Forms.put(a, CF(p) * r1, V(s, s, s))
			Forms.put(b, CF(p) * r2, V(s, s, s) * 1.3)
			tone(a, CREAM)
			tone(b, ROSE)
			Light.show(glow, p, s * 1.25, ROSE, 0.35)
		end, o.wait)
	end
	-- СЛЕД КЛИНКА: дуга из волокон в плоскости XY у cf (функция или место), радиус r, метёт на sweep радиан и тает с хвоста
	function D.arc(cf, r, life, o)
		o = o or {}
		local a, b = hold("duskarc1", CREAM, NEON), hold("duskarcrim1", o.color or ROSE, NEON)
		local sweep = o.sweep or 1.6
		Forms.act(life, { a, b }, function(t, k)
			local at = typeof(cf) == "function" and cf(t) or cf
			local go = 1 - (1 - k) ^ 3
			local s = r * (0.85 + 0.2 * go)
			local turn = at * ANG(0, 0, sweep * (0.5 - go))
			local flat = 1 - 0.55 * ss(0.4, 1, k)
			Forms.put(a, turn, V(s, s, s * 1.5 * flat))
			Forms.put(b, turn * ANG(0, 0, 0.12 + 0.3 * go), V(s, s, s * 2 * flat) * 1.03)
			tone(a, CREAM)
			Forms.fade(a, ss(0.35, 0.95, k))
			Forms.fade(b, 0.1 + 0.9 * ss(0.45, 1, k))
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- СЕТЬ ТРЕЩИН: бежит от середины к краям, горит и ждёт. o: life, run (за сколько добежала), turn, hot(t): 0..1, насколько раскалилась
	function D.web(g, r, o)
		local base = o.base or lie(g, o.life)
		local list = { hold("duskweb1", CREAM, NEON), hold("duskweb2", CREAM, NEON), hold("duskweb3", ROSE, NEON) }
		local heat = Light.card("soft_glow")
		list[4] = heat
		local run = o.run or 0.2
		Forms.act(o.life, list, function(t)
			local hot = o.hot and o.hot(t) or 1
			local at = CF(base.p + V(0, 0.14, 0)) * ANG(0, o.turn or 0, 0)
			for i = 1, 3 do
				local on = ss((i - 1) * run / 3, i * run / 3 + 0.03, t)
				local s = r * (0.55 + 0.45 * on)
				Forms.put(list[i], on <= 0.02 and HIDE or at, V(s, r * 0.9, s))
				-- red: сеть сама алая, белым пробегает только волна, которая её зажгла
				local wave = math.exp(-((t - i * run / 3) / 0.09) ^ 2)
				tone(list[i], o.red and EMBER:Lerp(ROSE, hot):Lerp(CREAM, 0.7 * wave) or i == 3 and ROSE or CREAM:Lerp(ROSE, 0.75 * (1 - hot)))
				Forms.fade(list[i], math.clamp(0.55 * (1 - hot) + ss(o.life - 0.35, o.life, t), 0, 1))
			end
			Light.putCard(heat, CF(base.p + V(0, 0.2, 0)) * Light.FLAT, r * 2.6, r * 2.6, ROSE, 1 - (o.red and 0.75 or 0.55) * hot * ss(0, run, t), 1.2)
		end, o.wait)
		return base
	end
	-- ПОЛ РАСХОДИТСЯ ПЛИТАМИ ровно по той же сети (те же g, r, turn). o: color, lift (высота), hang (сколько висят), out (как далеко уносит), wait, lens (0..1: насколько плиты со стороны камеры ниже), pull (точка, куда их тянет), hero (где герой: над ним плит нет), blast (отвисели и разлетаются: скорость наружу)
	function D.tiles(g, r, o)
		local base = { p = g } -- плиты уже в воздухе: вместе с дном ямы они не проваливаются
		local color, mat = kit.stuff(g)
		color = o.color or color
		local lift, hang = o.lift or 5, o.hang or 0.3
		local list, info = {}, {}
		local spin = ANG(0, o.turn or 0, 0)
		local lens = flatDir(eye() - g)
		for i = 1, 19 do
			local mid = Forms.mid("dusktile" .. i)
			local c = spin * V(mid.X, 0, mid.Z) * r
			if o.hero and c.Magnitude > 0.1 and c.Unit:Dot(lens) > 0.3 then
				continue -- между камерой и героем пол цел: плиты закрыли бы ему ноги
			end
			if LOW and i > 7 and i % 2 == 0 or o.hero and V(g.X + c.X - o.hero.X, 0, g.Z + c.Z - o.hero.Z).Magnitude < math.max(5, r * 0.42) then
				continue
			end
			local h = hold("dusktile" .. i, Swell.shade(color), mat)
			h.free = true
			local far = math.min(1, c.Magnitude / r)
			local way = c.Magnitude > 0.1 and c.Unit or lens
			local side = way:Dot(lens)
			table.insert(list, h)
			table.insert(info, {
				h = h, c = c, y = mid.Y * r * 0.55, way = way, late = far * (o.run or 0.13) + rng:NextNumber(0, 0.03),
				up = lift * (1.15 - 0.55 * far) * rng:NextNumber(0.7, 1.35) * (side > 0.3 and 1 - (o.lens or 0.75) * ss(0.3, 0.8, side) or 1),
				w = (V(-way.Z, 0, way.X) * rng:NextNumber(-1.5, -0.5) + V(rng:NextNumber(-0.4, 0.4), rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.4, 0.4))) * (1 - 0.7 * ss(0.2, 0.7, side)), -- ближние к камере почти не встают: не закрывают героя
				out = (o.out or 3) * rng:NextNumber(0.6, 1.3), blast = (o.blast or 0) * (1 - 1.25 * ss(-0.1, 0.45, side)), hang = hang * rng:NextNumber(0.8, 1.35),
			})
		end
		local heat, floor = Light.card("soft_glow"), lie(g, 2) -- а жар лежит на дне
		table.insert(list, heat)
		local life = 0.35 + hang * 1.35 + 0.75
		Forms.act(life, list, function(t, k)
			for _, e in info do
				local u = math.max(0, t - e.late)
				local rise = 1 - (1 - math.min(1, u / 0.35)) ^ 3
				local drop = math.max(0, u - 0.3 - e.hang)
				local p = base.p + e.c + e.way * (e.out * (rise + 0.5 * drop) + e.blast * drop) + V(0, math.abs(e.blast) * 0.5 * drop + e.y + e.up * rise + 0.5 * math.sin(u * 2.4 + e.late * 60) * rise - 42 * drop * drop, 0)
				if o.pull then
					p = p:Lerp(o.pull, 0.35 * ss(0.15, 0.3 + e.hang, u) * (1 - ss(0, 0.2, drop)))
				end
				local s = r * (1 - 0.12 * rise) * (1 - ss(0.3, 0.6, drop)) + 0.01
				s *= ss(o.blast and 13 or 7, o.blast and 24 or 8, (eye() - p).Magnitude) -- летит на камеру: тает, а не закрывает экран
				s = math.max(s, 0.01)
				local w = e.w * (0.75 * rise + 0.5 * u * rise + 2.6 * drop)
				Forms.put(e.h, CF(p) * CFrame.fromAxisAngle(w.Magnitude > 0.001 and w.Unit or UP, w.Magnitude) * spin, V(s, s * 0.55, s))
			end
			Light.putCard(heat, CF(floor.p + V(0, 0.25, 0)) * Light.FLAT, r * 3, r * 3, ROSE, 0.25 + 0.75 * ss(0.15, 0.9, k), 1.4)
		end, o.wait)
		return floor
	end

	-- какой длины разлом влезет на экран целиком: верх не выше края с запасом
	function D.fit(p, way, L, edge) -- edge: 1 это самый край экрана
		local cam = workspace.CurrentCamera
		if not cam then
			return L
		end
		local up = math.tan(math.rad(cam.FieldOfView / 2)) * (edge or 1.02)
		for _ = 1, 12 do
			local q = cam.CFrame:PointToObjectSpace(p + way * L)
			if q.Z < 0 and q.Y / -q.Z < up then
				break
			end
			L *= 0.92
		end
		return math.max(L, 5)
	end
	return D
end
