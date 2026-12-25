-- Меч Selka и кулак: клинок нигде не проходит сквозь левую кисть и в ножнах лежит ровно по их оси.
-- Во всех ударах, катсцене и выходе, на модели героя и на скинах R15 и R6. Запуск: lune run tests/sword.luau
local E = require("./env"); E.seed = 3
local game = E.load("DigForHeroes.rbxl")
local S = game.ReplicatedStorage.Shared
E.join()
local CF = E.CF
local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
for _ = 1, 120 do E.step(0.05) end
E.floorY = 1000
local hero, T, bad = Heroes.ById.Selka, Shapes.MoonShot, 0
local HOME, DT = CF.new(0, 1000, 0), 1 / 60
-- имя, сколько длится, когда удар, часы сцены
local LIST = { { "moonshot", T.real, 0, T.at }, { "jab", 1.2 }, { "jab2", 1.2 }, { "enter", 2.5 } }
local CANE = { shoal = true, skerry = true } -- эти два скилла тростью: клинка в них быть не должно
for _, sk in hero.skills do
	if sk.kind ~= "moonfall" then table.insert(LIST, { sk.kind, 4.5, Shapes.delay(sk.kind) }) end
end
for _, who in { "model", "R15", "R6" } do
	for _, one in LIST do
		local skin
		if who ~= "model" then E.body = who == "R6" and E.r6 or E.r15; E.player:LoadCharacter(); skin = Fx.Avatar.clone(E.player.Character) end
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		if skin then rig:setBare(); rig.reach, rig.onHide = Fx.Avatar.reach(skin), function() end; rig.realBody = function() return Fx.Avatar.body(skin) end end
		local function idle(n) for _ = 1, n do rig:step(DT, HOME, 0) end end
		idle(40)
		if one[1] == "jab" then rig:punch() elseif one[1] == "jab2" then rig:punch(); idle(30); rig:punch()
		elseif one[1] == "enter" then rig:show("enter") else rig:dance(one[1], one[3]) end
		local hit, off, seen, at = 0, 0, 0, 0
		for i = 1, math.floor(one[2] / DT) do
			local t = i * DT
			rig:step(one[4] and one[4](t) - one[4](t - DT) or DT, HOME, 0)
			local J, held = rig.frames, rig.held
			if held == "iai" or held == "draw" then
				seen += 1
				local palm, mouth, axis = J.handL.Position, rig.mouthAt, J.handL.LookVector
				local dir = J.handR.LookVector
				local heel = J.handR.Position + dir * 0.45
				-- видимая часть клинка: от гарды до устья ножен, а когда меч вынут, то до острия
				local tip = held == "iai" and mouth or heel + dir * 1.91
				local near = 9
				for q = 0, 1, 0.05 do near = math.min(near, (heel:Lerp(tip, q) - palm).Magnitude) end
				if near < 0.3 then hit += 1; at = t end
				if held == "iai" then local d = heel - mouth; off = math.max(off, (d - axis * d:Dot(axis)).Magnitude) end
			end
		end
		local ok = hit == 0 and off < 0.12 and (seen == 0) == (CANE[one[1]] == true)
		if not ok then bad += 1 end
		print(string.format("%s %-5s %-9s blade in the fist %d frames%s, off the sheath axis %.2f, sword seen %d frames", ok and "ok " or "BAD", who, one[1], hit, hit > 0 and string.format(" (last at %.2f)", at) or "", off, seen))
		rig:destroy()
	end
end
for e in E.errors do print("ERR", e); bad += 1 end
print("sword test " .. (bad == 0 and "PASS" or "FAIL " .. bad))
if bad > 0 then require("@lune/process").exit(1) end
