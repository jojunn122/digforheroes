-- Тестовое место: включает сервер способности и ставит мишени, стены и помост для проверок.
local Storage = game:GetService("ReplicatedStorage")
local Server = require(Storage:WaitForChild("Azure"):WaitForChild("AzureSlashServer"))
local remote = Instance.new("RemoteEvent")
remote.Name = "AzureSlash"
remote.Parent = Storage
local folder = Instance.new("Folder")
folder.Name = "Dummies"
for i, at in { Vector3.new(-12, 3, -70), Vector3.new(0, 3, -90), Vector3.new(14, 3, -78), Vector3.new(40, 34, -60), Vector3.new(-45, 48, -40), Vector3.new(0, 62, -110) } do
	local d = Instance.new("Part")
	d.Name, d.Size, d.Anchored, d.CanCollide, d.Material = (i > 3 and "Air" or "Dummy") .. i, Vector3.new(3, 6, 2), true, false, Enum.Material.SmoothPlastic
	d.Color = i > 3 and Color3.fromRGB(190, 70, 70) or Color3.fromRGB(190, 150, 70)
	d.CFrame = CFrame.new(at)
	d:SetAttribute("Health", 1000)
	d.Parent = folder
end
folder.Parent = workspace
Server.run(remote)
task.spawn(function() -- мишени лечатся
	while true do
		task.wait(6)
		for _, d in folder:GetChildren() do
			d:SetAttribute("Health", 1000)
		end
	end
end)
