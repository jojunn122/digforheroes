-- ТРИ ВОЛИ (Treasures.Wills, считает server/Wills). Видны всем вокруг, экран темнеет только у того, кто включил. Вид по гайду владельца (2026-12-26):
-- iron: сначала на руках виден бледный слой, потом они чернеют от кисти к плечу. Твёрдый глянец: резкие блики, без пламени и сияния, по краю тонкая
-- линия (Highlight), её цвет игрок выбирает у Ink Master (tint). impact: удар не касается цели (дуги давления, перед ней зазор) и рвёт её изнутри.
-- seer: волны радара по земле, каждый враг откликается своим цветом (answer): красный опасен, бирюзовый далеко, бледный напуган. Красный пунктир это
-- линия атаки. foresee: синий кадр будущего, все зоны одним пятном, красным горит только настоящий удар. dodge: героя на миг стёрли, на старом месте остался след.
-- king: никаких жестов рукой. Из головы идут три толчка давления. Слабые падают, а с сильным (босс) воли сталкиваются (clash): только тут рвётся
-- воздух и бьют чёрно-красные молнии. Потом 5 секунд воля живёт в руках и оружии (soak), удары идут без касания. Урон от этого не меняется.
return function(Fx, part)
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Balance, SkillShapes, Outline = require(Shared.Balance), require(Shared.SkillShapes), require(Shared.Outline)
	local LOW = kit.QUALITY < 1
	local V3, CF, ANG, PI, TAU = Vector3.new, CFrame.new, CFrame.Angles, math.pi, math.pi * 2
	local hex, M = Color3.fromHex, Enum.Material
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	-- краски из палитры гайда, больше никаких
	local HAZE, INK, SHEEN, GLINT = hex("8FA6C8"), hex("11131A"), hex("39405A"), hex("DDE6F4")
	local TEAL, MINT, RED, BLUE = hex("12A594"), hex("8ADCD0"), hex("E5484D"), hex("3E63DD")
	local WINE, BLOOD, NIGHT, TEAR = hex("7A1226"), hex("D11A2F"), hex("14080C"), hex("F4A6A8")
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
	-- уборка для Forms.act: сработает и тогда, когда кадр затянулся и последний шаг пропал. Клади в список, свои детали удаляй только так
	local function tidy(fn)
		return { give = fn }
	end
	-- плоскость лицом к камере в точке p
	local function facing(p)
		return CF(p) * eye().Rotation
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
				core, edge = Forms.take("volt" .. shape, body, M.SmoothPlastic, 0), Forms.take("voltrim" .. shape, rim, M.Neon, 0)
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
	-- дуга у головы, когда Seer's Will спасла от удара: лицом к камере: вылетела и растаяла. turn: куда смотрит, far: радиус в конце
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
				table.insert(out, { p = p, side = side, sleeve = bone == "slv", rank = n == "2" and 1 or n == "3" and 0.5 or bone == "band" and 0.5 or 1.6, gun = true, cloth = true })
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
		mark.FillColor, mark.OutlineColor, mark.FillTransparency, mark.OutlineTransparency, mark.DepthMode = color, color:Lerp(WHITE, 0.55), 0.35, 0.15, Enum.HighlightDepthMode.Occluded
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
		local bin = tidy(function()
			model:Destroy()
			mark:Destroy()
		end)
		Forms.act(life, { bin }, function(_, k)
			if k > 0.94 then
				return true
			end
			local cf = base * CF(dir * (1 - (1 - math.min(1, k / 0.45)) ^ 3))
			for _, o in list do
				o.p.CFrame = cf * o.cf
				o.p.Transparency = tr + (0.98 - tr) * Forms.ss(0.2, 0.75, k)
			end
			mark.FillTransparency = 0.35 + 0.65 * Forms.ss(0.5, 0.93, k)
			mark.OutlineTransparency = 0.15 + 0.85 * Forms.ss(0.4, 0.92, k)
			return nil
		end, wait)
	end

	-- вдоль чего вытянута деталь: у руки это Y, у оружия самая длинная сторона. Вернёт длину, ось и толщину
	local function bone(o, size, cf)
		if o.gun and size.X > size.Y and size.X >= size.Z then
			return size.X, cf.RightVector, math.min(size.Y, size.Z)
		elseif o.gun and size.Z > size.Y then
			return size.Z, cf.LookVector, math.min(size.X, size.Y)
		end
		return size.Y, cf.UpVector, math.min(size.X, size.Z)
	end

	---------------------------------------------------------------------------
	-- УДАР ПОД ВОЛЕЙ
	-- чем бьёт герой: кисть или оружие, что ближе к точке удара. arms: детали из limbs
	local function fist(arms, pos)
		local best, far = nil, 1e9
		for _, o in arms or {} do
			if o.rank < 1 and not o.cloth and o.p.Parent then
				local d = (o.p.CFrame.Position - pos).Magnitude
				if d < far then
					best, far = o.p.CFrame.Position, d
				end
			end
		end
		return best
	end
	-- ВЫБРОС: от кулака к цели летят дуги давления, одна шире другой. До цели не долетают: видно, что удар её не коснулся
	local function emit(from, pos, color, lit)
		local way = from and pos - from
		local len = way and way.Magnitude or 0
		if len < 1.2 or len > 18 then
			return
		end
		local dir = way / len
		local turn = CFrame.lookAt(Vector3.zero, dir, math.abs(dir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis) * ANG(PI / 2, 0, 0)
		for i = 1, LOW and 2 or 3 do
			local h = Light.hoop("solid", { bright = 1.1, le = 0.35, z = 0.3, n = LOW and 4 or 8 })
			Forms.act(0.24, { h }, function(_, k)
				local q = 1 - (1 - k) ^ 2
				Light.putHoop(h, CF(from + dir * len * (0.1 + 0.62 * q)) * turn, 0.4 + (0.45 + 0.4 * i) * q, (0.3 - 0.06 * i) * (1 - k * 0.6), i == 1 and lit or color, 0.05 + 0.9 * k ^ 3)
				return nil
			end, (i - 1) * 0.04)
		end
	end
	-- ПРОБОЙ ИЗНУТРИ: трещины растут из середины цели наружу. Стоят чуть ближе к камере, чтобы тело цели их не закрыло
	local function pierce(pos, size, body, rim, n, life)
		local to = eye().Position - pos
		local at = to.Magnitude > 1 and pos + to.Unit * math.min(2, to.Magnitude * 0.2) or pos
		local turn, right, up = rng:NextNumber(0, TAU), eye().RightVector, eye().UpVector
		for i = 1, n do
			local a = turn + (i + rng:NextNumber(-0.3, 0.3)) / n * TAU
			volt(at, at + (right * math.cos(a) + up * math.sin(a)) * size * rng:NextNumber(0.7, 1.15), { life = life, body = body, rim = rim, wide = 1.7, step = 9 })
		end
		local back, front = Forms.take("star", rim, M.Neon, 0), Forms.take("star", body, M.SmoothPlastic, 0)
		Forms.act(life * 0.8, { back, front }, function(_, k)
			local r = size * 0.5 * Forms.over(math.min(1, k / 0.3)) * (1 - Forms.ss(0.5, 1, k))
			local cf = facing(at) * ANG(0, 0, turn)
			Forms.put(back, cf, V3(r * 1.3, r * 1.3, r))
			Forms.put(front, cf * CF(0, 0, 0.12), V3(r, r, r))
			return nil
		end)
	end
	local hits = {} -- UserId -> когда можно рисовать следующий удар
	function Will.impact(id, pos)
		local live = Will.live[id]
		local e, k = live and live.iron, live and live.king
		e, k = e and not e.gone and e or nil, k and k.soaked and not k.gone and k or nil
		local now = os.clock()
		if not e and not k or now < (hits[id] or 0) or (pos - eye().Position).Magnitude > 120 then
			return
		end
		hits[id] = now + 0.14
		if k then
			-- воля короля поверх удара: алые дуги и чёрно-красный разрыв
			emit(fist(k.arms, pos), pos, BLOOD, TEAR)
			pierce(pos, 2.5, NIGHT, BLOOD, LOW and 3 or 5, 0.28)
			kit.light(pos, BLOOD, 12, 1.6, 0.16)
		else
			emit(fist(e.arms, pos), pos, HAZE, GLINT)
			pierce(pos, 2, INK, HAZE, LOW and 3 or 5, 0.3)
			Light.ripple(facing(pos) * ANG(PI / 2, 0, 0), 0.4, 2.1, 0.1, Will.color(id), 0.22, { bright = 1.1, z = 0.6, le = 0.3 })
		end
	end

	---------------------------------------------------------------------------
	-- IRON WILL
	local FLOW = 0.17 -- за сколько секунд чернеет одна часть руки
	local tints = {} -- UserId -> цвет линии по краю
	function Will.tint(id, color)
		tints[id] = color
	end
	function Will.color(id)
		return tints[id] or hex(Balance.Wills.iron.color)
	end
	local function iron(id, e, time, get, rigOf, mine)
		if mine then
			Fx.Cine.night(0.32, 0.35, hex("0A0C12"))
			Fx.Cine.punch(1.2)
		end
		-- кулаки сжались: короткий удар, тонкое кольцо по земле, руки чернеют от кистей к плечам
		task.delay(0.22, function()
			local now = get()
			if e.gone or not now then
				return
			end
			local at = now.CFrame.Position
			local foot = CF(at - V3(0, 2.7, 0))
			Light.ripple(foot, 1, 8.6, 0.95, INK, 0.45, { le = 0, bright = 1, fade = 0.15 })
			Light.ripple(foot, 1, 9, 0.2, HAZE, 0.45, { bright = 1, z = 0.3, le = 0.3 })
			kit.puff(foot.Position, LOW and 4 or 10, { texture = kit.PUFF, color = HAZE, color2 = SHEEN, size = 0.8, size2 = 2, tr = 0.6, life = 0.5, speed = 12, up = 1 })
			Fx.addShake(mine and 0.35 or 0.15, at)
			Fx.sound("heavy", 1.45)
		end)

		-- чёрные копии рук и оружия лежат в одной модели: линия (Highlight) идёт по краю всей руки, а не по каждой детали
		local coats, whose, body = {}, nil, nil
		local shell, line = Instance.new("Model"), Instance.new("Highlight")
		shell.Name, shell.Parent = "IronWill", Fx.folder
		line.FillTransparency, line.OutlineTransparency, line.DepthMode, line.Adornee, line.Parent = 1, 1, Enum.HighlightDepthMode.Occluded, shell, Fx.folder
		local function strip()
			for _, o in coats do
				o.s:Destroy()
				for _, h in o.lines do
					Forms.give(h)
				end
			end
			coats = {}
		end
		local function dress(rig)
			strip()
			whose = rig
			local list, sleeved = limbs(rig), {}
			for _, o in list do
				if o.sleeve then
					sleeved[o.side] = true
				end
			end
			for _, o in list do
				-- под рукавом рука не видна: блик лежит на самом рукаве
				local bare = not o.cloth and not (sleeved[o.side] and o.rank > 0 and not o.gun)
				o.s = copy(o.p, INK, M.SmoothPlastic, 1)
				o.s.Parent = shell
				o.s.Reflectance = 0.16
				-- shine: резкий блик, dot: его короткий хвост, cold: холодный отлив с другого бока
				o.lines = {}
				if bare or o.sleeve then
					o.shine = Light.line("solid", { z = 0.24, le = 0.2 })
					table.insert(o.lines, o.shine)
				end
				if bare then
					o.dot, o.cold = Light.line("solid", { z = 0.24, le = 0.2 }), Light.line("solid", { z = 0.16, le = 0 })
					table.insert(o.lines, o.dot)
					table.insert(o.lines, o.cold)
				end
				if LOW and bare then
					-- слабый телефон Highlight не рисует: там цвет игрока даёт эта полоска
					o.rim = Light.line("solid", { bright = 1.1, z = 0.12, le = 0.2 })
					table.insert(o.lines, o.rim)
				end
				if not o.gun then
					o.front = Light.hoop("solid", { bright = 1.1, z = 0.2, n = 5, le = 0.3 })
					table.insert(o.lines, o.front)
				end
				table.insert(coats, o)
			end
			e.arms = coats
			body = rig.bare and coats[1] and coats[1].p or nil
		end
		local rang = false
		local bin = tidy(function()
			strip()
			shell:Destroy()
			line:Destroy()
		end)
		Forms.act(time + 1, { bin }, function(t, _, dt)
			local now, rig = get(), rigOf()
			e.out = math.clamp((e.out or 0) + (e.gone and dt / 0.4 or 0), 0, 1)
			if e.out >= 1 or not now or not now.Parent or not rig or rig.dead then
				return true
			end
			-- сменил героя, облик или скин пересобрался: одеваем заново
			if rig ~= whose or body and not body.Parent then
				dress(rig)
			end
			local seen = rig.model.Parent ~= nil and not rig.gone
			-- перед концом линия мигает. Первые полсекунды она бледная: это ещё невидимый слой, его выдала только сила
			local low = time - t < 2.5 and 0.5 + 0.5 * math.sin(t * 15) or 0
			local color = HAZE:Lerp(Will.color(id), Forms.ss(0.3, 0.6, t))
			line.OutlineColor = color
			line.OutlineTransparency = seen and 0.02 + 0.98 * math.max(1 - Forms.ss(0, 0.08, t), e.out, 0.75 * low) or 1
			local cam = eye().Position
			local wave = (t % 2.8) / 0.13 - 2 -- блик пробегает от кисти к плечу
			for _, o in coats do
				local q, s = o.p, o.s
				-- чернеет от кисти к плечу, в конце так же сходит
				local k = Forms.ss(0, 1, (t - 0.1) / FLOW - o.rank) * (1 - Forms.ss(0, 1, e.out * 3 - (2 - o.rank)))
				local there = seen and q.Transparency < 0.6
				local on = there and k > 0.02
				if not on then
					-- невидимый слой: бледная плёнка, пока до этой части не дошла чернота
					s.Transparency = there and t < 1 and not e.gone and 0.72 or 1
					s.Size, s.CFrame, s.Color = q.Size + V3(0.16, 0.1, 0.16) * rig.scale, q.CFrame, HAZE
					for _, h in o.lines do
						Light.off(h)
					end
					continue
				end
				local size, cf = q.Size + V3(0.07, 0.05, 0.07) * rig.scale, q.CFrame
				local long, axis, wide = bone(o, size, cf)
				if o.gun then
					s.Size, s.CFrame = size, cf
					s.Transparency = 1 - k
				else
					s.Size, s.CFrame = V3(size.X, size.Y * k, size.Z), cf * CF(0, -(1 - k) * size.Y / 2, 0)
					s.Transparency = 0
				end
				s.Color = INK:Lerp(SHEEN, 0.6 * (1 - k))
				local mid = s.CFrame.Position
				local to = cam - mid
				to -= axis * to:Dot(axis)
				if to.Magnitude < 0.05 then
					continue
				end
				to = to.Unit
				local cross, w, half = axis:Cross(to), wide / 2 + 0.02, long * (o.gun and 1 or k) / 2
				-- твёрдый глянец: блик тонкий и с резким краем, сходит на нет, за ним короткий хвост
				local n = (to * 0.86 + cross * 0.51) * w
				local fat = math.min(wide * 0.17, 0.2 * rig.scale) * (1 + 1.1 * math.max(0, 1 - math.abs(wave - o.rank)))
				local tr = 1 - 0.95 * k
				if o.shine then
					Light.put(o.shine, mid + n + axis * half * 0.8, mid + n - axis * half * 0.28, fat * 0.45, fat, GLINT, tr)
				end
				local m = (to * 0.55 - cross * 0.83) * w
				if o.dot then
					Light.put(o.cold, mid + m + axis * half * 0.86, mid + m - axis * half * 0.86, fat * 1.5, fat * 1.2, SHEEN, 1 - 0.85 * k)
					Light.put(o.dot, mid + n - axis * half * 0.42, mid + n - axis * half * 0.62, fat * 0.9, fat * 0.5, GLINT, tr)
				end
				if o.rim then
					m = (to * 0.3 - cross * 0.95) * w
					Light.put(o.rim, mid + m + axis * half * 0.92, mid + m - axis * half * 0.92, 0.09 * rig.scale, nil, color, 1 - k * (1 - 0.7 * low))
				end
				if o.front then
					if k < 0.97 and not e.gone then
						Light.putHoop(o.front, cf * CF(0, -size.Y / 2 + size.Y * k, 0), wide * 0.62, 0.1 * rig.scale, GLINT, 0)
					else
						Light.off(o.front)
					end
				end
			end
			-- затвердело до плеча: на кулаках вспыхнул блик
			if not rang and t > 0.1 + FLOW * 3 and seen then
				rang = true
				for _, o in coats do
					if o.rank == 0 then
						local q = o.p
						Forms.glint(function()
							local c = q.CFrame.Position
							return c + (eye().Position - c).Unit * 0.7 * rig.scale
						end, 1.5 * rig.scale, GLINT, 0.3)
					end
				end
			end
			return nil
		end)
	end

	---------------------------------------------------------------------------
	-- SEER'S WILL
	local EYES = { -0.21, 0.21 }
	-- ЛИНИЯ АТАКИ: красный пунктир с наконечником бежит дугой из a в b
	local function omen(a, b, life, wait, high)
		local n = LOW and 5 or 8
		local list = {}
		for i = 1, n + 2 do
			list[i] = Light.line("solid", { bright = 1.15, z = 0.5, le = 0.45 })
		end
		Forms.act(life, list, function(t, k)
			local p, q = typeof(a) == "function" and a() or a, typeof(b) == "function" and b() or b
			if not p or not q then
				return true
			end
			local mid = (p + q) / 2 + V3(0, (high or 0.45) * (q - p).Magnitude, 0)
			local function at(u)
				return p:Lerp(mid, u):Lerp(mid:Lerp(q, u), u)
			end
			local head, tail = math.min(1, t / 0.18), Forms.ss(0.6, 1, k)
			local w = 0.21 * math.clamp((eye().Position - mid).Magnitude / 34, 0.7, 2.4)
			local run = t * 2.2 % 1
			for i = 1, n do
				-- штрихи бегут к цели
				local u0, u1 = math.max(tail, (i - 1.55 + run) / n), math.min(head - 0.03, (i - 1 + run) / n)
				if u1 - u0 > 0.012 then
					Light.put(list[i], at(u0), at(u1), w, w, RED, 0)
				else
					Light.off(list[i])
				end
			end
			local tip = at(head)
			local d = tip - at(math.max(0, head - 0.05))
			local side = d:Cross(eye().Position - tip)
			for i = 1, 2 do
				if d.Magnitude > 0.01 and side.Magnitude > 0.01 and tail < 0.97 then
					local back = tip - d.Unit * w * 5 + side.Unit * w * (i == 1 and 2.8 or -2.8)
					Light.put(list[n + i], tip, back, w * 1.5, w * 1.1, RED, 0)
				else
					Light.off(list[n + i])
				end
			end
			return nil
		end, wait)
	end
	-- ОТКЛИК: волна дошла до врага, и видно, что он чувствует. Красный: опасен, бирюзовый: далеко и спокоен, бледный: напуган (его держит King's Will).
	-- Силуэт виден и сквозь стены, но только хозяину воли
	local function answer(m, d, wait, mine)
		local scared = os.clock() < (m.held or 0)
		local color = scared and MINT or (m.boss or d < 32) and RED or TEAL
		local s = m.scale or 1
		for i = 1, 2 do
			Light.ripple(function()
				return CF(m.pos + V3(0, 0.16, 0))
			end, 0.7 * s, (1.4 + 1.1 * i) * s, 0.34 * s ^ 0.5, color, 0.75, { bright = 1.1, wait = wait + (i - 1) * 0.1, le = 0.35 })
		end
		local model = mine and m.rig and m.rig.model
		if model then
			local mark
			local bin = tidy(function()
				if mark then
					mark:Destroy()
				end
			end)
			Forms.act(0.95, { bin }, function(_, k)
				if k > 0.93 or not model.Parent then
					return true
				end
				if not mark then
					mark = Instance.new("Highlight")
					mark.FillColor, mark.OutlineColor, mark.DepthMode, mark.Adornee, mark.Parent = color, color:Lerp(WHITE, 0.3), Enum.HighlightDepthMode.AlwaysOnTop, model, Fx.folder
				end
				local tr = Forms.ss(0.3, 0.93, k)
				mark.FillTransparency, mark.OutlineTransparency = 0.55 + 0.45 * tr, 0.05 + 0.95 * tr
				return nil
			end, wait)
		end
		return color == RED
	end
	local function seer(e, time, n, get, rigOf, mobs, mine)
		e.left = n
		local root = get()
		if mine then
			Fx.Cine.night(0.5, 0.9, hex("031513"))
			Fx.Cine.punch(-1.5)
		end
		Fx.sound("good", 0.6)
		local function chest()
			local now = get()
			return now and now.CFrame.Position + V3(0, 0.4, 0)
		end
		local function foot()
			local now = get()
			return CF((now or root).CFrame.Position - V3(0, 2.65, 0))
		end
		-- волна радара по земле: ушла до far за sec секунд, враги на её пути откликаются. lines: от скольких врагов видно линию атаки
		local function sweep(far, sec, wide, wait, lines, speak)
			Light.ripple(foot, 1.6, far, wide, TEAL, sec, { bright = 1.1, wait = wait, le = 0.4 })
			Light.ripple(foot, 1.6, far * 0.965, wide * 0.24, MINT, sec * 0.95, { bright = 1.1, wait = wait, le = 0.5, z = 0.3 })
			local c = speak and chest()
			if not c then
				return
			end
			local list = {}
			for _, m in mobs or {} do
				local d = m.pos and (m.pos - c).Magnitude
				if d and d < 90 then
					table.insert(list, { m = m, d = d })
				end
			end
			table.sort(list, function(a, b)
				return a.d < b.d
			end)
			for i = 1, math.min(LOW and 5 or 10, #list) do
				local m, d = list[i].m, list[i].d
				-- когда край волны дойдёт до врага (ход у ripple: 1 - (1 - k)^3)
				local late = wait + sec * (1 - (1 - math.clamp((d - 1.6) / (far - 1.6), 0, 0.9)) ^ (1 / 3))
				if answer(m, d, late, mine) and i <= lines then
					omen(function()
						return m.pos + V3(0, 2.6 * (m.scale or 1), 0)
					end, function()
						-- у самой груди наконечники слиплись бы в пятно
						local q = chest()
						local to = q and m.pos - q
						return q and q + to.Unit * math.min(2.6, to.Magnitude * 0.3) + V3(0, 0.8, 0)
					end, 0.85, late + 0.12)
				end
			end
		end
		for i = 1, 3 do
			sweep(34 - 5 * i, 1, 1.15 - 0.2 * i, 0.06 + (i - 1) * 0.2, LOW and 2 or 4, i == 1)
		end
		-- чутьё расходится сферой: тонкие кольца вокруг героя в трёх плоскостях
		local round = math.min(11, (eye().Position - root.CFrame.Position).Magnitude * 0.5)
		for i = 0, LOW and 1 or 5 do
			Light.ripple(function()
				local c = chest()
				return c and CF(c) * ANG(0, i % 3 * PI / 3 + 0.3, 0) * ANG(PI / 2, 0, 0) or CF(0, 1e4, 0)
			end, 1.4, round, 0.3, i % 3 == 0 and MINT or TEAL, 0.75, { bright = 1.1, wait = 0.06 + i // 3 * 0.24, le = 0.45 })
		end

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
		local pulse = 1.7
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
				Light.show(o.hot, at, 0.5 * s * on, WHITE:Lerp(MINT, 0.45), 0, 0, 1.4)
				Light.show(o.halo, at, 1.05 * s * on, TEAL, 0.05 + 0.3 * low, 0, 1.5)
				local bend = temple:Lerp(o.lag, 0.55) - V3(0, 0.15 * s, 0)
				Light.put(o.tail, at, o.lag, 0.8 * s * on, 0.2, TEAL, 0, 0.5, temple, bend)
				Light.put(o.core, at, o.lag, 0.17 * s * on, 0.02, MINT, 0, 0, temple, bend)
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
				sweep(16, 1.1, 0.5, 0, LOW and 1 or 2, true)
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
			omen(at + front * 9 + right * 2.6 + V3(0, 1.6, 0), at - front * 5 + right * 3.6 - V3(0, 2, 0), 0.5, 0, 0.12)
			awe(at + V3(0, 0.4, 0), side * 1.4, 2.4, 4.6, MINT, 0.35)
			Light.ripple(facing(at) * ANG(PI / 2, 0, 0), 1.4, 5, 0.35, TEAL, 0.4, { bright = 1.1, le = 0.4 })
			Fx.text(at + V3(0, 4.4, 0), "MISS!", MINT, 30)
			Fx.sound("slash", 1.9)
			return
		end
		local way = to - from
		local n = LOW and 1 or math.clamp(math.floor(way.Magnitude / 7), 1, 3)
		-- силуэт там, где героя «стёрли», и тени по дороге: каждая появляется чуть позже и живёт короче
		echo(rig, root, V3(0, 0, 0), MINT, 0.3, 0.6, from)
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
		omen(from + cross * 9 + V3(0, 4, 0), from + V3(0, 0.6, 0), 0.6, 0, 0.3)
		Light.ripple(CF(from - V3(0, 2.7, 0)), 0.6, 4, 0.4, MINT, 0.4, { bright = 1.1, le = 0.4 })
		task.delay(0.08, function()
			local foot = to - V3(0, 2.7, 0)
			Light.ripple(CF(foot), 0.6, 7.5, 0.8, TEAL, 0.42, { bright = 1.1, le = 0.4 })
			Light.ripple(CF(foot), 0.6, 7.1, 0.18, MINT, 0.4, { bright = 1.1, le = 0.4, z = 0.3 })
			Light.ripple(facing(to) * ANG(PI / 2, 0, 0), 0.8, 4.4, 0.3, MINT, 0.32, { bright = 1.1, le = 0.4 })
			awe(to + V3(0, 0.4, 0), math.atan2(way.Z, way.X), 1.6, 4.4, MINT, 0.3)
			kit.puff(foot, LOW and 5 or 12, { texture = kit.PUFF, color = MINT, color2 = TEAL, size = 1.2, size2 = 2.8, tr = 0.5, life = 0.5, speed = 13, up = 2 })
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
	-- zones = { { shapes, t } }), контур доезжает плавно. Удары подряд слиты в одно пятно с общим краем (Outline), вокруг
	-- него уголки кадра. Будущее синее, а красным горит только настоящая зона: их не спутать
	local future
	local LIMIT = 26 -- сколько фигур удара берём. На телефоне столько же: спрятанная зона хуже лишней линии
	local GAP = 0.55 -- удары, между которыми меньше, сливаются в одно пятно. Кто бьёт позже, тот отдельным бледным краем
	local FADE = LOW and { 1, 0.5 } or { 1, 0.55, 0.35 }
	local LINES, TILES = 120, LOW and 20 or 64 -- 26 кругов порознь это 104 дуги: у каждого должен быть край
	local FROST = BLUE:Lerp(WHITE, 0.55)
	-- небо гаснет (бьёт везде, кроме кругов света): общего пятна нет, показываем пол и места, куда встать
	local function ghost(s)
		local q = { list = {}, spots = {} }
		local function add(h)
			table.insert(q.list, h)
			return h
		end
		q.edge = add(Light.hoop("solid", { bright = 1.2, le = 0.35 }))
		q.floor = part(Vector3.one, CF(0, 1e4, 0), BLUE, 1, Enum.PartType.Cylinder, M.SmoothPlastic)
		for i = 1, #s.safe do
			q.spots[i] = { add(Light.hoop("solid", { bright = 1.4, z = 0.2 })), add(Light.line("glow", { bright = 1.1 })) }
		end
		return q
	end
	-- УГОЛКИ КАДРА: восемь чёрточек по углам прямоугольника. x, z: половины сторон, leg: длина чёрточки
	local function corners(list, cf, x, z, leg, w, color, tr)
		for i, h in list do
			local a, b = i % 4 < 2 and 1 or -1, i > 4 and 1 or -1
			local at = V3(a * x, 0, b * z)
			Light.put(h, cf * at, cf * (at - (i % 2 == 0 and V3(a * math.min(leg, x), 0, 0) or V3(0, 0, b * math.min(leg, z)))), w, w, color, tr)
		end
	end
	local function eight(o)
		local list = {}
		for i = 1, 8 do
			list[i] = Light.line("solid", o)
		end
		return list
	end
	-- видоискатель на боссе: уголки сошлись на нём и погасли. Этот кадр он ещё не сыграл
	local function lens(m)
		local list = eight({ bright = 1.15, z = 1, le = 0.35 })
		local s = m.scale or 1
		Forms.act(0.75, list, function(t, k)
			local r = 3.3 * s * (1.7 - 0.7 * Forms.over(math.min(1, t / 0.22)))
			corners(list, facing(m.pos + V3(0, 2.9 * s, 0)) * ANG(PI / 2, 0, 0), r, r, 1.3 * s, 0.2 * s ^ 0.7, BLUE, Forms.ss(0.6, 1, k))
			return nil
		end)
	end
	local function unsafe(f)
		for _, h in f.safe and f.safe.list or {} do
			Forms.give(h)
		end
		if f.safe then
			f.safe.floor:Destroy()
		end
		f.safe = nil
	end
	-- общий край и заливка по тому, где фигуры сейчас
	local function solve(f)
		local groups, high = {}, nil
		for _, q in f.items do
			groups[q.g] = groups[q.g] or {}
			table.insert(groups[q.g], q.now)
			high = high or q.now.a.Y
		end
		f.high, f.strokes, f.moved, f.solved = high, {}, 0, f.age
		if not high then
			f.tiles.n, f.discs.n, f.box = 0, 0, nil
			return
		end
		-- ОЧЕРЕДЬ: удары одной группы падают не разом (залп, спираль). late: 0 у острова, который бьёт первым, 1 у последнего
		local first, when = {}, {}
		for _, q in f.items do
			if q.g == 1 then
				table.insert(first, q.now)
				table.insert(when, q.t)
			end
		end
		local _, isle = Outline.islands(first)
		local soonest, t0, t1 = {}, math.huge, -math.huge
		for i, t in when do
			soonest[isle[i]] = math.min(soonest[isle[i]] or t, t)
		end
		for _, t in soonest do
			t0, t1 = math.min(t0, t), math.max(t1, t)
		end
		f.queue = t1 - t0 > 0.3
		local late = {}
		for i, s in first do
			late[s] = f.queue and (soonest[isle[i]] - t0) / (t1 - t0) or 0
		end
		local y = high + 0.34
		for _, e in Outline.trace(groups, LOW and 24 or 48) do
			if #f.strokes >= LINES then
				break
			end
			if not e.c then
				table.insert(f.strokes, { g = e.g, late = late[e.s] or 0, V3(e.p.X, y, e.p.Z), V3(e.q.X, y, e.q.Z) })
				continue
			end
			-- дуга кусками не больше четверти круга, иначе луч её не повторит
			local n = math.ceil((e.b - e.a) / (PI / 2) - 0.01)
			local step = (e.b - e.a) / n
			local pull = 4 / 3 * math.tan(step / 4) * e.r
			for i = 1, n do
				local a, b = e.a + (i - 1) * step, e.a + i * step
				local pa, pb = V3(math.cos(a), 0, math.sin(a)), V3(math.cos(b), 0, math.sin(b))
				local at = V3(e.c.X, y, e.c.Z)
				table.insert(f.strokes, { g = e.g, late = late[e.s] or 0, at + pa * e.r, at + pb * e.r, at + pa * e.r + V3(-pa.Z, 0, pa.X) * pull, at + pb * e.r - V3(-pb.Z, 0, pb.X) * pull })
			end
		end
		-- заливка только у того, что ударит первым. Круг сам по себе это один диск, слипшиеся фигуры режем на полоски
		local rounds, blob = Outline.split(first)
		f.discs.n, f.discs.late, f.tiles.late = #rounds, {}, {}
		for i, s in rounds do
			local p = f.discs[i]
			if not p then
				p = part(Vector3.one, CF(0, 1e4, 0), BLUE, 1, Enum.PartType.Cylinder, M.SmoothPlastic)
				f.discs[i] = p
			end
			f.discs.late[i] = late[s]
			p.Size, p.CFrame = V3(0.05, s.r * 2, s.r * 2), CF(s.a.X, high + 0.12, s.a.Z) * ANG(0, 0, PI / 2)
		end
		local rows = Outline.fill(blob, LOW and 1.6 or 0.8, TILES)
		f.tiles.n = #rows
		for i, r in rows do
			local p = f.tiles[i]
			if not p then
				p = part(Vector3.one, CF(0, 1e4, 0), BLUE, 1, nil, M.SmoothPlastic)
				f.tiles[i] = p
			end
			f.tiles.late[i] = 0
			for _, s in f.queue and blob or {} do
				if Outline.inside(s, (r[1] + r[2]) / 2, (r[3] + r[4]) / 2, 0) then
					f.tiles.late[i] = late[s]
					break
				end
			end
			p.Size, p.CFrame = V3(r[2] - r[1], 0.05, r[4] - r[3]), CF((r[1] + r[2]) / 2, high + 0.12, (r[3] + r[4]) / 2)
		end
		local x0, x1, z0, z1 = 1e9, -1e9, 1e9, -1e9
		for _, s in first do
			local r = s.square and s.box or s.r
			for _, p in { s.a, s.b or s.a } do
				x0, x1, z0, z1 = math.min(x0, p.X - r), math.max(x1, p.X + r), math.min(z0, p.Z - r), math.max(z1, p.Z + r)
			end
		end
		-- удар на всю арену: уголки ушли бы в стены, хватит краёв
		f.box = #first > 0 and math.max(x1 - x0, z1 - z0) < 84 and { V3((x0 + x1) / 2, high + 0.36, (z0 + z1) / 2), (x1 - x0) / 2 + 1.5, (z1 - z0) / 2 + 1.5 } or nil
	end
	function Will.unsee()
		if future then
			future.gone, future = true, nil
		end
	end
	-- один кадр прогноза
	local function draw(f, dt)
		local go = 1 - math.exp(-14 * dt)
		for _, q in f.items do
			local s, c = q.s, q.now
			f.moved += math.max((s.a - c.a).Magnitude, s.b and (s.b - c.b).Magnitude or 0, math.abs((s.r or 0) - (c.r or 0))) * go
			c.a, c.r, c.box = c.a:Lerp(s.a, go), s.r and c.r + (s.r - c.r) * go, s.box
			c.b = s.b and c.b:Lerp(s.b, go)
		end
		if f.moved > 0.05 and f.age - f.solved > (LOW and 0.07 or 0.035) then
			solve(f)
		end
		local blink = 0.1 + 0.08 * math.sin(f.age * 11)
		-- последние полсекунды до замаха краснеют уголки и светлая нитка по краю: пора уходить
		local hot = 1 - Forms.ss(0.1, 0.5, f.left)
		local soon = BLUE:Lerp(RED, hot)
		local cam = eye().Position
		local function thick(p)
			return math.clamp((cam - p).Magnitude / 45, 0.6, 1.8)
		end
		-- в залпе первые круги ярче, последние бледнее, и по ним раз за разом бежит огонёк в том порядке, в каком они упадут
		local run = f.age * 1.1 % 1.6 - 0.2
		local function spark(late)
			return f.queue and math.exp(-((late - run) / 0.13) ^ 2) * (1 - hot) or 0
		end
		-- край пятна: синяя линия и светлая нитка по ней
		for i = 1, math.max(#f.strokes, #f.pens) do
			local e, h = f.strokes[i], f.pens[i]
			if not e or i > LINES then
				if h then
					Light.off(h[1])
					if h[2] then
						Light.off(h[2])
					end
				end
				continue
			end
			if not h then
				local o = { bright = 1.2, le = 0.35, n = LOW and 5 or 10 }
				h = { Light.line("solid", o) }
				if not LOW then
					h[2] = Light.line("solid", { bright = 1.2, le = 0.5, n = 10, z = 0.2 })
				end
				f.pens[i] = h
			end
			local lit = e.g == 1 and spark(e.late) or 0
			local on = math.min(1, (FADE[e.g] or 0.3) * (1 - 0.5 * e.late) + 0.5 * lit)
			local w = 0.42 * (0.6 + 0.4 * on + 0.35 * lit) * thick(e[1])
			-- краснеют те, кто упадёт первым
			local burn = hot * (1 - e.late) ^ 1.5
			Light.put(h[1], e[1], e[2], w, w, e.g == 1 and BLUE:Lerp(FROST, 0.6 * lit):Lerp(RED, (LOW and 0.85 or 0.6) * burn) or BLUE, 1 - f.k * on * (1 - blink), nil, e[3], e[4])
			if h[2] then
				if e.g == 1 then
					Light.put(h[2], e[1], e[2], w * (0.28 + 0.2 * burn), nil, FROST:Lerp(RED, burn), 1 - f.k * on * (0.9 - blink), nil, e[3], e[4])
				else
					Light.off(h[2])
				end
			end
		end
		for _, list in { f.tiles, f.discs } do
			for i, p in ipairs(list) do
				local late = list.late and list.late[i] or 0
				p.Transparency = i <= list.n and 1 - (0.36 * (1 - 0.55 * late) + 0.22 * spark(late)) * f.k or 1
			end
		end
		-- один кадр вокруг ближнего удара. Уголки снаружи сходятся к нему всё время до замаха: коснулись, и босс бьёт
		local b = f.box
		if b then
			local open = (1.35 - 0.35 * Forms.over(math.min(1, f.age / 0.25))) * (1 + 0.16 * math.clamp(f.left / Balance.Wills.seer.look, 0, 1))
			corners(f.frame, CF(b[1]), b[2] * open, b[3] * open, math.clamp(math.min(b[2], b[3]) * 0.4, 2, 9), 0.75 * thick(b[1]), soon, 1 - f.k)
		else
			for _, h in f.frame do
				Light.off(h)
			end
		end
		local q = f.safe
		if q then
			local s = q.s
			local w = 0.34 * thick(s.a)
			Light.putHoop(q.edge, CF(s.a + V3(0, 0.34, 0)), s.r, w, BLUE, 1 - f.k * (1 - blink))
			q.floor.Transparency = 1 - f.k * 0.24
			q.floor.Size, q.floor.CFrame = V3(0.1, s.r * 2, s.r * 2), CF(s.a + V3(0, 0.12, 0)) * ANG(0, 0, PI / 2)
			for i, o in q.spots do
				-- туда надо встать: светлые круги
				local z = s.safe[i]
				if not z or z.b then
					Light.off(o[2])
					continue
				end
				Light.putHoop(o[1], CF(z.a + V3(0, 0.4, 0)), z.r, w * 1.6, TEAL:Lerp(MINT, 0.3), 1 - 0.95 * f.k)
				Light.put(o[2], z.a, z.a + V3(0, 26, 0), z.r * 1.7, z.r * 1.7, TEAL, 1 - 0.4 * f.k, 1)
			end
		end
	end
	-- get, rigOf: мой герой. Стоит на месте будущего удара: видит себя синим, как его отбросит
	function Will.foresee(info, m, get, rigOf)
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
		local fresh = not f
		if not f then
			f = { m = m, n = info.n, items = {}, k = 0, age = 0, pens = {}, tiles = { n = 0 }, discs = { n = 0 }, strokes = {}, moved = 0, solved = 0, frame = eight({ bright = 1.15, z = 0.1, le = 0.3 }) }
			future = f
		end
		f.fresh, f.left = 0, info.left or 0
		-- кто за кем бьёт: удары подряд в одной группе
		local g, last, count, dark = 1, flat[1] and flat[1].t or 0, 0, nil
		for _, q in flat do
			if q.t - last > GAP then
				g += 1
			end
			last = q.t
			if g > #FADE or count >= LIMIT then
				break
			end
			if q.s.safe then
				dark = dark or q.s
				continue
			end
			count += 1
			local s = table.clone(q.s)
			s.a = s.g or s.a
			local o = f.items[count]
			if not o or (o.s.b == nil) ~= (s.b == nil) or o.s.square ~= s.square or (o.s.inner == nil) ~= (s.inner == nil) then
				o = { now = { a = s.a, b = s.b, r = s.r, inner = s.inner, box = s.box, square = s.square } }
				f.items[count] = o
				f.moved = 1
			end
			if o.g ~= g then
				f.moved = 1
			end
			o.s, o.g, o.t, o.now.inner = s, g, q.t, s.inner
		end
		for i = #f.items, count + 1, -1 do
			f.items[i] = nil
			f.moved = 1
		end
		if f.safe and (not dark or #dark.safe ~= #f.safe.spots) then
			unsafe(f)
		end
		if dark then
			f.safe = f.safe or ghost(dark)
			f.safe.s = dark
		end
		if not fresh then
			return
		end
		solve(f)
		lens(m)
		local me, rig = get and get(), rigOf and rigOf()
		if me and rig then
			for _, z in info.zones or {} do
				if SkillShapes.hits(z.shapes, me.CFrame.Position, 0.5, true) then
					local away = me.CFrame:VectorToObjectSpace(me.CFrame.Position - m.pos) * V3(1, 0, 1)
					echo(rig, me, away.Magnitude > 0.1 and away.Unit * 4.5 or V3(0, 0, 4.5), BLUE, 0.45, 0.8)
					break
				end
			end
		end
		-- красные линии атаки от босса: по одной на каждый остров пятна, ближние к боссу первыми
		local first = {}
		for _, q in f.items do
			if q.g == 1 then
				table.insert(first, q.now)
			end
		end
		local spots = Outline.islands(first)
		table.sort(spots, function(a, b)
			return (a - m.pos).Magnitude < (b - m.pos).Magnitude
		end)
		for i = 1, math.min(#spots, LOW and 2 or 3) do
			omen(m.pos + V3(0, 3.2 * (m.scale or 1), 0), spots[i] + V3(0, 0.6, 0), 0.75, i * 0.05)
		end
		Fx.sound("good", 1.7)
		local bin = tidy(function()
			for _, h in f.pens do
				for _, l in h do
					Forms.give(l)
				end
			end
			for _, h in f.frame do
				Forms.give(h)
			end
			for _, list in { f.tiles, f.discs } do
				for _, p in ipairs(list) do
					p:Destroy()
				end
			end
			unsafe(f)
			if future == f then
				future = nil
			end
		end)
		Forms.act(60, { bin }, function(_, _, dt)
			f.age += dt
			f.fresh += dt
			f.left = math.max(0, f.left - dt)
			if f.fresh > 0.7 and future == f then
				Will.unsee()
			end
			f.k = math.clamp(f.k + dt * (f.gone and -5 or 6), 0, 1)
			if f.k <= 0 and f.gone then
				return true
			end
			draw(f, dt)
			return nil
		end)
	end

	---------------------------------------------------------------------------
	-- KING'S WILL
	-- молния воли: чёрная, край горит алым
	local function dread(a, b, life, wide, wait)
		volt(a, b, { life = life, body = NIGHT, rim = BLOOD, wide = wide, wait = wait, step = 0.14 })
	end
	-- воля держит моба. m = { pos, scale, boss }, here: он ещё в бою. Слабого придавило: чёрное пятно, и сверху раз за разом опускается кольцо.
	-- По боссу бьют разряды: его воля сопротивляется
	local function hold(m, time, here)
		local s = m.scale or 1
		local dark, rim = Light.hoop("solid", { le = 0 }), Light.hoop("solid", { le = 0.3, z = 0.2, bright = 1.1 })
		local press = (m.boss or not LOW) and Light.hoop("solid", { le = 0.2, bright = 1.1 }) or nil
		local zap = 0
		Forms.act(time, { dark, rim, press }, function(t, k, dt)
			if not here() then
				return true
			end
			local r = (4.6 - 1.9 * Forms.over(math.clamp(t / 0.25, 0, 1))) * s
			local tr = Forms.ss(0.92, 1, k)
			local cf = CF(m.pos + V3(0, 0.14, 0))
			Light.putHoop(dark, cf, r * 0.9, 0.9 * s, NIGHT, 0.15 + 0.85 * tr)
			Light.putHoop(rim, cf, r, 0.18 * s, m.boss and BLOOD or WINE, tr)
			if press then
				local q = (t % 0.9) / 0.9
				Light.putHoop(press, cf * CF(0, (m.boss and 5 or 3) * s * (1 - q) ^ 1.6, 0), r * (0.75 + 0.2 * q), 0.22 * s * (1 - q * 0.6), WINE:Lerp(TEAR, 0.25), math.max(tr, 0.15 + 0.85 * (1 - math.sin(PI * math.min(1, q * 1.15)))))
			end
			zap -= dt
			if m.boss and zap <= 0 and k < 0.9 then
				zap = (LOW and 0.42 or 0.2) * rng:NextNumber(0.7, 1.4)
				local a = rng:NextNumber(0, TAU)
				local high = rng:NextNumber(1, 4.5)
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
	-- СТОЛКНОВЕНИЕ ДВУХ ВОЛЬ: между героем и сильным врагом рвётся воздух, из разрыва во все стороны бьют чёрно-красные молнии
	local function clash(mind, m, mine)
		local a, s = mind(), m.scale or 1
		if not a then
			return
		end
		local b = m.pos + V3(0, 3.2 * s, 0)
		local far = (b - a).Magnitude
		local at = a:Lerp(b, math.clamp(10 / math.max(far, 1), 0.4, 0.62)) + V3(0, 1.2, 0)
		local size = math.clamp(far * 0.3, 4, 12)
		local function tear(name, wide, tall, tilt, wait, life)
			local hole, rim = Forms.take("riptear" .. name, TEAR, M.Neon, 1), Forms.take("riprim" .. name, BLOOD, M.Neon, 1)
			Forms.put(hole, CF(0, 1e4, 0), Vector3.one)
			Forms.put(rim, CF(0, 1e4, 0), Vector3.one)
			Forms.act(life, { rim, hole }, function(t, k)
				-- раскрылся за три кадра, дрожит и смыкается в нитку
				local open = Forms.over(math.min(1, t / 0.1)) * (1 - Forms.ss(0.5, 1, k)) * (1 + 0.08 * math.sin(t * 60))
				local cf = facing(at) * ANG(0, 0, tilt)
				local grow = tall * (0.55 + 0.45 * math.min(1, t / 0.08))
				Forms.put(hole, cf, V3(math.max(0.05, wide * open), grow, 1))
				Forms.put(rim, cf * CF(0, 0, 0.05), V3(math.max(0.08, wide * open), grow, 1.2))
				Forms.fade(hole, 0.5 + 0.5 * Forms.ss(0.5, 1, k))
				Forms.fade(rim, Forms.ss(0.8, 1, k))
				return nil
			end, wait)
		end
		tear("1", size * 1.7, size * 2.5, 0.06, 0, 0.95)
		if not LOW then
			tear("2", size * 0.7, size * 1.5, 0.8, 0.05, 0.6)
		end
		-- молнии: две к самим бойцам, остальные веером. Три залпа, каждый слабее
		local right, up = eye().RightVector, eye().UpVector
		for q, n in LOW and { 4, 3 } or { 8, 5, 4 } do
			local turn = rng:NextNumber(0, TAU)
			for i = 1, n do
				local w = turn + (i + rng:NextNumber(-0.25, 0.25)) / n * TAU
				dread(at, at + (right * math.cos(w) + up * math.sin(w)) * size * rng:NextNumber(0.8, 1.35) * (1.1 - 0.12 * q), 0.32, 1, (q - 1) * 0.2 + rng:NextNumber(0, 0.04))
			end
			dread(at, function()
				return m.pos + V3(0, 3.6 * s, 0)
			end, 0.3, 1.1, (q - 1) * 0.2)
		end
		pierce(at, size * 0.8, NIGHT, BLOOD, 0, 0.7)
		local face = facing(at) * ANG(PI / 2, 0, 0)
		Light.ripple(face, size * 0.3, size * 1.7, 0.5, TEAR, 0.45, { bright = 1.1, le = 0.4 })
		Light.ripple(face, size * 0.3, size * 1.3, 0.9, WINE, 0.4, { bright = 1, le = 0.1, wait = 0.06 })
		Light.ripple(CF(at.X, m.pos.Y + 0.2, at.Z), 1, size * 2, 1, NIGHT, 0.5, { le = 0, bright = 1, fade = 0.15 })
		Light.ripple(CF(at.X, m.pos.Y + 0.2, at.Z), 1, size * 2.05, 0.25, BLOOD, 0.5, { bright = 1.1, z = 0.2 })
		kit.light(at, BLOOD, 34, 3.5, 0.4)
		Fx.addShake(mine and 0.9 or 0.4, at)
		Fx.sound("heavy", 0.62)
		Fx.sound("beam", 0.7)
	end
	-- НАСЫЩЕНИЕ: воля осталась в руках и оружии. Короткие молнии обвивают руку, а из кулаков и оружия раз за разом бьют длинные разряды наружу: их видно
	-- и со спины, и из-за шинели. Удары в это время рисует impact
	local function soak(id, e, time, wait, get, rigOf)
		local whose, zap, burst, flip = nil, 0, 0, 1
		local halo = { Light.board("glow", { bright = 1.3, z = 0.6 }), Light.board("glow", { bright = 1.3, z = 0.6 }) }
		local fists = {}
		local bin = tidy(function()
			e.gone = true
			if Will.live[id].king == e then
				Will.live[id].king = nil
			end
		end)
		Forms.act(time, { bin, halo[1], halo[2] }, function(t, k, dt)
			local now, rig = get(), rigOf()
			if e.gone or not now or not now.Parent or not rig or rig.dead then
				return true
			end
			if rig ~= whose or e.arms[1] and not e.arms[1].p.Parent then
				whose, e.arms, fists = rig, limbs(rig), {}
				for _, o in e.arms do
					if o.side and o.rank == 0 then
						fists[o.side == "L" and 1 or 2] = o
					end
				end
			end
			e.soaked = true
			zap -= dt
			burst -= dt
			local s = rig.scale
			-- у небольшого героя разряды почти такие же крупные, как у великана: иначе с игровой камеры это тонкие нитки
			local grand = math.max(s, 1.35)
			local seen = rig.model.Parent and not rig.gone
			-- в начале вспыхнули, в последнюю секунду слабеют
			local power = Forms.ss(0, 0.06, k) * (1 - 0.6 * Forms.ss(0.75, 1, k))
			for i = 1, 2 do
				local o = fists[i]
				if o and seen and o.p.Transparency < 0.98 then
					Light.show(halo[i], o.p.CFrame.Position, (3.4 + 0.6 * math.sin(t * 23 + i * 2)) * s * power, BLOOD, 0.3)
				else
					Light.off(halo[i])
				end
			end
			if not seen or #e.arms == 0 then
				return nil
			end
			local cam = eye()
			local function pick(want)
				for _ = 1, 8 do
					local o = e.arms[rng:NextInteger(1, #e.arms)]
					if not o.cloth and o.p.Transparency < 0.98 and (not want or want(o)) then
						return o
					end
				end
				return nil
			end
			if zap <= 0 then
				zap = (LOW and 0.12 or 0.05) * rng:NextNumber(0.7, 1.3) * (1 + k)
				local o = pick()
				local q = o and o.p
				local cf = q and q.CFrame
				if q then
					local long, axis, wide = bone(o, q.Size, cf)
					local to = cam.Position - cf.Position
					to -= axis * to:Dot(axis)
					if to.Magnitude > 0.05 then
						to = to.Unit
						-- от одного бока к другому наискосок: обвивает руку, а концы торчат наружу
						local cross, turn = axis:Cross(to), rng:NextNumber() < 0.5 and 1 or -1
						local reach = math.max(long / 2, s)
						local function pin(u, w, off)
							return cf:PointToObjectSpace(cf.Position + axis * reach * u + (to * math.cos(w) + cross * math.sin(w)) * (wide / 2 + off * s))
						end
						local p0, p1 = pin(rng:NextNumber(-1.1, -0.5), turn * rng:NextNumber(0.9, 1.6), 0.3), pin(rng:NextNumber(0.6, 1.4), -turn * rng:NextNumber(0.8, 1.5), rng:NextNumber(0.5, 1.3))
						dread(function()
							return q.Parent and q.CFrame * p0
						end, function()
							return q.Parent and q.CFrame * p1
						end, rng:NextNumber(0.16, 0.26), 2.4)
					end
				end
			end
			if burst <= 0 then
				burst = (LOW and 0.15 or 0.085) * rng:NextNumber(0.7, 1.3) * (1 + k)
				flip = -flip
				-- разряд наружу от тела: кулаки по очереди, иногда с оружия. Начало вынесено к камере, чтобы его не закрыла спина
				local o = rng:NextNumber() < 0.3 and pick(function(q)
					return q.gun
				end) or fists[flip > 0 and 1 or 2] or pick()
				if o and o.p.Transparency < 0.98 then
					local q = o.p
					local hand = q.CFrame.Position
					local out = (hand - now.CFrame.Position):Dot(cam.RightVector)
					local side = math.abs(out) > 0.35 * s and math.sign(out) or flip
					local a = rng:NextNumber(-0.75, 1.15)
					local way = cam.RightVector * side * math.cos(a) + cam.UpVector * math.sin(a)
					local len = rng:NextNumber(2.4, 4.4) * grand * (0.6 + 0.4 * power)
					local near = (cam.Position - hand).Unit * 1.6 * s + cam.RightVector * side * 0.4 * s
					local from, to = q.CFrame:PointToObjectSpace(hand + near), way * len + near
					dread(function()
						return q.Parent and q.CFrame * from
					end, function()
						return q.Parent and q.CFrame.Position + to
					end, rng:NextNumber(0.18, 0.28), 1.55 * (grand / s) ^ 0.8)
				end
			end
			return nil
		end, wait)
	end
	local BEATS = { 0.16, 0.44, 0.74 } -- три толчка воли
	local function king(id, e, info, get, rigOf, mobs, mine)
		local root = get()
		local floor = root.CFrame.Position - V3(0, 2.9, 0)
		local small = info.blocks ~= nil -- в шахте места мало: волна короче
		local wide = small and 14 or 46
		if mine then
			Fx.Cine.night(0.68, 1.1, hex("1A0307"))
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
				Light.putHoop(h, facing(at) * ANG(PI / 2, 0, 0), (3 + 2.2 * i) * (1 - k * k) + 0.4, 0.1 + 0.35 * k, i % 2 == 0 and NIGHT or WINE, 0.75 - 0.7 * k)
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
			Light.show(glow, at, (6 + 4 * beat) * on, WINE:Lerp(BLOOD, 0.5), 0.5)
			Light.show(halo, at, (3.6 + 1.6 * beat) * on, NIGHT, 0.25)
			Light.show(rim, at, (3.9 + 2 * beat) * on, WINE:Lerp(BLOOD, 0.4 + 0.6 * beat), 0.1, t * 3)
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
				local dome = part(Vector3.one, CF(at), WINE:Lerp(BLOOD, 0.4), 0.6, Enum.PartType.Ball, M.ForceField)
				local eye = math.max(4, (workspace.CurrentCamera.CFrame.Position - at).Magnitude)
				local bin = tidy(function()
					dome:Destroy()
				end)
				Forms.act(sec, { bin }, function(_, k)
					local r = far * (1 - (1 - k) ^ 2.4)
					dome.Size, dome.Transparency = Vector3.one * math.max(0.5, r * 2), 0.6 + 0.4 * math.max(Forms.ss(0.25, 0.95, k), Forms.ss(eye * 0.35, eye * 0.8, r))
					return k > 0.96 or r > eye * 0.8
				end)
				-- давление по земле: чёрная волна с тёмно-красной грудью и тонкой алой кромкой
				-- лента повёрнута к камере, и ближняя половина широкой уходит в пол. Поэтому она неширокая и чуть вынесена к камере (z)
				Light.ripple(foot, 3.5, far, 1.8 * power, NIGHT, sec, { le = 0, bright = 1, fade = 0.1, z = 1 })
				Light.ripple(foot, 3.5, far * 1.02, 0.75 * power, WINE, sec, { bright = 1.1, z = 1.15, le = 0.25 })
				Light.ripple(foot, 3.5, far * 1.04, 0.24, BLOOD, sec, { bright = 1.2, z = 1.3, le = 0.5 })
				-- кольцо у головы идёт на высоте камеры: дальше полпути до неё оно легло бы полосой во весь экран
				local high = math.min(far * 0.8, eye * 0.5)
				Light.ripple(CF(at), 2.6, high, 0.5 * power, WINE:Lerp(BLOOD, 0.4), sec * 0.6, { bright = 1.1, le = 0.3 })
				-- дуги давления над героем, одна в другой: ближняя толстая и тёмная, дальние тоньше и бледнее. Низ открыт, героя не режут
				for q = 1, LOW and 2 or 3 do
					local u = (q - 1) / 2
					local arc, r = Light.hoop("solid", { bright = 1.1, le = 0.2 + 0.2 * u, z = -0.6 }), (small and 7.5 or 12.5) * (0.42 + 0.58 * u) * (0.8 + 0.1 * i)
					Forms.act(0.46 + 0.07 * q, { arc }, function(_, k)
						local p = mind()
						if not p then
							return true
						end
						Light.putHoop(arc, facing(p) * ANG(PI / 2, 0, 0) * ANG(0, -2.58, 0), r * (0.4 + 0.6 * (1 - (1 - k) ^ 3)), (0.95 - 0.62 * u) * power * (1 - k * 0.5), WINE:Lerp(BLOOD, 0.3 * (1 - u)):Lerp(TEAR, 0.55 * u), math.max(0.4 * u, Forms.ss(0.25, 0.9, k)), 0.68)
						return nil
					end, (q - 1) * 0.03)
				end
				-- пыль и трещины там, где волна прошла по земле
				kit.puff(foot.Position, LOW and 6 or 16, { texture = kit.PUFF, color = hex("4A2026"), color2 = hex("150609"), size = 2.2, size2 = 5.5, tr = 0.5, life = 0.9, speed = small and 18 or 36, up = 2 })
				if i == 1 then
					Forms.cracks(floor, 8, small and 4 or 8, 2.4, NIGHT, BLOOD)
				end
				kit.light(at, BLOOD, 34, 3.6 * power, 0.35)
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
			Light.ripple(facing(b) * ANG(PI / 2, 0, 0), 0.6, 2.9, 0.55, i % 2 == 0 and WINE or NIGHT, 0.26, { bright = 1.1, wait = wait, le = 0.15 })
			if not LOW or i <= 5 then
				Light.ripple(facing(b) * ANG(PI / 2, 0, 0), 0.6, 3.1, 0.14, BLOOD, 0.26, { bright = 1.1, wait = wait, z = 0.3 })
			end
		end
		for i, n in info.ids or {} do
			local m = mobs and mobs[n]
			if m then
				local s = m.scale or 1
				local wait = BEATS[1] + math.min(0.45, (m.pos - at0).Magnitude / speed)
				local function here()
					return mobs[n] == m and not (m.rig and m.rig.dead)
				end
				task.delay(wait, function()
					if not here() then
						return
					end
					local head = m.pos + V3(0, (m.boss and 4.6 or 2.4) * s, 0)
					Light.ripple(facing(head) * ANG(PI / 2, 0, 0), 0.8 * s, (m.boss and 4.6 or 3) * s, 0.5 * s, WINE, 0.35, { bright = 1.1, le = 0.2 })
					if m.boss then
						clash(mind, m, mine)
					end
					hold(m, info.stun - wait, here)
					if m.boss then
						crown(m, info.stun - wait, here)
						Fx.text(m.pos + V3(0, 7 * s, 0), "STUNNED!", TEAR, 38)
					end
				end)
			end
		end
	end

	---------------------------------------------------------------------------
	local NAME = { iron = { "IRON WILL", WHITE }, seer = { "SEER'S WILL", MINT }, king = { "KING'S WILL", TEAR }, wake = { "AWAKENED", hex("CDB8FF") } }
	-- id: UserId, kind: какая воля, info: от сервера, get: корень игрока, rigOf: его Rig, mobs: мобы боя, mine: это я
	function Will.play(id, kind, info, get, rigOf, mobs, mine)
		local root = get()
		local cam = workspace.CurrentCamera
		if not root or (root.CFrame.Position - cam.CFrame.Position).Magnitude > 260 then
			return
		end
		local rig = rigOf()
		if rig and not rig:show(kind == "wake" and "king" or kind) then
			rig:castSkill()
		end
		Fx.text(root.CFrame.Position + V3(0, 5.4, 0), NAME[kind][1], kind == "iron" and Will.color(id):Lerp(WHITE, 0.35) or NAME[kind][2], 32)
		if kind == "iron" then
			iron(id, begin(id, "iron"), info, get, rigOf, mine)
		elseif kind == "seer" then
			seer(begin(id, "seer"), info, Balance.Wills.seer.n, get, rigOf, mobs, mine)
		elseif kind == "wake" then
			Fx.Awaken.play(begin(id, "wake"), info, get, rigOf, mine)
		else
			local e = begin(id, "king")
			king(id, e, info, get, rigOf, mobs, mine)
			soak(id, e, Balance.Wills.king.stun, BEATS[3] + 0.12, get, rigOf)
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
