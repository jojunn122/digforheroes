-- LEADEN SKY (Selka), тяжёлое небо. Главная картинка: из неба опускается огромная рука, слепленная из ночи и звёзд, и давит вниз ладонью.
-- Она повторяет левую руку героя. На каждый щелчок клинка ладонь падает на ступень ниже, земля под ней садится глубже, мобов прижимает к полу.
-- Перед третьим миг тишины: рука отошла, пальцы раскрылись, потом она вбивает ладонь в землю, вгрызается пальцами и уходит в дно, как в воду.
-- На дне остаются звёзды и светлый отпечаток. Всё давит вниз: вверх ничего не бьёт, струи падают, камни вбивает в пол. Камень всегда цвета
-- своего места, светится только сила. ready: замах (рука опускается из-за края экрана), burst: три толчка. Время из фигур сервера, T = 0 это первый щелчок.
-- Рука (FxSkyMesh) собрана из частей: handpalm, фаланги hand1a..hand5b, рукав handarm, handcuff, sleeve1..4, свет handvein, handcore, handstar, след handmark1..2.
-- Часть, которая встала между экраном и героем, не рисуем.
return function(Fx, kit, lib)
	local Leaden = {}
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Players = game:GetService("Players")
	local ground, alive, hand, ss, hold, lie = lib.ground, lib.alive, lib.hand, lib.ss, lib.hold, lib.lie
	local round, blocks, lamp, dust, crumbs, shade, spun, slabs = lib.cube.round, lib.cube.blocks, lib.cube.lamp, lib.cube.dust, lib.cube.crumbs, lib.cube.shade, lib.cube.spun, lib.cube.slabs
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, LILAC, ORCHID, VIOLET, NIGHT = hex("FFFAFF"), hex("E6CCFF"), hex("BE62FF"), hex("8A35F5"), hex("0B0416")
	local COLD = hex("6E62FF")
	local BED = { hex("1A0C3A"), hex("240C40"), hex("101440") } -- небо на блоках
	local BARE = { hex("3C1F86"), hex("57217E"), hex("263A96") } -- рука без сеток
	local LOW = kit.QUALITY < 1
	local TAU = math.pi * 2
	local HIDE = CF(0, 1e4, 0)
	local rng = Random.new()

	-- на какой высоте стоит ладонь: после замаха и после каждого толчка. Глубина вмятины
	local LEVEL, DEEP = { 19, 12.4, 7, 0 }, 4.6
	local STEP = { 0.28, 0.32, 0.4 } -- доли глубины в каждом толчке
	local DROP = 0.07 -- за сколько ладонь пролетает ступень: удар ровно в щелчок
	local TURN = 2.1 -- куда смотрят пальцы: влево и чуть к экрану, так из-за спины видны все пять
	-- суставы руки в долях её размера, те же числа в tools/model/fx_forms.py: место на ладони, поворот вбок, половина ширины, длины фаланг. Пятый большой
	local FINGERS = {
		{ V(-0.415, 0.02, -0.12), 0.24, 0.122, { 0.27, 0.18, 0.17 } },
		{ V(-0.15, 0.035, -0.22), 0.09, 0.142, { 0.34, 0.23, 0.2 } },
		{ V(0.13, 0.04, -0.255), -0.05, 0.15, { 0.37, 0.25, 0.21 } },
		{ V(0.405, 0.03, -0.205), -0.21, 0.143, { 0.33, 0.22, 0.2 } },
		{ V(0.4, -0.03, 0.22), 0, 0.165, { 0.33, 0.29 } },
	}
	local ROW = { 1, 0.93, 0.87 }

	---------------------------------------------------------------------------
	-- где сейчас давит, сила 0..1. Только у игрока: небо босса никого не прижимает (нет pin), как и на сервере
	local zones = {}
	function Leaden.weight(pos)
		local w = 0
		for v in zones do
			if v.press > w and V(pos.X - v.g.X, 0, pos.Z - v.g.Z).Magnitude < v.r + 0.5 and math.abs(pos.Y - v.g.Y) < 26 then
				w = v.press
			end
		end
		return w
	end
	-- шаг моба под небом: его вжимает в пол, он ниже и шире. Крупного и босса чуть-чуть, пока ладонь не легла. pos: где он стоит. Вернёт места деталей на этот кадр
	function Leaden.stepMob(rig, dt, at, speed, boss)
		local pos, w = at.Position, Leaden.weight(at.Position)
		w *= (boss or rig.scale >= 1.6) and 0.25 + (boss and 0.15 or 0.65) * math.clamp(w * 4 - 3, 0, 1) or 1 -- под самой ладонью и великана вжало
		rig.flat = math.max(w, rig.felled or 0) -- солдата кладёт лицом в пол его собственная поза, см. pressed в Beast. felled: его уложила King's Will
		local cfs = rig:step(dt, at, speed)
		if w > 0.01 and not rig.soldier then
			for i, c in cfs do
				local d = c.Position - pos
				cfs[i] = CF(pos + V(d.X * (1 + 0.22 * w), d.Y * (1 - 0.6 * w), d.Z * (1 + 0.22 * w))) * c.Rotation
			end
		end
		return cfs
	end

	---------------------------------------------------------------------------
	-- РУКА. Живёт сама от замаха до конца, T: секунды от первого щелчка (в замахе меньше нуля)
	local function giant(s, rig, wind, focus)
		local g = ground(s.a)
		local v = { g = g, r = s.r and s.disc and S.Cell * s.disc / 2 or s.r, press = 0, done = 0, rig = rig, at = S.LeadenAt, foot = LEVEL[1] }
		local Z = math.min(v.r * 1.1, 10.5) -- размер руки: чуть меньше круга, иначе она накрыла бы самого героя
		local at, last = v.at, v.at[#v.at]
		local d = s.d and s.d.Magnitude > 0.1 and s.d.Unit or V(0, 0, -1)
		local ahead = CFrame.lookAt(Vector3.zero, V(d.X, 0, d.Z)).Rotation
		local face = ahead * ANG(0, TURN, 0)
		-- в пещере неба мало: ступени ниже
		local low = math.clamp((kit.room(g + V(0, 1, 0), 60) - 3) / 24, 0.35, 1)
		local list, body, glow = {}, {}, {}
		local function add(name, color, mat, into, o)
			local e = o or {}
			e.h, e.hide = hold(name, color, mat), 0
			table.insert(list, e.h)
			table.insert(into, e)
			return e
		end
		-- тело: цвет внутри сетки. Сетки нет: красим бруски сами. c: середина, r: размер, по ним видно, не закрывает ли деталь героя
		local function flesh(name, c, r)
			local e = add(name, WHITE, SMOOTH, body, { c = c, r = r })
			if not e.h.k then
				Forms.paint(e.h, BARE[#body % 3 + 1])
			end
			return e
		end
		local palm = flesh("handpalm", V(0, 0, 0.15), 0.42)
		local vein = add("handvein", VIOLET, NEON, glow, { on = palm })
		local star = add("handstar", WHITE, NEON, glow, { on = palm })
		local arm, cuff = flesh("handarm", V(0, 0.8, 0), 0.4), flesh("handcuff", V(0, 0.1, 0), 0.4)
		local fingers = {}
		for i, f in FINGERS do
			fingers[i] = { at = f[1], yaw = f[2], r = f[3], long = f[4], seg = {}, core = {} }
			for j, l in f[4] do
				local e = flesh("hand" .. i .. ("abc"):sub(j, j), V(0, 0, -l / 2), l * 0.6)
				fingers[i].seg[j] = e
				if j == 1 or not LOW then
					fingers[i].core[j] = add("handcore", VIOLET, NEON, glow, { on = e })
				end
			end
		end
		local strips = {}
		for i = 1, LOW and 6 or 9 do
			local e = flesh("sleeve" .. (i - 1) % 4 + 1, V(0, 1.2, 0), 0.5)
			e.a, e.ph = i / (LOW and 6 or 9) * TAU + 0.2, rng:NextNumber(0, TAU)
			strips[i] = e
		end
		-- след на земле: сперва тень руки, после удара светлый отпечаток. Каждый кусок падает со своим блоком
		local prints = {}
		for i = 0, 5 do
			local h = hold(i == 0 and "handmark1" or "handmark2", NIGHT, SMOOTH, 1)
			prints[i + 1] = { h = h, i = i }
			table.insert(list, h)
		end
		local falls = {}
		for i = 1, LOW and 4 or 14 do
			falls[i] = { line = Light.line("solid", { bright = 2 }), a = i * 2.4, h = rng:NextNumber(0, 2.4), v = rng:NextNumber(0.7, 1.4) }
			table.insert(list, falls[i].line)
		end
		local rim = Light.hoop("solid", { bright = 1.5 })
		table.insert(list, rim)
		local light = lamp(46)
		table.insert(list, light)
		zones[v] = true

		-- кого нельзя закрывать: самого героя и своего игрока, если он рядом
		local function heads()
			local out = {}
			if focus and alive(rig) then
				table.insert(out, rig.frames.torso * Vector3.zero)
			end
			local ch = Players.LocalPlayer and Players.LocalPlayer.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - g).Magnitude < 60 then
				table.insert(out, root.Position)
			end
			return out
		end
		local drag, wasY = 0, nil
		Forms.act(wind + last + 2.1, list, function(t, _, dt)
			if v.live and not v.off then
				-- удар начался: с этого кадра часы руки и ударов одни
				v.off = t - dt
			end
			local T = t - (v.off or wind)
			if T > 0.4 and not v.live or T > last + 1.25 then
				-- удара не было (героя сменили, он погиб) или рука уже ушла в землю и отпечаток погас
				zones[v] = nil
				return true
			end
			-- СТУПЕНИ: ладонь разгоняется вниз и бьёт ровно в щелчок, потом упруго дрожит
			local y, flash, n, kick = LEVEL[1] + 30 * (1 - ss(-wind, -0.12, T)) ^ 1.5, 0, 0, 0
			for i, a in at do
				if T > a - DROP then
					local u = T - a
					y = LEVEL[i] + (LEVEL[i + 1] - LEVEL[i]) * math.min(1, (u + DROP) / DROP) ^ 2
					if u > 0 then
						n = i
						flash = math.max(0, 1 - u / 0.3)
						kick = math.exp(-u * 9)
						y += i < #at and 1.1 * math.exp(-u * 13) * math.sin(u * 38) - 0.7 * ss(0.1, 0.5, u) or 0
					elseif i > 1 then
						y -= 0.7 * (1 - (u + DROP) / DROP)
					end
				end
			end
			-- тишина перед третьим: рука отошла вверх, запястье отогнулось, пальцы раскрыты во всю ширину
			local hush = ss(at[2] + 0.28, last - DROP - 0.06, T) * (1 - math.clamp((T - last + DROP) / DROP, 0, 1))
			local u = math.max(0, T - last)
			local down = ss(last - 0.02, last + 0.02, T)
			-- второй толчок: пальцы вгрызаются в землю. Потом рука уходит в неё целиком
			local claw = ss(last + S.LeadenPush - 0.03, last + S.LeadenPush + 0.05, T)
			local dive = 300 * math.max(0, u - 0.4) ^ 2
			local sink = math.min(1, dive / (3 * Z))
			y = (y + 4.2 * hush) * low
			v.foot = y
			v.press = not s.pin and 0 or n == 3 and 1 - ss(last + 0.45, last + 0.8, T) or n == 2 and 0.75 or n == 1 and 0.45 or 0
			v.low = v.low or 0
			-- землю уже проломило: рука опускается вслед за ней
			local deep = math.min(0, ground(g + V(0, 1, 0)).Y - g.Y)
			v.deep = deep
			v.low += ((u > 0 and deep or 0.55 * deep) - v.low) * math.min(1, dt * (u > 0 and 40 or 7))
			-- давит изо всех сил: мелкая дрожь
			local shiver = n > 0 and u == 0 and (0.03 + 0.05 * hush) * math.sin(t * 47) or 0
			local base = g.Y + v.low + y + shiver
			-- скорость вниз: полосы рукава отстают и вытягиваются вверх
			local fall = wasY and dt > 0 and math.clamp((wasY - base) / dt / 90, -0.3, 1.2) or 0
			wasY = base
			drag += (fall - drag) * (1 - math.exp(-dt * (fall > drag and 40 or 7)))
			local open = ss(-wind * 0.62, -0.1, T) -- в замахе это кулак, перед щелчком он раскрывается
			local tilt = 0.2 * (1 - open) + 0.5 * hush - 0.1 * kick * (n < 3 and 1 or 0) + (n < 3 and 0.05 or 0) * (1 - hush)
			-- высоко рука повёрнута к герою ладонью, низко тыльной стороной: ребром к экрану она не стоит никогда
			local nod = (-0.42 + 0.2 * ss(0, 0.12, T) + 0.56 * ss(at[2] - 0.12, at[2] + 0.02, T) + 0.1 * hush) * (1 - down)
			local bow = 0.5 - 0.22 * down - tilt
			local root = CF(V(g.X, base + (0.2 - 0.04 * down - 0.05 * claw) * Z, g.Z)) * ahead * ANG(nod, TURN, 0) * ANG(0, 0, 0.05 * math.sin(t * 1.7) * (1 - down)) * ANG(tilt, 0, 0) * CF(0, 0, 0.26 * Z)
			-- уходит в дно, как в воду: вдоль руки, быстрее и быстрее
			root += (root * ANG(bow, 0, 0)).UpVector * -dive

			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position
			local who = eye and heads() or {}
			-- деталь между экраном и героем или у самой камеры: прячем сразу, полупрозрачная красит весь экран
			local function covers(p, r)
				if not eye then
					return false
				elseif (p - eye).Magnitude < r + 2.5 then
					return true
				end
				for _, head in who do
					local way = head - eye
					local q = math.clamp((p - eye):Dot(way) / math.max(0.01, way:Dot(way)), 0, 1)
					if q < 0.97 and (eye + way * q - p).Magnitude < r + 0.8 then
						return true
					end
				end
				return false
			end
			local lit = n == 3 and flash > 0.62 -- третий удар: на миг вспыхивают все туманности
			local gone = ss(last + 0.7, last + 0.76, T)
			local function show(e, cf, size, more)
				e.hide = (covers(cf * (e.c * Z), e.r * Z) or more and covers(cf * (more * Z), e.r * Z)) and 1 or math.max(0, e.hide - dt * 6)
				local tr = math.max(e.hide > 0.97 and 1 or e.hide, gone)
				Forms.put(e.h, tr < 1 and cf or HIDE, size or V(Z, Z, Z))
				Forms.fade(e.h, tr)
				if lit ~= e.lit then
					e.lit = lit
					Forms.paint(e.h, e.h.parts[1].Color, lit and NEON or SMOOTH)
				end
			end
			show(palm, root)
			local hot = math.clamp(0.25 + 0.25 * n * (n < 3 and 1 or 0) + 0.4 * hush + flash, 0, 1) * (1 - sink)
			local warm = NIGHT:Lerp(VIOLET, math.min(1, hot * 1.6)):Lerp(ORCHID, math.clamp(hot * 1.6 - 0.8, 0, 1))
			-- ПАЛЬЦЫ: у каждого своя задержка, поэтому кулак раскрывается веером
			for i, f in fingers do
				local mine = i == 5 and ss(-wind * 0.7, -0.15, T) or ss(-wind * (0.66 - 0.05 * i), -0.06 - 0.02 * i, T)
				local calm = 1 - mine
				local breath = 0.05 * math.sin(t * 2.6 + i * 1.3) * (1 - down)
				-- на щелчке пальцы отгибает назад, потом они снова давят вниз
				local grip = (n > 0 and n < 3 and 0.2 or 0.1) * (1 - hush) * (1 - down) - 0.3 * kick * (n < 3 and 1 or 0) - 0.16 * hush
				local bend = { 1.05 * calm + grip + breath - 0.02 * down - 0.34 * claw, 1.25 * calm + grip * 0.8 + 0.1 * hush + 0.02 * down + 0.55 * claw, 0.8 * calm + grip * 0.6 + 0.08 * hush + 0.5 * claw }
				local wide = 0.3 + 0.75 * mine + 0.3 * hush + 0.3 * down
				local cf = root * CF(f.at * Z) * ANG(0, f.yaw * wide, 0)
				if i == 5 then
					cf = root * CF(f.at * Z) * ANG(0, -0.35 - 0.5 * math.min(1.2, wide), 0) * ANG(0, 0, -0.5)
					bend = { 0.5 * calm + 0.5 * grip + 0.05 * down - 0.1 * claw, 0.9 * calm + grip + 0.5 * claw }
				end
				for j, l in f.long do
					cf *= ANG(-bend[j], 0, 0)
					show(f.seg[j], cf)
					if f.core[j] then
						local q = f.r * ROW[j] * Z
						f.core[j].cf, f.core[j].z = cf, V(q, q, q)
					end
					cf *= CF(0, 0, -l * Z)
				end
			end
			-- РУКАВ: рука идёт из одной точки неба, запястье гнётся само
			local up = root * CF(0, 0.02 * Z, 0.6 * Z) * ANG(bow, 0, 0)
			show(arm, up)
			show(cuff, up)
			local tall, slim = (1 + 0.45 * drag) * (1 - 0.5 * sink), 1 - 0.45 * sink
			for i, e in strips do
				local sway = 0.07 * math.sin(t * 2.2 + e.ph) + 0.05 * math.sin(t * 3.7 + e.ph * 2) + 0.09 * hush - 0.1 * math.max(0, drag) - 0.12 * sink
				show(e, up * ANG(0, e.a + 0.1 * math.sin(t * 0.9 + i), 0) * ANG(0, 0, -sway), V(Z * slim, Z * tall, Z * slim), V(0, 2.1, 0))
			end
			-- СВЕТ: трещины на ладони, щели суставов, звёзды
			vein.cf, star.cf = root, root
			for _, e in glow do
				local tr = math.max(e.on.hide > 0.97 and 1 or e.on.hide, gone, e == star and 0 or 0.75 * (1 - math.min(1, hot * 1.5)))
				Forms.put(e.h, tr < 1 and e.cf or HIDE, e.z or V(Z, Z, Z))
				Forms.fade(e.h, tr)
				Forms.paint(e.h, e == star and ORCHID:Lerp(WHITE, math.clamp(0.5 + 0.4 * math.sin(t * 6) + 0.5 * hush + flash, 0, 1)) or warm)
			end
			-- звёзды стекают по рукаву в ладонь: чем тише, тем их больше
			for i, e in falls do
				e.h -= dt * (0.9 + 1.1 * hush) * e.v
				if e.h < 0.05 then
					e.h, e.a = rng:NextNumber(1.6, 2.5), e.a + 2.4
				end
				if u > 0 or T < -0.3 or covers(up * V(0, e.h * Z, 0), 0.6 * Z) then
					Light.off(e.line)
				else
					local function spot(h)
						local r = (0.6 + 0.16 * h) * Z
						return up * V(math.cos(e.a + 0.5 * h) * r, h * Z, math.sin(e.a + 0.5 * h) * r)
					end
					Light.put(e.line, spot(e.h), spot(e.h + 0.22 * e.v), 0.15, 0.03, i % 3 == 0 and LILAC or ORCHID, 0.1, 1)
				end
			end
			-- СЛЕД: тень густеет, пока рука ниже, а в удар становится светом
			local bright = u > 0 and math.max(0, 1 - ss(0.5, 1.2, u)) or 0
			for _, e in prints do
				local f = e.i > 0 and fingers[e.i] or nil
				local flat = CF(V(g.X, 0, g.Z)) * face * CF(0, 0, 0.26 * Z)
				local spin, size = CF(), V(Z, 0.12, Z)
				if f then
					local all = 0
					for _, l in f.long do
						all += l
					end
					flat *= CF(f.at.X * Z, 0, f.at.Z * Z)
					spin, size = ANG(0, e.i == 5 and -0.95 or f.yaw * 1.3, 0), V(f.r * Z, 0.12, all * 0.98 * Z)
				end
				local mid = (flat * spin * CF(0, 0, f and -size.Z / 2 or 0)).Position
				if t >= (e.look or 0) then
					e.look = t + (LOW and 0.12 or 0.06)
					e.floor = ground(V(mid.X, g.Y + 1, mid.Z)).Y
				end
				e.y = e.y and math.max(e.floor, e.y - 160 * dt) or e.floor
				local at_ = CF(0, (u > 0 and e.y or math.min(e.y, g.Y - (v.sag or 0))) + 0.3 + 0.02 * e.i, 0) * flat * spin
				local tr = u > 0 and 1 - 0.85 * bright or 1 - 0.55 * ss(-wind, 0, T) * (0.6 + 0.2 * n)
				Forms.put(e.h, at_, size)
				Forms.fade(e.h, tr)
				if u > 0 and not e.hot then
					e.hot = true
					Forms.paint(e.h, VIOLET, NEON)
				elseif u > 0 then
					Forms.paint(e.h, NIGHT:Lerp(VIOLET, bright):Lerp(ORCHID, flash))
				end
			end
			-- граница удара на земле
			Light.putHoop(rim, CF(g + V(0, 0.45, 0)), v.r * (1 + 0.35 * (1 - open)), 0.06 + 0.04 * flash, VIOLET:Lerp(ORCHID, 0.6 * flash), math.max(0.6 - 0.25 * flash, 1 - 0.4 * open, ss(last + 0.1, last + 0.45, T)))
			local pow = (0.9 * ss(-wind, 0, T) + 0.5 * n * (n < 3 and 1 or 0) + 2.6 * flash) * (1 - ss(last + 0.1, last + 0.6, T)) * (1 - 0.6 * hush)
			light.put(V(g.X, math.max(g.Y + 2.5, base - 2), g.Z), pow, COLD)
			Fx.keepGlow(0.12 + 0.2 * flash, V(g.X, base, g.Z))
			if focus then
				Cine.squeeze(T < last and 0.12 * n + 0.42 * hush or 0)
			end
			-- события удара: щелчки, трещины, камни
			while v.live and v.events and v.events[v.done + 1] and T >= v.events[v.done + 1][1] do
				v.done += 1
				v.events[v.done][2]()
			end
			return nil
		end)
		return v
	end

	---------------------------------------------------------------------------
	-- ОТВЕСНЫЕ СТРУИ: падают из подошвы на землю и гаснут в ней. n штук за sec секунд
	local function rain(v, n, sec, fat)
		local turn = rng:NextNumber(0, TAU)
		for i = 1, n do
			local h = Light.line(i % 4 == 0 and "glow" or "solid", { bright = 1.5 })
			local d = round(turn + i * 2.4) * v.r * 0.92 * math.sqrt((i - 0.4) / n)
			local w = (i % 4 == 0 and 1.1 or 0.11) * (fat or 1)
			local p = v.g + d
			Forms.act(0.2, { h }, function(_, q)
				local top = math.max(v.foot, 5)
				local len = 0.5 * top
				local y = (top + len) * (1 - q ^ 1.6) - len
				local floor = v.deep or 0
				Light.put(h, p + V(0, math.max(floor, y), 0), p + V(0, math.max(floor, y + len), 0), w, w * 0.3, i % 2 == 0 and ORCHID or VIOLET, 0.15, 1)
			end, sec * (i - 1) / n)
		end
	end
	-- трещины от края зоны наружу, каждый щелчок длиннее
	local function crack(v, n, long)
		local turn = rng:NextNumber(0, TAU)
		for i = 1, n do
			local a = turn + (i + rng:NextNumber(-0.3, 0.3)) / n * TAU
			local p, l = v.g + round(a) * v.r * 0.98, long * rng:NextNumber(0.6, 1.15)
			if blocks(v.rig, p, 2) then
				continue
			end
			for q = 1, 2 do
				local rot = CFrame.lookAt(Vector3.zero, round(a)).Rotation
				Forms.stay("needle", ground(p) + V(0, 0.16, 0), rot, V(0.34 / q, 0.14, l * 0.9), q == 1 and ORCHID or VIOLET, rng:NextNumber(0.4, 0.6), { grow = 0.08, wait = (q - 1) * 0.04, mat = NEON })
				p += round(a) * l * 0.85
				a += rng:NextNumber(-0.6, 0.6)
				l *= 0.7
			end
		end
	end
	-- камни из-под края: низко, и их тут же вбивает обратно
	local function spit(v, n, speed, size, color, mat)
		for i = 1, n do
			local d = round(i * 2.4 + rng:NextNumber(-0.3, 0.3))
			local p = v.g + d * v.r * rng:NextNumber(0.85, 1.02) + V(0, 0.5, 0)
			if not blocks(v.rig, p, 2.2) then
				Forms.fling("cobble" .. i % 3 + 1, p, d * speed * rng:NextNumber(0.5, 1.1) + V(0, speed * rng:NextNumber(0.3, 0.7), 0), size * rng:NextNumber(0.5, 1.3), shade(color), { mat = mat, g = 210, floor = v.g.Y + 0.2, life = rng:NextNumber(0.6, 1) })
			end
		end
	end

	-- пыль выдавило из-под края: низко, по всему кругу, цвета земли в тени
	local function sweep(v, n, size, color)
		for i = 1, LOW and 4 or 10 do
			local d = round(i / (LOW and 4 or 10) * TAU + 0.3)
			local p = v.g + d * v.r * 0.96 + V(0, 0.4, 0)
			if not blocks(v.rig, p, 3) then
				dust(p, n, size, 9, color:Lerp(NIGHT, 0.4))
			end
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: воздух темнеет, сверху опускается подошва неба, по земле дрожит крошка
	function Leaden.ready(c, s, wind, heroId, feet, focus)
		c.sky = giant(s, c.rig, wind, focus)
		local v = c.sky
		if focus then
			Cine.night(0.62, wind + 0.5)
			Cine.hold(7, wind + 0.4)
		end
		Fx.heroSound(heroId, "w3", feet)
		local color, mat = kit.stuff(v.g)
		local list, info = {}, {}
		for i = 1, LOW and 5 or 16 do
			local at = v.g + round(i * 2.4) * v.r * 0.95 * math.sqrt(i / (LOW and 5 or 16))
			if not blocks(c.rig, at, 2) then
				local z = rng:NextNumber(0.35, 0.95)
				table.insert(list, hold("cobble" .. i % 3 + 1, shade(color), mat))
				table.insert(info, { base = lie(at, wind + 0.5), z = z, rot = spun(), ph = rng:NextNumber(0, TAU) })
			end
		end
		Forms.act(wind + 0.35, list, function(t)
			-- чем ниже небо, тем мельче дрожь; на щелчке крошку расплющило
			local q = math.min(1, t / wind)
			local squash = 1 - 0.85 * ss(0, 0.05, t - wind)
			for i, h in list do
				local e = info[i]
				local z = e.z * ss(0, 0.2, q) * (1 - ss(0.2, 0.35, t - wind))
				local hop = math.abs(math.sin(t * (16 + 10 * q) + e.ph)) * 0.45 * (1 - 0.7 * q) * squash
				Forms.put(h, CF(e.base.p + V(0, hop + z * 0.3 * squash, 0)) * e.rot, V(z, z * squash, z))
			end
		end)
	end

	---------------------------------------------------------------------------
	function Leaden.burst(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig = c and c.rig
		local v = c and c.sky or giant(s, rig, 0, focus)
		local g, r = v.g, v.r
		local AT, last = S.LeadenAt, S.LeadenAt[#S.LeadenAt]
		local color, mat = kit.stuff(g)
		if focus then
			Fx.sync(last) -- стоп-кадры не задержат обвал: урон идёт по часам сервера
			Cine.night(0.66, last + 0.8)
			Cine.hold(8, last + 0.35)
		end
		local function me()
			return alive(rig) and rig.frames.root * Vector3.zero or nil
		end
		-- ЗЕМЛЯ: круг столбиков садится ступенями, соседи только наклоняются внутрь
		local n = s.disc or math.max(3, math.floor(r / 3 + 0.5))
		local inner = {}
		for _, d in S.disc(n) do
			inner[d[1] * 100 + d[2]] = true
		end
		local free = last + S.LeadenFree
		lib.sag(g, 0, n // 2 + (LOW and 1 or 2), DEEP, nil, { dark = true, me = me, life = free + 0.7, fall = function(_, x, z)
			return inner[x * 100 + z] and 1 or 0.22
		end, down = function(t)
			local deep = 0
			for i, at in AT do
				deep += STEP[i] * Forms.over((t - at) / 0.09) + (i < 3 and 0.05 * ss(at + 0.1, at + 0.5, t) or 0)
			end
			deep += 0.16 * Forms.over((t - last - S.LeadenPush) / 0.1)
			v.sag = DEEP * deep
			return deep * (1 - ss(free, free + 0.6, t))
		end })

		-- ЩЕЛЧОК У РУКОЯТИ: клинок вышел на палец и вошёл обратно
		local function click(i)
			if alive(rig) then
				Light.flare(function()
					-- тело между рукоятью и экраном: выносим блик вперёд, иначе его закроют плечо и плащ. Спереди он сидит прямо на рукояти
					local at, cam = alive(rig) and hand(rig, "R", 1.7) or nil, workspace.CurrentCamera
					if not at or not cam then
						return at
					end
					local to = (cam.CFrame.Position - at).Unit
					local root = rig.frames.root
					return at + (to + root.LookVector * 1.5 * ss(0, 0.5, -to:Dot(root.RightVector))) * rig.scale
				end, (1.5 + 0.45 * i) * rig.scale, VIOLET, 0.2, { long = 0.5 + 0.25 * i })
			end
		end
		v.events = {
			{ 0, function()
				click(1)
				lib.nudge(g, 0.35, 0.03, focus)
				rain(v, LOW and 4 or 12, 0.08)
				crack(v, LOW and 4 or 8, 3)
				spit(v, LOW and 4 or 10, 18, 1, color, mat)
				sweep(v, 1, 1.2, color)
			end },
			{ 0.2, function()
				rain(v, LOW and 2 or 7, 0.26, 0.8)
			end },
			{ AT[2], function()
				click(2)
				Fx.heroSound(heroId, "k3", g, 0.9)
				lib.nudge(g, 0.55, 0.04, focus)
				rain(v, LOW and 5 or 16, 0.08)
				crack(v, LOW and 5 or 11, 5)
				spit(v, LOW and 5 or 14, 24, 1.3, color, mat)
				sweep(v, 2, 1.5, color)
			end },
			{ AT[2] + 0.2, function()
				rain(v, LOW and 2 or 8, 0.24, 0.8)
			end },
			{ AT[2] + 0.32, function()
				Fx.heroSound(heroId, "x3", g)
			end },
			{ last, function()
				-- ГЛАВНЫЙ МИГ: небо легло на землю всей тяжестью
				click(3)
				Fx.heroSound(heroId, "h3", g)
				Fx.addShake(0.6, g)
				rain(v, LOW and 6 or 18, 0.1, 1.3)
				crack(v, LOW and 6 or 14, 7)
				slabs(g, r, 1.1, rig, color, mat, nil, { { 1, LOW and 7 or 12, 0.62, -0.2 } })
				spit(v, LOW and 8 or 24, 34, 1.7, color, mat)
				sweep(v, 3, 2, color)
				-- НЕБО НА ДНЕ: каждый блок стал куском неба со звёздами, гаснут от края к середине
				for i, d in S.disc(n) do
					local far = math.sqrt(d[1] ^ 2 + d[2] ^ 2) / (n / 2)
					local spot, y, look = g + V(d[1] * S.Cell, 1, d[2] * S.Cell), nil, 0
					local tile, bed = hold("cube1", BED[i % 3 + 1], SMOOTH), (not LOW or i % 2 == 0) and hold("starbed" .. i % 3 + 1, WHITE) or nil
					local side, gone = ANG(0, rng:NextInteger(0, 3) * math.pi / 2, 0), 0.75 + 0.55 * (1 - far) + rng:NextNumber(0, 0.1)
					Forms.act(gone + 0.3, { tile, bed }, function(t, _, dt)
						-- блок сломали: кусок неба сразу падает ниже, быстрее героя, иначе накроет его сверху
						if t >= look then
							look = t + (LOW and 0.15 or 0.08)
							v.beds = v.beds or {}
							v.beds[i] = ground(spot).Y
						end
						y = y and math.max(v.beds[i], y - 160 * dt) or v.beds[i]
						local at = V(spot.X, y, spot.Z)
						local q = ss(gone, gone + 0.28, t)
						local z = (S.Cell - 0.12) * (1 - q)
						Forms.put(tile, CF(at + V(0, 0.08, 0)), V(z, 0.16, z))
						if bed then
							Forms.put(bed, CF(at + V(0, 0.2, 0)) * side, V(z, 1.4, z))
							Forms.paint(bed, WHITE:Lerp(ORCHID, 0.5 + 0.5 * math.sin(t * 7 + i)))
						end
					end)
				end
			end },
			{ last + 0.03, function()
				-- стоп-кадр чуть позже касания: на экране уже лежит небо и встали плиты, ладонь на полу
				lib.nudge(g, 1.05, 0.09, focus)
			end },
			{ last + S.LeadenPush, function()
				Fx.heroSound(heroId, "b2", g, 0.7)
				Fx.addShake(0.45, g)
				sweep(v, 2, 1.6, color)
				crumbs(g + V(0, 1, 0), LOW and 3 or 10, r * 0.8, 9, 0.7, color, mat, g.Y + (v.deep or 0) + 0.2)
			end },
		}
		v.live = true
	end

	-- что ещё живо (для тестов)
	function Leaden.count()
		local n = 0
		for _ in zones do
			n += 1
		end
		return n
	end
	return Leaden
end
