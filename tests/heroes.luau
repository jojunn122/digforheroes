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
-- MAX качает до потолка одним нажатием, а без монет останавливается и в минус не уходит
do
	local B, id, l0, un = E.req(S.Balance), p.equipped, e.l, p.unlocked
	local function press(l, coins, n) e.l, p.coins = l, coins; game.ReplicatedStorage.C2S:FireServer("level", id, n); E.step(0.1); return e.l end
	p.unlocked = 5
	check("MAX: one press goes to the cap " .. B.levelCap(5), press(1, 1e18, "max") == B.levelCap(5) and B.levelCap(5) == 130)
	local some = B.levelCost(id, 1) + B.levelCost(id, 2) + 1
	check("MAX: stops when coins run out", press(1, some, "max") == 3 and p.coins == 1)
	check("one level per press on LEVEL UP", press(1, 1e18, 1) == 2)
	e.l, p.coins, p.unlocked = l0, 777, un
end
-- призыв в каждом мире, даже если героев там ещё нет
local rng = E.Random.new(7)
for w = 1, 5 do
	local own = {}; for _, h in H.List do own[h.world] = true end
	local ok = true
	for _ = 1, 200 do local h = H.roll(rng, 1 + w, nil, w); if not h or (own[w] and h.world ~= w) then ok = false end end
	check("roll in world " .. w, ok)
end
-- третий скилл есть с Rare, четвёртый у Legendary: чужой номер сервер не принимает
local Sh = E.req(S.SkillShapes)
for _, h in H.List do
	for i, sk in h.skills do
		local shapes = Sh.make(sk.kind, sk.radius, E.CF.new(0, 0, 0).Position, E.CF.new(0, -4, -9).Position, rng, sk.len, sk)
		local sum = 0; for _, one in Sh.strikes(shapes) do sum += one.m end
		check(h.id .. " skill " .. i .. " full damage", math.abs(sum - 1) < 1e-6)
	end
end
local casts = {}
E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, _, _, _, _, id, i) if k == "fx" then casts[id .. i] = (casts[id .. i] or 0) + 1 end end)
local ORG = game.Workspace.Plots.Plot1:GetAttribute("Origin") -- центр своей делянки
local HOME, SPOT = E.CF.new(ORG.X, ORG.Y + 4, ORG.Z), E.CF.new(ORG.X, ORG.Y - 10, ORG.Z).Position
E.player.Character.HumanoidRootPart.CFrame = HOME
for _, id in { "Bozzo", "Skarn", "Bramble", "Rukko", "Brannok", "Selka", "Hodrek" } do
	p.heroes[id] = p.heroes[id] or { l = 1, s = 0, r = {} }; p.equipped = id
	-- у Brannok 4 запирает остальные скиллы, а имитация не держит порядок: сначала 3, потом 4. У Selka так же с 1 (3 это полёт)
	if id == "Hodrek" then for _ = 1, 600 do E.step(0.1) end end -- кулдаун ульты Selka общий по номеру скилла
	if id == "Selka" or id == "Hodrek" then for _, i in { 1, 4 } do game.ReplicatedStorage.C2S:FireServer("skill", i, SPOT); for _ = 1, 100 do E.step(0.1) end end; continue end
	-- герой занят, пока скилл не закончился: 4 ждёт, пока пройдёт 3
	if id == "Brannok" then game.ReplicatedStorage.C2S:FireServer("skill", 3, SPOT); for _ = 1, 50 do E.step(0.1) end end
	for _, i in { 3, 4, 0, 1.5, 0 / 0, "1" } do game.ReplicatedStorage.C2S:FireServer("skill", i, SPOT) end
	for _ = 1, id == "Brannok" and 460 or 260 do E.step(0.1) end -- кулдауны общие по номеру скилла: ждём, пока пройдёт самый длинный
end
check("Bozzo has no skill 3", casts.Bozzo3 == nil)
check("Skarn skill 3 works", casts.Skarn3 == 1)
check("Bramble skill 3 works", casts.Bramble3 == 1)
check("Rukko skill 3 works", casts.Rukko3 == 1)
check("Rukko has no skill 4", casts.Rukko4 == nil)
check("Brannok skills 3 and 4 work", casts.Brannok3 == 1 and casts.Brannok4 == 1)
check("Selka skills 1 and 4 work", casts.Selka1 == 1 and casts.Selka4 == 1)
check("Hodrek skills 1 and 4 work", casts.Hodrek1 == 1 and casts.Hodrek4 == 1)
-- прицел очереди: мусор и чужие числа сервер молча пропускает
for _, v in { 0 / 0, "x", E.CF.new(0, 0, 0), E.CF.new(1e9, 0, 0).Position, E.CF.new(ORG.X, ORG.Y - 10, ORG.Z + 15).Position } do game.ReplicatedStorage.C2S:FireServer("aim", v) end
for _ = 1, 30 do E.step(0.1) end
local n = 0; for _ in casts do n += 1 end
check("junk skill numbers ignored", n == 9)
-- пробуем все скиллы и смену мира
for w = 1, 3 do
	p.world = w; E.player.Character.HumanoidRootPart.CFrame = HOME
	for i = 1, 4 do game.ReplicatedStorage.C2S:FireServer("skill", i, SPOT) end
	for _ = 1, 130 do E.step(0.1) end
end
for e in E.errors do bad += 1; print("ERR", e) end
print("heroes test", bad == 0 and "PASS" or "FAIL")
