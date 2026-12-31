-- ЗАКАТ РВЁТСЯ НАРУЖУ: общие приёмы ударов Tolm, по роликам владельца (2026-12-30).
-- tear: небо треснуло нитью, из неё полезли волоски молний, потом она раскрылась рваным разломом, внутри разрубленное солнце.
-- web и tiles: по земле бежит горящая сеть трещин, и пол расходится плитами ровно по ней. bolt, arcs: ветвистые молнии. spark: искра-ёж на острие.
-- thorns: тёмные шипы с горящим краем. arc: след клинка из волокон. frames: чёрно-белые кадры в миг удара (Cine.frames).
-- Формы: FxRiftDuskMesh и FxDuskMesh, их пишет tools/model/fx_forms.py.
return function(Fx, lib, Swell)
	local D = {}
	local kit, Forms, Light, Cine = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine
	local lie, flatDir = lib.lie, lib.flatDir
	local hold, ss, over = Swell.hold, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON = Enum.Material.Neon
	local CREAM, GOLD, ROSE = hex("FFF4EA"), hex("FFBE73"), hex("FF3F72")
	local VOID, WINE, EMBER, SUN = hex("12040C"), hex("4C0C28"), hex("D8362F"), hex("FF9A3C")
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local SOLID = Forms.solid
	local rng = Random.new()
	D.VOID, D.WINE, D.EMBER = VOID, WINE, EMBER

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
		local core, rim = hold("duskvolt" .. n, CREAM, NEON), SOLID("duskvolt1") and hold("duskvoltrim" .. n, o.color or ROSE, NEON) or nil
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
			tone(core, CREAM)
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
					tone(e.core, CREAM)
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
		end)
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
			Light.show(glow, p, s * 1.25, GOLD, 0.35)
		end, o.wait)
	end
	-- ТЁМНЫЕ ШИПЫ с горящим краем вылетают из точки и втягиваются. o: life, wait, move(t)
	function D.thorns(pos, r, o)
		o = o or {}
		local dark, rim = hold("duskthorn1", VOID, NEON), hold("duskthornrim1", ROSE, NEON)
		local turn, life = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), o.life or 0.42
		Forms.act(life, { dark, rim }, function(t, k)
			local p = o.move and o.move(t) or pos
			local s = r * over(ss(0, 0.1, t)) * (1 - ss(0.45, 1, k) ^ 1.5) + 0.01
			if (eye() - p).Magnitude < s * 0.8 + 4 then
				s = 0.01
			end
			local cf = CF(p) * turn * ANG(0, 0.5 * t, 0)
			Forms.put(dark, cf, V(s, s, s))
			Forms.put(rim, cf, V(s, s, s))
			tone(rim, k < 0.2 and CREAM or ROSE)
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
				tone(list[i], i == 3 and ROSE or CREAM:Lerp(ROSE, 0.75 * (1 - hot)))
				Forms.fade(list[i], math.clamp(0.55 * (1 - hot) + (rng:NextNumber() < 0.06 and 0.35 or 0), 0, 1))
			end
			Light.putCard(heat, CF(base.p + V(0, 0.2, 0)) * Light.FLAT, r * 2.6, r * 2.6, ROSE, 1 - 0.55 * hot * ss(0, run, t), 1.2)
		end, o.wait)
		return base
	end
	-- ПОЛ РАСХОДИТСЯ ПЛИТАМИ ровно по той же сети (те же g, r, turn). o: lift (высота), hang (сколько висят), out (как далеко уносит), wait, lens (0..1: насколько плиты со стороны камеры ниже), pull (точка, куда их тянет), hero (где герой: над ним плит нет), blast (отвисели и разлетаются: скорость наружу)
	function D.tiles(g, r, o)
		local base = { p = g } -- плиты уже в воздухе: вместе с дном ямы они не проваливаются
		local color, mat = kit.stuff(g)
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
			Light.putCard(heat, CF(floor.p + V(0, 0.25, 0)) * Light.FLAT, r * 3, r * 3, k < 0.5 and SUN:Lerp(ROSE, k * 2) or ROSE, 0.25 + 0.75 * ss(0.15, 0.9, k), 1.4)
		end, o.wait)
		return floor
	end

	---------------------------------------------------------------------------
	-- РАЗЛОМ НЕБА. p: нижний конец, way: куда тянется, L: длина. o: open (сколько висит нитью), life, wide, rise (за сколько нить доросла), sun
	-- Нить растёт снизу вверх, из краёв лезут волоски, потом края расходятся. Внутри слои темноты, один глубже другого, и полосы заката несутся к краям. sun = true: ещё и разрубленное солнце (владелец увидел в нём глаз и просил убрать)
	function D.tear(p, way, L, o)
		local open, life, wide = o.open, o.life, o.wide or 1
		local rise = o.rise or 0.1
		local y = way.Unit
		local z = eye() - (p + y * L * 0.5)
		z = (z - y * z:Dot(y)).Unit
		local face = CFrame.fromMatrix(Vector3.zero, y:Cross(z), y, z)
		local meshed = SOLID("dusktear1")
		local rich = not LOW and meshed
		local body, rim = hold("dusktear1", VOID, NEON), hold("dusktearrim1", CREAM, NEON)
		local hair = SOLID("duskhair1") and hold("duskhair1", CREAM, NEON) or nil
		local thread = hold("duskvolt3", CREAM, NEON)
		local list = { body, rim, hold("duskwisp1", EMBER, NEON, 0.1), thread }
		local wisp = list[3]
		local halves, inner, halo = {}, nil, nil
		if o.sun then
			for i = 1, 2 do
				halves[i] = { hold("dusksun1", SUN, NEON), rich and hold("duskband1", hex("FFE2A8"), NEON) or nil }
				table.insert(list, halves[i][1])
				table.insert(list, halves[i][2])
			end
		end
		if rich then
			inner, halo = hold("dusktear1", WINE, NEON), hold("dusktearrim1", ROSE, NEON, 0.3)
			table.insert(list, inner)
			table.insert(list, halo)
		end
		-- в глубине ещё один разлом, другой формы и сдвинутый вбок, и вторые полосы: края рваные и не повторяют друг друга
		local deep, wisp2 = nil, nil
		if rich and not o.sun then
			deep, wisp2 = hold("dusktear2", hex("7A1534"), NEON), hold("duskwisp1", SUN, NEON, 0.15)
			table.insert(list, deep)
			table.insert(list, wisp2)
		end
		table.insert(list, hair)
		local jolt, tick = 0, 0
		Forms.act(life, list, function(t)
			if t >= tick then
				tick = t + 0.045
				jolt = rng:NextNumber(-1, 1)
			end
			local grow = ss(0, rise, t)
			local gape = over(ss(0, 0.13, t - open)) * (1 + (o.swell or 0) * ss(open + 0.2, life - 0.2, t)) * (1 - ss(life - (o.shut or 0.32), life - 0.04, t) ^ 1.4) -- swell: пока открыт, ползёт всё шире, shut: за сколько захлопнулся
			local tense = ss(open * 0.35, open, t)
			local x = math.max(0.035 + 0.05 * tense * (0.5 + 0.5 * jolt), gape * (1 + 0.02 * jolt)) * wide
			local at = CF(p + y * L * grow * 0.5) * face
			local l = L * grow
			local gone = ss(life - 0.1, life, t)
			Forms.put(rim, at * CF(0, 0, 0.3), V(l * x, l, l * 0.4 * (0.4 + 0.6 * gape)))
			tone(rim, CREAM)
			Forms.fade(rim, gone)
			if halo then
				Forms.put(halo, at * CF(0, 0, -0.25), V(l * (x * 1.1 + 0.03), l * 1.02, l * 0.5))
				tone(halo, ROSE)
				Forms.fade(halo, 0.3 + 0.7 * gone)
			end
			if hair then
				-- волоски растут вместе с напряжением, у раскрытого разлома мигают
				local h = math.max(0.12, x / wide) * wide
				Forms.put(hair, at * CF(0, 0, 0.35), V(l * h * (0.9 + 0.3 * tense) * (jolt > 0 and 1 or 1.08), l * (1 + 0.012 * jolt), l * 0.5))
				tone(hair, CREAM:Lerp(ROSE, 0.35))
				Forms.fade(hair, t < open and 1 - tense or math.clamp((jolt > 0.55 and 0.5 or 0) + gone + 0.6 * ss(0.3, 0.7, t - open), 0, 1))
			end
			-- пока висит нитью, это ветвистая молния: сам край в сомкнутом виде тоньше волоса
			local cord = t < open + 0.06 or t > life - 0.12
			Forms.put(thread, cord and CF(p) * face or HIDE, V(l * (0.55 + 0.35 * tense) * (jolt > 0.3 and 1.15 or 1), l, l * 0.6))
			tone(thread, CREAM)
			local shown = gape > 0.03
			Forms.put(body, shown and at or HIDE, V(l * x, l, l * (meshed and 0.2 or x))) -- без сеток ширину брусков считают по двум меньшим сторонам
			if inner then
				Forms.put(inner, shown and at * CF(0, 0, 0.08) or HIDE, V(l * x * 0.84, l * 0.8, l * 0.2))
			end
			Forms.put(wisp, shown and at * CF(0, 0.012 * l * math.sin(t * 3), 0.16) or HIDE, V(l * x, l, l * 0.2))
			if deep then
				local go = t - open
				Forms.put(deep, shown and at * CF(l * x * 0.035 * math.sin(go * 2.2), l * 0.03, 0.12) * ANG(0, 0, PI) or HIDE, V(l * x * 0.62, l * 0.7, l * 0.2))
				local run = go * 1.6 % 1 -- полосы вылетают из глубины к краям
				Forms.put(wisp2, shown and at * CF(0, 0, 0.2) or HIDE, V(l * x * (0.25 + 0.75 * run), l * (0.4 + 0.6 * run), l * 0.2))
				Forms.fade(wisp2, math.clamp(0.1 + 0.9 * run ^ 2, 0, 1))
			end
			local r = l * 0.082 * math.min(1.05, wide)
			local slip = r * (0.05 + 0.25 * ss(0.12, 0.9, t - open))
			for i, e in halves do
				local side = i == 1 and 1 or -1
				local c = at * CF(-side * 0.04 * r, side * slip, 0.22) * ANG(0, 0, i == 1 and 0 or PI)
				local flat = math.min(1, gape * 1.05)
				Forms.put(e[1], shown and c or HIDE, V(r * flat, r, 0.6))
				if e[2] then
					Forms.put(e[2], shown and c or HIDE, V(r * flat, r, 0.75))
				end
			end
		end)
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
	-- где поставить разлом, чтобы его не закрыла скала: ближе к камере по тому же лучу и во столько же раз меньше. Возвращает место и масштаб
	function D.clear(p, mid)
		local e = eye()
		local way = mid - e
		local hit = kit.cast and kit.cast(e, way)
		local at = typeof(hit) == "Vector3" and hit or hit and hit.Position
		if not at then
			return p, 1
		end
		local k = math.clamp(((at - e).Magnitude - 1.5) / way.Magnitude, 0.3, 1)
		return e + (p - e) * k, k
	end
	return D
end
