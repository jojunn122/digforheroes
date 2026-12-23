-- Прыжок, падение, приземление, боль, выход и победа у каждого героя (shared/Life) и отклик на движение (client/Motion).
-- На своей модели, на запасном теле и на скинах R15 и R6: ничего не падает, суставы не прыгают, всё заканчивается, скин стоит в нашей позе.
-- lune run tests/life.luau [Герой]
local process = require("@lune/process")
local E = require("./env")
local ONLY = process.args[1]
local game = E.load("DigForHeroes.rbxl")
E.join()
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local Rig, Heroes = E.req(S.Rig), E.req(S.Heroes)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
for _ = 1, 60 do E.step(0.05) end
E.floorY = 1000
local bad, DT = 0, 1 / 60
local function check(name, ok) if not ok then bad += 1; print("BAD", name) end end
local function angle(a, b)
	local _, w = (a.Rotation:Inverse() * b.Rotation):ToAxisAngle()
	w = math.abs(w) % (2 * math.pi)
	return math.deg(math.min(w, 2 * math.pi - w))
end
local JOINTS = { "torso", "head", "armL", "armR", "foreL", "foreR", "legL", "legR", "shinL", "shinR" }
local beats = 0
local real = Rig.onBeat
check("client/Motion listens to the beats", real ~= nil)
Rig.onBeat = function(...) beats += 1; real(...) end
for _, hero in Heroes.List do
	if ONLY and hero.id ~= ONLY then continue end
	local far = {}
	for who, make in { model = false, R15 = E.r15, R6 = E.r6 } do
		local skin
		if make then E.body = make; E.player:LoadCharacter(); skin = Fx.Avatar.clone(E.player.Character) end
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], hero.size or 1)
		rig.model.Parent = game.Workspace
		if skin then rig:setBare(); rig.own = true; rig.reach, rig.onHide = Fx.Avatar.reach(skin), function(j, on) Fx.Avatar.hide(skin, j, on) end; rig.realBody = function() return Fx.Avatar.body(skin) end end
		local name, last, worst, where, y = hero.id .. " " .. who, nil, 0, "", 0
		local function go(sec, f, speed)
			for i = 1, math.ceil(sec / DT) do
				if f then y = f(i * DT) end
				local feet = CF.new(0, 1000 + y, 0)
				rig:step(DT, feet, speed or 0)
				if skin then Fx.Avatar.place(skin, rig.frames, feet) end
				for _, j in JOINTS do
					local cf = rig.frames[j]
					if last and cf and last[j] then local a = angle(last[j], cf); if a > worst then worst, where = a, string.format("%s %s %.2f", j, rig.dancing and rig.dancing.show or "-", rig.dancing and rig.dancing.t or rig.fadeOut or 0) end end
				end
				last = table.clone(rig.frames)
			end
		end
		go(0.8)
		local calm = rig.lastP and table.clone(rig.lastP) or table.clone(rig.frames.bend)
		local function now() return rig.lastP or rig.frames.bend end
		local function diff(P) local d = 0; for _, f in { "y", "lean", "tw", "head", "lL", "lR", "kL", "kR", "aL", "aR", "oL", "oR", "eL", "eR" } do d += math.abs((P[f] or 0) - (calm[f] or 0)) end; return d end
		local before = beats
		go(0.3, function(t) return 50 * t - 65 * t * t end); local up = table.clone(now())
		go(0.37, function(t) t += 0.3; return 50 * t - 65 * t * t end); local down = table.clone(now())
		y = 0; go(0.1, function() return 0 end); local land = table.clone(now())
		check(name .. ": jump, fall and landing are three poses", diff(up) > 1.5 and diff(down) > 1.5 and diff(land) > 0.25)
		check(name .. ": landing raises dust", beats >= before + 2)
		go(0.8, function() return 0 end)
		check(name .. ": stands calm after landing", diff(now()) < 0.6)
		rig:hurt(1); go(0.06); local hurt = diff(now())
		go(0.6)
		check(string.format("%s: feels the hit (%.2f) and recovers", name, hurt), not rig.hurtT and diff(now()) < 0.6)
		for _, what in { "enter", "win" } do
			check(name .. ": " .. what .. " starts", rig:show(what))
			if what == "enter" then last = nil end -- выход начинается с первой позы: в меню героя до него не видно
			local sec = rig.dancing.stop
			check(name .. ": " .. what .. " is short", sec < 3.6)
			go(sec + 0.6)
			check(name .. ": " .. what .. " ends", rig:acting() == 0 and not rig.dancing)
			-- шаг прерывает сразу
			rig:show(what); if what == "enter" then last = nil end; go(0.2, nil, 16)
			check(name .. ": a step breaks " .. what, not rig.dancing)
			go(0.6)
		end
		go(1, nil, 20)
		check(string.format("%s: no snapping joints (%.0f, %s)", name, worst, where), worst < 95)
		far[who] = worst
		rig:destroy()
	end
	print(string.format("ok  %-8s most turn per frame: model %.0f, R15 %.0f, R6 %.0f", hero.id, far.model, far.R15, far.R6))
end
for e in E.errors do bad += 1; print("ERR", e) end
print("life test " .. (bad == 0 and "PASS" or "FAIL " .. bad))
if bad > 0 then process.exit(1) end
