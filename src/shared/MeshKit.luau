-- ДЕТАЛИ ИЗ ТРЕУГОЛЬНИКОВ. Модель лежит в коде (модули *Mesh), загружать её в Roblox не нужно: игра собирает её сама через EditableMesh.
-- Каждый кусок строится один раз, дальше герои берут его копии. Если в игре выключено «Allow Mesh / Image APIs» или у телефона
-- мало памяти, MeshKit.kits[имя] остаётся пустым, и герой собирается из обычных деталей. Надевает куски MeshBody.
local AssetService = game:GetService("AssetService")
local Gate = require(script.Parent.MeshGate)

-- kits[имя]: готовые куски. failed[имя]: почему не вышло. slice: сколько секунд подряд можно считать, потом ждём следующий кадр
local MeshKit = { kits = {}, failed = {}, slice = 0.004 }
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

-- готовый меш превращаем в обычный: так он почти не занимает память. Не вышло: держим как есть
local function finish(em, color)
	local content, keep = Content.fromObject(em), em
	local ok, result, baked = pcall(function()
		return AssetService:CreateDataModelContentAsync(content)
	end)
	if ok and result == Enum.CreateContentResult.Success then
		content, keep = baked, nil
	end
	local part = AssetService:CreateMeshPartAsync(content, { CollisionFidelity = Enum.CollisionFidelity.Box, RenderFidelity = Enum.RenderFidelity.Precise })
	part.Color = color
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	return part, keep
end

-- гладкая поверхность из рядов точек: берег, лужайки, пена. rows[i][j]: точка, tones[i][j]: её цвет.
-- closed: ряд замкнут в кольцо. Верх там, куда смотрит (следующая точка ряда) x (следующий ряд). Возвращает деталь и её середину
function MeshKit.grid(rows, tones, closed, breathe)
	local n, m = #rows, #rows[1]
	local lo, hi = rows[1][1], rows[1][1]
	for _, row in rows do
		for _, q in row do
			lo, hi = lo:Min(q), hi:Max(q)
		end
	end
	local mid = (lo + hi) / 2 -- MeshPart держит меш за середину
	return Gate.run("grid", function(em)
		local ids, ups, hues = {}, {}, {}
		for i, row in rows do
			ids[i], ups[i], hues[i] = {}, {}, {}
			for j, q in row do
				local a = rows[math.min(i + 1, n)][j] - rows[math.max(i - 1, 1)][j]
				local after = closed and j % m + 1 or math.min(j + 1, m)
				local b = row[after] - row[closed and (j - 2) % m + 1 or math.max(j - 1, 1)]
				local up = b:Cross(a)
				ids[i][j] = em:AddVertex(q - mid)
				ups[i][j] = em:AddNormal(up.Magnitude > 1e-6 and up.Unit or Vector3.yAxis)
				hues[i][j] = em:AddColor(tones[i][j], 1)
			end
			if breathe then
				breathe()
			end
		end
		for i = 1, n - 1 do
			for j = 1, closed and m or m - 1 do
				local k = j % m + 1
				for _, t in { { i, j, i, k, i + 1, k }, { i, j, i + 1, k, i + 1, j } } do
					local a, b, c = rows[t[1]][t[2]], rows[t[3]][t[4]], rows[t[5]][t[6]]
					if (b - a):Cross(c - a).Magnitude > 1e-6 then
						local f = em:AddTriangle(ids[t[1]][t[2]], ids[t[3]][t[4]], ids[t[5]][t[6]])
						em:SetFaceNormals(f, { ups[t[1]][t[2]], ups[t[3]][t[4]], ups[t[5]][t[6]] })
						em:SetFaceColors(f, { hues[t[1]][t[2]], hues[t[3]][t[4]], hues[t[5]][t[6]] })
					end
				end
			end
			if breathe then
				breathe()
			end
		end
		local part, keep = finish(em, Color3.new(1, 1, 1))
		return keep ~= nil, part
	end), mid
end

local function build(em, data, raw, piece, breathe)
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
				if g == f or data.soft or g.n:Dot(f.n) > SMOOTH then
					sum += g.area
				end
			end
			local n = sum.Magnitude > 1e-9 and sum.Unit or f.n
			if data.soft then
				-- облака: нормали смотрят почти вверх, поэтому солнце светит на них ровно, с любой стороны. Объём уже есть в цветах
				n = (n * 0.45 + Vector3.yAxis).Unit
			end
			ns[k] = em:AddNormal(n)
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
	return finish(em, PLAIN[piece.finish] and Color3.fromHex(data.paints[faces[1].paint][1]) or Color3.new(1, 1, 1))
end

-- ЦВЕТ НА NEON. У светящейся детали Studio может не показать цвета внутри сетки, и вся форма выходит белой. Поэтому пёстрый кусок режем
-- на 2-3 части по цвету: главный цвет части стоит в part.Color, а внутри сетки лежит только отличие от него.
-- Видны цвета сетки: вид точь-в-точь прежний. Не видны: каждая часть всё равно своего цвета.
MeshKit.cuts = 3 -- на телефоне Forms ставит 2
local function slice(name, data, raw, piece, breathe)
	local half, at = piece.size / 2, piece.from
	local pos, shade = {}, {}
	for i = 1, piece.verts do
		pos[i] = Vector3.new((buffer.readu16(raw, at) - 32768) / 32767 * half.X, (buffer.readu16(raw, at + 2) - 32768) / 32767 * half.Y, (buffer.readu16(raw, at + 4) - 32768) / 32767 * half.Z)
		shade[i] = buffer.readu8(raw, at + 6)
		at += 7
	end
	local ramps, faces, around = {}, {}, {}
	local lo, hi, chroma = Vector3.one, Vector3.zero, 0
	for i = 1, piece.faces do
		local paint = buffer.readu8(raw, at) + 1
		local f = { buffer.readu16(raw, at + 1) + 1, buffer.readu16(raw, at + 3) + 1, buffer.readu16(raw, at + 5) + 1 }
		at += 7
		f.c = {}
		local sum = Vector3.zero
		for k = 1, 3 do
			local key = paint * 100 + shade[f[k]]
			if not ramps[key] then
				local c = ramp(data.paints[paint], shade[f[k]] / (data.grain - 1))
				ramps[key] = Vector3.new(c.R, c.G, c.B)
				chroma = math.max(chroma, math.max(c.R, c.G, c.B) - math.min(c.R, c.G, c.B))
				lo, hi = lo:Min(ramps[key]), hi:Max(ramps[key])
			end
			f.c[k] = ramps[key]
			sum += ramps[key]
		end
		f.mid = sum / 3
		f.area = (pos[f[2]] - pos[f[1]]):Cross(pos[f[3]] - pos[f[1]])
		f.n = f.area.Magnitude > 1e-9 and f.area.Unit or Vector3.yAxis
		for k = 1, 3 do
			around[f[k]] = around[f[k]] or {}
			table.insert(around[f[k]], f)
		end
		faces[i] = f
	end
	local wide = hi - lo
	local spread = math.max(wide.X, wide.Y, wide.Z)
	-- серые формы красит код, одноцветным делить нечего
	if chroma < 0.15 or spread < 0.2 then
		return nil
	end
	breathe()
	-- середины цветов: от тёмного к светлому, несколько раз уточняем
	local n, mids = MeshKit.cuts, {}
	for i = 1, n do
		mids[i] = lo:Lerp(hi, (i - 0.5) / n)
	end
	for _ = 1, 5 do
		local sum, count = {}, {}
		for _, f in faces do
			local best, d = 1, math.huge
			for i, m in mids do
				local e = (f.mid - m).Magnitude
				if e < d then
					best, d = i, e
				end
			end
			f.of = best
			sum[best], count[best] = (sum[best] or Vector3.zero) + f.mid, (count[best] or 0) + 1
		end
		for i in mids do
			if count[i] then
				mids[i] = sum[i] / count[i]
			end
		end
		breathe()
	end
	local out = {}
	for i in mids do
		local a, b, tint, list = Vector3.one * math.huge, Vector3.one * -math.huge, Vector3.one * 0.02, {}
		for _, f in faces do
			if f.of == i then
				table.insert(list, f)
				for k = 1, 3 do
					a, b, tint = a:Min(pos[f[k]]), b:Max(pos[f[k]]), tint:Max(f.c[k])
				end
			end
		end
		if #list > 0 then
			local mid, ids, hues = (a + b) / 2, {}, {}
			local color = Color3.new(tint.X, tint.Y, tint.Z)
			local part = Gate.run(name, function(em)
				for q, f in list do
					for k = 1, 3 do
						ids[f[k]] = ids[f[k]] or em:AddVertex(pos[f[k]] - mid)
					end
					local face, cs, ns = em:AddTriangle(ids[f[1]], ids[f[2]], ids[f[3]]), {}, {}
					for k = 1, 3 do
						-- нормали как у целого куска: шва между частями не видно
						local sum = Vector3.zero
						for _, g in around[f[k]] do
							if g == f or data.soft or g.n:Dot(f.n) > SMOOTH then
								sum += g.area
							end
						end
						ns[k] = em:AddNormal(sum.Magnitude > 1e-9 and sum.Unit or f.n)
						local c = f.c[k]
						hues[c] = hues[c] or em:AddColor(Color3.new(c.X / tint.X, c.Y / tint.Y, c.Z / tint.Z), 1)
						cs[k] = hues[c]
					end
					em:SetFaceNormals(face, ns)
					em:SetFaceColors(face, cs)
					if q % 200 == 0 then
						breathe()
					end
				end
				local part, keep = finish(em, color)
				return keep ~= nil, part
			end)
			table.insert(out, { part = part, at = piece.at + mid, size = b - a, color = color })
			breathe()
		end
	end
	return #out > 1 and out or nil
end

-- собрать все куски модели. Работает по чуть-чуть, чтобы игра не замирала. data: модуль с моделью (HodrekMesh)
function MeshKit.load(name, data)
	-- этот набор уже строит кто-то другой: ждём его, а не уходим ни с чем
	while loading[name] do
		task.wait()
	end
	if MeshKit.kits[name] then
		return
	end
	loading[name] = true
	Gate.enter(name)
	local t0 = os.clock()
	local function breathe()
		if os.clock() - t0 > MeshKit.slice then
			task.wait()
			t0 = os.clock()
		end
	end
	local ok, err = pcall(function()
		local last = data.pieces[#data.pieces]
		local raw = decode(data.data, last.from + 7 * (last.verts + last.faces))
		breathe()
		local kits = {}
		for i, piece in data.pieces do
			piece.at, piece.size = Vector3.new(table.unpack(piece.at)), Vector3.new(table.unpack(piece.size))
			local part = Gate.run(name, function(em)
				local made, keep = build(em, data, raw, piece, breathe)
				return keep ~= nil, made
			end)
			kits[i] = { part = part, joint = piece.joint, finish = piece.finish, at = piece.at, size = piece.size,
				cuts = data.bones and not PLAIN[piece.finish] and slice(name, data, raw, piece, breathe) or nil }
			breathe()
		end
		MeshKit.kits[name], MeshKit.failed[name] = kits, nil
		data.data = nil -- раньше нельзя: не вышло, попробуем ещё раз
	end)
	Gate.exit()
	loading[name] = nil
	if not ok then
		MeshKit.failed[name] = tostring(err)
		warn(name .. ": built from simple parts. To see the full model turn on Experience Settings > Security > Allow Mesh / Image APIs. " .. MeshKit.failed[name])
	end
end

return MeshKit
