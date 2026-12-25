-- Мобы данжа, краб, Coral Colossus и NPC: модели на месте и лёгкие, стойка, шаг, удар, скилл, боль и смерть, у сетки и у запасного тела.
-- lune run tests/beast.luau
local process = require("@lune/process")
local E = require("./env")
local game = E.load("DigForHeroes.rbxl")
E.join()
local V3, CF, C3 = E.env.Vector3, E.CF, E.env.Color3
local S = game.ReplicatedStorage.Shared
local Rig, Kit, Npcs = E.req(S.Rig), E.req(S.MeshKit), E.req(S.Npcs)
for _ = 1, 160 do E.step(0.05) end
E.floorY = 1000
local bad, DT = 0, 1 / 60
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local LIMIT = { colossus = 10000 }
local colors = { C3.fromHex("FF5A1F"), C3.fromHex("FFE08A") }
local OLD = { blob = "slime", crab = "crab", colossus = "colossus" }
for kind, mesh in Rig.Beasts do
	local kit = Kit.kits[mesh]
	local tris = 0
	for _, p in E.run(S[mesh]).pieces do tris += p.faces end
	check(string.format("%s: mesh is ready, %d triangles", kind, tris), kit ~= nil and tris < (LIMIT[kind] or 1500))
	for _, form in { "mesh", "simple" } do
		Kit.kits[mesh] = form == "mesh" and kit or nil
		local look = { beast = kind, mesh = mesh, hair = "horns", hc = "2A2436", skin = "6CA0D8", top = "2A2436", bot = "2A2436", acc = "FFB43B" }
		if OLD[kind] then look[OLD[kind]] = true end
		local rig = Rig.new(look, colors, 1.5)
		local far, moved, low = 0, 0, 9
		local at = V3.new(0, 1000, 0)
		local first
		local function go(sec, speed)
			local last
			for _ = 1, math.ceil(sec / DT) do
				at += V3.new(0, 0, -(speed or 0) * DT)
				local cfs = rig:step(DT, CF.new(at), speed or 0)
				assert(#cfs == #rig.parts, "parts")
				for i, c in cfs do
					local p = c.Position
					assert(p == p and c.LookVector == c.LookVector, "NaN " .. rig.joints[i])
					far = math.max(far, (p - at).Magnitude)
				end
				last = cfs
			end
			return table.clone(last)
		end
		local function diff(a, b) local d = 0; for i, c in a do d = math.max(d, (c.Position - b[i].Position).Magnitude) end; return d end
		local ok, why = pcall(function()
			local calm = go(0.6)
			local walk = go(0.4, 10); go(0.5); calm = go(0.1)
			rig:punch(); local hit = go(kind == "colossus" and 0.3 or kind == "golem" and 0.25 or 0.17); assert(diff(hit, calm) > 0.8, "no attack"); go(1)
			rig:hurt(1); local pain = go(0.07); assert(diff(pain, go(0.6)) > 0.08, "no pain")
			rig:castSkill(); go(1.6)
			if kind == "blob" then
				-- Leaden Sky давит на слайма: он плоский и широкий, а потом снова ровно такой, как был
				local function size() go(3); local hi = V3.zero; for i, j in rig.joints do if j == "root" then hi = hi:Max(rig.parts[i].Size) end end; return hi end
				local was = size(); rig.flat = 1; local flat = size(); rig.flat = 0; local back = size()
				assert(flat.Y < was.Y * 0.5 and flat.X > was.X * 1.3, string.format("not flat: %.2f of %.2f", flat.Y, was.Y))
				assert(math.abs(back.Y - was.Y) < was.Y * 0.1 and not rig.flatS, "stays flat")
			end
			if kind == "colossus" then assert(#rig.cracks > 2, "no cracks"); rig:setCracks(C3.new(1, 0, 0)); assert(rig.cracks[1].Color == C3.new(1, 0, 0), "rage colour") end
			local left = rig:die(); assert(left > 0.4, "no death"); assert(rig:die() == 0, "dies twice")
			local dead = go(left - 0.05); assert(diff(dead, calm) > 0.9, "death does not move")
		end)
		check(string.format("%s %s: idle, walk, attack, pain, death (farthest %.1f)%s", kind, form, far, ok and "" or " " .. tostring(why)), ok and far < 14)
		rig:destroy()
	end
	Kit.kits[mesh] = kit
end
for _, n in Npcs.List do
	local kit = Kit.kits[n.look.mesh]
	for _, form in { "mesh", "simple" } do
		Kit.kits[n.look.mesh] = form == "mesh" and kit or nil
		local rig = Rig.new(n.look, n.colors, 1)
		local ok, why = pcall(function()
			for _ = 1, 40 do rig:step(DT, CF.new(0, 1000, 0), 0) end
			assert(rig:show("enter"), "no greeting")
			for _ = 1, 150 do for _, c in rig:step(DT, CF.new(0, 1000, 0), 0) do assert(c.Position == c.Position, "NaN") end end
			assert(not rig.dancing, "greeting never ends")
			assert(#rig.parts > 15, "few parts")
		end)
		check(n.id .. " " .. form .. ": stands and greets" .. (ok and "" or " " .. tostring(why)), ok and (form == "simple" or kit ~= nil))
		rig:destroy()
	end
	Kit.kits[n.look.mesh] = kit
end
for e in E.errors do bad += 1; print("ERR", e) end
print("beast test " .. (bad == 0 and "PASS" or "FAIL " .. bad))
if bad > 0 then process.exit(1) end
