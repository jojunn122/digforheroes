-- ТРИ ВОЛИ (Treasures.Wills, считает server/Wills). Видны всем вокруг, экран темнеет только у того, кто включил.
-- iron: руки в тёмной стали с раскалёнными швами, пока воля действует. seer: над героем открывается глаз, потом вокруг кружат огни, каждый это один промах.
-- king: из земли вырастает корона из золотых зубцов, волна ломает блоки, а в данже золотые обручи держат мобов и босса.
return function(Fx, part)
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Balance)
	local LOW = kit.QUALITY < 1
	local V3, CF, ANG, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
	local hex, M = Color3.fromHex, Enum.Material
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local rng = Random.new()
	local Will = { live = {} } -- live[UserId][воля] = { gone, left }

	local function ring(cf, r0, r1, w, color, life, wait)
		Light.ripple(cf, r0, r1 * 1.03, w * 1.35, color:Lerp(BLACK, 0.6), life, { bright = 1, wait = wait, le = 0, fade = 0.3 })
		Light.ripple(cf, r0, r1, w, color, life, { bright = 1.15, wait = wait, le = 0, z = 0.3 })
		Light.ripple(cf, r0, r1 * 0.97, w * 0.2, color:Lerp(WHITE, 0.65), life * 0.8, { bright = 1.1, wait = wait, z = 0.6 })
	end
	local function begin(id, kind)
		Will.live[id] = Will.live[id] or {}
		if Will.live[id][kind] then
			Will.live[id][kind].gone = true
		end
		local e = {}
		Will.live[id][kind] = e
		return e
	end
	-- кисть и плечо героя: у скина это его настоящие руки (Rig.G)
	local function arm(rig, side)
		local J = rig.G or rig.frames
		local a, f = J["arm" .. side], J["fist" .. side]
		if not a then
			return nil
		end
		f = f or a * CF(0, -1.5 * rig.scale, 0)
		return a, f
	end

	---------------------------------------------------------------------------
	-- IRON WILL
	local STEEL, SEAM, HOT = hex("2B2E3A"), hex("FF6A1E"), hex("FFC27A")
	-- наруч: пластины вокруг предплечья { место, размер, шов ли это }. Ось Y вдоль руки, кисть внизу
	-- arm: пластина сидит на плече, а не на кисти
	local PLATES = {
		{ V3(0, 0.62, -0.5), V3(0.86, 0.95, 0.16) }, { V3(0, 0.62, 0.5), V3(0.86, 0.95, 0.16) }, { V3(-0.5, 0.62, 0), V3(0.16, 0.95, 0.86) }, { V3(0.5, 0.62, 0), V3(0.16, 0.95, 0.86) },
		{ V3(0, -0.12, 0), V3(1.12, 0.62, 1.12) }, { V3(0, 0.2, 0), V3(1.04, 0.12, 1.04), true }, { V3(0, 1.08, 0), V3(1.12, 0.13, 1.12), true },
		{ V3(0, -0.3, -0.56), V3(0.92, 0.22, 0.16), true },
		{ V3(0.12, 0.18, 0), V3(1.05, 0.72, 1.3), arm = true }, { V3(0.3, 0.42, 0), V3(0.72, 0.4, 1.02), arm = true }, { V3(0.12, -0.2, 0), V3(1.1, 0.13, 1.36), true, arm = true },
	}
	local function iron(e, time, get, rigOf, mine)
		local root = get()
		local p = root.CFrame.Position
		if mine then
			Fx.Cine.night(0.45, 0.4, hex("1A0D0A"))
			Fx.Cine.punch(1.2)
		end
		-- кузнечный удар: раскалённые плиты встали кругом, сошлись на герое и разлетелись искрами
		local slabs, count = {}, LOW and 4 or 6
		for i = 1, count do
			slabs[i] = { part(V3(2.5, 4.2, 0.42), CF(p), STEEL, 1, nil, M.Metal), part(V3(2.52, 0.22, 0.5), CF(p), SEAM, 1, nil, M.Neon), part(V3(2.52, 0.22, 0.5), CF(p), SEAM, 1, nil, M.Neon) }
		end
		Forms.act(0.34, {}, function(t)
			local now = get()
			local k = math.clamp((t - 0.1) / 0.13, 0, 1)
			local far = 7.5 * (1 - k * k) + 1.3
			for i, q in slabs do
				local cf = CF(now and now.CFrame.Position or p) * ANG(0, i / count * TAU + 0.5 * k, 0) * CF(0, 1.2 * (1 - k), -far) * ANG(0.25 * (1 - k), 0, 0)
				local tr = t < 0.1 and 1 - t / 0.1 or k >= 1 and 1 or 0
				q[1].CFrame, q[2].CFrame, q[3].CFrame = cf, cf * CF(0, 1.45, 0), cf * CF(0, -1.45, 0)
				for _, one in q do
					one.Transparency = tr
				end
			end
			if t > 0.25 then
				for _, q in slabs do
					for _, one in q do
						one:Destroy()
					end
				end
				slabs = {}
				return true
			end
			return nil
		end)
		for i, tilt in { 0.5, -0.5 } do
			ring(CF(p) * ANG(tilt, i, 0), 8, 1.4, 1.1, SEAM, 0.24)
		end
		task.delay(0.22, function()
			local now = get()
			if e.gone or not now then
				return
			end
			local at = now.CFrame.Position
			ring(CF(at - V3(0, 2.6, 0)), 1, 13, 2.1, SEAM, 0.5)
			ring(CF(at - V3(0, 2.5, 0)), 0.5, 8, 1.1, HOT, 0.45, 0.08)
			Light.flare(at + V3(0, 0.4, 0), 19, SEAM, 0.38)
			kit.puff(at, LOW and 18 or 46, { color = HOT, color2 = hex("E22B05"), size = 1.1, life = 0.7, speed = 32, up = 8 })
			Fx.chunks(at, STEEL, LOW and 4 or 9, 34, M.Metal, 0.7)
			kit.light(at, SEAM, 24, 4, 0.4)
			Fx.addShake(mine and 0.6 or 0.25, at)
			Fx.sound("heavy", 1.25)
		end)
		local plates, glows = {}, {}
		for _, side in { "L", "R" } do
			for _, q in PLATES do
				table.insert(plates, { p = part(q[2], CF(p), q[3] and SEAM or STEEL, 1, nil, q[3] and M.Neon or M.Metal), q = q, side = side })
			end
			glows[side] = Light.board("glow", { bright = 1.1, z = 0.4 })
		end
		local ember = 0
		Forms.act(time + 1, { glows.L, glows.R }, function(t, _, dt)
			local now, rig = get(), rigOf()
			local fade = e.gone and 1 or 0
			e.out = math.clamp((e.out or 0) + (fade == 1 and dt / 0.3 or 0), 0, 1)
			if e.out >= 1 or not now or not now.Parent or not rig or rig.dead then
				for _, o in plates do
					o.p:Destroy()
				end
				return true
			end
			-- пластины сели на руку с перелётом, перед концом швы мигают
			local on = Forms.over(math.clamp((t - 0.12) / 0.25, 0, 1)) * (1 - e.out)
			local low = time - t < 2.5 and 0.5 + 0.5 * math.sin(t * 16) or 1
			local heat = 0.6 + 0.25 * math.sin(t * 5)
			local seen = rig.model.Parent ~= nil and not rig.gone and on > 0.02
			for _, o in plates do
				local a, f = arm(rig, o.side)
				if not a or not seen then
					o.p.Transparency = 1
					continue
				end
				local s, q = rig.scale, o.q
				local far = 1 + 1.6 * (1 - math.min(1, on))
				o.p.Size = q[2] * s * math.max(0.05, on)
				o.p.CFrame = (q.arm and a or f) * CF(V3(q[1].X * far * (q.arm and o.side == "L" and -1 or 1), q[1].Y, q[1].Z * far) * s)
				o.p.Transparency = q[3] and 0.05 + 0.5 * (1 - low) or 0
				o.p.Color = q[3] and SEAM:Lerp(HOT, heat * low) or STEEL
			end
			for side, g in glows do
				local _, f = arm(rig, side)
				Light.show(g, f and f.Position or now.CFrame.Position, seen and 5.2 * rig.scale * (0.85 + 0.15 * heat) * on or 0, SEAM, 0.3 + 0.4 * (1 - low))
			end
			ember -= dt
			if seen and ember <= 0 then
				ember = LOW and 0.22 or 0.08
				local _, f = arm(rig, rng:NextNumber() < 0.5 and "L" or "R")
				if f then
					kit.puff(f.Position, 4, { color = HOT, color2 = hex("FF3A08"), size = 1.1, size2 = 0.15, life = 0.6, speed = 3, up = 11 })
				end
			end
			return nil
		end)
	end

	---------------------------------------------------------------------------
	-- SEER'S WILL
	local TEAL, MINT, DEEP = hex("12B5A6"), hex("B4FFEC"), hex("063A40")
	local function seer(e, time, n, get, mine)
		e.left = n
		local p = get().CFrame.Position
		if mine then
			Fx.Cine.night(0.55, 0.75, hex("04181C"))
			Fx.Cine.punch(-1.5)
		end
		Fx.sound("good", 0.6)
		-- ГЛАЗ: веки раскрылись, зрачок сжался, взгляд ушёл кольцом по земле
		local lids, parts = {}, LOW and 6 or 10
		for i = 1, 4 do
			lids[i] = Light.line(i > 2 and "glow" or "solid", { bright = 1.2, z = i > 2 and 0.4 or 0.8, n = parts, le = i > 2 and 1 or 0 })
		end
		local white, iris, rim, pupil, spark = Light.board("glow", { bright = 1, z = 0.2 }), Light.board("glow", { bright = 1.2, z = 0.5, le = 0.4 }), Light.board("ring", { bright = 1.2, z = 0.7 }), Light.board("void", { z = 1, le = 0 }), Light.board("star", { bright = 1.4, z = 1.3 })
		Forms.act(0.85, { lids[1], lids[2], lids[3], lids[4], white, iris, rim, pupil, spark }, function(t)
			local now = get()
			if not now then
				return true
			end
			local cam = workspace.CurrentCamera.CFrame
			local at = now.CFrame.Position + V3(0, 6.6, 0)
			local open = Forms.over(math.clamp(t / 0.22, 0, 1)) * (1 - Forms.ss(0.6, 0.8, t))
			local tr = Forms.ss(0.66, 0.85, t)
			local w = 4.6
			local l, r = at - cam.RightVector * w, at + cam.RightVector * w
			for i, h in lids do
				local up = (i % 2 == 1 and 1 or -1) * 4.4 * open
				local c = cam.UpVector * up
				Light.put(h, l, r, i > 2 and 1.1 or 0.42, i > 2 and 1.1 or 0.42, i > 2 and TEAL or DEEP:Lerp(TEAL, 0.35), tr + (i > 2 and 0.3 or 0), nil, l:Lerp(r, 0.3) + c, l:Lerp(r, 0.7) + c)
			end
			local look = 1 - 0.35 * Forms.ss(0.2, 0.4, t)
			Light.show(white, at, 8 * open, MINT, 0.55 + 0.45 * tr, 0, 1.4)
			Light.show(iris, at, 6.4 * open, TEAL, 0.1 + 0.9 * tr)
			Light.show(rim, at, 4.6 * open, MINT, 0.1 + 0.9 * tr, t * 2)
			Light.show(pupil, at, 2.8 * open * look, BLACK, 0.05 + 0.95 * tr)
			Light.show(spark, at + (cam.RightVector + cam.UpVector) * 0.6 * open, 1.8 * open, WHITE, tr)
			return nil
		end)
		task.delay(0.28, function()
			local now = get()
			if now and not e.gone then
				ring(CF(now.CFrame.Position - V3(0, 2.6, 0)), 1.5, 15, 1.5, TEAL, 0.6)
				ring(CF(now.CFrame.Position - V3(0, 2.6, 0)), 1, 9, 0.9, MINT, 0.5, 0.1)
				kit.puff(now.CFrame.Position, LOW and 10 or 22, { color = WHITE, color2 = TEAL, size = 0.8, life = 0.8, speed = 16, up = 10 })
			end
		end)
		-- ОГНИ: по одному на каждый промах, кружат вокруг пояса
		local motes = {}
		for i = 1, n do
			motes[i] = { Light.board("glow", { bright = 1.3, z = 0.6 }), Light.board("star", { bright = 1.3, z = 0.8 }), 0 }
		end
		local thread = Light.hoop("glow", { bright = 1 })
		local all = { thread }
		for _, m in motes do
			table.insert(all, m[1])
			table.insert(all, m[2])
		end
		Forms.act(time + 1, all, function(t, _, dt)
			local now = get()
			e.out = math.clamp((e.out or 0) + (e.gone and dt / 0.35 or 0), 0, 1)
			if e.out >= 1 or not now or not now.Parent then
				return true
			end
			local on = Forms.ss(0.3, 0.7, t) * (1 - e.out)
			local low = time - t < 3 and 0.55 + 0.45 * math.sin(t * 14) or 1
			local at = now.CFrame.Position + V3(0, -0.4, 0)
			local tilt = CF(at) * ANG(0.22 * math.sin(t * 0.9), t * 1.7, 0.22 * math.cos(t * 0.9))
			Light.putHoop(thread, tilt, 3.4, 0.5 * on, TEAL, 0.55 + 0.3 * (1 - low))
			for i, m in motes do
				-- потраченный огонь вспыхивает и гаснет
				m[3] = math.clamp(m[3] + (i > e.left and dt / 0.3 or 0), 0, 1)
				local a = i / n * TAU
				local spot = (tilt * CF(math.cos(a) * 3.4, 0.25 * math.sin(t * 3 + i), math.sin(a) * 3.4)).Position
				local live = on * (1 - m[3])
				Light.show(m[1], spot, (1.7 + 4 * m[3]) * on, TEAL, 0.15 + 0.85 * m[3] + 0.4 * (1 - low))
				Light.show(m[2], spot, 1.05 * live, WHITE, m[3])
			end
			return nil
		end)
	end
	-- промах: силуэт героя уходит вбок, удар проходит сквозь него
	function Will.dodge(id, left, get, rigOf)
		local e = Will.live[id] and Will.live[id].seer
		local root, rig = get(), rigOf()
		if not e or not root then
			return
		end
		e.left = left
		local side = rng:NextNumber() < 0.5 and 1 or -1
		local dir = root.CFrame.RightVector * side
		local ghosts = {}
		for i, b in rig and rig.model.Parent and rig:body() or {} do
			if i > (LOW and 8 or 18) then
				break
			end
			table.insert(ghosts, { p = part(b.Size * 1.02, b.CFrame, i % 2 == 0 and TEAL or TEAL:Lerp(MINT, 0.4), 0.35, nil, M.Neon), cf = b.CFrame })
		end
		Forms.act(0.42, {}, function(_, k)
			local q = 1 - (1 - k) ^ 3
			for _, g in ghosts do
				g.p.CFrame = g.cf + dir * 4.2 * q
				g.p.Transparency = 0.35 + 0.65 * k
			end
			if k > 0.93 then
				for _, g in ghosts do
					g.p:Destroy()
				end
				ghosts = {}
				return true
			end
			return nil
		end)
		-- след удара: он прошёл рядом
		local at = root.CFrame.Position
		local cut, glow = Light.line("solid", { bright = 1.5, z = 1, n = 8 }), Light.line("glow", { bright = 1.2, z = 0.8, n = 8 })
		local a, b, c = at + dir * -3.4 + V3(0, 4, 0), at + dir * -3.4 - V3(0, 2.4, 0), at - dir * 5.6
		Forms.act(0.28, { cut, glow }, function(_, k)
			Light.put(cut, a, b, 0.05, 0.4 * (1 - k), WHITE, k, k, c, c)
			Light.put(glow, a, b, 0.4, 2.4 * (1 - k), TEAL, 0.2 + 0.8 * k, nil, c, c)
		end)
		Fx.text(at + V3(0, 4.4, 0), "MISS!", MINT, 30)
		Fx.sound("slash", 1.9)
	end

	---------------------------------------------------------------------------
	-- KING'S WILL
	local CRIMSON, GOLD, PALE = hex("C9142F"), hex("FFC13B"), hex("FFE9A8")
	-- корона из зубцов вокруг точки: n штук, радиус r, высота h
	local function crown(at, r, h, n, life, wait)
		local list, teeth = {}, {}
		for i = 1, n do
			teeth[i] = { Light.line("solid", { bright = 1.1, le = 0, z = 0 }), Light.line("solid", { bright = 1.25, le = 0.2, z = 0.5 }), Light.line("glow", { bright = 1.2, z = 0.2 }) }
			for _, h2 in teeth[i] do
				table.insert(list, h2)
			end
		end
		local band, edge = Light.hoop("solid", { le = 0, z = 0.2 }), Light.hoop("solid", { le = 0 })
		table.insert(list, band)
		table.insert(list, edge)
		Forms.act(life, list, function(_, k)
			-- выросла с перелётом, постояла, осела и растаяла
			local up = Forms.over(math.clamp(k / 0.3, 0, 1)) * (1 - 0.35 * Forms.ss(0.75, 1, k))
			local tr = Forms.ss(0.68, 1, k)
			local wide = r * (0.55 + 0.45 * Forms.over(math.clamp(k / 0.25, 0, 1)))
			local w = TAU * wide / n
			for i, t in teeth do
				local a = i / n * TAU
				local long = i % 2 == 0 and 1 or 0.66
				local foot = at + V3(math.cos(a) * wide, 0, math.sin(a) * wide)
				local tip = at + V3(math.cos(a) * wide * 1.22, h * long * up, math.sin(a) * wide * 1.22)
				Light.put(t[1], foot, foot:Lerp(tip, 1.06), w * 0.98, 0.02, CRIMSON:Lerp(BLACK, 0.35), tr)
				Light.put(t[2], foot, tip, w * 0.6, 0.02, i % 2 == 0 and GOLD:Lerp(hex("E07A12"), 0.35) or GOLD, tr)
				Light.put(t[3], foot, tip, w * 1.8, 0.3, CRIMSON, 0.55 + 0.45 * tr)
			end
			Light.putHoop(edge, CF(at + V3(0, 0.25, 0)), wide * 1.03, 1.5, CRIMSON:Lerp(BLACK, 0.4), tr)
			Light.putHoop(band, CF(at + V3(0, 0.5, 0)), wide, 0.8, GOLD, tr)
		end, wait)
	end
	-- разряд от героя к точке: ломаная, дважды моргает
	local function arcTo(from, to, wait)
		local n = LOW and 3 or 5
		local pts = { [0] = from }
		local len = (to - from).Magnitude
		for i = 1, n do
			local j = i < n and len * 0.11 or 0
			pts[i] = from:Lerp(to, i / n) + V3(rng:NextNumber(-j, j), rng:NextNumber(-j, j), rng:NextNumber(-j, j))
		end
		local list = {}
		for i = 1, n * 2 do
			list[i] = Light.line(i > n and "glow" or "solid", { bright = 1.4, z = i > n and 0.5 or 1 })
		end
		Forms.act(0.3, list, function(_, k)
			local w = (k < 0.3 or k > 0.42) and 1 - k or 0.2
			for i = 1, n do
				Light.put(list[i], pts[i - 1], pts[i], 0.34 * w, nil, PALE, k * k)
				Light.put(list[n + i], pts[i - 1], pts[i], 2.2 * w, nil, CRIMSON, 0.25 + 0.7 * k)
			end
		end, wait)
	end
	-- обручи держат моба: m = { pos, scale, gone, boss }
	local function hold(m, time)
		local k0 = m.scale or 1
		local a, b, dark, glyph = Light.hoop("solid", { le = 0, z = 0.5 }), Light.hoop("solid", { le = 0, z = 0.5 }), Light.hoop("solid", { le = 0 }), Light.board("glow", { bright = 1.1, z = 0.4 })
		Forms.act(time, { a, b, dark, glyph }, function(t, k)
			if m.freed then
				return true
			end
			local tight = Forms.over(math.clamp(t / 0.28, 0, 1))
			local r = (5.4 - 3.1 * tight) * k0
			local tr = Forms.ss(0.93, 1, k)
			local shake = k > 0.8 and 0.12 * math.sin(t * 40) or 0
			local at = m.pos + V3(shake * k0, 0, 0)
			local up = m.boss and 3 or 2.7
			Light.putHoop(a, CF(at + V3(0, up * k0, 0)) * ANG(0.35, t * 1.6, 0), r, 0.4 * k0, GOLD, tr)
			Light.putHoop(b, CF(at + V3(0, up * k0, 0)) * ANG(-0.35, -t * 1.6, 0.2), r * 1.06, 0.4 * k0, GOLD:Lerp(PALE, 0.5), tr)
			Light.putHoop(dark, CF(at + V3(0, 0.15, 0)), r * 1.25, 0.8 * k0, CRIMSON, 0.1 + tr)
			Light.show(glyph, at + V3(0, up * k0, 0), 7 * k0, CRIMSON, 0.62 + 0.3 * tr)
			return nil
		end)
	end
	local function king(info, get, mobs, mine)
		local root = get()
		local p = root.CFrame.Position
		local floor = p - V3(0, 2.8, 0)
		if mine then
			Fx.Cine.night(0.75, 0.55, hex("16060C"))
			Fx.Cine.punch(3)
		end
		crown(floor, info.blocks and 3.6 or 6, info.blocks and 7 or 11, LOW and 7 or 9, 0.95)
		ring(CF(floor + V3(0, 0.1, 0)), 1.5, info.blocks and 13 or 34, info.blocks and 2 or 3.4, CRIMSON, 0.6, 0.1)
		ring(CF(floor + V3(0, 0.15, 0)), 1, info.blocks and 9 or 24, 1.2, GOLD, 0.55, 0.16)
		Light.flare(p, 17, GOLD, 0.4)
		kit.puff(floor, LOW and 14 or 36, { color = PALE, color2 = CRIMSON, size = 1.3, life = 0.9, speed = 26, up = 22 })
		kit.light(p, GOLD, 34, 5, 0.5)
		Fx.addShake(mine and 1 or 0.45, p)
		Fx.sound("roar", 1.35)
		for i, at in info.blocks or {} do
			if not LOW or i <= 6 then
				arcTo(p, at, 0.02 * i)
			end
			Light.flare(at, 7, i % 2 == 0 and GOLD or CRIMSON, 0.3, { wait = 0.03 * i })
		end
		for i, id in info.ids or {} do
			local m = mobs and mobs[id]
			if m then
				arcTo(p, m.pos + V3(0, 2.5 * (m.scale or 1), 0), 0.03 * math.min(i, 8))
				hold(m, info.stun)
			end
		end
		local boss = info.resist and mobs and mobs[info.resist]
		if boss then
			-- мировой босс не гнётся: волна разбилась о него
			local at = boss.pos + V3(0, 3 * (boss.scale or 1), 0)
			arcTo(p, at, 0.05)
			ring(CF(at) * ANG(PI / 2, 0, 0), 2, 12, 1.8, GOLD, 0.5, 0.12)
			Fx.text(at + V3(0, 5, 0), "RESISTED", PALE, 34)
		end
	end

	---------------------------------------------------------------------------
	-- id: UserId, kind: какая воля, info: от сервера, get: корень игрока, rigOf: его Rig, mobs: мобы боя, mine: это я
	function Will.play(id, kind, info, get, rigOf, mobs, mine)
		local root = get()
		local cam = workspace.CurrentCamera
		if not root or (root.CFrame.Position - cam.CFrame.Position).Magnitude > 260 then
			return
		end
		local rig = rigOf()
		if rig then
			rig:castSkill()
		end
		local t = kind == "iron" and "IRON WILL" or kind == "seer" and "SEER'S WILL" or "KING'S WILL"
		Fx.text(root.CFrame.Position + V3(0, 5.4, 0), t, kind == "iron" and HOT or kind == "seer" and MINT or GOLD, 32)
		if kind == "iron" then
			iron(begin(id, "iron"), info, get, rigOf, mine)
		elseif kind == "seer" then
			seer(begin(id, "seer"), info, Balance.Wills.seer.n, get, mine)
		else
			king(info, get, mobs, mine)
		end
	end
	function Will.off(id, kind)
		local e = Will.live[id] and Will.live[id][kind]
		if e then
			e.gone = true
			Will.live[id][kind] = nil
		end
	end
	return Will
end
