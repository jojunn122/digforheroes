-- ОБЛИК ИНТЕРФЕЙСА: краски и кисти, из которых собраны все окна и кнопки (Ui, Evolve). Хочешь поменять вид всей игры: меняй здесь.
-- Кнопка: выпуклая, с нижней гранью и бликом, под мышью растёт, при нажатии проседает.
-- Всё рисуют обычные Frame с градиентом, картинок нет, поэтому телефону легко.
local TweenService = game:GetService("TweenService")
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local Skin = {}
local P = {
	bg = hex("1C1638"), card = hex("2D2555"), card2 = hex("443A73"), line = hex("0C0820"), text = WHITE, dim = hex("BDB4E6"),
	yellow = hex("FFCB3D"), green = hex("43CF57"), red = hex("FF4259"), blue = hex("2F94FF"), purple = hex("9450FF"), orange = hex("FF8A2E"), gold = hex("E9B44C"),
}
Skin.P = P

function Skin.make(class, props, kids)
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
local make = Skin.make
function Skin.corner(r)
	return make("UICorner", { CornerRadius = UDim.new(0, r) })
end
function Skin.round()
	return make("UICorner", { CornerRadius = UDim.new(0.5, 0) })
end
function Skin.stroke(th, color, border)
	return make("UIStroke", { Thickness = th, Color = color or P.line, ApplyStrokeMode = border and Enum.ApplyStrokeMode.Border or Enum.ApplyStrokeMode.Contextual })
end
function Skin.off(x, y)
	return UDim2.fromOffset(x, y)
end
local corner, stroke, off = Skin.corner, Skin.stroke, Skin.off

-- перелив сверху вниз. Серые ключи затемняют цвет самой детали, поэтому её можно перекрасить в любой миг
local function shade(list)
	local keys = {}
	for i, q in list do
		keys[i] = ColorSequenceKeypoint.new(q[1], Color3.new(q[2], q[2], q[2]))
	end
	return ColorSequence.new(keys)
end
local SOFT = shade({ { 0, 1 }, { 1, 0.66 } })
local DEEP = shade({ { 0, 1 }, { 0.25, 0.86 }, { 1, 0.6 } })
function Skin.soft(deep)
	return make("UIGradient", { Rotation = 90, Color = deep and DEEP or SOFT })
end
-- грань кнопки: lip точек снизу намного темнее. У каждой высоты свой градиент, одинаковые берём готовыми
local faces = {}
local function face(h)
	h = math.max(20, math.floor(h))
	if not faces[h] then
		local lip = 1 - math.clamp(h * 0.1, 4, 8) / h
		faces[h] = shade({ { 0, 1 }, { 0.46, 0.93 }, { 0.5, 0.85 }, { lip - 0.01, 0.8 }, { lip, 0.48 }, { 1, 0.48 } })
	end
	return faces[h]
end

function Skin.label(parent, text, size, pos, box, color, align)
	return make("TextLabel", {
		Parent = parent, Text = text, TextSize = size, Position = pos, Size = box, BackgroundTransparency = 1, Font = Enum.Font.FredokaOne,
		TextColor3 = color or P.text, TextXAlignment = align or Enum.TextXAlignment.Left, TextWrapped = true,
	}, { stroke(size >= 30 and 3 or 2) })
end

-- у кнопки середина на месте, поэтому Position ставит place: pos это её левый верхний угол
function Skin.place(btn, pos)
	local s, a = btn.Size, btn.AnchorPoint
	btn.Position = pos + UDim2.new(s.X.Scale * a.X, s.X.Offset * a.X, s.Y.Scale * a.Y, s.Y.Offset * a.Y)
end
local function pop(b, k, t)
	TweenService:Create(b.Pop, TweenInfo.new(t, Enum.EasingStyle.Back, Enum.EasingDirection.Out), { Scale = k }):Play()
end
-- нажатие и мышь над кнопкой. big: насколько растёт
function Skin.lively(b, big)
	make("UIScale", { Parent = b, Name = "Pop" })
	b.MouseEnter:Connect(function()
		pop(b, big or 1.04, 0.14)
	end)
	b.MouseLeave:Connect(function()
		pop(b, 1, 0.14)
	end)
	b.MouseButton1Down:Connect(function()
		pop(b, 0.94, 0.06)
	end)
	b.MouseButton1Up:Connect(function()
		pop(b, 1, 0.18)
	end)
end
function Skin.button(parent, text, color, pos, box, size, cb)
	local h = box.Y.Offset > 0 and box.Y.Offset or 60
	local r = math.clamp(h * 0.28, 9, 20)
	local b = make("TextButton", {
		Parent = parent, Text = text, TextSize = size or 22, AnchorPoint = Vector2.new(0.5, 0.5), Size = box, BackgroundColor3 = color, Font = Enum.Font.FredokaOne,
		TextColor3 = P.text, AutoButtonColor = true, TextWrapped = true,
	}, { corner(r), stroke(2), stroke(3, P.line, true), make("UIGradient", { Rotation = 90, Color = face(h) }) })
	Skin.place(b, pos)
	-- блик по верхнему краю
	make("Frame", { Parent = b, Name = "Gloss", Position = off(r * 0.55, 3), Size = UDim2.new(1, -r * 1.1, 0, math.clamp(h * 0.09, 3, 7)), BackgroundColor3 = WHITE, BackgroundTransparency = 0.62 }, { Skin.round() })
	Skin.lively(b)
	b.Activated:Connect(function()
		Skin.click()
		cb(b)
	end)
	return b
end
function Skin.click() end -- звук нажатия, его ставит Ui
function Skin.setBtn(b, text, color, on)
	b.Text = text
	b.BackgroundColor3 = on and color or P.card2
	b.TextColor3 = on and P.text or P.dim
end

-- плита: подложка окон, карточек и плашек. o: r скругление, rim цвет края, th его толщина, tr прозрачность, deep темнее книзу
function Skin.plate(parent, pos, box, color, o)
	o = o or {}
	local f = make("Frame", { Parent = parent, Position = pos, Size = box, BackgroundColor3 = color or P.card, BackgroundTransparency = o.tr or 0 }, {
		corner(o.r or 16), stroke(o.th or 3, o.rim or P.line, true), Skin.soft(o.deep),
	})
	return f
end
-- свечение за вещью: три круга друг в друге
function Skin.halo(parent, x, y, d, color, k)
	for i = 1, 3 do
		local s = d * (1.15 - i * 0.24)
		make("Frame", { Parent = parent, Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = off(x, y), Size = off(s, s), BackgroundColor3 = color, BackgroundTransparency = 1 - 0.13 * (k or 1) }, { Skin.round() })
	end
end
-- ярлык: короткое слово на цветной плашке
function Skin.tag(parent, text, color, pos, box, size)
	local f = make("Frame", { Parent = parent, Position = pos, Size = box, BackgroundColor3 = color }, { Skin.round(), stroke(2, P.line, true), Skin.soft() })
	Skin.label(f, text, size or 15, off(0, 0), UDim2.fromScale(1, 1), P.text, Enum.TextXAlignment.Center)
	return f
end
-- тонкая полоска с блеском: доля k
function Skin.meter(parent, pos, box, color, k)
	local back = make("Frame", { Parent = parent, Position = pos, Size = box, BackgroundColor3 = P.line }, { Skin.round(), stroke(2, P.line, true) })
	local fill = make("Frame", { Parent = back, Size = UDim2.fromScale(math.clamp(k, 0.02, 1), 1), BackgroundColor3 = color }, { Skin.round(), Skin.soft() })
	make("Frame", { Parent = fill, Name = "Gloss", Position = UDim2.new(0, 6, 0.16, 0), Size = UDim2.new(1, -12, 0.22, 0), BackgroundColor3 = WHITE, BackgroundTransparency = 0.5 }, { Skin.round() })
	return fill, back
end
Skin.BLACK, Skin.WHITE = BLACK, WHITE
return Skin
