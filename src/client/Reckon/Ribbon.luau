--!native
-- ЛЕНТЫ. Весь огонь, молнии, искры, кольца и чёрные шипы это ленты в нескольких живых сетках: кадр за кадром рисуем их заново.
-- Лента всегда лицом к камере, исчезает сужением до нуля, поэтому ничего не мигает и не «пропадает». Картинок не нужно.
local AssetService = game:GetService("AssetService")
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshGate)
local Kit = require(script.Parent.Kit)
local Ribbon = {}
Ribbon.__index = Ribbon
local A = Enum.MeshAttribute
local R = 400 -- сетка сразу большая: Roblox не считает её невидимой, когда лента улетает далеко
local AWAY = Vector3.new(0, -60, 0)

-- strips лент по points точек; color(k) цвет вдоль ленты, k от 0 (корень) до 1 (кончик)
local function page(parent, name, strips, points, color, material, transparency)
	assert(Gate.fixed ~= false, "meshes of a fixed size are not available")
	return Gate.run("Reckon", function(em)
	local n = strips * points * 2
	local pos, hue, alpha = table.create(n, AWAY), {}, {}
	for s = 1, strips do
		for k = 0, points - 1 do
			local c = color(k / (points - 1), s)
			table.insert(hue, c)
			table.insert(hue, c)
			table.insert(alpha, 1)
			table.insert(alpha, 1)
		end
	end
	-- уголки держат размер сетки
	for _, d in { -1, 1 } do
		local c = Vector3.one * R * d
		for _, o in { Vector3.zero, Vector3.new(-0.01 * d, 0, 0), Vector3.new(0, -0.01 * d, 0) } do
			table.insert(pos, c + o)
			table.insert(hue, Color3.new())
			table.insert(alpha, 1)
		end
	end
	local vid, nid, cid = em:BatchAdd(A.Vertex, pos), em:BatchAdd(A.Normal, { Vector3.yAxis }), em:BatchAdd(A.Color, hue, alpha)
	local faces, up, tint = {}, {}, {}
	local function tri(a, c, d)
		table.insert(faces, { vid[a], vid[c], vid[d] })
		table.insert(up, { nid[1], nid[1], nid[1] })
		table.insert(tint, { cid[a], cid[c], cid[d] })
	end
	for s = 0, strips - 1 do
		for k = 0, points - 2 do
			local o = (s * points + k) * 2
			tri(o + 1, o + 2, o + 4)
			tri(o + 1, o + 4, o + 3)
		end
	end
	tri(n + 1, n + 2, n + 3)
	tri(n + 4, n + 5, n + 6)
	assert(#faces <= 20000, "too many triangles")
	local fid = em:BatchAdd(A.Face, faces)
	em:BatchSetFaceAttributes(fid, up)
	em:BatchSetFaceAttributes(fid, tint)
	for i = #pos, n + 1, -1 do
		pos[i], vid[i] = nil, nil
	end
	local copy, mine = Gate.settle("Reckon", em, vid, pos)
	assert(copy, "no room for a live mesh")
	em, vid = copy, mine
	local part = Kit.calm(AssetService:CreateMeshPartAsync(Content.fromObject(em), Kit.options()), material)
	part.Name, part.CFrame, part.Transparency, part.Color = name, CFrame.new(Kit.floor), transparency or 0, Color3.new(1, 1, 1)
	part.Size *= Kit.K
	part.Parent = parent
	return false, setmetatable({ em = em, part = part, strips = strips, points = points, vid = vid, pos = pos, used = 0, last = 0 }, Ribbon)
	end)
end
-- лент много, а в кадре обычно часть: они лежат страницами, и пустая страница ничего не стоит
function Ribbon.new(parent, name, strips, points, color, material, transparency)
	local pages = {}
	for i = 1, math.ceil(strips / 60) do
		pages[i] = page(parent, name .. i, 60, points, color, material, transparency)
	end
	return setmetatable({ pages = pages, strips = strips, points = points, total = 0, share = 1 }, Ribbon)
end
function Ribbon:room()
	if self.total >= self.strips * self.share then
		return nil
	end
	self.total += 1
	return self.pages[(self.total - 1) // 60 + 1]
end

-- лента по точкам pts шириной wid (половина). eye: где камера
function Ribbon:draw(pts, wid, eye)
	local home = self:room()
	if not home then
		return
	end
	local o, n, pos = home.used * self.points * 2, self.points, home.pos
	home.used += 1
	local side
	for k = 1, n do
		local q = pts[k]
		local d = (pts[math.min(k + 1, n)] - pts[math.max(k - 1, 1)]):Cross(eye - q)
		local m = d.Magnitude
		if m > 1e-6 then
			d /= m
			side = d
		else
			d = side or Vector3.yAxis
		end
		local w = d * wid[k]
		if self.push then -- мягкое зарево всегда позади огня, иначе оно его гасит
			q -= (eye - q).Unit * self.push
		end
		pos[o + k * 2 - 1], pos[o + k * 2] = q - w, q + w
	end
end
-- лента по двум краям: след клинка, кольцо на земле. Видна с обеих сторон только если хватает лент
function Ribbon:sheet(a, c, both)
	for pass = 1, both and 2 or 1 do
		local home = self:room()
		if not home then
			return
		end
		local o, pos = home.used * self.points * 2, home.pos
		home.used += 1
		for k = 1, self.points do
			local x, y = a[k], c[k]
			if pass == 2 then
				x, y = y, x
			end
			pos[o + k * 2 - 1], pos[o + k * 2] = x, y
		end
	end
end
function Ribbon:flush()
	local per = self.points * 2
	self.total = 0
	for _, e in self.pages do
		if e.used > 0 or e.last > 0 then
			for i = e.used * per + 1, e.last * per do
				e.pos[i] = AWAY
			end
			e.em:BatchSetValues(e.vid, e.pos)
			e.last, e.used = e.used, 0
		end
		local shown = e.last > 0
		if shown ~= e.shown then
			e.shown = shown
			e.part.LocalTransparencyModifier = shown and 0 or 1
		end
	end
end
return Ribbon
