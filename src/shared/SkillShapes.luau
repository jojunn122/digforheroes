-- Форма удара. Одни и те же формы бьют по земле, по мобам и по игроку (когда скилл юзает босс).
local S = {}

-- у этих скиллов своя анимация: stretch рисует Fx.stretch, blade рисует client/Blade
S.Anim = { cannon = "stretch", stomp = "stretch", crescent = "blade", cross = "blade" }

local function flat(v)
	local f = Vector3.new(v.X, 0, v.Z)
	return f.Magnitude > 0.05 and f.Unit or Vector3.new(0, 0, -1)
end

-- возвращает список фигур: { a = точка, r = радиус } (круг), { a =, b =, r = } (капсула)
-- или { a =, r =, inner = } (кольцо: внутри inner безопасно)
-- len: дальность для cannon и stomp
function S.make(kind, radius, origin, target, rng, len)
	local out = {}
	if kind == "beam" then
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		table.insert(out, { a = origin, b = origin + d * radius * 3.4, r = radius * 0.5 })
	elseif kind == "cannon" then
		-- узкая длинная линия от себя
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		table.insert(out, { a = origin, b = origin + d * (len or radius * 7), r = radius })
	elseif kind == "stomp" then
		-- круг перед собой, не дальше len
		local d = target - origin
		local far = len or radius * 1.5
		table.insert(out, { a = d.Magnitude > far and origin + d.Unit * far or target, r = radius })
	elseif kind == "crescent" then
		-- широкая плоская волна: три линии рядом, первая по центру. w: половина ширины, d: направление
		local d = target - origin
		d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0)
		local side = d:Cross(math.abs(d.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis).Unit
		local r = radius / 2
		for _, k in { 0, -1, 1 } do
			local a = origin + side * k * r
			table.insert(out, { a = a, b = a + d * (len or radius * 7), r = r, w = radius, d = d })
		end
	elseif kind == "cross" then
		-- круг перед собой, не дальше len. d: куда рывок
		local d = target - origin
		local far = len or radius * 2
		table.insert(out, { a = d.Magnitude > far and origin + d.Unit * far or target, r = radius, d = d.Magnitude > 0.05 and d.Unit or Vector3.new(0, -1, 0) })
	elseif kind == "drill" then
		table.insert(out, { a = target, b = target - Vector3.new(0, radius * 3.6, 0), r = radius * 0.5 })
	elseif kind == "storm" then
		table.insert(out, { a = target, r = radius * 0.6 })
		for i = 1, 5 do
			local ang = i / 5 * math.pi * 2 + rng:NextNumber() * 0.8
			local dist = radius * (0.8 + rng:NextNumber() * 0.4)
			table.insert(out, { a = target + Vector3.new(math.cos(ang) * dist, 0, math.sin(ang) * dist), r = radius * 0.5 })
		end
	elseif kind == "slash" then
		local f = flat(target - origin)
		local side = Vector3.new(-f.Z, 0, f.X)
		for i = -2, 2 do
			table.insert(out, { a = target + side * i * radius * 0.62 - f * math.abs(i) * radius * 0.22, r = radius * 0.55 })
		end
	elseif kind == "meteor" then
		table.insert(out, { a = target, r = radius * 1.1 })
	else
		table.insert(out, { a = target, r = radius })
	end
	return out
end

function S.delay(kind)
	-- время замаха: пока тянутся руки или нога, пока наливается светом меч
	return kind == "crescent" and 0.4 or kind == "cross" and 0.3 or kind == "meteor" and 0.55 or kind == "cannon" and 0.35 or kind == "stomp" and 0.45 or 0.12
end

local function dist(p, shape, is2d)
	local a, b = shape.a, shape.b
	if is2d then
		p = Vector3.new(p.X, 0, p.Z)
		a = Vector3.new(a.X, 0, a.Z)
		b = b and Vector3.new(b.X, 0, b.Z)
	end
	if not b then
		return (p - a).Magnitude
	end
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = len2 > 1e-6 and math.clamp((p - a):Dot(ab) / len2, 0, 1) or 0
	return (p - (a + ab * t)).Magnitude
end

-- pad: запас на размер цели
function S.hits(shapes, p, pad, is2d)
	for _, sh in shapes do
		local d = dist(p, sh, is2d)
		if d <= sh.r + pad and (not sh.inner or d >= sh.inner - pad) then
			return true
		end
	end
	return false
end

function S.bounds(shapes)
	local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, sh in shapes do
		local r = Vector3.one * sh.r
		for _, p in { sh.a, sh.b or sh.a } do
			lo = lo:Min(p - r)
			hi = hi:Max(p + r)
		end
	end
	return lo, hi
end

return S
