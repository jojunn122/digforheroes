-- ГРАВИТАЦИЯ SELKA: чёрное и густо-фиолетовое с раскалёнными белыми краями. needles (тяжесть вдавила землю, обломки повисли и упали копьями),
-- shoal (камни сжались в чёрный шар с белым кольцом), skerry (вырвал плиту и летит на ней), moonfall (4 шага, меч, разрез, падает метеор; в катсцене луна).
-- Почти всё живёт в списке acts: функция вызывается каждый кадр, пока не выйдет срок, потом детали уходят в пул.
-- Время ударов берём из фигур сервера и чисел SkillShapes, позу рисует Rig:dance. На телефоне частей вдвое меньше.
return function(Fx, part, tween, Blade)
	local Tide = {}
	local kit, Drop, Cine = Blade.kit, Fx.Drop, Fx.Cine
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SLATE, ROCK, FIELD, GLASS = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Rock, Enum.Material.ForceField, Enum.Material.Glass
	local WHITE, VIOLET, GRAPE, DEEP, NIGHT = hex("FFFAFF"), hex("8A35F5"), hex("5A16B8"), hex("2C0A62"), hex("0B0416")
	local ORCHID, LILAC, STEEL = hex("BE62FF"), hex("E6CCFF"), hex("9A86C8")
	local MOON, MARE, DUST = hex("D9CCF2"), hex("8672B0"), hex("8A7D9E")
	local LOW = kit.QUALITY < 1
	local HIDE = CF(0, 1e4, 0)
	local PI, TAU = math.pi, math.pi * 2
	local DOWN, UP = V(0, -1, 0), V(0, 1, 0)

	---------------------------------------------------------------------------
	-- ПУЛ: egg (шар, растянутый по размеру), box (брусок), ball (ровный шар: купола из ForceField)
	local pools = { egg = {}, box = {}, ball = {} }
	local function take(kind, color, tr, mat)
		local q = table.remove(pools[kind])
		if not q then
			q = part(Vector3.one, HIDE, color, 1, kind == "ball" and Enum.PartType.Ball or nil, NEON)
			if kind == "egg" then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Parent = q
			end
		end
		q.Color, q.Material, q.Transparency = color, mat or NEON, tr or 0
		return q
	end
	local function give(kind, q)
		q.Transparency, q.CFrame = 1, HIDE
		if #pools[kind] < 420 then
			table.insert(pools[kind], q)
		else
			q:Destroy()
		end
	end
	local function n1(a, b)
		return math.clamp(math.noise(a + 0.37, b, 0.61) * 1.8, -1, 1)
	end
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	local function out3(k)
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end
	local function back(k)
		-- разгон с лёгким перелётом
		k = math.clamp(k, 0, 1) - 1
		return 1 + 2.4 * k ^ 3 + 1.4 * k * k
	end
	local function ground(pos)
		return kit.ground(pos + V(0, 3, 0)) or pos
	end
	local function flatDir(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	-- длинная сторона Y вдоль dir
	local function along(pos, dir)
		local up = math.abs(dir.Y) > 0.95 and Vector3.xAxis or UP
		return CFrame.lookAt(pos, pos + dir, up) * ANG(-PI / 2, 0, 0)
	end
	local function alive(rig)
		return rig and not rig.dead and rig.frames.root ~= nil
	end
	local function hand(rig, side, far)
		-- у героя с локтями это настоящая кисть
		local fist = rig.crewOn and rig.frames["fist" .. (side or "R")]
		return (fist and fist * CF(0, -((far or 1.7) - 1.35) * rig.scale, 0) or rig.frames["arm" .. (side or "R")] * CF(0, -(far or 1.7) * rig.scale, 0)).Position
	end
	-- камень у самой камеры закрыл бы весь экран: такие не рисуем
	local function close(pos, r)
		local cam = workspace.CurrentCamera
		return cam ~= nil and (cam.CFrame.Position - pos).Magnitude < r
	end
	local function many(n)
		return LOW and math.ceil(n * 0.27) or n
	end

	-- ДЕЙСТВИЕ: fn(t, k, dt) каждый кадр, k от 0 до 1. Вернула true: закончить раньше. done: убрать детали
	local acts = {}
	local function act(life, fn, done)
		local a = { t = 0, life = life, fn = fn, done = done }
		table.insert(acts, a)
		return a
	end
	-- то же с деталями из одного пула: сами вернутся
	local function acting(life, kind, list, fn)
		return act(life, fn, function()
			for _, q in list do
				give(kind, q)
			end
		end)
	end
	local function stepActs(dt)
		for i = #acts, 1, -1 do
			local a = acts[i]
			a.t += dt
			if a.t >= a.life or a.fn(a.t, math.max(0, a.t / a.life), dt) then
				table.remove(acts, i)
				if a.done then
					a.done()
				end
			end
		end
	end

	---------------------------------------------------------------------------
	-- ОБЛОМКИ: камни летят по дуге, один раз отскакивают, лежат и уменьшаются. Земля ушла: летят дальше вниз
	local flings = {}
	local MAX = LOW and 50 or 210
	local function fling(pos, v, size, color, mat, o)
		if #flings >= MAX then
			return
		end
		o = o or {}
		local q = take("box", color, 0, mat or SLATE)
		q.Size = typeof(size) == "Vector3" and size or V(size, size * rng:NextNumber(0.6, 1), size * rng:NextNumber(0.7, 1.1))
		table.insert(flings, { q = q, pos = pos, v = v, size = q.Size, spin = rng:NextUnitVector() * rng:NextNumber(3, 10), rot = ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), t = 0, life = o.life or rng:NextNumber(1.3, 2.1), floor = o.floor or pos.Y - 60, g = o.g or 70 })
	end
	local function stepFlings(dt)
		for i = #flings, 1, -1 do
			local o = flings[i]
			o.t += dt
			if o.t >= o.life then
				flings[i] = flings[#flings]
				flings[#flings] = nil
				give("box", o.q)
				continue
			end
			if not o.rest then
				o.v -= V(0, o.g * dt, 0)
				local to = o.pos + o.v * dt
				if o.v.Y < 0 and to.Y <= o.floor then
					local g = kit.ground(to + V(0, 1, 0), 40)
					if g and g.Y < o.floor - 1 then
						o.floor = g.Y
					elseif o.v.Y < -14 then
						to = V(to.X, o.floor, to.Z)
						o.v = V(o.v.X * 0.5, -o.v.Y * 0.32, o.v.Z * 0.5)
						o.spin *= 0.5
					else
						to = V(to.X, o.floor, to.Z)
						o.rest = true
						o.drop = Drop.add({ pos = to, life = o.life - o.t, move = function(dy)
							o.pos += V(0, dy, 0)
						end })
					end
				end
				o.pos = to
				local w = o.spin * dt
				o.rot *= ANG(w.X, w.Y, w.Z)
			end
			o.q.Size = o.size * (1 - ss(o.life - 0.45, o.life, o.t))
			o.q.CFrame = CF(o.pos + V(0, o.size.Y * 0.3, 0)) * o.rot
			-- в катсцене камера стоит низко и близко: камни между ней и героем прячем раньше
			o.q.Transparency = close(o.pos, (Fx.Scene and Fx.Scene.active and 6 or 4) + o.size.X * 2.4) and 1 or 0
		end
	end
	-- веер камней из точки
	local function burstRocks(g, n, speed, size, o)
		o = o or {}
		local color, mat = o.color, o.mat
		if not color then
			color, mat = kit.stuff(g)
		end
		for _ = 1, many(n) do
			local a, out = rng:NextNumber(0, TAU), speed * rng:NextNumber(0.25, 1)
			local d = V(math.cos(a), 0, math.sin(a))
			fling(g + d * rng:NextNumber(0, o.r or 1) + V(0, 0.6, 0), d * out + V(0, speed * rng:NextNumber(0.6, 1.3) * (o.up or 1), 0), size * rng:NextNumber(0.5, 1.4), color:Lerp(rng:NextNumber() < 0.5 and WHITE or NIGHT, rng:NextNumber(0, 0.18)), mat, { floor = g.Y, life = o.life })
		end
	end

	---------------------------------------------------------------------------
	-- КИРПИЧИКИ ЭФФЕКТОВ
	-- кольцо по земле. o: h (высота), w (толщина), delay, n, tr
	local function ring(g, r0, r1, life, color, o)
		o = o or {}
		-- телефон: второе, мягкое кольцо следом за первым не рисуем
		if LOW and o.tr and (o.delay or 0) > 0 then
			return
		end
		local n = LOW and 11 or (o.n or 14) * 2
		local delay, h, w = o.delay or 0, o.h or 0.5, o.w or 1
		local list = {}
		for i = 1, n do
			list[i] = take("box", color, 1)
		end
		acting(life + delay, "box", list, function(t)
			if t < delay then
				return
			end
			local k = (t - delay) / life
			local r = r0 + (r1 - r0) * out3(k)
			local tr = math.max(o.tr or 0, ss(0.3, 1, k))
			local size = V(math.max(0.06, w * (1 - 0.75 * k)), math.max(0.05, h * (1 - k * k)), r * TAU / n * 1.08)
			for i, q in list do
				q.Size, q.Transparency = size, tr
				q.CFrame = CF(g) * ANG(0, -i / n * TAU, 0) * CF(r, size.Y * 0.4 + 0.05, 0) * ANG(0, 0, -0.35)
				if close(q.CFrame.Position, 4 + size.Y + size.Z * 0.5) then
					q.Transparency = 1
				end
			end
		end)
	end
	-- купол: воздух вокруг дрожит. mat ForceField: видны только края, поэтому не слепит
	local function dome(pos, r0, r1, life, color, o)
		o = o or {}
		local delay = o.delay or 0
		local q = take("ball", color, 1, o.mat or FIELD)
		acting(life + delay, "ball", { q }, function(t)
			if t < delay then
				return
			end
			local k = (t - delay) / life
			q.Size, q.CFrame = Vector3.one * 2 * math.max(0.05, r0 + (r1 - r0) * out3(k)), CF(pos)
			q.Transparency = math.max(o.tr or 0, k * k)
		end)
	end
	-- вспышка: мягкие яйца одно в другом
	local function flash(pos, r, life, tall)
		for i, l in { { WHITE, 0.55, 0 }, { ORCHID, 0.8, 0.3 }, { VIOLET, 1, 0.55 } } do
			local q = take("egg", l[1], 1)
			acting(life * (0.75 + i * 0.12), "egg", { q }, function(_, k)
				local s = r * l[2] * (0.4 + 1.5 * out3(k))
				q.Size, q.CFrame, q.Transparency = V(s, s * (tall or 0.8), s), CF(pos), l[3] + (1 - l[3]) * k
			end)
		end
	end
	-- столб света
	local function column(g, r, h, life, color)
		for i, l in { { WHITE, 0.35, 0.05 }, { color or VIOLET, 0.7, 0.35 }, { DEEP, 1, 0.65 } } do
			local q = take("egg", l[1], 1)
			acting(life, "egg", { q }, function(t, k)
				local w = r * l[2] * (1 + 0.1 * math.sin(t * 31 + i)) * math.sin(math.min(1, k * 1.2 + 0.12) * PI) ^ 0.7
				q.Size, q.CFrame = V(math.max(0.05, w), h * 2 * out3(k * 3), math.max(0.05, w)), CF(g)
				q.Transparency = l[3] + (1 - l[3]) * ss(0.45, 1, k)
			end)
		end
	end
	-- линии стягиваются в точку. at: функция или точка
	local function implode(at, r, life, n, color, accent)
		local list, dirs = {}, {}
		for i = 1, many(n) do
			list[i], dirs[i] = take("egg", i % 3 == 0 and (accent or ORCHID) or color or VIOLET, 1), { rng:NextUnitVector(), rng:NextNumber(0, 0.45), rng:NextNumber(0.7, 1.2) }
		end
		acting(life, "egg", list, function(_, k)
			local c = at
			if type(at) == "function" then
				c = at() -- nil: героя уже нет
			end
			if not c then
				return true
			end
			for i, q in list do
				local d = dirs[i]
				local f = math.clamp((k - d[2]) / (1 - d[2]), 0, 1)
				local far = r * d[3] * (1 - f * f)
				local len = math.max(0.1, r * 0.55 * f * (1 - f) * 2.4 + 0.15)
				-- закручивается к центру
				local dir = ANG(0, f * f * 1.6, 0):VectorToWorldSpace(d[1])
				q.Size, q.CFrame = V(0.13, len, 0.13), along(c + dir * far, dir)
				q.Transparency = (f <= 0 or close(q.CFrame.Position, 3 + len * 0.5)) and 1 or 0.9 - 0.9 * math.sin(math.min(1, f * 1.1) * PI)
			end
		end)
	end
	-- камешки вокруг героя висят в воздухе, пока держится сила, потом падают
	local function hover(g, r, life, n, h)
		local color, mat = kit.stuff(g)
		local list, info = {}, {}
		for i = 1, many(n) do
			local a, d = rng:NextNumber(0, TAU), r * math.sqrt(rng:NextNumber(0.08, 1))
			list[i] = take("box", color:Lerp(NIGHT, rng:NextNumber(0, 0.3)), 0, mat)
			info[i] = { V(math.cos(a) * d, 0, math.sin(a) * d), rng:NextNumber(0.25, 0.8), rng:NextNumber(0, 0.4), rng:NextNumber(0.4, 1) * h, i * 3.1 }
		end
		acting(life, "box", list, function(t, k)
			for i, q in list do
				local o = info[i]
				local up = ss(o[3] * 0.5, o[3] * 0.5 + 0.5, k) * (1 - ss(0.86, 1, k) ^ 2)
				q.Size = V(o[2], o[2] * 0.7, o[2] * 0.9)
				q.CFrame = CF(g + o[1] + V(0, o[4] * up + 0.12 * math.sin(t * 3 + o[5]) * up, 0)) * ANG(t * 1.3 * up + o[5], o[5], t * up)
			end
		end)
	end
	-- светящиеся трещины. Каждый кусок падает вместе со своим блоком
	local function cracks(pos, n, len, life, color)
		for i = 1, many(n) do
			local ang, at, L = i / many(n) * TAU + rng:NextNumber(-0.3, 0.3), pos, len * rng:NextNumber(0.6, 1)
			for k = 1, LOW and 2 or 3 do
				ang += rng:NextNumber(-0.55, 0.55)
				local l = L * (k == 1 and 0.42 or k == 2 and 0.34 or 0.24) * (LOW and 1.3 or 1)
				local to = at + V(math.cos(ang) * l, 0, math.sin(ang) * l)
				local y = ground((at + to) / 2).Y + 0.05
				local cf = CFrame.lookAt(V((at.X + to.X) / 2, y, (at.Z + to.Z) / 2), V(to.X, y, to.Z))
				local w = 0.26 * math.sqrt(len / 4) * (1.25 - k * 0.25)
				local dark, lit = take("box", NIGHT, 0, SLATE), take("box", color or VIOLET, 0)
				dark.CFrame, lit.CFrame = cf, cf
				local drop = Drop.part(dark, life, lit)
				act(life, function(t, f)
					local grow = math.clamp(t / (0.07 + 0.06 * k), 0.02, 1)
					dark.Size, lit.Size = V(w * 2.2, 0.1, l * 1.2 * grow), V(w * (1 - 0.6 * f), 0.16, l * 1.2 * grow)
					lit.Transparency, dark.Transparency = ss(0.35, 0.8, f), ss(0.75, 1, f)
				end, function()
					drop.dead = true
					give("box", dark)
					give("box", lit)
				end)
				at = to
			end
		end
	end
	local function dust(pos, n, size, life)
		kit.puff(pos, n, { texture = kit.PUFF, color = DUST, color2 = hex("5C4F78"), size = size, size2 = size * 2.6, tr = 0.55, life = life or 1.4, speed = size * 5, up = 3 })
	end
	local function sparks(pos, n, speed, size)
		kit.puff(pos, n, { color = LILAC, color2 = VIOLET, size = size or 0.35, life = 0.8, speed = speed or 18, up = 5 })
	end

	-- ПУЛЬСАЦИЯ ГРАВИТАЦИИ. Кольца разной толщины одно за другим, дрожащий купол, камни подпрыгивают там, где прошла волна,
	-- вверх срываются тонкие линии. k: сила
	local function pulse(g, r, k, o)
		o = o or {}
		local life = 0.5 + r * 0.012
		ring(g, r * 0.08, r, life, VIOLET, { h = 1.2 * k, w = 1.0 * k, tr = 0.1 })
		ring(g, r * 0.05, r * 0.86, life, LILAC, { h = 0.6 * k, w = 0.6 * k, delay = 0.06 })
		ring(g, r * 0.05, r * 0.7, life * 1.1, DEEP, { h = 0.9 * k, w = 2.4 * k, delay = 0.13, tr = 0.2 })
		ring(g, r * 0.08, r * 1.03, life, WHITE, { h = 0.35 * k, w = 0.22 * k, n = 12 })
		dome(g, r * 0.1, r * 0.92, life, VIOLET)
		dome(g, r * 0.05, r * 0.6, life * 0.8, LILAC, { delay = 0.08, tr = 0.3 })
		if not LOW then
			dome(g, r * 0.1, r * 0.75, life * 0.7, WHITE, { mat = GLASS, tr = 0.82 })
		end
		if not o.light then
			local color, mat = kit.stuff(g)
			local list, info = {}, {}
			for i = 1, many(o.stones or 16) do
				local a, f = rng:NextNumber(0, TAU), math.sqrt(rng:NextNumber(0.05, 0.9))
				list[i] = take("box", color:Lerp(rng:NextNumber() < 0.5 and WHITE or NIGHT, 0.15), 1, mat)
				local at = ground(g + V(math.cos(a) * f * r, 0, math.sin(a) * f * r))
				info[i] = { at, f * 0.3, rng:NextNumber(0.5, 1.5) * math.sqrt(k), (2.2 - f) * 1.9 * k * rng:NextNumber(0.6, 1.2), rng:NextUnitVector() * 5 }
			end
			acting(1.05, "box", list, function(t)
				for i, q in list do
					local d = info[i]
					local u = (t - d[2]) / 0.68
					if u > 0 and u < 1 then
						q.Transparency, q.Size = 0, V(d[3], d[3] * 0.75, d[3] * 0.9) * math.min(1, (1 - u) * 6)
						q.CFrame = CF(d[1] + V(0, d[4] * 4 * u * (1 - u), 0)) * ANG(d[5].X * u, d[5].Y * u, d[5].Z * u)
						if close(q.CFrame.Position, 5) then
							q.Transparency = 1
						end
					else
						q.Transparency = 1
					end
				end
			end)
			-- тонкие линии вверх
			local lines, at = {}, {}
			for i = 1, many(12) do
				local a, d = rng:NextNumber(0, TAU), r * rng:NextNumber(0.1, 0.55)
				lines[i], at[i] = take("egg", i % 3 == 0 and ORCHID or VIOLET, 1), { g + V(math.cos(a) * d, 0, math.sin(a) * d), rng:NextNumber(0, 0.25), rng:NextNumber(3, 7) * k }
			end
			acting(0.75, "egg", lines, function(t)
				for i, q in lines do
					local u = math.clamp((t - at[i][2]) / 0.5, 0, 1)
					q.Size = V(0.12, math.max(0.1, at[i][3] * math.sin(u * PI)), 0.12)
					q.CFrame = CF(at[i][1] + V(0, at[i][3] * (0.3 + 1.1 * u), 0))
					q.Transparency = u <= 0 and 1 or 0.15 + 0.85 * u * u
				end
			end)
			dust(g + V(0, 0.8, 0), 6 * k, 1.3 * k)
			sparks(g + V(0, 1, 0), 14 * k, 22 * k)
		end
		kit.light(g + V(0, 3, 0), VIOLET, math.min(60, 12 + r * 1.6), 4 * k, 0.5)
	end
	-- ТЯЖЕСТЬ: чёрная линза падает и вдавливает землю, белая кромка схлопывается под ней, вниз хлещут тёмные струи
	local function crush(g, r, life)
		local lens, rim, glow = take("egg", NIGHT, 1, Enum.Material.SmoothPlastic), take("egg", WHITE, 1), take("egg", VIOLET, 1)
		acting(life, "egg", { lens, rim, glow }, function(_, k)
			local fall = math.min(1, k / 0.35)
			local y = 6 * (1 - fall * fall) + 0.25
			local w = r * 2 * (0.7 + 0.3 * fall)
			local h = 1.6 * (1 - fall) + 0.35
			local gone = ss(0.5, 1, k)
			lens.Size, lens.CFrame, lens.Transparency = V(w, h, w), CF(g + V(0, y, 0)), 0.15 + 0.85 * gone
			rim.Size, rim.CFrame, rim.Transparency = V(w * 1.05, h * 0.3, w * 1.05), CF(g + V(0, y, 0)), 0.1 + 0.9 * gone
			glow.Size, glow.CFrame, glow.Transparency = V(w * 1.2, h * 0.7, w * 1.2), CF(g + V(0, y, 0)), 0.55 + 0.45 * gone
		end)
		local list, at = {}, {}
		for i = 1, many(16) do
			local a, d = rng:NextNumber(0, TAU), r * math.sqrt(rng:NextNumber(0.02, 0.9))
			list[i] = take("egg", i % 3 == 0 and WHITE or i % 3 == 1 and GRAPE or NIGHT, 1, i % 3 == 2 and Enum.Material.SmoothPlastic or NEON)
			at[i] = { g + V(math.cos(a) * d, 0, math.sin(a) * d), rng:NextNumber(0, 0.4), rng:NextNumber(4, 9) }
		end
		acting(life * 0.8, "egg", list, function(_, k)
			for i, q in list do
				local o = at[i]
				local u = math.clamp((k - o[2]) / (1 - o[2]) * 1.4, 0, 1)
				q.Size = V(0.16, o[3] * math.sin(u * PI) + 0.05, 0.16)
				q.CFrame = CF(o[1] + V(0, 9 * (1 - u * u), 0))
				q.Transparency = (u <= 0 or u >= 1 or close(q.CFrame.Position, 4)) and 1 or 0.15
			end
		end)
	end
	-- экран: тряска всем рядом, остальное только своему
	local function feel(pos, shake, stop, focus)
		Fx.addShake(shake, pos)
		Fx.addGlow(shake * 0.55, pos)
		if focus then
			if stop > 0 then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			end
			Cine.impact(math.min(1, shake * 0.8))
			Cine.punch(5 * shake)
		end
	end

	-- ЧЁРНЫЙ ШАР: камни вдавлены в чёрное ядро, вокруг тонкое раскалённое кольцо и линза воздуха. at(t): место и размер, nil = конец
	local function boulder(at, o)
		o = o or {}
		local color, mat = o.color or hex("A08A66"), o.mat or SLATE
		local rocks, veins, info = {}, {}, {}
		for i = 1, LOW and 5 or 18 do
			rocks[i] = take("box", color:Lerp(NIGHT, rng:NextNumber(0.55, 0.9)), 0, i % 4 == 0 and ROCK or mat)
			info[i] = { rng:NextUnitVector(), rng:NextNumber(0.3, 0.5), rng:NextNumber(0, 6) }
		end
		for i = 1, LOW and 2 or 7 do
			veins[i] = take("egg", i % 2 == 0 and LILAC or VIOLET)
		end
		local core = take("egg", NIGHT, 0, Enum.Material.SmoothPlastic)
		-- кольца: белое тонкое, фиолетовое шире. bend: стеклянный шар, через него мир чуть кривится
		local discs = { take("egg", WHITE), take("egg", VIOLET), take("egg", WHITE) }
		local bend, halo = take("ball", LILAC, 0.8, GLASS), take("ball", VIOLET, 0, FIELD)
		local spin = CF()
		act(12, function(t, _, dt)
			local pos, s = at(t)
			if not pos then
				return true
			end
			s = math.max(0.05, s)
			spin = ANG(dt * 2.2, dt * 3.1, 0) * spin
			core.Size, core.CFrame = Vector3.one * s * (0.94 + 0.04 * math.sin(t * 17)), CF(pos)
			for i, q in discs do
				local wide = s * (i == 2 and 1.95 or 1.62) * (1 + 0.04 * math.sin(t * 23 + i))
				q.Size = V(wide, s * (i == 2 and 0.1 or 0.05), wide)
				q.CFrame = CF(pos) * (i == 3 and ANG(1.25, t * 3, 0) or ANG(0.35, 0, 0.3 + 0.1 * math.sin(t * 2)) * ANG(0, t * 6, 0))
				q.Transparency = i == 2 and 0.45 or 0.05
			end
			bend.Size, bend.CFrame = Vector3.one * s * (2.1 + 0.08 * math.sin(t * 9)), CF(pos)
			halo.Size, halo.CFrame = Vector3.one * s * 1.7, CF(pos)
			for i, q in rocks do
				local d = info[i]
				q.Size = V(1, 0.8, 0.9) * s * d[2]
				q.CFrame = CF(pos) * spin * CF(d[1] * s * 0.34) * ANG(d[3], d[3] * 1.7, 0)
			end
			for i, q in veins do
				local d = info[i * 2][1]
				q.Size = V(0.12, 0.7, 0.12) * s
				q.CFrame = CF(pos) * spin * CF(d * s * 0.5) * ANG(i, i * 2, 0)
			end
			Fx.keepGlow(0.2, pos)
		end, function()
			give("egg", core)
			give("ball", bend)
			give("ball", halo)
			for _, q in discs do
				give("egg", q)
			end
			for _, q in rocks do
				give("box", q)
			end
			for _, q in veins do
				give("egg", q)
			end
		end)
	end
	-- вздыбленные плиты по краю воронки: торчат наружу, падают вместе с землёй
	local function crown(g, r, n, h, life)
		local color, mat = kit.stuff(g)
		for i = 1, many(n) do
			local a = i / many(n) * TAU + rng:NextNumber(-0.15, 0.15)
			local d = V(math.cos(a), 0, math.sin(a))
			local at = ground(g + d * r * rng:NextNumber(0.85, 1.1))
			local q = take("box", color:Lerp(NIGHT, rng:NextNumber(0, 0.35)), 0, mat)
			local size = V(rng:NextNumber(0.8, 1.6), 1, rng:NextNumber(0.5, 0.9)) * (0.6 + h * 0.22)
			local tall, lean = h * rng:NextNumber(0.6, 1.2), rng:NextNumber(0.35, 0.8)
			local o = { pos = at }
			o.drop = Drop.add({ pos = at, move = function(dy)
				o.pos += V(0, dy, 0)
			end })
			act(life, function(t, k)
				local up = back(t / 0.2) * (1 - ss(0.82, 1, k))
				q.Size = V(size.X, math.max(0.05, tall * 1.5 * up), size.Z)
				q.CFrame = CFrame.lookAt(o.pos, o.pos + d) * ANG(-lean, 0, 0) * CF(0, tall * 0.35 * up, 0)
				q.Transparency = close(o.pos, 3 + tall) and 1 or 0
			end, function()
				o.drop.dead = true
				give("box", q)
			end)
		end
	end
	local function boom(g, r, k)
		flash(g + V(0, 0.8, 0), r * 0.9, 0.4)
		pulse(g, r * 1.9, k, { stones = 18 })
		column(g, r * 0.45, r * 1.9, 0.6)
		burstRocks(g, 20 * k, 30 * math.sqrt(k), 1.5 * math.sqrt(k), { r = r * 0.4 })
		cracks(g, 9, r * 1.4, 2.6)
		crown(g, r * 0.75, 11, 2.6 * k, 2.2)
		dust(g + V(0, 1.4, 0), 8 * k, 2.2 * k, 1.8)
	end

	---------------------------------------------------------------------------
	-- КОПЬЁ: чёрное каменное тело, раскалённое белое остриё и кромка, фиолетовая оболочка. cf: остриё смотрит вниз по -Y
	local function newNeedle()
		return { take("egg", WHITE, 1), take("egg", NIGHT, 1, SLATE), take("egg", VIOLET, 1) }
	end
	local function setNeedle(p, tip, dir, len, w, tr)
		local cf = along(tip - dir * len * 0.5, dir)
		p[1].Size, p[1].CFrame, p[1].Transparency = V(w * 0.62, len * 1.04, w * 0.62), cf, tr
		p[2].Size, p[2].CFrame, p[2].Transparency = V(w * 1.15, len * 0.84, w * 0.75), along(tip - dir * len * 0.58, dir), tr
		p[3].Size, p[3].CFrame, p[3].Transparency = V(w * 1.7, len * 1.02, w * 1.7), cf, 0.72 + 0.28 * tr
	end

	-- меч-стрелка: ромбовидный клинок, половина фиолетовая, половина орхидея, гарда-кольцо с крошечной луной
	local function needleBlade(rig, from, till)
		local list, made = {}, {}
		local function add(size, cf, color, mat, wedge)
			local q = part(size, HIDE, color, 1, nil, mat, wedge and "WedgePart" or nil)
			table.insert(made, q)
			table.insert(list, { q = q, size = size, cf = cf })
		end
		local metal = Enum.Material.Metal
		add(V(0.2, 0.2, 1.1), CF(0, 0, 0.35), hex("3B2466"), Enum.Material.Fabric)
		add(V(0.28, 0.28, 0.2), CF(0, 0, 0.95), STEEL, metal)
		for i = 0, 11 do
			local a = i / 12 * TAU
			add(V(0.32, 0.12, 0.14), CF(0, 0, -0.25) * ANG(0, 0, a) * CF(0, 0.55, 0), i % 2 == 0 and STEEL or hex("C7B5EE"), metal)
		end
		-- клинок: к середине шире, к концам острый
		for side = -1, 1, 2 do
			local c = side < 0 and VIOLET or ORCHID
			for seg = 0, 5 do
				local w = ({ 0.16, 0.3, 0.36, 0.3, 0.2, 0.1 })[seg + 1]
				add(V(w, 0.09, 0.96), CF(side * w * 0.5, 0, -0.75 - seg * 0.9), c, NEON)
			end
		end
		add(V(0.07, 0.13, 5.6), CF(0, 0, -3.0), WHITE, NEON)
		local moon = take("egg", LILAC)
		local a0
		act(till, function(t)
			if not alive(rig) then
				return true
			end
			local s = rig.scale * 1.12
			-- вырастает из ладони от гарды к острию, в конце так же уходит
			local g = ss(from, from + 0.3, t) * (1 - ss(till - 0.22, till, t))
			-- продолжает руку, чуть загнут вперёд
			local base = rig.frames.armR * CF(0, -1.62 * rig.scale, 0) * ANG(-1.35, 0, 0)
			for _, e in list do
				local z = e.cf.Position.Z
				local show = z > -0.4 and math.min(1, g * 4) or math.clamp((g * 6.4 + z) / 0.9, 0, 1)
				e.q.Transparency = show > 0.02 and 0 or 1
				e.q.Size = V(e.size.X, e.size.Y, math.max(0.02, e.size.Z * (z < -2.9 and g or show))) * s
				e.q.CFrame = base * CF(e.cf.Position * s) * e.cf.Rotation
			end
			local a = t * 7
			moon.Transparency = g > 0.05 and 0 or 1
			moon.Size, moon.CFrame = Vector3.one * 0.26 * s, base * CF(math.cos(a) * 0.62 * s, math.sin(a) * 0.62 * s, -0.25 * s)
			if g > 0.9 and not a0 then
				a0 = kit.trail(made[#made], V(0, 0, 2.6 * s), V(0, 0, -2.8 * s), LILAC, VIOLET, 0.28, 0.15)
			end
			Fx.keepGlow(0.3 * g, base.Position)
		end, function()
			give("egg", moon)
			for _, q in made do
				q:Destroy()
			end
		end)
	end

	-- дуга разреза: тонкий светлый полумесяц, который раскрывается и тает
	local function slash(cf, r, a0, a1, life, thick, color)
		local n = LOW and 7 or 26
		local list = {}
		for i = 1, n * 2 do
			list[i] = take("box", i <= n and WHITE or color or VIOLET, 1)
		end
		acting(life, "box", list, function(t, k)
			local open = out3(t / (life * 0.3))
			for i, q in list do
				local f = ((i - 1) % n + 0.5) / n
				local a = a0 + (a1 - a0) * f
				local w = thick * math.sin(f * PI) ^ 0.7 * (1 - k * 0.8) * (i <= n and 0.4 or 1)
				q.Size = V(math.max(0.03, w), math.abs(a1 - a0) * (r + w * 0.6) / n * 1.03, math.max(0.03, w * 0.3))
				q.CFrame = cf * ANG(0, 0, a) * CF(r + (i <= n and 0 or w * 0.2), 0, 0)
				q.Transparency = f > open and 1 or math.max(i <= n and 0 or 0.35, ss(0.4, 1, k))
			end
		end)
	end

	---------------------------------------------------------------------------
	-- ЛУНА: светлый камень с тёмными морями и кратерами, фиолетовые трещины, впереди раскалённая корона, сзади хвост
	-- from -> to за life секунд, R радиус. meteor: в мире это чёрная горящая глыба, в катсцене остаётся луна
	local function moonDrop(from, to, R, life, heroId, silent, meteor)
		R *= meteor and 1.15 or 1
		local ball = take("ball", meteor and hex("1C1028") or MOON, 0, meteor and ROCK or SLATE)
		local lumps = {}
		if meteor then
			for i = 1, LOW and 4 or 12 do
				lumps[i] = { take("box", i % 3 == 0 and hex("33204A") or hex("150A20"), 0, ROCK), rng:NextUnitVector(), rng:NextNumber(0.7, 1.1), rng:NextNumber(0, 6) }
			end
		end
		local spots, info = {}, {}
		for i = 1, LOW and 6 or 22 do
			local d = rng:NextUnitVector()
			local seam = i % 3 == 0
			seam = seam or meteor ~= nil and meteor
			spots[i] = take("egg", seam and (meteor and i % 3 == 1 and WHITE or meteor and i % 3 == 2 and ORCHID or VIOLET) or i % 3 == 1 and MARE or hex("B6A3DA"), 0, seam and NEON or SLATE)
			info[i] = { d, seam, rng:NextNumber(0.2, 0.5) }
		end
		local shell, tails = {}, {}
		for i, l in { { WHITE, 1.02, 0.55 }, { ORCHID, 1.16, 0.6 }, { VIOLET, 1.34, 0.78 } } do
			shell[i] = { take("egg", l[1], 1), l[2], l[3] }
		end
		for i = 1, LOW and 5 or 20 do
			tails[i] = { take("egg", i % 4 == 0 and WHITE or i % 2 == 0 and ORCHID or VIOLET, 1), rng:NextNumber(0, TAU), rng:NextNumber(0.3, 1.05), rng:NextNumber(0.5, 1), i * 2.3 }
		end
		local holder = part(V(R, R, R), CF(from), WHITE, 1)
		local lamp = Instance.new("PointLight")
		lamp.Color, lamp.Range, lamp.Brightness, lamp.Shadows = LILAC, 60, 4, false
		lamp.Parent = holder
		kit.emitter(holder, { texture = kit.PUFF, color = hex("C9A8F2"), color2 = hex("33244F"), size = R * 0.7, size2 = R * 1.5, tr = 0.6, life = 1.3, speed = 6, rate = 22 })
		kit.emitter(holder, { color = LILAC, color2 = VIOLET, size = R * 0.16, size2 = 0, life = 1.1, speed = R * 1.6, rate = 46 })
		local loop = not silent and Fx.heroLoop(heroId, "f4", to) or {}
		local dir = (to - from).Unit
		act(life, function(t, k)
			-- сначала медленно выплывает, потом разгоняется
			local f = 0.32 * k + 0.68 * k ^ 3
			local pos = from:Lerp(to, f)
			local spin = ANG(t * 0.5, t * 0.8, 0)
			ball.Size, ball.CFrame = Vector3.one * R * 2, CF(pos) * spin
			for i, q in spots do
				local d, seam, w = info[i][1], info[i][2], info[i][3]
				q.Size = seam and V(R * 0.1, R * w * 2.6, R * 0.12) or V(R * w * 1.5, R * 0.14, R * w * 1.3)
				local at = CF(pos) * spin * CF(d * R * 0.96)
				q.CFrame = seam and at * ANG(i, i * 1.7, 0) or CF(at.Position) * (along(Vector3.zero, spin:VectorToWorldSpace(d))).Rotation
			end
			for i, e in lumps do
				e[1].Size = V(1, 0.8, 0.9) * R * e[3]
				e[1].CFrame = CF(pos) * spin * CF(e[2] * R * 0.62) * ANG(e[4], e[4] * 2, 0)
			end
			local hot = meteor and ss(0, 0.3, k) or ss(0.25, 0.8, k)
			for i, e in shell do
				local s = R * 2 * e[2] * (1 + 0.03 * math.sin(t * 40 + i * 2))
				e[1].Size = V(s, s * (0.9 + 0.12 * i), s)
				e[1].CFrame = along(pos + dir * R * (0.2 + 0.06 * i), dir)
				e[1].Transparency = 1 - (1 - e[3]) * hot
			end
			for _, e in tails do
				local wob = n1(e[5], t * 5)
				local len = R * (2 + (meteor and 7 or 5) * e[4]) * hot * (1 + 0.25 * wob)
				local side = CFrame.lookAt(Vector3.zero, dir, math.abs(dir.Y) > 0.95 and Vector3.xAxis or UP)
				local off = side * V(math.cos(e[2]) * R * e[3], math.sin(e[2]) * R * e[3], 0)
				local q = e[1]
				q.Size = V(R * 0.42 * (1.2 - e[3] * 0.6), math.max(0.1, len), R * 0.42 * (1.2 - e[3] * 0.6))
				q.CFrame = along(pos + off - dir * (len * 0.42 + R * 0.1), dir)
				q.Transparency = 1 - (0.62 + 0.2 * wob) * hot
			end
			holder.CFrame = CF(pos)
			Fx.keepGlow(0.5 * hot, pos)
			-- земля дрожит всё сильнее
			Fx.addShake(0.12 + 0.4 * k * k, to)
		end, function()
			give("ball", ball)
			for _, q in spots do
				give("egg", q)
			end
			for _, e in lumps do
				give("box", e[1])
			end
			for _, e in shell do
				give("egg", e[1])
			end
			for _, e in tails do
				give("egg", e[1])
			end
			Fx.fadeLoop(loop, 0.25)
			lamp.Brightness = 0
			for _, e in holder:GetChildren() do
				if e:IsA("ParticleEmitter") then
					e.Enabled = false
				end
			end
			task.delay(1.4, holder.Destroy, holder)
		end)
	end
	-- удар луны. r: радиус воронки, k: сила
	local function moonHit(g, r, k, meteor)
		flash(g + V(0, r * 0.2, 0), r * 1.5, 0.75, 0.9)
		column(g, r * 0.62, r * 4.2, 1.5, LILAC)
		column(g, r * 0.3, r * 5.5, 1.1, VIOLET)
		pulse(g, r * 2.2, 1.7 * k, { stones = 30 })
		for i = 0, 3 do
			ring(g, r * 0.3, r * (2 + i * 0.7), 0.95 + i * 0.15, i % 2 == 0 and LILAC or VIOLET, { h = 2.6 * k, w = 2.2 * k, delay = 0.09 * i, n = 20 })
		end
		dome(g, r * 0.3, r * 2.6, 0.95, LILAC)
		dome(g, r * 0.2, r * 2, 1.2, VIOLET, { delay = 0.12 })
		cracks(g, 18, r * 1.7, 5)
		crown(g, r * 0.8, 20, r * 0.42, 4.4)
		burstRocks(g, 46, 46 * math.sqrt(k), 2.3 * k, { r = r * 0.6, life = 2.6, up = 1.1 })
		burstRocks(g, 26, 38 * math.sqrt(k), 1.9 * k, { r = r * 0.5, life = 3, color = meteor and hex("241634") or MOON, mat = SLATE, up = 1.3 })
		-- стена пыли катится во все стороны и поднимается
		local list, info = {}, {}
		for i = 1, LOW and 7 or 28 do
			local a = i / (LOW and 7 or 28) * TAU + rng:NextNumber(-0.1, 0.1)
			list[i], info[i] = take("egg", (i % 2 == 0 and DUST or hex("6A5C88")):Lerp(LILAC, rng:NextNumber(0, 0.25)), 1, Enum.Material.SmoothPlastic), { a, rng:NextNumber(0.8, 1.25), i * 1.7 }
		end
		acting(2.2, "egg", list, function(t, f)
			for i, q in list do
				local d = info[i]
				local far = r * (0.5 + 1.9 * out3(f)) * d[2]
				local s = r * (0.35 + 0.65 * out3(f * 1.3)) * d[2]
				q.Size = V(s * 1.2, s * (0.9 + 0.2 * n1(d[3], t)), s * 1.2)
				q.CFrame = CF(g + V(math.cos(d[1]) * far, s * 0.18 + r * 0.22 * f, math.sin(d[1]) * far)) * ANG(0, d[1] + t * 0.4, 0)
				q.Transparency = math.max(1 - ss(0.02, 0.1, f), 0.35 + 0.65 * ss(0.3, 1, f))
			end
		end)
		-- осколки луны остаются в воронке и гаснут
		for i = 1, many(12) do
			local a, d = i * 2.4, r * 0.55 * math.sqrt(i / 12)
			local at = ground(g + V(math.cos(a) * d, 0, math.sin(a) * d))
			local q, lit = take("box", meteor and hex("1C1028") or MOON, 0, meteor and ROCK or SLATE), take("box", meteor and i % 2 == 0 and WHITE or VIOLET)
			local s = r * rng:NextNumber(0.1, 0.22)
			local cf = CF(at + V(0, s * 0.3, 0)) * ANG(rng:NextNumber(-0.7, 0.7), a, rng:NextNumber(-0.7, 0.7))
			q.CFrame, lit.CFrame = cf, cf
			local drop = Drop.part(q, 4.2, lit)
			act(4.2, function(t, f)
				local grow = back((t - 0.12) / 0.25) * (1 - ss(0.85, 1, f))
				q.Size, lit.Size = V(s, s * 1.5, s * 0.8) * math.max(0.02, grow), V(s * 1.04, s * 0.12, s * 0.84) * math.max(0.02, grow)
				lit.Transparency = ss(0.5, 0.9, f)
			end, function()
				drop.dead = true
				give("box", q)
				give("box", lit)
			end)
		end
		sparks(g + V(0, 3, 0), 70, 60, 0.7)
		dust(g + V(0, 3, 0), 26, 5 * k, 2.8)
		kit.light(g + V(0, 8, 0), LILAC, 60, 10, 1.2)
		-- камни сыплются ещё пару секунд
		for j = 1, LOW and 3 or 9 do
			task.delay(0.3 + 0.17 * j, function()
				local a, d = rng:NextNumber(0, TAU), r * rng:NextNumber(0.3, 1.6)
				fling(g + V(math.cos(a) * d, r * 1.8, math.sin(a) * d), V(0, -10, 0), rng:NextNumber(0.8, 2) * k, j % 2 == 0 and MOON or DUST, SLATE, { floor = g.Y, life = 1.8 })
			end)
		end
	end

	---------------------------------------------------------------------------
	-- СКАЛА, на которой летает герой: вырванный из земли пласт. Сверху грунт, снизу клинья и корни, по разлому белая раскалённая кромка, руны по кругу
	local rides = {}
	local function buildRock()
		local list = {}
		local grey, dark, light = hex("5E5672"), hex("2C2440"), hex("7D7494")
		local function add(size, cf, color, mat, o)
			o = o or {}
			local q = part(size, HIDE, color, o.tr or 0, o.shape, mat or SLATE, o.wedge and "WedgePart" or nil)
			if o.egg then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Parent = q
			end
			table.insert(list, { q = q, cf = cf, size = size, neon = mat == NEON, bob = o.bob })
			return q
		end
		local w = Enum.PartType.Cylinder
		-- верхняя плита: многоугольник из повёрнутых брусков, каждый чуть другой
		for i = 0, 2 do
			add(V(6.6 - i * 0.4, 1.0, 4.6), CF(0, -0.55 - i * 0.03, 0) * ANG(0, i * PI / 3 + 0.2, 0), i == 1 and light or grey, i == 2 and ROCK or SLATE)
		end
		for i = 0, 2 do
			add(V(5.2 - i * 0.3, 1.2, 3.7), CF(0.1, -1.5, 0.1) * ANG(0.05, i * PI / 3 + 0.5, 0.04), i == 1 and dark or grey, SLATE)
		end
		-- низ сужается глыбами
		for i, o in { { 0.2, -2.6, 0.1, 3.4 }, { -0.5, -3.6, 0.3, 2.3 }, { 0.3, -4.5, -0.1, 1.4 } } do
			add(V(o[4], 1.5, o[4] * 0.85), CF(o[1], o[2], o[3]) * ANG(0.12 * i, i * 0.9, 0.1 * i), i == 2 and grey or dark, ROCK)
		end
		-- сталактиты: клинья остриём вниз
		for i = 1, LOW and 3 or 11 do
			local a, d = i * 2.4, 1.1 + 1.7 * ((i * 0.37) % 1)
			local h = 1.5 + 1.8 * ((i * 0.61) % 1)
			add(V(0.8, h, 0.75), CF(math.cos(a) * d, -2 - h * 0.45, math.sin(a) * d) * ANG(PI, a, 0.1), i % 2 == 0 and dark or grey, SLATE, { wedge = true })
		end
		-- камни и кромка сверху
		for i = 1, LOW and 3 or 10 do
			local a = i / (LOW and 3 or 10) * TAU + 0.2
			local s = 0.6 + 0.5 * ((i * 0.43) % 1)
			add(V(s, s * 0.7, s * 0.9), CF(math.cos(a) * 3.0, -0.02, math.sin(a) * 3.0) * ANG(0.2, a, 0.25), i % 3 == 0 and light or grey, ROCK)
		end
		-- вырванный пласт: сверху трава и земля с того места, по краю рваные корни
		for i, o in { { -1.5, 1.2, 1.9 }, { 1.7, 0.9, 1.5 }, { 0.4, -1.9, 1.6 } } do
			add(V(o[3], 0.16, o[3] * 0.75), CF(o[1], 0.0, o[2]) * ANG(0, i, 0), i == 2 and hex("6A5A48") or hex("4E4238"), Enum.Material.Ground, { egg = true })
		end
		for i = 1, LOW and 2 or 7 do
			local a = i * 1.9
			add(V(0.13, 1.3 + 0.35 * (i % 3), 0.13), CF(math.cos(a) * 2.8, -1.5, math.sin(a) * 2.8) * ANG(0.25 * (i % 2 * 2 - 1), -a, 0.3), hex("3A2A20"), Enum.Material.Wood)
		end
		-- раскалённая кромка разлома
		for i = 1, LOW and 4 or 12 do
			local a = i / (LOW and 4 or 12) * TAU
			add(V(0.1, 0.12, 1.35), CF(math.cos(a) * 3.12, -0.95 + 0.14 * (i % 2), math.sin(a) * 3.12) * ANG(0, -a, 0) * ANG(0.12 * (i % 2 * 2 - 1), 0, 0), WHITE, NEON)
		end
		-- фиолетовые жилы: ломаные по бокам, ярче к низу
		for i = 1, LOW and 3 or 10 do
			local a = i / (LOW and 3 or 10) * TAU
			local r = 2.75 - 0.25 * (i % 3)
			add(V(0.12, 1.1, 0.12), CF(math.cos(a) * r, -1.0 - 0.7 * (i % 2), math.sin(a) * r) * ANG(0.3 * (i % 2 * 2 - 1), -a, 0.35), VIOLET, NEON)
		end
		add(V(1.0, 1.3, 1.0), CF(0.1, -5.1, 0), VIOLET, NEON, { egg = true })
		-- кольцо рун под плитой: крутится отдельно
		local runes = {}
		for i = 0, LOW and 4 or 15 do
			local a = i / (LOW and 5 or 16) * TAU
			local q = part(i % 4 == 0 and V(0.2, 0.7, 0.2) or V(0.14, 0.14, 0.9), HIDE, i % 4 == 0 and LILAC or VIOLET, 0)
			table.insert(runes, { q = q, a = a })
		end
		-- камни-спутники
		local sats = {}
		for i = 1, LOW and 3 or 9 do
			local s = 0.35 + 0.5 * ((i * 0.57) % 1)
			sats[i] = { q = part(V(s, s * 0.8, s), HIDE, i % 2 == 0 and grey or dark, 0, nil, SLATE), a = i * 2.4, r = 4.1 + (i % 3) * 0.7, y = -1.8 + (i % 4) * 0.7, w = 0.5 + 0.12 * (i % 3) }
		end
		return list, runes, sats
	end
	local function dropRide(v)
		for _, e in v.rock do
			e.q:Destroy()
		end
		for _, e in v.runes do
			e.q:Destroy()
		end
		for _, e in v.sats do
			e.q:Destroy()
		end
		if v.lamp then
			v.lamp:Destroy()
		end
		Fx.fadeLoop(v.loop or {}, 0.3)
		if not v.rig.dead then
			v.rig.riding, v.rig.lift = false, nil
			v.rig:setHeat(0)
		end
	end
	local function newRide(rig, heroId, focus)
		for i = #rides, 1, -1 do
			if rides[i].rig == rig then
				dropRide(table.remove(rides, i))
			end
		end
		local v = { rig = rig, heroId = heroId, focus = focus, t = 0, h = 0, face = nil, ringAt = 0.4 }
		v.rock, v.runes, v.sats = buildRock()
		v.lamp = part(Vector3.one * 0.2, HIDE, VIOLET, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = VIOLET, 22, 2.4, false
		l.Parent = v.lamp
		kit.emitter(v.lamp, { color = VIOLET, color2 = LILAC, size = 0.3, size2 = 0, life = 1.2, speed = 3, rate = 12, up = -8 })
		v.loop = Fx.heroLoop(heroId, "r3", rig.feetAt or Vector3.zero)
		rig.riding = true
		rig:setHeat(0.7)
		table.insert(rides, v)
		return v
	end
	local function rideOf(rig)
		for _, v in rides do
			if v.rig == rig then
				return v
			end
		end
		return nil
	end
	-- на какой высоте сейчас держится герой: свой персонаж поднимает Main.client
	function Tide.height(rig)
		local v = rig and rideOf(rig)
		return v and v.h or 0
	end
	function Tide.riding(rig)
		local v = rig and rideOf(rig)
		return v ~= nil and v.fall == nil
	end
	-- скала пошла вниз: через S.RideFall удар. at: куда упадёт (босс), иначе прямо под собой
	function Tide.drop(rig, r)
		local v = rideOf(rig)
		if not v or v.fall then
			return
		end
		v.fall, v.h0, v.r = 0, v.h, r or v.r or 9
		rig:dance("skerrydrop", S.RideFall)
		Fx.heroSound(v.heroId, "k3", rig.feetAt)
		if v.focus then
			Cine.punch(6)
			Cine.hold(8, S.RideFall)
		end
	end
	-- скала пропала без удара: сменил героя, ушёл в данж или вышел из него
	local casts = {}
	function Tide.cancel(rig)
		-- отмена могла прийти ещё во время замаха: тогда скала не должна появиться потом
		for _, c in casts do
			if c.rig == rig then
				c.noRide = true
			end
		end
		for i = #rides, 1, -1 do
			if rides[i].rig == rig then
				dropRide(table.remove(rides, i))
			end
		end
	end
	local function stepRides(dt)
		for i = #rides, 1, -1 do
			local v = rides[i]
			local rig = v.rig
			v.t += dt
			-- 25 секунд: страховка, если сервер не ответил
			if not alive(rig) or not rig.feetAt or v.t > 25 then
				table.remove(rides, i)
				dropRide(v)
				continue
			end
			local feet = rig.feetAt
			if v.fall then
				v.fall += dt
				local u = math.clamp(v.fall / S.RideFall, 0, 1)
				v.h = v.h0 * (1 - u * u)
			else
				local g = kit.ground(feet + V(0, 1, 0), 40)
				local free = kit.room(feet + V(0, 6, 0), 8)
				local want = math.max(3, S.RideHigh - math.max(0, 6 - free))
				v.top = v.top and v.top + (want - v.top) * math.min(1, dt * 4) or want
				v.h = v.top * math.max(0, back((v.t - 0.05) / 0.85)) + 0.28 * math.sin(v.t * 1.9) * ss(0.8, 1.4, v.t)
				v.gy = g and g.Y or feet.Y - v.h
				-- тихие пульсации бьют в землю под скалой: видно, что её держит сила
				if v.t > v.ringAt then
					v.ringAt = v.t + 0.75
					local at = V(feet.X, v.gy, feet.Z)
					ring(at, 5.5, 1.2, 0.6, VIOLET, { h = 0.3, w = 0.5, n = 10, tr = 0.3 })
					ring(at + V(0, v.h * 0.45, 0), 3.2, 1, 0.55, LILAC, { h = 0.18, w = 0.3, n = 8, tr = 0.4, delay = 0.12 })
					if rng:NextNumber() < 0.6 then
						fling(feet + V(rng:NextNumber(-2, 2), -4, rng:NextNumber(-2, 2)), V(0, -4, 0), 0.4, hex("5E5672"), SLATE, { floor = v.gy, life = 1 })
					end
				end
			end
			-- у босса и в просмотре героя поднимает сам Rig, у живого игрока поднимается персонаж
			if not rig.human then
				rig.lift = v.h
				feet = V(feet.X, feet.Y - (v.lifted or 0) + v.h, feet.Z)
				v.lifted = v.h
			end
			if v.fall and v.fall >= S.RideFall then
				local g = ground(feet)
				table.remove(rides, i)
				dropRide(v)
				-- скала разлетается
				boom(g, v.r * 0.95, 1.55)
				crown(g, v.r * 0.5, 8, 3.4, 2.4)
				burstRocks(g, 18, 34, 2, { r = 2.5, color = hex("5E5672"), mat = SLATE, life = 2.3 })
				task.delay(0.14, pulse, g, v.r * 2.5, 1.2, { light = true })
				feel(g, 1.15, 0.08, v.focus)
				Fx.heroSound(v.heroId, "h3", g)
				continue
			end
			-- скала плывёт с запаздыванием: наклоняется против хода, поворачивается мягко
			local vel = v.last and dt > 0 and (feet - v.last) / dt or Vector3.zero
			v.last = feet
			v.vel = (v.vel or Vector3.zero):Lerp(V(vel.X, 0, vel.Z), math.min(1, dt * 5))
			local look = flatDir(rig.frames.root.LookVector)
			v.face = flatDir((v.face or look):Lerp(look, math.min(1, dt * 3)))
			local tilt = v.vel * 0.012
			local grow = back(v.t / 0.45)
			local cf = CFrame.lookAt(feet, feet + v.face)
			local lean = cf:VectorToObjectSpace(tilt)
			cf *= ANG(math.clamp(lean.Z, -0.22, 0.22) + 0.03 * math.sin(v.t * 1.3), 0, math.clamp(-lean.X, -0.22, 0.22) + 0.03 * math.sin(v.t * 1.7))
			local s = rig.scale * grow
			local beat = 0.5 + 0.5 * math.sin(v.t * 4)
			for _, e in v.rock do
				e.q.Size, e.q.CFrame = e.size * s, cf * CF(e.cf.Position * s) * e.cf.Rotation
				if e.neon then
					e.q.Color = GRAPE:Lerp(WHITE, 0.35 + 0.45 * beat)
				end
			end
			for j, e in v.runes do
				local a = e.a + v.t * 0.9
				e.q.CFrame = cf * CF(0, (-1.5 + 0.12 * math.sin(v.t * 2 + j)) * s, 0) * ANG(0, -a, 0) * CF(4.1 * s, 0, 0)
			end
			for _, e in v.sats do
				local a = e.a + v.t * e.w
				e.q.CFrame = cf * CF(math.cos(a) * e.r * s, (e.y + 0.3 * math.sin(v.t * 1.6 + e.a)) * s, math.sin(a) * e.r * s) * ANG(v.t, a, v.t * 0.6)
			end
			v.lamp.CFrame = cf * CF(0, -5.4 * s, 0)
			Fx.keepGlow(0.18, feet)
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Tide.swing(rig, kind, shapes, wind, heroId, focus, lite)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local k = math.clamp(rig.scale, 1, 2.2)
		local feet = ground(stand.Position + V(0, 1, 0))
		local dir = flatDir((kind == "skerry" and stand.LookVector) or s.d or s.a - stand.Position)
		casts[shapes] = { rig = rig, t0 = os.clock(), dir = dir, feet = feet }
		rig.aim, rig.aimT = nil, 0
		rig:dance(kind, wind, dir)
		if focus and not lite then
			Cine.dim(1, math.max(0.55, wind))
		end
		if kind == "needles" then
			-- три толчка заряда: кольцо сжимается в кулак, экран каждый раз втягивается сильнее
			hover(feet, 5 * k, wind + 0.1, 16, 2.6 * k)
			cracks(feet, 5, 4 * k, 1.6)
			local fist, orb, halo = function()
				return alive(rig) and hand(rig, "R", 1.75) or nil
			end, take("egg", WHITE), take("ball", VIOLET, 0, FIELD)
			act(wind, function(t)
				local c = fist()
				if not c then
					return true
				end
				local f = t / wind
				local beat = math.max(0, 1 - ((f * 5) % 1) * 1.4)
				-- точка света в устье ножен: клинок вышел на палец
				orb.Size, orb.CFrame = Vector3.one * k * (0.12 + 0.3 * f + 0.2 * beat * f), CF(c)
				halo.Size, halo.CFrame = Vector3.one * k * (0.8 + 2.4 * f * (0.5 + beat)), CF(c)
				halo.Transparency = 0.1
				Fx.keepGlow(0.45 * f, c)
				if focus and not lite then
					Cine.squeeze(math.clamp(0.25 + 0.55 * f + 0.45 * beat * f, 0, 1) * (1 - ss(0.94, 1, f)))
				end
			end, function()
				give("egg", orb)
				give("ball", halo)
			end)
			for i = 1, 3 do
				task.delay(wind * (0.08 + 0.2 * i), function()
					if not alive(rig) then
						return
					end
					implode(fist, (5 + 2.2 * i) * k, wind * 0.3, 14)
					ring(feet, (5 + 2 * i) * k, 0.8, wind * 0.32, i == 3 and LILAC or VIOLET, { h = 0.7, w = 0.9 })
					dome(feet + V(0, 2 * k, 0), (6 + 2 * i) * k, 0.6, wind * 0.32, VIOLET, { tr = 0.35 })
					Fx.addShake(0.22 + 0.14 * i, feet)
					Fx.heroSound(heroId, "k1", feet, 0.85 + 0.18 * i)
				end)
			end
		elseif kind == "shoal" then
			local g = ground(s.a)
			ring(g, s.r * 1.3, s.r * 0.4, wind, VIOLET, { h = 0.4, w = 0.7 })
			hover(g, s.r, wind + 0.15, 14, 1.8)
			implode(function()
				return alive(rig) and hand(rig, "R", 1.9) or nil
			end, 4 * k, wind, 12)
			act(wind, function(t)
				if focus then
					Cine.squeeze(0.5 * t / wind)
				end
			end)
		elseif kind == "skerry" then
			hover(feet, 5 * k, wind, 18, 1.6)
			ring(feet, 6 * k, 3 * k, wind, VIOLET, { h = 0.5, w = 0.8 })
			cracks(feet, 9, 4.4 * k, 1.8)
		elseif not lite then
			-- MOONFALL: тишина перед первым шагом
			hover(feet, 9 * k, wind + 2.6, 26, 2.2)
			implode(feet + V(0, 2.5 * k, 0), 11 * k, wind, 26)
			dome(feet + V(0, 2 * k, 0), 12 * k, 0.8, wind, VIOLET, { tr = 0.4 })
		end
	end

	---------------------------------------------------------------------------
	-- УДАРЫ
	local function needles(shapes, c, heroId, focus)
		local s1 = shapes[1]
		local g = ground(s1.a)
		local k = math.clamp(s1.r / 6.5, 0.8, 2)
		crush(g, s1.r * 1.15, 0.6)
		flash(g + V(0, 0.6, 0), s1.r * 0.7, 0.32)
		pulse(g, s1.r * 2.3, 1.25 * k, { stones = 20 })
		task.delay(0.12, pulse, g, s1.r * 1.7, 0.8 * k, { light = true })
		cracks(g, 11, s1.r * 1.5, 3)
		crown(g, s1.r * 0.8, 9, 1.8 * k, 1.5)
		burstRocks(g, 10, 24, 0.9 * k)
		feel(g, 1, 0.07, focus)
		if focus then
			Cine.hold(7, S.LiftUp)
		end
		Fx.heroSound(heroId, "l1", g)
		local color, mat = kit.stuff(g)
		if focus then
			act(S.LiftUp + S.Crush, function(t)
				-- камни сжимаются, и экран вместе с ними
				Cine.squeeze(0.85 * ss(S.LiftUp - 0.05, S.LiftUp + S.Crush * 0.8, t))
			end)
		end
		task.delay(S.LiftUp + S.Crush * 0.75, function()
			Fx.heroSound(heroId, "c1", g)
			dome(g + V(0, 8 * k, 0), s1.r * 1.3, 0.5, 0.22, LILAC)
		end)
		for _, s in shapes do
			if not s.needle then
				continue
			end
			local to = ground(s.a)
			local big = s.last and 2.2 or 1
			local high = to + V(rng:NextNumber(-1, 1), (8.5 + rng:NextNumber(-1.5, 2) + (s.last and 4 or 0)) * k, rng:NextNumber(-1, 1))
			local size = (s.last and 4.2 or rng:NextNumber(1.7, 2.9)) * k
			local from = ground(g + (to - g) * 0.8) + V(0, -size * 0.3, 0)
			local block = take("box", color:Lerp(rng:NextNumber() < 0.5 and WHITE or NIGHT, rng:NextNumber(0, 0.2)), 0, mat)
			local shine = take("egg", VIOLET, 1)
			-- частицы: ядро и спутники на двух орбитах
			local motes = {}
			for i = 1, LOW and 3 or s.last and 9 or 5 do
				motes[i] = { take("egg", i % 2 == 0 and ORCHID or VIOLET, 1), ANG(rng:NextNumber(-1, 1), i * 1.3, rng:NextNumber(-1, 1)), rng:NextNumber(0, TAU) }
			end
			local need = newNeedle()
			local tilt = (DOWN + V(rng:NextNumber(-0.16, 0.16), 0, rng:NextNumber(-0.16, 0.16))).Unit
			local rot = rng:NextUnitVector() * 3
			local rise, crush = S.LiftUp * rng:NextNumber(0.85, 1), S.Crush
			local form = s.t - 0.34 * (s.last and 1.25 or 1)
			local dive = s.t - 0.11
			local len, w = 4.6 * k * big, 0.62 * k * big
			local at, stuck = { pos = to }, false
			local stay = s.last and 1.5 or 1.0
			act(s.t + stay, function(t)
				if t < rise + crush then
					-- блок взлетел, замедлился, задрожал и сжался в точку
					local up = out3(t / rise)
					local sq = ss(rise, rise + crush, t)
					local jit = sq > 0 and rng:NextUnitVector() * 0.12 * (1 - sq) or Vector3.zero
					local p = from:Lerp(high, up) + jit
					local z = size * (1 - 0.94 * sq * sq)
					block.Size = V(z, z * (1 - 0.3 * math.sin(sq * PI)), z)
					block.CFrame = CF(p) * ANG(rot.X * t, rot.Y * t, rot.Z * t)
					if sq > 0.5 then
						block.Color, block.Material = color:Lerp(WHITE, sq), NEON
					end
					shine.Transparency = 1 - 0.65 * sq
					shine.Size, shine.CFrame = Vector3.one * size * (1.5 - 1.1 * sq), CF(p)
				elseif t < s.t then
					block.Transparency = 1
					local grow = ss(form, form + 0.2, t)
					local spread = (1 - grow) * back((t - rise - crush) / 0.16) * 1.5 * k * big
					for i, m in motes do
						local a = m[3] + t * 16
						m[1].Transparency = grow > 0.95 and 1 or 0
						m[1].Size = Vector3.one * 0.32 * k * math.sqrt(big)
						m[1].CFrame = CF(high) * m[2] * CF(math.cos(a) * spread, math.sin(a) * spread, 0)
					end
					local pulseIn = 0.6 + 0.25 * math.sin(t * 40)
					shine.Transparency = 0.35 + 0.65 * grow
					shine.Size, shine.CFrame = Vector3.one * pulseIn * k * big, CF(high)
					if grow > 0 then
						local f = math.clamp((t - dive) / (s.t - dive), 0, 1)
						local tip = (high + tilt * len * 0.5 * grow):Lerp(to + tilt * len * 0.16, f * f)
						setNeedle(need, tip, tilt, len * grow * (1 + 0.5 * f), w * (1 - 0.25 * f), 0)
					end
				else
					if not stuck then
						-- воткнулась
						stuck = true
						at.pos = ground(s.a)
						at.drop = Drop.add({ pos = at.pos, move = function(dy)
							at.pos += V(0, dy, 0)
						end })
						shine.Transparency = 1
						for _, m in motes do
							m[1].Transparency = 1
						end
						if s.last then
							boom(at.pos, s.r * 1.15, 1.15 * k)
							feel(at.pos, 0.95, 0.07, focus)
							Fx.heroSound(heroId, "x1", at.pos)
						else
							ring(at.pos, 0.3, s.r * 1.1, 0.3, s.needle % 2 == 0 and LILAC or VIOLET, { h = 0.5, w = 0.5, n = 8 })
							cracks(at.pos, 3, s.r, 1.3)
							burstRocks(at.pos, 3, 16, 0.6)
							sparks(at.pos + V(0, 0.5, 0), 6, 16, 0.3)
							Fx.addShake(0.32, at.pos)
							if s.needle % 2 == 1 then
								Fx.heroSound(heroId, "n1", at.pos, 0.9 + 0.02 * s.needle)
							end
						end
					end
					local u = t - s.t
					-- дрожит, потом тает снизу вверх
					local q = math.exp(-u * 9) * 0.16 * math.sin(u * 70)
					local bye = ss(stay - 0.4, stay, u)
					local d = (tilt + V(q, 0, q * 0.6)).Unit
					setNeedle(need, at.pos + d * len * 0.16 - DOWN * bye * 1.5, d, len * (1 - 0.5 * bye), w * (1 - 0.6 * bye), bye)
				end
			end, function()
				give("box", block)
				give("egg", shine)
				for _, m in motes do
					give("egg", m[1])
				end
				for _, q in need do
					give("egg", q)
				end
				if at.drop then
					at.drop.dead = true
				end
			end)
		end
	end

	local function shoal(shapes, c, heroId, focus)
		local s, b = shapes[1], shapes[2]
		local rig = c and c.rig
		local g = ground(s.a)
		local k = math.clamp(b.r / 7.5, 0.8, 2)
		local color, mat = kit.stuff(g)
		-- земля вздрогнула, и куски вырываются к руке
		pulse(g, s.r * 1.3, 0.9 * k, { stones = 10 })
		crown(g, s.r * 0.85, 9, 1.4 * k, 1.1)
		cracks(g, 8, s.r, 1.8)
		feel(g, 0.7, 0.05, focus)
		local function palm()
			-- глыба висит над ладонью
			return alive(rig) and hand(rig, "R", 1.9) + V(0, 2.9 * k, 0) or s.a + V(0, 9, 0)
		end
		local HOLD, FLY = b.go or S.ShoalHold, b.t - (b.go or S.ShoalHold)
		for i = 1, many(34) do
			local a, d = rng:NextNumber(0, TAU), s.r * math.sqrt(rng:NextNumber(0, 1))
			local from = ground(g + V(math.cos(a) * d, 0, math.sin(a) * d))
			local go, size = 0.5 * i / many(34) * rng:NextNumber(0.6, 1), rng:NextNumber(0.7, 2.1) * k
			local q = take("box", color:Lerp(rng:NextNumber() < 0.5 and WHITE or NIGHT, rng:NextNumber(0, 0.2)), 0, mat)
			local streak = i % 2 == 0 and take("egg", i % 4 == 0 and ORCHID or VIOLET, 1) or nil
			local swirl, spin = rng:NextNumber(-4, 4), rng:NextUnitVector() * 9
			local last = from
			act(go + 0.36, function(t, _, dt)
				local f = math.clamp((t - go) / 0.36, 0, 1)
				local to = palm()
				local e = f * f
				local side = (to - from):Cross(UP)
				side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
				-- сначала приподнялся, потом его дёрнуло
				local p = from:Lerp(to, e) + V(0, 2.4 * math.sin(math.min(1, t / math.max(0.1, go)) * PI * 0.5) * (1 - e), 0) + side * swirl * math.sin(e * PI)
				q.Size = V(size, size * 0.8, size * 0.9) * (1 - 0.45 * e)
				q.CFrame = CF(p) * ANG(spin.X * t, spin.Y * t, spin.Z * t)
				if streak then
					local v = p - last
					streak.Transparency = f > 0 and v.Magnitude > 0.05 and 0.25 or 1
					if v.Magnitude > 0.05 then
						streak.Size, streak.CFrame = V(0.22, math.min(9, v.Magnitude * 5), 0.22), along(p - v * 2, v.Unit)
					end
				end
				last = p
			end, function()
				give("box", q)
				if streak then
					give("egg", streak)
				end
			end)
		end
		for i = 0, 2 do
			task.delay(0.12 + 0.2 * i, function()
				implode(palm, 7 * k, 0.32, 12)
				Fx.heroSound(heroId, "g2", g, 1.1 - 0.13 * i)
			end)
		end
		local from, land
		local rocky = { color = color, mat = mat }
		boulder(function(t)
			if t < HOLD then
				from = palm()
				if focus then
					Cine.squeeze(0.55 * ss(0, HOLD, t) * (1 - ss(HOLD - 0.08, HOLD, t)))
				end
				return from + rng:NextUnitVector() * 0.08, 5.6 * k * back((t - 0.12) / (HOLD * 0.85)) * (t < 0.12 and 0 or 1)
			end
			if not land then
				-- прицел запоминается в момент броска
				local aim = rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or b.a
				land = ground(aim)
				Fx.heroSound(heroId, "k2", from)
				slash(CFrame.lookAt(from, land) * ANG(0, PI / 2, 0), 4 * k, -1.4, 1.4, 0.35, 1.1, VIOLET)
				if focus then
					Cine.punch(7)
				end
			end
			local f = (t - HOLD) / FLY
			if f >= 1 then
				return nil
			end
			-- хвост: кольца, которые глыба пробивает на лету
			local p = from:Lerp(land, f * f * 0.55 + f * 0.45)
			if not LOW and rng:NextNumber() < 0.5 then
				dome(p, 2.4 * k, 4.2 * k, 0.25, VIOLET)
			end
			return p, 5.6 * k
		end, rocky)
		task.delay(b.t, function()
			local at = land or ground(b.a)
			boom(at, b.r, 1.5 * k)
			burstRocks(at, 16, 38, 2.2 * k, { color = color, mat = mat, r = 2, life = 2.2 })
			task.delay(0.1, pulse, at, b.r * 2.6, 1 * k, { light = true })
			crush(at, b.r * 0.9, 0.45)
			feel(at, 1.1, 0.09, focus)
			Fx.heroSound(heroId, "h2", at)
		end)
	end

	local function skerry(shapes, c, heroId, focus)
		if c and c.noRide then
			return
		end
		local s, land = shapes[1], shapes[2]
		local rig = c and c.rig
		local g = ground(s.a)
		pulse(g, s.r * 2.2, 1.2, { stones = 16 })
		column(g, 3, 12, 0.7)
		burstRocks(g, 18, 30, 1.4, { r = 2.5 })
		crown(g, s.r * 0.95, 12, 2.4, 2.4)
		cracks(g, 10, s.r * 1.6, 3)
		dust(g + V(0, 1.5, 0), 12, 2.6, 2)
		feel(g, 0.85, 0.04, focus)
		if not alive(rig) then
			return
		end
		local v = newRide(rig, heroId, focus)
		v.r = land.r
		if focus then
			-- пока летит, видно чуть дальше
			Cine.hold(8, 1.2)
		end
		if not rig.human then
			-- босс и просмотр: падает сам, живого игрока роняет сервер
			task.delay(math.max(0.5, land.t - S.RideFall), function()
				if alive(rig) then
					Tide.drop(rig, land.r)
				end
			end)
		end
	end

	-- shapes[1].off: катсцену пропустили, её хвост больше не нужен
	-- lite: удар идёт в катсцене. Как только она закрылась (SKIP), в мире снова видно всё
	local function moonfall(shapes, c, heroId, focus, lite)
		local rig = c and c.rig
		local size = 1 -- в катсцене всё вдвое больше
		for _, s in shapes do
			size = s.big or size
		end
		local function quiet()
			return shapes[1].off or lite and Fx.Scene.active
		end
		local function at(t, fn)
			task.delay(t, function()
				if not shapes[1].off then
					fn()
				end
			end)
		end
		local function foot(side)
			if not alive(rig) then
				return ground(shapes[1].a)
			end
			return ground((rig.frames["leg" .. side] * CF(0, -1.9 * rig.scale, 0)).Position)
		end
		local cut, moon, wave
		for _, s in shapes do
			cut, moon, wave = s.cut and s or cut, s.moon and s or moon, s.wave and s or wave
			if s.step then
				at(s.t, function()
					if quiet() then
						return
					end
					local n = s.step
					local g = foot(n % 2 == 1 and "L" or "R")
					local k = 0.95 + 0.2 * n
					pulse(g, s.r * 1.5, k, { stones = 14 + n * 3 })
					-- вторая волна уходит далеко, почти через всю карту
					ring(g, s.r * 0.6, s.r * 1.5 + 26 * size, 1.1, LILAC, { h = 0.8, w = 1.4, delay = 0.08, n = 18, tr = 0.15 })
					ring(g, s.r * 0.4, s.r * 1.2 + 20 * size, 1.2, VIOLET, { h = 0.5, w = 2.4, delay = 0.2, n = 16, tr = 0.4 })
					cracks(g, 7, 4 + n * 1.6, 3)
					hover(g, s.r, 1.3, 12, 1.5 + n * 0.6)
					feel(g, 0.72 + 0.12 * n, 0, focus)
					if focus then
						act(0.4, function(_, f)
							Cine.squeeze((0.4 + 0.12 * n) * math.sin(f * PI))
						end)
					end
					Fx.heroSound(heroId, "p4", g, 1.1 - 0.07 * n)
				end)
			end
		end
		if alive(rig) then
			-- у героя с тростью клинок настоящий (Crew.luau), по нему бежит только свет
			if rig.crewOn and rig.blades then
				local steel = rig.blades.R[1]
				local z = steel.Size.Z / 2
				at(S.MoonDraw - 0.1, function()
					if rig.dead then
						return
					end
					local tr = kit.trail(steel, V(0, 0, z * 0.6), V(0, 0, -z), WHITE, VIOLET, 0.3, 0.1)
					act(S.MoonSheath - S.MoonDraw + 0.1, function()
						if rig.dead then
							return true
						end
						steel.Color, steel.Material = LILAC, NEON
					end, function()
						-- модель убрали (SKIP): вместе с ней ушёл и след
						if not rig.dead then
							rig:glow(nil)
							for _, o in tr do
								o:Destroy()
							end
						end
					end)
				end)
			else
				needleBlade(rig, S.MoonDraw - 0.25, S.MoonSheath + 0.05)
			end
		end
		at(S.MoonDraw - 0.7, function()
			if quiet() or not alive(rig) then
				return
			end
			implode(function()
				return alive(rig) and hand(rig, "R", 2) or nil
			end, 9, 0.6, 26, LILAC)
			Fx.heroSound(heroId, "u4", shapes[1].a)
		end)
		at(S.MoonDraw - 0.05, function()
			if quiet() or not alive(rig) then
				return
			end
			local h = hand(rig, "R", 2)
			flash(h, 2.6, 0.4)
			dome(h, 0.5, 6, 0.5, LILAC)
			column(foot("R"), 1.6, 16, 0.7, LILAC)
			sparks(h, 24, 20)
			Fx.addShake(0.4, h)
			Fx.heroSound(heroId, "d4", h)
		end)
		at(cut.t, function()
			if quiet() then
				return
			end
			local g = foot("L")
			local d = cut.d
			local mid = g + V(0, 3.2, 0) + d * 2.4
			local face = CFrame.lookAt(mid, mid + d)
			-- три дуги под разными углами и длинная щель в земле
			slash(face * ANG(0, 0, 0.6) * ANG(-PI / 2 + 0.5, 0, 0), 6.5, -2.3, 2.0, 0.55, 2.4, VIOLET)
			slash(face * ANG(0, 0, 0.6) * ANG(-PI / 2 + 0.38, 0, 0), 8.5, -2.1, 1.8, 0.65, 1.4, LILAC)
			local len = (cut.b - cut.a).Magnitude * math.min(1.6, size)
			for i, l in { { WHITE, 0.35, 0 }, { VIOLET, 1.1, 0.35 }, { NIGHT, 0.6, 0 } } do
				local q = take("egg", l[1], 1, i == 3 and Enum.Material.SmoothPlastic or NEON)
				acting(0.9 + i * 0.15, "egg", { q }, function(t, f)
					local go = out3(t / 0.16)
					q.Size = V(l[2] * (1 - f) * 1.4, 0.4, len * go)
					q.CFrame = CFrame.lookAt(g + d * len * go * 0.5 + V(0, 0.15, 0), g + d * len + V(0, 0.15, 0))
					q.Transparency = l[3] + (1 - l[3]) * ss(0.4, 1, f)
				end)
			end
			for i = 1, many(8) do
				local p = ground(g + d * len * i / many(8))
				task.delay(0.02 * i, burstRocks, p, 4, 18, 0.8)
				task.delay(0.02 * i, column, p, 0.8, 5, 0.4)
			end
			feel(g, 1.1, 0.06, focus)
			Fx.heroSound(heroId, "c4", g)
		end)
		at(S.MoonSheath, function()
			if quiet() or not alive(rig) then
				return
			end
			local hip = (rig.frames.torso * CF(-1.1 * rig.scale, -0.6 * rig.scale, -0.4 * rig.scale)).Position
			ring(foot("L"), 0.5, 7, 0.45, LILAC, { h = 0.3, w = 0.5, n = 12 })
			flash(hip, 0.9, 0.22)
			sparks(hip, 10, 14, 0.25)
			Fx.addShake(0.35, hip)
			Fx.heroSound(heroId, "e4", hip)
		end)
		for k = 1, 4 do
			at(S.MoonBack + (k - 1) * S.MoonBackStep, function()
				if quiet() or not alive(rig) then
					return
				end
				local g = foot(k % 2 == 1 and "L" or "R")
				ring(g, 0.4, 5 + k, 0.45, VIOLET, { h = 0.3, w = 0.6, n = 10 })
				dust(g + V(0, 0.3, 0), 3, 0.7, 0.8)
				Fx.addShake(0.25, g)
				Fx.heroSound(heroId, "p4", g, 1.5)
			end)
		end
		-- луна. Если смотрим катсцену, в мире падает такая же: её видят соседи, а мы увидим воронку
		local FALL = 2.35
		local R = moon.ball or moon.r * 0.62
		at(moon.t - FALL, function()
			local g = ground(moon.a)
			local sky = g + (moon.from or moon.d * 26 + V(18, 120, 0))
			moonDrop(sky, g + V(0, R * 0.25, 0), R, FALL, heroId, quiet(), size == 1)
			if not quiet() then
				-- тень и сжимающееся кольцо: сюда упадёт
				for i = 0, 3 do
					ring(g, moon.r * 1.5, moon.r * 0.5, 0.75, i % 2 == 0 and VIOLET or LILAC, { h = 0.4, w = 0.9, delay = 0.5 * i, tr = 0.2 })
				end
			end
		end)
		at(moon.t, function()
			local g = ground(moon.a)
			if quiet() then
				-- под катсценой в мире остаются только следы
				cracks(g, 16, moon.r * 1.6, 5)
				crown(g, moon.r * 0.8, 16, moon.r * 0.36, 4.4)
				return
			end
			moonHit(g, moon.r, size > 1 and 1.35 or 1, size == 1)
			feel(g, 1.2, 0.1, focus)
			Fx.addShake(1.2)
			Fx.heroSound(heroId, "h4", g)
			task.delay(wave.t - moon.t + 0.3, function()
				if not shapes[1].off then
					pulse(g, wave.r * 2, 1.3, { stones = 24 })
				end
			end)
		end)
	end

	function Tide.burst(shapes, kind, heroId, focus, lite)
		local c = casts[shapes]
		casts[shapes] = nil
		if kind == "needles" then
			needles(shapes, c, heroId, focus)
		elseif kind == "shoal" then
			shoal(shapes, c, heroId, focus)
		elseif kind == "skerry" then
			skerry(shapes, c, heroId, focus)
		else
			moonfall(shapes, c, heroId, focus, lite)
		end
	end

	function Tide.step(dt)
		stepRides(dt)
		stepActs(dt)
		stepFlings(dt)
		for shapes, c in casts do
			if os.clock() - c.t0 > 8 then
				casts[shapes] = nil
			end
		end
	end
	-- что ещё живо (для тестов)
	function Tide.count()
		return #acts + #flings + #rides
	end
	Tide.fling = fling
	-- общие помощники для других модулей эффектов (Quake)
	Tide.lib = { take = take, give = give, act = act, acting = acting, fling = fling, burstRocks = burstRocks, ring = ring, dome = dome, implode = implode, hover = hover, cracks = cracks, crown = crown,
		n1 = n1, ss = ss, out3 = out3, back = back, ground = ground, flatDir = flatDir, along = along, alive = alive, close = close, many = many }
	return Tide
end
