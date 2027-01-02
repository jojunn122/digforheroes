-- ПОРТ МИРА 2 в настоящей игре: сервер и клиент вместе. Игрок летит в мир 2 и обратно, торговцы переодеваются, окна у них открываются.
-- lune run tests/haunt.luau, TOUCH=1: телефон, NOMESH=1: без сеток
local process = require("@lune/process")
local E = require("./env"); E.seed = 7
E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Tazo", rolled = true, world = 1, unlocked = 2, best = { 100, 0, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Tazo = { l = 30, s = 0, r = {} } },
}
E.run(Srv.Main)
E.join()
E.req(S.MeshKit).slice = 1e9
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
local ws, Npcs, Props = game.Workspace, E.req(S.Npcs), E.req(S.Props)
local function run(sec) for _ = 1, math.ceil(sec * 20) do E.step(0.05) end end
-- сколько деталей у торговцев: наряд их прибавляет
local cam = ws.CurrentCamera
local function parts()
	local n = 0
	for _, p in ws:GetDescendants() do if p:IsA("BasePart") and p.Name:match("^dread") then n += 1 end end
	return n
end
local function look(id)
	local me = E.player.Character and E.player.Character:FindFirstChild("HumanoidRootPart")
	if me then me.CFrame = Npcs.feet(Npcs.ById[id or "smith"]) * E.CF.new(0, 3, -9) end
	cam.CFrame = Npcs.feet(Npcs.ById[id or "smith"]) * E.CF.new(0, 6, -16)
	run(3)
end
look()
local sc = ws:FindFirstChild("Scenery")
check("world 1: the pirate port", sc ~= nil and sc:FindFirstChild("Haunt") == nil and parts() == 0)
look("navigator"); game.ReplicatedStorage.C2S:FireServer("world", 2); run(8) -- летают от Навигатора; look()
sc = ws:FindFirstChild("Scenery")
check("world 2: the haunted port", sc ~= nil and sc:FindFirstChild("Haunt") ~= nil)
if not E.noMesh then check("world 2: merchants wear bones", Props.models.dreadmask1 ~= nil and parts() > 4) end
local dark = true
for _, b in ws.Street.Booths:GetChildren() do for _, p in b.Bulbs:GetChildren() do dark = dark and p.Transparency == 1 end end
check("world 2: no party lights", dark)
for _, n in Npcs.All do
	local prompt = ws.Street.Npcs[n.id]:FindFirstChildOfClass("ProximityPrompt")
	check(n.id .. " still talks", prompt ~= nil and prompt.Enabled ~= false and #n.dread == #n.lines)
end
look("navigator"); game.ReplicatedStorage.C2S:FireServer("world", 1); run(8); look()
sc = ws:FindFirstChild("Scenery")
check("back in world 1: pirates again", sc ~= nil and sc:FindFirstChild("Haunt") == nil and parts() == 0)
local lit = 0
for _, b in ws.Street.Booths:GetChildren() do for _, p in b.Bulbs:GetChildren() do if p.Transparency < 1 then lit += 1 end end end
check("back in world 1: party lights blink", lit > 20)
for e, n in E.errors do bad += 1; print("ERR", n, e) end
print(bad == 0 and "HAUNT OK" or "HAUNT BAD " .. bad)
