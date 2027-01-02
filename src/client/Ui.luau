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
local Skin = require(script.Parent.Skin)

local Ui = { open = nil, busy = false, alerts = {} }
local player = Players.LocalPlayer
local send, state
local hex = Color3.fromHex
local P = Skin.P
Ui.P = P
local make, corner, stroke, off, label, button, setBtn, plate = Skin.make, Skin.corner, Skin.stroke, Skin.off, Skin.label, Skin.button, Skin.setBtn, Skin.plate
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right
function Skin.click()
	Fx.sound("ui")
end

function Skin.glow()
	return Textures.live("soft_glow") and Textures.id("soft_glow") or nil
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
		Name = "hero:" .. id .. (opts.bust and "" or "+"), Parent = parent, Position = pos, Size = box, BackgroundTransparency = 1,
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
	elseif sheet == "wares" then
		local n = table.find(Trinkets.Wares, id)
		col, row = (n - 1) % 5 + 1, (n - 1) // 5 + 1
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
	local max = sheet ~= "wares" and small and (touch and 7 or 10) or sheet == "ores" and Trinkets.Phone + 4 or touch and Trinkets.PhoneRelic or nil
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
	local list = sheet == "loot" and Trinkets.treasure(id) or sheet == "wares" and Trinkets.ware(id) or sheet == "ores" and Trinkets.ore(id, Worlds.Ores[id].color) or Trinkets.relic(id)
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
	if Ui.wills then
		Ui.wills()
	end
end

-------------------------------------------------------------------------------
-- Верх: слой, глубина и путь до ядра
local top = plate(root, UDim2.new(0.5, 0, 0, 10), off(560, 76), P.bg, { r = 22, rim = P.gold, th = 3, tr = 0.08, deep = true })
Skin.corners(top, P.gold, 14, -4)
top.AnchorPoint = Vector2.new(0.5, 0)
local topWorld = label(top, "", 24, off(22, 8), off(330, 30))
local topDepth = label(top, "", 26, off(300, 7), off(238, 32), P.yellow, RIGHT)
local barFill, barBack = Skin.meter(top, off(20, 46), off(520, 18), P.yellow, 0)
-- зарубки: где начинается следующий слой
local notches = make("Frame", { Parent = barBack, Name = "Notches", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 3 })
local notchWorld
local function notch(world)
	if notchWorld == world then
		return
	end
	notchWorld = world
	notches:ClearAllChildren()
	for i, l in Worlds.List[world].layers do
		if i > 1 then
			make("Frame", { Parent = notches, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.fromScale(l.from / Config.Layers, 0), Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = Skin.WHITE, BackgroundTransparency = 0.65 })
		end
	end
end
local goal = label(root, "", 20, UDim2.new(0.5, 0, 0, 94), off(640, 36), P.text, CENTER)
goal.AnchorPoint, goal.BackgroundColor3, goal.BackgroundTransparency = Vector2.new(0.5, 0), P.line, 0.45
Skin.round().Parent = goal

-- модели ещё собираются: n наборов впереди. Первым готов герой игрока, играть можно сразу
local builds = label(root, "", 15, UDim2.new(1, -16, 1, -6), off(300, 22), P.dim, RIGHT)
builds.AnchorPoint = Vector2.new(1, 1)
function Ui.loading(n)
	builds.Text = n > 0 and "Loading models... " .. n or ""
end

-- Слева: монеты, сила и меню
local left = make("Frame", { Parent = root, Position = UDim2.new(0, 18, 0.5, -44), AnchorPoint = Vector2.new(0, 0.5), Size = off(222, 400), BackgroundTransparency = 1 })
local function purse(y, h, ware, color, size)
	local f = plate(left, off(14, y), off(200, h), P.bg, { r = 18, tr = 0.1, deep = true })
	make("Frame", { Parent = f, Name = "Rule", Size = UDim2.new(0, 3, 1, 0), BackgroundColor3 = color }, { Skin.round() })
	icon(f, "wares", ware, off(8, 3), off(h - 6, h - 6))
	return label(f, "0", size, off(h + 4, 0), off(184 - h, h), color)
end
local coinText = purse(0, 50, "coin", P.yellow, 28)
local powerText = purse(62, 42, "power", hex("FF9A7A"), 23)

local badges = {}
local function menuButton(i, ware, text, color, name)
	local b = button(left, "", color:Lerp(P.bg, 0.66), off(((i - 1) % 2) * 108, 120 + math.floor((i - 1) / 2) * 112), off(100, 102), 18, function()
		Ui.toggle(name)
	end)
	Skin.halo(b, 50, 38, 92, color:Lerp(Skin.WHITE, 0.3), 1)
	icon(b, "wares", ware, off(18, 6), off(64, 64))
	Skin.rule(b, off(10, 97), off(80, 2), color:Lerp(Skin.WHITE, 0.35), true)
	label(b, text, 20, off(0, 66), off(100, 26), nil, CENTER)
	local dot = make("TextLabel", { Parent = b, Position = off(78, -10), Size = off(32, 32), BackgroundColor3 = P.red, Text = "!", Font = Skin.Font, TextSize = 22, TextColor3 = P.text, Visible = false, ZIndex = 3 }, { Skin.round(), stroke(3, nil, true) })
	badges[name] = dot
end
menuButton(1, "hero", "Heroes", P.blue, "heroes")
menuButton(2, "shop", "Shop", P.purple, "shop")
menuButton(3, "crown", "Loot", hex("D3223C"), "loot")
-- активные зелья рядом с кнопками: картинка и сколько осталось
local boostChips = {}
for i, id in { "speed", "luck", "might", "gold" } do
	local f = plate(left, off(108, 232 + (i - 1) * 27), off(100, 24), P.bg, { r = 12, rim = Npcs.ItemById[id].color, th = 2, tr = 0.1 })
	icon(f, "wares", id, off(-2, -4), off(32, 32))
	boostChips[id] = { f = f, t = label(f, "", 16, off(34, 0), off(64, 24), P.text) }
	f.Visible = false
end
local boostAt = 0 -- когда пришло состояние: от него считаем оставшееся время

-- Снизу: скиллы
local bar = make("Frame", { Parent = root, BackgroundTransparency = 1, AnchorPoint = touch and Vector2.new(1, 1) or Vector2.new(0.5, 1), Position = touch and UDim2.new(1, -170, 1, -16) or UDim2.new(0.5, 0, 1, -16), Size = off(touch and 330 or 440, 96) })
local skillBtns = {}
local KEYS = { "Q", "E", "R", "F", "G" }
local function skillButton(i, x)
	local b = button(bar, "", P.card, off(x, 0), off(104, 100), 18, function()
		Ui.onSkill(i)
	end)
	b.ClipsDescendants = false
	local cool = make("Frame", { Parent = b, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = P.line, BackgroundTransparency = 0.28, ZIndex = 3 }, { corner(20) })
	-- клавиша на тёмной плашке
	local key = label(b, KEYS[i], 32, off(27, 10), off(50, 40), P.yellow, CENTER)
	key.BackgroundColor3, key.BackgroundTransparency, key.ZIndex = P.line, 0.5, 4
	corner(13).Parent = key
	local name = label(b, "", 15, off(2, 52), off(100, 38), nil, CENTER)
	name.ZIndex = 4
	-- сколько секунд до готовности
	local wait = label(b, "", 42, off(0, 0), off(104, 92), P.text, CENTER)
	wait.ZIndex = 5
	-- замок: пока герой обезоружен или оглушён, кнопка закрыта
	local lock = make("TextLabel", { Parent = b, Size = UDim2.fromScale(1, 1), BackgroundColor3 = P.bg, BackgroundTransparency = 0.08, Text = "🔒", TextSize = 34, Font = Skin.Font, TextColor3 = P.text, ZIndex = 6, Visible = false }, { corner(20), stroke(3, hex("7FA6E8"), true) })
	skillBtns[i] = { b = b, cool = cool, name = name, key = key, lock = lock, wait = wait }
end
skillButton(1, 0)
skillButton(2, 112)
skillButton(3, 224)
skillButton(4, 336)
skillButton(5, 448) -- пробуждение
if touch then
	local fifth = skillBtns[5].b
	Skin.place(fifth, off(0, -108)) -- на телефоне в ряд не влезет: стоит над первой
end
-- ЗНАЧОК ПАССИВКИ слева от скиллов: картинка именной реликвии и её счёт. Виден, только если реликвия выкована
local charm = make("Frame", { Parent = bar, Position = off(-90, 8), Size = off(80, 88), BackgroundColor3 = P.bg, BackgroundTransparency = 0.05, Visible = false }, { corner(18), Skin.soft(true) })
local charmStroke = stroke(3, nil, true)
charmStroke.Parent = charm
local charmText = label(charm, "", 16, off(0, 63), off(80, 22), P.text, CENTER)
local charmPic, charmId, charmFrom, charmTill, charmMost
local function charmSet(text, hot)
	charmText.Text = text
	charmText.TextColor3 = hot and P.yellow or P.text
	charm.BackgroundColor3 = hot and Relics.Sig[charmId].color:Lerp(P.bg, 0.45) or P.bg
end
-- что писать, когда ничего не происходит
local REST = { Bozzo = "0 / 5", Tazo = "+0%", Skarn = "0 / 4", Tilda = "READY", Bramble = "seeds 0", Rukko = "cold", Selka = "READY", Hodrek = "no cracks", Tolm = "0 / 10", Neva = "0 / 3", Korrag = "HEAVY" }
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
	charmPic = icon(charm, "relics", id, off(10, 3), off(60, 60))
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
	elseif ev == "weight" then
		charmFrom, charmTill, charmMost = ev, os.clock() + n[1], n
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
		elseif charmFrom == "weight" then
			charmSet("+" .. math.floor(charmMost[2] * (1 - left / charmMost[1])) .. "%", false)
		elseif charmFrom == "wait" then
			charmSet(math.ceil(left) .. " s", false)
		end
	end
end

local autoBtn = button(bar, "AUTO\nOFF", P.card, off(224, 0), off(98, 100), 18, function()
	Ui.onAuto()
end)
autoBtn.TextYAlignment = Enum.TextYAlignment.Bottom
make("UIPadding", { Parent = autoBtn, PaddingBottom = UDim.new(0, 14) })
icon(autoBtn, "wares", "auto", off(27, 0), off(44, 44))
local upBtn = button(bar, "", hex("24506A"), touch and off(224, -84) or off(330, 0), touch and off(98, 76) or off(98, 100), 20, function()
	send("lift", 0)
end)
icon(upBtn, "wares", "up", touch and off(27, 2) or off(23, 6), touch and off(44, 44) or off(52, 52))
label(upBtn, "Surface", 19, UDim2.new(0, 0, 1, touch and -32 or -40), off(98, 24), nil, CENTER)
-- третья и четвёртая кнопки есть только у героев с тремя и четырьмя скиллами: остальные кнопки сдвигаются
local barN
local function layoutBar(n)
	if barN == n then
		return
	end
	barN = n
	local x = (touch and math.min(n, 4) or n) * 112
	skillBtns[3].b.Visible, skillBtns[4].b.Visible, skillBtns[5].b.Visible = n > 2, n > 3, n > 4
	bar.Size = off(x + (touch and 106 or 216), 100)
	Skin.place(autoBtn, off(x, 0))
	Skin.place(upBtn, touch and off(x, -84) or off(x + 106, 0))
	Ui.wills()
end
-- ВОЛИ мировых боссов: ряд кнопок справа внизу (на телефоне над скиллами). Видны только надетые. Внутри знак, клавиша, перезарядка и сколько ещё действует
local WILL = touch and 68 or 76
local willBar = make("Frame", { Parent = root, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = touch and UDim2.new(1, -296, 1, -120) or UDim2.new(1, -14, 1, -16), Size = off(WILL * 3 + 12, WILL) })
-- ряд скиллов длинный (пять скиллов), а экран узкий: кнопки воль стояли поверх Surface. Сдвигаем весь ряд влево ровно настолько, чтобы не задеть их
function Ui.wills()
	if touch then
		return
	end
	local cam = workspace.CurrentCamera
	local wide = (cam and cam.ViewportSize.X or 1280) * root.Size.X.Scale
	local long = bar.Size.X.Offset
	local over = math.max(0, wide / 2 + long / 2 - (wide - WILL * 3 - 38))
	bar.Position = UDim2.new(0.5, -math.min(over, math.max(0, (wide - long) / 2 - 12)), 1, -16)
end
layoutBar(2)
local willBtns = {}
for _, t in Treasures.Buttons do
	local b = make("TextButton", { Parent = willBar, Text = "", Size = off(WILL, WILL), BackgroundColor3 = t.color:Lerp(P.bg, 0.55), AutoButtonColor = true, Visible = false }, { corner(20), Skin.soft(true) })
	local rim = stroke(3, t.color, true)
	rim.Parent = b
	b.Activated:Connect(function()
		Ui.onWill(t.id)
	end)
	local cool = make("Frame", { Parent = b, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0), BackgroundColor3 = P.line, BackgroundTransparency = 0.25, ZIndex = 3 }, { corner(20) })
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
	hitBtn = make("TextButton", { Parent = root, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -186, 1, -206), Size = off(112, 112), BackgroundColor3 = P.red, Text = "👊", TextSize = 54, Font = Skin.Font }, { corner(56), stroke(4, nil, true) })
end
Ui.hitButton = hitBtn

-- Лента добычи справа
local feed = make("Frame", { Parent = root, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.27, 0), Size = off(300, 250), BackgroundTransparency = 1 }, {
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
		local row = make("Frame", { Parent = feed, Size = off(300, ore and 40 or 30), BackgroundTransparency = 1 })
		local o = label(row, "", 24, off(0, 0), UDim2.new(1, -44, 1, 0), color, RIGHT)
		if ore then
			icon(row, "ores", id, UDim2.new(1, -40, 0, 0), off(40, 40))
		else
			icon(row, "wares", "coin", UDim2.new(1, -36, 0, -1), off(32, 32))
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

local toastBox = label(root, "", 32, UDim2.new(0.5, 0, 0.66, 0), off(860, 84), P.text, CENTER)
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
-- затемнение за окном: взгляд сразу на нём
local veil = make("Frame", { Parent = root, Name = "Veil", Size = UDim2.fromScale(1, 1), BackgroundColor3 = P.line, BackgroundTransparency = 0.42, Visible = false, ZIndex = 9 })
local WIDE, TALL = 1064, 516 -- место внутри окна
local purses = {} -- кошельки в шапках
local function panel(name, title, color, ware, sub)
	local lit = color:Lerp(Skin.WHITE, 0.3)
	local f = make("Frame", { Parent = root, Name = name, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0.5, 8), Size = off(1100, 628), BackgroundColor3 = P.bg, BackgroundTransparency = 0.02, Visible = false, ZIndex = 10, Active = true }, { corner(22), stroke(3, lit:Lerp(P.edge, 0.55), true), Skin.soft(), make("UIScale", { Name = "Open" }) })
	-- шапка: цвет окна тает вправо, под ней тонкая линия, по углам окна золотые штрихи
	make("Frame", { Parent = f, Position = off(3, 3), Size = off(1094, 78), BackgroundColor3 = color:Lerp(P.bg, 0.25) }, {
		corner(20), make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.9), NumberSequenceKeypoint.new(1, 1) }) }),
	})
	Skin.rule(f, off(18, 81), off(WIDE, 2), lit)
	Skin.corners(f, P.gold, 22, -5)
	Skin.halo(f, 56, 42, 118, lit, 1)
	icon(f, "wares", ware, off(20, 7), off(70, 70))
	label(f, title, 38, off(106, 12), off(560, 40))
	label(f, sub, 17, off(107, 51), off(620, 22), P.dim)
	local wallet = plate(f, off(806, 20), off(200, 44), P.line, { r = 16, tr = 0.25 })
	icon(wallet, "wares", "coin", off(8, 5), off(34, 34))
	purses[name] = label(wallet, "0", 25, off(52, 0), off(140, 44), P.yellow)
	button(f, "✕", P.card2, off(1024, 20), off(56, 44), 26, function()
		Ui.toggle(nil)
	end)
	local body = make("Frame", { Parent = f, Position = off(18, 96), Size = off(WIDE, TALL), BackgroundTransparency = 1 })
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
		local was = p.f.Visible
		p.f.Visible = n == name
		if n == name and not was then
			p.f.Open.Scale = 0.86
			game:GetService("TweenService"):Create(p.f.Open, TweenInfo.new(0.24, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = 1 }):Play()
		end
	end
	veil.Visible = name ~= nil
	goal.Visible = name == nil
	left.Visible = name == nil and not Ui.fighting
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
local hBody = panel("heroes", "HEROES", P.blue, "hero", "Pick your hero, level up and gear up")
local hGrid = scroller(hBody, off(0, 0), off(650, 448), off(150, 180), off(9, 10))
local hLoot = button(hBody, "TREASURES", hex("7E2338"), off(4, 458), off(630, 56), 24, function()
	Ui.toggle("loot")
end)
icon(hLoot, "wares", "crown", off(14, 2), off(48, 48))
local hInfo = plate(hBody, off(660, 0), off(404, 516), P.card, { r = 24, rim = P.line })
local picked, hSig, infoSig
local entered -- чей выход уже показали: окно перерисовывается часто, а герой выходит один раз

local Evolve = require(script.Parent.Evolve)(Ui, { make = make, label = label, button = button, setBtn = setBtn, portrait = portrait, icon = icon, corner = corner, stroke = stroke, off = off, P = P, Fx = Fx })
local function drawHeroGrid()
	local sig = state.equipped .. state.world .. (picked or "") .. Evolve.sig(state)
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
		local mine = h.id == picked
		local b = make("TextButton", { Parent = hGrid, Text = "", LayoutOrder = evo and Evolve.order(h) or i * 10 - (e and h.world == Heroes.home(state.world) and state.world > 1 and 1000 or 0), -- герои этого мира первыми
			 BackgroundColor3 = e and rar.color:Lerp(P.card, 0.68) or P.card, AutoButtonColor = true }, {
			corner(18), stroke(mine and 5 or 3, mine and P.yellow or e and rar.color:Lerp(P.edge, 0.35) or P.edge, true), Skin.soft(true),
		})
		if e then
			Skin.halo(b, 75, 66, 130, rar.color:Lerp(Skin.WHITE, 0.35), 1.1)
		end
		portrait(b, h.id, off(8, 4), off(134, 122), { bust = true, dark = not e, loot = Evolve.outfit(h.id, e) })
		-- подпись на тёмной полке
		make("Frame", { Parent = b, Position = off(6, 122), Size = off(138, 52), BackgroundColor3 = P.line, BackgroundTransparency = 0.35 }, { corner(13) })
		label(b, e and h.id or "???", 21, off(0, 124), off(150, 26), nil, CENTER)
		label(b, e and ("Lv " .. e.l .. (e.s > 0 and "  ★" .. e.s or "")) or rar.name, 16, off(0, 148), off(150, 22), e and P.yellow or rar.color, CENTER)
		if h.id == state.equipped then
			Skin.tag(b, "PLAYING", P.green, off(8, 8), off(84, 24), 14)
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
	-- сцена героя: свет его редкости
	plate(hInfo, off(8, 8), off(388, 182), rar.color:Lerp(P.card, 0.7), { r = 18, rim = rar.color:Lerp(P.edge, 0.3), deep = true })
	Skin.halo(hInfo, 92, 100, 200, rar.color:Lerp(Skin.WHITE, 0.4), 1.2)
	portrait(hInfo, h.id, off(12, 10), off(160, 178), { dark = not e, live = e ~= nil, enter = e ~= nil and entered ~= h.id, loot = Evolve.outfit(h.id, e, outfit) })
	entered = e and h.id or entered
	label(hInfo, e and h.id or "???", 36, off(178, 14), off(212, 40))
	Skin.tag(hInfo, rar.name:upper(), rar.color:Lerp(P.line, 0.25), off(178, 56), off(138, 25), 15)
	-- герой из прошлого мира: сразу видно, что здесь он слабый
	local weak = e ~= nil and old < 1
	label(hInfo, weak and "⚠ OLD WORLD: " .. math.floor(old * 100 + 0.5) .. "% POWER" or h.title, 16, off(180, 84), off(210, 22), weak and P.red or P.text)
	if not e then
		label(hInfo, "Find a " .. rar.name .. " dungeon underground and beat the boss to free this hero!", 25, off(30, 230), off(344, 150), P.dim, CENTER)
		return
	end
	-- большие числа: сила и здоровье
	for i, q in { { "power", fmt(Balance.power(h.id, e, state.world)), hex("FFB08F") }, { "heart", fmt(Balance.maxHp(h.id, e, state.world) * (1 + Treasures.bonus(state, "hp"))), hex("FF9AA8") } } do
		local f = make("Frame", { Parent = hInfo, Position = off(178 + (i - 1) * 106, 112), Size = off(100, 34), BackgroundColor3 = P.line, BackgroundTransparency = 0.35 }, { Skin.round() })
		icon(f, "wares", q[1], off(-2, -2), off(38, 38))
		label(f, q[2], 19, off(38, 0), off(60, 34), q[3])
	end
	label(hInfo, string.rep("★", e.s) .. string.rep("☆", Config.MaxStars - e.s), 24, off(178, 152), off(150, 30), P.yellow)
	-- мир 2: осколок пробуждает героя навсегда
	local V = Treasures.Shard
	if e.woke then
		local works = state.world == V.world
		Skin.tag(hInfo, works and "◆ AWAKENED" or "◆ ONLY IN WORLD 2", V.color, off(16, 158), off(150, 26), works and 15 or 12)
	elseif (state.shards or 0) > 0 then
		button(hInfo, "◆ AWAKEN  x" .. state.shards, V.color, off(14, 150), off(154, 36), 17, function()
			Ui.askAwaken(h.id)
		end)
	end
	-- десять делений до прорыва: каждый десятый уровень даёт рывок силы и скиллы чаще
	local L = Balance.Level
	label(hInfo, "Lv " .. e.l .. " / " .. Balance.levelCap(state.unlocked), 20, off(14, 196), off(116, 28), P.yellow)
	for i = 1, L.every do
		make("Frame", { Parent = hInfo, Position = off(134 + (i - 1) * 26, 203), Size = off(i == L.every and 25 or 22, 14),
			BackgroundColor3 = i <= e.l % L.every and P.yellow or i == L.every and P.orange or P.bg }, { corner(6), stroke(2, P.line, true), Skin.soft() })
	end
	-- скиллы: клавиша, имя, сила
	for i, sk in h.skills do
		local shut, wide = Heroes.sealed(h.id, e, i), i == 5 or #h.skills == 3 and i == 3
		local w = wide and 380 or 186
		local f = make("Frame", { Parent = hInfo, Position = off(12 + (i - 1) % 2 * 194, 230 + (i - 1) // 2 * 33), Size = off(w, 29), BackgroundColor3 = Heroes.Elements[h.element][1]:Lerp(P.bg, 0.82) }, { corner(9), Skin.soft() })
		label(f, shut and "🔒" or KEYS[i], 18, off(2, 0), off(26, 29), P.yellow, CENTER)
		label(f, shut and sk.name .. ": evolve to open" or sk.name, 14, off(31, 0), off(w - 72, 29))
		label(f, shut and "" or "x" .. sk.mult, 15, off(w - 46, 0), off(40, 29), hex("FFB08F"), RIGHT)
	end
	for i, slot in Relics.Slots do
		local r = e.r[slot] and Relics.ById[e.r[slot]]
		local b = button(hInfo, "", r and r.color:Lerp(P.card, 0.68) or P.bg, off(104 + (i - 1) * 73, 332), off(67, 80), 14, function()
			if r then
				send("unslot", h.id, slot)
			else
				Ui.toast("Visit the Relic Smith in the tavern to craft relics")
			end
		end)
		-- пустое место: тёмный силуэт первой реликвии этого вида
		icon(b, "gear", r and r.id or slot .. 1, off(9, 3), off(49, 47), r == nil)
		local k = r and Balance.relicOld(r.world, state.world) or 1 -- реликвия прошлого мира здесь слабее
		label(b, r and "+" .. math.floor(r.bonus * k + 0.5) .. "%" or "empty", 15, off(0, 48), off(67, 22), r and (k < 1 and P.red or P.yellow) or P.dim, CENTER)
	end
	-- именная реликвия: крупнее остальных, нажатие рассказывает про пассивку
	local d, lv = Relics.Sig[h.id], e.sig or 0
	if d then
		local b = button(hInfo, "", lv > 0 and d.color:Lerp(P.card, 0.66) or P.bg, off(12, 332), off(86, 80), 14, function()
			Ui.toast(d.passive .. ": " .. Relics.sigText(h.id, lv) .. (lv == 0 and ". Forge it at the Relic Smith!" or ""), d.color)
		end)
		icon(b, "relics", h.id, off(15, 1), off(56, 54), lv == 0)
		label(b, lv > 0 and "Lv " .. lv or "forge", 16, off(0, 49), off(86, 22), lv > 0 and P.yellow or P.dim, CENTER)
	end
	local cost = Balance.levelCost(h.id, e.l, e)
	local jump = (e.l + 1) % L.every == 0
	local maxed = e.l >= Balance.levelCap(state.unlocked)
	local can = state.coins >= cost and not maxed
	local b1 = button(hInfo, "", P.green, off(12, 418), off(208, 48), 17, function()
		send("level", h.id, 1)
	end)
	setBtn(b1, maxed and (state.unlocked < #Worlds.List and "MAX! Open\nthe next world" or "MAX LEVEL") or (jump and "BREAKTHROUGH" or "LEVEL UP") .. string.format("  +%d%%\n%s coins", (Balance.levelPower(e.l + 1) / Balance.levelPower(e.l) - 1) * 100 + 0.5, fmt(cost)), jump and P.orange or P.green, can)
	local b2 = button(hInfo, "", P.green, off(226, 418), off(70, 48), 20, function()
		send("level", h.id, "max")
	end)
	setBtn(b2, "MAX", P.green, can)
	local b3 = button(hInfo, "", P.orange, off(302, 418), off(90, 48), 17, function()
		send("best", h.id)
	end)
	setBtn(b3, "BEST\nGEAR", P.orange, true)
	local on = state.equipped == h.id
	-- может эволюционировать: в нижнем ряду три кнопки вместо двух
	local evo = h.evolve ~= nil and not e.evo
	local w = evo and 122 or 187
	if evo then
		local go = Balance.evolveNeeds(state, h.id) == nil
		local b = button(hInfo, "", hex("D3122C"), off(141, 470), off(w, 42), 20, function()
			picked = Evolve.key(h.id)
			Ui.render()
		end)
		setBtn(b, go and "✨ EVOLVE" or "EVOLVE", hex("D3122C"), true)
	end
	local b4 = button(hInfo, "", P.blue, off(12, 470), off(w, 42), evo and 15 or 18, function()
		send("equip", h.id)
	end)
	setBtn(b4, on and "PLAYING NOW" or "PLAY AS " .. h.id:upper(), P.blue, not on)
	-- как выглядеть с этим героем: обычно свой скин Roblox, модель героя надевают по желанию
	local worn = state.costume and state.costume[h.id] == true
	local b5 = button(hInfo, "", P.purple, off(392 - w, 470), off(w, 42), evo and 14 or 16, function()
		send("costume", h.id, not worn)
	end)
	setBtn(b5, worn and "TAKE OFF HERO LOOK" or "WEAR HERO LOOK", worn and P.orange or P.purple, true)
end

-- СОКРОВИЩА мировых боссов: сверху три воли, снизу вещи. Чего нет, видно силуэтом и с шансом
local tBody = panel("loot", "TREASURES", hex("7E2338"), "crown", "World Bosses drop them. Wear them for real power")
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
		local c = plate(tBody, off((i - 1) * 358, 0), off(348, 214), P.card:Lerp(t.color, have and 0.28 or 0.06), { r = 22, rim = on and P.yellow or t.color:Lerp(Skin.WHITE, have and 0.25 or 0), th = on and 5 or 3, deep = true })
		Skin.halo(c, 66, 66, 124, t.lit, have and 1.3 or 0.4)
		icon(c, "loot", t.id, off(10, 10), off(112, 112), not have)
		label(c, t.name, 28, off(130, 10), off(210, 34), have and t.lit or P.dim)
		label(c, t.text, 16, off(130, 46), off(208, 92), have and P.text or P.dim).TextYAlignment = Enum.TextYAlignment.Top
		if have then
			local works = Treasures.works(t, state.world)
			label(c, not works and "Only in " .. Worlds.List[t.world].name or touch and "Button above skills" or "Press " .. t.key, 18, off(16, 154), off(150, 44), works and P.yellow or P.red)
			if t.id == "iron" then
				label(c, "Color: Ink Master", 14, off(16, 128), off(180, 22), t.lit)
			end
			wearButton(c, t, off(180, 152), off(152, 48))
		else
			Skin.tag(c, odds .. " from " .. Balance.WBById[t.boss].short, P.line, off(16, 160), off(316, 36), 18)
		end
	end
	local wide = math.floor((1064 + 10) / (#Treasures.Gear + 1)) - 10 -- карточки вещей и осколка на всю ширину окна, сколько бы их ни было
	for i, t in Treasures.Gear do
		local have = state.loot[t.id] == true
		local on = state.worn[t.id] == true
		local boss = Balance.WBById[t.boss].short
		local c = plate(tBody, off((i - 1) * (wide + 10), 226), off(wide, 290), P.card:Lerp(t.color, have and 0.26 or 0.06), { r = 22, rim = on and P.yellow or t.color:Lerp(Skin.WHITE, have and 0.2 or 0), th = on and 5 or 3, deep = true })
		Skin.tag(c, Treasures.SlotName[t.slot], P.line, off(10, 10), off(70, 24), 14)
		Skin.halo(c, wide / 2, 82, 150, t.color:Lerp(Skin.WHITE, 0.3), have and 1.3 or 0.4)
		icon(c, "loot", t.id, off(wide / 2 - 66, 14), off(132, 132), not have)
		label(c, t.name, 23, off(4, 148), off(wide - 8, 30), have and P.text or P.dim, CENTER)
		local k = Balance.relicOld(Balance.WBById[t.boss].world, state.world)
		label(c, t.text .. (k < 1 and "\n" .. math.floor(k * 100 + 0.5) .. "% strength here" or ""), 16, off(8, 178), off(wide - 16, 48), k < 1 and P.red or have and P.green or P.dim, CENTER)
		if have then
			wearButton(c, t, off(wide / 2 - 90, 232), off(180, 46))
		else
			Skin.tag(c, odds .. " from " .. boss, P.line, off(16, 238), off(wide - 32, 34), 15)
		end
	end
	-- осколок мира 2: его тратят на героя
	local t, n = Treasures.Shard, state.shards or 0
	local c = plate(tBody, off(#Treasures.Gear * (wide + 10), 226), off(wide, 290), P.card:Lerp(t.color, n > 0 and 0.3 or 0.1), { r = 22, rim = n > 0 and t.lit or t.color, th = n > 0 and 5 or 3, deep = true })
	Skin.tag(c, "WORLD 2", P.line, off(10, 10), off(84, 24), 14)
	Skin.halo(c, wide / 2, 82, 150, t.lit, n > 0 and 1.4 or 0.5)
	icon(c, "loot", t.id, off(wide / 2 - 66, 14), off(132, 132), n == 0)
	if n > 0 then
		label(c, "x" .. n, 32, off(wide - 74, 104), off(62, 36), P.yellow, CENTER)
	end
	label(c, t.name, 23, off(4, 148), off(wide - 8, 30), n > 0 and t.lit or P.dim, CENTER)
	label(c, "Awakens one hero forever\n" .. odds .. (sure > 1 and ", sure in " .. sure .. " wins" or ", sure next win"), 15, off(4, 178), off(wide - 8, 48), n > 0 and P.text or P.dim, CENTER)
	local use = button(c, "", t.color, off(wide / 2 - 90, 232), off(180, 46), 18, function()
		if (state.shards or 0) > 0 then
			Ui.toggle("heroes")
			Ui.toast("Pick a hero and press AWAKEN", t.lit)
		end
	end)
	setBtn(use, "CHOOSE HERO", t.color, n > 0)
end

-- КУЗНИЦА
local fBody = panel("forge", "RELIC SMITH", P.orange, "anvil", "Forge relics from ore. Hero relics teach a passive")
local fGrid = scroller(fBody, off(0, 0), off(724, 516), off(349, 158), off(10, 10))
plate(fBody, off(734, 0), off(330, 516), P.card, { r = 22 })
label(fBody, "YOUR ORES", 22, off(752, 8), off(180, 30), P.yellow)
label(fBody, "tap to sell", 16, off(900, 10), off(148, 28), P.dim, RIGHT)
local oGrid = scroller(fBody, off(740, 42), off(320, 468), off(300, 52), off(6, 7))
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
	icon(parent, "ores", need.ore, off(x, y), off(36, 36))
	label(parent, short and "x" .. need.n or (have > 999 and fmt(have) or have) .. "/" .. need.n, 18, off(x + 37, y + 4), off(short and 30 or 84, 28), have >= need.n and P.text or P.red)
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
			local c = make("Frame", { Parent = fGrid, BackgroundColor3 = P.card:Lerp(d.color, 0.13), LayoutOrder = h.id == state.equipped and -1000 or -500 + i }, { corner(18), stroke(3, d.color, true), Skin.soft(true) })
			Skin.halo(c, 44, 44, 88, d.color:Lerp(Skin.WHITE, 0.4), 1.2)
			icon(c, "relics", h.id, off(6, 6), off(76, 76))
			label(c, d.name, 21, off(88, 6), off(254, 26), d.color:Lerp(Color3.new(1, 1, 1), 0.55))
			label(c, h.id .. " · " .. d.passive .. (have > 0 and " " .. have or ""), 16, off(88, 32), off(254, 20), P.yellow)
			label(c, Relics.sigText(h.id, have, true), 14, off(88, 53), off(254, 50), P.text).TextYAlignment = Enum.TextYAlignment.Top
			if not lv then
				label(c, "MAX LEVEL", 22, off(8, 114), off(333, 34), P.green, CENTER)
			elseif w > state.unlocked then
				label(c, "Next level: open " .. Worlds.List[w].name, 18, off(8, 114), off(333, 34), P.dim, CENTER)
			else
				for k, need in cost do
					needLine(c, need, 8 + (k - 1) * 70, 113, true)
				end
				local b = button(c, "", P.orange, off(225, 108), off(114, 42), 19, function()
					send("sig", h.id)
				end)
				setBtn(b, have == 0 and "FORGE" or "UPGRADE", P.orange, can)
			end
		end
	end
	for _, r in Relics.List do
		if r.world <= state.unlocked then
			local can = canCraft(r)
			local c = make("Frame", { Parent = fGrid, BackgroundColor3 = P.card:Lerp(r.color, 0.08), LayoutOrder = (state.unlocked - r.world) * 10 }, { corner(18), stroke(3, can and P.yellow or r.color:Lerp(P.line, 0.3), true), Skin.soft(true) })
			Skin.halo(c, 42, 40, 80, r.color, 1)
			icon(c, "gear", r.id, off(6, 4), off(72, 72))
			label(c, r.name .. ((state.relics[r.id] or 0) > 0 and "  x" .. state.relics[r.id] or ""), 22, off(86, 10), off(256, 28))
			label(c, Relics.describe(r), 18, off(86, 38), off(256, 24), P.green)
			for i, need in r.cost do
				needLine(c, need, 10 + (i - 1) * 104, 108)
			end
			local b = button(c, "", P.orange, off(225, 102), off(114, 46), 22, function()
				send("craft", r.id)
			end)
			setBtn(b, "CRAFT", P.orange, can)
		end
	end
	for wi, w in Worlds.List do
		for _, ore in w.ores do
			local n = state.ores[ore.id] or 0
			if n > 0 then
				local b = make("TextButton", { Parent = oGrid, Text = "", BackgroundColor3 = P.card:Lerp(ore.color, 0.12), LayoutOrder = -wi * 10 + ore.tier, AutoButtonColor = true }, { corner(14), stroke(2, P.line, true), Skin.soft() })
				icon(b, "ores", ore.id, off(4, 1), off(50, 50))
				label(b, ore.name .. " x" .. fmt(n), 18, off(58, 0), off(154, 52))
				label(b, fmt(n * Balance.orePrice(ore)), 18, off(200, 0), off(66, 52), P.yellow, RIGHT)
				icon(b, "wares", "coin", off(270, 13), off(26, 26))
				b.Activated:Connect(function()
					Fx.sound("ui")
					send("sell", ore.id)
				end)
			end
		end
	end
end

-- МИРЫ
local wBody = panel("worlds", "NAVIGATOR", hex("22A85A"), "compass", "Travel between worlds or ride the lift")
local wSig
local function drawWorlds()
	local sig = state.world .. ":" .. state.unlocked .. ":" .. table.concat(state.best, ",")
	if sig == wSig then
		return
	end
	wSig = sig
	clear(wBody)
	for i, w in Worlds.List do
		local open, here = i <= state.unlocked, i == state.world
		local c = plate(wBody, off((i - 1) * 214, 0), off(208, 250), open and w.ground:Lerp(P.card, 0.74) or P.card, { r = 22, rim = here and P.yellow or open and w.ground:Lerp(Skin.WHITE, 0.3) or P.line, th = here and 5 or 3, deep = true })
		Skin.halo(c, 104, 58, 116, open and w.core or P.card2, 1.2)
		label(c, open and w.icon or "🔒", 62, off(0, 16), off(208, 80), nil, CENTER)
		if here then
			Skin.tag(c, "YOU ARE HERE", P.green, off(8, 8), off(112, 24), 13)
		end
		label(c, w.name, 25, off(0, 100), off(208, 32), nil, CENTER)
		if open then
			local k = state.best[i] / Config.Layers
			Skin.meter(c, off(18, 140), off(172, 14), P.yellow, k)
			label(c, state.best[i] .. " / " .. Config.Layers .. " m", 16, off(0, 156), off(208, 24), P.yellow, CENTER)
			local b = button(c, "", P.green, off(18, 190), off(172, 48), 22, function()
				send("world", i)
				Ui.toggle(nil)
			end)
			setBtn(b, here and "NEW MINE" or "TRAVEL", here and P.blue or P.green, true)
		else
			label(c, "Break the core of\n" .. Worlds.List[i - 1].name, 17, off(6, 146), off(196, 60), P.dim, CENTER)
		end
	end
	icon(wBody, "wares", "up", off(4, 262), off(38, 38))
	label(wBody, "LIFT: go back to any layer you already reached", 21, off(48, 266), off(800, 30))
	local w = Worlds.List[state.world]
	for i, l in w.layers do
		local got = state.best[state.world] >= l.from
		local b = button(wBody, "", l.color, off(((i - 1) % 5) * 214, 308 + math.floor((i - 1) / 5) * 106), off(208, 96), 20, function()
			if got then
				send("lift", i == 1 and 0 or i)
				Ui.toggle(nil)
			end
		end)
		setBtn(b, (got and "" or "🔒 ") .. l.name .. "\n" .. l.from .. " m", l.color:Lerp(Color3.new(1, 1, 1), 0.2), got)
	end
end

-- МАГАЗИН
local sBody = panel("shop", "SHOP", P.purple, "shop", "Forever boosts for your account")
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
		local owned = state.passes[key]
		local tint = ({ Coins = P.yellow, Luck = hex("3FD862"), Skills = hex("4BC8FF") })[key]
		local c = plate(sBody, off((i - 1) * 358, 0), off(348, 516), P.card:Lerp(tint, 0.13), { r = 28, rim = tint, th = 4, deep = true })
		Skin.halo(c, 174, 138, 290, tint, 1.3)
		icon(c, "wares", ({ Coins = "coin", Luck = "clover", Skills = "bolt" })[key], off(74, 38), off(200, 200))
		label(c, pass.title, 36, off(0, 256), off(348, 46), tint:Lerp(Skin.WHITE, 0.35), CENTER)
		label(c, pass.desc, 21, off(28, 306), off(292, 80), P.text, CENTER)
		local b = button(c, "", P.green, off(44, 418), off(260, 72), 32, function()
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
local mBody = panel("merchant", "MERCHANT", hex("E89A1C"), "shop", "Potions, ore and style for your coins")
local mSig

local function boostLeft(id)
	local t = state.boosts and state.boosts[id]
	return t and math.max(0, math.floor(t - (os.clock() - boostAt))) or 0
end

local function clock(sec)
	return string.format("%d:%02d", sec // 60, sec % 60)
end

local function drawMerchant()
	local sig = math.floor(state.coins) .. ":" .. state.unlocked .. ":" .. state.world
	for _, it in Npcs.Items do
		sig ..= (state.shop[it.id] and "1" or "0") .. (state.wear[it.id] and "1" or "0") .. boostLeft(it.id) .. ","
	end
	if sig == mSig then
		return
	end
	mSig = sig
	clear(mBody)
	for i, it in Npcs.Items do
		local price = Balance.shopPrice(it.id, state.unlocked, state.world)
		local owned, t = it.kind == "wear" and state.shop[it.id], boostLeft(it.id)
		local on = owned and state.wear[it.id] or t > 0
		local c = plate(mBody, off((i - 1) % 5 * 214, (i - 1) // 5 * 262), off(208, 254), P.card:Lerp(it.color, 0.15), { r = 22, rim = on and P.yellow or it.color:Lerp(Skin.WHITE, 0.25), th = on and 5 or 3, deep = true })
		Skin.halo(c, 104, 64, 136, it.color:Lerp(Skin.WHITE, 0.45), 1.2)
		icon(c, "wares", it.id, off(48, 8), off(112, 112))
		label(c, it.name, 21, off(4, 120), off(200, 28), it.color:Lerp(Skin.WHITE, 0.6), CENTER)
		if it.kind == "crate" then
			-- что внутри видно сразу: без случайностей
			for k, n in Balance.Crate do
				icon(c, "ores", Worlds.List[state.world].ores[k].id, off(10 + (k - 1) * 64, 150), off(36, 36))
				label(c, "x" .. n, 17, off(44 + (k - 1) * 64, 154), off(30, 28))
			end
		else
			label(c, it.desc, 15, off(10, 148), off(188, 40), P.text, CENTER)
		end
		if t > 0 then
			Skin.tag(c, clock(t), P.green, off(132, 10), off(66, 26), 16)
		elseif it.kind == "potion" then
			Skin.tag(c, "5 MIN", P.line, off(138, 10), off(60, 24), 14)
		elseif owned then
			Skin.tag(c, "OWNED", P.green, off(128, 10), off(70, 24), 14)
		end
		if owned then
			local b = button(c, "", P.green, off(14, 196), off(180, 46), 22, function()
				send("wear", it.id, not on)
			end)
			setBtn(b, on and "TAKE OFF" or "PUT ON", on and P.card2 or P.green, true)
		else
			local b = button(c, "", P.green, off(14, 196), off(180, 46), 23, function()
				send("buy", it.id)
			end)
			setBtn(b, (t > 0 and "+5 MIN  " or "") .. fmt(price), P.green, state.coins >= price)
			icon(b, "wares", "coin", off(6, 2), off(38, 38))
		end
	end
end

-- МАСТЕР ЧЕРНИЛ: палитра обводки Iron Will. Слева чёрный кулак с выбранной обводкой, в середине квадрат (вправо сочнее,
-- вниз темнее) и полоса оттенков, справа готовые краски. Цвет хранит и проверяет сервер (willColor)
local kBody = panel("ink", "INK MASTER", hex("8A4BE0"), "ink", "Pick the glow of your power")
local iBody = make("Frame", { Parent = kBody, Position = off(43, 0), Size = off(828, 436), BackgroundTransparency = 1 }, { make("UIScale", { Scale = 1.18 }) })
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
	ink.code = make("TextBox", { Parent = card, Position = off(48, 282), Size = off(160, 40), BackgroundColor3 = P.line, Font = Skin.Font, TextSize = 24, TextColor3 = P.text, ClearTextOnFocus = false, Text = "", PlaceholderText = "8A35FF" }, { corner(10) })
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
	for _, t in purses do
		t.Text = coinText.Text
	end
	willShow()
	local got = 0
	for _, t in Treasures.List do
		got += state.loot[t.id] and 1 or 0
	end
	hLoot.Text = "TREASURES  " .. got .. " / " .. #Treasures.List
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
			skillBtns[i].b.BackgroundColor3 = Ui.angry and not sk.awake and hex("B3121E") or Heroes.Elements[Heroes.ById[state.equipped].element][1]:Lerp(P.card, 0.66)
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
	notch(state.world)
	local layer = Worlds.layerAt(state.world, d)
	topWorld.Text = w.icon .. " " .. (y < 0 and w.name or layer.name)
	topDepth.Text = y < 0 and "Surface" or d .. " / " .. Config.Layers .. " m"
	barFill.Size = UDim2.fromScale(math.max(0.02, d / Config.Layers), 1)
	barFill.BackgroundColor3 = layer.color:Lerp(Color3.new(1, 1, 1), 0.35)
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
			skillBtns[i].b.BackgroundColor3 = on and not sk.awake and hex("B3121E") or Heroes.Elements[hero.element][1]:Lerp(P.card, 0.66)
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

-- left: сколько секунд осталось, его видно цифрой
function Ui.setCooldown(i, frac, left)
	local o = skillBtns[i]
	o.cool.Size = UDim2.fromScale(1, math.clamp(frac, 0, 1))
	local text = frac > 0 and left and (left < 1 and string.format("%.1f", left) or tostring(math.ceil(left))) or ""
	if o.wait.Text ~= text then
		o.wait.Text = text
		o.key.TextTransparency = text ~= "" and 0.75 or 0
		o.name.TextTransparency = text ~= "" and 0.6 or 0
	end
end

-------------------------------------------------------------------------------
-- Появление героя
local overlay = make("Frame", { Parent = root, Size = UDim2.fromScale(1, 1), BackgroundColor3 = hex("0B0816"), BackgroundTransparency = 0.05, Visible = false, ZIndex = 50, Active = true })
local rays = make("Frame", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = off(10, 10), BackgroundTransparency = 1 })
for i = 1, 9 do
	make("Frame", { Parent = rays, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = off(1500, i % 2 == 0 and 34 or 12), Rotation = i * 20, BackgroundTransparency = 0.86 }, {
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0), NumberSequenceKeypoint.new(1, 1) }) }),
	})
end
-- круги света за героем, их красит тот же цвет, что и лучи
local glow = make("Frame", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.42), Size = off(760, 760), BackgroundTransparency = 1 })
local function shine(color)
	for _, r in rays:GetChildren() do
		r.BackgroundColor3 = color
	end
	glow:ClearAllChildren()
	Skin.halo(glow, 380, 380, 820, color, 1.5)
end
local stage
-- заголовок на ленте
local function ribbon(text, color, y)
	local f = make("Frame", { Parent = stage, AnchorPoint = Vector2.new(0.5, 0), Position = off(350, y or 0), Size = off(560, 58), BackgroundColor3 = color:Lerp(P.line, 0.25), ZIndex = 3 }, { corner(20), stroke(4, color:Lerp(Skin.WHITE, 0.45), true), Skin.soft() })
	label(f, text, 34, off(0, 0), UDim2.fromScale(1, 1), P.text, CENTER)
end
stage = make("Frame", { Parent = overlay, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = off(700, 600), BackgroundTransparency = 1, ZIndex = 2 })

local function stageHero(id, dark)
	clear(stage)
	local h = Heroes.ById[id]
	local e = state and state.heroes[id]
	local rar = Heroes.rarity(id, e)
	shine(rar.color)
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
	ribbon(head, rar.color, 0)
	label(stage, h.id:upper(), 58, off(0, 392), off(700, 64), P.text, CENTER)
	label(stage, rar.name .. "  ·  " .. h.title, 28, off(0, 454), off(700, 34), rar.color:Lerp(Skin.WHITE, 0.2), CENTER)
	label(stage, sub, 20, off(-60, 490), off(820, 28), P.text, CENTER)
	button(stage, btn, P.green, off(200, 528), off(300, 72), 32, function()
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
	shine(t.color)
	Fx.sound("win")
	icon(stage, "loot", t.id, off(190, 66), off(320, 320))
	ribbon(t.evo and "EVOLUTION ITEM!" or "NEW TREASURE!", t.color, 0)
	label(stage, t.name:upper(), 56, off(0, 390), off(700, 62), t.lit or t.color:Lerp(P.text, 0.35), CENTER)
	label(stage, t.text, 22, off(60, 452), off(580, 54), P.text, CENTER)
	label(stage, t.evo and "Open Heroes and press EVOLVE" or t.id == "shard" and "Open HEROES, pick one and press AWAKEN" or t.will and (touch and "Its button is above your skills" or "Press " .. t.key .. " to use it") or "See it on your hero. Change it in Treasures", 18, off(0, 502), off(700, 24), P.dim, CENTER)
	button(stage, #list > 1 and "NEXT" or "AWESOME", P.green, off(200, 532), off(300, 68), 30, function()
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
	shine(t.color)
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
	shine(P.gold)
	label(stage, Config.GameName, 78, off(-100, 30), off(900, 92), P.yellow, CENTER)
	label(stage, "Dig deep. Beat dungeons. Free every hero.", 27, off(0, 122), off(700, 40), P.text, CENTER)
	-- показываем только тех, кто может выпасть в этом мире
	local pool = Heroes.ofWorld(state.world)
	local n = math.min(#pool, 10)
	local cols = math.min(n, 5)
	for i, h in pool do
		if i <= n then
			local rar = Heroes.Rarities[h.rarity]
			local c = plate(stage, off(350 - cols * 76 + (i - 1) % cols * 152, 184 + (i - 1) // cols * 150), off(144, 142), rar.color:Lerp(P.card, 0.7), { r = 18, rim = rar.color, deep = true })
			portrait(c, h.id, off(16, 2), off(112, 98), { bust = true })
			label(c, h.id, 20, off(0, 92), off(144, 24), nil, CENTER)
			label(c, rar.name, 15, off(0, 115), off(144, 20), rar.color:Lerp(Skin.WHITE, 0.25), CENTER)
		end
	end
	button(stage, "SUMMON YOUR HERO", P.green, off(140, 498), off(420, 90), 36, function(b)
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
	shine(P.yellow)
	label(stage, "CORE DESTROYED!", 64, off(-50, 70), off(800, 90), P.yellow, CENTER)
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
local gate = make("Frame", { Parent = root, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45), Size = off(600, 372), BackgroundColor3 = P.bg, Visible = false, ZIndex = 8, Active = true }, { corner(28), Skin.soft() })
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
	plate(gate, off(8, 8), off(584, 150), rar.color:Lerp(P.bg, 0.72), { r = 22, rim = P.line, deep = true })
	Skin.halo(gate, 92, 84, 170, rar.color:Lerp(Skin.WHITE, 0.3), 1.4)
	icon(gate, "wares", "gate", off(24, 16), off(136, 136))
	label(gate, "DUNGEON", 44, off(184, 18), off(330, 52))
	Skin.tag(gate, rar.name:upper(), rar.color:Lerp(P.line, 0.25), off(184, 72), off(220, 36), 21)
	label(gate, "Beat the boss to free " .. (rar.name:find("^[AEIOU]") and "an " or "a ") .. rar.name .. " hero", 18, off(184, 114), off(396, 30), P.text)
	-- сравнение сил двумя полосками
	local ok, most = info.power >= info.need * 0.8, math.max(info.power, info.need)
	label(gate, "Your power " .. fmt(info.power), 19, off(28, 168), off(270, 26), ok and P.green or P.red)
	label(gate, "Recommended " .. fmt(info.need), 19, off(302, 168), off(270, 26), P.yellow, RIGHT)
	Skin.meter(gate, off(28, 200), off(544, 18), ok and P.green or P.red, info.power / most)
	Skin.meter(gate, off(28, 226), off(544, 12), P.yellow, info.need / most)
	button(gate, "ENTER", P.green, off(24, 262), off(360, 86), 42, function()
		cb("enter")
	end)
	button(gate, "BREAK IT", P.card2, off(396, 262), off(180, 86), 25, function()
		cb("skip")
	end)
	button(gate, "✕", P.card2, off(536, 16), off(46, 46), 25, function()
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
	local badge = make("Frame", { Parent = box, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = off(size, size), BackgroundColor3 = P.bg, ZIndex = 4 }, { corner(size / 2) })
	local rim = stroke(4, o.rim or P.edge, true)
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
	Ui.fighting = on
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
		local b = button(root, t[1], P.card2, UDim2.new(1, -96, 1, -96 - i * 35), off(86, 30), 13, function()
			send("test", t[2], t[3])
		end)
		if t[2] == "nocd" then -- NO COOLDOWN: на кнопке видно, включено ли
			b.TextSize = 12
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
		local y = 232
		for _, id in { "speed", "luck", "might", "gold" } do
			local o, t = boostChips[id], boostLeft(id)
			o.f.Visible = t > 0
			if t > 0 then
				o.f.Position, o.t.Text = off(108, y), clock(t)
				y += 28
			end
		end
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
