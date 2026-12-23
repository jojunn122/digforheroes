-- Модель Hodrek: сетка из HodrekMesh и запасное тело из обычных деталей. lune run tests/mesh.luau
-- Имитация ругается на неверные номера вершин, но не показывает, как сетку нарисует настоящий Roblox.
local process = require("@lune/process")
local E = require("./env")
local game = E.load("DigForHeroes.rbxl")
E.join()
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local bad = 0
local function check(name, ok) print(ok and "ok " or "BAD", name); if not ok then bad += 1 end end

E.noMesh = true -- сначала как в игре, где Mesh API выключен
local Rig, Heroes = E.req(S.Rig), E.req(S.Heroes)
local Kit, Data = E.req(S.MeshKit), E.req(S.HodrekMesh)
local hero = Heroes.ById.Hodrek
local function walk(name, scale, bare, limit)
	local rig = Rig.new(hero.look, Heroes.Elements[hero.element], scale)
	if bare then rig:setBare() end
	local fine, low, wide = true, 1e9, 0
	for i = 1, 240 do
		if i == 60 then rig:dance("maelstrom", 0.6) elseif i == 200 then rig.gust = 1.3 end
		local ok, cfs = pcall(function() return rig:step(1 / 30, CF.new(0, 50, 0), i > 30 and i < 60 and 20 or 0) end)
		if not ok or #cfs ~= #rig.parts then print(cfs); fine = false; break end
		for k, c in cfs do
			local p = c.Position
			if p ~= p or c.LookVector ~= c.LookVector then fine = false end
			rig.parts[k].CFrame = c
			if i < 60 and rig.joints[k]:sub(1, 4) == "foot" then
				local h = rig.parts[k].Size / 2
				low = math.min(low, p.Y - 50 - math.abs(c.RightVector.Y) * h.X - math.abs(c.UpVector.Y) * h.Y - math.abs(c.LookVector.Y) * h.Z)
			end
			wide = math.max(wide, (p - V3.new(0, 50, 0)).Magnitude / scale)
		end
	end
	check(name .. ": every part has a place", fine)
	check(string.format("%s: feet stay on the ground (%.2f)", name, low), low > -0.2 * scale)
	check(string.format("%s: nothing flies away (%.1f)", name, wide), wide < 13)
	check(string.format("%s: %d parts of %d", name, #rig.parts, limit), #rig.parts <= limit)
	check(name .. ": blade, scars, eyes and gem can glow", #rig.steelEdge > 0 and #rig.lit.scar > 0 and #rig.lit.eye > 0 and #rig.lit.gem > 0)
	local coat = rig:coatParts()
	rig:showCoat(false)
	local off = #coat > 0
	for _, p in coat do off = off and p.Transparency == 1 end
	check(name .. ": the coat comes off", off)
	rig:destroy()
end
check("mesh is off: simple parts, reason is known", not Kit.ready and Kit.failed ~= nil and not Rig.meshReady())
walk("simple 1.7", 1.7, false, 320)
walk("simple on skin", 1, true, 320)

-- данные из файла один раз уже прочитаны и выброшены: берём свежие
E.noMesh = false
Data = E.run(S.HodrekMesh)
local tris, from = 0, 0
for _, p in Data.pieces do tris += p.faces; check("piece " .. p.joint .. " " .. p.finish .. ": place in the file", p.from == from); from += 7 * (p.verts + p.faces) end
Kit.load(Data)
check("mesh is ready", Kit.ready and Rig.meshReady() and #Kit.kits == #Data.pieces)
check("temporary meshes are freed, " .. E.meshLive .. " left", E.meshLive == 0)
check(string.format("%d triangles of 11000", tris), tris <= 11000)
for i, k in Kit.kits do
	local m = E.meshes[i]
	if (m.size - k.size).Magnitude > 0.01 or m.mid.Magnitude > 0.01 then check("piece " .. k.joint .. " " .. k.finish .. ": size and middle", false) end
end
walk("mesh 1.7", 1.7, false, 45)
walk("mesh boss", 3.4, false, 45)
walk("mesh on skin", 1, true, 45)

-- в живой игре: герой надет сразу, а сетка собралась позже. Модель должна смениться сама
E.noMesh = true
Kit.ready, Kit.kits = false, nil
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Hodrek", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0, costume = { Hodrek = true },
	heroes = { Hodrek = { l = 40, s = 0, r = {} } },
}
E.run(game.ServerScriptService.Server.Main)
E.sig(game:GetService("Players"), "PlayerAdded"):Fire(E.player)
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
local function count()
	local n, m = 0, 0
	for _, q in game.Workspace:GetDescendants() do
		if q.ClassName == "MeshPart" then m += 1 elseif q.ClassName == "Part" and q.Color:ToHex():lower() == "84243c" then n += 1 end
	end
	return n, m
end
for _ = 1, 60 do E.step(0.1) end
local n, m = count()
check(string.format("live, mesh is off: simple Hodrek is worn (%d wine parts, %d meshes)", n, m), E.player:GetAttribute("Costume") == true and n > 3 and m == 0)
E.noMesh = false
Kit.load(E.run(S.HodrekMesh))
for _ = 1, 10 do E.step(0.1) end
n, m = count()
check(string.format("live, mesh is ready: the model is swapped (%d wine parts, %d meshes)", n, m), n == 0 and m == #Data.pieces)
for e in E.errors do bad += 1; print("ERR", e) end
print("mesh test " .. (bad == 0 and "PASS" or "FAIL"))
if bad > 0 then process.exit(1) end
