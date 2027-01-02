--!native
-- СЕТКИ. Кусок данных -> MeshPart через EditableMesh. Сетка сразу запекается и живой памяти не занимает.
local AssetService = game:GetService("AssetService")
local Blob = require(script.Parent.Blob)
local Kit = {}
local A = Enum.MeshAttribute

function Kit.options()
	return { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
end
function Kit.calm(part, material)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = material or Enum.Material.Slate
	return part
end
function Kit.build(name, material, breathe)
	local raw, at = Blob.data, (Blob.at(name))
	local nv, nf = buffer.readu32(raw, at), buffer.readu32(raw, at + 4) - 2147483648
	local f32, i16, i8, u8 = buffer.readf32, buffer.readi16, buffer.readi8, buffer.readu8
	local mid = Vector3.new(f32(raw, at + 16), f32(raw, at + 20), f32(raw, at + 24))
	local hx, hy, hz = f32(raw, at + 28) / 32767, f32(raw, at + 32) / 32767, f32(raw, at + 36) / 32767
	at += 40
	local em = AssetService:CreateEditableMesh()
	assert(em, "not enough memory for EditableMesh")
	local pos, nor, hue, alpha = table.create(nv), table.create(nf), table.create(nf), table.create(nf, 1)
	local an, ac = at + nv * 6, at + nv * 9
	for i = 0, nv - 1 do
		local a = at + i * 6
		pos[i + 1] = Vector3.new(i16(raw, a) * hx, i16(raw, a + 2) * hy, i16(raw, a + 4) * hz)
	end
	for i = 0, nf - 1 do -- у грани одна нормаль и до трёх цветов (небо)
		local n = an + i * 9
		local up = Vector3.new(i8(raw, n), i8(raw, n + 1), i8(raw, n + 2))
		nor[i + 1] = up.Magnitude > 1 and up.Unit or Vector3.yAxis
	end
	-- цвета вершин на Neon в Studio могут не показаться. Поэтому основной цвет несёт сама деталь, а вершины только оттеняют его
	local top = { 255, 255, 255 }
	if material == Enum.Material.Neon then
		top = { 1, 1, 1 }
		for i = 0, nv * 3 - 1 do
			top[i % 3 + 1] = math.max(top[i % 3 + 1], u8(raw, ac + i))
		end
	end
	for i = 0, nv - 1 do
		local c = ac + i * 3
		hue[i + 1], alpha[i + 1] = Color3.new(u8(raw, c) / top[1], u8(raw, c + 1) / top[2], u8(raw, c + 2) / top[3]), 1
	end
	breathe()
	local vid, nid, cid = em:BatchAdd(A.Vertex, pos), em:BatchAdd(A.Normal, nor), em:BatchAdd(A.Color, hue, alpha)
	local faces, fn, fc = table.create(nf), table.create(nf), table.create(nf)
	for i = 1, nf do
		local a = i * 3 - 2
		faces[i], fn[i], fc[i] = { vid[a], vid[a + 1], vid[a + 2] }, { nid[i], nid[i], nid[i] }, { cid[a], cid[a + 1], cid[a + 2] }
	end
	breathe()
	local fid = em:BatchAdd(A.Face, faces)
	em:BatchSetFaceAttributes(fid, fn)
	em:BatchSetFaceAttributes(fid, fc)
	breathe()
	local content, live = Content.fromObject(em), true
	local ok, result, baked = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	if ok and result == Enum.CreateContentResult.Success then
		content, live = baked, false
	end
	local part = Kit.calm(AssetService:CreateMeshPartAsync(content, Kit.options()), material)
	part.Name, part.Color, part.CFrame = name, Color3.fromRGB(top[1], top[2], top[3]), CFrame.new(mid)
	if not live then
		em:Destroy()
	end
	breathe()
	return { part = part, mid = mid, size = part.Size, em = live and em or nil }
end
return Kit
