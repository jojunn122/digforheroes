-- MORROW, THE CRIMSON KING: большие сцены. edge: удар ярости Edge of the World, enter: выход с корабля, fallen: смерть.
-- Помощники (молния, взрыв, разлом, корабль) приходят из Crimson одной таблицей T. Камеру, полосы, имя и SKIP даёт Intro.reel, позы в shared/Beast (ACTS).
-- Сцену в мире видят все, камеру берут только у того, кому это можно. SKIP возвращает камеру, а сцена в мире доигрывает: урона от неё нет.
local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Balance)

return function(Fx, part, kit, T)
	local Show = {}
	local Forms, Light, Cine = T.Forms, Fx.Light, Fx.Cine
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local rng = Random.new()
	local LOW = kit.QUALITY < 1
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local INK, SUN, PALE = Color3.fromHex("0C0609"), Color3.fromHex("FFE6A8"), Color3.fromHex("FFF4DC")
	local HIDE = CF(0, 1e4, 0)
	local UP = V(0, 1, 0)
	local PI, TAU = math.pi, math.pi * 2
	local sin, cos, min, max, clamp = math.sin, math.cos, math.min, math.max, math.clamp
	local ss, over = Forms.ss, Forms.over
	local form, when, zap, strike, spike, boom, wave, pillar, fissure, rocks, slab, feel, sound, blade, chest, embers = T.form, T.when, T.zap, T.strike, T.spike, T.boom, T.wave, T.pillar, T.fissure, T.rocks, T.slab, T.feel, T.sound, T.blade, T.chest, T.embers
	local DEF = Balance.WBById.morrow
	local R, PLAZA = Balance.WB.Field, Balance.WB.Plaza -- круг боя и вся площадь
	local EDGE
	for _, s in Balance.MorrowSkills do
		EDGE = s.id == "edge" and s or EDGE
	end
	local function flat(v)
		return V(v.X, 0, v.Z)
	end
	local function eye()
		return workspace.CurrentCamera.CFrame.Position
	end

	---------------------------------------------------------------------------
	-- EDGE OF THE WORLD. Один образ: сабля становится чёрным клинком до неба и разрубает площадь, а за ней и небо. Молний почти нет: здесь работают
	-- клинок, вес и земля. Потом обе половины встают дыбом и рвутся, цел только сам разрез: он светится тёплым
	local TALL, FALL = 150, 0.42 -- высота клинка, сколько секунд падает
	function Show.edge(m, shapes, tele, o)
		if o.rest then
			return Show.halves(m, shapes[1], tele)
		end
		local own, P = T.fight(), T.paint()
		local a, b = o.back, shapes[1].b
		local d = flat(b - a).Unit
		local g = shapes[1].a
		local rig = m.rig
		rig:perform("edge", tele, nil, tele + EDGE.lag + 0.5)
		Cine.hold(9, tele) -- обзор чуть шире: клинок виден до острия
		sound("w12", m.pos)
		Cine.night(0.2, tele + EDGE.lag + 0.7, P.night)
		T.press(tele)
		T.charge(m, function()
			return blade(m, 0.5)
		end, 22, tele * 0.3)
		local born, top = tele * 0.2, tele * 0.5 -- вырос из сабли, упёрся в небо
		local black, rim, halo = form("kingblade1", INK, SMOOTH), form("kingrim1", P.glow), Light.line("glow", { bright = 1.5 })
		local list, ghosts = { black, rim, halo }, {}
		for i = 1, LOW and 1 or 3 do
			ghosts[i] = form("kingrim1", P.glow, nil, 0.35 + 0.15 * i)
			list[3 + i] = ghosts[i]
		end
		-- клинок на замахе отведён вбок и назад: стоял бы прямо, ушёл бы за верх экрана, а так игрок видит его весь, до острия. Потом через верх вперёд до пола
		local right = UP:Cross(d)
		local START, AIM = (UP * 0.8 - right * 0.45 - d * 0.35).Unit, (UP * 0.4 - right * 0.88 - d * 0.28).Unit
		local base
		local function place(t, tall)
			local q = clamp((t - (tele - FALL)) / FALL, 0, 1)
			local up = START:Lerp(AIM, ss(born, top, t))
			if q > 0 then
				local w = -0.5 + (PI / 2 + 0.55) * clamp((q - 0.3) / 0.7, 0, 1) ^ 1.5
				up = AIM:Lerp(UP * cos(w) + d * sin(w), ss(0, 0.45, q))
			end
			up = up.Unit
			local cut = -d -- лезвие (-X) смотрит туда, куда падает
			if up:Dot(d) > 0.95 then
				cut = UP
			end
			cut = (cut - up * cut:Dot(up)).Unit
			local cf = CFrame.fromMatrix(base, cut, up, cut:Cross(up))
			-- пока стоит, повёрнут к игроку плашмя, перед падением встаёт на лезвие
			local c = cf:VectorToObjectSpace(eye() - base)
			local flat_ = (math.atan2(c.X, c.Z) + PI / 2) % PI - PI / 2
			return cf * ANG(0, flat_ * 0.85 * (1 - ss(tele - FALL - 0.35, tele - FALL * 0.7, t)), 0), V(tall, tall, tall), up
		end
		Forms.act(tele + 0.42, list, function(t)
			if T.fight() ~= own or T.dead(m) then
				rig.bladeTo = nil
				return true
			elseif t < born then
				return
			end
			base = t < tele and T.hilt(m) or base or T.hilt(m)
			local tall = TALL * (0.06 + 0.94 * over(clamp((t - born) / (top - born), 0, 1)))
			local gone = ss(tele + 0.16, tele + 0.42, t)
			local cf, size, up = place(t, tall)
			rig.bladeTo, rig.bladeUp = t < tele + 0.3 and up or nil, cf.RightVector
			cf *= ANG(0, 0, 0.004 * sin(t * 61) * ss(top, tele, t)) -- гудит от напряжения
			size *= V(1 - 0.96 * gone, 1, 1 - 0.96 * gone)
			Forms.put(black, cf, size)
			Forms.put(rim, cf, size)
			Light.put(halo, base, base + up * tall, 30 * (1 - gone), 12 * (1 - gone), P.glow, 0.5, 0.75)
			-- падает: следом тянутся тени кромки
			local rush = t > tele - FALL and t < tele + 0.1
			for i, h in ghosts do
				if rush then
					local q, s = place(t - 0.035 * i, tall)
					Forms.put(h, q, s)
				else
					Forms.put(h, HIDE, Vector3.one)
				end
			end
		end)
		-- телефон подвис в самом конце, и последнего кадра у клинка не было: сабля всё равно возвращается в руку
		when(tele + 0.45, function()
			rig.bladeTo = nil
		end)
		-- кольцо вокруг клинка на доле k его длины
		local function across(t, k)
			base = base or T.hilt(m)
			local _, _, u = place(t, 1)
			local x = u:Cross(V(1, 0, 0.1)).Unit
			return CFrame.fromMatrix(base + u * TALL * k, x, u, x:Cross(u))
		end
		-- клинок растёт: кольца бегут к острию
		local n = LOW and 2 or 4
		for i = 1, n do
			local at = born + (top - born) * i / n
			Light.ripple(function()
				return across(at, i / n * 0.95)
			end, 3, 22 + 5 * i, 1.6, P.glow, 0.55, { wait = at })
		end
		when(top, function()
			if T.dead(m) then
				return
			end
			sound("j12", m.pos)
			Light.flare(across(top, 1).Position, 80, P.core, 0.4)
			for i = 1, 2 do
				Light.ripple(across(top, 0.96), 8, 90, 4, i == 1 and P.core or P.glow, 1.2, { wait = 0.12 * (i - 1) })
			end
			feel(g, 0.6)
			-- от тяжести клинка пол вокруг короля просел
			for i = 1, LOW and 5 or 12 do
				local q = i / (LOW and 5 or 12) * TAU
				slab(g + V(cos(q), 0, sin(q)) * 15, ANG(0, -q, 0), rng:NextNumber(4, 6.5), rng:NextNumber(0.3, 0.55), tele - top, 0.02 * i)
			end
		end)
		when(tele - FALL, function()
			sound("s2", m.pos, 0.6)
		end)
		when(tele - 0.03, function()
			if T.dead(m) then
				return
			end
			sound("s12", g)
			-- пол по всей длине: разлом с плитами, взрывы бегут от короля к стене
			fissure(a, b, 15, { run = 0.2, life = 0.95, tall = 1.15, open = true })
			local n, across_ = LOW and 3 or 5, V(-d.Z, 0, d.X)
			for i = 1, n do
				-- по очереди слева и справа от разреза: между ними видно самого короля
				local p = g:Lerp(b, (i - 0.2) / n) + across_ * (i % 2 * 2 - 1) * 17
				when(0.035 * (i - 1), function()
					boom(p, (13 + i) * (0.4 + 0.6 * ss(16, 44, (eye() - p).Magnitude)), 1.25, { rocks = LOW and 4 or 10, tall = 1.3, spikes = 2 })
				end)
			end
			local len = (b - a).Magnitude
			-- стена света встала из разреза и опала
			local wall, core = Light.line("glow", { bright = 1.7 }), Light.line("solid", { bright = 2, z = 0.5 })
			Forms.act(0.75, { wall, core }, function(_, k)
				local q = (1 - k) ^ 1.6
				Light.put(wall, a + UP * 9, b + UP * 9, 54 * q, 54 * q, P.glow, 0.25, 0.25)
				Light.put(core, a + UP * 1.6, b + UP * 1.6, 5 * q, 5 * q, P.core, 0.1, 0.1)
			end)
			-- небо разошлось по той же линии и медленно затягивается
			local sky, edge = Light.line("solid", { bright = 2.2, z = 1 }), Light.line("glow", { bright = 1.6 })
			local from, to = g - d * 20 + UP * 170, b + d * 230 + UP * 60
			Forms.act(EDGE.lag + 0.9, { sky, edge }, function(t, k)
				local q = min(1, t / 0.12) * (1 - ss(0.35, 1, k))
				local far = from:Lerp(to, min(1, t / 0.16))
				Light.put(sky, from, far, 3 * q, 9 * q, P.core, 0.05, 0.1)
				Light.put(edge, from, far, 34 * q, 70 * q, P.glow, 0.35, 0.45)
			end)
			Light.flare(T.behind(m), 90, P.core, 0.35)
			if not LOW then
				-- ветер от удара уходит в обе стороны
				local side = V(-d.Z, 0, d.X)
				for s = -1, 1, 2 do
					local h = Light.line("glow", { bright = 1.1, le = 0.5 })
					Forms.act(0.6, { h }, function(_, k)
						local off = side * s * (8 + 52 * (1 - (1 - k) ^ 2)) + UP * 2.5
						Light.put(h, a:Lerp(b, 0.1) + off, a:Lerp(b, 0.9) + off, 9 * (1 - k), 9 * (1 - k), PALE, 0.6, 0.6)
					end)
				end
			end
			feel(eye(), 1.5)
			kit.light(g + d * len * 0.3 + UP * 14, P.glow, Fx.LAMP_FAR, 5, 0.6)
		end)
		-- клинок раскололся: куски остаются в разрезе
		when(tele + 0.2, function()
			for i = 1, LOW and 5 or 16 do
				local p = g + d * (10 + 110 * i / (LOW and 5 or 16)) + UP * 2.5
				if flat(p - own.d.center).Magnitude < PLAZA then
					Forms.fling("shard" .. i % 3 + 1, p, V(rng:NextNumber(-16, 16), rng:NextNumber(16, 36), rng:NextNumber(-16, 16)), rng:NextNumber(3.5, 7), i % 4 == 0 and P.glow or INK, { mat = i % 4 == 0 and NEON or SMOOTH, floor = g.Y + 0.4, life = rng:NextNumber(0.8, 1.3), g = 70 })
				end
			end
		end)
	end

	-- обе половины площади: плиты встают всё выше и дрожат, потом рвутся от разреза к краям
	function Show.halves(m, sh, L)
		local own, P = T.fight(), T.paint()
		local safe = sh.safe[1]
		local a, b, C = safe.a, safe.b, sh.a
		local d = flat(b - a).Unit
		local side, len = V(-d.Z, 0, d.X), (b - a).Magnitude
		sound("k12", C)
		-- разрез: тёплая полоса, по краям ровные линии, внутрь бегут стрелки света
		local glow, l1, l2 = Light.line("glow", { bright = 1 }), Light.line("solid", { bright = 1.2 }), Light.line("solid", { bright = 1.2 })
		Forms.act(L + 0.3, { glow, l1, l2 }, function(t)
			if T.fight() ~= own then
				return true
			end
			local on = ss(0, 0.2, t) * (1 - ss(L, L + 0.3, t))
			Light.put(glow, a + UP * 1.4, b + UP * 1.4, safe.r * 2.2 * on, nil, SUN, 0.62 + 0.1 * sin(t * 12), 0.62)
			Light.put(l1, a + side * safe.r + UP * 0.8, b + side * safe.r + UP * 0.8, 0.8 * on, nil, SUN, 0.1, 0.1)
			Light.put(l2, a - side * safe.r + UP * 0.8, b - side * safe.r + UP * 0.8, 0.8 * on, nil, SUN, 0.1, 0.1)
		end)
		-- сам разлом остывает из красного в золотой: сюда можно
		fissure(a, b, 8, { run = 0.05, life = L + 0.5, thin = true, flat = true, color = SUN })
		for i = 1, LOW and 1 or 3 do
			local lamp = part(Vector3.one * 0.2, CF(a:Lerp(b, i / (LOW and 2 or 4)) + UP * 9), SUN, 1)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = SUN, Fx.LAMP_FAR, Fx.lux(1.7), lamp
			game:GetService("Debris"):AddItem(lamp, L)
		end
		-- борта разреза: плиты встали дыбом наружу
		for s = -1, 1, 2 do
			for i = 0, math.floor(len / (LOW and 26 or 13)) do
				local p = a + d * ((i + 0.5) * (LOW and 26 or 13)) + side * s * (safe.r + 1.5)
				if flat(p - C).Magnitude < R then
					slab(p, CFrame.lookAt(Vector3.zero, d) * ANG(0, rng:NextNumber(-0.25, 0.25), 0), rng:NextNumber(5, 8), -s * rng:NextNumber(0.6, 0.95), L * 1.5, 0.02 * i)
				end
			end
		end
		local step, gap = LOW and 30 or 17, LOW and 22 or 14
		for s = -1, 1, 2 do
			for row = 0, LOW and 2 or 3 do
				local off = safe.r + 12 + row * gap
				for i = 0, math.floor(len / step) do
					local p = a + d * ((i + 0.5) * step + rng:NextNumber(-4, 4)) + side * s * (off + rng:NextNumber(-3, 3))
					if flat(p - C).Magnitude > R - 2 then
						continue
					end
					local color, mat = kit.stuff(p)
					local h = form("flag" .. rng:NextInteger(1, 3), color:Lerp(INK, 0.1), mat)
					local size, wait, seed = rng:NextNumber(7, 11), 0.05 * row, rng:NextNumber(0, 9)
					local go = L - 0.02 + 0.045 * row
					local rot = CFrame.lookAt(Vector3.zero, d) * ANG(0, rng:NextNumber(-0.5, 0.5), 0)
					Forms.act(go + 0.05, { h }, function(t)
						if T.fight() ~= own then
							return true
						end
						local k = ss(wait, go, t)
						local tilt = -s * (0.15 + 0.75 * k * k) * ss(wait, wait + 0.25, t)
						local z = size * (0.05 + 0.95 * ss(9, 20, (eye() - p).Magnitude)) -- перед самой камерой плита не мешает
						Forms.put(h, CF(p + V(0.12 * sin(t * 39 + seed) * k, z * 0.35 * k - 0.3, 0.12 * sin(t * 43 + seed) * k)) * rot * ANG(0, 0, tilt), V(z, z * 0.7, z * 1.1))
					end)
					when(go, function()
						-- через одну: из-под плиты бьёт чёрный шип, а соседняя сама летит в небо
						if (i + row) % 2 == 0 then
							spike(p, rng:NextNumber(14, 22), rng:NextNumber(0.45, 0.75), { lean = 0 })
						else
							Forms.fling("flag" .. rng:NextInteger(1, 3), p + UP * 3, V(rng:NextNumber(-10, 10), rng:NextNumber(44, 70), rng:NextNumber(-10, 10)) + side * s * 14, size * 0.8, color:Lerp(INK, 0.1), { mat = mat, floor = C.Y + 0.4, life = 1.5, g = 95 })
						end
					end)
				end
			end
		end
		when(L - 0.03, function()
			sound("x12", C)
			for i = 1, LOW and 2 or 4 do
				local p = a:Lerp(b, (i - 0.5) / (LOW and 2 or 4)) + side * (i % 2 == 0 and 1 or -1) * 30
				if flat(p - C).Magnitude < R then
					boom(p, 20, 1.2, { tall = 1.3, spikes = 3 })
				end
			end
			-- стены света по обе стороны разреза: видно, что внутри цело
			for s = -1, 1, 2 do
				local h = Light.line("glow", { bright = 1.5 })
				Forms.act(0.6, { h }, function(_, k)
					local at = side * s * (safe.r + 5 + 26 * k) + UP * 8
					Light.put(h, a + at, b + at, 34 * (1 - k), nil, P.glow, 0.35, 0.35)
				end)
			end
			feel(eye(), 1.1)
		end)
	end

	---------------------------------------------------------------------------
	-- СЦЕНЫ. Место точки сцены: x вправо, если смотреть ему в лицо, y вверх, z вперёд от него. face: куда он смотрит, если не туда, куда сейчас
	local function stage(m, face)
		local g = V(m.pos.X, T.fight().d.center.Y, m.pos.Z)
		local f = flat(face or m.face)
		f = f.Magnitude > 0.1 and f.Unit or V(0, 0, 1)
		local right = UP:Cross(f)
		return g, function(x, y, z)
			return g + right * x + UP * y + f * z
		end, right, f
	end
	local function reel(m, W, o)
		local P = T.paint()
		o.W, o.colors = W, { P.glow, P.core }
		return Fx.Intro.reel(o)
	end

	-- ВЫХОД. Закат, мимо площади встаёт его галеон, король на палубе с саблей на плече. Прыжок выше мачт, рухнул на колено, поднялся, и воля разошлась по площади.
	-- Вернёт true, если камера у сцены. onEnd: сцена кончилась или её пропустили
	local LAND = 2.7
	Show.EnterLen = DEF.intro - 0.2
	function Show.enter(m, onEnd)
		local own, P = T.fight(), T.paint()
		local g, W, right, f = stage(m, V(0, 0, 1)) -- корабль приходит с моря, а море на севере: там у крепости нет стены
		local rig = m.rig
		m.lock = { till = os.clock() + DEF.intro, face = f } -- на игроков не оборачивается
		own.late = true -- камни поднимет только воля
		Cine.night(0.3, 5, Color3.fromHex("3A1016")) -- закат гуще: корабль и король читаются на нём силуэтом
		rig:perform("enter", LAND, nil, 6.4)
		sound("w9", W(0, 10, -60))
		-- корабль идёт справа налево за балюстрадой
		local Z = 1.65 -- во столько раз корабль крупнее модели на 124 стада: он стоит дальше
		local L, far = 124 * Z, -(Balance.WB.Berth - (own.d.center - g):Dot(f))
		local rot = CFrame.lookAt(Vector3.zero, -right)
		local function sea(t)
			return W((105 * (1 - ss(-0.6, 1.7, t)) - 5 * ss(1.5, 5, t)) * Z, Balance.WB.Water + 1.1 * sin(t * 1.7), far), 0.045 * sin(t * 1.3)
		end
		T.ship(L, 5.2, function(t)
			local at, roll = sea(t)
			return CF(at) * rot * ANG(0, 0, roll), 1 - ss(4.5, 5.1, t)
		end)
		local jump = LAND * 0.71
		local back = CFrame.lookAt(Vector3.zero, f)
		local function deck(t)
			return sea(t) + (UP * 18 + f * 4 + right * 6) * Z
		end
		rig.shift = back:VectorToObjectSpace(deck(0) - g) -- в самый первый миг он уже на палубе, а не на площади
		Forms.act(LAND + 0.1, {}, function(t)
			if T.fight() ~= own or T.dead(m) then
				rig.shift = nil
				return true
			end
			local at = deck(min(t, jump))
			if t > jump then
				local k = min(1, (t - jump) / (LAND - jump))
				at = at:Lerp(g, k) + UP * 4 * 48 * k * (1 - k)
			end
			rig.shift = t < LAND and back:VectorToObjectSpace(at - g) or nil
		end)
		-- телефон подвис в миг приземления: король всё равно стоит на своём месте, а не там, где был последний кадр
		when(LAND + 0.02, function()
			rig.shift = nil
		end)
		when(0.9, function()
			-- далёкая молния: на миг видно силуэт
			strike(W(-60, -6, far - 50), 8, 0.5)
			sound("w3", W(-60, 0, far))
		end)
		when(jump, function()
			sound("j10", deck(jump))
			kit.puff(deck(jump), LOW and 3 or 8, { texture = kit.PUFF, color = Color3.fromHex("C9B8AE"), color2 = Color3.fromHex("6E5E58"), size = 5, size2 = 11, tr = 0.4, life = 0.8, speed = 14, up = 6 })
		end)
		-- снизу видно, куда он падает
		local hoop, hoop2 = Light.hoop("solid", { bright = 1.6 }), Light.hoop("solid", { bright = 1.4 })
		Forms.act(LAND, { hoop, hoop2 }, function(t)
			local q = ss(jump, LAND, t)
			Light.putHoop(hoop, CF(g + UP * 0.8), 26 * (1 - 0.7 * q), 0.6 * min(1, q * 5), P.core, 0.1)
			Light.putHoop(hoop2, CF(g + UP * 0.8), 26, 0.5 * min(1, q * 5), P.glow, 0.2)
		end)
		when(LAND - 0.02, function()
			sound("s10", g)
			local stone, mat = kit.stuff(g)
			Forms.stay("crater1", g + UP * 0.1, ANG(0, rng:NextNumber(0, 6), 0), V(17, 11, 17), stone:Lerp(INK, 0.2), 4.4, { mat = mat, grow = 0.1 })
			boom(g, 22, 1.4, { rocks = 20, tall = 0.55, spikes = 3 })
			wave(g, 8, 44, 8, 0.6)
			for i = 1, LOW and 7 or 14 do
				local a = i / (LOW and 7 or 14) * TAU
				slab(g + V(cos(a), 0, sin(a)) * 16, ANG(0, -a, 0), rng:NextNumber(5, 8), -rng:NextNumber(0.5, 0.9), rng:NextNumber(3, 3.8), 0)
			end
			-- пыль кольцом: из неё он и поднимется
			for i = 1, LOW and 5 or 12 do
				local a = i / (LOW and 5 or 12) * TAU
				kit.puff(g + V(cos(a) * 12, 2, sin(a) * 12), 2, { texture = kit.PUFF, color = Color3.fromHex("CDBEB2"), color2 = Color3.fromHex("7A6A62"), size = 9, size2 = 19, tr = 0.45, life = 1.5, speed = 12, up = 3 })
			end
			feel(g, 1.3)
		end)
		when(4.0, function()
			sound("w5", g)
		end)
		-- воля: поднял голову, и всё вокруг него сорвалось с места
		when(5.0, function()
			if T.dead(m) then
				return
			end
			own.late, own.kick = nil, 1
			sound("roar", g)
			wave(g, 8, 62, 12, 0.8)
			for i = 1, 3 do
				Light.ripple(CF(g + UP * (3 + 9 * i)), 8, 40 + 12 * i, 1.4, i == 2 and P.core or P.glow, 0.8, { wait = 0.08 * i })
			end
			-- купол воли разошёлся и растаял
			local dome = part(Vector3.one, HIDE, P.glow, 0.5, Enum.PartType.Ball, Enum.Material.ForceField)
			game:GetService("Debris"):AddItem(dome, 1.2)
			Forms.act(0.9, {}, function(_, k)
				dome.Size, dome.CFrame = Vector3.one * (24 + 120 * (1 - (1 - k) ^ 3)), CF(g + UP * 6)
				dome.Transparency = 0.45 + 0.55 * k
			end)
			local n = LOW and 8 or 18
			for i = 1, n do
				local a, r = i * 2.4, 14 + 30 * i / n
				slab(g + V(cos(a), 0, sin(a)) * r, ANG(0, -a, 0), rng:NextNumber(4, 7), -rng:NextNumber(0.5, 0.9), 0.9, 0.4 * i / n)
			end
			for i = -1, 1, 2 do
				strike(W(i * 46, -4, -34), 7, 0.45, { wait = 0.08 })
			end
			feel(g, 1.2)
		end)
		return reel(m, W, {
			len = Show.EnterLen, words = { "MORROW", "THE CRIMSON KING" }, name = { 5.12, Show.EnterLen - 0.1 }, onEnd = onEnd,
			keys = {
				{ 0, -26, 5, 42, 6, 24, far, 62 },
				{ 1.0, -20, 6, 38, 4, 27, far, 56 },
				{ 1.9, -17, 7, 36, 2, 34, far * 0.9, 54 },
				{ 1.95, 13, 3, 40, 0, 60, far * 0.6, 74, cut = true },
				{ 2.4, 12, 3, 41, 0, 44, -14, 74 },
				{ 2.7, 12, 3.5, 42, 0, 9, 0, 72 },
				{ 3.05, 11, 5, 40, 0, 11, 0, 64 },
				{ 3.1, -13, 5, 25, 0, 15, 2, 56, cut = true },
				{ 3.9, -9, 9, 27, 0, 20, 0, 54 },
				{ 4.55, -5, 20, 24, 0, 29, 0, 46 },
				{ 4.9, -4, 24, 23, 0, 30, 0, 44 },
				{ 4.95, 5, 5, 46, 0, 24, 0, 66, cut = true },
				{ 5.3, 6, 6, 52, 0, 23, 0, 70 },
				{ 6.6, 9, 9, 58, 0, 22, 0, 66 },
			},
		})
	end

	-- СМЕРТЬ. Сила бьёт из груди, камни падают, гроза расходится, и на него ложится солнце. Он вгоняет саблю в палубу и остаётся стоять.
	-- Потом рассыпается искрами от сапог к голове, а сабля так и стоит, пока все не уйдут
	Show.FallLen = 7.6
	local FADE = 4.35 -- с какой секунды рассыпается
	function Show.fallen(m, onEnd)
		local own, P = T.fight(), T.paint()
		-- пал у самого края: разворачивается к середине, иначе камера ушла бы в стену
		local mid = flat(own.d.center - m.pos)
		local g, W, _, f = stage(m, mid.Magnitude > 16 and mid or nil)
		local rig = m.rig
		m.face = f
		if m.lock then
			m.lock.face = f
		end
		sound("fallen", m.pos)
		-- последний удар: свет бьёт из груди наружу
		Light.flare(T.behind(m), 80, P.core, 0.45)
		for i = 1, 3 do
			Light.ripple(function()
				return CF(chest(m)) * ANG(PI / 2 - 0.2, 0, 0.3 * i)
			end, 3, 24 + 9 * i, 1.4, P.glow, 0.7, { wait = 0.1 * i })
		end
		for i = 1, LOW and 3 or 6 do
			when(0.12 + 0.3 * i, function()
				local c, d = chest(m), rng:NextUnitVector()
				zap(c, c + d * rng:NextNumber(12, 20), 2.2, 0.24)
				embers(c, 6, 20, 1, 0.9)
			end)
		end
		feel(m.pos, 1)
		-- гроза расходится
		when(2.3, function()
			own.clear = true
			T.sky()
			Fx.Fort.mood(Fx.Fort.MOODS.morrow[5])
			sound("l12", g)
			local shaft, soft, ring = Light.line("glow", { bright = 1.2 }), Light.line("solid", { bright = 1 }), Light.hoop("solid", { bright = 1 })
			local lamp = part(Vector3.one * 0.2, CF(W(4, 26, 16)), SUN, 1)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = SUN, Fx.LAMP_FAR, 0, lamp
			local life = DEF.out - 2.4
			game:GetService("Debris"):AddItem(lamp, life + 1)
			Forms.act(life, { shaft, soft, ring }, function(t, k)
				if T.fight() ~= own then
					lamp:Destroy()
					return true
				end
				local on = ss(0, 1.2, t) * (1 - ss(0.9, 1, k))
				local top = W(-34, 130, -30)
				Light.put(shaft, top, g - UP * 4, 20 * on, 46 * on, SUN, 0.78, 0.5)
				Light.put(soft, top, g, 9 * on, 26 * on, SUN, 0.97, 0.9)
				Light.putHoop(ring, CF(g + UP * 0.7), 15 * over(min(1, t / 0.8)), 0.35 * on, SUN, 0.4)
				l.Brightness = Fx.lux(1.4) * on
			end)
		end)
		-- сабля вошла в палубу
		when(2.92, function()
			local p = V(blade(m, 0.5).X, g.Y, blade(m, 0.5).Z)
			sound("kneel", p)
			boom(p, 9, 0.8, { rocks = 8, spikes = 0 })
			Forms.cracks(p, 7, 14, DEF.out - 3.2, INK, P.glow)
			Light.ripple(CF(p + UP), 4, 40, 1.4, SUN, 0.9)
			feel(p, 0.7)
		end)
		-- рассыпается: чем выше кусок, тем позже
		when(FADE, function()
			sound("m12", g)
			local tall = 36
			for i, p in rig.parts do
				if rig.joints[i] == "sword" then
					continue
				end
				local y = clamp((p.CFrame.Position.Y - g.Y) / tall, 0, 0.44) -- всё выше пояса тает разом: голова не должна висеть одна
				local wait, size, done = 1.5 * y + rng:NextNumber(0, 0.12), p.Size.Magnitude, false
				local was = p.Transparency
				Forms.act(1e9, {}, function(t)
					if rig.dead then
						return true
					elseif t > wait then
						if not done and size > 1.5 then
							done = true
							local at = p.CFrame.Position
							kit.puff(at, LOW and 3 or clamp(math.floor(size), 4, 12), { color = SUN, color2 = P.glow, size = 1.1, life = 1.9, speed = 5, up = 16, spread = 4 })
						end
						p.Transparency = max(was, ss(wait, wait + 0.42, t))
						return t > wait + 0.42
					end
				end)
			end
			-- клочья плаща и золото эполет кружат и уходят вверх по лучу
			for i = 1, LOW and 7 or 22 do
				local gold = i % 4 == 0
				local h = form("shard" .. i % 3 + 1, gold and Color3.fromHex("FFCB3A") or Color3.fromHex(i % 2 == 0 and "FF3040" or "B41A2A"), SMOOTH)
				local a, high, size, turn = i * 2.4, 4 + 22 * (i % 7) / 7, rng:NextNumber(2.4, 4.4) * (gold and 0.6 or 1), rng:NextNumber(0, 6)
				Forms.act(2, { h }, function(t, k)
					if T.fight() ~= own then
						return true
					end
					local w, r = a + t * 1.7, 5 + 5 * k + 7 * k * k
					local q = size * ss(0, 0.12, k) * (1 - ss(0.55, 1, k))
					Forms.put(h, CF(g + V(cos(w) * r - 16 * k * k, high + 30 * k ^ 1.4, sin(w) * r - 10 * k * k)) * ANG(turn + t * 3, w, t * 2.2), V(q, q, q * 0.35))
				end, 1.35 * high / 26)
			end
			-- искры уходят вверх по лучу
			for i = 1, LOW and 5 or 14 do
				when(0.13 * i, function()
					embers(g + V(rng:NextNumber(-6, 6), 2.4 * i, rng:NextNumber(-6, 6)), LOW and 3 or 7, 7, 2.2, 1.1)
				end)
			end
		end)
		return reel(m, W, {
			len = Show.FallLen, words = { "THE KING HAS FALLEN", "MORROW, THE CRIMSON KING" }, name = { 4.5, 6.35 }, onEnd = onEnd,
			keys = {
				{ 0, 12, 13, 42, 0, 20, 0, 62 },
				{ 0.4, 11, 13, 39, 0, 19, 0, 58 },
				{ 1.15, 9, 13, 36, 0, 17, 0, 56 },
				{ 1.2, -9, 15, 23, 0, 22, 1, 52, cut = true },
				{ 2.25, -6, 18, 22, 0, 24, 0, 46 },
				{ 2.3, 14, 4, 34, 0, 18, 0, 64, cut = true },
				{ 2.95, 13, 5, 35, 0, 17, 0, 62 },
				{ 4.0, 9, 7, 40, 0, 19, 0, 58 },
				{ 5.2, -2, 11, 45, 0, 21, 0, 58 },
				{ 6.3, -9, 15, 46, 0, 19, 0, 58 },
				{ 6.35, 9, 4, 34, -1, 11, 4, 56, cut = true },
				{ 7.6, 7, 6, 31, -1, 12, 4, 53 },
			},
		})
	end

	return Show
end
