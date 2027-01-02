-- Мобы данжа, Morrow с матросами и NPC: модели на месте и лёгкие, стойка, шаг, удар, скилл, боль и смерть, у сетки и у запасного тела.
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
-- солдат до 6500: надписи MARINE и накидки элиты. Больше шести сразу не выходит
-- Morrow на площади один, а матросов свиты не больше трёх сразу
local LIMIT = { morrow = 12000, colossus = 12000, mate = 3000 }
local colors = { C3.fromHex("FF5A1F"), C3.fromHex("FFE08A") }
for kind, mesh in Rig.Beasts do
	local kit = Kit.kits[mesh]
	local tris = 0
	for _, p in E.run(S[mesh]).pieces do tris += p.faces end
	check(string.format("%s: mesh is ready, %d triangles", kind, tris), kit ~= nil and tris < (LIMIT[kind] or 6500))
	for _, form in { "mesh", "simple" } do
		Kit.kits[mesh] = form == "mesh" and kit or nil
		local look = { beast = kind, mesh = mesh, hair = "horns", hc = "2A2436", skin = "6CA0D8", top = "2A2436", bot = "2A2436", acc = "FFB43B" }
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
			if kind == "mate" then
				rig:punch(); local hit = go(0.17); assert(diff(hit, calm) > 0.8, "no attack"); go(1)
			elseif kind == "morrow" or kind == "colossus" then
				-- у каждого скилла своя поза: замах далеко от стойки, удар далеко от замаха
				local n = 0
				for name in kind == "morrow" and Rig.BossActs or Rig.GiantActs do
					if name == "fallen" or name == "enter" and kind == "colossus" then continue end
					go(1); local from = go(0.05)
					rig:perform(name, 0.7, name == "leap" and 74 or nil)
					local wind = go(0.5); assert(diff(wind, from) > 0.8, "no windup: " .. name)
					assert(kind ~= "colossus" or rig.actOn and rig.frames.jaw and rig.frames.clenchR, "no joints")
					local hit = go(0.3); assert(diff(hit, (name == "raise" or name == "hail") and from or wind) > 0.8, "no strike: " .. name) -- raise: сабля остаётся поднятой, бьёт гром
					go(1.6); n += 1
				end
				assert(n >= (kind == "morrow" and 10 or 7), "few poses")
			else
				-- моб данжа: замах 0.7 с, потом удар. Поза в замахе и поза удара разные
				rig:act(0.7); local wind = go(0.68)
				rig:kick() -- выстрел: в игре его зовёт эффект скилла
				local hit = go(0.07)
				assert(diff(wind, calm) > 0.4, "no windup"); assert(diff(hit, wind) > 0.5, "no attack"); go(1.2)
				rig:clang(); go(0.3)
			end
			rig:hurt(1); local pain = go(0.07); assert(diff(pain, go(0.6)) > 0.08, "no pain")
			rig:castSkill(); go(1.6)
			if rig.soldier then
				-- Leaden Sky вжимает солдата в пол: лежит, а отпустили, и снова стоит как стоял
				local function high() local hi = 0; for _ = 1, 30 do for _, q in go(0.1) do hi = math.max(hi, q.Position.Y - at.Y) end end; return hi end
				local was = high(); rig.flat = 1; go(0.4); local flat = high(); rig.flat = 0; go(1); local back = high()
				assert(flat < was * (kind == "weeper" and 0.7 or 0.55), string.format("not flat: %.2f of %.2f", flat, was))
				assert(math.abs(back - was) < was * (kind == "weeper" and 0.2 or 0.1) and not rig.flatS, "stays flat")
			end
			if (kind == "morrow" or kind == "colossus") and form == "mesh" then assert(#rig.cracks > 0, "no cracks"); rig:setCracks(C3.new(1, 0, 0)); assert(rig.cracks[1].Color == C3.new(1, 0, 0), "rage colour") end
			local left = rig:die(); assert(left > 0.4, "no death"); assert(rig:die() == 0, "dies twice")
			local dead = go(left - 0.05); assert(diff(dead, calm) > 0.9, "death does not move")
		end)
		check(string.format("%s %s: idle, walk, attack, pain, death (farthest %.1f)%s", kind, form, far, ok and "" or " " .. tostring(why)), ok and far < (kind == "morrow" and 130 or (kind == "maw" or kind == "colossus") and 20 or 14))
		rig:destroy()
	end
	Kit.kits[mesh] = kit
end
for _, n in Npcs.All do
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
