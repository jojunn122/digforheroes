-- ТЯЖЁЛЫЙ ЛУЧ (по видео владельца, 2026-12-31). Сноп рваных клинков из одной точки: тёмная оболочка, красные полосы, по середине течёт белый жар, у пасти рваная звезда,
-- вокруг розовые разряды и искры чёрточками. Рисунок меняется 20 раз в секунду, поэтому луч рвётся, а не светится трубой. В конце сжимается в белую нитку со звездой и рассыпается на штрихи.
-- gather: до выстрела искра растёт в шар с белым кольцом, кольцо лопается, и всё схлопывается в точку. Формы: FxRayMesh (tools/model/fx_forms.py).
return function(Fx, part)
	local Ray = {}
	local kit, Light, Forms, Cine = Fx.kit, Fx.Light, Fx.Forms, Fx.Cine
	local LOW = kit.QUALITY < 1
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local PI, TAU, UP = math.pi, math.pi * 2, Vector3.yAxis
	local sin, cos, min, max = math.sin, math.cos, math.min, math.max
	local ss, over = Forms.ss, Forms.over
	local rng = Random.new()
	-- краски луча
	Ray.HOT = { hull = hex("4E0512"), red = hex("F00A24"), lit = hex("FF3448"), core = hex("FFE4E8"), arc = hex("FF6AD0"), ink = hex("1C0408") }

	local function ray3(a, b)
		return CFrame.lookAt(a, b, math.abs((b - a).Unit.Y) > 0.97 and V(1, 0, 0) or UP)
	end
	local function bulb(color, range)
		local p = part(Vector3.one * 0.2, CF(0, 1e4, 0), WHITE, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = color, range, 0, p
		return { p = p, l = l, give = function()
			p:Destroy()
		end }
	end

	-- o: from() и aim(t): откуда и куда, life, w: радиус у цели, grow: за сколько секунд долетел, floor: высота пола, hit(t, конец, dt), alive()
	function Ray.blast(o)
		local C, TAIL = o.colors or Ray.HOT, 0.55
		local life, w = o.life, o.w
		-- слои: форма, сколько рисунков, краска, материал, во сколько раз шире, на бумаге тушью какой он
		local LAYERS = {
			{ "raydark", 2, C.hull, NEON, 1.12, false }, { "rayred", 3, C.red, NEON, 1, true }, { "rayhot", 3, C.core, NEON, 0.95, true },
		}
		if not LOW then
			table.insert(LAYERS, { "rayred", 3, C.lit, NEON, 0.72, true })
			table.insert(LAYERS, { "rayhot", 3, C.core, NEON, 0.55, true })
			table.insert(LAYERS, { "raydark", 2, C.ink, SMOOTH, 1.25, false })
		end
		local list, turn = {}, {}
		local STAR = { { 1, C.red, NEON, 1 }, { 2, C.ink, SMOOTH, 1.25 }, not LOW and { 2, C.lit, NEON, 0.6 } or nil }
		local star = #LAYERS
		local stage = -1
		local function roll(paper)
			for i, y in LAYERS do
				if list[i] then
					Forms.give(list[i])
				end
				local c = paper and ((paper == "black") == y[6] and WHITE or BLACK) or y[3]
				list[i] = Forms.take(y[1] .. rng:NextInteger(1, y[2]), c, c == BLACK and SMOOTH or paper and NEON or y[4], 0)
				turn[i] = rng:NextNumber(0, TAU)
			end
			for i, y in STAR do
				local n = star + i
				if list[n] then
					Forms.give(list[n])
				end
				local c = paper and ((paper == "black") == (i ~= 2) and WHITE or BLACK) or y[2]
				list[n] = Forms.take("raystar" .. y[1], c, c == BLACK and SMOOTH or paper and NEON or y[3], 0)
				turn[n] = rng:NextNumber(0, TAU)
			end
		end
		roll()
		local base = star + #STAR
		local function also(h)
			base += 1
			list[base] = h
			return h
		end
		local heart, vein = also(Light.line("solid", { bright = 2, z = 3 })), also(Light.line("glow", { bright = 1.8, z = 2 }))
		local halo, spot, tip, thread, red = also(Light.line("glow", { bright = 1.5 })), also(Light.board("glow", { bright = 1.6, z = 3 })), also(Light.board("star", { bright = 1.8, z = 5 })), also(Light.line("solid", { bright = 2.2, z = 2 })), also(Light.line("glow", { bright = 1.4 }))
		-- искры чёрточками летят вдоль луча снаружи
		local dash, seeds = {}, {}
		for i = 1, LOW and 5 or 18 do
			dash[i] = also(Light.line("solid", { bright = 1.8 }))
			seeds[i] = { t = rng:NextNumber(), a = rng:NextNumber(0, TAU), r = rng:NextNumber(0.75, 1.5), v = rng:NextNumber(2.4, 4), l = rng:NextNumber(0.012, 0.04) }
		end
		-- нитка в конце рвётся на штрихи
		local bits = {}
		for i = 1, LOW and 5 or 11 do
			bits[i] = also(Light.line("solid", { bright = 2 }))
		end
		local lamps = { also(bulb(C.red, 60)), not LOW and also(bulb(C.red, 60)) or nil, not LOW and also(bulb(C.red, 60)) or nil }
		local arcIn, a, b = 0, nil, nil
		Forms.act(life + TAIL, list, function(t, _, dt)
			if o.alive and not o.alive() then
				return true
			end
			a = o.from()
			local want = o.aim(min(t, life))
			b = a:Lerp(want, min(1, (t + 0.02) / (o.grow or 0.12)))
			local d = b - a
			local len = d.Magnitude
			if len < 1 then
				return nil
			end
			local paper = Cine.paper()
			local now = t // (LOW and 0.085 or 0.05) + (paper == "white" and 1e4 or paper and 2e4 or 0)
			local live = t < life
			if now ~= stage and live then
				stage = now
				roll(paper)
			end
			-- толчками: распирает на каждом такте, к концу сжимается в нитку
			local thin = 1 - ss(life - 0.16, life, t)
			local beat = 1 + 0.09 * sin(t * 47) + 0.07 * sin(t * 83 + 1)
			local fat = w * over(min(1, 0.35 + t / 0.1)) * beat * max(0.02, thin)
			local cf = ray3(a, b)
			for i, y in LAYERS do
				-- клинки бегут вперёд: каждый рисунок чуть вытягивается, пока не сменится
				local run = 1 + 0.05 * ((t % 0.05) / 0.05)
				Forms.put(list[i], live and cf * ANG(0, 0, turn[i]) or CF(0, 1e4, 0), V(fat * y[5], fat * y[5], len * run))
			end
			local s = o.star or w * 1.5
			for i, y in STAR do
				local z = s * y[4] * (0.8 + 0.25 * sin(t * 60 + i * 2)) * thin
				Forms.put(list[star + i], live and cf * ANG(0, 0, turn[star + i]) or CF(0, 1e4, 0), V(z, z, z))
			end
			local on = live and thin or 0
			-- белый жар по середине виден сквозь клинки, толчками то шире, то уже
			local flow = 0.7 + 0.3 * sin(t * 39) * sin(t * 23 + 2)
			Light.put(heart, a, b, w * 0.1 * on, w * 0.62 * flow * on, paper == "white" and BLACK or C.core, 0, 0.1)
			Light.put(vein, a, b, w * 0.5 * on, w * 1.9 * on, C.red, 0.15, 0.25)
			Light.put(halo, a, b, w * 1.4 * on, w * 4 * on, C.red, 0.55, 0.6)
			local fade = 1 - ss(0, TAIL * 0.7, t - life)
			Light.show(spot, a, live and s * 2.1 * thin + 2 or s * 1.2 * fade, C.red, 0.3)
			Light.show(tip, a, live and s * (1.1 + 0.4 * sin(t * 71)) or s * 2.3 * fade, live and C.core or C.lit, 0, live and t * 3 or 0)
			-- зарево на полу
			if o.floor then
				Light.put(red, V(a.X, o.floor + 0.6, a.Z), V(b.X, o.floor + 0.6, b.Z), w * 3 * on, w * 6 * on, C.red, 0.5, 0.6)
			end
			for i, q in lamps do
				local p = a:Lerp(b, ({ 0.12, 0.4, 0.75 })[i])
				q.p.CFrame = CF(o.floor and V(p.X, max(o.floor + 6, p.Y - w), p.Z) or p)
				q.l.Brightness = Fx.lux(3.4) * on * beat
			end
			local right, up = cf.RightVector, cf.UpVector
			for i, q in seeds do
				local u = (q.t + t * q.v) % 1
				local r = w * q.r * (0.1 + 0.95 * u ^ 0.7)
				local p = a + d * u + (right * cos(q.a) + up * sin(q.a)) * r
				if live and thin > 0.4 then
					Light.put(dash[i], p, p + d * q.l, 0.5, 0.35, i % 3 == 0 and C.core or C.lit, 0)
				else
					Light.off(dash[i])
				end
			end
			-- нитка, потом штрихи
			local tail = t - life
			if tail > -0.1 and tail < 0.16 then
				Light.put(thread, a, b, w * 0.11 * (1 - max(0, tail) / 0.16) + 0.25, w * 0.16 * (1 - max(0, tail) / 0.16) + 0.25, C.core, 0)
			else
				Light.off(thread)
			end
			for i, h in bits do
				if tail > 0.08 then
					local u0 = (i - 0.5 + 0.35 * sin(i * 5)) / #bits + tail * 0.08
					local l = (0.4 + 0.3 * sin(i * 3)) / #bits * (1 - ss(0.08, TAIL, tail))
					Light.put(h, a + d * u0, a + d * min(1, u0 + l), 0.55 * fade + 0.08, 0.35 * fade + 0.05, i % 2 == 0 and C.core or C.lit, 0)
				else
					Light.off(h)
				end
			end
			-- розовые разряды скачут по оболочке
			arcIn -= dt
			if arcIn <= 0 and live and not paper then
				arcIn = LOW and 0.16 or 0.06
				local u = rng:NextNumber(0.02, 0.75)
				local g, v = rng:NextNumber(0, TAU), min(1, u + rng:NextNumber(0.1, 0.2))
				local function at(q, e)
					return a + d * q + (right * cos(e) + up * sin(e)) * w * (0.15 + 0.95 * q ^ 0.7)
				end
				Forms.bolt(at(u, g), at(v, g + rng:NextNumber(-0.7, 0.7)), { w = min(3, w * 0.13), core = WHITE, color = C.arc, life = 0.13 })
			end
			if live and o.hit then
				o.hit(t, b, dt)
			end
			return nil
		end)
	end

	-- ШАР до выстрела. at(): где, size: какой в конце, life: сколько копит (последние 0.16 с схлопывается в точку)
	function Ray.gather(at, size, life, o)
		o = o or {}
		local C = o.colors or Ray.HOT
		local ball, shell = part(Vector3.one, CF(0, 1e4, 0), C.red, 0, Enum.PartType.Ball, NEON), part(Vector3.one, CF(0, 1e4, 0), C.red, 0.55, Enum.PartType.Ball, NEON)
		local glow, spark, long = Light.board("glow", { bright = 1.7, z = 3 }), Light.board("star", { bright = 1.9, z = 6 }), Light.board("glow", { bright = 1.9, z = 6 })
		-- белое рваное кольцо крутится вокруг: два полумесяца лицом к камере
		local moons = { Forms.take("crescent2", C.core, NEON, 0), Forms.take("crescent3", C.core, NEON, 0), Forms.take("crescent2", C.ink, SMOOTH, 0) }
		local list = { glow, spark, long, moons[1], moons[2], moons[3], { give = function()
			ball:Destroy()
			shell:Destroy()
		end } }
		local lines, seeds = {}, {}
		for i = 1, LOW and 5 or 16 do
			lines[i] = Light.line("glow", { bright = 1.6 })
			table.insert(list, lines[i])
			seeds[i] = { d = rng:NextUnitVector(), t = rng:NextNumber(), v = rng:NextNumber(1.3, 2.2) }
		end
		local arcIn, SHUT = 0, 0.16
		Forms.act(life, list, function(t, _, dt)
			if o.alive and not o.alive() then
				return true
			end
			local p, cam = at(), workspace.CurrentCamera
			local k = min(1, t / (life - SHUT))
			local shut = ss(life - SHUT, life - 0.03, t)
			-- растёт рывками: каждый удар сердца больше прежнего
			local puls = 1 + 0.13 * max(0, sin(k * k * 34)) + 0.04 * sin(t * 50)
			local s = size * (0.1 + 0.9 * k ^ 1.4) * puls * (1 - 0.96 * shut)
			ball.Size, ball.CFrame = Vector3.one * s, CF(p)
			ball.Color = C.red:Lerp(C.core, 0.25 * k + 0.75 * shut)
			shell.Size, shell.CFrame = Vector3.one * s * 1.3, CF(p)
			Light.show(glow, p, (size * 0.8 + s * 3.4) * (1 - 0.7 * shut), C.red, 0.25)
			Light.show(spark, p, size * (0.3 + 0.5 * k) * (1 - shut) + size * 3.4 * sin(shut * PI), C.core, 0, t * 0.8)
			Light.show(long, p, size * (0.16 + 0.5 * shut), C.lit, 0.15, 0, 14)
			if cam then
				local face = CFrame.lookAt(p, cam.CFrame.Position) * ANG(PI / 2, 0, 0)
				local grow = ss(0.2, 0.5, k) * (1 - ss(0.35, 1, shut))
				local r = s * 0.78 + size * 0.8 * shut
				for i, h in moons do
					local z = r * (i == 3 and 1.16 or 1) * max(0.01, grow)
					Forms.put(h, face * ANG(0, t * (i == 2 and -7 or 6) + i * 2.4, 0), V(z, size * 0.1 * max(0.01, grow), z))
				end
			end
			for i, h in lines do
				local q = seeds[i]
				local u = (q.t + t * q.v) % 1
				local far = size * (1 + 4.6 * (1 - u) ^ 1.3)
				if shut > 0 then
					Light.off(h)
				else
					Light.put(h, p + q.d * far, p + q.d * (far + size * 1.3 * sin(u * PI)), 0.25, size * 0.11, i % 4 == 0 and C.core or C.red, 0, 0.85)
				end
			end
			arcIn -= dt
			if arcIn <= 0 and k > 0.25 and shut == 0 then
				arcIn = (LOW and 0.2 or 0.09) * (1.3 - k)
				local e = rng:NextUnitVector()
				Forms.bolt(p + e * s * 0.5, p + (e + rng:NextUnitVector() * 0.8).Unit * size * rng:NextNumber(1, 1.9), { w = size * 0.3, core = WHITE, color = rng:NextNumber() < 0.4 and C.arc or C.lit, life = 0.12 })
			end
			return nil
		end)
	end

	return Ray
end
