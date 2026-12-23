-- СКИН В ИГРЕ: стойка, бег и скиллы каждого героя на обычном скине R15 и R6. lune run tests/skin.luau [Герой]
-- Порядок как в игре: Rig считает позу, Avatar ставит суставы, части скина идут за суставами (E.pullBody), следующий кадр видит уже настоящую кисть.
-- Так ловится рука, которая крутится сама: tests/crew.luau ставит части в позу сразу и такого не видит.
local process = require("@lune/process")
local E = require("./env")
local ONLY = process.args[1]
local game = E.load("DigForHeroes.rbxl")
E.join()
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local Rig, Heroes = E.req(S.Rig), E.req(S.Heroes)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local Avatar = Fx.Avatar
for _ = 1, 60 do E.step(0.05) end
E.floorY, E.freeze = 1000, true
local bad, DT = 0, 1 / 60
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local function turn(a, b)
	local _, w = (a:Inverse() * b):ToAxisAngle()
	w = math.abs(w) % (2 * math.pi)
	return math.deg(math.min(w, 2 * math.pi - w))
end

for _, hero in Heroes.List do
	if ONLY and hero.id ~= ONLY then continue end
	for who, make in { R15 = E.r15, R6 = E.r6 } do
		E.body = make
		E.player:LoadCharacter()
		local ch = E.player.Character
		local root = ch:FindFirstChild("HumanoidRootPart")
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		rig:setBare()
		local skin = Avatar.bind(ch)
		rig.follow, rig.reach, rig.own = Avatar.follow(skin), Avatar.reach(skin), true
		local hip = 3 -- корень над землёй: половина его роста и ноги
		local pos, off, wild = V3.new(0, 1000, 0), 0, 0
		local joints = {}
		for _, j in ch:GetDescendants() do
			local side = j.ClassName == "Motor6D" and (j.Part1.Name:find("UpperArm") or j.Part1.Name:find(" Arm"))
			if side then table.insert(joints, { j = j, sum = 0 }) end
		end
		local function step(speed, count)
			pos += V3.new(0, 0, -speed * DT)
			root.CFrame = CF.new(pos + V3.new(0, hip, 0))
			local cfs = rig:step(DT, CF.new(pos), speed)
			for i, c in cfs do rig.parts[i].CFrame = c end
			Avatar.pose(skin, rig, DT, CF.new(pos))
			E.pullBody(ch)
			for _, o in joints do
				local now = o.j.Transform
				if o.last and count then
					local a = turn(o.last, now)
					o.sum += a
					wild = math.max(wild, a)
				end
				o.last = now
			end
			-- оружие лежит в настоящей кисти, и после суставов тоже
			local full = ch:FindFirstChild("RightHand") or ch:FindFirstChild("Right Arm")
			local palm = who == "R6" and full.CFrame * CF.new(0, -0.95, 0) or full.CFrame
			local J = rig.frames
			local grip = rig.titanOn and J.gripR or rig.grip and rig.grip.R and J.handR and J.handR.Position
			if grip and count then off = math.max(off, (palm.Position - grip).Magnitude) end
		end
		local function most() local m = 0; for _, o in joints do m = math.max(m, o.sum); o.sum = 0 end; return m end
		for _ = 1, 60 do step(0) end
		for _ = 1, 60 do step(0, true) end
		most()
		for _ = 1, 180 do step(0, true) end
		local idle = most()
		local calm = joints[1].j.Transform
		for _ = 1, 30 do step(20) end
		for _ = 1, 240 do step(20, true) end
		local run = most() / 4 -- в секунду
		for _ = 1, 90 do step(0) end
		local back = turn(calm, joints[1].j.Transform)
		check(string.format("%s %s: stance, arms turn %.0f degrees in 3 s", hero.id, who, idle), idle < 60)
		-- бег: руки машут, но не крутятся кругом. Самый быстрый мах сейчас около 500 градусов в секунду
		check(string.format("%s %s: run, arms swing %.0f degrees a second, most %.0f in a frame, back to the stance %.0f", hero.id, who, run, wild, back), run < 700 and wild < 45 and back < 25)
		check(string.format("%s %s: the weapon stays in the real hand (%.2f)", hero.id, who, off), off < 0.4)
		rig:destroy()
	end
end
for e in E.errors do bad += 1; print("ERR", e) end
print("skin test " .. (bad == 0 and "PASS" or "FAIL"))
if bad > 0 then process.exit(1) end
