-- УДАРЫ ВСЕХ ГЕРОЕВ: позы скиллов (кроме катсцен: forge и moonfall в Rig и Crew; tsunami и moonshot здесь). Приёмы и пометки: Moves.luau
-- Углы: a рука вперёд и вверх, o в сторону, e локоть, i внутрь, l нога вперёд, k колено, s нога в сторону, f носок вниз,
-- lean наклон вперёд, tw правое плечо вперёд, head взгляд вверх, y выше, z назад, yaw поворот влево, flip сальто назад, roll колесо влево,
-- wp, wy, wr куда смотрит оружие (вверх, влево, вокруг себя) в осях героя.
-- w: замах (сервер бьёт ровно в w, время не менять), e: момент из фигур скилла, self: чей это танец.
return function(Rig, tools)
	local K, DANCES, S, Moves = tools.K, tools.DANCES, tools.Shapes, tools.Moves
	local PI, TAU = math.pi, math.pi * 2
	local V = Vector3.new

	-- стойка героя прямо сейчас: с неё танец начинается и в неё возвращается. more: полные обороты, накопленные за танец
	local function stand(self, more)
		local P = self and (self.titanOn and self:titanIdle(self.phase) or self.crewOn and self:crewIdle(self.phase)) or {}
		P = table.clone(P)
		for k, v in more or {} do
			P[k] = v
		end
		return P
	end
	-- поза с правками
	local function with(P, more)
		P = table.clone(P)
		for k, v in more do
			P[k] = v
		end
		return P
	end
	local function dance(o, keys)
		o.anime = true
		for i, k in keys do
			o[i] = k
		end
		return o
	end

	---------------------------------------------------------------------------
	-- TOLM (Common, мир 2): тяжёлый меч. Движется всё тело и ничего не застывает: взгляд уходит к цели первым, за ним таз, рёбра, плечо, локоть,
	-- и только потом кисть с мечом. Ступни стоят на земле (n), а таз переезжает над ними, шаги настоящие: снял ногу, перенёс, поставил.
	-- Кадр пишет только то, что изменилось: остальное тянется из прошлого. Плавность даёт silk, доли тела chain = "heavy" (Moves)
	-- two: обе руки на рукояти
	local CUT1, CUT2 = "FFC2C4", "FF2032"
	local REST = { nxL = -0.78, nyL = 0, nzL = -0.33, nxR = 0.83, nyR = 0, nzR = 0.27 } -- где ступни в стойке
	local function heavy(self, o, list, back)
		local P = with(stand(self), REST)
		P.nL, P.nR = 0, 0
		o.silk, o.anime, o.chain, o.tool = true, true, "heavy", "blade"
		o[1] = K(0, P)
		for i, e in ipairs(list) do
			P = with(P, e[2])
			o[i + 1] = K(e[1], P, e[3])
		end
		-- конец: ступни уже на своих местах, тело доезжает в стойку. back: { когда, накопленные обороты }
		local E = with(stand(self, back[2]), REST)
		E.nL, E.nR = 1, 1
		table.insert(o, K(back[1] - 0.16, with(E, { y = -0.13, lean = 0.08, sx = 0.05, uL = 0.03, uR = 0.02 })))
		table.insert(o, K(back[1], with(E, { nL = 0, nR = 0 }), "slow"))
		return o
	end
	-- Azure Slash, по слову владельца (2027-01-01: «оба тяжелее»): осел, утащил меч за спину, подержал его над плечом, и весь вес ушёл в один удар сверху вниз.
	-- Сами движения записаны в Blender (AzureClip): с земли и отдельно в воздухе. Здесь только длина, толчки и пыль. e: насколько вверх или вниз смотрит цель
	function DANCES.toll(w, e, self)
		local P = with(stand(self), { nL = 0, nR = 0 })
		return {
			anime = true, legs = true, tool = "blade", hit = w, free = w + 0.5, clip = { pitch = math.asin(math.clamp(e or 0, -1, 1)) },
			hits = { { w, 0.05, 1.6 } }, steps = { { w * 0.19, "R", 1.4 }, { w * 0.66, "L", 2 } }, cam = { { w, 6 } },
			K(0, P), K(w, P), K(w + 0.92, P),
		}
	end
	-- Afterglow: вытянул меч перед собой, на нём вспыхнула энергия. Топнул и скрутился влево: меч ушёл через всё тело за левое плечо, копит. Проскочил, не раскручиваясь,
	-- проехал на ступнях, сжался ещё туже, и один широкий взмах слева направо всем телом. Меч ушёл далеко вправо, он тяжело выпрямляется
	function DANCES.breath(w, tip, self)
		local q, at = S.HushT, w * S.TollStomp.breath
		local h = w + q
		return heavy(self, {
			hit = h, from = w, free = h + 0.3, hits = { { h, 0.1, 2.1 } }, steps = { { at, "R", 1.5 }, { w - 0.03, "R", 2 }, { w + 0.14, "L", 1.7 }, { h, "L", 2 } }, cam = { { w, 3 } },
			smear = { { h - 0.05, h + 0.14, "blade", CUT1, CUT2 } },
		}, {
			{ at * 0.3, { nL = 1, nR = 1, sx = 0.08, y = -0.14, lean = 0.05, tw = 0.25, bow = -0.04, hy = -0.08, uL = 0.05, uR = 0.1, aR = 0.8, oR = 0.12, eR = 0.5, wpR = 0.25, wyR = -0.5, wrR = 0, aL = 0.4, eL = 1.0 } },
			{ at * 0.62, { sx = 0.1, y = -0.08, lean = -0.04, tw = 0.42, bow = -0.06, hy = -0.14, head = 0.05, nyR = 0.2, nzR = 0.6, aR = 1.42, oR = 0.05, eR = 0.15, wpR = 0.35, wyR = -0.1, aL = -0.2, oL = 0.45, eL = 0.9 } },
			{ at, { sx = -0.08, y = -0.5, z = 0.35, lean = 0.36, tw = 0.8, bow = 0.08, hy = -0.4, head = 0.2, nyR = 0, nzR = 1.15, nxR = 0.92, aR = 1.2, oR = -0.35, eR = 0.75, wpR = 0.5, wyR = 0.9, wrR = 0.3, aL = 0.5, oL = 0.3, eL = 1.2, iL = 0.4, uL = 0.04, uR = 0.06 } },
			{ at + (w - at) * 0.35, { sx = -0.14, y = -0.82, z = 0.55, lean = 0.6, tw = 1.08, bow = 0.14, hy = -0.62, head = 0.36, nyL = 0, aR = 1.02, oR = -0.55, eR = 1.05, wpR = 0.6, wyR = 1.7, wrR = 0.5, aL = 0.75, oL = 0.15, eL = 1.45, iL = 0.6, uR = 0.02 } },
			{ at + (w - at) * 0.72, { sx = -0.16, y = -0.94, z = 0.7, lean = 0.72, tw = 1.2, yaw = 0.12, bow = 0.17, hy = -0.72, head = 0.44, aR = 0.96, oR = -0.62, eR = 1.18, wpR = 0.62, wyR = 1.95, wrR = 0.55, uL = 0.12, uR = -0.04 } },
			{ w - 0.05, { sx = -0.08, y = -0.98, z = 0.62, lean = 0.82, bow = 0.14, nyR = 0.08, lL = 1.18, kL = 1.4, lR = -0.8, kR = 0.8 } },
			{ w + 0.04, { nL = 0, nR = 0, sx = 0, y = -0.55, z = -0.7, lean = 0.86, tw = 1.12, yaw = 0.2, bow = 0.1, hy = -0.6, head = 0.5, lL = 1.15, kL = 0.45, lR = -1.0, kR = 0.1, sL = 0.12, sR = 0.12, flip = -(tip or 0) * 0.5 } },
			{ w + 0.12, { y = -0.58, z = -0.6, lean = 0.74, tw = 1.16, flip = -(tip or 0) * 0.25, lL = 1.1, kL = 0.6, lR = -0.95, sL = 0.18, sR = 0.2 } },
			{ w + 0.2, { nL = 0.8, nR = 0.8, nxL = -0.84, nyL = 0, nzL = -1.2, nxR = 0.95, nyR = 0.03, nzR = 1.0, y = -0.72, z = -0.25, lean = 0.6, tw = 1.22, yaw = 0.26, bow = 0.14, hy = -0.7, head = 0.36, flip = 0, lL = 1.0, kL = 0.8, lR = -0.85 } },
			{ h - 0.12, { nL = 1, nR = 1, nyR = 0, y = -0.92, z = 0.06, lean = 0.66, tw = 1.34, yaw = 0.42, bow = 0.2, hy = -0.82, head = 0.3, aR = 0.92, oR = -0.68, eR = 1.24, wpR = 0.55, wyR = 2.08, aL = 0.85, eL = 1.5, uL = 0.14, uR = -0.08 } },
			{ h - 0.05, { sx = -0.06, y = -0.88, tw = 1.3, yaw = 0.4, wpR = 0.35, wyR = 1.95, wrR = 0.2, eR = 1.0 } },
			{ h, { sx = 0.08, y = -0.6, z = -0.2, lean = 0.34, tw = -0.35, yaw = -0.35, bow = -0.1, hy = 0.2, head = 0.08, nzL = -1.35, nyR = 0.05, aR = 1.42, oR = 0.35, eR = 0.05, wpR = 0, wyR = -0.1, wrR = -1.3, aL = -0.4, oL = 0.9, eL = 0.4, iL = 0, uL = 0, uR = 0.08 }, "snap" },
			{ h + 0.08, { sx = 0.14, y = -0.74, z = -0.28, lean = 0.36, tw = -1.12, yaw = -0.62, bow = -0.18, hy = 0.62, aR = 1.3, oR = 1.25, wpR = -0.06, wyR = -1.35, wrR = -1.4, aL = -0.75, oL = 1.1 } },
			{ h + 0.2, { sx = 0.18, y = -0.86, tw = -1.3, yaw = -0.68, bow = -0.2, hy = 0.72, aR = 1.12, oR = 1.38, wpR = -0.12, wyR = -1.85, aL = -0.85, uL = 0.1, uR = -0.06 } },
			{ h + 0.36, { sx = 0.14, y = -0.8, z = -0.22, lean = 0.32, tw = -1.18, yaw = -0.58, bow = -0.14, hy = 0.62, aR = 0.85, oR = 1.2, eR = 0.1, wpR = -0.22, wyR = -2.0, aL = -0.6, eL = 0.5, uR = 0.02 } },
			{ h + 0.54, { sx = 0.05, y = -0.5, z = -0.1, lean = 0.22, tw = -0.72, yaw = -0.3, bow = -0.05, hy = 0.35, head = 0, nyR = 0, aR = 0.35, oR = 0.8, eR = 0.18, wpR = -0.36, wyR = -2.05, wrR = -0.9, aL = -0.2, oL = 0.65, eL = 0.75, iL = 0.2, uL = 0.08, uR = 0.03 } },
			{ h + 0.72, { sx = 0.12, y = -0.22, z = 0, lean = 0.12, tw = -0.3, yaw = -0.08, bow = -0.06, hy = 0.12, nyL = 0.2, nzL = -0.8, nxL = -0.8, aR = -0.05, oR = 0.46, eR = 0.25, wpR = -0.42, wyR = -2.15, wrR = -0.4, aL = 0.1, oL = 0.3, eL = 1.0, iL = 0.45 } },
			{ h + 0.9, { sx = -0.12, y = -0.16, lean = 0.08, tw = -0.15, yaw = 0, bow = 0.05, nyL = 0, nzL = -0.33, nxL = -0.78, nyR = 0.18, nzR = 0.6, nxR = 0.86, aR = -0.22, oR = 0.35, wyR = -2.3, aL = 0.3, oL = 0.16, eL = 1.15, iL = 0.55 } },
		}, { h + 1.22 })
	end
	-- Still Blade: топнул, взлетел и вбил меч перед собой, встал на колено и ждёт: дышит, поднял взгляд. Потом вырывает меч и дважды проворачивается вместе с ним
	function DANCES.answer(w, _, self)
		local q, at = S.AnswerAt, w * S.TollStomp.answer
		local h = w + q
		return heavy(self, {
			hit = h, free = h + 0.5, hits = { { w, 0.08, 1.5 }, { h, 0.1, 2.2 } }, steps = { { at, "R", 1.4 }, { w, "L", 2.2 }, { h - 0.03, "R", 2 }, { h + 0.32, "L", 2 } }, cam = { { w, 3 }, { h, 6 } },
			smear = { { h - 0.12, h + 0.26, "blade", CUT1, CUT2 } },
		}, {
			{ at * 0.3, { nL = 1, nR = 1, sx = -0.1, y = -0.12, lean = 0.08, tw = -0.2, bow = 0.06, hy = 0.12, uR = 0.08, nyR = 0.14, nzR = 0.35, aR = -0.12, oR = 0.42, eR = 0.45, wpR = -0.3, wyR = -2.0 } },
			{ at * 0.68, { sx = -0.14, y = -0.1, lean = 0.06, tw = -0.42, bow = 0.08, hy = 0.24, nyR = 0.24, nzR = 0.62, aR = 0.3, oR = 0.4, eR = 0.75, wpR = -0.2, wyR = -1.3, wrR = -0.25, two = 0.3, aL = 0.6, eL = 1.0, uL = 0.06, uR = 0.14 } },
			{ at, { sx = 0, y = -0.5, lean = 0.42, tw = -0.46, bow = 0, hy = 0.3, head = 0.05, nyR = 0, nzR = 0.78, aR = 0.62, oR = 0.15, eR = 0.85, wpR = -0.3, wyR = -0.55, wrR = 0, two = 0.85, uL = 0, uR = 0 } },
			{ at + 0.09, { sx = 0.04, y = -0.86, z = 0.08, lean = 0.6, tw = -0.46, hy = 0.32, head = 0.2, aR = 0.74, oR = 0.05, wpR = -0.36, wyR = -0.3, two = 1, uL = -0.06, uR = -0.08, lL = 0.6, kL = 1.0, lR = -0.4, kR = 0.8 } },
			{ at + 0.19, { nL = 0, nR = 0, y = 0.9, z = 0, lean = -0.08, tw = -0.36, bow = 0, hy = 0.2, head = 0.3, aR = 2.0, oR = -0.05, eR = 0.6, wpR = -0.5, wyR = 0, lL = 0.45, kL = 0.7, lR = -0.45, kR = 0.5, sL = 0.18, sR = 0.2, fL = 0.5, fR = 0.6, uL = 0.12, uR = 0.12 } },
			{ w - 0.13, { y = 2.3, lean = -0.42, tw = -0.26, hy = 0.12, aR = 2.76, oR = -0.1, eR = 0.58, wpR = -0.74, wyR = 0.05, lL = 0.95, kL = 1.55, lR = -0.25, kR = 1.35, uL = 0.24, uR = 0.24 }, "out" },
			{ w - 0.07, { y = 2.24, lean = -0.4, aR = 2.84, lL = 1.1, kL = 1.6, lR = -0.32, kR = 1.5 } },
			{ w, { nL = 1, nR = 1, nxL = -0.62, nzL = -0.92, nyL = 0, nxR = 0.6, nzR = 1.05, nyR = 0.1, y = -0.66, lean = 0.36, tw = 0.12, hy = 0, head = -0.3, aR = 1.05, oR = -0.05, eR = 0.75, wpR = -1.12, wyR = 0.1, wrR = 0, lL = 1.3, kL = 1.5, lR = -0.38, kR = 1.65, sL = 0.14, sR = 0.16, fL = 0, fR = 0, uL = 0.05, uR = 0.05 }, "snap" },
			{ w + 0.1, { y = -0.94, z = -0.06, lean = 0.54, bow = 0.03, head = -0.42, uL = 0.16, uR = 0.16, aR = 1.0, eR = 0.85 }, "hold" },
			{ w + 0.24, { y = -0.98, lean = 0.5, bow = 0, head = -0.46, uL = 0.1, uR = 0.1 } },
			{ w + q * 0.52, { y = -0.9, z = -0.02, lean = 0.42, bow = -0.03, hy = 0.03, head = -0.16, uL = 0.17, uR = 0.17 } },
			{ h - 0.24, { sx = 0.04, y = -0.94, lean = 0.44, tw = 0, bow = -0.05, hy = 0.12, head = 0.02, two = 0.8, nyR = 0.06, uR = 0.12, aR = 0.98, eR = 0.7, wpR = -0.9, wyR = 0.5, wrR = -0.4 } },
			{ h - 0.1, { sx = 0.14, y = -0.8, z = 0.1, yaw = -0.56, lean = 0.5, tw = -1.04, bow = -0.14, hy = 0.66, head = 0.1, two = 0, nxR = 0.95, nzR = 0.95, nyR = 0, nyL = 0.04, aR = 0.9, oR = -0.42, eR = 0.3, wpR = -0.25, wyR = 1.45, wrR = -1.1, aL = 0.35, oL = 0.4, eL = 0.9, iL = 0, uL = 0.1, uR = -0.08, lL = 0.88, kL = 1.05, lR = -0.55, kR = 0.85, sL = 0.24, sR = 0.28 }, "slow" },
			{ h, { nL = 0, nR = 0, sx = 0, y = 0.5, z = 0, yaw = PI * 0.9, lean = -0.02, tw = 0.1, bow = 0.16, hy = -0.2, aR = 1.4, oR = 1.05, eR = 0, wpR = 0.05, wyR = -0.25, wrR = -1.35, aL = -0.45, oL = 1.4, eL = 0.1, uL = 0.05, uR = 0.1 }, "snap" },
			{ h + 0.13, { y = 1.25, yaw = PI * 2.6, lean = -0.1, tw = -0.35, bow = 0.2, hy = 0, wyR = -0.75, lL = 0.62, kL = 1.1, lR = -0.6, kR = 0.5, sL = 0.3, sR = 0.34 } },
			{ h + 0.24, { y = 0.45, yaw = PI * 3.6, lean = 0.06, tw = -0.7, bow = 0.08, wyR = -1.1, lL = 0.8, kL = 0.8, lR = -0.75 } },
			{ h + 0.36, { nL = 0.9, nR = 0.9, nxL = -1.02, nyL = 0, nzL = -0.95, nxR = 1.08, nyR = 0, nzR = 0.95, sx = 0.06, y = -0.5, yaw = TAU * 2, lean = 0.2, tw = -0.95, bow = -0.1, hy = 0.5, head = 0.14, oR = 1.1, wyR = -1.35, aL = -0.3, oL = 1.35, lL = 0.95, kL = 0.95, lR = -0.8, kR = 0.3, sL = 0.34, sR = 0.38 } },
			{ h + 0.48, { nL = 1, nR = 1, sx = 0.16, y = -0.9, lean = 0.34, tw = -1.08, bow = -0.18, hy = 0.6, aR = 1.24, oR = 1.05, wpR = -0.05, wyR = -1.5, aL = -0.5, oL = 1.2, eL = 0.25, uL = 0.08, uR = -0.08 } },
			{ h + 0.64, { sx = 0.1, y = -0.8, lean = 0.28, tw = -0.95, bow = -0.12, hy = 0.5, aR = 1.0, oR = 0.95, eR = 0.08, wpR = -0.18, wyR = -1.65, wrR = -1.1, aL = -0.3, oL = 1.0, eL = 0.45, uL = 0.12, uR = 0 } },
			{ h + 0.84, { sx = 0.16, y = -0.38, lean = 0.14, tw = -0.6, bow = -0.08, hy = 0.25, head = 0.02, nyL = 0.2, nzL = -0.6, nxL = -0.86, aR = 0.4, oR = 0.68, eR = 0.2, wpR = -0.34, wyR = -2.0, wrR = -0.8, aL = 0.1, oL = 0.55, eL = 0.85, iL = 0.35 } },
			{ h + 1.02, { sx = -0.12, y = -0.16, lean = 0.06, tw = -0.32, bow = 0.06, hy = 0.08, nyL = 0, nzL = -0.33, nxL = -0.78, nyR = 0.2, nzR = 0.55, nxR = 0.92, aR = -0.05, oR = 0.45, eR = 0.28, wpR = -0.4, wyR = -2.25, wrR = -0.6, aL = 0.3, oL = 0.22, eL = 1.1, iL = 0.5 } },
		}, { h + 1.34, { yaw = TAU * 2 } })
	end
	-- Celestial Annihilation, по сценарию владельца (2027-01-02): взял меч двумя руками, поднял, копит, развернулся на 180 градусов через стопы и таз,
	-- оттолкнулся и выбросил всю массу вперёд. Движение записано в Blender (celestial/blender/moves.py), выпуск на 1.25 с
	function DANCES.celest(w, e, self)
		local P = with(stand(self), { nL = 0, nR = 0 })
		return {
			anime = true, legs = true, tool = "blade", hit = w, free = w + 0.55, clip = { set = "Sun", pitch = math.asin(math.clamp(e or 0, -1, 1)) },
			hits = { { w, 0.06, 2.4 } }, steps = { { w * 0.36, "R", 1.6 }, { w * 0.71, "R", 2.4 }, { w * 0.95, "L", 3.4 } }, cam = { { w, 8 } },
			K(0, P), K(w, P), K(w + 0.85, P),
		}
	end

	---------------------------------------------------------------------------
	-- KORRAG (Epic, мир 2): громила с огромным мечом. Вес меча водит его, а не он меч: сначала оседает, потом таз, корпус, руки, и последним клинок. После удара его протаскивает дальше
	local AMBER1, AMBER2 = "FFF0C8", "C98A04"
	-- Wall Breaker: роет землю ногой, сжимается, меч сзади. Рванул левым плечом вперёд. Удар: распрямился через плечо и встал
	function DANCES.breaker(w, tip, self)
		local h = w + S.BreakHit
		local down = -(tip or 0) * 0.45
		return heavy(self, {
			hit = h, from = w * 0.5, tool = "head", free = h + 0.4, hits = { { h, 0.12, 2.2 } }, steps = { { w * 0.3, "R", 0.9 }, { w * 0.62, "R", 1.3 }, { w, "R", 2.2 }, { h + 0.02, "L", 2 } }, cam = { { h, 6 } },
		}, {
			{ w * 0.16, { nL = 1, nR = 1, y = -0.3, lean = 0.36, tw = -0.3, hy = 0.2, head = 0.1, nyR = 0.22, nzR = 0.3, aR = -0.2, oR = 0.6, eR = 0.3, wpR = -0.4, wyR = -2.2, aL = 0.5, oL = 0.5, eL = 1.1 } },
			{ w * 0.34, { y = -0.5, z = 0.25, sx = -0.08, lean = 0.6, tw = -0.55, nyR = 0, nzR = 1.05, head = 0.16, aR = -0.45, wpR = -0.35, wyR = -2.5, aL = 0.8, uR = 0.08 } },
			{ w * 0.52, { y = -0.46, nyR = 0.24, nzR = 0.45, lean = 0.64, head = 0.08 } },
			{ w * 0.72, { y = -0.76, z = 0.5, lean = 0.92, tw = -0.85, yaw = -0.15, bow = -0.1, hy = 0.5, head = 0.02, nyR = 0, nzR = 1.3, aR = -0.7, oR = 0.62, eR = 0.15, wpR = -0.3, wyR = -2.75, aL = 1.0, oL = 0.35, eL = 1.5, iL = 0.5 } },
			{ w - 0.04, { y = -0.92, z = 0.62, lean = 1.05, tw = -0.95, head = -0.1, nyR = 0.06, uL = 0.12 } },
			{ w + 0.05, { nL = 0, nR = 0, y = -0.6, z = -0.5, lean = 1.12, tw = -0.95, yaw = -0.05, bow = 0, hy = 0.4, head = -0.2, flip = down, lL = 1.25, kL = 0.9, lR = -0.95, kR = 0.1, aR = -0.95, wpR = -0.12, wyR = -2.95, aL = 1.05, eL = 1.6 } },
			{ w + 0.13, { y = -0.55, lL = -0.7, kL = 0.2, lR = 1.2, kR = 1.1, lean = 1.16 } },
			{ h - 0.03, { y = -0.66, lL = 1.2, kL = 0.8, lR = -0.95, kR = 0.1, lean = 1.2, head = -0.3, z = -0.6 } },
			{ h, { nL = 1, nR = 1, nxL = -0.85, nyL = 0, nzL = -1.35, nxR = 0.9, nyR = 0.05, nzR = 1.15, flip = 0, y = -0.7, z = -1.0, lean = 0.95, tw = -0.7, head = 0.1 }, "snap" },
			{ h + 0.09, { y = -0.36, z = -1.05, lean = 0.28, tw = -0.35, bow = 0.12, head = 0.62, aL = 0.6, oL = 1.1, eL = 0.8, aR = -0.7, oR = 0.95, wpR = 0, wyR = -2.4, uL = 0.16, uR = 0.16 }, "snap" },
			{ h + 0.24, { y = -0.5, z = -0.95, lean = 0.12, head = 0.5, bow = 0.14, aL = 0.35, oL = 1.2 } },
			{ h + 0.48, { y = -0.4, z = -0.6, lean = 0.2, tw = -0.25, yaw = 0, bow = 0, hy = 0.1, head = 0.05, nyL = 0.14, nzL = -0.8, nyR = 0, nzR = 0.6, aR = -0.3, oR = 0.6, eR = 0.25, wpR = -0.4, wyR = -2.1, aL = 0.3, oL = 0.7, eL = 0.8, iL = 0.35 } },
		}, { h + 0.95 })
	end
	-- Groundsplitter: меч через низ назад, круг над головой, повис на нём в прыжке и обрушился двумя руками. Долго держит, плечи ходят, вырывает меч из земли
	function DANCES.sunder(w, _, self)
		return heavy(self, {
			hit = w, free = w + 0.6, hits = { { w, 0.13, 2.4 } }, steps = { { w * 0.34, "R", 1.4 }, { w, "L", 2.6 } }, cam = { { w, 6 } }, smear = { { w - 0.08, w + 0.05, "blade", AMBER1, AMBER2 } },
		}, {
			{ w * 0.18, { nL = 1, nR = 1, y = -0.4, lean = 0.36, tw = -0.65, hy = 0.3, aR = -0.4, oR = 0.6, eR = 0.2, wpR = -0.4, wyR = -2.4, aL = 0.7, oL = 0.4, eL = 1.0, uR = -0.06 } },
			{ w * 0.36, { y = -0.55, z = 0.3, sx = 0.08, lean = 0.3, tw = -0.95, yaw = -0.2, nzR = 1.0, nxR = 0.95, aR = 0.4, oR = 1.2, eR = 0.15, wpR = 0.1, wyR = -1.9, two = 0.2, aL = 1.1, eL = 0.9 } },
			{ w * 0.56, { y = -0.1, z = 0.2, sx = 0, lean = -0.12, tw = -0.45, yaw = -0.1, bow = 0.12, head = 0.25, aR = 1.9, oR = 0.65, eR = 0.35, wpR = 1.1, wyR = -0.9, two = 0.8, uL = 0.14, uR = 0.18 } },
			{ w * 0.74, { nL = 0.2, nR = 0.2, y = 0.95, z = 0, lean = -0.4, tw = -0.15, yaw = 0, bow = 0.16, head = 0.42, aR = 2.75, oR = 0.0, eR = 0.75, wpR = 2.35, wyR = 0, two = 1, lL = 0.7, kL = 1.2, lR = -0.35, kR = 1.0, uL = 0.24, uR = 0.24 }, "out" },
			{ w * 0.88, { nL = 0, nR = 0, y = 1.5, lean = -0.5, bow = 0.2, aR = 2.9, eR = 0.85, wpR = 2.6, lL = 0.95, kL = 1.5, lR = -0.4, kR = 1.3 } },
			{ w, { nL = 1, nR = 1, nxL = -0.9, nyL = 0, nzL = -1.0, nxR = 0.92, nyR = 0.04, nzR = 0.95, y = -0.85, z = -0.2, lean = 0.82, tw = 0.05, bow = -0.14, head = -0.25, aR = 1.1, oR = -0.02, eR = 0.05, wpR = -0.62, lL = 1.0, kL = 0.9, lR = -0.7, kR = 0.4, uL = -0.1, uR = -0.1 }, "snap" },
			{ w + 0.13, { y = -0.98, lean = 0.94, head = -0.32 }, "hold" },
			{ w + 0.3, { y = -0.9, lean = 0.84, head = 0.05, uL = 0.06, uR = 0.06 } },
			{ w + 0.52, { y = -0.7, z = 0.1, lean = 0.6, tw = -0.3, head = 0.1, aR = 0.85, eR = 0.3, wpR = -0.7, two = 0.7, uL = 0.1, uR = 0.12 } },
			{ w + 0.78, { y = -0.35, z = 0, lean = 0.26, tw = -0.45, head = 0, nzL = -0.6, nzR = 0.5, nyR = 0, aR = 0.3, oR = 0.55, eR = 0.3, wpR = -0.4, wyR = -1.2, two = 0, aL = 0.4, oL = 0.5, eL = 0.9, uL = 0, uR = 0 } },
		}, { w + 1.15 })
	end
	-- Uproot: утащил меч далеко за спину, присел под него, волочёт по земле и вырывает снизу вверх. Меч тяжелее его: проворачивает целый оборот и падает на землю
	function DANCES.uproot(w, _, self)
		return heavy(self, {
			hit = w, free = w + 0.72, hits = { { w, 0.12, 2.3 }, { w + 0.52, 0.06, 1.2 } }, steps = { { w * 0.4, "R", 1.6 }, { w - 0.06, "L", 2.2 }, { w + 0.42, "R", 1.8 } }, cam = { { w, 7 } }, smear = { { w - 0.08, w + 0.18, "blade", AMBER1, AMBER2 } },
		}, {
			{ w * 0.2, { nL = 1, nR = 1, y = -0.3, sx = 0.12, lean = 0.22, tw = -0.55, hy = 0.3, aR = -0.3, oR = 0.75, eR = 0.15, wpR = -0.4, wyR = -2.2, aL = 0.8, oL = 0.3, eL = 0.9 } },
			{ w * 0.42, { y = -0.72, z = 0.6, sx = 0.2, lean = 0.42, tw = -1.2, yaw = -0.35, bow = -0.12, hy = 0.75, head = 0.15, nzR = 1.35, nxR = 1.0, aR = -0.6, oR = 0.95, eR = 0.05, wpR = -0.42, wyR = -2.7, aL = 1.3, oL = 0.15, eL = 0.4, uR = -0.08 } },
			{ w * 0.64, { y = -0.98, z = 0.78, lean = 0.62, tw = -1.45, yaw = -0.5, bow = -0.2, hy = 0.92, aR = -0.72, wpR = -0.46, wyR = -2.85, uL = 0.16, uR = -0.12 } },
			{ w * 0.82, { y = -0.95, z = 0.35, sx = 0.05, lean = 0.7, tw = -1.3, yaw = -0.35, hy = 0.8, nyL = 0.16, nzL = -1.0, aR = -0.4, oR = 0.8, wpR = -0.55, wyR = -2.2, aL = 0.9, uR = -0.1 } },
			{ w - 0.05, { y = -0.72, z = -0.2, sx = -0.08, lean = 0.46, tw = -0.5, yaw = 0, hy = 0.4, nyL = 0, nzL = -1.4, aR = 0.5, oR = 0.4, wpR = -0.6, wyR = -0.8, two = 0.3, aL = 0.6, oL = 0.4 } },
			{ w, { y = -0.3, z = -0.55, sx = -0.12, lean = 0.02, tw = 0.6, yaw = 0.2, bow = 0.18, hy = -0.1, head = 0.1, nyR = 0.18, nzR = 0.9, aR = 1.5, oR = 0, eR = 0, wpR = 0.35, wyR = 0.15, two = 0.8, uL = 0.05, uR = 0.18 }, "snap" },
			{ w + 0.09, { nL = 0.5, nR = 0.3, y = 0.35, z = -0.7, lean = -0.34, tw = 0.95, yaw = 0.5, bow = 0.22, head = 0.35, aR = 2.6, oR = -0.05, eR = 0.05, wpR = 1.5, wyR = 0.3, two = 0.4, lL = 0.8, kL = 0.6, lR = -0.7, kR = 0.4, uR = 0.26 }, "hold" },
			{ w + 0.22, { nL = 0, nR = 0, y = 0.8, z = -0.6, yaw = PI * 0.8, lean = -0.2, tw = 0.7, aR = 2.4, oR = 0.5, wpR = 1.2, wyR = 0.6, two = 0, aL = -0.4, oL = 1.3, eL = 0.3, lL = 0.7, kL = 1.1, lR = -0.6, kR = 0.7, sL = 0.25, sR = 0.3 } },
			{ w + 0.36, { y = 0.4, z = -0.4, yaw = PI * 1.55, lean = 0.1, tw = 0.1, aR = 1.6, oR = 1.1, wpR = 0.3, wyR = -0.4, aL = 0, oL = 1.35 } },
			{ w + 0.5, { nL = 0.9, nR = 0.9, nxL = -0.95, nyL = 0, nzL = -0.7, nxR = 1.0, nyR = 0, nzR = 0.95, y = -0.7, z = -0.2, yaw = TAU, lean = 0.6, tw = -0.55, bow = -0.1, hy = 0.3, head = 0, aR = 0.75, oR = 0.75, eR = 0.05, wpR = -0.7, wyR = -0.9, aL = 0.3, oL = 1.1, eL = 0.5, uR = -0.08 }, "snap" },
			{ w + 0.66, { nL = 1, nR = 1, y = -0.82, lean = 0.66, tw = -0.6 } },
			{ w + 0.92, { y = -0.38, z = 0, lean = 0.26, tw = -0.4, bow = 0, hy = 0.1, nzL = -0.5, nzR = 0.5, aR = 0.2, oR = 0.6, eR = 0.25, wpR = -0.45, wyR = -1.6, aL = 0.3, oL = 0.6, eL = 0.8, iL = 0.35, uR = 0 } },
		}, { w + 1.3, { yaw = TAU } })
	end
	-- Warpath: меч перед собой в двух руках, копит силу. Справа налево, слева направо, снизу вверх: каждый раз шагает вперёд за мечом. Последний замах уносит его в прыжок, и он обрушивается
	function DANCES.warpath(w, _, self)
		local a, b, c, e = w + S.PathRow[1], w + S.PathRow[2], w + S.PathRow[3], w + S.PathEnd
		return heavy(self, {
			hit = e, from = c + 0.16, free = e + 0.45, hits = { { a, 0.06, 1.6 }, { b, 0.06, 1.8 }, { c, 0.06, 2 }, { e, 0.14, 2.8 } }, steps = { { w * 0.4, "R", 1.6 }, { a, "L", 1.8 }, { b, "R", 1.8 }, { c, "L", 2 }, { e, "L", 2.8 } }, cam = { { a, 4 }, { b, 4 }, { c, 5 }, { e, 8 } },
			smear = { { a - 0.07, a + 0.1, "blade", AMBER1, AMBER2 }, { b - 0.07, b + 0.1, "blade", AMBER1, AMBER2 }, { c - 0.07, c + 0.1, "blade", AMBER1, AMBER2 }, { e - 0.09, e + 0.04, "blade", AMBER1, AMBER2 } },
		}, {
			{ w * 0.22, { nL = 1, nR = 1, y = -0.2, lean = 0.1, tw = -0.15, aR = 0.8, oR = 0.2, eR = 0.9, wpR = 0.6, wyR = 0, two = 0.8, uL = 0.1, uR = 0.1 } },
			{ w * 0.48, { y = -0.45, z = 0.1, lean = 0.22, head = -0.1, nxL = -0.95, nxR = 0.98, aR = 1.15, oR = 0, eR = 0.95, wpR = 1.35, two = 1, uL = 0.02, uR = 0.02 } },
			{ w * 0.8, { y = -0.7, lean = 0.3, bow = -0.08, head = 0.1, wpR = 1.5, uL = 0.16, uR = 0.16 } },
			{ w, { y = -0.8, z = 0.35, sx = 0.14, lean = 0.36, tw = -0.95, yaw = -0.2, bow = -0.1, hy = 0.5, nzR = 1.05, aR = 0.95, oR = 1.05, eR = 0.35, wpR = 0.25, wyR = -1.6, wrR = -1.3, two = 0.2, aL = 0.9, oL = 0.3, eL = 0.9 } },
			{ a - 0.12, { z = 0.45, lean = 0.42, tw = -1.35, yaw = -0.4, hy = 0.8, aR = 0.85, oR = 1.25, wpR = 0.1, wyR = -2.3 } },
			{ a, { y = -0.62, z = -0.3, sx = -0.05, lean = 0.34, tw = 0.4, yaw = 0.1, bow = 0.1, hy = -0.1, nzL = -1.3, nyR = 0.06, aR = 1.4, oR = 0.05, eR = 0, wpR = 0, wyR = 0.2, wrR = -1.4, two = 0, aL = -0.3, oL = 1.0, eL = 0.4 }, "snap" },
			{ a + 0.12, { y = -0.7, z = -0.4, tw = 1.15, yaw = 0.4, hy = -0.5, nyR = 0.14, nzR = 0.2, aR = 1.05, oR = -0.55, eR = 0.25, wyR = 1.7, wrR = -1.1 } },
			{ b - 0.08, { y = -0.72, z = -0.45, tw = 1.35, yaw = 0.5, nyR = 0.05, nzR = -0.7, aR = 1.0, oR = -0.6, eR = 0.4, wyR = 2.1, wrR = 1.0 } },
			{ b, { y = -0.58, z = -0.8, sx = 0.08, lean = 0.3, tw = -0.3, yaw = -0.1, bow = -0.1, hy = 0.1, nyR = 0, nzR = -1.3, nzL = 0.4, aR = 1.4, oR = 0.3, eR = 0, wyR = -0.2, wrR = 1.4, aL = -0.2 }, "snap" },
			{ b + 0.12, { y = -0.74, z = -0.85, tw = -1.2, yaw = -0.45, hy = 0.6, nyL = 0.12, nzL = -0.4, aR = 1.0, oR = 1.2, eR = 0.1, wpR = -0.2, wyR = -1.8, wrR = 0.6, aL = 0.4 } },
			{ c - 0.08, { y = -0.95, z = -0.8, lean = 0.6, tw = -1.35, yaw = -0.45, nyL = 0.04, nzL = -1.4, aR = 0.1, oR = 0.85, wpR = -0.55, wyR = -2.3, wrR = 0 } },
			{ c, { y = -0.3, z = -1.2, lean = 0, tw = 0.55, yaw = 0.15, bow = 0.18, hy = -0.1, head = 0.15, nyL = 0, nzL = -1.9, nyR = 0.12, nzR = -0.2, aR = 1.6, oR = 0, eR = 0, wpR = 0.5, wyR = 0.1, aL = -0.7, oL = 0.9, uR = 0.18 }, "snap" },
			{ c + 0.12, { y = -0.1, z = -1.25, lean = -0.3, tw = 0.8, head = 0.35, nyR = 0.2, aR = 2.6, oR = 0, eR = 0.3, wpR = 1.7, wyR = 0.2, two = 0, aL = 0.1, oL = 0.7 } },
			{ e - 0.3, { nL = 0.3, nR = 0.3, y = -0.4, z = -1.0, lean = 0.1, tw = 0, yaw = 0, bow = 0, aR = 2.3, eR = 0.7, wpR = 1.9, wyR = 0, two = 0.6, aL = 1.2, oL = 0.3, eL = 0.8, lL = 0.7, kL = 1.0, lR = -0.4, kR = 0.8 } },
			{ e - 0.15, { nL = 0, nR = 0, y = 2.1, z = -0.9, lean = -0.5, bow = 0.2, head = 0.45, aR = 2.9, eR = 0.8, wpR = 2.5, lL = 0.95, kL = 1.5, lR = -0.4, kR = 1.3, uL = 0.24, uR = 0.24 }, "out" },
			{ e, { nL = 1, nR = 1, nxL = -0.95, nyL = 0, nzL = -1.3, nxR = 0.98, nyR = 0.03, nzR = 0.6, y = -1.05, z = -0.5, lean = 0.62, tw = 0.75, yaw = 0.1, bow = -0.15, hy = -0.4, head = -0.1, aR = 1.15, oR = -0.2, eR = 0, wpR = -0.7, wyR = 0.15, two = 0, aL = -0.9, oL = 1.25, eL = 0.15, lL = 1.25, kL = 1.4, lR = -0.4, kR = 1.5, uL = 0.1, uR = -0.12 }, "snap" },
			{ e + 0.16, { y = -1.12, lean = 0.7, head = -0.15 }, "hold" },
			{ e + 0.45, { y = -1.0, lean = 0.55, head = 0.2, uL = 0.1, uR = 0.04 } },
			{ e + 0.85, { y = -0.36, z = 0, lean = 0.24, tw = -0.35, bow = 0, head = 0, nzL = -0.55, nzR = 0.5, nyR = 0, aR = 0.3, oR = 0.55, eR = 0.3, wpR = -0.42, wyR = -1.4, two = 0, aL = 0.35, oL = 0.5, eL = 0.85, uL = 0, uR = 0 } },
		}, { e + 1.25 })
	end
	-- ПРОБУЖДЕНИЕ (G), 10 секунд по ролику владельца. Дышит с опущенной головой, поднимает взгляд, вбирает воздух и кричит всем телом, силу вырывает наружу: он оседает и раскрывает руки.
	-- Встаёт уже другим, меч в стороне. Тяжело дышит. Меч идёт вверх от ног: таз, спина, плечо, локоть, кисть. Держит его над головой, скалится. Скрутился, шагнул и обрушил
	function DANCES.reckon(w, _, self)
		local o = w - S.RuinWind.reckon -- сдвиг, если замах другой
		local T = S.Rage
		local hit = T.hit + o
		local keys = {
			hit = hit, from = T.coil + o, tool = "blade", free = T.all + o - 0.1, quiet = true, alive = 0.6, steady = true,
			hits = { { T.burst + o, 0.16, 1.6 }, { hit, 0.16, 3 } }, steps = { { T.burst + o, "R", 2.2 }, { T.burst + 0.02 + o, "L", 2.2 }, { hit - 0.06, "L", 3 } }, cam = { { T.burst + o, 6 }, { hit, 9 } },
			smear = { { hit - 0.14, hit + 0.03, "blade", "FFE6E0", "FF2436" } },
		}
		local list = {
			-- стойка: голова опущена, грудь поднимается
			{ 0.35, { nL = 1, nR = 1, y = -0.1, lean = 0.14, tw = -0.04, head = -0.36, bow = 0.02, uL = 0.02, uR = 0.02, aL = 0.05, oL = 0.3, eL = 0.35, iL = 0.2, aR = 0.02, oR = 0.34, eR = 0.2, wpR = -0.6, wyR = -0.7 } },
			{ 0.8, { y = -0.05, lean = 0.08, head = -0.34, bow = 0.08, uL = 0.1, uR = 0.1, oL = 0.36, oR = 0.4 } },
			-- взгляд: глаза зажглись, подбородок пошёл вперёд
			{ 1.12, { y = -0.13, lean = 0.2, head = -0.06, bow = 0.0, uL = 0.06, uR = 0.06, aL = 0.15, eL = 0.6 } },
			{ 1.36, { y = -0.22, z = -0.05, lean = 0.3, head = 0.02, uL = 0.16, uR = 0.16, aL = 0.3, oL = 0.42, eL = 0.95, iL = 0.3, aR = 0.15, eR = 0.5 } },
			-- крик: грудь раскрылась, голову отбросило, плечи вверх
			{ 1.56, { y = -0.12, z = 0.06, lean = -0.02, head = 0.12, bow = 0.2, uL = 0.26, uR = 0.26, aL = -0.12, oL = 0.72, eL = 0.7, aR = -0.14, oR = 0.74, eR = 0.4, wyR = -0.55 }, "out" },
			{ 1.78, { y = -0.16, lean = 0.06, head = 0.08, bow = 0.17 } },
			-- сжался перед самым взрывом
			{ 1.95, { y = -0.55, z = 0.05, lean = 0.42, head = -0.04, bow = -0.12, uL = 0.05, uR = 0.05, aL = 0.5, oL = 0.25, eL = 1.2, iL = 0.6, aR = 0.45, oR = 0.3, eR = 0.8, wpR = -0.5, wyR = -0.6 } },
			-- ВЗРЫВ: ноги в стороны, руки наружу
			{ T.burst + 0.05, { nxL = -1.12, nzL = -0.1, nxR = 1.14, nzR = 0.12, y = -0.78, z = 0, lean = 0.12, head = 0.12, bow = 0.2, uL = 0.14, uR = 0.14, aL = -0.15, oL = 1.05, eL = 0.2, iL = 0, aR = -0.1, oR = 1.0, eR = 0.15, wpR = -0.3, wyR = -0.5 }, "snap" },
			{ 2.3, { y = -0.86, lean = 0.2, head = 0.06, bow = 0.12, oL = 0.96, oR = 0.92, wyR = -0.55 } },
			-- сила ломает его изнутри: плечо, другое, спина
			{ 2.52, { y = -0.74, lean = 0.34, tw = 0.16, roll = 0.05, head = -0.12, bow = -0.1, uL = 0.24, uR = 0.02, aL = 0.35, oL = 0.7, eL = 1.0, aR = 0.05, oR = 0.8, eR = 0.35 } },
			{ 2.76, { y = -0.66, lean = 0.26, tw = -0.18, roll = -0.05, head = -0.05, bow = -0.02, uL = 0.05, uR = 0.24, aL = 0.15, eL = 0.8, aR = 0.3, oR = 0.75, eR = 0.6 } },
			-- встаёт во весь рост, меч взлетает сбоку
			{ 3.0, { nxL = -0.92, nxR = 0.95, y = -0.3, lean = -0.02, tw = -0.12, roll = 0, head = 0.05, bow = 0.12, uL = 0.12, uR = 0.12, aL = -0.05, oL = 0.62, eL = 0.55, aR = 0.95, oR = 0.95, eR = 0.7, wpR = 0.9, wyR = -0.5 } },
			{ T.proud - 0.08, { y = 0.0, lean = -0.08, head = 0.02, bow = 0.16, aL = 0, oL = 0.55, eL = 0.5, iL = 0.25, aR = 1.2, oR = 1.05, eR = 0.65, wpR = 1.35, wyR = -0.35 } },
			-- меч падает в сторону и вниз, его ведёт собственный вес
			{ 3.72, { y = -0.14, sx = 0.06, lean = 0.02, tw = -0.16, bow = 0.06, hy = 0.06, head = -0.02, uR = 0, aR = 0.62, oR = 0.92, eR = 0.3, wpR = 0.1, wyR = -0.95 } },
			{ 4.0, { y = -0.22, sx = 0.08, lean = 0.08, tw = -0.2, bow = 0, uL = 0.02, aR = 0.42, oR = 0.8, eR = 0.25, wpR = -0.12, wyR = -1.2 } },
			-- тяжёлое дыхание: два вдоха
			{ 4.32, { y = -0.13, lean = 0.02, head = 0.03, bow = 0.1, uL = 0.12, uR = 0.1, oL = 0.6 } },
			{ 4.62, { y = -0.22, lean = 0.1, head = -0.04, bow = 0.0, uL = 0.02, uR = 0.0, oL = 0.52 } },
			{ T.lift - 0.05, { y = -0.2, sx = -0.02, lean = 0.06, tw = -0.26, head = 0, bow = 0.06, uL = 0.1, uR = 0.04, aR = 0.4, wyR = -1.1 } },
			-- ПОДЪЁМ: таз повёл, за ним спина, плечо, локоть, кисть
			{ 5.32, { y = -0.28, sx = 0.1, lean = 0.12, tw = -0.34, bow = 0.02, aR = 0.75, oR = 0.95, eR = 0.5, wpR = 0.45, wyR = -0.75, aL = 0.15, eL = 0.75 } },
			{ 5.72, { y = -0.1, sx = 0.04, lean = 0, tw = -0.22, bow = 0.1, uR = 0.14, aR = 1.75, oR = 0.95, eR = 1.0, wpR = 1.25, wyR = -0.1 } },
			{ 6.15, { y = -0.02, lean = -0.05, tw = -0.1, bow = 0.13, head = 0.02, uR = 0.2, uL = 0.05, aR = 2.35, oR = 0.72, eR = 1.05, wpR = 0.8, wyR = 0.95, aL = 0.05, oL = 0.5, eL = 0.65 } },
			{ T.held, { y = -0.05, lean = 0, tw = -0.04, bow = 0.1, aR = 2.5, oR = 0.62, eR = 1.08, wpR = 0.12, wyR = 1.5 } },
			-- держит: ярость растёт, плечи вздрагивают, голова идёт вперёд
			{ 7.05, { y = -0.1, lean = 0.07, head = -0.04, bow = 0.04, uL = 0.12, uR = 0.24, aL = 0.2, eL = 0.95, iL = 0.35 } },
			{ 7.45, { y = -0.07, lean = 0.05, tw = 0.03, head = 0, bow = 0.09, uL = 0.05, uR = 0.18, wpR = 0.06, wyR = 1.55 } },
			{ 7.85, { y = -0.14, lean = 0.12, tw = 0.06, head = -0.02, uL = 0.18, uR = 0.26, aL = 0.35, eL = 1.15 } },
			-- ЗАМАХ: отшагнул, скрутился, вторая рука легла на рукоять
			{ T.coil - 0.1, { y = -0.18, z = 0.12, sx = 0.12, lean = 0.05, tw = -0.3, bow = 0.08, head = 0.02, nzR = 0.5, aR = 2.55, oR = 0.45, eR = 1.15, wpR = 1.3, wyR = 0.9, two = 0.1, aL = 0.9, oL = 0.35, eL = 1.2 } },
			{ T.coil + 0.18, { y = -0.3, z = 0.34, sx = 0.14, lean = -0.14, tw = -0.55, yaw = -0.12, bow = 0.16, hy = 0.3, head = 0.12, nzR = 0.95, nxR = 1.0, aR = 2.75, oR = 0.2, eR = 1.1, wpR = 2.1, wyR = 0.2, two = 0.8, uL = 0.2, uR = 0.24 } },
			{ T.coil + 0.4, { nL = 0.35, y = 0.12, z = 0.1, sx = 0.02, lean = -0.32, tw = -0.3, yaw = -0.05, bow = 0.22, hy = 0.1, head = 0.3, nyL = 0.3, nzL = -0.7, lL = 0.9, kL = 1.0, aR = 2.95, oR = 0, eR = 0.95, wpR = 2.55, wyR = 0, two = 1, uL = 0.26, uR = 0.28 } },
			{ hit - 0.1, { nL = 0.5, y = 0.18, z = -0.12, lean = -0.3, tw = -0.1, bow = 0.2, nzL = -1.1, aR = 2.95, eR = 0.8, wpR = 2.4 } },
			{ hit, { nL = 1, nR = 1, nxL = -0.95, nyL = 0, nzL = -1.35, nxR = 0.95, nyR = 0.04, nzR = 0.98, y = -1.0, z = -0.35, lean = 0.95, tw = 0.06, yaw = 0, bow = -0.16, hy = 0, head = -0.3, aR = 1.05, oR = -0.02, eR = 0.05, wpR = -0.7, wyR = 0, uL = -0.1, uR = -0.1 }, "snap" },
			{ hit + 0.16, { y = -1.12, lean = 1.05, head = -0.36 }, "hold" },
			{ hit + 0.55, { y = -1.05, lean = 0.96, head = -0.15, uL = 0.06, uR = 0.06 } },
			{ T.all, { y = -0.98, lean = 0.88, head = 0, uL = 0.12, uR = 0.12 } },
		}
		for _, e in list do
			e[1] += o
		end
		return heavy(self, keys, list, { T.all + o + 0.6 })
	end

	---------------------------------------------------------------------------
	-- NEVA (Common, мир 2): танцовщица. Спина прямая, движения длинные и круглые, шаги лёгкие, в конце каждого удара она замирает
	local STEP = { nxL = -0.58, nyL = 0, nzL = -0.18, nxR = 0.62, nyR = 0, nzR = 0.16 }
	local function grace(self, o, list, back)
		local P = with(stand(self), STEP)
		P.nL, P.nR = 0, 0
		o.silk, o.anime, o.chain, o.tool, o.alive = true, true, "arm", "blade", 0.7
		o.smear = o.smear or {}
		o[1] = K(0, P)
		for i, e in ipairs(list) do
			P = with(P, e[2])
			o[i + 1] = K(e[1], P, e[3])
		end
		table.insert(o, K(back[1], with(stand(self, back[2]), STEP), "slow"))
		return o
	end
	local ICE1, ICE2 = "FFFFFF", "5CC8FF"
	-- Winter Breath: собрала холод у бедра, левая рука целится. Длинный выпад, укол, левая ладонь раскрыта над клинком: толкает холод вслед
	function DANCES.rime(w, _, self)
		return grace(self, {
			hit = w, free = w + 0.42, hits = { { w, 0.12, 1.2 } }, steps = { { w - 0.02, "L", 1.3 } }, cam = { { w, 3 } }, smear = { { w - 0.05, w + 0.1, "blade", ICE1, ICE2 } },
		}, {
			{ w * 0.25, { nL = 1, nR = 1, y = 0.02, lean = -0.06, tw = -0.35, hy = 0.2, aR = 0.5, oR = 0.75, eR = 0.8, wpR = 0.5, wyR = -0.9, wrR = 0, aL = 1.1, oL = 0.35, eL = 0.5, iL = 0 } },
			{ w * 0.55, { y = -0.28, z = 0.25, lean = 0.04, tw = -0.95, yaw = -0.2, bow = 0.08, hy = 0.7, nyR = 0.12, nzR = 0.7, aR = -0.45, oR = 0.6, eR = 1.25, wpR = 0.12, wyR = -0.1, aL = 1.5, oL = 0.05, eL = 0.12 } },
			{ w * 0.86, { y = -0.52, z = 0.42, lean = 0.12, tw = -1.2, yaw = -0.3, bow = 0.12, hy = 0.9, nyR = 0, nzR = 0.95, aR = -0.62, eR = 1.45, wpR = 0.04, wyR = 0.02, aL = 1.55 } },
			{ w, { y = -0.62, z = -0.6, lean = 0.36, tw = 0.85, yaw = 0.15, bow = -0.05, hy = -0.4, head = 0.12, nzL = -1.45, nyR = 0.12, nzR = 0.85, aR = 1.5, oR = -0.2, eR = 0, wpR = 0.02, wyR = 0.05, aL = 1.75, oL = 0.75, eL = 0.15 }, "snap" },
			{ w + 0.12, { y = -0.66, z = -0.66, lean = 0.4, tw = 0.95 }, "hold" },
			{ w + 0.36, { y = -0.58, z = -0.58, lean = 0.34, tw = 0.85, aR = 1.46, aL = 1.2, oL = 1.05 } },
			{ w + 0.6, { y = -0.22, z = -0.25, lean = 0.1, tw = 0.2, yaw = 0, hy = -0.1, nzL = -0.7, nyL = 0.12, nyR = 0, nzR = 0.3, aR = 0.9, oR = 0.35, eR = 0.2, wpR = -0.4, wyR = -0.6, aL = -0.2, oL = 0.5, eL = 0.4 } },
		}, { w + 0.92 })
	end
	-- Glass Pillar: присела и очертила мечом круг по земле, плавно выпрямилась, меч ушёл в небо, и столб встал за ним. Потом резко опустила руку: столб лопнул
	function DANCES.pillar(w, _, self)
		local u, b = w + S.PillarUp, w + S.PillarBreak
		return grace(self, {
			hit = u, free = b + 0.3, hits = { { u, 0.1, 1 }, { b, 0.08, 1 } }, steps = { { w * 0.3, "R", 0.8 } }, cam = { { u, 3 }, { b, 3 } }, smear = { { w * 0.4, w, "blade", ICE1, ICE2 }, { u - 0.06, u + 0.08, "blade", ICE1, ICE2 } },
		}, {
			{ w * 0.3, { nL = 1, nR = 1, y = -0.6, lean = 0.42, tw = -0.85, hy = 0.5, head = -0.1, nzR = 0.7, nzL = -0.4, aR = 0.45, oR = 1.05, eR = 0.05, wpR = -0.5, wyR = -1.7, wrR = -0.5, aL = 0.4, oL = 0.9, eL = 0.3 } },
			{ w * 0.62, { y = -0.76, lean = 0.55, tw = 0.0, hy = 0, aR = 0.95, oR = 0.2, wpR = -0.42, wyR = -0.1, aL = -0.2, oL = 1.0 } },
			{ w * 0.92, { y = -0.7, lean = 0.45, tw = 0.95, hy = -0.5, aR = 0.8, oR = -0.5, eR = 0.15, wpR = -0.4, wyR = 1.4, aL = -0.6, oL = 0.9 } },
			{ w + 0.12, { y = -0.56, lean = 0.26, tw = 1.0, head = 0.05, aR = 0.7, eR = 0.4, wpR = -0.35, wyR = 1.5 } },
			{ u, { y = 0.12, lean = -0.2, tw = -0.3, bow = 0.08, hy = 0.1, head = 0.35, nzL = -0.5, nzR = 0.4, nyR = 0.1, aR = 2.95, oR = 0.05, eR = 0.05, wpR = 1.5, wyR = 0, wrR = 0, aL = -0.4, oL = 1.15, eL = 0.15, uR = 0.2 }, "snap" },
			{ u + 0.12, { y = 0.16, lean = -0.26, head = 0.42 }, "hold" },
			{ b - 0.2, { y = 0.1, lean = -0.22, tw = -0.45, aR = 2.85, aL = -0.3 } },
			{ b, { y = -0.36, lean = 0.2, tw = 0.55, bow = -0.06, hy = -0.2, head = 0.1, nyR = 0, aR = 0.75, oR = 0.75, eR = 0, wpR = -0.5, wyR = -0.9, wrR = 0.3, aL = 0.3, oL = 1.1, eL = 0.2, uR = 0 }, "snap" },
			{ b + 0.14, { y = -0.4, lean = 0.22, tw = 0.62 }, "hold" },
			{ b + 0.4, { y = -0.12, lean = 0.05, tw = 0.1, hy = 0, head = 0.02, nzL = -0.18, nzR = 0.16, aR = 0.3, oR = 0.45, eR = 0.2, wpR = -0.8, wyR = -0.6, aL = 0.15, oL = 0.4, eL = 0.5 } },
		}, { b + 0.7 })
	end
	-- Crystal Waltz: два лёгких оборота на носках с вытянутым мечом, прыжок, и меч вонзился в землю: вокруг раскрылся ледяной цветок. Встала, раскинула руки: цветок лопнул
	function DANCES.waltz(w, _, self)
		local b, full = w + S.WaltzBreak, { yaw = TAU * 2 }
		return grace(self, {
			hit = w, from = w * 0.78, -- до него кружилась: это отдельное действие
			free = b + 0.35, hits = { { w, 0.12, 1.5 }, { b, 0.1, 1.2 } }, steps = { { w, "L", 1.6 } }, cam = { { w, 4 }, { b, 4 } }, smear = { { w * 0.2, w * 0.75, "blade", ICE1, ICE2 }, { w - 0.06, w + 0.03, "blade", ICE1, ICE2 } },
		}, {
			{ w * 0.16, { y = -0.25, lean = 0.08, tw = -0.7, yaw = -0.35, hy = 0.4, aR = 1.0, oR = 0.9, eR = 0.3, wpR = 0, wyR = -1.2, wrR = 0, aL = 1.1, oL = 0.2, eL = 0.7, lL = 0.3, lR = -0.25, kL = 0.4, kR = 0.4 } },
			{ w * 0.34, { y = 0.25, lean = -0.05, tw = -0.3, yaw = PI * 1.3, hy = 0, aR = 1.45, oR = 1.2, eR = 0, wpR = 0.05, wyR = -1.35, aL = 1.4, oL = 1.2, eL = 0.1, lL = 0.1, kL = 0.05, lR = 0.55, kR = 1.5, fL = 0.6, sR = 0.25 } },
			{ w * 0.56, { y = 0.75, yaw = PI * 2.9, aR = 1.9, oR = 0.8, wpR = 0.6, wyR = -0.8, aL = 1.9, oL = 0.9, lL = 0.2, kL = 0.5, lR = -0.3, kR = 1.1 } },
			{ w * 0.7, { y = 1.45, lean = -0.2, tw = 0, yaw = TAU * 2, head = 0.1, aR = 2.8, oR = -0.05, eR = 0.5, wpR = -0.9, wyR = 0, aL = 2.6, oL = 0.05, eL = 0.6, two = 0.8, lL = 0.7, kL = 1.4, lR = -0.4, kR = 1.3, fL = 0.3 } },
			{ w * 0.88, { y = 1.5, lean = -0.26 } }, -- зависла в верхней точке
			{ w, { nL = 1, nR = 1, nxL = -0.55, nzL = -0.75, nxR = 0.55, nzR = 0.85, nyR = 0.08, y = -0.72, lean = 0.42, head = -0.25, aR = 1.02, oR = -0.05, eR = 0.75, wpR = -1.2, wyR = 0.05, aL = 1.0, oL = 0, eL = 0.8, lL = 1.25, kL = 1.5, lR = -0.4, kR = 1.6 }, "snap" },
			{ w + 0.12, { y = -0.82, lean = 0.5, head = -0.35 }, "hold" },
			{ b - 0.28, { y = -0.76, lean = 0.42, head = -0.2 } },
			{ b - 0.1, { y = -0.5, lean = 0.25, tw = -0.3, two = 0.1, aR = 0.8, eR = 0.8, wpR = -0.9, wyR = -0.2, aL = 0.9, oL = 0.1, eL = 1.2 } },
			{ b, { y = 0.1, lean = -0.2, tw = -0.55, bow = 0.06, head = 0.28, two = 0, nyR = 0.1, nzL = -0.3, nzR = 0.4, aR = 1.3, oR = 1.35, eR = 0, wpR = 0.35, wyR = -1.4, aL = 1.3, oL = 1.35, eL = 0.05 }, "snap" },
			{ b + 0.14, { y = 0.14, lean = -0.25, head = 0.34 }, "hold" },
			{ b + 0.42, { y = -0.04, lean = -0.05, tw = -0.25, head = 0.05, nyR = 0, nzL = -0.18, nzR = 0.16, aR = 0.5, oR = 0.7, eR = 0.15, wpR = -0.4, wyR = -0.9, aL = 0.5, oL = 0.7, eL = 0.3 } },
		}, { b + 0.75, full })
	end
	-- Silent Snowfall: медленно подняла меч перед лицом, обвела им вокруг себя и коснулась остриём земли. Иней расходится, она не шевелится.
	-- Поднялась, отвернулась, плавно ведёт меч к бедру. Щелчок: всё замёрзшее взорвалось у неё за спиной
	function DANCES.whiteout(w, _, self)
		local b = w + S.SnowBreak
		return grace(self, {
			hit = w, free = b + 0.5, hits = { { w, 0.1, 0.8 }, { b, 0.14, 2 } }, steps = { { w, "L", 1 }, { b, "R", 1.4 } }, cam = { { w, 2 }, { b, 6 } }, smear = { { w * 0.62, w + 0.03, "blade", ICE1, ICE2 }, { b - 0.06, b + 0.05, "blade", ICE1, ICE2 } },
		}, {
			{ w * 0.2, { nL = 1, nR = 1, y = 0.02, lean = -0.05, tw = -0.1, aR = 0.9, oR = 0.15, eR = 1.2, iR = 0.2, wpR = 1.0, wyR = 0, wrR = 0, aL = 0.9, oL = 0.1, eL = 1.2, iL = 0.4, head = 0.05 } },
			{ w * 0.45, { y = 0.06, lean = -0.1, tw = 0.05, head = 0.14, aR = 1.35, oR = -0.05, eR = 1.25, wpR = 1.55, two = 0.5, uL = 0.08, uR = 0.08 } },
			{ w * 0.66, { y = 0.1, lean = -0.18, tw = -0.6, yaw = -0.3, bow = 0.1, head = 0.25, aR = 2.3, oR = 0.8, eR = 0.3, wpR = 1.1, wyR = -1.0, two = 0, aL = 0.6, oL = 1.1, eL = 0.3, nyR = 0.1, nzR = 0.5 } },
			{ w * 0.86, { y = -0.2, lean = 0.12, tw = -0.95, yaw = -0.2, hy = 0.4, aR = 1.3, oR = 1.25, eR = 0.05, wpR = -0.1, wyR = -1.6, aL = 0.3, oL = 1.2 } },
			{ w, { y = -0.74, z = -0.2, lean = 0.5, tw = 0.5, yaw = 0, bow = -0.05, hy = -0.2, head = -0.05, nzL = -1.0, nyR = 0.06, nzR = 0.8, aR = 1.15, oR = 0, eR = 0.05, wpR = -0.62, wyR = 0.1, aL = -0.7, oL = 1.0, eL = 0.2 }, "snap" },
			{ w + 0.14, { y = -0.78, lean = 0.52 }, "hold" },
			{ w + 0.5, { y = -0.72, lean = 0.46, tw = 0.42 } },
			{ w + 0.85, { y = -0.25, z = -0.1, lean = 0.1, tw = 0.1, yaw = 0.8, head = 0.02, nyR = 0.15, nzR = 0.4, nzL = -0.6, aR = 1.2, oR = 0.7, eR = 0.1, wpR = 0, wyR = -0.9, aL = 0.2, oL = 0.6, eL = 0.5 } },
			{ w + 1.2, { y = 0.02, z = 0, lean = -0.06, tw = -0.25, yaw = 2.2, nyR = 0, nxR = 0.35, nzR = 0.35, nxL = -0.4, nzL = -0.3, aR = 1.25, oR = 0.5, eR = 0.5, wpR = 0.1, wyR = -0.2, aL = 0.7, oL = 0.2, eL = 1.0 } },
			{ b - 0.12, { y = 0, lean = -0.04, tw = -0.55, yaw = 2.7, hy = 0.3, aR = 1.35, oR = 0.2, eR = 0.9, wpR = 0.25, wyR = 0.6, aL = 0.35, oL = 0.15, eL = 1.1, iL = 0.4 } },
			{ b, { y = -0.3, lean = 0.12, tw = 0.35, yaw = 2.9, hy = -0.3, head = -0.12, aR = 0.35, oR = 0.75, eR = 0.05, wpR = -0.75, wyR = -1.2, wrR = 0.4, aL = 0.2, oL = 0.3, eL = 0.6 }, "snap" },
			{ b + 0.2, { y = -0.34, lean = 0.14, tw = 0.4 }, "hold" },
			{ b + 0.6, { y = -0.2, lean = 0.05, tw = 0.2, yaw = 2.6, head = 0.02 } },
			{ b + 0.95, { nL = 0, nR = 0, y = -0.04, lean = 0, tw = 0, yaw = 0.9, hy = 0, aR = 0.15, oR = 0.4, eR = 0.25, wpR = -0.9, wyR = -0.6, lL = 0.15, lR = -0.12 } },
		}, { b + 1.25 })
	end

	---------------------------------------------------------------------------
	-- RUKKO (Epic): бьёт только ногами. Опорная ступня вкручивается, колено к груди, таз переворачивается, нога хлещет
	-- Falling Bonfire: сжался и скрутился, сальто клубком, раскрылся вниз головой с ногой в небе, завис и рухнул пяткой
	function DANCES.bonfire(w, _, self)
		local up = w + S.FlipUp
		local hit = up + S.FlipDown
		local land = { y = -0.6, flip = TAU, lean = 0.78, head = 0.3, tw = -0.35, lR = 1.2, fR = 0.1, lL = -0.9, kL = 0.4, sL = 0.18, sR = 0.2, aR = 1.15, oR = 0.1, eR = 0.05, aL = -1.45, oL = 0.95, eL = 0.35, heat = 1 }
		return dance({
			chain = "leg", hit = hit, tool = "footR", free = hit + 0.8, hits = { { hit, 0.1, 1.5 } },
			steps = { { w * 0.62, "L", 0.6 }, { w, "R", 1.2 }, { hit, "R", 2 } },
		}, {
			K(0, stand(self)),
			K(w * 0.62, { y = -0.5, z = 0.25, lean = 0.62, head = 0.3, tw = -0.7, aL = 0.5, oL = 0.25, eL = 1.5, aR = -0.85, oR = 0.45, eR = 0.8, lL = 0.75, lR = -0.6, sL = 0.16, sR = 0.2, heat = 0.7 }, "slow"),
			K(w - 0.03, { y = -0.6, z = 0.3, lean = 0.78, head = 0.35, tw = -0.88, aL = 0.4, oL = 0.3, eL = 1.6, aR = -1.0, oR = 0.5, eR = 0.8, lL = 0.82, lR = -0.66, sL = 0.16, sR = 0.2, heat = 1 }, "slow"),
			K(w + 0.12, { y = 1.9, flip = 0.45, lean = -0.35, tw = 0.1, head = 0.3, aL = 2.8, aR = 2.9, oL = 0.2, oR = 0.2, eL = 0.2, eR = 0.2, lL = -0.35, lR = -0.15, fL = -0.8, fR = -0.8, heat = 1 }, "out"),
			K(w + S.FlipUp * 0.58, { y = 4.8, flip = PI * 1.05, lean = 0.55, tw = 0.35, aL = 1.3, aR = 1.3, oL = 0.15, oR = 0.15, eL = 1.9, eR = 1.9, lL = 2.2, lR = 2.1, kL = 2.3, kR = 2.3, heat = 1 }),
			K(up, { y = 5.0, flip = TAU - 0.1, lean = -0.95, tw = 0.5, head = 0.1, lR = 2.75, kR = 0, fR = -0.6, lL = -0.35, kL = 0.9, sL = 0.1, aL = 0.3, oL = 1.5, eL = 0.2, aR = -0.5, oR = 1.3, eR = 0.3, heat = 1 }, "out"),
			K(hit - 0.08, { y = 5.0, flip = TAU - 0.05, lean = -1.05, tw = 0.58, head = 0.1, lR = 2.85, kR = 0, fR = -0.6, lL = -0.4, kL = 1.0, sL = 0.1, aL = 0.35, oL = 1.55, eL = 0.2, aR = -0.55, oR = 1.35, eR = 0.3, heat = 1 }, "hold"),
			K(hit, { y = -0.3, flip = TAU, lean = 0.7, tw = -0.5, head = 0.2, lR = 0.95, kR = 0, fR = 0.45, lL = -0.8, kL = 1.1, sL = 0.2, aL = -1.1, oL = 0.95, eL = 0.4, aR = -0.7, oR = 1.0, eR = 0.4, heat = 1 }, "snap"),
			K(hit + 0.1, { y = -0.36, flip = TAU, lean = 0.74, tw = -0.52, head = 0.2, lR = 1.0, kR = 0, fR = 0.45, lL = -0.82, kL = 1.1, sL = 0.2, aL = -1.15, oL = 0.95, eL = 0.4, aR = -0.75, oR = 1.0, eR = 0.4, heat = 1 }, "hold"),
			K(hit + 0.28, land, "over"),
			K(hit + 0.6, with(land, { lean = 0.7, head = 0.42, heat = 0.9 }), "hold"),
			K(hit + 1.0, { y = -0.02, flip = TAU, lean = -0.14, head = 0.12, tw = 0.28, aL = -0.12, oL = 0.3, eL = 0.95, iL = 1.2, aR = 0.95, oR = -0.05, eR = 2.0, iR = 0.55, sL = 0.12, sR = 0.16, lR = 0.2, kR = 0.16, heat = 0.5 }, "slow"),
			K(hit + 1.4, stand(self, { flip = TAU }), "slow"),
		})
	end
	-- Carnival Cyclone: закрутился штопором вниз, взмах, замер на руках с ногами в шпагате, потом вихрь и цветок
	function DANCES.cyclone(w, e, self)
		local snap, t0, t1 = w + 0.1, w + 0.2, e - 0.1
		local revs = math.max(3, math.floor((t1 - t0) * 3.6 + 0.5))
		local up = { roll = -PI, y = 1.35, oL = PI - 0.2, oR = PI - 0.2, aL = 0, aR = 0, sL = 1.25, sR = 1.25, lL = 0.35, lR = -0.35, fL = -0.8, fR = -0.8, head = 0.5, heat = 1 }
		local keys = {
			K(0, stand(self)),
			K(w * 0.55, { y = -0.5, z = 0.1, lean = 0.5, tw = -0.8, roll = 0.2, head = 0.25, aL = 0.9, oL = -0.3, eL = 0.9, aR = -0.9, oR = 0.9, eR = 0.4, lL = 0.55, lR = -0.5, kL = 0.3, sL = 0.3, sR = 0.3, heat = 0.5 }, "slow"),
			K(w - 0.06, { y = -0.58, z = 0.1, lean = 0.62, tw = -1.0, roll = 0.28, head = 0.3, aL = 1.0, oL = -0.35, eL = 1.0, aR = -1.05, oR = 1.0, eR = 0.4, lL = 0.6, lR = -0.55, kL = 0.35, sL = 0.32, sR = 0.32, heat = 0.7 }, "slow"),
			-- ноги перелетают через голову и замирают
			K(snap, with(up, { yaw = 0.5, tw = 0.15, sL = 1.4, sR = 1.4, lL = 0.5, lR = -0.5 }), "snap"),
			K(snap + 0.09, with(up, { yaw = 0.6, tw = 0.15, sL = 1.38, sR = 1.38, lL = 0.5, lR = -0.5 }), "hold"),
		}
		for i = 1, 7 do
			local f = i / 7
			table.insert(keys, K(t0 + 0.05 + (t1 - t0 - 0.05) * f, with(up, { y = 1.35 + 0.1 * math.sin(i * 1.7), yaw = 0.6 + (TAU * revs - 0.6) * f ^ 1.5, sL = 0.95 + 0.3 * f, sR = 0.95 + 0.3 * f, lL = 0.3 * math.sin(i * 2.1), lR = -0.3 * math.sin(i * 2.1), roll = -PI + 0.06 * math.sin(i * 2.7) }), "lin"))
		end
		for _, k in {
			-- поджал ноги и раскрылся цветком
			K(e, with(up, { y = 1.45, yaw = TAU * revs + 1.2, sL = 1.62, sR = 1.62, lL = 0, lR = 0 }), "snap"),
			K(e + 0.1, with(up, { y = 1.42, yaw = TAU * revs + 1.35, sL = 1.6, sR = 1.6, lL = 0, lR = 0 }), "hold"),
			K(e + 0.32, { roll = -1.6 * PI, y = 1.5, yaw = TAU * revs + 2.8, oL = 2.0, oR = 2.0, aL = 0.6, aR = 0.6, sL = 0.5, sR = 0.5, lL = 1.2, lR = 1.2, kL = 1.9, kR = 1.9, heat = 0.8 }),
			K(e + 0.52, { roll = -TAU, y = -0.55, yaw = TAU * (revs + 1), lean = 0.55, head = 0.25, tw = -0.4, aL = 0.9, oL = 0.7, eL = 0.4, aR = -0.8, oR = 0.9, eR = 0.4, lL = 0.7, lR = -0.6, sL = 0.25, sR = 0.25, heat = 0.6 }, "out"),
			K(e + 0.9, { roll = -TAU, yaw = TAU * (revs + 1), lean = -0.1, head = 0.1, tw = -0.15, aR = 0.95, oR = -0.05, eR = 2.0, iR = 0.55, aL = -0.12, oL = 0.24, eL = 0.92, iL = 1.2, sL = 0.12, sR = 0.16, heat = 0.5 }, "slow"),
			K(e + 1.4, stand(self, { roll = -TAU, yaw = TAU * (revs + 1) }), "slow"),
		} do
			table.insert(keys, k)
		end
		return dance({ chain = "leg", hit = snap, tool = "footR", free = e + 0.7, hits = { { snap, 0.09, 0.8 }, { e, 0.1, 1.2 } }, steps = { { w * 0.5, "R", 0.8 }, { e + 0.5, "L", 1.2 } } }, keys)
	end
	-- Three Suns: взлёт с разворота и три разных удара в воздухе: маховый сбоку, топор через голову, две ноги вниз
	function DANCES.suns(w, _, self)
		local L1 = w + S.SunGo
		local L2, L3 = L1 + S.SunGap, L1 + 2 * S.SunGap
		local H = S.Hover - 0.5
		local float = { y = H, yaw = TAU, lean = 0.1, head = 0.05, lL = 0.25, kL = 0.8, lR = 0.75, kR = 1.5, aL = 0.5, oL = 0.7, eL = 1.0, aR = 0.2, oR = 0.8, eR = 1.0, heat = 1 }
		return dance({
			chain = "leg", hit = L1, tool = "footR", hits = { { L1, 0.08, 0.9 }, { L2, 0.08, 1 }, { L3, 0.1, 1.5 } },
			steps = { { w * 0.55, "L", 0.7 }, { w - 0.16, "R", 1.5 }, { L3 + 1.12, "R", 1.5 } },
		}, {
			K(0, stand(self)),
			K(w * 0.5, { y = -0.55, lean = 0.6, head = 0.35, tw = 0.6, aL = -1.0, oL = 0.4, eL = 0.8, aR = 0.7, oR = 0.1, eR = 1.6, lL = -0.5, lR = 0.7, sL = 0.18, sR = 0.16, heat = 0.8 }, "slow"),
			K(w - 0.2, { y = -0.6, lean = 0.7, head = 0.4, tw = 0.72, aL = -1.15, oL = 0.45, eL = 0.8, aR = 0.75, oR = 0.1, eR = 1.7, lL = -0.55, lR = 0.75, sL = 0.18, sR = 0.16, heat = 1 }, "slow"),
			K(w, { y = H - 1.2, yaw = 0, lean = -0.2, head = 0.3, tw = -0.1, aL = 2.7, oL = 0.3, eL = 0.3, aR = 1.4, oR = 0.8, eR = 0.8, lL = 0.9, kL = 1.7, lR = -0.35, kR = 0.1, fR = -0.8, heat = 1 }, "out"),
			-- колено к груди, таз ушёл назад
			K(L1 - 0.2, { y = H, yaw = 0.6, tw = -0.7, lean = 0.15, roll = 0.1, head = 0.1, lR = 1.25, kR = 2.3, sR = 0.35, lL = -0.1, kL = 0.8, aL = 1.2, oL = 0.5, eL = 0.9, aR = -0.2, oR = 0.9, eR = 0.8, heat = 1 }, "slow"),
			K(L1, { y = H + 0.25, yaw = TAU + 0.75, tw = 0.2, lean = -0.25, roll = 0.6, head = 0.1, lR = 1.35, sR = 0.75, kR = 0, fR = -0.5, lL = -0.35, kL = 1.3, aL = -0.6, oL = 1.1, eL = 0.4, aR = 0.9, oR = 0.8, eR = 0.8, heat = 1 }, "snap"),
			K(L1 + 0.08, { y = H + 0.25, yaw = TAU + 0.85, tw = 0.24, lean = -0.27, roll = 0.62, head = 0.1, lR = 1.35, sR = 0.75, kR = 0, fR = -0.5, lL = -0.38, kL = 1.35, aL = -0.65, oL = 1.1, eL = 0.4, aR = 0.9, oR = 0.8, eR = 0.8, heat = 1 }, "hold"),
			-- клубок через себя
			K(L2 - 0.24, with(float, { y = H + 0.5, lean = 0.5, lL = 1.9, kL = 2.1, lR = 1.9, kR = 2.1, aL = 1.1, eL = 1.8, oL = 0.1, aR = 1.1, eR = 1.8, oR = 0.1 })),
			K(L2 - 0.09, with(float, { y = H + 1.1, flip = -PI * 1.25, lean = 0.3, lL = 1.4, kL = 1.8, lR = 2.6, kR = 0.6, aL = 1.0, eL = 1.2, aR = 1.0, eR = 1.2 }), "lin"),
			K(L2, { y = H + 0.2, yaw = TAU, flip = -TAU + 0.35, tw = -0.5, lean = 0.45, head = 0.25, lR = 1.1, kR = 0, fR = 0.3, lL = -0.7, kL = 1.4, aL = -1.2, aR = -0.5, oL = 0.9, oR = 1.2, eL = 0.3, eR = 0.3, heat = 1 }, "lin"),
			K(L2 + 0.08, { y = H + 0.15, yaw = TAU, flip = -TAU + 0.25, tw = -0.52, lean = 0.48, head = 0.25, lR = 1.05, kR = 0, fR = 0.3, lL = -0.72, kL = 1.4, aL = -1.25, aR = -0.55, oL = 0.9, oR = 1.2, eL = 0.3, eR = 0.3, heat = 1 }, "hold"),
			-- обе коленки к груди, руки вверх, и вниз двумя пятками
			K(L3 - 0.2, { y = H + 1.1, yaw = TAU, flip = -TAU, lean = 0.45, tw = 0.45, head = -0.1, lL = 2.2, lR = 2.2, kL = 2.4, kR = 2.4, aL = 2.7, aR = 2.7, oL = 0.35, oR = 0.35, eL = 0.5, eR = 0.5, heat = 1 }, "slow"),
			K(L3 - 0.08, { y = H + 1.2, yaw = TAU, flip = -TAU, lean = 0.52, tw = 0.5, head = -0.15, lL = 2.3, lR = 2.3, kL = 2.5, kR = 2.5, aL = 2.8, aR = 2.8, oL = 0.35, oR = 0.35, eL = 0.5, eR = 0.5, heat = 1 }, "slow"),
			K(L3, { y = H - 0.3, yaw = TAU, flip = -TAU, lean = -0.45, tw = -0.15, head = -0.45, lL = 0.45, lR = 0.6, kL = 0, kR = 0, sL = 0.08, sR = 0.08, fL = 0.35, fR = 0.35, aL = -0.9, aR = -0.9, oL = 0.9, oR = 0.9, eL = 0.2, eR = 0.2, heat = 1 }, "snap"),
			K(L3 + 0.1, { y = H - 0.3, yaw = TAU, flip = -TAU, lean = -0.48, tw = -0.15, head = -0.45, lL = 0.45, lR = 0.6, kL = 0, kR = 0, sL = 0.08, sR = 0.08, fL = 0.35, fR = 0.35, aL = -0.95, aR = -0.95, oL = 0.92, oR = 0.92, eL = 0.2, eR = 0.2, heat = 1 }, "hold"),
			K(L3 + 0.42, { y = H + 0.5, yaw = TAU, flip = -TAU, lean = -0.25, tw = 0.3, head = 0.2, lL = 0.7, kL = 1.5, lR = -0.25, kR = 0.2, fR = -0.7, oL = 1.25, oR = 1.25, aL = 0.2, aR = 0.2, eL = 0.5, eR = 0.5, heat = 1 }, "over"),
			K(L3 + 0.62, { y = H + 0.3, yaw = TAU, flip = -TAU, lean = -0.2, tw = 0.3, head = 0.15, lL = 0.65, kL = 1.4, lR = -0.2, kR = 0.25, fR = -0.7, oL = 1.15, oR = 1.15, aL = 0.2, aR = 0.2, eL = 0.5, eR = 0.5, heat = 1 }, "hold"),
			K(L3 + 1.12, { y = -0.6, yaw = TAU, flip = -TAU, lean = 0.6, head = 0.2, tw = -0.4, lR = 1.0, lL = -0.75, sL = 0.14, sR = 0.14, aR = 0.9, oR = 0.15, eR = 0.3, aL = -1.2, oL = 0.8, eL = 0.4, heat = 0.8 }, "snap"),
			K(L3 + 1.4, { y = -0.5, z = -0.3, yaw = TAU, flip = -TAU, lean = 0.45, head = 0.2, tw = -0.3, lR = 0.9, lL = -0.65, sL = 0.14, sR = 0.14, aR = 0.7, oR = 0.2, eR = 0.5, aL = -0.9, oL = 0.7, eL = 0.5, heat = 0.6 }, "hold"),
			K(L3 + 1.95, stand(self, { yaw = TAU, flip = -TAU }), "slow"),
		})
	end

	---------------------------------------------------------------------------
	-- BRANNOK (Legendary): ходячий вулкан. Замах почти незаметен: голова вниз, плечо проседает, кулак закрывается. Потом один короткий удар всем весом
	-- Slag Shot: одна рука, один выстрел. Левая просто висит, правая и оплывает, спокойно поднимается пушкой и замирает на цели.
	-- Отдача сдвигает его на полшага, на взрыв он не вздрагивает. Потом опускает руку и одним движением стряхивает корку. e.pitch: наклон ствола к цели
	function DANCES.slag(w, e, self)
		local p = math.clamp(e and e.pitch or -0.2, -1.3, 0.95)
		local A = PI / 2 + p
		-- стреляли далеко: взрыв позже, и руку он держит дольше
		local L = w + math.clamp(e and e.late or 0, 0, 0.6)
		-- целится вниз: чуть наклонился и смотрит туда же
		local bow = math.max(0, -p)
		local body = { y = -0.1, lean = 0.02 + 0.1 * bow, head = -0.06 - 0.3 * bow, tw = -0.3, aL = -0.24, oL = 0.12, eL = 0.18, iL = 0.2, lL = 0.22, lR = -0.26, sL = 0.14, sR = 0.2, heat = 1 }
		local aim = with(body, { aR = A, oR = 0.42, eR = 0, iR = 0, xR = 0 })
		-- отдача бросает руку вверх и вбок. Дальше он стоит боком к взрыву, ствол вытянут в сторону
		local kick = with(aim, { y = -0.2, z = 0.95, lean = -0.2 + 0.1 * bow, head = 0.02 - 0.25 * bow, tw = -0.55, aR = 1.5, oR = 0.9, lL = 0.62, lR = -0.5, sR = 0.24 })
		local wide = with(aim, { y = -0.18, z = 0.95, lean = -0.08, tw = -0.42, aR = 0.95, oR = 1.66, lL = 0.5, lR = -0.44, sR = 0.24, aL = -0.3, oL = 0.3 })
		local calm = with(wide, { y = -0.14, z = 0.8, lean = -0.03, tw = -0.36, aR = 0.95, oR = 1.66, lL = 0.36, lR = -0.34 })
		return dance({
			chain = "arm", hit = w + 0.05, tool = "fistR", quiet = true, free = w + 0.5, hits = { { w + 0.05, 0.08, 1.8 } }, steps = { { w + 0.07, "R", 1.6 } },
		}, {
			K(0, stand(self)),
			-- рука отошла в сторону, из неё вытекает ствол. Он тяжёлый: рука просела и подняла его на цель
			K(w * 0.3, with(body, { aR = 0.35 + 0.2 * A, oR = 0.75, eR = 0.1, tw = -0.2, head = -0.16, roll = -0.03, heat = 0.7 })),
			K(w * 0.62, with(aim, { aR = A - 0.16, oR = 0.52, y = -0.16, lean = aim.lean + 0.05 })),
			K(w, with(aim, { aR = A + 0.03, lean = aim.lean + 0.02 })),
			K(w + 0.05, kick, "snap"),
			K(w + 0.24, wide),
			K(L + 0.9, calm),
			K(L + 1.2, with(calm, { z = 0.55, aR = 0.5, oR = 1.1, tw = -0.2 })),
			-- тряхнул кистью, и последние плиты осыпались
			K(L + 1.4, with(body, { z = 0.3, aR = 0.2, oR = 0.5, eR = 0.15, tw = -0.12, head = -0.1, heat = 0.4 })),
			K(L + 1.85, stand(self), "slow"),
		})
	end
	-- Molten Crawl: уходит в лаву стоя, как в лифт: опустил голову, ладони чуть разошлись над лужей. Под землю его ведёт rig.sunk (client/Shark).
	-- e: пасть захлопнулась, он уже стоит внутри окаменевшей акулы. Коротко повёл плечами, бок отвалился, и он спокойно шагнул наружу
	function DANCES.crawl(w, e, self)
		local calm = { y = -0.04, lean = 0.05, head = -0.3, aL = 0.12, oL = 0.3, eL = 0.3, iL = 0.1, aR = 0.12, oR = 0.3, eR = 0.3, iR = 0.1, sL = 0.12, sR = 0.12, heat = 1 }
		local sink = with(calm, { y = -0.1, lean = 0.22, head = -0.45, aL = 0.3, oL = 0.62, eL = 0.45, aR = 0.24, oR = 0.66, eR = 0.4, lL = 0.14, lR = -0.1 })
		local shut = with(calm, { y = -0.22, lean = 0.2, head = -0.55, tw = 0.12, aL = 0.35, oL = 0.02, eL = 0.75, iL = 0.35, aR = 0.3, oR = 0.02, eR = 0.8, iR = 0.35, lL = 0.16, lR = -0.12 })
		local burst = e + 0.23
		local wide = with(calm, { y = 0.02, lean = -0.1, head = 0.02, tw = -0.08, aL = -0.2, oL = 0.72, eL = 0.18, iL = 0, aR = -0.24, oR = 0.78, eR = 0.14, iR = 0, lL = 0.24, lR = -0.2 })
		return dance({
			chain = "arm", hit = burst, tool = "fistR", quiet = true, free = e + 0.42, hits = { { burst, 0.05, 1.4 } }, steps = { { e + 0.62, "R", 1.6 } },
		}, {
			K(0, stand(self)),
			K(w * 0.55, calm),
			K(w + 0.05, sink),
			K(w + 0.7, with(sink, { lean = 0.4, head = -0.3 }), "slow"),
			K(e - 0.1, shut, "slow"),
			K(burst - 0.06, with(shut, { y = -0.26, lean = 0.24 }), "slow"),
			K(burst, wide, "snap"),
			K(burst + 0.07, with(wide, { oL = 0.76, oR = 0.82, lean = -0.12 }), "hold"),
			K(e + 0.62, with(calm, { z = -0.5, y = -0.12, lean = 0.12, head = -0.12, aL = 0.28, oL = 0.3, aR = -0.22, oR = 0.32, lR = 0.5, kR = 0.12, lL = -0.36, tw = 0.1, heat = 0.5 })),
			K(e + 1.25, stand(self), "slow"),
		})
	end
	-- Dozen Cinders: один скупой жест. Ладонь идёт от бедра вверх, и магма у ног поднимается за ней в небо. Ладонь всё тянется, пока падают глыбы, это одно движение без остановок.
	-- e: взрыв. Перед ним рука сжимается в кулак и отходит назад, в e рубит вниз. Потом он просто опускает её
	function DANCES.rain(w, e, self)
		local body = { y = -0.05, lean = 0.02, head = -0.12, tw = 0.1, aL = -0.12, oL = 0.16, eL = 0.24, iL = 0.2, lL = 0.14, lR = -0.12, sL = 0.12, sR = 0.14, heat = 1 }
		local low = with(body, { y = -0.1, lean = 0.12, head = -0.3, tw = 0.24, aR = 0.2, oR = 0.34, eR = 0.35, xR = 0.5, heat = 0.7 })
		local lift = with(body, { aR = 1.6, oR = 1.0, eR = 0.25, xR = 0.9, head = 0.05, tw = 0.2 })
		local high = with(body, { y = 0.02, lean = -0.1, head = 0.3, tw = 0.26, aR = 2.62, oR = 0.95, eR = 0, xR = 0.9, aL = -0.2, oL = 0.24 })
		local fist = with(high, { y = 0.04, lean = -0.16, head = 0.34, tw = 0.38, aR = 2.85, oR = 0.8, eR = 0.5, xR = 0 })
		local drop = with(body, { y = -0.24, lean = 0.3, head = -0.12, tw = -0.34, aR = 0.42, oR = 0.24, eR = 0.05, xR = 0, aL = -0.42, oL = 0.4, lL = 0.34, lR = -0.3 })
		return dance({
			chain = "arm", hit = e, tool = "fistR", quiet = true, free = e + 0.45, hits = { { e, 0.08, 1.8 } }, steps = { { e, "L", 1.6 } },
		}, {
			K(0, stand(self)),
			K(w * 0.42, low),
			K(w, lift),
			K(w + (e - w) * 0.45, with(high, { aR = 2.4, oR = 1.0, eR = 0.06, head = 0.22, lean = -0.05 })),
			K(e - 0.42, high),
			K(e - 0.09, fist, "slow"),
			K(e, drop, "snap"),
			K(e + 0.08, with(drop, { y = -0.27, lean = 0.33 }), "hold"),
			K(e + 0.55, with(body, { aR = 0.3, oR = 0.22, eR = 0.22, tw = -0.1, heat = 0.6 })),
			K(e + 1.05, stand(self), "slow"),
		})
	end

	---------------------------------------------------------------------------
	-- SELKA (Legendary): почти ничего не делает. Прислушался, большим пальцем вытолкнул клинок на палец, один короткий разрез, медленно убрал меч
	-- ножны у левого бедра, концом назад. Правая рука на рукояти
	local function iai(more)
		return with({ y = -0.08, lean = 0.12, head = -0.2, tw = 0.45, aL = 0.3, oL = 0.1, eL = 1.15, iL = 0.35, wpL = -0.3, wyL = 2.35, aR = 0.7, oR = -0.42, eR = 1.25, iR = 0.45, wpR = 0.2, wyR = 2.85, lL = -0.08, lR = 0.14, sL = 0.08, sR = 0.1, out = 0 }, more or {})
	end
	-- Needle Tide
	function DANCES.needles(w, _, self)
		-- взмах открыл точку, поднятый клинок тянет камни вверх, рубит вниз, и каменный меч падает за рукой. Щелчок ножен его рассыпает
		local lift, hit, click = w + S.LiftUp, w + S.NeedleSeal, w + S.NeedleShut
		local drop, push = hit - 0.19, w + S.NeedlePush
		local back = hit + 0.44 -- клинок уже смотрит в устье ножен
		-- снизу слева вверх направо: рука и клинок одной линией, это видно с любой стороны
		local cut = iai({ y = -0.26, z = -0.7, lean = 0.1, head = -0.2, tw = -0.32, aR = 2.05, oR = 0.35, eR = 0.02, iR = 0, wpR = 0.8, wyR = -0.3, wrR = 1.2, lR = 0.78, lL = -0.6, sR = 0.16, out = 2.4, heat = 1 })
		-- клинок в небе, тело вытянуто за ним: видно и со спины
		local high = with(cut, { y = 0.02, z = -0.2, lean = -0.16, tw = -0.12, head = 0.12, aR = 3.0, oR = 0.22, wpR = 1.35, wyR = 0, lR = 0.24, lL = -0.2 })
		local down = with(cut, { y = -0.62, z = -0.62, lean = 0.52, tw = -0.3, head = -0.3, aR = 0.75, oR = 0.3, wpR = -0.35, wyR = -0.1, lR = 1.05, lL = -0.75, sL = 0.14, sR = 0.2 })
		-- второй толчок: наваливается всем телом, рука давит в землю
		local press = with(down, { y = -0.95, z = -0.7, lean = 0.72, head = -0.42, aR = 0.5, wpR = -0.5, lR = 1.25, lL = -0.95 })
		return dance({
			chain = "arm", hit = w, tool = "blade", quiet = true, hits = { { w, 0.12, 0.6 }, { hit, 0.1, 1.3 }, { push + 0.05, 0.08, 0.9 } }, steps = { { w - 0.02, "R", 0.8 }, { hit - 0.02, "R", 1.4 } },
			hold = { { 0.2, w - 0.06, "iai", 0.16, 0.02 }, { w - 0.06, back, "draw" }, { back, click + 0.5, "iai", 0.12 } },
		}, {
			K(0, stand(self)),
			K(w * 0.3, iai({ head = -0.05, tw = 0.12, y = -0.05 }), "slow"),
			-- слушает: голова к плечу, всё замерло
			K(w * 0.52, iai({ head = -0.28, tw = 0.34, roll = 0.05, heat = 0.4 }), "slow"),
			K(w * 0.58, iai({ head = -0.28, tw = 0.35, roll = 0.05, out = 0.07, heat = 0.6 }), "out"),
			K(w - 0.1, iai({ y = -0.14, head = -0.3, tw = 0.42, roll = 0.05, out = 0.07, heat = 1 }), "hold"),
			-- клинок целиком вышел из ножен, и только потом пошёл вверх
			K(w - 0.06, iai({ y = -0.2, z = -0.3, head = -0.26, tw = 0.2, wpL = -0.12, wyL = 2.0, wpR = 0.1, wyR = 1.6, out = 2.2, ahead = -0.15, heat = 1 })),
			K(w, cut, "snap"),
			K(w + 0.12, with(cut, { tw = -0.4 }), "hold"),
			K(lift, with(cut, { z = -0.6, tw = -0.28, aR = 1.95, wpR = 0.72 }), "hold"),
			-- клинок ползёт вверх вместе с камнями, в самом верху замирает
			K(w + S.NeedleAt, with(high, { aR = 2.55, wpR = 1.05, lean = -0.02, y = -0.08 }), "slow"),
			K(drop, high, "slow"),
			K(hit - 0.03, down, "snap"),
			-- меч упёрся: чуть отпустил и навалился
			K(push - 0.02, with(down, { y = -0.5, lean = 0.4, aR = 0.98 }), "hold"),
			K(push + 0.05, press, "snap"),
			K(push + 0.15, with(press, { y = -0.98 }), "hold"),
			-- спокойно убирает меч, щёлк
			K(back, iai({ y = -0.24, z = -0.2, lean = 0.2, head = -0.3, tw = 0.0, aR = 1.2, oR = -0.1, eR = 0.9, wpL = -0.2, wyL = 2.15, wpR = -0.2, wyR = 2.15, out = 2.16, ahead = -0.2, heat = 0.7 })),
			K(click, iai({ y = -0.12, head = -0.38, tw = 0.3, out = 0, heat = 1 }), "snap"),
			K(click + 0.25, iai({ y = -0.1, head = -0.34, tw = 0.28, heat = 0.6 }), "hold"),
			K(click + 0.75, stand(self), "slow"),
		})
	end
	-- Undertow Throw: стоит боком, трость концом в земле. Вытянул клинок вверх, и он горит столбиком сбоку от тела: видно и со спины. Потом рывками вдавливает его вниз, в ножны, и на каждом куб меньше.
	-- Последний рывок это щелчок: приподнял трость и ударил ею о землю, вместе с ней падает куб. Голова опущена: он слепой, смотреть ему незачем
	function DANCES.shoal(w, _, self)
		local a, b = w + S.ShoalHold, w + S.ShoalHold + S.ShoalFly
		-- out: насколько вышел клинок. Он чуть присел и наклонился: иначе левой руке не дотянуться и конец трости висит над землёй
		local function cane(out, more)
			return iai(with({ y = -0.34, yaw = -1.6, lean = 0.18, head = -0.14, tw = 0, wpL = -1.36, wyL = 0.15, ix = -0.1, iy = -0.4, ahead = 0.15, ih = 1, out = out, lL = 0.14, lR = -0.12, sL = 0.14, sR = 0.16, heat = 1 }, more or {}))
		end
		local outs = { 1.2, 0.8, 0.4, 0 }
		local keys = {
			K(0, stand(self)),
			-- поставил трость, большой палец вытолкнул клинок: щель света
			K(w * 0.42, cane(0, { yaw = -1.3, heat = 0.5 }), "slow"),
			K(w * 0.55, cane(0.16, { head = -0.22 }), "snap"),
			K(w - 0.05, cane(0.16, { y = -0.46, lean = 0.3, head = -0.28 }), "hold"),
			K(w + 0.08, cane(1.6, { y = -0.26, lean = 0.06, head = 0.08, tw = 0.1 }), "snap"),
		}
		local hits, last = { { w, 0.08, 0.5 } }, 1.6
		for i, q in S.ShoalCrush do
			local t, k = w + S.ShoalHold * q, i / 4
			-- давит с усилием: перед рывком рука чуть отходит вверх, в рывке корпус наваливается сверху
			table.insert(keys, K(t - 0.02, cane(last + 0.08, { y = -0.26 - 0.08 * k, lean = 0.08 + 0.06 * k, head = 0.02 - 0.1 * k, tw = 0.1 }), "slow"))
			table.insert(keys, K(t + 0.05, cane(outs[i], { y = -0.36 - 0.12 * k, lean = 0.18 + 0.2 * k, head = -0.1 - 0.18 * k, tw = -0.1 - 0.1 * k }), "snap"))
			table.insert(hits, { t, 0.03, 0.2 + 0.05 * i })
			last = outs[i]
		end
		local down = { y = -0.6, lean = 0.46, head = -0.36, tw = -0.2, iy = -0.22, lL = 0.28, lR = -0.26 }
		table.insert(hits, { b, 0.12, 0.8 })
		for _, q in {
			-- вскинул трость, замер и коротко ударил в землю
			K(a + 0.12, cane(0, { y = -0.2, lean = 0.04, head = -0.02, iy = 0.4, tw = 0.08 }), "out"),
			K(b - 0.06, cane(0, { y = -0.18, lean = 0.02, head = -0.02, iy = 0.5, tw = 0.1 }), "hold"),
			K(b - 0.01, cane(0, down), "snap"),
			K(b + 0.45, cane(0, with(down, { y = -0.52, lean = 0.38, iy = -0.3 })), "hold"),
			K(b + 1.05, stand(self), "slow"),
		} do
			table.insert(keys, q)
		end
		return dance({
			chain = "arm", hit = b, tool = "fistR", quiet = true, hits = hits, steps = { { w - 0.01, "L", 0.7 }, { b - 0.02, "R", 1.1 } },
			hold = { { 0.14, b + 0.6, "iai", 0.16, 0.3 } },
		}, keys)
	end
	-- Leaden Sky: поставил трость сбоку, поднял левую ладонь к небу и тремя толчками вжимает его в землю. На каждом сам садится ниже.
	-- Перед третьим медленно поднимает небо ещё раз и всем телом вбивает ладонь в пол. Трость под правой рукой: на замахе приподнята, в каждый щелчок бьёт в землю
	function DANCES.leaden(w, _, self)
		local A, B = w + S.LeadenAt[2], w + S.LeadenAt[3]
		-- встаёт боком: за спиной плащ закрыл бы всю работу руки, а так с места игрока видны и ладонь, и трость, и лицо
		local SIDE = 1.8
		local function press(more)
			return with({ yaw = SIDE, aR = 0.8, oR = 0.15, eR = 0.8, iR = 0.1, wpR = -1.5, wyR = 0, sL = 0.2, sR = 0.25, heat = 1 }, more)
		end
		-- на замахе приподнял трость на h, в щелчок вбил её в землю
		local function knock(t, from, hit, h)
			local k = math.clamp((t - from) / (hit - from - 0.1), 0, 1)
			return t < hit and h * k * k * (3 - 2 * k) * (1 - math.clamp((t - hit + 0.06) / 0.06, 0, 1) ^ 2) or 0
		end
		local up = press({ y = 0.03, lean = -0.18, tw = -0.05, roll = 0.04, aL = 2.25, oL = 0.15, eL = 0, lL = -0.1, lR = 0.2 })
		local one = press({ y = -0.35, lean = 0.1, head = -0.2, tw = -0.05, aL = 1.5, oL = 0.5, eL = 0.1, lL = 0.5, kL = 0.55, lR = -0.3, kR = 0.3 })
		local two = press({ y = -0.6, lean = 0.22, head = -0.25, tw = -0.15, aL = 1.0, oL = 0.45, eL = 0.05, lL = 0.85, kL = 0.95, lR = -0.5, kR = 0.5, sR = 0.3 })
		local lift = press({ y = 0, z = 0.05, lean = -0.3, head = 0.15, tw = 0, roll = 0.06, aL = 2.4, oL = 0.15, eL = 0, lL = 0.35, kL = 0.25, lR = -0.25, kR = 0.1 })
		local slam = press({ yaw = 2.2, y = -1.0, z = -0.3, lean = 0.3, head = -0.15, tw = -0.3, aL = 1.3, oL = 0.35, eL = 0, lL = 1.35, kL = 1.4, lR = -0.85, kR = 0.9, sL = 0.25, sR = 0.3 })
		return dance({
			chain = "arm", hit = B, from = A + 0.2, tool = "fistL", quiet = true, free = B + 0.55, hits = { { w, 0.08, 0.7 }, { A, 0.1, 1 }, { B, 0.14, 2 } },
			steps = { { w * 0.4, "R", 0.6 }, { w, "L", 0.8 }, { A, "R", 1.1 }, { B, "L", 2 } },
			tip = function(t)
				local k = math.min(1, math.max(0, (t - w * 0.3) / (w * 0.4))) * (1 - math.min(1, math.max(0, (t - B - 0.6) / 0.35)))
				return k * k * (3 - 2 * k), V(-2, knock(t, w * 0.2, w, 0.9) + knock(t, A - 0.34, A, 0.5) + knock(t, B - 0.74, B, 1.1), 0.1), 0 -- трость перед ним: он сам повёрнут, поэтому точка сбоку от цели
			end,
		}, {
			K(0, stand(self)),
			K(w * 0.45, press({ yaw = SIDE * 0.62, y = -0.14, lean = 0.12, head = -0.2, tw = -0.1, aL = 0.6, oL = 0.35, eL = 0.9, lR = 0.15, heat = 0.5 }), "slow"),
			K(w * 0.88, up, "slow"),
			K(w - 0.05, with(up, { y = 0.05, lean = -0.22, aL = 2.3 }), "hold"),
			K(w, one, "snap"),
			K(w + 0.1, with(one, { y = -0.38, aL = 1.45 }), "hold"),
			K(A - 0.06, with(one, { y = -0.18, lean = -0.04, aL = 2.35, eL = 0.25, tw = 0.12 }), "slow"),
			K(A, two, "snap"),
			K(A + 0.12, with(two, { y = -0.63, aL = 0.95 }), "hold"),
			K(B - 0.2, lift, "slow"),
			K(B - 0.06, with(lift, { y = 0.05, lean = -0.34, aL = 2.46 }), "hold"),
			K(B, slam, "snap"),
			K(B + 0.14, with(slam, { lean = 0.33 }), "hold"),
			K(B + S.LeadenPush + 0.03, with(slam, { y = -1.1, lean = 0.4, aL = 1.22 }), "snap"),
			K(B + 0.5, with(slam, { y = -1.07, lean = 0.39, aL = 1.22 }), "hold"),
			K(B + 1.2, stand(self), "slow"),
		})
	end

	-- MOONFALL, катсцена одним кадром (client/SelkaScene). Время от начала сцены, S.MoonShot. Спокойный: каждое движение одно и до конца
	function DANCES.moonshot()
		local T = S.MoonShot
		-- низко присел: правая нога впереди согнута, левая далеко сзади, грудь почти на колене, рука на рукояти
		local low = iai({ y = -1.05, lean = 0.62, head = 0.2, tw = 0.5, roll = 0.04, lR = 1.25, kR = 1.3, sR = 0.22, lL = -0.7, kL = 0.8, sL = 0.3, wpL = -0.08, wyL = 2.05, ahead = 0.7, heat = 0.6 })
		-- разрез слева направо длинным выпадом: рука и клинок одной линией, корпус раскрылся вслед за ними, задняя нога вытянута
		local cut = { y = -0.78, z = -0.75, lean = 0.3, head = 0.02, tw = -0.8, roll = -0.09, aR = 1.5, oR = 1.12, eR = 0.02, wpR = 0.12, wyR = -1.5, wrR = 1.5, aL = 0.1, oL = 0.3, eL = 1.1, iL = 0.35, wpL = -0.35, wyL = 2.75, lR = 1.16, kR = 1.02, sR = 0.24, lL = -1.02, kL = 0.12, sL = 0.26, heat = 1 }
		-- стряхнул: встал прямо, клинок коротко хлестнул вниз и в сторону
		local flick = { y = -0.06, z = -0.4, lean = 0.02, head = -0.12, tw = -0.24, aR = 0.42, oR = 0.62, eR = 0.05, wpR = -0.62, wyR = -0.75, wrR = 0.6, aL = 0.1, oL = 0.24, eL = 1.15, iL = 0.35, wpL = -0.35, wyL = 2.75, out = 2.6, ahead = -0.2, lR = 0.16, lL = -0.12, sL = 0.08, sR = 0.1, heat = 0.8 }
		local home = iai({ y = -0.05, z = -0.4, lean = 0.05, head = -0.16, tw = 0.16, wpL = -0.24, wyL = 2.2 })
		-- шаг с тростью: конец трости идёт вместе с левой ногой
		local cane = { yaw = PI, lean = 0.05, head = -0.12, aL = 0.05, oL = 0.16, eL = 0.35, iL = 0.2, aR = 0.42, oR = 0.16, eR = 0.62, iR = -0.1, wpR = -1.13, wyR = -0.12, sL = 0.06, sR = 0.06, heat = 0.4 }
		local FROM = T.from
		local keys = {
			K(0, with(low, { y = -0.6, lean = 0.42, lR = 0.95, kR = 0.95, tw = 0.36 })),
			K(0.5, low, "glide"),
			-- большой палец медленно выдвигает клинок: он показался и блеснул
			K(T.glint, with(low, { y = -1.12, lean = 0.68, tw = 0.62, out = 0.16, heat = 1 }), "glide"),
			-- клинок выходит из ножен (на экране это больше секунды): тело разворачивается вслед за рукой
			K(T.glint + 0.12, with(low, { y = -1.14, lean = 0.7, tw = 0.66, out = 0.24, heat = 1 }), "hold"),
			K(T.cut - 0.03, with(low, { y = -1.0, lean = 0.5, head = 0.12, tw = 0.4, out = 2.2, ahead = 0.45, wpR = -0.02, wyR = 2.0, wrR = 1.5, heat = 1 })),
			-- взмах в замедлении: клинок описывает полукруг перед собой, сперва таз, за ним корпус, рука и последним клинок
			K(T.cut + 0.022, with(cut, { y = -0.92, z = -0.45, lean = 0.42, head = 0.08, tw = 0.12, roll = -0.03, aR = 1.5, oR = -0.3, eR = 0.16, wpR = 0, wyR = 0.75 })),
			K(T.slash + 0.004, with(cut, { y = -0.84, z = -0.65, lean = 0.36, tw = -0.42, aR = 1.5, oR = 0.66, eR = 0.04, wpR = 0.08, wyR = -0.95 })),
			-- взмах и выход одним движением: почти весь путь за 0.08 с, потом тело долго тормозит вслед за клинком
			K(T.slash + 0.2, with(cut, { tw = -0.98, oR = 1.34, wyR = -1.78, y = -0.7, lean = 0.22 }), "whip"),
			-- дальше одна кривая без остановок: клинок поднялся, хлестнул вниз, стряхнул и пошёл к ножнам
			K(T.flick + 0.13, with(flick, { aR = 0.95, oR = 0.98, eR = 0.6, wpR = 0.5, wyR = -1.15, tw = -0.5, y = -0.14 })),
			K(T.flick + 0.27, with(flick, { aR = 0.36, oR = 0.66, wpR = -0.68, tw = -0.2 })),
			K(T.flick + 0.44, with(flick, { aR = 0.46, oR = 0.56, eR = 0.14, wpR = -0.54, wyR = -0.62, tw = -0.16 })),
			K(T.face + 0.2, with(home, { tw = -0.1, out = 2.14, ahead = -0.2, wyL = 2.1, aR = 1.05, oR = -0.05, eR = 0.8 })),
			K(T.click - 0.16, with(home, { out = 0.42 })),
			K(T.click - 0.035, with(home, { out = 0.38 }), "hold"),
			K(T.click, with(home, { y = -0.08, out = 0, heat = 1 }), "snap"),
			K(T.open, with(home, { heat = 1 }), "hold"),
			K(T.star + 0.05, with(home, { lean = 0.03, head = -0.1, heat = 0.7 }), "hold"),
			K(T.star + 0.24, with(cane, { yaw = PI * 0.4, z = FROM, tw = 0.1, lL = 0.14, lR = -0.12, y = -0.04 })),
			K(T.walk, with(cane, { z = FROM, y = -0.02 })),
		}
		-- ПОХОДКА: тяжёлая и спокойная. Плечи катятся навстречу тазу, голова плывёт ровно, ступня встаёт и больше не скользит.
		-- a: когда пошёл, D: шаг, n: сколько шагов, z0: откуда, way: длина шага, m: размах плеч, more: что не так, как обычно.
		-- Первый шаг из стойки вдвое короче: опорная нога ещё не вынесена вперёд, и на полном шаге она бы проехала по земле
		local function stride(a, D, n, z0, way, m, more)
			for k = 1, n do
				local left = k % 2 == 1
				local A, B, x = left and "L" or "R", left and "R" or "L", left and 1 or -1
				local first = k == 1
				local function key(u, P)
					local q = with(cane, { z = z0 + way * (first and u / 2 or k - 1.5 + u) })
					for f, v in P do
						q[f] = v
					end
					for f, v in more or {} do
						q[f] = type(v) == "function" and v(k - 1 + u, x) or v
					end
					keys[#keys + 1] = K(a + D * (k - 1 + u), q)
				end
				-- вес принял: таз ниже всего, колено мягкое, задняя пятка отрывается
				key(0.2, { y = -0.13, tw = -0.22 * m * x, roll = -0.055 * m * x, lean = 0.075, head = -0.15, ["l" .. B] = first and -0.09 or 0.3, ["k" .. B] = first and 0.08 or 0.2, ["l" .. A] = first and -0.05 or -0.4, ["k" .. A] = first and 0.4 or 0.66, ["f" .. A] = 0.5, aL = -0.3 * x + 0.04, eL = 0.4, oL = 0.2 })
				-- прошёл над опорной ногой: выше всего, чуть откинулся, плечо опорной стороны просело
				key(0.5, { y = 0.045, tw = -0.02 * x, roll = -0.075 * m * x, lean = 0.015, head = -0.11, ["l" .. B] = first and -0.23 or 0, ["k" .. B] = 0, ["l" .. A] = 0.2, ["k" .. A] = 1.02, ["f" .. A] = 0.25, aL = 0.02, eL = 0.36 })
				-- колено впереди, голень летит вперёд, таз поехал за ней
				key(0.79, { y = 0.015, tw = 0.16 * m * x, roll = -0.03 * m * x, lean = 0.04, head = -0.13, ["l" .. B] = first and -0.36 or -0.28, ["k" .. B] = 0.03, ["f" .. B] = 0.12, ["l" .. A] = 0.53, ["k" .. A] = 0.46, ["f" .. A] = -0.16, aL = -0.24 * x, eL = 0.32 })
				-- ступил
				key(1, { y = -0.085, tw = 0.25 * m * x, roll = 0.02 * m * x, lean = 0.07, head = -0.15, ["l" .. A] = 0.46, ["k" .. A] = 0.06, ["l" .. B] = -0.46, ["k" .. B] = 0.2, ["f" .. B] = 0.35, aL = -0.36 * x + 0.03, eL = 0.36 })
			end
			return z0 + way * (n - 0.5)
		end
		local z = stride(T.walk, T.step, 4, FROM, T.way, 0.85)
		z += T.way / 2
		local still = with(cane, { z = z, y = -0.03, lL = 0.02, lR = -0.02 })
		for _, k in {
			-- приставил заднюю ногу
			K(T.dark + 0.15, with(still, { z = z - T.way * 0.2, y = 0, lean = 0.04, lR = 0.18, kR = 0.04, lL = -0.12, kL = 0.62, fL = 0.2 })),
			K(T.dark + 0.3, still, "slow"),
			K(T.boom, still, "hold"),
			-- взрыв толкает в спину: качнулся и выпрямился, не обернулся
			K(T.boom + 0.2, with(still, { y = -0.12, lean = 0.2, head = -0.22, lL = 0.2, lR = -0.22, aL = 0.35, oL = 0.35 }), "out"),
			K(T.again + 0.4, with(still, { lean = 0.02 }), "glide"),
			K(T.burst, with(still, { lean = 0.02, head = -0.09 }), "slow"),
			K(T.go, with(still, { y = -0.05, lean = 0.05, tw = 0.03, head = -0.13 })),
		} do
			keys[#keys + 1] = k
		end
		-- ВЫХОДИТ ИЗ СВЕТА: шаг медленнее и шире в плечах, левая рука идёт низко и далеко
		local tuck = { heat = 0.8, oL = 0.34, iL = 0.1 }
		z = stride(T.go, T.stride, 3, z, T.way2, 1.25, tuck)
		-- приставил ногу, поднял трость перед собой, левая ладонь легла сверху
		local lord = with(cane, { z = z + T.way2 * 0.5, y = -0.02, lean = 0.02, head = -0.06, tw = 0, lL = 0.03, lR = -0.03, sL = 0.13, sR = 0.13, aR = 0.75, oR = -0.1, eR = 1.0, iR = 0.4, aL = 0.75, oL = -0.1, eL = 1.0, iL = 0.4, heat = 1 })
		for _, k in {
			K(T.go + T.stride * 3.45, with(lord, { z = z + T.way2 * 0.42, y = 0.03, lean = -0.01, tw = 0.08, lL = 0.12, lR = 0.1, kR = 0.5, fR = 0.2 })),
			K(T.crush - 0.1, with(lord, { y = 0.05, lean = -0.05, head = 0.0 })),
			-- последний удар: весь вес ушёл в трость
			K(T.crush, with(lord, { y = -0.22, lean = 0.2, head = -0.2 }), "snap"),
			K(T.crush + 0.09, with(lord, { y = -0.23, lean = 0.21, head = -0.2 }), "hold"),
			K(T.crush + 0.5, with(lord, { y = -0.06, lean = 0.08, head = -0.02 }), "glide"),
			K(T.len + 0.5, with(lord, { y = -0.05, lean = 0.08, head = -0.01 }), "hold"),
		} do
			keys[#keys + 1] = k
		end
		-- конец трости: стоит на земле, пока тело проходит мимо, потом коротко взлетает и бьёт в новую точку
		local function soft(u)
			u = math.clamp(u, 0, 1)
			return u * u * (3 - 2 * u)
		end
		local function tip(t)
			local on = soft((t - T.star - 0.1) / 0.42)
			if on <= 0 then
				return 0
			end
			local was, now = T.cane[1], T.cane[1]
			for _, c in T.cane do
				if t >= c[1] then
					was, now = now, c
				end
			end
			local u = math.clamp((t - now[1]) / (now[2] - now[1]), 0, 1)
			local go = soft(u / 0.94)
			-- поднимается плавно, падает быстро: слышен удар
			local up = u < 0.62 and soft(u / 0.62) or 1 - ((u - 0.62) / 0.38) ^ 2
			local lk = soft((t - T.go - T.stride * 3.3) / (T.crush - 0.12 - T.go - T.stride * 3.3))
			return on, V(was[3] + (now[3] - was[3]) * go, u < 1 and now[6] * up or 0, was[4] + (now[4] - was[4]) * go), lk
		end
		return dance({
			chain = "arm", hit = T.cut, tool = "blade", quiet = true, hits = { { T.click, 0.05, 1.6 }, { T.boom, 0.1, 1.2 }, { T.again, 0.1, 1 }, { T.crush, 0.09, 0.45 } }, tip = tip,
			hold = { { 0, T.cut - 0.03, "iai", 0, 0.045 }, { T.cut - 0.03, T.face + 0.16, "draw" }, { T.face + 0.16, T.star + 0.16, "iai", 0.32 } },
		}, keys)
	end

	---------------------------------------------------------------------------
	-- BOZZO (Common): резиновый и весёлый. Скручивается, как резинка, на отдаче чуть не падает, руки щёлкают обратно и раскручивают его
	-- Twin Spring Cannon: руки рисует client/Rubber, они бьют в w
	function DANCES.cannon(w, _, self)
		local hit = w
		return dance({
			chain = "arm", hit = hit, tool = "fistR", free = hit + 0.42, hits = { { hit, 0.08, 1.2 } }, steps = { { w * 0.5, "R", 0.6 }, { hit - 0.02, "L", 1.2 } }, cam = { { hit, 4 } },
		}, {
			K(0, stand(self)),
			K(w * 0.6, { y = -0.42, z = 0.5, lean = -0.4, head = 0.3, tw = 0.6, sL = 0.26, sR = 0.26, lL = 0.75, lR = -0.4, kR = 0.4, aL = -1.2, aR = -1.3, oL = 0.35, oR = 0.35 }, "slow"),
			K(w - 0.09, { y = -0.55, z = 0.75, lean = -0.6, head = 0.4, tw = 0.8, sL = 0.28, sR = 0.28, lL = 0.95, lR = -0.4, kR = 0.7, aL = -1.5, aR = -1.6, oL = 0.35, oR = 0.35 }, "slow"),
			-- летит за своими кулаками: задняя нога отрывается от земли
			K(hit, { y = 0.12, z = -1.35, lean = 0.95, head = 0.55, tw = -0.15, sL = 0.12, sR = 0.2, lL = 0.95, kL = 0.6, lR = -1.25, kR = 0.5, fR = -0.7, aL = 2.0, aR = 2.0, oL = 0.05, oR = 0.05 }, "snap"),
			K(hit + 0.08, { y = 0.1, z = -1.42, lean = 1.0, head = 0.55, tw = -0.17, sL = 0.12, sR = 0.2, lL = 0.95, kL = 0.6, lR = -1.32, kR = 0.5, fR = -0.7, aL = 2.05, aR = 2.05, oL = 0.05, oR = 0.05 }, "hold"),
			-- руки вернулись и закрутили волчком на одной ноге
			K(hit + 0.4, { y = 0.25, z = -0.5, lean = -0.3, head = 0.1, yaw = PI * 1.1, tw = 0.5, aL = 0.3, aR = 0.3, oL = 1.35, oR = 1.35, eL = 0.1, eR = 0.1, lL = 0.1, lR = 0.9, kR = 1.7, sL = 0.05, sR = 0.2 }, "out"),
			K(hit + 0.68, { y = -0.3, z = -0.1, lean = 0.25, head = 0.1, yaw = TAU + 0.35, tw = 0.3, roll = 0.15, aL = 0.4, aR = 0.4, oL = 1.3, oR = 1.1, eL = 0.4, eR = 0.4, lL = 0.35, lR = -0.35, kL = 0.3, sL = 0.3, sR = 0.3 }, "slow"),
			K(hit + 1.0, stand(self, { yaw = TAU }), "over"),
		})
	end
	-- Heel Quake: нога уходит в небо, он качается на второй, как на ходуле, и хлещет ею вниз
	function DANCES.stomp(w, _, self)
		local hit = w
		return dance({
			chain = "leg", hit = hit, tool = "footR", free = hit + 0.4, hits = { { hit, 0.1, 1.6 } }, steps = { { w * 0.4, "L", 0.7 }, { hit, "R", 2 } }, cam = { { hit, 5 } },
		}, {
			K(0, stand(self)),
			K(w * 0.45, { y = -0.35, lean = 0.35, head = 0.2, tw = -0.55, sL = 0.16, sR = 0.14, lL = 0.35, lR = -0.6, kL = 0.6, kR = 0.5, aL = 1.2, aR = -0.9, oL = 0.4, oR = 0.6, eL = 0.8, eR = 0.6 }, "slow"),
			K(w - 0.2, { y = 0.1, z = 0.35, lean = -0.85, head = 0.6, tw = 0.55, sL = 0.1, lL = 0.2, kL = 0, lR = 2.6, aL = 0.3, aR = -0.2, oL = 1.5, oR = 1.6, eL = 0.2, eR = 0.2 }, "out"),
			-- завис: колеблется на одной ноге
			K(w - 0.09, { y = 0.12, z = 0.45, lean = -0.95, head = 0.65, tw = 0.62, roll = 0.08, sL = 0.1, lL = 0.25, lR = 2.75, aL = 0.6, aR = 0.1, oL = 1.55, oR = 1.65, eL = 0.2, eR = 0.2 }, "hold"),
			K(hit, { y = -0.55, z = -0.6, lean = 0.75, head = 0.1, tw = -0.3, sL = 0.24, sR = 0.1, lL = -0.75, kL = 0.7, lR = 1.05, aL = -1.0, aR = -0.8, oL = 0.9, oR = 0.9, eL = 0.2, eR = 0.2 }, "snap"),
			K(hit + 0.1, { y = -0.58, z = -0.62, lean = 0.8, head = 0.1, tw = -0.32, sL = 0.24, sR = 0.1, lL = -0.78, kL = 0.7, lR = 1.08, aL = -1.1, aR = -0.9, oL = 0.95, oR = 0.95, eL = 0.2, eR = 0.2 }, "hold"),
			-- отскочил от земли, как мячик
			K(hit + 0.32, { y = 0.9, z = -0.2, lean = -0.15, head = 0.2, tw = 0.2, aL = 1.9, aR = 1.9, oL = 0.9, oR = 0.9, eL = 0.5, eR = 0.5, lL = 0.9, lR = 0.7, kL = 1.6, kR = 1.3, sL = 0.2, sR = 0.2 }, "out"),
			K(hit + 0.52, { y = -0.4, lean = 0.2, tw = 0.1, aL = 0.4, aR = 0.4, oL = 0.9, oR = 0.9, eL = 0.8, eR = 0.8, sL = 0.3, sR = 0.3, lL = 0.2, lR = -0.2 }, "slow"),
			K(hit + 0.85, stand(self), "over"),
		})
	end

	---------------------------------------------------------------------------
	-- TAZO (Common): три меча. Белый в правой, чёрный в левой, третий в зубах (остриё влево).
	-- Кисти стоят точками { вправо, вверх, назад, наклон, поворот, крен клинка }, как в Katana
	local function H(t, ease, o)
		return K(t, Rig.hands(o), ease)
	end
	local TONE = { R = "DDE8FF", L = "FF3B57", M = "6BE04A" } -- дуги за клинками, как в ЛКМ
	-- стойка с мечами наготове: из неё удобно жать дальше
	local function ready(self, more)
		local P = stand(self, { aR = 0.3, oR = 0.42, eR = 0.5, iR = 0, wpR = -0.5, wyR = -0.5, wrR = 0, aL = 0.3, oL = 0.42, eL = 0.5, iL = 0, wpL = -0.5, wyL = 0.5, wrL = 0 })
		return more and with(P, more) or P
	end
	-- Crossfang Rush: мечи крестом на груди, сжался до дрожи, сорвался. Проехал спиной к цели и замер. Стряхнул клинки, и за спиной раскрылся крест.
	-- e.tip: насколько удар смотрит вниз: летит головой туда и встаёт на ноги к щелчку
	function DANCES.fang(w, e, self)
		local tip = e and e.tip or 0
		local go, open = w + S.FangDash, w + S.FangOpen
		local dive = -tip * 0.85
		return dance({
			chain = "arm", hit = open, from = go + 0.1, tool = "blade", quiet = true, link = true, free = open + 0.27, hold = { 0.02, 99, "cross" },
			hits = { { w + 0.01, 0.05, 0.7 }, { open, 0.08, 1 } }, steps = { { w * 0.3, "L", 0.8 }, { w, "R", 1.8 }, { go + 0.02, "L", 1.5 } }, cam = {},
			slash = { { w - 0.02, 1.35, "R", 0.1, "BFF4FF" }, { w - 0.02, 1.35, "L", 0.1, "BFF4FF" }, { open - 0.05, 0.8, "R", 0.06, TONE.R }, { open - 0.05, 0.8, "L", 0.06, TONE.L } },
			-- копит силу: чем ближе рывок, тем мельче и быстрее дрожь
			flow = function(P, t)
				if t > w * 0.35 and t < w then
					local k = (t - w * 0.35) / (w * 0.65)
					P.z += 0.035 * k * math.sin(t * 150)
					P.lean += 0.02 * k * math.sin(t * 131)
				end
			end,
		}, {
			K(0, stand(self)),
			-- руки ушли назад и сошлись крестом у груди
			H(w * 0.22, "out", { y = -0.1, z = 0.15, lean = -0.12, head = 0.1, tw = 0, lL = 0.3, lR = -0.3, kL = 0.3, sL = 0.16, sR = 0.18, R = { 2.5, 3.4, -1.1, 0.7, -0.9, 0 }, L = { -2.5, 3.4, -1.1, 0.7, 0.9, 0 } }),
			H(w * 0.5, "out", { y = -0.7, z = 0.5, lean = 0.55, head = 0.3, tw = 0.12, lL = 0.95, lR = -0.6, kL = 0.6, kR = 0.5, sL = 0.18, sR = 0.2, R = { -0.35, 2.55, -2.35, 1.0, 0.72, 0 }, L = { 0.35, 2.45, -2.05, 1.0, -0.72, 0 } }),
			H(w - 0.03, "slow", { y = -1.05, z = 1.15, lean = 0.85, head = 0.5, tw = 0.2, lL = 1.35, lR = -0.85, kL = 1.2, kR = 0.95, sL = 0.18, sR = 0.2, flip = dive * 0.2, R = { -0.6, 2.2, -2.2, 1.05, 0.85, 0 }, L = { 0.6, 2.1, -1.9, 1.05, -0.85, 0 } }),
			-- сорвался: тело вытянулось в стрелу, руки разлетелись
			H(w + 0.03, "lin", { y = 0.35, z = -1.0, lean = 1.12, head = 0.75, tw = 0.05, lL = 0.9, lR = -1.25, kL = 0.5, kR = 0.2, fR = -0.6, sL = 0.1, sR = 0.12, flip = dive, R = { 2.3, 2.6, -2.0, 0, -0.8, -1.2 }, L = { -2.3, 2.6, -2.0, 0, 0.8, 1.2 } }),
			H(w + 0.08, "lin", { y = 0.2, z = -0.8, lean = 1.05, head = 0.7, tw = 0, lL = 1.0, lR = -1.25, kL = 0.4, kR = 0.2, fR = -0.5, sL = 0.12, sR = 0.14, flip = dive, R = { 2.8, 2.7, -1.35, 0.02, -1.25, -1.2 }, L = { -2.8, 2.7, -1.35, 0.02, 1.25, 1.2 } }),
			-- приехал: глубокий выпад, спиной к цели, клинки сзади, как крылья. Его ещё тащит вперёд по земле, пока крест не раскрылся
			H(go + 0.08, "lin", { y = -1.0, z = -0.2, lean = 0.85, head = 0.25, tw = -0.25, lL = 1.45, lR = -1.25, kL = 0.6, sL = 0.18, sR = 0.2, flip = dive * 0.25, R = { 2.5, 3.0, 0.95, 0.18, -2.45, -1.2 }, L = { -2.5, 3.0, 0.95, 0.18, 2.45, 1.2 } }),
			H(open - 0.09, "slow", { y = -0.95, z = -1.5, lean = 0.74, head = -0.1, tw = -0.32, lL = 1.24, lR = -1.06, kL = 0.35, sL = 0.18, sR = 0.2, R = { 2.35, 3.15, 1.0, 0.3, -2.5, -1.2 }, L = { -2.35, 3.15, 1.0, 0.3, 2.5, 1.2 } }),
			-- стряхнул клинки: в этот миг раскрывается крест
			H(open - 0.03, "lin", { y = -0.7, z = -1.55, lean = 0.45, head = -0.2, tw = 0, lL = 1.15, lR = -1.0, kL = 0.35, sL = 0.18, sR = 0.2, R = { 2.9, 2.5, -0.9, -0.2, -1.4, -0.4 }, L = { -2.9, 2.5, -0.9, -0.2, 1.4, 0.4 } }),
			H(open + 0.02, "out", { y = -0.5, z = -1.6, lean = 0.3, head = -0.38, tw = 0.1, lL = 1.0, lR = -0.92, kL = 0.3, sL = 0.18, sR = 0.2, R = { 2.35, 1.35, -1.1, -0.75, -0.75, 0 }, L = { -2.35, 1.35, -1.1, -0.75, 0.75, 0 } }),
			H(open + 0.3, "hold", { y = -0.46, z = -1.62, lean = 0.26, head = -0.42, tw = 0.12, lL = 0.95, lR = -0.88, kL = 0.3, sL = 0.18, sR = 0.2, R = { 2.3, 1.3, -1.05, -0.8, -0.72, 0 }, L = { -2.3, 1.3, -1.05, -0.8, 0.72, 0 } }),
			K(open + 0.7, ready(self), "slow"),
		})
	end
	-- Comet Fang: присел до земли, мечи за спиной, взгляд в небо. Взлетел волчком, в небе раскинул руки и ноги звездой, свёл мечи над головой остриями вниз и упал на них.
	-- e.high: на сколько взлетает (считает client/Comet: из кадра и в потолок не вылетает)
	function DANCES.comet(w, e, self)
		local top = e and e.high or 14
		local up, hit = w + S.CometUp, w + S.CometHit
		local fall, boom = hit - S.CometFall, hit + S.CometBoom
		local tau = TAU * 2
		return dance({
			chain = "arm", hit = hit, from = up + 0.2, tool = "blade", quiet = true, link = true, free = boom + 0.36, hold = { 0.02, 99, "cross" }, hits = { { hit, 0.12, 1.7 } }, steps = { { w * 0.3, "R", 0.8 }, { w, "L", 1.8 }, { hit, "R", 2.2 } }, cam = {},
			slash = { { w - 0.02, 1.3, "R", 0.3, "FFE49A" }, { w - 0.02, 1.3, "L", 0.3, TONE.L } },
			flow = function(P, t)
				if t > w * 0.4 and t < w then -- копит силу
					local k = (t - w * 0.4) / (w * 0.6)
					P.z += 0.04 * k * math.sin(t * 150)
				elseif t > up and t < fall then -- висит: чуть плывёт вверх и дрожит перед падением
					P.y += 0.9 * (t - up) / (fall - up) + 0.05 * math.clamp((t - fall + 0.16) / 0.1, 0, 1) * math.sin(t * 140)
				end
			end,
		}, {
			K(0, stand(self)),
			H(w * 0.46, "out", { y = -0.85, z = 0.25, lean = 0.72, head = 0.55, tw = 0.25, lL = 1.25, lR = -0.6, kL = 1.35, kR = 1.15, sL = 0.2, sR = 0.24, R = { 2.45, 1.95, 0.85, -0.1, -2.5, -1.2 }, L = { -2.45, 1.95, 0.85, -0.1, 2.5, 1.2 } }),
			H(w - 0.05, "slow", { y = -1.12, z = 0.35, lean = 0.92, head = 0.8, tw = 0.35, lL = 1.45, lR = -0.7, kL = 1.7, kR = 1.45, sL = 0.22, sR = 0.26, R = { 2.35, 2.15, 1.05, 0.1, -2.6, -1.2 }, L = { -2.35, 2.15, 1.05, 0.1, 2.6, 1.2 } }),
			-- выстрелил вверх: тело в струну, мечи тянутся следом
			H(w + 0.04, "lin", { y = top * 0.16, z = 0, yaw = 0.3, lean = 0.05, head = 0.7, tw = 0.1, lL = 0.1, lR = -0.15, kL = 0.1, kR = 0.2, fL = -0.9, fR = -0.9, sL = 0.05, sR = 0.06, R = { 1.9, 1.3, 0.2, -1.1, -1.2, 0 }, L = { -1.9, 1.3, 0.2, -1.1, 1.2, 0 } }),
			H(w + 0.15, "lin", { y = top * 0.66, z = 0, yaw = tau * 0.56, lean = 0, head = 0.7, tw = 0, lL = 0.25, lR = -0.1, kL = 0.6, kR = 0.2, fL = -0.9, fR = -0.9, sL = 0.05, sR = 0.06, R = { 2.4, 1.7, 0, -0.7, -1.4, 0 }, L = { -2.4, 1.7, 0, -0.7, 1.4, 0 } }),
			-- звезда: руки и ноги врозь, мечи продолжают руки
			H(up + 0.02, "out", { y = top, z = 0, yaw = tau, lean = -0.3, head = 0.35, tw = 0, lL = 0.1, lR = -0.1, kL = 0.15, kR = 0.15, fL = -0.7, fR = -0.7, sL = 0.62, sR = 0.62, R = { 2.75, 4.35, -0.5, 0.75, -1.35, 0 }, L = { -2.75, 4.35, -0.5, 0.75, 1.35, 0 } }),
			H(up + 0.22, "slow", { y = top, z = 0, yaw = tau, lean = -0.36, head = 0.4, tw = 0, lL = 0.12, lR = -0.12, kL = 0.18, kR = 0.18, fL = -0.7, fR = -0.7, sL = 0.66, sR = 0.66, R = { 2.7, 4.5, -0.45, 0.85, -1.3, 0 }, L = { -2.7, 4.5, -0.45, 0.85, 1.3, 0 } }),
			-- свёл мечи над головой остриями вниз, поджал ноги
			H(fall - 0.1, "slow", { y = top, z = 0, yaw = tau, lean = 0.12, head = -0.2, tw = 0, lL = 1.25, lR = 0.85, kL = 1.7, kR = 1.9, fL = -0.5, fR = -0.5, sL = 0.14, sR = 0.14, R = { 0.55, 4.75, -1.25, -1.25, 0.1, 0 }, L = { -0.55, 4.75, -1.25, -1.25, -0.1, 0 } }),
			H(fall, "hold", { y = top, z = 0, yaw = tau, lean = 0.16, head = -0.25, tw = 0, lL = 1.3, lR = 0.9, kL = 1.75, kR = 1.95, fL = -0.5, fR = -0.5, sL = 0.14, sR = 0.14, R = { 0.5, 4.85, -1.2, -1.35, 0.1, 0 }, L = { -0.5, 4.85, -1.2, -1.35, -0.1, 0 } }),
			H(hit - 0.02, "snap", { y = top * 0.06, z = 0, yaw = tau, lean = 0.25, head = -0.2, tw = 0, lL = 1.2, lR = 0.4, kL = 1.6, kR = 1.7, fL = -0.4, fR = -0.4, sL = 0.16, sR = 0.16, R = { 0.5, 4.2, -1.7, -1.4, 0.05, 0 }, L = { -0.5, 4.2, -1.7, -1.4, -0.05, 0 } }),
			-- воткнул оба меча в землю, на колене
			H(hit + 0.03, "lin", { y = -1.15, z = 0, yaw = tau, lean = 0.95, head = 0.15, tw = 0, lL = 1.5, lR = -0.95, kL = 1.55, kR = 1.7, sL = 0.24, sR = 0.26, R = { 0.6, 1.75, -1.9, -1.35, 0.05, 0 }, L = { -0.6, 1.75, -1.9, -1.35, -0.05, 0 } }),
			H(boom, "hold", { y = -1.2, z = 0, yaw = tau, lean = 1.0, head = 0.1, tw = 0, lL = 1.52, lR = -0.95, kL = 1.6, kR = 1.72, sL = 0.24, sR = 0.26, R = { 0.6, 1.65, -1.9, -1.38, 0.05, 0 }, L = { -0.6, 1.65, -1.9, -1.38, -0.05, 0 } }),
			-- взрыв откинул голову: смотрит вперёд, мечи всё ещё в земле
			H(boom + 0.34, "slow", { y = -1.1, z = 0.05, yaw = tau, lean = 0.78, head = 0.5, tw = 0, lL = 1.45, lR = -0.9, kL = 1.5, kR = 1.6, sL = 0.24, sR = 0.26, R = { 0.65, 1.8, -1.85, -1.3, 0.05, 0 }, L = { -0.65, 1.8, -1.85, -1.3, -0.05, 0 } }),
			K(boom + 0.8, ready(self, { yaw = tau }), "slow"),
		})
	end
	-- Wyrmspire: присел с мечами у самой земли, взмыл волчком и поднял ветер за клинками. Держит смерч над головой, мечи ходят по кругу, как у дирижёра.
	-- Дракон заревел: сжался и занёс оба меча. Рубанул вниз, и дракон падает вместе с клинками
	function DANCES.wyrm(w, _, self)
		local roar, hit = w + S.WyrmRoar, w + S.WyrmBite
		local up = { y = 0.1, yaw = -TAU, lean = -0.22, head = 0.45, tw = 0.1, lL = 0.35, lR = -0.3, kL = 0.15, sL = 0.16, sR = 0.2 }
		return dance({
			chain = "arm", hit = hit, from = w, tool = "blade", quiet = true, link = true, free = hit + 0.4, hold = { 0.02, 99, "cross" }, hits = { { w, 0.05, 0.9 }, { hit, 0.1, 1.5 } }, steps = { { w * 0.4, "R", 0.9 }, { w - 0.04, "L", 1.5 }, { w + 0.4, "R", 1.2 }, { hit, "L", 2 } }, cam = {},
			slash = { { w - 0.2, 1.5, "R", 0.24, "C9F7CF" }, { w - 0.2, 1.5, "L", 0.24, TONE.M }, { hit - 0.06, 1.5, "R", 0.1, TONE.R }, { hit - 0.06, 1.5, "L", 0.1, TONE.M } },
			-- руки мешают ветер: круги над головой, корпус ходит следом
			flow = function(P, t)
				local k = math.clamp((t - w - 0.35) / 0.2, 0, 1) * math.clamp((roar - t) / 0.2, 0, 1)
				local a = t * 11
				P.aR += 0.2 * k * math.sin(a)
				P.oR += 0.22 * k * math.cos(a)
				P.aL += 0.2 * k * math.sin(a + 2.4)
				P.oL += 0.22 * k * math.cos(a + 2.4)
				P.roll += 0.05 * k * math.sin(a)
				P.tw += 0.16 * k * math.cos(a)
			end,
		}, {
			K(0, stand(self)),
			-- почти сел, оба клинка лежат позади справа у земли
			H(w * 0.5, "out", { y = -0.95, z = 0.2, yaw = 0.35, lean = 0.75, head = 0.35, tw = -1.0, lL = 1.25, lR = -0.55, kL = 1.4, kR = 1.1, sL = 0.22, sR = 0.26, R = { 2.4, 1.55, 0.8, -0.1, -2.5, -1.3 }, L = { 0.7, 1.45, -2.4, -0.1, -1.6, -1.3 } }),
			H(w * 0.66, "slow", { y = -1.0, z = 0.2, yaw = 0.5, lean = 0.8, head = 0.35, tw = -1.1, lL = 1.28, lR = -0.55, kL = 1.45, kR = 1.15, sL = 0.22, sR = 0.26, R = { 2.35, 1.5, 0.9, -0.1, -2.6, -1.3 }, L = { 0.75, 1.4, -2.4, -0.1, -1.65, -1.3 } }),
			-- взмыл с полным оборотом: клинки идут по спирали от земли к небу
			H(w * 0.83, "lin", { y = -0.25, z = 0, yaw = -PI * 0.7, lean = 0.2, head = 0.2, tw = 0.2, lL = 0.6, lR = -0.2, kL = 0.8, kR = 0.4, sL = 0.12, sR = 0.14, R = { 2.8, 2.6, -1.0, 0.1, -1.4, 1.5 }, L = { -2.6, 2.5, -1.4, 0.1, 1.2, 1.5 } }),
			H(w, "lin", { y = 1.9, z = 0, yaw = -PI * 1.6, lean = -0.12, head = 0.4, tw = 0.5, lL = 0.75, lR = -0.35, kL = 1.4, kR = 0.5, fR = -0.7, sL = 0.1, sR = 0.12, R = { 2.0, 4.7, -1.1, 1.0, -0.7, 1.3 }, L = { -1.8, 4.6, -1.3, 1.0, 0.7, 1.3 } }),
			H(w + 0.16, "out", { y = 3.6, z = 0, yaw = -TAU, lean = -0.3, head = 0.55, tw = 0.2, lL = 0.85, lR = -0.45, kL = 1.55, kR = 0.6, fR = -0.8, sL = 0.12, sR = 0.14, R = { 1.75, 5.0, -0.7, 1.5, -0.4, 1.2 }, L = { -1.75, 5.0, -0.7, 1.5, 0.4, 1.2 } }),
			H(w + 0.46, "slow", with(up, { y = -0.55, lL = 0.6, lR = -0.5, kL = 0.5, R = { 1.9, 4.75, -0.8, 1.2, -0.5, 1 }, L = { -1.9, 4.75, -0.8, 1.2, 0.5, 1 } })),
			H(w + 0.76, "slow", with(up, { R = { 1.95, 4.8, -0.9, 1.15, -0.45, 1 }, L = { -1.95, 4.8, -0.9, 1.15, 0.45, 1 } })),
			-- сжался под занесёнными мечами
			H(roar + 0.12, "slow", { y = -0.35, z = 0.35, yaw = -TAU, lean = -0.34, head = 0.6, tw = 0.1, lL = 0.7, lR = -0.45, kL = 0.7, kR = 0.4, sL = 0.18, sR = 0.2, R = { 0.95, 5.0, 0.35, 2.35, -0.15, 0 }, L = { -0.95, 5.0, 0.35, 2.35, 0.15, 0 } }),
			H(hit - 0.24, "out", { y = 3.3, z = 0.2, yaw = -TAU, lean = -0.48, head = 0.5, tw = 0, lL = 0.75, lR = -0.6, kL = 1.5, kR = 1.2, sL = 0.14, sR = 0.14, R = { 0.85, 5.05, 0.5, 2.6, -0.1, 0 }, L = { -0.85, 5.05, 0.5, 2.6, 0.1, 0 } }),
			H(hit - 0.07, "hold", { y = 3.6, z = 0.15, yaw = -TAU, lean = -0.52, head = 0.5, tw = 0, lL = 0.78, lR = -0.62, kL = 1.55, kR = 1.25, sL = 0.14, sR = 0.14, R = { 0.85, 5.05, 0.55, 2.7, -0.1, 0 }, L = { -0.85, 5.05, 0.55, 2.7, 0.1, 0 } }),
			H(hit, "lin", { y = -0.7, z = -1.0, yaw = -TAU, lean = 0.85, head = 0.35, tw = 0, lL = 1.1, lR = -0.85, kL = 0.6, sL = 0.22, sR = 0.24, R = { 0.8, 2.0, -2.4, -0.1, 0.05, 0 }, L = { -0.8, 2.0, -2.4, -0.1, -0.05, 0 } }),
			H(hit + 0.07, "out", { y = -1.1, z = -1.2, yaw = -TAU, lean = 1.08, head = 0.55, tw = 0, lL = 1.25, lR = -0.95, kL = 0.85, sL = 0.22, sR = 0.24, R = { 1.05, 1.2, -1.95, -0.5, -0.15, 0 }, L = { -1.05, 1.2, -1.95, -0.5, 0.15, 0 } }),
			H(hit + 0.42, "hold", { y = -1.12, z = -1.22, yaw = -TAU, lean = 1.09, head = 0.6, tw = 0, lL = 1.26, lR = -0.95, kL = 0.87, sL = 0.22, sR = 0.24, R = { 1.07, 1.18, -1.92, -0.52, -0.17, 0 }, L = { -1.07, 1.18, -1.92, -0.52, 0.17, 0 } }),
			K(hit + 0.9, ready(self, { yaw = -TAU }), "slow"),
		})
	end
	-- Ninefold Wrath: сжался, дрожит, вспыхнул и взлетел: его сила встаёт над ним духом с шестью руками. Дальше рубит сам Tazo: срывается к цели и восемь раз проносится сквозь неё,
	-- каждый раз с нового края (куда именно, ставит warp в Ninefold), крутится волчком, на каждом разрезе своя поза. Сальто назад, завис с мечами над головой, и всем весом вниз.
	-- Дух только повторяет за ним
	function DANCES.nine(w, e, self)
		local last = w + S.NineLast
		local dip = 0.2 * math.max(0, e and e.tip or 0)
		local spin = -TAU * 2 -- сколько он накрутил за восемь разрезов
		local keys = {
			K(0, stand(self)),
			-- сжался: мечи скрещены перед лицом, голова вниз
			H(w * 0.3, "out", { y = -0.7, z = 0.1, lean = 0.5, head = -0.35, tw = 0, lL = 0.5, lR = -0.35, kL = 0.5, kR = 0.4, sL = 0.24, sR = 0.26, R = { -0.3, 2.7, -2.2, 1.1, 0.6, 0 }, L = { 0.3, 2.6, -1.95, 1.1, -0.6, 0 } }),
			H(w * 0.62, "slow", { y = -1.0, z = 0.1, lean = 0.62, head = -0.45, tw = 0, lL = 0.55, lR = -0.38, kL = 0.62, kR = 0.5, sL = 0.26, sR = 0.28, R = { -0.45, 2.5, -2.1, 1.1, 0.75, 0 }, L = { 0.45, 2.4, -1.85, 1.1, -0.75, 0 } }),
			-- рывком раскрылся: грудь вперёд, руки в стороны, ноги оторвались от земли
			H(w * 0.76, "out", { y = 1.9, z = 0, lean = -0.32, head = 0.5, tw = 0, lL = 0.2, lR = -0.2, kL = 0.35, kR = 0.5, fL = -0.6, fR = -0.7, sL = 0.16, sR = 0.18, R = { 2.9, 2.6, -0.9, -0.2, -1.2, -0.6 }, L = { -2.9, 2.6, -0.9, -0.2, 1.2, 0.6 } }),
			-- подобрался перед броском: правый меч за плечом, левый вытянут к цели
			H(w - 0.13, "slow", { y = 2.5, z = 0.35, yaw = 0.5, lean = -0.12, head = 0.2, tw = -0.6, lL = 1.1, lR = -0.45, kL = 1.5, kR = 0.9, fL = -0.5, fR = -0.7, sL = 0.14, sR = 0.16, R = { 2.5, 3.9, 0.7, 1.7, -0.8, 0 }, L = { -1.0, 2.8, -2.3, 0.2, 0.2, 0.6 } }),
		}
		-- четыре позы по кругу: рубит справа, снизу вверх с разворота, ножницами, сверху в падении
		local CUT = {
			{ y = 2.2, lean = 0.45, tw = -0.5, roll = 0.25, lL = 0.9, lR = -0.7, kL = 0.5, kR = 1.1, R = { -0.6, 2.2, -2.3, -0.3, 0.9, 0.7 }, L = { -2.6, 3.3, -0.9, 0.3, 1.3, 0.7 } },
			{ y = 2.4, lean = 0.05, tw = 0.5, roll = -0.3, lL = -0.3, lR = 1.0, kL = 1.2, kR = 1.3, R = { 2.4, 4.2, -1.3, 0.8, -0.9, 0.7 }, L = { 0.6, 2.2, -2.3, -0.3, -0.9, 0.7 } },
			{ y = 2.2, lean = 0.55, tw = 0.0, roll = 0.35, lL = 1.1, lR = -0.9, kL = 0.3, kR = 0.4, R = { 2.8, 2.3, -1.0, -0.2, -1.3, 0.4 }, L = { -2.8, 2.7, -1.0, -0.1, 1.3, -0.4 } },
			{ y = 2.4, lean = 0.3, tw = -0.45, roll = -0.2, lL = 0.5, lR = 0.7, kL = 1.5, kR = 1.2, R = { 0.5, 2.4, -2.5, 0, 0.1, 0 }, L = { -2.3, 4.1, -1.3, 0.8, 0.9, 0.7 } },
		}
		for k = 1, 8 do
			local P = with(CUT[(k - 1) % 4 + 1], { z = -0.3, yaw = spin * k / 8, head = 0.15, fL = -0.6, fR = -0.6, sL = 0.16, sR = 0.16 })
			P.lean += dip
			table.insert(keys, H(w + S.nineAt(k), "lin", P))
		end
		for _, k in {
			-- сальто назад на своё место, все девять мечей сошлись над головой. Тишина
			H(w + S.nineAt(8) + 0.12, "lin", { y = 3.0, z = 0.2, yaw = spin, flip = PI, lean = 0.35, head = 0.1, tw = 0, lL = 1.7, lR = 1.6, kL = 2.0, kR = 2.0, fL = -0.5, fR = -0.5, sL = 0.1, sR = 0.1, R = { 1.6, 3.4, -1.7, 0.8, -0.5, 0 }, L = { -1.6, 3.4, -1.7, 0.8, 0.5, 0 } }),
			H(w + S.nineAt(8) + 0.26, "out", { y = 3.8, z = 0.35, yaw = spin, flip = TAU, roll = -0.16, lean = -0.38, head = 0.5, tw = 0, lL = 0.45, lR = -0.4, kL = 1.0, kR = 0.9, fL = -0.6, fR = -0.7, sL = 0.12, sR = 0.14, R = { 0.6, 5.1, 0.2, 2.2, 0, 0 }, L = { -0.6, 5.1, 0.2, 2.2, 0, 0 } }),
			H(last - 0.07, "slow", { y = 4.5, z = 0.6, yaw = spin, flip = TAU, roll = -0.24, lean = -0.6, head = 0.55, tw = 0, lL = 0.65, lR = -0.6, kL = 1.4, kR = 1.2, fL = -0.6, fR = -0.7, sL = 0.12, sR = 0.14, R = { 0.55, 5.1, 0.5, 2.6, 0, 0 }, L = { -0.55, 5.1, 0.5, 2.6, 0, 0 } }),
			H(last, "lin", { y = -0.7, z = -1.9, yaw = spin, flip = TAU, roll = 0.12, lean = 0.85 + dip, head = 0.3, tw = 0, lL = 1.15, lR = -0.95, kL = 0.4, sL = 0.22, sR = 0.24, R = { 0.5, 2.0, -2.5, -0.1, 0.05, 0 }, L = { -0.5, 2.0, -2.5, -0.1, -0.05, 0 } }),
			H(last + 0.07, "out", { y = -1.1, z = -2.3, yaw = spin, flip = TAU, roll = 0.1, lean = 1.08 + dip, head = 0.55, tw = -0.1, lL = 1.3, lR = -1.05, kL = 0.6, sL = 0.22, sR = 0.24, R = { 0.95, 1.25, -1.9, -0.55, -0.1, 0 }, L = { -0.95, 1.25, -1.9, -0.55, 0.1, 0 } }),
			H(last + 0.5, "hold", { y = -1.12, z = -2.33, yaw = spin, flip = TAU, roll = 0.1, lean = 1.1 + dip, head = 0.6, tw = -0.1, lL = 1.31, lR = -1.06, kL = 0.62, sL = 0.22, sR = 0.24, R = { 0.97, 1.22, -1.86, -0.57, -0.12, 0 }, L = { -0.97, 1.22, -1.86, -0.57, 0.12, 0 } }),
			K(last + 1.0, ready(self, { yaw = spin, flip = TAU }), "slow"),
		} do
			table.insert(keys, k)
		end
		return dance({
			chain = "arm", hit = last, from = w + S.nineAt(8) + 0.3, tool = "blade", quiet = true, link = true, free = last + 0.48, hold = { 0.02, 99, "cross" }, hits = { { w * 0.76, 0.08, 1 }, { last, 0.12, 1.8 } }, steps = { { w * 0.25, "R", 0.8 }, { last, "L", 2.2 } }, cam = {},
			slash = { { w - 0.12, 1.2, "R", 0.12, "D9A6FF" }, { last - 0.06, 1.7, "R", 0.1, "D9A6FF" }, { last - 0.06, 1.7, "L", 0.1, TONE.L } },
			flow = function(P, t)
				if t > w * 0.25 and t < w * 0.74 then
					local k = (t / w - 0.25) / 0.49
					P.z += 0.05 * k * math.sin(t * 140)
					P.roll += 0.02 * k * math.sin(t * 117)
				end
			end,
		}, keys)
	end

	---------------------------------------------------------------------------
	-- SKARN (Rare): театральный фехтовальщик. Поклон, длинный выпад, застыл, крутанул клинок, тронул цилиндр
	-- tip: насколько удар смотрит вниз (рад): тело ложится головой вперёд на линию пике и встаёт на ноги к щелчку
	function DANCES.lunge(w, tip, self)
		tip = tip or 0
		local far = { y = -0.6, z = -1.5, lean = 0.62, tw = 0.8, head = 0.3, aR = 1.75, oR = -0.18, eR = 0, xR = 0.45, wpR = 0.02, wyR = 0, aL = -0.85, oL = 0.8, eL = 0.05, wpL = 0.35, wyL = 2.7, lL = -1.05, lR = 1.2 * (1 - 0.5 * math.min(1, math.abs(tip))), sL = 0.12, sR = 0.06, flip = -tip * 0.85 }
		-- клинок и трость сошлись перед грудью, голова опущена: видно только поля цилиндра
		local sheath = { y = -0.06, z = -0.9, lean = 0.1, head = -0.3, tw = 0.1, aR = 0.95, oR = 0.1, eR = 1.3, iR = 0.5, wpR = 0, wyR = 1.45, aL = 0.95, oL = 0.1, eL = 1.3, iL = 0.5, wpL = 0, wyL = 1.5, lL = -0.1, lR = 0.18, sL = 0.1, sR = 0.12 }
		return dance({
			-- щелчок ножен ровно через 0.3 после рывка: в этот миг линия бьётся (LATE в SkillShapes)
			chain = "arm", hit = w, tool = "blade", free = w + 0.55, hold = { 0.03, w + 0.3, "draw" }, hits = { { w, 0.12, 0.7 }, { w + 0.3, 0.06, 0.5 } }, steps = { { w - 0.02, "R", 1 } }, cam = { { w, 3 } },
			smear = { { w - 0.05, w + 0.07, "blade", "FFFFFF", "7FD8FF" } },
		}, {
			K(0, stand(self)),
			-- короткий поклон, клинок отведён
			K(w * 0.5, { y = -0.12, z = 0.3, lean = 0.45, tw = -0.45, head = -0.25, aR = 0.3, oR = 0.45, eR = 1.9, wpR = 0.1, wyR = 0.1, aL = 0.7, oL = 0.05, eL = 1.6, iL = 0.5, wpL = 0.4, wyL = -0.8, lL = -0.25, lR = 0.3, sL = 0.12, sR = 0.12 }, "slow"),
			K(w - 0.1, { y = -0.5, z = 0.6, lean = -0.08, tw = -1.0, head = 0.12, aR = 0.95, oR = 0.45, eR = 2.25, wpR = 0.04, wyR = 0.05, aL = 1.35, oL = -0.1, eL = 0.25, wpL = 0.1, wyL = 0.2, lL = -0.7, kL = 0.45, lR = 0.42, sL = 0.16, sR = 0.12, flip = -tip * 0.15 }, "slow"),
			K(w, far, "snap"),
			K(w + 0.1, with(far, { xR = 0.35, tw = 0.84 }), "hold"),
			K(w + 0.24, with(sheath, { flip = -tip * 0.2, aR = 1.15, oR = 0.35, eR = 0.95, wyR = 1.2 }), "slow"),
			K(w + 0.3, sheath, "snap"),
			-- линия рушится за спиной, а он не оборачивается: пальцы к полям цилиндра
			K(w + 0.44, with(sheath, { head = -0.34 }), "hold"),
			K(w + 0.75, stand(self, { lean = 0.12, head = -0.2, tw = 0.25, aL = 1.95, oL = 0.05, eL = 2.0, iL = 0.5 }), "slow"),
			K(w + 1.05, stand(self, { lean = 0.14, head = -0.22, tw = 0.25, aL = 1.97, oL = 0.05, eL = 2.0, iL = 0.5 }), "hold"),
			K(w + 1.45, stand(self), "slow"),
		})
	end
	-- Glacier Spikes: клинок к небу, пируэт в прыжке, остриём в землю с колена, трость отставлена, как крыло
	function DANCES.spikes(w, _, self)
		local down = { y = -0.6, yaw = TAU, lean = 0.72, tw = 0.3, head = 0.2, aR = 1.15, oR = 0.05, eR = 0.1, wpR = -1.4, wyR = 0, aL = -0.6, oL = 1.45, eL = 0.05, wpL = 0.6, wyL = 1.9, lL = -0.95, kL = 0.9, lR = 1.15, kR = 0.3, sL = 0.16, sR = 0.14 }
		return dance({
			chain = "arm", hit = w, tool = "blade", free = w + 0.62, hold = { 0.04, w + 0.98, "draw" }, hits = { { w, 0.12, 1.2 } }, steps = { { w * 0.45, "L", 0.7 }, { w, "R", 1.6 } }, cam = { { w, 4 } },
			smear = { { w - 0.06, w + 0.05, "blade", "FFFFFF", "7FD8FF" } },
		}, {
			K(0, stand(self)),
			K(w * 0.42, { y = -0.4, lean = 0.1, tw = -0.75, head = 0.3, aR = 2.6, oR = 0.25, eR = 0.5, wpR = 1.45, aL = 0.9, oL = -0.2, eL = 0.9, wpL = 0.1, wyL = -1.2, lL = 0.45, lR = -0.35, kR = 0.4, sL = 0.14, sR = 0.16 }, "slow"),
			K(w - 0.12, { y = 1.35, yaw = PI * 1.35, lean = -0.3, tw = -0.6, head = 0.2, aR = 3.0, oR = 0.1, eR = 0.35, wpR = 1.3, aL = 1.3, oL = 1.2, eL = 0.3, wpL = 0.2, wyL = 1.3, lL = -0.25, kL = 1.0, lR = 0.9, kR = 1.6, sL = 0.08, sR = 0.08 }, "slow"),
			K(w, down, "snap"),
			K(w + 0.12, with(down, { lean = 0.76 }), "hold"),
			K(w + 0.55, with(down, { lean = 0.62, head = 0.5 }), "hold"),
			K(w + 0.95, { y = -0.05, yaw = TAU, lean = 0.05, head = -0.12, aR = 0.95, oR = 0.1, eR = 1.3, iR = 0.5, wpR = 0, wyR = 1.45, aL = 0.95, oL = 0.1, eL = 1.3, iL = 0.5, wpL = 0, wyL = 1.5, lL = -0.05, lR = 0.15, sL = 0.1, sR = 0.12 }, "slow"),
			K(w + 1.3, stand(self, { yaw = TAU }), "slow"),
		})
	end
	-- Lantern Wail: рок-певец. Прогнулся назад до предела, рёбра раскрыты, и на каждую волну крика корпус хлещет вперёд. Последняя: на коленях
	function DANCES.wail(w, _, self)
		local bend = { y = -0.1, lean = -0.62, tw = -0.6, head = 0.6, aL = 2.5, oL = 0.4, eL = 0.3, aR = -0.2, oR = 1.25, eR = 0.2, wpR = -0.4, wyR = -1.3, lL = 0.55, lR = -0.15, kR = 0.75, sL = 0.2, sR = 0.24 }
		local keys = {
			K(0, stand(self)),
			K(w * 0.35, { y = -0.3, lean = 0.55, tw = 0.35, head = -0.4, aL = 0.45, oL = 0.1, eL = 1.2, aR = 0.5, oR = 0.15, eR = 1.2, wpR = -1.2, lL = 0.3, lR = -0.25, sL = 0.16, sR = 0.16 }, "slow"),
			K(w * 0.8, with(bend, { lean = -0.5, head = 0.45, tw = -0.5 }), "slow"),
			K(w + 0.11, bend, "slow"),
		}
		for i, t in { 0.2, 0.55, 0.9 } do
			local side = i % 2 == 0 and -1 or 1
			local last = i == 3
			local out = { y = last and -0.6 or -0.3, z = -0.3 * i, lean = last and 0.55 or 0.42, tw = side * 0.42, head = 0.5, aL = 1.9, oL = 0.35 + 0.3 * i, eL = 0.05, aR = 0.5, oR = 1.35, eR = 0.05, wpR = 0.1, wyR = -1.3,
				lL = last and 0.9 or 0.75 * side, lR = last and -0.5 or -0.6 * side, kL = last and 1.9 or 0, kR = last and 1.7 or 0, sL = 0.2, sR = 0.22 }
			table.insert(keys, K(w + t, out, "snap"))
			table.insert(keys, K(w + t + (last and 0.16 or 0.08), with(out, { lean = out.lean + 0.04 }), "hold"))
			if not last then
				table.insert(keys, K(w + t + 0.27, with(bend, { tw = -side * 0.35, z = -0.3 * i, lean = -0.45 }), "slow"))
			end
		end
		for _, k in {
			K(w + 1.4, { y = -0.05, z = -0.4, lean = 0.05, head = 0, tw = 0, aL = 0.8, oL = 0.25, eL = 0.8, aR = 0.3, oR = 0.35, eR = 0.6, wpR = -1.4, wyR = -0.2, sL = 0.12, sR = 0.13, lR = 0.1 }, "slow"),
			-- поклон публике
			K(w + 1.7, { y = -0.08, lean = 0.55, head = -0.3, aL = 0.75, oL = 0.0, eL = 1.7, iL = 0.7, aR = -0.3, oR = 0.75, eR = 0.3, wpR = -0.8, wyR = -1.2, sL = 0.1, sR = 0.12, lR = 0.15, lL = -0.2 }, "slow"),
			K(w + 2.2, stand(self), "slow"),
		} do
			table.insert(keys, k)
		end
		return dance({ chain = "arm", hit = w + 0.2, tool = "head", hold = { 0.08, w + 1.45, "wail" }, free = w + 1.15, hits = { { w + 0.2, 0.08, 0.7 }, { w + 0.55, 0.08, 0.9 }, { w + 0.9, 0.16, 1.4 } }, steps = { { w + 0.2, "L", 0.8 }, { w + 0.55, "R", 1 }, { w + 0.9, "L", 1.6 } }, cam = { { w + 0.2, 2 }, { w + 0.55, 3 }, { w + 0.9, 4 } } }, keys)
	end

	---------------------------------------------------------------------------
	-- TILDA (Rare): танец с посохом. Лёгкие шаги, посох ходит вокруг кисти и спины, она дирижирует тучами
	-- Bubble Barrage: закрутила посох за спиной, выпад с разворотом бёдер и ведёт концом дугу, в конце точка: посох вперёд, бедро в сторону
	function DANCES.bubbles(w, _, self)
		local e = w + S.BubbleSpread
		local go = { y = -0.3, z = -0.35, lean = 0.22, tw = 0.5, head = 0.05, aR = 1.65, oR = -0.3, eR = 0.02, wpR = 0.1, wyR = 0.6, aL = -0.6, oL = 1.0, eL = 0.4, lL = 0.75, lR = -0.6, sL = 0.14, sR = 0.2 }
		return dance({
			chain = "arm", hit = w, tool = "fistR", free = w + 0.8, spin = { 0.02, w - 0.03, 2, V(0, 0, -1) }, hits = { { w, 0.07, 0.6 }, { e + 0.05, 0.1, 0.6 } }, steps = { { w * 0.5, "R", 0.4 }, { w - 0.02, "L", 0.8 }, { e + 0.05, "R", 0.8 } }, cam = { { w, 2 } },
		}, {
			K(0, stand(self)),
			K(w * 0.55, { y = -0.15, z = 0.2, lean = -0.12, tw = -0.65, head = 0.1, aR = 0.6, oR = 0.95, eR = 0.7, wpR = 1.2, wyR = -0.6, aL = 1.2, oL = 0.3, eL = 0.7, lL = 0.4, lR = -0.25, kR = 0.4, sL = 0.12, sR = 0.16 }, "slow"),
			K(w - 0.07, { y = -0.22, z = 0.28, lean = -0.18, tw = -0.8, head = 0.12, aR = 0.5, oR = 1.1, eR = 0.8, wpR = 1.1, wyR = -0.9, aL = 1.35, oL = 0.3, eL = 0.6, lL = 0.45, lR = -0.25, kR = 0.5, sL = 0.12, sR = 0.16 }, "slow"),
			K(w, go, "snap"),
			K(w + 0.08, with(go, { tw = 0.52 }), "hold"),
			K(w + 0.42, { y = -0.12, z = -0.35, lean = 0.1, tw = 0.0, head = 0.05, aR = 1.7, oR = 0.1, eR = 0.05, wpR = 0.12, wyR = 0.0, aL = 0.3, oL = 1.35, eL = 0.3, lL = 0.15, lR = 0.1, kR = 0.5, sL = 0.1, sR = 0.2 }),
			K(e - 0.02, { y = 0.1, z = -0.3, yaw = -0.35, lean = 0, tw = -0.5, head = 0.05, aR = 1.6, oR = 0.45, eR = 0.3, wpR = 0.3, wyR = -0.6, aL = 0.9, oL = 1.3, eL = 0.4, lL = 0.0, lR = 0.55, kR = 1.2, sL = 0.05, sR = 0.2 }),
			K(e + 0.05, { y = -0.3, z = -0.5, lean = 0.1, tw = 0.55, roll = -0.1, head = 0.05, aR = 1.6, oR = -0.1, eR = 0, wpR = 0.05, wyR = 0.0, aL = -0.3, oL = 0.85, eL = 1.7, iL = 1.0, lL = -0.35, lR = 0.6, sL = 0.3, sR = 0.16 }, "snap"),
			K(e + 0.2, { y = -0.3, z = -0.5, lean = 0.1, tw = 0.57, roll = -0.11, head = 0.05, aR = 1.6, oR = -0.1, eR = 0, wpR = 0.05, wyR = 0.0, aL = -0.3, oL = 0.85, eL = 1.75, iL = 1.0, lL = -0.35, lR = 0.62, sL = 0.3, sR = 0.16 }, "hold"),
			K(e + 0.65, stand(self), "slow"),
		})
	end
	-- Grumble Cloud: пируэт на носке с посохом к небу, резко указала на цель и дирижирует: каждая молния это взмах с другой стороны
	function DANCES.cloud(w, _, self)
		local n, step = 8, S.BoltStep
		local last = w + S.BoltFirst + (n - 1) * step
		local sky = { y = 0.16, lean = -0.3, tw = -0.55, head = 0.5, aR = 3.0, oR = 0.1, eR = 0.02, wpR = 1.6, aL = 0.6, oL = 1.3, eL = 0.3, lL = 0.05, lR = 0.5, kR = 1.5, sL = 0.04, sR = 0.16 }
		local keys = {
			K(0, stand(self)),
			K(w * 0.4, { y = -0.35, yaw = -0.5, lean = 0.25, tw = -0.6, head = -0.05, aR = 1.8, oR = 0.35, eR = 0.8, wpR = 1.3, wyR = -0.4, aL = 0.9, oL = 0.2, eL = 0.9, lL = 0.35, lR = -0.3, kL = 0.3, sL = 0.14, sR = 0.18 }, "slow"),
			K(w - 0.02, with(sky, { yaw = TAU }), "slow"),
			K(w + 0.075, with(sky, { yaw = TAU, lean = -0.34, tw = -0.62 }), "hold"),
		}
		for i = 0, n - 1 do
			local t = w + S.BoltFirst + i * step
			local side = i % 2 == 0 and 1 or -1
			local big = i == n - 1
			local down = { y = big and -0.5 or -0.26, yaw = TAU, z = -0.25, lean = big and 0.42 or 0.24, tw = side * (big and 0.6 or 0.36), head = 0.05, aR = 1.55, oR = side > 0 and -0.2 or 0.35, eR = 0.02, wpR = 0.02, wyR = side * 0.35, aL = 0.4, oL = 1.0 + 0.2 * side, eL = 0.4,
				lL = 0.55, lR = -0.5, sL = 0.15, sR = 0.2 }
			table.insert(keys, K(t, down, "snap"))
			table.insert(keys, K(t + (big and 0.14 or 0.08), with(down, { lean = down.lean + 0.03 }), "hold"))
			if not big then
				table.insert(keys, K(t + step - 0.05, with(down, { y = -0.08, lean = -0.05, tw = side * 0.5, aR = 2.35, oR = side > 0 and -0.35 or 0.7, eR = 0.45, wpR = 1.0, wyR = side * 0.7, aL = 0.9 }), "slow"))
			end
		end
		table.insert(keys, K(last + 0.7, stand(self, { yaw = TAU }), "slow"))
		return dance({ chain = "arm", hit = w + S.BoltFirst, tool = "fistR", free = last + 0.15, hits = { { w + S.BoltFirst, 0.06, 0.5 }, { last, 0.14, 1.1 } }, steps = { { w * 0.4, "R", 0.4 }, { w + S.BoltFirst, "L", 0.8 }, { last, "L", 1.3 } }, cam = { { w + S.BoltFirst, 2 }, { last, 4 } } }, keys)
	end
	-- Skyfall Suds: посох колесом над головой, прыжок с полным оборотом, удар концом в землю
	function DANCES.skyfall(w, _, self)
		local down = { y = -0.6, yaw = -TAU, z = -0.3, lean = 0.6, head = 0.25, tw = 0.35, aR = 1.3, oR = 0.05, eR = 0.1, wpR = -1.25, aL = -0.9, oL = 1.2, eL = 0.2, lL = 1.1, kL = 0.2, lR = -0.9, sL = 0.18, sR = 0.24 }
		return dance({
			chain = "arm", hit = w + 0.05, tool = "fistR", free = w + 0.62, spin = { 0.04, w * 0.72, 3, V(0, 1, 0) }, hits = { { w + 0.05, 0.12, 1.2 } }, steps = { { w * 0.6, "L", 0.7 }, { w + 0.05, "L", 1.7 } }, cam = { { w + 0.05, 4 } },
			smear = { { w - 0.05, w + 0.1, "blade", "E8FBFF", "55B8F0" } },
		}, {
			K(0, stand(self)),
			K(w * 0.22, { y = -0.15, lean = -0.05, head = 0.25, tw = 0.3, aR = 2.8, oR = 0.1, eR = 0.35, wpR = 0.06, aL = 1.0, oL = 1.0, eL = 0.5, lL = 0.2, lR = -0.2, sL = 0.18, sR = 0.18 }, "slow"),
			K(w * 0.6, { y = -0.45, lean = 0.15, head = 0.3, tw = -0.6, aR = 2.9, oR = 0.1, eR = 0.45, wpR = 0.05, aL = -0.5, oL = 0.9, eL = 0.5, lL = 0.5, lR = -0.4, kL = 0.4, sL = 0.18, sR = 0.2 }, "slow"),
			K(w - 0.06, { y = 2.0, yaw = -PI * 1.4, lean = -0.4, head = 0.2, tw = -0.7, aR = 3.0, oR = 0.05, eR = 0.7, wpR = 0.9, aL = 1.7, oL = 0.9, eL = 0.4, lL = 0.95, kL = 1.7, lR = -0.4, kR = 0.9, sL = 0.08, sR = 0.08 }, "slow"),
			K(w + 0.05, down, "snap"),
			K(w + 0.17, with(down, { lean = 0.63 }), "hold"),
			K(w + 0.5, with(down, { lean = 0.5, head = 0.45 }), "hold"),
			K(w + 1.05, stand(self, { yaw = -TAU }), "slow"),
		})
	end

	---------------------------------------------------------------------------
	-- BRAMBLE (Epic): нервничает, потом замирает. Тянет всей спиной, выстрел отбрасывает его самого
	-- Seedling Siege: чуть не выронил шарик, прицелился навесом, отдача закрутила
	function DANCES.seedling(w, _, self)
		local aim = { y = -0.38, z = 0.35, lean = -0.42, head = 0.2, tw = -0.95, aR = 2.1, oR = 0.0, eR = 0, wpR = 1.95, aL = 1.7, oL = 0.7, eL = 2.1, pull = 1, lL = 0.75, lR = -0.35, kR = 0.75, sL = 0.16, sR = 0.22 }
		return dance({
			chain = "arm", hit = w, tool = "fistL", free = w + 0.5, hits = { { w, 0.08, 0.7 } }, steps = { { w * 0.5, "R", 0.5 }, { w + 0.28, "R", 0.9 } }, cam = { { w, 3 } },
			smear = { { w - 0.03, w + 0.06, "fistL", "FFFFFF", "B6F25A" } },
		}, {
			K(0, stand(self)),
			K(w * 0.3, { y = -0.08, lean = 0.28, head = -0.35, tw = -0.05, aR = 0.95, oR = -0.05, eR = 1.3, wpR = 1.5, aL = 0.95, oL = -0.1, eL = 1.55, iL = 0.4, pull = 0.15, jit = 1, lL = 0.15, lR = -0.12, kL = 0.2, kR = 0.2, sL = 0.12, sR = 0.12 }, "slow"),
			K(w * 0.78, aim, "slow"),
			K(w - 0.05, with(aim, { tw = -1.02, lean = -0.46 }), "hold"),
			K(w, { y = -0.2, z = 0.45, lean = -0.5, head = 0.3, tw = -0.3, aR = 2.3, oR = 0.0, eR = 0, wpR = 1.4, aL = 0.35, oL = 1.4, eL = 0.75, pull = 0, lL = 0.85, lR = -0.4, kR = 0.5, sL = 0.16, sR = 0.22 }, "snap"),
			K(w + 0.08, { y = -0.18, z = 0.5, lean = -0.54, head = 0.32, tw = -0.26, aR = 2.35, oR = 0.0, eR = 0, wpR = 1.5, aL = 0.2, oL = 1.5, eL = 0.5, pull = 0, lL = 0.88, lR = -0.4, kR = 0.5, sL = 0.16, sR = 0.22 }, "hold"),
			K(w + 0.3, { y = 0.25, z = 0.9, yaw = PI, lean = 0.1, head = 0.1, tw = 0.3, aR = 1.4, oR = 0.8, eR = 0.5, wpR = 1.0, aL = 0.5, oL = 1.2, eL = 0.5, lL = 0.7, kL = 1.3, lR = 0.1, kR = 0.5, sL = 0.1, sR = 0.1 }, "out"),
			K(w + 0.52, { y = -0.4, z = 0.7, yaw = TAU, lean = 0.25, head = 0.2, tw = -0.2, aR = 1.2, oR = 0.2, eR = 0.9, wpR = 1.1, aL = 0.4, oL = 0.7, eL = 1.2, lL = 0.5, lR = -0.4, sL = 0.18, sR = 0.2 }, "slow"),
			K(w + 0.95, stand(self, { yaw = TAU }), "slow"),
		})
	end
	-- Harbor Breaker: рогатку в землю, из неё встаёт огромная. Повис на резинке всем телом, тишина, выстрел, сальто назад
	function DANCES.harbor(w, _, self)
		local hang = { y = -0.6, z = 1.5, lean = -0.75, head = 0.55, tw = -0.7, aR = 1.75, oR = 0.0, eR = 0.35, wpR = 1.3, aL = 1.75, oL = 0.15, eL = 0.5, lL = 1.35, kL = 0.15, lR = 0.75, kR = 1.0, sL = 0.16, sR = 0.2, gog = 1 }
		return dance({
			chain = "arm", hit = w, tool = "fistR", from = w * 0.6, free = w + 0.8, hits = { { 0.3, 0.05, 0.8 }, { w, 0.07, 1.6 } }, steps = { { 0.3, "L", 1.4 }, { w * 0.75, "R", 0.8 }, { w + 0.52, "R", 1.6 }, { w + 0.52, "L", 1.6 } }, cam = { { w, 6 } },
		}, {
			K(0, stand(self)),
			K(0.18, { y = 0.35, lean = -0.3, head = 0.2, tw = -0.4, aR = 2.8, oR = 0.15, eR = 0.6, wpR = 0.6, aL = 1.8, oL = 0.4, eL = 0.8, lL = 0.7, lR = -0.2, kL = 1.0, kR = 0.4, gog = 1 }, "slow"),
			K(0.3, { y = -0.6, lean = 0.85, head = 0.1, tw = 0.35, aR = 0.85, oR = 0.05, eR = 0.1, wpR = -1.2, aL = -0.6, oL = 0.9, eL = 0.4, lL = 0.95, lR = -0.7, sL = 0.2, sR = 0.2, gog = 1 }, "snap"),
			K(0.38, { y = -0.6, lean = 0.87, head = 0.15, tw = 0.36, aR = 0.85, oR = 0.05, eR = 0.1, wpR = -1.2, aL = -0.65, oL = 0.9, eL = 0.4, lL = 0.95, lR = -0.7, sL = 0.2, sR = 0.2, gog = 1 }, "hold"),
			K(w * 0.6, { y = -0.25, z = 1.1, lean = 0.05, head = 0.25, tw = -0.3, aR = 1.7, oR = 0.0, eR = 0.2, wpR = 1.2, aL = 1.7, oL = 0.0, eL = 0.2, lL = 0.5, lR = -0.4, sL = 0.18, sR = 0.2, gog = 1 }, "slow"),
			K(w * 0.88, hang, "slow"),
			K(w - 0.05, with(hang, { z = 1.6, lean = -0.8, tw = -0.76 }), "hold"),
			K(w, { y = 0.3, z = 2.45, lean = -0.6, head = 0.4, tw = -0.05, aR = 3.05, oR = 0.75, eR = 0.05, wpR = 2.0, aL = 2.75, oL = 0.75, eL = 0.05, lL = 1.5, lR = 1.2, kL = 0.1, kR = 0.2, sL = 0.25, sR = 0.25, gog = 1 }, "snap"),
			K(w + 0.07, { y = 0.42, z = 2.55, flip = 0.15, lean = -0.6, head = 0.4, tw = -0.03, aR = 3.0, oR = 0.78, eR = 0.05, wpR = 2.0, aL = 2.8, oL = 0.78, eL = 0.05, lL = 1.5, lR = 1.2, kL = 0.1, kR = 0.2, sL = 0.25, sR = 0.25, gog = 1 }, "hold"),
			K(w + 0.3, { y = 2.4, z = 2.9, flip = PI * 1.1, lean = 0.5, head = 0, aR = 1.0, oR = 0.3, eR = 1.6, wpR = 1.2, aL = 1.0, oL = 0.2, eL = 1.8, lL = 2.1, lR = 2.0, kL = 2.2, kR = 2.2, gog = 1 }, "out"),
			K(w + 0.52, { y = -0.6, z = 3.2, flip = TAU, lean = 0.7, head = 0.35, tw = 0.35, aR = -0.7, oR = 1.0, eR = 0.3, wpR = 0.5, wyR = -1.2, aL = 0.95, oL = 0.15, eL = 0.2, lL = 1.0, lR = -0.85, sL = 0.22, sR = 0.24, gog = 1 }, "lin"),
			K(w + 0.8, { y = -0.55, z = 3.0, flip = TAU, lean = 0.6, head = 0.45, tw = 0.3, aR = -0.6, oR = 0.95, eR = 0.4, wpR = 0.5, wyR = -1.2, aL = 0.9, oL = 0.15, eL = 0.3, lL = 0.95, lR = -0.8, sL = 0.22, sR = 0.24, gog = 1 }, "hold"),
			K(w + 1.45, stand(self, { flip = TAU }), "slow"),
		})
	end
	-- Thousand Pip Storm: очки вниз, встал на колено, полная тишина. Очередь почти без движения, последний выстрел тянет дольше и улетает назад
	function DANCES.pips(w, _, self)
		local last = S.pipLast(30)
		local hit = w + last
		local aim = { y = -0.6, lean = 0.16, head = 0.0, tw = -0.95, aR = 1.6, oR = 0.0, eR = 0, wpR = 1.55, aL = 1.5, oL = 0.55, eL = 2.05, pull = 1, lL = 1.15, kL = 0.6, lR = -0.6, kR = 1.3, sL = 0.14, sR = 0.2, gog = 1 }
		local keys = {
			K(0, stand(self)),
			K(w * 0.32, { y = -0.08, lean = 0.1, head = -0.1, tw = 0.1, aR = 0.8, oR = 0.2, eR = 1.4, wpR = 1.4, aL = 2.2, oL = -0.05, eL = 1.9, iL = 0.6, gog = 0.2, jit = 1, kL = 0.2, kR = 0.2, sL = 0.14, sR = 0.14 }, "slow"),
			K(w * 0.45, { y = -0.08, lean = 0.05, head = 0.05, tw = 0.1, aR = 0.9, oR = 0.15, eR = 1.2, wpR = 1.4, aL = 1.9, oL = 0.0, eL = 2.1, iL = 0.6, gog = 1, kL = 0.2, kR = 0.2, sL = 0.14, sR = 0.14 }, "out"),
			K(w * 0.88, aim, "slow"),
			K(w, aim, "hold"),
		}
		-- отдача каждой пули: одно короткое движение плеч, чем дальше, тем чаще
		local t, gap = 0, S.PipGap
		for i = 1, 26 do
			if i % 2 == 1 then
				table.insert(keys, K(w + t + 0.03, with(aim, { lean = 0.08, tw = -0.88, aR = 1.67, z = 0.06 }), "out"))
			else
				table.insert(keys, K(w + t, aim, "slow"))
			end
			t += gap
			gap *= S.PipFaster
		end
		for _, k in {
			K(hit - 0.12, with(aim, { y = -0.6, z = 0.4, lean = -0.3, tw = -1.2, head = 0.12, aR = 1.75, wpR = 1.7, aL = 1.55, oL = 0.95, eL = 2.1 }), "slow"),
			K(hit - 0.05, with(aim, { y = -0.6, z = 0.42, lean = -0.33, tw = -1.24, head = 0.12, aR = 1.76, wpR = 1.7, aL = 1.55, oL = 1.0, eL = 2.1 }), "hold"),
			K(hit, { y = -0.5, z = 0.7, lean = -0.85, head = 0.5, tw = -0.35, aR = 2.75, oR = 0.35, eR = 0, wpR = 2.3, aL = 0.9, oL = 1.7, eL = 0.8, pull = 0, lL = 1.45, kL = 0, lR = 0.1, kR = 1.3, sL = 0.2, sR = 0.24, gog = 1 }, "snap"),
			K(hit + 0.1, { y = -0.5, z = 0.85, lean = -0.9, head = 0.52, tw = -0.3, aR = 2.85, oR = 0.35, eR = 0, wpR = 2.4, aL = 0.8, oL = 1.8, eL = 0.6, pull = 0, lL = 1.45, kL = 0, lR = 0.1, kR = 1.3, sL = 0.2, sR = 0.24, gog = 1 }, "hold"),
			-- проехал назад на колене, дунул на рогатку
			K(hit + 0.45, { y = -0.5, z = 1.4, lean = 0.1, head = 0.1, tw = -0.3, aR = 1.6, oR = 0.0, eR = 0.8, wpR = 1.5, aL = 0.5, oL = 0.9, eL = 0.8, lL = 0.9, kL = 0.5, lR = -0.5, kR = 1.2, sL = 0.16, sR = 0.22, gog = 1 }, "out"),
			K(hit + 0.85, { y = -0.1, z = 1.0, lean = 0.08, head = 0.05, tw = -0.1, aR = 1.75, oR = -0.15, eR = 1.5, wpR = 1.5, aL = 0.3, oL = 0.3, eL = 1.0, lL = 0.15, lR = -0.15, sL = 0.14, sR = 0.16, gog = 0.2 }, "slow"),
			K(hit + 1.35, stand(self), "slow"),
		} do
			table.insert(keys, k)
		end
		return dance({ chain = "arm", hit = hit, tool = "fistL", free = hit + 0.5, hits = { { hit, 0.1, 1.4 } }, steps = { { w * 0.85, "R", 0.8 }, { hit + 0.05, "R", 1.4 } }, cam = { { hit, 5 } }, smear = { { hit - 0.03, hit + 0.06, "fistL", "FFFFFF", "FFB43B" } } }, keys)
	end

	---------------------------------------------------------------------------
	-- HODREK (Mythic): великан. Вес переходит через всё тело, свободная рука хватает воздух, огромная медленная дуга вдруг разгоняется.
	-- Бисенто двигает bisStep в Titan: plant = воткнуто в землю, spin = крутится над головой
	-- airbreak: топнул, занёс бисенто двумя руками далеко назад, шар надувается прямо на клинке. Удар всем телом с разворота: клинок останавливается в воздухе, и воздух трескается.
	-- Пока шар катится (e), он давит клинком вперёд и дрожит от усилия, взрыв толкает его назад. self.strikeY: наклон прицела (-1: ровно вниз), тогда рубит из-за головы вниз
	function DANCES.airbreak(w, e, self)
		local p = S.PlantAt
		local e0 = w + (e or S.orbAt(26, 1))
		local dn = math.clamp(-(self.strikeY or 0) * 1.3 - 0.3, 0, 1)
		local function mix(a, b)
			return a + (b - a) * dn
		end
		local far = self.bare and -1.1 or -1.4 -- где на древке левая рука, считая от правой
		local function pose(o)
			o.bk, o.bl, o.bs, o.bd = o.bk or 1, o.bl or 1, self.bare and -0.2 or o.bs or 0.75, far
			return o
		end
		local coil = pose({ y = mix(-0.58, -0.3), z = 0.55, lean = mix(-0.16, -0.42), tw = mix(-1.32, -0.75), head = 0.04, aR = mix(0.55, 2.75), oR = mix(1.15, 0.15), eR = mix(0.85, 0.75), aL = 1.0, oL = -0.3, eL = 0.6, lL = 0.72, lR = -0.6, kR = 0.4, sL = 0.3, sR = 0.36, bp = mix(0.42, 2.25), by = mix(-2.45, -0.35), br = mix(1.2, 0), heat = 1 })
		local blow = pose({ y = mix(-0.55, -0.66), z = mix(-1.0, -0.7), lean = mix(0.5, 0.88), tw = mix(0.72, 0.3), head = mix(0.08, -0.08), aR = mix(1.42, 1.0), oR = -0.12, eR = 0.05, aL = 1.2, oL = 0, eL = 0.3, lL = 1.1, lR = -0.95, sL = 0.24, sR = 0.3, bp = mix(0.02, -0.85), by = 0.04, br = mix(1.3, 0), heat = 1 })
		local press = with(blow, { z = blow.z - 0.2, lean = blow.lean + 0.08, tw = blow.tw + 0.08, y = blow.y - 0.05, by = 0.12 })
		return dance({
			chain = "arm", hit = w, tool = "bis", free = w + 0.55, hits = { { p, 0.06, 0.6 }, { w, 0.12, 2 }, { e0, 0.1, 1.2 } }, slash = { { w - 0.01, 1.35 } }, steps = { { p, "R", 1.6 }, { w - 0.02, "L", 2.2 } },
			flow = function(P, t)
				-- дрожит от силы: на замахе всё сильнее, пока шар катится, держит его клинком
				local on = 0.5 * math.clamp((t - p - 0.1) / (w - p - 0.15), 0, 1) * (t < w - 0.08 and 1 or 0)
				if t > w + 0.05 and t < e0 then
					on = 0.8 * math.min(1, (t - w - 0.05) / 0.08)
				end
				if on > 0 then
					P.aR += 0.03 * on * math.sin(t * 83)
					P.oR += 0.025 * on * math.sin(t * 97 + 1)
					P.tw += 0.014 * on * math.sin(t * 71 + 2)
					P.head += 0.02 * on * math.sin(t * 89)
					P.bp += 0.02 * on * math.sin(t * 101 + 2)
					P.by += 0.02 * on * math.sin(t * 79)
				end
			end,
		}, {
			K(0, stand(self)),
			-- поднял ногу и подхватил древко второй рукой
			K(p - 0.1, pose({ y = 0.1, lean = -0.16, tw = -0.15, head = 0.06, aR = 1.25, oR = 0.35, eR = 0.85, aL = 1.0, oL = 0.1, eL = 0.8, lL = 0.05, lR = 0.95, kR = 1.3, sL = 0.22, sR = 0.3, bp = 1.35, by = -0.5, br = 0.4, heat = 0.6 })),
			-- топнул так, что лопнула земля
			K(p, pose({ y = -0.46, lean = 0.3, tw = -0.45, head = -0.1, aR = 1.0, oR = 0.65, eR = 0.8, aL = 1.0, oL = 0, eL = 0.8, lL = 0.4, lR = -0.3, sL = 0.3, sR = 0.42, bp = 1.0, by = -1.1, br = 0.8, heat = 0.8 }), "snap"),
			-- клинок уходит далеко назад, корпус скручивается за ним
			K(w - 0.3, with(coil, { y = coil.y + 0.08, lean = coil.lean + 0.1, tw = coil.tw + 0.26, by = coil.by + mix(0.35, 0), bp = coil.bp - mix(0, 0.35) })),
			K(w - 0.1, coil),
			K(w, blow, "snap"),
			K(w + 0.14, with(blow, { tw = blow.tw + 0.05, lean = blow.lean + 0.04, by = 0.08 })),
			K(e0 - 0.04, press),
			-- взрыв: его толкнуло, но он устоял
			K(e0 + 0.1, with(blow, { y = blow.y + 0.1, z = blow.z + mix(0.8, 0.28), lean = mix(0.04, 0.55), tw = mix(0.25, 0.1), head = 0.24, aR = blow.aR + mix(0.4, 0.25), eR = 0.3, bp = blow.bp + mix(0.55, 0.3) }), "out"),
			K(e0 + 0.4, with(blow, { y = blow.y + 0.1, z = blow.z + mix(0.88, 0.3), lean = mix(0.18, 0.5), tw = mix(0.35, 0.15), head = 0.12, eR = 0.25, bp = blow.bp + mix(0.2, 0.12), heat = 0.9 })),
			-- опускает клинок и встаёт
			K(e0 + 0.85, pose({ y = -0.2, z = -0.1, lean = 0.06, tw = 0.05, aR = 0.95, oR = 0.35, eR = 0.75, aL = 0.7, oL = 0.3, eL = 0.8, lL = 0.35, lR = -0.3, sL = 0.26, sR = 0.26, bp = 0.75, by = -0.3, br = 0.5, bk = 0.8, bl = 0.4, bs = 0.4, heat = 0.6 })),
			K(e0 + 1.4, stand(self, { heat = 0.3 }), "slow"),
		})
	end
	-- Maelstrom Crown: широко встал и крутит бисенто над головой, как винт (угол S.maelSpin, клинок ведёт Titan по нему же). Под конец клинок останавливается за спиной, и он рубит им вниз.
	-- flow: кисти ходят по кругу вслед за древком, тело откинуто против клинка и качается: видно, что вещь тяжёлая
	function DANCES.maelstrom(w, _, self)
		local n = 12
		local a, e = w + S.maelAt(n), w + S.maelAt(n) + S.MaelLast
		local grip = { y = -0.3, lean = -0.05, head = 0.16, aR = 2.72, oR = -0.16, eR = 0.42, aL = 2.72, oL = -0.16, eL = 0.42, sL = 0.36, sR = 0.36, lL = 0.34, lR = -0.34, kL = 0.25, kR = 0.25, heat = 1 }
		local down = { y = -0.6, z = -0.55, lean = 0.92, tw = -0.42, head = 0.3, aR = 1.28, oR = -0.5, eR = 0.05, aL = 1.28, oL = -0.5, eL = 0.05, lL = -0.7, lR = 1.05, sL = 0.3, sR = 0.3, heat = 1 }
		return dance({
			legs = true, chain = "arm", hit = e, tool = "bis", free = e + 0.45, orbit = { 0.1, e + 1.0, w = w, n = n, e = e },
			hits = { { e, 0.14, 1.8 } }, steps = { { w - 0.1, "R", 1.4 }, { w + S.MaelUp, "L", 1.2 }, { e, "R", 2.2 } },
			flow = function(P, t)
				local on = math.clamp((t - w * 0.5) / (w * 0.7), 0, 1) * math.clamp((a + 0.2 - t) / 0.2, 0, 1)
				on = on * on * (3 - 2 * on)
				if on > 0 then
					local q = S.maelSpin(t - w, n)
					local x, z = math.sin(q), math.cos(q) -- клинок слева, клинок впереди
					P.aR += (0.13 * z + 0.05 * x) * on
					P.aL += (0.13 * z - 0.05 * x) * on
					P.oR -= 0.13 * x * on
					P.oL += 0.13 * x * on
					-- тело тянет в другую сторону от клинка
					P.lean += 0.07 * z * on
					P.roll += 0.08 * x * on
					-- и медленно налегает: вихрь тяжело держать
					local slow = math.sin((t - w) * 2.6)
					P.tw += 0.3 * slow * on
					P.y -= 0.1 * math.abs(slow) * on
					P.head += 0.06 * slow * on
				end
			end,
		}, {
			K(0, stand(self)),
			-- присел, занёс бисенто справа внизу
			K(w * 0.42, { y = -0.55, lean = 0.2, tw = -0.7, head = -0.05, aR = 0.9, oR = 0.3, eR = 0.8, aL = 1.1, oL = -0.45, eL = 0.7, sL = 0.3, sR = 0.3, lL = 0.4, lR = -0.35, kL = 0.4, kR = 0.4, heat = 0.6 }, "slow"),
			-- вырвал его над головой
			K(w * 0.9, with(grip, { y = 0.06, lean = -0.2, tw = 0.35, aR = 2.95, aL = 2.95, eR = 0.25, eL = 0.25 }), "out"),
			K(w + S.MaelUp, grip),
			K(a, with(grip, { y = -0.42, lean = -0.12 })),
			-- клинок за спиной: вытянулся, скрутил корпус и замер, в ударе раскручивается
			K(e - S.MaelChop, { y = 0.05, lean = -0.4, tw = 0.35, head = 0.4, aR = 2.85, oR = -0.35, eR = 0.8, aL = 2.85, oL = -0.35, eL = 0.8, lL = 0.45, lR = -0.4, kL = 0.4, sL = 0.26, sR = 0.26, heat = 1 }),
			K(e - S.MaelCut, { y = 0.3, lean = -0.5, tw = 0.55, head = 0.45, aR = 2.95, oR = -0.35, eR = 0.9, aL = 2.95, oL = -0.35, eL = 0.9, lL = 0.55, lR = -0.45, kL = 0.6, sL = 0.26, sR = 0.26, heat = 1 }, "slow"),
			K(e, down, "snap"),
			-- просел под своим ударом, тяжело отпружинил, выдохнул и только потом поднимается
			K(e + 0.12, with(down, { y = -0.74, z = -0.62, lean = 1.02, tw = -0.5, aR = 1.2, aL = 1.2, head = 0.05 }), "hold"),
			K(e + 0.34, with(down, { lean = 0.82, y = -0.5, head = 0.32, heat = 0.95 })),
			K(e + 0.58, with(down, { lean = 0.74, y = -0.54, z = -0.45, head = 0.14, heat = 0.85 })),
			K(e + 0.88, with(down, { y = -0.25, z = -0.2, lean = 0.3, tw = 0.05, head = 0.1, aR = 0.95, oR = 0.2, eR = 0.6, aL = 0.7, oL = 0.1, eL = 0.7, lL = -0.25, lR = 0.4, heat = 0.6 })),
			K(e + 1.25, stand(self, { heat = 0.3 }), "slow"),
		})
	end
	-- Deepquake: три удара одной и той же правой ногой (S.StompAt), вторая от земли не отрывается. Воткнул бисенто. Первый: колено к груди и пяткой вниз.
	-- Второй: прямая нога уходит вбок выше пояса. Третий: нога взлетает выше головы, он держит её дольше всех, и она падает, как топор
	function DANCES.tremor(w, _, self)
		local p = S.PlantAt
		local a, b, c = w + S.StompAt[1], w + S.StompAt[2], w + S.StompAt[3]
		local one = { y = -0.42, z = -0.2, yaw = 0.3, lean = 0.62, tw = -0.5, head = 0.3, lR = 0.8, sR = 0.16, kR = 0.05, lL = -0.6, sL = 0.26, kL = 0.3, aR = -0.75, oR = 1.0, eR = 0.25, aL = -0.5, oL = 1.15, eL = 0.25, heat = 1 }
		local two = { y = -0.58, yaw = 0.1, lean = 0.5, tw = -0.42, head = 0.28, lR = 0.2, sR = 0.85, kR = 0.18, lL = 0.02, sL = 0.55, kL = 0.45, aR = 0.45, oR = 0.95, eR = 0.8, aL = 0.1, oL = 1.0, eL = 1.0, heat = 1 }
		local three = { y = -0.78, z = -0.3, yaw = 0.2, lean = 0.98, tw = -0.62, head = 0.2, lR = 0.95, sR = 0.42, kR = 0.12, lL = -0.95, sL = 0.3, kL = 0.6, aR = -1.15, oR = 0.9, eR = 0.2, aL = 1.2, oL = 0.3, eL = 0.1, heat = 1 }
		return dance({
			chain = "leg", hit = a, tool = "footR", free = c + 0.4, plant = { p, c + 0.82 },
			hits = { { p, 0.06, 0.6 }, { a, 0.12, 1.7 }, { b, 0.13, 1.9 }, { c, 0.17, 2.4 } },
			steps = { { p, "R", 1.2 }, { a, "R", 2.2 }, { b, "R", 2.5 }, { c, "R", 3 } },
			smear = { { a - 0.08, a + 0.06, "footR", "FFFFFF", "9AD0FF", 1.7 }, { b - 0.09, b + 0.06, "footR", "FFFFFF", "9AD0FF", 1.8 }, { c - 0.12, c + 0.06, "footR", "FFFFFF", "9AD0FF", 2 } },
			flow = function(P, t)
				-- держит занесённую ногу: тело мелко дрожит от силы, к каждому удару сильнее
				for k, at in { a, b, c } do
					local q = math.clamp((t - at + 0.5) / 0.35, 0, 1) * math.clamp((at - 0.05 - t) / 0.05, 0, 1)
					if q > 0 then
						P.tw += (0.014 + 0.008 * k) * q * math.sin(t * 47)
						P.lean += 0.01 * k * q * math.sin(t * 39 + 1)
					end
				end
			end,
		}, {
			K(0, stand(self)),
			K(p - 0.13, { y = 0.14, lean = -0.2, tw = 0.36, head = 0.05, aR = 2.1, oR = 0.35, eR = 0.7, aL = 0.5, oL = 0.4, eL = 0.8, sL = 0.3, sR = 0.3, heat = 0.6 }),
			K(p, { y = -0.42, lean = 0.34, tw = -0.3, head = -0.1, aR = 1.0, oR = 0.45, eR = 0.3, aL = 0.3, oL = 0.5, eL = 0.9, lL = 0.3, lR = -0.3, sL = 0.36, sR = 0.36, heat = 0.7 }, "snap"),
			-- ПЕРВЫЙ. Повернулся боком, колено ползёт к груди, корпус откинулся
			K(a - 0.4, { y = -0.05, yaw = 0.35, lean = -0.05, tw = 0.25, roll = 0.16, head = 0.12, lR = 0.8, kR = 1.0, sR = 0.8, lL = -0.05, kL = 0.12, sL = 0.16, aR = 0.5, oR = 1.05, eR = 0.6, aL = 0.5, oL = 1.1, eL = 0.6, heat = 0.8 }),
			K(a - 0.14, { y = 0.1, z = 0.12, yaw = 0.55, lean = -0.3, tw = 0.5, roll = 0.4, head = 0.18, lR = 1.5, kR = 0.75, sR = 1.2, fR = -0.5, lL = -0.12, kL = 0.1, sL = 0.16, aR = 0.55, oR = 1.55, eR = 0.35, aL = 0.35, oL = 1.6, eL = 0.35, heat = 1 }),
			K(a - 0.06, { y = 0.14, z = 0.14, yaw = 0.58, lean = -0.34, tw = 0.55, roll = 0.45, head = 0.18, lR = 1.6, kR = 0.7, sR = 1.28, fR = -0.5, lL = -0.12, kL = 0.08, sL = 0.16, aR = 0.6, oR = 1.62, eR = 0.3, aL = 0.35, oL = 1.66, eL = 0.3, heat = 1 }, "hold"),
			K(a, one, "snap"),
			K(a + 0.12, with(one, { y = -0.5, lean = 0.72, tw = -0.56 }), "hold"),
			-- ВТОРОЙ. Вес на левой, правая прямая идёт вбок и вверх, тело валится от неё
			K(b - 0.37, { y = -0.2, yaw = 0.1, lean = 0.3, tw = 0.1, roll = 0.08, head = 0.15, lR = 0.3, sR = 0.55, kR = 0.6, lL = 0, sL = 0.26, kL = 0.3, aR = 0.3, oR = 0.9, eR = 0.9, aL = 0.35, oL = 0.9, eL = 0.8, heat = 1 }),
			K(b - 0.14, { y = 0.04, yaw = 0.1, lean = 0, tw = 0.24, roll = 0.4, head = 0.1, lR = 0.05, sR = 1.42, kR = 0, fR = 0.3, lL = 0, sL = 0.34, kL = 0.1, aR = 0.3, oR = 1.7, eR = 0.3, aL = 0.45, oL = 1.3, eL = 0.6, heat = 1 }),
			K(b - 0.06, { y = 0.07, yaw = 0.1, lean = -0.02, tw = 0.28, roll = 0.45, head = 0.1, lR = 0.05, sR = 1.5, kR = 0, fR = 0.3, lL = 0, sL = 0.37, kL = 0.08, aR = 0.3, oR = 1.8, eR = 0.25, aL = 0.45, oL = 1.4, eL = 0.5, heat = 1 }, "hold"),
			K(b, two, "snap"),
			K(b + 0.11, with(two, { y = -0.62, lean = 0.58, tw = -0.47 }), "hold"),
			-- ТРЕТИЙ. С земли: подобрал колено, нога распрямилась вверх, выше головы. Держит её на одной левой, весь дрожит
			K(b + 0.23, with(two, { y = -0.5, lean = 0.42, tw = -0.3 })),
			K(c - 0.42, { y = -0.16, yaw = 0.3, lean = 0.22, tw = 0.2, roll = 0.22, head = 0.15, lR = 0.6, sR = 1.0, kR = 0.75, lL = -0.02, sL = 0.22, kL = 0.28, aR = 0.5, oR = 1.1, eR = 0.8, aL = 0.4, oL = 1.0, eL = 0.8, heat = 1 }),
			K(c - 0.23, { y = 0.1, yaw = 0.1, lean = -0.02, tw = 0.3, roll = 0.92, head = 0, lR = 0, sR = 1.72, kR = 0.1, fR = 0.2, lL = 0, sL = 0.8, kL = 0.05, aR = 0.9, oR = 0.75, eR = 0.9, aL = 0.3, oL = 1.35, eL = 0.3, heat = 1 }, "out"),
			K(c - 0.08, { y = 0.14, yaw = 0.1, lean = -0.05, tw = 0.36, roll = 1.02, head = 0, lR = 0, sR = 1.86, kR = 0, fR = 0.2, lL = 0, sL = 0.88, kL = 0.02, aR = 0.95, oR = 0.8, eR = 0.9, aL = 0.3, oL = 1.45, eL = 0.2, heat = 1 }, "hold"),
			K(c, three, "snap"),
			K(c + 0.16, with(three, { lean = 1.04, tw = -0.66 }), "hold"),
			-- стена стоит: он медленно поднимает голову и смотрит на неё, потом встаёт
			K(c + 0.52, with(three, { y = -0.54, lean = 0.8, tw = -0.5, head = 0.5, aR = -0.9, heat = 0.9 })),
			K(c + 0.92, { y = -0.16, z = -0.1, yaw = 0.06, lean = 0.14, tw = -0.1, head = 0.2, aR = 0.95, oR = 0.45, eR = 0.5, aL = 0.4, oL = 0.45, eL = 0.7, sL = 0.3, sR = 0.3, lL = -0.3, lR = 0.35, kL = 0.1, kR = 0.1, heat = 0.6 }),
			K(c + 1.32, stand(self, { heat = 0.3 }), "slow"),
		})
	end

	-- SEISMIC DEVASTATION: бисенто воткнул рядом, сжал кулак, отвёл и ударил ровно вперёд. Тело записано в Blender (seismic/blender/moves.py): кулак встал на w, сфера ушла на w + Seis.out
	function DANCES.seismic(w, e, self)
		local P = stand(self)
		return dance({
			legs = true, tool = "fistR", hit = w, free = w + S.Seis.free, clip = { set = "Quake", pitch = math.asin(math.clamp(e or 0, -1, 1)) }, plant = { 0.14, w + S.Seis.free + 0.1, V(-2.5, 0, 1.15) },
			hits = { { w, 0.05, 2 } }, steps = { { w * 0.45, "R", 1.4 }, { w * 0.88, "L", 2.6 } },
		}, { K(0, P), K(w, P), K(w + 0.85, P) })
	end

	-- то же в катсцене ульты: бисенто воткнуто рядом, тело ведёт client/QuakeScene
	function DANCES.quakeshow(_, _, self)
		local P = stand(self)
		P.heat = 0.75
		return dance({ tool = "fistR", plant = { 0.01, 60, V(-2.7, 0, 1.5) } }, { K(0, P), K(60, P) })
	end

	-- World Splitter: движение и бисенто записаны в Blender (splitter/blender/moves.py), лезвие входит в землю на 1.0 с. staff: древко ведёт запись, а не поза
	function DANCES.splitter(w, _, self)
		local P = stand(self)
		local H = stand(self, { heat = 1 })
		return dance({
			legs = true, tool = "bis", hit = w, free = w + S.Split.free, clip = { set = "Split", pitch = 0, staff = true },
			hits = { { w, 0.05, 2.6 } }, steps = { { w * 0.52, "R", 1.5 }, { w * 0.95, "L", 3 } },
		}, { K(0, P), K(w * 0.5, H), K(w, H), K(w + 0.95, P) })
	end

	-- TWIN LEVIATHANS (ульта, одна сцена). Старый великан: всё тяжело, каждое движение начинается с замаха и кончается отдачей (владелец: «движения живее»).
	-- Всадил бисенто, вдохнул всей грудью, выдохнул и мотнул головой, топнул и свёл кулаки, тянет их врозь и дрожит, взрыв руками, зачерпнул море снизу,
	-- правая рука ведёт, левая догоняет, остров качает его, хлопок, ударная волна тащит назад, выдернул бисенто, повернулся спиной к взрыву, удар пятой древка.
	function DANCES.tsunami(w, _, self)
		local out, brace, hit, rise, crash = w + S.TsuOut, w + S.TsuBrace, w + S.TsuPunch, w + S.TsuRise, w + S.TsuHit
		local turn, staff = crash + S.TsuTurn, crash + S.TsuStaff
		-- обе руки одинаково: a вперёд, side в сторону, bend локоть, roll внутрь
		local function both(o, a, side, bend, roll)
			o.aR, o.aL, o.oR, o.oL, o.eR, o.eL, o.iR, o.iL = a, a, side, side, bend, bend, roll or 0, roll or 0
			o.heat = o.heat or 1
			return o
		end
		local slam = { y = -0.66, z = -0.15, lean = 0.64, tw = 0.4, head = -0.15, aR = 0.96, oR = 0.33, eR = 0.2, aL = -0.8, oL = 0.95, eL = 0.45, lL = 0.7, kL = 0.42, sL = 0.32, lR = -0.52, kR = 0.32, sR = 0.32, heat = 0.8 }
		local fists = both({ y = -0.64, lean = 0.42, head = -0.24, sL = 0.6, sR = 0.6, kL = 0.34, kR = 0.34 }, 0.78, 0.02, 1.75, 0.95)
		local tear = both({ y = -0.1, z = 0.1, lean = -0.42, head = 0.04, sL = 0.62, sR = 0.62 }, -0.1, 1.8, 0, 0)
		local clap = both({ y = -0.56, z = -0.25, lean = 0.6, head = -0.3, lL = 0.6, kL = 0.4, sL = 0.34, lR = -0.6, kR = 0.2, sR = 0.34 }, 1.5, -0.22, 0.4, 0.8)
		local proud = { y = 0.02, yaw = -PI, lean = -0.16, head = 0.12, tw = 0.16, aR = 0.5, oR = 0.66, eR = 0.7, aL = 0.02, oL = 0.78, eL = 1.55, iL = 1.0, sL = 0.34, sR = 0.34, lL = 0.14, lR = -0.1, heat = 1 }
		return dance({
			chain = "arm", hit = hit, tool = "fistR", free = crash + 0.5, plant = { w, turn },
			hits = { { w, 0.11, 1.2 }, { brace, 0.1, 1.2 }, { hit, 0.14, 2.2 }, { crash, 0.1, 2 }, { staff, 0.08, 1 } },
			steps = { { w, "L", 2.2 }, { brace, "R", 2.8 }, { crash, "L", 2 }, { crash + 0.6, "R", 1.4 }, { turn + 0.22, "R", 1 }, { turn + 0.42, "L", 1.2 } },
			smear = { { hit - 0.05, hit + 0.1, "fistR", "FFFFFF", "9AD0FF", 1.5 }, { hit - 0.05, hit + 0.1, "fistL", "FFFFFF", "9AD0FF", 1.5 }, { crash - 0.1, crash + 0.05, "fistR", "FFFFFF", "9AD0FF", 1.4 }, { crash - 0.1, crash + 0.05, "fistL", "FFFFFF", "9AD0FF", 1.4 } },
			flow = function(P, t)
				local T = t - w
				-- на выдохе один раз тяжело ведёт плечами
				local bull = math.clamp((t - out) / 0.08, 0, 1) * math.clamp((out + 0.5 - t) / 0.3, 0, 1)
				P.tw += 0.13 * bull * math.sin((t - out) * 12)
				P.roll = (P.roll or 0) + 0.05 * bull * math.sin((t - out) * 12 + 0.6)
				-- тянет кулаки врозь: кулаки не пускают, тело борется с ними и дрожит всё сильнее
				local k = math.clamp((t - brace - 0.05) / (hit - brace - 0.1), 0, 1)
				if k > 0 and t < hit - 0.02 then
					P.tw += (0.05 + 0.08 * k) * math.sin(k * 9) + 0.02 * k * math.sin(t * 43)
					P.lean += 0.015 * k * math.sin(t * 39)
					P.oR += 0.045 * k * math.sin(t * 51)
					P.oL += 0.045 * k * math.sin(t * 51 + 2)
				end
				-- земля под ним ещё трижды вздрагивает
				for i = 1, 3 do
					local u = t - hit - 0.26 * i
					if u > 0 and u < 0.4 then
						P.y = (P.y or 0) - 0.16 * (1 - 0.22 * i) * math.exp(-u * 9) * math.min(1, u * 30)
						P.tw += 0.06 * (i % 2 * 2 - 1) * math.exp(-u * 9)
					end
				end
				-- остров качает: тело ловит равновесие, наклоняется против уклона
				local a, b = S.tsuSway(T)
				local on = math.clamp((turn - t) / 0.4, 0, 1)
				P.roll += 2.1 * a * on
				P.lean -= 1.5 * b * on
				P.sL = (P.sL or 0) + 0.9 * math.max(0, a) * on
				P.sR = (P.sR or 0) + 0.9 * math.max(0, -a) * on
				-- держит волны: руки и спина дрожат от веса моря
				local hold = math.clamp((T - S.TsuRise - 0.5) / 1.2, 0, 1) * math.clamp((S.TsuHit - 0.05 - T) / 0.05, 0, 1)
				P.aR += 0.035 * hold * math.sin(t * 31)
				P.aL += 0.035 * hold * math.sin(t * 34 + 1)
				-- ударная волна давит, он упирается и дрожит
				local gust = math.clamp((T - S.TsuHit - 0.42) / 0.06, 0, 1) * math.clamp((S.TsuHit + 1.05 - T) / 0.4, 0, 1)
				P.tw += 0.05 * gust * math.sin(t * 43)
				P.lean += 0.03 * gust * math.sin(t * 37)
			end,
		}, {
			K(0, stand(self)),
			-- замах: присел, взвился, колено вверх, и всем весом вниз
			K(w - 0.5, { y = -0.52, lean = 0.38, tw = 0.42, head = -0.16, aR = 0.4, oR = 0.45, eR = 1.4, aL = 0.5, oL = 0.4, eL = 1.1, sL = 0.34, sR = 0.34, kL = 0.2, kR = 0.2, heat = 0.4 }),
			K(w - 0.17, { y = 0.22, z = 0.15, lean = -0.42, tw = -0.62, head = 0.2, aR = 2.85, oR = 0.32, eR = 0.45, aL = 1.15, oL = 0.72, eL = 0.42, lL = 1.18, kL = 1.3, sL = 0.24, lR = -0.1, sR = 0.26, heat = 0.7 }),
			K(w - 0.07, { y = 0.25, z = 0.16, lean = -0.46, tw = -0.68, head = 0.2, aR = 2.93, oR = 0.32, eR = 0.42, aL = 1.15, oL = 0.76, eL = 0.42, lL = 1.24, kL = 1.3, sL = 0.24, lR = -0.1, sR = 0.26, heat = 0.7 }, "hold"),
			K(w, slam, "snap"),
			K(w + 0.12, with(slam, { lean = 0.71, tw = 0.46, y = -0.7 }), "hold"),
			K(w + 0.3, with(slam, { lean = 0.66, tw = 0.42, y = -0.66 }), "slow"), -- придавлен своим же весом, поднимается не сразу
			-- вдох: спина разгибается снизу вверх, грудь вперёд, плечи назад, голова последней
			K(out - 0.26, both({ y = 0, lean = -0.24, tw = -0.06, head = 0.05, sL = 0.38, sR = 0.38, lL = 0.16, lR = -0.12, heat = 0.5 }, -0.32, 0.62, 0.75)),
			K(out - 0.06, both({ y = 0.15, z = 0.08, lean = -0.5, head = 0.4, sL = 0.39, sR = 0.39, lL = 0.18, lR = -0.13, heat = 0.6 }, -0.68, 0.9, 1.0), "slow"),
			-- выдох: всё падает вниз разом
			K(out + 0.14, both({ y = -0.44, z = -0.1, lean = 0.42, head = -0.42, sL = 0.44, sR = 0.44, kL = 0.2, kR = 0.2, heat = 0.7 }, 0.4, 0.5, 0.52), "out"),
			K(out + 0.34, both({ y = -0.4, lean = 0.36, head = -0.32, sL = 0.44, sR = 0.44, kL = 0.18, kR = 0.18, heat = 0.7 }, 0.32, 0.55, 0.5), "slow"),
			-- один тяжёлый топот: медленно поднял ногу, завис и рухнул на неё всем весом, кулаки сошлись в тот же миг
			K(brace - 0.17, both({ y = 0.1, roll = 0.27, lean = -0.22, tw = 0.1, head = 0.08, sR = 1.1, kR = 0.85, lR = 0.34, sL = 0.2, kL = 0.1, heat = 0.9 }, 0.33, 1.6, 0.55, 0.2)),
			K(brace - 0.06, both({ y = 0.13, roll = 0.3, lean = -0.26, tw = 0.1, head = 0.08, sR = 1.18, kR = 0.85, lR = 0.34, sL = 0.2, kL = 0.08, heat = 0.9 }, 0.3, 1.68, 0.5, 0.2), "hold"),
			K(brace, fists, "snap"),
			K(brace + 0.14, with(fists, { lean = 0.5, y = -0.7 }), "out"), -- просел под собственным весом
			K(brace + 0.26, with(fists, { lean = 0.46, eR = 1.9, eL = 1.9, oR = -0.08, oL = -0.08 }), "slow"),
			K(hit - 0.26, with(fists, { y = -0.66, lean = 0.56, head = -0.28, aR = 0.62, aL = 0.62, oR = 0.08, oL = 0.08, eR = 1.7, eL = 1.7 })),
			K(hit - 0.07, with(fists, { y = -0.7, lean = 0.66, head = -0.24, aR = 0.7, aL = 0.7, oR = -0.18, oL = -0.18, eR = 1.8, eL = 1.8 }), "slow"), -- кулаки у груди: свет в них не закрывает лицо
			-- взрыв: грудь раскрылась, руки ушли дальше, чем могут, тело просело от отдачи
			K(hit, tear, "snap"),
			K(hit + 0.17, with(tear, { y = -0.18, lean = -0.48, aR = -0.24, aL = -0.24, oR = 1.92, oL = 1.92 }), "hold"),
			K(hit + 0.42, both({ y = -0.64, lean = 0.16, head = 0, sL = 0.64, sR = 0.64, kL = 0.28, kR = 0.28 }, 0.1, 1.36, 0.2), "over"),
			-- зачерпнул море: руки ниже колен, правая ведёт, левая догоняет
			K(rise + 0.62, { y = -0.6, lean = 0.56, tw = 0.24, head = -0.05, aR = 0.42, oR = 0.62, eR = 0.35, aL = 0.5, oL = 0.72, eL = 0.3, sL = 0.56, sR = 0.56, kL = 0.3, kR = 0.3, heat = 1 }),
			K(rise + 1.15, { y = -0.44, lean = 0.2, tw = 0.3, head = 0.08, aR = 0.62, oR = 1.42, eR = 0.45, aL = 0.5, oL = 0.95, eL = 0.4, sL = 0.52, sR = 0.52, kL = 0.2, kR = 0.2, heat = 1 }),
			K(rise + 1.65, { y = -0.22, lean = -0.08, tw = -0.16, head = 0.16, aR = 0.55, oR = 2.0, eR = 0.35, aL = 0.62, oL = 1.62, eL = 0.4, sL = 0.48, sR = 0.48, heat = 1 }),
			K(rise + 2.2, both({ y = -0.04, lean = -0.3, tw = 0.05, head = 0.26, sL = 0.44, sR = 0.44 }, 0.48, 2.3, 0.22)),
			-- тянет обе стены на себя: руки уходят назад, спина натянута, как лук
			K(crash - 0.42, both({ y = 0.04, z = 0.1, lean = -0.42, head = 0.24, sL = 0.44, sR = 0.44, lL = 0.2, lR = -0.2 }, 0.18, 2.08, 0.35)),
			K(crash - 0.13, both({ y = 0.12, z = 0.16, lean = -0.54, head = 0.2, sL = 0.4, sR = 0.4, lL = 0.5, kL = 0.5, lR = -0.25 }, -0.12, 1.96, 0.4)),
			K(crash - 0.07, both({ y = 0.12, z = 0.16, lean = -0.56, head = 0.2, sL = 0.4, sR = 0.4, lL = 0.55, kL = 0.5, lR = -0.25 }, -0.16, 1.98, 0.4), "hold"),
			K(crash, clap, "snap"),
			K(crash + 0.14, with(clap, { lean = 0.68, y = -0.6 }), "hold"),
			-- дошла ударная волна: его тащит назад, закрылся руками, упёрся и устоял
			K(crash + 0.4, both({ y = -0.3, lean = 0.2, head = -0.05, lL = 0.4, lR = -0.4, sL = 0.36, sR = 0.36 }, 1.45, 0.05, 0.7, 0.8)),
			K(crash + 0.5, both({ y = -0.24, z = 0.42, lean = -0.24, head = 0.12, lL = 0.55, lR = -0.35, sL = 0.4, sR = 0.4 }, 1.7, 0.12, 1.25, 0.9), "snap"),
			K(crash + 0.64, both({ y = -0.58, z = 0.72, lean = 0.62, head = -0.3, lL = 0.62, kL = 0.4, lR = -0.7, kR = 0.15, sL = 0.38, sR = 0.38 }, 1.55, 0.0, 1.35, 0.95), "over"),
			K(crash + 0.84, both({ y = -0.44, z = 0.66, lean = 0.42, head = 0.1, lL = 0.5, kL = 0.3, lR = -0.55, kR = 0.12, sL = 0.38, sR = 0.38 }, 1.15, 0.2, 1.0, 0.7)),
			-- взялся за бисенто, выдернул и пошёл в поворот: клинок ведёт, тело за ним
			K(turn - 0.02, { y = -0.4, z = 0.4, yaw = 0.2, lean = 0.26, tw = 0.42, head = 0.08, aR = 0.9, oR = 0.3, eR = 0.5, aL = 0.3, oL = 0.6, eL = 0.9, lL = 0.2, lR = -0.3, sL = 0.4, sR = 0.4, heat = 1 }, "slow"),
			K(turn + 0.2, { y = 0.04, z = 0.2, yaw = -1.1, lean = -0.12, tw = -0.3, roll = -0.1, head = 0.06, aR = 1.6, oR = 1.1, eR = 0.35, aL = 0.5, oL = 0.95, eL = 0.5, lR = 0.55, kR = 0.4, lL = -0.2, sL = 0.3, sR = 0.3, heat = 1 }),
			K(staff - 0.2, { y = 0.1, z = 0.05, yaw = -2.7, lean = -0.24, tw = -0.36, head = 0.12, aR = 2.2, oR = 0.55, eR = 0.6, aL = 0.3, oL = 0.95, eL = 0.7, lL = 0.4, kL = 0.3, lR = -0.15, sL = 0.3, sR = 0.32, heat = 1 }),
			K(staff - 0.07, { y = 0.12, yaw = -PI, lean = -0.28, tw = -0.32, head = 0.16, aR = 2.35, oR = 0.5, eR = 0.7, aL = 0.2, oL = 0.95, eL = 0.9, sL = 0.32, sR = 0.34, heat = 1 }, "slow"),
			K(staff, { y = -0.34, yaw = -PI, lean = 0.16, tw = 0.2, head = -0.1, aR = 0.62, oR = 0.6, eR = 0.55, aL = -0.1, oL = 0.95, eL = 1.2, iL = 0.6, sL = 0.42, sR = 0.42, kL = 0.12, kR = 0.12, heat = 1 }, "snap"),
			K(staff + 0.1, { y = -0.36, yaw = -PI, lean = 0.18, tw = 0.22, head = -0.1, aR = 0.62, oR = 0.6, eR = 0.55, aL = -0.1, oL = 0.95, eL = 1.2, iL = 0.6, sL = 0.42, sR = 0.42, kL = 0.12, kR = 0.12, heat = 1 }, "hold"),
			K(staff + 0.42, proud, "over"),
			K(staff + 0.7, proud, "hold"),
			K(staff + 1.35, stand(self, { yaw = -TAU, heat = 0.3 }), "slow"),
		})
	end
end
