--!native
-- ЛЕНТЫ. Вся энергия (полумесяц, сфера, молнии, лучи, искры) это полоски в живых сетках. Сетки созданы заранее страницами:
-- в миг удара новых объектов не появляется, двигаются только точки. Пустая страница не стоит ничего.
-- Страницы общие: краска берёт свободную, когда рисует, и отдаёт, когда кончила. Поэтому у Azure Slash и Celestial Annihilation один запас.
local AssetService = game:GetService("AssetService")
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshGate)
local Core = require(script.Parent.Paint)
local Ribbons = { share = 1 } -- share: какая доля лент разрешена (телефон рисует меньше)
local A = Enum.MeshAttribute
local function per(points) -- лент на странице: искры короткие, их влезает больше
	return points == 2 and 360 or 120
end
local BOX = 420 -- угол сетки: Roblox не должен считать её ушедшей из кадра
local AWAY = Vector3.new(0, -BOX, 0)
local HIDE = Vector3.new(0, 1e4, 0)
local bags, eye, home = {}, vector.create(0, 0, 0), vector.create(0, 0, 0) -- home: точка отсчёта рядом с камерой, точки сетки считаем от неё

local PAGES, DOTS = 24, 3 -- сколько страниц в запасе: лент и искр
local spare = {} -- [точек в ленте] = свободные страницы
local function page(points)
	assert(Gate.fixed ~= false, "meshes of a fixed size are not available")
	return Gate.run("Azure", function(em)
	local PER = per(points)
	local n = PER * points * 2
	local pos = table.create(n, AWAY)
	for _, d in { -1, 1 } do
		local c = Vector3.new(BOX, BOX, BOX) * d
		table.insert(pos, c)
		table.insert(pos, c + Vector3.new(-0.01 * d, 0, 0))
		table.insert(pos, c + Vector3.new(0, -0.01 * d, 0))
	end
	local vid, nid = em:BatchAdd(A.Vertex, pos), em:BatchAdd(A.Normal, { Vector3.yAxis })
	local faces, up = {}, {}
	local function tri(a, c, d)
		table.insert(faces, { vid[a], vid[c], vid[d] })
		table.insert(up, { nid[1], nid[1], nid[1] })
	end
	for s = 0, PER - 1 do
		for k = 0, points - 2 do
			local o = (s * points + k) * 2
			tri(o + 1, o + 2, o + 4)
			tri(o + 1, o + 4, o + 3)
		end
	end
	tri(n + 1, n + 2, n + 3)
	tri(n + 4, n + 5, n + 6)
	em:BatchSetFaceAttributes(em:BatchAdd(A.Face, faces), up)
	for i = #pos, n + 1, -1 do
		pos[i], vid[i] = nil, nil
	end
	local copy, mine = Gate.settle("Azure", em, vid, pos)
	assert(copy, "no room for a live mesh")
	em, vid = copy, mine
	local part = AssetService:CreateMeshPartAsync(Content.fromObject(em), { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Name, part.Material, part.Transparency = "Azure_page", Enum.Material.Neon, 1
	part.CFrame = CFrame.new(HIDE)
	return false, { em = em, part = part, vid = vid, pos = pos, used = 0, last = 0, shown = false, clear = 0, idle = 0 }
	end)
end
-- отпустить все живые сетки
function Ribbons.drop()
	table.clear(bags)
	table.clear(spare)
	Gate.free("Azure")
end
-- parent: куда класть, k: доля лент (телефону меньше страниц), breathe: передышка между страницами, чтобы игра не замерла
function Ribbons.load(parent, k, breathe)
	for name, paint in Core.Ink do
		local points = paint[5] or Core.N
		bags[name] = { name = name, paint = paint, pages = {}, points = points, per = per(points), push = paint[3], total = 0, cap = math.max(per(points), math.ceil(paint[2] * k)) }
	end
	for points, count in { [Core.N] = math.ceil(PAGES * k), [2] = math.ceil(DOTS * k) } do
		spare[points] = {}
		for i = 1, count do
			local p = page(points)
			p.part.Parent = parent
			table.insert(spare[points], p)
			breathe()
		end
	end
end
-- свободная страница становится этой краской
local function take(bag)
	local p = table.remove(spare[bag.points])
	if p then
		local paint = bag.paint
		p.clear, p.idle = paint[4] or 0, 0
		p.part.Color = Color3.fromHex(paint[1])
		p.part.Material = paint[6] and Enum.Material.SmoothPlastic or Enum.Material.Neon
		p.part.Name = "Azure_" .. bag.name
		table.insert(bag.pages, p)
	end
	return p
end

---------------------------------------------------------------------------
-- БЕЗ СЕТОК (Mesh API выключен): та же кисть, но каждая лента это две-три тонкие детали. Лент меньше, рисунок тот же
local STEPS = 3
local few = { sun = 70, gold = 70, amber = 40, mote = 40, ray = 8, halo = 0, rim = 30, pane = 0, storm = 10, core = 60, cyan = 50, blue = 60, deep = 30, dark = 12, void = 24, air = 14, beam = 8, spark = 40, ember = 8, glow = 0 }
function Ribbons.plain(parent, k)
	for name, paint in Core.Ink do
		local points = paint[5] or Core.N
		bags[name] = { points = points, push = paint[3], total = 0, cap = math.floor(few[name] * k), bars = {}, used = 0, last = 0, paint = paint, name = name, parent = parent, steps = points == 2 and 1 or k < 1 and 2 or STEPS }
	end
end
local function bar(bag, a, c, w)
	local d = c - a
	local long = vector.magnitude(d)
	if long < 0.01 or w < 0.004 then
		return
	end
	bag.used += 1
	local p = bag.bars[bag.used]
	if not p then
		p = Instance.new("Part")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Material = bag.paint[6] and Enum.Material.SmoothPlastic or Enum.Material.Neon
		p.Name, p.Color, p.Transparency = "Azure_" .. bag.name, Color3.fromHex(bag.paint[1]), bag.paint[4] or 0
		p.Parent = bag.parent
		bag.bars[bag.used] = p
	end
	local from, to = Vector3.new(a.x, a.y, a.z), Vector3.new(c.x, c.y, c.z)
	p.Size = Vector3.new(w * 1.5, w * 1.5, long * 1.04)
	p.CFrame = CFrame.lookAt((from + to) / 2, to, math.abs(d.y) > long * 0.95 and Vector3.xAxis or Vector3.yAxis)
end
local function room(bag)
	if not bag or bag.total >= bag.cap * Ribbons.share then
		return nil
	end
	if bag.bars then
		bag.total += 1
		return bag
	end
	local p = bag.pages[bag.total // bag.per + 1] or take(bag)
	if not p then
		return nil
	end
	bag.total += 1
	p.used += 1
	return p, (p.used - 1) * bag.points * 2
end
function Ribbons.draw(name, pts, wid) -- лентой к камере
	local bag = bags[name]
	local p, o = room(bag)
	if not p then
		return
	end
	if p == bag then
		local n, m = bag.points, bag.steps
		for i = 1, m do
			local a, c = 1 + (n - 1) * (i - 1) // m, 1 + (n - 1) * i // m
			bar(bag, pts[a], pts[c], (wid[a] + wid[c]) * 0.75 + (n > 2 and wid[(a + c) // 2] * 0.5 or 0))
		end
		return
	end
	local n, pos, push = bag.points, p.pos, bag.push
	local side = vector.create(0, 1, 0)
	for k = 1, n do
		local q = pts[k]
		local look = eye - q
		local d = vector.cross(pts[math.min(k + 1, n)] - pts[math.max(k - 1, 1)], look)
		local m = vector.magnitude(d)
		if m > 1e-6 then
			side = d / m
		end
		q += vector.normalize(look) * push - home
		local w = side * (wid[k] * math.clamp((vector.magnitude(look) - 3) / 24, 0.06, 1)) -- у самой камеры лента тоньше: взрыв под ногами не закрывает экран
		pos[o + k * 2 - 1], pos[o + k * 2] = q - w, q + w
	end
end
function Ribbons.lay(name, a, c) -- готовая полоса по двум краям
	local bag = bags[name]
	local p, o = room(bag)
	if p == bag and p then
		local m, e = bag.points // 2, bag.points
		bar(bag, (a[1] + c[1]) / 2, (a[e] + c[e]) / 2, vector.magnitude(a[m] - c[m]) * 0.5)
	elseif p then
		for k = 1, bag.points do
			p.pos[o + k * 2 - 1], p.pos[o + k * 2] = a[k] - home, c[k] - home
		end
	end
end
function Ribbons.aim(at)
	eye = vector.create(at.X, at.Y, at.Z)
	home = vector.create(math.round(at.X / 32) * 32, math.round(at.Y / 32) * 32, math.round(at.Z / 32) * 32)
	return eye
end
function Ribbons.flush()
	local origin = CFrame.new(home.x, home.y, home.z)
	for _, bag in bags do
		bag.total = 0
		if bag.bars then
			for i = bag.used + 1, bag.last do
				bag.bars[i].CFrame = CFrame.new(HIDE)
			end
			bag.last, bag.used = bag.used, 0
		end
		for i = bag.pages and #bag.pages or 0, 1, -1 do
			local p = bag.pages[i]
			if p.used > 0 or p.last > 0 then
				for i = p.used * bag.points * 2 + 1, p.last * bag.points * 2 do
					p.pos[i] = AWAY
				end
				p.em:BatchSetValues(p.vid, p.pos)
				p.last, p.used = p.used, 0
			end
			local shown = p.last > 0
			if shown then
				p.part.CFrame = origin
			end
			if shown ~= p.shown then
				p.shown = shown
				p.part.Transparency = shown and p.clear or 1
				if not shown then
					p.part.CFrame = CFrame.new(HIDE)
				end
			end
			p.idle = shown and 0 or p.idle + 1
			if p.idle > 6 then -- краска кончила рисовать: страница свободна
				table.remove(bag.pages, i)
				table.insert(spare[bag.points], p)
			end
		end
	end
end
return Ribbons
