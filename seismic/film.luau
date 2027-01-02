-- СЦЕНА НА 10 СЕКУНД. Зовёт tests/film.luau: python3 tools/film.py Hodrek cine папка/имя --fps 60 --ss 2
-- Та же способность и те же эффекты, что в игре, но время растянуто: запись QuakeCine (2400 кадров в Blender), удар 2.55, выпуск 3.46, взрыв 5.70, волны 7.40, 8.35, 9.20.
local HIT, REL, BOOM = 2.55, 3.46, 5.70
local FAR = 190 -- сколько летит сфера
-- секунда, где камера (вправо, вверх, назад), куда смотрит, угол обзора. Взрыв в точке (0, 0, -FAR)
local CAM = {
	{ 0, 8.5, 6.4, -13.5, 0.4, 6.0, 0, 46 }, { 1.0, 6.8, 5.6, -11.6, 1.2, 5.4, -0.4, 42 }, { 1.9, 8.2, 5.4, -9.8, 1.2, 5.4, 0, 46 }, { 2.32, 13.5, 5.8, -5.0, 0.6, 5.8, -1, 54 },
	{ 2.55, 17, 7.0, 7.5, 0.5, 6.6, -6, 60 }, { 3.3, 14.5, 7.4, 10.5, 0.2, 6.8, -9, 58 }, { 3.5, 15, 7.2, 8, 0, 6.6, -14, 60 }, { 4.1, 23, 7.0, -58, 0, 5.2, -76, 56 }, { 4.9, 25, 6.0, -132, 0, 5.0, -144, 54 },
	{ 5.45, 44, 8, -142, 0, 7, -183, 60 }, { 5.75, 72, 13, -134, 0, 17, -FAR, 66 }, { 6.5, 84, 21, -122, 0, 15, -FAR, 64 }, { 7.3, 78, 30, -118, 0, 3, -FAR, 62 }, { 8.25, 70, 38, -116, 0, 0, -FAR, 64 },
	{ 9.1, 72, 46, -112, 0, 0, -FAR, 66 }, { 10, 88, 52, -96, 0, 2, -FAR + 4, 68 },
}
return function(E, o)
	local V3, CF, S, Fx, rig = E.env.Vector3, E.CF, o.S, o.Fx, o.rig
	local Shapes, Clip, Bal = E.req(S.SkillShapes), E.req(S.AzureClip), E.req(S.Balance)
	Clip.add(require("./data/Cine"), { 2.4, 2.6, 4, 7 })
	local Seis = Fx.Seismic
	for _ = 1, 30 do o.tick(1 / 60) end
	-- волны начинаются позже, чем в игре: так в задании для сцены
	for i, at in { 7.40, 8.35, 9.20 } do Shapes.Seis.pulses[i].at = at - BOOM end
	Seis.Cine = { out = REL - HIT, form = { 0.72, 1.35 }, fly = BOOM - REL, web = 1.15, face = 0.1, webLife = 1.9, webHold = 1.0, webSlow = 2.6, blast = 1, quality = "CINEMATIC", calm = 9, night = 0.62, dark = 6, stones = 2.2, cracks = { 0.35, 0.6, 0.85, 1.1, 1.35, 1.6, 1.85, 2.1 } }
	local sk = table.clone(Bal.HeroSkills.Hodrek[1])
	local from = o.base + V3.new(0, 3, 0)
	local shapes = Shapes.make("seismic", sk.radius, from, from + V3.new(0, -3, -FAR), E.Random.new(3), 400, sk)
	Fx.blade(rig, "seismic", shapes, HIT, "Hodrek", "w1", true)
	local keys = rig.dancing.keys
	keys.clip = { only = "QuakeCine", pitch = 0 }
	keys.plant = { 0.01, 12, keys.plant[3] }
	keys[#keys][1] = 12
	rig.dancing.stop = 12
	E.task.delay(HIT, Fx.burst, shapes, {}, "seismic", "Hodrek", "s1", true)
	E.task.delay(BOOM + 0.05, function() for _, s in shapes do if s.boom then o.smash({ { a = s.a, r = 21 } }) end end end)
	local function shot(t)
		local i = 1
		while i < #CAM - 1 and CAM[i + 1][1] <= t do i += 1 end
		local a, b, c, d = CAM[math.max(1, i - 1)], CAM[i], CAM[i + 1], CAM[math.min(#CAM, i + 2)]
		local h = c[1] - b[1]
		local u = math.clamp((t - b[1]) / h, 0, 1)
		local out = {}
		for k = 2, 8 do -- гладкая кривая через ключи, без перелётов
			local s0, s1, s2 = (b[k] - a[k]) / math.max(1e-3, b[1] - a[1]), (c[k] - b[k]) / h, (d[k] - c[k]) / math.max(1e-3, d[1] - c[1])
			local m1 = (s0 * s1 <= 0) and 0 or 2 * s0 * s1 / (s0 + s1)
			local m2 = (s1 * s2 <= 0) and 0 or 2 * s1 * s2 / (s1 + s2)
			out[k] = (1 + 2 * u) * (1 - u) ^ 2 * b[k] + u * (1 - u) ^ 2 * h * m1 + u * u * (3 - 2 * u) * c[k] + u * u * (u - 1) * h * m2
		end
		return V3.new(out[2], out[3], out[4]), V3.new(out[5], out[6], out[7]), out[8]
	end
	o.run(function(t)
		Fx.Cine.night(t < BOOM and 0.6 or math.max(0.22, 0.5 - 0.28 * (t - BOOM) / 1.7), 1, E.env.Color3.fromHex("171D22"))
		local e, a, fov = shot(t)
		o.cam.CFrame = CF.lookAt(o.base + e, o.base + a)
		o.cam.FieldOfView = fov
	end)
end
