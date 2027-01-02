-- TWIN LEVIATHANS (Hodrek), ульта в мире: её видят остальные игроки и сам герой после SKIP.
-- Это та же катсцена владельца (src/quake), только уменьшенная: те же позы (QuakePose), сферы на кулаках, удар в обе стороны, две волны и столкновение (Billow).
-- Старых волн больше нет: слово владельца (2027-01-02). Земля ходит настоящими блоками (Swell), трещины в Rift. Время в SkillShapes (S.Tsu*).
return function(Fx, kit, lib, Swell, Rift, fist)
	local Lev = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(Shared.SkillShapes)
	local Pose = require(script.Parent.QuakePose)
	local when = Swell.when
	local ss, ground, flatDir, alive = lib.ss, lib.ground, lib.flatDir, lib.alive
	local hex = Color3.fromHex
	local V, CF = Vector3.new, CFrame.new
	local LOW = kit.QUALITY < 1
	local UP = V(0, 1, 0)
	local CYAN, WHITE, LAMP = hex("60D0FF"), hex("ECFBFF"), hex("7FD8FF") -- краски сцены
	local rng = Random.new()
	local Billow = require(script.Parent.Billow)(Fx, LOW)
	Lev.billow = Billow
	local NAMES = { "root", "torso", "pelvis", "head", "armL", "foreL", "fistL", "armR", "foreR", "fistR", "legL", "shinL", "footL", "legR", "shinR", "footR" }
	local function jolt(k, pos)
		Fx.addShake(k * 0.7, pos)
	end
	-- волна по земле от точки at: блоки поднимаются и садятся
	local function shove(at, rig, high, rows, speed)
		Swell.run({ at = at, rows = rows, life = rows * S.Cell / speed + 0.5, rig = rig, tall = S.Cell * 3, calm = 1.4, clear = true, pale = 0.4, rim = 0.4, quick = true, move = function(col, t)
			local x = col.far - speed * t
			local y = high * math.exp(-(x / (x > 0 and 3.6 or 6)) ^ 2) * (1 - 0.6 * col.far / (rows * S.Cell + 6))
			return y, 0.02 * y * (x > 0 and 1 or -1)
		end })
	end

	-- lite: этот же удар прямо сейчас показывает катсцена. Закрыли её (SKIP), и в мире сразу видно всё с этой секунды
	function Lev.ready(c, shapes, wind, heroId, focus, lite)
		local rig = c.rig
		local crash = shapes[#shapes]
		local ok, Anim = pcall(Billow.anim)
		if not ok then
			warn("Twin Leviathans: " .. tostring(Anim))
			return
		end
		local E = Anim.Events
		local s = math.clamp(rig.scale, 1, 2.2)
		local big = rig.bare and s or s / 1.12 -- во сколько раз он больше героя сцены
		local function quiet()
			return shapes[1].off or not alive(rig) or lite and Fx.Scene.active
		end
		local hit = wind + S.TsuPunch -- секунда удара кулаками от нажатия
		local meet = wind + crash.t -- волны столкнулись
		-- секунда сцены для героя: приземлился и присел, скрестил руки, удар. Дальше один к одному
		local function show(t)
			return t < hit and E.Stomp + 0.1 + (E.DualImpact - E.Stomp - 0.1) * t / hit or E.DualImpact + t - hit
		end
		local function feet()
			local r = rig.frames.root
			local at = ground(r * Vector3.zero)
			return CFrame.lookAt(at, at + c.dir)
		end

		-- ТЕЛО: позы сцены поверх стойки
		local pose, out, J2 = Pose(rig, Anim), {}, {}
		local t0, till = os.clock(), meet + 0.25
		rig.puppet = function(J)
			local t = os.clock() - t0
			local w = ss(0, 0.18, t) * (1 - ss(till, till + 0.35, t))
			if t > till + 0.35 or not (rig.dancing or w < 1) then
				rig.puppet = nil
				return
			end
			pose(J2, rig.feetNow or feet(), show(t), out)
			for _, name in NAMES do
				J[name] = J[name] and J[name]:Lerp(J2[name], w) or J2[name]
			end
		end

		-- КУЛАКИ
		local fists, charged
		Forms.act(hit + 2.4, { { give = function()
			if fists then
				fists.drop(1)
			end
		end } }, function(t)
			if not alive(rig) then
				return true
			end
			if quiet() or not out.Left then
				return
			end
			if not fists then
				if fists == false or t > hit + 1 then
					return
				end
				fists = Billow.fists(feet(), big) or false
				if not fists then
					return
				end
			end
			local now = show(t)
			if not charged and now > E.ChargeStart and t < hit then
				charged = true
				fists.sound("Charge", feet().Position + UP * 3, 0.7, (E.DualImpact - E.Stomp) / hit, now - E.ChargeStart)
			end
			-- у скина игрока кисти свои: место берём настоящее, поворот из позы
			fists.update(now, CF(fist(rig, "L")) * out.Left.Rotation, CF(fist(rig, "R")) * out.Right.Rotation)
			if t < hit then
				jolt(0.25 * (t / hit) ^ 2, rig.frames.root * Vector3.zero)
			end
		end)
		-- бисенто в землю
		when(0.14, function()
			if quiet() then
				return
			end
			local g = feet().Position
			local tint, stuff = kit.stuff(g)
			Swell.rocks(g + UP * 0.4, tint, stuff, { n = LOW and 4 or 10, r = 2.2 * s, speed = 18, size = 0.6 * s, life = 0.9 })
			Swell.dust(g, LOW and 4 or 8, 2 * s, 14, 1.7 * s, tint)
			Fx.heroSound(heroId, "pl", g)
			jolt(0.5, g)
			shove(g, rig, 1.6, LOW and 3 or 4, 34)
		end)
		-- сила копится: земля под ним трескается, камни отрываются от земли
		when(hit * 0.45, function()
			if quiet() then
				return
			end
			local g = feet().Position
			local tint, stuff = kit.stuff(g)
			Rift.floor(g, 9 * s, { n = LOW and 6 or 9, life = hit * 0.55 + 0.3, wide = 0.45, hole = 0.3, tint = CYAN })
			for i = 1, LOW and 6 or 18 do
				when(hit * 0.5 * i / 18, function()
					if not quiet() then
						local a = i * 2.4
						Forms.fling("cobble" .. i % 3 + 1, g + V(math.cos(a), 0, math.sin(a)) * (2.6 + 5 * math.sqrt(i / 18)) * s, V(0, 9 + 5 * rng:NextNumber(), 0), rng:NextNumber(0.25, 0.8) * s, Swell.shade(tint), { mat = stuff, g = 24, floor = g.Y + 0.1, life = 1, spin = 4 })
					end
				end)
			end
			if focus then
				Cine.hold(-4, hit * 0.5)
			end
		end)
		-- УДАР В ОБЕ СТОРОНЫ
		when(hit, function()
			if quiet() then
				return
			end
			local at = feet()
			local g, across = at.Position, at.RightVector
			local tint, stuff = kit.stuff(g)
			rig.gust = 2
			if fists then
				fists.sound("Strike", g + UP * 3, 0.8)
				fists.sound("Quake", g, 0.7)
			end
			Rift.floor(g, 20 * s, { n = LOW and 9 or 15, life = 2, wide = 0.75, hole = 0.2, tint = CYAN })
			Light.ripple(CF(g + UP * 0.5), 2 * s, 34 * s, 0.5 * s, WHITE, 0.6)
			for _, x in { -1, 1 } do
				Swell.rocks(g + across * x * 3 * s + UP * 0.6, tint, stuff, { n = LOW and 6 or 18, r = 2.4 * s, speed = 50, size = 1.35 * s, slab = 0.35, life = 1.4 })
				Swell.dust(g + across * x * 6 * s, LOW and 3 or 8, 3 * s, 26, 3.4 * s, tint)
			end
			kit.light(g + UP * 5, LAMP, 56, 5, 0.45)
			jolt(1.5, g)
			if focus then
				task.delay(0.03, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.07)
				end)
				Cine.punch(13)
				Cine.hold(8, 0.6)
				Cine.quake(0.7, 0.7)
			end
			shove(g, rig, 7, LOW and 4 or 6, 54)
			for i = 1, 3 do -- ещё три толчка вслед, каждый глуше
				when(0.26 * i, function()
					if not quiet() then
						Swell.dust(g, LOW and 3 or 8, (5 + 4 * i) * s, 14, 2.4 * s, tint)
						jolt(0.95 - 0.2 * i, g)
						shove(g, rig, 4 - i, LOW and 3 or 6, 48)
					end
				end)
			end
		end)

		-- ДВЕ ВОЛНЫ встают по бокам, идут навстречу и сталкиваются
		local rise = wind + S.TsuRise
		local waves, pulled
		local after = (Billow.Over - Billow.Hit) / 1.2
		when(rise, function()
			if shapes[1].off or not alive(rig) then
				return
			end
			local g = ground(crash.a)
			local f = flatDir(crash.d)
			local origin = CFrame.lookAt(g, g + f)
			local span = meet - rise
			Forms.act(span + after, { { give = function()
				if waves then
					waves.drop(1.6)
				end
			end } }, function(t)
				if not alive(rig) then
					return true
				end
				if quiet() then
					return
				end
				if waves == nil then
					if t > span + 0.4 then
						waves = false -- сцену закрыли, когда волны уже сошлись: новые не строим
						return
					end
					waves = Billow.waves(origin, crash.W) or false
					if waves then
						waves.sound("Roar", g + UP * 10, 0.7)
					end
				end
				if not waves then
					return
				end
				if focus and not pulled then
					pulled = true
					Cine.pull(crash.W * 0.5, math.max(0.8, span - t + 1.4)) -- волны огромные: камера отходит, чтобы были видны обе
				end
				waves.update(t < span and Billow.Rise + (Billow.Hit - Billow.Rise) * t / span or Billow.Hit + (t - span) * 1.2)
				if t < span then
					jolt(0.05 + 0.4 * (t / span) ^ 2, g)
				end
			end)
		end)
		when(meet, function()
			if shapes[1].off or not alive(rig) then
				return
			end
			local g = ground(crash.a)
			Rift.floor(g, crash.r * 1.1, { n = LOW and 9 or 14, life = 2.2, wide = 0.9, hole = 0.2, tint = CYAN })
			if quiet() then
				return -- под катсценой в мире остаются только трещины
			end
			if waves then
				waves.sound("Crash", g + UP * 10, 0.9)
			end
			local tint, stuff = kit.stuff(g)
			rig.gust = 2
			Light.ripple(CF(g + UP), 3, crash.r * 2.2, 1, WHITE, 0.7)
			Swell.rocks(g + UP, tint, stuff, { n = LOW and 10 or 30, r = crash.r * 0.6, speed = 54, size = 2.2, slab = 0.4, up = { 0.7, 1.9 }, life = 1.7, open = true })
			Swell.dust(g, LOW and 6 or 14, crash.r * 0.8, 26, 5, tint)
			Fx.Dust.ring(g, crash.r * 0.7, LOW and 0.5 or 1.1, { color = tint:Lerp(WHITE, 0.35) })
			shove(g, rig, 8, LOW and 4 or 7, 46)
			jolt(1.6, g)
			if focus then
				task.delay(0.03, function()
					Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
				end)
				Cine.punch(14)
				Cine.quake(1, 1.1)
			end
		end)
		-- сцену пропустили уже после столкновения: блоки сломаны, но волны всё равно налетают и рушатся, иначе после SKIP было бы пусто
		if lite then
			when(meet + 0.4, function()
				Forms.act(16, nil, function()
					if Fx.Scene.active then
						return
					end
					if alive(rig) and os.clock() - (Fx.Scene.skipAt or -9) < 0.3 then
						local g = ground(crash.a)
						local late = Billow.waves(CFrame.lookAt(g, g + flatDir(crash.d)), crash.W)
						if late then
							local from, done = Billow.Hit - 0.9, false
							late.sound("Crash", g + UP * 10, 0.9)
							if focus then
								Cine.pull(crash.W * 0.5, 2)
							end
							Forms.act((Billow.Over - from) / 1.2, { { give = function()
								late.drop(1.6)
							end } }, function(t)
								late.update(from + t * 1.2)
								if not done and from + t * 1.2 > Billow.Hit then
									done = true
									jolt(1.6, g)
									Swell.dust(g, LOW and 6 or 14, crash.r * 0.6, 26, 5, (kit.stuff(g)))
								end
							end)
						end
					end
					return true
				end)
			end)
		end
	end

	return Lev
end
