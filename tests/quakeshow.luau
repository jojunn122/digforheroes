-- Катсцена ульты Hodrek (F, Twin Leviathans): файл владельца src/quake и то, чем он держится за игру (client/QuakeScene).
-- lune run tests/quakeshow.luau            сцена идёт до конца, SKIP в любой миг, свет, камера и звук возвращаются, в роли Hodrek
-- SKIN=1: скин игрока R15, SKIN=6: R6 (вместо него снимается Hodrek), TOUCH=1: телефон. live: вся игра вместе, жмём F
local process = require("@lune/process")
local E = require("./env")
E.touch = process.env.TOUCH ~= nil
local SKIN = process.env.SKIN
local LIVE = process.args[1] == "live"
if SKIN or LIVE then E.body = SKIN == "6" and E.r6 or E.r15 end
local game = E.load(process.env.PLACE or "DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local V3, CF, S = E.env.Vector3, E.CF, game.ReplicatedStorage.Shared
local C = game.StarterPlayer.StarterPlayerScripts.Client
local Light, Sound = game:GetService("Lighting"), game:GetService("SoundService")
local function light()
	local out = {}
	for _, k in { "ClockTime", "Brightness", "Ambient", "OutdoorAmbient", "ExposureCompensation", "EnvironmentDiffuseScale", "EnvironmentSpecularScale", "GlobalShadows" } do out[k] = tostring(Light[k]) end
	local kids = {}
	for _, c in Light:GetChildren() do table.insert(kids, c.ClassName .. c.Name) end
	table.sort(kids); out.kids = table.concat(kids, ",")
	return out
end
local function same(a, b) for k, v in a do if b[k] ~= v then return false, k .. ": " .. v .. " -> " .. tostring(b[k]) end end; return true, "" end
local ws = game:GetService("Workspace")
local function rest() -- что осталось от сцены
	local n = ws:FindFirstChild("QuakeStage") and 1 or 0
	n += Sound:FindFirstChild("QuakeCutscene") and 1 or 0
	return n + (E.player.PlayerGui:FindFirstChild("QuakeCover") and 1 or 0)
end

if LIVE then
	E.saved = { coins = 0, ores = {}, relics = {}, equipped = "Hodrek", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0, heroes = { Hodrek = { l = 40, s = 0, r = {} } } }
	E.run(game.ServerScriptService.Server.Main); E.join()
	for _ = 1, 40 do E.step(0.1) end
	E.name15(E.player.Character)
	local root, hum = E.player.Character.HumanoidRootPart, E.player.Character:FindFirstChildOfClass("Humanoid")
	local B = E.req(S.Balance)
	root.CFrame = CF.new(ws.Plots.Plot1:GetAttribute("Origin") + V3.new(0, 4, 0))
	E.task.spawn(function() E.run(C.Main) end)
	local Fx = E.req(C.Fx)
	for _ = 1, 60 do E.step(0.05) end
	local function press(key) E.sig(game:GetService("UserInputService"), "InputBegan"):Fire({ UserInputType = E.env.Enum.UserInputType.Keyboard, KeyCode = E.env.Enum.KeyCode[key] }, false) end
	local count, at0 = 0, root.CFrame
	root.CFrame = CF.new(ws.Plots.Plot1:GetAttribute("Origin") + V3.new(0, 4, 30))
	for _ = 1, 20 do E.step(0.05) end
	local before = light()
	root.CFrame = at0
	for _ = 1, 10 do E.step(0.05) end
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, list) if k == "broke" then count += #list end end)
	press("F")
	local t0 = E.now
	for _ = 1, 6 do E.step(0.05) end
	check("F starts the scene, the hero stands", Fx.Scene.active and ws:FindFirstChild("QuakeStage") ~= nil and hum.WalkSpeed == 0)
	check("the player's own skin is on the stage", ws.QuakeStage:FindFirstChild("Caster") ~= nil)
	while Fx.Scene.active and E.now - t0 < 30 do E.step(1 / 30) end
	local long = E.now - t0
	check(string.format("the scene lasts %.1f s, blocks broken %d", long, count), long > 17 and long < 19.5 and count > 60)
	check("safe and standing until the very end, then free", hum.WalkSpeed == B.WalkSpeed or (function() for _ = 1, 20 do E.step(0.05) end; return hum.WalkSpeed == B.WalkSpeed end)())
	-- ульта вырыла яму, и он в неё упал, а внизу свет другой: смотрим с прежнего места
	root.CFrame = CF.new(ws.Plots.Plot1:GetAttribute("Origin") + V3.new(0, 4, 30))
	for _ = 1, 40 do E.step(0.05) end
	local ok, why = same(before, light())
	check("the light of the world is back " .. why, ok)
	check("nothing left (" .. rest() .. ")", rest() == 0)
	press("F"); for _ = 1, 6 do E.step(0.05) end
	check("F waits for its cooldown", not Fx.Scene.active)
else
	E.join()
	local Heroes, Shapes, B = E.req(S.Heroes), E.req(S.SkillShapes), E.req(S.Balance)
	local Fx = E.req(C.Fx)
	local hero = Heroes.ById.Hodrek
	local cam = ws.CurrentCamera
	local wind = Shapes.delay("tsunami")
	check("F is the fourth skill of Hodrek", hero.skills[4].kind == "tsunami")
	for _ = 1, 60 do E.step(0.05) end
	if SKIN then
		if not ws:FindFirstChild("Plots") then local f = E.env.Instance.new("Folder"); f.Name = "Plots"; f.Parent = ws end
		E.player:LoadCharacter()
	end
	local ch = SKIN and E.player.Character or nil
	if ch then E.name15(ch) end
	Fx.Scene.prepare(hero)
	for _ = 1, 200 do E.step(0.05); Fx.step(0.05) end
	check("warm-up cleans after itself", E.player.PlayerGui:FindFirstChild("QuakeWarmup") == nil)
	local total = Fx.Scene.length("tsunami")
	check(string.format("safe for the whole scene: %.1f s of %.1f", wind + Shapes.Finale.tsunami + B.SceneSafe.tsunami, total), wind + Shapes.Finale.tsunami + B.SceneSafe.tsunami >= total)
	local before, cf0, type0, ended = light(), cam.CFrame, cam.CameraType, 0
	local function play() Fx.Scene.play({ hero = hero, i = 4, wind = wind, ch = ch, size = hero.size, onEnd = function() ended += 1 end }) end
	local function tick(dt) E.step(dt); Fx.step(dt) end
	for _, fps in { 30, 60, 144 } do
		local n, t, spent, worst, flip = ended, 0, 0, 0, 0
		play()
		local stage = ws:FindFirstChild("QuakeStage")
		local double = stage and stage:FindFirstChild("Caster")
		check(fps .. " FPS: " .. (double and "own skin" or "Hodrek") .. " in the leading part", stage ~= nil and (double ~= nil) == (SKIN == "1"))
		local last = {}
		while Fx.Scene.active and t < 25 do
			local c0 = os.clock()
			tick(1 / fps); t += 1 / fps
			local cost = os.clock() - c0
			spent += cost; worst = math.max(worst, cost)
			if Fx.Scene.active and math.abs(cam.CFrame.Position.Y - Fx.Scene.FLOOR.Y) > 400 then flip += 1 end
		end
		check(string.format("%d FPS: %.2f s, ends once, camera stays on the stage (%d), %.1f ms of script a frame here, worst %.0f", fps, t, flip, spent / (t * fps) * 1000, worst * 1000), math.abs(t - total) < 0.15 and ended == n + 1 and flip == 0)
		for _ = 1, 60 do tick(0.05) end
		local ok, why = same(before, light())
		check(fps .. " FPS: light and camera back " .. why, ok and cam.CameraType == type0 and (cam.CFrame.Position - cf0.Position).Magnitude < 1 and cam.FieldOfView == 70)
		check(fps .. " FPS: nothing left (" .. rest() .. ")", rest() == 0)
	end
	for _, at in { 0.4, 2, 4.5, 8, 13.6, 16.5 } do
		local n = ended
		play()
		for _ = 1, at * 30 do tick(1 / 30) end
		Fx.Scene.skip()
		for _ = 1, 60 do tick(0.05) end
		local ok, why = same(before, light())
		check(string.format("SKIP at %.1f: clean, light back %s", at, why), ended == n + 1 and ok and rest() == 0 and not Fx.Scene.active)
	end
	-- SKIP: в мире видны те же волны, только меньше, и потом всё убрано. Поздний SKIP тоже показывает столкновение
	local Rig = E.req(S.Rig)
	local base = V3.new(0, 1000, 0)
	E.floorY = 1000
	local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
	local function found(name) local f = ws:FindFirstChild("Fx"); return f and f:FindFirstChild(name) end
	for _, at in { 0.5, 2, 5, 10 } do
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], hero.size)
		rig.model.Parent = ws
		local function step(dt) tick(dt); for i, cf in rig:step(dt, feet, 0) do rig.parts[i].CFrame = cf end end
		step(0.05)
		local sk = B.mining(hero.skills[4])
		local o = base + V3.new(0, 3, 0)
		local shapes = Shapes.make("tsunami", sk.radius, o, o + V3.new(0, -3, -10), E.Random.new(3), sk.len, sk)
		play()
		Fx.blade(rig, "tsunami", shapes, wind, "Hodrek", "w4", true, true)
		E.task.delay(wind, Fx.burst, shapes, {}, "tsunami", "Hodrek", "s4", true, true)
		local early = false
		for _ = 1, at * 30 do step(1 / 30); early = early or found("BillowWaves") ~= nil end
		Fx.Scene.skip()
		local fists, waves, high, near = false, false, 0, 1e9
		for _ = 1, 9 * 30 do
			step(1 / 30)
			fists, waves = fists or found("BillowFists") ~= nil, waves or found("BillowWaves") ~= nil
			local w = found("BillowWaves")
			local r = w and w:FindFirstChild("WaveA") and w.WaveA:FindFirstChild("RootPart")
			if r then high = math.max(high, r.CFrame.Position.Y - 1000); near = math.min(near, math.abs(r.CFrame.Position.X)) end
		end
		check(string.format("SKIP at %.1f: small new waves in the world (fists %s), they come as near as %.0f studs", at, tostring(fists), near), not early and waves and fists == (at < 3) and near < 25)
		for _ = 1, 90 do step(1 / 30) end
		check(string.format("SKIP at %.1f: the waves are gone, the pose too", at), not found("BillowWaves") and not found("BillowFists") and rig.puppet == nil)
		rig:destroy()
	end
	check("full-size scene again after the small one", E.req(game.ReplicatedStorage.QuakeUltimate.Fx).K == 1)
	-- сцена не запустилась (нет моделей): игра идёт дальше
	game.ReplicatedStorage.QuakeUltimate.Assets.Arena.Name = "Lost"
	local n = ended
	play(); for _ = 1, 20 do tick(0.05) end
	local ok = same(before, light())
	check("a broken scene lets the player go", ended == n + 1 and not Fx.Scene.active and ok)
end
for e in E.errors do bad += 1; print("ERR", e) end
print("quakeshow test " .. (bad == 0 and "PASS" or "FAIL"))
process.exit(bad == 0 and 0 or 1)
