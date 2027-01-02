-- СУЩЕСТВО ИЗ СЕТКИ: туча Tilda, растение и рогатка Bramble. Сама модель в Shared/ИмяMesh (assets/models), суставы свои.
-- new: собрать, pose: расставить по суставам, drop: убрать. Mesh API выключен: то же существо из шаров и брусков (Data.simple).
return function(Fx, part, LOW)
	local Creature = {}
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local MeshKit = require(Shared.MeshKit)
	local V, CF = Vector3.new, CFrame.new
	local HIDE = CF(0, 1e4, 0)
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local FINISH = { matte = SMOOTH, eye = NEON, gem = NEON }

	-- модель: один раз на имя. at[сустав]: где он от своего родителя, home[сустав]: где он от начала тела
	local kinds = {}
	function Creature.load(name)
		if not kinds[name] then
			local data = require(Shared[name])
			local k = { name = name, data = data, at = {}, home = { torso = Vector3.zero } }
			for _ = 1, 4 do
				for _, f in data.build.follow do
					k.at[f.name] = f.at
					if k.home[f.of] then
						k.home[f.name] = k.home[f.of] + f.at
					end
				end
			end
			kinds[name] = k
			task.spawn(MeshKit.load, name, data)
		end
		return kinds[name]
	end

	-- only: взять куски только этих суставов
	-- few: без сеток не больше стольких кусков на сустав { сустав = число }, сначала крупные; светящиеся глаза и сердце остаются всегда
	function Creature.new(kind, only, few)
		local c = { kind = kind, parts = {}, defs = {} }
		local function add(p, joint, size, at, finish)
			p.CastShadow = not LOW and size.Magnitude > 3
			p.Size, p.CFrame = Vector3.one * 0.05, HIDE
			table.insert(c.parts, p)
			table.insert(c.defs, { joint = joint, size = size, at = at, finish = finish })
		end
		local kits = MeshKit.kits[kind.name]
		if kits then
			for _, k in kits do
				if not only or only[k.joint] then
					local p = k.part:Clone()
					p.Material = FINISH[k.finish] or SMOOTH
					p.Parent = Fx.folder
					add(p, k.joint, k.size, CF(k.at), k.finish)
				end
			end
			return c
		end
		local rank = {}
		if few then
			local by = {}
			for _, r in kind.data.simple do
				by[r[1]] = by[r[1]] or {}
				table.insert(by[r[1]], r)
			end
			for joint, list in by do
				table.sort(list, function(a, b)
					return a[5] * a[6] * a[7] > b[5] * b[6] * b[7]
				end)
				for i, r in list do
					rank[r] = i <= (few[joint] or 1e9) or r[2] == "eye"
				end
			end
		end
		for _, r in kind.data.simple do
			local joint, finish, paint, form, sx, sy, sz, x, y, z = table.unpack(r, 1, 10)
			if only and not only[joint] or rank[r] == false then
				continue
			end
			local two = kind.data.paints[paint]
			local color = Color3.fromHex(two[1]):Lerp(Color3.fromHex(two[2]), finish == "matte" and 0.25 or 0)
			local p = part(Vector3.one, HIDE, color, 0, form == "cyl" and Enum.PartType.Cylinder or nil, FINISH[finish] or SMOOTH, form == "wedge" and "WedgePart" or nil)
			if form == "egg" then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Parent = p
			end
			add(p, joint, V(sx, sy, sz), r[11] and CF(x, y, z, table.unpack(r, 11, 19)) or CF(x, y, z), finish)
		end
		return c
	end

	-- J[сустав]: где он в мире, без размера. size(def): во сколько раз растянуть кусок, Vector3. tr: прозрачность
	function Creature.pose(c, J, size, tr)
		local cfs = {}
		for i, p in c.parts do
			local b = c.defs[i]
			local s = size(b)
			p.Size = V(math.max(0.05, b.size.X * s.X), math.max(0.05, b.size.Y * s.Y), math.max(0.05, b.size.Z * s.Z))
			cfs[i] = J[b.joint] * CF(b.at.Position * s) * b.at.Rotation
			p.Transparency = tr or 0
		end
		workspace:BulkMoveTo(c.parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	function Creature.paint(c, finish, color)
		for i, p in c.parts do
			if c.defs[i].finish == finish then
				p.Color = color
			end
		end
	end
	function Creature.drop(c)
		for _, p in c.parts do
			p:Destroy()
		end
		c.parts, c.defs = {}, {}
	end

	return Creature
end
