-- ДЕТАЛИ ИЗ ТРЕУГОЛЬНИКОВ. Модель лежит в коде (модули *Mesh), загружать её в Roblox не нужно: игра собирает её сама через EditableMesh.
-- Каждый кусок строится один раз, дальше герои берут его копии. Если в игре выключено «Allow Mesh / Image APIs» или у телефона
-- мало памяти, MeshKit.kits[имя] остаётся пустым, и герой собирается из обычных деталей. Надевает куски MeshBody.
local AssetService = game:GetService("AssetService")

-- kits[имя]: готовые куски. failed[имя]: почему не вышло
local MeshKit = { kits = {}, failed = {} }
local loading = {}
local PLAIN = { scar = true, eye = true, gem = true, edge = true } -- один цвет на весь кусок: игра может его менять
local SMOOTH = math.cos(math.rad(38)) -- рёбра острее 38 градусов остаются гранёными

-- base64 -> buffer
local function decode(text, size)
	local code = {}
	for i = 0, 63 do
		code[string.byte("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/", i + 1)] = i
	end
	local out, at, acc, bits = buffer.create(size), 0, 0, 0
	for i = 1, #text do
		local v = code[string.byte(text, i)]
		if v then
			acc, bits = acc * 64 + v, bits + 6
			if bits >= 8 then
				bits -= 8
				local k = 2 ^ bits
				local byte = acc // k
				buffer.writeu8(out, at, byte)
				acc -= byte * k
				at += 1
			end
		end
	end
	assert(at == size, "mesh data is damaged")
	return out
end

-- от тени к свету: как в картинке, которую рисует скрипт для Blender
local function ramp(paint, t)
	local light, shadow = Color3.fromHex(paint[1]), Color3.fromHex(paint[2])
	local mid = light:Lerp(shadow, 0.14)
	return t < 0.7 and shadow:Lerp(mid, (t / 0.7) ^ 0.85) or mid:Lerp(light, (t - 0.7) / 0.3)
end

local function build(data, raw, piece, breathe)
	local em = AssetService:CreateEditableMesh()
	assert(em, "no memory for EditableMesh")
	local at = piece.from
	local half = piece.size / 2
	local ids, pos, shade = {}, {}, {}
	for i = 1, piece.verts do
		-- середина куска всегда в нуле: MeshPart держит меш за середину
		local p = Vector3.new(
			(buffer.readu16(raw, at) - 32768) / 32767 * half.X,
			(buffer.readu16(raw, at + 2) - 32768) / 32767 * half.Y,
			(buffer.readu16(raw, at + 4) - 32768) / 32767 * half.Z
		)
		pos[i], shade[i] = p, buffer.readu8(raw, at + 6)
		ids[i] = em:AddVertex(p)
		at += 7
	end
	breathe()
	-- грани и их нормали. Общая нормаль у соседних граней там, где излом мягкий
	local faces, around = {}, {}
	for i = 1, piece.faces do
		local paint, a, b, c = buffer.readu8(raw, at) + 1, buffer.readu16(raw, at + 1) + 1, buffer.readu16(raw, at + 3) + 1, buffer.readu16(raw, at + 5) + 1
		at += 7
		local area = (pos[b] - pos[a]):Cross(pos[c] - pos[a])
		local f = { paint = paint, a, b, c, area = area, n = area.Magnitude > 1e-9 and area.Unit or Vector3.yAxis }
		faces[i] = f
		for k = 1, 3 do
			local list = around[f[k]]
			if not list then
				list = {}
				around[f[k]] = list
			end
			table.insert(list, f)
		end
	end
	breathe()
	local colors = {}
	for i, f in faces do
		local face = em:AddTriangle(ids[f[1]], ids[f[2]], ids[f[3]])
		local ns, cs = {}, {}
		for k = 1, 3 do
			local sum = Vector3.zero
			for _, g in around[f[k]] do
				if g == f or g.n:Dot(f.n) > SMOOTH then
					sum += g.area
				end
			end
			ns[k] = em:AddNormal(sum.Magnitude > 1e-9 and sum.Unit or f.n)
			if not PLAIN[piece.finish] then
				local key = f.paint * 100 + shade[f[k]]
				if not colors[key] then
					colors[key] = em:AddColor(ramp(data.paints[f.paint], shade[f[k]] / (data.grain - 1)), 1)
				end
				cs[k] = colors[key]
			end
		end
		em:SetFaceNormals(face, ns)
		if cs[1] then
			em:SetFaceColors(face, cs)
		end
		if i % 200 == 0 then
			breathe()
		end
	end
	-- готовый меш превращаем в обычный: так он почти не занимает память. Не вышло: держим как есть
	local content, keep = Content.fromObject(em), em
	local ok, result, baked = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	if ok and result == Enum.CreateContentResult.Success then
		content, keep = baked, nil
	end
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Color = PLAIN[piece.finish] and Color3.fromHex(data.paints[faces[1].paint][1]) or Color3.new(1, 1, 1)
	if not keep then
		em:Destroy()
	end
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	return part, keep
end

-- собрать все куски модели. Работает по чуть-чуть, чтобы игра не замирала. data: модуль с моделью (HodrekMesh)
function MeshKit.load(name, data)
	if MeshKit.kits[name] or loading[name] then
		return
	end
	loading[name] = true
	local t0 = os.clock()
	local function breathe()
		if os.clock() - t0 > 0.004 then
			task.wait()
			t0 = os.clock()
		end
	end
	local ok, err = pcall(function()
		local last = data.pieces[#data.pieces]
		local raw = decode(data.data, last.from + 7 * (last.verts + last.faces))
		data.data = nil
		breathe()
		local kits = {}
		for i, piece in data.pieces do
			piece.at, piece.size = Vector3.new(table.unpack(piece.at)), Vector3.new(table.unpack(piece.size))
			local part, keep = build(data, raw, piece, breathe)
			kits[i] = { part = part, keep = keep, joint = piece.joint, finish = piece.finish, at = piece.at, size = piece.size }
			breathe()
		end
		MeshKit.kits[name] = kits
	end)
	loading[name] = nil
	if not ok then
		MeshKit.failed[name] = tostring(err)
		warn(name .. ": the hero is built from simple parts. To see the full model turn on Experience Settings > Security > Allow Mesh / Image APIs. " .. MeshKit.failed[name])
	end
end

return MeshKit
