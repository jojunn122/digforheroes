-- КИНО: камера и экран в сильных ударах. Только для своего удара или удара босса по нам.
-- punch: толчок угла обзора с пружиной. hold: плавный наезд. impact: стоп-кадр (контраст, потом тёплый цвет),
-- линии скорости и наклон камеры. bars: чёрные полосы сверху и снизу. Управление камерой у игрока не отбираем.
-- Если в настройках Roblox включено «меньше движения», остаётся только мягкий цвет.
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")

return function(Fx)
	local Cine = {}
	local rng = Random.new()
	local WARM, GOLD = Color3.fromHex("FFD9B8"), Color3.fromHex("FFD36B")
	local WHITE = Color3.new(1, 1, 1)
	-- сдвиги угла обзора от разных эффектов складываются, чтобы они не спорили за камеру
	Fx.fov = Fx.fov or {}
	local x, vel = 0, 0 -- пружина угла обзора
	local want, wantTill = 0, 0
	local tilt, tiltV = 0, 0
	local base, last
	local shot -- { t0, k }
	local cc, gui, lines, bar
	local sq, sqWant, edges = 0, 0, nil -- экран стягивается к середине
	local dim, dimmer -- затемнение: { t0, k, sec }
	local barK, barTill, linesTill = 0, 0, 0

	local function calm()
		local ok, on = pcall(function()
			return game:GetService("GuiService").ReducedMotionEnabled
		end)
		return ok and on == true
	end

	local function screen()
		if gui then
			return true
		end
		local pg = Players.LocalPlayer and Players.LocalPlayer:FindFirstChild("PlayerGui")
		if not pg then
			return false
		end
		gui = Instance.new("ScreenGui")
		-- ниже кнопок и полосок: управление всегда видно
		gui.Name, gui.IgnoreGuiInset, gui.DisplayOrder, gui.ResetOnSpawn = "Cine", true, -5, false
		lines, bar = {}, {}
		for i = 1, 22 do
			local f = Instance.new("Frame")
			f.AnchorPoint, f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = Vector2.new(0.5, 0.5), 0, i % 3 == 0 and WHITE or GOLD, 1
			local g = Instance.new("UIGradient")
			g.Transparency = NumberSequence.new(1, 0)
			g.Parent = f
			f.Parent = gui
			lines[i] = f
		end
		for i = 1, 2 do
			local f = Instance.new("Frame")
			f.BorderSizePixel, f.BackgroundColor3, f.Size, f.Visible = 0, Color3.new(), UDim2.fromScale(1, 0), false
			f.AnchorPoint, f.Position = Vector2.new(0, i - 1), UDim2.fromScale(0, i - 1)
			f.Parent = gui
			bar[i] = f
		end
		-- тёмные края для стягивания: четыре градиента к середине
		edges = {}
		for i, o in { { 0, 0, 1, 0.42, 90 }, { 0, 0.58, 1, 0.42, 270 }, { 0, 0, 0.36, 1, 0 }, { 0.64, 0, 0.36, 1, 180 } } do
			local f = Instance.new("Frame")
			f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency = 0, Color3.fromHex("04110F"), 1
			f.Position, f.Size, f.ZIndex = UDim2.fromScale(o[1], o[2]), UDim2.fromScale(o[3], o[4]), 0
			local g = Instance.new("UIGradient")
			g.Rotation, g.Transparency = o[5], NumberSequence.new(0, 1)
			g.Parent = f
			f.Parent = gui
			edges[i] = f
		end
		gui.Parent = pg
		return true
	end

	-- линии от краёв к центру: длинные, тонкие, середина экрана чистая
	local function speedLines(life)
		if not screen() then
			return
		end
		linesTill = os.clock() + life
		local cam = workspace.CurrentCamera
		local size = cam and cam.ViewportSize or Vector2.new(1280, 720)
		for i, f in lines do
			local a = i / #lines * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
			local far = size.Magnitude * 0.5
			local len = far * rng:NextNumber(0.28, 0.5)
			local d = far - len * 0.35
			f.Position = UDim2.new(0.5, math.cos(a) * d, 0.5, math.sin(a) * d)
			f.Size = UDim2.fromOffset(len, rng:NextNumber(2, 6) * size.Y / 720)
			f.Rotation = math.deg(a)
			f.BackgroundTransparency = 0.35
		end
	end

	-- deg > 0: камера резко отъезжает, < 0: наезжает
	function Cine.punch(deg)
		if not calm() then
			vel += deg * 16
		end
	end
	function Cine.hold(deg, seconds)
		if not calm() then
			want, wantTill = deg, os.clock() + seconds
		end
	end
	function Cine.bars(seconds)
		if not calm() and screen() then
			barTill = os.clock() + seconds
		end
	end
	-- затемнение вокруг: огонь и неон остаются яркими. Длится sec секунд, само гаснет
	function Cine.dim(k, sec)
		if not dimmer then
			dimmer = Instance.new("ColorCorrectionEffect")
			dimmer.Name = "CineDim"
			dimmer.Parent = Lighting
		end
		dim = { t0 = os.clock(), k = calm() and k * 0.4 or k, sec = sec }
	end
	-- гравитация тянет экран внутрь: угол обзора сжимается, края темнеют. Зовут каждый кадр, пока тянет. k: 0..1
	function Cine.squeeze(k)
		sqWant = math.max(sqWant, calm() and 0 or k)
		if sqWant > 0 then
			screen()
		end
	end
	-- k: сила 0..1
	function Cine.impact(k)
		shot = { t0 = os.clock(), k = calm() and k * 0.35 or k }
		if not calm() then
			vel += 150 * k
			tiltV += (rng:NextNumber() < 0.5 and -1 or 1) * 1.1 * k
			if k > 0.5 then
				speedLines(0.24)
			end
		end
	end

	-- возвращает наклон камеры или nil. Время своё: пока огонь замер на стоп-кадре, камера живёт
	function Cine.step()
		local now = os.clock()
		local dt = math.clamp(now - (last or now), 0, 0.05)
		last = now
		-- угол обзора
		local goal = now < wantTill and want or 0
		vel += ((goal - x) * 190 - vel * 17) * dt
		x = math.clamp(x + vel * dt, -14, 14)
		if goal == 0 and math.abs(x) < 0.02 and math.abs(vel) < 0.2 then
			x, vel = 0, 0
		end
		-- стягивается за долю секунды, отпускает мягче
		sq += (sqWant - sq) * math.min(1, dt * (sqWant > sq and 26 or 9))
		if sqWant == 0 and sq < 0.004 then
			sq = 0
		end
		sqWant = 0
		for _, f in edges or {} do
			f.BackgroundTransparency = 1 - 0.8 * sq
		end
		local sum = x - 17 * sq
		for _, v in Fx.fov do
			sum += v
		end
		local cam = workspace.CurrentCamera
		if cam then
			if sum ~= 0 then
				base = base or cam.FieldOfView
				cam.FieldOfView = math.clamp(base + sum, 30, 100)
			elseif base then
				cam.FieldOfView = base
				base = nil
			end
		end
		-- цвет: 0.05 с тёмный контрастный кадр, потом тёплый, который тает
		if shot then
			if not cc then
				cc = Instance.new("ColorCorrectionEffect")
				cc.Name = "Cine"
				cc.Parent = Lighting
			end
			local t, k = now - shot.t0, shot.k
			cc.Enabled = true
			if t < 0.05 then
				cc.Contrast, cc.Saturation, cc.Brightness, cc.TintColor = 0.7 * k, -0.75 * k, -0.06 * k, WHITE
			elseif t < 0.6 then
				local f = 1 - (t - 0.05) / 0.55
				f *= f * k
				cc.Contrast, cc.Saturation, cc.Brightness, cc.TintColor = 0.22 * f, 0.35 * f, 0.03 * f, WHITE:Lerp(WARM, f)
			else
				cc.Enabled, shot = false, nil
			end
		end
		if dim then
			local t = now - dim.t0
			local f = math.clamp(t / 0.12, 0, 1) * math.clamp((dim.sec - t) / 0.2, 0, 1) * dim.k
			dimmer.Enabled = t < dim.sec
			dimmer.Brightness, dimmer.Contrast, dimmer.Saturation = -0.22 * f, 0.25 * f, 0.15 * f
			if t >= dim.sec then
				dim = nil
			end
		end
		if gui then
			local f = math.clamp((linesTill - now) / 0.24, 0, 1)
			for _, l in lines do
				l.BackgroundTransparency = 1 - 0.65 * f
			end
			local on = now < barTill and 1 or 0
			barK += (on - barK) * math.min(1, dt * 9)
			if barK < 0.004 and on == 0 then
				barK = 0
			end
			for _, b in bar do
				b.Visible, b.Size = barK > 0, UDim2.fromScale(1, 0.075 * barK)
			end
		end
		tiltV += (-tilt * 260 - tiltV * 15) * dt
		tilt += tiltV * dt
		if math.abs(tilt) < 1e-4 and math.abs(tiltV) < 1e-3 then
			tilt, tiltV = 0, 0
			return nil
		end
		return CFrame.Angles(0, 0, tilt)
	end

	-- всё ли вернулось к обычному (для тестов)
	function Cine.idle()
		return x == 0 and sq == 0 and tilt == 0 and not shot and not dim and barK == 0 and base == nil and (not cc or not cc.Enabled)
	end

	return Cine
end
