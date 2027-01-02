--!strict
-- The set stands far above the map as one temporary folder. Everything is cloned from Assets.
local Stage = {}
function Stage.build(origin: CFrame, assets: Folder): Folder
	local f = Instance.new("Folder")
	f.Name = "QuakeStage"
	for _, n in { "Set", "Arena" } do
		local m = (assets:FindFirstChild(n) :: Model):Clone()
		for _, p in m:GetChildren() do if p:IsA("BasePart") then p.CFrame = origin * p.CFrame end end
		m.Parent = f
	end
	for _, n in { "WaveA", "WaveB", "Plume" } do (assets:FindFirstChild(n) :: Model):Clone().Parent = f end
	return f
end
return Stage
