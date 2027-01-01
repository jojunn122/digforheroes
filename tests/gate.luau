-- СЕТКИ КАК В STUDIO: места всего на 8 сразу, и каждая строится не мгновенно. Всё должно собраться, что бы ни делал игрок. lune run tests/gate.luau
-- NOFIXED=1: копии постоянного размера не выходят (живых лент нет, остальное всё равно на месте).
local process = require("@lune/process")
local E = require("./env")
E.skipRigs, E.meshSlow = true, true
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local all = {}
for _, h in E.req(S.Heroes).List do all[h.id] = { l = 31, s = 0, r = {} } end
E.saved = { coins = 1e6, ores = {}, relics = {}, equipped = "Tolm", rolled = true, world = 2, unlocked = 2, best = { 600, 100, 0, 0, 0 }, cleared = 9, blocks = 0, heroes = all }
E.run(Srv.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
local function run(t) for _ = 1, math.ceil(t / 0.05) do E.step(0.05) end end
local Kit, Props, H = E.req(S.MeshKit), E.req(S.Props), E.req(S.Heroes)
local C2S = game.ReplicatedStorage.C2S
local need = {}
for _, m in S:GetChildren() do if m.Name:match("^Fx%w+Mesh$") then table.insert(need, (m.Name:gsub("Mesh$", ""))) end end
local function missing() local out = {}; for _, n in need do if not Kit.kits[n] then table.insert(out, n) end end; return out end
local own = { Tolm = "FxDuskCut", Neva = "FxRimeIce" }
local t0 = E.now
local first
while E.now - t0 < 240 do
	run(1)
	if not first and Kit.kits.TolmMesh and Kit.kits.FxDuskCut and Kit.kits.FxDuskMight and Kit.kits.FxRiftDusk then first = E.now - t0 end
	if #missing() == 0 and Props.ready and Props.models.cryptshop1 then break end
end
print(string.format("   Tolm is complete after %s s, everything after %.0f s", first and string.format("%.0f", first) or "?", E.now - t0))
local lost = missing()
check("all " .. #need .. " effect kits are built" .. (#lost > 0 and ", lost: " .. table.concat(lost, " ") or ""), #lost == 0)
local why = {}
for n, w in Kit.failed do table.insert(why, n .. ": " .. tostring(w)) end
check("nothing failed " .. table.concat(why, "; "), #why == 0)
check("the scary tavern of world 2 is here", Props.models.crypthall1 ~= nil and Props.models.cryptnav1 ~= nil and Props.models.fane1 ~= nil)
for _, id in { "Neva", "Selka", "Hodrek", "Korrag", "Tolm", "Neva" } do
	C2S:FireServer("equip", id); run(12)
	if id == "Neva" then check("Neva has her real ice", Kit.kits.FxRimeIce ~= nil) end
	check(string.format("%s: body is built, room %.1f of %d, highest %.1f", id, E.meshUsed, E.meshRoom, E.meshPeak), Kit.kits[H.ById[id].look.mesh] ~= nil and E.meshUsed <= E.meshRoom)
end
local folder = game.Workspace.Fx:FindFirstChild("Azure")
if E.req(S:FindFirstChild("MeshGate") or S.MeshKit).fixed ~= nil then
	check("Azure Slash has its live ribbons: " .. tostring(folder ~= nil and #folder:GetChildren()), process.env.NOFIXED ~= nil or folder ~= nil)
end
check("no mesh was refused in the end, waited " .. E.meshNil, next(Kit.failed) == nil)
for err in E.errors do bad += 1; print("ERR", err) end
print(bad == 0 and "gate test PASS" or "gate test FAIL " .. bad)
process.exit(bad == 0 and 0 or 1)
