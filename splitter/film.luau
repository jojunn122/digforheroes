-- СЦЕНА НА 10 СЕКУНД. Зовёт tests/film.luau: SKILL2=1 python3 tools/film.py Hodrek cine папка/имя --fps 60 --ss 2
-- Та же способность и те же эффекты, что в игре, но время растянуто: запись SplitCine (2400 кадров в Blender), удар 4.083, трещина бежит до 5.0, плиты расходятся до 7.0, каньон до 8.5.
local HIT = 4.083
-- секунда, где камера (вправо, вверх, назад), куда смотрит, угол обзора. Удар в точке (0, 0, -11)
local CAM = {
	{ 0, 5.5, 2.2, -19, 0.2, 7.6, 0, 46 }, { 1.45, 4.6, 2.6, -15.5, 0.4, 8.0, 0, 42 }, -- 1: снизу спереди, медленно ближе
	{ 2.2, 9.5, 6.6, -9.5, 0.9, 7.6, -1.5, 46 }, { 2.75, 12.5, 9.5, -5.0, 0.8, 10.5, -1.5, 48 }, -- 2, 3: руки на древке, сфера сбоку
	{ 3.35, 11.5, 3.0, -12, 0, 10.0, 1, 56 }, { 3.85, 12.5, 2.2, -14, -0.5, 10.5, 1.5, 62 }, -- 4: снизу на замах
	{ 4.083, 17, 4.6, -13, 0, 4.4, -7, 60 }, { 4.3, 19, 6.0, -9, 0, 3.0, -12, 62 }, -- 5: удар
	{ 5.05, 34, 30, 12, 0, -2, -70, 66 }, { 6.1, 50, 64, 6, 0, -6, -86, 66 }, -- 6, 7: прочь вдоль трещины, потом сверху
	{ 7.2, 36, 78, 16, 0, -10, -78, 66 }, { 8.4, 6, 34, 34, 0, -2, -46, 64 }, { 10, 4.5, 15, 27, 0, 3.5, -40, 60 }, -- 8: за спину, каньон целиком
}
return function(E, o)
	local V3, CF, S, Fx, rig = E.env.Vector3, E.CF, o.S, o.Fx, o.rig
	local Shapes, Clip, Bal = E.req(S.SkillShapes), E.req(S.AzureClip), E.req(S.Balance)
	Clip.add(require("./data/Cine"), { 12, 13, 14, 15 })
	for _ = 1, 30 do o.tick(1 / 60) end
	local C = Fx.Splitter.Config
	-- плиты в сцене ждут дольше: каждую фазу видно отдельно
	C.Centre.wait, C.Near.wait, C.Fall = { 0.55, 0.7 }, { 1.35, 1.1 }, 40
	Fx.Splitter.Cine = { z = 1, quality = "CINEMATIC", form = { 1.9, 2.9 }, speed = 150, calm = 9, stay = 3, night = 0.66, dark = 7, web = 1.5, webLife = 1.2, webHold = 0.5, webSlow = 1.6, hold = 0, heave = 1.6, rest = 3.2, stones = 2.5, slow = 2.1, cracks = { 2.0, 2.3, 2.6, 2.9, 3.2, 3.5 } }
	local sk = table.clone(Bal.HeroSkills.Hodrek[2])
	local from = o.base + V3.new(0, 3, 0)
	local shapes = Shapes.make("splitter", sk.radius, from, from + V3.new(0, -3, -120), E.Random.new(3), nil, sk)
	Fx.blade(rig, "splitter", shapes, HIT, "Hodrek", "w2", true)
	local keys = rig.dancing.keys
	keys.clip = { only = "SplitCine", pitch = 0, staff = true }
	keys[#keys][1] = 12
	rig.dancing.stop = 12
	E.task.delay(HIT, Fx.burst, shapes, {}, "splitter", "Hodrek", "s2", true)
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
		Fx.Cine.night(0.62, 1, E.env.Color3.fromHex("171D22"))
		local e, a, fov = shot(t)
		o.cam.CFrame = CF.lookAt(o.base + e, o.base + a)
		o.cam.FieldOfView = fov
	end)
end
