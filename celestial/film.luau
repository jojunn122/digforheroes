-- СЦЕНА НА 10 СЕКУНД. Зовёт tests/film.luau: python3 tools/film.py Tolm cine папка/имя
-- Та же способность и те же эффекты, что в игре, но время растянуто: запись SunCine (2400 кадров в Blender, выпуск на кадре 1051), камера ключами отсюда.
local CAM = { -- секунда, где камера (вправо, вверх, назад), куда смотрит, угол обзора
	{ 0, -4.2, 2.0, -11, 0, 3.4, 0, 46 }, { 0.8, -3.6, 1.9, -11.6, 0, 3.6, 0, 47 }, { 1.5, -2.8, 1.7, -15, 0, 5.6, 0, 54 }, { 2.5, -1, 2.0, -27, 0, 8.6, 0, 60 }, { 3.25, -2.5, 2.6, -28, 0, 8.2, 0, 60 },
	{ 3.55, -7, 3.2, -15.5, 0.4, 5.2, 0, 60 }, { 3.9, -11, 3.6, -8.5, 0.6, 3.8, -0.5, 58 }, { 4.3, -12.5, 3.7, -5.5, 0, 3.6, -2, 60 }, { 4.42, -14.5, 4.3, -4, 0, 4, -6, 68 }, { 4.8, -24, 6.4, 3, 0, 5, -24, 64 }, { 5.3, -28, 7, 9, 0, 8, -42, 60 },
	{ 5.56, -30, 7.6, 13, 0, 12, -46, 64 }, { 6.6, -30, 9, 18, 0, 15, -48, 62 }, { 7.6, -18, 7, 15, 0, 8, -30, 60 }, { 8.6, -8.5, 4.6, 10, 0, 3.8, -6, 54 }, { 10, -6.4, 3.9, 9.4, 0, 3.5, -3, 50 },
}
local LINE = { { 0, 0.15 }, { 0.12, 0.80 }, { 0.24, 1.125 }, { 0.33, 1.33 }, { 0.42, 1.52 }, { 0.50, 1.9 }, { 0.62, 2.6 }, { 0.72, 3.22 }, { 0.75, 3.30 }, { 0.83, 3.45 }, { 0.93, 3.62 }, { 1.05, 3.90 }, { 1.11, 4.06 }, { 1.15, 4.16 }, { 1.18, 4.235 }, { 1.215, 4.305 }, { 1.25, 4.375 }, { 1.285, 4.43 }, { 1.34, 4.55 }, { 1.45, 4.95 }, { 1.60, 7.6 }, { 1.80, 8.5 }, { 2.1, 9.5 }, { 2.2, 10.2 } } -- как LINE в celestial/blender/clock.py
local function bend(a, b) -- отображение одного времени в другое
	return function(x)
		for i = 2, #LINE do
			local p, q = LINE[i - 1], LINE[i]
			if x <= q[a] or i == #LINE then
				return math.max(LINE[1][b], p[b] + (q[b] - p[b]) * (x - p[a]) / (q[a] - p[a]))
			end
		end
		return x
	end
end
return function(E, o)
	local V3, CF, S, Fx, rig = E.env.Vector3, E.CF, o.S, o.Fx, o.rig
	local Shapes, Clip, Bal = E.req(S.SkillShapes), E.req(S.AzureClip), E.req(S.Balance)
	Clip.add(require("./data/Cine"), { 3.95, 4.35, 5, 8 })
	Fx.Toll.warm()
	for _ = 1, 45 do o.tick(1 / 60) end
	local REL = 4.375
	Shapes.SunSpeed = 72 -- летит дольше: 1.1 секунды
	Fx.Toll.Sun.Cine = { map = bend(2, 1), back = bend(1, 2), slow = 2.4, lag = 0.06, storm = 46, nova = 0.72, stones = 0.9 }
	Fx.Toll.Sun.Dome = 1.95
	local sk = table.clone(Bal.HeroSkills.Tolm[4])
	local from = o.base + V3.new(0, 3, 0)
	local shapes = Shapes.make("celest", sk.radius, from, from + V3.new(0, -3, -76), E.Random.new(3), 102, sk)
	Fx.blade(rig, "celest", shapes, REL, "Tolm", "w4", true)
	local keys = rig.dancing.keys
	keys.clip = { only = "SunCine", pitch = 0 }
	keys[#keys][1] = 10.5
	rig.dancing.stop = 10.5
	E.task.delay(REL, Fx.burst, shapes, {}, "celest", "Tolm", "s4", true)
	for _, one in Shapes.strikes(shapes) do
		E.task.delay(REL + one.t + 0.03, function()
			local list = {}
			for _, s in one.shapes do
				if s.boom or s.line and s.line > 1 then table.insert(list, s.line and { a = s.a, b = s.b, r = 5 } or s) end -- под ногами пол цел
			end
			if list[1] then o.smash(list) end
		end)
	end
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
		Fx.Cine.night(0.8, 1, E.env.Color3.fromHex("020509"))
		local e, a, fov = shot(t)
		o.cam.CFrame = CF.lookAt(o.base + e, o.base + a)
		o.cam.FieldOfView = fov
	end)
end
