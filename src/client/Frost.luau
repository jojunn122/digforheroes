-- ЛЁД И ДУХ (Skarn): рывок с разрезами (lunge), кольца шипов (spikes) и волны крика (wail).
-- Следы за саблей, частицы, силуэты и борозду берём из Blade.kit. Самого демона рисует Demon.luau.
local Debris = game:GetService("Debris")

return function(Fx, part, tween, Blade)
	local Frost = {}
	local kit = Blade.kit
	local rng = Random.new()
	local hex = Color3.fromHex
	local GLASS, CYL = Enum.Material.Glass, Enum.PartType.Cylinder
	local ICE, PALE, WHITE, SOUL = hex("7FD8FF"), hex("CFF3FF"), hex("FFFFFF"), hex("2CE6CF")
	local LOW = kit.QUALITY < 1 -- телефон
	local Demon = require(script.Parent.Demon)(part, kit)

	-- лежит на земле плашмя
	local function flatDisc(pos, r, color, tr)
		return part(Vector3.new(0.08, r * 2, r * 2), CFrame.new(pos + Vector3.new(0, 0.06, 0)) * CFrame.Angles(0, 0, math.pi / 2), color, tr, CYL)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Frost.swing(rig, kind, shapes, wind)
		local s = shapes[1]
		if kind == "wail" then
			rig:slash(kind, wind, s.d)
			return Demon.summon(rig, shapes, wind)
		end
		Blade.swing(rig, kind, s, wind)
		-- снежинки стягиваются к герою
		kit.gather(s.a, 8 * rig.scale, wind, WHITE, ICE, rig.scale)
		if kind == "spikes" then
			-- иней расползается под ногами
			local at = kit.ground(s.a)
			if not at then
				return
			end
			local disc = flatDisc(at, 0.5, PALE, 0.35)
			tween(disc, wind, { Size = Vector3.new(0.08, s.r * 1.7, s.r * 1.7) })
			Debris:AddItem(disc, wind + 0.05)
			local n = LOW and 3 or 9
			for i = 1, n do
				local cf = CFrame.new(at + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, i / n * math.pi * 2 + rng:NextNumber(-0.3, 0.3), 0)
				local len = s.r * rng:NextNumber(0.7, 1)
				local ray = part(Vector3.new(0.35, 0.06, 0.2), cf, WHITE, 0.1)
				tween(ray, wind, { Size = Vector3.new(0.12, 0.06, len), CFrame = cf * CFrame.new(0, 0, -len / 2) })
				Debris:AddItem(ray, wind + 0.05)
			end
		end
	end

	---------------------------------------------------------------------------
	-- РЫВОК: щелчок сабли, потом разрезы раскрываются один за другим
	local CUTS = LOW and 3 or 5
	local function cut(pos, d, r, i)
		local cf = kit.look(pos, d) * CFrame.Angles(0, 0, (i % 2 == 0 and 1 or -1) * rng:NextNumber(0.45, 1.05))
		local len = r * rng:NextNumber(2.2, 2.9)
		for layer, o in { { WHITE, 0.07, 0 }, { ICE, 0.24, 0.45 } } do
			local bar = part(Vector3.new(len * 0.08, r * o[2], 0.18 * layer), cf, o[1], o[3])
			tween(bar, 0.12, { Size = Vector3.new(len, r * o[2], 0.18 * layer) }, Enum.EasingStyle.Back)
			task.delay(0.2, tween, bar, 0.12, { Size = Vector3.new(len * 1.1, 0.05, 0.05), Transparency = 1 })
			Debris:AddItem(bar, 0.34)
		end
		kit.puff(pos, 6, { color = WHITE, color2 = ICE, size = 0.8, life = 0.35, speed = 20 })
		task.delay(0.22, function()
			for k = -1, 1 do
				Fx.chunks((cf * CFrame.new(k * len * 0.32, 0, 0)).Position, k == 0 and WHITE or ICE, LOW and 1 or 2, 22, GLASS, 0.6)
			end
		end)
	end

	local function lunge(s, heroId, focus)
		-- белый след от рывка
		local len = (s.b - s.a).Magnitude
		local mid = kit.look((s.a + s.b) / 2, s.d)
		local streak = part(Vector3.new(0.35, 0.35, len), mid, PALE, 0.15)
		tween(streak, 0.3, { Size = Vector3.new(0.05, 0.05, len), Transparency = 1 })
		Debris:AddItem(streak, 0.35)
		task.delay(s.t - 0.1, Fx.heroSound, heroId, "c1", s.a)
		for i = 1, CUTS do
			task.delay(s.t + (i - 1) * 0.055, function()
				local pos = s.a:Lerp(s.b, (i - 0.4) / CUTS)
				cut(pos, s.d, s.r, i)
				Fx.heroSound(heroId, "h1", pos, 0.9 + i * 0.07)
				if i == 1 then
					Fx.addShake(0.55, s.a)
					kit.groove(s.a, s.b, s.r, WHITE, ICE, hex("2B5F7A"))
					kit.light(s.a:Lerp(s.b, 0.5), ICE, math.min(40, s.r * 7), 5, 0.45)
					if focus then
						Fx.stopUntil = os.clock() + 0.06
					end
				end
			end)
		end
	end

	---------------------------------------------------------------------------
	-- ШИПЫ. Каждый растёт с перелётом, стоит, трескается и осыпается
	local LIMIT = 48 -- больше шипов одновременно не бывает
	local STAND = 0.6
	local spikes = {}

	local function backOut(k)
		return 1 + 2.7 * (k - 1) ^ 3 + 1.7 * (k - 1) ^ 2
	end

	local function growSpike(center, ang, dist, h, w, wait)
		if #spikes >= LIMIT then
			return
		end
		local out = Vector3.new(math.cos(ang), 0, math.sin(ang))
		local tilt = rng:NextNumber(0.12, 0.5)
		-- наклон наружу, вокруг себя повёрнут как попало
		local rot = CFrame.lookAt(Vector3.zero, out) * CFrame.Angles(-tilt, 0, rng:NextNumber(-0.2, 0.2)) * CFrame.Angles(0, rng:NextNumber(0, 6.28), 0)
		local v = { t = -wait, h = h, w = w, at = center + out * dist, rot = rot, look = 0, parts = {} }
		v.parts[1] = part(Vector3.one * 0.1, CFrame.new(v.at), rng:NextNumber() < 0.5 and ICE or PALE, 1, nil, GLASS, "CornerWedgePart")
		v.parts[2] = part(Vector3.one * 0.1, CFrame.new(v.at), WHITE, 1, nil, nil, "CornerWedgePart")
		table.insert(spikes, v)
	end

	local function stepSpikes(dt)
		for i = #spikes, 1, -1 do
			local v = spikes[i]
			v.t += dt
			if v.t < 0 then
				continue
			end
			-- блоки под шипами ломаются, поэтому землю ищем заново
			if v.t >= v.look then
				v.look = v.t + 0.12
				local g = kit.ground(v.at + Vector3.new(0, 2, 0))
				v.goal = g and g.Y or v.goal or v.at.Y
				v.y = v.y or v.goal
			end
			v.y += (v.goal - v.y) * math.min(1, dt * 14)
			local base = Vector3.new(v.at.X, v.y, v.at.Z)
			if v.t > STAND then
				table.remove(spikes, i)
				local mid = base + v.rot.UpVector * v.h * 0.45
				Fx.chunks(mid, PALE, 2, 20, GLASS, 0.9)
				for _, p in v.parts do
					p:Destroy()
				end
				-- гаснущий иней
				local mark = flatDisc(Vector3.new(base.X, v.goal, base.Z), v.w * rng:NextNumber(1, 1.5), PALE, 0.35)
				tween(mark, 1.4, { Transparency = 1 })
				Debris:AddItem(mark, 1.45)
				continue
			end
			local k = v.t < 0.24 and math.max(0.03, backOut(v.t / 0.24)) or 1
			local crack = v.t > STAND - 0.12
			local h = v.h * k
			local cf = CFrame.new(base) * v.rot * CFrame.new(0, h / 2 - v.w * 0.35, 0)
			if crack then
				cf *= CFrame.Angles(rng:NextNumber(-0.05, 0.05), 0, rng:NextNumber(-0.05, 0.05))
				v.parts[1].Color = WHITE
			end
			v.parts[1].Size, v.parts[1].CFrame, v.parts[1].Transparency = Vector3.new(v.w, h, v.w), cf, 0.25
			v.parts[2].Size, v.parts[2].CFrame, v.parts[2].Transparency = Vector3.new(v.w * 0.5, h * 0.75, v.w * 0.5), cf * CFrame.new(v.w * 0.12, -h * 0.1, -v.w * 0.12), 0.1
		end
	end

	local function glacier(s, heroId)
		local at = kit.ground(s.a) or s.a
		local big = s.r / 10
		local turn = rng:NextNumber(0, 6.28)
		for ring, n in LOW and { 3, 5, 7 } or { 4, 7, 11 } do
			for i = 1, n do
				local ang = turn + ring * 0.7 + (i + rng:NextNumber(-0.25, 0.25)) / n * math.pi * 2
				local dist = s.r * (ring * 0.31 - 0.08) + rng:NextNumber(-0.6, 0.6)
				-- в середине выше, к краю ниже
				growSpike(at, ang, dist, (8.5 - ring * 1.4) * rng:NextNumber(0.7, 1.15) * big, rng:NextNumber(1.3, 2.1) * big, (ring - 1) * 0.09 + rng:NextNumber(0, 0.03))
			end
			task.delay((ring - 1) * 0.09, Fx.addShake, 0.45 + ring * 0.12, s.a)
		end
		kit.puff(at, 26, { color = WHITE, color2 = ICE, size = 1.2, life = 0.6, speed = 30 })
		kit.puff(at, 10, { texture = kit.PUFF, color = PALE, size = 2, size2 = 4, tr = 0.6, life = 0.8, speed = 14 })
		kit.light(at + Vector3.new(0, 3, 0), ICE, math.min(45, s.r * 3.5), 6, 0.7)
		Fx.heroSound(heroId, "g2", s.a)
		task.delay(STAND, Fx.heroSound, heroId, "h2", s.a)
	end

	---------------------------------------------------------------------------
	-- ВОЛНЫ КРИКА: светящееся кольцо бежит по земле до края волны
	local waves = {}
	local RUN = 0.32 -- столько волна бежит до края; урон приходит чуть раньше, через LEAD
	local LEAD = 0.2

	local function wave(s, i, heroId)
		local n = LOW and 6 or 16
		local v = { s = s, t = 0, parts = {} }
		for k = 1, n do
			v.parts[k] = part(Vector3.one, CFrame.new(s.a), k % 2 == 0 and SOUL or PALE, 0.2)
		end
		table.insert(waves, v)
		local bubble = part(Vector3.one * 2, CFrame.new(s.a), SOUL, 0.82, Enum.PartType.Ball)
		tween(bubble, RUN + 0.1, { Size = Vector3.one * s.r * 2, Transparency = 1 })
		Debris:AddItem(bubble, RUN + 0.15)
		kit.puff(s.a, 14, { texture = kit.PUFF, color = SOUL, size = 2, size2 = 5, tr = 0.65, life = 0.7, speed = s.r * 2 })
		kit.light(s.a + Vector3.new(0, 4, 0), SOUL, math.min(55, s.r * 3), 4 + i, 0.4)
		Fx.heroSound(heroId, "h3", s.a, 1.12 - i * 0.12)
		Fx.addShake(0.35 + i * 0.27, s.a)
	end

	local function stepWaves(dt)
		for i = #waves, 1, -1 do
			local v = waves[i]
			v.t += dt
			local k = math.min(1, v.t / RUN)
			if k >= 1 then
				table.remove(waves, i)
				for _, p in v.parts do
					p:Destroy()
				end
				continue
			end
			local r = v.s.r * (1 - (1 - k) ^ 2)
			local n = #v.parts
			for j, p in v.parts do
				local a = j / n * math.pi * 2
				p.Size = Vector3.new(0.5 + 1.2 * (1 - k), 0.4 + 2.8 * (1 - k), r * 6.4 / n + 0.2)
				p.CFrame = CFrame.new(v.s.a + Vector3.new(math.cos(a) * r, -0.8, math.sin(a) * r)) * CFrame.Angles(0, -a, 0)
				p.Transparency = 0.2 + 0.8 * k * k
			end
		end
	end

	-- focus: свой удар или удар босса по нам
	function Frost.burst(shapes, kind, heroId, focus)
		if kind == "lunge" then
			lunge(shapes[1], heroId, focus)
		elseif kind == "spikes" then
			glacier(shapes[1], heroId)
		else
			for i, s in shapes do
				task.delay(math.max(0, s.t - LEAD), wave, s, i, heroId)
			end
		end
	end

	function Frost.step(dt)
		stepSpikes(dt)
		stepWaves(dt)
		Demon.step(dt)
	end

	return Frost
end
