-- ЗВЕРИ: мобы данжа (blob, imp, golem), краб из свиты и Coral Colossus. Модели: assets/models/<имя>, правила те же, что у героев.
-- Каждому своё движение: стойка, шаг, удар, боль и смерть. Размеры, скорость и урон считает сервер, здесь только вид.
-- look.beast: кто это. Сетка не готова: то же движение у старого тела из деталей (Rig.new).
-- P в JOINTS-позе: как у героев (a, o, l, lean, tw, head, y, z, roll, flip), плюс свои суставы зверя.
return function(Rig, tools)
	local CF, V, ANG = CFrame.new, Vector3.new, CFrame.Angles
	local sin, cos, abs, max, min, clamp, PI = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.pi
	local Moves = tools.Moves
	local MOVE = {}
	-- сколько длится смерть, секунды
	local DIE = { blob = 0.75, imp = 0.9, golem = 1.1, crab = 0.95, colossus = 2.4 }

	local function ss(a, b, t)
		local x = clamp((t - a) / (b - a), 0, 1)
		return x * x * (3 - 2 * x)
	end
	-- удар: замах w и сам удар s. hit: когда попал, long: сколько всего
	local function strike(t, hit, long)
		if not t or t >= long then
			return 0, 0
		end
		return ss(0, hit * 0.6, t) * (1 - ss(hit * 0.6, hit, t)), ss(hit * 0.7, hit, t) * (1 - ss(hit + 0.12, long, t))
	end

	function Rig:beastInit(look, c1, c2)
		self.beast = look.beast
		self.tint = { c1, c2 }
		if self.lit then
			-- светящееся красит стихия данжа: глаза, фонарик, трещины
			for _, p in self.lit.gem do
				p.Color = self.beast == "imp" and c2 or c1
			end
			if self.beast == "colossus" then
				self.cracks = self.lit.gem
			end
		end
		self.spots = {}
		for _, f in self.follows or {} do
			self.spots[f.name] = f.at
		end
		self.sizes = {}
		for i, p in self.parts do
			self.sizes[i] = { p.Size, self.offsets[i] }
		end
		self.sway = { x = 0, v = 0 }
	end
	-- сплющить или вытянуть все детали сустава
	function Rig:swell(joint, k)
		for i, j in self.joints do
			if j == joint then
				local o = self.sizes[i]
				self.parts[i].Size = o[1] * k
				self.offsets[i] = CF(o[2].Position * k) * o[2].Rotation
			end
		end
	end
	-- свой сустав зверя: стоит на своём месте у сустава of и повёрнут на turn
	function Rig:spot(name, of, turn, shift)
		if self.spots[name] then
			self.frames[name] = of * CF((self.spots[name] + (shift or Vector3.zero)) * self.scale) * (turn or CF())
		end
	end
	-- обычное тело: корпус, голова, руки и ноги
	local function body(self, feet, P)
		local s, J = self.scale, self.frames
		local h = 2 * s
		local root = feet * CF(0, (P.y or 0) * s + h, (P.z or 0) * s) * ANG(0, P.yaw or 0, 0) * ANG(P.flip or 0, 0, P.roll or 0) * CF(0, -h, 0)
		local torso = root * CF(0, 2 * s, 0) * ANG(-(P.lean or 0), P.tw or 0, 0) * CF(0, 0.95 * s, 0)
		J.root, J.torso = root, torso
		J.head = torso * CF(0, 1.65 * s, 0) * ANG((P.head or 0) + (P.lean or 0) * 0.5, -(P.tw or 0) * 0.5, P.tilt or 0)
		J.legL = root * CF(-0.5 * s, h, 0) * ANG(P.lL or 0, 0, -(P.sL or 0))
		J.legR = root * CF(0.5 * s, h, 0) * ANG(P.lR or 0, 0, P.sR or 0)
		J.armL = torso * CF(-1.4 * s, 0.6 * s, 0) * ANG(P.aL or 0, 0, -(P.oL or 0))
		J.armR = torso * CF(1.4 * s, 0.6 * s, 0) * ANG(P.aR or 0, 0, P.oR or 0)
		J.cape, J.pick, J.hat = torso, J.armR, J.head
	end
	-- развалился: каждый сустав летит и падает сам. u 0..1, pow: как далеко
	local LOOSE = { head = V(0.3, 1.6, -1), armL = V(-2.2, 1, -0.6), armR = V(2.2, 0.8, -0.3), legL = V(-0.8, 0.1, 0.6), legR = V(0.9, 0.1, -0.5), torso = V(0, 0.4, 0.4) }
	local LIE = { head = 0.6, armL = 0.9, armR = 0.9, legL = 0.6, legR = 0.6, torso = 1.0 } -- на какой высоте лежит середина детали
	local function crumble(self, feet, t, pow)
		local s, J = self.scale, self.frames
		for j, d in LOOSE do
			local cf = J[j]
			local x = feet.RightVector * d.X * t * pow * s - feet.LookVector * d.Z * t * pow * s
			local y = max(feet.Position.Y + LIE[j] * s, cf.Position.Y + (d.Y * 5 * t - 16 * t * t) * s)
			J[j] = CF(cf.Position.X + x.X, min(y, cf.Position.Y + d.Y * s), cf.Position.Z + x.Z) * ANG(d.Z * t * 2.4, 0, -d.X * t * 1.3) * cf.Rotation
		end
	end

	---------------------------------------------------------------------------
	-- BILGE BLOB: скачет, как мячик, ведро подпрыгивает на макушке. Удар: вытянулся вперёд и плюхнулся. Смерть: лужа, ведро упало
	function MOVE.blob(self, dt, feet, w, ph, hurt, die)
		local s, J = self.scale, self.frames
		local hop = abs(sin(ph * 0.9))
		local air = hop * w
		local press = (1 - hop) ^ 3 * w
		local a, b = strike(self.biteT, 0.16, 0.55)
		local breathe = sin(ph * 1.6) * 0.04 * (1 - w)
		local sy = 1 + 0.2 * air - 0.28 * press + breathe - 0.3 * a + 0.12 * b - 0.3 * hurt
		local sz = 1 + 0.35 * b
		if die then
			sy = max(0.1, 1 - ss(0, 0.32, die) * 0.9 + 0.35 * sin(min(1, die / 0.12) * PI))
			sz = 1 + 0.55 * ss(0.08, 0.4, die)
		end
		local side = die and sz or 1 / math.sqrt(max(0.4, sy))
		-- Leaden Sky (rig.flat 0..1): расплющен в блин, дрожит, а отпустили: подскочил выше обычного
		local flat = 0
		if self.flatS or (self.flat or 0) > 0 then
			self.flatS = self.flatS or { x = 0, v = 0 }
			Moves.spring(self.flatS, self.flat or 0, dt, 520, 15)
			flat = clamp(self.flatS.x, -0.22, 1.1)
			sy = max(0.1, sy * (1 - 0.66 * flat))
			side *= 1 + 0.55 * flat
			air *= 1 - clamp(flat, 0, 1)
			if self.flat == 0 and abs(self.flatS.x) + abs(self.flatS.v) * 0.05 < 0.004 then
				self.flatS = nil
			end
		end
		J.root = feet * CF(0.06 * sin(ph * 40) * hurt * s, (air * 1.3 + b * 0.5) * s, (0.5 * a - 2.1 * b + 0.4 * hurt) * s) * ANG(-0.35 * b + 0.2 * a, 0, 0.08 * sin(ph * 0.45) * w)
		self:swell("root", V(side, sy, die and side or sz * side))
		-- ведро чуть отстаёт от прыжка
		Moves.spring(self.sway, sy, dt, 260, 14)
		local lift = (self.sway.x - sy) * 1.6
		if die then
			local u = ss(0.05, 0.5, die)
			J.hatB = feet * CF(V(-0.1 - 1.1 * u, max(0.75, 2.1 + 1.2 * die - 12 * die * die), -0.05 + 0.2 * u) * s) * ANG(0, 0, 1.75 * u)
		else
			self:spot("hatB", J.root, ANG(0.1 * lift + 0.3 * a - 0.25 * b, 0, 0.12 * sin(ph * 0.9) + 0.25 * hurt), V(0, 2.1 * (sy - 1) + max(0, lift), 0))
		end
	end

	-- REEF IMP: сгорбленный, подпрыгивает с ноги на ногу, фонарик болтается. Удар: взмах тесаком сверху. Смерть: опрокинулся и дёрнул ногами
	function MOVE.imp(self, dt, feet, w, ph, hurt, die)
		local J = self.frames
		local sw, c = sin(ph), abs(cos(ph))
		local a, b = strike(self.biteT, 0.14, 0.5)
		local P = {
			y = -0.06 + 0.22 * c * w + 0.05 * sin(ph * 2) * (1 - w) - 0.15 * a, z = 0.35 * a - 0.9 * b + 0.5 * hurt, lean = 0.26 + 0.16 * w - 0.35 * a + 0.5 * b - 0.5 * hurt, tw = -0.7 * a + 0.75 * b + 0.12 * sw * w + 0.3 * hurt,
			head = 0.12 + 0.06 * sin(ph * 1.3) + 0.2 * a - 0.2 * b + 0.4 * hurt, tilt = 0.14 * sin(ph * 0.6) * (1 - w), roll = 0.07 * sw * w,
			lL = sw * 0.95 * w + 0.14 * (1 - w), lR = -sw * 0.95 * w - 0.14 * (1 - w) + 0.5 * b, sL = 0.14, sR = 0.14,
			aL = 0.75 + 0.25 * sin(ph * 1.7) * (1 - w) - 0.5 * sw * w - 0.9 * b, oL = 0.45 + 0.2 * hurt, aR = 0.7 + 0.2 * sin(ph * 1.7 + 2) + 2.1 * a + 0.55 * b, oR = 0.4 - 0.5 * b + 0.3 * a,
		}
		if die then
			local u = ss(0, 0.45, die)
			P = { y = 0.9 * sin(min(1, die / 0.4) * PI) - 1.25 * u, z = 1.5 * u, flip = PI / 2 * u, head = 0.4 * u, aL = 1.4 + u, oL = 1.1 * u, aR = 1.4 + u, oR = 1.1 * u, lL = 0.7 * u + 0.5 * sin(die * 26) * u * (1 - ss(0.5, 0.85, die)), lR = 0.7 * u - 0.5 * sin(die * 26) * u * (1 - ss(0.5, 0.85, die)), sL = 0.25, sR = 0.25 }
		end
		body(self, feet, P)
		self:spot("lure", J.head, ANG(0.28 * sin(ph * 1.5) + 0.5 * a - 0.7 * b + 0.6 * hurt, 0, 0.2 * sin(ph * 1.1)))
		self:spot("tailI", J.torso, ANG(0.1 * sin(ph * 1.3), 0.4 * sin(ph * 1.9), 0))
	end

	-- CARGO GOLEM: каждый шаг с грохотом, крышка сундука хлопает. Удар: оба кулака сверху. Смерть: рассыпался на груз
	function MOVE.golem(self, dt, feet, w, ph, hurt, die)
		local J = self.frames
		local sw, c = sin(ph * 0.85), abs(cos(ph * 0.85))
		local a, b = strike(self.biteT, 0.22, 0.75)
		local P = {
			y = 0.12 * c * w + 0.03 * sin(ph) * (1 - w) + 0.15 * a - 0.35 * b, z = 0.25 * a - 0.7 * b + 0.25 * hurt, lean = 0.06 + 0.08 * w - 0.34 * a + 0.5 * b - 0.22 * hurt, tw = 0.22 * sw * w, roll = 0.09 * sw * w,
			head = 0.2 * a - 0.1 * b, lL = sw * 0.6 * w, lR = -sw * 0.6 * w, sL = 0.1 + 0.12 * b, sR = 0.1 + 0.12 * b,
			aL = -sw * 0.5 * w + 0.12 + 0.05 * sin(ph) + 2.6 * a + 0.95 * b, aR = sw * 0.5 * w + 0.12 + 0.05 * sin(ph + 1) + 2.6 * a + 0.95 * b, oL = 0.2 + 0.03 * sin(ph) - 0.25 * b, oR = 0.2 + 0.03 * sin(ph) - 0.25 * b,
		}
		body(self, feet, P)
		local open = 0.05 + 0.05 * sin(ph * 1.2) + 0.12 * (1 - c) * w + 0.75 * a + 0.5 * b + 0.8 * hurt
		if die then
			crumble(self, feet, die, 1)
			open = 1.7 * ss(0, 0.2, die)
		end
		self:spot("lid", J.head, ANG(open, 0, 0))
	end

	-- CANNON CRAB: семенит, клешни щёлкают. Удар: обе клешни вперёд и откат пушки. Смерть: перевернулся на спину
	function MOVE.crab(self, dt, feet, w, ph, hurt, die)
		local s, J = self.scale, self.frames
		local a, b = strike(self.biteT, 0.14, 0.5)
		local fast = ph * (1 + 1.4 * w)
		local root = feet * CF(V(0.12 * sin(fast) * w, 0.05 * sin(ph * 1.5) + 0.12 * abs(sin(fast)) * w - 0.12 * a, 0.35 * a - 1.1 * b + 0.5 * hurt) * s) * ANG(0.14 * a - 0.2 * b + 0.15 * hurt, 0.06 * sin(fast) * w, 0.07 * sin(fast) * w)
		local kick = b
		if die then
			local u = ss(0, 0.4, die)
			root = feet * CF(0, (2.2 * sin(min(1, die / 0.4) * PI) + 2.3 * u) * s, 0) * ANG(0, 0, PI * u)
			fast, w, kick = die * 24, 1 - ss(0.45, 0.8, die), 0
		end
		J.root = root
		for _, side in { -1, 1 } do
			local n = side < 0 and "L" or "R"
			local snap = 0.12 * sin(ph * 1.8 + side) * (1 - w)
			self:spot("claw" .. n, root, ANG(0.25 + snap + 0.55 * a - 0.35 * b, side * (0.2 * sin(ph * 0.9) * (1 - w) - 0.35 * a + 0.5 * b), 0), V(0, 0, 0.2 * a - 0.5 * b))
			self:spot("legs" .. n, root, ANG(0, 0.3 * sin(fast + (side > 0 and PI or 0)) * w, side * (0.04 + 0.12 * max(0, sin(fast * 1 + (side > 0 and 0 or PI))) * w)))
		end
		self:spot("gun", root, ANG(0.05 * sin(ph) - 0.2 * a + 0.25 * kick, 0, 0), V(0, -0.1 * kick, 0.35 * kick))
	end

	-- CORAL COLOSSUS: дышит всей грудью, челюсть ворчит, от шага качается весь. Удар: якорь сверху. Скилл: рёв и оба кулака вниз. Смерть: риф осыпается
	function MOVE.colossus(self, dt, feet, w, ph, hurt, die)
		local J = self.frames
		local br, sw, c = sin(ph * 0.55), sin(ph * 0.7), abs(cos(ph * 0.7))
		local a, b = strike(self.biteT, 0.26, 0.95)
		-- скилл: 0.6 с поднимается и ревёт, потом бьёт вниз
		local k = self.roarT
		local up = k and ss(0, 0.4, k) * (1 - ss(0.5, 0.62, k)) or 0
		local down = k and ss(0.52, 0.64, k) * (1 - ss(0.9, 1.5, k)) or 0
		local P = {
			y = 0.03 * br + 0.1 * c * w - 0.3 * down - 0.1 * b, z = 0.15 * up - 0.35 * down - 0.3 * b, lean = 0.1 + 0.03 * br + 0.05 * w - 0.34 * up + 0.5 * down - 0.16 * a + 0.32 * b - 0.05 * hurt, tw = 0.16 * sw * w - 0.6 * a + 0.5 * b + 0.05 * sin(ph * 0.3), roll = 0.07 * sw * w,
			head = 0.05 * sin(ph * 0.4) + 0.5 * up - 0.1 * down, lL = sw * 0.5 * w + 0.08, lR = -sw * 0.5 * w - 0.08, sL = 0.12 + 0.08 * down, sR = 0.12 + 0.08 * down,
			aL = 0.12 - sw * 0.35 * w + 0.05 * br + 2.5 * up + 0.9 * down - 0.4 * b, oL = 0.24 + 0.05 * br + 0.35 * up - 0.2 * down, aR = 0.2 + sw * 0.3 * w + 0.05 * br + 2.5 * up + 0.9 * down + 2.5 * a + 0.95 * b, oR = 0.22 + 0.05 * br + 0.35 * up - 0.2 * down + 0.2 * a - 0.2 * b,
		}
		if die then
			-- сначала рёв и колени, потом осыпается
			local u = ss(0, 0.8, die)
			P.lean, P.head, P.y, P.aL, P.aR = -0.2 + 0.7 * u, 0.6 * (1 - u), -0.5 * u + 0.05 * sin(die * 60) * (1 - u), 0.9 * (1 - u), 0.9 * (1 - u)
		end
		body(self, feet, P)
		if die and die > 0.8 then
			crumble(self, feet, (die - 0.8) * 0.75, 0.7)
		end
		self:spot("jaw", J.head, ANG(-(0.05 + 0.05 * sin(ph * 0.8) + 0.5 * up + 0.35 * down + 0.3 * a + (die and 0.5 * (1 - ss(0.6, 1, die)) or 0)), 0, 0))
	end

	function Rig:beastStep(dt, feet, speed)
		self.walkW = (self.walkW or 0) + ((speed > 0.5 and 1 or 0) - (self.walkW or 0)) * min(1, dt * 8)
		for _, k in { "biteT", "roarT", "dieT" } do
			if self[k] then
				self[k] += dt
			end
		end
		local hurt = 0
		if self.hurtT then
			self.hurtT += dt
			local u = self.hurtT / 0.32
			if u >= 1 then
				self.hurtT = nil
			else
				hurt = (u < 0.15 and u / 0.15 or (1 - (u - 0.15) / 0.85) ^ 2) * (self.hurtK or 1)
			end
		end
		local was = self.stamp or 0
		MOVE[self.beast](self, dt, feet, self.walkW, self.phase, hurt, self.dieT)
		-- тяжёлые топают: пыль под ступнёй в нижней точке шага
		if (self.beast == "golem" or self.beast == "colossus") and Rig.onBeat then
			local now = sin(self.phase * (self.beast == "golem" and 0.85 or 0.7))
			if self.walkW > 0.5 and was * now < 0 then
				Rig.onBeat(self, "step", self.beast == "golem" and 0.7 or 1.3, now > 0 and "R" or "L")
			end
			self.stamp = now
		end
		local d = self.dieT
		if d then
			-- в самом конце тает
			local gone = ss(DIE[self.beast] - 0.3, DIE[self.beast], d)
			if gone > 0 then
				for _, p in self.parts do
					p.Transparency = max(p.Transparency, gone)
				end
			end
		end
		if self.follows then
			self:followStep(dt)
		end
	end
	-- умер. Вернёт, сколько секунд ещё показывать (0: своей смерти нет, убрать сразу)
	function Rig:die()
		if self.dieT then
			return 0
		elseif self.beast then
			self.dieT = 0
			return DIE[self.beast]
		elseif self.crewOn or self.titanOn then
			return self:show("fall") and 1.1 or 0
		end
		return 0
	end
end
