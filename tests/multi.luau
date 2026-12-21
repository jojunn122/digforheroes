-- Несколько игроков: каждый получает свой остров и появляется у него. Потом все выходят.
local roblox = require("@lune/roblox")
local E = require("./env"); E.skipRigs = true; E.seed = 3
local game = E.load("DigForHeroes.rbxl")
E.run(game.ServerScriptService.Server.Main)
local function run(t) for _ = 1, t / 0.1 do E.step(0.1) end end
local PL = game:GetService("Players")
local list = {}
for i = 1, 3 do
	local p = roblox.Instance.new("Player"); p.Name = "Tester" .. i; p.UserId = 100 + i; pcall(function() p.DisplayName = "Tester" .. i end)
	roblox.Instance.new("PlayerGui").Parent = p
	p.Parent = PL; E.player = p
	E.sig(PL, "PlayerAdded"):Fire(p)
	table.insert(list, p)
	run(1)
end
run(1)
local seen, bad = {}, 0
for _, plot in game.Workspace.Plots:GetChildren() do
	local o = plot:GetAttribute("Origin")
	local key = tostring(o)
	if seen[key] then bad += 1 end
	seen[key] = true
	print(plot.Name, "owner", plot:GetAttribute("Owner"), "origin", o)
end
for _, p in list do
	local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart")
	local pos = r and r.CFrame.Position
	local mine
	for _, plot in game.Workspace.Plots:GetChildren() do
		if plot:GetAttribute("Owner") == p.UserId then mine = plot end
	end
	local o = mine and mine:GetAttribute("Origin")
	local near = pos and o and math.abs(pos.X - o.X) < 45 and math.abs(pos.Z - o.Z) < 45
	if not near then bad += 1 end
	print(p.Name, "spawn", pos, "at own island", near)
end
for _, p in list do E.sig(PL, "PlayerRemoving"):Fire(p); p.Parent = nil end
run(1)
print("plots", #list, "distinct", bad == 0 and "yes" or "NO", "left after leave", #game.Workspace.Plots:GetChildren())
for e in E.errors do print("ERR", e) end
