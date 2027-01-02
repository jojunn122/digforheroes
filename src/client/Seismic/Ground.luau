-- ЗЕМЛЯ ЛОМАЕТСЯ НА САМОМ ДЕЛЕ. Вокруг взрыва поверхность разбита на плиты разной величины (разбиение из Blender, формы qplate). Каждая живёт по одной формуле от времени:
-- волна пришла (расстояние / скорость) -> присела -> рванула вверх, ближний край раньше дальнего -> наклонилась, съехала -> упала и осталась не там, где была. Следующая волна бьёт уже по сломанному.
-- Большие плиты до третьей волны целые, потом трескаются на куски. Под плитами тёмная глубина: блоки делянки под ними на время спрятаны и потом возвращаются, на цельном полу арены щель рисует тёмная подложка.
-- Земля неровная (шахта, ступени): плиты бы повисли, поэтому там ходят настоящие блоки (Swell) по той же формуле.
return function(Fx, Config, env)
	local Ground = {}
	local Forms, kit, Swell = Fx.Forms, Fx.kit, env.Swell
	local S = env.S
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local HIDE = CF(0, 1e4, 0)
	local TAU = math.pi * 2
	local C = S.Cell
	local ss = Forms.ss
	local SMOOTH = Enum.Material.SmoothPlastic
	local PULSES = S.Seis.pulses
	local LIST = require(game:GetService("ReplicatedStorage").Shared.FxQuakeLandMesh).plates
	local BED = -C * 0.95 -- на какой глубине тёмное дно разлома
	local rng = Random.new()

	local function frac(x)
		return x - math.floor(x)
	end
	local function hash(n, k)
		return frac(math.sin(n * 127.1 + k * 311.7) * 43758.5453)
	end

	-- ФОРМУЛА. r: до эпицентра, w: поперечник куска, n: его число, t: время от взрыва, from..to: какие волны считать.
	-- Вернёт: вверх, наклон от центра, сдвиг от центра, сдвиг вбок, наклон вбок
	local function pose(r, w, n, t, from, to, deep)
		local y, tilt, out, side, roll = 0, 0, 0, 0, 0
		for i = from, to do
			local p = PULSES[i]
			local lt = t - p.at - r / p.speed
			if lt < -0.1 or r > p.radius then
				continue
			end
			local n1, n2, n3 = hash(n, i), hash(n, i + 10), hash(n, i + 20)
			local reach = 1 - ss(p.radius * 0.62, p.radius, r)
			local mass = math.clamp(1.15 - w / 46, 0.6, 1.1)
			local A = p.lift * reach * mass * (0.6 + 0.6 * n1)
			local T = math.rad(p.tilt[1] + (p.tilt[2] - p.tilt[1]) * n2) * reach * mass
			if lt < 0 then -- присела перед рывком
				y -= 0.07 * A * ss(-0.1, 0, lt)
				continue
			end
			y += A * (1.5 * math.exp(-3.6 * lt) * math.sin(7.2 * lt) - 0.07 * math.exp(-20 * lt))
			tilt += T * (1.15 * math.exp(-3 * lt) * math.sin(8 * lt + 0.5) - 0.55 * math.exp(-16 * lt))
			-- что осталось после волны: соседи на разной высоте, разъехались, накренились
			local rest = ss(0.05, 0.5, lt)
			local kind = hash(n, i + 30)
			if kind < 0.16 and i > 1 then
				y -= rest * (deep and 4.6 or 3) * reach -- провалилась в разлом
				roll += rest * T * 0.5 * (n3 - 0.5)
			elseif kind > 0.84 and i > 1 and w < 15 then
				y += rest * reach * w * 0.34 -- встала почти торчком
				tilt += rest * reach * (0.75 + 0.4 * n3)
			else
				y += rest * A * (n3 - 0.3) * 0.34
				tilt += rest * T * (n3 - 0.42) * 0.75
				roll += rest * T * (n1 - 0.5) * 0.7
			end
			local g = (p.gap[1] + (p.gap[2] - p.gap[1]) * n1) * reach * rest
			out += g * (0.25 + 0.75 * n2)
			side += g * (n3 - 0.5) * 1.5
		end
		return y, tilt, out, side, roll
	end
	-- сам взрыв: середина ушла вниз, край воронки встал и откинулся наружу
	local function crater(r, t, n, R, deep)
		local lt = t - r / 240
		if lt <= 0 or r > R * 1.6 then
			return 0, 0, 0
		end
		local k = ss(0, 0.14, lt)
		local bump = math.exp(-5 * lt) * math.sin(9 * lt)
		local down = 1 - ss(R * 0.45, R * 0.95, r)
		local rim = math.exp(-((r - R * 1.08) / (R * 0.26)) ^ 2)
		return -down * (deep and 4.4 or 2.6) * k + rim * (4.6 + 2.5 * hash(n, 5)) * (k + 0.9 * bump) + (1 - down) * 2.2 * bump * (1 - ss(R, R * 1.6, r)), rim * (0.42 + 0.3 * hash(n, 6)) * k - down * 0.3 * (hash(n, 7) - 0.3) * k, rim * 2.5 * k
	end

	-- ПОВЕРХНОСТЬ под точкой: высота и деталь. Над ней не должно быть камня: иначе это закрытый слой внутри стены
	local function look(p, top)
		local h = kit.cast(V(p.X, top + 13, p.Z), V(0, -32, 0))
		if not h or not h.Instance then
			return nil
		end
		local over = kit.cast(h.Position + V(0, 0.4, 0), V(0, 15, 0))
		if over and over.Instance then
			return nil
		end
		return h.Position.Y, h.Instance
	end

	-- at: эпицентр на земле. o: q (качество), R (воронка), rig (чей удар), calm (когда всё вернулось), lift(unit, номер волны): волна дошла до плиты
	function Ground.new(at, o)
		local bag = env.bag()
		local q, R = o.q, o.R
		local reach = Forms.solid("qplate1") and q.plates or math.min(q.plates, 62) -- без Mesh API плита это два бруска: их меньше
		local turn = rng:NextNumber(0, TAU)
		local units, groups = {}, {}
		for t = 0, 2 do
			local spin = CF(at) * ANG(0, turn - t * TAU / 3, 0)
			for i, p in LIST do
				local r = math.sqrt(p[1] ^ 2 + p[2] ^ 2)
				if r <= reach then
					local id = p[5] + t * 1000
					local mid = (spin * CF(p[1], 0, p[2])).Position
					groups[id] = groups[id] or { n = 0, sum = Vector3.zero, w = 0 }
					local g = groups[id]
					g.n += 1
					g.sum += mid
					g.w = math.max(g.w, p[3] * g.n ^ 0.6)
					table.insert(units, { name = "qplate" .. i, spin = spin, mid = mid, r = r, w = p[3] * 2, thick = p[4], g = g, n = i * 3 + t + math.floor(turn * 1000), wave = 0 })
				end
			end
		end
		table.sort(units, function(a, b)
			return a.r < b.r
		end)
		for _, g in groups do
			g.mid = g.sum / g.n
			g.out = V(g.mid.X - at.X, 0, g.mid.Z - at.Z)
			g.r = g.out.Magnitude
			g.out = g.r > 0.5 and g.out.Unit or Vector3.xAxis
			g.w *= 2
			g.seed = g.mid.X * 3.1 + g.mid.Z * 1.7
		end
		local self = { units = units, at = at, bag = bag, rough = false, ready = 0 }
		local hidden = {} -- [деталь] = true: блоки делянки, вместо которых сейчас стоят плиты
		bag:undo(function()
			for b in hidden do
				if b.Parent then
					b.LocalTransparencyModifier = 0
				end
			end
		end)

		-- смотрим землю под плитами понемногу, от середины наружу: за кадр не больше few
		function self.scan(few)
			while few > 0 and self.ready < #units do
				few -= 1
				self.ready += 1
				local u = units[self.ready]
				local y, b = look(u.mid, at.Y)
				if y and math.abs(y - at.Y) < 12 then
					local own = b:IsA("BasePart") and math.abs(b.Size.X - C) < 0.5 and math.abs(b.Size.Y - C) < 0.5
					local flat, deep = true, own
					for k = 0, u.w > 11 and 3 or 2 do
						local a = k * TAU / (u.w > 11 and 4 or 3) + 0.4
						local y2, b2 = look(u.mid + V(math.cos(a), 0, math.sin(a)) * u.w * 0.4, at.Y)
						if not y2 or math.abs(y2 - y) > 0.5 then
							flat = false
							break
						end
						deep = deep and b2:IsA("BasePart") and math.abs(b2.Size.X - C) < 0.5
					end
					u.flat, u.deep, u.y, u.b, u.color, u.mat = flat, deep, y, b, b.Color, b.Material
				end
			end
			if self.ready >= #units and not self.judged then
				self.judged = true
			end
			return self.ready >= #units
		end
		-- ровно ли вокруг. Нет: вместо плит пойдут настоящие блоки
		function self.judge()
			local good, all = 0, 0
			for i = 1, self.ready do
				local u = units[i]
				if u.r < 30 then
					all += 1
					good += u.flat and 1 or 0
				end
			end
			self.rough = all > 0 and good / all < 0.55
			return self.rough
		end

		local parts, cfs = {}, {}
		local K = V(10, 10, 10)
		local function dress(u) -- плита встаёт на место пола: того же цвета, с тёмной подложкой
			local color = u.color:Lerp(Config.STONE, 0.1 + 0.2 * hash(u.n, 41))
			u.h = bag:keep(Forms.take(u.name, color, u.mat == Enum.Material.Neon and SMOOTH or u.mat, 0))
			if u.r < q.under and u.h.k then
				u.bed = bag:keep(Forms.take(u.name, color:Lerp(Color3.new(0.02, 0.02, 0.03), 0.9), SMOOTH, 0))
				u.dark = u.bed.color
				-- подложка чуть шире самой плиты, плоская
				local p = u.spin:PointToObjectSpace(u.mid)
				local cf = CF(0, u.y - at.Y + (u.deep and BED or 0.05), 0) * u.spin * CF(p) * CF(-p * 1.12)
				Forms.put(u.bed, cf, V(11.2, 0.02, 11.2))
			end
		end
		local function hush(u) -- спрятать блоки под плитой
			u.hush, u.cells = true, {}
			if not u.deep then
				return
			end
			local list = workspace:GetPartBoundsInBox(CF(u.mid.X, u.y - C / 2, u.mid.Z), V(u.w * 1.15, 1, u.w * 1.15))
			for _, b in list do
				if not hidden[b] and b:IsA("BasePart") and math.abs(b.Size.X - C) < 0.5 and math.abs(b.Size.Y - C) < 0.5 and #b:GetChildren() == 0 then
					local d = V(b.Position.X - u.mid.X, 0, b.Position.Z - u.mid.Z).Magnitude
					if d < u.w * 0.5 + 1.5 then
						hidden[b] = true
						table.insert(u.cells, b)
					end
				end
			end
		end

		function self.step(t)
			if self.rough then
				return
			end
			local calm = o.calm or S.Seis.calm
			local eye, near = env.eye(), env.people(o.rig)
			table.clear(parts)
			table.clear(cfs)
			for _, u in units do
				if not u.flat or u.gone then
					continue
				end
				local p1 = PULSES[1]
				local born = math.min(u.r < R * 1.6 and u.r / 240 or 99, p1.at + u.r / p1.speed)
				if u.r > p1.radius then
					born = PULSES[2].at + u.r / PULSES[2].speed
				end
				if t < born - 0.16 then
					continue
				end
				if not u.h then
					dress(u)
				end
				if not u.hush and t > born - 0.02 then
					hush(u)
				end
				-- блок под плитой сломали: она проваливается в яму и пропадает
				if u.deep and not u.fall and t > (u.ask or 0) then
					u.ask = t + 0.05 + 0.1 * hash(u.n, 60)
					local lost, all = u.b.Parent and 0 or 1, 1
					for _, b in u.cells or {} do
						lost += b.Parent and 0 or 1
						all += 1
					end
					if u.bed and lost / all > 0.12 then -- под ней уже настоящая яма: подложка закрыла бы её дно
						bag:drop(u.bed)
						u.bed = nil
					end
					if lost / all > 0.55 then
						u.fall = t
					end
				end
				-- большая плита целая до третьей волны: первые две считаем по её середине
				local g = u.g
				local d = V(u.mid.X - at.X, 0, u.mid.Z - at.Z)
				d = u.r > 0.5 and d / u.r or Vector3.xAxis
				local y1, a1, o1, s1, r1 = pose(g.r, g.w, g.seed, t, 1, 2, u.deep)
				local y2, a2, o2, s2, r2 = 0, 0, 0, 0, 0
				if q.split then
					y2, a2, o2, s2, r2 = pose(u.r, u.w, u.n, t, 3, 3, u.deep)
				else
					y2, a2, o2, s2, r2 = pose(g.r, g.w, g.seed, t, 3, 3, u.deep)
				end
				local yc, ac, oc = crater(u.r, t, u.n, R, u.deep)
				-- остаточная дрожь, потом земля медленно возвращается
				local bye = 1 - ss(calm - 0.7 + 0.9 * hash(u.n, 50), calm + 0.5 + 0.9 * hash(u.n, 50), t)
				local hum = t > 1.4 and 0.16 * (1 - ss(1.5, calm, t)) * math.sin(t * (17 + 9 * hash(u.n, 51)) + u.n) or 0
				local k = bye
				for _, m in near do -- под ногами игрока земля почти не ходит: он стоит на настоящей
					k *= 0.1 + 0.9 * ss(4 + u.w * 0.35, 12 + u.w * 0.5, V(m.X - u.mid.X, 0, m.Z - u.mid.Z).Magnitude)
				end
				local up = (y1 + yc + hum) * k
				local up2 = y2 * k
				if up + up2 > 0 then -- у самой камеры не встаёт: закрыла бы весь экран
					local c = ss(u.w * 0.5, u.w * 0.5 + 14, (eye - u.mid).Magnitude)
					up, up2 = up * c, up2 * c
				end
				local floor = V(0, (u.y - at.Y), 0)
				local sideG = V(-g.out.Z, 0, g.out.X)
				local side = V(-d.Z, 0, d.X)
				local gm = g.mid + V(0, u.y - at.Y, 0)
				-- движение всей плиты вокруг её середины, поверх него кусок вокруг своей
				local whole = CF(gm + g.out * o1 * k + sideG * s1 * k + V(0, up, 0)) * CFrame.fromAxisAngle(sideG, -a1 * k) * CFrame.fromAxisAngle(g.out, r1 * k) * CF(-gm)
				local um = u.mid + V(0, u.y - at.Y, 0)
				local own = CF(um + d * (o2 + oc) * k + side * s2 * k + V(0, up2, 0)) * CFrame.fromAxisAngle(side, -(a2 + ac) * k) * CFrame.fromAxisAngle(d, r2 * k) * CF(-um)
				local cf = whole * own * CF(floor) * u.spin
				u.moved, u.lean = ((whole * own * um) - um).Magnitude, math.acos(math.clamp((whole * own).UpVector.Y, -1, 1)) -- на сколько ушла и накренилась: смотрят тесты
				if u.fall then
					local f = t - u.fall
					cf = CF(d * 9 * f + V(0, (u.r < R * 0.8 and 34 * f or 0) - 46 * f * f, 0)) * CF(um) * CFrame.fromAxisAngle(side, -2.2 * f) * CF(-um) * cf
					if f > 1.3 then
						u.gone = true
						bag:drop(u.h)
						continue
					end
				end
				local h = u.h
				if h.k then
					if not u.sized then
						u.sized = true
						Forms.put(h, cf * CF(0, 0.02, 0), K)
					else
						table.insert(parts, h.parts[1])
						table.insert(cfs, cf * CF(h.k.at * 10 + V(0, 0.02, 0)))
					end
				else
					Forms.put(h, cf * CF(0, 0.02, 0), K)
				end
				-- СВЕТ ИЗ ЩЕЛЕЙ: волна прошла под плитой, и глубина под ней на миг белая
				if u.bed then
					local lit = math.exp(-math.max(0, t - u.r / 240) * 8) * (1 - ss(R * 1.1, R * 1.6, u.r))
					for i = 1, u.wave do
						lit = math.max(lit, math.exp(-math.max(0, t - PULSES[i].at - u.r / PULSES[i].speed) * (9 - 1.2 * i)))
					end
					local tone = math.floor(lit * 6 + 0.3)
					if tone ~= u.tone then
						u.tone = tone
						Forms.paint(u.bed, u.dark:Lerp(Config.CYAN, tone / 8), tone > 0 and Enum.Material.Neon or SMOOTH)
					end
				end
				-- волна дошла
				for i = u.wave + 1, 3 do
					local p = PULSES[i]
					if t >= p.at + u.r / p.speed then
						u.wave = i
						if u.r < p.radius and o.lift and not u.fall then
							o.lift(u, i, d)
						end
					end
				end
			end
			if parts[1] then
				workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
			for b in hidden do
				if b.Parent then
					b.LocalTransparencyModifier = 1
				else
					hidden[b] = nil
				end
			end
		end

		-- НЕРОВНАЯ ЗЕМЛЯ: те же три волны настоящими блоками
		function self.blocks(life)
			Swell.run({
				at = at, rows = kit.QUALITY < 1 and 3 or 6, life = life, rig = o.rig, calm = 1.5, tall = C * 2.4, clear = true,
				move = function(col, t)
					local n = col.n * 977 + 3
					local y, a = pose(col.far, C, n, t, 1, 3, false)
					local yc, ac = crater(col.far, t, n, R, false)
					local k = (1 - ss(life - 1.2, life - 0.2, t + 0.5 * col.n)) * 0.72
					return math.clamp((y + yc) * k, -C * 0.8, C * 2), math.clamp((a + ac) * k, -0.5, 0.7)
				end,
			})
		end
		return self
	end
	return Ground
end
