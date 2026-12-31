-- МОБЫ: пустые в масках из мира 2 (grinner, jackal, maw, longarm, weeper) и солдаты флота в данже (gunner, rifle, saber, bulwark, surgeon; числа и скиллы в Foes.luau), матрос из команды Morrow и он сам, Morrow, the Crimson King. Модели: assets/models/<имя>, правила те же, что у героев.
-- Каждому своё движение: стойка, шаг, удар, боль и смерть. Размеры, скорость и урон считает сервер, здесь только вид.
-- look.beast: кто это. Сетка не готова: то же движение у старого тела из деталей (Rig.new).
-- P в JOINTS-позе: как у героев (a, o, l, lean, tw, head, y, z, roll, flip), плюс свои суставы зверя.
return function(Rig, tools)
	local CF, V, ANG = CFrame.new, Vector3.new, CFrame.Angles
	local sin, cos, abs, max, min, clamp, PI = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.pi
	local Moves = tools.Moves
	local MOVE = {}
	-- сколько длится смерть, секунды
	local DIE = { gunner = 1.05, rifle = 0.95, saber = 1.15, bulwark = 1.2, surgeon = 1.05, mate = 0.9, morrow = 9.8, colossus = 9.8, grinner = 1.25, jackal = 1.05, maw = 1.4, longarm = 1.5, weeper = 1.3 }
	-- кто топает: частота его шага
	local STEP = { bulwark = 0.85, morrow = 0.62, colossus = 0.42, maw = 0.8, longarm = 0.7 }
	-- у кого стихия данжа не красит свет: у пустых глаза свои
	local HUSK = { grinner = true, jackal = true, maw = true, longarm = true, weeper = true }
	-- не солдаты: своё тело и свои движения
	local OWN = { mate = true, morrow = true, colossus = true }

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
		self.soldier = not OWN[look.beast]
		self.tint = { c1, c2 }
		if self.lit and self.beast ~= "surgeon" and not HUSK[self.beast] then
			-- светящееся красит стихия данжа: глаза, фитиль, очки, трещины. У врача зелье своего цвета, как его лужа
			for _, p in self.lit.gem do
				p.Color = (self.beast == "morrow" or self.beast == "mate" or self.beast == "colossus") and c1 or c2
			end
			if self.beast == "morrow" or self.beast == "colossus" then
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
		if self.beast == "weeper" then
			-- ног у него нет: под балахоном пусто
			for _, j in { "legL", "legR", "shinL", "shinR", "footL", "footR" } do
				self:hide(j, true)
			end
		end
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
	-- ПУСТЫЕ: скелет тот же, а сложены иначе. wide, up: насколько дальше и выше плечи, arm: во сколько раз длиннее рука, head: сдвиг головы (вправо, вверх, назад)
	local BUILD = {
		grinner = { wide = 0.18, up = 0.05, arm = 1.12, head = V(0, 0, -0.22) },
		jackal = { wide = -0.2, up = 0, arm = 1.05, head = V(0, 0, -0.05) },
		maw = { wide = 0.42, up = -0.02, arm = 1.3, head = V(0, -0.12, -0.5) },
		longarm = { wide = 0.06, up = 0.1, arm = 1.85, head = V(0, 0.02, -0.2) },
		weeper = { wide = -0.16, up = 0, arm = 1.1, head = V(0, 0, -0.1) },
	}
	local function troop(self, feet, P, dt)
		if dt and (self.flatS or (self.flat or 0) > 0) then
			P = pressed(self, P, dt)
		end
		body(self, feet, P)
		local s, J, root = self.scale, self.frames, self.frames.root
		local long, husk = 1, BUILD[self.beast]
		if husk then
			long = husk.arm
			J.head *= CF(husk.head * s)
			for _, side in { "L", "R" } do
				local x = side == "L" and -1 or 1
				J["arm" .. side] = J.torso * CF((1.4 + husk.wide) * x * s, (0.6 + husk.up) * s, 0) * ANG(P["a" .. side] or 0, 0, x * (P["o" .. side] or 0))
			end
		end
		J.pelvis = root * CF(0, 2 * s, 0) * ANG(-(P.lean or 0) * 0.5, (P.tw or 0) * 0.4, 0) * CF(0, 0.95 * s, 0)
		B.legs(self, root, P)
		for _, side in { "L", "R" } do
			local x = side == "L" and -1 or 1
			J["arm" .. side] *= ANG(0, x * (P["i" .. side] or 0), 0)
			local fore = J["arm" .. side] * CF(0, -B.ELBOW * long * s, 0) * ANG(max(0, P["e" .. side] or 0), 0, 0)
			J["fore" .. side], J["fist" .. side] = fore, fore * CF(0, -B.WRIST * long * s, 0) * ANG(P["h" .. side] or 0, 0, 0)
		end
		-- отдача: оружие назад и вверх, гаснет за четверть секунды
		local kick = self.kickT and max(0, 1 - self.kickT / 0.26) ^ 2 or 0
		local spot = (J.torso * CF(V(P.gx or 0, P.gy or 0, (P.gz or 0) + 0.42 * kick) * s)).Position
		local gun = CF(spot) * root.Rotation * ANG(0, P.gt or 0, 0) * ANG((P.gp or 0) + 0.3 * kick, 0, 0) * ANG(0, 0, P.gr or 0)
		J.gun = gun
		if not P.drop then
			for side, at in HANDS[self.beast] or {} do
				hold(self, side, (gun * CF(at * s)).Position, gun.LookVector)
			end
		end
		if husk then
			self:spot("cap", J.head)
			return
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

	---------------------------------------------------------------------------
	-- ПУСТЫЕ В МАСКАХ (мир 2, картинка владельца 2026-12-31). Оружия нет: бьют телом. Умирая, теряют маску: она слетает и падает на пол.
	-- frames.gun: откуда вылетает удар (рот, пасть, кисть), туда смотрит Rig:muzzle
	local function husk(self, feet, P, dt, die, fall)
		troop(self, feet, P, not die and dt)
		if die then
			tumble(self, feet, "cap", die, fall or V(0.8, 6, -3.4), 0.42, ANG(-PI / 2 + 0.25, 0.5, 0), 2.4)
		end
	end
	local function heart(ph, k) -- вдох глубже выдоха
		return sin(ph * k) * 0.7 + sin(ph * k * 2) * 0.18
	end

	-- GRIN HOWLER: стоит вразвалку, плечи ходят, голову то и дело склоняет набок. Скилл: втянул воздух, выгнулся назад, руки в стороны, и выплюнул луч изо рта, его самого отталкивает.
	-- Смерть: схватился за маску, рухнул на колени и лицом вниз
	function MOVE.grinner(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 0.6)
		local br = heart(ph, 1.1)
		local tic = max(0, sin(ph * 0.37)) ^ 14 * (1 - max(a, b)) -- резко дёрнул головой
		local P = march(ph * 1.05, w, 0.95, 0.07)
		mix(P, {
			{ 1, { lean = 0.16 + 0.1 * w, y = -0.1 + 0.03 * br, tw = 0.1 * sin(ph * 0.55), head = 0.14 + 0.03 * br, tilt = 0.16 * sin(ph * 0.41) + 0.4 * tic, lL = 0.16 * (1 - w), lR = -0.16 * (1 - w), kL = 0.22, kR = 0.18, sL = 0.12, sR = 0.12,
				aL = 0.2 + 0.05 * br - 0.55 * sin(ph * 1.05) * w, aR = 0.24 - 0.05 * br + 0.55 * sin(ph * 1.05) * w, oL = 0.34 + 0.05 * br, oR = 0.36 + 0.05 * br, eL = 0.62, eR = 0.58, iL = 0.3, iR = 0.3, hL = 0.2, hR = 0.2 } },
			{ a, { y = -0.16, z = 0.42, lean = -0.62, head = 0.56, tilt = 0, lL = 0.5, lR = -0.4, kL = 0.4, kR = 0.6, aL = -0.7, aR = -0.7, oL = 0.7, oR = 0.7, eL = 0.9, eR = 0.9 } },
			{ b, { y = -0.36, z = 0.18, lean = 0.5, head = -0.02, lL = 0.62, lR = -0.6, kL = 0.7, kR = 0.3, aL = -0.95, aR = -0.95, oL = 0.62, oR = 0.62, eL = -0.2, eR = -0.2 } },
			{ hurt, { z = 0.45, lean = -0.45, tw = 0.35, head = 0.35, tilt = 0.3 } },
		})
		P.roll += 0.03 * sin(ph * 36) * k
		P.head += 0.025 * sin(ph * 41) * b
		if die then
			local grab, sit, u = ss(0, 0.22, die), ss(0.25, 0.55, die), ss(0.6, 0.9, die)
			P = { y = -0.85 * sit - 0.62 * u, z = 0.3 * grab - 1.4 * u, lean = -0.45 * grab * (1 - u) + 0.2 * u, flip = -1.36 * u, head = 0.5 * grab * (1 - u) - 0.2 * u, tilt = 0.12 * sin(die * 30) * grab * (1 - sit), kL = 1.8 * sit * (1 - 0.7 * u), kR = 1.6 * sit * (1 - 0.7 * u), lL = 0.3 * sit * (1 - u), lR = 0.2 * sit * (1 - u), sL = 0.2, sR = 0.2,
				aL = 1.7 * grab + 0.7 * u, aR = 1.7 * grab + 0.5 * u, oL = 0.1 + 0.7 * u, oR = 0.1 + 0.8 * u, iL = 0.6 * grab * (1 - u), iR = 0.6 * grab * (1 - u), eL = 1.6 * grab * (1 - 0.7 * u), eR = 1.6 * grab * (1 - 0.6 * u) }
		end
		husk(self, feet, P, dt, die)
		local J, s = self.frames, self.scale
		J.gun = J.head * CF(0, -0.56 * s, -0.55 * s)
	end

	-- JACKAL STALKER: стоит, скрестив руки, только хвост и ткань живые. Бежит, вытянувшись вперёд, руки назад. Скилл: распахнул руки, припал на когти и три раза режет зигзагом, руки меняются.
	-- Смерть: последний оборот и падает на бок
	function MOVE.jackal(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 0.95)
		local t = self.actT and self.actT - self.actW or -1
		local br = heart(ph, 1.2)
		local busy = min(1, max(a, b, w * 1.3, hurt))
		local calm = 1 - busy
		local P = march(ph * 1.35, w, 1.15, 0.03)
		mix(P, {
			{ 1, { lean = 0.04 + 0.42 * w, y = -0.04 + 0.02 * br, tw = -0.14 * calm, head = 0.02 + 0.2 * w + 0.04 * sin(ph * 0.7), tilt = 0.06 * sin(ph * 0.5), sL = 0.08, sR = 0.08, kL = 0.08, kR = 0.08, lL = 0.1 * calm, lR = -0.12 * calm } },
			-- руки скрещены на груди
			{ calm, { aL = 0.72 + 0.03 * br, oL = -0.06, iL = 1.2, eL = 1.72, aR = 0.5 + 0.03 * br, oR = -0.06, iR = 1.2, eR = 1.78 } },
			{ w * (1 - max(a, b)), { aL = -1.0 + 0.1 * sin(ph * 2.7), aR = -1.0 - 0.1 * sin(ph * 2.7), oL = 0.3, oR = 0.3, eL = 0.3, eR = 0.3 } },
			{ a, { y = -0.72, z = 0.5, lean = 0.72, tw = -0.3, head = 0.5, lL = 1.15, lR = -0.7, kL = 1.4, kR = 0.9, sL = 0.12, sR = 0.2, aL = -0.7, aR = -0.8, oL = 1.0, oR = 1.05, eL = 0.5, eR = 0.5, hL = -0.4, hR = -0.4 } },
			{ hurt, { z = 0.55, lean = -0.5, tw = 0.35, head = 0.35, aL = 0.4, aR = 0.3, oL = 0.7, oR = 0.8, eL = 0.8, eR = 0.8 } },
		})
		if b > 0 then
			-- три пролёта: бьёт то правая лапа, то левая
			local n = clamp(math.floor(t / 0.3), 0, 9)
			local q = ss(0.02, 0.13, t - n * 0.3)
			local x = n % 2 == 0 and 1 or -1
			local sw = (q * 2 - 1) * x
			mix(P, { { b, { y = -0.42, z = -0.3, lean = 0.86, tw = 0.85 * sw, head = 0.62, lL = 0.95 * x, lR = -0.95 * x, kL = x > 0 and 0.6 or 0.9, kR = x > 0 and 0.9 or 0.6, aR = x > 0 and 0.4 + 1.5 * q or -0.7, aL = x < 0 and 0.4 + 1.5 * q or -0.7,
				oR = x > 0 and 1.25 - 1.7 * q or 0.6, oL = x < 0 and 1.25 - 1.7 * q or 0.6, eL = 0.3, eR = 0.3, roll = 0.2 * sw } } })
		end
		P.lean += 0.03 * sin(ph * 40) * k
		if die then
			local u, spin = ss(0.3, 0.68, die), ss(0, 0.55, die)
			P = { yaw = -PI * 2 * spin, y = 0.35 * sin(min(1, die / 0.4) * PI) - 1.55 * u, roll = 1.45 * u, lean = 0.3 * (1 - u), head = -0.3 * u, tilt = 0.3 * u, aL = 0.6, aR = 0.7, oL = 1.2 * spin - 0.5 * u, oR = 1.1 * spin, eL = 0.5 + 0.6 * u, eR = 0.6, lL = 0.7 * u, lR = 0.2 * u, kL = 1.1 * u, kR = 0.6 * u, sL = 0.1, sR = 0.2 }
		end
		husk(self, feet, P, dt, die, V(-1.6, 6, -2.6))
		self.frames.gun = self.frames.fistR
	end

	-- HOLLOW MAW: гора, опирается на кулаки, пасть в животе жуёт сама по себе. Скилл: присел, прыгнул выше головы и рухнул брюхом на игрока. Смерть: пасть раскрылась во всю ширь, качнулся и упал на спину
	local LEAP = 0.55 -- столько секунд он в воздухе, как в Foes.List.maw.go
	function MOVE.maw(self, dt, feet, w, ph, hurt, die)
		local a, _, k = acting(self, 0.4)
		local t, W = self.actT, self.actW or 0
		local br = heart(ph, 0.8)
		local sw = sin(ph * 0.8)
		local fly, land = 0, 0
		if t then
			fly = t > W - LEAP and t < W and (t - W + LEAP) / LEAP or 0
			land = ss(W - 0.04, W + 0.03, t) * (1 - ss(W + 0.35, W + 0.8, t))
			a = ss(0, (W - LEAP) * 0.8, t) * (1 - ss(W - LEAP - 0.03, W - LEAP + 0.08, t))
		end
		local air = fly > 0 and sin(min(1, fly * 1.15) * PI * 0.87) or 0
		local chew = 0.12 + 0.1 * max(0, sin(ph * 1.9)) + 0.34 * a + 0.75 * air
		local P = march(ph * 0.8, w, 0.6, 0.1)
		mix(P, {
			{ 1, { lean = 0.3 + 0.04 * br, y = -0.24 + 0.03 * br, head = 0.12, tilt = 0.08 * sin(ph * 0.45), lL = 0.2, lR = 0.1, kL = 0.5, kR = 0.5, sL = 0.2, sR = 0.2,
				aL = 0.42 - 0.4 * sw * w, aR = 0.42 + 0.4 * sw * w, oL = 0.3 + 0.04 * br, oR = 0.3 + 0.04 * br, eL = 0.3, eR = 0.3, iL = 0.2, iR = 0.2 } },
			{ a, { y = -0.62, z = 0.35, lean = 0.32, head = 0.25, lL = 0.5, lR = 0.4, kL = 0.9, kR = 0.9, aL = -1.5, aR = -1.5, oL = 0.35, oR = 0.35, eL = 0.4, eR = 0.4 } },
			{ air, { lean = -0.5, head = 0.3, lL = 0.7, lR = 0.55, kL = 0.9, kR = 0.9, aL = 1.9, aR = 1.9, oL = 0.5, oR = 0.5 } },
			{ land, { y = -0.7, z = -0.5, lean = 0.95, head = 0.55, lL = 0.95, lR = 0.9, kL = 1.0, kR = 1.0, sL = 0.35, sR = 0.35, aL = 0.75, aR = 0.75, oL = 0.7, oR = 0.7 } },
			{ hurt, { z = 0.2, lean = -0.25, head = 0.25 } },
		})
		P.y += 5.2 * air
		P.roll += 0.03 * sin(ph * 34) * k * (fly > 0 and 0 or 1)
		if die then
			local open, u, rock = ss(0, 0.25, die), ss(0.4, 0.8, die), 1 - ss(0.8, 1.2, die)
			chew = 1.1 * open
			P = { y = 0.1 * open - 1.35 * u + 0.12 * abs(sin((die - 0.8) * 11)) * (die > 0.8 and rock or 0), z = -0.2 * open + 1.7 * u, lean = 0.3 - 0.5 * open, flip = PI / 2 * u, head = 0.4 * open - 0.6 * u, roll = 0.07 * sin(die * 26) * open * (1 - u), aL = 0.4 + 0.9 * open, aR = 0.4 + 0.9 * open, oL = 0.4 + 0.8 * u, oR = 0.4 + 0.8 * u, eL = 0.7 * (1 - u), eR = 0.7 * (1 - u), lL = 0.5 * u * rock, lR = 0.3 * u * rock, kL = 0.5, kR = 0.4, sL = 0.25, sR = 0.25 }
		end
		husk(self, feet, P, dt, die, V(0.6, 8, -4))
		local J, s = self.frames, self.scale
		self:spot("jaw", J.torso, ANG(-chew, 0, 0), V(0, -0.1 * chew, 0))
		J.gun = J.torso * CF(0, -0.35 * s, -1.15 * s)
	end

	-- LONG REACH: великан сутулится, руки качаются до земли. Скилл: вскинул обе руки и вогнал в пол по плечи, под игроком одна за другой вырастают ладони. Держит, пока бьёт. Смерть: ноги подломились, сел и завалился вперёд
	function MOVE.longarm(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 1.5)
		local br = heart(ph, 0.8)
		local sw = sin(ph * 0.7)
		local P = march(ph * 0.7, w, 0.85, 0.08)
		mix(P, {
			{ 1, { lean = 0.3 + 0.08 * w + 0.03 * br, y = -0.06 + 0.03 * br, tw = 0.08 * sin(ph * 0.4), head = 0.26, tilt = 0.1 * sin(ph * 0.33), kL = 0.16, kR = 0.16, lL = 0.12 * (1 - w), lR = -0.1 * (1 - w),
				aL = 0.32 + 0.1 * sin(ph * 0.6) - 0.6 * sw * w, aR = 0.32 - 0.1 * sin(ph * 0.6) + 0.6 * sw * w, oL = 0.16 + 0.03 * br, oR = 0.16 + 0.03 * br, eL = 0.22, eR = 0.22, hL = 0.15, hR = 0.15 } },
			{ a, { y = 0.12, z = 0.3, lean = -0.62, head = 0.34, lL = 0.42, lR = -0.36, kR = 0.3, aL = 2.5, aR = 2.5, oL = 0.18, oR = 0.18, eL = 0.5, eR = 0.5, hL = -0.5, hR = -0.5 } },
			{ b, { y = -0.72, z = -0.2, lean = 0.72, head = 0.62, lL = 0.95, lR = -0.4, kL = 1.25, kR = 1.0, aL = 0.62 + 0.05 * sin(ph * 23), aR = 0.62 + 0.05 * sin(ph * 23 + 2), oL = 0.22, oR = 0.22, eL = -0.2, eR = -0.2 } },
			{ hurt, { z = 0.35, lean = -0.35, tw = 0.3, head = 0.3 } },
		})
		P.roll += 0.02 * sin(ph * 32) * (k + 0.5 * b)
		if die then
			local sway, sit, u = ss(0, 0.3, die), ss(0.3, 0.62, die), ss(0.75, 1.08, die)
			P = { y = -0.95 * sit - 0.5 * u, z = 0.35 * sway - 1.3 * u, lean = 0.3 - 0.75 * sway * (1 - u), flip = -1.36 * u, head = 0.3 + 0.4 * sway * (1 - u), roll = 0.12 * sin(die * 13) * sway * (1 - sit), kL = 1.9 * sit * (1 - 0.7 * u), kR = 1.8 * sit * (1 - 0.7 * u), lL = 0.35 * sit * (1 - u), lR = 0.25 * sit * (1 - u), sL = 0.2, sR = 0.2, aL = 0.3 + 2.3 * u, aR = 0.3 + 2.1 * u, oL = 0.25 + 0.3 * sway, oR = 0.25 + 0.4 * sway, eL = 0.3, eR = 0.4 }
		end
		husk(self, feet, P, dt, die, V(-1, 5, -3.6))
		self.frames.gun = self.frames.fistR
	end

	-- HOLLOW WEEPER: парит, ног не видно, руки сложены у груди, голова склонена, нимб медленно ходит туда-сюда. Скилл: раскинул руки, взлетел, нимб закрутился, и слёзы ушли на игрока.
	-- Лечит (rig:heal): поднял руки к небу. Смерть: балахон опадает, как пустой, маска остаётся последней
	function MOVE.weeper(self, dt, feet, w, ph, hurt, die)
		local a, b, k = acting(self, 0.6)
		local h = self.healT and ss(0, 0.16, self.healT) * (1 - ss(0.5, 0.85, self.healT)) or 0
		local br = heart(ph, 0.9)
		local calm = 1 - max(a, b, h)
		local P = {
			y = 0.62 + 0.16 * sin(ph * 0.9), lean = 0.06 + 0.3 * w, tw = 0.08 * sin(ph * 0.5), roll = 0.04 * sin(ph * 0.7), head = -0.22, tilt = 0.22 + 0.05 * sin(ph * 0.6),
			-- ноги поджаты под балахон
			lL = 0.5, lR = 0.5, kL = 1.5, kR = 1.5, sL = 0, sR = 0, z = 0,
			aL = 0, aR = 0, oL = 0, oR = 0, eL = 0, eR = 0, iL = 0, iR = 0, hL = 0, hR = 0,
		}
		mix(P, {
			{ calm, { aL = 0.85 + 0.05 * br, aR = 0.8 + 0.05 * br, oL = 0.02, oR = 0.02, iL = 0.6, iR = 0.6, eL = 1.5, eR = 1.55, hL = -0.3, hR = -0.3 } },
			{ a, { y = 0.75, lean = -0.4, head = 0.5, tilt = -0.2, aL = 0.5, aR = 0.5, oL = 1.35, oR = 1.35, eL = 0.4, eR = 0.4, hL = -0.8, hR = -0.8 } },
			{ b, { y = 0.35, z = -0.3, lean = 0.3, head = 0.26, tilt = -0.2, aL = 1.75, aR = 1.75, oL = 0.32, oR = 0.32, eL = 0.05, eR = 0.05, hL = 0.5, hR = 0.5 } },
			{ h, { y = 0.55, lean = -0.3, head = 0.55, tilt = -0.2, aL = 2.6, aR = 2.6, oL = 0.45, oR = 0.45, eL = 0.35, eR = 0.35 } },
			{ hurt, { z = 0.6, lean = -0.5, tw = 0.35, head = 0.4 } },
		})
		P.roll += 0.03 * sin(ph * 35) * k
		if die then
			local up, u = ss(0, 0.3, die), ss(0.35, 0.95, die)
			P = { y = 0.62 + 0.5 * up - 2.5 * u, yaw = 1.6 * u, lean = -0.5 * up + 0.8 * u, head = 0.6 * up - 0.9 * u, tilt = 0.3 * u, lL = 0.6, lR = 0.6, kL = 1.7, kR = 1.7, aL = 1.2 * up + 1.5 * u, aR = 1.2 * up + 1.3 * u, oL = 1.1 * up - 0.4 * u, oR = 1.1 * up - 0.3 * u, eL = 0.3, eR = 0.4 }
		end
		husk(self, feet, P, dt, die, V(0.3, 2.5, -1.6))
		local J, s = self.frames, self.scale
		-- нимб отстаёт от тела и крутится, когда колдует
		self.haloA = (self.haloA or 0) + (dt or 0) * (0.25 + 7 * max(a, b) + 4 * h)
		local d = die and ss(0.2, 0.8, die) or 0
		self:spot("halo", J.torso, ANG(0.1 * sin(ph * 0.8) - 1.2 * d, 0, 0.14 * sin(ph * 0.45) + self.haloA), V(0, 0.08 * sin(ph * 1.1 + 1) + 0.35 * max(a, h) - 1.6 * d, 0.1))
		J.gun = J.torso * CF(0, 0.35 * s, -1.2 * s)
	end

	-- МАТРОС из команды Morrow: сгорбленный, подпрыгивает с ноги на ногу. Удар: взмах тесаком сверху. Смерть: опрокинулся и дёрнул ногами. Узел банданы качается сам
	function MOVE.mate(self, dt, feet, w, ph, hurt, die)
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
	end

	-- MORROW, THE CRIMSON KING: живой человек, стоит как хозяин палубы. Сабля опущена остриём к земле, шинель на плечах дышит сама (followStep).
	-- Каждому скиллу своя поза: Rig:perform(имя, w), удар ровно через w секунд. Поза = числа body и ещё: eL eR (локоть), kL kR (колено),
	-- wp wy wr: сабля в кисти (0 поперёк предплечья, минус: к земле; влево; крен).
	-- Кадр: { доля времени до удара, приход, поза }. После 1 время идёт в секундах: 1.3 это 0.3 с после удара
	local REST = { lean = 0.03, tw = 0.14, head = 0.02, lL = 0.14, lR = -0.12, sL = 0.14, sR = 0.16, kL = 0.12, kR = 0.06, aL = 0.12, oL = 0.3, eL = 0.55, aR = 0.3, oR = 0.42, eR = 0.45, wp = -1.02, wy = -0.12, wr = 0, y = 0, z = 0, roll = 0, yaw = 0, tilt = 0 }
	local ACTS = {
		-- King's Cleave: сабля за голову двумя руками и в землю
		cleave = {
			{ 0.55, "slow", { lean = -0.24, tw = -0.3, aR = 2.75, oR = -0.05, eR = 0.75, wp = 0.1, wy = 0, aL = 2.65, oL = -0.35, eL = 0.8, lL = 0.55, lR = -0.35, kL = 0.5, y = 0.06, z = 0.25, head = 0.2 } },
			{ 0.9, "slow", { lean = -0.36, tw = -0.4, aR = 3.0, oR = -0.08, eR = 0.95, wp = 0.35, wy = 0, aL = 2.9, oL = -0.4, eL = 1.0, lL = 0.62, lR = -0.4, kL = 0.6, y = 0.1, z = 0.32, head = 0.28 } },
			{ 1, "snap", { lean = 0.74, tw = 0.24, aR = 1.0, oR = -0.2, eR = 0.05, wp = -0.72, wy = 0.1, aL = 1.05, oL = -0.45, eL = 0.1, lL = 0.85, lR = -0.75, kL = 1.05, kR = 0.35, y = -0.46, z = -0.6, head = 0.4 } },
			{ 1.4, "hold", { lean = 0.78, tw = 0.28, aR = 0.95, oR = -0.2, eR = 0.05, wp = -0.76, wy = 0.1, aL = 1.0, oL = -0.45, eL = 0.1, lL = 0.85, lR = -0.75, kL = 1.05, kR = 0.35, y = -0.48, z = -0.6, head = 0.36 } },
		},
		-- Returning Crescent: замах у левого бедра и режущий взмах наружу, лезвие само улетает вперёд
		crescent = {
			{ 0.55, "slow", { lean = 0.16, tw = 0.85, aR = 0.95, oR = -0.75, eR = 1.2, wp = -1.2, wy = 1.0, aL = 0.5, oL = 0.7, eL = 0.9, lL = -0.3, lR = 0.5, kR = 0.6, y = -0.24, head = 0.1 } },
			{ 0.9, "slow", { lean = 0.22, tw = 1.1, aR = 1.0, oR = -0.85, eR = 1.35, wp = -1.3, wy = 1.25, aL = 0.4, oL = 0.9, eL = 1.0, lL = -0.36, lR = 0.6, kR = 0.75, y = -0.34, head = 0.14 } },
			{ 1, "snap", { lean = 0.1, tw = -0.95, aR = 1.75, oR = 1.05, eR = 0.05, wp = -1.35, wy = -0.35, aL = -0.3, oL = 0.9, eL = 0.5, lL = 0.65, lR = -0.5, kL = 0.6, y = -0.26, z = -0.3, head = 0.05 } },
			{ 1.8, "hold", { lean = 0.06, tw = -1.1, aR = 1.9, oR = 1.25, eR = 0.1, wp = -1.3, wy = -0.45, aL = -0.3, oL = 0.95, eL = 0.55, lL = 0.62, lR = -0.48, kL = 0.55, y = -0.22, z = -0.25, head = 0.05 } },
		},
		-- сабля к небу, оттуда бьют чёрные молнии (Black Thunder, Thunder Spiral)
		raise = {
			{ 0.6, "slow", { lean = -0.16, tw = -0.3, aR = 2.95, oR = 0.12, eR = 0.15, wp = -1.25, wy = 0, aL = -0.2, oL = 0.7, eL = 0.5, lL = 0.3, lR = -0.25, head = 0.4, y = 0.05 } },
			{ 1, "over", { lean = -0.24, tw = -0.36, aR = 3.1, oR = 0.1, eR = 0.02, wp = -1.4, wy = 0, aL = -0.3, oL = 0.9, eL = 0.35, lL = 0.34, lR = -0.3, head = 0.55, y = 0.12 } },
			{ 2, "slow", { lean = -0.2, tw = -0.32, aR = 3.0, oR = 0.12, eR = 0.06, wp = -1.35, wy = 0, aL = -0.26, oL = 0.85, eL = 0.4, lL = 0.32, lR = -0.28, head = 0.45, y = 0.08 } },
		},
		-- Deck Cutter: широкий взмах слева направо у самой земли
		rows = {
			{ 0.6, "slow", { lean = 0.2, tw = -0.95, aR = 0.9, oR = 1.3, eR = 0.5, wp = -1.2, wy = -0.9, aL = 1.2, oL = 0.1, eL = 1.1, lL = 0.5, lR = -0.35, kL = 0.5, y = -0.28 } },
			{ 0.92, "slow", { lean = 0.26, tw = -1.2, aR = 0.8, oR = 1.5, eR = 0.6, wp = -1.2, wy = -1.1, aL = 1.3, oL = 0.1, eL = 1.2, lL = 0.56, lR = -0.4, kL = 0.6, y = -0.38 } },
			{ 1, "snap", { lean = 0.5, tw = 1.0, aR = 1.15, oR = -0.35, eR = 0.02, wp = -1.3, wy = 0.6, aL = 0.1, oL = 1.0, eL = 0.4, lL = -0.45, lR = 0.75, kR = 0.85, y = -0.46, z = -0.2, head = 0.25 } },
			{ 1.5, "over", { lean = 0.42, tw = 1.25, aR = 1.05, oR = -0.6, eR = 0.15, wp = -1.3, wy = 0.8, aL = 0.05, oL = 1.0, eL = 0.5, lL = -0.42, lR = 0.7, kR = 0.8, y = -0.42, head = 0.2 } },
		},
		-- King's Pressure: сабля остриём в палубу, грудь вперёд, от него идёт давление. Три толчка
		aura = {
			{ 0.55, "slow", { lean = 0.34, tw = 0, aR = 1.2, oR = 0.05, eR = 1.1, wp = -2.1, wy = 0.1, aL = 1.2, oL = 0.05, eL = 1.1, lL = 0.3, lR = -0.2, kL = 0.5, kR = 0.3, y = -0.3, head = -0.4 } },
			{ 0.92, "slow", { lean = 0.42, tw = 0, aR = 1.25, oR = 0, eR = 1.2, wp = -2.1, wy = 0.1, aL = 1.25, oL = 0, eL = 1.2, lL = 0.32, lR = -0.22, kL = 0.6, kR = 0.36, y = -0.38, head = -0.5 } },
			{ 1, "snap", { lean = -0.34, tw = 0, aR = 0.35, oR = 1.05, eR = 0.25, wp = -0.9, wy = -0.3, aL = 0.35, oL = 1.05, eL = 0.25, lL = 0.14, lR = -0.14, sL = 0.42, sR = 0.42, y = -0.1, head = 0.5 } },
			{ 2.7, "slow", { lean = -0.26, tw = 0, aR = 0.3, oR = 0.95, eR = 0.3, wp = -0.95, wy = -0.3, aL = 0.3, oL = 0.95, eL = 0.3, lL = 0.14, lR = -0.14, sL = 0.42, sR = 0.42, y = -0.12, head = 0.36 } },
		},
		-- сабля указывает вперёд: залп корабля, корабль, команда
		command = {
			{ 0.55, "slow", { lean = -0.12, tw = -0.6, aR = 2.7, oR = 0.3, eR = 0.35, wp = -1.1, wy = 0, aL = 0.3, oL = 0.7, eL = 1.3, lL = 0.3, lR = -0.35, y = 0.05, head = 0.15 } },
			{ 0.88, "slow", { lean = -0.18, tw = -0.75, aR = 2.95, oR = 0.3, eR = 0.35, wp = -1.1, wy = 0, aL = 0.3, oL = 0.8, eL = 1.4, lL = 0.34, lR = -0.4, y = 0.08, head = 0.2 } },
			{ 1, "snap", { lean = 0.24, tw = 0.75, aR = 1.6, oR = 0.0, eR = 0, wp = -1.5, wy = 0, aL = -0.4, oL = 0.7, eL = 0.8, lL = -0.45, lR = 0.65, kR = 0.6, y = -0.2, z = -0.3, head = 0.1 } },
			{ 2.2, "slow", { lean = 0.2, tw = 0.7, aR = 1.62, oR = 0.03, eR = 0.03, wp = -1.5, wy = 0, aL = -0.35, oL = 0.7, eL = 0.8, lL = -0.42, lR = 0.6, kR = 0.55, y = -0.18, z = -0.25, head = 0.1 } },
		},
		-- Black Sky: поднимает саблю двумя руками, небо чернеет, и рубит вниз
		sky = {
			{ 0.25, "slow", { lean = -0.2, tw = 0, aR = 2.85, oR = -0.12, eR = 0.3, wp = -1.15, wy = 0, aL = 2.85, oL = -0.3, eL = 0.3, lL = 0.3, lR = -0.3, sL = 0.25, sR = 0.25, y = 0.05, head = 0.5 } },
			{ 0.93, "slow", { lean = -0.32, tw = 0, aR = 3.1, oR = -0.14, eR = 0.1, wp = -1.3, wy = 0, aL = 3.1, oL = -0.32, eL = 0.1, lL = 0.34, lR = -0.34, sL = 0.25, sR = 0.25, y = 0.14, head = 0.65 } },
			{ 1, "snap", { lean = 0.7, tw = 0.1, aR = 1.0, oR = -0.2, eR = 0.05, wp = -0.75, wy = 0.1, aL = 1.05, oL = -0.45, eL = 0.1, lL = 0.85, lR = -0.7, kL = 1.05, kR = 0.4, y = -0.48, z = -0.4, head = 0.4 } },
			{ 1.7, "hold", { lean = 0.72, tw = 0.12, aR = 0.95, oR = -0.2, eR = 0.05, wp = -0.78, wy = 0.1, aL = 1.0, oL = -0.45, eL = 0.1, lL = 0.85, lR = -0.7, kL = 1.05, kR = 0.4, y = -0.48, z = -0.4, head = 0.35 } },
		},
		-- Kingfall: присел, прыгнул (высоту ведёт hop) и рухнул саблей вниз
		leap = {
			{ 0.28, "slow", { lean = 0.5, y = -0.55, lL = 0.8, kL = 1.3, lR = 0.3, kR = 0.5, aL = -0.6, oL = 0.6, eL = 0.4, aR = -0.5, oR = 0.6, eR = 0.4, wp = -1.2, head = 0.2 } },
			{ 0.4, "snap", { lean = -0.1, y = 0.1, lL = -0.2, kL = 0.4, lR = -0.4, kR = 0.2, aL = 2.6, oL = 0.3, eL = 0.2, aR = 2.8, oR = 0.3, eR = 0.3, wp = -0.4, head = 0.6 } },
			{ 0.92, "slow", { lean = 0.1, y = 0, lL = 0.9, kL = 1.4, lR = 0.6, kR = 0.6, aL = 2.95, oL = -0.35, eL = 0.9, aR = 3.05, oR = -0.08, eR = 0.95, wp = 0.3, head = 0 } },
			{ 1, "snap", { lean = 0.85, y = -0.62, z = -0.3, lL = 0.95, kL = 1.35, lR = -0.6, kR = 0.4, aL = 1.0, oL = -0.4, eL = 0.1, aR = 1.0, oR = -0.15, eR = 0.05, wp = -0.75, head = 0.3 } },
			{ 1.7, "hold", { lean = 0.8, y = -0.58, z = -0.3, lL = 0.95, kL = 1.3, lR = -0.6, kR = 0.4, aL = 0.95, oL = -0.4, eL = 0.1, aR = 0.95, oR = -0.15, eR = 0.05, wp = -0.75, head = 0.35 } },
		},
		-- Crossed Blades: наискосок сверху и тут же обратно
		cross = {
			{ 0.6, "slow", { lean = -0.1, tw = -0.8, aR = 2.6, oR = 0.75, eR = 0.9, wp = -0.3, aL = 1.2, oL = 0.4, eL = 0.8, lL = 0.45, lR = -0.35, y = -0.05 } },
			{ 0.9, "slow", { lean = -0.16, tw = -1.0, aR = 2.8, oR = 0.8, eR = 1.0, wp = -0.2, aL = 1.3, oL = 0.4, eL = 0.9, lL = 0.5, lR = -0.4, y = -0.08 } },
			{ 1, "snap", { lean = 0.5, tw = 0.9, aR = 0.95, oR = -0.45, eR = 0.05, wp = -1.0, wy = 0.4, aL = 0.1, oL = 0.9, eL = 0.5, lL = -0.4, lR = 0.75, kR = 0.8, y = -0.4, head = 0.3 } },
			{ 1.42, "slow", { lean = 0.1, tw = 1.1, aR = 2.0, oR = -0.75, eR = 1.2, wp = -0.7, wy = 0.8, aL = 0.4, oL = 0.9, eL = 0.8, lL = -0.36, lR = 0.6, kR = 0.5, y = -0.16 } },
			{ 1.6, "snap", { lean = 0.46, tw = -0.9, aR = 0.95, oR = 0.95, eR = 0.05, wp = -1.0, wy = -0.3, aL = 0.3, oL = 0.8, eL = 0.6, lL = 0.8, lR = -0.45, kL = 0.85, y = -0.42, head = 0.3 } },
			{ 2.0, "hold", { lean = 0.42, tw = -1.0, aR = 0.92, oR = 1.05, eR = 0.06, wp = -1.0, wy = -0.35, aL = 0.3, oL = 0.8, eL = 0.6, lL = 0.78, lR = -0.45, kL = 0.8, y = -0.4, head = 0.3 } },
		},
		-- смена фазы: на колено, сабля в палубу, потом встаёт во весь рост, сабля к небу
		phase = {
			{ 0.3, "slow", { lean = 0.5, y = -0.75, lL = 1.0, kL = 1.55, lR = -0.35, kR = 1.2, aR = 1.2, oR = 0.0, eR = 0.6, wp = -2.7, aL = 0.9, oL = 0.0, eL = 0.9, head = -0.35 } },
			{ 0.78, "slow", { lean = 0.54, y = -0.78, lL = 1.0, kL = 1.6, lR = -0.35, kR = 1.25, aR = 1.2, oR = 0.0, eR = 0.6, wp = -2.7, aL = 0.9, oL = 0.0, eL = 0.9, head = -0.1 } },
			{ 1, "snap", { lean = -0.36, y = 0.16, lL = 0.3, lR = -0.3, sL = 0.3, sR = 0.3, aR = 3.0, oR = 0.35, eR = 0.05, wp = -1.35, aL = 0.4, oL = 1.0, eL = 0.3, head = 0.6 } },
			{ 2.6, "slow", { lean = -0.28, y = 0.1, lL = 0.28, lR = -0.28, sL = 0.3, sR = 0.3, aR = 2.9, oR = 0.38, eR = 0.1, wp = -1.3, aL = 0.35, oL = 0.95, eL = 0.35, head = 0.5 } },
		},
	}
	-- Edge of the World: собрал саблю у бедра, поднял двумя руками до неба и рухнул вперёд вместе с клинком
	ACTS.edge = {
		{ 0.13, "slow", { lean = 0.42, tw = -0.7, y = -0.5, lL = 0.75, kL = 1.1, lR = -0.45, kR = 0.5, aR = 0.5, oR = 0.5, eR = 1.0, wp = -2.3, aL = 0.9, oL = -0.3, eL = 0.9, head = -0.1 } },
		{ 0.26, "over", { lean = -0.2, tw = 0, y = 0.08, lL = 0.36, lR = -0.36, sL = 0.3, sR = 0.3, aR = 2.95, oR = -0.12, eR = 0.15, wp = -1.37, aL = 2.95, oL = -0.3, eL = 0.15, head = 0.35 } },
		{ 0.72, "slow", { lean = -0.28, tw = -0.1, y = 0.02, lL = 0.5, kL = 0.2, lR = -0.45, sL = 0.32, sR = 0.32, aR = 3.05, oR = -0.12, eR = 0.45, wp = -1.2, aL = 3.05, oL = -0.3, eL = 0.45, head = 0.3 } },
		{ 0.88, "slow", { lean = -0.42, tw = -0.14, y = -0.08, lL = 0.66, kL = 0.5, lR = -0.5, sL = 0.3, sR = 0.3, aR = 3.1, oR = -0.12, eR = 0.6, wp = -1.35, aL = 3.1, oL = -0.3, eL = 0.3, head = 0.5 } },
		{ 1, "snap", { lean = 0.82, tw = 0, y = -0.6, z = -0.7, lL = 1.0, kL = 1.35, lR = -0.85, kR = 0.45, aR = 1.05, oR = -0.18, eR = 0.05, wp = -0.72, aL = 1.1, oL = -0.42, eL = 0.1, head = 0.55 } },
		{ 2.6, "hold", { lean = 0.78, tw = 0, y = -0.6, z = -0.7, lL = 1.0, kL = 1.35, lR = -0.85, kR = 0.45, aR = 1.0, oR = -0.18, eR = 0.05, wp = -0.76, aL = 1.05, oL = -0.42, eL = 0.1, head = 0.7 } },
	}
	-- выход: стоит на палубе с саблей на плече, прыгнул, рухнул на колено, встал, поднял голову и раскинул руки. Удар (1) это приземление
	ACTS.enter = {
		{ 0.05, "slow", { lean = -0.06, tw = 0.2, aR = 0.55, oR = 0.35, eR = 2.0, wp = 0.35, aL = 0.35, oL = 0.75, eL = 1.5, lL = 0.2, lR = -0.12, sL = 0.18, sR = 0.2, head = 0.05 } },
		{ 0.6, "slow", { lean = -0.1, tw = 0.24, aR = 0.55, oR = 0.35, eR = 2.0, wp = 0.35, aL = 0.35, oL = 0.75, eL = 1.5, lL = 0.2, lR = -0.12, sL = 0.18, sR = 0.2, head = 0.1 } },
		{ 0.67, "slow", { lean = 0.45, y = -0.5, lL = 0.8, kL = 1.25, lR = 0.35, kR = 0.6, aR = -0.4, oR = 0.6, eR = 0.5, wp = -1.2, aL = -0.6, oL = 0.6, eL = 0.4, head = 0.1 } },
		{ 0.74, "snap", { lean = -0.12, y = 0.1, lL = -0.2, kL = 0.4, lR = -0.45, kR = 0.3, aR = 2.8, oR = 0.35, eR = 0.3, wp = -0.5, aL = 2.5, oL = 0.4, eL = 0.2, head = 0.4 } },
		{ 0.95, "slow", { lean = 0.16, y = 0, lL = 0.95, kL = 1.5, lR = 0.5, kR = 0.7, aR = 3.05, oR = -0.05, eR = 0.9, wp = 0.2, aL = 2.9, oL = -0.3, eL = 0.9, head = -0.1 } },
		{ 1, "snap", { lean = 0.62, y = -0.82, lL = 1.05, kL = 1.62, lR = -0.35, kR = 1.3, aR = 1.2, oR = 0.0, eR = 0.6, wp = -2.75, aL = 0.4, oL = 1.0, eL = 0.4, head = -0.4 } },
		{ 1.7, "hold", { lean = 0.58, y = -0.8, lL = 1.05, kL = 1.6, lR = -0.35, kR = 1.28, aR = 1.2, oR = 0.0, eR = 0.6, wp = -2.75, aL = 0.35, oL = 0.9, eL = 0.5, head = -0.45 } },
		{ 2.7, "slow", { lean = 0.02, y = -0.02, tw = 0.1, lL = 0.2, kL = 0.16, lR = -0.16, aR = 0.3, oR = 0.45, eR = 0.4, wp = -0.95, aL = 0.15, oL = 0.4, eL = 0.4, head = -0.16 } },
		{ 3.15, "slow", { lean = 0.06, y = -0.04, tw = 0.14, lL = 0.22, kL = 0.2, lR = -0.18, aR = 0.36, oR = 0.45, eR = 0.45, wp = -0.98, aL = 0.15, oL = 0.4, eL = 0.4, head = 0.04 } },
		{ 3.35, "snap", { lean = -0.3, y = 0.06, tw = -0.1, lL = 0.26, lR = -0.26, sL = 0.38, sR = 0.38, aR = 0.7, oR = 1.35, eR = 0.05, wp = -0.75, wy = -0.35, aL = 0.5, oL = 1.3, eL = 0.12, head = 0.34 } },
		{ 5, "slow", { lean = -0.22, y = 0.02, tw = -0.08, lL = 0.26, lR = -0.26, sL = 0.38, sR = 0.38, aR = 0.62, oR = 1.22, eR = 0.12, wp = -0.8, wy = -0.35, aL = 0.42, oL = 1.16, eL = 0.2, head = 0.24 } },
	}
	-- смерть, время в секундах: удар пришёлся в грудь, шатается, опёрся на саблю, поднял её двумя руками и вогнал в палубу, стоит и смотрит в небо
	ACTS.fallen = {
		{ 0.14, "snap", { lean = -0.42, y = -0.16, z = 0.4, tw = -0.3, lL = 0.5, kL = 0.5, lR = -0.4, kR = 0.4, aR = 0.7, oR = 1.1, eR = 0.3, wp = -0.7, aL = 0.8, oL = 1.1, eL = 0.5, head = 0.5 } },
		{ 0.55, "hold", { lean = -0.46, y = -0.2, z = 0.5, tw = -0.34, lL = 0.55, kL = 0.6, lR = -0.45, kR = 0.45, aR = 0.75, oR = 1.15, eR = 0.35, wp = -0.7, aL = 0.85, oL = 1.1, eL = 0.55, head = 0.55 } },
		{ 1.0, "slow", { lean = 0.5, y = -0.42, z = 0.1, tw = 0.2, lL = 0.7, kL = 0.95, lR = -0.45, kR = 0.75, aR = 1.05, oR = 0.05, eR = 0.65, wp = -2.75, aL = 0.75, oL = -0.25, eL = 1.5, head = -0.35 } },
		{ 2.2, "slow", { lean = 0.42, y = -0.36, z = 0.05, tw = 0.16, lL = 0.62, kL = 0.85, lR = -0.4, kR = 0.65, aR = 1.02, oR = 0.05, eR = 0.65, wp = -2.7, aL = 0.75, oL = -0.25, eL = 1.5, head = 0.12 } },
		{ 2.8, "slow", { lean = -0.12, y = 0.06, lL = 0.24, lR = -0.24, sL = 0.26, sR = 0.26, aR = 1.5, oR = -0.3, eR = 0.9, wp = -3.95, aL = 0.3, oL = 0.75, eL = 0.6, tw = -0.1, head = 0.2 } },
		{ 2.94, "snap", { lean = 0.2, y = -0.24, lL = 0.34, kL = 0.4, lR = -0.34, kR = 0.3, sL = 0.3, sR = 0.3, aR = 0.9, oR = -0.34, eR = 0.7, wp = -3.35, aL = -0.2, oL = 0.8, eL = 0.7, tw = -0.12, head = -0.1 } },
		{ 3.3, "hold", { lean = 0.16, y = -0.2, lL = 0.32, kL = 0.36, lR = -0.32, kR = 0.26, sL = 0.3, sR = 0.3, aR = 0.92, oR = -0.34, eR = 0.72, wp = -3.32, aL = -0.15, oL = 0.7, eL = 0.65, tw = -0.12, head = 0 } },
		{ 4.3, "slow", { lean = -0.05, y = 0, lL = 0.16, lR = -0.16, sL = 0.26, sR = 0.26, aR = 0.98, oR = -0.34, eR = 0.62, wp = -3.2, aL = 0.08, oL = 0.42, eL = 0.4, tw = -0.12, head = 0.34 } },
		{ 30, "hold", { lean = -0.05, y = 0, lL = 0.16, lR = -0.16, sL = 0.26, sR = 0.26, aR = 0.98, oR = -0.34, eR = 0.62, wp = -3.2, aL = 0.08, oL = 0.42, eL = 0.4, tw = -0.12, head = 0.34 } },
	}
	local EASE = {
		slow = function(k) return k * k * (3 - 2 * k) end,
		snap = function(k) return 1 - (1 - k) ^ 4 end,
		hold = function(k) return 1 - (1 - k) ^ 2 end,
		over = function(k) local q = k - 1; return 1 + 2.7 * q ^ 3 + 1.7 * q * q end,
	}
	-- поза скилла в момент t (секунды от начала), w: когда удар. Вернёт позу и вес 0..1 (в конце перетекает в стойку)
	-- rest: своя стойка, без неё стойка Morrow
	local function actPose(list, t, w, hold, rest)
		rest = rest or REST
		local function when(q)
			return q <= 1 and q * w or w + q - 1
		end
		local P, n = {}, #list
		local last = max(when(list[n][1]), hold)
		local prev, from = rest, 0
		for i, key in list do
			local at = when(key[1])
			if t < at or i == n then
				local k = EASE[key[2]](clamp((t - from) / max(0.01, at - from), 0, 1))
				for f, v in rest do
					local a, b = prev[f] or v, key[3][f] or v
					P[f] = a + (b - a) * k
				end
				break
			end
			prev, from = key[3], at
		end
		return P, 1 - ss(last, last + 0.55, t), t > last + 0.55
	end
	-- скилл Morrow: какая поза и когда удар. hop: насколько высоко прыгает (Kingfall), hold: до какой секунды держит последнюю позу
	Rig.BossActs = ACTS -- имена поз: тест проверяет каждую
	-- side: 1 правой ногой, -1 левой (только колосс)
	function Rig:perform(name, w, hop, hold, side)
		if (self.beast == "colossus" and Rig.GiantActs or ACTS)[name] then
			self.actOn = { name = name, w = max(0.2, w), t = 0, hop = hop or 0, hold = hold or 0, side = side or 1 }
		end
	end
	-- оглушён (King's Will): упал на колено, опёрся на саблю, голова ходит. Начатый удар обрывается
	function Rig:daze(time)
		self.actOn, self.bladeTo, self.roarT = nil, nil, nil
		self.dazeT, self.dazeW = 0, time
	end
	local DAZE = { lean = 0.62, y = -0.72, z = 0.1, tw = 0.24, lL = 1.0, kL = 1.35, lR = -0.35, kR = 1.55, sL = 0.16, sR = 0.14, aR = 1.05, oR = 0.05, eR = 0.75, wp = -2.75, wy = 0, aL = 0.95, oL = 0.2, eL = 1.5, head = 0.5 }
	-- где сейчас точка сустава (конец сабли, грудь): по ней рисует client/Crimson
	function Rig:beastPoint(name, at)
		local J = self.frames[name]
		return J and (J * CF((at or Vector3.zero) * self.scale)).Position
	end
	MOVE.colossus = require(script.Parent.Giant)(Rig, B, actPose, ss)
	function MOVE.morrow(self, dt, feet, w, ph, hurt, die)
		local s, J = self.scale, self.frames
		local br, sw = sin(ph * 0.5), sin(ph * 0.62)
		local P = table.clone(REST)
		-- стойка дышит, на ходу шаг вразвалку: плечи против бёдер, сабля чертит у земли
		P.y += 0.025 * br - 0.05 * abs(sw) * w
		P.lean += 0.02 * br + 0.07 * w
		P.tw += 0.05 * sin(ph * 0.27) + 0.2 * sw * w
		P.roll += 0.05 * sw * w
		P.head += 0.04 * sin(ph * 0.33)
		P.tilt += 0.05 * sin(ph * 0.21) * (1 - w)
		P.lL += (sw * 0.6 - 0.14) * w
		P.lR += (-sw * 0.6 + 0.12) * w
		P.kL += 0.6 * max(0, cos(ph * 0.62)) * w
		P.kR += 0.6 * max(0, -cos(ph * 0.62)) * w
		P.aL += 0.03 * br - 0.35 * sw * w
		P.aR += 0.03 * br + 0.12 * sw * w
		P.wp += 0.03 * sin(ph * 0.5 - 0.6)
		-- короткий удар рукой (скиллы идут через act)
		local a, b = strike(self.biteT, 0.26, 0.9)
		P.aR += 2.0 * a + 0.7 * b
		P.eR += 0.3 * a - 0.4 * b
		P.wp += 0.9 * a - 0.2 * b
		P.lean += -0.2 * a + 0.4 * b
		P.tw += -0.5 * a + 0.4 * b
		local on, hop = self.actOn, 0
		if on then
			on.t += dt
			local Q, k, over = actPose(ACTS[on.name], on.t, on.w, on.hold)
			local into = ss(0, 0.12, on.t)
			for f, v in Q do
				P[f] += (v - P[f]) * k * into
			end
			if on.hop > 0 then
				local u = clamp((on.t / on.w - 0.34) / 0.66, 0, 1)
				hop = on.hop * (1 - (2 * u ^ 0.8 - 1) ^ 2) * (u < 1 and 1 or 0)
			end
			if over then
				self.actOn = nil
			end
		elseif self.roarT and self.roarT < 1.4 then
			-- обычный castSkill: сабля вверх
			local up = ss(0, 0.35, self.roarT) * (1 - ss(0.8, 1.4, self.roarT))
			P.aR += 2.5 * up
			P.eR -= 0.3 * up
			P.head += 0.4 * up
		end
		if self.dazeT then
			self.dazeT += dt
			local t, long = self.dazeT, self.dazeW
			-- качнулся назад, рухнул на колено, под конец встаёт
			local back, k = ss(0, 0.1, t) * (1 - ss(0.12, 0.3, t)), ss(0.1, 0.34, t) * (1 - ss(long - 0.6, long, t))
			for f, v in DAZE do
				P[f] += (v - P[f]) * k
			end
			P.lean += -0.4 * back + k * 0.05 * sin(t * 2.3)
			P.head += 0.45 * back + k * 0.14 * sin(t * 3.4)
			P.tilt += k * 0.3 * sin(t * 1.7)
			P.roll += k * 0.05 * sin(t * 1.7 + 0.6)
			P.y -= 0.03 * k * sin(t * 3.4)
			if t > long then
				self.dazeT = nil
			end
		end
		P.lean -= 0.05 * hurt
		P.head += 0.08 * hurt
		if die then
			-- смерть: его ведёт сцена (client/CrimsonShow). Пошатнулся, выпрямился, вогнал саблю в палубу и остался стоять
			local Q = actPose(ACTS.fallen, die, 1, 99)
			local k = ss(0, 0.1, die)
			for f, v in Q do
				P[f] += (v - P[f]) * k
			end
			P.lean += 0.05 * sin(die * 34) * (1 - ss(0.3, 1.1, die))
		end
		self.hopY = hop
		-- shift: где он стоит, пока идёт сцена выхода (на корабле, в прыжке), считая от своего места
		body(self, feet * CF(0, hop, 0) * CF(self.shift or Vector3.zero), P)
		self:spot("kneL", J.legL, ANG(-(P.kL or 0), 0, 0))
		self:spot("kneR", J.legR, ANG(-(P.kR or 0), 0, 0))
		self:spot("elbL", J.armL, ANG(P.eL or 0, 0, 0))
		self:spot("elbR", J.armR, ANG(P.eR or 0, 0, 0))
		-- сабля: кончик отстаёт от руки, оттого удар хлёсткий. Кулак сидит на том же суставе и крутится вместе с рукоятью
		local tip = self.tipS or { P.wp, P.wy }
		tip[1] += (P.wp - tip[1]) * min(1, dt * 22)
		tip[2] += (P.wy - tip[2]) * min(1, dt * 22)
		self.tipS = tip
		self:spot("sword", J.elbR, ANG(0, tip[2], 0) * ANG(tip[1], 0, P.wr or 0))
		if self.bladeTo then
			-- Edge of the World: сабля смотрит туда же, куда выросший из неё клинок
			local at = J.sword.Position
			J.sword = CFrame.lookAt(at, at + self.bladeTo, self.bladeUp)
		end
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
		if STEP[self.beast] and Rig.onBeat then
			local now = sin(self.phase * STEP[self.beast])
			if self.walkW > 0.5 and was * now < 0 then
				Rig.onBeat(self, "step", self.beast == "bulwark" and 0.7 or self.beast == "maw" and 0.8 or self.beast == "longarm" and 0.8 or 1.3, now > 0 and "R" or "L")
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
