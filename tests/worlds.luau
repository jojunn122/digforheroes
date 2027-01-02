-- У КАЖДОГО МИРА СВОЁ: воли работают только в мире 1, старые герои и реликвии в новом мире слабые, на входе дарят героя этого мира.
-- lune run tests/worlds.luau
local process = require("@lune/process")
local E = require("./env")
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
E.skipRigs = true
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Tazo", rolled = true, world = 1, unlocked = 3, best = { 600, 600, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Tazo = { l = 30, s = 0, r = { atk = "atk1", hp = "hp1" } } },
	loot = { iron = true, seer = true, king = true, saber = true }, worn = { iron = true, seer = true, king = true, saber = true },
}
E.run(Srv.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
local function run(t) for _ = 1, math.ceil(t / 0.1) do E.step(0.1) end end
run(4)
local B, H, T, W = E.req(S.Balance), E.req(S.Heroes), E.req(S.Treasures), E.req(S.Worlds)
local p, C2S = E.req(Srv.Data).get(E.player), game.ReplicatedStorage.C2S
local notes, wills = {}, 0
E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, a, b) if k == "note" then table.insert(notes, a) elseif k == "will" then wills += 1 end end)
local gui = E.player.PlayerGui
local function seen(word)
	for _, l in gui:GetDescendants() do
		if (l:IsA("TextLabel") or l:IsA("TextButton")) and l.Text:find(word, 1, true) then
			local q, on = l, true
			while q and q ~= gui do if q:IsA("GuiObject") and not q.Visible then on = false end; q = q.Parent end
			if on then return l end
		end
	end
end
local function click(word) for _, b in gui:GetDescendants() do if b:IsA("TextButton") then for _, l in { b, table.unpack(b:GetDescendants()) } do if (l:IsA("TextLabel") or l:IsA("TextButton")) and l.Text == word then E.sig(b, "Activated"):Fire(); return true end end end end end
local function fly(w)
	local root = E.player.Character.HumanoidRootPart
	root.CFrame = game.Workspace.Street.Npcs.navigator.CFrame + E.env.Vector3.new(0, 0, 3)
	run(4.2); C2S:FireServer("world", w); run(1.5)
end

-- числа
local e = p.heroes.Tazo
local home = B.power("Tazo", e, 1)
check("at home nothing changes", home == B.power("Tazo", e) and B.maxHp("Tazo", e, 1) == B.maxHp("Tazo", e))
check(string.format("Tazo in world 2: %.0f -> %.0f", home, B.power("Tazo", e, 2)), math.abs(B.power("Tazo", e, 2) / home - B.Old.power * (1 + 0.4 * B.Old.relic) / 1.4) < 1e-6)
local n = { l = 30, s = 0, r = { atk = "atk2" } }
check("a hero of world 2 with its relic is at full power there", B.power("Tolm", n, 2) == B.power("Tolm", n) and B.power("Tolm", n, 1) == B.power("Tolm", n))
check("worlds without own heroes keep the last ones", H.home(5) == H.home(H.home(5)) and B.heroOld("Tolm", H.home(2)) == 1)
check("level 31 newcomer is stronger than old level 30", B.power("Tolm", { l = B.firstLevel("Tolm"), s = 0, r = {} }, 2) > B.power("Tazo", { l = 30, s = 0, r = {} }, 2))

-- мир 1: воля работает
C2S:FireServer("will", "iron"); run(0.3)
check("Iron Will works in world 1", wills == 1 and seen("Z") ~= nil)
check("gear of the world boss is at full strength", math.abs(T.bonus(p, "boss") - 0.15) < 1e-9)
-- мир 2: герой в подарок, воли нет
fly(2)
check("we are in world 2", p.world == 2)
local own = 0; for id in p.heroes do if H.ById[id].world == 2 then own += 1 end end
check("a hero of world 2 comes at once and is played: " .. p.equipped .. " L" .. (p.heroes[p.equipped].l), own == 1 and H.ById[p.equipped].world == 2 and p.heroes[p.equipped].l == B.firstLevel(p.equipped))
local first = B.blockHp(2, 0) / B.handDamage(p.equipped, p.heroes[p.equipped], 2)
check(string.format("the first block of world 2 breaks in %.1f punches", first), first <= 5)
check("even a level 1 hero of world 1 is never stuck", math.ceil(B.blockHp(2, 300) / B.bite(B.handDamage("Tazo", { l = 1, s = 0, r = {} }, 2), B.blockHp(2, 300))) <= B.Bite)
run(1.5)
check("the reveal is shown", seen("NEW WORLD, NEW HERO!") ~= nil and click("AWESOME") == true); run(0.5)
check("old hero is not lost", p.heroes.Tazo ~= nil and p.heroes.Tazo.l == 30)
wills = 0; C2S:FireServer("will", "king"); C2S:FireServer("will", "seer"); C2S:FireServer("will", "iron"); run(0.5)
check("no will works in world 2: " .. tostring(notes[#notes]), wills == 0 and tostring(notes[#notes]):find("only works in", 1, true) ~= nil)
check("their buttons are hidden", seen("Z") == nil)
check("old gear is weaker", math.abs(T.bonus(p, "boss") - 0.15 * B.Old.relic) < 1e-9)
C2S:FireServer("equip", "Tazo"); run(0.5)
check("the goal line warns about the old hero", seen("Tazo is weak here") ~= nil)
-- туда и обратно: второй раз героя не дарят
fly(1); wills = 0; C2S:FireServer("will", "seer"); run(0.3)
check("back in world 1 wills work again", p.world == 1 and wills == 1 and seen("X") ~= nil)
local count = 0; for _ in p.heroes do count += 1 end
fly(2); local again = 0; for _ in p.heroes do again += 1 end
check("no second gift", again == count)
for err in E.errors do bad += 1; print("ERR", err) end
print(bad == 0 and "worlds test PASS" or "worlds test FAIL " .. bad)
process.exit(bad == 0 and 0 or 1)
