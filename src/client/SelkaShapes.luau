-- ФОРМЫ КАТСЦЕНЫ SELKA (client/SelkaScene). Всё считает код прямо в игре: ни моделей, ни картинок загружать не надо.
-- Каждая форма это список треугольников, из него EditableMesh делает один MeshPart. Форма строится один раз, сцена берёт копии.
-- Mesh API выключен или форма ещё не готова: та же вещь складывается из обычных Part (список boxes), вид проще, сцена та же.
-- new(имя, цвет, материал, куда) отдаёт ручку: set(cf, размер), paint(цвет, материал), alpha(прозрачность), hide(), drop().
local AssetService = game:GetService("AssetService")
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshGate)
local UserInputService = game:GetService("UserInputService")

local Shapes = { ready = false, planet = {}, ground = {} }
local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local PI, TAU = math.pi, math.pi * 2
local sin, cos, abs, max, min = math.sin, math.cos, math.abs, math.max, math.min
local BLOCK, BALL, CYL = Enum.PartType.Block, Enum.PartType.Ball, Enum.PartType.Cylinder
local HIDE = CF(0, 1e4, 0)

-- считаем по чуть-чуть, чтобы игра не замирала. Вне загрузки (запасной вид) не ждём
local loading, t0 = false, 0
local function breathe()
	if loading and os.clock() - t0 > 0.004 then
		task.wait()
		t0 = os.clock()
	end
end
local recipes = {} -- [имя] = функция, которая считает форму
local built = {} -- [имя] = { part, size, mid } или { boxes }

---------------------------------------------------------------------------
-- ПОМОЩНИКИ ГЕОМЕТРИИ
-- треугольник: { a, b, c, тень }. Тень 0..1 домножает цвет детали, вершины против часовой, если смотреть снаружи
local function fan(out, poly, shade)
	for i = 2, #poly - 1 do
		if (poly[i] - poly[1]):Cross(poly[i + 1] - poly[1]).Magnitude > 1e-7 then
			table.insert(out, { poly[1], poly[i], poly[i + 1], shade })
		end
	end
end
-- стенка между двумя замкнутыми рядами точек (у обоих одинаковый обход)
local function wall(out, low, high, shade)
	for i = 1, #low do
		local j = i % #low + 1
		fan(out, { low[i], low[j], high[j], high[i] }, shade)
	end
end
-- многогранник: список граней. Режем плоскостью, остаётся сторона p·n <= d, срез закрываем новой гранью
local function cube(s)
	local x, y, z = s.X / 2, s.Y / 2, s.Z / 2
	local p = function(a, b, c)
		return V(a * x, b * y, c * z)
	end
	return {
		{ p(1, -1, -1), p(1, 1, -1), p(1, 1, 1), p(1, -1, 1) }, { p(-1, -1, 1), p(-1, 1, 1), p(-1, 1, -1), p(-1, -1, -1) },
		{ p(-1, 1, -1), p(-1, 1, 1), p(1, 1, 1), p(1, 1, -1) }, { p(-1, -1, 1), p(-1, -1, -1), p(1, -1, -1), p(1, -1, 1) },
		{ p(-1, -1, 1), p(1, -1, 1), p(1, 1, 1), p(-1, 1, 1) }, { p(1, -1, -1), p(-1, -1, -1), p(-1, 1, -1), p(1, 1, -1) },
	}
end
local function cut(faces, n, d)
	local out, cap = {}, {}
	for _, f in faces do
		local keep = {}
		for i, a in f do
			local b = f[i % #f + 1]
			local da, db = a:Dot(n) - d, b:Dot(n) - d
			if da <= 0 then
				table.insert(keep, a)
			end
			if da * db < 0 then
				local q = a:Lerp(b, da / (da - db))
				table.insert(keep, q)
				local new = true
				for _, c in cap do
					if (c - q).Magnitude < 1e-4 then
						new = false
					end
				end
				if new then
					table.insert(cap, q)
				end
			end
		end
		if #keep > 2 then
			table.insert(out, keep)
		end
	end
	if #cap > 2 then
		local mid = Vector3.zero
		for _, c in cap do
			mid += c / #cap
		end
		local ex = (cap[1] - mid).Unit
		local ey = n:Cross(ex)
		table.sort(cap, function(a, b)
			return math.atan2((a - mid):Dot(ey), (a - mid):Dot(ex)) < math.atan2((b - mid):Dot(ey), (b - mid):Dot(ex))
		end)
		table.insert(out, cap)
	end
	return out
end
-- тёсаный камень: брусок, у которого сбиты углы и рёбра. rough: насколько глубоко сбито
local function hewn(seed, size, n, rough)
	local r = Random.new(seed)
	local f = cube(size)
	local h = size / 2
	for i = 1, n do
		local d
		if i <= 8 then
			-- сначала восемь углов, потом случайные рёбра
			local k = i - 1
			d = V(k % 2 * 2 - 1, k // 2 % 2 * 2 - 1, k // 4 * 2 - 1) + r:NextUnitVector() * 0.35
		else
			local a = r:NextUnitVector()
			d = abs(a.Y) > 0.6 and V(a.X, a.Y, 0) or V(a.X, a.Y * 0.4, a.Z)
		end
		d = d.Unit
		local reach = abs(d.X) * h.X + abs(d.Y) * h.Y + abs(d.Z) * h.Z
		f = cut(f, d, reach * (1 - rough * r:NextNumber(0.5, 1)))
	end
	return f, r
end
local function stone(seed, size, n, rough)
	local faces, r = hewn(seed, size, n, rough)
	local tris = {}
	for _, f in faces do
		local up = (f[2] - f[1]):Cross(f[3] - f[1])
		up = up.Magnitude > 1e-6 and up.Unit.Y or 0
		fan(tris, f, 0.8 + 0.14 * up + r:NextNumber(-0.07, 0.06))
	end
	return { tris = tris, boxes = { { CF(), size * (1 - rough * 0.5) } } }
end
-- лента вдоль кривой в плоскости XY: сечение ромб, кончик острый. path(u) -> x, y. width(u): полуширина, deep: толщина долей ширины
local function ribbon(out, path, width, deep, n)
	local rows = {}
	for i = 0, n do
		local u = i / n
		local x, y = path(u)
		local x1, y1 = path(min(1, u + 0.01))
		local x0, y0 = path(max(0, u - 0.01))
		local t = V(x1 - x0, y1 - y0, 0).Unit
		local side, c, w = V(t.Y, -t.X, 0), V(x, y, 0), max(0.0015, width(u))
		rows[i + 1] = { c + side * w, c + V(0, 0, w * deep), c - side * w, c - V(0, 0, w * deep) }
	end
	for i = 1, n do
		wall(out, rows[i], rows[i + 1])
	end
	fan(out, { rows[1][4], rows[1][3], rows[1][2], rows[1][1] })
	fan(out, rows[n + 1])
end
-- стенка, у которой цвет течёт от нижнего ряда к верхнему
local function shaded(out, low, high, c0, c1)
	for i = 1, #low do
		local j = i % #low + 1
		local a, b, c, d = low[i], low[j], high[j], high[i]
		if (b - a):Cross(c - a).Magnitude > 1e-7 then
			table.insert(out, { a, b, c, { c0, c0, c1 } })
		end
		if (c - a):Cross(d - a).Magnitude > 1e-7 then
			table.insert(out, { a, c, d, { c0, c1, c1 } })
		end
	end
end
local function gray(k)
	k = math.floor(math.clamp(k, 0, 1) * 40 + 0.5) / 40
	return Color3.new(k, k, k)
end
-- лента с переливом: hue(u, край) даёт цвет. край: 1 у кромки, 0 на ребре посередине. Ребро ярче кромки, и плоский язык смотрится объёмным
local function painted(out, path, width, deep, n, hue)
	local rows, dye = {}, {}
	for i = 0, n do
		local u = i / n
		local x, y = path(u)
		local x1, y1 = path(min(1, u + 0.01))
		local x0, y0 = path(max(0, u - 0.01))
		local t = V(x1 - x0, y1 - y0, 0)
		t = t.Magnitude > 1e-6 and t.Unit or V(0, 1, 0)
		local side, c, w = V(t.Y, -t.X, 0), V(x, y, 0), max(0.0015, width(u))
		rows[i + 1] = { c + side * w, c + V(0, 0, w * deep), c - side * w, c - V(0, 0, w * deep) }
		local rim, mid = hue(u, 1), hue(u, 0)
		dye[i + 1] = { rim, mid, rim, mid }
	end
	for i = 1, n do
		for k = 1, 4 do
			local j = k % 4 + 1
			local a, b, c, d = rows[i][k], rows[i][j], rows[i + 1][j], rows[i + 1][k]
			local e, f, g, h = dye[i][k], dye[i][j], dye[i + 1][j], dye[i + 1][k]
			table.insert(out, { a, b, c, { e, f, g } })
			table.insert(out, { a, c, d, { e, g, h } })
		end
	end
end
-- три цвета подряд: k 0..1, семнадцать ступеней хватает, чтобы перехода не было видно
local function ramp3(a, b, c)
	local set = {}
	for i = 0, 16 do
		local k = i / 16
		set[i] = k < 0.5 and a:Lerp(b, k * 2) or b:Lerp(c, k * 2 - 1)
	end
	return function(k)
		return set[math.floor(math.clamp(k, 0, 1) * 16 + 0.5)]
	end
end
-- шар радиуса 1 из треугольников: n раз делим каждую грань на четыре
function Shapes.sphere(n)
	local g = (1 + math.sqrt(5)) / 2
	local p = { V(-1, g, 0), V(1, g, 0), V(-1, -g, 0), V(1, -g, 0), V(0, -1, g), V(0, 1, g), V(0, -1, -g), V(0, 1, -g), V(g, 0, -1), V(g, 0, 1), V(-g, 0, -1), V(-g, 0, 1) }
	local out = {}
	for _, f in { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 }, { 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } } do
		table.insert(out, { p[f[1]].Unit, p[f[2]].Unit, p[f[3]].Unit })
	end
	for _ = 1, n do
		local new = {}
		for _, t in out do
			local a, b, c = t[1], t[2], t[3]
			local d, e, h = (a + b).Unit, (b + c).Unit, (c + a).Unit
			for _, q in { { a, d, h }, { d, b, e }, { h, e, c }, { d, e, h } } do
				table.insert(new, q)
			end
		end
		out = new
	end
	return out
end
-- обрезать плоский многоугольник прямой: остаётся сторона x*nx + y*ny <= d
local function trim(poly, nx, ny, d)
	local out = {}
	for i, a in poly do
		local b = poly[i % #poly + 1]
		local da, db = a[1] * nx + a[2] * ny - d, b[1] * nx + b[2] * ny - d
		if da <= 0 then
			table.insert(out, a)
		end
		if da * db < 0 then
			local k = da / (da - db)
			table.insert(out, { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k })
		end
	end
	return out
end
local function middle(poly)
	local x, y = 0, 0
	for _, p in poly do
		x, y = x + p[1] / #poly, y + p[2] / #poly
	end
	return x, y
end

---------------------------------------------------------------------------
-- ПЛАНЕТА: 126 выпуклых плит, радиус 1. Соседние плиты собраны в 42 куска: каждый потом летит сам. Между плитами щели до ядра.
-- Щели разной ширины: рядом с тонкими трещинами идут широкие разломы. На части плит кратеры, в некоторых озеро лавы.
-- planetrim: раскалённые стенки щелей и озёра одной сеткой, planetlava: огненный шар под коркой с пятнами жара
local CELLS, CHUNKS = 126, 42
local function planet()
	local r = Random.new(7)
	local function ball(n, wob)
		local out = {}
		for i = 1, n do
			local y = 1 - 2 * (i - 0.5) / n
			local q, a = math.sqrt(1 - y * y), i * 2.39996
			out[i] = (V(cos(a) * q, y, sin(a) * q) + r:NextUnitVector() * wob).Unit
		end
		return out
	end
	local seeds, homes, bags = ball(CELLS, 0.11), ball(CHUNKS, 0), {}
	for i = 1, CHUNKS do
		bags[i] = { tris = {}, boxes = {}, mid = Vector3.zero, n = 0 }
	end
	-- плавный узор по шару: 0..1, соседние плиты видят одно и то же
	local function swell(d, k, ph)
		return 0.5 + 0.5 * sin(d.X * k + ph + 1.3 * sin(d.Y * k * 0.8 + ph)) * sin(d.Z * k * 1.1 + 2 * ph + 1.1 * sin(d.X * k * 0.7))
	end
	local rims = {}
	local HOT, WARM, COOL = Color3.fromHex("FFD070"), Color3.fromHex("FF7A1C"), Color3.fromHex("8E1C06")
	for _, c in seeds do
		local ex = (abs(c.Y) < 0.95 and V(0, 1, 0) or V(1, 0, 0)):Cross(c).Unit
		local ey = c:Cross(ex)
		local poly = { { -0.6, -0.6 }, { 0.6, -0.6 }, { 0.6, 0.6 }, { -0.6, 0.6 } }
		for _, o in seeds do
			local d = o - c
			if o ~= c and d.Magnitude < 0.9 then
				poly = trim(poly, d:Dot(ex), d:Dot(ey), -d:Dot(c))
			end
		end
		local mx, my = middle(poly)
		local high = r:NextNumber(0.975, 1.035) + 0.055 * swell((c + ex * mx + ey * my).Unit, 3.1, 0.6)
		local tilt = V(r:NextNumber(-0.05, 0.05), r:NextNumber(-0.05, 0.05), 0)
		-- кольцо плиты: k доля от середины до края, h радиус, thin: насколько ближе к середине щели
		local function ring(k, h, thin)
			local out = {}
			for i, p in poly do
				local x, y = p[1] - mx, p[2] - my
				local gap = 0.014 + 0.062 * swell((c + ex * p[1] + ey * p[2]).Unit, 4.3, 2.1) ^ 2.4 - (thin or 0)
				local e = k * (1 - gap / math.sqrt(x * x + y * y))
				local dir = (c + ex * (mx + x * e) + ey * (my + y * e)).Unit
				out[i] = dir * (h + (x * tilt.X + y * tilt.Y) * 2 * k)
			end
			return out
		end
		local mid = (c + ex * mx + ey * my).Unit
		local tris = {}
		local base = r:NextNumber(0.78, 1)
		-- верх плиты в два уступа: сама плита и камень поверх неё. Камень мятый: середина выше или ниже краёв
		local crater = r:NextNumber() < 0.24
		local size0 = r:NextNumber(0.5, 0.68)
		local top = ring(size0, high + (crater and 0.022 or 0))
		for i, p in top do
			top[i] = p * (1 + r:NextNumber(-0.007, 0.007))
		end
		if crater then
			local floor = ring(size0 * 0.62, high - 0.045)
			wall(tris, top, floor, base * 0.55)
			fan(tris, floor, base * 0.42)
			if r:NextNumber() < 0.5 then
				-- озеро лавы на дне кратера
				local pool = ring(size0 * 0.56, high - 0.038)
				for i = 1, #pool do
					table.insert(rims, { mid * (high - 0.038), pool[i], pool[i % #pool + 1], { HOT, COOL, COOL } })
				end
			end
		else
			local peak = mid * (high + r:NextNumber(-0.012, 0.034))
			for i = 1, #top do
				table.insert(tris, { peak, top[i], top[i % #top + 1], base * r:NextNumber(0.86, 1.06) })
			end
		end
		wall(tris, ring(0.8, high - 0.014), top, base * 0.72)
		-- стенка щели раскалена: у ядра жёлтая, выше рыжая, у края корки гаснет
		local r1, r2, r3 = ring(1, 0.9, 0.006), ring(0.995, 0.945, 0.006), ring(0.985, high - 0.045, 0.005)
		shaded(rims, r1, r2, HOT, WARM)
		shaded(rims, r2, r3, WARM, COOL)
		wall(tris, ring(0.97, high - 0.05), ring(0.8, high - 0.014), base * 0.86)
		wall(tris, ring(1, 0.88), ring(0.97, high - 0.05), base * 0.5)
		local best, at = -1, 1
		for i, h in homes do
			if h:Dot(mid) > best then
				best, at = h:Dot(mid), i
			end
		end
		local bag = bags[at]
		for _, t in tris do
			table.insert(bag.tris, t)
		end
		local size = 0
		for _, p in ring(1, 1) do
			size += (p - mid).Magnitude / #poly * 1.5
		end
		table.insert(bag.boxes, { CFrame.lookAt(mid * 0.95, mid * 2, abs(mid.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis), V(size, size, 0.12) })
		bag.mid += mid
		bag.n += 1
	end
	local n = 0
	for _, b in bags do
		if b.n > 0 then
			n += 1
			recipes["plate" .. n] = function()
				return b
			end
			Shapes.planet[n] = (b.mid / b.n).Unit
		end
	end
	function recipes.planetrim()
		return { tris = rims, boxes = { { CF(), V(0.1, 0.1, 0.1) } } }
	end
	function recipes.planetlava()
		local tris, hue = {}, ramp3(Color3.fromHex("C22E06"), Color3.fromHex("FF8A22"), Color3.fromHex("FFF0B0"))
		local function heat(d)
			return hue(0.75 * swell(d, 5.2, 0.9) + 0.35 * swell(d, 9.5, 2.7) - 0.05)
		end
		for _, f in Shapes.sphere(3) do
			table.insert(tris, { f[1], f[2], f[3], { heat(f[1]), heat(f[2]), heat(f[3]) } })
		end
		return { tris = tris, boxes = { { CF(), V(0.1, 0.1, 0.1) } } }
	end
end

-- ЗЕМЛЯ: круг, расколотый ровно на 60 плит, размеры сразу в студах. Ноль плиты в её середине на верхней грани
Shapes.SLABS, Shapes.DISC = 60, 42
local function ground()
	local r = Random.new(23)
	local pts = { { 0, 6 } } -- под ногами героя своя плита
	for i = 2, Shapes.SLABS do
		local a = i * 2.39996 + r:NextNumber(-0.3, 0.3)
		local d = Shapes.DISC * ((i - 0.4) / Shapes.SLABS) ^ 0.62
		pts[i] = { cos(a) * d, sin(a) * d + 6 * (1 - d / Shapes.DISC) }
	end
	for i, c in pts do
		local poly = {}
		for k = 1, 20 do
			local a = k / 20 * TAU
			local d = Shapes.DISC * (1 + 0.06 * sin(k * 4.7))
			poly[k] = { cos(a) * d, sin(a) * d }
		end
		for j, o in pts do
			if j ~= i then
				local nx, ny = o[1] - c[1], o[2] - c[2]
				local len = math.sqrt(nx * nx + ny * ny)
				-- щель: у героя узкая, к краю шире
				local gap = 0.16 + 0.007 * math.sqrt(c[1] ^ 2 + c[2] ^ 2)
				poly = trim(poly, nx / len, ny / len, (nx * (c[1] + o[1]) + ny * (c[2] + o[2])) / 2 / len - gap)
			end
		end
		local mx, mz = middle(poly)
		local deep = r:NextNumber(2.2, 4.2)
		local wide = 0
		-- обход: вверх смотрит грань с обратным порядком (Z вниз по экрану)
		local function ring(k, y, wob)
			local out = {}
			for q = #poly, 1, -1 do
				local p = poly[q]
				wide = max(wide, math.sqrt((p[1] - mx) ^ 2 + (p[2] - mz) ^ 2))
				table.insert(out, V((p[1] - mx) * k, y - (wob and r:NextNumber(0, wob) or 0), (p[2] - mz) * k))
			end
			return out
		end
		local tris, shade = {}, r:NextNumber(0.8, 1)
		local top, lip, belt, low = ring(0.965, 0), ring(1, -0.16), ring(0.94, -deep * 0.45, 0.5), ring(0.5, -deep, 0.9)
		-- верх сколот гранями: середина чуть выше края, у каждой грани свой тон
		local heart, chip = ring(0.52, 0), Random.new(900 + i)
		for q = 1, #heart do
			heart[q] += V(chip:NextNumber(-0.09, 0.09) * wide, i == 1 and 0 or chip:NextNumber(0, 0.05), chip:NextNumber(-0.09, 0.09) * wide)
		end
		for q = 1, #top do
			local w = q % #top + 1
			fan(tris, { top[q], top[w], heart[w], heart[q] }, shade * chip:NextNumber(0.84, 1))
		end
		fan(tris, heart, shade * 0.93)
		wall(tris, lip, top, shade * 1.25)
		wall(tris, belt, lip, shade * 0.62)
		wall(tris, low, belt, shade * 0.5)
		local under = {}
		for q = #low, 1, -1 do
			table.insert(under, low[q])
		end
		fan(tris, under, 0.4)
		recipes["slab" .. i] = function()
			return { tris = tris, boxes = { { CF(0, -deep * 0.4, 0) * ANG(0, r:NextNumber(0, 1), 0), V(wide * 1.15, deep * 0.8, wide * 1.15) } } }
		end
		Shapes.ground[i] = V(mx, 0, mz)
	end
end

-- ДОЛИНА: гранёная земля вокруг круга плит. По бокам поднимается, впереди и сзади ровная
function recipes.valley()
	local r = Random.new(3)
	local SEG, RINGS = 44, { 38, 50, 66, 88, 118, 160, 220, 310, 440 }
	local rows, tris = {}, {}
	for i, d in RINGS do
		rows[i] = {}
		for k = 1, SEG do
			local a = (k + (i % 2) * 0.5) / SEG * TAU
			local q = d * (i == 1 and 1 or r:NextNumber(0.94, 1.06))
			local x, z = cos(a) * q, sin(a) * q
			local side = math.clamp((abs(x) - 62) / 150, 0, 1)
			local y = i == 1 and -0.5 or r:NextNumber(-0.5, 0.5) * min(1, i / 3) + side * side * 46 * r:NextNumber(0.6, 1.2) + (i > 7 and r:NextNumber(0, 6) or 0)
			rows[i][k] = V(x, y, z)
		end
	end
	for i = 1, #RINGS - 1 do
		for k = 1, SEG do
			local j = k % SEG + 1
			local a, b, c, d = rows[i][k], rows[i][j], rows[i + 1][j], rows[i + 1][k]
			local deep = 0.62 + 0.38 * (i / #RINGS)
			local s1, s2 = r:NextNumber(0.78, 1) * deep, r:NextNumber(0.78, 1) * deep
			if i % 2 == 0 then
				fan(tris, { a, b, d }, s1)
				fan(tris, { b, c, d }, s2)
			else
				fan(tris, { a, b, c }, s1)
				fan(tris, { a, c, d }, s2)
			end
		end
	end
	return { tris = tris, boxes = { { CF(0, -2.6, -240), V(920, 4, 380) }, { CF(0, -2.6, 255), V(920, 4, 410) }, { CF(-255, -2.6, 0), V(410, 4, 100) }, { CF(255, -2.6, 0), V(410, 4, 100) } } }
end

-- БАЗАЛЬТ: пучок шестигранных столбов ступенями, как у настоящего. Высота около 1, ширина около 1
local HEX = 0.115
local function bunch(v)
	local r = Random.new(50 + v)
	local list = {}
	for i = -4, 4 do
		for j = -4, 4 do
			local x, z = (i + (j % 2) * 0.5) * HEX * 1.76, j * HEX * 1.53
			local d = math.sqrt(x * x + z * z)
			if d < 0.5 + r:NextNumber(-0.06, 0.06) then
				local h = max(0.12, (1 - d * 1.35) * 0.95 + r:NextNumber(-0.16, 0.16))
				local low, high, lean = {}, {}, V(r:NextNumber(-0.02, 0.02), 0, r:NextNumber(-0.02, 0.02))
				local slope = V(r:NextNumber(-0.25, 0.25), 0, r:NextNumber(-0.25, 0.25))
				for k = 6, 1, -1 do
					local a = k / 6 * TAU + 0.52
					local p = V(cos(a), 0, sin(a)) * HEX * 0.985
					table.insert(low, V(x, -0.08, z) + p)
					table.insert(high, V(x, h + p:Dot(slope), z) + p + lean)
				end
				table.insert(list, { low = low, high = high, shade = r:NextNumber(0.62, 0.8), x = x, z = z, h = h })
			end
		end
	end
	return list
end
for v = 1, 4 do
	recipes["basalt" .. v] = function()
		local tris, boxes = {}, {}
		for _, o in bunch(v) do
			shaded(tris, o.low, o.high, gray(o.shade * 0.4), gray(o.shade * min(1, 0.55 + 0.6 * o.h)))
			fan(tris, o.high, min(1, 0.72 + 0.4 * o.h))
			table.insert(boxes, { CF(o.x, o.h / 2, o.z) * ANG(0, 0, PI / 2), V(o.h, HEX * 1.9, HEX * 1.9), CYL })
		end
		-- без сеток хватит самых высоких столбов, зато потолще
		table.sort(boxes, function(a, b)
			return a[2].X > b[2].X
		end)
		for i = #boxes, 8, -1 do
			boxes[i] = nil
		end
		for _, b in boxes do
			b[2] = V(b[2].X, HEX * 3, HEX * 3)
		end
		return { tris = tris, boxes = boxes }
	end
end

-- ТЁСАНЫЕ КАМНИ
-- где стоят столбы: x, z, ширина, высота. Середина открыта: и вперёд, и назад
Shapes.spots = {
	{ -51, -22, 34, 42 }, { -56, 12, 30, 34 }, { -50, 40, 26, 30 }, { -72, -58, 38, 58 }, { -84, -8, 40, 60 }, { -78, 44, 38, 52 }, { -62, -94, 34, 44 }, { -110, -110, 52, 84 }, { -116, 20, 52, 78 },
	{ 52, -4, 32, 40 }, { 54, 26, 28, 30 }, { 82, -18, 32, 36 }, { 84, -70, 38, 40 }, { 86, 14, 40, 58 }, { 74, 52, 36, 46 }, { 130, -40, 50, 60 }, { 118, 60, 50, 76 },
	{ -34, 78, 26, 26 }, { 38, 84, 28, 32 }, { -58, 104, 40, 50 }, { 66, 112, 42, 54 }, { 146, -120, 50, 60 },
}
-- РАЗРЕЗ: взмах рассёк столбы по обе стороны долины. low<i> пень, top<i> то, что съедет, seam<i> светящийся шов между ними.
-- Срез косой, вниз и наружу: верхушки уезжают от середины и не закрывают героя. sliced[i] = { n: наклон, at: точка на срезе }
Shapes.sliced = {}
for i, o in Shapes.spots do
	local lean, mid = V(o[1] < 0 and -0.42 or 0.42, 1, 0).Unit, V(o[1], min(26, max(9, o[4] * 0.4)), o[2])
	-- та же плоскость в осях самого столба
	local size, turn, at = V(o[3], o[4], o[3]), ANG(0, i * 1.7, 0), V(o[1], -2, o[2])
	local n = turn:VectorToObjectSpace(lean) * size
	local d = lean:Dot(mid - at)
	local top = 0
	for _, q in bunch(i % 4 + 1) do
		top = max(top, V(q.x, q.h, q.z):Dot(n) - d)
	end
	-- слишком дальние не режем: их не видно. Верхушка тоньше 4 студов не считается
	if top > 4 and V(o[1], 0, o[2]).Magnitude < 125 then
		Shapes.sliced[i] = { n = lean, at = mid }
		local function side(keep)
			local tris = {}
			for _, q in bunch(i % 4 + 1) do
				local faces = { q.high }
				for k = 1, 6 do
					local j = k % 6 + 1
					table.insert(faces, { q.low[k], q.low[j], q.high[j], q.high[k] })
				end
				for _, f in cut(faces, n * keep, d * keep) do
					local flat = true
					for _, c in f do
						flat = flat and abs(c:Dot(n) - d) < 1e-2
					end
					if flat or f == q.high then
						fan(tris, f, 1)
					else
						for m = 2, #f - 1 do
							if (f[m] - f[1]):Cross(f[m + 1] - f[1]).Magnitude > 1e-7 then
								local set = {}
								for e, c in { f[1], f[m], f[m + 1] } do
									set[e] = gray(q.shade * min(1, 0.4 + 0.75 * max(0, c.Y)))
								end
								table.insert(tris, { f[1], f[m], f[m + 1], set })
							end
						end
					end
				end
			end
			return { tris = tris, boxes = { { CF(0, 0.3, 0), V(0.6, 0.6, 0.6) } } }
		end
		recipes["low" .. i] = function()
			return side(1)
		end
		recipes["top" .. i] = function()
			return side(-1)
		end
		recipes["seam" .. i] = function()
			local tris = {}
			for _, q in bunch(i % 4 + 1) do
				local rim, hit = {}, true
				for k = 1, 6 do
					local a, b = q.low[k], q.high[k]
					local da, db = a:Dot(n) - d, b:Dot(n) - d
					hit = hit and da < 0 and db > 0
					rim[k] = hit and a:Lerp(b, da / (da - db)) or a
				end
				if hit then
					local mid, up = V(0, 0, 0), V(0, 0.32 / o[4], 0)
					for _, c in rim do
						mid += c / 6
					end
					local low, high = {}, {}
					for k, c in rim do
						local wide = mid + (c - mid) * 1.05
						low[k], high[k] = wide - up, wide + up
					end
					wall(tris, low, high)
				end
			end
			return { tris = tris, boxes = { { CF(0, 0.3, 0), V(0.6, 0.02, 0.6) } } }
		end
	end
end
for i = 1, 5 do
	recipes["rock" .. i] = function()
		return stone(80 + i, V(1, 0.6 + 0.09 * i, 0.8 + 0.05 * i), 13, 0.3)
	end
end
-- ГОЛЕМ: свои камни для груди, живота, головы, плеч, рук, кулаков и ног, размеры около 1
for name, o in {
	chest = { V(1.5, 1, 0.95), 12, 0.2 }, belly = { V(1, 0.7, 0.75), 11, 0.18 }, skull = { V(0.8, 0.72, 0.8), 13, 0.22 }, brow = { V(0.86, 0.22, 0.3), 9, 0.2 }, jaw = { V(0.62, 0.26, 0.5), 9, 0.2 },
	pauldron = { V(0.95, 0.8, 1), 15, 0.32 }, arm = { V(0.5, 0.95, 0.5), 10, 0.2 }, fist = { V(0.85, 0.85, 0.9), 14, 0.26 }, thigh = { V(0.6, 0.8, 0.62), 10, 0.2 }, foot = { V(0.8, 0.5, 1), 12, 0.22 },
} do
	recipes["golem_" .. name] = function()
		return stone(#name * 17 + string.byte(name), o[1], o[2], o[3])
	end
end

-- ЯЗЫКИ СИЛЫ И ОГНЯ: пучок изогнутых клинков пламени высотой 1. По нему снизу вверх бежит волна, острые язычки рождаются у корня и срываются с верхушки.
-- FLIP фаз по кругу: последняя переходит в первую, сцена листает их двадцать раз в секунду, и пламя живое.
-- Корень раскалённый, к кончику и к кромке цвет темнее. Цвета множатся на цвет детали: f огонь, a сила героя
Shapes.FLIP, Shapes.FLAMES = 10, 3
for kind, hue in {
	f = ramp3(Color3.new(0.74, 0.16, 0.1), Color3.new(1, 0.56, 0.3), Color3.new(1, 1, 1)),
	a = ramp3(Color3.new(0.3, 0.12, 0.78), Color3.new(0.8, 0.46, 1), Color3.new(1, 1, 1)),
} do
	for v = 1, Shapes.FLAMES do
		for phase = 1, Shapes.FLIP do
			recipes["flame_" .. kind .. v .. "_" .. phase] = function()
				local r = Random.new(200 + v * 7)
				local tris, go = {}, (phase - 1) / Shapes.FLIP
				local ph, amp, bend = r:NextNumber(0, TAU), r:NextNumber(0.055, 0.085), r:NextNumber(-0.14, 0.14)
				-- клинок: корень на месте, волна растёт к кончику
				local function blade(x0, high, fat, lean, shift)
					local function spine(u)
						local a = ph + shift - go * TAU
						return x0 + amp * high * (sin(a + u * 5) - sin(a)) * u ^ 0.9 + (bend + lean) * u * u * high, u * high
					end
					painted(tris, spine, function(u)
						local swell = 1 + 0.16 * sin(ph + shift + u * 9 - go * TAU) * u
						return fat * swell * (0.55 + 0.45 * sin(PI * min(1, 0.2 + u))) * (1 - u) ^ 0.72
					end, 0.5, 11, function(u, rim)
						return hue((1 - u * high) ^ 1.25 * 1.08 - 0.3 * rim - 0.04)
					end)
					return spine
				end
				local main = blade(0, 1, 0.16, 0, 0)
				local l, m = r:NextNumber(0.5, 0.66), r:NextNumber(0.62, 0.8)
				blade(-0.13, l, 0.1, -0.16, 2.1)
				blade(0.12, m, 0.105, 0.14, 4)
				-- язычки: у корня малы, посередине велики, у верхушки сходят на нет
				for i = 1, 3 do
					local q = (go + i / 3) % 1
					local big, side = sin(PI * q) ^ 0.8, i % 2 == 0 and 1 or -1
					local y0 = 0.12 + 0.72 * q
					local x0 = main(y0)
					local out = 0.07 + 0.12 * q
					painted(tris, function(u)
						return x0 + side * (0.05 * (1 - q) + out * (1 - (1 - u) ^ 2)) + bend * 0.3 * u, y0 + 0.3 * big * (0.35 * u + 0.65 * u * u)
					end, function(u)
						return 0.055 * big * (0.7 + 0.3 * sin(PI * u)) * (1 - u) ^ 0.7 + 0.0005
					end, 0.5, 6, function(u, rim)
						return hue((1 - y0) * 1.05 - 0.35 * u - 0.2 * rim)
					end)
				end
				-- без сеток: три бруска
				local x1, x2 = main(0.3), main(0.7)
				return { tris = tris, boxes = { { CF(x1 * 0.5, 0.22, 0) * ANG(0, PI / 4, 0), V(0.22, 0.46, 0.22) }, { CF(x1, 0.52, 0) * ANG(0, PI / 4, -x2), V(0.16, 0.34, 0.16) }, { CF(x2, 0.8, 0) * ANG(0, PI / 4, -x2), V(0.08, 0.36, 0.08) } } }
			end
		end
	end
end

-- СЕРП: сжатый раскалённый воздух перед планетой. Дуга вокруг неё, лицом к камере (+Z), нос в сторону +Y, радиус планеты 1.
-- Три ленты: у носа толстые и белые, к краям тонкие и красные, концы отрываются и уходят назад
for v = 1, 4 do
	recipes["crescent" .. v] = function()
		local r = Random.new(910 + v)
		local tris = {}
		local hue = ramp3(Color3.new(0.7, 0.1, 0.04), Color3.new(1, 0.5, 0.14), Color3.new(1, 0.97, 0.8))
		for i, o in { { 1.015, 0.05, 1.5 }, { 1.075, 0.026, 1.25 }, { 1.15, 0.016, 1.02 } } do
			for _, side in { -1, 1 } do
				local wob, ph = r:NextNumber(0.008, 0.02), r:NextNumber(0, TAU)
				local long = o[3] * r:NextNumber(0.9, 1.12)
				painted(tris, function(u)
					local a = side * long * u - side * 0.05
					local d = o[1] + (0.16 + 0.08 * i) * u ^ 2.6 + wob * sin(u * 9 + ph) * u
					return sin(a) * d, cos(a) * d
				end, function(u)
					return o[2] * (1 - u) ^ 0.8 * (1 + 0.25 * sin(u * 13 + ph))
				end, 0.4, 18, function(u, rim)
					return hue(1.02 - 0.85 * u - 0.3 * rim - 0.12 * (i - 1))
				end)
			end
		end
		return { tris = tris, boxes = { { CF(0, 1.03, 0), V(0.7, 0.06, 0.04) }, { CF(0.62, 0.84, 0) * ANG(0, 0, -0.65), V(0.6, 0.04, 0.03) }, { CF(-0.62, 0.84, 0) * ANG(0, 0, 0.65), V(0.6, 0.04, 0.03) } } }
	end
end
-- ОТОРВАВШИЙСЯ ЯЗЫК: летит в хвосте планеты. Оба конца острые, вдоль Y, длина 1, голова (0) светлая, хвост рваный
for v = 1, 3 do
	recipes["lick" .. v] = function()
		local r = Random.new(940 + v)
		local tris = {}
		local hue = ramp3(Color3.new(0.66, 0.08, 0.04), Color3.new(1, 0.5, 0.16), Color3.new(1, 0.95, 0.72))
		for i = 1, 4 do
			local ph, x0, from, len = r:NextNumber(0, TAU), (i - 2.5) * 0.05, i == 1 and 0 or r:NextNumber(0.08, 0.4), i == 1 and 1 or r:NextNumber(0.35, 0.6)
			painted(tris, function(u)
				return x0 * (1 + u) + 0.035 * sin(ph + u * 6) * u, from + len * u
			end, function(u)
				return (i == 1 and 0.06 or 0.032) * sin(PI * u ^ 0.55) ^ 0.9 * (1 + 0.3 * sin(ph + u * 12)) + 0.0006
			end, 0.5, 14, function(u, rim)
				return hue(1 - 0.95 * (from + len * u) - 0.28 * rim)
			end)
		end
		return { tris = tris, boxes = { { CF(0, 0.4, 0) * ANG(0, PI / 4, 0), V(0.08, 0.7, 0.08) } } }
	end
end
-- ВОЛНА ВЕТРА: рваное кольцо воздуха радиуса 1 вокруг оси Z. Длинные мягкие пряди, оба конца острые, чуть сносит назад (+Z)
for v = 1, 3 do
	recipes["gust" .. v] = function()
		local r = Random.new(960 + v)
		local tris = {}
		local hue = ramp3(Color3.new(0.5, 0.3, 0.6), Color3.new(0.9, 0.7, 0.85), Color3.new(1, 0.96, 0.94))
		for i = 1, 15 do
			local a0, long = (i + r:NextNumber(-0.3, 0.3)) / 15 * TAU, r:NextNumber(0.55, 1.15)
			local d0, fat, back = r:NextNumber(0.93, 1.05), r:NextNumber(0.012, 0.03), r:NextNumber(-0.02, 0.22)
			local rows, dye = {}, {}
			for k = 0, 12 do
				local u = k / 12
				local a, d = a0 + long * u, d0 + 0.07 * u * u
				local out, w = V(cos(a), sin(a), 0), fat * sin(PI * min(1, 0.03 + u * 0.97)) ^ 0.8 + 0.0008
				local mid = out * d + V(0, 0, back * u)
				rows[k + 1] = { mid + out * w, mid + V(0, 0, w * 0.8), mid - out * w, mid - V(0, 0, w * 0.8) }
				local c = hue(0.35 + 0.65 * sin(PI * u))
				dye[k + 1] = c
			end
			for k = 1, 12 do
				shaded(tris, rows[k], rows[k + 1], dye[k], dye[k + 1])
			end
		end
		return { tris = tris, boxes = { { CF(), V(0.1, 0.1, 0.1) } } }
	end
end

-- КЛУБ ДЫМА: гроздь гранёных шаров радиуса около 1. Свет нарисован прямо на гранях.
-- dust: светлый верх, тёмный низ, красит сцена. soot: чёрный дым, со стороны взрыва (-Z) и снизу он горит
local ICO = {}
do
	local g = (1 + math.sqrt(5)) / 2
	local p = { V(-1, g, 0), V(1, g, 0), V(-1, -g, 0), V(1, -g, 0), V(0, -1, g), V(0, 1, g), V(0, -1, -g), V(0, 1, -g), V(g, 0, -1), V(g, 0, 1), V(-g, 0, -1), V(-g, 0, 1) }
	for _, f in { { 1, 12, 6 }, { 1, 6, 2 }, { 1, 2, 8 }, { 1, 8, 11 }, { 1, 11, 12 }, { 2, 6, 10 }, { 6, 12, 5 }, { 12, 11, 3 }, { 11, 8, 7 }, { 8, 2, 9 }, { 4, 10, 5 }, { 4, 5, 3 }, { 4, 3, 7 }, { 4, 7, 9 }, { 4, 9, 10 }, { 5, 10, 6 }, { 3, 5, 12 }, { 7, 3, 11 }, { 9, 7, 8 }, { 10, 9, 2 } } do
		local a, b, c = p[f[1]].Unit, p[f[2]].Unit, p[f[3]].Unit
		local d, e, h = (a + b).Unit, (b + c).Unit, (c + a).Unit
		for _, t in { { a, d, h }, { d, b, e }, { h, e, c }, { d, e, h } } do
			table.insert(ICO, t)
		end
	end
end
for v = 1, 3 do
	for _, kind in { "dust", "soot" } do
		recipes[kind .. v] = function()
			local r = Random.new(700 + v)
			local tris, balls = {}, { { V(0, 0.05, 0), 0.7 } }
			for i = 1, 7 do
				local a = i / 7 * TAU + r:NextNumber(-0.4, 0.4)
				balls[i + 1] = { V(cos(a) * 0.62, r:NextNumber(-0.22, 0.3), sin(a) * 0.55) * r:NextNumber(0.7, 1.2), r:NextNumber(0.34, 0.6) }
			end
			local heat = ramp3(Color3.fromHex("241016"), Color3.fromHex("9C2E10"), Color3.fromHex("FFB450"))
			for _, b in balls do
				-- мятый камень, а не шар: рёбра видно, одна грань одного тона
				local rough = {}
				local function at(d)
					local key = string.format("%.3f %.3f %.3f", d.X, d.Y, d.Z)
					rough[key] = rough[key] or r:NextNumber(0.78, 1.14)
					return b[1] + d * V(1.08, 0.86, 1) * b[2] * rough[key]
				end
				for _, t in ICO do
					local x, y, z = at(t[1]), at(t[2]), at(t[3])
					local d = (y - x):Cross(z - x).Unit
					local jit = r:NextNumber(-0.05, 0.05)
					if kind == "dust" then
						fan(tris, { x, y, z }, 0.52 + 0.36 * d.Y + 0.14 * d.X + jit)
					else
						local c = heat(0.2 - 0.36 * d.Z - 0.42 * d.Y + 0.24 * abs(d.X) - 0.2 * b[1].Y + jit * 2)
						table.insert(tris, { x, y, z, { c, c, c } })
					end
				end
			end
			return { tris = tris, boxes = { { CF(), V(1.7, 1.5, 1.6), BALL }, { CF(0.5, 0.2, 0.2), V(1.1, 1, 1), BALL } } }
		end
	end
end

-- ОГНЕННЫЙ КЛУБ: гроздь гранёных шаров. Во впадинах между ними пламя, снаружи тёмная остывшая корка
for v = 1, 3 do
	recipes["blast" .. v] = function()
		local r = Random.new(730 + v)
		local tris, balls = {}, { { V(0, 0, 0), 0.66 } }
		for i = 1, 9 do
			local a, up = i * 2.4 + r:NextNumber(-0.3, 0.3), r:NextNumber(-0.5, 0.75)
			balls[i + 1] = { V(cos(a) * 0.72, up * 0.7, sin(a) * 0.5) * r:NextNumber(0.8, 1.12), r:NextNumber(0.34, 0.52) }
		end
		local heat = ramp3(Color3.fromHex("3A1012"), Color3.fromHex("E2440E"), Color3.fromHex("FFE08A"))
		for _, b in balls do
			local rough = {}
			local function at(d)
				local key = string.format("%.3f %.3f %.3f", d.X, d.Y, d.Z)
				rough[key] = rough[key] or r:NextNumber(0.86, 1.1)
				return b[1] + d * b[2] * rough[key]
			end
			-- цвет в вершинах: пятна жара мягкие
			local function dye(p, d)
				return heat(1.86 - 1.12 * p.Magnitude - 0.3 * d.Y)
			end
			for _, t in ICO do
				local x, y, z = at(t[1]), at(t[2]), at(t[3])
				table.insert(tris, { x, y, z, { dye(x, t[1]), dye(y, t[2]), dye(z, t[3]) } })
			end
		end
		return { tris = tris, boxes = { { CF(), V(1.8, 1.6, 1.5), BALL }, { CF(0.6, 0.3, 0.3), V(1.1, 1, 1), BALL } } }
	end
end

-- ВИХРЬ СИЛЫ: запятая, которая закручивается к рукояти. В плоскости XY, голова на радиусе 1, хвост дальше и тоньше
for v = 1, 3 do
	recipes["wisp" .. v] = function()
		local tris, boxes = {}, {}
		local long, fat = 1.1 + 0.45 * v, 0.1 - 0.018 * v
		local hue = ramp3(Color3.new(0.22, 0.08, 0.6), Color3.new(0.72, 0.36, 1), Color3.new(1, 1, 1))
		local function path(u)
			local a, d = -long * (1 - u), 1 + 0.42 * (1 - u) ^ 1.4
			return cos(a) * d, sin(a) * d
		end
		painted(tris, path, function(u)
			return fat * u ^ 1.3 * (1 - u) ^ 0.35 * 1.7
		end, 0.55, 18, function(u, rim)
			return hue(u ^ 1.4 * 1.05 - 0.3 * rim)
		end)
		for i = 1, 4 do
			local x, y = path(i / 5)
			local x1, y1 = path(i / 5 + 0.02)
			table.insert(boxes, { CF(x, y, 0) * ANG(0, 0, math.atan2(y1 - y, x1 - x)), V(long * 0.27, fat * i / 5, fat * 0.4) })
		end
		return { tris = tris, boxes = boxes }
	end
end

-- ВЗМАХ: одна толстая дуга вокруг героя, лежит в XZ, радиус 1. Голова дуги (+угол) толстая, хвост тонкий
local function sweep(from, till, fat, thick, seed)
	local tris, boxes, rows, n = {}, {}, {}, 34
	for i = 0, n do
		local u = i / n
		local a = from + (till - from) * u
		local w = max(0.002, fat * (u ^ 0.75 * (1 - u) ^ 0.28) * 1.45)
		local h = thick * (w / fat) ^ 0.7
		local d = V(sin(a), 0, -cos(a))
		-- наружный край чуть зубчатый: видно, что это рез, а не обруч
		local out = 1 + (i % 2 == 0 and 0.018 or 0) * seed
		rows[i + 1] = { d * out, d * (1 - w * 0.4) + V(0, h, 0), d * (1 - w), d * (1 - w * 0.4) - V(0, h, 0) }
		if i % 3 == 1 then
			table.insert(boxes, { CFrame.lookAt(d * (1 - w / 2), Vector3.zero), V((till - from) / n * 3.3, h * 1.4, w) })
		end
	end
	for i = 1, n do
		wall(tris, rows[i], rows[i + 1])
	end
	fan(tris, { rows[1][4], rows[1][3], rows[1][2], rows[1][1] })
	fan(tris, rows[n + 1])
	return { tris = tris, boxes = boxes }
end
-- МАЗОК: тот же взмах, но нарисован по стадиям, как в мультфильме. Голова дуги бежит вперёд, хвост рвётся на волоски и догоняет её.
-- Слои: e раскалённый край снаружи, m середина, d тёмный след внутри. 14 стадий, сцена листает их и между ними плавно ведёт размер
Shapes.STROKE = 14
do
	local A0, A1, FAT, ALL = -2.95, 2.5, 0.6, 9
	local r = Random.new(77)
	local late, thin, wave = {}, {}, {}
	for j = 1, ALL do
		-- у каждого волоска свой хвост: наружные держатся дольше
		late[j], thin[j], wave[j] = 0.12 + 0.3 * r:NextNumber() * (1.15 - j / ALL) + (j == 1 and 0.1 or 0), r:NextNumber(0.45, 0.95), r:NextNumber(0, TAU)
	end
	local flow = { m = ramp3(Color3.new(0.5, 0.26, 0.9), Color3.new(0.86, 0.6, 1), Color3.new(1, 1, 1)), e = ramp3(Color3.new(0.78, 0.6, 1), Color3.new(0.97, 0.92, 1), Color3.new(1, 1, 1)) }
	flow.d = flow.m
	for stage = 1, Shapes.STROKE do
		local s = (stage - 0.4) / Shapes.STROKE
		local head = A0 + (A1 - A0) * (1 - (1 - min(1, s / 0.5)) ^ 2.4)
		for layer, o in { e = { 1, 1 }, m = { 2, 6 }, d = { 7, 9 } } do
			recipes["stroke_" .. layer .. stage] = function()
				local tris = {}
				for j = o[1], o[2] do
					local tail = A0 + (A1 - A0) * max(0, (s - late[j]) / (1.04 - late[j])) ^ 1.5
					if head - tail > 0.08 then
						local n = math.ceil((head - tail) / (A1 - A0) * 38) + 3
						local gone = max(0, (s - 0.2) / 0.8)
						local rows = {}
						for i = 0, n do
							local u = i / n
							local a = tail + (head - tail) * u
							-- ширина всей дуги в этом месте: у головы толще, оба конца острые
							local all = FAT * u ^ 0.8 * (1 - u) ^ 0.3 * 1.5 * (1 - 0.45 * gone)
							local w = all / ALL * (1 - thin[j] * gone ^ 0.8)
							local mid = 1 - all * (j - 0.5) / ALL + 0.02 * gone * sin(a * 5 + wave[j])
							local dir = V(sin(a), 0, -cos(a))
							local h = max(0.001, w * 0.32 + 0.012 * u * (1 - u))
							w = max(0.001, w)
							-- соседние волоски чуть заходят друг на друга, пока дуга целая
							local half = w * (0.5 + 0.12 * (1 - gone))
							rows[i + 1] = { dir * (mid + half), dir * mid + V(0, h, 0), dir * (mid - half), dir * mid - V(0, h, 0) }
						end
						for i = 1, n do
							shaded(tris, rows[i], rows[i + 1], flow[layer](((i - 1) / n) ^ 0.8 * 1.15), flow[layer]((i / n) ^ 0.8 * 1.15))
						end
					end
				end
				if #tris == 0 then
					-- хвост уже догнал голову: точка, чтобы сетка не была пустой
					fan(tris, { V(0, 0, 0), V(0.001, 0, 0), V(0, 0.001, 0.001) })
				end
				return { tris = tris, boxes = { { CF(0, 0, -1), V(0.1, 0.02, 0.1) } } }
			end
		end
	end
end
function recipes.slash()
	return sweep(-2.7, 2.35, 0.44, 0.11, 1)
end
function recipes.slashcore()
	return sweep(-2.3, 2.33, 0.07, 0.035, 0)
end

-- БЛИК: четыре тонких луча в плоскости XY, радиус 1
function recipes.glint()
	local tris, boxes = {}, {}
	local rim = {}
	for i = 0, 7 do
		local a = i / 8 * TAU
		local d = i % 2 == 1 and 0.075 or i % 4 == 0 and 1 or 0.62
		rim[8 - i] = V(cos(a) * d, sin(a) * d, 0)
	end
	for i = 1, 8 do
		local a, b = rim[i], rim[i % 8 + 1]
		fan(tris, { a, b, V(0, 0, -0.05) })
		fan(tris, { b, a, V(0, 0, 0.05) })
	end
	table.insert(boxes, { CF(), V(1.5, 0.05, 0.05) })
	table.insert(boxes, { CF(), V(0.05, 1, 0.05) })
	return { tris = tris, boxes = boxes }
end

-- ТРЕЩИНА ЛАВЫ: плоская рваная молния длиной 1 вдоль -Z, у корня широкая
for v = 1, 4 do
	recipes["vein" .. v] = function()
		local r = Random.new(310 + v)
		local left, right, boxes, x, n = {}, {}, {}, 0, 13
		local px, pz
		for i = 0, n do
			local u = i / n
			local z = -u
			if i > 0 then
				-- длинный почти прямой кусок и короткий резкий скачок
				x += (i % 2 == 0 and r:NextNumber(0.035, 0.06) or r:NextNumber(-0.018, 0.018)) * (i % 4 == 0 and -1 or 1)
			end
			local w = 0.026 * (1 - u) ^ 0.6 * r:NextNumber(0.6, 1.3) + 0.0012
			left[i + 1], right[i + 1] = V(x - w, 0, z), V(x + w, 0, z)
			if px then
				local a, b = V(px, 0, pz), V(x, 0, z)
				table.insert(boxes, { CFrame.lookAt((a + b) / 2, b), V(w * 2, 0.4, (b - a).Magnitude * 1.1) })
			end
			px, pz = x, z
		end
		local tris = {}
		local up, down = V(0, 0.5, 0), V(0, -0.5, 0)
		for i = 1, n do
			local a, b, c, d = left[i], right[i], right[i + 1], left[i + 1]
			fan(tris, { a + up, b + up, c + up, d + up })
			fan(tris, { d + down, c + down, b + down, a + down })
			fan(tris, { b + down, c + down, c + up, b + up })
			fan(tris, { d + down, a + down, a + up, d + up })
		end
		-- боковые ветки
		for _, k in { 3, 5, 8, 10 } do
			local a, b, s = left[k], right[k + 1], k % 2 == 0 and 1 or -1
			local tip = (a + b) / 2 + V(s * r:NextNumber(0.09, 0.17), 0, -r:NextNumber(0.04, 0.12))
			local p, q = a + (b - a) * (s > 0 and 0.4 or 0), a + (b - a) * (s > 0 and 1 or 0.6)
			local poly = s > 0 and { p, q, tip } or { p, q, tip }
			if (poly[2] - poly[1]):Cross(poly[3] - poly[1]).Y < 0 then
				poly = { poly[1], poly[3], poly[2] }
			end
			fan(tris, { poly[1] + up, poly[2] + up, poly[3] + up })
			fan(tris, { poly[3] + down, poly[2] + down, poly[1] + down })
		end
		return { tris = tris, boxes = boxes }
	end
end

-- НЕБО: чёрная половина над линией и под ней, край рваный и у обеих один и тот же: закрыто, и шва нет.
-- X вдоль линии, Y поперёк, размеры в студах. Каждая половина из трёх полос: чернота тает от щели наружу
Shapes.LONG = 2000
Shapes.jag = {}
do
	-- рваный край: крупный излом, на нём средний, на нём мелкие зубцы. Шаги разные, поэтому на пилу не похоже
	local r = Random.new(91)
	local x, far = -Shapes.LONG / 2, 0
	local slow, goal = 0, 20
	while x < Shapes.LONG / 2 do
		table.insert(Shapes.jag, { x, slow + r:NextNumber(-1, 1) * (r:NextNumber() < 0.34 and 36 or 15) })
		local step = r:NextNumber() < 0.16 and r:NextNumber(30, 48) or r:NextNumber(6, 20)
		x += step
		far -= step
		if far < 0 then
			far, goal = r:NextNumber(50, 130), r:NextNumber(-26, 26)
		end
		slow += (goal - slow) * min(1, step / 45)
	end
	table.insert(Shapes.jag, { Shapes.LONG / 2, 0 })
	Shapes.jag[1][2] = 0
end
-- полоса вдоль разрыва: near(x) и far(x) края поперёк, z толщина
local function strip(near, far, side, thick)
	local tris, boxes, z = {}, {}, V(0, 0, thick)
	for i = 1, #Shapes.jag - 1 do
		local a, b = Shapes.jag[i], Shapes.jag[i + 1]
		local p, q = V(a[1], near(a, i), 0), V(b[1], near(b, i + 1), 0)
		local s, t = V(b[1], far(b, i + 1), 0), V(a[1], far(a, i), 0)
		local f = side > 0 and { p, q, s, t } or { t, s, q, p }
		fan(tris, { f[1] + z, f[2] + z, f[3] + z, f[4] + z })
		fan(tris, { f[4] - z, f[3] - z, f[2] - z, f[1] - z })
		local e1, e2 = side > 0 and p or q, side > 0 and q or p
		fan(tris, { e1 - z, e2 - z, e2 + z, e1 + z }) -- торец разрыва
	end
	-- запасной вид: излом грубее, только там, где его видит камера, иначе брусков выходит за сотню на каждый край
	local i, n = 1, #Shapes.jag
	while i < n do
		local k = min(n, i + 1)
		local gap = abs(Shapes.jag[i][1]) < 420 and 34 or 400
		while k < n and Shapes.jag[k][1] - Shapes.jag[i][1] < gap do
			k += 1
		end
		local a, b = Shapes.jag[i], Shapes.jag[k]
		local p, q = V(a[1], near(a, i), 0), V(b[1], near(b, k), 0)
		local s, t = V(b[1], far(b, k), 0), V(a[1], far(a, i), 0)
		local mid, tip = (p + q + s + t) / 4, (q + s - p - t) / 2
		table.insert(boxes, { CF(mid) * ANG(0, 0, math.atan2(tip.Y, tip.X)), V(tip.Magnitude, max(1, abs((s + t - p - q).Y) / 2), thick * 2) })
		i = k
	end
	return { tris = tris, boxes = boxes }
end
for part, side in { up = 1, down = -1 } do
	recipes[part .. 1] = function()
		return strip(function(p)
			return p[2]
		end, function()
			return side * 90
		end, side, 2)
	end
	recipes[part .. 2] = function()
		local h = 900
		local z = V(Shapes.LONG, h, 4)
		local tris = {}
		for _, f in cube(z) do
			fan(tris, f)
		end
		for _, t in tris do
			for k = 1, 3 do
				t[k] += V(0, side * (90 + h / 2), 0)
			end
		end
		return { tris = tris, boxes = { { CF(0, side * (90 + h / 2), 0), z } } }
	end
	-- горящий край: белая рваная кромка и широкая цветная за ней
	for name, o in { edge = { 2, 8 }, burn = { 4, 15 } } do
		recipes[name .. part] = function()
			local r = Random.new(#name + side)
			local w = {}
			for i in Shapes.jag do
				w[i] = r:NextNumber(o[1], o[2]) 
			end
			return strip(function(p)
				return p[2] - side * 0.6
			end, function(p, i)
				return p[2] + side * w[i]
			end, side, name == "edge" and 3.4 or 2.7)
		end
	end
end
-- ТУМАННОСТЬ: плоская сетка, цвет в каждой точке свой, между точками он плавно перетекает. Облака считает шум.
-- X вдоль разрыва. Вторая такая же, но красная: небо краснеет перед планетой
local function cloud(x, y, seed)
	-- шум на шуме: клубы закручиваются, а не лежат ровными пятнами
	local n = math.noise
	local wx, wy = n(x * 1.3, y * 1.3, seed) * 0.9, n(x * 1.3, y * 1.3, seed + 7.7) * 0.9
	local v, amp, f = 0, 0.55, 1.5
	for _ = 1, 5 do
		v += amp * n((x + wx) * f, (y + wy) * f, seed + f)
		amp, f = amp * 0.55, f * 2.03
	end
	return v
end
for name, C in {
	nebula = { "05051C", "15218C", "3A1CC0", "9A28E0", "FF48B8", "FFD6F6", "2C5CFF" },
	nebulared = { "160306", "4A0A12", "8A1418", "D0281C", "FF5A2A", "FFD0A0", "B01A3A" },
} do
	recipes[name] = function()
		local W, H, NX, NY = 2040, 980, 136, 66 -- деталь в Roblox не бывает больше 2048, треугольников в сетке не больше 20000
		local pal, tris, pts = {}, {}, {}
		for i, c in C do
			pal[i] = Color3.fromHex(c)
		end
		local function sm(a, b, v)
			local k = math.clamp((v - a) / (b - a), 0, 1)
			return k * k * (3 - 2 * k)
		end
		for i = 0, NX do
			pts[i] = {}
			for j = 0, NY do
				local x, y = (i / NX - 0.5) * W, (j / NY - 0.5) * H + 60
				local u, v = x / 260, y / 260
				-- гуще вдоль разрыва, к краям редеет
				local band = math.exp(-(y / 150) ^ 2)
				local d = 0.34 + 0.5 * band + 1.15 * cloud(u, v, 3.1)
				-- тёмный карман там, где загорится искра планеты: на ярком облаке её не видно
				d -= 0.62 * math.exp(-((x - 325) / 125) ^ 2 - ((y + 2) / 95) ^ 2)
				local tint = 0.56 + 1.35 * cloud(u * 0.7, v * 0.7, 11.4)
				local c = pal[1]:Lerp(pal[2], sm(0.12, 0.6, d))
				c = c:Lerp(pal[7], sm(0.35, 0.9, d) * sm(0.55, 0.15, tint) * 0.85)
				c = c:Lerp(pal[3], sm(0.4, 0.8, d) * sm(0.25, 0.55, tint) * 0.9)
				c = c:Lerp(pal[4], sm(0.55, 0.95, d) * sm(0.4, 0.7, tint) * 0.9)
				c = c:Lerp(pal[5], sm(0.72, 1.12, d) * sm(0.5, 0.85, tint) * 0.9)
				c = c:Lerp(pal[6], sm(1.05, 1.5, d) * 0.5)
				-- тёмные жилы пыли
				local vein = 1 - abs(cloud(u * 1.1 + 4, v * 1.6, 21.7)) * 5.5
				c = c:Lerp(pal[1], math.clamp(vein, 0, 1) * 0.72 * sm(0.3, 0.7, d))
				pts[i][j] = { V(x, y, 3 * d), c } -- рельеф чуть-чуть: у совсем плоской сетки размер ноль
			end
		end
		for i = 0, NX - 1 do
			for j = 0, NY - 1 do
				local a, b, c, e = pts[i][j], pts[i + 1][j], pts[i + 1][j + 1], pts[i][j + 1]
				table.insert(tris, { a[1], b[1], c[1], { a[2], b[2], c[2] } })
				table.insert(tris, { a[1], c[1], e[1], { a[2], c[2], e[2] } })
			end
			breathe()
		end
		-- live: небо можно гнуть прямо в катсцене (H:bend), по нему идут волны ветра
		return { tris = tris, live = true, boxes = { { CF(0, 60, 0), V(W, H, 1) } } }
	end
end

-- ТУШЬ для ударных кадров: мазок кистью вдоль Y длиной 1, начало толстое, конец расходится на волоски
for v = 1, 4 do
	recipes["brush" .. v] = function()
		local r = Random.new(500 + v)
		local tris, m = {}, 6
		for j = 1, m do
			local x0 = ((j - 0.5) / m - 0.5) * 0.17
			local from, len = r:NextNumber(0, 0.07), r:NextNumber(0.55, 1)
			local drift, w = r:NextNumber(-0.02, 0.02), 0.17 / m
			ribbon(tris, function(u)
				local y = from + (len - from) * u
				return x0 * (1 - 0.75 * y) + drift * u * u, y
			end, function(u)
				return w * (0.72 - 0.1 * u) * (u < 0.08 and (u / 0.08) ^ 0.5 or 1) * (1 - max(0, (u - 0.35) / 0.65) ^ 1.6)
			end, 0.3, 9)
		end
		-- капли туши, сорвались с конца
		for i = 1, 3 do
			local x, y, z = r:NextNumber(-0.05, 0.05), r:NextNumber(0.8, 1.08), r:NextNumber(0.006, 0.014)
			ribbon(tris, function(u)
				return x, y + z * 5 * u
			end, function(u)
				return z * sin(PI * min(1, 0.1 + u * 0.9)) ^ 0.7
			end, 0.5, 5)
		end
		return { tris = tris, boxes = { { CF(0, 0.3, 0), V(0.13, 0.6, 0.05) }, { CF(0, 0.75, 0) * ANG(0, PI / 4, 0), V(0.07, 0.4, 0.05) } } }
	end
end
-- МОЛНИЯ СИЛЫ: ломаная с ветками вдоль Y длиной 1, в плоскости XY. bolt: чёрная сердцевина, rim: то же шире и площе, светится по краю. Толщина со знаком минус: стенки смотрят наружу
Shapes.BOLTS = 5
for v = 1, Shapes.BOLTS do
	for name, o in { bolt = { 1, -0.7 }, rim = { 1.75, -0.1 } } do
		recipes[name .. v] = function()
			local r = Random.new(900 + v)
			local tris, boxes = {}, {}
			-- ветка: идёт от точки в сторону a, ломается через неравные куски, внутри себя ветвится ещё раз
			local function branch(x, y, a, len, fat, depth)
				local n = depth == 0 and 10 or depth == 1 and 5 or 3
				local pts, way = { { x, y } }, r:NextInteger(0, 1) * 2 - 1
				for i = 1, n do
					local q = a + way * r:NextNumber(0.2, 1.05)
					way = r:NextNumber() < 0.8 and -way or way
					local d = len / n * r:NextNumber(0.45, 1.6)
					x, y = x + sin(q) * d, y + cos(q) * d
					pts[i + 1] = { x, y }
				end
				if depth == 0 then
					-- главная ветка кончается ровно в точке (0, 1)
					local ex, ey = x, y
					for i = 0, n do
						local k = i / n
						pts[i + 1][1] -= ex * k
						pts[i + 1][2] += (1 - ey) * k
					end
				end
				ribbon(tris, function(u)
					local k = min(n - 1e-6, max(0, u * n))
					local i = math.floor(k)
					local p1, p2 = pts[i + 1], pts[i + 2]
					return p1[1] + (p2[1] - p1[1]) * (k - i), p1[2] + (p2[2] - p1[2]) * (k - i)
				end, function(u)
					-- оба конца острые: у корня молния не обрублена
					return (fat * (1 - u) ^ 0.8 * min(1, 0.12 + u * (depth == 0 and 5 or 40)) + 0.0014) * o[1]
				end, o[2], n * 2)
				if depth == 0 then
					for i = 1, n do
						local p1, p2 = V(pts[i][1], pts[i][2], 0), V(pts[i + 1][1], pts[i + 1][2], 0)
						table.insert(boxes, { CFrame.fromMatrix((p1 + p2) / 2, (p2 - p1).Unit:Cross(V(0, 0, 1)), (p2 - p1).Unit), V(fat * 2 * (1.05 - i / n) * o[1], (p2 - p1).Magnitude * 1.1, name == "rim" and 0.006 or 0.012) })
					end
				end
				if depth < 2 then
					for i = 2, n, depth == 0 and 1 or 2 do
						if r:NextNumber() < 0.62 then
							local side = i % 2 == 0 and 1 or -1
							branch(pts[i][1], pts[i][2], a + side * r:NextNumber(0.5, 1.05), len * r:NextNumber(0.16, 0.36) * (1.15 - 0.6 * i / n), fat * 0.5 * (1 - 0.6 * i / n), depth + 1)
						end
					end
				end
			end
			branch(0, 0, 0, 1, 0.015, 0)
			return { tris = tris, boxes = boxes }
		end
	end
end
-- УДАРНАЯ ВОЛНА: рваное кольцо, внутри пусто, наружу летят клочья. Радиус 1, лицом к камере
for v = 1, 2 do
	recipes["gale" .. v] = function()
		local r = Random.new(640 + v)
		local tris, m = {}, 38
		local hue = ramp3(Color3.new(0.12, 0.02, 0.2), Color3.new(0.85, 0.24, 0.72), Color3.new(1, 0.9, 1))
		for i = 1, m do
			local a0, long = (i + r:NextNumber(-0.3, 0.3)) / m * TAU, r:NextNumber(0.45, 1.25)
			local d0, fat, lean = r:NextNumber(0.86, 1.02), r:NextNumber(0.006, 0.026), r:NextNumber(0.02, 0.2)
			painted(tris, function(u)
				local a, d = a0 + long * u, d0 + lean * u * u
				return cos(a) * d, sin(a) * d
			end, function(u)
				return fat * min(1, 0.1 + u * 5) * (1 - u) ^ 0.6
			end, 0.35, 14, function(u, rim)
				return hue(1.05 - 0.75 * u - 0.35 * rim)
			end)
		end
		return { tris = tris, boxes = { { CF(), V(0.1, 0.1, 0.1) } } }
	end
end
-- корона туши: рваное кольцо с длинными брызгами наружу, дыра внутри под планету (радиус 1)
function recipes.crown()
	local r = Random.new(61)
	local tris, inner, outer, n = {}, {}, {}, 84
	for i = 1, n do
		local a = i / n * TAU
		local long = i % 2 == 0 and r:NextNumber(1.18, 1.5) + (i % 6 == 0 and r:NextNumber(0.3, 0.9) or 0) or r:NextNumber(1.06, 1.14)
		inner[i], outer[i] = V(cos(a), sin(a), 0) * (0.97 + 0.025 * sin(a * 7)), V(cos(a), sin(a), i % 2 * 0.04) * long
	end
	wall(tris, inner, outer)
	wall(tris, outer, inner)
	return { tris = tris, boxes = { { CF(), V(0.1, 0.1, 0.1) } } }
end

-- осколок неба: плоский острый кусок
for v = 1, 3 do
	recipes["shard" .. v] = function()
		local r = Random.new(400 + v)
		local rim, n = {}, 4 + v % 2
		for i = n, 1, -1 do
			local a = i / n * TAU + r:NextNumber(-0.3, 0.3)
			local d = i == 1 and 0.75 or r:NextNumber(0.25, 0.5)
			table.insert(rim, V(cos(a) * d, sin(a) * d, 0))
		end
		local tris, z = {}, V(0, 0, 0.05)
		for i = 1, n do
			local a, b = rim[i], rim[i % n + 1]
			fan(tris, { a, b, -z })
			fan(tris, { b, a, z })
		end
		return { tris = tris, boxes = { { CF(), V(0.6, 0.7, 0.08) } } }
	end
end

planet()
ground()

---------------------------------------------------------------------------
-- СБОРКА: треугольники -> EditableMesh -> MeshPart
local MIX = 14 -- сколько ступеней тени
local function bake(tris, live)
	return Gate.run("Selka", function(em)
	local lo, hi = tris[1][1], tris[1][1]
	for _, t in tris do
		for k = 1, 3 do
			lo, hi = lo:Min(t[k]), hi:Max(t[k])
		end
	end
	local mid = (lo + hi) / 2 -- MeshPart держит сетку за середину
	local ids, tones, hues, soft = {}, {}, {}, {}
	local function vertex(p)
		local key = string.format("%.4f %.4f %.4f", p.X, p.Y, p.Z)
		if not ids[key] then
			ids[key] = em:AddVertex(p - mid)
			-- край не двигаем никогда: иначе у детали поплывёт размер
			if live and p.X > lo.X + 1 and p.X < hi.X - 1 and p.Y > lo.Y + 1 and p.Y < hi.Y - 1 then
				table.insert(soft, { id = ids[key], x = p.X, y = p.Y, at = p - mid, off = false })
			end
		end
		return ids[key]
	end
	for i, t in tris do
		local a, b, c = vertex(t[1]), vertex(t[2]), vertex(t[3])
		if a ~= b and b ~= c and a ~= c then
			local f = em:AddTriangle(a, b, c)
			local n = em:AddNormal((t[2] - t[1]):Cross(t[3] - t[1]).Unit)
			em:SetFaceNormals(f, { n, n, n })
			if type(t[4]) == "table" then
				-- свой цвет в каждой вершине
				local set = {}
				for k = 1, 3 do
					local q = t[4][k]
					local key = q:ToHex()
					hues[key] = hues[key] or em:AddColor(q, 1)
					set[k] = hues[key]
				end
				em:SetFaceColors(f, set)
			elseif t[4] then
				local q = math.floor(math.clamp(t[4], 0, 1) * MIX + 0.5)
				if not tones[q] then
					tones[q] = em:AddColor(Color3.new(q / MIX, q / MIX, q / MIX), 1)
				end
				em:SetFaceColors(f, { tones[q], tones[q], tones[q] })
			end
		end
		if i % 150 == 0 then
			breathe()
		end
	end
	-- живая форма: копия постоянного размера. Не вышла: форма останется, только не будет дрожать
	local content, move
	if live and #soft > 0 then
		local all, at, slot = {}, {}, {}
		for _, id in ids do
			table.insert(all, id)
		end
		table.sort(all)
		for i, id in all do
			at[i], slot[id] = em:GetPosition(id), i
		end
		local copy, mine = Gate.settle("Selka", em, all, at)
		if copy then
			for _, q in soft do
				q.id = mine[slot[q.id]]
			end
			content, move = Content.fromObject(copy), copy
		end
	end
	-- готовую сетку превращаем в обычную: так она почти не занимает память. Не вышло: держим как есть
	local keep = false
	if not content then
		local ok, result, baked = pcall(function()
			return AssetService:CreateDataModelContentAsync(Content.fromObject(em))
		end)
		keep = not (ok and result == Enum.CreateContentResult.Success)
		content = keep and Content.fromObject(em) or baked
	end
	local p = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	return keep, { part = p, size = hi - lo, mid = mid, keep = move, soft = move and soft or nil }
	end)
end

local asked
-- считает все формы. Зовётся один раз, когда игрок взял Selka
function Shapes.load()
	if asked then
		return
	end
	asked, loading, t0 = true, true, os.clock()
	for name, make in recipes do
		local ok, out = pcall(function()
			local o = make()
			-- на телефоне небо не гнём: 9 тысяч точек каждый кадр ему тяжело
			return bake(o.tris, o.live and not (UserInputService.TouchEnabled and not UserInputService.MouseEnabled))
		end)
		if not ok then
			warn("SelkaShapes: the cutscene is built from simple parts. To see it in full turn on Experience Settings > Security > Allow Mesh / Image APIs. " .. tostring(out))
			loading = false
			return
		end
		built[name] = out
		breathe()
	end
	Shapes.ready, loading = true, false
end

---------------------------------------------------------------------------
-- РУЧКА К ОДНОЙ ФОРМЕ
local H = {}
H.__index = H
local plain = {} -- [имя] = список брусков, если сетки нет

local function flat(p)
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	return p
end
function Shapes.new(name, color, mat, parent)
	local b = built[name]
	local h = setmetatable({ name = name, b = b, parts = {}, tr = 0 }, H)
	if b then
		h.parts[1] = b.part:Clone()
	else
		plain[name] = plain[name] or recipes[name]().boxes
		h.boxes = plain[name]
		for i, o in h.boxes do
			local p = flat(Instance.new("Part"))
			p.Shape = o[3] or BLOCK
			h.parts[i] = p
		end
	end
	for _, p in h.parts do
		p.CFrame = HIDE
		p.Parent = parent
	end
	h:paint(color, mat or Enum.Material.Slate)
	return h
end
-- s: число или Vector3, во сколько раз больше самой формы
function H:set(cf, s)
	s = typeof(s) == "number" and V(s, s, s) or s or Vector3.one
	self.shown = true
	if self.b then
		local z, p = self.b.size, self.parts[1]
		p.Size = V(max(0.05, z.X * s.X), max(0.05, z.Y * s.Y), max(0.05, z.Z * s.Z))
		p.CFrame = cf * CF(self.b.mid * s)
		return
	end
	for i, o in self.boxes do
		local at, z = o[1], o[2]
		-- брусок может стоять наискось: растягиваем каждую его ось на столько, на сколько она растянулась в форме
		local function k(axis)
			return (axis * s).Magnitude
		end
		self.parts[i].Size = V(max(0.05, z.X * k(at.RightVector)), max(0.05, z.Y * k(at.UpVector)), max(0.05, z.Z * k(at.LookVector)))
		self.parts[i].CFrame = cf * CF(at.Position * s) * at.Rotation
	end
end
function H:hide()
	if self.shown ~= false then
		self.shown = false
		for _, p in self.parts do
			p.CFrame = HIDE
		end
	end
end
function H:paint(color, mat)
	if color ~= self.color then
		self.color = color
		for _, p in self.parts do
			p.Color = color
		end
	end
	if mat and mat ~= self.mat then
		self.mat = mat
		for _, p in self.parts do
			p.Material = mat
			-- запасной брусок из неона виден как яркий квадрат: делаем его каплей
			if self.boxes and p.Shape == BLOCK then
				local m = p:FindFirstChildOfClass("SpecialMesh")
				local want = mat == Enum.Material.Neon and Enum.MeshType.Sphere or Enum.MeshType.Brick
				if not m and want == Enum.MeshType.Sphere then
					m = Instance.new("SpecialMesh")
					m.MeshType, m.Parent = want, p
				elseif m then
					m.MeshType = want
				end
			end
		end
	end
end
function H:alpha(tr)
	if tr ~= self.tr then
		self.tr = tr
		for _, p in self.parts do
			p.Transparency = tr
		end
	end
end
-- ИСКАЖЕНИЕ: гнёт плоскую форму в её осях XY. list: круги { x, y, r радиус, w ширина кромки, k на сколько стадов сдвигает наружу }.
-- На кромке картинка уезжает наружу, сразу за ней чуть сжимается: так дрожит горячий воздух
function H:bend(list)
	local b = self.b
	if not (b and b.soft) or #list == 0 and not b.bent then
		return
	end
	b.bent = #list > 0
	local em = b.keep
	for _, p in b.soft do
		local dx, dy = 0, 0
		for _, o in list do
			local x, y = p.x - o.x, p.y - o.y
			local far = o.r + 2.4 * o.w
			if x < far and x > -far and y < far and y > -far then
				local d = math.sqrt(x * x + y * y)
				local q = (d - o.r) / o.w
				if q > -2.4 and q < 2.4 and d > 1 then
					local k = o.k * (math.exp(-1.6 * q * q) - 0.45 * math.exp(-1.6 * (q + 1.5) ^ 2)) / d
					dx += x * k
					dy += y * k
				end
			end
		end
		if dx * dx + dy * dy > 0.04 then
			em:SetPosition(p.id, p.at + V(dx, dy, 0))
			p.off = true
		elseif p.off then
			em:SetPosition(p.id, p.at)
			p.off = false
		end
	end
end
function H:drop()
	for _, p in self.parts do
		p:Destroy()
	end
	table.clear(self.parts)
end

-- для теста: сколько форм и треугольников
function Shapes.count()
	local n, tris, most = 0, 0, 0
	for _, make in recipes do
		local k = #make().tris
		n, tris, most = n + 1, tris + k, max(most, k)
	end
	return n, tris, most
end

return Shapes
