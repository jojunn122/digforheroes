-- ПРИЦЕЛ, РЫВКИ И СТОЙКА. Удар приходит в точку под курсором; Skarn, Tazo и Rukko сами едут к цели и не проходят сквозь стены;
-- пока скилл идёт, герой стоит, не бьёт рукой и не начинает другой, потом сразу свободен.
-- lune run tests/dash.luau
local E = require("./env"); E.seed = 5
local game = E.load("DigForHeroes.rbxl")
local V3, CF = E.env.Vector3, E.CF
E.saved = { coins = 0, ores = {}, relics = {}, equipped = "Bozzo", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0, heroes = {} }
local HEROES = { "Bozzo", "Tazo", "Skarn", "Tilda", "Bramble", "Rukko", "Brannok", "Selka", "Hodrek" }
for _, id in HEROES do E.saved.heroes[id] = { l = 1, s = 0, r = {} } end
E.run(game.ServerScriptService.Server.Main); E.join()
for _ = 1, 40 do E.step(0.1) end
local S = game.ReplicatedStorage.Shared
local C = game.StarterPlayer.StarterPlayerScripts.Client
local B, Sh, H, Rig, Config = E.req(S.Balance), E.req(S.SkillShapes), E.req(S.Heroes), E.req(S.Rig), E.req(S.Config)
local Mine = E.req(game.ServerScriptService.Server.Mine)
local Fx, Aim = E.req(C.Fx), E.req(C.Aim)
local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
local C2S = game.ReplicatedStorage.C2S
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local function run(t) for _ = 1, math.ceil(t / 0.05 - 1e-6) do E.step(0.05) end end
local root, hum = E.player.Character.HumanoidRootPart, E.player.Character:FindFirstChildOfClass("Humanoid")

-- 1. ТОЧКА ПОД КУРСОРОМ
local me = V3.new(0, 1003, 0)
local cam = V3.new(0, 1020, 20)
local function ray(to) return { root = me, from = cam, dir = to - cam } end
local function near(a, b, d) return (a - b).Magnitude < (d or 0.05) end
local spot = V3.new(6, 1000, -9)
local o = ray(spot); o.hit = spot
check("mine: exactly the point under the cursor", near(Aim.point(o), spot))
o = ray(V3.new(0, 1000, -60)); o.hit = V3.new(0, 1000, -60); o.reach = 14; o.down = function(q) return V3.new(q.X, 1000, q.Z) end
local far = Aim.point(o)
check(string.format("mine: too far, hits the ground at the edge of the reach (%.1f, %.1f)", far.Y, far.Z), math.abs(far.Y - 1000) < 0.01 and far.Z < -12 and far.Z > -14.1)
o = ray(spot); o.floor = 1000; o.mobs = {}
check("dungeon: the floor under the cursor, no mob needed", near(Aim.point(o), spot, 0.6))
o.mobs = { { pos = V3.new(8, 1000, -9), scale = 1 }, { pos = V3.new(-20, 1000, 0), scale = 1 } }
check("dungeon: a mob right by the cursor pulls the aim", near(Aim.point(o), o.mobs[1].pos))
o.mobs = { { pos = V3.new(-10, 1000, 4), scale = 1 } }
check("dungeon: the nearest mob does not steal the aim when the cursor is elsewhere", near(Aim.point(o), spot, 0.6))
o = { root = me, from = cam, dir = V3.new(0, 0.2, -1), reach = 20, floor = 1000, mobs = {} }
check("looking up: strikes forward", Aim.point(o).Z < -15 and math.abs(Aim.point(o).Y - 1000) < 0.01)

-- 2. СЕРВЕР: удар приходит в эту точку, герой стоит ровно до конца скилла
local cast
E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, shapes, _, kind, delay)
	if k == "fx" then cast = { shapes = shapes, kind = kind, delay = delay, at = E.now } end
end)
local hits = 0
local damage0 = Mine.damage
Mine.damage = function(self, c, d, out) hits += 1; return damage0(self, c, 0, out) end
local home = root.CFrame.Position
local target = home + V3.new(5, -3, -8)
-- 2а. СЧЁТ ДО ТРЁХ (Tazo, Q): три нажатия подряд без перезарядки, у каждого свой удар, четвёртое ждёт. Опоздал: счёт заново
do
	local i, sk = 1, H.ById.Tazo.skills[1]
	local function press()
		cast = nil
		root.CFrame = CF.new(home)
		C2S:FireServer("skill", i, target); E.step(0.05)
		if not cast then E.step(0.05) end
		return cast and cast.shapes[1].cut or 0
	end
	do
		p.equipped = "Tazo"; run(8)
		local seen = {}
		for n = 1, 4 do seen[n] = press(); run(Sh.busy(sk.kind, cast and cast.shapes or { { t = 0.3, cut = 3 } }) - 0.05) end
		check("Tazo 1 trio: three presses in a row are ONE TWO THREE, the fourth waits (" .. table.concat(seen, " ") .. ")", table.concat(seen, " ") == "1 2 3 0")
		run(8)
		local a = press(); run(sk.gap + 0.6); local b = press(); run(sk.cd); local c = press()
		check(string.format("Tazo 1 trio: too late is no second hit, then the count starts over (%d %d %d)", a, b, c), a == 1 and b == 0 and c == 1)
		local sum = 0; for _, m in sk.cuts do sum += m end
		check("Tazo 1 trio: three cuts share one damage", math.abs(sum - 1) < 1e-6)
		run(8)
	end
end

for _, id in HEROES do
	p.equipped = id; run(0.3)
	for i, sk in H.ById[id].skills do
		if sk.kind == "moonfall" or sk.kind == "tsunami" or sk.kind == "forge" then continue end -- катсцены: tide, quake и magma
		run(1)
		root.CFrame = CF.new(home); cast = nil
		C2S:FireServer("skill", i, target); run(0.05)
		if not cast then E.step(0.05) end
		if not cast then check(id .. " " .. i .. ": cast", false); continue end
		local gap = 1e9
		for _, s in cast.shapes do
			local a, b = s.a, s.b or s.a
			local ab = b - a
			local t = ab.Magnitude > 0.01 and math.clamp((target - a):Dot(ab) / ab:Dot(ab), 0, 1) or 0
			local v = target - (a + ab * t)
			gap = math.min(gap, s.box and math.max(math.abs(v.X), math.abs(v.Z)) - s.box or v.Magnitude - s.r)
		end
		-- по кругу около себя достают туда, куда хватает радиуса
		check(string.format("%s %d %s: strikes the aimed point (%.1f inside)", id, i, sk.kind, -gap), gap <= 0 or Sh.Around[sk.kind])
		local busy = Sh.busy(sk.kind, cast.shapes)
		if Sh.Walks[sk.kind] then
			check(string.format("%s %d %s: moves by design", id, i, sk.kind), hum.WalkSpeed > 0)
			run(10)
			continue
		end
		local stood = hum.WalkSpeed == 0
		-- посреди скилла: другой скилл и удар рукой не проходят
		local first = cast
		run(busy * 0.5); stood = stood and hum.WalkSpeed == 0
		local n0 = hits
		C2S:FireServer("skill", i == 1 and 2 or 1, target); C2S:FireServer("hit", 0); E.step(0.05)
		local quiet = cast == first
		run(busy * 0.5 - 0.25); stood = stood and hum.WalkSpeed == 0
		run(0.45)
		check(string.format("%s %d %s: stands %.2f s, nothing else starts, then walks", id, i, sk.kind, busy), stood and quiet and hum.WalkSpeed == B.WalkSpeed)
		run(5)
	end
end

-- 3. ПОЗА: пока герой стоит, она не прервана раньше времени
for _, id in HEROES do
	local hero = H.ById[id]
	for i, sk in hero.skills do
		if not Sh.Anim[sk.kind] or sk.kind == "moonfall" or sk.kind == "tsunami" or sk.kind == "forge" or Sh.Walks[sk.kind] then continue end
		local rig = Rig.new(hero.look, H.Elements[hero.element], 1)
		local feet = CF.new(0, 1000, 0)
		for _ = 1, 5 do rig:step(1 / 60, feet, 0) end
		local shapes = Sh.make(sk.kind, sk.radius, V3.new(0, 1003, 0), V3.new(0, 1000, -12), E.env.Random.new(1), sk.len, sk, {})
		Fx.blade(rig, sk.kind, shapes, Sh.delay(sk.kind), id, "w" .. i, false)
		local d = rig.dancing and rig.dancing.keys
		local busy = Sh.busy(sk.kind, shapes)
		if d and d.free then
			check(string.format("%s %d: pose is over (%.2f) when the hero may walk (%.2f)", id, i, d.free, busy), busy >= d.free - 0.06)
		end
		rig:destroy()
	end
end

-- 4. РЫВОК: герой доехал куда надо, а сквозь стену не прошёл
E.floorY = 990
local wall
E.floorAt = function(q) return wall and q.Z < wall and 2000 or 990 end
local Dash = E.req(C.Dash)(function() return {} end)
local body = E.env.Instance.new("Part")
local man = E.env.Instance.new("Humanoid")
for _, v in { { "Tazo", 2, 14 }, { "Skarn", 1, 12 }, { "Rukko", 1, 14 }, { "Rukko", 2, 14 } } do
	local sk = H.ById[v[1]].skills[v[2]]
	for _, stop in { false, true } do
		wall = stop and -6 or nil
		body.CFrame = CF.new(0, 1003, 0)
		local shapes = Sh.make(sk.kind, sk.radius, V3.new(0, 1003, 0), V3.new(0, 1000, -16), E.env.Random.new(1), sk.len, sk, {})
		man.WalkSpeed = 22
		Dash.hold(Sh.busy(sk.kind, shapes), body, V3.new(0, 1000, -16)); Dash.start(sk.kind, shapes)
		local froze, high = true, 0
		local t = 0
		while t < Sh.busy(sk.kind, shapes) - 0.02 do E.step(1 / 60); t += 1 / 60; Dash.step(body, man, 1 / 60); froze = froze and man.WalkSpeed == 0; high = math.max(high, body.CFrame.Position.Y - 1003) end
		local z = -body.CFrame.Position.Z
		for _ = 1, 5 do E.step(1 / 60); Dash.step(body, man, 1 / 60) end
		if stop then
			check(string.format("%s %d %s: stops at the wall (%.1f of 6)", v[1], v[2], sk.kind, z), z <= 6 and z >= 1.5)
		else
			check(string.format("%s %d %s: lunges %.1f studs, %.1f up, stands, then is free", v[1], v[2], sk.kind, z, high), z >= v[3] and froze and man.WalkSpeed == B.WalkSpeed and (sk.kind ~= "bonfire" or high > 3))
		end
	end
end
-- 5. КЛИЕНТ ЦЕЛИКОМ: навёл курсор на блок, нажал Q, сервер ударил туда же, а герой на месте встал и потом поехал
E.floorAt, E.floorY, wall = nil, nil, nil
p.equipped = "Bozzo"; run(6)
root.CFrame = CF.new(home)
E.task.spawn(function() E.run(C.Main) end)
run(2)
local view = game.Workspace.CurrentCamera
local function press(at)
	E.camFixed = true
	view.CFrame = CF.lookAt(root.CFrame.Position + V3.new(0, 16, 2), root.CFrame.Position)
	E.cursor = at; cast = nil
	E.sig(game:GetService("UserInputService"), "InputBegan"):Fire({ UserInputType = E.env.Enum.UserInputType.Keyboard, KeyCode = E.env.Enum.KeyCode.Q }, false)
	run(0.15)
end
local top = Config.SurfaceY
-- своя делянка: острова стоят кольцом, нужный не обязательно первый
local plot, dist
for _, q in game.Workspace.Plots:GetChildren() do
	local d = (q:GetAttribute("Origin") - home).Magnitude
	if not plot or d < dist then plot, dist = q, d end
end
-- встаём на середину делянки: у края курсор уходит мимо блоков, на землю острова
home = plot:GetAttribute("Origin") + V3.new(0, 4, 0)
root.CFrame = CF.new(home); run(0.5)
-- не дальше 8: луч в имитации видит только блоки рядом с камерой
for _, v in { V3.new(8, 0, -8), V3.new(-7, 0, -8), V3.new(1, 0, -8) } do
	local at = V3.new(home.X + v.X, top, home.Z + v.Z)
	press(at)
	-- что видно под курсором: первый блок по лучу из камеры
	local rp = E.env.RaycastParams.new()
	rp.FilterType, rp.FilterDescendantsInstances = E.env.Enum.RaycastFilterType.Include, { plot.Blocks }
	local seen = game.Workspace:Raycast(view.CFrame.Position, (at - view.CFrame.Position).Unit * 400, rp)
	at = seen and seen.Position or at
	local s = cast and cast.shapes[1]
	local ab = s and (s.b - s.a)
	local off = s and ((at - s.a) - ab.Unit * (at - s.a):Dot(ab.Unit)).Magnitude or 99
	local face = root.CFrame.LookVector
	check(string.format("client: Q goes through the cursor point (%.2f away), hero faces it and stands", off), off < 0.4 and hum.WalkSpeed == 0 and V3.new(face.X, 0, face.Z).Unit:Dot(V3.new(v.X, 0, v.Z).Unit) > 0.98)
	run(4.5)
	check("client: free again", hum.WalkSpeed == B.WalkSpeed)
end
-- 6. КЛИЕНТ, СЧЁТ ДО ТРЁХ: Q часто, раньше, чем закончился прошлый удар. Раннее нажатие не пропадает, четвёртое ждёт перезарядку
C2S:FireServer("equip", "Tazo"); run(6)
root.CFrame = CF.new(home)
local cuts = {}
E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, shapes, _, kind) if k == "fx" and kind == "trio" then table.insert(cuts, shapes[1].cut) end end)
for _ = 1, 7 do press(V3.new(home.X + 1, top, home.Z - 8)); run(0.15) end
check("client: Q Q Q is ONE TWO THREE, early presses are kept, no fourth (" .. table.concat(cuts, " ") .. ")", table.concat(cuts, " ") == "1 2 3")
for e in E.errors do print("ERR", e) end
print(bad == 0 and "DASH OK" or "FAIL " .. bad)
