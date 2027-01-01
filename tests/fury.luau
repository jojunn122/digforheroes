-- ЯРОСТЬ KORRAG: после G все скиллы красные, сильнее и со своими добавочными взрывами, потом сила уходит.
-- lune run tests/fury.luau server: настоящий данж. lune run tests/fury.luau: эффекты вперёд, наискосок и вниз (TOUCH=1: телефон, NOMESH=1: без сеток)
local process = require("@lune/process")
local E = require("./env"); E.seed = 7
local MODE = process.args[1] or "fx"
E.touch = process.env.TOUCH ~= nil
E.skipRigs = MODE == "server"
local game = E.load("DigForHeroes.rbxl")
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local V3, CF = E.env.Vector3, E.CF
if process.env.NOMESH then E.req(S.MeshKit).load = function() end end
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local function run(t) for _ = 1, math.max(1, math.floor(t * 20 + 0.5)) do E.step(0.05) end end
local Sh, B, Heroes = E.req(S.SkillShapes), E.req(S.Balance), E.req(S.Heroes)
local hero, F = Heroes.ById.Korrag, B.Fury
E.saved = { coins = 0, ores = {}, relics = {}, equipped = "Korrag", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 9, blocks = 0, heroes = { Korrag = { l = 40, s = 1, r = {}, evo = true } } }
E.run(Srv.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
run(3)
local Client = game.StarterPlayer.StarterPlayerScripts.Client
local Fx = E.req(Client.Fx)
if MODE == "server" then
	local C2S, S2C = game.ReplicatedStorage.C2S, game.ReplicatedStorage.S2C
	local said = {}
	E.sig(S2C, "OnClientEvent"):Connect(function(k, _, time) if k == "fury" then table.insert(said, time) end end)
	local made = require("./enter")(E, game, Heroes.ById.Skarn)
	made.curse = function() end
	run(3)
	local log = {}
	made.skill = function(_, shapes, dmg) table.insert(log, { t = E.now, dmg = dmg, shapes = shapes }) end
	made.maxHp, made.hp = 1e6, 1e6
	made.step = function() end
	run(40)
	local function cast(i) log = {}; C2S:FireServer("skill", i, made.center + V3.new(0, 0, -20)); run(6); local sum = 0; for _, e in log do sum += e.dmg end; return #log, sum end
	local calm = {}
	for i = 1, 4 do local n, sum = cast(i); calm[i] = { n = n, sum = sum }; run(40) end
	check("before G nothing is added", calm[1].n == 2 and calm[2].n == 6 and calm[3].n == 4 and calm[4].n == 4)
	cast(1) -- Q на перезарядке: пробуждение её сбросит
	log = {}; C2S:FireServer("skill", 5, made.center + V3.new(0, 0, -20)); run(12.5)
	check("G wakes the fury for everyone", #said == 1 and math.abs(said[1] - F.time - (Sh.Rage.all - Sh.Rage.hit)) < 0.01)
	for i, more in { 4, 7, 8, 7 } do
		local n, sum = cast(i)
		check(string.format("skill %d: %d hits (+%d), %.0f times stronger", i, n, n - calm[i].n, sum / calm[i].sum), n - calm[i].n == more and sum > calm[i].sum * F.power * 1.5)
	end
	local again = cast(1)
	check("twice as fast", again > 0)
	run(F.time)
	local n, sum = cast(4)
	check("then the power is gone", n == calm[4].n and math.abs(sum / calm[4].sum - 1) < 0.01)
else
	local Rig = E.req(S.Rig)
	local top = E.touch and 600 or 1800
	local folder = game.Workspace.Fx
	local function seen() local n = 0; for _, q in folder:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 0.98 and q.CFrame.Position.Y < 5000 then n += 1 end end; return n end
	local feet = CF.new(0, 1000, 0)
	for i = 1, 4 do
		local sk = hero.skills[i]
		for _, to in { V3.new(0, -3, -26), V3.new(0, -9, -11), V3.new(0, -20, 0) } do
			local nums = B.furious(B.HeroSkills.Korrag[i])
			local o = feet.Position + V3.new(0, 3, 0)
			local shapes = Sh.furious(sk.kind, Sh.make(sk.kind, nums.radius, o, o + to, E.Random.new(2), nums.len, nums), F.extra)
			local busy = Sh.busy(sk.kind, shapes)
			local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
			for _, q in rig.parts do q.Parent = game.Workspace end
			local function pose() for k, cf in rig:step(0.05, feet, 0) do rig.parts[k].CFrame = cf end end
			local wind, before, most = Sh.delay(sk.kind), seen(), 0
			pose()
			Fx.blade(rig, sk.kind, shapes, wind, "Korrag", "w" .. i, true)
			E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, "Korrag", "s" .. i, true)
			for _ = 1, 100 do pose(); E.step(0.05); most = math.max(most, seen() - before) end
			run(4)
			check(string.format("%s to %d,%d: at most %d parts, %d left, free in %.2f s", sk.kind, to.Y, to.Z, most, seen() - before, busy), most > 20 and most <= top and seen() - before <= 0 and busy < 4.5)
			rig:destroy(); run(0.1)
		end
	end
	-- красный вид в мире: включился, погас, краски вернулись
	local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
	for _, q in rig.parts do q.Parent = game.Workspace end
	for k, cf in rig:step(0.05, feet, 0) do rig.parts[k].CFrame = cf end
	local was, before = {}, seen()
	for k, q in rig.parts do was[k] = q.Color end
	local function far() local n = 0; for k, q in rig.parts do local a, b = q.Color, was[k]; if math.abs(a.R - b.R) + math.abs(a.G - b.G) + math.abs(a.B - b.B) > 0.05 then n += 1 end end; return n end
	Fx.Rage.fury("test", 8, function() return rig end)
	local function go(t) for _ = 1, t * 20 do for k, cf in rig:step(0.05, feet, 0) do rig.parts[k].CFrame = cf end; E.step(0.05) end end
	go(5)
	check("he is red (" .. far() .. " of " .. #rig.parts .. " parts)", far() > #rig.parts * 0.6 and rig.angry == true)
	go(5)
	check("and his own colours are back", far() == 0 and not rig.angry and seen() - before <= 0)
end
local errs = 0; for e in E.errors do errs += 1; print("ERR", e) end
check("no errors", errs == 0)
print("fury test " .. (bad == 0 and "PASS" or "FAIL"))
if bad > 0 then process.exit(1) end
