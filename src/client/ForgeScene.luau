-- РЕЖИССЁР WORLDFORGE (Brannok): тёмная кузница из базальта. Сцену ведёт client/Scene, здесь декорации, камера и тайминг.
-- Порядок: вспышка с силуэтом, наезд на лицо, взлёт и название удара, замах, падение, взрыв, финальный кадр.
return function(Fx, part, FLOOR)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local rng = Random.new()
	local FLASH, TAIL = 0.3, 1.65 -- сколько держится силуэт, сколько сцена идёт после удара
	local D = { dark = "050304", ink = "2A0A04", sub = "FFD9A0", line = "FFC23A", title = { "FFF6CE", "FFB02E", "E0300A" } }
	local stage
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	-- сколько идёт вся сцена
	function D.length(wind)
		return wind + TAIL
	end
	-- когда название на экране
	function D.titleAt(w)
		return w * 0.42, w * 0.86
	end
	-- белая вспышка, 0..1
	function D.white(t, w)
		return math.max(0.75 * (1 - ss(0, 0.1, math.abs(t - FLASH))), t >= w and 1 - ss(w + 0.04, w + 0.24, t) or 0)
	end
	D.FLASH = FLASH

	function D.build(folder)
		stage = folder
		local low = Fx.kit.QUALITY < 1
		local function put(size, cf, color, mat, solid)
			local p = part(size, cf, hex(color), 0, nil, mat)
			p.CanQuery, p.CastShadow = solid == true, false
			p.Parent = stage
			return p
		end
		-- пол: одна плита под лучи и сверху битые базальтовые плитки, между ними щели с лавой
		put(V(260, 4, 260), CF(FLOOR - V(0, 2, 0)), "181211", Enum.Material.Basalt, true)
		local n = low and 9 or 34
		for i = 1, n do
			local a, d = i * 2.4, 5 + 40 * math.sqrt(i / n)
			local at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d)
			local w = rng:NextNumber(5, 10)
			put(V(w, 0.5, w * rng:NextNumber(0.6, 1)), CF(at) * ANG(rng:NextNumber(-0.05, 0.05), a, rng:NextNumber(-0.05, 0.05)), i % 2 == 0 and "2B2220" or "221A19", Enum.Material.Basalt)
			if i % 2 == 0 then
				put(V(0.22, 0.12, w * 1.3), CF(at + V(w * 0.55, 0.05, 0)) * ANG(0, a * 1.7, 0), "FF5A14", Enum.Material.Neon)
			end
		end
		-- вокруг чёрные скалы, у подножия светится лава
		for i = 1, low and 6 or 18 do
			local a = i / (low and 6 or 18) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
			local d, h = rng:NextNumber(52, 74), rng:NextNumber(16, 44)
			local at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d)
			put(V(rng:NextNumber(8, 15), h, rng:NextNumber(8, 15)), CF(at + V(0, h * 0.4, 0)) * ANG(rng:NextNumber(-0.2, 0.2), a, rng:NextNumber(-0.25, 0.25)), "1C1514", Enum.Material.Basalt)
			put(V(rng:NextNumber(8, 14), 0.4, 3), CF(FLOOR + V(math.cos(a) * (d - 9), 0.1, math.sin(a) * (d - 9))) * ANG(0, -a + math.pi / 2, 0), "E23A0C", Enum.Material.Neon)
		end
		-- чёрная коробка: закрывает небо. На вспышке она белая
		local walls = {}
		for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, 1, 0) } do
			table.insert(walls, put(V(1, 1, 1) * 300 - V(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 298, CF(FLOOR + d * 125), "050304", Enum.Material.Neon))
		end
		-- свет: тёплый спереди и красный сзади, чтобы был виден контур
		for _, l in { { V(-7, 9, -9), "FFC48A", 2.2, 34 }, { V(6, 6, 9), "FF3C14", 5, 30 }, { V(0, 20, -4), "FF7A30", 1.6, 50 } } do
			local p = put(V(0.2, 0.2, 0.2), CF(FLOOR + l[1]), l[2], Enum.Material.Neon)
			p.Transparency = 1
			local s = Instance.new("PointLight")
			s.Color, s.Brightness, s.Range, s.Shadows = hex(l[2]), 1.4 * Fx.lux(l[3] / 1.4), l[4], false
			s.Parent = p
		end
		-- пепел и искры в воздухе
		local air = put(V(70, 1, 70), CF(FLOOR + V(0, 0.5, 0)), "000000")
		air.Transparency = 1
		Fx.kit.emitter(air, { color = hex("FFE08A"), color2 = hex("D42A08"), size = 0.3, size2 = 0, life = 4, speed = 6, rate = low and 9 or 45, up = 3 })
		return walls
	end


	-- камера: место, куда смотрит, угол обзора. w: момент удара. Герой стоит лицом к -Z
	function D.shot(t, w, now)
		local body = now.rig.frames.torso.Position
		local head = now.rig.frames.head.Position
		if t < FLASH then
			-- силуэт целиком, медленно ближе
			return FLOOR + V(1.5, 1.8, -13 + t * 5), FLOOR + V(0, 3.4, 0), 50
		elseif t < w * 0.33 then
			-- наезд на лицо
			local k = ss(FLASH, w * 0.33, t)
			return head + V(3.6 - 2.4 * k, 0.9 - 0.5 * k, -7.5 + 3 * k), head + V(0, 0.1 - 0.2 * k, 0), 46 - 8 * k
		elseif t < w * 0.68 then
			-- взлёт: камера снизу обходит героя по дуге
			local k = ss(w * 0.33, w * 0.68, t)
			local a = -0.9 + 1.5 * k
			return FLOOR + V(math.sin(a) * 17, 1.6 + 5 * k, -math.cos(a) * 17), FLOOR:Lerp(body, 0.72) + V(0, 1.5, 0), 62
		elseif t < w * 0.9 then
			-- замах: вплотную, молот за спиной занимает полкадра
			local k = ss(w * 0.68, w * 0.9, t)
			return body + V(-10 + 2 * k, -3.5, -14 + 2.5 * k), body + V(0.8, 2.6, 1), 60
		elseif t < w then
			-- падение: камера рядом с землёй, герой летит на неё
			return FLOOR + V(12, 2.2, -21), body:Lerp(FLOOR + V(0, 2, -5), 0.35), 70
		elseif t < w + 0.95 then
			-- взрыв издалека, камера отъезжает
			local k = 1 - (1 - math.clamp((t - w) / 0.95, 0, 1)) ^ 2
			return FLOOR + V(15 + 9 * k, 5 + 6 * k, -25 - 14 * k), FLOOR + V(0, 6 + 2 * k, -6), 66
		end
		-- финал: герой в кратере, камера внизу медленно наезжает
		local k = (t - w - 0.95) / (TAIL - 0.95)
		return FLOOR + V(-6.5 + 1.2 * k, 1.5, -15 + 2 * k), body + V(0, 0.6, 0), 48
	end
	return D
end
