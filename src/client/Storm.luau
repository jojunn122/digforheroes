-- ВОДА И ГРОЗА (Tilda): залп пузырей с молнией внутри (bubbles), злая туча (cloud, сама туча в Thunder), небо из воды (skyfall).
-- Всё время берём из фигур сервера: s.go, s.t, s.fall. Формы (всплеск, молния, лента, столб) из Forms, частицы и свет из Blade.kit.
return function(Fx, part, tween, Blade)
	local Storm = {}
	local kit = Blade.kit
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Forms, Cine = Fx.Forms, Fx.Cine
	local Thunder = require(script.Parent.Thunder)(Fx, kit)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local UP, PI = Vector3.yAxis, math.pi
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local CYL = Enum.PartType.Cylinder
	-- вода: белая пена, яркая бирюза, синяя глубина. Молния: белая жила в золоте
	local FOAM, AQUA, WATER, DEEP = hex("FFFFFF"), hex("6FF0FF"), hex("1FA8F0"), hex("0B3C9C")
	local GOLD, AMBER, SCORCH = hex("FFD21F"), hex("FF9A1F"), hex("2A2333")
	local LOW = kit.QUALITY < 1 -- телефон
	local HIDE = CF(0, 1e4, 0)
	local ss, over = Forms.ss, Forms.over

	-- картинки (загружены не всегда): главное держится на формах, картинки только усиливают
	local function pics(...)
		return Fx.Sprites and Fx.Sprites.ready({ ... }) and Fx.Sprites or nil
	end

	---------------------------------------------------------------------------
	-- ПУЛ пузырей и кругов: прячутся и ждут следующего скилла
	local pools = {}
	local function take(key, make)
		local p = pools[key] and table.remove(pools[key])
		return p or make()
	end
	local function give(key, p)
		p.Transparency, p.CFrame = 1, HIDE
		pools[key] = pools[key] or {}
		if #pools[key] < 60 then
			table.insert(pools[key], p)
		else
			p:Destroy()
		end
	end
	local function newBubble()
		local p = part(Vector3.one, HIDE, AQUA, 1, nil, SMOOTH)
		p.Reflectance = 0.18
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	local function newDisc()
		return part(V(0.08, 1, 1), HIDE, FOAM, 1, CYL, SMOOTH)
	end
	local function flatAt(pos)
		return CF(pos) * ANG(0, 0, PI / 2)
	end
	-- переливы радуги на мыльной плёнке
	local function shimmer(t, phase)
		return Color3.fromHSV((t * 0.45 + phase) % 1, 0.32, 1)
	end
	-- лужа или ожог: лежит на земле и падает вместе с ней
	local function mark(pos, r, color, tr, life)
		local d = part(V(0.06, r * 2, r * 2), flatAt(pos + V(0, 0.04, 0)), color, tr, CYL, SMOOTH)
		if Fx.Drop then
			Fx.Drop.part(d, life)
		end
		tween(d, life, { Transparency = 1 })
		game:GetService("Debris"):AddItem(d, life + 0.05)
	end

	-- ВСПЛЕСК: водяная корона. axis: куда бьёт, r: радиус зоны, h: высота
	local function crown(pos, axis, r, h, life, wait)
		local base = kit.look(pos, axis) * ANG(-PI / 2, rng:NextNumber(0, 6.28), 0)
		Forms.blow("splash", { core = not LOW and FOAM or nil, color = AQUA, edge = WATER, edgeTr = 0.1, life = life, wait = wait, cut = { 0.3, 0.6 }, at = function(k)
			local g = 0.45 + 0.55 * over(math.min(1, k * 2.4))
			-- взлетела и опала
			return base * CF(0, -h * 0.25 * ss(0.5, 1, k), 0), V(r * g, h * (0.25 + 0.75 * math.sin(math.min(1, k * 1.5 + 0.08) * PI / 2)) * (1 - 0.35 * ss(0.55, 1, k)), r * g)
		end })
	end
	-- брызги: капли-иглы летят дугой
	local function spray(pos, n, speed, size, axis)
		for i = 1, LOW and math.ceil(n * 0.4) or n do
			local a = i * 2.4
			local v = (V(math.cos(a), rng:NextNumber(0.5, 1.5), math.sin(a)) + (axis or UP) * 0.5).Unit * speed * rng:NextNumber(0.5, 1)
			Forms.fling("orb1", pos, v, size * rng:NextNumber(0.5, 1), i % 3 == 0 and FOAM or AQUA, { life = rng:NextNumber(0.35, 0.65), g = 95, mat = i % 3 == 0 and NEON or SMOOTH, spin = 6 })
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: вокруг шара посоха наматывается водяная лента, к ней стягиваются капли
	local function staffTrail(rig, life)
		local shaft = rig.staffParts and rig.staffParts[1]
		if not shaft then
			return
		end
		local up = rig.crewOn and V(0, 0, -shaft.Size.Z / 2) or V(0, shaft.Size.Y / 2, 0)
		local items = kit.trail(shaft, up, rig.crewOn and up * 0.45 or up * -0.4, AQUA, FOAM, 0.22, 0.25)
		task.delay(life, function()
			for _, i in items do
				i:Destroy()
			end
		end)
	end
	local function orbOf(rig)
		local f = rig.frames
		local o = f and (f.storm or f.handR or f.root)
		return o and o.Position
	end
	local function windRibbon(rig, wind, tail, size, color)
		local a, b = Forms.take("swirl1", color, NEON, 0), Forms.take("swirl1", FOAM, NEON, 0)
		Forms.put(a, HIDE, Vector3.one)
		Forms.put(b, HIDE, Vector3.one)
		Forms.act(wind + tail, { a, b }, function(t)
			local at = orbOf(rig)
			if rig.dead or not at then
				return true
			end
			local k = ss(0, wind, t) * (1 - ss(wind + tail * 0.4, wind + tail, t))
			local r = size * (0.35 + 0.65 * k) * rig.scale
			local cf = CF(at) * ANG(math.sin(t * 5) * 0.5, 0, math.cos(t * 4) * 0.5)
			Forms.put(a, cf * ANG(0, -t * 17, 0) * CF(0, -r * 0.35, 0), V(r, r * 1.1, r) * math.max(0.02, k))
			Forms.put(b, cf * ANG(0.7, -t * 23 + 2, 0.4) * CF(0, -r * 0.2, 0), V(r, r * 0.7, r) * 0.72 * math.max(0.02, k))
		end)
	end

	function Storm.swing(rig, kind, shapes, wind, _, focus)
		local s = shapes[1]
		local stand = rig.frames.root
		local dir
		if kind == "bubbles" then
			dir = (s.b or s.a) - s.from
		elseif kind == "cloud" and stand then
			dir = s.c - stand.Position
		end
		rig:slash(kind, wind, dir and V(dir.X, 0, dir.Z) or nil)
		local center = stand and stand.Position + V(0, 3 * rig.scale, 0) or s.a
		staffTrail(rig, wind + (kind == "bubbles" and 0.9 or 0.25))
		kit.gather(center, 9 * rig.scale, wind, AQUA, FOAM, rig.scale)
		if kind == "bubbles" then
			windRibbon(rig, wind, Shapes.BubbleSpread + 0.1, 2.5, WATER)
		elseif kind == "cloud" then
			windRibbon(rig, wind * 0.7, 0.2, 1.7, hex("8C78C8"))
			Thunder.summon(rig, shapes, wind, focus)
		else
			windRibbon(rig, wind, 0.1, 3.4, WATER)
		end
	end

	---------------------------------------------------------------------------
	-- ЗАЛП ПУЗЫРЕЙ. Главная картинка: из посоха хлещет струя, в каждом пузыре бьётся молния, и каждый лопается водяной короной с разрядом
	local flying = {}
	-- у босса пузырь летит насквозь: a..b = полоса, лопается в b
	local function launch(s, i, heroId, last)
		local to = s.b or s.a
		local d = to - s.from
		local flat = V(d.X, 0, d.Z)
		local side = flat.Magnitude > 0.1 and V(-flat.Z, 0, flat.X).Unit or Vector3.xAxis
		table.insert(flying, {
			s = s, i = i, heroId = heroId, t = -s.go, dur = math.max(0.05, s.t - s.go), side = side, ph = rng:NextNumber(0, 6.28),
			rv = s.r * 0.72, last = last, from = s.from + V(0, 1.2, 0), to = to, dir = d.Magnitude > 0.1 and d.Unit or -UP, p = take("bubble", newBubble),
		})
	end

	local function pop(v)
		local pos, r, i = v.to, v.s.r, v.i
		-- корона бьёт от преграды, но всегда чуть вверх: в шахте её видно сверху
		local axis = (UP * 0.9 - v.dir * 0.6).Unit
		local big = v.last and 1.6 or 1 -- последний ставит точку
		crown(pos - axis * 0.6, axis, r * 1.05 * big, r * 1.9 * big, 0.42)
		Forms.glint(pos + axis * 0.5, r * 2.2 * big, i % 2 == 0 and GOLD or FOAM, 0.12)
		if not LOW or i % 2 == 0 then
			for _ = 1, LOW and 1 or 2 do
				local a = rng:NextNumber(0, 6.28)
				local out = (V(math.cos(a), 0.35, math.sin(a)) + axis * 0.3).Unit
				Forms.bolt(pos, pos + out * r * 1.25, { w = r * 0.36, color = GOLD, life = 0.13 })
			end
		end
		spray(pos + axis * 0.5, 4, 22, 0.55, axis)
		local S = pics("splash_sheet", "hit_sheet")
		if S and i % 2 == 0 then
			S.emit(pos + axis, 1, "splash_sheet", { color = AQUA, size = r * 2.6, from = 0.7, life = 0.32, glow = 0.5, z = 1 })
		end
		if i % 4 == 0 then
			local color, mat = kit.stuff(pos)
			Fx.chunks(pos + axis, color, LOW and 1 or 2, 26, mat, 0.6)
			Fx.addShake(0.16, pos)
			kit.light(pos + axis, AQUA, 14, 3, 0.2)
		end
		Fx.heroSound(v.heroId, "h1", pos, rng:NextNumber(0.8, 1.45))
	end

	-- струя: витки воды срываются с посоха и летят вперёд, раскрываясь
	local function stream(shapes, dir, focus)
		local from = shapes[1].from + V(0, 1, 0)
		local axis = kit.look(from, dir) * ANG(-PI / 2, 0, 0)
		if focus then
			Cine.punch(3)
		end
		Forms.glint(from + dir * 2, 6, FOAM, 0.16)
		local n = LOW and 5 or 9
		for i = 1, n do
			local h = Forms.take("swirl1", i % 3 == 0 and FOAM or i % 3 == 1 and AQUA or WATER, NEON, 0)
			Forms.put(h, HIDE, Vector3.one)
			local spin = rng:NextNumber(0, 6.28)
			Forms.act(0.34, { h }, function(t, k)
				local r = (0.8 + 3.8 * k) * (1 - ss(0.7, 1, k) * 0.6)
				Forms.put(h, axis * CF(0, 1.5 + 15 * (1 - (1 - k) ^ 1.6), 0) * ANG(0, spin - t * 20, 0), V(r, 7.5 * (1 - 0.7 * k), r))
			end, (i - 1) / n * Shapes.BubbleSpread)
		end
	end

	local function stepBubbles(dt)
		for i = #flying, 1, -1 do
			local v = flying[i]
			v.t += dt
			if v.t < 0 then
				continue
			end
			local k = v.t / v.dur
			if k >= 1 then
				table.remove(flying, i)
				give("bubble", v.p)
				if v.bolt then
					Forms.give(v.bolt)
				end
				pop(v)
				continue
			end
			local e = 1 - (1 - k) ^ 1.25 -- вылетают быстро, чтобы не толпиться у героя
			local wob = (1 - k) * 0.9
			local pos = v.from:Lerp(v.to, e) + v.side * math.sin(k * 7.5 + v.ph) * wob + V(0, math.sin(k * 9 + v.ph) * wob * 0.5, 0)
			local w = v.t * 17 + v.ph
			local size = v.rv * 2 * (0.25 + 0.75 * math.min(1, k * 2.2))
			local cf = CF(pos) * ANG(0, v.ph, math.sin(w * 0.5) * 0.3)
			v.p.Size = V(size * (1 + 0.12 * math.sin(w)), size * (1 - 0.1 * math.sin(w)), size * (1 + 0.08 * math.cos(w)))
			v.p.CFrame, v.p.Color, v.p.Transparency = cf, AQUA:Lerp(shimmer(v.t, v.ph), 0.45), 0.42
			-- разряд внутри прыгает каждые 0.05 с
			local tick = math.floor(v.t / 0.05)
			if tick ~= v.tick and (not LOW or v.i % 2 == 0) then
				v.tick = tick
				if v.bolt then
					Forms.give(v.bolt)
				end
				v.bolt = Forms.take("bolt" .. rng:NextInteger(1, 3), tick % 3 == 0 and GOLD or FOAM, NEON, 0)
				v.turn = ANG(rng:NextNumber(0, 6.28), rng:NextNumber(0, 6.28), 0)
			end
			if v.bolt then
				Forms.put(v.bolt, CF(pos) * v.turn * CF(0, 0, size * 0.42), V(size * 0.55, size * 0.55, size * 0.84))
			end
		end
	end

	---------------------------------------------------------------------------
	-- ЗЛАЯ ТУЧА: молнии бьют из пасти в землю
	local function strike(s, i, n, mouth, size, heroId, focus)
		local last = i == n
		local to = kit.ground(s.g + V(0, 3, 0)) or s.g
		local from = mouth and mouth.Position or s.a
		local r = s.r
		Forms.bolt(from, to, { w = last and 4.6 or 2.6, color = last and GOLD or i % 2 == 0 and GOLD or hex("7FD8FF"), life = last and 0.26 or 0.16, flick = last and 4 or 2, tr = 0.25 })
		if last then
			-- восьмая: сразу три ствола и столб света
			for q = 1, LOW and 1 or 2 do
				local a = q * PI + 0.6
				Forms.bolt(from, to + V(math.cos(a), 0, math.sin(a)) * r * 0.8, { w = 3, color = AMBER, life = 0.22, flick = 3, tr = 0.2 })
			end
			local pole = { Forms.take("needle", GOLD, NEON, 0.35), Forms.take("needle", FOAM, NEON, 0) }
			local mid = CFrame.lookAt((from + to) / 2, to + V(0.01, 0, 0))
			local len = (from - to).Magnitude
			Forms.act(0.24, pole, function(_, k)
				for q, h in ipairs(pole) do
					local w = (q == 1 and 5 or 2.2) * (1 - k) ^ 1.4
					Forms.put(h, mid, V(w, w, len * 1.15))
				end
			end)
		end
		Forms.blow("surge", { core = FOAM, color = GOLD, edge = last and AMBER or SCORCH, life = last and 0.42 or 0.26, wait = 0.01, at = function(k)
			local g = r * (0.3 + (last and 1.25 or 0.75) * (1 - (1 - math.min(1, k * 1.6)) ^ 3))
			return CF(to) * ANG(0, i, 0), V(g, (last and 5.5 or 3.4) * (1 - 0.65 * k), g)
		end })
		-- разряды расползаются по земле
		for q = 1, last and (LOW and 3 or 7) or LOW and 1 or 3 do
			local a = i + q * 2.4
			local out = V(math.cos(a), 0.04, math.sin(a))
			Forms.bolt(to + V(0, 0.4, 0), to + V(0, 0.3, 0) + out * r * (last and 1.5 or 1.1), { w = r * 0.32, color = q % 2 == 0 and GOLD or hex("7FD8FF"), life = last and 0.3 or 0.18, flick = 3, wait = 0.02 })
		end
		local color, mat = kit.stuff(to)
		Fx.chunks(to + V(0, 1, 0), color, last and (LOW and 6 or 12) or LOW and 2 or 4, last and 46 or 30, mat, last and 1 or 0.7)
		Forms.glint(to + V(0, 1.2, 0), last and 15 or 8, FOAM, last and 0.2 or 0.13)
		kit.light(to + V(0, 2, 0), GOLD, last and 46 or 26, last and 9 or 6, 0.3)
		mark(to, r * 0.8, SCORCH, 0.2, 1.8)
		if last then
			Fx.Wind.blast({ at = to, r = r * 1.1, high = 1.2, soil = color:Lerp(hex("4A3E68"), 0.4), pale = hex("C9BCE8"), life = 1, haze = 0.5 })
		end
		for q = 1, last and (LOW and 4 or 8) or LOW and 1 or 2 do
			local a = q * 2.4 + i
			Forms.puff(to + V(math.cos(a), 0.4, math.sin(a)) * r * 0.5, V(math.cos(a) * 12, 7, math.sin(a) * 12), rng:NextNumber(1.6, 2.8) * (last and 1.4 or 1), q % 2 == 0 and hex("5A4C78") or hex("8C7A5E"), { life = 0.6, tr = 0.1 })
		end
		local S = pics("star_white", "bolt_sheet", "soft_glow")
		if S then
			S.emit(to + V(0, 1.5, 0), 1, "star_white", { color = GOLD, size = r * (last and 4.5 or 2.6), from = 0.4, life = 0.14, tilt = 45, glow = 1, z = 2 })
			S.emit(to + V(0, 1, 0), 1, "soft_glow", { color = GOLD, size = r * (last and 6 or 3.4), from = 0.7, life = 0.2, tr = 0.4, glow = 1 })
		end
		Fx.addShake(last and 0.95 or 0.24, to)
		Fx.heroSound(heroId, "b2", to, last and 0.75 or rng:NextNumber(0.85, 1.35))
		if last then
			Fx.heroSound(heroId, "t2", to)
			if focus then
				Fx.stopUntil = os.clock() + 0.09
				Cine.impact(0.7)
				Cine.punch(-7)
			end
		end
	end

	local function grumble(shapes, heroId, focus)
		local n = #shapes
		if focus then
			Cine.dim(0.6, shapes[n].t + 0.35)
			Cine.hold(-5, shapes[n].t)
			Cine.punch(3)
		end
		local mouth0 = Thunder.mouth(shapes)
		Fx.addShake(0.35, mouth0 and mouth0.Position or shapes[1].c)
		for i, s in shapes do
			-- точка на земле загорается перед ударом
			task.delay(math.max(0, s.t - 0.14), function()
				local g = kit.ground(s.g + V(0, 3, 0)) or s.g
				local h = Forms.take("swirl2", GOLD, NEON, 0)
				Forms.act(0.14, { h }, function(_, k)
					local r = s.r * (1.35 - 0.95 * k)
					Forms.put(h, CF(g + V(0, 0.15, 0)) * ANG(0, k * 5, 0), V(r, r, r))
				end)
			end)
			task.delay(s.t, function()
				local mouth, size = Thunder.mouth(shapes)
				strike(s, i, n, mouth, size, heroId, focus)
			end)
		end
		for q = 0, 3 do
			task.delay(shapes[n].t + 0.4 + q * 0.09, Fx.heroSound, heroId, "l2", shapes[n].c + V(0, 10, 0), 0.9 + q * 0.12)
		end
	end

	---------------------------------------------------------------------------
	-- НЕБО ИЗ ВОДЫ. Главная картинка: столб воды бьёт вверх и разливается под небом озером, из него рушатся тяжёлые шары
	local drops = {}

	local function rainbow(center, r)
		local holder = part(Vector3.one * 0.2, CF(center), FOAM, 1)
		local cam = workspace.CurrentCamera
		local look = cam and V(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) or V(0, 0, -1)
		look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
		local side = V(-look.Z, 0, look.X)
		local v = { t = 0, holder = holder, beams = {} }
		for k, c in { "FF5A5A", "FFB347", "FFF06A", "6FE38A", "5AB8FF", "9A7BFF" } do
			local w = r * 0.85 + k * 0.75
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			-- ось X вверх: дуга изгибается в небо
			a0.CFrame = CF(side * w + look * r * 0.6) * ANG(0, 0, PI / 2)
			a1.CFrame = CF(-side * w + look * r * 0.6) * ANG(0, 0, PI / 2)
			a0.Parent, a1.Parent = holder, holder
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.CurveSize0, b.CurveSize1 = w * 1.25, -w * 1.25
			b.Width0, b.Width1, b.FaceCamera, b.Segments, b.LightEmission = 0.75, 0.75, true, 24, 0.6
			b.Color, b.Transparency = ColorSequence.new(hex(c)), NumberSequence.new(1)
			b.Parent = holder
			table.insert(v.beams, b)
		end
		Forms.act(2.6, {}, function(t)
			-- стоп-кадр держит и радугу, поэтому убираем её здесь, а не по часам
			if t > 2.55 then
				holder:Destroy()
				return true
			end
			local a = ss(0, 0.5, t) * (1 - ss(1.8, 2.5, t))
			for _, b in v.beams do
				b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 1 - 0.5 * a), NumberSequenceKeypoint.new(0.85, 1 - 0.5 * a), NumberSequenceKeypoint.new(1, 1) })
			end
		end)
	end

	local function skyfall(shapes, heroId, focus)
		local n = #shapes
		local center, R = Vector3.zero, 0
		for i, s in shapes do
			center += s.a / n
		end
		local g0 = kit.ground(center + V(0, 3, 0)) or center
		for _, s in shapes do
			R = math.max(R, V(s.a.X - center.X, 0, s.a.Z - center.Z).Magnitude + s.r * 0.7)
		end
		-- озеро выше глаз: иначе оно закроет героя. В тесной шахте ниже
		local cam = workspace.CurrentCamera
		local H = math.clamp((cam and cam.CFrame.Position.Y - g0.Y or 14) + 3.5, 15, 23)
		H = math.max(7, math.min(H, kit.room(g0 + V(0, 1, 0), 26) - 1))
		local lastFall = shapes[n].fall
		-- удар посохом: корона у ног и столб
		crown(g0, UP, R * 0.34, 6.5, 0.45)
		Forms.blow("surge", { core = FOAM, color = AQUA, edge = DEEP, life = 0.5, at = function(k)
			local g = R * (0.15 + 0.85 * (1 - (1 - math.min(1, k * 1.5)) ^ 2.4))
			return CF(g0), V(g, 5 * (1 - 0.7 * k), g)
		end })
		local jets = { Forms.take("jet1", WATER, NEON, 0.15), Forms.take("jet2", FOAM, NEON, 0) }
		for _, h in jets do
			Forms.put(h, HIDE, Vector3.one)
		end
		Forms.act(0.75, jets, function(t, k)
			local up = 1 - (1 - math.min(1, t / 0.24)) ^ 2
			-- сначала растёт от земли, потом хвост улетает вверх
			local lift = ss(0.42, 0.75, t)
			for q, h in ipairs(jets) do
				local w = (q == 1 and 7.5 or 4.6) * (1 - 0.65 * lift)
				Forms.put(h, CF(g0 + V(0, H * lift, 0)) * ANG(0, t * (q == 1 and 7 or -10), 0), V(w, math.max(0.1, H * up * (1 - lift) * 1.02), w))
			end
		end)
		-- два витка воды вокруг столба
		for q = 1, LOW and 1 or 2 do
			local h = Forms.take("swirl1", q == 1 and AQUA or FOAM, NEON, 0)
			Forms.put(h, HIDE, Vector3.one)
			Forms.act(0.5, { h }, function(t, k)
				local r = 3.4 + 3 * k
				Forms.put(h, CF(g0 + V(0, H * 0.75 * k, 0)) * ANG(0, -t * 16 + q * PI, 0), V(r, H * 0.45 * (1 - k * 0.6), r))
			end, 0.03 * q)
		end
		-- озеро под небом: разливается, рябит, под конец стягивается в последний шар
		local lake = { Forms.take("pool1", WATER, SMOOTH, 0.25), Forms.take("swirl2", FOAM, NEON, 0.1), Forms.take("swirl2", AQUA, NEON, 0.1) }
		for _, h in lake do
			Forms.put(h, HIDE, Vector3.one)
		end
		Forms.act(lastFall + 0.1 - 0.2, lake, function(t)
			local open = over(math.min(1, t / 0.4))
			local shut = ss(lastFall - 0.45, lastFall - 0.12, t)
			local r = R * 1.05 * open * (1 - 0.72 * shut)
			local y = g0.Y + H + math.sin(t * 3) * 0.25
			Forms.put(lake[1], CF(g0.X, y, g0.Z) * ANG(math.sin(t * 2.4) * 0.03, t * 0.5, math.cos(t * 2) * 0.03), V(r, 9 + 6 * math.sin(t * 13), r))
			Forms.put(lake[2], CF(g0.X, y - 0.7, g0.Z) * ANG(0, -t * 3.2, 0), V(r * 0.95, 3, r * 0.95))
			Forms.put(lake[3], CF(g0.X, y - 0.9, g0.Z) * ANG(0, -t * 4.4 + 2, 0), V(r * 0.62, 3, r * 0.62))
		end, 0.2)
		kit.light(g0 + V(0, 3, 0), AQUA, 36, 6, 0.5)
		spray(g0 + V(0, 1, 0), 14, 36, 0.8)
		local color, mat = kit.stuff(g0)
		Fx.chunks(g0 + V(0, 1, 0), color, LOW and 4 or 8, 34, mat, 0.8)
		Fx.addShake(0.6, g0)
		if focus then
			Fx.stopUntil = os.clock() + 0.06
			Cine.punch(5)
			Cine.dim(0.4, shapes[n].t)
			Cine.hold(-6, shapes[n].t)
		end
		for i, s in shapes do
			local g = kit.ground(s.a + V(0, 3, 0)) or s.a
			local v = { s = s, i = i, n = n, heroId = heroId, focus = focus, t = 0, g = g, rv = s.r * 0.6, ph = rng:NextNumber(0, 6.28), top = g0.Y + H - 1, center = g0, R = R,
				h = Forms.take("orb1", i == n and hex("B8FBFF") or hex("7CE6FF"), SMOOTH, 0.05), shadow = take("disc", newDisc) }
			Forms.put(v.h, HIDE, Vector3.one)
			v.shadow.Color = hex("0E2A4A")
			table.insert(drops, v)
		end
	end

	local function land(v)
		local s, g, last = v.s, v.g, v.i == v.n
		local r = s.r
		crown(g, UP, r * 0.95, r * (last and 1.5 or 1.3), last and 0.62 or 0.42)
		Forms.blow("surge", { core = not LOW and FOAM or nil, color = AQUA, edge = DEEP, life = last and 0.65 or 0.32, at = function(k)
			-- от последнего волна идёт по всему кругу
			local g1 = last and v.R * (0.2 + 0.85 * (1 - (1 - k) ^ 2)) or r * (0.4 + 0.75 * (1 - (1 - k) ^ 3))
			return CF(g) * ANG(0, v.ph, 0), V(g1, (last and 7 or 2.6) * (1 - 0.7 * k), g1)
		end })
		spray(g + V(0, 1, 0), last and 20 or 6, last and 42 or 28, last and 1.1 or 0.75)
		local color, mat = kit.stuff(g)
		Fx.chunks(g + V(0, 1, 0), color, last and (LOW and 7 or 14) or LOW and 2 or 4, last and 48 or 30, mat, last and 1.1 or 0.7)
		mark(g, r * 0.85, WATER, 0.4, 1.3)
		if last then
			local jet = { Forms.take("jet2", AQUA, NEON, 0), Forms.take("jet1", FOAM, NEON, 0) }
			Forms.act(0.5, jet, function(t, k)
				for q, h in ipairs(jet) do
					local w = (q == 1 and 6.5 or 3.8) * (1 - k) ^ 0.8
					Forms.put(h, CF(g) * ANG(0, t * 8 * (q == 1 and 1 or -1), 0), V(w, 13 * over(math.min(1, k * 2.2)) * (1 - 0.4 * k), w))
				end
			end)
			Forms.glint(g + V(0, 2.5, 0), 14, FOAM, 0.2)
			kit.light(g + V(0, 3, 0), AQUA, 48, 8, 0.45)
			for q = 1, LOW and 5 or 10 do
				local a = q * 2.4
				local o = V(math.cos(a), 0, math.sin(a))
				Forms.puff(g + o * r * 0.6, o * 20 + V(0, 6, 0), rng:NextNumber(2, 3.4), q % 2 == 0 and FOAM or hex("BFEFFF"), { life = 0.7, tr = 0.25 })
			end
		end
		local S = pics("splash_sheet", "shock_white")
		if S then
			S.emit(g + V(0, r * 0.8, 0), 1, "splash_sheet", { color = FOAM, size = r * (last and 3.2 or 2.6), from = 0.8, life = last and 0.55 or 0.38, glow = 0.3, z = 1 })
			if last then
				S.ground("shock_white", g, { r0 = r * 0.4, r1 = v.R, grow = 0.35, hold = 0.1, fade = 0.3, lift = 0.2, glow = 2 })
			end
		end
		Fx.addShake(last and 1.1 or 0.25 + 0.35 * v.i / v.n, g)
		Fx.heroSound(v.heroId, "h3", g, last and 0.75 or rng:NextNumber(0.92, 1.25))
		if last then
			if v.focus then
				Fx.stopUntil = os.clock() + 0.1
				Cine.impact(0.65)
				Cine.punch(-8)
			end
			task.delay(0.12, rainbow, v.center, v.R)
		end
	end

	local function stepDrops(dt)
		for i = #drops, 1, -1 do
			local v = drops[i]
			v.t += dt
			local s, rv, t = v.s, v.rv, v.t
			if t >= s.t then
				table.remove(drops, i)
				Forms.give(v.h)
				give("disc", v.shadow)
				land(v)
				continue
			end
			-- набухает снизу озера каплей, дрожит, срывается
			local born = ss(s.fall - 0.55, s.fall - 0.08, t)
			local d = rv * 2 * (0.12 + 0.88 * born)
			local y, long = v.top - d * 0.35 * born, 1 + 0.35 * born * (1 - born) * 4
			local shake = 0.12 * ss(s.fall - 0.25, s.fall, t)
			if t > s.fall then
				local k = (t - s.fall) / Shapes.Fall
				y += (v.g.Y + rv * 0.9 - y) * k * k
				long = 1 + 0.55 * k
				shake = 0
				if k > 0.15 and (not LOW or v.i == v.n) then
					v.drip = (v.drip or 0) - dt
					if v.drip <= 0 then
						v.drip = 0.035
						local h = Forms.take("needle", AQUA, NEON, 0)
						local p = V(v.g.X, y + d * 0.8, v.g.Z) + V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * rv * 0.6
						Forms.act(0.16, { h }, function(_, q)
							Forms.put(h, CF(p) * ANG(PI / 2, 0, 0), V(0.35 * (1 - q), 0.35 * (1 - q), d * 1.3))
						end)
					end
				end
			end
			if born <= 0 then
				Forms.put(v.h, HIDE, Vector3.one)
			else
				local w = t * 9 + v.ph
				Forms.put(v.h, CF(v.g.X + rng:NextNumber(-shake, shake), y, v.g.Z + rng:NextNumber(-shake, shake)) * ANG(0, t * 2 + v.ph, 0), V(d * (1 + 0.05 * math.sin(w)) / long ^ 0.5, d * long, d * (1 + 0.05 * math.cos(w)) / long ^ 0.5))
			end
			-- тень темнеет и растёт, пока шар падает
			local near = t > s.fall and (t - s.fall) / Shapes.Fall or 0
			local r = s.r * (0.45 + 0.4 * near)
			v.shadow.Size, v.shadow.CFrame = V(0.06, r * 2, r * 2), flatAt(v.g + V(0, 0.05, 0))
			v.shadow.Transparency = 1 - 0.3 * born - 0.35 * near
		end
	end

	---------------------------------------------------------------------------
	-- focus: свой удар или удар босса по нам
	function Storm.burst(shapes, kind, heroId, focus)
		if kind == "bubbles" then
			local s = shapes[math.ceil(#shapes / 2)]
			local sum = Vector3.zero
			for i, q in shapes do
				sum += ((q.b or q.a) - q.from)
				launch(q, i, heroId, i == #shapes)
			end
			stream(shapes, sum.Magnitude > 0.1 and sum.Unit or ((s.b or s.a) - s.from).Unit, focus)
		elseif kind == "cloud" then
			grumble(shapes, heroId, focus)
		else
			skyfall(shapes, heroId, focus)
		end
	end

	function Storm.step(dt)
		stepBubbles(dt)
		Thunder.step(dt)
		stepDrops(dt)
	end

	return Storm
end
