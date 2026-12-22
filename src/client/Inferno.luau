-- ФОРМЫ ОГНЯ для Rukko: огненный разрез за ногой, венец языков, лотос, столб, разлом в земле, крылья, силуэты.
-- Всё собрано из вытянутых неоновых шаров: концы сходят на нет, стыков не видно. Детали из пула.
-- Движение: быстро вырастает, чуть зависает, медленно тает и рвётся шумом.
-- pal: свои цвета (Brannok): core, gold, coral, crim, wine. Drop: разлом падает вместе с землёй
return function(part, kit, pal, Drop)
	local Inferno = {}
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON = Enum.Material.Neon
	local CORE, GOLD, CORAL, CRIM, WINE = hex("FFF0B8"), hex("FFC23D"), hex("FF7A4D"), hex("C2183F"), hex("5E0F2E")
	if pal then
		CORE, GOLD, CORAL, CRIM, WINE = pal.core, pal.gold, pal.coral, pal.crim, pal.wine
	end
	local LOW = kit.QUALITY < 1
	local HIDE = CF(0, 1e4, 0)
	local PI, TAU = math.pi, math.pi * 2

	local pool = {}
	local function take(color)
		local q = table.remove(pool)
		if not q then
			q = part(Vector3.one, HIDE, color, 1, nil, NEON)
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = q
		end
		q.Color, q.Transparency = color, 1
		return q
	end
	local function give(q)
		q.Transparency, q.CFrame = 1, HIDE
		if #pool < 260 then
			table.insert(pool, q)
		else
			q:Destroy()
		end
	end
	local function n1(a, b)
		return math.clamp(math.noise(a + 0.37, b, 0.61) * 1.8, -1, 1)
	end
	local function out3(k)
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end
	-- вылетает чуть дальше цели и возвращается
	local function back(k)
		k = math.clamp(k, 0, 1) - 1
		return 1 + 2.4 * k ^ 3 + 1.4 * k ^ 2
	end

	---------------------------------------------------------------------------
	-- РАЗРЕЗ: дуга в плоскости XY у cf. Голова бежит от a0 к a1, хвост рвётся и тает
	-- o: cf, r, a0, a1, grow, life, thick, delay, cols
	local ARC = { { CRIM, 1.0, 1.0, 0.35 }, { CORAL, 0.9, 0.62, 0.1 }, { CORE, 0.82, 0.26, 0 } } -- цвет, радиус, толщина, прозрачность
	local THIN = { ARC[2], ARC[3] }
	local arcs = {}
	function Inferno.arc(o)
		local n = math.ceil((LOW and 9 or 16) * math.clamp(math.abs(o.a1 - o.a0) / PI, 0.5, 1.6))
		o.t, o.parts, o.n, o.seed = -(o.delay or 0), {}, n, rng:NextNumber(0, 50)
		for li, L in o.cols or ARC do
			for i = 1, n do
				table.insert(o.parts, { q = take(L[1]), u = (i - 0.5) / n, L = L, li = li })
			end
		end
		table.insert(arcs, o)
	end
	local function stepArcs(dt)
		for i = #arcs, 1, -1 do
			local o = arcs[i]
			o.t += dt
			if o.t >= o.life then
				table.remove(arcs, i)
				for _, e in o.parts do
					give(e.q)
				end
				continue
			end
			if o.t < 0 then
				continue
			end
			local head = out3(o.t / o.grow)
			local k = math.clamp((o.t - o.grow * 0.6) / (o.life - o.grow * 0.6), 0, 1)
			local step = math.abs(o.a1 - o.a0) / o.n
			for _, e in o.parts do
				local u = e.u
				if u > head then
					continue
				end
				-- толще к голове: след как у запятой
				local prof = math.sin(math.min(1, u * 1.04) * PI) ^ 0.6 * (0.45 + 0.75 * u)
				local eat = math.clamp(k * 1.5 - u * 0.5 + n1(o.seed + u * 6, e.li + o.t * 2) * 0.22 * k, 0, 1)
				local w = o.thick * e.L[3] * prof * (1 - eat)
				local r = o.r * (1 + 0.16 * k) + (e.L[2] - 0.9) * o.thick + n1(o.seed + u * 4, o.t * 3) * o.thick * 0.3 * k
				local a = o.a0 + (o.a1 - o.a0) * u
				e.q.Size = V(math.max(0.05, w), step * r * 2.1, math.max(0.05, o.thick * prof * (1 - eat) * (0.16 + 0.1 * e.li)))
				e.q.CFrame = o.cf * CF(math.cos(a) * r, math.sin(a) * r, 0) * ANG(0, 0, a)
				e.q.Transparency = 1 - (1 - e.L[4]) * (1 - eat ^ 1.6)
			end
		end
	end

	---------------------------------------------------------------------------
	-- ЛИСТ огня: вытянутый язык, который движется от c0 к c1. Из листов собраны венец, лотос, столб и разлом
	-- o: c0, c1 (основание, рост вверх по Y), w, h, color, tr, delay, grow, life, over (true = с перелётом)
	local leaves = {}
	local function leaf(o)
		o.q, o.t, o.seed = take(o.color), -(o.delay or 0), rng:NextNumber(0, 50)
		table.insert(leaves, o)
	end
	local function stepLeaves(dt)
		for i = #leaves, 1, -1 do
			local o = leaves[i]
			o.t += dt
			if o.t >= o.life then
				leaves[i] = leaves[#leaves]
				leaves[#leaves] = nil
				give(o.q)
				continue
			end
			if o.t < 0 then
				continue
			end
			local g = (o.over and back or out3)(o.t / o.grow)
			local k = math.clamp((o.t - o.grow) / (o.life - o.grow), 0, 1)
			local h = o.h * math.max(0.02, g) * (1 - 0.45 * k * k) * (1 + 0.1 * n1(o.seed, o.t * 6))
			local w = o.w * (0.4 + 0.6 * math.min(1, g)) * (1 - 0.75 * k)
			o.q.Size = V(w, math.max(0.05, h), w * (o.flat or 0.45) * (o.deep or 1))
			o.q.CFrame = o.c0:Lerp(o.c1, math.clamp(g, 0, 1)) * ANG(n1(o.seed + 9, o.t * 3) * 0.12, 0, n1(o.seed + 19, o.t * 3) * 0.12) * CF(0, h * 0.46 + (o.rise or 0) * k, 0)
			o.q.Transparency = 1 - (1 - (o.tr or 0)) * (1 - k ^ 1.7)
		end
	end
	-- язык из трёх слоёв
	local LAYERS = { { CRIM, 1.2, 1.12, 0.4, 0.7 }, { CORAL, 0.8, 1, 0.08, 1.35 }, { CORE, 0.4, 0.68, 0, 3.4 } }
	local function blade(o)
		for li, L in LAYERS do
			if (LOW or o.lite) and li == 1 then
				continue
			end
			local v = table.clone(o)
			v.color, v.w, v.h, v.tr = o.color and li == 2 and o.color or L[1], o.w * L[2], o.h * L[3], L[4]
			-- светлые слои выпуклее тёмных, поэтому золото видно с обеих сторон
			v.deep = L[5]
			leaf(v)
		end
	end

	-- ВЕНЕЦ: языки вырываются по кругу наружу, волной
	function Inferno.crown(pos, r, h, o)
		o = o or {}
		local n = LOW and 8 or o.n or 14
		for i = 1, n do
			local a = i / n * TAU + rng:NextNumber(-0.12, 0.12)
			local tall = i % 2 == 0 and 1 or 0.62
			local at = CF(pos) * ANG(0, a, 0)
			blade({ c0 = at * CF(0, 0, -r * 0.45) * ANG(-0.25, 0, 0), c1 = at * CF(0, 0, -r) * ANG(-(o.lean or 0.7), 0, 0), lite = o.lite, w = h * 0.3, h = h * tall * rng:NextNumber(0.85, 1.15), delay = (o.delay or 0) + rng:NextNumber(0, 0.07), grow = 0.16, life = (o.life or 0.75) * rng:NextNumber(0.85, 1.1), over = true })
		end
	end
	-- ЛОТОС: три ряда лепестков раскрываются один за другим
	function Inferno.lotus(pos, r)
		for row, R in { { LOW and 5 or 7, 1.15, 1.32, 0, GOLD }, { LOW and 6 or 9, 0.85, 1.0, 0.06, CORAL }, { LOW and 5 or 7, 0.35, 0.95, 0.12, GOLD } } do
			for i = 1, R[1] do
				local at = CF(pos) * ANG(0, (i + row * 0.5) / R[1] * TAU, 0)
				blade({ c0 = at * CF(0, 0, -r * 0.08) * ANG(-0.05, 0, 0), c1 = at * CF(0, 0, -r * 0.16) * ANG(-R[2], 0, 0), w = r * 0.36, h = r * R[3], flat = 0.28, color = R[5], delay = R[4], grow = 0.28, life = 0.95 + row * 0.08, over = true })
			end
		end
	end
	-- СТОЛБ: высокое пламя и две ленты вокруг него
	function Inferno.pillar(pos, r, h, life)
		for i, L in { { CRIM, 1.25, 0.9, 0.55 }, { CORAL, 0.85, 1, 0.25 }, { CORE, 0.42, 0.95, 0 } } do
			leaf({ c0 = CF(pos), c1 = CF(pos), w = r * L[2] * 1.5, h = h * L[3], color = L[1], tr = L[4], flat = 1, grow = 0.18 + i * 0.03, life = life, rise = h * 0.3, over = true })
		end
		for i = 1, LOW and 2 or 3 do
			Inferno.arc({ cols = THIN, cf = CF(pos + V(0, h * (0.1 + 0.25 * i), 0)) * ANG(PI / 2 + 0.22, 0, 0), r = r * (1.7 - i * 0.18), a0 = i * 1.6, a1 = i * 1.6 + 4.6, grow = 0.3, life = life * 0.9, thick = r * 0.42, delay = i * 0.06 })
		end
	end
	-- РАЗЛОМ: трещина рвётся от pos вперёд, из неё по очереди бьёт пламя
	function Inferno.rift(pos, dir, len, h, ground)
		local side = dir:Cross(Vector3.yAxis).Unit
		local n = LOW and 5 or 8
		local from = pos
		for i = 1, n do
			local f = i / n
			local to = ground(pos + dir * len * f + side * (i % 2 == 0 and 1 or -1) * len * 0.05 * rng:NextNumber(0.5, 1.2)) + V(0, 0.08, 0)
			local d = (to - from).Magnitude
			local mid = CFrame.lookAt((from + to) / 2, to)
			local made = #leaves
			local wide = h * 0.2 * (1.15 - 0.8 * f)
			-- сама щель: тёмный край и раскалённая середина. Лежит на земле, поэтому растёт вдоль Z
			for _, L in { { WINE, 1.7, 0 }, { GOLD, 0.8, 0.03 } } do
				leaf({ c0 = mid * CF(0, L[3], d * 0.62) * ANG(-PI / 2, 0, 0), c1 = mid * CF(0, L[3], d * 0.62) * ANG(-PI / 2, 0, 0), w = wide * L[2], h = d * 1.35, flat = 0.12, color = L[1], delay = i * 0.022, grow = 0.06, life = 1.7 })
			end
			blade({ c0 = CF(to), c1 = CFrame.lookAt(to, to + dir) * ANG(-0.3, 0, rng:NextNumber(-0.25, 0.25)), w = h * 0.27 * (1.15 - 0.5 * f), h = h * (1.1 - 0.55 * f), delay = 0.03 + i * 0.03, grow = 0.14, life = 0.75, over = true })
			if Drop then
				-- кусок трещины и пламя над ним падают вместе
				local mine = table.move(leaves, made + 1, #leaves, 1, {})
				Drop.add({ pos = to, life = 1.7, move = function(dy)
					for _, o in mine do
						o.c0 += V(0, dy, 0)
						o.c1 += V(0, dy, 0)
					end
				end })
			end
			from = to
		end
	end

	---------------------------------------------------------------------------
	-- СИЛУЭТ: огненный след тела в быстрых движениях, только крупные детали
	local ghosts = {}
	function Inferno.ghost(rig, life)
		local n = 0
		for _, q in rig.parts do
			if q.CastShadow and q.Transparency < 1 and q.Size.Magnitude > 0.9 * rig.scale then
				n += 1
				if n > (LOW and 8 or 16) then
					return
				end
				-- шар чуть больше детали: края силуэта мягкие
				local g = take(CORAL)
				g.Size, g.CFrame = q.Size * 1.25, q.CFrame
				table.insert(ghosts, { q = g, t = 0, life = life, size = q.Size * 1.25, at = q.CFrame })
			end
		end
	end
	local function stepGhosts(dt)
		for i = #ghosts, 1, -1 do
			local o = ghosts[i]
			o.t += dt
			local k = o.t / o.life
			if k >= 1 then
				ghosts[i] = ghosts[#ghosts]
				ghosts[#ghosts] = nil
				give(o.q)
				continue
			end
			o.q.Size, o.q.CFrame = o.size * (1 - 0.5 * k), o.at + V(0, k * 0.8, 0)
			o.q.Color, o.q.Transparency = CORAL:Lerp(WINE, k), 0.45 + 0.55 * k
		end
	end

	---------------------------------------------------------------------------
	-- КРЫЛЬЯ: перья из пламени раскрываются за спиной, взмахивают на каждом ударе и рассыпаются
	local wings = {}
	function Inferno.wings(rig, till)
		local w = { rig = rig, till = till, t = 0, flap = 0, flapV = 0, parts = {} }
		local n = LOW and 5 or 8
		for _, side in { -1, 1 } do
			for i = 1, n do
				local f = (i - 1) / (n - 1) -- 0 = верхнее перо
				for li, L in { { CRIM, 1.15, 1.08, 0.3 }, { CORAL, 0.8, 0.95, 0.05 }, { CORE, 0.36, 0.68, 0 } } do
					table.insert(w.parts, { q = take(L[1]), side = side, f = f, L = L, li = li, seed = i * 3.1 + side })
				end
			end
		end
		table.insert(wings, w)
		return w
	end
	function Inferno.flap(w)
		w.flapV -= 9
	end
	local function stepWings(dt, now)
		for i = #wings, 1, -1 do
			local w = wings[i]
			local rig = w.rig
			w.t += dt
			local gone = rig.dead or not rig.frames.torso
			local bye = math.clamp((now - w.till) / 0.7, 0, 1)
			if gone or bye >= 1 then
				table.remove(wings, i)
				for _, e in w.parts do
					give(e.q)
				end
				continue
			end
			w.flapV += (-w.flap * 90 - w.flapV * 7) * dt
			w.flap = math.clamp(w.flap + w.flapV * dt, -0.9, 0.9)
			local s = rig.scale
			local torso = rig.frames.torso
			for _, e in w.parts do
				-- верхние перья раскрываются первыми, нижние догоняют
				local open = back((w.t - e.f * 0.14) / 0.42)
				local len = (5.8 - 3.2 * e.f ^ 1.3) * s * e.L[3] * math.max(0.03, open) * (1 + 0.07 * n1(e.seed, w.t * 4))
				-- угол от вертикали: сложены вниз, раскрыты веером. Взмах доходит до кончиков позже
				local a = 2.7 + (0.55 + 1.55 * e.f - 2.7) * open + w.flap * (0.8 + 0.5 * e.f) + 0.07 * math.sin(w.t * 3.2 - e.f * 2.2)
				local wide = (0.95 - 0.35 * e.f) * s * e.L[2] * (1 - 0.7 * bye)
				e.q.Size = V(wide, len, (0.08 + 0.13 * e.li) * s)
				e.q.CFrame = torso * CF(e.side * 0.3 * s, 0.55 * s, (0.85 - e.li * 0.05) * s) * ANG(0, -e.side * 0.38, 0) * ANG(0, 0, -e.side * a) * CF(0, len * 0.5 + (0.2 + bye * 3 * (0.4 + e.f)) * s, 0)
				e.q.Transparency = 1 - (1 - e.L[4]) * math.clamp(w.t * 6, 0, 1) * (1 - bye)
			end
		end
	end

	function Inferno.step(dt)
		stepArcs(dt)
		stepLeaves(dt)
		stepGhosts(dt)
		stepWings(dt, os.clock())
	end
	-- сколько всего сейчас на экране (для тестов)
	function Inferno.count()
		return #arcs + #leaves + #ghosts + #wings
	end
	return Inferno
end
