-- ГРАВИТАЦИЯ SELKA: чёрное и густо-фиолетовое с раскалёнными белыми краями. needles (камни всплыли, схлопнулись в чёрную точку, из неё льются копья),
-- shoal (тёмная планета с поясом обломков, рушится внутрь), skerry (вырванный остров, падает метеором), moonfall (4 шага, меч, разрез, падает метеор; в катсцене луна).
-- Почти всё живёт в списке acts: функция вызывается каждый кадр, пока не выйдет срок, потом детали уходят в пул.
-- Время ударов берём из фигур сервера и чисел SkillShapes, позу рисует Rig:dance. На телефоне частей вдвое меньше.
return function(Fx, part, tween, Blade)
	local Tide = {}
	local kit, Drop, Cine, Forms, Light = Blade.kit, Fx.Drop, Fx.Cine, Fx.Forms, Fx.Light
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SLATE, ROCK, FIELD, GLASS = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.Rock, Enum.Material.ForceField, Enum.Material.Glass
	local SMOOTH = Enum.Material.SmoothPlastic
	local WHITE, VIOLET, GRAPE, DEEP, NIGHT = hex("FFFAFF"), hex("8A35F5"), hex("5A16B8"), hex("2C0A62"), hex("0B0416")
	local ORCHID, LILAC, STEEL = hex("BE62FF"), hex("E6CCFF"), hex("9A86C8")
	local MOON, MARE, DUST = hex("D9CCF2"), hex("8672B0"), hex("8A7D9E")
	local LOW = kit.QUALITY < 1
	local SLOTS = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").FxGravityMesh).slots -- места камней в каменном мече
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

	---------------------------------------------------------------------------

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
	-- ФОРМЫ SELKA (Shared/FxVoidMesh): тёмный гранёный камень и чёрная точка, в которую всё падает
	local function hold(name, color, mat, tr)
		local h = Forms.take(name, color, mat or NEON, tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	-- база на земле: опускается вместе с блоком
	local function lie(pos, life)
		local base = { p = pos }
		Drop.add({ pos = pos, life = life, move = function(dy)
			base.p += V(0, dy, 0)
		end })
		return base
	end
	-- земля СМЯЛАСЬ ВНУТРЬ: плиты по кругу наклоняются к середине, в середине чернота, по краю тонкая светлая дуга
	local function crumple(g, r, h, life, wait)
		local color, mat = kit.stuff(g)
		local base = lie(g, life + (wait or 0))
		local list = { hold("pit1", color:Lerp(NIGHT, 0.3), mat), hold("pit2", color:Lerp(NIGHT, 0.55), mat), hold("ball1", NIGHT, SMOOTH), hold("disk1", LILAC), not LOW and hold("disk1", VIOLET) or nil }
		Forms.act(life, list, function(t, k)
			local up = Forms.over(math.min(1, t / 0.22)) * (1 - ss(0.78, 1, k))
			local rr = r * (1.22 - 0.22 * out3(t / 0.25))
			Forms.put(list[1], CF(base.p), V(rr, math.max(0.05, h * up), rr))
			Forms.put(list[2], CF(base.p + V(0, 0.05, 0)) * ANG(0, 0.5, 0), V(rr, math.max(0.05, h * 0.55 * up), rr))
			local hole = r * 0.95 * math.min(1, t / 0.12) * (1 - ss(0.6, 0.95, k))
			Forms.put(list[3], CF(base.p + V(0, 0.04, 0)), V(hole, 0.14, hole))
			for i = 4, 5 do
				if list[i] then
					-- дуги сбегаются к середине и гаснут
					local w = r * (i == 4 and 1.35 or 1.7) * (1 - out3(t / (0.42 + 0.1 * i)) * 0.8)
					local a = t < 0.42 + 0.1 * i and w or 0.01
					Forms.put(list[i], CF(base.p + V(0, 0.3 + 0.2 * (i - 4), 0)) * ANG(0, -t * (7 - i), 0), V(a, 2, a))
				end
			end
		end, wait)
		return base
	end
	-- камни летят наружу после схлопывания
	local function debris(g, n, speed, size, up)
		local color, mat = kit.stuff(g)
		for i = 1, math.ceil(n * (LOW and 0.4 or 1)) do
			local a = i * 2.4 + rng:NextNumber(-0.3, 0.3)
			local out = speed * rng:NextNumber(0.35, 1)
			Forms.fling("rock" .. (i % 3 + 1), g + V(math.cos(a), 0.8, math.sin(a)), V(math.cos(a) * out, speed * rng:NextNumber(0.7, 1.3) * (up or 1), math.sin(a) * out), size * rng:NextNumber(0.6, 1.5), color:Lerp(NIGHT, rng:NextNumber(0.1, 0.5)), { mat = mat, g = 80, floor = g.Y + 0.2, life = rng:NextNumber(0.9, 1.5) })
		end
	end
	-- волна по земле: каменная, с тонкой белой кромкой
	local function wave(base, r0, r1, h, life, wait)
		Forms.blow("surge", { core = WHITE, color = VIOLET, edge = NIGHT, edgeTr = 0, life = life, wait = wait, at = function(q)
			local r = r0 + (r1 - r0) * (1 - (1 - q) ^ 2.4)
			return CF(base.p), V(r, h, r)
		end })
	end
	-- разрыв вверх: тонкие белые иглы света из середины
	local function shaft(base, w, h, life, wait)
		for i, l in { { WHITE, 1, 1, 0 }, { VIOLET, 2.1, 0.72, 0.16 }, { LILAC, 1.1, 0.6, -0.2 } } do
			if not (LOW and i == 3) then
				local q = hold("needle", l[1])
				Forms.act(life, { q }, function(_, k)
					local z = w * l[2] * (1 - k) ^ 1.4
					local tall = h * l[3] * Forms.over(math.min(1, k * 4))
					Forms.put(q, CF(base.p) * ANG(0, i * 2, l[4]) * CF(0, tall * 0.42, 0) * ANG(PI / 2, 0, 0), V(z, z, tall))
				end, (wait or 0) + (i - 1) * 0.03)
			end
		end
	end
	-- ЧЁРНАЯ ТОЧКА: чёрный шар, вокруг тонкие светлые диски. at(t) -> место, радиус; nil: конец
	local function hole(life, at, wait)
		local list = { hold("ball1", hex("050208"), SMOOTH), hold("disk1", WHITE), hold("disk1", VIOLET), not LOW and hold("disk2", ORCHID) or nil }
		Forms.act(life, list, function(t)
			local pos, r = at(t)
			if not pos then
				return true
			end
			r = math.max(0.02, r)
			local d = r * 2 * (1 + 0.04 * math.sin(t * 37))
			Forms.put(list[1], CF(pos), V(d, d, d))
			local tilt = ANG(0.42, 0, 0.3 + 0.08 * math.sin(t * 3))
			Forms.put(list[2], CF(pos) * tilt * ANG(0, -t * 13, 0), V(r * 1.75, r * 2.2, r * 1.75))
			Forms.put(list[3], CF(pos) * tilt * ANG(0, -t * 9 + 2, 0), V(r * 2.35, r * 2.2, r * 2.35))
			if list[4] then
				Forms.put(list[4], CF(pos) * ANG(1.2, 0.5, 0) * ANG(0, t * 11, 0), V(r * 1.5, r * 2.4, r * 1.5))
			end
			Fx.keepGlow(0.25, pos)
		end, wait)
	end

	---------------------------------------------------------------------------
	-- ОСТРОВ, на котором летает герой: вырванный с корнями кусок земли. Сверху дёрн цвета того места, в боках раскалённые жилы
	local rides = {}
	local function buildRock(g)
		local color, mat = kit.stuff(g)
		local list = {
			{ h = hold("isle1", color:Lerp(NIGHT, 0.45), SLATE) }, { h = hold("turf1", color:Lerp(NIGHT, 0.08), mat) },
			{ h = hold("fibre1", hex("4A3426"), SMOOTH) }, { h = hold("seam1", VIOLET), seam = true },
		}
		local sats = {}
		for i = 1, LOW and 4 or 11 do
			sats[i] = { h = hold("rock" .. (i % 3 + 1), color:Lerp(NIGHT, 0.2 + 0.05 * (i % 6)), mat), s = 0.5 + 0.8 * ((i * 0.57) % 1), a = i * 2.4, r = 4.6 + (i % 3) * 0.8, y = -3.4 + (i % 5) * 0.8, w = 0.45 + 0.12 * (i % 3) }
		end
		-- воздух под островом искажается: тонкие дуги одна под другой бегут вниз и сжимаются
		local rings = {}
		for i = 1, LOW and 2 or 4 do
			rings[i] = { h = hold(i % 2 == 0 and "disk2" or "disk1", i % 2 == 0 and LILAC or VIOLET), at = (i - 1) / (LOW and 2 or 4) }
		end
		-- при падении остров раскаляется: снизу огненный щит
		local shield = { hold("cone1", VIOLET), hold("cone2", WHITE) }
		return list, sats, rings, shield
	end
	local function dropRide(v)
		for _, list in { v.rock, v.sats, v.rings } do
			for _, e in list do
				Forms.give(e.h)
			end
		end
		for _, h in v.shield do
			Forms.give(h)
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
		local v = { rig = rig, heroId = heroId, focus = focus, t = 0, h = 0, face = nil, drip = 0 }
		v.rock, v.sats, v.rings, v.shield = buildRock(ground(rig.feetAt or rig.frames.root * Vector3.zero))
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
				-- пока летит, снизу сыплется земля
				if v.t > v.drip then
					v.drip = v.t + (LOW and 0.5 or 0.16) * (v.t < 1 and 0.35 or 1)
					local at = V(feet.X, feet.Y - 2.5, feet.Z)
					local color, mat = kit.stuff(V(feet.X, v.gy, feet.Z))
					Forms.fling("rock" .. rng:NextInteger(1, 3), at + V(rng:NextNumber(-2.6, 2.6), 0, rng:NextNumber(-2.6, 2.6)), V(0, -3, 0), rng:NextNumber(0.3, 0.8), color:Lerp(NIGHT, 0.3), { mat = mat, g = 45, floor = v.gy, life = 1.1 })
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
				-- метеор: остров вошёл в землю по пояс и ещё светится, земля смялась вокруг него
				local r = v.r
				local base = crumple(g, r * 0.85, 4.2, 2.6)
				local mine = { hold("isle1", hex("4A3A5E"), SLATE), hold("seam1", WHITE) }
				local turn = ANG(0.07, rng:NextNumber(0, TAU), 0.05)
				Forms.act(1.7, mine, function(t, k)
					local sink = 0.12 * out3(t / 0.12) + 1.3 * ss(0.72, 1, k)
					local z = 5 * rig.scale
					local cf = CF(base.p + V(0, 0.3 + z * (0.12 - sink), 0)) * turn
					for _, h in ipairs(mine) do
						Forms.put(h, cf, V(z, z * 0.95, z))
					end
					Forms.paint(mine[2], WHITE:Lerp(GRAPE, ss(0.15, 1.2, t)))
				end)
				Forms.glint(g + V(0, 2, 0), r * 3, WHITE, 0.16)
				wave(base, r * 0.35, r * 1.1, 4.4, 0.6)
				wave(base, r * 0.3, r * 1.4, 2.4, 0.75, 0.14)
				-- столб света за спиной, а не поверх героя
				local cam = workspace.CurrentCamera
				shaft(lie(g + (cam and flatDir(g - cam.CFrame.Position) or V(0, 0, -1)) * 4.5, 0.8), 1.7, 30, 0.6)
				debris(g, 28, 42, 2.2)
				debris(g, 10, 22, 1.2, 2)
				Forms.cracks(g, 12, r * 1.25, 3, NIGHT, VIOLET)
				dust(g + V(0, 1.5, 0), 16, 2.8, 2)
				kit.light(g + V(0, 4, 0), LILAC, 46, 7, 0.6)
				feel(g, 1.15, 0.1, v.focus)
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
			-- раскаляется в падении
			local hot = v.fall and ss(0, S.RideFall * 0.7, v.fall) or 0
			local z = 3.75 * s
			for _, e in v.rock do
				Forms.put(e.h, cf, V(z, z, z))
				if e.seam then
					Forms.paint(e.h, GRAPE:Lerp(ORCHID, beat):Lerp(WHITE, hot))
				end
			end
			for _, e in v.sats do
				local a = e.a + v.t * e.w
				local up = e.y + 0.3 * math.sin(v.t * 1.6 + e.a) + 5 * hot
				Forms.put(e.h, cf * CF(math.cos(a) * e.r * s, up * s, math.sin(a) * e.r * s) * ANG(v.t, a, v.t * 0.6), V(e.s, e.s, e.s) * s)
			end
			local far = math.max(1, v.h - 5.5 * s)
			for _, e in v.rings do
				local q = (e.at + v.t * 0.55) % 1
				local w = (4.4 - 2.9 * q) * s * math.min(1, q * 6) * (1 - hot)
				w = q > 0.93 and w * (1 - q) / 0.07 or w
				Forms.put(e.h, CF(feet - V(0, 3.4 * s + far * q, 0)) * ANG(0, v.t * 3 + e.at * 9, 0), V(math.max(0.01, w), 3 * s, math.max(0.01, w)))
			end
			for j, h in ipairs(v.shield) do
				-- щит под дном, язык света уходит вверх
				local w = (j == 1 and 5 or 3.6) * s * hot + 0.01
				Forms.put(h, CF(feet - V(0, 5.6 * s * hot, 0)) * ANG(-PI / 2, 0, 0) * ANG(0, 0, v.t * (j == 1 and 9 or -14)), V(w, w, 9 * s * hot + 0.01))
			end
			v.lamp.CFrame = cf * CF(0, -5.4 * s, 0)
			Fx.keepGlow(0.18, feet)
		end
	end

	---------------------------------------------------------------------------
	-- искры, которые никуда не спешат
	local function motes(pos, n)
		kit.puff(pos, n, { color = WHITE, color2 = ORCHID, size = 0.3, life = 1.5, speed = 5, up = 5 })
	end

	-- NEEDLE TIDE. Главная картинка: одним взмахом герой открыл над целью чёрную точку. Она вырывает камни из земли и складывает из них огромный меч,
	-- сама сидит в его гарде. Герой рубит рукой вниз, меч рушится за ней, земля проседает ещё до касания. Щелчок ножен: точка схлопнулась, меч рассыпался
	local INKY = hex("050208")
	-- КОЛЬЦА ДАВЛЕНИЯ: ровные круги один за другим сжимаются к середине, у края тонкие, к центру толще и ярче. show: 0..1
	local function press(list, cf, r, t, w, show)
		for i, h in ipairs(list) do
			local q = (t * 0.95 + i / #list) % 1
			Light.putHoop(h, cf, r * (1 - 0.8 * q ^ 1.5), w * (0.45 + 0.9 * q), LILAC:Lerp(VIOLET, 1 - q), 1 - show * math.min(1, q * 5, (1 - q) * 5))
		end
	end
	local function hoops(n)
		local list = {}
		for i = 1, LOW and n - 1 or n do
			list[i] = Light.hoop("solid", { bright = 1.9 })
		end
		return list
	end
	-- комета бежит по пути path(u): тонкий хвост, яркая голова
	local function comet(h, path, a, b, w, color, tr)
		local e = 0.02
		local p, q = path(a), path(b)
		local d0, d1 = (path(a + e) - p) / e, (q - path(b - e)) / e
		Light.put(h, p, q, 0, w, color, 1, tr, p + d0 * (b - a) / 3, q - d1 * (b - a) / 3)
	end

	-- толчок без тёмного кадра Cine.impact: ночью он съел бы сам удар
	local function nudge(pos, shake, stop, focus)
		Fx.addShake(shake, pos)
		Fx.addGlow(shake * 0.6, pos)
		if focus then
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			Cine.punch(6 * shake)
		end
	end

	-- как остывает свет в трещинах: 1 белый, 0 почти чёрный
	local function ember(h)
		return h > 0.6 and ORCHID:Lerp(WHITE, (h - 0.6) / 0.4) or h > 0.25 and VIOLET:Lerp(ORCHID, (h - 0.25) / 0.35) or DEEP:Lerp(VIOLET, h / 0.25)
	end
	-- КРАТЕР: плиты встают валом, в середине чёрная воронка, из неё светятся трещины. Падает вместе с блоком и вздрагивает от соседних ударов.
	-- r: радиус вала. Отдаёт ручку: base.p место, heat = 1 снова раскалить, hop вздрогнуть
	local function crater(to, r, life, soil, mat, o)
		o = o or {}
		local c = { base = lie(to, life), heat = 1, hop = 0 }
		local rim, web = hold(o.big and "crater1" or rng:NextNumber() < 0.5 and "crater1" or "crater2", soil, mat), hold(o.big and "web2" or "web1", WHITE)
		local hole = (o.big or not LOW) and hold("hole1", INKY) or nil
		local turn, side = ANG(0, rng:NextNumber(0, TAU), 0), ANG(0, rng:NextNumber(0, TAU), 0)
		Forms.act(life, { rim, web, hole }, function(t, _, dt)
			c.heat = math.max(0, c.heat - dt * (c.heat > 0.6 and 2.2 or 0.75))
			c.hop *= math.exp(-dt * 13)
			-- вылетел выше, чем надо, осел. В конце уходит в землю
			local up, bye = Forms.over(t / 0.16), ss(life - 0.4, life, t)
			local wide = r * (0.5 + 0.5 * math.min(1.08, up))
			local at = CF(c.base.p + V(0, c.hop * 0.5, 0)) * turn
			Forms.put(rim, at, V(wide, math.max(0.05, r * (o.tall or 1) * up * (1 + 0.45 * math.exp(-t * 9)) * (1 - bye)), wide))
			if hole then
				Forms.put(hole, at * CF(0, 0.07, 0), V(wide * 0.66, 1, wide * 0.66))
				Forms.fade(hole, bye)
			end
			local w = r * (o.reach or 1.75) * out3(t / 0.12)
			Forms.put(web, CF(c.base.p + V(0, 0.12, 0)) * side, V(w, 3 * (1 - bye), w))
			Forms.paint(web, ember(c.heat))
			-- раскалённые плиты светлеют, потом снова становятся землёй
			Forms.paint(rim, soil:Lerp(o.dawn or soil, ss(life - 1, life - 0.3, t)):Lerp(LILAC, 0.6 * c.heat))
			Forms.fade(web, bye)
		end)
		return c
	end
	-- МАЛЫЙ ВЗРЫВ: острый ёж из лучей, столб света, ровное кольцо, кубики земли и искры. r: радиус, o: cubes, soil, mat, color, high (столб),
	-- dim: без белой вспышки, чтобы не спорить с большим ударом
	local function pop(to, r, o)
		local hot = o.dim and LILAC or WHITE
		local spike, low = hold("burst1", hot), hold("burst1", o.color or VIOLET)
		local turn = rng:NextNumber(0, TAU)
		Forms.act(o.life or 0.24, { spike, low }, function(_, q)
			-- за кадр почти весь, потом чуть дотягивается и тает
			local z = r * (0.55 + 0.75 * out3(q * 2.4))
			Forms.put(spike, CF(to) * ANG(0, turn, 0), V(z * 0.8, z * 1.15, z * 0.8))
			Forms.put(low, CF(to) * ANG(0, turn + 0.5, 0), V(z * 1.25, z * 0.8, z * 1.25))
			Forms.paint(spike, hot:Lerp(ORCHID, ss(o.dim and 0 or 0.35, 1, q)))
			Forms.fade(spike, ss(0.45, 1, q))
			Forms.fade(low, ss(0.3, 0.95, q))
		end)
		local jet = Light.line("glow", { bright = 2.2 })
		Forms.act(0.24, { jet }, function(_, q)
			-- высокий: вспышку видно и из ямы
			local w = r * (o.dim and 0.55 or 1.1) * (1 - q) ^ 1.4
			Light.put(jet, to - V(0, r, 0), to + V(0, r * (o.high or 4.4) * (0.7 + 0.5 * q), 0), w, w, hot:Lerp(ORCHID, q), o.dim and 0.3 or 0)
		end)
		if o.cubes > 0 and not o.dim then
			Light.flare(to + V(0, 0.5, 0), r * 2.1, VIOLET, 0.18, { long = 0.5 })
		end
		Light.ripple(CF(to + V(0, 0.35 * r, 0)), r * 0.3, r * 1.35, 0.12 * r, o.ring or WHITE, 0.34, { n = 6, bright = 2 })
		sparks(to + V(0, 0.4, 0), LOW and 3 or 8, 26, 0.18)
		for _ = 1, many(o.cubes) do
			local a = rng:NextNumber(0, TAU)
			fling(to + V(0, 0.4, 0), V(math.cos(a) * 12, rng:NextNumber(16, 30), math.sin(a) * 12) * (0.6 + 0.15 * r), r * rng:NextNumber(0.12, 0.26), o.soil, o.mat, { floor = to.Y, life = rng:NextNumber(0.55, 0.85), g = 95 })
		end
	end

	-- ТЯЖЕСТЬ: соседние кубики кольцом проседают к середине, будто на землю наступил великан, держатся и медленно возвращаются. По краям светится щель.
	-- Настоящий блок только прячем на этом экране (LocalTransparencyModifier) и ставим такой же ниже. from: с какого ряда от середины, rows: сколько рядов, deep: глубина
	-- early: за сколько секунд до удара земля уже начинает сдаваться под тяжестью
	-- again: через сколько после удара навалится второй раз, ещё глубже
	local function sag(g, from, rows, deep, me, early, again)
		early = early or 0
		local stay = again or 0
		local C = S.Cell
		for x = -from - rows + 1, from + rows - 1 do
			for z = -from - rows + 1, from + rows - 1 do
				local row = math.max(math.abs(x), math.abs(z)) - from
				local h = row >= 0 and kit.cast(g + V(x * C, 5, z * C), V(0, -11, 0))
				local b = h and h.Instance
				-- сундуки, руда с табличкой и ворота данжа стоят как стояли
				if not b or not b:IsA("BasePart") or b.Transparency > 0.05 or #b:GetChildren() > 0 then
					continue
				end
				local block = math.abs(b.Size.X - C) < 0.5 and math.abs(b.Size.Z - C) < 0.5 and math.abs(b.Size.Y - C) < 0.5
				local at = block and V(b.Position.X, h.Position.Y, b.Position.Z) or h.Position
				-- под ногами героя не трогаем: он стоит на настоящем блоке. Герой в яме ниже края не считается
				if me and me.Y > at.Y and V(me.X - at.X, 0, me.Z - at.Z).Magnitude < C * 0.75 then
					continue
				end
				-- стена шахты: над этим блоком стоит другой, проседать нечему. И не у самой камеры, иначе копия закроет весь экран
				local over = kit.cast(at + V(0, C + 0.5, 0), V(0, -C, 0))
				local now = workspace.CurrentCamera
				if over and over.Position.Y > at.Y + 1 or now and (now.CFrame.Position - at).Magnitude < C * 1.8 then
					continue
				end
				local far = V(at.X - g.X, 0, at.Z - g.Z)
				local wait, low = far.Magnitude / 190, deep * (1 - 0.45 * row) * rng:NextNumber(0.85, 1.15)
				local tip, base = V(-far.Z, 0, far.X).Unit * -0.07, lie(at, 1.1 + early + stay)
				local q, lit = take("box", b.Color, 1, b.Material), take("box", ORCHID, 1)
				act(1.05 + early + stay, function(t)
					local u = t - early - wait
					if u <= 0 and early == 0 then
						return
					end
					-- вдавило за 0.07 с, держит, отпускает
					local soft = early > 0 and 0.45 * ss(0, early, t) or 0
					local down = u <= 0 and soft or (soft + (1 - soft) * math.min(1, u / 0.07)) * (1 + 0.18 * math.exp(-u * 16) * math.sin(u * 45)) * (1 - ss(0.3 + stay, 0.95 + stay, u))
					if again and u > again then
						local n = u - again
						down *= 1 + 0.6 * math.min(1, n / 0.06) * (1 + 0.2 * math.exp(-n * 16) * math.sin(n * 45))
					end
					if block then
						b.LocalTransparencyModifier = 1
						q.Size = V(C, C, C)
						q.CFrame = CF(base.p + V(0, -low * down - C / 2, 0)) * ANG(tip.X * down, 0, tip.Z * down)
					else
						-- пол арены цельный: плита сверху, внешний край приподнялся
						q.Size = V(C - 0.3, 0.4, C - 0.3)
						q.CFrame = CF(base.p + V(0, 0.24 * low * down - 0.19, 0)) * ANG(tip.X * down, 0, tip.Z * down)
					end
					q.Transparency = 0
					-- свет по краю вмятины, гаснет раньше, чем земля встанет
					local glow = math.min(1, down) * (1 - ss(0.15 + stay, 0.6 + stay, u))
					lit.Size, lit.CFrame = V(C + 0.02, 0.12, C + 0.02), CF(base.p + V(0, block and -low * down - 0.42 or -0.02, 0)) * ANG(tip.X * down, 0, tip.Z * down)
					lit.Transparency = glow > 0.05 and 1 - glow or 1
				end, function()
					if block then
						b.LocalTransparencyModifier = 0
					end
					give("box", q)
					give("box", lit)
				end)
			end
		end
	end

	-- ЗАМАХ: под курсором чертится круг, клинок вышел на палец, и вдоль ножен блеснуло
	local function needlesReady(rig, s, wind, heroId, feet, k, focus)
		local g = ground(s.a)
		local size = math.clamp(s.r / 6.5, 0.8, 2)
		local mouth = function()
			return alive(rig) and hand(rig, "R", 1.75) or nil
		end
		local map = hoops(4)
		local sweep, edge = Light.hoop("solid", { bright = 2 }), Light.line("glow", { bright = 2.4, z = 0.6 })
		local base = lie(g, wind)
		Forms.act(wind, { sweep, edge, table.unpack(map) }, function(t)
			local at = mouth()
			if not at then
				return true
			end
			local f = t / wind
			-- сначала тонкая линия обводит круг, потом внутри сжимаются кольца, всё быстрее
			local r = 6.2 * size
			local cf = CF(base.p + V(0, 0.22, 0))
			Light.putHoop(sweep, cf * ANG(0, -t * 2, 0), r, 0.16 * size * (1 - ss(0.75, 1, f) * 0.7), WHITE, 0, out3(f / 0.5))
			press(map, cf, r, t * (1 + 0.8 * f), 0.2 * size, ss(0.25, 0.6, f))
			-- щель света у ножен
			local open = ss(0.45, 0.6, f)
			local out = rig.frames.root.RightVector
			Light.put(edge, at - out * 2.4 * k * open, at + out * 2.4 * k * open, 0.5 * k * open, 0.5 * k * open, LILAC, 0)
			Fx.keepGlow(0.35 * f, at)
			if focus then
				Cine.squeeze(0.45 * f * (1 - ss(0.94, 1, f)))
			end
		end)
		task.delay(wind * 0.52, function()
			if alive(rig) then
				Light.flare(mouth, 3.6 * k, VIOLET, 0.24, { long = 0.7 })
				Fx.heroSound(heroId, "k1", feet, 1.2)
			end
		end)
	end

	local function needles(shapes, c, heroId, focus)
		local s1 = shapes[1]
		local rig = c and c.rig
		local g = ground(s1.a)
		local k = math.clamp(s1.r / 6.5, 0.8, 2)
		local color, mat = kit.stuff(g)
		local pins, last = {}, shapes[#shapes]
		for _, s in shapes do
			if s.last then
				last = s
			elseif s.needle then
				table.insert(pins, s)
			end
		end
		local cam = workspace.CurrentCamera
		local eye = cam and cam.CFrame.Position or g + V(0, 9, 14)
		local END = last.t
		if focus then
			-- скилл частый: темнеет только на сам залп, меньше секунды, и слегка
			task.delay(S.NeedleAt - 0.1, Cine.night, 0.5, END - S.NeedleAt + 0.12)
			Cine.hold(8, END)
		end
		Fx.heroSound(heroId, "l1", g)

		-- 1. РАЗРЕЗ: один мазок клинка летит в цель и истончается в нитку
		local from = alive(rig) and hand(rig, "R", 1.6) or g + V(0, 4, 0)
		local way = g + V(0, 0.5, 0) - from
		local dir = way.Magnitude > 0.5 and way.Unit or DOWN
		-- мазок всегда развёрнут к камере: сбоку летит остриём в цель, а сзади дугой перечёркивает её
		local face = (eye - g).Unit
		local bow = dir - face * dir:Dot(face)
		if bow.Magnitude < 0.5 then
			bow = UP - face * face.Y
		end
		bow = bow.Magnitude > 0.05 and bow.Unit or Vector3.xAxis
		local pose = CFrame.fromMatrix(Vector3.zero, bow:Cross(face), bow, face) * ANG(0, 0, -0.35)
		local slim = false
		for i, l in { { VIOLET, 1.14, 1.3, 0.36 }, { WHITE, 1, 2.2, 0.27 } } do
			local card = Light.card("slash")
			Forms.act(l[4], { card }, function(_, q)
				local go = out3(q * 2.2)
				local w = 15 * k * l[2] * (0.7 + 0.3 * go)
				-- высота картинки сжимается: мазок становится тоньше, а не бледнее
				Light.putCard(card, CF(from:Lerp(g + V(0, 1.6 * k, 0), 0.45 + 0.55 * go)) * pose, w, w * (1 - 0.8 * ss(0.25, 1, q)), l[1], ss(0.55, 1, q), l[3])
			end)
			slim = slim or card.bare
		end
		if slim then
			-- картинки не загрузились: тот же мазок гладкой формой
			Forms.blow("crescent", { core = WHITE, color = VIOLET, edge = INKY, life = 0.36, at = function(q)
				local w = 7 * k * (0.7 + 0.3 * out3(q * 2.2))
				return CF(from:Lerp(g + V(0, 1.6 * k, 0), 0.45 + 0.55 * out3(q * 2.2))) * pose * ANG(PI / 2, 0, 0), V(w, w * 0.6, w)
			end })
		end
		Light.flare(g + V(0, 0.8, 0), 6.5 * k, VIOLET, 0.24, { wait = 0.06 })
		Light.ripple(CF(g + V(0, 0.3, 0)), 1, s1.r * 1.25, 0.5 * k, WHITE, 0.4, { wait = 0.03 })
		kit.light(g + V(0, 3, 0), ORCHID, 26, 5, 0.5)
		sparks(g + V(0, 1, 0), 14, 26, 0.22)
		nudge(g, 0.6, 0.06, focus)

		-- по часам кадров, а не настоящим: в стоп-кадре всё стоит вместе
		local function when(t, fn)
			act(t, function() end, fn)
		end
		-- ЧЁРНАЯ ТОЧКА висит над целью, под ней вырастет меч. Бьём себе под ноги: место меча чуть дальше от камеры, чтобы не закрыть героя
		local flat = cam and flatDir(g - eye) or V(0, 0, -1)
		local across = V(-flat.Z, 0, flat.X)
		local spot, under = g, false
		local top = 11 * k
		if alive(rig) then
			local me = rig.frames.torso * Vector3.zero
			if V(me.X - g.X, 0, me.Z - g.Z).Magnitude < 4 then
				spot, under = V(me.X, g.Y, me.Z) + flat * 4, true
				top = math.max(top, me.Y - g.Y + 6 * rig.scale)
			end
		end
		top = math.max(5, math.min(top, kit.room(g + V(0, 1, 0), 30) - 1))
		local P = spot + V(0, top, 0)
		local high = P.Y
		-- в яме круг собирается уже, чтобы не резался о стены
		local function snug()
			return 1 - 0.42 * ss(1.5, 5, high - P.Y)
		end
		-- вещь у самой камеры меньше: не закрывает героя
		local function clear(pos, near, far)
			local now = workspace.CurrentCamera
			return now and math.clamp(((now.CFrame.Position - pos).Magnitude - near) / (far - near), 0, 1) or 1
		end
		-- и вещь на линии от камеры к герою тоже: 0 закрывает его, 1 в стороне
		local function open(pos)
			local now = workspace.CurrentCamera
			if not now or not alive(rig) then
				return 1
			end
			local a, b = now.CFrame.Position, rig.frames.torso * Vector3.zero
			local u = (pos - a):Dot(b - a) / (b - a):Dot(b - a)
			return u > 1.05 and 1 or ss(3, 6, (pos - a:Lerp(b, math.clamp(u, 0, 1))).Magnitude)
		end
		-- роем под собой: герой проваливается, и точка опускается за ним, иначе она уйдёт за верх экрана
		act(END, function(_, _, dt)
			if alive(rig) then
				local d = rig.frames.torso * Vector3.zero
				if V(d.X - g.X, 0, d.Z - g.Z).Magnitude < 7 then
					local want = math.max(d.Y + 5 * rig.scale, ground(P).Y + 7 * k)
					P = V(P.X, math.min(P.Y, P.Y + (want - P.Y) * math.min(1, dt * 5)), P.Z)
				end
			end
		end)
		local shut = S.LiftUp + S.Crush
		-- общий пульс: каждый вырванный камень толкает точку и меч. t: когда, p: где, n: сколько уже вырвано
		local beat = { t = -9, p = g, n = 0 }
		local soil = color:Lerp(WHITE, 0.1) -- чуть светлее земли: в темноте кратеры и камни должно быть видно

		-- 2. КАМЕННЫЙ МЕЧ. Всё живёт в его осях: остриё в нуле, тело вдоль +Z, длина 1. pose(t) отдаёт остриё с поворотом и длину
		local HEART = 0.75 -- где в гарде сидит чёрная точка
		local OVER = S.NeedleShut -- щелчок ножен: точка схлопнулась, держать камни больше нечему
		local DROP = END - 0.19 -- рука пошла вниз, меч за ней
		local PUSH = S.NeedlePush -- второй толчок: тяжесть вдавливает его по гарду
		local full = 15 * k
		local L, swell, base = full, 1, nil
		-- насколько вошёл в землю (доля длины), t от удара. Пробил на треть, земля его держит: отдача, дрожь. Чуть подался назад, и второй толчок по самую гарду
		local function depth(t)
			local d = 0.17 + 0.17 * out3(math.clamp(t / 0.06, 0, 1))
			d += t > 0 and 0.035 * math.exp(-t * 13) * math.sin(t * 46) or 0
			local p = t - (PUSH - END)
			d -= 0.03 * ss(-0.09, 0, p) * (p < 0 and 1 or 0)
			if p >= 0 then
				d += -0.03 + 0.215 * math.min(1, p / 0.07) ^ 1.6 + 0.018 * math.exp(-p * 14) * math.sin(p * 50)
			end
			return d
		end
		local function pose(t)
			local turn = 0.55 * (1 - ss(0.5, END - 0.25, t)) -- пока собирается, медленно поворачивается к камере широкой стороной
			local age = t - beat.t
			local jolt = t < END and age > 0 and math.exp(-age * 14) * math.sin(age * 60) * 0.012 or 0
			-- дрожит, как воткнутый нож: сильно после удара, чуть после толчка
			local ring = base and math.exp(-(t - END) * 7) * 0.075 * math.sin((t - END) * 52) + (t > PUSH and math.exp(-(t - PUSH) * 10) * 0.03 * math.sin((t - PUSH) * 60) or 0) or 0
			local side = across * math.cos(turn) + flat * math.sin(turn)
			local z = (UP + side * (jolt + ring)).Unit
			local x = (side - z * side:Dot(z)).Unit
			local cf = CFrame.fromMatrix(Vector3.zero, x, z:Cross(x), z)
			local L, tip = L * swell, nil
			if base then
				tip = base.p - z * L * depth(t - END)
			else
				tip = P - z * L * HEART
				-- последние камни ещё садятся, а он уже уходит вверх за рукой героя, замирает и рушится с разгоном
				tip += UP * 1.6 * k * ss(DROP - 0.26, DROP - 0.02, t)
				local fall = math.clamp((t - DROP) / (END - DROP), 0, 1) ^ 2.8
				tip = tip:Lerp(V(P.X, ground(P).Y, P.Z) - z * L * depth(0), fall)
			end
			return cf + tip, L
		end
		local function heart(t)
			local cf, l = pose(t)
			return t < 0.5 and P or cf * V(0, 0, l * HEART)
		end
		act(END, function(t, _, dt)
			-- меч висит остриём у самой земли: низко, значит, и меч короче
			local want = math.clamp((P.Y - ground(P).Y - 0.6) / HEART, 7 * k, full)
			L = t < 0.55 and want or L + (want - L) * math.min(1, dt * 6)
			-- в падении вырастает ещё: надвигается. Уйдёт глубоко, поэтому над землёй всё равно поместится. Под собой в шахте камера вплотную: там растёт меньше
			local big = under and 1.2 or math.clamp(1.4 * full / L, 1.4, 1.6)
			swell = 1 + (big - 1) * ss(DROP, END - 0.02, t)
		end)

		-- 3. КОЛЬЦА отрываются от земли и сжимаются вокруг точки, в конце рушатся вниз вместе с мечом
		local map = hoops(4)
		Forms.act(END, map, function(t)
			local up = out3(t / 0.45)
			-- меч вырос: кольца сползают на лезвие и сжимают его, а не перечёркивают точку
			local rest = P.Y - 0.4 * L * ss(0.6, S.NeedleAt, t)
			local y = g.Y + 0.22 + (rest - g.Y - 0.22) * up * up
			if t > DROP - 0.04 then
				-- давление идёт впереди меча
				y = rest + (g.Y + 0.4 - rest) * math.min(1, (t - DROP + 0.04) / 0.12) ^ 2
			end
			press(map, CF(P.X, y, P.Z), 6.6 * k * snug(), t * (1.2 + 0.7 * ss(S.NeedleAt, END, t)), 0.2 * k, 1)
		end)
		-- кометы света закручиваются в точку
		for i = 1, LOW and 6 or 14 do
			local a, d = i * 2.4 + 0.7, s1.r * rng:NextNumber(0.7, 1.5)
			local from2, spin, lift = g + V(math.cos(a) * d, 0.3, math.sin(a) * d), rng:NextNumber(1.8, 3.2), rng:NextNumber(-0.5, 0.35)
			local function path(u)
				u = math.clamp(u, 0, 1)
				local off = from2 - P
				local w = (1 - u) ^ 1.3
				return P + ANG(0, spin * u, 0) * V(off.X * w, 0, off.Z * w) + V(0, off.Y * (1 - u ^ (1.5 + lift)), 0)
			end
			local h = Light.line("solid", { bright = 2.2, n = 5 })
			Forms.act(0.62, { h }, function(_, q)
				local head = q * 1.35
				comet(h, path, math.clamp(head - 0.35 * (1 - q * 0.4), 0, 0.98), math.clamp(head, 0.01, 1), 0.15 * k, i % 3 == 0 and WHITE or i % 3 == 1 and ORCHID or LILAC, 0)
			end, 0.04 + 0.035 * (i % 9))
		end

		-- 4. ЧЁРНАЯ ТОЧКА: ровный чёрный шар с белой каймой и тонким поясом. Меч вырастает вокруг неё, она его сердце и падает вместе с ним
		local ball = take("ball", INKY, 0) -- настоящий шар, а не сетка: он круглый и там, где Mesh API выключен
		local rim, belt, swirl = Light.hoop("solid", { bright = 2.6 }), Light.hoop("solid", { bright = 1.6 }), Light.board("swirl", { bright = 1.5, z = -1 })
		local halo = Light.board("glow", { bright = 1, z = -1.5 })
		Forms.act(OVER, { { give = function()
			give("ball", ball)
		end }, rim, belt, swirl, halo }, function(t)
			local at, grown = heart(t), ss(0.7, 1.25, t)
			local r = 2.1 * k * ss(S.LiftUp * 0.5, shut - 0.1, t) * (1 + 0.08 * math.sin(t * 9))
			-- каждый вырванный камень проходит через неё: глотнула и чуть подросла
			r *= 1 + 0.2 * math.exp(-math.max(0, t - beat.t) * 11) * (t > beat.t and 1 or 0)
			r += (L * swell * 0.079 - r) * 0.96 * grown -- между ней и каменным ободом остаётся светлая щель
			r *= 0.5 + 0.5 * clear(at, 7, 15)
			-- меч стоит, она ещё раз раздувается и схлопывается
			local die = ss(OVER - 0.16, OVER, t)
			r *= (1 + 0.35 * ss(OVER - 0.3, OVER - 0.16, t)) * (1 - 0.95 * die)
			ball.Size, ball.CFrame = Vector3.one * math.max(0.05, r * 2), CF(at)
			local now = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or eye
			local to = now - at
			Light.putHoop(rim, CFrame.lookAt(at, now) * ANG(PI / 2, 0, 0), r * 1.03, 0.13 * k + 0.05, WHITE, 0)
			Light.putHoop(belt, CF(at) * ANG(0.35, 0, 0.3) * ANG(0, t * 6, 0), r * 2.1, 0.09 * k, ORCHID, math.max(die, grown), 0.8) -- дальше вместо него гарда
			Light.show(swirl, at - to.Unit * r, r * 5.2, VIOLET, 0.15 + 0.85 * die, -t * 7)
			Light.show(halo, at, (3 + r * 5) * (1 + 4.8 * die * (1 - die)), VIOLET:Lerp(LILAC, die), 0.45, 0)
			Fx.keepGlow(0.3, at)
			if focus and t < shut then
				Cine.squeeze(0.55 * ss(S.LiftUp - 0.05, S.LiftUp + S.Crush * 0.8, t))
			end
		end)
		when(shut - 0.06, function()
			Fx.heroSound(heroId, "c1", g)
			Light.flare(P, 4.5 * k, VIOLET, 0.2, { long = 0.8 })
		end)
		-- щелчок ножен: блик у руки, и меч рассыпается
		when(OVER - 0.02, function()
			if alive(rig) then
				Light.flare(hand(rig, "L", 1.6), 4 * rig.scale, VIOLET, 0.24, { long = 0.7 })
				Fx.heroSound(heroId, "e4", rig.feetAt, 1.25)
			end
		end)

		-- 5. СВЕТОВОЕ ЛЕЗВИЕ стекает из точки вниз первым, камни садятся на него. Готов: по краю пробегает белый контур, щели вспыхивают
		local core, edge = hold("bladecore1", ORCHID), hold("swordrim1", WHITE)
		local grow0, ready = 0.72, DROP + 0.02
		Forms.act(OVER + 0.1, { core, edge }, function(t)
			local cf, l = pose(t)
			local q = ss(grow0, S.NeedleAt + 0.42, t)
			local bye = ss(OVER - 0.04, OVER + 0.08, t)
			local lit = math.exp(-math.abs(t - ready) * 9) + math.exp(-math.max(0, t - END) * 5) * (t > END and 1 or 0)
			Forms.put(core, q > 0.01 and cf * CF(0, 0, l * 0.618) or HIDE, V(l * (0.55 + 0.45 * q), l * (1 - 0.8 * bye), l * math.max(0.02, q)))
			Forms.paint(core, VIOLET:Lerp(ORCHID, 0.6):Lerp(WHITE, math.min(1, lit)))
			Forms.fade(core, bye)
			local show = t > ready - 0.02
			Forms.put(edge, show and cf or HIDE, V(l, l, l))
			Forms.paint(edge, WHITE:Lerp(ORCHID, ss(END + 0.1, OVER, t)))
			Forms.fade(edge, bye)
		end)
		when(ready, function()
			local at = heart(ready)
			Light.flare(at, 6 * k, VIOLET, 0.18, { long = 1.2 })
			-- след падения: свет тянется за рукоятью
			local wake = { Light.line("glow", { bright = 1.5, z = -0.4 }), Light.line("solid", { bright = 1.8 }) }
			local cf0, l0 = pose(ready)
			local top0 = cf0 * V(0, 0, l0)
			Forms.act(0.34, wake, function(t)
				local cf, l = pose(math.min(ready + t, END + 1))
				local head, thin = cf * V(0, 0, l * 0.98), 1 - ss(0.16, 0.34, t)
				Light.put(wake[1], head, top0 + UP * 5 * k, 3.4 * k * thin, 0.2, VIOLET, 0.15, 1)
				Light.put(wake[2], head, top0 + UP * 9 * k, 0.5 * k * thin, 0, WHITE, 0, 1)
			end)
		end)

		-- 6. КАМНИ. Каждый летит из своей ямы спиралью и встаёт на своё место в мече. Первые девять это блоки, разбитые взмахом: рукоять и гарда.
		-- Дальше на каждый удар скилла один вырванный камень: лезвие растёт от гарды к острию
		local dark = soil:Lerp(NIGHT, 0.2)
		-- float: за сколько секунд до рывка он уже выполз из земли и дрожит в воздухе
		local function stone(i, from0, rip, lock, hit, float)
			local at0 = rip - (float or 0)
			local bed
			local h = hold("stone" .. i, dark, mat)
			local slot = V(SLOTS[i][1], SLOTS[i][2], SLOTS[i][3])
			local spin, tumble = rng:NextNumber(2.2, 3.4), rng:NextUnitVector() * rng:NextNumber(2, 4)
			-- сердце погасло: сначала рассыпается гарда, потом рукоять и лезвие сверху вниз
			local drop = OVER + 0.02 + 0.3 * (i <= 9 and rng:NextNumber(0, 0.3) or (0.62 - slot.Z) / 0.62) + rng:NextNumber(0, 0.05)
			local v, w, at, turn, floor
			Forms.act(drop + 0.75 - at0, { h }, function(t0, _, dt)
				local t = t0 + at0
				local cf, l = pose(t)
				if t >= drop then
					-- отвалился: падает камнем, кувыркается, у земли раскалывается
					if not v then
						local c = cf * CF(slot * l)
						at, turn = c.Position, c.Rotation
						if at.Y < ground(P).Y - 0.2 then
							return true -- этот кусок клинка в земле, там и остался
						end
						local a = rng:NextNumber(0, TAU)
						v, w = V(math.cos(a) * 5, rng:NextNumber(0, 5), math.sin(a) * 5), rng:NextUnitVector() * rng:NextNumber(2, 6)
					end
					v -= V(0, 85 * dt, 0)
					at += v * dt
					turn = ANG(w.X * dt, w.Y * dt, w.Z * dt) * turn
					floor = ground(at + V(0, 1, 0)).Y
					if at.Y < floor + 0.3 then
						local p = V(at.X, floor, at.Z)
						for _ = 1, many(3) do
							local a = rng:NextNumber(0, TAU)
							fling(p + V(0, 0.4, 0), V(math.cos(a) * 9, rng:NextNumber(9, 19), math.sin(a) * 9), k * rng:NextNumber(0.3, 0.65), soil, mat, { floor = floor, life = rng:NextNumber(0.5, 0.8), g = 95 })
						end
						if i % 4 == 0 then
							dust(p + V(0, 0.6, 0), 2, 1.6, 1)
						end
						Fx.addShake(0.12, p)
						return true
					end
					Forms.put(h, CF(at) * turn, V(l, l, l))
					Forms.paint(h, dark)
					return
				end
				if t < rip then
					bed = bed or ground(from0)
					local e = t0 / float
					local p = bed + V(0, (2.6 * out3(e) + 0.12 * math.sin(t * 40 + i)) * k, 0)
					from0 = p
					local z = l * 1.75 * math.min(1, e * 3) * (0.2 + 0.8 * clear(p, 6, 13)) * open(p)
					Forms.put(h, z > 0.5 and ANG(tumble.X * (1 + 0.3 * e), tumble.Y * (1 + 0.3 * e), tumble.Z) + p or HIDE, V(z, z, z))
					Forms.paint(h, soil:Lerp(LILAC, 0.3 + 0.35 * e))
					return
				end
				local q = math.clamp((t - rip) / (lock - rip), 0, 1)
				local goal = cf * CF(slot * l)
				if q < 1 then
					local start = from0
					local off = start - goal.Position
					local pull = (1 - q ^ 1.6) ^ 1.15
					local p = goal.Position + ANG(0, spin * q * (hit and 0.7 or 1), 0) * V(off.X * pull, 0, off.Z * pull) + V(0, off.Y * (1 - out3(q * (hit and 1.1 or 0.9))), 0)
					local z = l * (hit and 1.75 - 0.75 * q or 1.45 - 0.45 * q) * (hit and 1 or math.min(1, t0 / 0.1)) * (0.2 + 0.8 * clear(p, 6, 13)) * open(p)
					local loose = 1 - ss(0.45, 1, q)
					Forms.put(h, z > 0.5 and (goal - goal.Position) * ANG(tumble.X * loose, tumble.Y * loose, tumble.Z * loose) + p or HIDE, V(z, z, z))
					Forms.paint(h, soil:Lerp(LILAC, 0.3 + (hit and 0.35 * (1 - q) or 0)))
				else
					if not turn then
						-- встал на место: щелчок света по стыку
						turn = true
						beat.t, beat.p = t, goal.Position
						if not LOW or i % 2 == 0 then
							Light.flare(goal.Position, 2.6 * k, VIOLET, 0.12)
						end
						if i % 3 == 0 then
							Fx.heroSound(heroId, "j1", goal.Position, 0.9 + 0.02 * i)
						end
					end
					local z = l * (1 + 0.1 * math.exp(-(t - lock) * 22))
					Forms.put(h, goal, V(z, z, z))
					Forms.paint(h, dark:Lerp(WHITE, 0.8 * math.exp(-(t - lock) * 14)):Lerp(LILAC, t > END and 0.45 * math.exp(-(t - END) * 6) or 0))
				end
			end, at0)
		end
		for i = 1, 9 do
			local x, z = (i - 1) % 3 - 1, math.floor((i - 1) / 3) - 1
			stone(i, g + V(x, 0, z) * S.Cell * 0.9 + V(0, -0.5, 0), 0.03 + 0.02 * i, 0.58 + 0.062 * i)
		end
		for i, s in pins do
			local early = i / #pins
			stone(math.min(22, 9 + i), s.a, s.t, s.t + 0.26 - 0.18 * early, true, 0.36 - 0.1 * early)
			when(s.t, function()
				-- земля лопается: кратер, ёж из лучей, камень рвётся вверх
				local at = s.a
				if alive(rig) then
					local me = rig.frames.root * Vector3.zero
					local d = V(at.X - me.X, 0, at.Z - me.Z)
					if d.Magnitude < 2.6 then
						at = V(me.X, at.Y, me.Z) + (d.Magnitude > 0.2 and d.Unit or flat) * 2.6
					end
				end
				local to = ground(at)
				local wide = (i % 2 == 0 and 1.75 or 2.1) * k
				crater(to, wide, END - s.t + 1.05 + 0.04 * (i % 4), soil, mat, { dawn = color })
				pop(to + V(0, 0.2, 0), wide * 1.4, { cubes = 3, soil = soil, mat = mat, ring = i % 2 == 0 and WHITE or ORCHID })
				-- тяга: мягкая фиолетовая струя от ямы к точке
				local pull = Light.line("glow", { bright = 1.2, z = -0.3 })
				Forms.act(0.26, { pull }, function(_, q)
					local w = 1.7 * k * (1 - q)
					Light.put(pull, to, heart(s.t), w, w * 0.4, VIOLET:Lerp(ORCHID, 0.4), 0.35, 0.6)
				end)
				if not LOW or i % 3 == 0 then
					kit.light(to + V(0, 1.5, 0), ORCHID, 18, 7, 0.26)
				end
				beat.n += 1
				Fx.addShake(0.2, to)
				Fx.addGlow(0.15, to)
				if i % 3 == 1 then
					Fx.heroSound(heroId, "n1", to, 0.9 + 0.02 * i)
				end
			end)
		end

		-- 7. УДАР: меч вошёл в землю, вокруг всё проседает под его тяжестью
		when(END, function()
			local to = ground(P)
			base = lie(to, 1.5)
			local up = to + V(0, 1.2, 0)
			Light.flare(up, 7 * k, VIOLET, 0.2)
			Light.ripple(CF(V(to.X, g.Y + 0.4, to.Z)), 1.5, last.r * 2.5, 0.65 * k, WHITE, 0.5)
			Light.ripple(CF(V(to.X, g.Y + 0.7, to.Z)), 1, last.r * 1.7, 0.42 * k, ORCHID, 0.6, { wait = 0.07 })
			-- тяжесть рушится сверху: отвесные линии бьют в землю по всей зоне
			for j = 1, LOW and 5 or 14 do
				local a, d = j * 2.4, last.r * 1.75 * math.sqrt((j - 0.5) / 14)
				local at, streak = V(to.X + math.cos(a) * d, to.Y, to.Z + math.sin(a) * d), Light.line("solid", { bright = 1.8 })
				Forms.act(0.2, { streak }, function(_, q)
					local y = 20 * k * (1 - q * 1.35)
					local foot = math.max(0, y)
					Light.put(streak, at + V(0, foot + 9 * k * (1 - q), 0), at + V(0, foot, 0), 0.02, 0.2 * k, j % 3 == 0 and WHITE or ORCHID, 0.6, 0)
				end, 0.012 * (j % 5))
			end
			-- столб света за мечом: силуэт читается на нём
			local back2 = to + flat * 2.5 * k
			local shine, jet = Light.line("glow", { bright = 2 }), Light.line("glow", { bright = 1.4, z = -0.5 })
			Forms.act(0.42, { shine, jet }, function(_, q)
				local w, tall = (1 - q) ^ 1.7, 34 * k
				Light.put(jet, back2 - V(0, 9, 0), back2 + V(0, tall, 0), 11 * k * w, 11 * k * w, VIOLET, 0.1)
				Light.put(shine, back2 - V(0, 6, 0), back2 + V(0, tall, 0), 4.2 * k * w, 4.2 * k * w, WHITE, 0)
			end)
			local wash = Light.card("soft_glow")
			Forms.act(0.5, { wash }, function(_, q)
				local r = last.r * (1.6 + 2.6 * out3(q))
				Light.putCard(wash, CF(V(to.X, g.Y + 0.5, to.Z)) * Light.FLAT, r * 2, r * 2, VIOLET, 0.3 + 0.7 * q, 1.1)
			end)
			-- большой кратер: вал выше героя, трещины до края зоны
			crater(to, 4.6 * k, 1.75, soil, mat, { big = true, tall = 0.85, reach = 2.1, dawn = color })
			pop(up, 6.5 * k, { cubes = 0, life = 0.34, high = 2 })
			burstRocks(to, 20, 34, 0.75 * k, { color = soil, mat = mat, life = 1.1, r = 3 * k })
			sparks(up, LOW and 10 or 34, 44, 0.24)
			kit.light(to + V(0, 4, 0), LILAC, 40, 8, 0.6)
			nudge(to, 0.95, 0.09, focus)
			Fx.heroSound(heroId, "x1", to)
		end)
		-- ВТОРОЙ ТОЛЧОК: тяжесть падает на рукоять и вдавливает меч по гарду. Земля вокруг проседает ещё раз, из щели бьёт свет и камни
		when(PUSH - 0.05, function()
			-- кольцо давления рушится сверху по мечу
			local press1 = { Light.hoop("solid", { bright = 2 }), Light.hoop("solid", { bright = 1.4 }) }
			Forms.act(0.13, press1, function(t, q)
				local cf, l = pose(PUSH - 0.05 + t)
				local top1, foot = cf * V(0, 0, l * 1.05) + UP * 3 * k, base and base.p + V(0, 0.4, 0) or g
				for i, h in press1 do
					local y = math.clamp(q * 1.25 - 0.18 * (i - 1), 0, 1) ^ 1.5
					Light.putHoop(h, CF(top1:Lerp(foot, y)), (1.6 + 2.6 * y) * k, 0.3 * k, i == 1 and WHITE or ORCHID, 0)
				end
			end)
		end)
		when(PUSH + 0.05, function()
			local to = base and base.p or ground(P)
			Light.flare(to + V(0, 1, 0), 6 * k, VIOLET, 0.18)
			Light.ripple(CF(V(to.X, g.Y + 0.5, to.Z)), 1, last.r * 2, 0.5 * k, WHITE, 0.4)
			-- трещины бегут дальше, земля у клинка встаёт дыбом
			Forms.cracks(to, LOW and 5 or 9, last.r * 1.9, 1.2, NIGHT, ORCHID)
			for i = 1, LOW and 5 or 9 do
				local a = i / (LOW and 5 or 9) * TAU + rng:NextNumber(-0.2, 0.2)
				local out = V(math.cos(a), 0, math.sin(a))
				fling(to + out * 1.4 * k + V(0, 0.4, 0), out * rng:NextNumber(10, 17) + V(0, rng:NextNumber(24, 40), 0), k * rng:NextNumber(0.7, 1.3), soil, mat, { floor = to.Y, life = rng:NextNumber(0.7, 0.95), g = 95 })
			end
			dust(to + V(0, 0.8, 0), LOW and 4 or 10, 3 * k, 1.4)
			sparks(to + V(0, 1, 0), LOW and 8 or 20, 36, 0.2)
			kit.light(to + V(0, 3, 0), ORCHID, 30, 7, 0.3)
			nudge(to, 0.6, 0.05, focus)
			Fx.heroSound(heroId, "p1", to)
		end)
		-- земля сдаётся ещё до касания: меч падает, а под ним уже всё просело
		when(DROP, function()
			local to = ground(P)
			sag(V(g.X, to.Y > g.Y - 3 and to.Y or g.Y, g.Z), 2, LOW and 1 or 2, 2, alive(rig) and rig.frames.root * Vector3.zero or nil, END - DROP, PUSH + 0.04 - END)
		end)
		-- 8. ТОЧКА СХЛОПНУЛАСЬ: вспышка в гарде, и меч снова просто камни
		when(OVER - 0.02, function()
			local at = heart(OVER - 0.02)
			Light.flare(at, 6 * k, VIOLET, 0.2, { long = 0.8 })
			Light.ripple(CF(at), 0.5, 5 * k, 0.22 * k, ORCHID, 0.3)
			motes(at, LOW and 2 or 8)
			Fx.heroSound(heroId, "c1", at, 1.2)
		end)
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
		if focus and not lite and kind ~= "needles" then
			Cine.dim(1, math.max(0.55, wind))
		end
		if kind == "needles" then
			needlesReady(rig, s, wind, heroId, feet, k, focus and not lite)
		elseif kind == "shoal" then
			local g = ground(s.a)
			hover(g, s.r, wind + 0.15, 16, 1.8)
			local d1 = hold("disk1", VIOLET)
			Forms.act(wind, { d1 }, function(t, q)
				local r = s.r * (1.5 - 0.7 * q)
				Forms.put(d1, CF(g + V(0, 0.25, 0)) * ANG(0, -t * 5, 0), V(r, 1.8, r))
			end)
			act(wind, function(t)
				if focus then
					Cine.squeeze(0.5 * t / wind)
				end
			end)
		elseif kind == "skerry" then
			hover(feet, 5 * k, wind, 18, 1.6)
			Forms.cracks(feet, 9, 4.6 * k, 1.8, NIGHT, VIOLET)
			local d1 = hold("disk1", VIOLET)
			Forms.act(wind, { d1 }, function(t, q)
				local r = (7 - 3.2 * q) * k
				Forms.put(d1, CF(feet + V(0, 0.25, 0)) * ANG(0, -t * 6, 0), V(r, 1.8, r))
			end)
		elseif not lite then
			-- MOONFALL: тишина перед первым шагом
			hover(feet, 9 * k, wind + 2.6, 26, 2.2)
			implode(feet + V(0, 2.5 * k, 0), 11 * k, wind, 26)
			dome(feet + V(0, 2 * k, 0), 12 * k, 0.8, wind, VIOLET, { tr = 0.4 })
		end
	end

	---------------------------------------------------------------------------
	-- УДАРЫ
	-- UNDERTOW THROW. Главная картинка: рядом с героем из глыб слипается тёмная планета с поясом обломков. Лёгкий жест, и она рушится, сминая землю внутрь
	local function shoal(shapes, c, heroId, focus)
		local s, b = shapes[1], shapes[2]
		local rig = c and c.rig
		local g = ground(s.a)
		local k = math.clamp(b.r / 7.5, 0.8, 2)
		local color, mat = kit.stuff(g)
		crumple(g, s.r, 1.6 * k, 1.3)
		Forms.cracks(g, 7, s.r, 1.8, NIGHT, VIOLET)
		feel(g, 0.6, 0.05, focus)
		local HOLD, FLY = b.go or S.ShoalHold, b.t - (b.go or S.ShoalHold)
		local SIZE = 7 * k
		-- выше плеча и сбоку от взгляда камеры: героя видно. В тесной шахте ближе и ниже
		local side, up
		local function where()
			if not alive(rig) then
				return s.a + V(0, 9, 0)
			end
			local me = rig.frames.torso * Vector3.zero
			if not side then
				local cam = workspace.CurrentCamera
				local right = cam and focus and cam.CFrame.RightVector or rig.frames.root.RightVector
				side = flatDir(right)
				up = math.clamp(kit.room(me + side * 2, 14) - SIZE * 0.55, 3.2, 6.8 * k)
			end
			return me + side * 4.6 * k + V(0, up, 0)
		end
		-- глыбы вырываются из земли и по дуге врезаются в ком
		local n = LOW and 10 or 26
		for i = 1, n do
			local a, d = i * 2.4, s.r * math.sqrt(i / n)
			local from = ground(g + V(math.cos(a) * d, 0, math.sin(a) * d))
			local go = (HOLD - 0.42) * i / n * rng:NextNumber(0.7, 1)
			local size, fly = rng:NextNumber(1, 2.4) * k, 0.34
			local h = hold("rock" .. (i % 3 + 1), color:Lerp(NIGHT, rng:NextNumber(0.05, 0.4)), mat)
			local spin, bend = rng:NextUnitVector() * 7, rng:NextNumber(2, 5) * (i % 2 == 0 and 1 or -1)
			Forms.act(go + fly, { h }, function(t)
				local lift = V(0, 2.2 * out3(t / math.max(0.12, go)), 0)
				local f = math.clamp((t - go) / fly, 0, 1)
				local to = where()
				local e = f * f
				local way = to - from
				local across = way:Cross(UP)
				across = across.Magnitude > 0.1 and across.Unit or Vector3.xAxis
				local p = (from + lift):Lerp(to, e) + across * bend * math.sin(e * PI)
				local z = size * (1 - 0.35 * e)
				Forms.put(h, CF(p) * ANG(spin.X * t, spin.Y * t, spin.Z * t), V(z, z, z))
				if f >= 1 and not LOW and i % 3 == 0 then
					sparks(to + (p - to) * 0.4, 3, 12, 0.3)
				end
			end)
		end
		for i = 0, 2 do
			task.delay(0.12 + 0.2 * i, function()
				Fx.heroSound(heroId, "g2", g, 1.1 - 0.13 * i)
			end)
		end
		-- планета: чёрное ядро, глыбы, щели светятся; пояс обломков и тонкий диск света
		local world, core, belt, disk, disk2 = hold("world1", color:Lerp(NIGHT, 0.6), mat), hold("ball1", VIOLET), hold("belt1", color:Lerp(NIGHT, 0.4), mat), hold("disk1", WHITE), not LOW and hold("disk2", ORCHID) or nil
		local from, land, last
		Forms.act(b.t, { world, core, belt, disk, disk2 }, function(t)
			local pos, z, squash, dir = nil, SIZE, 1, nil
			if t < HOLD then
				-- растёт толчками: глыба прилипла, ком вздрогнул
				local f = math.clamp((t - 0.14) / (HOLD - 0.26), 0, 1)
				local step = (math.floor(f * 5) + Forms.over(f * 5 % 1)) / 5
				z = SIZE * math.max(0.02, math.min(1.04, 0.1 + 0.9 * math.min(1.02, step)))
				if t < 0.12 then
					z = 0.02
				end
				-- перед броском качнулась назад
				local ready = ss(HOLD - 0.14, HOLD, t)
				from = where() + V(0, 0.9 * ready, 0) + rng:NextUnitVector() * 0.05
				pos = from
				if focus then
					Cine.squeeze(0.5 * ss(0, HOLD, t) * (1 - ss(HOLD - 0.08, HOLD, t)))
				end
			else
				if not land then
					-- прицел запоминается в момент броска
					local aim = rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or b.a
					land = ground(aim)
					Fx.heroSound(heroId, "k2", from)
					if alive(rig) then
						Forms.glint(hand(rig, "R", 1.9), 2.4 * rig.scale, WHITE, 0.12)
					end
					if focus then
						Cine.punch(6)
					end
				end
				local f = math.min(1, (t - HOLD) / FLY)
				pos = from:Lerp(land + V(0, z * 0.2, 0), f * f * 0.6 + f * 0.4)
				dir = (land - from).Magnitude > 0.1 and (land - from).Unit or DOWN
				squash = 1 + 0.35 * f
			end
			local cf = CF(pos) * ANG(0.3, t * 1.6, 0.2)
			if dir then
				cf = kit.look(pos, dir)
			end
			Forms.put(world, cf, V(z, z, z * squash))
			Forms.put(core, cf, V(z, z, z * squash) * (0.95 + 0.03 * math.sin(t * 27)))
			Forms.paint(core, VIOLET:Lerp(WHITE, dir and 0.6 or 0.12 + 0.12 * math.sin(t * 19)))
			local tilt = CF(pos) * ANG(0.35, 0, -0.38)
			local open = ss(0.3, HOLD, t)
			Forms.put(belt, tilt * ANG(0, -t * 4.5, 0), V(z * 0.98, z, z * 0.98) * (1.5 - 0.5 * open) * math.max(0.02, open))
			Forms.put(disk, tilt * ANG(0, -t * 8, 0), V(z * 0.76, z * 0.9, z * 0.76) * math.max(0.02, open))
			if disk2 then
				Forms.put(disk2, tilt * ANG(0, t * 5, 0), V(z * 1.24, z * 1.3, z * 1.24) * math.max(0.02, open))
			end
			if dir and last and not LOW then
				-- сзади рвутся камни из пояса
				Forms.fling("rock" .. rng:NextInteger(1, 3), pos + rng:NextUnitVector() * z * 0.5, (last - pos) * 4 + rng:NextUnitVector() * 6, rng:NextNumber(0.5, 1.1) * k, color:Lerp(NIGHT, 0.4), { mat = mat, g = 40, life = 0.7 })
			end
			last = pos
			Fx.keepGlow(0.2, pos)
		end)
		task.delay(b.t, function()
			-- удар: сначала всё внутрь, через миг наружу
			local at = land or ground(b.a)
			local base = crumple(at, b.r * 1.02, 3.6 * k, 2.4)
			hole(0.3, function(t)
				return base.p + V(0, 1.2 * k, 0), 3.4 * k * (1 - ss(0.05, 0.28, t)) + 0.05
			end)
			Forms.glint(at + V(0, 1.5, 0), b.r * 1.6, LILAC, 0.12)
			feel(at, 0.9, 0.1, focus)
			Fx.heroSound(heroId, "h2", at)
			task.delay(0.26, function()
				local p = base.p
				Forms.glint(p + V(0, 2, 0), b.r * 3, WHITE, 0.16)
				shaft(base, 2.4 * k, 26 * k, 0.55)
				wave(base, b.r * 0.3, b.r * 1.35, 3.6 * k, 0.6)
				debris(p, 24, 38, 2.1 * k)
				Forms.cracks(p, 11, b.r * 1.3, 2.6, NIGHT, VIOLET)
				dust(p + V(0, 1.4, 0), 12 * k, 2.4 * k, 1.8)
				kit.light(p + V(0, 3, 0), VIOLET, 40 * k, 6, 0.5)
				feel(p, 1, 0, focus)
			end)
		end)
	end

	local function skerry(shapes, c, heroId, focus)
		if c and c.noRide then
			return
		end
		local s, land = shapes[1], shapes[2]
		local rig = c and c.rig
		local g = ground(s.a)
		-- земля рвётся: яма, комья с корнями, пыль столбом
		local base = crumple(g, s.r * 0.72, 2.6, 2.4)
		wave(base, s.r * 0.4, s.r * 1.25, 2.6, 0.5)
		debris(g, 22, 32, 1.5)
		Forms.cracks(g, 10, s.r * 1.4, 3, NIGHT, VIOLET)
		for i = 1, LOW and 3 or 8 do
			local a = i * 0.785
			Forms.puff(g + V(math.cos(a) * 3, 0.8, math.sin(a) * 3), V(math.cos(a) * 9, 7, math.sin(a) * 9), rng:NextNumber(1.8, 2.8), i % 2 == 0 and DUST or hex("B0A088"), { life = rng:NextNumber(0.7, 1.1), up = 3 })
		end
		dust(g + V(0, 1.5, 0), 12, 2.6, 2)
		feel(g, 0.85, 0.05, focus)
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
