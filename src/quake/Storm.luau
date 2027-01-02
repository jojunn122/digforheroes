--!strict
-- Storm lighting for the cutscene stage. apply() remembers everything it touches, restore() puts it back.
local Lighting = game:GetService("Lighting")
local Storm = {}
local Assets = script.Parent.Assets
Storm.Settings = {
	ClockTime = 14.2, GeographicLatitude = 28, Brightness = 2.1, ExposureCompensation = 0.34,
	Ambient = Color3.fromRGB(96, 104, 112), OutdoorAmbient = Color3.fromRGB(146, 158, 168), ColorShift_Top = Color3.fromRGB(0, 0, 0),
	EnvironmentDiffuseScale = 0, EnvironmentSpecularScale = 0.35, ShadowSoftness = 0.25, GlobalShadows = true,
}
function Storm.apply()
	local saved: { [string]: any }, moved, made = {}, {}, {}
	for k, v in Storm.Settings do saved[k] = (Lighting :: any)[k]; (Lighting :: any)[k] = v end
	for _, d in Lighting:GetChildren() do
		if d:IsA("Atmosphere") or d:IsA("PostEffect") or d:IsA("Sky") then table.insert(moved, d); d.Parent = nil end
	end
	local clouds = workspace.Terrain:FindFirstChildWhichIsA("Clouds")
	if clouds then table.insert(moved, clouds); clouds.Parent = nil end
	local function add(class: string, parent: Instance, props: { [string]: any })
		local i = Instance.new(class); i.Name = "Quake" .. class
		for k, v in props do (i :: any)[k] = v end
		i.Parent = parent; table.insert(made, i); return i
	end
	local out = {
		atmosphere = add("Atmosphere", Lighting, { Density = 0.31, Offset = 0.1, Color = Color3.fromRGB(150, 168, 184), Decay = Color3.fromRGB(70, 88, 106), Glare = 0.2, Haze = 1.4 }),
		focus = add("DepthOfFieldEffect", Lighting, { FarIntensity = 0, NearIntensity = 0, FocusDistance = 12, InFocusRadius = 12 }),
		bloom = add("BloomEffect", Lighting, { Intensity = 0.55, Size = 26, Threshold = 1.35 }),
		color = add("ColorCorrectionEffect", Lighting, { Brightness = -0.02, Contrast = 0.14, Saturation = -0.06, TintColor = Color3.fromRGB(240, 248, 255) }),
		rays = add("SunRaysEffect", Lighting, { Intensity = 0.09, Spread = 0.7 }),
	}
	local sky = (Assets:FindFirstChild("StormSky") :: Sky):Clone()
	sky.Parent = Lighting
	table.insert(made, sky);
	(out :: any).base = -0.02
	local done = false
	return out, function()
		if done then return end
		done = true
		for _, i in made do i:Destroy() end
		for k, v in saved do (Lighting :: any)[k] = v end
		for _, i in moved do i.Parent = if i:IsA("Clouds") then workspace.Terrain else Lighting end
	end
end
return Storm
