-- MAELSTROM CROWN (Hodrek), торнадо. Главная картинка: он крутит бисенто над головой, как винт, а вокруг него до неба вьётся узкий голубой смерч: тонкая ножка у земли, кверху шире. По нему и вокруг него по спирали несутся вырванные из земли блоки.
-- Объём: две стены. Задняя (funnel из FxTwisterMesh) видна только изнутри и стоит за спиной героя. Передняя (husk) видна только снаружи и начинается выше взгляда камеры на героя (need), поэтому его не закрывает.
-- Каждый ярус крутится со своей скоростью, весь смерч изгибается, как живой. Светлые края складок: funneledge и huskedge.
-- Урон идёт ровно, раз в S.MaelGap секунд (beat). На каждом ударе всё видно сразу: из земли вылетает новая пачка блоков, от тех, что уже летят, откалываются куски, торнадо становится шире и выше.
-- По земле ветер тянет к нему всё издалека: длинные струи, камни, пыль, а настоящие блоки вокруг ходят воронкой.
-- Последний удар: вихрь сжимается в жгут, герой рубит вниз, стена разлетается, всё, что летало, разбрасывает, по земле наружу уходит волна, дно трескается.
-- Место любой вещи в вихре считает одна функция spot(высота 0..1, угол). Угол бисенто даёт S.maelSpin, позу и клинок ведут Dances и Titan по нему же.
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
	local WHITE, PALE, BLUE = hex("FFFFFF"), hex("B9D8FF"), hex("3A86FF") -- синее, чем кажется: неон светлеет и уходит в бирюзу
	local WIND, SKY = hex("1E5FD6"), hex("86B8F8") -- густой синий: голубой, как у Skybreaker, владелец попросил сделать темнее (2026-12-24)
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
		local pow, pinch, pulse, big = 0, 0, 0, 0 -- вырос, сжался в жгут, удар прямо сейчас, растёт от удара к удару
		local front = 0 -- с какой высоты (0..1) начинается передняя сторона
		local steep, lift = 0, 0 -- камера смотрит сверху; герой уже в яме, а края целы: вихрь выше на столько
		local lens = flatDir(eye().Position - g)
		local room = {} -- сколько места до стены в восемь сторон
		-- h: 0 у земли, 1 наверху. a: угол. out: во сколько раз дальше от середины. Второе число: насколько это место между героем и камерой
		local function wideAt(h)
			return (4.3 + 7.8 * h ^ 1.5) * one * (0.4 + 0.6 * pow) * (1 + 0.16 * big) * (1 - 0.6 * pinch * (1 - 0.7 * steep) * ss(0, 0.5, h)) * (1 + 0.06 * pulse) * (1 - 0.18 * steep)
		end
		local function tallNow()
			return 29 * one * (0.2 + 0.8 * pow) * (1 + 0.16 * big + 0.25 * pinch) * (1 - 0.45 * steep)
		end
		local function swayAt(h) -- качается, чем выше, тем сильнее
			local w = 3.4 * h ^ 1.2 * (1 - pinch) * (1 - 0.6 * steep) * one
			return V(math.sin(u * 2.1 - h * 4) * w, 0, math.cos(u * 1.6 - h * 3.4) * w * 0.8)
		end
		local function bendAt(h) -- наклон яруса вдоль изгиба
			local d = (swayAt(h + 0.06) - swayAt(h - 0.06)) / (0.12 * tallNow())
			return ANG(d.Z, 0, -d.X)
		end
		-- выше какой высоты вещь на расстоянии r перед героем уже не закрывает его от камеры
		local function need(r)
			local e = eye().Position - g
			local far = math.max(3, math.sqrt(e.X * e.X + e.Z * e.Z))
			return 6.2 * s + math.max(0, e.Y - 6.2 * s) * r / far
		end
		local function spot(h, a, out)
			local d = round(a)
			local face = d:Dot(lens)
			local near = ss(0.02, 0.8, face)
			local tall, up = tallNow(), ss(0, 0.25, h)
			-- перед героем вещь идёт либо у самых ног, либо выше взгляда на него, а за спиной где угодно
			local hi = ss(-1, 1.5, tall * h + lift * up - need(wideAt(h) * math.max(0, face))) * (1 - steep)
			local blind = near * hi * (1 - hi) * 4 -- переходит из одного в другое: тут прячем
			near *= 1 - hi
			local r = wideAt(h * (1 - 0.8 * near)) * (out or 1) * (1 + 0.4 * hi * ss(-0.35, 0.3, face)) -- спереди летит снаружи стены, сзади внутри
			local y = tall * h
			y = y * (1 - 0.86 * near) + lift * (1 - near) * up
			if y < lift + 2 then
				r = math.min(r, room[math.floor(a / TAU * 8 + 0.5) % 8] or r) -- в шахте стены рядом
			end
			return g + d * r + swayAt(h) + V(0, 0.5 + y, 0), math.max(near, blind)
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
		local list, tiers, skin, threads, streams, puffs = {}, {}, {}, {}, {}, {}
		local function put(h)
			table.insert(list, h)
			return h
		end
		local wall = Forms.solid("funnel1")
		do
			local many = LOW and 4 or 6
			for i = 1, many do
				local kind = (i - 1) % 3 + 1
				local h = (i - 0.5) / many
				local e = { h = h, long = 1.75 / many, a = i * 2.1, pace = 1.3 - 0.55 * h }
				-- у самой земли к голубому примешана пыль
				e.body = put(hold("funnel" .. kind, color:Lerp(WIND, 0.6 + 0.4 * ss(0, 0.4, h)):Lerp(SKY, 0.2 + 0.4 * h), SMOOTH, wall and 0 or 0.6))
				e.edge = put(hold("funneledge" .. kind, i % 2 == 0 and WHITE or PALE, NEON))
				tiers[i] = e
			end
			-- передняя сторона. Где она начинается, решает камера: h считаем каждый кадр
			for i = 1, wall and (LOW and 3 or 4) or 0 do
				local kind = (i + 1) % 3 + 1
				skin[i] = {
					i = i, a = i * 1.7, pace = 1.25 - 0.1 * i,
					body = put(hold("husk" .. kind, WIND:Lerp(SKY, 0.3 + 0.1 * i), SMOOTH)), edge = put(hold("huskedge" .. kind, i % 2 == 0 and PALE or WHITE, NEON)),
				}
			end
			for i = 1, LOW and 7 or 18 do
				threads[i] = { h = put(Light.line("solid", { bright = 1.5, n = LOW and 6 or 12 })), a = i * 2.4, y = i * 0.618 % 1, pace = 1.25 + 0.2 * (i % 3), long = 0.8 + 0.3 * (i % 4), w = 0.12 + 0.07 * (i % 3) }
			end
			-- рваная пыль у ножки: бежит по кругу за ветром
			for i = 1, LOW and 5 or 9 do
				puffs[i] = { h = put(hold("wisp" .. i % 4 + 1, Swell.shade(color):Lerp(WHITE, 0.3 + 0.12 * (i % 3)), SMOOTH, 0.12)), a = i * TAU / (LOW and 5 or 9), n = i * 0.618 % 1, w = rng:NextNumber(0, TAU) }
			end
			-- струи по земле: ветер издалека тянет к торнадо
			for i = 1, LOW and 5 or 14 do
				streams[i] = { h = put(Light.line("solid", { bright = 1.3, n = LOW and 6 or 12 })), a = i * 2.4, q = i * 0.618 % 1, w = 0.1 + 0.08 * (i % 3) }
			end
		end
		-- след клинка: круг, который он чертит над головой
		local tail, butt = {}, put(Light.line("solid", { bright = 1.4, n = LOW and 6 or 12 }))
		for i = 1, LOW and 2 or 4 do
			tail[i] = put(Light.line("solid", { bright = 1.8, z = 0.1, n = LOW and 8 or 14 }))
		end
		local disc = put(Light.hoop("glow", { bright = 1.1 }))

		-- БЛОКИ: каждый удар вырывает из земли новые
		local MANY = LOW and 24 or 62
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
				local a = turn + i / k * TAU + rng:NextNumber(-0.4, 0.4)
				local d = round(a)
				local from = ground(g + d * rng:NextNumber(0.72, 1.08) * R + V(0, 5, 0))
				local tint, stuff = kit.stuff(from)
				local z = i % 5 == 0 and rng:NextNumber(5, 6) or rng:NextNumber(2.4, 4.4) -- каждый пятый: целый блок земли
				table.insert(blocks, {
					q = hold("cube1", tint:Lerp(WHITE, rng:NextNumber(0.02, 0.22)), stuff), color = tint, mat = stuff, from = from, p = from, a = a, born = u, size = z, full = z, wear = 1,
					life = rng:NextNumber(1.7, 2.4), top = rng:NextNumber(0.62, 1), pace = rng:NextNumber(0.85, 1.1), out = rng:NextNumber(0.7, 0.98), w = rng:NextUnitVector() * rng:NextNumber(3, 6), r = ANG(0, rng:NextNumber(0, TAU), 0),
				})
				if i % 2 == 1 then
					Swell.dust(from, 1, 0.5, 5, 2, tint)
				end
			end
		end

		-------------------------------------------------------------------------
		-- КАЖДЫЙ КАДР
		local loop, beat, look, gone = nil, 0, 0, false
		local gale, puff1 = nil, 1 -- живые ленты ветра (Wind)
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
			big += (beat / n - big) * math.min(1, dt * 5)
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
			local puff = 1 + 2.3 * out3(bye)

			-- СТЕНА ВЕТРА
			local cramped = 1 -- в узкой шахте нижние ярусы не шире неё
			if lift > 2 then
				local sum = 0
				for i = 0, 7 do
					sum += room[i] or 24
				end
				cramped = sum / 8
			end
			for i, e in tiers do
				local grow = ss(e.h * 0.7 - 0.35, e.h * 0.7 + 0.15, u) -- встаёт снизу вверх
				local r = wideAt(e.h) * puff * (0.55 + 0.45 * grow)
				local tall = tallNow()
				local y = tall * e.h * (0.4 + 0.6 * grow) * (1 - 0.35 * math.min(1, bye)) + lift * ss(0, 0.25, e.h)
				if cramped > 1 and y < lift + 2 then
					r = math.min(r, cramped)
				end
				if steep > 0.05 then -- смотрят сверху: край не заходит на линию от камеры к герою
					local far = cam - g
					local top = math.min(y + tall * e.long * 0.12, far.Y)
					local away = math.sqrt(far.X * far.X + far.Z * far.Z) * math.max(0, top - 3 * s) / math.max(1, far.Y - 3 * s)
					r += (math.max(r, away + 3.6 * s) - r) * steep * math.min(1, grow * 2)
				end
				local size = grow > 0.02 and V(r, tall * e.long * (0.3 + 0.7 * grow) * (1 + 0.08 * pulse), r) or V(0.05, 0.05, 0.05)
				local cf = CF(g + swayAt(e.h) + V(0, 0.2 + y, 0)) * bendAt(e.h) * ANG(0, e.a + turn * e.pace, 0)
				Forms.put(e.body, cf, size)
				Forms.put(e.edge, cf, size)
				local gone2 = ss(0.15 + 0.1 * (i % 2), 0.95, bye)
				local shine = math.max(gone2, 0.25 - 0.25 * pulse + 0.45 * e.h)
				if wall then
					Forms.fade(e.body, gone2)
					Forms.fade(e.edge, math.clamp(shine, 0, 1))
				else
					-- без сеток стена из досок и брусков: те, что перед героем, прозрачны
					for q, h in { e.body, e.edge } do
						for _, part in h.parts do
							local front = ss(-0.2, 0.25, flatDir(part.CFrame.Position - g):Dot(lens))
							part.Transparency = math.clamp(math.max(q == 1 and math.max(gone2, 0.5) or shine, front), 0, 1)
						end
					end
				end
			end
			-- ПЕРЕДНЯЯ СТОРОНА: ярусы делят высоту от взгляда на героя до верха
			do
				local tall = tallNow()
				local low = (need(wideAt(0.3) * puff) - lift) / tall
				low = math.max(0.12, (need(wideAt(math.clamp(low, 0, 1)) * puff) - lift) / tall)
				front += (low - front) * (front == 0 and 1 or math.min(1, dt * 8))
				local step = (1.04 - front) / #skin
				local on = ss(0.1, 0.24, 1.04 - front) * (1 - ss(0.15, 0.6, steep))
				for _, e in skin do
					local h = front + step * (e.i - 0.5)
					local grow = ss(h * 0.7 - 0.35, h * 0.7 + 0.15, u)
					local seen = on * grow * (1 - ss(0, 0.32, bye))
					if seen < 0.03 then
						Forms.put(e.body, CF(g), V(0.05, 0.05, 0.05))
						Forms.put(e.edge, CF(g), V(0.05, 0.05, 0.05))
						continue
					end
					local r = wideAt(h) * puff * (0.55 + 0.45 * grow) * 1.05
					local size = V(r, tall * step * 1.6 * (1 + 0.08 * pulse), r)
					local cf = CF(g + swayAt(h) + V(0, 0.2 + tall * h + lift + 0.3 * size.Y * (e.i == 1 and 1 or 0.4), 0)) * bendAt(h) * ANG(0, e.a + turn * e.pace, 0)
					Forms.put(e.body, cf, size)
					Forms.put(e.edge, cf, size)
					Forms.fade(e.body, 1 - seen)
					Forms.fade(e.edge, math.clamp(1 - seen * (0.6 + 0.4 * pulse), 0, 1))
				end
			end
			-- ЖИВЫЕ ЛЕНТЫ поверх стены: бегут вверх каждая со своей скоростью, снизу ветер стягивается к ножке. Перед героем их нет
			if gale == nil then
				gale = Fx.Wind.twister({ bare = true, dir = -1, band = SKY:Lerp(WHITE, 0.45), wide = function(h)
					return wideAt(h) * puff1 * 1.05
				end, axis = function(h)
					return swayAt(h) + V(0, lift * ss(0, 0.25, h), 0)
				end, clear = function(x, z, h)
					return 1 - ss(-0.1, 0.4, x * lens.X + z * lens.Z) * (1 - ss(front - 0.1, front + 0.04, h))
				end }) or false
				if gale then
					table.insert(list, gale)
				end
			end
			if gale then
				puff1 = puff
				gale.step(dt, g + V(0, 0.2, 0), tallNow(), 1, math.clamp(bye * 1.8, 0, 1))
			end
			-- ПЫЛЬ У НОЖКИ: пряди летят по кругу, раздуваются от каждого удара. Перед героем они ему по щиколотку
			for _, e in puffs do
				local d = round(e.a + turn * (0.5 + 0.12 * e.n))
				local face = ss(0.05, 0.75, d:Dot(lens))
				local z = (2.6 + 2.2 * e.n + 1.1 * pulse + 0.5 * math.sin(u * 5 + e.w)) * one * pow * (1 - 0.72 * face) * (1 - ss(0, 0.5, bye)) + 0.01
				local r = math.min(wideAt(0) + (1.6 + 1.6 * e.n) * one + 9 * out3(bye), room[math.floor((e.a + turn * (0.5 + 0.12 * e.n)) / TAU * 8 + 0.5) % 8] or 99)
				-- прядь летит вдоль круга, широкой стороной наружу, хвост чуть приподнят
				local go = (V(-math.cos(e.a + turn * (0.5 + 0.12 * e.n)), 0.16, math.sin(e.a + turn * (0.5 + 0.12 * e.n)))).Unit
				Forms.put(e.h, CFrame.fromMatrix(g + d * r + V(0, 0.42 * z, 0), go:Cross(d).Unit, go), V(z * 1.2, z * 2.6, z * 1.2))
			end
			-- СТРУИ ПО ЗЕМЛЕ: закручиваются к основанию и гаснут у него
			for _, e in streams do
				e.q += dt * (0.75 + 0.5 * pow)
				if e.q > 1 then
					e.q -= 1
					e.a = rng:NextNumber(0, TAU)
				end
				local function at(q)
					q = math.clamp(q, 0, 1)
					local r = wideAt(0) + 26 * (1 - q) ^ 1.4
					local p = g + round(e.a + 2.4 * q ^ 1.3) * r
					return p + V(0, lift + 0.6 + 2.2 * q * q, 0)
				end
				local on = pow * math.sin(math.clamp(e.q, 0, 1) * PI) * (1 - math.min(1, bye * 3)) * (1 - 0.6 * pinch)
				local head = at(e.q)
				if on < 0.05 or (cam - head).Magnitude < 9 or (cam - at(e.q - 0.24)).Magnitude < 9 then
					Light.off(e.h)
				else
					arc(e.h, head, at(e.q - 0.08), at(e.q - 0.16), at(e.q - 0.24), e.w * 3.2 * on, 0.02, WHITE, 0.15, 1)
				end
			end
			for _, e in threads do
				local y = (e.y + u * 0.2) % 1 -- ползут вверх
				local a = e.a + turn * e.pace
				local function at(q)
					return (spot(math.clamp(y - 0.05 * q, 0, 1), a - e.long * q, 0.9 * puff))
				end
				local _, near = spot(y, a)
				local _, near2 = spot(y, a - e.long)
				local on = pow * (1 - ss(0, 0.2, math.max(near, near2))) * ss(0, 0.12, y) * (1 - ss(0.88, 1, y)) * (1 - math.min(1, bye))
				local head = at(0)
				if on < 0.03 or (cam - head).Magnitude < 9 then
					Light.off(e.h)
				else
					arc(e.h, head, at(1 / 3), at(2 / 3), at(1), e.w * 1.9 * one * on, 0.02, WHITE:Lerp(BLUE, 0.35 * y), 0.05 + 0.55 * near, 0.95)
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
				local thin = math.clamp((cam - hub).Magnitude / 24, 0.3, 1) -- в яме камера близко: след тоньше, иначе он закроет героя
				for i, h in tail do
					local e = (i - 1) * long
					local f0, f1 = 1 - (i - 1) / #tail, 1 - i / #tail
					arc(h, at(e, 5.2), at(e + long / 3, 5.2), at(e + long * 2 / 3, 5.2), at(e + long, 5.2), (i == 1 and 0.12 or 0.75 * f0) * s * live * thin, 0.75 * s * f1 * live * thin + 0.02, WHITE:Lerp(BLUE, 0.7 * (1 - f0)), 0.08 + 0.7 * (1 - f0), 0.08 + 0.7 * (1 - f1))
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
				-- между камерой и героем блок сжимается: герой виден всегда
				local way = g + V(0, 3 * s, 0) - cam
				local along = (p - cam):Dot(way) / way:Dot(way)
				local clear = along > 0 and along < 1 and ss(0.6 * b.full + 1.2 * s, 0.6 * b.full + 3.4 * s, (p - cam - way * along).Magnitude) or 1
				local z = b.size * (1 - 0.35 * near) * clear * ss(9, 17, (cam - p).Magnitude) + 0.01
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
			return g + V(0, 11 * one, 0) + lens * 3 * s, (1.7 * pow + 0.8 * pulse + 1.2 * pinch) * ss(0, 0.2, t)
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
				rip(LOW and 5 or 13)
				Swell.dust(g + V(0, 0.5, 0), LOW and 2 or 5, 0.9 * R, 13, 3.4, color:Lerp(WHITE, 0.3))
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
			Swell.run({ at = g, rows = LOW and 3 or 5, from = 5, life = fin.t + 0.08, rig = rig, calm = 1.8, clear = true, pale = 0.4, seams = { tint = BLUE, n = LOW and 6 or 24, keep = 0, charge = function(e)
				return 0.75 * arms(flatDir(e.at - V(g.X, 0, g.Z)), e.far) ^ 3 * pow * math.exp(-((e.far - R) / 7) ^ 2)
			end }, move = function(col)
				local side = 1 - 0.75 * ss(0.1, 0.8, col.out:Dot(lens))
				local wave = arms(col.out, col.far) ^ 2 * math.exp(-((col.far - R - 3) / 8) ^ 2)
				local beatUp = pulse * math.exp(-((col.far - R) / 5) ^ 2)
				local y = ((1.4 + 5.6 * col.n) * wave + 1.6 * beatUp * col.n) * pow * side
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
			-- торнадо рухнул: воздух рвёт во все стороны, по земле уходит кольцо ветра, за ним второй толчок
			Rift.rays(at + V(0, 5 * s, 0) + lens * 2 * s, wide * 2, LOW and 9 or 24)
			Light.ripple(Rift.behind(at + V(0, 6 * s, 0)), 3 * s, wide * 2.2, 0.5 * s, WHITE, 0.4)
			Light.ripple(CF(at + V(0, 0.5, 0)), 3 * s, wide * 2.6, 0.45 * s, WHITE, 0.55)
			do
				local ring = { hold("surf", WIND, SMOOTH), hold("surfedge", SKY, SMOOTH), hold("surffoam", PALE, SMOOTH) }
				local a = rng:NextNumber(0, TAU)
				Forms.act(0.6, ring, function(tt, k)
					local r = (3 + (wide * 1.9 - 3) * out3(k)) / 0.86
					local tall = 6 * s ^ 0.5 / 0.33 * math.min(1, tt / 0.08) * (1 - k ^ 1.5) + 0.05
					for _, h in ring do
						Forms.put(h, CF(at + V(0, lift * ss(3, 9, r), 0)) * ANG(0, a + 1.4 * k, 0), V(r, tall, r)) -- из ямы поднимается на её край
					end
				end)
			end
			when(0.17, function()
				if alive(rig) then
					Swell.dust(at, LOW and 5 or 12, wide * 1.1, 26, 4.6, color:Lerp(WHITE, 0.3))
					jolt(0.8, at)
					if focus then
						Cine.punch(6)
					end
				end
			end)
			local tip = rig:bisTip(1)
			local hit = ground((tip and tip.Position or at + c.dir * 6) + V(0, 2, 0))
			Light.flare(hit + V(0, 0.8, 0), 13 * s, BLUE, 0.26)
			kit.light(at + V(0, 5, 0), LAMP, 56, 5.4, 0.4)
			when(0.12, function()
				kit.light(at + V(0, 9, 0), LAMP, 44, 2.4, 1.1)
			end)
			if focus then
				Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.12)
				Cine.punch(16)
				Cine.roll(1.8)
				Cine.hold(9, 0.8)
				Cine.quake(0.9 * SOFT, 0.7)
			end
			jolt(1.5, at)
			Fx.heroSound(heroId, "h2", at)
			when(0.2, function()
				Fx.heroSound(heroId, "r2", at)
			end)
			-- торнадо больше нет. От ямы наружу уходят две волны по самой земле, дно остаётся ломаным и садится на место.
			-- Каменных зубцов и глыб, которые появлялись и пропадали, нет: владелец просил убрать (2026-12-24)
			Swell.run({ at = at, rows = LOW and 4 or 7, life = 2.2, rig = rig, tall = S.Cell * 3, calm = 1.25, clear = true, pale = 0.4, rim = 0.4, move = function(col, tt)
				local x = col.far - 6 - 46 * tt
				local x2 = x + 10 -- вторая идёт следом, пониже
				local bump = (math.exp(-(x / 4.5) ^ 2) * 8.5 + math.exp(-(x2 / 4) ^ 2) * 4.5) * (1 - col.far / 56)
				local late = tt - (col.far - 6) / 46
				local sit = 1 - ss(0.9 + 0.5 * col.n, 1.6 + 0.4 * col.n, tt)
				local bowl = 1 - ss(6, wide + 3, col.far)
				local rough = bowl * (late > 0 and Forms.over(math.min(1, late / 0.24)) or 0) * sit
				return bump + (1.7 * col.n - 0.9) * rough, 0.02 * bump * (x > 0 and 1 or -1) + (col.n - 0.5) * 0.4 * rough
			end })
			-- земля лопнула от середины ямы наружу, а воздух за спиной героя раскололся, как стекло
			Rift.floor(at, wide * 1.5, { n = LOW and 10 or 14, life = 1.8, wide = 0.75, hole = 0.3, tint = BLUE })
			do
				local back = at - lens * 5 * s + V(0, 8.5 * s + lift * (1 - steep), 0) -- из ямы трещина поднимается на её край. Смотрят сверху: остаётся ниже, иначе уйдёт за экран
				Rift.star(Rift.behind(back), wide * 2, { tint = BLUE, life = 1.1, snap = 0.34, panes = 18, push = lens * 20, floor = at.Y + 0.4 })
			end
			Swell.rocks(at + V(0, 0.6, 0), tint, stuff, { n = LOW and 7 or 16, r = wide * 0.55, speed = 50, size = 1.35 * s, slab = 0.4, up = { 0.5, 1.6 }, life = 1.3, open = true })
			Swell.dust(at, LOW and 7 or 16, wide * 0.7, 20, 4.4, tint)
			Swell.dust(at, LOW and 4 or 9, wide * 1.25, 12, 3.6, tint)
		end)
	end
	function Twister.burst() end

	return Twister
end
