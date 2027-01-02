-- ОБЛИК ИНТЕРФЕЙСА: краски и кисти, из которых собраны все окна и кнопки (Ui, Evolve). Хочешь поменять вид всей игры: меняй здесь.
-- Строгий вид (слово владельца, 2027-01-02: прежний был «мультяшный»): тёмное стекло, тонкие линии, золото, ровный шрифт, углы почти прямые.
-- Размеры в Ui записаны под старый пухлый шрифт и круглые углы, в новые их переводят label, corner и stroke здесь.
-- Всё рисуют обычные Frame с градиентом, картинок нет, поэтому телефону легко.
local TweenService = game:GetService("TweenService")
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()

local Skin = {}
-- line: тёмное дно полосок и вставок, edge: тонкая рамка, gold: золото линий
local P = {
	bg = hex("10141D"), card = hex("1A202D"), card2 = hex("2B3447"), line = hex("080B11"), edge = hex("3C485F"), text = hex("F3F5F9"), dim = hex("9CA8BD"),
	yellow = hex("F0CB86"), green = hex("33A877"), red = hex("D4475B"), blue = hex("3F76DB"), purple = hex("7B58D2"), orange = hex("D07F3F"), gold = hex("D9AE62"),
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
-- скругление: вдвое с лишним меньше, чем записано
function Skin.corner(r)
	return make("UICorner", { CornerRadius = UDim.new(0, math.clamp(math.floor(r * 0.4 + 0.5), 3, 12)) })
end
function Skin.round()
	return make("UICorner", { CornerRadius = UDim.new(0, 4) })
end
function Skin.disc() -- настоящий круг
	return make("UICorner", { CornerRadius = UDim.new(0.5, 0) })
end
-- линия: у рамки тонкая, у текста мягкая тень, чтобы он читался поверх игры
function Skin.stroke(th, color, border)
	if border then
		return make("UIStroke", { Thickness = th >= 5 and 2.5 or th >= 4 and 2 or th >= 3 and 1.5 or 1, Color = color or P.edge, ApplyStrokeMode = Enum.ApplyStrokeMode.Border })
	end
	return make("UIStroke", { Thickness = th >= 3 and 1.6 or 1.2, Color = color or P.line, Transparency = 0.45, ApplyStrokeMode = Enum.ApplyStrokeMode.Contextual })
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
local SOFT = shade({ { 0, 1 }, { 1, 0.78 } })
local DEEP = shade({ { 0, 1 }, { 0.3, 0.84 }, { 1, 0.58 } })
function Skin.soft(deep)
	return make("UIGradient", { Rotation = 90, Color = deep and DEEP or SOFT })
end
local FACE = shade({ { 0, 1 }, { 0.5, 0.86 }, { 1, 0.66 } })

-- шрифты: обычный и для заголовков. Они шире прежнего, поэтому размер чуть меньше записанного
Skin.Font, Skin.Head = Enum.Font.GothamBold, Enum.Font.GothamBlack
function Skin.size(n)
	return math.max(10, math.floor(n * (n >= 30 and 0.82 or 0.84) + 0.5))
end
-- зелёный и красный кнопок для мелкого текста темноваты: тут они светлее
local LIT = { [P.green] = hex("74DDAE"), [P.red] = hex("FF8492") }
function Skin.label(parent, text, size, pos, box, color, align)
	color = color and (color == P.green and LIT[P.green] or color == P.red and LIT[P.red]) or color
	return make("TextLabel", {
		Parent = parent, Text = text, TextSize = Skin.size(size), Position = pos, Size = box, BackgroundTransparency = 1, Font = size >= 30 and Skin.Head or Skin.Font,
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
	local rim = stroke(2, WHITE, true)
	rim.Transparency = 0.72
	local b = make("TextButton", {
		Parent = parent, Text = text, TextSize = Skin.size(size or 22), AnchorPoint = Vector2.new(0.5, 0.5), Size = box, BackgroundColor3 = color, Font = (size or 22) >= 30 and Skin.Head or Skin.Font,
		TextColor3 = P.text, AutoButtonColor = true, TextWrapped = true,
	}, { corner(math.clamp(h * 0.3, 12, 20)), stroke(2), rim, make("UIGradient", { Rotation = 90, Color = FACE }) })
	Skin.place(b, pos)
	-- тонкая светлая грань сверху
	make("Frame", { Parent = b, Name = "Gloss", Position = off(6, 1), Size = UDim2.new(1, -12, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.55 })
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
	local rim = o.rim ~= P.line and o.rim and ((o.th or 3) >= 5 and o.rim or o.rim:Lerp(P.edge, 0.4)) or P.edge -- толстая рамка: выбрано, её не глушим
	local f = make("Frame", { Parent = parent, Position = pos, Size = box, BackgroundColor3 = color or P.card, BackgroundTransparency = o.tr or 0 }, {
		corner(o.r or 16), stroke(o.th or 3, rim, true), Skin.soft(o.deep),
	})
	return f
end
-- свечение за вещью: мягкое пятно света. Картинка ещё не загрузилась: бледные круги
function Skin.halo(parent, x, y, d, color, k)
	local art = Skin.glow and Skin.glow()
	if art then
		make("ImageLabel", { Parent = parent, Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = off(x, y), Size = off(d * 1.25, d * 1.25), BackgroundTransparency = 1, Image = art, ImageColor3 = color, ImageTransparency = 1 - 0.34 * (k or 1) })
		return
	end
	for i = 1, 5 do
		local s = d * (1.15 - i * 0.18)
		make("Frame", { Parent = parent, Name = "Halo", AnchorPoint = Vector2.new(0.5, 0.5), Position = off(x, y), Size = off(s, s), BackgroundColor3 = color, BackgroundTransparency = 1 - 0.05 * (k or 1) }, { Skin.disc() })
	end
end
-- линия, которая тает к краям. mid: светлее всего в середине, иначе слева
function Skin.rule(parent, pos, box, color, mid)
	return make("Frame", { Parent = parent, Name = "Rule", Position = pos, Size = box, BackgroundColor3 = color }, {
		make("UIGradient", { Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, mid and 1 or 0), NumberSequenceKeypoint.new(0.5, mid and 0 or 0.35), NumberSequenceKeypoint.new(1, 1) }) }),
	})
end
-- уголки рамки: два коротких штриха в каждом углу
function Skin.corners(parent, color, len, gap)
	for i = 0, 3 do
		local x, y = i % 2, i // 2
		local at = UDim2.new(x, x == 0 and gap or -gap, y, y == 0 and gap or -gap)
		for _, size in { off(len, 2), off(2, len) } do
			make("Frame", { Parent = parent, Name = "Rule", AnchorPoint = Vector2.new(x, y), Position = at, Size = size, BackgroundColor3 = color, ZIndex = 2 })
		end
	end
end
-- ярлык: короткое слово на цветной плашке
function Skin.tag(parent, text, color, pos, box, size)
	local f = make("Frame", { Parent = parent, Position = pos, Size = box, BackgroundColor3 = color:Lerp(P.line, 0.3) }, { Skin.round(), stroke(2, color:Lerp(WHITE, 0.25), true), Skin.soft() })
	Skin.label(f, text, size or 15, off(0, 0), UDim2.fromScale(1, 1), P.text, Enum.TextXAlignment.Center)
	return f
end
-- тонкая полоска с блеском: доля k
function Skin.meter(parent, pos, box, color, k)
	local back = make("Frame", { Parent = parent, Position = pos, Size = box, BackgroundColor3 = P.line }, { Skin.round(), stroke(2, P.edge, true) })
	local fill = make("Frame", { Parent = back, Size = UDim2.fromScale(math.clamp(k, 0.02, 1), 1), BackgroundColor3 = color }, { Skin.round(), Skin.soft() })
	make("Frame", { Parent = fill, Name = "Gloss", Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = WHITE, BackgroundTransparency = 0.45 })
	return fill, back
end
Skin.BLACK, Skin.WHITE = BLACK, WHITE
return Skin
