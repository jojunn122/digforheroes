-- КИНО: камера и экран в сильных ударах. Только для своего удара или удара босса по нам.
-- punch: толчок угла обзора с пружиной. hold: плавный наезд. impact: стоп-кадр (контраст, потом тёплый цвет),
-- линии скорости и наклон камеры. pull: камера сама далеко отъезжает, чтобы гигант влез в кадр. quake: долгая качка. crack: трещины на экране. ink: кадр тушью. bars: чёрные полосы сверху и снизу. Управление камерой у игрока не отбираем.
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
	-- рывок наклона: удар справа или слева. k около 1, пружина сама вернёт
	function Cine.roll(k)
		if not calm() then
			tiltV += k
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
	-- затемнение вокруг: огонь и неон остаются яркими. Длится sec секунд, само гаснет. tint: в какой цвет красить небо
	function Cine.dim(k, sec, tint)
		if not dimmer then
			dimmer = Instance.new("ColorCorrectionEffect")
			dimmer.Name = "CineDim"
			dimmer.Parent = Lighting
		end
		dim = { t0 = os.clock(), k = calm() and k * 0.4 or k, sec = sec, tint = tint }
	end
	-- НОЧЬ: темнеют солнце, тени и небо, а неон, лучи и частицы горят как горели. dim гасит весь экран вместе с ударом, ночь только мир вокруг.
	-- sec: сколько держать, потом сама светлеет. Новый вызов продлевает
	local night, dark = nil, 0
	-- dawn: как быстро светлеет (3.4 за треть секунды, 1.3 за три четверти)
	function Cine.night(k, sec, tint, dawn)
		night = { till = os.clock() + sec, k = calm() and k * 0.5 or k, dawn = dawn or 3.4, tint = tint or Color3.fromHex("110A26") }
	end
	-- насколько сейчас темно от удара: 0..1
	function Cine.dark()
		return dark
	end
	-- вернуть день сразу: мир сменился и сейчас поставит свой свет
	function Cine.dawn()
		Fx.Day.night(0)
		night, dark = nil, 0
	end
	local function stepNight(now, dt)
		if not night then
			return
		end
		local goal = now < night.till and night.k or 0
		dark += math.clamp(goal - dark, -dt * night.dawn, dt * 9)
		if goal == 0 and dark <= 0.001 then
			Cine.dawn()
			return
		end
		Fx.Day.night(dark * dark * (3 - 2 * dark), night.tint)
	end
	-- гравитация тянет экран внутрь: угол обзора сжимается, края темнеют. Зовут каждый кадр, пока тянет. k: 0..1
	function Cine.squeeze(k)
		sqWant = math.max(sqWant, calm() and 0 or k)
		if sqWant > 0 then
			screen()
		end
	end
	-- ЗЕМЛЕТРЯСЕНИЕ: камеру долго качает тяжёлыми волнами (сдвиг и повороты), сверху мелкая дрожь. Общая тряска Fx.addShake короткая и резкая
	local rumble = {}
	function Cine.quake(k, sec)
		if not calm() then
			table.insert(rumble, { t0 = os.clock(), k = k, sec = sec, seed = rng:NextNumber(0, 90) })
		end
	end
	local function rumbling(now)
		local x1, y1, rx, ry, rz = 0, 0, 0, 0, 0
		for i = #rumble, 1, -1 do
			local q = rumble[i]
			local t = now - q.t0
			if t >= q.sec then
				table.remove(rumble, i)
				continue
			end
			local k = q.k * math.min(1, t / 0.06) * (1 - (t / q.sec) ^ 2)
			local function n(j, f)
				return math.noise(t * f + q.seed, j * 7.3, 0.4) * 2 * k
			end
			x1 += 0.34 * n(1, 9) + 0.12 * n(6, 27)
			y1 += 0.42 * n(2, 10) + 0.14 * n(7, 29)
			rx += 0.022 * n(3, 8)
			ry += 0.018 * n(4, 7)
			rz += 0.05 * n(5, 5)
		end
		return #rumble > 0 and CFrame.new(x1, y1, 0) * CFrame.Angles(rx, ry, rz) or nil
	end

	-- ДАЛЬНИЙ ОТЪЕЗД: на время большого удара камера уходит назад на dist стадов и чуть поднимает взгляд (up градусов), потом сама возвращается.
	-- Крутит её по-прежнему игрок. Сзади стена или блоки: отъезжает, насколько есть место
	local pull, pq, pt = nil, 0, 0 -- pq: на сколько уже отъехала, pt: насколько подняла взгляд
	function Cine.pull(dist, sec, up)
		if calm() then
			dist, up = dist * 0.4, 0
		end
		pull = { till = os.clock() + sec, dist = dist, up = math.rad(up or 0) }
	end
	-- герой погиб посреди скилла: камера возвращается сразу
	function Cine.back()
		if pull then
			pull.till = 0
		end
	end
	local function free(cf, dist)
		local h = Fx.kit and dist > 0.5 and Fx.kit.cast(cf.Position, cf.LookVector * -(dist + 1.5))
		return h and math.clamp((h.Position - cf.Position).Magnitude - 1.5, 0, dist) or dist
	end
	-- откуда игрок увидит удар, когда камера отъедет на dist
	function Cine.view(dist, up)
		local cam = workspace.CurrentCamera
		if not cam then
			return CFrame.new(0, 20, 20)
		elseif calm() then
			dist, up = dist * 0.4, 0
		end
		local eye = Cine.clean or cam.CFrame -- без тряски и без уже начатого отъезда
		local far = free(eye, dist)
		return eye * CFrame.new(0, 0, far) * CFrame.Angles(math.rad(up or 0) * far / math.max(1, dist), 0, 0), far
	end
	local function stepPull(now, dt)
		if not pull then
			return nil
		end
		local on = now < pull.till
		local cam = workspace.CurrentCamera
		local far = cam and free(cam.CFrame, pull.dist) or 0
		local goal = on and far or 0
		-- отъезжает быстро, возвращается мягко. Сзади выросла стена: сразу к ней
		pq += (goal - pq) * math.min(1, dt * (on and 6.5 or 4.2))
		pq = math.min(pq, far)
		pt += ((on and pull.up * far / math.max(1, pull.dist) or 0) - pt) * math.min(1, dt * (on and 5 or 4.2))
		if not on and pq < 0.03 and pt < 0.002 then
			pull, pq, pt = nil, 0, 0
			return nil
		end
		return CFrame.new(0, 0, pq) * CFrame.Angles(pt, 0, 0)
	end

	-- ТРЕЩИНЫ НА ЭКРАНЕ: будто удар пришёлся в стекло перед камерой. fx, fy: куда (доли экрана). Рядом с белой линией красная и синяя тени
	local glass
	local function buildGlass()
		glass = { list = {} }
		local box = Instance.new("Frame")
		box.BackgroundTransparency, box.Size, box.ZIndex, box.Visible = 1, UDim2.fromScale(1, 1), 3, false
		glass.box = box
		local function line(x1, y1, x2, y2, w, at)
			local e = { x1 = x1, y1 = y1, x2 = x2, y2 = y2, w = w, at = at, q = {} }
			for i, c in { Color3.fromHex("FF3B5C"), Color3.fromHex("19E0FF"), WHITE } do
				local f = Instance.new("Frame")
				f.BorderSizePixel, f.BackgroundColor3, f.AnchorPoint, f.ZIndex = 0, c, Vector2.new(0.5, 0.5), i
				f.Parent = box
				e.q[i] = f
			end
			table.insert(glass.list, e)
		end
		local low = Fx.kit and Fx.kit.QUALITY < 1
		local n, R = low and 4 or 11, { 0.05, 0.17, 0.36, 0.72, 1.25 }
		local pts = {}
		for i = 1, n do
			local a = i / n * math.pi * 2 + rng:NextNumber(-0.2, 0.2)
			pts[i] = {}
			for j, r in R do
				a += rng:NextNumber(-0.13, 0.13)
				local d = r * rng:NextNumber(0.85, 1.15)
				pts[i][j] = { math.cos(a) * d, math.sin(a) * d }
			end
		end
		for i = 1, n do
			local x, y = 0, 0
			for j, p in pts[i] do
				line(x, y, p[1], p[2], 5.5 - j * 0.95, (j - 1) / #R)
				x, y = p[1], p[2]
			end
			for j = 1, 3 do
				local o = pts[i % n + 1][j]
				if j < 3 or i % 3 ~= 0 then
					line(pts[i][j][1], pts[i][j][2], o[1], o[2], 3 - j * 0.6, (j + 0.6) / #R)
				end
			end
		end
		box.Parent = gui
	end
	function Cine.crack(k, sec, fx, fy)
		if calm() or not screen() then
			return
		end
		if not glass then
			buildGlass()
		end
		glass.t0, glass.k, glass.sec, glass.x, glass.y, glass.turn = os.clock(), k, sec, fx or 0.5, fy or 0.45, rng:NextNumber(0, 6)
	end
	local function stepGlass(now)
		if not glass or not glass.t0 then
			return
		end
		local t = now - glass.t0
		if t >= glass.sec then
			glass.t0, glass.box.Visible = nil, false
			return
		end
		glass.box.Visible = true
		local cam = workspace.CurrentCamera
		local view = cam and cam.ViewportSize or Vector2.new(1280, 720)
		local size, go = view.Y * glass.k, 1 - (1 - math.min(1, t / 0.13)) ^ 2
		local fade = math.clamp((t - glass.sec * 0.45) / (glass.sec * 0.55), 0, 1)
		local co, si = math.cos(glass.turn), math.sin(glass.turn)
		local split = view.Y / 720 * (2 + 5 * (1 - math.min(1, t / 0.25)))
		for _, e in glass.list do
			local f = math.clamp((go - e.at) * 5, 0, 1)
			local x1, y1 = e.x1 * co - e.y1 * si, e.x1 * si + e.y1 * co
			local x2, y2 = e.x2 * co - e.y2 * si, e.x2 * si + e.y2 * co
			x2, y2 = x1 + (x2 - x1) * f, y1 + (y2 - y1) * f
			local dx, dy = (x2 - x1) * size, (y2 - y1) * size
			local len = math.sqrt(dx * dx + dy * dy)
			for i, q in e.q do
				local off = i == 1 and -split or i == 2 and split or 0
				q.Position = UDim2.new(glass.x, (x1 + x2) / 2 * size + off, glass.y, (y1 + y2) / 2 * size + off * 0.4)
				q.Size = UDim2.fromOffset(len + 1.5, math.max(1, e.w * view.Y / 720 * (1 - 0.5 * fade)))
				q.Rotation = math.deg(math.atan2(dy, dx))
				q.BackgroundTransparency = f <= 0 and 1 or (i == 3 and 0.05 or 0.45) + (i == 3 and 0.95 or 0.55) * fade
			end
		end
	end

	-- КАДР ТУШЬЮ: на миг всё становится чёрно-белым рисунком, герой белым силуэтом на чёрном. models: кого обвести (скин и оружие лежат в разных моделях), at: где он
	local ink, inker, inkMarks, inkWall, inkFloor, inkRays
	function Cine.ink(models, sec, at)
		if calm() or #models == 0 then
			return
		end
		if not inker then
			inker = Instance.new("ColorCorrectionEffect")
			inker.Name = "CineInk"
			inker.Parent = Lighting
			inkMarks = {}
			for i = 1, 2 do
				local h = Instance.new("Highlight")
				h.FillColor, h.OutlineColor, h.FillTransparency, h.OutlineTransparency = WHITE, Color3.new(), 0, 0
				inkMarks[i] = h
			end
			inkWall = Instance.new("Part")
			inkWall.Name, inkWall.Anchored, inkWall.CanCollide, inkWall.CanQuery, inkWall.CanTouch, inkWall.CastShadow = "Ink", true, false, false, false, false
			inkWall.Color, inkWall.Material, inkWall.Size = Color3.new(), Enum.Material.Neon, Vector3.new(700, 700, 0.5)
			inkFloor = inkWall:Clone()
			inkFloor.Color, inkFloor.Size = WHITE, Vector3.new(700, 0.1, 700)
		end
		ink = { t0 = os.clock(), sec = sec, at = at }
		for i, h in inkMarks do
			if models[i] then
				h.Adornee, h.Parent = models[i], Fx.folder
			end
		end
		inkWall.Parent = Fx.folder
	end
	-- КАДРЫ ТУШЬЮ ПОДРЯД, как в аниме в миг удара: чёрный лист и белый герой, потом светлый лист и чёрный герой. От краёв к удару бьют клинья.
	-- list: { { sec, paper = "black" или "white", tint } }, at: где удар (клинья сходятся там, лист стоит за ним), low: где пол, на светлом листе он тоже светлый
	function Cine.frames(models, list, at, low)
		local sum = 0
		for _, f in list do
			sum += f.sec
		end
		Cine.ink(models, sum, at)
		if ink then
			ink.list, ink.low = list, low
		end
	end
	-- какой сейчас лист: эффекты сами перекрашиваются, чтобы их было видно
	function Cine.paper()
		return ink and ink.paper or nil
	end
	local function stepInk(now)
		if not ink then
			return
		end
		local t = now - ink.t0
		if t >= ink.sec then
			ink, inker.Enabled, inkWall.Parent, inkFloor.Parent = nil, false, nil, nil
			if inkRays then
				Fx.Forms.give(inkRays)
				inkRays = nil
			end
			for _, h in inkMarks do
				h.Parent = nil
			end
			return
		end
		local shown, left = nil, t
		for i, f in ink.list or {} do
			shown = f
			if left < f.sec then
				if ink.n ~= i then
					ink.n, ink.turn = i, rng:NextNumber(0, 6)
				end
				break
			end
			left -= f.sec
		end
		local white = shown ~= nil and shown.paper == "white"
		ink.paper = shown and shown.paper or nil
		inker.Enabled, inker.Saturation, inker.Contrast, inker.Brightness = true, white and -0.2 or -1, white and 0.4 or 1, white and 0 or -0.55
		inkWall.Color = white and (shown.tint or WHITE) or Color3.new()
		inkFloor.Color = inkWall.Color
		for _, h in inkMarks do
			h.FillColor, h.OutlineColor = white and Color3.new() or WHITE, white and WHITE or Color3.new()
		end
		local cam = workspace.CurrentCamera
		if cam and shown then
			if not inkRays then
				inkRays = Fx.Forms.take("duskrays1", WHITE, Enum.Material.Neon, 0)
			end
			Fx.Forms.paint(inkRays, white and Color3.new() or WHITE)
			local cf = cam.CFrame
			local deep = math.max(14, (ink.at - cf.Position):Dot(cf.LookVector) + 25)
			local way = ink.at - cf.Position
			local mid = cf.Position + way * (deep / math.max(1, way:Dot(cf.LookVector)))
			local wide = deep * math.tan(math.rad(cam.FieldOfView / 2)) * 2.5
			Fx.Forms.put(inkRays, cf.Rotation * CFrame.Angles(0, 0, ink.turn or 0) + mid, Vector3.new(wide, wide, 1))
			inkFloor.Parent = white and ink.low and Fx.folder or nil
			if ink.low then
				inkFloor.CFrame = CFrame.new(ink.low + Vector3.new(0, 0.12, 0))
			end
		end
		if cam then
			-- чёрный лист стоит за героем
			local cf = cam.CFrame
			inkWall.CFrame = cf * CFrame.new(0, 0, -math.max(14, (ink.at - cf.Position):Dot(cf.LookVector) + 26))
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
		stepNight(now, dt)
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
				cc.Contrast, cc.Saturation, cc.Brightness, cc.TintColor = 0.4 * k, -0.6 * k, -0.12 * k, WHITE
			elseif t < 0.6 then
				local f = 1 - (t - 0.05) / 0.55
				f *= f * k
				cc.Contrast, cc.Saturation, cc.Brightness, cc.TintColor = 0.1 * f, 0.2 * f, -0.03 * f, WHITE:Lerp(WARM, 0.7 * f)
			else
				cc.Enabled, shot = false, nil
			end
		end
		if dim then
			local t = now - dim.t0
			local f = math.clamp(t / 0.12, 0, 1) * math.clamp((dim.sec - t) / 0.2, 0, 1) * dim.k
			dimmer.Enabled = t < dim.sec
			dimmer.Brightness, dimmer.Contrast, dimmer.Saturation = -0.2 * f, 0.12 * f, 0.1 * f
			dimmer.TintColor = dim.tint and Color3.new(1, 1, 1):Lerp(dim.tint, f / math.max(0.01, dim.k)) or Color3.new(1, 1, 1)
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
		stepGlass(now)
		stepInk(now)
		local wave = rumbling(now)
		local away = stepPull(now, dt)
		if away then
			wave = wave and away * wave or away
		end
		tiltV += (-tilt * 260 - tiltV * 15) * dt
		tilt += tiltV * dt
		if math.abs(tilt) < 1e-4 and math.abs(tiltV) < 1e-3 then
			tilt, tiltV = 0, 0
			return wave
		end
		return (wave or CFrame.new()) * CFrame.Angles(0, 0, tilt)
	end

	-- всё ли вернулось к обычному (для тестов)
	function Cine.idle()
		return x == 0 and sq == 0 and tilt == 0 and not shot and not dim and not night and Fx.Day.dark == 0 and not ink and not pull and #rumble == 0 and not (glass and glass.t0) and barK == 0 and base == nil and (not cc or not cc.Enabled)
	end

	return Cine
end
