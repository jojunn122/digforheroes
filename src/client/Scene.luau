-- КАТСЦЕНА самого сильного скилла (правило: только герои выше Epic, 4-5 секунд, с кнопкой SKIP).
-- Играет только у того, кто применил скилл. Идёт на отдельной тёмной сцене высоко над картой: в шахте тесно,
-- и камера застряла бы в блоках. Там стоит копия героя и играют те же эффекты, что в мире.
-- Урон от сцены не зависит: сервер бьёт по своему времени, поэтому SKIP безопасен.
-- Порядок: белая вспышка с тёмным силуэтом, наезд на лицо, взлёт и название удара, замах, падение, взрыв, финальный кадр, вспышка.
local Players = game:GetService("Players")
local Lighting = game:GetService("Lighting")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")

return function(Fx, part)
	local Scene = { active = false }
	local Rig, Shapes, Heroes = require(Shared.Rig), require(Shared.SkillShapes), require(Shared.Heroes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
	local FLOOR = V(0, 5000, 0) -- верх пола сцены
	local FLASH, TAIL = 0.3, 1.65 -- сколько держится силуэт, сколько сцена идёт после удара
	local rng = Random.new()
	local KINDS = { forge = true }
	local stage, walls, gui
	local now -- { rig, t, wind, ... } пока сцена идёт

	local function calm()
		local ok, on = pcall(function()
			return game:GetService("GuiService").ReducedMotionEnabled
		end)
		return ok and on == true
	end
	-- катсцена есть у этого скилла (при «меньше движения» в настройках Roblox её не показываем)
	function Scene.has(kind)
		return KINDS[kind] == true and not calm()
	end

	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end

	-- сцена строится один раз и потом ждёт вне мира
	local function build()
		stage = Instance.new("Folder")
		stage.Name = "Stage"
		local low = Fx.kit.QUALITY < 1
		local function put(size, cf, color, mat, solid)
			local p = part(size, cf, hex(color), 0, nil, mat)
			p.CanQuery, p.CastShadow = solid == true, false
			p.Parent = stage
			return p
		end
		-- пол: одна плита под лучи и сверху битые базальтовые плитки, между ними щели с лавой
		put(V(260, 4, 260), CF(FLOOR - V(0, 2, 0)), "181211", Enum.Material.Basalt, true)
		local n = low and 14 or 34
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
		for i = 1, low and 9 or 18 do
			local a = i / (low and 9 or 18) * math.pi * 2 + rng:NextNumber(-0.1, 0.1)
			local d, h = rng:NextNumber(52, 74), rng:NextNumber(16, 44)
			local at = FLOOR + V(math.cos(a) * d, 0, math.sin(a) * d)
			put(V(rng:NextNumber(8, 15), h, rng:NextNumber(8, 15)), CF(at + V(0, h * 0.4, 0)) * ANG(rng:NextNumber(-0.2, 0.2), a, rng:NextNumber(-0.25, 0.25)), "1C1514", Enum.Material.Basalt)
			put(V(rng:NextNumber(8, 14), 0.4, 3), CF(FLOOR + V(math.cos(a) * (d - 9), 0.1, math.sin(a) * (d - 9))) * ANG(0, -a + math.pi / 2, 0), "E23A0C", Enum.Material.Neon)
		end
		-- чёрная коробка: закрывает небо. На вспышке она белая
		walls = {}
		for _, d in { V(1, 0, 0), V(-1, 0, 0), V(0, 0, 1), V(0, 0, -1), V(0, 1, 0) } do
			table.insert(walls, put(V(1, 1, 1) * 300 - V(math.abs(d.X), math.abs(d.Y), math.abs(d.Z)) * 298, CF(FLOOR + d * 125), "050304", Enum.Material.Neon))
		end
		-- свет: тёплый спереди и красный сзади, чтобы был виден контур
		for _, l in { { V(-7, 9, -9), "FFC48A", 2.2, 34 }, { V(6, 6, 9), "FF3C14", 5, 30 }, { V(0, 20, -4), "FF7A30", 1.6, 50 } } do
			local p = put(V(0.2, 0.2, 0.2), CF(FLOOR + l[1]), l[2], Enum.Material.Neon)
			p.Transparency = 1
			local s = Instance.new("PointLight")
			s.Color, s.Brightness, s.Range, s.Shadows = hex(l[2]), l[3], l[4], false
			s.Parent = p
		end
		-- пепел и искры в воздухе
		local air = put(V(70, 1, 70), CF(FLOOR + V(0, 0.5, 0)), "000000")
		air.Transparency = 1
		Fx.kit.emitter(air, { color = hex("FFE08A"), color2 = hex("D42A08"), size = 0.3, size2 = 0, life = 4, speed = 6, rate = low and 14 or 45, up = 3 })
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
		local grad = Instance.new("UIGradient")
		grad.Rotation = 90
		grad.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, hex("FFF6CE")), ColorSequenceKeypoint.new(0.45, hex("FFB02E")), ColorSequenceKeypoint.new(1, hex("E0300A")) })
		grad.Parent = gui.title
		gui.stroke = Instance.new("UIStroke")
		gui.stroke.Thickness, gui.stroke.Color = 5, hex("2A0A04")
		gui.stroke.Parent = gui.title
		gui.sub = frame({ BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0.24), Text = "", TextScaled = true, Font = Enum.Font.GothamBlack, TextColor3 = hex("FFD9A0"), ZIndex = 4 }, gui.box)
		gui.line = frame({ BackgroundColor3 = hex("FFC23A"), AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(0.5, 1.02), Size = UDim2.new(0, 0, 0, 5), ZIndex = 4 }, gui.box)
		gui.white = frame({ BackgroundColor3 = WHITE, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 6 }, g)
		local skip = Instance.new("TextButton")
		skip.AnchorPoint, skip.Position, skip.Size = Vector2.new(1, 0), UDim2.new(1, -24, 0, 24), UDim2.fromOffset(132, 52)
		skip.BackgroundColor3, skip.BackgroundTransparency, skip.TextColor3 = BLACK, 0.35, WHITE
		skip.Font, skip.TextSize, skip.Text, skip.ZIndex = Enum.Font.FredokaOne, 24, "SKIP  »", 8
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 14)
		c.Parent = skip
		local st = Instance.new("UIStroke")
		st.Thickness, st.Color, st.ApplyStrokeMode = 2, WHITE, Enum.ApplyStrokeMode.Border
		st.Parent = skip
		skip.Parent = g
		skip.Activated:Connect(function()
			Scene.skip()
		end)
		gui.skip = skip
		g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	end

	-- o: hero, look, i (номер скилла), wind (от нажатия до удара), onEnd
	function Scene.play(o)
		if now then
			Scene.stop()
		end
		if not stage then
			build()
		end
		screen()
		local cam = workspace.CurrentCamera
		local sk = o.hero.skills[o.i]
		local rig = Rig.new(o.look or o.hero.look, Heroes.Elements[o.hero.element], 1)
		rig.model.Parent = stage
		stage.Parent = workspace
		local mark = Instance.new("Highlight")
		mark.FillColor, mark.OutlineColor, mark.FillTransparency, mark.OutlineTransparency = BLACK, BLACK, 0, 0
		mark.Adornee, mark.Parent = rig.model, rig.model
		local ch = Players.LocalPlayer.Character
		local root = ch and ch:FindFirstChild("HumanoidRootPart")
		now = {
			rig = rig, hero = o.hero, i = o.i, kind = sk.kind, wind = o.wind, t = 0, onEnd = o.onEnd, mark = mark,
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
		gui.title.Text, gui.sub.Text = sk.name:upper(), (o.hero.id .. "  •  " .. o.hero.title):upper()
		gui.g.Enabled = true
		for _, w in walls do
			w.Color = WHITE
		end
		Scene.pose(0)
		Fx.blade(rig, sk.kind, now.shapes, o.wind, o.hero.id, "w" .. o.i, false)
	end

	function Scene.stop()
		local n = now
		if not n then
			return
		end
		now, Scene.active = nil, false
		n.rig:destroy() -- вместе с моделью уходит и подсветка силуэта
		stage.Parent = nil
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
			Scene.stop()
		end
	end

	-- камера: место, куда смотрит, угол обзора. w: момент удара. Герой стоит лицом к -Z
	local function shot(t, w)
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

	function Scene.pose(dt)
		local n = now
		local cfs = n.rig:step(dt, CFrame.lookAt(FLOOR, FLOOR + V(0, 0, -1)), 0)
		workspace:BulkMoveTo(n.rig.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end

	function Scene.step(dt)
		local n = now
		if not n then
			return
		end
		n.t += dt
		local t, w = n.t, n.wind
		if t >= w + TAIL then
			return Scene.stop()
		end
		Scene.pose(dt)
		if not n.lit and t >= FLASH then
			n.lit = true
			n.mark.Enabled = false
			for _, q in walls do
				q.Color = hex("050304")
			end
		end
		if not n.hit and t >= w then
			n.hit = true
			Fx.burst(n.shapes, Heroes.Elements[n.hero.element], n.kind, n.hero.id, "s" .. n.i, true)
		end
		local eye, at, fov = shot(t, w)
		local cam = workspace.CurrentCamera
		if cam.CameraType ~= Enum.CameraType.Scriptable then
			cam.CameraType = Enum.CameraType.Scriptable
		end
		cam.CFrame = CFrame.lookAt(eye, at)
		Fx.fov.scene = fov - 70

		-- экран
		local bars = ss(0.1, 0.4, t) * (1 - ss(w + TAIL - 0.2, w + TAIL, t))
		for _, b in gui.bars do
			b.Size = UDim2.fromScale(1, 0.11 * bars)
		end
		local white = math.max(1 - ss(0, 0.12, t), 0.75 * (1 - ss(0, 0.1, math.abs(t - FLASH))), t >= w and 1 - ss(w + 0.04, w + 0.24, t) or 0, ss(w + TAIL - 0.16, w + TAIL, t))
		gui.white.BackgroundTransparency = 1 - white
		-- название влетает большим и вбивается на место
		local a, z = w * 0.42, w * 0.86
		local on = t > a and t < z
		gui.box.Visible = on
		if on then
			local k = math.clamp((t - a) / 0.16, 0, 1)
			gui.scale.Scale = (1 + 2.2 * (1 - k) ^ 2) * (1 + 0.05 * (t - a))
			gui.box.Rotation = -4 + 7 * (1 - k)
			local gone = math.max(1 - k, ss(z - 0.15, z, t))
			gui.title.TextTransparency, gui.stroke.Transparency, gui.sub.TextTransparency = gone, gone, gone
			gui.line.BackgroundTransparency = gone
			gui.line.Size = UDim2.new(0.8 * ss(a + 0.12, a + 0.4, t), 0, 0, 5)
			if k == 1 and not n.slam then
				n.slam = true
				Fx.addShake(0.45)
			end
		end
	end
	-- длина всей сцены
	function Scene.length(wind)
		return wind + TAIL
	end
	Scene.FLOOR = FLOOR
	return Scene
end
