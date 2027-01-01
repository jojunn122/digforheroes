-- ПРОВЕРКА Azure Slash без Studio: lune run azure/tools/test.luau. Двенадцать сценариев владельца, обман сервера и «взрыв один».
-- Работают настоящие сервер и клиент места, луч, прыжок и мышь даёт sim.luau. Физику Roblox, звук и вид это не проверяет.
local process, roblox = require("@lune/process"), require("@lune/roblox")
local E = require("../../tests/env")
local V3 = roblox.Vector3
local game = E.load("azure/AzureSlash_Development.rbxl")
E.env.vector = vector
pcall(roblox.implementProperty, "BasePart", "LocalTransparencyModifier", function() return 0 end, function() end)
local Sim = require("./sim")(E, game)
E.join()
Sim.manual = true
Sim.join()
local ws, rs = game:GetService("Workspace"), game:GetService("ReplicatedStorage")
E.task.spawn(function() E.run(game:GetService("ServerScriptService").AzureServer) end)
E.task.spawn(function() E.run(game:GetService("StarterPlayer").StarterPlayerScripts.Main) end)
local n = 0
while not (ws:FindFirstChild("AzureFx") and ws.AzureFx:GetAttribute("Ready")) do
	E.step(1 / 60); n += 1
	if n > 6000 or next(E.errors) then for m in E.errors do print("ERR", m) end error("not ready") end
end
local A = rs.Azure
local Controller, Server, Config = E.req(A.AzureSlashController), E.req(A.AzureSlashServer), E.req(A.AzureSlashConfig)
local Projectile, Explosion, Destruction = E.req(A.AzureSlashProjectile), E.req(A.AzureSlashExplosion), E.req(A.AzureSlashDestruction)
local me, bad = Sim.me, 0
local booms, fires = {}, {}
E.sig(rs.AzureSlash, "OnClientEvent"):Connect(function(op, a, b, c, d, e, g)
	if op == "boom" then booms[a] = booms[a] or {}; table.insert(booms[a], { at = b, normal = c, kind = d, t = E.now }) end
	if op == "fire" then fires[b] = { player = a, origin = c, dir = d, t0 = g } end
end)
local function ok(good, text) if not good then bad += 1 end print((good and "  ok   " or "  BAD  ") .. text) end
local function close(a, c, e) return (a - c).Magnitude <= e end

-- один удар от начала до взрыва. o: at, yaw, aim(p), jump, fall (высота), fps, after(p, t): что игрок делает после выпуска
local function shot(name, o)
	print(name)
	local dt = 1 / (o.fps or 60)
	while E.now < (Sim.ready or 0) do E.step(dt) end
	Sim.ready = E.now + Config.Cooldown + 0.4
	for _, d in ws.Dummies:GetChildren() do d:SetAttribute("Health", 1000); d:SetAttribute("Hits", 0) end
	me.root.CFrame = E.CF.new(o.at) * E.CF.Angles(0, o.yaw or 0, 0)
	me.yaw, me.go, me.air, me.fall = o.yaw or 0, V3.zero, false, 0
	local t, cast, seen, had = 0, false, {}, #Controller.log
	local out = { path = {}, marks = 0, free = nil, land = nil }
	local aim = o.aim
	while t < (o.long or 3.2) do
		if o.jump and t == 0 then Sim.jump(me, o.jump) end
		Sim.physics(dt)
		local q = me.root.CFrame.Position
		local sky = o.cam and o.cam(q) or q + me.root.CFrame:VectorToWorldSpace(V3.new(3, 5.5, 15))
		local to = aim(q)
		Sim.look(sky, o.face and o.face(q) or (to - sky).Magnitude > 1 and to or q)
		E.mouse = Sim.point(to)
		if not cast and t >= (o.wait or 0) then cast = true; out.start = E.now; out.y0 = q.Y; out.air = me.air; Sim.click() end
		E.step(dt)
		t += dt
		local f = Controller.figures[E.player]
		if f.cast and f.cast.released and not out.released then out.released, out.dir = E.now, f.cast.dir end
		if not out.free and out.released and me.human.WalkSpeed == 16 then out.free = E.now - out.start end
		for id, p in Controller.flying do
			if p.owner == E.player and not p.HasExploded then
				local at = Projectile.at(p, E.now + 1000)
				if seen[id] then out.still = math.max(out.still or 0, (seen[id] - at).Magnitude < 1e-3 and dt or 0) end
				seen[id], out.id, out.marks, out.p = at, id, #p.marks, p
				local b = p.basis
				ok_basis = b.RightVector.Magnitude > 0.99 and math.abs(b.UpVector:Dot(b.LookVector)) < 1e-3
			end
		end
		if out.released and o.after then o.after(me, E.now - out.released) end
		if out.released and o.aimafter then aim = o.aimafter end
		if out.released and me.air == false and not out.land then out.land = E.now end
	end
	me.go = V3.zero
	local id = out.id
	if not id then
		for k in fires do if k:sub(1, #tostring(E.player.UserId)) == tostring(E.player.UserId) and not Sim["was" .. k] then id = k end end
	end
	for k in fires do Sim["was" .. k] = true end
	out.id = id
	out.server = id and booms[id] or {}
	out.mine = {}
	for i = had + 1, #Controller.log do if Controller.log[i].id == id then table.insert(out.mine, Controller.log[i]) end end
	ok(out.released ~= nil and math.abs(out.released - out.start - Config.Release) < dt + 0.06, string.format("выпуск на %.3f с после нажатия", (out.released or 0) - out.start))
	ok(#out.server == 1 and #out.mine == 1, string.format("взрыв один: сервер %d, экран %d", #out.server, #out.mine))
	if out.server[1] and out.mine[1] then ok(close(out.server[1].at, out.mine[1].at, out.server[1].kind == "enemy" and 260 or 0.6), "сервер и экран взорвали в одном месте") end
	ok((out.still or 0) == 0, "в полёте не стоял ни кадра")
	local f = Controller.figures[E.player]
	ok(f.cast == nil and me.human.WalkSpeed == 16 and not me.root.Anchored, string.format("управление вернулось (бег свободен с %.2f с)", out.free or -1))
	local x = ws.CurrentCamera.CFrame.Position
	ok(x.X == x.X and math.abs(ws.CurrentCamera.FieldOfView - 70) < 3, "камера в порядке")
	return out, out.server[1] or { at = V3.zero, kind = "нет" }
end
local far = function(x, y, z) return function() return V3.new(x, y, z) end end
local level = function(q) return V3.new(q.X, q.Y, q.Z - 380) end

local s, b = shot("TEST 01. С земли вдаль", { at = V3.new(-25, 3, 30), aim = level })
ok(b.kind == "range" and close(b.at, V3.new(-25, 3, 30 - 244), 1.5), "долетел прямо, место " .. tostring(b.at))
s, b = shot("TEST 02. Выпустил и побежал", { at = V3.new(-25, 3, 30), aim = level, after = function(p, t) p.go = V3.new(16, 0, 0) end, aimafter = level })
ok(b.kind == "range" and close(b.at, V3.new(-25, 3, -214), 1.5), "разрез летел прежней дорогой"); ok(me.root.CFrame.Position.X > 0, "игрок тем временем убежал на " .. math.round(me.root.CFrame.Position.X + 25) .. " стадов")
s, b = shot("TEST 03. Выпустил и повернулся на 180", { at = V3.new(-25, 3, 30), aim = level, after = function(p) p.yaw = math.pi end, aimafter = function(q) return q + V3.new(0, 20, 300) end })
ok(b.kind == "range" and close(b.at, V3.new(-25, 3, -214), 1.5), "направление застыло в миг выпуска")
s, b = shot("TEST 04. В прыжке под 45 вниз", { at = V3.new(-25, 3, 30), jump = 88, wait = 0.08, aim = function(q) return V3.new(q.X, 0, q.Z - q.Y) end })
ok(s.air, "нажал в воздухе"); ok(b.kind == "surface" and b.normal and b.normal.Y > 0.99, "взорвался о землю"); ok(s.dir and math.abs(math.deg(math.asin(s.dir.Y)) + 45) < 3, string.format("угол %.0f", math.deg(math.asin(s.dir.Y))))
s, b = shot("TEST 05. В прыжке вертикально вниз", { at = V3.new(-25, 3, 30), jump = 88, wait = 0.08, aim = function(q) return V3.new(q.X, 0, q.Z) end })
ok(s.dir and s.dir.Y < -0.995, string.format("направление вниз: %.4f", s.dir.Y)); ok(ok_basis, "оси разреза ровные, без переворота"); ok(b.kind == "surface" and math.abs(b.at.X + 25) < 2 and math.abs(b.at.Z - 30) < 2 and b.at.Y < 0.5, "взрыв прямо под игроком")
ok(s.land ~= nil, "игрок сам долетел до земли")
do -- тот же прыжок без удара: траектория должна совпасть
	local function arc(hit) me.root.CFrame = E.CF.new(V3.new(-25, 3, 30)); Sim.jump(me, 88); local h = {}; for i = 1, 50 do Sim.physics(1 / 60); if i == 3 and hit then E.mouse = Sim.point(V3.new(-25, 0, 30)); Sim.click() end E.step(1 / 60); h[i] = me.root.CFrame.Position.Y end return h end
	while E.now < Sim.ready do E.step(1 / 60) end
	local a = arc(false); while me.air do Sim.physics(1 / 60) end
	local c = arc(true); Sim.ready = E.now + 4; local d = 0
	for i in a do d = math.max(d, math.abs(a[i] - c[i])) end
	ok(d < 1e-3, string.format("прыжок с ударом и без него одинаков, разница %.4f", d))
	while me.air do Sim.physics(1 / 60) end
	for _ = 1, 200 do E.step(1 / 60) end
end
s, b = shot("TEST 06. В падении в воздушного врага", { at = V3.new(40, 66, -10), wait = 0.05, aim = far(40, 34, -60) })
ok(s.air and b.kind == "enemy" and not b.normal, "попал в цель в воздухе, место " .. tostring(b.at)); ok(ws.Dummies.Air4:GetAttribute("Hits") == 1, "цель получила урон один раз: " .. 1000 - ws.Dummies.Air4:GetAttribute("Health"))
s, b = shot("TEST 07. В небо, строго вверх", { at = V3.new(-25, 3, 30), cam = function(q) return q + V3.new(0, -2.5, 0.4) end, aim = function(q) return q + V3.new(0, 300, 0) end })
ok(s.dir and s.dir.Y > 0.99 and ok_basis, string.format("направление вверх: %.4f", s.dir.Y)); ok(b.kind == "range" and b.at.Y > 240 and not b.normal, "взорвался в небе на высоте " .. math.round(b.at.Y))
s, b = shot("TEST 08. В стену", { at = V3.new(-70, 3, 30), aim = far(-70, 12, -28) })
ok(b.kind == "surface" and b.normal and b.normal.Z > 0.99 and math.abs(b.at.Z + 28) < 1.1, "взрыв на стене, нормаль к игроку")
s, b = shot("TEST 09. Предельная дальность", { at = V3.new(-25, 3, 30), aim = far(-25, 90, -300) })
ok(b.kind == "range" and s.p and math.abs((b.at - s.p.origin).Magnitude - 244) < 0.05, string.format("пролетел %.2f стадов от места выпуска", s.p and (b.at - s.p.origin).Magnitude - 4 or 0)); ok(s.server[1] and math.abs(s.server[1].t - s.released - 240 / 165) < 0.12, string.format("летел %.2f с", s.server[1] and s.server[1].t - s.released or 0))

print("TEST 10. Несколько игроков сразу")
do
	local P, people = game:GetService("Players"), {}
	for _, d in ws.Dummies:GetChildren() do d:SetAttribute("Health", 1000); d:SetAttribute("Hits", 0) end
	for i = 1, 4 do
		local p = E.env.Instance.new("Player"); p.Name = "P" .. i
		p.Parent = P
		people[i] = { UserId = 900 + i, Name = "P" .. i, Character = Sim.person(p, V3.new(-30 + 12 * i, 3, 20), 0).root.Parent, real = p }
	end
	local ids = {}
	for i, p in people do Server.start(p, 1) end
	for _ = 1, 34 do E.step(1 / 60) end
	local count = 0
	for i, p in people do
		local q = Server.release(p, 1, p.Character.HumanoidRootPart.CFrame.Position, (V3.new(0, 3, -90) - p.Character.HumanoidRootPart.CFrame.Position).Unit, E.now + 1000)
		if q then ids[q.id] = true; count += 1 end
	end
	ok(count == 4, "сервер запустил четыре разреза")
	for _ = 1, 150 do E.step(1 / 60) end
	local once = true
	for id in ids do once = once and booms[id] ~= nil and #booms[id] == 1 end
	ok(once, "у каждого свой номер и ровно один взрыв"); ok(ws.Dummies.Dummy2:GetAttribute("Hits") == 4, "цель получила урон по разу от каждого: " .. tostring(ws.Dummies.Dummy2:GetAttribute("Hits")))
	for _, p in people do p.Character:Destroy(); Sim.people[p.Name] = nil; p.real.Parent = nil end
end

s, b = shot("TEST 11. Вдоль самой земли", { at = V3.new(-25, 3, 30), aim = level })
ok(b.kind == "range" and s.marks > 40, "за пол не зацепился, дорожка из " .. s.marks .. " следов")
s, b = shot("TEST 12. Низкий FPS (8), тонкая стена 0.3 стада", { at = V3.new(75, 3, 60), aim = far(75, 10, -19), fps = 8 })
ok(b.kind == "surface" and math.abs(b.at.Z + 19.85) < 1.1, "сквозь тонкую стену не прошёл, место " .. tostring(b.at))
s, b = shot("TEST 12б. Низкий FPS (8), вдаль", { at = V3.new(-25, 3, 30), aim = level, fps = 8 })
ok(b.kind == "range" and close(b.at, V3.new(-25, 3, -214), 1.5), "место то же, что при 60 FPS")

print("СЕРВЕР НЕ ВЕРИТ")
do
	for _ = 1, 240 do E.step(1 / 60) end
	local p, q = E.player, me.root.CFrame.Position
	local base = 2e8
	local function live() local k = 0 for _ in Server.flying do k += 1 end return k end
	Server.release(p, base, q, V3.new(0, 0, -1), E.now + 1000); ok(live() == 0, "выпуск без начала")
	Server.start(p, base); Server.release(p, base, q, V3.new(0, 0, -1), E.now + 1000); ok(live() == 0, "выпуск раньше времени")
	for _ = 1, 34 do E.step(1 / 60) end
	Server.release(p, base, q, V3.new(0 / 0, 0, 0), E.now + 1000); ok(live() == 0, "направление не число")
	Server.start(p, base + 1); ok(not Server.casts[p], "вторая просьба до конца перезарядки")
	for _ = 1, 200 do E.step(1 / 60) end
	Server.start(p, base + 2); for _ = 1, 34 do E.step(1 / 60) end
	local r = Server.release(p, base + 2, q + V3.new(500, 0, 0), V3.new(0, 5, 0), 5)
	ok(r and close(r.origin, q, 0.01) and math.abs(r.dir.Magnitude - 1) < 1e-4 and E.now + 1000 - r.t0 <= Config.LagAllowance + 1e-3, "чужое место и время заменены своими")
	ok(Server.release(p, base + 2, q, V3.new(0, 0, -1), E.now + 1000) == nil, "второй выпуск того же удара")
	for _ = 1, 150 do E.step(1 / 60) end
	ok(#(booms[p.UserId .. ":" .. base + 2] or {}) == 1, "и взрыв один")
end
print("ОДИН ПИК")
local peaks, was, up = 0, 0, false
for i = 0, 3600 do local v = Explosion.light(i / 1000); if v < was and up then peaks += 1 end if v ~= was then up = v > was end was = v end
ok(peaks == 1, "у яркости взрыва один пик: " .. peaks)
local errors = 0
for m in E.errors do errors += 1; print("ERR", m) end
ok(errors == 0, "ошибок в коде нет")
print(bad == 0 and "ALL OK" or bad .. " FAILED")
process.exit(bad == 0 and 0 or 1)
