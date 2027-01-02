-- MORTHUL, THE PALE COLOSSUS: позы мирового босса мира 2. Зовёт Beast (MOVE.colossus). Размеры в долях роста: сам он 9.7, на арене scale 10. Оси: вперёд -Z, вправо +X.
-- СКЕЛЕТ: балахон из семи звеньев (skirt skirtB skirtC hips waist ribs chest), шея, капюшон с хвостиком, челюсть, руки из трёх костей, пальцы в двух суставах, большой палец, носки, полы в два куска.
-- ТЯЖЕСТЬ (слово владельца, 2027-01-01: «больше точек плавности, но тяжелее»): поза задана ключами и идёт по гладкой кривой без остановок, а тело поверх неё живёт само.
-- Каждое звено отстаёт от нижнего и перелетает (inertia), от удара о землю всё проседает (jolt), замах долгий, падение с разгоном (drop), после удара медленно выпрямляется.
-- P: y (утонул в песок), x, z (сдвиг), roll, lean, tw (пояс), cb, ct (грудь), hd, hy, ht (голова: вверх, вбок, к плечу), jw (пасть 0..1), rx ry rz и lx ly lz (где кисть),
-- fy, fz, fp (ступня: выше, вперёд, носок вверх), ck (правая сжата в кулак), cr, cl (пальцы правой и левой: 0 растопырены, 1 сжаты), gz (насколько смотрит в точку rig.gaze),
-- pr, pl (правая и левая ладонь упёрлась в песок: стоит на месте, как бы ни двигалось тело), px, pz (где: в сторону и вперёд). rig.shock: его трясёт отдача луча
return function(Rig, B, _, ss)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local sin, cos, abs, max, min, clamp, PI = math.sin, math.cos, math.abs, math.max, math.min, math.clamp, math.pi

	local REST = { y = 0, x = 0, z = 0, roll = 0, lean = 0.06, tw = 0, cb = 0.1, ct = 0, hd = -0.1, hy = 0, ht = 0, jw = 0.22, rx = 1.3, ry = 2.75, rz = -0.3, lx = -1.3, ly = 2.75, lz = -0.3, fy = 0, fz = 0, fp = 0, ck = 0, cr = 0.3, cl = 0.3, gz = 0, pr = 0, pl = 0, px = 2.0, pz = 1.7 }
	-- ключ: { когда, как, поза }. До 1 это доля замаха, после 1 секунды от удара. flow: по гладкой кривой через соседние ключи, drop: падает с разгоном, snap: рывок, over: перелёт
	local ACTS = {
		-- Grave Stomp: присел, перенёс вес, нога из-под пол до пояса, завис, и вниз всем весом. Просел и медленно выпрямился
		stomp = {
			{ 0.14, "flow", { lean = 0.16, cb = 0.16, y = -0.12, roll = -0.03, hd = -0.25, rx = 1.35, ry = 2.7, rz = -0.5, lx = -1.35, ly = 2.7, lz = -0.5, cr = 0.5, cl = 0.5 } },
			{ 0.38, "flow", { lean = -0.04, tw = 0.1, cb = 0.06, hd = -0.2, fy = 1.3, fz = -0.7, fp = 0.25, rx = 1.7, ry = 3.9, rz = -0.3, lx = -1.85, ly = 4.1, lz = -0.7, roll = 0.05, x = -0.12, z = 0.04, jw = 0.1, cr = 0.1, cl = 0.1 } },
			{ 0.64, "flow", { lean = -0.18, tw = 0.18, cb = -0.02, ct = 0.06, hd = -0.3, fy = 2.6, fz = -1.3, fp = 0.5, rx = 2.0, ry = 4.9, rz = 0.1, lx = -2.15, ly = 5.3, lz = -0.55, roll = 0.08, x = -0.2, z = 0.14, jw = 0.05, cr = 0, cl = 0 } },
			{ 0.86, "flow", { lean = -0.27, tw = 0.23, cb = -0.07, ct = 0.1, hd = -0.36, fy = 3.05, fz = -1.5, fp = 0.62, rx = 2.1, ry = 5.3, rz = 0.3, lx = -2.25, ly = 5.7, lz = -0.5, roll = 0.09, x = -0.22, z = 0.2, jw = 0.03, cr = 0, cl = 0 } },
			{ 1, "drop", { lean = 0.3, tw = -0.1, cb = 0.24, hd = 0.05, fy = 0, fz = -1.75, fp = -0.04, rx = 1.8, ry = 3.0, rz = -0.8, lx = -1.9, ly = 3.2, lz = -0.8, roll = -0.03, z = -0.2, jw = 0.5, cr = 0.4, cl = 0.4 } },
			{ 1.16, "flow", { lean = 0.44, tw = -0.15, cb = 0.4, hd = 0.16, y = -0.3, fy = 0, fz = -1.75, rx = 1.7, ry = 2.2, rz = -1.0, lx = -1.8, ly = 2.3, lz = -1.0, roll = -0.04, z = -0.26, jw = 0.62, cr = 0.7, cl = 0.7 } },
			{ 1.6, "flow", { lean = 0.28, tw = -0.08, cb = 0.24, hd = 0, y = -0.08, fy = 0, fz = -1.75, rx = 1.6, ry = 2.75, rz = -0.8, lx = -1.7, ly = 2.85, lz = -0.8, z = -0.2, jw = 0.35, cr = 0.4, cl = 0.4 } },
		},
		-- Broken Earth, Aftershock: сгрёб воздух, руки к небу, спина назад, потом и нога, и обе ладони вниз
		quake = {
			{ 0.16, "flow", { lean = 0.26, cb = 0.3, hd = -0.3, y = -0.15, rx = 1.2, ry = 2.6, rz = -1.2, lx = -1.2, ly = 2.6, lz = -1.2, jw = 0.1, cr = 0.9, cl = 0.9 } },
			{ 0.45, "flow", { lean = -0.05, cb = 0, hd = 0.05, fy = 1.2, fz = -0.6, fp = 0.2, rx = 1.9, ry = 6.4, rz = -0.9, lx = -1.9, ly = 6.4, lz = -0.9, jw = 0.45, cr = 0.3, cl = 0.3 } },
			{ 0.72, "flow", { lean = -0.27, cb = -0.16, hd = 0.32, fy = 2.4, fz = -1.2, fp = 0.45, rx = 1.45, ry = 8.7, rz = 0.05, lx = -1.45, ly = 8.7, lz = 0.05, z = 0.16, jw = 0.6, cr = 0, cl = 0 } },
			{ 0.87, "flow", { lean = -0.36, cb = -0.24, hd = 0.45, fy = 2.8, fz = -1.35, fp = 0.58, rx = 1.3, ry = 9.05, rz = 0.35, lx = -1.3, ly = 9.05, lz = 0.35, z = 0.22, jw = 0.75, cr = 0, cl = 0 } },
			{ 1, "drop", { lean = 0.5, cb = 0.4, hd = 0.3, fy = 0, fz = -1.6, fp = 0, rx = 1.8, ry = 2.2, rz = -2.2, lx = -1.8, ly = 2.2, lz = -2.2, z = -0.2, jw = 0.85, cr = 0.5, cl = 0.5 } },
			{ 1.17, "flow", { lean = 0.64, cb = 0.54, hd = 0.36, y = -0.3, fy = 0, fz = -1.6, rx = 1.9, ry = 1.5, rz = -2.3, lx = -1.9, ly = 1.5, lz = -2.3, z = -0.26, jw = 0.95, cr = 0.8, cl = 0.8 } },
			{ 1.8, "flow", { lean = 0.4, cb = 0.34, hd = 0.2, y = -0.06, fy = 0, fz = -1.6, rx = 1.7, ry = 2.5, rz = -1.8, lx = -1.7, ly = 2.5, lz = -1.8, z = -0.18, jw = 0.5, cr = 0.4, cl = 0.4 } },
		},
		-- Red Zero: ладони у пасти собирают свет, голова назад, рухнул вперёд на обе ладони и выстрелил. Луч отодвигает его назад
		cero = {
			{ 0.2, "flow", { lean = 0.2, cb = 0.24, hd = -0.3, y = -0.08, rx = 1.3, ry = 4.4, rz = -1.6, lx = -1.3, ly = 4.4, lz = -1.6, jw = 0.1, cr = 0.6, cl = 0.6 } },
			{ 0.44, "flow", { lean = 0.08, cb = 0.1, hd = 0.02, rx = 0.95, ry = 6.3, rz = -1.9, lx = -0.95, ly = 6.3, lz = -1.9, jw = 0.5, cr = 0.35, cl = 0.35 } },
			{ 0.7, "flow", { lean = -0.18, cb = -0.1, hd = 0.26, ht = 0.06, rx = 1.05, ry = 6.85, rz = -1.65, lx = -1.05, ly = 6.85, lz = -1.65, z = 0.24, jw = 0.8, gz = 0.05, cr = 0.15, cl = 0.15 } },
			{ 0.9, "flow", { lean = -0.37, cb = -0.25, hd = 0.44, rx = 1.5, ry = 6.7, rz = -1.15, lx = -1.5, ly = 6.7, lz = -1.15, z = 0.44, jw = 1.0, gz = 0.1, cr = 0, cl = 0 } },
			{ 1, "drop", { lean = 0.98, cb = 0.58, hd = 0, y = -0.7, z = 0.78, rx = 2.0, ry = 1.2, rz = -2.2, lx = -2.0, ly = 1.2, lz = -2.2, pr = 1, pl = 1, px = 2.1, pz = 1.9, jw = 1.3, gz = 1, cr = 0.1, cl = 0.1 } },
			{ 1.14, "flow", { lean = 1.06, cb = 0.64, hd = 0, y = -0.92, z = 0.86, rx = 2.0, ry = 1.2, rz = -2.2, lx = -2.0, ly = 1.2, lz = -2.2, pr = 1, pl = 1, px = 2.1, pz = 1.9, jw = 1.4, gz = 1, cr = 0.35, cl = 0.35 } },
			{ 2.2, "flow", { lean = 0.96, cb = 0.56, hd = 0, y = -0.7, z = 1.18, rx = 2.0, ry = 1.2, rz = -2.2, lx = -2.0, ly = 1.2, lz = -2.2, pr = 1, pl = 1, px = 2.1, pz = 1.9, jw = 1.3, gz = 1, cr = 0.5, cl = 0.5 } },
		},
		-- Burning Horizon: стоит прямо, луч ведёт головой
		sweep = {
			{ 0.25, "flow", { lean = 0.16, cb = 0.2, hd = -0.25, rx = 1.5, ry = 3.4, rz = -1.0, lx = -1.5, ly = 3.4, lz = -1.0, jw = 0.2, cr = 0.7, cl = 0.7 } },
			{ 0.6, "flow", { lean = -0.14, cb = -0.06, hd = 0.22, rx = 1.8, ry = 4.9, rz = -0.85, lx = -1.8, ly = 4.9, lz = -0.85, jw = 0.65, cr = 0.1, cl = 0.1 } },
			{ 0.9, "flow", { lean = -0.24, cb = -0.13, hd = 0.34, rx = 2.0, ry = 5.3, rz = -0.6, lx = -2.0, ly = 5.3, lz = -0.6, jw = 0.85, gz = 0.5, cr = 0, cl = 0 } },
			{ 1, "drop", { lean = 0.28, cb = 0.22, hd = 0, rx = 2.0, ry = 4.1, rz = -1.15, lx = -2.0, ly = 4.1, lz = -1.15, jw = 1.2, gz = 1, cr = 0.5, cl = 0.5 } },
			{ 1.25, "flow", { lean = 0.33, cb = 0.26, hd = 0, y = -0.1, rx = 2.05, ry = 3.8, rz = -1.2, lx = -2.05, ly = 3.8, lz = -1.2, jw = 1.3, gz = 1, cr = 0.6, cl = 0.6 } },
			{ 2.3, "flow", { lean = 0.24, cb = 0.2, hd = 0, rx = 1.95, ry = 4.2, rz = -1.0, lx = -1.95, ly = 4.2, lz = -1.0, jw = 1.15, gz = 1, cr = 0.4, cl = 0.4 } },
		},
		-- Red Hail: пасть к небу, на каждый выплеск вздрагивает
		hail = {
			{ 0.45, "flow", { lean = 0.1, cb = 0.14, hd = -0.1, y = -0.08, rx = 1.6, ry = 2.9, rz = -0.3, lx = -1.6, ly = 2.9, lz = -0.3, jw = 0.3, cr = 0.8, cl = 0.8 } },
			{ 1, "flow", { lean = -0.2, cb = -0.28, hd = 0.92, rx = 1.95, ry = 3.5, rz = 0.45, lx = -1.95, ly = 3.5, lz = 0.45, jw = 1.2, cr = 0.1, cl = 0.1 } },
			{ 1.7, "flow", { lean = -0.14, cb = -0.2, hd = 0.8, ht = 0.1, rx = 1.85, ry = 3.3, rz = 0.3, lx = -1.9, ly = 3.5, lz = 0.4, jw = 1.0, cr = 0.4, cl = 0.3 } },
			{ 2.4, "flow", { lean = -0.18, cb = -0.25, hd = 0.86, ht = -0.1, rx = 1.9, ry = 3.5, rz = 0.4, lx = -1.85, ly = 3.3, lz = 0.3, jw = 1.1, cr = 0.3, cl = 0.4 } },
		},
		-- Coffin Nail: отвёл плечо, кулак за голову, развернулся всем телом и вбил. Держит, вдавливает ещё раз и тянет руку назад
		crush = {
			{ 0.18, "flow", { lean = 0.1, tw = 0.14, cb = 0.14, ct = 0.1, hd = -0.2, rx = 1.5, ry = 3.0, rz = -0.9, lx = -1.5, ly = 3.4, lz = -0.9, ck = 1, jw = 0.15, cl = 0.5 } },
			{ 0.46, "flow", { lean = -0.1, tw = -0.3, cb = -0.03, ct = -0.18, hd = -0.12, hy = 0.3, rx = 2.15, ry = 6.3, rz = 0.5, lx = -1.3, ly = 4.8, lz = -1.9, ck = 1, z = 0.1, x = 0.12, jw = 0.35, cl = 0.1 } },
			{ 0.7, "flow", { lean = -0.26, tw = -0.5, cb = -0.13, ct = -0.32, hd = -0.17, hy = 0.55, rx = 1.7, ry = 8.1, rz = 1.1, lx = -1.05, ly = 5.3, lz = -2.25, ck = 1, z = 0.22, x = 0.2, jw = 0.65, cl = 0 } },
			{ 0.87, "flow", { lean = -0.35, tw = -0.6, cb = -0.2, ct = -0.4, hd = -0.2, hy = 0.66, rx = 1.5, ry = 8.6, rz = 1.35, lx = -0.95, ly = 5.5, lz = -2.35, ck = 1, z = 0.3, x = 0.22, jw = 0.8, cl = 0 } },
			{ 1, "drop", { lean = 0.86, tw = 0.24, cb = 0.5, ct = 0.2, hd = 0.5, hy = -0.1, rx = 0.15, ry = 0.95, rz = -3.25, lx = -2.0, ly = 3.2, lz = -0.3, ck = 1, z = -0.25, jw = 1.0, cl = 0.3 } },
			{ 1.16, "flow", { lean = 0.96, tw = 0.3, cb = 0.58, ct = 0.26, hd = 0.52, hy = -0.14, y = -0.26, rx = 0.12, ry = 0.95, rz = -3.3, lx = -2.1, ly = 3.5, lz = 0.1, ck = 1, z = -0.3, jw = 1.1, cl = 0.1 } },
			{ 1.5, "flow", { lean = 0.84, tw = 0.22, cb = 0.48, ct = 0.18, hd = 0.44, hy = -0.08, y = -0.1, rx = 0.15, ry = 1.1, rz = -3.25, lx = -2.0, ly = 3.1, lz = -0.2, ck = 1, z = -0.25, jw = 0.8, cl = 0.4 } },
			{ 1.72, "flow", { lean = 0.92, tw = 0.28, cb = 0.55, ct = 0.24, hd = 0.42, hy = -0.1, y = -0.2, rx = 0.13, ry = 0.9, rz = -3.3, lx = -2.0, ly = 3.2, lz = -0.1, ck = 1, z = -0.28, jw = 0.9, cl = 0.5 } },
			{ 2.2, "flow", { lean = 0.5, tw = 0.1, cb = 0.34, ct = 0.1, hd = 0.1, rx = 0.9, ry = 2.2, rz = -2.3, lx = -1.7, ly = 2.9, lz = -0.3, ck = 1, z = -0.12, jw = 0.4, cl = 0.4 } },
		},
		-- смена фазы: согнулся, обхватил дыру в животе, два раза дёрнулся, потом выпрямился и заревел
		phase = {
			{ 0.2, "flow", { lean = 0.3, cb = 0.3, hd = -0.2, y = -0.1, rx = 0.8, ry = 4.0, rz = -1.3, lx = -0.8, ly = 3.8, lz = -1.3, jw = 0.3, cr = 0.5, cl = 0.5 } },
			{ 0.42, "flow", { lean = 0.52, cb = 0.46, hd = -0.4, y = -0.3, rx = 0.5, ry = 4.4, rz = -1.4, lx = -0.5, ly = 4.2, lz = -1.4, jw = 0.05, cr = 0.8, cl = 0.8 } },
			{ 0.56, "flow", { lean = 0.42, cb = 0.38, hd = -0.2, ht = 0.16, y = -0.22, rx = 0.55, ry = 4.4, rz = -1.35, lx = -0.55, ly = 4.2, lz = -1.35, jw = 0.5, cr = 0.5, cl = 0.5 } },
			{ 0.87, "flow", { lean = 0.62, cb = 0.54, hd = -0.48, ht = -0.08, y = -0.42, rx = 0.45, ry = 4.3, rz = -1.5, lx = -0.45, ly = 4.1, lz = -1.5, jw = 0, cr = 1, cl = 1 } },
			{ 1, "snap", { lean = -0.28, cb = -0.28, hd = 0.52, rx = 2.6, ry = 6.6, rz = -0.3, lx = -2.6, ly = 6.6, lz = -0.3, jw = 1.3, cr = 0, cl = 0 } },
			{ 1.7, "flow", { lean = -0.18, cb = -0.2, hd = 0.42, ht = 0.1, rx = 2.5, ry = 6.2, rz = -0.35, lx = -2.55, ly = 6.5, lz = -0.3, jw = 1.1, cr = 0.25, cl = 0.15 } },
			{ 2.6, "flow", { lean = -0.1, cb = -0.1, hd = 0.25, rx = 2.2, ry = 5.2, rz = -0.4, lx = -2.2, ly = 5.3, lz = -0.4, jw = 0.8, cr = 0.4, cl = 0.4 } },
		},
		-- выход, w: когда вторая ладонь ударила по песку. Из песка рука, хлопнула, за ней вторая, упёрся обеими, выжал себя наверх в два рывка, встал во весь рост и заревел
		enter = {
			{ 0.02, "flow", { y = -11.8, rx = 1.0, ry = 8.4, rz = -0.6, lx = -1.0, ly = 7, lz = -0.4, cr = 0.9, cl = 0.9 } },
			{ 0.54, "flow", { y = -11.8, rx = 1.0, ry = 8.4, rz = -0.6, lx = -1.0, ly = 7, lz = -0.4, cr = 0.9, cl = 0.9 } },
			{ 0.68, "over", { y = -8.5, lean = 0.1, rx = 1.5, ry = 10.3, rz = -0.9, lx = -1.0, ly = 6.6, lz = -0.4, hd = 0.3, cr = 0, cl = 0.9 } },
			{ 0.78, "drop", { y = -8.1, lean = 0.16, rx = 1.9, ry = 8.4, rz = -1.6, lx = -1.0, ly = 6.6, lz = -0.4, pr = 1, hd = 0.2, cr = 0.1, cl = 0.9 } },
			{ 0.92, "flow", { y = -7.5, lean = 0.12, rx = 1.9, ry = 8.0, rz = -1.6, lx = -1.6, ly = 9.7, lz = -0.9, pr = 1, hd = 0.25, cr = 0.5, cl = 0 } },
			{ 1, "drop", { y = -7.0, lean = 0.3, cb = 0.1, rx = 1.9, ry = 7.4, rz = -1.6, lx = -1.9, ly = 7.4, lz = -1.6, pr = 1, pl = 1, hd = 0.05, jw = 0.1, cr = 0.5, cl = 0.1 } },
			{ 1.3, "flow", { y = -6.6, lean = 0.42, cb = 0.3, rx = 1.9, ry = 6.9, rz = -1.6, lx = -1.9, ly = 6.9, lz = -1.6, pr = 1, pl = 1, hd = -0.25, roll = 0.03, jw = 0.05, cr = 0.6, cl = 0.6 } },
			{ 1.75, "flow", { y = -4.4, lean = 0.56, cb = 0.4, rx = 1.9, ry = 4.8, rz = -1.6, lx = -1.9, ly = 4.8, lz = -1.6, pr = 1, pl = 1, hd = -0.1, roll = -0.04, jw = 0.3, cr = 0.7, cl = 0.7 } },
			{ 2.0, "flow", { y = -4.1, lean = 0.62, cb = 0.5, rx = 1.9, ry = 4.5, rz = -1.6, lx = -1.9, ly = 4.5, lz = -1.6, pr = 1, pl = 1, hd = -0.35, jw = 0.05, cr = 0.7, cl = 0.7 } },
			{ 2.45, "flow", { y = -2.1, lean = 0.66, cb = 0.5, rx = 1.9, ry = 2.8, rz = -1.7, lx = -1.9, ly = 2.8, lz = -1.7, pr = 0.95, pl = 0.95, hd = -0.25, jw = 0.15, cr = 0.6, cl = 0.6 } },
			{ 2.85, "flow", { y = -0.8, lean = 0.5, cb = 0.42, rx = 1.7, ry = 2.2, rz = -1.5, lx = -1.7, ly = 2.2, lz = -1.5, pr = 0.25, pl = 0.25, hd = -0.35, jw = 0.05, cr = 0.5, cl = 0.5 } },
			{ 3.45, "flow", { y = 0, lean = 0.1, cb = 0.14, hd = -0.32, rx = 1.38, ry = 2.75, rz = -0.55, lx = -1.38, ly = 2.75, lz = -0.55, jw = 0.05, cr = 0.4, cl = 0.4 } },
			{ 3.98, "flow", { lean = 0.13, cb = 0.2, hd = -0.3, y = -0.1, rx = 1.3, ry = 2.75, rz = -0.5, lx = -1.3, ly = 2.75, lz = -0.5, jw = 0.02, cr = 0.9, cl = 0.9 } },
			{ 4.15, "snap", { lean = -0.25, cb = -0.25, hd = 0.5, rx = 2.6, ry = 5.4, rz = -0.7, lx = -2.6, ly = 5.4, lz = -0.7, jw = 1.3, cr = 0, cl = 0 } },
			{ 4.8, "flow", { lean = -0.16, cb = -0.16, hd = 0.4, ht = 0.1, rx = 2.5, ry = 5.1, rz = -0.7, lx = -2.55, ly = 5.3, lz = -0.7, jw = 1.1, cr = 0.25, cl = 0.15 } },
			{ 5.4, "flow", { lean = -0.18, cb = -0.18, hd = 0.4, ht = -0.06, rx = 2.5, ry = 5.1, rz = -0.7, lx = -2.5, ly = 5.1, lz = -0.7, jw = 1.1, cr = 0.2, cl = 0.3 } },
		},
		-- смерть, секунды: свет рвёт его изнутри, схватился за живот, рухнул на ладони, тянет руку к луне, роняет её и уходит в песок
		fallen = {
			{ 0.16, "snap", { lean = -0.36, cb = -0.3, hd = 0.5, z = 0.3, rx = 2.4, ry = 6.0, rz = 0.4, lx = -2.4, ly = 5.6, lz = 0.2, jw = 1.3, cr = 0, cl = 0 } },
			{ 0.9, "flow", { lean = -0.42, cb = -0.34, hd = 0.55, ht = 0.14, z = 0.42, rx = 2.5, ry = 5.8, rz = 0.4, lx = -2.5, ly = 5.4, lz = 0.2, jw = 1.2, cr = 0.3, cl = 0.3 } },
			{ 1.7, "flow", { lean = 0.4, cb = 0.42, hd = -0.4, y = -0.6, rx = 0.5, ry = 4.3, rz = -1.4, lx = -0.5, ly = 4.1, lz = -1.4, jw = 0.2, cr = 0.9, cl = 0.9 } },
			{ 2.15, "flow", { lean = 0.3, cb = 0.34, hd = -0.25, y = -0.7, rx = 0.6, ry = 4.3, rz = -1.4, lx = -0.6, ly = 4.1, lz = -1.4, jw = 0.4, cr = 0.8, cl = 0.8 } },
			{ 2.5, "drop", { lean = 0.6, cb = 0.5, hd = -0.3, y = -2.4, rx = 1.9, ry = 2.6, rz = -1.6, lx = -1.9, ly = 2.6, lz = -1.6, pr = 1, pl = 1, jw = 0.2, cr = 0.1, cl = 0.1 } },
			{ 3.0, "flow", { lean = 0.66, cb = 0.54, hd = -0.36, y = -2.7, rx = 1.9, ry = 2.8, rz = -1.6, lx = -1.9, ly = 2.8, lz = -1.6, pr = 1, pl = 1, jw = 0.15, cr = 0.6, cl = 0.6 } },
			{ 4.2, "flow", { lean = 0.05, cb = -0.05, hd = 0.5, y = -3.8, rx = 0.95, ry = 9.4, rz = -1.0, lx = -1.9, ly = 4.0, lz = -1.6, pl = 1, jw = 0.8, cr = 0.05, cl = 0.6 } },
			{ 4.95, "flow", { lean = 0.04, cb = -0.07, hd = 0.52, ht = 0.08, y = -4.6, rx = 0.95, ry = 9.45, rz = -1.0, lx = -1.9, ly = 4.8, lz = -1.6, pl = 1, jw = 0.7, cr = 0.5, cl = 0.6 } },
			{ 5.3, "drop", { lean = 0.4, cb = 0.3, hd = -0.2, y = -5.8, rx = 1.9, ry = 6.2, rz = -1.6, lx = -1.9, ly = 6.2, lz = -1.6, pr = 1, pl = 1, jw = 0.3, cr = 0.2, cl = 0.6 } },
			{ 6.4, "flow", { lean = 0.2, cb = 0.1, hd = 0.3, y = -9.6, rx = 1.7, ry = 9.2, rz = -1.2, lx = -1.7, ly = 9.2, lz = -1.2, pr = 1, pl = 1, px = 1.7, pz = 1.3, jw = 0.4, cr = 0.9, cl = 0.9 } },
			{ 7.3, "flow", { lean = 0, cb = 0, hd = 0.3, y = -12.8, rx = 1.0, ry = 8.6, rz = -0.6, lx = -1.0, ly = 8.6, lz = -0.6, jw = 0.4, cr = 0.9, cl = 0.9 } },
			{ 30, "flow", { lean = 0, cb = 0, hd = 0.3, y = -12.8, rx = 1.0, ry = 8.6, rz = -0.6, lx = -1.0, ly = 8.6, lz = -0.6, jw = 0.4, cr = 0.9, cl = 0.9 } },
		},
	}
	-- привычки, секунды: наклонился и разглядывает, перебирает когтями у лица, схватился за дыру, потянулся, вслушивается в песок
	local HABITS = {
		{ { 0.9, "flow", { lean = 0.34, cb = 0.34, hd = -0.05, ht = 0.3, rx = 1.5, ry = 2.5, rz = -1.0, lx = -1.5, ly = 2.6, lz = -0.9, jw = 0.5, cr = 0.1, cl = 0.5 } }, { 1.8, "flow", { lean = 0.4, cb = 0.38, hd = 0, ht = -0.28, rx = 1.6, ry = 2.4, rz = -1.2, lx = -1.5, ly = 2.5, lz = -1.0, jw = 0.7, cr = 0.6, cl = 0.1 } } },
		{ { 0.8, "flow", { lean = 0.08, tw = 0.14, hd = -0.15, ht = 0.14, rx = 1.05, ry = 5.3, rz = -1.9, cr = 0, jw = 0.3 } }, { 1.3, "flow", { lean = 0.1, tw = 0.16, hd = -0.18, ht = 0.18, rx = 1.0, ry = 5.5, rz = -2.0, cr = 1, jw = 0.4 } }, { 1.8, "flow", { lean = 0.08, tw = 0.14, hd = -0.15, ht = 0.1, rx = 1.05, ry = 5.4, rz = -1.95, cr = 0, jw = 0.3 } }, { 2.3, "flow", { lean = 0.1, tw = 0.1, rx = 1.0, ry = 5.2, rz = -1.8, cr = 1, jw = 0.5 } } },
		{ { 0.7, "flow", { lean = 0.3, cb = 0.26, hd = -0.3, y = -0.12, rx = 0.55, ry = 4.3, rz = -1.35, cr = 0.5, jw = 0.1 } }, { 1.1, "flow", { lean = 0.36, cb = 0.32, hd = -0.35, ht = 0.16, y = -0.18, rx = 0.5, ry = 4.35, rz = -1.3, cr = 0.9, jw = 0 } }, { 1.8, "flow", { lean = 0.02, cb = 0, hd = 0.14, rx = 1.7, ry = 3.4, rz = -0.8, cr = 0, jw = 0.8 } } },
		{ { 0.9, "flow", { lean = -0.16, cb = -0.16, hd = 0.3, ht = 0.2, rx = 2.1, ry = 3.9, rz = 0.3, lx = -2.1, ly = 3.9, lz = 0.3, cr = 0, cl = 0, jw = 0.7 } }, { 1.7, "flow", { lean = -0.12, cb = -0.12, hd = 0.24, ht = -0.26, rx = 2.0, ry = 3.6, rz = 0.3, lx = -2.1, ly = 4.1, lz = 0.2, cr = 0.5, cl = 0.3, jw = 0.5 } } },
	}
	local MIRROR = { rx = { "lx", -1 }, lx = { "rx", -1 }, ry = { "ly", 1 }, ly = { "ry", 1 }, rz = { "lz", 1 }, lz = { "rz", 1 }, cr = { "cl", 1 }, cl = { "cr", 1 }, tw = { "tw", -1 }, ht = { "ht", -1 }, ct = { "ct", -1 }, roll = { "roll", -1 } }
	Rig.GiantActs = ACTS -- имена поз: тест проверяет каждую
	-- оглушён: сгорбился, голова ходит
	local DAZE = { lean = 0.5, cb = 0.45, hd = -0.4, rx = 1.5, ry = 2.5, rz = -1.5, lx = -1.5, ly = 2.5, lz = -1.5, jw = 0.5 }
	local EASE = {
		drop = function(k) return k ^ 2.4 end,
		snap = function(k) return 1 - (1 - k) ^ 4 end,
		over = function(k) local q = k - 1; return 1 + 2.7 * q ^ 3 + 1.7 * q * q end,
	}
	-- поза в момент t. from: откуда начал (прошлая поза), out: за сколько секунд в конце вернётся в стойку. Вернёт позу, вес и кончилось ли
	local function sample(list, t, w, hold, from, out)
		local function when(q)
			return q <= 1 and q * w or w + q - 1
		end
		local n, i = #list, 1
		while i < n and t >= when(list[i][1]) do
			i += 1
		end
		local key, P = list[i], {}
		local t1, t0 = when(key[1]), i > 1 and when(list[i - 1][1]) or 0
		local a = i > 1 and list[i - 1][3] or from
		local d = max(0.01, t1 - t0)
		local k = clamp((t - t0) / d, 0, 1)
		local ease = EASE[key[2]]
		if ease then
			k = ease(k)
			for f, v in REST do
				local x = a[f] or v
				P[f] = x + ((key[3][f] or v) - x) * k
			end
		else
			-- гладкая кривая: через ключ проходит, не останавливаясь. Касательная ноль там, где движение поворачивает, и перед ударом
			local z, c = i > 2 and list[i - 2][3] or i == 2 and from or nil, list[i + 1]
			local tz, tc = i > 2 and when(list[i - 2][1]) or 0, c and when(c[1]) or t1
			if i > 1 and EASE[list[i - 1][2]] then
				z = nil
			end
			if c and EASE[c[2]] then
				c = nil
			end
			local k2, k3 = k * k, k * k * k
			for f, v in REST do
				local p0, p1 = a[f] or v, key[3][f] or v
				local m, m0, m1 = (p1 - p0) / d, 0, 0
				if z then
					local q = (p0 - (z[f] or v)) / max(0.01, t0 - tz)
					m0 = q * m > 0 and 2 * q * m / (q + m) or 0
				end
				if c then
					local q = ((c[3][f] or v) - p1) / max(0.01, tc - t1)
					m1 = q * m > 0 and 2 * q * m / (q + m) or 0
				end
				P[f] = (2 * k3 - 3 * k2 + 1) * p0 + (k3 - 2 * k2 + k) * d * m0 + (3 * k2 - 2 * k3) * p1 + (k3 - k2) * d * m1
			end
		end
		local last = max(when(list[n][1]), hold)
		return P, 1 - ss(last, last + out, t), t > last + out
	end

	-- сустав в точке a, его «вниз» смотрит в точку b
	-- pin: упёрся ладонью в точку at (место на земле), кисть ложится плашмя пальцами вперёд. curl: пальцы
	local function limb(self, side, root, hand, s, pin, at, curl)
		local J, x = self.frames, side == "L" and -1 or 1
		local sh = J.chest * V(x * 0.62 * s, 0.7 * s, 0)
		local pole = root.RightVector * x * 1.1 - root.UpVector * 0.5 - root.LookVector * 0.7
		local elbow, palm = B.reach(sh, (root * CF(hand * s)).Position:Lerp(at, pin), 1.9 * s, 1.75 * s, pole)
		local front = root.LookVector * 0.8 + root.UpVector * 0.3 - root.RightVector * x * 0.5
		J["arm" .. side], J["fore" .. side] = B.boneAt(sh, elbow, front), B.boneAt(elbow, palm, front)
		local turn = J["fore" .. side].Rotation
		-- кисть отстаёт от предплечья: тяжёлая, хлещет следом
		local w = self.wrist[side]
		turn *= ANG(w.x, 0, 0)
		if pin > 0.01 then
			turn = turn:Lerp(CFrame.fromMatrix(Vector3.zero, -root.RightVector, -root.LookVector, root.UpVector) * ANG(0, 0, x * 0.28), pin)
		end
		local fist = turn + palm
		J["fist" .. side] = fist
		-- пальцы гнутся к ладони (вперёд -Z): на песке наоборот скребут вниз
		local c = curl * (1 - 0.45 * pin)
		local fing = fist * CF(0, -0.64 * s, 0) * ANG(0.95 * c - 0.12, 0, 0)
		J["fing" .. side] = fing
		J["tip" .. side] = fing * CF(0, -0.4 * s, -0.05 * s) * ANG(1.15 * c, 0, 0)
		J["thumb" .. side] = fist * CF(-x * 0.24 * s, -0.32 * s, -0.02 * s) * ANG(0.55 * c, 0, x * 0.35 * (c - 0.3))
	end

	-- ЗВЕНЬЯ снизу вверх: имя, высота сустава над прошлым, доля наклона пояса и груди, жёсткость пружины, насколько отстаёт
	local SPINE = {
		{ "skirtB", 1.1, 0.07, 0, 9, 0.02 }, { "skirtC", 0.9, 0.15, 0, 8.4, 0.03 }, { "hips", 1.0, 0.26, 0, 7.8, 0.045 }, { "waist", 0.85, 0.28, 0.1, 7.2, 0.055 },
		{ "ribs", 1.1, 0.24, 0.4, 6.6, 0.065 }, { "chest", 0.7, 0, 0.5, 6, 0.075 }, { "neck", 1.55, 0, 0, 7.4, 0.1 },
	}
	local function spring(o, goal, k, damp, dt)
		-- шагами не длиннее 1/90: на слабом телефоне не взорвётся
		local n = math.ceil(dt * 90)
		for _ = 1, n do
			local h = dt / n
			o.v += ((goal - o.x) * k * k - o.v * 2 * damp * k) * h
			o.x += o.v * h
		end
	end

	return function(self, dt, feet, w, ph, hurt, die)
		local s, J = self.scale, self.frames
		if not self.bones then
			self.bones, self.wrist = {}, { L = { x = 0, v = 0 }, R = { x = 0, v = 0 } }
			for i = 1, #SPINE do
				self.bones[i] = { p = { x = 0, v = 0 }, r = { x = 0, v = 0 }, y = { x = 0, v = 0 } }
			end
			self.sink, self.twitch, self.twitchIn, self.heavy = { x = 0, v = 0 }, { x = 0, v = 0 }, 3, 0.55
		end
		dt = min(dt, 0.1)
		local br, step = sin(ph * 0.35), sin(ph * 0.42)
		local P = table.clone(REST)
		-- куда идёт (вбок, вперёд) в своих осях и как быстро поворачивается: на повороте тоже переступает
		local at, look = feet.Position, feet.LookVector
		local go = self.feetWas and dt > 0 and feet:VectorToObjectSpace(at - self.feetWas) / (dt * s) or Vector3.zero
		local spin = self.lookWas and dt > 0 and clamp(self.lookWas:Cross(look).Y / dt, -2, 2) or 0
		self.feetWas, self.lookWas = at, look
		go = go.Magnitude > 6 and go.Unit * 6 or go
		self.spin = (self.spin or 0) + (spin - (self.spin or 0)) * min(1, dt * 5)
		local flat = V(go.X, 0, go.Z)
		self.way = (self.way or V(0, 0, -1)):Lerp(flat.Magnitude > 0.1 and flat.Unit or V(0, 0, -1), min(1, dt * 4))
		w = max(w, min(0.75, abs(self.spin) * 1.4))
		-- дышит всем телом, вес медленно переходит с ноги на ногу, на ходу переваливается и проседает на каждом шаге
		local idle = 1 - w
		P.lean += 0.022 * br + 0.06 * w
		P.cb += 0.03 * sin(ph * 0.35 - 0.7)
		P.x += 0.2 * sin(ph * 0.28) * idle + 0.16 * step * w
		P.y -= (0.04 * (1 + br) + 0.06 * abs(sin(ph * 0.28))) * idle + (0.1 + 0.1 * cos(ph * 0.84)) * w
		P.tw += 0.13 * sin(ph * 0.28 + 0.6) * idle + 0.17 * step * w + 0.12 * self.spin
		P.ct -= 0.09 * sin(ph * 0.28 + 0.1) * idle + 0.14 * step * w
		P.roll += 0.05 * sin(ph * 0.28) * idle + 0.075 * step * w - 0.05 * clamp(go.X, -1, 1)
		P.hy += 0.2 * sin(ph * 0.19) * idle - 0.05 * step * w + 0.25 * self.spin
		P.ht += 0.1 * sin(ph * 0.31)
		P.jw += 0.07 * sin(ph * 0.35 - 0.4)
		P.ry += 0.16 * sin(ph * 0.35 - 0.3) - 0.2 * step * w
		P.ly += 0.16 * sin(ph * 0.35 - 0.8) + 0.2 * step * w
		P.rx += 0.18 * (0.5 + 0.5 * sin(ph * 0.28 - 0.9)) * idle
		P.lx -= 0.18 * (0.5 - 0.5 * sin(ph * 0.28 - 0.9)) * idle
		P.rz += 0.24 * sin(ph * 0.28 - 0.6) * idle + 0.75 * step * w
		P.lz -= 0.24 * sin(ph * 0.28 - 0.6) * idle + 0.75 * step * w
		P.cr += 0.28 * sin(ph * 0.37)
		P.cl += 0.28 * sin(ph * 0.33 + 1.7)
		-- раз в несколько секунд шея хрустит: голова рывком к плечу и медленно обратно
		self.twitchIn -= dt
		if self.twitchIn < 0 then
			self.twitchIn = 4 + 3 * abs(sin(ph * 1.7))
			self.twitch.v = (sin(ph * 3.1) > 0 and 1 or -1) * 3.4
		end
		spring(self.twitch, 0, 4.2, 0.55, dt)
		P.ht += self.twitch.x * idle

		local on, side = self.actOn, 1
		-- ПРИВЫЧКИ: пока не бьёт, каждые пару секунд что-то делает. Смотрит на игрока всё время
		if self.eye and not on and not die then
			self.gaze = self.eye
			P.gz = 0.55
		end
		if on or die or self.dazeT then
			self.habit, self.habitIn = nil, 1
		elseif self.habit then
			local q = self.habit
			q.t += dt
			local Q, k, over = sample(q.list, q.t, 1, 0, REST, 0.9)
			k *= ss(0, 0.5, q.t)
			for f, v in Q do
				local to = f == "gz" and P.gz or v
				if q.side < 0 then
					-- то же другой рукой
					local m = MIRROR[f]
					to = m and Q[m[1]] * m[2] or to
				end
				P[f] += (to - REST[f]) * (f == "gz" and 0 or k)
			end
			if over then
				self.habit, self.habitIn = nil, 0.7
			end
		else
			self.habitIn = (self.habitIn or 1) - dt
			if self.habitIn < 0 then
				self.habitN = (self.habitN or 0) + 1
				self.habit = { t = 0, list = HABITS[(self.habitN - 1) % #HABITS + 1], side = self.habitN % 3 == 0 and -1 or 1 }
			end
		end
		if on then
			if not on.from then
				-- новая поза начинается с того, как он стоял, а не со стойки. Удар другой ногой: прошлая поза зеркально
				local was = self.was or P
				on.from = table.clone(was)
				if (self.wasSide or 1) ~= on.side then
					local q = on.from
					q.rx, q.lx, q.ry, q.ly, q.rz, q.lz = -was.lx, -was.rx, was.ly, was.ry, was.lz, was.rz
					q.cr, q.cl, q.pr, q.pl = was.cl, was.cr, was.pl, was.pr
					for _, f in { "tw", "ct", "roll", "hy", "ht", "x" } do
						q[f] = -was[f]
					end
					q.fy, q.fz, q.fp = 0, 0, 0
				end
			end
			on.t += dt
			side = on.side
			local Q, k, over = sample(ACTS[on.name], on.t, on.w, on.hold, on.from, 0.85)
			for f, v in Q do
				P[f] += (v - P[f]) * k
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
		-- и посреди удара тело дышит и ходит: мёртвых остановок нет
		if on then
			P.lean += 0.025 * sin(ph * 0.9)
			P.tw += 0.03 * sin(ph * 0.7)
			P.ht += 0.05 * sin(ph * 0.8 + 1)
			P.roll += 0.015 * sin(ph * 0.6)
		end
		P.cb -= 0.06 * hurt
		P.hd += 0.12 * hurt
		if die then
			self.dieFrom = self.dieFrom or table.clone(self.was or REST)
			P = sample(ACTS.fallen, die, 1, 99, self.dieFrom, 1)
			P.roll += 0.03 * sin(die * 30) * (1 - ss(0.6, 1.6, die))
		end
		-- УДАР О ЗЕМЛЮ (ступня, ладонь, кулак): всё тело проседает и отходит медленно
		local was = self.was
		if was and dt > 0 then
			local hit = (was.fy > 0.25 and P.fy <= 0.25 and P.fy < was.fy and 1 or 0) + ((was.pr < 0.9 and P.pr >= 0.9 or was.pl < 0.9 and P.pl >= 0.9) and 0.9 or 0) + (was.ck > 0.5 and was.ry > 1.6 and P.ry <= 1.6 and 1.2 or 0)
			if hit > 0 then
				self.sink.v -= 2.6 * hit
				for i, b in self.bones do
					b.p.v += 0.11 * i * hit
				end
			end
		end
		spring(self.sink, 0, 7, 0.42, dt)
		self.was, self.wasSide = table.clone(P), side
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
			P.tw, P.ct, P.roll, P.hy, P.ht, P.x, P.pr, P.pl, P.cr, P.cl = -P.tw, -P.ct, -P.roll, -P.hy, -P.ht, -P.x, P.pl, P.pr, P.cl, P.cr
		end
		-- ИНЕРЦИЯ: насколько быстро он едет и как быстро меняется поза. Звено получает толчок против движения, дальше его возвращает пружина
		local bend = { p = P.lean + P.cb - 0.5 * P.z + 0.16 * go.Z, r = P.roll + 0.5 * P.x - 0.1 * go.X, y = P.tw + P.ct }
		local past, rate = self.bend or bend, {}
		for c, v in bend do
			rate[c] = dt > 0 and clamp((v - past[c]) / dt, -9, 9) or 0
		end
		self.bend = bend
		local old = self.rate or { p = 0, r = 0, y = 0 }
		for i, q in SPINE do
			for c, o in self.bones[i] do
				o.v -= (rate[c] - old[c]) * q[6] * 1.5
				spring(o, 0, q[5], 0.34, dt)
				o.x = clamp(o.x, -0.07, 0.07)
			end
		end
		self.rate = rate
		for k, o in self.wrist do
			o.v += (rate.p - old.p) * 0.3
			spring(o, 0, 8, 0.35, dt)
			o.x = clamp(o.x, -0.6, 0.6)
		end

		self.gust = max(self.gust or 0, 0.16 + 0.08 * sin(ph * 0.21)) -- ветер пустыни: плащ и шлейф никогда не висят мёртво
		local root = feet * CF(P.x * s * 0.4, (P.y + clamp(self.sink.x, -0.5, 0.05)) * s, P.z * s) * ANG(0, 0, P.roll * 0.55)
		J.root, J.skirt = root, root
		-- подол чуть закручивается вслед за поясом, дальше каждое звено добавляет свою долю
		local up = root
		for i, q in SPINE do
			local o = self.bones[i]
			up = up * CF(0, q[2] * s, 0) * ANG(-(P.lean * q[3] + P.cb * q[4]) + -o.p.x, P.tw * q[3] + P.ct * q[4] + o.y.x, P.roll * 0.45 / #SPINE + o.r.x)
			if q[1] ~= "neck" then
				J[q[1]] = up
			end
		end
		J.torso = J.chest
		local neck = up
		local head = neck * ANG(P.hd, P.hy, P.ht)
		if P.gz > 0.01 and self.gaze then
			-- смотрит пастью в точку, но шею не ломает
			local d = neck:PointToObjectSpace(self.gaze)
			local yaw = clamp(math.atan2(-d.X, -d.Z), -1.1, 1.1)
			local pitch = clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -1.1, 0.9)
			head = head:Lerp(neck * ANG(0, yaw, 0) * ANG(pitch, 0, 0), min(1, P.gz))
		end
		J.head = head
		J.cape, J.hat = J.chest, head
		local tail = self.bones[#SPINE]
		self:spot("tip", head, ANG(clamp(-tail.p.x * 2.2 - 0.1, -0.5, 0.5), 0, clamp(tail.r.x * 2.2, -0.5, 0.5)))
		self:spot("jaw", head, ANG(-0.72 * P.jw, 0, 0), V(0, -0.16 * P.jw, 0))
		limb(self, "R", root, R, s, clamp(P.pr, 0, 1), feet * V(P.px * s, 0.2 * s, -P.pz * s), clamp(P.cr, 0, 1))
		limb(self, "L", root, L, s, clamp(P.pl, 0, 1), feet * V(-P.px * s, 0.2 * s, -P.pz * s), clamp(P.cl, 0, 1))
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
				for _, j in { "fist", "fing", "tip", "thumb" } do
					self:hide(j .. k, hard == k)
				end
			end
		end
		-- ступни: бьёт та, что впереди, на ходу шагают обе. Носок гнётся, пока пятка отрывается
		local hem = feet * CF(0, P.y * s, P.z * s)
		for _, k in { "L", "R" } do
			local x = k == "L" and -1 or 1
			local mine = x == side and 1 or 0
			local a = ph * 0.42 + (x > 0 and 0 or PI)
			local rise = max(0, cos(a)) * w
			local fy = P.fy * mine + 0.5 * rise ^ 1.5
			-- ступня идёт туда, куда идёт он: вперёд, назад или вбок
			local swing = 0.6 * sin(a) * w
			local fz = P.fz * mine + swing * self.way.Z - 0.1 * w
			local sole = hem * CF((x * 0.46 + 0.5 * swing * self.way.X) * s, max(0, fy) * s, fz * s) * ANG(P.fp * mine + 0.3 * rise * sin(a + 0.8), 0, 0)
			J["foot" .. k] = sole
			J["toe" .. k] = sole * CF(0, 0.15 * s, -1.05 * s) * ANG(-0.35 * clamp(fy * 0.4, 0, 1) + 0.25 * rise, 0, 0)
			local ankle = sole * V(0, 0.5 * s, 0.05 * s)
			local hip = J.hips * V(x * 0.46 * s, 0.2 * s, 0)
			J["leg" .. k] = B.boneAt(ankle + (hip - ankle).Unit * 0.5 * s, ankle, root.LookVector + root.UpVector * 0.3)
			-- полы расходятся перед ногой, нижний кусок свисает и догоняет
			local open = clamp(0.32 * fy + 0.3 * max(0, -fz), 0, 1.1)
			local lag = self.bones[3]
			local flap = J.hips * CF(x * 0.42 * s, 0.1 * s, -0.9 * s) * ANG(1.2 * open + P.lean * 0.3 + lag.p.x, 0, x * open * 0.1)
			J["flap" .. k] = flap
			J["knee" .. k] = flap * CF(x * 0.04 * s, -1.42 * s, -0.37 * s) * ANG(-1.3 * open + P.lean * 0.15 + lag.p.x * 1.6, 0, lag.r.x)
		end
	end
end
