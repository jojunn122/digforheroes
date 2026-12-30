-- DOZEN CINDERS (Brannok): растущий вулкан. Он поднимает одну ладонь, и магма у его ног капает вверх, в небо.
-- Под прицелом земля вспухает, оттуда лезет вулкан. Глыбы падают с неба, врастают в склон, и каждая толкает его выше. Растёт он одной пружиной, толчки её только подгоняют: ярус выходит из жерла прошлого яруса.
-- Потом тишина: жар гаснет, склоны дрожат. Самая большая глыба забивает жерло, он сжимается, и ровно в миг урона бьёт столб густой лавы. Она валится по склонам, пока идут последние удары, чернеет, и вулкан осыпается.
-- Глыбы падают туда, где урон. Прицел увели: они строят новый, малый вулкан там, куда упали. Прицел под ногами: вулкан меньше и встаёт за героем.
-- Формы из FxVolcanoMesh: volcN (корка яруса), hearthN (лава под ней), runAN и runBN (потоки сверху вниз), bombN (глыба). Радиус подошвы 1, высота 1.
return function(Fx, kit, lib)
	local Volcano = {}
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local ground, flatDir, alive, hold, ss, out3, lie = lib.ground, lib.flatDir, lib.alive, lib.hold, lib.ss, lib.out3, lib.lie
	local gob, heave, glow, crumbs, dust = lib.gob, lib.heave, lib.glow, lib.crumbs, lib.dust
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, BASALT = Enum.Material.Neon, Enum.Material.Basalt
	local hex = Color3.fromHex
	local WHITE, YEL, ORG, RED, WINE, COAL = hex("FFF0B4"), hex("FFC23A"), hex("FF6A14"), hex("D42A08"), hex("5E0F06"), hex("1B1313")
	local SOOT, ASH, DARK, SMOG = hex("2A1F1D"), hex("4A3F3B"), hex("1C0705"), hex("5A4B46")
	local LOW = kit.QUALITY < 1
	local UP, TAU, HIDE = Vector3.yAxis, math.pi * 2, CF(0, 1e4, 0)
	local rng = Random.new()
	local WIDE, TALL = 11, 13 -- подошва и высота полного вулкана: втрое выше героя, широкий. Над ним на экране должен поместиться столб
	local PLUG = 0.13 -- глыба в жерле столько держит лаву до взрыва
	-- когда ярус вылезает: доли роста, и сколько он высотой (как в fx_forms, STAGES)
	local STAGES = { { 0, 0.4, 0.46 }, { 0.26, 0.74, 0.41 }, { 0.56, 1, 0.38 } }
	local list = {}

	local function many(n, few)
		return LOW and few or n
	end
	local function rnd(a, b)
		return rng:NextNumber(a, b)
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	local function flat(p)
		return V(p.X, 0, p.Z)
	end
	-- высота склона на расстоянии q от середины (обе доли): обратная к CONE в fx_forms
	local function slope(q)
		return 1 - math.clamp((q - 0.2) / 0.8, 0, 1) ^ (1 / 1.7)
	end

	---------------------------------------------------------------------------
	-- ВУЛКАН. g: насколько вырос (пружина к want), sq: сжался или вытянулся от толчка, heat: жар в трещинах
	local function cone(v, hit, center, size, quick)
		local floor = ground(center) or center
		-- камера смотрит круто вниз (узкая яма): вулкан ниже и уже, иначе жерло и столб уходят за верх экрана
		local low = v.steep
		local c = {
			v = v, hit = flat(hit), at = floor, y0 = floor.Y, base = lie(floor, v.till + 1.6 - v.t), R = WIDE * size * (1 - 0.32 * low), H = TALL * size * (1 - 0.36 * low), size = size * (1 - 0.25 * low),
			g = 0, vel = 0, want = quick and 0.3 or 0.2, pull = quick and 13 or 5.5, sq = 0, sv = 0, heat = 0.62, flash = 0, t = 0, turn = rnd(0, TAU), rocks = {},
			tiers = {}, runs = {}, small = size < 0.5, lid = hold("scabs", COAL, BASALT), pit = 0, sunk = 0, wide = 0.5,
		}
		for i = c.small and 2 or 1, 3 do
			c.tiers[i] = { crust = hold("volc" .. i, COAL, BASALT), core = hold("hearth" .. i, ORG), lean = V(rnd(-1, 1), 0, rnd(-1, 1)) * 0.2, fall = 0 }
		end
		Forms.cracks(floor, many(9, 6), c.R * 1.15, 2.4, COAL, ORG)
		table.insert(v.cones, c)
		return c
	end
	local function jolt(c, k)
		c.sv -= 2.6 * k
		c.flash = math.min(1, c.flash + 0.5 * k)
	end
	local function crater(c)
		return CF(c.base.p + V(0, (c.lift or 0) + c.H * (0.05 + 0.88 * c.g) * (1 + c.sq), 0))
	end
	-- точка на склоне: глыба сидит в нём и поднимается вместе с ним
	local function flank(c, rel)
		local q = rel.Magnitude / c.R
		local y = slope(q) * c.g * (c.H + c.sunk) * (1 + c.sq) + (c.lift or 0)
		return c.base.p + rel + V(0, math.max(0, y), 0)
	end

	-- какая доля высоты уже над землёй при росте g
	local function shown(c, g)
		local under, best = 0, 0
		for i = c.small and 2 or 1, 3 do
			local s = STAGES[i]
			local up = c.small and ss(0, 1, math.clamp((g - (i - 2) * 0.35) / 0.65, 0, 1)) or math.clamp((g - s[1]) / (s[2] - s[1]), 0, 1)
			under += (1 - up) * s[3] * 1.08
			best = math.max(best, ({ 0.36, 0.69, 1 })[i] - under)
		end
		return best
	end
	local function stepCone(c, dt)
		c.t += dt
		local v = c.v
		local E, t = v.E, v.t
		-- одна пружина на весь рост. Толчок только двигает цель, поэтому рывков в положении нет
		local pit = math.clamp(c.y0 - c.base.p.Y, 0, c.H * 0.6) * (1 - v.steep)
		-- дно провалилось: вершина осталась, где была, вулкан просто стал выше от подошвы
		if pit > c.pit + 0.3 then
			local top = shown(c, c.g) * (c.H + c.pit * 0.6) + pit - c.pit
			local a, b = c.g, 1
			for _ = 1, 9 do
				local m = (a + b) / 2
				if shown(c, m) * (c.H + pit * 0.6) < top then
					a = m
				else
					b = m
				end
			end
			c.g = math.min(a, 0.95)
			c.pit = pit
		end
		-- растёт всё время, удары глыб его только подгоняют
		if v.t < E - 0.4 then
			c.want = math.min(0.9, c.want + dt * 0.16)
		end
		local want = v.t < E and math.min(0.92, math.max(c.want, c.pit > 0 and c.g or 0)) or c.want
		c.vel += ((want - c.g) * c.pull * c.pull - 2 * 0.8 * c.pull * c.vel) * dt
		c.g = math.clamp(c.g + c.vel * dt, 0, 1.05)
		c.sv += (-c.sq * 900 - c.sv * 13) * dt
		c.sq = math.clamp(c.sq + c.sv * dt, -0.2, 0.2)
		c.flash *= math.exp(-dt * 4)
		-- дно провалилось: подошва уходит вниз, а вершина остаётся, где была
		c.lift = 0
		-- в узкой яме пол под ним проваливается раньше, чем под героем: растягиваем на эту разницу, чтобы вершина не ушла герою под ноги
		c.sunk += (math.clamp(v.feet.Y - c.base.p.Y, 0, 14) * 0.7 * v.steep - c.sunk) * (1 - math.exp(-dt * 12))
		local H, R = c.H + c.pit * 0.6 + c.sunk, c.R
		-- жар: тишина перед взрывом, взрыв, потом остывает
		local hush = ss(E - 0.42, E - 0.3, t) * (1 - ss(E - PLUG, E, t))
		local cool = ss(v.till - 0.5, v.till + 0.4, t)
		local warm = (0.6 + 0.34 * ss(E - PLUG, E, t) + 0.3 * c.flash + 0.05 * math.sin(c.t * 7)) * (1 - 0.35 * hush) * (1 - cool)
		c.heat = warm
		local shake = (hush * 0.05 + (t > E and t < E + 0.5 and 0.12 or 0)) * c.size
		local spot = c.base.p + V(math.sin(c.t * 61) * shake, 0, math.cos(c.t * 53) * shake)
		local g = c.g
		c.wide += (0.62 + 0.38 * math.min(1, g * 1.25) - c.wide) * (1 - math.exp(-dt * 6))
		local wide = R * c.wide * (1 - 0.5 * c.sq)
		local under, lakeY, lakeR = 0, 0, 0.05
		for i = 1, 3 do
			local q = c.tiers[i]
			if not q then
				continue
			end
			local s = STAGES[i]
			local up = c.small and ss(0, 1, math.clamp((g - (i - 2) * 0.35) / 0.65, 0, 1)) or math.clamp((g - s[1]) / (s[2] - s[1]), 0, 1)
			-- осыпается сверху вниз: ярус проваливается в тот, что под ним, и крошится
			local from = v.till + 0.35 + (3 - i) * 0.17
			local fall = math.clamp((t - from) / 0.55, 0, 1)
			if fall > 0 and not q.broke then
				q.broke = true
				local mid = spot + V(0, H * (0.12 + 0.3 * (i - 1)), 0)
				crumbs(mid, many(7, 3), wide * (0.8 - 0.22 * i), 13, 12, 2.3 * c.size + 0.5, COAL, BASALT, c.base.p.Y)
				dust(c.base.p + V(0, 1, 0), many(4, 2), 3.5 * c.size, 9, ASH)
				Fx.addShake(0.25, mid)
			end
			-- ярус ниже ещё не вырос: этот сидит в нём, а не торчит столбиком
			under += (1 - up) * s[3] * 1.08
			local drop = under + fall * fall * (s[3] + (c.small and 0.3 or 0.3 * (i - 1))) * 1.2
			local thin = (0.8 + 0.2 * up) * (1 - 0.35 * fall)
			local cf = CF(spot - V(0, drop * H * (1 + c.sq), 0)) * ANG(q.lean.X * fall, c.turn, q.lean.Z * fall)
			local sz = V(wide * thin, H * (1 + c.sq) * (1 - 0.25 * fall), wide * thin)
			Forms.put(q.crust, cf, sz)
			-- новый ярус вышел раскалённым и чернеет, пока растёт
			Forms.paint(q.crust, WINE:Lerp(COAL, math.clamp(up * 1.6 - 0.1, 0, 1)):Lerp(RED, 0.16 * c.flash))
			Forms.put(q.core, cf, sz)
			Forms.paint(q.core, glow(c.heat + 0.1 * (1 - up)))
			local lake = (0.3 + 0.33 * (i - 1) - drop) * H * (1 + c.sq)
			if lake > lakeY then
				lakeY, lakeR = lake, wide * ({ 0.42, 0.24, 0.16 })[i] * 1.25
			end
		end
		-- на озере плавает чёрная корка. Взрыв её унёс
		Forms.put(c.lid, t < E and CF(spot + V(0, lakeY + 0.1, 0)) * ANG(0, c.turn, 0) or HIDE, V(lakeR, 0.5, lakeR))
		-- потоки: от жерла вниз, кусок за куском, лава выдавливается из-под корки
		for _, r in c.runs do
			for k, h in r.parts do
				local go = ss(0, 0.26, t - r.from - 0.15 * (k - 1))
				local fall = ss(v.till + 0.35, v.till + 0.85, t)
				-- вулкан осыпается: застывшие потоки уходят внутрь него раньше, чем он осел, иначе торчат палками
				local fat = (0.86 + 0.17 * go) * wide * (1 - 0.6 * fall)
				Forms.put(h, go > 0 and fall < 0.95 and CF(spot - V(0, H * 0.7 * fall, 0)) * ANG(0, c.turn, 0) or HIDE, V(fat, H * (1 + c.sq) * (0.9 + 0.1 * go), fat))
				Forms.paint(h, glow((0.88 - 0.035 * k + 0.12 * c.flash - 0.12 * ss(E + 0.6, v.till, t)) * (1 - 0.95 * cool)))
			end
		end
		c.top = spot + V(0, H * (1 + c.sq) * (0.06 + 0.9 * g), 0)
		c.high = H
		for _, r in c.rocks do
			r(dt)
		end
	end
	local function dropCone(c)
		Forms.give(c.lid)
		for _, q in c.tiers do
			Forms.give(q.crust)
			Forms.give(q.core)
		end
		for _, r in c.runs do
			for _, h in r.parts do
				Forms.give(h)
			end
		end
	end

	---------------------------------------------------------------------------
	-- КУДА: вулкан, в который попала глыба. Мимо всех: на этом месте начинает расти новый
	local function owner(v, land, aim, last)
		v.steep = v.steep or lib.steepness() -- один раз на скилл: вулкан не меняет рост, если камеру повернули
		for _, c in v.cones do
			-- последней глыбе нужен большой вулкан: малый под ней дорастает новым
			if last and c.small then
				continue
			end
			if (c.hit - flat(aim)).Magnitude < c.R * 0.75 or (c.hit - flat(land)).Magnitude < c.R * 0.95 then
				return c
			end
		end
		if #v.cones == 0 or last then
			local feet = v.feet
			local gap = flat(aim - feet)
			local size = v.k * (last and #v.cones > 0 and 0.8 or 1)
			if gap.Magnitude < WIDE * size * 0.95 then
				-- под ногами: меньше и за героем, чтобы не закрыть его и не встать на него
				size *= 0.66
				local away = v.away
				return cone(v, aim, feet + away * (WIDE * size * (1 - 0.32 * v.steep) + 3.2), size, last)
			end
			return cone(v, aim, aim, size, last)
		end
		return #v.cones < many(5, 3) and cone(v, land, land, 0.42 * v.k, true) or v.cones[1]
	end

	-- ГЛЫБА: чёрная, в щелях жар, за ней след. at(f): где она, пока летит. Отдаёт ручку
	local function boulder(size)
		local n = rng:NextInteger(1, 3)
		local b = { h = hold("bomb" .. n, COAL, BASALT), hot = hold("ember" .. n, ORG), size = size, rot = ANG(rnd(0, TAU), rnd(0, TAU), 0), spin = V(rnd(-4, 4), rnd(-4, 4), rnd(-4, 4)) }
		function b.put(p, z, heat)
			local cf = CF(p) * b.rot
			Forms.put(b.h, cf, V(z * 1.15, z, z * 1.05))
			Forms.put(b.hot, cf, V(z * 1.15, z, z * 1.05))
			Forms.paint(b.hot, glow(heat))
		end
		return b
	end

	-- у ног рвётся кусок магмы и уходит в небо: капает вверх
	local function riser(v, s, i)
		local rig = v.rig
		local last = s.last
		local a = v.spin + i * 2.4
		local size = (last and 4.4 or rnd(2, 2.7)) * v.k
		local tail, core = Light.line("glow", { bright = 1.5, z = -0.5 }), Light.line("glow", { bright = 2 })
		local b = boulder(size)
		local from = v.feet + round(a) * (last and 0 or rnd(2.6, 4)) * v.k + (last and v.away * 4.5 * v.k or Vector3.zero)
		local time = last and 0.95 or 0.72
		local room = math.min(52, kit.room(from + V(0, 1, 0), 60))
		local side = round(a) * 2.5
		Forms.act(time, { b.h, b.hot, tail, core }, function(t, f, dt)
			b.rot = ANG(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt) * b.rot
			local y = -size * 0.5 + (room + size) * f ^ 2.6 + 2.2 * out3(f * 3)
			local p = from + side * f + V(0, y, 0)
			local z = size * ss(0, 0.22, f)
			b.put(p, z, 0.8 - 0.25 * f)
			-- за ним тянется раскалённый след и сходит на нет
			local from2 = p - V(0, size * (1.4 + 4 * f), 0)
			Light.put(tail, p, from2, z * 1.5, z * 0.5, glow(0.6), 0.1, 1)
			Light.put(core, p, p:Lerp(from2, 0.6), z * 0.7, z * 0.1, glow(0.84), 0, 1)
			return not alive(rig)
		end)
		-- лужа выстрелила: свет из неё в миг, когда глыба вышла
		local flash = Light.board("glow", { bright = 1.8 })
		Forms.act(0.26, { flash }, function(_, f)
			Light.show(flash, from + V(0, 0.6, 0), size * (2.2 + 1.6 * out3(f)), glow(0.86 - 0.4 * f), 0.1 + 0.9 * f)
		end)
		if last then
			Fx.addShake(0.3, from)
		end
		Fx.heroSound(v.heroId, "k3", from, 0.9 + i * 0.02)
	end

	-- падает с неба по косой и врастает в склон
	local function comet(v, s, i)
		local rig = v.rig
		-- прицел запоминается здесь, как и на сервере
		local aim = rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or s.a - s.off
		local land = ground(aim + s.off) or s.a
		local c = owner(v, land, aim, s.last)
		local size = (s.last and 8 or rnd(4.8, 6.2)) * v.k * math.max(0.7, c.size / v.k)
		local rel = s.last and Vector3.zero or flat(land - c.base.p)
		-- падает у самого героя, со стороны экрана: мельче, чтобы не закрыть его
		local near = flat(land - v.feet)
		local close = not s.last and near.Magnitude < 11 and near:Dot(v.away) < 3
		if close then
			size *= 0.42
		end
		local own = rel.Magnitude < c.R * 1.1
		local room = math.clamp(kit.room(land + V(0, 2, 0), 60), 12, 54)
		local top = V(land.X, land.Y + room, land.Z) + (v.right * -0.34 + v.away * 0.16) * room * (0.8 + 0.5 * (i % 3) / 2)
		local fall = s.last and s.t - s.fall - PLUG or s.t - s.fall
		local b = boulder(size)
		local tail, tip = Light.line("glow", { bright = 1.6, z = -0.5 }), Light.line("glow", { bright = 2.2 })
		if s.last then
			top = c.top and V(c.top.X, land.Y + room + 6, c.top.Z) + v.away * 6 or top
		end
		local function goal()
			return s.last and c.top + V(0, size * 0.12, 0) or own and flank(c, rel) or land + V(0, size * 0.2, 0)
		end
		Forms.act(fall, { tail, tip }, function(t, f, dt)
			b.rot = ANG(b.spin.X * dt, b.spin.Y * dt, b.spin.Z * dt) * b.rot
			local to = goal()
			local way = f * f * 0.72 + f * 0.28
			local p = top:Lerp(to, way)
			b.put(p, size, 0.62 + 0.25 * f)
			local d = (to - top).Unit
			-- раскалённый след обнимает глыбу и сходит на нет
			local long = math.min((p - top).Magnitude + size, size * (s.last and 2.8 or 3.6))
			Light.put(tail, p + d * size * 0.35, p - d * long, size * 1.9, size * 0.5, glow(0.56 + 0.1 * f), 0.05, 1)
			Light.put(tip, p + d * size * 0.3, p - d * long * 0.55, size * 1.05, size * 0.1, glow(0.88), 0, 1)
		end)
		v.bombs[i] = { b = b, land = land }
		-- удар: глыба осталась в склоне, вулкан дрогнул и пошёл выше
		lib.after(fall, function()
			if v.gone then
				return
			end
			local p = goal()
			local d = (p - top).Unit
			local glare, long = Light.line("glow", { bright = 1.6 }), size * (s.last and 2.8 or 3.6)
			Forms.act(0.2, { glare }, function(_, q)
				-- втягивается в глыбу, а не висит над ней
				local at = goal() + d * size * 0.4
				Light.put(glare, at, at - d * long * (1 - q) ^ 1.5, size * 1.9 * (1 - 0.6 * q), size * 0.4, glow(0.7 - 0.2 * q), 0.05 + 0.75 * q, 1)
			end)
			if s.last then
				-- жерло забито: сжался, трещины добела
				c.sv -= 5.5
				c.want = 0.9
				Fx.addShake(0.7, p)
				Fx.heroSound(v.heroId, "h3", p, 0.7)
				local seat = 0
				Forms.act(PLUG, { b.h, b.hot }, function(_, q)
					seat = q
					b.put(c.top + V(0, size * (0.12 - 0.3 * out3(q * 2)), 0), size * (1 + 0.1 * q), 0.85 + 0.15 * q)
				end)
				return
			end
			c.want = math.min(0.9, c.want + (c.small and 0.3 or 0.045))
			jolt(c, 1)
			local soil, mat = kit.stuff(land)
			Forms.glint(p + V(0, 1, 0), size * 1.5, YEL, 0.1)
			crumbs(p, many(3, 1), size * 0.5, 17, 22, 1.2 * v.k, own and COAL or soil, own and BASALT or mat, land.Y)
			dust(p, many(2, 1), size * 0.7, 8, own and ASH or soil)
			local ring = hold("gush1", ORG)
			local flatWay = ANG(0, rnd(0, TAU), 0)
			Forms.act(0.42, { ring }, function(_, q)
				local z = size * (0.45 + 0.3 * out3(q)) * (close and 0.6 or 1)
				Forms.put(ring, CF(goal() - V(0, size * 0.25, 0)) * flatWay, V(z, size * 0.55 * math.sin(math.min(1, q * 1.15) * math.pi) + 0.05, z))
				Forms.paint(ring, glow(0.8 - 0.6 * q))
			end)
			if i % 2 == 0 then
				gob(p + V(0, 1, 0), round(rnd(0, TAU)) * rnd(9, 16) + V(0, rnd(18, 26), 0), 1.1 * v.k, 0.7, land.Y)
			end
			-- сидит в склоне до конца, остывает и уходит вместе с ним
			local keep = v.till + 0.5 - v.t
			if not own then
				keep = math.min(keep, close and 0.7 or 1.6)
			end
			Forms.act(keep, { b.h, b.hot }, function(t, q)
				local seat = goal() - V(0, size * (own and 0.18 or 0.05), 0)
				local bye = ss(0.86, 1, q)
				b.put(seat - V(0, size * bye, 0), size * (own and 0.86 or 0.8) * (1 - 0.4 * bye), math.max(0.05, 0.86 - 0.5 * ss(0, 1.2, t)) * (1 - ss(0.7, 0.9, q)) + 0.2 * c.flash * (1 - bye))
			end)
			Fx.addShake(0.42, p)
			if v.focus then
				Cine.punch(1.2)
			end
			Fx.heroSound(v.heroId, "h3", p, 0.9 + (i % 4) * 0.06)
		end)
		return c
	end

	---------------------------------------------------------------------------
	-- КУСОК СТРУИ: у жерла белый, вытянут и слит с соседями, выше рыжеет, обрастает чёрной коркой, уходит дугой и падает глыбой. late 0..1: насколько струя уже ослабла
	local turnNo = 0
	local function lump(c, high, late, spray)
		turnNo += 1
		local form = rng:NextInteger(1, 3)
		local h, crust = hold("ember" .. form, WHITE), hold("bomb" .. form, COAL, BASALT)
		local d = round(turnNo * 2.4 + rnd(-0.4, 0.4))
		-- на экран летят слабее: иначе камень закроет всё
		local soft = d:Dot(c.v.away) < -0.2 and 0.5 or 1
		local size = rnd(4.6, 6) * c.size * (LOW and 1.15 or 1) * (1 - 0.35 * late) * (spray and rnd(0.4, 0.75) or 1)
		local side = d * rnd(7, 20) * soft * (spray or 1)
		local p, vy = c.top + d * 0.7 * c.size - V(0, c.H * 0.16, 0), math.sqrt(156 * high) * rnd(0.9, 1.04)
		local rot, axis, w = ANG(rnd(0, TAU), rnd(0, TAU), 0), rng:NextUnitVector(), rnd(2, 6)
		local floor = c.base.p.Y
		Forms.act(4, { h, crust }, function(t, _, dt)
			vy -= 78 * dt
			-- вширь расходятся только наверху: снизу столб узкий
			p += (V(0, vy, 0) + side * ss(spray and 0 or 0.15, spray and 0.25 or 0.8, t)) * dt
			rot = ANG(axis.X * w * dt, axis.Y * w * dt, axis.Z * w * dt) * rot
			if vy < 0 and p.Y < floor + size * 0.2 then
				local g = ground(p + V(0, 2, 0)) or V(p.X, floor, p.Z)
				if g.Y < floor - 1.5 then
					floor = g.Y
				elseif lib.raised(g) then
					crumbs(g + V(0, 2, 0), many(3, 1), size * 0.4, 9, 14, size * 0.4, COAL, BASALT, g.Y)
					return true
				else
					lib.puddle(g, size * 0.7, 0.55)
					return true
				end
			end
			local cool = ss(0.18, 0.85, t)
			local z = size * (0.8 + 0.3 * ss(0, 0.35, t) - 0.55 * ss(0.7, 1.5, t))
			local tall = 1 + 1.1 * (1 - ss(0, 0.6, t))
			local cf, sz = CF(p) * CFrame.new():Lerp(rot, ss(0.1, 0.7, t)), V(z, z * tall, z)
			Forms.put(h, cf, sz)
			Forms.paint(h, glow(0.98 - 0.36 * cool - 0.08 * t))
			Forms.put(crust, cool > 0.02 and cf or HIDE, sz * (0.8 + 0.2 * cool))
		end)
	end
	-- ТОЛЧОК: короткая белая струя и горсть кусков из жерла один за другим
	local function spurt(c, force, n)
		local jet = Light.line("glow", { bright = 2.6, z = 0.4 })
		Forms.act(0.5, { jet }, function(_, k)
			if not c.top then
				return true
			end
			local low = c.top - V(0, c.H * 0.14, 0)
			Light.put(jet, low, low + V(0, 15 * force * c.size * out3(k * 3), 0), c.R * 0.5 * (1 - k), c.R * 0.24 * (1 - k), glow(0.98 - 0.25 * k), 0.05 + 0.6 * k * k, 1)
		end)
		for i = 0, n - 1 do
			lib.after(i * 0.03, function()
				if c.top then
					lump(c, rnd(7, 15) * force * c.size, 0.3, 1.1)
				end
			end)
		end
	end
	-- ДЫМ: рвётся из жерла чёрными прядями и уходит вверх, между ними мягкая гарь частицами. Круглых клубов нет (владелец, 2026-12-27)
	local function billow(c, size, life)
		local h = hold("wisp" .. rng:NextInteger(1, 4), DARK, Enum.Material.SmoothPlastic)
		local p = c.top + c.v.away * 5 * c.size + V(rnd(-1.5, 1.5), rnd(-1, 2), rnd(-1.5, 1.5)) * c.size
		local side = round(rnd(0, TAU)) * rnd(1, 4) + c.v.away * 3
		local turn, spin = rnd(-0.6, 0.6), rnd(-0.8, 0.8)
		kit.puff(p, 1, { texture = kit.PUFF, color = DARK, color2 = SMOG, size = size * 0.5, size2 = size * 1.5, tr = 0.12, life = life * 1.2, speed = 8, up = 13 })
		Forms.act(life, { h }, function(t, k, dt)
			p += (V(0, 12 + 26 * math.exp(-1.6 * t), 0) + side * ss(0, 0.6, k)) * dt
			local z = size * (0.4 + 1.1 * out3(k))
			local way = (V(0, 12 + 26 * math.exp(-1.6 * t), 0) + side * ss(0, 0.6, k)).Unit
			local cam = workspace.CurrentCamera
			local x = way:Cross((cam and cam.CFrame.Position or p + V(0, 0, 9)) - p)
			Forms.put(h, CFrame.fromMatrix(p, x.Magnitude > 1e-3 and x.Unit or Vector3.xAxis, way) * ANG(0, turn, spin * t), V(z * 1.3, z * 1.6, z * 1.3))
			-- тает дымом, а не сжимается в чёрный шар
			Forms.paint(h, DARK:Lerp(SMOG, ss(0, 0.3, k)))
			Forms.fade(h, 0.08 + 0.92 * ss(0.3, 1, k))
		end)
	end
	-- СТОЛБ: тяжёлая лава бьёт из жерла кусок за куском, за ней встаёт чёрный дым
	local function column(c, high, life, step)
		local halo, core = Light.line("glow", { bright = 1.8, z = -0.5 }), Light.line("glow", { bright = 2.8, z = 0.4 })
		local pour, plume = 0, 0
		Forms.act(life, { halo, core }, function(t, k, dt)
			if not c.top then
				return true
			end
			local up = out3(math.clamp(t / 0.16, 0, 1))
			local down = ss(0.4, 1, k)
			local beat = 1 + 0.1 * math.sin(t * 27) * (1 - k)
			local h = high * up * (1 - 0.85 * down)
			local w = c.R * 0.5 * beat * (1 - 0.8 * down)
			local low = c.top - V(0, c.H * 0.14, 0)
			Light.put(halo, low, low + V(0, h, 0), w * 3.4, w * 2.4, glow(0.6 - 0.12 * k), 0.2 + 0.6 * down, 1)
			Light.put(core, low, low + V(0, h * 0.75, 0), w * 1.2, w * 0.4, glow(1 - 0.2 * k), 0.1 + 0.6 * down, 1)
			pour -= dt
			if pour <= 0 and k < 0.72 then
				pour = step * (1 + 1.2 * k * k)
				lump(c, high * (1 - 0.6 * k * k), k)
			end
			plume -= dt
			if plume <= 0 and k < 0.75 then
				plume = LOW and 0.2 or 0.09
				billow(c, rnd(9, 14) * c.size, rnd(1.7, 2.3))
			end
		end)
	end

	-- лава пошла по склонам
	local function flows(v, c)
		for i, name in { "runA", "runB" } do
			if not (LOW and i == 2) and not c.small then
				local r = { parts = {}, from = v.t + 0.06 + 0.24 * (i - 1) }
				for k = 1, 5 do
					r.parts[k] = hold(name .. k, YEL)
				end
				table.insert(c.runs, r)
			end
		end
	end
	local function erupt(v, c)
		local g = c.base.p
		local size = c.size
		c.want, c.pull = 1, 16
		c.sv += 9
		c.flash = 1
		flows(v, c)
		local room = kit.room(c.top + V(0, 1, 0), 60)
		column(c, math.min(27 * math.max(0.7, size), room), 1.5, LOW and 0.1 or 0.05)
		-- пробку разнесло
		local a0 = rnd(0, TAU)
		for i = 1, many(6, 3) do
			local d = round(a0 + i * 1.05 * (LOW and 2 or 1))
			-- мимо героя и экрана: там сейчас стоят поднятые блоки, лужа легла бы под них
			d -= v.away * math.min(0, d:Dot(v.away) + 0.1) * 1.6
			gob(c.top + V(0, 1.5 * size, 0) + d * 2.4 * size, d * rnd(30, 44) + V(0, rnd(14, 30), 0), rnd(2, 3) * size, 0.86, g.Y, 0.2)
		end
		crumbs(c.top, many(8, 2), 2 * size, 40, 48, 1.8 * size, COAL, BASALT, g.Y)
		-- весь свет за вулканом: чёрный силуэт на вспышке
		local rear = c.top + v.away * (6 - 3 * v.steep) * size + V(0, (3 - 6 * v.steep) * size, 0)
		Light.flare(rear, 34 * size, ORG, 0.3, { long = 0.7 })
		local halo = Light.board("glow", { bright = 1.6, z = -1 })
		Forms.act(0.5, { halo }, function(_, q)
			Light.show(halo, rear, 46 * size * (0.7 + 0.4 * out3(q)), YEL:Lerp(RED, ss(0, 0.6, q)), ss(0.1, 1, q))
		end)
		Light.ripple(CFrame.fromMatrix(rear, v.right, -v.away, UP), 5 * size, 27 * size, 0.8 * size, WHITE, 0.34, { n = 8, bright = 2 })
		-- земля вокруг встаёт волной, в швах свет
		heave(g, c.R * 2.3, function(d)
			local m = d.Magnitude
			local near = m < 0.1 and 0 or 1 - 0.75 * ss(-0.1, 0.75, -d.Unit:Dot(v.away))
			return m > c.R * 0.8 and m < c.R * 2.3 and (1.15 - 0.4 * m / c.R) * near or 0
		end, v.feet, { high = 4.6 * size, lean = 0.4, life = 1.8, speed = 170, away = function(d)
			return d.Unit
		end, max = many(26, 8), seen = {} })
		dust(g + V(0, 1, 0), many(10, 4), 4 * size, 20, kit.stuff(g))
		Fx.addShake(1.6, g)
		if v.focus then
			Cine.punch(-8)
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + 0.1)
		end
		Fx.heroSound(v.heroId, "x3", g)
		v.loop = Fx.heroLoop(v.heroId, "f3", g)
	end

	---------------------------------------------------------------------------
	function Volcano.ready(rig, shapes, wind, heroId, feet, focus)
		for _, v in list do
			if v.rig == rig then
				v.stop = true
			end
		end
		local lobs, ticks, till = {}, {}, 0
		for _, s in shapes do
			if s.fall then
				table.insert(lobs, s)
			elseif s.burn then
				ticks[s.burn] = s.t
				till = s.till
			end
		end
		local last = lobs[#lobs]
		local cam = workspace.CurrentCamera
		local away = cam and flatDir(feet - cam.CFrame.Position) or V(0, 0, -1)
		local v = {
			rig = rig, t = 0, wind = wind, E = wind + last.t, till = wind + till, lobs = lobs, ticks = ticks, up = 1, down = 1, tick = 1, bombs = {}, cones = {},
			k = math.clamp(last.r / 6.4, 0.8, 1.25), heroId = heroId, feet = feet, focus = focus, away = away, right = away:Cross(UP), spin = rnd(0, TAU),
		}
		-- под ногами разливается лава: из неё всё и поднимается
		local r = 4.4 * math.clamp(rig.scale, 1, 1.5)
		local stay = wind + last.go + 0.9
		local base = lie(feet, stay)
		local pud, crust = hold("pud1", RED), hold("scabs", COAL, BASALT)
		local turn = ANG(0, rnd(0, TAU), 0)
		Forms.act(stay, { pud, crust }, function(t)
			local open, bye = out3(t / (wind * 0.9)), ss(stay - 0.6, stay, t)
			-- к концу почернела, съёжилась и ушла в землю
			local gone = ss(stay - 0.35, stay, t)
			local wide, y = r * open * (1 - 0.35 * gone), -0.75 * gone
			Forms.put(pud, CF(base.p + V(0, 0.03 + y, 0)) * turn, V(wide, 0.3, wide))
			Forms.paint(pud, glow((0.42 + 0.3 * open) * (1 - bye)))
			Forms.put(crust, CF(base.p + V(0, 0.08 + y, 0)) * turn, V(wide * 1.06, 0.55 + 0.3 * bye, wide * 1.06))
		end)
		Forms.cracks(feet, many(8, 5), r * 1.4, wind + 1.8, COAL, ORG)
		if focus then
			Cine.hold(8, wind + last.t + 0.9)
		end
		table.insert(list, v)
		return v
	end

	function Volcano.step(dt)
		for i = #list, 1, -1 do
			local v = list[i]
			v.t += dt
			local t = v.t
			local on = alive(v.rig)
			if on and v.rig.feetNow then
				v.feet = v.rig.feetNow.Position
			end
			-- герой упал: новые глыбы не падают, готовый вулкан стынет сразу
			if (v.stop or not on) and not v.cold then
				v.cold = true
				v.till = math.min(v.till, t + 0.5)
			end
			local q = v.lobs[v.up]
			while q and t >= v.wind + q.go and not v.cold do
				riser(v, q, v.up)
				v.up += 1
				q = v.lobs[v.up]
			end
			-- земля вспухает раньше первой глыбы: вулкан растёт всё время, пока идёт скилл
			if t > v.wind * 0.45 and #v.cones == 0 and not v.cold then
				local s = v.lobs[1]
				local aim = v.rig.aim and os.clock() - (v.rig.aimT or 0) < 0.6 and v.rig.aim or s.a - s.off
				local c = owner(v, ground(aim) or aim, aim)
				-- земля вокруг сразу вспучилась, в швах жар. Так и стоит до тишины, потом оседает: дальше её поднимет взрыв
				local stay = v.E - 0.35 - t
				if stay > 0.9 then
					heave(c.at, c.R * 1.9, function(d)
						local m = d.Magnitude
						-- у ног героя не поднимаем: чуть приподнятый ряд виден одной прямой светящейся полосой
						local near = m > 0.1 and -d.Unit:Dot(v.away) < 0.35 and 1 or 0
						return m > c.R * 0.55 and m < c.R * 1.9 and (1.25 - 0.45 * m / c.R) * near or 0
					end, v.feet, { high = 2.3 * c.size, lean = 0.26, life = stay, speed = 60, away = function(d)
						return d.Unit
					end, max = many(18, 7), seen = {} })
					dust(c.at + V(0, 1, 0), many(6, 3), 4 * c.size, 14, kit.stuff(c.at))
					-- давление выходит наружу: кольцо по земле и лучи из щелей, пока камни ещё не упали
					Light.ripple(CF(c.at + V(0, 0.5, 0)), c.R * 0.35, c.R * 1.9, 0.6 * c.size, YEL, 0.5, { bright = 1.9 })
					for i = 1, many(7, 4) do
						local d = round(i * 2.4 + rnd(-0.3, 0.3)) * c.R * rnd(0.3, 0.95)
						local from, high = c.at + d, rnd(9, 17) * c.size
						local ray = Light.line("glow", { bright = 2, z = -0.3 })
						Forms.act(rnd(0.4, 0.6), { ray }, function(_, q)
							local rise = out3(q * 1.6)
							Light.put(ray, from + V(0, high * 0.75 * ss(0.35, 1, q), 0), from + V(0, 0.3 + high * rise, 0), 2.2 * c.size * (1 - 0.6 * q), 0.2, glow(0.95 - 0.35 * q), 0.05 + 0.6 * q * q, 1)
						end, i * 0.02)
					end
					Fx.addShake(0.5, c.at)
				end
			end
			q = v.lobs[v.down]
			while q and t >= v.wind + q.fall and not v.cold do
				local c = comet(v, q, v.down)
				if q.last then
					v.final = c
				end
				v.down += 1
				q = v.lobs[v.down]
			end
			-- небо одной плавной кривой: темнеет, пока он тянет руку, в тишине почти ночь, к концу рассвет
			if v.focus then
				local k = (0.58 * ss(0, v.wind, t) + 0.1 * ss(v.E - 0.6, v.E - 0.25, t) - 0.08 * ss(v.E + 0.5, v.E + 1.3, t)) * (1 - ss(v.till - 0.4, v.till + 1.1, t))
				Cine.night(k, 0.1, DARK)
			end
			if t > v.E - 0.75 and not v.hush and not v.cold then
				v.hush = true
				Fx.heroSound(v.heroId, "q3", v.feet)
			end
			-- лава застыла: гул стих, корка пошла крошиться
			if v.loop and t > v.till then
				Fx.fadeLoop(v.loop, 0.6)
				v.loop = nil
				Fx.heroSound(v.heroId, "c3", v.final and v.final.top or v.feet)
			end
			if t >= v.E and not v.boom and v.final then
				v.boom = true
				if not v.cold then
					erupt(v, v.final)
					-- прицел увели: первый вулкан не стоит немым, его прорывает следом
					for n, c in v.cones do
						if c ~= v.final and not c.small and c.top then
							c.want, c.pull, c.flash = 1, 12, 1
							lib.after(0.12 * n, function()
								if c.top then
									jolt(c, 1.4)
									flows(v, c)
									spurt(c, 1.2, many(12, 6))
								end
							end)
						end
					end
				end
			end
			-- последние удары скилла: вулкан толкает лаву ещё раз
			local z = v.ticks[v.tick]
			if z and t >= v.wind + z then
				v.tick += 1
				for _, c in v.cones do
					if not v.cold and c.top then
						jolt(c, c == v.final and 1.1 or 0.6)
						if c == v.final then
							-- тот же густой толчок, только слабее: три куска подряд
							spurt(c, 1 - 0.13 * (v.tick - 2), many(8, 4))
							for n = 0, LOW and -1 or 4 do
								lib.after(n * 0.09, function()
									if c.top then
										billow(c, (9 - n) * c.size, 1.7)
									end
								end)
							end
							Fx.addShake(0.3, c.top)
							Fx.heroSound(v.heroId, "t3", c.top)
						end
					end
				end
			end
			for _, c in v.cones do
				stepCone(c, dt)
			end
			if t > v.till + 1.5 then
				v.gone = true
				for _, c in v.cones do
					dropCone(c)
				end
				table.remove(list, i)
			end
		end
	end
	function Volcano.count()
		return #list
	end
	return Volcano
end
