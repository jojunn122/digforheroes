-- МОБЫ: солдаты флота в данже (gunner, rifle, saber, bulwark, surgeon; числа и скиллы в Foes.luau), краб из свиты и Coral Colossus. Модели: assets/models/<имя>, правила те же, что у героев.
-- Каждому своё движение: стойка, шаг, удар, боль и смерть. Размеры, скорость и урон считает сервер, здесь только вид.
-- look.beast: кто это. Сетка не готова: то же движение у старого тела из деталей (Rig.new).
-- P в JOINTS-позе: как у героев (a, o, l, lean, tw, head, y, z, roll, flip), плюс свои суставы зверя.
return function(Rig, tools)
	local CF, V, ANG = CFrame.new, Vector3.new, CFrame.Angles
	local sin, cos, abs, max, min, clamp, PI = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.pi
	local Moves = tools.Moves
	local MOVE = {}
	-- сколько длится смерть, секунды
	local DIE = { gunner = 1.05, rifle = 0.95, saber = 1.15, bulwark = 1.2, surgeon = 1.05, crab = 0.95, colossus = 2.4 }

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
		self.soldier = look.beast ~= "crab" and look.beast ~= "colossus"
		self.tint = { c1, c2 }
		if self.lit and self.beast ~= "surgeon" then
			-- светящееся красит стихия данжа: глаза, фитиль, очки, трещины. У врача зелье своего цвета, как его лужа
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
		-- накидка и эполеты только у элиты
		if self.spots.rank and not look.elite then
			self:hide("rank", true)
		end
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

	---------------------------------------------------------------------------
	-- СОЛДАТЫ ФЛОТА. Тело из 15 частей, как у героев: локти, колени, кисти. Скелет считает Crew (tools.bones).
	-- Оружие ставит поза, а руки сами дотягиваются до рукояти. P: углы как у героев (a, o, e, i, l, k, s, lean, tw, head, y, z, roll, flip) и место оружия:
	-- gx, gy, gz: вправо, вверх и назад от середины груди, gp: ствол вверх, gt: влево, gr: вокруг себя (в осях героя, а не корпуса)
	local B = tools.bones
	local UP = Vector3.yAxis
	-- где на оружии лежат ладони (оси оружия: вперёд -Z). Нет левой: левая рука свободна
	local HANDS = {
		gunner = { R = V(0, 0, 0), L = V(0, 0.02, -0.78) },
		rifle = { R = V(0, 0, 0), L = V(0, 0.02, -1.3) },
		saber = { R = V(0, 0, 0) },
		bulwark = { R = V(0, 0, 0) },
		surgeon = { R = V(0, -0.1, 0.1), L = V(0, -0.12, -0.92) },
	}
	-- рука side держит палку вдоль dir в точке palm: локоть вниз и наружу
	local function hold(self, side, palm, dir)
		local s, J = self.scale, self.frames
		local x, root = side == "L" and -1 or 1, J.root
		local sh = J["arm" .. side].Position
		local pole = root.RightVector * x * 0.9 - root.UpVector + root.LookVector * -0.2
		local elbow, hand = B.reach(sh, palm, B.ELBOW * s, (B.WRIST + B.GRIP) * s, pole)
		-- кисть обхватывает рукоять: её верх смотрит к локтю
		local y = elbow - hand
		y -= dir * y:Dot(dir)
		y = y.Magnitude > 0.05 and y.Unit or root.UpVector
		elbow, hand = B.reach(sh, palm + y * B.GRIP * s, B.ELBOW * s, B.WRIST * s, pole)
		local front = root.LookVector * 0.6 + root.UpVector * 0.4 - root.RightVector * x * 0.4
		J["arm" .. side], J["fore" .. side] = B.boneAt(sh, elbow, front), B.boneAt(elbow, hand, front)
		J["fist" .. side] = CFrame.fromMatrix(hand, y:Cross(-dir), y, -dir)
	end
	-- Leaden Sky (rig.flat 0..1, ставит client/Leaden): небо вжало солдата лицом в пол, руки и ноги в стороны, оружие рядом. Отпустило: подскочил и снова на ногах
	local PRESSED = { y = -1.62, z = -1.5, flip = -PI / 2, head = 0.45, tilt = 0.3, sL = 0.5, sR = 0.42, kL = 0.12, kR = 0.3, aL = 2.3, oL = 0.75, eL = 0.5, aR = 2.1, oR = 0.85, eR = 0.35, gx = 1.75, gy = 0.7, gz = -0.12, gp = PI / 2, gt = 0 }
	local function pressed(self, P, dt)
		self.flatS = self.flatS or { x = 0, v = 0 }
		local want = self.flat or 0
		Moves.spring(self.flatS, want, dt, 420, 26)
		local x = clamp(self.flatS.x, -0.16, 1)
		if want == 0 and abs(self.flatS.x) + abs(self.flatS.v) * 0.05 < 0.004 then
			self.flatS = nil
			return P
		end
		local u = max(0, x)
		local out = { drop = u > 0.55 }
		for k, v in P do
			if type(v) == "number" then
				out[k] = v * (1 - u) + (PRESSED[k] or 0) * u
			end
		end
		for k, v in PRESSED do
			out[k] = out[k] or v * u
		end
		out.y += 1.6 * max(0, -x) -- отпустило: подскок
		out.roll = (out.roll or 0) + 0.05 * sin(self.phase * 46) * u * want -- пол под ним дрожит
		return out
	end
	local function troop(self, feet, P, dt)
		if dt and (self.flatS or (self.flat or 0) > 0) then
			P = pressed(self, P, dt)
		end
		body(self, feet, P)
		local s, J, root = self.scale, self.frames, self.frames.root
		J.pelvis = root * CF(0, 2 * s, 0) * ANG(-(P.lean or 0) * 0.5, (P.tw or 0) * 0.4, 0) * CF(0, 0.95 * s, 0)
		B.legs(self, root, P)
		for _, side in { "L", "R" } do
			local x = side == "L" and -1 or 1
			J["arm" .. side] *= ANG(0, x * (P["i" .. side] or 0), 0)
			local fore = J["arm" .. side] * CF(0, -B.ELBOW * s, 0) * ANG(max(0, P["e" .. side] or 0), 0, 0)
			J["fore" .. side], J["fist" .. side] = fore, fore * CF(0, -B.WRIST * s, 0)
		end
		-- отдача: оружие назад и вверх, гаснет за четверть секунды
		local kick = self.kickT and max(0, 1 - self.kickT / 0.26) ^ 2 or 0
		local spot = (J.torso * CF(V(P.gx or 0, P.gy or 0, (P.gz or 0) + 0.42 * kick) * s)).Position
		local gun = CF(spot) * root.Rotation * ANG(0, P.gt or 0, 0) * ANG((P.gp or 0) + 0.3 * kick, 0, 0) * ANG(0, 0, P.gr or 0)
		J.gun = gun
		if not P.drop then
			for side, at in HANDS[self.beast] do
				hold(self, side, (gun * CF(at * s)).Position, gun.LookVector)
			end
		end
		self:spot("cap", J.head, ANG(0.05 * sin(self.phase * 1.3), 0, 0.03 * sin(self.phase * 0.9)))
	end
	-- шаг солдата: колено сгибается, пока нога летит вперёд. k: ширина шага, heavy: переваливается
	local function march(ph, w, k, heavy)
		local sw, c = sin(ph), cos(ph)
		return {
			y = (abs(c) * 0.15 - 0.07) * w - 0.05, roll = heavy * sw * w, tw = 0.12 * sw * w,
			lL = (sw * 0.8 * k + 0.1) * w, lR = (-sw * 0.8 * k + 0.1) * w, kL = (0.22 + 1.0 * max(0, c)) * w, kR = (0.22 + 1.0 * max(0, -c)) * w, sL = 0.12 - 0.07 * w, sR = 0.12 - 0.07 * w,
		}
	end
	-- вещь вылетела и упала: из того места, где была в миг смерти (rig:die запоминает). out: куда летит (вправо, вверх, назад), low: на какой высоте лежит, turn: как лежит в осях героя
	local function tumble(self, feet, joint, die, out, low, turn, spin)
		local from, s = self.fell and self.fell[joint], self.scale
		if not from then
			return
		end
		local v = feet:VectorToWorldSpace(out * s)
		local ground = feet.Y + low * s
		-- время полёта до пола, дальше лежит
		local h, g = from.Y - ground, 26 * s
		local land = (v.Y + math.sqrt(max(0, v.Y * v.Y + 2 * g * max(0, h)))) / g
		local t = min(die, land)
		local p = from.Position + v * t - UP * (g * t * t / 2)
		local u = ss(0.2, 1, t / max(0.05, land))
		self.frames[joint] = CF(p) * from.Rotation:Lerp(feet.Rotation * turn, u) * ANG((spin or 0) * u * (1 - u) * 4, 0, 0)
	end
	-- упал: шапка слетает, оружие лежит рядом. side: 1 вправо
	local function fallen(self, feet, die, side)
		tumble(self, feet, "cap", die, V(1.6 * side, 5, 3), 0.3, ANG(-0.25, 1.4 * side, 0), 2.2)
		tumble(self, feet, "gun", die, V(1.5 * side, 3, -1.6), 0.24, ANG(0, -0.9 * side, PI / 2))
	end

	-- POWDER GUNNER: вразвалку, мортира у бедра. Скилл: осел на задней ноге, задрал ствол и выстрелил, отдача толкает брюхо. Смерть: на колени и лицом вниз, бочонок остаётся сверху
	function MOVE.gunner(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 0.3)
		local br = sin(ph * 1.1) * (1 - w)
		local P = march(ph * 1.1, w, 0.75, 0.1)
		mix(P, {
			{ 1, { lean = 0.1 + 0.08 * w, y = 0.02 * br, tw = -0.18, head = 0.06 + 0.04 * sin(ph * 0.7), tilt = 0.08 * sin(ph * 0.5), sL = 0.06, sR = 0.08, gx = 0.42, gy = -0.42 + 0.03 * br, gz = -1.02, gp = 0.22 + 0.03 * br, gt = 0.16, gr = -0.08 } },
			{ a, { y = -0.34, z = 0.3, lean = -0.4, tw = -0.32, head = 0.22, lL = 0.5, lR = -0.34, kL = 0.5, kR = 0.7, gy = 0.34, gz = 0.1, gp = 0.72, gt = -0.12 } },
			{ b, { y = -0.2, z = 0.5, lean = -0.5, tw = 0.1, head = 0.3, lL = 0.62, lR = -0.4, kL = 0.2, kR = 0.5, gy = 0.42, gz = 0.24, gp = 0.86, gt = -0.12 } },
			{ hurt, { z = 0.4, lean = -0.4, tw = 0.3, head = 0.3 } },
		})
		P.roll += 0.03 * sin(ph * 34) * k
		if die then
			-- качнулся, осел на колени и рухнул вперёд: бочонок наверху
			local sit, u = ss(0, 0.3, die), ss(0.28, 0.6, die)
			P = { drop = true, y = -0.75 * sit - 0.72 * u, z = -1.2 * u, lean = -0.3 * sit * (1 - u) + 0.25 * u, flip = -1.36 * u, head = 0.5 * sit - 0.3 * u, kL = 1.7 * sit * (1 - 0.7 * u), kR = 1.6 * sit * (1 - 0.7 * u), lL = 0.35 * sit * (1 - u), lR = 0.3 * sit * (1 - u), sL = 0.2, sR = 0.2, aL = 0.4 + 2.2 * u, oL = 0.9 * sit, aR = 0.4 + 2.2 * u, oR = 0.9 * sit, eL = 0.8, eR = 0.8 }
		end
		troop(self, feet, P, not die and dt)
		if die then
			fallen(self, feet, die, 1)
		end
	end

	-- VOLLEY RIFLEMAN: ружьё наискосок у груди, головой водит по сторонам. Скилл: вскинул к плечу, замер, залп. Смерть: отбросило назад, ноги выше головы
	function MOVE.rifle(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 0.3)
		local up = max(a, b, k)
		local br = sin(ph * 1.2)
		local P = march(ph * 1.1, w, 1, 0.03)
		mix(P, {
			{ 1 - up, { lean = 0.03 + 0.14 * w, y = 0.02 * br, tw = 0.1, head = 0.02, tilt = 0.05 * sin(ph * 0.6), lL = 0.06, gx = 0.12, gy = -0.12 + 0.03 * br, gz = -0.8, gp = 0.86, gt = 0.62, gr = 0.2 } },
			{ up, { y = -0.22, z = 0.12, lean = 0.12, tw = -0.55, head = -0.06, tilt = -0.16, lL = 0.5, lR = -0.42, kL = 0.45, kR = 0.35, gx = 0.62, gy = 0.86, gz = -0.62, gp = 0.0, gt = 0.0 } },
			{ a, { z = 0.1, gp = -0.05 } },
			{ hurt, { z = 0.5, lean = -0.45, tw = 0.3, head = 0.35, gp = 0.5 } },
		})
		P.gt += 0.02 * sin(ph * 1.7) * up
		if die then
			local u, air = ss(0, 0.42, die), sin(min(1, die / 0.44) * PI)
			local kick = (1 - ss(0.45, 0.8, die)) * u
			P = { drop = true, y = 1.0 * air - 1.62 * u, z = 2.2 * u, flip = PI / 2 * u + 0.3 * air, head = -0.4 * u, aL = 1.4 + 1.2 * u, oL = 0.9 * u, aR = 1.4 + 1.1 * u, oR = 1.0 * u, eL = 0.4, eR = 0.5, lL = 0.9 * air + 0.3 * sin(die * 26) * kick, lR = 0.5 * air - 0.3 * sin(die * 26) * kick, kL = 0.6 * air + 0.2, kR = 0.9 * air + 0.1, sL = 0.18, sR = 0.2 }
		end
		troop(self, feet, P, not die and dt)
		if die then
			fallen(self, feet, die, -1)
		end
	end

	-- SABER LIEUTENANT: дуэльная стойка боком, левая рука за спиной. Скилл: присел, отвёл саблю к уху, ладонь вперёд, и пролетел насквозь. Промахнулся: пыхтит, опёршись на колено. Смерть: воткнул саблю, осел и завалился набок
	function MOVE.saber(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 0.26)
		local t = self.actT
		local tired = t and ss(self.actW + 0.45, self.actW + 0.7, t) * (1 - ss(self.actW + 1.15, self.actW + 1.4, t)) or 0
		local br = sin(ph * 1.3)
		local P = march(ph * 1.15, w, 1.05, 0.03)
		mix(P, {
			{ 1, { lean = 0.02 + 0.2 * w, y = -0.06 + 0.02 * br, tw = 0.42 - 0.2 * w, head = 0.02, lL = -0.24 * (1 - w), lR = 0.3 * (1 - w), kL = 0.16, kR = 0.14,
				aL = -0.5, oL = 0.3, iL = 0.7, eL = 1.5, gx = 1.12, gy = -0.36 + 0.05 * br, gz = -0.92, gp = 0.46 + 0.06 * sin(ph * 1.7), gt = 0.18 } },
			{ a, { y = -0.5, z = 0.55, lean = 0.16, tw = -1.35, head = 0.08, lL = 0.95, lR = -0.95, kL = 0.8, kR = 0.5, aL = 2.0, oL = -0.1, iL = -0.6, eL = -1.4, gx = -0.02, gy = 1.12, gz = 0.95, gp = -0.52, gt = -0.12 } },
			{ b, { y = -0.52, z = -1.0, lean = 0.5, tw = 0.62, head = 0.34, lL = -0.95, lR = 0.95, kL = 0.05, kR = 0.8, aL = -0.7, oL = 0.6, iL = -0.6, eL = -1.3, gx = -0.5, gy = 1.0, gz = -0.72, gp = -0.44, gt = -0.18 } },
			{ tired, { y = -0.3, lean = 0.5 + 0.08 * sin(ph * 5), tw = -0.2, head = -0.25 + 0.1 * sin(ph * 5), tilt = 0.1, aL = 1.3, oL = -0.1, iL = -0.6, eL = -0.6, gy = -0.2, gp = -1.3 } },
			{ hurt, { z = 0.5, lean = -0.45, tw = 0.3, head = 0.35, gp = 0.4 } },
		})
		P.gt += 0.03 * sin(ph * 38) * k
		if die then
			local sit, u = ss(0, 0.3, die), ss(0.42, 0.75, die)
			P = { drop = u > 0, y = -0.86 * sit - 0.6 * u, lean = 0.5 * sit * (1 - u), head = -0.4 * sit, roll = -1.45 * u, lL = -0.2 * sit, lR = 0.9 * sit * (1 - 0.5 * u), kL = 1.9 * sit * (1 - 0.4 * u), kR = 1.5 * sit * (1 - 0.4 * u), aL = 0.5, oL = 0.3 + 0.7 * u, eL = 0.9, aR = 0.9, oR = 0.3, eR = 0.7, gx = 0.4, gy = 0.05, gz = -1.05, gp = -1.45, gt = 0 }
		end
		troop(self, feet, P, not die and dt)
		if die then
			local J, s, u = self.frames, self.scale, ss(0.42, 0.75, die)
			if u > 0 then
				-- сабля осталась стоять в полу и медленно кренится
				J.gun = feet * CF(V(0.4, 2.35 - 0.25 * u, -1.55) * s) * ANG(-1.45, 0, 0) * ANG(0, 0.35 * u, 0)
			end
			tumble(self, feet, "cap", die, V(1.2, 4, -4.2), 0.3, ANG(-0.2, 1, 0), -2)
		end
	end

	-- BULWARK GUARD: идёт за щитом, якорь на плече. Скилл: отвёл щит, вскинул якорь над головой и вогнал в пол. Смерть: рухнул навзничь, как стена, щит упал сверху
	function MOVE.bulwark(self, dt, feet, w, ph, hurt, die)
		local J, s = self.frames, self.scale
		local a, b, k = acting(self, 0.34)
		local br = sin(ph * 0.8)
		local sw = sin(ph * 0.85)
		local P = march(ph * 0.85, w, 0.62, 0.07)
		mix(P, {
			{ 1, { lean = 0.1 + 0.06 * w, y = 0.02 * br, tw = 0.24, head = 0.04, sL = 0.1, sR = 0.1, lL = 0.16 * (1 - w), lR = -0.14 * (1 - w), kR = 0.12, gx = 1.36, gy = -0.1 + 0.03 * br, gz = -0.62, gp = 2.05 + 0.03 * br, gt = -0.12 } },
			{ a, { y = 0.04, z = 0.25, lean = -0.4, tw = -0.6, head = 0.26, lL = 0.36, lR = -0.3, kR = 0.4, gx = -0.42, gy = 2.0, gz = 0.5, gp = 0.1, gt = 0.12 } },
			{ b, { y = -0.5, z = -0.45, lean = 0.62, tw = 0.24, head = 0.1, lL = 0.62, lR = -0.6, kL = 0.8, kR = 0.4, gx = -0.86, gy = -0.12, gz = -0.92, gp = -2.42, gt = 0.12 } },
			{ hurt, { z = 0.16, lean = -0.12, head = 0.12 } },
		})
		P.roll += 0.02 * sin(ph * 30) * k
		if die then
			local u, rock = ss(0.1, 0.55, die), 1 - ss(0.55, 1, die)
			P = { drop = true, y = 0.12 * sin(min(1, die / 0.3) * PI) - 1.5 * u + 0.12 * abs(sin((die - 0.55) * 11)) * (die > 0.55 and rock or 0), z = 1.6 * u, flip = PI / 2 * u, head = -0.2 * u, aL = 0.6 + 0.8 * u, oL = 1.2 * u, aR = 0.6 + 0.9 * u, oR = 1.1 * u, eL = 0.3, eR = 0.4, lL = 0.5 * u * rock, lR = 0.3 * u * rock, kL = 0.5 * u, kR = 0.3 * u, sL = 0.2, sR = 0.22 }
		end
		troop(self, feet, P, not die and dt)
		-- щит: закрывает спереди, в скилле уходит вбок. Удар в щит (rig:clang) отбрасывает его к телу
		local cl = self.clangT and max(0, 1 - self.clangT / 0.22) or 0
		if die then
			tumble(self, feet, "gun", die, V(3, 2, -1), 0.24, ANG(0, -0.9, PI / 2))
			tumble(self, feet, "shield", die, V(-1.2, 1.5, -2.4), 0.24, ANG(-PI / 2, 0, 0.35))
		else
			local open = max(a, b)
			local at = J.root * CF(V(-0.62 - 0.95 * open, 2.42 + 0.05 * br + 0.05 * abs(sw) * w + 0.2 * open, -1.55 + 0.3 * cl + 0.65 * open) * s) * ANG(0.08 + 0.05 * hurt, 0.16 + 1.05 * open, 0.03 * sw * w)
			J.shield = at
			hold(self, "L", (at * CF(0, 0, 0.12 * s)).Position, at.UpVector)
		end
	end

	-- FLEET SURGEON: сутулится, встряхивает шприц. Скилл: вскинул шприц-ружьё навесом и выстрелил пробиркой. Лечение (rig:heal): шприц вверх, вторая рука зовёт. Смерть: закрутило волчком, сел и откинулся
	function MOVE.surgeon(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 0.28)
		local h = self.healT and ss(0, 0.16, self.healT) * (1 - ss(0.5, 0.8, self.healT)) or 0
		local br = sin(ph * 1.4)
		-- раз в пару секунд трясёт шприц и смотрит на просвет
		local shake = max(0, sin(ph * 0.45)) ^ 6 * (1 - w) * (1 - max(a, b, h))
		local P = march(ph * 1.15, w, 0.9, 0.04)
		mix(P, {
			{ 1, { lean = 0.2 + 0.1 * w, y = -0.04 + 0.02 * br, tw = -0.12, head = 0.12 + 0.03 * br, tilt = 0.1 * sin(ph * 0.5), gx = 0.4, gy = -0.3 + 0.03 * br, gz = -0.92, gp = 0.42, gt = 0.34 } },
			{ shake, { head = 0.18, tilt = 0.16, gy = 0.5, gp = 0.75 + 0.12 * sin(ph * 16), gt = 0.3 } },
			{ a, { y = -0.26, z = 0.3, lean = -0.34, tw = -0.4, head = 0.1, lL = 0.45, lR = -0.4, kL = 0.4, kR = 0.5, gy = 0.7, gz = 0.15, gp = 0.4, gt = -0.3 } },
			{ b, { y = -0.1, z = 0.1, lean = -0.1, tw = -0.3, lL = 0.4, lR = -0.35, kL = 0.2, kR = 0.2, gy = 0.8, gz = -0.05, gp = 0.42, gt = -0.3 } },
			{ h, { y = 0.12, lean = -0.4, head = 0.3, gy = 1.2, gp = 1.0, gt = -0.3 } },
			{ hurt, { z = 0.5, lean = -0.45, tw = 0.3, head = 0.35 } },
		})
		P.roll += 0.03 * sin(ph * 33) * k
		if die then
			local u, turn = ss(0.3, 0.65, die), ss(0, 0.5, die)
			P = { drop = true, yaw = PI * 2 * turn, y = 0.3 * sin(min(1, die / 0.35) * PI) - 1.62 * u, z = 0.7 * u, flip = 1.35 * u, lean = 0.5 * u * (1 - u), head = 0.3 * u, aL = 0.6 + 0.8 * u, oL = 1.2 * turn, aR = 0.6 + 0.8 * u, oR = 1.2 * turn, eL = 0.6, eR = 0.6, lL = 1.1 * u, lR = 0.8 * u, kL = 0.9 * u, kR = 0.6 * u, sL = 0.25, sR = 0.2 }
		end
		troop(self, feet, P, not die and dt)
		if die then
			fallen(self, feet, die, -1)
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
		for _, k in { "biteT", "roarT", "dieT", "actT", "clangT", "kickT", "healT" } do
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
		if (self.beast == "bulwark" or self.beast == "colossus") and Rig.onBeat then
			local now = sin(self.phase * (self.beast == "bulwark" and 0.85 or 0.7))
			if self.walkW > 0.5 and was * now < 0 then
				Rig.onBeat(self, "step", self.beast == "bulwark" and 0.7 or 1.3, now > 0 and "R" or "L")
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
	-- выстрел: отдача
	function Rig:kick()
		self.kickT = 0
	end
	-- врач лечит своих
	function Rig:heal()
		self.healT = 0
	end
	-- где конец ствола (Fx оттуда пускает снаряд). far: сколько вперёд от правой ладони
	function Rig:muzzle(far, up)
		local g = self.frames.gun
		return g and (g * CF(0, (up or 0) * self.scale, -far * self.scale)).Position or nil
	end
	-- умер. Вернёт, сколько секунд ещё показывать (0: своей смерти нет, убрать сразу)
	function Rig:die()
		if self.dieT then
			return 0
		elseif self.beast then
			self.dieT = 0
			self.fell = table.clone(self.frames) -- откуда падают шапка и оружие
			return DIE[self.beast]
		elseif self.crewOn or self.titanOn then
			return self:show("fall") and 1.1 or 0
		end
		return 0
	end
end
