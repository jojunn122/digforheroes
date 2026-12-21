-- Герои по мирам и старые сохранения с героями, которых больше нет в игре.
local E = require("./env"); E.skipRigs = true; E.seed = 5
local game = E.load("DigForHeroes.rbxl")
E.saved = {
	coins = 777, ores = {}, relics = { atk1 = 1 }, equipped = "Mimi", rolled = true, world = 3, unlocked = 3, best = { 100, 100, 40, 0, 0 }, cleared = 9, blocks = 5,
	heroes = { Mimi = { l = 41, s = 3, r = { atk = "atk1", hp = "hp2" } }, Raiko = { l = 12, s = 5, r = {} } },
}
E.run(game.ServerScriptService.Server.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
for _ = 1, 40 do E.step(0.1) end
local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
local S = game.ReplicatedStorage.Shared
local H = E.req(S.Heroes)
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local n = 0; for id in p.heroes do n += 1; check("known hero " .. id, H.ById[id] ~= nil) end
local e = p.heroes[p.equipped]
check("one hero, equipped", n == 1 and e ~= nil)
check("level and stars kept", e and e.l == 41 and e.s == 5)
check("relics back in the bag", p.relics.atk1 == 2 and p.relics.hp2 == 1)
check("coins and world kept", p.coins == 777 and p.world == 3 and p.unlocked == 3)
-- призыв в каждом мире, даже если героев там ещё нет
local rng = E.Random.new(7)
for w = 1, 5 do
	local own = {}; for _, h in H.List do own[h.world] = true end
	local ok = true
	for _ = 1, 200 do local h = H.roll(rng, 1 + w, nil, w); if not h or (own[w] and h.world ~= w) then ok = false end end
	check("roll in world " .. w, ok)
end
-- пробуем оба скилла и смену мира
for w = 1, 3 do
	p.world = w; E.player.Character.HumanoidRootPart.CFrame = E.CF.new(-150, 1004, -75)
	for i = 1, 2 do game.ReplicatedStorage.C2S:FireServer("skill", i, E.CF.new(-150, 990, -75).Position) end
	for _ = 1, 130 do E.step(0.1) end
end
for e in E.errors do bad += 1; print("ERR", e) end
print("heroes test", bad == 0 and "PASS" or "FAIL")
