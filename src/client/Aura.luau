-- АУРА SELKA И ГОРЯЩИЙ МЕЧ (черновик 2026-12-25): повтор ролика, который прислал владелец. Крутится по кругу, сколько нужно.
-- Аура: чаша из сотни светящихся нитей от ног, розовые дуги вокруг тела, иглы и белые клочья летят вверх, тёмно-фиолетовый дым.
-- Меч: рукоятью вниз висит в воздухе, вместо клинка синее пламя из белых и синих запятых, тонкие линии, искры и длинный синий блик.
-- Почти всё это лучи (Light), деталей мало: аура 14, меч около 60, на телефоне меньше.
-- local a = Aura.new({ sword = true }); каждый кадр a.step(t, CFrame ступней, сила 0..1, CFrame гарды меча или nil); в конце a.stop()
return function(Fx, part)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local PI, TAU = math.pi, math.pi * 2
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local HIDE = CF(0, 1e4, 0)
	local hex = Color3.fromHex
	local WHITE = Color3.new(1, 1, 1)
	local LOW = Fx.kit.QUALITY < 1
	local Forms, Light = Fx.Forms, Fx.Light
	local Aura = {}
	local function many(n)
		return LOW and math.ceil(n * 0.4) or n
	end
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	-- случайное число от номера: на каждом витке у частицы свои место и размер, но кадр всегда повторим
	local function dice(i, j)
		local v = math.sin(i * 127.1 + j * 311.7) * 43758.5453
		return v - math.floor(v)
	end

	function Aura.new(o)
		o = o or {}
		local held, parts = {}, {}
		local function line(kind, q)
			local h = Light.line(kind, q)
			table.insert(held, h)
			return h
		end
		local function form(name, color, mat)
			local h = Forms.take(name, hex(color), mat or NEON, 0)
			Forms.put(h, HIDE, Vector3.one)
			table.insert(held, h)
			return h
		end
		local function piece(size, color, mat, shape)
			local p = part(size, HIDE, hex(color), 0, shape or Enum.PartType.Block, mat or NEON)
			p.CanQuery, p.CastShadow = false, false
			table.insert(parts, p)
			return p
		end
		-- ЛЕНТА, острая с двух концов: две половины луча. bend: точка, через которую она выгнута
		local function ribbon(q)
			return { line(q and "glow" or "solid", { bright = q and 1 or 0.9, le = q and 1 or 0.35, n = 8 }), line(q and "glow" or "solid", { bright = q and 1 or 0.9, le = q and 1 or 0.35, n = 8 }) }
		end
		local function drawArc(r, cf, radius, a0, a1, w, color, tr)
			local mid = (a0 + a1) / 2
			local pull = 4 / 3 * math.tan((a1 - a0) / 8) * radius
			local function at(a)
				return cf:PointToWorldSpace(V(math.cos(a), math.sin(a), 0) * radius), cf:VectorToWorldSpace(V(-math.sin(a), math.cos(a), 0)) * pull
			end
			local p0, d0 = at(a0)
			local p1, d1 = at(mid)
			local p2, d2 = at(a1)
			Light.put(r[1], p0, p1, 0, w, color, tr, tr, p0 + d0, p1 - d1)
			Light.put(r[2], p1, p2, w, 0, color, tr, tr, p1 + d1, p2 - d2)
		end
		local function off(r)
			Light.off(r[1])
			Light.off(r[2])
		end

		-- ЧАША: широкие лепестки света (сплошной диск), поверх них летят мягкие мазки, тонкие нити и петли-шпильки
		local petals, threads = {}, {}
		for i = 1, many(44) do
			petals[i] = { b = line("glow", { bright = 1, n = 4 }), i = i }
		end
		for i, kind in { "stroke", "thread", "pin" } do
			for m = 1, many(({ 110, 100, 44 })[i]) do
				local b = kind == "stroke" and line("glow", { bright = 1.15, n = 4 }) or line("solid", { bright = 0.9, le = 0.85, n = kind == "pin" and 12 or 4 })
				table.insert(threads, { b = b, kind = kind, i = m + i * 200, u = dice(m, i), life = 0.75 + 0.55 * dice(m, i + 3) })
			end
		end
		local arcs = {}
		for i = 1, LOW and 3 or 5 do
			arcs[i] = { s = ribbon(false), g = ribbon(true), i = i, u = i * 0.618 % 1, life = 0.62 + 0.2 * dice(i, 3) }
		end
		local needles = {}
		for i = 1, many(20) do
			needles[i] = { s = ribbon(false), g = line("glow", { bright = 1.2 }), i = i, u = dice(i, 4), life = 0.9 + 0.8 * dice(i, 5) }
		end
		local shreds = {}
		for i = 1, many(14) do
			shreds[i] = { p = piece(V(0.04, 0.3, 0.3), i % 4 == 0 and "E4D4FF" or "A884E8", NEON, Enum.PartType.Wedge), i = i, u = dice(i, 6), life = 1.3 + 0.8 * dice(i, 7) }
		end
		local smoke = {}
		for i = 1, many(12) do
			smoke[i] = { b = line("wisp", { bright = 1, le = 0.7 }), i = i, u = i / many(12), life = 1.7 }
		end
		local core, floor = line("glow", { bright = 1 }), Light.card("soft_glow")
		table.insert(held, floor)
		local function lamp(color, range)
			local p = piece(V(0.1, 0.1, 0.1), color)
			p.Transparency = 1
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Shadows, l.Parent = hex(color), range, 0, false, p
			return { p = p, l = l }
		end
		local shine = lamp("9A4CFF", 22)

		-- МЕЧ
		local sword
		if o.sword then
			sword = { commas = {}, flames = {}, rods = {}, sparks = {}, grip = {} }
			local function fixed(size, cf, color, mat, shape)
				table.insert(sword.grip, { p = piece(size, color, mat, shape), cf = cf })
			end
			fixed(V(0.3, 1.5, 0.22), CF(0, -0.85, 0), "0B0A14", SMOOTH)
			fixed(V(0.36, 0.16, 0.28), CF(0, -1.62, 0), "05040A", SMOOTH)
			fixed(V(0.12, 0.95, 0.95), ANG(0, 0, PI / 2), "0B0A14", SMOOTH, Enum.PartType.Cylinder)
			for k = 0, 3 do
				-- белые ромбы оплётки
				fixed(V(0.13, 0.13, 0.25), CF(0, -0.32 - 0.34 * k, 0) * ANG(0, 0, PI / 4), "C9CCF0", NEON)
			end
			fixed(V(0.16, 5.6, 0.05), CF(0, 2.85, 0), "1636B8", NEON)
			for i = 1, many(40) do
				local tone = ({ "F2F4FF", "8AA0F0", "3C54D0", "C4D0FF", "2238B0" })[i % 5 + 1]
				sword.commas[i] = { h = form(i % 3 == 0 and "cloud" .. i % 2 + 1 or "crescent1", tone), blob = i % 3 == 0, i = i, u = dice(i, 8), life = 1 + 0.5 * dice(i, 9) }
			end
			for i = 1, many(8) do
				-- чёрные язычки в белой обводке: белый чуть больше и стоит позади
				sword.flames[i] = { a = form("lick" .. i % 3 + 1, "05060F", SMOOTH), b = form("lick" .. i % 3 + 1, "DDE4FF"), i = i, u = dice(i, 10), life = 0.7 + 0.4 * dice(i, 11) }
			end
			for i = 1, 6 do
				sword.rods[i] = line("solid", { bright = 1.6 })
			end
			for i = 1, many(16) do
				sword.sparks[i] = { b = line("glow", { bright = 3 }), i = i, u = dice(i, 12), life = 0.8 + 0.7 * dice(i, 13) }
			end
			sword.glow, sword.heart, sword.streak = line("glow", { bright = 0.9 }), line("glow", { bright = 0.7 }), line("glow", { bright = 0.6 })
			sword.shine = lamp("2A48FF", 26)
		end

		local a = {}
		-- виток частицы: k доля жизни, n номер витка
		local function turn(q, t)
			local x = t / q.life + q.u
			return x % 1, math.floor(x)
		end
		function a.step(t, feet, power, hilt)
			local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame or CF()
			local on = power > 0.01
			local base = feet.Position
			-- чаша: точка на её стенке. d: сколько от ног, w: угол
			local function bowl(d, w)
				local u = d / 7.5
				w += 0.22 * u * u
				return base + V(math.cos(w) * d, 0.1 + 2.3 * u * u, math.sin(w) * d)
			end
			for _, q in petals do
				if on then
					local w = q.i * 2.39996 + t * 0.12
					local far = (8.4 + 1.6 * dice(q.i, 60) + 0.5 * math.sin(t * 5 + q.i)) * (0.35 + 0.65 * power)
					Light.put(q.b, bowl(0.2, w), bowl(far, w), 1.5, 2.3, hex(q.i % 3 == 0 and "7A2CF0" or "4A1CD8"), 1 - 0.62 * power, 1 - 0.5 * power, bowl(far * 0.33, w), bowl(far * 0.67, w))
				else
					Light.off(q.b)
				end
			end
			for _, q in threads do
				local k, n = turn(q, t)
				if not on then
					Light.off(q.b)
					continue
				end
				local r1, r2 = dice(q.i, n), dice(q.i + 50, n)
				local w = q.i * 2.39996 + r1 * 0.5
				local grown = 0.35 + 0.65 * power
				-- всё рождается у ног и уходит наружу, замедляясь; к краю темнеет и тает
				local go = 1 - (1 - k) * (1 - k)
				local shown = ss(0, 0.12, k) * (1 - ss(0.6, 1, k)) * math.min(1, power * 1.4)
				local a = (0.4 + (q.kind == "stroke" and 1.6 + 2 * r2 or 3 + 2.4 * r2) * go) * grown
				local tone = hex("FFC4F4"):Lerp(hex("7A30F0"), ss(0.1, 0.85, k))
				if q.kind == "pin" then
					-- шпилька: луч уходит наружу и возвращается рядом
					local reach, half = (0.9 + 1.1 * r1) * grown, (0.09 + 0.07 * r2) / math.max(1, a) * (r1 > 0.5 and 1 or -1)
					Light.put(q.b, bowl(a, w - half), bowl(a, w + half), 0.045, 0.045, tone:Lerp(hex("E8B0FF"), 0.4), 1 - 0.85 * shown, 1 - 0.85 * shown, bowl(a + reach * 1.33, w - half), bowl(a + reach * 1.33, w + half))
				else
					local soft = q.kind == "stroke"
					local b = a + (soft and 3.6 + 2 * r1 or 1.4 + 1.8 * r1) * grown
					local thick = soft and 0.3 + 0.34 * r2 or 0.035 + 0.045 * r2
					Light.put(q.b, bowl(a, w), bowl(b, w), thick * 0.7, thick, tone, 1 - (soft and 0.95 or 0.8) * shown, soft and 1 - 0.6 * shown or 1, bowl(a + (b - a) * 0.33, w), bowl(a + (b - a) * 0.67, w))
				end
			end
			-- дуги: проносятся вокруг тела, каждая в своей плоскости
			for _, q in arcs do
				local k, n = turn(q, t)
				if on and k < 0.86 then
					local r1, r2, r3 = dice(q.i, n + 20), dice(q.i + 9, n + 20), dice(q.i + 17, n + 20)
					local cf = CF(base + V(0, 2.3 + 1 * r3, 0)) * ANG(0, TAU * r1 + k * 1.2, 0) * ANG((r2 - 0.5) * 1.5, 0, 0)
					local lead = TAU * r3 + 3.4 * k
					local long = 1.9 * math.sin(math.min(1, k * 1.25) * PI) + 0.1
					local rad = 3 + 1.5 * r2
					drawArc(q.s, cf, rad, lead, lead + long, 0.42 * power * (1 - ss(0.5, 0.86, k)), hex("F866F2"), 0)
					drawArc(q.g, cf, rad, lead, lead + long, 1.5 * power * (1 - ss(0.5, 0.86, k)), hex("B030F0"), 0.35)
				else
					off(q.s)
					off(q.g)
				end
			end
			-- иглы летят вверх
			for _, q in needles do
				local k, n = turn(q, t)
				if on then
					local r1, r2, r3 = dice(q.i, n + 40), dice(q.i + 21, n + 40), dice(q.i + 37, n + 40)
					local d = 1.8 + 4.6 * r2
					local at = base + V(math.cos(TAU * r1) * d, 0.4 + (5 + 4.5 * r3) * k, math.sin(TAU * r1) * d)
					local len, w = (0.7 + 1.5 * r3) * math.sin(k * PI), (r2 > 0.7 and 0.24 or 0.09) * math.sin(k * PI) * power
					local up = V((r1 - 0.5) * 0.18, 1, (r2 - 0.5) * 0.18).Unit * len
					local tone = hex("F47CF6"):Lerp(hex("9A4CFF"), r3 * 0.6)
					Light.put(q.s[1], at - up, at, 0, w, tone)
					Light.put(q.s[2], at, at + up, w, 0, tone)
					Light.put(q.g, at - up, at + up, w * 4, w * 4, hex("A03CFF"), 0.4, 0.4)
				else
					off(q.s)
					Light.off(q.g)
				end
			end
			-- белые клочья кувыркаются
			for _, q in shreds do
				local k, n = turn(q, t)
				local r1, r2 = dice(q.i, n + 60), dice(q.i + 13, n + 60)
				local d = 1.6 + 4 * r2 + 1.5 * k
				local w = TAU * r1 + 0.8 * k
				local s = (0.12 + 0.4 * dice(q.i + 5, n)) * math.sin(k * PI) * power
				q.p.Size = V(0.05, math.max(0.05, s * 1.5), math.max(0.05, s))
				q.p.CFrame = on and CF(base + V(math.cos(w) * d, 0.3 + 6.5 * k, math.sin(w) * d)) * ANG(t * 3 + q.i, t * 2.3 + q.i * 2, q.i) or HIDE
			end
			-- дым: тёмные ленты вверх
			for _, q in smoke do
				local k, n = turn(q, t)
				local r1, r2 = dice(q.i, n + 80), dice(q.i + 3, n + 80)
				local tr = 1 - 0.34 * math.sin(k * PI) * power
				if on then
					local at = base + V(math.cos(TAU * r1) * (0.8 + 1.6 * r2), 1.5 + 6.5 * k, math.sin(TAU * r1) * (0.8 + 1.6 * r2))
					Light.put(q.b, at - V(0, 1.9 + k, 0), at + V(0.3 * math.sin(t + q.i), 1.9 + 1.4 * k, 0), 1.5, 2.2, hex(r2 > 0.6 and "7A2A9A" or "4A22B8"), tr, tr)
				else
					Light.off(q.b)
				end
			end
			if on then
				Light.show(core, base + V(0, 0.9, 0), 4.4 * power, hex("8A34F0"), 0.55, 0, 1.9)
				Light.putCard(floor, CF(base + V(0, 0.06, 0)) * Light.FLAT, 22, 22, hex("4A1CD8"), 1 - 0.5 * power, 1)
			else
				Light.off(core)
				Light.putCard(floor, HIDE, 1, 1, WHITE, 1)
			end
			shine.p.CFrame = CF(base + V(0, 2.2, 0) + (eye.Position - base) * V(1, 0, 1) * 0.22)
			shine.l.Brightness = 2.6 * power * (0.9 + 0.1 * math.sin(t * 17))

			if not sword then
				return
			end
			local show = hilt ~= nil and on
			hilt = hilt or HIDE
			for _, q in sword.grip do
				q.p.CFrame = show and hilt * q.cf or HIDE
			end
			local up = hilt.UpVector
			local long = 7.4
			for _, q in sword.commas do
				local k, n = turn(q, t)
				local r1, r2 = dice(q.i, n + 100), dice(q.i + 7, n + 100)
				local s = (0.3 + 0.36 * r2) * math.sin(k ^ 0.7 * PI) * (0.8 + 0.5 * k)
				local wide = 0.12 + 0.34 * math.sin(k * PI)
				-- запятая повёрнута плоскостью к камере
				local at = hilt.Position + up * (0.3 + long * k) + eye.RightVector * ((r1 - 0.5) * 2 * wide + 0.12 * math.sin(t * 7 + q.i)) - eye.LookVector * 0.3 * (r2 - 0.3)
				local face = CFrame.fromMatrix(at, eye.RightVector, -eye.LookVector, eye.UpVector) * ANG(0, TAU * r1 + (r2 - 0.5) * 5 * k, 0)
				-- запятая сжата с боков, чтобы не читалась кольцом; каждая третья форма это сплошная капля
				Forms.put(q.h, show and s > 0.03 and face or HIDE, q.blob and V(s * 0.55, s * 0.12, s * 0.95) or V(s * 0.6, s * 0.6, s * 1.2))
			end
			for _, q in sword.flames do
				local k, n = turn(q, t)
				local r1, r2 = dice(q.i, n + 120), dice(q.i + 11, n + 120)
				local s = (0.5 + 0.5 * r2) * math.sin(k * PI)
				local at = hilt.Position + up * (0.2 + (long - 0.6) * r2 + 1.1 * k) + eye.RightVector * (r1 > 0.5 and 1 or -1) * (0.4 + 0.22 * r1)
				local cf = CFrame.fromMatrix(at, eye.RightVector, up)
				local ok = show and s > 0.06
				Forms.put(q.a, ok and cf - eye.LookVector * 0.25 or HIDE, V(s * 0.75, s * 1.35, s * 0.75))
				Forms.put(q.b, ok and (cf - up * s * 0.12) + eye.LookVector * 0.25 or HIDE, V(s * 1.05, s * 1.75, s * 1.05))
			end
			if not show then
				for _, h in sword.rods do
					Light.off(h)
				end
				for _, q in sword.sparks do
					Light.off(q.b)
				end
				Light.off(sword.glow)
				Light.off(sword.heart)
				Light.off(sword.streak)
				sword.shine.l.Brightness = 0
				return
			end
			for i, h in sword.rods do
				local side = eye.RightVector * ((i - 3.5) * 0.13 + 0.05 * math.sin(t * 5 + i * 2))
				local from = 0.2 + 1.4 * dice(i, 1) * (0.5 + 0.5 * math.sin(t * 3 + i))
				Light.put(h, hilt.Position + side + up * from, hilt.Position + side * 1.25 + up * (from + 3 + 1.6 * dice(i, 2)), 0.05, 0.02, hex(i % 2 == 0 and "6FA0FF" or "2F6BFF"), 0, 0.6)
			end
			for _, q in sword.sparks do
				local k, n = turn(q, t)
				local r1, r2 = dice(q.i, n + 140), dice(q.i + 5, n + 140)
				local at = hilt.Position + up * (0.2 + long * r2 + 1.2 * k) + eye.RightVector * (r1 - 0.5) * (1.2 + 1.4 * k)
				Light.show(q.b, at, 0.17 * (1 - k * k), hex(q.i % 3 == 0 and "CFE0FF" or "FF9A3C"))
			end
			local hum = 1 + 0.06 * math.sin(t * 13)
			Light.put(sword.glow, hilt.Position - up * 0.8, hilt.Position + up * (long + 1.2), 4.2 * hum, 4.2 * hum, hex("1C3CFF"), 0.25, 0.25)
			Light.put(sword.heart, hilt.Position - up * 0.1, hilt.Position + up * (long + 0.5), 1.1 * hum, 1.1 * hum, hex("4A78FF"), 0.15, 0.3)
			-- длинный горизонтальный блик через весь кадр
			local mid = hilt.Position + up * long * 0.62
			Light.put(sword.streak, mid - eye.RightVector * 46, mid + eye.RightVector * 46, 2.6, 2.6, hex("1028B0"), 0.45, 0.45)
			sword.shine.p.CFrame, sword.shine.l.Brightness = hilt + up * 2 - eye.LookVector * 1.5, 1.8 * hum
		end
		function a.stop()
			for _, h in held do
				Forms.give(h)
			end
			for _, p in parts do
				p:Destroy()
			end
			held, parts = {}, {}
		end
		return a
	end
	return Aura
end
