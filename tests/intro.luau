-- ПОЯВЛЕНИЯ БОССОВ (client/Intro, IntroActs, shared/Entrances): каждый герой ждёт на помосте, две волны его трясут, потом выходит биться.
-- Проверяет: без ошибок, камера ушла и вернулась, имя на экране, выходит ровно туда, где его ждёт сервер, без скачка, всё убрано. То же, если нажать SKIP.
-- lune run tests/intro.luau Герой      Сначала целиком, потом второй данж с кнопкой SKIP. TOUCH=1: телефон, NOMESH=1: без сеток
local process = require("@lune/process")
local E = require("./env"); E.seed = 5
E.touch = process.env.TOUCH ~= nil
local NAME = process.args[1] or "Skarn"
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1; print("BAD", name) end end
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
if process.env.NOMESH then local K = E.req(S.MeshKit); K.load = function(n) K.failed[n] = true end end
E.skipRigs = true
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Tazo", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Tazo = { l = 30, s = 0, r = {} } },
}
E.run(Srv.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
for _ = 1, 40 do E.step(0.1) end
local Foes, Heroes, Rig = E.req(S.Foes), E.req(S.Heroes), E.req(S.Rig)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local ws = game.Workspace
local cam = ws.CurrentCamera
local function visible() local n = 0; for _, p in ws.Fx:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.98 and p.CFrame.Position.Y < 5000 then n += 1 end end; return n end
local DT = 1 / 30
local hero = Heroes.ById[NAME]
for i, SKIP in { false, true } do
	E.skipRigs, E.freeze = true, false
	local id = hero.id
	check(id .. ": has a pose, an exit, a length and an act", Foes.Intro[id] ~= nil and rawget(Fx.Intro.Acts, id) ~= nil)
	local made = require("./enter")(E, game, hero, nil, { (i - 1) * 16, 0 })
	E.skipRigs, E.freeze = false, true
	made.wait = 1e9
	local function run(sec, each)
		for _ = 1, math.ceil(sec / DT) do
			made.hp = made.maxHp; E.step(DT)
			if each and each() then return true end
		end
		return false
	end
	run(1)
	local base = visible()
	check(id .. ": waits on the stage", made.arena:FindFirstChild("Prison") ~= nil and not Fx.Intro.playing())
	for w = 2, 3 do
		for _, m in made.mobs do made.mobs[m.id] = nil; m.alive = false end
		made.wave = w - 1; made:nextWave(); run(0.8)
		check(id .. ": wave " .. w, made.wave == w and not Fx.Intro.playing())
	end
	for _, m in made.mobs do made.mobs[m.id] = nil; m.alive = false end
	table.clear(made.pending); table.clear(made.pools)
	local type0 = cam.CameraType
	made.wave = 3; made:nextWave()
	local len, t, peak, shown, out = Foes.Intro[id], 0, 0, false, false
	local stop = SKIP and len * 0.45 or 99
	run(0.1)
	check(id .. ": the camera leaves the player", Fx.Intro.active and cam.CameraType == E.env.Enum.CameraType.Scriptable)
	local gui = Fx.Scene.screen()
	run(len + 1, function()
		t += DT
		if not Fx.Intro.playing() then return true end
		peak = math.max(peak, visible())
		shown = shown or gui.box.Visible and gui.title.Text == id:upper()
		local p = cam.CFrame.Position - made.center
		out = out or p.Magnitude > E.req(Srv.Dungeon).ARENA / 2 + 4 or p.Y < 0.5 or p ~= p
		if t >= stop then Fx.Intro.skip() end
		return false
	end)
	run(0.1)
	check(id .. string.format(": ends in time (%.1f of %.1f)", t, SKIP and stop or len), math.abs(t - (SKIP and math.min(stop, len) or len)) < 0.35)
	check(id .. ": the name was on the screen", SKIP or shown)
	check(id .. ": the camera stays in the hall", not out)
	check(id .. ": the camera is back", not Fx.Intro.active and cam.CameraType == type0 and not gui.g.Enabled)
	-- фигура стоит там же, где босс у сервера
	local b, near = made.boss, 0
	for _, p in ws:GetDescendants() do if p:IsA("BasePart") and p:IsDescendantOf(ws:FindFirstChild("Rigs") or ws) and (p.CFrame.Position - b.pos).Magnitude < 14 then near += 1 end end
	check(id .. ": the boss stands where the server waits for him", near > 8)
	run(0.7)
	check(id .. ": the fight is on", not made:entering())
	made:hurtMob(b, 1e12); E.skipRigs = true; run(9)
	check(id .. ": the hall is gone", made.done and #ws.Arenas:GetChildren() == 0)
	local rest = visible()
	check(id .. ": nothing is left: " .. rest, rest < 25)
	print(string.format("ok  %s%s: %.1f s, %d effect parts at most, %d after", id, SKIP and " skipped" or "", t, peak, rest))
end
for e in E.errors do bad += 1; print("ERR", e) end
print("intro " .. NAME .. " test " .. (bad == 0 and "PASS" or "FAIL " .. bad))
if bad > 0 then process.exit(1) end
