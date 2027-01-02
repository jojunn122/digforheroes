-- ПОЯВЛЕНИЕ БОССА ДАНЖА, ПОЗЫ: как герой ждёт на помосте (WAIT) и как выходит биться (ARRIVE). Сцену вокруг, камеру и эффекты ведут
-- client/Intro и IntroActs, время в них и здесь одно: ноль танца это миг start у режиссёра. Подключается из Rig после Life.
-- WAIT: правки к стойке, ph бежит сам. HOLD: что при этом в руках. STILL: застыл (вмёрз в лёд), стойка не дышит.
-- Новому герою добавь строку в WAIT и ARRIVE и режиссёра в IntroActs. Нет строки: босс просто выходит (ENTER из Life)
return function(Rig, tools)
	local act, with, stand = tools.act, tools.with, tools.stand
	local TAU, sin, clamp = math.pi * 2, math.sin, math.clamp
	local WAIT, ARRIVE, HOLD, STILL = {}, {}, {}, {}

	---------------------------------------------------------------------------
	-- BOZZO: сидит в бочке на корточках, время от времени выглядывает
	local TUB = { y = -0.6, lean = 0.3, head = 0.1, tw = 0, roll = 0, aL = 0.3, oL = -0.05, eL = 2.35, iL = 0.45, aR = 0.3, oR = -0.05, eR = 2.35, iR = 0.45, lL = 1.7, kL = 2.3, lR = 1.7, kR = 2.3, sL = 0.05, sR = 0.05 }
	function WAIT.bozzo(_, ph)
		return with(TUB, { tw = 0.35 * clamp(3 * sin(ph * 0.31), -1, 1), head = 0.12 + 0.05 * sin(ph) })
	end
	-- руки выстрелили в стороны и вцепились в колонны, натянулся, как рогатка, выстрелил собой, приземлился и раскинул руки
	function ARRIVE.bozzo(self)
		local grab = { y = -0.35, lean = -0.1, head = 0.35, aL = 2.45, oL = 0.75, eL = 0, iL = 0, aR = 2.45, oR = 0.75, eR = 0, iR = 0, lL = 0.9, kL = 1.6, lR = 0.9, kR = 1.6, xL = 7.5, xR = 7.5 }
		local ball = { y = 0.4, lean = 0.9, head = -0.2, aL = 1.3, eL = 2.0, iL = 0.2, aR = 1.3, eR = 2.0, iR = 0.2, lL = 2.0, kL = 2.2, lR = 2.0, kR = 2.2 }
		local star = { y = 0.1, lean = -0.32, head = 0.38, aL = 2.75, oL = 0.7, eL = 0, iL = 0, aR = 2.75, oR = 0.7, eR = 0, iR = 0, xL = 0.9, xR = 0.9, sL = 0.34, sR = 0.34 }
		return act(self, { steps = { { 2.0, "L", 1.4 }, { 2.0, "R", 1.4 } }, hits = { { 2.0, 0.08, 1.2 } } }, {
			{ 0, TUB }, { 0.16, with(TUB, { aL = 2.2, eL = 1.2, aR = 2.2, eR = 1.2 }), "slow" }, { 0.32, grab, "snap" }, { 0.5, with(grab, { xL = 7.2, xR = 7.2 }), "over" },
			{ 0.95, with(grab, { y = -0.6, lean = 0.12, head = 0.5, xL = 8.4, xR = 8.4, kL = 1.9, kR = 1.9 }), "slow" }, { 1.06, { y = 0.5, lean = -0.2, head = 0.3, aL = 2.9, oL = 0.3, eL = 0, aR = 2.9, oR = 0.3, eR = 0, xL = 1.2, xR = 1.2, fL = -0.8, fR = -0.8 }, "snap" },
			{ 1.3, with(ball, { flip = -TAU * 0.75 }), "slow" }, { 1.82, with(ball, { flip = -TAU * 2.8 }), "lin" },
			{ 2.0, { flip = -TAU * 3, y = -0.6, lean = 0.55, head = 0.4, aL = 0.5, oL = 1.0, eL = 0.4, iL = 0, aR = 0.5, oR = 1.0, eR = 0.4, iR = 0, sL = 0.42, sR = 0.42 }, "snap" }, { 2.2, { flip = -TAU * 3, y = -0.55, lean = 0.5, head = 0.42, aL = 0.5, oL = 1.05, eL = 0.4, iL = 0, aR = 0.5, oR = 1.05, eR = 0.4, iR = 0, sL = 0.42, sR = 0.42 }, "hold" },
			{ 2.5, with(star, { flip = -TAU * 3, y = 0.3 }), "out" }, { 2.75, with(star, { flip = -TAU * 3 }), "over" }, { 3.4, with(star, { flip = -TAU * 3, lean = -0.36 }), "hold" }, { 3.9, { flip = -TAU * 3 }, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- TAZO: стоит за плитой, голова опущена, рука на рукояти
	function WAIT.tazo(_, ph)
		return { y = -0.1, lean = 0.12, head = -0.42 + 0.02 * sin(ph * 0.8), tw = 0.28, aR = 0.5, oR = -0.1, eR = 1.55, iR = 0.55, aL = 0.2, oL = 0.25, eL = 0.8, lL = 0.2, lR = -0.2 }
	end
	-- три разреза подряд, меч в ножны, тишина. Рывок сквозь плиту и клинок в сторону, потом щелчок ножен
	function ARRIVE.tazo(self)
		local low = { y = -0.5, z = 0.25, lean = 0.55, head = 0.15, tw = 0.75, aR = 0.5, oR = -0.2, eR = 1.6, iR = 0.55, wpR = -0.2, wyR = 2.6, aL = 0.35, oL = 0.2, eL = 0.9, lL = 0.8, lR = -0.65, kR = 0.5, sL = 0.2, sR = 0.2 }
		local out = { y = -0.55, z = -0.2, lean = 0.42, head = 0.25, tw = -0.95, aR = 1.5, oR = 1.35, eR = 0, iR = 0, wpR = 0.05, wyR = -1.75, aL = -0.6, oL = 0.7, eL = 0.6, lL = 1.1, lR = -0.95, sL = 0.16, sR = 0.2 }
		local calm = { y = -0.02, lean = 0.02, head = -0.3, tw = 0.25, aR = 0.12, oR = 0.02, eR = 1.3, iR = 0.95, wpR = -0.25, wyR = 2.6, aL = 0.3, oL = 0.2, eL = 0.9 }
		return act(self, {
			hold = { 0.14, 2.75, "one" }, steps = { { 1.42, "L", 1.4 } }, hits = { { 1.42, 0.1, 1 } },
			smear = { { 0.14, 0.24, "blade", "FFFFFF", "7FE0A0" }, { 0.29, 0.39, "blade", "FFFFFF", "7FE0A0" }, { 0.44, 0.56, "blade", "FFFFFF", "7FE0A0" }, { 1.2, 1.5, "blade", "FFFFFF", "7FE0A0" } },
		}, {
			{ 0, { y = -0.1, lean = 0.12, head = -0.42, tw = 0.28, aR = 0.5, oR = -0.1, eR = 1.55, iR = 0.55, aL = 0.2, oL = 0.25, eL = 0.8, lL = 0.2, lR = -0.2 } }, { 0.14, low, "slow" },
			{ 0.22, { y = -0.3, tw = -0.6, lean = 0.2, aR = 2.0, oR = 0.8, eR = 0.05, iR = 0, wpR = 0.5, wyR = -1.0, lL = 0.6, lR = -0.5 }, "snap" }, { 0.3, { y = -0.32, tw = -0.5, lean = 0.2, aR = 2.3, oR = 0.7, eR = 0.4, iR = 0, wpR = 0.8, wyR = -1.2, lL = 0.6, lR = -0.5 }, "hold" },
			{ 0.38, { y = -0.4, tw = 0.55, lean = 0.3, aR = 1.0, oR = -0.2, eR = 0.3, iR = 0.2, wpR = -0.4, wyR = 1.3, lL = 0.6, lR = -0.5 }, "snap" }, { 0.45, { y = -0.4, tw = 0.6, lean = 0.3, aR = 1.0, oR = -0.25, eR = 0.4, iR = 0.2, wpR = -0.3, wyR = 1.5, lL = 0.6, lR = -0.5 }, "hold" },
			{ 0.54, { y = -0.4, tw = -0.6, lean = 0.25, aR = 1.5, oR = 1.0, eR = 0.05, iR = 0, wpR = 0.05, wyR = -1.3, lL = 0.6, lR = -0.5 }, "snap" }, { 0.8, with(low, { aR = 0.55 }), "slow" }, { 1.18, with(low, { y = -0.56, z = 0.35, lean = 0.62 }), "hold" },
			{ 1.32, with(out, { z = -0.4, lean = 0.6 }), "snap" }, { 1.42, out, "out" }, { 2.0, with(out, { tw = -1.0 }), "hold" }, { 2.5, with(calm, { aR = 0.55, eR = 1.35, iR = 0.7, wpR = 0.05, wyR = 2.1 }), "slow" }, { 2.75, calm, "out" }, { 2.82, with(calm, { y = -0.08, head = -0.36 }), "snap" },
			{ 3.2, with(calm, { head = 0.1 }), "slow" }, { 3.7, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- SKARN: вмёрз посреди последней ноты, клинок как смычок по трости
	local TUNE = { y = 0, lean = -0.12, head = 0.32, roll = 0.1, tw = -0.3, aL = 1.5, oL = 0.45, eL = 0.55, iL = 0.2, wpL = 0.3, wyL = -0.5, aR = 1.75, oR = 0.75, eR = 0.75, iR = 0.2, wpR = 0.35, wyR = 1.2, lL = 0.35, kL = 0.25, lR = -0.3, kR = 0.35, sL = 0.12, sR = 0.16 }
	HOLD.skarn, STILL.skarn = "draw", true
	function WAIT.skarn()
		return TUNE
	end
	-- лёд лопнул: раскинул руки, вдохнул впервые за сто лет, прыгнул вниз, пара нот и низкий поклон
	function ARRIVE.skarn(self)
		local free = { y = 0.12, lean = -0.5, head = 0.75, roll = 0, tw = 0.1, aL = 1.7, oL = 1.35, eL = 0.15, iL = 0, wpL = 0.5, wyL = 1.2, aR = 1.7, oR = 1.35, eR = 0.15, iR = 0, wpR = 0.6, wyR = -1.1, lL = 0.3, lR = -0.35, kR = 0.3, sL = 0.28, sR = 0.3 }
		local play = { head = -0.2, roll = 0.08, tw = -0.25, aL = 1.35, oL = 0.35, eL = 0.6, iL = 0.2, wpL = 0.15, wyL = -0.5, aR = 1.35, oR = 0.2, eR = 1.5, iR = 0.4, wpR = 0.1, wyR = 1.3 }
		local bow = { y = -0.3, z = 0.2, lean = 1.05, head = -0.35, aL = 0.9, oL = -0.35, eL = 1.9, iL = 0.6, aR = 0.3, oR = 1.35, eR = 0.05, wpR = -0.3, wyR = -1.4, lL = 0.85, lR = -0.45, kR = 0.3 }
		return act(self, { hold = { 0, 2.0, "draw" }, steps = { { 1.2, "L", 1.2 }, { 1.2, "R", 1 } }, hits = { { 0.05, 0.12, 1.4 }, { 1.2, 0.06, 1 } } }, {
			{ 0, TUNE }, { 0.1, free, "snap" }, { 0.5, with(free, { lean = -0.56, head = 0.8 }), "hold" }, { 0.68, { y = -0.5, lean = 0.45, head = 0.1, aL = 0.6, oL = 0.7, eL = 0.8, aR = 0.6, oR = 0.7, eR = 0.8, wpR = -0.4, wyR = -0.8, lL = 0.8, kL = 1.0, lR = -0.2, kR = 0.8 }, "slow" },
			{ 0.85, { y = 0.2, lean = -0.15, head = -0.2, aL = 2.6, oL = 0.7, eL = 0.4, aR = 2.6, oR = 0.8, eR = 0.3, wpR = 0.9, wyR = -0.7, lL = 0.9, kL = 1.5, lR = -0.3, kR = 1.1 }, "out" }, { 1.08, { y = 0, lean = 0.1, head = -0.3, aL = 2.2, oL = 1.0, eL = 0.4, aR = 2.2, oR = 1.1, eR = 0.3, wpR = 0.6, wyR = -0.8, lL = 0.4, kL = 0.4, lR = -0.2, kR = 0.6 }, "lin" },
			{ 1.2, { y = -0.55, lean = 0.6, head = 0.3, aL = 0.8, oL = 1.1, eL = 0.3, aR = 0.8, oR = 1.2, eR = 0.3, wpR = -0.2, wyR = -1.2, lL = 0.7, lR = -0.6, sL = 0.25, sR = 0.25 }, "snap" }, { 1.42, with(play, { y = -0.05 }), "over" }, { 1.6, with(play, { oR = 0.85, eR = 0.65, roll = -0.05 }) }, { 1.8, with(play, { eR = 1.6 }) },
			{ 2.0, { y = 0.03, lean = -0.3, head = 0.3, aL = 1.9, oL = 1.0, eL = 0.2, iL = 0, aR = 1.6, oR = 1.0, eR = 0.3, wpR = 0.8, wyR = -0.6 }, "out" }, { 2.24, bow, "out" }, { 2.55, with(bow, { lean = 1.1 }), "hold" }, { 2.9, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- SELKA: сидит на краю парящей скалы, трость поперёк колен, лицо к залу
	local ROCK = { y = -0.3, lean = -0.06, head = -0.22, tw = 0.04, roll = 0, lL = 1.45, kL = 1.35, lR = 1.35, kR = 1.05, sL = 0.12, sR = 0.14, aL = 0.75, oL = 0.22, eL = 0.85, iL = 0.55, aR = 0.78, oR = 0.2, eR = 0.95, iR = 0.35, wpR = 0.02, wyR = 1.45, wrR = 0 }
	function WAIT.selka(_, ph)
		return with(ROCK, { kL = 1.35 + 0.1 * sin(ph * 0.7), kR = 1.05 + 0.12 * sin(ph * 0.7 + 1.2), head = -0.22 + 0.03 * sin(ph * 0.5), lean = -0.06 + 0.015 * sin(ph * 0.8) })
	end
	-- встал со скалы, сошёл по воздуху, как по ступеням, поднял трость и опустил: земля легла
	function ARRIVE.selka(self)
		local air = { y = 0, lean = 0.03, head = -0.18, aL = -0.15, oL = 0.32, eL = 0.4, aR = 0.2, oR = 0.45, eR = 0.5, wpR = -1.1, wyR = -0.5 }
		local up = { y = 0.02, lean = -0.05, head = 0.1, tw = -0.1, aL = -0.2, oL = 0.35, eL = 0.5, aR = 1.75, oR = 0.35, eR = 0.75, iR = 0, wpR = -1.45, wyR = 0 }
		return act(self, { quiet = true, steps = { { 1.55, "L", 0.7 }, { 2.2, "R", 1.6 } }, hits = { { 2.2, 0.1, 1.4 } } }, {
			{ 0, ROCK }, { 0.22, with(ROCK, { lean = 0.35, kL = 1.7, kR = 1.7 }), "slow" }, { 0.55, { y = 0, lean = 0.02, head = -0.12 }, "slow" },
			{ 0.8, with(air, { lL = 0.75, kL = 1.0, lR = -0.12, kR = 0.1, fL = -0.3 }), "slow" }, { 1.05, with(air, { lL = 0.15, kL = 0.05, lR = 0.75, kR = 1.05, fR = -0.3 }), "slow" }, { 1.32, with(air, { lL = 0.6, kL = 0.8, lR = -0.1, kR = 0.2, fL = -0.5, fR = -0.6 }), "slow" },
			{ 1.55, { y = -0.2, lean = 0.14, head = -0.12 }, "out" }, { 1.95, up, "slow" }, { 2.1, with(up, { y = 0.05, aR = 1.85 }), "hold" }, { 2.2, { y = -0.14, lean = 0.12, head = -0.2, aL = -0.2, oL = 0.4, eL = 0.4, aR = 0.75, oR = 0.18, eR = 0.75, wpR = -1.45, wyR = 0 }, "snap" },
			{ 2.75, { y = -0.12, lean = 0.1, head = -0.22, aL = -0.2, oL = 0.4, eL = 0.4, aR = 0.75, oR = 0.18, eR = 0.75, wpR = -1.45, wyR = 0 }, "hold" }, { 3.4, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- TILDA: сидит на туче боком, посох на коленях, болтает ногой
	local PERCH = { y = -0.3, lean = -0.12, head = 0.05, tw = -0.15, roll = 0.04, lL = 1.35, kL = 1.2, lR = 1.5, kR = 1.55, sL = 0.05, sR = 0.02, aL = -0.55, oL = 0.45, eL = 0.35, iL = 0, aR = 0.95, oR = 0.3, eR = 0.9, iR = 0, wpR = 1.15, wyR = 0.5, wrR = 0 }
	function WAIT.tilda(_, ph)
		return with(PERCH, { kL = 1.0 + 0.3 * sin(ph * 1.1), head = 0.05 + 0.05 * sin(ph * 0.5), roll = 0.04 + 0.03 * sin(ph * 0.6) })
	end
	-- вскочила, посохом три молнии, катится на туче, как на волне, соскок с оборотом и последняя молния в посох
	function ARRIVE.tilda(self)
		local call = { y = 0.03, lean = -0.12, head = 0.3, tw = 0.15, aR = 2.85, oR = 0.25, eR = 0.05, wpR = 1.5, aL = 0.4, oL = 1.0, eL = 0.4, iL = 0, lL = 0.2, lR = -0.2, sL = 0.15, sR = 0.15 }
		local surf = { y = -0.45, yaw = -0.9, lean = 0.22, head = 0.1, tw = 0.7, roll = 0.12, aL = 1.5, oL = 1.1, eL = 0.15, iL = 0, aR = 0.6, oR = 1.35, eR = 0.15, wpR = 0.3, wyR = -1.5, lL = 0.75, kL = 0.7, lR = -0.7, kR = 0.7, sL = 0.2, sR = 0.2 }
		local top = { y = 0.02, yaw = TAU, lean = -0.2, head = 0.38, tw = 0.2, aR = 3.0, oR = 0.15, eR = 0.02, wpR = 1.55, aL = 0.7, oL = 1.25, eL = 0.2, iL = 0, lR = 0.3, kR = 1.35, sL = 0.08 }
		return act(self, { spin = { 2.25, 2.85, 2, Vector3.new(0, 0, 1) }, steps = { { 2.8, "L", 0.9 } }, hits = { { 3.1, 0.1, 1.5 } } }, {
			{ 0, PERCH }, { 0.22, { y = -0.4, lean = 0.4, head = 0.1, lL = 0.8, kL = 1.4, lR = 0.5, kR = 1.2, aR = 1.2, wpR = 0.8 }, "slow" }, { 0.4, call, "out" }, { 0.55, with(call, { y = -0.15, aR = 2.0, lean = 0.12, eR = 0.3 }), "slow" }, { 0.65, call, "snap" }, { 0.85, with(call, { y = -0.15, aR = 2.0, lean = 0.12, eR = 0.3 }), "slow" }, { 0.95, with(call, { y = 0.1, lean = -0.2 }), "snap" },
			{ 1.3, surf, "slow" }, { 1.8, with(surf, { roll = -0.12, lean = 0.3, y = -0.55 }), "slow" }, { 2.2, with(surf, { roll = 0.1, y = -0.6, lean = 0.35 }), "slow" }, { 2.45, { y = 0.5, yaw = TAU * 0.45, lean = -0.1, head = 0.2, aL = 2.4, oL = 0.7, eL = 0.2, iL = 0, aR = 2.2, oR = 0.8, eR = 0.2, wpR = 1.2, lL = 0.9, kL = 1.6, lR = -0.4, kR = 0.6 }, "out" },
			{ 2.8, { y = -0.4, yaw = TAU, lean = 0.25, head = 0.1, aL = 0.3, oL = 1.3, eL = 0.3, iL = 0, aR = 1.4, oR = 0.6, eR = 0.4, wpR = 0.9, lL = 0.5, lR = -0.4 }, "snap" }, { 3.05, top, "out" }, { 3.75, with(top, { lean = -0.24, head = 0.42 }), "hold" }, { 4.3, { yaw = TAU }, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- BRAMBLE: спит в бутоне, обняв колени
	local NAP = { y = -0.6, z = 0.1, lean = 0.55, head = -0.35, tw = 0, roll = 0.12, lL = 1.95, kL = 2.25, lR = 1.9, kR = 2.2, sL = 0.08, sR = 0.08, aL = 1.05, oL = -0.1, eL = 1.0, iL = 0.6, aR = 1.0, oR = 0.0, eR = 1.0, iR = 0.4, wpR = -0.6, wyR = 0.6, wrR = 0, jit = 0 }
	function WAIT.bramble(_, ph)
		return with(NAP, { lean = 0.55 + 0.05 * sin(ph * 0.7), roll = 0.12 + 0.03 * sin(ph * 0.35) })
	end
	-- проснулся от света, подпрыгнул, огляделся, выстрелил вверх семенем, скатился вниз кувырком и сделал вид, что так и задумано
	function ARRIVE.bramble(self)
		local aim = { y = -0.2, lean = -0.45, tw = -0.75, head = 0.5, gog = 1, aR = 2.2, oR = 0.1, eR = 0, wpR = 1.55, wyR = 0, wrR = 0, aL = 1.9, oL = 0.5, eL = 2.0, iL = 0, pull = 1, lL = 0.5, lR = -0.4, jit = 0 }
		local ball = { y = 0.2, lean = 0.9, head = -0.4, aL = 1.4, eL = 1.9, aR = 1.2, eR = 1.5, lL = 2.0, kL = 2.2, lR = 2.0, kR = 2.2, jit = 0.6 }
		return act(self, { steps = { { 0.62, "L", 0.6 }, { 2.05, "L", 1 }, { 2.05, "R", 1 } }, hits = { { 1.4, 0.08, 0.8 } } }, {
			{ 0, NAP }, { 0.12, with(NAP, { lean = 0.35, head = 0.3 }), "snap" }, { 0.34, { y = 1.2, lean = -0.2, head = 0.55, aL = 2.6, oL = 0.8, eL = 0.5, iL = 0, aR = 2.4, oR = 0.9, eR = 0.5, lL = 1.2, kL = 1.8, lR = 1.0, kR = 1.7, jit = 1 }, "out" }, { 0.62, { y = -0.3, lean = 0.3, head = 0.15, tw = 0.55, aL = 1.3, eL = 2.0, jit = 1 }, "snap" },
			{ 0.85, { y = -0.25, lean = 0.3, head = 0.15, tw = -0.6, aL = 1.3, eL = 2.0, jit = 1 }, "slow" }, { 1.12, aim, "out" }, { 1.36, with(aim, { lean = -0.5 }), "hold" }, { 1.42, with(aim, { pull = 0, lean = -0.3, aL = 1.7, oL = 0.9, eL = 1.2 }), "snap" }, { 1.58, { y = -0.45, lean = 0.4, lL = 0.9, kL = 1.3, lR = 0.3, kR = 1.1, aL = 0.4, aR = 0.4, gog = 0 }, "slow" },
			{ 1.7, with(ball, { y = 0.6 }), "out" }, { 1.95, with(ball, { flip = -TAU * 1.85 }), "lin" }, { 2.05, { flip = -TAU * 2, y = -0.55, lean = 0.7, head = 0.45, roll = 0.2, aL = 1.2, oL = 1.5, eL = 0.2, iL = 0, aR = 0.9, oR = 1.4, eR = 0.2, lL = 0.6, lR = -0.7, jit = 0.5 }, "snap" },
			{ 2.4, { flip = -TAU * 2, y = -0.1, lean = -0.3, roll = -0.22, aL = 1.8, oL = 1.3, eL = 0.3, iL = 0, aR = 1.9, oR = 0.9, eR = 0.4, lR = 0.9, kR = 1.3, jit = 0.4 }, "slow" }, { 2.75, { flip = -TAU * 2, lean = -0.24, head = 0.32, tw = 0.25, aL = -0.3, oL = 0.8, eL = 1.8, iL = 1.1, aR = 1.2, oR = 0.35, eR = 2.0, wpR = 1.4, jit = 0 }, "over" }, { 3.1, { flip = -TAU * 2, lean = -0.27, head = 0.35, tw = 0.25, aL = -0.3, oL = 0.8, eL = 1.8, iL = 1.1, aR = 1.2, oR = 0.35, eR = 2.0, wpR = 1.4 }, "hold" }, { 3.4, { flip = -TAU * 2 }, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- TOLM: на колене в кругу воткнутых мечей, лоб к рукояти. Вырвал меч, взлетел и врубился в пол перед игроком, потом взмах вокруг себя
	local VIGIL = { y = -0.62, lean = 0.5, head = -0.45, tw = 0, aR = 1.02, oR = -0.05, eR = 0.85, iR = 0.1, wpR = -1.12, wyR = 0, wrR = 0, aL = 0.95, oL = 0.0, eL = 0.95, iL = 0.3, lL = 1.25, kL = 1.45, lR = -0.4, kR = 1.6, sL = 0.14, sR = 0.16 }
	function WAIT.tolm(_, ph)
		return with(VIGIL, { lean = 0.5 + 0.03 * sin(ph * 0.7), head = -0.45 + 0.02 * sin(ph * 0.7) })
	end
	function ARRIVE.tolm(self)
		local top = { y = 0.3, lean = -0.45, head = 0.35, aR = 2.8, oR = -0.05, eR = 0.6, wpR = 1.9, wyR = 0, aL = 2.2, oL = 0.5, eL = 0.8, iL = 0.3, lL = 0.95, kL = 1.5, lR = -0.35, kR = 1.2 }
		local slam = { y = -0.6, lean = 0.85, head = -0.2, aR = 1.05, oR = 0, eR = 0.05, wpR = -0.55, wyR = 0, aL = -0.4, oL = 1.0, eL = 0.4, iL = 0, lL = 0.95, kL = 0.9, lR = -0.65, kR = 0.5, sL = 0.22, sR = 0.26 }
		local wide = { y = -0.4, lean = 0.25, head = 0.05, tw = -0.95, aR = 1.2, oR = 1.3, eR = 0.05, wpR = -0.05, wyR = -1.6, aL = -0.4, oL = 1.1, eL = 0.3, iL = 0, lL = 0.7, lR = -0.7, sL = 0.24, sR = 0.28 }
		return act(self, { steps = { { 0.95, "L", 2 }, { 0.95, "R", 1.6 }, { 1.7, "R", 1.4 } }, hits = { { 0.95, 0.12, 1.6 }, { 1.7, 0.08, 1.2 } }, smear = { { 0.84, 0.97, "blade", "FFC2C4", "FF2032" }, { 1.6, 1.8, "blade", "FFC2C4", "FF2032" } } }, {
			{ 0, VIGIL }, { 0.2, with(VIGIL, { head = 0.2, lean = 0.42 }), "slow" }, { 0.42, top, "out" }, { 0.82, with(top, { lean = -0.5, wpR = 2.2 }), "slow" }, { 0.95, slam, "snap" }, { 1.25, with(slam, { lean = 0.9 }), "hold" },
			{ 1.55, { y = -0.5, lean = 0.4, head = 0.1, tw = 0.95, aR = 0.95, oR = -0.45, eR = 0.6, wpR = -0.1, wyR = 1.7, aL = 0.5, oL = 0.3, eL = 1.0, lL = 0.6, lR = -0.6 }, "slow" }, { 1.7, wide, "snap" }, { 2.1, with(wide, { tw = -1.0 }), "hold" }, { 2.7, { y = -0.06, lean = -0.1, head = 0.12, tw = -0.3 }, "slow" }, { 3.3, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- KORRAG: завален каменными глыбами, стоит под ними на колене, меч воткнут рядом. Расправил плечи, разнёс завал, прыгнул с мечом над головой и расколол пол
	local CAIRN = { y = -0.78, lean = 0.66, head = -0.3, tw = 0.1, aR = 1.05, oR = 0.15, eR = 0.75, iR = 0.05, wpR = -1.15, wyR = 0, wrR = 0, aL = 0.75, oL = 0.35, eL = 1.25, iL = 0.35, lL = 1.35, kL = 1.55, lR = -0.35, kR = 1.7, sL = 0.22, sR = 0.24 }
	function WAIT.korrag(_, ph)
		-- тяжело дышит под камнем
		return with(CAIRN, { lean = 0.66 + 0.035 * sin(ph * 0.6), y = -0.78 + 0.03 * sin(ph * 0.6), head = -0.3 - 0.04 * sin(ph * 0.6) })
	end
	function ARRIVE.korrag(self)
		local roar = { y = -0.1, lean = -0.34, head = 0.5, tw = 0, aR = 0.4, oR = 1.25, eR = 0.35, iR = 0, wpR = -0.1, wyR = -1.3, aL = 0.4, oL = 1.35, eL = 0.5, iL = 0, lL = 0.25, lR = -0.2, kL = 0.2, kR = 0.2, sL = 0.34, sR = 0.34 }
		local high = { y = 0.3, lean = -0.5, head = 0.3, aR = 2.85, oR = 0.05, eR = 0.55, wpR = 2.0, wyR = 0, aL = 2.5, oL = 0.15, eL = 0.9, iL = 0.35, lL = 1.0, kL = 1.6, lR = -0.3, kR = 1.3, sL = 0.16, sR = 0.16 }
		local split = { y = -0.72, lean = 0.95, head = -0.35, tw = -0.1, aR = 1.1, oR = 0, eR = 0.05, wpR = -0.5, wyR = 0, aL = 0.85, oL = -0.1, eL = 0.35, iL = 0.3, lL = 1.05, kL = 0.95, lR = -0.7, kR = 0.55, sL = 0.26, sR = 0.3 }
		local rest = { y = -0.05, lean = -0.12, head = 0.06, tw = -0.28, aR = 1.0, oR = 0.35, eR = 2.0, iR = 0.2, wpR = 2.35, wyR = -0.35, aL = 0.15, oL = 0.7, eL = 1.1, iL = 0.45, lL = 0.16, lR = -0.14, sL = 0.26, sR = 0.28 }
		return act(self, { steps = { { 0.28, "L", 1.6 }, { 1.55, "L", 2.2 }, { 1.55, "R", 2 }, { 2.75, "R", 1.4 } }, hits = { { 1.55, 0.14, 1.9 } }, smear = { { 1.42, 1.58, "blade", "FFF1CC", "E09A10" } } }, {
			{ 0, CAIRN }, { 0.16, with(CAIRN, { y = -0.86, lean = 0.8 }), "slow" }, { 0.3, roar, "snap" }, { 0.78, with(roar, { lean = -0.4, head = 0.56 }), "hold" }, { 1.02, high, "slow" }, { 1.4, with(high, { lean = -0.58, wpR = 2.25 }), "slow" },
			{ 1.55, split, "snap" }, { 2.1, with(split, { lean = 1.0 }), "hold" }, { 2.5, { y = -0.2, lean = 0.2, tw = -0.55, aR = 1.3, oR = 0.8, eR = 0.9, wpR = 1.1, wyR = -0.8, aL = 0.1, oL = 0.8, eL = 0.8, sL = 0.24, sR = 0.26 }, "slow" }, { 2.75, rest, "over" }, { 3.3, with(rest, { lean = -0.16 }), "hold" }, { 3.8, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- NEVA: спит стоя внутри ледяного бутона, меч остриём вниз. Лёд раскрылся, она сходит по снегу кружась и ставит точку мечом
	local DREAM = { y = 0, lean = -0.02, head = -0.32, tw = 0, aR = 0.75, oR = -0.2, eR = 1.0, iR = 0.4, wpR = -1.45, wyR = 0, wrR = 0, aL = 0.75, oL = -0.2, eL = 1.05, iL = 0.45, lL = 0.02, lR = -0.02, sL = 0.02, sR = 0.02 }
	STILL.neva = true
	function WAIT.neva()
		return DREAM
	end
	function ARRIVE.neva(self)
		local open = { y = 0.15, lean = -0.22, head = 0.3, aL = 1.5, oL = 1.35, eL = 0.1, iL = 0, aR = 1.5, oR = 1.35, eR = 0.05, iR = 0, wpR = 0.4, wyR = -1.4, lR = -0.2, kR = 0.4, fL = -0.6, fR = -0.7 }
		local glide = { y = 0.3, lean = 0.05, head = 0.05, aL = 1.6, oL = 1.2, eL = 0.15, iL = 0, aR = 1.35, oR = 1.2, eR = 0.05, iR = 0, wpR = 0, wyR = -1.4, lL = 0.2, kL = 0.3, lR = -0.45, kR = 1.1, fL = -0.7, fR = -0.7 }
		local point = { yaw = TAU * 2, y = -0.5, z = -0.2, lean = 0.4, head = 0.02, tw = 0.4, aR = 1.1, oR = 0, eR = 0.05, iR = 0, wpR = -0.6, wyR = 0.1, aL = -0.6, oL = 1.1, eL = 0.2, iL = 0, lL = 0.95, kL = 0.8, lR = -0.7, kR = 0.3 }
		return act(self, { steps = { { 1.9, "L", 0.7 } }, hits = { { 1.9, 0.1, 1 } }, smear = { { 0.8, 1.7, "blade", "FFFFFF", "5CC8FF" }, { 1.8, 1.93, "blade", "FFFFFF", "5CC8FF" } } }, {
			{ 0, DREAM }, { 0.14, open, "out" }, { 0.6, with(open, { lean = -0.26, head = 0.35 }), "hold" }, { 0.85, with(glide, { yaw = 0.3 }), "slow" }, { 1.75, with(glide, { yaw = TAU * 2, y = 0.1 }), "lin" }, { 1.9, point, "snap" }, { 2.3, with(point, { lean = 0.43 }), "hold" },
			{ 2.8, { yaw = TAU * 2, lean = -0.05, head = 0.08, aR = 1.25, oR = 0, eR = 1.2, wpR = 1.5, wyR = 0, aL = 0.3, oL = 0.5, eL = 0.6 }, "slow" }, { 3.15, { yaw = TAU * 2, lean = -0.05, head = 0.08, aR = 1.25, oR = 0, eR = 1.2, wpR = 1.5, wyR = 0, aL = 0.3, oL = 0.5, eL = 0.6 }, "hold" }, { 3.6, { yaw = TAU * 2 }, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- RUKKO: в печи, руки в карманах, ждёт, когда допечётся
	function WAIT.rukko(_, ph)
		return { lean = -0.12, head = -0.1 + 0.05 * sin(ph * 0.6), tw = 0.15, lR = 0.35, kR = 0.55, sR = 0.1, roll = -0.03 }
	end
	-- два пинка изнутри, третий выносит дверь. Опустил ногу, шагнул и огненным колесом вниз, пяткой в пол
	function ARRIVE.rukko(self)
		local load = { y = -0.2, z = 0.35, lean = -0.15, head = 0.1, tw = -0.55, lR = 1.6, kR = 2.2, lL = -0.1 }
		local kick = { y = 0, z = 0.1, lean = -0.5, head = 0.4, tw = 0.35, lR = 1.62, kR = 0, fR = 0.5, lL = -0.2 }
		local wheel = { y = 0.3, lean = 0.1, head = 0, lR = 2.0, kR = 0, fR = -0.6, lL = -0.5, kL = 0.5 }
		return act(self, {
			steps = { { 1.3, "L", 1 }, { 2.15, "R", 0.8 }, { 2.85, "R", 2 } }, hits = { { 0.3, 0.06, 0.6 }, { 0.75, 0.06, 0.8 }, { 1.2, 0.1, 1.4 }, { 2.85, 0.12, 1.4 } },
			smear = { { 1.1, 1.3, "footR", "FFE08A", "FF5A1F" }, { 2.25, 2.95, "footR", "FFE08A", "FF5A1F", 1.6 } },
		}, {
			{ 0, { lean = -0.12, head = -0.1, tw = 0.15, lR = 0.35, kR = 0.55, sR = 0.1, roll = -0.03 } }, { 0.22, load, "slow" }, { 0.3, kick, "snap" }, { 0.42, kick, "hold" }, { 0.65, with(load, { tw = -0.65 }), "slow" }, { 0.75, kick, "snap" }, { 0.85, kick, "hold" }, { 1.1, with(load, { y = -0.3, z = 0.45, tw = -0.8 }), "slow" },
			{ 1.2, with(kick, { z = -0.25, lean = -0.6, lR = 1.72 }), "snap" }, { 1.72, with(kick, { z = -0.25, lean = -0.63, lR = 1.74 }), "hold" }, { 1.98, { lR = 0.3, lean = 0.05, head = -0.1 }, "slow" }, { 2.15, { y = -0.4, lean = 0.4, lL = 0.6, lR = -0.6, kR = 1.0 }, "slow" },
			{ 2.35, with(wheel, { y = 0.8, flip = -TAU * 0.25 }), "out" }, { 2.72, with(wheel, { y = 0.8, flip = -TAU * 1.75 }), "lin" }, { 2.85, { flip = -TAU * 2, y = -0.55, lean = 0.35, head = 0.2, tw = 0.3, lR = 1.25, kR = 0, fR = 0.4, lL = -0.7, kL = 1.0, sR = 0.1 }, "snap" }, { 3.1, { flip = -TAU * 2, y = -0.55, lean = 0.38, head = 0.24, tw = 0.3, lR = 1.25, kR = 0, fR = 0.4, lL = -0.7, kL = 1.0, sR = 0.1 }, "hold" },
			{ 3.5, { flip = -TAU * 2, head = -0.18, tw = 0.4, roll = -0.06, lean = -0.1 }, "over" }, { 3.95, { flip = -TAU * 2, head = -0.2, tw = 0.42, roll = -0.06, lean = -0.1 }, "hold" }, { 4.3, { flip = -TAU * 2 }, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- BRANNOK: стоит по пояс в магме, руки сложены
	local BATH = { y = 0, lean = -0.02, head = -0.12, aL = 0.72, oL = 0.12, eL = 1.65, iL = 0.95, aR = 0.8, oR = 0.12, eR = 1.6, iR = 0.95, sL = 0.16, sR = 0.16 }
	function WAIT.brannok(_, ph)
		return with(BATH, { lean = -0.02 - 0.02 * sin(ph * 0.7), head = -0.12 + 0.03 * sin(ph * 0.35) })
	end
	-- поднимается на столбе магмы, падает камнем, поднимает кулак и вбивает его в пол
	function ARRIVE.brannok(self)
		local rise = { y = 0, lean = -0.08, head = -0.05, aL = 0.1, oL = 0.62, eL = 0.55, aR = 0.1, oR = 0.62, eR = 0.55, sL = 0.22, sR = 0.22 }
		local fist = { y = 0.02, lean = -0.16, head = 0.12, tw = -0.55, aR = 2.75, oR = 0.35, eR = 1.0, iR = 0, aL = 0.5, oL = 0.5, eL = 0.8, sL = 0.25, sR = 0.25 }
		local slam = { y = -0.58, lean = 0.75, head = 0.3, tw = 0.6, aR = 0.95, oR = 0.1, eR = 0.05, iR = 0, aL = -0.3, oL = 0.7, eL = 0.9, lL = 0.85, lR = -0.7, kR = 0.6, sL = 0.3, sR = 0.3 }
		return act(self, { quiet = true, mag = { 2.0, 3.4, "R" }, steps = { { 1.65, "L", 1.8 }, { 1.65, "R", 1.8 } }, hits = { { 1.65, 0.12, 1.6 }, { 2.5, 0.12, 2 } } }, {
			{ 0, BATH }, { 0.3, rise, "slow" }, { 0.95, with(rise, { lean = -0.12, head = 0.05, oL = 0.7, oR = 0.7 }), "slow" }, { 1.15, { y = -0.25, lean = 0.2, head = -0.3, aL = -0.2, aR = -0.2, oL = 0.4, oR = 0.4, eL = 0.5, eR = 0.5, lL = 0.4, kL = 0.7, lR = 0.2, kR = 0.7 }, "slow" },
			{ 1.45, { y = 0, lean = 0.1, head = -0.35, aL = 0.05, oL = 0.45, eL = 0.4, aR = 0.05, oR = 0.45, eR = 0.4, lL = 0.3, kL = 0.45, lR = -0.15, kR = 0.4, sL = 0.25, sR = 0.25 }, "slow" }, { 1.65, { y = -0.5, lean = 0.5, head = -0.2, aL = 0.1, oL = 0.6, eL = 0.4, aR = 0.1, oR = 0.6, eR = 0.4, sL = 0.38, sR = 0.38 }, "snap" }, { 1.85, { y = -0.48, lean = 0.48, head = -0.15, aL = 0.1, oL = 0.6, eL = 0.4, aR = 0.1, oR = 0.6, eR = 0.4, sL = 0.38, sR = 0.38 }, "hold" },
			{ 2.28, fist, "slow" }, { 2.42, with(fist, { tw = -0.62, lean = -0.2 }), "hold" }, { 2.5, slam, "snap" }, { 2.95, with(slam, { lean = 0.8 }), "hold" }, { 3.3, { y = -0.05, lean = -0.1, head = 0.1, oL = 0.45, oR = 0.45, eL = 0.7, eR = 0.7, sL = 0.22, sR = 0.22 }, "slow" }, { 3.6, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- HODREK: на троне, подпёр голову кулаком
	local THRONE = { y = -0.25, lean = -0.12, head = -0.28, tw = 0.12, roll = -0.05, lL = 1.5, kL = 1.5, lR = 1.45, kR = 1.5, sL = 0.3, sR = 0.34, aL = 0.95, oL = 0.35, eL = 2.05, iL = 0.35, aR = 0.7, oR = 0.42, eR = 0.75, heat = 0 }
	function WAIT.titan(_, ph)
		return with(THRONE, { lean = -0.12 - 0.02 * sin(ph * 0.6), head = -0.28 + 0.03 * sin(ph * 0.3) })
	end
	-- поднял голову, встал, трон треснул под ним. Три тяжёлых шага, замах и удар кулаком в воздух: воздух лопнул
	function ARRIVE.titan(self)
		local tall = { y = 0.02, lean = -0.1, head = -0.12, aL = 0.1, oL = 0.5, eL = 0.8, sL = 0.26, sR = 0.26, heat = 0.6 }
		local wind = { y = -0.3, z = 0.4, lean = -0.18, head = 0.05, tw = 0.95, aL = 0.4, oL = 1.15, eL = 1.7, iL = 0, aR = 0.7, oR = 0.6, eR = 0.8, lL = -0.5, lR = 0.55, sL = 0.32, sR = 0.3, heat = 1 }
		local blow = { y = -0.35, z = -0.3, lean = 0.12, head = 0.1, roll = -0.12, tw = -0.55, aL = 1.5, oL = 1.35, eL = 0, iL = 0, aR = 0.1, oR = 0.75, eR = 0.7, lL = 0.85, lR = -0.7, sL = 0.3, sR = 0.3, heat = 1 }
		return act(self, { steps = { { 1.45, "L", 2 }, { 1.95, "R", 2 }, { 2.4, "L", 2.2 } }, hits = { { 1.45, 0.05, 0.8 }, { 1.95, 0.05, 0.8 }, { 2.95, 0.16, 2.4 } } }, {
			{ 0, THRONE }, { 0.35, with(THRONE, { head = 0.12, lean = 0.05, aL = 0.75, eL = 1.2, heat = 0.5 }), "slow" }, { 0.6, with(THRONE, { lean = 0.55, head = 0.05, aL = 0.6, eL = 0.8, y = -0.3 }), "slow" }, { 1.05, tall, "slow" },
			{ 1.25, with(tall, { lL = 0.85, kL = 0.9, lR = -0.1, tw = -0.15 }), "slow" }, { 1.45, with(tall, { y = -0.2, lL = 0.5, lR = -0.4, lean = 0.12, tw = -0.18 }), "snap" }, { 1.72, with(tall, { lL = -0.1, lR = 0.85, kR = 0.9, tw = 0.15 }), "slow" }, { 1.95, with(tall, { y = -0.2, lL = -0.4, lR = 0.5, lean = 0.12, tw = 0.18 }), "snap" },
			{ 2.2, with(wind, { lL = 0.7, kL = 0.8, lR = -0.1 }), "slow" }, { 2.4, with(wind, { lL = 0.35, lR = -0.35, y = -0.32 }), "snap" }, { 2.82, with(wind, { lL = 0.35, lR = -0.4, tw = 1.1, lean = -0.24, z = 0.55 }), "slow" }, { 2.95, blow, "snap" }, { 3.1, with(blow, { tw = -0.95, lean = 0.34 }), "hold" }, { 3.6, with(blow, { tw = -0.95, lean = 0.34, eL = 0.05 }), "hold" }, { 4.2, with(tall, { heat = 0.5 }), "slow" }, { 4.6, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- ждёт на помосте, пока его не освободят
	function Rig:waiting(on)
		local who = self.crewOn or self.titanOn and "titan"
		local pose = WAIT[who]
		if not on or not pose then
			self.staged, self.stagedHold = nil, nil
			return
		end
		local calm = STILL[who] and stand(self)
		self.stagedHold = HOLD[who]
		self.staged = function(_, ph)
			return with(calm or stand(self), pose(self, ph))
		end
	end
	-- выходит. Нет своего выхода: обычный из меню
	function Rig:arrive()
		local who = self.crewOn or self.titanOn and "titan"
		self:waiting(false)
		if not ARRIVE[who] then
			return self:show("enter")
		end
		local keys = ARRIVE[who](self)
		tools.Moves.quiet(self)
		self.jab = nil
		self.dancing = { keys = keys, t = 0, stop = keys[#keys][1], show = "enter" }
		return true
	end
	Rig.Entrances = { WAIT = WAIT, ARRIVE = ARRIVE }
end
