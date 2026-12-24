-- MAELSTROM CROWN (Hodrek), торнадо. Главная картинка: он крутит бисенто над головой, как винт, и вокруг него встаёт торнадо, которое вырывает из земли настоящие блоки, носит их по спирали и перемалывает.
-- Урон идёт ровно, раз в S.MaelGap секунд (beat). На каждом ударе всё видно сразу: из земли вылетают новые блоки, от тех, что уже летят, откалываются куски, по земле бежит кольцо шириной с настоящую зону.
-- Последний удар: вихрь сжимается в жгут, герой рубит вниз, всё, что летало, разлетается, а из земли встаёт каменная корона.
-- Место любой вещи в вихре считает одна функция spot(высота 0..1, угол): по ней живут мазки ветра (gust), прозрачные полосы (mist), нити и блоки. Со стороны камеры вихрь ниже колен героя, за спиной выше всего: поэтому героя видно.
-- Угол бисенто даёт S.maelSpin, позу и клинок ведут Dances и Titan по нему же. Формы из FxTwisterMesh.
return function(Fx, kit, lib, Swell, Rift)
	local Twister = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S, Rig = require(Shared.SkillShapes), require(Shared.Rig)
	local ground, flatDir, alive, ss, out3 = lib.ground, lib.flatDir, lib.alive, lib.ss, lib.out3
	local hold, when = Swell.hold, Swell.when
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, PALE, BLUE, DEEP, NIGHT = hex("FFFFFF"), hex("B9D8FF"), hex("3A86FF"), hex("1A4FA8"), hex("06111C") -- синее, чем кажется: неон светлеет и уходит в бирюзу
	local LAMP = hex("C6CBFF") -- сиреневатая: от чисто голубой песок зеленеет
	local TINT = hex("0A1A33")
	local LOW = kit.QUALITY < 1
	local PI, TAU = math.pi, math.pi * 2
	local C = S.Cell
	local SOFT = 0.5 -- какая доля тряски осталась
	local rng = Random.new()

	local function jolt(k, pos)
		Fx.addShake(k * math.sqrt(SOFT), pos)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame or CF(0, 20, 20)
	end
	local function round(a)
		return V(-math.sin(a), 0, -math.cos(a)) -- как у бисенто: угол растёт влево
	end
	-- кривая ровно через четыре точки дуги, иначе линия срежет угол
	local function arc(h, a, b, c, d, w0, w1, color, tr0, tr1)
		Light.put(h, a, d, w0, w1, color, tr0, tr1, (a * -5 + b * 18 - c * 9 + d * 2) / 6, (a * 2 - b * 9 + c * 18 - d * 5) / 6)
	end

	function Twister.ready(c, shapes, wind, heroId, focus)
		local rig, s = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local one = math.sqrt(s)
		local n, fin = #shapes - 1, shapes[#shapes]
		local R, wide = shapes[1].r, fin.r
		local last = S.maelAt(n)
		local g = c.feet
		local color, mat = kit.stuff(g)
		local function over()
			return c.over or not alive(rig)
		end

		-------------------------------------------------------------------------
		-- ВИХРЬ. Всё, что меняется от кадра к кадру, считаем один раз
		local u, turn = -wind, 0 -- время от замаха, на сколько вихрь повернулся
		local pow, pinch, pulse = 0, 0, 0 -- вырос, сжался в жгут, удар прямо сейчас
		local steep, lift = 0, 0 -- камера смотрит сверху; герой уже в яме, а края целы: вихрь выше на столько
		local lens = flatDir(eye().Position - g)
		local room = {} -- сколько места до стены в восемь сторон
		-- h: 0 у земли, 1 наверху. a: угол. out: во сколько раз дальше от середины. Второе число: насколько это место между героем и камерой
		local function spot(h, a, out)
			local d = round(a)
			local near = ss(0.02, 0.8, d:Dot(lens))
			-- перед героем всё проходит узким кольцом у ног, за спиной раскрывается воронкой
			local r = (5 + 8.5 * h ^ 1.3 * (1 - 0.8 * near)) * one * (0.45 + 0.55 * pow) * (1 - 0.42 * pinch * ss(0.1, 0.5, h)) * (1 + 0.05 * pulse) * (out or 1)
			r *= (1 + 0.22 * near) * (1 - 0.18 * steep)
			local y = 21 * one * h * (0.25 + 0.75 * pow) * (1 + 0.3 * pinch) * (1 - 0.5 * steep)
			y = y * (1 - 0.86 * near) + lift * (1 - near) * ss(0, 0.25, h)
			if y < lift + 2 then
				r = math.min(r, room[math.floor(a / TAU * 8 + 0.5) % 8] or r) -- в шахте стены рядом
			end
			-- качается, чем выше, тем сильнее
			local sway = 2.2 * h * (1 - pinch) * one
			return g + d * r + V(math.sin(u * 2.3 + h * 2.2) * sway, 0.5 + y, math.cos(u * 1.7 + h * 2.2) * sway), near
		end

		if focus then
			Cine.night(0.6, wind + fin.t + 1.2, TINT) -- с запасом: стоп-кадр держит рассвет, а ночь считает по обычным часам
			when(wind + fin.t + 0.3, function()
				Forms.act(0.9, nil, function(_, k)
					Cine.night(0.6 * (1 - ss(0, 1, k)), 0.1, TINT)
				end)
			end)
			Cine.hold(-4, wind)
		end

		-------------------------------------------------------------------------
		-- ЗАМАХ: камни отрываются от земли, и их начинает закручивать
		do
			local m = LOW and 8 or 20
			local pebbles, list = {}, {}
			for i = 1, m do
				local h = hold("cobble" .. i % 3 + 1, Swell.shade(color), mat)
				list[i] = h
				pebbles[i] = { h = h, a = i * 2.4, r = (2.6 + 6.4 * math.sqrt(i / m)) * s, z = rng:NextNumber(0.5, 1.5) * s, up = rng:NextNumber(0.6, 3) * s, w = rng:NextUnitVector() * 3, late = rng:NextNumber(0, 0.25) }
			end
			local T = wind + S.MaelUp + 0.3
			Forms.act(T, list, function(t)
				if over() then
					return true
				end
				local go = math.max(0, t - wind + 0.1)
				for _, e in pebbles do
					local up = ss(0.1 + e.late, wind, t)
					local p = g + round(e.a + turn * 0.8) * e.r * (1 - 0.15 * up) + V(0, e.up * up + 7 * go * go, 0)
					local z = e.z * ss(0.1, 0.25 + e.late, t) * (1 - ss(T - 0.25, T, t)) * ss(5, 9, (eye().Position - p).Magnitude) + 0.01
					Forms.put(e.h, CF(p) * ANG(e.w.X * t, e.w.Y * t, e.w.Z * t), V(z, z, z))
				end
			end)
		end
		when(wind * 0.9, function()
			if over() then
				return
			end
			-- рванул бисенто над головой: земля под ним треснула
			Swell.dust(g, LOW and 5 or 9, 1.6 * s, 18, 2 * s, color)
			Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = LOW and 5 or 10, r = 2 * s, speed = 19, size = 0.8 * s, slab = 0.3 })
			jolt(0.45, g)
			Fx.heroSound(heroId, "pl", g)
			if focus then
				Cine.punch(4)
				Cine.hold(8, fin.t - 0.1)
			end
		end)

		-------------------------------------------------------------------------
		-- ИЗ ЧЕГО СОБРАН
		local list, gusts, mists, threads = {}, {}, {}, {}
		local function put(h)
			table.insert(list, h)
			return h
		end
		do
			local tiers, each = LOW and 4 or 5, LOW and 3 or 4
			for i = 1, tiers do
				for j = 1, each - (not LOW and i == 1 and 1 or 0) do
					local kind = (i + j * 2) % 4 + 1
					local e = { a = j / each * TAU + i * 1.9, h = (i - 0.55) / tiers + rng:NextNumber(-0.05, 0.05), pace = 1.25 - 0.4 * i / tiers + rng:NextNumber(-0.06, 0.06), fat = rng:NextNumber(0.85, 1.25), out = rng:NextNumber(0.93, 1.08) }
					e.core = put(hold("gust" .. kind, (i + j) % 3 == 0 and BLUE or (i + j) % 3 == 1 and PALE or WHITE, NEON))
					e.rim = not LOW and put(hold("gustrim" .. kind, NIGHT, SMOOTH)) or nil
					table.insert(gusts, e)
				end
			end
			for i = 1, LOW and 6 or 11 do
				local e = { a = i * 2.4, h = 0.08 + 0.86 * (i - 1) / (LOW and 5 or 10), pace = 0.7 + 0.12 * (i % 3) }
				e.core = put(hold("mist" .. i % 2 + 1, i % 2 == 0 and DEEP or hex("2F74D8"), NEON, 1))
				table.insert(mists, e)
			end
			for i = 1, LOW and 6 or 14 do
				threads[i] = { h = put(Light.line("solid", { bright = 1.5, n = LOW and 6 or 12 })), a = i * 2.4, y = i * 0.618 % 1, pace = 1.3 + 0.25 * (i % 3), long = 0.7 + 0.25 * (i % 4), w = 0.1 + 0.05 * (i % 3) }
			end
		end
		-- след клинка: круг, который он чертит над головой
		local tail, butt = {}, put(Light.line("solid", { bright = 1.4, n = LOW and 6 or 12 }))
		for i = 1, LOW and 2 or 4 do
			tail[i] = put(Light.line("solid", { bright = 1.8, z = 0.1, n = LOW and 8 or 14 }))
		end
		local disc = put(Light.hoop("glow", { bright = 1.1 }))

		-- БЛОКИ: каждый удар вырывает из земли новые
		local MANY = LOW and 14 or 32
		local blocks = {}
		local function crumble(b, k) -- от блока отлетают куски по ходу вихря
			local fly = b.v and b.v * 0.6 or Vector3.zero
			for i = 1, k do
				Forms.fling("cobble" .. i % 3 + 1, b.p + rng:NextUnitVector() * b.size * 0.3, fly + rng:NextUnitVector() * 11 + V(0, 5, 0), b.size * rng:NextNumber(0.2, 0.42), Swell.shade(b.color), { mat = b.mat, g = 60, life = rng:NextNumber(0.5, 0.85), spin = 9 })
			end
		end
		local function rip(k)
			for i = 1, k do
				if #blocks >= MANY then
					return
				end
				local a = turn + i / k * TAU + rng:NextNumber(-0.5, 0.5)
				local d = round(a)
				local from = ground(g + d * rng:NextNumber(0.72, 1.08) * R + V(0, 5, 0))
				local tint, stuff = kit.stuff(from)
				local z = rng:NextNumber(2.5, 4.4) * (LOW and 1.1 or 1)
				table.insert(blocks, {
					q = hold("cube1", tint:Lerp(WHITE, rng:NextNumber(0.08, 0.3)), stuff), color = tint, mat = stuff, from = from, p = from, a = a, born = u, size = z, full = z, wear = 1,
					life = rng:NextNumber(1.5, 2.2), top = rng:NextNumber(0.8, 1.02), pace = rng:NextNumber(0.85, 1.1), out = rng:NextNumber(0.92, 1.16), w = rng:NextUnitVector() * rng:NextNumber(3, 6), r = ANG(0, rng:NextNumber(0, TAU), 0),
				})
				if i % 2 == 1 then
					Swell.dust(from, 1, 0.5, 5, 2, tint)
				end
			end
		end

		-------------------------------------------------------------------------
		-- КАЖДЫЙ КАДР
		local loop, beat, look, gone = nil, 0, 0, false
		local burst -- когда лопнул
		local function finish()
			gone = true
			for _, b in blocks do
				Forms.give(b.q)
			end
			table.clear(blocks)
			Fx.fadeLoop(loop or {}, 0.3)
		end
		Forms.act(wind + fin.t + 0.5, list, function(t, _, dt)
			if gone or over() then
				if not gone then
					finish()
				end
				return true
			end
			u = t - wind
			if not burst then
				local want = ground((rig.feetAt or rig.frames.root * Vector3.zero) + V(0, 1, 0))
				g = g:Lerp(want, math.min(1, dt * 12))
			end
			lens = flatDir(eye().Position - g)
			steep += (ss(0.6, 0.82, -eye().LookVector.Y) - steep) * math.min(1, dt * 6)
			pow = ss(-0.25, 0.75, u)
			pinch = ss(last + 0.12, fin.t - 0.04, u)
			local since = beat > 0 and u - S.maelAt(beat) or 9
			pulse = math.exp(-since * 9)
			turn += dt * (1.5 + 5.6 * pow + 1.4 * pulse + 6 * pinch)
			if not loop and u > -0.2 then
				loop = Fx.heroLoop(heroId, "l2", g)
			end
			-- края ямы и стены вокруг
			if t > look then
				look = t + 0.2
				local sum = 0
				for i = 0, 7 do
					local d = round(i / 8 * TAU)
					local p = Swell.top(g + d * (R + 1))
					sum += p and math.clamp(p.Y - g.Y, 0, C * 1.1) / 8 or 0
					room[i] = math.max(3.6, Swell.free(g, d, 24) - 1)
				end
				c.edge = sum
			end
			lift += ((c.edge or 0) - lift) * math.min(1, dt * 5)
			local cam = eye().Position
			local bye = burst and (u - fin.t) / 0.42 or 0 -- после удара вихрь раздувается и рвётся
			local puff = 1 + 1.5 * out3(bye)

			for _, e in gusts do
				local a = e.a + turn * e.pace
				local h = math.clamp(e.h + 0.03 * math.sin(u * 3 + e.a), 0.03, 1)
				local p, near = spot(h, a, e.out * puff)
				local show = ss(e.h * 0.55 - 0.2, e.h * 0.55 + 0.25, u) * (1 - ss(0.25, 1, bye))
				local dist = (cam - p).Magnitude
				show *= ss(9, 14, dist) * (1 - ss(0.25, 0.7, near) * math.max(ss(0.35, 0.6, e.h), math.min(1, bye * 4))) -- у самой камеры и наверху перед ней пусто
				local mid = V(g.X, p.Y, g.Z)
				local r = V(p.X - g.X, 0, p.Z - g.Z).Magnitude
				-- перед героем мазок тоньше, у удара толще
				local fat = 11 * e.fat * one * math.clamp(dist / 30, 0.45, 1) * (1 + 0.35 * pulse) * (1 - 0.5 * near) * show * math.clamp(r / 9, 0.35, 1) -- вихрь узкий: мазок короткий, значит и тонкий
				local cf = CF(mid) * ANG(0, a, 0) * ANG(0.09 * math.sin(u * 2 + e.a), 0, 0.1 * math.sin(u * 2.4 + e.a * 2))
				local size = show > 0.02 and V(r, math.max(0.05, fat), r) or V(0.05, 0.05, 0.05)
				Forms.put(e.core, cf, size)
				if e.rim then
					Forms.put(e.rim, cf, size)
				end
			end
			for _, e in mists do
				local a = e.a + turn * e.pace
				local p, near = spot(e.h, a, 1.04 * puff)
				local show = ss(e.h * 0.5 - 0.1, e.h * 0.5 + 0.4, u)
				local r = V(p.X - g.X, 0, p.Z - g.Z).Magnitude
				Forms.put(e.core, CF(V(g.X, p.Y, g.Z)) * ANG(0, a, 0), V(r, 15 * one * (1 - 0.4 * steep), r))
				-- держит воронку сзади, перед героем пропадает
				Forms.fade(e.core, math.clamp(1 - (0.3 + 0.12 * pulse) * show * ss(8, 16, (cam - p).Magnitude) * (1 - near) ^ 2 * (1 - math.min(1, bye * 1.4)), 0, 1))
			end
			for _, e in threads do
				local y = (e.y + u * 0.16) % 1 -- ползут вверх
				local a = e.a + turn * e.pace
				local function at(q)
					return (spot(math.clamp(y - 0.05 * q, 0, 1), a - e.long * q, 1.08 * puff))
				end
				local _, near = spot(y, a)
				local _, near2 = spot(y, a - e.long)
				local on = pow * (1 - ss(0, 0.2, math.max(near, near2))) * ss(0, 0.12, y) * (1 - ss(0.88, 1, y)) * (1 - math.min(1, bye))
				local head = at(0)
				if on < 0.03 or (cam - head).Magnitude < 9 then
					Light.off(e.h)
				else
					arc(e.h, head, at(1 / 3), at(2 / 3), at(1), e.w * 1.6 * one * on, 0.02, WHITE:Lerp(BLUE, 0.6 * y), 0.1 + 0.55 * near, 0.95)
				end
			end

			-- СЛЕД КЛИНКА
			local bis = rig.bisCf
			local live = bis and ss(-0.25, 0.1, u) * (1 - ss(fin.t - S.MaelChop - 0.12, fin.t - S.MaelChop + 0.06, u)) or 0
			if live > 0.02 then
				local hub = bis.Position - bis.UpVector * 0.55 * s
				local q = S.maelSpin(u, n)
				local function at(e, r)
					return hub + Rig.rotor(q - e, c.dir) * r * s
				end
				local long = 2.5 / #tail
				for i, h in tail do
					local e = (i - 1) * long
					local f0, f1 = 1 - (i - 1) / #tail, 1 - i / #tail
					arc(h, at(e, 5.2), at(e + long / 3, 5.2), at(e + long * 2 / 3, 5.2), at(e + long, 5.2), (i == 1 and 0.12 or 0.75 * f0) * s * live, 0.75 * s * f1 * live + 0.02, WHITE:Lerp(BLUE, 0.7 * (1 - f0)), 0.08 + 0.7 * (1 - f0), 0.08 + 0.7 * (1 - f1))
				end
				arc(butt, at(PI, 1.8), at(PI + 0.5, 1.8), at(PI + 1, 1.8), at(PI + 1.5, 1.8), 0.3 * s * live, 0.02, PALE, 0.3, 1)
				local flat = Rig.rotor(0, c.dir)
				Light.putHoop(disc, CFrame.lookAt(hub, hub + flat), 4 * s, 2.6 * s, BLUE, 1 - 0.3 * live)
			else
				for _, h in tail do
					Light.off(h)
				end
				Light.off(butt)
				Light.off(disc)
			end

			-- БЛОКИ
			for i = #blocks, 1, -1 do
				local b = blocks[i]
				local age = u - b.born
				local k = age / b.life
				if k >= 1 then
					-- домолол: рассыпался наверху
					crumble(b, LOW and 2 or 4)
					Forms.give(b.q)
					table.remove(blocks, i)
					continue
				end
				b.a += dt * (1.5 + 5.6 * pow + 6 * pinch) * b.pace * (1.1 - 0.35 * k) * ss(0, 0.25, age)
				local h = b.top * ss(0, 1, 0.08 + 0.92 * k)
				local p, near = spot(h, b.a, b.out)
				-- вылетел из земли вверх, и тут его подхватило
				local caught = ss(0.1, 0.4, age)
				p = (b.from + V(0, 26 * age - 26 * age * age, 0)):Lerp(p, caught)
				if dt > 0 then
					b.v = (p - b.p) / dt
					b.v = b.v.Magnitude > 70 and b.v.Unit * 70 or b.v
				end
				b.p = p
				b.size += (b.full * b.wear - b.size) * math.min(1, dt * 18)
				local z = b.size * (1 - 0.35 * near) * ((cam - p).Magnitude < 10 and 0 or 1) + 0.01
				Forms.put(b.q, CF(p) * ANG(b.w.X * age, b.w.Y * age, b.w.Z * age) * b.r, V(z, z, z))
			end
			Fx.keepGlow(0.14 * pow + 0.12 * pinch, g)
			if focus then
				Cine.squeeze(0.4 * pinch * (burst and 0 or 1))
			end
		end)
		Swell.lamp(wind + fin.t, 46, LAMP, function(t)
			if over() then
				return nil
			end
			return g + V(0, 9 * one, 0) + lens * 4 * s, (1.5 * pow + 0.9 * pulse + 1.2 * pinch) * ss(0, 0.2, t)
		end)

		-------------------------------------------------------------------------
		-- РОВНЫЕ УДАРЫ
		for k = 1, n do
			when(wind + S.maelAt(k), function()
				if over() then
					return
				end
				beat = k
				-- всё, что летит, трескается и теряет кусок
				for i, b in blocks do
					if u - b.born > 0.3 then
						b.wear *= 0.8
						if not LOW or i % 3 == k % 3 then
							crumble(b, 1)
						end
					end
				end
				rip(LOW and 4 or 7)
				Light.ripple(CF(g + V(0, 0.5 + lift, 0)), 0.45 * R, R, 0.3, k % 2 == 0 and BLUE or PALE, 0.34)
				Fx.heroSound(heroId, "x2", g, 0.8 + 0.03 * k)
				if k % 4 == 1 then
					jolt(0.36, g)
					Fx.heroSound(heroId, "q2", g, 0.85 + 0.03 * k)
				end
				if focus then
					Cine.punch(1.6)
					if k % 4 == 1 then -- камеру качает редко: наклон на каждом ударе укачивает
						Cine.roll((k % 8 == 1 and 1 or -1) * 0.5)
					end
				end
			end)
		end
		-- ЗЕМЛЯ вокруг ходит воронкой: два гребня бегут по кругу вместе с вихрем, блоки клонит внутрь
		when(wind - 0.1, function()
			if over() then
				return
			end
			local function arms(d, far)
				return math.max(0, math.cos(2 * (math.atan2(-d.X, -d.Z) - turn * 0.55) + far * 0.2))
			end
			Swell.run({ at = g, rows = LOW and 3 or 5, from = 5, life = fin.t + 0.08, rig = rig, calm = 1.8, seams = { tint = BLUE, n = LOW and 6 or 24, keep = 0, charge = function(e)
				return 0.75 * arms(flatDir(e.at - V(g.X, 0, g.Z)), e.far) ^ 3 * pow * math.exp(-((e.far - R) / 7) ^ 2)
			end }, move = function(col)
				local side = 1 - 0.75 * ss(0.1, 0.8, col.out:Dot(lens))
				local wave = arms(col.out, col.far) ^ 2 * math.exp(-((col.far - R - 3) / 8) ^ 2)
				local beatUp = pulse * math.exp(-((col.far - R) / 5) ^ 2)
				local y = ((1.2 + 4.4 * col.n) * wave + 1.3 * beatUp * col.n) * pow * side
				return y, -0.05 * y
			end })
		end)

		-------------------------------------------------------------------------
		-- ПОСЛЕДНИЙ УДАР
		when(wind + fin.t, function()
			if over() then
				return
			end
			burst = u
			Fx.fadeLoop(loop or {}, 0.25)
			local at = g
			local tint, stuff = kit.stuff(at)
			-- всё, что крутилось, летит наружу по касательной
			for i, b in blocks do
				local out = flatDir(b.p - at)
				local v = out * rng:NextNumber(26, 46) + V(out.Z, 0, -out.X) * rng:NextNumber(14, 30) + V(0, rng:NextNumber(4, 24), 0)
				local open = out:Dot(lens) < 0.55
				if open then
					Forms.fling("cube1", b.p, v, b.size * 1.1, b.color, { mat = b.mat, g = 80, floor = at.Y + 0.2, life = rng:NextNumber(1, 1.6), spin = 8 })
				end
				if not LOW and i % 2 == 0 then
					b.v = v
					crumble(b, 2)
				end
				Forms.give(b.q)
			end
			table.clear(blocks)
			local tip = rig:bisTip(1)
			local hit = ground((tip and tip.Position or at + c.dir * 6) + V(0, 2, 0))
			Light.flare(hit + V(0, 0.8, 0), 9 * s, BLUE, 0.2)
			Light.ripple(CF(at + V(0, 0.6, 0)), 4, wide * 1.5, 0.6, BLUE, 0.5)
			Light.ripple(CF(at + V(0, 5 * s, 0)), 6, wide * 1.9, 0.34, PALE, 0.4)
			kit.light(at + V(0, 5, 0), LAMP, 46, 4.4, 0.35)
			when(0.12, function()
				kit.light(at + V(0, 9, 0), LAMP, 44, 2.4, 1.1)
			end)
			if focus then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.09)
				Cine.punch(12)
				Cine.roll(1.5)
				Cine.hold(7, 0.7)
				Cine.quake(0.6 * SOFT, 0.5)
			end
			jolt(1.3, at)
			Fx.heroSound(heroId, "h2", at)
			when(0.2, function()
				Fx.heroSound(heroId, "r2", at)
			end)
			-- торнадо больше нет, на его месте встаёт каменная корона: блоки вокруг ямы поднимаются зубцами и валятся наружу. Со стороны камеры она низкая.
			-- Волна прошла наружу, зубцы выросли с перелётом, постояли и медленно сели
			local rim = wide + 3
			local function toothOf(col)
				return math.max(0, math.cos(math.atan2(col.out.X, col.out.Z) * 7 + 0.6)) ^ 0.8, math.exp(-((col.far - rim) / 5.5) ^ 2)
			end
			local cols = Swell.run({ at = at, rows = LOW and 4 or 5, life = 3, rig = rig, tall = S.Cell * 3, calm = 1.25, move = function(col, tt)
				local x = col.far - 6 - 62 * tt
				local bump = math.exp(-(x / 5) ^ 2) * 5.5 * (1 - col.far / 44)
				local late = tt - (col.far - 6) / 62
				local sit = 1 - ss(1.5 + 0.5 * col.n, 2.5 + 0.4 * col.n, tt)
				local up = (late > 0 and Forms.over(math.min(1, late / 0.24)) or 0) * sit
				local tooth, edge = toothOf(col)
				local low = 1 - 0.8 * ss(0.15, 0.85, col.out:Dot(lens))
				local bowl = 1 - ss(6, wide, col.far)
				local y = bump + (edge * (1 + 8 * tooth + 1.5 * col.n) * low - (0.6 + 2.2 * col.n) * bowl) * up
				return y, (0.02 * bump * (x > 0 and 1 or -1) + edge * (0.16 + 0.4 * tooth) * low + bowl * (col.n - 0.5) * 0.7) * up
			end })
			-- свет перетёк в камень: по каждому зубцу снизу вверх бежит рваная трещина, горит и остывает
			Rift.scars(cols, at, { n = 12, life = 2.1, tint = BLUE, wait = 0.06, hold = 0.4, late = function(col)
				return (col.far - 6) / 62 + 0.05
			end, pick = function(col)
				local tooth, edge = toothOf(col)
				return tooth * edge > 0.42 and col.out:Dot(lens) < 0.35 and 0.75 + 0.5 * tooth or nil
			end })
			-- земля лопнула от середины ямы наружу, а воздух за спиной героя раскололся, как стекло
			Rift.floor(at, wide * 1.35, { n = 10, life = 1.2, wide = 0.75, hole = 0.3, tint = BLUE })
			do
				local back = at - lens * 5 * s + V(0, 8.5 * s + lift * (1 - steep), 0) -- из ямы трещина поднимается на её край. Смотрят сверху: остаётся ниже, иначе уйдёт за экран
				Rift.star(Rift.behind(back), wide * 1.45, { tint = BLUE, life = 0.95, snap = 0.3, panes = 11, push = lens * 12, floor = at.Y + 0.4 })
			end
			Swell.rocks(at + V(0, 0.6, 0), tint, stuff, { n = LOW and 9 or 22, r = wide * 0.55, speed = 34, size = 2.2 * s, slab = 0.4, up = { 0.5, 1.6 }, life = 1.5, open = true })
			Swell.dust(at, LOW and 7 or 16, wide * 0.7, 20, 4.4, tint)
			-- глыбы лежат вокруг, пока земля не сядет
			Swell.rocks(at + V(0, 1, 0), tint, stuff, { n = LOW and 5 or 11, r = 5 * s, speed = 9, size = 2.4 * s, slab = 0.35, up = { 0.8, 1.6 }, life = 2.9, spin = 4 })
			Swell.dust(at, LOW and 4 or 9, wide * 1.25, 12, 3.6, tint)
		end)
	end
	function Twister.burst() end

	return Twister
end
