-- Таблички островов: арка над входом на мостик, лицом к площади. Стоят всегда, меняется только хозяин.
-- Зелёную подсветку "YOUR ISLAND" рисует клиент, и только на своей табличке.
local Players = game:GetService("Players")
local Signs = { list = {} }

local M = Enum.Material

-- cf: точка на земле у входа на мостик, -Z смотрит на площадь
function Signs.build(parent, slot, cf)
	local f = Instance.new("Folder")
	f.Name = "Sign" .. slot
	local function add(name, size, at, color, mat, solid)
		local p = Instance.new("Part")
		p.Name = name
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, solid == true, false, false
		p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
		p.Size, p.CFrame = size, cf * at
		p.Color, p.Material = Color3.fromHex(color), mat
		p.Parent = f
		return p
	end
	local V, CF = Vector3.new, CFrame.new
	local y, w, h = 13.6, 16, 5.6
	for _, s in { -1, 1 } do
		add("Post", V(0.9, 16.6, 0.9), CF(s * 7.4, 8.3, 0.3), "5A3A1E", M.Wood, true)
		add("Frame", V(0.6, h + 1.2, 1), CF(s * (w / 2 + 0.1), y, 0), "8B5E3C", M.Wood)
		add("Frame", V(w + 0.8, 0.6, 1), CF(0, y + s * (h / 2 + 0.3), 0), "8B5E3C", M.Wood)
		add("Glow", V(w - 0.6, 0.18, 0.2), CF(0, y + s * (h / 2 - 0.12), -0.42), "FFD98A", M.Neon)
		add("Glow", V(0.18, h - 0.3, 0.2), CF(s * (w / 2 - 0.35), y, -0.42), "FFD98A", M.Neon)
		-- номер на боку: его видно, когда идёшь вдоль берега
		local side = add("Side", V(0.5, 3, 3), CF(s * (w / 2 + 0.75), y, 0), "3A2A1C", M.WoodPlanks)
		local g = Instance.new("SurfaceGui")
		g.Face = s > 0 and Enum.NormalId.Right or Enum.NormalId.Left
		g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.SurfaceGuiSizingMode.PixelsPerStud, 30, 0
		local t = Instance.new("TextLabel")
		t.Size, t.BackgroundTransparency, t.Font, t.TextScaled = UDim2.fromScale(1, 1), 1, Enum.Font.FredokaOne, true
		t.Text, t.TextColor3 = "#" .. slot, Color3.fromHex("FFE7A0")
		t.Parent = g
		g.Parent = side
	end
	local board = add("Board", V(w, h, 0.6), CF(0, y, 0), "3A2A1C", M.WoodPlanks)
	local light = Instance.new("PointLight")
	light.Range, light.Brightness, light.Color = 14, 1, Color3.fromHex("FFD98A")
	light.Parent = board

	local g = Instance.new("SurfaceGui")
	g.Name = "Gui"
	g.Face = Enum.NormalId.Front
	g.SizingMode, g.PixelsPerStud, g.LightInfluence = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40, 0
	local function text(name, x, y0, sx, sy, color)
		local t = Instance.new("TextLabel")
		t.Name = name
		t.Position, t.Size = UDim2.fromScale(x, y0), UDim2.fromScale(sx, sy)
		t.BackgroundTransparency, t.Font, t.TextScaled = 1, Enum.Font.FredokaOne, true
		t.TextColor3, t.TextStrokeTransparency = Color3.fromHex(color), 0.5
		t.Parent = g
		return t
	end
	local face = Instance.new("ImageLabel")
	face.Name = "Avatar"
	face.Position, face.Size = UDim2.fromScale(0.05, 0.14), UDim2.fromScale(0.252, 0.72) -- квадрат: доска 16 на 5.6
	face.BackgroundColor3 = Color3.fromHex("F1DEB0")
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.18, 0)
	round.Parent = face
	face.Parent = g
	text("Title", 0.33, 0.16, 0.63, 0.42, "FFFFFF")
	text("Number", 0.33, 0.6, 0.63, 0.24, "FFD98A").Text = "Island #" .. slot
	g.Parent = board
	f.Parent = parent
	Signs.list[slot] = { folder = f, gui = g }
	Signs.set(slot, nil)
end

-- player = nil: остров свободен
function Signs.set(slot, player)
	local s = Signs.list[slot]
	if not s then
		return
	end
	s.owner = player
	s.folder:SetAttribute("Owner", player and player.UserId or 0)
	local face, title = s.gui:FindFirstChild("Avatar"), s.gui:FindFirstChild("Title")
	face.Image = ""
	face.Visible = player ~= nil
	title.Text = player and player.DisplayName .. "'s Island" or "Free Island"
	-- без хозяина нет аватарки, надписи встают по центру
	for _, t in { title, s.gui:FindFirstChild("Number") } do
		t.Position = UDim2.fromScale(player and 0.33 or 0.05, t.Position.Y.Scale)
		t.Size = UDim2.fromScale(player and 0.63 or 0.9, t.Size.Y.Scale)
	end
	if player then
		task.spawn(function()
			for try = 1, 3 do
				local ok, url = pcall(function()
					return Players:GetUserThumbnailAsync(player.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size180x180)
				end)
				-- пока картинка грузилась, хозяин мог уйти
				if s.owner ~= player then
					return
				end
				if ok and url then
					face.Image = url
					return
				end
				task.wait(try * 2)
			end
		end)
	end
end

return Signs
