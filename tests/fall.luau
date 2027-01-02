-- НИЧЕГО НЕ ВИСИТ В ВОЗДУХЕ: вход в данж падает на дно ямы (Mine:fall), порода без опоры осыпается (Mine:lumps), вид у клиента (Gates, Crumble).
-- lune run tests/fall.luau      TOUCH=1: телефон, NOMESH=1: святилище из простых деталей
local process = require("@lune/process")
local E = require("./env"); E.seed = 7; E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
if process.env.NOMESH then local K = E.req(game.ReplicatedStorage.Shared.MeshKit); K.load = function(n) K.failed[n] = true end end
E.run(game.ServerScriptService.Server.Main); E.join()
for _ = 1, 10 do E.step(0.1) end
local Srv, S, ws = game.ServerScriptService.Server, game.ReplicatedStorage.Shared, game.Workspace
local Mine, H, Config = E.req(Srv.Mine), E.req(S.Heroes), E.req(S.Config)
local V3 = E.env.Vector3
local N, bad = Config.Grid, 0
local function check(name, ok, ...) if not ok then bad += 1; print("BAD", name, ...) end end
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
E.req(S.Props).shrine()

local m = Mine.new(E.player, 8, { gateInfo = function() return 5, false end })
local function fresh()
	m:setWorld(1)
	m.gateYs = {}
	for y = -6, Config.Layers + 10, 4 do table.insert(m.gateYs, y) end -- своих данжей не будет
end
local function gate(x, y, z)
	local k = Mine.key(x, y, z)
	m.cells[k] = { x = x, y = y, z = z, k = k, hp = 1, max = 1, kind = "gate", hero = table.clone(H.List[1]) }
	return m.cells[k]
end
local function dig(x0, x1, y0, y1, z0, z1)
	for y = y0, y1 do for x = x0, x1 do for z = z0, z1 do
		local c = m:get(x, y, z); if c and c.kind ~= "gate" then m:remove(c) end
	end end end
end
local feet, lost = {}, 0
local at
local function run(t)
	for _ = 1, math.ceil(t / 0.05) do E.step(0.05); lost += #m:settle(feet); Fx.step(0.05); Fx.Gates.step(0.05, at) end
end

-- 1. вход висел над ямой: падает на дно, деталь та же, сила данжа прежняя
fresh(); at = m:pos(4, 8, 4)
local g = gate(4, 5, 4)
dig(3, 5, 0, 4, 3, 5); run(0.6)
check("a gate on the ground stays", g.y == 5 and g.part ~= nil)
local part, shown = g.part, ws.Gates
check("one shrine", #shown:GetChildren() == 1)
dig(3, 5, 5, 11, 3, 5)
run(0.2); check("it hangs for a moment", g.y == 5)
run(0.4); check("it fell to the bottom", g.y == 11 and g.deep == 5 and g.part == part, g.y)
check("the old cell is free, the new one is taken", m.cells[Mine.key(4, 5, 4)] == false and m.cells[Mine.key(4, 11, 4)] == g and m:byKey(g.k) == g)
check("attributes follow", part:GetAttribute("k") == g.k and part:GetAttribute("deep") == 5)
run(2)
local low = math.huge
for _, p in shown:GetDescendants() do if p:IsA("BasePart") then low = math.min(low, p.CFrame.Position.Y) end end
check("the shrine came down with it", #shown:GetChildren() == 1 and math.abs(low - part.CFrame.Position.Y) < 8, low, part.CFrame.Position.Y)
-- 2. под входом стоит игрок: ждёт, пока он отойдёт
dig(4, 4, 12, 15, 4, 4)
feet = { m:pos(4, 15, 4) }; run(1.5)
check("never falls on a head", g.y == 11, g.y)
feet = { m:pos(3, 11, 3) }; run(0.6)
check("falls when he steps aside", g.y == 15, g.y)
-- 3. два входа в одном столбике ложатся друг на друга
fresh(); feet = {}
local a, b = gate(4, 4, 4), gate(4, 9, 4)
dig(3, 5, 0, 20, 3, 5); run(2)
check("two gates stack", a.y == 19 and b.y == 20, a.y, b.y)
-- 4. победил данж после падения: вход исчезает
m:remove(b); run(2); check("the other one drops again", a.y == 20)
m:remove(a); run(0.5); check("nothing is left", #shown:GetChildren() == 0 and next(m.gates) == nil)
-- 5. остров породы осыпается и отдаётся в награду, стена и земля стоят
fresh(); lost = 0
dig(1, 7, 0, 6, 1, 7); m.cut = {}
fresh()
for y = 0, 6 do for x = 1, 7 do for z = 1, 7 do
	if not (y == 3 and x >= 4 and x <= 5 and z == 4) then local c = m:get(x, y, z); if c then m:remove(c) end end
end end end
run(1); check("a loose lump of two blocks crumbles", lost == 2 and m.cells[Mine.key(4, 3, 4)] == false, lost)
-- руда не осыпается даром, а падает целой на дно
fresh(); lost = 0
local ok = Mine.key(4, 2, 4)
m.cells[ok] = { x = 4, y = 2, z = 4, k = ok, hp = 9, max = 9, kind = "ore", ore = E.req(S.Worlds).List[1].ores[1] }
local ore = m.cells[ok]
for y = 0, 6 do for x = 3, 5 do for z = 3, 5 do local c = m:get(x, y, z); if c ~= ore and c then m:remove(c) end end end end
run(1.5); check("a loose ore falls whole", lost == 0 and ore.y == 6 and m:byKey(ore.k) == ore and m.cells[ok] == false and next(m.gates) == nil, lost, ore.y)
lost = 0
local pillar = m:get(4, 7, 4)
dig(3, 5, 7, 7, 3, 3); run(1); check("ground does not crumble", lost == 0 and m.cells[pillar.k] == pillar, lost)
-- навес, который держится за стену, стоит
fresh(); lost = 0
dig(0, 8, 0, 1, 0, 8)
for x = 0, 6 do for z = 0, 8 do local c = m:get(x, 3, z); if c then m:remove(c) end end end
run(1); check("an overhang on the wall holds", lost == 0, lost)
-- 6. вид: волна, глыбы, уборка
local Cr, list = Fx.Crumble, {}
for x = 0, 8 do for z = 0, 8 do table.insert(list, { m:pos(x, 5, z), E.env.Color3.new(0.5, 0.4, 0.3) }) end end
ws.CurrentCamera.CFrame = E.CF.new(m:pos(4, 0, 4))
Cr.burst(list, m:pos(4, 4, 4), 500, function() return E.env.Enum.Material.Slate end)
local peak = 0
for _ = 1, 80 do E.step(0.05); Fx.step(0.05); local x, y = Cr.count(); peak = math.max(peak, x + y) end
local gh, lu = Cr.count()
check("crumble cleans up", gh == 0 and lu == 0, gh, lu); check("crumble stays in the budget", peak > 20 and peak <= (E.touch and 160 or 330), peak)
local hit = m:get(7, 3, 4); hit.part:SetAttribute("h", 0.5)
Cr.watch(hit.part); for _ = 1, 4 do Fx.step(0.05) end
local _, _, n = Cr.count(); check("cracks on a hurt block", n == 1)
m:remove(hit); for _ = 1, 4 do Fx.step(0.05) end
_, _, n = Cr.count(); check("cracks go with it", n == 0)
m:destroy()
for e in E.errors do bad += 1; print("ERR", e) end
print("fall test " .. (bad == 0 and "PASS" or "FAIL " .. bad), "peak", peak)
if bad > 0 then process.exit(1) end
