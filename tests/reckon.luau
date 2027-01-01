-- Пробуждение Korrag (G, Red Reckoning): 10 секунд на любой частоте кадров, плавность движения и камеры, повтор, SKIP, уборка за собой, клавиша G, босс им не бьёт.
-- lune run tests/reckon.luau live: вся игра вместе, жмём G. lune run tests/reckon.luau (TOUCH=1: телефон, NOMESH=1: без сеток, SKIN=1: скин игрока)
local process = require("@lune/process")
local E = require("./env")
E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
if process.args[1] == "live" then
	local V3, CF = E.env.Vector3, E.CF
	E.saved = { coins = 0, ores = {}, relics = {}, equipped = "Korrag", rolled = true, world = 2, unlocked = 2, best = { 0, 0, 0, 0, 0 }, cleared = 1, blocks = 0, heroes = { Korrag = { l = 40, s = 1, r = {}, evo = true } } }
	E.run(game.ServerScriptService.Server.Main); E.join()
	for _ = 1, 40 do E.step(0.1) end
	local C, bad = game.StarterPlayer.StarterPlayerScripts.Client, 0
	local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
	local Fx, S = E.req(C.Fx), game.ReplicatedStorage.Shared
	local T, B = E.req(S.SkillShapes).Rage, E.req(S.Balance)
	local root = E.player.Character.HumanoidRootPart
	local hum = E.player.Character:FindFirstChildOfClass("Humanoid")
	local home, plot, dist = root.CFrame.Position, nil, nil
	for _, q in game.Workspace.Plots:GetChildren() do
		local d = (q:GetAttribute("Origin") - home).Magnitude
		if not plot or d < dist then plot, dist = q, d end
	end
	root.CFrame = CF.new(plot:GetAttribute("Origin") + V3.new(0, 4, 0))
	E.task.spawn(function() E.run(C.Main) end)
	for _ = 1, 40 do E.step(0.05) end
	local t0, broke, count, starts = E.now, nil, 0, 0
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, list) if k == "broke" then broke = broke or E.now - t0; count += #list end end)
	local play = Fx.Scene.play
	Fx.Scene.play = function(o) starts += 1; return play(o) end
	local function press(key) E.sig(game:GetService("UserInputService"), "InputBegan"):Fire({ UserInputType = E.env.Enum.UserInputType.Keyboard, KeyCode = E.env.Enum.KeyCode[key] }, false) end
	t0 = E.now
	press("G")
	for _ = 1, 4 do E.step(0.05) end
	check("G starts the scene, the hero stands", starts == 1 and Fx.Scene.active and hum.WalkSpeed == 0)
	press("Q")
	while E.now - t0 < 9.85 do E.step(1 / 30) end
	check(string.format("blocks break with the sword: at %.2f s, %d blocks", broke or -1, count), broke and math.abs(broke - T.hit) < 0.25 and count > 60)
	while E.now - t0 < T.all + 0.6 do E.step(1 / 30) end
	check("the scene is over, the hero is free", not Fx.Scene.active and hum.WalkSpeed == B.WalkSpeed)
	press("G")
	for _ = 1, 10 do E.step(0.05) end
	check("G waits for its cooldown", starts == 1)
	for e in E.errors do bad += 1; print("ERR", e) end
	print("reckon live test " .. (bad == 0 and "PASS" or "FAIL"))
	if bad > 0 then process.exit(1) end
	return
end
E.join()
local V3, CF, S = E.env.Vector3, E.CF, game.ReplicatedStorage.Shared
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local Heroes, Shapes, Rig, B = E.req(S.Heroes), E.req(S.SkillShapes), E.req(S.Rig), E.req(S.Balance)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
for _ = 1, 120 do E.step(0.05) end
local hero, T = Heroes.ById.Korrag, Shapes.Rage
local i = #hero.skills
check("fifth skill is the awakening, bosses keep four", hero.skills[i].kind == "reckon" and Heroes.fight(hero) == 4 and Heroes.fight(Heroes.ById.Tolm) == 4)
check("server hits when the sword lands", math.abs(Shapes.delay("reckon") + Shapes.RageHit - T.hit) < 1e-6 and Shapes.busy("reckon", {}) >= T.hit)
check("safe until the scene ends", Shapes.delay("reckon") + Shapes.Finale.reckon + B.SafeAfter.reckon >= T.all)
Fx.Scene.prepare(hero)
for _ = 1, 400 do E.step(1 / 60); Fx.step(1 / 60) end
local folder = game.Workspace.Fx
local function seen() local n = 0; for _, q in folder:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 0.98 and q.CFrame.Position.Y < 9000 then n += 1 end end; return n end
local ch = process.env.SKIN and E.player.Character or nil
local cam = game.Workspace.CurrentCamera
-- одна катсцена с частотой fps. Возвращает: сколько шла, когда ударила, худший рывок камеры, секунд работы скриптов на кадр
local function play(fps, skip)
	local struck, ended, t, jump, last, was, spent, peak = nil, false, 0, 0, nil, nil, 0, 0
	local strike = Fx.Rage.struck
	Fx.Rage.struck = function(...) struck = t; return strike(...) end
	Fx.Scene.play({ hero = hero, i = i, wind = Shapes.delay("reckon"), ch = ch, size = hero.size, onEnd = function() ended = true end })
	while Fx.Scene.active and t < 20 do
		t += 1 / fps
		E.step(1 / fps)
		local c0 = os.clock()
		Fx.step(1 / fps)
		spent += os.clock() - c0
		if Fx.Scene.active then
			local at = cam.CFrame.Position
			if last then
				local v = (at - last) * fps
				if was then jump = math.max(jump, (v - was).Magnitude / fps) end
				was = v
			end
			last = at
		end
		if fps == 60 and t % 0.25 < 1 / fps then peak = math.max(peak, seen()) end
		if skip and t > skip then Fx.Scene.skip() end
	end
	Fx.Rage.struck = strike
	return t, struck, jump, spent / (t * fps), peak, ended
end
play(60, 1) -- первая строит декорации
for _ = 1, 200 do E.step(0.05); Fx.step(0.05) end
local clean = seen()
for _, fps in { 30, 60, 144, 240 } do
	local t, struck, jump, cost, peak, ended = play(fps)
	check(string.format("%d FPS: lasts %.2f s, hits at %.2f s, camera step %.2f, %.2f ms a frame%s", fps, t, struck or -1, jump, cost * 1000, fps == 60 and ", " .. peak .. " parts" or ""), math.abs(t - T.all) < 2 / fps + 0.001 and struck and math.abs(struck - T.hit) < 2 / fps + 0.001 and ended)
	for _ = 1, 80 do E.step(0.05); Fx.step(0.05) end
	check(string.format("%d FPS: nothing left behind (%d)", fps, seen() - clean), seen() - clean <= 0)
end
for _, at in { 0.6, 2.2, 4, 7, 9.1 } do
	local _, _, _, _, _, ended = play(60, at)
	for _ = 1, 120 do E.step(0.05); Fx.step(0.05) end
	check(string.format("SKIP at %.1f: clean, %d left", at, seen() - clean), ended and seen() - clean <= 0)
end
-- пропал целый ворох кадров перед ударом: сцена не растягивается, удар всё равно виден
do
	local n, strike = 0, Fx.Rage.struck
	Fx.Rage.struck = function(...) n += 1; return strike(...) end
	Fx.Scene.play({ hero = hero, i = i, wind = 1, ch = ch, size = hero.size })
	for _ = 1, 8 * 60 do E.step(1 / 60); Fx.step(1 / 60) end
	E.step(1.3); Fx.step(1.3)
	check("a 1.3 s freeze before the hit: the hit is still there, once", n == 1)
	for _ = 1, 120 do E.step(0.05); Fx.step(0.05) end
	Fx.Rage.struck = strike
	check("and the scene is over in time", not Fx.Scene.active)
end
-- ПЛАВНОСТЬ ТЕЛА на 240 кадрах: ни один сустав не прокручивается за кадр
do
	local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
	local feet, was, worst, who, low = CF.new(0, 1000, 0), {}, 0, "", 9
	rig:step(0, feet, 0)
	rig:dance("reckon", 1)
	for f = 1, 2400 do
		rig:step(1 / 240, feet, 0)
		for _, j in { "head", "torso", "pelvis", "armL", "armR", "foreL", "foreR", "fistL", "fistR", "handR", "legL", "legR", "shinL", "shinR", "footL", "footR" } do
			local r = rig.frames[j].Rotation
			if was[j] then
				local _, a = (was[j]:Inverse() * r):ToAxisAngle()
				if math.abs(a) > worst then worst, who = math.abs(a), string.format("%s at %.2f", j, f / 240) end
			end
			was[j] = r
			if j:sub(1, 4) == "foot" then low = math.min(low, rig.frames[j].Position.Y - 1000) end
		end
	end
	check(string.format("no joint snaps: at most %.1f degrees in 1/240 s (%s), feet %.2f", math.deg(worst), who, low), math.deg(worst) < 16 and low > 0.25)
	rig:destroy()
end
local errs = 0; for e in E.errors do errs += 1; print("ERR", e) end
check("no errors", errs == 0)
print("reckon test " .. (bad == 0 and "PASS" or "FAIL"))
if bad > 0 then process.exit(1) end
