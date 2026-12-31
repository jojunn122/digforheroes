-- МЕЧ TOLM. Общая мысль всех четырёх ударов: клинок уже прошёл, а мир понимает это на миг позже, и след вспыхивает
-- toll: с меча срывается огромный полумесяц, пашет землю и рассекает место удара крестом. breath: проскочил, за ним висит тонкая черта, потом она раскрывается и всё вдоль неё рассечено.
-- answer: вокруг втыкаются клинки, он ждёт и рубит кругом мечом во весь радиус. valley: меч до неба раскалывает землю, из раскола бьёт свет, он вырывает меч и добивает.
-- ВСЁ ОТ МЕЧА (владелец, 2026-12-31: «нормальная скилл-атака, а не воздухан»): разрезы, гигантский клинок и раскол земли. Вихрей нет.
-- ОДНО ДВИЖЕНИЕ (он же: «одним цельным кадром»): клинок из света (wield) горит на мече от замаха до конца удара, следующая часть начинается раньше, чем погасла прошлая.
-- Стоп-кадров и рисованных кадров тушью у Tolm нет: они рвали движение.
-- Только красный, голубой редкой искрой, огня нет (владелец, 2026-12-31). Шипов, чёрных разрезов в небе и пыли комками тоже нет: забраковал 2026-12-30.
-- Время берём из SkillShapes (Toll*, HushT, Answer*, Valley*), позы в Dances. Формы: FxTollMesh (saber, sabercore, tollcut), взмахи, купол, вихрь и песок в Scarlet.luau.
-- Молнии, сеть трещин, плиты пола и искра общие для всех четырёх: Dusk.luau.
return function(Fx, part, lib)
	local Toll = {}
	local kit, Forms, Light, Cine, Drop = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Swell = Fx.Swell
	local Dusk = require(script.Parent.Dusk)(Fx, lib, Swell) -- молнии, сеть трещин, плиты, искра
	local Scar = require(script.Parent.Scarlet)(Fx, lib, Swell, Dusk) -- взмахи, купол, вихрь, ударная волна, пыль
	local ground, flatDir, alive, lie = lib.ground, lib.flatDir, lib.alive, lib.lie
	local hold, when, ss, over = Swell.hold, Swell.when, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local CREAM, RED, DEEP, ICE = Scar.CREAM, Scar.RED, Scar.DEEP, Scar.ICE -- ICE: голубой, только редкой искрой
	local SAND, NIGHT = hex("E3C48C"), hex("1E070C")
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local LOW = kit.QUALITY < 1
	local rng = Random.new()
	local casts = {}

	local function few(n)
		return LOW and math.ceil(n * 0.4) or n
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function look(p, d)
		return CFrame.lookAt(p, p + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or UP)
	end
	-- плоскость кольца поперёк d
	local function across(p, d)
		return look(p, d) * ANG(PI / 2, 0, 0)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 1e4, 0)
	end
	-- точка на клинке в руке, far: сколько от кисти
	local function mouth(rig, far)
		local h = rig.frames.handR
		return h and (h * CF(0, 0, -(far or 3) * rig.scale)).Position or rig.frames.root.Position + V(0, 3, 0)
	end
	-- ПРИЗРАЧНЫЙ КЛИНОК: p рукоять, d куда смотрит остриё, y куда смотрит лезвие, l длина. seen 0..1
	local function saber(slim) -- slim: клинок до неба, уже и без гарды: у такого большого она закрыла бы героя
		local a, b = hold("duskblade1", Forms.solid("duskblade1") and CREAM or RED, NEON, 1), hold(slim and "tollcut1" or "sabercore1", CREAM, NEON, 1)
		return { a, b }, function(p, d, y, l, seen, hot)
			local z = -d
			local cf = CFrame.fromMatrix(p, y:Cross(z), y, z)
			local size = V(l * 0.8, l * 0.42 * (slim or 1), l)
			Forms.put(a, cf, V(l * 0.9, l * (slim and 0.36 or 0.52), l))
			Forms.put(b, cf, slim and V(l * 0.35, l * 0.045, l) or size)
			Forms.fade(a, 1 - seen)
			-- раскалился: по клинку разливается белый свет
			Forms.fade(b, 1 - (slim and 0.8 + 0.2 * (hot or 0) or 0.95 * math.clamp(hot or 0, 0, 1) ^ 2) * seen)
		end
	end
	-- искра: алая, каждая четвёртая белая, изредка голубая
	local function tint()
		local q = rng:NextNumber()
		return q < 0.07 and ICE or q < 0.3 and CREAM or RED
	end
	-- крупинки: светятся или из земли
	local function grit(p, v, size, life, lit)
		Forms.fling(lit and "needle" or "cobble" .. rng:NextInteger(1, 3), p, v, lit and V(size * 0.35, size * 0.35, size * 3) or size, lit and tint() or SAND,
			{ mat = lit and NEON or SMOOTH, g = lit and 10 or 60, life = life, cf = lit and v.Magnitude > 0.1 and look(p, v.Unit) or nil, spin = lit and 0.001 or 10, drag = lit and 2 or 0.6 })
	end
	local function boom(p, k, focus)
		Fx.addShake(0.42 * k, p)
		Fx.addGlow(0.26 * k, p)
		kit.light(p + V(0, 2, 0), RED, 30, 6 * k, 0.6)
		if focus then
			Cine.punch(3.4 * k)
		end
	end
	-- по лезвию от рукояти к острию пробегает свет: удар вот-вот сорвётся. at: когда, life: сколько бежит
	local function gleam(rig, at, life)
		local line = Light.line("solid", { bright = 1.8, z = 0.3 })
		Forms.act(life + 0.1, { line }, function(t)
			local h = rig.frames.handR
			if not alive(rig) or not h then
				return true
			end
			local a, b = math.clamp(t / life - 0.3, 0, 1), math.clamp(t / life, 0, 1)
			local k = rig.scale
			if b - a < 0.02 then
				Light.off(line)
			else
				Light.put(line, h * V(0, -0.55 * k, -(0.6 + 3 * a) * k), h * V(0, -0.55 * k, -(0.6 + 3 * b) * k), 0.05 * k, 0.24 * k, CREAM, 0.5, 0)
			end
		end, at)
	end
	-- ЗЕМЛЯ ОТРЫВАЕТСЯ, пока он заносит меч: куски пола всплывают вокруг и дрожат, а вместе с ударом их сдувает. r: как далеко, high: как высоко
	local function heave(c, life, n, r, high, size)
		local color, mat = kit.stuff(c.feet)
		local lens = flatDir(eye() - c.feet)
		local list, info = {}, {}
		for i = 1, few(n) do
			local o = round(i * 2.4 + 0.4)
			local near = ss(0.35, 0.85, o:Dot(lens)) -- между камерой и героем только мелочь у самой земли
			list[i] = hold((i % 3 == 0 and "cobble" or "flag") .. i % 3 + 1, Swell.shade(color), mat)
			info[i] = { o = o, r = r * (0.45 + 0.55 * (i * 0.618 % 1)), y = high * (0.35 + 0.65 * (i * 0.37 % 1)) * (1 - 0.8 * near), z = (size or 1.6) * rng:NextNumber(0.6, 1.25) * (1 - 0.5 * near), at = life * 0.5 * (i / n), w = rng:NextUnitVector() }
		end
		Forms.act(life + 0.55, list, function(t)
			local u = math.max(0, t - life)
			for i, h in ipairs(list) do
				local e = info[i]
				local up = ss(e.at, life * 0.95, t)
				local p = c.feet + e.o * (e.r + 40 * u) + V(0, 0.2 + e.y * up + 0.12 * math.sin(t * 40 + i) * up + 10 * u - 40 * u * u, 0)
				local z = e.z * ss(e.at, e.at + 0.12, t) * (1 - ss(0.3, 0.55, u)) + 0.001
				Forms.put(h, CF(p) * ANG(e.w.X * (0.6 * t + 7 * u), e.w.Y * 6, e.w.Z * (0.8 * t + 6 * u)), V(1.15, 0.55, 1) * z)
			end
		end)
	end
	-- ВОЛНА ПО НАСТОЯЩИМ БЛОКАМ: катится от места удара, блоки встают и ложатся. rows: на сколько блоков, high: высота в студах
	local function roll(g, rig, o)
		local lens = flatDir(eye() - g)
		local high, speed = o.high or 5, o.speed or 46
		Swell.run({
			at = g, rows = LOW and math.max(2, o.rows - 1) or o.rows, life = o.life or 0.95, rig = rig, tall = high * 1.6, calm = 1.4, deep = 44, quick = true, clear = true, pale = 0.35, rim = 0.4,
			move = function(col, t)
				local x = col.far - speed * t
				local w = x > 0 and 4 or 8
				local low = 1 - 0.85 * ss(0.1, 0.8, col.out:Dot(lens))
				local y = high * (0.75 + 0.5 * col.n) * math.exp(-(x / w) ^ 2) * low * (1 - 0.45 * ss(0, (o.rows + 0.5) * 6, col.far)) * (1 - ss(0.75, 1, t / (o.life or 0.95)))
				return y, -0.05 * y * (x > 0 and 1 or -0.6)
			end,
		})
	end
	-- ТОПНУЛ посреди замаха: пол просел, песок сдуло кольцом
	local function stomp(c, at, focus)
		when(at, function()
			if alive(c.rig) then
				Scar.dust(c.feet, 2, 11, 2.4, { life = 0.6 })
				roll(c.feet, c.rig, { rows = 2, high = 1.8, speed = 38, life = 0.55 })
				boom(c.feet, 0.5, focus)
			end
		end)
	end
	-- КЛИНОК ИЗ СВЕТА поверх меча: разгорается в замахе, растёт и бьёт вместе с рукой. from: когда, till: когда погас, long(t): длина в ростах
	local function wield(c, from, till, long, wide)
		local rig = c.rig
		local list, set = saber(wide or 0.8)
		Forms.act(till - from, list, function(t)
			local h = rig.frames.handR
			if not alive(rig) or not h then
				return true
			end
			local seen = ss(0, 0.16, t) * (1 - ss(till - from - 0.22, till - from, t))
			local l = long(t + from) * rig.scale * (0.35 + 0.65 * ss(0, 0.3, t))
			set((h * CF(0, 0, 0.12 * l)).Position, h.LookVector, h.UpVector, l, seen * 0.92, 0.6 + 0.4 * math.sin(t * 38))
		end, from)
		Dusk.arcs(math.min(till, from + 0.6) - from, 2, function(i)
			if not alive(rig) then
				return nil
			end
			return mouth(rig, rng:NextNumber(0.6, 1.8)), mouth(rig, rng:NextNumber(2.8, 5)) + rng:NextUnitVector() * (1 + 0.4 * i)
		end, { gap = 0.055, w = 1.2, wait = from })
	end
	-- где герой стоит сейчас: пол под ним мог провалиться, водоворот опускается вместе с ним
	local function under(rig, p)
		return function()
			return rig and alive(rig) and rig.feetAt or p
		end
	end
	-- мир на миг вспыхнул красным и плавно ушёл обратно в ночь. k: насколько темна ночь
	local function flash(k)
		Forms.act(0.34, {}, function(t)
			Cine.night(k, 1, NIGHT:Lerp(hex("E8707C"), ss(0, 0.04, t) * (1 - ss(0.05, 0.32, t)) * 0.8))
		end)
	end
	-- МОЛНИИ в землю вокруг p. n: сколько, r: до какого радиуса. Между камерой и героем их нет. Каждая пятая голубая и тоньше
	local function strike(p, g, n, r, o)
		o = o or {}
		local lens, a0 = flatDir(eye() - g), rng:NextNumber(0, TAU)
		for i = 1, few(n) do
			local d = round(a0 + (i + rng:NextNumber(-0.3, 0.3)) / few(n) * TAU)
			if not o.clear or d:Dot(lens) < 0.35 then
				local cold = i % 5 == 3
				Dusk.bolt(p, ground(g + d * r * rng:NextNumber(0.7, 1) + V(0, 3, 0)), { w = (o.w or 1) * (cold and 0.6 or 1), life = o.life or 0.34, wait = (o.wait or 0) + 0.025 * i, color = cold and ICE or RED })
			end
		end
	end
	-- ГЛЫБА лопнувшей земли: вылезла из пола, накренилась наружу, дрожит и оседает. Толстая и тупая, а не острая плита
	local function boulder(top, out, z, held, color, mat, wait)
		local h = hold("flag" .. rng:NextInteger(1, 3), Swell.shade(color), mat)
		local side, a0, wob = V(-out.Z, 0, out.X), rng:NextNumber(-0.5, 0.5), rng:NextNumber(0, 6)
		local size, tilt = V(rng:NextNumber(0.85, 1.15), rng:NextNumber(0.75, 1.1), rng:NextNumber(0.9, 1.2)) * z, rng:NextNumber(0.35, 0.7)
		Forms.act(held + 0.7, { h }, function(t)
			local up, fall = over(ss(0, 0.18, t)), ss(held, held + 0.65, t) ^ 2
			local p = top + out * (1.6 * up + 3 * fall) + V(0, z * (0.42 * up - 0.45) - z * 1.1 * fall, 0)
			local a = tilt * up + 0.03 * math.sin(t * 60 + wob) * math.exp(-t * 6) + 0.5 * fall
			Forms.put(h, (eye() - p).Magnitude < z + 7 and HIDE or CF(p) * CFrame.fromAxisAngle(side, -a) * ANG(0, a0, 0), size * (1 - 0.25 * fall))
		end, wait)
	end
	local READY, FIRE = {}, {}

	---------------------------------------------------------------------------
	-- SUNDOWN STAR. Меч волоком за спину, рывок снизу вверх: с клинка срывается огненное колесо из пяти лепестков, катится по воздуху,
	-- поджигает за собой дорогу и раскрывается взрывом-розой
	function READY.toll(c, shapes, wind, heroId, focus)
		local rig = c.rig
		-- искры с земли тянет к лезвию, пока он заносит меч
		local n = few(14)
		local list, info = {}, {}
		for i = 1, n do
			list[i] = hold("needle", i % 3 == 0 and CREAM or RED, NEON)
			local a = i * 2.4
			info[i] = { p = c.feet + round(a) * rng:NextNumber(3, 9) + V(0, rng:NextNumber(0.2, 1.2), 0), at = rng:NextNumber(0, 0.45), a = a }
		end
		Forms.act(wind, list, function(_, k)
			if not alive(rig) then
				return true
			end
			local m = mouth(rig, 2.9)
			for i, h in ipairs(list) do
				local e = info[i]
				local u = math.clamp((k - e.at) / 0.5, 0, 1)
				local q = u * u
				local p = e.p:Lerp(m, q) + V(0, math.sin(q * PI) * 1.6, 0) + round(e.a + 1.6) * math.sin(q * PI) * 1.4
				local d = m - p
				local w = 0.16 * math.sin(u * PI)
				Forms.put(h, d.Magnitude > 0.05 and look(p, d.Unit) or CF(p), V(w, w, 0.5 + 2.4 * u))
			end
		end)
		heave(c, wind, 11, 11, 6, 1.9)
		gleam(rig, wind * 0.62, wind * 0.3)
		stomp(c, wind * S.TollStomp.toll, focus)
		wield(c, wind * 0.28, wind + 0.42, function(t)
			return 6 + 3.5 * ss(wind * 0.6, wind, t)
		end)
		-- меч волочится по полу: из-под острия бьют искры и остаётся борозда
		for i = 1, few(9) do
			when(wind * (0.3 + 0.06 * i), function()
				if alive(rig) then
					local p = ground(mouth(rig, 3.2))
					grit(p + V(0, 0.2, 0), (flatDir(p - c.feet) + V(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0.5, 1.2), rng:NextNumber(-0.5, 0.5))) * rng:NextNumber(10, 20), 0.4, 0.4, true)
				end
			end)
		end
		-- на острие растёт искра, а по земле к нему стягивается алая волна
		Dusk.spark(function()
			return alive(rig) and mouth(rig, 3.9) or nil
		end, 5.4, wind + 0.1, { hold = wind - 0.04 })
		Scar.shock(c.feet, 12, 3, { life = wind * 0.55, wait = wind * 0.42, high = 0.8, dir = -1 })
		if focus then
			Cine.night(0.64, wind + 1.9, NIGHT)
			Cine.hold(-8, wind)
		end
	end
	function FIRE.toll(shapes, c, heroId, focus)
		local s, last = shapes[1], shapes[#shapes]
		local a, d, far, R = s.a, s.d, s.far, s.r
		local fly = S.tollFly(far)
		local steep = d.Y < -0.75
		-- почти вровень с полом колесо идёт чуть выше, чтобы не тонуть в нём
		local lift = V(0, steep and 0 or 2.4 * (1 - math.min(1, math.abs(d.Y) * 1.6)), 0)
		local start = c and alive(c.rig) and mouth(c.rig, 3) or a
		local function at(u)
			return (a + d * (steep and 1 or 3)):Lerp(last.a, u) + lift
		end
		-- ПОЛУМЕСЯЦ сорвался с клинка: лежит наискосок горбом вперёд, растёт на лету. Долетел и не пропал: проходит насквозь, расходится на всю ширину удара и тает
		local W = last.r
		local tilt = steep and 0 or 0.42
		local frame = look(Vector3.zero, d) * ANG(-PI / 2, 0, 0) * ANG(0, tilt, 0) -- +Y летит вперёд
		local function spot(t)
			local p = at(math.clamp(t / fly, 0, 1))
			return p:Lerp(start, (1 - ss(0, 0.1, t)) * 0.8)
		end
		local size = R * 1.75
		local mesh = Forms.solid("duskfang1")
		local list = { Light.board("glow", { bright = 1.6, z = 0.6 }) }
		local blades = {}
		for i = 1, (LOW or not mesh) and 2 or 4 do -- первый сам полумесяц, за ним его темнеющие следы
			blades[i] = hold("duskfang1", not mesh and RED or i == 1 and Color3.new(1, 1, 1) or hex("8A1626"), NEON)
			table.insert(list, blades[i])
		end
		local LAST = 0.34
		Forms.act(fly + LAST, list, function(t)
			local q = math.max(0, t - fly)
			local k = q / LAST
			local z = (size * (0.45 + 0.55 * over(ss(0, 0.2, t))) + (W * 1.05 - size) * ss(0, 0.5, k))
			local p = spot(t) + d * W * 0.5 * (1 - (1 - k) ^ 2) * (steep and 0 or 1)
			Light.show(list[1], p, z * 3, RED, 0.35 + 0.65 * k)
			for i, h in blades do
				local lag = i - 1
				local e = z * (1 - 0.07 * lag)
				Forms.put(h, CF(p - d * lag * R * (0.3 + 0.5 * k)) * frame * CF(0, -e * 0.62, 0), V(e, e * 0.8, e * 1.5 * (1 - 0.8 * k)))
				Forms.fade(h, math.min(1, lag * 0.2 + ss(0.45, 1, k)))
			end
		end)
		Dusk.arcs(fly, 3, function(i, t)
			local o = frame.RightVector * (i - 2) * size * rng:NextNumber(0.6, 1)
			return spot(t) + o, spot(math.max(0, t - rng:NextNumber(0.06, 0.14))) + o * 0.7
		end, { gap = 0.045, w = 1 })
		-- земля под ним рассечена: из борозды до самого удара бьёт свет
		if not steep and math.abs(d.Y) < 0.45 and c then
			local g0 = c.feet + flatDir(d) * 5
			Scar.wall(g0, ground(at(1)), 3.2, fly + 0.6, { wide = 1.3, run = fly * 1.6, hold = 0.45 })
		end
		-- по краям остаются две горящие черты, с полумесяца в них бьют молнии, с блоков срывает камни
		local n = LOW and 4 or 8
		local was
		for i = 1, n do
			local u = (i - 0.5) / n
			local p = at(u)
			when(fly * u, function()
				local g = ground(p)
				if math.abs(g.Y - p.Y) > R + 6 then
					was = nil
					return
				end
				local side = V(-flatDir(d).Z, 0, flatDir(d).X)
				local color, mat = kit.stuff(g)
				if was and not steep and math.abs(was.Y - g.Y) < 4 then
					local a, b = lie(was, 1.3), lie(g, 1.3)
					for _, k in { -1, 1 } do
						local hot = Light.line("solid", { bright = 1.5 })
						local o = side * k * R * 0.42 + V(0, 0.25, 0)
						Forms.act(0.9, { hot }, function(_, q)
							Light.put(hot, a.p + o, b.p + o, 0.6 * (1 - q), 0.6 * (1 - q), q < 0.3 and CREAM or RED, math.min(1, q * 1.4))
						end)
					end
				end
				was = g
				local k = i % 2 == 0 and 1 or -1
				if not steep and (eye() - p).Magnitude > 17 then
					Dusk.bolt(p, g + side * k * R * rng:NextNumber(0.8, 1.05), { w = 1, life = 0.24, color = i % 4 == 2 and ICE or RED })
				end
				if not LOW then
					Forms.fling("cobble" .. rng:NextInteger(1, 3), g + side * k * R * 0.5, side * k * rng:NextNumber(6, 12) + V(0, rng:NextNumber(16, 30), 0), rng:NextNumber(0.7, 1.5), Swell.shade(color), { mat = mat, floor = g.Y + 0.2 })
				end
			end)
		end
		for i = 1, few(10) do
			local o = round(i * 2.4) * R * 0.8
			grit(start + frame * V(o.X, o.Z, 0), d * rng:NextNumber(80, 150), rng:NextNumber(0.35, 0.6), rng:NextNumber(0.18, 0.32), true)
		end
		-- взмах: след клинка снизу вверх, песок сдуло назад
		if c and alive(c.rig) then
			Light.flare(start, 6.5, RED, 0.2)
			-- взмах снизу вверх: плоскость почти стоит, поэтому со спины видна вся дуга
			local k = c.rig.scale
			Scar.slash(look(c.feet + V(0, 3.4 * k, 0) + flatDir(d) * 2.4 * k, d) * ANG(0.1, 0, 1.15), 6.6 * k, 0.4, { sweep = 3.4 })
			Scar.shock(c.feet, 2, 12, { life = 0.5, high = 1 })
			Scar.dust(c.feet, 2.5, 15, 3.4, { life = 0.75 })
			roll(c.feet, c.rig, { rows = 2, high = 2.4, speed = 44, life = 0.6 })
		end
		boom(a, 0.9, focus)
		if focus then
			Cine.hold(8, fly + 0.65) -- полумесяц большой: обзор шире
		end
		-- УДАР: место рассечено крестом, из земли по обоим разрезам бьёт свет, волна по земле, из середины бьют молнии. Рисунок не шире самого удара
		when(fly + 0.02, function()
			local p = at(1)
			-- удар ушёл в землю: рисуем его там, где он вошёл, иначе всё останется под блоками
			local top = c and c.feet.Y or a.Y - 3
			local deep = steep and 1 or 4
			if d.Y < -0.2 and p.Y < top - deep then
				p = at(math.clamp((at(0).Y - top + deep) / math.max(0.1, at(0).Y - p.Y), 0.05, 1))
			end
			local g = steep and V(p.X, top, p.Z) or ground(p)
			local near = math.abs(g.Y - p.Y) < R * 2.2
			local back = -flatDir(eye() - p)
			Light.flare(p, 15, RED, 0.45)
			local lens = eye() - p
			lens = lens.Magnitude > 1 and lens.Unit or -d
			if not near then -- попал в воздухе: крест смотрит на игрока
				for i, e in { 0.75, -0.75 } do
					Scar.cut(look(p, -lens) * ANG(0, 0, e), W * 0.95, 0.6, { wait = 0.05 * (i - 1) })
				end
				Scar.shock(across(p, d), R * 0.6, W * 1.1, { life = 0.6, high = 0.8 })
			else
				local color, mat = kit.stuff(g)
				-- чем ближе к герою, тем дальше за него встаёт купол: иначе ленты закрыли бы его
				local feet = c and c.feet or a
				local close = 1 - ss(W * 0.6, W * 1.5, V(g.X - feet.X, 0, g.Z - feet.Z).Magnitude)
				local heart = g + back * W * 1.0 * close
				heart = V(heart.X, math.max(heart.Y, math.min(p.Y, top + 1)), heart.Z) -- не ниже края ямы
				local mid = heart + V(0, W * 0.4, 0)
				-- два разреза крестом по земле, над ними два в воздухе: один пришёл с полумесяцем, второй следом
				local f0 = flatDir(d)
				for i, e in steep and { 0.5, 1.55, 2.6 } or { 0.72, -0.72 } do
					local way = ANG(0, e, 0) * f0
					local tall = W * (steep and 0.35 or 0.85)
					if steep then -- бьёт под себя: лучи идут от героя наружу, он сам виден
						local u = under(c and c.rig, g)
						for _, sgn in { -1, 1 } do
							Scar.wall(function()
								return u() + way * sgn * 3.5, u() + way * sgn * W
							end, nil, tall, 0.8, { wide = 1.8, wait = 0.04 * i })
						end
					else
						Scar.wall(heart - way * W, heart + way * W, tall, 0.85, { wide = 2.6, run = 0.09, wait = 0.06 * (i - 1) })
						Scar.cut(look(mid - f0 * i, f0) * ANG(0.2, 0, i == 1 and 0.6 or -0.6), W * 1.5, 0.6, { wide = 1.3, wait = 0.06 * (i - 1), fly = f0 * 7 })
						Scar.cut(look(mid + f0 * i * 2, f0) * ANG(0.2, 0, i == 1 and 0.12 or -1.15) * CF(0, W * (i == 1 and -0.3 or 0.25), 0), W * 1.25, 0.5, { wait = 0.14 + 0.06 * i, fly = f0 * 7 })
					end
				end
				strike(mid + V(0, 1.5, 0), g, 7, W * 1.05, { w = 1.1, life = 0.4, wait = 0.05, clear = close > 0.2 })
				Scar.shock(g, R * 0.5, W * 1.15, { life = 0.62 })
				Scar.dust(g, R, W * 1.6, 5, { life = 0.95, tilt = 0.16 })
				-- второй такт: по земле пробежала горящая сеть, и пол разлетается плитами ровно по ней
				local turn = rng:NextNumber(0, 6)
				when(steep and 0.3 or 0, function() -- бьёт под себя: сначала пол провалился, потом сеть загорелась уже на дне
					Scar.ember(steep and ground(g + V(0, 2, 0)) or g, W * 1.1, 1.7, turn)
				end)
				roll(g, c and c.rig, { rows = 6, high = 11, life = 1.25 })
				Dusk.tiles(g, W * 1.1, { turn = turn, lift = steep and 4 or 11, hang = 0.24, wait = 0.1, out = steep and 5 or 3, hero = steep and c and c.feet or nil })
				Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(30), r = R, speed = 58, size = 3.7, slab = 0.2, open = true })
				-- последнее: по воронке ещё полсекунды перескакивают молнии
				Dusk.arcs(0.75, 3, function(_, t)
					if t < 0.3 then
						return nil
					end
					local a1 = rng:NextNumber(0, TAU)
					local p1, p2 = g + round(a1) * W * 0.8, g + round(a1 + rng:NextNumber(0.7, 1.6)) * W * rng:NextNumber(0.5, 0.95)
					return p1 + V(0, 0.8, 0), p2 + V(0, rng:NextNumber(1, 4), 0)
				end, { gap = 0.07, w = 0.9 })
			end
			for i = 1, few(14) do
				grit(p, (rng:NextUnitVector() + d * 0.4 + UP * 0.4) * rng:NextNumber(30, 64), rng:NextNumber(0.35, 0.65), rng:NextNumber(0.35, 0.6), true)
			end
			Fx.heroSound(heroId, "h1", p)
			boom(p, 1.7, focus)
		end)
	end

	---------------------------------------------------------------------------
	-- AFTERGLOW, по ролику владельца (2026-12-31). На мече вспыхнула энергия, герой сжался и копит её у бока. Рванул вперёд с заряженным мечом. Встал, всё погасло на миг,
	-- и один широкий взмах вокруг себя: чёрная окантовка, мир вспыхнул красным, перед ним рвётся белый полумесяц. На земле остаётся чёрный след
	function READY.breath(c, shapes, wind, heroId, focus)
		local rig = c.rig
		-- воздух замирает: кольцо у ног сжимается, песок полосами ползёт к нему
		local base = lie(c.feet, wind + 0.1)
		local ring = Light.hoop("solid", { bright = 1.4 })
		Forms.act(wind, { ring }, function(_, k)
			Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), 9.5 * (1 - k * k) + 0.6, 0.12 + 0.26 * k, RED, 0.8 - 0.6 * k)
		end)
		for i = 1, few(8) do
			local o = round(i / few(8) * TAU)
			Scar.wisp(c.feet + o * 10 + V(0, 0.5, 0), ANG(0, 0.7, 0) * o * -17, 1.5, wind * 0.75, 0.03 * i)
		end
		heave(c, wind, 11, 10, 4.5, 1.9)
		stomp(c, wind * S.TollStomp.breath, focus)
		local HIT = wind + S.HushT
		wield(c, HIT - 0.05, HIT + 0.4, function(t)
			return 5 + 5 * ss(HIT - 0.05, HIT + 0.03, t)
		end)
		-- сначала энергия горит на вытянутом мече, потом он прячет её у бока и проносит через весь рывок
		local coil = wind * S.TollStomp.breath
		Scar.blaze(function(i)
			if not alive(rig) then
				return nil
			end
			return mouth(rig, 1.4 + 0.8 * i), mouth(rig, 4) - mouth(rig, 1)
		end, 2.2, wind * 0.08, coil + 0.06)
		Scar.blaze(function(i, t)
			if not alive(rig) then
				return nil
			end
			return mouth(rig, 0.2 + 0.55 * i) + round(t * 9 + i * 1.6) * 0.5, mouth(rig, 4) - mouth(rig, 1)
		end, 3.4, coil, HIT - 0.07)
		-- пока копит, от ног по земле бегут кольца
		for i = 0, 2 do
			Scar.shock(c.feet, 1.5, 7 + 2 * i, { life = 0.34, wait = coil + (wind - coil) * 0.3 * i, high = 0.6 })
		end
		Scar.shock(c.feet, 13, 3, { life = wind * 0.6, wait = wind * 0.3, high = 0.8, dir = -1 })
		if focus then
			Cine.night(0.66, wind + S.HushT + 1.5, NIGHT)
			Cine.hold(-9, wind)
		end
	end
	function FIRE.breath(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, R = c and c.rig, s.d, s.r
		local from = s.a
		local run = math.max(0.08, (s.b - s.a).Magnitude / 140)
		local q = S.HushT
		local steep = d.Y < -0.6
		-- рванулся: песок сдуло волной и полосами назад, в воздухе остались его красные силуэты
		local foot = c and c.feet or ground(from)
		Scar.dust(foot, 2.5, 17, 4, { life = 0.8 })
		Scar.shock(foot, 2, 13, { life = 0.5, high = 1 })
		roll(foot, rig, { rows = 2, high = 2.4, speed = 44, life = 0.6 })
		for i = 1, LOW and 1 or 2 do
			when(0.012 + run * 0.4 * i, function()
				if rig and alive(rig) then
					Scar.ghost(rig, q + 0.1 - run * 0.4 * i, d, i / 2)
				end
			end)
		end
		for i = -2, 2 do
			Scar.wisp(foot + V(0, 0.8, 0), ANG(0, i * 0.34, 0) * flatDir(d) * -rng:NextNumber(20, 32) + V(0, 3, 0), 2.4, 0.6)
		end
		-- за рывком тянется алый след заряженного меча и тает раньше удара. Песчинки застыли в воздухе
		local function path()
			if not rig or not alive(rig) then
				return s.b
			end
			local far = (rig.frames.root * V(0, 3 * rig.scale, 0) - from):Dot(d)
			return far > 4 and from + d * far or s.b
		end
		local fr = look(Vector3.zero, d)
		local a0, b0 = from, nil
		local all, grains, info = { Light.line("solid", { bright = 1.6 }), Light.line("glow", { bright = 1.4 }) }, {}, {}
		for i = 1, few(14) do
			grains[i] = hold("cobble" .. i % 3 + 1, i % 4 == 0 and RED or SAND, i % 4 == 0 and NEON or SMOOTH)
			info[i] = { u = (i + rng:NextNumber(-0.4, 0.4)) / few(14), o = fr * V(rng:NextNumber(-1, 1) * R * 0.75, rng:NextNumber(-0.7, 0.9) * R * 0.7, 0), z = rng:NextNumber(0.2, 0.5), w = rng:NextUnitVector() }
			table.insert(all, grains[i])
		end
		Forms.act(q + 0.55, all, function(t)
			b0 = t < q and path() or b0 or path()
			local len = (b0 - a0).Magnitude
			local gone = ss(run, q * 0.95, t)
			local near = a0:Lerp(b0, math.max(gone * 0.9, math.clamp(1 - ((eye() - b0).Magnitude - 9) / math.max(1, len), 0, 0.7)))
			Light.put(all[1], near, b0, 0.05, 0.8 * (1 - gone), CREAM, 0.6, 0.05 + 0.95 * gone)
			Light.put(all[2], near, b0, 1, 5 * (1 - 0.6 * gone), RED, 0.9, 0.3 + 0.7 * gone)
			for i, h in ipairs(grains) do
				local e = info[i]
				local seen = ss(e.u * run, e.u * run + 0.05, t)
				local u = math.max(0, t - q - (1 - e.u) * 0.08)
				local out = e.o.Magnitude > 0.05 and e.o.Unit or UP
				local p = a0 + d * len * e.u + e.o + out * 30 * u * math.exp(-u * 2) + V(0, u > 0 and 6 * u - 34 * u * u or 0, 0)
				local z = e.z * seen * (1 - ss(0.3, 0.52, u)) + 0.001
				Forms.put(h, CF(p) * ANG(e.w.X * 6 + u * 9, e.w.Y * 6, u * 7), Vector3.one * z)
			end
		end)
		boom(from, 0.5, focus)
		-- ВЗМАХ
		when(q, function()
			local b = path()
			local len = (b - a0).Magnitude
			local B = shapes[#shapes].r
			local g = ground(b + V(0, 1, 0))
			local f = steep and c and c.dir or flatDir(d)
			local side = V(-f.Z, 0, f.X)
			local foot = under(rig, g)
			local k = rig and rig.scale or 1
			-- мир на миг красный, потом цвет плавно уходит в ночь
			if focus then
				Cine.hold(10, 0.8)
				flash(0.66)
			end
			Scar.sweep(function()
				return foot() + V(0, 2.7 * k, 0)
			end, f, B * 0.98, 0.62, { tilt = 0.12 })
			-- перед ним рвётся полумесяц. Бьёт под себя: кольцом вокруг
			Scar.rend(foot, f, B * (steep and 0.6 or 0.86), steep and TAU * 0.94 or 2.5, steep and 4 or 11, 0.82, { wait = 0.07, band = not steep })
			Scar.soot(foot, f, B * 0.8, 1.9)
			-- тот же взмах догоняет дорогу рывка: земля вдоль неё раскрывается и выворачивает глыбы
			if not steep then
				Scar.wall(g - f * 4, ground(a0 + V(0, 1, 0)), R * 0.9, 0.7, { wide = 2, run = 0.12, wait = 0.05 })
				for i = 1, LOW and 3 or 6 do
					local spot = ground(a0 + d * len * (i - 0.3) / (LOW and 3 or 6))
					local color, mat = kit.stuff(spot)
					for _, sgn in { -1, 1 } do
						boulder(spot + side * sgn * R * rng:NextNumber(0.8, 1), side * sgn, rng:NextNumber(3.4, 5.4), 0.5, color, mat, 0.1 - 0.012 * i)
					end
				end
			end
			when(0.07, function()
				local turn = rng:NextNumber(0, 6)
				Scar.ember(foot, B * 1.05, 1.5, turn)
				roll(g, rig, { rows = 6, high = 8.5, life = 1.1 })
				Scar.dust(g, 5, B * 1.7, 5.5, { life = 1, tilt = 0.18 })
				Scar.shock(g, 5, B * 1.35, { life = 0.6 })
				strike(g + f * B * 0.7 + V(0, 3, 0), g + f * B * 0.4, 5, B * 0.9, { w = 1, life = 0.36, clear = true })
				Dusk.tiles(g, B * 1.1, { turn = turn, lift = steep and 4 or 9, hang = 0.28, out = 5, hero = rig and alive(rig) and g or nil })
				local color, mat = kit.stuff(g)
				Swell.rocks(g + V(0, 0.4, 0) + f * 5, color, mat, { n = few(20), r = 5, speed = 52, size = 2.9, slab = 0.35, open = true })
				-- белые искры разлетаются далеко вперёд и ещё светятся, когда всё погасло
				for i = 1, few(18) do
					local o = (f * rng:NextNumber(0.5, 1.2) + side * rng:NextNumber(-1, 1) + UP * rng:NextNumber(0.1, 0.6)).Unit
					grit(foot() + f * B * 0.7 + V(0, 2.5, 0), o * rng:NextNumber(18, 58), rng:NextNumber(0.35, 0.7), rng:NextNumber(0.5, 1), true)
				end
				boom(g + f * B * 0.6, 1.9, focus)
			end)
			Fx.heroSound(heroId, "h2", b)
			boom(b, 0.9, focus)
		end)
	end

	---------------------------------------------------------------------------
	-- STILL BLADE
	function READY.answer(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local base = lie(c.feet, wind + 3)
		c.base = base
		local r0, l0 = 6.6 * k, 13 * k
		local over_ = wind + S.AnswerAt
		local R = shapes[1].r
		heave(c, over_, 12, 12, 5, 1.8)
		stomp(c, wind * S.TollStomp.answer, focus)
		-- клинки падают с неба и втыкаются вокруг него. В ответе ложатся плашмя и уходят наружу одним оборотом
		local M = LOW and 5 or 8
		local all, sets = {}, {}
		for i = 1, M do
			local list, set = saber()
			sets[i] = set
			table.insert(all, list[1])
			table.insert(all, list[2])
		end
		c.ring = 0 -- дрожь клинков от удара по ним
		local tops = {} -- верх каждого клинка: между ними скачут разряды
		-- из-под ног к клинкам ползёт горящая сеть: чем ближе ответ, тем она горячее. Пол потом разлетится ровно по ней
		c.turn = rng:NextNumber(0, 6)
		-- меч горит всю стойку, а в ответе вырастает во весь радиус: этим клинком он и рубит кругом
		wield(c, wind * 0.4, over_ + 0.5, function(t)
			return 5.5 + (R * 1.02 / rig.scale - 5.5) * ss(over_ - 0.14, over_ + 0.03, t)
		end, 0.55)
		Dusk.web(c.feet, R * 0.95, { red = true, life = over_ - wind * 0.5, run = S.AnswerAt * 0.8, turn = c.turn, wait = wind * 0.5, base = base, hot = function(t)
			return math.max(c.ring, 0.25 + 0.75 * ss(0.1, over_ - wind * 0.5, t))
		end })
		Dusk.arcs(over_, 4, function(_, t)
			if not alive(rig) or t < wind then
				return nil
			end
			local i = rng:NextInteger(1, M)
			return tops[i], tops[i % M + 1]
		end, { gap = 0.1, w = 1.2 })
		Forms.act(over_ + 0.42, all, function(t, _, dt)
			if t < over_ and not alive(rig) then
				return true
			end
			c.ring = math.max(0, c.ring - dt * 3)
			local out = math.max(0, t - over_)
			local q = 1 - (1 - math.min(1, out / 0.42)) ^ 3
			local flat = ss(0, 0.07, out)
			local tense = ss(over_ - 0.3, over_, t)
			local l = l0 * (1 + 0.55 * q)
			for i = 1, M do
				local from = wind * 0.1 + wind * 0.45 * (i - 1) / M
				local fall = 1 - ss(from, from + wind * 0.45, t)
				local a = i / M * TAU + 0.35 * t + 2.6 * q
				local o = round(a)
				local side = V(-o.Z, 0, o.X)
				local lean = o * (0.16 - 0.1 * tense) + side * (0.05 * tense + 0.12 * c.ring) * math.sin(t * 90 + i)
				local down = (-UP + lean):Lerp(o * 0.8 + side * 0.6, flat).Unit
				local y = (side - down * side:Dot(down)).Unit
				local grip = base.p + o * (r0 + (R * 1.05 - r0) * q) + V(0, (l * 0.86 + fall * fall * 16 * k) * (1 - flat) + 3 * flat, 0)
				local face = o:Dot(flatDir(eye() - base.p))
				local near = (eye() - grip).Magnitude < 7 and 0 or 1 - (1 - flat) * ss(0.72, 0.93, face) - flat * ss(0.15, 0.6, face) -- у самой камеры и прямо перед героем клинок гаснет: его видно
				tops[i] = grip - down * 0.6
				sets[i](grip, down, y, l, (1 - fall) * (1 - q ^ 2) * near, math.max(tense * 0.6, c.ring) * (1 - flat))
			end
		end)
		when(wind, function()
			if not alive(rig) then
				return
			end
			Fx.heroSound(heroId, "g3", base.p)
			Scar.shock(base.p, r0 * 0.4, r0 * 1.7, { life = 0.5, high = 0.8 })
			-- вбил меч: пол просел, песок сдуло волной
			Scar.dust(base.p, 2.5, r0 * 2.3, 3.6, { life = 0.85, tilt = 0.12 })
			roll(base.p, rig, { rows = 2, high = 2.8, speed = 40, life = 0.7 })
			boom(base.p, 0.8, focus)
			-- одна золотая точка перед ним и дрожащий круг вокруг неё: он ждёт удара
			local dot, halo = Light.board("star", { bright = 1.6 }), Light.hoop("solid", { bright = 1.5 })
			Forms.act(S.AnswerAt, { dot, halo }, function(t, q)
				if not alive(rig) then
					return true
				end
				local seen = ss(0, 0.08, t) * (1 - ss(0.9, 1, q))
				local p = base.p + c.dir * r0 * 0.86 + V(0, 3.5 * k, 0)
				local beat = math.abs(math.sin(t * 9))
				Light.show(dot, p, (1.3 + 0.5 * beat) * k * seen + 0.01, RED, 1 - seen)
				Light.putHoop(halo, across(p, c.dir), (0.8 + 1.1 * ((t * 2.4) % 1)) * k + 0.05 * math.sin(t * 85), 0.1 * seen + 0.01, RED, 1 - seen * (1 - (t * 2.4) % 1))
			end)
		end)
		-- тишина: пыль вокруг повисла, тонкое кольцо дрожит на полу
		local n = few(12)
		local dust, info = {}, {}
		for i = 1, n do
			dust[i] = hold("cobble" .. i % 3 + 1, i % 5 == 0 and RED or SAND, i % 5 == 0 and NEON or SMOOTH)
			info[i] = { d = round(i * 2.4), r = r0 * rng:NextNumber(1.15, 2.1), y = rng:NextNumber(0.6, 6.5), z = rng:NextNumber(0.14, 0.4), a = i }
		end
		local ring = Light.hoop("solid", { bright = 1.4 })
		table.insert(dust, ring)
		Forms.act(over_ + 0.5 - wind * 0.6, dust, function(t)
			t += wind * 0.6
			if not alive(rig) then
				return true
			end
			local out = math.max(0, t - over_)
			local rise = ss(wind * 0.6, wind + 0.15, t)
			for i = 1, n do
				local e = info[i]
				local p = base.p + e.d * (e.r + 46 * out) + V(0, e.y * rise + 5 * out, 0)
				local z = e.z * rise * (1 - ss(0.2, 0.45, out)) + 0.001
				if (eye() - p).Magnitude < 5 then
					z = 0.001
				end
				Forms.put(dust[i], CF(p) * ANG(e.a, e.a * 2 + out * 9, out * 6), Vector3.one * z)
			end
			local tense = ss(wind, over_, t)
			if out > 0 then
				Light.off(ring)
			else
				Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), r0 * (1.75 - 0.6 * tense) + 0.1 * math.sin(t * 80) * tense, 0.06 + 0.12 * tense, RED, 0.7 - 0.55 * tense)
			end
		end, wind * 0.6)
		if focus then
			Cine.night(0.66, over_ + 1.6, NIGHT)
			Cine.hold(-9, over_ - 0.02)
		end
	end
	function FIRE.answer(shapes, c, heroId, focus)
		local s, wave = shapes[1], shapes[2]
		local q = S.AnswerAt
		when(q, function()
			local g = c and c.base and c.base.p or ground(s.a)
			local color, mat = kit.stuff(g)
			local loud = c and c.answered -- его ударили: ответ громче, вторая стена огня и столбы за спиной
			local base = lie(g, 1.4)
			local lens = flatDir(eye() - g)
			-- КРУГОВОЙ УДАР: волна мазками по земле, следом вторая навстречу. Выше пояса взмахов между камерой и героем нет, поэтому он виден
			Scar.shock(g, 4, s.r * 1.08, { life = 0.62, high = 1.6 })
			Scar.shock(g, 2, wave.r, { life = 0.7, wait = S.AnswerLag, high = 2, dir = -1 })
			Scar.dust(g, s.r * 0.5, wave.r * 1.15, 6, { life = 1.05, tilt = 0.2 })
			local root = under(c and c.rig, g)
			-- за клинком по кругу идёт его след: два полумесяца почти плашмя, второй ниже и чуть позже
			for i = 1, 2 do
				local tip = CFrame.fromAxisAngle(V(lens.Z, 0, -lens.X), 0.16) -- край у камеры ниже: лицо открыто
				Scar.slash(function()
					return CF(root() + V(0, 3.4 - 1.5 * i, 0)) * tip * ANG(-PI / 2, 0, 0) * ANG(0, 0, i * PI + math.atan2(lens.X, lens.Z))
				end, s.r * (1.1 - 0.16 * i), 0.62, { sweep = 6.4, wait = 0.05 * (i - 1), flat = 1, thick = 0.7 })
			end
			-- клинки кольца прорезали землю от него наружу: из каждого раскола бьёт свет, по кругу, вслед за мечом. Ближе к камере ниже
			local M = LOW and 6 or 10
			local a0 = math.atan2(-lens.X, -lens.Z)
			for i = 1, M do
				local a = a0 + (i - 0.5) / M * TAU
				local o = V(math.sin(a), 0, math.cos(a))
				local low = ss(0, 0.8, o:Dot(lens))
				Scar.wall(function()
					local p = root()
					return p + o * s.r * 0.38, p + o * s.r * (1.1 + 0.25 * (i % 2))
				end, nil, (loud and 13 or 9.5) * (1 - 0.8 * low), 0.85, { wide = 2, wait = 0.022 * i, run = 0.12, rays = 2 })
			end
			-- за спиной полукругом выворачивает глыбы. Перед ним пусто: ноги видно
			local petals = LOW and 7 or 13
			for i = 1, petals do
				local o = round((i + 0.3 * (i % 2)) / petals * TAU)
				if o:Dot(lens) < -0.05 then
					local pg = ground(g + o * s.r * 0.8 + V(0, 2, 0))
					if math.abs(pg.Y - g.Y) > 9 then
						pg = V(pg.X, g.Y, pg.Z)
					end
					boulder(pg, o, rng:NextNumber(4, 6.4) * (loud and 1.2 or 1), 0.55, color, mat, 0.04 + 0.02 * (i % 3))
				end
			end
			-- из-под ног по всему кругу бьют молнии, над героем встаёт искра
			strike(g + V(0, 3, 0), g, 9, s.r * 1.05, { w = 0.9, life = 0.38, clear = true })
			Scar.ember(under(c and c.rig, g), s.r * 1.05, 1.7, c and c.turn)
			roll(g, c and c.rig, { rows = LOW and 4 or 6, high = loud and 14 or 12, speed = 52, life = 1.35 })
			if focus then
				Cine.hold(9, 0.9)
			end
			-- пол разлетается плитами по горящей сети, плиты висят и только потом падают
			Dusk.tiles(g, s.r * 1.05, { turn = c and c.turn, lift = loud and 14 or 11, hang = loud and 0.45 or 0.28, run = 0.16, out = 4, hero = g })
			for i = 1, few(5) do
				local o = round(i / few(5) * TAU + 0.4)
				if o:Dot(lens) < 0.3 then
					Scar.wisp(g + o * 6 + V(0, 1, 0), o * rng:NextNumber(26, 38) + V(0, 12, 0), 3.4, 0.8)
				end
			end
			Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(32), r = 6, speed = 50, size = 3, slab = 0.3, open = true })
			for i = 1, few(20) do
				local o = round(i * 2.4)
				grit(g + o * 4 + V(0, rng:NextNumber(1, 6), 0), o * rng:NextNumber(40, 75), rng:NextNumber(0.35, 0.6), rng:NextNumber(0.25, 0.5), true)
			end
			Light.flare(g + V(0, 3.4, 0) - lens * 3, loud and 12 or 7, loud and CREAM or RED, 0.26)
			if loud then
				-- по нему успели ударить: с неба полукругом бьют молнии, столбы выше
				local m2 = LOW and 3 or 6
				local from = math.atan2(-lens.X, -lens.Z)
				local high = math.min(34, kit.room(g + V(0, 5, 0), 34) + 5)
				for i = 1, m2 do
					local a = from + ((i - 0.5) / m2 - 0.5) * 3.4
					local o = V(math.sin(a), 0, math.cos(a)) * s.r * 0.98
					Dusk.bolt(g + o * 1.25 + V(0, high, 0), g + o, { w = 0.6, life = 0.42, wait = 0.12 + 0.045 * (i * 2 % m2), color = i == 3 and ICE or RED })
				end
			end
			Fx.heroSound(heroId, "h3", g)
			boom(g, loud and 2.2 or 1.8, focus)
		end)
	end
	-- по нему ударили, пока он в стойке: клинки вспыхнули и задрожали. from: откуда били
	function Toll.guarded(rig, from)
		for _, c in casts do
			if c.rig == rig and c.kind == "answer" and c.base then
				c.ring, c.answered = 1, true
				local d = from and flatDir(from - c.base.p) or V(0, 0, -1)
				local p = c.base.p + d * 4.2 + V(0, 3.4, 0)
				Light.flare(p, 5, CREAM, 0.22)
				Light.ripple(across(p, d), 0.4, 3.2, 0.3, RED, 0.35)
				Light.ripple(across(p, d), 0.2, 2.1, 0.16, CREAM, 0.5, { wait = 0.05 })
				-- четыре длинные иглы поперёк удара и пять медленных искр, которые падают
				local wall = look(p, d)
				for i = 1, 4 do
					local a = i * PI / 2 + 0.5
					local x = wall:VectorToWorldSpace(V(math.cos(a), math.sin(a), 0)) * (i % 2 == 0 and 4.6 or 3)
					local pin = Light.line("solid", { bright = 1.8 })
					Forms.act(0.24, { pin }, function(_, q)
						local go = 1 - (1 - q) ^ 3
						Light.put(pin, p + x * go * 0.55, p + x * (0.25 + go), 0.3 * (1 - q), 0.02, i % 2 == 0 and CREAM or RED, q * q)
					end)
				end
				for i = 1, few(5) do
					grit(p, d * rng:NextNumber(4, 9) + V(rng:NextNumber(-6, 6), rng:NextNumber(5, 10), rng:NextNumber(-6, 6)), 0.34, 0.9 + 0.08 * i, true)
				end
				Fx.addShake(0.35, p)
				Fx.heroSound(c.heroId, "k3", p)
			end
		end
	end

	---------------------------------------------------------------------------
	-- SPLIT DUSK. Меч до неба рухнул, по земле бежит черта. Тишина. Земля раскрывается, из неё вдоль всей линии бьют молнии и встают вихри.
	-- Они сходятся в один огромный алый вихрь. Герой вырывает меч: вихрь сжался в нить и раскрылся куполом на всю делянку
	function READY.valley(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local feet = c.feet
		local s, R = shapes[1], shapes[2].r
		local jump = wind * S.ValleyJump
		-- из рук до неба вырастает клинок и вместе с замахом рушится вперёд
		local tall = math.min(kit.room(feet + V(0, 6, 0), 46) + 4, 36 * k)
		tall = math.max(9 * k, Dusk.fit(feet + V(0, 11 * k, 0), UP, tall, 1.05))
		heave(c, wind, 22, 19, 13, 3)
		-- топнул: пол под ним просел волной. Оттолкнулся: пыль разошлась одним валом, за ним вверх потянулись полосы
		stomp(c, jump * S.TollStomp.valley, focus)
		when(jump, function()
			if not alive(rig) then
				return
			end
			Scar.dust(feet, 3, 24, 5.5, { life = 0.95 })
			for i = 1, few(6) do
				local o = round(i / few(6) * TAU + 0.5)
				Scar.wisp(feet + o * 2.5, UP * rng:NextNumber(13, 20) + o * 5, 2.4, 0.7, 0.02 * i)
			end
			Scar.shock(feet, 2, 17, { life = 0.6, high = 1.6 })
			boom(feet, 0.8, focus)
		end)
		local list, set = saber(0.55)
		local f0 = c.dir
		local function lean(t) -- куда смотрит клинок: стоит в небо, перед ударом отходит назад, потом падает
			local a = -0.26 * ss(wind * 0.55, wind * 0.9, t) + (PI / 2 + 0.3) * math.clamp((t - (wind - 0.12)) / 0.12, 0, 1) ^ 1.7
			return UP * math.cos(a) + f0 * math.sin(a), UP * math.sin(a) - f0 * math.cos(a)
		end
		local function born(t)
			return over(ss(wind * 0.48, wind * 0.76, t))
		end
		-- ОДИН КЛИНОК ДО КОНЦА: вырос до неба, рухнул и остался в земле во всю длину раскола. Герой поворачивает его, потом вырывает вверх, и только тогда он гаснет
		local GO = wind + S.ValleyShut
		local reach = math.max(10 * k, s.far * V(s.d.X, 0, s.d.Z).Magnitude)
		local sunk = -0.24 + math.clamp(-s.d.Y, 0, 1) -- наскосок клинок уходит вниз вместе с ударом
		local under_ = s.far * V(s.d.X, 0, s.d.Z).Magnitude < 14
		local STAB, PUSH = wind + S.ValleyStab, wind + S.ValleyPush
		Forms.act(PUSH + 0.6, list, function(t)
			if not alive(rig) then
				return true
			end
			local d2, y = lean(math.min(t, wind))
			local l, seen = tall * born(t) + 0.01, math.min(1, born(t))
			if t > wind then
				local rest = under_ and (f0 * 0.25 - UP).Unit or (f0 - UP * sunk).Unit
				local stay = ss(wind, wind + 0.08, t)
				local up = math.clamp((t - GO) / 0.16, 0, 1) ^ 1.4 -- вырвал: клинок взлетает из земли в небо
				d2 = d2:Lerp(rest, stay)
				d2 = d2.Unit
				local a = up * (PI / 2 + 0.55)
				local flat = under_ and f0 or d2
				if up > 0 then
					d2 = (flat * math.cos(a) + UP * math.sin(a)).Unit
				end
				y = (UP - d2 * UP:Dot(d2))
				y = y.Magnitude > 0.05 and y.Unit or -f0
				-- повернул меч, как ключ: клинок лёг плашмя, и земля под ним разошлась
				local turn = ss(wind + S.ValleyOpen - 0.12, wind + S.ValleyOpen + 0.06, t) * PI / 2
				y = y * math.cos(turn) + d2:Cross(y) * math.sin(turn)
				l = (tall + ((under_ and 9 * k or reach) - tall) * stay) * (1 + 0.15 * up)
				-- взлетел и сел обратно на настоящий меч: с ним герой и вонзает его в землю
				local home = ss(GO + 0.14, GO + 0.36, t)
				local h = rig.frames.handR
				if home > 0 and h then
					d2 = d2:Lerp(h.LookVector, home)
					d2 = d2.Magnitude > 0.05 and d2.Unit or h.LookVector
					y = y:Lerp(h.UpVector, home)
					y -= d2 * y:Dot(d2)
					y = y.Magnitude > 0.05 and y.Unit or h.RightVector
					l += (13 * k - l) * home
				end
				seen = 1 - ss(PUSH + 0.15, PUSH + 0.58, t)
			end
			local hot = 0.5 + 0.5 * math.sin(t * 40) * ss(wind * 0.7, wind, t)
			hot = math.max(hot, ss(STAB, PUSH, t)) -- вжимает: клинок белеет
			set(mouth(rig, 0.4) + d2 * (t > wind and 0.3 or 1.6) * k, d2, y, l, seen, hot)
		end)
		gleam(rig, wind * 0.72, wind * 0.2)
		-- на острие зажглась искра, из неё в небо и в землю бьют молнии
		local function crown(t)
			return mouth(rig, 0.4) + lean(math.min(t, wind - 0.13)) * tall * born(t)
		end
		Dusk.spark(function(t)
			return alive(rig) and t < wind - 0.08 and crown(t) or nil
		end, 11, wind + 0.2, { hold = wind - 0.02 })
		local sky = math.min(26, kit.room(feet + V(0, 6, 0), 60) - tall + 6)
		Dusk.arcs(wind - 0.1, 6, function(i, t)
			if not alive(rig) or t < wind * 0.5 then
				return nil
			end
			local top = crown(t)
			if i % 2 == 0 and sky > 6 then
				return top + V(rng:NextNumber(-16, 16), sky, rng:NextNumber(-16, 16)), top
			end
			local o = round(rng:NextNumber(0, TAU)) * rng:NextNumber(9, 15)
			return top, flatDir(eye() - feet):Dot(o.Unit) < 0.3 and feet + o or nil
		end, { gap = 0.08, w = 0.62 })
		-- по краям будущей долины ползут две горящие черты: видно, куда отходить. Бьёт под себя: их нет
		local flat = s.far * V(s.d.X, 0, s.d.Z).Magnitude
		if flat > 14 then
			local parts = LOW and 3 or 5
			local side = V(-c.dir.Z, 0, c.dir.X)
			for _, sgn in { -1, 1 } do
				local use, pts = {}, {}
				for i = 0, parts do
					local u = i / parts
					local p = feet + c.dir * (3 + (flat - 3) * u) + side * sgn * R * (0.7 + 0.25 * u) + side * rng:NextNumber(-0.7, 0.7)
					local y = feet.Y + u * s.far * s.d.Y
					pts[i] = (kit.ground(V(p.X, math.max(y, feet.Y - 20) + 7, p.Z), 26) or p) + V(0, 0.25, 0)
					use[i + 1] = i > 0 and Light.line("solid", { bright = 1.3 }) or nil
				end
				local lines = {}
				for i = 1, parts do
					lines[i] = use[i + 1]
				end
				Forms.act(wind + S.ValleyOpen - jump, lines, function(t)
					local run = ss(0, wind * 0.3, t) * parts
					local out = 1 - ss(wind + S.ValleyOpen - jump - 0.12, wind + S.ValleyOpen - jump, t)
					for i = 1, parts do
						local q = math.clamp(run - i + 1, 0, 1)
						if q < 0.02 then
							Light.off(lines[i])
						else
							Light.put(lines[i], pts[i - 1], pts[i - 1]:Lerp(pts[i], q), 0.24 * out, 0.24 * out * (1 - 0.6 * q), RED, 0.25 + 0.15 * math.sin(t * 22 + i))
						end
					end
				end, jump)
			end
		end
		-- песок со всей округи полосами тянется к герою
		for i = 1, few(8) do
			local o = round(i / few(8) * TAU + 0.3)
			Scar.wisp(feet + o * 13 + V(0, 0.5, 0), ANG(0, 0.5, 0) * o * -19 + V(0, 2, 0), 1.7, 0.6, 0.03 + 0.05 * i)
		end
		if focus then
			Cine.night(0.74, wind + S.ValleyPush + 1.6, NIGHT)
			-- присел: камера вплотную, видно, как он сжался. Взлетел: отъезжает за ним
			Cine.hold(-13, jump)
			when(jump, function()
				Cine.hold(3, wind - jump - 0.02)
			end)
		end
	end
	function FIRE.valley(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, far, R = c and c.rig, s.d, s.far, shapes[2].r
		local f = c and c.dir or flatDir(d)
		if V(d.X, 0, d.Z).Magnitude > 0.3 then
			f = flatDir(d)
		end
		local side = V(-f.Z, 0, f.X)
		local feet = c and c.feet or ground(s.a)
		local T, RUN, SHUT = S.ValleyOpen, S.ValleyRun, S.ValleyShut
		-- где идёт линия: вперёд от ног до конца удара. Бьёт вниз: через точку под прицелом, вокруг героя
		local flatLen = far * V(d.X, 0, d.Z).Magnitude
		local steep = flatLen < 14
		local from, len = 3, flatLen - 3
		if steep then
			from, len = -9, 24
		end
		local N = LOW and 6 or 9
		local step = len / N
		local spots = {}
		for i = 1, N do
			local p = feet + f * (from + step * (i - 0.5))
			-- земля под точкой линии: удар наискосок спускается вместе с ямой
			local y = steep and feet.Y or feet.Y + (from + step * (i - 0.5)) / math.max(1, flatLen) * far * d.Y
			local g = kit.ground(V(p.X, math.max(y, feet.Y - 20) + 7, p.Z), 26) or V(p.X, feet.Y, p.Z)
			local color, mat = kit.stuff(g + V(0, 0.5, 0))
			spots[i] = { base = lie(g, T + 2.6), color = color, mat = mat, far = steep and math.abs(i - 0.5 - 9 / step) * step / 14 or (i - 0.5) / N, hero = (V(g.X, 0, g.Z) - V(feet.X, 0, feet.Z)).Magnitude }
		end
		local function spine(u) -- точка линии, u от 0 до 1
			local x = math.clamp(u * N + 0.5, 1, N)
			local i = math.min(N - 1, math.floor(x))
			local a, b = spots[i].base.p, spots[i + 1].base.p
			local p = a:Lerp(b, x - i)
			local want = feet + f * (from + len * u)
			return V(want.X, p.Y, want.Z)
		end
		local back = -flatDir(eye() - feet) -- от камеры вдаль
		-- ЛИНИЯ: пробежала и осталась. До раскрытия больше ничего не происходит
		local list = {}
		for i = 1, N do
			list[i] = Light.line("solid", { bright = 1.7, z = 0.2 })
			list[N + i] = Light.line("glow", { bright = 1 })
		end
		Forms.act(T + 0.9, list, function(t)
			local run = ss(0, 0.09, t)
			local hush = ss(0.1, T, t)
			local gone = ss(T + 0.45, T + 0.9, t)
			for i = 1, N do
				local a, b = (i - 1) / N, math.min(i / N, run)
				if b <= a then
					Light.off(list[i])
					Light.off(list[N + i])
				else
					local p, q = spine(a) + V(0, 0.25, 0), spine(b) + V(0, 0.25, 0)
					local w = (0.7 - 0.4 * hush + 0.06 * math.sin(t * 120 + i) * hush) * (1 - gone) * (steep and 0.55 or 1)
					Light.put(list[i], p, q, w, w, RED:Lerp(CREAM, 0.7 * (1 - ss(0.05, 0.3, t)) + 0.4 * ss(T - 0.1, T, t) * (1 - gone)), 0.05)
					Light.put(list[N + i], p, q, 6 * (1 - hush * 0.6), 6 * (1 - hush * 0.6), RED, 0.35 + 0.3 * hush)
				end
			end
		end)
		-- рухнул с неба: земля под ним просела и пошла волной, пыль катится двумя валами
		local tip = steep and feet + f * 3 + V(0, 0.6, 0) or spine(0) + V(0, 0.6, 0) -- сюда вошёл клинок
		Light.flare(tip, 10, RED, 0.24)
		if not steep then -- клинок лёг во всю длину будущей долины: по черте прокатился вихрь, за ним побежали молнии
			Dusk.arcs(T - 0.05, 4, function()
				local u = rng:NextNumber(0.08, 0.8)
				local a = spine(u) + V(0, 0.6, 0)
				return (eye() - a).Magnitude > 14 and a or nil, spine(math.min(1, u + rng:NextNumber(0.12, 0.25))) + V(0, rng:NextNumber(0.5, 5), 0) + side * rng:NextNumber(-3, 3)
			end, { gap = 0.06, w = 0.8 })
		end
		strike(tip + V(0, 3, 0), feet, 7, 15, { w = 0.9, life = 0.36, clear = true })
		Scar.shock(feet, 3, 23, { life = 0.7, high = 2 })
		Scar.dust(feet, 4, 34, 6, { life = 1, tilt = 0.16 })
		Scar.dust(feet, 2, 17, 3.5, { life = 0.7, wait = 0.07 })
		roll(feet, rig, { rows = 4, high = 5, speed = 46, life = 0.8 })
		boom(tip, 1.5, focus)
		if focus then
			Cine.hold(-10, T - 0.06) -- вплотную: он навалился на меч и поворачивает его
			when(T - 0.04, function()
				Cine.hold(13, SHUT - T - 0.46) -- земля раскрылась: видно всю яму и столб
			end)
			when(SHUT - 0.44, function()
				Cine.hold(-6, 0.42) -- упёрся и тянет: снова ближе к герою
			end)
			when(SHUT, function()
				Cine.hold(14, 0.85) -- взрыв: шире некуда
			end)
		end
		-- там, где встанет столб, по земле ползёт горящая сеть
		local last, push
		for _, e in shapes do
			last, push = e.shut and e or last, e.push and e or push
		end
		local W = last.r
		local low = steep and feet + f * 2 or spots[N].base.p
		local turn = rng:NextNumber(0, 6)
		local wideWeb = steep and R * 1.2 or R * 1.4
		Dusk.web(low, wideWeb, { red = true, life = T + RUN, run = T * 0.8, turn = turn, wait = 0.04, base = { p = low }, hot = function(t)
			return 0.3 + 0.7 * ss(0.1, T, t)
		end })
		-- середина столба: на земле под последним ударом. Бьёт под себя: столб встаёт за героем, если смотреть с экрана
		local core
		if steep then
			core = V(feet.X, feet.Y, feet.Z) + back * 15
		else
			local q = last.top
			local g = ground(V(q.X, math.max(q.Y, feet.Y - 20) + 5, q.Z))
			core = V(q.X, math.max(g.Y, feet.Y + math.min(0, d.Y * far * 0.55)), q.Z)
		end
		local high = math.min(kit.room(core + V(0, 5, 0), 90) + 5, 90)
		local seen = Dusk.fit(core, UP, high, 0.86) -- до этой высоты столб виден на экране: сюда ставим закрученное небо

		-- СВЕТ ИЗ РАСКОЛА вдоль всего клинка: сначала тонкая щель, герой повернул меч, и стена света встала от него до конца линии. Держится, пока меч не вырван
		if steep then
			for i = 1, LOW and 5 or 8 do -- бьёт под себя: трещины со светом расходятся от героя
				local o = round(i / (LOW and 5 or 8) * TAU + turn)
				local at = under(rig, feet)
				Scar.wall(function()
					return at() + o * 3.2, at() + o * R * (0.9 + 0.25 * (i % 2))
				end, nil, 5, SHUT - T + 0.5, { wide = 1.9, wait = T - 0.06 + 0.02 * i, rise = 0.3, run = 0.3, hold = 0.7 })
			end
		else
			Scar.wall(function()
				return spine(0.06), spine(1)
			end, nil, 7, T + 0.2, { wide = 2, rise = 0.3, run = 0.12, hold = 0.8 })
			Scar.wall(function()
				return spine(0.1), spine(1)
			end, nil, math.min(19, seen * 0.8), SHUT - T + 0.55, { wide = 4.2, wait = T - 0.06, rise = RUN + 0.12, run = RUN, hold = 0.72 })
		end

		-- ЗЕМЛЯ РАСКРЫВАЕТСЯ: с двух сторон выворачивает глыбы, а из шва бьют молнии
		for i, e in spots do
			local at = T + RUN * e.far
			local might = steep and 1 or 0.85 + 0.9 * math.sin(PI * math.clamp(0.08 + 0.72 * e.far, 0, 1)) -- ближние ниже, самые высокие за серединой
			local crest = not steep and i == N -- последняя пара
			when(at, function()
				local p = e.base.p
				if e.hero < 9 or steep and (p - feet):Dot(back) < 3 then
					return -- под самим героем земля цела, а бьёт вниз: плиты между ним и камерой закрыли бы его
				end
				local top = V(p.X, math.max(p.Y, feet.Y + math.min(0, s.far * d.Y * e.far)), p.Z) -- край ямы: вместе с дном плита не проваливается
				local held = SHUT - at -- стоят, пока горит столб, и рушатся вместе с ним
				-- из шва в небо бьют молнии
				for q = 1, LOW and 1 or 2 do
					local o = side * rng:NextNumber(-1, 1) * R * 0.8
					Dusk.bolt(top + V(0, 0.5, 0), top + o + UP * (14 + 12 * might) + f * rng:NextNumber(-3, 3), { w = 0.7, life = 0.42, wait = 0.05 * q, color = i % 4 == 1 and q == 2 and ICE or RED })
				end
				if crest or not LOW or i % 2 == 0 then
					Scar.dust(top, 3, R * 1.5, 4 + 2 * might, { life = 0.8, tilt = 0.16 })
				end
				for _, k in { -1, 1 } do
					-- два ряда глыб: ближний ниже, дальний выше, последняя пара расходится наружу
					local out = crest and (side * k + f * 0.75).Unit or side * k
					boulder(top + side * k * R * 0.66, out, (4 + 2.4 * might) * rng:NextNumber(0.9, 1.15), held, e.color, e.mat)
					if not LOW or crest then
						boulder(top + side * k * R * 0.92 + f * step * 0.5, out, (5 + 3.4 * might) * rng:NextNumber(0.85, 1.15), held, e.color, e.mat, 0.04)
					end
					if not LOW or i % 2 == 0 then
						Forms.fling("cobble" .. rng:NextInteger(1, 3), p + side * k * 3, side * k * rng:NextNumber(14, 28) + V(0, rng:NextNumber(24, 44), 0), rng:NextNumber(1, 2.4), Swell.shade(e.color), { mat = e.mat, floor = p.Y + 0.2, life = 1.4 })
						Forms.fling("flag" .. rng:NextInteger(1, 3), p + side * k * 2, side * k * rng:NextNumber(10, 20) + V(0, rng:NextNumber(28, 46), 0), V(2.6, 1, 2.2) * rng:NextNumber(0.6, 1.1), Swell.shade(e.color), { mat = e.mat, floor = p.Y + 0.2, life = 1.4 })
					end
				end
				Fx.addShake(0.3, p)
			end)
		end
		when(T, function()
			Fx.heroSound(heroId, "h4", spine(0.4))
			boom(spine(0.35), 1.7, focus)
			roll(spine(steep and 0.4 or 0.6), rig, { rows = 5, high = 7, speed = 58, life = 0.95 })
		end)
		Swell.lamp(SHUT + 0.5, 60, RED, function(t)
			return core + V(0, 12, 0) - back * 6, Fx.lux(2.2 * ss(T, T + 0.1, t) * (1 - ss(SHUT + 0.1, SHUT + 0.45, t)))
		end)
		-- раскол набирает силу: волны стягиваются к его концу, камни поднимает в воздух
		when(T + RUN, function()
			local left = SHUT - T - RUN
			for i = 0, LOW and 1 or 2 do -- волны к середине
				Scar.shock(core, W * 1.15, W * 0.25, { life = 0.42, wait = left * 0.3 * i, high = 1, dir = -1 })
			end
			Dusk.tiles(low, wideWeb, { turn = turn, lift = steep and 6 or 15, hang = left - 0.3, run = 0.14, out = 4, pull = not steep and core + V(0, 9, 0) or nil, lens = steep and 0.9 or 0.5, hero = steep and feet or low, blast = 55 })
			for i = 1, few(24) do
				local h = hold((i % 3 == 0 and "flag" or "cobble") .. i % 3 + 1, Swell.shade(spots[i % N + 1].color), spots[i % N + 1].mat)
				local a, r = i * 2.4, W * rng:NextNumber(0.7, 1.5)
				local late, z = rng:NextNumber(0, 0.3), rng:NextNumber(1, 2.8)
				Forms.act(left, { h }, function(t)
					local u = math.clamp((t - late) / (left - late), 0, 1)
					local o = round(a + 0.5 * u) * r * (1 - 0.2 * u)
					local p = core + o + V(0, math.min(22, seen * 0.6) * u ^ 1.6, 0)
					local size = z * ss(0, 0.12, u) * (1 - ss(0.85, 1, u)) + 0.001
					Forms.put(h, (eye() - p).Magnitude < 9 and HIDE or CF(p) * ANG(i + t * 5, i * 2, t * 4), V(1.1, 0.7, 1) * size)
				end)
			end
			Dusk.arcs(left - 0.1, 5, function()
				local o = round(rng:NextNumber(0, TAU)) * W * rng:NextNumber(0.5, 1.2)
				return core + V(0, seen * rng:NextNumber(0.4, 0.9), 0), o:Dot(back) > -4 and core + o or nil
			end, { gap = 0.1, w = 0.5 })
			if focus then
				Cine.punch(3)
			end
		end)
		-- ВЗРЫВ: герой вырвал меч, и конец раскола рассечён крест-накрест, валы пыли, света и блоков расходятся по всей делянке
		when(SHUT, function()
			local color, mat = spots[N].color, spots[N].mat
			local lens = -back
			local mid = core + V(0, W * 0.5, 0)
			-- три расщелины через место удара: из них бьёт свет, выше всего посередине
			local n3 = LOW and 2 or 3
			for i = 1, n3 do
				local way = ANG(0, (i - 0.5) / n3 * PI, 0) * f
				if steep then
					local at = under(rig, feet)
					for _, sgn in { -1, 1 } do
						Scar.wall(function()
							return at() + way * sgn * 3.5, at() + way * sgn * W * 1.1
						end, nil, 9, 1.1, { wide = 3, wait = 0.04 * i, run = 0.12 })
					end
				else
					Scar.wall(core - way * W * 1.1, core + way * W * 1.1, W * (0.95 + 0.2 * (i % 2)), 1.25, { wide = 4.5, wait = 0.05 * (i - 1), run = 0.12 })
				end
			end
			-- огромные разрезы: первый снизу вверх, за вырванным мечом, остальные крестом
			for i, e in LOW and { 1.45, 0.6, -0.6, 0.05 } or { 1.45, 0.6, -0.6, 0.06, 1.05, -1.1, 0.32, -0.3 } do
				Scar.cut(look(core + V(0, W * (steep and 0.55 or 0.7), 0) + lens * (4 - 1.4 * i) + (steep and back * W * 0.6 or Vector3.zero), back - V(0, 0.15, 0)) * ANG(0, 0, e) * CF(0, (i > 3 and rng:NextNumber(-0.3, 0.3) or 0) * W, 0), W * (steep and 1.2 or 1.8) * (i > 4 and 0.85 or 1), 0.6, { wide = i == 1 and 1.5 or 1, wait = 0.06 * (i - 1), fly = back * 8, hold = 0.35 })
			end
			Scar.ember(steep and ground(feet + V(0, 1, 0)) or low, wideWeb, 2.2, turn)
			strike(mid, core, 9, W * 1.15, { w = 1, life = 0.5, wait = 0.05, clear = steep })
			local sky = math.min(46, kit.room(core + V(0, 5, 0), 60))
			for i = 1, LOW and 3 or 6 do
				local o = round(i / (LOW and 3 or 6) * TAU + turn)
				if o:Dot(back) > (steep and 0.1 or -0.55) then
					local at = core + o * W * rng:NextNumber(0.75, 1.05)
					Dusk.bolt(at + o * 5 + V(0, sky, 0), at, { w = 0.5, life = 0.5, wait = 0.1 + 0.05 * (i * 5 % 6), color = i == 2 and ICE or RED })
				end
			end
			Scar.shock(core, 4, W * 1.25, { life = 0.75, high = 2 })
			Scar.shock(core, 3, W * 1.05, { life = 0.8, wait = 0.12, high = 1.6, dir = -1 })
			-- взмах, которым он вырвал меч из земли
			if rig and alive(rig) then
				local k = rig.scale
				Scar.slash(look(feet + V(0, 3.2 * k, 0) + f * 2 * k, f) * ANG(0.12, 0, 0.9), 7 * k, 0.5, { sweep = 3.6 })
			end
			Light.flare(core + V(0, 8, 0), 30, RED, 0.36)
			roll(core, rig, { rows = 8, high = 15, speed = 64, life = 1.45 })
			Scar.dust(core, W * 0.7, W * 1.9, 11, { life = 1.25 })
			Scar.dust(core, W * 0.4, W * 1.3, 7, { life = 1, wait = 0.12 })
			Swell.rocks(core + V(0, 1, 0), color, mat, { n = few(30), r = W * 0.7, speed = 68, size = 4.2, slab = 0.4, open = true })
			for i = 1, few(9) do -- полосы пыли уходят в небо
				local o = round(i / few(9) * TAU + turn)
				if o:Dot(back) > -0.4 then
					Scar.wisp(core + o * W * 0.5 + V(0, 3, 0), o * rng:NextNumber(26, 44) + V(0, rng:NextNumber(24, 40), 0), 5, 1, 0.02 * i)
				end
			end
			for i = 1, few(24) do
				grit(core + V(0, 8, 0), (rng:NextUnitVector() + back * 0.3 + UP * 0.5) * rng:NextNumber(40, 90), rng:NextNumber(0.5, 0.9), rng:NextNumber(0.4, 0.8), true)
			end
			Fx.heroSound(heroId, "h1", core)
			boom(core, 2.8, focus)
			-- тихий хвост: сверху ещё секунду сыплются красные искры
			for i = 1, few(16) do
				when(0.3 + 0.05 * i, function()
					local u = rng:NextNumber(0.05, 1)
					local at = spine(u) + side * rng:NextNumber(-14, 14) + V(0, rng:NextNumber(11, 20), 0)
					if (eye() - at).Magnitude > 9 then
						grit(at, V(rng:NextNumber(-2, 2), -4, rng:NextNumber(-2, 2)), rng:NextNumber(0.3, 0.6), 0.9, i % 3 ~= 0)
					end
				end)
			end
		end)
		-- ДОБИВАЕТ. Вогнал меч в землю: от него во все стороны поползли трещины, свет в них разгорается, землю вокруг тянет к мечу
		local STAB, PUSH, P = S.ValleyStab, S.ValleyPush, push.r
		local here = under(rig, feet)
		local web = rng:NextNumber(0, 6)
		when(STAB, function()
			if rig and not alive(rig) then
				return
			end
			local g = here() + f * 2
			Light.flare(g + V(0, 1, 0), 9, RED, 0.24)
			Scar.shock(g, 1.5, 13, { life = 0.45, high = 1.2 })
			Scar.dust(g, 2, 16, 4, { life = 0.7 })
			roll(g, rig, { rows = 2, high = 3.5, speed = 46, life = 0.55 })
			boom(g, 1, focus)
			local wait = PUSH - STAB
			local base = { p = here() }
			Forms.act(wait + 0.05, {}, function()
				base.p = here()
			end)
			Dusk.web(base.p, P * 0.8, { red = true, life = wait + 0.05, run = wait * 0.8, turn = web, base = base, hot = function(t)
				return 0.35 + 0.65 * ss(0, wait, t)
			end })
			for i = 0, 1 do
				Scar.shock(g, P * (0.7 - 0.15 * i), 3, { life = wait * 0.62, wait = wait * 0.3 * i, high = 0.8, dir = -1 })
			end
			Dusk.arcs(wait, 4, function()
				local o = round(rng:NextNumber(0, TAU))
				return rig and mouth(rig, rng:NextNumber(0.5, 2.5)) or g, flatDir(eye() - g):Dot(o) < 0.4 and g + o * rng:NextNumber(5, 12) or nil
			end, { gap = 0.06, w = 0.9 })
			if focus then
				Cine.hold(-9, wait)
			end
		end)
		-- ВЖАЛ: взрывной толчок. Земля вздувается вокруг него и летит во все стороны, из трещин бьёт свет, три волны подряд
		when(PUSH, function()
			local g = here()
			local hub = ground(V(push.top.X, math.max(push.top.Y, g.Y) + 3, push.top.Z))
			local color, mat = kit.stuff(hub)
			if focus then
				flash(0.74)
				Cine.hold(15, 0.9)
			end
			local n = LOW and 6 or 11
			for i = 1, n do
				local o = round((i + 0.3 * (i % 2)) / n * TAU + web)
				local low = ss(-0.1, 0.8, o:Dot(-back)) -- ближе к камере ниже: героя видно
				Scar.wall(function()
					local at = here()
					return at + o * 4, at + o * P * (0.85 + 0.3 * (i % 2))
				end, nil, (steep and 7 or 15) * (1 - 0.8 * low), 1.1, { wide = 2.8, wait = 0.012 * i, run = 0.12, rays = LOW and 2 or 3, hold = 0.3 })
			end
			-- белая энергия рвётся из земли кольцом вокруг него и разлетается кусками, за спиной вторая дуга выше и шире
			Scar.rend(here, back, P * (steep and 0.45 or 0.55), TAU * 0.94, steep and 6 or 12, 0.85, { band = false, clear = true })
			if not steep then
				Scar.rend(function()
					return here() + V(0, 5, 0)
				end, back, P * 0.8, 2.6, 13, 0.95, { wait = 0.08, band = false })
			end
			for i = 0, 2 do -- три волны, каждая шире прошлой
				Scar.shock(g, 3, P * (0.8 + 0.3 * i), { life = 0.55 + 0.12 * i, wait = 0.09 * i, high = 2.2 - 0.4 * i, dir = i % 2 == 0 and 1 or -1 })
			end
			Scar.dust(g, 5, P * 1.7, 9, { life = 1.2, tilt = 0.18 })
			Scar.dust(hub, 4, P * 1.2, 7, { life = 1, wait = 0.1 })
			Scar.ember(here, P, 2, web)
			-- глыбы выворачивает кольцом за спиной и по бокам
			local m = LOW and 7 or 14
			for i = 1, m do
				local o = round(i / m * TAU)
				if o:Dot(-back) < 0.15 then
					local p = ground(g + o * P * rng:NextNumber(0.6, 0.85) + V(0, 4, 0))
					boulder(math.abs(p.Y - g.Y) > 14 and V(p.X, g.Y, p.Z) or p, o, rng:NextNumber(5, 8.5), 0.6, color, mat, 0.03 * (i % 4))
				end
			end
			roll(g, rig, { rows = 8, high = 16, speed = 70, life = 1.5 })
			Dusk.tiles(hub, P * 0.62, { turn = web, lift = steep and 5 or 12, hang = 0.3, run = 0.12, out = 9, hero = g, lens = 0.95 })
			Swell.rocks(hub + V(0, 1, 0), color, mat, { n = few(36), r = P * 0.45, speed = 74, size = 4.6, slab = 0.4, open = true })
			strike(g + V(0, 5, 0), g, 9, P * 0.95, { w = 1, life = 0.45, clear = true })
			Light.flare(g + V(0, 6, 0) + back * 8, 24, RED, 0.36)
			-- молнии бьют из земли в небо за его спиной
			for i = 1, LOW and 3 or 6 do
				local o = ANG(0, (i - 3.5) * 0.42, 0) * back
				Dusk.bolt(g + o * P * 0.6, g + o * P * 0.75 + V(0, math.min(kit.room(g + V(0, 5, 0), 30), 30), 0), { w = 0.6, life = 0.5, wait = 0.05 * (i * 2 % 5), color = i == 3 and ICE or RED })
			end
			for i = 1, few(24) do
				local o = round(i * 2.4)
				grit(g + o * 4 + V(0, 2, 0), o * rng:NextNumber(36, 80) + UP * rng:NextNumber(10, 34), rng:NextNumber(0.4, 0.8), rng:NextNumber(0.35, 0.7), true)
			end
			Fx.heroSound(heroId, "h4", g)
			Fx.heroSound(heroId, "h1", hub)
			boom(g, 3, focus)
		end)
	end

	---------------------------------------------------------------------------
	function Toll.swing(rig, kind, shapes, wind, heroId, focus)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local dir = flatDir(s.d or stand.LookVector)
		if s.d and V(s.d.X, 0, s.d.Z).Magnitude < 0.12 then
			dir = flatDir(stand.LookVector) -- бьёт под себя: смотрит, куда смотрел
		end
		local c = { rig = rig, kind = kind, heroId = heroId, t0 = os.clock(), dir = dir, feet = ground(stand.Position + V(0, 1, 0)) }
		casts[shapes] = c
		rig:dance(kind, wind, dir, s.d and s.d.Y or 0)
		READY[kind](c, shapes, wind, heroId, focus)
	end
	function Toll.burst(shapes, kind, heroId, focus)
		FIRE[kind](shapes, casts[shapes], heroId, focus)
	end
	function Toll.step()
		for shapes, c in casts do
			if os.clock() - c.t0 > 6 then
				casts[shapes] = nil
			end
		end
	end
	Fx.Toll = Toll
	return Toll
end
