-- РЕЖИССЁР MOONFALL (Selka): ночной отлив, мокрое чёрное дно, в воде отражаются звёзды, впереди остров из блоков.
-- Порядок: силуэт, четыре шага с волнами, рука вверх и меч, название, выпад прямо в камеру и разрез на экране,
-- меч в ножны со щелчком, четыре шага обратно на камеру, а за спиной на остров падает луна.
-- Времена шагов и ударов в SkillShapes (S.Moon*), эффекты рисует client/Tide.
return function(Fx, part, FLOOR)
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE = Color3.new(1, 1, 1)
	local rng = Random.new(11)
	local NEON, SLATE, SMOOTH = Enum.Material.Neon, Enum.Material.Slate, Enum.Material.SmoothPlastic
	local FLASH, TAIL = 0.3, 1.95
	local TAU = math.pi * 2
	local ISLE = FLOOR + V(0, 0, -66) -- сюда падает луна
	local D = { dark = "0C0618", ink = "1B0738", sub = "E0C2FF", line = "A24BFF", title = { "FFFFFF", "E0C2FF", "8A2BF0" }, FLASH = FLASH }
	local low = Fx.kit.QUALITY < 1
	local blocks, tear = {}, nil

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	function D.length(wind)
		return wind + S.MoonHit + TAIL
	end
	function D.titleAt(w)
		return w + 2.15, w + S.MoonCut - 0.12
	end
	function D.white(t, w)
		local T = t - w
		local v = 0.75 * (1 - ss(0, 0.1, math.abs(t - FLASH)))
		-- разрез: одна короткая вспышка. Удар луны: ярко, но быстро гаснет
		v = math.max(v, T >= S.MoonCut and 0.85 * (1 - ss(S.MoonCut, S.MoonCut + 0.12, T)) or 0)
		v = math.max(v, T >= S.MoonSheath and 0.35 * (1 - ss(S.MoonSheath, S.MoonSheath + 0.14, T)) or 0)
		return math.max(v, T >= S.MoonHit and 0.9 * (1 - ss(S.MoonHit + 0.03, S.MoonHit + 0.42, T)) or 0)
	end

	function D.build(stage)
		local function put(size, cf, color, mat, solid, shape)
			local p = part(size, cf, typeof(color) == "Color3" and color or hex(color), 0, shape, mat)
			p.CanQuery, p.CastShadow = solid == true, false
			p.Parent = stage
			return p
		end
		-- дно: плита под лучи, сверху мокрые плоские камни и лужи с отблеском
		put(V(320, 4, 320), CF(FLOOR - V(0, 2, 0)), "170E2A", SLATE, true)
		for i = 1, low and 16 or 44 do
			local a, d = i * 2.4, 4 + 62 * math.sqrt(i / (low and 16 or 44))
			local at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d)
			local w = rng:NextNumber(5, 12)
			if i % 3 == 0 then
				local q = put(V(0.1, w, w * 0.9), CF(at + V(0, 0.04, 0)) * ANG(0, 0, math.pi / 2), "43217A", SMOOTH, false, Enum.PartType.Cylinder)
				q.Reflectance = 0.35
			else
				put(V(w, 0.4, w * rng:NextNumber(0.5, 0.9)), CF(at) * ANG(rng:NextNumber(-0.04, 0.04), a, rng:NextNumber(-0.04, 0.04)), i % 2 == 0 and "20143A" or "2A1B49", SLATE)
			end
		end
		-- чёрные скалы кругом, по кромке прибой светится фиолетовым
		local n = low and 10 or 22
		for i = 1, n do
			local a = i / n * TAU + rng:NextNumber(-0.1, 0.1)
			-- впереди и сзади просвет: там остров и камера
			if math.abs(math.cos(a)) > 0.35 then
				local d, h = rng:NextNumber(70, 96), rng:NextNumber(14, 40)
				local at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d)
				put(V(rng:NextNumber(9, 18), h, rng:NextNumber(9, 18)), CF(at + V(0, h * 0.38, 0)) * ANG(rng:NextNumber(-0.2, 0.2), a, rng:NextNumber(-0.25, 0.25)), "120A22", SLATE)
				put(V(rng:NextNumber(8, 16), 0.3, 1.2), CF(FLOOR + V(math.cos(a) * (d - 11), 0.1, math.sin(a) * (d - 11))) * ANG(0, -a + math.pi / 2, 0), "8A35F0", NEON)
			end
		end
		-- ночное небо: тёмная коробка со звёздами. На вспышке коробка белая
		local walls = {}
		for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, 1, 0) } do
			table.insert(walls, put(V(1, 1, 1) * 400 - V(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 398, CF(FLOOR + d * 165), D.dark, NEON))
		end
		for i = 1, low and 50 or 130 do
			local z = rng:NextNumber(0.06, 0.9)
			local a = i * 2.399
			local r = math.sqrt(1 - z * z)
			local dir = V(math.cos(a) * r, z, math.sin(a) * r)
			-- до стенки коробки и чуть ближе
			local far = 160 / math.max(math.abs(dir.X), math.abs(dir.Y), math.abs(dir.Z))
			local s = rng:NextNumber(0.35, 0.8) * (i % 9 == 0 and 2 or 1)
			put(V(s, s, s), CF(FLOOR + dir * far) * ANG(0.8, 0.6, 0), i % 5 == 0 and "E79BFF" or i % 3 == 0 and "B98AFF" or "EADCFF", NEON)
		end
		-- мягкие полосы света у горизонта
		for i = 0, 2 do
			put(V(330, 5 + i * 7, 1), CF(FLOOR + V(0, 2 + i * 4, -163 + i * 0.3)), ({ "6B2FC0", "3C1A78", "20103F" })[i + 1], NEON)
		end
		-- остров из блоков, как в игре: песок, камень, руда, пара пальм
		blocks = {}
		local C, N = 6, low and 2 or 3
		for x = -N, N do
			for z = -N, N do
				local edge = math.max(math.abs(x), math.abs(z))
				for y = 0, low and 1 or 2 do
					if edge + y <= N + 0.5 or (y == 0) then
						local ore = (x * 7 + z * 3 + y * 5) % 11 == 0
						local color = ore and hex("A24BFF") or y == 2 and hex("E3CC93") or y == 1 and hex("B79A68") or hex("7C7468")
						local at = ISLE + V(x * C, C * (y + 0.5) - 1.5, z * C)
						local b = put(V(C, C, C) * 0.985, CF(at), color:Lerp(Color3.new(), 0.1 + 0.12 * ((x + z + y) % 2)), ore and NEON or y == 2 and Enum.Material.Sand or SLATE)
						table.insert(blocks, { p = b, at = at, color = b.Color, mat = b.Material })
					end
				end
			end
		end
		for i, o in { { -6, 5 }, { 9, -4 } } do
			local base = ISLE + V(o[1], low and 10.5 or 16.5, o[2])
			for k = 0, 3 do
				local q = put(V(1, 3, 1), CF(base + V(k * 0.5 * (i * 2 - 3), 1.4 + k * 2.7, 0)) * ANG(0, 0, -0.17 * (i * 2 - 3)), "7A5A3A", Enum.Material.Wood)
				table.insert(blocks, { p = q, at = q.CFrame.Position, color = q.Color, mat = q.Material })
			end
			for k = 0, 5 do
				local q = put(V(1.2, 0.3, 6), CF(base + V(2 * (i * 2 - 3), 12, 0)) * ANG(0, k / 6 * TAU, 0) * ANG(-0.4, 0, 0) * CF(0, 0, -2.6), "2F7A55", Enum.Material.Grass)
				table.insert(blocks, { p = q, at = q.CFrame.Position, color = q.Color, mat = q.Material })
			end
		end
		-- свет: холодный спереди, фиолетовый сзади для контура, тёплый сверху от луны
		for _, l in { { V(-8, 9, -10), "D6C4FF", 2.6, 40 }, { V(7, 7, 9), "A24BFF", 4, 34 }, { V(-6, 8, 12), "D6C4FF", 1.8, 34 }, { V(0, 26, -50), "E79BFF", 2.4, 60 } } do
			local p = put(V(0.2, 0.2, 0.2), CF(FLOOR + l[1]), l[2], NEON)
			p.Transparency = 1
			local s = Instance.new("PointLight")
			s.Color, s.Brightness, s.Range, s.Shadows = hex(l[2]), l[3], l[4], false
			s.Parent = p
		end
		local air = put(V(80, 1, 80), CF(FLOOR + V(0, 0.5, 0)), "000000")
		air.Transparency = 1
		Fx.kit.emitter(air, { color = hex("E0C2FF"), color2 = hex("8F3BFF"), size = 0.24, size2 = 0, life = 5, speed = 2, rate = low and 14 or 40, up = 1.2 })
		return walls
	end

	---------------------------------------------------------------------------
	-- РАЗРЕЗ НА ЭКРАНЕ: тонкая линия пролетает из угла в угол, раскрывается щелью, в ней ночь и звёзды,
	-- от краёв бегут трещины. Когда меч в ножнах, щель схлопывается
	local ANGLE = -24
	local function screen(g)
		if tear then
			return
		end
		tear = { cracks = {}, stars = {} }
		local function frame(parent, color, z)
			local f = Instance.new("Frame")
			f.BorderSizePixel, f.BackgroundColor3, f.AnchorPoint, f.ZIndex = 0, color, Vector2.new(0.5, 0.5), z
			f.Parent = parent
			return f
		end
		local box = frame(g, WHITE, 1)
		box.BackgroundTransparency, box.Position, box.Rotation, box.Visible = 1, UDim2.fromScale(0.5, 0.5), ANGLE, false
		tear.box = box
		-- щель из долек: в середине шире, края рваные
		tear.slices = {}
		local n = low and 22 or 40
		for i = 1, n do
			local f = (i - 0.5) / n
			local s = { f = f, jag = 0.86 + 0.28 * ((i * 0.618) % 1), up = 0.42 + 0.16 * ((i * 0.37) % 1) }
			s.glow = frame(box, hex("8F3BFF"), 1)
			s.edge = frame(box, hex("FBF4FF"), 2)
			s.core = frame(box, hex("0E0420"), 3)
			tear.slices[i] = s
		end
		for i = 1, low and 10 or 24 do
			local q = frame(box, i % 3 == 0 and hex("E79BFF") or WHITE, 4)
			q.Rotation = 45
			tear.stars[i] = { q = q, x = 0.12 + 0.76 * ((i * 0.618) % 1), y = ((i * 0.37) % 1) - 0.5, s = 2 + (i % 3) * 2 }
		end
		-- трещины: ломаные по три звена
		for i = 1, low and 6 or 12 do
			local up = i % 2 == 0 and 1 or -1
			local x, y, a = 0.12 + 0.76 * ((i * 0.44) % 1), 0, 90 * up + ((i * 47) % 70 - 35)
			for k = 1, 3 do
				local q = frame(box, hex("EBD6FF"), 2)
				table.insert(tear.cracks, { q = q, x = x, dy = y, a = a, len = 0.1 / k + 0.035, k = k, up = up })
				x += math.cos(math.rad(a)) * (0.1 / k + 0.035) * 0.43
				y += math.sin(math.rad(a)) * (0.1 / k + 0.035)
				a += ((i * 31 + k * 53) % 90) - 45
			end
		end
	end
	local function stepTear(T)
		local a, z = S.MoonCut, S.MoonSheath
		local on = T >= a and T < z + 0.2
		tear.box.Visible = on
		if not on then
			return
		end
		local cam = workspace.CurrentCamera
		local view = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local W = view.Magnitude * 1.15
		tear.box.Size = UDim2.fromOffset(W, 10)
		local go = 1 - (1 - math.clamp((T - a) / 0.07, 0, 1)) ^ 2 -- линия летит
		local open = (1 - (1 - math.clamp((T - a - 0.05) / 0.3, 0, 1)) ^ 3) * (1 - ss(z - 0.06, z + 0.03, T))
		local bye = ss(z + 0.02, z + 0.2, T)
		local wide = view.Y * (0.02 + 0.2 * open + 0.012 * math.sin(T * 40) * open)
		local n = #tear.slices
		for _, s in tear.slices do
			local shape = math.sin(s.f * math.pi) ^ 0.75
			local h = wide * shape * (open > 0.05 and s.jag or 1)
			local show = s.f <= go
			local y = (s.up - 0.5) * h * 0.6
			local w = W / n + 1.5
			for q, v in { [s.glow] = { h * 1.25 + 26 * shape, 0.72 }, [s.edge] = { h + 8 * shape + 2, 0 }, [s.core] = { h * 0.94, 0 } } do
				q.Size, q.Position = UDim2.fromOffset(w, math.max(0, v[1])), UDim2.new(s.f, 0, 0.5, y)
				q.BackgroundTransparency = show and math.max(v[2], bye) or 1
			end
			s.core.BackgroundTransparency = show and open > 0.04 and bye or 1
		end
		for _, o in tear.stars do
			local shape = math.sin(o.x * math.pi) ^ 0.75
			o.q.Size = UDim2.fromOffset(o.s, o.s)
			o.q.Position = UDim2.new(o.x + (T - a) * 0.012, 0, 0.5, o.y * wide * shape * 0.8)
			o.q.BackgroundTransparency = open > 0.35 and math.max(0.1, bye) or 1
		end
		for _, c in tear.cracks do
			local f = math.clamp((T - a - 0.06 - 0.05 * c.k) / 0.08, 0, 1)
			local len = c.len * view.Y * f
			local rad = math.rad(c.a)
			local edge = wide * 0.45 * math.sin(math.clamp(c.x, 0.02, 0.98) * math.pi) ^ 0.75 * c.up
			c.q.Size = UDim2.fromOffset(len, math.max(1, 4.5 - c.k))
			c.q.Position = UDim2.new(c.x, math.cos(rad) * len / 2, 0.5, edge + c.dy * view.Y + math.sin(rad) * len / 2)
			c.q.Rotation = c.a
			c.q.BackgroundTransparency = f > 0 and math.max(0.1, bye) or 1
		end
	end

	-- в сцене луна огромная и падает на остров, а не под ноги
	function D.start(n, gui)
		screen(gui.g)
		tear.box.Visible = false
		for _, s in n.shapes do
			if s.moon then
				s.a, s.r, s.from, s.big, s.ball = ISLE, 28, V(52, 150, -92), 2, 29
			elseif s.wave then
				s.a, s.r = ISLE, 34
			end
		end
		for _, b in blocks do
			b.p.Transparency = 0
		end
	end
	function D.stop()
		if tear then
			tear.box.Visible = false
		end
	end
	function D.step(n, t, w)
		local T = t - w
		stepTear(T)
		if T >= S.MoonHit and not n.broke then
			-- остров разлетается: каждый блок летит от середины
			n.broke = true
			for i, b in blocks do
				b.p.Transparency = 1
				local d = b.at - ISLE
				local flat = V(d.X, 0, d.Z)
				local out = flat.Magnitude > 1 and flat.Unit or V(math.cos(i), 0, math.sin(i))
				if not low or i % 2 == 0 then
					Fx.Tide.fling(b.at, out * (26 + (i * 7) % 26) + V(0, 38 + (i * 13) % 40, (i % 5) * 4), b.p.Size * 0.8, b.color, b.mat, { floor = FLOOR.Y, life = 2.2 + (i % 5) * 0.15 })
				end
			end
		end
	end

	-- КАМЕРА. Герой стоит лицом к -Z, четыре шага идёт на камеру, потом разворачивается и уходит к +Z
	function D.shot(t, w, n)
		local J = n.rig.frames
		local body, head = J.torso.Position, J.head.Position
		local T = t - w
		local M = S.MoonStep
		if t < FLASH then
			return FLOOR + V(1.2, 1.4, -13 + t * 4), FLOOR + V(0, 3.3, 0), 50
		elseif T < 0.4 then
			-- земля у ног: первый шаг прямо перед камерой
			local k = ss(FLASH, w, t)
			return FLOOR + V(5.6 - 0.8 * k, 3.2, -10.6 - 0.8 * k), FLOOR + V(-0.3, 2.3 + 0.4 * k, -1.2), 52, 0.05
		elseif T < M + 0.42 then
			-- второй шаг: снизу вверх, герой нависает
			local k = ss(0.4, M + 0.42, T)
			return FLOOR + V(-4.2, 2.6, body.Z - FLOOR.Z - 9.5 + 0.8 * k), head - V(0, 0.9 - 0.3 * k, 0), 52, -0.06
		elseif T < 2 * M + 0.42 then
			-- третий: сбоку издалека, видно, как волна уходит по всему дну
			local k = ss(M + 0.42, 2 * M + 0.42, T)
			return FLOOR + V(27 + 3 * k, 6 + 2.5 * k, -10 - 3 * k), body + V(-2, 0.5, 0), 56
		elseif T < 3 * M + 0.32 then
			-- четвёртый: лицо, спокойный взгляд
			local k = ss(2 * M + 0.42, 3 * M + 0.32, T)
			return head + V(1.6 - 0.8 * k, 0.1, -5.4 + 0.8 * k), head + V(0, -0.1, 0), 44, 0.03
		elseif T < S.MoonDraw + 0.18 then
			-- рука идёт вверх, камера поднимается за ней
			local k = ss(3 * M + 0.32, S.MoonDraw, T)
			return FLOOR + V(4.2 - 1.6 * k, 1.3 + 0.6 * k, body.Z - FLOOR.Z - 8.5), body + V(0.4, 1.2 + 2.6 * k, 0), 60
		elseif T < S.MoonCut - 0.16 then
			-- замах: вплотную сбоку
			local k = ss(S.MoonDraw + 0.18, S.MoonCut - 0.16, T)
			return body + V(7.4 - 1.0 * k, 1.0, -5.6 + 0.6 * k), body + V(0.9, 0.9, 0.4), 60 - 6 * k, 0.08 * k
		elseif T < S.MoonSheath - 0.32 then
			-- выпад прямо в объектив, потом кадр застывает и едва плывёт
			local k = ss(S.MoonCut + 0.05, S.MoonSheath - 0.32, T)
			return FLOOR + V(0.6 + 0.5 * k, 2.7, -16.2 - 0.8 * k), FLOOR + V(0, 2.8, -8), 60 - 5 * k, 0.07
		elseif T < S.MoonSheath + 0.24 then
			-- щелчок: левое бедро крупно
			local k = ss(S.MoonSheath - 0.32, S.MoonSheath + 0.24, T)
			return body + V(-4.6, 0.3 + 0.2 * k, -3.4 + 0.5 * k), body + V(-0.5, -0.3 + 0.4 * k, -0.1), 46
		elseif T < S.MoonHit + 0.5 then
			-- уходит на камеру, за спиной растёт луна. Камера низко и отступает вместе с ним
			local k = ss(S.MoonSheath + 0.24, S.MoonHit, T)
			return V(FLOOR.X + 3.4 - 1.0 * k, FLOOR.Y + 1.5 + 0.2 * k, body.Z + 10.5 + 1.5 * k), V(FLOOR.X - 1.5 - 1.0 * k, FLOOR.Y + 5.2 + 1.6 * k, body.Z - 14), 62, -0.03
		elseif T < S.MoonHit + 1.35 then
			-- вся картина издалека
			local k = 1 - (1 - math.clamp((T - S.MoonHit - 0.5) / 0.85, 0, 1)) ^ 2
			return FLOOR + V(30 + 5 * k, 11 + 5 * k, 22 + 7 * k), FLOOR + V(-3, 9, -48), 62
		end
		-- финал: спокойный профиль, позади зарево
		local k = ss(S.MoonHit + 1.35, S.MoonHit + TAIL, T)
		return head + V(3.1 - 0.5 * k, -0.4, 5.2 - 0.6 * k), head + V(-0.7, -0.1, -0.6), 46, 0.02
	end
	return D
end
