-- Сохранения, перезаход, мусорные запросы, падение с острова. Аргумент: store|nostore|live
local process = require("@lune/process")
local E = require("./env"); E.skipRigs = true; E.seed = 9; E.noStore = process.args[1] == "nostore"; E.studio = process.args[1] ~= "live"
local game = E.load("DigForHeroes.rbxl")
E.run(game.ServerScriptService.Server.Main); E.join()
local C = game.StarterPlayer.StarterPlayerScripts.Client
E.task.spawn(function() E.run(C.Main) end)
local function run(t) for _ = 1, t / 0.1 do E.step(0.1) end end
run(2)
local S = game.ReplicatedStorage
S.C2S:FireServer("roll"); run(1)
local Data = E.req(game.ServerScriptService.Server.Data)
local p = Data.get(E.player); p.coins = 5e5; p.ores = { coal = 99, iron = 99, gold = 99, ruby = 99, diamond = 99 }
local id = p.equipped
-- нормальные и мусорные запросы
S.C2S:FireServer("level", id, "max"); do local r = E.player.Character.HumanoidRootPart; local b = r.CFrame; r.CFrame = game.Workspace.Street.Npcs.smith.CFrame + E.CF.new(0, 0, 3).Position; run(0.2); S.C2S:FireServer("craft", "atk1"); S.C2S:FireServer("craft", "hp1"); S.C2S:FireServer("sell", "coal"); run(1); r.CFrame = b end; 
S.C2S:FireServer("unslot", id, "atk"); run(0.3); S.C2S:FireServer("best", id); run(0.3)
-- торговец: издалека нельзя, рядом можно
S.C2S:FireServer("buy", "pick"); run(0.3)
local far = p.shop.pick
local hrp = E.player.Character:FindFirstChild("HumanoidRootPart"); local back = hrp.CFrame
hrp.CFrame = game.Workspace.Street.Npcs.merchant.CFrame + E.CF.new(0, 0, 3).Position
S.C2S:FireServer("buy", "hat"); S.C2S:FireServer("buy", "speed"); S.C2S:FireServer("buy", "nope"); S.C2S:FireServer("wear", "hat", "x"); run(0.5); hrp.CFrame = back
print("shop far", far, "hat", p.shop.hat, p.wear.hat, "speed", p.boosts.speed ~= nil)
for _, bad in { { "level", id, -5 }, { "level", id, 0/0 }, { "level", id, 100 }, { "level", id, "all" }, { "craft", "atk5" }, { "world", 3 }, { "world", "x" }, { "hit", 0/0 }, { "hit", -1 }, { "hit", 1e9 }, { "skill", 3, 1 }, { "skill", 1, "a" }, { "lift", 99 }, { "lift", 5 }, { "sell", "nope" }, { "gate", 5 }, { "skip", "x" }, { "equip", "Eonix" }, { "equip", "Bozzo2" }, { "nofn" }, { 5 } } do S.C2S:FireServer(table.unpack(bad)) end
run(1)
print("before", p.coins, p.heroes[id].l, p.heroes[id].r.atk, p.heroes[id].r.hp, p.equipped, p.world)
local PL = game:GetService("Players"); local old = E.player
E.sig(PL, "PlayerRemoving"):Fire(old); old.Parent = nil; E.player = nil; run(1)
print("plots left", #game.Workspace.Plots:GetChildren(), "saved", E.saved ~= nil)
E.join(); run(2)
local q = Data.get(E.player); print("after", q.coins, q.rolled, q.equipped, q.heroes[id] and q.heroes[id].l, "hat", q.shop.hat, "speed", q.boosts.speed ~= nil)
-- сохранение со старой глубиной (мир был 100 м, поля deep нет): метры пересчитываются в доли нового мира, и только один раз
if E.saved then
	local function again() local o = E.player; E.sig(PL, "PlayerRemoving"):Fire(o); o.Parent = nil; E.player = nil; run(1); E.join(); run(2); return Data.get(E.player) end
	local Layers = E.req(S.Shared.Config).Layers
	local o = E.player; E.sig(PL, "PlayerRemoving"):Fire(o); o.Parent = nil; E.player = nil; run(1)
	E.saved.deep, E.saved.best = nil, { 50, 100, 0, 0, 0 }
	E.join(); run(2)
	local m = Data.get(E.player)
	if m.best[1] ~= Layers / 2 or m.best[2] ~= Layers or m.deep ~= Layers then print("ERR old depth", m.best[1], m.best[2], m.deep) end
	m = again()
	if m.best[1] ~= Layers / 2 or m.best[2] ~= Layers then print("ERR depth is counted twice", m.best[1], m.best[2]) end
	print("old save", m.best[1], m.best[2])
end
E.studio = false; if E.onClose then E.onClose() end
-- падение с острова
E.freeze = true; local r = E.player.Character:FindFirstChild("HumanoidRootPart"); r.CFrame = E.CF.new(900, 100, 0); run(0.5); print("rescued to", r.CFrame.Position)
for e in E.errors do print("ERR", e) end
