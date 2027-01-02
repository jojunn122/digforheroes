-- ЭВОЛЮЦИЯ KORRAG: маска с мирового босса и из его данжа (шанс), цена, кнопка EVOLVE, новая редкость, G под замком. Настоящие сервер и клиент.
-- lune run tests/evolve.luau (TOUCH=1: телефон)
local process = require("@lune/process")
local E = require("./env"); E.seed = 5
E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local B, T, Heroes = E.req(S.Balance), E.req(S.Treasures), E.req(S.Heroes)
-- подслушиваем: награда мирового босса и конец данжа
local hooks, den
local WB, Den = E.req(Srv.WorldBoss), E.req(Srv.Dungeon)
local wb0, den0 = WB.new, Den.new
WB.new = function(h, ...) hooks = h; return wb0(h, ...) end
Den.new = function(o, ...) den = o; return den0(o, ...) end
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Korrag", rolled = true, world = 2, unlocked = 2, best = { 600, 0, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Korrag = { l = 40, s = 1, r = {} }, Tolm = { l = 20, s = 0, r = {} } },
}
E.run(Srv.Main)
local C2S, S2C = game.ReplicatedStorage.C2S, game.ReplicatedStorage.S2C
E.join()
local me = E.player
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
for _ = 1, 40 do E.step(0.1) end
local Ui = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Ui)
local p = E.req(Srv.Data).get(me)
local log = {}
E.sig(S2C, "OnClientEvent"):Connect(function(k, a, b, c, d, e, f) table.insert(log, { k = k, a = a, b = b, f = f }) end)
local function saw(k) for i = #log, 1, -1 do if log[i].k == k then return log[i] end end return nil end
local function run(sec) for _ = 1, math.ceil(sec * 20) do E.step(0.05) end end
local gui = me.PlayerGui
local function shown(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end; o = o.Parent end; return o ~= nil end
local function find(text, class)
	for _, d in gui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and (not class or d:IsA(class)) and tostring(d.Text):find(text, 1, true) and shown(d) then return d end
	end
	return nil
end
local function press(text) local b = find(text, "TextButton"); if b then E.sig(b, "Activated"):Fire(); run(0.2) end; return b ~= nil end
local function say(...) log = {}; C2S:FireServer(...); run(0.3) end
local at = me.Character.HumanoidRootPart.CFrame.Position
local q, id = B.Evolve.Korrag, "Korrag"

-- ДО ЭВОЛЮЦИИ
check("old save: still Rare, the mask is not there", Heroes.rank(id, p.heroes.Korrag) == 2 and not p.loot.mask)
say("skill", 5, at); run(4)
check("G is shut, the server says why", saw("fx") == nil and saw("fury") == nil and saw("note") and saw("note").a:find("Evolve Korrag"))
say("skill", 1, at)
check("other skills work", saw("note") == nil and (saw("fx") or #log > 0))
Ui.toggle("heroes"); run(0.3)
check("locked card next to legendaries", find("🔒") ~= nil and find("KORRAG") ~= nil and find("evolve to open") ~= nil)
check("EVOLVE button opens the price", press("EVOLVE") and find("FIND THE MASK") ~= nil and find(E.req(S.Worlds).Ores.seacrystal.name) ~= nil and find("Mask of Ruin") ~= nil and find("10%") ~= nil)
Ui.toggle(nil)
say("evolve", id); check("no mask, no evolution", p.heroes.Korrag.evo == nil and saw("note").a:find("Mask of Ruin"))
for _, x in { 5, {}, "Nobody", "Tolm", "mask" } do say("evolve", x) end
say("evolve"); say("treasure", "mask", true)
check("bad requests change nothing", p.heroes.Korrag.evo == nil and p.heroes.Tolm.evo == nil and next(p.worn) == nil)

-- ГДЕ ПАДАЕТ
local function fight(who)
	say("test", "gate", who); run(1); den.finish(true); run(3)
	local e = saw("dEnd"); run(1.5)
	for _ = 1, 3 do press("AWESOME") end
	run(3); return e
end
B.EvoDrop, B.WB.Drop = 0, 0 -- другие сокровища тут не нужны: выпадет раньше маски, и окно покажет сначала его
fight(id); hooks.reward(me, 1, 1, true, B.WBBosses[1], true); run(3); for _ = 1, 9 do press("AWESOME"); press("NEXT") end
check("unlucky: nothing", not p.loot.mask)
B.EvoDrop = 1
fight("Tolm"); check("someone else's dungeon never gives it", not p.loot.mask)
hooks.reward(me, 0.01, 1, true, B.WBBosses[1], false); run(2); check("world boss: a passer-by gets nothing", not p.loot.mask)
log = {}; hooks.reward(me, 1, 1, true, B.WBBosses[1], true); run(2.5)
check("world boss gives the mask and shows it", p.loot.mask == true and find("EVOLUTION ITEM!") ~= nil and find("MASK OF RUIN") ~= nil)
for _ = 1, 9 do press("AWESOME"); press("NEXT") end
p.loot.mask = nil
say("test", "gate", id); run(1); den.finish(true); run(2.2)
local e = saw("dEnd")
check("Korrag's dungeon gives it too", p.loot.mask == true and e and e.f and e.f[1] == "mask")
check("first the hero, then the mask", find("HERO FREED!") ~= nil and press("AWESOME") and find("MASK OF RUIN") ~= nil)
press("AWESOME"); run(3)
check("the second one never drops", #T.evoFrom(p) == 0 and #T.evoFrom(p, id) == 0)
-- честный шанс
local E0, n = { loot = {}, heroes = {} }, 0
B.EvoDrop = 0.1
local r = E.env.Random.new(3); for _ = 1, 20000 do if #T.evoFrom(E0, id) == 1 and r:NextNumber() < B.EvoDrop then n += 1 end end
check("about one in ten", n > 1800 and n < 2200)

-- ЦЕНА
p.coins, p.ores = q.coins - 1, { seacrystal = 50, abyss = 50 }
say("evolve", id); check("not enough coins", p.heroes.Korrag.evo == nil and p.coins == q.coins - 1 and p.loot.mask)
p.coins, p.ores.abyss = q.coins + 7, q.cost[2].n - 1
say("evolve", id); check("not enough ore", p.heroes.Korrag.evo == nil and p.coins == q.coins + 7 and p.ores.seacrystal == 50)
p.ores.abyss = 50
local was = { pw = B.power(id, p.heroes.Korrag), hp = B.maxHp(id, p.heroes.Korrag), dig = B.digDamage(id, p.heroes.Korrag, 1) }
E.req(Srv.Data).touch(me); run(1.2) -- состояние доехало до меню
Ui.toggle("heroes"); run(0.3); log = {}
if not find("EVOLVE!", "TextButton") then press("EVOLVE") end
check("everything is there: the button is live", find("EVOLVE!", "TextButton") ~= nil)
press("EVOLVE!"); run(0.5)
local h = p.heroes.Korrag
check("evolved: Legendary, level and stars stay", h.evo == true and Heroes.rank(id, h) == 5 and h.l >= 40 and h.s >= 1)
check("price is taken once", p.coins == 7 and p.ores.seacrystal == 50 - q.cost[1].n and p.ores.abyss == 50 - q.cost[2].n and not p.loot.mask)
check("show plays", saw("evolved") ~= nil and find("EVOLVING...") ~= nil)
run(3.5); check("and ends with the Legendary hero", find("EVOLVED!") ~= nil and find("Legendary") ~= nil and press("UNLEASH") and Ui.busy == false)
check(string.format("stronger: power x%.2f, hp x%.2f, digging x%.2f", B.power(id, h) / was.pw, B.maxHp(id, h) / was.hp, B.digDamage(id, h, 1) / was.dig), math.abs(B.power(id, h) / was.pw - 14 / 6.5) < 0.01 and B.maxHp(id, h) > was.hp)
say("evolve", id); check("only once", p.coins == 7)
B.EvoDrop = 1; check("mask does not drop any more", #T.evoFrom(p) == 0)
Ui.toggle("heroes"); run(0.3)
check("no lock in the list, no EVOLVE", find("evolve to open") == nil and find("EVOLVE") == nil and find("Legendary") ~= nil)
Ui.toggle(nil); run(0.3)
check("everyone sees it on the player", me:GetAttribute("Evo") == true)
say("costume", id, true); run(1); check("hero look with the mask is built", next(E.errors) == nil)
say("equip", "Tolm"); check("other heroes are not evolved", me:GetAttribute("Evo") == false)
say("equip", id); run(1)
say("skill", 5, at); run(13); check("G works", saw("fury") ~= nil)
check("no errors", next(E.errors) == nil)
for k in E.errors do print("ERR", k) end
print("evolve test", bad == 0 and "PASS" or "FAIL")
process.exit(bad == 0 and 0 or 1)
