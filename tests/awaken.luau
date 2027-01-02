-- ПРОБУЖДЕНИЕ, механика мира 2: осколок с босса, трата на героя, сила, кнопка Awaken, только мир 2. TOUCH=1: телефон. NOMESH=1: без сеток.
-- lune run tests/awaken.luau
local process = require("@lune/process")
local E = require("./env")
E.touch, E.body = process.env.TOUCH ~= nil, E.r15
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local B, T, WB = E.req(S.Balance), E.req(S.Treasures), E.req(Srv.WorldBoss)
local bosses, new0 = {}, WB.new
WB.new = function(hooks, def) local b = new0(hooks, def); bosses[b.def.id] = b; return b end
E.saved = { coins = 0, ores = {}, relics = {}, equipped = "Tolm", rolled = true, world = 2, unlocked = 2, best = { 600, 0, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Tolm = { l = 20, s = 0, r = {} }, Tazo = { l = 30, s = 0, r = {} } } }
if process.env.NOMESH then local Kit = E.req(S.MeshKit); Kit.load = function() end end
E.run(Srv.Main)
E.join()
local me = E.player
E.skinMoves = true
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
for _ = 1, 50 do E.step(0.1) end
local C2S, S2C = game.ReplicatedStorage.C2S, game.ReplicatedStorage.S2C
local p = E.req(Srv.Data).get(me)
local Client = game.StarterPlayer.StarterPlayerScripts.Client
local Fx, Ui = E.req(Client.Fx), E.req(Client.Ui)
local log = {}
E.sig(S2C, "OnClientEvent"):Connect(function(k, a, b, c, d) table.insert(log, { k = k, a = a, b = b, c = c, d = d }) end)
local function saw(k, b) for i = #log, 1, -1 do if log[i].k == k and (b == nil or log[i].b == b) then return log[i] end end return nil end
local function run(sec) for _ = 1, math.ceil(sec * 20) do E.step(0.05) end end
local gui = me.PlayerGui
local function click(word)
	for _, b in gui:GetDescendants() do
		if b:IsA("TextButton") and b.Text:find(word, 1, true) then
			local q = b
			while q and q ~= gui do if q:IsA("GuiObject") and not q.Visible then break end; q = q.Parent end
			if q == gui then E.sig(b, "Activated"):Fire(); return true end
		end
	end
	return false
end
local function near(a, b) return math.abs(a / b - 1) < 0.02 end

check("old save has no shards, the hero sleeps", p.shards == 0 and not p.heroes.Tolm.woke)
C2S:FireServer("awaken", "Tolm"); C2S:FireServer("awaken", 5); C2S:FireServer("awaken"); C2S:FireServer("will", "wake"); run(0.3)
check("no shard: nothing happens", not p.heroes.Tolm.woke and saw("will") == nil)
-- выпадает с босса мира 2 5% за победу, десятая без него даёт точно, копится, с Morrow не падает
local show = Ui.treasure
Ui.treasure = function() end -- три тысячи окон подряд показывать незачем
local hook, n = bosses.colossus.hooks.reward, 3000
local dry, worst = 0, 0
for _ = 1, n do
	local was = p.shards
	hook(me, 0.5, 1, true, B.WBById.colossus, true)
	dry = p.shards > was and 0 or dry + 1
	worst = math.max(worst, dry)
end
local rate = p.shards / n
check(string.format("drops from the Colossus in %.1f%% of wins, more than one can be kept", rate * 100), rate > 0.1 and rate < 0.15)
check("never more than " .. B.WB.Sure - 1 .. " wins without it, worst " .. worst, worst == B.WB.Sure - 1)
p.shards = 0
for _ = 1, 300 do hook(me, 0.01, 1, true, B.WBById.colossus, false); hook(me, 0.5, 1, true, B.WBById.morrow, true) end
check("no shard for a tap and run, none from Morrow", p.shards == 0)
p.loot, p.worn = {}, {}
table.clear(log)
run(3)
Ui.treasure = show
Ui.treasure({ "shard" }); run(1)
local told = false; for _, l in gui:GetDescendants() do told = told or l:IsA("TextLabel") and l.Text == "VOIDHEART SHARD" end
check("the drop is shown big", told and click("AWESOME"))

p.shards = 1; C2S:FireServer("equip", "Tolm"); run(0.4)
local e = p.heroes.Tolm
local pow, hp, dig = B.power("Tolm", e, 2), B.maxHp("Tolm", e, 2), B.digDamage("Tolm", e, 1, 2)
Ui.toggle("heroes"); run(0.4)
check("the hero card offers it", click("AWAKEN")); run(0.3)
check("asks first, the shard is still here", p.shards == 1 and click("AWAKEN")); run(0.5)
check("the shard is spent, the hero is awakened forever", p.shards == 0 and e.woke == true and saw("awaken").a == "Tolm" and not p.heroes.Tazo.woke)
check(string.format("power x%.2f, health x%.2f, digging x%.2f", B.power("Tolm", e, 2) / pow, B.maxHp("Tolm", e, 2) / hp, B.digDamage("Tolm", e, 1, 2) / dig),
	near(B.power("Tolm", e, 2) / pow, B.Awake.power) and near(B.maxHp("Tolm", e, 2) / hp, B.Awake.hp) and near(B.digDamage("Tolm", e, 1, 2) / dig, B.Awake.power))
local plain = table.clone(e); plain.woke = nil
check("only in world 2", B.power("Tolm", e, 1) == B.power("Tolm", plain, 1) and B.power("Tolm", e, 3) == B.power("Tolm", plain, 3) and B.power("Tolm", e) == B.power("Tolm", plain))
p.shards = 1; C2S:FireServer("awaken", "Tolm"); run(0.3)
check("a second shard is not wasted on the same hero", p.shards == 1)
click("AWESOME"); run(1.5)

-- кнопка
local calm = Fx.Forms.busy()
C2S:FireServer("will", "wake"); run(1.2)
check("Awaken is on, everyone sees it, the button counts", saw("will", "wake") ~= nil and saw("willCd").a == "wake" and saw("willCd").b == B.Wills.wake.cd and Fx.Wills.live[me.UserId].wake ~= nil)
local seen = 0
for _, q in game.Workspace.Fx:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 0.98 and q.CFrame.Position.Y < 5000 then seen += 1 end end
check("mask, flames and crystals: " .. seen .. " parts", seen > 15 and seen < (E.touch and 90 or 200))
local before = #log
C2S:FireServer("will", "wake"); run(0.2)
local again = false; for i = before + 1, #log do again = again or log[i].k == "will" end
check("not again before the cooldown", not again)
local Wills = E.req(Srv.Wills)
check("damage x" .. B.Wills.wake.all, Wills.power({ wills = { cd = {}, till = { wake = E.now + 99 } } }, p) == B.Wills.wake.all)
C2S:FireServer("equip", "Tazo"); run(1)
check("another hero: it goes out, he has no button", saw("willOff", "wake") ~= nil and Fx.Wills.live[me.UserId].wake == nil)
before = #log; run(B.Wills.wake.cd); C2S:FireServer("will", "wake"); run(0.3)
again = false; for i = before + 1, #log do again = again or log[i].k == "will" end
check("a sleeping hero cannot use it", not again)
run(2)
check("effects are gone: " .. Fx.Forms.busy() - calm, Fx.Forms.busy() - calm <= 2)
-- сама кончается по времени
C2S:FireServer("equip", "Tolm"); run(0.3); table.clear(log); C2S:FireServer("will", "wake"); run(B.Wills.wake.time + 1)
check("ends by itself", saw("will", "wake") ~= nil and saw("willOff", "wake") ~= nil)
for err in E.errors do bad += 1; print("ERR", err) end
print(bad == 0 and "awaken test PASS" or "awaken test FAIL " .. bad)
