-- РАЗРУШЕНИЯ И НЕБО вокруг больших ударов (сейчас Tazo). Удар меняет мир: земля раскалывается, плиты встают дыбом, глыбы взлетают, блоки идут волной, над головой крутятся тучи.
-- slab: одна плита встала из земли. gash: разлом бежит по земле, по краям плиты. ring: плиты кругом. dust: вал пыли (куски волны dustwave и клубы billow). lift: глыбы поднимаются, пока копится сила, потом их срывает.
-- vault: воронка туч, потом её рвёт или разрезает надвое. rays: лучи света из дыры в тучах. wave: настоящие блоки идут волной (Swell).
-- Всё стоит на блоках: блок сломали, и плита падает ниже. Плиты spall из FxSharkMesh, а chasm, billow и dustwave из FxHavocMesh.
return function(Fx, kit, T)
	local Havoc = {}
	local Forms, Light = Fx.Forms, Fx.Light
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local INK, NIGHT, DUST, WHITE = hex("0A0B10"), hex("10141C"), hex("D9C6A0"), hex("FFFFFF")
	local UP, PI, TAU, ss, over = Vector3.yAxis, math.pi, math.pi * 2, Forms.ss, Forms.over
	local LOW, HIDE, when, hold, flat = T.LOW, T.HIDE, T.when, T.hold, T.flat
	local rng = Random.new()
	-- телефон без Mesh API: каждая форма там из нескольких брусков, поэтому всего вдвое меньше
	local function poor()
		return LOW and not Forms.solid("spall1")
	end
	Havoc.poor = poor
	-- сколько штук: на телефоне доля k, без сеток ещё вдвое меньше
	local function some(n, k)
		return LOW and math.ceil(n * k * (poor() and 0.45 or 1)) or n
	end

	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	-- куда на земле смотрит камера: с этой стороны всё ниже, чтобы не закрыть героя
	local function lens(p)
		local cam = workspace.CurrentCamera
		return cam and flat(cam.CFrame.Position - p) or V(0, 0, 1)
	end
	Havoc.lens = lens

	function Havoc.slab(at, out, o)
		local color = (o.color or DUST):Lerp(NIGHT, rng:NextNumber(0, 0.26))
		local h = hold(Forms.take("spall" .. rng:NextInteger(1, 3), color, o.mat or SMOOTH, 0))
		local y, life = 0, o.life or 1.4
		local d = Fx.Drop.add({ pos = at, move = function(dy)
			y += dy
		end })
		local tall, wide = o.tall or 3, (o.wide or 0.95) * (o.tall or 3)
		local rot = CFrame.lookAt(Vector3.zero, flat(out)) * ANG(-(o.lean or 0.5), 0, 0) * ANG(0, rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.15, 0.15))
		Forms.act(life, { h }, function(t, k)
			d.dead = k > 0.97
			local up = over(ss(0, 0.13, t))
			local down = ss(0.62, 1, k) ^ 1.5
			Forms.put(h, CF(at + UP * (y + tall * (0.95 * up - 0.95 - 1.15 * down))) * rot, V(wide, tall, wide))
		end, o.wait)
		return h
	end

	-- след на земле, который в конце смыкается по ширине
	local function mark(name, at, rot, size, color, mat, life, o)
		local h, y = hold(Forms.take(name, color, mat, 0)), 0
		local d = Fx.Drop.add({ pos = at, move = function(dy)
			y += dy
		end })
		Forms.act(life, { h }, function(t, k)
			d.dead = k > 0.97
			local w = over(ss(0, 0.1, t)) * (1 - ss(o.from or 0.5, 1, k))
			Forms.put(h, CF(at + UP * (y + (o.up or 0.06))) * rot, V(size.X * w + 0.02, size.Y, size.Z))
		end, o.wait)
	end

	-- a: начало, d: куда, len: длина, wide: ширина щели. o: fly (за сколько пробежал), life, glow (свет внутри), tall (плиты, 0: без них), wait
	function Havoc.gash(a, d, len, wide, o)
		d = flat(d)
		local side = d:Cross(UP)
		local n = math.max(2, math.ceil(len / (LOW and 8 or 5)))
		local step, fly, life, was = len / n, o.fly or 0.12, o.life or 1.6, nil
		for i = 1, n do
			when((o.wait or 0) + (i - 1) / n * fly, function()
				local g = kit.ground(a + d * (i - 1) * step + UP * 7, 26)
				-- край ямы: щель не висит над ней и не прыгает по стене
				if not g then
					return
				end
				local color, mat = kit.stuff(g)
				local u = i / n
				local fat = math.sin(PI * math.min(1, 0.16 + 0.8 * u)) ^ 0.7
				local rot = CFrame.lookAt(Vector3.zero, d + side * rng:NextNumber(-0.14, 0.14))
				local w = wide * (0.35 + 0.8 * fat)
				mark("chasm" .. i % 2 + 1, g, rot, V(w, 1, step * 1.3), INK, SMOOTH, life * rng:NextNumber(0.85, 1), { from = 0.55 })
				if o.glow then
					mark("chasm" .. i % 2 + 1, g, rot, V(w * 0.34, 1, step * 1.3), o.glow, NEON, life * 0.55, { up = 0.12, from = 0.15 })
				end
				if o.tall and o.tall > 0 and not poor() and (not LOW or i % 2 == 1) and (not was or math.abs(was - g.Y) < 7) then
					for s = -1, 1, 2 do
						local at = kit.ground(g + side * s * w * 0.42 + d * rng:NextNumber(0, step * 0.8) + UP * 6, 12)
						if at then
							Havoc.slab(at, side * s + d * 0.45, { tall = o.tall * (0.4 + 0.75 * fat) * rng:NextNumber(0.6, 1.15), lean = rng:NextNumber(0.35, 0.75), color = color, mat = mat, life = life * rng:NextNumber(0.7, 0.95) })
						end
					end
				end
				was = g.Y
			end)
		end
	end

	-- o: tall, life, lean, fly (за сколько раскрылось кольцо)
	function Havoc.ring(c, R, n, o)
		local eye = lens(c)
		n = some(n, 0.45)
		local turn = rng:NextNumber(0, 1)
		for i = 1, n do
			local q = (i + turn + rng:NextNumber(-0.22, 0.22)) / n * TAU
			local dir = round(q)
			local low = 1 - 0.62 * ss(0.1, 0.8, dir:Dot(eye))
			when((o.wait or 0) + rng:NextNumber(0, 0.05), function()
				local g = kit.ground(c + dir * R * rng:NextNumber(0.88, 1.12) + UP * 7, 26)
				if g then
					local color, mat = kit.stuff(g)
					Havoc.slab(g, dir, { tall = (o.tall or 4) * low * rng:NextNumber(0.6, 1.2), lean = (o.lean or 0.55) * rng:NextNumber(0.7, 1.3), color = color, mat = mat, life = (o.life or 1.5) * rng:NextNumber(0.8, 1.05) })
				end
			end)
		end
	end

	-- вал пыли от R до far: сплошная рваная волна по кругу и клубы над ней. n: сколько клубов. o: size, life, tint (в какой цвет красит удар), up, wait. Со стороны камеры ниже
	function Havoc.dust(c, R, far, n, o)
		local g = kit.ground(c + UP * 6, 24) or c
		local soil = kit.stuff(g):Lerp(DUST, 0.55):Lerp(WHITE, 0.15)
		local eye = lens(c)
		local size = o.size or 5
		local m = LOW and (poor() and 4 or 7) or 13
		local lean = rng:NextNumber(0, TAU)
		for i = 1, m do
			local dir = round(lean + (i + rng:NextNumber(-0.12, 0.12)) / m * TAU)
			local small = 1 - 0.75 * ss(-0.05, 0.7, dir:Dot(eye))
			if dir:Dot(eye) > 0.62 then
				continue -- к игроку пыль не идёт: там стоит герой
			end
			local h = hold(Forms.take("dustwave" .. i % 2 + 1, soil:Lerp(o.tint or WHITE, o.tint and rng:NextNumber(0.08, 0.4) or 0), SMOOTH, 0))
			local tall, to = size * 1.15 * small * rng:NextNumber(0.75, 1.25), far * small ^ 0.4 * rng:NextNumber(0.9, 1.08)
			local rot = CFrame.lookAt(Vector3.zero, dir)
			Forms.act((o.life or 0.9) * rng:NextNumber(0.85, 1), { h }, function(_, k)
				local r = R + (to - R) * (1 - (1 - k) ^ 2.8)
				local y = tall * over(math.min(1, k * 5)) * (1 - 0.7 * ss(0.3, 1, k))
				Forms.put(h, CF(g + dir * r + UP * 0.05) * rot, V(r * TAU / m * 1.45, y + 0.02, size * (0.7 + 1.1 * k)))
				Forms.fade(h, 0.08 + 0.92 * ss(0.3, 1, k))
			end, o.wait)
		end
		n = some(n, 0.35)
		for i = 1, n do
			local dir = round((i + rng:NextNumber(-0.3, 0.3)) / n * TAU)
			local small = 1 - 0.65 * ss(0.05, 0.75, dir:Dot(eye))
			if dir:Dot(eye) > 0.5 then
				continue
			end
			local s0 = size * small * rng:NextNumber(0.7, 1.25)
			local h = hold(Forms.take("billow" .. i % 2 + 1, soil:Lerp(o.tint or WHITE, o.tint and rng:NextNumber(0, 0.4) or 0.12), SMOOTH, 0))
			local spin, to = rng:NextNumber(0, TAU), far * 0.86 * small ^ 0.5 * rng:NextNumber(0.65, 1.05)
			Forms.act((o.life or 0.9) * rng:NextNumber(0.9, 1.25), { h }, function(_, k)
				local r = R + (to - R) * (1 - (1 - k) ^ 2.6)
				local s = s0 * (0.3 + 0.7 * over(math.min(1, k * 3.4))) * (1 + 0.35 * k) * (1 - 0.55 * ss(0.5, 1, k))
				Forms.put(h, CF(g + dir * r + UP * (s * 0.24 + (o.up or 2.5) * k)) * ANG(0, spin + 0.9 * k, 0), V(s * 1.3, s, s * 1.3))
				Forms.fade(h, 0.04 + 0.9 * ss(0.45, 1, k))
			end, (o.wait or 0) + rng:NextNumber(0, 0.04))
		end
	end

	-- ГЛЫБЫ: отрывает от земли по кругу от r0 до r1, висят и дрожат, на till секунде срывает. o: high, size, live() (скилл ещё идёт), go(место, наружу) -> скорость, tint, orbit (рад/с), from (когда началось)
	function Havoc.lift(c, r0, r1, n, o)
		n = some(n, 0.45)
		local eye, list, info = lens(c), {}, {}
		for i = 1, n do
			local dir = round(i * 2.4 + rng:NextNumber(-0.3, 0.3))
			local near = ss(0.2, 0.8, dir:Dot(eye))
			local r = r0 + (r1 - r0) * ((i - 0.5) / n) ^ 0.6
			local g = kit.ground(c + dir * r + UP * 6, 24)
			if g then
				local color, mat = kit.stuff(g)
				local h = hold(Forms.take("cobble" .. i % 3 + 1, color:Lerp(o.tint or NIGHT, rng:NextNumber(0.05, 0.25)), mat, 0))
				h.free = true
				table.insert(list, h)
				local s = (o.size or 1.6) * rng:NextNumber(0.5, 1.3) * (1 - 0.55 * near)
				table.insert(info, { h = h, g = g, a = math.atan2(dir.Z, dir.X), r = r, s = s, high = (o.high or 5) * rng:NextNumber(0.45, 1.15) * (1 - 0.55 * near), late = rng:NextNumber(0, 0.35), spin = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), axis = rng:NextUnitVector(), color = color, mat = mat })
			end
		end
		local from = o.from or 0
		Forms.act(o.till + 0.05, list, function(t)
			if o.live and not o.live() then
				for _, e in info do
					Forms.fling(e.h.name, e.at or e.g, V(0, 0, 0), e.s, e.color, { mat = e.mat, floor = e.g.Y, life = 0.5 })
				end
				return true
			end
			local span = o.till - from
			for i, e in info do
				local u = math.clamp((t - from) / span - e.late * 0.6, 0, 1)
				local up = 1 - (1 - math.min(1, u * 1.5)) ^ 2.4
				local shake = 0.1 * ss(0.5, 1, u)
				local q = e.a + (o.orbit or 0) * math.max(0, t - from) * (0.7 + 0.6 * e.late)
				e.at = V(c.X, e.g.Y, c.Z) + round(q) * e.r + UP * (e.s * 0.3 - e.s * (1 - math.min(1, u * 5)) + e.high * up) + rng:NextUnitVector() * shake
				Forms.put(e.h, CF(e.at) * CFrame.fromAxisAngle(e.axis, t * (0.8 + i % 3 * 0.5)) * e.spin, V(e.s, e.s, e.s))
			end
			if t >= o.till then
				for _, e in info do
					local out = e.at - V(c.X, e.at.Y, c.Z)
					out = out.Magnitude > 0.1 and out.Unit or V(0, 0, -1)
					Forms.fling(e.h.name, e.at, o.go and o.go(e.at, out) or out * 30 + UP * 14, e.s, e.color, { mat = e.mat, floor = e.g.Y + e.s * 0.3, life = rng:NextNumber(0.8, 1.3), spin = 14 })
				end
				return true
			end
		end)
	end

	-- ВОРОНКА ТУЧ над точкой c на высоте high. o: life, dark, mid, lit (свет изнутри), spin, open (на какой секунде рвёт), split (куда разъезжаются половины), size
	-- Нет открытого неба (данж, тоннель): туч нет
	function Havoc.vault(c, R, high, o)
		if poor() or kit.room(c + UP * 3, high) < high - 5 then
			return false
		end
		local list, info = {}, {}
		local size, life = o.size or R * 0.62, o.life
		for ring, e in LOW and { { 0.42, 4, 0.8 }, { 0.98, 6, 1.15 } } or { { 0.3, 5, 0.7 }, { 0.66, 8, 0.95 }, { 1.05, 11, 1.25 } } do
			for i = 1, e[2] do
				local h = hold(Forms.take("billow" .. (i + ring) % 2 + 1, o.dark:Lerp(o.mid, math.clamp(rng:NextNumber(0.1, 0.75) + 0.6 - 0.27 * ring, 0, 1)), NEON, 0)) -- неон тусклого цвета: снизу туча не чернеет, видно её клубы
				table.insert(list, h)
				local s = size * e[3] * rng:NextNumber(0.8, 1.25)
				table.insert(info, { h = h, a = (i + rng:NextNumber(-0.25, 0.25)) / e[2] * TAU + ring, r = R * e[1] * rng:NextNumber(0.92, 1.1), y = (1 - e[1]) * R * 0.12 + rng:NextNumber(-1, 1), s = V(s * 1.7, s * 0.72, s * 1.25), w = (o.spin or 0.8) * (1.5 - 0.35 * ring), at = 0.04 * i, rot = rng:NextNumber(0, TAU) })
			end
		end
		local glows = {}
		for i = 1, LOW and 0 or 4 do
			glows[i] = { h = Light.board("glow", { bright = 1.6 }), a = i * 1.7, r = R * (0.2 + 0.17 * i), n = rng:NextNumber(0, 9) }
			table.insert(list, glows[i].h)
		end
		local cut = o.split and flat(o.split)
		Forms.act(life, list, function(t)
			if o.live and t < (o.open or life) and not o.live() then
				return true
			end
			local grow, torn = ss(0, 0.6, t), o.open and ss(o.open, o.open + 0.3, t) or 0
			local gone = 1 - ss(o.open and o.open + 0.25 or life - 0.6, life, t)
			for _, e in info do
				local dir = round(e.a + e.w * t)
				local p = c + dir * (e.r * (1.25 - 0.25 * grow) + (cut and 0 or R * 0.95 * torn)) + UP * (high + e.y)
				if cut then
					p += cut * (dir:Dot(cut) >= 0 and 1 or -1) * R * 0.95 * torn
				end
				local s = ss(e.at, e.at + 0.45, t) * (1 + 0.25 * torn)
				Forms.put(e.h, CF(p) * CFrame.lookAt(Vector3.zero, dir) * ANG(0, PI / 2, 0) * ANG(0.2 * math.sin(e.rot), 0, 0), e.s * math.max(0.004, s))
				Forms.fade(e.h, 1 - gone)
			end
			for _, e in glows do
				local on = math.max(0, math.noise(t * 7 + e.n, e.n) * 2.2) * grow * gone * (1 - torn)
				Light.show(e.h, c + round(e.a + t * 0.7) * e.r + UP * (high - 1), size * 1.6, o.lit, 1 - math.min(0.75, on))
			end
		end)
		return true
	end

	-- УДАР УШЁЛ В ШАХТУ: со дна его почти не видно, поэтому лопаются и края ямы наверху. Плиты кольцом, разломы от дыры, пыль
	function Havoc.rim(c, r, tone, o)
		o = o or {}
		local best, n = nil, 0
		for i = 1, 6 do
			local g = kit.ground(c + round(i / 6 * TAU) * r + UP * 24, 40)
			if g and g.Y > c.Y + 2.5 then
				best, n = math.min(best or g.Y, g.Y), n + 1
			end
		end
		if n < 3 then
			return false
		end
		local lip = V(c.X, best, c.Z)
		local turn = rng:NextNumber(0, 1)
		for i = 1, LOW and 3 or 6 do
			local dir = round((i + turn) / (LOW and 3 or 6) * TAU)
			if dir:Dot(lens(lip)) > 0.3 then
				continue -- перед самой камерой щель закрыла бы пол-экрана
			end
			Havoc.gash(lip + dir * (r * 0.8), dir, o.len or 12, 1.8, { glow = tone, fly = 0.12, life = 1.5, tall = i % 2 == 0 and 2.4 or 0 })
		end
		Havoc.ring(lip, r, 13, { tall = o.tall or 3.6, life = 1.4, lean = 0.75 })
		Havoc.dust(lip, r * 0.7, r * 3, 12, { size = 4.4, life = 0.95, tint = o.tint })
		Light.ripple(CF(lip + UP * 0.8), 2, r * 2.6, 1, tone, 0.45, { bright = 1.5 })
		return true
	end

	-- лучи из дыры в тучах до земли
	function Havoc.rays(c, high, n, wide, color, life, wait)
		n = LOW and 2 or n
		for i = 1, n do
			local h = Light.line("glow", { bright = 1.3 })
			local lean = round(i * 2.4) * high * rng:NextNumber(0.03, 0.12)
			local w = wide * rng:NextNumber(0.5, 1.2)
			Forms.act(life, { h }, function(_, k)
				local on = ss(0, 0.18, k) * (1 - ss(0.4, 1, k))
				Light.put(h, c + UP * high - lean * 0.4, c + lean, w * 0.5, w * 1.3, color, 1 - 0.55 * on, 1 - 0.3 * on)
			end, (wait or 0) + i * 0.03)
		end
	end

	-- БЛОКИ ИДУТ ВОЛНОЙ от точки c. high: высота гребня, speed: стадов в секунду
	function Havoc.wave(c, rows, high, speed, rig, o)
		local g = kit.ground(c + UP * 6, 26)
		if not Fx.Swell or not g then
			return
		end
		o = o or {}
		local eye, far = lens(g), (rows + 0.5) * 6
		rows = LOW and math.min(rows, poor() and 2 or 3) or rows
		Fx.Swell.run({ at = g, rows = rows, life = far / speed + 0.45, rig = rig, calm = 1.4, quick = true, clear = true, rim = 0.35, pale = o.pale or 0.7, move = function(col, t)
			local x = col.far - speed * t
			local y = high * math.exp(-(x / (x > 0 and 3 or 6.5)) ^ 2) * (1 - 0.5 * col.far / far) * (0.75 + 0.5 * col.n)
			y *= (1 - 0.85 * ss(-0.1, 0.6, col.out:Dot(eye))) * ss(2, 8, col.far) -- середину закрывает взрыв, там не поднимаем
			return y, 0.2 * y / high * (x > 0 and 1 or -0.6)
		end })
	end

	return Havoc
end
