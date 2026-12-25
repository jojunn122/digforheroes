-- ДЕМОН ИЗ ФОНАРЯ (Lantern Wail): рогатый дух по пояс, раза в 4 выше героя.
-- Вырастает из фонаря, вдыхает, кричит волнами и втягивается обратно. Всё движение считается от времени t.
return function(Fx, part, kit)
	local Demon = {}
	local rng = Random.new()
	local hex, rad = Color3.fromHex, math.rad
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local BONE, SOUL, DEEP, WHITE, DARK = hex("BFFBF2"), hex("2CE6CF"), hex("0F6E7A"), hex("FFFFFF"), hex("062A30")
	local SMOOTH = Enum.Material.SmoothPlastic
	local LOW = kit.QUALITY < 1
	local MANE = 9
	local FULL = 1 -- столько демонов рисуем целиком, остальных без мелочей

	-- детали: { сустав, размер, место в суставе, цвет, прозрачность, материал, wedge, мелочь }
	-- лицо смотрит в -Z, рост около 22 стадов
	local BUILD = {}
	local function add(joint, size, offset, color, tr, o)
		o = o or {}
		table.insert(BUILD, { joint = joint, size = size, off = offset, color = color, tr = tr, mat = o.mat, wedge = o.wedge, ball = o.ball, extra = o.extra })
	end
	-- тело сужается книзу в дым
	add("body", V(7.4, 4.6, 4.2), CF(0, 7.4, 0), DEEP, 0.42, { mat = SMOOTH })
	add("body", V(5.2, 4, 3.2), CF(0, 3.6, 0), DEEP, 0.5, { mat = SMOOTH })
	add("body", V(3.4, 3.6, 2.4), CF(0, 0.4, 0), SOUL, 0.65)
	add("body", V(1.6, 3, 1.4), CF(0, -2, 0), SOUL, 0.72)
	add("body", V(4.4, 3, 2.4), CF(0, 7.2, 0), SOUL, 0.5) -- свет внутри груди
	add("body", V(0.5, 4, 0.4), CF(0, 7, -2.2), BONE, 0.25, { extra = true })
	for _, x in { -1, 1 } do
		for i = 0, 2 do
			add("body", V(3, 0.5, 0.5), CF(x * 1.7, 8.6 - i * 1.4, -2.2) * ANG(0, rad(x * -10), rad(x * 14)), BONE, 0.3, { extra = true })
		end
		add("body", V(3.6, 3.6, 3.6), CF(x * 4.3, 9, 0), DEEP, 0.35, { mat = SMOOTH, ball = true })
		add("body", V(1.4, 3, 1.4), CF(x * 4.8, 10.6, 0.2) * ANG(0, 0, rad(x * -28)), BONE, 0.3, { wedge = true, extra = true })
	end
	-- рогатый череп
	add("head", V(4.4, 3.2, 4.2), CF(0, 1.7, 0), BONE, 0.2, { mat = SMOOTH })
	add("head", V(3, 1.5, 1.6), CF(0, 0.2, -1.9), BONE, 0.2, { mat = SMOOTH })
	add("head", V(2.6, 1.4, 1.6), CF(0, -0.8, -0.9), SOUL, 0.1) -- свет в пасти
	add("head", V(0.7, 0.8, 0.3), CF(0, 0.55, -2.7), DARK, 0.1, { mat = SMOOTH })
	for _, x in { -1, 1 } do
		-- хмурые брови, под ними горят глаза
		add("head", V(1.5, 1.3, 0.3), CF(x * 1.1, 1.45, -2.05), DARK, 0.1, { mat = SMOOTH })
		add("head", V(1.1, 0.5, 0.3), CF(x * 1.1, 1.35, -2.25) * ANG(0, 0, rad(x * 18)), WHITE, 0)
		add("head", V(2.2, 0.6, 0.9), CF(x * 1.15, 2.2, -2.2) * ANG(0, 0, rad(x * 18)), BONE, 0.1, { mat = SMOOTH })
		-- рог: три куска, загибается вверх
		local at = CF(x * 1.9, 2.8, 0.2) * ANG(0, 0, rad(x * -70))
		for i, o in { { 2.6, 1.2 }, { 2.4, 0.95 }, { 2.6, 0.7 } } do
			add("head", V(o[2], o[1], o[2]), at * CF(0, o[1] / 2, 0), i == 3 and WHITE or BONE, 0.12, { wedge = i == 3 })
			at = at * CF(0, o[1] * 0.92, 0) * ANG(rad(8), 0, rad(x * 34))
		end
	end
	for i = -2, 2 do
		add("head", V(0.45, i % 2 == 0 and 1.1 or 0.7, 0.45), CF(i * 0.62, -0.85, -2.4) * ANG(0, 0, math.pi), WHITE, 0.05, { wedge = true })
	end
	add("jaw", V(2.9, 0.8, 3.2), CF(0, -0.8, -1.6), BONE, 0.2, { mat = SMOOTH })
	for _, x in { -1.1, -0.4, 0.4, 1.1 } do
		add("jaw", V(0.4, 0.9, 0.4), CF(x, 0, -2.8), WHITE, 0.05, { wedge = true })
	end
	-- грива из дыма: каждый клок качается сам
	for i = 1, MANE do
		add("mane" .. i, V(1.9, 6, 1), CF(0, 3, 0), i % 2 == 0 and SOUL or DEEP, 0.5, { wedge = true, mat = i % 2 == 1 and SMOOTH or nil, extra = i % 2 == 0 })
	end
	-- длинные руки с когтями
	for _, n in { "L", "R" } do
		add("arm" .. n, V(1.8, 5.8, 1.8), CF(0, -2.8, 0), DEEP, 0.45, { mat = SMOOTH })
		add("fore" .. n, V(1.4, 5.8, 1.4), CF(0, -2.8, 0), SOUL, 0.5)
		add("hand" .. n, V(2.4, 1.6, 1.1), CF(0, -0.7, 0), BONE, 0.25, { mat = SMOOTH })
		for i = -1, 2 do
			add("hand" .. n, V(0.45, 2.8, 0.6), CF((i - 0.5) * 0.7, -2.7, -0.2) * ANG(0, 0, math.pi), WHITE, 0.08, { wedge = true })
		end
	end

	local list = {}

	-- плавный переход от 0 к 1 между a и b
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * k * (k * (k * 6 - 15) + 10)
	end

	local function drop(d)
		for _, p in d.parts do
			p:Destroy()
		end
		for _, o in d.orbs do
			o:Destroy()
		end
	end

	function Demon.summon(rig, shapes, wind)
		for i = #list, 1, -1 do
			if list[i].rig == rig then
				drop(list[i])
				table.remove(list, i)
			end
		end
		local s = shapes[1]
		local stand = rig.frames.root
		local dir = s.d or stand and stand.LookVector or V(0, 0, -1)
		local feet = stand and stand.Position or s.a - V(0, 3, 0)
		local size = math.min(rig.scale, 1.6)
		-- в узкой шахте над головой мало места: демон там меньше
		size *= math.clamp(kit.room(s.a, 26 * size) / (24 * size), 0.5, 1)
		local d = {
			rig = rig, wind = wind, t = 0, size = size, shapes = shapes, parts = {}, defs = {}, orbs = {}, seed = rng:NextNumber(0, 9),
			stop = wind + shapes[#shapes].t + 0.4, at = CFrame.lookAt(feet, feet + dir) * CF(0, 1.5 * size, 4.2 * size),
		}
		local lite = LOW or #list >= FULL
		for _, b in BUILD do
			if not (lite and b.extra) then
				local p = part(b.size * 0.05, CF(s.a), b.color, 1, b.ball and Enum.PartType.Ball or nil, b.mat, b.wedge and "WedgePart" or nil)
				if not b.ball and not b.wedge then
					Fx.soft(p)
				end
				table.insert(d.parts, p)
				table.insert(d.defs, b)
			end
		end
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = SOUL, math.min(Fx.LAMP_FAR, 34 * size), 0
		l.Parent = d.parts[1]
		d.light = l
		-- дым: из груди и со спины
		d.smoke = {
			kit.emitter(d.parts[3], { texture = kit.PUFF, color = SOUL, color2 = DEEP, size = 2.4 * size, size2 = 5 * size, tr = 0.7, life = 1, speed = 4, rate = 26, up = 5 }),
			kit.emitter(d.parts[1], { color = BONE, color2 = SOUL, size = 0.7 * size, life = 0.9, speed = 8, rate = 30, up = 6 }),
		}
		-- струйки дыма, которые спиралью вытекают из фонаря
		for i = 1, 3 do
			local o = part(Vector3.one * 0.1, CF(s.a), SOUL, 1)
			kit.trail(o, V(0, 0.45 * size, 0), V(0, -0.45 * size, 0), BONE, SOUL, 0.4, 0.3)
			kit.emitter(o, { texture = kit.PUFF, color = SOUL, size = 0.8 * size, size2 = 1.8 * size, tr = 0.6, life = 0.5, speed = 1, rate = 22 })
			d.orbs[i] = o
		end
		table.insert(list, d)
	end

	-- где стоят суставы. b: вдох, c: крик, n: дрожь
	local function joints(d, base, k, b, c, n)
		local t = d.t + d.seed
		local J = {}
		local sway = math.sin(t * 2.2) * 0.04
		J.body = base * ANG(0.16 * b - 0.42 * c + n, n, sway) * CF(0, (0.5 * b + math.sin(t * 2) * 0.15) * k, 0)
		J.head = J.body * CF(0, 11.2 * k, -0.6 * k) * ANG(0.3 * b - 0.02 * c + n * 2, 0, -sway * 2 + n)
		J.jaw = J.head * CF(0, -0.5 * k, 0.4 * k) * ANG(-0.08 - 0.12 * b - 0.75 * c + n, 0, 0)
		for i = 1, MANE do
			local side = (i - (MANE + 1) / 2) / ((MANE - 1) / 2)
			-- в крике гриву сдувает назад
			local wave = math.sin(t * 3.4 + i * 1.3) * 0.14
			J["mane" .. i] = J.head * CF(side * 2 * k, (2.6 - math.abs(side) * 2.2) * k, 1.5 * k) * ANG(0.75 + 0.45 * c + wave, 0, -side * 1.35 + wave * 0.6)
		end
		for name, x in { L = -1, R = 1 } do
			local idle = math.sin(t * 1.8 + x) * 0.06
			J["arm" .. name] = J.body * CF(x * 4.9 * k, 9 * k, 0) * ANG(0.25 - 0.55 * b + 0.75 * c + idle, 0, x * (0.3 + 0.25 * b + 0.6 * c))
			J["fore" .. name] = J["arm" .. name] * CF(0, -5.5 * k, 0) * ANG(0.5 + 0.5 * b + 0.35 * c + n * 2, 0, x * (-0.15 + 0.3 * c))
			J["hand" .. name] = J["fore" .. name] * CF(0, -5.5 * k, 0) * ANG(0.2 - 0.6 * c + idle * 2, x * 0.4, 0)
		end
		return J
	end

	function Demon.step(dt)
		for i = #list, 1, -1 do
			local d = list[i]
			d.t += dt
			local t, W = d.t, d.wind
			if d.rig.dead then
				d.stop = math.min(d.stop, t)
			end
			if t > d.stop + 0.6 then
				drop(d)
				table.remove(list, i)
				continue
			end
			local lantern = d.rig.frames.lantern
			local from = lantern and (lantern * CF(0, -0.55 * d.rig.scale, 0)).Position or d.at.Position
			local melt = ss(d.stop, d.stop + 0.55, t)
			local grow = ss(W * 0.2, W * 0.92, t) * (1 - melt)
			local k = d.size * (0.04 + 0.96 * grow)
			local breath = ss(W * 0.6, W * 0.95, t) * (1 - ss(W - 0.04, W + 0.1, t))
			local cry = ss(W - 0.04, W + 0.14, t) * (1 - ss(d.stop - 0.15, d.stop + 0.15, t))
			-- дрожь растёт с каждой волной
			local power = 0
			for n, s in d.shapes do
				if t > W + s.t - 0.2 then
					power = n
				end
			end
			local n = math.sin(t * 75) * 0.008 * power * cry
			-- тело перетекает между фонарём и местом за спиной
			local spot = d.at.Position
			local pos = from:Lerp(spot, grow) + V(0, math.sin(grow * math.pi) * 2 * d.size, 0)
			local J = joints(d, CF(pos) * d.at.Rotation * ANG(0, (1 - grow) * 2.2, 0), k, breath, cry, n)
			local shown = math.min(1, grow * 1.25)
			local cfs = {}
			for j, p in d.parts do
				local b = d.defs[j]
				if d.k ~= k then
					p.Size = b.size * k
				end
				cfs[j] = J[b.joint] * CF(b.off.Position * k) * b.off.Rotation
				p.Transparency = 1 - (1 - b.tr) * shown
			end
			d.k = k
			workspace:BulkMoveTo(d.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			d.light.Brightness = Fx.lux(shown * (2 + 3 * cry))
			for _, e in d.smoke do
				e.Enabled = grow > 0.3 and melt == 0
			end
			-- спираль: вверх на замахе, обратно в фонарь в конце
			local flow = melt > 0 and 1 - melt or math.min(1, t / (W * 0.95))
			local on = t < W or melt > 0
			for q, o in d.orbs do
				local a = t * 9 + q * 2.1
				local r = math.sin(flow * math.pi) * 3.4 * d.size
				o.CFrame = CF(from:Lerp(spot + V(0, 7 * d.size, 0), flow) + V(math.cos(a) * r, 0, math.sin(a) * r))
				for _, e in o:GetChildren() do
					if e:IsA("Trail") or e:IsA("ParticleEmitter") then
						e.Enabled = on
					end
				end
			end
		end
	end

	return Demon
end
