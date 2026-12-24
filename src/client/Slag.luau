-- SLAG SHOT (Brannok): рука от локтя оплывает магмой и застывает короткой чёрной пушкой. Один выстрел, тяжёлое гранёное ядро уходит в землю,
-- земля вздувается раскалённым пузырём и лопается: плиты в стороны, пять самых больших кусков лавы падают и становятся лужами, лужи остывают от края к середине.
-- Магма тут не горит, а давит изнутри: ни языков пламени, ни высокого столба (он у вулкана в R), ни рыжего света на всю землю. Жар виден только в щелях камня.
-- ready: замах и пушка (она живёт сама и осыпается в конце), burst: выстрел, ядро, пузырь, взрыв и лужи. Время: S.slagFly полёт вместе с пузырём, S.SlagSwell сам пузырь, S.PoolStart куски долетели.
-- Формы из FxSlagMesh: gunN (пластины ствола, последние семь зубья), bore1 (жар внутри), iron1 (ядро), blisN (плиты земли), pud1 и scabN (лужа и её корка), gush1, 2 (низкий всплеск), gob1 (капля с хвостом).
return function(Fx, kit, lib)
	local Slag = {}
	local Forms, Light, Cine, Drop = Fx.Forms, Fx.Light, Fx.Cine, Fx.Drop
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local S, Kit = require(Shared.SkillShapes), require(Shared.FxSlagMesh)
	local ground, flatDir, alive, hold, ss, out3, drop, lie = lib.ground, lib.flatDir, lib.alive, lib.hold, lib.ss, lib.out3, lib.drop, lib.lie
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, BASALT = Enum.Material.Neon, Enum.Material.Basalt
	local hex = Color3.fromHex
	local WHITE, YEL, ORG, RED, WINE, COAL = hex("FFF0B4"), hex("FFC23A"), hex("FF6A14"), hex("D42A08"), hex("5E0F06"), hex("1B1313")
	local STONES = { hex("2C2322"), hex("372B29"), hex("231B1B") }
	local HOTSTONE = hex("6B1A0C") -- земля, которую прожгло снизу
	local FUME, ASH = hex("6A5B54"), hex("3B3230")
	local LOW = kit.QUALITY < 1
	local TAU, HIDE = math.pi * 2, CF(0, 1e4, 0)
	local GUN, TEETH, BLIS, SCAB = Kit.gun, 7, Kit.blis, Kit.scab
	local rng = Random.new()

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	local function many(n, few)
		return LOW and few or n
	end
	local function rnd(a, b)
		return rng:NextNumber(a, b)
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	-- жар: 0 чёрный камень, 0.25 тёмно-красный, 0.5 красный, 0.7 оранжевый, 0.88 жёлтый, 1 жёлто-белый
	local STEPS = { { 0, COAL }, { 0.25, WINE }, { 0.5, RED }, { 0.7, ORG }, { 0.88, YEL }, { 1, WHITE } }
	local function glow(k)
		k = math.clamp(k, 0, 1)
		for i = 2, #STEPS do
			local a, b = STEPS[i - 1], STEPS[i]
			if k <= b[1] then
				return a[2]:Lerp(b[2], (k - a[1]) / (b[1] - a[1]))
			end
		end
		return WHITE
	end
	-- сделать позже по часам кадров: на стоп-кадре ждёт вместе со всем эффектом
	local function after(sec, fn)
		Forms.act(1, {}, function()
			fn()
			return true
		end, sec)
	end
	local function flat(v)
		return V(v.X, 0, v.Z).Magnitude
	end
	local function me(rig)
		return alive(rig) and rig.frames.root * Vector3.zero or nil
	end
	local function shade(color)
		return color:Lerp(rng:NextNumber() < 0.4 and Color3.new(1, 1, 1) or COAL, rnd(0, 0.16))
	end
	-- крошка: камешки летят и падают
	local function crumbs(pos, n, speed, size, color, mat, floor, up)
		for _ = 1, n do
			local a = rnd(0, TAU)
			Forms.fling("cobble" .. rng:NextInteger(1, 3), pos, round(a) * speed * rnd(0.3, 1) + V(0, speed * (up or 0.8) * rnd(0.6, 1.2), 0), size * rnd(0.5, 1.4), shade(color), { mat = mat, g = 85, floor = floor, life = rnd(0.5, 0.85) })
		end
	end
	-- прожжённое место: чёрная клякса, в середине гаснет капля жара
	local function scorch(at, size, life)
		local rot = ANG(0, rnd(0, TAU), 0)
		Forms.stay("pud1", at + V(0, 0.02, 0), rot, V(size, 0.16, size), COAL, life, { grow = 0.12, mat = BASALT })
		Forms.stay("pud1", at + V(0, 0.05, 0), rot, V(size * 0.55, 0.18, size * 0.55), ORG, life * 0.6, { grow = 0.08, mat = NEON })
	end
	-- пар: прозрачные клубы, а не камни
	local function steam(pos, n, size, speed)
		kit.puff(pos, n, { texture = kit.PUFF, color = FUME, color2 = ASH, size = size, size2 = size * 2.6, tr = 0.55, life = 0.8, speed = speed, up = 5 })
	end
	-- брызги лавы: густые, оранжевые и красные, без жёлтых искр
	local function spit(g, n, speed, size, up)
		for _ = 1, n do
			local d = round(rnd(0, TAU))
			drop(g + d * 0.6 + V(0, 0.4, 0), d * speed * rnd(0.3, 1) + V(0, speed * up * rnd(0.6, 1.25), 0), size * rnd(0.6, 1.4), { hot = rnd(0.28, 0.46), floor = g.Y })
		end
	end
	local function feel(pos, shake, stop, focus)
		Fx.addShake(shake, pos)
		if focus then
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
		end
	end

	---------------------------------------------------------------------------
	-- ПУШКА. Ноль в локте, ствол вдоль предплечья, под конец доворачивается точно на цель. Работает на скине и на модели: место берём от кисти
	local function newGun(rig, wind, aim, floor)
		local gun = { shed = wind + 1.0, kick = 0, lit = 0 }
		local bore, core, melted = hold("bore1", RED), hold("ball1", YEL), hold("melt1", RED)
		local list, info, hang = { bore, core, melted }, {}, {}
		for i = 1, GUN do
			local m, tooth = Forms.mid("gun" .. i), i > GUN - TEETH
			local h = hold("gun" .. i, STONES[i % 3 + 1], BASALT)
			h.free = true
			table.insert(list, h)
			-- пластины растут от локтя к дулу, зубья смыкаются последними
			local far = math.clamp((0.4 - m.Z) / 2.6, 0, 1)
			info[i] = {
				h = h, name = "gun" .. i, m = m, out = V(m.X, m.Y, 0).Unit, tooth = tooth, stone = STONES[i % 3 + 1],
				born = wind * (tooth and 0.66 + 0.02 * (i % 3) or 0.16 + 0.36 * far + rnd(0, 0.07)), len = wind * (tooth and 0.17 or 0.24),
				fall = 0.3 * (1 - far) + rnd(0, 0.07), turn = rnd(-1.2, 1.2),
			}
		end
		-- тяжёлые капли тянутся вниз с предплечья и отрываются
		for i = 1, many(4, 2) do
			hang[i] = { h = hold("gob1", i % 2 == 0 and ORG or RED), t0 = (i - 1) * 0.05, z = -0.5 * i, x = i % 2 == 0 and 0.3 or -0.25 }
			table.insert(list, hang[i].h)
		end
		local dripAt, spots, mine = 0, 0, rig.dancing
		Forms.act(wind + 4, list, function(t, _, dt)
			if not alive(rig) then
				return true
			end
			-- начал другое движение: пушка осыпается сразу
			if rig.dancing ~= mine and t > 0.05 then
				gun.shed = math.min(gun.shed, t)
			end
			local hand = rig.frames.fistR
			local ax, gs = -hand.UpVector, rig.scale
			local want = aim - hand.Position
			if want.Magnitude > 1 then
				local a = math.acos(math.clamp(ax:Dot(want.Unit), -1, 1))
				local turn = ss(wind * 0.45, wind * 0.9, t) * (1 - ss(gun.shed - 0.3, gun.shed, t)) * math.min(1, 0.4 / math.max(a, 0.01))
				ax = ax:Lerp(want.Unit, turn).Unit
			end
			gun.kick = math.max(0, gun.kick - dt * 5)
			local kick = gun.kick * gun.kick
			local cf = CFrame.lookAt(hand.Position, hand.Position + ax, hand.LookVector) * CF(0, 0, (1.0 + 0.5 * kick) * gs)
			gun.cf, gun.mouth, gun.axis = cf, cf * V(0, 0, -2.7 * gs), ax
			-- жар: рука плавится, перед выстрелом нутро белеет, потом остывает
			local shed = t - gun.shed
			gun.lit = math.max(0, gun.lit - dt * 1.3)
			local melt = ss(0, wind * 0.3, t)
			local hot = 0.3 + 0.28 * melt + 0.37 * ss(wind * 0.7, wind, t)
			if t > wind then
				hot = 0.42 + 0.58 * gun.lit - 0.42 * ss(wind + 0.5, gun.shed + 0.2, t)
			end
			local gone = ss(0.18, 0.5, shed)
			-- сначала рука просто оплыла, потом внутри встаёт гладкое жерло, а наплыв прячется под пластинами
			local fat = (0.55 + 0.45 * ss(wind * 0.3, wind * 0.6, t)) * (1 - 0.45 * gone)
			Forms.put(bore, (gone >= 1 or t < wind * 0.3) and HIDE or cf, V(fat, fat, 1 - 0.3 * gone) * gs)
			Forms.paint(bore, glow(hot))
			local ooze = (0.62 + 0.42 * melt) * (1 - 0.35 * ss(wind * 0.5, wind * 0.75, t))
			Forms.put(melted, t > wind * 0.8 and HIDE or cf * CF(0, 0, -0.9 * (1 - melt) * gs), V(ooze * (1 + 0.04 * math.sin(t * 31)), ooze * (1 + 0.05 * math.sin(t * 24)), 0.35 + 0.65 * melt) * gs)
			Forms.paint(melted, glow(hot - 0.08))
			for _, g in hang do
				local u = (t - g.t0) / (wind * 0.36)
				local z = u > 0 and t < wind * 0.72 and u % 1 or 0
				local at = cf * V(g.x * gs, 0, g.z * gs)
				Forms.put(g.h, z > 0 and CFrame.lookAt(at - V(0, (0.45 + 0.75 * z) * gs, 0), at - V(0, 9, 0), ax) or HIDE, V(0.62 - 0.2 * z, 0.62 - 0.2 * z, 0.7 + 1.1 * z) * gs)
			end
			local eye = ss(wind * 0.35, wind * 0.6, t) * (1 - ss(-0.3, 0.1, shed))
			Forms.put(core, eye > 0 and cf * CF(0, 0, -2.0 * gs) or HIDE, V(1.35 * eye, 1.35 * eye, 0.7) * gs)
			Forms.paint(core, glow(hot + 0.2))
			for i, p in info do
				if p.off then
					continue
				end
				if shed >= p.fall then
					p.off = true
					Forms.put(p.h, HIDE, Vector3.one)
					if not LOW or i % 2 == 0 then
						local at = cf * CF(p.m * gs)
						Forms.fling(p.name, at.Position, cf:VectorToWorldSpace(p.out) * rnd(1.5, 4) + V(0, rnd(0, 3), 0), V(gs, gs, gs), p.stone:Lerp(ASH, 0.4), { cf = at, mat = BASALT, g = 70, spin = 7, floor = floor, life = rnd(0.55, 0.8) })
					end
					continue
				end
				local u = (t - p.born) / p.len
				if u <= 0 then
					continue
				end
				-- выдавило из лавы наружу, повернулась и захлопнулась на место
				local q = math.min(1, u)
				local grow = 0.3 + 0.7 * out3(q * 1.3)
				local off = (p.tooth and 0.55 or 0.75) * math.sin(math.min(1, q) * math.pi) ^ 0.8 * (1 - 0.35 * q) + (p.tooth and 0.06 or 0.18) * kick + 0.05 * ss(-0.35, 0, shed)
				local lean = (1 - q) ^ 2 * (p.tooth and 1.1 or 0.7) + (p.tooth and 0.03 or 0.09) * kick
				local side = p.out:Cross(V(0, 0, 1))
				local at = cf * CF((p.m + p.out * off) * gs) * CFrame.fromAxisAngle(side, -lean) * ANG(0, 0, p.turn * (1 - q) ^ 2)
				Forms.put(p.h, at, V(gs, gs, gs) * grow)
				Forms.paint(p.h, glow(0.34):Lerp(p.stone, ss(0.3, 1.5, u)))
			end
			-- капает: сначала с кисти густо, потом изредка с губы
			if t >= dripAt and hot > 0.3 and shed < 0 then
				local early = t < wind * 0.55
				dripAt = t + (early and many(0.05, 0.12) or many(0.22, 0.4)) * rnd(0.8, 1.3)
				local at = cf * V(rnd(-0.4, 0.4) * gs, -0.5 * gs, (early and rnd(-2, -0.6) or rnd(-2.7, -1.9)) * gs)
				local g = ground(at)
				drop(at, V(rnd(-1, 1), -1, rnd(-1, 1)), rnd(0.24, 0.42) * gs, { hot = 0.38, floor = g.Y, g = 60 })
				if spots < many(6, 2) and at.Y > g.Y then
					spots += 1
					after(math.sqrt(2 * (at.Y - g.Y) / 60), function()
						scorch(g, rnd(0.45, 0.8) * gs, 1.8)
						steam(g + V(0, 0.2, 0), 1, 0.5 * gs, 2)
					end)
				end
			end
			return shed > 0.6
		end)
		return gun
	end

	---------------------------------------------------------------------------
	-- ЛУЖА: упал кусок лавы и растёкся. Каждый кусок лежит на своём блоке и падает вместе с ним. Корка нарастает от края к середине, в конце крошится
	local function newPool(o)
		local c, turn, r = ground(o.c), ANG(0, rnd(0, TAU), 0), o.r
		local p = { till = os.clock() + o.life }
		local list, cells = {}, {}
		local function cell(h, off, d, g)
			local e = { hot = h, off = off, d = d, y = g.Y, seed = rnd(0, 9), stone = STONES[rng:NextInteger(1, 3)] }
			e.drop = Drop.add({ pos = g, move = function(dy)
				e.y += dy
			end, land = function(speed)
				if speed > 16 and not LOW then
					spit(V(c.X + e.off.X, e.y, c.Z + e.off.Z), 1, 7, 0.4, 1)
				end
			end })
			table.insert(cells, e)
			return e
		end
		if LOW then
			local e = cell(hold("pud1", RED), Vector3.zero, 0.6, c)
			e.lid = hold("scabs", STONES[1], BASALT)
			list = { e.hot, e.lid }
		else
			for i = 1, SCAB do
				local m = Forms.mid("scab" .. i)
				local off = turn * V(m.X, 0, m.Z) * r
				local g = ground(c + off)
				-- упёрлась в стену: тут лавы нет
				if g.Y < c.Y + 1.5 then
					local e = cell(hold("scab" .. i, RED), off, math.min(1, V(m.X, 0, m.Z).Magnitude / 0.66), g)
					e.lid = hold("scab" .. i, STONES[1], BASALT)
					e.hot.free, e.lid.free = true, true
					table.insert(list, e.hot)
					table.insert(list, e.lid)
				end
			end
		end
		if #cells == 0 then
			return p
		end
		local mid = cells[1]
		local warm, core, bub = not LOW and hold("pud1", ORG) or nil, hold("pud1", YEL), (not LOW or o.first) and hold("ball1", YEL) or nil
		for _, h in { warm or core, warm and core or bub, warm and bub or nil } do
			table.insert(list, h)
		end
		local lamp = o.first and lib.part(Vector3.one * 0.1, CF(c + V(0, 1.4, 0)), RED, 1) or nil
		local bulb
		if lamp then
			bulb = Instance.new("PointLight")
			bulb.Color, bulb.Range, bulb.Brightness, bulb.Shadows = RED, 11, 0, false
			bulb.Parent = lamp
		end
		local f, tick, pulse, popAt, spot = 0, 0, 0, nil, Vector3.zero
		Forms.act(o.life + 6, list, function(t, _, dt)
			local over = os.clock() - p.till
			if over >= 0.75 then
				for _, e in cells do
					e.drop.dead = true
				end
				if lamp then
					lamp:Destroy()
				end
				return true
			end
			-- f: насколько остыла. Лужу погасили раньше срока: корка догоняет быстро, но не рывком
			f += (math.clamp(1 + over / o.life, 0, 1) - f) * math.min(1, dt * 8)
			local bye = ss(0.12, 0.7, over)
			local wide = 0.4 + 0.6 * Forms.over(math.min(1, t / 0.32))
			pulse = math.max(0, pulse - dt * 2.6)
			if math.floor(t / S.BurnTick) > tick and over < -0.2 then
				-- тик урона: лужа вздулась и лопнула каплями
				tick += 1
				pulse, popAt = 1, f < 0.6 and t + 0.2 or popAt
				spot = round(rnd(0, TAU)) * r * rnd(0.05, 0.3) * (1 - 0.6 * f)
			end
			for _, e in cells do
				local at = V(c.X + e.off.X * wide, e.y, c.Z + e.off.Z * wide)
				local cold = LOW and ss(0.04, 0.7, f) or ss(0.02 + 0.74 * (1 - e.d), 0.2 + 0.74 * (1 - e.d), f)
				local size = r * wide
				Forms.put(e.hot, CF(at + V(0, 0.03, 0)) * turn, V(size * 1.1, (0.3 + 0.12 * pulse) * (1 - bye), size * 1.1))
				Forms.paint(e.hot, glow((0.34 + 0.3 * (1 - e.d) + 0.05 * math.sin(t * 3 + e.seed) + 0.16 * pulse) * (1 - (LOW and 0.25 or 0.5) * cold) * (1 - ss(-0.4, 0.15, over))))
				if cold > 0.02 then
					local lid = LOW and size or size * (0.35 + 0.65 * cold)
					Forms.put(e.lid, CF(at + V(0, (LOW and 0.02 + 0.13 * cold or 0.12) + 0.1 * pulse * e.d - 0.1 * bye, 0)) * turn * ANG(0.05 * math.sin(e.seed) * pulse, 0, 0.05 * pulse), V(lid, 0.42 * (0.3 + 0.7 * cold) * (1 - bye), lid) * (1 - 0.3 * bye))
					Forms.paint(e.lid, glow(0.45):Lerp(e.stone, ss(0.2, 1, cold)))
				else
					Forms.put(e.lid, HIDE, Vector3.one)
				end
				-- корка треснула: из-под неё сыплется крошка
				if over > 0.1 and not e.broke then
					e.broke = true
					crumbs(at + V(0, 0.3, 0), many(1, 3), 5, 0.42, e.stone, BASALT, at.Y, 1)
				end
			end
			-- раскалённая середина сжимается, пока корка идёт от края
			local rest = (1 - f) ^ 0.7
			local at = V(c.X, mid.y, c.Z)
			if warm then
				Forms.put(warm, rest > 0.05 and CF(at + V(0, 0.12, 0)) * turn * ANG(0, 1, 0) or HIDE, V(r * 0.62 * rest * wide, 0.2 + 0.1 * pulse, r * 0.62 * rest * wide))
				Forms.paint(warm, glow(0.62 + 0.12 * pulse - 0.12 * f))
			end
			local z = r * (LOW and 0.5 or 0.36) * rest * wide
			Forms.put(core, rest > 0.08 and CF(at + V(0, LOW and 0.2 + 0.26 * ss(0.04, 0.7, f) or 0.17, 0)) * turn * ANG(0, 2.1, 0) or HIDE, V(z, 0.2 + 0.12 * pulse, z))
			Forms.paint(core, glow(0.86 + 0.14 * pulse - 0.2 * f))
			if bub then
				local u = popAt and 1 - (popAt - t) / 0.2 or 1
				if u < 1 then
					local b = math.clamp(r / 3, 0.7, 1.5) * 1.25 * (1 - f) * math.sin(u * 1.5)
					Forms.put(bub, CF(at + spot + V(0, 0.1, 0)), V(b, b * 0.9, b))
					Forms.paint(bub, glow(0.6 + 0.3 * u))
				elseif popAt then
					popAt = nil
					Forms.put(bub, HIDE, Vector3.one)
					spit(at + spot, 1, 7, 0.36, 1.2)
				end
			end
			if bulb then
				lamp.CFrame, bulb.Brightness = CF(at + V(0, 1.4, 0)), (1 + 0.5 * pulse) * (1 - f) * wide
			end
		end)
		return p
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Slag.ready(c, s, wind, heroId, feet, focus)
		local rig = c.rig
		local stand = rig.frames.root * Vector3.zero
		local to = ground(s.a)
		-- стреляет почти под себя: смотрит туда же, куда и смотрел
		if flat(s.a - stand) < 1.2 then
			c.dir = flatDir(rig.frames.root.LookVector)
		end
		-- на сколько опустить или поднять руку
		local from = rig.frames.torso * V(1.4 * rig.scale, 0.6 * rig.scale, 0)
		local pitch = math.atan2(to.Y - from.Y, math.max(0.6, flat(to - from)))
		rig:dance("slag", wind, c.dir, { pitch = pitch })
		if focus then
			Cine.hold(-4, wind)
		end
		c.gun = newGun(rig, wind, to, feet.Y)
		-- пластины сомкнулись
		after(wind * 0.8, function()
			if alive(rig) then
				Fx.heroSound(heroId, "k1", feet)
				crumbs(c.gun.mouth, many(4, 1), 6, 0.3 * rig.scale, STONES[1], BASALT, feet.Y, 0.6)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- ЯДРО: чёрный камень, в трещинах жар, за ним тянется густая лава и отрывается каплями
	local function shot(from, to, size, sec, floor)
		local list = { hold("ball1", YEL), hold("iron1", STONES[1], BASALT), hold("ball1", ORG), hold("ball1", RED), not LOW and hold("ball1", RED) or nil }
		local d = to - from
		local go = d.Magnitude > 0.05 and d.Unit or V(0, -1, 0)
		local high, dripAt, spin = math.min(1.3, d.Magnitude * 0.06), 0, rng:NextUnitVector()
		local function way(t)
			local f = math.clamp(t / sec, 0, 1)
			return from + d * f + V(0, math.sin(f * math.pi) * high, 0)
		end
		Forms.act(sec + 0.07, list, function(t)
			local f = math.min(1, t / sec)
			-- долетело и уходит в землю целиком
			local deep = math.max(0, t - sec) / 0.07
			local pos = way(t) + go * size * deep
			local s = size * (0.66 + 0.34 * ss(0, 0.07, t))
			local dir = (d / sec + V(0, math.cos(f * math.pi) * math.pi * high / sec, 0)).Unit
			local rot = CFrame.fromAxisAngle(spin, 0.6 + t * 5)
			Forms.put(list[1], CF(pos) * rot, V(s, s, s) * 0.87)
			Forms.paint(list[1], glow(0.78 + 0.12 * math.sin(t * 40)))
			Forms.put(list[2], CF(pos) * rot, V(s, s, s))
			for i = 3, 5 do
				if list[i] then
					-- отстают всё дальше, вытянуты вдоль пути и чуть провисают
					local at = way(t - (i == 3 and 0.026 or i == 4 and 0.06 or 0.105)) - V(0, 0.18 * (i - 3), 0)
					local w = s * (i == 3 and 0.74 or i == 4 and 0.5 or 0.28)
					Forms.put(list[i], f < 1 and kit.look(at, dir) or HIDE, V(w, w, w * 1.45))
					Forms.paint(list[i], glow(0.74 - 0.13 * (i - 3)))
				end
			end
			if t >= dripAt and f < 1 then
				dripAt = t + many(0.045, 0.09)
				drop(pos - dir * s * 0.4 + rng:NextUnitVector() * s * 0.3, dir * rnd(5, 14) + V(rnd(-3, 3), rnd(-3, 2), rnd(-3, 3)), rnd(0.3, 0.6) * s / 3, { hot = 0.38, floor = floor })
			end
		end)
	end

	-- ПУЗЫРЬ: земля просела, вздулась двумя толчками, в щелях между плитами лава. Отдаёт плиты: взрыв раскидает их с тех же мест
	local function swell(to, R, k, near, sec, calm)
		local turn, plates = ANG(0, rnd(0, TAU), 0), {}
		local list = { hold("dome1", RED), hold("dome1", YEL) }
		for i = 1, BLIS do
			local m = Forms.mid("blis" .. i)
			local off = turn * V(m.X, 0, m.Z)
			local g = ground(to + off * R)
			if g.Y < to.Y + 1.2 then
				local color, mat = kit.stuff(g)
				local h = hold("blis" .. i, color, mat)
				h.free = true
				local p = { h = h, name = "blis" .. i, at = g, off = off, far = off.Magnitude, color = shade(color), mat = mat, m = m, seed = rnd(0.85, 1.15), calm = near and 0.2 + 0.8 * ss(1.5, 5.5, flat(near - g)) or 1 }
				table.insert(plates, p)
				table.insert(list, h)
			end
		end
		local high = 2.9 * k * calm
		Forms.act(sec, list, function(t)
			local u = t / sec
			local b = 0.55 * ss(0.12, 0.45, u) + 0.45 * ss(0.58, 0.96, u) - 0.07 * math.sin(math.min(1, u / 0.2) * math.pi)
			-- бугор 1 - r * r: край остаётся на земле, середина встаёт
			Forms.put(list[1], CF(to - V(0, 0.32, 0)) * turn, V(R * 0.97, math.max(0.1, high * b + 0.32), R * 0.97))
			Forms.paint(list[1], glow(0.36 + 0.24 * u))
			Forms.put(list[2], CF(to - V(0, 0.24, 0)) * turn, V(R * 0.6, math.max(0.1, high * b + 0.2), R * 0.6))
			Forms.paint(list[2], glow(0.66 + 0.34 * u))
			for _, p in plates do
				local up = high * b * (1 - p.far * p.far) * p.calm * p.seed
				local side = p.far > 0.01 and V(p.off.Z, 0, -p.off.X).Unit or Vector3.xAxis
				p.cf = CF(p.at + V(0, up, 0) + p.off * 0.1 * math.max(0, up)) * CFrame.fromAxisAngle(side, 0.95 * math.atan(2 * p.far * high * b * p.calm / R)) * turn
				p.size = V(R, 2.2 * k, R)
				Forms.put(p.h, p.cf * CF(0, -0.28 * k + 0.05, 0), p.size)
				p.now = p.color:Lerp(HOTSTONE, 0.9 * ss(0.05, 0.75, u) * (1 - 0.35 * p.far))
				Forms.paint(p.h, p.now)
			end
		end)
		return plates
	end

	-- КУСОК ЛАВЫ летит по дуге точно туда, где будет лужа
	local function chunk(from, s, size, high, sec)
		local to, look = ground(s.a), 0
		local list = { hold("ball1", ORG), hold("crust2", STONES[1], BASALT), not LOW and hold("ball1", ORG) or nil, not LOW and hold("ball1", RED) or nil }
		local rot, axis, last, dripAt = ANG(rnd(0, 6), rnd(0, 6), 0), rng:NextUnitVector(), from, 0
		local function arc(q)
			return from:Lerp(to, q) + V(0, 4 * high * q * (1 - q), 0)
		end
		Forms.act(sec, list, function(t, q, dt)
			-- взрыв сломал блоки: место, куда падать, могло уйти вниз
			if t > look then
				look = t + 0.08
				to = ground(s.a)
			end
			local pos = arc(q)
			local v = pos - last
			last = pos
			local z = size * (0.55 + 0.45 * ss(0, 0.25, q))
			local spin = CFrame.fromAxisAngle(axis, t * 6) * rot
			Forms.put(list[1], CF(pos) * spin, V(z, z, z) * 0.96)
			Forms.paint(list[1], glow(0.82 - 0.14 * q))
			Forms.put(list[2], CF(pos) * spin, V(z, z, z))
			for i = 3, 4 do
				-- густая нить рвётся на капли: они отстают и тяжело провисают
				local late = q - 0.1 * (i - 2) - 0.04
				if list[i] then
					local w = z * (i == 3 and 0.56 or 0.36) * (1 - 0.5 * q)
					Forms.put(list[i], late > 0 and CF(arc(late) - V(0, 0.35 * (i - 2) * q, 0)) or HIDE, V(w, w * 1.15, w))
				end
			end
			if t >= dripAt then
				dripAt = t + many(0.1, 0.2)
				drop(pos, v / math.max(dt, 0.01) * 0.3, z * rnd(0.16, 0.26), { hot = 0.38, floor = to.Y })
			end
		end)
	end

	-- ВСПЛЕСК: лава густая, встаёт низкой тяжёлой короной и валится наружу
	local function gush(base, R, high)
		for i, l in { { "gush1", RED, 1, 1 }, { "gush1", ORG, 0.84, 0.9 }, { "gush2", YEL, 0.6, 0.8 } } do
			if not (LOW and i == 2) then
				local h, turn = hold(l[1], l[2]), ANG(0, rnd(0, TAU), 0)
				Forms.act(0.62, { h }, function(t, q)
					local up = Forms.over(math.min(1, 0.25 + t / 0.13)) * (1 - ss(0.38, 1, q))
					local w = R * l[3] * (0.36 + 0.62 * out3(q * 1.15))
					Forms.put(h, CF(base.p - V(0, 0.25, 0)) * turn, V(w, math.max(0.08, high * l[4] * up), w))
					Forms.paint(h, l[2]:Lerp(WINE, ss(0.45, 1, q) * 0.8))
				end)
			end
		end
	end

	---------------------------------------------------------------------------
	-- УДАР
	function Slag.burst(shapes, c, heroId, focus)
		local s, rig = shapes[1], c and c.rig
		local k = math.clamp(s.r / 5.5, 0.8, 2)
		local to = ground(s.a)
		local fly = math.max(0.06, s.t - S.SlagSwell)
		local gun = c and c.gun
		local from = alive(rig) and gun and gun.mouth or s.a + V(0, 6, 0)
		local go = (to - from).Magnitude > 0.1 and (to - from).Unit or V(0, -1, 0)
		if focus then
			-- стоп-кадр выстрела не сдвигает взрыв от урона
			Fx.sync(s.t)
			Cine.punch(4)
		end

		-- ВЫСТРЕЛ: короткая вспышка в жерле, кольцо поперёк ствола, чёрная окалина
		if gun then
			gun.kick, gun.lit = 1, 1
		end
		Light.flare(from, 4.4 * k, ORG, 0.12, { long = 0.6 })
		Light.ripple(kit.look(from + go * 0.7, go) * ANG(math.pi / 2, 0, 0), 0.9 * k, 3.4 * k, 0.4 * k, YEL, 0.2)
		for _ = 1, many(7, 3) do
			local d = (go * 1.2 + rng:NextUnitVector()).Unit
			Forms.fling("shard" .. rng:NextInteger(1, 3), from + d * 0.8, d * rnd(14, 28) + V(0, 4, 0), rnd(0.6, 1.1) * k, STONES[rng:NextInteger(1, 3)], { mat = BASALT, g = 80, floor = to.Y, life = rnd(0.4, 0.65) })
		end
		steam(from + go * 0.8, many(5, 2), 1.1 * k, 6)
		after(0.035, function()
			feel(from, 0.35, 0.05, focus)
		end)
		shot(from, to, 3.8 * k, fly, to.Y)

		-- ПОПАДАНИЕ: ядро ушло в землю, вокруг тёмно-красные трещины, земля вздувается
		local plates, near, calm
		after(fly, function()
			near = me(rig)
			calm = near and 0.4 + 0.6 * ss(1.5, 6.5, flat(near - to)) or 1
			local color, mat = kit.stuff(to)
			crumbs(to + V(0, 0.4, 0), many(9, 3), 15, 0.75 * k, color, mat, to.Y)
			Forms.cracks(to, 8, s.r * 1.25, s.t - fly + 0.25, COAL, RED)
			plates = swell(to, s.r * 0.86, k, near, s.t - fly, calm)
			Fx.addShake(0.25, to)
			if focus then
				-- мир темнеет чуть-чуть: видно, что светится земля, а не экран
				Cine.night(0.4, s.t - fly + 0.3, hex("1A0B08"))
			end
			Fx.heroSound(heroId, "u1", to)
		end)

		-- ВЗРЫВ ровно в миг урона
		after(s.t, function()
			local base = lie(to, 1.2)
			for i, p in plates or {} do
				if p.cf and not (LOW and i % 2 == 0) then
					local d = p.far > 0.01 and p.off.Unit or Vector3.zero
					-- в сторону экрана летят слабее: не закрывают картинку
					local cam = workspace.CurrentCamera
					local push = cam and d:Dot(flatDir(cam.CFrame.Position - to)) > 0.4 and 0.55 or 1
					Forms.fling(p.name, p.cf.Position, d * push * rnd(15, 27) * k ^ 0.5 + V(0, rnd(11, 21) * (0.5 + 0.5 * p.calm), 0), p.size, p.now, { cf = p.cf, mat = p.mat, g = 85, spin = 9, floor = to.Y, life = rnd(0.7, 1.05) })
				end
			end
			gush(base, s.r, 3.7 * k * calm)
			local sec = nil
			for _, b in shapes do
				if b.burn == 1 then
					sec = b.t - s.t
					chunk(to + V(0, 0.8, 0), b, 2.5 * k * math.clamp(b.r / 3, 0.8, 1.3) * (0.65 + 0.35 * calm), rnd(3, 4.4) * k * (0.2 + 0.8 * calm), sec)
				end
			end
			-- средние куски и чёрная корка
			spit(to, many(9, 4), 19, 0.55 * k, 0.8)
			for i = 1, many(9, 3) do
				local d = round(i * 2.4 + rnd(-0.4, 0.4))
				Forms.fling("cobble" .. (i % 3 + 1), to + d * 1.5 * k + V(0, 1, 0), d * rnd(10, 24) + V(0, rnd(12, 22), 0), rnd(0.7, 1.4) * k, STONES[i % 3 + 1], { mat = BASALT, g = 80, floor = to.Y, life = rnd(0.6, 1) })
			end
			Light.flare(to + V(0, 1, 0), s.r * 1.1, ORG, 0.12, { long = 0.7 })
			Light.ripple(function()
				return CF(base.p + V(0, 0.3, 0))
			end, s.r * 0.6, s.r * 1.3, 0.5 * k, RED, 0.3)
			steam(to + V(0, 1, 0), many(9, 3), 1.8 * k * calm, 12)
			kit.light(to + V(0, 1.5, 0), RED, 11 * k, 1.6, 0.4)
			after(0.035, function()
				feel(to, 0.7, 0.07, focus)
				if focus then
					Cine.punch(5)
				end
			end)
			Fx.heroSound(heroId, "h1", to)
		end)

		-- ЛУЖИ
		local group, first = lib.newGroup(rig), nil
		for _, b in shapes do
			if b.burn == 1 then
				local lead = first == nil
				first = first or b
				after(b.t, function()
					if group.on then
						group.till = os.clock() + (b.till - b.t)
						group.list[b.pool] = newPool({ c = b.a, r = b.r * 1.06, life = b.till - b.t, first = lead })
						spit(ground(b.a), many(2, 1), 11, 0.4 * k, 0.8)
						if lead then
							Fx.addShake(0.2, b.a)
						end
					end
				end)
			end
		end
		if first then
			local loop
			Forms.act(first.till - first.t + 1, {}, function(t)
				loop = loop or Fx.heroLoop(heroId, "b1", first.a)
				if t >= first.till - first.t or not group.on then
					Fx.fadeLoop(loop, 0.8)
					return true
				end
			end, first.t)
		end
	end

	return Slag
end
