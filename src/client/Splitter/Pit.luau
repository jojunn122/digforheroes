-- РАЗЛОМ НА ДЕЛЯНКЕ. Здесь ничего не подделано: яму ломает сервер (SkillShapes.chasm), в неё можно прыгнуть в ту же секунду, и обратно земля не зарастает. Рисуем только то, как она рушится:
-- трещина бежит по настоящим блокам, ряд за ней надламывается и проседает, потом сервер его выламывает, и те же самые блоки пластами по 2-3 штуки валятся внутрь и разбиваются о дно.
-- Края: слева встают, справа оседают и возвращаются на место, под ногами у них ничего не меняется. За делянку ничего не выходит.
return function(Fx, Config, env)
	local Pit = {}
	local Forms, kit, Swell = Fx.Forms, Fx.kit, env.Swell
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local LOW = kit.QUALITY < 1
	local S = env.S
	local C, T = S.Cell, S.Chasm
	local ss = Forms.ss
	local rng = Random.new()
	local SAG, FALL, MOST = 1, 72, LOW and 44 or 150
	local open, chunks = {}, {}
	local function hash(a, b, c)
		local q = math.sin(a * 12.9 + b * 78.2 + c * 37.7) * 43758.5
		return q - math.floor(q)
	end

	-- блоки, которые сервер только что выломал. Те, что из разлома, забираем и роняем сами, остальные отдаём обратно: они рассыпаются как обычно (Crumble)
	function Pit.swallow(list, mat)
		if #open == 0 then
			return list
		end
		local rest = {}
		for _, b in list do
			local own
			for _, o in open do
				own = own or S.hits(o.rows, b[1], 1, false) and o
			end
			if not own then
				table.insert(rest, b)
			elseif #chunks < MOST then
				local p, F = b[1], own.F
				local r = F:PointToObjectSpace(p)
				-- пласт: блоки два на два падают вместе, дальше каждый сам
				local gx, gy, gz = math.floor(r.X / C / 2 + 0.5), math.floor(r.Y / C / 2), math.floor(r.Z / C / 2)
				local h1, h2 = hash(gx, gy, gz), hash(gz, gx, gy)
				local side = r.X < 0 and -1 or 1
				local q = env.take("box", b[2], 0, mat(p))
				q.Size = V(1, 1, 1) * C * 0.985
				local cf = CF(p - V(0, SAG, 0))
				q.CFrame = cf
				table.insert(chunks, {
					q = q, at = cf, color = b[2], mat = mat(p), t = -(0.02 + 0.24 * h1 + 0.011 * math.max(0, -r.Y)), y = 0,
					pivot = F * V((gx + side * 0.5) * 2 * C, r.Y + C / 2, (gz + 0.5) * 2 * C), axis = F:VectorToWorldSpace(V(0.35 * (h2 - 0.5), 0, -side)).Unit,
					tilt = 0.9 + 1.1 * h2, drift = F:VectorToWorldSpace(V(-side * (2 + 3 * h1), 0, 0)), spin = rng:NextUnitVector() * rng:NextNumber(0.4, 2.4), dust = #chunks % (LOW and 9 or 4) == 0,
				})
			end
		end
		return rest
	end
	local function smash(c)
		env.give("box", c.q)
		Fx.Crumble.shatter(c.now.Position - V(0, 1, 0), c.color, c.mat, LOW and 2 or 3, c.dust)
	end
	function Pit.step(dt)
		for i = #chunks, 1, -1 do
			local c = chunks[i]
			c.t += dt
			if c.t < 0 then
				c.q.CFrame = c.at + V(rng:NextNumber(-0.09, 0.09), 0, rng:NextNumber(-0.09, 0.09))
				continue
			end
			if not c.floor then
				local g = kit.ground(c.at.Position, 90)
				c.floor = g and math.min(g.Y, c.at.Position.Y - C * 0.4) or c.at.Position.Y - 30
			end
			local t = c.t
			-- сначала наклон вокруг внешнего края пласта, потом отрыв
			local lean = CFrame.fromAxisAngle(c.axis, math.min(c.tilt, 1.4 * t + 2.2 * t * t))
			local own = ss(0.18, 0.5, t)
			c.now = CF(c.pivot) * lean * CF(-c.pivot) * c.at * ANG(c.spin.X * own * t, c.spin.Y * own * t, c.spin.Z * own * t) + c.drift * t - V(0, 0.5 * FALL * t * t, 0)
			c.q.CFrame = c.now
			if c.now.Position.Y < c.floor + C * 0.42 or t > 2 then
				smash(c)
				chunks[i] = chunks[#chunks]
				chunks[#chunks] = nil
			end
		end
	end
	function Pit.count()
		return #chunks, #open
	end

	-- верх настоящего блока под точкой. За делянкой блоков нет, туда ничего не рисуем
	local function top(p)
		local h = kit.cast(V(p.X, p.Y + 2 * C + 1, p.Z), V(0, -3.5 * C, 0))
		local b = h and h.Instance
		return b and b:IsA("BasePart") and math.abs(b.Size.X - C) < 0.5 and h.Position or nil
	end
	-- o: shapes, rig, near (сила тряски рядом), q (качество), shake, sound(имя, место, тон)
	function Pit.run(o)
		local rows = {}
		for _, sh in o.shapes do
			if sh.chasm then
				table.insert(rows, sh)
			end
		end
		if not rows[1] then
			return
		end
		local s, ax = o.shapes[1], o.shapes[1].ax
		local base = rows[1].a
		local F = CFrame.lookAt(base, base + ax)
		local L = (rows[#rows].b - base).Magnitude
		local zero = (s.a - base):Dot(ax) -- где от начала разлома ударил клинок
		local half = rows[1].r
		local me = { rows = rows, F = F }
		table.insert(open, me)
		local bag = env.bag()
		bag:undo(function()
			local i = table.find(open, me)
			if i then
				table.remove(open, i)
			end
		end)
		local function when(at) -- когда трещина пришла на это место
			return math.abs(at - zero) / T.speed
		end
		local color, mat = kit.stuff(s.a)
		local stone, pale = color:Lerp(Config.DEEP, 0.92), color:Lerp(Config.WHITE, 0.35)

		-- ТРЕЩИНА: ломаная по верху блоков, у каждого куска своя высота
		local cuts, turn = {}, 0.3
		for at = 1.5, L, 5 do
			turn = -turn * rng:NextNumber(0.7, 1.3)
			table.insert(cuts, { at = at, x = rng:NextNumber(-0.7, 0.7), turn = math.clamp(turn, -0.5, 0.5), long = rng:NextNumber(7.5, 9.5), wide = 0.5, kind = rng:NextInteger(1, 3), t = when(at) })
		end
		for i = 1, o.q.arms do -- боковые уходят к краям и остаются на целых блоках, пока их не сломали
			for side = -1, 1, 2 do
				local at = L * (i - rng:NextNumber(0.2, 0.8)) / o.q.arms
				local out = i % 2 == 0 -- половина на краях: остаются. Остальные внутри и пропадают вместе с рядом
				table.insert(cuts, { at = at, x = side * (out and half + rng:NextNumber(4, 7) or half * rng:NextNumber(0.3, 0.6)), turn = -side * rng:NextNumber(0.6, 1.2), long = out and rng:NextNumber(5, 8) or rng:NextNumber(8, 13), wide = 0.3, kind = rng:NextInteger(1, 3), t = when(at) + 0.1, arm = out })
			end
		end
		local shown = {}
		for i, e in cuts do
			local p = top((F * CF(e.x, 0, -e.at)).Position)
			if p then
				e.cf = CF(p + V(0, 0.06 + i % 3 * 0.01, 0)) * F.Rotation * ANG(0, e.turn, 0)
				table.insert(shown, e)
			end
		end
		-- НАДЛОМ И КРАЯ: ходят сами блоки
		local over = T.calm
		Swell.run({
			at = (F * CF(0, 0, -L / 2)).Position, rows = math.ceil(L / C / 2) + 2, life = over, rig = o.rig, calm = 1.5, tall = C * 1.6, clear = true, quick = true, rim = 0.5,
			move = function(col, t)
				local r = F:PointToObjectSpace(V(col.x, F.Y, col.z))
				local at, w = -r.Z, math.abs(r.X)
				local lt = t - when(at)
				if lt <= 0 or at < -C or at > L + C then
					return 0, 0
				end
				if w < half then
					-- внутри: просел и дрожит, пока ряд не выломан. Потом это дно, оно стоит
					local k = ss(0, T.fall, lt) * (1 - ss(T.fall + 0.15, T.fall + 0.4, lt))
					return -SAG * k + 0.12 * math.sin(t * 60 + col.n * 9) * k, 0.07 * (col.n - 0.3) * k
				end
				local k = (1 - math.exp(-6 * lt) * math.cos(9 * lt)) * (1 - ss(over - 0.9, over - 0.1, t)) * (1 - ss(half + C, half + 3 * C, w))
				return (r.X < 0 and 1.6 + 2.2 * col.n or -0.8 - 1.2 * col.n) * k, 0.16 * k
			end,
		})
		-- РЯДЫ: грохот, пыль из глубины, с краёв сыплется
		for i, row in rows do
			Swell.when(row.t, function()
				local mid = (row.a + row.b) / 2
				if i % 2 == 1 then
					o.sound("b2", mid, 0.8 + 0.05 * i)
					o.shake("plate", 0.5 + 0.5 * o.near)
				end
				for side = -1, 1, 2 do
					local e = top((F * CF(side * (half + 1.5), 0, -(mid - base):Dot(ax))).Position)
					if e then
						Swell.rocks(e + V(0, 0.3, 0), color, mat, { n = math.ceil(4 * o.q.rocks), r = 1.5, speed = 9, size = 1.1, slab = 0.4, up = { 0.2, 0.9 }, life = 1.2, open = true })
					end
				end
			end)
			Swell.when(row.t + 0.42, function() -- первые пласты долетели
				local mid = (row.a + row.b) / 2
				if top(mid) or i % 2 == 0 then
					Fx.Dust.plume(V(mid.X, base.Y - row.deep + 2, mid.Z), Vector3.yAxis, math.ceil(4 * o.q.dust), { size = 8, speed = 24, life = 1.3, spread = 30, color = pale, tr = 0.5, grain = false, area = V(half, 1, C), drag = 2 })
				end
			end)
		end
		Forms.act(over + 0.3, { { give = function()
			bag:clean()
		end } }, function(t)
			for _, e in shown do
				local lt = t - e.t
				if lt <= 0 or e.off then
					continue
				end
				if not e.h then
					e.h, e.g = bag:keep(Forms.take("qrift" .. e.kind, stone, SMOOTH, 0)), bag:keep(Forms.take("qriftin" .. e.kind, Config.WHITE, NEON, 0))
					if e.arm then
						e.fall = Fx.Drop.add({ pos = e.cf.Position, move = function(dy)
							e.cf = CF(0, dy, 0) * e.cf
						end })
						bag:undo(function()
							e.fall.dead = true
						end)
					end
				end
				if not e.arm and lt > T.fall + 0.05 then -- ряд рухнул: вместо линии настоящая яма
					e.off = true
					bag:drop(e.h)
					bag:drop(e.g)
					continue
				end
				local grow = 1 - (1 - math.clamp(lt / 0.14, 0, 1)) ^ 2
				local gone = e.arm and ss(over - 0.5, over + 0.2, t) or 0
				local size = V(e.long / 10 * e.wide * (1 + 1.5 * ss(0.05, T.fall, lt)) * (1 - gone), 1, e.long / 10 * grow)
				Forms.put(e.h, e.cf, size)
				Forms.put(e.g, e.cf, size)
				Forms.fade(e.g, e.arm and 1 - math.exp(-lt * 5) or 0.75 * ss(0.05, T.fall, lt))
			end
		end)
	end
	return Pit
end
