-- DEEPQUAKE (Hodrek), три удара ногой. Главная картинка: старый великан медленно заносит ногу и бьёт в землю, и вокруг него всё взлетает. Каждый удар сильнее и шире прошлого, перед третьим нога взлетает выше головы. Бьёт всегда одной ногой, вторая от земли не отрывается.
-- Замах: по занесённой ноге бегут трещины света, свет по щелям земли стекается под неё, камни и блоки отрываются от земли и висят. Тихо.
-- Удар: всё, что висело, вбивает обратно. От ступни наружу катится крутой вал из настоящих блоков, целые блоки летят выше героя, за валом земля подпрыгивает и остаётся ломаной.
-- Третий удар: по краю встаёт стена, замирает и валится наружу. Время ударов в S.StompAt, их же берёт поза DANCES.tremor. Место удара это ступня в тот самый миг.
return function(Fx, kit, lib, Swell, Rift)
	local Deep = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(Shared.SkillShapes)
	local ground, flatDir, alive, ss = lib.ground, lib.flatDir, lib.alive, lib.ss
	local hold, when = Swell.hold, Swell.when
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, ICE, LAMP = hex("FFFFFF"), hex("D8EAFF"), hex("F4F1FF")
	local LOW = kit.QUALITY < 1
	local SOFT = 0.62 -- доля тряски, как на Skybreaker: владелец попросил здесь хорошую тряску (2026-12-24), раньше было 0.15
	local SPEED = 74 -- с какой скоростью катится вал, студов в секунду
	local SIDE = "R" -- бьёт всегда одной и той же ногой: так просил владелец (2026-12-24)
	local REST = 0.2 -- столько секунд после удара он снова поднимает ногу
	local CREST = { 8, 12, 10 } -- высота вала. У третьего ниже: за ним встаёт стена
	local FORCE = { 0.6, 0.8, 1 }
	local rng = Random.new()

	local function jolt(k, pos)
		Fx.addShake(k * math.sqrt(SOFT), pos)
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame or CF(0, 20, 20)
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function flat(p)
		return V(p.X, 0, p.Z)
	end

	function Deep.ready(c, shapes, wind, heroId, focus)
		local rig, s = c.rig, math.clamp(c.rig.scale, 1, 2.2)
		local one = math.sqrt(s)
		local g = c.feet
		local color, mat = kit.stuff(g)
		local T, n = S.StompAt, #S.StompAt
		local fin = T[n]
		local plant = S.PlantAt
		local reach = {} -- докуда достаёт каждый удар
		for _, sh in shapes do
			reach[sh.stomp] = math.max(reach[sh.stomp] or 0, sh.r)
		end
		-- когда стена встала, когда пошла вниз, когда легла. Стоит ближе края удара: дальше её не видно
		local WALL, FALL, LIE = fin + 0.1, fin + 0.66, fin + 1.24
		local rim = math.min(reach[n], 19) + 3
		local at = {} -- куда пришлась ступня
		for k = 1, n do
			at[k] = g + c.dir * 1.2 * s
		end
		local function over()
			return c.over or not alive(rig)
		end
		local function foot(k)
			local J = rig.frames
			return (J["foot" .. SIDE] or J["leg" .. SIDE]).Position
		end
		-- насколько нога занесена для удара k: 0..1
		local function charge(k, u)
			local from = k == 1 and plant + 0.1 - wind or T[k - 1] + REST
			return ss(from, T[k] - 0.12, u)
		end
		local lens = flatDir(eye().Position - g)

		if focus then
			Cine.night(0.66, wind + FALL + 1, hex("0A1A33")) -- с запасом: стоп-кадр держит рассвет, а ночь считает по обычным часам
			when(wind + FALL + 0.05, function()
				Forms.act(1, nil, function(_, k)
					Cine.night(0.66 * (1 - ss(0, 1, k)), 0.1, hex("0A1A33"))
				end)
			end)
			Cine.hold(-6, wind - 0.05)
		end
		-- воткнул бисенто
		when(plant, function()
			if over() then
				return
			end
			local p = rig.bisCf and ground(V(rig.bisCf.Position.X, g.Y + 1, rig.bisCf.Position.Z)) or g
			Light.flare(p + V(0, 0.6, 0), 4 * s, ICE, 0.2)
			Swell.dust(p, LOW and 4 or 7, 0.8 * s, 11, 1.8 * s, color)
			Swell.rocks(p + V(0, 0.3, 0), color, mat, { n = LOW and 5 or 10, r = 0.9 * s, speed = 17, size = 0.8 * s, slab = 0.3 })
			Fx.heroSound(heroId, "pl", p)
			jolt(0.45, p)
		end)

		-------------------------------------------------------------------------
		-- ЗАМАХ каждого удара
		for k = 1, n do
			local from = k == 1 and plant + 0.1 or wind + T[k - 1] + REST
			local hit = wind + T[k]
			when(from, function()
				if not over() then
					Rift.veins(rig, SIDE, 0.05, hit - from) -- суставы модели появляются с первым кадром, поэтому не сразу
				end
			end)
			when(from + 0.1, function()
				if not over() then
					Fx.heroSound(heroId, "g3", g, 1.1 - 0.12 * k)
				end
			end)
			-- камни и куски отрываются от земли и висят, пока он держит ногу. Удар вбивает их и тут же раскидывает
			local m = LOW and 6 + 2 * k or 14 + 6 * k
			when(from, function()
				if over() then
					return
				end
				local me = ground(rig.frames.root * V(0, 1, 0))
				local bits, list = {}, {}
				for i = 1, m do
					local a, r = i * 2.4, (3.4 + (9 + 3 * k) * math.sqrt(i / m)) * one
					local d = round(a)
					local kind = i % 4 == 0 and "cube1" or i % 4 == 2 and "flag" .. i % 3 + 1 or "cobble" .. i % 3 + 1
					if d:Dot(lens) > 0.45 and i % 4 == 0 then
						kind = "cobble1" -- перед камерой только мелочь
					end
					local p = ground(me + d * r + V(0, 3, 0))
					local tint, stuff = kit.stuff(p)
					local h = hold(kind, kind == "cube1" and tint or Swell.shade(tint), stuff)
					list[i] = h
					local z = kind == "cube1" and rng:NextNumber(1.8, 2.5 + 0.5 * k) or kind:sub(1, 4) == "flag" and rng:NextNumber(1.6, 3) or rng:NextNumber(0.5, 1.5)
					bits[i] = { h = h, p = p, d = d, r = r, z = z * one, up = rng:NextNumber(1.5, 4 + 2.2 * k) * one, w = rng:NextUnitVector(), slab = kind:sub(1, 4) == "flag" }
				end
				local long = hit - from
				Forms.act(long + 0.62, list, function(t)
					if over() then
						return true
					end
					local u = t - long
					for i, e in bits do
						local late = (0.05 + e.r * 0.012) * math.min(1, long / 0.75)
						local f = ss(late, long - 0.12, t)
						local wake = math.max(0, u - 0.02 - e.r / SPEED) -- вал дошёл до камня
						local high = e.up * f * (1 - ss(-0.06, 0.02, u)) + math.max(0, 34 * wake - 66 * wake * wake)
						local z = e.z * ss(late - 0.1, late + 0.2, t) * (1 - ss(0.4, 0.6, u)) + 0.01
						local p = e.p + V(f > 0.5 and u < 0 and 0.06 * math.sin(t * 47 + i) or 0, high + z * 0.15, 0) + e.d * 30 * wake
						if (eye().Position - p).Magnitude < 7 then
							z = 0.01
						end
						local turn = f * 1.7 + 9 * wake
						Forms.put(e.h, CF(p) * ANG(e.w.X * turn, i + e.w.Y * turn, e.w.Z * turn), e.slab and V(z * 1.2, z * 0.4, z * 1.2) or V(z, z, z))
					end
				end)
			end)
			-- сила идёт из земли в ступню: нити поднимаются из щелей и втягиваются
			do
				local lines = {}
				for i = 1, LOW and 3 or 8 do
					lines[i] = Light.line("solid", { bright = 1.5, n = LOW and 5 or 10 })
				end
				local long = hit - from
				local D = math.min(0.5, long * 0.75)
				local low = g.Y
				Forms.act(long, lines, function(t)
					if over() then
						return true
					end
					local to = foot(k)
					low = rig.feetAt and math.min(low, rig.feetAt.Y) or low
					for i, h in lines do
						local q = (t - (i - 1) / #lines * math.max(0.05, long - D - 0.08)) / D
						if q <= 0 or q >= 1 then
							Light.off(h)
							continue
						end
						local d = round(i * 2.4 + k)
						local p = V(to.X, low + 0.2, to.Z) + d * (6 + 2.5 * (i % 3)) * one
						local top = p:Lerp(to, 0.4) - V(0, 1 * s, 0) + V(-d.Z, 0, d.X) * 2.5 * one
						local function on(e)
							e = math.clamp(e, 0, 1)
							return p:Lerp(top, e):Lerp(top:Lerp(to, e), e)
						end
						local e1, e0 = 1 - (1 - q) ^ 1.6, math.max(0, 1.35 * q - 0.35)
						Light.put(h, on(e0), on(e1), 0.03, 0.17 * s * math.sin(q * math.pi) + 0.02, WHITE, 0.7, 0.05, on(e0 + (e1 - e0) * 0.33), on(e0 + (e1 - e0) * 0.67))
					end
				end, from)
			end
			when(hit - 0.2, function()
				if over() then
					return
				end
				Fx.heroSound(heroId, "w2", g, 0.75)
				Light.flare(Swell.track(function()
					return alive(rig) and foot(k) or nil
				end), (2.6 + 0.8 * k) * s, ICE, 0.2)
				if focus then
					Cine.quake((0.12 + 0.06 * k) * SOFT, 0.22) -- воздух дрожит перед самым ударом
				end
			end)
		end

		-------------------------------------------------------------------------
		-- ЗЕМЛЯ
		local seen = 0 -- сколько ударов уже было
		local cols = Swell.run({
			at = g, rows = LOW and 4 or 6, life = wind + LIE + 1.5, rig = rig, tall = S.Cell * 3.6, calm = 1.2, deep = 44, quick = true, clear = true, pale = 0.35,
			seams = { n = LOW and 16 or 40, keep = LOW and 6 or 14, charge = function(e, t)
				local u = t - wind
				local on = 0
				for k = 1, n do
					if u < T[k] then
						-- свет стекается по щелям под занесённую ногу и горит всё ярче
						local f = charge(k, u)
						local far = (e.at - flat(at[k])).Magnitude
						on = math.max(on, f * (0.2 + 0.4 * f) * ss(26, 4, far + 18 * (1 - f)) * (0.8 + 0.2 * math.sin(t * 11 - far * 0.6)))
						break
					end
				end
				for k = 1, seen do
					local x = (e.at - flat(at[k])).Magnitude - SPEED * (u - T[k])
					on = math.max(on, (0.7 + 0.1 * k) * math.exp(-(x / 5) ^ 2)) -- кольцо света бежит чуть впереди вала
					on = math.max(on, 0.55 * math.exp(-(u - T[k]) * 2.4) * ss(17, 6, x + SPEED * (u - T[k]))) -- у ног трещины остывают
				end
				return on
			end },
			move = function(col, t)
				local u = t - wind
				local side = col.out:Dot(lens)
				local low = 1 - 0.76 * ss(0.15, 0.85, side) * ss(7, 18, col.far) -- со стороны камеры ниже
				local n2, n3 = col.n * 7.13 % 1, col.n * 3.71 % 1
				local y, tilt = 0, 0
				-- нога занесена: отдельные блоки выходят из земли целиком и дрожат
				for k = 1, n do
					if u < T[k] then
						local f = charge(k, u)
						local pick = ss(0.7, 0.75, (col.n + k * 0.31) % 1) * ss(9, 12, col.far) * (1 - ss(reach[k], reach[k] + 6, col.far))
						local down = 1 - ss(T[k] - 0.07, T[k], u)
						y += (pick * f * (1.6 + 1.1 * k) * (0.7 + 0.9 * n2) + 0.07 * f * math.sin(t * 43 + col.n * 90)) * down
						tilt += pick * f * (n3 - 0.5) * 0.4 * down
						break
					end
				end
				for k = 1, seen do
					local far = (V(col.x, 0, col.z) - flat(at[k])).Magnitude
					local tau = u - T[k]
					local fade = 1 - ss(reach[k] + 2, reach[k] + 13, far)
					-- вал: передний склон крутой
					local x = far - 2 - SPEED * tau
					if x < 16 and x > -34 then
						local w = x > 0 and 3.2 or 6.5
						local e = CREST[k] * math.exp(-(x / w) ^ 2) * fade * (0.8 + 0.45 * col.n)
						y += e
						tilt += math.clamp(e * -2 * x / (w * w) * -0.2, -0.45, 0.45) * ss(8, 17, far) -- рядом с героем столбы прямые: наклонный лёг бы поперёк него
					end
					-- вал прошёл: блоки подпрыгивают, каждый по-своему
					local hop = tau - far / SPEED - 0.1 - 0.1 * n2
					if hop > 0 then
						local v = (12 + 15 * n3) * FORCE[k] * fade
						local h = math.max(0, v * hop - 42 * hop * hop)
						y += h
						tilt += h * 0.05 * (n2 - 0.5)
					end
					-- и земля остаётся ломаной до следующего удара, а после последнего медленно садится
					if k == seen then
						local stay = ss(0.1, 0.35, tau - far / SPEED) * (k == n and 1 - ss(FALL + 0.7, LIE + 1.2, u) or 1 - ss(T[math.min(k + 1, n)] - 0.07, T[math.min(k + 1, n)], u)) * fade
						y += (n2 - 0.45) * 2.6 * FORCE[k] * stay
						tilt += (n3 - 0.5) * 0.5 * FORCE[k] * stay
					end
				end
				y *= low
				tilt *= low
				-- последний удар: по краю встаёт стена
				local edge = math.exp(-((col.far - rim) / 4.6) ^ 4)
				local up = u > WALL and Forms.over(math.min(1, (u - WALL) / 0.26)) or 0
				local wall = edge * 14 * up * (0.82 + 0.36 * col.n) * low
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
		-- весь удар над ним горит одна лампа: разгорается к удару, вспыхивает и гаснет
		Swell.lamp(wind + LIE, 62, LAMP, function(t)
			if over() then
				return nil
			end
			local u = t - wind
			local f, beat = 0, 0
			for k = 1, n do
				if u < T[k] then
					f = charge(k, u)
					break
				end
			end
			if seen > 0 then
				beat = math.exp(-(u - T[seen]) * 2.6) * (0.9 + 0.25 * seen)
			end
			local wall = ss(WALL, WALL + 0.2, u) * (1 - ss(FALL + 0.3, LIE, u))
			return ground(rig.frames.root * V(0, 1, 0)) + V(0, 12, 0) + lens * 6, (0.5 + 0.8 * f + beat + 0.9 * wall) * ss(plant, plant + 0.4, t) * (1 - ss(FALL + 0.3, LIE, u))
		end)

		-------------------------------------------------------------------------
		-- УДАРЫ
		local loop
		for k = 1, n do
			local f = FORCE[k]
			-- какие блоки взлетят: запоминаем до удара, пока они целы. Ударная волна срывает их с их настоящих мест
			local fly = {}
			when(wind + T[k] - 0.1, function()
				if over() then
					return
				end
				local m = LOW and ({ 5, 8, 11 })[k] or ({ 18, 26, 38 })[k]
				local me = rig.frames.root * V(0, 0, 0)
				for i = 1, m do
					local d = round(i * 2.4 + k)
					if d:Dot(lens) < 0.5 then
						local r = 4 + (math.min(reach[k], 20) - 4) * math.sqrt((i - 0.5) / m)
						local q = ground(V(me.X, g.Y + 3, me.Z) + d * r)
						local tone, kind = kit.stuff(q)
						table.insert(fly, { q = q, d = d, r = r, i = i, tone = tone, kind = kind })
					end
				end
			end)
			when(wind + T[k], function()
				if over() then
					return
				end
				local me = foot(k)
				local p = ground(V(me.X, me.Y + 1.5, me.Z))
				at[k] = p
				seen = k
				loop = loop or Fx.heroLoop(heroId, "l3", g)
				local tint, stuff = kit.stuff(p)
				local function here()
					return ground(p + V(0, 2, 0)) + V(0, 0.7, 0) -- земля под ногой сломалась: свет падает вместе с ней
				end
				Light.flare(here, (5 + 1.6 * k) * s, ICE, 0.22)
				kit.light(p + V(0, 9, 0) + lens * 5, LAMP, 44 + 6 * k, 1.5 + 0.5 * k, 0.4)
				Fx.addGlow(0.12 + 0.05 * k, p)
				Swell.rays(p + V(0, 0.3, 0), LOW and 3 + k or 5 + 3 * k, (4 + 2 * k) * one, (7 + 4 * k) * one, 0.36 * s)
				-- земля под ступнёй лопнула рваными лучами
				Rift.floor(p, (8.5 + 3.5 * k) * one, { rig = rig, n = 6 + 2 * k, life = k == n and 1.6 or 0.95, wide = 0.6 + 0.14 * k, hole = 0.16 })
				-- низкий вал пыли бежит за валом блоков
				Swell.dust(p, LOW and 4 + 2 * k or 8 + 4 * k, 3 * s, 26 + 8 * k, 3.4 + 0.9 * k, tint:Lerp(WHITE, 0.3))
				Swell.rocks(p + V(0, 0.5, 0), tint, stuff, { n = LOW and 5 + 2 * k or 9 + 5 * k, r = 3 * s, speed = 25 + 6 * k, size = (1.1 + 0.3 * k) * s, slab = 0.4, up = { 0.6, 1.7 }, life = 1.2 + 0.1 * k, open = true })
				-- целые блоки взлетают кольцом, вслед за валом
				for _, e in fly do
					when(e.r / SPEED, function()
						if over() then
							return
						end
						local size = rng:NextNumber(2.6, 4 + 0.6 * k)
						Forms.fling("cube1", e.q + V(0, -size * 0.3, 0), e.d * rng:NextNumber(5, 12 + 6 * k) + V(0, rng:NextNumber(28, 40 + 9 * k), 0), Vector3.one * size, e.tone:Lerp(WHITE, rng:NextNumber(0, 0.14)), { mat = e.kind, floor = e.q.Y, life = rng:NextNumber(1.2, 1.5 + 0.2 * k), spin = 6, g = 80, cf = CF(e.q) })
						if e.i % 3 == 0 then
							kit.puff(e.q + V(0, 1.5, 0), 2, { texture = kit.PUFF, color = e.tone:Lerp(WHITE, 0.4), color2 = e.tone, size = 3, size2 = 8 + k, tr = 0.35, life = 0.9, speed = 6, up = 8 })
						end
					end)
				end
				jolt(0.95 + 0.17 * k, p)
				Fx.heroSound(heroId, k == n and "h3" or "s3", p, 1.12 - 0.08 * k)
				when(S.RingGap, function()
					Fx.heroSound(heroId, "b3", p, 1.05 - 0.08 * k)
				end)
				if focus then
					-- стоп-кадр чуть позже касания: вал уже встал вокруг него
					when(0.1, function()
						Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.045 + 0.03 * k)
					end)
					Cine.punch(6 + 2.5 * k)
					Cine.roll((k == 2 and 1 or -1) * (0.8 + 0.3 * k))
					Cine.hold(k == n and 10 or 2 + 2.5 * k, k == n and 1.4 or T[k + 1] - T[k])
					Cine.quake((0.5 + 0.18 * k) * SOFT, 0.3 + 0.08 * k)
				end
				if k < n then
					return
				end
				-- ТРЕТИЙ: над ним разбивается воздух, встаёт стена
				local back = p - flatDir(eye().Position - p) * (2 + 2.5 * math.max(0, -eye().LookVector.Y - 0.35)) * s + V(0, 6 * s, 0)
				Rift.star(Rift.behind(back), 15 * one, { life = 0.85, snap = 0.34, panes = 13, push = V(0, 10, 0), floor = p.Y + 0.4 })
				Fx.fadeLoop(loop or {}, 1.2)
				when(WALL - fin + 0.12, function()
					-- по вставшей стене сверху вниз бегут трещины: сейчас она рухнет
					Rift.scars(cols, g, { n = 16, life = FALL - WALL + 0.2, hold = 0.75, late = function(col)
						return 0.2 * col.n
					end, pick = function(col, side)
						return math.abs(col.far - rim) < 4 and col.out:Dot(side) < 0.25 and 1.1 or nil
					end })
					Swell.dust(p, LOW and 6 or 12, rim * 0.8, 10, 4, tint)
				end)
			end)
		end
		-- стена легла: каждый столб бьёт в землю, глыбы и пыль
		when(wind + FALL + 0.56, function()
			if over() then
				return
			end
			jolt(0.8, g)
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
