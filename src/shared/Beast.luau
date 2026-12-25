-- ЗВЕРИ: мобы данжа (fuse, quill, skewer, shellback, inky; числа и скиллы в Foes.luau), краб из свиты и Coral Colossus. Модели: assets/models/<имя>, правила те же, что у героев.
-- Каждому своё движение: стойка, шаг, удар, боль и смерть. Размеры, скорость и урон считает сервер, здесь только вид.
-- look.beast: кто это. Сетка не готова: то же движение у старого тела из деталей (Rig.new).
-- P в JOINTS-позе: как у героев (a, o, l, lean, tw, head, y, z, roll, flip), плюс свои суставы зверя.
return function(Rig, tools)
	local CF, V, ANG = CFrame.new, Vector3.new, CFrame.Angles
	local sin, cos, abs, max, min, clamp, PI = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.pi
	local Moves = tools.Moves
	local MOVE = {}
	-- сколько длится смерть, секунды
	local DIE = { fuse = 0.9, quill = 0.85, skewer = 0.95, shellback = 1.2, inky = 1.0, crab = 0.95, colossus = 2.4 }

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
				p.Color = self.beast == "colossus" and c1 or c2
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
	-- скилл моба: замах ровно столько, сколько горит красная зона (rig:act(w)), потом удар. a: замах 0..1, b: удар, держится hold и гаснет, k: дрожь перед ударом
	local function acting(self, hold)
		local t, w = self.actT, self.actW
		if not t or t > w + hold + 0.45 then
			return 0, 0, 0
		end
		return ss(0, w * 0.7, t) * (1 - ss(w - 0.05, w + 0.03, t)), ss(w - 0.04, w + 0.05, t) * (1 - ss(w + hold, w + hold + 0.4, t)), ss(w * 0.5, w, t) * (t < w and 1 or 0)
	end
	-- замах, удар, стойка: на сколько сдвинуть каждый угол
	local function mix(P, list)
		for _, e in list do
			if e[1] ~= 0 then
				for k, v in e[2] do
					P[k] = (P[k] or 0) + v * e[1]
				end
			end
		end
		return P
	end

	-- FUSE RAT: семенит, сгорбившись под бочонком. Скилл: присел, занёс бомбу за голову и метнул всем телом. Смерть: кувырком назад, лапы дёргаются
	function MOVE.fuse(self, dt, feet, w, ph, hurt, die)
		local J = self.frames
		local fast = ph * 1.25
		local sw, c = sin(fast), abs(cos(fast))
		local a, b, k = acting(self, 0.16)
		local sniff = sin(ph * 2.3) * (1 - w) * (1 - a)
		local P = mix({
			y = -0.12 + 0.16 * c * w + 0.03 * sniff, lean = 0.34 + 0.12 * w, tw = 0.14 * sw * w, head = 0.3 + 0.05 * sniff, tilt = 0.12 * sin(ph * 0.7) * (1 - w), roll = 0.06 * sw * w,
			lL = sw * 1.0 * w + 0.18 * (1 - w), lR = -sw * 1.0 * w - 0.14 * (1 - w), sL = 0.12, sR = 0.12,
			aL = 0.8 + 0.12 * sniff - 0.4 * sw * w, oL = 0.24, aR = 0.55 + 0.06 * sin(ph * 1.7), oR = 0.36,
		}, {
			{ a, { y = -0.3, z = 0.45, lean = -0.62, tw = -0.95, head = -0.12, lL = 0.55, lR = -0.4, aL = 0.7, oL = 0.35, aR = 2.55, oR = 0.1 } },
			{ b, { y = 0.1, z = -0.75, lean = 0.62, tw = 0.95, head = -0.15, lL = 0.75, lR = -0.75, aL = -1.5, oL = 0.5, aR = 1.3, oR = -0.45 } },
			{ hurt, { z = 0.5, lean = -0.5, tw = 0.3, head = 0.4, oL = 0.4, oR = 0.4 } },
		})
		P.roll += 0.05 * sin(ph * 30) * k
		if die then
			local u, kick = ss(0, 0.45, die), 1 - ss(0.5, 0.85, die)
			P = { y = 1.1 * sin(min(1, die / 0.4) * PI) - 1.2 * u, z = 1.7 * u, flip = PI / 2 * u + 0.25 * sin(min(1, die / 0.45) * PI), head = 0.4 * u, aL = 1.3 + u, oL = 1.1 * u, aR = 1.3 + u, oR = 1.1 * u, lL = 0.7 * u + 0.5 * sin(die * 28) * u * kick, lR = 0.7 * u - 0.5 * sin(die * 28) * u * kick, sL = 0.25, sR = 0.25 }
		end
		body(self, feet, P)
		-- бомба улетела из лапы: новая вырастает через полсекунды
		local t = self.actT
		local gone = t and t >= self.actW and 0.04 + 0.96 * ss(self.actW + 0.55, self.actW + 0.85, t) or 1
		if gone ~= self.bombK then
			self.bombK = gone
			self:swell("bomb", V(gone, gone, gone))
		end
		self:spot("bomb", J.armR)
		self:spot("knot", J.head, ANG(0.35 * sin(ph * 2.1) * (0.3 + w) - 0.5 * w - 0.6 * b + 0.4 * a, 0.2 * sin(ph * 1.7), 0))
		self:spot("tailI", J.torso, ANG(0.25 * a - 0.3 * b, 0.45 * sin(ph * 1.6) * (1 + w), 0.15 * sin(ph)))
	end

	-- QUILL URCHIN: переваливается, иглы дышат. Скилл: сжался, иглы прижал, раздулся вдвое и выстрелил. Смерть: сдулся со свистом
	function MOVE.quill(self, dt, feet, w, ph, hurt, die)
		local s, J = self.scale, self.frames
		local a, b, k = acting(self, 0.12)
		local fast = ph * 1.3
		local hop = abs(sin(fast)) * w
		local breathe = sin(ph * 1.4) * 0.03 * (1 - w)
		-- в последний миг перед залпом раздувается
		local puff = k ^ 3
		local big = 1 + breathe - 0.2 * a * (1 - k) + 0.24 * puff - 0.14 * b - 0.12 * hurt
		local tall = 1 - 0.18 * a * (1 - puff) + 0.1 * b
		local root = feet * CF(V(0.05 * sin(ph * 45) * (k + hurt), 0.16 * hop + 0.2 * b, 0.25 * a * (1 - puff) + 0.7 * b + 0.45 * hurt) * s) * ANG(0.1 * a + 0.42 * b + 0.16 * hurt, 0.1 * sin(ph * 0.6) * (1 - w), 0.13 * sin(fast) * w)
		local q = V(big, big * tall, big)
		if die then
			local u = ss(0, 0.6, die)
			local wob = sin(die * 34) * (1 - u)
			root = feet * CF(V(1.3 * sin(die * 9) * u * (1 - u) * 2, 2.6 * sin(min(1, die / 0.55) * PI) * (1 - u * 0.4), 0.9 * u) * s) * ANG(-die * 7 * (1 - u), 0, 0.5 * wob)
			q = V(1 + 0.35 * u, max(0.14, 1.25 - 1.15 * u), 1 + 0.35 * u)
		end
		J.root = root
		self:swell("root", q)
		-- иглы: прижаты в замахе, дыбом в ударе, в походке подрагивают
		local up = 1 + 0.05 * sin(ph * 2.2) - 0.34 * a * (1 - puff) + 0.42 * puff + 0.12 * b + 0.2 * hurt
		if die then
			up = max(0.25, 1 - ss(0, 0.5, die) * 0.7)
		end
		self:swell("spikes", V(up, up, up))
		self:spot("spikes", root, ANG(0.06 * sin(ph * 1.1), 0, 0), V(0, 1.5 * (q.Y - 1), 0))
		for _, side in { -1, 1 } do
			local n = side < 0 and "L" or "R"
			self:spot("legs" .. n, root, ANG(0.55 * sin(fast + (side > 0 and PI or 0)) * w + (die and 0.6 * sin(die * 30) or 0), 0, 0))
		end
	end

	-- SKEWER MARLIN: крадётся шпагой вперёд. Скилл: отвёл корпус назад, присел, вытянулся в струну и пролетел насквозь. Смерть: рыбой об землю
	function MOVE.skewer(self, dt, feet, w, ph, hurt, die)
		local J = self.frames
		local sw, c = sin(ph), abs(cos(ph))
		local a, b, k = acting(self, 0.24)
		-- промахнулся: качается и трясёт головой
		local t = self.actT
		local dizzy = t and ss(self.actW + 0.5, self.actW + 0.7, t) * (1 - ss(self.actW + 1.15, self.actW + 1.4, t)) or 0
		local P = mix({
			y = -0.1 + 0.14 * c * w + 0.04 * sin(ph * 1.6) * (1 - w), lean = 0.22 + 0.2 * w, tw = 0.3 + 0.12 * sw * w, head = 0.16 + 0.04 * sin(ph * 1.3), yaw = 0, roll = 0.05 * sw * w,
			lL = sw * 0.9 * w + 0.3 * (1 - w), lR = -sw * 0.9 * w - 0.3 * (1 - w), sL = 0.12, sR = 0.12,
			aL = -0.25 - 0.5 * sw * w, oL = 0.55 + 0.05 * sin(ph * 1.2), aR = 0.5 + 0.5 * sw * w, oR = 0.4 + 0.05 * sin(ph * 1.2 + 1),
		}, {
			{ a, { y = -0.42, z = 1.0, lean = 0.3, tw = -0.85, head = 0.25, lL = 0.85, lR = -0.75, aL = -0.9, oL = 0.35, aR = -1.5, oR = 0.35 } },
			{ b, { y = 0.35, z = -1.2, lean = 0.92, tw = -0.3, head = 0.98, lL = -0.75, lR = -0.9, aL = -1.15, oL = -0.25, aR = -1.9, oR = -0.1 } },
			{ dizzy, { lean = 0.25, tilt = 0.4 * sin(ph * 6), roll = 0.16 * sin(ph * 5), aL = 0.6, aR = 0.1, head = -0.3 } },
			{ hurt, { z = 0.5, lean = -0.5, tw = 0.3, head = 0.4 } },
		})
		P.tw += 0.05 * sin(ph * 34) * k
		if die then
			local u, flop = ss(0, 0.4, die), 1 - ss(0.4, 0.9, die)
			P = { y = 1.0 * sin(min(1, die / 0.36) * PI) - 1.35 * u + 0.4 * abs(sin(die * 15)) * u * flop, z = 0.6 * u, roll = PI / 2 * u, lean = 0.45 * sin(die * 22) * u * flop, head = 0.5 * sin(die * 22 + 1) * u * flop, aL = 0.4, oL = 1.2 * u, aR = 0.3, oR = 0.2, lL = 0.4 * sin(die * 22) * flop, lR = 0.4 * sin(die * 22) * flop }
		end
		body(self, feet, P)
		self:spot("sail", J.head, ANG(0.1 * sin(ph * 1.8) - 0.55 * b + 0.3 * a + 0.4 * hurt, 0, 0.08 * sin(ph * 2.2)))
		self:spot("tailI", J.torso, ANG(0.2 * a - 0.55 * b, 0.35 * sin(ph * 1.7) * (1 - b) + 0.5 * dizzy * sin(ph * 6), 0))
	end

	-- SHELLBACK: идёт за щитом, каждый шаг тяжёлый. Скилл: отвёл щит, поднял якорь над головой и вогнал в пол. Смерть: на спину, панцирь качается
	function MOVE.shellback(self, dt, feet, w, ph, hurt, die)
		local J = self.frames
		local sw, c = sin(ph * 0.85), abs(cos(ph * 0.85))
		local a, b, k = acting(self, 0.34)
		local br = sin(ph * 0.8)
		local P = mix({
			y = -0.08 + 0.1 * c * w + 0.02 * br, lean = 0.12 + 0.05 * w, tw = -0.34 + 0.08 * sw * w, head = 0.06, roll = 0.07 * sw * w,
			lL = sw * 0.55 * w + 0.14 * (1 - w), lR = -sw * 0.55 * w - 0.18 * (1 - w), sL = 0.12, sR = 0.14,
			aL = 0.55 + 0.04 * br, oL = 0.05, aR = 0.35 - 0.3 * sw * w + 0.05 * br, oR = 0.22,
		}, {
			{ a, { y = 0.12, z = 0.2, lean = -0.36, tw = 0.5, head = 0.24, aL = 0.25, oL = 0.7, aR = 2.6, oR = 0.0, lL = 0.2, lR = -0.12 } },
			{ b, { y = -0.42, z = -0.35, lean = 0.5, tw = 0.5, head = -0.05, aL = -0.3, oL = 0.6, aR = 0.75, oR = -0.2, sL = 0.12, sR = 0.12, lL = 0.3, lR = -0.2 } },
			{ hurt, { z = 0.18, lean = -0.12, head = 0.12, aL = 0.12 } },
		})
		P.roll += 0.025 * sin(ph * 30) * k
		if die then
			local u, rock = ss(0, 0.5, die), 1 - ss(0.5, 1.1, die)
			P = { y = 0.7 * sin(min(1, die / 0.45) * PI) - 0.7 * u, z = 1.1 * u, flip = PI / 2 * u, roll = 0.32 * sin(die * 9) * u * rock, head = 0.5 * u, aL = 0.9 + 0.5 * u, oL = 1.1 * u, aR = 0.9 + 0.6 * u, oR = 1.0 * u, lL = 0.8 * u + 0.4 * sin(die * 20) * u * rock, lR = 0.8 * u - 0.4 * sin(die * 20) * u * rock, sL = 0.2, sR = 0.2 }
		end
		body(self, feet, P)
		-- щит: закрывает спереди, в скилле уходит вбок. Удар в щит (rig:clang) отбрасывает его к телу
		local cl = self.clangT and max(0, 1 - self.clangT / 0.22) or 0
		if die then
			local u = ss(0.05, 0.5, die)
			J.shield = feet * CF(V(1.6 + 0.8 * u, max(0.2, 2.4 + 2 * die - 11 * die * die), -1.2 - 1.2 * u) * self.scale) * ANG(-PI / 2 * u, 0, 0.5 * u)
		else
			local open = max(a, b)
			self:spot("shield", J.torso, ANG(0.1 + 0.04 * br, 0.3 - 1.35 * open, 0.04 * sw * w), V(0.12 * open, 0.05 * br - 0.1 * open, -0.2 + 0.4 * cl + 0.2 * open))
		end
		self:spot("anchor", J.armR, ANG(-0.5 + 0.35 * a - 0.2 * b, 0, 0))
	end

	-- INK JELLY: плывёт над землёй, купол дышит, щупальца волной. Скилл: собралась вверх, щупальца веером, выплеснула. Смерть: сдулась, шляпа упала
	function MOVE.inky(self, dt, feet, w, ph, hurt, die)
		local s, J = self.scale, self.frames
		local a, b, k = acting(self, 0.2)
		local pulse = sin(ph * 1.5)
		local squash = 1 + 0.07 * pulse - 0.16 * a + 0.2 * b - 0.18 * hurt + 0.03 * sin(ph * 30) * k
		local wide = 1 / math.sqrt(squash)
		local float = 0.55 + 0.22 * sin(ph * 0.9) + 0.75 * a - 0.35 * b
		local lean = 0.2 * w - 0.3 * a + 0.36 * b - 0.3 * hurt
		if die then
			local u = ss(0, 0.6, die)
			float = max(-0.35, 0.9 * sin(min(1, die / 0.4) * PI) + 0.5 - 0.9 * u)
			squash, wide, lean = max(0.18, 1.15 - u), 1 + 0.4 * u, 0.2 * sin(die * 18) * (1 - u)
		end
		local root = feet * CF(V(0, float, 0.35 * a - 0.3 * b + 0.45 * hurt) * s) * ANG(-lean, 0.08 * sin(ph * 0.5), 0.07 * sin(ph * 0.8))
		J.root = root
		self:swell("root", V(wide, squash, wide))
		if die then
			local u = ss(0.05, 0.6, die)
			J.hatB = feet * CF(V(0.9 * u, max(0.3, 4.2 + 1.6 * die - 12 * die * die), 0.4 * u) * s) * ANG(0.2, 2 * die, 0.5 * sin(die * 8) * (1 - u))
		else
			self:spot("hatB", root, ANG(0.08 * pulse + 0.2 * a - 0.25 * b, 0, 0.1 * sin(ph * 0.8 + 1)), V(0, 3.8 * (squash - 1) + 0.1 * max(0, -pulse), 0))
		end
		for i, n in { "tentA", "tentB", "tentC" } do
			local q = ph * 1.5 + i * 2.1
			local turn = ANG(0.16 * sin(q) + 0.5 * w - 0.3 * b, 0.22 * sin(q * 0.7) + 1.4 * b * (i - 2), 0.16 * cos(q * 0.8))
			self:spot(n, root, turn, V(0, 2.3 * (squash - 1), 0))
			local flare = 1 + 0.1 * sin(q) + 0.55 * a + 0.3 * b
			local long = 1 - 0.1 * sin(q) - 0.35 * a + 0.12 * b
			if die then
				flare, long = 1 + 0.8 * ss(0, 0.6, die), max(0.2, 1 - ss(0, 0.6, die) * 0.8)
			end
			self:swell(n, V(flare, long, flare))
		end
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
		for _, k in { "biteT", "roarT", "dieT", "actT", "clangT" } do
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
		if (self.beast == "shellback" or self.beast == "colossus") and Rig.onBeat then
			local now = sin(self.phase * (self.beast == "shellback" and 0.85 or 0.7))
			if self.walkW > 0.5 and was * now < 0 then
				Rig.onBeat(self, "step", self.beast == "shellback" and 0.7 or 1.3, now > 0 and "R" or "L")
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
	-- скилл моба: замах w секунд, потом удар. Боссам и героям тут делать нечего
	function Rig:act(w)
		if self.beast then
			self.actT, self.actW = 0, w
		end
	end
	-- удар пришёлся в щит
	function Rig:clang()
		self.clangT = 0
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
