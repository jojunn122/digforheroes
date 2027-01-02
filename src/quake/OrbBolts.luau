--!strict
-- Lightning locked in a glass ball, like a plasma globe. Discharges leap from the fist to the glass, fork on the way,
-- re-draw their path about 24 times a second, drift, die and strike somewhere else. A second net of arcs crawls over the whole
-- inside of the glass. Both are spread evenly, so the ball is alive on every side and not only in front of the palm.
-- Solid neon parts on purpose: glass hides everything see-through behind it, beams and particles included.
local OrbBolts = {}
OrbBolts.__index = OrbBolts
local V, RGB = Vector3.new, Color3.fromRGB
local HOT, MID, TIP = RGB(232, 250, 255), RGB(70, 190, 255), RGB(38, 98, 240)
local BOLTS, STEPS, FORKS, FORK_STEPS, CREEP = 12, 8, 2, 4, 2
local WEB, WEB_STEPS, TWIG = 16, 7, 3
local TICK = 1 / 24

-- n evenly spaced directions on a sphere
local function spread(i: number, n: number): Vector3
	local y = 1 - 2 * (i - 0.5) / n
	local a, s = i * 2.39996, math.sqrt(1 - y * y)
	return V(math.cos(a) * s, y, math.sin(a) * s)
end
local function rod(parent: Instance): Part
	local p = Instance.new("Part")
	p.Name, p.Material, p.Size, p.Transparency, p.Anchored = "Bolt", Enum.Material.Neon, V(0.05, 0.05, 0.05), 1, true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow, p.Parent = false, false, false, false, parent
	return p
end
function OrbBolts.new(parent: Instance, seed: number)
	local self: any = { rng = Random.new(seed), bolts = {}, web = {} }
	for i = 1, BOLTS do
		local b = { rods = {}, forks = {}, creep = {}, dir = V(0, 1, 0), axis = V(1, 0, 0), dies = 0, born = 0, tick = (i - 1) / BOLTS * TICK, shown = false }
		for k = 1, STEPS do b.rods[k] = rod(parent) end
		for f = 1, FORKS do b.forks[f] = {}; for k = 1, FORK_STEPS do b.forks[f][k] = rod(parent) end end
		for c = 1, CREEP do b.creep[c] = { rod(parent), rod(parent), rod(parent) } end
		local d = rod(parent)
		d.Shape = Enum.PartType.Ball
		b.dot = d
		self.bolts[i] = b
	end
	for i = 1, WEB do
		local w = { rods = {}, twig = {}, dies = 0, born = 0, tick = (i - 1) / WEB * TICK, shown = false, dir = V(0, 1, 0), turn = 0 }
		for k = 1, WEB_STEPS do w.rods[k] = rod(parent) end
		for k = 1, TWIG do w.twig[k] = rod(parent) end
		self.web[i] = w
	end
	return setmetatable(self, OrbBolts)
end
local function each(b: any, f: (Part) -> ())
	for _, p in b.rods do f(p) end
	for _, l in b.forks do for _, p in l do f(p) end end
	for _, l in b.creep do for _, p in l do f(p) end end
	f(b.dot)
end
local function lay(p: Part, a: Vector3, b: Vector3, w: number, color: Color3)
	local len = (b - a).Magnitude
	p.Size = V(w, w, len + w * 0.8)
	if len > 1e-3 then p.CFrame = CFrame.lookAt((a + b) / 2, b) end
	p.Color = color
end
-- jagged path by halving: big bends first, then finer and finer teeth
local function path(rng: Random, a: Vector3, b: Vector3, steps: number, rough: number, bow: Vector3): { Vector3 }
	local pts = { [0] = a, [steps] = b }
	local span, amp = steps, (b - a).Magnitude * rough
	local first = true
	while span > 1 do
		local half = span // 2
		for i = half, steps - half, span do
			pts[i] = (pts[i - half] + pts[i + half]) / 2 + rng:NextUnitVector() * amp * rng:NextNumber(0.45, 1) + (if first then bow else Vector3.zero)
		end
		first = false
		span, amp = half, amp * 0.58
	end
	return pts
end
local function shade(k: number, heat: number): Color3
	local c = if k < 0.25 then HOT:Lerp(MID, k / 0.25) else MID:Lerp(TIP, (k - 0.25) / 0.75)
	return c:Lerp(HOT, heat * (0.75 - 0.35 * k))
end

-- at = centre, r = radius of the glass, out = direction the fist points, charge and flash = 0..1, live = false hides everything
function OrbBolts.update(self: any, t: number, at: Vector3, r: number, out: Vector3, charge: number, flash: number, live: boolean)
	local rng: Random = self.rng
	local count = if live then math.floor(5.5 + (BOLTS - 5) * charge) else 0
	for i, b in self.bolts do
		if i > count then
			if b.shown then b.shown = false; each(b, function(p) p.Transparency = 1 end) end
			continue
		end
		if t >= b.tick or t < b.tick - 1 then
			b.tick = t + TICK * rng:NextNumber(0.8, 1.25)
			if t >= b.dies or t < b.born then -- strike a new place
				b.born, b.dies = t, t + rng:NextNumber(0.10, 0.40)
				-- every bolt keeps its own sector of the ball, so together they always cover all of it
				local way = (spread(i, BOLTS) + rng:NextUnitVector() * 0.55).Unit
				b.dir, b.axis, b.bend = way, rng:NextUnitVector(), rng:NextUnitVector() * rng:NextNumber(0.10, 0.34)
			end
			b.dir = CFrame.fromAxisAngle(b.axis, rng:NextNumber(0.02, 0.16)) * b.dir
			local fresh = math.exp(-(t - b.born) * 14) -- the first instant of a strike is the brightest
			local heat = math.clamp(0.75 * flash + 0.8 * fresh, 0, 1)
			local w = r * (0.0125 + 0.0035 * charge) * (1 + 0.45 * flash + 0.8 * fresh)
			local glass = r * 0.955
			local tip = (b.dir + rng:NextUnitVector() * 0.10).Unit * glass
			-- bolts aimed back along the arm leave from its sides instead of hiding inside it
			local into = b.dir:Dot(out)
			local root = (b.dir + rng:NextUnitVector() * 0.5).Unit * r * 0.13
			if into < 0.1 then
				local flat = b.dir - out * into
				if flat.Magnitude < 0.25 then flat = out:Cross(b.axis) end
				root = flat.Unit * math.min(0.60, r * 0.55) + out * into * r * 0.35
			end
			local pts = path(rng, root, tip, STEPS, 0.24, b.bend * r)
			for k = 0, STEPS do if pts[k].Magnitude > glass then pts[k] = pts[k].Unit * glass end end
			for k = 1, STEPS do
				local f = k / STEPS
				lay(b.rods[k], at + pts[k - 1], at + pts[k], w * (1.30 - 0.70 * f), shade(f, heat))
			end
			for n, l in b.forks do
				local from = rng:NextInteger(2, STEPS - 2)
				local p0 = pts[from]
				local aim = (p0.Unit + rng:NextUnitVector() * 0.75).Unit * glass
				local e = p0:Lerp(aim, rng:NextNumber(0.45, 1))
				local q = path(rng, p0, e, FORK_STEPS, 0.24, Vector3.zero)
				for k = 1, FORK_STEPS do
					if q[k].Magnitude > glass then q[k] = q[k].Unit * glass end
					local f = (from + k) / (STEPS + FORK_STEPS)
					lay(l[k], at + q[k - 1], at + q[k], w * (0.80 - 0.12 * k), shade(f, heat * 0.7))
				end
			end
			-- creeping over the inside of the glass from the point of impact
			local turn0 = rng:NextNumber(0, 6.28)
			for n, l in b.creep do
				local side = b.dir:Cross(if math.abs(b.dir.Y) < 0.9 then V(0, 1, 0) else V(1, 0, 0)).Unit
				local axis = CFrame.fromAxisAngle(tip.Unit, turn0 + n * 2.09 + rng:NextNumber(-0.5, 0.5)) * side
				local p, a = tip, 0
				for k = 1, 3 do
					a += rng:NextNumber(0.10, 0.26) * (1 + 0.6 * flash)
					local nxt = (CFrame.fromAxisAngle((axis + rng:NextUnitVector() * 0.35).Unit, a) * tip).Unit * glass
					lay(l[k], at + p, at + nxt, w * (0.78 - 0.14 * k), shade(0.5 + 0.16 * k, heat * 0.6))
					p = nxt
				end
			end
			b.dot.Size, b.dot.CFrame, b.dot.Color = Vector3.one * w * (2.0 + 1.0 * heat), CFrame.new(at + tip), shade(0.2, heat)
			if not b.shown then b.shown = true; each(b, function(p) p.Transparency = 0 end) end
		end
	end
	-- the net: long arcs wandering over the inside of the glass, each around its own evenly spaced spot
	local arcs = if live then math.floor(WEB * (0.55 + 0.45 * charge) + 0.5) else 0
	local glass = r * 0.965
	for i, w in self.web do
		if i > arcs then
			if w.shown then
				w.shown = false
				for _, p in w.rods do p.Transparency = 1 end
				for _, p in w.twig do p.Transparency = 1 end
			end
			continue
		end
		if t >= w.tick or t < w.tick - 1 then
			w.tick = t + TICK * rng:NextNumber(0.9, 1.5)
			if t >= w.dies or t < w.born then
				w.born, w.dies = t, t + rng:NextNumber(0.18, 0.55)
				w.dir, w.turn = (spread(i, WEB) + rng:NextUnitVector() * 0.5).Unit, rng:NextNumber(0, 6.28)
			end
			w.turn += rng:NextNumber(-0.5, 0.5)
			local fresh = math.exp(-(t - w.born) * 12)
			local heat = math.clamp(0.8 * flash + 0.7 * fresh, 0, 1)
			local thick = r * (0.0120 + 0.0035 * charge) * (1 + 0.6 * flash + 0.5 * fresh)
			local function crawl(list: { Part }, from: Vector3, turn: number, stride: number, thin: number): { Vector3 }
				local pts, p = { from }, from
				for k, part in list do
					turn += rng:NextNumber(-0.75, 0.75)
					local side = p:Cross(if math.abs(p.Unit.Y) < 0.9 then V(0, 1, 0) else V(1, 0, 0)).Unit
					local axis = CFrame.fromAxisAngle(p.Unit, turn) * side
					local nxt = (CFrame.fromAxisAngle(axis, rng:NextNumber(0.6, 1.3) * stride) * p).Unit * glass
					local f = k / #list
					lay(part, at + p, at + nxt, thick * thin * (1.15 - 0.6 * f), shade(0.12 + 0.75 * f, heat))
					p = nxt
					table.insert(pts, p)
				end
				return pts
			end
			local pts = crawl(w.rods, (w.dir + rng:NextUnitVector() * 0.06).Unit * glass, w.turn, 0.26, 1)
			crawl(w.twig, pts[rng:NextInteger(3, 5)], w.turn + (if rng:NextNumber() < 0.5 then 1.2 else -1.2), 0.20, 0.7)
			if not w.shown then
				w.shown = true
				for _, p in w.rods do p.Transparency = 0 end
				for _, p in w.twig do p.Transparency = 0 end
			end
		end
	end
end
return OrbBolts
