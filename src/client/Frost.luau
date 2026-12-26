-- ЛЁД И ДУХ (Skarn): рывок с разрезами (lunge), кольца шипов (spikes) и волны крика (wail).
-- Следы за саблей, частицы, силуэты и борозду берём из Blade.kit. Самого демона рисует Demon.luau.
local Debris = game:GetService("Debris")

return function(Fx, part, tween, Blade)
	local Frost = {}
	local kit = Blade.kit
	local rng = Random.new()
	local hex = Color3.fromHex
	local ICE, PALE, WHITE, SOUL = hex("7FD8FF"), hex("CFF3FF"), hex("FFFFFF"), hex("2CE6CF")
	local LOW = kit.QUALITY < 1 -- телефон
	local Demon = require(script.Parent.Demon)(Fx, part, kit)

	local Forms, Cine = Fx.Forms, Fx.Cine
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local FROST, COLD, NAVY, NIGHT, SNOW = hex("A6E6FF"), hex("3FA9FF"), hex("1C4DA8"), hex("0B1D4E"), hex("EAF6FF")
	local UP = Vector3.yAxis
	-- картинки поверх сеток: мягкий свет, иней и дымка. Нет номеров: форма всё равно держится на сетках
	local sprites
	local function pics(...)
		sprites = sprites or require(script.Parent.Sprites)(part, tween, kit, Fx.Drop)
		return sprites.ready({ ... }) and sprites or nil
	end
	local function many(n)
		return LOW and math.ceil(n * 0.45) or n
	end
	local function flat(d)
		local f = V(d.X, 0, d.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end

	-- МОРОЗНЫЙ УЗОР: ветка инея ползёт по земле, стоит и тает в нитку. Землю сломали: падает вместе с ней
	local function fern(pos, yaw, len, grow, life, o)
		o = o or {}
		local h = Forms.take(rng:NextNumber() < 0.5 and "fern1" or "fern2", o.color or FROST, NEON, o.tr or 0)
		local at = { y = pos.Y }
		local mark = Fx.Drop.add({ pos = pos + V(0, 0.05, 0), life = life + (o.wait or 0), move = function(dy)
			at.y += dy
		end })
		local rot = ANG(0, yaw, 0)
		Forms.put(h, CF(0, 1e4, 0), Vector3.one)
		Forms.act(life, { h }, function(t)
			local k = Forms.ss(0, grow, t)
			local out = 1 - Forms.ss(life * 0.6, life, t)
			-- ветка растёт вперёд, иголки расправляются следом
			local l = len * (0.06 + 0.94 * k)
			Forms.put(h, CF(pos.X, at.y + 0.07, pos.Z) * rot, V(l * (0.25 + 0.75 * k) * (0.3 + 0.7 * out), 0.14 * out + 0.03, l))
			if o.rig and o.rig.dead and t < grow then
				mark.dead = true
				return true
			end
		end, o.wait)
	end
	-- осколки льда разлетаются от точки. dir: куда больше
	local function splinters(pos, n, power, size, dir, floor)
		for _ = 1, many(n) do
			local v = rng:NextUnitVector() * power * rng:NextNumber(0.4, 1)
			v = V(v.X, math.abs(v.Y) * 1.1 + power * 0.2, v.Z) + (dir or Vector3.zero)
			local s = size * rng:NextNumber(0.5, 1.3)
			Forms.fling("shard" .. rng:NextInteger(1, 3), pos + rng:NextUnitVector() * 0.6, v, V(s, s * 1.4, s * 1.6), rng:NextNumber() < 0.4 and WHITE or rng:NextNumber() < 0.6 and FROST or COLD, { life = rng:NextNumber(0.45, 0.95), floor = floor, mat = rng:NextNumber() < 0.5 and NEON or SMOOTH, spin = 16 })
		end
	end

	---------------------------------------------------------------------------
	-- FROSTBITE LUNGE. Главная картинка: он уже убирает клинок в конце линии, щелчок, и воздух вдоль всей линии бьётся, как зеркало.
	-- Замах: по линии удара ползёт иней, холод стягивается к клинку
	local function lungeWind(rig, s, wind, focus)
		local len = (s.b - s.a).Magnitude
		local d = flat(s.d)
		local side = d:Cross(UP)
		local yaw = math.atan2(-d.X, -d.Z)
		local n = many(7)
		for i = 1, n do
			local p = kit.ground(s.a + s.d * len * (i - 0.7) / n)
			if p then
				local turn = (i % 2 == 0 and 1 or -1) * rng:NextNumber(0.3, 0.6)
				fern(p + side * (i % 2 == 0 and -0.5 or 0.5), yaw + turn, rng:NextNumber(4.4, 5.8), wind * 0.4, wind * 0.5 + 1.5, { wait = wind * 0.75 * (i - 1) / n, rig = rig })
			end
		end
		for i = 1, many(9) do
			-- иглы холода летят в клинок
			local h = Forms.take("needle", i % 3 == 0 and WHITE or FROST, NEON, 0)
			local a, up, far = rng:NextNumber(0, 6.28), rng:NextNumber(0.3, 1.2), rng:NextNumber(4.5, 7)
			local from = V(math.cos(a) * far, up * far * 0.6, math.sin(a) * far) * rig.scale
			Forms.put(h, CF(0, 1e4, 0), Vector3.one)
			Forms.act(wind * 0.42, { h }, function(_, k)
				local J = rig.frames.handR or rig.frames.root
				if rig.dead or not J then
					return true
				end
				local tip = (J * CF(0, 0, -1.6 * rig.scale)).Position
				local p = tip + from * (1 - k * k)
				Forms.put(h, CFrame.lookAt(p, tip + UP * 0.01) * CF(0, 0, 0), V(0.26, 0.26, 3.4) * math.sin(math.min(1, k * 1.1 + 0.05) * math.pi) * rig.scale)
			end, rng:NextNumber(0, wind * 0.45))
		end
		if focus then
			Cine.dim(0.7, wind + s.t + 0.35)
			Cine.hold(-4, wind)
		end
	end

	-- ПИКЕ ВНИЗ. Главная картинка: он ныряет клинком в землю, за ним по стенкам колодца вырастают ледяные клыки,
	-- щелчок трости со дна, и всё это вылетает из дыры ледяным гейзером.
	local STEEP = -0.22 -- круче этого рисуем колодец, а не зеркало
	local function mouthOf(s)
		-- где линия входит в землю
		local hit = kit.cast(s.a, s.d * (s.b - s.a).Magnitude)
		return hit and hit.Position or kit.ground(s.a) or s.a
	end
	-- докуда пробило на самом деле: блок мог устоять. Взрыв бьёт отсюда, рядом с героем: камера ушла вниз за ним,
	-- и всё, что взорвётся у входа, окажется у неё за спиной
	local function bottomOf(s)
		local me = s.rig and not s.rig.dead and s.rig.frames and s.rig.frames.root
		local k = me and (me.Position - s.a):Dot(s.d) or 0
		if k > 3 then
			return me.Position + s.d * 2.5 -- герой и есть дно: в пол наискосок он ещё и проскользил вперёд
		end
		local hit = kit.cast(s.a, s.d * (s.b - s.a).Magnitude)
		if hit then
			return hit.Position
		end
		for k = 2, (s.b - s.a).Magnitude, 2 do
			local p = s.a + s.d * k
			local g = kit.ground(p)
			if g and p.Y < g.Y + 0.5 then
				return p
			end
		end
		return s.b
	end
	-- замах: вокруг места удара расходится снежинка, внутри неё сжимается кольцо холода
	local function boreWind(rig, s, wind, focus)
		local at = s.mouth
		local turn = rng:NextNumber(0, 6.28)
		for i = 1, LOW and 5 or 8 do
			local a = turn + i / (LOW and 5 or 8) * math.pi * 2
			fern(at + V(-math.sin(a), 0.05, -math.cos(a)) * 0.4, a, s.r * (i % 2 == 0 and 1.25 or 0.85), wind * 0.6, wind + 0.06, { wait = wind * 0.1, rig = rig, color = i % 2 == 0 and FROST or WHITE })
		end
		local h = Forms.take("surge1", COLD, NEON, 0)
		Forms.act(wind * 0.95, { h }, function(_, k)
			if rig.dead then
				return true
			end
			local r = s.r * (1.7 - 1.45 * k * k)
			Forms.put(h, CF(at) * ANG(0, turn + k * 4, 0), V(r, 0.5 + 2.2 * k, r))
		end)
		if focus then
			Cine.dim(0.7, wind + s.t + 0.35)
			Cine.hold(-4, wind)
		end
	end
	local function bore(s, heroId, focus)
		local at, r = s.mouth or mouthOf(s), s.r
		local len = math.max(8, (s.b - at).Magnitude)
		local axis = kit.look(at, s.d) -- -Z идёт в глубину
		local big = r / 4
		-- 1. ПИКЕ: белая черта от героя до дна, на входе рваное кольцо и столб камней
		local mid = kit.look((s.a + s.b) / 2, s.d)
		local whole = (s.b - s.a).Magnitude
		local streak = { Forms.take("needle", NIGHT, SMOOTH, 0.1), Forms.take("needle", COLD, NEON, 0), Forms.take("needle", WHITE, NEON, 0) }
		Forms.act(0.3, streak, function(_, k)
			local w = (1 - k) ^ 1.6 * big
			for i, h in streak do
				local fat = ({ 3.4, 2.2, 1 })[i] * w
				Forms.put(h, mid, V(fat, fat, whole * (1.12 - i * 0.04)))
			end
		end)
		Forms.glint(at + UP * 0.8, 9 * big, WHITE, 0.18)
		Forms.blow("surge", { core = WHITE, color = COLD, edge = NIGHT, life = 0.36, at = function(k)
			local g = r * (0.4 + 1.1 * (1 - (1 - math.min(1, k * 1.7)) ^ 3))
			return CF(at) * ANG(0, 1, 0), V(g, 4 * big * (1 - 0.6 * k), g)
		end })
		local color, mat = kit.stuff(s.a)
		Fx.chunks(at + UP, color, LOW and 6 or 12, 44, mat, 1.1)
		Fx.addShake(0.45, at)
		Fx.heroSound(heroId, "h1", at, 0.8)
		if focus then
			Fx.stopUntil = os.clock() + 0.03
			Cine.punch(5)
		end
		-- 2. КЛЫКИ: ряд за рядом вниз по стенкам, следом за героем. Торчат внутрь, остриём к выходу
		local rows, per = LOW and 4 or 6, LOW and 4 or 6
		for j = 1, rows do
			local deep = len * 0.8 * ((j - 0.7) / rows) ^ 1.35 -- гуще у входа: твёрдая порода пробивается неглубоко
			local wait = deep / 140
			for i = 1, per do
				local a = (i + j * 0.5) / per * math.pi * 2
				local out = axis:VectorToWorldSpace(V(math.cos(a), math.sin(a), 0))
				local p = at + s.d * deep + out * r * 0.98
				local rot = CFrame.lookAt(Vector3.zero, (-out * 0.32 - s.d).Unit) * ANG(-math.pi / 2, 0, 0) * ANG(0, i * 2.1, 0)
				local h, w = rng:NextNumber(2.7, 3.6) * big, rng:NextNumber(2.4, 3.1) * big
				local ice = Forms.take("crystal" .. rng:NextInteger(1, 3), WHITE, SMOOTH, 0.05)
				Forms.put(ice, CF(0, 1e4, 0), Vector3.one)
				Forms.act(s.t - wait + 0.02, { ice }, function(t)
					local k = Forms.over(t / 0.14)
					local jig = t > s.t - wait - 0.07 and rng:NextNumber(-0.05, 0.05) or 0
					Forms.put(ice, CF(p) * rot * ANG(jig, 0, jig), V(w, math.max(0.05, h * k), w))
				end, wait)
			end
		end
		-- 3. ЩЕЛЧОК СО ДНА: клыки лопаются снизу вверх, из дыры бьёт гейзер
		task.delay(s.t - 0.06, Fx.heroSound, heroId, "c1", s.b)
		Forms.glint(s.b - s.d * 2, 6 * big, WHITE, 0.2, s.t - 0.06)
		task.delay(s.t, function()
			local deepest = bottomOf(s)
			local real = math.clamp((deepest - at):Dot(s.d), 0, len)
			local vent = real > 5 and deepest - s.d * 3 or at
			local steep = math.clamp((-s.d.Y - 0.42) / 0.5, 0, 1)
			if focus then
				Fx.stopUntil = os.clock() + 0.07
				Cine.impact(0.55)
				Cine.punch(-7)
			end
			Fx.addShake(0.7, at)
			Fx.heroSound(heroId, "h2", at)
			kit.light(vent + UP * 2, COLD, math.min(48, r * 9), 6, 0.45)
			for j = 1, rows do
				local deep = real * (rows - j + 0.45) / rows
				task.delay(j * 0.018, function()
					splinters(at + s.d * deep, LOW and 3 or 6, 20, 1.7 * big, -s.d * 34)
				end)
			end
			for i = 0, 3 do
				task.delay(i * 0.03, Fx.heroSound, heroId, "h1", at + s.d * real * (1 - i / 3), 0.8 + i * 0.16)
			end
			-- у его ног на дне: рваное кольцо холода
			local low = kit.ground(vent + UP) or deepest
			Forms.blow("surge", { core = WHITE, color = FROST, edge = NAVY, life = 0.34, at = function(k)
				local g = r * (0.25 + 0.75 * (1 - (1 - math.min(1, k * 1.8)) ^ 3))
				return CF(low + UP * 0.1), V(g, 2.4 * big * (1 - 0.6 * k), g)
			end })
			-- гейзер: тугой столб из игл и рваная корона у края
			local up = kit.look(vent, (-s.d * (0.2 + 0.8 * steep) + UP * 0.6).Unit)
			Forms.blow("cry", { core = WHITE, color = FROST, edge = NAVY, life = 0.36, cut = { 0.35, 0.62 }, at = function(k)
				local g = Forms.over(k * 3)
				return up * ANG(0, 0, k * 2), V(r * 1.15 * g * (1 - 0.6 * k), r * 1.15 * g * (1 - 0.6 * k), 19 * big * (0.4 + 0.6 * g))
			end })
			Forms.blow("crown", { core = WHITE, color = COLD, edge = NIGHT, life = 0.46, cut = { 0.24, 0.52 }, at = function(k)
				local g = 0.6 + 0.6 * Forms.over(k * 3)
				return CF(vent - UP * 0.4), V(r * 1.15 * g, r * 1.7 * (0.35 + 0.75 * Forms.over(k * 3.2)) * (1 - 0.35 * k), r * 1.15 * g)
			end })
			for i = 1, many(9) do
				local h = Forms.take("needle", i % 2 == 0 and WHITE or FROST, NEON, 0)
				local cf = up * ANG(rng:NextNumber(-0.35, 0.35), rng:NextNumber(-0.35, 0.35), 0)
				local far = rng:NextNumber(13, 24) * big
				Forms.put(h, CF(0, 1e4, 0), Vector3.one)
				Forms.act(0.3, { h }, function(_, k)
					local w = 0.7 * (1 - k) ^ 1.3
					Forms.put(h, cf * CF(0, 0, -far * (1 - (1 - k) ^ 2.4)), V(w, w, 7 * big * (1 - 0.5 * k)))
				end, rng:NextNumber(0, 0.06))
			end
			splinters(vent + UP, LOW and 8 or 18, 30, 2.1 * big, UP * 34 - s.d * 8, vent.Y + 0.2)
			for i = 1, many(9) do
				local a = i * 2.4
				local o = V(math.cos(a), 0, math.sin(a))
				Forms.puff(vent + o * r * 0.7, o * 13 + UP * rng:NextNumber(4, 16), rng:NextNumber(1.9, 3.2) * big, i % 3 == 0 and FROST or SNOW, { life = rng:NextNumber(0.5, 0.8), tr = 0.3 })
			end
			local S = pics("frost", "star_white", "soft_glow", "smoke")
			if S then
				S.emit(vent + UP * 2, 1, "soft_glow", { color = COLD, size = r * 3.4, from = 0.6, life = 0.24, tr = 0.35, glow = 1 })
				S.emit(vent + UP * 3, 1, "star_white", { color = PALE, size = r * 2.6, from = 0.3, life = 0.16, tilt = 40, glow = 1, z = 2 })
				S.emit(vent + UP * 3, LOW and 2 or 5, "smoke", { color = SNOW, size = 5.5 * big, from = 0.4, life = 0.9, speed = 9, up = 9, tr = 0.35, tilt = 180, spin = 25, lit = 0.4 })
			end
			kit.puff(vent + UP, 30, { color = WHITE, color2 = ICE, size = 0.8, life = 0.8, speed = 36 })
		end)
	end

	-- линия удара идёт в землю: рисуем её над землёй, иначе всё самое красивое останется под блоками
	local function above(s)
		if math.abs(s.d.Y) > 0.75 then
			return s
		end
		local g = kit.ground(V(s.b.X, s.a.Y + 1, s.b.Z), 20)
		local y = g and g.Y + 2.6
		if not y or s.b.Y >= y then
			return s
		end
		local b = V(s.b.X, math.min(y, s.a.Y), s.b.Z)
		return { a = s.a, b = b, r = s.r, d = (b - s.a).Unit, t = s.t }
	end

	local function lunge(s, heroId, focus)
		s = above(s)
		local len, r = (s.b - s.a).Magnitude, s.r
		local mid = kit.look((s.a + s.b) / 2, s.d)
		-- полотно лежит почти плашмя, чуть с креном: сверху и сзади видно всю ширину удара
		local lay = mid * CF(0, -1.2, 0) * ANG(0, 0, 0.16)
		local floor = kit.ground(s.a)
		local fy = floor and floor.Y + 0.2 or nil
		-- 1. ПРОЧЕРК: появился сразу весь и истончился
		local streak = { Forms.take("needle", NIGHT, SMOOTH, 0.1), Forms.take("needle", COLD, NEON, 0), Forms.take("needle", WHITE, NEON, 0) }
		Forms.act(0.3, streak, function(_, k)
			local w = (1 - k) ^ 1.6
			for i, h in streak do
				local fat = ({ 3.6, 2.3, 1 })[i] * w * r / 4
				Forms.put(h, lay * CF(0, 0, len * 0.03), V(fat * 1.5, w * r / 4 * ({ 1, 1.35, 1.7 })[i], len * (1.12 - i * 0.04)))
			end
		end)
		for i = 1, many(6) do
			-- снег сорвало с места, откуда он ушёл
			Forms.puff(s.a + s.d * (i * 1.3 - 1) + V(rng:NextNumber(-1, 1), -1.8, rng:NextNumber(-1, 1)), rng:NextUnitVector() * 4 - s.d * 5, rng:NextNumber(1.3, 2.2), SNOW, { life = 0.4, wait = i * 0.012, tr = 0.25 })
		end
		-- 2. ТИШИНА: вдоль линии висит тонкое ледяное зеркало, по нему бежит блик
		-- полотно сразу сложено из тех же кусков, на которые потом разобьётся: каждый отражает своё
		local rim = Forms.take("pane", WHITE, NEON, 0)
		local tiles = {}
		for i = 1, Forms.mirror do
			tiles[i] = Forms.take("mirror" .. i, WHITE, SMOOTH, 0)
		end
		local function show(k)
			Forms.put(rim, lay, V(r * 2 * k + 0.3, 0.14, len + 0.5)) -- тоньше кусков: видна только в трещинах и по краю
			for _, h in tiles do
				Forms.put(h, lay, V(r * 1.96 * k, 0.26, len * 0.985))
			end
		end
		show(0.02)
		local sheet = table.clone(tiles) -- кайма отдельно: в tiles она встала бы вровень с кусками и рябила
		table.insert(sheet, rim)
		Forms.act(s.t + 0.02, sheet, function(t)
			show(0.02 + 0.98 * Forms.over(t / 0.13))
		end)
		local run = Forms.take("needle", WHITE, NEON, 0)
		Forms.act(s.t - 0.04, { run }, function(_, k)
			Forms.put(run, lay * CF(0, 0.35, len * (0.5 - k * 0.95)) * ANG(0, math.pi / 2 - 0.5, 0), V(1.1, 0.2, r * 2.1 * math.sin(math.min(1, k + 0.05) * math.pi) + 0.05))
		end)
		-- 3. ЩЕЛЧОК
		task.delay(s.t - 0.06, Fx.heroSound, heroId, "c1", s.b)
		Forms.glint(s.b - s.d * 3 + V(0, 1.2, 0), 7 * r / 4, WHITE, 0.24, s.t - 0.07)
		task.delay(s.t, function()
			if focus then
				Fx.stopUntil = os.clock() + 0.07
				Cine.impact(0.55)
				Cine.punch(5)
			end
			Fx.addShake(0.6, s.a)
			kit.light(s.a:Lerp(s.b, 0.55), COLD, math.min(48, r * 9), 7, 0.5)
			kit.groove(s.a, s.b, r, WHITE, ICE, NAVY)
			for i = 0, 4 do
				task.delay(i * 0.035, Fx.heroSound, heroId, "h1", s.a:Lerp(s.b, i / 4), 0.8 + i * 0.13)
			end
			-- белый свет в трещинах
			local glow = Forms.take("pane", WHITE, NEON, 0)
			Forms.act(0.1, { glow }, function(_, k)
				Forms.put(glow, lay, V(r * 2 * (1 - 0.3 * k), 0.12, len * (1 - 0.1 * k)))
			end)
			-- куски зеркала. Середина рвётся первой, волна бежит к концу
			for i = 1, Forms.mirror do
				local name = "mirror" .. i
				local m = Forms.mid(name) * V(r * 2, 0, len)
				local at = lay * CF(m)
				local far = 0.5 - m.Z / len -- 0 у начала, 1 у конца
				local out = lay:VectorToWorldSpace(V(m.X * 2.6, rng:NextNumber(9, 24), rng:NextNumber(-3, 3))) + s.d * rng:NextNumber(2, 12)
				Forms.fling(name, at.Position, out, V(r * 1.93, 0.34, len * 0.965), WHITE, { cf = at, hang = 0.05 + far * 0.1, life = rng:NextNumber(0.75, 1.15), g = 62, spin = 9, floor = fy })
			end
			-- ледяной всплеск во всю длину удара: рваные языки по краям зоны
			Forms.blow("crown", { core = WHITE, color = FROST, edge = NAVY, life = 0.42, cut = { 0.24, 0.5 }, at = function(k)
				local g = 0.62 + 0.5 * Forms.over(k * 3)
				return mid * CF(0, -2.6, 0), V(r * 1.02 * g, r * 1.25 * (0.4 + 0.7 * Forms.over(k * 3.4)) * (1 - 0.35 * k), len * 0.46 * g)
			end })
			-- росчерки крест-накрест
			for i = 1, many(5) do
				local h = Forms.take("needle", i % 2 == 0 and WHITE or FROST, NEON, 0)
				local cf = CF(s.a:Lerp(s.b, (i - 0.5) / many(5)) + V(0, rng:NextNumber(0, 1.5), 0)) * mid.Rotation * ANG(rng:NextNumber(-0.35, 0.35), (i % 2 == 0 and 1 or -1) * rng:NextNumber(0.5, 1.1), 0)
				Forms.put(h, CF(0, 1e4, 0), Vector3.one)
				Forms.act(0.2, { h }, function(_, k)
					local w = 0.8 * (1 - k) ^ 1.5
					Forms.put(h, cf, V(w, w * 0.6, r * (3 + k)))
				end, (i - 1) * 0.02)
			end
			for i = 1, many(9) do
				local p = s.a:Lerp(s.b, (i - 0.5) / many(9))
				splinters(p, 3, 26, 1.5, UP * 6, fy)
				Forms.puff(p + V(0, -1.6, 0), V(rng:NextNumber(-9, 9), rng:NextNumber(2, 7), rng:NextNumber(-9, 9)), rng:NextNumber(1.7, 2.9), i % 3 == 0 and FROST or SNOW, { life = rng:NextNumber(0.45, 0.7), wait = 0.03, tr = 0.3 })
			end
			local S = pics("frost", "star_white", "soft_glow")
			if S then
				S.emit(s.a:Lerp(s.b, 0.5), 1, "soft_glow", { color = COLD, size = r * 5, from = 0.6, life = 0.22, tr = 0.35, glow = 1 })
				S.emit(s.b - s.d * 3 + UP, 1, "star_white", { color = PALE, size = r * 2.4, from = 0.3, life = 0.16, tilt = 40, glow = 1, z = 2 })
				for i = 1, LOW and 1 or 3 do
					local g = kit.ground(s.a:Lerp(s.b, (i - 0.5) / (LOW and 1 or 3)))
					if g then
						S.ground("frost", g, { r0 = r * 0.4, r1 = r * 1.15, grow = 0.12, hold = 1.1, fade = 0.9, lift = 0.05 + i * 0.01, glow = 1.4 })
					end
				end
			end
			kit.puff(s.a:Lerp(s.b, 0.6), 30, { color = WHITE, color2 = ICE, size = 0.8, life = 0.7, speed = 34 })
		end)
	end

	---------------------------------------------------------------------------
	-- GLACIER SPIKES. Главная картинка: из морозного узора разом встаёт корона синих кристаллов со светом внутри и лопается снегом.
	local function spikesWind(rig, s, wind, focus)
		local at = kit.ground(s.a) or s.a
		local n = LOW and 6 or 10
		local turn = rng:NextNumber(0, 6.28)
		for i = 1, n do
			local a = turn + i / n * math.pi * 2 + rng:NextNumber(-0.12, 0.12)
			local long = i % 2 == 0
			fern(at + V(-math.sin(a), 0, -math.cos(a)) * 0.6, a, s.r * (long and 0.96 or 0.68), wind * 0.72, wind + 1.5, { wait = wind * (long and 0.1 or 0.22), rig = rig, color = long and FROST or WHITE })
		end
		-- снежинки поднимаются с узора: холод тянет вверх
		for i = 1, many(10) do
			local h = Forms.take("shard" .. (i % 3 + 1), i % 2 == 0 and WHITE or FROST, NEON, 0)
			local a, d = rng:NextNumber(0, 6.28), s.r * rng:NextNumber(0.3, 0.9)
			local p, y = at + V(math.cos(a) * d, 0, math.sin(a) * d), rng:NextNumber(2, 4.5)
			Forms.put(h, CF(0, 1e4, 0), Vector3.one)
			Forms.act(wind * 0.6, { h }, function(t, k)
				if rig.dead then
					return true
				end
				Forms.put(h, CF(p + V(0, y * k, 0)) * ANG(1.57 + t * 2, a + t * 5, 0), Vector3.one * 0.75 * math.sin(math.min(1, k * 1.05 + 0.03) * math.pi))
			end, wind * rng:NextNumber(0.1, 0.4))
		end
		if focus then
			Cine.dim(0.7, wind + 0.75)
			Cine.hold(-4, wind)
		end
	end

	local STAND = 0.62 -- столько корона стоит, потом лопается
	local function glacier(s, heroId, focus)
		local at = kit.ground(s.a) or s.a
		local big = s.r / 9
		local turn = rng:NextNumber(0, 6.28)
		local fy = at.Y + 0.2
		-- удар клинка: вспышка и рваная волна снега до края зоны
		Forms.glint(at + V(0, 1.4, 0), 10 * big, WHITE, 0.2)
		Forms.blow("surge", { core = WHITE, color = COLD, edge = NIGHT, life = 0.4, at = function(k)
			local r = s.r * (0.25 + 0.75 * (1 - (1 - math.min(1, k * 1.5)) ^ 3))
			return CF(at + V(0, 0.1, 0)) * ANG(0, turn, 0), V(r, 9 * big * (1 - k * 0.6), r)
		end })
		-- кристаллы: ближний ряд ниже, крайний выше и наклонён наружу, герой в середине виден
		local list = {}
		local function grow(ang, dist, h, w, tilt, wait)
			local out = V(math.cos(ang), 0, math.sin(ang))
			local p = at + out * dist
			local v = { y = p.Y, p = p, h = h, w = w, rot = CFrame.lookAt(Vector3.zero, out) * ANG(-tilt, 0, rng:NextNumber(-0.12, 0.12)) * ANG(0, rng:NextNumber(0, 6.28), 0) }
			local name = "crystal" .. rng:NextInteger(1, 3)
			v.ice = Forms.take(name, WHITE, SMOOTH, 0.08)
			v.core = Forms.take("needle", hex("BFF2FF"), NEON, 0)
			Forms.put(v.ice, CF(0, 1e4, 0), Vector3.one)
			Forms.put(v.core, CF(0, 1e4, 0), Vector3.one)
			table.insert(list, v)
			Fx.Drop.add({ pos = p, life = STAND + 0.3, move = function(dy)
				v.y += dy
			end })
			local life = STAND + wait * 0.4 + rng:NextNumber(0, 0.05)
			Forms.act(life, { v.ice, v.core }, function(t)
				local k = Forms.over(t / 0.16)
				local shiver = t > life - 0.14 and rng:NextNumber(-0.035, 0.035) or 0
				if shiver ~= 0 and not v.lit then
					v.lit = true
					Forms.paint(v.core, WHITE)
				end
				local cf = CF(p.X, v.y, p.Z) * v.rot * ANG(shiver, 0, shiver)
				-- пока растёт, он тоньше: будто выстрелил из земли
				local thick = w * (0.5 + 0.5 * math.min(1, t / 0.2))
				Forms.put(v.ice, cf, V(thick, math.max(0.05, h * k), thick))
				Forms.put(v.core, cf * CF(0, h * k * 0.4, 0) * ANG(math.pi / 2, 0, 0), V(w * 0.13, w * 0.13, math.max(0.05, h * k * (v.lit and 0.95 or 0.7))))
				if t >= life - 0.02 and not v.burst then
					v.burst = true
					local mid = (cf * CF(0, h * 0.45, 0)).Position
					splinters(mid, 5, 24, h * 0.3, out * 9, fy)
					splinters(mid + v.rot.UpVector * h * 0.3, 2, 18, h * 0.22, out * 6, fy)
					Forms.puff(mid, out * 9 + UP * 3, h * 0.46, SNOW, { life = 0.7, up = 2, tr = 0.3 })
					if not LOW then
						Forms.puff(mid - UP * h * 0.3, out * 14, h * 0.32, FROST, { life = 0.55, tr = 0.3 })
					end
				end
			end, wait)
		end
		for i = 1, LOW and 5 or 7 do
			grow(turn + i / (LOW and 5 or 7) * math.pi * 2, s.r * 0.5, rng:NextNumber(4, 5.2) * big, rng:NextNumber(5.4, 6.6) * big, 0.55, 0)
		end
		local n = LOW and 8 or 13
		for i = 1, n do
			local a = turn + (i + 0.5 + rng:NextNumber(-0.15, 0.15)) / n * math.pi * 2
			grow(a, s.r * 0.86, (i % 2 == 0 and 10.5 or 7.4) * rng:NextNumber(0.9, 1.1) * big, rng:NextNumber(8.5, 10.5) * big, i % 2 == 0 and 0.26 or 0.5, 0.05 + rng:NextNumber(0, 0.04))
		end
		for i = 1, many(12) do
			local a = i / many(12) * math.pi * 2
			local o = V(math.cos(a), 0, math.sin(a))
			Forms.puff(at + o * s.r * 0.5 + UP * 0.6, o * 24, rng:NextNumber(1.5, 2.6) * big, i % 3 == 0 and FROST or SNOW, { life = 0.45, tr = 0.3 })
		end
		splinters(at + UP, 10, 30, 1.4, nil, fy)
		kit.puff(at + UP, 24, { color = WHITE, color2 = ICE, size = 0.9, life = 0.6, speed = 34 })
		kit.light(at + UP * 3, COLD, math.min(48, s.r * 4), 7, STAND + 0.2)
		Fx.addShake(0.65, s.a)
		Fx.heroSound(heroId, "g2", s.a)
		if focus then
			Fx.stopUntil = os.clock() + 0.08
			Cine.impact(0.5)
			Cine.punch(5)
		end
		local S = pics("frost", "ice_sheet", "soft_glow", "smoke")
		if S then
			S.ground("frost", at, { r0 = s.r * 0.6, r1 = s.r, grow = 0.12, hold = 1.3, fade = 1, lift = 0.04, glow = 1.5 })
			S.emit(at + UP * 2, 1, "soft_glow", { color = COLD, size = s.r * 1.8, from = 0.5, life = 0.3, tr = 0.4, glow = 1 })
			S.emit(at + UP * 2, LOW and 2 or 5, "ice_sheet", { size = 4.5 * big, life = 0.6, speed = 16, tilt = 30, glow = 0.3 })
		end
		task.delay(STAND, function()
			if S then
				S.emit(at + UP * 4, LOW and 3 or 8, "smoke", { color = SNOW, size = 7 * big, from = 0.4, life = 1, speed = 15, up = 2, tr = 0.35, tilt = 180, spin = 25, lit = 0.4 })
			end
			Fx.heroSound(heroId, "h2", s.a)
			Fx.addShake(0.45, s.a)
			kit.light(at + UP * 4, FROST, math.min(48, s.r * 4), 6, 0.35)
			-- вторая волна: корона снежной пыли
			Forms.blow("crown", { core = WHITE, color = FROST, edge = NAVY, life = 0.45, wait = 0.03, cut = { 0.2, 0.45 }, at = function(k)
				local g = Forms.over(k * 2.6)
				return CF(at) * ANG(0, turn + 0.3, 0), V(s.r * 0.95 * (0.7 + 0.35 * g), 7.5 * big * (0.3 + 0.7 * g) * (1 - 0.4 * k), s.r * 0.95 * (0.7 + 0.35 * g))
			end })
			kit.puff(at + UP * 4, 40, { color = WHITE, color2 = PALE, size = 0.55, life = 1.3, speed = 26, up = -7 })
		end)
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	function Frost.swing(rig, kind, shapes, wind, _, focus)
		local s = shapes[1]
		if kind == "wail" then
			rig:slash(kind, wind, s.d)
			if focus then
				-- мир темнеет, камера отходит, чтобы дух вошёл в кадр
				Cine.dim(1, wind + shapes[#shapes].t + 0.7)
				Cine.hold(9, wind + shapes[#shapes].t + 0.5)
			end
			return Demon.summon(rig, shapes, wind, focus)
		end
		Blade.swing(rig, kind, s, wind)
		kit.gather(s.a, 8 * rig.scale, wind, WHITE, ICE, rig.scale)
		if kind == "lunge" then
			local cut = shapes[#shapes]
			if cut.d.Y < STEEP then
				cut.mouth, cut.rig = mouthOf(cut), rig
				boreWind(rig, cut, wind, focus)
			else
				lungeWind(rig, cut, wind, focus)
			end
			if rig.crewOn then
				return rig:dance(kind, wind, s.d, cut.d.Y < STEEP and math.asin(-cut.d.Y) or 0)
			end
		else
			spikesWind(rig, s, wind, focus)
		end
	end

	---------------------------------------------------------------------------
	-- LANTERN WAIL, КРИК. Главная картинка: над героем рогатый дух в рваном саване, пасть до груди, и крик рвёт воздух кольцом до края зоны.
	-- Урон приходит на LEAD позже, чем крик вырвался: за это время волна доходит до края
	local LEAD = 0.14
	local TEAL, ABYSS, VIOLET = hex("19D9C0"), hex("06323E"), hex("3A1C78")
	local function wave(shapes, i, heroId, focus)
		local s = shapes[i]
		local at = kit.ground(s.a) or s.a - V(0, 3, 0)
		local r, last = s.r, i == #shapes
		local turn = rng:NextNumber(0, 6.28)
		local edge = last and VIOLET or ABYSS
		-- 1. из пасти бьёт рваная воронка
		local mouth, size = Demon.mouth(shapes)
		if mouth then
			local L = (7 + 4.5 * i) * size
			Forms.blow("cry", { core = WHITE, color = SOUL, edge = edge, life = 0.26 + 0.05 * i, cut = { 0.16, 0.6 }, at = function(k)
				local g = Forms.over(k * 3)
				local m = Demon.mouth(shapes) or mouth
				return m * ANG(last and -1.15 or -0.45, 0, turn + k * 1.5), V(L * 0.42 * g * (1 - 0.6 * k), L * 0.42 * g, L * (0.45 + 0.55 * g))
			end })
			Forms.glint(mouth.Position, (5 + 2.5 * i) * size, WHITE, 0.16)
		end
		-- 2. по земле до края бежит рваный вал
		for j = 1, last and 2 or 1 do
			Forms.blow("surge", { core = WHITE, color = j == 1 and TEAL or SOUL, edge = edge, life = 0.36 + 0.04 * i, wait = (j - 1) * 0.09, cut = { 0.4, 0.7 }, at = function(k)
				local g = 1 - (1 - math.min(1, k * 1.7)) ^ 2.6
				local rr = r * (0.16 + 0.84 * g) * (j == 1 and 1 or 0.72)
				return CF(at) * ANG(0, turn + j, 0), V(rr, (4.5 + 3.2 * i) * (r / 14) * (1 - 0.55 * k) + 1.5, rr)
			end })
		end
		-- 3. рваные полумесяцы летят во все стороны: воздух режет на куски
		local n = many(({ 6, 8, 11 })[math.min(i, 3)])
		for j = 1, n do
			local a = turn + j / n * math.pi * 2
			local high, roll, big = rng:NextNumber(0.5, 5 + i), rng:NextNumber(-0.7, 0.7), rng:NextNumber(0.8, 1.25) * (1.7 + 0.75 * i) * r / 14
			Forms.blow("crescent", { core = WHITE, color = j % 3 == 0 and PALE or SOUL, edge = j % 2 == 0 and edge or nil, life = rng:NextNumber(0.28, 0.4), wait = rng:NextNumber(0, 0.05), cut = { 0.3, 0.6 }, at = function(k)
				local g = 1 - (1 - k) ^ 2.2
				return CF(s.a + V(0, high - 1.5, 0)) * ANG(0, a, 0) * CF(0, 0, -r * (0.18 + 0.78 * g)) * ANG(0, 0, roll), V(big * (0.6 + 0.9 * g), big * 1.4, big * (0.6 + 0.9 * g))
			end })
		end
		local S = pics("ghost_wisp", "smoke_ring", "soft_glow", "shock_white")
		if S then
			S.ground("shock_white", at, { r0 = r * 0.2, r1 = r, grow = 0.3, hold = 0.1, fade = 0.25, lift = 0.12 + i * 0.02, glow = 1.6 })
			S.emit(s.a + UP * 3, LOW and 1 or 2 + i, "ghost_wisp", { color = SOUL, size = 3.5 + i, from = 0.5, life = 0.9, speed = r, up = 5, tr = 0.35, tilt = 40, glow = 0.8 })
			if mouth then
				S.emit(mouth.Position, 1, "soft_glow", { color = SOUL, size = (5 + 2 * i) * size, from = 0.5, life = 0.25, tr = 0.3, glow = 1, z = 1 })
				S.emit(mouth.Position, 1, "smoke_ring", { color = PALE, size = (6 + 3 * i) * size, from = 0.25, life = 0.35, tr = 0.3, tilt = 180, glow = 0.5 })
			end
		end
		-- 4. землю срывает: пыль и камни
		local color, mat = kit.stuff(s.a)
		for j = 1, many(6 + 3 * i) do
			local a = turn + j * 2.4
			local o = V(math.cos(a), 0, math.sin(a))
			Forms.puff(at + o * r * rng:NextNumber(0.25, 0.7) + UP * 0.5, o * r * 1.6 + UP * 3, rng:NextNumber(1.2, 2.3), color:Lerp(WHITE, 0.25), { life = 0.42, tr = 0.35 })
		end
		Fx.chunks(at + UP, color, 3 + 3 * i, 26 + 8 * i, mat, 0.9)
		if last then
			-- третий: встаёт корона до духа
			Forms.blow("crown", { core = WHITE, color = SOUL, edge = VIOLET, life = 0.5, cut = { 0.22, 0.5 }, at = function(k)
				local g = Forms.over(k * 3)
				return CF(at) * ANG(0, turn, 0), V(r * 0.8 * (0.55 + 0.45 * g), 15 * r / 14 * (0.35 + 0.65 * g) * (1 - 0.35 * k), r * 0.8 * (0.55 + 0.45 * g))
			end })
			splinters(s.a, 12, 46, 1.6, UP * 6, at.Y + 0.2)
			kit.puff(s.a + UP * 3, 40, { color = WHITE, color2 = SOUL, size = 1, life = 0.9, speed = 46 })
		end
		kit.light(s.a + UP * 4, SOUL, math.min(58, r * 3.4), 1.6 + 0.8 * i, 0.4)
		Fx.heroSound(heroId, "h3", s.a, 1.12 - i * 0.12)
		Fx.addShake(0.35 + i * 0.25, s.a)
		if focus then
			Fx.stopUntil = os.clock() + ({ 0.03, 0.05, 0.1 })[math.min(i, 3)]
			Cine.punch(2 + 2 * i)
			if last then
				Cine.impact(0.7)
			end
		end
	end

	-- focus: свой удар или удар босса по нам
	function Frost.burst(shapes, kind, heroId, focus)
		if kind == "lunge" then
			local cut = shapes[#shapes]
			if cut.d.Y < STEEP then
				bore(cut, heroId, focus)
			else
				lunge(cut, heroId, focus)
			end
		elseif kind == "spikes" then
			glacier(shapes[1], heroId, focus)
		else
			for i, s in shapes do
				task.delay(math.max(0, s.t - LEAD), wave, shapes, i, heroId, focus)
			end
		end
	end

	function Frost.step(dt)
		Demon.step(dt)
	end

	return Frost
end
