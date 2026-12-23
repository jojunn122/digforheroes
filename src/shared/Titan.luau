-- HODREK, Faultline Titan: тело, бисенто и позы. Подключается из Rig (там же общие помощники).
-- Модель «Морской император»: белый капитанский плащ, бандана с якорем, белые усы и борода, кушак, шрамы. Настоящая сетка лежит в HodrekMesh
-- (исходник в assets/models/sea_emperor), собирает её MeshKit. Пока она не готова или выключена, тело складывается из обычных деталей (simple).
-- Чем отличается от других моделей: у него гнутся локти и колени (суставы fore, shin, foot), а ступни сами стоят на земле.
-- Бисенто живёт отдельно от рук (сустав bis): её держат, втыкают в землю или крутят над головой.
-- Плащ (суставы coat*) снимается: в катсцене герой его рвёт. Низ плаща и пустые рукава качаются сами.
return function(Rig, tools)
	local add, chainStep, K, DANCES, S = tools.add, tools.chainStep, tools.K, tools.DANCES, tools.Shapes
	local CF, V, ANG, rad = CFrame.new, Vector3.new, CFrame.Angles, math.rad
	local PI, TAU = math.pi, math.pi * 2
	local M = Enum.Material
	local METAL, CLOTH, LEATHER, NEON, WOOD = { mat = M.Metal }, { mat = M.Fabric }, { mat = M.Leather }, M.Neon, { mat = M.Wood }
	local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
	-- скелет модели: где плечи, локти, колени, пята и кончик бисенто (в единицах модели)
	local MeshKit, Model = require(script.Parent.MeshKit), require(script.Parent.HodrekMesh)
	local B = Model.build
	local BUTT, TIP = B.butt, B.tip
	local GRIP = 1.12 -- от локтя до середины кулака
	local HOLD = -0.9 -- в покое клинок развёрнут плашмя к зрителю
	local UP = V(0, 1, 0)

	-- шар, растянутый по размеру: мышцы, мех, борода
	local function egg(self, joint, size, at, color, o)
		o = o or {}
		local p = add(self, joint, size, at, color, { mat = o.mat, shadow = o.shadow, tr = o.tr })
		local m = Instance.new("SpecialMesh")
		m.MeshType = Enum.MeshType.Sphere
		m.Parent = p
		return p
	end
	-- брусок между двумя точками: w (ширина), d (толщина), длинная сторона Y
	local function bar(self, joint, a, b, w, d, color, o)
		local up = b - a
		local dir = up.Unit
		local side = math.abs(dir.X) > 0.9 and V(0, 0, 1) or V(1, 0, 0)
		local look = side:Cross(dir).Unit
		return add(self, joint, V(w, up.Magnitude * 1.06, d), CFrame.fromMatrix((a + b) / 2, dir:Cross(look), dir, look), color, o)
	end

	---------------------------------------------------------------------------
	-- СЕТКА: куски из MeshKit встают на суставы. Возвращает детали, которые красит сама игра
	local FINISH = { matte = M.SmoothPlastic, metal = M.Metal, edge = M.Metal, scar = M.SmoothPlastic, eye = M.SmoothPlastic, gem = NEON }
	local function mesh(self)
		local s = self.scale
		for _, k in MeshKit.kits do
			local p = k.part:Clone()
			p.Size, p.Material, p.Color = k.size * s, FINISH[k.finish], Color3.new(1, 1, 1)
			-- тень только у крупного: она дорогая
			p.CastShadow = k.size.Magnitude > 1.2 and k.finish ~= "scar"
			p.Parent = self.model
			table.insert(self.parts, p)
			table.insert(self.joints, k.joint)
			table.insert(self.offsets, CF(k.at * s))
			if k.finish == "edge" then
				table.insert(self.steelEdge, p)
			elseif self.lit[k.finish] then
				table.insert(self.lit[k.finish], p)
			end
		end
	end

	---------------------------------------------------------------------------
	-- ЗАПАСНОЕ ТЕЛО из обычных деталей: тот же скелет, те же вещи и цвета, только проще
	local WHITE, SHADE, WINE, WINE2, GOLD, NAVY, HAIR, BONE = "F1F1EC", "D9DBE0", "84243C", "5A1529", "EDB544", "2F4160", "F7F7F3", "B4C0C4"
	local function simple(self, look)
		local skin, dark, light = look.skin, "C07F66", "F0BD9D"
		local lit, edge = self.lit, self.steelEdge
		local function scar(joint, at, tilt, len, turn)
			table.insert(lit.scar, add(self, joint, V(0.07, len, 0.05), CF(at) * ANG(0, turn or 0, 0) * ANG(0, 0, rad(tilt)), "C0695A"))
		end
		-- НОГИ: пышные штаны, кожаные отвороты, сапоги
		for _, side in { { "L", -1 }, { "R", 1 } } do
			local th, sh, ft, x = "leg" .. side[1], "shin" .. side[1], "foot" .. side[1], side[2]
			add(self, th, V(0.9, 0.9, 0.95), CF(0, -0.36, 0), look.bot, { shadow = true, mat = M.Fabric })
			egg(self, th, V(1.16, 1.12, 1.16), CF(x * 0.02, -0.28, 0), look.bot, CLOTH)
			egg(self, sh, V(1.24, 0.92, 1.26), CF(0, -0.22, 0), look.bot, { mat = M.Fabric, shadow = true })
			egg(self, sh, V(1.14, 0.4, 1.16), CF(0, -0.46, 0), "A08C62", CLOTH)
			add(self, sh, V(0.9, 0.26, 0.94), CF(0, -0.64, 0), "8A5631", LEATHER)
			add(self, sh, V(0.95, 0.08, 0.99), CF(0, -0.53, 0), "6B412B", LEATHER)
			add(self, ft, V(0.82, 0.5, 0.86), CF(0, -0.1, 0), "6B412B", { shadow = true, mat = M.Leather })
			egg(self, ft, V(0.94, 0.6, 1.36), CF(x * 0.03, -0.22, -0.2), "6B412B", LEATHER)
			add(self, ft, V(0.92, 0.24, 1.2), CF(x * 0.03, -0.32, -0.16), "5C3724", LEATHER)
			add(self, ft, V(0.98, 0.1, 1.38), CF(x * 0.03, -0.45, -0.18), "38261D")
			add(self, ft, V(0.88, 0.12, 0.3), CF(x * 0.03, -0.12, -0.42) * ANG(rad(-24), 0, 0), "8A5631", LEATHER)
			add(self, ft, V(0.18, 0.16, 0.08), CF(x * 0.03, -0.14, -0.58) * ANG(rad(-24), 0, 0), GOLD, METAL)
		end
		-- ТОРС
		add(self, "torso", V(1.84, 0.7, 1.12), CF(0, -1.02, 0), look.bot, { shadow = true, mat = M.Fabric })
		add(self, "torso", V(1.72, 1.1, 1.0), CF(0, -0.12, 0), skin, { shadow = true })
		add(self, "torso", V(1.9, 1.0, 1.1), CF(0, 0.75, 0), skin)
		for _, x in { -1, 1 } do
			egg(self, "torso", V(0.8, 1.3, 1.0), CF(x * 0.62, -0.1, 0), skin)
			egg(self, "torso", V(1.4, 1.7, 1.36), CF(x * 0.55, 0.7, 0.02), skin, { shadow = true })
			egg(self, "torso", V(1.2, 0.84, 0.66), CF(x * 0.52, 0.88, -0.46) * ANG(0, 0, rad(x * -8)), light)
			egg(self, "torso", V(1.0, 0.1, 0.22), CF(x * 0.52, 0.49, -0.66) * ANG(0, 0, rad(x * 8)), dark)
			egg(self, "torso", V(1.2, 0.6, 0.9), CF(x * 0.5, 1.36, 0.06) * ANG(0, 0, rad(x * -22)), skin)
			for k = 0, 2 do
				add(self, "torso", V(0.36, 0.26, 0.2), CF(x * 0.21, 0.3 - k * 0.3, -0.5) * ANG(0, rad(x * -8), 0), light)
			end
		end
		scar("torso", V(-0.5, 0.95, -0.79), 40, 0.5)
		scar("torso", V(-0.5, 0.95, -0.79), -40, 0.44)
		scar("torso", V(0.62, 0.92, -0.78), -56, 0.42)
		scar("torso", V(0.62, 0.2, -0.56), 45, 0.36, -0.35)
		scar("torso", V(0.62, 0.2, -0.56), -45, 0.36, -0.35)
		-- ремень через грудь с пряжкой
		bar(self, "torso", V(0.95, 1.45, -0.42), V(0.42, 1.12, -0.76), 0.3, 0.1, "8A5631", LEATHER)
		bar(self, "torso", V(0.42, 1.12, -0.76), V(-0.42, 0.42, -0.76), 0.3, 0.1, "8A5631", LEATHER)
		bar(self, "torso", V(-0.42, 0.42, -0.76), V(-0.96, -0.2, -0.5), 0.3, 0.1, "8A5631", LEATHER)
		bar(self, "torso", V(0.95, 1.45, 0.4), V(-0.9, -0.1, 0.62), 0.3, 0.1, "6B412B", LEATHER)
		for k = 0, 3 do
			add(self, "torso", V(0.42, 0.09, 0.09), CF(0, 0.77, -0.84) * ANG(0, 0, rad(45 + k * 90)) * CF(0, 0.17, 0), GOLD, METAL)
		end
		-- кушак с узлом и двумя концами
		for k, y in { -0.98, -0.78, -0.58 } do
			add(self, "torso", V(2.06 - k * 0.04, 0.24, 1.3 - k * 0.03), CF(0, y, 0) * ANG(0, 0, rad(k * 3 - 6)), k == 2 and "96304A" or WINE, { shadow = k == 2, mat = M.Fabric })
		end
		egg(self, "torso", V(0.44, 0.44, 0.34), CF(-0.5, -0.74, -0.74), "96304A", CLOTH)
		for _, x in { -1, 1 } do
			egg(self, "torso", V(0.42, 0.26, 0.24), CF(-0.5 + x * 0.27, -0.6, -0.74) * ANG(0, 0, rad(x * 24)), WINE, CLOTH)
			add(self, "torso", V(0.32, 0.72, 0.09), CF(-0.5 - x * 0.15, -1.18, -0.76) * ANG(0, 0, rad(x * -9)), x > 0 and WINE or "96304A", CLOTH)
			add(self, "torso", V(0.34, 0.06, 0.11), CF(-0.5 - x * 0.2, -1.54, -0.76) * ANG(0, 0, rad(x * -9)), GOLD, METAL)
		end
		-- РУКИ
		for _, side in { { "L", -1 }, { "R", 1 } } do
			local up, fo, x = "arm" .. side[1], "fore" .. side[1], side[2]
			egg(self, up, V(1.0, 1.1, 1.02), CF(0, -0.1, 0), skin, { shadow = true })
			add(self, up, V(0.56, 0.9, 0.6), CF(0, -0.6, 0), skin)
			egg(self, up, V(0.8, 0.96, 0.78), CF(0, -0.55, -0.1), light)
			egg(self, up, V(0.78, 0.9, 0.7), CF(0, -0.52, 0.12), dark)
			egg(self, fo, V(0.7, 0.5, 0.72), CF(0, 0, 0), skin)
			egg(self, fo, V(0.86, 1.1, 0.84), CF(0, -0.34, 0), skin, { shadow = true })
			add(self, fo, V(0.5, 0.5, 0.48), CF(0, -0.72, 0), skin)
			add(self, fo, V(0.6, 0.52, 0.66), CF(0, -1.1, -0.04), light, { shadow = true })
			for k = 0, 3 do
				add(self, fo, V(0.62, 0.115, 0.2), CF(0, -0.92 - k * 0.125, -0.38), k % 2 == 0 and skin or light)
			end
			add(self, fo, V(0.2, 0.36, 0.22), CF(-x * 0.32, -1.02, -0.26) * ANG(rad(24), 0, 0), skin)
			for k = 0, 1 do
				scar(up, V(x * 0.05 + k * 0.14, -0.5 - k * 0.08, -0.48), -40, 0.34)
				scar(fo, V(k * 0.16 - 0.08, -0.3 - k * 0.1, -0.42), x > 0 and k * 90 - 45 or -48, 0.36)
			end
		end
		-- ГОЛОВА: суровое лицо, усы полумесяцем, борода прядями, бандана с якорем
		add(self, "head", V(1.06, 0.9, 1.06), CF(0, 0.28, 0), skin, { shadow = true })
		egg(self, "head", V(0.34, 0.36, 0.36), CF(0, 0.3, -0.62), light)
		for _, x in { -1, 1 } do
			egg(self, "head", V(0.4, 0.26, 0.24), CF(x * 0.34, 0.22, -0.52), light)
			add(self, "head", V(0.34, 0.17, 0.05), CF(x * 0.27, 0.42, -0.54), "1C1F2A")
			add(self, "head", V(0.24, 0.1, 0.05), CF(x * 0.27, 0.41, -0.56), "FFFFFF")
			table.insert(lit.eye, add(self, "head", V(0.11, 0.11, 0.05), CF(x * 0.24, 0.41, -0.575), NAVY))
			add(self, "head", V(0.42, 0.13, 0.16), CF(x * 0.29, 0.54, -0.58) * ANG(0, 0, rad(x * 18)), HAIR)
			add(self, "head", V(0.12, 0.3, 0.24), CF(x * 0.58, 0.32, 0.05), skin)
			egg(self, "head", V(0.22, 0.7, 0.4), CF(x * 0.54, 0.18, -0.2), "D9DEE6")
			-- усы: от носа вниз и дугой вверх, к концу тоньше
			local prev = V(x * 0.05, 0.14, -0.72)
			for k, q in { V(x * 0.34, 0.02, -0.76), V(x * 0.64, 0.06, -0.72), V(x * 0.86, 0.24, -0.64), V(x * 0.97, 0.48, -0.58), V(x * 1.0, 0.72, -0.55) } do
				local w = 0.3 - k * 0.045
				bar(self, "head", prev, q, w, w, k % 2 == 0 and "E6E9EE" or HAIR)
				prev = q
			end
		end
		egg(self, "head", V(0.98, 0.6, 0.6), CF(0, -0.08, -0.4), HAIR, { shadow = true })
		for k = -2, 2 do
			add(self, "head", V(0.24, 0.62 - math.abs(k) * 0.1, 0.24), CF(k * 0.18, -0.34 + math.abs(k) * 0.08, -0.52) * ANG(rad(8), rad(45), rad(k * 7)), k % 2 == 0 and "E6E9EE" or HAIR)
		end
		egg(self, "head", V(1.36, 0.78, 1.38), CF(0, 0.72, 0.02), NAVY, { mat = M.Fabric, shadow = true })
		add(self, "head", V(1.2, 0.2, 1.22), CF(0, 0.66, 0.01), "263650", CLOTH)
		egg(self, "head", V(0.36, 0.3, 0.26), CF(0, 0.6, 0.72), NAVY, CLOTH)
		for _, x in { -1, 1 } do
			add(self, "head", V(0.24, 0.62, 0.07), CF(x * 0.18, 0.28, 0.82) * ANG(rad(-14), 0, rad(x * 18)), x > 0 and NAVY or "263650", CLOTH)
		end
		-- якорь
		for _, o in { { V(0, 0.84, -0.67), 0.05, 0.26, 0 }, { V(0, 0.91, -0.66), 0.16, 0.045, 0 }, { V(-0.08, 0.74, -0.69), 0.05, 0.16, 55 }, { V(0.08, 0.74, -0.69), 0.05, 0.16, -55 } } do
			add(self, "head", V(o[2], o[3], 0.06), CF(o[1]) * ANG(rad(-12), 0, rad(o[4])), GOLD, METAL)
		end
		-- ПЛАЩ накинут на плечи: спина, бока, винная подкладка, воротник, отвороты
		add(self, "coat", V(2.1, 2.9, 0.12), CF(0, 0.12, 0.98) * ANG(rad(-6), 0, 0), WHITE, { shadow = true, mat = M.Fabric })
		add(self, "coat", V(2.0, 2.8, 0.05), CF(0, 0.12, 0.9) * ANG(rad(-6), 0, 0), WINE2, CLOTH)
		for _, x in { -1, 1 } do
			add(self, "coat", V(1.1, 2.86, 0.12), CF(x * 1.46, 0.08, 0.68) * ANG(rad(-5), rad(x * 36), 0), SHADE, { shadow = true, mat = M.Fabric })
			add(self, "coat", V(0.94, 2.7, 0.05), CF(x * 1.42, 0.08, 0.62) * ANG(rad(-5), rad(x * 36), 0), WINE2, CLOTH)
			add(self, "coat", V(0.12, 2.6, 0.62), CF(x * 1.92, 0.02, 0.24), WHITE, { shadow = true, mat = M.Fabric })
			add(self, "coat", V(0.14, 2.64, 0.08), CF(x * 1.92, 0.02, -0.08), GOLD, METAL)
			add(self, "coat", V(0.94, 0.5, 0.14), CF(x * 0.98, 1.22, -0.56) * ANG(rad(-30), rad(x * -8), rad(x * -24)), WINE, { shadow = true, mat = M.Fabric })
			add(self, "coat", V(1.0, 0.07, 0.17), CF(x * 0.96, 0.96, -0.68) * ANG(rad(-30), rad(x * -8), rad(x * -24)), GOLD, METAL)
			add(self, "coat", V(0.5, 0.46, 0.1), CF(x * 0.62, 1.52, 0.42) * ANG(rad(14), rad(x * -50), 0), WHITE, CLOTH)
			for k = 0, 2 do
				egg(self, "coat", V(0.1, 0.16, 0.16), CF(x * 1.99, -0.3 - k * 0.36, 0.08), GOLD, METAL)
			end
		end
		add(self, "coat", V(1.1, 0.46, 0.1), CF(0, 1.52, 0.68) * ANG(rad(14), 0, 0), WHITE, CLOTH)
		add(self, "coat", V(1.14, 0.06, 0.12), CF(0, 1.75, 0.74), GOLD, METAL)
		-- знак на спине: череп в короне и щупальца
		for k = 0, 7 do
			local a = rad(200 + k * 20)
			local p, q = V(math.cos(a) * 0.3, 0.35 + math.sin(a) * 0.24, 1.08), V(math.cos(a) * 0.82, 0.32 + math.sin(a) * 0.66, 1.1)
			bar(self, "coat", p, q, 0.1, 0.07, BONE)
			bar(self, "coat", q, q + V(math.cos(a) > 0 and 0.14 or -0.14, 0.15, 0), 0.08, 0.07, BONE)
		end
		egg(self, "coat", V(0.52, 0.56, 0.16), CF(0, 0.48, 1.08), "FFFFFF")
		add(self, "coat", V(0.28, 0.2, 0.1), CF(0, 0.2, 1.11), "FFFFFF")
		for _, x in { -1, 1 } do
			egg(self, "coat", V(0.15, 0.14, 0.08), CF(x * 0.12, 0.46, 1.17) * ANG(0, 0, rad(x * 20)), "1C1F2A")
		end
		add(self, "coat", V(0.5, 0.1, 0.1), CF(0, 0.76, 1.06), GOLD, METAL)
		for k = -1, 1 do
			add(self, "coat", V(0.1, 0.24 - math.abs(k) * 0.05, 0.12), CF(k * 0.18, 0.88 - math.abs(k) * 0.02, 1.06) * ANG(0, 0, rad(-k * 10)), GOLD, { class = "WedgePart", mat = M.Metal })
		end
		-- низ плаща: от шарнира вниз
		add(self, "coatS", V(2.4, 1.6, 0.12), CF(0, -0.72, 0.07) * ANG(rad(-6), 0, 0), WHITE, { shadow = true, mat = M.Fabric })
		add(self, "coatS", V(2.3, 1.56, 0.05), CF(0, -0.72, -0.01) * ANG(rad(-6), 0, 0), WINE2, CLOTH)
		add(self, "coatS", V(2.46, 0.09, 0.17), CF(0, -1.5, 0.15), GOLD, METAL)
		for _, x in { -1, 1 } do
			add(self, "coatS", V(1.12, 1.6, 0.12), CF(x * 1.62, -0.72, -0.24) * ANG(rad(-5), rad(x * 34), 0), SHADE, { shadow = true, mat = M.Fabric })
			add(self, "coatS", V(1.08, 1.56, 0.05), CF(x * 1.59, -0.72, -0.31) * ANG(rad(-5), rad(x * 34), 0), WINE2, CLOTH)
			add(self, "coatS", V(1.16, 0.09, 0.17), CF(x * 1.62, -1.5, -0.17) * ANG(0, rad(x * 34), 0), GOLD, METAL)
			add(self, "coatS", V(0.12, 1.6, 0.5), CF(x * 2.08, -0.72, -0.78), WHITE, CLOTH)
			add(self, "coatS", V(0.14, 1.64, 0.08), CF(x * 2.08, -0.72, -1.04), GOLD, METAL)
		end
		for _, side in { { "L", -1 }, { "R", 1 } } do
			local e, j, x = "coatE" .. side[1], "coat" .. side[1], side[2]
			-- погон: винный верх, золотой край, бахрома
			egg(self, e, V(1.06, 0.34, 1.0), CF(x * 0.12, 0.5, 0) * ANG(0, 0, rad(-x * 12)), WINE, { mat = M.Fabric, shadow = true })
			add(self, e, V(0.1, 1.1, 1.06), CF(x * 0.14, 0.42, 0) * ANG(0, 0, rad(90 - x * 12)), GOLD, { shape = CYL, mat = M.Metal })
			egg(self, e, V(0.16, 0.16, 0.16), CF(x * 0.12, 0.7, 0), GOLD, METAL)
			for k = -3, 3 do
				local a = k * 0.42
				add(self, e, V(0.1, 0.44, 0.2), CF(x * (0.14 + 0.5 * math.cos(a)), 0.14, 0.48 * math.sin(a)) * ANG(0, -x * a, rad(x * 6)), k % 2 == 0 and GOLD or "C98F2C", METAL)
			end
			-- пустой рукав с обшлагом
			egg(self, j, V(0.72, 1.3, 0.8), CF(x * 0.12, -0.42, 0), WHITE, { mat = M.Fabric, shadow = true })
			add(self, j, V(0.5, 1.5, 0.66), CF(x * 0.34, -1.1, 0.02) * ANG(0, 0, rad(x * 14)), SHADE, CLOTH)
			add(self, j, V(0.72, 0.56, 0.88), CF(x * 0.56, -2.1, 0.03) * ANG(0, 0, rad(x * 5)), WINE, { mat = M.Fabric, shadow = true })
			for _, y in { -1.83, -2.4 } do
				add(self, j, V(0.8, 0.1, 0.96), CF(x * 0.56, y, 0.03) * ANG(0, 0, rad(x * 5)), GOLD, METAL)
			end
			egg(self, j, V(0.1, 0.15, 0.15), CF(x * 0.95, -2.1, 0.03), GOLD, METAL)
		end
		-- БИСЕНТО: деревянное древко с обмоткой, золотая гарда с камнями, бирюзовый дол, светлая кромка
		local j = "bis"
		for k = 0, 1 do
			add(self, j, V(0.15, 4.2, 0.15), CF(0, -0.05, 0) * ANG(0, rad(45 * k), 0), "6E3E26", { mat = M.Wood, shadow = k == 0 })
		end
		for _, y in { -1.6, -1.15, -0.7, 0.75, 1.2, 1.65 } do
			add(self, j, V(0.23, 0.22, 0.23), CF(0, y, 0), "96603C", LEATHER)
		end
		for _, y in { -BUTT + 0.12, -BUTT + 0.32, 0.2, 1.98 } do
			egg(self, j, V(0.32, 0.26, 0.32), CF(0, y, 0), GOLD, METAL)
		end
		add(self, j, V(0.26, 0.42, 0.4), CF(0, 2.22, 0), GOLD, { mat = M.Metal, shadow = true })
		add(self, j, V(0.34, 0.16, 1.1), CF(0, 2.5, 0), GOLD, METAL)
		add(self, j, V(0.26, 0.34, 0.14), CF(0, 2.62, 0.6) * ANG(rad(24), 0, 0), GOLD, METAL)
		add(self, j, V(0.26, 0.28, 0.14), CF(0, 2.4, -0.58) * ANG(rad(24), 0, 0), GOLD, METAL)
		for _, x in { -0.15, 0.15 } do
			table.insert(lit.gem, egg(self, j, V(0.12, 0.26, 0.2), CF(x, 2.24, 0), "6CF6FF", { mat = NEON }))
		end
		-- клинок: прямая спинка, живот впереди, кончик уходит назад
		local N, y0, H = 8, 2.56, TIP - 2.6
		for i = 1, N do
			local f0, f1 = (i - 1) / N, i / N
			local function face(f)
				return -0.3 - 0.2 * math.sin(f * PI * 0.9) + 0.95 * math.max(0, f - 0.55) ^ 1.5
			end
			local function spine(f)
				return 0.28 - 0.1 * math.sin(f * PI) + 0.42 * f ^ 3
			end
			local f = (f0 + f1) / 2
			local a, b = face(f), math.max(face(f) + 0.06, spine(f))
			add(self, j, V(0.08, H / N * 1.1, b - a), CF(0, y0 + H * f, (a + b) / 2), "AFBCC8", { mat = M.Metal, shadow = true })
			if i < N - 1 then
				add(self, j, V(0.11, H / N * 1.1, 0.26), CF(0, y0 + H * f, (a + b) / 2 + 0.05), "3D9AA0", METAL)
				add(self, j, V(0.13, H / N * 1.15, 0.035), CF(0, y0 + H * f, (a + b) / 2 + 0.05) * ANG(rad(i % 2 == 0 and 24 or -24), 0, 0), GOLD, METAL)
			end
			table.insert(edge, bar(self, j, V(0, y0 + H * f0, face(f0)), V(0, y0 + H * f1, face(f1)), 0.06, 0.13, "EDF3F7", METAL))
		end
	end

	function Rig:titan(look)
		-- lit: что разгорается от силы. Шрамы и глаза в покое обычные, камень на бисенто светится всегда
		self.lit, self.steelEdge, self.chains = { scar = {}, eye = {}, gem = {} }, {}, {}
		self.wide, self.high = B.shoulderX - 1.4, B.shoulderY - 0.6
		if MeshKit.ready then
			mesh(self)
		else
			simple(self, look)
		end
		self.dancerOn, self.titanOn, self.heat = true, true, 0
	end
	-- какая модель выйдет сейчас: Main.client пересобирает героя, когда сетка готова
	function Rig.meshReady()
		return MeshKit.ready
	end
	task.spawn(MeshKit.load, Model)

	---------------------------------------------------------------------------
	-- СТОЙКА: тяжёлая, широкая. Правая держит бисенто рядом, левый кулак у бедра, грудь дышит
	function Rig:titanIdle(ph)
		local b = math.sin(ph * 0.8)
		return {
			y = -0.1 + 0.025 * b, lean = -0.05 - 0.02 * b, head = 0.02 * math.sin(ph * 0.37), tw = -0.12 + 0.03 * math.sin(ph * 0.4),
			aL = 0.1 + 0.03 * b, oL = 0.42, eL = 0.75, iL = 0.7, aR = 0.42, oR = 0.62, eR = 0.75, sL = 0.26, sR = 0.26, lL = 0.12, lR = -0.12,
		}
	end
	function Rig:titanWalk(ph, sw)
		return {
			y = math.abs(math.cos(ph)) * 0.12 - 0.05, lean = 0.14, tw = 0.14 * sw, lL = sw * 0.72, lR = -sw * 0.72,
			aL = 0.22 - sw * 0.5, eL = 0.8, oL = 0.28, aR = 0.5 + sw * 0.12, oR = 0.42, eR = 1.35, sL = 0.08, sR = 0.08,
		}
	end

	-- два звена, l1 и l2: из точки a достать до b. pole: куда смотрит колено
	local function reach(a, b, l1, l2, pole)
		local d = b - a
		local m = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.999)
		local dir = d.Magnitude > 0.01 and d.Unit or V(0, -1, 0)
		local along = (m * m + l1 * l1 - l2 * l2) / (2 * m)
		local h = math.sqrt(math.max(0, l1 * l1 - along * along))
		local side = pole - dir * pole:Dot(dir)
		side = side.Magnitude > 0.01 and side.Unit or V(0, 0, -1)
		return a + dir * along + side * h, a + dir * m
	end
	-- кость: верх в a, вниз (-Y) к b, лицом к front
	local function boneAt(a, b, front)
		local y = (a - b).Unit
		local x = front:Cross(y)
		x = x.Magnitude > 0.01 and x.Unit or V(1, 0, 0)
		return CFrame.fromMatrix(a, -x, y, -x:Cross(y))
	end

	-- зовётся из Rig:dancerStep, когда руки, ноги и корпус уже стоят. P: поза
	function Rig:titanStep(dt, P)
		local s, J, ph = self.scale, self.frames, self.phase
		local root, torso = J.root, J.torso
		-- iL, iR: рука крутится вокруг себя, локоть уходит внутрь
		J.armL *= ANG(0, -(P.iL or 0), 0)
		J.armR *= ANG(0, P.iR or 0, 0)
		local upper = self.bare and 0.82 or B.upper
		J.foreL = J.armL * CF(0, -upper * s, 0) * ANG(math.max(0, P.eL or 0), 0, 0)
		J.foreR = J.armR * CF(0, -upper * s, 0) * ANG(math.max(0, P.eR or 0), 0, 0)
		-- ступни не уходят под землю: колени гнутся сами
		local ground = self.feetAt.Y
		local knees = {}
		for _, side in { "L", "R" } do
			local leg, back = J["leg" .. side], P[side == "L" and "kL" or "kR"] or 0
			local x = side == "L" and -1 or 1
			leg += root.RightVector * x * (B.hipX - 0.5) * s
			local hip = leg.Position
			local foot = (leg * CF(0, -2 * s, 0)).Position
			if foot.Y < ground then
				foot = V(foot.X, ground, foot.Z)
			end
			if back > 0.02 then
				-- нога поджата: ступня ближе к тазу и назад
				foot = foot:Lerp(hip, math.min(0.45, back * 0.3)) - root.LookVector * back * 0.45 * s
			end
			-- на земле подошва лежит ровно, в воздухе ступня идёт за ногой
			local flat = 1 - math.clamp((foot.Y - ground) / (0.35 * s), 0, 1)
			local up = leg.UpVector:Lerp(UP, flat).Unit
			local knee, ankle = reach(hip, foot + up * B.ankle * s, B.thigh * s, B.shin * s, root.LookVector + root.RightVector * x * 0.25)
			if not self.bare then
				J["leg" .. side] = boneAt(hip, knee, root.LookVector)
			end
			J["shin" .. side] = boneAt(knee, ankle, root.LookVector)
			J["foot" .. side] = boneAt(ankle, ankle - up, root.LookVector + root.RightVector * x * 0.12)
			-- сапог торчит назад дальше колена
			table.insert(knees, { knee, 0.48 })
			table.insert(knees, { ankle, 0.92 })
		end
		-- СВЕТ: шрамы, глаза, камень и кромка клинка
		local goal = math.max(P.heat or 0, self.heatGoal or 0, 0.12)
		self.heat += (goal - self.heat) * math.min(1, dt * 7)
		local hot = Color3.fromHex("DFFFFA")
		local on = self.heat > 0.45
		local k = math.clamp((self.heat - 0.3) / 0.6, 0, 1)
		for i, p in self.lit.scar do
			p.Color = Color3.fromHex("C0695A"):Lerp(Color3.fromHex("49F2E6"), k):Lerp(hot, k * (0.45 + 0.35 * math.sin(ph * 2.2 - i * 0.8)))
		end
		for _, p in self.lit.eye do
			p.Color = Color3.fromHex("2F4160"):Lerp(hot, k)
		end
		for _, p in self.lit.gem do
			p.Color = Color3.fromHex("25C7E0"):Lerp(hot, math.clamp(0.25 + 0.7 * self.heat + 0.12 * math.sin(ph * 2.2), 0, 1))
		end
		if on ~= self.edgeOn then
			self.edgeOn = on
			for _, p in self.steelEdge do
				p.Color, p.Material = Color3.fromHex(on and "C9FFF8" or "EDF3F7"), on and NEON or M.Metal
			end
			for _, name in { "scar", "eye" } do
				for _, p in self.lit[name] do
					p.Material = on and NEON or M.SmoothPlastic
				end
			end
		end
		-- ПЛАЩ: верх сидит на плечах, погоны чуть идут за руками, низ и пустые рукава висят и качаются
		J.coat = torso
		local wind = self.gust or 0
		local step = math.min(dt, 1 / 30)
		for _, side in { "L", "R" } do
			local at = CF((side == "L" and -1 or 1) * B.shoulderX * s, B.shoulderY * s, B.shoulderZ * s)
			J["coatE" .. side] = torso * at * CF():Lerp((torso:Inverse() * J["arm" .. side]).Rotation, 0.22)
		end
		-- at: точка подвеса, len: длина, p0..p1: качание вперёд и назад, r0..r1: в стороны (радианы)
		local function hang(name, at, len, p0, p1, r0, r1)
			local c = self.chains[name]
			if not c then
				c = { n = 2, damp = 0.9, grav = 34, p = {}, o = {} }
				self.chains[name] = c
			end
			if wind > 0.01 and c.p[2] and dt > 0 then
				-- порыв от удара: всё поднимается и бьётся
				local w = UP * (1 + 0.6 * math.noise(ph * 4, at.X, 1)) - torso.LookVector * (1.2 + 0.5 * math.noise(ph * 3, at.X, 5)) + torso.RightVector * math.noise(ph * 3, 9, at.X) * 0.8
				c.o[2] -= w * wind * s * step * 2.4
			end
			local pts = chainStep(c, (torso * CF(at * s)).Position, step, len * s)
			local d = torso:VectorToObjectSpace(pts[2] - pts[1]).Unit
			local down = math.max(0.05, -d.Y)
			J[name] = torso * CF(at * s) * ANG(-math.clamp(math.atan2(d.Z, down), p0, p1), 0, math.clamp(math.atan2(d.X, down), r0, r1))
		end
		hang("coatL", V(-B.sleeve.X, B.sleeve.Y, B.sleeve.Z), 2.2, -0.35, 1.2, -0.9, 0.04)
		hang("coatR", B.sleeve, 2.2, -0.35, 1.2, -0.04, 0.9)
		-- ноги и земля отталкивают низ плаща назад
		local least = -0.1
		local hinge = torso * CF(B.hinge * s)
		for _, p in knees do
			local q = hinge:PointToObjectSpace(p[1]) / s
			if q.Y < -0.25 then
				least = math.max(least, math.atan2(q.Z + p[2], -q.Y))
			end
		end
		local free = (hinge.Position.Y - ground) / s - 0.06
		if free < 1.55 then
			local tilt = math.atan2(-torso.UpVector:Dot(root.LookVector), torso.UpVector.Y)
			least = math.max(least, math.acos(math.clamp(free / 1.55, 0.05, 1)) + tilt)
		end
		least = math.min(least, 1.5)
		hang("coatS", B.hinge, 1.55, least, math.max(least, 1.5), -0.12, 0.12)
		self.gust = math.max(0, wind - dt * 1.6)
	end

	---------------------------------------------------------------------------
	-- БИСЕНТО. Зовётся последней, когда уже известны настоящие руки
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	function Rig:bisStep(dt)
		local s, J = self.scale, self.frames
		local d = self.dancing
		local root = J.root
		local ground = self.feetAt.Y
		local flat = root.LookVector
		flat = V(flat.X, 0, flat.Z)
		flat = flat.Magnitude > 0.05 and flat.Unit or V(0, 0, -1)
		local face = CFrame.lookAt(Vector3.zero, flat)
		if self.follow and self:acting() == 0 or not J.foreR then
			J.gripR = (J.armR * CF(0, -1.5 * s, 0)).Position
			J.gripL = (J.armL * CF(0, -1.5 * s, 0)).Position
		else
			J.gripR = (J.foreR * CF(0, -(self.bare and 0.75 or GRIP) * s, 0)).Position
			J.gripL = (J.foreL * CF(0, -(self.bare and 0.75 or GRIP) * s, 0)).Position
		end
		-- в руке: стоит пятой на земле, на ходу лежит наискось
		local walk = self.walkW or 0
		local hand = J.gripR
		local low = math.clamp(BUTT * s - (hand.Y - ground), -0.4 * s, 1.9 * s) * (1 - walk)
		local hold = CF(hand) * face * ANG(-0.05 - 0.95 * walk, 0, -0.06 - 0.12 * walk) * CF(0, low, 0) * ANG(0, HOLD * (1 - walk), 0)
		local goal, mode = hold, "hold"
		if d then
			local keys, t = d.keys, d.t
			local pl, sp = keys.plant, keys.spin
			if pl and t > pl[1] - 0.3 and t < pl[2] then
				-- поднял и с силой воткнул рядом с собой. Держится за землю, а не за руку
				if not d.spot then
					local at = (root * CF(1.75 * s, 0, -0.95 * s)).Position
					d.spot = CF(at.X, 0, at.Z) * face * ANG(0.04, 0.35, -0.05)
				end
				local lift = t < pl[1] and 2.1 * s * (1 - ((t - pl[1] + 0.3) / 0.3) ^ 3) * ss(pl[1] - 0.3, pl[1] - 0.18, t) or 0
				local ring = t > pl[1] and 0.05 * math.exp(-(t - pl[1]) * 5) * math.sin((t - pl[1]) * 46) or 0
				goal, mode = CF(0, ground + (BUTT - 0.42) * s + lift, 0) * d.spot * ANG(ring, 0, ring * 0.7), "plant"
			elseif sp and t > sp[1] and t < sp[2] then
				-- крутится над головой в поднятых руках: сначала разгон, в конце торможение
				local w = 21 * ss(sp[1], sp[1] + 0.7, t) * (1 - 0.8 * ss(sp[2] - 0.35, sp[2], t))
				d.spinA = (d.spinA or 0) + w * dt
				local top = (J.head * CF(0, 1.55 * s, 0)).Position
				goal, mode = CF(top) * face * ANG(0.1 * math.sin(t * 5), 0, 0.1 * math.cos(t * 5)) * ANG(0, d.spinA, 0) * ANG(-PI / 2, 0, 0) * CF(0, 0.15 * s, 0), "spin"
				self.spinW = w
			end
		end
		-- из одного положения в другое переходит плавно
		if mode ~= self.bisMode then
			self.bisMode, self.bisK = mode, self.bisCf and 0 or 1
			self.bisFrom = self.bisCf and root:Inverse() * self.bisCf
		end
		if self.bisK < 1 then
			self.bisK = math.min(1, self.bisK + dt / (mode == "plant" and 0.12 or 0.24))
			goal = (root * self.bisFrom):Lerp(goal, ss(0, 1, self.bisK))
		end
		self.bisCf = goal
		J.bis = goal
		J.pick = J.foreL * CF(0, 0.3 * s, 0) or J.armL
	end
	-- концы клинка: за ними тянется след
	function Rig:bisTip(f)
		return self.frames.bis and self.frames.bis * CF(0, (TIP - 2.4 + 2.4 * (f or 1)) * self.scale, -0.2 * self.scale)
	end

	-- плащ: порвать (вернёт куски, чтобы они разлетелись), показать на скине игрока, надеть обратно
	function Rig:coatParts()
		local out = {}
		for i, p in self.parts do
			if self.joints[i]:sub(1, 4) == "coat" then
				table.insert(out, p)
			end
		end
		return out
	end
	function Rig:showCoat(on)
		for _, p in self:coatParts() do
			p.Transparency = on and 0 or 1
		end
	end

	---------------------------------------------------------------------------
	-- ПОЗЫ. keys.free = когда позу можно прервать шагом, keys.legs = ноги ходят сами, keys.plant = { когда воткнул, когда забрал }, keys.spin = { с какого по какой момент крутит }. Время от нажатия, w: замах

	-- airbreak: поднял и воткнул бисенто, левый кулак ушёл назад, шаг, удар по воздуху. Кулак упёрся в трещины и дрожит
	function DANCES.airbreak(w)
		local p = S.PlantAt
		return {
			free = w + 0.5,
			plant = { p, w + 1.15 },
			K(0, { sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75 }),
			K(p - 0.14, { y = 0.12, lean = -0.16, tw = -0.25, head = 0.05, aR = 2.1, oR = 0.35, eR = 0.7, aL = 0.5, oL = 0.4, eL = 0.8, lL = 0.25, lR = -0.2, sL = 0.25, sR = 0.3, heat = 0.6 }),
			K(p, { y = -0.4, lean = 0.3, tw = -0.3, head = -0.15, aR = 1.0, oR = 0.45, eR = 0.3, aL = 0.3, oL = 0.5, eL = 0.9, lL = 0.4, lR = -0.35, sL = 0.3, sR = 0.34, heat = 0.8 }),
			-- кулак назад: корпус скручен до предела
			K(w - 0.2, { y = -0.48, z = 0.5, lean = -0.12, tw = 1.0, head = 0.05, aR = 1.15, oR = 0.35, eR = 0.4, aL = -0.95, oL = 0.75, eL = 1.9, lL = 0.62, lR = -0.6, sL = 0.3, sR = 0.34, heat = 1 }),
			K(w - 0.09, { y = -0.52, z = 0.6, lean = -0.18, tw = 1.18, head = 0.08, aR = 1.2, oR = 0.35, eR = 0.45, aL = -1.1, oL = 0.8, eL = 2.05, lL = 0.68, lR = -0.66, sL = 0.3, sR = 0.34, heat = 1 }),
			-- удар: плечо вперёд, рука прямая
			K(w, { y = -0.5, z = -1.0, lean = 0.34, tw = -0.85, head = -0.12, aR = -0.55, oR = 0.75, eR = 0.8, aL = 1.62, oL = -0.12, eL = 0, lL = 0.95, lR = -0.85, sL = 0.24, sR = 0.3, heat = 1 }),
			K(w + 0.08, { y = -0.53, z = -1.12, lean = 0.42, tw = -0.98, head = -0.14, aR = -0.7, oR = 0.85, eR = 0.9, aL = 1.66, oL = -0.18, eL = 0, lL = 1.0, lR = -0.9, sL = 0.24, sR = 0.3, heat = 1 }),
			K(w + 0.55, { y = -0.5, z = -1.05, lean = 0.38, tw = -0.92, head = -0.1, aR = -0.65, oR = 0.85, eR = 0.9, aL = 1.62, oL = -0.14, eL = 0.05, lL = 0.95, lR = -0.85, sL = 0.24, sR = 0.3, heat = 0.9 }),
			-- выпрямился, забрал бисенто
			K(w + 1.05, { y = -0.15, z = -0.2, lean = 0.05, tw = -0.2, aR = 1.0, oR = 0.5, eR = 0.5, aL = 0.5, oL = 0.4, eL = 0.8, lL = 0.3, lR = -0.25, sL = 0.26, sR = 0.26, heat = 0.6 }),
			K(w + 1.45, { y = -0.1, tw = -0.12, sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75, heat = 0.3 }),
		}
	end

	-- maelstrom: подбросил бисенто над головой, руки вверх, перехватывает древко. e: последний удар
	function DANCES.maelstrom(w)
		local e = w + S.MaelUp + 12 * S.MaelTick + 0.12
		local keys = {
			legs = true,
			free = e + 0.2,
			spin = { w * 0.45, e - 0.06 },
			K(0, { sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75 }),
			K(w * 0.4, { y = -0.5, lean = 0.28, tw = 0.45, aR = 0.9, oR = 0.3, eR = 0.8, aL = 1.0, oL = 0.1, eL = 0.9, iL = 0.6, lL = 0.35, lR = -0.35, sL = 0.34, sR = 0.34, heat = 0.7 }),
			K(w, { y = 0.05, lean = -0.12, head = 0.22, tw = -0.2, aR = 2.9, oR = 0.2, eR = 0.35, aL = 2.9, oL = 0.2, eL = 0.35, sL = 0.34, sR = 0.34, lL = 0.16, lR = -0.16, heat = 1 }),
		}
		-- перехваты: руки ходят по очереди, корпус идёт за древком
		local n = math.floor((e - 0.45 - w) / 0.2)
		for i = 1, n do
			local a = i * 1.9
			local f = i / n
			table.insert(keys, K(w + 0.2 * i, { y = -0.18 - 0.14 * f + 0.05 * math.sin(a), lean = -0.08 + 0.1 * math.cos(a), roll = 0.05 * math.sin(a), tw = 0.32 * math.sin(a), head = 0.2,
				aR = 2.85 + 0.25 * math.sin(a), aL = 2.85 - 0.25 * math.sin(a), oR = 0.22 + 0.16 * math.cos(a), oL = 0.22 - 0.16 * math.cos(a), eR = 0.45 + 0.35 * math.cos(a), eL = 0.45 - 0.35 * math.cos(a),
				sL = 0.38, sR = 0.38, lL = 0.18, lR = -0.18, heat = 1 }))
		end
		-- в конце срывает торнадо: древко вниз с разворота
		for _, k in {
			K(e - 0.18, { y = 0.1, lean = -0.3, tw = 0.9, head = 0.1, aR = 3.0, oR = 0.35, eR = 0.5, aL = 2.6, oL = 0.4, eL = 0.6, sL = 0.36, sR = 0.36, lL = 0.3, lR = -0.3, heat = 1 }),
			K(e, { y = -0.55, z = -0.5, lean = 0.62, tw = -0.95, head = -0.25, aR = 1.25, oR = -0.1, eR = 0.05, aL = -0.7, oL = 0.95, eL = 0.5, lL = -0.6, lR = 0.95, sL = 0.3, sR = 0.3, heat = 1 }),
			K(e + 0.45, { y = -0.52, z = -0.45, lean = 0.56, tw = -0.88, head = -0.2, aR = 1.15, oR = -0.05, eR = 0.1, aL = -0.6, oL = 0.9, eL = 0.5, lL = -0.55, lR = 0.9, sL = 0.3, sR = 0.3, heat = 0.9 }),
			K(e + 1.0, { y = -0.1, tw = -0.12, sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75, heat = 0.3 }),
		} do
			table.insert(keys, k)
		end
		return keys
	end

	-- tremor: бисенто в землю, две секунды сжимает кулаки у пояса и дрожит от силы, потом прыжок и оба кулака в землю.
	-- Три секунды стоит на колене, кулаки в земле, каждый толчок подбрасывает плечи
	function DANCES.tremor(w)
		local p, e = S.PlantAt, w + 10 * S.PulseGap
		local keys = {
			free = w + 0.55,
			plant = { p, e + 0.75 },
			K(0, { sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75 }),
			K(p - 0.14, { y = 0.12, lean = -0.16, tw = -0.25, aR = 2.1, oR = 0.35, eR = 0.7, aL = 0.5, oL = 0.4, eL = 0.8, sL = 0.3, sR = 0.3, heat = 0.6 }),
			K(p, { y = -0.4, lean = 0.32, tw = -0.3, head = -0.15, aR = 1.0, oR = 0.45, eR = 0.3, aL = 0.3, oL = 0.5, eL = 0.9, lL = 0.3, lR = -0.3, sL = 0.36, sR = 0.36, heat = 0.7 }),
			-- развёл руки, вдохнул
			K(p + 0.3, { y = 0, lean = -0.24, head = 0.2, aR = 0.5, oR = 1.35, eR = 0.35, aL = 0.5, oL = 1.35, eL = 0.35, sL = 0.38, sR = 0.38, lL = 0.1, lR = -0.1, heat = 0.7 }),
		}
		-- сжимает: с каждым толчком силы ниже и туже
		local n = 7
		for i = 0, n do
			local f = i / n
			local j = (i % 2 * 2 - 1) * (0.03 + 0.07 * f)
			table.insert(keys, K(p + 0.55 + (w - p - 0.85) * f, { y = -0.3 - 0.22 * f, lean = 0.1 + 0.2 * f + j * 0.5, head = -0.1 + 0.12 * f, tw = j,
				aR = 0.55 + 0.2 * f + j, oR = 0.55 - 0.1 * f, eR = 1.7 + 0.3 * f, iR = 0.5, aL = 0.55 + 0.2 * f - j, oL = 0.55 - 0.1 * f, eL = 1.7 + 0.3 * f, iL = 0.5,
				sL = 0.42, sR = 0.42, lL = 0.12, lR = -0.12, heat = 0.7 + 0.3 * f }))
		end
		for _, k in {
			-- взмах над головой в прыжке
			K(w - 0.14, { y = 1.5, lean = -0.5, head = 0.25, aR = 3.3, oR = 0.18, eR = 0.75, aL = 3.3, oL = 0.18, eL = 0.75, lL = 0.45, lR = 0.45, kL = 1.0, kR = 1.0, sL = 0.3, sR = 0.3, heat = 1 }),
			K(w, { y = -0.6, z = -0.5, lean = 1.02, head = -0.5, aR = 1.42, oR = 0.12, eR = 0, aL = 1.42, oL = 0.12, eL = 0, lL = 0.75, lR = -0.55, sL = 0.42, sR = 0.42, heat = 1 }),
			K(w + 0.12, { y = -0.6, z = -0.5, lean = 1.1, head = -0.52, aR = 1.34, oR = 0.12, eR = 0, aL = 1.34, oL = 0.12, eL = 0, lL = 0.75, lR = -0.55, sL = 0.42, sR = 0.42, heat = 1 }),
		} do
			table.insert(keys, k)
		end
		for i = 1, 9 do
			local t = w + i * S.PulseGap
			table.insert(keys, K(t - 0.06, { y = -0.56, z = -0.5, lean = 1.04, head = -0.42, aR = 1.4, oR = 0.14, eR = 0.05, aL = 1.4, oL = 0.14, eL = 0.05, lL = 0.75, lR = -0.55, sL = 0.42, sR = 0.42, heat = 0.8 }))
			table.insert(keys, K(t + 0.06, { y = -0.6, z = -0.5, lean = 1.12, head = -0.36, tw = (i % 2 * 2 - 1) * 0.05, aR = 1.32, oR = 0.12, eR = 0, aL = 1.32, oL = 0.12, eL = 0, lL = 0.75, lR = -0.55, sL = 0.42, sR = 0.42, heat = 1 }))
		end
		for _, k in {
			-- последний: ещё раз двумя кулаками
			K(e - 0.1, { y = -0.3, z = -0.4, lean = 0.55, head = -0.2, aR = 2.3, oR = 0.2, eR = 0.8, aL = 2.3, oL = 0.2, eL = 0.8, lL = 0.7, lR = -0.55, sL = 0.42, sR = 0.42, heat = 1 }),
			K(e + 0.02, { y = -0.6, z = -0.55, lean = 1.12, head = -0.5, aR = 1.34, oR = 0.1, eR = 0, aL = 1.34, oL = 0.1, eL = 0, lL = 0.75, lR = -0.55, sL = 0.42, sR = 0.42, heat = 1 }),
			K(e + 0.4, { y = -0.58, z = -0.5, lean = 1.02, head = -0.3, aR = 1.4, oR = 0.12, eR = 0.05, aL = 1.4, oL = 0.12, eL = 0.05, lL = 0.7, lR = -0.5, sL = 0.42, sR = 0.42, heat = 0.8 }),
			K(e + 0.9, { y = -0.1, lean = -0.08, head = 0.08, aR = 1.0, oR = 0.5, eR = 0.5, aL = 0.3, oL = 0.5, eL = 0.8, sL = 0.3, sR = 0.3, lL = 0.15, lR = -0.15, heat = 0.6 }),
			K(e + 1.3, { y = -0.1, tw = -0.12, sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75, heat = 0.3 }),
		} do
			table.insert(keys, k)
		end
		return keys
	end

	-- tsunami: воткнул бисенто, взялся за шубу, порвал её, скрестил кулаки и сжал, удар в обе стороны. Руки в стороны, пока идут волны,
	-- перед столкновением медленно сводит кулаки
	function DANCES.tsunami(w)
		local tear, hit, crash = w + S.TsuTear, w + S.TsuPunch, w + S.TsuHit
		local keys = {
			free = crash + 0.6,
			plant = { w, crash + 1.7 },
			K(0, { sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75 }),
			K(w * 0.55, { y = 0.05, lean = -0.1, head = -0.12, aR = 1.2, oR = 0.5, eR = 0.9, aL = 0.1, oL = 0.35, eL = 0.5, sL = 0.26, sR = 0.26, heat = 0.5 }),
			K(w - 0.14, { y = 0.14, lean = -0.18, tw = -0.2, head = 0.05, aR = 2.2, oR = 0.35, eR = 0.7, aL = 0.4, oL = 0.4, eL = 0.8, sL = 0.3, sR = 0.3, heat = 0.7 }),
			K(w, { y = -0.38, lean = 0.28, tw = -0.28, head = -0.15, aR = 1.0, oR = 0.45, eR = 0.3, aL = 0.3, oL = 0.45, eL = 0.8, sL = 0.34, sR = 0.34, lL = 0.2, lR = -0.2, heat = 1 }),
			K(w + 0.35, { y = -0.1, lean = 0, head = -0.2, aR = 0.95, oR = 0.45, eR = 0.35, aL = 0.15, oL = 0.35, eL = 0.5, sL = 0.3, sR = 0.3, heat = 0.6 }),
			-- взялся за отвороты
			K(tear - 0.55, { y = -0.16, lean = 0.1, head = -0.32, aR = 0.75, oR = 0.2, eR = 2.1, iR = 0.95, aL = 0.75, oL = 0.2, eL = 2.1, iL = 0.95, sL = 0.32, sR = 0.32, heat = 0.6 }),
			K(tear - 0.12, { y = -0.32, lean = 0.26, head = -0.4, aR = 0.85, oR = 0.12, eR = 2.2, iR = 1.15, aL = 0.85, oL = 0.12, eL = 2.2, iL = 1.15, sL = 0.36, sR = 0.36, heat = 0.8 }),
			-- рывок в стороны, грудь вперёд, рёв
			K(tear + 0.07, { y = 0.12, lean = -0.42, head = 0.42, aR = 0.35, oR = 1.75, eR = 0.5, aL = 0.35, oL = 1.75, eL = 0.5, sL = 0.42, sR = 0.42, lL = 0.1, lR = -0.1, heat = 1 }),
			K(tear + 0.65, { y = 0.06, lean = -0.36, head = 0.38, aR = 0.25, oR = 1.55, eR = 0.7, aL = 0.25, oL = 1.55, eL = 0.7, sL = 0.42, sR = 0.42, lL = 0.1, lR = -0.1, heat = 1 }),
			-- кулаки перед грудью, накрест, сжимает
			K(tear + 1.0, { y = -0.4, lean = 0.3, head = -0.3, aR = 1.0, oR = 0.1, eR = 1.75, iR = 0.9, aL = 1.0, oL = 0.1, eL = 1.75, iL = 0.9, sL = 0.44, sR = 0.44, heat = 1 }),
		}
		for i = 1, 5 do
			local j = (i % 2 * 2 - 1) * 0.06
			table.insert(keys, K(tear + 1.0 + (hit - 0.2 - tear - 1.0) * i / 5, { y = -0.44 - 0.02 * i, lean = 0.34 + 0.02 * i, head = -0.32 + 0.03 * i, tw = j, aR = 1.02 + j, oR = 0.06, eR = 1.85 + 0.03 * i, iR = 1.0, aL = 1.02 - j, oL = 0.06, eL = 1.85 + 0.03 * i, iL = 1.0, sL = 0.46, sR = 0.46, heat = 1 }))
		end
		for _, k in {
			-- оба кулака в стороны
			K(hit, { y = -0.36, lean = -0.12, head = 0.06, aR = 0.05, oR = 1.62, eR = 0, aL = 0.05, oL = 1.62, eL = 0, sL = 0.48, sR = 0.48, heat = 1 }),
			K(hit + 0.1, { y = -0.4, lean = -0.18, head = 0.08, aR = 0.02, oR = 1.68, eR = 0, aL = 0.02, oL = 1.68, eL = 0, sL = 0.5, sR = 0.5, heat = 1 }),
			K(hit + 0.8, { y = -0.36, lean = -0.12, head = 0.04, aR = 0.05, oR = 1.6, eR = 0.05, aL = 0.05, oL = 1.6, eL = 0.05, sL = 0.48, sR = 0.48, heat = 1 }),
			-- волны растут: медленно поднимает руки
			K(crash - 0.9, { y = -0.05, lean = -0.24, head = 0.2, aR = 0.9, oR = 1.5, eR = 0.35, aL = 0.9, oL = 1.5, eL = 0.35, sL = 0.4, sR = 0.4, heat = 1 }),
			K(crash - 0.22, { y = 0.02, lean = -0.3, head = 0.22, aR = 1.3, oR = 1.25, eR = 0.4, aL = 1.3, oL = 1.25, eL = 0.4, sL = 0.4, sR = 0.4, heat = 1 }),
			-- хлопок кулаками: волны сошлись
			K(crash, { y = -0.4, lean = 0.3, head = -0.2, aR = 1.45, oR = -0.2, eR = 0.5, iR = 0.8, aL = 1.45, oL = -0.2, eL = 0.5, iL = 0.8, sL = 0.44, sR = 0.44, heat = 1 }),
			K(crash + 0.7, { y = -0.36, lean = 0.22, head = -0.15, aR = 1.35, oR = -0.12, eR = 0.6, iR = 0.8, aL = 1.35, oL = -0.12, eL = 0.6, iL = 0.8, sL = 0.44, sR = 0.44, heat = 1 }),
			K(crash + 1.5, { y = -0.05, lean = -0.1, head = 0.02, aR = 0.9, oR = 0.5, eR = 0.5, aL = 0.05, oL = 0.45, eL = 0.4, sL = 0.3, sR = 0.3, heat = 0.7 }),
			K(crash + 2.2, { y = -0.1, tw = -0.12, sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75, heat = 0.3 }),
		} do
			table.insert(keys, k)
		end
		return keys
	end
end
