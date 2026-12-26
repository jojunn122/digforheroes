-- Модели из сетки: Hodrek (и его запасное тело из обычных деталей) и любой герой с look.mesh. lune run tests/mesh.luau
-- Имитация ругается на неверные номера вершин, но не показывает, как сетку нарисует настоящий Roblox.
local process = require("@lune/process")
local fs = require("@lune/fs")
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
	-- клинок бисенто достаёт дальше всего: на 2026-12-26 он вырос на 0.9
	check(string.format("%s: nothing flies away (%.1f)", name, wide), wide < 14)
	check(string.format("%s: %d parts of %d", name, #rig.parts, limit), #rig.parts <= limit)
	check(name .. ": blade, scars and eyes can glow", #rig.steelEdge > 0 and #rig.lit.scar > 0 and #rig.lit.eye > 0)
	local coat = rig:coatParts()
	rig:showCoat(false)
	local off = #coat > 0
	for _, p in coat do off = off and p.Transparency == 1 end
	check(name .. ": the coat comes off", off)
	rig:destroy()
end
check("mesh is off: simple parts, reason is known", Kit.kits.HodrekMesh == nil and Kit.failed.HodrekMesh ~= nil and not Rig.meshReady(hero.look))
walk("simple 1.7", 1.7, false, 320)
walk("simple on skin", 1, true, 320)

-- данные из файла один раз уже прочитаны и выброшены: берём свежие
E.noMesh = false
Data = E.run(S.HodrekMesh)
local tris, from = 0, 0
for _, p in Data.pieces do tris += p.faces; check("piece " .. p.joint .. " " .. p.finish .. ": place in the file", p.from == from); from += 7 * (p.verts + p.faces) end
Kit.load("HodrekMesh", Data)
check("mesh is ready", Rig.meshReady(hero.look) and #Kit.kits.HodrekMesh == #Data.pieces)
check("temporary meshes are freed, " .. E.meshLive .. " left", E.meshLive == 0)
check(string.format("%d triangles of 11000", tris), tris <= 11000)
for i, k in Kit.kits.HodrekMesh do
	local m = E.meshes[i]
	if (m.size - k.size).Magnitude > 0.01 or m.mid.Magnitude > 0.01 then check("piece " .. k.joint .. " " .. k.finish .. ": size and middle", false) end
end
-- бисенто отдельной сеткой
do
	local arm = E.run(S.BisentoMesh)
	local n, at = 0, 0
	for _, p in arm.pieces do n += p.faces; check("bisento " .. p.finish .. ": place in the file", p.from == at and p.joint == "bis"); at += 7 * (p.verts + p.faces) end
	Kit.load("BisentoMesh", arm)
	check(string.format("bisento: %d triangles of 2000, tip %.1f, butt %.1f", n, arm.build.tip, arm.build.butt), n <= 2000 and #Kit.kits.BisentoMesh == #arm.pieces and arm.build.tip > arm.build.butt)
	check("bisento: temporary meshes are freed", E.meshLive == 0)
end
walk("mesh 1.7", 1.7, false, 45)
walk("mesh boss", 3.4, false, 45)
walk("mesh on skin", 1, true, 45)

-- любой другой герой с look.mesh. Пример из tools/model: латник с плащом (качается) и молотом (виден на скине)
do
	local mod = E.env.Instance.new("ModuleScript")
	mod.Name, mod.Source, mod.Parent = "WardenMesh", fs.readFile("tests/warden_mesh.luau"), S
	local look = table.clone(Heroes.ById.Bozzo.look)
	look.mesh, look.crew = "WardenMesh", nil
	local colors = Heroes.Elements[hero.element]
	local rig = Rig.new(look, colors, 1)
	check("another hero, mesh is off: simple parts", not Rig.meshReady(look) and rig.parts[1].ClassName == "Part")
	rig:destroy()
	Rig.loadMesh("WardenMesh")
	local list = E.req(mod).pieces
	check("another hero: mesh is ready, Hodrek keeps his own", Rig.meshReady(look) and #Kit.kits.WardenMesh == #list and #Kit.kits.HodrekMesh == #Data.pieces)
	local kinds, broken = {}, {}
	for _, h in Heroes.List do for _, sk in h.skills do kinds[sk.kind] = h.id end end
	for kind, who in kinds do
		for _, bare in { false, true } do
			local r = Rig.new(look, colors, 1.7)
			if bare then r:setBare() end
			local ok, err = pcall(function()
				for i = 1, 120 do
					if i == 40 then r:dance(kind, 0.5) end
					local cfs = r:step(1 / 30, CF.new(0, 50, -math.min(i, 40) * 0.7), i < 40 and 21 or 0)
					assert(#cfs == #list, "a part has no place")
					for _, c in cfs do
						assert(c.Position == c.Position and (c.Position - V3.new(0, 50, -math.min(i, 40) * 0.7)).Magnitude < 25, "a part flew away")
					end
				end
				for i, q in r.parts do
					assert((q.Transparency < 1) == (not bare or r.joints[i] == "hammer"), "wrong parts are hidden on the skin: " .. r.joints[i])
				end
			end)
			if not ok then broken[who .. " " .. kind] = tostring(err) end
			r:destroy()
		end
	end
	for k, err in broken do print("  ", k, err) end
	check("another hero: every pose of the game works", next(broken) == nil)
end
-- у каждого героя с look.mesh модель лежит на месте и влезает в пределы
for _, h in Heroes.List do
	if h.look.mesh then
		local m = S:FindFirstChild(h.look.mesh)
		local n = 0
		if m then for _, q in E.run(m).pieces do n += q.faces end end
		check(string.format("%s: %s, %d triangles, %d characters", h.id, h.look.mesh, n, m and #m.Source or 0), m ~= nil and n <= 11000 and #m.Source < 200000)
	end
end

-- в живой игре: герой надет сразу, а сетка собралась позже. Модель должна смениться сама
E.noMesh = true
Kit.kits.HodrekMesh, Kit.kits.BisentoMesh = nil, nil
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
local Arm = E.run(S.BisentoMesh)
Kit.load("BisentoMesh", Arm)
Kit.load("HodrekMesh", E.run(S.HodrekMesh))
-- прежнее бисенто из HodrekMesh не надевается: его место заняла своя сетка
local want = #Arm.pieces
for _, p in Data.pieces do if p.joint ~= "bis" then want += 1 end end
for _ = 1, 10 do E.step(0.1) end
n, m = count()
check(string.format("live, mesh is ready: the model is swapped (%d wine parts, %d meshes)", n, m), n == 0 and m == want)
for e in E.errors do bad += 1; print("ERR", e) end
print("mesh test " .. (bad == 0 and "PASS" or "FAIL"))
if bad > 0 then process.exit(1) end
