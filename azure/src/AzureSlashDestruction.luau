--!native
-- РАЗРУШЕНИЯ. Плиты кратера, камни и крошка: только украшение, столкновений у них нет. Всё лежит в запасе заранее, в миг взрыва ничего не создаётся.
-- Движение каждой детали это формула от времени: толчок, тяжесть, один отскок. Повернуто по нормали: в стене осколки летят из стены, а падают всё равно вниз.
local Kit = require(script.Parent.Kit)
local Destruction = { dense = 1 }
local SETS, AWAY = 3, CFrame.new(0, 9000, 0)
local GRAVITY = 62
local sets, crumbs, nextCrumb, spots = {}, {}, 1, nil
local exp, cos, sin, min, max, rad = math.exp, math.cos, math.sin, math.min, math.max, math.rad
local function rnd(i, k)
	local v = sin(i * 127.1 + k * 311.7) * 43758.5453
	return v - math.floor(v)
end
local function smooth(a, c, x)
	local k = math.clamp((x - a) / (c - a), 0, 1)
	return k * k * (3 - 2 * k)
end

function Destruction.load(show, folder, breathe)
	spots = {}
	local plates, stones = {}, {}
	for j, p in show.spots do
		spots[j] = Vector3.new(p[1], p[2], p[3])
		plates[j] = Kit.build("plate" .. j - 1, Enum.Material.Slate, breathe)
	end
	for k = 0, 5 do
		stones[k] = Kit.build("stone" .. k, Enum.Material.Slate, breathe)
	end
	local function spare(kit, size, shadow)
		local part = kit.part:Clone()
		part.Size = kit.size * size
		part.CastShadow = shadow
		part.CFrame = AWAY
		part.Parent = folder
		return { part = part, mid = CFrame.new(kit.mid * size), size = size }
	end
	for s = 1, SETS do
		local set = { plates = {}, stones = {}, free = true }
		for j, kit in plates do
			set.plates[j] = spare(kit, 1, j % 2 == 0)
		end
		for i = 1, 64 do
			set.stones[i] = spare(stones[i % 6], i % 5 == 0 and 2.4 + 2.2 * rnd(i, 1) or 0.5 + 1.3 * rnd(i, 1), i % 5 == 0)
		end
		sets[s] = set
		breathe()
	end
	for i = 1, 72 do
		crumbs[i] = spare(stones[i % 6], 0.25 + 0.55 * rnd(i, 2), false)
		crumbs[i].t0 = -99
	end
end

local function rule(skip)
	local r = RaycastParams.new()
	r.FilterType, r.FilterDescendantsInstances, r.RespectCanCollide = Enum.RaycastFilterType.Exclude, skip, true
	return r
end
-- взрыв e попал в поверхность: берём свободный набор (нет свободного: самый старый)
function Destruction.boom(e, skip)
	if not e.normal then
		return -- в воздухе камням взяться неоткуда
	end
	local set
	for _, s in sets do
		if s.free or not set or not set.free and s.e.t0 < set.e.t0 then
			set = s
			if s.free then
				break
			end
		end
	end
	set.free, set.e = false, e
	local wall = e.normal.Y < 0.6
	local r = rule(skip)
	set.wall = wall
	for j, o in set.plates do -- плита есть только там, где под ней и правда есть пол или стена
		local p = spots[j] * (wall and 0.55 or 1)
		local from = e.frame * Vector3.new(p.X, 2, p.Z)
		o.home, o.on = p, (not wall or p.Magnitude < 9) and workspace:Raycast(from, e.normal * -3.2, r) ~= nil
	end
	-- пол под взрывом: на него падают камни
	local floor = workspace:Raycast(e.at + e.normal * 1.5, Vector3.new(0, -140, 0), r)
	set.floor = floor and floor.Position.Y or nil
	for i, o in set.stones do
		local a, h = rnd(i + e.seed, 3) * 2 * math.pi, 0.25 + 1.1 * rnd(i + e.seed, 4)
		local speed = (22 + 50 * rnd(i, 5)) * (o.size > 2 and 0.72 or 1.1)
		local d = Vector3.new(cos(a), h, sin(a))
		if wall then
			d = Vector3.new(cos(a) * 0.7, 0.5 + h, sin(a) * 0.7)
		end
		o.v = e.frame:VectorToWorldSpace(d.Unit * speed)
		o.from = e.frame * Vector3.new(cos(a) * 3 * rnd(i, 6), 0.4, sin(a) * 3 * rnd(i, 6))
		o.axis = Vector3.new(rnd(i, 7) - 0.5, rnd(i, 8) - 0.5, rnd(i, 9) - 0.5).Unit
		o.spin = 4 + 12 * rnd(i, 10)
		o.land = nil
		if set.floor then
			local drop = o.from.Y - set.floor - o.size * 0.3
			o.land = (o.v.Y + math.sqrt(max(0, o.v.Y * o.v.Y + 2 * GRAVITY * max(0, drop)))) / GRAVITY
		end
	end
end
-- полёт по дуге, один отскок, остановка
local function fly(o, u)
	local function air(at, v, w)
		return at + v * w - Vector3.new(0, 0.5 * GRAVITY * w * w, 0)
	end
	if not o.land or u < o.land then
		return air(o.from, o.v, u), u * o.spin
	end
	local hit = air(o.from, o.v, o.land)
	local v = Vector3.new(o.v.X * 0.38, min(16, (GRAVITY * o.land - o.v.Y) * 0.26), o.v.Z * 0.38)
	local hop = 2 * v.Y / GRAVITY
	local w = min(u - o.land, hop)
	local turn = o.land * o.spin + w * o.spin * 0.5
	local at = air(hit, v, w)
	local rest = u - o.land - hop
	if rest > 0 then
		at += Vector3.new(v.X, 0, v.Z) * (0.12 * (1 - exp(-rest * 8)))
	end
	return at, turn
end

-- крошка из-под летящего разреза
function Destruction.crumb(at, normal, dir, power, now)
	for _ = 1, math.max(1, math.round(3 * Destruction.dense)) do
		local o = crumbs[nextCrumb]
		local i = nextCrumb + math.floor(at.X * 3 + at.Z * 5)
		nextCrumb = nextCrumb % #crumbs + 1
		local side = dir:Cross(normal)
		side = side.Magnitude > 0.01 and side.Unit or Vector3.xAxis
		o.t0, o.from = now, at + normal * 0.2
		o.v = (side * ((rnd(i, 1) - 0.5) * 24) + normal * (9 + 15 * rnd(i, 2)) + dir * (14 * rnd(i, 3))) * (0.5 + 0.5 * power)
		o.axis, o.spin, o.land = Vector3.new(rnd(i, 4) - 0.5, 0.3, rnd(i, 5) - 0.5).Unit, 9 + 9 * rnd(i, 6), nil
		o.land = 2 * max(0.1, o.v.Y) / GRAVITY
	end
end

function Destruction.step(now)
	local parts, cfs = {}, {}
	local function put(o, cf)
		table.insert(parts, o.part)
		table.insert(cfs, cf and cf * o.mid or AWAY)
	end
	for _, set in sets do
		if not set.free then
			local e = set.e
			local u = now - e.t0
			if u > 4.1 then
				set.free = true
				for _, o in set.plates do
					put(o)
				end
				for _, o in set.stones do
					put(o)
				end
				continue
			end
			local sink = smooth(2.6, 4, u) * 4.5
			local big = set.wall and 0.55 or 1
			for j, o in set.plates do
				if o.on then
					local r = Vector3.new(o.home.X, 0, o.home.Z).Magnitude / big
					local w = u - 0.03 - r / 170
					if w > 0 then
						local out = Vector3.new(o.home.X, 0, o.home.Z).Unit
						local k = 1 - exp(-15 * w) * cos(8 * w) -- вылетела, чуть перелетела, осела
						local amp = exp(-((r - 11.5) / 5.5) ^ 2) * (0.65 + 0.7 * rnd(j + e.seed, 11))
						local hole = 1 - smooth(4, 9, r)
						local lift = (3.0 * amp - 1.7 * hole) * k * big
						local cf
						if j % 7 == 0 and r > 7 and r < 18 then -- крупные плиты подбрасывает целиком
							local v0, g = 24 + 15 * rnd(j, 12), 62
							local f = min(w, 2 * v0 / g)
							cf = CFrame.new(o.home + out * (9 * f * big) + Vector3.new(0, (v0 * f - 0.5 * g * f * f) * big + 0.3, 0)) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(out), f * 2.2 + 0.2) * CFrame.Angles(0, f * rnd(j, 13), 0)
						else
							cf = CFrame.new(o.home + out * (1.5 * amp * k * big) + Vector3.new(0, lift, 0)) * CFrame.fromAxisAngle(Vector3.yAxis:Cross(out), -0.62 * amp * k) * CFrame.Angles(0, (rnd(j, 14) - 0.5) * 0.4 * k * (amp + hole), 0)
						end
						put(o, e.frame * CFrame.new(0, -sink, 0) * cf)
					end
				else
					put(o)
				end
			end
			for i, o in set.stones do
				if i <= 64 * (0.4 + 0.6 * Destruction.dense) and u > 0.02 then
					local at, turn = fly(o, u - 0.02)
					put(o, CFrame.new(at - Vector3.new(0, sink, 0)) * CFrame.fromAxisAngle(o.axis, turn))
				end
			end
		end
	end
	for _, o in crumbs do
		local u = now - o.t0
		if u >= 0 and u < 1.5 then
			local at, turn = fly(o, u)
			put(o, CFrame.new(at - Vector3.new(0, smooth(0.9, 1.45, u), 0)) * CFrame.fromAxisAngle(o.axis, turn))
			o.live = true
		elseif o.live then
			o.live = false
			put(o)
		end
	end
	if #parts > 0 then
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end
return Destruction
