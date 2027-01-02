-- ТЕКТОНИЧЕСКИЕ ПЛИТЫ. Земля вдоль трещины нарезана в Blender (splitter/blender/forms.py), каждая плита живёт по одной формуле от времени:
-- трещина дошла -> задрожала -> отъехала и накренилась -> потеряла опору и упала (зоны A и B), а большие за краем каньона встают: слева вверх и наружу, справа оседают внутрь (зона C).
-- Соседние плиты одной группы сначала идут одним массивом, в падении разваливаются. Позже часть правого края обрушивается следом.
-- Настоящие блоки под плитами на время спрятаны у этого игрока, сервер их не трогает: ломает он свои, по SkillShapes. На цельном полу под плитами лежит тёмная подложка.
return function(Fx, Config, env)
	local Plates = {}
	local Forms, kit = Fx.Forms, Fx.kit
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local SMOOTH = Enum.Material.SmoothPlastic
	local C = env.S.Cell
	local ss = Forms.ss
	local rng = Random.new()
	local function hash(n, k)
		local x = math.sin(n * 127.1 + k * 311.7) * 43758.5453
		return x - math.floor(x)
	end
	local function mix(r, k)
		return r[1] + (r[2] - r[1]) * k
	end

	-- поверхность под точкой. Над ней не должно быть камня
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
	local function cell(b)
		return b:IsA("BasePart") and math.abs(b.Size.X - C) < 0.5 and math.abs(b.Size.Y - C) < 0.5
	end
	Plates.cell = cell
	-- докуда трещина добежит по ровному: край острова, стена или яма её останавливают. И сколько вокруг ровного
	function Plates.survey(F, L, z)
		local stop, miss, good, all = L, 0, 0, 0
		for s = 2, L, 6 do
			local y = look((F * CF(0, 0, -s)).Position, F.Y)
			if y and math.abs(y - F.Y) < 1.2 then
				miss = 0
			else
				miss += 1
				if miss == 2 then
					stop = s - 8
					break
				end
			end
		end
		for s = 3, 27, 8 do
			for c = -14, 14, 7 do
				local y = look((F * CF(c * z * 1.3, 0, -s)).Position, F.Y)
				all += 1
				good += y and math.abs(y - F.Y) < 1.2 and 1 or 0
			end
		end
		return math.max(stop, 0), good / all
	end
	-- насколько далеко от оси, в половинах ширины каньона: меньше единицы внутри. Концы каньона круглые
	function Plates.deep(c, s, L, half, z)
		local e = s < 0 and -s / (11 * z) or s > L and (s - L) / (11 * z) or 0
		return math.sqrt((c / half) ^ 2 + e * e)
	end

	-- o: F, L, z, speed, q, data, bag, rig, calm, land(unit, глубина): плита упала
	function Plates.new(o)
		local F, L, z, bag, q = o.F, o.L, o.z, o.bag, o.q
		local half, long = o.data.half * z, o.data.long * z
		local self = { units = {}, F = F, L = L, z = z, half = half }
		local hidden = {}
		bag:undo(function()
			for b in hidden do
				if b.Parent then
					b.LocalTransparencyModifier = 0
				end
			end
		end)
		local groups = {}
		for m = -1, math.ceil(L / long) do
			for i, p in o.data.plates do
				local c, s = p[1] * z, p[2] * z + m * long
				local D = Plates.deep(c, s, L, half, z)
				local w = p[3] * z
				-- у концов каньона плита берётся, только если её середина над ямой: за краем земля цела
				local inside = s > 0 and s < L
				if (D < 0.98 or inside and D < 2.3 and q.big) and s < q.far + 12 then
					local id = p[5] + (m + 2) * 1000
					local u = { name = "wplate" .. i, base = F * CF(0, 0, -m * long), mid = (F * CF(c, 0, -s)).Position, c = c, s = s, D = D, w = w * 2, thick = p[4] * z, n = i * 7 + m * 131, side = c < 0 and -1 or 1, arr = math.max(0, s) / o.speed }
					local g = groups[id] or { n = 0, c = 0, s = 0, seed = id * 3 + 1 }
					groups[id] = g
					g.n += 1
					g.c += c
					g.s += s
					u.g = g
					table.insert(self.units, u)
				end
			end
		end
		for _, g in groups do
			g.c, g.s = g.c / g.n, g.s / g.n
			g.D = Plates.deep(g.c, g.s, L, half, z)
			g.arr = math.max(0, g.s) / o.speed
			g.h = hash(g.seed, 1)
		end
		table.sort(self.units, function(a, b)
			return a.s < b.s
		end)
		local ready = 0
		function self.scan(few)
			while few > 0 and ready < #self.units do
				few -= 1
				ready += 1
				local u = self.units[ready]
				local y, b = look(u.mid, F.Y)
				if y and math.abs(y - F.Y) < 1.2 and b:IsA("BasePart") then
					u.y, u.b, u.own, u.color, u.mat, u.flat = y, b, cell(b), b.Color, b.Material, true
				end
			end
			return ready >= #self.units
		end

		local K = V(10, 10, 10) * z
		local function dress(u)
			local color = u.color:Lerp(Config.STONE, 0.06 + 0.14 * hash(u.n, 41))
			u.h = bag:keep(Forms.take(u.name, color, u.mat == Enum.Material.Neon and SMOOTH or u.mat, 0))
			if not u.own and (u.D < 1 or u.side > 0) then -- цельный пол: глубину рисует тёмная подложка
				u.bed = bag:keep(Forms.take(u.name, Config.DEEP:Lerp(Color3.new(), 0.55), SMOOTH, 0))
				local p = u.base:PointToObjectSpace(u.mid)
				Forms.put(u.bed, CF(0, 0.05, 0) * u.base * CF(p) * CF(-p * 1.08), V(10.8 * z, 0.02, 10.8 * z))
			end
		end
		local function hush(u)
			u.hush, u.cells = true, {}
			if not u.own then
				return
			end
			for _, b in workspace:GetPartBoundsInBox(CF(u.mid.X, u.y - C / 2, u.mid.Z), V(u.w * 1.1 + C, 1, u.w * 1.1 + C)) do
				if cell(b) and not hidden[b] and #b:GetChildren() == 0 and math.abs(b.Position.Y + C / 2 - u.y) < 0.6 then
					local r = F:PointToObjectSpace(b.Position)
					local D = Plates.deep(r.X, -r.Z, L, half, z)
					if D < 0.96 or math.abs(r.X) < half * 1.88 and -r.Z > -1 and -r.Z < L then
						hidden[b] = { D = D }
						table.insert(u.cells, b)
					end
				end
			end
		end
		-- то, что открылось глубже, когда сервер сломал верх: каньон не должен быть забит блоками. Под людьми оставляем
		local function clear(near)
			local box = F * CF(0, -36 * z - 1, -L / 2)
			for _, b in workspace:GetPartBoundsInBox(box, V(half * 3.7, 66 * z, L + 8)) do
				if not hidden[b] and cell(b) and b.Position.Y < F.Y - 1 and #b:GetChildren() == 0 then
					local r = F:PointToObjectSpace(b.Position)
					local D = Plates.deep(r.X, -r.Z, L, half, z)
					local free = D < 1.02 or r.X > 0 and r.X < half * 1.85 and -r.Z > 0 and -r.Z < L -- справа плиты оседают: под ними тоже пусто
					for _, m in near do
						free = free and V(m.X - b.Position.X, 0, m.Z - b.Position.Z).Magnitude > C * 1.3
					end
					if free then
						hidden[b] = { D = D }
					end
				end
			end
		end

		-- зона C: сколько прошло движения, с перелётом и тяжёлой посадкой
		local function heave(u)
			return u <= 0 and 0 or 1 - math.exp(-3.6 * u) * (math.cos(5.2 * u) + 0.5 * math.sin(5.2 * u))
		end
		local slow = o.slow or 1 -- длинная сцена растягивает
		local parts, cfs, sweep = {}, {}, 0.3
		function self.step(t, fade)
			table.clear(parts)
			table.clear(cfs)
			local near = env.people(o.rig)
			local eye = env.eye()
			if t > sweep and fade <= 0 then
				sweep = t + 0.15
				clear(near)
			end
			for _, u in self.units do
				local lt = t - u.arr
				if not u.flat or u.gone or lt < -0.1 then
					continue
				end
				if not u.h then
					dress(u)
				end
				if not u.hush and lt > -0.06 then
					hush(u)
				end
				local g = u.g
				local h1, h2, h3 = hash(g.seed, 2), hash(g.seed, 3), hash(u.n, 4)
				local glt = t - g.arr
				local calm = 1
				for _, m in near do -- под ногами игрока земля держится
					calm *= ss(1 + u.w * 0.3, 5 + u.w * 0.5, V(m.X - u.mid.X, 0, m.Z - u.mid.Z).Magnitude)
				end
				local back = 1 - fade
				local y, out, tilt, yaw, roll = 0, 0, 0, 0, 0 -- вверх, от оси, верх наружу (+) или к оси (-)
				local hum = math.sin(t * (34 + 15 * h3) + u.n) * (lt > 0 and 1 or 0)
				if g.D < 1 then
					local zone = g.D < 0.44 and Config.Centre or Config.Near
					local go = zone.wait[1] + zone.wait[2] * g.h + 0.22 * g.D + 0.06 * h3
					local k = ss(0, go, glt)
					y = -1.1 * z * k + 0.13 * hum * (1 - k * 0.5)
					out = zone.open * z * k * (0.6 + 0.8 * h1) * (g.D < 0.44 and 1 or 0.4)
					tilt = -math.rad(mix(zone.tilt, h2)) * k ^ 1.6
					local f = (glt - go) * (calm > 0.5 and 1 or 0)
					if f > 0 then
						-- опоры нет: сначала валится внутрь вокруг внешнего края, потом падает, и массив разваливается на свои куски
						local own = ss(0.12, 0.6, f)
						y -= 0.5 * Config.Fall * f * f * (0.8 + 0.4 * h1)
						out -= (4 + 7 * h2) * z * f + own * 3 * z * (h3 - 0.5)
						tilt -= (1.0 + 1.5 * h1) * f + own * (h3 - 0.3) * f
						yaw = (h3 - 0.5) * 1.6 * f * own
						roll = (hash(u.n, 6) - 0.5) * 2.4 * f * own
						if not u.cut then
							u.cut = true
							if o.fall then
								o.fall(u)
							end
						end
						if y < -o.data.deep * z * 0.72 and not u.hit then
							u.hit = true
							if o.land then
								o.land(u)
							end
						end
						if y < -o.data.deep * z - 8 then
							u.gone = true
							bag:drop(u.h)
							continue
						end
					end
				else
					-- у концов каньона и у дальнего края плиты ходят слабее
					local reach = ss(-4 * z, 30 * z, g.s) * (1 - 0.75 * ss(L - 34 * z, L, g.s)) * (1.25 - 0.32 * (g.D - 1))
					local u0 = glt / slow - 0.26 - 0.3 * g.h - 0.2 * (g.D - 1)
					local k = heave(u0 / 1.15) * reach
					local more = heave((glt / slow - 1.7 - 1.3 * h1) / 0.8) * reach -- второй толчок
					y = 0.1 * hum * math.exp(-math.max(0, lt) * 0.7)
					if u.side < 0 then
						y += mix(Config.Lift, h1) * z * k - 1.8 * z * more
						out = mix(Config.LiftOut, h2) * z * k
						tilt = math.rad(mix(Config.LiftTilt, h3 * 0.3 + h1 * 0.7)) * (k + 0.18 * more)
					else
						y -= mix(Config.Drop, h1) * z * (k * 0.8 + 0.3 * more)
						out = -mix(Config.DropIn, h2) * z * k
						tilt = -math.rad(mix(Config.DropTilt, h3 * 0.3 + h2 * 0.7)) * (k * 0.85 + 0.25 * more)
						-- ЦЕПНОЕ ОБРУШЕНИЕ: соседи упали, и часть правого края уходит следом
						local f = glt - (1.55 + 1.2 * g.h) * slow
						if g.h > 0.66 and g.D < 1.75 and f > 0 and reach > 0.5 and calm > 0.5 then
							y -= 0.42 * Config.Fall * f * f
							out -= 9 * z * f
							tilt -= 1.1 * f
							if not u.cut then
								u.cut = true
								if o.fall then
									o.fall(u, true)
								end
							end
							if y < -o.data.deep * z * 0.72 and not u.hit then
								u.hit = true
								if o.land then
									o.land(u, true)
								end
							end
							if y < -o.data.deep * z - 12 then
								u.gone = true
								bag:drop(u.h)
								continue
							end
						end
					end
					roll = (h3 - 0.5) * 0.3 * k
					y, out, tilt, roll = y * calm * back, out * calm * back, tilt * calm * back, roll * calm * back
				end
				if y > 0 then -- у самой камеры не встаёт: закрыла бы весь экран
					y *= ss(u.w * 0.4, u.w * 0.5 + 12, (eye - u.mid).Magnitude)
				end
				-- ось поворота: у поднятых и осевших внешний край, у падающих середина массива
				local gc = g.D < 1 and g.c or g.c + u.side * u.w * 0.45
				local pivot = CF(gc, 0, -g.s)
				local move = CF(out * u.side, y, 0) * pivot * ANG(0, 0, -tilt * u.side) * ANG(roll, yaw, 0) * pivot:Inverse()
				local cf = F * move * F:Inverse() * u.base * CF(0, 0.03 + (u.y - F.Y), 0)
				u.moved, u.lean = V(out, y, 0).Magnitude, math.abs(tilt) -- смотрят тесты
				u.drop = y
				local h = u.h
				if h.k and u.sized then
					table.insert(parts, h.parts[1])
					table.insert(cfs, cf * CF(h.k.at * 10 * z))
				else
					u.sized = true
					Forms.put(h, cf, K)
				end
				if fade > 0 then
					Forms.fade(h, fade)
					if u.bed then
						Forms.fade(u.bed, fade)
					end
				end
			end
			if parts[1] then
				workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			end
			for b in hidden do
				if b.Parent then
					b.LocalTransparencyModifier = 1 - fade
				else
					hidden[b] = nil
				end
			end
		end
		function self.hiding()
			local n = 0
			for _ in hidden do
				n += 1
			end
			return n
		end
		return self
	end
	return Plates
end
