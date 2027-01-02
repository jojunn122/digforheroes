-- ПРОБУЖДЕНИЕ, механика мира 2 (кнопка Awaken, считает server/Wills). Осколок вспыхивает у груди и уходит в героя, на пол-лица собирается маска,
-- вокруг встаёт столб силы, а потом до конца действия за спиной горит тёмное пламя, у ног ходят кольца, вокруг висят кристаллы.
-- play(e, time, get, rigOf, mine): e.gone значит кончилось раньше (WillFx.off). mine: экран темнеет только у того, кто включил
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Trinkets = require(Shared.Trinkets)

return function(Fx, part)
	local Awaken = {}
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local LOW = kit.QUALITY < 1
	local V, CF, ANG, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
	local sin, cos, min, max = math.sin, math.cos, math.min, math.max
	local hex, M = Color3.fromHex, Enum.Material
	local WHITE = Color3.new(1, 1, 1)
	local VOID, DEEP, GLOW, PALE = hex("120828"), hex("3A1A9C"), hex("7A3DFF"), hex("CDB8FF")
	local SHAPE = { ball = Enum.PartType.Ball, cyl = Enum.PartType.Cylinder }
	local HIDE = CF(0, 1e4, 0)
	local rng = Random.new()
	local ss, over = Forms.ss, Forms.over

	-- вещь из Trinkets деталями: put(cf, k) ставит её целиком
	local function thing(list, limit)
		local parts = {}
		for i, q in list do
			if i > (limit or 1e3) then
				break
			end
			local p = part(q.size, HIDE, q.color, q.tr, SHAPE[q.shape], q.mat or M.SmoothPlastic, q.shape == "wedge" and "WedgePart" or nil)
			parts[i] = p
		end
		return { parts = parts, put = function(cf, k, each)
			for i, p in parts do
				local q = list[i]
				local at = each and each(i) or CF()
				p.Size, p.CFrame = q.size * k, cf * at * CF(q.cf.Position * k) * q.cf.Rotation
			end
		end, give = function()
			for _, p in parts do
				p:Destroy()
			end
		end }
	end

	function Awaken.play(e, time, get, rigOf, mine)
		local root = get()
		if not root then
			return
		end
		local function body()
			local now = get()
			return now and now.CFrame or nil
		end
		local function foot()
			local now = get()
			return now and now.CFrame.Position - V(0, 2.8, 0) or nil
		end
		-- голова: у модели героя и у скина игрока своя
		local function head()
			local rig = rigOf()
			local J = rig and (rig.G or rig.frames)
			if J and J.head then
				return J.head, rig.scale or 1
			end
			local now = body()
			return now and now * CF(0, 1.9, 0), 1
		end
		if mine then
			Fx.Cine.night(0.62, 1.25, hex("0E0626"))
			Fx.Cine.punch(-3)
		end
		Fx.sound("good", 0.55)

		-- 1. осколок у груди: вырос, закрутился и ушёл внутрь
		local shard = thing(Trinkets.treasure("shard"), LOW and 26 or nil)
		local halo = Light.board("glow", { bright = 1.6, z = 1 })
		local IN = 0.5
		Forms.act(IN, { halo, shard }, function(t, k)
			local at = body()
			if not at then
				return true
			end
			local far = 2.6 * (1 - ss(0.55, 1, k))
			local spot = at * CF(0, 0.6 + 1.2 * (1 - ss(0.5, 1, k)), -far)
			local z = 0.34 * over(min(1, t / 0.16)) * (1 - 0.8 * ss(0.75, 1, k))
			shard.put(spot * ANG(0, PI + t * 9, 0.2 * sin(t * 8)), z)
			Light.show(halo, spot.Position, 5 + 5 * k, GLOW, 0.3)
		end)
		-- к груди стягиваются нити
		for i = 1, LOW and 4 or 12 do
			local h, d = Light.line("glow", { bright = 1.6 }), rng:NextUnitVector()
			Forms.act(0.26, { h }, function(_, k)
				local at = body()
				if not at then
					return true
				end
				local c = at.Position + V(0, 0.5, 0)
				Light.put(h, c + d * 9 * (1 - k), c + d * (9 * (1 - k) + 2.6 * sin(k * PI)), 0.1, 0.42, i % 3 == 0 and WHITE or PALE, 0, 0.8)
			end, 0.03 * i)
		end

		-- 2. вспышка: столб, корона тёмного пламени, кольца, обломки
		Forms.act(1e9, {}, function(t)
			if t < IN - 0.02 then
				return nil
			end
			local g = foot()
			if not g or e.gone then
				return true
			end
			Fx.sound("roar", 1.4)
			Fx.addShake(0.8, g)
			Fx.addGlow(0.5, g)
			if mine then
				Fx.Cine.punch(6)
			end
			-- всё яркое стоит за героем, если смотреть из камеры, а корона низкая: его самого видно всю вспышку
			local eye = workspace.CurrentCamera and workspace.CurrentCamera.CFrame.Position or g
			local off = V(g.X - eye.X, 0, g.Z - eye.Z)
			off = off.Magnitude > 0.5 and off.Unit * 5 or Vector3.zero
			Light.flare(g + V(0, 3.2, 0) + off * 1.4, 22, PALE, 0.3)
			kit.light(g + V(0, 4, 0), GLOW, 40, 4, 0.6)
			local a, b = Light.line("glow", { bright = 1.8, z = -3 }), Light.line("solid", { bright = 2.2, z = -3 })
			Forms.act(0.55, { a, b }, function(_, k)
				local q, now = 1 - ss(0.3, 1, k), foot()
				if not now then
					return true
				end
				now += off
				local top = now + V(0, 60 * min(1, k * 7), 0)
				Light.put(a, now - V(0, 3, 0), top, 13 * q, 8 * q, GLOW, 0.25, 0.95)
				Light.put(b, now, top, 1.9 * q, 0.5 * q, WHITE, 0.05, 0.9)
			end)
			for i = 0, 1 do
				Forms.blow("crown", { core = i == 0 and PALE or GLOW, color = i == 0 and GLOW or DEEP, edge = VOID, edgeTr = 0, life = 0.42 + 0.14 * i, wait = 0.05 * i, at = function(k)
					local z = over(min(1, k * 3))
					return CF(g) * ANG(0, i * 0.7, 0), V(6 + 3 * i, 2.6 - 0.7 * i, 6 + 3 * i) * (0.6 + 0.4 * z + 0.25 * k)
				end })
			end
			Forms.blow("surge", { core = PALE, color = GLOW, edge = VOID, edgeTr = 0, life = 0.55, at = function(k)
				local r = 3 + 17 * (1 - (1 - k) ^ 2.4)
				return CF(g + V(0, 0.1, 0)) * ANG(0, k, 0), V(r, 2.2 * min(1, k * 8), r)
			end })
			for i = 1, 3 do
				Light.ripple(CF(g + V(0, 0.4 + 1.6 * (i - 1), 0)), 2, 12 + 5 * i, 0.9, i == 2 and WHITE or PALE, 0.6, { wait = 0.07 * i })
			end
			local color, mat = kit.stuff(g + V(0, 1, 0))
			for i = 1, LOW and 5 or 14 do
				local q = i * 2.4
				local d = V(cos(q), 0, sin(q))
				Forms.fling("cobble" .. i % 3 + 1, g + d * 2.4 + V(0, 0.5, 0), d * rng:NextNumber(12, 24) + V(0, rng:NextNumber(18, 36), 0), rng:NextNumber(0.6, 1.3), color, { mat = mat, g = 80, floor = g.Y + 0.2, life = 1.1 })
				Forms.fling("shard" .. i % 3 + 1, g + d * 1.5 + V(0, 3, 0), d * rng:NextNumber(14, 26) + V(0, rng:NextNumber(4, 20), 0), rng:NextNumber(0.8, 1.6), i % 2 == 0 and GLOW or PALE, { mat = M.Neon, g = 50, floor = g.Y + 0.2, life = 0.8 })
			end
			Forms.cracks(g + V(0, 0.1, 0), 8, 9, 1.8, VOID, GLOW)
			return true
		end)

		-- 3. маска: куски слетаются к лицу, держится до конца, потом рассыпается
		local list = Trinkets.worn("wake").tHead
		local mask, from, gone = thing(list), {}, nil
		for i in list do
			from[i] = rng:NextUnitVector() * rng:NextNumber(2.5, 5)
		end
		Forms.act(time + 0.5, { mask }, function(t)
			if (e.gone or t > time) and not gone then
				gone = t
			end
			local cf, s = head()
			if not cf or gone and t > gone + 0.35 then
				return true
			end
			local k = ss(IN - 0.05, IN + 0.3, t)
			if k <= 0 then
				return nil
			end
			local out = gone and ss(0, 0.35, t - gone) or 0
			mask.put(cf, 1.04 * s * (1 - out), function(i)
				local d = from[i] * ((1 - k) ^ 2 + 1.2 * out)
				return CF(d) * ANG((1 - k) * i, (1 - k) * 3, 0)
			end)
			return nil
		end, 0)

		-- 4. сила держится: пламя за спиной, кольца у ног, кристаллы, свет
		local flames, n = {}, LOW and 3 or 7
		local held, seeds = {}, {}
		for i = 1, n do
			local dark, lit = Forms.take("lick" .. i % 3 + 1, VOID, M.SmoothPlastic, 0.1), Forms.take("lick" .. i % 3 + 1, i % 2 == 0 and GLOW or DEEP, M.Neon, 0.25)
			Forms.put(dark, HIDE, Vector3.one)
			Forms.put(lit, HIDE, Vector3.one)
			flames[i] = { dark, lit }
			table.insert(held, dark)
			table.insert(held, lit)
			seeds[i] = rng:NextNumber(0, 6)
		end
		local gems = {}
		for i = 1, LOW and 3 or 6 do
			gems[i] = Forms.take("shard" .. i % 3 + 1, i % 2 == 0 and PALE or GLOW, M.Neon, 0)
			Forms.put(gems[i], HIDE, Vector3.one)
			table.insert(held, gems[i])
		end
		local back, hoop, hoop2 = Light.board("glow", { bright = 1.3, z = -1.5 }), Light.hoop("solid", { bright = 1.4 }), Light.hoop("solid", { bright = 1.2 })
		local lamp = part(Vector3.one * 0.2, HIDE, WHITE, 1)
		local bulb = Instance.new("PointLight")
		bulb.Color, bulb.Range, bulb.Brightness, bulb.Parent = GLOW, 22, 0, lamp
		table.insert(held, back)
		table.insert(held, hoop)
		table.insert(held, hoop2)
		table.insert(held, { give = function()
			lamp:Destroy()
		end })
		local spark, ends = 0, nil
		Forms.act(time + 0.6, held, function(t, _, dt)
			if (e.gone or t > time) and not ends then
				ends = t
			end
			local at, g = body(), foot()
			if not at or ends and t > ends + 0.4 then
				return true
			end
			-- под конец мигает: видно, что время выходит
			local on = ss(IN, IN + 0.35, t) * (ends and 1 - ss(0, 0.4, t - ends) or 1) * (t > time - 2.5 and 0.75 + 0.25 * sin(t * 16) or 1)
			local flat = CFrame.lookAt(g, g + V(at.LookVector.X, 0, at.LookVector.Z + 1e-4))
			for i, h in flames do
				-- веером за спиной, языки лижут вверх и опадают
				local u = n > 1 and (i - 1) / (n - 1) * 2 - 1 or 0
				local flick = 0.75 + 0.25 * sin(t * 9 + seeds[i]) + 0.14 * sin(t * 17 + seeds[i] * 2)
				local tall = (8 - 2.6 * math.abs(u)) * flick * on
				local cf = flat * CF(u * 2.1, 0.5 + 0.4 * math.abs(u), 1.25 - 0.5 * math.abs(u)) * ANG(0.12, 0, -u * 0.5 + 0.08 * sin(t * 6 + i))
				Forms.put(h[1], cf, V(2.0, max(0.01, tall), 1.2) * V(on, 1, on))
				Forms.put(h[2], cf * CF(0, 0, -0.12), V(1.3, max(0.01, tall * 0.78), 0.9) * V(on, 1, on))
			end
			for i, h in gems do
				local a = t * 1.7 + i / #gems * TAU
				local p = at.Position + V(cos(a) * 3.6, 0.3 + 1.4 * sin(t * 1.3 + i * 2), sin(a) * 3.6)
				Forms.put(h, CF(p) * ANG(t * 2 + i, a, 0.4), V(0.8, 1.2, 0.8) * on)
			end
			Light.show(back, at.Position - at.LookVector * 1.2 + V(0, 0.6, 0), (9 + 0.7 * sin(t * 7)) * on, GLOW, 0.55)
			local r = 2.8 + 0.3 * sin(t * 4)
			Light.putHoop(hoop, CF(g + V(0, 0.15, 0)) * ANG(0, t, 0), r, 0.22 * on, PALE, 0.15)
			local u = t * 0.8 % 1
			Light.putHoop(hoop2, CF(g + V(0, 0.15 + 5 * u, 0)), 2.6 - 0.8 * u, 0.2 * on * (1 - u), GLOW, 0.2)
			lamp.CFrame = CF(at.Position + at.LookVector * 2 + V(0, 1.5, 0))
			bulb.Brightness = Fx.lux(1.8) * on
			spark -= dt
			if spark <= 0 and not ends and t > IN then
				spark = LOW and 0.4 or 0.14
				kit.puff(g + V(rng:NextNumber(-1.6, 1.6), rng:NextNumber(0.3, 4), rng:NextNumber(-1.6, 1.6)), 3, { color = PALE, color2 = GLOW, size = 0.45, life = 0.9, speed = 3, up = 12 })
			end
			return nil
		end)
	end

	return Awaken
end
