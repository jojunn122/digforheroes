--!strict
-- Foam strands that run over the water surface: up the face, under the lip and over the crown.
-- Textures are projected from the faces of each water section, so they follow the skinned mesh.
local Assets = script.Parent.Assets
local WaveFlow = {}
WaveFlow.__index = WaveFlow
local F = Enum.NormalId
-- face, texture, tile U, tile V, scroll axis, speed (studs per second, sign = direction), transparency
WaveFlow.Layers = {
	{ F.Left, "Flow", 150, 210, "V", 62, 0.10 }, { F.Left, "Flow", 84, 124, "V", 108, 0.40 },
	{ F.Bottom, "Swirl", 230, 92, "U", 84, 0.15 },
	{ F.Top, "Swirl", 230, 92, "U", 84, 0.05 },
}
-- The foam runs on a light shell (Assets.WaveSkin) that hugs the wave. Scrolling costs the engine about 5 ms a frame on a desktop,
-- however it is split up, so slow machines get the foam without the scroll (self.still).
WaveFlow.Rate = 30
local WHITE = { F.Left, F.Right, F.Top }

function WaveFlow.new(model: Instance, turn: number)
	local K = require(script.Parent.Fx).K
	local sections = {}
	for _, p in model:GetChildren() do
		if p:IsA("MeshPart") and p.Name:find("Skin") then
			local s = { home = p, flow = {}, white = {} }
			for i, l in WaveFlow.Layers do
				local t = Instance.new("Texture")
				t.Name, t.Face, t.Texture, t.ZIndex = "Flow", l[1], Assets:GetAttribute(l[2]) or "", i
				t.StudsPerTileU, t.StudsPerTileV, t.Color3 = l[3] * K, l[4] * K, Color3.fromRGB(226, 246, 250)
				s.flow[i] = { t = t, l = l, phase = i * 37 }
			end
			for i, face in WHITE do -- extra torn foam that floods the surface when the waves hit
				local t = Instance.new("Texture")
				t.Name, t.Face, t.Texture, t.ZIndex, t.StudsPerTileU, t.StudsPerTileV = "White", face, Assets:GetAttribute("Flow") or "", 20 + i, 58 * K, 88 * K
				s.white[i] = { t = t, phase = i * 19 }
			end
			table.insert(sections, s)
		end
	end
	return setmetatable({ K = K, sections = sections, turn = turn / 2 }, WaveFlow)
end
function WaveFlow.update(self: any, t: number, strength: number, foam: number, gone: number)
	local K = self.K
	local flowOn, whiteOn = strength > 0.01, foam > 0 and gone < 1
	local slot = math.floor(t * WaveFlow.Rate + self.turn)
	if slot == self.slot then return end
	if self.still and self.slot and strength == self.strength and foam == 0 and gone == 0 then return end
	self.strength = strength
	self.slot = slot
	for _, s in self.sections do
		if flowOn ~= s.flowOn then s.flowOn = flowOn; for _, d in s.flow do d.t.Parent = if flowOn then s.home else nil end end
		if whiteOn ~= s.whiteOn then s.whiteOn = whiteOn; for _, d in s.white do d.t.Parent = if whiteOn then s.home else nil end end
		if flowOn then
			for _, d in s.flow do
				local l = d.l
				local run, sway = d.phase + t * l[6], d.phase + 9 * math.sin(t * 0.7 + d.phase)
				d.t.Transparency = 1 - (1 - l[7]) * strength
				if l[5] == "V" then d.t.OffsetStudsV, d.t.OffsetStudsU = run % l[4] * K, sway * K else d.t.OffsetStudsU, d.t.OffsetStudsV = run % l[3] * K, sway * K end
			end
		end
		if whiteOn then
			for _, d in s.white do
				d.t.Transparency = 1 - 0.95 * foam * (1 - gone)
				d.t.OffsetStudsU, d.t.OffsetStudsV = (t * 21 + d.phase) % 58 * K, (t * 170 + d.phase) % 88 * K
			end
		end
	end
end
return WaveFlow
