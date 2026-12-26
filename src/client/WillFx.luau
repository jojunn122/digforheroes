-- ТРИ ВОЛИ (Treasures.Wills, считает server/Wills). Видны всем вокруг, экран темнеет только у того, кто включил. Как их видит владелец (2026-12-26):
-- iron: руки и оружие покрыты гладким чёрным лаком, по краю цветная обводка (Highlight) и мягкое сияние. Цвет выбирает игрок у Ink Master (tint). impact: искра там, куда попал удар.
-- seer: глаза горят красным, вокруг бирюзовые волны и силуэты. foresee: контуры следующего удара босса до того, как он замахнулся. dodge: героя на миг стёрли, и он уже в другом месте.
-- king: никаких жестов рукой. Из головы идут три толчка воли: кольца и купол во все стороны. Солдаты падают лицом в пол (felled в Leaden.stepMob), босс данжа шатается, мировой босс падает на колено (Crimson.halt).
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
	-- силуэт героя: крупные детали, полупрозрачные. Вернёт { part, место от корня } и где стоял герой. Корень мог уже прыгнуть (рывок),
	-- а модель ещё на старом месте: тогда считаем от самой модели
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
		local out, home, mid = {}, root.CFrame, Vector3.zero
		local n = math.min(#list, LOW and 9 or 16)
		for i = 1, n do
			mid += list[i].CFrame.Position / n
		end
		if (mid - home.Position).Magnitude > 4 then
			home = CF(mid) * home.Rotation
		end
		for i = 1, n do
			out[i] = { p = copy(list[i], color, M.Neon, tr), cf = home:ToObjectSpace(list[i].CFrame) }
			out[i].p.Parent = model
		end
		-- у моделей героев раскраска внутри сетки, поэтому цвет силуэту даёт заливка
		mark.FillColor, mark.OutlineColor, mark.FillTransparency, mark.OutlineTransparency, mark.DepthMode = color, color:Lerp(WHITE, 0.55), 0.45, 0.15, Enum.HighlightDepthMode.Occluded
		mark.Adornee = model
		mark.Parent = Fx.folder
		return out, model, mark
	end
	-- силуэт отделился от героя и ушёл по dir (в осях героя). from: стоит в этой точке, а не у героя, wait: появится позже
	local function echo(rig, root, dir, color, tr, life, from, wait)
		if not rig or not rig.model.Parent or rig.gone then
			return
		end
		local base = from and CF(from) * root.CFrame.Rotation or root.CFrame
		local list, model, mark = shadow(rig, root, color, tr)
		for _, o in list do
			o.p.CFrame = CF(0, 1e4, 0)
		end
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
		end, wait)
	end

	---------------------------------------------------------------------------
	-- IRON WILL
	local INK = hex("08070B")
	local FLOW = 0.17 -- сколько секунд лак заливает одну часть руки
	local tints = {} -- UserId -> цвет обводки
	function Will.tint(id, color)
		tints[id] = color
	end
	local function tintOf(id)
		return tints[id] or hex(Balance.Wills.iron.color)
	end
	local function spark(p, len, color, wide, wait)
		volt(p, p + (rng:NextUnitVector() + V3(0, 0.25, 0)).Unit * len, { life = rng:NextNumber(0.14, 0.22), body = color:Lerp(WHITE, 0.6), rim = color, lit = true, wide = wide or 1, wait = wait })
	end
	-- удар в броне: чёрные осколки и короткая искра цвета обводки в точке попадания
	function Will.impact(id, pos)
		local e = Will.live[id] and Will.live[id].iron
		local now = os.clock()
		if not e or e.gone or now < (e.hitAt or 0) or (pos - eye().Position).Magnitude > 120 then
			return
		end
		e.hitAt = now + 0.14
		local color = tintOf(id)
		for i = 1, LOW and 1 or 3 do
			spark(pos, rng:NextNumber(1.8, 3.2), color, 1.2, i * 0.012)
		end
		Light.flare(pos, 2.2, color, 0.14)
		Light.ripple(facing(pos) * ANG(PI / 2, 0, 0), 0.4, 1.9, 0.36, INK, 0.2, { le = 0, bright = 1 })
		Light.ripple(facing(pos) * ANG(PI / 2, 0, 0), 0.4, 1.95, 0.13, color, 0.2, { bright = 1.3, z = 0.3 })
	end
	local function iron(id, e, time, get, rigOf, mine)
		local root = get()
		local p = root.CFrame.Position
		if mine then
			Fx.Cine.night(0.32, 0.35, hex("08060C"))
			Fx.Cine.punch(1.2)
		end
		-- кулаки сжались: короткий удар, кольцо по земле, лак потёк от кистей к плечам
		task.delay(0.22, function()
			local now = get()
			if e.gone or not now then
				return
			end
			local at, color = now.CFrame.Position, tintOf(id)
			local foot = CF(at - V3(0, 2.7, 0))
			Light.ripple(foot, 1, 9, 1.6, INK, 0.5, { le = 0, bright = 1, fade = 0.15 })
			Light.ripple(foot, 1, 9.3, 0.3, color, 0.5, { bright = 1.2, z = 0.3 })
			kit.puff(at, LOW and 6 or 14, { color = color, color2 = color:Lerp(BLACK, 0.4), size = 0.6, life = 0.5, speed = 18, up = 5 })
			kit.light(at, color, 16, 2, 0.3)
			Fx.addShake(mine and 0.35 or 0.15, at)
			Fx.sound("heavy", 1.45)
		end)

		-- чёрные копии рук и оружия лежат в одной модели: обводка (Highlight) идёт по краю всей руки, а не по каждой детали
		local coats, whose, body = {}, nil, nil
		local shell, line = Instance.new("Model"), Instance.new("Highlight")
		shell.Name, shell.Parent = "IronWill", Fx.folder
		line.FillTransparency, line.OutlineTransparency, line.DepthMode, line.Adornee, line.Parent = 1, 1, Enum.HighlightDepthMode.Occluded, shell, Fx.folder
		local function strip()
			for _, o in coats do
				o.s:Destroy()
				Forms.give(o.shine)
				Forms.give(o.halo)
				Forms.give(o.rim)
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
				o.s.Parent = shell
				o.s.Reflectance = 0.1
				o.shine, o.halo = Light.line("glow", { bright = 1.4, z = 0.25, n = 3 }), Light.line("glow", { bright = 1.1, z = -0.5, n = 3 })
				o.rim = Light.line("solid", { bright = 1.2, z = 0.12, n = 3, le = 0.3 })
				o.front = not o.gun and Light.hoop("solid", { bright = 1.2, z = 0.2, n = 5 }) or nil
				table.insert(coats, o)
			end
			body = rig.bare and coats[1] and coats[1].p or nil
		end
		Forms.act(time + 1, {}, function(t, _, dt)
			local now, rig = get(), rigOf()
			e.out = math.clamp((e.out or 0) + (e.gone and dt / 0.4 or 0), 0, 1)
			if e.out >= 1 or not now or not now.Parent or not rig or rig.dead then
				strip()
				shell:Destroy()
				line:Destroy()
				return true
			end
			-- сменил героя, облик или скин пересобрался: одеваем заново
			if rig ~= whose or body and not body.Parent then
				dress(rig)
			end
			local seen = rig.model.Parent ~= nil and not rig.gone
			local color = tintOf(id)
			-- перед концом обводка мигает
			local low = time - t < 2.5 and 0.5 + 0.5 * math.sin(t * 15) or 0
			line.OutlineColor = color
			line.OutlineTransparency = seen and 0.02 + 0.98 * math.max(1 - Forms.ss(0.15, 0.4, t), e.out, 0.75 * low) or 1
			local cam = eye().Position
			for _, o in coats do
				local q, s = o.p, o.s
				-- течёт от кисти к плечу, в конце так же стекает
				local k = Forms.ss(0, 1, (t - 0.1) / FLOW - o.rank) * (1 - Forms.ss(0, 1, e.out * 3 - (2 - o.rank)))
				local on = seen and k > 0.02 and q.Transparency < 0.6
				s.Transparency = on and 0 or 1
				if not on then
					Light.off(o.shine)
					Light.off(o.halo)
					Light.off(o.rim)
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
				-- лак чёрный, цвета в нём самая малость
				s.Color = INK:Lerp(color, 0.05 + 0.3 * (1 - k))
				local mid = s.CFrame.Position
				local to = cam - mid
				to -= axis * to:Dot(axis)
				if to.Magnitude < 0.05 then
					continue
				end
				to = to.Unit
				local cross, w, half = axis:Cross(to), wide / 2 + 0.02, long * (o.gun and 1 or k) / 2
				-- блик лака со стороны камеры, тонкая цветная кромка с другого бока и мягкое сияние позади руки. Кромка и сияние дают цвет и там,
				-- где Highlight не рисуется (слабый телефон)
				local n = (to * 0.82 + cross * 0.57) * w
				Light.put(o.shine, mid + n + axis * half * 0.78, mid + n - axis * half * 0.62, wide * 0.42, wide * 0.26, WHITE:Lerp(color, 0.35), 1 - 0.8 * k, 1)
				local m = (to * 0.34 - cross * 0.94) * w
				Light.put(o.rim, mid + m + axis * half * 0.92, mid + m - axis * half * 0.92, 0.075 * rig.scale, nil, color, 1 - k * (1 - 0.7 * low))
				Light.put(o.halo, mid + axis * half * 1.2, mid - axis * half * 1.2, wide * 2.7, nil, color, 1 - 0.6 * k * (1 - 0.7 * low))
				if o.front then
					if k < 0.97 then
						Light.putHoop(o.front, cf * CF(0, -size.Y / 2 + size.Y * k, 0), wide * 0.62, 0.14 * rig.scale, color:Lerp(WHITE, 0.4), 0)
					else
						Light.off(o.front)
					end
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
	-- промах. from, to: сервер перенёс героя из-под удара. Его стёрли на миг: на старом месте застыл силуэт, между точками цепочка теней и смаз,
	-- герой проявился уже на новом. Без from героя переносить нельзя (он сам бьёт): тогда просто размылся на месте
	function Will.dodge(id, left, get, rigOf, from, to, mine)
		local e = Will.live[id] and Will.live[id].seer
		local root, rig = get(), rigOf()
		if not e or not root then
			return
		end
		e.left = left
		local at = root.CFrame.Position
		if not from then
			local side = rng:NextNumber() < 0.5 and 1 or -1
			for i = 1, LOW and 1 or 2 do
				echo(rig, root, V3(side * (i == 1 and 3.4 or -2.2), 0, 0.4), i == 1 and TEAL or MINT:Lerp(TEAL, 0.4), i == 1 and 0.35 or 0.62, 0.5)
			end
			local right, front = root.CFrame.RightVector * side, root.CFrame.LookVector
			omen(at + front * 8 + right * 2.6 + V3(0, 1.6, 0), at - front * 6 + right * 3.6, 0.42)
			awe(at + V3(0, 0.4, 0), side * 1.4, 2.4, 4.6, MINT, 0.35)
			ring(facing(at) * ANG(PI / 2, 0, 0), 1.4, 5, 0.45, TEAL, 0.4)
			Fx.text(at + V3(0, 4.4, 0), "MISS!", MINT, 30)
			Fx.sound("slash", 1.9)
			return
		end
		local way = to - from
		local n = LOW and 1 or math.clamp(math.floor(way.Magnitude / 7), 1, 3)
		-- силуэт там, где героя «стёрли», и тени по дороге: каждая появляется чуть позже и живёт короче
		echo(rig, root, V3(0, 0, 0), MINT, 0.2, 0.5, from)
		for i = 1, n do
			echo(rig, root, V3(0, 0, 0), TEAL, 0.45, 0.3, from:Lerp(to, i / (n + 1)), 0.018 * i)
		end
		if rig then
			rig.blink = 0.11
		end
		-- смаз: полосы на разной высоте протянулись и сжались к новому месту
		for i = 1, LOW and 3 or 6 do
			local up = V3(rng:NextNumber(-0.5, 0.5), -2.2 + 4.6 * (i - 0.5) / (LOW and 3 or 6), rng:NextNumber(-0.5, 0.5))
			local streak, w = Light.line(i % 2 == 0 and "solid" or "glow", { bright = 1.4, z = 0.3 }), i % 2 == 0 and 0.16 or 1.5
			Forms.act(0.3, { streak }, function(t, k)
				local a, b = from:Lerp(to, Forms.ss(0.25, 0.95, k)) + up, from:Lerp(to, math.min(1, t / 0.05)) + up
				Light.put(streak, a, b, w * 0.4 * (1 - k), w * (1 - k), i % 2 == 0 and WHITE or TEAL, i % 2 == 0 and 0 or 0.25)
				return nil
			end)
		end
		-- красный удар прошёл сквозь пустое место
		local cross = way.Magnitude > 0.1 and way.Unit:Cross(Vector3.yAxis) or Vector3.xAxis
		omen(from + cross * 7 + V3(0, 6, 0), from - cross * 3 - V3(0, 2.5, 0), 0.45)
		ring(CF(from - V3(0, 2.7, 0)), 0.6, 4, 0.5, TEAL, 0.35)
		task.delay(0.08, function()
			local foot = to - V3(0, 2.7, 0)
			ring(CF(foot), 0.6, 7.5, 0.9, TEAL, 0.42)
			ring(facing(to) * ANG(PI / 2, 0, 0), 0.8, 4.6, 0.5, MINT, 0.32)
			awe(to + V3(0, 0.4, 0), math.atan2(way.Z, way.X), 1.6, 4.4, MINT, 0.3)
			kit.puff(foot, LOW and 5 or 12, { texture = kit.PUFF, color = hex("BFEFE4"), color2 = TEAL, size = 1.2, size2 = 2.8, tr = 0.5, life = 0.5, speed = 13, up = 2 })
			kit.light(to, TEAL, 18, 2.6, 0.25)
			Fx.text(to + V3(0, 4.4, 0), "DODGE!", MINT, 32)
		end)
		if mine then
			-- рывок обзора: мир дёрнулся вместе с героем
			Fx.Cine.punch(7)
			Fx.Cine.roll(way:Dot(eye().RightVector) > 0 and 1 or -1)
		end
		Fx.sound("slash", 1.9)
		Fx.sound("beam", 2.2)
	end

	---------------------------------------------------------------------------
	-- СЛЕДУЮЩИЙ УДАР БОССА: призрачные контуры там, куда он попадёт. Сервер шлёт прогноз раз в 0.2 с (m: босс, info: n номер удара, left сколько до замаха,
	-- zones = { { shapes, t } }), контуры доезжают плавно. Настоящая красная зона залита краской, а тут только края и бледное дно: их не спутать
	local future
	local GHOST = hex("FF2A45")
	local LIMIT = LOW and 8 or 14
	local function ghost(s, first)
		local q = { list = {} }
		local function add(h)
			table.insert(q.list, h)
			return h
		end
		if s.safe then
			q.kind = "safe"
			q.edge = add(Light.hoop("solid", { bright = 1.2, le = 0.35 }))
			q.floor = part(Vector3.one, CF(0, 1e4, 0), RED, 1, Enum.PartType.Cylinder, M.SmoothPlastic)
			q.spots = {}
			for i = 1, #s.safe do
				q.spots[i] = { add(Light.hoop("solid", { bright = 1.4, z = 0.2 })), add(Light.line("glow", { bright = 1.1 })) }
			end
		elseif s.b and V3(s.b.X - s.a.X, 0, s.b.Z - s.a.Z).Magnitude > 1 then
			q.kind = "line"
			q.sides = {}
			for i = 1, 4 do
				q.sides[i] = add(Light.line("solid", { bright = 1.2, le = 0.35 }))
			end
			q.floor = part(Vector3.one, CF(0, 1e4, 0), RED, 1, nil, M.SmoothPlastic)
		else
			q.kind = s.inner and "ring" or "round"
			q.edge = add(Light.hoop("solid", { bright = 1.2, le = 0.35 }))
			q.near = (s.inner or first) and add(Light.hoop("solid", { bright = 1.2, le = 0.35 })) or nil
			if not s.inner then
				q.floor = part(Vector3.one, CF(0, 1e4, 0), RED, 1, Enum.PartType.Cylinder, M.SmoothPlastic)
			end
		end
		return q
	end
	local function drop(f)
		for _, q in f.items do
			for _, h in q.list do
				Forms.give(h)
			end
			if q.floor then
				q.floor:Destroy()
			end
		end
		f.items = {}
	end
	function Will.unsee()
		if future then
			future.gone, future = true, nil
		end
	end
	function Will.foresee(info, m)
		if future and (future.m ~= m or future.n ~= info.n) then
			Will.unsee()
		end
		-- все фигуры удара по порядку, лишние в конце не показываем
		local flat = {}
		for _, z in info.zones or {} do
			for _, s in z.shapes do
				if not (s.burn and s.burn > 1 or s.spin and s.spin > 1) then
					table.insert(flat, { s = s, t = z.t + (s.t or 0) })
				end
			end
		end
		table.sort(flat, function(a, b)
			return a.t < b.t
		end)
		local f = future
		if not f then
			f = { m = m, n = info.n, items = {}, k = 0, age = 0 }
			future = f
			-- красные нити от босса к первым местам удара
			for i = 1, math.min(#flat, LOW and 2 or 5) do
				local s = flat[i].s
				local spot = s.b and (s.a + s.b) / 2 or s.g or s.a
				omen(m.pos + V3(0, 3.2 * (m.scale or 1), 0), spot + V3(0, 0.6, 0), 0.6, i * 0.04)
			end
			Fx.sound("good", 1.7)
			Forms.act(60, {}, function(_, _, dt)
				f.age += dt
				f.fresh += dt
				f.left = math.max(0, f.left - dt)
				if f.fresh > 0.7 and future == f then
					Will.unsee()
				end
				f.k = math.clamp(f.k + dt * (f.gone and -5 or 6), 0, 1)
				if f.k <= 0 and f.gone then
					drop(f)
					return true
				end
				local blink = 0.12 + 0.1 * math.sin(f.age * 11)
				for _, q in f.items do
					local s, c = q.s, q.now
					local go = 1 - math.exp(-14 * dt)
					c.a, c.r = c.a:Lerp(s.a, go), c.r + (s.r - c.r) * go
					c.b = c.b and s.b and c.b:Lerp(s.b, go)
					local late = 0.45 * q.late
					local tr = 1 - f.k * (1 - blink - late)
					local w = 0.34 * math.clamp((eye().Position - c.a).Magnitude / 45, 0.6, 1.8)
					local cf = CF(c.a + V3(0, 0.34, 0))
					if q.floor then
						q.floor.Transparency = 1 - f.k * (0.17 - 0.1 * q.late)
					end
					if q.kind == "line" then
						local d = V3(c.b.X - c.a.X, 0, c.b.Z - c.a.Z)
						local side = d.Magnitude > 0.1 and V3(-d.Z, 0, d.X).Unit * c.r or Vector3.zero
						local up = V3(0, 0.34, 0)
						local p = { c.a + side + up, c.b + side + up, c.b - side + up, c.a - side + up }
						for i, h in q.sides do
							Light.put(h, p[i], p[i % 4 + 1], w, w, GHOST, tr)
						end
						if d.Magnitude > 0.1 then
							q.floor.Size, q.floor.CFrame = V3(c.r * 2, 0.1, d.Magnitude), CFrame.lookAt((c.a + c.b) / 2 + V3(0, 0.12, 0), V3(c.b.X, (c.a.Y + c.b.Y) / 2 + 0.12, c.b.Z))
						end
						continue
					end
					Light.putHoop(q.edge, cf, c.r, w, GHOST, tr)
					if q.floor then
						q.floor.Size, q.floor.CFrame = V3(0.1, c.r * 2, c.r * 2), CF(c.a + V3(0, 0.12, 0)) * ANG(0, 0, PI / 2)
					end
					if q.kind == "ring" then
						Light.putHoop(q.near, cf, s.inner, w, GHOST, tr)
					elseif q.near then
						-- тонкое кольцо сходится к краю: сомкнулось, и босс замахнулся
						Light.putHoop(q.near, cf, c.r * (1 + 0.55 * math.clamp(f.left / Balance.Wills.seer.look, 0, 1)), w * 0.45, GHOST, 1 - 0.75 * f.k)
					end
					for i, o in q.spots or {} do
						-- туда надо встать: светлые круги
						local z = s.safe[i]
						if not z or z.b then
							Light.off(o[2])
							continue
						end
						Light.putHoop(o[1], CF(z.a + V3(0, 0.4, 0)), z.r, w * 1.6, hex("4DFFC4"), 1 - 0.95 * f.k)
						Light.put(o[2], z.a, z.a + V3(0, 26, 0), z.r * 1.7, z.r * 1.7, TEAL, 1 - 0.4 * f.k, 1)
					end
				end
				return nil
			end)
		end
		f.fresh, f.left = 0, info.left or 0
		local count = math.min(#flat, LIMIT)
		if #f.items ~= count then
			drop(f)
		end
		local t0 = flat[1] and flat[1].t or 0
		local long = count > 0 and math.max(0.6, flat[count].t - t0) or 1
		for i = 1, count do
			local s = table.clone(flat[i].s)
			s.a = s.g or s.a
			local q = f.items[i]
			if not q or (q.kind == "line") ~= (s.b ~= nil and V3(s.b.X - s.a.X, 0, s.b.Z - s.a.Z).Magnitude > 1) or q.kind == "safe" and #s.safe ~= #q.spots then
				if q then
					for _, h in q.list do
						Forms.give(h)
					end
					if q.floor then
						q.floor:Destroy()
					end
				end
				q = ghost(s, i <= 4)
				q.now = { a = s.a, b = s.b, r = s.r }
				f.items[i] = q
			end
			q.s, q.late = s, (flat[i].t - t0) / long
		end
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
	-- звёзды оглушения над головой босса: наклонное кольцо крутится, пока он держится за голову
	local function crown(m, time, here)
		local s = m.scale or 1
		local a, b = Light.hoop("solid", { bright = 1.3, z = 0.3 }), Light.hoop("solid", { le = 0, z = 0.2 })
		Forms.act(time, { a, b }, function(t, k)
			if not here() then
				return true
			end
			local on = Forms.over(math.min(1, t / 0.25)) * (1 - Forms.ss(0.93, 1, k))
			local high = m.rig and m.rig.beastPoint and m.rig.frames and m.rig.frames.head and m.rig.frames.head.Position.Y + 1.5 * s or m.pos.Y + 5.4 * s
			local cf = CF(m.pos.X, high, m.pos.Z) * ANG(0, t * 2.6, 0) * ANG(0.3, 0, 0)
			Light.putHoop(b, cf, 1.25 * s * on, 0.42 * s, NIGHT, 0.1)
			Light.putHoop(a, cf, 1.25 * s * on, 0.13 * s, BLOOD, 0)
			return nil
		end)
	end
	local BEATS = { 0.16, 0.44, 0.74 } -- три толчка воли
	local function king(info, get, rigOf, mobs, mine)
		local root = get()
		local floor = root.CFrame.Position - V3(0, 2.9, 0)
		local small = info.blocks ~= nil -- в шахте места мало: волна короче
		local wide = small and 14 or 46
		if mine then
			Fx.Cine.night(0.75, 1.1, hex("1E0308"))
			Fx.Cine.punch(-3)
		end
		-- откуда идёт воля: середина головы
		local function mind()
			local now, rig = get(), rigOf()
			if not now then
				return nil
			end
			local J = rig and (rig.G or rig.frames)
			return J and J.head and J.head.Position or now.CFrame.Position + V3(0, 1.8, 0)
		end
		-- вдох: воздух вокруг головы сжимается в точку
		for i = 1, LOW and 2 or 4 do
			local h = Light.hoop("solid", { bright = 1.2, le = i % 2 == 0 and 0 or 1 })
			Forms.act(0.15, { h }, function(_, k)
				local at = mind()
				if not at then
					return true
				end
				Light.putHoop(h, facing(at) * ANG(PI / 2, 0, 0), (3 + 2.2 * i) * (1 - k * k) + 0.4, 0.1 + 0.35 * k, i % 2 == 0 and NIGHT or BLOOD, 0.75 - 0.7 * k)
				return nil
			end)
		end
		-- вокруг головы, пока воля бьёт: тёмный ореол с алой кромкой, на каждый толчок вздрагивает. Лицо не закрывает: он позади головы
		local halo, rim, glow = Light.board("void", { z = -1.2, le = 0 }), Light.board("ring", { bright = 1.3, z = -1.1 }), Light.board("glow", { bright = 1.1, z = -1.3 })
		Forms.act(1.35, { halo, rim, glow }, function(t)
			local at = mind()
			if not at then
				return true
			end
			local beat = 0
			for _, b in BEATS do
				beat = math.max(beat, t > b and 1 - (t - b) / 0.26 or 0)
			end
			local on = Forms.ss(0.08, 0.2, t) * (1 - Forms.ss(1.0, 1.35, t))
			Light.show(glow, at, (6.5 + 5 * beat) * on, BLOOD, 0.45)
			Light.show(halo, at, (3.6 + 1.6 * beat) * on, NIGHT, 0.25)
			Light.show(rim, at, (3.9 + 2 * beat) * on, BLOOD:Lerp(WHITE, 0.25 * beat), 0.1, t * 3)
			return nil
		end)
		for i, wait in BEATS do
			local far, power = wide * (0.62 + 0.19 * i), i == 3 and 1 or 0.75
			task.delay(wait, function()
				local at = mind()
				if not at then
					return
				end
				local foot = CF(at.X, floor.Y + 0.14, at.Z)
				local sec = 0.6 + 0.1 * i
				-- купол воли: тонкая оболочка летит во все стороны. До камеры не долетает, тает раньше: иначе красит весь экран
				local dome = part(Vector3.one, CF(at), BLOOD, 0.35, Enum.PartType.Ball, M.ForceField)
				local eye = math.max(4, (workspace.CurrentCamera.CFrame.Position - at).Magnitude)
				Forms.act(sec, {}, function(_, k)
					local r = far * (1 - (1 - k) ^ 2.4)
					dome.Size, dome.Transparency = Vector3.one * math.max(0.5, r * 2), 0.35 + 0.65 * math.max(Forms.ss(0.25, 0.95, k), Forms.ss(eye * 0.35, eye * 0.8, r))
					if k > 0.96 or r > eye * 0.8 then
						dome:Destroy()
						return true
					end
					return nil
				end)
				-- кольца: по земле, на уровне головы и лицом к камере. Чёрное широкое, алая кромка, белая нитка
				Light.ripple(foot, 3, far, 3 * power, NIGHT, sec, { le = 0, bright = 1, fade = 0.1 })
				Light.ripple(foot, 3, far * 1.03, 1.1 * power, BLOOD, sec, { bright = 1.3, z = 0.2 })
				Light.ripple(foot, 3, far * 0.97, 0.3, WHITE, sec * 0.8, { bright = 1.2, z = 0.4, le = 0.5 })
				-- кольца у головы идут на высоте камеры: дальше полпути до неё они легли бы полосой во весь экран
				local high = math.min(far * 0.8, eye * 0.5)
				Light.ripple(CF(at), 2.6, high, 0.8 * power, BLOOD, sec * 0.6, { bright = 1.4 })
				Light.ripple(CF(at) * ANG(0.12, 0, 0.1), 2.6, high * 0.9, 0.2, WHITE, sec * 0.5, { bright = 1.2, z = 0.3 })
				local face = facing(at) * ANG(PI / 2, 0, 0)
				Light.ripple(face, 2.8, small and 9 or 15, 1.2 * power, NIGHT, 0.4, { le = 0, bright = 1, fade = 0.2 })
				Light.ripple(face, 2.8, small and 9.3 or 15.6, 0.45 * power, BLOOD, 0.42, { bright = 1.4, z = 0.3 })
				for q = 1, LOW and 2 or 4 do
					awe(mind, q * TAU / (LOW and 2 or 4) + i * 0.7, 1.6, (small and 5 or 8) + 2 * i, q % 2 == 0 and EMBER or WHITE, 0.36, q * 0.015, 1.3)
				end
				-- пыль и трещины там, где волна прошла по земле
				kit.puff(foot.Position, LOW and 6 or 16, { texture = kit.PUFF, color = hex("4A2026"), color2 = hex("150609"), size = 2.2, size2 = 5.5, tr = 0.5, life = 0.9, speed = small and 18 or 36, up = 2 })
				if i == 1 then
					Forms.cracks(floor, 8, small and 4 or 8, 2.4, NIGHT, BLOOD)
				end
				kit.light(at, BLOOD, 34, 4.5 * power, 0.35)
				local rig = rigOf()
				if rig then
					rig.gust = 1.3
				end
				if mine then
					Fx.Cine.punch(3 + 1.5 * i)
					Forms.act(0.14, {}, function(_, k)
						Fx.Cine.squeeze(0.5 * power * (1 - k))
						return nil
					end)
				end
				Fx.addShake((mine and 0.8 or 0.4) * power, at)
				Fx.addGlow(0.25 * power, at)
				Fx.sound("heavy", 0.95 - 0.12 * i)
				if i == 1 then
					Fx.sound("roar", 0.8)
				end
			end)
		end
		-- до кого волна дошла, того и сжала
		local speed = wide / 0.4
		local at0 = root.CFrame.Position
		for i, b in info.blocks or {} do
			local wait = BEATS[1] + (b - at0).Magnitude / speed
			Light.flare(b, 3, BLOOD, 0.26, { wait = wait })
			if not LOW or i <= 5 then
				dread(b, b + (b - at0).Unit * 3.5 + V3(0, 1.5, 0), 0.26, 1.3, wait)
			end
		end
		for i, id in info.ids or {} do
			local m = mobs and mobs[id]
			if m then
				local s = m.scale or 1
				local wait = BEATS[1] + math.min(0.45, (m.pos - at0).Magnitude / speed)
				local function here()
					return mobs[id] == m and not (m.rig and m.rig.dead)
				end
				task.delay(wait, function()
					if not here() then
						return
					end
					local head = m.pos + V3(0, (m.boss and 4.6 or 2.4) * s, 0)
					Light.flare(head, (m.boss and 7 or 4.5) * s ^ 0.6, BLOOD, 0.24)
					for q = 1, LOW and 1 or m.boss and 6 or 2 do
						dread(head, head + (rng:NextUnitVector() + V3(0, 0.5, 0)).Unit * rng:NextNumber(1.4, 2.8) * s, 0.3, 1.1, q * 0.015)
					end
					hold(m, info.stun - wait, here)
					if m.boss then
						crown(m, info.stun - wait, here)
						ring(facing(head) * ANG(PI / 2, 0, 0), s, 4.5 * s, 0.5 * s, BLOOD, 0.45)
						Fx.text(m.pos + V3(0, 7 * s, 0), "STUNNED!", EMBER, 38)
					end
				end)
			end
		end
	end

	---------------------------------------------------------------------------
	local NAME = { iron = { "IRON WILL", WHITE }, seer = { "SEER'S WILL", MINT }, king = { "KING'S WILL", EMBER } }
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
		Fx.text(root.CFrame.Position + V3(0, 5.4, 0), NAME[kind][1], kind == "iron" and tintOf(id):Lerp(WHITE, 0.35) or NAME[kind][2], 32)
		if kind == "iron" then
			iron(id, begin(id, "iron"), info, get, rigOf, mine)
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
