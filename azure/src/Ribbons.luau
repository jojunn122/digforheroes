--!native
-- ЛЕНТЫ. Вся энергия (полумесяц, сфера, молнии, лучи, искры) это полоски в живых сетках. Сетки созданы заранее страницами:
-- в миг удара новых объектов не появляется, двигаются только точки. Пустая страница не стоит ничего.
local AssetService = game:GetService("AssetService")
local Kit = require(script.Parent.Kit)
local Core = require(script.Parent.AzurePaint)
local Ribbons = { share = 1 }
local A = Enum.MeshAttribute
local function per(points) -- лент на странице: искры короткие, их влезает больше
	return points == 2 and 360 or 120
end
local BOX = 420 -- угол сетки: Roblox не должен считать её ушедшей из кадра
local AWAY = Vector3.new(0, -BOX, 0)
local bags, eye, home = {}, vector.create(0, 0, 0), vector.create(0, 0, 0) -- home: точка отсчёта рядом с камерой, точки сетки считаем от неё

local function page(name, points, paint)
	local em = AssetService:CreateEditableMesh()
	assert(em, "not enough memory for EditableMesh")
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
	local part = Kit.calm(AssetService:CreateMeshPartAsync(Content.fromObject(em), Kit.options()), (name == "void" or name == "dark") and Enum.Material.SmoothPlastic or Enum.Material.Neon)
	part.Name, part.Color, part.Transparency = name, Color3.fromHex(paint[1]), paint[4] or 0
	for i = #pos, n + 1, -1 do
		pos[i], vid[i] = nil, nil
	end
	part.LocalTransparencyModifier = 1
	return { em = em, part = part, vid = vid, pos = pos, used = 0, last = 0, shown = false }
end
function Ribbons.load(parent, breathe)
	for name, paint in Core.Ink do
		local points = paint[5] or Core.N
		local PER = per(points)
		local bag = { pages = {}, points = points, per = PER, cap = paint[2], push = paint[3], total = 0 }
		for i = 1, math.ceil(paint[2] / PER) do
			bag.pages[i] = page(name, points, paint)
			bag.pages[i].part.Parent = parent
			breathe()
		end
		bags[name] = bag
	end
end
local function room(bag)
	if bag.total >= bag.cap * Ribbons.share then
		return nil
	end
	bag.total += 1
	local p = bag.pages[(bag.total - 1) // bag.per + 1]
	p.used += 1
	return p, (p.used - 1) * bag.points * 2
end
function Ribbons.draw(name, pts, wid) -- лентой к камере
	local bag = bags[name]
	local p, o = room(bag)
	if not p then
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
	if p then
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
		for _, p in bag.pages do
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
				p.part.LocalTransparencyModifier = shown and 0 or 1
			end
		end
	end
end
return Ribbons
