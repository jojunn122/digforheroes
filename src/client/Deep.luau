-- DEEPQUAKE (Hodrek), земля как море. Главная картинка: он бьёт кулаками в землю, и она ходит волнами из настоящих блоков, а он стоит на спокойном островке посреди шторма.
-- Замах: воткнул бисенто, сжимает кулаки. Тихо. Камни отрываются от земли, свет расходится по щелям между блоками всё дальше от него.
-- Удар и десять толчков: каждый гонит волну выше прошлой. Высота блока это сумма волн по одной формуле (sea), поэтому гребень катится, а не блоки выскакивают по одному.
-- Последняя волна встаёт стеной, замирает и валится наружу. Свет только в щелях: его рисует Swell (seams). Камера почти не трясётся (SOFT).
return function(Fx, kit, lib, Swell, Rift)
	local Deep = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(Shared.SkillShapes)
	local ground, flatDir, alive, ss = lib.ground, lib.flatDir, lib.alive, lib.ss
	local hold, when = Swell.hold, Swell.when
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, ICE = hex("FFFFFF"), hex("D6FFFA")
	local LOW = kit.QUALITY < 1
	local TAU = math.pi * 2
	local SOFT = 0.15 -- какая доля тряски осталась
	local SPEED = 68 -- с какой скоростью бежит волна, студов в секунду
	local rng = Random.new()

	local function jolt(k, pos)
		Fx.addShake(k * math.sqrt(SOFT), pos)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame or CF(0, 20, 20)
	end
	local function fist(rig, side)
		return rig.frames[side == "L" and "gripL" or "gripR"]
	end

	function Deep.ready(c, shapes, wind, heroId, focus)
		local rig, s = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local g = c.feet
		local color, mat = kit.stuff(g)
		local last = shapes[#shapes]
		local n, fin = last.pulse, last.t
		local wide = last.r
		local plant = S.PlantAt
		-- когда стена встала, когда пошла вниз, когда легла
		local WALL, FALL, LIE = fin, fin + 0.62, fin + 1.2
		local rim = wide + 3.5
		local function over()
			return c.over or not alive(rig)
		end

		-------------------------------------------------------------------------
		-- ЗАМАХ
		if focus then
			Cine.night(0.68, wind + FALL + 1, hex("0A1A33")) -- с запасом: стоп-кадр держит рассвет, а ночь считает по обычным часам
			-- светает, пока стена падает
			when(wind + FALL + 0.05, function()
				Forms.act(1, nil, function(_, k)
					Cine.night(0.68 * (1 - ss(0, 1, k)), 0.1, hex("0A1A33"))
				end)
			end)
			Cine.hold(-5, wind - 0.1)
		end
		-- воткнул бисенто
		when(plant, function()
			if over() then
				return
			end
			local at = rig.bisCf and ground(V(rig.bisCf.Position.X, g.Y + 1, rig.bisCf.Position.Z)) or g
			Light.flare(at + V(0, 0.6, 0), 4 * s, ICE, 0.2)
			Swell.dust(at, LOW and 4 or 7, 0.8 * s, 11, 1.8 * s, color)
			Swell.rocks(at + V(0, 0.3, 0), color, mat, { n = LOW and 5 or 10, r = 0.9 * s, speed = 17, size = 0.8 * s, slab = 0.3 })
			Fx.heroSound(heroId, "pl", at)
			jolt(0.62, at)
		end)
		-- камни отрываются от земли, медленно и всё выше. Удар: их вбивает обратно и тут же раскидывает волной
		do
			local m = LOW and 12 or 34
			local pebbles, list = {}, {}
			for i = 1, m do
				local big = i % 6 == 0
				local a, r = i * 2.4, (3.6 + 13 * math.sqrt(i / m)) * math.sqrt(s)
				local p = ground(g + V(math.cos(a) * r, 2, math.sin(a) * r))
				local h = hold(big and "flag" .. i % 3 + 1 or "cobble" .. i % 3 + 1, Swell.shade(color), mat)
				list[i] = h
				pebbles[i] = { h = h, p = p, far = r, out = V(math.cos(a), 0, math.sin(a)), z = (big and rng:NextNumber(2.2, 3.4) or rng:NextNumber(0.5, 1.5)) * math.sqrt(s), up = rng:NextNumber(2.2, 7.5) * (big and 0.6 or 1) * s, w = rng:NextUnitVector() * (big and 0.35 or 0.9), big = big }
			end
			local T = wind + 0.7
			Forms.act(T, list, function(t)
				if not alive(rig) then
					return true
				end
				local u = t - wind
				for i, e in pebbles do
					local late = plant + 0.15 + e.far * 0.035
					local f = ss(late, wind - 0.1, t)
					local wake = math.max(0, u - 0.03 - e.far / SPEED) -- волна дошла до камня
					local h = e.up * f * (1 - ss(-0.06, 0.02, u)) + (u > 0 and math.max(0, 26 * wake - 60 * wake * wake) or 0)
					local shiver = f > 0.5 and u < 0 and 0.05 * math.sin(t * 47 + i) or 0
					local z = e.z * ss(late - 0.1, late + 0.25, t) * (1 - ss(0.45, 0.68, u)) + 0.01
					local at = e.p + V(shiver, h + z * 0.1, 0) + e.out * 26 * wake
					if (eye().Position - at).Magnitude < 6 then
						z = 0.01
					end
					local turn = f * 2.4 + 9 * wake
					Forms.put(e.h, CF(at) * ANG(e.w.X * turn, i + e.w.Y * turn, e.w.Z * turn), e.big and V(z * 1.2, z * 0.45, z * 1.2) or V(z, z, z))
				end
			end)
		end
		-- сила стекается в кулаки: белые нити поднимаются из щелей и уходят в руки
		do
			local m = LOW and 4 or 10
			local threads = {}
			for i = 1, m do
				threads[i] = Light.line("solid", { bright = 1.5, n = LOW and 5 or 10 })
			end
			Forms.act(wind + 0.05, threads, function(t)
				if over() then
					return true
				end
				local T = 0.62
				for i, h in threads do
					local start = plant + 0.45 + (i - 1) / m * (wind - plant - 0.45 - T - 0.12)
					local q = (t - start) / T
					local hand = fist(rig, i % 2 == 0 and "L" or "R")
					if q <= 0 or q >= 1 or not hand then
						Light.off(h)
						continue
					end
					local a = i * 2.4
					local from = g + V(math.cos(a), 0, math.sin(a)) * (7 + 3 * (i % 3)) * math.sqrt(s) + V(0, 0.2, 0)
					local top = from:Lerp(hand, 0.45) + V(0, 4.5 * s, 0)
					local function on(e)
						e = math.clamp(e, 0, 1)
						return from:Lerp(top, e):Lerp(top:Lerp(hand, e), e)
					end
					local e1, e0 = 1 - (1 - q) ^ 1.6, math.max(0, 1.35 * q - 0.35)
					Light.put(h, on(e0), on(e1), 0.03, 0.2 * s * math.sin(q * math.pi) + 0.02, WHITE, 0.7, 0.05, on(e0 + (e1 - e0) * 0.33), on(e0 + (e1 - e0) * 0.67))
				end
			end)
			for j, side in { "L", "R" } do
				when(wind - 0.62 + 0.1 * j, function()
					if not over() then
						Light.flare(Swell.track(function()
							return alive(rig) and fist(rig, side) or nil
						end), 3.4 * s, ICE, 0.4)
					end
				end)
			end
			for i = 0, 3 do
				when(plant + 0.3 + i * 0.36, function()
					if not over() then
						kit.light(g + V(0, 5 * s, 0) + flatDir(eye().Position - g) * 5 * s, WHITE, 24, 0.7 + 0.35 * i, 0.6)
						Fx.heroSound(heroId, "g3", g, 0.8 + 0.14 * i)
					end
				end)
			end
		end

		-------------------------------------------------------------------------
		-- МОРЕ. u: секунды после удара. Волна k: 0 это сам удар, дальше толчки
		local lens = flatDir(eye().Position - g)
		local function crest(k)
			return k == 0 and 7.5 or 3.4 + 0.9 * k -- четвёртый толчок заметно выше первого, девятый выше героя вдвое
		end
		local function sea(far, u)
			local y, slope = 0, 0
			for k = 0, n - 1 do
				local x = far - 5 - SPEED * (u - k * S.PulseGap)
				if x > 14 or x < -26 then
					continue
				end
				-- передний склон крутой, задний пологий
				local w = x > 0 and 3.4 or 5.4
				local e = crest(k) * math.exp(-(x / w) ^ 2)
				y += e
				slope += e * -2 * x / (w * w)
			end
			return y, slope
		end
		local cols = Swell.run({
			at = g, rows = LOW and 4 or 6, life = wind + LIE + 2, rig = rig, tall = S.Cell * 3.4, calm = 1.6,
			seams = { n = LOW and 16 or 40, keep = LOW and 6 or 16, charge = function(e, t)
				-- свет расходится по щелям от героя, перед ударом горит ярче всего
				local f = ss(plant + 0.2, wind - 0.1, t)
				local on = ss(0, 5, 3 + 21 * f - e.far) * (0.12 + 0.3 * f) * (1 - ss(0, 0.25, t - wind))
				on *= 0.75 + 0.25 * math.sin(t * 9 - e.far * 0.6)
				-- с каждым толчком от кулаков по щелям бежит кольцо света, впереди волны
				local u = t - wind
				if u > 0 and u < fin + 0.5 then
					local k = math.min(n, math.floor(u / S.PulseGap))
					for q = math.max(0, k - 1), k do
						local x = e.far - SPEED * (u - q * S.PulseGap)
						on = math.max(on, (0.45 + 0.04 * q) * math.exp(-(x / 5) ^ 2) * (1 - ss(12, 34, e.far)))
					end
				end
				return on
			end },
			move = function(col, t)
				local u = t - wind
				local side = col.out:Dot(lens)
				local low = 1 - 0.72 * ss(0.2, 0.9, side) * ss(8, 20, col.far) -- со стороны камеры ниже
				if u < 0 then
					-- земля набирает воздух: медленно пучится и дрожит
					local f = ss(plant + 0.3, wind - 0.05, t)
					local y = f * (0.5 + 0.9 * col.n) * math.exp(-((col.far - 11) / 7) ^ 2)
					-- отдельные блоки медленно выходят из земли целиком и дрожат. Удар вбивает их обратно
					local pick = ss(0.76, 0.8, col.n) * ss(9, 13, col.far) * (1 - ss(27, 34, col.far))
					if pick > 0 then
						local late = plant + 0.3 + col.far * 0.014
						local h = ss(late, wind - 0.1, t)
						y += pick * h * (2.6 + 26 * (col.n - 0.76)) * (1 - 0.5 * ss(-0.1, 0.5, side)) + 0.05 * h * math.sin(t * 43 + col.n * 90)
					end
					return y * low * (1 - ss(-0.07, 0, u)), (0.06 * f + 0.4 * pick * f) * (col.n - 0.5) * (1 - ss(-0.07, 0, u))
				end
				local y, slope = sea(col.far, u)
				local go = ss(3, 11, col.far) * (1 - ss(28, 41, col.far)) * low
				y = (y * (0.88 + 0.24 * col.n) - 0.8 * ss(0, 0.4, u) * (1 - ss(fin, fin + 0.5, u))) * go
				local tilt = math.clamp(-slope * 0.24, -0.42, 0.42) * go
				-- шторм кончился, море ещё ходит: длинные пологие волны, всё тише
				local rest = ss(fin + 0.5, fin + 1.1, u) * (1 - ss(fin + 1.5, fin + 3.1, u)) * go
				local q = col.far * 0.3 - (u - fin) * 5.5
				y += rest * math.sin(q)
				tilt -= rest * 0.1 * math.cos(q)
				-- край копит волны и с последним толчком встаёт стеной
				local edge = math.exp(-((col.far - rim) / 4.6) ^ 4)
				local grow = 1.6 * ss(0.4, fin, u)
				local up = u > WALL and Forms.over(math.min(1, (u - WALL) / 0.26)) or 0
				local wall = edge * (grow + 11.5 * up) * (0.86 + 0.3 * col.n) * low
				local fall = u - FALL - 0.16 * col.n
				if fall > 0 and fall < 1.1 and wall > 0.3 then
					-- верх отломился и падает с разгоном
					return wall, 0.12, math.min(1.5, 4.6 * fall * fall + 0.4 * fall) + 1.1 * ss(0.56, 1.05, fall)
				end
				if fall >= 1.1 then
					wall, up = 0, 0 -- упала и ушла в землю
				end
				return y * (1 - 0.7 * edge * up) + wall, tilt * (1 - edge * up) + edge * up * 0.1
			end,
		})

		-------------------------------------------------------------------------
		-- УДАРЫ
		local loop = nil
		when(wind, function()
			if over() then
				return
			end
			loop = Fx.heroLoop(heroId, "l3", g)
			local at = shapes[1].a and ground(shapes[1].a + V(0, 1, 0)) or g
			Light.flare(function()
				return ground(at + V(0, 2, 0)) + V(0, 0.7, 0) -- земля под кулаками сломалась: свет падает вместе с ней
			end, 6.5 * s, ICE, 0.2)
			kit.light(at + V(0, 5, 0), WHITE, 48, 3.6, 0.5)
			-- весь шторм над ним горит одна лампа и бьётся вместе с толчками: волны видно, между толчками свет не проваливается
			Swell.lamp(FALL + 1.2, 60, hex("F4F1FF"), function(u)
				if over() then
					return nil
				end
				local beat = math.exp(-(u % S.PulseGap) * 7) * (1 - ss(fin, fin + 0.1, u))
				return g + V(0, 13, 0) - flatDir(eye().Position - g) * 6, (1.5 + 1.3 * ss(0, fin, u) + 0.9 * beat) * ss(0, 0.12, u) * (1 - ss(FALL + 0.3, FALL + 1.2, u))
			end)
			Swell.rays(g + V(0, 0.3, 0), LOW and 4 or 9, 9 * s, 13 * s, 0.45 * s)
			Swell.dust(at, LOW and 7 or 15, 3.5 * s, 30, 3.4, color)
			Swell.rocks(at + V(0, 0.5, 0), color, mat, { n = LOW and 9 or 22, r = 4 * s, speed = 32, size = 1.7 * s, slab = 0.4, up = { 0.6, 1.5 }, life = 1.4, open = true })
			-- глыбы, которые выломало первым ударом, лежат вокруг островка, пока море не успокоится
			Swell.rocks(at + V(0, 1, 0), color, mat, { n = LOW and 5 or 9, r = 6 * s, speed = 8, size = 1.9 * s, slab = 0.35, up = { 0.8, 1.5 }, life = fin + 1.2, spin = 4 })
			-- и целые блоки: кулаки выбивают из земли кольцо, оно взлетает выше героя
			for i = 1, LOW and 5 or 14 do
				local a = i * 2.4
				local out = V(math.cos(a), 0, math.sin(a))
				if out:Dot(lens) < 0.5 then
					local p = ground(at + out * rng:NextNumber(5, 11) + V(0, 3, 0))
					local tint, stuff = kit.stuff(p)
					Forms.fling("cube1", p + V(0, 1.5, 0), out * rng:NextNumber(9, 24) + V(0, rng:NextNumber(34, 56), 0), Vector3.one * rng:NextNumber(2.4, 4.4), Swell.shade(tint), { mat = stuff, floor = p.Y, life = rng:NextNumber(1.3, 1.8), spin = 6, g = 78 })
				end
			end
			jolt(1.3, at)
			-- от кулаков лопнуло всё сразу: земля рваными лучами, а над ней разбитый воздух
			Rift.floor(at, 13 * math.sqrt(s), { n = 9, life = 1.1, wide = 0.72, hole = 0.2 })
			do
				-- смотрят сверху: трещина уходит дальше за героя, иначе её лучи лягут на него
				local back = at - flatDir(eye().Position - g) * (2 + 2.5 * math.max(0, -eye().LookVector.Y - 0.35)) * s + V(0, 5.5 * s, 0)
				Rift.star(Rift.behind(back), 13.5 * math.sqrt(s), { life = 0.8, snap = 0.34, panes = 12, push = V(0, 10, 0), floor = g.Y + 0.4 })
			end
			if focus then
				-- стоп-кадр чуть позже касания: первая волна уже встала вокруг него
				when(0.075, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
				end)
				Cine.punch(11)
				Cine.roll(-1.2)
				Cine.hold(9, fin + 1.4)
				Cine.quake(2 * SOFT, 0.4)
			end
		end)
		for _, sh in shapes do
			if not sh.pulse then
				continue
			end
			when(wind + sh.t, function()
				if over() then
					return
				end
				local f = sh.pulse / n
				if focus and not sh.last then
					-- в такт толчкам камеру только отбрасывает назад. Качать её тут нельзя: владелец просил на R почти без тряски
					Cine.punch(1.4 + 2 * f)
				end
				Fx.heroSound(heroId, sh.last and "h3" or "b3", g, sh.last and 1 or 1.14 - 0.03 * sh.pulse)
				Fx.addGlow(0.22, g)
				kit.light(g + V(0, 5 * s, 0) + flatDir(eye().Position - g) * 3 * s, WHITE, 40, 1.3 + 1.1 * f, 0.6)
				-- пена: с верха волны срывает белые брызги, пока она бежит
				for i = 1, LOW and 0 or 4 do
					local a = i / 4 * TAU + sh.pulse * 0.7
					local out = V(math.cos(a), 0, math.sin(a))
					local r = 9 + 3 * (i % 3)
					when((r - 5) / SPEED, function()
						if out:Dot(lens) < 0.6 and not over() then
							kit.puff(ground(g + out * r + V(0, 4, 0)) + V(0, crest(sh.pulse) * 0.8, 0), 3, { color = WHITE, color2 = ICE, size = 0.42, life = 0.55, speed = 13, up = 11 })
						end
					end)
				end
				if sh.last then
					jolt(1.2, g)
					Fx.fadeLoop(loop or {}, 0.9)
					kit.light(g + V(0, 6, 0), WHITE, 52, 2.4, 0.7)
					when(0.3, function()
						kit.light(g + V(0, 9, 0), hex("F4F1FF"), 58, 1.8, 1.2) -- стена стоит в белом свете
					end)
					if focus then
						Cine.punch(8)
						Cine.roll(1.2)
					end
					-- последний толчок раскалывает пол вокруг него: в шахте сверху стен почти не видно, а пол виден весь
					local me = rig.frames.root * Vector3.zero -- за скилл яма стала глубже: ищем пол под ним сейчас, а не тот, с которого начинали
					Rift.floor(ground(V(g.X, me.Y + 1, g.Z)), 12 * math.sqrt(s), { n = 9, life = FALL - WALL + 0.45, wide = 0.95, hole = 0.2 })
					-- по вставшей стене снизу вверх бегут трещины: сейчас она рухнет
					Rift.scars(cols, g, { n = 16, life = FALL - WALL + 0.3, wait = 0.12, hold = 0.75, late = function(col)
						return 0.24 * col.n
					end, pick = function(col, side)
						return math.abs(col.far - rim) < 4 and col.out:Dot(side) < 0.25 and 1.1 or nil
					end })
					Swell.dust(g, LOW and 6 or 12, rim * 0.8, 10, 4, color)
				end
				-- гребень срывает с земли камни и пыль и бросает их вперёд, как брызги
				local turn = rng:NextNumber(0, TAU)
				local m = LOW and 2 or 5 + math.floor(3 * f)
				for i = 1, m do
					local a = turn + i / m * TAU
					local out = V(math.cos(a), 0, math.sin(a))
					local r = rng:NextNumber(9, 20)
					when((r - 5) / SPEED, function()
						if out:Dot(lens) > 0.75 or over() then
							return
						end
						local p = ground(g + out * r + V(0, 4, 0))
						local tint, stuff = kit.stuff(p)
						for q = 1, LOW and 1 or 2 do
							Forms.fling(q == 1 and "cobble" .. i % 3 + 1 or "flag" .. i % 3 + 1, p + V(0, 2.5 + 3 * f, 0), (out * rng:NextNumber(0.7, 1.2) + V(rng:NextNumber(-0.3, 0.3), rng:NextNumber(0.7, 1.4), rng:NextNumber(-0.3, 0.3))) * (15 + 12 * f), q == 1 and rng:NextNumber(0.9, 2) or V(2.6, 0.8, 2.2) * rng:NextNumber(0.7, 1.2), Swell.shade(tint), { mat = stuff, floor = p.Y, life = rng:NextNumber(0.8, 1.2) })
						end
						-- гребень выбрасывает целый блок
						if i % (LOW and 2 or 3) ~= 0 then
							Forms.fling("cube1", p + V(0, 3 + 4 * f, 0), out * rng:NextNumber(10, 22) + V(0, 26 + 18 * f, 0), Vector3.one * rng:NextNumber(2.2, 3 + 1.2 * f), Swell.shade(tint), { mat = stuff, floor = p.Y, life = 1.25, spin = 7, g = 74 })
						end
						Swell.dust(p + V(0, 1.5, 0), 1, 0, 0, 3 + 2 * f, tint)
					end)
				end
			end)
		end
		-- стена легла: каждый столб бьёт в землю, глыбы и пыль
		when(wind + FALL + 0.56, function()
			if over() then
				return
			end
			jolt(1.4, g)
			Fx.heroSound(heroId, "f3", g)
			for i, col in cols do
				if col.q and math.abs(col.far - rim) < 4.4 and (not LOW or i % 3 == 0) then
					local p = col.p + col.out * (S.Cell * 0.5 + rng:NextNumber(3, 10))
					local tint, stuff = kit.stuff(col.p)
					for q = 1, LOW and 1 or 2 do
						Forms.fling(q == 1 and "cobble" .. i % 3 + 1 or "flag" .. i % 3 + 1, p + V(0, 1, 0), (col.out * rng:NextNumber(0.2, 1.1) + V(rng:NextNumber(-0.4, 0.4), rng:NextNumber(0.6, 1.3), rng:NextNumber(-0.4, 0.4))) * 20, q == 1 and rng:NextNumber(1.6, 3.4) or V(3.6, 1.1, 3) * rng:NextNumber(0.7, 1.2), Swell.shade(tint), { mat = stuff, floor = p.Y, life = 1.5 })
					end
					-- стена ломается на блоки
					if i % (LOW and 4 or 2) == 0 then
						Forms.fling("cube1", p + V(0, 2, 0), col.out * rng:NextNumber(8, 22) + V(0, rng:NextNumber(18, 34), 0), Vector3.one * rng:NextNumber(2.4, 4.2), Swell.shade(tint), { mat = stuff, floor = p.Y, life = 1.6, spin = 6 })
					end
					-- пыль встаёт валом за упавшей стеной
					if i % (LOW and 2 or 1) == 0 then
						kit.puff(p + V(0, 3, 0), 3, { texture = kit.PUFF, color = tint:Lerp(WHITE, 0.3), color2 = tint, size = 4, size2 = 11, tr = 0.35, life = 1.5, speed = 9, up = 5 })
					end
				end
			end
		end)
	end
	function Deep.burst() end

	return Deep
end
