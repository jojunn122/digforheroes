-- БЕРЕГ: гладкий песок, который уходит под воду, отмель, пена и лужайки. Форму берёт из кругов земли (Layout.coast, Layout.hubCoast).
-- Каждая поверхность это одна деталь из треугольников (MeshKit.grid). Mesh API выключен: beach и lawn вернут nil, и Scenery
-- положит вместо них круги.
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local MeshKit = require(Shared.MeshKit)

local Shore = {}
local V, TAU = Vector3.new, math.pi * 2
local C = Color3.new

-- край земли: на каждый угол расстояние от середины. Чуть сглаживаем, но внутрь кругов не заходим
local function outline(list, box, n)
	local edge = {}
	for i = 1, n do
		local a = (i - 1) / n * TAU
		local x, z = math.cos(a), math.sin(a)
		local far = box and box / math.max(math.abs(x), math.abs(z)) or 0
		for _, c in list do
			local along = c.x * x + c.z * z
			local off2 = c.x * c.x + c.z * c.z - along * along
			if off2 < c.r * c.r then
				far = math.max(far, along + math.sqrt(c.r * c.r - off2))
			end
		end
		edge[i] = far
	end
	for _ = 1, 4 do
		local soft = {}
		for i = 1, n do
			soft[i] = math.max(edge[i], (edge[(i - 2) % n + 1] + edge[i] * 2 + edge[i % n + 1]) / 4)
		end
		edge = soft
	end
	return edge
end

-- полоса вдоль края. rows: { на сколько дальше края, высота, цвет, дрожь }. inner: свой внутренний край для первого ряда
local function band(edge, rows, breathe, inner)
	local n = #edge
	local pts, tones = {}, {}
	for i, r in rows do
		pts[i], tones[i] = {}, {}
		for j = 1, n do
			local a = (j - 1) / n * TAU
			local q = i == 1 and inner and inner[j] or edge[j] + r[1] + math.sin(a * 9 + i * 1.3) * r[4] + math.sin(a * 23 + i * 2.1) * r[4] * 0.6
			pts[i][j] = V(math.cos(a) * q, r[2] + math.sin(a * 17 + i) * r[4] * 0.05, math.sin(a) * q)
			tones[i][j] = r[3]
		end
	end
	return MeshKit.grid(pts, tones, true, breathe)
end

local function place(f, part, mid, base, name, mat, o)
	part.Name, part.Material = name, mat or Enum.Material.SmoothPlastic
	part.CFrame = base * CFrame.new(mid)
	for k, v in o or {} do
		part[k] = v
	end
	part.Parent = f
	return part
end

-- list: круги земли, box: половина квадрата земли под шахтой (у порта нет). ground: цвет и материал земли, t: цвета мира (Scenery.THEME)
-- Возвращает две полосы пены: они ходят туда-сюда
function Shore.beach(f, base, list, box, ground, mat, t, few, breathe)
	local ok, waves = pcall(function()
		local n = few and 96 or box and 150 or 210
		local edge = outline(list, box, n)
		local wet = Color3.fromHex(t.wet)
		-- песок начинается сразу за бортиком шахты или мостовой, чтобы не было видно стыков земли
		local inner = {}
		for j = 1, n do
			local a = (j - 1) / n * TAU
			inner[j] = box and 30.6 / math.max(math.abs(math.cos(a)), math.abs(math.sin(a))) or 56
		end
		local rows
		if t.foam then
			local shoal, bed = Color3.fromHex(t.shallow), Color3.fromHex(t.bed[1])
			rows = {
				{ 0, 0.03, ground, 0 }, { -5.5, 0.05, ground, 0.2 }, { -2.5, 0.07, ground:Lerp(C(1, 1, 1), 0.08), 0.5 }, { 0.5, -0.1, ground:Lerp(C(1, 1, 1), 0.12), 0.25 },
				{ 2.1, -0.55, ground:Lerp(wet, 0.35), 0.35 }, { 3.6, -1.05, wet, 0.4 }, { 5.6, -1.6, wet:Lerp(shoal, 0.55), 0.6 },
				{ 9, -2.5, shoal, 1 }, { 14, -4, shoal:Lerp(bed, 0.4), 1.4 }, { 22, -8, bed, 1.6 },
			}
		else -- суша: земля плавно переходит в равнину
			local plain = Color3.fromHex(t.sea[1])
			rows = { { 0, 0.03, ground, 0 }, { -5.5, 0.05, ground, 0.2 }, { -2, 0.08, ground:Lerp(C(1, 1, 1), 0.05), 0.5 }, { 1, -0.2, ground:Lerp(wet, 0.4), 0.4 }, { 3.4, -0.75, wet, 0.6 }, { 6.5, -1.1, wet:Lerp(plain, 0.6), 0.9 }, { 10, -1.3, plain, 1 } }
		end
		local part, mid = band(edge, rows, breathe, inner)
		place(f, part, mid, base, "Beach", mat, { CastShadow = false })
		local list2 = {}
		for i = 1, t.foam and (few and 1 or 2) or 0 do
			local foam = Color3.fromHex(t.foam)
			local e, w = i == 1 and 3.7 or 7.4, i == 1 and 1.5 or 0.5
			local p, m = band(edge, { { e, -1.13, foam, 0.55 }, { e + w * 0.5, -1.05, foam, 0.7 }, { e + w, -1.13, foam, 0.9 } }, breathe)
			place(f, p, m, base, "Foam", nil, { CastShadow = false })
			table.insert(list2, { p, p.CFrame, p.Size, i })
		end
		return list2
	end)
	return ok and waves or nil
end

-- гребень волны: светлая дуга. Возвращает деталь и её середину или nil, если Mesh API выключен
function Shore.crest(foam)
	local ok, part, mid = pcall(function()
		local rows, tones = {}, {}
		for i = 1, 3 do
			rows[i], tones[i] = {}, {}
			for j = 0, 10 do
				local q = j / 5 - 1
				rows[i][j + 1] = V(-q * 7, i == 2 and 0.22 * (1 - q * q) or 0, (i - 2) * 0.5 * (1 - q * q) + q * q * 1.6)
				tones[i][j + 1] = Color3.fromHex(foam)
			end
		end
		return MeshKit.grid(rows, tones)
	end)
	return ok and part or nil, mid
end

-- пена кольцом вокруг острова. rows: как у band: { радиус, высота, цвет, дрожь }
function Shore.ring(f, base, rows, n, breathe, name)
	local ok, part, mid = pcall(function()
		local edge = table.create(n, 0)
		return band(edge, rows, breathe)
	end)
	return ok and place(f, part, mid, base, name or "Foam", nil, { CastShadow = false }) or nil
end

-- лужайка: неровное пятно травы, к краям сходит на нет. Одна форма на всех, дальше копии
local lawns = {}
function Shore.lawn(f, cf, r, i, color)
	local kit = lawns[i]
	if kit == nil then
		local ok, part, mid = pcall(function()
			local rows, tones = {}, {}
			local deep, light = Color3.fromHex("BFC8B8"), C(1, 1, 1)
			for k, q in { 0.02, 0.45, 0.8, 1 } do
				rows[k], tones[k] = {}, {}
				for j = 1, 26 do
					local a = (j - 1) / 26 * TAU
					local e = q * (1 + (math.sin(a * 3 + i * 2) * 0.14 + math.sin(a * 7 + i) * 0.07 + math.sin(a * 13 + i * 3) * 0.04) * q)
					rows[k][j] = V(math.cos(a) * e, 0.05 * (1 - q * q) + (k == 4 and -0.012 or 0.004), math.sin(a) * e)
					tones[k][j] = (k + j) % 3 == 0 and light or light:Lerp(deep, k == 4 and 0 or 0.5)
				end
			end
			return MeshKit.grid(rows, tones, true)
		end)
		kit = ok and { part, mid } or false
		lawns[i] = kit
	end
	if not kit then
		return nil
	end
	local p = kit[1]:Clone()
	p.Name, p.Material, p.Color = "Lawn", Enum.Material.Grass, Color3.fromHex(color)
	p.Size = V(p.Size.X * r, p.Size.Y * 5, p.Size.Z * r)
	p.CFrame = cf * CFrame.new(kit[2].X * r, kit[2].Y * 5, kit[2].Z * r)
	p.Parent = f
	return p
end

return Shore
