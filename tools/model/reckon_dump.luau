-- Движение и камера пробуждения Korrag (Red Reckoning) с частотой 240 кадров в секунду, прямо из кода игры: lune run tools/model/reckon_dump.luau файл.json
-- Из этого файла tools/model/reckon.py собирает мастер-анимацию в Blender.
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local E = require("../../tests/env")
local game = E.load("DigForHeroes.rbxl")
E.join()
local S = game.ReplicatedStorage.Shared
local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
for _ = 1, 120 do E.step(0.05) end
local hero, FPS = Heroes.ById.Korrag, 240
local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
local D, FLOOR = Fx.Scene.directors.reckon, Fx.Scene.FLOOR
local feet = E.CF.lookAt(FLOOR, FLOOR + E.env.Vector3.new(0, 0, -1))
rig:step(0, feet, 0)
rig:dance("reckon", Shapes.delay("reckon"))
local function row(cf)
	local out = {}
	for i, v in { (cf - FLOOR):GetComponents() } do out[i] = math.round(v * 1e5) / 1e5 end
	return out
end
local out, n = { fps = FPS, joints = {}, cam = {} }, { rig = rig }
for f = 0, Shapes.Rage.all * FPS - 1 do
	rig:step(f == 0 and 0 or 1 / FPS, feet, 0)
	for j, cf in rig.frames do
		if typeof(cf) == "CFrame" then
			out.joints[j] = out.joints[j] or {}
			table.insert(out.joints[j], row(cf))
		end
	end
	local eye, at, fov, roll = D.shot(f / FPS, 1, n)
	local r = row(E.CF.lookAt(eye, at) * E.CF.Angles(0, 0, roll))
	r[13] = fov
	table.insert(out.cam, r)
end
fs.writeFile(process.args[1], serde.encode("json", out))
print("кадров:", #out.cam)
