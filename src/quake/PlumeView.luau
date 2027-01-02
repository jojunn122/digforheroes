--!strict
-- Water thrown up where the waves meet. Scale and height follow the cutscene clock, so it can be scrubbed.
local Fx = require(script.Parent.Fx)
local PlumeView = {}
PlumeView.__index = PlumeView
PlumeView.Hit = 13.46
local FLIP = CFrame.Angles(0, math.pi, 0) -- imported parts are turned 180 degrees against the source axes
function PlumeView.new(model: Model, origin: CFrame)
	local parts = {}
	local K = Fx.K
	-- the torn sheets are repeated along the meeting line, each group with its own moment and size
	for g, d in { { -92, 0, 1 }, { -210, 0.12, 0.86 }, { 6, 0.10, 0.62 } } do
		for i, p in model:GetChildren() do
			if p:IsA("MeshPart") and p.Name:find("Fan") then
				local q = if g == 1 then p else p:Clone()
				if g > 1 then q.Name = "Copy"; q.Parent = model end
				table.insert(parts, { part = q, center = q:GetAttribute("Center") :: Vector3, size = q:GetAttribute("Full") :: Vector3, k = (0.84 + 0.05 * ((i + g * 2) % 6)) * d[3], wide = d[3], late = d[2] + (i % 4) * 0.045, sway = i * 1.7 + g,
					base = origin * CFrame.new(0, -6 * K, (d[1] + (Fx.mid or 0)) * K) * CFrame.Angles(0, -math.pi / 2 + (g - 1) * 0.12, 0) })
			elseif p:IsA("MeshPart") then
				p.Transparency = 1
			end
		end
	end
	local lace = {}
	for i = 1, 3 do
		local p = Instance.new("Part")
		p.Name, p.Transparency, p.Anchored, p.CanCollide, p.CanQuery, p.CastShadow, p.Size = "FloodFoam", 1, true, false, false, false, Vector3.new(1, 0.05, 1)
		local d = Instance.new("Decal")
		d.Face, d.Texture, d.Transparency, d.Parent = Enum.NormalId.Top, Fx.id("Lace"), 1, p
		p.Parent = model
		lace[i] = { p = p, d = d, y = 1.1 + i * 0.75, turn = i * 2.1, spin = (if i == 2 then -0.10 else 0.07), grow = 0.72 + 0.16 * i }
	end
	return setmetatable({ K = K, lace = lace, parts = parts, floor = origin * CFrame.new(0, -1 * K, 0) }, PlumeView)
end
function PlumeView.update(self: any, t: number)
	local a = t - PlumeView.Hit
	local K = self.K
	local g = 1 - math.exp(-math.max(a, 0) * 4.6)
	for _, d in self.parts do
		-- thrown up by the hit, slows down, tips over and rains back: plain ballistic height
		local e = a - d.late
		local h = 1.95 * e - 0.98 * e * e
		if e > 0 and h > 0.03 then
			local open = 1 - math.exp(-e * 3)
			local s = Vector3.new(0.35 + 0.95 * open + 0.55 * e, h * d.k, (0.42 + 0.58 * open + 0.16 * e) * d.wide)
			d.part.Transparency = math.clamp((e - 0.32) / 0.55, 0, 1) -- gone before the sheet folds
			d.part.Size = d.size * s * K
			d.part.CFrame = d.base * CFrame.Angles(0, 0, math.rad(3) * math.sin(e * 3 + d.sway)) * CFrame.new(d.center * s * K) * FLIP
		else
			d.part.Transparency = 1
		end
	end
	for _, d in self.lace do
		local r = (40 + 215 * g + 14 * a) * d.grow * K
		d.d.Transparency = if a <= 0 then 1 else math.clamp(1 - Fx.fade(a, 0, 0.25) + Fx.fade(a, 2.9, 3.9), 0.04, 1)
		if a > 0 then d.p.Size, d.p.CFrame = Vector3.new(r, 0.05, r), self.floor * CFrame.new(0, (d.y + 1) * K, 0) * CFrame.Angles(0, d.turn + d.spin * a, 0) end
	end
end
return PlumeView
