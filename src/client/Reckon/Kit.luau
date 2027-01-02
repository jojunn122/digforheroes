--!native
-- СЕТКИ. Кусок данных -> MeshPart через EditableMesh. Неподвижные сетки запекаются и почти не занимают память.
-- Сцена строится в своих размерах (рост человека 5.7), Kit.put переводит их в мир: Kit.K это масштаб, Kit.floor пол сцены.
-- live: точки будут двигаться (лицо, запасной способ для тела). bones: сетка гнётся костями.
local AssetService = game:GetService("AssetService")
local Gate = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").MeshGate)
local Blob = require(script.Parent.Blob)
local Kit = {}
local A = Enum.MeshAttribute
Kit.K, Kit.floor = 0.95, Vector3.zero
-- поставить деталь: cf в размерах сцены, size тоже (nil: не менять)
function Kit.at(cf)
	return CFrame.new(Kit.floor + cf.Position * Kit.K) * cf.Rotation
end
function Kit.put(part, cf, size)
	if size then
		part.Size = size * Kit.K
	end
	part.CFrame = Kit.at(cf)
end

function Kit.options()
	return { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise }
end
function Kit.calm(part, material)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	part.Material = material or Enum.Material.SmoothPlastic
	return part
end

-- opt: bones (таблица имён и мест костей), live, material, color
function Kit.build(name, opt, breathe)
	local raw, at = Blob.data, (Blob.at(name))
	local nv, nf, nb, nm = buffer.readu32(raw, at), buffer.readu32(raw, at + 4), buffer.readu32(raw, at + 8), buffer.readu32(raw, at + 12)
	local seq = nf >= 2147483648
	if seq then
		nf -= 2147483648
	end
	local flat = nf >= 1073741824 -- гранёная сетка: нормаль считается по самому треугольнику
	if flat then
		nf -= 1073741824
	end
	local f32 = buffer.readf32
	local mid = Vector3.new(f32(raw, at + 16), f32(raw, at + 20), f32(raw, at + 24))
	local hx, hy, hz = f32(raw, at + 28) / 32767, f32(raw, at + 32) / 32767, f32(raw, at + 36) / 32767
	at += 40
	return Gate.run("Reckon", function(em)
	local pos, nor, hue, alpha = table.create(nv), table.create(nv), table.create(nv), table.create(nv, 1)
	local i16, i8, u8, u16 = buffer.readi16, buffer.readi8, buffer.readu8, buffer.readu16
	local an, ac = at + nv * 6, at + nv * (flat and 6 or 9)
	for i = 0, nv - 1 do
		local a, n, c = at + i * 6, an + i * 3, ac + i * 3
		pos[i + 1] = Vector3.new(i16(raw, a) * hx, i16(raw, a + 2) * hy, i16(raw, a + 4) * hz)
		if not flat then
			local up = Vector3.new(i8(raw, n), i8(raw, n + 1), i8(raw, n + 2))
			nor[i + 1] = up.Magnitude > 1 and up.Unit or Vector3.yAxis
		elseif i % 3 == 2 then
			local up = (pos[i] - pos[i - 1]):Cross(pos[i + 1] - pos[i - 1])
			up = up.Magnitude > 1e-9 and up.Unit or Vector3.yAxis
			nor[i - 1], nor[i], nor[i + 1] = up, up, up
		end
		hue[i + 1] = Color3.fromRGB(u8(raw, c), u8(raw, c + 1), u8(raw, c + 2))
	end
	breathe()
	local vid, nid = em:BatchAdd(A.Vertex, pos), em:BatchAdd(A.Normal, nor)
	local cid = em:BatchAdd(A.Color, hue, alpha)
	breathe()
	local faces, fn, fc = table.create(nf), table.create(nf), table.create(nf)
	local af = ac + nv * 3
	for i = 0, nf - 1 do
		local a, c, d
		if seq then
			a, c, d = i * 3 + 1, i * 3 + 2, i * 3 + 3
		else
			local k = af + i * 6
			a, c, d = u16(raw, k) + 1, u16(raw, k + 2) + 1, u16(raw, k + 4) + 1
		end
		faces[i + 1] = { vid[a], vid[c], vid[d] }
		fn[i + 1] = { nid[a], nid[c], nid[d] }
		fc[i + 1] = { cid[a], cid[c], cid[d] }
	end
	local fid = em:BatchAdd(A.Face, faces)
	breathe()
	em:BatchSetFaceAttributes(fid, fn)
	em:BatchSetFaceAttributes(fid, fc)
	breathe()
	at = seq and af or af + nf * 6
	local kit = { name = name, mid = mid, count = nv, tris = nf, vid = vid, nid = nid, pos = pos, nor = nor }
	if nb > 0 then
		-- до четырёх костей на точку; веса в сумме ровно 1
		local used, ids, order = {}, {}, {}
		local who, how = table.create(nv), table.create(nv)
		for i = 0, nv - 1 do
			local sum, w, o = 0, {}, {}
			for k = 0, 3 do
				local q = u8(raw, at + nv * 4 + i * 4 + k)
				if q > 0 then
					table.insert(o, u8(raw, at + i * 4 + k) + 1)
					table.insert(w, q)
					sum += q
				end
			end
			for k = 1, #w do
				w[k] /= sum
				if not used[o[k]] then
					used[o[k]] = true
					table.insert(order, o[k])
				end
			end
			who[i + 1], how[i + 1] = o, w
		end
		kit.who, kit.how, kit.used = who, how, order
		if opt.bones then
			for _, j in order do
				ids[j] = em:AddBone({ Name = opt.bones.names[j], CFrame = CFrame.new(opt.bones.heads[j] - mid) })
			end
			for i = 1, nv do
				local list = table.create(4)
				for k, j in who[i] do
					list[k] = ids[j]
				end
				em:SetVertexBones(vid[i], list)
				em:SetVertexBoneWeights(vid[i], how[i])
				if i % 1500 == 0 then
					breathe()
				end
			end
		end
		at += nv * 8
	end
	if nm > 0 then
		kit.morph = {}
		for k = 1, nm do
			local s = f32(raw, at) / 32767
			at += 4
			local list = {}
			for i = 0, nv - 1 do
				local d = Vector3.new(i16(raw, at + i * 6) * s, i16(raw, at + i * 6 + 2) * s, i16(raw, at + i * 6 + 4) * s)
				if d.Magnitude > 0.0004 then
					local n = at + nv * 6 + i * 3
					table.insert(list, { i + 1, d, Vector3.new(i8(raw, n), i8(raw, n + 1), i8(raw, n + 2)) / 64 })
				end
			end
			at += nv * 9
			kit.morph[k] = list
		end
	end
	breathe()
	local content, keep = Content.fromObject(em), opt.live
	if not keep then
		local ok, result, baked = pcall(function()
			return AssetService:CreateDataModelContentAsync(content)
		end)
		if ok and result == Enum.CreateContentResult.Success then
			content = baked
		else
			keep = true
		end
	end
	local part = Kit.calm(AssetService:CreateMeshPartAsync(content, Kit.options()), opt.material)
	part.Name = name
	part.Color = opt.color or Color3.new(1, 1, 1)
	kit.size = part.Size
	Kit.put(part, CFrame.new(mid), kit.size)
	if keep then
		kit.em = em
	else
		kit.vid, kit.nid, kit.pos, kit.nor = nil, nil, nil, nil
	end
	kit.part = part
	breathe()
	return keep == true, kit
	end)
end
return Kit
