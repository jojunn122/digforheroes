-- МЕЧ TOLM. Общая мысль всех четырёх ударов: клинок уже прошёл, а мир понимает это на миг позже.
-- toll: летит звезда из трёх разрезов и крутится, как сверло. breath: проскочил, в воздухе висят тонкие порезы, потом вспыхивают все разом.
-- answer: вокруг втыкаются клинки, он ждёт и отвечает круговым ударом. valley: клинок до неба, тонкая линия, тишина, земля раскрывается.
-- Время берём из SkillShapes (Toll*, HushT, Answer*, Valley*), позы в Dances. Формы: FxTollMesh (saber, sabercore, tollcut, page, pagerim).
-- Разлом, молнии, сеть трещин, плиты пола и искра общие для всех четырёх: Dusk.luau.
return function(Fx, part, lib)
	local Toll = {}
	local kit, Forms, Light, Cine, Drop = Fx.kit, Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Swell = Fx.Swell
	local Dusk = require(script.Parent.Dusk)(Fx, lib, Swell) -- разлом неба, молнии, сеть трещин, плиты, искра
	local ground, flatDir, alive, lie = lib.ground, lib.flatDir, lib.alive, lib.lie
	local hold, when, ss, over = Swell.hold, Swell.when, Forms.ss, Forms.over
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local CREAM, GOLD, ROSE = hex("FFF4EA"), hex("FFBE73"), hex("FF3F72")
	local SAND, DUNE, SHADE, NIGHT = hex("E3C48C"), hex("B08C54"), hex("260B18"), hex("1C0E1C")
	local PI, TAU, UP, HIDE = math.pi, math.pi * 2, Vector3.yAxis, CF(0, 1e4, 0)
	local PAPER = hex("CF7F52") -- светлый лист туши: тёплый, а не белый, чтобы не резал глаза в тёмной шахте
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
		local a, b = hold("saber1", ROSE, NEON, 1), hold(slim and "tollcut1" or "sabercore1", CREAM, NEON, 1)
		return { a, b }, function(p, d, y, l, seen, hot)
			local z = -d
			local cf = CFrame.fromMatrix(p, y:Cross(z), y, z)
			local size = V(l * 0.8, l * 0.42 * (slim or 1), l)
			Forms.put(a, cf, size)
			Forms.put(b, cf, slim and V(l * 0.35, l * 0.045, l) or size)
			Forms.fade(a, 1 - (0.42 + 0.3 * (hot or 0)) * seen)
			Forms.fade(b, 1 - (0.8 + 0.2 * (hot or 0)) * seen)
		end
	end
	-- один разрез: линза с серединой в p, вдоль u, глубиной вдоль y
	local function slit(h, p, u, y, thick, deep, long)
		Forms.put(h, CFrame.fromMatrix(p + u * long / 2, y:Cross(u), y, u), V(thick, deep, long))
	end
	-- один рваный разлом: середина в p, вдоль u, лицом против d, wide: во сколько раз шире обычного
	local function gash(body, rim, p, u, d, long, wide)
		local z = -(d - u * d:Dot(u)).Unit
		local cf = CFrame.fromMatrix(p, u:Cross(z), u, z)
		Forms.put(body, wide < 0.3 and HIDE or cf, V(long * wide, long, long * 0.3)) -- сомкнулся: тёмное убираем, иначе остаются чёрные палки
		Forms.put(rim, cf * CF(0, 0, 0.06), V(long * wide, long, long * 0.45))
	end
	-- ЗВЕЗДА: три рваных разлома разной длины вспыхнули поперёк d, раскрылись и схлопнулись в нить
	local ARMS = { { 0.35, 1.2 }, { 1.4, 0.85 }, { 2.45, 1 } } -- угол и длина разрезов звезды
	local function star(p, d, long, life, turn, fat) -- fat: насколько толстые разрезы, 1 как обычно
		local list = {}
		for i = 1, 3 do
			list[i * 2 - 1], list[i * 2] = hold("dusktear2", Dusk.VOID, NEON), hold("dusktearrim2", i == 2 and GOLD or CREAM, NEON)
		end
		local cf = look(p, d)
		Forms.act(life, list, function(t, k)
			local open = over(ss(0, 0.07, t)) * (1 - ss(0.25, 0.95, k))
			for i, arm in ARMS do
				local a = (turn or 0) + arm[1]
				local u = cf.RightVector * math.cos(a) + cf.UpVector * math.sin(a)
				local l = long * arm[2] * (0.7 + 0.5 * ss(0, 0.6, k))
				gash(list[i * 2 - 1], list[i * 2], p - d * 0.12 * i, u, d, l, (0.06 + 0.95 * open) * (fat or 1))
				Forms.fade(list[i * 2], ss(0.6, 1, k))
			end
		end)
	end
	-- воздух треснул, как стекло. Без сеток эти трещины собираются из сотни брусков: там их нет, хватает разломов
	local function glass(cf, r, o)
		if Forms.solid("webA1") then
			Fx.Rift.star(cf, r, o)
		end
	end
	-- песчаная пыль веером
	local function sand(p, v, size, life, wait)
		Forms.puff(p, v, size, rng:NextNumber() < 0.4 and DUNE or SAND, { life = life or rng:NextNumber(0.6, 1), tr = 0.12, up = 1.2, wait = wait })
	end
	-- крупинки: светятся или из земли
	local function grit(p, v, size, life, lit)
		Forms.fling(lit and "needle" or "cobble" .. rng:NextInteger(1, 3), p, v, lit and V(size * 0.35, size * 0.35, size * 3) or size, lit and GOLD or SAND,
			{ mat = lit and NEON or SMOOTH, g = lit and 10 or 60, life = life, cf = lit and v.Magnitude > 0.1 and look(p, v.Unit) or nil, spin = lit and 0.001 or 10, drag = lit and 2 or 0.6 })
	end
	local function boom(p, k, focus, stop)
		Fx.addShake(0.5 * k, p)
		Fx.addGlow(0.22 * k, p)
		kit.light(p + V(0, 2, 0), GOLD, 26, 5 * k, 0.45)
		if focus then
			Cine.punch(4 * k)
			if stop then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			end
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
	local READY, FIRE = {}, {}

	---------------------------------------------------------------------------
	-- SUNDOWN STAR
	function READY.toll(c, shapes, wind, heroId, focus)
		local rig = c.rig
		-- искры с земли тянет к лезвию, пока он заносит меч
		local n = few(16)
		local list, info = {}, {}
		for i = 1, n do
			list[i] = hold("needle", i % 3 == 0 and CREAM or GOLD, NEON)
			local a = i * 2.4
			info[i] = { p = c.feet + round(a) * rng:NextNumber(3, 8) + V(0, rng:NextNumber(0.2, 1.2), 0), at = rng:NextNumber(0, 0.45), a = a }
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
		heave(c, wind, 9, 9, 5)
		gleam(rig, wind * 0.62, wind * 0.3)
		-- на острие растёт искра, по клинку скачут разряды
		Dusk.spark(function()
			return alive(rig) and mouth(rig, 3.6) or nil
		end, 4.6, wind + 0.1, { hold = wind - 0.04 })
		-- меч волочится по полу: из-под острия бьют искры и остаётся борозда
		for i = 1, few(9) do
			when(wind * (0.12 + 0.075 * i), function()
				if alive(rig) then
					local p = ground(mouth(rig, 3.2))
					grit(p + V(0, 0.2, 0), (flatDir(p - c.feet) + V(rng:NextNumber(-0.5, 0.5), rng:NextNumber(0.5, 1.2), rng:NextNumber(-0.5, 0.5))) * rng:NextNumber(10, 20), 0.4, 0.4, true)
					if i % 3 == 0 then
						sand(p + V(0, 0.3, 0), flatDir(p - c.feet) * 7, 1.6, 0.5)
					end
				end
			end)
		end
		Dusk.arcs(wind, 2, function(_, t)
			if not alive(rig) or t < wind * 0.3 then
				return nil
			end
			local a, b = rng:NextNumber(0.6, 1.8), rng:NextNumber(2.6, 4.4)
			return mouth(rig, a), mouth(rig, b) + rng:NextUnitVector() * 1.3
		end, { gap = 0.06, w = 1.5 })
		-- лезвие разгорается от рукояти к острию
		local edge, halo = Light.line("solid", { bright = 1.7 }), Light.line("glow", { bright = 1.2 })
		Forms.act(wind - 0.02, { edge, halo }, function(t, k)
			if not alive(rig) then
				return true
			end
			local a, b = mouth(rig, 0.9), mouth(rig, 0.9 + 3.3 * ss(0.1, 0.8, k))
			local w = (0.1 + 0.16 * k + 0.05 * math.sin(t * 70) * k) * rig.scale
			Light.put(edge, a, b, w, 0.02, CREAM, 0.7 - 0.6 * k)
			Light.put(halo, a, b, 1.8 * k * rig.scale + 0.02, 0.5 * k + 0.02, ROSE, 0.75 - 0.5 * k)
		end)
		if focus then
			Cine.night(0.56, wind + 1.15, NIGHT)
			Cine.hold(-4, wind)
		end
	end
	function FIRE.toll(shapes, c, heroId, focus)
		local s, last = shapes[1], shapes[#shapes]
		local a, d, far, R = s.a, s.d, s.far, s.r
		local fly = S.tollFly(far)
		local steep = d.Y < -0.75
		-- почти вровень с полом звезда идёт чуть выше, чтобы не тонуть в нём
		local lift = V(0, steep and 0 or 1.6 * (1 - math.min(1, math.abs(d.Y) * 1.6)), 0)
		local start = c and alive(c.rig) and mouth(c.rig, 3) or a
		local function at(u)
			return (a + d * (steep and 1 or 3)):Lerp(last.a, u) + lift
		end
		-- ЗВЕЗДА ЛЕТИТ: впереди три рваных разлома с горящим краем, за ними золотой и розовый слои отстают и докручиваются, поэтому хвост закручен, как сверло
		local long = R * 3.7
		local frame = look(Vector3.zero, d)
		local layers = LOW and { { ROSE, 0.022, 14, 5, 0.45, 1 } } or { { GOLD, 0.02, 10, 3.2, 0.4, 0.98 }, { ROSE, 0.045, 14, 5.5, 0.6, 1 } }
		local list = {}
		for _, e in layers do
			for _ = 1, 3 do
				table.insert(list, hold("tollcut1", e[1], NEON, e[5]))
			end
		end
		local first = #list
		for i = 1, 3 do
			table.insert(list, hold("dusktear2", Dusk.VOID, NEON))
			table.insert(list, hold("dusktearrim2", i == 2 and GOLD or CREAM, NEON))
		end
		local function arm(i, t) -- куда смотрит разрез в этот миг
			local a = ARMS[i][1] + 6.5 * math.min(t, fly)
			return frame.RightVector * math.cos(a) + frame.UpVector * math.sin(a)
		end
		local function spot(t)
			local p = at(math.clamp(t / fly, 0, 1))
			return p:Lerp(start, (1 - ss(0, 0.06, t)) * 0.8)
		end
		Forms.act(fly + 0.06, list, function(t)
			local grow = 0.3 + 0.7 * over(ss(0, 0.12, t))
			local out = 1 - ss(fly, fly + 0.06, t)
			for k, e in layers do
				local t2 = math.max(0, t - e[2])
				local p = spot(t2) - d * 0.4 * (k - 1)
				for i = 1, 3 do
					slit(list[k * 3 - 3 + i], p, arm(i, t2), d, e[3], e[4] * grow, long * ARMS[i][2] * e[6] * grow * out + 0.01)
				end
			end
			for i = 1, 3 do
				gash(list[first + i * 2 - 1], list[first + i * 2], spot(t) + d * 0.1 * i, arm(i, t), d, long * ARMS[i][2] * grow * out + 0.01, 1.35 + 0.2 * math.sin(t * 70 + i))
			end
		end)
		-- за ней скачут разряды, а воздух позади трескается, как стекло, и осыпается
		Dusk.arcs(fly, 3, function(i, t)
			local o = arm(i, t + rng:NextNumber(0, 0.2)) * long * rng:NextNumber(0.3, 0.62)
			return spot(t) + o * 0.3, spot(math.max(0, t - rng:NextNumber(0.06, 0.14))) + o
		end, { gap = 0.05, w = 1.3 })
		for i, u in LOW and { 0.5 } or { 0.34, 0.68 } do
			when(fly * u, function()
				local p = at(u)
				if (eye() - p).Magnitude > 15 then
					glass(across(p, d), R * 1.7, { life = 0.55, snap = 0.3, panes = 5, push = d * 10, tint = ROSE, quick = true })
				end
			end)
		end
		-- сквозь звезду тянется луч: видно, откуда она прилетела
		local ray, halo = Light.line("solid", { bright = 1.7 }), Light.line("glow", { bright = 1.3 })
		Forms.act(fly + 0.3, { ray, halo }, function(t)
			local a, b = start:Lerp(at(1), ss(0.05, fly + 0.22, t)), spot(t)
			local w = 1 - ss(fly, fly + 0.3, t)
			Light.put(ray, a, b, 0.04, 0.5 * w + 0.01, CREAM, 0.7, 0.05)
			Light.put(halo, a, b, 1.5 * w + 0.01, R * 1.5 * w + 0.01, ROSE, 0.85, 0.25)
		end)
		-- за ним по земле остаются две борозды, по бокам летит пыль
		local n = LOW and 4 or 8
		local was
		for i = 1, n do
			local u = (i - 0.5) / n
			local p = at(u)
			when(fly * u, function()
				local g = ground(p)
				if math.abs(g.Y - p.Y) > R + 5 then
					was = nil
					return
				end
				local side = V(-d.Z, 0, d.X)
				local color, mat = kit.stuff(g)
				if was and not steep and math.abs(was.Y - g.Y) < 4 then
					local a, b = lie(was, 1.3), lie(g, 1.3)
					for _, k in { -1, 1 } do
						local rut, hot = Light.line("solid", { bright = 1, le = 0 }), Light.line("solid", { bright = 1.4 })
						local o = side * k * R * 0.42 + V(0, 0.2, 0)
						Forms.act(1.3, { rut, hot }, function(_, q)
							Light.put(rut, a.p + o, b.p + o, 0.75 * (1 - q * q), 0.75 * (1 - q * q), SHADE, 0.1 + 0.9 * q ^ 3)
							Light.put(hot, a.p + o, b.p + o, 0.22 * (1 - q), 0.22 * (1 - q), ROSE, math.min(1, q * 2))
						end)
					end
				end
				was = g
				for _, k in { -1, 1 } do
					if steep then
						sand(g + side * k * R * 0.9 + V(0, 0.4, 0), side * k * 20, 1.2, 0.45) -- бьёт под себя: пыль сразу уходит от героя
					else
						sand(g + side * k * R * 0.7 + V(0, 0.5, 0), side * k * 11 + flatDir(d) * 8, 2.2 + 1.2 * u, 0.75)
					end
					if not LOW then
						Forms.fling("cobble" .. rng:NextInteger(1, 3), g + side * k * R * 0.5, side * k * rng:NextNumber(6, 12) + V(0, rng:NextNumber(14, 26), 0), rng:NextNumber(0.5, 1.1), Swell.shade(color), { mat = mat, floor = g.Y + 0.2 })
					end
				end
			end)
		end
		for i = 1, few(10) do
			local o = round(i * 2.4) * R * 0.8
			local side = look(Vector3.zero, d)
			grit(start + side * V(o.X, o.Z, 0), d * rng:NextNumber(80, 150), rng:NextNumber(0.35, 0.6), rng:NextNumber(0.18, 0.32), true)
		end
		if c and alive(c.rig) then
			Light.flare(start, 5.5, GOLD, 0.2)
			Dusk.arc(look(start + d * 1.2, d) * ANG(0, 0, 0.5), 5.2 * c.rig.scale, 0.3, { sweep = 2.4 })
			for i = -2, 2 do
				sand(c.feet + V(0, 0.4, 0), ANG(0, i * 0.5, 0) * flatDir(d) * -13, steep and 1.3 or 2.2, 0.7)
			end
		end
		boom(a, 0.8, focus)
		if focus then
			Cine.hold(7, fly + 0.6) -- звезда большая: обзор шире
		end
		-- ЗВЕЗДА ВПЕЧАТАЛАСЬ: раскрылась на весь удар, за ней вторая, повёрнутая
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
			local color, mat = kit.stuff(g)
			Light.flare(p, 11, GOLD, 0.28)
			star(p, d, last.r * 2.9, 0.42, 6.5 * fly)
			Dusk.spark(p - d * 0.6, 17, 0.42)
			Dusk.thorns(steep and p - flatDir(eye() - p) * 6 or p - d * 0.4, last.r * 1.35, { life = 0.45, wait = 0.05 })
			glass(across(p - d * 1.2, d), last.r * 1.7, { life = 0.95, snap = 0.3, panes = 14, push = d * -12, tint = ROSE, floor = near and g.Y or nil })
			Light.ripple(across(p, d), R * 0.7, last.r * 1.7, 0.5, ROSE, 0.42)
			if near then
				local base = lie(g, 1.2)
				Light.ripple(function()
					return CF(base.p + V(0, 0.35, 0))
				end, R * 0.5, last.r * 1.5, 0.6, ROSE, 0.55)
				-- второй такт: по земле пробежала горящая сеть, и пол разлетается плитами ровно по ней
				local turn = rng:NextNumber(0, 6)
				Dusk.web(g, last.r * 1.3, { life = 0.22, run = 0.09, turn = turn })
				roll(g, c and c.rig, { rows = 4, high = 5.5 })
				Dusk.tiles(g, last.r * 1.3, { turn = turn, lift = steep and 4 or 10, hang = 0.22, wait = 0.08, out = steep and 5 or 3, hero = steep and c and c.feet or nil })
				for i = 1, LOW and 2 or 4 do
					local o = round(i * TAU / 4 + turn) * last.r * rng:NextNumber(1, 1.7)
					Dusk.bolt(p, ground(g + o + V(0, 2, 0)), { w = 1.4, life = 0.3, wait = 0.03 * i })
				end
				Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(14), r = R, speed = 40, size = 2.1, slab = 0.35, open = true })
				for i = 1, few(9) do
					local o = round(i / few(9) * TAU)
					sand(g + o * R * (steep and 1 or 0.7) + V(0, 0.8, 0), o * (steep and 24 or 17), steep and 1.8 or 3.4, steep and 0.6 or 0.95)
				end
			end
			for i = 1, few(12) do
				grit(p, (rng:NextUnitVector() + d * 0.4) * rng:NextNumber(26, 58), rng:NextNumber(0.3, 0.55), rng:NextNumber(0.3, 0.5), true)
			end
			Fx.heroSound(heroId, "h1", p)
			boom(p, 1.6, focus, 0.06)
		end)
	end

	---------------------------------------------------------------------------
	-- AFTERGLOW
	function READY.breath(c, shapes, wind, heroId, focus)
		local rig = c.rig
		-- воздух замирает: кольцо у ног сжимается, пыль ползёт к нему
		local base = lie(c.feet, wind + 0.1)
		local ring = Light.hoop("solid", { bright = 1.4 })
		Forms.act(wind, { ring }, function(_, k)
			Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), 7.5 * (1 - k * k) + 0.6, 0.12 + 0.2 * k, k > 0.8 and CREAM or ROSE, 0.75 - 0.7 * k)
		end)
		for i = 1, few(7) do
			local o = round(i / few(7) * TAU)
			sand(c.feet + o * 6 + V(0, 0.4, 0), o * -10, 1.6, 0.5, 0.05)
		end
		heave(c, wind, 9, 8, 3.5)
		Dusk.arcs(wind, 2, function(_, t)
			if not alive(rig) or t < wind * 0.35 then
				return nil
			end
			return mouth(rig, rng:NextNumber(0.6, 1.6)), mouth(rig, rng:NextNumber(2.6, 4.2)) + rng:NextUnitVector() * 1.4
		end, { gap = 0.06, w = 1.2 })
		if focus then
			Cine.night(0.58, wind + S.HushT + 0.95, NIGHT)
			Cine.hold(-5, wind)
		end
	end
	function FIRE.breath(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig, d, R = c and c.rig, s.d, s.r
		local from = s.a
		local run = math.max(0.08, (s.b - s.a).Magnitude / 140)
		local q = S.HushT
		local steep = d.Y < -0.6
		-- пыль веером назад из-под ног
		local foot = c and c.feet or ground(from)
		for i = -3, 3 do
			sand(foot + V(0, 0.5, 0), ANG(0, i * 0.32, 0) * flatDir(d) * -rng:NextNumber(14, 24) * (steep and 1.6 or 1), steep and 1.4 or 2.6, steep and 0.5 or 0.8)
		end
		if (eye() - from).Magnitude > 16 then
			Light.ripple(across(from, d), 1, R * 0.9, 0.18, CREAM, 0.24)
		end
		-- песочные силуэты стоят там, где он пробежал, и осыпаются вместе с ударом
		for i = 0, 2 do
			when(0.012 + run * 0.42 * i, function()
				if not rig or not alive(rig) then
					return
				end
				for _, b in rig:body() do
					if b.Size.X * b.Size.Y * b.Size.Z < (LOW and 0.4 or 0.14) * rig.scale ^ 3 then
						continue
					end
					local g = kit.shade(b, i == 1 and SAND or DUNE, 0.35 + 0.1 * i)
					g.Material = SMOOTH
					local at, size, drift = g.CFrame, g.Size, rng:NextNumber(0.6, 1.4)
					local left = q - 0.012 - run * 0.42 * i
					Forms.act(left + 0.3, { { give = function()
						g:Destroy()
					end } }, function(t)
						local u = ss(left, left + 0.28, t)
						if u > 0 then
							g.CFrame, g.Size = at + V(0, -2.4 * drift * u * u, 0), size * (1 - 0.8 * u)
							g.Transparency = 0.35 + 0.65 * u
						end
					end)
				end
			end)
		end
		-- ТИШИНА: тёмная нить по пути и песчинки, которые висят и не падают
		local function path()
			if not rig or not alive(rig) then
				return s.b
			end
			local far = (rig.frames.root * V(0, 3 * rig.scale, 0) - from):Dot(d)
			return far > 4 and from + d * far or s.b
		end
		local dark, thread = hold("tollcut1", SHADE, SMOOTH), Light.line("solid", { bright = 1.5 })
		local grains, info = {}, {}
		for i = 1, few(12) do
			grains[i] = hold("cobble" .. i % 3 + 1, i % 4 == 0 and GOLD or SAND, i % 4 == 0 and NEON or SMOOTH)
			local side = look(Vector3.zero, d)
			info[i] = { u = (i + rng:NextNumber(-0.4, 0.4)) / few(12), o = side * V(rng:NextNumber(-1, 1) * R * 0.75, rng:NextNumber(-0.7, 0.9) * R * 0.7, 0), z = rng:NextNumber(0.16, 0.42), w = rng:NextUnitVector() }
		end
		local all = { dark, thread }
		for _, h in grains do
			table.insert(all, h)
		end
		local a0, b0 = from, nil
		Forms.act(q + 0.55, all, function(t)
			b0 = t < q and path() or b0 or path()
			local len = (b0 - a0).Magnitude
			local go = math.min(1, t / run)
			local calm = t < q
			if calm then
				local tense = ss(q - 0.14, q, t)
				Forms.put(dark, look(a0, d), V(1.2, 0.5 + 0.5 * tense + 0.12 * math.sin(t * 90) * tense, len * go))
				Light.put(thread, a0, a0 + d * len * go, 0.05, 0.05 + 0.1 * tense, CREAM, 0.8, 0.25 * (1 - tense))
			else
				Forms.put(dark, HIDE, Vector3.one)
				Light.off(thread)
			end
			for i, h in ipairs(grains) do
				local e = info[i]
				local seen = ss(e.u * run, e.u * run + 0.05, t)
				local u = math.max(0, t - q - e.u * 0.05)
				local out = e.o.Magnitude > 0.05 and e.o.Unit or UP
				local p = a0 + d * len * e.u + e.o + out * 30 * u * math.exp(-u * 2) + V(0, u > 0 and 6 * u - 34 * u * u or 0, 0)
				local z = e.z * seen * (1 - ss(0.3, 0.52, u)) + 0.001
				Forms.put(h, CF(p) * ANG(e.w.X * 6 + u * 9, e.w.Y * 6, u * 7), Vector3.one * z)
			end
		end)
		-- тонкие порезы повисли вдоль дороги, пока их почти не видно
		local web, hair = {}, {}
		local M = LOW and 4 or 9
		local fr = look(Vector3.zero, d)
		for i = 1, M do
			local a = i * 2.4 + rng:NextNumber(-0.3, 0.3)
			local x = (fr.RightVector * math.cos(a) + fr.UpVector * math.sin(a) * 0.75 + d * rng:NextNumber(-0.7, 0.7)).Unit
			local y = (d - x * d:Dot(x)).Unit
			web[i] = { u = (i - 0.4) / M, x = x, y = y, l = R * rng:NextNumber(1.7, 3.1), o = fr * V(rng:NextNumber(-0.25, 0.25) * R, rng:NextNumber(-0.1, 0.35) * R, 0) }
			hair[i] = Light.line("solid", { bright = 1.2 })
		end
		Forms.act(q, hair, function(t)
			local len = ((b0 or s.b) - a0).Magnitude
			for i, e in ipairs(web) do
				local go = ss(e.u * run + 0.03, e.u * run + 0.12, t)
				local p = a0 + d * len * e.u + e.o
				if go < 0.02 or (eye() - p).Magnitude < 19 then
					Light.off(hair[i])
				else
					Light.put(hair[i], p - e.x * e.l * 0.5, p - e.x * e.l * (0.5 - go), 0.03, 0.09, i % 2 == 0 and CREAM or ROSE, 0.55 - 0.35 * ss(q - 0.12, q, t))
				end
			end
		end)
		boom(from, 0.4, focus)
		-- воздух на его пути треснул, как стекло, и держится, пока он стоит спиной. Вместе с ударом вылетает осколками
		for _, u in LOW and { 0.85 } or { 0.5, 0.95 } do
			local p = from + d * (s.b - s.a).Magnitude * u + V(0, steep and 0 or 0.6, 0)
			if (eye() - p).Magnitude > 13 then
				glass(across(p, d), R * 1.75, { life = q + 0.45, snap = q / (q + 0.45), panes = LOW and 14 or 11, push = d * 14, tint = ROSE, wait = run * u, quick = true })
			end
		end
		Dusk.arcs(q, 3, function(i, t)
			if t < run or not b0 then
				return nil
			end
			local len = (b0 - a0).Magnitude
			local u = rng:NextNumber(0.15, 0.75)
			return a0 + d * len * u, a0 + d * len * math.min(1, u + rng:NextNumber(0.15, 0.4)) + rng:NextUnitVector() * R * 0.6
		end, { gap = 0.07, w = 0.9 })
		-- УДАР: все порезы вспыхнули разом
		when(q, function()
			local b = path()
			local len = (b - a0).Magnitude
			local across_ = look(a0 - d * 1.5, d)
			-- сердце: узкая белая линза, она вспыхнула и схлопнулась в нить
			local core, shell = hold("tollcut1", CREAM, NEON), hold("tollcut1", GOLD, NEON, 0.6)
			Forms.act(0.4, { core, shell }, function(t)
				local open = over(ss(0, 0.06, t)) * (1 - ss(0.08, 0.36, t))
				Forms.put(core, across_, V(3 + 6 * open, 0.2 + R * 0.4 * open, len + 5))
				Forms.put(shell, across_, V(4 + 14 * open, 0.25 + R * 0.8 * open, len + 7))
				Forms.fade(shell, 0.55 + 0.45 * ss(0.05, 0.34, t))
			end)
			-- вдоль дороги из разрезов бьют молнии и лезут тёмные шипы
			for i = 1, LOW and 3 or 5 do
				local u = (i - 0.5) / 5
				local p = a0 + d * len * u
				if (eye() - p).Magnitude > 20 then
					local o = (fr.RightVector * (i % 2 == 0 and 1 or -1) + fr.UpVector * 0.5) * R * 1.7
					Dusk.bolt(p, ground(p + o + d * 3), { w = 1.4, life = 0.3, wait = 0.015 * i })
				end
			end
			-- второй такт: вдоль дороги с двух сторон встают плиты, а там, где он встал, раскрывается звезда
			if not steep then
				local out = V(-flatDir(d).Z, 0, flatDir(d).X)
				local rows = LOW and 3 or 5
				for i = 1, rows do
					local g = ground(a0 + d * len * (i - 0.3) / rows)
					local color, mat = kit.stuff(g)
					local base = lie(g, 1.6)
					for _, k in { -1, 1 } do
						local id = (i + k) % 3 + 1
						local slab, rim = hold("page" .. id, color, mat), hold("pagerim" .. id, k > 0 and GOLD or ROSE, NEON)
						local size = V(rng:NextNumber(7, 10.5), 7, len / rows * 1.1)
						local face = CFrame.fromMatrix(Vector3.zero, out * k, UP, (out * k):Cross(UP))
						local top = rng:NextNumber(0.6, 0.95)
						Forms.act(1.3, { slab, rim }, function(t)
							local open2, fall = over(ss(0, 0.13, t)), ss(0.65, 1.2, t) ^ 2
							local cf = CF(base.p + out * k * (R * 0.75 + 0.6 * open2) + V(0, -0.3 - 5 * fall, 0)) * face * ANG(0, 0, top * open2 + 0.5 * fall)
							if (eye() - cf * V(size.X * 0.5, 0, 0)).Magnitude < 11 then
								cf = HIDE
							end
							Forms.put(slab, cf, size * (1 - 0.35 * fall))
							Forms.put(rim, cf, size * (1 - 0.35 * fall))
							Forms.fade(rim, ss(0.5, 1.1, t))
						end, 0.02 * (rows - i))
					end
				end
			end
			-- ГЛАВНОЕ: мир за его спиной рассечён наискосок. Пять огромных разрезов ложатся один за другим, средний самый большой, потом всё осыпается стеклом
			local B = shapes[#shapes].r
			local away = -flatDir(eye() - b)
			local right = V(-away.Z, 0, away.X)
			local g = ground(b + V(0, 1, 0))
			local mid = V(b.X, math.max(b.Y, g.Y), b.Z) + away * 9 + V(0, 5, 0)
			local lay = (right * 0.86 + UP * 0.5).Unit
			local off = (UP * 0.86 - right * 0.5).Unit
			if focus then
				Cine.hold(8, 0.85)
			end
			for i, e in LOW and { { 0, 1, 0 }, { 1, 0.62, 0.05 }, { -1, 0.7, 0.09 } } or { { 0, 1, 0 }, { 1, 0.72, 0.04 }, { -1, 0.8, 0.08 }, { 2, 0.45, 0.12 }, { -2, 0.5, 0.15 } } do
				local body, rim = hold("dusktear" .. i % 2 + 1, Dusk.VOID, NEON), hold("dusktearrim" .. i % 2 + 1, i == 1 and CREAM or i % 2 == 0 and ROSE or GOLD, NEON)
				local p = mid + off * e[1] * 5.2 + lay * (e[1] * 4) + away * math.abs(e[1]) * 1.2
				local long = B * 4.9 * e[2]
				local flip = i % 2 == 0 and -1 or 1
				Forms.act(0.62 - e[3] * 0.6, { body, rim }, function(t, k)
					local go = 1 - (1 - math.min(1, t / 0.07)) ^ 3 -- клинок прошёл из угла в угол
					local open = over(ss(0.03, 0.14, t)) * (1 - ss(0.55, 0.97, k) ^ 1.3)
					gash(body, rim, p - lay * flip * long * 0.5 * (1 - go), lay * flip, -away, long * go + 0.01, 0.04 + (i == 1 and 0.85 or 0.6) * open)
				end, e[3])
			end
			when(0.05, function()
				Dusk.spark(mid, 17, 0.45)
				Dusk.arcs(0.42, 4, function()
					return mid + lay * B * rng:NextNumber(-1.8, 1.8), mid + lay * B * rng:NextNumber(-1.4, 1.4) + off * rng:NextNumber(-10, 10)
				end, { gap = 0.07, w = 0.6 })
				local turn = rng:NextNumber(0, 6)
				Dusk.web(g, B * 1.25, { life = 0.18, run = 0.07, turn = turn })
				roll(g, rig, { rows = 4, high = 5 })
				Dusk.tiles(g, B * 1.25, { turn = turn, lift = steep and 4 or 8, hang = 0.28, wait = 0.06, out = 4, hero = rig and alive(rig) and g or nil })
			end)
			when(0.4, function()
				glass(CFrame.lookAt(mid, mid - away) * ANG(-PI / 2, 0, 0), B * 1.5, { life = 0.7, snap = 0.12, panes = 14, push = away * -9 + V(0, -6, 0), tint = ROSE, quick = true })
			end)
			-- паутина разрезов по всей дороге: каждый раскрылся и схлопнулся в нить
			for i, e in ipairs(web) do
				local a, b2 = hold("dusktear2", Dusk.VOID, NEON), hold("dusktearrim2", i % 3 == 0 and GOLD or i % 3 == 1 and CREAM or ROSE, NEON)
				local p = a0 + d * len * e.u + e.o
				local size = (eye() - p).Magnitude < 25 and 0.01 or 1 -- у самой камеры закрыл бы экран
				Forms.act(0.4, { a, b2 }, function(t)
					local o2 = over(ss(0, 0.07, t)) * (1 - ss(0.12, 0.38, t))
					local l = e.l * 0.75 * size * (0.95 + 0.5 * ss(0, 0.4, t))
					gash(a, b2, p, e.x, d, l, 0.05 + 1.15 * o2)
					Forms.fade(b2, ss(0.26, 0.38, t))
				end, 0.012 * i)
			end
			local side = V(-flatDir(d).Z, 0, flatDir(d).X)
			for i = 1, LOW and 2 or 4 do
				local g = ground(a0 + d * len * (i - 0.5) / (LOW and 2 or 4))
				local color, mat = kit.stuff(g)
				for _, k in { -1, 1 } do
					sand(g + side * k * 1.4 + V(0, 0.6, 0), side * k * rng:NextNumber(14, 22) * (steep and 1.5 or 1) + V(0, 3, 0), steep and 1.3 or 2.7, steep and 0.5 or 0.85, 0.02 * i)
					Forms.fling("flag" .. rng:NextInteger(1, 3), g + side * k * 1.6, side * k * rng:NextNumber(9, 17) + V(0, rng:NextNumber(12, 24), 0), V(1.6, 0.6, 1.4) * rng:NextNumber(0.6, 1.2), Swell.shade(color), { mat = mat, floor = g.Y + 0.2, life = 1.1 })
				end
			end
			if rig and alive(rig) then
				Light.flare(function()
					return alive(rig) and mouth(rig, 2.4) or b
				end, 6, GOLD, 0.24)
			end
			Fx.heroSound(heroId, "h2", (a0 + b) / 2)
			boom((a0 + b) / 2, 1.6, focus, 0.06)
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
		Dusk.web(c.feet, R * 0.95, { life = over_ - wind * 0.5, run = S.AnswerAt * 0.8, turn = c.turn, wait = wind * 0.5, base = base, hot = function(t)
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
				local near = (eye() - grip).Magnitude < 7 and 0 or 1 - (1 - flat) * ss(0.72, 0.93, o:Dot(flatDir(eye() - base.p))) -- у самой камеры и прямо перед героем клинок гаснет: его видно
				tops[i] = grip - down * 0.6
				sets[i](grip, down, y, l, (1 - fall) * (1 - q ^ 2) * near, math.max(tense * 0.6, c.ring, flat))
			end
		end)
		when(wind, function()
			if not alive(rig) then
				return
			end
			Fx.heroSound(heroId, "g3", base.p)
			Light.ripple(function()
				return CF(base.p + V(0, 0.3, 0))
			end, r0, r0 * 1.5, 0.3, ROSE, 0.4)
			for i = 1, few(10) do
				local o = round(i / few(10) * TAU)
				sand(base.p + o * r0 + V(0, 0.4, 0), o * 9, 1.8, 0.7)
			end
			Fx.addShake(0.25, base.p)
			-- одна золотая точка перед ним и дрожащий круг вокруг неё: он ждёт удара
			local dot, halo = Light.board("star", { bright = 1.6 }), Light.hoop("solid", { bright = 1.5 })
			Forms.act(S.AnswerAt, { dot, halo }, function(t, q)
				if not alive(rig) then
					return true
				end
				local seen = ss(0, 0.08, t) * (1 - ss(0.9, 1, q))
				local p = base.p + c.dir * r0 * 0.86 + V(0, 3.5 * k, 0)
				local beat = math.abs(math.sin(t * 9))
				Light.show(dot, p, (1.3 + 0.5 * beat) * k * seen + 0.01, GOLD, 1 - seen)
				Light.putHoop(halo, across(p, c.dir), (0.8 + 1.1 * ((t * 2.4) % 1)) * k + 0.05 * math.sin(t * 85), 0.1 * seen + 0.01, CREAM, 1 - seen * (1 - (t * 2.4) % 1))
			end)
		end)
		-- тишина: пыль вокруг повисла, тонкое кольцо дрожит на полу
		local n = few(12)
		local dust, info = {}, {}
		for i = 1, n do
			dust[i] = hold("cobble" .. i % 3 + 1, i % 5 == 0 and GOLD or SAND, i % 5 == 0 and NEON or SMOOTH)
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
				Light.putHoop(ring, CF(base.p + V(0, 0.3, 0)), r0 * (1.75 - 0.6 * tense) + 0.1 * math.sin(t * 80) * tense, 0.06 + 0.16 * tense, tense > 0.8 and CREAM or GOLD, 0.7 - 0.6 * tense)
			end
		end, wind * 0.6)
		if focus then
			Cine.night(0.6, over_ + 1.05, NIGHT)
			Cine.hold(-5, over_ - 0.02)
		end
	end
	function FIRE.answer(shapes, c, heroId, focus)
		local s, wave = shapes[1], shapes[2]
		local q = S.AnswerAt
		when(q, function()
			local g = c and c.base and c.base.p or ground(s.a)
			local color, mat = kit.stuff(g)
			local loud = c and c.answered -- его ударили: ответ громче, лишние кольца и столб света
			local base = lie(g, 1.4)
			local function floor(y)
				return function()
					return CF(base.p + V(0, y, 0))
				end
			end
			-- круговой удар: кольца по полу и два пояса в воздухе
			Light.ripple(floor(0.35), 2, wave.r * 1.05, 1, GOLD, 0.6)
			Light.ripple(floor(0.45), 1, s.r * 1.1, 0.5, CREAM, 0.45, { wait = 0.05 })
			Light.ripple(floor(0.4), 2, wave.r * 0.95, 0.7, ROSE, 0.6, { wait = S.AnswerLag })
			-- круговой удар клинком: два следа из волокон на разной высоте
			for i = 1, LOW and 1 or 2 do
				Dusk.arc(function()
					return CF(base.p + V(0, 1.4 + 2.2 * i, 0)) * ANG(PI / 2 + 0.12 * (i * 2 - 3), 0, 0) * ANG(0, 0, i * PI)
				end, s.r * (1.12 - 0.12 * i), 0.42, { sweep = 5, wait = 0.03 * i - 0.03, color = i == 1 and ROSE or GOLD })
			end
			-- пол вокруг раскрывается, как бутон: большие плиты встают по кругу и падают наружу. Со стороны камеры их нет
			local lens2 = flatDir(eye() - g)
			local petals = LOW and 7 or 11
			for i = 1, petals do
				local o = round((i + 0.3 * (i % 2)) / petals * TAU)
				if o:Dot(lens2) > 0.42 then
					continue
				end
				local pg = ground(g + o * s.r * 0.8 + V(0, 2, 0))
				if math.abs(pg.Y - g.Y) > 9 then
					pg = V(pg.X, g.Y, pg.Z)
				end
				local id = i % 3 + 1
				local slab, rim = hold("page" .. id, color, mat), hold("pagerim" .. id, i % 2 == 0 and GOLD or ROSE, NEON)
				local size = V(rng:NextNumber(10, 14.5) * (loud and 1.2 or 1), 8, TAU * s.r * 0.8 / petals * 1.25)
				local face = CFrame.fromMatrix(Vector3.zero, o, UP, o:Cross(UP))
				local top = rng:NextNumber(0.85, 1.15)
				Forms.act(1.45, { slab, rim }, function(t)
					local up, fall = over(ss(0, 0.16, t)), ss(0.62, 1.35, t) ^ 2
					local cf = CF(pg + o * (1.5 * up + 3 * fall) + V(0, -0.4 - 6 * fall, 0)) * face * ANG(0, 0, top * up - 0.75 * fall + 0.02 * math.sin(t * 60) * math.exp(-t * 6))
					Forms.put(slab, cf, size * (1 - 0.3 * fall))
					Forms.put(rim, cf, size * (1 - 0.3 * fall))
					Forms.fade(rim, ss(0.45, 1.1, t))
				end, 0.05 + 0.02 * (i % 3))
			end
			roll(g, c and c.rig, { rows = LOW and 4 or 5, high = loud and 8 or 6, speed = 52, life = 1 })
			if focus then
				Cine.hold(8, 0.9)
			end
			-- пол разлетается плитами по горящей сети, плиты висят и только потом падают
			Dusk.tiles(g, s.r * 0.95, { turn = c and c.turn, lift = loud and 13 or 10, hang = loud and 0.45 or 0.28, run = 0.16, out = 4, hero = g })
			Dusk.spark(g + V(0, 3.2, 0), loud and 21 or 15, 0.42)
			local m = LOW and 4 or 7
			for i = 1, m do
				local o = round((i + rng:NextNumber(-0.3, 0.3)) / m * TAU)
				Dusk.bolt(g + o * 2.5 + V(0, 3, 0), ground(g + o * s.r * rng:NextNumber(0.85, 1.15) + V(0, 2, 0)), { w = 1, life = 0.32, wait = 0.02 * i })
			end
			for i = 1, few(18) do
				local o = round((i + rng:NextNumber(-0.3, 0.3)) / few(18) * TAU)
				local lens = flatDir(eye() - g)
				sand(g + o * 5 + V(0, 0.8, 0), o * rng:NextNumber(24, 34), o:Dot(lens) > 0.5 and 1.8 or 3.6, 1)
			end
			Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = few(18), r = 5, speed = 23, size = 1.1, slab = 0.25, open = true })
			for i = 1, few(20) do
				local o = round(i * 2.4)
				grit(g + o * 4 + V(0, rng:NextNumber(1, 6), 0), o * rng:NextNumber(40, 75), rng:NextNumber(0.35, 0.6), rng:NextNumber(0.25, 0.45), true)
			end
			Swell.rays(g, few(10), s.r * 0.7, 14, 0.45, GOLD)
			Light.flare(g + V(0, 3.4, 0), loud and 14 or 9, loud and CREAM or GOLD, 0.26)
			if loud then
				-- по нему успели ударить: кадр тушью, и с неба по кругу бьют молнии
				if focus and c.rig then
					Cine.frames(Dusk.who(c.rig), { { sec = 0.08, paper = "black" }, { sec = 0.07, paper = "white", tint = PAPER } }, g + V(0, 3, 0), g)
				end
				local high = math.min(34, kit.room(g + V(0, 5, 0), 34) + 5)
				-- молнии уже после рисованных кадров и только сбоку и сзади: между камерой и героем они закрыли бы его
				local lens, m2 = flatDir(eye() - g), LOW and 3 or 5
				local from = math.atan2(lens.X, lens.Z)
				for i = 1, m2 do
					local a = from + PI + ((i - 0.5) / m2 - 0.5) * 3.9
					local o = V(math.sin(a), 0, math.cos(a)) * s.r * 0.95
					Dusk.bolt(g + o * 1.25 + V(0, high, 0), g + o, { w = 0.55, life = 0.38, wait = 0.12 + 0.05 * (i * 2 % m2) })
				end
				Dusk.thorns(g + V(0, 1, 0), s.r * 0.9, { life = 0.5 })
				for i = 1, 3 do
					Light.ripple(floor(1.5 + 2.4 * i), 2, s.r * (1.7 - 0.25 * i), 0.7, i == 2 and CREAM or GOLD, 0.55, { wait = 0.04 * i })
				end
			end
			Fx.heroSound(heroId, "h3", g)
			boom(g, loud and 2.1 or 1.7, focus, 0.06)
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
				Light.ripple(across(p, d), 0.4, 3.2, 0.3, GOLD, 0.35)
				Light.ripple(across(p, d), 0.2, 2.1, 0.16, CREAM, 0.5, { wait = 0.05 })
				-- четыре длинные иглы поперёк удара и пять медленных искр, которые падают
				local wall = look(p, d)
				for i = 1, 4 do
					local a = i * PI / 2 + 0.5
					local x = wall:VectorToWorldSpace(V(math.cos(a), math.sin(a), 0)) * (i % 2 == 0 and 4.6 or 3)
					local pin = Light.line("solid", { bright = 1.8 })
					Forms.act(0.24, { pin }, function(_, q)
						local go = 1 - (1 - q) ^ 3
						Light.put(pin, p + x * go * 0.55, p + x * (0.25 + go), 0.3 * (1 - q), 0.02, i % 2 == 0 and CREAM or GOLD, q * q)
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
	-- SPLIT DUSK
	function READY.valley(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local feet = c.feet
		-- из рук до неба вырастает клинок и вместе с замахом рушится вперёд
		local tall = math.min(kit.room(feet + V(0, 6, 0), 40) + 4, 30 * k)
		tall = math.max(9 * k, Dusk.fit(feet + V(0, 11 * k, 0), UP, tall, 0.95)) -- остриё с искрой видно на экране
		heave(c, wind, 20, 17, 11, 2.6)
		-- присел: пол под ним просел волной. Оттолкнулся: пыль и кольцо остались внизу
		when(wind * 0.33, function()
			if not alive(rig) then
				return
			end
			for i = 1, few(12) do
				local o = round(i / few(12) * TAU)
				sand(feet + o * 2 + V(0, 0.5, 0), o * rng:NextNumber(18, 28), 2.6, 0.7)
			end
			local at = lie(feet, 1)
			Light.ripple(function()
				return CF(at.p + V(0, 0.3, 0))
			end, 2, 15, 0.45, CREAM, 0.5)
			boom(feet, 0.6, focus)
		end)
		local list, set = saber(0.55)
		local f0 = c.dir
		Forms.act(wind + 0.24, list, function(t)
			if not alive(rig) then
				return true
			end
			local born = over(ss(wind * 0.35, wind * 0.72, t))
			local a = -0.18 * ss(wind * 0.5, wind * 0.9, t) + (PI / 2 + 0.22) * math.clamp((t - (wind - 0.12)) / 0.12, 0, 1) ^ 1.6
			local d2, y = UP * math.cos(a) + f0 * math.sin(a), UP * math.sin(a) - f0 * math.cos(a)
			local hot = 0.5 + 0.5 * math.sin(t * 40) * ss(wind * 0.7, wind, t)
			set(mouth(rig, 0.4) + d2 * 1.6 * k, d2, y, tall * born + 0.01, math.min(1, born) * (1 - ss(wind + 0.04, wind + 0.24, t)), hot)
		end)
		gleam(rig, wind * 0.72, wind * 0.2)
		-- на острие зажглась искра, из неё в небо и в землю бьют молнии
		local function crown(t)
			local born = over(ss(wind * 0.35, wind * 0.72, t))
			local a = -0.18 * ss(wind * 0.5, wind * 0.9, t)
			return mouth(rig, 0.4) + (UP * math.cos(a) + f0 * math.sin(a)) * tall * born
		end
		Dusk.spark(function(t)
			return alive(rig) and t < wind - 0.08 and crown(t) or nil
		end, 10, wind + 0.2, { hold = wind - 0.02 })
		local sky = math.min(26, kit.room(feet + V(0, 6, 0), 60) - tall + 6)
		Dusk.arcs(wind - 0.1, 5, function(i, t)
			if not alive(rig) or t < wind * 0.5 then
				return nil
			end
			local top = crown(t)
			if i % 2 == 0 and sky > 6 then
				return top + V(rng:NextNumber(-16, 16), sky, rng:NextNumber(-16, 16)), top
			end
			local o = round(rng:NextNumber(0, TAU)) * rng:NextNumber(7, 13)
			return top, flatDir(eye() - feet):Dot(o.Unit) < 0.5 and feet + o or nil
		end, { gap = 0.08, w = 0.55 })
		-- по краям будущей долины ползут две трещины: видно, куда отходить. Бьёт под себя: их нет
		local s, R = shapes[1], shapes[2].r
		local flat = s.far * V(s.d.X, 0, s.d.Z).Magnitude
		if flat > 14 then
			local parts = LOW and 3 or 5
			local side = V(-c.dir.Z, 0, c.dir.X)
			for _, sgn in { -1, 1 } do
				local rows, pts = {}, {}
				for i = 0, parts do
					local u = i / parts
					local p = feet + c.dir * (3 + (flat - 3) * u) + side * sgn * R * (0.75 + 0.3 * u) + side * rng:NextNumber(-0.7, 0.7)
					local y = feet.Y + u * s.far * s.d.Y
					pts[i] = (kit.ground(V(p.X, math.max(y, feet.Y - 20) + 7, p.Z), 26) or p) + V(0, 0.25, 0)
					rows[i + 1] = i > 0 and Light.line("solid", { bright = 1.3 }) or nil
				end
				local use = {}
				for i = 1, parts do
					use[i] = rows[i + 1]
				end
				local begin = wind * 0.33
				Forms.act(wind + S.ValleyOpen - begin, use, function(t)
					local run = ss(0, wind * 0.3, t) * parts
					local out = 1 - ss(wind + S.ValleyOpen - begin - 0.12, wind + S.ValleyOpen - begin, t)
					for i = 1, parts do
						local q = math.clamp(run - i + 1, 0, 1)
						if q < 0.02 then
							Light.off(use[i])
						else
							Light.put(use[i], pts[i - 1], pts[i - 1]:Lerp(pts[i], q), 0.2 * out, 0.2 * out * (1 - 0.6 * q), ROSE, 0.25 + 0.15 * math.sin(t * 22 + i))
						end
					end
				end, begin)
			end
		end
		-- песок поднимается с земли столбиками
		local n = few(12)
		local lines, info = {}, {}
		for i = 1, n do
			lines[i] = hold("needle", i % 3 == 0 and CREAM or (i % 3 == 1 and GOLD or SAND), NEON)
			info[i] = { p = feet + round(i * 2.4) * rng:NextNumber(3.2, 11), at = rng:NextNumber(0, 0.5), v = rng:NextNumber(7, 14), l = rng:NextNumber(1, 2.6) }
		end
		Forms.act(wind, lines, function(t, q)
			for i, h in ipairs(lines) do
				local e = info[i]
				local u = math.max(0, t - e.at)
				local w = 0.13 * ss(0, 0.1, u) * (1 - ss(0.86, 1, q))
				Forms.put(h, look(e.p + V(0, u * e.v, 0), UP), V(w, w, e.l))
			end
		end)
		for i = 1, few(8) do
			local o = round(i / few(8) * TAU)
			sand(feet + o * 7 + V(0, 0.4, 0), o * -6 + V(0, 2, 0), 2, 0.9, 0.1 + 0.05 * i)
		end
		if focus then
			Cine.night(0.66, wind + S.ValleyShut + 1.3, NIGHT) -- темно, пока открыт разлом: на светлом небе он теряется
			-- присел: камера ближе, видно, как он сжался. Взлетел: отъезжает за ним
			Cine.hold(-9, wind * 0.5)
			when(wind * 0.5, function()
				Cine.hold(1, wind * 0.5 - 0.02)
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
		local T, RUN = S.ValleyOpen, S.ValleyRun
		-- где идёт линия: вперёд от ног до конца удара. Бьёт вниз: через точку под прицелом, вокруг героя
		local flatLen = far * V(d.X, 0, d.Z).Magnitude
		local steep = flatLen < 14
		local from, len = 3, flatLen - 3
		if steep then
			from, len = -9, 24
		end
		local N = LOW and 6 or 10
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
					local w = (0.5 - 0.26 * hush + 0.05 * math.sin(t * 120 + i) * hush) * (1 - gone)
					Light.put(list[i], p, q, w, w, CREAM, 0.05)
					Light.put(list[N + i], p, q, 4.5 * (1 - hush * 0.6), 4.5 * (1 - hush * 0.6), ROSE, 0.35 + 0.3 * hush)
				end
			end
		end)
		local tip = spine(0) + V(0, 0.6, 0) -- сюда вошёл клинок
		Light.flare(tip, 7, GOLD, 0.22)
		for i = 1, few(8) do
			sand(tip, ANG(0, i / few(8) * TAU, 0) * f * 9, 1.8, 0.6)
		end
		-- рухнул с неба: земля под ним просела и пошла волной, разлетелась пыль
		roll(feet, rig, { rows = 3, high = 3.5, speed = 40, life = 0.7 })
		Dusk.spark(tip, 14, 0.34)
		Light.ripple(CF(feet + V(0, 0.4, 0)), 3, 20, 0.45, CREAM, 0.6)
		for i = 1, few(14) do
			local o = round(i / few(14) * TAU)
			sand(feet + o * 3 + V(0, 0.6, 0), o * rng:NextNumber(24, 36), 3, 0.8)
		end
		boom(tip, 1.3, focus, 0.05)
		if focus then
			Cine.hold(-4, T - 0.04)
			when(T, function()
				Cine.hold(12, S.ValleyShut - T + 0.7) -- обзор шире: разлом и вся яма видны целиком
			end)
		end
		-- перед самым раскрытием по шву от героя вдаль пробегает тень
		local shadow = Light.line("solid", { bright = 1, le = 0, z = 0.35 })
		Forms.act(T, { shadow }, function(t)
			local go = ss(T * 0.45, T * 0.98, t)
			if go < 0.03 then
				return Light.off(shadow)
			end
			local a, b = spine(math.max(0, go - 0.35)), spine(go)
			Light.put(shadow, a + V(0, 0.3, 0), b + V(0, 0.3, 0), 0.2, 1.5, SHADE, 0.6, 0.05)
		end)
		for i = 1, LOW and 1 or 3 do
			local e = spots[math.clamp(math.floor(N * (0.2 + 0.28 * i)), 1, N)]
			local rock = hold("flag" .. i, Swell.shade(e.color), e.mat)
			local k = i % 2 == 0 and 1 or -1
			Forms.act(T + 0.7, { rock }, function(t)
				local u = math.max(0, t - T - RUN * e.far)
				local p = e.base.p + side * k * (2 + 26 * u) + V(0, 0.2 + 2.2 * ss(0.1, T, t) + 26 * u - 44 * u * u, 0)
				Forms.put(rock, CF(p) * ANG(0.3 * t + 9 * u, i + 0.5 * t, 0.4 * t + 6 * u), V(1.7, 0.6, 1.4) * ss(0.08, 0.2, t) * (1 - ss(0.5, 0.7, u)) + Vector3.one * 0.001)
			end)
		end
		-- песчинки над линией замерли
		local n = few(10)
		local grains, info = {}, {}
		for i = 1, n do
			grains[i] = hold("cobble" .. i % 3 + 1, i % 4 == 0 and GOLD or SAND, i % 4 == 0 and NEON or SMOOTH)
			info[i] = { u = (i - 0.5) / n, x = rng:NextNumber(-4, 4), y = rng:NextNumber(0.8, 5), z = rng:NextNumber(0.15, 0.42) }
		end
		Forms.act(T + 0.8, grains, function(t)
			for i, h in ipairs(grains) do
				local e = info[i]
				local u = math.max(0, t - T - RUN * e.u)
				local p = spine(e.u) + side * (e.x + (e.x > 0 and 34 or -34) * u) + V(0, e.y * ss(0, 0.16, t) + 16 * u - 30 * u * u, 0)
				Forms.put(h, CF(p) * ANG(i + u * 8, i * 2, u * 5), Vector3.one * (e.z * ss(0.02, 0.12, t) * (1 - ss(0.25, 0.5, u)) + 0.001))
			end
		end)

		-- НЕБО РВЁТСЯ: линия добежала до конца и полезла вверх. Висит светящейся нитью, из неё растут волоски, на миг всё становится рисунком тушью, и она раскрывается
		local back = -flatDir(eye() - feet)
		local root = steep and feet + back * 9 or spine(1)
		local right = V(-back.Z, 0, back.X)
		local way = (UP + right * (steep and 0.5 or 0.62)).Unit
		local L = math.max(16, Dusk.fit(root, way, math.min(kit.room(root + V(0, 5, 0), 60) + 5, steep and 36 or 60), 1.35))
		local shift
		root, shift = Dusk.clear(root - way * L * 0.06, root + way * L * 0.5)
		L *= shift
		local heart = root + way * L * 0.5
		local SHUT = S.ValleyShut
		Dusk.tear(root, way, L, { open = T, life = SHUT + 0.05, wide = 1.7, rise = 0.16, swell = 0.35, shut = 0.16 })
		-- за главным небо рвётся ещё в двух местах: каждый следующий ниже и дальше
		for i, e in LOW and { { -1, 0.62, 0.1 } } or { { -1, 0.66, 0.08 }, { 1, 0.5, 0.18 } } do
			local lean = (UP + right * (e[1] > 0 and 1.15 or -0.35)).Unit
			local p = root + right * e[1] * L * (e[1] > 0 and 0.5 or 0.36) + back * 5
			Dusk.tear(p, lean, L * e[2], { open = T + e[3], life = SHUT + 0.02 * i, wide = 1.35, rise = 0.2, swell = 0.3, shut = 0.18 })
		end
		if focus and rig then
			when(T - 0.2, function()
				if alive(rig) then
					Cine.frames(Dusk.who(rig), { { sec = 0.1, paper = "black" }, { sec = 0.1, paper = "white", tint = PAPER } }, heart, feet)
				end
			end)
		end
		Swell.lamp(SHUT + 0.4, 60, GOLD, function(t)
			return root + way * L * 0.3 - back * 4, Fx.lux(2.1 * ss(T, T + 0.08, t) * (1 - ss(SHUT, SHUT + 0.35, t)))
		end)
		-- там, где в землю вошёл нижний конец, по ней ползёт горящая сеть
		local low = steep and feet + f * 2 or spots[N].base.p
		local turn = rng:NextNumber(0, 6)
		local wideWeb = R * (steep and 1.35 or 1.5)
		Dusk.web(low, wideWeb, { life = T + RUN, run = T * 0.8, turn = turn, wait = 0.06, base = { p = low }, hot = function(t)
			return 0.3 + 0.7 * ss(0.1, T, t)
		end })
		-- раскрылась: круг света, искра, осколки неба летят на нас
		when(T, function()
			Dusk.spark(heart, 22 * shift, 0.45)
			Light.ripple(CFrame.lookAt(heart, eye()) * ANG(PI / 2, 0, 0), L * 0.12, L * 0.62, 0.5, CREAM, 0.4)
			glass(CFrame.lookAt(heart + back * 1.5, eye()) * ANG(-PI / 2, 0, 0), L * 0.62, { life = 0.9, snap = 0.32, panes = 16, push = back * -16 + V(0, -4, 0), tint = ROSE })
		end)
		-- пока он открыт, из него бьют молнии по земле
		when(T, function()
			Dusk.arcs(SHUT - T, 5, function(i, t)
				local u = rng:NextNumber(0.15, 0.85)
				local a = root + way * L * u + right * rng:NextNumber(-0.06, 0.06) * L
				if i % 3 == 0 then
					return a, a + (right * (rng:NextNumber() < 0.5 and -1 or 1) + UP * rng:NextNumber(-0.4, 0.7)).Unit * L * rng:NextNumber(0.3, 0.55)
				end
				return a, spine(rng:NextNumber(0.35, 1)) + side * rng:NextNumber(-1, 1) * R * 1.3
			end, { gap = 0.1, w = 0.5 })
		end)

		-- ЗЕМЛЯ РАСКРЫВАЕТСЯ: плиты с двух сторон встают, как страницы, посередине остаётся пустая линия
		local wide = 17 -- плита длиной в три блока
		for i, e in spots do
			local at = T + RUN * e.far
			local might = steep and 1.1 or 0.8 + 0.95 * math.sin(PI * math.clamp(0.08 + 0.72 * e.far, 0, 1)) -- ближние ниже, самые высокие за серединой
			local crest = not steep and i == N -- последняя пара
			when(at, function()
				local p = e.base.p
				if e.hero < 9 or steep and (p - feet):Dot(back) < -1 then
					return -- под самим героем земля цела, а бьёт вниз: плиты между ним и камерой закрыли бы его
				end
				for q, k in { -1, 1 } do
					local id = (i + q) % 3 + 1
					local slab, rim = hold("page" .. id, e.color, e.mat), hold("pagerim" .. id, i % 2 == 0 and GOLD or CREAM, NEON)
					local tall = 1.02 - 0.3 * e.far + rng:NextNumber(-0.08, 0.08) -- дальние раскрыты шире ближних
					local size = V(wide * rng:NextNumber(0.9, 1.1) * might, 10, step * (crest and 1.6 or 1.3))
					local out = crest and (side * k + f * 0.75).Unit or side * k -- гребень в конце раздваивается наружу
					local face = CFrame.fromMatrix(Vector3.zero, out, UP, out:Cross(UP))
					local wob = rng:NextNumber(0, 6)
					local glow = Light.line("glow", { bright = 1.4 })
					local rim_ = { p = V(p.X, math.max(p.Y, feet.Y + math.min(0, s.far * d.Y * e.far)), p.Z) } -- край ямы: вместе с дном плита не проваливается
					local held = SHUT - at -- стоят, пока открыт разлом, и рушатся вместе с ним
					Forms.act(held + 0.75, { slab, rim, glow }, function(t)
						local open = over(ss(0, 0.17, t))
						local fall = ss(held, held + 0.6, t) ^ 2
						local a = tall * open + 0.025 * math.sin(t * 60 + wob) * math.exp(-t * 6) + 0.55 * fall
						local cf = CF(rim_.p + side * k * (R * 0.62 + 1.5 * open + 5 * fall) + V(0, -0.4 * open - 7 * fall, 0)) * face * ANG(0, 0, a)
						if (eye() - cf * V(size.X * 0.5, 0, 0)).Magnitude < 9 then
							cf = HIDE -- плита встала прямо у камеры: закрыла бы весь экран
						end
						Forms.put(slab, cf, size * (1 - 0.35 * fall))
						Forms.put(rim, cf, V(size.X, size.Y, size.Z) * (1 - 0.35 * fall))
						-- верхний край плиты горит, пока она стоит: по нему читается вся лестница страниц
						local lit = 1 - ss(0.25, 0.9, t)
						if lit > 0.01 and cf ~= HIDE then
							local x = size.X * 0.93
							Light.put(glow, cf * V(x, 0, -size.Z * 0.42), cf * V(x, 0, size.Z * 0.42), 1.5 * lit * open + 0.02, 1.5 * lit * open + 0.02, k > 0 and GOLD or ROSE, 0.15 + 0.85 * (1 - lit))
						else
							Light.off(glow)
						end
						Forms.fade(rim, ss(held, held + 0.5, t))
					end)
					-- за плитами уходит песчаный вал и летят камни
					for _ = 1, LOW and 1 or 2 do
						sand(p + side * k * wide * rng:NextNumber(0.7, 1.2) + f * rng:NextNumber(-0.6, 0.6) * step + V(0, rng:NextNumber(0.4, 2), 0), side * k * rng:NextNumber(10, 34) + f * rng:NextNumber(-7, 7) + V(0, rng:NextNumber(2, 11), 0), rng:NextNumber(1.1, 2.9), rng:NextNumber(0.6, 1.1), rng:NextNumber(0.04, 0.14))
					end
					if not LOW or i % 2 == 0 then
						Forms.fling("cobble" .. rng:NextInteger(1, 3), p + side * k * 3, side * k * rng:NextNumber(12, 24) + V(0, rng:NextNumber(20, 38), 0), rng:NextNumber(0.8, 1.9), Swell.shade(e.color), { mat = e.mat, floor = p.Y + 0.2, life = 1.4 })
						Forms.fling("flag" .. rng:NextInteger(1, 3), p + side * k * 2, side * k * rng:NextNumber(8, 16) + V(0, rng:NextNumber(24, 40), 0), V(2, 0.8, 1.7) * rng:NextNumber(0.6, 1.1), Swell.shade(e.color), { mat = e.mat, floor = p.Y + 0.2, life = 1.4 })
					end
				end
				local seam = Light.line("glow", { bright = 1.7 })
				Forms.act(SHUT - at + 0.5, { seam }, function(t)
					local k = over(ss(0, 0.16, t)) * (1 - ss(SHUT - at, SHUT - at + 0.45, t))
					Light.put(seam, e.base.p - f * step * 0.75 + V(0, 0.5, 0), e.base.p + f * step * 0.75 + V(0, 0.5, 0), 15 * k + 0.05, 15 * k + 0.05, i % 2 == 0 and ROSE or GOLD, 0.15 + 0.3 * ss(0.3, 1, t))
				end)
				-- в каждую вторую пару бьёт молния из разлома
				if i % 2 == 0 then
					Dusk.bolt(root + way * L * rng:NextNumber(0.3, 0.7), e.base.p, { w = 0.6, life = 0.24 })
				end
				if i % 4 == 0 then
					Light.ripple(across(p + V(0, 2.5, 0), f), 2.5, R * (1.5 + 0.5 * e.far), 0.5, i % 8 == 0 and CREAM or GOLD, 0.4)
				end
				Fx.addShake(0.3, p)
			end)
		end
		when(T, function()
			Fx.heroSound(heroId, "h4", spine(0.4))
			boom(spine(0.35), 1.7, focus, 0.05)
			roll(spine(steep and 0.4 or 0.6), rig, { rows = 5, high = 6, speed = 58, life = 0.95 })
			if steep then
				Swell.rays(feet + f * 3, few(12), 4, 16, 0.5, GOLD)
			end
		end)
		-- земля раскрылась до конца: пол вырывает плитами, и их тянет к разлому. Висят, пока он открыт
		when(T + RUN, function()
			local left = SHUT - T - RUN
			Dusk.tiles(low, wideWeb, { turn = turn, lift = steep and 6 or 13, hang = left - 0.3, run = 0.14, out = 4, pull = not steep and heart or nil, lens = steep and 0.9 or 0.5, hero = steep and feet or nil, blast = 55 })
			-- камни и пыль со всей ямы летят в него всё быстрее
			for i = 1, few(26) do
				local h = hold((i % 3 == 0 and "flag" or "cobble") .. i % 3 + 1, Swell.shade(spots[i % N + 1].color), spots[i % N + 1].mat)
				local from_ = spine(rng:NextNumber(0.1, 1)) + side * rng:NextNumber(-1, 1) * R * 1.1
				local to_ = root + way * L * rng:NextNumber(0.25, 0.75)
				local late, z, bend = rng:NextNumber(0, 0.45), rng:NextNumber(0.8, 2.2), rng:NextNumber(-7, 7)
				Forms.act(left, { h }, function(t)
					local u = math.clamp((t - late) / (left - late), 0, 1)
					local p = from_:Lerp(to_, u ^ 2.2) + right * bend * math.sin(u * PI) + V(0, 3 * math.sin(u * PI), 0)
					local size = z * ss(0, 0.12, u) * (1 - ss(0.82, 1, u)) + 0.001
					Forms.put(h, (eye() - p).Magnitude < 8 and HIDE or CF(p) * ANG(i + t * 5, i * 2, t * 4), V(1.1, 0.7, 1) * size)
				end)
			end
			if focus then
				Cine.punch(3)
			end
		end)
		-- РАЗЛОМ ЗАХЛОПНУЛСЯ: герой вырвал меч из земли, и всё, что в нём было, вышло одним взрывом
		when(SHUT, function()
			local last = shapes[#shapes]
			local W = last.r
			local p = steep and feet + back * 11 + V(0, 10, 0) or V(last.a.X, math.max(last.a.Y, feet.Y + math.min(0, d.Y * far * 0.4)), last.a.Z) + V(0, 6, 0)
			local g = steep and low or ground(p)
			local rim_ = V(g.X, math.max(g.Y, p.Y - 7), g.Z) -- край ямы
			local color, mat = spots[N].color, spots[N].mat
			if focus and rig and alive(rig) then
				Cine.frames(Dusk.who(rig), { { sec = 0.08, paper = "black" } }, p, feet)
			end
			-- огромный разрез от края до края и поперёк него второй, из точки лезут шипы
			for i = 1, 2 do
				local body, rim = hold("dusktear" .. i, Dusk.VOID, NEON), hold("dusktearrim" .. i, i == 1 and CREAM or GOLD, NEON)
				local lay = i == 1 and (right * 0.97 + UP * 0.22).Unit or (UP * 0.9 - right * 0.45).Unit
				Forms.act(0.75, { body, rim }, function(t, q)
					local go = 1 - (1 - math.min(1, t / 0.08)) ^ 3
					gash(body, rim, p + back * i, lay, -back, W * (i == 1 and 5 or 2.9) * go + 0.01, 0.04 + 0.7 * over(ss(0, 0.12, t)) * (1 - ss(0.45, 0.98, q) ^ 1.3))
				end, 0.05 * (i - 1))
			end
			Dusk.spark(p, 34, 0.55)
			Dusk.thorns(p + back * 2, W * (steep and 1.1 or 1.5), { life = 0.6, wait = 0.04 })
			glass(CFrame.lookAt(p + back * 2, eye()) * ANG(-PI / 2, 0, 0), W * 1.7, { life = 1, snap = 0.22, panes = 18, push = back * -20 + V(0, -3, 0), tint = ROSE })
			Light.flare(p, 26, GOLD, 0.34)
			-- по всей делянке катится вал, за ним кольца света и пыль
			roll(rim_, rig, { rows = 6, high = 9, speed = 62, life = 1.15 })
			for i = 1, 3 do
				Light.ripple(CF(rim_ + V(0, 0.5, 0)), 4, W * (1.6 + 0.9 * i), 0.55 + 0.2 * i, i == 2 and CREAM or i == 1 and GOLD or ROSE, 0.9, { wait = 0.06 * (i - 1) })
			end
			for i = 1, LOW and 4 or 7 do
				local o = round(i / 7 * TAU + turn) * W * rng:NextNumber(0.8, 1.5)
				Dusk.bolt(p, ground(rim_ + o + V(0, 3, 0)), { w = 0.7, life = 0.36, wait = 0.025 * i })
			end
			Swell.rocks(rim_ + V(0, 1, 0), color, mat, { n = few(26), r = W * 0.8, speed = 56, size = 3, slab = 0.4, open = true })
			Swell.rays(rim_, few(14), W * 0.8, 26, 0.8, GOLD)
			for i = 1, few(11) do
				local o = round(i / few(11) * TAU)
				local near = o:Dot(flatDir(eye() - rim_)) > 0.5
				sand(rim_ + o * W * 0.6 + V(0, 1.5, 0), o * rng:NextNumber(34, 50) + V(0, 5, 0), near and 1.2 or 4, 0.75, 0.02 * (i % 4))
			end
			for i = 1, few(22) do
				grit(p, (rng:NextUnitVector() - back * 0.3 + UP * 0.4) * rng:NextNumber(40, 90), rng:NextNumber(0.5, 0.9), rng:NextNumber(0.4, 0.8), true)
			end
			Fx.heroSound(heroId, "h1", p)
			boom(p, 2.6, focus, 0.07)
			-- тихий хвост: сверху ещё секунду сыплется песок
			for i = 1, few(16) do
				when(0.3 + 0.05 * i, function()
					local u = rng:NextNumber(0.05, 1)
					local at = spine(u) + side * rng:NextNumber(-10, 10) + V(0, rng:NextNumber(11, 18), 0)
					if (eye() - at).Magnitude > 9 then
						grit(at, V(rng:NextNumber(-2, 2), -4, rng:NextNumber(-2, 2)), rng:NextNumber(0.3, 0.6), 0.9, i % 3 == 0)
					end
				end)
			end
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
