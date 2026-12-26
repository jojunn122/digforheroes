-- ХИЩНОЕ РАСТЕНИЕ (Seedling Siege): витой ствол, пасть-капкан, грива, лапы-листья. Модель: Shared/SnapperMesh (assets/models/snapper).
-- Головой пробивает землю, разворачивается пружиной, отряхивается, рычит. Перед плевком откидывается и раздувает горло, потом хлещет вперёд.
-- После последнего выстрела подпрыгивает и ныряет головой в землю. Всё движение считается от времени t.
return function(Fx, kit)
	local Snapper = {}
	local Forms, Creature = Fx.Forms, Fx.Creature
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local AMBER, WHITE = Color3.fromHex("FFB43B"), Color3.fromHex("FFF6D8")
	local KIND = Creature.load("SnapperMesh")
	local ss, over = Forms.ss, Forms.over
	local list = {}

	-- pods: выстрелы, go: когда вылетает каждый. stop: когда ушло в землю. spit(mouth, s): выстрел
	function Snapper.grow(g, k, pods, dir, stop, spit)
		local d = { t = 0, g = g, k = k * 1.12, pods = pods, dir = dir, stop = stop, spit = spit, fired = 0, body = Creature.new(KIND), seed = rng:NextNumber(0, 9), fell = 0 }
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = AMBER, math.min(Fx.LAMP_FAR, 22 * k), 0
		l.Parent = d.body.parts[1]
		d.light = l
		d.drop = Fx.Drop.add({ pos = g, move = function(dy)
			d.g += V(0, dy, 0)
			d.fell += -dy -- ствол вытягивается из ямы: голова остаётся наверху
		end })
		table.insert(list, d)
		return d
	end

	function Snapper.step(dt)
		for i = #list, 1, -1 do
			local d = list[i]
			d.t += dt
			local t, k = d.t, d.k
			local u = t - Shapes.SeedFly
			if t >= d.stop then
				d.drop.dead = true
				Creature.drop(d.body)
				table.remove(list, i)
				continue
			end
			if u < 0 then
				continue
			end
			local life = t + d.seed
			-- прорастает: сначала бугор, потом рывком вся
			local rise = over(math.clamp((u - 0.05) / 0.3, 0, 1))
			local curl = 1 - ss(0.12, 0.4, u) -- свёрнута клубком, потом расправилась
			local shake = ss(0.3, 0.36, u) * (1 - ss(0.42, 0.52, u)) -- отряхивается
			local roar = ss(0.42, 0.48, u) * (1 - ss(0.56, 0.64, u)) -- рычит

			-- какой плевок сейчас: замах, бросок, возврат
			local wind, hit, goal = 0, 0, nil
			for n, s in d.pods do
				local v = t - s.go
				if v > -0.13 and v < 0.12 then
					wind = math.max(wind, ss(-0.13, -0.04, v) * (1 - ss(-0.03, 0, v)))
					hit = math.max(hit, ss(-0.03, 0.005, v) * (1 - ss(0.04, 0.12, v)))
				end
				if not goal and v < 0.05 then
					goal = s
				end
				if n > d.fired and v >= 0 then
					d.fired, d.now = n, s
				end
			end
			local want = goal and V(goal.a.X - d.g.X, 0, goal.a.Z - d.g.Z) or d.dir
			want = want.Magnitude > 0.1 and want.Unit or d.dir
			local mix = d.dir:Lerp(want, math.min(1, dt * 22))
			d.dir = mix.Magnitude > 0.05 and mix.Unit or want

			-- нырок: распрямилась вверх, перегнулась и ушла головой в землю
			local e = (t - (d.stop - Shapes.Dive - 0.12)) / (Shapes.Dive + 0.12)
			local up = e > 0 and ss(0, 0.3, e) * (1 - ss(0.3, 0.55, e)) or 0
			local dive = e > 0 and ss(0.3, 0.72, e) or 0
			local gone = e > 0 and ss(0.66, 1, e) or 0

			local yaw = math.atan2(-d.dir.X, -d.dir.Z)
			local sway = math.sin(life * 2.4) * 0.05
			local twist = shake * math.sin(u * 58) * 0.3
			-- плюс: звено гнётся назад, минус: вперёд
			local b1 = 0.1 + 0.2 * wind - 0.26 * hit + sway - 0.28 * dive + 0.1 * roar
			local b2 = 0.2 + 0.3 * wind - 0.32 * hit - 0.5 * dive - 1.0 * curl
			local b3 = -0.14 + 0.24 * wind - 0.22 * hit - 0.72 * dive - 1.1 * curl + 0.15 * up
			local b4 = -0.16 - 0.1 * wind + 0.02 * hit - 0.75 * dive - 1.1 * curl + 0.15 * up
			local sq = 1 - 0.1 * wind + 0.08 * hit + 0.16 * up
			local step = (1.75 * k + math.min(d.fell, 9) / 4) * sq * (0.25 + 0.75 * rise)
			local J = {}
			J.torso = CF(d.g + V(0, -0.35 * k * (1 - rise), 0)) * ANG(0, yaw, 0)
			local sink = V(0, -(1 - rise) * 3.2 * k - gone * 9 * k, 0)
			J.s1 = CF(sink) * J.torso * CF(0, 0.3 * k, 0) * ANG(b1, 0, sway + twist * 0.3)
			J.s2 = J.s1 * CF(0, step, 0) * ANG(b2, twist * 0.5, -sway * 1.4 + twist * 0.3)
			J.s3 = J.s2 * CF(0, step, 0) * ANG(b3, twist * 0.7, sway * 1.2 - twist * 0.4)
			J.s4 = J.s3 * CF(0, step, 0) * ANG(b4, twist, -sway - twist * 0.4)
			-- голова смотрит на цель: сгибы ствола вычитаем
			local aim = -0.28
			local at = J.s4 * CF(0, step, 0)
			if goal then
				local q = goal.a - at.Position
				aim = math.clamp(math.atan2(q.Y, math.max(1, V(q.X, 0, q.Z).Magnitude)), -1.15, 0.2)
			end
			local bend = b1 + b2 + b3 + b4
			local nod = (aim - bend) * (1 - dive) * (1 - curl) + 0.45 * wind - 0.1 * hit + 0.7 * roar * (1 - dive) + 0.5 * up - 0.5 * dive
			J.skull = at * ANG(nod, twist * 1.4, math.sin(life * 1.9) * 0.06 + twist)
			local K = k * 1.28 * (0.55 + 0.45 * rise) -- голова крупнее
			local function on(name, rot, off)
				return J.skull * CF((KIND.at[name] + (off or Vector3.zero)) * K) * (rot or CF())
			end
			local open = 0.12 + 0.05 * math.sin(life * 3) + 0.16 * wind + 0.95 * hit + 0.9 * roar + 0.55 * dive
			J.jawU = on("jawU", ANG(open * 0.62, 0, 0))
			J.jawD = on("jawD", ANG(-open * 0.6, 0, 0))
			J.mane = on("mane", ANG(0, 0, math.sin(life * 2) * 0.08 + twist * 1.5))
			J.sac = on("sac", nil, V(0, -0.18 * wind, -0.1 * wind))
			J.glow = on("glow")
			J.tongue = on("tongue", ANG(-0.12 * open + 0.3 * hit, math.sin(life * 9) * 0.12 * (hit + roar), 0), V(0, 0, 0.5 - 0.7 * math.max(hit, roar)))
			J.skirt = J.torso * CF(0, (0.2 - gone * 1.6) * k, 0) * ANG(0, twist * 0.6, 0)
			-- лапы: на замахе разводит, на плевке хлопает вперёд, на рыке бьёт себя в грудь
			for name, x in { pawL = -1, pawR = 1 } do
				local lift = 0.25 * math.sin(life * 2.1 + x) - 0.5 * wind + 0.65 * hit + 0.5 * roar
				J[name] = J.s2 * CF(x * 0.4 * k, 0.55 * k, 0) * ANG(-0.25 - lift * 0.9 - 1.1 * dive + 0.9 * up, -x * (0.25 + 0.5 * wind - 0.75 * hit - 0.6 * roar), x * (0.35 * (1 - rise) * 2 - 0.2 * wind) + twist)
			end
			d.mouth = J.skull * CF(0, 0.3 * K, -2.6 * K)
			local mane = 1 + 0.12 * wind + 0.22 * hit + 0.3 * roar - 0.35 * curl
			local bag = 1 + 0.85 * wind + 0.1 * math.sin(life * 4)
			local small = 1 - gone * 0.5
			Creature.paint(d.body, "gem", AMBER:Lerp(WHITE, math.max(hit, wind * 0.6)))
			Creature.pose(d.body, J, function(b)
				local n = b.joint
				if n == "torso" then
					local r = k * (0.4 + 0.6 * over(math.min(1, u / 0.18))) * (1 - gone * 0.25)
					return V(r, r, r)
				elseif n == "s1" or n == "s2" or n == "s3" or n == "s4" then
					local fat = k * (0.4 + 0.6 * rise) * small / sq ^ 0.5
					return V(fat, step / 1.5, fat)
				elseif n == "skirt" then
					local r = k * rise * (1 - gone * 0.6)
					return V(r, r * (1 + 0.3 * roar), r)
				elseif n == "pawL" or n == "pawR" then
					local r = k * math.max(0.1, ss(0.15, 0.4, u)) * small
					return V(r, r, r)
				elseif n == "mane" then
					return V(K * mane, K * mane, K)
				elseif n == "sac" then
					return V(K * bag, K * bag, K * bag)
				end
				return V(K, K, K)
			end, 0)
			d.light.Brightness = Fx.lux(1.5 + 5 * math.max(hit, wind * 0.6, roar * 0.5))
			if d.now then
				d.spit(d.mouth, d.now, d.fired)
				d.now = nil
			end
			if dive > 0.7 and not d.dived then
				d.dived = true
				d.spit(CF(d.g), nil, 0)
			end
		end
	end

	return Snapper
end
