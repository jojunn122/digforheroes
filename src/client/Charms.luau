-- ЭФФЕКТЫ ПАССИВОК именных реликвий. Сервер говорит, что сработало (server/Passives), здесь это рисуется.
-- Короткие, до полусекунды, и меньше самих скиллов: пассивка подчёркивает удар, а не спорит с ним.
return function(Fx)
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local LOW = kit.QUALITY < 1
	local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local last = {}
	local Charms = {}

	-- не чаще раза в gap секунд: частые удары не должны залить экран
	local function calm(key, gap)
		if os.clock() - (last[key] or 0) < gap then
			return true
		end
		last[key] = os.clock()
		return false
	end
	-- кольцо своего цвета. Широкая полоса это краска (le = 0), а не свет: свет на светлом полу складывается с ним в белый, и цвет героя пропадает.
	-- Под ней тёмная кромка, внутри тонкая светлая нить
	local function ring(cf, r0, r1, w, color, life, wait)
		Light.ripple(cf, r0, r1 * 1.03, w * 1.35, color:Lerp(BLACK, 0.6), life, { bright = 1, wait = wait, le = 0, fade = 0.35 })
		Light.ripple(cf, r0, r1, w, color, life, { bright = 1.15, wait = wait, le = 0, z = 0.3 })
		Light.ripple(cf, r0, r1 * 0.97, w * 0.2, color:Lerp(WHITE, 0.65), life * 0.8, { bright = 1.1, wait = wait, z = 0.6 })
	end
	-- молния: сплошная ломаная сверху вниз с отростком, дважды моргает
	local function bolt(at, color, life)
		local n = LOW and 4 or 6
		local pts = { [0] = at + V3(math.random(-4, 4), 19, math.random(-4, 4)) }
		for i = 1, n do
			local far = i < n and 1 or 0
			pts[i] = pts[0]:Lerp(at, i / n) + V3(math.random(-20, 20) / 10, 0, math.random(-20, 20) / 10) * far
		end
		local list = {}
		for i = 1, n * 2 + 1 do
			list[i] = Light.line(i > n and i <= n * 2 and "glow" or "solid", { bright = i > n and 1.4 or 2.4, z = i > n and 0.5 or 1 })
		end
		local side = pts[2] + V3(math.random(-5, 5), -5, math.random(-5, 5))
		Forms.act(life, list, function(_, k)
			local w = (k < 0.3 or k > 0.45) and 1 - k or 0.15
			for i = 1, n do
				Light.put(list[i], pts[i - 1], pts[i], 0.42 * w, nil, WHITE, k * k)
				Light.put(list[n + i], pts[i - 1], pts[i], 2.6 * w, nil, color, 0.35 + 0.6 * k)
			end
			Light.put(list[n * 2 + 1], pts[2], side, 0.32 * w, 0.02, color, k)
		end)
	end

	local DO = {}
	-- Bozzo: резина щёлкнула, два кольца и звезда
	function DO.snap(at)
		Light.flare(at, 13, hex("FFD36B"), 0.3)
		ring(CF(at), 1, 9, 1.5, hex("FF5A24"), 0.34)
		ring(CF(at) * ANG(math.pi / 2, 0.4, 0), 1, 7.5, 1.2, hex("3D8BFF"), 0.4)
		kit.puff(at, 14, { color = WHITE, color2 = hex("FFC83D"), size = 1.3, life = 0.4, speed = 34 })
		Fx.chunks(at, hex("FFC83D"), LOW and 4 or 9, 38, nil, 0.7)
		Fx.addShake(0.45, at)
		Fx.heroSound("Bozzo", "s1", at, 1.3)
	end
	-- Tazo: на полном разгоне каждый удар оставляет тонкий рубец
	function DO.flow(at)
		local cam = workspace.CurrentCamera.CFrame
		local a = math.random() * 3
		local d = cam.RightVector * math.cos(a) + cam.UpVector * math.sin(a)
		local up = d:Cross(cam.LookVector)
		local core, edge = Light.line("solid", { bright = 2.2, z = 1.2, n = 10 }), Light.line("glow", { bright = 1.3, z = 1, n = 10 })
		Forms.act(0.26, { core, edge }, function(_, k)
			local q = 1 - (1 - k) ^ 3
			local p, r, c = at - d * (3 + 5 * q), at + d * (3 + 5 * q), at + up * (1.6 + q)
			Light.put(core, p, r, 0.05, 0.5 * (1 - k), WHITE, k * k, k * k, c, c)
			Light.put(edge, p, r, 0.4, 3 * (1 - k), hex("FF8A1E"), 0.2 + 0.7 * k, nil, c, c)
		end)
		kit.puff(at, 8, { color = hex("FFE7B0"), color2 = hex("FF6A00"), size = 0.9, life = 0.35, speed = 26 })
	end
	-- Skarn: ледяной круг под ногами и ноты вверх
	function DO.encore(_, root)
		local p = root.Position - V3(0, 2.6, 0)
		ring(CF(p), 1.5, 9, 1.6, hex("3DB8FF"), 0.5)
		ring(CF(p), 1, 6, 1.2, hex("B04DE8"), 0.6, 0.08)
		kit.puff(p, 30, { color = WHITE, color2 = hex("5CC8FF"), size = 1.1, life = 0.9, speed = 13, up = 26 })
		Fx.text(root.Position + V3(0, 6, 0), "♪ ENCORE!", hex("9FE4FF"), 30)
		Fx.sound("good", 1.3)
	end
	-- Tilda: по молнии в каждую цель
	function DO.bolt(list)
		for i, at in list do
			task.delay((i - 1) * 0.05, function()
				bolt(at, hex("FFE03D"), 0.26)
				Light.flare(at, 8, hex("FFE03D"), 0.26)
				ring(CF(at), 0.5, 4.5, 0.9, hex("FFD21F"), 0.3)
				Fx.chunks(at, hex("FFF3A6"), LOW and 2 or 4, 30, Enum.Material.Neon, 0.45)
			end)
		end
		kit.light(list[1], hex("DDF1FF"), 26, 5, 0.3)
		Fx.heroSound("Tilda", "b2", list[1])
	end
	-- Rukko: горячий удар
	function DO.burn(at)
		kit.puff(at, 16, { color = hex("FFD34D"), color2 = hex("FF3A08"), size = 2.6, size2 = 0.4, life = 0.45, speed = 15, up = 24 })
		if not calm("burn", 0.4) then
			Light.flare(at, 10, hex("FF7A1F"), 0.26)
			ring(CF(at), 0.6, 5, 1.1, hex("FF5A10"), 0.28)
			Fx.chunks(at, hex("FFB13D"), LOW and 2 or 5, 28, Enum.Material.Neon, 0.35)
		end
	end
	-- Brannok: жар расходится по полу
	function DO.heat(at)
		ring(CF(at - V3(0, 2.5, 0)), 1.5, 8, 1.9, hex("FF4A0A"), 0.55)
		kit.puff(at - V3(0, 2, 0), 18, { color = hex("FFC14A"), color2 = hex("FF2D05"), size = 1.3, life = 0.9, speed = 12, up = 16 })
	end
	-- Selka: удар огибает героя
	function DO.bend(_, root)
		local p = root.Position
		ring(CF(p) * ANG(1.1, 0.4, 0), 2, 7, 1.7, hex("7A35FF"), 0.42)
		ring(CF(p) * ANG(-0.9, 0.9, 0), 2, 6, 1.3, hex("F05CFF"), 0.48)
		kit.puff(p, 14, { color = WHITE, color2 = hex("8A4DFF"), size = 0.9, life = 0.5, speed = 22 })
		Fx.text(p + V3(0, 5, 0), "BENT!", hex("D9B8FF"), 28)
		Fx.sound("good", 0.7)
	end
	-- Selka: ещё одну руду вырвало из породы
	function DO.pull(at, root)
		local h, core = Light.line("glow", { bright = 1.4, z = 1, n = 12 }), Light.line("solid", { bright = 2, z = 1.2, n = 12 })
		Forms.act(0.45, { h, core }, function(_, k)
			local r = root.Parent and root.Position or at
			local mid = at:Lerp(r, 0.5) + V3(0, 5 * (1 - k), 0)
			local from = at:Lerp(r, k * k)
			Light.put(h, from, r, 3 * (1 - k), 0.6, hex("7A35FF"), 0.15, 0.6, mid, mid)
			Light.put(core, from, r, 0.5 * (1 - k), 0.05, WHITE, 0, 0.5, mid, mid)
		end)
		Light.flare(at, 11, hex("8A4DFF"), 0.34)
		ring(CF(at), 6, 1, 1.4, hex("7A35FF"), 0.34)
	end
	-- Bramble: листья и x2
	function DO.double(at)
		Light.flare(at, 9, hex("4FCB4A"), 0.3)
		ring(CF(at), 0.8, 6, 1.2, hex("2FB52A"), 0.36)
		kit.puff(at, 18, { color = hex("E2FF9E"), color2 = hex("2FB52A"), size = 1.5, life = 0.7, speed = 20, up = 8 })
		Fx.text(at + V3(0, 2, 0), "ORE x2", hex("8CF07A"), 34)
	end
	function DO.sprout(_, root)
		ring(CF(root.Position - V3(0, 2.5, 0)), 1, 5, 1.2, hex("2FB52A"), 0.45)
		kit.puff(root.Position - V3(0, 1, 0), 16, { color = hex("E2FF9E"), color2 = hex("2FB52A"), size = 1.2, life = 0.8, speed = 9, up = 20 })
	end
	-- Hodrek: на земле светится трещина и ждёт следующего скилла. Дышит, под конец моргает. Блок под ней сломали: падает
	local cracks = {}
	function DO.crack(q)
		local at, r, life = q[1], math.clamp(q[2], 5, 11), q[3]
		local n, joints = LOW and 4 or 7, LOW and 2 or 3
		local list, rays = {}, {}
		for i = 1, n do
			local a = (i + math.random() * 0.5) / n * math.pi * 2
			local len = r * (0.75 + math.random() * 0.35)
			local pts = { [0] = V3(math.cos(a), 0, math.sin(a)) * 0.5 }
			for k = 1, joints do
				a += (math.random() - 0.5) * 1.1
				pts[k] = pts[k - 1] + V3(math.cos(a), 0, math.sin(a)) * len / joints
			end
			local ray = { pts = pts }
			for k = 1, joints do
				ray[k] = { Light.line("solid", { le = 0, bright = 1 }), Light.line("solid", { le = 0.5, bright = 1.6, z = 0.3 }) }
				table.insert(list, ray[k][1])
				table.insert(list, ray[k][2])
			end
			rays[i] = ray
		end
		local c = { p = at, till = os.clock() + life }
		for old in cracks do
			if os.clock() > old.till then
				cracks[old] = nil
			end
		end
		cracks[c] = true
		local fall = Fx.Drop.add({ pos = at, life = life, move = function(dy)
			c.p += V3(0, dy, 0)
		end })
		Forms.act(life, list, function(t, k)
			if c.gone then
				fall.dead = true
				return true
			end
			local open = math.min(1, t / 0.25)
			local glow = 0.8 + 0.2 * math.sin(t * 5)
			if k > 0.75 then
				glow *= math.sin(t * 22) > -0.2 and 1 or 0.35 -- скоро погаснет
			end
			local o = c.p + V3(0, 0.16, 0)
			for _, ray in rays do
				for i = 1, joints do
					local a, b = o + ray.pts[i - 1] * open, o + ray.pts[i] * open
					local w0, w1 = 1.15 * (1 - (i - 1) / joints) + 0.12, 1.15 * (1 - i / joints) + 0.08
					Light.put(ray[i][1], a, b, w0 * 1.5, w1 * 1.5, hex("06282E"), 0.1 + 0.9 * math.max(0, k - 0.92) * 12)
					Light.put(ray[i][2], a, b, w0 * 0.75, w1 * 0.75, hex("19D3CF"), 1 - glow)
				end
			end
		end)
		kit.puff(at, 10, { color = hex("BFEFED"), color2 = hex("0FB8B4"), size = 1, life = 0.6, speed = 14, up = 12 })
		Fx.sound("heavy", 1.6)
	end
	-- Hodrek: скилл попал в трещину, она взорвалась
	function DO.quake(q)
		local at, r = q[1], q[2]
		for c in cracks do
			if (V3(c.p.X, 0, c.p.Z) - V3(at.X, 0, at.Z)).Magnitude < 1 then
				c.gone = true
				cracks[c] = nil
			end
		end
		ring(CF(at + V3(0, 0.5, 0)), r * 0.2, r * 1.15, 2.6, hex("0FB8B4"), 0.55)
		ring(CF(at + V3(0, 0.6, 0)), r * 0.1, r * 0.75, 1.5, hex("2F7BFF"), 0.45, 0.06)
		Light.flare(at + V3(0, 1, 0), r * 1.4, hex("25C7C4"), 0.32)
		kit.puff(at + V3(0, 1, 0), 22, { texture = kit.PUFF, color = hex("BFEFED"), size = 2.2, size2 = 4, tr = 0.35, life = 0.8, speed = 22, up = 6 })
		Fx.chunks(at, hex("BFEFED"), LOW and 5 or 14, 42, Enum.Material.Slate, 1.1)
		Fx.addShake(0.7, at)
		Fx.sound("heavy", 0.8)
	end

	-- Tolm: маска проснулась. Закатный столб из-под ног, чёрные рваные языки и огоньки, пока она не уснёт
	function DO.awake(time, root)
		local p = root.Position - V3(0, 2.6, 0)
		local pink, gold, night = hex("FF3F72"), hex("FFB35C"), hex("1A0A18")
		ring(CF(p), 1, 13, 2.2, pink, 0.5)
		ring(CF(p), 1, 8, 1.4, gold, 0.55, 0.07)
		Light.flare(root.Position + V3(0, 1.4, 0), 15, pink, 0.35)
		kit.puff(p + V3(0, 1, 0), LOW and 14 or 30, { color = night, color2 = pink, size = 1.6, size2 = 3, life = 0.8, speed = 20, up = 16 })
		Fx.chunks(p, hex("F4EFE6"), LOW and 4 or 10, 34, nil, 0.8)
		Fx.addShake(0.5, root.Position)
		Fx.sound("heavy", 1.3)
		-- пока не спит: тёмный дым и искры от плеч
		local over = os.clock() + time
		task.spawn(function()
			while os.clock() < over and root.Parent do
				local at = root.Position + V3(math.random(-10, 10) / 10, 1.4, math.random(-10, 10) / 10)
				kit.puff(at, LOW and 2 or 4, { color = night, color2 = pink, size = 0.8, size2 = 1.6, tr = 0.25, life = 0.7, speed = 3, up = 9 })
				task.wait(LOW and 0.24 or 0.12)
			end
		end)
	end
	-- прорыв: десятый уровень. Два золотых кольца и столб искр
	function DO.breakthrough(_, root)
		local p = root.Position - V3(0, 2.6, 0)
		for i = 0, 2 do
			ring(CF(p + V3(0, i * 2.2, 0)), 1, 11 - i * 2.5, 1.8 - i * 0.4, i == 1 and hex("FF8A1E") or hex("FFD23F"), 0.6, i * 0.09)
		end
		Light.flare(root.Position + V3(0, 1, 0), 18, hex("FFD23F"), 0.45)
		kit.puff(p + V3(0, 1, 0), LOW and 16 or 36, { color = WHITE, color2 = hex("FFC83D"), size = 1, life = 1, speed = 12, up = 26 })
		Fx.addShake(0.35, root.Position)
		Fx.sound("win", 1.2)
	end
	-- Neva: скилл промёрз насквозь. Снежное кольцо из-под ног, осколки и иней вокруг
	function DO.frozen(_, root)
		local p = root.Position - V3(0, 2.6, 0)
		ring(CF(p), 1, 11, 1.6, hex("8FE4FF"), 0.5)
		ring(CF(p), 1, 7, 0.9, WHITE, 0.55, 0.06)
		Light.flare(root.Position + V3(0, 1, 0), 12, hex("8FE4FF"), 0.3)
		kit.puff(p + V3(0, 1, 0), LOW and 12 or 26, { color = WHITE, color2 = hex("8FE4FF"), size = 0.9, life = 0.9, speed = 16, up = 6 })
		Fx.chunks(p, hex("CFEFFF"), LOW and 3 or 8, 26, nil, 0.6)
		Fx.sound("crunch", 1.4)
	end

	-- Korrag: накопленный вес ушёл в удар. Земля под ним просела: янтарные трещины, каменная крошка, тяжёлое кольцо. k: сколько накопил
	function DO.weight(k, root)
		if calm("weight", 0.5) then
			return
		end
		local p = root.Position - V3(0, 2.6, 0)
		local amber, pale = hex("F0A52A"), hex("FFE7AE")
		ring(CF(p), 1, 8 + 5 * k, 1.2 + 1.2 * k, amber, 0.5)
		ring(CF(p), 1, 5 + 3 * k, 0.7, pale, 0.55, 0.07)
		Forms.cracks(p, LOW and 4 or 7, 4 + 4 * k, 1.6, hex("1E160C"), amber)
		Light.flare(root.Position + V3(0, 0.5, 0), 8 + 6 * k, amber, 0.3)
		for i = 1, LOW and 3 or 8 do
			local a = i / (LOW and 3 or 8) * math.pi * 2 + math.random()
			local d = V3(math.cos(a), 0, math.sin(a))
			Forms.fling("cobble" .. i % 3 + 1, p + d * 3, d * 7 + V3(0, 13 + 9 * k, 0), 0.5 + 0.7 * k, hex("6B645C"), { g = 55, life = 0.9, floor = p.Y + 0.2 })
		end
		Fx.addShake(0.25 + 0.35 * k, root.Position)
		Fx.sound("heavy", 0.7)
	end

	-- ev: что сработало, a: место или список, root: корень игрока, чья это реликвия
	function Charms.play(ev, a, root)
		local cam = workspace.CurrentCamera
		local at = typeof(a) == "Vector3" and a or root and root.Position
		if DO[ev] and root and at and (cam.CFrame.Position - at).Magnitude < 150 then
			DO[ev](a, root)
		end
	end
	return Charms
end
