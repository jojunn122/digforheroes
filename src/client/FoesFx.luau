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
			Forms.fling("rock" .. rng:NextInteger(1, 3), at + d * r * rng:NextNumber(0.3, 0.9) + V(0, 0.5, 0), d * rng:NextNumber(6, 14) + V(0, rng:NextNumber(0.6, 1) * power, 0), rng:NextNumber(0.5, 1.3), color:Lerp(BLACK, rng:NextNumber(0, 0.35)), { floor = at.Y + 0.2, life = rng:NextNumber(0.7, 1.1), g = 90 })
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
	local HEAL = hex("4FE08A")
	function Foes.mend(m, list)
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

	---------------------------------------------------------------------------
	-- КРИСТАЛЛ С ГЕРОЕМ: сервер ставит сами кристаллы (папка Prison), клиент сажает внутрь фигуру. free(): лопнул
	-- spin: фигура чуть покачивается, как в воде
	function Foes.prison(arena, make, colors)
		local p = { t = 0 }
		function p.find()
			if p.rig then
				return p.rig
			end
			local g = arena() and arena():FindFirstChild("Prison")
			local core = g and g:FindFirstChild("Core")
			if core then
				p.g, p.at, p.h = g, core.CFrame.Position, core.Size.Y
				p.rig = make()
				-- кристаллы с сервера простые бруски: на их место встают гранёные
				for _, q in g:GetChildren() do
					q.Transparency = q.Name == "Chain" and 0 or 1
				end
				local base = core.CFrame.Position - V(0, core.Size.Y / 2 + 0.6, 0)
				local pale = colors[1]:Lerp(colors[2], 0.4)
				p.ice = { Forms.take("crystal3", pale, SMOOTH, 0.62) }
				Forms.put(p.ice[1], CF(base) * ANG(0, 0.5, 0), V(33, 20, 33))
				for i = 1, 5 do
					local a = i / 5 * 6.283 + 0.3
					local h = Forms.take("crystal" .. (i % 2 + 1), colors[1]:Lerp(i % 2 == 0 and colors[2] or BLACK, 0.18), SMOOTH, 0.12)
					local s = 6.5 + (i * 37 % 5) * 0.7
					Forms.put(h, CF(base + V(math.cos(a) * 6.2, -0.2, math.sin(a) * 6.2)) * ANG(0, -a, 0) * ANG(0, 0, -0.25), V(s * 1.5, s, s * 1.5))
					table.insert(p.ice, h)
				end
				p.lamp = Instance.new("PointLight")
				p.lamp.Color, p.lamp.Range, p.lamp.Brightness, p.lamp.Parent = pale:Lerp(WHITE, 0.4), 20, 1, core
			end
			return p.rig
		end
		function p.step(dt)
			if p.done or not p.find() then
				return
			end
			p.t += dt
			local base = p.at - V(0, p.h / 2 - 1.2, 0)
			local cf = CFrame.lookAt(base, base + V(0, 0, 1)) * CF(0, 0.7 + 0.25 * math.sin(p.t * 0.9), 0) * ANG(0, 0.12 * math.sin(p.t * 0.6), 0.04 * math.sin(p.t * 0.8))
			workspace:BulkMoveTo(p.rig.parts, p.rig:step(dt, cf, 0), Enum.BulkMoveMode.FireCFrameChanged)
		end
		-- каждую волну кристалл трескается сильнее
		function p.crack(k)
			if p.done or not p.find() then
				return
			end
			local at = p.at
			ring(at - V(0, p.h / 2, 0), 1, 11, 1.2, colors[1], 0.5)
			for i = 1, LOW and 3 or 7 do
				Forms.fling("shard" .. rng:NextInteger(1, 3), at + rng:NextUnitVector() * 3, rng:NextUnitVector() * 16 + V(0, 12, 6), rng:NextNumber(0.5, 1.2), colors[2], { mat = GLASS, tr = 0.2, floor = at.Y - p.h / 2 })
			end
			kit.puff(at, 16, { color = WHITE, color2 = colors[1], size = 0.8, life = 0.6, speed = 18 })
		end
		function p.stop()
			if p.rig and not p.gone then
				p.gone = true
				p.rig:destroy()
				for _, h in p.ice do
					Forms.give(h)
				end
				p.lamp:Destroy()
			end
			p.done = true
		end
		function p.free()
			if p.done or not p.find() then
				return p.stop()
			end
			local at, h = p.at, p.h
			local floor = at.Y - h / 2
			for i = 1, LOW and 14 or 34 do
				local d = rng:NextUnitVector()
				local size = rng:NextNumber(0.7, 2.6)
				Forms.fling(rng:NextNumber() < 0.6 and "shard" .. rng:NextInteger(1, 3) or "crystal" .. rng:NextInteger(1, 3), at + V(d.X * 2.6, d.Y * h * 0.4, d.Z * 2.6), V(d.X * 26, rng:NextNumber(8, 34), math.abs(d.Z) * 30), V(size * 0.6, size * 1.5, size * 0.6), i % 3 == 0 and colors[2] or colors[1], { mat = GLASS, tr = 0.15, floor = floor, life = rng:NextNumber(1, 1.7), g = 60, hang = 0.12 })
			end
			Light.flare(at, 22, colors[1], 0.35)
			ring(V(at.X, floor, at.Z), 2, 20, 2.4, colors[1], 0.6)
			ring(V(at.X, floor, at.Z), 2, 28, 1.2, colors[2], 0.8, 0.08)
			dust(V(at.X, floor, at.Z), 10, 9, hex("7D7888"), 3)
			kit.puff(at, 40, { color = WHITE, color2 = colors[1], size = 1.2, life = 0.9, speed = 40 })
			kit.light(at, colors[1], 34, 3, 0.6)
			Fx.addShake(1.5, at)
			Fx.sound("heavy", 0.7)
			if p.g.Parent then
				for _, q in p.g:GetChildren() do
					q.Transparency = 1
				end
			end
			p.stop()
		end
		return p
	end
	return Foes
end
