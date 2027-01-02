-- Герои с телом из 15 частей (look.crew): модель, запасное тело, стойка, бег, ЛКМ, все скиллы, оружие в руке.
-- Каждый проверяется на своей модели и на скине игрока R15 и R6: lune run tests/crew.luau [Герой]
-- all.py гоняет героев отдельно, по одному на ядро, а общее (ЛКМ у всех разные, ступни Hodrek) отдельно: lune run tests/crew.luau common
-- Физики и настоящих анимаций Roblox тут нет: скин стоит в позе, которую посчитал Avatar.
local process = require("@lune/process")
local E = require("./env")
local ONLY = process.args[1]
local game = E.load("DigForHeroes.rbxl")
E.join()
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local Rig, Heroes, Kit = E.req(S.Rig), E.req(S.Heroes), E.req(S.MeshKit)
local Shapes = E.req(S.SkillShapes)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
for _ = 1, 120 do E.step(0.05) end
E.floorY = 1000

local BODY = { "head", "torso", "pelvis", "armL", "armR", "foreL", "foreR", "fistL", "fistR", "legL", "legR", "shinL", "shinR", "footL", "footR" }
local function skinOf(make)
	E.body = make
	E.player:LoadCharacter()
	return Fx.Avatar.clone(E.player.Character)
end
local skins = { model = false, R15 = E.r15, R6 = E.r6 }
local jabs = {}
local ARMED = { Bramble = true, Selka = true, Tazo = true, Tilda = true, Skarn = true, Tolm = true, Neva = true, Korrag = true } -- у кого в ударе ЛКМ оружие

for _, hero in Heroes.List do
	if not hero.look.crew or ONLY and hero.id ~= ONLY then continue end
	local mesh, kit = hero.look.mesh, Kit.kits[hero.look.mesh]
	-- персонаж ещё не догрузился, рук нет: поза считается без них
	do
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		rig:setBare()
		rig.follow, rig.reach = function() end, function() return {} end
		local ok, why = pcall(function() for i = 1, 40 do if i == 20 then rig:punch() end; rig:step(1 / 60, CF.new(0, 1000, 0), 0) end end)
		check(hero.id .. ": a player with no arms yet does not break the pose" .. (ok and "" or " " .. tostring(why)), ok)
		rig:destroy()
	end
	local data = E.run(S[mesh])
	local tris, seen = 0, {}
	for _, p in data.pieces do tris += p.faces; seen[p.joint] = true end
	local all = true
	for _, j in BODY do if not seen[j] then all = false; print("   no part " .. j) end end
	check(string.format("%s: 15 body parts, %d triangles, %d simple parts", hero.id, tris, #data.simple), all and tris < 10000 and #data.simple <= 170)
	check(hero.id .. ": mesh is ready", kit ~= nil)
	for _, form in { "mesh", "simple" } do
		Kit.kits[mesh] = form == "mesh" and kit or nil
		for who, make in skins do
			local skin = make and skinOf(make) or nil
			local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
			if skin then
				rig:setBare()
				rig.reach, rig.onHide = Fx.Avatar.reach(skin), function(j, on) Fx.Avatar.hide(skin, j, on) end
				rig.realBody = function() return Fx.Avatar.body(skin) end
			end
			local name = string.format("%s %s %s", hero.id, form, who)
			local low, wide, off, bend, toes, lamp, drawn = 9, 0, 0, 0, 1, false, false
			local function seen_(joint)
				for i, p in rig.parts do if rig.joints[i] == joint and p.Transparency < 0.98 then return true end end
				return false
			end
			local pos = V3.new(0, 1000, 0)
			local function step(speed)
				pos += V3.new(0, 0, -speed / 60)
				local feet = CF.new(pos)
				-- в Molten Crawl он уходит под землю: ступни меряем оттуда, где он стоит
				local sunk = rig.sunk or 0
				local cfs = rig:step(1 / 60, feet, speed)
				assert(#cfs == #rig.parts, "a part has no place")
				for i, c in cfs do
					local p = c.Position
					assert(p == p and c.LookVector == c.LookVector, "NaN " .. rig.joints[i])
					rig.parts[i].CFrame = c
					-- от самого героя, а не от места старта: он прыгает и ходит (Worldforge, Moonfall)
					if rig.parts[i].Transparency < 0.98 then wide = math.max(wide, (p - rig.frames.root.Position).Magnitude) end
				end
				if skin then Fx.Avatar.place(skin, rig.frames, feet) end
				local J = rig.frames
				low = math.min(low, J.footL.Position.Y - pos.Y + sunk, J.footR.Position.Y - pos.Y + sunk)
				bend = math.max(bend, math.acos(math.clamp(J.armR.UpVector:Dot(J.foreR.UpVector), -1, 1)))
				-- рукоять лежит в настоящей кисти
				for _, side in { "L", "R" } do
					if rig.grip[side] then
						local hand
						if not skin then
							hand = J["fist" .. side] * CF.new(0, -Rig.GRIP, 0)
						else
							local full = side == "L" and "Left" or "Right"
							local h, a = skin.model:FindFirstChild(full .. "Hand"), skin.model:FindFirstChild(full .. " Arm")
							hand = h and h.CFrame or a.CFrame * CF.new(0, -0.95, 0)
						end
						off = math.max(off, (hand.Position - J["hand" .. side].Position).Magnitude)
					end
				end
			end
			local ok, why = pcall(function()
				for _ = 1, 60 do step(0) end
				-- носки смотрят вперёд, а не назад
				toes = math.min(rig.frames.footL.LookVector:Dot(V3.new(0, 0, -1)), rig.frames.footR.LookVector:Dot(V3.new(0, 0, -1)))
				lamp = seen_("lantern")
				for _ = 1, 60 do step(20) end
				for _ = 1, 30 do step(0) end
				-- ЛКМ: четыре удара подряд стоя, четыре на бегу
				for _, speed in { 0, 20 } do
					for _ = 1, 4 do
						rig:punch()
						for i = 1, 17 do
							step(speed)
							drawn = drawn or i == 5 and (rig.grip.L or rig.grip.R or false)
							lamp = lamp or seen_("lantern")
						end
					end
				end
				for _ = 1, 40 do step(0) end
				assert(rig:acting() == 0, "LMB never ends")
				for i, sk in hero.skills do
					local o = pos + V3.new(0, 3, 0)
					local shapes = Shapes.make(sk.kind, sk.radius, o, o + V3.new(0, -3, -14), E.Random.new(3), sk.len, sk)
					local wind = Shapes.delay(sk.kind)
					Fx.blade(rig, sk.kind, shapes, wind, hero.id, "w" .. i, true)
					assert(rig.dancing, "no pose for " .. sk.kind)
					local stop = rig.dancing.stop
					local lit = false
					for _ = 1, math.ceil((stop + 0.6) * 60) do E.now += 1 / 60; step(0); lit = lit or seen_("lantern"); Fx.step(1 / 60); E.stepTweens() end
					-- фонарь Skarn виден только в Lantern Wail
					assert(lit == (sk.kind == "wail"), "wrong lantern in " .. sk.kind)
					assert(rig:acting() == 0 and not rig.dancing, sk.kind .. " never ends")
					assert(not rig.sunk, sk.kind .. ": the hero stayed under the ground")
				end
			end)
			if not ok then print("  ", why) end
			check(string.format("%s: idle, run, LMB, skills (feet %.2f, farthest %.1f)", name, low, wide), ok and low > 0.25 and wide < 14)
			check(string.format("%s: elbows bend, the grip stays in the hand (%.2f)", name, off), bend > 0.6 and off < 0.35)
			check(name .. ": toes point forward, no lantern outside its skill, the weapon is in the hand in LMB", toes > 0.5 and not lamp and drawn == (ARMED[hero.id] == true))
			rig:destroy()
			if skin then skin.model:Destroy() end
		end
	end
	Kit.kits[mesh] = kit
end
if not ONLY or ONLY == "common" then
	-- ЛКМ: поза четвёртого удара стоя у каждого своя
	for _, hero in Heroes.List do
		if not hero.look.crew then continue end
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		local feet = CF.new(0, 1000, 0)
		for _ = 1, 60 do rig:step(1 / 60, feet, 0) end
		for _ = 1, 4 do
			rig:punch()
			for i = 1, 17 do
				rig:step(1 / 60, feet, 0)
				if i == 5 then
					local P = rig.lastP
					jabs[hero.id] = string.format("%.1f %.1f %.1f %.1f %.1f", P.aR, P.aL, P.lR, P.xR or 0, P.wpR or 0)
				end
			end
		end
		rig:destroy()
	end
	-- Hodrek собран иначе (Titan), но ступни и у него смотрят вперёд
	for _, hero in Heroes.List do
		if hero.id ~= "Hodrek" then continue end
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1.7)
		for _ = 1, 60 do rig:step(1 / 60, CF.new(0, 1000, 0), 0) end
		local J = rig.frames
		check("Hodrek: knees and toes point forward", math.min(J.footL.LookVector.Z, J.footR.LookVector.Z, J.shinL.LookVector.Z, J.shinR.LookVector.Z) > -1.01 and math.max(J.footL.LookVector.Z, J.footR.LookVector.Z, J.shinL.LookVector.Z, J.shinR.LookVector.Z) < -0.5)
		rig:destroy()
	end
end
local same
for a, x in jabs do for b, y in jabs do if a ~= b and x == y then same = a .. " and " .. b end end end
local seenJabs = 0
for _ in jabs do seenJabs += 1 end
local want = 0
for _, hero in Heroes.List do if hero.look.crew then want += 1 end end
if not ONLY or ONLY == "common" then check(seenJabs .. " heroes measured in LMB", seenJabs == want) end
check("every hero has his own LMB" .. (same and ", but the same: " .. same or ""), same == nil)
for e in E.errors do bad += 1; print("ERR", e) end
print("crew test " .. (bad == 0 and "PASS" or "FAIL"))
if bad > 0 then process.exit(1) end
