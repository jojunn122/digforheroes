-- РЕЗИНА BOZZO: Twin Spring Cannon (cannon) и Heel Quake (stomp).
-- Cannon: руки скрутились пружинами за спиной, он дрожит от натяжения, тишина, два огромных кулака вылетают, сплющиваются
-- о первый блок и продавливают линию до конца. Руки со щелчком возвращаются.
-- Stomp: нога уходит в небо, по земле растёт тень ступни, пятка падает, земля прогибается, как батут, плиты скачут кольцами.
-- Кулаки и ступня: сетка HaymakerMesh, пружины и батут: формы из FxRubberMesh. Цвет кожи берётся у скина игрока.
return function(Fx, Blade)
	local Rubber = {}
	local kit, Forms, Creature, Cine = Blade.kit, Fx.Forms, Fx.Creature, Fx.Cine
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local WHITE, CREAM, GOLD, FLAME, RED, INK = hex("FFFFFF"), hex("FFF3C4"), hex("FFC62E"), hex("FF7A1F"), hex("D8331A"), hex("3A1410")
	local LOW = kit.QUALITY < 1
	local UP, TAU, ss = Vector3.yAxis, math.pi * 2, Forms.ss
	local HAY = Creature.load("HaymakerMesh")
	local LAUNCH = 0.09 -- столько летят кулаки и падает пятка
	local acts = {}

	-- место сустава (в имитации у этих CFrame нет .Position)
	local function spot(cf)
		return cf * Vector3.zero
	end
	local function flat(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.1 and f.Unit or V(0, 0, -1)
	end
	local function tint(c, tone)
		for i, p in c.parts do
			local j = c.defs[i].joint
			if (j == "gloveL" or j == "gloveR" or j == "heel") and not c.dyed then
				p.Color = tone
			end
		end
		c.dyed = true
	end
	-- рука или нога: резина от a до b. spin: на сколько закручена, r: толщина
	local function limb(h, a, b, r, spin)
		if (b - a).Magnitude < 0.05 then
			b = a + V(0, 0, -0.05)
		end
		Forms.put(h, kit.look(a, (b - a).Unit) * ANG(0, 0, spin), V(r, r, (b - a).Magnitude))
	end

	local function drop(c)
		for _, a in c.arms do
			if a.h then
				Forms.give(a.h)
				a.h = nil
			end
			Creature.drop(a.fist)
			if not c.rig.dead then
				c.rig:hide(a.joint, false)
			end
		end
		c.arms = {}
		if c.shade then
			Forms.give(c.shade)
			c.shade = nil
		end
	end
	local function wear(a, name, tone)
		if a.form ~= name then
			if a.h then
				Forms.give(a.h)
			end
			a.form, a.h = name, Forms.take(name, tone, SMOOTH, 0)
		end
		return a.h
	end

	function Rubber.swing(rig, kind, shapes, wind, heroId, focus)
		for i = #acts, 1, -1 do
			if acts[i].rig == rig then
				drop(acts[i])
				table.remove(acts, i)
			end
		end
		local root = rig.frames.root
		if not root then
			return rig:castSkill()
		end
		local s = shapes[1]
		local c = { rig = rig, kind = kind, s = s, wind = wind, t = 0, arms = {}, k = rig.scale, heroId = heroId, focus = focus, d = s.b and (s.b - s.a).Unit or V(0, -1, 0) }
		c.tone = rig.bare and rig.tone and rig.tone() or hex("F2C49A")
		for _, side in kind == "cannon" and { -1, 1 } or { 1 } do
			local g = side < 0 and "gloveL" or "gloveR"
			local a = { side = side, joint = kind == "stomp" and "legR" or side < 0 and "armL" or "armR", glove = kind == "stomp" and "heel" or g }
			a.fist = Creature.new(HAY, kind == "stomp" and { heel = true, sandal = true } or { [g] = true, [side < 0 and "cuffL" or "cuffR"] = true })
			tint(a.fist, c.tone)
			rig:hide(a.joint, true)
			table.insert(c.arms, a)
		end
		if kind == "stomp" then
			local g = kit.ground(s.a + V(0, 3, 0)) or s.a
			c.face = flat(g - spot(root))
			-- удар под себя: ступня падает чуть впереди, героя не закрывает
			local near = V(g.X - spot(root).X, 0, g.Z - spot(root).Z).Magnitude
			c.g = g + c.face * math.max(0, s.r * 0.85 - near)
			c.shade = Forms.take("sole1", hex("120A08"), SMOOTH, 0.55)
			Forms.put(c.shade, CF(g), V(0.1, 0.05, 0.1))
		end
		if rig.crewOn then
			rig:dance(kind, wind, s.b and s.b - s.a or nil)
		else
			rig:castSkill()
		end
		-- пыль из-под ног: он упёрся
		local foot = kit.ground(spot(root)) or spot(root)
		for i = 1, LOW and 3 or 6 do
			local a = i / (LOW and 3 or 6) * TAU
			Forms.puff(foot + V(math.cos(a), 0.4, math.sin(a)) * 1.4 * c.k, V(math.cos(a), 0, math.sin(a)) * 9, 1.6 * c.k, hex("D9C39A"), { life = 0.5, wait = wind * 0.35 })
		end
		if focus then
			Cine.dim(0.35, 0.45)
		end
		Fx.sound("stretch")
		table.insert(acts, c)
	end

	-- комиксная вспышка удара: рваная звезда в три слоя. face: куда смотрит удар
	local function pow(at, face, size, life, wait)
		local list = { Forms.take("pow2", FLAME, SMOOTH, 0), Forms.take("pow1", GOLD, NEON, 0), Forms.take("pow2", WHITE, NEON, 0) }
		for _, h in ipairs(list) do
			Forms.put(h, CF(0, 1e4, 0), Vector3.one)
		end
		local turn = rng:NextNumber(0, TAU)
		Forms.act(life, list, function(_, q)
			local grow = Forms.over(math.min(1, q * 3.4)) * (1 - ss(0.62, 1, q))
			for i, h in ipairs(list) do
				local z = size * (1.12 - i * 0.24) * grow + 0.05
				Forms.put(h, kit.look(at + face * (i * -0.35), face) * ANG(0, 0, turn + i * 0.5 + q * 0.25), V(z, z, size * 0.5))
			end
		end, wait)
	end
	-- смятый воздух: кольцо пара вокруг линии удара раздувается и рвётся
	local function hoop(at, face, r0, r1, life, color, wait)
		local h = Forms.take("hoop1", color, NEON, 0.05)
		Forms.put(h, CF(0, 1e4, 0), Vector3.one)
		local turn = rng:NextNumber(0, TAU)
		Forms.act(life, { h }, function(_, q)
			local r = r0 + (r1 - r0) * (1 - (1 - q) ^ 3)
			Forms.put(h, kit.look(at + face * q * 2, face) * ANG(0, 0, turn + q), V(r, r, r * 0.55 * (1 - q) + 0.05))
		end, wait)
	end
	Rubber.pow, Rubber.hoop = pow, hoop

	---------------------------------------------------------------------------
	-- TWIN SPRING CANNON
	local function cannonHit(c)
		local s, d, r = c.s, c.d, c.s.r
		local from = c.rig.frames.root and spot(c.rig.frames.root) + V(0, 2.4 * c.k, 0) or s.a
		-- кулаки сперва упёрлись в первый живой блок, потом продавили линию
		c.stop = kit.reach(from, s.b)
		pow(c.stop, d, r * 1.75, 0.2)
		Forms.glint(c.stop - d * 1.5, r * 3.4, WHITE, 0.16)
		if c.focus then
			Fx.stopUntil = os.clock() + 0.08
			Cine.impact(0.6)
			Cine.punch(-6)
		end
		Fx.addShake(0.7, c.stop)
		kit.light(c.stop, GOLD, 40, 6, 0.35)
	end
	local function cannonEnd(c)
		local s, d, r, k = c.s, c.d, c.s.r, c.k
		local from = c.rig.frames.root and spot(c.rig.frames.root) + V(0, 2.4 * k, 0) or s.a
		local at = kit.reach(from, s.b)
		c.stop = at
		local len = (at - from).Magnitude
		-- воздух смят волнами вдоль всей линии
		for i = 1, LOW and 3 or 5 do
			local u = 0.2 + 0.8 * i / (LOW and 3 or 5)
			hoop(from + d * len * u, d, r * 0.5, r * (0.8 + 0.75 * u), 0.3 + 0.06 * i, i % 2 == 0 and CREAM or WHITE, i * 0.02)
		end
		Forms.blow("cry", { core = WHITE, color = CREAM, edge = GOLD, edgeTr = 0.1, life = 0.34, at = function(q)
			local w = r * (0.7 + 1.3 * (1 - (1 - q) ^ 2.5))
			return kit.look(at - d * r * 0.9, d), V(w, w, r * (1.5 - 0.6 * q))
		end })
		local g = kit.ground(at + V(0, 2, 0))
		local wall = not g or (g - at).Magnitude > 4 or d.Y > -0.5
		local color, mat = kit.stuff(g or at)
		-- вторая волна: камни назад из пробоины, звезда крупнее
		pow(at, d, r * 2.3, 0.42, 0.03)
		-- из пробоины назад бьёт веер крошева
		Fx.Wind.blast({ at = at, r = r * 0.95, high = 1.1, soil = color:Lerp(hex("8A6E48"), 0.5), pale = hex("E4D2AC"), life = 1, haze = 0.6, turn = kit.look(Vector3.zero, -d) * ANG(-math.pi / 2, 0, 0) })
		for i = 1, LOW and 5 or 11 do
			local a = i * 2.4
			local o = (kit.look(at, d) * ANG(0, 0, a)).UpVector
			Forms.puff(at + o * r * 0.7 - d, o * 24 - d * 9, rng:NextNumber(2.4, 4), i % 3 == 0 and hex("B79A6C") or hex("E4D2AC"), { life = rng:NextNumber(0.55, 0.9), tr = 0.05, up = 3 })
			if i % 2 == 0 then
				Forms.fling("slab" .. i // 2 % 2 + 1, at + o * r * 0.5, o * 30 - d * 26 + V(0, 22, 0), rng:NextNumber(1.3, 2.2), color, { mat = mat, life = 0.85, floor = (g or at).Y + 0.3 })
			end
		end
		Fx.chunks(at - d, color, LOW and 6 or 16, 46, mat, 1.2)
		-- след: костяшки двух кулаков
		if wall then
			local h = Forms.take("knuckle1", INK, SMOOTH, 0.15)
			Forms.act(1.1, { h }, function(_, q)
				Forms.put(h, kit.look(at - d * 0.2, d) * ANG(math.pi / 2, 0, 0), V(r * 0.8, 0.5 * (1 - ss(0.6, 1, q)), r * 0.8))
			end)
		else
			local turn = ANG(0, math.atan2(-c.d.X, -c.d.Z), 0)
			Forms.stay("knuckle1", g + V(0, 0.05, 0), turn, V(r * 0.95, 0.2, r * 0.95), INK, 2.4, { tr = 0.2 })
			Forms.cracks(g, 7, r * 1.7, 2, INK)
		end
		Fx.addShake(0.95, at)
		if c.focus then
			Fx.stopUntil = os.clock() + 0.05
			Cine.punch(-5)
		end
		Fx.sound("heavy")
	end

	local SNAP = 0.36 -- столько руки летят домой
	local function stepCannon(c, root)
		local t, w, k = c.t, c.wind, c.k
		local d, rig = c.d, c.rig
		local hold = w + 0.34
		if t >= hold + SNAP then
			local home = spot(root) + V(0, 2.4 * k, 0)
			hoop(home, d, 0.6 * k, 2.4 * k, 0.22, WHITE)
			return true
		end
		if c.fired and not c.ended and t >= w + 0.1 then
			c.ended = true
			cannonEnd(c)
		end
		local cf = kit.look(spot(root), d)
		local side = math.abs(d.Y) > 0.95 and root.RightVector or cf.RightVector
		if side:Dot(root.RightVector) < 0 then
			side = -side
		end
		local over = d:Cross(side)
		if over.Y < 0 then
			over = -over
		end
		for _, a in c.arms do
			local joint = rig.frames[a.joint]
			local base = spot(joint)
			local rest = base + d * 1.4 * k
			local back = base - d * 5.6 * k + side * a.side * 1.9 * k + over * 1.5 * k
			-- два кулака закрывают всю линию
			local far = side * a.side * c.s.r * 0.52
			local at, big, spin, r = rest, 0.5, 0, 0.36 * k
			local squash = 1
			if t < w - LAUNCH then
				-- натянул: сначала рывком, потом по капле, и дрожит
				local q = t / (w - LAUNCH)
				local pull = 1 - (1 - math.min(1, q * 1.25)) ^ 2.4
				at = rest:Lerp(back, pull)
				local shake = 0.16 * k * ss(0.45, 1, q)
				at += side * math.sin(t * 95 + a.side) * shake + over * math.cos(t * 83) * shake
				big = 0.5 + 0.55 * pull
				spin = pull * 13 * a.side
				r = (0.46 + 0.3 * pull) * k
				limb(wear(a, "coil2", c.tone), base, at, r, spin)
				squash = 1 + 0.12 * math.sin(t * 40) * ss(0.4, 1, q)
			elseif t < w then
				local q = ((t - w + LAUNCH) / LAUNCH) ^ 1.6
				at = back:Lerp(c.s.b + far, q)
				big = 1.05 + 0.6 * q
				squash = 1.55 -- вытянулся в полёте
				spin = (13 - 26 * q) * a.side
				limb(wear(a, "twist1", c.tone), base, at, 0.42 * k, spin)
			elseif t < hold then
				local q = t - w
				at = (c.stop or c.s.b) + far
				-- сплющился о блок, потом раздулся ещё раз в конце линии
				local flatK = q < 0.1 and ss(0, 0.05, q) or 1 - ss(0.1, 0.2, q) * 0.75
				local grow = math.min(1.1, (at - base).Magnitude / 30) -- вдали кулак больше, чтобы удар было видно
				big = 1.65 + (q < 0.1 and 0.2 or 0.2 + (0.4 + grow) * math.sin(math.min(1, (q - 0.1) / 0.24) * math.pi))
				squash = 1 - 0.42 * flatK
				at -= d * big * squash * k * 0.7
				limb(wear(a, "twist1", c.tone), base, at, 0.4 * k, -13 * a.side + q * 6)
			else
				local q = (t - hold) / SNAP
				at = ((c.stop or c.s.b) + far):Lerp(rest, q ^ 2.2)
				local wave = math.sin(q * math.pi) * (1 - q * 0.5)
				at += side * math.sin(t * 34) * 1.3 * wave * k + over * wave * 1.5 * k
				big = 1.65 - 1.15 * q ^ 0.7
				squash = 1 + 0.4 * wave
				limb(wear(a, "coil1", c.tone), base, at, (0.4 + 0.75 * wave) * k, t * 20 * a.side)
			end
			local thick = 1 / math.sqrt(squash)
			local size = V(big * thick, big * thick, big * squash) * k
			local J = kit.look(at, d) * ANG(0, 0, -a.side * 0.5 * (t < w and 1 or 0.4))
			Creature.pose(a.fist, { [a.glove] = J, [a.side < 0 and "cuffL" or "cuffR"] = J }, function()
				return size
			end)
		end
	end

	---------------------------------------------------------------------------
	-- HEEL QUAKE
	local BOUNCE = 0.32
	local function stompHit(c)
		local s, r, k = c.s, c.s.r, c.k
		local g = c.g
		local color, mat = kit.stuff(g)
		c.color = color
		if c.shade then
			Forms.give(c.shade)
			c.shade = nil
		end
		Forms.glint(g + V(0, 2.5, 0), r * 2.2, WHITE, 0.15)
		Forms.blow("surge", { core = WHITE, color = GOLD, edge = FLAME, edgeTr = 0, life = 0.36, at = function(q)
			local w = r * (0.35 + 1.0 * (1 - (1 - q) ^ 3))
			return CF(g + V(0, 0.2, 0)), V(w, 5.5 * (1 - 0.7 * q), w)
		end })
		Fx.chunks(g + V(0, 1, 0), color, LOW and 6 or 16, 50, mat, 1.3)
		kit.light(g + V(0, 4, 0), GOLD, 50, 6, 0.4)
		Fx.addShake(1.1, g)
		if c.focus then
			Fx.stopUntil = os.clock() + 0.1
			Cine.impact(0.7)
			Cine.punch(-9)
		end
		-- батут: земля под ступнёй колеблется, как резина
		local skin = { Forms.take("ripple1", color:Lerp(WHITE, 0.12), mat, 0), Forms.take("ripple2", color:Lerp(WHITE, 0.12), mat, 0) }
		for _, h in ipairs(skin) do
			Forms.put(h, CF(0, 1e4, 0), Vector3.one)
		end
		Forms.act(0.85, skin, function(t, q)
			local y = kit.ground(V(g.X, g.Y + 3, g.Z)) or g
			local swing = math.cos(t * 21) * math.exp(-t * 2.6)
			local w = r * (0.75 + 0.35 * Forms.over(math.min(1, t * 5))) * (1 - ss(0.75, 1, q))
			local high = (y.Y < g.Y - 2 and 0.8 or 2) * math.abs(swing) + 0.06 -- в яме волны ниже
			local at = CF(V(g.X, math.max(y.Y, g.Y - 5) + 0.25, g.Z))
			Forms.put(skin[1], swing < 0 and at or CF(0, 1e4, 0), V(w, high, w))
			Forms.put(skin[2], swing < 0 and CF(0, 1e4, 0) or at, V(w, high, w))
		end)
		-- плиты скачут кольцами: ближнее, среднее, дальнее
		task.delay(0.05, function()
			for ringN = 1, 3 do
				local n = (LOW and { 4, 5, 7 } or { 6, 10, 15 })[ringN]
				local far = r * (0.42 + 0.36 * ringN)
				for i = 1, n do
					local a = (i + ringN * 0.5) / n * TAU + rng:NextNumber(-0.1, 0.1)
					local at = kit.ground(g + V(math.cos(a) * far, 6, math.sin(a) * far), 16)
					if at then
						local tint2, mat2 = kit.stuff(at)
						local h = Forms.take("slab" .. i % 2 + 1, tint2:Lerp(WHITE, rng:NextNumber(0, 0.15)), mat2, 0)
						local size, high = rng:NextNumber(2.2, 3.4) * (r / 9), rng:NextNumber(3.5, 5.5) * (1.25 - 0.2 * ringN)
						local tip, turn = rng:NextNumber(0.4, 0.9), rng:NextNumber(0, TAU)
						Forms.put(h, CF(0, 1e4, 0), Vector3.one)
						Forms.act(0.95, { h }, function(t, q)
							-- два прыжка, второй ниже
							local u = t / 0.56
							local y = u < 1 and 4 * u * (1 - u) * high or 4 * math.max(0, (u - 1) / 0.5) * math.max(0, 1 - (u - 1) / 0.5) * high * 0.25
							local z = size * (1 - ss(0.82, 1, q))
							Forms.put(h, CF(at + V(0, y + 0.1, 0)) * ANG(0, -a, 0) * ANG(0, 0, -tip * math.sin(math.min(1, u) * math.pi)) * ANG(0, turn, 0), V(z, z * 0.8, z))
						end, (ringN - 1) * 0.075)
						if i % 2 == 0 then
							Forms.puff(at + V(0, 0.4, 0), V(math.cos(a) * 14, 6, math.sin(a) * 14), rng:NextNumber(2.2, 3.6), i % 4 == 0 and hex("B79A6C") or hex("E4D2AC"), { life = 0.8, up = 3, tr = 0.05, wait = (ringN - 1) * 0.075 })
						end
					end
				end
			end
		end)
		-- вторая волна: резина выпрямилась и подбросила всё
		task.delay(0.17, function()
			local y = kit.ground(V(g.X, g.Y + 2, g.Z)) or g
			local deep = y.Y < g.Y - 2 -- пробил яму: камера уже в ней, волна идёт по дну
			Forms.blow("surge", { core = CREAM, color = FLAME, edge = RED, edgeTr = 0, life = 0.55, at = function(q)
				local w = r * (0.6 + 1.25 * (1 - (1 - q) ^ 2.6)) * (deep and 0.6 or 1)
				return CF(V(y.X, (deep and y.Y or g.Y) + 0.3, y.Z)), V(w, 4.4 * (1 - 0.75 * q), w)
			end })
			hoop(g + V(0, 3, 0), UP, r * 0.5, r * 1.5, 0.45, CREAM)
			Fx.chunks(y + V(0, 1, 0), color, LOW and 5 or 14, 66, mat, 1.5)
			local S = Fx.Sprites
			if S and S.ready({ "shock_white" }) then
				S.ground("shock_white", y, { r0 = r * 0.4, r1 = r * 1.9, grow = 0.4, hold = 0.05, fade = 0.3, lift = 0.2, glow = 1.5 })
			end
			-- след: вмятина от сандалии и трещины
			local rot = ANG(0, math.atan2(-c.face.X, -c.face.Z), 0)
			Forms.stay("sole1", y + V(0, 0.08, 0), rot, V(r * 0.95, 0.2, r * 0.7), INK, 2.6, { tr = 0.25 })
			Forms.cracks(y, 9, r * 1.25, 2.2, INK)
			Fx.addShake(0.6, y)
			if c.focus then
				Cine.punch(5)
			end
		end)
	end

	local function stepStomp(c, root)
		local t, w, k, r = c.t, c.wind, c.k, c.s.r
		local a = c.arms[1]
		local hip = spot(c.rig.frames[a.joint])
		local face, g = c.face, c.g
		local huge = r * 0.36 -- ступня длиной почти в круг удара
		local sky = g:Lerp(V(hip.X, g.Y, hip.Z), 0.25) + V(0, 17 * k + r * 0.4, 0)
		local rest = hip - V(0, 2.5 * k, 0)
		local at, big, squash, tilt = rest, 0.4 * k, 1, 0
		local form, fat = "twist1", 0.4 * k
		local hold = w + 0.3
		if t >= hold + BOUNCE then
			return true
		end
		if t < w - LAUNCH then
			local q = t / (w - LAUNCH)
			local up = 1 - (1 - math.min(1, q * 1.2)) ^ 2.2
			at = rest:Lerp(sky, up) + face * math.sin(up * math.pi) * 4 * k
			-- наверху раздувается рывками, как шар
			big = 0.4 * k + (huge * 0.85 - 0.4 * k) * ss(0.25, 0.9, q) * (1 + 0.1 * math.sin(t * 42) * (1 - q))
			tilt = 0.7 * (1 - q)
			fat = (0.42 + 0.5 * up) * k
			form = up > 0.55 and "coil1" or "twist1"
			local z = 0.25 + 0.75 * ss(0.15, 1, q)
			Forms.put(c.shade, CF(g + V(0, 0.14, 0)) * ANG(0, math.atan2(-face.X, -face.Z), 0), V(r * 1.05 * z, 0.06, r * 0.8 * z))
			Forms.fade(c.shade, 0.75 - 0.45 * q)
		elseif t < w then
			local q = ((t - w + LAUNCH) / LAUNCH) ^ 1.7
			at = sky:Lerp(g, q)
			big, squash, fat = huge * (0.85 + 0.15 * q), 1.35, 0.5 * k
			tilt = 0.35 * (1 - q)
		elseif t < hold then
			-- сплющилась и качается вместе с батутом
			local q = t - w
			local y = kit.ground(V(g.X, g.Y + 1, g.Z)) or g
			c.low = (c.low or g.Y) + (math.max(y.Y, g.Y - 5) - (c.low or g.Y)) * math.min(1, q * 6)
			at = V(g.X, c.low, g.Z) + V(0, 0.8 * math.abs(math.sin(q * 11)) * ss(0.05, 0.15, q), 0)
			squash = 1 - 0.45 * math.cos(q * 21) * math.exp(-q * 7)
			big, fat = huge * 1.05, 0.5 * k
		else
			local q = (t - hold) / BOUNCE
			local from = V(g.X, c.low or g.Y, g.Z)
			local wave = math.sin(q * math.pi)
			at = from:Lerp(rest, q ^ 1.7) + V(0, 4.5 * wave * k, 0) + face:Cross(UP) * math.sin(t * 34) * 0.9 * wave * k
			big = huge + (0.4 * k - huge) * q ^ 0.6
			squash = 1 + 0.3 * wave
			form, fat = "coil1", (0.5 + 0.8 * wave) * k
		end
		local wide = 1 / math.sqrt(squash)
		local J = CFrame.lookAt(at, at + face) * ANG(tilt, 0, 0)
		local size = V(big * wide, big * squash, big * wide)
		local ankle = (J * CF(0, 2.5 * size.Y, 0.95 * size.Z)).Position
		limb(wear(a, form, c.tone), hip, ankle, math.min(fat, 0.5 * big + 0.3), t * 9)
		Creature.pose(a.fist, { heel = J, sandal = J }, function()
			return size
		end)
	end

	function Rubber.burst(shapes, kind, heroId, focus)
		local c
		for _, x in acts do
			if x.kind == kind and not x.fired and x.s.a == shapes[1].a and x.t > x.wind - 0.3 then
				c = x
			end
		end
		if not c then
			-- замаха не было видно: только сам удар
			local s = shapes[1]
			c = { rig = { frames = {} }, s = s, k = 1, arms = {}, focus = focus, face = V(0, 0, -1), g = kit.ground(s.a + V(0, 3, 0)) or s.a, d = s.b and (s.b - s.a).Unit or V(0, -1, 0) }
			if kind == "cannon" then
				cannonHit(c)
				task.delay(0.1, cannonEnd, c)
			else
				stompHit(c)
			end
			return
		end
		c.fired, c.focus = true, focus
		c.t = math.max(c.t, c.wind)
		if kind == "cannon" then
			cannonHit(c)
		else
			stompHit(c)
		end
	end

	function Rubber.step(dt)
		for i = #acts, 1, -1 do
			local c = acts[i]
			c.t += dt
			-- удар ещё не пришёл: кулаки ждут у цели, а не уходят домой
			if not c.fired and c.t > c.wind and c.t < c.wind + 0.4 then
				c.t = math.min(c.t, c.wind + 0.02)
				c.late = (c.late or 0) + dt
			end
			local root = c.rig.frames.root
			if c.rig.dead or not root or (c.late or 0) > 0.5 or (c.kind == "cannon" and stepCannon or stepStomp)(c, root) then
				drop(c)
				table.remove(acts, i)
			end
		end
	end

	return Rubber
end
