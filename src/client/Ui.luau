-- Весь интерфейс. Собирается кодом.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local MarketplaceService = game:GetService("MarketplaceService")
local RunService = game:GetService("RunService")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Config = require(Shared.Config)
local Heroes = require(Shared.Heroes)
local Worlds = require(Shared.Worlds)
local Relics = require(Shared.Relics)
local Balance = require(Shared.Balance)
local Rig = require(Shared.Rig)
local Npcs = require(Shared.Npcs)
local Foes = require(Shared.Foes)
local Trinkets = require(Shared.Trinkets)
local Treasures = require(Shared.Treasures)
local Props = require(Shared.Props)
local Textures = require(Shared.Textures)
local fmt = require(Shared.Fmt)
local Fx = require(script.Parent.Fx)
local Bars = require(script.Parent.Bars)

local Ui = { open = nil, busy = false, alerts = {} }
local player = Players.LocalPlayer
local send, state
local hex = Color3.fromHex
local P = {
	bg = hex("1B1730"), card = hex("2B2548"), card2 = hex("3A3260"), line = hex("0D0A1A"), text = hex("FFFFFF"), dim = hex("B9B2DA"),
	yellow = hex("FFC83D"), green = hex("4BD15F"), red = hex("FF4D5E"), blue = hex("3E9BFF"), purple = hex("9A5CFF"), orange = hex("FF8A3D"),
}
Ui.P = P

local function make(class, props, kids)
	local i = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	if i:IsA("GuiObject") then
		i.BorderSizePixel = 0
	end
	for k, v in props do
		i[k] = v
	end
	for _, kid in kids or {} do
		kid.Parent = i
	end
	i.Parent = parent
	return i
end
local function corner(r)
	return make("UICorner", { CornerRadius = UDim.new(0, r) })
end
local function stroke(th, color, border)
	return make("UIStroke", { Thickness = th, Color = color or P.line, ApplyStrokeMode = border and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual })
end
local function off(x, y)
	return UDim2.fromOffset(x, y)
end

local function label(parent, text, size, pos, box, color, align)
	return make("TextLabel", {
		Parent = parent, Text = text, TextSize = size, Position = pos, Size = box, BackgroundTransparency = 1, Font = Enum.Font.FredokaOne,
		TextColor3 = color or P.text, TextXAlignment = align or Enum.TextXAlignment.Left, TextWrapped = true,
	}, { stroke(2) })
end
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local function button(parent, text, color, pos, box, size, cb)
	local b = make("TextButton", {
		Parent = parent, Text = text, TextSize = size or 22, Position = pos, Size = box, BackgroundColor3 = color, Font = Enum.Font.FredokaOne,
		TextColor3 = P.text, AutoButtonColor = true, TextWrapped = true,
	}, { corner(12), stroke(2), make("UIStroke", { Thickness = 3, Color = P.line, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	b.Activated:Connect(function()
		Fx.sound("ui")
		cb(b)
	end)
	return b
end

local function setBtn(b, text, color, on)
	b.Text = text
	b.BackgroundColor3 = on and color or P.card2
	b.TextColor3 = on and P.text or P.dim
end

local spinning = {} -- живые портреты
-- ЖИВЫЕ ИКОНКИ (пока листы картинок не загружены). Модель строится, только когда иконку видно, и не больше нескольких за кадр: кузница открывается без рывка.
-- Меню перерисовали: готовые иконки не выбрасываем, а кладём в запас
local waiting, spare = {}, {}
local function clear(f)
	for v in spinning do
		if v:IsDescendantOf(f) then
			spinning[v] = nil
		end
	end
	for _, v in f:GetDescendants() do
		local key = v:IsA("ViewportFrame") and v:GetAttribute("icon")
		if key and v:GetAttribute("ready") then
			v.Parent = nil
			spare[key] = spare[key] or {}
			table.insert(spare[key], v)
		end
	end
	for _, c in f:GetChildren() do
		if c:IsA("GuiObject") then
			c:Destroy()
		end
	end
end

-- картинка героя
local function portrait(parent, id, pos, box, opts)
	opts = opts or {}
	local hero = Heroes.ById[id]
	local dark = opts.dark
	local v = make("ViewportFrame", {
		Parent = parent, Position = pos, Size = box, BackgroundTransparency = 1,
		Ambient = dark and Color3.new() or Color3.fromRGB(190, 190, 205), LightColor = dark and Color3.new() or Color3.fromRGB(255, 250, 235),
		LightDirection = Vector3.new(-0.6, -1, 1),
	})
	if dark then
		v.ImageColor3 = Color3.new(0, 0, 0)
		v.ImageTransparency = 0.35
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 30
	cam.CFrame = opts.bust and CFrame.lookAt(Vector3.new(2.2, 5.2, -8.2), Vector3.new(0, 4.5, 0)) or CFrame.lookAt(Vector3.new(3.4, 4.6, -13), Vector3.new(0, 3.3, 0))
	if hero.size then
		-- великан с длинным оружием: отъезжаем, чтобы клинок влез, и он всё равно крупнее других
		cam.CFrame = opts.bust and CFrame.lookAt(Vector3.new(2.6, 5.4, -9.6), Vector3.new(0, 4.3, 0)) or CFrame.lookAt(Vector3.new(4, 5.4, -15.4), Vector3.new(0.7, 4.1, 0))
	end
	cam.Parent = v
	v.CurrentCamera = cam
	local look = hero.look
	if opts.loot and opts.loot ~= "" then
		look = table.clone(look)
		look.loot = opts.loot:split(",")
	end
	local rig = Rig.new(look, Heroes.Elements[hero.element], 1)
	rig.model.Parent = v
	local function pose(dt)
		local cfs = rig:step(dt, CFrame.new(), 0)
		for i, p in rig.parts do
			p.CFrame = cfs[i]
		end
	end
	if opts.enter then
		rig:show("enter")
	end
	pose(0)
	if opts.live then
		spinning[v] = pose
	end
	return v, rig
end

local touch = UserInputService.TouchEnabled and not UserInputService.MouseEnabled
-- ИКОНКА руды ("ores", номер руды), именной реликвии ("relics", герой) или обычной ("gear", номер реликвии). Лист картинок загружен: берём его, иначе показываем саму модель
local function icon(parent, sheet, id, pos, box, dark)
	local col, row
	if sheet == "loot" then
		local t = Treasures.ById[id]
		local n = table.find(Treasures.List, t) or #Treasures.List + 1 + (table.find(Treasures.Evo, t) or 0) -- за вещами осколок, за ним вещи для эволюции
		col, row = (n - 1) % 5 + 1, (n - 1) // 5 + 1
	elseif sheet == "ores" then
		col, row = Worlds.Ores[id].tier, Worlds.Ores[id].world
	elseif sheet == "gear" then
		col, row = Relics.ById[id].world, table.find(Relics.Slots, Relics.ById[id].slot)
	else
		local i = Heroes.ById[id].index - 1
		col, row = i % 5 + 1, i // 5 + 1
	end
	local image, at, size = Textures.icon(sheet, col, row)
	if image then
		return make("ImageLabel", { Parent = parent, Position = pos, Size = box, BackgroundTransparency = 1, Image = image, ImageRectOffset = at, ImageRectSize = size, ImageColor3 = dark and Color3.new() or Color3.new(1, 1, 1), ImageTransparency = dark and 0.4 or 0 })
	end
	local small = sheet == "ores" and box.X.Offset <= 40 -- мелкой картинке хватает главных деталей
	local max = small and (touch and 7 or 10) or sheet == "ores" and Trinkets.Phone + 4 or touch and Trinkets.PhoneRelic or nil
	local key = sheet .. id .. (max or "") .. (dark and "dark" or "")
	local old = spare[key] and table.remove(spare[key])
	if old then
		old.Position, old.Size, old.Parent = pos, box, parent
		return old
	end
	local v = make("ViewportFrame", {
		Name = sheet .. ":" .. id, Parent = parent, Position = pos, Size = box, BackgroundTransparency = 1, Ambient = dark and Color3.new() or Color3.fromRGB(170, 170, 185),
		LightColor = dark and Color3.new() or Color3.fromRGB(255, 250, 235), LightDirection = Vector3.new(-0.5, -1, -0.8),
		ImageColor3 = dark and Color3.new() or Color3.new(1, 1, 1), ImageTransparency = dark and 0.4 or 0,
	})
	local cam = Instance.new("Camera")
	cam.FieldOfView = 12
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0, 31), Vector3.zero)
	cam.Parent = v
	v.CurrentCamera = cam
	local list = sheet == "loot" and Trinkets.treasure(id) or sheet == "ores" and Trinkets.ore(id, Worlds.Ores[id].color) or Trinkets.relic(id)
	v:SetAttribute("icon", key)
	table.insert(waiting, { v = v, build = function()
		Trinkets.build(v, list, CFrame.Angles(sheet == "ores" and 0.12 or 0.18, sheet == "ores" and -0.2 or -0.35, 0), 1, max)
		v:SetAttribute("ready", true)
	end })
	return v
end
-- видно ли иконку: она внутри окна прокрутки (или вне его, тогда видно всегда)
local function onScreen(v)
	local f = v:FindFirstAncestorOfClass("ScrollingFrame")
	if not f then
		return true
	end
	local y, h = v.AbsolutePosition.Y - f.AbsolutePosition.Y, f.AbsoluteSize.Y
	return y > -v.AbsoluteSize.Y - 60 and y < h + 60
end
local function iconStep()
	local left = touch and 3 or 8
	for i = #waiting, 1, -1 do
		local w = waiting[i]
		if not w.v:IsDescendantOf(game) then
			table.remove(waiting, i)
		elseif left > 0 and onScreen(w.v) then
			left -= 1
			table.remove(waiting, i)
			w.build()
		end
	end
end

-------------------------------------------------------------------------------
local gui = make("ScreenGui", { Name = "DigUi", ResetOnSpawn = false, IgnoreGuiInset = true, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 5 })
local scale = make("UIScale", {})
local root = make("Frame", { Parent = gui, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1) }, { scale })

local function rescale()
	local cam = workspace.CurrentCamera
	local s = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local k = math.clamp(math.min(s.X / 1180, s.Y / 690), 0.45, 1.7)
	scale.Scale = k
	root.Size = UDim2.fromScale(1 / k, 1 / k)
end

-------------------------------------------------------------------------------
-- Верх: глубина
local top = make("Frame", { Parent = root, Position = UDim2.new(0.5, 0, 0, 10), AnchorPoint = Vector2.new(0.5, 0), Size = off(460, 62), BackgroundColor3 = P.bg, BackgroundTransparency = 0.1 }, { corner(16), stroke(3, nil, true) })
local topWorld = label(top, "", 22, off(16, 6), off(260, 26))
local topDepth = label(top, "", 24, off(250, 5), off(194, 28), P.yellow, RIGHT)
local barBack = make("Frame", { Parent = top, Position = off(16, 38), Size = off(428, 14), BackgroundColor3 = P.line, ClipsDescendants = true }, { corner(7) })
local barFill = make("Frame", { Parent = barBack, Size = UDim2.fromScale(0, 1), BackgroundColor3 = P.yellow, ZIndex = 2 }, { corner(7) })
local goal = label(root, "", 22, UDim2.new(0.5, 0, 0, 80), off(700, 28), P.text, CENTER)
goal.AnchorPoint = Vector2.new(0.5, 0)

-- Слева: монеты и меню
local left = make("Frame", { Parent = root, Position = UDim2.new(0, 14, 0.5, -40), AnchorPoint = Vector2.new(0, 0.5), Size = off(196, 300), BackgroundTransparency = 1 })
local coinBox = make("Frame", { Parent = left, Size = off(188, 46), BackgroundColor3 = P.bg, BackgroundTransparency = 0.1 }, { corner(14), stroke(3, nil, true) })
label(coinBox, "💰", 26, off(10, 0), off(34, 46))
local coinText = label(coinBox, "0", 26, off(50, 0), off(132, 46), P.yellow)
local powerBox = make("Frame", { Parent = left, Position = off(0, 54), Size = off(188, 40), BackgroundColor3 = P.bg, BackgroundTransparency = 0.1 }, { corner(14), stroke(3, nil, true) })
label(powerBox, "💪", 22, off(11, 0), off(34, 40))
local powerText = label(powerBox, "0", 22, off(50, 0), off(132, 40), hex("FF9A7A"))

local badges = {}
local function menuButton(i, icon, text, color, name)
	local b = button(left, "", color, off(((i - 1) % 2) * 98, 106 + math.floor((i - 1) / 2) * 92), off(90, 84), 18, function()
		Ui.toggle(name)
	end)
	label(b, icon, 36, off(0, 6), off(90, 44), nil, CENTER)
	label(b, text, 18, off(0, 54), off(90, 24), nil, CENTER)
	local dot = make("TextLabel", { Parent = b, Position = off(70, -8), Size = off(28, 28), BackgroundColor3 = P.red, Text = "!", Font = Enum.Font.FredokaOne, TextSize = 20, TextColor3 = P.text, Visible = false }, { corner(14), stroke(2, nil, true) })
	badges[name] = dot
end
menuButton(1, "🦸", "Heroes", P.blue, "heroes")
menuButton(2, "🛒", "Shop", P.purple, "shop")
menuButton(3, "👑", "Loot", hex("C2142E"), "loot")
-- активные зелья рядом с кнопками
local boostText = label(left, "", 20, off(102, 198), off(92, 84), P.green)
local boostAt = 0 -- когда пришло состояние: от него считаем оставшееся время

-- Снизу: скиллы
local bar = make("Frame", { Parent = root, BackgroundTransparency = 1, AnchorPoint = touch and Vector2.new(1, 1) or Vector2.new(0.5, 1), Position = touch and UDim2.new(1, -170, 1, -16) or UDim2.new(0.5, 0, 1, -16), Size = off(touch and 330 or 440, 96) })
local skillBtns = {}
local KEYS = { "Q", "E", "R", "F", "G" }
local function skillButton(i, x)
	local b = button(bar, "", P.card, off(x, 0), off(104, 96), 18, function()
		Ui.onSkill(i)
	end)
	b.ClipsDescendants = false
	local cool = make("Frame", { Parent = b, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = P.line, BackgroundTransparency = 0.35, ZIndex = 3 }, { corner(12) })
	local key = label(b, KEYS[i], 30, off(0, 8), off(104, 36), P.yellow, CENTER)
	key.ZIndex = 4
	local name = label(b, "", 16, off(4, 46), off(96, 44), nil, CENTER)
	name.ZIndex = 4
	-- замок: пока герой обезоружен или оглушён, кнопка закрыта
	local lock = make("TextLabel", { Parent = b, Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("141B2E"), BackgroundTransparency = 0.25, Text = "🔒", TextSize = 46, Font = Enum.Font.FredokaOne, TextColor3 = P.text, ZIndex = 6, Visible = false }, { corner(12) })
	skillBtns[i] = { b = b, cool = cool, name = name, key = key, lock = lock }
end
skillButton(1, 0)
skillButton(2, 112)
skillButton(3, 224)
skillButton(4, 336)
skillButton(5, 448) -- пробуждение
if touch then
	local fifth = skillBtns[5].b
	fifth.Position = off(0, -104) -- на телефоне в ряд не влезет: стоит над первой
end
-- ЗНАЧОК ПАССИВКИ слева от скиллов: картинка именной реликвии и её счёт. Виден, только если реликвия выкована
local charm = make("Frame", { Parent = bar, Position = off(-84, 12), Size = off(74, 84), BackgroundColor3 = P.bg, BackgroundTransparency = 0.1, Visible = false }, { corner(14) })
local charmStroke = stroke(3, nil, true)
charmStroke.Parent = charm
local charmText = label(charm, "", 16, off(0, 60), off(74, 22), P.text, CENTER)
local charmPic, charmId, charmFrom, charmTill
local function charmSet(text, hot)
	charmText.Text = text
	charmText.TextColor3 = hot and P.yellow or P.text
	charm.BackgroundColor3 = hot and Relics.Sig[charmId].color:Lerp(P.bg, 0.45) or P.bg
end
-- что писать, когда ничего не происходит
local REST = { Bozzo = "0 / 5", Tazo = "+0%", Skarn = "0 / 4", Tilda = "READY", Bramble = "seeds 0", Rukko = "cold", Selka = "READY", Hodrek = "no cracks", Tolm = "0 / 10", Neva = "0 / 3" }
local function charmRest()
	local v = Relics.Sig[charmId].v[math.clamp(state.heroes[charmId].sig or 1, 1, Relics.SigMax)]
	charmFrom, charmTill = nil, nil
	charmSet(REST[charmId] or v .. "%", REST[charmId] == "READY")
end
local function charmShow(id, level)
	charm.Visible = level > 0 and Relics.Sig[id] ~= nil
	if not charm.Visible or charmId == id then
		return
	end
	charmId = id
	charmStroke.Color = Relics.Sig[id].color
	if charmPic then
		charmPic:Destroy()
	end
	charmPic = icon(charm, "relics", id, off(9, 3), off(56, 56))
	charmRest()
end
-- событие от сервера: счёт ударов, разгон, перезарядка
function Ui.charm(ev, n)
	if not charm.Visible or not charmId then
		return
	end
	if ev == "count" then
		charmSet(n .. " / 5", n == 5)
	elseif ev == "verse" then
		charmSet(n .. " / 4", n == 4)
	elseif ev == "hunger" then
		charmSet(n .. " / 10", n >= 7)
	elseif ev == "chill" then
		charmSet(n .. " / 3", n == 3)
	elseif ev == "flow" then
		charmSet("+" .. n .. "%", n >= 20)
		charmFrom, charmTill = "flow", os.clock() + 1.5
	elseif ev == "seeds" then
		-- семена не пропадают, пока игрок в игре: помним счёт и для смены героя
		REST.Bramble = "seeds " .. n
		if charmId == "Bramble" then
			charmSet(REST.Bramble, n >= 5)
		end
	elseif ev == "cracks" then
		charmSet(n[1] == 0 and REST.Hodrek or n[1] .. (n[1] == 1 and " crack" or " cracks"), n[1] > 0)
		charmFrom, charmTill = n[1] > 0 and "cracks" or nil, os.clock() + n[2]
	elseif ev == "wait" or ev == "hot" or ev == "awake" then
		charmFrom, charmTill = ev, os.clock() + n
	end
end
local function charmStep()
	if charmFrom and charm.Visible then
		local left = charmTill - os.clock()
		if left <= 0 then
			charmRest()
		elseif charmFrom == "hot" then
			charmSet("HOT " .. math.ceil(left), true)
		elseif charmFrom == "awake" then
			charmSet("AWAKE " .. math.ceil(left), true)
		elseif charmFrom == "wait" then
			charmSet(math.ceil(left) .. " s", false)
		end
	end
end

local autoBtn = button(bar, "AUTO\nOFF", P.card, off(224, 0), off(98, 96), 20, function()
	Ui.onAuto()
end)
local upBtn = button(bar, "⬆️\nSurface", P.card, touch and off(224, -84) or off(330, 0), touch and off(98, 76) or off(98, 96), 20, function()
	send("lift", 0)
end)
-- третья и четвёртая кнопки есть только у героев с тремя и четырьмя скиллами: остальные кнопки сдвигаются
local barN
local function layoutBar(n)
	if barN == n then
		return
	end
	barN = n
	local x = (touch and math.min(n, 4) or n) * 112
	skillBtns[3].b.Visible, skillBtns[4].b.Visible, skillBtns[5].b.Visible = n > 2, n > 3, n > 4
	bar.Size = off(x + (touch and 106 or 216), 96)
	autoBtn.Position = off(x, 0)
	upBtn.Position = touch and off(x, -84) or off(x + 106, 0)
end
layoutBar(2)
-- ВОЛИ мировых боссов: ряд кнопок справа внизу (на телефоне над скиллами). Видны только надетые. Внутри знак, клавиша, перезарядка и сколько ещё действует
local WILL = touch and 68 or 76
local willBar = make("Frame", { Parent = root, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = touch and UDim2.new(1, -296, 1, -120) or UDim2.new(1, -14, 1, -16), Size = off(WILL * 3 + 12, WILL) })
local willBtns = {}
for _, t in Treasures.Buttons do
	local b = make("TextButton", { Parent = willBar, Text = "", Size = off(WILL, WILL), BackgroundColor3 = t.color:Lerp(P.bg, 0.72), AutoButtonColor = true, Visible = false }, { corner(16) })
	local rim = stroke(3, t.color, true)
	rim.Parent = b
	b.Activated:Connect(function()
		Ui.onWill(t.id)
	end)
	local cool = make("Frame", { Parent = b, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = P.line, BackgroundTransparency = 0.25, ZIndex = 3 }, { corner(16) })
	local key = label(b, touch and "" or t.key, 20, off(6, 2), off(24, 22), P.yellow)
	key.ZIndex = 5
	local count = label(b, "", 26, off(0, 0), UDim2.fromScale(1, 1), P.text, CENTER)
	count.ZIndex = 5
	willBtns[t.id] = { btn = b, rim = rim, cool = cool, count = count, color = t.color, lit = t.lit, ready = 0, cd = 1, till = 0, time = 1 }
end
-- какие воли надеты: кнопки встают в ряд справа налево
local function willShow()
	local x = 0
	for i = #Treasures.Buttons, 1, -1 do
		local t = Treasures.Buttons[i]
		local o = willBtns[t.id]
		local on = state.worn ~= nil and Treasures.ready(state, t)
		o.btn.Visible = on
		if on then
			if not o.pic then
				o.pic = icon(o.btn, "loot", t.hero and "shard" or t.id, off(8, 8), off(WILL - 16, WILL - 16))
			end
			o.btn.Position = off((WILL + 6) * 2 - x, 0)
			x += WILL + 6
		end
	end
end
-- воля включена: cd секунд перезарядки, time секунд действует (0: сразу)
function Ui.willCd(id, cd, time)
	local o = willBtns[id]
	if o then
		local now = os.clock()
		o.ready, o.cd, o.till, o.time, o.left = now + cd, cd, now + time, math.max(time, 0.01), nil
	end
end
function Ui.willReady(id)
	return os.clock() >= willBtns[id].ready
end
-- кончилась раньше срока; left: сколько промахов осталось у Seer's Will
function Ui.willLeft(id, left)
	local o = willBtns[id]
	if left then
		o.left = left
	else
		o.till = 0
	end
end
local function willStep()
	local now = os.clock()
	for _, o in willBtns do
		if o.btn.Visible then
			local on, wait = o.till > now, math.max(0, o.ready - now)
			o.cool.Size = UDim2.fromScale(1, on and 0 or math.clamp(wait / o.cd, 0, 1))
			o.rim.Color = on and o.lit or o.color
			o.rim.Thickness = on and 5 + math.sin(now * 9) or 3
			local text = on and (o.left and "x" .. o.left or tostring(math.ceil(o.till - now))) or wait > 0 and tostring(math.ceil(wait)) or ""
			if o.count.Text ~= text then
				o.count.Text, o.count.TextColor3 = text, on and o.lit or P.text
			end
		end
	end
end

local hitBtn
if touch then
	hitBtn = make("TextButton", { Parent = root, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -186, 1, -206), Size = off(112, 112), BackgroundColor3 = P.red, Text = "👊", TextSize = 54, Font = Enum.Font.FredokaOne }, { corner(56), stroke(4, nil, true) })
end
Ui.hitButton = hitBtn

-- Лента добычи справа
local feed = make("Frame", { Parent = root, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.4, 0), Size = off(260, 240), BackgroundTransparency = 1 }, {
	make("UIListLayout", { VerticalAlignment = Enum.VerticalAlignment.Bottom, HorizontalAlignment = Enum.HorizontalAlignment.Right, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local feedN, feedLines = 0, {}
function Ui.loot(id, text, color, n)
	local l = feedLines[id]
	feedN += 1
	if l and l.o.Parent then
		l.n += n
	else
		-- у руды справа её картинка
		local ore = Worlds.Ores[id]
		local row = make("Frame", { Parent = feed, Size = off(260, ore and 36 or 26), BackgroundTransparency = 1 })
		local o = label(row, "", 22, off(0, 0), UDim2.new(1, ore and -40 or 0, 1, 0), color, RIGHT)
		if ore then
			icon(row, "ores", id, UDim2.new(1, -36, 0, 0), off(36, 36))
		end
		l = { n = n, o = o, row = row }
		feedLines[id] = l
	end
	l.row.LayoutOrder = feedN
	l.o.Text = "+" .. fmt(l.n) .. " " .. text
	l.t = os.clock()
	local mine = l
	task.delay(2.2, function()
		if os.clock() - mine.t > 2.1 then
			mine.row:Destroy()
			if feedLines[id] == mine then
				feedLines[id] = nil
			end
		end
	end)
end

local toastBox = label(root, "", 30, UDim2.new(0.5, 0, 0.66, 0), off(800, 80), P.text, CENTER)
toastBox.AnchorPoint = Vector2.new(0.5, 0.5)
local toastId = 0
function Ui.toast(text, color)
	toastId += 1
	local id = toastId
	toastBox.Text = text
	toastBox.TextColor3 = color == "bad" and P.red or color == "good" and P.green or typeof(color) == "Color3" and color or P.text
	toastBox.TextTransparency = 0
	task.delay(2.4, function()
		if id == toastId then
			toastBox.Text = ""
		end
	end)
end

-------------------------------------------------------------------------------
-- Окна
local panels = {}
local function panel(name, title, color)
	local f = make("Frame", { Parent = root, Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.52), Size = off(860, 520), BackgroundColor3 = P.bg, Visible = false, ZIndex = 10, Active = true }, { corner(20), stroke(4, nil, true) })
	local head = make("Frame", { Parent = f, Size = UDim2.new(1, 0, 0, 58), BackgroundColor3 = color }, { corner(20) })
	make("Frame", { Parent = head, Position = UDim2.new(0, 0, 1, -20), Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = color })
	label(head, title, 32, off(22, 0), off(600, 58))
	button(f, "X", P.red, UDim2.new(1, -54, 0, 8), off(44, 42), 24, function()
		Ui.toggle(nil)
	end)
	local body = make("Frame", { Parent = f, Position = off(16, 70), Size = off(828, 436), BackgroundTransparency = 1 })
	panels[name] = { f = f, body = body }
	return body
end
local function scroller(parent, pos, box, cell, pad)
	return make("ScrollingFrame", { Parent = parent, Position = pos, Size = box, BackgroundTransparency = 1, ScrollBarThickness = 8, ScrollBarImageColor3 = P.dim, CanvasSize = off(0, 0), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y }, {
		make("UIGridLayout", { CellSize = cell, CellPadding = pad or off(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		make("UIPadding", { PaddingTop = UDim.new(0, 4), PaddingLeft = UDim.new(0, 4), PaddingBottom = UDim.new(0, 6) }),
	})
end

function Ui.toggle(name)
	if Ui.open == name then
		name = nil
	end
	Ui.open = name
	if not name then
		Ui.npcPart = nil
	end
	for n, p in panels do
		p.f.Visible = n == name
	end
	goal.Visible = name == nil
	bar.Visible = name == nil
	willBar.Visible = name == nil
	if hitBtn then
		hitBtn.Visible = name == nil
	end
	Ui.render()
end

-- окно открыл NPC: оно закроется, если отойти от part
function Ui.openNpc(name, part)
	if Ui.busy then
		return
	end
	if Ui.open ~= name then
		Ui.toggle(name)
	end
	Ui.npcPart = part
end

-- ГЕРОИ
local hBody = panel("heroes", "🦸 HEROES", P.blue)
local hGrid = scroller(hBody, off(0, 0), off(476, 376), off(106, 128))
local hLoot = button(hBody, "👑 TREASURES", hex("C2142E"), off(4, 384), off(464, 48), 20, function()
	Ui.toggle("loot")
end)
local hInfo = make("Frame", { Parent = hBody, Position = off(486, 0), Size = off(342, 436), BackgroundColor3 = P.card }, { corner(16) })
local picked, hSig, infoSig
local entered -- чей выход уже показали: окно перерисовывается часто, а герой выходит один раз

local Evolve = require(script.Parent.Evolve)(Ui, { make = make, label = label, button = button, setBtn = setBtn, portrait = portrait, icon = icon, corner = corner, stroke = stroke, off = off, P = P, Fx = Fx })
local function drawHeroGrid()
	local sig = state.equipped .. (picked or "") .. Evolve.sig(state)
	for _, h in Heroes.List do
		local e = state.heroes[h.id]
		sig ..= e and (e.l .. "," .. e.s) or "-"
	end
	if sig == hSig then
		return
	end
	hSig = sig
	clear(hGrid)
	for i, h in Heroes.List do
		local e = state.heroes[h.id]
		local rar = Heroes.rarity(h.id, e)
		local evo = h.evolve and e and e.evo
		if h.evolve and not evo then
			-- среди героев будущей редкости: он же под замком
			Evolve.card(hGrid, h, state, picked == Evolve.key(h.id), function()
				Fx.sound("ui")
				picked = Evolve.key(h.id)
				Ui.render()
			end)
		end
		local b = make("TextButton", { Parent = hGrid, Text = "", LayoutOrder = evo and Evolve.order(h) or i * 10, BackgroundColor3 = e and rar.color:Lerp(P.card, 0.55) or P.card, AutoButtonColor = true }, {
			corner(12), stroke(h.id == picked and 4 or 2, h.id == picked and P.yellow or rar.color, true),
		})
		portrait(b, h.id, off(3, 2), off(100, 92), { bust = true, dark = not e, loot = Evolve.outfit(h.id, e) })
		label(b, e and h.id or "???", 17, off(0, 88), off(106, 20), nil, CENTER)
		label(b, e and ("Lv " .. e.l .. (e.s > 0 and " ★" .. e.s or "")) or rar.name, 14, off(0, 106), off(106, 18), e and P.yellow or rar.color, CENTER)
		if h.id == state.equipped then
			label(b, "✅", 20, off(78, 2), off(26, 24))
		end
		b.Activated:Connect(function()
			Fx.sound("ui")
			picked = h.id
			Ui.render()
		end)
	end
end

local function drawHeroInfo()
	local outfit = Treasures.outfit(state)
	local up = Evolve.of(picked)
	if up then
		local sig = picked .. outfit .. math.floor(state.coins) .. Evolve.sig(state) .. (state.heroes[up.id] and Balance.power(up.id, state.heroes[up.id], state.world) or "")
		if sig ~= infoSig then
			infoSig, entered = sig, nil
			clear(hInfo)
			Evolve.info(hInfo, up, state, send, outfit)
		end
		return
	end
	local h = Heroes.ById[picked]
	local e = state.heroes[picked]
	local old = Balance.heroOld(picked, state.world)
	local sig = (e and e.evo and "evo" or "") .. Evolve.sig(state) .. picked .. outfit .. state.equipped .. state.world .. "/" .. math.floor(state.coins) .. (e and e.l .. "/" .. e.s .. (e.r.atk or "") .. (e.r.hp or "") .. (e.r.skill or "") .. (e.r.luck or "") .. (e.sig or 0) .. (e.woke and "w" or "") .. (state.shards or 0) or "") .. (state.costume and state.costume[picked] and "c" or "")
	if sig == infoSig then
		return
	end
	infoSig = sig
	clear(hInfo)
	local rar = Heroes.rarity(h.id, e)
	portrait(hInfo, h.id, off(6, 4), off(136, 178), { dark = not e, live = e ~= nil, enter = e ~= nil and entered ~= h.id, loot = Evolve.outfit(h.id, e, outfit) })
	entered = e and h.id or entered
	label(hInfo, e and h.id or "???", 30, off(144, 10), off(194, 34))
	label(hInfo, rar.name, 20, off(144, 44), off(194, 24), rar.color)
	-- герой из прошлого мира: сразу видно, что здесь он слабый
	local weak = e ~= nil and old < 1
	label(hInfo, weak and "⚠ OLD WORLD: " .. math.floor(old * 100 + 0.5) .. "% POWER" or h.title, weak and 15 or 17, off(144, 68), off(194, 22), weak and P.red or P.dim)
	if not e then
		label(hInfo, "Find a " .. rar.name .. " dungeon underground and beat the boss to free this hero!", 22, off(20, 210), off(302, 120), P.dim, CENTER)
		return
	end
	label(hInfo, "💪 " .. fmt(Balance.power(h.id, e, state.world)), 22, off(144, 94), off(194, 26), hex("FF9A7A"))
	label(hInfo, "❤️ " .. fmt(Balance.maxHp(h.id, e, state.world) * (1 + Treasures.bonus(state, "hp"))), 20, off(144, 120), off(194, 24), P.red)
	label(hInfo, "Lv " .. e.l .. "/" .. Balance.levelCap(state.unlocked) .. "  " .. (string.rep("★", e.s) .. string.rep("☆", Config.MaxStars - e.s)), 18, off(144, 146), off(194, 24), P.yellow)
	-- мир 2: осколок пробуждает героя навсегда
	local V = Treasures.Shard
	if e.woke then
		local works = state.world == V.world
		local c = make("Frame", { Parent = hInfo, Position = off(8, 154), Size = off(132, 28), BackgroundColor3 = V.color:Lerp(P.bg, 0.25) }, { corner(9), stroke(2, V.lit, true) })
		label(c, works and "◆ AWAKENED" or "◆ ONLY IN WORLD 2", works and 16 or 12, off(0, 2), off(132, 24), V.lit, CENTER)
	elseif (state.shards or 0) > 0 then
		button(hInfo, "◆ AWAKEN  x" .. state.shards, V.color, off(8, 152), off(132, 32), 17, function()
			Ui.askAwaken(h.id)
		end)
	end
	for i, sk in h.skills do
		if #h.skills > 3 then
			if #h.skills > 4 then
				-- пять: два столбца, пробуждение отдельной строкой
				local shut = Heroes.sealed(h.id, e, i)
				label(hInfo, shut and "🔒 " .. KEYS[i] .. "  " .. sk.name .. ": evolve to open" or KEYS[i] .. "  " .. sk.name .. "  x" .. sk.mult, 13, off(12 + (i - 1) % 2 * 160, 181 + (i - 1) // 2 * 18), off(i == 5 and 310 or 158, 18), i == 5 and hex("FF6A72") or P.text)
				continue
			end
			-- четыре скилла: два столбца по два
			label(hInfo, KEYS[i] .. "  " .. sk.name .. "  x" .. sk.mult, 14, off(12 + (i - 1) % 2 * 160, i > 2 and 210 or 186), off(158, 20), P.text)
			continue
		end
		local three = #h.skills > 2
		label(hInfo, KEYS[i] .. "  " .. sk.name .. "  x" .. sk.mult, three and 15 or 17, off(16, three and 167 + i * 17 or 166 + i * 21), off(310, three and 17 or 21), P.text)
	end
	for i, slot in Relics.Slots do
		local r = e.r[slot] and Relics.ById[e.r[slot]]
		local b = button(hInfo, "", r and r.color:Lerp(P.card, 0.5) or P.bg, off(94 + (i - 1) * 60, 238), off(54, 78), 14, function()
			if r then
				send("unslot", h.id, slot)
			else
				Ui.toast("Visit the Relic Smith in the tavern to craft relics")
			end
		end)
		-- пустое место: тёмный силуэт первой реликвии этого вида
		icon(b, "gear", r and r.id or slot .. 1, off(5, 1), off(44, 42), r == nil)
		local k = r and Balance.relicOld(r.world, state.world) or 1 -- реликвия прошлого мира здесь слабее
		label(b, r and "+" .. math.floor(r.bonus * k + 0.5) .. "%" or "empty", r and r.bonus * k >= 100 and 13 or 15, off(0, 42), off(54, 20), r and (k < 1 and P.red or P.yellow) or P.dim, CENTER)
	end
	-- именная реликвия: крупнее остальных, нажатие рассказывает про пассивку
	local d, lv = Relics.Sig[h.id], e.sig or 0
	if d then
		local b = button(hInfo, "", lv > 0 and d.color:Lerp(P.card, 0.55) or P.bg, off(12, 238), off(76, 78), 14, function()
			Ui.toast(d.passive .. ": " .. Relics.sigText(h.id, lv) .. (lv == 0 and ". Forge it at the Relic Smith!" or ""), d.color)
		end)
		icon(b, "relics", h.id, off(12, 2), off(52, 52), lv == 0)
		label(b, lv > 0 and "Lv " .. lv or "forge", 15, off(0, 54), off(76, 20), lv > 0 and P.yellow or P.dim, CENTER)
	end
	-- десять делений до прорыва: каждый десятый уровень даёт рывок силы и скиллы чаще
	local L = Balance.Level
	for i = 1, L.every do
		make("Frame", { Parent = hInfo, Position = off(144 + (i - 1) * 18.5, 171), Size = off(16, 7), BorderSizePixel = 0,
			BackgroundColor3 = i <= e.l % L.every and P.yellow or i == L.every and P.orange or P.bg }, { corner(3) })
	end
	local cost = Balance.levelCost(h.id, e.l, e)
	local jump = (e.l + 1) % L.every == 0
	local maxed = e.l >= Balance.levelCap(state.unlocked)
	local can = state.coins >= cost and not maxed
	local b1 = button(hInfo, "", P.green, off(12, 326), off(154, 50), 18, function()
		send("level", h.id, 1)
	end)
	setBtn(b1, maxed and (state.unlocked < #Worlds.List and "MAX! Open\nthe next world" or "MAX LEVEL") or (jump and "⚡ BREAKTHROUGH" or "LEVEL UP") .. string.format("  +%d%%\n💰 ", (Balance.levelPower(e.l + 1) / Balance.levelPower(e.l) - 1) * 100 + 0.5) .. fmt(cost), jump and P.orange or P.green, can)
	local b2 = button(hInfo, "", P.green, off(174, 326), off(74, 50), 20, function()
		send("level", h.id, "max")
	end)
	setBtn(b2, "MAX", P.green, can)
	local b3 = button(hInfo, "", P.orange, off(256, 326), off(74, 50), 16, function()
		send("best", h.id)
	end)
	setBtn(b3, "BEST\nGEAR", P.orange, true)
	local on = state.equipped == h.id
	-- может эволюционировать: в нижнем ряду три кнопки вместо двух
	local evo = h.evolve ~= nil and not e.evo
	if evo then
		local go = Balance.evolveNeeds(state, h.id) == nil
		local b = button(hInfo, "", hex("D3122C"), off(120, 384), off(102, 44), 19, function()
			picked = Evolve.key(h.id)
			Ui.render()
		end)
		setBtn(b, go and "✨ EVOLVE" or "EVOLVE", hex("D3122C"), true)
	end
	local b4 = button(hInfo, "", P.blue, off(12, 384), off(evo and 102 or 154, 44), evo and 15 or 17, function()
		send("equip", h.id)
	end)
	setBtn(b4, on and "PLAYING NOW" or "PLAY AS\n" .. h.id:upper(), P.blue, not on)
	-- как выглядеть с этим героем: обычно свой скин Roblox, модель героя надевают по желанию
	local worn = state.costume and state.costume[h.id] == true
	local b5 = button(hInfo, "", P.purple, off(evo and 228 or 174, 384), off(evo and 102 or 156, 44), evo and 15 or 17, function()
		send("costume", h.id, not worn)
	end)
	setBtn(b5, worn and "TAKE OFF\nHERO LOOK" or "WEAR\nHERO LOOK", worn and P.orange or P.purple, true)
end

-- СОКРОВИЩА мировых боссов: сверху три воли, снизу вещи. Чего нет, видно силуэтом и с шансом
local tBody = panel("loot", "👑 TREASURES", hex("C2142E"))
local tSig
local function drawLoot()
	local sure = Balance.WB.Sure - (state.shardMiss or 0) -- через сколько побед осколок выпадет точно
	local sig = state.world .. ":" .. (state.shards or 0) .. ":" .. sure .. ":"
	for _, t in Treasures.List do
		sig ..= (state.loot[t.id] and "1" or "0") .. (state.worn[t.id] and "1" or "0")
	end
	if sig == tSig then
		return
	end
	tSig = sig
	clear(tBody)
	local odds = math.floor(Balance.WB.Drop * 100 + 0.5) .. "%"
	local function wearButton(c, t, pos, box)
		local on = state.worn[t.id] == true
		local b = button(c, "", P.green, pos, box, 17, function()
			send("treasure", t.id, not on)
		end)
		setBtn(b, on and "TAKE OFF" or "PUT ON", on and P.card2 or P.green, true)
	end
	for i, t in Treasures.Wills do
		local have = state.loot[t.id] == true
		local on = state.worn[t.id] == true
		local c = make("Frame", { Parent = tBody, Position = off((i - 1) * 278, 0), Size = off(270, 174), BackgroundColor3 = P.card:Lerp(t.color, have and 0.28 or 0.06) }, { corner(16), stroke(on and 5 or 3, on and P.yellow or t.color, true) })
		icon(c, "loot", t.id, off(6, 8), off(92, 92), not have)
		label(c, t.name, 23, off(102, 8), off(162, 28), have and t.lit or P.dim)
		label(c, t.text, 14, off(102, 36), off(162, 70), have and P.text or P.dim).TextYAlignment = Enum.TextYAlignment.Top
		if t.id == "iron" then
			label(c, "🎨 Color: Ink Master", 14, off(12, 104), off(180, 22), t.lit)
		end
		if have then
			local works = Treasures.works(t, state.world)
			label(c, not works and "Only in " .. Worlds.List[t.world].name or touch and "Button above skills" or "Press " .. t.key, works and 16 or 15, off(12, 128), off(130, 34), works and P.yellow or P.red)
			wearButton(c, t, off(146, 124), off(114, 40))
		else
			label(c, "🎲 " .. odds .. " from " .. Balance.WBById[t.boss].short, 16, off(8, 128), off(254, 34), P.dim, CENTER)
		end
	end
	local wide = math.floor(836 / (#Treasures.Gear + 1)) - 8 -- карточки вещей и осколка на всю ширину окна, сколько бы их ни было
	for i, t in Treasures.Gear do
		local have = state.loot[t.id] == true
		local on = state.worn[t.id] == true
		local boss = Balance.WBById[t.boss].short
		local c = make("Frame", { Parent = tBody, Position = off((i - 1) * (wide + 8), 186), Size = off(wide, 246), BackgroundColor3 = P.card:Lerp(t.color, have and 0.24 or 0.05) }, { corner(14), stroke(on and 5 or 3, on and P.yellow or t.color, true) })
		label(c, Treasures.SlotName[t.slot], 13, off(0, 4), off(wide, 18), P.dim, CENTER)
		icon(c, "loot", t.id, off(wide / 2 - 52, 18), off(104, 104), not have)
		label(c, t.name, 18, off(4, 122), off(wide - 8, 30), have and P.text or P.dim, CENTER)
		local k = Balance.relicOld(Balance.WBById[t.boss].world, state.world)
		label(c, t.text .. (k < 1 and "\n" .. math.floor(k * 100 + 0.5) .. "% strength here" or ""), 13, off(4, 150), off(wide - 8, 46), k < 1 and P.red or have and P.green or P.dim, CENTER)
		if have then
			wearButton(c, t, off(wide / 2 - 70, 198), off(140, 38))
		else
			label(c, "🎲 " .. odds .. "\n" .. boss, 15, off(4, 196), off(wide - 8, 42), P.dim, CENTER)
		end
	end
	-- осколок мира 2: его тратят на героя
	local t, n = Treasures.Shard, state.shards or 0
	local c = make("Frame", { Parent = tBody, Position = off(#Treasures.Gear * (wide + 8), 186), Size = off(wide, 246), BackgroundColor3 = P.card:Lerp(t.color, n > 0 and 0.34 or 0.12) }, { corner(14), stroke(n > 0 and 5 or 3, n > 0 and t.lit or t.color, true) })
	label(c, "WORLD 2", 13, off(0, 4), off(wide, 18), P.dim, CENTER)
	icon(c, "loot", t.id, off(wide / 2 - 52, 18), off(104, 104), n == 0)
	if n > 0 then
		label(c, "x" .. n, 26, off(wide - 64, 88), off(56, 30), P.yellow, CENTER)
	end
	label(c, t.name, 18, off(4, 122), off(wide - 8, 30), n > 0 and t.lit or P.dim, CENTER)
	label(c, "Awakens one hero forever\n🎲 " .. odds .. (sure > 1 and ", sure in " .. sure .. " wins" or ", sure next win"), 14, off(4, 152), off(wide - 8, 40), n > 0 and P.text or P.dim, CENTER)
	local use = button(c, "", t.color, off(wide / 2 - 70, 198), off(140, 38), 17, function()
		if (state.shards or 0) > 0 then
			Ui.toggle("heroes")
			Ui.toast("Pick a hero and press AWAKEN", t.lit)
		end
	end)
	setBtn(use, "CHOOSE HERO", t.color, n > 0)
end

-- КУЗНИЦА
local fBody = panel("forge", "⚒️ RELIC SMITH", P.orange)
local fGrid = scroller(fBody, off(0, 0), off(540, 436), off(258, 130))
local oGrid = scroller(fBody, off(550, 30), off(278, 406), off(258, 44), off(6, 6))
label(fBody, "Your ores (tap to sell)", 18, off(554, 0), off(270, 26), P.dim)
local fSig

local function canCraft(r)
	for _, c in r.cost do
		if (state.ores[c.ore] or 0) < c.n then
			return false
		end
	end
	return r.world <= state.unlocked
end

local function needs(cost)
	for _, c in cost do
		if (state.ores[c.ore] or 0) < c.n then
			return false
		end
	end
	return true
end
-- следующий уровень именной реликвии героя: уровень, цена, можно ли ковать. nil: уже максимум
local function nextSig(id)
	local e, d = state.heroes[id], Relics.Sig[id]
	local lv = e and (e.sig or 0) + 1
	if not e or not d or lv > Relics.SigMax then
		return nil
	end
	local w, cost = Relics.sigWorld(Heroes.ById[id], lv), Relics.sigCost(Heroes.ById[id], lv)
	return lv, cost, w <= state.unlocked and needs(cost), w
end
-- сколько руды есть и сколько нужно, с картинкой
local function needLine(parent, need, x, y, short)
	local have = state.ores[need.ore] or 0
	icon(parent, "ores", need.ore, off(x, y), off(30, 30))
	label(parent, short and "x" .. need.n or (have > 999 and fmt(have) or have) .. "/" .. need.n, 17, off(x + 32, y + 2), off(short and 26 or 80, 26), have >= need.n and P.text or P.red)
end

local function drawForge()
	local sig = tostring(state.unlocked) .. state.equipped
	for id, e in state.heroes do
		sig ..= id .. (e.sig or 0)
	end
	for id in Worlds.Ores do
		sig ..= (state.ores[id] or 0) .. ","
	end
	for _, r in Relics.List do
		sig ..= (state.relics[r.id] or 0) .. "."
	end
	if sig == fSig then
		return
	end
	fSig = sig
	clear(fGrid)
	clear(oGrid)
	-- сверху именные реликвии: сначала героя, которым играешь, потом остальных
	for i, h in Heroes.List do
		local e, d = state.heroes[h.id], Relics.Sig[h.id]
		if e and d then
			local lv, cost, can, w = nextSig(h.id)
			local have = e.sig or 0
			local c = make("Frame", { Parent = fGrid, BackgroundColor3 = P.card:Lerp(d.color, 0.16), LayoutOrder = h.id == state.equipped and -1000 or -500 + i }, { corner(12), stroke(3, d.color, true) })
			icon(c, "relics", h.id, off(4, 4), off(58, 58))
			label(c, d.name, 17, off(64, 5), off(192, 20), d.color:Lerp(Color3.new(1, 1, 1), 0.45))
			label(c, h.id .. " · " .. d.passive .. (have > 0 and " " .. have or ""), 14, off(64, 24), off(190, 18), P.yellow)
			label(c, Relics.sigText(h.id, have, true), 13, off(8, 62), off(242, 34), P.text).TextYAlignment = Enum.TextYAlignment.Top
			if not lv then
				label(c, "MAX LEVEL", 18, off(8, 96), off(242, 26), P.green, CENTER)
			elseif w > state.unlocked then
				label(c, "Next level: open " .. Worlds.List[w].name, 16, off(8, 96), off(242, 26), P.dim, CENTER)
			else
				for k, need in cost do
					needLine(c, need, 4 + (k - 1) * 58, 96, true)
				end
				local b = button(c, "", P.orange, off(180, 98), off(72, 26), 14, function()
					send("sig", h.id)
				end)
				setBtn(b, have == 0 and "FORGE" or "UPGRADE", P.orange, can)
			end
		end
	end
	for _, r in Relics.List do
		if r.world <= state.unlocked then
			local can = canCraft(r)
			local c = make("Frame", { Parent = fGrid, BackgroundColor3 = P.card, LayoutOrder = (state.unlocked - r.world) * 10 }, { corner(12), stroke(2, r.color, true) })
			icon(c, "gear", r.id, off(3, 2), off(50, 50))
			label(c, r.name .. ((state.relics[r.id] or 0) > 0 and "  x" .. state.relics[r.id] or ""), 19, off(54, 6), off(200, 22))
			label(c, Relics.describe(r), 16, off(54, 28), off(200, 20), P.green)
			for i, need in r.cost do
				needLine(c, need, 10, 54 + (i - 1) * 36)
			end
			local b = button(c, "", P.orange, off(140, 74), off(106, 46), 20, function()
				send("craft", r.id)
			end)
			setBtn(b, "CRAFT", P.orange, can)
		end
	end
	for wi, w in Worlds.List do
		for _, ore in w.ores do
			local n = state.ores[ore.id] or 0
			if n > 0 then
				local b = make("TextButton", { Parent = oGrid, Text = "", BackgroundColor3 = P.card, LayoutOrder = -wi * 10 + ore.tier }, { corner(10) })
				icon(b, "ores", ore.id, off(3, 2), off(40, 40))
				label(b, ore.name .. " x" .. fmt(n), 17, off(44, 0), off(140, 44))
				label(b, "💰" .. fmt(n * Balance.orePrice(ore)), 16, off(170, 0), off(82, 44), P.yellow, RIGHT)
				b.Activated:Connect(function()
					Fx.sound("ui")
					send("sell", ore.id)
				end)
			end
		end
	end
end

-- МИРЫ
local wBody = panel("worlds", "🧭 NAVIGATOR", P.green)
local wSig
local function drawWorlds()
	local sig = state.world .. ":" .. state.unlocked .. ":" .. table.concat(state.best, ",")
	if sig == wSig then
		return
	end
	wSig = sig
	clear(wBody)
	for i, w in Worlds.List do
		local open = i <= state.unlocked
		local c = make("Frame", { Parent = wBody, Position = off((i - 1) * 167, 0), Size = off(159, 208), BackgroundColor3 = open and w.ground:Lerp(P.card, 0.5) or P.card }, { corner(14), stroke(i == state.world and 4 or 2, i == state.world and P.yellow or P.line, true) })
		label(c, open and w.icon or "🔒", 52, off(0, 10), off(159, 62), nil, CENTER)
		label(c, w.name, 21, off(0, 76), off(159, 26), nil, CENTER)
		label(c, open and (state.best[i] .. " / " .. Config.Layers .. " m") or "Break the core of\n" .. Worlds.List[i - 1].name, 15, off(4, 102), off(151, 38), open and P.yellow or P.dim, CENTER)
		if open then
			local b = button(c, "", P.green, off(14, 150), off(131, 46), 20, function()
				send("world", i)
				Ui.toggle(nil)
			end)
			setBtn(b, i == state.world and "NEW MINE" or "TRAVEL", P.green, true)
		end
	end
	label(wBody, "🛗 Lift: go back to any layer you already reached", 20, off(4, 222), off(800, 28))
	local w = Worlds.List[state.world]
	for i, l in w.layers do
		local got = state.best[state.world] >= l.from
		local b = button(wBody, "", l.color:Lerp(Color3.new(1, 1, 1), 0.1), off(((i - 1) % 5) * 167, 258 + math.floor((i - 1) / 5) * 88), off(159, 78), 18, function()
			if got then
				send("lift", i == 1 and 0 or i)
				Ui.toggle(nil)
			end
		end)
		setBtn(b, (got and "" or "🔒 ") .. l.name .. "\n" .. l.from .. " m", l.color:Lerp(Color3.new(1, 1, 1), 0.12), got)
	end
end

-- МАГАЗИН
local sBody = panel("shop", "🛒 SHOP", P.purple)
local sSig
local function drawShop()
	local sig = ""
	for k in Config.Passes do
		sig ..= state.passes[k] and "1" or "0"
	end
	if sig == sSig then
		return
	end
	sSig = sig
	clear(sBody)
	for i, key in { "Coins", "Luck", "Skills" } do
		local pass = Config.Passes[key]
		local c = make("Frame", { Parent = sBody, Position = off((i - 1) * 278, 10), Size = off(270, 340), BackgroundColor3 = P.card }, { corner(18), stroke(3, P.purple, true) })
		label(c, pass.icon, 84, off(0, 20), off(270, 100), nil, CENTER)
		label(c, pass.title, 28, off(0, 130), off(270, 36), P.yellow, CENTER)
		label(c, pass.desc, 19, off(20, 170), off(230, 76), P.dim, CENTER)
		local owned = state.passes[key]
		local b = button(c, "", P.green, off(30, 266), off(210, 54), 24, function()
			if owned then
				return
			elseif pass.id == 0 then
				Ui.toast("Put the game pass ID into Config first", "bad")
			else
				MarketplaceService:PromptGamePassPurchase(player, pass.id)
			end
		end)
		setBtn(b, owned and "OWNED" or "BUY", P.green, not owned)
	end
end

-- ТОРГОВЕЦ: вещи за монеты
local mBody = panel("merchant", "🛍️ MERCHANT", P.yellow)
local mSig

local function boostLeft(id)
	local t = state.boosts and state.boosts[id]
	return t and math.max(0, math.floor(t - (os.clock() - boostAt))) or 0
end

local function clock(sec)
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local function drawMerchant()
	local sig = math.floor(state.coins) .. ":" .. state.unlocked
	for _, it in Npcs.Items do
		sig ..= (state.shop[it.id] and "1" or "0") .. (state.wear[it.id] and "1" or "0") .. boostLeft(it.id) .. ","
	end
	if sig == mSig then
		return
	end
	mSig = sig
	clear(mBody)
	for i, it in Npcs.Items do
		local price = Balance.shopPrice(it.id, state.unlocked)
		local c = make("Frame", { Parent = mBody, Position = off((i - 1) * 166, 10), Size = off(158, 400), BackgroundColor3 = P.card }, { corner(16), stroke(3, P.yellow, true) })
		label(c, it.icon, 64, off(0, 14), off(158, 80), nil, CENTER)
		label(c, it.name, 21, off(4, 100), off(150, 50), P.yellow, CENTER)
		label(c, it.desc, 16, off(8, 152), off(142, 90), P.dim, CENTER)
		local owned = it.kind == "wear" and state.shop[it.id]
		local t = boostLeft(it.id)
		if t > 0 then
			label(c, "Active " .. clock(t), 18, off(0, 248), off(158, 26), P.green, CENTER)
		end
		if owned then
			local on = state.wear[it.id]
			local b = button(c, "", P.green, off(14, 330), off(130, 54), 22, function()
				send("wear", it.id, not on)
			end)
			setBtn(b, on and "TAKE OFF" or "PUT ON", on and P.card2 or P.green, true)
			label(c, "Owned", 18, off(0, 290), off(158, 28), P.green, CENTER)
		else
			label(c, "💰 " .. fmt(price), 22, off(0, 286), off(158, 32), P.yellow, CENTER)
			local b = button(c, "", P.green, off(14, 330), off(130, 54), 24, function()
				send("buy", it.id)
			end)
			setBtn(b, t > 0 and "+5 MIN" or "BUY", P.green, state.coins >= price)
		end
	end
end

-- МАСТЕР ЧЕРНИЛ: палитра обводки Iron Will. Слева чёрный кулак с выбранной обводкой, в середине квадрат (вправо сочнее,
-- вниз темнее) и полоса оттенков, справа готовые краски. Цвет хранит и проверяет сервер (willColor)
local kBody = panel("ink", "🎨 INK MASTER", hex("8A4BE0"))
local iBody = make("Frame", { Parent = kBody, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1 })
local ink = { h = 0, s = 1, v = 1 }
local inkSig
do
	local card = make("Frame", { Parent = iBody, Size = off(256, 436), BackgroundColor3 = P.card, ClipsDescendants = true }, { corner(16) })
	ink.glow = {}
	for i = 1, 4 do -- сияние за кулаком
		ink.glow[i] = make("Frame", { Parent = card, AnchorPoint = Vector2.new(0.5, 0.5), Position = off(128, 140), Size = off(290 - i * 48, 290 - i * 48), BackgroundTransparency = 0.88 }, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })
	end
	ink.view = make("ViewportFrame", { Parent = card, Name = "InkFist", Position = off(0, 8), Size = off(256, 264), BackgroundTransparency = 1, Ambient = Color3.fromRGB(150, 150, 165), LightColor = Color3.fromRGB(255, 250, 235), LightDirection = Vector3.new(-0.6, -1, 0.9) })
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	cam.CFrame = CFrame.lookAt(Vector3.new(0, 0.6, -14), Vector3.new(0, -0.35, 0))
	cam.Parent = ink.view
	ink.view.CurrentCamera = cam
	ink.eye = cam.CFrame.Position
	ink.code = make("TextBox", { Parent = card, Position = off(48, 282), Size = off(160, 40), BackgroundColor3 = P.line, Font = Enum.Font.FredokaOne, TextSize = 24, TextColor3 = P.text, ClearTextOnFocus = false, Text = "", PlaceholderText = "8A35FF" }, { corner(10) })
	ink.note = label(card, "", 15, off(10, 328), off(236, 42), P.dim, CENTER)
	ink.paint = button(card, "PAINT", P.green, off(16, 376), off(224, 48), 24, function()
		if state and ink.hexNow ~= state.ink then
			send("willColor", ink.hexNow)
		end
	end)

	-- квадрат: чистый оттенок, поверх белое слева и чёрное снизу
	ink.field = make("Frame", { Parent = iBody, Position = off(272, 0), Size = off(332, 330), Active = true }, { corner(12), stroke(3, nil, true) })
	local fade = NumberSequence.new(0, 1)
	make("Frame", { Parent = ink.field, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(1, 1, 1) }, { corner(12), make("UIGradient", { Transparency = fade }) })
	make("Frame", { Parent = ink.field, Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(), ZIndex = 2 }, { corner(12), make("UIGradient", { Transparency = NumberSequence.new(1, 0), Rotation = 90 }) })
	-- полоса оттенков
	ink.band = make("Frame", { Parent = iBody, Position = off(272, 348), Size = off(332, 40), BackgroundColor3 = Color3.new(1, 1, 1), Active = true }, { corner(12), stroke(3, nil, true) })
	local keys = {}
	for i = 0, 6 do
		keys[i + 1] = ColorSequenceKeypoint.new(i / 6, Color3.fromHSV(i / 6 % 1, 1, 1))
	end
	make("UIGradient", { Parent = ink.band, Color = ColorSequence.new(keys) })
	local function knob(parent, w, h)
		return make("Frame", { Parent = parent, AnchorPoint = Vector2.new(0.5, 0.5), Size = off(w, h), ZIndex = 5 }, { make("UICorner", { CornerRadius = UDim.new(0.5, 0) }), stroke(4, Color3.new(1, 1, 1), true) })
	end
	ink.dot, ink.tick = knob(ink.field, 26, 26), knob(ink.band, 20, 48)
	label(iBody, "Drag to mix any color", 17, off(272, 398), off(332, 30), P.dim, CENTER)

	label(iBody, "READY INKS", 18, off(620, 0), off(208, 26), P.dim, CENTER)
	for i, code in Balance.Inks do
		local b = button(iBody, "", hex(code), off(624 + (i - 1) % 3 * 70, 32 + (i - 1) // 3 * 74), off(60, 62), 20, function()
			ink.set(hex(code))
		end)
		b.Name = "Ink" .. code
	end
	button(iBody, "🎲 RANDOM", P.purple, off(624, 340), off(200, 48), 20, function()
		ink.h, ink.s, ink.v = math.random(), 0.55 + math.random() * 0.45, 1
		ink.show()
	end)
end

-- кулак из сетки, пока её нет: из брусков. За каждой деталью такая же светлая, чуть больше и дальше от камеры: выходит обводка
local function inkFist()
	local mesh = Props.models.inkrim1 ~= nil
	if ink.parts and ink.mesh == mesh then
		return
	end
	for _, o in ink.parts or {} do
		o.p:Destroy()
		o.back:Destroy()
	end
	ink.parts, ink.mesh = {}, mesh
	local list = {}
	if mesh then
		list[1] = Props.put(ink.view, "inkfist1", CFrame.new(), 1, { soft = true })
	else
		for _, q in { { 2.3, 2, 1.8, 0, 0.3, 0 }, { 1.7, 2, 1.6, 0, -1.6, 0.1 }, { 1.9, 0.6, 0.6, 0.2, 0, -1.1 }, { 0.5, 1.1, 0.5, -0.84, 0.5, -1 }, { 0.5, 1.2, 0.5, -0.28, 0.55, -1 }, { 0.5, 1.2, 0.5, 0.28, 0.55, -1 }, { 0.5, 1.1, 0.5, 0.84, 0.5, -1 } } do
			table.insert(list, Props.add(ink.view, Vector3.new(q[1], q[2], q[3]), CFrame.new(q[4], q[5], q[6]), "24222E", Enum.Material.SmoothPlastic))
		end
	end
	for _, p in list do
		-- у чёрной сетки цвет внутри, перекрасить её нельзя, поэтому обводкой служит белый кулак чуть толще
		local back = mesh and Props.put(ink.view, "inkrim1", CFrame.new(), 1, { soft = true }) or p:Clone()
		back.Material, back.Parent = Enum.Material.Neon, ink.view
		table.insert(ink.parts, { p = p, back = back, at = p.CFrame, size = mesh and back.Size or p.Size + Vector3.one * 0.22, off = mesh and back.CFrame.Position - p.CFrame.Position or Vector3.zero })
	end
end
local FAR = 1.7 -- во сколько раз дальше стоит светлая копия
local function inkPose(now)
	local turn = CFrame.Angles(0.06 + 0.05 * math.sin(now * 1.3), 0.45 + 0.4 * math.sin(now * 0.8), 0)
	for _, o in ink.parts or {} do
		o.p.CFrame = turn * o.at
		o.back.CFrame = CFrame.new(ink.eye + (o.p.CFrame * o.off - ink.eye) * FAR) * o.p.CFrame.Rotation
		o.back.Size = o.size * FAR
	end
end

-- exact: готовый цвет. Перевод в оттенок и обратно сдвигает его на единицу, и кнопка думала бы, что цвет новый
function ink.show(exact)
	local c = exact or Color3.fromHSV(ink.h, ink.s, ink.v)
	ink.color, ink.hexNow = c, c:ToHex():upper()
	ink.field.BackgroundColor3 = Color3.fromHSV(ink.h, 1, 1)
	ink.dot.Position, ink.dot.BackgroundColor3 = UDim2.fromScale(ink.s, 1 - ink.v), c
	ink.tick.Position, ink.tick.BackgroundColor3 = UDim2.fromScale(ink.h, 0.5), Color3.fromHSV(ink.h, 1, 1)
	ink.code.Text = "#" .. ink.hexNow
	for _, g in ink.glow do
		g.BackgroundColor3 = c
	end
	for _, o in ink.parts or {} do
		o.back.Color = c
	end
	local same = state ~= nil and ink.hexNow == state.ink
	setBtn(ink.paint, same and "PAINTED" or "PAINT", P.green, not same)
end
function ink.set(c)
	local h, s, v = c:ToHSV()
	-- у серого оттенка нет: полоса остаётся, где была
	ink.h, ink.s, ink.v = s > 0.01 and h or ink.h, s, v
	ink.show(c)
end
ink.code.FocusLost:Connect(function()
	local code = Balance.ink((ink.code.Text:gsub("[#%s]", "")), true)
	if code then
		ink.set(hex(code))
	else
		ink.show(ink.color)
	end
end)
-- палец или мышь ведёт по квадрату или полосе
function ink.drag(what, x, y)
	local f = what == "field" and ink.field or ink.band
	local a, b = f.AbsolutePosition, f.AbsoluteSize
	local u, w = math.clamp((x - a.X) / math.max(b.X, 1), 0, 1), math.clamp((y - a.Y) / math.max(b.Y, 1), 0, 1)
	if what == "field" then
		ink.s, ink.v = u, 1 - w
	else
		ink.h = math.min(u, 0.999)
	end
	ink.show()
end
do
	local held, finger
	for _, what in { "field", "band" } do
		ink[what].InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				held, finger = what, input
				ink.drag(what, input.Position.X, input.Position.Y)
			end
		end)
	end
	UserInputService.InputChanged:Connect(function(input)
		if held and Ui.open == "ink" and (input.UserInputType == Enum.UserInputType.MouseMovement or input == finger) then
			ink.drag(held, input.Position.X, input.Position.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input == finger then
			held, finger = nil, nil
		end
	end)
end
local function drawInk()
	inkFist()
	inkPose(os.clock())
	local have = state.loot.iron == true
	ink.note.Text = have and "Only the look. Your Iron Will power stays the same" or "Iron Will drops from the Crimson King. Your ink will wait for it"
	ink.note.TextColor3 = have and P.dim or P.yellow
	if inkSig ~= state.ink then
		inkSig = state.ink
		ink.set(hex(state.ink or Balance.Wills.iron.color))
	else
		ink.show(ink.color)
	end
end

local draws = {
	heroes = function()
		picked = picked or state.equipped
		local up = Evolve.of(picked)
		if up and state.heroes[up.id] and state.heroes[up.id].evo then
			picked = up.id -- уже эволюционировал: показываем его самого
		end
		if not Evolve.of(picked) and not Heroes.ById[picked] then
			return
		end
		drawHeroGrid()
		drawHeroInfo()
	end,
	loot = function()
		badges.loot.Visible = false
		drawLoot()
	end,
	forge = drawForge, worlds = drawWorlds, shop = drawShop, merchant = drawMerchant, ink = drawInk,
}

-------------------------------------------------------------------------------
-- Подсказка, что делать дальше
local function nextGoal()
	local e = state.heroes[state.equipped]
	if not e then
		return ""
	end
	local best = state.best[state.world]
	if state.cleared == 0 then
		if best < 2 then
			return "👇 Jump on the field and HOLD CLICK to dig!"
		elseif best >= 4 then
			return "⚔️ Find the glowing DUNGEON block in the mine"
		end
		return "⛏️ Dig deeper! Press " .. table.concat(KEYS, ", ", 1, #Heroes.ById[state.equipped].skills) .. " for hero skills"
	end
	if Balance.heroOld(state.equipped, state.world) < 1 then
		return "🦸 " .. state.equipped .. " is weak here! Play a hero from " .. Worlds.List[Heroes.home(state.world)].name
	end
	if e.l < 5 and state.coins >= Balance.levelCost(state.equipped, e.l, e) then
		return "🦸 Open Heroes and LEVEL UP!"
	end
	if next(state.relics) == nil and canCraft(Relics.ById["luck" .. state.world]) then
		return "⚒️ Talk to the Relic Smith and craft your first relic!"
	end
	if state.unlocked == state.world then
		return "🎯 Break the CORE at " .. Config.Layers .. " m" .. (Worlds.List[state.world + 1] and " to open " .. Worlds.List[state.world + 1].name or "")
	end
	return "🌍 " .. Worlds.List[state.unlocked].name .. " is open! Talk to the Navigator"
end

function Ui.render()
	if not state then
		return
	end
	coinText.Text = fmt(state.coins)
	willShow()
	local got = 0
	for _, t in Treasures.List do
		got += state.loot[t.id] and 1 or 0
	end
	hLoot.Text = "👑 TREASURES  " .. got .. " / " .. #Treasures.List
	local e = state.heroes[state.equipped]
	if e then
		powerText.Text = fmt(Balance.power(state.equipped, e, state.world))
		layoutBar(#Heroes.ById[state.equipped].skills)
		charmShow(state.equipped, e.sig or 0)
		for i, sk in Heroes.ById[state.equipped].skills do
			skillBtns[i].name.Text = sk.name
			-- пробуждение заперто, пока герой не эволюционировал
			skillBtns[i].sealed = Heroes.sealed(state.equipped, e, i)
			skillBtns[i].lock.Visible = skillBtns[i].sealed or Ui.shut == true
			skillBtns[i].b.BackgroundColor3 = Ui.angry and not sk.awake and hex("B3121E") or Heroes.Elements[Heroes.ById[state.equipped].element][1]:Lerp(P.card, 0.4)
		end
		badges.heroes.Visible = Evolve.ready(state) or state.coins >= Balance.levelCost(state.equipped, e.l, e) and e.l < Balance.levelCap(state.unlocked)
	end
	local craft = false
	if e then
		for _, r in Relics.List do
			local on = e.r[r.slot] and Relics.ById[e.r[r.slot]]
			if canCraft(r) and (not on or on.bonus < r.bonus) then
				craft = true
			end
		end
	end
	if e and select(3, nextSig(state.equipped)) then
		craft = true
	end
	-- «!» над NPC: можно скрафтить лучше или открыт новый мир
	Ui.alerts.smith = craft
	Ui.alerts.navigator = state.unlocked > state.world
	goal.Text = nextGoal()
	if Ui.open and draws[Ui.open] then
		draws[Ui.open]()
	end
end

function Ui.setState(s)
	state = s
	Ui.state = s
	boostAt = os.clock()
	Ui.render()
end

function Ui.setDepth(y)
	if not state then
		return
	end
	local w = Worlds.List[state.world]
	local d = math.clamp(y, 0, Config.Layers)
	local layer = Worlds.layerAt(state.world, d)
	topWorld.Text = w.icon .. " " .. (y < 0 and w.name or layer.name)
	topDepth.Text = y < 0 and "Surface" or d .. " / " .. Config.Layers .. " m"
	barFill.Size = UDim2.fromScale(math.max(0.02, d / Config.Layers), 1)
	barFill.BackgroundColor3 = layer.color:Lerp(Color3.new(1, 1, 1), 0.25)
end

function Ui.setAuto(on)
	setBtn(autoBtn, on and "AUTO\nON" or "AUTO\nOFF", P.green, on)
end

-- телефон: скилл выбран и ждёт второго нажатия
local armedBtn
function Ui.setArmed(i)
	if i == armedBtn then
		return
	end
	if armedBtn and state then
		local o = skillBtns[armedBtn]
		o.name.Text = (Heroes.ById[state.equipped].skills[armedBtn] or {}).name or ""
		o.key.Text = KEYS[armedBtn]
		o.glow:Destroy()
		o.glow = nil
	end
	armedBtn = i
	if i then
		local o = skillBtns[i]
		o.name.Text, o.key.Text = "TAP TARGET", "🎯"
		o.glow = make("UIStroke", { Parent = o.b, Color = P.yellow, Thickness = 6, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	end
end

-- ЯРОСТЬ после пробуждения: кнопки скиллов красные, над ними полоска, сколько ещё действует сила
local fury = make("Frame", { Parent = bar, AnchorPoint = Vector2.new(0, 1), Position = off(0, touch and -112 or -10), Size = off(440, 20), BackgroundColor3 = hex("2A0508"), Visible = false, ZIndex = 4 }, { corner(10), stroke(2, hex("FF6A70"), true) })
local furyFill = make("Frame", { Parent = fury, Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("FF2436"), ZIndex = 4 }, { corner(10) })
local furyText = label(fury, "", 16, off(0, 0), UDim2.fromScale(1, 1), P.text, CENTER)
furyText.ZIndex = 5
if touch then
	fury.AnchorPoint, fury.Position, fury.Size = Vector2.new(0, 1), off(112, -12), off(324, 20)
end
local furyNow = 0
function Ui.fury(time)
	furyNow += 1
	local me, till = furyNow, os.clock() + time
	local function paint(on)
		Ui.angry = on
		local hero = state and Heroes.ById[state.equipped]
		for i, sk in hero and hero.skills or {} do
			skillBtns[i].b.BackgroundColor3 = on and not sk.awake and hex("B3121E") or Heroes.Elements[hero.element][1]:Lerp(P.card, 0.4)
		end
		fury.Visible = on
	end
	paint(time > 0)
	task.spawn(function()
		while me == furyNow and os.clock() < till do
			local left = till - os.clock()
			furyFill.Size, furyText.Text = UDim2.fromScale(left / time, 1), "UNLEASHED  " .. math.ceil(left) .. "s"
			task.wait(0.1)
		end
		if me == furyNow then
			paint(false)
		end
	end)
end

function Ui.setCooldown(i, frac)
	skillBtns[i].cool.Size = UDim2.fromScale(1, math.clamp(frac, 0, 1))
end

-------------------------------------------------------------------------------
-- Появление героя
local overlay = make("Frame", { Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0B0816"), BackgroundTransparency = 0.12, Visible = false, ZIndex = 50, Active = true })
local rays = make("Frame", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = off(10, 10), BackgroundTransparency = 1 })
for i = 1, 9 do
	make("Frame", { Parent = rays, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = off(1500, 54), Rotation = i * 20, BackgroundTransparency = 0.82 })
end
local stage = make("Frame", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = off(700, 600), BackgroundTransparency = 1, ZIndex = 2 })

local function stageHero(id, dark)
	clear(stage)
	local h = Heroes.ById[id]
	local e = state and state.heroes[id]
	local rar = Heroes.rarity(id, e)
	for _, r in rays:GetChildren() do
		r.BackgroundColor3 = rar.color
	end
	portrait(stage, id, off(180, 60), off(340, 340), { dark = dark, live = not dark, enter = not dark, loot = Evolve.outfit(id, e) })
	return h, rar
end

function Ui.reveal(id, head, sub, btn, done)
	Ui.busy = true
	Ui.toggle(nil)
	overlay.Visible = true
	local h, rar = stageHero(id, false)
	Fx.sound("win")
	task.delay(0.35, Fx.heroSound, id, "summon")
	label(stage, head, 34, off(0, 4), off(700, 48), P.text, CENTER)
	label(stage, h.id:upper(), 58, off(0, 396), off(700, 62), P.text, CENTER)
	label(stage, rar.name .. "  ·  " .. h.title, 28, off(0, 456), off(700, 34), rar.color, CENTER)
	label(stage, sub, 20, off(0, 490), off(700, 28), P.dim, CENTER)
	button(stage, btn, P.green, off(220, 528), off(260, 60), 28, function()
		overlay.Visible = false
		Ui.busy = false
		clear(stage)
		if done then
			done()
		end
	end)
end

-- выпало сокровище: показываем по одному, крупно, на лучах его цвета
function Ui.treasure(list, done)
	local t = Treasures.ById[list[1]]
	if not t then
		return done and done()
	end
	Ui.busy = true
	Ui.toggle(nil)
	overlay.Visible = true
	clear(stage)
	for _, r in rays:GetChildren() do
		r.BackgroundColor3 = t.color
	end
	Fx.sound("win")
	icon(stage, "loot", t.id, off(190, 66), off(320, 320))
	label(stage, t.evo and "EVOLUTION ITEM!" or "NEW TREASURE!", 34, off(0, 4), off(700, 48), P.text, CENTER)
	label(stage, t.name:upper(), 56, off(0, 390), off(700, 62), t.lit or t.color:Lerp(P.text, 0.35), CENTER)
	label(stage, t.text, 22, off(60, 452), off(580, 54), P.text, CENTER)
	label(stage, t.evo and "Open Heroes and press EVOLVE" or t.id == "shard" and "Open HEROES, pick one and press AWAKEN" or t.will and (touch and "Its button is above your skills" or "Press " .. t.key .. " to use it") or "See it on your hero. Change it in Treasures", 18, off(0, 502), off(700, 24), P.dim, CENTER)
	button(stage, #list > 1 and "NEXT" or "AWESOME", P.green, off(220, 532), off(260, 60), 28, function()
		overlay.Visible = false
		Ui.busy = false
		clear(stage)
		badges[t.evo and "heroes" or "loot"].Visible = true
		if #list > 1 then
			Ui.treasure({ table.unpack(list, 2) }, done)
		elseif done then
			done()
		end
	end)
	return nil
end

-- осколок один, а героев много: переспрашиваем
function Ui.askAwaken(id)
	local h, t = Heroes.ById[id], Treasures.Shard
	Ui.busy = true
	Ui.toggle(nil)
	overlay.Visible = true
	clear(stage)
	for _, r in rays:GetChildren() do
		r.BackgroundColor3 = t.color
	end
	local function close()
		overlay.Visible = false
		Ui.busy = false
		clear(stage)
	end
	label(stage, "AWAKEN " .. h.id:upper() .. "?", 46, off(0, 4), off(700, 60), t.lit, CENTER)
	portrait(stage, h.id, off(120, 84), off(230, 300), { live = true })
	icon(stage, "loot", "shard", off(370, 124), off(220, 220))
	label(stage, t.text, 21, off(60, 398), off(580, 60), P.text, CENTER)
	label(stage, "Uses 1 of your " .. (state.shards or 0) .. " shards. It can't be taken back", 17, off(0, 462), off(700, 26), P.dim, CENTER)
	button(stage, "AWAKEN", t.color, off(120, 512), off(220, 62), 28, function()
		close()
		send("awaken", id)
	end)
	button(stage, "NOT NOW", P.card2, off(360, 512), off(220, 62), 24, function()
		close()
		Ui.toggle("heroes")
	end)
end
function Ui.awakened(id)
	local key = touch and "Its button is above your skills" or "Press " .. Treasures.Awake.key .. " to unleash it"
	Fx.sound("win")
	Ui.reveal(id, "HERO AWAKENED!", key .. ". Works in " .. Worlds.List[Treasures.Shard.world].name, "AWESOME")
end
-- герой эволюционировал: превращение на весь экран
function Ui.evolve(id)
	Evolve.play(id, overlay, stage, rays, clear)
end

-- первый призыв
function Ui.askRoll()
	if overlay.Visible then
		return
	end
	Ui.busy = true
	overlay.Visible = true
	clear(stage)
	label(stage, Config.GameName, 64, off(0, 90), off(700, 80), P.yellow, CENTER)
	label(stage, "Dig deep. Beat dungeons. Free every hero.", 26, off(0, 176), off(700, 40), P.text, CENTER)
	-- показываем только тех, кто может выпасть в этом мире
	for i, h in Heroes.ofWorld(state.world) do
		if i <= 9 then
			label(stage, h.id .. " · " .. Heroes.Rarities[h.rarity].name, 22, off(50 + ((i - 1) % 3) * 200, 240 + math.floor((i - 1) / 3) * 34), off(200, 30), Heroes.Rarities[h.rarity].color, CENTER)
		end
	end
	button(stage, "SUMMON YOUR HERO", P.green, off(160, 390), off(380, 80), 32, function(b)
		b.Active = false
		b.Visible = false
		send("roll")
	end)
end

function Ui.playRoll(id)
	Ui.busy = true
	overlay.Visible = true
	local wait = 0.05
	for i = 1, 18 do
		local pool = Heroes.ofWorld(state.world)
		local h = pool[math.random(1, #pool)]
		local _, rar = stageHero(h.id, true)
		label(stage, rar.name, 44, off(0, 410), off(700, 60), rar.color, CENTER)
		Fx.sound("ui", 0.8 + i * 0.05)
		task.wait(wait)
		wait *= 1.14
	end
	local names = {}
	for i, sk in Heroes.ById[id].skills do
		names[i] = sk.name
	end
	Ui.reveal(id, "YOUR FIRST HERO!", "Skills: " .. table.concat(names, ", "), "START DIGGING")
end

-- первый вход в мир со своими героями: один из них приходит сразу, старые здесь слабы
function Ui.recruit(id)
	while Ui.busy do
		task.wait(0.2)
	end
	Ui.busy = true
	Ui.toggle(nil)
	overlay.Visible = true
	Ui.reveal(id, "NEW WORLD, NEW HERO!", "Old heroes and relics are weak here. Level up heroes of " .. Worlds.List[state.world].name, "AWESOME")
end

function Ui.worldClear(w)
	local nxt = Worlds.List[w + 1]
	Ui.busy = true
	Ui.toggle(nil)
	overlay.Visible = true
	clear(stage)
	Fx.sound("win")
	for _, r in rays:GetChildren() do
		r.BackgroundColor3 = P.yellow
	end
	label(stage, "💥 CORE DESTROYED!", 52, off(0, 90), off(700, 70), P.yellow, CENTER)
	label(stage, nxt and nxt.icon or "👑", 130, off(0, 170), off(700, 170), nil, CENTER)
	label(stage, nxt and nxt.name .. " is open!" or "You dug through everything. Legend!", 38, off(0, 350), off(700, 50), P.text, CENTER)
	local function close()
		overlay.Visible = false
		Ui.busy = false
		clear(stage)
	end
	if nxt then
		button(stage, "FLY THERE", P.green, off(110, 440), off(230, 66), 28, function()
			close()
			send("world", w + 1)
		end)
	end
	button(stage, "STAY", P.blue, off(nxt and 360 or 235, 440), off(230, 66), 28, close)
end

-------------------------------------------------------------------------------
-- Окно данжа
local gate = make("Frame", { Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.46), Size = off(470, 290), BackgroundColor3 = P.bg, Visible = false, ZIndex = 8, Active = true }, { corner(20) })
local gateStroke = stroke(4, nil, true)
gateStroke.Parent = gate
local gateKey
function Ui.showGate(key, info, cb)
	if gateKey == key then
		return
	end
	gateKey = key
	gate.Visible = key ~= nil
	if not key then
		return
	end
	clear(gate)
	local rar
	for _, r in Heroes.Rarities do
		if r.name == info.rarity then
			rar = r
		end
	end
	gateStroke.Color = rar.color
	label(gate, "⚔️ DUNGEON", 34, off(0, 14), off(470, 42), nil, CENTER)
	label(gate, rar.name, 40, off(0, 58), off(470, 46), rar.color, CENTER)
	label(gate, "Beat the boss to free a " .. rar.name .. " hero. Deeper dungeons are rarer!", 19, off(30, 108), off(410, 48), P.dim, CENTER)
	local ok = info.power >= info.need * 0.8
	label(gate, "Your power " .. fmt(info.power) .. "   ·   Recommended " .. fmt(info.need), 18, off(0, 158), off(470, 26), ok and P.green or P.red, CENTER)
	button(gate, "ENTER", P.green, off(24, 200), off(262, 68), 34, function()
		cb("enter")
	end)
	button(gate, "BREAK IT", P.card2, off(298, 200), off(148, 68), 20, function()
		cb("skip")
	end)
	button(gate, "X", P.red, off(418, 8), off(42, 40), 22, function()
		cb("close")
	end)
end

-- Полоски в данже
local dHud = make("Frame", { Parent = root, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false })
-- полоска с круглым значком слева (портрет героя или знак босса), сама полоска в Bars
local function hpBar(anchor, pos, w, h, o)
	local box = make("Frame", { Parent = dHud, AnchorPoint = anchor, Position = pos, Size = off(w, h), BackgroundTransparency = 1 })
	local bar = Bars.new(box, { w = w, h = h, color = o.color, life = o.life, rim = o.rim })
	local size = h + 26
	local badge = make("Frame", { Parent = box, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = off(size, size), BackgroundColor3 = hex("2E2450"), ZIndex = 4 }, { corner(size / 2) })
	local rim = stroke(4, o.rim or hex("5A4C86"), true)
	rim.Parent = badge
	local t = label(box, "", o.text or h * 0.66, off(size / 2 + 12, 0), UDim2.new(1, -size / 2 - 28, 1, 0), nil, o.align)
	t.ZIndex, t.TextWrapped = 5, false
	return { b = box, bar = bar, badge = badge, rim = rim, t = t, size = size }
end
-- полоски крупные: так попросил владелец (2026-12-26). На телефоне своя слева вверху, под полоской босса: внизу её закрывали кнопки скиллов, а рядом с боссом на планшете ей нет места
local myHp = touch and hpBar(Vector2.zero, UDim2.new(0, 52, 0, 180), 340, 44, { life = true, align = CENTER }) or hpBar(Vector2.new(0.5, 1), UDim2.new(0.5, 16, 1, -126), 580, 46, { life = true, align = CENTER })
local BOSS_H = touch and 44 or 48
local bossHp = hpBar(Vector2.new(0.5, 0), UDim2.new(0.5, 16, 0, 112), touch and 700 or 780, BOSS_H, { color = P.red, rim = hex("8A2A48"), text = touch and 23 or 26 })
-- у босса справа: сколько осталось
local bossNum = label(bossHp.b, "", touch and 23 or 26, UDim2.new(1, -262, 0, 0), off(242, BOSS_H), nil, RIGHT)
bossNum.ZIndex, bossNum.TextWrapped = 5, false
bossHp.b.Visible = false
-- кто в круглом значке: портрет героя id или знак face
local function badge(o, id, face, color)
	local key = tostring(id) .. tostring(face)
	o.rim.Color = color or o.rim.Color
	if o.key == key then
		return
	end
	o.key = key
	clear(o.badge)
	if id then
		local v = o.size * 0.84
		portrait(o.badge, id, off((o.size - v) / 2, (o.size - v) / 2 - 1), off(v, v), { bust = true, loot = id == state.equipped and o == myHp and Treasures.outfit(state) or nil })
	else
		label(o.badge, face, o.size * 0.56, off(0, 0), UDim2.fromScale(1, 1), nil, CENTER)
	end
end
-- СЛЕДУЮЩИЙ УДАР БОССА (Seer's Will): плашка под его полоской. Имя удара и полоска: сколько осталось до замаха
local seen = make("Frame", { Parent = dHud, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, touch and 236 or 112 + BOSS_H + 14), Size = off(touch and 360 or 420, 42), BackgroundColor3 = hex("0B1330"), BackgroundTransparency = 0.1, Visible = false, ClipsDescendants = true }, { corner(14), stroke(3, hex("3E63DD"), true) })
label(seen, "👁️", 24, off(8, 1), off(36, 36), nil, CENTER)
local seenName = label(seen, "", touch and 20 or 22, off(48, 0), UDim2.new(1, -58, 0, 36), hex("E4EAFF"))
seenName.TextWrapped = false
local seenFill = make("Frame", { Parent = seen, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = hex("5B7DF0") })
local seenAt = 0
-- name = nil: удар начался или сорван. left: секунд до замаха
function Ui.foresee(name, left)
	seen.Visible = name ~= nil
	if name then
		seenAt = os.clock()
		seenName.Text = "NEXT: " .. name:upper()
		seenFill.Size = UDim2.new(math.clamp(left / Balance.Wills.seer.look, 0, 1), 0, 0, 6)
		-- как и кадр на земле: будущее синее, под самый замах краснеет
		seenFill.BackgroundColor3 = left < 0.5 and hex("E5484D") or hex("5B7DF0")
		task.delay(0.6, function()
			-- прогноз больше не приходит: воля кончилась или бой прервался
			if os.clock() - seenAt > 0.55 then
				seen.Visible = false
			end
		end)
	end
end
local waveText = label(dHud, "", 30, UDim2.new(0.5, 0, 0, 72), off(700, 36), P.yellow, CENTER)
waveText.AnchorPoint = Vector2.new(0.5, 0)
-- ПОРЧА СОЛДАТ: карточки над своим здоровьем, на телефоне справа от него. Картинка, слово и полоска: сколько ещё терпеть
local ILLS = { stun = "💫", poison = "☠️", soot = "🌑", chain = "⛓️", disarm = "🔒" }
local ills = make("Frame", { Parent = dHud, AnchorPoint = touch and Vector2.zero or Vector2.new(0.5, 1), Position = touch and UDim2.new(0, 406, 0, 180) or UDim2.new(0.5, 0, 1, -194), Size = off(760, 44), BackgroundTransparency = 1 }, {
	make("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = touch and Enum.HorizontalAlignment.Left or Enum.HorizontalAlignment.Center, VerticalAlignment = touch and Enum.VerticalAlignment.Center or Enum.VerticalAlignment.Bottom, Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
})
local illCards = {}
for kind, icon in ILLS do
	local color = Fx.Curses.COLOR[kind]
	local w = touch and 124 or 144
	local b = make("Frame", { Parent = ills, Size = off(w, 40), BackgroundColor3 = P.bg, BackgroundTransparency = 0.08, Visible = false, ClipsDescendants = true }, { corner(12), stroke(3, color:Lerp(P.text, 0.15), true) })
	label(b, icon, 24, off(4, 2), off(32, 32), nil, CENTER)
	label(b, Foes.Curse[kind].name, touch and 14 or 17, off(36, 2), off(w - 40, 28), color:Lerp(P.text, 0.45))
	local f = make("Frame", { Parent = b, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 7), BackgroundColor3 = color:Lerp(P.text, 0.15) })
	illCards[kind] = { b = b, f = f, till = 0, time = 1 }
end
local locks = false
-- kind: какая порча, t: сколько секунд. nil: снять всё
function Ui.curse(kind, t)
	if not kind then
		for _, c in illCards do
			c.till = 0
		end
		return
	end
	local c = illCards[kind]
	if c then
		c.till, c.time = os.clock() + t, t
		c.b.LayoutOrder = math.floor(os.clock() * 10) % 1e6
	end
end
local function illStep()
	local now = os.clock()
	for _, c in illCards do
		local on = c.till > now
		if c.b.Visible ~= on then
			c.b.Visible = on
		end
		if on then
			c.f.Size = UDim2.new((c.till - now) / c.time, 0, 0, 7)
		end
	end
	local shut = math.max(illCards.disarm.till, illCards.stun.till) > now
	if shut ~= locks then
		locks, Ui.shut = shut, shut
		for _, o in skillBtns do
			o.lock.Visible = shut or o.sealed == true
		end
	end
end
-- нажали на запертый скилл: замок дёрнулся и сказал почему
function Ui.locked(i)
	local l = skillBtns[i].lock
	local sealed = skillBtns[i].sealed
	Ui.toast(sealed and "🔒 Open Heroes and EVOLVE " .. state.equipped .. " to unlock this" or "DISARMED! Skills are locked, use your fists", "bad")
	l.Rotation = 14
	game:GetService("TweenService"):Create(l, TweenInfo.new(0.35, Enum.EasingStyle.Elastic), { Rotation = 0 }):Play()
end
-- ТЕБЯ ВЫБИЛИ в бою с мировым боссом: сколько ещё ждать и насколько тебя уже подняли
local fallen = make("Frame", { Parent = dHud, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, touch and -210 or -196), Size = off(480, 150), BackgroundColor3 = hex("2A0F18"), BackgroundTransparency = 0.08, Visible = false }, { corner(18), stroke(4, P.red, true) })
local fallHead = label(fallen, "", 32, off(0, 8), off(480, 38), P.red, CENTER)
local fallText = label(fallen, "", 18, off(20, 46), off(440, 26), P.text, CENTER)
local fallBar = Bars.new(fallen, { w = 432, h = 24, pos = off(24, 75), color = P.red })
button(fallen, "GO HOME", P.card2, off(165, 104), off(150, 38), 18, function()
	send("leave")
end)
local fall
-- left: сколько секунд ждать помощи (nil: уже встал), k: насколько подняли 0..1, n: сколько помощников рядом
function Ui.fallen(left, k, n)
	fall = left and { till = os.clock() + left, max = fall and fall.max or left, k = k or 0, n = n or 0 } or nil
	fallen.Visible = fall ~= nil
end
local function fallStep()
	if not fall then
		return
	end
	local left = math.max(0, fall.till - os.clock())
	local up = fall.n > 0
	fallHead.Text = up and "A TEAMMATE IS HELPING!" or "YOU ARE DOWN  " .. math.ceil(left)
	fallHead.TextColor3 = up and P.green or P.red
	fallText.Text = up and "Hold on, almost there" or "A teammate standing close revives you"
	fallBar.color = up and P.green or P.red
	fallBar:set(up and fall.k or left / fall.max, true)
end
button(dHud, "LEAVE", P.red, UDim2.new(1, -126, 0, 64), off(110, 44), 20, function()
	send("leave")
end)

function Ui.dungeon(on)
	dHud.Visible = on
	left.Visible = not on
	top.Visible = not on
	goal.Visible = not on
	feed.Visible = not on
	upBtn.Visible = not on
	bossHp.b.Visible = false
	bossHp.bar:cover(nil)
	-- героя может ещё не быть (equipped = ""): тогда значок пустой, но бой начинается
	local hero = on and state and Heroes.ById[state.equipped]
	if hero then
		myHp.key = nil -- вещи могли поменяться
		badge(myHp, hero.id, nil, Heroes.rarity(hero.id, state.heroes[hero.id]).color)
	end
	waveText.Text = on and "Get ready!" or ""
	Ui.toggle(nil)
	goal.Visible = not on
end
function Ui.dungeonWave(i)
	waveText.Text = i.text or (i.boss and "" or "WAVE " .. i.wave .. " / " .. i.waves)
end
-- now: сразу, без следа удара (бой начался)
function Ui.dungeonHp(hp, max, now)
	local k = math.clamp(hp / max, 0, 1)
	myHp.bar:set(k, now)
	myHp.t.Text = math.ceil(hp) .. " / " .. math.ceil(max)
end
function Ui.bossBar(name, hp, max, color)
	local was = bossHp.b.Visible
	bossHp.b.Visible = hp > 0
	bossHp.bar.color = color
	bossHp.bar:set(hp / max, not was)
	if hp > 0 and not was then
		bossHp.bar:rise()
	end
	bossHp.t.Text = name
	bossNum.Text = fmt(math.ceil(hp)) .. "  " .. math.ceil(hp / max * 100) .. "%"
end
-- чья это полоска. id: герой (босс данжа), face: знак мирового босса, marks: на каких долях здоровья он злится
function Ui.bossLook(id, face, color, marks)
	badge(bossHp, id, face, color)
	bossHp.bar:mark(marks)
end
-- щит держит свита: полоска стальная, пока её не добьют
function Ui.bossShield(on)
	bossHp.bar:cover(on and hex("9FB4D8") or nil)
end

-------------------------------------------------------------------------------
if RunService:IsStudio() then
	-- видно только в Studio: быстро проверить игру
	for i, t in { { "TEST 💰", "coins" }, { "TEST 🦸", "hero" }, { "TEST ⚔️", "gate" }, { "TEST 🌍", "world" }, { "TEST ⚓", "boss", "morrow" }, { "TEST 👑", "loot" }, { "TEST 👺", "evo" }, { "NO CD: OFF", "nocd" } } do
		local b = button(root, t[1], P.card2, UDim2.new(1, -112, 1, -96 - i * 42), off(100, 36), 16, function()
			send("test", t[2], t[3])
		end)
		if t[2] == "nocd" then -- NO COOLDOWN: на кнопке видно, включено ли
			b.TextSize = 14
			local me, was = game:GetService("Players").LocalPlayer, nil
			spinning[b] = function()
				local on = me:GetAttribute("NoCooldown") == true
				if on ~= was then
					was = on
					b.Text = on and "NO CD: ON" or "NO CD: OFF"
					b.BackgroundColor3 = on and P.green or P.card2
				end
			end
		end
	end
end

-- на время катсцены кнопки и полоски прячутся
function Ui.hide(on)
	root.Visible = not on
end

function Ui.step(dt)
	Bars.step(dt)
	charmStep()
	illStep()
	fallStep()
	willStep()
	iconStep()
	for _, pose in spinning do
		pose(dt)
	end
	if Ui.open == "ink" then
		inkPose(os.clock())
	end
	if overlay.Visible then
		rays.Rotation += dt * 14
	end
	if state and os.clock() - (Ui.tickAt or 0) > 1 then
		Ui.tickAt = os.clock()
		-- таймер зелий
		local lines = {}
		for _, it in Npcs.Items do
			local t = boostLeft(it.id)
			if t > 0 then
				table.insert(lines, it.icon .. " " .. clock(t))
			end
		end
		boostText.Text = table.concat(lines, "   ")
		if Ui.open == "merchant" then
			drawMerchant()
		end
	end
end

function Ui.init(sender)
	send = sender
	gui.Parent = player:WaitForChild("PlayerGui")
	rescale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)
	Ui.setAuto(false)
end

return Ui
