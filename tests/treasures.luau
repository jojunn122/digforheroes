-- СОКРОВИЩА МИРОВЫХ БОССОВ: награда и её шанс, вещи и их бонусы, три воли, заморозка в данже, подъём упавшего. Настоящие сервер и клиент вместе.
-- Заодно полоски здоровья (client/Bars): след удара, лечение, полоска над союзником.
-- lune run tests/treasures.luau solo    один игрок: окно, вещи, воли в шахте и в данже
-- lune run tests/treasures.luau raid    двое против мирового босса: упал, подняли, упали все, победа и награда
-- TOUCH=1: телефон, NOMESH=1: без сеток
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local E = require("./env"); E.seed = 11
E.touch = process.env.TOUCH ~= nil
local MODE = process.args[1] or "solo"
local game = E.load("DigForHeroes.rbxl")
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local V3, CF = E.env.Vector3, E.CF
if process.env.NOMESH then E.req(S.MeshKit).load = function() end end
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local B, T, Heroes = E.req(S.Balance), E.req(S.Treasures), E.req(S.Heroes)
local boss
local WB = E.req(Srv.WorldBoss)
local new0 = WB.new
WB.new = function(hooks, def) local b = new0(hooks, def); if b.def.id == "morrow" then boss = b end; return b end
local PL = game:GetService("Players")

E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Tazo", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Tazo = { l = 30, s = 0, r = {} } },
}
E.run(Srv.Main)
local C2S, S2C = game.ReplicatedStorage.C2S, game.ReplicatedStorage.S2C
E.join()
local me = E.player
E.skinMoves = true
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
for _ = 1, 40 do E.step(0.1) end
local Client = game.StarterPlayer.StarterPlayerScripts.Client
local Data, Fx, Ui = E.req(Srv.Data), E.req(Client.Fx), E.req(Client.Ui)
local p = Data.get(me)
local log = {}
E.sig(S2C, "OnClientEvent"):Connect(function(k, a, b, c, d) table.insert(log, { k = k, a = a, b = b, c = c, d = d, t = E.now }) end)
local function saw(k, a) for i = #log, 1, -1 do if log[i].k == k and (a == nil or log[i].a == a) then return log[i] end end return nil end
local function count(k, a) local n = 0; for _, q in log do if q.k == k and (a == nil or q.a == a) then n += 1 end end return n end
local function run(sec, each) for _ = 1, math.ceil(sec * 20) do E.step(0.05); if each then each() end end end
local gui = me.PlayerGui
local function find(text, class)
	for _, d in gui:GetDescendants() do
		if (d:IsA("TextLabel") or d:IsA("TextButton")) and (not class or d:IsA(class)) and tostring(d.Text):find(text, 1, true) then return d end
	end
	return nil
end
local function shown(o) while o and o ~= gui do if o:IsA("GuiObject") and not o.Visible then return false end; o = o.Parent end; return o ~= nil end
local function visible() local n = 0; for _, q in game.Workspace.Fx:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 0.98 and q.CFrame.Position.Y < 5000 then n += 1 end end; return n end
local root = me.Character.HumanoidRootPart

if MODE == "solo" then
	-- ДАННЫЕ
	check("old save gets empty treasure lists", next(p.loot) == nil and next(p.worn) == nil)
	local wills, morrow = 0, #T.from("morrow")
	for _, t in T.List do wills += t.will and 1 or 0; assert(B.WBById[t.boss or "morrow"], t.id) end
	check("3 wills and 3 things from the boss", wills == 3 and morrow == 6 and #T.List == 6)

	-- ПОЛОСКА ЗДОРОВЬЯ
	local Bars = E.req(Client.Bars)
	local f = E.env.Instance.new("Frame"); f.Parent = gui:FindFirstChild("DigUi")
	local b = Bars.new(f, { w = 200, h = 30, life = true })
	run(0.2); b:set(0.4); run(0.2)
	check("bar: jumps down, the lost part stays light", math.abs(b.show - 0.4) < 0.05 and b.trail > 0.9 and b.ghost.Visible)
	run(2); check("bar: then it drains and sleeps", b.trail == 0.4 and b.show == 0.4 and not b.busy and not b.ghost.Visible)
	b:set(0.9); run(0.1); check("bar: heals smoothly", b.show > 0.4 and b.show < 0.85 and b.heal > 0); run(3)
	check("bar: healed", b.show == 0.9 and not b.busy)
	b:set(0); run(2); check("bar: empty is empty", not b.fill.Visible and b.show == 0)
	local n0 = #Bars.list; f:Destroy(); run(0.1)
	check("bar: destroyed one is forgotten", #Bars.list == n0 - 1)

	-- ЧУЖОГО НЕ НАДЕТЬ И НЕ ВКЛЮЧИТЬ
	C2S:FireServer("treasure", "crown", true); C2S:FireServer("treasure", 5, "x"); C2S:FireServer("treasure"); C2S:FireServer("will", "iron"); C2S:FireServer("will", {}); C2S:FireServer("will")
	run(0.4)
	check("nothing can be worn or used without owning it", next(p.worn) == nil and saw("will") == nil)

	-- ВЫДАЛИ ВСЁ (кнопка TEST в Studio), показ по одному
	log = {}
	C2S:FireServer("test", "loot"); run(2.4)
	local got = saw("loot")
	check("6 treasures come, first of each place is put on", got and #got.a == 6 and p.worn.iron and p.worn.seer and p.worn.king and p.worn.crown and p.worn.coat and p.worn.saber)
	check("find is shown on the whole screen", Ui.busy == true and shown(find("NEW TREASURE!")) and find("IRON WILL") ~= nil)
	for _ = 1, 12 do
		local b = find("NEXT", "TextButton") or find("AWESOME", "TextButton")
		if b and shown(b) then E.sig(b, "Activated"):Fire(); run(0.1) end
	end
	check("all finds are closed", Ui.busy == false)
	-- ОКНО
	Ui.toggle("loot"); run(0.3)
	local need = { "World Bosses drop them. Wear them for real power", "Iron Will", "Seer's Will", "King's Will", "Crimson Crown", "Black Saber" }
	local all = true
	for _, n in need do all = all and shown(find(n)) end
	check("window shows every will and thing", all)
	-- вещи Coral Colossus, которого убрали: в старом сохранении отметки остались, игра их не замечает
	p.loot.coral, p.worn.coral = true, true
	C2S:FireServer("treasure", "coral", true); C2S:FireServer("treasure", "crown", false); run(0.4)
	check("a thing can be taken off, things of the removed boss are ignored", not p.worn.crown and me:GetAttribute("Loot") == T.outfit(p) and not T.outfit(p):find("coral") and find("TREASURES  6 / 6") ~= nil)
	p.loot.coral, p.worn.coral = nil, nil
	Ui.toggle("heroes"); run(0.3); Ui.toggle(nil); run(0.3)
	-- БОНУСЫ
	local function near(a, b) return math.abs(a - b) < 1e-6 end
	check("bonuses count only what is worn", T.bonus(p, "ore") == 0 and T.bonus(p, "coins") == 0 and near(T.bonus(p, "guard"), 0.15) and near(T.bonus(p, "boss"), 0.15) and T.bonus(p, "dig") == 0)

	-- ВОЛЯ КОРОЛЯ В ШАХТЕ
	local Mine = E.req(Srv.Mine)
	local mine
	local shapes0 = Mine.damageShapes
	Mine.damageShapes = function(self, ...) mine = self; return shapes0(self, ...) end
	log = {}
	C2S:FireServer("will", "king"); run(0.3)
	check("king: no blocks around, no cooldown", saw("will") == nil and saw("willCd") == nil and saw("toast") ~= nil or saw("note") ~= nil or #log > 0 and saw("will") == nil)
	local org
	for _, plot in game.Workspace.Plots:GetChildren() do
		local at = plot:GetAttribute("Origin")
		if at and (not org or (at - root.CFrame.Position).Magnitude < (org - root.CFrame.Position).Magnitude) then org = at end
	end
	root.CFrame = CF.new(org + V3.new(0, 4, 0)); run(1)
	C2S:FireServer("skill", 1, root.CFrame.Position - V3.new(0, 4, 0)); run(3)
	local blocks, coins = p.blocks, p.coins
	log = {}
	C2S:FireServer("will", "king"); run(0.3)
	local q = saw("will", me.UserId)
	check("king: breaks up to 10 blocks and pays for them (" .. (q and #q.c.blocks or 0) .. ")", q and #q.c.blocks >= 4 and #q.c.blocks <= B.Wills.king.blocks and p.blocks - blocks == #q.c.blocks and p.coins > coins)
	check("king: floor under the hero stays", mine and (function() local x, y, z = mine:cellAt(root.CFrame.Position - V3.new(0, 5, 0)); return mine:seen(x, y, z) ~= nil end)())
	C2S:FireServer("will", "king"); run(0.3)
	check("king: second time only after the cooldown", count("will", me.UserId) == 1 and saw("willCd").b == B.Wills.king.cd)

	-- ЖЕЛЕЗНАЯ ВОЛЯ: урон по блоку
	run(1)
	local dmg0 = Mine.damage
	local last
	Mine.damage = function(self, c, d, out) last = d; return dmg0(self, c, d, out) end
	local function strike()
		last = nil
		local x, y, z = mine:cellAt(root.CFrame.Position - V3.new(0, 5, 0))
		local c = mine:seen(x, y, z)
		if c then C2S:FireServer("hit", c.k); run(0.6) end
		return last
	end
	local plain = strike()
	-- гладкая чёрная броня: копии рук и оружия, цвет INK в WillFx
	local function armor() local n = 0; for _, o in game.Workspace.Fx:GetDescendants() do if o:IsA("BasePart") and o.Transparency < 0.5 and o.Reflectance > 0.1 and o.Color.R < 0.4 and o.Color.G < 0.15 then n += 1 end end; return n end
	local before = armor()
	C2S:FireServer("will", "iron"); run(0.3)
	local iron = strike()
	run(0.5)
	local worn = armor()
	check("iron: both arms are black (" .. before .. " -> " .. worn .. ")", before == 0 and worn >= 2)
	check("iron: hits blocks x" .. B.Wills.iron.all .. " (" .. tostring(plain) .. " -> " .. tostring(iron) .. ")", plain and iron and near(iron / plain, B.Wills.iron.all))
	run(B.Wills.iron.time)
	check("iron: ends by itself", saw("willOff", me.UserId) ~= nil and near(strike() or 0, plain or 1))
	Mine.damage = dmg0
	run(1.5)
	check("iron: armor is gone", armor() == 0)
	check("no effect parts are left: " .. visible(), visible() < 12)
	-- монеты за мирового босса: миры 1-2 как были, в мирах 3-5 около 60% цены всех уровней мира (выбор владельца)
	for w = 1, 5 do
		local cost = 0
		for l = w == 1 and 1 or B.levelCap(w - 1), B.levelCap(w) - 1 do cost += B.levelCost("Bozzo", l) end
		local part = B.wbReward(w, 1, 1, true) / cost * Heroes.ById.Bozzo.rarity ^ 0.8
		check(("boss coins, world %d: %d%% of its levels"):format(w, part * 100 + 0.5), w == 1 and part > 0.5 and part < 0.65 or w == 2 and part > 0.75 and part < 0.95 or w > 2 and part > 0.55 and part < 0.65)
	end

	-- ДАНЖ
	run(B.Wills.king.cd - 10)
	local made = require("./enter")(E, game, Heroes.ById.Skarn)
	local c = made.center
	local function safe() made.hp = made.maxHp end
	for _ = 1, 400 do if next(made.mobs) then break end; E.step(0.05); safe() end
	check("coat: armor", near(made.maxHp, B.maxHp("Tazo", p.heroes.Tazo)) and near(made.o.armor(), 0.85))
	-- провидец: десять промахов, потом больно
	root.CFrame = CF.new(c + V3.new(0, 3, 0))
	made.o.guard0 = nil
	made.wait = 1e9
	log = {}
	C2S:FireServer("will", "seer"); run(0.2)
	local before, misses = made.hp, 0
	for _ = 1, 10 do made:hurtPlayer(20); misses += made.hp == before and 1 or 0; run(0.3, function() made.hp = before end) end
	check("seer: 10 blows miss (" .. misses .. "), the last one tells 0 left", misses == 10 and saw("willDodge") and saw("willDodge").b == 0)
	run(0.4); made.hp = made.maxHp; before = made.hp
	made:hurtPlayer(20)
	check("seer: the 11th hurts, the coat softens it", made.hp < before and near(before - made.hp, 20 * 0.85))
	made.hp = made.maxHp
	made.wait = nil
	-- король: все замерли, начатые удары пропали
	for _ = 1, 400 do if next(made.mobs) and not made.wait then break end; E.step(0.05); safe() end
	local m
	for _, one in made.mobs do m = one end
	if not m then m = made:spawnFoe("saber", c + V3.new(0, 0, -8), false) end
	run(1, safe)
	log = {}
	local hurt0, hits = made.hurtPlayer, 0
	made.hurtPlayer = function(...) hits += 1; return hurt0(...) end
	C2S:FireServer("will", "king"); E.step(0.05); E.step(0.05); E.step(0.05)
	local w = saw("will", me.UserId)
	check("king: foes freeze in the dungeon", w and w.c.stun == 5 and #w.c.ids >= 1)
	local at = {}
	for id, one in made.mobs do at[id] = one.pos end
	hits = 0
	local moved = 0
	run(4.5, function() safe(); for id, one in made.mobs do if at[id] and (one.pos - at[id]).Magnitude > 0.05 then moved += 1 end end end)
	check("king: frozen foes do not walk or hit (" .. moved .. " steps, " .. hits .. " hits)", moved == 0 and hits == 0 and count("dFoe") == 0)
	run(6, safe)
	local walk = 0
	for id, one in made.mobs do if at[id] and (one.pos - at[id]).Magnitude > 0.5 then walk += 1 end end
	check("king: then they walk again", walk > 0 or count("dFoe") > 0 or next(made.mobs) == nil)
	made.hurtPlayer = hurt0
	-- босс данжа замирает
	for _, one in table.clone(made.mobs) do made.mobs[one.id] = nil; one.alive = false end
	made.wait, made.wave = nil, made.waves
	made:nextWave()
	for _ = 1, 600 do if made.boss and not made:entering() then break end; E.step(0.05); safe() end
	run(3, safe)
	run(math.max(0, B.Wills.king.cd - 13), safe)
	log = {}
	C2S:FireServer("will", "king"); run(0.2, safe)
	local pos, casts = made.boss.pos, count("dCast")
	local f = saw("will", me.UserId)
	run(4.4, safe)
	check("king: dungeon boss stands still for 5 s", f and f.c.ids and (made.boss.pos - pos).Magnitude < 0.05 and count("dCast") == casts)
	run(5, safe)
	check("king: then he fights again", count("dCast") > casts or (made.boss.pos - pos).Magnitude > 0.5)
	-- сабля и железо по боссу
	check("saber and Iron Will: boss gets x" .. 1.15, near(made.o.versus(), 1.15))
else
	-- ВТОРОЙ ИГРОК: только на сервере, клиент видит его как соседа
	E.everyone = { me }
	E.saved = nil -- у второго свой профиль, с нуля
	local mate = roblox.Instance.new("Player"); mate.Name = "Mate"; mate.UserId = 777; pcall(function() mate.DisplayName = "Mate" end)
	roblox.Instance.new("PlayerGui").Parent = mate
	mate.Parent = PL
	table.insert(E.everyone, mate)
	-- события сервера слышит настоящий клиент первого игрока, второму хватает журнала
	local heard = {}
	E.ears = setmetatable({}, { __index = function(_, who)
		return function(net, ...)
			if who == me then
				local a = table.pack(...)
				E.sig(game.ReplicatedStorage[net], "OnClientEvent"):Fire(table.unpack(a, 1, a.n))
			else
				table.insert(heard, { k = (...), a = select(2, ...), b = select(3, ...) })
			end
		end
	end })
	E.sig(PL, "PlayerAdded"):Fire(mate)
	run(2)
	E.freeze = true
	local q = Data.get(mate)
	q.rolled, q.equipped = true, "Bozzo"
	q.heroes.Bozzo = { l = 10, s = 0, r = {} }
	mate:SetAttribute("Hero", "Bozzo") -- по нему клиент узнаёт, кого рисовать
	C2S:FireServer("test", "loot"); run(2.4)
	for _ = 1, 12 do
		local b = find("NEXT", "TextButton") or find("AWESOME", "TextButton")
		if b and shown(b) then E.sig(b, "Activated"):Fire(); run(0.1) end
	end
	local function as(who, ...) E.player = who; C2S:FireServer(...); E.player = me end
	boss:spawnNow("morrow")
	boss.timer = 3
	local there = mate.Character.HumanoidRootPart
	local function enter()
		root.CFrame = boss.hooks.portal.CFrame; there.CFrame = boss.hooks.portal.CFrame
		as(me, "wb"); as(mate, "wb"); run(0.6)
	end
	enter()
	check("both are in the fight", p ~= q and boss.players[me] ~= nil and boss.players[mate] ~= nil)
	local C = boss.center
	local think0, strike0 = boss.think, boss.strike
	boss.think, boss.choose = function() end, function() end -- босс не бьёт: проверяем, что делают игроки
	run(9)
	local function put(a, b) root.CFrame = CF.new(C + a); there.CFrame = CF.new(C + b) end
	put(V3.new(30, 3, 30), V3.new(-30, 3, 30)); run(0.5)
	local maxHp = boss.players[me].max
	check("health is plain", math.abs(maxHp - B.maxHp("Tazo", p.heroes.Tazo)) < 1e-6)

	-- ПОЛОСКА НАД СОЮЗНИКОМ
	boss.players[mate].safe = 0
	boss:hurt(mate, 0.3); run(0.4)
	local over = there:FindFirstChild("Health")
	check("mate has a health bar over the head: " .. tostring(mate:GetAttribute("Hp")), over and over.Enabled and math.abs(mate:GetAttribute("Hp") - 0.7) < 0.021 and root:FindFirstChild("Health") == nil)

	-- УПАЛ
	log = {}
	boss.players[me].safe = 0
	boss:hurt(me, 5); run(0.4)
	check("fall: lies and waits, not sent home", boss.players[me] and boss.players[me].down ~= nil and me:GetAttribute("InBoss") == true and saw("wbDown", me.UserId).b == true)
	check("fall: card, beacon, no walking", shown(find("YOU ARE DOWN")) and Fx.Rescue.list[me.UserId] ~= nil and me.Character.Humanoid.WalkSpeed == 0)
	local hp = boss.boss.hp
	C2S:FireServer("hit", 0); C2S:FireServer("skill", 1, boss.boss.pos); C2S:FireServer("will", "iron"); run(1)
	check("fall: cannot hit, cast or use wills", boss.boss.hp == hp and saw("will") == nil)
	local left = boss.players[me].down.left
	-- союзник подошёл
	put(V3.new(30, 3, 30), V3.new(30 + B.WB.Aid.r - 1, 3, 30)); run(1.5)
	check("mate is near: revive goes, time stands", boss.players[me].down and boss.players[me].down.k > 0.3 and math.abs(boss.players[me].down.left - left) < 0.15 and shown(find("A TEAMMATE IS HELPING!")))
	run(B.WB.Aid.time - 1.2)
	local pl = boss.players[me]
	check("up: half of health, safe for " .. B.WB.Aid.safe .. " s, card is gone", pl.alive and not pl.down and pl.hp >= maxHp * B.WB.Aid.hp - 0.01 and pl.hp < maxHp and not shown(find("GO HOME")) and Fx.Rescue.list[me.UserId] == nil)
	hp = pl.hp
	boss:hurt(me, 0.3)
	check("up: first seconds nobody can hurt him", boss.players[me].hp == hp)
	run(1)
	check("up: walks again", me.Character.Humanoid.WalkSpeed > 0)
	-- упал союзник, поднимаем мы
	boss.players[mate].safe = 0
	log = {}
	boss:hurt(mate, 5); run(0.4)
	check("mate is down: sign instead of the bar", there:FindFirstChild("Health") and not there.Health.Enabled)
	check("mate is down: he is seen, my buttons work", Fx.Rescue.list[777] ~= nil and not shown(find("GO HOME")))
	run(B.WB.Aid.time + 0.4)
	check("mate is up", boss.players[mate].alive and saw("wbDown", 777).d == true)
	-- не дождался
	put(V3.new(30, 3, 30), V3.new(-30, 3, 30))
	boss.players[mate].safe = 0
	boss:hurt(mate, 5); run(B.WB.Down + 1)
	check("nobody came: goes home after " .. B.WB.Down .. " s", boss.players[mate] == nil and mate:GetAttribute("InBoss") ~= true and Fx.Rescue.list[777] == nil)

	-- ВОЛИ ПРОТИВ МИРОВОГО БОССА
	log = {}
	boss.players[me].safe = 0
	C2S:FireServer("will", "seer"); run(0.2)
	hp = boss.players[me].hp
	boss:hurt(me, 0.3); run(0.2)
	check("seer: world boss misses", boss.players[me].hp >= hp and saw("willDodge", me.UserId) and saw("willDodge").b == B.Wills.seer.n - 1)
	local mob = boss:spawnMob("mate", C + V3.new(0, 0, 30), 1e6, 1.2)
	run(0.3)
	local at, stood = mob and mob.pos, boss.boss.pos
	C2S:FireServer("will", "king"); run(0.3)
	local w = saw("will", me.UserId)
	check("king: his sailor and the world boss itself freeze", w and w.b == "king" and #w.c.ids == 2 and table.find(w.c.ids, boss.boss.id) ~= nil)
	at = mob.pos; run(3)
	check("king: his sailor stands", (mob.pos - at).Magnitude < 0.05)
	-- железо и сабля
	boss.rng = { NextNumber = function() return 0.5 end, NextInteger = function(_, a) return a end }
	boss.guardTill, boss.shielded = nil, false
	hp = boss.boss.hp; boss:hurtMob(me, boss.boss, 10); local plain = hp - boss.boss.hp
	C2S:FireServer("will", "iron"); run(0.3)
	hp = boss.boss.hp; boss:hurtMob(me, boss.boss, 10); local iron = hp - boss.boss.hp
	check("saber x1.15, Iron Will more: " .. plain .. " -> " .. iron, math.abs(plain - 11.5) < 1e-6 and math.abs(iron / plain - B.Wills.iron.boss / B.Wills.iron.all) < 1e-6)

	-- УПАЛИ ВСЕ: здоровье босса остаётся
	enter(); put(V3.new(30, 3, 30), V3.new(-30, 3, 30)); run(B.WB.JoinSafe + 0.5)
	boss.boss.hp = boss.boss.max * 0.55
	run(20) -- провидец кончился
	for _, one in { me, mate } do boss.players[one].safe = 0; boss:hurt(one, 9) end
	run(0.6)
	check("wipe: both are home, boss keeps 55%", next(boss.players) == nil and math.abs(boss.boss.hp / boss.boss.max - 0.55) < 0.01 and me:GetAttribute("InBoss") ~= true)
	check("wipe: nothing is left on my screen", not shown(find("GO HOME")) and next(Fx.Rescue.list) == nil)
	run(2)
	-- ПОБЕДА И НАГРАДА
	enter(); put(V3.new(30, 3, 30), V3.new(-30, 3, 30)); run(1)
	check("came back to the same boss", boss.players[me] ~= nil and boss.boss.hp / boss.boss.max < 0.6)
	q.loot, q.worn, p.loot, p.worn = {}, {}, {}, {}
	local drop0 = B.WB.Drop
	B.WB.Drop = 1
	boss:hurtMob(mate, boss.boss, 10) -- кто босса ни разу не ударил, награды не получает
	run(B.WB.Stay + 1)
	boss.players[mate].safe = 0
	boss:hurt(mate, 9); run(0.2)
	log = {}
	boss:hurtMob(me, boss.boss, 1e12); run(1)
	local got = saw("loot")
	check("win: sure drop gives all six", got and #got.a >= 6 and p.loot.crown and p.loot.iron and p.worn.crown)
	check("win: the fallen one gets his reward and stands up", q.loot.saber == true and (boss.players[mate] == nil or not boss.players[mate].down))
	B.WB.Drop = drop0
	run(B.WB.Out + 10)
	check("home again, find is shown after the scene", me:GetAttribute("InBoss") ~= true and Ui.busy == true and find("NEW TREASURE!") ~= nil)
	-- шанс: тысяча побед
	local n, masks, tries = 0, 0, 4000
	for _ = 1, tries do
		p.loot, p.worn = {}, {}
		boss.hooks.reward(me, 0.5, 1, true, B.WBById.morrow, true)
		for id in p.loot do if T.ById[id].evo then masks += 1 else n += 1 end end
	end
	check(string.format("drop chance is 5%% each: %.2f%%", n / tries / 6 * 100), math.abs(n / tries / 6 - drop0) < 0.006)
	check(string.format("evolution mask is 10%%: %.2f%%", masks / tries * 100), math.abs(masks / tries - B.EvoDrop) < 0.015)
	p.loot, p.worn = {}, {}
	boss.hooks.reward(me, 0.01, 1, true, B.WBById.morrow, false)
	check("who came for one hit gets coins only", next(p.loot) == nil)
end
for e in E.errors do bad += 1; print("ERR", e) end
print(bad == 0 and "treasures " .. MODE .. " PASS" or bad .. " BAD")
