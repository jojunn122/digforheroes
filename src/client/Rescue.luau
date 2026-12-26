-- УПАВШИЙ В БОЮ С МИРОВЫМ БОССОМ. Стоит на коленях и ждёт: под ним круг помощи, над ним столб света и табличка со временем, её видно издалека.
-- Союзник вошёл в круг: дуга по краю заполняется, от помощника тянется нить. Подняли: вспышка и столб света вверх.
-- Числа в Balance.WB (Down, Aid), считает server/WorldBoss. kind: down (упал), aid (сколько поднят), up (подняли или ушёл).
return function(Fx)
	local kit, Light, Forms = Fx.kit, Fx.Light, Fx.Forms
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Balance = require(Shared.Balance)
	local LOW = kit.QUALITY < 1
	local V3, CF = Vector3.new, CFrame.new
	local hex = Color3.fromHex
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
	local GOLD, RED, LIFE = hex("FFC23A"), hex("FF3B3B"), hex("4BE07A")
	local Rescue = { list = {} }

	local function sign(name)
		local g = Instance.new("BillboardGui")
		g.Name, g.Size, g.AlwaysOnTop, g.StudsOffsetWorldSpace, g.MaxDistance = "Help", UDim2.fromOffset(170, 62), true, V3(0, 5.6, 0), 400
		local function text(y, h, size)
			local t = Instance.new("TextLabel")
			t.BackgroundTransparency, t.Font, t.TextSize = 1, Enum.Font.FredokaOne, size
			t.Position, t.Size, t.TextColor3, t.TextStrokeTransparency = UDim2.fromOffset(0, y), UDim2.new(1, 0, 0, h), WHITE, 0.1
			t.Parent = g
			return t
		end
		local head, who = text(0, 30, 28), text(28, 18, 15)
		who.Text = name
		local back = Instance.new("Frame")
		back.Position, back.Size, back.BackgroundColor3, back.BorderSizePixel = UDim2.fromOffset(25, 49), UDim2.fromOffset(120, 11), hex("150F1E"), 0
		back.Parent = g
		local fill = Instance.new("Frame")
		fill.Size, fill.BackgroundColor3, fill.BorderSizePixel = UDim2.fromScale(0, 1), LIFE, 0
		fill.Parent = back
		return { g = g, head = head, fill = fill }
	end

	-- id: UserId, get: функция, отдаёт корень персонажа. left: сколько ждёт помощи, mine: это я сам
	function Rescue.down(id, name, get, left, mine)
		Rescue.up(id, false)
		local root = get()
		if not root then
			return
		end
		local e = { get = get, till = os.clock() + left, k = 0, show = 0, n = 0, mine = mine }
		Rescue.list[id] = e
		local s = sign(name)
		s.g.Adornee, s.g.Enabled, s.g.Parent = root, not mine, root
		local R = Balance.WB.Aid.r
		local dark, rim, arc, glow = Light.hoop("solid", { le = 0 }), Light.hoop("solid", { le = 0, z = 0.2 }), Light.hoop("solid", { bright = 1, z = 0.5, le = 0 }), Light.hoop("glow", { bright = 1, z = 0.3, le = 0.4 })
		local beam, core = Light.line("glow", { bright = 1.1 }), Light.line("solid", { bright = 1.3, z = 0.4 })
		-- удар об землю
		local p = root.CFrame.Position - V3(0, 2.7, 0)
		Light.ripple(CF(p), 1, 8, 1.4, RED, 0.45, { le = 0, bright = 1 })
		kit.puff(p, 18, { color = hex("E8D9C4"), color2 = hex("8C7A68"), size = 1.6, life = 0.7, speed = 14, up = 6 })
		Fx.addShake(mine and 0.9 or 0.3, p)
		Fx.sound("heavy", 0.8)
		local spark = 0
		Forms.act(left + 3, { dark, rim, arc, glow, beam, core }, function(t, _, dt)
			local now = get()
			if e.gone or not now or not now.Parent then
				s.g:Destroy()
				return true
			end
			local rest = math.max(0, e.till - os.clock())
			local at = now.CFrame.Position - V3(0, 2.75, 0)
			local danger = 1 - math.clamp(rest / 10, 0, 1) -- последние десять секунд краснеет и бьётся чаще
			local color = GOLD:Lerp(RED, danger)
			local beat = 0.5 + 0.5 * math.sin(t * (3 + 6 * danger))
			e.show += (e.k - e.show) * math.min(1, dt * 10)
			local grow = Forms.over(math.min(1, t / 0.35))
			local tr = mine and 0.25 or 0
			Light.putHoop(dark, CF(at), R * grow * 1.02, 0.85, color:Lerp(BLACK, 0.65), 0.35 + tr)
			Light.putHoop(rim, CF(at + V3(0, 0.05, 0)), R * grow, 0.3 + 0.12 * beat, color, 0.15 + tr)
			Light.putHoop(arc, CF(at + V3(0, 0.12, 0)), R * 0.9, e.show > 0.01 and 0.95 or 0, LIFE, e.show > 0.01 and 0 or 1, math.clamp(e.show, 0.02, 1))
			Light.putHoop(glow, CF(at + V3(0, 0.1, 0)), R * 0.9, e.show > 0.01 and 3 or 0, LIFE, e.show > 0.01 and 0.45 or 1, math.clamp(e.show, 0.02, 1))
			local top = at + V3(0, 34 * grow, 0)
			local helped = color:Lerp(LIFE, e.show)
			Light.put(beam, at, top, 2.2 + 0.7 * beat, 0.4, helped, 0.5 + tr, 1)
			Light.put(core, at, top, 0.24, 0.05, helped:Lerp(WHITE, 0.6), 0.25 + tr, 1)
			s.head.Text = e.n > 0 and "HOLD ON!" or "HELP! " .. math.ceil(rest)
			s.head.TextColor3 = e.n > 0 and LIFE or color:Lerp(WHITE, 0.2 * beat)
			s.fill.Size = UDim2.fromScale(math.clamp(e.show, 0, 1), 1)
			-- помощь идёт: искры поднимаются по кругу
			spark -= dt
			if e.n > 0 and spark <= 0 then
				spark = LOW and 0.3 or 0.14
				local a = math.random() * math.pi * 2
				kit.puff(at + V3(math.cos(a) * R * 0.6, 0.3, math.sin(a) * R * 0.6), 5, { color = hex("D8FFE2"), color2 = LIFE, size = 0.8, life = 0.8, speed = 3, up = 16 })
			end
			return nil
		end)
	end

	function Rescue.aid(id, k, left, n)
		local e = Rescue.list[id]
		if e then
			e.k, e.n, e.till = k, n, os.clock() + left
		end
	end

	-- raised: подняли, а не вышло время
	function Rescue.up(id, raised)
		local e = Rescue.list[id]
		if not e then
			return
		end
		Rescue.list[id], e.gone = nil, true
		local root = e.get()
		if not raised or not root then
			return
		end
		local at = root.CFrame.Position - V3(0, 2.7, 0)
		Light.flare(root.CFrame.Position, 15, hex("C9FFD6"), 0.4)
		Light.ripple(CF(at), 1, 11, 2.2, LIFE:Lerp(BLACK, 0.45), 0.55, { le = 0, bright = 1 })
		Light.ripple(CF(at), 1, 10.5, 1.4, LIFE, 0.5, { le = 0, bright = 1.1, z = 0.3 })
		Light.ripple(CF(at + V3(0, 0.1, 0)), 0.5, 7, 0.4, WHITE, 0.45, { wait = 0.08, z = 0.6 })
		-- столб света: узкая белая середина и зелёный край, утекает вверх
		local glow, core = Light.line("glow", { bright = 1.4 }), Light.line("solid", { bright = 1.6, z = 0.5 })
		Forms.act(0.7, { glow, core }, function(_, k)
			local q = 1 - (1 - k) ^ 3
			local lo, hi = at + V3(0, 14 * k * k, 0), at + V3(0, 6 + 26 * q, 0)
			Light.put(glow, lo, hi, 7 * (1 - k), 2.5 * (1 - k), LIFE, 0.1 + 0.7 * k, 1)
			Light.put(core, lo, hi, 1.8 * (1 - k), 0.2, WHITE, 0.1 + 0.6 * k, 1)
		end)
		kit.puff(at, LOW and 14 or 34, { color = WHITE, color2 = LIFE, size = 1.2, life = 1, speed = 12, up = 30 })
		kit.light(root.CFrame.Position, LIFE, 26, 4, 0.5)
		Fx.text(root.CFrame.Position + V3(0, 5, 0), "BACK UP!", hex("9BFFB4"), 34)
		Fx.sound("good", 1.1)
	end

	function Rescue.clear()
		for id in table.clone(Rescue.list) do
			Rescue.up(id, false)
		end
	end

	return Rescue
end
