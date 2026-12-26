-- ТУШЬ И ВЕТЕР TAZO: Gale Crescent (crescent) и Twin Cross Cut (cross).
-- Crescent: один спокойный взмах, высокий тонкий полумесяц, за ним в воздухе висит тёмный разрез. Меч щёлкнул в ножнах,
-- и разрез раскрылся. Блоки сначала получают светящуюся линию реза, потом раскалываются по ней.
-- Cross: проскочил и встал спиной к цели, миг тишины, вспыхнули два волоска, раскрылись мазками, третий меч режет поперёк,
-- разрезы закручиваются вихрем. Мазки, разрез и вихрь: формы из FxInkMesh. Позы и мечи рисует Rig.
return function(Fx, part, tween, Blade)
	local Gale = {}
	local kit, Forms, Cine = Blade.kit, Fx.Forms, Fx.Cine
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local WHITE, JADE, DEEP, INK = hex("FFFFFF"), hex("8DF06A"), hex("1F7A46"), hex("0B1210")
	local ROSE, WINE, DUST, SAND = hex("FF5A6E"), hex("7A0F24"), hex("D9C6A0"), hex("A88F66")
	local LOW = kit.QUALITY < 1
	local HIDE = CF(0, 1e4, 0)
	local UP, TAU, ss = Vector3.yAxis, math.pi * 2, Forms.ss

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
	local function newSolid()
		return part(Vector3.one, HIDE, DUST, 1, nil, SMOOTH)
	end
	local function seg(color)
		local q = take("solid", newSolid)
		q.Color, q.Material, q.Transparency = color, NEON, 0
		return q
	end
	local function melt(key, q, t, props)
		props = props or {}
		props.Transparency = 1
		tween(q, t, props)
		task.delay(t + 0.03, give, key, q)
	end
	local function spot(cf)
		return cf * Vector3.zero
	end
	local function flat(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	local function hold(h)
		Forms.put(h, HIDE, Vector3.one)
		return h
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
		local glow = seg(WHITE)
		glow.Size, glow.CFrame = V(size.X + 0.08, 0.07, size.Z + 0.08), cf * CF(0, y, 0)
		tween(glow, 0.2, { Color = JADE })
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
		if not LOW or rng:NextNumber() < 0.5 then
			Fx.chunks(at, cut.color, 2, 22, cut.mat, 0.35)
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
				melt("solid", cut.glow, 0.6, { Color = DEEP, Size = V(cut.size.X + 0.08, 0.03, cut.size.Z + 0.08) })
				table.remove(cuts, i)
			end
		end
	end

	-- мазок кистью: волосок вспыхнул, раскрылся, высох. len: половина длины
	local function brush(base, turn, len, fat, core, color, o)
		o = o or {}
		local list = { hold(Forms.take("stroke1", INK, SMOOTH, 0)), hold(Forms.take("stroke1", color, NEON, 0)), hold(Forms.take("stroke1", core, NEON, 0)) }
		local open, dry = o.open or 0.1, o.dry or 0.62
		Forms.act(o.life or 0.6, list, function(t, q)
			if q > dry and list[1].name == "stroke1" then
				for i, h in ipairs(list) do
					local color2 = h.color
					Forms.give(h)
					list[i] = Forms.take("stroke2", color2, i == 1 and SMOOTH or NEON, 0)
				end
			end
			-- сначала тонкий, как волос, потом кисть надавила
			local wide = 0.07 + (Forms.over(ss(open, open + 0.07, t)) * 0.93) * (1 - ss(dry - 0.1, 1, q)) + 0.03
			local grow = ss(0, 0.05, t)
			local spin = o.spin and o.spin(t) or 0
			local small = o.small and o.small(t) or 1
			for i, h in ipairs(list) do
				local w = ({ 1.5, 1, 0.5 })[i]
				Forms.put(h, (o.sink and CF(0, o.sink(), 0) * base or base) * ANG(0, 0, turn + spin) * CF(-len * (1 - grow) * 0.9, 0, (i - 1) * 0.12), V(len * small * ({ 1.08, 1, 0.94 })[i] * (0.1 + 0.9 * grow), len * fat * w * wide * small, 1 + i * 0.5))
			end
		end, o.wait)
	end
	-- ветер тянется в стороны от удара
	local function gust(at, dir, size, wait)
		Forms.puff(at, dir * size * 7, size, rng:NextNumber() < 0.4 and SAND or DUST, { life = rng:NextNumber(0.6, 1), tr = 0.08, up = 1.5, wait = wait })
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	local swings = {}
	local function ghost(rig, color, life)
		for _, q in rig:body() do
			-- телефону хватает торса, головы, плеч и бёдер
			if q.Size.X * q.Size.Y * q.Size.Z < (LOW and 0.4 or 0.12) * rig.scale ^ 3 then
				continue
			end
			local g = kit.shade(q, color, 0.15) -- форма самой детали, а не коробка: у скина они гладкие
			g.Material = SMOOTH
			tween(g, life, { Transparency = 1, Size = q.Size * 0.6 })
			game:GetService("Debris"):AddItem(g, life + 0.05)
		end
	end
	local function hipOf(rig)
		if rig.frames.hilt2 then
			return spot(rig.frames.hilt2) -- ножны у правого бедра
		end
		local tor = rig.frames.torso
		return tor and spot(tor * CF(-0.78 * rig.scale, -0.62 * rig.scale, -0.78 * rig.scale))
	end

	function Gale.swing(rig, kind, shapes, wind, heroId, focus)
		local s = shapes[1]
		local stand = rig.frames.root
		if not rig.blades or not stand then
			return rig:castSkill()
		end
		for i = #swings, 1, -1 do
			if swings[i].rig == rig then
				table.remove(swings, i)
			end
		end
		local d = flat(s.d or ((s.b or s.a) - spot(stand)))
		rig:slash(kind, wind, d)
		local c = { rig = rig, kind = kind, t = 0, windT = wind, ghosts = 0, heroId = heroId, focus = focus, from = spot(stand) }
		local k = rig.scale
		-- ветер стягивается к рукояти и замирает
		local lines = {}
		for i = 1, LOW and 4 or 9 do
			lines[i] = hold(Forms.take("needle", i % 3 == 0 and JADE or WHITE, NEON, 0))
			lines[i].a, lines[i].y, lines[i].r = i * 2.4, rng:NextNumber(-0.3, 1.8), rng:NextNumber(4.5, 7.5)
		end
		Forms.act(wind * 0.86, lines, function(t, q)
			if rig.dead or not rig.frames.root then
				return true
			end
			local mid = kind == "crescent" and hipOf(rig) or spot(rig.frames.torso)
			for _, h in ipairs(lines) do
				local a = h.a + t * 6 + q * q * 5
				local r = h.r * (1 - ss(0, 1, q)) * k + 0.3
				local p = mid + V(math.cos(a) * r, h.y * (1 - q) * k, math.sin(a) * r)
				local go = V(-math.sin(a), 0, math.cos(a)) - V(math.cos(a), 0, math.sin(a)) * 0.6
				local thin = 0.16 * k * math.sin(q * math.pi)
				Forms.put(h, kit.look(p, go.Unit), V(thin, thin, 2.6 * k * (0.4 + 0.6 * (1 - q))))
			end
		end)
		if focus then
			Cine.dim(0.45, wind + 0.15)
		end
		table.insert(swings, c)
	end

	local function stepSwings(dt)
		for i = #swings, 1, -1 do
			local c = swings[i]
			c.t += dt
			local rig = c.rig
			if rig.dead or not rig.frames.root or c.t > c.windT + 0.9 then
				table.remove(swings, i)
				continue
			end
			local k = rig.scale
			if not c.glint and c.t > c.windT - 0.13 then
				c.glint = true
				Forms.glint(function()
					return rig.frames.root and hipOf(rig) or c.from
				end, 3.2 * k, WHITE, 0.14)
			end
			-- рывок: чёрные силуэты тушью, за ними мазок по полу
			if c.kind == "cross" and c.ghosts < 3 and c.t > c.windT - 0.12 + c.ghosts * 0.05 then
				c.ghosts += 1
				ghost(rig, c.ghosts == 2 and WINE or INK, 0.34 + c.ghosts * 0.05)
			end
			if c.kind == "cross" and not c.ran and c.t > c.windT - 0.01 then
				c.ran = true
				local to = spot(rig.frames.root)
				local go = to - c.from
				if go.Magnitude > 2 then
					local mid = CFrame.lookAt((to + c.from) / 2 + V(0, 2.2 * k, 0), to + V(0, 2.2 * k, 0)) * ANG(0, math.pi / 2, 0)
					brush(mid, 0, go.Magnitude * 0.75, 1.6, WHITE, JADE, { open = 0, life = 0.24, dry = 0.4 })
				end
			end
		end
	end

	---------------------------------------------------------------------------
	-- GALE CRESCENT
	local OPEN = 0.64 -- меч вошёл в ножны: разрез раскрывается
	local function crescent(shapes, c, heroId, focus)
		local s = shapes[1]
		local w, d = s.w or s.r * 2, (s.b - s.a).Unit
		local a, b = s.a, s.b
		local rig = c and c.rig
		-- удар почти вровень с землёй: полумесяц скользит над ней, а не внутри. В тоннеле летит как есть
		if math.abs(d.Y) < 0.6 and kit.room(a, 12) > 11 then
			local g = kit.ground(b + V(0, 9, 0), 24)
			b = g and V(b.X, math.max(b.Y, g.Y + 2.2), b.Z) or b
		end
		local go = (b - a).Unit
		local steep = go.Y < -0.75
		local len, fly = (b - a).Magnitude, Shapes.CutT
		local tilt = 0.62 -- наклон: виден и сзади, и сбоку, и сверху
		local face = kit.look(a, go) * ANG(0, 0, tilt)
		local v = { a = s.a, d = d, focus = focus, heroId = heroId }
		for i, o in { { 0, 1.8, 0 }, { 0.045, 1.25, 0.35 } } do
			if i == 2 and LOW then
				break
			end
			Forms.blow("crescent", { core = WHITE, color = JADE, edge = INK, edgeTr = 0, life = fly + 0.2, wait = o[1], cut = { 0.42, 0.66 }, at = function(q, t)
				local u = math.min(1, t / fly)
				local big = w * o[2] * (0.75 + 0.45 * u)
				return CF(a + go * (len * u + (steep and -4 or 1.5))) * face.Rotation * ANG(0, 0, o[3]), V(big, 2, big * 0.8)
			end })
		end
		for i = 1, LOW and 3 or 8 do
			-- ветер рвётся следом
			local o = face * V(rng:NextNumber(-1, 1) * w, rng:NextNumber(-1, 1) * w * 0.4, 0) - a
			Forms.fling("needle", a + o, go * rng:NextNumber(90, 170), V(0.16, 0.16, rng:NextNumber(4, 8)), i % 3 == 0 and JADE or WHITE, { mat = NEON, g = 0, cf = kit.look(a, go), spin = 0.001, life = rng:NextNumber(0.14, 0.24) })
		end
		-- блоки на пути: линия реза появляется, когда до блока долетел полумесяц
		for _, q in blocksOn(shapes) do
			q.along = (q.at - s.a):Dot(d)
			task.delay(math.clamp(q.along / len * fly, 0, fly), cutLine, v, q)
		end

		-- тёмный разрез: растёт за полумесяцем, висит волоском, дрожит, раскрывается, схлопывается
		local rim, dark = hold(Forms.take("rift1", JADE, NEON, 0)), hold(Forms.take("rift1", INK, SMOOTH, 0))
		local list = { rim, dark }
		local wide = w * (steep and 0.42 or 0.8)
		if steep then
			-- вниз: на земле видно, где клинок вошёл
			local g = kit.ground(a + V(0, 1, 0)) or a
			brush(CFrame.lookAt(g + V(0, 0.9, 0), g - V(0, 9, 0), Vector3.xAxis), 0.5, w * 1.7, 0.9, WHITE, JADE, { open = 0, life = 0.3, dry = 0.45 })
		end
		Forms.act(OPEN + 0.5, list, function(t)
			local L = len * math.min(1, t / fly) + 0.3
			local gape = ss(OPEN, OPEN + 0.08, t) * (1 - ss(OPEN + 0.24, OPEN + 0.46, t))
			if gape > 0.3 and rim.name == "rift1" then
				Forms.give(rim)
				Forms.give(dark)
				rim, dark = Forms.take("rift2", JADE, NEON, 0), Forms.take("rift2", INK, SMOOTH, 0)
				list[1], list[2] = rim, dark
			end
			local high = 0.16 + 0.05 * math.sin(t * 60) + wide * Forms.over(gape)
			local thick = 0.22 + w * 0.75 * gape -- раскрылся и в ширину: сзади видно пасть
			local at = face * CF(0, 0, steep and -4.5 or -1.2)
			Forms.put(rim, at, V(thick * 0.5, high * 1.14 + 0.12, L))
			Forms.put(dark, at * CF(0, 0, -L * 0.02), V(thick, high, L * 0.96))
		end)
		task.delay(fly, function()
			Forms.glint(b, w * 1.6, WHITE, 0.16)
			kit.light(b, JADE, 34, 4, 0.3)
			Fx.addShake(0.4, b)
			if focus then
				Fx.stopUntil = os.clock() + 0.07
				Cine.punch(-4)
			end
			Fx.heroSound(heroId, "h1", b)
		end)
		task.delay(OPEN, function()
			if focus then
				Cine.punch(6)
				Cine.impact(0.35)
			end
			if rig and not rig.dead and rig.frames.root then
				local hip = hipOf(rig)
				Fx.heroSound(heroId, "k1", hip)
				Forms.glint(hip, 3 * rig.scale, WHITE, 0.16)
			end
			Fx.addShake(0.6, a:Lerp(b, 0.5))
			local out = face.UpVector
			local n = LOW and 4 or 9
			for i = 1, n do
				local p = a:Lerp(b, (i - 0.3) / n)
				for _, side in { -1, 1 } do
					local go2 = (out * side + face.RightVector * rng:NextNumber(-0.4, 0.4)).Unit
					gust(p + go2 * 1.5, go2, rng:NextNumber(1.8, 3.2))
					if not LOW or i % 2 == 0 then
						Forms.fling("needle", p, go2 * rng:NextNumber(30, 60), V(0.2, 0.2, rng:NextNumber(3, 6)), i % 3 == 0 and JADE or WHITE, { mat = NEON, g = 0, drag = 4, cf = kit.look(p, go2), spin = 0.001, life = rng:NextNumber(0.25, 0.45) })
					end
				end
			end
			-- внутри разреза крутится ветер
			for i = 1, LOW and 1 or 3 do
				local h = hold(Forms.take("whirl" .. i % 2 + 1, i == 2 and JADE or WHITE, NEON, 0))
				Forms.act(0.42, { h }, function(t, q)
					local r = w * (steep and 0.6 or 1) * (0.35 + 0.75 * ss(0, 0.6, q))
					Forms.put(h, kit.look(a:Lerp(b, (i - 0.3) / (LOW and 1.4 or 3)), go) * ANG(math.pi / 2, 0, 0) * ANG(0, t * 14, 0), V(r, 1.5 * (1 - q), r))
				end, i * 0.03)
			end
		end)
		-- борозда: у каждого куска своя земля
		local steps = LOW and 3 or 6
		task.delay(fly + 0.06, function()
			for i = 1, steps do
				local at = kit.ground(s.a + (s.b - s.a) * ((i - 0.5) / steps) + V(0, 2, 0), 20)
				if at and math.abs(d.Y) < 0.9 then
					local turn = CFrame.lookAt(Vector3.zero, flat(d))
					local l = len / steps
					Forms.stay("rift1", at + V(0, 0.08, 0) - flat(d) * l * 0.55, turn * ANG(0, 0, math.pi / 2), V(0.16, w * 0.13, l * 1.15), INK, 2.2, { tr = 0.1 })
					Forms.stay("rift1", at + V(0, 0.13, 0) - flat(d) * l * 0.5, turn * ANG(0, 0, math.pi / 2), V(0.16, w * 0.05, l), JADE, 0.9, { mat = NEON })
				elseif at and i == steps then
					Forms.cracks(at, 6, w * 1.3, 2, INK, JADE)
				end
			end
		end)
	end

	---------------------------------------------------------------------------
	-- TWIN CROSS CUT
	local function cross(shapes, c, heroId, focus)
		local s = shapes[1]
		local r, d = s.r, s.d or Vector3.zAxis
		local steep = math.abs(d.Y) > 0.7
		local pos = s.a + (steep and Vector3.zero or V(0, r * 0.45, 0))
		if steep then
			-- вниз: крест лежит на земле, а не под ней
			local g = kit.ground(pos + V(0, 6, 0), 20)
			pos = g and V(pos.X, math.max(pos.Y, g.Y + 1.2), pos.Z) or pos
		end
		local base = kit.look(pos, d)
		local len = r * (steep and 1.35 or 1.9)
		-- герой проваливается в яму, и крест уходит вниз вместе с ним: камера смотрит оттуда же
		local me = c and c.rig
		local y0 = me and me.frames.root and spot(me.frames.root).Y
		local function sink()
			return steep and y0 and not me.dead and me.frames.root and math.max(-r, math.min(0, spot(me.frames.root).Y - y0) * 0.6) or 0
		end
		-- тишина: только два волоска света. Потом кисть надавила
		brush(base, math.pi / 4, len, 1, WHITE, JADE, { open = 0.13, life = 0.62, dry = 0.72, sink = sink })
		brush(base * CF(0, 0, 0.3), -math.pi / 4, len, 1, hex("FFE3E0"), ROSE, { open = 0.13, life = 0.62, dry = 0.72, wait = 0.03, sink = sink })
		Forms.glint(pos, r * 1.5, WHITE, 0.14)
		if focus then
			Fx.stopUntil = os.clock() + 0.06
		end
		Fx.addShake(0.35, pos)
		task.delay(0.14, function()
			Fx.heroSound(heroId, "x2", pos)
			kit.light(pos, JADE, 40, 5, 0.35)
			Fx.addShake(0.8, pos)
			if focus then
				Cine.impact(0.55)
				Cine.punch(-7)
			end
			local g = kit.ground(pos + V(0, 1, 0)) or pos
			Forms.cracks(g, 7, r * 1.5, 2.2, INK, ROSE)
			local color, mat = kit.stuff(g)
			Fx.chunks(g + V(0, 1, 0), color, LOW and 5 or 12, 40, mat, 1)
			for i = 1, LOW and 4 or 8 do
				local dir = (base * ANG(0, 0, i / (LOW and 4 or 8) * TAU + 0.4)).UpVector
				gust(pos + dir * r * 0.5, dir, rng:NextNumber(1.6, 2.8) * (steep and 0.45 or 1))
			end
		end)
		-- третий меч: поперёк, длиннее всех
		brush(base * CF(0, 0, -0.4), 0.06, len * 1.35, 1.25, WHITE, WHITE, { open = 0.05, life = 0.5, wait = 0.25, dry = 0.6, sink = sink })
		task.delay(0.29, function()
			Forms.glint(pos, r * 2.4, WHITE, 0.16)
			Fx.addShake(0.7, pos)
			if focus then
				Fx.stopUntil = os.clock() + 0.05
				Cine.punch(-5)
			end
			Fx.heroSound(heroId, "h2", pos)
		end)
		-- разрезы закрутились: два вихря, тёмный и светлый, раскрываются кольцом серпов
		local spin = base * ANG(math.pi / 2, 0, 0)
		for i, o in { { "whirl1", INK, SMOOTH, 1.2, 9 }, { "whirl2", JADE, NEON, 1, 12 }, { "whirl1", ROSE, NEON, 0.72, 15 }, { "whirl2", WHITE, NEON, 0.5, 19 } } do
			if LOW and i > 2 then
				break
			end
			local h = hold(Forms.take(o[1], o[2], o[3], 0))
			Forms.act(0.55, { h }, function(t, q)
				local w = len * o[4] * Forms.over(math.min(1, q * 2)) * (1 + 0.35 * q)
				Forms.put(h, CF(0, sink(), 0) * spin * CF(0, i * 0.15, 0) * ANG(0, -t * o[5] * (1 - 0.5 * q), 0), V(w, 2.4 * (1 - ss(0.4, 1, q)), w))
			end, 0.4 + i * 0.015)
		end
		task.delay(0.52, function()
			for i = 1, LOW and 3 or 6 do
				local turn = i / (LOW and 3 or 6) * TAU
				Forms.blow("crescent", { core = WHITE, color = i % 2 == 0 and ROSE or JADE, edge = INK, edgeTr = 0, life = 0.36, at = function(q)
					local far = r * (steep and 0.6 or 1) * (0.9 + 2 * (1 - (1 - q) ^ 2.4))
					return CF(0, sink(), 0) * spin * ANG(0, turn + q * 0.7, 0) * CF(0, 0, -far), V(r * 0.6, 0.5, r * 0.45)
				end })
			end
			Fx.addShake(0.4, pos)
		end)
		local rig = c and c.rig
		task.delay(0.78, function()
			if rig and not rig.dead and rig.frames.root then
				Fx.heroSound(heroId, "k1", spot(rig.frames.root))
				Forms.glint(hipOf(rig), 2.6 * rig.scale, WHITE, 0.16)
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
		stepCuts()
	end
	return Gale
end
