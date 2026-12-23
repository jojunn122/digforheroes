-- ВОДА И ГРОЗА (Tilda): веер пузырей (bubbles), злая тучка с молниями (cloud), пузыри с неба (skyfall).
-- Всё время берём из фигур сервера: s.go, s.t, s.fall. Пузыри и молнии из пула готовых деталей.
-- Частицы, свет, след и «стягивание» капель берём из Blade.kit.
local Debris = game:GetService("Debris")

return function(Fx, part, tween, Blade)
	local Storm = {}
	local kit = Blade.kit
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF = Vector3.new, CFrame.new
	local GLASS, NEON, SLATE, FILM = Enum.Material.Glass, Enum.Material.Neon, Enum.Material.Slate, Enum.Material.ForceField
	local CYL, BALL = Enum.PartType.Cylinder, Enum.PartType.Ball
	local AQUA, WATER, WHITE, YELLOW, BOLT = hex("7FF3FF"), hex("3FB7E8"), hex("FFFFFF"), hex("FFD21F"), hex("9FD8FF")
	local CLOUD, CLOUD2, DARK, MOUTH = hex("2A1840"), hex("392353"), hex("150B22"), hex("0C0612")
	local LOW = kit.QUALITY < 1 -- телефон
	local HIDE = CF(0, 1e4, 0)

	---------------------------------------------------------------------------
	-- ПУЛ: детали не удаляются, а прячутся и ждут следующего скилла
	local pools = {}
	local function take(key, make)
		local list = pools[key]
		local p = list and table.remove(list)
		return p or make()
	end
	local function give(key, p)
		p.Transparency, p.CFrame = 1, HIDE
		pools[key] = pools[key] or {}
		if #pools[key] < 90 then
			table.insert(pools[key], p)
		else
			p:Destroy()
		end
	end
	-- шар, который можно сплющить: деталь-блок с мешем-сферой
	local function egg(color, mat)
		local p = part(Vector3.one, HIDE, color, 1, nil, mat)
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	local function newBubble()
		local p = egg(AQUA, GLASS)
		p.Reflectance = 0.25
		return p
	end
	local function newDot()
		return part(Vector3.one * 0.3, HIDE, WHITE, 1, BALL)
	end
	local function newSeg()
		return part(Vector3.one, HIDE, WHITE, 1)
	end
	local function newDisc()
		return part(V(0.08, 1, 1), HIDE, WHITE, 1, CYL, Enum.Material.SmoothPlastic)
	end
	local function newPebble()
		return part(Vector3.one * 0.5, HIDE, hex("8C7A5E"), 1, nil, SLATE)
	end

	local function flatAt(pos)
		return CF(pos) * CFrame.Angles(0, 0, math.pi / 2)
	end
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	-- переливы радуги на стекле
	local function shimmer(t, phase)
		return Color3.fromHSV((t * 0.45 + phase) % 1, 0.32, 1)
	end
	-- блик всегда смотрит в камеру
	local function glint(pos, r)
		local cam = workspace.CurrentCamera
		if not cam then
			return pos
		end
		local c = cam.CFrame
		return pos + c.UpVector * r * 0.45 - c.RightVector * r * 0.35 + (c.Position - pos).Unit * r * 0.75
	end

	---------------------------------------------------------------------------
	-- КОЛЬЦО ВОДЫ: бежит по земле от r0 до r1
	local rings = {}
	local function ring(pos, r0, r1, life, color, n)
		local v = { pos = pos, r0 = r0, r1 = r1, life = life, t = 0, parts = {} }
		for i = 1, LOW and math.min(n, r1 < 5 and 8 or 12) or n do -- у большого кольца меньше 12 кусков: видно углы
			local p = take("seg", newSeg)
			p.Color, p.Material = i % 2 == 0 and color or WHITE, NEON
			v.parts[i] = p
		end
		table.insert(rings, v)
	end
	local function stepRings(dt)
		for i = #rings, 1, -1 do
			local v = rings[i]
			v.t += dt
			local k = math.min(1, v.t / v.life)
			if k >= 1 then
				table.remove(rings, i)
				for _, p in v.parts do
					give("seg", p)
				end
				continue
			end
			local e = 1 - (1 - k) ^ 3
			local r = v.r0 + (v.r1 - v.r0) * e
			local n = #v.parts
			for j, p in v.parts do
				local a = j / n * math.pi * 2
				p.Size = V(0.35 + 0.5 * (1 - k), 0.25 + 0.9 * (1 - k), r * 6.6 / n + 0.15)
				p.CFrame = CF(v.pos + V(math.cos(a) * r, 0.15, math.sin(a) * r)) * CFrame.Angles(0, -a, 0)
				p.Transparency = 0.15 + 0.85 * k * k
			end
		end
	end

	-- лужица или ожог, который тихо гаснет
	local function mark(pos, r, color, tr, life)
		local d = take("disc", newDisc)
		d.Color, d.Size, d.CFrame, d.Transparency = color, V(0.06, r * 2, r * 2), flatAt(pos + V(0, 0.04, 0)), tr
		tween(d, life, { Transparency = 1 })
		task.delay(life, give, "disc", d)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: посох крутится (позы в Rig), за ним жёлтый шлейф, вокруг собираются капли
	local swings = {}
	local clouds = {} -- [фигуры скилла] = туча: удар находит свою тучу по тем же фигурам

	local function staffTrail(rig, life)
		local shaft = rig.staffParts and rig.staffParts[1]
		if not shaft then
			return
		end
		-- у модели Storm Navigator посох лежит вдоль -Z, у старой был вдоль Y
		local up = rig.crewOn and V(0, 0, -shaft.Size.Z / 2) or V(0, shaft.Size.Y / 2, 0)
		local items = kit.trail(shaft, up, rig.crewOn and up * 0.45 or up * -0.4, rig.crewOn and AQUA or YELLOW, WHITE, 0.22, 0.25)
		task.delay(life, function()
			for _, i in items do
				i:Destroy()
			end
		end)
	end

	local newCloud

	function Storm.swing(rig, kind, shapes, wind)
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
		kit.gather(center, 9 * rig.scale, wind, AQUA, WHITE, rig.scale)
		if kind == "cloud" then
			-- клубок пара вылетает из шарика и раздувается в тучу
			local cl = newCloud(s.c, wind, rig.scale)
			clouds[shapes] = cl
			local orb = rig.frames.storm
			local from = orb and orb.Position or center
			local puff = take("bubble", newBubble)
			puff.Material, puff.Color, puff.Reflectance = Enum.Material.SmoothPlastic, hex("CBBFE6"), 0
			table.insert(swings, { t = 0, life = wind * 0.75, from = from, to = cl.pos, p = puff })
		end
	end

	local function stepSwings(dt)
		for i = #swings, 1, -1 do
			local w = swings[i]
			w.t += dt
			local k = math.min(1, w.t / w.life)
			if k >= 1 then
				table.remove(swings, i)
				give("bubble", w.p)
				w.p.Material, w.p.Reflectance = GLASS, 0.25
				continue
			end
			-- летит дугой и растёт
			local e = 1 - (1 - k) ^ 2
			local r = 0.6 + 2.4 * k * k
			w.p.Size = V(r, r * (0.85 + 0.15 * math.sin(w.t * 30)), r)
			w.p.CFrame = CF(w.from:Lerp(w.to, e) + V(0, math.sin(k * math.pi) * 3, 0))
			w.p.Transparency = 0.15
		end
	end

	---------------------------------------------------------------------------
	-- ПУЗЫРИ: летят веером, качаются и чуть разгоняются, лопаются там, где сервер их остановил
	local flying = {}
	-- у босса пузырь летит насквозь: a..b = полоса, лопается в b
	local function launch(s, heroId)
		local to = s.b or s.a
		local d = to - s.from
		local flat = V(d.X, 0, d.Z)
		local side = flat.Magnitude > 0.1 and V(-flat.Z, 0, flat.X).Unit or Vector3.xAxis
		table.insert(flying, {
			s = s, heroId = heroId, t = -s.go, dur = math.max(0.05, s.t - s.go), side = side, ph = rng:NextNumber(0, 6.28),
			rv = s.r * 0.55, from = s.from + V(0, 1.2, 0), to = to, p = take("bubble", newBubble), dot = take("dot", newDot),
		})
	end

	local function pop(pos, rv, r, heroId)
		ring(pos, rv, r * 1.1, 0.28, AQUA, 10)
		kit.puff(pos, 9, { color = AQUA, color2 = WHITE, size = 0.45, life = 0.4, speed = 18, up = -30 })
		if not LOW then
			Fx.chunks(pos, WATER, 2, 18, GLASS, 0.35)
		end
		Fx.heroSound(heroId, "h1", pos, rng:NextNumber(0.8, 1.45))
	end

	local function stepBubbles(dt)
		for i = #flying, 1, -1 do
			local v = flying[i]
			v.t += dt
			if v.t < 0 then
				continue
			end
			local k = v.t / v.dur
			local rv = v.rv
			if v.popT then
				-- сплющился о преграду и хлопнул
				local q = (v.t - v.popT) / 0.07
				if q >= 1 then
					table.remove(flying, i)
					give("bubble", v.p)
					give("dot", v.dot)
					continue
				end
				v.p.Size = V(rv * (2 + 1.4 * q), rv * (2 - 1.4 * q), rv * (2 + 1.4 * q))
				v.p.Transparency = 0.5 + 0.5 * q
				v.dot.Transparency = 1
				continue
			end
			if k >= 1 then
				v.popT = v.t
				v.p.CFrame = CF(v.to)
				pop(v.to, rv, v.s.r, v.heroId)
				continue
			end
			local e = k ^ 1.3
			local wob = (1 - k) * 0.9
			local pos = v.from:Lerp(v.to, e) + v.side * math.sin(k * 7.5 + v.ph) * wob + V(0, math.sin(k * 9 + v.ph) * wob * 0.5, 0)
			local grow = math.min(1, v.t / 0.1)
			local w = v.t * 17 + v.ph
			local size = rv * 2 * (0.35 + 0.65 * grow)
			v.p.Size = V(size * (1 + 0.12 * math.sin(w)), size * (1 - 0.1 * math.sin(w)), size * (1 + 0.08 * math.cos(w)))
			v.p.CFrame = CF(pos) * CFrame.Angles(0, v.ph, math.sin(w * 0.5) * 0.3)
			-- мыльная плёнка (ForceField): тонкий переливчатый край, видно и днём, и в тёмной арене
			v.p.Color, v.p.Material, v.p.Reflectance = shimmer(v.t, v.ph), FILM, 0
			v.p.Transparency = 0
			v.dot.Size = Vector3.one * size * 0.22
			v.dot.CFrame = CF(glint(pos, size / 2))
			v.dot.Transparency = 0.05
		end
	end

	---------------------------------------------------------------------------
	-- ЗЛАЯ ТУЧКА. Лицо смотрит в камеру, тело из сплюснутых шаров
	local BODY = {
		{ V(0, 0, 0), V(7.6, 6, 6.2), CLOUD },
		{ V(-3.5, -0.5, 0.3), V(5.4, 4.4, 5), CLOUD2 },
		{ V(3.6, -0.6, 0.2), V(5.2, 4.2, 4.8), CLOUD2 },
		{ V(-1.7, 2.1, 0.5), V(4.6, 3.8, 4.2), CLOUD2 },
		{ V(1.9, 1.9, 0.6), V(4.4, 3.6, 4), CLOUD },
		{ V(-5.8, -1, 0.5), V(3.4, 2.8, 3.2), CLOUD },
		{ V(5.9, -1.1, 0.4), V(3.6, 2.9, 3.3), CLOUD },
	}
	-- лицо: глаза-щёлочки, брови разной высоты, кривая лыба с одним зубом
	local FACE = {
		{ V(-1.35, 0.5, -3.05), V(1.15, 0.3, 0.2), YELLOW, -12, "eye" },
		{ V(1.35, 0.5, -3.05), V(1.15, 0.3, 0.2), YELLOW, 12, "eye" },
		{ V(-1.35, 1.2, -3), V(1.45, 0.3, 0.25), DARK, -20 },
		{ V(1.4, 1.55, -2.95), V(1.4, 0.3, 0.25), DARK, 8 },
		{ V(-1.5, -0.72, -3.02), V(1.35, 0.42, 0.2), MOUTH, 24 },
		{ V(0, -1.08, -3.08), V(1.8, 0.5, 0.2), MOUTH, 0 },
		{ V(1.55, -0.58, -3), V(1.45, 0.42, 0.2), MOUTH, -34 },
	}
	local SWIRL = { { V(0.3, 3.5, 0.3), 1.5 }, { V(0.95, 4.3, 0.3), 1.05 }, { V(0.45, 5, 0.3), 0.7 } }
	local alive = {}

	function newCloud(c, wind, scale)
		local cl = { t = 0, wind = wind, pos = c + V(0, 12 * scale, 0), k = scale, body = {}, face = {}, swirl = {}, bolts = {}, seed = rng:NextNumber(0, 9) }
		for _, b in BODY do
			local p = egg(b[3], Enum.Material.SmoothPlastic)
			table.insert(cl.body, { p = p, d = b })
		end
		for _, f in FACE do
			local p = part(f[2], HIDE, f[3], 1, nil, f[3] == YELLOW and NEON or Enum.Material.SmoothPlastic)
			table.insert(cl.face, { p = p, d = f })
		end
		cl.tooth = part(V(0.5, 0.6, 0.22), HIDE, WHITE, 1, nil, Enum.Material.SmoothPlastic, "WedgePart")
		for _, w in SWIRL do
			table.insert(cl.swirl, { p = egg(hex("B9A8DC"), Enum.Material.SmoothPlastic), d = w })
		end
		cl.smoke = kit.emitter(cl.body[1].p, { texture = kit.PUFF, color = CLOUD2, color2 = DARK, size = 3 * scale, size2 = 6 * scale, tr = 0.75, life = 1.2, speed = 2, rate = 8 })
		table.insert(alive, cl)
		return cl
	end

	local function dropCloud(cl)
		for _, list in { cl.body, cl.face, cl.swirl } do
			for _, o in list do
				o.p:Destroy()
			end
		end
		cl.tooth:Destroy()
	end

	-- пружинка: перелёт и возврат
	local function spring(x)
		x = math.clamp(x, 0, 1)
		return 1 - math.exp(-6 * x) * math.cos(x * 9)
	end

	local function stepClouds(dt)
		local cam = workspace.CurrentCamera
		for i = #alive, 1, -1 do
			local cl = alive[i]
			cl.t += dt
			local t, W = cl.t, cl.wind
			local last = cl.lastBolt or math.huge
			local giggle = t - last - 0.25
			local melt = ss(0.7, 1.2, giggle)
			if melt >= 1 or t > 8 then
				table.remove(alive, i)
				dropCloud(cl)
				continue
			end
			local grow = spring((t - W * 0.65) / 0.55)
			local k = cl.k * math.max(0.05, grow) * (1 - 0.7 * melt)
			-- дышит и качается
			local br = math.sin(t * 3 + cl.seed) * 0.05
			local sx, sy = 1 + br, 1 - br
			local y, squint, tilt = math.sin(t * 1.6) * 0.3, 0, math.sin(t * 1.7 + cl.seed) * 0.06
			-- каждая молния: присела, прищурилась, ударила, отпрыгнула от отдачи
			for _, b in cl.bolts do
				local d = t - b
				if d > -0.16 and d < 0.35 then
					local crouch = ss(-0.16, 0, d) * (1 - ss(0, 0.06, d))
					local kick = d > 0 and math.sin(math.min(1, d / 0.3) * math.pi) or 0
					y += -0.7 * crouch + 1.1 * kick
					sy *= 1 - 0.12 * crouch + 0.06 * kick
					sx *= 1 + 0.08 * crouch
					squint = math.max(squint, crouch)
				end
			end
			if giggle > 0 then
				-- довольно хихикает: мелко подпрыгивает с закрытыми глазами
				local g = 1 - ss(0, 0.7, giggle)
				y += math.abs(math.sin(giggle * 22)) * 0.45 * g
				squint = math.max(squint, 0.85 * g)
				if not cl.giggled then
					cl.giggled = true
					for n = 0, 3 do
						task.delay(n * 0.08, Fx.heroSound, cl.heroId, "l2", cl.pos, 0.9 + n * 0.12 + rng:NextNumber(0, 0.1))
					end
				end
				if melt > 0 and not cl.puffed then
					cl.puffed = true
					cl.smoke.Enabled = false
					kit.puff(cl.pos, 14, { texture = kit.PUFF, color = CLOUD2, size = 4 * cl.k, size2 = 7 * cl.k, tr = 0.6, life = 0.9, speed = 6 })
				end
			end
			local face = cam and V(cam.CFrame.Position.X - cl.pos.X, 0, cam.CFrame.Position.Z - cl.pos.Z) or V(0, 0, -1)
			face = face.Magnitude > 0.1 and face.Unit or V(0, 0, -1)
			local base = CFrame.lookAt(cl.pos + V(0, y * cl.k, 0), cl.pos + V(0, y * cl.k, 0) - face) * CFrame.Angles(0, 0, tilt)
			-- лицо на -Z, значит смотрим «спиной» к камере и разворачиваем
			base *= CFrame.Angles(0, math.pi, 0)
			local tr = melt
			local function at(off)
				return base * CF(off.X * k * sx, off.Y * k * sy, off.Z * k * sx)
			end
			for _, o in cl.body do
				o.p.Size = V(o.d[2].X * sx, o.d[2].Y * sy, o.d[2].Z * sx) * k
				o.p.CFrame = at(o.d[1])
				o.p.Transparency = 0.04 + 0.96 * tr
			end
			for _, o in cl.face do
				local size = o.d[2]
				if o.d[5] == "eye" then
					size = V(size.X, size.Y * (1 - 0.75 * squint), size.Z)
				end
				o.p.Size = size * k
				o.p.CFrame = at(o.d[1]) * CFrame.Angles(0, 0, math.rad(o.d[4]))
				o.p.Transparency = tr
			end
			cl.tooth.Size = V(0.5, 0.6, 0.22) * k
			cl.tooth.CFrame = at(V(0.5, -1.2, -3.15)) * CFrame.Angles(0, 0, math.pi)
			cl.tooth.Transparency = tr
			for n, o in cl.swirl do
				local a = t * 2.2 + n
				o.p.Size = Vector3.one * o.d[2] * k * (1 + 0.08 * math.sin(t * 4 + n))
				o.p.CFrame = at(o.d[1] + V(math.cos(a) * 0.25 * n, 0, math.sin(a) * 0.25 * n))
				o.p.Transparency = 0.15 + 0.85 * tr
			end
		end
	end

	---------------------------------------------------------------------------
	-- МОЛНИЯ: ломаная с ветками, белая внутри, жёлто-голубая снаружи, живёт 0.12 с
	local bolts = {}
	local function segment(a, b, w, list)
		local len = (b - a).Magnitude
		if len < 0.05 then
			return
		end
		local cf = CFrame.lookAt((a + b) / 2, b)
		for layer, o in { { WHITE, 1, 0 }, { BOLT, 2.6, 0.45 } } do
			if layer == 2 and LOW and rng:NextNumber() < 0.5 then
				continue
			end
			local p = take("seg", newSeg)
			p.Material, p.Color = NEON, layer == 2 and (rng:NextNumber() < 0.5 and BOLT or YELLOW) or o[1]
			p.Size, p.CFrame, p.Transparency = V(w * o[2], w * o[2], len + w), cf, o[3]
			table.insert(list, p)
		end
	end

	local function zap(from, to, thick)
		local v = { t = 0, parts = {} }
		local d = to - from
		local len = d.Magnitude
		local side = d:Cross(Vector3.xAxis).Magnitude > 0.1 and d:Cross(Vector3.xAxis).Unit or Vector3.zAxis
		local side2 = d:Cross(side).Unit
		local pts, n = { from }, 7
		for j = 1, n - 1 do
			local jit = len * 0.07
			table.insert(pts, from:Lerp(to, j / n) + side * rng:NextNumber(-jit, jit) + side2 * rng:NextNumber(-jit, jit))
		end
		table.insert(pts, to)
		for j = 1, #pts - 1 do
			segment(pts[j], pts[j + 1], thick, v.parts)
		end
		for _, j in LOW and { 3 } or { 3, 5 } do
			local p = pts[j]
			local dir = (d.Unit + side * rng:NextNumber(-1, 1) + side2 * rng:NextNumber(-1, 1)).Unit
			for _ = 1, 3 do
				local q = p + dir * len * 0.09
				segment(p, q, thick * 0.5, v.parts)
				p = q
				dir = (dir + side * rng:NextNumber(-0.6, 0.6)).Unit
			end
		end
		table.insert(bolts, v)
	end

	local function stepBolts(dt)
		for i = #bolts, 1, -1 do
			local v = bolts[i]
			v.t += dt
			if v.t > 0.18 then
				table.remove(bolts, i)
				for _, p in v.parts do
					give("seg", p)
				end
			elseif v.t > 0.12 then
				for _, p in v.parts do
					p.Transparency = math.max(p.Transparency, (v.t - 0.12) / 0.06)
				end
			end
		end
	end

	local function strike(s, i, n, cl, heroId, focus)
		local last = i == n
		local to = kit.ground(s.g + V(0, 3, 0)) or s.g
		local from = cl and cl.pos - V(0, 2.4 * cl.k, 0) or s.a
		zap(from, to, last and 0.55 or 0.3)
		kit.light(to + V(0, 2, 0), YELLOW, last and 40 or 26, last and 9 or 6, 0.3)
		kit.puff(to, last and 22 or 10, { color = YELLOW, color2 = WHITE, size = 0.55, life = 0.35, speed = last and 40 or 26 })
		mark(to, s.r * 0.8, hex("2A2333"), 0.25, 1.6)
		ring(to, 0.5, s.r * (last and 2 or 1.3), 0.25, YELLOW, last and 14 or 8)
		Fx.addShake(last and 0.85 or 0.22, to)
		Fx.heroSound(heroId, "b2", to, last and 0.75 or rng:NextNumber(0.85, 1.35))
		if last then
			Fx.heroSound(heroId, "t2", to)
			if focus then
				Fx.stopUntil = os.clock() + 0.05
			end
		end
	end

	local function grumble(shapes, heroId, focus)
		local cl = clouds[shapes]
		clouds[shapes] = nil
		if not cl then
			cl = newCloud(shapes[1].c, 0, 1)
			cl.t = 0
		end
		cl.heroId = heroId
		local base = cl.t
		for i, s in shapes do
			table.insert(cl.bolts, base + s.t)
			-- точка на земле загорается перед ударом
			task.delay(math.max(0, s.t - 0.13), function()
				local g = kit.ground(s.g + V(0, 3, 0)) or s.g
				local d = take("disc", newDisc)
				d.Color, d.Material, d.Size, d.CFrame, d.Transparency = YELLOW, NEON, V(0.06, 0.6, 0.6), flatAt(g + V(0, 0.08, 0)), 0.2
				tween(d, 0.13, { Size = V(0.06, s.r * 1.2, s.r * 1.2), Transparency = 0.5 })
				task.delay(0.15, give, "disc", d)
			end)
			task.delay(s.t, strike, s, i, #shapes, cl, heroId, focus)
		end
		cl.lastBolt = base + shapes[#shapes].t
	end

	---------------------------------------------------------------------------
	-- ПУЗЫРИ С НЕБА: всплывают из земли, висят, переливаются и падают по одному
	local drops = {}
	local rainbows = {}

	local function rainbow(center, r)
		local holder = part(Vector3.one * 0.2, CF(center), WHITE, 1)
		local cam = workspace.CurrentCamera
		local look = cam and V(cam.CFrame.LookVector.X, 0, cam.CFrame.LookVector.Z) or V(0, 0, -1)
		look = look.Magnitude > 0.1 and look.Unit or V(0, 0, -1)
		local side = V(-look.Z, 0, look.X)
		local v = { t = 0, holder = holder, beams = {} }
		for k, c in { "FF5A5A", "FFB347", "FFF06A", "6FE38A", "5AB8FF", "9A7BFF" } do
			local w = r * 0.85 + k * 0.75
			local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
			-- ось X вверх: дуга изгибается в небо
			a0.CFrame = CF(side * w + look * r * 0.6) * CFrame.Angles(0, 0, math.pi / 2)
			a1.CFrame = CF(-side * w + look * r * 0.6) * CFrame.Angles(0, 0, math.pi / 2)
			a0.Parent, a1.Parent = holder, holder
			local b = Instance.new("Beam")
			b.Attachment0, b.Attachment1 = a0, a1
			b.CurveSize0, b.CurveSize1 = w * 1.25, -w * 1.25
			b.Width0, b.Width1, b.FaceCamera, b.Segments, b.LightEmission = 0.75, 0.75, true, 24, 0.6
			b.Color, b.Transparency = ColorSequence.new(hex(c)), NumberSequence.new(1)
			b.Parent = holder
			table.insert(v.beams, b)
		end
		table.insert(rainbows, v)
	end

	local function stepRainbows(dt)
		for i = #rainbows, 1, -1 do
			local v = rainbows[i]
			v.t += dt
			if v.t > 2.6 then
				table.remove(rainbows, i)
				v.holder:Destroy()
				continue
			end
			local a = ss(0, 0.5, v.t) * (1 - ss(1.8, 2.6, v.t))
			for _, b in v.beams do
				b.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.15, 1 - 0.5 * a), NumberSequenceKeypoint.new(0.85, 1 - 0.5 * a), NumberSequenceKeypoint.new(1, 1) })
			end
		end
	end

	local function skyfall(shapes, heroId, focus)
		local center = Vector3.zero
		for _, s in shapes do
			center += s.a
		end
		center /= #shapes
		local g0 = kit.ground(center + V(0, 3, 0)) or center
		-- удар посохом: по земле идёт кольцо воды
		ring(g0, 1, shapes[1].r / 0.3 * 1.1, 0.55, AQUA, 20)
		kit.puff(g0, 18, { color = AQUA, color2 = WHITE, size = 0.7, life = 0.5, speed = 26 })
		kit.light(g0 + V(0, 2, 0), AQUA, 30, 4, 0.5)
		Fx.addShake(0.5, g0)
		for i, s in shapes do
			local g = kit.ground(s.a + V(0, 3, 0)) or s.a
			local rv = s.r * 0.62
			local v = {
				s = s, i = i, n = #shapes, heroId = heroId, focus = focus, t = 0, g = g, rv = rv, ph = rng:NextNumber(0, 6.28),
				top = g.Y + rv + 3.5 + s.r * 0.5 + rng:NextNumber(0, 1.5), delay = (i - 1) * 0.025 + rng:NextNumber(0, 0.04), center = g0,
				p = take("bubble", newBubble), dot = take("dot", newDot), shadow = take("disc", newDisc), pebbles = {},
			}
			v.shadow.Color, v.shadow.Material = hex("10202A"), Enum.Material.SmoothPlastic
			for k = 1, LOW and 2 or 3 do
				local pb = take("pebble", newPebble)
				pb.Color = k == 2 and hex("D9C38F") or hex("8C7A5E")
				v.pebbles[k] = pb
			end
			table.insert(drops, v)
		end
	end

	local function land(v)
		local s, g, last = v.s, v.g, v.i == v.n
		ring(g, v.rv, s.r * 1.5, 0.42, AQUA, last and 18 or 12)
		Fx.chunks(g + V(0, 1, 0), WATER, LOW and 3 or 8, last and 42 or 32, GLASS, last and 0.7 or 0.5)
		Fx.chunks(g + V(0, 1, 0), hex("8C7A5E"), 3, 26, SLATE, 0.5)
		kit.puff(g, last and 26 or 12, { color = AQUA, color2 = WHITE, size = 0.8, life = 0.55, speed = last and 36 or 24, up = -20 })
		mark(g, s.r * 0.9, WATER, 0.45, 1.2)
		Fx.addShake(last and 1 or 0.25 + 0.4 * v.i / v.n, g)
		Fx.heroSound(v.heroId, "h3", g, last and 0.75 or rng:NextNumber(0.92, 1.25))
		if last then
			if v.focus then
				Fx.stopUntil = os.clock() + 0.06
			end
			task.delay(0.1, rainbow, v.center, s.r / 1.7 / 0.3)
		end
	end

	local function stepDrops(dt)
		for i = #drops, 1, -1 do
			local v = drops[i]
			v.t += dt
			local s, rv = v.s, v.rv
			local t = v.t
			local pos, size, squash = nil, rv * 2, 0
			local fallAt = s.fall
			if v.popT then
				local q = (t - v.popT) / 0.08
				if q >= 1 then
					table.remove(drops, i)
					give("bubble", v.p)
					give("dot", v.dot)
					give("disc", v.shadow)
					for _, pb in v.pebbles do
						give("pebble", pb)
					end
					continue
				end
				v.p.Size = V(size * (1 + 0.8 * q), size * (1 - 0.75 * q), size * (1 + 0.8 * q))
				v.p.CFrame = CF(v.g + V(0, rv * (1 - 0.75 * q), 0))
				v.p.Transparency = 0.45 + 0.55 * q
				v.dot.Transparency = 1
				continue
			end
			if t >= s.t then
				v.popT = t
				land(v)
				for _, pb in v.pebbles do
					pb.Transparency = 1
				end
				v.shadow.Transparency = 1
				continue
			end
			local rise = ss(v.delay, v.delay + Shapes.Rise, t)
			local low = v.g.Y + rv * (0.2 + 0.8 * rise)
			local y = low + (v.top - low) * (1 - (1 - rise) ^ 3)
			local shake = 0
			if t > fallAt then
				-- падает с ускорением
				local k = (t - fallAt) / Shapes.Fall
				y = v.top + (v.g.Y + rv * 0.8 - v.top) * k * k
				squash = -0.12 * k
			elseif rise >= 1 then
				-- висит, переливается и дрожит всё сильнее
				y += math.sin(t * 3 + v.ph) * 0.3
				shake = 0.04 + 0.2 * ss(fallAt - 0.5, fallAt, t)
			end
			pos = V(v.g.X, y, v.g.Z) + V(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake))
			local grow = 0.3 + 0.7 * rise
			local w = t * 9 + v.ph
			local d = size * grow
			v.p.Size = V(d * (1 + 0.05 * math.sin(w) - squash * 0.5), d * (1 - 0.05 * math.sin(w) + squash), d * (1 + 0.04 * math.cos(w) - squash * 0.5))
			v.p.CFrame = CF(pos)
			v.p.Color, v.p.Material, v.p.Reflectance = shimmer(t, v.ph), FILM, 0
			v.p.Transparency = 0
			v.dot.Size = Vector3.one * d * 0.18
			v.dot.CFrame = CF(glint(pos, d / 2))
			v.dot.Transparency = 0.1
			-- камешки и песок кружат внутри
			for k, pb in v.pebbles do
				local a = t * (1.2 + k * 0.4) + k * 2.1
				pb.Size = Vector3.one * d * (k == 2 and 0.07 or 0.1)
				pb.CFrame = CF(pos + V(math.cos(a) * d * 0.22, -d * 0.2 + math.sin(a * 1.3) * d * 0.1, math.sin(a) * d * 0.22)) * CFrame.Angles(a, a * 0.7, 0)
				pb.Transparency = 0
			end
			-- тень темнеет и растёт, пока пузырь падает
			local near = t > fallAt and (t - fallAt) / Shapes.Fall or 0
			v.shadow.Size = V(0.06, rv * (1.3 + 0.9 * near), rv * (1.3 + 0.9 * near))
			v.shadow.CFrame = flatAt(v.g + V(0, 0.05, 0))
			v.shadow.Transparency = 0.9 - 0.25 * rise - 0.35 * near
		end
	end

	---------------------------------------------------------------------------
	-- focus: свой удар или удар босса по нам
	function Storm.burst(shapes, kind, heroId, focus)
		if kind == "bubbles" then
			for _, s in shapes do
				launch(s, heroId)
			end
		elseif kind == "cloud" then
			grumble(shapes, heroId, focus)
		else
			skyfall(shapes, heroId, focus)
		end
	end

	function Storm.step(dt)
		stepSwings(dt)
		stepBubbles(dt)
		stepClouds(dt)
		stepBolts(dt)
		stepDrops(dt)
		stepRings(dt)
		stepRainbows(dt)
	end

	return Storm
end
