-- КАТСЦЕНА самого сильного скилла (правило: только герои выше Epic, с кнопкой SKIP).
-- У каждой ульты свой режиссёр: ForgeScene (Brannok), SelkaScene (Selka), QuakeScene (Hodrek, show: своя камера, свой свет и герой). Он строит декорации, ведёт камеру и экран.
-- Играет только у того, кто применил скилл. Идёт на отдельной тёмной сцене высоко над картой: в шахте тесно,
-- и камера застряла бы в блоках. Там стоит копия героя (скин игрока или модель) и играют те же эффекты, что в мире.
-- Урон от сцены не зависит: сервер бьёт по своему времени, поэтому SKIP безопасен.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

return function(Fx, part)
	local Scene = { active = false }
	local Rig, Shapes, Heroes = require(Shared.Rig), require(Shared.SkillShapes), require(Shared.Heroes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	-- небо в первый миг светлое, а не белое: белый неон во весь экран слепит
	local WHITE, BLACK, PALE = Color3.new(1, 1, 1), Color3.new(0, 0, 0), Color3.fromHex("B9C0CC")
	local FLOOR = V(0, 5000, 0) -- верх пола сцены
	local Avatar = Fx.Avatar
	local DIRECTORS = {
		forge = require(script.Parent.ForgeScene)(Fx, part, FLOOR),
		moonfall = require(script.Parent.SelkaScene)(Fx, part, FLOOR),
		reckon = require(script.Parent.ReckonScene)(Fx, part, FLOOR, require(script.Parent.RageScene)(Fx, part, FLOOR)),
		tsunami = require(script.Parent.QuakeScene)(Fx, FLOOR),
	}
	local gui
	local now -- { rig, t, wind, ... } пока сцена идёт

	local function calm()
		local ok, on = pcall(function()
			return game:GetService("GuiService").ReducedMotionEnabled
		end)
		return ok and on == true
	end
	-- катсцена есть у этого скилла (при «меньше движения» в настройках Roblox её не показываем)
	function Scene.has(kind)
		return DIRECTORS[kind] ~= nil and not calm()
	end

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end

	local function frame(props, parent)
		local f = Instance.new(props.Text and "TextLabel" or "Frame")
		f.BorderSizePixel = 0
		for k, v in props do
			f[k] = v
		end
		f.Parent = parent
		return f
	end
	local function screen()
		if gui then
			return
		end
		gui = {}
		local g = Instance.new("ScreenGui")
		g.Name, g.IgnoreGuiInset, g.DisplayOrder, g.ResetOnSpawn, g.Enabled = "Scene", true, 40, false, false
		g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
		gui.g = g
		gui.bars = {}
		for i = 0, 1 do
			gui.bars[i + 1] = frame({ BackgroundColor3 = BLACK, AnchorPoint = Vector2.new(0, i), Position = UDim2.fromScale(0, i), Size = UDim2.fromScale(1, 0), ZIndex = 2 }, g)
		end
		-- название: тень-двойник сзади, буквы с раскалённым переливом, сверху имя героя
		gui.box = frame({ BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.74), Size = UDim2.fromScale(0.86, 0.2), ZIndex = 3 }, g)
		gui.scale = Instance.new("UIScale")
		gui.scale.Parent = gui.box
		gui.title = frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.8), Position = UDim2.fromScale(0, 0.2), Text = "", TextScaled = true, Font = Enum.Font.Bangers, TextColor3 = WHITE, ZIndex = 4 }, gui.box)
		gui.grad = Instance.new("UIGradient")
		gui.grad.Rotation = 90
		gui.grad.Parent = gui.title
		gui.stroke = Instance.new("UIStroke")
		gui.stroke.Thickness = 5
		gui.stroke.Parent = gui.title
		gui.sub = frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.24), Text = "", TextScaled = true, Font = Enum.Font.GothamBlack, ZIndex = 4 }, gui.box)
		gui.line = frame({ AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1.02), Size = UDim2.new(0, 0, 0, 5), ZIndex = 4 }, gui.box)
		gui.white = frame({ BackgroundColor3 = PALE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, g)
		local skip = Instance.new("TextButton")
		skip.AnchorPoint, skip.Position, skip.Size = Vector2.new(1, 0), UDim2.new(1, -24, 0, 24), UDim2.fromOffset(132, 52)
		skip.BackgroundColor3, skip.BackgroundTransparency, skip.TextColor3 = BLACK, 0.35, WHITE
		skip.Font, skip.TextSize, skip.Text, skip.ZIndex = Enum.Font.GothamBold, 24, "SKIP  »", 8
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 14)
		c.Parent = skip
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color, st.ApplyStrokeMode = 2, WHITE, Enum.ApplyStrokeMode.Border
		st.Parent = skip
		skip.Parent = g
		skip.Activated:Connect(function()
			(gui.onSkip or Scene.skip)()
		end)
		gui.skip = skip
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end

	-- тот же экран (полосы, название, SKIP) для появления босса (Intro). onSkip: что делает кнопка
	function Scene.screen()
		screen()
		return gui
	end
	Scene.calm = calm

	-- o: hero, look, i (номер скилла), size (во сколько раз модель больше обычной), wind (от нажатия до первого удара), onEnd, ch (персонаж, если играет свой скин)
	function Scene.play(o)
		if now then
			Scene.stop()
		end
		local cam = workspace.CurrentCamera
		local sk = o.hero.skills[o.i]
		local D = DIRECTORS[sk.kind]
		D = D.pick and D.pick() or D -- у ульты бывает запасная сцена, пока главная не загружена
		if D.show then
			-- готовая сцена со своей камерой, светом и героем: от нас ей нужны часы и кнопка SKIP
			screen()
			gui.onSkip = nil
			for _, b in gui.bars do
				b.Size = UDim2.fromScale(1, 0)
			end
			gui.box.Visible, gui.white.BackgroundTransparency = false, 1
			local ch = Players.LocalPlayer.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			now = { show = true, D = D, kind = sk.kind, t = 0, onEnd = o.onEnd, cam = { type = cam.CameraType, cf = cam.CFrame, root = root and root.Position } }
			Scene.active = true
			gui.g.Enabled = true
			D.start(now, o)
			return
		end
		if D.model then -- режиссёр снимает саму модель героя, даже если игрок ходит в своём скине
			o.ch, o.size = nil, o.hero.size
		end
		-- декорации строятся один раз и потом ждут вне мира. Сетки доспели уже после первой ульты: строим заново, красивее
		if D.stage and D.stale and D.stale() then
			D.stage:Destroy()
			D.stage = nil
		end
		if not D.stage then
			D.stage = Instance.new("Folder")
			D.stage.Name = "Stage"
			D.walls = D.build(D.stage)
		end
		local stage = D.stage
		screen()
		gui.onSkip = nil
		gui.grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex(D.title[1])), ColorSequenceKeypoint.new(0.45, hex(D.title[2])), ColorSequenceKeypoint.new(1, hex(D.title[3])) })
		gui.white.ZIndex = D.under and 1 or 6 -- under: вспышка под чёрными полосами
		-- шрифт и вид названия у режиссёра могут быть свои
		gui.title.Font, gui.stroke.Thickness, gui.title.MaxVisibleGraphemes = D.font or Enum.Font.Bangers, D.stroke or 5, -1
		gui.sub.Font = D.font or Enum.Font.GothamBlack
		gui.box.Position, gui.box.Size = UDim2.fromScale(0.5, D.titleY or 0.74), UDim2.fromScale(D.titleW or 0.86, 0.2)
		gui.stroke.Color, gui.sub.TextColor3, gui.line.BackgroundColor3 = hex(D.ink), hex(D.sub), hex(D.line)
		local rig = Rig.new(o.look or o.hero.look, Heroes.Elements[o.hero.element], not o.ch and o.size or 1)
		-- свой скин: снимаем с персонажа копию и ставим её в те же позы
		local double = o.ch and Avatar.clone(o.ch) or nil
		if double then
			rig:setBare()
			double.model.Parent = stage
		end
		rig.model.Parent = stage
		stage.Parent = workspace
		local mark = Instance.new("Highlight")
		mark.FillColor, mark.OutlineColor, mark.FillTransparency, mark.OutlineTransparency = BLACK, BLACK, 0, 0
		mark.Adornee, mark.Parent = double and double.model or rig.model, rig.model
		local ch = Players.LocalPlayer.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		now = {
			rig = rig, double = double, D = D, hero = o.hero, i = o.i, kind = sk.kind, wind = o.wind, t = 0, onEnd = o.onEnd, mark = mark,
			cam = { type = cam.CameraType, cf = cam.CFrame, root = root and root.Position },
			shapes = Shapes.make(sk.kind, sk.radius, FLOOR + V(0, 3, 0), FLOOR + V(0, 0, -(sk.len or 9)), Random.new(), sk.len, sk),
		}
		Scene.active = true
		local air = Lighting:FindFirstChildOfClass("Atmosphere")
		if air then
			now.air, now.density = air, air.Density
			air.Density = 0
		end
		cam.CameraType = Enum.CameraType.Scriptable
		gui.title.Text, gui.sub.Text = D.name and D.name(sk.name:upper()) or sk.name:upper(), (o.hero.id .. "  •  " .. o.hero.title):upper()
		gui.g.Enabled = true
		for _, w in D.walls do
			w.Color = PALE
		end
		Scene.pose(0)
		if D.start then
			D.start(now, gui)
		end
		if double then
			-- оружие и плащ героя входят в чёрный силуэт вместе со скином
			for _, p in rig.parts do
				if p.Transparency < 1 then
					p.Parent = double.model
				end
			end
		end
		if D.dance then
			-- у режиссёра свои позы и свои эффекты: те, что в мире, на сцене не нужны
			rig:dance(D.dance, o.wind)
		else
			Fx.blade(rig, sk.kind, now.shapes, o.wind, o.hero.id, "w" .. o.i, false)
		end
	end

	function Scene.stop()
		local n = now
		if not n then
			return
		end
		now, Scene.active = nil, false
		if not n.show then
			n.rig:destroy() -- вместе с моделью уходит и подсветка силуэта
			if n.double then
				n.double.model:Destroy()
			end
			-- хвост эффектов этой сцены больше не нужен
			n.shapes[1].off = true
		end
		if n.D.stop then
			n.D.stop(n)
		end
		if n.D.stage then
			n.D.stage.Parent = nil
		end
		gui.g.Enabled = false
		Fx.fov.scene = nil
		Fx.stopUntil = 0
		if n.air and n.air.Density == 0 then
			n.air.Density = n.density
		end
		-- камера возвращается на то же место относительно игрока: за время сцены он мог упасть или перенестись
		local cam = workspace.CurrentCamera
		local ch = Players.LocalPlayer.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		cam.CameraType = n.cam.type
		cam.CFrame = root and n.cam.root and n.cam.cf + (root.Position - n.cam.root) or n.cam.cf
		if n.onEnd then
			n.onEnd()
		end
	end
	function Scene.skip()
		if now and now.t > 0.25 then
			Scene.skipAt = os.clock() -- когда сцену пропустили: удар в мире подхватывает её (Leviathan)
			Scene.stop()
		end
	end

	function Scene.pose(dt)
		local n = now
		local feet = CFrame.lookAt(FLOOR, FLOOR + V(0, 0, -1))
		local cfs = n.rig:step(dt, feet, 0)
		workspace:BulkMoveTo(n.rig.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
		if n.double then
			Avatar.place(n.double, n.rig.frames, feet)
		end
	end

	function Scene.step(dt)
		local n = now
		if not n then
			return
		end
		n.t += dt
		local t, w, D = n.t, n.wind, n.D
		if n.show then
			if not D.step(n, dt) then
				Scene.stop()
			end
			return
		end
		local stop = D.length(w)
		if t >= stop then
			return Scene.stop()
		end
		-- часы режиссёра: замедление касается и тела, и плаща, а не только камеры
		Scene.pose(D.clock and D.clock(t) - D.clock(t - dt) or dt)
		if not n.lit and t >= D.FLASH then
			n.lit = true
			n.mark.Enabled = false
			for _, q in D.walls do
				q.Color = hex(D.dark)
			end
		end
		if not n.hit and not D.dance and t >= w then
			n.hit = true
			Fx.burst(n.shapes, Heroes.Elements[n.hero.element], n.kind, n.hero.id, "s" .. n.i, true)
		end
		if D.step then
			D.step(n, t, w, dt)
		end
		local eye, at, fov, roll = D.shot(t, w, n)
		local cam = workspace.CurrentCamera
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		cam.CFrame = CFrame.lookAt(eye, at) * CFrame.Angles(0, 0, roll or 0)
		Fx.fov.scene = fov - 70

		-- экран
		local bars = D.bars == false and 0 or ss(0.1, 0.4, t) * (1 - ss(stop - 0.2, stop, t)) -- D.bars = false: режиссёр просит без чёрных полос
		for _, b in gui.bars do
			b.Size = UDim2.fromScale(1, 0.11 * bars * (D.bars and D.bars(t) or 1))
		end
		local white = math.max(1 - ss(0, 0.12, t), D.white(t, w), ss(stop - 0.16, stop, t))
		gui.white.BackgroundTransparency = 1 - white
		gui.white.BackgroundColor3 = t < 0.3 and D.from or D.out and t > stop - 0.17 and D.out or D.glare or PALE
		-- название влетает большим и вбивается на место
		local a, z = D.titleAt(w)
		local on = t > a and t < z
		gui.box.Visible = on
		if on then
			local k = math.clamp((t - a) / 0.16, 0, 1)
			if D.letters then
				-- тихое название: буквы проступают по одной, строка едва заметно растёт
				k = math.clamp((t - a) / 0.35, 0, 1)
				gui.scale.Scale, gui.box.Rotation = 1 + 0.06 * (t - a), 0
				gui.title.MaxVisibleGraphemes = math.floor((t - a) / D.letters)
			else
				gui.scale.Scale = (1 + 2.2 * (1 - k) ^ 2) * (1 + 0.05 * (t - a))
				gui.box.Rotation = -4 + 7 * (1 - k)
			end
			local gone = math.max(1 - k, ss(z - 0.15, z, t))
			gui.title.TextTransparency, gui.stroke.Transparency, gui.sub.TextTransparency = gone, gone, gone
			gui.line.BackgroundTransparency = gone
			gui.line.Size = UDim2.new(0.8 * ss(a + 0.12, a + 0.4, t), 0, 0, 5)
			if k == 1 and not n.slam and not D.letters then
				n.slam = true
				Fx.addShake(0.45)
			end
		end
	end
	-- длина всей сцены
	function Scene.length(kind, wind)
		return DIRECTORS[kind].length(wind)
	end
	-- заранее собрать всё тяжёлое для ульт этого героя (зовёт Main.client, когда герой выбран)
	function Scene.prepare(hero)
		for _, sk in hero.skills do
			local D = DIRECTORS[sk.kind]
			if D and D.prepare then
				task.spawn(D.prepare)
			end
		end
	end
	Scene.FLOOR = FLOOR
	Scene.directors = DIRECTORS -- для tools/model/reckon.py: оттуда берут камеру
	return Scene
end
