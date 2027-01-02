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
	local Clip = require(script.Parent.AzureClip) -- записанные удары: keys.clip
	local add, K, DANCES, S, chainStep = tools.add, tools.K, tools.DANCES, tools.Shapes, tools.chainStep
	local CF, V, ANG = CFrame.new, Vector3.new, CFrame.Angles
	local PI, TAU = math.pi, math.pi * 2
	local M = Enum.Material
	local UP = V(0, 1, 0)
	-- скелет, единицы модели: до локтя, до кисти, до середины хвата, бедро, голень, высота щиколотки. Те же суставы в tools/model/model.py
	local ELBOW, WRIST, GRIP, THIGH, SHIN, ANKLE = 0.7, 0.63, 0.35, 0.92, 0.76, 0.32
	Rig.GRIP = GRIP
	-- меч в ножнах: сколько между ладонями, когда он закрыт, от левой ладони до устья ножен, насколько кисть скина толще
	local SHUT, MOUTH, THICK = 0.93, 0.42, 0.2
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
	local AFTER = {} -- { сколько секунд оружие остаётся в руке после ЛКМ, state }
	local IDLE, WALK, JAB, STEP, MAKE = {}, {}, {}, {}, {}

	function Rig:crew(look)
		local data = require(script.Parent[look.mesh])
		if Rig.meshReady(look) then
			self:wear(look.mesh)
		else
			simple(self, data)
		end
		self.crewOn, self.dancerOn, self.heat = look.crew, true, 0
		self.follows, self.gear, self.chains, self.fits = data.build.follow, {}, self.chains or {}, {}
		for _, f in self.follows do
			self.gear[f.name] = f.gear
			if f.fit then
				table.insert(self.fits, f.name)
			end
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

	-- силуэт для теней и огненных двойников: по бруску на часть тела (рамка сетки с волосами и поясом была бы толще героя)
	local SHAPE = {
		head = { V(1.3, 1.35, 1.3), V(0, 0, 0) }, torso = { V(2.05, 1.6, 1.05), V(0, 0.15, 0) }, pelvis = { V(1.85, 0.6, 1), V(0, -0.8, 0) },
		arm = { V(0.7, 1.05, 0.72), V(0, -0.18, 0) }, fore = { V(0.66, 0.66, 0.68), V(0, -0.32, 0) }, fist = { V(0.64, 0.62, 0.52), V(0, -0.3, 0) },
		leg = { V(0.9, 1.05, 0.92), V(0, -0.45, 0) }, shin = { V(0.72, 0.9, 0.74), V(0, -0.4, 0) }, foot = { V(0.8, 0.36, 1.24), V(0, -0.14, -0.17) },
	}
	function Rig:crewBody()
		local s, J, out = self.scale, self.frames, {}
		for name, o in SHAPE do
			for _, side in J[name] and { "" } or { "L", "R" } do
				if J[name .. side] then
					table.insert(out, { Size = o[1] * s, CFrame = J[name .. side] * CF(o[2] * s) })
				end
			end
		end
		return out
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

	-- клинки: self.blades[рука][1], вдоль -Z. По ним Fx пускает следы и красит сталь
	local function blades(self, list)
		self.blades = {}
		local steel = {}
		for _, p in self.steelEdge do
			steel[p] = true
		end
		for hand, joint in list do
			for _, i in self.at[joint] do
				if steel[self.parts[i]] then
					self.blades[hand] = { self.parts[i] }
				end
			end
		end
	end
	-- след за клинком, посохом или ступнёй на время быстрого удара. a, b: концы следа на детали (в её размерах)
	local function streak(self, part, a, b, c1, c2, life)
		local t = Instance.new("Trail")
		local p, q = Instance.new("Attachment"), Instance.new("Attachment")
		p.CFrame, q.CFrame = CF(a), CF(b)
		p.Parent, q.Parent = part, part
		t.Attachment0, t.Attachment1 = p, q
		t.Color = ColorSequence.new(Color3.fromHex(c1), Color3.fromHex(c2))
		t.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(1, 1) })
		t.WidthScale = NumberSequence.new(1, 0)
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
		self.jab = { t = 0, side = self.side, keys = (JAB[self.crewOn] or self.titanJab)(self, self.side), from = self.lastP }
		self.after = AFTER[self.crewOn] and AFTER[self.crewOn][1] or 0
	end
	local BACK = 0.22
	function Rig:crewJab(dt, base)
		local j = self.jab
		self.after = math.max(0, (self.after or 0) - dt)
		if not j then
			return base
		end
		tools.Moves.live(self, j.keys, j.t, j.t + dt)
		j.t += dt
		local stop = j.keys[#j.keys][1]
		local q = tools.sample(j.keys, math.min(j.t, stop))
		if j.t < 0.045 and j.from then
			q = tools.mix(j.from, q, j.t / 0.045)
		end
		if j.t >= stop + BACK then
			self.jab = nil
			tools.Moves.quiet(self)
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
	local function limbAt(a, b, right)
		local y = (a - b).Unit
		local z = right:Cross(y)
		z = z.Magnitude > 0.01 and z.Unit or V(0, 0, 1)
		return CFrame.fromMatrix(a, y:Cross(z), y, z)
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

	-- НОГИ: сгибаются в колене, ступня не уходит под землю и лежит на ней ровно
	local function legs(self, root, P)
		local s, J = self.scale, self.frames
		local ground = self.feetAt.Y
		for _, side in { "L", "R" } do
			local x = side == "L" and -1 or 1
			local leg = J["leg" .. side]
			local bend = math.max(0, P["k" .. side] or 0)
			local shin = leg * CF(0, -THIGH * s, 0) * ANG(-bend, 0, 0)
			local ankle = (shin * CF(0, -SHIN * s, 0)).Position
			local low = ground + ANKLE * s
			-- n: ступня стоит в точке nx, ny, nz (в ростах, от места героя), а таз и колени едут над ней. Так нога не скользит
			local pin = math.clamp(P["n" .. side] or 0, 0, 1)
			if pin > 0.01 and self.feetNow then
				local spot = (self.feetNow * CF((P["nx" .. side] or 0) * s, math.max(0, P["ny" .. side] or 0) * s + ANKLE * s, (P["nz" .. side] or 0) * s)).Position
				local knee
				local loose = math.clamp(((leg.Position - spot).Magnitude / s - 1.7) / 0.8, 0, 1)
				pin *= 1 - loose * loose * (3 - 2 * loose) -- герой в воздухе: нога до точки не достаёт
				knee, ankle = reach(leg.Position, ankle:Lerp(spot, pin), THIGH * s, SHIN * s, root.LookVector + root.RightVector * x * 0.3)
				-- считаем от «вправо», а не от «вперёд»: согнутая голень смотрит назад, и от «вперёд» она переворачивалась
				leg, shin = limbAt(leg.Position, knee, root.RightVector), limbAt(knee, ankle, root.RightVector)
				bend = 1
			end
			-- широкий выпад: ноги прямые и расставлены, ступни достают до земли, а не висят чуть выше
			if bend < 0.05 and (P.y or 0) < 0.02 and ankle.Y > low and root.UpVector.Y > 0.9 then
				ankle = V(ankle.X, low + math.max(0, ankle.Y - low - 0.5 * s) * 1.4 - 0.001, ankle.Z)
			end
			if ankle.Y < low then
				local knee
				knee, ankle = reach(leg.Position, V(ankle.X, low, ankle.Z), THIGH * s, SHIN * s, root.LookVector + root.RightVector * x * 0.2)
				if self.dancing and self.dancing.keys.silk then -- в глубоком приседе бедро смотрит вперёд, и от «вперёд» оно переворачивалось за один кадр
					leg, shin = limbAt(leg.Position, knee, root.RightVector), limbAt(knee, ankle, root.RightVector)
				else
					leg = boneAt(leg.Position, knee, root.LookVector)
					shin = boneAt(knee, ankle, root.LookVector)
				end
			end
			local flat = 1 - math.clamp((ankle.Y - low) / (0.4 * s), 0, 1)
			local up = shin.UpVector:Lerp(UP, flat)
			up = up.Magnitude > 0.1 and up.Unit or UP
			J["leg" .. side], J["shin" .. side] = leg, shin
			J["foot" .. side] = boneAt(ankle, ankle - up, (shin.LookVector * (1 - flat) + root.LookVector * flat + root.RightVector * x * 0.1)) * ANG(-(P["f" .. side] or 0), 0, 0)
		end
	end
	Rig.plainBody = simple -- запасные детали модели, если сеток нет: берёт и client/Intro для декораций
	-- тот же скелет у солдат данжа (Beast.luau)
	for k, v in { legs = legs, reach = reach, boneAt = boneAt, simple = simple, ELBOW = ELBOW, WRIST = WRIST, GRIP = GRIP } do
		tools.bones[k] = v
	end

	function Rig:crewStep(dt, P)
		local s, J = self.scale, self.frames
		local root = J.root
		-- что сейчас в руках: в позе скилла решает она (keys.hold = { с, до, что }), после ЛКМ оружие ещё немного в руке
		local d, A = self.dancing, AFTER[self.crewOn]
		-- окно может быть одно или список окон подряд
		local held
		local h = d and d.keys.hold
		for _, one in h and (type(h[1]) == "number" and { h } or h) or {} do
			held = held or d.t >= one[1] and d.t < one[2] and one[3] or nil
		end
		self:equip(held or not d and (self.stagedHold or A and self.after > 0 and A[2]) or nil)
		self.lastP, J.crew = P, true
		J.pelvis = root * CF(0, 2 * s, 0) * ANG(-(P.lean or 0) * 0.5, (P.tw or 0) * 0.4, (P.bow or 0) * 0.4) * CF(0, 0.95 * s, 0)
		legs(self, root, P)
		-- РУКИ: локоть, кисть и то, что в ней
		J.armL *= ANG(0, -(P.iL or 0), 0)
		J.armR *= ANG(0, P.iR or 0, 0)
		for _, side in { "L", "R" } do
			local fore = J["arm" .. side] * CF(0, -ELBOW * s, 0) * ANG(math.max(0, P["e" .. side] or 0), 0, 0)
			J["fore" .. side] = fore
			-- вытянутая рука: у Bozzo надолго, у остальных на миг в самом ударе (на скине её нечем нарисовать)
			local long = self.bare and not self.at["rub" .. side] and 0 or math.max(0, P["x" .. side] or 0)
			local wrist = fore * CF(0, -(WRIST + long) * s, 0)
			if self.grip[side] then
				local dir = aim(root, P["wp" .. side], P["wy" .. side], 0).LookVector
				wrist = gripAt(wrist.Position, dir, fore)
			end
			J["fist" .. side] = wrist * ANG(P["h" .. side] or 0, 0, 0)
			self:rubber(side, long)
		end
		local iai = self.iaiW and self:iaiWeight(d) or 0
		if iai > 0 then
			-- меч в ножнах перед животом: левая держит ножны, правая лежит на рукояти. Руки сами дотягиваются до места, out: рукоять отошла от устья.
			-- Клинок выходит из устья ножен, а оно перед левым кулаком: сквозь руку он не идёт. Весь клинок снаружи при out = 2.12.
			-- Тянут обе руки: правая уводит рукоять, левая на четверть отводит ножны назад
			local dir = aim(root, P.wpL, P.wyL, 0).LookVector
			-- ahead: меч дальше от живота, когда герой низко согнулся, иначе рукоять прячется в халате
			-- ix, iy: меч держат правее и выше. ih = 1: ножны стоят на месте (трость концом в земле), тянет одна правая
			local hilt = (root * CF((-0.12 + (P.ix or 0)) * s, (2.72 + (P.iy or 0)) * s, (-0.98 - (P.ahead or 0)) * s)).Position - dir * (P.out or 0) * (0.66 + 0.24 * (P.ih or 0)) * s
			local far = SHUT + (self.bare and THICK * 2 or 0) + (P.out or 0) * 0.9
			if P.ih then
				-- закрытая трость проскальзывает в левом кулаке концом к земле. Клинка между кулаком и гардой в этот миг нет
				-- у скина кисть толще и ножны уже сдвинуты: дальше они вышли бы из ладони
				far -= (self.bare and 0 or 0.31) * P.ih * math.clamp(1 - (P.out or 0) / 0.1, 0, 1)
				-- левая не достаёт так низко: поднимаем весь меч вдоль его оси, иначе трость ляжет наискосок
				local to = J.armL.Position - hilt
				local along = to:Dot(dir)
				local side = (to - dir * along).Magnitude
				local arm = (ELBOW + WRIST + GRIP) * 0.98 * s
				local most = along + math.sqrt(math.max(0, arm * arm - side * side))
				hilt -= dir * math.max(0, far * s - most) * P.ih
			end
			for side, goal in { L = hilt + dir * far * s, R = hilt } do
				local sh, x = J["arm" .. side].Position, side == "L" and -1 or 1
				local palm = (J["fist" .. side] * CF(0, -GRIP * s, 0)).Position:Lerp(goal, iai)
				local elbow, hand = reach(sh, palm, ELBOW * s, (WRIST + GRIP) * s, root.RightVector * x - root.UpVector * 0.8 - root.LookVector * 0.3)
				local front = (root.LookVector * 0.6 + root.UpVector * 0.4 - root.RightVector * x * 0.4)
				J["arm" .. side], J["fore" .. side] = boneAt(sh, elbow, front), boneAt(elbow, hand, front)
				J["fist" .. side] = J["fore" .. side] * CF(0, -WRIST * s, 0)
			end
		end
		-- keys.tip(t): сила 0..1, где конец трости (в осях, где стоит герой), насколько левая ладонь легла поверх правой.
		-- Трость стоит на земле, а рука сама доводит рукоять
		local tk, spot, lk = 0, nil, 0
		if d and d.keys.tip and not self.held and self.caneTip then
			tk, spot, lk = d.keys.tip(d.t)
		end
		if tk > 0.01 then
			local tip = (self.feetNow * CF(spot * s)).Position
			local hold = (J.fistR * CF(0, -GRIP * s, 0)).Position
			local dir = (tip - hold).Magnitude > 0.1 and (tip - hold).Unit or V(0, -1, 0)
			-- под двумя ладонями трость стоит прямо перед ним, чуть от себя
			dir = dir:Lerp(root.LookVector * 0.09 - root.UpVector, lk).Unit
			for side, goal in { R = tip - dir * (self.caneTip + 0.3 * lk) * s, L = tip - dir * (self.caneTip + 0.66) * s } do
				local w = side == "R" and tk or lk
				if w > 0.01 then
					local x = side == "L" and -1 or 1
					-- обе ладони на трости: плечи сведены вперёд, иначе руки не достают до середины
					local sh = J["arm" .. side].Position + (root.LookVector * 0.14 - root.RightVector * x * 0.2) * s * lk
					local bend = J["fore" .. side].Position - sh
					local palm = (J["fist" .. side] * CF(0, -GRIP * s, 0)).Position:Lerp(goal, w)
					local pole = bend:Lerp(root.RightVector * x - root.UpVector * 0.8 - root.LookVector * 0.2, side == "L" and lk or 0)
					local elbow, hand = reach(sh, palm, ELBOW * s, (WRIST + GRIP) * s, pole)
					local front = J["fore" .. side].LookVector:Lerp(root.LookVector * 0.6 + root.UpVector * 0.4 - root.RightVector * x * 0.4, side == "L" and lk or 0)
					J["arm" .. side], J["fore" .. side] = boneAt(sh, elbow, front), boneAt(elbow, hand, front)
					local fist = J["fore" .. side] * CF(0, -WRIST * s, 0)
					J["fist" .. side] = side == "R" and gripAt(fist.Position, dir, J.foreR) or fist
				end
			end
			self.tipAt, self.tipK = tip, tk
		else
			self.tipK = 0
		end
		-- two: левая ладонь на той же рукояти, позади правой (тяжёлый меч Tolm). Не дотянулась: обе руки сходятся ближе к груди
		local tw = P.two or 0
		if tw > 0.01 and self.grip.R then
			local dir = aim(root, P.wpR, P.wyR, 0).LookVector
			local palm = (J.fistR * CF(0, -GRIP * s, 0)).Position
			local arm, back = (ELBOW + WRIST + GRIP) * 0.985 * s, 0.56 * s + (self.bare and THICK * s or 0)
			local short = palm - dir * back - J.armL.Position
			if short.Magnitude > arm then
				palm -= short.Unit * (short.Magnitude - arm) * tw
			end
			for side, goal in { R = palm, L = palm - dir * back } do
				local x = side == "L" and -1 or 1
				local sh = J["arm" .. side].Position
				local at = (J["fist" .. side] * CF(0, -GRIP * s, 0)).Position:Lerp(goal, tw)
				local bend = (J["fore" .. side].Position - sh):Lerp(root.RightVector * x * 0.9 - root.UpVector * 0.7 - root.LookVector * 0.2, side == "L" and tw or 0)
				local elbow, hand = reach(sh, at, ELBOW * s, (WRIST + GRIP) * s, bend)
				local front = J["fore" .. side].LookVector:Lerp(root.LookVector * 0.6 + root.UpVector * 0.4 - root.RightVector * x * 0.4, side == "L" and tw or 0)
				-- вторая рука ложится на рукоять плавно: локоть переезжает в новое место, а не прыгает
				local ease = math.min(1, tw / 0.3)
				ease = ease * ease * (3 - 2 * ease)
				J["arm" .. side], J["fore" .. side] = J["arm" .. side]:Lerp(boneAt(sh, elbow, front), ease), J["fore" .. side]:Lerp(boneAt(elbow, hand, front), ease)
				local fist = (J["fist" .. side].Rotation + (J["fore" .. side] * CF(0, -WRIST * s, 0)).Position):Lerp(J["fore" .. side] * CF(0, -WRIST * s, 0), ease)
				J["fist" .. side] = fist:Lerp(gripAt(fist.Position, dir, J["fore" .. side]), tw)
			end
		end
		-- keys.steady: кисть с оружием не прокручивается рывком, когда клинок проходит вдоль предплечья. Отстаёт на четыре сотых секунды
		if d and d.keys.steady then
			for _, side in { "L", "R" } do
				local now = root.Rotation:Inverse() * J["fist" .. side].Rotation
				local was = self.palms and self.palms[side]
				if was then
					now = was:Lerp(now, 1 - math.exp(-24 * dt))
				end
				self.palms = self.palms or {}
				self.palms[side] = now
				J["fist" .. side] = CF(J["fist" .. side].Position) * root.Rotation * now
			end
		else
			self.palms = nil
		end
		-- keys.clip: запись из Blender поверх позы (Azure Slash у Tolm). Танец прервали шагом: запись гаснет сама
		local clip = self:clipStep(dt, d, root)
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
				-- в первые мгновения у персонажа руки может ещё не быть: тогда кисть там, где её посчитала поза
				local at = "fist" .. self.holdArm
				G[at] = self.reach and self.reach(J, self.feetNow, true)[at] or G[at]
			end
		end
		self.G = G
		local calm = self.bare and self.follow and self:acting() == 0 and not self.own
		for _, side in { "L", "R" } do
			local fist = G["fist" .. side]
			local grip = fist * CF(0, -GRIP * s, 0)
			if self.grip[side] and not (calm and self.holdArm ~= side) then
				grip = CF(grip.Position) * aim(root, P["wp" .. side], P["wy" .. side], P["wr" .. side])
			end
			-- раскрутка оружия в кисти: keys.spin = { с, до, обороты, ось (X, Y или Z героя) }, полные обороты, в конце стоит как стояло
			local sp = d and d.keys.spin
			if sp and self.grip[side] and d.t > sp[1] and d.t < sp[2] then
				local a = ss(sp[1], sp[2], d.t) * sp[3] * math.pi * 2
				grip = CF(grip.Position) * root.Rotation * ANG(sp[4].X * a, sp[4].Y * a, sp[4].Z * a) * root.Rotation:Inverse() * grip.Rotation
			end
			if clip and side == "R" then
				grip = CF(grip.Position) * grip.Rotation:Lerp(clip.palm.Rotation, clip.w)
			end
			J["hand" .. side] = grip
		end
		J.pick = G.fistR * CF(0, (1.45 - GRIP) * s, 0)
		if self.back then
			-- руки заняты: кирка за спиной наискосок, железом к левому плечу
			J.pick = G.torso * CF(0.2 * s, -0.25 * s, 0.76 * s) * CFrame.fromMatrix(Vector3.zero, V(0, 0, -1), V(0.7071, 0.7071, 0), V(0.7071, -0.7071, 0)) * CF(0, 1.45 * s, 0.75 * s)
		end
		if STEP[self.crewOn] then
			STEP[self.crewOn](self, dt, P, G)
		end
		-- след быстрого удара
		if self.trail then
			local on = self.jab ~= nil and self.jab.t > 0.02 and self.jab.t < 0.17
			if self.trail.Enabled ~= on then
				self.trail.Enabled = on
			end
		end
	end

	function Rig:clipStep(dt, d, root)
		local c = self.clip
		local mine = d and d.keys.clip
		if mine and (not c or c.keys ~= d.keys) then
			-- удар в воздухе другой: всё тело летит к цели
			c = { keys = d.keys, name = mine.only or (mine.set or "") .. (((self.airW or 0) > 0.4 or self.inAir) and "Air" or "Ground"), pitch = mine.pitch or 0, fade = 1 }
			self.clip = c
		end
		if not c then
			return nil
		end
		if mine then
			c.t = d.t
		else
			c.t += dt
			c.fade -= dt / 0.24
			if c.fade <= 0 or d then
				self.clip = nil
				return nil
			end
		end
		local feet = self.feetNow
		local face = V(root.LookVector.X, 0, root.LookVector.Z)
		feet = face.Magnitude > 0.1 and CFrame.lookAt(feet.Position, feet.Position + face) or feet
		c.feet = feet
		local w = Clip.smooth(0, 0.1, c.t) * (1 - Clip.smooth(Clip.info(c.name).length - 0.34, Clip.info(c.name).length, c.t)) * Clip.smooth(0, 1, c.fade)
		-- ноги отдаём бегу. Прыгнул с удара на земле или приземлился в воздушном: ноги тоже живут сами
		local air = self.airW or 0
		local legs = math.max(self.walkW or 0, (c.name == "Air" or c.name == "SunAir") and 1 - air or air)
		c.legs = (c.legs or 0) + (legs - (c.legs or 0)) * math.min(1, dt * 12)
		Clip.apply(c, self.frames, feet, self.scale, w, c.legs)
		return c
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

	---------------------------------------------------------------------------
	-- TAZO, Three-Blade Swordsman: стоит спокойно и сурово, рука на рукояти. ЛКМ: белая катана наискось вниз и обратно вверх.
	-- Чёрную достаёт левой рукой накрест от правого бедра (Gale Crescent), в Twin Cross Cut мечи в обеих руках и в зубах
	ITEMS.tazo = {
		handR = { one = true, cross = true }, handL = { left = true, cross = true }, jaw = { cross = true },
		hilt1 = { rest = true, left = true }, hilt2 = { rest = true, one = true }, hilt3 = { rest = true, one = true, left = true },
	}
	GRIPS.tazo = { one = "R", left = "L", cross = "LR" }
	AFTER.tazo = { 1.1, "one" }
	IDLE.tazo = function(self, ph)
		local b = math.sin(ph * 0.8)
		local P = {
			y = -0.04 + 0.02 * b, lean = 0.02 - 0.02 * b, head = -0.04 + 0.02 * b, tw = -0.1, sL = 0.17, sR = 0.17, lL = 0.14, lR = -0.12, kR = 0.05,
			aL = 0.06 + 0.02 * b, oL = 0.2, eL = 0.3, aR = 0.12, oR = 0.16, eR = 1.32 + 0.02 * b, iR = 0.5, wpR = -0.35, wyR = -0.25, wrR = 0,
		}
		if self.held == "one" then
			P.aR, P.oR, P.eR, P.iR = 0.35, 0.35, 0.6, 0
		elseif self.at.pick then
			P.aR, P.oR, P.eR, P.iR = 0.1, 0.22, 0.4, 0
		end
		return P
	end
	WALK.tazo = function(self, w)
		-- бежит с мечом: рука отведена, клинок сзади-сбоку
		w.wpR, w.wyR = -0.5, -1.9
		if self.held == "one" then
			w.aR, w.oR, w.eR = -0.45, 0.5, 0.35
		end
		return w
	end
	JAB.tazo = function(_, side)
		if side > 0 then
			-- наискось сверху справа вниз влево
			return {
				K(0, { y = -0.08, lean = -0.05, tw = -0.55, head = 0.02, aR = 2.35, oR = 0.45, eR = 1.1, wpR = 1.3, wyR = -0.7, wrR = -0.7, aL = 0.5, oL = 0.3, eL = 1.1, lL = 0.35, lR = -0.3, sL = 0.15, sR = 0.18 }),
				K(0.07, { y = -0.2, lean = 0.26, tw = 0.25, head = -0.08, aR = 1.35, oR = 0.05, eR = 0.1, wpR = -0.05, wyR = 0.35, wrR = -0.8, aL = -0.1, oL = 0.45, eL = 0.8, lL = 0.5, lR = -0.42, sL = 0.15, sR = 0.18 }),
				K(0.13, { y = -0.22, lean = 0.32, tw = 0.6, head = -0.08, aR = 0.85, oR = -0.35, eR = 0.25, wpR = -0.6, wyR = 1.5, wrR = -0.9, aL = -0.4, oL = 0.5, eL = 0.8, lL = 0.5, lR = -0.45, sL = 0.15, sR = 0.18 }),
				K(0.24, { y = -0.16, lean = 0.22, tw = 0.55, head = -0.05, aR = 0.75, oR = -0.35, eR = 0.45, wpR = -0.55, wyR = 1.65, wrR = -0.9, aL = -0.3, oL = 0.45, eL = 0.8, lL = 0.42, lR = -0.38, sL = 0.15, sR = 0.18 }),
			}
		end
		-- обратно: снизу слева вверх направо
		return {
			K(0, { y = -0.2, lean = 0.28, tw = 0.62, head = -0.08, aR = 0.7, oR = -0.4, eR = 0.5, wpR = -0.65, wyR = 1.7, wrR = 1.6, aL = -0.3, oL = 0.45, eL = 0.8, lL = 0.45, lR = -0.4, sL = 0.15, sR = 0.18 }),
			K(0.07, { y = -0.14, lean = 0.12, tw = 0.0, head = 0, aR = 1.4, oR = 0.2, eR = 0.1, wpR = 0.05, wyR = -0.05, wrR = 1.8, aL = 0.1, oL = 0.4, eL = 0.9, lL = 0.42, lR = -0.36, sL = 0.15, sR = 0.18 }),
			K(0.13, { y = -0.06, lean = -0.06, tw = -0.5, head = 0.04, aR = 2.0, oR = 0.75, eR = 0.15, wpR = 0.6, wyR = -1.2, wrR = 2.0, aL = 0.4, oL = 0.35, eL = 1.1, lL = 0.35, lR = -0.3, sL = 0.15, sR = 0.18 }),
			K(0.24, { y = -0.06, lean = -0.05, tw = -0.52, head = 0.04, aR = 2.15, oR = 0.65, eR = 0.6, wpR = 0.95, wyR = -1.1, wrR = 1.0, aL = 0.4, oL = 0.35, eL = 1.1, lL = 0.35, lR = -0.3, sL = 0.15, sR = 0.18 }),
		}
	end
	MAKE.tazo = function(self)
		blades(self, { R = "handR", L = "handL", M = "jaw" })
		local z = self.blades.R[1].Size.Z / 2
		self.trail = streak(self, self.blades.R[1], V(0, 0, z * 0.6), V(0, 0, -z), "F4FFF0", "7FCF5A")
	end
	---------------------------------------------------------------------------
	-- TILDA, Storm Navigator: рука на поясе, посох погоды стоит рядом. ЛКМ: посох наотмашь и обратно
	GRIPS.tilda = { rest = "R" }
	IDLE.tilda = function(self, ph)
		local b, sw = math.sin(ph * 0.95), math.sin(ph * 0.45)
		return {
			y = -0.05 + 0.02 * b, lean = -0.04 - 0.015 * b, head = 0.03 + 0.03 * sw, tw = -0.14 + 0.03 * sw, roll = 0.03, sL = 0.15, sR = 0.12, lL = 0.12, lR = -0.06, kL = 0.12,
			aL = -0.3, oL = 0.72 + 0.03 * b, eL = 1.75, iL = 1.1,
			aR = 0.12 + 0.02 * b, oR = 0.42, eR = 1.2, iR = -0.12, wpR = 1.5, wyR = 0, wrR = 0,
		}
	end
	WALK.tilda = function(_, w, _, sw)
		-- бежит, посох наперевес: конец сзади-сверху
		w.aR, w.oR, w.eR = -0.1 + 0.18 * sw, 0.34, 1.25
		w.wpR, w.wyR = 0.55 + 0.1 * sw, 0.35
		return w
	end
	JAB.tilda = function(_, side)
		if side > 0 then
			-- справа налево, горизонтально
			return {
				K(0, { y = -0.08, lean = 0, tw = -1.25, head = 0.02, aR = 1.0, oR = 0.9, eR = 0.8, wpR = 0.35, wyR = -1.7, aL = 0.6, oL = 0.3, eL = 1.3, lL = 0.36, lR = -0.3, sL = 0.15, sR = 0.16 }),
				K(0.07, { y = -0.18, lean = 0.16, tw = 0.55, head = -0.04, aR = 1.4, oR = 0.2, eR = 0.15, wpR = 0, wyR = 0.05, aL = 0, oL = 0.5, eL = 1.0, lL = 0.48, lR = -0.4, sL = 0.15, sR = 0.16 }),
				K(0.13, { y = -0.18, lean = 0.18, tw = 0.75, head = -0.04, aR = 1.25, oR = -0.3, eR = 0.4, wpR = -0.1, wyR = 1.35, aL = -0.3, oL = 0.6, eL = 0.9, lL = 0.48, lR = -0.42, sL = 0.15, sR = 0.16 }),
				K(0.24, { y = -0.14, lean = 0.12, tw = 0.6, head = -0.02, aR = 1.15, oR = -0.32, eR = 0.65, wpR = 0, wyR = 1.6, aL = -0.25, oL = 0.55, eL = 1.0, lL = 0.42, lR = -0.36, sL = 0.15, sR = 0.16 }),
			}
		end
		-- обратно: сверху вниз перед собой
		return {
			K(0, { y = -0.02, lean = -0.16, tw = -0.7, head = 0.1, aR = 2.5, oR = 0.25, eR = 0.9, wpR = 2.2, wyR = 0.1, aL = 1.0, oL = 0.3, eL = 0.9, lL = 0.36, lR = -0.3, sL = 0.15, sR = 0.16 }),
			K(0.07, { y = -0.2, lean = 0.3, tw = 0.38, head = -0.1, aR = 1.55, oR = 0.05, eR = 0.15, wpR = 0.15, wyR = 0.08, aL = 0.1, oL = 0.45, eL = 1.0, lL = 0.52, lR = -0.42, sL = 0.15, sR = 0.16 }),
			K(0.13, { y = -0.26, lean = 0.4, tw = 0.6, head = -0.16, aR = 1.05, oR = 0.0, eR = 0.15, wpR = -0.5, wyR = 0.1, aL = -0.2, oL = 0.5, eL = 0.9, lL = 0.56, lR = -0.46, sL = 0.15, sR = 0.16 }),
			K(0.24, { y = -0.2, lean = 0.3, tw = 0.45, head = -0.12, aR = 1.05, oR = 0.05, eR = 0.35, wpR = -0.4, wyR = 0.1, aL = -0.15, oL = 0.5, eL = 1.0, lL = 0.46, lR = -0.4, sL = 0.15, sR = 0.16 }),
		}
	end
	MAKE.tilda = function(self)
		self.back, self.holdArm = true, "R"
		-- древко: самая длинная деталь в руке
		local best
		for _, i in self.at.handR do
			if not best or self.parts[i].Size.Z > best.Size.Z then
				best = self.parts[i]
			end
		end
		self.staffParts = { best }
		local z = best.Size.Z / 2
		self.trail = streak(self, best, V(0, 0, -z * 0.45), V(0, 0, -z), "E8FBFF", "55B8F0", 0.16)
	end
	STEP.tilda = function(self)
		self.frames.storm = self.frames.handR * CF(0, 0, -2.75 * self.scale)
	end
	---------------------------------------------------------------------------
	-- RUKKO, Flame-Kick Cook: руки в карманах, стоит расслабленно, дерётся только ногами. ЛКМ: прямой удар правой и боковой левой,
	-- за ступнёй огненный след, подошва раскаляется
	IDLE.rukko = function(self, ph)
		local b, sw = math.sin(ph * 0.85), math.sin(ph * 0.4)
		local P = {
			y = -0.05 + 0.02 * b, lean = -0.07 - 0.015 * b, head = 0.02 + 0.04 * sw, tw = 0.1 + 0.03 * sw, roll = -0.025, sL = 0.12, sR = 0.16, lL = -0.04, lR = 0.16, kR = 0.14,
			aL = -0.12, oL = 0.24 + 0.015 * b, eL = 0.92, iL = 1.2, aR = -0.12, oR = 0.24 + 0.015 * b, eR = 0.92, iR = 1.2,
		}
		if self.at.pick then
			P.aR, P.oR, P.eR, P.iR = 0.1, 0.24, 0.4, 0
		end
		return P
	end
	JAB.rukko = function(self, side)
		if self.trail then
			self.trail.Enabled = false
		end
		self.kickSide = side > 0 and "R" or "L"
		self.trail, self.heatT = self.kicks[self.kickSide], 0.45
		if side > 0 then
			-- прямой: колено к груди, таз толкает, нога выстрелила вперёд, корпус отклонён назад
			return {
				kick = true, anime = true, chain = "leg", hits = { { 0.07, 0.07, 0.5 } }, steps = { { 0.06, "L", 0.5 } },
				K(0, { y = -0.12, lean = 0.15, tw = -0.9, lR = 1.6, kR = 2.2, lL = -0.05, kL = 0.2, sL = 0.1, aL = 0.5, oL = 0.4, eL = 1.4, aR = -0.3, oR = 0.45, eR = 1.1 }),
				K(0.07, { y = 0.04, z = -0.35, lean = -0.5, tw = 0.72, head = 0.34, lR = 1.75, kR = 0, fR = -0.35, lL = -0.32, sL = 0.1, aL = 0.35, oL = 0.7, eL = 0.9, aR = -0.9, oR = 0.6, eR = 0.5 }, "snap"),
				K(0.15, { y = 0.04, z = -0.38, lean = -0.52, tw = 0.76, head = 0.35, lR = 1.78, kR = 0, fR = -0.35, lL = -0.34, sL = 0.1, aL = 0.35, oL = 0.72, eL = 0.9, aR = -0.92, oR = 0.6, eR = 0.5 }, "hold"),
				K(0.24, { y = -0.06, z = -0.1, lean = -0.12, tw = 0.15, head = 0.1, lR = 1.15, kR = 1.7, lL = -0.08, kL = 0.15, sL = 0.1, aL = 0.3, oL = 0.45, eL = 1.1, aR = -0.4, oR = 0.45, eR = 0.9 }, "out"),
			}
		end
		-- боковой: таз перевернулся, корпус лёг набок, левая нога хлещет на уровне головы
		return {
			kick = true, anime = true, chain = "leg", hits = { { 0.07, 0.07, 0.5 } }, steps = { { 0.06, "R", 0.5 } },
			K(0, { y = -0.12, lean = 0.1, tw = 1.1, lL = 1.0, sL = 0.95, kL = 2.0, lR = -0.05, kR = 0.2, sR = 0.12, aR = 0.6, oR = 0.4, eR = 1.4, aL = -0.3, oL = 0.45, eL = 1.0 }),
			K(0.07, { y = 0.06, lean = -0.15, roll = -0.45, tw = -0.75, head = 0.1, lL = 1.55, sL = 0.55, kL = 0, fL = -0.5, lR = -0.15, sR = 0.36, aR = 0.9, oR = 0.5, eR = 0.9, aL = -0.9, oL = 0.8, eL = 0.4 }, "snap"),
			K(0.15, { y = 0.06, lean = -0.16, roll = -0.48, tw = -0.85, head = 0.1, lL = 1.62, sL = 0.3, kL = 0, fL = -0.5, lR = -0.15, sR = 0.38, aR = 0.95, oR = 0.55, eR = 0.9, aL = -1.0, oL = 0.8, eL = 0.4 }, "hold"),
			K(0.24, { y = -0.06, lean = 0, roll = -0.12, tw = -0.2, lL = 0.95, sL = 0.12, kL = 1.5, lR = -0.05, kR = 0.15, sR = 0.16, aR = 0.4, oR = 0.45, eR = 1.0, aL = -0.4, oL = 0.45, eL = 0.8 }, "out"),
		}
	end
	MAKE.rukko = function(self)
		self.feet, self.kicks, self.warm = {}, {}, { L = 0, R = 0 }
		for _, side in { "L", "R" } do
			for _, i in self.at["foot" .. side] do
				local p = self.parts[i]
				if table.find(self.steelEdge, p) then
					self.feet[side] = p
					self.kicks[side] = streak(self, p, V(0, 0, 0.55 * self.scale), V(0, 0, -0.62 * self.scale), "FFF0B0", "FF5A1E", 0.18)
				end
			end
		end
	end
	local COLD, HOT = Color3.fromHex("2A2220"), Color3.fromHex("FFB03A")
	STEP.rukko = function(self, dt, P)
		-- подошвы: жар из позы, от Fx или от удара
		self.heatT = math.max(0, (self.heatT or 0) - dt)
		for side, p in self.feet do
			local goal = math.max(P.heat or 0, self.heatGoal or 0, self.heatT > 0 and side == self.kickSide and 1 or 0)
			local h = self.warm[side]
			h += (goal - h) * math.min(1, dt * (goal > h and 22 or 5))
			self.warm[side] = h
			p.Color = COLD:Lerp(HOT, math.clamp(h * (0.9 + 0.1 * math.sin(self.phase * 13)), 0, 1))
			p.Material = h > 0.35 and Enum.Material.Neon or Enum.Material.SmoothPlastic
		end
	end
	---------------------------------------------------------------------------
	-- SKARN, Phantom Musician: стоит с тростью, покачивается и отбивает такт носком. ЛКМ: выхватил клинок из трости и колет.
	-- Клинок в правой руке, пустая трость в левой. Фонарь появляется только в Lantern Wail
	ITEMS.skarn = { handR = { draw = true }, lantern = { wail = true } }
	GRIPS.skarn = { rest = "R", draw = "LR", wail = "R" }
	AFTER.skarn = { 1.2, "draw" }
	-- стойка фехтовальщика: клинок вперёд, трость за спиной
	local function guard(P)
		P.aR, P.oR, P.eR, P.iR, P.wpR, P.wyR = 0.7, 0.2, 1.05, 0, 0.3, 0.12
		P.aL, P.oL, P.eL, P.iL, P.wpL, P.wyL = -0.5, 0.45, 0.9, 0.3, -0.5, 2.7
		return P
	end
	IDLE.skarn = function(self, ph)
		local b, beat = math.sin(ph * 0.9), math.sin(ph * 1.8)
		local P = {
			y = -0.03 + 0.02 * b, lean = 0.03 + 0.015 * b, head = 0.02 - 0.05 * math.max(0, beat), tw = -0.06 + 0.04 * b, roll = 0.035 * b, sL = 0.1, sR = 0.12, lL = 0.02, lR = 0.2, kR = 0.12, fR = -0.3 * math.max(0, beat),
			aL = 0.12 + 0.03 * b, oL = 0.2, eL = 0.35, iL = 0.2, aR = 0.3 + 0.01 * b, oR = 0.24, eR = 0.62, iR = 0, wpR = -1.5, wyR = 0,
		}
		if self.held == "draw" then
			P.lL, P.lR, P.kR, P.fR = -0.24, 0.3, 0, 0
			P.y -= 0.08
			return guard(P)
		end
		return P
	end
	WALK.skarn = function(self, w, _, sw)
		if self.held == "draw" then
			return guard(w)
		end
		-- трость в опущенной руке, концом вперёд и вниз
		w.aR, w.oR, w.eR = 0.35 * sw, 0.24, 0.7
		w.wpR, w.wyR = -0.55 + 0.25 * sw, 0
		return w
	end
	JAB.skarn = function(_, side)
		-- укол в корпус
		local up = 0
		if side < 0 then
			-- второй: клинок снизу-слева вверх наискосок, корпус разворачивается следом
			return {
				K(0, { y = -0.24, lean = 0.2, tw = 0.75, head = -0.05, aR = 0.7, oR = -0.5, eR = 1.0, wpR = -0.7, wyR = 1.3, lL = 0.45, lR = -0.3, sL = 0.12, sR = 0.12, aL = -0.5, oL = 0.5, eL = 0.8, wpL = -0.5, wyL = 2.7 }),
				K(0.07, { y = -0.1, z = -0.15, lean = 0.02, tw = -0.05, head = 0.05, aR = 1.75, oR = 0.15, eR = 0.05, wpR = 0.35, wyR = -0.1, lL = 0.5, lR = -0.45, sL = 0.12, sR = 0.14, aL = -0.7, oL = 0.7, eL = 0.5, wpL = -0.3, wyL = 2.7 }),
				K(0.13, { y = 0, z = -0.15, lean = -0.12, tw = -0.6, head = 0.12, aR = 2.3, oR = 0.75, eR = 0.05, wpR = 1.1, wyR = -1.0, lL = 0.5, lR = -0.5, sL = 0.12, sR = 0.16, aL = -0.8, oL = 0.8, eL = 0.4, wpL = -0.2, wyL = 2.7 }),
				K(0.24, { y = -0.04, lean = -0.06, tw = -0.45, head = 0.08, aR = 1.8, oR = 0.6, eR = 0.6, wpR = 0.9, wyR = -0.8, lL = 0.35, lR = -0.35, sL = 0.12, sR = 0.14, aL = -0.5, oL = 0.5, eL = 0.8, wpL = -0.45, wyL = 2.7 }),
			}
		end
		return {
			K(0, { y = -0.08, lean = -0.06, tw = -0.55, aR = 0.5, oR = 0.2, eR = 1.75, wpR = 0.05 + up, wyR = 0.1, lL = -0.2, lR = 0.3, sL = 0.12, sR = 0.12, aL = -0.3, oL = 0.4, eL = 0.9, wpL = -0.5, wyL = 2.7 }),
			K(0.07, { y = -0.28, z = -0.2, lean = 0.24, tw = 0.62, head = -0.06, aR = 1.5 + up, oR = -0.12, eR = 0.02, wpR = 0.02 + up, wyR = 0, lL = -0.6, lR = 0.72, sL = 0.14, sR = 0.1, aL = -0.9, oL = 0.6, eL = 0.5, wpL = -0.2, wyL = 2.6 }),
			K(0.13, { y = -0.3, z = -0.24, lean = 0.27, tw = 0.66, head = -0.06, aR = 1.5 + up, oR = -0.14, eR = 0, wpR = 0.02 + up, wyR = 0, lL = -0.62, lR = 0.76, sL = 0.14, sR = 0.1, aL = -0.95, oL = 0.6, eL = 0.5, wpL = -0.2, wyL = 2.6 }),
			K(0.24, { y = -0.14, lean = 0.08, tw = 0.1, aR = 0.95, oR = 0.1, eR = 0.8, wpR = 0.2, wyR = 0.08, lL = -0.32, lR = 0.4, sL = 0.12, sR = 0.12, aL = -0.6, oL = 0.45, eL = 0.8, wpL = -0.45, wyL = 2.7 }),
		}
	end
	MAKE.skarn = function(self)
		self.back, self.holdArm, self.up = true, "R", 0
		blades(self, { R = "handR" })
		local z = self.blades.R[1].Size.Z / 2
		self.trail = streak(self, self.blades.R[1], V(0, 0.07 * self.scale, -z * 0.2), V(0, -0.05 * self.scale, -z), "FFFFFF", "9A6AE0", 0.12)
	end
	STEP.skarn = function(self, _, _, G)
		local s, J = self.scale, self.frames
		-- трость: в правой, а когда клинок вынут, в левой
		J.cane = self.held == "draw" and J.handL or J.handR
		-- фонарь висит в левой кисти и чуть качается
		J.lantern = CF((G.fistL * CF(0, -GRIP * s, 0)).Position) * J.root.Rotation * ANG(0.08 * math.sin(self.phase * 3), 0, 0.12 * math.sin(self.phase * 2.3))
	end
	---------------------------------------------------------------------------
	-- TOLM, Dusk Blade: широкий меч волочит остриём по земле, левая рука на канате. ЛКМ: тяжёлый косой удар, тело тянет руку,
	-- а не рука тело. Меч всегда в правой кисти, в ударе левая хватает его за вторую половину рукояти
	GRIPS.tolm = { rest = "R" }
	IDLE.tolm = function(self, ph)
		local b, sw = math.sin(ph * 0.75), math.sin(ph * 0.37)
		return {
			y = -0.07 + 0.02 * b, lean = 0.03 - 0.02 * b, head = -0.05 + 0.03 * b, tw = -0.22 + 0.02 * sw, roll = -0.02, sL = 0.17, sR = 0.2, lL = 0.2, lR = -0.16, kR = 0.06,
			aL = 0.35 + 0.02 * b, oL = 0.12, eL = 1.2, iL = 0.55, aR = -0.3 + 0.015 * b, oR = 0.32, eR = 0.3, wpR = -0.22 - 0.01 * b, wyR = -2.35, wrR = -0.5,
		}
	end
	WALK.tolm = function(self, w, ph, sw)
		-- меч едет сзади, на каждом шаге подскакивает на камнях
		w.lean, w.tw = 0.3, -0.18 + 0.1 * sw
		w.aR, w.oR, w.eR = -0.75 + 0.08 * sw, 0.35, 0.2
		w.wpR, w.wyR, w.wrR = -0.12 + 0.09 * math.abs(math.cos(ph)), -2.7 + 0.08 * sw, -0.4
		return w
	end
	JAB.tolm = function(_, side)
		if side > 0 then
			-- сверху справа вниз влево: таз и плечи уже проехали, а меч только падает
			return {
				K(0, { y = 0.02, lean = -0.22, tw = -0.85, head = 0.05, aR = 2.5, oR = 0.35, eR = 0.9, wpR = 1.9, wyR = -0.5, wrR = -0.4, aL = 1.2, oL = 0.1, eL = 1.2, lL = 0.45, lR = -0.35, kL = 0.3, sL = 0.16, sR = 0.2 }),
				K(0.07, { y = -0.34, z = -0.2, lean = 0.5, tw = 0.45, head = -0.1, aR = 1.25, oR = 0, eR = 0.05, wpR = -0.35, wyR = 0.25, wrR = -0.5, aL = -0.5, oL = 0.7, eL = 0.6, lL = 0.72, kL = 0.2, lR = -0.6, sL = 0.18, sR = 0.2 }),
				K(0.14, { y = -0.4, z = -0.22, lean = 0.56, tw = 0.85, head = -0.12, aR = 0.7, oR = -0.35, eR = 0.15, wpR = -0.55, wyR = 1.25, wrR = -0.7, aL = -0.8, oL = 0.75, eL = 0.6, lL = 0.74, kL = 0.2, lR = -0.64, sL = 0.18, sR = 0.2 }),
				K(0.25, { y = -0.3, lean = 0.4, tw = 0.75, head = -0.06, aR = 0.6, oR = -0.35, eR = 0.35, wpR = -0.5, wyR = 1.45, wrR = -0.7, aL = -0.6, oL = 0.65, eL = 0.7, lL = 0.6, lR = -0.5, sL = 0.18, sR = 0.2 }),
			}
		end
		-- обратный: разворот бёдер выдёргивает меч снизу слева вверх направо
		return {
			K(0, { y = -0.42, lean = 0.5, tw = 0.95, head = -0.1, aR = 0.6, oR = -0.5, eR = 0.35, wpR = -0.6, wyR = 1.7, wrR = 1.2, aL = 0.3, oL = 0.3, eL = 1.1, lL = 0.5, lR = -0.5, sL = 0.18, sR = 0.22 }),
			K(0.07, { y = -0.12, z = -0.1, lean = 0.12, tw = -0.1, head = 0.02, aR = 1.6, oR = 0.15, eR = 0.05, wpR = 0.25, wyR = 0.1, wrR = 1.0, aL = -0.4, oL = 0.7, eL = 0.5, lL = 0.5, lR = -0.5, sL = 0.18, sR = 0.22 }),
			K(0.14, { y = 0.03, lean = -0.25, tw = -0.8, head = 0.12, aR = 2.3, oR = 0.8, eR = 0.1, wpR = 1.05, wyR = -1.1, wrR = 0.8, aL = -0.8, oL = 0.8, eL = 0.4, lL = 0.45, lR = -0.5, sL = 0.18, sR = 0.24 }),
			K(0.25, { y = -0.04, lean = -0.14, tw = -0.7, head = 0.08, aR = 1.9, oR = 0.75, eR = 0.5, wpR = 1.0, wyR = -1.2, wrR = 0.6, aL = -0.4, oL = 0.6, eL = 0.8, lL = 0.35, lR = -0.38, sL = 0.18, sR = 0.22 }),
		}
	end
	MAKE.tolm = function(self)
		self.back, self.holdArm = true, "R"
		blades(self, { R = "handR" })
		local z = self.blades.R[1].Size.Z / 2
		self.trail = streak(self, self.blades.R[1], V(0, -0.1 * self.scale, z * 0.1), V(0, -0.1 * self.scale, -z), "FFC2C4", "FF2032", 0.12)
	end
	---------------------------------------------------------------------------
	-- NEVA, Frost Dancer: лёгкая и ровная, спина прямая, меч остриём вниз сбоку. ЛКМ: два коротких танцевальных разреза с разворотом
	GRIPS.neva = { rest = "R" }
	IDLE.neva = function(_, ph)
		local b, sw = math.sin(ph * 0.8), math.sin(ph * 0.4)
		return {
			y = -0.02 + 0.02 * b, lean = -0.03 + 0.01 * b, head = 0.02 + 0.02 * b, tw = -0.12 + 0.02 * sw, roll = 0.01 * sw, sL = 0.05, sR = 0.08, lL = 0.12, lR = -0.08, kR = 0.05,
			aL = 0.12 + 0.02 * b, oL = 0.2, eL = 0.55, iL = 0.45, aR = 0.05 + 0.02 * b, oR = 0.3, eR = 0.25, wpR = -0.95 - 0.02 * b, wyR = -0.45, wrR = -0.2,
		}
	end
	WALK.neva = function(_, w, ph, sw)
		-- бежит почти не касаясь земли, меч летит за ней
		w.lean, w.tw, w.head, w.y = 0.22, 0.1 * sw, -0.02, math.abs(math.cos(ph)) * 0.14 - 0.06
		w.aR, w.oR, w.eR = -0.55 + 0.1 * sw, 0.5, 0.2
		w.wpR, w.wyR, w.wrR = -0.1, -2.6 + 0.08 * sw, -0.3
		w.aL, w.oL, w.eL = -sw * 0.5 - 0.2, 0.4, 0.5
		return w
	end
	JAB.neva = function(_, side)
		if side > 0 then
			return {
				K(0, { y = 0.02, lean = -0.08, tw = -0.8, head = 0.02, aR = 1.9, oR = 0.95, eR = 0.7, wpR = 0.7, wyR = -1.4, wrR = -0.6, aL = 1.0, oL = 0.3, eL = 0.6, lL = 0.3, lR = -0.25, sL = 0.08, sR = 0.14 }),
				K(0.07, { y = -0.14, z = -0.18, lean = 0.18, tw = 0.35, head = -0.04, aR = 1.4, oR = 0, eR = 0, wpR = 0, wyR = 0.3, wrR = -1.0, aL = -0.5, oL = 0.9, eL = 0.3, lL = 0.55, kL = 0.15, lR = -0.5, sL = 0.08, sR = 0.14 }),
				K(0.14, { y = -0.16, z = -0.2, lean = 0.2, tw = 0.85, head = -0.04, aR = 1.05, oR = -0.5, eR = 0.15, wpR = -0.15, wyR = 1.5, wrR = -1.2, aL = -0.8, oL = 1.1, eL = 0.2, lL = 0.58, kL = 0.15, lR = -0.55, sL = 0.08, sR = 0.14 }),
				K(0.25, { y = -0.08, lean = 0.12, tw = 0.75, head = 0, aR = 0.95, oR = -0.45, eR = 0.4, wpR = -0.1, wyR = 1.7, wrR = -1.1, aL = -0.6, oL = 0.95, eL = 0.35, lL = 0.45, lR = -0.4, sL = 0.08, sR = 0.14 }),
			}
		end
		return {
			K(0, { y = -0.12, lean = 0.14, tw = 0.85, head = -0.02, aR = 0.95, oR = -0.5, eR = 0.45, wpR = -0.1, wyR = 1.8, wrR = 1.2, aL = 0.2, oL = 0.4, eL = 0.8, lL = 0.4, lR = -0.35, sL = 0.08, sR = 0.14 }),
			K(0.07, { y = -0.08, z = -0.12, lean = 0.06, tw = -0.05, head = 0.02, aR = 1.5, oR = 0.15, eR = 0, wpR = 0.12, wyR = 0, wrR = 1.4, aL = -0.3, oL = 0.8, eL = 0.4, lL = 0.45, lR = -0.4, sL = 0.08, sR = 0.14 }),
			K(0.14, { y = 0.02, lean = -0.12, tw = -0.85, head = 0.08, aR = 1.95, oR = 0.95, eR = 0.05, wpR = 0.65, wyR = -1.4, wrR = 1.5, aL = -0.7, oL = 1.0, eL = 0.25, lL = 0.35, lR = -0.35, sL = 0.08, sR = 0.16 }),
			K(0.25, { y = 0, lean = -0.08, tw = -0.75, head = 0.06, aR = 1.85, oR = 0.9, eR = 0.35, wpR = 0.75, wyR = -1.4, wrR = 1.2, aL = -0.4, oL = 0.7, eL = 0.5, lL = 0.28, lR = -0.28, sL = 0.08, sR = 0.14 }),
		}
	end
	MAKE.neva = function(self)
		self.back, self.holdArm = true, "R"
		blades(self, { R = "handR" })
		local z = self.blades.R[1].Size.Z / 2
		self.trail = streak(self, self.blades.R[1], V(0, 0, z * 0.1), V(0, 0, -z), "FFFFFF", "5CC8FF", 0.14)
	end
	---------------------------------------------------------------------------
	-- KORRAG, Ruin Blade: гора мышц. Тяжёлый меч тянет правую руку вниз. ЛКМ: размашистые удары всем корпусом
	GRIPS.korrag = { rest = "R" }
	IDLE.korrag = function(_, ph)
		local b, sw = math.sin(ph * 0.7), math.sin(ph * 0.35)
		return {
			y = -0.12 + 0.03 * b, lean = 0.12 - 0.03 * b, head = -0.08 + 0.03 * b, tw = -0.18 + 0.03 * sw, roll = 0.02 * sw, sL = 0.22, sR = 0.24, lL = 0.22, lR = -0.18, kL = 0.12, kR = 0.1,
			aL = 0.2 + 0.03 * b, oL = 0.42, eL = 0.75, iL = 0.35, aR = -0.12 + 0.02 * b, oR = 0.42, eR = 0.3, wpR = -0.5 - 0.02 * b, wyR = -1.9, wrR = 0,
		}
	end
	WALK.korrag = function(_, w, ph, sw)
		-- бежит тяжело, меч волочится сзади и подпрыгивает
		w.lean, w.tw, w.head, w.y = 0.42, -0.12 + 0.16 * sw, -0.2, math.abs(math.cos(ph)) * 0.12 - 0.16
		w.aR, w.oR, w.eR = -0.7 + 0.1 * sw, 0.42, 0.2
		w.wpR, w.wyR, w.wrR = -0.22 + 0.1 * math.abs(math.cos(ph)), -2.65 + 0.1 * sw, 0
		w.aL, w.oL, w.eL = -sw * 0.7, 0.35, 1.2
		return w
	end
	JAB.korrag = function(_, side)
		if side > 0 then
			-- меч по дуге справа налево, таз тянет за собой всё тело
			return {
				K(0, { y = -0.16, lean = 0.12, tw = -1.0, head = 0, aR = 1.2, oR = 1.25, eR = 0.5, wpR = 0.35, wyR = -1.7, wrR = -1.3, aL = 0.9, oL = 0.4, eL = 0.8, lL = 0.35, lR = -0.4, kR = 0.4, sL = 0.2, sR = 0.26 }),
				K(0.08, { y = -0.36, z = -0.22, lean = 0.34, tw = 0.35, head = -0.1, aR = 1.3, oR = 0.05, eR = 0.05, wpR = -0.1, wyR = 0.2, wrR = -1.4, aL = -0.3, oL = 0.9, eL = 0.6, lL = 0.7, kL = 0.3, lR = -0.6, sL = 0.2, sR = 0.26 }),
				K(0.16, { y = -0.4, z = -0.24, lean = 0.36, tw = 1.0, head = -0.1, aR = 1.0, oR = -0.5, eR = 0.2, wpR = -0.2, wyR = 1.5, wrR = -1.4, aL = -0.7, oL = 1.0, eL = 0.5, lL = 0.72, kL = 0.3, lR = -0.64, sL = 0.2, sR = 0.26 }),
				K(0.28, { y = -0.3, lean = 0.26, tw = 0.85, head = -0.05, aR = 0.9, oR = -0.45, eR = 0.5, wpR = -0.15, wyR = 1.7, wrR = -1.2, aL = -0.5, oL = 0.9, eL = 0.6, lL = 0.55, kL = 0.2, lR = -0.45, sL = 0.2, sR = 0.26 }),
			}
		end
		-- через плечо вниз
		return {
			K(0, { y = 0.04, lean = -0.24, tw = 0.5, head = 0.1, aR = 2.6, oR = 0.1, eR = 0.9, wpR = 2.1, wyR = 0.2, wrR = 0, aL = 1.4, oL = 0.2, eL = 1.2, lL = 0.4, lR = -0.4, sL = 0.2, sR = 0.26 }),
			K(0.08, { y = -0.42, z = -0.2, lean = 0.56, tw = -0.1, head = -0.16, aR = 1.3, oR = 0.1, eR = 0.05, wpR = -0.35, wyR = 0, wrR = 0, aL = 0.1, oL = 0.7, eL = 0.8, lL = 0.8, kL = 0.4, lR = -0.6, sL = 0.2, sR = 0.26 }),
			K(0.16, { y = -0.5, z = -0.22, lean = 0.66, tw = -0.45, head = -0.2, aR = 0.8, oR = 0.15, eR = 0.1, wpR = -0.8, wyR = -0.1, wrR = 0, aL = -0.4, oL = 0.8, eL = 0.7, lL = 0.85, kL = 0.45, lR = -0.64, sL = 0.2, sR = 0.26 }),
			K(0.28, { y = -0.34, lean = 0.44, tw = -0.4, head = -0.1, aR = 0.6, oR = 0.25, eR = 0.3, wpR = -0.7, wyR = -0.5, wrR = 0, aL = -0.2, oL = 0.6, eL = 0.8, lL = 0.6, kL = 0.3, lR = -0.45, sL = 0.2, sR = 0.26 }),
		}
	end
	MAKE.korrag = function(self)
		self.back, self.holdArm = true, "R"
		blades(self, { R = "handR" })
		local z = self.blades.R[1].Size.Z / 2
		self.trail = streak(self, self.blades.R[1], V(0, 0, z * 0.1), V(0, 0, -z), "FFF1CC", "C98A04", 0.16)
	end
	---------------------------------------------------------------------------
	-- BRANNOK, Magma Admiral: стоит как скала, руки в перчатках. ЛКМ и скиллы: кулак из магмы поверх перчатки (magmaStep).
	IDLE.brannok = function(self, ph)
		local b = math.sin(ph * 0.7)
		return {
			y = -0.05 + 0.015 * b, lean = 0.02 - 0.02 * b, head = -0.06 + 0.02 * b, tw = 0.02 * math.sin(ph * 0.35), sL = 0.13, sR = 0.13, lL = 0.05, lR = -0.05, kL = 0.03, kR = 0.03,
			aL = 0.06 + 0.015 * b, oL = 0.17, eL = 0.32, iL = 0.35, aR = 0.06 + 0.015 * b, oR = 0.17, eR = 0.32, iR = 0.35,
		}
	end
	WALK.brannok = function(_, w, ph, sw)
		-- тяжёлый шаг: корпус почти прямой, кулаки низко
		w.lean, w.tw, w.head = 0.14, 0.12 * sw, 0.02
		w.y = math.abs(math.cos(ph)) * 0.1 - 0.1
		w.aL, w.aR, w.eL, w.eR, w.oL, w.oR = -sw * 0.6, sw * 0.6, 0.75, 0.75, 0.17, 0.17
		return w
	end
	JAB.brannok = function(self, side)
		self.mag[side > 0 and "R" or "L"].hold = 1.25
		local far, near = side > 0 and "R" or "L", side > 0 and "L" or "R"
		local function pose(t, a, e, tw, lean, o, y)
			return K(t, { y = y, lean = lean, head = -0.05, tw = tw * side, sL = 0.18, sR = 0.18, ["l" .. near] = 0.42 + lean, ["l" .. far] = -0.4 - lean,
				["a" .. far] = a, ["e" .. far] = e, ["o" .. far] = o, ["i" .. far] = 0.2, ["a" .. near] = 0.15, ["e" .. near] = 0.9, ["o" .. near] = 0.25, ["i" .. near] = 0.3 })
		end
		-- коротко и тяжело: плечо назад, шаг, удар всем весом, кулак на миг вытягивается
		local a, b, c, d = pose(0, -0.3, 1.8, -0.75, 0.05, 0.25, -0.16), pose(0.07, 1.45, 0, 0.75, 0.42, -0.1, -0.34), pose(0.15, 1.42, 0, 0.8, 0.45, -0.12, -0.36), pose(0.24, 1.0, 0.7, 0.35, 0.22, 0, -0.18)
		b[2]["x" .. far], c[2]["x" .. far], b[2].z, c[2].z = 0.5, 0.35, -0.55, -0.6
		b[3], c[3], d[3] = "snap", "hold", "out"
		return { a, b, c, d, anime = true, chain = "arm", hits = { { 0.07, 0.08, 1.2 } }, steps = { { 0.06, near, 1 } } }
	end
	-- кулаки из магмы. mag[рука] = { k: 0..1 насколько выросли, hold: сколько секунд ещё держать, cool: 0..1 остывает }.
	-- er: шипастый кулак извержения, только в самых сильных ударах (keys.mag = { с, до, руки, извержение с })
	local LAVA, WARM, ASH = Color3.fromHex("FFB03A"), Color3.fromHex("FF4A0E"), Color3.fromHex("2A1612")
	-- вторая рука: копия деталей первой на своём суставе (в модели лежит только левая: так вдвое меньше треугольников)
	local function twin(self, from, to)
		self.at[to], self.gear[to] = {}, self.gear[from]
		for _, i in self.at[from] or {} do
			local p = self.parts[i]:Clone()
			p.Parent = self.model
			table.insert(self.parts, p)
			table.insert(self.joints, to)
			table.insert(self.offsets, self.offsets[i])
			table.insert(self.at[to], #self.parts)
		end
	end
	MAKE.brannok = function(self)
		self.mag, self.magAt = {}, {}
		for _, name in { "mag", "mag1", "mag2", "mag3", "er" } do
			twin(self, name .. "L", name .. "R")
		end
		for _, side in { "L", "R" } do
			self.mag[side] = { k = 0, hold = 0, er = 0, cool = 0 }
			for n, name in { "mag", "mag1", "mag2", "mag3", "er" } do
				local list = {}
				for _, i in self.at[name .. side] or {} do
					local p = self.parts[i]
					p.Transparency = 1
					table.insert(list, { i = i, p = p, size = p.Size, off = self.offsets[i], lava = p.Material == M.Neon })
				end
				self.magAt[name .. side] = list
			end
		end
	end
	local function snap(x) -- прилетел, чуть вдавился, встал
		x = math.clamp(x, 0, 1)
		return x >= 1 and 1 or 1 - (1 - x) ^ 3 + 0.18 * math.sin(x * PI)
	end
	STEP.brannok = function(self, dt, _, G)
		local s, J, d = self.scale, self.frames, self.dancing
		local big = self.bare and 1.16 or 1
		for _, side in { "L", "R" } do
			local m, er = self.mag[side], 0
			m.hold = math.max(0, m.hold - dt)
			local g = d and d.keys.mag
			if g and g[3]:find(side) and d.t >= g[1] and d.t < g[2] then
				m.hold = 1
				er = g[4] and d.t >= g[4] and 1 or 0
			elseif m.er > 0.5 and m.hold > 0.55 then
				er = 1
			end
			if m.hold > 0 then
				m.k, m.cool = math.min(1, m.k + dt / 0.12), 0
			elseif m.k > 0 then
				-- остывает, потом осыпается
				m.cool = math.min(1, m.cool + dt / 0.75)
				if m.cool >= 1 then
					m.k = 0
				end
			end
			m.er += (er - m.er) * math.min(1, dt * (er > m.er and 26 or 9))
			local fist = G["fist" .. side] * CF(0, -0.28 * s, 0)
			local fall = math.max(0, (m.cool - 0.35) / 0.65)
			for n, name in { "mag", "mag1", "mag2", "mag3", "er" } do
				J[name .. side] = fist
				-- ядро первым, за ним три очереди камней
				local k = n == 1 and snap(m.k * 2.5) or n == 5 and m.k * m.er or snap(m.k * 2.2 - (n - 2) * 0.35)
				local grow = big * (n == 5 and 1.12 * k or 1 + 0.12 * m.er)
				for q, o in self.magAt[name .. side] do
					local show = m.k > 0 and k > 0.02
					local tr = show and 0 or 1
					if o.p.Transparency ~= tr then
						o.p.Transparency = tr
					end
					if show then
						local size, far, drop = grow, 1, 0
						if n == 1 then
							size *= (0.45 + 0.55 * k) * (1 - 0.5 * fall)
						elseif n < 5 then
							size *= (0.35 + 0.65 * math.min(1, k)) * (1 - fall)
							far = 1 + 1.6 * math.max(0, 1 - k) + 0.6 * fall
							drop = fall * fall * (1.5 + n * 0.5)
						end
						size = math.max(size, 0.02)
						o.p.Size = o.size * size
						local at = o.off.Position + V(0, 0.28 * s, 0)
						self.offsets[o.i] = CF(at * (n == 1 and grow or n == 5 and size or far * grow)) * (drop > 0 and fist.Rotation:Inverse() * CF(0, -drop * s, 0) * fist.Rotation or CF())
						if o.lava then
							local hot = 1 - m.cool
							local beat = 0.25 + 0.2 * math.sin(self.phase * 9 + q + n) + 0.55 * m.er
							o.p.Color = ASH:Lerp(WARM:Lerp(LAVA, math.clamp(beat, 0, 1)), hot)
							o.p.Material = hot > 0.25 and M.Neon or M.Basalt
						end
					end
				end
			end
		end
	end
	-- катсцена Worldforge: кулаки из магмы, в воздухе они уже шипастые
	local forge = DANCES.forge
	function DANCES.forge(w)
		local keys = forge(w)
		keys.mag = { w * 0.2, w + 1.2, "LR", w * 0.62 }
		return keys
	end

	---------------------------------------------------------------------------
	-- BRAMBLE, Trickshot Sniper: нервный, оглядывается, в деле замирает. Рогатка всегда в правой руке, левая тянет резинку.
	-- Поля позы: pull (натяжение 0..1), jit (дрожь рук 0..1), gog (очки: 0 на лбу, 1 на глазах)
	GRIPS.bramble = { rest = "R" }
	IDLE.bramble = function(self, ph)
		local b, sw = math.sin(ph * 1.2), math.sin(ph * 0.5)
		-- время от времени быстро оглядывается
		local look = math.clamp(math.sin(ph * 0.33) * 6, -1, 1)
		return {
			y = -0.09 + 0.025 * b, lean = 0.08 + 0.015 * b, head = 0.04, tw = 0.1 * look, roll = 0.02 * sw, sL = 0.13, sR = 0.13, lL = 0.1, lR = -0.08, kL = 0.16, kR = 0.12,
			aL = 0.55 + 0.04 * b, oL = 0.12, eL = 1.35, iL = 0.5, aR = 0.12 + 0.03 * b, oR = 0.26, eR = 0.55, wpR = 0.15, wyR = 0.35, wrR = 1.35, jit = 0.15,
		}
	end
	WALK.bramble = function(_, w, _, sw)
		-- бежит, пригнувшись, рогатка наготове
		w.lean, w.aR, w.oR, w.eR, w.wpR, w.wyR, w.wrR = 0.3, 0.2 + sw * 0.5, 0.2, 1.2, 0.7, 0.3, 1.2
		w.aL, w.eL = -sw * 1.0, 1.35
		return w
	end
	JAB.bramble = function(_, side)
		if side > 0 then
			-- щелчок из рогатки в упор: растянул и сразу отпустил
			return {
				K(0, { y = -0.1, lean = 0.02, tw = -0.45, head = 0, aR = 1.45, oR = 0.1, eR = 0.2, wpR = 1.5, wrR = 0, aL = 1.35, oL = 0.35, eL = 1.9, iL = 0.2, pull = 1, lL = 0.4, lR = -0.35, sL = 0.14, sR = 0.16 }),
				K(0.07, { y = -0.16, lean = 0.16, tw = -0.55, head = 0, aR = 1.6, oR = 0.0, eR = 0, wpR = 1.15, wrR = 0, aL = 0.9, oL = 0.9, eL = 1.7, pull = 0, lL = 0.5, lR = -0.42, sL = 0.14, sR = 0.16 }),
				K(0.13, { y = -0.13, lean = -0.02, tw = -0.8, head = 0.05, aR = 1.8, oR = 0.05, eR = 0.15, wpR = 1.75, wrR = 0, aL = 0.6, oL = 1.05, eL = 1.5, pull = 0, lL = 0.46, lR = -0.4, sL = 0.14, sR = 0.16 }),
				K(0.24, { y = -0.1, lean = 0.04, tw = -0.35, aR = 1.3, oR = 0.1, eR = 0.6, wpR = 1.4, wrR = 0.3, aL = 0.7, oL = 0.4, eL = 1.6, lL = 0.36, lR = -0.32, sL = 0.14, sR = 0.16 }),
			}
		end
		-- рукоятью сверху, как молотком
		return {
			K(0, { y = -0.02, lean = -0.14, tw = -0.4, head = 0.1, aR = 2.6, oR = 0.25, eR = 1.2, wpR = 2.4, wrR = 0.8, aL = 0.7, oL = 0.4, eL = 1.3, lL = 0.3, lR = -0.28, sL = 0.14, sR = 0.16 }),
			K(0.07, { y = -0.24, lean = 0.36, tw = 0.45, head = -0.1, aR = 1.25, oR = -0.05, eR = 0.2, wpR = -0.2, wrR = 0.8, aL = -0.3, oL = 0.5, eL = 1.2, lL = 0.55, lR = -0.45, sL = 0.14, sR = 0.16 }),
			K(0.13, { y = -0.28, lean = 0.44, tw = 0.75, head = -0.14, aR = 0.95, oR = -0.1, eR = 0.25, wpR = -0.7, wrR = 0.8, aL = -0.45, oL = 0.5, eL = 1.1, lL = 0.58, lR = -0.48, sL = 0.14, sR = 0.16 }),
			K(0.24, { y = -0.18, lean = 0.26, tw = 0.35, head = -0.06, aR = 0.9, oR = 0.05, eR = 0.5, wpR = -0.3, wrR = 1.0, aL = 0, oL = 0.4, eL = 1.3, lL = 0.42, lR = -0.36, sL = 0.14, sR = 0.16 }),
		}
	end
	MAKE.bramble = function(self)
		self.back, self.holdArm, self.kick, self.slack = true, "R", 1, { p = {}, o = {}, n = 2, damp = 0.88, grav = 40 }
		self.gear.pouch, self.gear.bandL, self.gear.bandR = true, true, true
		self.pouch = add(self, "pouch", V(0.32, 0.26, 0.2), CF(), "5E4030")
		self.bands = { add(self, "bandL", V(0.055, 0.055, 1), CF(), "C9A468"), add(self, "bandR", V(0.055, 0.055, 1), CF(), "C9A468") }
		self.shot = add(self, "pouch", V(0.17, 0.17, 0.17), CF(0, 0, -0.12), "8E949C", { shape = Enum.PartType.Ball, mat = M.Metal })
		self.gogK = 0
	end
	STEP.bramble = function(self, dt, P, G)
		local s, J, ph = self.scale, self.frames, self.phase
		local jit = (P.jit or 0) * 0.05
		if jit > 0.001 then
			J.handR *= ANG(math.sin(ph * 41) * jit, 0, math.cos(ph * 37) * jit)
		end
		-- резинка: от концов вилки к кармашку. Натянута: кармашек в левой руке. Нет: петля свисает и качается
		self.kick = math.min(1, self.kick + dt / 0.07)
		local tipL, tipR = (J.handR * CF(-0.42 * s, 0, -1.4 * s)).Position, (J.handR * CF(0.42 * s, 0, -1.4 * s)).Position
		local mid = (tipL + tipR) / 2
		local hang = chainStep(self.slack, mid, math.min(dt, 1 / 30), 1.0 * s)[2]
		local pull = math.clamp((P.pull or 0) * math.sqrt(self.kick), 0, 1)
		local hand = (G.fistL * CF(0, -GRIP * s, 0)).Position
		local rest = hang
		if (P.pull or 0) > 0.02 or self.kick < 1 then
			rest = mid + (J.handR.UpVector * 0.35 * s)
		end
		local at = rest:Lerp(hand, pull)
		local to = mid - at
		J.pouch = CFrame.lookAt(at, at + (to.Magnitude > 0.02 and to or V(0, 0, -1)), math.abs(to.Unit.Y) > 0.97 and J.handR.UpVector or UP)
		for i, tip in { tipL, tipR } do
			local len = math.max(0.05, (at - tip).Magnitude)
			local thin = (0.075 - 0.03 * pull) * s
			self.bands[i].Size = V(thin, thin, len)
			J[i == 1 and "bandL" or "bandR"] = CFrame.lookAt((tip + at) / 2, at + V(0, 0.001, 0), J.handR.RightVector)
			self.bands[i].Color = Color3.fromHex("C9A468"):Lerp(Color3.fromHex("FFE9A8"), pull)
		end
		-- очки: со лба на глаза
		local g = P.gog or 0
		self.gogK += (g - self.gogK) * math.min(1, dt * 20)
		J.gog = J.head * CF(0, 0.3 * s, 0) * ANG(-0.52 * self.gogK, 0, 0) * CF(0, (-0.36 * self.gogK) * s, -0.02 * self.gogK * s)
	end
	---------------------------------------------------------------------------
	-- SELKA, Gravity Swordsman: опирается на трость, глаза закрыты, прислушивается. Клинок выходит только для удара.
	-- Состояния: rest (трость целиком в правой), iai (ножны в левой у бедра, клинок в них, поле out: насколько вышел 0..1), draw (клинок в правой)
	ITEMS.selka = { cane = { rest = true }, handR = { iai = true, draw = true }, sheath = { iai = true, draw = true } }
	GRIPS.selka = { rest = "R", iai = "LR", draw = "LR" }
	AFTER.selka = { 0.9, "draw" }
	local CANE = 2.38 -- от середины хвата до конца трости
	-- ножны в левой руке у бедра, концом назад
	local function scabbard(P)
		P.aL, P.oL, P.eL, P.iL, P.wpL, P.wyL = 0.1, 0.24, 1.15, 0.35, -0.35, 2.75
		return P
	end
	IDLE.selka = function(self, ph)
		local b, sw = math.sin(ph * 0.7), math.sin(ph * 0.3)
		local P = {
			y = -0.04 + 0.015 * b, lean = 0.07 + 0.01 * b, head = -0.1 + 0.02 * b, tw = 0.05, roll = 0.03 * math.max(0, sw), sL = 0.07, sR = 0.07, lL = 0.02, lR = -0.02,
			aL = 0.05, oL = 0.16, eL = 0.35, iL = 0.3, aR = 0.42, oR = 0.16, eR = 0.62, iR = -0.1, wyR = -0.12, wrR = 0,
		}
		-- конец трости стоит на земле, как бы ни качалась рука
		local J, s = self.frames, self.scale
		local h = J.handR and self.feetAt and (J.handR.Position.Y - self.feetAt.Y) or 2.1 * s
		P.wpR = -math.asin(math.clamp(h / (CANE * s), 0.5, 1))
		if self.held == "draw" then
			P.aR, P.oR, P.eR, P.wpR, P.wyR = 0.2, 0.3, 0.35, -0.75, -0.5
			scabbard(P)
		end
		return P
	end
	WALK.selka = function(self, w, ph, sw)
		-- скользит ровно: корпус почти не качается, трость сзади вдоль руки
		w.lean, w.tw, w.head, w.y = 0.16, 0.06 * sw, -0.06, math.abs(math.cos(ph)) * 0.08 - 0.08
		w.lL, w.lR = sw * 0.68 + 0.1, -sw * 0.68 + 0.1
		w.aR, w.oR, w.eR, w.wpR, w.wyR = 0.1 + 0.14 * sw, 0.24, 0.7, -0.35, -2.75
		w.aL, w.eL = -sw * 0.45, 0.7
		return self.held == "draw" and scabbard(w) or w
	end
	JAB.selka = function(_, side)
		-- два коротких разреза: из ножен слева направо и сразу обратно. Двигается почти одна кисть, ступни скользят на полшага
		if side > 0 then
			return {
				anime = true, quiet = true, chain = "arm", hits = { { 0.07, 0.07, 0.3 } }, steps = { { 0.06, "R", 0.4 } },
				K(0, scabbard({ y = -0.1, lean = 0.1, tw = 0.75, head = -0.16, aR = 0.85, oR = -0.6, eR = 1.15, wpR = 0.1, wyR = 2.1, wrR = 1.3, lL = 0.1, lR = -0.05, sL = 0.1, sR = 0.12 })),
				K(0.07, scabbard({ y = -0.2, z = -0.3, lean = 0.16, tw = -0.3, head = -0.2, aR = 1.42, oR = 0.45, eR = 0.02, wpR = 0.08, wyR = -0.7, wrR = 1.5, lR = 0.42, lL = -0.34, sL = 0.1, sR = 0.14 }), "snap"),
				K(0.15, scabbard({ y = -0.2, z = -0.32, lean = 0.15, tw = -0.4, head = -0.2, aR = 1.36, oR = 0.8, eR = 0.02, wpR = 0.1, wyR = -1.25, wrR = 1.5, lR = 0.42, lL = -0.34, sL = 0.1, sR = 0.14 }), "hold"),
				K(0.24, scabbard({ y = -0.12, z = -0.1, lean = 0.08, tw = -0.3, head = -0.14, aR = 1.0, oR = 0.8, eR = 0.3, wpR = -0.1, wyR = -1.4, wrR = 1.2, lR = 0.26, lL = -0.24, sL = 0.1, sR = 0.12 }), "out"),
			}
		end
		return {
			anime = true, quiet = true, chain = "arm", hits = { { 0.07, 0.07, 0.3 } }, steps = { { 0.06, "L", 0.4 } },
			K(0, scabbard({ y = -0.06, lean = 0.0, tw = -0.85, head = -0.08, aR = 2.0, oR = 0.8, eR = 0.8, wpR = 0.9, wyR = -1.0, wrR = 0.3, lL = 0.05, lR = -0.05, sL = 0.1, sR = 0.12 })),
			K(0.07, scabbard({ y = -0.2, z = -0.3, lean = 0.2, tw = 0.2, head = -0.2, aR = 1.3, oR = -0.1, eR = 0.05, wpR = -0.1, wyR = 0.35, wrR = 0.4, lL = 0.42, lR = -0.34, sL = 0.1, sR = 0.14 }), "snap"),
			K(0.15, scabbard({ y = -0.2, z = -0.32, lean = 0.22, tw = 0.36, head = -0.2, aR = 0.95, oR = -0.3, eR = 0.15, wpR = -0.7, wyR = 0.9, wrR = 0.4, lL = 0.42, lR = -0.34, sL = 0.1, sR = 0.14 }), "hold"),
			K(0.24, scabbard({ y = -0.12, z = -0.1, lean = 0.14, tw = 0.2, head = -0.14, aR = 0.75, oR = -0.15, eR = 0.45, wpR = -0.8, wyR = 0.6, wrR = 0.4, lL = 0.26, lR = -0.24, sL = 0.1, sR = 0.12 }), "out"),
		}
	end
	MAKE.selka = function(self)
		self.iaiW, self.caneTip = true, CANE
		self.back, self.holdArm = true, "R"
		blades(self, { R = "handR" })
		local z = self.blades.R[1].Size.Z / 2
		self.trail = streak(self, self.blades.R[1], V(0, 0, z * 0.4), V(0, 0, -z), "FFFFFF", "8A3CF0", 0.18)
		self.robeA = { F = 0, B = 0 }
	end
	-- насколько руки уже на мече: тянутся за 0.16 с (или one[4]) до того, как он появился в ножнах, и отпускают быстро
	function Rig:iaiWeight(d)
		local best = 0
		local h = d and d.keys.hold
		for _, one in h and (type(h[1]) == "number" and { h } or h) or {} do
			if one[3] == "iai" then
				best = math.max(best, (one[1] <= 0 and 1 or ss(one[1] - (one[4] or 0.16), one[1], d.t)) * (1 - ss(one[2] - (one[5] and 0 or 0.03), one[2] + (one[5] or 0.09), d.t)))
			end
		end
		return best
	end
	STEP.selka = function(self, dt, P)
		local s, J, d = self.scale, self.frames, self.dancing
		-- обе ладони на одном мече: ножны и клинок лежат на прямой между ними, поэтому клинок всегда входит ровно в устье
		local grab = self.held and self:iaiWeight(d) or 0
		if grab > 0 then
			local way = J.handL.Position - J.handR.Position
			local far = way.Magnitude
			if far > 0.3 * s then
				local up = J.handL.UpVector
				up = math.abs(up:Dot(way) / far) > 0.95 and J.root.LookVector or up
				J.handL = CF(J.handL.Position) * J.handL.Rotation:Lerp(CFrame.lookAt(Vector3.zero, way, up), grab)
				-- ладони сошлись ближе, чем позволяет рукоять: ножны чуть проскользнули в левой
				J.handL *= CF(0, 0, -math.max(0, (SHUT + (self.bare and THICK * 2 or 0)) * s - far) * grab)
			end
		end
		if self.bare then
			-- у скина игрока кисть толще: рукоять и устье ножен выходят из неё наружу
			J.handL *= CF(0, 0, THICK * s)
		end
		J.cane, J.sheath = J.handR, J.handL
		if self.held == "iai" then
			-- клинок лежит в ножнах: смотрит туда же, куда они, рукоять в правой ладони
			J.handR = CF(J.handR.Position) * J.handL.Rotation
		elseif d and self.held == "draw" then
			-- окно с one[4]: клинок доворачивается к ножнам заранее, пока рука тянется, и не прыгает в них
			for _, one in type(d.keys.hold) == "table" and d.keys.hold or {} do
				if type(one) == "table" and one[4] and d.t < one[1] and d.t > one[1] - one[4] * 0.55 then
					J.handR = CF(J.handR.Position) * J.handR.Rotation:Lerp(J.handL.Rotation, ss(one[1] - one[4] * 0.55, one[1], d.t))
				end
				-- пятое число: столько секунд клинок ещё смотрит вдоль ножен, из которых вышел
				if type(one) == "table" and one[5] and d.t >= one[2] and d.t < one[2] + one[5] then
					J.handR = CF(J.handR.Position) * J.handL.Rotation:Lerp(J.handR.Rotation, ss(one[2], one[2] + one[5], d.t))
				end
			end
		end
		if self.bare then
			J.handR *= CF(0, 0, -THICK * s)
			J.cane = J.handR
		end
		if (self.tipK or 0) > 0.01 then
			-- конец трости ровно в своей точке: ладонь чуть скользит по рукояти, а не трость по земле
			local at = J.handR.Position
			local to = self.tipAt - at
			local up = math.abs(to.Unit:Dot(J.handR.UpVector)) > 0.95 and J.root.LookVector or J.handR.UpVector
			local cane = CFrame.lookAt(self.tipAt, self.tipAt + to, up) * CF(0, 0, CANE * s)
			J.cane = J.cane:Lerp(cane, self.tipK)
		end
		self.mouthAt = (J.sheath * CF(0, 0, MOUTH * s)).Position -- устье ножен: отсюда выходит клинок
		-- полы халата идут за коленями: передняя за той ногой, что впереди, задняя за той, что сзади
		local pel = J.pelvis
		local front, back = 0, 0
		for _, side in { "L", "R" } do
			for _, at in { J["shin" .. side].Position, J["foot" .. side].Position } do
				local q = pel:PointToObjectSpace(at)
				local down = math.max(0.4 * s, -q.Y - 0.7 * s)
				front = math.max(front, math.atan2(-q.Z - 0.2 * s, down)) -- запас 0.2: у края пола уже, колено не должно её проколоть
				back = math.max(back, math.atan2(q.Z - 0.24 * s, down))
			end
		end
		local A = self.robeA
		A.F += (math.min(front, 1.5) - A.F) * math.min(1, dt * (front > A.F and 45 or 16)) -- открывается сразу, опадает мягко
		A.B += (math.min(back, 1.5) - A.B) * math.min(1, dt * (back > A.B and 36 or 14))
		-- подол качается к той ноге, что впереди
		local lead = pel:PointToObjectSpace(J.footL.Position).Z - pel:PointToObjectSpace(J.footR.Position).Z
		A.S = (A.S or 0) + (math.clamp(lead / s * 0.05, -0.07, 0.07) - (A.S or 0)) * math.min(1, dt * 10)
		J.robeF = pel * CF(0, -0.7 * s, -0.45 * s) * ANG(A.F, 0, A.S)
		J.robeB = pel * CF(0, -0.7 * s, 0.45 * s) * ANG(-A.B, 0, A.S)
	end
	---------------------------------------------------------------------------
	-- NPC у дороги: только стойка и приветствие (Life.ENTER), драться им не с кем
	GRIPS.smith, GRIPS.navigator, GRIPS.merchant, GRIPS.inker = { rest = "R" }, { rest = "L" }, { rest = "R" }, { rest = "R" }
	-- кузнец-акула покачивает молотом, широко стоит
	IDLE.smith = function(_, ph)
		local b, tap = math.sin(ph * 0.8), math.max(0, math.sin(ph * 1.6)) ^ 3
		return {
			y = -0.06 + 0.02 * b, lean = 0.02 - 0.03 * b, head = -0.02 + 0.03 * b, tw = 0.12 + 0.05 * math.sin(ph * 0.4), sL = 0.2, sR = 0.2, lL = 0.08, lR = -0.06, kL = 0.05, kR = 0.05,
			aL = -0.3, oL = 0.75, eL = 1.7, iL = 1.1, aR = 0.55 + 0.05 * tap, oR = 0.2, eR = 1.25 + 0.25 * tap, wpR = 0.75 + 0.45 * tap, wyR = 0.35, wrR = 0,
		}
	end
	-- навигатор держит карту перед собой, поглядывает то в неё, то на горизонт
	IDLE.navigator = function(_, ph)
		local b = math.sin(ph * 0.75)
		local far = math.clamp(math.sin(ph * 0.32) * 4, -1, 1) * 0.5 + 0.5 -- 1: смотрит вдаль
		return {
			y = -0.03 + 0.015 * b, lean = 0.05 - 0.08 * far, head = -0.28 + 0.4 * far, tw = -0.12 + 0.2 * far, roll = 0.02 * b, sL = 0.1, sR = 0.13, lR = 0.14, kR = 0.16,
			aL = 0.62, oL = -0.12, eL = 1.15, iL = 0.2, wpL = 0.45, wyL = -0.1, aR = 0.2 + 2.1 * far, oR = 0.3 + 0.35 * far, eR = 1.2 + 0.75 * far, iR = 0.8 * (1 - far),
		}
	end
	-- кот-торговец пританцовывает, показывает дублон и время от времени зовёт к себе поднятой лапой
	IDLE.merchant = function(_, ph)
		local b, sw = math.sin(ph * 1.5), math.sin(ph * 0.75)
		local call = math.clamp(math.sin(ph * 0.42) * 3, 0, 1) -- лапа поднята
		local wave = call * math.max(0, math.sin(ph * 4.2)) -- и машет вниз
		return {
			y = -0.05 + 0.04 * math.abs(sw), lean = 0.08 + 0.02 * b, head = 0.05 * b, tw = 0.16 * sw * (1 - call) - 0.12 * call, roll = 0.05 * sw + 0.05 * call, sL = 0.12, sR = 0.12, lL = 0.06, lR = -0.06, kL = 0.12, kR = 0.12,
			aL = 0.6 + 0.08 * b + 0.95 * call - 0.1 * wave, oL = 0.35 + 0.25 * call, eL = 1.35 + 0.75 * call - 0.8 * wave, iL = 0.7 * (1 - call), aR = 1.05 + 0.08 * b, oR = 0.35, eR = 1.25, wpR = 1.35, wyR = 0.2 * sw, wrR = 0,
		}
	end
	-- мастер чернил показывает чёрный кулак и водит по нему иглой, время от времени поднимает глаза на гостя
	IDLE.inker = function(_, ph)
		local b = math.sin(ph * 0.9)
		local look = math.clamp(math.sin(ph * 0.37) * 4, 0, 1) -- 1: смотрит на гостя, игла в стороне
		local buzz = (1 - look) * math.sin(ph * 9) -- игла мелко дрожит, пока работает
		return {
			y = -0.05 + 0.02 * b, lean = 0.1 - 0.12 * look, head = -0.2 + 0.24 * look, tw = -0.1 + 0.12 * look, roll = 0.03 * b, sL = 0.14, sR = 0.14, lL = 0.06, lR = -0.06, kL = 0.08, kR = 0.08,
			aL = 0.85 + 0.35 * look, oL = 0.2 + 0.2 * look, eL = 1.55 + 0.45 * look, iL = 0.75 * (1 - look), aR = 0.95 - 0.25 * look + 0.02 * buzz, oR = 0.15 + 0.35 * look, eR = 1.35 + 0.03 * buzz, iR = 0.55 * (1 - look),
			wpR = 0.2 + 0.05 * buzz + 0.5 * look, wyR = 0.55 * (1 - look), wrR = 0,
		}
	end
	-- когда меч в руке. Клинок в Moonfall настоящий, а не из света
	for kind, hold in {
		moonfall = function(w) return { w + S.MoonDraw - 0.2, w + S.MoonSheath + 0.1, "draw" } end,
	} do
		local make = DANCES[kind]
		DANCES[kind] = function(w, e)
			local keys = make(w, e)
			keys.hold = hold(w)
			if kind == "moonfall" then
				-- куда смотрит оружие: идёт с тростью концом к земле, клинок к небу, замах за плечо, разрез, в ножны, снова трость
				local cut, sheath = w + S.MoonCut, w + S.MoonSheath
				for _, k in ipairs(keys) do -- только кадры, без hold и free
					local t, P = k[1], k[2]
					P.wpL, P.wyL = -0.35, 2.75
					if t < w + S.MoonDraw - 0.25 or t > sheath + 0.1 then
						P.wpR, P.wyR = -1.2, -0.15
					elseif t < cut - 0.5 then
						P.wpR, P.wyR = 1.5, 0
					elseif t < cut then
						P.wpR, P.wyR, P.wrR = 2.3, -0.5, -0.5
					elseif t < cut + 0.2 then
						P.wpR, P.wyR, P.wrR = -0.15, 1.3, -0.8
					elseif t < cut + 0.6 then
						P.wpR, P.wyR, P.wrR = -0.35, 1.6, -0.8
					else
						P.wpR, P.wyR, P.wrR = -0.35, 2.6, 0
					end
				end
			end
			return keys
		end
	end
end
