-- HODREK, Faultline Titan: тело, бисенто и позы. Подключается из Rig (там же общие помощники).
-- Модель «Морской император»: белый капитанский плащ, бандана с якорем, белые усы и борода, кушак, шрамы. Настоящая сетка лежит в HodrekMesh
-- (исходник в assets/models/sea_emperor), собирает и надевает её MeshBody. Пока она не готова или выключена, тело складывается из обычных деталей (simple).
-- Чем отличается от других моделей: у него гнутся локти и колени (суставы fore, shin, foot), а ступни сами стоят на земле.
-- Бисенто живёт отдельно от рук (сустав bis): её держат, бьют ей, втыкают в землю или крутят над головой. Её сетка в BisentoMesh.
-- Плащ (суставы coat*) снимается: в катсцене герой его рвёт. Низ плаща и пустые рукава качаются сами.
return function(Rig, tools)
	local add, S = tools.add, tools.Shapes
	local CF, V, ANG, rad = CFrame.new, Vector3.new, CFrame.Angles, math.rad
	local PI, TAU = math.pi, math.pi * 2
	local M = Enum.Material
	local METAL, CLOTH, LEATHER, NEON, WOOD = { mat = M.Metal }, { mat = M.Fabric }, { mat = M.Leather }, M.Neon, { mat = M.Wood }
	local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
	-- скелет модели: где плечи, локти, колени, пята и кончик бисенто (в единицах модели)
	local B = require(script.Parent.HodrekMesh).build
	-- бисенто отдельной сеткой (tools/model/bisento.py), прежнее из HodrekMesh не надеваем
	local MeshKit = require(script.Parent.MeshKit)
	local Arm = require(script.Parent.BisentoMesh).build
	local BUTT, TIP = Arm.butt, Arm.tip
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
	end
	-- БИСЕНТО из обычных деталей: лакированное древко, шнур, золотая оправа, широкий изогнутый клинок. Профиль клинка тот же, что у сетки
	local function simpleBis(self)
		local j, edge = "bis", self.steelEdge
		local top = Arm.base - 0.6 -- гладкое древко до оправы клинка
		for k = 0, 1 do
			add(self, j, V(0.2, top + 2, 0.2), CF(0, top / 2 - 1, 0) * ANG(0, rad(45 * k), 0), "2A2033", { mat = M.Wood, shadow = k == 0 })
		end
		for _, y in { -1.62, -1.46, -0.56, 0.56, top - 0.54, top - 0.38 } do
			add(self, j, V(0.08, 0.38, 0.38), CF(0, y, 0) * ANG(0, 0, rad(90)), GOLD, { shape = CYL, mat = M.Metal })
		end
		egg(self, j, V(0.44, 0.38, 0.44), CF(0, -BUTT + 0.17, 0), GOLD, METAL)
		add(self, j, V(0.4, 0.38, 0.38), CF(0, Arm.base - 0.44, 0) * ANG(0, 0, rad(90)), GOLD, { shape = CYL, mat = M.Metal })
		add(self, j, V(0.56, 0.1, 1), CF(0, Arm.base - 0.22, 0), GOLD, { mat = M.Metal, shadow = true })
		add(self, j, V(0.27, 0.3, 0.58), CF(0, Arm.base - 0.04, 0), "C98F2C", METAL)
		local rows = Arm.blade
		for i = 1, #rows - 1 do
			local a, b = rows[i], rows[i + 1]
			-- сталь и дол тоже наклонены вдоль клинка: прямые бруски давали лесенку
			local steel = math.max(0.05, ((a[4] - a[3]) + (b[4] - b[3])) / 2)
			bar(self, j, V(0, a[1], (a[3] + a[4]) / 2), V(0, b[1], (b[3] + b[4]) / 2), 0.13, steel, "8FA3BA", { mat = M.Metal, shadow = true })
			if i > 1 and i < #rows - 2 then
				local function groove(r)
					return V(0, r[1], r[4] - (r[4] - r[2]) * 0.22)
				end
				bar(self, j, groove(a), groove(b), 0.14, 0.1, "3C4B5E", METAL)
			end
			-- закалённая кромка: полоса от границы закалки до лезвия, наклонена вместе с ним
			local p, q = V(0, a[1], (a[2] + a[3]) / 2), V(0, b[1], (b[2] + b[3]) / 2)
			table.insert(edge, bar(self, j, p, q, 0.07, math.max(0.05, ((a[3] - a[2]) + (b[3] - b[2])) / 2), "FFFFFF", METAL))
		end
	end

	function Rig:titan(look)
		-- lit: что разгорается от силы. Шрамы и глаза в покое обычные, камень на бисенто светится всегда
		self.lit, self.steelEdge, self.chains = { scar = {}, eye = {}, gem = {} }, {}, {}
		self.wide, self.high = B.shoulderX - 1.4, B.shoulderY - 0.6
		if Rig.meshReady(look) then
			self:wear(look.mesh, "bis")
		else
			simple(self, look)
		end
		if Rig.meshReady(look) and MeshKit.kits.BisentoMesh then
			self:wear("BisentoMesh")
		else
			simpleBis(self)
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
		self.lastP = P
		J.foreL = J.armL * CF(0, -upper * s, 0) * ANG(math.max(0, P.eL or 0), 0, 0)
		J.foreR = J.armR * CF(0, -upper * s, 0) * ANG(math.max(0, P.eR or 0), 0, 0)
		-- двуручный хват: левая рука сама ложится на древко (bl), на bd выше или ниже правой
		if (P.bl or 0) > 0.01 then
			local palm = self.bare and 0.75 or GRIP
			local pole = self:bisAim((J.foreR * CF(0, -palm * s, 0)).Position, P)
			local goal = (J.foreL * CF(0, -palm * s, 0)).Position:Lerp((pole * CF(0, (self.bisGrip + (P.bd or 0)) * s, 0)).Position, math.min(1, P.bl))
			local sh, l1, l2 = J.armL.Position, upper * s, palm * s
			local elbow, hand = reach(sh, goal, l1, l2, root.UpVector * -0.8 - root.RightVector * 0.7 + root.LookVector * -0.2)
			local y, f = (sh - elbow).Unit, (hand - elbow).Unit
			local z = y * f:Dot(y) - f
			if z.Magnitude > 0.03 then
				-- локоть гнётся вокруг оси X плеча: так его повторит и настоящая рука скина
				z = z.Unit
				P.eL = math.acos(math.clamp(-f:Dot(y), -1, 1))
				J.armL = CFrame.fromMatrix(sh, y:Cross(z), y, z)
				J.foreL = J.armL * CF(0, -upper * s, 0) * ANG(P.eL, 0, 0)
			end
		end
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
		-- keys.clip: запись из Blender поверх позы (Seismic Devastation). Таз у великана отдельным суставом не стоит, даём его записи сами
		J.pelvis = root * CF(0, 2.95 * s, 0)
		J.fistL, J.fistR = J.foreL * CF(0, -GRIP * s, 0), J.foreR * CF(0, -GRIP * s, 0)
		local clip = self:clipStep(dt, self.dancing, root)
		J.clip = clip ~= nil and clip.w > 0.5
		if self.puppet then
			self.puppet(J) -- тело целиком ведёт катсцена (client/QuakeScene)
		end
		if clip or self.puppet then
			root, torso = J.root, J.torso
			knees = { { J.shinL.Position, 0.48 }, { J.footL.Position, 0.92 }, { J.shinR.Position, 0.48 }, { J.footR.Position, 0.92 } }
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
	-- КАК ЛЕЖИТ БИСЕНТО В РУКЕ. hand: где правый кулак. bk = 0: стоит пятой на земле, на ходу лежит наискось. bk = 1: удар, клинок смотрит
	-- туда, куда велит поза: bp вверх (0 вперёд, PI/2 в небо), by влево, br вокруг древка (0 лезвием вниз, PI/2 лезвием влево), bs место хвата на древке
	function Rig:bisAim(hand, P)
		local s, walk = self.scale, self.walkW or 0
		local flat = self.frames.root.LookVector
		flat = V(flat.X, 0, flat.Z)
		flat = flat.Magnitude > 0.05 and flat.Unit or V(0, 0, -1)
		local face = CFrame.lookAt(Vector3.zero, flat)
		local low = math.clamp(BUTT * s - (hand.Y - self.feetAt.Y), -0.4 * s, 1.9 * s) * (1 - walk)
		local turn, grip = face * ANG(-0.05 - 0.95 * walk, 0, -0.06 - 0.12 * walk) * ANG(0, HOLD * (1 - walk), 0), -low / s
		local k = math.clamp(P.bk or 0, 0, 1)
		if k > 0 then
			local blow = face * ANG(0, P.by or 0, 0) * ANG((P.bp or 0) - PI / 2, 0, 0) * ANG(0, P.br or 0, 0)
			turn, grip = turn:Lerp(blow, k), grip + ((P.bs or 0) - grip) * k
		end
		self.bisGrip = grip
		return CF(hand) * turn * CF(0, -grip * s, 0)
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
		local P = J.bend or {}
		local goal, mode = self:bisAim(J.gripR, P), "hold"
		local two = math.clamp(P.bl or 0, 0, 1)
		if two > 0.5 and math.abs(P.bd or 0) > 0.4 then
			-- у скина руки другой длины: доворачиваем древко так, чтобы оно прошло через обе настоящие кисти
			local axis = (J.gripL - J.gripR) * math.sign(P.bd)
			if axis.Magnitude > 0.3 * s and axis.Unit:Dot(goal.UpVector) > 0.8 then
				local up = goal.UpVector:Lerp(axis.Unit, two * 0.7).Unit
				local z = goal.LookVector * -1
				z = (z - up * z:Dot(up)).Unit
				goal = CFrame.fromMatrix(J.gripR - up * self.bisGrip * s, up:Cross(z), up, z)
			end
		end
		if d then
			local keys, t = d.keys, d.t
			local pl, orb = keys.plant, keys.orbit
			if pl and t > pl[1] - 0.3 and t < pl[2] then
				-- поднял и с силой воткнул рядом с собой. Держится за землю, а не за руку
				if not d.spot then
					local off = pl[3] or V(1.75, 0, -0.95) -- третье число в plant: где воткнуть
					local at = (root * CF(off * s)).Position
					d.spot = CF(at.X, 0, at.Z) * face * ANG(0.04, 0.35, -0.05)
				end
				local lift = t < pl[1] and 2.1 * s * (1 - ((t - pl[1] + 0.3) / 0.3) ^ 3) * ss(pl[1] - 0.3, pl[1] - 0.18, t) or 0
				local ring = t > pl[1] and 0.05 * math.exp(-(t - pl[1]) * 5) * math.sin((t - pl[1]) * 46) or 0
				goal, mode = CF(0, ground + (BUTT - 0.42) * s + lift, 0) * d.spot * ANG(ring, 0, ring * 0.7), "plant"
			elseif orb and t > orb[1] and t < orb[2] then
				goal, mode = self:bisOrbit(orb, t, d.dir or flat), "orbit"
			end
		end
		-- keys.clip.staff: бисенто ведёт запись (World Splitter). У скина свои руки: древко проходит через его настоящие кулаки
		local clip = self.clip
		if clip and clip.keys.clip.staff and clip.palm and mode == "hold" then
			local pole = clip.palm * ANG(-PI / 2, 0, 0)
			if self.bare and J.gripR and J.gripL then
				local up = pole.UpVector
				local span = J.gripR - J.gripL
				local two = ss(0.13, 0.3, clip.t) * (1 - ss(1.46, 1.58, clip.t)) -- когда левая на древке
				if two > 0 and span.Magnitude > 0.3 * s and span.Unit:Dot(up) > 0.55 then
					up = up:Lerp(span.Unit, two).Unit
				end
				local back = -pole.LookVector
				back = (back - up * back:Dot(up)).Unit
				local hold = (J.fistR.Position - pole.Position):Dot(pole.UpVector)
				pole = CFrame.fromMatrix(J.gripR - up * hold, up:Cross(back), up, back)
			end
			goal = goal:Lerp(pole, clip.w)
			self.bisK = clip.t > 0.12 and 1 or self.bisK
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

	-- точка на бисенто: f 0 = у гарды, 1 = кончик, середина ширины клинка
	function Rig:bisMid(f)
		local rows = Arm.blade
		local x = 1 + math.clamp(f, 0, 1) * (#rows - 1)
		local i = math.min(math.floor(x), #rows - 1)
		local a, b, u = rows[i], rows[i + 1], x - i
		return self.frames.bis * CF(0, (a[1] + (b[1] - a[1]) * u) * self.scale, ((a[2] + a[4]) * (1 - u) + (b[2] + b[4]) * u) / 2 * self.scale)
	end
	-- древко от рук до гарды и клинок двумя кусками, верхом к пяте: по их граням бегут трещины силы (Sky)
	function Rig:bisParts()
		local rows, s, bis = Arm.blade, self.scale, self.frames.bis
		if not bis then
			return {}
		end
		local base = Arm.base
		local out = { { cf = bis * CF(0, (base + 0.2) / 2 * s, 0) * ANG(PI, 0, 0), s = V(0.1, (base - 0.2) / 2, 0.1) * s } }
		local mid = math.ceil(#rows * 0.55)
		for _, q in { { 1, mid }, { mid, #rows - 1 } } do
			local a, b = rows[q[1]], rows[q[2]]
			local p1, p2 = V(0, a[1], (a[2] + a[4]) / 2), V(0, b[1], (b[2] + b[4]) / 2)
			local d = p1 - p2
			local cf = CFrame.fromMatrix((p1 + p2) / 2, V(1, 0, 0), d.Unit)
			table.insert(out, { cf = bis * CF(cf.Position * s) * cf.Rotation, s = V(0.09, d.Magnitude / 2, ((a[4] - a[2]) + (b[4] - b[2])) / 4) * s })
		end
		return out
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
	-- ЛКМ: рубит блоки бисенто, двумя руками. Три удара по очереди: справа налево, обратно с разворота, сверху вниз
	function Rig:titanJab()
		local K = tools.K
		self.combo = (self.combo or 0) % 3 + 1
		local n = self.combo
		local function pose(t, ease, o)
			o.bk, o.bl, o.heat = 1, o.bl or 1, o.heat or 0.5
			o.bs, o.bd = o.bs or self.bare and -0.35 or 0.15, o.bd or self.bare and -1.1 or -1.4
			return K(t, o, ease)
		end
		if n == 1 then
			return {
				anime = true, chain = "arm", tool = "bis", hit = 0.07, hits = { { 0.07, 0.07, 1 } }, slash = { { 0.07, 1 } }, steps = { { 0.06, "L", 0.9 } },
				pose(0, nil, { y = -0.12, lean = 0.02, tw = -0.85, head = -0.05, aR = 0.75, oR = 0.95, eR = 0.9, sL = 0.26, sR = 0.28, lL = 0.3, lR = -0.3, bp = 0.5, by = -1.95, br = 1.1 }),
				pose(0.07, "snap", { y = -0.36, z = -0.35, lean = 0.42, tw = 0.35, head = -0.1, aR = 1.2, oR = 0.1, eR = 0.2, sL = 0.26, sR = 0.3, lL = 0.62, lR = -0.6, bp = -0.3, by = 0, br = 1.2 }),
				pose(0.15, "out", { y = -0.36, z = -0.35, lean = 0.46, tw = 0.95, head = -0.1, aR = 1.0, oR = -0.45, eR = 0.35, sL = 0.26, sR = 0.3, lL = 0.62, lR = -0.6, bp = -0.24, by = 1.0, br = 1.4 }),
				pose(0.27, "slow", { y = -0.2, z = -0.15, lean = 0.22, tw = 0.8, aR = 0.95, oR = -0.35, eR = 0.75, sL = 0.26, sR = 0.28, lL = 0.4, lR = -0.4, bp = 0, by = 1.2, br = 1.5, heat = 0.3 }),
			}
		elseif n == 2 then
			return {
				anime = true, chain = "arm", tool = "bis", hit = 0.07, hits = { { 0.07, 0.07, 1 } }, slash = { { 0.07, 1 } }, steps = { { 0.06, "R", 0.9 } },
				pose(0, nil, { y = -0.16, lean = 0.1, tw = 0.9, head = -0.05, aR = 1.0, oR = -0.45, eR = 0.7, sL = 0.28, sR = 0.26, lL = -0.3, lR = 0.3, bp = 0.25, by = 1.3, br = -1.3 }),
				pose(0.07, "snap", { y = -0.34, z = -0.35, lean = 0.36, tw = -0.1, head = -0.1, aR = 1.2, oR = 0.2, eR = 0.15, sL = 0.3, sR = 0.26, lL = -0.6, lR = 0.62, bp = -0.3, by = -0.1, br = -1.4 }),
				pose(0.15, "out", { y = -0.34, z = -0.35, lean = 0.34, tw = -0.8, head = -0.1, aR = 0.95, oR = 0.95, eR = 0.2, aL = -0.35, oL = 0.7, eL = 0.5, bl = 0, sL = 0.3, sR = 0.26, lL = -0.6, lR = 0.62, bp = -0.05, by = -1.75, br = -1.5 }),
				pose(0.27, "slow", { y = -0.2, z = -0.15, lean = 0.16, tw = -0.7, aR = 0.8, oR = 0.85, eR = 0.6, aL = 0.1, oL = 0.6, eL = 0.8, bl = 0, sL = 0.28, sR = 0.26, lL = -0.4, lR = 0.4, bp = 0.25, by = -1.95, br = -1.5, heat = 0.3 }),
			}
		end
		return {
			anime = true, chain = "arm", tool = "bis", hit = 0.07, hits = { { 0.07, 0.09, 1.7 } }, slash = { { 0.07, 1.25 } }, cam = { { 0.07, 1.6 } }, steps = { { 0.06, "R", 1.8 } },
			pose(0, nil, { y = 0.12, lean = -0.28, tw = -0.45, head = 0.12, aR = 2.5, oR = 0.2, eR = 0.7, sL = 0.24, sR = 0.26, lL = 0.3, lR = -0.25, kL = 0.3, bp = 1.95, by = -0.15, br = 0 }),
			pose(0.07, "snap", { y = -0.5, z = -0.5, lean = 0.72, tw = 0.25, head = -0.05, aR = 1.05, oR = -0.1, eR = 0.1, sL = 0.28, sR = 0.3, lL = 0.8, lR = -0.75, bp = -0.36, by = 0.05, br = 0 }),
			pose(0.16, "hold", { y = -0.54, z = -0.52, lean = 0.78, tw = 0.28, head = -0.05, aR = 1.0, oR = -0.1, eR = 0.1, sL = 0.28, sR = 0.3, lL = 0.82, lR = -0.77, bp = -0.38, by = 0.05, br = 0 }),
			pose(0.3, "slow", { y = -0.24, z = -0.2, lean = 0.3, tw = 0.1, aR = 0.95, oR = 0.1, eR = 0.6, sL = 0.26, sR = 0.28, lL = 0.45, lR = -0.45, bp = 0.1, by = 0, br = 0, heat = 0.3 }),
		}
	end

	---------------------------------------------------------------------------
	-- Позы всех его скиллов, и ульты тоже, в Dances.luau. keys.plant = { когда воткнул, когда забрал }: бисенто стоит в земле
end
