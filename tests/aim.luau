-- Прицел скиллов: курсор в шахте, в данже и далеко, телефон (выбрал, потом ударил), пике Skarn вниз.
-- lune run tests/aim.luau        TOUCH=1: то же с телефоном
local process = require("@lune/process")
local E = require("./env")
E.touch = process.env.TOUCH ~= nil
E.seed = 3
local game = E.load("DigForHeroes.rbxl")
local V3 = E.env.Vector3
local S = game.ReplicatedStorage.Shared
local bad = 0
local function check(name, ok, more) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name, more or "") end
local C = game.StarterPlayer.StarterPlayerScripts.Client
local H = E.req(S.Heroes)
for i = #H.List, 1, -1 do if H.List[i].id ~= "Skarn" then table.remove(H.List, i) end end
E.run(game.ServerScriptService.Server.Main)
E.join()
E.task.spawn(function() E.run(C.Main) end)
local function run(t) for _ = 1, math.ceil(t * 30) do E.step(1 / 30) end end
run(2)

-- 1. точка прицела
local Aim, Shapes, Balance = E.req(C.Aim), E.req(S.SkillShapes), E.req(S.Balance)
local root = V3.new(0, 1003, 0)
local eye = V3.new(0, 1018, 14)
local function at(p, o) o = o or {}; o.root, o.from, o.dir = root, eye, p - eye; return Aim.point(o) end
check("mine: the block under the cursor", (at(V3.new(3, 990, 0), { hit = V3.new(3, 990, 0) }) - V3.new(3, 990, 0)).Magnitude < 0.01)
local far = at(V3.new(60, 1000.5, -60), { reach = 60 })
check("cursor far away: aims that way, not under the feet", math.abs(far.X + far.Z) < 0.5 and far.X > 8, tostring(far))
local sky = at(eye + V3.new(5, 3, -5), { floor = 1000.5, mobs = {} })
check("cursor on the sky: aims forward", sky.X > 10 and sky.Z < -10 and math.abs(sky.Y - 1000.5) < 1, tostring(sky))
local mobs = { { pos = V3.new(10, 1000, -10), scale = 1 }, { pos = V3.new(-20, 1000, 0), scale = 1 } }
check("dungeon: next to a mob sticks to it", at(V3.new(13, 1000.5, -11), { mobs = mobs }) == mobs[1].pos)
check("dungeon: on the body of a mob", at(mobs[2].pos + V3.new(0, 2, 0), { mobs = mobs }) == mobs[2].pos)
local empty = at(V3.new(0, 1000.5, -30), { mobs = mobs })
check("dungeon: empty ground stays empty ground", (empty - V3.new(0, 1000.5, -30)).Magnitude < 0.1, tostring(empty))

-- 2. пике: линия бьёт сразу, щелчок добивает, вместе ровно один урон
local sk = H.ById.Skarn.skills[1]
for name, to in { down = V3.new(0, -20, 0), slope = V3.new(8, -8, 0), flat = V3.new(20, 0, 0) } do
	local sh = Shapes.make("lunge", sk.radius, root, root + to, E.Random.new(1), sk.len, sk)
	local sum = 0
	for _, one in Shapes.strikes(sh) do sum += one.m end
	check("lunge " .. name .. ": along the cursor, damage 1", (sh[1].d - to.Unit).Magnitude < 1e-3 and #sh == 2 and (sh[1].t or 0) == 0 and math.abs(sum - 1) < 1e-6, sum)
end
check("boss lunge is one hit as before", #Shapes.make("lunge", 5, root, root + V3.new(20, 0, 0), E.Random.new(1), 36) == 1)
local n = 0
for _, h in H.ById do for _, q in h.skills do n += 1; check("aim of " .. q.name, type(Aim.needs(q.kind)) == "boolean" and Aim.needs(q.kind) == (Shapes.Around[q.kind] == nil)) end end

-- 3. вся игра: призвали Skarn, жмём скилл
local Ui = E.req(C.Ui)
local gui = E.player:FindFirstChild("PlayerGui")
local function click(text)
	for _, b in gui:GetDescendants() do if b:IsA("TextButton") and b.Text:find(text, 1, true) then E.sig(b, "Activated"):Fire(); return true end end
end
assert(click("SUMMON YOUR HERO"), "no summon"); run(12)
click("START DIGGING"); run(1)
local cast = {}
E.sig(game.ReplicatedStorage.C2S, "OnServerEvent"):Connect(function(_, k, i, to) if k == "skill" then table.insert(cast, { i, to }) end end)
local hrp = E.player.Character:FindFirstChild("HumanoidRootPart")
local cam = game.Workspace.CurrentCamera
local plot = game.Workspace.Plots:GetChildren()[1]
for _, p in game.Workspace.Plots:GetChildren() do if p.Name == "Plot" .. Ui.state.slot then plot = p end end
local any = {}
for _, b in plot.Blocks:GetDescendants() do if b:IsA("BasePart") and b:GetAttribute("k") then table.insert(any, b) end end
local mid = V3.zero
for _, b in any do mid += b.CFrame.Position / #any end
hrp.CFrame = E.CF.new(mid.X, 1003, mid.Z)
run(0.3)
local function look() cam.CFrame = E.CF.lookAt(hrp.CFrame.Position + V3.new(0, 14, 0.5), hrp.CFrame.Position - V3.new(0, 3, 0)) end
look()
-- на 1 уровне первый блок с одного удара не ломается (25 из 28), и герой честно упирается в него
E.req(game.ServerScriptService.Server.Data).get(E.player).heroes.Skarn.l = 12
local y0, low = hrp.CFrame.Position.Y, 0
Ui.onSkill(1)
if E.touch then
	run(0.2)
	check("phone: first press only picks the skill", #cast == 0 and Aim.armed() == 1)
	local marks = 0
	for _, p in E.req(C.Fx).folder:GetChildren() do if p.Name == "Part" and p:IsA("BasePart") then marks += 1 end end
	check("phone: the mark is on the ground", marks >= 3, marks)
	Ui.onSkill(2)
	run(0.1)
	check("phone: Glacier Spikes needs no aim, goes at once", #cast == 1 and cast[1][1] == 2)
	run(3)
	Ui.onSkill(1)
	check("phone: picked again", Aim.armed() == 1)
	look()
	E.sig(game:GetService("UserInputService"), "TouchTapInWorld"):Fire(E.env.Vector2.new(600, 300), false)
	run(0.1) -- запрос идёт до сервера 0.05 с
	check("phone: tap casts", #cast == 2 and cast[2][1] == 1 and Aim.armed() == nil)
else
	run(0.1)
	check("mouse: casts at once", #cast == 1)
end
for _ = 1, 45 do
	E.step(1 / 30)
	low = math.min(low, hrp.CFrame.Position.Y - y0)
end
check("the dive goes down", low < -1.5, low)
check("and stops", hrp.AssemblyLinearVelocity.Magnitude < 1, tostring(hrp.AssemblyLinearVelocity))
local to = cast[#cast][2]
check("aimed below", to.Y < hrp.CFrame.Position.Y - 1 or to.Y < y0 - 1, tostring(to))
if E.touch then
	run(5); Ui.onSkill(1); check("phone: waits for the tap", Aim.armed() == 1); run(9); check("phone: forgets the pick after a while", Aim.armed() == nil)
end
for e in E.errors do bad += 1; print("ERR", e) end
print("aim test " .. (bad == 0 and "PASS" or "FAIL"))
if bad > 0 then process.exit(1) end
