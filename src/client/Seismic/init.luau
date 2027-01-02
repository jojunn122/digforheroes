-- SEISMIC DEVASTATION (Hodrek, Q), по заданию владельца 2027-01-02 (notes/briefs/seismic_devastation.md).
-- Сжал воздух вокруг кулака в прозрачную сферу, ударил ровно вперёд, пространство лопнуло, как стекло, сфера отделилась и летит по прямой, один взрыв давления,
-- потом три сейсмические волны: земля поднимается, расходится и проваливается, и ещё несколько секунд дрожит. Герой свободен, пока всё это идёт.
-- Кто что делает: Config числа вида, Fist сфера и первые трещины, Fracture разбитый воздух, Projectile полёт и земля под ним, Explosion взрыв, Ground плиты, Wave фронты волн и разломы,
-- Shake тряска, Audio звук, Cleanup уборка. Тело: shared/SeismicClipData (Blender, папка seismic). Когда и куда бьёт: SkillShapes (seismic), то же время у сервера.
return function(Fx, kit, lib, Swell)
	local Seismic = {}
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Players = game:GetService("Players")
	local V, CF = Vector3.new, CFrame.new
	local LOW = kit.QUALITY < 1
	local ss = Forms.ss
	local when = Swell.when
	local Config = require(script.Config)
	local Cleanup = require(script.Cleanup)(Forms)
	local env = { Swell = Swell, S = S, take = lib.take, give = lib.give, ground = lib.ground, flatDir = lib.flatDir, lie = lib.lie, bag = Cleanup.new }
	function env.eye()
		local cam = workspace.CurrentCamera
		return cam and cam.CFrame.Position or V(0, 20, 20)
	end
	-- под кем земля ходит спокойнее: герой удара и сам игрок
	function env.people(rig)
		local out = {}
		if lib.alive(rig) then
			table.insert(out, rig.frames.root * Vector3.zero)
		end
		local me = Players.LocalPlayer and Players.LocalPlayer.Character
		local root = me and me:FindFirstChild("HumanoidRootPart")
		if root then
			table.insert(out, root.CFrame.Position)
		end
		return out
	end
	local Fist = require(script.Fist)(Fx, Config, env)
	local Fracture = require(script.Fracture)(Fx, Config, env)
	local Projectile = require(script.Projectile)(Fx, Config, env, Fist)
	local Explosion = require(script.Explosion)(Fx, Config, env, Fist)
	local Ground = require(script.Ground)(Fx, Config, env)
	local Shake = require(script.Shake)(Fx, Config)
	local Audio = require(script.Audio)(Fx)
	local Wave = require(script.Wave)(Fx, Config, env, Shake, Audio)
	Seismic.Config, Seismic.Projectile, Seismic.Shake = Config, Projectile, Shake

	-- КАЧЕСТВО: телефон LOW или MEDIUM, компьютер по ползунку графики Roblox. Seismic.level можно поставить руками
	function Seismic.quality()
		if Seismic.level then
			return Config.Quality[Seismic.level], Seismic.level
		end
		local ok, n = pcall(function()
			return UserSettings():GetService("UserGameSettings").SavedQualityLevel.Value
		end)
		n = ok and type(n) == "number" and n or 0
		local name = LOW and (n >= 7 and "MEDIUM" or "LOW") or n == 0 and "ULTRA" or n < 4 and "LOW" or n < 6 and "MEDIUM" or n < 9 and "HIGH" or "ULTRA"
		return Config.Quality[name], name
	end
	-- плиты куются в запас, пока сфера летит, поэтому в миг взрыва ничего не создаётся
	local function stock(q)
		local plates = require(game:GetService("ReplicatedStorage").Shared.FxQuakeLandMesh).plates
		local made, i = {}, 0
		local need = {}
		for n, p in plates do
			local r = math.sqrt(p[1] ^ 2 + p[2] ^ 2)
			if r <= q.plates then
				for _ = 1, 3 * (r < q.under and 2 or 1) do
					table.insert(need, "qplate" .. n)
				end
			end
		end
		Forms.act(2, { { give = function()
			for _, h in made do
				Forms.give(h)
			end
		end } }, function()
			for _ = 1, LOW and 5 or 10 do
				i += 1
				if not need[i] then
					return true
				end
				if Forms.solid(need[i]) then
					table.insert(made, Forms.take(need[i], Config.STONE, Enum.Material.SmoothPlastic, 1))
				end
			end
		end)
	end

	-- где кулак сейчас
	local function fist(rig)
		local p = rig.frames.gripR
		local arm = rig.frames.foreR or rig.frames.armR
		return (p or (arm * CF(0, -1.1 * rig.scale, 0)).Position) - arm.UpVector * 0.12 * rig.scale
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: сфера смыкается вокруг кулака и едет с ним до самого выпуска
	function Seismic.ready(c, shapes, wind, heroId, focus)
		local rig, k = c.rig, c.k
		local tune = Seismic.Cine or {} -- длинная сцена растягивает время (seismic/film.luau)
		local out = tune.out or S.Seis.out
		local form = tune.form or { 0.02, 0.34 } -- когда сфера начала смыкаться и когда готова
		local bag = env.bag()
		local draw, threads = Fist.ball(bag), Fist.threads(bag, LOW and 3 or 8)
		c.R0 = 2 * k
		c.power = 0
		stock(Seismic.quality())
		if focus then
			Cine.night(tune.night or Config.Night, wind + (tune.dark or 2.2), Config.DEEP)
			Cine.hold(-6, wind - 0.02) -- камера наезжает на кулак, а с ударом отлетает
			for i = 1, 3 do
				when(wind * (0.2 + 0.24 * (i - 1)), function()
					if lib.alive(rig) then
						Shake.play("charge", 0.5 + 0.4 * i)
					end
				end)
			end
		end
		for i, q in tune.cracks or { 0.12, 0.3, 0.46, 0.6, 0.72 } do -- воздух поскрипывает, всё выше
			when(q, function()
				if lib.alive(rig) then
					Audio.at(heroId, "k1", c.feet, 0.8 + 0.14 * i)
				end
			end)
		end
		Forms.act(wind + out + 0.5, { { give = function()
			bag:clean()
		end } }, function(t)
			if not lib.alive(rig) then
				return true
			end
			local gone = c.free and 1 or 0 -- ушла: дальше её рисует Projectile
			if gone == 1 then
				return true
			end
			local p = fist(rig)
			local on = ss(form[1], form[2], t)
			-- перед ударом сфера сжимается плотнее, о воздух раздувается до полного размера
			local punch = ss(wind, wind + out, t)
			local R = c.R0 * (0.35 + 0.65 * Forms.over(math.clamp((t - form[1]) / (form[2] - form[1]), 0, 1))) * (1 - 0.14 * ss(wind - 0.2, wind - 0.05, t) * (1 - punch)) + (S.Seis.orb - c.R0) * punch * 0.55
			c.power = 0.35 + 0.65 * ss(form[2], wind, t)
			draw(p, R, on * c.power, t < form[1] and 1 or 1 - on, t)
			threads(p, c.R0, math.clamp(t / form[2], 0, 1), t)
			c.orbR, c.orbAt = R, p
		end)
		-- воздух дрожит, пыль отползает, мелкие камешки поднимаются. Взрывной волны ещё нет
		when(0.06, function()
			if not lib.alive(rig) then
				return
			end
			local color, mat = kit.stuff(c.feet)
			Swell.dust(c.feet, LOW and 4 or 9, 1.5 * k, 7, 1.2 * k, color)
			local n = math.ceil((LOW and 5 or 14) * (tune.stones or 1))
			for i = 1, n do
				when((wind - 0.1) * i / n, function()
					if lib.alive(rig) and not c.free then
						local a = i * 2.4
						local p = c.feet + V(math.cos(a), 0, math.sin(a)) * (2.5 + 5 * ((i * 0.618) % 1)) * k
						Forms.fling("qrock" .. i % 6 + 1, p + V(0, 0.2, 0), V(0, 7 + 6 * ((i * 0.38) % 1), 0), 0.35 + 0.5 * ((i * 0.77) % 1), Swell.shade(color), { mat = mat, g = 20, floor = p.Y + 0.1, life = 1, spin = 4 })
					end
				end)
			end
		end)
		if Swell.lamp then
			Swell.lamp(wind + out, 26, Config.ICE, function(t)
				return lib.alive(rig) and fist(rig) + V(0, 1.5, 0) or nil, 2.6 * ss(form[1], wind, t) + 3 * ss(wind - 0.02, wind, t)
			end)
		end
		-- передняя нога встала: земля это почувствовала
		when(wind * 0.88, function()
			if lib.alive(rig) and not (rig.inAir or (rig.airW or 0) > 0.4) then
				local color, mat = kit.stuff(c.feet)
				local at = lib.ground(c.feet + c.dir * 3 * k)
				Swell.dust(at, LOW and 5 or 10, 1.2 * k, 17, 1.4 * k, color)
				Swell.rocks(at + V(0, 0.3, 0), color, mat, { n = LOW and 4 or 9, r = 1.4 * k, speed = 20, size = 0.7 * k, slab = 0.3, open = true })
			end
		end)
	end

	---------------------------------------------------------------------------
	-- КУДА летит сфера и где лопнет. Летит в прицел, а не по дуге
	local function aim(shapes, c)
		local first, boom = shapes[1], nil
		for _, s in shapes do
			boom = s.boom and s or boom
		end
		local goal = boom.a
		local from = c and lib.alive(c.rig) and fist(c.rig) or first.a
		local way = goal - from
		local dir = way.Magnitude > 2 and way.Unit or first.d
		-- точка прицела внутри камня: лопнет там, где вошла
		local hit = kit.cast(from, way)
		local depth = hit and (goal - hit.Position).Magnitude or 0
		if depth > 2.5 and depth < boom.r * 2 then
			goal = hit.Position
		end
		return from, goal, dir, boom
	end

	function Seismic.burst(shapes, c, heroId, focus)
		local tune = Seismic.Cine or {}
		local out = tune.out or S.Seis.out
		local rig = c and c.rig
		local k = c and c.k or 1.5
		local q = tune.quality and Config.Quality[tune.quality] or Seismic.quality()
		local _, goal, dir, boom = aim(shapes, c)
		local flash = Shake.flash()
		local near = Shake.near(shapes[1].a, 70)

		-- УДАР ПО ВОЗДУХУ: пространство раскололось ровно там, где встали костяшки
		local knuckle = (rig and lib.alive(rig) and fist(rig) or shapes[1].a) + dir * 0.9 * k
		local feet = c and c.feet or lib.ground(shapes[1].a)
		do
			-- плоскость поперёк удара, но чуть довёрнута к камере: с ребра её не видно
			local to = knuckle - env.eye()
			to = to.Magnitude > 1 and to.Unit or dir
			if to:Dot(dir) < 0 then
				to = -to
			end
			local face = dir:Lerp(to, tune.face or math.abs(to:Dot(dir)) < 0.45 and 0.45 or 0.18)
			local cf = CFrame.lookAt(knuckle, knuckle + face, math.abs(face.Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis)
			Fracture(cf, Config.Web * math.sqrt(k / 1.5) * (tune.web or 1), { life = tune.webLife or 1.0, hold = tune.webHold or 0.38, slow = tune.webSlow, push = dir * 46, floor = feet.Y + 0.2 })
			Light.flare(knuckle, 5 * k * (0.4 + 0.6 * flash), Config.WHITE, 0.12, { long = 1.3 })
			local ring = CFrame.lookAt(knuckle, knuckle + dir, math.abs(dir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(math.pi / 2, 0, 0)
			Light.ripple(ring, 1.5 * k, 10 * k, 0.4 * k, Config.WHITE, 0.26) -- кольцо сжатого воздуха
			Light.ripple(ring, 1 * k, 6 * k, 0.2 * k, Config.CYAN, 0.34, { wait = 0.03 })
			local color, mat = kit.stuff(feet)
			if not (rig and (rig.inAir or (rig.airW or 0) > 0.4)) then
				Fx.Dust.plume(feet + lib.flatDir(dir) * 3 * k + V(0, 0.8, 0), (lib.flatDir(dir) + V(0, 0.25, 0)).Unit, LOW and 2 or 5, { size = 7, speed = 40, life = 0.8, spread = 40, color = color, grain = true })
				Swell.dust(feet, LOW and 5 or 12, 2 * k, 30, 1.5 * k, color)
				Swell.rocks(feet + V(0, 0.3, 0), color, mat, { n = LOW and 5 or 14, r = 2.6 * k, speed = 24, size = 0.7 * k, slab = 0.2, open = true })
			end
			kit.light(knuckle, Config.ICE, 30, 5 * flash, 0.3)
		end
		Audio.at(heroId, "x1", knuckle)
		if focus then
			Cine.hold(10, out + 0.5)
			Shake.play("punch")
			Shake.play("fracture")
			if not tune.out then
				task.delay(0.02, function() -- кулак на миг упёрся: короткая остановка, догоняем её тут же
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.045)
				end)
				Fx.sync(out + 0.3)
			end
		else
			Fx.addShake(0.4 * near, knuckle)
		end

		-- ЗЕМЛЮ под взрывом смотрим заранее, пока сфера летит
		local g = lib.ground(goal + V(0, 2, 0))
		local onLand = math.abs(g.Y - goal.Y) < boom.r * 0.9
		local R = Config.Blast * (tune.blast or 1)
		local dist = (goal - (rig and lib.alive(rig) and rig.frames.root * Vector3.zero or knuckle)).Magnitude
		R = math.clamp(math.min(R, dist * 0.96), boom.r * 1.35, R)
		local crater = math.clamp(R * Config.Crater / Config.Blast, boom.r * 0.95, Config.Crater * (tune.blast or 1))
		local calm = tune.calm or S.Seis.calm
		local lift
		local ground = onLand and Ground.new(g, { q = q, R = crater, rig = rig, calm = calm, lift = function(...)
			if lift then
				lift(...)
			end
		end }) or nil

		when(out, function()
			-- ВЫПУСК: сфера отделилась от кулака и дальше живёт сама
			local from = c and c.orbAt and lib.alive(rig) and c.orbAt or knuckle
			if c then
				c.free = true
			end
			local fly = math.max(0.03, (tune.fly or boom.t - S.Seis.out) )
			local top = onLand and V(goal.X, math.max(goal.Y, g.Y + math.min(S.Seis.orb * 0.6, 3)), goal.Z) or goal
			local p = Projectile.launch({ from = from + (top - from).Unit * 1.2, to = top, fly = fly, R = S.Seis.orb, q = q })
			Seismic.last = p -- для тестов
			Light.ripple(CFrame.lookAt(from, top) * CFrame.Angles(math.pi / 2, 0, 0), S.Seis.orb * 0.8, S.Seis.orb * 2.6, 0.4, Config.WHITE, 0.3)
			local wind = Audio.loop(heroId, "f1", from)
			local felt = false
			if Swell.lamp then
				Swell.lamp(fly, 40, Config.ICE, function(t)
					return Projectile.at(p, t) + V(0, 2, 0), 4
				end)
			end
			Forms.act(fly + 0.2, nil, function(t)
				if ground then
					ground.scan(LOW and 8 or 14)
				end
				if not felt and Shake.near(Projectile.at(p, t), 26) > 0.5 and not focus then
					felt = true
					Shake.play("flight", near)
				end
			end)
			if focus then
				Shake.play("flight", 0.8)
			end

			when(fly, function()
				-- ВЗРЫВ
				Audio.stop(wind, 0.1)
				Audio.at(heroId, "b1", top)
				local heart = onLand and V(top.X, g.Y + R * 0.1, top.Z) or top
				Explosion(heart, R, { ground = onLand and g or nil, dir = dir, q = q, flash = flash, crater = crater })
				local feel = math.max(Shake.near(heart, 190), focus and 0.55 or 0)
				Shake.play("explosion", feel)
				if focus then
					Cine.night(tune.night or 0.42, tune.dark or 1.3, Config.DEEP)
				end
				if Swell.lamp then
					Swell.lamp(1.1, 90, Config.ICE, function(t)
						return heart + V(0, 9, 0), 11 * flash * math.exp(-t * 4)
					end)
				end
				if not ground then
					return -- лопнула в небе: земли рядом нет, волнам идти не по чему
				end
				-- ЗЕМЛЕТРЯСЕНИЕ
				Seismic.land = ground -- для тестов
				ground.scan(LOW and 40 or 90)
				local rough = ground.judge()
				if rough then
					ground.blocks(calm + 0.6)
				end
				if dir.Y < -0.75 then -- бил под себя и провалился в яму: верха не видно, поэтому волны бьют и по дну, где он стоит
					for i, p in S.Seis.pulses do
						when(p.at, function()
							if lib.alive(rig) then
								local at = lib.ground(rig.frames.root * Vector3.zero + V(0, 2, 0))
								local color, mat = kit.stuff(at)
								Light.ripple(CF(at + V(0, 0.5, 0)), 1, 9 + 4 * i, 0.3 + 0.15 * i, Config.WHITE, 0.3)
								Swell.dust(at, LOW and 4 or 9, 2 * k, 16 + 5 * i, 1.4 * k, color)
								Swell.rocks(at + V(0, 0.3, 0), color, mat, { n = LOW and 4 or 8 + 3 * i, r = 3 * k, speed = 15 + 6 * i, size = (0.6 + 0.3 * i) * k, slab = 0.3, open = true })
							end
						end)
					end
				end
				lift = Wave(g, { hero = heroId, q = q, flat = not rough, shake = true, calm = calm })
				Forms.act(tune.stay or calm + 1.7, { { give = function()
					ground.bag:clean()
				end } }, function(t)
					ground.scan(LOW and 8 or 14)
					ground.step(t)
				end)
			end)
		end)
	end
	return Seismic
end
