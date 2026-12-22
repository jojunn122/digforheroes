-- HODREK, Faultline Titan: тело, бисенто и позы. Подключается из Rig (там же общие помощники).
-- Чем отличается от других моделей: у него гнутся локти и колени (суставы fore и shin), а ступни сами стоят на земле.
-- Бисенто живёт отдельно от рук (сустав bis): её держат, втыкают в землю или крутят над головой.
-- Шуба (суставы coat*) снимается: в катсцене герой её рвёт.
return function(Rig, tools)
	local add, chainStep, K, DANCES, S = tools.add, tools.chainStep, tools.K, tools.DANCES, tools.Shapes
	local CF, V, ANG, rad = CFrame.new, Vector3.new, CFrame.Angles, math.rad
	local PI, TAU = math.pi, math.pi * 2
	local M = Enum.Material
	local METAL, CLOTH, LEATHER, NEON, WOOD = { mat = M.Metal }, { mat = M.Fabric }, { mat = M.Leather }, M.Neon, { mat = M.Wood }
	local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
	-- длина древка от середины вниз и вверх, где у клинка начало (в единицах модели)
	local BUTT, TOP = 3.15, 2.55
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
	-- БИСЕНТО: чёрное древко в латунных кольцах, обмотка, ворот в виде волны, широкий изогнутый клинок с шипом сзади, кисть.
	-- Сустав bis: середина древка, вверх по Y клинок, лезвие смотрит в -Z
	local function bisento(self, look)
		local j, black, brass = "bis", "15181D", look.acc
		-- древко гранёное: два бруска под углом
		for k = 0, 1 do
			add(self, j, V(0.21, BUTT + TOP, 0.21), CF(0, (TOP - BUTT) / 2, 0) * ANG(0, rad(45 * k), 0), k == 0 and black or "20252C", { mat = M.Wood, shadow = k == 0 })
		end
		for _, y in { -2.75, -1.7, -0.95, 0.95, 1.75, 2.35 } do
			add(self, j, V(0.13, 0.33, 0.33), CF(0, y, 0) * ANG(0, 0, PI / 2), brass, { shape = CYL, mat = M.Metal })
		end
		-- обмотка хвата крест-накрест
		for k = 0, 7 do
			add(self, j, V(0.3, 0.09, 0.3), CF(0, -0.8 + k * 0.23, 0) * ANG(rad(k % 2 * 40 - 20), 0, rad(k % 2 * 24 - 12)), k % 2 == 0 and "0E6B72" or "128B91", CLOTH)
		end
		-- пята: железный конус
		add(self, j, V(0.36, 0.34, 0.36), CF(0, -BUTT + 0.12, 0), "4A525A", METAL)
		add(self, j, V(0.24, 0.3, 0.24), CF(0, -BUTT - 0.12, 0) * ANG(0, rad(45), 0), "7C868E", METAL)
		-- ворот: латунные завитки волны, из них растёт клинок
		add(self, j, V(0.42, 0.5, 0.62), CF(0, TOP + 0.02, -0.02), brass, { mat = M.Metal, shadow = true })
		for k = 0, 4 do
			local a = rad(-40 + k * 55)
			add(self, j, V(0.46, 0.3, 0.14), CF(0, TOP + 0.12, 0.02) * ANG(a, 0, 0) * CF(0, 0.42, 0) * ANG(rad(50), 0, 0), k % 2 == 0 and "E0B95C" or brass, METAL)
		end
		for _, x in { -0.24, 0.24 } do
			egg(self, j, V(0.12, 0.24, 0.24), CF(x, TOP + 0.02, -0.02), "2FE3D6", { mat = NEON })
		end
		-- клинок: спинка (back) и лезвие (edge) заданы кривыми, между ними куски стали
		local N, L = 11, 3.35
		local function back(f)
			return 0.3 - 0.12 * math.sin(f * PI) + 0.62 * f ^ 2.4
		end
		local function edge(f)
			-- у ворота узко, к середине живот, дальше уходит к кончику
			return -0.3 - 0.86 * math.sin(math.min(1, f * 1.18) * PI * 0.62) ^ 1.5 + 2.08 * math.max(0, f - 0.5) ^ 1.62
		end
		local y0 = TOP + 0.22
		self.steelEdge = {}
		for i = 1, N do
			local f0, f1 = (i - 1) / N, i / N
			local f = (f0 + f1) / 2
			local a, b = edge(f), back(f)
			add(self, j, V(0.13, L / N * 1.12, math.max(0.06, b - a - 0.06)), CF(0, y0 + L * f, (a + b) / 2), i % 2 == 0 and "AEBDC6" or "B8C6CE", { mat = M.Metal, shadow = true })
			-- тёмная впадина вдоль спинки
			if f < 0.8 then
				add(self, j, V(0.15, L / N * 1.1, 0.12), CF(0, y0 + L * f, b - 0.24), "6E7F8A", METAL)
			end
			bar(self, j, V(0, y0 + L * f0, back(f0)), V(0, y0 + L * f1, back(f1)), 0.18, 0.12, "57656F", METAL)
			-- заточка: светлая полоса, в скиллах горит
			table.insert(self.steelEdge, bar(self, j, V(0, y0 + L * f0, edge(f0)), V(0, y0 + L * f1, math.min(edge(f1), back(f1))), 0.09, 0.15, "EAF4F7", METAL))
		end
		-- кончик
		add(self, j, V(0.1, 0.42, 0.3), CF(0, y0 + L + 0.1, back(1) - 0.03) * ANG(rad(24), 0, 0), "DCE8ED", { class = "WedgePart", mat = M.Metal })
		-- шип на спинке: как плавник
		for k = 0, 2 do
			add(self, j, V(0.13, 0.62 - k * 0.12, 0.5 - k * 0.09), CF(0, y0 + 0.75 + k * 0.24, 0.42 + k * 0.16) * ANG(rad(-28 - k * 16), 0, 0) * ANG(0, PI, 0), k == 1 and "9FB0BA" or "8C9DA8", { class = "WedgePart", mat = M.Metal })
		end
		-- гравировка: линия сейсмографа на обеих сторонах
		local prev
		for k = 0, 9 do
			local f = 0.1 + k * 0.066
			local mid = (edge(f) + back(f)) / 2 + 0.02 + (k % 2 == 0 and 0.16 or -0.16) * (k % 3 == 0 and 1.2 or 0.6)
			local p = V(0, y0 + L * f, mid)
			if prev then
				local q = bar(self, j, prev, p, 0.16, 0.045, "2FE3D6", { mat = NEON })
				table.insert(self.glows, q)
			end
			prev = p
		end
		-- кисть под воротом
		for k = -1, 1 do
			add(self, "tassel", V(0.1, 0.72, 0.1), CF(k * 0.07, -0.42, 0) * ANG(0, 0, rad(k * 9)), k == 0 and "17A8A6" or "0E6B72", CLOTH)
		end
		egg(self, "tassel", V(0.2, 0.2, 0.2), CF(0, -0.06, 0), brass, METAL)
	end

	---------------------------------------------------------------------------
	-- ТЕЛО
	function Rig:titan(look)
		local skin, dark, light, acc, hc = look.skin, "93603F", "CC8F66", look.acc, look.hc
		local coat, coat2, fur, bone = look.top, "0C2A31", "E6DAC0", "E8DEC4"
		self.glows, self.wide = {}, self.scale and 0.36 or 0
		local function glow(joint, size, at)
			local p = add(self, joint, size, at, "2FE3D6", { mat = NEON })
			table.insert(self.glows, p)
			return p
		end
		-- НОГИ: штаны, обмотка под коленом, окованные сапоги
		for _, side in { { "L", -1 }, { "R", 1 } } do
			local th, sh, x = "leg" .. side[1], "shin" .. side[1], side[2]
			add(self, th, V(1.0, 1.02, 1.06), CF(x * 0.05, -0.42, 0), look.bot, { shadow = true, mat = M.Fabric })
			egg(self, th, V(1.16, 1.25, 1.24), CF(x * 0.08, -0.42, -0.04), look.bot, CLOTH)
			egg(self, sh, V(0.98, 0.62, 1.02), CF(x * 0.03, -0.03, -0.05), "1D2127", CLOTH)
			add(self, sh, V(0.88, 0.66, 0.92), CF(x * 0.03, -0.42, 0), "3A2A1E", { shadow = true, mat = M.Leather })
			egg(self, sh, V(1.04, 0.86, 1.1), CF(x * 0.03, -0.38, 0.06), "432F20", LEATHER)
			for k, y in { -0.16, -0.36, -0.56 } do
				add(self, sh, V(1.0, 0.09, 1.04), CF(x * 0.03, y, 0) * ANG(0, 0, rad(k % 2 * 10 - 5)), "C9BC9C", CLOTH)
			end
			add(self, sh, V(1.0, 0.3, 1.5), CF(x * 0.03, -0.83, -0.2), "2C2018", LEATHER)
			add(self, sh, V(1.04, 0.24, 0.46), CF(x * 0.03, -0.82, -0.78), "5A646C", METAL)
			add(self, sh, V(1.06, 0.1, 1.54), CF(x * 0.03, -0.96, -0.2), "17120E")
			for _, z in { -0.62, -0.92 } do
				add(self, sh, V(0.1, 0.1, 0.1), CF(x * 0.03 + 0.34, -0.7, z), acc, METAL)
				add(self, sh, V(0.1, 0.1, 0.1), CF(x * 0.03 - 0.34, -0.7, z), acc, METAL)
			end
		end
		-- ТОРС: таз, живот кубиками, бочка рёбер, грудь, широчайшие, трапеции
		add(self, "torso", V(1.95, 0.55, 1.12), CF(0, -0.86, 0), look.bot, { shadow = true, mat = M.Fabric })
		add(self, "torso", V(1.72, 0.95, 0.98), CF(0, -0.32, 0), skin, { shadow = true })
		for _, x in { -1, 1 } do
			egg(self, "torso", V(0.78, 1.25, 1.06), CF(x * 0.68, -0.28, 0.02), skin)
			egg(self, "torso", V(1.5, 1.7, 1.46), CF(x * 0.62, 0.42, 0.04), skin, { shadow = true })
			egg(self, "torso", V(1.34, 0.98, 0.72), CF(x * 0.6, 0.56, -0.46) * ANG(0, 0, rad(x * -7)), light)
			egg(self, "torso", V(1.12, 0.12, 0.26), CF(x * 0.6, 0.12, -0.66) * ANG(0, 0, rad(x * 9)), dark)
			egg(self, "torso", V(0.9, 1.3, 0.5), CF(x * 0.62, 0.3, 0.6), dark)
			egg(self, "torso", V(1.25, 0.72, 0.95), CF(x * 0.55, 1.0, 0.08) * ANG(0, 0, rad(x * -24)), skin)
			-- косые мышцы: три насечки
			for k = 0, 2 do
				egg(self, "torso", V(0.42, 0.13, 0.3), CF(x * (0.93 - k * 0.05), 0.02 - k * 0.2, -0.4) * ANG(0, rad(x * -30), rad(x * 24)), light)
			end
			for k = 0, 2 do
				egg(self, "torso", V(0.56 - k * 0.03, 0.34, 0.28), CF(x * 0.27, -0.06 - k * 0.3, -0.47), light)
			end
		end
		add(self, "torso", V(1.5, 1.2, 1.1), CF(0, 0.45, 0), skin)
		add(self, "torso", V(0.05, 0.86, 0.05), CF(0, 0.5, -0.72), dark)
		add(self, "torso", V(0.05, 0.9, 0.05), CF(0, -0.36, -0.58), dark)
		add(self, "torso", V(1.0, 0.6, 0.95), CF(0, 1.16, 0.02), skin)
		-- старые шрамы
		for _, o in { { 0.72, 0.72, 34, 0.62 }, { 0.5, 0.38, -20, 0.5 }, { -0.42, -0.36, 48, 0.55 } } do
			add(self, "torso", V(0.07, o[4], 0.05), CF(o[1], o[2], -0.83 + (o[2] < 0 and 0.18 or 0)) * ANG(0, 0, rad(o[3])), "E9BD9A")
		end
		-- татуировка: запись землетрясения через всю грудь. В скиллах разгорается
		local pts = { V(-1.12, 0.8, -0.6), V(-0.92, 0.72, -0.72), V(-0.8, 0.98, -0.72), V(-0.62, 0.36, -0.84), V(-0.44, 1.06, -0.76), V(-0.26, 0.2, -0.78), V(-0.08, 0.84, -0.77), V(0.06, 0.56, -0.77), V(0.2, 0.7, -0.78) }
		for i = 1, #pts - 1 do
			table.insert(self.glows, bar(self, "torso", pts[i], pts[i + 1], 0.06, 0.05, "2FE3D6", { mat = NEON }))
		end
		-- на спине: большой знак разлома (виден, когда шуба порвана)
		for k = 0, 9 do
			local y0, y1 = 1.0 - k * 0.19, 0.81 - k * 0.19
			local w = 0.3 * math.sin((k + 0.5) / 10 * PI)
			for _, x in { -1, 1 } do
				table.insert(self.glows, bar(self, "torso", V(x * (k % 2 == 0 and 0.08 or w + 0.2), y0, 0.88), V(x * (k % 2 == 0 and w + 0.2 or 0.08), y1, 0.88), 0.07, 0.05, "2FE3D6", { mat = NEON }))
			end
		end
		-- ПОЯС: широкая кожа, латунная пряжка-спираль, якорная цепь
		add(self, "torso", V(2.12, 0.42, 1.26), CF(0, -0.74, 0), "4A3020", { shadow = true, mat = M.Leather })
		for _, y in { -0.55, -0.93 } do
			add(self, "torso", V(2.16, 0.07, 1.3), CF(0, y, 0), acc, METAL)
		end
		add(self, "torso", V(0.14, 0.7, 0.7), CF(0, -0.74, -0.66) * ANG(0, rad(90), 0), acc, { shape = CYL, mat = M.Metal })
		for k = 0, 8 do
			local a, r = k * 0.72, 0.26 - k * 0.024
			add(self, "torso", V(0.15, 0.07, 0.06), CF(math.cos(a) * r, -0.74 + math.sin(a) * r, -0.75) * ANG(0, 0, a + PI / 2), "FFE3A0", METAL)
		end
		for k = 0, 5 do
			add(self, "torso", V(0.1, 0.26, 0.18), CF(-0.4 - k * 0.14, -1.0 - 0.3 * math.sin(k / 5 * PI), -0.68 + k * 0.03) * ANG(0, rad(k * 90), rad(k * 24 - 60)), "6A737B", METAL)
		end
		-- РУКИ: дельта, бицепс, трицепс, предплечье, кулак с пальцами
		for _, side in { { "L", -1 }, { "R", 1 } } do
			local up, fo, x = "arm" .. side[1], "fore" .. side[1], side[2]
			egg(self, up, V(1.36, 1.3, 1.4), CF(x * 0.02, 0.1, 0), skin, { shadow = true })
			add(self, up, V(0.7, 0.9, 0.74), CF(0, -0.4, 0), skin)
			egg(self, up, V(1.0, 1.02, 0.92), CF(0, -0.4, -0.16), light)
			egg(self, up, V(0.94, 1.0, 0.8), CF(0, -0.36, 0.22), dark)
			egg(self, up, V(0.1, 0.62, 0.36), CF(x * 0.47, -0.32, -0.02), dark)
			egg(self, fo, V(0.86, 0.5, 0.9), CF(0, 0.02, 0), skin)
			egg(self, fo, V(1.04, 1.12, 1.06), CF(0, -0.34, -0.02), skin, { shadow = true })
			egg(self, fo, V(0.74, 0.8, 0.5), CF(x * 0.12, -0.3, -0.34), light)
			if x < 0 then
				-- левая рука бьёт по воздуху: линия сейсмографа обвивает предплечье
				for k = 0, 6 do
					local a = k * 0.9
					table.insert(self.glows, glow(fo, V(0.07, 0.3, 0.05), CF(0, -0.62 + k * 0.1, 0) * ANG(0, a, 0) * CF(0, 0, -0.53) * ANG(0, 0, rad(k % 2 * 80 - 40))))
				end
				add(self, fo, V(0.84, 0.2, 0.86), CF(0, -0.8, 0), "C9BC9C", CLOTH)
			else
				-- правая: латунный наруч
				add(self, fo, V(0.98, 0.46, 1.0), CF(0, -0.62, 0), acc, METAL)
				for _, y in { -0.4, -0.84 } do
					add(self, fo, V(1.03, 0.08, 1.05), CF(0, y, 0), "8A6426", METAL)
				end
				egg(self, fo, V(0.34, 0.34, 0.12), CF(0, -0.62, -0.52), "2FE3D6", { mat = NEON })
			end
			-- кулак
			add(self, fo, V(0.82, 0.62, 0.86), CF(0, -1.12, 0), light, { shadow = true })
			for k = 0, 3 do
				egg(self, fo, V(0.27, 0.34, 0.34), CF(-0.31 + k * 0.205, -1.4, -0.3), skin)
				add(self, fo, V(0.18, 0.4, 0.2), CF(-0.31 + k * 0.205, -1.2, -0.46), skin)
			end
			add(self, fo, V(0.24, 0.46, 0.26), CF(-x * 0.42, -1.1, -0.3) * ANG(rad(24), 0, rad(x * 14)), skin)
		end
		-- ГОЛОВА: тяжёлая челюсть, скулы, глубокие глаза, седая грива, обруч из китовой кости
		add(self, "head", V(1.36, 1.3, 1.3), CF(0, 0.02, 0.02), skin, { shadow = true })
		add(self, "head", V(1.22, 0.5, 1.2), CF(0, -0.55, -0.06), skin)
		add(self, "head", V(1.42, 0.26, 0.4), CF(0, 0.32, -0.56), dark)
		egg(self, "head", V(0.36, 0.46, 0.44), CF(0, -0.16, -0.74), light)
		self.eyes = {}
		for _, x in { -1, 1 } do
			egg(self, "head", V(0.46, 0.34, 0.3), CF(x * 0.44, -0.2, -0.6), light)
			add(self, "head", V(0.4, 0.22, 0.06), CF(x * 0.34, 0.08, -0.65), "1B1512")
			table.insert(self.eyes, add(self, "head", V(0.26, 0.13, 0.07), CF(x * 0.33, 0.07, -0.67), "2FE3D6", { mat = NEON }))
			add(self, "head", V(0.56, 0.19, 0.24), CF(x * 0.36, 0.25, -0.72) * ANG(0, 0, rad(x * 15)), hc)
			add(self, "head", V(0.16, 0.4, 0.3), CF(x * 0.73, -0.06, 0.05), skin)
			-- бакенбарды в бороду
			egg(self, "head", V(0.4, 0.95, 0.72), CF(x * 0.64, -0.36, -0.22), hc)
			-- усы: толстые, вниз, переходят в косы
			egg(self, "head", V(0.72, 0.3, 0.36), CF(x * 0.28, -0.4, -0.76) * ANG(0, 0, rad(x * -24)), "A9B4BA")
			egg(self, "head", V(0.32, 0.62, 0.34), CF(x * 0.56, -0.7, -0.68) * ANG(0, 0, rad(x * 6)), hc)
		end
		add(self, "head", V(0.06, 0.62, 0.05), CF(-0.42, 0.1, -0.79) * ANG(0, 0, rad(-14)), "EFC5A3")
		egg(self, "head", V(1.3, 0.9, 0.72), CF(0, -0.82, -0.46), hc, { shadow = true })
		egg(self, "head", V(0.94, 0.95, 0.6), CF(0, -1.12, -0.52), "A9B4BA")
		-- грива назад прядями
		egg(self, "head", V(1.56, 0.85, 1.62), CF(0, 0.52, 0.1), hc, { shadow = true })
		for k = -2, 2 do
			egg(self, "head", V(0.42, 0.36, 1.5), CF(k * 0.31, 0.84 - math.abs(k) * 0.1, 0.14) * ANG(rad(-14), rad(k * -5), 0), k % 2 == 0 and "B4BEC4" or hc)
			egg(self, "head", V(0.46, 1.35, 0.42), CF(k * 0.33, -0.05 - math.abs(k) * 0.05, 0.74) * ANG(rad(12), 0, rad(k * 5)), k % 2 == 0 and hc or "7C878E")
		end
		-- обруч: дуга из кости и пять зубов
		add(self, "head", V(1.5, 0.16, 1.46), CF(0, 0.47, -0.02), bone)
		for k = -2, 2 do
			local h = 0.62 - math.abs(k) * 0.12
			add(self, "head", V(0.2, h, 0.26), CF(k * 0.31, 0.5 + h / 2, -0.7 + math.abs(k) * 0.07) * ANG(rad(-10), 0, rad(-k * 9)), k % 2 == 0 and "F6F0DE" or bone, { class = "WedgePart" })
		end
		egg(self, "head", V(0.2, 0.2, 0.12), CF(0, 0.47, -0.77), "2FE3D6", { mat = NEON })
		-- ШУБА: распахнута, меховой ворот, костяные наплечники, рваные рукава
		add(self, "coat", V(2.75, 1.95, 0.2), CF(0, 0.12, 0.98), coat, { shadow = true, mat = M.Fabric })
		add(self, "coat", V(2.55, 0.12, 0.22), CF(0, -0.84, 0.99), acc, CLOTH)
		for _, x in { -1, 1 } do
			add(self, "coat", V(0.2, 1.9, 1.55), CF(x * 1.38, 0.1, 0.18) * ANG(0, 0, rad(x * 3)), coat, { shadow = true, mat = M.Fabric })
			add(self, "coat", V(0.46, 1.8, 0.16), CF(x * 1.2, 0.04, -0.68) * ANG(0, rad(x * -22), rad(x * 5)), coat2, CLOTH)
			add(self, "coat", V(0.07, 1.8, 0.18), CF(x * 0.98, 0.04, -0.76) * ANG(0, rad(x * -22), rad(x * 5)), acc, CLOTH)
			for k = 0, 2 do
				add(self, "coat", V(0.13, 0.26, 0.1), CF(x * 1.2, 0.5 - k * 0.45, -0.8) * ANG(0, 0, rad(x * 20)), bone)
			end
			-- мех: от груди через плечо на спину
			for k = 0, 5 do
				local f = k / 5
				local s = 0.62 + 0.16 * math.sin(f * PI)
				egg(self, "coat", V(s, s * 0.8, s * 1.05), CF(x * (0.98 - 0.12 * f), 0.72 + 0.52 * math.sin(f * PI * 0.7), -0.74 + 1.62 * f) * ANG(rad(k * 40), rad(k * 25), 0), k % 2 == 0 and fur or "D2C3A2", CLOTH)
			end
		end
		for k = -1, 1 do
			egg(self, "coat", V(0.85, 0.66, 0.66), CF(k * 0.55, 1.16, 0.9), k == 0 and fur or "D2C3A2", CLOTH)
		end
		for _, side in { { "L", -1 }, { "R", 1 } } do
			local j, x = "coat" .. side[1], side[2]
			egg(self, j, V(1.62, 1.32, 1.62), CF(x * 0.05, 0.12, 0), coat, { shadow = true, mat = M.Fabric })
			for k = 0, 5 do
				local a = k / 6 * TAU
				add(self, j, V(0.5, 0.5, 0.16), CF(x * 0.05, -0.42, 0) * ANG(0, a, 0) * CF(0, 0, -0.62) * ANG(rad(6), 0, rad(180 + k % 2 * 24 - 12)), k % 2 == 0 and coat or coat2, { class = "WedgePart", mat = M.Fabric })
			end
			-- наплечник: три костяные пластины, как рёбра кита
			for k = 0, 2 do
				add(self, j, V(1.32 - k * 0.16, 0.17, 0.44), CF(x * (0.16 + k * 0.17), 0.66 - k * 0.2, (k - 1) * 0.06) * ANG(0, 0, rad(-x * (14 + k * 19))), k == 1 and "D8CCAC" or bone, { shadow = k == 0 })
				egg(self, j, V(0.13, 0.13, 0.13), CF(x * (0.16 + k * 0.17) + x * 0.45, 0.6 - k * 0.27, -0.22), acc, METAL)
			end
		end
		-- ЦЕПОЧКИ: две косы бороды с кольцами, хвост гривы, три полы шубы
		self.chains = {}
		for _, side in { { "L", -1 }, { "R", 1 } } do
			local c = { n = 6, len = 0.3, damp = 0.86, grav = 40, joints = {}, p = {}, o = {}, x = side[2] }
			for i = 1, 5 do
				local j = "hodB" .. side[1] .. i
				c.joints[i] = j
				local w = 0.42 - i * 0.035
				egg(self, j, V(w, w, 0.44), CF(), i % 2 == 0 and "B4BEC4" or hc)
				if i == 2 or i == 4 then
					add(self, j, V(w + 0.05, w + 0.05, 0.1), CF(0, 0, 0.12), acc, METAL)
				end
			end
			egg(self, "hodB" .. side[1] .. "5", V(0.2, 0.2, 0.3), CF(0, 0, -0.24), "6E7980")
			self.chains["beard" .. side[1]] = c
		end
		local cols = { { "A", -0.84, 0.86 }, { "B", 0, 1.0 }, { "C", 0.84, 0.86 } }
		for _, o in cols do
			local c = { n = 5, len = 0.52, damp = 0.88, grav = 30, joints = {}, p = {}, o = {}, x = o[2] }
			for i = 1, 4 do
				local j = "coatT" .. o[1] .. i
				c.joints[i] = j
				add(self, j, V(o[3] + i * 0.05, 0.13, 0.58), CF(), i % 2 == 0 and coat or "164650", { shadow = i == 1, mat = M.Fabric })
				if i == 4 then
					add(self, j, V(o[3] + 0.24, 0.16, 0.1), CF(0, 0, -0.24), acc, CLOTH)
					for k = -1, 1 do
						add(self, j, V(0.24, 0.12, 0.34), CF(k * 0.31, 0, -0.4) * ANG(0, 0, 0), k == 0 and coat2 or coat, { class = "WedgePart", mat = M.Fabric })
					end
				end
			end
			self.chains["tail" .. o[1]] = c
		end
		bisento(self, look)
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
			aL = -sw * 0.7, eL = 0.7, oL = 0.28, aR = 0.5 + sw * 0.12, oR = 0.42, eR = 1.35, sL = 0.08, sR = 0.08,
		}
	end

	-- два звена: из точки a достать до b. l: длина звена, pole: куда смотрит колено
	local function reach(a, b, l, pole)
		local d = b - a
		local m = math.clamp(d.Magnitude, 0.05, 2 * l * 0.999)
		local dir = d.Magnitude > 0.01 and d.Unit or V(0, -1, 0)
		local h = math.sqrt(math.max(0, l * l - m * m / 4))
		local side = pole - dir * pole:Dot(dir)
		side = side.Magnitude > 0.01 and side.Unit or V(0, 0, -1)
		return a + dir * (m / 2) + side * h, a + dir * m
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
		J.foreL = J.armL * CF(0, -0.82 * s, 0) * ANG(math.max(0, P.eL or 0), 0, 0)
		J.foreR = J.armR * CF(0, -0.82 * s, 0) * ANG(math.max(0, P.eR or 0), 0, 0)
		-- ступни не уходят под землю: колени гнутся сами
		local ground = self.feetAt.Y
		for _, side in { "L", "R" } do
			local leg, back = J["leg" .. side], P[side == "L" and "kL" or "kR"] or 0
			local hip = leg.Position
			local foot = (leg * CF(0, -2 * s, 0)).Position
			if foot.Y < ground then
				foot = V(foot.X, ground, foot.Z)
			end
			if back > 0.02 then
				-- нога поджата: ступня ближе к тазу и назад
				foot = foot:Lerp(hip, math.min(0.45, back * 0.3)) - root.LookVector * back * 0.45 * s
			end
			local knee, ankle = reach(hip, foot, s, root.LookVector + root.RightVector * (side == "L" and -0.25 or 0.25))
			if not self.bare then
				J["leg" .. side] = boneAt(hip, knee, root.LookVector)
			end
			J["shin" .. side] = boneAt(knee, ankle, root.LookVector)
			if back <= 0.02 and ankle.Y < ground + 0.3 * s then
				-- подошва ровно на земле: голень наклонена, а сапог стоит
				J["shin" .. side] = boneAt(knee, ankle, root.LookVector)
			end
		end
		J.coat, J.coatL, J.coatR = torso, J.armL, J.armR
		-- свет татуировки, глаз и гравировки
		local goal = math.max(P.heat or 0, self.heatGoal or 0, 0.12)
		self.heat += (goal - self.heat) * math.min(1, dt * 7)
		local cold, hot = Color3.fromHex("0F6F70"), Color3.fromHex("DFFFFA")
		for i, p in self.glows do
			p.Color = cold:Lerp(hot, math.clamp(0.25 + 0.75 * self.heat + 0.13 * math.sin(ph * 2.2 - i * 0.55), 0, 1))
		end
		for _, p in self.eyes do
			p.Color = cold:Lerp(hot, math.clamp(0.45 + 0.6 * self.heat, 0, 1))
		end
		local on = self.heat > 0.55
		if on ~= self.edgeOn then
			self.edgeOn = on
			for _, p in self.steelEdge do
				p.Color, p.Material = Color3.fromHex(on and "C9FFF8" or "EAF4F7"), on and NEON or M.Metal
			end
		end
		-- борода и полы шубы
		local wind = self.gust or 0
		local function front(p)
			local r = torso:PointToObjectSpace(p)
			if r.Z > -0.86 * s and r.Y < 1.2 * s and r.Y > -1.2 * s and math.abs(r.X) < 1.2 * s then
				return torso * V(r.X, r.Y, -0.86 * s)
			end
			return p
		end
		local function behind(p)
			local r = root:PointToObjectSpace(p)
			if r.Z < 0.72 * s and r.Y < 2.4 * s and math.abs(r.X) < 1.6 * s then
				p = root * V(r.X, r.Y, 0.72 * s)
			end
			return p.Y < ground + 0.1 * s and V(p.X, ground + 0.1 * s, p.Z) or p
		end
		local C = self.chains
		local step = math.min(dt, 1 / 30)
		for _, v in {
			{ C.beardL, J.head * CF(-0.3 * s, -1.2 * s, -0.66 * s), front, torso.LookVector },
			{ C.beardR, J.head * CF(0.3 * s, -1.2 * s, -0.66 * s), front, torso.LookVector },
			{ C.tailA, torso * CF(-0.9 * s, -0.8 * s, 1.0 * s), behind, torso.LookVector },
			{ C.tailB, torso * CF(0, -0.8 * s, 1.04 * s), behind, torso.LookVector },
			{ C.tailC, torso * CF(0.9 * s, -0.8 * s, 1.0 * s), behind, torso.LookVector },
		} do
			local c = v[1]
			if wind > 0.01 and c.p[2] and dt > 0 then
				-- порыв от удара: всё поднимается и бьётся
				for i = 2, c.n do
					local w = V(math.noise(ph * 3, i, c.x) * 0.7, 1.1 + 0.6 * math.noise(ph * 4, c.x, i), 0) + torso.LookVector * (v[3] == front and 0.7 or -1.1)
					c.o[i] -= w * wind * s * step * 2.4
				end
			end
			local pts = chainStep(c, v[2].Position, step, c.len * s, v[3])
			for i, j in c.joints do
				local a, b = pts[i], pts[i + 1]
				local up = v[4]
				if math.abs((b - a).Unit:Dot(up)) > 0.97 then
					up = torso.UpVector
				end
				J[j] = CFrame.lookAt((a + b) / 2, b, up)
			end
		end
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
			J.gripR = (J.foreR * CF(0, -(self.bare and 0.75 or 1.12) * s, 0)).Position
			J.gripL = (J.foreL * CF(0, -(self.bare and 0.75 or 1.12) * s, 0)).Position
		end
		-- в руке: стоит пятой на земле, на ходу лежит наискось
		local walk = self.walkW or 0
		local hand = J.gripR
		local low = math.clamp(BUTT * s - (hand.Y - ground), -0.4 * s, 1.9 * s) * (1 - walk)
		local hold = CF(hand) * face * ANG(-0.05 - 0.95 * walk, 0, -0.06 - 0.12 * walk) * CF(0, low, 0)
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
		-- кисть всегда свисает вниз и отстаёт
		local knot = (goal * CF(0, (TOP - 0.35) * s, 0.2 * s)).Position
		self.tail = self.tail and self.tail:Lerp(knot - UP * s, math.min(1, dt * 9)) or knot - UP * s
		local dn = (knot - self.tail)
		dn = dn.Magnitude > 0.05 and dn.Unit or UP
		J.tassel = CFrame.fromMatrix(knot, dn:Cross(math.abs(dn.Z) > 0.9 and V(1, 0, 0) or V(0, 0, 1)).Unit, dn)
		J.pick = self.foreL and J.foreL * CF(0, 0.3 * s, 0) or J.armL
	end
	-- концы клинка: за ними тянется след
	function Rig:bisTip(f)
		return self.frames.bis and self.frames.bis * CF(0, (TOP + 0.3 + 3.2 * (f or 1)) * self.scale, -0.2 * self.scale)
	end

	-- шуба: порвать (вернёт куски, чтобы они разлетелись), показать на скине игрока, надеть обратно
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
