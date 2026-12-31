--!native
-- ГЕРОЙ. Серая модель человека: голова с живым лицом, тело, штаны, пояс, меч и каменная чешуя.
-- Гнут его кости (Bone). Если Roblox не принял кости у сетки из кода, точки двигает сам скрипт (Body.manual).
local Kit = require(script.Parent.Kit)
local Track = require(script.Parent.Track)
local Body = { manual = false }
local kits, sticks, sword, joints = {}, {}, {}, {}
local folder, matrix

local SMOOTH = Enum.Material.SmoothPlastic
local GREY, DARK = Color3.fromRGB(214, 211, 206), Color3.fromRGB(142, 72, 66)

local function turn(x, y, z) -- оси Blender -> Roblox
	return Vector3.new(-x, z, y)
end
function Body.load(show, parent, breathe)
	folder = parent
	local scale = show.scale
	local bones = { names = Track.names, heads = Track.heads }
	matrix = table.create(#Track.names)
	for _, e in {
		{ "torso", SMOOTH, GREY }, { "head", SMOOTH, GREY, true }, { "feet", SMOOTH, GREY }, { "pants", Enum.Material.Fabric, Color3.fromRGB(150, 150, 160) },
		{ "belt0", Enum.Material.Fabric }, { "belt1", Enum.Material.Fabric }, { "belt2", Enum.Material.Fabric },
		{ "teeth", SMOOTH, Color3.new(0.92, 0.9, 0.84), true }, { "tongue", SMOOTH, nil, true }, { "eyes", SMOOTH }, { "cracks", Enum.Material.Neon, nil, nil, true },
	} do
		local kit = Kit.build(e[1], { bones = bones, live = e[4] or Body.manual, material = e[2], color = e[3] }, breathe)
		kit.lit = e[5]
		kits[e[1]] = kit
		kit.part.CastShadow = not e[5]
		kit.part.Parent = folder
		-- кости двигают Transform; у всех кусков они стоят в одних и тех же местах тела
		local ok, skinned = pcall(function()
			return kit.part.HasSkinnedMesh
		end)
		if ok and skinned == false then
			Body.manual = true
		end
		for _, j in kit.used do
			local bone = kit.part:FindFirstChild(Track.names[j]) or Instance.new("Bone")
			bone.Name = Track.names[j]
			bone.CFrame = CFrame.new(Track.heads[j] - kit.mid)
			bone.Parent = kit.part
			table.insert(joints, { bone, j })
		end
	end
	if Body.manual then
		-- кости не сработали: пересобираем живыми те сетки, что уже запеклись
		for name, kit in kits do
			if not kit.em then
				local again = Kit.build(name, { live = true, material = kit.part.Material, color = kit.part.Color }, breathe)
				again.lit, again.part.CastShadow, again.part.Parent = kit.lit, kit.part.CastShadow, folder
				kit.part:Destroy()
				kits[name] = again
			end
			for _, o in kits[name].part:GetChildren() do
				if o:IsA("Bone") then
					o:Destroy()
				end
			end
		end
		joints = {}
	end
	for _, name in { "blade", "gripm", "pom", "gu" } do
		local kit = Kit.build(name, { material = name == "blade" and Enum.Material.Metal or SMOOTH }, breathe)
		kit.part.CastShadow, kit.part.Parent = true, folder
		if name == "blade" then
			kit.part.Reflectance = 0.06
			Body.blade = kit.part
		end
		table.insert(sword, kit)
	end
	local stock = {}
	for k, e in show.stick do
		local kit = stock[e.v]
		if not kit then
			kit = Kit.build(e.v, { material = SMOOTH, color = Color3.fromRGB(150, 140, 142) }, breathe)
			stock[e.v] = kit
		end
		local part = kit.part:Clone()
		local m, s = e.m, e.s
		-- поворот M в осях Roblox: C M C^T
		local col = function(q)
			return turn(m[1][q], m[2][q], m[3][q])
		end
		local rest = CFrame.fromMatrix(turn(m[1][4], m[2][4], m[3][4]) * scale, -col(1), col(3), col(2))
		local j = Track.index[e.b]
		part.CastShadow = true
		sticks[k] = { part = part, j = j, at = CFrame.new(-Track.heads[j]) * rest, mid = kit.mid, size = kit.size, s = Vector3.new(s[1], s[3], s[2]), t0 = e.t0, g = e.g }
	end
	Body.sticks, Body.kits = sticks, kits
end

local function manual(kit)
	local out, up = table.create(kit.count), table.create(kit.count)
	local mats, mid, pos, nor = {}, kit.mid, kit.now or kit.pos, kit.nowN or kit.nor
	for _, j in kit.used do
		mats[j] = CFrame.new(-mid) * matrix[j] * CFrame.new(mid - Track.heads[j])
	end
	for i = 1, kit.count do
		local who, how, q, m = kit.who[i], kit.how[i], pos[i], nor[i]
		local a, c = Vector3.zero, Vector3.zero
		for k = 1, #who do
			local cf, w = mats[who[k]], how[k]
			a += (cf * q) * w
			c += cf:VectorToWorldSpace(m) * w
		end
		out[i], up[i] = a, c.Unit
	end
	kit.em:BatchSetValues(kit.vid, out)
	kit.em:BatchSetValues(kit.nid, up)
end

-- лицо: злость, оскал и рот складываются из трёх заготовок. Считаем только те точки, что двигаются
local function mimic(kit, a, c, d)
	if kit.was and math.abs(kit.was[1] - a) + math.abs(kit.was[2] - c) + math.abs(kit.was[3] - d) < 0.002 then
		return false
	end
	kit.was = { a, c, d }
	if not kit.touch then
		local seen = {}
		kit.touch, kit.now, kit.nowN = {}, table.clone(kit.pos), table.clone(kit.nor)
		for _, list in kit.morph do
			for _, e in list do
				if not seen[e[1]] then
					seen[e[1]] = true
					table.insert(kit.touch, e[1])
				end
			end
		end
		kit.tv, kit.tn = {}, {}
		for k, i in kit.touch do
			kit.tv[k], kit.tn[k] = kit.vid[i], kit.nid[i]
		end
	end
	local pos, nor = kit.now, kit.nowN
	for _, i in kit.touch do
		pos[i], nor[i] = kit.pos[i], kit.nor[i]
	end
	for k, w in { a, c, d } do
		if math.abs(w) > 0.001 then
			for _, e in kit.morph[k] do
				local i = e[1]
				pos[i] += e[2] * w
				nor[i] += e[3] * w
			end
		end
	end
	if not Body.manual then
		local pv, nv = table.create(#kit.touch), table.create(#kit.touch)
		for k, i in kit.touch do
			pv[k], nv[k] = pos[i], nor[i].Unit
		end
		kit.em:BatchSetValues(kit.tv, pv)
		kit.em:BatchSetValues(kit.tn, nv)
	end
	return true
end

function Body.pose(t)
	for j = 1, #Track.names do
		matrix[j] = Track.bone(t, j)
	end
	local wake, eye = Track.face(t, 5), Track.face(t, 4)
	for _, name in { "head", "teeth", "tongue" } do
		mimic(kits[name], Track.face(t, 1), Track.face(t, 2), Track.face(t, 3))
	end
	if Body.manual then
		for _, kit in kits do
			if not kit.lit or wake > 0.01 then
				manual(kit)
			end
		end
	else
		for _, e in joints do
			local cf = matrix[e[2]]
			e[1].Transform = CFrame.new(-Track.heads[e[2]]) * cf
		end
	end
	-- кожа наливается тёмно-красным, по ней бегут раскалённые трещины
	local skin = GREY:Lerp(DARK, math.clamp(wake, 0, 1))
	kits.torso.part.Color, kits.head.part.Color, kits.feet.part.Color = skin, skin, skin
	kits.cracks.part.Transparency = wake < 0.03 and 1 or math.clamp(1 - wake * 0.95, 0.05, 0.96)
	local e = kits.eyes.part
	e.Material = eye > 0.12 and Enum.Material.Neon or SMOOTH
	e.Color = Color3.fromRGB(200, 200, 200):Lerp(Color3.new(1, 0.16, 0.18), math.clamp(eye * 1.6, 0, 1))
	local cf = Track.sword(t)
	for _, kit in sword do
		kit.part.CFrame = cf * CFrame.new(kit.mid)
	end
	for _, s in sticks do
		local u = math.clamp((t - s.t0) / s.g, 0, 1)
		if u > 0 then
			local k = math.max(0.02, 1 + 2.2 * (u - 1) ^ 3 + 1.2 * (u - 1) ^ 2)
			if s.k ~= k then
				s.part.Size = s.size * s.s * k
				s.k = k
			end
			s.cf = matrix[s.j] * s.at
			s.part.CFrame = s.cf * CFrame.new(s.mid * s.s * k)
		else
			s.cf = nil
		end
		local home = u > 0 and folder or nil
		if s.part.Parent ~= home then
			s.part.Parent = home
		end
	end
end
return Body
