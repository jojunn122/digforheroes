-- ТРИ ВОЛИ (Treasures.Wills, считает server/Wills). Видны всем вокруг, экран темнеет только у того, кто включил. Облик по картинке владельца (2026-12-26).
-- iron: от кисти к плечу натекает гладкая чёрная броня, чернеет и оружие, по ним бегают фиолетовые разряды. impact: разряд там, куда попал удар.
-- seer: глаза горят красным, вокруг бирюзовые волны и силуэты. Кольцо из дужек под героем это счёт промахов, каждая дужка один промах.
-- king: из ладони чёрно-алый шар, от него во все стороны ветвистые молнии и белые дуги давления. Солдаты падают лицом в пол (felled в Leaden.stepMob), босс данжа шатается.
return function(Fx, part)
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Balance)
	local LOW = kit.QUALITY < 1
	local V3, CF, ANG, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
	local hex, M = Color3.fromHex, Enum.Material
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local rng = Random.new()
	local Will = { live = {} } -- live[UserId][воля] = { gone, left }

	local function begin(id, kind)
		Will.live[id] = Will.live[id] or {}
		if Will.live[id][kind] then
			Will.live[id][kind].gone = true
		end
		local e = {}
		Will.live[id][kind] = e
		return e
	end
	local function eye()
		return workspace.CurrentCamera.CFrame
	end
	-- плоскость лицом к камере в точке p
	local function facing(p)
		return CF(p) * eye().Rotation
	end
	-- кольцо: тёмная кайма, цвет и светлая нитка. cf: место или функция
	local function ring(cf, r0, r1, w, color, life, wait)
		Light.ripple(cf, r0, r1 * 1.03, w * 1.35, color:Lerp(BLACK, 0.7), life, { bright = 1, wait = wait, le = 0, fade = 0.35 })
		Light.ripple(cf, r0, r1, w, color, life, { bright = 1.15, wait = wait, le = 0, z = 0.3 })
		Light.ripple(cf, r0, r1 * 0.98, w * 0.2, color:Lerp(WHITE, 0.7), life * 0.85, { bright = 1.1, wait = wait, z = 0.6 })
	end

	---------------------------------------------------------------------------
	-- ВЕТВИСТАЯ МОЛНИЯ из a в b: тело и горящий край, лицом к камере. Рисунок меняется несколько раз, к концу она истончается.
	-- a, b: место или функция. o: life, body, rim (цвета), wide (толщина), wait, step (раз в сколько секунд меняет рисунок). Без Mesh API та же молния из ломаной линии
	local function volt(a, b, o)
		local life, body, rim, wide, step = o.life or 0.3, o.body, o.rim, o.wide or 1, o.step or 0.08
		local at = function(q)
			return typeof(q) == "function" and q() or q
		end
		if not Forms.solid("volt1") then
			local n = LOW and 3 or 5
			local list, pts, turn = {}, {}, -1
			for i = 1, n * 2 do
				list[i] = Light.line("solid", { bright = 1.1, le = i > n and 0 or 0.4, z = i > n and 0.5 or 0.2 })
			end
			Forms.act(life, list, function(t, k)
				local p, q = at(a), at(b)
				if not p or not q then
					return true
				end
				local len = (q - p).Magnitude
				if t // step ~= turn then
					turn = t // step
					for i = 0, n do
						pts[i] = i > 0 and i < n and V3(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * 0.09 or Vector3.zero
					end
				end
				local grow, thin = math.min(1, t / 0.06), 1 - k ^ 3
				for i = 1, n do
					local c, d = p:Lerp(q, (i - 1) / n * grow) + pts[i - 1] * len, p:Lerp(q, i / n * grow) + pts[i] * len
					local w0, w1 = len * 0.045 * wide * (1 - (i - 1) / n) + 0.04, len * 0.045 * wide * (1 - i / n) + 0.03
					Light.put(list[i], c, d, w0 * 1.9 * thin, w1 * 1.9 * thin, rim, 0)
					Light.put(list[n + i], c, d, w0 * thin, w1 * thin, body, 0)
				end
				return nil
			end, o.wait)
			return
		end
		local shape, flip, turn, core, edge = 0, 1, -1, nil, nil
		local list = {}
		Forms.act(life, list, function(t, k)
			local p, q = at(a), at(b)
			if not p or not q or (q - p).Magnitude < 0.05 then
				return true
			end
			if t // step ~= turn then
				turn = t // step
				shape = (shape + rng:NextInteger(1, 3) - 1) % 4 + 1
				flip = -flip
				for i = 1, 2 do
					if list[i] then
						Forms.give(list[i])
					end
				end
				core, edge = Forms.take("volt" .. shape, body, o.lit and M.Neon or M.SmoothPlastic, 0), Forms.take("voltrim" .. shape, rim, M.Neon, 0)
				list[1], list[2] = core, edge
			end
			local d = q - p
			local len = d.Magnitude
			local y = d / len
			local to = eye().Position - (p + q) / 2
			local z = to - y * to:Dot(y)
			z = z.Magnitude > 0.05 and z.Unit or y:Cross(math.abs(y.Y) > 0.9 and Vector3.xAxis or Vector3.yAxis).Unit
			local cf = CFrame.fromMatrix(p, y:Cross(z), y, z)
			-- вылетела за три кадра, подержалась и истончилась в нитку
			local grow, thin = math.min(1, 0.35 + t / 0.07), 1 - k ^ 4
			local s = V3(len * 0.8 * flip * wide * (0.3 + 0.7 * thin), len * grow, math.max(0.6, len * 0.5))
			Forms.put(core, cf, V3(math.abs(s.X), s.Y, s.Z))
			Forms.put(edge, cf, V3(math.abs(s.X), s.Y, s.Z))
			local tr = Forms.ss(0.7, 1, k)
			Forms.fade(core, tr)
			Forms.fade(edge, tr)
			return nil
		end, o.wait)
	end
	-- белая дуга давления вокруг точки, лицом к камере: вылетела и растаяла. turn: куда смотрит, far: радиус в конце
	local function awe(at, turn, r0, far, color, life, wait, thick)
		local h = Forms.take(math.abs(turn * 7) % 2 < 1 and "awe1" or "awe2", color, M.Neon, 1)
		local tilt = rng:NextNumber(-0.35, 0.35)
		Forms.put(h, CF(0, 1e4, 0), Vector3.one)
		Forms.act(life, { h }, function(_, k)
			local p = typeof(at) == "function" and at() or at
			if not p then
				return true
			end
			local q = 1 - (1 - k) ^ 3
			local r = r0 + (far - r0) * q
			Forms.put(h, facing(p) * ANG(tilt, tilt, turn + 0.25 * q), V3(r, r, r * (thick or 1)))
			Forms.fade(h, 0.1 + 0.9 * Forms.ss(0.35, 1, k))
			return nil
		end, wait)
	end
	-- языки ауры: поднялись вокруг героя и растаяли
	local function flames(get, color, color2, n, r, tall, life)
		for i = 1, LOW and math.ceil(n * 0.5) or n do
			local h = Forms.take("tongue" .. i % 3 + 1, i % 2 == 0 and color or color2, M.Neon, 1)
			local a, far, high = i / n * TAU * (LOW and 2 or 1) + rng:NextNumber(-0.2, 0.2), r * rng:NextNumber(0.75, 1.2), tall * rng:NextNumber(0.6, 1.1)
			Forms.put(h, CF(0, 1e4, 0), Vector3.one)
			Forms.act(life * rng:NextNumber(0.75, 1), { h }, function(_, k)
				local root = get()
				if not root then
					return true
				end
				local foot = root.CFrame.Position + V3(math.cos(a) * far, -2.9 + 2.6 * k, math.sin(a) * far)
				local to = eye().Position - foot
				local up = Forms.over(math.min(1, k / 0.3)) * high
				Forms.put(h, CF(foot) * ANG(0, math.atan2(to.X, to.Z), 0), V3(high * 0.75 * (1 - 0.6 * k), up, 0.5))
				Forms.fade(h, 0.3 + 0.7 * Forms.ss(0.25, 1, k))
				return nil
			end, rng:NextNumber(0, 0.12))
		end
	end

	---------------------------------------------------------------------------
	-- ТЕЛО ГЕРОЯ. Скин игрока: его настоящие руки. Модель героя: детали на суставах рук
	local RANK = { Hand = 0, LowerArm = 1, UpperArm = 2, fist = 0, fore = 1, arm = 2, [" Arm"] = 1 }
	local WEAPON = { handL = true, handR = true, cane = true, bis = true, jaw = true, hilt1 = true, hilt2 = true, hilt3 = true }
	-- { p, rank, side } для рук и { p, rank, gun = true } для оружия и рукавов: они не растут, а проступают
	local function limbs(rig)
		local out = {}
		if rig.bare then
			for _, p in rig.realBody and rig.realBody() or {} do
				local side, bone = p.Name:match("^(Left)(.+)$")
				if not side then
					side, bone = p.Name:match("^(Right)(.+)$")
				end
				if bone and RANK[bone] then
					table.insert(out, { p = p, rank = RANK[bone], side = side:sub(1, 1) })
				end
			end
		end
		for i, p in rig.parts do
			local joint = rig.joints[i]
			local bone, side, n = joint:match("^(%l+)([LR])(%d?)$")
			if WEAPON[joint] then
				table.insert(out, { p = p, rank = 0.5, gun = true })
			elseif bone == "slv" or bone == "band" then
				-- рукава плаща (Selka, Brannok) и повязки надеты поверх рук: чернеют и они. slvL плечо, slvL2 предплечье, slvL3 манжета
				table.insert(out, { p = p, rank = n == "2" and 1 or n == "3" and 0.5 or bone == "band" and 0.5 or 1.6, gun = true })
			elseif not rig.bare and bone and RANK[bone] then
				table.insert(out, { p = p, rank = RANK[bone], side = side })
			end
		end
		return out
	end
	-- гладкая копия детали: та же форма, без рисунка и текстур
	local function copy(p, color, mat, tr)
		local g = p:Clone()
		for _, o in g:GetChildren() do
			if o:IsA("SpecialMesh") then
				o.TextureId = ""
			else
				o:Destroy()
			end
		end
		if g:IsA("MeshPart") then
			g.TextureID = ""
		end
		g.Anchored, g.CanCollide, g.CanQuery, g.CanTouch, g.CastShadow = true, false, false, false, false
		g.Material, g.Color, g.Transparency, g.Reflectance = mat, color, tr, 0
		g.CFrame = p.CFrame
		g.Parent = Fx.folder
		return g
	end
	-- силуэт героя: крупные детали, полупрозрачные. Вернёт { part, место от корня }
	local function shadow(rig, root, color, tr)
		local list, model, mark = {}, Instance.new("Model"), Instance.new("Highlight")
		model.Parent = Fx.folder
		for _, p in rig.bare and rig.realBody and rig.realBody() or rig.parts do
			if p.Transparency < 0.5 then
				table.insert(list, p)
			end
		end
		table.sort(list, function(a, b)
			return a.Size.X * a.Size.Y * a.Size.Z > b.Size.X * b.Size.Y * b.Size.Z
		end)
		local out = {}
		for i = 1, math.min(#list, LOW and 9 or 16) do
			out[i] = { p = copy(list[i], color, M.Neon, tr), cf = root.CFrame:ToObjectSpace(list[i].CFrame) }
			out[i].p.Parent = model
		end
		-- у моделей героев раскраска внутри сетки, поэтому цвет силуэту даёт заливка
		mark.FillColor, mark.OutlineColor, mark.FillTransparency, mark.OutlineTransparency, mark.DepthMode = color, color:Lerp(WHITE, 0.55), 0.45, 0.15, Enum.HighlightDepthMode.Occluded
		mark.Adornee = model
		mark.Parent = Fx.folder
		return out, model, mark
	end
	-- силуэт отделился от героя и ушёл по dir (в осях героя). Держится hold секунд
	local function echo(rig, root, dir, color, tr, life)
		if not rig or not rig.model.Parent or rig.gone then
			return
		end
		local base = root.CFrame
		local list, model, mark = shadow(rig, root, color, tr)
		Forms.act(life, {}, function(_, k)
			if k > 0.94 then
				model:Destroy()
				mark:Destroy()
				return true
			end
			local cf = base * CF(dir * (1 - (1 - math.min(1, k / 0.45)) ^ 3))
			for _, o in list do
				o.p.CFrame = cf * o.cf
				o.p.Transparency = tr + (0.98 - tr) * Forms.ss(0.4, 0.92, k)
			end
			mark.FillTransparency = 0.45 + 0.55 * Forms.ss(0.3, 0.92, k)
			mark.OutlineTransparency = 0.15 + 0.85 * Forms.ss(0.4, 0.92, k)
			return nil
		end)
	end

	---------------------------------------------------------------------------
	-- IRON WILL
	local INK, VIO, LILAC = hex("0F0C17"), hex("8A35FF"), hex("E3CCFF")
	local FLOW = 0.17 -- сколько секунд броня заливает одну часть руки
	local function spark(p, len, wide, wait)
		volt(p, p + (rng:NextUnitVector() + V3(0, 0.25, 0)).Unit * len, { life = rng:NextNumber(0.16, 0.26), body = LILAC, rim = VIO, lit = true, wide = wide or 1, wait = wait })
	end
	-- удар в броне: фиолетовый разряд в точке попадания
	function Will.impact(id, pos)
		local e = Will.live[id] and Will.live[id].iron
		local now = os.clock()
		if not e or e.gone or now < (e.hitAt or 0) or (pos - eye().Position).Magnitude > 120 then
			return
		end
		e.hitAt = now + 0.14
		for i = 1, LOW and 2 or 4 do
			spark(pos, rng:NextNumber(2.2, 4), 1.3, i * 0.012)
		end
		Light.flare(pos, 4.5, VIO, 0.18)
		awe(pos, rng:NextNumber(0, 6), 1, 3.4, LILAC, 0.24)
	end
	local function iron(e, time, get, rigOf, mine)
		local root = get()
		local p = root.CFrame.Position
		if mine then
			Fx.Cine.night(0.5, 0.5, hex("0E0620"))
			Fx.Cine.punch(1.2)
		end
		-- разряды сошлись в кулаки, потом удар: кольцо, дуги, броня застыла
		for i = 1, LOW and 4 or 8 do
			local d = (rng:NextUnitVector() + V3(0, 0.2, 0)).Unit
			volt(function()
				local now = get()
				return now and now.CFrame.Position + d * 6.5
			end, function()
				local now = get()
				return now and now.CFrame.Position + d * 1.2
			end, { life = 0.2, body = LILAC, rim = VIO, lit = true, wide = 0.9, wait = i * 0.018 })
		end
		task.delay(0.24, function()
			local now = get()
			if e.gone or not now then
				return
			end
			local at = now.CFrame.Position
			local function mid()
				local r = get()
				return r and r.CFrame.Position + V3(0, 0.4, 0)
			end
			ring(CF(at - V3(0, 2.7, 0)), 1, 13, 1.7, VIO, 0.55)
			for i = 1, LOW and 3 or 5 do
				awe(mid, i * TAU / (LOW and 3 or 5), 2, 5.5 + i % 2 * 1.6, i % 2 == 0 and LILAC or VIO, 0.4, i * 0.02)
			end
			for i = 1, LOW and 4 or 9 do
				spark(at + V3(0, 0.6, 0), rng:NextNumber(5, 9), 1, i * 0.012)
			end
			Light.flare(at + V3(0, 0.4, 0), 5, VIO, 0.24)
			kit.puff(at, LOW and 10 or 26, { color = LILAC, color2 = VIO, size = 0.9, life = 0.6, speed = 26, up = 6 })
			Forms.cracks(at - V3(0, 2.95, 0), 7, 5, 1.8, INK, VIO)
			kit.light(at, VIO, 24, 4, 0.4)
			Fx.addShake(mine and 0.55 or 0.25, at)
			Fx.sound("heavy", 1.35)
		end)

		local coats, whose, body = {}, nil, nil
		local function strip()
			for _, o in coats do
				o.s:Destroy()
				Forms.give(o.shine)
				Forms.give(o.edge)
				if o.front then
					Forms.give(o.front)
				end
			end
			coats = {}
		end
		local function dress(rig)
			strip()
			whose = rig
			for _, o in limbs(rig) do
				o.s = copy(o.p, INK, M.SmoothPlastic, 1)
				o.s.Reflectance = 0.16
				o.shine, o.edge = Light.line("glow", { bright = 1.5, z = 0.25, n = 3 }), Light.line("glow", { bright = 1.4, z = 0.1, n = 3 })
				o.front = not o.gun and Light.hoop("solid", { bright = 1.2, z = 0.2, n = 5 }) or nil
				table.insert(coats, o)
			end
			body = rig.bare and coats[1] and coats[1].p or nil
		end
		local glows = { L = Light.board("glow", { bright = 1, z = -0.4 }), R = Light.board("glow", { bright = 1, z = -0.4 }) }
		local zap, crawl = 0, false
		Forms.act(time + 1, { glows.L, glows.R }, function(t, _, dt)
			local now, rig = get(), rigOf()
			e.out = math.clamp((e.out or 0) + (e.gone and dt / 0.4 or 0), 0, 1)
			if e.out >= 1 or not now or not now.Parent or not rig or rig.dead then
				strip()
				return true
			end
			-- сменил героя, облик или скин пересобрался: одеваем заново
			if rig ~= whose or body and not body.Parent then
				dress(rig)
			end
			local seen = rig.model.Parent ~= nil and not rig.gone
			-- перед концом броня мерцает фиолетовым
			local low = time - t < 2.5 and 0.5 + 0.5 * math.sin(t * 15) or 0
			local cam = eye().Position
			for _, o in coats do
				local q, s = o.p, o.s
				-- течёт от кисти к плечу, в конце так же стекает
				local k = Forms.ss(0, 1, (t - 0.1) / FLOW - o.rank) * (1 - Forms.ss(0, 1, e.out * 3 - (2 - o.rank)))
				local on = seen and k > 0.02 and q.Transparency < 0.6
				s.Transparency = on and 0 or 1
				if not on then
					Light.off(o.shine)
					Light.off(o.edge)
					if o.front then
						Light.off(o.front)
					end
					continue
				end
				local size, cf = q.Size + V3(0.07, 0.05, 0.07) * rig.scale, q.CFrame
				-- вдоль чего вытянута деталь: у руки это Y, у оружия самая длинная сторона
				local long, axis, wide = size.Y, cf.UpVector, math.min(size.X, size.Z)
				if o.gun and size.X > long then
					long, axis, wide = size.X, cf.RightVector, math.min(size.Y, size.Z)
				end
				if o.gun and size.Z > long then
					long, axis, wide = size.Z, cf.LookVector, math.min(size.X, size.Y)
				end
				if o.gun then
					s.Size, s.CFrame = size, cf
					s.Transparency = 1 - k
				else
					s.Size, s.CFrame = V3(size.X, size.Y * k, size.Z), cf * CF(0, -(1 - k) * size.Y / 2, 0)
				end
				s.Color = INK:Lerp(VIO, 0.35 * low + 0.5 * (1 - k))
				-- лаковый блик со стороны камеры и тонкая фиолетовая кромка с другой
				local mid = s.CFrame.Position
				local to = cam - mid
				to -= axis * to:Dot(axis)
				if to.Magnitude < 0.05 then
					continue
				end
				to = to.Unit
				local cross, r, half = axis:Cross(to), wide / 2 + 0.02, long * (o.gun and 1 or k) / 2
				local n, m = (to * 0.82 + cross * 0.57) * r, (to * 0.3 - cross * 0.95) * r
				Light.put(o.shine, mid + n + axis * half * 0.78, mid + n - axis * half * 0.62, wide * 0.55, wide * 0.36, WHITE, 1 - k, 0.45 + 0.55 * (1 - k))
				Light.put(o.edge, mid + m + axis * half * 0.95, mid + m - axis * half * 0.95, 0.34 * rig.scale, nil, VIO, 0.05 + 0.95 * (1 - k))
				if o.front then
					if k < 0.97 then
						Light.putHoop(o.front, cf * CF(0, -size.Y / 2 + size.Y * k, 0), wide * 0.62, 0.16 * rig.scale, LILAC, 0)
					else
						Light.off(o.front)
					end
				end
			end
			for side, g in glows do
				local J = rig.G or rig.frames
				local f = J["fist" .. side] or J["arm" .. side] and J["arm" .. side] * CF(0, -1.5 * rig.scale, 0)
				Light.show(g, f and f.Position or p, seen and f and 4.4 * rig.scale * Forms.ss(0.1, 0.4, t) * (1 - e.out) or 0, VIO, 0.5 + 0.25 * low)
			end
			zap -= dt
			if seen and zap <= 0 and t > 0.3 and #coats > 0 and e.out == 0 then
				zap = (LOW and 0.16 or 0.07) * rng:NextNumber(0.6, 1.4)
				local o = coats[rng:NextInteger(1, #coats)]
				if o.s.Transparency < 0.5 then
					local q = o.p
					local half = V3(q.Size.X * rng:NextNumber(-0.4, 0.4), q.Size.Y * rng:NextNumber(-0.4, 0.4), q.Size.Z * rng:NextNumber(-0.4, 0.4))
					local from = (q.CFrame * CF(half)).Position
					local to, out = (cam - from).Unit, from - now.CFrame.Position
					local w = math.min(q.Size.X, q.Size.Z) / 2 + 0.12
					local a, b
					crawl = not crawl
					if crawl and not o.gun then
						-- ползёт по лаку от плеча к кисти, с той стороны, откуда смотрят
						local up = q.CFrame.UpVector * q.Size.Y
						a, b = q.CFrame.Position + up * 0.6 + to * w, q.CFrame.Position - up * 0.75 + to * (w + 0.25) + cam:Cross(up).Unit * rng:NextNumber(-0.5, 0.5) * rig.scale
					else
						-- бьёт наружу: от тела и чуть к камере, иначе прячется за спиной
						out = V3(out.X, out.Y * 0.4, out.Z)
						out = out.Magnitude > 0.1 and out.Unit or to
						a = from + to * w
						b = a + (out + to * 0.45 + rng:NextUnitVector() * 0.85).Unit * rng:NextNumber(1.9, 3.4) * rig.scale
					end
					-- оба конца едут вместе с рукой
					local h0, h1 = q.CFrame:PointToObjectSpace(a), q.CFrame:PointToObjectSpace(b)
					volt(function()
						return q.Parent and q.CFrame:PointToWorldSpace(h0)
					end, function()
						return q.Parent and q.CFrame:PointToWorldSpace(h1)
					end, { life = rng:NextNumber(0.2, 0.34), body = LILAC, rim = VIO, lit = true, wide = crawl and 1.1 or 1.4 })
				end
			end
			return nil
		end)
	end

	---------------------------------------------------------------------------
	-- SEER'S WILL
	local TEAL, MINT, DEEP, RED = hex("12C9A8"), hex("B9FFE8"), hex("04352F"), hex("FF1F33")
	local EYES = { -0.21, 0.21 }
	-- тонкая красная линия будущего удара: пролетела из a в b, на конце маленькая метка
	local function omen(a, b, life, wait)
		local line, glow, mark = Light.line("solid", { bright = 1.3, z = 0.6 }), Light.line("glow", { bright = 1.1, z = 0.4 }), Light.board("star", { bright = 1.3, z = 0.8 })
		Forms.act(life, { line, glow, mark }, function(t, k)
			local p, q = typeof(a) == "function" and a() or a, typeof(b) == "function" and b() or b
			if not p or not q then
				return true
			end
			local head, tail = math.min(1, t / 0.12), Forms.ss(0.55, 1, k)
			local c, d = p:Lerp(q, tail), p:Lerp(q, head)
			Light.put(line, c, d, 0.06, 0.12, RED, 0)
			Light.put(glow, c, d, 0.6, 1.1, RED, 0.3)
			Light.show(mark, d, 1.5 * (1 - tail), RED:Lerp(WHITE, 0.15), 0, t * 3)
			return nil
		end, wait)
	end
	local function seer(e, time, n, get, rigOf, mobs, mine)
		e.left = n
		local root = get()
		if mine then
			Fx.Cine.night(0.6, 0.9, hex("031513"))
			Fx.Cine.punch(-1.5)
		end
		Fx.sound("good", 0.6)
		local function chest()
			local now = get()
			return now and now.CFrame.Position + V3(0, 0.4, 0)
		end
		-- волны лицом к камере и по земле
		for i = 1, LOW and 3 or 5 do
			ring(function()
				return facing(chest() or root.CFrame.Position) * ANG(PI / 2, 0, 0)
			end, 0.8, 3.4 + i * 2.1, 0.75 - i * 0.07, i % 2 == 0 and MINT:Lerp(TEAL, 0.5) or TEAL, 0.75, 0.1 + i * 0.07)
		end
		ring(CF(root.CFrame.Position - V3(0, 2.7, 0)), 1.5, 17, 1.2, TEAL, 0.7, 0.16)
		flames(get, TEAL, MINT:Lerp(TEAL, 0.4), 8, 2.1, 5.5, 0.9)
		-- силуэты: шаги, которых герой не сделал
		for i, q in { { 0.14, V3(-3.6, 0, 0.8) }, { 0.26, V3(3.6, 0, 0.8) }, { 0.4, V3(-6.2, 0, 2) }, { 0.5, V3(6.2, 0, 2) } } do
			if not LOW or i <= 2 then
				task.delay(q[1], function()
					local now, rig = get(), rigOf()
					if now and not e.gone then
						echo(rig, now, q[2], i % 2 == 0 and TEAL or TEAL:Lerp(MINT, 0.45), i > 2 and 0.72 or 0.5, 1.05)
					end
				end)
			end
		end
		-- видит, откуда придёт удар: линии от врагов, а без врагов просто вокруг
		local function sight(count, wait)
			local now = get()
			if not now then
				return
			end
			local list = {}
			for _, m in mobs or {} do
				if m.pos and (m.pos - now.CFrame.Position).Magnitude < 60 then
					table.insert(list, m)
				end
			end
			table.sort(list, function(a, b)
				return (a.pos - now.CFrame.Position).Magnitude < (b.pos - now.CFrame.Position).Magnitude
			end)
			for i = 1, math.min(count, #list) do
				local m = list[i]
				omen(function()
					return m.pos + V3(0, 2.6 * (m.scale or 1), 0)
				end, chest, 0.7, wait + i * 0.05)
			end
			if #list == 0 and wait > 0 then
				for i = 1, count do
					local a = i / count * TAU + 0.4
					local d = V3(math.cos(a) * 8, rng:NextNumber(-1, 5), math.sin(a) * 8)
					omen(function()
						local c = chest()
						return c and c + d
					end, function()
						local c = chest()
						return c and c - d * 0.55
					end, 0.6, wait + i * 0.05)
				end
			end
		end
		sight(LOW and 3 or 6, 0.3)

		-- ГЛАЗА, шлейф от них и кольцо из дужек
		local eyes = {}
		for i = 1, 2 do
			eyes[i] = { hot = Light.board("glow", { bright = 1.5, z = 0.4 }), halo = Light.board("glow", { bright = 1.2, z = 0.25 }), tail = Light.line("glow", { bright = 1.6, z = 0.5, n = LOW and 5 or 9 }), core = Light.line("solid", { bright = 1.3, z = 0.6, n = LOW and 5 or 9, le = 0.4 }) }
		end
		local arcs, all = {}, { eyes[1].hot, eyes[1].halo, eyes[1].tail, eyes[1].core, eyes[2].hot, eyes[2].halo, eyes[2].tail, eyes[2].core }
		for i = 1, n do
			arcs[i] = { Light.line("solid", { bright = 1.2, z = 0.2, n = LOW and 3 or 5, le = 0.4 }), 0 }
			table.insert(all, arcs[i][1])
		end
		local under = Light.hoop("glow", { bright = 1 })
		table.insert(all, under)
		local pulse, again = 1.6, 2.6
		Forms.act(time + 1, all, function(t, _, dt)
			local now, rig = get(), rigOf()
			e.out = math.clamp((e.out or 0) + (e.gone and dt / 0.35 or 0), 0, 1)
			if e.out >= 1 or not now or not now.Parent then
				return true
			end
			local on = Forms.ss(0.15, 0.5, t) * (1 - e.out)
			local low = time - t < 3 and 0.5 + 0.5 * math.sin(t * 14) or 0
			local seen = rig and rig.model.Parent ~= nil and not rig.gone
			local J = rig and (rig.G or rig.frames)
			local head = J and J.head
			for i, o in eyes do
				if not seen or not head then
					Light.off(o.hot)
					Light.off(o.halo)
					Light.off(o.tail)
					Light.off(o.core)
					continue
				end
				local s, side = rig.scale, i == 1 and -1 or 1
				local high = rig.bare and 0.1 or rig.titanOn and 0.48 or -0.14 -- где у головы глаза: у скина, у Hodrek и у остальных моделей
				local at = (head * CF(EYES[i] * s, high * s, -0.63 * s)).Position
				-- шлейф уходит вбок от виска: его видно и со спины
				local want = (head * CF(side * (2.5 + 0.25 * math.sin(t * 9 + i)) * s, (high + 0.75 + 0.3 * math.sin(t * 6 + i * 2)) * s, 0.7 * s)).Position
				o.lag = o.lag and o.lag:Lerp(want, 1 - math.exp(-dt * 11)) or want
				local off = o.lag - want
				if off.Magnitude > 3 * s then
					o.lag = want + off.Unit * 3 * s
				end
				local temple = (head * CF(side * 0.85 * s, high * s, -0.55 * s)).Position
				Light.show(o.hot, at, 0.5 * s * on, WHITE:Lerp(RED, 0.3), 0, 0, 1.4)
				Light.show(o.halo, at, 1.05 * s * on, RED, 0.05 + 0.3 * low, 0, 1.5)
				local bend = temple:Lerp(o.lag, 0.55) - V3(0, 0.15 * s, 0)
				Light.put(o.tail, at, o.lag, 0.8 * s * on, 0.2, RED, 0, 0.5, temple, bend)
				Light.put(o.core, at, o.lag, 0.17 * s * on, 0.02, RED, 0, 0, temple, bend)
			end
			-- счёт промахов: дужки под ногами, потраченная вспыхивает и гаснет
			local cf = CF(now.CFrame.Position - V3(0, 2.55, 0)) * ANG(0, t * 0.5, 0)
			local step = TAU / n
			local r = 2.75 * math.max(1, rig and rig.scale or 1) * (0.6 + 0.4 * Forms.over(math.clamp((t - 0.2) / 0.35, 0, 1)))
			Light.putHoop(under, cf, r, 0.9 * on, TEAL, 0.62 + 0.2 * low)
			for i, o in arcs do
				o[2] = math.clamp(o[2] + (i > e.left and dt / 0.35 or 0), 0, 1)
				local a, b = (i - 1) * step + 0.07, i * step - 0.07
				local far = r + 1.6 * o[2]
				local pull = 4 / 3 * math.tan((b - a) / 4) * far
				local pa, pb = V3(math.cos(a), 0, math.sin(a)), V3(math.cos(b), 0, math.sin(b))
				local w = 0.3 * on * (1 - o[2])
				Light.put(o[1], cf * (pa * far), cf * (pb * far), w, w, o[2] > 0 and WHITE or TEAL:Lerp(MINT, 0.35), math.max(o[2], 0.35 * low), nil, cf * (pa * far + V3(-pa.Z, 0, pa.X) * pull), cf * (pb * far - V3(-pb.Z, 0, pb.X) * pull))
			end
			pulse -= dt
			if pulse <= 0 and e.out == 0 then
				-- тихая волна: слушает, что вокруг
				pulse = 1.8
				local c = CF(now.CFrame.Position - V3(0, 2.6, 0))
				Light.ripple(c, 2.6, 12, 0.55, TEAL, 1.1, { bright = 1, le = 0.5, fade = 0.35 })
				Light.ripple(c, 2.6, 11.4, 0.12, MINT, 1, { bright = 1, le = 0.5, fade = 0.2, z = 0.3 })
				sight(LOW and 2 or 3, 0)
			end
			again -= dt
			if again <= 0 and seen and not LOW and e.out == 0 then
				again = rng:NextNumber(2.2, 3.4)
				echo(rig, now, V3(rng:NextNumber() < 0.5 and -1.7 or 1.7, 0, 0.3), TEAL, 0.7, 0.6)
			end
			return nil
		end)
	end
	-- промах: герой размылся в силуэты, красная линия удара прошла сквозь пустое место
	function Will.dodge(id, left, get, rigOf)
		local e = Will.live[id] and Will.live[id].seer
		local root, rig = get(), rigOf()
		if not e or not root then
			return
		end
		e.left = left
		local side = rng:NextNumber() < 0.5 and 1 or -1
		for i = 1, LOW and 1 or 2 do
			echo(rig, root, V3(side * (i == 1 and 3.4 or -2.2), 0, 0.4), i == 1 and TEAL or MINT:Lerp(TEAL, 0.4), i == 1 and 0.35 or 0.62, 0.5)
		end
		local at, right = root.CFrame.Position + V3(0, 0.6, 0), root.CFrame.RightVector * side
		local front = root.CFrame.LookVector
		omen(at + front * 8 + right * 2.6 + V3(0, 1, 0), at - front * 6 + right * 3.6 - V3(0, 0.6, 0), 0.42)
		awe(function()
			local now = get()
			return now and now.CFrame.Position + V3(0, 0.4, 0)
		end, side * 1.4, 2.4, 4.6, MINT, 0.35)
		ring(function()
			local now = get()
			return facing(now and now.CFrame.Position or at) * ANG(PI / 2, 0, 0)
		end, 1.4, 5, 0.45, TEAL, 0.4)
		Fx.text(at + V3(0, 3.8, 0), "MISS!", MINT, 30)
		Fx.sound("slash", 1.9)
	end

	---------------------------------------------------------------------------
	-- KING'S WILL
	local BLOOD, NIGHT, EMBER = hex("FF1A34"), hex("0A0306"), hex("FF8A8F")
	-- молния воли: чёрная, край горит алым
	local function dread(a, b, life, wide, wait)
		volt(a, b, { life = life, body = NIGHT, rim = BLOOD, wide = wide, wait = wait, step = 0.14 })
	end
	-- воля держит моба: чёрное пятно под ним и короткие разряды по телу. m = { pos, scale, boss }, here: он ещё в бою
	local function hold(m, time, here)
		local s = m.scale or 1
		local dark, rim, glow = Light.hoop("solid", { le = 0 }), Light.hoop("solid", { le = 0.3, z = 0.2, bright = 1.2 }), Light.hoop("glow", { bright = 1 })
		local zap = 0
		Forms.act(time, { dark, rim, glow }, function(t, k, dt)
			if not here() then
				return true
			end
			local r = (4.6 - 1.9 * Forms.over(math.clamp(t / 0.25, 0, 1))) * s
			local tr = Forms.ss(0.92, 1, k)
			local cf = CF(m.pos + V3(0, 0.14, 0))
			Light.putHoop(dark, cf, r * 0.9, 0.9 * s, NIGHT, 0.15 + 0.85 * tr)
			Light.putHoop(glow, cf, r, 1.5 * s, BLOOD, 0.45 + 0.55 * tr)
			Light.putHoop(rim, cf, r, (0.16 + 0.05 * math.sin(t * 17)) * s, BLOOD:Lerp(WHITE, 0.2), tr)
			zap -= dt
			if zap <= 0 and k < 0.9 then
				zap = (LOW and 0.42 or 0.2) * rng:NextNumber(0.7, 1.4)
				local a = rng:NextNumber(0, TAU)
				local high = m.boss and rng:NextNumber(1, 4.5) or rng:NextNumber(0.3, 1.2)
				local from = V3(math.cos(a) * 1.1, high, math.sin(a) * 1.1) * s
				local to = from + V3(math.cos(a) * rng:NextNumber(0.6, 1.8), rng:NextNumber(0.8, 2.6), math.sin(a) * rng:NextNumber(0.6, 1.8)) * s
				dread(function()
					return m.pos + from
				end, function()
					return m.pos + to
				end, 0.24, 1.4)
			end
			return nil
		end)
	end
	local CAST = 0.17 -- столько шар набирает силу в ладони
	local function king(info, get, rigOf, mobs, mine)
		local root = get()
		local p = root.CFrame.Position
		local floor = p - V3(0, 2.9, 0)
		local small = info.blocks ~= nil -- в шахте места мало: молнии короче
		if mine then
			Fx.Cine.night(0.8, 0.85, hex("24030A"))
			Fx.Cine.punch(-2)
		end
		-- ладонь: шар висит перед кистью
		local function palm()
			local now, rig = get(), rigOf()
			if not now then
				return nil
			end
			local J = rig and (rig.G or rig.frames)
			local f = J and (J.fistR or J.armR and J.armR * CF(0, -1.5 * rig.scale, 0))
			local s = rig and rig.scale or 1
			return f and f.Position - f.UpVector * 1.15 * s or now.CFrame.Position + now.CFrame.LookVector * 2.5
		end
		local halo, void, rim, heart, star, rays = Light.board("glow", { bright = 1.2, z = 0.6 }), Light.board("void", { z = 0.9, le = 0 }), Light.board("ring", { bright = 1.3, z = 1 }), Light.board("glow", { bright = 1.4, z = 1.2 }), Light.board("star", { bright = 1.6, z = 1.4 }), Light.board("hit", { bright = 1, z = -0.5 })
		Forms.act(1.05, { halo, void, rim, heart, star, rays }, function(t)
			local at = palm()
			if not at then
				return true
			end
			-- сжался, вспыхнул, подержался и схлопнулся
			local k = t < CAST and 0.65 * (t / CAST) ^ 2 or Forms.over(math.clamp((t - CAST) / 0.14, 0, 1)) * 0.4 + 0.65
			k *= 1 - Forms.ss(0.72, 1.02, t)
			local beat = 1 + 0.08 * math.sin(t * 40)
			Light.show(halo, at, 6 * k * beat, BLOOD, 0.2)
			Light.show(void, at, 2.7 * k, NIGHT, 0.05)
			Light.show(rim, at, 2.8 * k * beat, BLOOD, 0.05, t * 6)
			Light.show(heart, at, 1.9 * k, BLOOD:Lerp(WHITE, 0.45), 0.05)
			Light.show(star, at, 2.9 * k * beat, WHITE, 0, t * 1.5)
			Light.show(rays, at, t > CAST and 11 + 34 * (t - CAST) or 0, BLOOD, 0.45 + 0.55 * Forms.ss(CAST, CAST + 0.4, t), 0.3)
			return nil
		end)
		-- замах: тёмное стекается в ладонь
		for i = 1, LOW and 3 or 6 do
			local d = (rng:NextUnitVector() + V3(0, 0.3, 0)).Unit * 5
			dread(function()
				local at = palm()
				return at and at + d
			end, palm, 0.15, 0.8, i * 0.012)
		end
		task.delay(CAST, function()
			local at, now = palm(), get()
			if not at or not now then
				return
			end
			-- МОЛНИИ во все стороны: длинные первыми, потом короткие, потом последние одиночные
			local cam = eye()
			local count = LOW and 9 or 18
			for i = 1, count do
				local a = i / count * TAU + rng:NextNumber(-0.16, 0.16)
				local long = i % 3 == 0
				local d = (cam.RightVector * math.cos(a) + cam.UpVector * math.sin(a) - cam.LookVector * rng:NextNumber(-0.55, 0.25)).Unit
				local len = (long and rng:NextNumber(13, 19) or rng:NextNumber(6, 11)) * (small and 0.62 or 1)
				if d.Y < 0 then
					len = math.min(len, (at.Y - floor.Y) / -d.Y) -- в землю, а не под неё
				end
				local tip = d * len
				dread(palm, function()
					local q = palm()
					return q and q + tip
				end, long and rng:NextNumber(0.42, 0.6) or rng:NextNumber(0.24, 0.42), long and 0.62 or 0.85, i % 4 * 0.03 + (i > count * 0.7 and 0.18 or 0))
			end
			-- белые дуги давления
			for i = 1, LOW and 4 or 7 do
				awe(palm, i * 2.4, 2.2, (small and 5 or 7) + i * (small and 0.7 or 1.4), i % 3 == 0 and EMBER or WHITE, 0.45, i * 0.035, 1.4)
			end
			local wide = small and 13 or 34
			ring(CF(floor + V3(0, 0.12, 0)), 1.5, wide, small and 1.6 or 2.6, BLOOD, 0.65)
			Light.ripple(CF(floor + V3(0, 0.2, 0)), 1, wide * 0.72, 0.35, WHITE, 0.55, { bright = 1.2, wait = 0.08, le = 0.4, z = 0.4 })
			flames(get, BLOOD, NIGHT, 7, 2.8, 5, 0.7)
			Forms.cracks(floor, 9, small and 5 or 9, 2.2, NIGHT, BLOOD)
			kit.puff(at, LOW and 14 or 34, { color = EMBER, color2 = BLOOD, size = 0.9, life = 0.8, speed = 34, up = 4 })
			kit.puff(floor, LOW and 5 or 12, { texture = kit.PUFF, color = hex("3A1218"), color2 = hex("120507"), size = 2.4, size2 = 5, tr = 0.45, life = 1, speed = 20, up = 3 })
			kit.light(at, BLOOD, 34, 5, 0.6)
			local rig = rigOf()
			if rig then
				rig.gust = 1.3
			end
			if mine then
				Fx.Cine.punch(3)
			end
			Fx.addShake(mine and 0.85 or 0.4, at)
			Fx.sound("roar", 1.2)
			Fx.sound("heavy", 0.8)
			for i, b in info.blocks or {} do
				if not LOW or i <= 6 then
					dread(palm, b, 0.34, 0.9, 0.012 * i)
				end
				Light.flare(b, 2.6, BLOOD, 0.24, { wait = 0.02 * i + 0.04 })
			end
			for i, id in info.ids or {} do
				local m = mobs and mobs[id]
				if m then
					dread(palm, function()
						return m.pos + V3(0, 2 * (m.scale or 1), 0)
					end, 0.4, 0.7, 0.02 * math.min(i, 8))
					hold(m, info.stun - CAST, function()
						return mobs[id] == m
					end)
				end
			end
			local boss = info.resist and mobs and mobs[info.resist]
			if boss then
				-- мировой босс не гнётся: молния разбилась о него
				local s = boss.scale or 1
				local spot = boss.pos + V3(0, 3 * s, 0)
				spot += (at - spot).Unit * 1.6 * s
				dread(palm, spot, 0.45, 0.8)
				for i = 1, LOW and 3 or 6 do
					dread(spot, spot + (rng:NextUnitVector() + (at - spot).Unit * 0.7 + V3(0, 0.4, 0)).Unit * rng:NextNumber(5, 9), 0.35, 1, 0.07 + i * 0.012)
				end
				for i = 1, 3 do
					awe(spot, i * 2.1, 2 * s, (3 + i) * s, WHITE, 0.45, 0.06 + i * 0.03)
				end
				Fx.text(boss.pos + V3(0, 8 * s, 0), "RESISTED", EMBER, 34)
			end
		end)
	end

	---------------------------------------------------------------------------
	local NAME = { iron = { "IRON WILL", LILAC }, seer = { "SEER'S WILL", MINT }, king = { "KING'S WILL", EMBER } }
	-- id: UserId, kind: какая воля, info: от сервера, get: корень игрока, rigOf: его Rig, mobs: мобы боя, mine: это я
	function Will.play(id, kind, info, get, rigOf, mobs, mine)
		local root = get()
		local cam = workspace.CurrentCamera
		if not root or (root.CFrame.Position - cam.CFrame.Position).Magnitude > 260 then
			return
		end
		local rig = rigOf()
		if rig and not rig:show(kind) then
			rig:castSkill()
		end
		Fx.text(root.CFrame.Position + V3(0, 5.4, 0), NAME[kind][1], NAME[kind][2], 32)
		if kind == "iron" then
			iron(begin(id, "iron"), info, get, rigOf, mine)
		elseif kind == "seer" then
			seer(begin(id, "seer"), info, Balance.Wills.seer.n, get, rigOf, mobs, mine)
		else
			king(info, get, rigOf, mobs, mine)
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
