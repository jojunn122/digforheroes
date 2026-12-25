-- HODREK, Faultline Titan: тело, бисенто и позы. Подключается из Rig (там же общие помощники).
-- Модель «Морской император»: белый капитанский плащ, бандана с якорем, белые усы и борода, кушак, шрамы. Настоящая сетка лежит в HodrekMesh
-- (исходник в assets/models/sea_emperor), собирает и надевает её MeshBody. Пока она не готова или выключена, тело складывается из обычных деталей (simple).
-- Чем отличается от других моделей: у него гнутся локти и колени (суставы fore, shin, foot), а ступни сами стоят на земле.
-- Бисенто живёт отдельно от рук (сустав bis): её держат, втыкают в землю или крутят над головой.
-- Плащ (суставы coat*) снимается: в катсцене герой его рвёт. Низ плаща и пустые рукава качаются сами.
return function(Rig, tools)
	local add, K, DANCES, S = tools.add, tools.K, tools.DANCES, tools.Shapes
	local CF, V, ANG, rad = CFrame.new, Vector3.new, CFrame.Angles, math.rad
	local PI, TAU = math.pi, math.pi * 2
	local M = Enum.Material
	local METAL, CLOTH, LEATHER, NEON, WOOD = { mat = M.Metal }, { mat = M.Fabric }, { mat = M.Leather }, M.Neon, { mat = M.Wood }
	local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
	-- скелет модели: где плечи, локти, колени, пята и кончик бисенто (в единицах модели)
	local B = require(script.Parent.HodrekMesh).build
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
		if Rig.meshReady(look) then
			self:wear(look.mesh)
		else
			simple(self, look)
		end
		self.dancerOn, self.titanOn, self.heat = true, true, 0
	end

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
		return CFrame.fromMatrix(a, x, y, x:Cross(y))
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
			-- носок впереди лодыжки: если он ушёл бы в землю, ступня выравнивается
			local ahead = root.LookVector
			for _ = 1, 6 do
				local toe = ahead - up * ahead:Dot(up)
				if foot.Y + (toe.Magnitude > 0.01 and toe.Unit.Y or 0) * 1.05 * s >= ground - 0.02 * s then
					break
				end
				up = up:Lerp(UP, 0.4).Unit
			end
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
			self:hang(name, torso, at, len, p0, p1, r0, r1, step, wind)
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
	-- MAELSTROM CROWN: крутит бисенто над головой, как винт. Угол даёт S.maelSpin, поза и эффект живут по нему же.
	-- Куда смотрит клинок при угле a: винт чуть наклонён, спереди ниже, поэтому со спины виден весь круг
	function Rig.rotor(a, dir)
		local out = ANG(0, a, 0) * dir
		local lift = -0.17 * out:Dot(dir) + 0.05 * math.sin(a * 0.31)
		return out * math.cos(lift) + UP * math.sin(lift)
	end
	function Rig:bisOrbit(o, t, dir)
		local s, J = self.scale, self.frames
		local u, e = t - o.w, o.e - o.w
		local hands = (J.gripR + J.gripL) / 2
		local a = S.maelSpin(u, o.n)
		local axis = Rig.rotor(a, dir)
		local edge = V(axis.Z, 0, -axis.X) -- режет по ходу
		local slide = 0.55 -- держит за середину древка
		local stop = e - S.MaelChop
		if u > stop then
			-- клинок остановился за спиной: идёт вверх через голову и рубит вниз перед собой
			local up = ss(stop, e - S.MaelCut, u)
			local cut = math.clamp((u - e) / S.MaelCut + 1, 0, 1)
			local low = -0.42 + 0.03 * math.exp(-math.max(0, u - e) * 9) * math.sin((u - e) * 70)
			local lift = math.pi - 0.17 - 0.95 * up
			lift += (low - lift) * cut * cut
			-- отпустил: клинок поднимается вместе с телом
			lift += (1.1 - lift) * ss(e + 0.45, e + 1.0, u)
			axis = dir * math.cos(lift) + UP * math.sin(lift)
			edge = edge:Lerp(dir * math.sin(lift) - UP * math.cos(lift), ss(stop, stop + 0.14, u))
			slide += (BUTT - 0.6 - slide) * ss(stop, e - 0.05, u) -- перехватил за конец
		end
		axis = axis.Unit
		edge -= axis * edge:Dot(axis)
		edge = edge.Magnitude > 0.05 and edge.Unit or V(axis.Z, 0, -axis.X).Unit
		return CFrame.fromMatrix(hands + axis * slide * s, axis:Cross(-edge), axis, -edge)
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
		local G = self.bare and self.G
		if G and G.fistR and G.fistL then
			-- скин в нашей позе: бисенто держится за его настоящие кисти
			J.gripR = (G.fistR * CF(0, -Rig.GRIP * s, 0)).Position
			J.gripL = (G.fistL * CF(0, -Rig.GRIP * s, 0)).Position
		elseif self.follow and self:acting() == 0 or not J.foreR then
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
			local pl, orb = keys.plant, keys.orbit
			if pl and t > pl[1] - 0.3 and t < pl[2] then
				-- поднял и с силой воткнул рядом с собой. Держится за землю, а не за руку
				if not d.spot then
					local at = (root * CF(1.75 * s, 0, -0.95 * s)).Position
					d.spot = CF(at.X, 0, at.Z) * face * ANG(0.04, 0.35, -0.05)
				end
				local lift = t < pl[1] and 2.1 * s * (1 - ((t - pl[1] + 0.3) / 0.3) ^ 3) * ss(pl[1] - 0.3, pl[1] - 0.18, t) or 0
				local ring = t > pl[1] and 0.05 * math.exp(-(t - pl[1]) * 5) * math.sin((t - pl[1]) * 46) or 0
				goal, mode = CF(0, ground + (BUTT - 0.42) * s + lift, 0) * d.spot * ANG(ring, 0, ring * 0.7), "plant"
			elseif orb and t > orb[1] and t < orb[2] then
				goal, mode = self:bisOrbit(orb, t, d.dir or flat), "orbit"
			end
		end
		-- из одного положения в другое переходит плавно
		if mode ~= self.bisMode then
			self.bisMode, self.bisK = mode, self.bisCf and 0 or 1
			self.bisFrom = self.bisCf and root:Inverse() * self.bisCf
		end
		if self.bisK < 1 then
			self.bisK = math.min(1, self.bisK + dt / (mode == "plant" and 0.12 or mode == "orbit" and 0.36 or 0.24))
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
	-- ПОЗА катсцены, остальные удары в Dances.luau. keys.free = когда позу можно прервать шагом, keys.legs = ноги ходят сами, keys.plant = { когда воткнул, когда забрал }, keys.spin = { с какого по какой момент крутит }. Время от нажатия, w: замах

	-- tsunami, тяжело и мощно, как великан (так просил владелец): тело проседает под своим весом, без пружинок. Одна длинная сцена.
	-- воткнул бисенто, тяжело вдохнул всей грудью, выдохнул паром из носа, раскинул и свёл кулаки, дрожит от натуги, со всей силы развёл руки: удар в обе стороны,
	-- медленно поднимает волны, отвёл руки, хлопок: волны столкнулись, держится под ударной волной, выпрямился и выдохнул
	function DANCES.tsunami(w)
		local breathe, out = w + S.TsuIn, w + S.TsuOut
		local brace, hit, rise, run, crash = w + S.TsuBrace, w + S.TsuPunch, w + S.TsuRise, w + S.TsuSweep, w + S.TsuHit
		-- обе руки одинаково
		local function both(t, o, a, side, bend, turn, legs)
			o.aR, o.aL, o.oR, o.oL, o.eR, o.eL, o.iR, o.iL, o.sR, o.sL = a, a, side, side, bend, bend, turn, turn, legs, legs
			return K(t, o)
		end
		local keys = {
			free = crash + 0.5,
			plant = { w, crash + 2.65 },
			K(0, { sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75 }),
			K(w * 0.42, { y = -0.42, lean = 0.2, tw = 0.12, head = -0.2, aR = 0.7, oR = 0.5, eR = 1.2, aL = 0.3, oL = 0.4, eL = 1, sL = 0.36, sR = 0.36, heat = 0.4 }),
			K(w - 0.13, { y = 0.08, lean = -0.24, tw = -0.2, head = 0.1, aR = 2.5, oR = 0.35, eR = 0.5, aL = 0.9, oL = 0.7, eL = 0.5, sL = 0.24, sR = 0.24, heat = 0.7 }),
			K(w, { y = -0.5, lean = 0.36, tw = -0.28, head = -0.2, aR = 1.0, oR = 0.45, eR = 0.3, aL = 0.3, oL = 0.7, eL = 0.8, sL = 0.42, sR = 0.42, lL = 0.2, lR = -0.2, heat = 0.8 }),
			-- вдох: плечи назад, грудь вперёд, голова вверх
			both(breathe, { y = -0.22, lean = 0.1, head = -0.14, heat = 0.4 }, 0.2, 0.36, 0.5, 0, 0.36),
			both(out - 0.22, { y = 0.06, lean = -0.3, head = 0.2, heat = 0.5 }, -0.3, 0.5, 0.6, 0, 0.36),
			both(out - 0.03, { y = 0.09, lean = -0.34, head = 0.24, heat = 0.5 }, -0.36, 0.54, 0.66, 0, 0.36),
			-- выдох: голова вниз, плечи опали
			both(out + 0.2, { y = -0.16, lean = 0.14, head = -0.2, heat = 0.6 }, 0.12, 0.42, 0.4, 0, 0.38),
			both(out + 0.6, { y = -0.22, lean = 0.17, head = -0.24, heat = 0.6 }, 0.18, 0.4, 0.42, 0, 0.4),
			-- раскинул руки и свёл кулаки перед грудью
			both(brace - 0.16, { y = -0.14, lean = -0.1, head = -0.06, heat = 0.8 }, 0.6, 1.05, 0.9, 0.2, 0.44),
			both(brace, { y = -0.46, lean = 0.24, head = -0.18, heat = 1 }, 0.7, 0.12, 1.7, 0.85, 0.46),
		}
		for i = 1, 6 do
			-- дрожит от натуги и садится всё ниже
			local j = (i % 2 * 2 - 1) * (0.03 + 0.012 * i)
			table.insert(keys, K(brace + (hit - 0.14 - brace) * i / 6, { y = -0.48 - 0.03 * i, lean = 0.26 + 0.03 * i, head = -0.2, tw = j, aR = 0.7 + j, oR = 0.06 - 0.03 * i, eR = 1.8 + 0.03 * i, iR = 1.0, aL = 0.7 - j, oL = 0.06 - 0.03 * i, eL = 1.8 + 0.03 * i, iL = 1.0, sL = 0.47, sR = 0.47, heat = 1 }))
		end
		for _, k in {
			-- оба кулака в стороны
			both(hit, { y = -0.2, lean = -0.24, head = 0.1, heat = 1 }, 0.05, 1.72, 0, 0, 0.52),
			both(hit + 0.12, { y = -0.44, lean = -0.12, head = 0.04, heat = 1 }, 0.02, 1.5, 0.05, 0, 0.54),
			both(hit + 0.4, { y = -0.48, lean = -0.04, head = 0, heat = 1 }, 0.06, 1.4, 0.1, 0, 0.54),
			both(rise + 0.35, { y = -0.5, lean = 0.12, head = -0.1, heat = 1 }, 0.3, 0.95, 0.3, 0, 0.52),
			-- поднимает волны: руки идут снизу вверх медленно, будто тянет груз
			both(rise + 1.2, { y = -0.4, lean = 0.02, head = -0.06, heat = 1 }, 0.38, 1.3, 0.35, 0, 0.5),
			both(rise + 2, { y = -0.22, lean = -0.12, head = 0, heat = 1 }, 0.46, 1.8, 0.3, 0, 0.46),
			both(run - 0.05, { y = -0.06, lean = -0.24, head = 0.05, heat = 1 }, 0.5, 2.2, 0.25, 0, 0.42),
			-- перед хлопком руки уходят назад
			both(run + 0.55, { y = -0.06, lean = -0.32, head = 0.04, heat = 1 }, 0.2, 2.0, 0.4, 0, 0.44),
			both(crash - 0.1, { y = 0.04, lean = -0.4, head = 0.05, heat = 1 }, 0.05, 1.95, 0.4, 0, 0.44),
			-- хлопок кулаками: волны столкнулись
			both(crash, { y = -0.44, lean = 0.34, head = -0.2, heat = 1 }, 1.45, -0.2, 0.5, 0.8, 0.5),
			both(crash + 0.16, { y = -0.3, lean = 0.16, head = -0.12, heat = 1 }, 1.3, -0.05, 0.7, 0.7, 0.48),
			-- пришла ударная волна: упёрся ногами и держится
			both(crash + 0.42, { y = -0.34, lean = 0.04, head = -0.1, heat = 1 }, 1.2, 0, 0.9, 0.7, 0.54),
			both(crash + 0.62, { y = -0.52, lean = 0.36, head = -0.26, heat = 1 }, 1.35, -0.1, 0.8, 0.75, 0.56),
			both(crash + 1.3, { y = -0.46, lean = 0.3, head = -0.2, heat = 1 }, 1.25, -0.02, 0.75, 0.7, 0.54),
			-- медленно выпрямился со вдохом, рука легла на бисенто, выдох
			K(crash + 2, { y = 0.02, lean = -0.2, head = 0.12, aR = 0.85, oR = 0.5, eR = 0.5, aL = -0.2, oL = 0.7, eL = 1.4, sL = 0.34, sR = 0.34, heat = 0.7 }),
			K(crash + 2.35, { y = -0.08, lean = 0.02, head = -0.12, aR = 0.8, oR = 0.52, eR = 0.52, aL = -0.15, oL = 0.7, eL = 1.45, sL = 0.32, sR = 0.32, heat = 0.6 }),
			K(crash + 2.95, { y = -0.08, tw = -0.12, sL = 0.26, sR = 0.26, aR = 0.42, oR = 0.62, eR = 0.75, aL = 0.1, oL = 0.42, eL = 0.75, heat = 0.3 }),
		} do
			table.insert(keys, k)
		end
		return keys
	end
end
