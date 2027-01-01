-- СЕРВЕР СПОСОБНОСТИ. Клиент только просит. Здесь решается: прошла ли перезарядка, куда удар, нет ли стены, сколько пути, когда и по кому урон.
local Players = game:GetService("Players")
local Run = game:GetService("RunService")
local Storage = game:GetService("ReplicatedStorage")
local Path = require(Storage:WaitForChild("Azure"):WaitForChild("Path"))
local COOLDOWN, DAMAGE, BLAST = 6, 60, 140
local remote = Instance.new("RemoteEvent")
remote.Name = "AzureCast"
remote.Parent = Storage

local function warp(t) -- та же кривая, что у клиента
	local W, M = Path.warp, Path.slopes
	t = math.clamp(t, 0, Path.length)
	local i = 1
	while i < #W - 1 and W[i + 1][1] <= t do
		i += 1
	end
	local h = W[i + 1][1] - W[i][1]
	local u = (t - W[i][1]) / h
	local v = 1 - u
	return W[i][2] * (1 + 2 * u) * v * v + h * M[i] * u * v * v + W[i + 1][2] * u * u * (3 - 2 * u) + h * M[i + 1] * u * u * (u - 1)
end
local function travel(t)
	local f = math.clamp(warp(t) * Path.rate, 0, #Path.root - 1.001)
	local i = math.floor(f)
	return Path.root[i + 1] + (Path.root[i + 2] - Path.root[i + 1]) * (f - i)
end

local ready, casts = {}, {}
local function hurt(at, half, amount, who)
	for _, dummy in workspace:WaitForChild("Dummies"):GetChildren() do
		local p = at:PointToObjectSpace(dummy.CFrame.Position)
		if math.abs(p.X) <= half.X and math.abs(p.Y) <= half.Y and math.abs(p.Z) <= half.Z then
			dummy:SetAttribute("Health", math.max(0, (dummy:GetAttribute("Health") or 1000) - amount))
			dummy:SetAttribute("LastHit", who.UserId)
		end
	end
end
remote.OnServerEvent:Connect(function(player, direction)
	local now = workspace:GetServerTimeNow()
	local body = player.Character
	local root, human = body and body:FindFirstChild("HumanoidRootPart"), body and body:FindFirstChildOfClass("Humanoid")
	if not root or not human or human.Health <= 0 or (ready[player] or 0) > now then
		return
	end
	if typeof(direction) ~= "Vector3" or direction ~= direction or direction.Magnitude < 0.01 or direction.Magnitude > 1e4 then
		return
	end
	local flat = Vector3.new(direction.X, 0, direction.Z)
	if flat.Magnitude < 1e-3 then
		return
	end
	flat = flat.Unit
	ready[player] = now + COOLDOWN
	-- стена: луч по пути выпада на трёх высотах
	local rule = RaycastParams.new()
	rule.FilterType, rule.FilterDescendantsInstances, rule.RespectCanCollide = Enum.RaycastFilterType.Exclude, { body, workspace:FindFirstChild("Dummies") }, true
	local from, reach = root.CFrame.Position, Path.reach
	for _, y in { -1.8, 0, 1.8 } do
		local wall = workspace:Raycast(from + Vector3.new(0, y, 0), flat * (Path.reach + 1.6), rule)
		if wall then
			reach = math.min(reach, math.max(0, (wall.Position - from).Magnitude - 1.6))
		end
	end
	local floor = workspace:Raycast(from, Vector3.new(0, -12, 0), rule)
	local ground = floor and floor.Position.Y or from.Y - 3
	local origin = CFrame.lookAt(Vector3.new(from.X, ground, from.Z), Vector3.new(from.X, ground, from.Z) + flat)
	root.Anchored = true
	table.insert(casts, { player = player, root = root, at = origin, lift = from.Y - ground, k = reach / Path.reach, t0 = now })
	remote:FireAllClients(player, origin, now, reach / Path.reach)
end)
Run.Heartbeat:Connect(function()
	for i = #casts, 1, -1 do
		local e = casts[i]
		local t = workspace:GetServerTimeNow() - e.t0
		if e.root.Parent then
			e.root.CFrame = e.at * CFrame.new(0, e.lift, -travel(t) * e.k)
		end
		local tip = e.at * CFrame.new(0, 2, -(Path.reach * e.k + 6.4))
		if t >= Path.hit and not e.hit then
			e.hit = true
			hurt(tip, Vector3.new(3.5, 5, 5), DAMAGE, e.player)
		end
		if t >= Path.blast and not e.blast then
			e.blast = true
			hurt(tip * CFrame.new(0, 2, -5), Vector3.new(9, 9, 9), BLAST, e.player)
		end
		if t >= Path.length then
			if e.root.Parent then
				e.root.Anchored = false
			end
			table.remove(casts, i)
		end
	end
end)
Players.PlayerRemoving:Connect(function(player)
	ready[player] = nil
end)

-- три мишени и стена для проверки
local folder = Instance.new("Folder")
folder.Name = "Dummies"
for i, x in { 24, 30, 36 } do
	local d = Instance.new("Part")
	d.Name, d.Size, d.Anchored, d.CanCollide, d.Color, d.Material = "Dummy" .. i, Vector3.new(2, 5, 1), true, false, Color3.fromRGB(70, 80, 96), Enum.Material.Slate
	d.CFrame = CFrame.new(x, 2.5, -8)
	d:SetAttribute("Health", 1000)
	d.Parent = folder
end
folder.Parent = workspace
