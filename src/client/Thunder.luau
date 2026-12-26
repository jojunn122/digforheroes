-- ЗЛАЯ ТУЧА (Grumble Cloud): комковатая громада с бровями, зубами и двумя кулаками. Модель: Shared/ThunderMesh (assets/models/thunder).
-- Клубом вылетает из посоха, раздувается, рычит, на каждую молнию разевает пасть и бьёт кулаком, после восьмой хихикает,
-- проливается дождём и тает. Всё движение считается от времени t. Собирает и двигает куски Creature.
return function(Fx, kit)
	local Thunder = {}
	local Forms, Creature = Fx.Forms, Fx.Creature
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local PI = math.pi
	local NEON = Enum.Material.Neon
	local GOLD, WHITE, FOG, FOGD, RAIN = hex("FFD21F"), hex("FFFFFF"), hex("8C78C8"), hex("4A3880"), hex("7FD8FF")
	local LOW = kit.QUALITY < 1
	local KIND = Creature.load("ThunderMesh")
	local UNIT = 1.95 -- столько стадов в единице модели: от кулака до кулака около 17
	local ss = Forms.ss
	local list = {}

	local function flat(v)
		return V(v.X, 0, v.Z).Magnitude
	end
	-- c: середина круга, где молнии. Туча висит над ним, но не между камерой и героем
	local function place(rig, shapes)
		local c, size = shapes[1].c, math.min(rig.scale, 1.4)
		local stand = rig.frames.root
		local feet = stand and stand.Position or c
		local floor = kit.ground(c + V(0, 3, 0)) or c
		local room = kit.room(floor + V(0, 1, 0), 26)
		size *= math.clamp(room / 21, 0.45, 1)
		local cam = workspace.CurrentCamera
		local away = cam and V(feet.X - cam.CFrame.Position.X, 0, feet.Z - cam.CFrame.Position.Z) or V(0, 0, -1)
		away = away.Magnitude > 1 and away.Unit or V(0, 0, -1)
		local far = (c - feet):Dot(away)
		-- камера смотрит почти сверху: туча ниже, дальше и меньше, иначе она закроет героя
		local eye = cam and cam.CFrame.Position - feet or V(0, 14, 12)
		local steep = ss(1.35, 2.4, eye.Y / math.max(1, flat(eye)))
		size *= 1 - 0.3 * steep
		local back = math.max(0, (11 + 8 * steep) * size - far)
		local wall = back > 0 and kit.cast(floor + V(0, 9 * size, 0), away * (back + 6))
		if wall then
			back = math.max(0, (wall.Position - floor).Magnitude - 14 * size)
		end
		return floor + away * back + V(0, (11.5 - 4 * steep) * size, 0), size
	end

	function Thunder.summon(rig, shapes, wind, focus)
		for i = #list, 1, -1 do
			if list[i].rig == rig then
				Creature.drop(list[i].body)
				table.remove(list, i)
			end
		end
		local at, size = place(rig, shapes)
		local d = {
			rig = rig, wind = wind, t = 0, size = size, shapes = shapes, body = Creature.new(KIND), seed = rng:NextNumber(0, 9), focus = focus, puff = 0,
			at = at, stop = math.huge,
		}
		d.last = wind + shapes[#shapes].t
		d.stop = d.last + 1.15
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = GOLD, math.min(Fx.LAMP_FAR, 34 * size), 0
		l.Parent = d.body.parts[1]
		d.light = l
		table.insert(list, d)
	end

	local function find(shapes)
		for _, d in list do
			if d.shapes == shapes or (d.shapes[1].g - shapes[1].g).Magnitude < 0.01 then
				return d
			end
		end
	end
	-- пасть: отсюда бьют молнии
	function Thunder.mouth(shapes)
		local d = find(shapes)
		return d and d.mouth, d and d.size
	end

	function Thunder.step(dt)
		for i = #list, 1, -1 do
			local d = list[i]
			d.t += dt
			if d.t < d.wind * 0.25 then
				d.at, d.size = place(d.rig, d.shapes) -- камера ещё могла повернуться
			end
			local t, W, size = d.t, d.wind, d.size
			if d.rig.dead then
				d.stop = math.min(d.stop, t)
			end
			local melt = ss(d.stop, d.stop + 0.45, t)
			if melt >= 1 then
				Creature.drop(d.body)
				table.remove(list, i)
				continue
			end
			local life = t + d.seed
			local orb = d.rig.frames.storm or d.rig.frames.handR or d.rig.frames.root
			local from = orb and orb.Position or d.at - V(0, 8, 0)
			local fly = ss(W * 0.12, W * 0.62, t)
			local swell = ss(W * 0.3, W * 0.85, t)
			local puffUp = math.max(0.03, swell * (1 + 0.22 * math.sin(math.clamp((t - W * 0.6) / (W * 0.4), 0, 1) * PI))) * (1 - melt) ^ 0.7

			-- какая молния сейчас: присела, раздулась, ударила, отлетела
			local crouch, hit, side, big, goal = 0, 0, 1, 0, nil
			for n, s in d.shapes do
				local u = t - (W + s.t)
				if u > -0.13 and u < 0.17 then
					local last = n == #d.shapes
					crouch = math.max(crouch, ss(-0.13, -0.03, u) * (1 - ss(-0.02, 0.02, u)))
					hit = math.max(hit, ss(-0.02, 0.02, u) * (1 - ss(last and 0.1 or 0.04, last and 0.17 or 0.13, u)))
					side, big, goal = n % 2 == 0 and 1 or -1, last and 1 or 0, s.g
				end
			end
			-- перед ударами рычит, перед восьмой втягивает воздух
			local roar = ss(W * 0.72, W * 0.86, t) * (1 - ss(W + 0.02, W + 0.1, t))
			local after = t - d.last - 0.3
			local giggle = after > 0 and 1 - ss(0.55, 0.8, after) or 0
			local k = UNIT * size * puffUp * (1 + 0.1 * crouch + 0.05 * roar + 0.12 * big * crouch)
			local sq = 1 - 0.1 * crouch + 0.12 * hit

			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position or d.at + V(0, 0, 20)
			local e = V(eye.X - d.at.X, 0, eye.Z - d.at.Z)
			local yaw = e.Magnitude > 1 and math.atan2(-e.X, -e.Z) or 0
			-- поглядывает туда, куда сейчас ударит
			local look = 0
			if goal and cam then
				local rel = cam.CFrame.RightVector:Dot(goal - d.at)
				look = math.clamp(rel / 14, -0.55, 0.55)
			end
			d.look = (d.look or 0) + (look - (d.look or 0)) * math.min(1, dt * 16)
			local hop = giggle > 0 and math.abs(math.sin(after * 21)) * 0.7 * giggle or 0
			local shake = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * (0.22 * roar + 0.18 * crouch * (1 + big))
			local spot = d.at + V(0, math.sin(life * 1.7) * 0.35 - 1.1 * crouch + 0.5 * hit + hop, 0) * size + shake * size
			local pos = from:Lerp(spot, fly) + V(0, math.sin(fly * PI) * 3 * size, 0)
			local tip = math.clamp(math.atan2(eye.Y - pos.Y, math.max(1, e.Magnitude)), 0, 1.1) * 0.7 -- камера сверху: задирает морду к ней
			local J = {}
			-- наклон вниз: туча висит выше зрителя и смотрит на землю
			J.torso = CF(pos) * ANG(0, yaw + d.look + (1 - fly) * 6, 0) * ANG(tip - 0.14 - 0.24 * crouch + 0.22 * hit + 0.2 * roar - 0.12 * giggle, 0, math.sin(life * 1.4) * 0.05 + side * 0.1 * hit)
			local br = math.sin(life * 2.6)
			local function on(of, name, rot, off)
				local at = KIND.at[name]
				return J[of] * CF((at + (off or Vector3.zero)) * V(k, k * sq, k)) * (rot or CF())
			end
			local open = 0.1 + 0.95 * hit + 0.75 * roar + 0.28 * giggle * math.abs(math.sin(after * 21)) + 0.3 * big * crouch
			J.jaw = on("torso", "jaw", ANG(-open * 0.35, 0, 0), V(0, -0.62 * open, 0))
			local frown = 0.12 * crouch + 0.1 * roar - 0.35 * giggle
			J.browL = on("torso", "browL", ANG(0, 0, frown), V(0, -0.2 * crouch + 0.28 * hit + 0.3 * giggle, 0))
			J.browR = on("torso", "browR", ANG(0, 0, -frown), V(0, -0.2 * crouch + 0.28 * hit + 0.42 * giggle, 0))
			J.eyes, J.maw = on("torso", "eyes"), on("torso", "maw") -- пасть растягивается вниз от верхних зубов
			J.puffL = on("torso", "puffL", ANG(0, 0, 0.07 * br + 0.2 * crouch), V(0.12 * br + 0.25 * crouch, 0, 0))
			J.puffR = on("torso", "puffR", ANG(0, 0, 0.07 * br - 0.2 * crouch), V(-0.12 * br - 0.25 * crouch, 0, 0))
			J.back = on("torso", "back", ANG(0.05 * math.sin(life * 2), 0, 0))
			J.top = on("torso", "top", ANG(0, 0, 0.05 * math.sin(life * 2.2)), V(0, 0.1 * br + 0.35 * crouch - 0.2 * hit, 0))
			J.tuft = on("top", "tuft", ANG(0.1 * math.sin(life * 5), 0, 0.22 * math.sin(life * 3.4) - side * 0.5 * hit))
			-- кулаки: заносит вверх и бьёт вниз тем, чья очередь. В конце потирает руки
			for name, x in { mittL = -1, mittR = 1 } do
				local mine = big == 1 and 1 or side == x and 1 or 0
				local rub = giggle * 0.75
				local off = V(-x * (0.3 * crouch * mine) - x * 2.7 * rub, 0.25 * math.sin(life * 2.3 + x) + 2.6 * crouch * mine - 1.5 * hit * mine + 0.8 * roar + 0.3 * rub * math.sin(after * 30 * x), -1.1 * mine * (crouch + hit) - 2.2 * rub)
				J[name] = on("torso", name, ANG(-0.9 * crouch * mine + 0.7 * hit * mine - 0.4 * roar, 0, x * (0.25 + 0.3 * roar)), off)
			end
			d.mouth = J.torso * CF(0, (-0.7 - 0.35 * open) * k, -2.4 * k)

			local flash = math.max(hit, crouch * 0.6, roar * 0.5) + (math.sin(life * 37) > 0.93 and 0.5 or 0)
			local squint = 1 - 0.55 * crouch - 0.8 * giggle + 0.25 * hit
			Creature.paint(d.body, "gem", GOLD:Lerp(WHITE, math.min(1, flash)))
			Creature.pose(d.body, J, function(b)
				if b.joint == "eyes" then
					return V(k, k * sq * math.max(0.12, squint), k)
				elseif b.joint == "maw" then
					return V(k, k * sq * (1 + 0.75 * open), k)
				end
				return V(k, b.joint == "jaw" and k or k * sq, k)
			end, fly < 0.03 and 1 or 0)
			d.light.Brightness = Fx.lux(3.5 * flash * (1 - melt))

			-- клубы: сначала хвостом от посоха, потом вокруг боков, под конец разлетается
			d.puff -= dt
			if d.puff <= 0 and Forms.busy() < (LOW and 55 or 200) then
				d.puff = LOW and 0.09 or 0.045
				if t < W * 0.7 then
					local u = rng:NextNumber()
					local a = rng:NextNumber(0, 2 * PI)
					Forms.puff(from:Lerp(pos, u) + V(math.cos(a), 0, math.sin(a)) * (0.4 + 2.5 * u) * size, rng:NextUnitVector() * 3, (1.4 + 3.4 * u) * size, rng:NextNumber() < 0.4 and FOGD or FOG, { life = 0.5, tr = 0 })
				elseif melt == 0 then
					local a = rng:NextNumber(0, 2 * PI)
					Forms.puff(pos + V(math.cos(a) * 7, rng:NextNumber(-2, 0), math.sin(a) * 4) * size, V(math.cos(a), -0.3, math.sin(a)) * 3, rng:NextNumber(2, 3.4) * size, rng:NextNumber() < 0.5 and FOGD or FOG, { life = 0.6, tr = 0 })
					if not LOW or rng:NextNumber() < 0.4 then
						-- внутри бегают разряды
						local p0 = pos + J.torso:VectorToWorldSpace(V(rng:NextNumber(-3.4, 3.4), rng:NextNumber(-0.5, 2.6), -1.9)) * k
						Forms.bolt(p0, p0 + J.torso:VectorToWorldSpace(V(rng:NextNumber(-2, 2), rng:NextNumber(-1, 1), 0)) * k, { w = 0.55 * k, color = RAIN, life = 0.1, flick = 1 })
					end
				end
			end
			-- наплакала: короткий ливень перед уходом
			if after > 0.25 and melt < 0.8 then
				d.rain = (d.rain or 0) - dt
				if d.rain <= 0 then
					d.rain = LOW and 0.05 or 0.018
					local a, q = rng:NextNumber(0, 2 * PI), math.sqrt(rng:NextNumber()) * 5.5 * size
					local top = pos + V(math.cos(a) * q, -2 * size, math.sin(a) * q)
					local low = kit.ground(top, 40)
					local h = Forms.take("needle", RAIN, NEON, 0.1)
					Forms.put(h, CF(0, 1e4, 0), Vector3.one)
					local y1 = low and low.Y or top.Y - 14 * size
					Forms.act(0.2, { h }, function(_, u)
						Forms.put(h, CF(top.X, top.Y + (y1 - top.Y) * u, top.Z) * ANG(PI / 2, 0, 0), V(0.16, 0.16, 2.4))
					end)
				end
			end
			if melt > 0 and not d.gone then
				d.gone = true
				for n = 1, LOW and 6 or 12 do
					local a = n / (LOW and 6 or 12) * 2 * PI
					Forms.puff(pos + V(math.cos(a) * 3.5, math.sin(a * 2), math.sin(a) * 2) * size, V(math.cos(a) * 13, 5, math.sin(a) * 9), rng:NextNumber(3, 5) * size, n % 2 == 0 and FOG or FOGD, { life = 0.65 })
				end
			end
		end
	end

	return Thunder
end
