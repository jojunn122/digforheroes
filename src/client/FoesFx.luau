-- ЭФФЕКТЫ МОБОВ ДАНЖА И БЫСТРОГО БОССА (кто чем бьёт: shared/Foes, когда: server/Dungeon, как двигается: shared/Beast).
-- Удары мелкие и частые, поэтому эффекты короткие и своего цвета у каждого моба: сразу видно, чья это зона. Красную зону рисует Fx.warn.
-- m: моб из Main.client (rig, pos, face, scale, gone: уже убит), shapes: фигуры удара с сервера, delay: сколько горит зона.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local List = require(Shared.Foes).List

return function(Fx, part, tween)
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local LOW = kit.QUALITY < 1
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local SMOOTH, NEON, GLASS = Enum.Material.SmoothPlastic, Enum.Material.Neon, Enum.Material.Glass
	local rng = Random.new()
	local UP = Vector3.yAxis
	local Foes = {}

	local function flat(v)
		return V(v.X, 0, v.Z)
	end
	local function toward(a, b)
		local d = flat(b - a)
		return d.Magnitude > 0.05 and d.Unit or V(0, 0, -1)
	end
	-- кольцо краской, а не светом: свой цвет виден и на светлом полу
	local function ring(at, r0, r1, w, color, life, wait)
		local cf = CF(at + V(0, 0.3, 0))
		Light.ripple(cf, r0, r1 * 1.02, w * 1.4, color:Lerp(BLACK, 0.6), life, { bright = 1, wait = wait, le = 0, fade = 0.35 })
		Light.ripple(cf, r0, r1, w, color, life, { bright = 1.1, wait = wait, le = 0, z = 0.3 })
		if not LOW then
			Light.ripple(cf, r0, r1 * 0.97, w * 0.2, color:Lerp(WHITE, 0.6), life * 0.8, { bright = 1.1, wait = wait, z = 0.6 })
		end
	end
	local function rocks(at, n, r, color, power)
		for i = 1, LOW and math.ceil(n * 0.45) or n do
			local a = rng:NextNumber(0, 6.28)
			local d = V(math.cos(a), 0, math.sin(a))
			Forms.fling("cobble" .. rng:NextInteger(1, 3), at + d * r * rng:NextNumber(0.3, 0.9) + V(0, 0.5, 0), d * rng:NextNumber(6, 14) + V(0, rng:NextNumber(0.6, 1) * power, 0), rng:NextNumber(0.5, 1.3), color:Lerp(BLACK, rng:NextNumber(0, 0.35)), { floor = at.Y + 0.2, life = rng:NextNumber(0.7, 1.1), g = 90 })
		end
	end
	local function dust(at, n, r, color, size)
		for i = 1, LOW and math.ceil(n * 0.5) or n do
			local a = i / n * 6.28 + rng:NextNumber(-0.3, 0.3)
			local d = V(math.cos(a), 0, math.sin(a))
			Forms.puff(at + d * r * 0.5 + V(0, 0.6, 0), d * r * 1.7, size * rng:NextNumber(0.7, 1.2), color, { life = rng:NextNumber(0.5, 0.8), up = 2, tr = 0.1 })
		end
	end
	-- след на полу арены: блоков там нет, поэтому просто лежит и тает
	local function mark(name, at, r, color, life, tr)
		return Forms.stay(name, at + V(0, 0.09, 0), ANG(0, rng:NextNumber(0, 6.28), 0), V(r * 2, 0.35, r * 2), color, life, { grow = 0.08, tr = tr })
	end

	---------------------------------------------------------------------------
	-- снаряд по дуге из a в b за fly секунд. draw(p, k, dt): нарисовать в точке
	local function lob(a, b, high, fly, wait, list, draw)
		Forms.act(fly, list, function(_, k, dt)
			local p = (typeof(a) == "function" and a() or a):Lerp(b, k) + V(0, high * 4 * k * (1 - k), 0)
			return draw(p, k, dt)
		end, wait)
	end

	local FIRE = { hex("FFC54A"), hex("FF6A1C"), hex("C22A12") }
	-- огненный хлопок с дымом: бомба и бочонок мортирщика
	local function blast(at, r, big)
		kit.light(at + V(0, 2, 0), FIRE[2], 30, 3, 0.35)
		Light.flare(at + V(0, 1.6, 0), r * 1.9, FIRE[2], 0.24)
		-- шар огня: светлая середина, рыжий край, тёмный дым следом
		for i, o in { { FIRE[2], 1.0, 0.3, 0 }, { FIRE[1], 0.72, 0.24, 0 }, { FIRE[3], 0.9, 0.42, 0.05 } } do
			local h = Forms.take(i % 2 == 1 and "cloud1" or "cloud2", o[1], i == 3 and SMOOTH or NEON, i == 3 and 0 or 0.05)
			local rot = ANG(0, rng:NextNumber(0, 6.28), 0)
			Forms.act(o[3], { h }, function(_, k)
				local s = r * 1.5 * o[2] * Forms.over(math.min(1, k * 2.6)) * (1 - Forms.ss(0.4, 1, k))
				Forms.put(h, CF(at + V(0, r * 0.32 + k * 1.5, 0)) * rot, V(s, s * 0.85, s))
			end, o[4])
		end
		for i = 1, LOW and 3 or 7 do
			local a = i / 7 * 6.28
			Forms.puff(at + V(math.cos(a), 0.3, math.sin(a)) * r * 0.45, V(math.cos(a), 0.7, math.sin(a)) * r * 1.4, r * rng:NextNumber(0.32, 0.5), hex(i % 2 == 0 and "4A4350" or "6E6470"), { life = rng:NextNumber(0.6, 0.95), up = 4, wait = 0.06 })
		end
		ring(at, 1, r * 1.05, 1.3, FIRE[2], 0.32)
		mark("crater1", at, r * 0.5, hex("2A2024"), 1.5, 0.1)
		kit.puff(at + V(0, 1, 0), 26, { color = FIRE[1], color2 = FIRE[3], size = 1.1, life = 0.6, speed = 34, up = 10 })
		rocks(at, big and 9 or 6, r, hex("6A5F66"), 30)
		Fx.addShake(big and 0.8 or 0.55, at)
	end

	-- шар или диск обычной деталью: круглый и там, где сетки выключены. Клади в список действия (Forms.act), оно и уберёт
	local function round(color, tr, disc)
		local h = { p = part(V(0.05, 0.05, 0.05), CF(0, 1e4, 0), color, tr or 0, disc and Enum.PartType.Cylinder or Enum.PartType.Ball, SMOOTH) }
		function h.give()
			h.p:Destroy()
		end
		return h
	end
	local function setBall(h, cf, d)
		h.p.Size, h.p.CFrame = V(d, d, d), cf
	end
	local function setDisc(h, at, r, thick)
		h.p.Size, h.p.CFrame = V(thick, r * 2, r * 2), CF(at) * ANG(0, 0, math.pi / 2)
	end

	local DO = {}
	-- вспышка у ствола: язык огня вперёд, дым, искры. at: конец ствола, dir: куда смотрит, k: размер
	local function muzzle(m, at, dir, k, c1, c2)
		m.rig:kick()
		Light.flare(at + dir * k, 6 * k, c1, 0.16)
		kit.light(at, c1, 16 * k, 2, 0.14)
		local h, core = Forms.take("cone1", c1, NEON, 0.05), Forms.take("cone2", c2, NEON, 0)
		local cf = CFrame.lookAt(at, at + dir, math.abs(dir.Y) > 0.95 and Vector3.xAxis or UP)
		Forms.act(0.12, { h, core }, function(_, q)
			local s = k * (0.6 + 0.6 * q)
			Forms.put(h, cf, V(1.6 * s, 1.6 * s, 3.4 * s * (1 - q * 0.5)))
			Forms.put(core, cf, V(0.8 * s, 0.8 * s, 2.4 * s * (1 - q * 0.6)))
		end)
		for i = 1, LOW and 1 or 3 do
			Forms.puff(at + dir * k * (0.4 + i * 0.5), dir * 7 * k + V(0, 2, 0), k * rng:NextNumber(0.9, 1.4), hex(i % 2 == 0 and "D7DCE6" or "9AA2B2"), { life = rng:NextNumber(0.4, 0.7), up = 3, tr = 0.12 })
		end
		kit.puff(at + dir * k, LOW and 4 or 9, { color = c2, color2 = c1, size = 0.5, life = 0.3, speed = 26 * k })
	end

	-- Powder Gunner: мортира выплёвывает бомбу навесом, фитиль сыплет искрами, круглый взрыв
	function DO.gunner(m, shapes, delay)
		local f = List.gunner
		m.rig:act(math.max(0.2, delay - f.fly))
		for _, s in shapes do
			local far = delay + (s.t or 0)
			local shell, spark, cap = round(hex("343A46")), Light.board("star", { bright = 1.6, z = 1 }), round(hex("F0B848"))
			local out = 0
			local from
			lob(function()
				if not from then
					from = m.rig:muzzle(1.3, 0.3) or m.pos + V(0, 4, 0)
					muzzle(m, from, (m.face.Unit + UP * 1.1).Unit, 1.5, FIRE[2], FIRE[1])
					Fx.sound("heavy", 1.6)
				end
				return from
			end, s.a + V(0, 0.8, 0), 8, f.fly, far - f.fly, { shell, spark, cap }, function(p, k, dt)
				if m.gone then
					return true
				end
				local q = CF(p) * ANG(k * 9, k * 5, 0)
				setBall(shell, q, 2)
				setBall(cap, q * CF(0, 0.95, 0), 0.7)
				Light.show(spark, (q * CF(0, 1.35, 0)).Position, 1.9 + 0.7 * math.sin(k * 60), FIRE[1], 0.1, k * 12)
				out += dt
				if out > (LOW and 0.09 or 0.045) then
					out = 0
					kit.puff(p + V(0, 0.8, 0), 3, { color = FIRE[1], color2 = FIRE[2], size = 0.5, life = 0.35, speed = 7 })
				end
			end)
			task.delay(delay + (s.t or 0), function()
				if not m.gone then
					blast(s.a, s.r)
					Fx.sound("heavy", 1.25)
				end
			end)
		end
	end
	-- бочонок убитого мортирщика: стоит, шипит, краснеет, взрывается
	function DO.last(m, shapes, delay)
		local s = shapes[1]
		local h, hoop1, hoop2 = round(hex("B0703E"), 0, true), round(hex("4C5462"), 0, true), round(hex("4C5462"), 0, true)
		local spark = Light.board("star", { bright = 1.7, z = 1 })
		local out = 0
		Forms.act(delay, { h, hoop1, hoop2, spark }, function(t, k, dt)
			local fast = 8 + 26 * k
			local beat = 0.5 + 0.5 * math.sin(t * fast)
			local w = 1 + 0.1 * beat * k + 0.12 * k
			local at = CF(s.a + V(0, 1.25, 0)) * ANG(0.05 * math.sin(t * 40) * k, t, 0.05 * math.cos(t * 37) * k)
			local lie = ANG(0, 0, math.pi / 2)
			h.p.Color = hex("B0703E"):Lerp(hex("FF5A2B"), beat * k)
			h.p.Size, h.p.CFrame = V(2.6, 2.1, 2.1) * w, at * lie
			hoop1.p.Size, hoop1.p.CFrame = V(0.35, 2.3 * w, 2.3 * w), at * CF(0, 0.7 * w, 0) * lie
			hoop2.p.Size, hoop2.p.CFrame = V(0.35, 2.3 * w, 2.3 * w), at * CF(0, -0.7 * w, 0) * lie
			Light.show(spark, (at * CF(0.2, 1.75 * w, 0)).Position, 1.8 + beat, FIRE[1], 0.1, t * 9)
			out += dt
			if out > 0.06 then
				out = 0
				kit.puff((at * CF(0.2, 1.7, 0)).Position, 2, { color = FIRE[1], color2 = FIRE[2], size = 0.45, life = 0.4, speed = 9, up = 6 })
			end
		end)
		Fx.sound("warn", 1.5)
		task.delay(delay, function()
			blast(s.a, s.r, true)
			Fx.sound("heavy", 0.95)
		end)
	end

	-- Volley Rifleman: пока целится, по полу бегут тонкие лучи прицела. Залп: вспышка у стволов и трассеры веером
	local SHOT = { hex("FF9A3C"), hex("FFE08A"), hex("8A4A1C") }
	function DO.rifle(m, shapes, delay)
		m.rig:act(delay)
		local fly = 0.2
		local waves = {}
		for _, s in shapes do
			local t = s.t or 0
			waves[t] = waves[t] or (s.b - s.a).Unit
			-- нить прицела: разгорается к выстрелу
			local aim = Light.line("solid", { bright = 1, le = 0.2 })
			Forms.act(delay + t, { aim }, function(_, k)
				if m.gone then
					return true
				end
				local from = m.rig:muzzle(2.9, 0.25) or s.a + V(0, 3, 0)
				Light.put(aim, from, s.b + V(0, 0.5, 0), 0.05, 0.05 + 0.1 * k, SHOT[1], 0.75 - 0.4 * k, 0.9 - 0.4 * k)
			end)
			local core, glow = Light.line("solid", { bright = 1.6, le = 0.5, z = 0.4 }), Light.line("glow", { bright = 1.2, le = 0.6 })
			local ball = round(SHOT[2])
			local from
			Forms.act(fly + 0.14, { core, glow, ball }, function(time)
				if m.gone and time < 0.05 then
					return true
				end
				from = from or m.rig:muzzle(2.9, 0.25) or s.a + V(0, 3, 0)
				local k = math.min(1, time / fly)
				local gone = Forms.ss(fly, fly + 0.14, time)
				local b = s.b + V(0, 0.9, 0)
				local tail, head = from:Lerp(b, math.max(0, k - 0.45) + 0.45 * gone), from:Lerp(b, k)
				setBall(ball, CF(head), 0.7 * (1 - gone) + 0.05)
				Light.put(core, tail, head, 0.03, 0.34, SHOT[2], 1, 0.05 + 0.95 * gone)
				Light.put(glow, tail, head, 0.3, 1.5, SHOT[1], 1, 0.35 + 0.65 * gone)
			end, delay + t)
			task.delay(delay + t + fly, function()
				if not m.gone then
					kit.puff(s.b + V(0, 0.9, 0), LOW and 3 or 7, { color = SHOT[2], color2 = SHOT[1], size = 0.6, life = 0.3, speed = 18 })
					Forms.puff(s.b + V(0, 0.6, 0), V(0, 2, 0), 1.4, hex("8C8A96"), { life = 0.45 })
				end
			end)
		end
		for t, dir in waves do
			task.delay(delay + t, function()
				if not m.gone then
					muzzle(m, m.rig:muzzle(3, 0.25) or m.pos + V(0, 4, 0), dir, 1.1, SHOT[1], SHOT[2])
					Fx.addShake(0.25, m.pos)
					Fx.sound("heavy", 1.8)
				end
			end)
		end
	end

	-- Saber Lieutenant: блик бежит по клинку, потом летит насквозь. Две стальные дуги по бокам, искры, на конце косой разрез
	local STEEL = { hex("F2F7FF"), hex("7FB4FF"), hex("1C3A86") }
	function DO.saber(m, shapes, delay)
		m.rig:act(delay)
		local go = List.saber.go
		local a, b = shapes[1].a, shapes[#shapes].b
		local dir = toward(a, b)
		m.lock = { face = dir, till = os.clock() + delay + go + 0.5 }
		-- пыль из-под ног, пока отводит саблю
		task.delay(delay * 0.55, function()
			if not m.gone then
				Forms.puff(m.pos + V(0, 0.5, 0) - dir * 1.5, -dir * 8, 1.6, hex("A9C4D8"), { life = 0.5 })
				Light.flare(function()
					return m.rig:muzzle(2.6, 0.4)
				end, 5.5, STEEL[2], delay * 0.42)
			end
		end)
		task.delay(delay, function()
			if m.gone then
				return
			end
			m.fly = { a = m.pos, b = b, t = 0, time = go }
			Fx.sound("slash", 0.9)
			local side = dir:Cross(UP)
			local len = (b - a).Magnitude
			for _, k in { -1, 1 } do
				local edge, core = Light.line("glow", { bright = 1.1, le = 0.6, n = 10 }), Light.line("solid", { bright = 1.5, le = 0.5, z = 0.5, n = 10 })
				Forms.act(0.42, { edge, core }, function(t, q)
					local head = math.min(1, t / go)
					local p, r = a:Lerp(b, math.max(0, head - 0.75 + 0) * (1 - 0) + 0.6 * q * q) + V(0, 2.4, 0), a:Lerp(b, head) + V(0, 2.4, 0)
					local c = (p + r) / 2 + side * k * 2.6 * (1 - q)
					Light.put(edge, p, r, 0.6, 2.4 * (1 - q), STEEL[2], 0.35 + 0.65 * q, 0.3 + 0.7 * q, c, c)
					Light.put(core, p, r, 0.03, 0.4 * (1 - q), STEEL[1], 0.1 + 0.9 * q * q, nil, c, c)
				end)
			end
			-- искры из-под ног и силуэты следом
			local n = LOW and 3 or 7
			for i = 0, n do
				task.delay(i / n * go, function()
					local p = a + dir * len * i / n
					kit.puff(p + V(0, 0.5, 0), LOW and 2 or 5, { color = STEEL[1], color2 = SHOT[1], size = 0.45, life = 0.35, speed = 20, up = 6 })
					if i % 2 == 0 and not m.gone then
						Foes.ghost(m.rig, STEEL[2], 0.22)
					end
				end)
			end
			task.delay(go, function()
				local at = CFrame.lookAt(b, b + dir) + V(0, 2.6, 0) - dir * 2
				Forms.blow("crescent", { life = 0.28, core = STEEL[1], color = STEEL[2], edge = STEEL[3], at = function(k)
					local r = 5.4 * (0.75 + 0.45 * Forms.over(math.min(1, k * 2)))
					return at * ANG(0, 0, 0.75) * ANG(0, 0.8 - 1.6 * math.min(1, k * 2.2), 0), V(r, 0.8, r)
				end })
				ring(b, 1, 5.5, 1.1, STEEL[2], 0.34)
				Fx.addShake(0.4, b)
			end)
		end)
	end

	-- Bulwark Guard: якорь в пол. Кратер и камни кругом, потом волна камня бежит наружу
	local TIDE = { hex("DCE9FF"), hex("4F8BF0"), hex("5F6470") }
	function DO.bulwark(m, shapes, delay)
		m.rig:act(delay)
		local s, w = shapes[1], shapes[2]
		task.delay(delay, function()
			if m.gone then
				return
			end
			local at = s.a
			Light.flare(at + V(0, 1.5, 0) + m.face.Unit * 3, 9, TIDE[2], 0.24)
			ring(at, 1.5, s.r, 1.9, TIDE[2], 0.36)
			mark("crater1", at, s.r * 0.55, hex("3A3A48"), 1.8)
			Forms.cracks(at, 7, s.r * 0.95, 2.2, hex("23222C"), TIDE[2])
			rocks(at, 14, s.r, TIDE[3], 34)
			dust(at, 9, s.r, hex("8C8A96"), 2.6)
			Fx.addShake(0.95, at)
			Fx.sound("heavy", 0.8)
			-- волна: зубья камня встают по кругу один за другим и уходят
			local n = LOW and 12 or 22
			local teeth = {}
			for i = 1, n do
				teeth[i] = Forms.take("stone" .. (i % 6 + 1), i % 3 == 0 and TIDE[2]:Lerp(TIDE[3], 0.5) or TIDE[3]:Lerp(BLACK, 0.12 * (i % 3)), SMOOTH)
			end
			local from, till = w.t, 0.75
			Forms.act(till, teeth, function(t, k)
				local r = s.r + (w.r - s.r) * (0.15 + 0.75 * Forms.ss(0, 0.5, t))
				local up = math.sin(math.min(1, t / 0.5) * math.pi) ^ 0.8
				for i, h in teeth do
					local a = i / n * 6.283 + (i % 2) * 0.05
					local size = (i % 2 == 0 and 2.6 or 2) * math.max(0.02, up)
					Forms.put(h, CF(at + V(math.cos(a) * r, size * 0.35 - 0.6, math.sin(a) * r)) * ANG(0, -a, 0.5), V(size, size * 1.5, size * 1.1))
				end
			end, math.max(0, from - 0.12))
			task.delay(from, function()
				ring(at, s.r, w.r, 1.6, TIDE[2], 0.34)
				dust(at, 12, w.r, hex("8C8A96"), 2)
				Fx.addShake(0.5, at)
			end)
		end)
	end

	-- Fleet Surgeon: шприц-ружьё стреляет колбой с зельем, стекло вдребезги, на полу лужа с пузырями
	local BREW = { hex("C77BFF"), hex("5A2A8C"), hex("1C1030") }
	function DO.surgeon(m, shapes, delay)
		local fly = 0.42
		m.rig:act(math.max(0.2, delay - fly))
		for _, s in shapes do
			local ball, rim = round(BREW[1]), round(hex("E4D2B0"))
			local out = 0
			local from
			lob(function()
				if not from then
					from = m.rig:muzzle(2.4, 0.28) or m.pos + V(0, 3.4 * m.scale, 0)
					muzzle(m, from, (m.face.Unit + UP * 1.1).Unit, 1, BREW[1], hex("F0D8FF"))
				end
				return from
			end, s.a, 9, fly, delay - fly, { ball, rim }, function(p, k, dt)
				if m.gone then
					return true
				end
				-- колба кувыркается: круглое зелье и пробка
				local q = CF(p) * ANG(k * 11, k * 4, 0)
				setBall(ball, q, 1.9)
				setBall(rim, q * CF(0, 1.15, 0), 0.75)
				out += dt
				if out > 0.06 then
					out = 0
					Forms.fling("drip", p, V(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)), 0.6, BREW[2], { floor = s.a.Y, life = 0.5 })
				end
			end)
			task.delay(delay, function()
				if m.gone then
					return
				end
				Forms.blow("crown", { life = 0.5, core = BREW[1], color = BREW[2], edge = BREW[3], at = function(k)
					local q = s.r * 1.05 * Forms.over(math.min(1, k * 2.4))
					return CF(s.a + V(0, 0.1, 0)), V(q, 3.6 * (1 - k * 0.6), q)
				end })
				ring(s.a, 1, s.r, 1.2, BREW[1], 0.34)
				for _ = 1, LOW and 3 or 7 do
					local d = rng:NextUnitVector()
					Forms.fling("shard" .. rng:NextInteger(1, 3), s.a + V(0, 0.8, 0), V(d.X * 14, rng:NextNumber(8, 18), d.Z * 14), rng:NextNumber(0.3, 0.7), hex("E9DCFF"), { mat = GLASS, tr = 0.2, floor = s.a.Y + 0.1, life = 0.7 })
				end
				Fx.sound("heavy", 1.5)
				-- сама лужа: тёмная середина, край дышит, пузыри лопаются
				local life = List.surgeon.life
				local pool, edge, shine = round(BREW[3], 0, true), round(BREW[2], 0, true), Light.hoop("solid", { le = 0.3, bright = 1.1 })
				local bubble = 0
				Forms.act(life, { pool, edge, shine }, function(t, k, dt)
					local g = Forms.over(math.min(1, t / 0.25)) * (1 - Forms.ss(0.88, 1, k))
					local r = s.r * g
					setDisc(edge, s.a + V(0, 0.08, 0), math.max(0.05, r * 1.02), 0.16)
					setDisc(pool, s.a + V(0, 0.12, 0), math.max(0.05, r * (0.9 + 0.03 * math.sin(t * 3))), 0.18)
					Light.putHoop(shine, CF(s.a + V(0, 0.32, 0)), r * 0.98, 0.22, BREW[1], 0.25 + 0.2 * math.sin(t * 4))
					bubble -= dt
					if bubble <= 0 and k < 0.85 then
						bubble = LOW and 0.4 or 0.16
						local a, q = rng:NextNumber(0, 6.28), s.r * math.sqrt(rng:NextNumber()) * 0.8
						local h = round(BREW[rng:NextInteger(1, 2)], 0.15)
						local at, size = s.a + V(math.cos(a) * q, 0.2, math.sin(a) * q), rng:NextNumber(0.5, 1.1)
						Forms.act(0.45, { h }, function(_, u)
							local z = size * math.sin(math.min(1, u * 1.15) * math.pi * 0.5) * (u > 0.88 and 0.01 or 1)
							setBall(h, CF(at + V(0, z * 0.25, 0)), math.max(0.05, z))
						end)
					end
				end)
			end)
		end
	end

	---------------------------------------------------------------------------
	-- ПУСТЫЕ В МАСКАХ (мир 2). Общее у всех: чёрное в середине и свой цвет по краю
	local PIT = hex("0C0812")
	-- труба от a до b: чёрная жила и светящаяся оболочка обычными деталями, круглая и без сеток
	local function rod(color, mat, tr)
		local h = { p = part(V(0.05, 0.05, 0.05), CF(0, 1e4, 0), color, tr or 0, Enum.PartType.Cylinder, mat) }
		function h.give()
			h.p:Destroy()
		end
		return h
	end
	local function setRod(h, a, b, r)
		local d = b - a
		if d.Magnitude < 0.05 or r < 0.03 then
			h.p.CFrame = CF(0, 1e4, 0)
			return
		end
		h.p.Size = V(d.Magnitude, r * 2, r * 2)
		h.p.CFrame = CFrame.lookAt((a + b) / 2, b, math.abs(d.Unit.Y) > 0.95 and Vector3.xAxis or UP) * ANG(0, math.pi / 2, 0)
	end
	-- лужа тьмы: чёрная середина, край дышит, из неё тянутся вверх струйки
	local function pit(at, r, life, color, wisps)
		local pool, edge, shine = round(PIT, 0, true), round(color:Lerp(PIT, 0.55), 0, true), Light.hoop("solid", { le = 0.3, bright = 1.2 })
		local out = 0
		Forms.act(life, { pool, edge, shine }, function(t, k, dt)
			local g = Forms.over(math.min(1, t / 0.25)) * (1 - Forms.ss(0.86, 1, k))
			setDisc(edge, at + V(0, 0.08, 0), math.max(0.05, r * g * 1.02), 0.16)
			setDisc(pool, at + V(0, 0.12, 0), math.max(0.05, r * g * (0.88 + 0.03 * math.sin(t * 3.4))), 0.18)
			Light.putHoop(shine, CF(at + V(0, 0.32, 0)), r * g * 0.98, 0.24, color, 0.2 + 0.2 * math.sin(t * 4.3))
			out -= dt
			if wisps and out <= 0 and k < 0.84 then
				out = LOW and 0.45 or 0.18
				local a, q = rng:NextNumber(0, 6.28), r * math.sqrt(rng:NextNumber()) * 0.8
				local h = Forms.take("lick" .. rng:NextInteger(1, 3), rng:NextNumber() < 0.6 and PIT or color, SMOOTH, 0)
				local p, turn, tall = at + V(math.cos(a) * q, 0.1, math.sin(a) * q), rng:NextNumber(0, 6.28), rng:NextNumber(1.4, 2.8)
				Forms.act(0.7, { h }, function(_, u)
					local z = tall * math.sin(u * math.pi) ^ 0.7
					Forms.put(h, CF(p) * ANG(0, turn + u, 0), V(0.9, math.max(0.05, z), 0.9))
				end)
			end
		end)
	end

	-- Grin Howler: всё втягивается в оскал, шар растёт, потом чёрно-фиолетовый луч насквозь через ползала. Вокруг луча бегут кольца, по полу борозда
	local HOWL = { hex("F6E2FF"), hex("B04CFF"), hex("4A1590") }
	function DO.grinner(m, shapes, delay)
		m.rig:act(delay)
		m.lock = { face = toward(shapes[1].a, shapes[1].b), till = os.clock() + delay + 0.7 }
		local function mouth()
			return m.rig:muzzle(1.1, 0) or m.pos + V(0, 4 * m.scale, 0)
		end
		-- вдох: пыль и осколки света летят в рот, на губах растёт шар
		local core, glow, halo = round(PIT), Light.board("glow", { bright = 1.6, z = 0.6 }), Light.board("star", { bright = 1.5, z = 1 })
		local out = 0
		Fx.sound("warn", 0.7)
		Forms.act(delay, { core, glow, halo }, function(t, k, dt)
			if m.gone then
				return true
			end
			local p = mouth()
			local s = (0.3 + 1.5 * k * k) * (1 + 0.08 * math.sin(t * 50)) * m.scale / 1.35
			setBall(core, CF(p), s)
			Light.show(glow, p, s * 4.4, HOWL[2], 0.25)
			Light.show(halo, p, s * 3.2 * k, HOWL[1], 0.2, t * 5)
			out -= dt
			if out <= 0 and k < 0.9 then
				out = LOW and 0.12 or 0.045
				local d = rng:NextUnitVector()
				local from = p + V(d.X, math.abs(d.Y) * 0.6 - 0.2, d.Z) * rng:NextNumber(5, 9)
				local h = Light.line("solid", { bright = 1.5, le = 0.6 })
				Forms.act(0.24, { h }, function(_, q)
					local e = mouth()
					Light.put(h, from:Lerp(e, q * q), from:Lerp(e, math.min(1, q * q + 0.3)), 0.02, 0.22, rng:NextNumber() < 0.5 and HOWL[1] or HOWL[2], 0.6, 0.1)
				end)
			end
		end)
		for i, s in shapes do
			local t0 = delay + (s.t or 0)
			task.delay(t0, function()
				if m.gone then
					return
				end
				local a = mouth()
				local dir = toward(s.a, s.b)
				local b = s.b + V(0, 2.2, 0)
				local life, run = 0.55, 0.1
				local dark, shell, far = rod(PIT, SMOOTH), rod(HOWL[2], NEON, 0.25), rod(HOWL[3], NEON, 0.62)
				local wash = Light.line("glow", { bright = 1.6, le = 0.7 })
				Forms.act(life, { dark, shell, far, wash }, function(t, k)
					local head = a:Lerp(b, math.min(1, t / run))
					local w = s.r * (0.62 + 0.07 * math.sin(t * 70)) * (1 - Forms.ss(0.55, 1, k))
					setRod(dark, a, head, w * 0.5)
					setRod(shell, a, head, w * 0.74)
					setRod(far, a, head, w)
					Light.put(wash, a, head, w * 2, w * 4.4, HOWL[2], 0.25 + 0.75 * k, 0.35 + 0.65 * k)
				end)
				-- кольца срываются с луча, молнии вьются вокруг
				local len = (b - a).Magnitude
				local flatway = CFrame.lookAt(a, b) * ANG(math.pi / 2, 0, 0)
				for q = 1, LOW and 3 or 7 do
					local at = a:Lerp(b, q / (LOW and 4 or 8))
					Light.ripple(flatway.Rotation + at, s.r * 0.6, s.r * 1.7, 0.5, q % 2 == 0 and HOWL[1] or HOWL[2], 0.34, { wait = 0.02 + run * q / 8, bright = 1.3 })
				end
				for q = 1, LOW and 1 or 3 do
					Forms.bolt(a, b, { w = s.r * 1.1, core = HOWL[1], color = HOWL[2], life = 0.2, wait = 0.08 * q })
				end
				-- борозда на полу
				local floor = s.a.Y
				for q = 1, LOW and 5 or 11 do
					local p = V(s.a.X, floor, s.a.Z):Lerp(V(s.b.X, floor, s.b.Z), q / (LOW and 5 or 11))
					task.delay(run * q / 11, function()
						mark("hole1", p, s.r * rng:NextNumber(0.6, 0.85), PIT, 1.3, 0)
						if q % 2 == 0 then
							rocks(p, 2, s.r, hex("5F5A6C"), 24)
							kit.puff(p + V(0, 0.6, 0), 5, { color = HOWL[1], color2 = HOWL[2], size = 0.7, life = 0.45, speed = 14, up = 10 })
						end
					end)
				end
				Light.flare(a, 9, HOWL[2], 0.22)
				kit.light(a, HOWL[2], 30, 3, 0.4)
				task.delay(run, function()
					Light.flare(b, 11, HOWL[2], 0.26)
					ring(V(s.b.X, floor, s.b.Z), 1, s.r * 2, 1.2, HOWL[2], 0.34)
					rocks(V(s.b.X, floor, s.b.Z), 5, s.r, hex("5F5A6C"), 30)
				end)
				Fx.addShake(i == 1 and 0.7 or 0.4, a + dir * math.min(len, 14))
				Fx.sound("roar", i == 1 and 1.5 or 1.8)
			end)
		end
	end

	-- Jackal Stalker: глаза вспыхнули, и сам исчез из виду: три красных росчерка зигзагом, на каждом повороте тройной след когтей
	local FANG = { hex("FFE3E3"), hex("FF3355"), hex("6A0A22") }
	function DO.jackal(m, shapes, delay)
		m.rig:act(delay)
		local f = List.jackal
		local first, last = shapes[1], shapes[#shapes]
		m.lock = { face = toward(first.a, last.b), till = os.clock() + delay }
		task.delay(delay * 0.5, function()
			if not m.gone then
				Light.flare(function()
					local h = m.rig.frames.head
					return h and (h * CF(0, 0.1 * m.scale, -0.8 * m.scale)).Position
				end, 6, FANG[2], delay * 0.45)
				dust(m.pos, 5, 2.4, hex("8C8A96"), 1.5)
			end
		end)
		for i, s in shapes do
			task.delay(delay + (s.t or 0), function()
				if m.gone then
					return
				end
				local a, b = s.a, s.b
				local dir = toward(a, b)
				m.fly = { a = m.pos, b = b, t = 0, time = f.go }
				m.lock = { face = dir, till = os.clock() + f.step + (i == #shapes and 0.6 or 0) }
				Fx.sound("slash", 0.9 + 0.12 * i)
				-- три борозды в воздухе рядом, как от когтей
				local side = dir:Cross(UP)
				for q = -1, 1 do
					local edge, core = Light.line("glow", { bright = 1.3, le = 0.6, n = 8 }), Light.line("solid", { bright = 1.6, le = 0.5, z = 0.5, n = 8 })
					local off = side * q * 0.8 + V(0, 2.4 + q * 0.75 * (i % 2 == 0 and -1 or 1), 0)
					Forms.act(0.4, { edge, core }, function(t, k)
						local head = a:Lerp(b, math.min(1, t / f.go)) + off
						local tail = a:Lerp(b, 0.85 * k * k) + off
						local bow = (head + tail) / 2 + UP * 0.9 * q * (1 - k)
						Light.put(edge, tail, head, 0.2, 1.7 * (1 - k), FANG[2], 0.5, 0.2 + 0.8 * k, bow, bow)
						Light.put(core, tail, head, 0.02, 0.34 * (1 - k), q == 0 and FANG[1] or FANG[2], 0.2 + 0.8 * k * k, nil, bow, bow)
					end)
				end
				for q = 0, LOW and 1 or 3 do
					task.delay(q / 3 * f.go, function()
						if not m.gone then
							Foes.ghost(m.rig, q % 2 == 0 and FANG[3] or FANG[2], 0.26)
							kit.puff(m.pos + V(0, 0.5, 0), LOW and 2 or 5, { color = FANG[1], color2 = FANG[2], size = 0.45, life = 0.35, speed = 18, up = 6 })
						end
					end)
				end
				-- на середине пути рвёт: косой полумесяц, направо и налево по очереди
				task.delay(f.go * 0.5, function()
					local mid = CFrame.lookAt(a:Lerp(b, 0.6), b) + V(0, 2.6, 0)
					Forms.blow("crescent", { life = 0.26, core = FANG[1], color = FANG[2], edge = PIT, at = function(k)
						local r = 4.6 * (0.7 + 0.5 * Forms.over(math.min(1, k * 2)))
						return mid * ANG(0, 0, i % 2 == 0 and 0.7 or -0.7) * ANG(0, (i % 2 == 0 and 1 or -1) * (0.8 - 1.6 * math.min(1, k * 2.4)), 0), V(r, 0.9, r)
					end })
				end)
				task.delay(f.go, function()
					ring(b, 0.8, 3.6, 0.8, FANG[2], 0.24)
					dust(b, 4, 2.4, hex("8C8A96"), 1.4)
					Fx.addShake(0.3, b)
				end)
			end)
		end
	end

	-- Hollow Maw: присел, прыгнул, на полу под ним растёт тень. Рухнул: пол проваливается зелёной жижей, осколки костей по кругу, потом волна клыков из пола
	local BILE = { hex("ECFFB0"), hex("8EE83C"), hex("2F5A18") }
	function DO.maw(m, shapes, delay)
		m.rig:act(delay)
		local s, w = shapes[1], shapes[2]
		local at, go = s.a, List.maw.go
		m.lock = { face = toward(m.pos, at), till = os.clock() + delay + 0.6 }
		-- тень на месте падения и слюна из пасти, пока готовится
		local shade, hoop = round(PIT, 0.35, true), Light.hoop("solid", { le = 0.3, bright = 1.2 })
		Forms.act(delay, { shade, hoop }, function(t, k)
			if m.gone then
				return true
			end
			local u = Forms.ss(1 - go / delay, 1, k)
			setDisc(shade, at + V(0, 0.1, 0), math.max(0.05, s.r * (0.25 + 0.5 * u) * math.min(1, k * 3)), 0.14)
			Light.putHoop(hoop, CF(at + V(0, 0.34, 0)) * ANG(0, t * 2, 0), s.r * (1.02 - 0.5 * u), 0.3, BILE[2], 0.2, 0.8)
		end)
		for i = 1, LOW and 3 or 8 do
			task.delay((delay - go) * i / 9, function()
				local p = not m.gone and m.rig:muzzle(0.2, 0)
				if p then
					Forms.fling("drip", p, V(rng:NextNumber(-4, 4), rng:NextNumber(2, 7), rng:NextNumber(-4, 4)) + m.face.Unit * 4, rng:NextNumber(0.5, 0.9), BILE[2], { floor = at.Y, life = 0.8 })
				end
			end)
		end
		task.delay(math.max(0, delay - go), function()
			if m.gone then
				return
			end
			m.fly = { a = m.pos, b = at, t = 0, time = go }
			Fx.sound("heavy", 1.4)
			ring(m.pos, 1, 6, 1.3, hex("B9B4C4"), 0.32)
			dust(m.pos, 8, 4.5, hex("8C8A96"), 2.4)
			rocks(m.pos, 6, 3, hex("5F5A6C"), 26)
		end)
		task.delay(delay, function()
			if m.gone then
				return
			end
			Fx.sound("heavy", 0.7)
			Fx.addShake(1.1, at)
			Light.flare(at + V(0, 1.6, 0), 12, BILE[2], 0.24)
			kit.light(at + V(0, 3, 0), BILE[2], 30, 3, 0.4)
			mark("crater1", at, s.r * 0.72, hex("34323E"), 2)
			mark("hole1", at, s.r * 0.6, PIT, 1.6, 0)
			Forms.cracks(at, 8, s.r * 1.05, 2, PIT, BILE[2])
			ring(at, 1.5, s.r, 2.2, BILE[2], 0.36)
			Forms.blow("splash", { life = 0.5, core = BILE[1], color = BILE[2], edge = BILE[3], at = function(k)
				local q = s.r * (0.4 + 0.65 * Forms.over(math.min(1, k * 2.2)))
				return CF(at + V(0, 0.1, 0)), V(q, 5 * (1 - 0.6 * k), q)
			end })
			rocks(at, 12, s.r, hex("5F5A6C"), 38)
			dust(at, 9, s.r, hex("8C8A96"), 2.8)
			for _ = 1, LOW and 5 or 14 do
				local d = rng:NextUnitVector()
				Forms.fling("drip", at + V(0, 1.4, 0), V(d.X * 20, rng:NextNumber(12, 28), d.Z * 20), rng:NextNumber(0.5, 1.1), rng:NextNumber() < 0.5 and BILE[2] or BILE[3], { floor = at.Y + 0.1, life = 0.9 })
			end
			-- волна клыков: белые зубья встают по кругу и захлопываются к середине, как пасть
			local n = LOW and 12 or 24
			local teeth = {}
			for i = 1, n do
				teeth[i] = Forms.take("lick" .. (i % 3 + 1), i % 4 == 0 and hex("D8CDB6") or hex("F6F0E2"), SMOOTH)
			end
			Forms.act(0.85, teeth, function(t)
				local r = s.r + (w.r - s.r) * (0.2 + 0.62 * Forms.ss(0, 0.45, t))
				local up = Forms.over(math.min(1, math.max(0, t) / 0.2)) * (1 - Forms.ss(0.5, 0.85, t))
				for i, h in teeth do
					local a = i / n * 6.283
					local size = (i % 2 == 0 and 4.2 or 3) * math.max(0.02, up)
					Forms.put(h, CF(at + V(math.cos(a) * r, -0.4, math.sin(a) * r)) * ANG(0, -a, 0) * ANG(0, 0, 0.45 * Forms.ss(0.1, 0.5, t)), V(1.5, size * 0.9, 1.5))
				end
			end, math.max(0, w.t - 0.14))
			task.delay(w.t, function()
				ring(at, s.r, w.r, 1.8, BILE[2], 0.36)
				dust(at, 12, w.r, hex("8C8A96"), 2)
				Fx.addShake(0.5, at)
				Fx.sound("heavy", 1)
			end)
		end)
	end

	-- Long Reach: вогнал руки в пол. От него к кругу под полом бежит бугор, потом вырывается огромная ладонь с когтями и сжимается
	local GRAVE = { hex("D6FFFA"), hex("38D8CC"), hex("2C4650") }
	local SKIN = hex("5F9098")
	local NAIL = hex("1A2228")
	function DO.longarm(m, shapes, delay, o)
		local s = shapes[1]
		local at = s.a
		local first = (o.n or 1) == 1
		if first then
			m.rig:act(delay)
			m.lock = { face = toward(m.pos, at), till = os.clock() + delay + 1.6 }
			task.delay(delay * 0.72, function()
				if not m.gone then
					local p = m.pos + m.face.Unit * 2 * m.scale
					ring(p, 0.6, 5, 1.2, GRAVE[2], 0.3)
					rocks(p, 7, 3, hex("5F5A6C"), 26)
					mark("hole1", p, 2.6 * m.scale / 1.7, PIT, 2.4, 0)
					Fx.addShake(0.45, p)
					Fx.sound("heavy", 1.1)
				end
			end)
		end
		-- бугор бежит под полом
		local born = first and delay * 0.72 or delay * 0.3
		local from = V(m.pos.X, at.Y, m.pos.Z)
		local n = LOW and 4 or 9
		for i = 1, n do
			task.delay(born + (delay - born) * 0.85 * i / n, function()
				if m.gone then
					return
				end
				local p = from:Lerp(at, i / n)
				local h = Forms.take("stone" .. (i % 6 + 1), hex(i % 2 == 0 and "565164" or "6A6578"), SMOOTH)
				local turn = rng:NextNumber(0, 6.28)
				Forms.act(0.4, { h }, function(_, k)
					local z = 1.7 * math.sin(k * math.pi)
					Forms.put(h, CF(p + V(0, z * 0.3 - 0.5, 0)) * ANG(0.3, turn, 0), V(2, math.max(0.05, z), 2))
				end)
				kit.puff(p + V(0, 0.4, 0), LOW and 2 or 4, { color = GRAVE[1], color2 = GRAVE[2], size = 0.5, life = 0.35, speed = 8, up = 10 })
			end)
		end
		pit(at, s.r * 0.8, delay + 0.75, GRAVE[2], false)
		task.delay(delay, function()
			if m.gone then
				return
			end
			Fx.sound("slash", 0.6)
			Fx.sound("heavy", 1.3)
			Fx.addShake(0.6, at)
			ring(at, 1, s.r, 1.5, GRAVE[2], 0.32)
			rocks(at, 8, s.r * 0.7, hex("5F5A6C"), 34)
			dust(at, 6, s.r, hex("8C8A96"), 2)
			Light.flare(at + V(0, 3, 0), 9, GRAVE[2], 0.2)
			-- ладонь: предплечье, кисть, пять пальцев из двух фаланг с чёрными когтями. Вылетела раскрытой, сжалась и ушла в пол
			local arm, palm = rod(SKIN:Lerp(BLACK, 0.14), SMOOTH), round(SKIN)
			local list = { arm, palm }
			local fingers = {}
			for i = 1, 5 do
				local f = { a = (i - 1) / 5 * 6.283, low = rod(SKIN, SMOOTH), top = rod(SKIN:Lerp(BLACK, 0.12), SMOOTH), nail = Forms.take("crystal1", NAIL, SMOOTH), k1 = round(SKIN:Lerp(WHITE, 0.14)) }
				fingers[i] = f
				for _, h in { f.low, f.top, f.nail, f.k1 } do
					table.insert(list, h)
				end
			end
			local R, tilt = s.r, rng:NextNumber(0, 6.28)
			local base = CF(at) * ANG(0, tilt, 0) * ANG(0.12, 0, 0)
			Forms.act(0.8, list, function(t)
				local up = Forms.over(math.min(1, t / 0.13)) * (1 - Forms.ss(0.55, 0.8, t))
				local grip = Forms.ss(0.12, 0.3, t)
				local top = R * (-0.5 + 1.25 * up)
				local shake = CF(0.08 * math.sin(t * 60) * grip, 0, 0)
				local c = base * shake * CF(0, top, 0)
				setRod(arm, (base * CF(0, -R * 0.6, 0)).Position, c.Position, R * 0.24)
				palm.p.Size, palm.p.CFrame = V(R * 0.72, R * 0.72, R * 0.72), c
				for _, f in fingers do
					-- пальцы раскрыты в стороны, потом складываются вверх к середине
					local side = c * ANG(0, f.a, 0)
					local p0 = (side * CF(0, R * 0.1, -R * 0.28)).Position
					local p1 = (side * CF(0, R * (0.28 + 0.34 * grip), -R * (0.95 - 0.12 * grip))).Position
					local p2 = (side * CF(0, R * (0.75 + 0.22 * grip), -R * (1.25 - 0.98 * grip))).Position
					setRod(f.low, p0, p1, R * 0.12)
					setRod(f.top, p1, p2, R * 0.095)
					setBall(f.k1, CF(p1), R * 0.27)
					local d = p2 - p1
					Forms.put(f.nail, CFrame.lookAt(p2, p2 + d, math.abs(d.Unit.Y) > 0.95 and Vector3.xAxis or UP) * ANG(-math.pi / 2, 0, 0), V(R * 0.22, R * 0.5, R * 0.22))
				end
			end)
			task.delay(0.28, function()
				ring(at + V(0, R * 0.9, 0), R * 0.9, 0.4, 0.7, GRAVE[1], 0.22)
			end)
		end)
	end

	-- Hollow Weeper: над нимбом зажигаются слёзы, поднимаются и падают на круги. Чёрный всплеск, на месте лужа тьмы
	local GRIEF = { hex("F1E4FF"), hex("A478FF"), hex("3A2470") }
	function DO.weeper(m, shapes, delay)
		m.rig:act(delay)
		Fx.sound("warn", 1.25)
		local fly = 0.5
		for i, s in shapes do
			local far = delay + (s.t or 0)
			local drop, tail, glow = Forms.take("drip", GRIEF[2], NEON, 0), Light.line("glow", { bright = 1.5, le = 0.6 }), Light.board("glow", { bright = 1.4, z = 0.5 })
			local dark = round(PIT)
			local a = i / #shapes * 6.283
			local from
			-- висит и растёт над головой
			local function hang(t)
				return m.pos + V(math.cos(a + t * 2.4) * 2.6, 6.2 + 0.4 * math.sin(t * 5 + i), math.sin(a + t * 2.4) * 2.6) * m.scale
			end
			Forms.act(far, { drop, tail, glow, dark }, function(t)
				if m.gone then
					return true
				end
				local k = (t - far + fly) / fly
				local p, back
				if k < 0 then
					p = hang(t)
					back = p + V(0, 1.6, 0)
				else
					from = from or hang(far - fly)
					local function arc(u)
						return from:Lerp(s.a + V(0, 0.6, 0), u * u) + V(0, 10 * u * (1 - u), 0)
					end
					p, back = arc(k), arc(math.max(0, k - 0.22))
				end
				local z = 1.7 * math.min(1, t / 0.3)
				local d = p - back
				local cf = d.Magnitude > 0.1 and CFrame.lookAt(p, p + d, math.abs(d.Unit.Y) > 0.95 and Vector3.xAxis or UP) * ANG(math.pi / 2, 0, 0) or CF(p)
				Forms.put(drop, cf, V(z, z * 1.6, z))
				setBall(dark, CF(p), z * 0.62)
				Light.show(glow, p, z * 3, GRIEF[2], 0.35)
				Light.put(tail, back, p, 0.05, z * 0.9, GRIEF[2], 1, 0.25)
			end)
			task.delay(far, function()
				if m.gone then
					return
				end
				Fx.sound("heavy", 1.6)
				Fx.addShake(0.3, s.a)
				ring(s.a, 0.8, s.r, 1.2, GRIEF[2], 0.32)
				Light.flare(s.a + V(0, 1.4, 0), 7, GRIEF[2], 0.2)
				Forms.blow("crown", { life = 0.55, core = GRIEF[2], color = GRIEF[3], edge = PIT, at = function(k)
					local q = s.r * 1.02 * Forms.over(math.min(1, k * 2.4))
					return CF(s.a + V(0, 0.1, 0)) * ANG(0, a, 0), V(q, 5 * (1 - k * 0.55), q)
				end })
				for _ = 1, LOW and 2 or 6 do
					local d = rng:NextUnitVector()
					Forms.fling("drip", s.a + V(0, 0.8, 0), V(d.X * 12, rng:NextNumber(10, 20), d.Z * 12), rng:NextNumber(0.4, 0.8), rng:NextNumber() < 0.5 and GRIEF[2] or PIT, { floor = s.a.Y + 0.1, life = 0.7 })
				end
				pit(s.a, s.r, List.weeper.life, GRIEF[2], true)
			end)
		end
	end

	---------------------------------------------------------------------------
	-- БОСС
	-- рывок к игроку: силуэты, полосы ветра, пыль на старте и на конце
	function DO.dash(m, shapes, delay, o)
		local c1, c2 = o.colors[1], o.colors[2]
		local a, b = shapes[1].a, shapes[1].b
		local dir = toward(a, b)
		m.lock = { face = dir, till = os.clock() + delay + 0.3 }
		ring(m.pos, 5 * m.scale, 1, 1.2, c1, delay)
		kit.gather(m.pos + V(0, 3 * m.scale, 0), 7, delay, c2, c1)
		task.delay(delay, function()
			if m.gone then
				return
			end
			m.fly = { a = m.pos, b = b, t = 0, time = 0.24 }
			Fx.sound("slash", 0.7)
			dust(a, 7, 4, hex("8C8A96"), 2.4)
			local side = dir:Cross(UP)
			for i = 1, LOW and 3 or 6 do
				local h = Light.line("solid", { bright = 1.4, le = 0.4 })
				local off = side * rng:NextNumber(-2.2, 2.2) + V(0, rng:NextNumber(1, 6) * m.scale * 0.6, 0)
				Forms.act(0.34, { h }, function(t, k)
					local head = math.min(1, t / 0.22)
					Light.put(h, a:Lerp(b, k * k) + off, a:Lerp(b, head) + off, 0.03, 0.42 * (1 - k), i % 2 == 0 and c1 or c2, 0.9, 0.15 + 0.85 * k)
				end)
			end
			for i = 0, LOW and 1 or 3 do
				task.delay(i * 0.06, function()
					if not m.gone then
						Foes.ghost(m.rig, c1, 0.3)
					end
				end)
			end
			task.delay(0.24, function()
				ring(b, 1, 6, 1.4, c1, 0.3)
				Fx.addShake(0.5, b)
			end)
		end)
	end
	-- серия вблизи: босс бьёт рукой, перед ним косой разрез. Наклон у каждого удара свой
	function DO.flurry(m, shapes, delay, o)
		local s = shapes[1]
		local n = o.n or 1
		local dir = toward(m.pos, s.a)
		task.delay(math.max(0, delay - 0.07), function()
			if m.gone then
				return
			end
			m.rig:punch()
			local up = ({ 0.5, -0.45, 0.1, -0.8 })[n] or 0
			local at = CFrame.lookAt(s.a, s.a + dir) + V(0, 2.6, 0) - dir * 2.4
			Forms.blow("crescent", { life = 0.3, wait = 0.05, core = WHITE:Lerp(o.colors[2], 0.35), color = o.colors[1], edge = o.colors[1]:Lerp(BLACK, 0.55), at = function(k)
				local r = s.r * (0.75 + 0.45 * Forms.over(math.min(1, k * 2)))
				return at * ANG(0, 0, up) * ANG(0, (n % 2 == 0 and 1 or -1) * (0.7 - 1.4 * math.min(1, k * 2.2)), 0), V(r, 0.8, r)
			end })
			task.delay(0.07, function()
				ring(s.a, 1, s.r, 1.1, o.colors[1], 0.24)
				kit.puff(s.a + V(0, 2.4, 0), 10, { color = WHITE, color2 = o.colors[1], size = 0.9, life = 0.3, speed = 24 })
				Fx.addShake(0.4, s.a)
				Fx.sound("slash", 0.85 + 0.12 * n)
			end)
		end)
	end
	-- крик на смене фазы: собрал силу, круг ударил по всему полу, столб света
	function DO.roar(m, shapes, delay, o)
		local s = shapes[1]
		local c1, c2 = o.colors[1], o.colors[2]
		if not m.rig:show("enter") then
			m.rig:castSkill()
		end
		kit.gather(m.pos + V(0, 3.5 * m.scale, 0), 12, delay, c2, c1)
		for i = 0, 2 do
			ring(m.pos, s.r, 2, 1.1, c1, delay * 0.55, i * delay * 0.22)
		end
		task.delay(delay, function()
			if m.gone then
				return
			end
			local at = m.pos
			Fx.Cine.punch(5)
			Fx.sound("roar", 1.1)
			ring(at, 2, s.r, 2.6, c1, 0.45)
			ring(at, 2, s.r * 1.5, 1.3, c2, 0.6, 0.06)
			Forms.blow("crown", { life = 0.55, core = c2:Lerp(WHITE, 0.3), color = c1, edge = c1:Lerp(BLACK, 0.6), at = function(k)
				local r = s.r * (0.35 + 0.6 * Forms.over(math.min(1, k * 1.8)))
				return CF(at), V(r, 6 * (1 - 0.6 * k), r)
			end })
			Forms.cracks(at, 9, s.r * 0.9, 2.6, hex("1D1A26"), c1)
			rocks(at, 12, s.r * 0.8, hex("5F5A6C"), 40)
			dust(at, 10, s.r, hex("7D7888"), 3)
			kit.light(at + V(0, 4, 0), c1, 34, 3, 0.5)
			Fx.addShake(1.4, at)
		end)
	end

	function Foes.has(kind)
		return DO[kind] ~= nil
	end
	-- удар моба или босса. o: colors (стихия данжа), n (который удар серии)
	function Foes.cast(m, kind, shapes, delay, o)
		if DO[kind] then
			DO[kind](m, shapes, delay, o)
		end
	end
	-- тающий силуэт за рывком
	function Foes.ghost(rig, color, life)
		for _, p in rig.parts do
			local v = p.Size.X * p.Size.Y * p.Size.Z
			if p.Transparency < 0.5 and v > (LOW and 1.2 or 0.35) * rig.scale ^ 3 then
				local g = kit.shade(p, color, 0.68) -- та же форма, что у детали: видно силуэт, а не пузыри
				tween(g, life, { Transparency = 1 })
				game:GetService("Debris"):AddItem(g, life + 0.05)
			end
		end
	end

	-- врач лечит остальных: зелёная нить от шприца к каждому и плюсики
	local HEAL0 = hex("4FE08A")
	function Foes.mend(m, list)
		local HEAL = m.kind == "weeper" and hex("C9A2FF") or HEAL0
		if m.rig.heal then
			m.rig:heal()
		end
		ring(m.pos, 1, 6, 1.2, HEAL, 0.45)
		for _, n in list do
			local h, soft = Light.line("solid", { bright = 1.4, le = 0.4, n = 10 }), Light.line("glow", { bright = 1, le = 0.5, n = 10 })
			Forms.act(0.7, { h, soft }, function(t, k)
				if n.gone or m.gone then
					return true
				end
				local a, b = m.rig:muzzle(2.6, 0.28) or m.pos + V(0, 3 * m.scale, 0), n.pos + V(0, 2 * n.scale, 0)
				local c = (a + b) / 2 + V(0, 5 * (1 - k), 0)
				Light.put(h, a, b, 0.3 * (1 - k), 0.14, HEAL:Lerp(WHITE, 0.4), k * k, nil, c, c)
				Light.put(soft, a, b, 1.3 * (1 - k), 0.8, HEAL, 0.45 + 0.55 * k, nil, c, c)
			end)
			kit.puff(n.pos + V(0, 1, 0), 10, { color = HEAL:Lerp(WHITE, 0.5), color2 = HEAL, size = 0.8, life = 0.8, speed = 7, up = 14 })
			Fx.text(n.pos + V(0, 4 * n.scale, 0), "+", HEAL, 34)
		end
		Fx.sound("good", 1.5)
	end
	-- удар пришёлся в щит
	local clang = 0
	function Foes.block(m)
		m.rig:clang()
		local p = m.pos + m.face.Unit * 2 * m.scale + V(0, 2.4 * m.scale, 0)
		if os.clock() - clang > 0.12 then
			clang = os.clock()
			Light.flare(p, 6, hex("FFE0A0"), 0.18)
			kit.puff(p, 9, { color = hex("FFF1C8"), color2 = hex("FFB43B"), size = 0.5, life = 0.35, speed = 30 })
			Fx.sound("heavy", 1.9)
		end
		Fx.text(p + V(0, 2.6, 0), "BLOCKED", hex("C8D2E0"), 22)
	end
	-- моб вышел из пола: круг, свет снизу, брызги камня. Элита крупнее, и под ней остаётся кольцо
	function Foes.arrive(m, colors)
		local r = 2.6 * m.scale
		ring(m.pos, 0.6, r * 1.5, 1.2, colors[1], 0.5)
		mark("hole1", m.pos, r, colors[1]:Lerp(BLACK, 0.72), 1, 0)
		rocks(m.pos, 6, r, hex("5F5A6C"), 26)
		dust(m.pos, 5, r, hex("7D7888"), 1.7)
		kit.puff(m.pos + V(0, 1, 0), 14, { color = colors[2], color2 = colors[1], size = 0.9, life = 0.6, speed = 8, up = 22 })
		if m.elite then
			Foes.aura(m, hex("FFC83D"), 2.5 * m.scale)
		end
	end
	-- кольцо под ногами: элита и злой босс. Идёт за хозяином, пока он жив
	function Foes.aura(m, color, r)
		m.auraNow = (m.auraNow or 0) + 1
		local mine = m.auraNow
		local a, b = Light.hoop("solid", { le = 0.25, bright = 1.1 }), Light.hoop("glow", { le = 0.4, bright = 0.9 })
		local out = 0
		Forms.act(1e6, { a, b }, function(t, _, dt)
			if m.gone or m.auraNow ~= mine then
				return true
			end
			local w = 1 + 0.06 * math.sin(t * 5)
			local cf = CF(m.pos + V(0, 0.34, 0)) * ANG(0, t * 0.8, 0)
			Light.putHoop(a, cf, r * w, 0.24, color, 0.2, 0.86)
			Light.putHoop(b, cf, r * w, 1, color, 0.55)
			out += dt
			if out > (LOW and 0.3 or 0.12) then
				out = 0
				local q = rng:NextNumber(0, 6.28)
				kit.puff(m.pos + V(math.cos(q) * r, 0.4, math.sin(q) * r), 2, { color = color:Lerp(WHITE, 0.4), color2 = color, size = 0.6, life = 0.7, speed = 3, up = 12 })
			end
		end)
	end

	-- теми же помощниками пользуются появления боссов (Intro)
	Foes.tools = { ring = ring, rocks = rocks, dust = dust, mark = mark, blast = blast, round = round, setBall = setBall, setDisc = setDisc, FIRE = FIRE }
	return Foes
end
