-- КОМАНДА: герои с телом из 15 частей (Bozzo, Tazo, Tilda, Rukko, Skarn). Подключается из Rig, общие помощники там же.
-- У них гнутся локти, кисти, колени и ступни, у каждого своя стойка, свой удар по блоку (ЛКМ) и свои позы скиллов.
-- Модель лежит в ИмяMesh (делает tools/model/model.py): там и сетка, и запасное тело из обычных деталей на тех же суставах.
-- В Heroes у героя: look.crew = "bozzo" (стиль движений) и look.mesh = "BozzoMesh".
--
-- ОРУЖИЕ. Рукоять всегда лежит в настоящей кисти (у скина игрока в его кисти), а куда смотрит клинок, говорит поза:
-- wpR, wyR, wrR: наклон вверх, поворот влево и крен клинка правой руки относительно героя, wpL, wyL, wrL: левой.
-- Кисть сама поворачивается за рукоятью. На скине без позы оружие просто продолжает кисть.
-- Ещё поля: fL, fR (носок ступни вниз), xL, xR (на сколько вытянулась резиновая рука, в единицах модели), jaw (меч в зубах).
return function(Rig, tools)
	local add, K, DANCES, S, chainStep = tools.add, tools.K, tools.DANCES, tools.Shapes, tools.chainStep
	local CF, V, ANG = CFrame.new, Vector3.new, CFrame.Angles
	local PI = math.pi
	local M = Enum.Material
	local UP = V(0, 1, 0)
	-- скелет, единицы модели: до локтя, до кисти, до середины хвата, бедро, голень, высота щиколотки. Те же суставы в tools/model/model.py
	local ELBOW, WRIST, GRIP, THIGH, SHIN, ANKLE = 0.7, 0.63, 0.35, 0.92, 0.76, 0.32
	Rig.GRIP = GRIP
	local FINISH = { matte = M.SmoothPlastic, metal = M.Metal, edge = M.Metal, scar = M.SmoothPlastic, eye = M.SmoothPlastic, gem = M.Neon }
	-- часть тела целиком: спрятать руку значит спрятать и предплечье, и кисть
	local LIMB = { armL = { "armL", "foreL", "fistL" }, armR = { "armR", "foreR", "fistR" }, legL = { "legL", "shinL", "footL" }, legR = { "legR", "shinR", "footR" } }
	Rig.LIMB = LIMB

	---------------------------------------------------------------------------
	-- ТЕЛО. Сетка или те же формы брусками, шарами и клиньями
	local function simple(self, data)
		self.lit = { scar = {}, eye = {}, gem = {} }
		self.steelEdge = {}
		for _, r in data.simple do
			local joint, finish, paint, form, sx, sy, sz, x, y, z = table.unpack(r, 1, 10)
			local at = r[11] and CF(x, y, z, table.unpack(r, 11, 19)) or CF(x, y, z)
			local two = data.paints[paint]
			local size = V(sx, sy, sz)
			if form == "cyl" then
				size, at = V(sy, sx, sz), at * ANG(0, 0, PI / 2) -- у цилиндра Roblox ось X, у нас стоит
			end
			local p = add(self, joint, size, at, Color3.fromHex(two[1]):Lerp(Color3.fromHex(two[2]), finish == "matte" and 0.12 or 0), {
				mat = FINISH[finish], shadow = size.Magnitude > 1 and form == "box", class = form == "wedge" and "WedgePart" or nil, shape = form == "cyl" and Enum.PartType.Cylinder or nil,
			})
			if form == "egg" then
				local m = Instance.new("SpecialMesh")
				m.MeshType = Enum.MeshType.Sphere
				m.Parent = p
			end
			if finish == "edge" then
				table.insert(self.steelEdge, p)
			elseif self.lit[finish] then
				table.insert(self.lit[finish], p)
			end
		end
	end

	-- кто какие вещи держит. state: что достал, nil = спокойная стойка. Список суставов, которые видны только в этом состоянии
	local ITEMS = {}
	local GRIPS = {} -- [кто][state]: какие руки держат оружие, "R", "L" или "LR"
	local AFTER = {} -- сколько секунд оружие остаётся в руке после ЛКМ
	local IDLE, WALK, JAB, STEP, MAKE = {}, {}, {}, {}, {}

	function Rig:crew(look)
		local data = require(script.Parent[look.mesh])
		if Rig.meshReady(look) then
			self:wear(look.mesh)
		else
			simple(self, data)
		end
		self.crewOn, self.dancerOn, self.heat = look.crew, true, 0
		self.follows, self.gear, self.chains = data.build.follow, {}, self.chains or {}
		for _, f in self.follows do
			self.gear[f.name] = f.gear
			-- поверх надели треуголку: своя шляпа не нужна
			if f.hat and look.hat then
				self:hide(f.name, true)
			end
		end
		self.at = {} -- суставы по именам: номера деталей
		for i, j in self.joints do
			self.at[j] = self.at[j] or {}
			table.insert(self.at[j], i)
		end
		if MAKE[look.crew] then
			MAKE[look.crew](self, look)
		end
		self:equip(nil, true)
	end

	-- достать или убрать оружие
	function Rig:equip(state, force)
		if state == self.held and not force then
			return
		end
		self.held = state
		local hands = (GRIPS[self.crewOn] or {})[state or "rest"] or ""
		self.grip = { L = hands:find("L") ~= nil, R = hands:find("R") ~= nil }
		for joint, when in ITEMS[self.crewOn] or {} do
			self:hide(joint, not when[state or "rest"])
		end
		if self.at.pick then
			self:hide("pick", state ~= nil and not (ITEMS[self.crewOn] or {}).free)
		end
	end

	-- след за клинком, посохом или ступнёй на время быстрого удара. a, b: концы следа на детали (в её размерах)
	local function streak(self, part, a, b, c1, c2, life)
		local t = Instance.new("Trail")
		local p, q = Instance.new("Attachment"), Instance.new("Attachment")
		p.Position, q.Position = a, b
		p.Parent, q.Parent = part, part
		t.Attachment0, t.Attachment1 = p, q
		t.Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2))
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 1) })
		t.Lifetime, t.LightEmission, t.FaceCamera, t.Enabled = life or 0.14, 0.7, false, false
		t.Parent = part
		return t
	end

	---------------------------------------------------------------------------
	-- СТОЙКА, ШАГ, БЫСТРЫЙ УДАР
	function Rig:crewIdle(ph)
		return IDLE[self.crewOn](self, ph)
	end
	-- бег: нога сгибается, пока летит вперёд, руки согнуты в локтях
	local function run(ph, sw)
		local c = math.cos(ph)
		return {
			y = math.abs(c) * 0.16 - 0.08, lean = 0.2, head = 0.06, tw = 0.16 * sw, lL = sw * 0.85 + 0.12, lR = -sw * 0.85 + 0.12, kL = 0.25 + 1.05 * math.max(0, c), kR = 0.25 + 1.05 * math.max(0, -c),
			aL = -sw * 0.85, aR = sw * 0.85, oL = 0.14, oR = 0.14, eL = 1.0 - sw * 0.35, eR = 1.0 + sw * 0.35, sL = 0.02, sR = 0.02,
		}
	end
	function Rig:crewWalk(ph, sw)
		local w = run(ph, sw)
		return WALK[self.crewOn] and WALK[self.crewOn](self, w, ph, sw) or w
	end

	-- ЛКМ: удар приходится на 0.07 с, дальше рука возвращается. Следующий удар начинается из любой точки прошлого
	function Rig:jabStart()
		self.jab = { t = 0, side = self.side, keys = JAB[self.crewOn](self, self.side), from = self.lastP }
		self.after = AFTER[self.crewOn] or 0
	end
	local BACK = 0.22
	function Rig:crewJab(dt, base)
		local j = self.jab
		self.after = math.max(0, (self.after or 0) - dt)
		if not j then
			return base
		end
		j.t += dt
		local stop = j.keys[#j.keys][1]
		local q = tools.sample(j.keys, math.min(j.t, stop))
		if j.t < 0.045 and j.from then
			q = tools.mix(j.from, q, j.t / 0.045)
		end
		if j.t >= stop + BACK then
			self.jab = nil
			return base
		end
		local k = math.clamp((j.t - stop) / BACK, 0, 1)
		q = tools.mix(q, base, k * k * (3 - 2 * k))
		-- ноги бегут дальше, если удар не ногой
		if not j.keys.kick then
			q = table.clone(q)
			for _, f in { "lL", "lR", "sL", "sR", "kL", "kR", "fL", "fR", "y", "z" } do
				local v = q[f] or 0
				q[f] = v + ((base[f] or 0) - v) * (self.walkW or 0)
			end
		end
		return q
	end

	local function ss(a, b, t)
		local x = math.clamp((t - a) / (b - a), 0, 1)
		return x * x * (3 - 2 * x)
	end

	---------------------------------------------------------------------------
	-- СУСТАВЫ. Зовётся из Rig:dancerStep, когда корпус, плечи и бёдра уже стоят. P: поза
	-- два звена, l1 и l2: из точки a достать до b, колено смотрит в pole
	local function reach(a, b, l1, l2, pole)
		local d = b - a
		local m = math.clamp(d.Magnitude, math.abs(l1 - l2) + 0.05, (l1 + l2) * 0.9995)
		local dir = d.Magnitude > 0.01 and d.Unit or V(0, -1, 0)
		local along = (m * m + l1 * l1 - l2 * l2) / (2 * m)
		local h = math.sqrt(math.max(0, l1 * l1 - along * along))
		local side = pole - dir * pole:Dot(dir)
		side = side.Magnitude > 0.01 and side.Unit or V(0, 0, -1)
		return a + dir * along + side * h, a + dir * m
	end
	local function boneAt(a, b, front)
		local y = (a - b).Unit
		local x = front:Cross(y)
		x = x.Magnitude > 0.01 and x.Unit or V(1, 0, 0)
		return CFrame.fromMatrix(a, x, y, x:Cross(y))
	end
	-- кисть в точке at держит рукоять: -Z кисти вдоль dir, остальное как у предплечья
	local function gripAt(at, dir, fore)
		local z = -dir
		local y = fore.UpVector - z * fore.UpVector:Dot(z)
		if y.Magnitude < 0.2 then
			y = -fore.LookVector - z * -fore.LookVector:Dot(z)
		end
		y = y.Unit
		return CFrame.fromMatrix(at, y:Cross(z), y, z)
	end
	-- куда смотрит оружие: в осях героя
	local function aim(root, p, y, r)
		return root.Rotation * ANG(0, y or 0, 0) * ANG(p or 0, 0, 0) * ANG(0, 0, r or 0)
	end

	function Rig:crewStep(dt, P)
		local s, J = self.scale, self.frames
		local root = J.root
		self.lastP, J.crew = P, true
		J.pelvis = root * CF(0, 2 * s, 0) * ANG(-(P.lean or 0) * 0.5, (P.tw or 0) * 0.4, 0) * CF(0, 0.95 * s, 0)
		-- НОГИ: сгибаются в колене, ступня не уходит под землю и лежит на ней ровно
		local ground = self.feetAt.Y
		for _, side in { "L", "R" } do
			local x = side == "L" and -1 or 1
			local leg = J["leg" .. side]
			local bend = math.max(0, P["k" .. side] or 0)
			local shin = leg * CF(0, -THIGH * s, 0) * ANG(-bend, 0, 0)
			local ankle = (shin * CF(0, -SHIN * s, 0)).Position
			local low = ground + ANKLE * s
			if ankle.Y < low then
				local knee
				knee, ankle = reach(leg.Position, V(ankle.X, low, ankle.Z), THIGH * s, SHIN * s, root.LookVector + root.RightVector * x * 0.2)
				leg = boneAt(leg.Position, knee, root.LookVector)
				shin = boneAt(knee, ankle, root.LookVector)
			end
			local flat = 1 - math.clamp((ankle.Y - low) / (0.4 * s), 0, 1)
			local up = shin.UpVector:Lerp(UP, flat)
			up = up.Magnitude > 0.1 and up.Unit or UP
			J["leg" .. side], J["shin" .. side] = leg, shin
			J["foot" .. side] = boneAt(ankle, ankle - up, (shin.LookVector * (1 - flat) + root.LookVector * flat + root.RightVector * x * 0.1)) * ANG(-(P["f" .. side] or 0), 0, 0)
		end
		-- РУКИ: локоть, кисть и то, что в ней
		J.armL *= ANG(0, -(P.iL or 0), 0)
		J.armR *= ANG(0, P.iR or 0, 0)
		for _, side in { "L", "R" } do
			local fore = J["arm" .. side] * CF(0, -ELBOW * s, 0) * ANG(math.max(0, P["e" .. side] or 0), 0, 0)
			J["fore" .. side] = fore
			local long = math.max(0, P["x" .. side] or 0)
			local wrist = fore * CF(0, -(WRIST + long) * s, 0)
			if self.grip[side] then
				local dir = aim(root, P["wp" .. side], P["wy" .. side], 0).LookVector
				wrist = gripAt(wrist.Position, dir, fore)
			end
			J["fist" .. side] = wrist * ANG(P["h" .. side] or 0, 0, 0)
			self:rubber(side, long)
		end
		-- G: где вещи на самом деле. У модели это её суставы, у скина игрока настоящие кисти, корпус и голова
		local G = J
		if self.bare and (self.reach or self.follow) then
			G = table.clone(J)
			local w = self.reach and (not self.follow and 1 or self.skinW or 0) or 0
			if w < 0.99 then
				self.follow(G)
			end
			if w > 0.01 then
				local A = self.reach(J, self.feetNow)
				for k, v in A do
					G[k] = w > 0.99 and v or G[k]:Lerp(v, w)
				end
			elseif self.holdArm then
				-- стоит и бежит обычной анимацией, а эта рука держит вещь по-нашему
				G["fist" .. self.holdArm] = self.reach(J, self.feetNow, true)["fist" .. self.holdArm]
			end
		end
		self.G = G
		local calm = self.bare and self.follow and self:acting() == 0
		for _, side in { "L", "R" } do
			local fist = G["fist" .. side]
			local grip = fist * CF(0, -GRIP * s, 0)
			if self.grip[side] and not (calm and self.holdArm ~= side) then
				grip = CF(grip.Position) * aim(root, P["wp" .. side], P["wy" .. side], P["wr" .. side])
			end
			J["hand" .. side] = grip
		end
		J.pick = G.fistR * CF(0, (1.45 - GRIP) * s, 0)
		STEP[self.crewOn](self, dt, P, G)
	end

	-- резиновая рука: предплечье вытягивается и чуть худеет. У скина вместо его руки видна растянутая того же цвета
	function Rig:rubber(side, long)
		local s, name = self.scale, "fore" .. side
		if (self["long" .. side] or 0) == long then
			return
		end
		local was = (self["long" .. side] or 0) > 0.02
		self["long" .. side] = long
		if self.bare then
			local on = long > 0.02
			if on ~= was then
				self:hide("arm" .. side, on)
				for _, i in self.at["rub" .. side] or {} do
					self.parts[i].Transparency = on and 0 or 1
				end
			end
			return
		end
		self.size0 = self.size0 or {}
		local k, thin = 1 + long / WRIST, 1 - 0.3 * math.min(1, long / 2)
		for _, i in self.at[name] do
			local p = self.parts[i]
			local o = self.size0[i]
			if not o then
				o = { p.Size, self.offsets[i] }
				self.size0[i] = o
			end
			p.Size = o[1] * V(thin, k, thin)
			self.offsets[i] = CF(o[2].Position * V(thin, k, thin)) * o[2].Rotation
		end
	end

	---------------------------------------------------------------------------
	-- BOZZO, Rubber Captain: весёлый, пружинит на носках, кулаки в бока. ЛКМ: рука вытягивается и щёлкает обратно
	IDLE.bozzo = function(self, ph)
		local b, sw = math.sin(ph * 1.1), math.sin(ph * 0.55)
		local P = {
			y = -0.05 + 0.035 * b, lean = -0.07 - 0.02 * b, head = 0.05 + 0.04 * sw, tw = 0.06 * sw, roll = 0.02 * sw,
			sL = 0.2, sR = 0.2, lL = 0.06, lR = -0.04, kL = 0.06, kR = 0.06,
			aL = -0.32, oL = 0.82 + 0.03 * b, eL = 1.75, iL = 1.15, aR = -0.32, oR = 0.82 + 0.03 * b, eR = 1.75, iR = 1.15,
		}
		if self.at.pick then
			-- в правой кирка: рука свободно внизу
			P.aR, P.oR, P.eR, P.iR = 0.1 + 0.03 * b, 0.24, 0.35, 0
		end
		return P
	end
	JAB.bozzo = function(_, side)
		-- бьёт то правой, то левой: плечо вперёд, рука выстреливает, вторая у груди
		local function pose(t, a, x, tw, e, o)
			local far, near = side > 0 and "R" or "L", side > 0 and "L" or "R"
			return K(t, { lean = 0.16 + 0.1 * math.abs(tw), head = 0.08, tw = tw * side, y = -0.12, sL = 0.2, sR = 0.2, ["l" .. near] = 0.42, ["l" .. far] = -0.4,
				["a" .. far] = a, ["o" .. far] = o, ["e" .. far] = e, ["x" .. far] = x, ["a" .. near] = 0.35, ["o" .. near] = 0.3, ["e" .. near] = 2.0, ["i" .. near] = 0.4 })
		end
		return {
			pose(0, 0.5, 0, -0.5, 1.9, 0.35), pose(0.07, 1.6, 2.5, 0.75, 0, -0.1), pose(0.11, 1.62, 2.7, 0.8, 0, -0.1), pose(0.19, 1.45, 0.5, 0.45, 0.35, 0), pose(0.24, 1.2, 0, 0.25, 0.9, 0.1),
		}
	end
	MAKE.bozzo = function(self)
		-- рука скина на время удара: брусок от плеча и кулак
		for _, side in { "L", "R" } do
			self.gear["rub" .. side] = true
			self.at["rub" .. side] = {}
			for k = 1, 2 do
				local p = add(self, "rub" .. side, k == 1 and V(0.7, 1, 0.7) or V(0.95, 0.95, 0.95), CF(), "F2C49A", { tr = 1 })
				table.insert(self.at["rub" .. side], #self.parts)
			end
		end
	end
	STEP.bozzo = function(self, _, _, G)
		local s, J = self.scale, self.frames
		for _, side in { "L", "R" } do
			J["rub" .. side] = J["fist" .. side]
			if self.bare and (self["long" .. side] or 0) > 0.02 then
				local a, b = self.at["rub" .. side][1], self.at["rub" .. side][2]
				local arm = self.parts[a]
				local from = (G["arm" .. side] or J["arm" .. side]).Position
				local to = J["fist" .. side].Position
				local len = (to - from).Magnitude
				arm.Size = V(0.62 * s, len, 0.62 * s)
				local c = self.tone and self.tone() or Color3.fromHex("F2C49A")
				arm.Color, self.parts[b].Color = c, c
				self.offsets[a] = J["fist" .. side]:Inverse() * boneAt(from, to, J.root.LookVector) * CF(0, -len / 2, 0)
				self.offsets[b] = CF(0, -0.3 * s, 0)
			end
		end
	end

	-- Twin Spring Cannon: обе руки уходят далеко за спину, корпус как рогатка, потом удар всем телом. Руки рисует Fx.stretch
	function DANCES.cannon(w)
		return {
			K(0, { sL = 0.2, sR = 0.2, aL = 0.4, aR = 0.4, eL = 1.2, eR = 1.2 }),
			K(w * 0.75, { y = -0.3, z = 0.35, lean = -0.32, head = 0.2, sL = 0.26, sR = 0.26, lL = 0.62, lR = -0.45, aL = -1.4, aR = -1.4, oL = 0.35, oR = 0.35 }),
			K(w, { y = -0.34, z = 0.3, lean = -0.3, head = 0.2, sL = 0.26, sR = 0.26, lL = 0.65, lR = -0.48, aL = -1.5, aR = -1.5, oL = 0.35, oR = 0.35 }),
			K(w + 0.1, { y = -0.42, z = -0.85, lean = 0.42, head = -0.2, sL = 0.22, sR = 0.26, lL = 0.95, lR = -0.85, aL = 1.75, aR = 1.75, oL = 0, oR = 0 }),
			K(w + 0.24, { y = -0.4, z = -0.8, lean = 0.38, head = -0.15, sL = 0.22, sR = 0.26, lL = 0.9, lR = -0.8, aL = 1.7, aR = 1.7, oL = 0, oR = 0 }),
			K(w + 0.42, { y = -0.15, z = -0.2, lean = -0.12, head = 0.05, sL = 0.2, sR = 0.2, lL = 0.3, lR = -0.25, aL = 1.2, aR = 1.2, oL = 0.2, oR = 0.2, eL = 0.8, eR = 0.8 }),
			K(w + 0.7, { y = -0.05, lean = -0.05, sL = 0.2, sR = 0.2, aL = 0.2, aR = 0.2, oL = 0.5, oR = 0.5, eL = 1.0, eR = 1.0 }),
			free = w + 0.45,
		}
	end
	-- Heel Quake: откинулся назад на левой ноге, руки в стороны держат равновесие, правая нога уходит в небо и падает
	function DANCES.stomp(w)
		return {
			K(0, { sL = 0.15, sR = 0.15, aL = 0.4, aR = 0.4, eL = 0.8, eR = 0.8 }),
			K(w * 0.5, { y = -0.2, lean = -0.3, head = 0.25, sL = 0.14, lL = 0.1, lR = 1.2, aL = 0.4, aR = 0.2, oL = 1.2, oR = 1.2, eL = 0.5, eR = 0.5 }),
			K(w, { y = -0.12, z = 0.2, lean = -0.55, head = 0.4, sL = 0.14, lL = 0.15, lR = 2.3, aL = 0.5, aR = 0.3, oL = 1.5, oR = 1.5, eL = 0.4, eR = 0.4 }),
			K(w + 0.1, { y = -0.5, z = -0.3, lean = 0.45, head = -0.2, sL = 0.25, sR = 0.1, lL = -0.5, lR = 0.9, aL = -0.7, aR = -0.7, oL = 0.7, oR = 0.7, eL = 0.4, eR = 0.4 }),
			K(w + 0.3, { y = -0.48, z = -0.3, lean = 0.4, head = -0.15, sL = 0.25, sR = 0.1, lL = -0.5, lR = 0.9, aL = -0.6, aR = -0.6, oL = 0.7, oR = 0.7, eL = 0.5, eR = 0.5 }),
			K(w + 0.42, { y = -0.2, lean = 0.1, sL = 0.2, sR = 0.2, lL = -0.2, lR = 0.4, aL = 0.1, aR = 0.1, oL = 0.5, oR = 0.5, eL = 0.8, eR = 0.8 }),
			K(w + 0.7, { y = -0.05, sL = 0.2, sR = 0.2, aL = 0.2, aR = 0.2, oL = 0.5, oR = 0.5, eL = 1.0, eR = 1.0 }),
			free = w + 0.45,
		}
	end
end
