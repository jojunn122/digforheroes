-- F У TAZO (Ninefold Wrath): рубит сам Tazo. lune run tests/nine.luau (ещё TOUCH=1 и NOMESH=1)
-- Меряет: на восьми разрезах тело проносится через цель; к девятому герой снова на своём месте; силуэты и клинок света убраны; прерванный удар ничего не оставляет;
-- босс-Tazo с места не сходит.
local process = require("@lune/process")
local E = require("./env")
E.touch = process.env.TOUCH ~= nil
local game = E.load(process.env.PLACE or "DigForHeroes.rbxl")
E.join()
local V3, CF = E.env.Vector3, E.CF
local S = game.ReplicatedStorage.Shared
local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
for _ = 1, 200 do E.step(0.05) end
E.floorY = 1000
local DT, bad = 1 / 60, 0
local function check(name, ok, more)
	if not ok then bad += 1 end
	print(ok and "ok " or "BAD", name, more or "")
end
local hero = Heroes.ById.Tazo
local sk = hero.skills[4]
local w = Shapes.delay(sk.kind)
local cam = game.Workspace.CurrentCamera
cam.CFrame = CF.lookAt(V3.new(2.5, 1010, 11), V3.new(0, 1004.6, 0))
-- видимые детали: спрятанные в запасе пула не считаем
local function seen()
	local n = 0
	for _, p in Fx.folder:GetChildren() do
		if p:IsA("BasePart") and p.Transparency < 0.99 and math.abs(p.Position.Y - 1000) < 3000 then n += 1 end
	end
	return n
end
local function play(to, scale, stop)
	local rig = Rig.new(hero.look, Heroes.Elements[hero.element], scale)
	local pos = CF.new(0, 1000, 0)
	for _ = 1, 30 do rig:step(DT, pos, 0) end
	local idle = seen()
	local o = V3.new(0, 1000 + 3 * scale, 0)
	local shapes = Shapes.make(sk.kind, sk.radius, o, o + to, E.Random.new(3), sk.len, sk)
	Fx.blade(rig, sk.kind, shapes, w, "Tazo", "w4", true)
	local far, late, side, fired = 0, 0, {}, false
	for i = 1, math.ceil((stop or w + Shapes.NineLast + 3.5) / DT) do
		local t = i * DT
		if not fired and t >= w then
			fired = true
			Fx.burst(shapes, Heroes.Elements[hero.element], sk.kind, "Tazo", "s4", true)
		end
		if Fx.stopUntil > os.clock() then Fx.stopUntil = 0 end
		rig:step(DT, pos, 0)
		E.step(DT)
		Fx.step(DT)
		local p = rig.frames.torso.Position
		local off = V3.new(p.X, 0, p.Z).Magnitude / scale
		local u = t - w
		if u > 0 and u < Shapes.nineAt(8) then
			far = math.max(far, off)
			side[p.X > 0 and 1 or 2] = true
		elseif u > Shapes.nineAt(8) + 0.2 then
			late = math.max(late, off)
		end
	end
	rig:destroy()
	for _ = 1, 240 do E.step(DT); Fx.step(DT) end
	return far, late, side[1] and side[2], seen() - idle, Fx.Forms.busy()
end
local far, late, both, _, busy = play(V3.new(0, -3, -14), 1)
check("body flies through the target", far > 12 and both, string.format("%.1f", far))
check("back home for the ninth cut", late < 5, string.format("%.1f", late))
check("everything is put away", busy == 0, busy)
local a, b, _, left = play(V3.new(0, -3, -14), 1)
check("second time leaves nothing visible", left <= 0, left)
a, b = play(V3.new(0.5, -20, -3), 1)
check("down: stays near", a < 9 and b < 5, string.format("%.1f %.1f", a, b))
for _, stop in { w - 0.05, w + 0.3, w + 0.8, w + 1.28 } do
	local _, _, _, more, n = play(V3.new(0, -3, -14), 1, stop)
	check(string.format("interrupted at %.2f: clean", stop), more <= 0 and n == 0, more .. " " .. n)
end
a = play(V3.new(0, -3, -14), 2.2)
check("boss does not leave his place", a < 5, string.format("%.1f", a))
for e in E.errors do print("ERR", e); bad += 1 end
print(bad == 0 and "NINE OK" or "NINE BAD " .. bad)
