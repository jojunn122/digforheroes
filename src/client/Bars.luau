-- ПОЛОСКИ ЗДОРОВЬЯ: одна красивая полоска для всех. Своя, боссов (Ui), мобов, союзников и блока под прицелом (Main.client).
-- Удар: полоска прыгает вниз, на месте снятого остаётся светлый след и утекает, сама вспыхивает и вздрагивает. Лечение: растёт плавно, зелёный край светится.
-- Стоит на месте: ничего не считаем, поэтому телефону всё равно, сколько их.
local Bars = { list = {} }
local hex = Color3.fromHex
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new()
local INK, DEEP, RIM = hex("0B0814"), hex("241B3A"), hex("5A4C86")
local GREEN, AMBER, RED = hex("3BE05E"), hex("FFC02A"), hex("FF3B50")
Bars.RED, Bars.GOLD, Bars.GREEN = hex("FF3B50"), hex("FFB21E"), GREEN

local function frame(parent, z, color, tr)
	local f = Instance.new("Frame")
	f.BorderSizePixel, f.BackgroundColor3, f.BackgroundTransparency, f.ZIndex = 0, color, tr or 0, z
	f.Parent = parent
	return f
end
local function round(f)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
end
-- сверху светлее, снизу темнее: полоска выпуклая
local function shade(f, top, low)
	local g = Instance.new("UIGradient")
	g.Rotation, g.Color = 90, ColorSequence.new(top, low)
	g.Parent = f
end

-- много здоровья зелёное, мало красное, между ними жёлтое, а не бурое
function Bars.life(k)
	return k > 0.5 and AMBER:Lerp(GREEN, math.min(1, (k - 0.5) * 8)) or RED:Lerp(AMBER, math.clamp((k - 0.28) * 8, 0, 1))
end

local Bar = {}
Bar.__index = Bar

-- o: w, h (точки), pos, anchor, color, life (красится по здоровью), marks { доли, на которых черта }, rim (цвет ободка), text (размер надписи)
function Bars.new(parent, o)
	local h = o.h
	local big = h >= 18
	local pad = big and 4 or 2
	local case = frame(parent, 2, INK)
	case.Name, case.Size = "Health", UDim2.fromOffset(o.w, h)
	case.Position, case.AnchorPoint = o.pos or UDim2.new(), o.anchor or Vector2.zero
	round(case)
	local rim = Instance.new("UIStroke")
	rim.Thickness, rim.Color, rim.ApplyStrokeMode = big and 3 or 1.5, o.rim or RIM, Enum.ApplyStrokeMode.Border
	rim.Parent = case
	local track = frame(case, 1, DEEP)
	track.Position, track.Size = UDim2.fromOffset(pad, pad), UDim2.new(1, -pad * 2, 1, -pad * 2)
	round(track)
	shade(track, hex("9A9A9A"), WHITE)
	local ghost, fill = frame(track, 1, hex("FFE9C4")), frame(track, 2, WHITE)
	round(ghost)
	round(fill)
	shade(fill, WHITE, hex("BE8E9E"))
	local gloss = frame(fill, 1, WHITE, 0.55) -- блик по верху
	gloss.Position, gloss.Size = UDim2.new(0, h * 0.3, 0.12, 0), UDim2.new(1, -h * 0.6, 0.3, 0)
	round(gloss)
	local flash = frame(fill, 2, WHITE, 1)
	flash.Size = UDim2.fromScale(1, 1)
	round(flash)
	local b = setmetatable({
		case = case, rim = rim, track = track, ghost = ghost, fill = fill, gloss = gloss, flash = flash, pos = case.Position, rimColor = rim.Color, thick = rim.Thickness,
		wide = o.w - pad * 2, high = h - pad * 2, byLife = o.life, color = o.color or Bars.RED, k = 1, show = 1, trail = 1, hold = 0, hot = 0, kick = 0, heal = 0, busy = true, big = big, marks = {}, t = 0,
	}, Bar)
	b:mark(o.marks)
	table.insert(Bars.list, b)
	b:draw()
	return b
end

-- черты на полоске: у боссов это фазы
function Bar:mark(list)
	for _, m in self.marks do
		m:Destroy()
	end
	self.marks = {}
	for _, at in list or {} do
		local m = frame(self.track, 4, INK, 0.15)
		m.AnchorPoint, m.Position, m.Size = Vector2.new(0.5, 0), UDim2.fromScale(at, 0), UDim2.new(0, self.big and 4 or 2, 1, 0)
		local lit = frame(m, 1, WHITE, 0.55)
		lit.Position, lit.Size = UDim2.fromScale(1, 0), UDim2.new(0, 1, 1, 0)
		table.insert(self.marks, m)
	end
end

function Bar:draw()
	-- короче своей высоты полоска не бывает: иначе круглые края сомнутся
	local least = self.high / self.wide
	local function wide(k)
		return k <= 0.001 and 0 or math.max(least, math.min(1, k))
	end
	self.fill.Size, self.ghost.Size = UDim2.fromScale(wide(self.show), 1), UDim2.fromScale(wide(self.trail), 1)
	self.fill.Visible, self.ghost.Visible = self.show > 0.001, self.trail > self.show + 0.002
	self.gloss.Visible = self.show * self.wide > self.high * 1.8
	local color = self.byLife and Bars.life(self.show) or self.color
	if self.tint then
		color = color:Lerp(self.tint, 0.72)
	end
	self.fill.BackgroundColor3 = color:Lerp(WHITE, 0.35 * self.heal)
	self.flash.BackgroundTransparency = 1 - 0.85 * self.hot
	local low = self.byLife and self.k > 0 and self.k < 0.3 and 0.5 + 0.5 * math.sin(self.t * 9) or 0
	local rim = self.tint or self.rimColor
	self.rim.Color = rim:Lerp(RED, low):Lerp(WHITE, 0.7 * self.hot):Lerp(GREEN, 0.8 * self.heal)
	self.rim.Thickness = self.thick * (1 + 0.6 * math.max(low, self.hot))
	local x = self.kick > 0.02 and math.sin(self.t * 70) * self.kick * (self.big and 7 or 3) or 0
	self.case.Position = self.pos + UDim2.fromOffset(x, 0)
end

-- k: доля здоровья 0..1. now: сразу, без следа (полоску показали заново)
function Bar:set(k, now)
	k = math.clamp(k, 0, 1)
	if now then
		self.k, self.show, self.trail, self.hold, self.hot, self.kick, self.heal, self.busy = k, k, k, 0, 0, 0, 0, true
		self:draw()
		return
	end
	local d = k - self.k
	if math.abs(d) < 1e-5 then
		return
	end
	if d < 0 then
		self.trail = math.max(self.trail, self.show)
		self.hold = 0.32
		-- мелкие частые удары по боссу не трясут, а чуть светят
		self.hot = math.max(self.hot, math.min(1, 0.25 - d * 6))
		self.kick = math.max(self.kick, math.min(1, -d * 5))
	elseif d > 0.004 then
		self.heal = math.min(1, self.heal + 0.4 + d * 4)
	end
	self.k, self.busy = k, true
end
-- вышел босс: полоска наполняется с нуля
function Bar:rise()
	self.show, self.trail, self.heal, self.hold, self.busy, self.slow = 0, 0, 0, 0, true, true
	self:draw()
end
-- щит или что-то ещё перекрасило полоску. nil: обычный цвет
function Bar:cover(color)
	self.tint, self.busy = color, true
end

local function step(b, dt)
	b.t += dt
	if b.show > b.k then
		b.show = math.max(b.k, b.show + (b.k - b.show) * math.min(1, dt * 26) - dt * 0.1)
	elseif b.show < b.k then
		b.show = math.min(b.k, b.show + (b.slow and dt * 1.3 or (b.k - b.show) * math.min(1, dt * 7) + dt * 0.04))
	else
		b.slow = nil
	end
	if b.hold > 0 then
		b.hold -= dt
	else
		b.trail = math.max(b.show, b.trail - math.max(0.22, (b.trail - b.show) * 4.5) * dt)
	end
	b.trail = math.max(b.trail, b.show)
	b.hot = math.max(0, b.hot - dt * 5)
	b.kick = math.max(0, b.kick - dt * 3.6)
	b.heal = math.max(0, b.heal - dt * 1.6)
	b:draw()
	-- всё улеглось: дальше не считаем. Мало здоровья: ободок бьётся, пока не вылечат
	b.busy = b.show ~= b.k or b.trail > b.show or b.hot > 0 or b.kick > 0 or b.heal > 0 or b.byLife and b.k > 0 and b.k < 0.3
end
function Bars.step(dt)
	for i = #Bars.list, 1, -1 do
		local b = Bars.list[i]
		if b.case.Parent == nil then
			table.remove(Bars.list, i)
		elseif b.busy then
			step(b, dt)
		end
	end
end

-- ПОЛОСКА НАД ГОЛОВОЙ. o: w, h, color, life, name, nameColor, up (на сколько стадов выше), far (откуда видно), marks
function Bars.over(part, o)
	local g = Instance.new("BillboardGui")
	local top = o.name and 17 or 0
	g.Name, g.Size, g.AlwaysOnTop = "Health", UDim2.fromOffset(math.max(o.w + 10, 130), top + o.h + 8), true
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling -- иначе слои полоски перемешаются
	g.StudsOffsetWorldSpace, g.MaxDistance = Vector3.new(0, o.up, 0), o.far or 200
	if o.name then
		local t = Instance.new("TextLabel")
		t.BackgroundTransparency, t.Size, t.Font, t.TextSize = 1, UDim2.new(1, 0, 0, 16), Enum.Font.FredokaOne, 15
		t.Text, t.TextColor3 = o.name, o.nameColor or WHITE
		local s = Instance.new("UIStroke")
		s.Thickness, s.Color = 2, INK
		s.Parent = t
		t.Parent = g
	end
	local b = Bars.new(g, { w = o.w, h = o.h, pos = UDim2.new(0.5, 0, 0, top + 4), anchor = Vector2.new(0.5, 0), color = o.color, life = o.life, rim = o.rim, marks = o.marks })
	b.gui = g
	g.Adornee, g.Parent = part, o.parent or part
	return b
end

return Bars
