-- ДУХ ИЗ ФОНАРЯ (Lantern Wail): рогатый скелет в рваном саване, внутри холодный огонь. Модель: Shared/WraithMesh (assets/models/wraith).
-- Вытекает из фонаря дымом, заглядывает в лицо, вдыхает всё вокруг, кричит три раза (каждый раз в другую сторону и сильнее)
-- и упирается, когда фонарь тянет его обратно. Хвостом он всё время привязан к фонарю. Всё движение считается от времени t.
-- Mesh API выключен: тот же дух из брусков (Data.simple).
return function(Fx, part, kit)
	local Demon = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local MeshKit, Data = require(Shared.MeshKit), require(Shared.WraithMesh)
	local Forms = Fx.Forms
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local PI = math.pi
	local SOUL, DEEP, WHITE, SMOKE, PALE = hex("22F0D0"), hex("0B3A46"), hex("FFFFFF"), hex("2C7F8C"), hex("BFFFF2")
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local FINISH = { matte = SMOOTH, eye = NEON, gem = NEON }
	local LOW = kit.QUALITY < 1
	local KIT = "WraithMesh"
	local SKIP = { ragP = true, ragQ = true } -- без этих клочьев обходится телефон и второй дух сразу
	-- столько стадов в одной единице модели: от пояса до концов рогов около 16
	local UNIT = 2.75
	local HEAD = 1.22 -- череп крупнее, чем у модели: его читают издалека
	-- суставы в покое от своего родителя (числа те же, что в model.json)
	local NECK, HAND_L = V(0, 2.38, -0.1), 1.3
	local AT = {}
	for _, f in Data.build.follow do
		AT[f.name] = f.at
	end
	task.spawn(MeshKit.load, KIT, Data)

	local ss = Forms.ss
	local list = {}

	local function drop(d)
		for _, p in d.parts do
			p:Destroy()
		end
	end

	-- детали духа: { p, joint, size, at } в единицах модели
	local function build(d, lite)
		local kits = MeshKit.kits[KIT]
		if kits then
			for _, k in kits do
				if not (lite and SKIP[k.joint]) then
					local p = k.part:Clone()
					p.Material, p.CastShadow = FINISH[k.finish] or SMOOTH, not LOW and k.size.Magnitude > 2
					p.Size, p.CFrame, p.Parent = Vector3.one * 0.05, CF(0, 1e4, 0), Fx.folder
					table.insert(d.parts, p)
					table.insert(d.defs, { joint = k.joint, size = k.size, at = CF(k.at), fire = k.finish == "gem" })
				end
			end
			return
		end
		for _, r in Data.simple do
			local joint, finish, paint, form, sx, sy, sz, x, y, z = table.unpack(r, 1, 10)
			if lite and SKIP[joint] then
				continue
			end
			local at = r[11] and CF(x, y, z, table.unpack(r, 11, 19)) or CF(x, y, z)
			local two = Data.paints[paint]
			local p = part(Vector3.one * 0.05, CF(0, 1e4, 0), hex(two[1]):Lerp(hex(two[2]), finish == "matte" and 0.2 or 0), 0, nil, FINISH[finish] or SMOOTH, form == "wedge" and "WedgePart" or nil)
			if form == "egg" then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Parent = p
			end
			table.insert(d.parts, p)
			table.insert(d.defs, { joint = joint, size = V(sx, sy, sz), at = at, fire = finish == "gem" })
		end
	end

	-- dark: на телефоне и у второго духа меньше деталей
	function Demon.summon(rig, shapes, wind, focus)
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
		local size = math.min(rig.scale, 1.5)
		-- в узкой шахте над головой мало места: дух там меньше
		size *= math.clamp(kit.room(s.a, 27 * size) / (24 * size), 0.45, 1)
		-- встаёт за героем, если смотреть с экрана, лицом к зрителю: и духа видно целиком, и героя с целью он не закрывает
		local cam = workspace.CurrentCamera
		local away = cam and V(feet.X - cam.CFrame.Position.X, 0, feet.Z - cam.CFrame.Position.Z) or dir
		away = away.Magnitude > 3 and away.Unit or dir
		local far = 9 * size
		local wall = kit.cast(s.a + V(0, 3 * size, 0), away * (far + 3))
		if wall then
			far = math.max(2, (wall.Position - s.a).Magnitude - 4)
		end
		local d = {
			rig = rig, wind = wind, t = 0, size = size, shapes = shapes, parts = {}, defs = {}, seed = rng:NextNumber(0, 9), focus = focus, puff = 0,
			stop = wind + shapes[#shapes].t + 0.55, at = CFrame.lookAt(feet, feet + away) * CF(-3.4 * size, 7.6 * size, -far),
		}
		build(d, LOW or #list >= 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = SOUL, math.min(Fx.LAMP_FAR, 36 * size), 0
		l.Parent = d.parts[1]
		d.light = l
		table.insert(list, d)
	end

	-- сила крика: на каждую волну рывок, между ними челюсть чуть прикрыта
	local function pulse(d, t)
		local c, n = 0, 0
		for i, s in d.shapes do
			local u = t - (d.wind + s.t - 0.14)
			if u > -0.1 then
				n = i -- поворачивается чуть раньше, чем кричит: крик летит уже туда, куда он смотрит
			end
			if u > 0 then
				local long = i == #d.shapes and 0.62 or 0.3
				local k = ss(0, 0.07, u) * (1 - ss(long * 0.6, long, u) * 0.75)
				c = u < long + 0.4 and k * (i == #d.shapes and 1 - ss(long, long + 0.25, u) or 1) or 0
			end
		end
		return c, n
	end

	function Demon.step(dt)
		for i = #list, 1, -1 do
			local d = list[i]
			d.t += dt
			local t, W, size = d.t, d.wind, d.size
			if d.rig.dead then
				d.stop = math.min(d.stop, t)
			end
			if t > d.stop + 0.55 then
				drop(d)
				table.remove(list, i)
				continue
			end
			local J0 = d.rig.frames
			local lantern = J0.lantern
			local from = lantern and (lantern * CF(0, -0.55 * d.rig.scale, 0)).Position or d.at.Position - V(0, 7 * size, 0)
			local melt = ss(d.stop, d.stop + 0.5, t) ^ 1.6
			local birth = ss(W * 0.2, W * 0.72, t)
			local grow = birth * (1 - melt)
			-- вырастает с перелётом
			local k = UNIT * size * math.max(0.02, (0.05 + 0.95 * (melt > 0 and 1 - melt or birth ^ 1.3 * (1 + 0.16 * math.sin(math.clamp((t - W * 0.45) / (W * 0.4), 0, 1) * PI)))))
			local inhale = ss(W * 0.58, W * 0.9, t) * (1 - ss(W - 0.02, W + 0.09, t))
			local cry, turn = pulse(d, t)
			local last = turn == #d.shapes and 1 or 0
			local shake = math.sin(t * 83) * 0.012 * turn * cry
			local life = t + d.seed
			local spot = d.at.Position + V(0, math.sin(life * 2.1) * 0.35 * size, 0)

			-- куда смотрит: лицом к тому, кто смотрит на экран. Первый крик в одну сторону, второй в другую, третий прямо на него
			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position or spot + d.at.LookVector * -20
			local e = V(eye.X - spot.X, 0, eye.Z - spot.Z)
			local base = e.Magnitude > 1 and math.atan2(-e.X, -e.Z) or 0
			local want = base + (turn == 0 and 0.45 or turn == 1 and -1.0 or turn == 2 and 1.05 or -0.12)
			if not d.yaw then
				d.yaw = want + 5 -- вылетает из фонаря, закручиваясь
			end
			local diff = turn == 0 and want - d.yaw or (want - d.yaw + PI) % (2 * PI) - PI
			d.yaw += diff * math.min(1, dt * (turn == 0 and 9 or 20))

			-- тело: пояс висит в стороне и выше героя, к нему от фонаря тянется хвост
			local pos = from:Lerp(spot, grow) + V(0, math.sin(grow * PI) * 2.4 * size, 0)
			local stretch = 1 + 0.9 * (1 - grow) + 0.12 * inhale -- пока течёт, он длинный и тонкий
			local J = {}
			local lean = 0.34 * inhale - 0.42 * cry - 0.12 * last * cry - 0.1
			J.torso = CF(pos) * ANG(0, d.yaw, 0) * ANG(lean + shake, shake, math.sin(life * 1.9) * 0.05) * CF(0, -0.4 * k, 0)
			local function on(of, at, rot)
				return of * CF(at.X * k, at.Y * k * stretch, at.Z * k) * rot
			end
			J.head = on(J.torso, NECK + V(0, 0, -0.35 * cry), ANG(0.42 * inhale + 0.5 * cry - 0.05 + shake * 2 + 0.6 * melt, shake * 2, math.sin(life * 1.3) * 0.09 * (1 - cry)))
			-- пасть раскрывается слишком широко: челюсть ещё и отъезжает вниз
			local jaw = 0.12 + 0.35 * inhale + (0.85 + 0.16 * turn) * cry + 0.6 * melt
			J.jaw = J.head * CF((AT.jaw - V(0, 0.16 * cry, 0)) * k * HEAD) * ANG(-jaw + shake * 3, 0, 0)
			J.hood = on(J.torso, AT.hood, ANG(-0.15 * inhale + 0.3 * cry + math.sin(life * 3) * 0.04, 0, 0))
			local beat = 1 + 0.12 * math.sin(life * 11) + 0.35 * inhale + 0.3 * cry
			J.core = on(J.torso, AT.core, ANG(0, life * 2, 0))
			local flap = math.sin(life * 4.3) * 0.12
			J.ragB = on(J.torso, AT.ragB, ANG(0.12 + 0.75 * cry + 0.2 * inhale + flap, 0, flap * 0.4))
			J.ragP = on(J.torso, AT.ragP, ANG(0.1 + 0.6 * cry - flap, 0, -0.1 - 0.5 * cry))
			J.ragQ = on(J.torso, AT.ragQ, ANG(0.1 + 0.6 * cry + flap, 0, 0.1 + 0.5 * cry))
			for name, x in { L = -1, R = 1 } do
				-- вдох: локти назад, когти сжаты. Крик: руки настежь. Уход: тянется вверх, не хочет обратно
				local idle = math.sin(life * 1.7 + x) * 0.08
				local a = 0.35 + idle - 0.75 * inhale + (0.35 + 0.35 * last) * cry + 2.5 * melt
				local o = 0.38 + 0.5 * inhale + (0.75 + 0.3 * last) * cry - 0.1 * melt
				local bend = 0.55 + 1.15 * inhale - 0.3 * cry - 0.4 * melt + idle
				J["arm" .. name] = on(J.torso, V(x * HAND_L, 1.72, 0), ANG(a + shake, 0, x * o))
				J["fore" .. name] = on(J["arm" .. name], V(0, -1.72, 0), ANG(math.max(0.05, bend), 0, x * (-0.12 + 0.25 * cry)))
				J["fist" .. name] = on(J["fore" .. name], V(0, -1.9, 0), ANG(0.25 + 0.5 * inhale - 0.75 * cry + shake * 3, x * 0.5, 0))
			end
			-- хвост: плавная дуга от пояса до горлышка фонаря, по ней бежит волна
			local waist = (J.torso * CF(0, 0.05 * k, 0)).Position
			local c1 = waist - J.torso.UpVector * (waist - from).Magnitude * 0.42
			local c2 = from + V(0, (waist - from).Magnitude * 0.25, 0) + d.at.LookVector * 2 * size
			local function curve(u)
				local v = 1 - u
				local side = math.sin(u * 7 - life * 6) * u * v * 2.6 * size
				return waist * v ^ 3 + c1 * (3 * v * v * u) + c2 * (3 * v * u * u) + from * u ^ 3 + d.at.RightVector * side
			end
			local long = {}
			local U = { 0, 0.24, 0.5, 0.76, 1 }
			for q = 1, 4 do
				local a, b = curve(U[q]), curve(U[q + 1])
				local n = a - b
				local len = math.max(0.05, n.Magnitude)
				local up = n / len
				local ahead = J.torso.LookVector
				local right = ahead:Cross(up)
				right = right.Magnitude > 0.05 and right.Unit or J.torso.RightVector
				J["tail" .. q] = CFrame.fromMatrix(a, right, up, right:Cross(up)) * ANG(0, q * 0.7 + life * 1.2, 0)
				long["tail" .. q] = len / ((q == 4 and 1.5 or 1.2) * k)
			end
			d.mouth = J.head * CF(0, -0.15 * k, -0.9 * k)

			local cfs = {}
			for j, p in d.parts do
				local b = d.defs[j]
				local joint = b.joint
				local kx, ky = k, k * stretch
				if joint == "head" or joint == "jaw" then
					kx, ky = k * HEAD, k * HEAD
				elseif joint == "core" then
					kx, ky = k * beat, k * beat
				elseif long[joint] then
					ky = k * long[joint]
				elseif joint:sub(1, 4) == "fist" then
					kx, ky = k * 1.15, k * 1.15
				end
				p.Size = V(b.size.X * kx, b.size.Y * ky, b.size.Z * kx)
				cfs[j] = J[joint] * CF(b.at.X * kx, b.at.Y * ky, b.at.Z * kx) * b.at.Rotation
				p.Transparency = grow < 0.04 and 1 or 0
				if b.fire then
					p.Color = SOUL:Lerp(WHITE, 0.55 * cry + 0.25 * inhale)
				end
			end
			workspace:BulkMoveTo(d.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
			d.light.Brightness = Fx.lux(grow * (0.8 + 1.4 * cry))

			-- дым: сначала спиралью вверх из фонаря, потом с подола, в конце обратно в фонарь
			d.puff -= dt
			if d.puff <= 0 and Forms.busy() < (LOW and 60 or 220) then
				d.puff = LOW and 0.07 or 0.03
				if t < W * 0.55 then
					local u = t / (W * 0.55)
					local a = t * 16
					local r = (0.5 + 2.6 * u) * size
					if not LOW or rng:NextNumber() < 0.5 then
						-- светящаяся лента закручивается вместе с дымом
						local h, y0 = Forms.take(rng:NextNumber() < 0.5 and "crescent2" or "crescent1", rng:NextNumber() < 0.4 and WHITE or SOUL, NEON, 0), rng:NextNumber(-0.3, 0.3)
						local w = (1.4 + 3.4 * u) * size
						Forms.act(0.26, { h }, function(_, q)
							local g = w * (0.8 + 0.5 * q)
							Forms.put(h, CF(from:Lerp(spot, math.min(1, u + q * 0.25))) * ANG(y0, a + q * 5, y0), V(g, 2.4 * size * (1 - q), g))
						end)
						Forms.put(h, CF(0, 1e4, 0), Vector3.one)
					end
					Forms.puff(from:Lerp(spot, u) + V(math.cos(a) * r, 0, math.sin(a) * r), V(-math.sin(a), 0.5, math.cos(a)) * 6 * size, rng:NextNumber(2.2, 3.8) * size * (0.55 + u), rng:NextNumber() < 0.3 and SOUL or rng:NextNumber() < 0.4 and DEEP or SMOKE, { life = 0.55, tr = 0.15, mat = rng:NextNumber() < 0.3 and NEON or SMOOTH })
				elseif melt > 0 then
					local a = rng:NextNumber(0, 6.28)
					local p = from + V(math.cos(a), 1.2, math.sin(a)) * 4 * size * (1 - melt)
					Forms.puff(p, (from - p) * 5, 1.5 * size, SMOKE, { life = 0.3, drag = 1, tr = 0.15 })
				elseif rng:NextNumber() < 0.45 then
					local q = J["tail" .. rng:NextInteger(1, 4)].Position
					Forms.puff(q + rng:NextUnitVector() * size, V(0, -2, 0) + rng:NextUnitVector() * 2, rng:NextNumber(1, 2) * size, SMOKE, { life = 0.55, tr = 0.3 })
				end
			end
			-- вдох: холод и пыль со всех сторон тянет в пасть
			if inhale > 0.15 and t < W - 0.04 then
				if d.focus then
					Fx.Cine.squeeze(0.55 * inhale)
				end
				d.suck = (d.suck or 0) - dt
				if d.suck <= 0 then
					d.suck = LOW and 0.05 or 0.018
					local a, r = rng:NextNumber(0, 6.28), d.shapes[#d.shapes].r * rng:NextNumber(0.55, 1)
					local p0 = V(d.shapes[1].a.X + math.cos(a) * r, d.shapes[1].a.Y + rng:NextNumber(-2, 5), d.shapes[1].a.Z + math.sin(a) * r)
					local h = Forms.take("needle", rng:NextNumber() < 0.4 and WHITE or SOUL, NEON, 0)
					Forms.put(h, CF(0, 1e4, 0), Vector3.one)
					Forms.act(0.24, { h }, function(_, u)
						local to = d.mouth.Position
						local p = p0:Lerp(to, u * u)
						Forms.put(h, CFrame.lookAt(p, to + V(0, 0.01, 0)), V(0.34, 0.34, 5 + 6 * u) * size * math.sin(math.min(1, u + 0.06) * PI))
					end)
				end
			end
			-- фонарь захлопнулся
			if melt > 0.9 and not d.shut then
				d.shut = true
				Forms.glint(from, 4.5 * size, PALE, 0.22)
				kit.puff(from, 12, { color = WHITE, color2 = SOUL, size = 0.5, life = 0.5, speed = 9 })
			end
		end
	end

	-- пасть духа этого героя: оттуда бьёт крик
	function Demon.mouth(shapes)
		for _, d in list do
			if d.shapes == shapes or d.shapes[1].a == shapes[1].a then
				return d.mouth, d.size
			end
		end
	end

	return Demon
end
