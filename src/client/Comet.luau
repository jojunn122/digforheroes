-- COMET FANG (E у Tazo), падающая звезда. Ступени: присел, ночь, над полем зажглись звёзды; взлетел, за ним столб света; в небе раскинул руки, за спиной вспыхнула звезда,
-- и с неба в него ударили три луча: из них встали три клинка с дом. Клинки сошлись остриём вниз, тишина, и он падает вместе с ними кометой в точку прицела.
-- Удар: клинки разлетаются и встают вокруг воронки. Земля терпит миг, потом взрывается: столб света, плиты, разломы звездой, вокруг сыплются малые звёзды.
-- Вниз: он пролетает сквозь породу, а клинки остаются торчать вокруг ямы. Без катсцены: камера только отъезжает (Cine.pull).
-- Формы из FxCometMesh, время ударов в SkillShapes (S.Comet*), поза в Dances (comet). Высоту прыжка считает high: выше кадра и потолка он не взлетает.
return function(Fx, part, tween, Blade, T)
	local kit, Forms, Cine, Light = Blade.kit, Fx.Forms, Fx.Cine, Fx.Light
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local UP, PI, TAU, ss, over = Vector3.yAxis, math.pi, math.pi * 2, Forms.ss, Forms.over
	local LOW, HIDE, when, hold, flat, Havoc = T.LOW, T.HIDE, T.when, T.hold, T.flat, T.Havoc
	-- золото звезды и синий хвост. Неон светлеет сам, поэтому цвета густые
	local WHITE, INK, GOLD, PALE, BLUE, DEEP, RED = hex("FFFFFF"), hex("080B1E"), hex("FFA814"), hex("FFE49A"), hex("2B62FF"), hex("16246B"), hex("FF2B48")
	local FAR, NEAR, TILT = 24, 13, 19 -- на сколько отъезжает камера (вперёд и вниз) и на сколько градусов поднимает взгляд, пока он в небе
	local EDGE = { GOLD, RED, BLUE } -- кромки трёх клинков: белый меч, чёрный и тот, что в зубах

	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 20, 20)
	end
	-- плоскость формы (её Z) лицом к камере
	local function faceCam(p, turn)
		local e = eye()
		return CFrame.lookAt(p, (e - p).Magnitude > 0.1 and e or p + UP) * ANG(0, 0, turn or 0)
	end

	-- на сколько стадов взлетать: герой в верхней точке ещё в кадре и не в потолке
	local function high(c, shapes)
		local p = c.stand.Position
		local top = math.min(shapes[1].steep and 20 or 31, kit.room(p + UP * 3, 36) - 3)
		if T.mine(c) then
			local cf = Cine.view(shapes[1].steep and NEAR or FAR, shapes[1].steep and 0 or TILT * 0.8)
			local see = math.tan(math.rad(workspace.CurrentCamera.FieldOfView / 2)) * (shapes[1].steep and 0.32 or 0.46)
			while top > 6 do
				local q = cf:PointToObjectSpace(p + UP * (top + 3))
				if q.Z < -11 and q.Y / -q.Z < see then
					break
				end
				top -= 1
			end
		end
		return math.max(4, top)
	end

	---------------------------------------------------------------------------
	-- НЕБЕСНЫЙ КЛИНОК: top: где навершие, d: куда смотрит остриё. Плашмя к камере
	local function sword(i)
		return { hold(Forms.take("skyblade1", ({ hex("8FA8E8"), hex("2A1230"), hex("B9D2FF") })[i], NEON, 0)), hold(Forms.take("skyedge1", EDGE[i], NEON, 0)), hold(Forms.take("skyhilt1", i == 2 and hex("9A1428") or i == 1 and hex("F1E3B8") or DEEP, SMOOTH, 0)) }
	end
	local function aim(top, d)
		local z = -d
		local x = eye() - top
		x -= z * x:Dot(z)
		x = x.Magnitude > 0.1 and x.Unit or z:Cross(UP).Unit
		return CFrame.fromMatrix(top, x, z:Cross(x), z)
	end
	local function place(list, cf, L, k)
		local s = V(L * 1.25 * k + 0.01, L * 0.86 * k + 0.01, L * k + 0.01)
		for _, h in ipairs(list) do
			Forms.put(h, cf, s)
		end
	end

	-- ЗВЁЗДЫ: россыпь по небу перед камерой, мерцают. До till горят, потом срываются вниз чертой
	local function stars(till, live)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local o, look = cam.CFrame.Position, flat(cam.CFrame.LookVector)
		local side = look:Cross(UP)
		for i = 1, LOW and 9 or 40 do
			local h = Light.board("star", { bright = 1.6 })
			local yaw, lift = rng:NextNumber(-1, 1), rng:NextNumber(0.12, 0.85)
			local p = o + (look + side * yaw * 1.1 + UP * lift).Unit * 130
			local size, n, late = rng:NextNumber(3, 8) * (i % 6 == 0 and 2 or 1), rng:NextNumber(0, 9), i * 0.012
			Forms.act(till + 0.5, { h }, function(t)
				if not live() and t < till then
					return true
				end
				local on = over(ss(late, late + 0.18, t)) * (1 - ss(till, till + 0.5, t))
				Light.show(h, p, size * on * (0.8 + 0.25 * math.sin(t * 13 + n)), i % 4 == 0 and PALE or i % 3 == 0 and hex("9DB9FF") or WHITE, 0.05, n * 0.1)
			end)
		end
	end
	-- черта света летит из a в b за fly секунд
	local function streak(a, b, fly, w, color, wait)
		local h, g = Light.line("solid", { bright = 1.7 }), not LOW and Light.line("glow", { bright = 1.3 }) or nil
		Forms.act(fly + 0.16, { h, g }, function(t)
			local head, tail = math.min(1, t / fly), ss(fly * 0.55, fly + 0.16, t)
			local p, q = a:Lerp(b, tail), a:Lerp(b, head)
			Light.put(h, p, q, 0.02, w, WHITE, 0.8, 0)
			if g then
				Light.put(g, p, q, w * 1.5, w * 5, color, 0.85, 0.25)
			end
		end, wait)
	end

	---------------------------------------------------------------------------
	local function wind(c, shapes)
		local rig, w, first = c.rig, c.windT, shapes[1]
		local steep, feet = first.steep, c.stand.Position
		local up, hit = w + S.CometUp, w + S.CometHit
		local fall = hit - S.CometFall
		local big = math.clamp(c.high / 26, 0.42, 1.1) * math.min(rig.scale, 1.3)
		local dir = flat(c.d)
		local function live()
			return not rig.dead and rig.dancing == c.dance
		end
		if c.focus then
			Cine.night(steep and 0.86 or 0.88, hit + 0.95, hex("050A30"), 1.2)
			if not steep then
				stars(hit + 0.3, live)
			end
		end
		-- камера провожает его взглядом: в небо, потом вслед за падением вниз
		T.away(c, steep and NEAR or FAR, hit + 0.95, steep and 0 or 4)
		if T.mine(c) and not steep then
			when(w * 0.85, function()
				if live() then
					Cine.pull(FAR, hit + 0.95 - w * 0.85, TILT)
				end
			end)
			when(fall - 0.02, function()
				if live() then
					Cine.pull(FAR, S.CometFall + 0.97, 6)
				end
			end)
		end
		-- живой свет едет с ним: ночью его видно
		if Fx.Swell then
			Fx.Swell.lamp(hit + 0.95, 26, PALE, function(t)
				local p = not rig.dead and T.heart(rig)
				if not p then
					return nil
				end
				return p + (eye() - p).Unit * 5 + UP * 3, 2.4 * ss(0, w * 0.5, t) * (1 - ss(hit + 0.5, hit + 0.9, t))
			end)
		end

		-- КОПИТ: кольца сходятся под ногами, свет стягивается в клинки
		for i = 0, 1 do
			when(w * (0.14 + 0.36 * i), function()
				local g = live() and kit.ground(feet, 12)
				if g then
					Light.ripple(CF(g + UP * 0.4), 13 - 3 * i, 1, 0.7, i == 0 and BLUE or GOLD, w * 0.42, { bright = 1.5 })
				end
			end)
		end
		for i = 1, LOW and 6 or 16 do
			local h, late = Light.line("solid", { bright = 1.4 }), w * 0.1 + i * (LOW and 0.05 or 0.018)
			local o = (round(i * 2.4) + UP * rng:NextNumber(0.4, 1.6)).Unit
			local far = rng:NextNumber(9, 20)
			Forms.act(0.2, { h }, function(_, k)
				local p = live() and T.heart(rig)
				if not p then
					return true
				end
				local q = 1 - k * k
				Light.put(h, p + o * far * q, p + o * far * math.max(0, q - 0.35), 0.02, 0.26, i % 3 == 0 and WHITE or GOLD, 0.7, 0.1)
			end, late)
		end

		-- СОРВАЛСЯ В НЕБО: земля лопнула, за ним столб света, вокруг столба остаются кольца
		when(w, function()
			local g = live() and (kit.ground(feet, 12) or feet)
			if not g then
				return
			end
			Light.flare(g + UP * 2, 15 * big, PALE, 0.22, { long = 1.5 })
			Light.ripple(CF(g + UP * 0.5), 1, 19 * big, 1.5, WHITE, 0.4, { bright = 1.7 })
			kit.light(g + UP * 4, GOLD, 44, 5, 0.4)
			Forms.cracks(g, 7, 8 * big, 1.2, INK, GOLD)
			if not steep then
				Havoc.ring(g, 4.6 * big, 8, { tall = 2.8 * big, life = 1, lean = 0.8 })
				Havoc.dust(g, 2, 15 * big, 6, { size = 3 * big, life = 0.65, tint = PALE })
			end
			Fx.addShake(0.4, g)
			Fx.heroSound(c.heroId, "s2", g)
			if c.focus then
				Cine.punch(-5)
			end
			local core, glow = Light.line("solid", { bright = 1.6 }), Light.line("glow", { bright = 1.4 })
			Forms.act(hit - w + 0.05, { core, glow }, function(t)
				local p = T.heart(rig)
				if not p or not live() then
					return true
				end
				local thin = 1 - ss(S.CometUp * 0.7, S.CometUp + 0.3, t)
				local q = V(g.X, math.min(p.Y, g.Y + c.high), g.Z)
				Light.put(core, g, q, 0.5 * big * thin, 1.5 * big * thin, WHITE, 0.5, 0)
				Light.put(glow, g, q, 9 * big * thin, 6 * big * thin, GOLD, 0.7, 0.25)
			end)
		end)
		for i = 1, LOW and 2 or 4 do
			when(w + S.CometUp * 0.16 * i, function()
				local p = live() and T.heart(rig)
				if p then
					local h = hold(Forms.take(i % 2 == 0 and "gyre2" or "gyre1", i % 2 == 0 and WHITE or i == 1 and GOLD or BLUE, NEON, 0))
					local turn, r1 = rng:NextNumber(0, TAU), (9 - i) * big
					Forms.act(0.42, { h }, function(t, k)
						local r = r1 * (0.3 + 0.7 * (1 - (1 - k) ^ 3))
						Forms.put(h, CF(p - UP * 1.5) * ANG(0.1, turn + t * 13, 0), V(r, r * 1.6 * (1 - ss(0.3, 1, k)) + 0.03, r))
					end)
				end
			end)
		end

		-- ЗВЕЗДА за спиной: он тёмный на её фоне, руки и ноги врозь. Перед падением сжимается в точку
		local open, shut = up - 0.07, fall - 0.03
		local list = { hold(Forms.take("nova1", GOLD, NEON, 0)), hold(Forms.take("nova2", WHITE, NEON, 0)), Light.hoop("solid", { bright = 1.6 }), Light.board("glow", { bright = 1.5 }), not LOW and Light.hoop("solid", { bright = 1.4 }) or nil }
		Forms.act(shut - open + 0.02, list, function(t, k)
			local p = live() and T.heart(rig)
			if not p then
				return true
			end
			local back = (p - eye()).Unit
			local on = over(ss(0, 0.16, t)) * (1 - ss(shut - open - 0.16, shut - open, t) ^ 1.4)
			local q = p + back * 5 * big
			local beat = 1 + 0.06 * math.sin(t * 38)
			local r1, r2 = 17 * big * on * beat, 9.5 * big * on * (2 - beat)
			Forms.put(list[1], faceCam(q + back, 0.22 * t), V(r1, r1, r1 * 0.5) + Vector3.one * 0.01)
			Forms.put(list[2], faceCam(q, PI / 4 - 0.5 * t), V(r2, r2, r2 * 0.5) + Vector3.one * 0.01)
			local ring = CFrame.lookAt(q, eye()) * ANG(PI / 2, 0, 0)
			Light.putHoop(list[3], ring, (3 + 9 * on + 9 * k) * big, 0.45 * big * on, PALE, 0.15 + 0.4 * k)
			Light.show(list[4], q + back * 2, 34 * big * on, BLUE, 0.35)
			if list[5] then
				Light.putHoop(list[5], ring, (2 + 5 * on + 15 * k) * big, 0.25 * big * on, GOLD, 0.2 + 0.6 * k)
			end
		end, open)
		when(open + 0.04, function()
			local p = live() and T.heart(rig)
			if p then
				Light.flare(p, 20 * big, WHITE, 0.3, { long = 2.4 })
				kit.light(p, GOLD, 60, 8, 0.7)
				Fx.addShake(0.25, p)
				Fx.heroSound(c.heroId, "x2", p)
			end
		end)

		-- ТРИ КЛИНКА: с неба бьёт луч, и на его месте встаёт клинок. Веером остриём вниз, потом сходятся в один и летят вместе с ним
		local L = (steep and 18 or 25) * big
		local lean = { 0, 0.62, -0.62 }
		local target = first.a + UP * 1.5
		for i = 1, 3 do
			local born = up + 0.03 + 0.075 * i
			local sky
			when(born - 0.07, function()
				local p = live() and T.heart(rig)
				if p then
					local e = eye()
					local side = (p - e).Unit:Cross(UP)
					sky = p + (UP * 1.5 + side * lean[i] * -2.4 + dir * 0.6).Unit * 60
					streak(sky, p + UP * 3 * big, 0.07, 1.1 * big, EDGE[i] == WHITE and BLUE or EDGE[i])
				end
			end)
			when(born, function()
				local p = live() and T.heart(rig)
				if p then
					Light.flare(p + UP * 3 * big, 8 * big, EDGE[i], 0.18)
					Fx.heroSound(c.heroId, "c2", p, 0.9 + 0.12 * i)
				end
			end)
			local h = sword(i)
			Forms.act(hit - born, h, function(t)
				local p = live() and T.heart(rig)
				if not p then
					return true
				end
				local now = born + t
				local k = over(ss(0, 0.12, t))
				local shutK = ss(fall - 0.16, fall - 0.02, now) ^ 1.6
				local toCam = (eye() - p).Unit
				local side = UP:Cross(toCam)
				side = side.Magnitude > 0.05 and side.Unit or dir:Cross(UP)
				local fly = now > fall - 0.02 and target - p or -UP
				fly = fly.Magnitude > 1.5 and fly.Unit or first.d
				local a = lean[i] * (1 - 0.86 * shutK)
				local d = (fly * math.cos(a) + side * math.sin(a)).Unit
				-- навершия сходятся над головой, клинки обходят его с трёх сторон
				local top = p - d * L * (0.36 + 0.1 * (1 - shutK)) + side * math.sin(a) * L * 0.16 - toCam * (i == 1 and 1.6 or 0.9) * big + fly * L * 0.1 * shutK
				place(h, aim(top + rng:NextUnitVector() * 0.06 * shutK * (now < fall and 1 or 0), d), L, k)
			end, born)
		end
		-- ОТМЕТКА: на земле, куда упадёт, сходятся золотые кольца и горит звезда
		when(up, function()
			local g = live() and (kit.ground(first.a + UP * (steep and 2.5 or 5), 40) or first.a)
			if not g then
				return
			end
			local mark = { Light.hoop("solid", { bright = 1.5 }), hold(Forms.take("nova2", GOLD, NEON, 0)), Light.hoop("solid", { bright = 1.5 }) }
			Forms.act(hit - up, mark, function(t, k)
				if not live() then
					return true
				end
				local on = over(ss(0, 0.14, t))
				Light.putHoop(mark[1], CF(g + UP * 0.6), 8.6 * on * big, 0.35, GOLD, 0.35 - 0.3 * k)
				Light.putHoop(mark[3], CF(g + UP * 0.6), (2 + 14 * (1 - k) ^ 1.5) * big, 0.25 + 0.4 * k, WHITE, 0.75 - 0.6 * k)
				local r1 = (3 + 5 * k) * on * big
				Forms.put(mark[2], CF(g + UP * 0.35) * ANG(PI / 2, 0, t * 3), V(r1, r1, 0.5))
			end)
		end)
		-- ТИШИНА: воздух стягивается к остриям
		when(fall - 0.17, function()
			local p = live() and T.heart(rig)
			if p then
				local h = Light.hoop("solid", { bright = 1.7 })
				Forms.act(0.15, { h }, function(_, k)
					local q = T.heart(rig)
					if q then
						Light.putHoop(h, CFrame.lookAt(q, eye()) * ANG(PI / 2, 0, 0), (1 + 22 * (1 - k) ^ 2) * big, (0.15 + 0.5 * k) * big, WHITE, 0.6 - 0.5 * k)
					end
				end)
				Fx.heroSound(c.heroId, "g2", p)
			end
		end)

		-- КОМЕТА: рваная синяя оболочка, внутри золото и белая капля. Хвост до самой звезды, он гаснет последним
		when(fall, function()
			local a = live() and T.heart(rig)
			if not a then
				return
			end
			local d = (target - a).Magnitude > 1 and (target - a).Unit or first.d
			if c.focus then
				Cine.hold(7, S.CometFall + 0.5)
			end
			Light.flare(a, 17 * big, WHITE, 0.2, { long = 2 })
			for i = 1, LOW and 2 or 3 do
				Light.ripple(CFrame.lookAt(a + d * (target - a).Magnitude * (0.24 * i - 0.12), target) * ANG(PI / 2, 0, 0), 1, (13 - 2 * i) * big, 0.9, i % 2 == 0 and GOLD or WHITE, 0.24, { bright = 1.6, wait = S.CometFall * 0.24 * i })
			end
			local shell = { hold(Forms.take("comet1", BLUE, NEON, 0)), hold(Forms.take("comet2", GOLD, NEON, 0)), hold(Forms.take("cometcore1", PALE, NEON, 0)) }
			local r = (steep and 7 or 5.4) * big
			Forms.act(S.CometFall, shell, function(t)
				local p = live() and T.heart(rig)
				if not p then
					return true
				end
				local grow = 0.5 + 0.5 * ss(0, 0.08, t)
				-- хвост идёт мимо самой камеры: там он короче и уже, иначе закроет весь экран
				local cam = workspace.CurrentCamera
				if cam then
					local e = cam.CFrame.Position - p
					local along = -e:Dot(d)
					local away = (e + d * math.max(0, along)).Magnitude -- сколько от камеры до хвоста
					grow *= 1 - 0.55 * (1 - ss(r * 0.7, r * 1.7, away)) * ss(0, r * 2, along)
				end
				local at = CFrame.lookAt(p, p + d, math.abs(d.Y) > 0.96 and dir or UP)
				-- всё чуть позади него: тело и клинки впереди, на светлом
				Forms.put(shell[1], at * CF(0, 0, r * 1.9) * ANG(0, 0, -t * 22), V(r * 2.3, r * 2.3, r * 5.6) * grow)
				Forms.put(shell[2], at * CF(0, 0, r * 1.5) * ANG(0, 0, -t * 30), V(r * 1.8, r * 1.8, r * 4.4) * grow)
				Forms.put(shell[3], at * CF(0, 0, r * 1.6), V(r * 1.5, r * 1.5, r * 5) * grow)
			end)
			local core, gold, blue = Light.line("solid", { bright = 1.7 }), Light.line("glow", { bright = 1.4 }), Light.line("glow", { bright = 1.2 })
			Forms.act(S.CometFall + 0.5, { core, gold, blue }, function(t)
				local p = t < S.CometFall and T.heart(rig) or target
				local out = 1 - ss(S.CometFall, S.CometFall + 0.5, t)
				if rig.dead then
					return true
				end
				local from = a:Lerp(p, 0.55 * (1 - out))
				Light.put(core, from, p, 0.05, 2.2 * big * out, WHITE, 0.75, 0.1)
				Light.put(gold, from, p, 2 * big * out, 9 * big * out, GOLD, 0.8, 0.3 + 0.3 * (1 - out))
				Light.put(blue, from, p, 5 * big * out, 16 * big * out, BLUE, 0.85, 0.45 + 0.4 * (1 - out))
			end)
		end)
	end

	---------------------------------------------------------------------------
	-- КЛИНКИ СТОЯТ вокруг воронки: дрожат от удара, потом гаснут и рассыпаются. Блок под ними сломали: опускаются вместе с ним
	local function plant(c, g, R, L, life)
		local back = -Havoc.lens(g)
		local side = back:Cross(UP)
		for i, a in { 0, 1.95, -1.95 } do
			local out = back * math.cos(a) + side * math.sin(a)
			local at = kit.ground(g + out * R + UP * 12, 34)
			if at then
				local h, y = sword(i), 0
				local drop = Fx.Drop.add({ pos = at, move = function(dy)
					y += dy
				end })
				local tilt = rng:NextNumber(0.16, 0.26)
				local d = -(UP + out * tilt).Unit
				local from = g + UP * 4
				Forms.act(life, h, function(t, k)
					drop.dead = k > 0.96
					local go = ss(0, 0.07, t)
					local ring = 0.05 * math.exp(-t * 5) * math.sin(t * 70)
					local e = (d + side * ring).Unit
					local tip = from:Lerp(at + UP * y, go)
					local out_ = ss(0.8, 1, k)
					local cf = aim(tip - e * L * 0.8, e)
					local s = V(L * 1.25 * (1 - out_), L * 0.86 * (1 - out_), L) + Vector3.one * 0.01
					for _, q in ipairs(h) do
						Forms.put(q, cf, s)
					end
				end)
				when(0.06, function()
					T.debris(at, out, 6, 20, 1.1)
					Light.ripple(CF(at + UP * 0.5), 0.5, 5, 0.6, EDGE[i], 0.3, { bright = 1.5 })
				end)
				when(life * 0.84, function()
					for q = 1, LOW and 2 or 6 do
						local p = at + UP * (y + L * rng:NextNumber(0.1, 0.8))
						Forms.fling("shard" .. q % 3 + 1, p, rng:NextUnitVector() * 5 + UP * 4, rng:NextNumber(0.5, 1.2), q % 2 == 0 and WHITE or EDGE[i], { mat = NEON, g = 14, life = rng:NextNumber(0.4, 0.8) })
					end
				end)
			end
		end
	end

	local function burst(shapes, c, heroId, focus)
		local star, boom = shapes[1], shapes[2]
		local rig, steep, into = c and c.rig, star.steep, star.d
		local k = boom.r / 8.6 -- у босса зона шире
		local g = kit.ground(star.a + UP * (steep and 2.5 or 5), 40) or star.a
		local function off()
			return rig and rig.dead
		end
		if focus then
			Fx.sync(star.t)
		end
		-- УДАР: вспышка звездой по земле, клинки разлетелись и встали кругом
		when(star.t, function()
			if off() then
				return
			end
			local eyeDir = Havoc.lens(g)
			local p = g + UP * 1.5
			Light.flare(p + UP, (steep and 20 or 27) * k, WHITE, 0.24, { long = 2 })
			local flash = { hold(Forms.take("nova1", PALE, NEON, 0)), hold(Forms.take("nova2", WHITE, NEON, 0)) }
			local turn = rng:NextNumber(0, TAU)
			Forms.act(0.24, flash, function(_, u)
				local r = (steep and 16 or 20) * k * (0.5 + 0.5 * math.min(1, u * 4))
				for i, h in ipairs(flash) do
					local q = r * (i == 1 and 1 or 0.6) * (1 - ss(0.35, 1, u)) + 0.01
					Forms.put(h, CF(g + UP * (0.5 + 0.2 * i)) * ANG(PI / 2, 0, turn + i), V(q, q, 0.8))
				end
			end)
			Light.ripple(CF(g + UP * 0.8), 1, (steep and 19 or 24) * k, 1.3, WHITE, 0.4, { bright = 1.8 })
			kit.light(p + UP * 3, GOLD, 60, 9, 0.4)
			T.cutBlocks({ star }, { { p = star.a, n = eyeDir:Cross(UP) } }, star.a, into, (star.b - star.a).Magnitude, GOLD, 0.05)
			plant(c, g, (steep and 10 or 11) * k, (steep and 19 or 27) * k, steep and 1.3 or 1.5)
			T.debris(p, -eyeDir, steep and 5 or 10, steep and 14 or 34, 1.1)
			if not steep then
				Forms.cracks(g, 9, 13 * k, 1.2, INK, GOLD)
			end
			Fx.addShake(0.55, p)
			Fx.heroSound(heroId, "h2", p)
			T.stop(focus, 0.08, 8)
		end)
		-- ВЗРЫВ
		when(boom.t, function()
			if off() then
				return
			end
			local eyeDir = Havoc.lens(g)
			local side = eyeDir:Cross(UP)
			-- столб стоит ЗА героем, если смотреть с экрана: на нём виден силуэт
			local p = g - eyeDir * (steep and 5 or 4) * k
			Light.flare(p + UP * 4, (steep and 12 or 24) * k, PALE, 0.3, { long = 1.8 })
			kit.light(p + UP * 5, GOLD, 60, 9, 0.8)
			if steep then
				-- в шахте: по стволу вниз бегут кольца, из дыры бьёт свет, край ямы лопается звездой
				local len = (star.b - star.a).Magnitude
				for i = 0, LOW and 2 or 5 do
					Light.ripple(kit.look(star.a + into * len * i / 5, into) * ANG(PI / 2, 0, 0), 1, (8 - 0.6 * i) * k, 1, i % 2 == 0 and GOLD or WHITE, 0.4, { bright = 1.6, wait = 0.03 * i })
				end
				local beam = Light.line("glow", { bright = 1.6 })
				Forms.act(0.8, { beam }, function(t)
					local out = over(ss(0, 0.07, t)) * (1 - ss(0.2, 0.8, t))
					Light.put(beam, p + into * len * 0.8, p + UP * 16 * k, 5 * k * out, 13 * k * out, PALE, 0.15, 0.8)
				end)
				for i = -2, 2 do
					local dir = (UP + side * 0.42 * i - eyeDir * 0.55).Unit
					local tall = (i == 0 and 15 or math.abs(i) == 1 and 12 or 9) * k
					T.brush(p + side * i * 3 * k + dir * tall * 0.6, dir, eyeDir, tall, (i == 0 and 2.8 or 1.7) * k, { color = i == 0 and PALE or i % 2 == 0 and WHITE or i < 0 and GOLD or BLUE, dark = DEEP, life = 0.75, draw = 0.06, v = i < 0 and 2 or 1 })
				end
				T.spray(p + UP, side, UP, 30, 80, { WHITE, GOLD, BLUE }, { push = UP * 0.7, long = 1.4 })
				local turn = math.atan2(-eyeDir.Z, -eyeDir.X)
				for i = 0, 4 do
					local o = round(turn + i / 5 * TAU)
					Havoc.gash(g + o * 6.5 * k, o, 17 * k, 2.4 * k, { glow = GOLD, fly = 0.12, life = 1.9, tall = o:Dot(eyeDir) > 0.4 and 0 or 2.6 * k })
				end
				Light.ripple(CF(g + UP * 0.9), 2, 26 * k, 1.8, GOLD, 0.5, { bright = 1.6 })
				if not Havoc.rim(star.a, 7, GOLD, { tint = PALE, tall = 4.2 }) then
					Havoc.ring(g, 7.5 * k, 13, { tall = 5 * k, life = 1.7, lean = 0.85 })
					Havoc.dust(g, 9, 30 * k, 12, { size = 4.6, life = 0.9, tint = hex("FFE7B8") })
					Havoc.wave(g, 5, 4.6 * k, 70, rig)
				end
				Fx.addShake(0.7, p)
				Fx.heroSound(heroId, "k2", p)
				return
			end
			-- СТОЛБ до неба: широкий свет, в нём три мазка
			local sky = math.min(kit.room(g + UP * 3, 60), 60) * math.min(1, k)
			local beam, glow = Light.line("glow", { bright = 1.6 }), Light.line("glow", { bright = 1.2 })
			Forms.act(0.8, { beam, glow }, function(t)
				local out = over(ss(0, 0.08, t)) * (1 - ss(0.2, 0.8, t))
				Light.put(beam, p, p + UP * sky, 11 * k * out, 7 * k * out, PALE, 0.1, 0.75)
				Light.put(glow, p, p + UP * sky, 26 * k * out, 18 * k * out, BLUE, 0.4, 0.9)
			end)
			for i = -1, 1 do
				local dir = (UP + side * 0.1 * i).Unit
				local tall = (i == 0 and 46 or 30) * k * math.clamp(sky / 46, 0.35, 1)
				T.brush(p + side * i * 3.6 * k + dir * tall * 0.47, dir, eyeDir, tall * 0.5, (i == 0 and 5.4 or 2.8) * k, { color = i == 0 and PALE or i < 0 and GOLD or BLUE, dark = DEEP, life = 0.95, draw = 0.07, v = i < 0 and 2 or 1, wait = 0.02 * math.abs(i) })
			end
			-- корона: мазки наружу, со стороны камеры ниже
			local m = LOW and 5 or 13
			for i = 1, m do
				local o = round(i / m * TAU + rng:NextNumber(-0.12, 0.12))
				local tall = (o:Dot(eyeDir) > 0.3 and 0.45 or 1) * rng:NextNumber(12, 19) * k
				local dir = (UP + o * 1.05).Unit
				T.brush(g + o * 4.6 * k + dir * tall * 0.5, dir, eyeDir, tall * 0.62, 1.7 * k, { color = i % 3 == 0 and WHITE or i % 3 == 1 and GOLD or BLUE, dark = DEEP, life = 0.44 + 0.1 * (i % 2), draw = 0.05, small = true })
			end
			T.spray(g + UP * 2, eyeDir, side, 44, 120, { WHITE, GOLD, PALE, BLUE }, { push = UP * 0.45, long = 1.5 })
			-- ВОРОНКА: два кольца плит, разломы пятиконечной звездой, вал пыли, волна блоков
			Havoc.ring(g, 8 * k, 14, { tall = 7.4 * k, life = 1.9, lean = 0.65 })
			Havoc.ring(g, 14 * k, 16, { tall = 4.8 * k, life = 1.6, lean = 0.95, wait = 0.06 })
			local turn = math.atan2(-eyeDir.Z, -eyeDir.X)
			for i = 0, 4 do
				local o = round(turn + i / 5 * TAU)
				Havoc.gash(g + o * 5 * k, o, (o:Dot(eyeDir) > 0.5 and 11 or 24) * k, 2.9 * k, { glow = GOLD, fly = 0.15, life = 2.1, tall = i % 2 == 0 and 3.6 * k or 0 })
			end
			Havoc.dust(g, 5, 37 * k, 20, { size = 8.5 * k, life = 1.25, tint = hex("FFE7B8"), up = 3.5 })
			Havoc.wave(g, 6, 6.4 * k, 70, rig)
			Light.ripple(CF(g + UP * 0.9), 2, 33 * k, 1.9, GOLD, 0.55, { bright = 1.6 })
			Light.ripple(CF(p + UP * 24 * k), 3, 27 * k, 1.6, WHITE, 0.5, { bright = 1.5, wait = 0.05 }) -- кольцо в небе: столб пробил воздух
			-- МАЛЫЕ ЗВЁЗДЫ падают вокруг, каждая со своей вспышкой
			for i = 1, LOW and 3 or 8 do
				local o = round(turn + i * 2.4)
				if o:Dot(eyeDir) < 0.45 then
					local at = kit.ground(g + o * rng:NextNumber(9, 17) * k + UP * 9, 34)
					if at then
						local late = 0.05 * i
						streak(at + (UP * 1.4 - o * 0.3 + side * 0.5).Unit * 46, at, 0.12, 0.7, i % 2 == 0 and GOLD or BLUE, late)
						when(late + 0.12, function()
							Light.flare(at + UP, 7, i % 2 == 0 and PALE or hex("9DB9FF"), 0.2)
							Light.ripple(CF(at + UP * 0.5), 0.5, 5.5, 0.7, i % 2 == 0 and GOLD or BLUE, 0.32, { bright = 1.5 })
							T.debris(at, o, 5, 24, 1.1)
						end)
					end
				end
			end
			-- звёздная пыль ещё секунду поднимается из воронки
			for i = 1, LOW and 5 or 18 do
				when(0.12 + 0.04 * i, function()
					local o = round(i * 2.4) * rng:NextNumber(3, 13) * k
					Forms.fling("star", g + o + UP, UP * rng:NextNumber(7, 15) + o * 0.1, rng:NextNumber(0.5, 1.3), i % 3 == 0 and WHITE or GOLD, { mat = NEON, g = -4, drag = 0.8, spin = 4, life = rng:NextNumber(0.7, 1.2) })
				end)
			end
			Fx.addShake(0.8, p)
			Fx.heroSound(heroId, "k2", p)
			T.stop(focus, 0.06, 11)
		end)
	end

	return { wind = wind, burst = burst, high = high }
end
