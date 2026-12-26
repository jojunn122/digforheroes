-- ОБЩИЙ КОНТУР: несколько зон удара (круги, кольца, полосы, квадраты) сливаются в одно пятно. Только геометрия, рисует WillFx (прогноз Seer's Will).
-- Фигуры те же, что в SkillShapes: { a, r }, { a, r, inner }, { a, b, r } (полоса с круглыми концами, как считает hits), { a, box, square }
local Outline = {}
local PI, TAU, V3 = math.pi, math.pi * 2, Vector3.new

local function toBar(x, z, a, b)
	local ux, uz = b.X - a.X, b.Z - a.Z
	local k = ux * ux + uz * uz
	local t = k > 1e-6 and math.clamp(((x - a.X) * ux + (z - a.Z) * uz) / k, 0, 1) or 0
	return math.sqrt((x - a.X - ux * t) ^ 2 + (z - a.Z - uz * t) ^ 2)
end
-- точка внутри фигуры. eps: на сколько глубже края
local function inside(s, x, z, eps)
	if s.square then
		return math.max(math.abs(x - s.a.X), math.abs(z - s.a.Z)) < s.box - eps
	end
	local d = s.b and toBar(x, z, s.a, s.b) or math.sqrt((x - s.a.X) ^ 2 + (z - s.a.Z) ^ 2)
	return d < s.r - eps and (not s.inner or d > s.inner + eps)
end
Outline.inside = inside

-- край одной фигуры кусками: дуга { c, r, a, b } или отрезок { p, q }
local function edges(s)
	local a = s.a
	if s.square then
		local h, out = s.box, {}
		local at = { V3(a.X - h, 0, a.Z - h), V3(a.X + h, 0, a.Z - h), V3(a.X + h, 0, a.Z + h), V3(a.X - h, 0, a.Z + h) }
		for i = 1, 4 do
			out[i] = { p = at[i], q = at[i % 4 + 1] }
		end
		return out
	end
	local ux, uz = s.b and s.b.X - a.X or 0, s.b and s.b.Z - a.Z or 0
	local len = math.sqrt(ux * ux + uz * uz)
	if len < 0.5 then
		local out = { { c = a, r = s.r, a = 0, b = TAU } }
		if s.inner and s.inner > 0.3 then
			out[2] = { c = a, r = s.inner, a = 0, b = TAU }
		end
		return out
	end
	local turn = math.atan2(uz, ux)
	local side = V3(-uz, 0, ux) / len * s.r
	return { { p = a + side, q = s.b + side }, { p = a - side, q = s.b - side }, { c = s.b, r = s.r, a = turn - PI / 2, b = turn + PI / 2 }, { c = a, r = s.r, a = turn + PI / 2, b = turn + PI * 1.5 } }
end
local function spot(e, t)
	if e.c then
		local w = e.a + (e.b - e.a) * t
		return e.c.X + math.cos(w) * e.r, e.c.Z + math.sin(w) * e.r
	end
	return e.p.X + (e.q.X - e.p.X) * t, e.p.Z + (e.q.Z - e.p.Z) * t
end
local function same(s, q)
	return (s.a - q.a).Magnitude < 0.1 and math.abs((s.r or 0) - (q.r or 0)) < 0.1 and s.inner == q.inner and s.square == q.square and (s.b == nil) == (q.b == nil) and (not s.b or (s.b - q.b).Magnitude < 0.1)
end

-- круг, в который фигура влезает целиком: по нему сразу отбрасываем далёких
local function hull(s)
	local r = s.square and s.box * 1.415 or s.r
	return s.b and (s.a + s.b) / 2 or s.a, s.b and r + (s.b - s.a).Magnitude / 2 or r
end
local function near(s, q)
	local a, r = hull(s)
	local b, w = hull(q)
	return (a.X - b.X) ^ 2 + (a.Z - b.Z) ^ 2 < (r + w) ^ 2
end

-- groups: { { фигура, ... }, ... } по очереди ударов. Вернёт куски края с полями g (номер группы) и s (чья это сторона). Край внутри своей группы и тех, кто бьёт раньше, выброшен.
-- fine: сколько точек пробовать на куске
function Outline.trace(groups, fine)
	local out, seen = {}, {}
	for g, list in groups do
		local first = #seen
		for _, s in list do
			table.insert(seen, s)
		end
		for i, s in list do
			local twin = false
			for k = 1, first + i - 1 do
				twin = twin or same(seen[k], s)
			end
			if twin then
				continue
			end
			local by = {}
			for _, q in seen do
				if q ~= s and near(s, q) then
					table.insert(by, q)
				end
			end
			local function free(x, z)
				for _, q in by do
					if inside(q, x, z, 0.04) then
						return false
					end
				end
				return true
			end
			for _, e in edges(s) do
				local long = e.c and (e.b - e.a) * e.r or (e.q - e.p).Magnitude
				local n = math.clamp(math.ceil(long / 1.1), 6, fine or 48)
				local function open(t)
					return free(spot(e, t))
				end
				-- где край выходит наружу и где прячется: точное место ищем делением пополам
				local function cross(t0, t1, was)
					for _ = 1, 7 do
						local m = (t0 + t1) / 2
						if open(m) == was then
							t0 = m
						else
							t1 = m
						end
					end
					return (t0 + t1) / 2
				end
				local was, from = open(0), 0
				local function close(t)
					if (t - from) * long > 0.15 then
						if e.c then
							table.insert(out, { g = g, s = s, c = e.c, r = e.r, a = e.a + (e.b - e.a) * from, b = e.a + (e.b - e.a) * t })
						else
							table.insert(out, { g = g, s = s, p = e.p:Lerp(e.q, from), q = e.p:Lerp(e.q, t) })
						end
					end
				end
				for k = 1, n do
					local now = open(k / n)
					if now ~= was then
						local t = cross((k - 1) / n, k / n, was)
						if was then
							close(t)
						else
							from = t
						end
						was = now
					end
				end
				if was then
					close(1)
				end
			end
		end
	end
	return out
end

-- отрезки фигуры на высоте от z0 до z1, вписанные: полоска целиком внутри
local function chords(s, z0, z1)
	local a = s.a
	if s.square then
		if z0 < a.Z - s.box or z1 > a.Z + s.box then
			return {}
		end
		return { { a.X - s.box, a.X + s.box } }
	end
	if not s.b then
		local dz = math.max(math.abs(z0 - a.Z), math.abs(z1 - a.Z))
		if dz >= s.r then
			return {}
		end
		local h = math.sqrt(s.r * s.r - dz * dz)
		if s.inner then
			local near = z0 <= a.Z and z1 >= a.Z and 0 or math.min(math.abs(z0 - a.Z), math.abs(z1 - a.Z))
			if near < s.inner then
				local hole = math.sqrt(s.inner * s.inner - near * near)
				return hole < h and { { a.X - h, a.X - hole }, { a.X + hole, a.X + h } } or {}
			end
		end
		return { { a.X - h, a.X + h } }
	end
	-- полоса: выпуклая, поэтому берём общее у верхнего и нижнего среза
	local function cut(z)
		local x0, x1 = math.huge, -math.huge
		for _, c in { a, s.b } do
			local d = math.abs(z - c.Z)
			if d < s.r then
				local h = math.sqrt(s.r * s.r - d * d)
				x0, x1 = math.min(x0, c.X - h), math.max(x1, c.X + h)
			end
		end
		local e = edges(s)
		for i = 1, 2 do
			local p, q = e[i].p, e[i].q
			if p and math.abs(q.Z - p.Z) > 1e-4 then
				local t = (z - p.Z) / (q.Z - p.Z)
				if t >= 0 and t <= 1 then
					local x = p.X + (q.X - p.X) * t
					x0, x1 = math.min(x0, x), math.max(x1, x)
				end
			end
		end
		return x0, x1
	end
	local p0, p1 = cut(z0)
	local q0, q1 = cut(z1)
	local x0, x1 = math.max(p0, q0), math.min(p1, q1)
	return x1 > x0 and { { x0, x1 } } or {}
end
-- заливка пятна полосками, которые нигде не ложатся друг на друга: иначе прозрачные слои темнеют там, где зоны пересеклись.
-- Вернёт { x0, x1, z0, z1 }, не больше cap штук
function Outline.fill(list, step, cap)
	local z0, z1 = math.huge, -math.huge
	for _, s in list do
		local r = s.square and s.box or s.r
		for _, p in { s.a, s.b or s.a } do
			z0, z1 = math.min(z0, p.Z - r), math.max(z1, p.Z + r)
		end
	end
	if z1 <= z0 then
		return {}
	end
	for _ = 1, 12 do
		local out, last = {}, {}
		local n = math.max(1, math.ceil((z1 - z0) / step))
		local h = (z1 - z0) / n
		for i = 1, n do
			local a, b = z0 + (i - 1) * h, z0 + i * h
			local cuts = {}
			for _, s in list do
				for _, c in chords(s, a, b) do
					table.insert(cuts, c)
				end
			end
			table.sort(cuts, function(p, q)
				return p[1] < q[1]
			end)
			local row = {}
			for _, c in cuts do
				local top = row[#row]
				if top and c[1] <= top[2] + 0.05 then
					top[2] = math.max(top[2], c[2])
				else
					table.insert(row, { c[1], c[2], a, b })
				end
			end
			for k, c in row do
				-- такая же полоска прямо под прошлой: одна подлиннее
				local up = last[k]
				if #row == #last and up and math.abs(up[1] - c[1]) < 0.02 and math.abs(up[2] - c[2]) < 0.02 then
					up[4] = b
					row[k] = up
				elseif c[2] - c[1] > 0.25 then
					table.insert(out, c)
				end
			end
			last = row
		end
		if #out <= cap then
			return out
		end
		step *= 1.35
	end
	return {}
end

-- отдельно простые круги, которых никто не касается, отдельно всё остальное
function Outline.split(list)
	local rounds, rest = {}, {}
	for _, s in list do
		local alone = not (s.b or s.inner or s.square)
		for _, q in list do
			alone = alone and (q == s or not near(s, q))
		end
		table.insert(alone and rounds or rest, s)
	end
	return rounds, rest
end

-- отдельные острова пятна: по одной точке в середине каждого, и вторым списком, на каком острове каждая фигура
function Outline.islands(list)
	local own = {}
	for i = 1, #list do
		own[i] = i
	end
	local function root(i)
		while own[i] ~= i do
			i = own[i]
		end
		return i
	end
	for i, s in list do
		for k = i + 1, #list do
			if root(i) ~= root(k) and near(s, list[k]) then
				local q, touch = list[k], false
				for _, pair in { { s, q }, { q, s } } do
					for _, e in edges(pair[1]) do
						for t = 0, 1, 1 / 16 do
							local x, z = spot(e, t)
							touch = touch or inside(pair[2], x, z, 0)
						end
					end
				end
				if touch then
					own[root(k)] = root(i)
				end
			end
		end
	end
	local sum, order = {}, {}
	for i, s in list do
		local k = root(i)
		if not sum[k] then
			sum[k] = { Vector3.zero, 0 }
			table.insert(order, k)
		end
		sum[k][1] += s.b and (s.a + s.b) / 2 or s.a
		sum[k][2] += 1
	end
	local out, place = {}, {}
	for i, k in order do
		out[i] = sum[k][1] / sum[k][2]
		place[k] = i
	end
	local at = {}
	for i = 1, #list do
		at[i] = place[root(i)]
	end
	return out, at
end

return Outline
