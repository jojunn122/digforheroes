-- ПОЛЁТ ДРАКОНА (R у Tazo): летит ровно, вдали от смерча, в конце уходит внутрь и пропадает. lune run tests/drake.luau
-- Владелец (2026-12-27): «больше пространство дракону, плавнее, а то дёргается, в конце плавно упадёт внутрь урагана и пропадёт».
-- Меряет 60 кадров в секунду, пока звено видно:
--   even    скорость головы и звеньев: самый быстрый кадр против самого медленного
--   jerk    на сколько меняется скорость за кадр (стадов в секунду) против самой скорости
--   turn    на сколько градусов за кадр поворачивается звено
--   air     сколько воздуха между телом и стенкой смерча, пока дракон кружит
--   gone    к удару ни одного видимого звена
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
local SHOW = process.env.SHOW

-- звенья дракона: перехватываем расстановку, модель у него WyrmMesh
local Creature, now, wind = Fx.Creature, {}, nil
local pose, twister = Creature.pose, Fx.Wind.twister
Creature.pose = function(c, J, size, tr)
	pose(c, J, size, tr)
	if c.kind.name == "WyrmMesh" then
		local cf = J.head or J.torso or J.tail
		local seen = cf and cf.Position.Y < 5000 and (tr or 0) < 0.6
		now[c] = cf and { cf = cf, seen = seen, head = J.head ~= nil } or nil
	end
end
Fx.Wind.twister = function(o)
	wind = o
	return twister(o)
end

local function check(name, to, limit)
	local hero = Heroes.ById.Tazo
	local sk = hero.skills[3]
	local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
	local pos = CF.new(0, 1000, 0)
	for _ = 1, 30 do rig:step(DT, pos, 0) end
	local o = V3.new(0, 1003, 0)
	local shapes = Shapes.make(sk.kind, sk.radius, o, o + to, E.Random.new(3), sk.len, sk)
	local w = Shapes.delay(sk.kind)
	local cam = game.Workspace.CurrentCamera
	cam.CFrame = CF.lookAt(V3.new(2.5, 1010, 11), V3.new(0, 1004.6, 0))
	Fx.blade(rig, sk.kind, shapes, w, "Tazo", "w3", true)
	local at, bite = shapes[1].a, w + Shapes.WyrmBite
	now, wind = {}, nil
	local tracks, fired, late, frames = {}, false, 0, 0
	for i = 1, math.ceil((bite + 0.7) / DT) do
		local t = i * DT
		if not fired and t >= w then
			fired = true
			Fx.burst(shapes, Heroes.Elements[hero.element], sk.kind, "Tazo", "s3", true)
		end
		if t > bite - 0.02 then Fx.stopUntil = 0 end -- стоп-кадр удара тут не нужен
		rig:step(DT, pos, 0)
		E.step(DT)
		Fx.step(DT)
		local seen = 0
		for c, q in now do
			local list = tracks[c] or { run = {} }
			tracks[c] = list
			if q.seen and q.cf.Position.Y > 1000 then
				seen += 1
				table.insert(list.run, { t = t, p = q.cf.Position, r = q.cf.Rotation, head = q.head })
			end
		end
		if seen > 0 then frames += 1 end
		if t > bite + 0.08 then late = math.max(late, seen) end
	end
	local lo, hi, jerk, turn, air, hlo, hhi = math.huge, 0, 0, 0, math.huge, math.huge, 0
	local at0, at1
	for _, list in tracks do
		local r, was = list.run, nil
		for i = 2, #r do
			if r[i].t - r[i - 1].t > DT * 1.5 then was = nil; continue end
			local d = r[i].p - r[i - 1].p
			local v = d.Magnitude / DT
			lo, hi = math.min(lo, v), math.max(hi, v)
			if r[i].head then
				hlo, hhi = math.min(hlo, v), math.max(hhi, v)
				if SHOW then print(string.format("  %.3f v %5.1f y %5.1f", r[i].t - w, v, r[i].p.Y - 1000)) end
			end
			if was then
				local j = math.abs(v - was)
				if j > jerk then jerk, at0 = j, string.format("%s at %.2f", r[i].head and "head" or "body", r[i].t - w) end
			end
			was = v
			local _, a = (r[i - 1].r:Inverse() * r[i].r):ToAxisAngle()
			a = math.deg(math.min(math.abs(a), 2 * math.pi - math.abs(a)))
			if a > turn then turn, at1 = a, string.format("%s at %.2f", r[i].head and "head" or "body", r[i].t - w) end
			local y = (r[i].p.Y - 1000) / 43
			if wind and y > 0 and y < 0.55 and r[i].t < w + 1.1 then -- дальше голова уже заходит внутрь
				local out = r[i].p - at
				air = math.min(air, V3.new(out.X, 0, out.Z).Magnitude - wind.wide(y))
			end
		end
	end
	local ok = hhi / hlo <= 1.35 and hi / lo <= limit.even and jerk <= hhi * (limit.jerk or 0.12) and turn <= limit.turn and air >= limit.air and late == 0 and frames > 60
	if not ok then bad += 1 end
	print(string.format("%s %-8s head %.0f..%.0f x%.2f  all %.0f..%.0f x%.2f  jerk %.1f (%s)  turn %.1f (%s)  air %.1f  late %d  frames %d", ok and "ok " or "BAD", name, hlo, hhi, hhi / hlo, lo, hi, hi / lo, jerk, at0 or "", turn, at1 or "", air, late, frames))
	rig:destroy()
	for _ = 1, 120 do E.step(DT); Fx.step(DT) end
end
check("forward", V3.new(0, -3, -14), { even = 1.8, turn = 26, air = 3 })
check("far", V3.new(0, -3, -26), { even = 1.8, turn = 26, air = 3 })
check("down", V3.new(0.5, -20, -3), { even = 2.2, turn = 26, air = -99 })
-- УЗКАЯ ЯМА: стены выше смерча со всех сторон. Круг прижимается к смерчу, дракон не летит сквозь камень
E.floorAt = function(p)
	return math.max(math.abs(p.X), math.abs(p.Z + 14)) > 13 and 1030 or 1000
end
check("pit", V3.new(0, -3, -14), { even = 2.2, turn = 32, jerk = 0.16, air = -99 })
E.floorAt = nil
for e in E.errors do print("ERR", e); bad += 1 end
print(bad == 0 and "DRAKE OK" or "DRAKE BAD " .. bad)
