-- ЖИЗНЬ ГЕРОЯ МЕЖДУ УДАРАМИ: прыжок, падение, приземление, боль, победа в данже и выход (меню и призыв). Подключается из Rig.
-- Стойка и бег лежат рядом с героем: Crew (IDLE, WALK) и Titan. Новому герою добавь строку в каждую таблицу: JUMP, FALL, LAND, HURT, WIN, ENTER.
-- JUMP, FALL, LAND: правки к стойке (что не названо, остаётся от неё, поэтому оружие из рук не пропадает).
-- HURT: добавка к любой позе, гаснет за треть секунды. WIN, ENTER: обычный танец (см. Moves), собирается из стойки.
return function(Rig, tools)
	local K, Moves, mix = tools.K, tools.Moves, tools.mix
	local TAU, sin, clamp = math.pi * 2, math.sin, math.clamp
	local JUMP, FALL, LAND, HURT, WIN, ENTER = {}, {}, {}, {}, {}, {}

	local function with(P, more)
		P = table.clone(P)
		for k, v in more do
			P[k] = v
		end
		return P
	end
	local function stand(self)
		return table.clone(self.titanOn and self:titanIdle(self.phase) or self.crewOn and self:crewIdle(self.phase) or {})
	end
	-- танец из правок к стойке: { t, правки, ease }. Полные обороты в конце складываются сами
	local function act(self, o, list)
		local base = stand(self)
		o.anime = true
		for i, k in list do
			o[i] = K(k[1], with(base, k[2] or {}), k[3])
		end
		return o
	end

	tools.with, tools.stand, tools.act = with, stand, act -- теми же помощниками пользуется Entrances

	---------------------------------------------------------------------------
	-- ПРЫЖОК И ПАДЕНИЕ
	-- Bozzo: раскинулся звездой, вниз летит солдатиком и машет руками
	JUMP.bozzo = { y = 0, lean = -0.25, head = 0.3, aL = 2.7, oL = 0.5, eL = 0.2, iL = 0, aR = 2.7, oR = 0.5, eR = 0.2, iR = 0, lL = 0.9, kL = 1.5, lR = -0.5, kR = 0.4, sL = 0.2, sR = 0.2 }
	FALL.bozzo = { y = 0, lean = 0.12, head = -0.2, aL = 0.6, oL = 1.9, eL = 0.4, iL = 0, aR = 0.6, oR = 1.9, eR = 0.4, iR = 0, lL = 0.5, kL = 0.9, lR = 0.3, kR = 0.7, sL = 0.35, sR = 0.35 }
	LAND.bozzo = { y = -0.6, lean = 0.45, head = 0.35, aL = 0.4, oL = 1.0, eL = 0.4, iL = 0, aR = 0.4, oR = 1.0, eR = 0.4, iR = 0, sL = 0.4, sR = 0.4 }
	-- Tazo: собран, рука у рукояти, вниз идёт коленом вперёд
	JUMP.tazo = { y = 0, lean = 0.15, tw = -0.35, aL = -0.6, oL = 0.5, eL = 0.5, lL = 1.2, kL = 1.6, lR = -0.2, kR = 0.9 }
	FALL.tazo = { y = 0, lean = 0.25, tw = -0.3, head = -0.2, aL = 0.2, oL = 1.1, eL = 0.4, lL = 0.7, kL = 1.0, lR = -0.45, kR = 0.9 }
	LAND.tazo = { y = -0.6, lean = 0.5, tw = -0.45, head = 0.35, aL = 0.9, oL = 0.3, eL = 0.1, lL = 0.95, lR = -0.7, kR = 0.5 }
	-- Tilda: балетный прыжок, посох вверх. Вниз опускается, как под зонтом
	JUMP.tilda = { y = 0, lean = -0.12, head = 0.2, aL = 0.3, oL = 1.5, eL = 0.3, iL = 0, aR = 2.6, oR = 0.25, eR = 0.3, wpR = 1.5, lL = 1.1, kL = 1.7, lR = -0.7, kR = 0.1, fR = -0.7 }
	FALL.tilda = { y = 0, lean = 0.05, head = -0.15, aL = 1.7, oL = 0.9, eL = 0.4, iL = 0, aR = 2.8, oR = 0.15, eR = 0.15, wpR = 1.55, lL = 0.35, kL = 1.0, lR = -0.15, kR = 0.5, fL = -0.6, fR = -0.6 }
	LAND.tilda = { y = -0.42, lean = 0.25, head = 0.1, aL = 0.2, oL = 1.3, eL = 0.3, iL = 0, lL = 0.5, lR = -0.4, sL = 0.15, sR = 0.15 }
	-- Rukko: руки в карманах, поджал колено. Приземляется на одну ногу
	JUMP.rukko = { y = 0, lean = -0.22, lL = 1.7, kL = 2.2, lR = -0.25, kR = 0.1, fR = -0.7 }
	FALL.rukko = { y = 0, lean = -0.12, tw = 0.35, lL = 0.45, kL = 0.2, lR = 1.2, kR = 1.9, fL = -0.4 }
	LAND.rukko = { y = -0.5, lean = 0.3, head = 0.2, tw = 0.3, lL = 0.6, kL = 0.5, lR = -0.75, kR = 0.4, sR = 0.3 }
	-- Skarn: тощие ноги болтаются, шляпу придерживает
	JUMP.skarn = { y = 0, lean = 0.05, aL = 2.9, oL = 0.25, eL = 1.9, iL = 0.4, lL = 0.8, kL = 1.4, lR = 0.2, kR = 1.2 }
	FALL.skarn = { y = 0, lean = -0.1, head = -0.3, aL = 2.9, oL = 0.3, eL = 1.9, iL = 0.4, lL = 0.5, kL = 0.3, lR = -0.3, kR = 0.8, sL = 0.2, sR = 0.2 }
	LAND.skarn = { y = -0.45, lean = 0.5, head = 0.3, aL = 1.9, oL = 0.4, eL = 1.7, iL = 0.4, lL = 0.6, lR = -0.6 }
	-- Bramble: паникует, руки и ноги врозь
	JUMP.bramble = { y = 0, lean = -0.1, head = 0.3, aL = 2.4, oL = 0.9, eL = 0.7, iL = 0, aR = 1.6, oR = 0.8, eR = 0.8, lL = 1.3, kL = 1.9, lR = 1.0, kR = 1.9, jit = 0.5 }
	FALL.bramble = { y = 0, lean = 0.3, head = -0.3, aL = 1.4, oL = 1.7, eL = 0.8, iL = 0, aR = 1.4, oR = 1.6, eR = 0.8, lL = 0.9, kL = 0.6, lR = -0.6, kR = 0.9, sL = 0.3, sR = 0.3, jit = 1 }
	LAND.bramble = { y = -0.6, lean = 0.8, head = 0.5, aL = 0.95, oL = 0.4, eL = 0.1, iL = 0, aR = 0.8, oR = 0.6, eR = 0.4, lL = 0.8, lR = -0.4, sL = 0.3, sR = 0.3 }
	-- Brannok: взлетает как камень и падает, не сгибаясь. Земля под ним вздрагивает
	JUMP.brannok = { y = 0, lean = 0.05, head = 0.05, aL = -0.15, oL = 0.35, eL = 0.3, aR = -0.15, oR = 0.35, eR = 0.3, lL = 0.6, kL = 1.1, lR = 0.1, kR = 0.7 }
	FALL.brannok = { y = 0, lean = 0.1, head = -0.35, aL = 0.05, oL = 0.45, eL = 0.4, aR = 0.05, oR = 0.45, eR = 0.4, lL = 0.3, kL = 0.45, lR = -0.15, kR = 0.4, sL = 0.25, sR = 0.25 }
	LAND.brannok = { y = -0.4, lean = 0.4, head = -0.2, aL = 0.1, oL = 0.5, eL = 0.4, aR = 0.1, oR = 0.5, eR = 0.4, sL = 0.35, sR = 0.35 }
	-- Selka: поднимается ровно, будто земля отпустила, и садится без звука
	JUMP.selka = { y = 0, lean = 0.02, head = 0.1, aL = -0.2, oL = 0.35, aR = 0.1, oR = 0.4, eR = 0.5, wpR = -1.1, wyR = -0.5, lL = 0.25, kL = 0.6, lR = -0.1, kR = 0.35, fL = -0.6, fR = -0.6 }
	FALL.selka = { y = 0, lean = 0.06, head = -0.12, aL = 0.05, oL = 0.6, aR = 0.15, oR = 0.55, eR = 0.4, wpR = -1.2, wyR = -0.4, lL = 0.12, kL = 0.2, lR = -0.12, kR = 0.4, fL = -0.7, fR = -0.7 }
	LAND.selka = { y = -0.22, lean = 0.16, head = -0.15 }
	-- Hodrek: колени вперёд, кулак наготове, встаёт на обе ноги
	-- Tolm: взлетает тяжело, меч тянет назад, садится глубоко
	JUMP.tolm = { y = 0, lean = 0.3, head = 0.15, tw = -0.4, aL = 1.3, oL = 0.4, eL = 1.0, iL = 0.2, aR = -0.7, oR = 0.6, eR = 0.2, wpR = -0.5, wyR = -2.6, lL = 1.2, kL = 1.7, lR = -0.4, kR = 0.8, sL = 0.12, sR = 0.16 }
	FALL.tolm = { y = 0, lean = 0.12, head = -0.35, tw = -0.5, aL = 0.7, oL = 1.3, eL = 0.5, iL = 0, aR = 1.9, oR = 0.9, eR = 0.5, wpR = 0.9, wyR = -1.4, lL = 0.6, kL = 0.8, lR = -0.35, kR = 0.9, sL = 0.22, sR = 0.26 }
	LAND.tolm = { y = -0.62, lean = 0.6, head = 0.25, tw = -0.3, aL = 0.8, oL = 0.7, eL = 0.3, iL = 0, aR = 0.5, oR = 0.8, eR = 0.2, wpR = -0.55, wyR = -1.5, lL = 0.7, kL = 0.6, lR = -0.55, kR = 0.5, sL = 0.25, sR = 0.3 }
	-- Neva: почти не касается земли: носки вниз, рукава в стороны, садится на одну ногу
	JUMP.neva = { y = 0, lean = -0.12, head = 0.2, tw = -0.2, aL = 1.5, oL = 1.2, eL = 0.25, iL = 0, aR = 0.5, oR = 1.1, eR = 0.15, wpR = -0.4, wyR = -1.6, lL = 0.95, kL = 1.7, lR = -0.35, kR = 0.15, fL = -0.4, fR = -0.8, sL = 0.05, sR = 0.05 }
	FALL.neva = { y = 0, lean = 0.05, head = -0.2, tw = 0.15, aL = 2.2, oL = 0.9, eL = 0.3, iL = 0, aR = 2.0, oR = 1.0, eR = 0.2, wpR = 1.1, wyR = -0.9, lL = 0.3, kL = 0.6, lR = -0.1, kR = 0.25, fL = -0.7, fR = -0.7 }
	LAND.neva = { y = -0.4, lean = 0.22, head = 0.05, tw = -0.25, aL = 0.6, oL = 1.2, eL = 0.3, iL = 0, aR = 0.4, oR = 1.2, eR = 0.1, wpR = -0.5, wyR = -1.5, lL = 0.55, kL = 0.9, lR = -0.5, kR = 0.6 }
	-- Korrag: тяжёлая туша, меч тянет вниз, садится так, что колени трещат
	JUMP.korrag = { y = 0, lean = 0.34, head = 0.1, tw = -0.3, aL = 1.1, oL = 0.7, eL = 1.3, iL = 0.2, aR = -0.6, oR = 0.7, eR = 0.2, wpR = -0.35, wyR = -2.5, lL = 1.15, kL = 1.75, lR = -0.2, kR = 1.1, sL = 0.2, sR = 0.22 }
	FALL.korrag = { y = 0, lean = 0.2, head = -0.35, tw = -0.2, aL = 1.0, oL = 1.3, eL = 0.5, iL = 0, aR = 2.1, oR = 0.7, eR = 0.6, wpR = 1.3, wyR = -0.9, lL = 0.55, kL = 0.8, lR = -0.15, kR = 0.75, sL = 0.3, sR = 0.32 }
	LAND.korrag = { y = -0.66, lean = 0.62, head = 0.05, tw = -0.15, aL = 0.9, oL = 0.9, eL = 0.25, iL = 0, aR = 0.6, oR = 0.9, eR = 0.15, wpR = -0.5, wyR = -1.4, lL = 0.65, kL = 0.7, lR = -0.4, kR = 0.6, sL = 0.36, sR = 0.38 }
	JUMP.titan = { y = 0, lean = 0.18, head = 0.15, aL = 1.2, oL = 0.7, eL = 1.4, lL = 0.9, kL = 1.3, lR = 0.3, kR = 1.0 }
	FALL.titan = { y = 0, lean = 0.22, head = -0.3, aL = 0.4, oL = 1.3, eL = 0.5, lL = 0.45, kL = 0.6, lR = -0.1, kR = 0.5, sL = 0.35, sR = 0.35 }
	LAND.titan = { y = -0.55, lean = 0.5, head = 0.15, aL = 0.7, oL = 0.7, eL = 0.3, lL = 0.4, lR = -0.3, sL = 0.42, sR = 0.42 }

	---------------------------------------------------------------------------
	-- БОЛЬ: у каждого своя. step: отшагнул
	HURT.bozzo = { lean = -0.55, z = 0.35, head = 0.5, roll = 0.18, aL = 0.9, oL = 0.7, aR = 0.7, oR = 0.8 } -- качнулся, как неваляшка
	HURT.tazo = { lean = 0.22, z = 0.25, tw = 0.3, head = -0.2, y = -0.12 } -- принял удар плечом
	HURT.tilda = { lean = -0.3, z = 0.25, tw = -0.55, head = 0.2, aL = 0.9, eL = 0.6, y = -0.1 } -- отвернулась, закрылась рукой
	HURT.rukko = { lean = -0.25, z = 0.3, roll = -0.2, tw = 0.45, lR = 0.5, kR = 0.8 } -- ушёл с линии на одной ноге
	HURT.skarn = { lean = -0.45, z = 0.2, head = 0.7, roll = 0.12, aL = 0.5, oL = 0.9 } -- голова чуть не слетела
	HURT.bramble = { y = -0.35, lean = 0.5, z = 0.35, head = -0.5, aL = 1.3, eL = 0.8, kL = 0.3, kR = 0.3 } -- сжался и закрыл голову
	HURT.brannok = { lean = -0.08, z = 0.05, head = -0.12, tw = 0.1 } -- почти не заметил
	HURT.selka = { roll = 0.12, tw = -0.22, z = 0.12, head = 0.06 } -- чуть отклонил корпус
	HURT.tolm = { lean = 0.18, z = 0.2, tw = 0.4, head = -0.25, y = -0.1, aL = 0.4, eL = 0.5 } -- вжал голову и принял удар плечом
	HURT.korrag = { lean = 0.14, z = 0.14, tw = -0.34, head = -0.3, y = -0.12, aL = 0.5, eL = 0.6 } -- почти не сдвинулся, рыкнул в бороду
	HURT.neva = { lean = -0.28, z = 0.32, tw = 0.5, head = 0.2, roll = 0.1, aL = 1.1, oL = 0.4, eL = 0.9 } -- отлетела на носках, рукавом закрыла лицо
	HURT.titan = { lean = -0.14, z = 0.12, tw = -0.2, head = -0.1, aL = 0.3 } -- качнулся всем весом

	---------------------------------------------------------------------------
	-- ПОБЕДА В ДАНЖЕ
	function WIN.bozzo(self)
		local star = { y = 1.7, lean = -0.3, head = 0.4, aL = 2.8, oL = 0.45, eL = 0, iL = 0, aR = 2.8, oR = 0.45, eR = 0, iR = 0, lL = -0.3, kL = 1.4, lR = -0.3, kR = 1.4, sL = 0.3, sR = 0.3, xL = 0.5, xR = 0.5 }
		return act(self, { steps = { { 0.95, "L", 1 }, { 0.95, "R", 1 }, { 1.75, "L", 1.2 }, { 1.75, "R", 1.2 } } }, {
			{ 0 }, { 0.3, { y = -0.6, lean = 0.5, aL = -0.9, oL = 0.4, eL = 0.4, iL = 0, aR = -0.9, oR = 0.4, eR = 0.4, iR = 0 }, "slow" },
			{ 0.6, star, "out" }, { 0.95, { y = -0.5, lean = 0.3, aL = 0.6, oL = 0.9, eL = 0.8, iL = 0, aR = 0.6, oR = 0.9, eR = 0.8, iR = 0 }, "snap" },
			{ 1.35, with(star, { y = 2.1, yaw = TAU }), "out" }, { 1.75, { y = -0.5, yaw = TAU, lean = 0.2 }, "snap" }, { 2.0, { yaw = TAU, lean = -0.2, head = 0.2 }, "over" }, { 2.8, { yaw = TAU, lean = -0.2, head = 0.2 }, "hold" }, { 3.2, { yaw = TAU }, "slow" },
		})
	end
	function WIN.tazo(self)
		local back = { yaw = math.pi * 0.8, y = -0.12, lean = 0.05, head = -0.15, lL = 0.3, lR = -0.35 }
		return act(self, { hold = { 0.15, 1.55, "one" }, steps = { { 0.5, "R", 0.6 } } }, {
			{ 0 }, { 0.3, { y = -0.2, tw = -0.7, aR = 0.9, oR = 0.2, eR = 1.3, iR = 0, wpR = 0.2, wyR = 1.2 }, "slow" },
			{ 0.42, { y = -0.25, tw = 0.6, lean = 0.12, aR = 1.3, oR = 1.2, eR = 0.05, iR = 0, wpR = -0.35, wyR = -1.5, lL = -0.4, lR = 0.5 }, "snap" }, { 0.8, { y = -0.25, tw = 0.64, lean = 0.12, aR = 1.28, oR = 1.24, eR = 0.05, iR = 0, wpR = -0.4, wyR = -1.55, lL = -0.4, lR = 0.5 }, "hold" },
			{ 1.3, with(back, { aR = 0.6, oR = 0.1, eR = 1.5, iR = 0.4, wpR = -0.2, wyR = 2.6 }), "slow" }, { 1.55, with(back, { aR = 0.1, eR = 1.35 }), "out" }, { 2.6, back, "hold" }, { 3.1, { yaw = 0 }, "slow" },
		})
	end
	function WIN.tilda(self)
		local top = { y = 0.08, yaw = TAU, lean = -0.18, head = 0.3, tw = 0.25, roll = 0.1, aR = 2.95, oR = 0.2, eR = 0.05, wpR = 1.5, lR = 0.35, kR = 1.5, sL = 0.05 }
		return act(self, { spin = { 0.15, 1.0, 2, Vector3.new(0, 0, 1) }, steps = { { 0.95, "L", 0.6 } } }, {
			{ 0 }, { 0.3, { y = -0.3, lean = 0.15, tw = -0.5, aR = 1.2, oR = 0.5, eR = 0.6 }, "slow" }, { 0.95, with(top, { y = 0.5 }), "out" }, { 1.15, top, "over" }, { 2.3, with(top, { roll = 0.14, head = 0.35 }), "hold" }, { 2.8, { yaw = TAU }, "slow" },
		})
	end
	function WIN.rukko(self)
		local kick = { y = 0.05, yaw = TAU, lean = -0.6, head = 0.45, tw = 0.3, lR = 2.35, kR = 0, fR = -0.5, lL = -0.25 }
		return act(self, { smear = { { 0.42, 0.72, "footR", "FFE08A", "FF5A1F" } }, steps = { { 0.35, "L", 0.8 }, { 1.7, "R", 1 } } }, {
			{ 0 }, { 0.35, { y = -0.35, yaw = 0.4, lean = 0.3, tw = -0.7, lR = 0.6, kR = 1.6 }, "slow" }, { 0.68, kick, "snap" }, { 1.4, with(kick, { lean = -0.63 }), "hold" },
			{ 1.7, { y = -0.15, yaw = TAU, lean = 0.1, lR = 0.4 }, "snap" }, { 2.1, { yaw = TAU, head = -0.15, tw = 0.35, roll = -0.05 }, "over" }, { 2.8, { yaw = TAU, head = -0.15, tw = 0.35, roll = -0.05 }, "hold" }, { 3.2, { yaw = TAU }, "slow" },
		})
	end
	function WIN.skarn(self)
		-- низкий поклон со всей душой: рука к сердцу, трость в сторону
		local bow = { y = -0.3, z = 0.2, lean = 1.05, head = -0.35, aL = 0.9, oL = -0.35, eL = 1.9, iL = 0.6, aR = 0.3, oR = 1.35, eR = 0.05, wpR = -0.3, wyR = -1.4, lL = 0.85, lR = -0.45, kR = 0.3 }
		return act(self, { steps = { { 0.4, "R", 0.4 } } }, {
			{ 0 }, { 0.4, { y = 0.03, lean = -0.3, head = 0.3, aL = 1.9, oL = 1.0, eL = 0.2, iL = 0, aR = 1.6, oR = 1.0, eR = 0.3, wpR = 0.8, wyR = -0.6 }, "slow" }, { 0.85, bow, "out" }, { 1.7, with(bow, { lean = 1.1 }), "hold" }, { 2.2, { lean = -0.12, head = 0.15 }, "over" }, { 2.8, {}, "slow" },
		})
	end
	function WIN.bramble(self)
		return act(self, { steps = { { 1.05, "L", 1 }, { 1.05, "R", 1 }, { 1.45, "R", 0.8 } } }, {
			{ 0 }, { 0.35, { y = -0.3, lean = 0.35, head = -0.3, tw = -0.4, aL = 1.6, eL = 1.9, jit = 1 }, "slow" }, { 0.7, { y = 1.4, lean = -0.35, head = 0.5, tw = 0.3, aR = 3.0, oR = 0.2, eR = 0.1, wpR = 1.5, aL = 0.6, oL = 0.9, eL = 1.6, lL = 1.4, kL = 2.0, lR = -0.4, kR = 1.2 }, "out" },
			-- приземлился криво, замахал руками и удержался
			{ 1.05, { y = -0.35, lean = 0.75, head = 0.4, roll = 0.2, aR = 0.8, oR = 1.4, eR = 0.2, aL = 0.8, oL = 1.5, eL = 0.2, lL = 0.6, lR = -0.7 }, "snap" }, { 1.45, { y = -0.1, lean = -0.3, roll = -0.2, aR = 1.9, oR = 0.9, eR = 0.4, aL = 1.9, oL = 0.9, eL = 0.4, lL = 0.5, kL = 0.8 }, "slow" },
			{ 1.85, { y = 0, lean = -0.25, head = 0.35, tw = 0.25, aL = -0.3, oL = 0.8, eL = 1.8, iL = 1.1, aR = 1.2, oR = 0.35, eR = 2.0, wpR = 1.4, jit = 0 }, "over" }, { 2.6, { y = 0, lean = -0.27, head = 0.38, tw = 0.25, aL = -0.3, oL = 0.8, eL = 1.8, iL = 1.1, aR = 1.2, oR = 0.35, eR = 2.0, wpR = 1.4, jit = 0 }, "hold" }, { 3.1, {}, "slow" },
		})
	end
	function WIN.brannok(self)
		-- не радуется: отвернулся, поднял кулак и сжал его. Магма остывает
		local fist = { yaw = -0.6, head = 0.12, tw = 0.35, lean = -0.05, aR = 1.75, oR = 0.35, eR = 1.55, iR = 0 }
		return act(self, { quiet = true, mag = { 0.7, 1.9, "R" }, steps = { { 0.5, "L", 0.8 } } }, {
			{ 0 }, { 0.6, { yaw = -0.6, head = -0.25, tw = -0.1, lean = 0.08 }, "slow" }, { 1.3, fist, "slow" }, { 2.1, with(fist, { eR = 1.62 }), "hold" }, { 2.6, { yaw = -0.6, head = -0.2 }, "slow" }, { 3.2, { yaw = 0 }, "slow" },
		})
	end
	function WIN.selka(self)
		-- наклонил голову, прислушался: тихо. Трость стукнула о землю
		return act(self, { quiet = true, steps = { { 1.45, "R", 0.6 } } }, {
			{ 0 }, { 0.6, { head = -0.25, roll = 0.1, tw = 0.15 }, "slow" }, { 1.1, { head = -0.28, roll = 0.12, tw = 0.15, aR = 0.85, eR = 0.9 }, "slow" }, { 1.45, { head = -0.05, lean = 0.1 }, "snap" }, { 2.2, { head = 0.12, lean = 0.02, aL = 0.9, oL = 0, eL = 1.5, iL = 0.6 }, "slow" }, { 2.7, { head = 0.12, lean = 0.02, aL = 0.9, oL = 0, eL = 1.5, iL = 0.6 }, "hold" }, { 3.2, {}, "slow" },
		})
	end
	function WIN.tolm(self)
		-- смахнул с меча пыль, забросил его на плечо и усмехнулся
		local rest = { y = -0.04, lean = -0.14, head = 0.16, tw = -0.3, roll = -0.04, aR = 1.0, oR = 0.35, eR = 2.0, iR = 0.2, wpR = 2.4, wyR = -0.4, aL = 0.1, oL = 0.75, eL = 1.5, iL = 0.6, sL = 0.22, sR = 0.24 }
		return act(self, { steps = { { 0.55, "L", 1.2 }, { 1.2, "R", 0.8 } }, smear = { { 0.42, 0.62, "blade", "FFC2C4", "FF2032" } } }, {
			{ 0 }, { 0.38, { y = -0.3, lean = 0.2, tw = -0.8, aR = 1.6, oR = 1.1, eR = 0.4, wpR = 0.7, wyR = -1.4 }, "slow" }, { 0.55, { y = -0.4, lean = 0.4, tw = 0.6, aR = 0.8, oR = 0.1, eR = 0.05, wpR = -0.6, wyR = 0.4, aL = -0.5, oL = 0.8 }, "snap" }, { 0.8, { y = -0.38, lean = 0.36, tw = 0.65, aR = 0.75, oR = 0.05, eR = 0.05, wpR = -0.62, wyR = 0.5, aL = -0.5, oL = 0.8 }, "hold" },
			{ 1.2, with(rest, { aR = 1.5, wpR = 2.0, eR = 1.6 }), "slow" }, { 1.4, rest, "over" }, { 2.6, with(rest, { lean = -0.18, head = 0.2 }), "hold" }, { 3.2, {}, "slow" },
		})
	end
	function WIN.korrag(self)
		-- вбил меч в землю перед собой, выпрямился и рявкнул в небо
		local stab = { y = -0.3, lean = 0.35, head = -0.15, aR = 1.05, oR = -0.1, eR = 0.7, iR = 0.1, wpR = -1.35, wyR = 0, aL = 1.0, oL = -0.05, eL = 0.85, iL = 0.35, sL = 0.26, sR = 0.28 }
		local roar = { y = -0.05, lean = -0.3, head = 0.5, aR = 0.5, oR = 1.1, eR = 0.5, iR = 0, wpR = 0.1, wyR = -1.1, aL = 0.6, oL = 1.3, eL = 0.9, iL = 0, sL = 0.34, sR = 0.34 }
		return act(self, { steps = { { 0.55, "R", 1.4 }, { 1.15, "L", 1.2 } }, hits = { { 0.55, 0.08, 1 } } }, {
			{ 0 }, { 0.35, { y = 0.05, lean = -0.2, aR = 2.1, oR = 0.1, eR = 1.0, wpR = -0.4, aL = 1.9, oL = 0.1, eL = 1.0, iL = 0.3 }, "slow" }, { 0.55, stab, "snap" }, { 0.85, with(stab, { lean = 0.4 }), "hold" }, { 1.15, roar, "over" }, { 1.5, with(roar, { lean = -0.36, head = 0.56 }) }, { 2.4, roar, "hold" }, { 3.1, {}, "slow" },
		})
	end
	function WIN.neva(self)
		-- оборот на носке, меч перед лицом, поклон
		local bow = { yaw = TAU, y = -0.12, lean = 0.5, head = -0.3, aL = 0.4, oL = 0.9, eL = 0.4, iL = 0, aR = 0.3, oR = 1.1, eR = 0.1, wpR = -0.5, wyR = -1.4, lR = -0.4, kR = 0.5 }
		return act(self, { steps = { { 0.8, "L", 0.4 } }, smear = { { 0.2, 0.7, "blade", "FFFFFF", "5CC8FF" } } }, {
			{ 0 }, { 0.2, { y = -0.15, tw = -0.5, aR = 1.2, oR = 1.1, eR = 0.2, wpR = 0, wyR = -1.4, aL = 1.2, oL = 1.0, eL = 0.3, iL = 0 }, "slow" }, { 0.75, { yaw = TAU, y = 0.2, aR = 1.4, oR = 1.1, eR = 0.05, wpR = 0.1, wyR = -1.3, aL = 1.4, oL = 1.2, eL = 0.1, iL = 0, lR = 0.4, kR = 1.4, fL = -0.6 }, "out" },
			{ 1.2, { yaw = TAU, lean = -0.06, head = 0.08, aR = 1.25, oR = 0, eR = 1.25, wpR = 1.5, wyR = 0, aL = 0.3, oL = 0.5, eL = 0.6 }, "slow" }, { 1.55, { yaw = TAU, lean = -0.08, head = 0.1, aR = 1.25, oR = 0, eR = 1.28, wpR = 1.52, wyR = 0, aL = 0.3, oL = 0.5, eL = 0.6 }, "hold" }, { 1.95, bow, "out" }, { 2.6, with(bow, { lean = 0.54 }), "hold" }, { 3.1, { yaw = TAU }, "slow" },
		})
	end
	function WIN.titan(self)
		-- хохочет, запрокинув голову, и бьёт кулаком в грудь
		local laugh = { y = -0.05, lean = -0.32, head = 0.45, aL = -0.3, oL = 0.9, eL = 1.2, sL = 0.34, sR = 0.34 }
		return act(self, { steps = { { 0.75, "L", 1 }, { 1.05, "L", 1 } } }, {
			{ 0 }, { 0.5, { y = -0.15, lean = 0.1, tw = 0.25, aL = 0.9, oL = 0.9, eL = 1.3, iL = 0.3 }, "slow" }, { 0.75, { lean = -0.05, tw = 0.05, aL = 0.85, oL = -0.1, eL = 2.0, iL = 0.7 }, "snap" }, { 0.92, { lean = 0, tw = 0.2, aL = 0.9, oL = 0.7, eL = 1.5, iL = 0.4 }, "slow" }, { 1.05, { lean = -0.1, tw = 0.05, aL = 0.85, oL = -0.1, eL = 2.0, iL = 0.7 }, "snap" },
			{ 1.45, laugh, "slow" }, { 1.65, with(laugh, { lean = -0.24, y = -0.1 }) }, { 1.85, laugh }, { 2.05, with(laugh, { lean = -0.24, y = -0.1 }) }, { 2.25, laugh }, { 2.45, with(laugh, { lean = -0.24, y = -0.1 }) }, { 3.0, {}, "slow" },
		})
	end

	---------------------------------------------------------------------------
	-- ВЫХОД: экран призыва и окно героя. Короткий, в конце обычная стойка
	function ENTER.bozzo(self)
		return act(self, { steps = { { 0.42, "L", 1 }, { 0.42, "R", 1 } } }, {
			{ 0, { y = 3.4, flip = -TAU, lean = 0.7, aL = 1.2, eL = 1.8, iL = 0, aR = 1.2, eR = 1.8, iR = 0, lL = 2, kL = 2.2, lR = 2, kR = 2.2 } }, { 0.42, { y = -0.6, lean = 0.6, head = 0.4, aL = 0.5, oL = 0.9, eL = 0.3, iL = 0, aR = 0.5, oR = 0.9, eR = 0.3, iR = 0, sL = 0.4, sR = 0.4 }, "lin" },
			{ 0.75, { y = 0.25, lean = -0.35, head = 0.4, aL = 2.9, oL = 0.5, eL = 0, iL = 0, aR = 2.9, oR = 0.5, eR = 0, iR = 0, xL = 0.6, xR = 0.6 }, "out" }, { 1.15, { y = -0.15, lean = -0.12, head = 0.15 }, "over" }, { 1.5, {}, "slow" },
		})
	end
	function ENTER.tazo(self)
		local cut = { y = -0.35, tw = 0.55, lean = 0.2, head = 0.1, aR = 1.35, oR = 0.9, eR = 0.05, iR = 0, wpR = 0.1, wyR = -1.0, aL = -0.7, oL = 0.5, lL = -0.6, lR = 0.75 }
		return act(self, { hold = { 0.32, 1.2, "one" }, smear = { { 0.34, 0.52, "blade", "FFFFFF", "7FE0A0" } }, steps = { { 0.42, "R", 1 } } }, {
			{ 0, { y = -0.4, lean = 0.5, head = -0.3, tw = -0.6 } }, { 0.36, { y = -0.45, lean = 0.55, head = -0.3, tw = -0.7, wyR = 1.6 }, "hold" }, { 0.46, cut, "snap" }, { 0.85, with(cut, { tw = 0.6 }), "hold" }, { 1.2, { aR = 0.4, oR = 0.1, eR = 1.6, iR = 0.4, wpR = -0.2, wyR = 2.4 }, "slow" }, { 1.5, {}, "out" },
		})
	end
	function ENTER.tilda(self)
		return act(self, { spin = { 0, 0.75, -2, Vector3.new(0, 0, 1) }, steps = { { 0.72, "L", 0.6 } } }, {
			{ 0, { y = 0.6, yaw = -TAU, lean = -0.1, aR = 1.6, oR = 0.8, eR = 0.3, aL = 1.4, oL = 1.0, eL = 0.3, iL = 0, lL = 0.9, kL = 1.6 } }, { 0.72, { y = -0.1, lean = -0.1, aR = 1.5, oR = 0.4, eR = 0.4, aL = 0.6, oL = 1.3, eL = 0.2, iL = 0, tw = 0.35 }, "out" }, { 0.9, { roll = 0.1, head = 0.12, tw = -0.3 }, "over" }, { 1.3, { roll = 0.08, head = 0.1, tw = -0.25 }, "hold" }, { 1.6, {}, "slow" },
		})
	end
	function ENTER.rukko(self)
		local up = { y = 0.02, lean = -0.75, head = 0.55, tw = 0.35, lR = 2.6, kR = 0, fR = -0.5, lL = -0.2 }
		return act(self, { smear = { { 0.3, 0.5, "footR", "FFE08A", "FF5A1F" } }, steps = { { 0.28, "L", 0.8 }, { 1.12, "R", 1 } } }, {
			{ 0, { yaw = -TAU, y = -0.2, lean = 0.2 } }, { 0.3, { yaw = -0.5, y = -0.3, lean = 0.2, tw = -0.5, lR = 1.2, kR = 2.1 }, "slow" }, { 0.44, up, "snap" }, { 0.95, with(up, { lean = -0.78 }), "hold" }, { 1.12, { y = -0.15, lean = 0.12, lR = 0.4 }, "snap" }, { 1.5, {}, "over" },
		})
	end
	function ENTER.skarn(self)
		-- клинок вместо смычка: пара движений по трости и приветствие
		local play = { hold = nil, head = -0.2, roll = 0.08, tw = -0.25, aL = 1.35, oL = 0.35, eL = 0.6, iL = 0.2, wpL = 0.15, wyL = -0.5, aR = 1.35, oR = 0.2, eR = 1.5, iR = 0.4, wpR = 0.1, wyR = 1.3 }
		return act(self, { hold = { 0, 1.15, "draw" }, steps = { { 1.0, "R", 0.4 } } }, {
			{ 0, play }, { 0.25, with(play, { oR = 0.8, eR = 0.7, roll = -0.05 }) }, { 0.5, with(play, { eR = 1.6 }) }, { 0.72, with(play, { oR = 0.9, eR = 0.6, roll = -0.06 }) },
			{ 1.0, { lean = -0.1, head = 0.15, aR = 1.2, oR = 0.1, eR = 1.9, wpR = 1.5, aL = -0.4, oL = 0.5, eL = 0.8, wpL = -0.5, wyL = 2.7 }, "out" }, { 1.15, { lean = 0.1, aR = 0.8, eR = 1.0, wpR = -0.6 }, "slow" }, { 1.5, {}, "out" },
		})
	end
	function ENTER.bramble(self)
		return act(self, { steps = { { 0.5, "L", 0.6 } } }, {
			{ 0, { y = -0.35, lean = 0.5, head = -0.3, aL = 1.5, eL = 2.0, jit = 1 } }, { 0.35, { y = -0.3, lean = 0.45, head = 0.2, tw = 0.4, aL = 1.4, eL = 2.0, jit = 1 }, "slow" },
			{ 0.6, { y = -0.2, lean = 0.05, tw = -0.8, head = 0, gog = 1, aR = 1.6, oR = 0, eR = 0, wpR = 1.55, wyR = 0, wrR = 0, aL = 1.5, oL = 0.5, eL = 2.0, pull = 1, jit = 0, lL = 0.5, lR = -0.4 }, "snap" }, { 1.15, { y = -0.2, lean = 0.05, tw = -0.82, head = 0, gog = 1, aR = 1.6, oR = 0, eR = 0, wpR = 1.55, wyR = 0, wrR = 0, aL = 1.5, oL = 0.5, eL = 2.05, pull = 1, jit = 0, lL = 0.5, lR = -0.4 }, "hold" },
			{ 1.4, { lean = -0.2, head = 0.3, gog = 0, aL = -0.3, oL = 0.7, eL = 1.8, iL = 1 }, "over" }, { 1.8, {}, "slow" },
		})
	end
	function ENTER.brannok(self)
		return act(self, { quiet = true, mag = { 0.35, 1.0, "LR" }, steps = { { 0.4, "L", 1.4 }, { 0.4, "R", 1.4 } } }, {
			{ 0, { y = -0.2, lean = 0.3, head = -0.45 } }, { 0.4, { y = -0.3, lean = 0.35, head = -0.45, oL = 0.4, oR = 0.4, eL = 0.7, eR = 0.7, sL = 0.25, sR = 0.25 }, "slow" }, { 0.75, { y = -0.05, lean = -0.12, head = 0.12, oL = 0.55, oR = 0.55, eL = 0.8, eR = 0.8, sL = 0.25, sR = 0.25 }, "out" }, { 1.25, { lean = -0.1, head = 0.1, oL = 0.5, oR = 0.5, eL = 0.75, eR = 0.75, sL = 0.25, sR = 0.25 }, "hold" }, { 1.8, {}, "slow" },
		})
	end
	function ENTER.selka(self)
		-- клинок на сантиметр из ножен и обратно
		local iai = { yaw = 0.35, head = -0.2, tw = 0.4, aL = 0.3, oL = 0.1, eL = 1.15, iL = 0.35, wpL = -0.3, wyL = 2.35, aR = 0.7, oR = -0.42, eR = 1.25, iR = 0.45, wpR = 0.2, wyR = 2.85, out = 0 }
		return act(self, { quiet = true, hold = { 0, 1.25, "iai" } }, {
			{ 0, iai }, { 0.35, with(iai, { out = 0.12, head = -0.3, roll = 0.08 }), "out" }, { 0.85, with(iai, { out = 0.12, head = -0.3, roll = 0.09 }), "hold" }, { 0.95, iai, "snap" }, { 1.25, with(iai, { tw = 0.1 }), "slow" }, { 1.6, {}, "slow" },
		})
	end
	function ENTER.tolm(self)
		-- рухнул сверху, меч в землю, выпрямился
		local down = { y = -0.6, lean = 0.65, head = -0.2, aR = 0.95, oR = 0.1, eR = 0.6, wpR = -1.1, wyR = 0, aL = -0.5, oL = 1.1, eL = 0.4, iL = 0, lL = 1.0, kL = 1.1, lR = -0.5, kR = 1.2, sL = 0.2, sR = 0.22 }
		return act(self, { steps = { { 0.4, "L", 1.4 }, { 0.4, "R", 1.2 } }, hits = { { 0.4, 0.08, 1 } } }, {
			{ 0, { y = 3, lean = -0.3, aR = 2.8, oR = 0, eR = 0.6, wpR = -0.6, aL = 1.5, oL = 1.0, eL = 0.5, iL = 0, lL = 0.9, kL = 1.5, lR = -0.3, kR = 1.2 } }, { 0.4, down, "lin" }, { 0.75, with(down, { lean = 0.7 }), "hold" }, { 1.2, { y = -0.1, lean = -0.1, head = 0.12, tw = -0.3 }, "slow" }, { 1.6, {}, "slow" },
		})
	end
	function ENTER.korrag(self)
		-- рушится всем весом, меч вонзается рядом, поднимает голову и кладёт клинок на плечо
		local down = { y = -0.7, lean = 0.8, head = -0.35, aR = 1.05, oR = 0.1, eR = 0.3, wpR = -0.75, wyR = 0, aL = 0.5, oL = 1.0, eL = 0.3, iL = 0, lL = 1.1, kL = 1.2, lR = -0.45, kR = 1.1, sL = 0.3, sR = 0.32 }
		return act(self, { steps = { { 0.38, "L", 1.8 }, { 0.38, "R", 1.6 } }, hits = { { 0.38, 0.1, 1.3 } } }, {
			{ 0, { y = 3.2, lean = -0.35, aR = 2.8, oR = 0.05, eR = 0.5, wpR = 1.6, aL = 2.3, oL = 0.3, eL = 0.8, iL = 0.2, lL = 1.0, kL = 1.6, lR = -0.2, kR = 1.3 } }, { 0.38, down, "lin" }, { 0.8, with(down, { lean = 0.85, head = -0.1 }), "hold" },
			{ 1.3, { y = -0.05, lean = -0.12, head = 0.08, tw = -0.28, aR = 1.0, oR = 0.35, eR = 2.0, iR = 0.2, wpR = 2.35, wyR = -0.35, aL = 0.15, oL = 0.6, eL = 0.9 }, "slow" }, { 1.9, {}, "slow" },
		})
	end
	function ENTER.neva(self)
		-- спускается, как снежинка, с медленным оборотом
		return act(self, { steps = { { 0.85, "R", 0.3 } }, smear = { { 0.95, 1.12, "blade", "FFFFFF", "5CC8FF" } } }, {
			{ 0, { y = 2.2, yaw = -TAU, aL = 1.7, oL = 1.2, eL = 0.2, iL = 0, aR = 1.6, oR = 1.2, eR = 0.1, wpR = 0.3, wyR = -1.4, lR = -0.3, kR = 0.9, fL = -0.8, fR = -0.8 } }, { 0.85, { y = -0.1, aL = 1.0, oL = 1.2, eL = 0.3, iL = 0, aR = 1.2, oR = 1.1, eR = 0.1, wpR = 0, wyR = -1.4, lR = -0.4, kR = 0.4 }, "out" },
			{ 1.08, { y = -0.12, lean = 0.08, tw = 0.5, aR = 1.0, oR = 0.2, eR = 0, wpR = -0.4, wyR = 0.6, aL = -0.3, oL = 0.9, eL = 0.4 }, "snap" }, { 1.3, { y = -0.1, tw = 0.5, aR = 0.95, oR = 0.2, eR = 0.05, wpR = -0.42, wyR = 0.65, aL = -0.3, oL = 0.9, eL = 0.4 }, "hold" }, { 1.7, {}, "slow" },
		})
	end
	function ENTER.titan(self)
		return act(self, { plant = { 0.5, 1.3 }, steps = { { 0.5, "L", 1 }, { 0.5, "R", 1 } } }, {
			{ 0, { y = 0.1, lean = -0.15, aR = 2.0, oR = 0.35, eR = 0.7 } }, { 0.36, { y = 0.12, lean = -0.2, aR = 2.1, oR = 0.35, eR = 0.7 }, "slow" }, { 0.5, { y = -0.4, lean = 0.3, aR = 1.0, oR = 0.45, eR = 0.3 }, "snap" }, { 0.65, { y = -0.4, lean = 0.32, aR = 1.0, oR = 0.45, eR = 0.3 }, "hold" }, { 1.2, { lean = -0.15, head = 0.1 }, "slow" }, { 1.7, {}, "slow" },
		})
	end

	-- приветствие NPC, когда с ним заговорили
	function ENTER.smith(self)
		local up = { y = 0.02, lean = -0.16, head = 0.15, tw = -0.4, aR = 2.6, oR = 0.35, eR = 0.8, wpR = 1.6 }
		return act(self, { steps = { { 0.62, "R", 0.8 } } }, { { 0 }, { 0.35, up, "slow" }, { 0.48, up, "hold" }, { 0.6, { y = -0.25, lean = 0.3, tw = 0.35, aR = 1.05, oR = 0.05, eR = 0.3, wpR = -0.25 }, "snap" }, { 0.72, { y = -0.25, lean = 0.3, tw = 0.35, aR = 1.05, oR = 0.05, eR = 0.3, wpR = -0.25 }, "hold" }, { 1.0, { lean = -0.12, head = 0.2 }, "over" }, { 1.5, {}, "slow" } })
	end
	function ENTER.navigator(self)
		-- снял бы шляпу, да руки заняты: честь двумя пальцами и поклон
		return act(self, {}, { { 0 }, { 0.3, { aR = 2.35, oR = 0.55, eR = 2.0, iR = 0, tw = -0.15, head = 0.05, lean = -0.06 }, "out" }, { 0.5, { aR = 2.35, oR = 0.55, eR = 2.0, iR = 0, tw = -0.15, head = 0.05, lean = -0.06 }, "hold" }, { 0.65, { aR = 1.7, oR = 0.9, eR = 0.5, iR = 0, tw = 0.2, lean = 0.1, head = 0.1 }, "snap" }, { 1.0, { aR = 1.65, oR = 0.92, eR = 0.45, iR = 0, tw = 0.2, lean = 0.12, head = 0.1 }, "hold" }, { 1.5, {}, "slow" } })
	end
	function ENTER.merchant(self)
		-- развёл руками: смотри, сколько всего
		local wide = { y = -0.1, lean = -0.1, head = 0.2, aL = 1.2, oL = 1.0, eL = 0.4, iL = 0, aR = 1.4, oR = 0.9, eR = 0.4, wpR = 1.5, sL = 0.2, sR = 0.2 }
		return act(self, { steps = { { 0.3, "L", 0.4 } } }, { { 0 }, { 0.18, { y = -0.25, lean = 0.3, aL = 0.9, oL = -0.2, eL = 1.8, aR = 0.9, oR = -0.1, eR = 1.8 }, "slow" }, { 0.36, wide, "over" }, { 0.9, with(wide, { roll = 0.08 }), "hold" }, { 1.4, {}, "slow" } })
	end

	function ENTER.inker(self)
		-- вскинул чёрный кулак и сжал его: вот так будет выглядеть воля
		local fist = { y = -0.08, lean = -0.12, head = 0.12, tw = 0.35, aL = 1.75, oL = 0.35, eL = 1.55, iL = 0, aR = 0.3, oR = 0.8, eR = 1.2, wpR = 0.9, sL = 0.2, sR = 0.2 }
		return act(self, { steps = { { 0.3, "R", 0.5 } } }, { { 0 }, { 0.16, { y = -0.22, lean = 0.28, tw = -0.3, aL = 0.4, oL = 0.1, eL = 2.0, aR = 0.7, eR = 1.6 }, "slow" }, { 0.34, fist, "over" }, { 1.0, with(fist, { roll = -0.06, eL = 1.7 }), "hold" }, { 1.5, {}, "slow" } })
	end

	---------------------------------------------------------------------------
	-- прыжок, полёт и приземление. base: стойка или бег. inAir: точный ответ от Humanoid (Main), без него судим по скорости ступней
	function Rig:life(dt, feet, base)
		local who = self.crewOn or self.titanOn and "titan"
		local up, down, land = JUMP[who], FALL[who], LAND[who]
		if not up or dt <= 0 then
			self.lastY, self.airT, self.airW = nil, 0, 0
			return base
		end
		local y = feet.Position.Y
		local vy = self.lastY and (y - self.lastY) / dt or 0
		self.lastY = y
		if math.abs(vy) > 260 then
			vy = 0 -- телепорт
		end
		self.vy = (self.vy or 0) + (vy - (self.vy or 0)) * math.min(1, dt * 25)
		local fly = math.abs(self.vy) > 13 and self.inAir ~= false or self.inAir and (self.airT or 0) > 0.05
		if fly then
			self.airT = (self.airT or 0) + dt
			self.deep = math.max(self.deep or 0, -self.vy)
		elseif (self.airT or 0) > 0 then
			-- коснулся земли. С маленькой ступеньки не приседает
			if self.airT > 0.18 and self.deep > 22 then
				self.landT, self.landK = 0, clamp(self.deep / 60, 0.45, 1)
				if Rig.onBeat then
					Rig.onBeat(self, "step", self.landK, "L")
					Rig.onBeat(self, "step", self.landK, "R")
				end
			end
			self.airT, self.deep = 0, 0
		end
		local want = fly and self.airT > 0.07 and 1 or 0
		self.airW = (self.airW or 0) + (want - (self.airW or 0)) * math.min(1, dt * (want > 0 and 14 or 11))
		if self.airW > 0.01 then
			-- вверху позы перетекают одна в другую
			local k = clamp((12 - self.vy) / 34, 0, 1)
			local P = mix(with(base, up), with(base, down), k * k * (3 - 2 * k))
			if P.jit and P.jit > 0.4 or who == "bozzo" then
				-- машет руками
				local w = sin(self.phase * 14) * 0.35 * k
				P.aL, P.aR = P.aL + w, P.aR - w
			end
			base = mix(base, P, self.airW)
		end
		if self.landT then
			self.landT += dt
			local u = self.landT / 0.38
			if u >= 1 then
				self.landT = nil
			else
				-- присел сразу, встаёт мягко
				local k = (u < 0.18 and u / 0.18 or 1 - ((u - 0.18) / 0.82) ^ 1.6) * self.landK * (1 - 0.6 * (self.walkW or 0))
				base = mix(base, with(base, land), k)
			end
		end
		return base
	end
	-- получил урон: k 0..1
	function Rig:hurt(k)
		if not self.hurtT or self.hurtT > 0.12 then
			self.hurtT, self.hurtK, self.hurtSide = 0, clamp(k or 1, 0.3, 1.2), -(self.hurtSide or 1)
			self.gust = math.max(self.gust or 0, 0.4)
		end
	end
	local MIRROR = { tw = true, roll = true, yaw = true }
	function Rig:pain(dt, P)
		if not self.hurtT then
			return P
		end
		self.hurtT += dt
		local u = self.hurtT / 0.36
		if u >= 1 then
			self.hurtT = nil
			return P
		end
		local k = (u < 0.14 and u / 0.14 or (1 - (u - 0.14) / 0.86) ^ 2) * self.hurtK * (self.dancing and 0.35 or 1)
		P = table.clone(P)
		for f, v in HURT[self.crewOn or "titan"] or {} do
			P[f] = (P[f] or 0) + v * k * (MIRROR[f] and self.hurtSide or 1)
		end
		return P
	end
	-- босс данжа побеждён: выдохнул и опустился на колено. Одинаково у всех, оружие остаётся в руке
	local function yield(self)
		local knee = { y = -0.6, z = 0.2, lean = 0.75, head = -0.45, tw = 0.2, lL = 1.25, kL = 1.35, lR = -0.35, kR = 1.5, sL = 0.12, sR = 0.12, aL = 0.75, oL = 0.15, eL = 0.5 }
		return act(self, { steps = { { 0.42, "R", 1.2 } } }, { { 0 }, { 0.14, { lean = -0.4, head = 0.4, z = 0.25, oL = 0.9 }, "out" }, { 0.42, knee, "snap" }, { 1.2, with(knee, { lean = 0.85 }), "hold" } })
	end
	-- оглушён: колени подогнулись, руки висят, голова ходит по кругу. t: сколько секунд. Одинаково у всех
	local function dizzy(self, t)
		local keys = { { 0 }, { 0.08, { lean = -0.35, head = 0.5, y = -0.1, aL = 0.5, oL = 0.7, eL = 0.4, tw = 0.25 }, "snap" } }
		local n = math.max(2, math.floor((t - 0.35) / 0.28))
		for i = 1, n do
			local k = i % 2 == 0 and 1 or -1
			table.insert(keys, { 0.2 + (t - 0.4) * i / n, { lean = 0.42 + 0.08 * k, head = -0.35 - 0.12 * k, roll = 0.16 * k, tw = 0.22 * k, y = -0.3, lL = 0.45, kL = 0.75, lR = 0.1, kR = 0.7, sL = 0.16, sR = 0.16, aL = 0.35 - 0.2 * k, oL = 0.25, eL = 0.25 }, "slow" })
		end
		table.insert(keys, { t, {}, "slow" })
		return act(self, { legs = false }, keys)
	end
	-- выбит из боя с мировым боссом: рухнул на колени, рукой держится за землю, тяжело дышит. t: сколько ждёт помощи
	local function down(self, t)
		local low = { y = -0.6, z = 0.15, lean = 0.95, head = 0.3, tw = -0.22, roll = 0.06, lL = 0.5, kL = 2.0, lR = 0.25, kR = 1.85, sL = 0.2, sR = 0.2, aL = 1.15, oL = 0.3, eL = 0.1, iL = 0, aR = 0.7, oR = 0.1, eR = 1.7, iR = 1.0 }
		local keys = { { 0 }, { 0.12, { lean = -0.4, head = 0.5, y = -0.15, aL = 1.2, oL = 1.0, eL = 0.5, aR = 1.0, oR = 1.0, eR = 0.5, kL = 0.6, kR = 0.6 }, "snap" }, { 0.45, low, "in" }, { 0.6, with(low, { lean = 0.8, head = 0.1 }), "out" } }
		for i = 1, math.floor(t / 1.1) do
			local k = i % 2
			table.insert(keys, { 0.6 + i * 1.1, with(low, { lean = 0.88 + 0.12 * k, head = 0.18 + 0.22 * k, roll = 0.06 - 0.05 * k, y = -0.6 }), "slow" })
		end
		table.insert(keys, { math.max(t, 0.6) + 1.2, low, "hold" })
		return act(self, {}, keys)
	end
	-- подняли: рывком встал, кулак в небо
	local function rise(self)
		return act(self, { steps = { { 0.3, "R", 1 } } }, { { 0, { y = -0.6, lean = 0.8, lL = 1.2, kL = 1.4, lR = -0.3, kR = 1.5 } }, { 0.22, { y = 0.5, lean = -0.25, head = 0.45, aL = -0.5, oL = 0.7, eL = 1.2, aR = 2.9, oR = 0.15, eR = 0.1, iR = 0, lL = 0.5, kL = 0.8 }, "out" }, { 0.42, { y = -0.1, lean = -0.15, head = 0.3, aL = -0.3, oL = 0.6, eL = 1.5, aR = 3.0, oR = 0.1, eR = 0.1, iR = 0, sL = 0.25, sR = 0.25 }, "snap" }, { 0.8, { lean = -0.12, head = 0.25, aR = 2.95, oR = 0.12, eR = 0.15, iR = 0, sL = 0.25, sR = 0.25 }, "hold" }, { 1.1, {}, "slow" } })
	end
	local SAME = { fall = yield, dizzy = dizzy, down = down, rise = rise } -- у всех героев одинаковые, обрывают и начатый танец
	-- ЖЕСТЫ ТРЁХ ВОЛЬ (эффекты в client/WillFx). Начатый скилл не обрывают, на ходу работают только руки и корпус
	local WILL = {
		-- сжался, рванул правый кулак перед собой: рука стоит на виду, пока её заливает броня
		iron = function(self)
			local show = { y = -0.12, lean = -0.06, tw = 0.35, head = 0.05, aR = 1.45, oR = 0.45, eR = 1.45, iR = 0, aL = -0.25, oL = 0.6, eL = 1.1, iL = 0, lL = 0.35, kL = 0.3, lR = -0.35, kR = 0.25, sL = 0.22, sR = 0.22 }
			return act(self, { legs = true, free = 0.7, hits = { { 0.26, 0.06, 0.9 } }, steps = { { 0.24, "L", 1.2 } } }, { { 0 }, { 0.2, { y = -0.3, lean = 0.4, tw = -0.45, head = -0.1, aR = 0.5, oR = 0.35, eR = 1.7, aL = 0.7, oL = 0.3, eL = 1.6, lL = 0.5, kL = 0.7, lR = -0.1, kR = 0.6 }, "slow" }, { 0.26, show, "snap" }, { 0.36, with(show, { lean = -0.1 }), "hold" }, { 0.85, with(show, { lean = -0.08, aR = 1.4 }), "slow" }, { 1.2, {}, "slow" } })
		end,
		-- присел боком, одна рука впереди, другая за спиной: ждёт удара
		seer = function(self)
			local low = { y = -0.4, lean = 0.3, tw = -0.5, head = 0.12, aL = 1.15, oL = 0.35, eL = 0.55, aR = -0.55, oR = 0.65, eR = 0.9, iL = 0, iR = 0, lL = 0.75, kL = 0.85, lR = -0.6, kR = 0.65, sL = 0.12, sR = 0.2 }
			return act(self, { legs = true, free = 0.6 }, { { 0 }, { 0.14, { y = 0.05, lean = -0.12, head = 0.3, aL = 0.5, oL = 0.7, eL = 0.3, aR = 0.5, oR = 0.7, eR = 0.3 }, "slow" }, { 0.24, low, "out" }, { 0.8, with(low, { y = -0.44, tw = -0.56 }), "slow" }, { 1.15, {}, "slow" } })
		end,
		-- воля идёт из головы, руки ни при чём: опустил голову, потом рывком поднял взгляд. На каждый толчок (WillFx BEATS) подаётся вперёд грудью
		king = function(self)
			local stare = { y = 0.04, lean = -0.12, head = 0.2, tw = 0, aL = -0.3, oL = 0.42, eL = 0.35, iL = 0, aR = -0.3, oR = 0.42, eR = 0.35, iR = 0, lL = 0.12, lR = -0.12, kL = 0.05, kR = 0.05, sL = 0.24, sR = 0.24 }
			local push = with(stare, { lean = 0.06, head = -0.04, y = -0.06, aL = -0.55, oL = 0.6, aR = -0.55, oR = 0.6 })
			return act(self, { legs = true, free = 1.0, hits = { { 0.16, 0.06, 1 } } }, { { 0 }, { 0.12, { y = -0.14, lean = 0.3, head = -0.5, aL = 0.25, oL = 0.12, eL = 0.9, iL = 0.2, aR = 0.25, oR = 0.12, eR = 0.9, iR = 0.2, kL = 0.3, kR = 0.3, lL = 0.2, lR = 0.1 }, "slow" }, { 0.17, push, "snap" }, { 0.36, stare, "slow" }, { 0.45, push, "snap" }, { 0.66, stare, "slow" }, { 0.75, with(push, { lean = 0.1 }), "snap" }, { 1.05, stare, "slow" }, { 1.45, {}, "slow" } })
		end,
	}
	-- победа и выход. Скилл или шаг прерывают их сразу. dizzy обрывает и начатый замах: оглушённый не бьёт
	function Rig:show(name, t)
		local who = self.crewOn or self.titanOn and "titan"
		local make = SAME[name] or WILL[name] or (name == "win" and WIN or ENTER)[who]
		if name == "down" then
			self.swing = nil
		end
		if not who or not make or self.dancing and not SAME[name] or self.swing then
			return false
		end
		local keys = make(self, t)
		-- выбитый с места не сходит, пока его не поднимут
		keys.free = WILL[name] and keys.free or name == "rise" and 0.45 or name ~= "down" and 0.05 or nil
		Moves.quiet(self)
		self.jab = nil
		self.dancing = { keys = keys, t = 0, stop = keys[#keys][1], show = name }
		return true
	end
	Rig.Life = { JUMP = JUMP, FALL = FALL, LAND = LAND, HURT = HURT, WIN = WIN, ENTER = ENTER }
end
