-- ВЕТЕР И СТАЛЬ TAZO: Gale Crescent (crescent) и Twin Cross Cut (cross).
-- Полумесяц собран из слоёв: острая светлая кромка, серебристо-голубой слой, полупрозрачный индиго снаружи,
-- концы сходят на нет, внутри бегут линии ветра. Блоки сначала получают светящуюся линию реза, потом
-- раскалываются по ней, когда сервер их ломает. Позу и выхват меча рисует Rig. Частые детали из пула.
-- На телефоне частиц и деталей вдвое меньше (kit.QUALITY). Белого на весь экран нет: только тонкая кромка.
local Players = game:GetService("Players")

return function(Fx, part, tween, Blade)
	local Gale = {}
	local kit = Blade.kit
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF = Vector3.new, CFrame.new
	local NEON, SMOOTH, SLATE = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Slate
	local CYL = Enum.PartType.Cylinder
	-- серебро и индиго, второй разрез креста тёмно-красный
	local EDGE, SILVER, STEEL, INDIGO, NIGHT = hex("EEF6FF"), hex("A9D4FF"), hex("7FA6D9"), hex("3A4BC8"), hex("1E2A5E")
	local RCORE, RED, WINE = hex("FFD3CC"), hex("E0434B"), hex("7A1018")
	local DUST, DARK = hex("B9A584"), hex("141A26")
	local Q = kit.QUALITY
	local LOW = Q < 1
	local HIDE = CF(0, 1e4, 0)
	local TAU = math.pi * 2

	---------------------------------------------------------------------------
	-- ПУЛ: детали не удаляются, а прячутся до следующего удара
	local pools = {}
	local function take(key, make)
		local list = pools[key]
		return list and table.remove(list) or make()
	end
	local function give(key, q)
		q.Transparency, q.CFrame = 1, HIDE
		pools[key] = pools[key] or {}
		if #pools[key] < 160 then
			table.insert(pools[key], q)
		else
			q:Destroy()
		end
	end
	local function newSeg()
		return part(Vector3.one, HIDE, SILVER, 1, nil, NEON)
	end
	local function newSolid()
		return part(Vector3.one, HIDE, DUST, 1, nil, SMOOTH)
	end
	local function newDisc()
		return part(V(0.06, 1, 1), HIDE, SILVER, 1, CYL, NEON)
	end
	local function seg(color, tr)
		local q = take("seg", newSeg)
		q.Color, q.Material, q.Transparency = color, NEON, tr or 0
		return q
	end
	-- тает за t секунд и возвращается в пул
	local function melt(key, q, t, props)
		props = props or {}
		props.Transparency = 1
		tween(q, t, props)
		task.delay(t + 0.03, give, key, q)
	end

	local function ss(x)
		x = math.clamp(x, 0, 1)
		return x * x * (3 - 2 * x)
	end
	local function flat(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	local function alive(rig)
		return rig and not rig.dead and rig.frames.root ~= nil
	end
	-- блок от a до b (длина по Z), толщина w и высота h
	local function beam(q, a, b, w, h)
		local len = math.max(0.05, (b - a).Magnitude)
		q.Size = V(w, h, len)
		q.CFrame = CFrame.lookAt((a + b) / 2, b, math.abs((b - a).Unit.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis)
	end
	local function sparks(pos, n, color, speed, size)
		kit.puff(pos, n, { color = color or EDGE, color2 = STEEL, size = size or 0.3, life = 0.4, speed = speed or 22 })
	end
	local function dust(pos, n, size)
		kit.puff(pos, n, { texture = kit.PUFF, color = DUST, color2 = hex("8A7A62"), size = size, size2 = size * 2.2, tr = 0.6, life = 0.9, speed = size * 3, up = 2 })
	end

	-- мягкое индиго по краям экрана: не белая вспышка
	local edges
	local function glowEdges(strength, color)
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
		if not pg then
			return
		end
		if not edges then
			local gui = Instance.new("ScreenGui")
			gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "GaleGlow", true, 4, false
			edges = {}
			for i, o in { { 0, 0, 1, 0.18, 90 }, { 0, 0.82, 1, 0.18, 270 }, { 0, 0, 0.12, 1, 0 }, { 0.88, 0, 0.12, 1, 180 } } do
				local f = Instance.new("Frame")
				f.Position, f.Size = UDim2.fromScale(o[1], o[2]), UDim2.fromScale(o[3], o[4])
				f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, INDIGO, 1
				local g = Instance.new("UIGradient")
				g.Rotation, g.Transparency = o[5], NumberSequence.new(0, 1)
				g.Parent = f
				f.Parent = gui
				edges[i] = f
			end
			gui.Parent = pg
		end
		for _, f in edges do
			f.BackgroundColor3 = color or INDIGO
			f.BackgroundTransparency = 1 - strength
			tween(f, 0.35, { BackgroundTransparency = 1 })
		end
	end
	local function impact(pos, shake, stop, focus, color)
		Fx.addShake(shake, pos)
		if focus then
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			glowEdges(0.22, color)
		end
	end

	---------------------------------------------------------------------------
	-- ДВИЖУЩИЕСЯ ШТРИХИ: струи воздуха, нити ветра, тающие осколки. Одна общая очередь
	local bits = {}
	-- o: q, key, pos, v (скорость), len, w, h, life, tr, grow (рост длины), dir (куда смотрит), spin
	local function bit(o)
		o.t = 0
		table.insert(bits, o)
		return o
	end
	local function stepBits(dt)
		for i = #bits, 1, -1 do
			local o = bits[i]
			o.t += dt
			if o.t >= o.life then
				bits[i] = bits[#bits]
				bits[#bits] = nil
				give(o.key, o.q)
				continue
			end
			local k = o.t / o.life
			o.v = o.v * math.max(0, 1 - dt * (o.drag or 0)) - V(0, (o.g or 0) * dt, 0)
			o.pos += o.v * dt
			local len = o.len * (1 + (o.grow or 0) * k) * (o.shrink and (1 - k) or 1)
			local d = o.dir or (o.v.Magnitude > 0.1 and o.v.Unit or Vector3.zAxis)
			if o.spin then
				o.q.CFrame = CF(o.pos) * CFrame.Angles(o.spin.X * o.t, o.spin.Y * o.t, o.spin.Z * o.t)
				o.q.Size = o.size * (1 - 0.6 * k)
			else
				beam(o.q, o.pos - d * len / 2, o.pos + d * len / 2, o.w * (1 - 0.5 * k), o.h or o.w)
			end
			o.q.Transparency = o.tr + (1 - o.tr) * k ^ 1.6
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	local swings = {}
	local function dropSwing(c)
		for _, list in c.trails do
			for _, o in list do
				o:Destroy()
			end
		end
		c.trails = {}
		for _, o in c.wind do
			give("seg", o.q)
		end
		c.wind = {}
	end
	-- тающий силуэт героя из пула: только крупные детали
	local function ghost(rig, color, life)
		for _, q in rig:body() do
			-- телефону хватает торса, головы, плеч и бёдер
			if LOW and q.Size.X * q.Size.Y * q.Size.Z < 0.4 * rig.scale ^ 3 then
				continue
			end
			local g = take("solid", newSolid)
			g.Size, g.CFrame, g.Color, g.Material, g.Transparency = q.Size, q.CFrame, color, NEON, 0.5
			melt("solid", g, life, { Color = NIGHT })
		end
	end
	local function hipOf(rig)
		local s = rig.scale
		if rig.frames.hilt2 then
			return rig.frames.hilt2.Position -- ножны у правого бедра (модель Three-Blade Swordsman)
		end
		local tor = rig.frames.torso
		return tor and (tor * CF(-0.78 * s, -0.62 * s, -0.78 * s)).Position
	end
	local function bladeTrail(rig, hand, c1, c2, life)
		local list = rig.blades and rig.blades[hand]
		local steel = list and list[1]
		if not steel then
			return nil
		end
		local z = steel.Size.Z / 2
		return kit.trail(steel, V(0, 0, z), V(0, 0, -z - 0.5 * rig.scale), c1, c2, life, 0.05)
	end

	function Gale.swing(rig, kind, shapes, wind, heroId, focus)
		local s = shapes[1]
		local stand = rig.frames.root
		if not rig.blades or not stand then
			return rig:castSkill()
		end
		for i = #swings, 1, -1 do
			if swings[i].rig == rig then
				dropSwing(swings[i])
				table.remove(swings, i)
			end
		end
		local d = flat(s.d or ((s.b or s.a) - stand.Position))
		rig:slash(kind, wind, d)
		local c = { rig = rig, kind = kind, t = 0, windT = wind, trails = {}, wind = {}, ghosts = 0, heroId = heroId, focus = focus }
		local k = rig.scale
		-- струи ветра закручиваются к ножнам (или к груди в кресте) и пропадают в момент удара
		for i = 1, LOW and 3 or 8 do
			local q = seg(i % 2 == 0 and SILVER or EDGE, 0.5)
			table.insert(c.wind, { q = q, a = i / (LOW and 3 or 8) * TAU, h = rng:NextNumber(-0.4, 1.6), r0 = rng:NextNumber(4, 6) * k })
		end
		local hip = hipOf(rig) or stand.Position
		kit.gather(kind == "crescent" and hip or stand.Position + V(0, 2.5 * k, 0), 6 * k, wind * 0.85, DUST, SILVER, k)
		table.insert(swings, c)
	end

	local function stepSwings(dt)
		for i = #swings, 1, -1 do
			local c = swings[i]
			c.t += dt
			local rig = c.rig
			local wind = c.windT
			if not alive(rig) or c.t > wind + 0.9 then
				dropSwing(c)
				table.remove(swings, i)
				continue
			end
			local s = rig.scale
			local center = c.kind == "crescent" and hipOf(rig) or (rig.frames.torso * CF(0, 0.2 * s, -0.6 * s)).Position
			local k = math.min(1, c.t / wind)
			if c.t < wind and center then
				for _, o in c.wind do
					local a = o.a + c.t * 11
					local r = o.r0 * (1 - 0.85 * ss(k))
					local p0 = center + V(math.cos(a) * r, o.h * (1 - k) * s, math.sin(a) * r)
					local p1 = center + V(math.cos(a + 0.5) * r * 0.92, o.h * (1 - k) * s, math.sin(a + 0.5) * r * 0.92)
					beam(o.q, p0, p1, 0.06 * s, 0.06 * s)
					o.q.Transparency = 0.8 - 0.5 * math.sin(k * math.pi)
				end
			elseif #c.wind > 0 then
				for _, o in c.wind do
					give("seg", o.q)
				end
				c.wind = {}
			end
			-- блик у ножен перед выхватом и короткая вспышка в момент рывка
			if c.kind == "crescent" and not c.glint and c.t > wind - 0.14 and center then
				c.glint = true
				local q = seg(EDGE, 0.1)
				q.Size, q.CFrame = V(0.08, 0.5, 0.08) * s, CF(center) * CFrame.Angles(0, 0, math.pi / 4)
				melt("seg", q, 0.14, { Size = V(0.03, 1.4, 0.03) * s })
			end
			if not c.flash and c.t >= wind - 0.02 and center then
				c.flash = true
				local q = take("disc", newDisc)
				q.Color, q.Material, q.Transparency = SILVER, NEON, 0.25
				q.Size = V(0.05, 0.6, 0.6) * s
				q.CFrame = CFrame.lookAt(center, center + (rig.frames.root).LookVector) * CFrame.Angles(0, math.pi / 2, 0)
				melt("disc", q, 0.07, { Size = V(0.05, 2.4, 2.4) * s })
				sparks(center, 6, EDGE, 14, 0.22)
				-- след клинка: серебро в индиго, у креста второй меч тёмно-красный
				if c.kind == "crescent" then
					c.trails = { bladeTrail(rig, rig.crewOn and "L" or "R", EDGE, INDIGO, 0.2) }
				else
					c.trails = { bladeTrail(rig, "R", EDGE, SILVER, 0.18), bladeTrail(rig, "L", RCORE, WINE, 0.18), bladeTrail(rig, "M", EDGE, SILVER, 0.18) }
				end
			end
			-- крест: три тающих силуэта за рывком
			if c.kind == "cross" and c.ghosts < 3 and c.t > wind - 0.12 + c.ghosts * 0.06 then
				c.ghosts += 1
				ghost(rig, c.ghosts == 2 and WINE or INDIGO, 0.42 + c.ghosts * 0.04)
			end
			if c.t > wind + 0.32 and #c.trails > 0 then
				for _, list in c.trails do
					for _, o in list do
						o:Destroy()
					end
				end
				c.trails = {}
			end
		end
	end

	---------------------------------------------------------------------------
	-- ПОЛУМЕСЯЦ
	local waves = {}
	local SPEED = 190 -- студов в секунду: полумесяц долетает к концу линии вместе с ударом сервера
	local LAYERS = {
		-- цвет, прозрачность, толщина (доля ширины волны), высота детали
		{ EDGE, 0, 0.045, 0.24 },
		{ SILVER, 0.18, 0.15, 0.4 },
		{ INDIGO, 0.55, 0.3, 0.7 },
	}
	local SPAN = 1.25 -- полуугол дуги

	local function newCrescent(s, heroId, focus, c)
		local w = s.w or s.r
		local d = (s.b - s.a).Unit
		local dist = (s.b - s.a).Magnitude
		local v = { s = s, a = s.a, b = s.b, d = d, w = w, t = 0, life = math.clamp(dist / SPEED, 0.08, 0.2), segs = {}, lines = {}, heroId = heroId, focus = focus, c = c }
		local n = LOW and 7 or 20
		local r = w * 1.6
		v.r = r
		for li, L in LAYERS do
			for i = 0, n - 1 do
				local u = (i + 0.5) / n
				local ang = (u - 0.5) * 2 * SPAN
				-- к концам сходит на нет
				local prof = math.sin(u * math.pi) ^ 0.85
				local th = math.max(0.03, prof * w * L[3])
				local q = seg(L[1], 1)
				local size = V(r * 2 * SPAN / n * 1.22, L[4], th)
				table.insert(v.segs, { q = q, size = size, ang = ang, th = th, tr = L[2] + (1 - L[2]) * (1 - prof) * 0.6, layer = li })
			end
		end
		-- линии ветра внутри: короткие штрихи бегут вдоль дуги
		for k = 1, LOW and 2 or 4 do
			table.insert(v.lines, { q = seg(k % 2 == 0 and EDGE or SILVER, 1), depth = 0.07 + k * 0.05, ph = rng:NextNumber(0, 1), len = rng:NextNumber(0.25, 0.4) })
		end
		-- держатель: ленты на концах, пыль, свет
		local h = part(V(0.2, 0.2, 0.2), CF(s.a), SILVER, 1)
		v.holder = h
		local tipX = math.sin(SPAN) * r
		local tipZ = -math.cos(SPAN) * r + w * 0.55
		v.tr = {
			kit.trail(h, V(-tipX, 0.1, tipZ), V(-tipX * 0.8, -0.1, tipZ + 0.4), SILVER, INDIGO, 0.22, 0.25),
			kit.trail(h, V(tipX, 0.1, tipZ), V(tipX * 0.8, -0.1, tipZ + 0.4), SILVER, INDIGO, 0.22, 0.25),
			kit.trail(h, V(-w * 0.5, 0, -r + w * 0.6), V(w * 0.5, 0, -r + w * 0.6), STEEL, NIGHT, 0.16, 0.55),
		}
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Shadows = SILVER, math.min(30, w * 4), 2.4, false
		l.Parent = h
		v.light = l
		v.ground = part(V(0.2, 0.2, 0.2), CF(s.a), DUST, 1)
		v.dust = kit.emitter(v.ground, { texture = kit.PUFF, color = DUST, color2 = hex("8A7A62"), size = 0.9, size2 = 2.4, tr = 0.55, life = 0.8, speed = 4, rate = 70, up = 2 })
		v.spark = kit.emitter(h, { color = EDGE, color2 = STEEL, size = 0.3, size2 = 0, life = 0.3, speed = 7, rate = 50 })
		v.jetAt = 0
		-- борозда на земле, появляется вслед за полумесяцем
		local gd = flat(d)
		local steps = math.max(3, math.floor(dist / 4))
		for i = 1, steps do
			local f = (i - 0.5) / steps
			task.delay(v.life * f, function()
				local at = kit.ground(s.a + (s.b - s.a) * f)
				if not at then
					return
				end
				local len = dist / steps * 1.05
				local cf = CFrame.lookAt(at + V(0, 0.05, 0), at + V(0, 0.05, 0) + gd)
				local hot = seg(SILVER, 0.35)
				hot.Size, hot.CFrame = V(w * 0.12, 0.08, len), cf
				melt("seg", hot, 0.9, { Size = V(0.04, 0.08, len), Color = INDIGO })
				local rim = take("solid", newSolid)
				rim.Color, rim.Material, rim.Transparency = DARK, SLATE, 0.3
				rim.Size, rim.CFrame = V(w * 0.3, 0.05, len), cf * CF(0, -0.01, 0)
				melt("solid", rim, 1.6)
			end)
		end
		table.insert(waves, v)
		return v
	end

	-- линии реза на блоках: блок раскалывается по ней, когда сервер его ломает
	local cuts = {}
	local function blocksOn(shapes)
		local plots = workspace:FindFirstChild("Plots")
		local out = {}
		if not plots then
			return out
		end
		local a = shapes[1].a
		for _, plot in plots:GetChildren() do
			local folder = plot:FindFirstChild("Blocks")
			for _, q in folder and folder:GetChildren() or {} do
				if q:IsA("BasePart") then
					local at = q.CFrame.Position
					if Shapes.hits(shapes, at, 1, false) then
						table.insert(out, { q = q, at = at, along = (at - a).Magnitude })
					end
				end
			end
		end
		table.sort(out, function(x, y)
			return x.along < y.along
		end)
		for i = #out, (LOW and 11 or 32) + 1, -1 do
			out[i] = nil
		end
		return out
	end
	local function cutLine(v, b)
		local q = b.q
		if not q.Parent then
			return
		end
		local size, cf = q.Size, q.CFrame
		local lineY = v.a.Y + v.d.Y * b.along
		local y = math.clamp(lineY - cf.Position.Y, -size.Y / 2 + 0.25, size.Y / 2 - 0.25)
		local glow = seg(EDGE, 0)
		glow.Size, glow.CFrame = V(size.X + 0.08, 0.07, size.Z + 0.08), cf * CF(0, y, 0)
		tween(glow, 0.2, { Color = SILVER })
		table.insert(cuts, { q = q, cf = cf, size = size, y = y, color = q.Color, mat = q.Material, glow = glow, born = os.clock(), v = v })
	end
	-- две половинки блока по линии реза: верх уезжает вперёд по ходу волны, низ оседает
	local function split(cut)
		local v = cut.v
		local size, cf, y = cut.size, cut.cf, cut.y
		local hTop, hBot = size.Y / 2 - y, size.Y / 2 + y
		local top, bot = take("solid", newSolid), take("solid", newSolid)
		for _, h in { { top, hTop, y + hTop / 2 }, { bot, hBot, y - hBot / 2 } } do
			local q = h[1]
			q.Color, q.Material, q.Transparency = cut.color, cut.mat, 0
			q.Size, q.CFrame = V(size.X, math.max(0.1, h[2] - 0.04), size.Z), cf * CF(0, h[3], 0)
		end
		local push = flat(v.d) * 1.8 + V(0, 0.6, 0)
		tween(top, 0.45, { CFrame = (top.CFrame + push) * CFrame.Angles(0.12, rng:NextNumber(-0.2, 0.2), 0.08) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		tween(bot, 0.45, { CFrame = bot.CFrame - flat(v.d) * 0.35 - V(0, 0.5, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
		task.delay(0.22, function()
			melt("solid", top, 0.3)
			melt("solid", bot, 0.3)
		end)
		local at = (cf * CF(0, y, 0)).Position
		sparks(at, 5, EDGE, 18, 0.25)
		if not LOW or rng:NextNumber() < 0.5 then
			Fx.chunks(at, cut.color, 2, 22, cut.mat, 0.35)
		end
		if not v.cracked then
			v.cracked = true
			impact(at, 0.35, 0.05, v.focus)
			Fx.heroSound(v.heroId, "h1", at)
		end
	end
	local function stepCuts()
		local now = os.clock()
		for i = #cuts, 1, -1 do
			local cut = cuts[i]
			local age = now - cut.born
			if not cut.done and cut.q.Parent == nil and age >= 0.08 then
				cut.done = true
				split(cut)
			end
			if cut.done or age > 0.7 then
				-- линия реза медленно гаснет
				melt("seg", cut.glow, 0.6, { Color = INDIGO, Size = V(cut.size.X + 0.08, 0.03, cut.size.Z + 0.08) })
				table.remove(cuts, i)
			end
		end
	end

	-- полумесяц распадается на тонкие нити ветра
	local function unravel(v, cf)
		local n = LOW and 4 or 12
		for i = 1, n do
			local u = (i - 0.5) / n
			local ang = (u - 0.5) * 2 * SPAN
			local at = (cf * CF(math.sin(ang) * v.r, 0, -math.cos(ang) * v.r + v.w * 0.55)).Position
			local out = (cf.LookVector * 0.7 + cf.RightVector * math.sin(ang) * 0.6).Unit
			bit({ q = seg(i % 3 == 0 and EDGE or SILVER, 0.3), key = "seg", pos = at, v = out * rng:NextNumber(10, 18), len = rng:NextNumber(1.2, 2.2), w = 0.07, h = 0.05, life = rng:NextNumber(0.35, 0.55), tr = 0.3, drag = 3, grow = 0.6, shrink = true })
		end
	end

	local function stepWaves(dt)
		for i = #waves, 1, -1 do
			local v = waves[i]
			v.t += dt
			local k = math.min(1, v.t / v.life)
			local at = v.a:Lerp(v.b, k)
			-- в шахте линия удара уходит в блоки: сам полумесяц скользит над их верхом, линии реза остаются на блоках
			local top = kit.ground(at + V(0, 8, 0))
			local goal = top and math.max(at.Y, top.Y + 1.1) or at.Y
			v.y = v.y and v.y + (goal - v.y) * math.min(1, dt * 30) or goal
			at = V(at.X, v.y, at.Z)
			local fd = math.abs(v.d.Y) < 0.95 and flat(v.d) or v.d
			-- чуть наклонён, чтобы читался и сбоку, и сверху
			local cf = CFrame.lookAt(at, at + fd, math.abs(fd.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis) * CFrame.Angles(0, 0, math.rad(16))
			local grow = 0.85 + 0.3 * k
			local appear = ss(v.t / 0.04)
			for _, e in v.segs do
				local th = e.th
				local o = CF(math.sin(e.ang) * v.r * grow, 0, (-math.cos(e.ang) * v.r + v.w * 0.55) * grow + th * 0.5) * CFrame.Angles(0, -e.ang, 0)
				e.q.Size = V(e.size.X * grow, e.size.Y, th)
				e.q.CFrame = cf * o
				e.q.Transparency = 1 - (1 - e.tr) * appear
			end
			for _, ln in v.lines do
				local u = (ln.ph + v.t * 3.2) % 1
				local a0 = (u - 0.5) * 2 * SPAN * 0.8
				local a1 = a0 + ln.len
				local depth = v.w * ln.depth * grow
				local function pt(ang)
					return (cf * CF(math.sin(ang) * (v.r * grow - depth), 0.02, -math.cos(ang) * (v.r * grow - depth) + v.w * 0.55 * grow)).Position
				end
				beam(ln.q, pt(a0), pt(a1), 0.05, 0.22)
				ln.q.Transparency = 0.35 + 0.65 * math.abs(u - 0.5) * 2
			end
			v.holder.CFrame = cf
			local g = kit.ground(at + V(0, 1, 0))
			v.ground.CFrame = CF(g or at)
			-- рваные струи воздуха за полумесяцем
			if v.t >= v.jetAt then
				v.jetAt = v.t + (LOW and 0.035 or 0.018)
				local side = cf.RightVector * rng:NextNumber(-1, 1) * v.w
				bit({ q = seg(rng:NextNumber() < 0.5 and SILVER or STEEL, 0.45), key = "seg", pos = at + side + V(0, rng:NextNumber(-0.4, 0.6), 0), v = -v.d * rng:NextNumber(6, 12), len = rng:NextNumber(1.5, 3), w = 0.06, h = 0.04, life = 0.28, tr = 0.45, dir = v.d, drag = 4 })
			end
			if k >= 1 then
				table.remove(waves, i)
				for _, e in v.segs do
					melt("seg", e.q, 0.12, { Size = e.q.Size * V(1.1, 0.5, 0.4) })
				end
				for _, ln in v.lines do
					melt("seg", ln.q, 0.1)
				end
				unravel(v, cf)
				v.dust.Enabled, v.spark.Enabled = false, false
				tween(v.light, 0.25, { Brightness = 0 })
				dust(g or at, 5, 1.2)
				task.delay(0.6, function()
					v.holder:Destroy()
					v.ground:Destroy()
				end)
			end
		end
	end

	local function crescent(shapes, c, heroId, focus)
		local s = shapes[1]
		local v = newCrescent(s, heroId, focus, c)
		-- блоки на пути: линия реза появляется, когда до блока долетел полумесяц
		for _, b in blocksOn(shapes) do
			local along = (b.at - s.a):Dot(v.d)
			b.along = along
			task.delay(math.clamp(along / SPEED, 0, v.life), cutLine, v, b)
		end
		-- если блоков нет (данж, босс), трещит в конце полёта
		task.delay(v.life + 0.12, function()
			if not v.cracked then
				v.cracked = true
				impact(s.b, 0.3, 0.04, focus)
				Fx.heroSound(heroId, "h1", s.b)
			end
		end)
		-- щелчок ножен, когда меч вернулся
		local rig = c and c.rig
		task.delay(0.08 + 0.26 + 0.45 * 0.8, function()
			if alive(rig) then
				Fx.heroSound(heroId, "k1", rig.frames.root * Vector3.zero)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- КРЕСТ: серебряный и тёмно-красный разрезы один за другим, вспышка в перекрестье, крест раскрывается, трещины
	local function slash(cf, len, thick, cols, grow)
		local n = LOW and 4 or 11
		local out = {}
		for li, L in cols do
			for i = 0, n - 1 do
				local u = (i + 0.5) / n
				local prof = math.sin(u * math.pi) ^ 0.8
				local q = seg(L[1], 1)
				local size = V(len / n * 1.15, math.max(0.04, thick * L[3] * prof), 0.16 + li * 0.04)
				q.Size = size
				q.CFrame = cf * CF((u - 0.5) * len, 0, li * 0.03)
				table.insert(out, { q = q, u = u, size = size, tr = L[2] + (1 - L[2]) * (1 - prof) * 0.5 })
			end
		end
		-- разрез идёт от одного конца к другому
		for _, e in out do
			task.delay(e.u * grow, function()
				e.q.Transparency = e.tr
			end)
		end
		return out
	end
	local function cracks(pos, r, delayGrow)
		local at = kit.ground(pos)
		if not at then
			return
		end
		local n = LOW and 3 or 8
		for i = 1, n do
			local ang = i / n * TAU + rng:NextNumber(-0.25, 0.25)
			local from = at + V(0, 0.06, 0)
			for k = 0, 1 do
				ang += rng:NextNumber(-0.5, 0.5)
				local len = r * rng:NextNumber(0.4, 0.55) * (k == 0 and 1 or 0.7)
				local to = from + V(math.cos(ang) * len, 0, math.sin(ang) * len)
				local a, b = from, to
				task.delay(delayGrow + k * 0.09, function()
					local dark = take("solid", newSolid)
					dark.Color, dark.Material, dark.Transparency = DARK, SLATE, 0
					beam(dark, a, a + (b - a) * 0.05, 0.42 - k * 0.14, 0.07)
					local glow = seg(i % 2 == 0 and SILVER or RED, 0)
					beam(glow, a, a + (b - a) * 0.05, 0.16 - k * 0.05, 0.1)
					local rot = CFrame.lookAt((a + b) / 2, b)
					tween(dark, 0.1, { Size = V(0.42 - k * 0.14, 0.07, len), CFrame = rot })
					tween(glow, 0.1, { Size = V(0.16 - k * 0.05, 0.1, len), CFrame = rot })
					task.delay(0.35, melt, "seg", glow, 0.6, { Color = INDIGO })
					task.delay(0.6, melt, "solid", dark, 0.9)
				end)
				from = to
			end
		end
	end

	local function cross(shapes, c, heroId, focus)
		local s = shapes[1]
		local r = s.r
		local d = s.d or Vector3.zAxis
		local pos = s.a + (math.abs(d.Y) < 0.7 and V(0, r * 0.35, 0) or Vector3.zero)
		local base = CFrame.lookAt(pos, pos + d, math.abs(d.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis)
		local len, thick = r * 3.2, r * 0.14
		local silver = { { EDGE, 0, 0.12 }, { SILVER, 0.2, 0.4 }, { INDIGO, 0.55, 1 } }
		local red = { { RCORE, 0, 0.12 }, { RED, 0.2, 0.4 }, { WINE, 0.5, 1 } }
		local parts = {}
		for i, o in { { -1, silver, 0 }, { 1, red, 0.09 } } do
			task.delay(o[3], function()
				local cf = base * CFrame.Angles(0, 0, o[1] * math.pi / 4)
				parts[i] = { cf = cf, list = slash(cf, len, thick, o[2], 0.06), turn = o[1] }
				sparks(pos, 8, i == 1 and EDGE or RCORE, 24, 0.3)
				if i == 2 then
					Fx.heroSound(heroId, "x2", pos)
				end
			end)
		end
		task.delay(0.16, function()
			-- вспышка в перекрестье: бледно-голубая звезда, не белая
			for k = 0, 3 do
				local q = seg(k % 2 == 0 and SILVER or RCORE, 0.15)
				q.Size, q.CFrame = V(0.12, 0.5, 0.12), base * CFrame.Angles(0, 0, k * math.pi / 4)
				melt("seg", q, 0.2, { Size = V(0.06, r * 1.6, 0.06) })
			end
			kit.light(pos, SILVER, math.min(40, r * 5), 4, 0.35)
			sparks(pos, 18, EDGE, 30, 0.35)
			cracks(s.a, r * 1.1, 0)
			impact(s.a, 1.0, 0.08, focus, WINE)
			Fx.heroSound(heroId, "h2", s.a)
		end)
		-- крест раскрывается: половинки разрезов расходятся и тают
		task.delay(0.42, function()
			for _, sl in parts do
				local out = sl.cf.UpVector * r * 0.55
				for _, e in sl.list do
					local q = e.q
					local sign = e.u < 0.5 and -1 or 1
					tween(q, 0.32, { CFrame = q.CFrame + out * sign * 0.4 + sl.cf.RightVector * sign * r * 0.25, Size = e.size * V(1, 2.2, 1), Transparency = 1 })
					task.delay(0.35, give, "seg", q)
				end
				for kk = -1, 1, 2 do
					Fx.chunks((sl.cf * CF(kk * len * 0.3, 0, 0)).Position, sl.turn < 0 and SILVER or RED, 2, 26, NEON, 0.45)
				end
			end
			local ring = take("disc", newDisc)
			ring.Color, ring.Material, ring.Transparency = SILVER, NEON, 0.75
			ring.Size, ring.CFrame = V(0.05, r, r), base * CFrame.Angles(0, math.pi / 2, 0)
			melt("disc", ring, 0.3, { Size = V(0.04, r * 2.8, r * 2.8) })
			dust(kit.ground(s.a) or s.a, 6, 1.3)
		end)
		local rig = c and c.rig
		task.delay(0.08 + 0.3 + 0.45 * 0.85, function()
			if alive(rig) then
				Fx.heroSound(heroId, "k1", rig.frames.root * Vector3.zero)
			end
		end)
	end

	-- focus: свой удар или удар босса по нам
	function Gale.burst(shapes, kind, heroId, focus)
		local c
		for _, sw in swings do
			if sw.kind == kind and sw.t >= sw.windT - 0.15 then
				c = sw
			end
		end
		if kind == "crescent" then
			crescent(shapes, c, heroId, focus)
		else
			cross(shapes, c, heroId, focus)
		end
	end

	function Gale.step(dt)
		stepSwings(dt)
		stepWaves(dt)
		stepCuts()
		stepBits(dt)
	end

	return Gale
end
