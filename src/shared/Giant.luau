-- MORTHUL, THE PALE COLOSSUS: позы мирового босса мира 2. Башня в балахоне: гнётся в поясе и в груди, руки сами дотягиваются до точки, из-под пол выходит ступня.
-- Зовёт Beast (MOVE.colossus). Размеры в долях роста: сам он 9.4, на арене scale 10. Оси: вперёд -Z, вправо +X.
-- P: y (утонул в песок), z (подался вперёд), roll, lean, tw (пояс), cb, ct (грудь), hd, hy, ht (голова: вверх, вбок, к плечу), jw (пасть 0..1), rx ry rz и lx ly lz (где кисть),
-- fy, fz, fp (ступня: выше, вперёд, носок вверх), ck (правая сжата в кулак), gz (насколько смотрит в точку rig.gaze),
-- pr, pl (правая и левая ладонь упёрлась в песок: стоит на месте, как бы ни двигалось тело), px, pz (где: в сторону и вперёд). rig.shock: его трясёт отдача луча
return function(Rig, B, actPose, ss)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local sin, cos, abs, max, min, clamp, PI = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.pi

	local REST = { y = 0, z = 0, roll = 0, lean = 0.06, tw = 0, cb = 0.1, ct = 0, hd = -0.1, hy = 0, ht = 0, jw = 0.22, rx = 1.3, ry = 2.75, rz = -0.3, lx = -1.3, ly = 2.75, lz = -0.3, fy = 0, fz = 0, fp = 0, ck = 0, gz = 0, pr = 0, pl = 0, px = 2.0, pz = 1.7 }
	local ACTS = {
		-- Grave Stomp: нога из-под пол до пояса, замер, и вниз всем весом
		stomp = {
			{ 0.5, "slow", { lean = -0.12, tw = 0.16, cb = 0.02, hd = -0.2, fy = 2.3, fz = -1.15, fp = 0.45, rx = 1.9, ry = 4.6, rz = 0.1, lx = -2.0, ly = 4.9, lz = -0.5, roll = 0.05, z = 0.1, jw = 0.1 } },
			{ 0.88, "slow", { lean = -0.24, tw = 0.22, cb = -0.04, hd = -0.3, fy = 3.0, fz = -1.5, fp = 0.6, rx = 2.1, ry = 5.2, rz = 0.3, lx = -2.2, ly = 5.5, lz = -0.5, roll = 0.08, z = 0.18, jw = 0.05 } },
			{ 1, "snap", { lean = 0.34, tw = -0.12, cb = 0.3, hd = 0.1, fy = 0, fz = -1.75, fp = 0, rx = 1.7, ry = 2.6, rz = -0.9, lx = -1.8, ly = 2.7, lz = -0.9, roll = -0.03, z = -0.22, jw = 0.55 } },
			{ 1.55, "hold", { lean = 0.3, tw = -0.1, cb = 0.26, hd = 0.05, fy = 0, fz = -1.75, fp = 0, rx = 1.65, ry = 2.7, rz = -0.9, lx = -1.75, ly = 2.8, lz = -0.9, z = -0.2, jw = 0.4 } },
		},
		-- Broken Earth, Aftershock: руки к небу, спина назад, потом и нога, и обе ладони вниз
		quake = {
			{ 0.55, "slow", { lean = -0.2, cb = -0.12, hd = 0.25, fy = 2.0, fz = -1.0, fp = 0.4, rx = 1.5, ry = 8.4, rz = -0.1, lx = -1.5, ly = 8.4, lz = -0.1, z = 0.12, jw = 0.5 } },
			{ 0.9, "slow", { lean = -0.32, cb = -0.2, hd = 0.4, fy = 2.7, fz = -1.3, fp = 0.55, rx = 1.3, ry = 9.0, rz = 0.3, lx = -1.3, ly = 9.0, lz = 0.3, z = 0.2, jw = 0.7 } },
			{ 1, "snap", { lean = 0.5, cb = 0.42, hd = 0.35, fy = 0, fz = -1.6, fp = 0, rx = 1.8, ry = 2.2, rz = -2.2, lx = -1.8, ly = 2.2, lz = -2.2, z = -0.2, jw = 0.8 } },
			{ 1.7, "hold", { lean = 0.46, cb = 0.38, hd = 0.3, fy = 0, fz = -1.6, fp = 0, rx = 1.75, ry = 2.3, rz = -2.1, lx = -1.75, ly = 2.3, lz = -2.1, z = -0.2, jw = 0.6 } },
		},
		-- Red Zero: ладони у пасти собирают свет, голова назад, рухнул вперёд на обе ладони и выстрелил. Луч отодвигает его назад
		cero = {
			{ 0.42, "slow", { lean = 0.1, cb = 0.1, hd = 0.05, rx = 0.95, ry = 6.3, rz = -1.9, lx = -0.95, ly = 6.3, lz = -1.9, jw = 0.5, gz = 0 } },
			{ 0.8, "slow", { lean = -0.3, cb = -0.2, hd = 0.38, rx = 1.15, ry = 6.9, rz = -1.5, lx = -1.15, ly = 6.9, lz = -1.5, z = 0.35, jw = 0.9, gz = 0.1 } },
			{ 0.93, "slow", { lean = -0.36, cb = -0.24, hd = 0.42, rx = 1.5, ry = 6.6, rz = -1.2, lx = -1.5, ly = 6.6, lz = -1.2, z = 0.42, jw = 1.0, gz = 0.1 } },
			{ 1, "snap", { lean = 1.0, cb = 0.6, hd = 0, y = -0.75, z = 0.8, rx = 2.0, ry = 1.2, rz = -2.2, lx = -2.0, ly = 1.2, lz = -2.2, pr = 1, pl = 1, px = 2.1, pz = 1.9, jw = 1.35, gz = 1 } },
			{ 2.2, "slow", { lean = 0.96, cb = 0.56, hd = 0, y = -0.7, z = 1.15, rx = 2.0, ry = 1.2, rz = -2.2, lx = -2.0, ly = 1.2, lz = -2.2, pr = 1, pl = 1, px = 2.1, pz = 1.9, jw = 1.3, gz = 1 } },
		},
		-- Burning Horizon: стоит прямо, луч ведёт головой
		sweep = {
			{ 0.5, "slow", { lean = -0.12, cb = -0.05, hd = 0.2, rx = 1.7, ry = 4.8, rz = -0.9, lx = -1.7, ly = 4.8, lz = -0.9, jw = 0.6 } },
			{ 0.92, "slow", { lean = -0.18, cb = -0.08, hd = 0.3, rx = 1.9, ry = 5.2, rz = -0.7, lx = -1.9, ly = 5.2, lz = -0.7, jw = 0.8, gz = 0.6 } },
			{ 1, "snap", { lean = 0.26, cb = 0.2, hd = 0, rx = 2.0, ry = 4.2, rz = -1.1, lx = -2.0, ly = 4.2, lz = -1.1, jw = 1.2, gz = 1 } },
			{ 2.2, "slow", { lean = 0.24, cb = 0.2, hd = 0, rx = 2.0, ry = 4.2, rz = -1.0, lx = -2.0, ly = 4.2, lz = -1.0, jw = 1.2, gz = 1 } },
		},
		-- Red Hail: пасть к небу
		hail = {
			{ 0.35, "slow", { lean = -0.14, cb = -0.2, hd = 0.75, rx = 1.8, ry = 3.4, rz = 0.3, lx = -1.8, ly = 3.4, lz = 0.3, jw = 0.9 } },
			{ 1, "slow", { lean = -0.2, cb = -0.26, hd = 0.9, rx = 1.9, ry = 3.5, rz = 0.4, lx = -1.9, ly = 3.5, lz = 0.4, jw = 1.15 } },
			{ 2.4, "slow", { lean = -0.16, cb = -0.22, hd = 0.8, rx = 1.85, ry = 3.4, rz = 0.35, lx = -1.85, ly = 3.4, lz = 0.35, jw = 1.0 } },
		},
		-- Coffin Nail: кулак за голову, развернулся всем телом и вбил
		crush = {
			{ 0.5, "slow", { lean = -0.16, tw = -0.4, cb = -0.08, ct = -0.25, hd = -0.12, hy = 0.4, rx = 1.8, ry = 7.6, rz = 0.9, lx = -1.2, ly = 5.0, lz = -2.0, ck = 1, z = 0.15, jw = 0.4 } },
			{ 0.9, "slow", { lean = -0.3, tw = -0.55, cb = -0.16, ct = -0.35, hd = -0.18, hy = 0.6, rx = 1.6, ry = 8.4, rz = 1.2, lx = -1.0, ly = 5.4, lz = -2.3, ck = 1, z = 0.25, jw = 0.7 } },
			{ 1, "snap", { lean = 0.86, tw = 0.24, cb = 0.5, ct = 0.2, hd = 0.5, hy = -0.1, rx = 0.15, ry = 0.95, rz = -3.25, lx = -2.0, ly = 3.0, lz = -0.2, ck = 1, z = -0.25, jw = 1.0 } },
			{ 1.75, "hold", { lean = 0.84, tw = 0.22, cb = 0.48, ct = 0.2, hd = 0.45, hy = -0.1, rx = 0.15, ry = 0.9, rz = -3.25, lx = -2.0, ly = 3.1, lz = -0.2, ck = 1, z = -0.25, jw = 0.8 } },
		},
		-- смена фазы: согнулся, обхватил дыру в животе, потом выпрямился и заревел
		phase = {
			{ 0.35, "slow", { lean = 0.42, cb = 0.4, hd = -0.35, rx = 0.55, ry = 4.4, rz = -1.35, lx = -0.55, ly = 4.2, lz = -1.35, jw = 0.05 } },
			{ 0.85, "slow", { lean = 0.5, cb = 0.46, hd = -0.42, rx = 0.45, ry = 4.4, rz = -1.45, lx = -0.45, ly = 4.2, lz = -1.45, jw = 0 } },
			{ 1, "snap", { lean = -0.26, cb = -0.24, hd = 0.5, rx = 2.6, ry = 6.6, rz = -0.3, lx = -2.6, ly = 6.6, lz = -0.3, jw = 1.3 } },
			{ 2.6, "slow", { lean = -0.2, cb = -0.2, hd = 0.42, rx = 2.5, ry = 6.3, rz = -0.3, lx = -2.5, ly = 6.3, lz = -0.3, jw = 1.1 } },
		},
		-- выход, w: когда вторая ладонь ударила по песку. Из песка рука, хлопнула, за ней вторая, упёрся обеими, выжал себя наверх, встал во весь рост и заревел
		enter = {
			{ 0.02, "hold", { y = -11.6, rx = 1.0, ry = 8.4, rz = -0.6, lx = -1.0, ly = 7, lz = -0.4 } },
			{ 0.54, "hold", { y = -11.6, rx = 1.0, ry = 8.4, rz = -0.6, lx = -1.0, ly = 7, lz = -0.4 } },
			{ 0.68, "over", { y = -8.4, lean = 0.1, rx = 1.5, ry = 10.2, rz = -0.9, lx = -1.0, ly = 6.6, lz = -0.4, hd = 0.3 } },
			{ 0.78, "snap", { y = -8.0, lean = 0.16, rx = 1.9, ry = 8.4, rz = -1.6, lx = -1.0, ly = 6.6, lz = -0.4, pr = 1, hd = 0.2 } },
			{ 0.92, "slow", { y = -7.4, lean = 0.12, rx = 1.9, ry = 8.0, rz = -1.6, lx = -1.6, ly = 9.6, lz = -0.9, pr = 1, hd = 0.25 } },
			{ 1, "snap", { y = -6.9, lean = 0.3, cb = 0.1, rx = 1.9, ry = 7.4, rz = -1.6, lx = -1.9, ly = 7.4, lz = -1.6, pr = 1, pl = 1, hd = 0.05, jw = 0.1 } },
			{ 1.45, "slow", { y = -6.2, lean = 0.42, cb = 0.26, rx = 1.9, ry = 6.7, rz = -1.6, lx = -1.9, ly = 6.7, lz = -1.6, pr = 1, pl = 1, hd = -0.2, jw = 0.05 } },
			{ 2.35, "slow", { y = -2.6, lean = 0.66, cb = 0.5, rx = 1.9, ry = 3.1, rz = -1.6, lx = -1.9, ly = 3.1, lz = -1.6, pr = 1, pl = 1, hd = -0.3, jw = 0.05 } },
			{ 2.75, "slow", { y = -1.1, lean = 0.62, cb = 0.5, rx = 1.8, ry = 2.0, rz = -1.8, lx = -1.8, ly = 2.0, lz = -1.8, pr = 0.5, pl = 0.5, hd = -0.35, jw = 0.05 } },
			{ 3.5, "slow", { y = 0, lean = 0.1, cb = 0.12, hd = -0.3, rx = 1.35, ry = 2.75, rz = -0.5, lx = -1.35, ly = 2.75, lz = -0.5, jw = 0.05 } },
			{ 4.0, "slow", { lean = 0.02, cb = 0.06, hd = -0.2, rx = 1.3, ry = 2.75, rz = -0.3, lx = -1.3, ly = 2.75, lz = -0.3, jw = 0.05 } },
			{ 4.15, "snap", { lean = -0.24, cb = -0.22, hd = 0.5, rx = 2.6, ry = 5.4, rz = -0.7, lx = -2.6, ly = 5.4, lz = -0.7, jw = 1.3 } },
			{ 5.4, "slow", { lean = -0.18, cb = -0.18, hd = 0.4, rx = 2.5, ry = 5.1, rz = -0.7, lx = -2.5, ly = 5.1, lz = -0.7, jw = 1.1 } },
		},
		-- смерть, секунды: свет рвёт его изнутри, схватился за живот, осел, тянет руку к небу и уходит в песок
		fallen = {
			{ 0.16, "snap", { lean = -0.36, cb = -0.3, hd = 0.5, z = 0.3, rx = 2.4, ry = 6.0, rz = 0.4, lx = -2.4, ly = 5.6, lz = 0.2, jw = 1.3 } },
			{ 0.9, "hold", { lean = -0.4, cb = -0.32, hd = 0.55, z = 0.4, rx = 2.5, ry = 5.8, rz = 0.4, lx = -2.5, ly = 5.4, lz = 0.2, jw = 1.2 } },
			{ 1.7, "slow", { lean = 0.4, cb = 0.42, hd = -0.4, y = -0.6, rx = 0.5, ry = 4.3, rz = -1.4, lx = -0.5, ly = 4.1, lz = -1.4, jw = 0.2 } },
			{ 2.5, "snap", { lean = 0.6, cb = 0.5, hd = -0.3, y = -2.4, rx = 1.9, ry = 2.6, rz = -1.6, lx = -1.9, ly = 2.6, lz = -1.6, pr = 1, pl = 1, jw = 0.2 } },
			{ 3.0, "hold", { lean = 0.62, cb = 0.5, hd = -0.32, y = -2.6, rx = 1.9, ry = 2.8, rz = -1.6, lx = -1.9, ly = 2.8, lz = -1.6, pr = 1, pl = 1, jw = 0.2 } },
			{ 4.2, "slow", { lean = 0.05, cb = -0.05, hd = 0.5, y = -3.8, rx = 0.95, ry = 9.4, rz = -1.0, lx = -1.9, ly = 4.0, lz = -1.6, pl = 1, jw = 0.8 } },
			{ 4.9, "slow", { lean = 0.05, cb = -0.05, hd = 0.5, y = -4.6, rx = 0.95, ry = 9.4, rz = -1.0, lx = -1.9, ly = 4.8, lz = -1.6, pl = 1, jw = 0.8 } },
			{ 5.25, "snap", { lean = 0.4, cb = 0.3, hd = -0.2, y = -5.8, rx = 1.9, ry = 6.2, rz = -1.6, lx = -1.9, ly = 6.2, lz = -1.6, pr = 1, pl = 1, jw = 0.3 } },
			{ 6.4, "slow", { lean = 0.2, cb = 0.1, hd = 0.3, y = -9.4, rx = 1.7, ry = 9.2, rz = -1.2, lx = -1.7, ly = 9.2, lz = -1.2, pr = 1, pl = 1, px = 1.7, pz = 1.3, jw = 0.4 } },
			{ 7.3, "slow", { lean = 0, cb = 0, hd = 0.3, y = -12.6, rx = 1.0, ry = 8.6, rz = -0.6, lx = -1.0, ly = 8.6, lz = -0.6, jw = 0.4 } },
			{ 30, "hold", { lean = 0, cb = 0, hd = 0.3, y = -12.6, rx = 1.0, ry = 8.6, rz = -0.6, lx = -1.0, ly = 8.6, lz = -0.6, jw = 0.4 } },
		},
	}
	Rig.GiantActs = ACTS -- имена поз: тест проверяет каждую
	-- оглушён: сгорбился, голова ходит
	local DAZE = { lean = 0.5, cb = 0.45, hd = -0.4, rx = 1.5, ry = 2.5, rz = -1.5, lx = -1.5, ly = 2.5, lz = -1.5, jw = 0.5 }

	-- сустав в точке a, его «вниз» смотрит в точку b
	-- pin: упёрся ладонью в точку at (место на земле), кисть ложится плашмя пальцами вперёд
	local function limb(self, side, root, hand, s, pin, at)
		local J, x = self.frames, side == "L" and -1 or 1
		local sh = J.chest * V(x * 0.62 * s, 1.15 * s, 0)
		local pole = root.RightVector * x * 1.1 - root.UpVector * 0.5 - root.LookVector * 0.7
		local elbow, palm = B.reach(sh, (root * CF(hand * s)).Position:Lerp(at, pin), 1.9 * s, 1.75 * s, pole)
		local front = root.LookVector * 0.8 + root.UpVector * 0.3 - root.RightVector * x * 0.5
		J["arm" .. side], J["fore" .. side] = B.boneAt(sh, elbow, front), B.boneAt(elbow, palm, front)
		local turn = J["fore" .. side].Rotation
		if pin > 0.01 then
			turn = turn:Lerp(CFrame.fromMatrix(Vector3.zero, -root.RightVector, -root.LookVector, root.UpVector) * ANG(0, 0, x * 0.28), pin)
		end
		J["fist" .. side] = turn + palm
	end

	return function(self, dt, feet, w, ph, hurt, die)
		local s, J = self.scale, self.frames
		local br, step = sin(ph * 0.35), sin(ph * 0.42)
		local P = table.clone(REST)
		-- дышит всем телом, кисти покачиваются, на ходу переваливается
		P.lean += 0.02 * br + 0.05 * w
		P.cb += 0.025 * sin(ph * 0.35 - 0.7)
		P.tw += 0.03 * sin(ph * 0.19) + 0.1 * step * w
		P.roll += 0.045 * step * w
		P.hy += 0.12 * sin(ph * 0.17) * (1 - w)
		P.ht += 0.06 * sin(ph * 0.23)
		P.jw += 0.06 * sin(ph * 0.5)
		P.ry += 0.08 * br - 0.1 * step * w
		P.ly += 0.08 * sin(ph * 0.35 - 0.5) + 0.1 * step * w
		P.rz += 0.45 * step * w
		P.lz -= 0.45 * step * w
		local on, side = self.actOn, 1
		if on then
			on.t += dt
			side = on.side
			local Q, k, over = actPose(ACTS[on.name], on.t, on.w, on.hold, REST)
			local into = on.name == "enter" and 1 or ss(0, 0.16, on.t)
			for f, v in Q do
				P[f] += (v - P[f]) * k * into
			end
			if over then
				self.actOn, self.gaze = nil, nil
			end
		end
		if self.dazeT then
			self.dazeT += dt
			local k = ss(0, 0.3, self.dazeT) * (1 - ss(self.dazeW - 0.6, self.dazeW, self.dazeT))
			for f, v in DAZE do
				P[f] += (v - P[f]) * k
			end
			P.hy += k * 0.4 * sin(self.dazeT * 2.4)
			if self.dazeT > self.dazeW then
				self.dazeT = nil
			end
		end
		P.cb -= 0.05 * hurt
		P.hd += 0.1 * hurt
		if die then
			local Q, k = actPose(ACTS.fallen, die, 1, 99, REST), ss(0, 0.1, die)
			for f, v in Q do
				P[f] += (v - P[f]) * k
			end
			P.roll += 0.03 * sin(die * 30) * (1 - ss(0.6, 1.6, die))
		end
		local shock = self.shock
		if shock then
			-- отдача: дрожит весь, голову мотает
			local t = os.clock()
			P.lean += shock * (0.022 * sin(t * 61) + 0.016 * sin(t * 97))
			P.tw += shock * 0.02 * sin(t * 53 + 1)
			P.y += shock * 0.03 * sin(t * 79)
			P.hy += shock * 0.03 * sin(t * 43)
		end
		-- side -1: то же самое другой ногой, руки и повороты зеркально
		local R, L = V(P.rx, P.ry, P.rz), V(P.lx, P.ly, P.lz)
		if side < 0 then
			R, L = L * V(-1, 1, 1), R * V(-1, 1, 1)
			P.tw, P.ct, P.roll, P.hy, P.pr, P.pl = -P.tw, -P.ct, -P.roll, -P.hy, P.pl, P.pr
		end
		local root = feet * CF(0, P.y * s, P.z * s) * ANG(0, 0, P.roll)
		J.root, J.skirt = root, root
		J.waist = root * CF(0, 3 * s, 0) * ANG(-P.lean, P.tw, 0)
		J.chest = J.waist * CF(0, 2.2 * s, 0) * ANG(-P.cb, P.ct, 0)
		J.torso = J.chest
		local neck = J.chest * CF(0, 2 * s, 0)
		local head = neck * ANG(P.hd, P.hy, P.ht)
		if P.gz > 0.01 and self.gaze then
			-- смотрит пастью в точку, но шею не ломает
			local d = neck:PointToObjectSpace(self.gaze)
			local yaw = clamp(math.atan2(-d.X, -d.Z), -1.1, 1.1)
			local pitch = clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -1.1, 0.7)
			head = head:Lerp(neck * ANG(0, yaw, 0) * ANG(pitch, 0, 0), P.gz)
		end
		J.head = head
		J.cape, J.hat = J.chest, head
		self:spot("jaw", head, ANG(-0.72 * P.jw, 0, 0), V(0, -0.16 * P.jw, 0))
		limb(self, "R", root, R, s, P.pr, feet * V(P.px * s, 0.2 * s, -P.pz * s))
		limb(self, "L", root, L, s, P.pl, feet * V(-P.px * s, 0.2 * s, -P.pz * s))
		J.pick = J.armR
		for _, k in { "L", "R" } do
			J["clench" .. k] = J["fist" .. k]
		end
		-- кулак вместо раскрытой кисти: у зеркального удара другая рука
		local hard = P.ck > 0.4 and (side < 0 and "L" or "R") or nil
		if self.clenched ~= (hard or false) then
			self.clenched = hard or false
			for _, k in { "L", "R" } do
				self:hide("clench" .. k, hard ~= k)
				self:hide("fist" .. k, hard == k)
			end
		end
		-- ступни: бьёт та, что впереди, на ходу шагают обе
		for _, k in { "L", "R" } do
			local x = k == "L" and -1 or 1
			local mine = x == side and 1 or 0
			local go = sin(ph * 0.42 + (x > 0 and 0 or PI))
			local fy = P.fy * mine + 0.45 * max(0, cos(ph * 0.42 + (x > 0 and 0 or PI))) * w
			local fz = P.fz * mine - (0.35 * go + 0.1) * w
			local sole = root * CF(x * 0.46 * s, fy * s, fz * s) * ANG(P.fp * mine, 0, 0)
			J["foot" .. k] = sole
			local ankle = sole * V(0, 0.5 * s, 0.05 * s)
			local hip = root * V(x * 0.46 * s, 3.2 * s, 0)
			J["leg" .. k] = B.boneAt(ankle + (hip - ankle).Unit * 0.5 * s, ankle, root.LookVector + root.UpVector * 0.3)
			-- полы расходятся перед ногой
			local open = clamp(0.32 * fy + 0.3 * max(0, -fz), 0, 1.1)
			J["flap" .. k] = root * CF(x * 0.42 * s, 3.1 * s, -0.9 * s) * ANG(0.3 * open, 0, x * open * 0.1)
		end
	end
end
