-- ТРЕЩИНЫ HODREK, одни на все его скиллы. Воздух и камень под его ударом ломаются, как толстое стекло: рваные белые лучи с тёмной кромкой, между ними битые куски, потом они вылетают.
-- star: звезда трещин в любой плоскости (в воздухе перед кулаком, на полнеба). floor: такая же на земле, едет вниз вместе с блоками. scars: трещины по граням поднятых столбов Swell. panes: осколки битого воздуха.
-- veins: трещины света по ноге героя, пока она занесена.
-- Формы: FxWebAMesh и FxWebBMesh (сеть трещин и стекло между ними), FxRiftMesh: rib (луч), slit (щель), pane (осколок). Нет сеток: те же линии из брусков, без кромки и стекла.
-- Трещины разной толщины, а между ними стекло: одинаковые тонкие линии глаз читает как паутину, а не как излом.
return function(Fx, kit, lib, Swell)
	local Rift = {}
	local Forms, Light = Fx.Forms, Fx.Light
	local ss, out3 = lib.ss, lib.out3
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, ICE, NIGHT, PANE = hex("FFFFFF"), hex("D6FFFA"), hex("050D18"), hex("8FB4DC")
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local LOW = kit.QUALITY < 1
	local UP, PI, TAU = V(0, 1, 0), math.pi, math.pi * 2
	local FLIP = ANG(0, 0, PI) -- тот же луч, вывернутый зеркально
	local rng = Random.new()

	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 20, 20)
	end
	-- луч: белая сердцевина и тёмная кромка чуть глубже
	local function ray(i, list)
		local n = i % 5 + 1
		local e = { core = Forms.take("rib" .. n, WHITE, NEON), flip = rng:NextNumber() < 0.5 and FLIP or CF() }
		table.insert(list, e.core)
		if Forms.solid("rib1") and (not LOW or i % 2 == 0) then
			e.rim = Forms.take("ribrim" .. n, NIGHT, SMOOTH)
			table.insert(list, e.rim)
		end
		return e
	end
	-- cf: ноль луча, он идёт в -Z. long: длина, wide: толщина долей длины. У камеры луч тоньше, а вдали он без тёмной кромки: там она рябит точками
	local function lay(e, cf, long, wide)
		local far = (eye() - cf * V(0, 0, -long * 0.5)).Magnitude
		wide *= math.clamp(far / 34, 0.4, 1)
		if long < 0.15 or wide < 0.02 then
			cf, long, wide = CF(0, 1e4, 0), 0.1, 0.1
		end
		local s = V(long * wide, long * math.min(wide, 0.8), long)
		Forms.put(e.core, cf * e.flip, s)
		if e.rim then
			Forms.put(e.rim, cf * e.flip, s)
			Forms.fade(e.rim, s.X * 0.007 < far * 0.0016 and 1 or 0)
		end
	end
	-- остывает от белого к холодному (tint, если у скилла свой цвет), тремя ступенями
	local function cool(e, k, tint)
		k = math.floor(3 * math.clamp(k, 0, 1) + 0.5)
		if k ~= e.tone then
			e.tone = k
			Forms.paint(e.core, WHITE:Lerp(tint or ICE, tint and 0.35 + 0.65 * k / 3 or k / 3))
		end
	end

	-- ОСКОЛКИ БИТОГО ВОЗДУХА: висят и дрожат на своих местах, потом разлетаются. list: { p, n (куда смотрит плоскость), v, size }. o: hang, life, g, base (таблица с p: сдвиг вместе с землёй), tint (свой цвет стекла и кромки)
	function Rift.panes(list, o)
		local forms, items = {}, {}
		for i, q in list do
			local n = i % 6 + 1
			local a, b = Forms.take("pane" .. n, o.tint or PANE, SMOOTH, 0.62), Forms.take("paneline" .. n, o.tint and WHITE:Lerp(o.tint, 0.45) or WHITE, NEON)
			a.free, b.free = true, true
			table.insert(forms, a)
			table.insert(forms, b)
			local up = q.n or UP
			items[i] = {
				a = a, b = b, p = q.p, v = q.v, s = q.size, w = rng:NextUnitVector() * rng:NextNumber(5, 11), late = rng:NextNumber(0, 0.06),
				r = CFrame.lookAt(Vector3.zero, up, math.abs(up.Y) > 0.95 and Vector3.xAxis or UP) * ANG(-PI / 2, 0, 0) * ANG(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0, TAU), rng:NextNumber(-0.3, 0.3)),
			}
		end
		local hang, life = o.hang or 0, o.life or 0.75
		Forms.act(hang + life, forms, function(t, _, dt)
			for i, e in items do
				local u = t - hang - e.late
				local z = Forms.over(math.min(1, (t - e.late) / 0.12))
				local at = e.p
				if u > 0 then
					e.v = e.v * (1 - math.min(0.9, 1.4 * dt)) - V(0, (o.g or 46) * dt, 0)
					e.p += e.v * dt
					z *= 1 - ss(0.5, 0.98, u / life)
				else
					at += rng:NextUnitVector() * 0.09
				end
				if z < 0.03 or (eye() - at).Magnitude < 6 then
					z = 0.02
				end
				local w = math.max(0, u)
				local cf = CF(at) * ANG(e.w.X * w, e.w.Y * w, e.w.Z * w) * e.r
				Forms.put(e.a, cf, V(e.s * z, math.max(1, e.s) * z, e.s * z))
				Forms.put(e.b, cf, V(e.s * z, math.max(1, e.s) * z, e.s * z))
				-- поймал свет: кромка мигает, пока осколок крутится
				local lit = u > 0 and math.sin(e.w.X * w * 1.7 + i) > 0.2 and 1 or 0
				if lit ~= e.lit then
					e.lit = lit
					Forms.fade(e.a, lit == 1 and 0.3 or 0.62)
				end
			end
		end, o.wait)
	end

	-- РАЗБИТЫЙ ВОЗДУХ. cf: плоскость XZ, туда смотрит её Y (или функция). R: докуда достают самые длинные трещины.
	-- Вылетает кольцами от середины, стекло между трещинами ловит свет. Потом (snap, доля life) стекло вылетает осколками, а трещины истончаются и гаснут от середины наружу.
	-- o: life, snap, panes (сколько осколков), push (куда их несёт), soft (0..1: насколько прозрачнее, если за ним герой), floor (ниже этой высоты осколков нет), quick (просто гаснет: у мелкой трещины волоски рябят), tint (свой цвет: белая только середина)
	local GLASS = { { WHITE, 0.84 }, { hex("CFE4FF"), 0.62 }, { hex("0C1E3A"), 0.5 } } -- светлые куски, яркие, тёмные
	local seen = 0
	function Rift.star(cf, R, o)
		local moving = typeof(cf) == "function"
		local base = moving and cf() or cf
		seen += 1
		local tag = seen % 2 == 0 and "A" or "B"
		local real = Forms.solid("webA1")
		local list, rings, glass = {}, {}, {}
		local function add(name, color, mat, tr)
			local h = Forms.take(name, color, mat, tr)
			table.insert(list, h)
			return h
		end
		for i = 1, 3 do
			local e = { core = add("web" .. tag .. i, o.tint and WHITE:Lerp(o.tint, 0.3 * (i - 1) + 0.1) or WHITE, NEON) }
			e.rim = real and i < 3 and not LOW and add("webrim" .. tag .. i, NIGHT, SMOOTH) or nil
			rings[i] = e
		end
		for i = 1, real and 3 or 0 do
			glass[i] = add("glass" .. tag .. i, o.tint and i < 3 and GLASS[i][1]:Lerp(o.tint, 0.75) or GLASS[i][1], i == 2 and NEON or SMOOTH, 1)
		end
		local spin = ANG(0, rng:NextNumber(0, TAU), 0)
		local snap = o.snap or 0.4
		local soft = o.soft or 0
		Forms.act(o.life, list, function(t, k)
			local at = (moving and cf() or cf) * spin
			local flash = math.exp(-t * 16)
			for i, e in rings do
				-- кольцо за кольцом, каждое вылетает чуть дальше, чем надо
				local on = math.clamp((t - 0.028 * (i - 1)) / 0.09, 0, 1)
				local die = snap + (1 - snap) * (0.12 + 0.3 * i) -- когда гаснет: середина первой
				if i > 1 and not o.quick and not e.thin and k > snap + (1 - snap) * (0.1 + 0.2 * (i - 1)) then
					-- истончилось: та же линия, но волосом
					e.thin = true
					local h = Forms.take("web" .. tag .. i .. "t", o.tint and WHITE:Lerp(o.tint, 0.7) or WHITE:Lerp(ICE, 0.5), NEON)
					table.insert(list, h)
					Forms.fade(e.core, 1)
					e.core = h
				end
				local s = on <= 0 and 0.01 or R * (0.45 + 0.55 * Forms.over(on)) * (1 + 0.03 * k)
				local shiver = CF(rng:NextNumber(-1, 1) * 0.12 * flash, 0, rng:NextNumber(-1, 1) * 0.12 * flash)
				Forms.put(e.core, at * shiver, V(s, s, s))
				Forms.fade(e.core, k > die and 1 or soft * 0.35 + (1 - soft * 0.35) * ss(die - (o.quick and 0.3 or 0.12), die, k))
				if e.rim then
					Forms.put(e.rim, at * shiver, V(s, s, s))
					Forms.fade(e.rim, (e.thin or k > die - 0.1) and 1 or i == 1 and k > die - 0.1 and 1 or soft)
				end
			end
			for i, h in glass do
				-- стекло дрожит каждое по-своему: за ним всё преломляется
				local on = math.clamp((t - 0.05) / 0.07, 0, 1)
				local s = R * (0.6 + 0.4 * out3(on)) * (1 + 0.03 * k)
				Forms.put(h, at * CF(rng:NextNumber(-1, 1) * 0.05, 0.06 * i, rng:NextNumber(-1, 1) * 0.05), V(s, s, s))
				local tr = GLASS[i][2] + (1 - GLASS[i][2]) * soft
				Forms.fade(h, k > snap and 1 or on <= 0 and 1 or math.max(0.05, tr - 0.35 * flash * (1 - soft)))
			end
		end, o.wait)
		if (o.panes or 0) > 0 then
			local shards = {}
			local m = LOW and math.ceil(o.panes * 0.4) or o.panes
			for i = 1, m do
				local a, r = (i + rng:NextNumber(-0.3, 0.3)) / m * TAU, R * rng:NextNumber(0.15, 0.6)
				local d = base:VectorToWorldSpace(V(-math.sin(a), 0, -math.cos(a)))
				local p = base.Position + d * r
				if not o.floor or p.Y > o.floor + 0.5 then
					table.insert(shards, { p = p, n = base.UpVector, v = d * rng:NextNumber(12, 30) + (o.push or Vector3.zero) * rng:NextNumber(0.4, 1.2) + V(0, rng:NextNumber(2, 14), 0), size = R * rng:NextNumber(0.1, 0.24) })
				end
			end
			Rift.panes(shards, { tint = o.tint, life = 0.85, wait = (o.wait or 0) + o.life * snap })
		end
	end

	-- ЛУЧИ ПО КРУГУ на земле или в воздухе. o: n, life, wide, hole (откуда начинать, доля R), tint
	local function burst(cf, R, o)
		local n = LOW and math.ceil(o.n * 0.6) or o.n
		local rays, list = {}, {}
		local turn = rng:NextNumber(0, TAU)
		local hole = (o.hole or 0.03) * R
		for i = 1, n do
			local e = ray(i, list)
			e.a = turn + (i + rng:NextNumber(-0.3, 0.3)) / n * TAU
			e.long = R * (i % 3 == 1 and rng:NextNumber(0.9, 1.05) or i % 3 == 2 and rng:NextNumber(0.42, 0.55) or rng:NextNumber(0.6, 0.78)) - hole
			e.late, e.wide = rng:NextNumber(0, 0.035), (o.wide or 0.9) * math.clamp((R * 0.7 / e.long) ^ 0.5, 0.8, 1.5)
			table.insert(rays, e)
		end
		Forms.act(o.life, list, function(t, k)
			local at = cf()
			local flash = 1 + 1.2 * math.exp(-t * 24)
			for _, e in rays do
				local on = out3((t - e.late) / 0.1)
				local shut = ss(0.5 + 0.12 * (e.long / R), 1, k)
				-- смыкается от середины к кончику
				local from = hole + e.long * 0.75 * shut
				lay(e, at * ANG(0, e.a, 0) * CF(0, 0, -from), e.long * math.max(0, on - 0.75 * shut), e.wide * flash * (1 - 0.85 * shut) / math.max(0.3, 1 - 0.75 * shut))
				cool(e, k * 1.3, o.tint)
			end
		end, o.wait)
	end

	-- плоскость за спиной героя, лицом к камере, но чуть отвеснее: если запрокинуть её к камере целиком, нижние лучи лягут на героя
	function Rift.behind(pos)
		local e = eye()
		return CFrame.lookAt(pos, V(e.X, pos.Y + (e.Y - pos.Y) * 0.65, e.Z)) * ANG(-PI / 2, 0, 0)
	end

	local RAY = hex("86B8F8")
	-- РАЗЛЁТ СВЕТА: длинные полосы вылетают из точки во все стороны, лицом к камере. R: докуда
	function Rift.rays(p, R, n)
		local cf = Rift.behind(p)
		local list, info = {}, {}
		for i = 1, n do
			list[i] = Light.line("solid", { bright = 1.6 })
			local d = (cf * ANG(0, i / n * TAU + rng:NextNumber(-0.12, 0.12), 0)).LookVector
			info[i] = { d = (d + UP * 0.25 * math.abs(d.Y)).Unit, r = R * rng:NextNumber(0.6, 1.25), w = R * rng:NextNumber(0.008, 0.026), at = rng:NextNumber(0, 0.05) }
		end
		Forms.act(0.42, list, function(t)
			for i, h in list do
				local e = info[i]
				local q = (t - e.at) / 0.36
				if q <= 0 or q >= 1 then
					Light.off(h)
				else
					local a, b = e.r * (0.12 + 0.88 * out3(q * 0.9)), e.r * (0.1 + 0.8 * q ^ 1.6)
					Light.put(h, p + e.d * b, p + e.d * a, 0.02, e.w * (1 - q), i % 3 == 0 and WHITE or RAY, 0.6, 0.1)
				end
			end
		end)
	end

	-- НА ЗЕМЛЕ: лучи лежат на блоках и падают вместе с ними
	-- rig: трещина под ступнёй героя. Он падает быстрее, чем Drop, поэтому она держится его ног
	function Rift.floor(pos, R, o)
		if o.rig then
			local y = pos.Y
			burst(function()
				y = lib.alive(o.rig) and o.rig.feetAt and math.min(y, o.rig.feetAt.Y) or y
				return CF(pos.X, y + 0.12, pos.Z)
			end, R, o)
			return nil
		end
		local base = lib.lie(pos, o.life + (o.wait or 0))
		burst(function()
			return CF(base.p + V(0, 0.12, 0))
		end, R, o)
		return base
	end

	-- ШРАМЫ: столб Swell встал, и по его грани сверху вниз бежит трещина, светит и остывает. Сверху, потому что растущая вверх похожа на дерево. pick(col) -> сила 0..1 или nil. toward: грань к этой точке
	function Rift.scars(cols, g, o)
		local lens = lib.flatDir(eye() - g)
		local marks, list = {}, {}
		for _, col in cols do
			if #marks >= (LOW and math.ceil(o.n * 0.4) or o.n) then
				break
			end
			local on = o.pick(col, lens)
			if on and on > 0 then
				local d = V(g.X - col.x, 0, g.Z - col.z)
				local face = math.abs(d.X) > math.abs(d.Z) and V(math.sign(d.X), 0, 0) or V(0, 0, math.sign(d.Z))
				local e = ray(#marks + 1, list)
				e.col, e.n, e.on, e.side = col, face, on, rng:NextNumber(-1.4, 1.4)
				e.late, e.low = (o.late and o.late(col) or 0) + rng:NextNumber(0, 0.08), rng:NextNumber(5.5, 9)
				e.lean = rng:NextNumber(-0.22, 0.22)
				table.insert(marks, e)
			end
		end
		Forms.act(o.life, list, function(t, k)
			for _, e in marks do
				local q = e.col.q
				local grow = out3((t - e.late) / 0.16)
				if not q or t < e.late or (e.col.y or 0) < 1.5 then
					lay(e, CF(), 0, 0)
					continue
				end
				local top = q.CFrame * CF(0, q.Size.Y / 2, 0)
				local side = V(e.n.Z, 0, -e.n.X)
				local foot = top * (e.n * (3 + 0.05) + side * e.side + V(0, -math.min(e.low, e.col.y + 1.2), 0))
				local head = top * (e.n * (3 + 0.05) + side * (e.side + e.lean * 7) + V(0, 0.02, 0))
				local n = top:VectorToWorldSpace(e.n)
				local shut = ss(o.hold or 0.35, 1, k)
				lay(e, CFrame.lookAt(head, foot, n), (head - foot).Magnitude * grow, 1.05 * e.on * (1 + 1.2 * math.exp(-(t - e.late) * 16)) * (1 - shut))
				cool(e, k * 1.4)
			end
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- ТРЕЩИНЫ НА НОГЕ: белые нити зигзагом бегут от бедра к ступне по настоящей ноге скина (R15 и R6) или по ноге модели. side: "L" или "R", from: когда побежали, hit: когда удар (от сейчас)
	local NAMES = { L = { ["Left Leg"] = 1, LeftUpperLeg = 1, LeftLowerLeg = 2, LeftFoot = 3 }, R = { ["Right Leg"] = 1, RightUpperLeg = 1, RightLowerLeg = 2, RightFoot = 3 } }
	local function limb(rig, side)
		local out = {}
		if rig.bare and rig.realBody then
			for _, p in rig.realBody() do
				local n = NAMES[side][p.Name]
				if n then
					table.insert(out, { cf = p.CFrame, s = p.Size / 2, n = n })
				end
			end
			table.sort(out, function(a, b)
				return a.n < b.n
			end)
		end
		if #out == 0 then
			local s, J = rig.scale, rig.frames
			local top, shin, toe = J["leg" .. side], J["shin" .. side], J["foot" .. side]
			if not top then
				return out
			end
			local a, b, c = top.Position, (shin or top * CF(0, -1 * s, 0)).Position, (toe or top * CF(0, -1.9 * s, 0)).Position
			for _, q in { { a, b }, { b, c } } do
				local d = q[1] - q[2]
				if d.Magnitude > 0.05 then
					local cf = CFrame.lookAt((q[1] + q[2]) / 2, q[1], math.abs(d.Unit.Y) > 0.95 and Vector3.xAxis or V(0, 1, 0)) * ANG(-math.pi / 2, 0, 0)
					table.insert(out, { cf = cf, s = V(0.46 * s, d.Magnitude / 2, 0.46 * s) })
				end
			end
		end
		return out
	end
	function Rift.veins(rig, side, from, hit)
		local first = limb(rig, side)
		if #first == 0 then
			return
		end
		local steps = #first == 1 and 6 or 2 -- у R6 нога одна и длинная
		local threads, list = {}, {}
		local n = #first * steps
		for j = 1, kit.QUALITY < 1 and 2 or 4 do
			local th = { face = j, off = {}, lines = {} }
			for i = 0, n do
				th.off[i] = (i % 2 * 2 - 1) * rng:NextNumber(0.25, 0.8)
			end
			for i = 1, n do
				th.lines[i] = Light.line("solid", { bright = 1.5, z = 0.12 })
				table.insert(list, th.lines[i])
			end
			threads[j] = th
		end
		local span = hit - from
		Forms.act(span + 0.4, list, function(t)
			if not lib.alive(rig) then
				return true
			end
			local parts = limb(rig, side)
			local bye = Forms.ss(span + 0.1, span + 0.4, t)
			local beat = 1 + 0.9 * math.exp(-((t - span) * 20) ^ 2) -- в миг удара вспыхнули толще
			for j, th in threads do
				local prev
				for i = 0, n do
					local m = math.min(#parts, math.max(1, math.ceil(i / steps)))
					local q = parts[m]
					local v = i == 0 and 1 or 1 - 2 * ((i - 1) % steps + 1) / steps
					local o, f = th.off[i], th.face
					local x = f == 1 and q.s.X + 0.03 or f == 3 and -q.s.X - 0.03 or o * q.s.X
					local z = f == 2 and q.s.Z + 0.03 or f == 4 and -q.s.Z - 0.03 or o * q.s.Z
					local p = q.cf * V(x, v * q.s.Y * 0.98, z)
					if i > 0 then
						local on = math.clamp((t / (span * 0.75) * 1.15 - j * 0.04) * n - (i - 1), 0, 1)
						if on > 0 and bye < 1 then
							local w = 0.09 * rig.scale * beat * (1 - bye)
							Light.put(th.lines[i], prev, prev:Lerp(p, on), w, w * 0.8, WHITE, bye * 0.7)
						else
							Light.off(th.lines[i])
						end
					end
					prev = p
				end
			end
		end, from)
	end

	return Rift
end
