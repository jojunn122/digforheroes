-- МАГМА BRANNOK: живой ком в чёрной корке (slag), лавовый зверь (crawl), жерла на плечах и 12 кусков с неба (rain), молот (forge, катсцена).
-- Крупное собрано из форм FxMagmaMesh: плиты корки, под ними светится лава. Капли, лужи и молот из неоновых шаров: рядом они сливаются.
-- Капли падают по дуге и растекаются. Лужи лежат на блоках и падают вместе с землёй (Fx.Drop).
-- Время ударов берём из фигур сервера, позу рисует Rig:dance. На телефоне частей вдвое меньше.
return function(Fx, part, tween, Blade)
	local Magma = {}
	local kit, Drop, Cine = Blade.kit, Fx.Drop, Fx.Cine
	local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	local Shapes, Balance = require(Shared.SkillShapes), require(Shared.Balance)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, BASALT, SMOOTH = Enum.Material.Neon, Enum.Material.Basalt, Enum.Material.SmoothPlastic
	local WHITE, YEL, ORG, RED, DARK = hex("FFF0B4"), hex("FFC23A"), hex("FF6A14"), hex("D42A08"), hex("6E1206")
	local CRUST, ROCK, SMOKE, ASH = hex("241816"), hex("4A3A35"), hex("4A3C3A"), hex("1E1817")
	local FUME, DUSK, SLAB = hex("8B7A70"), hex("6A5850"), hex("4E372E") -- дым и корка у форм: в тени они темнее, чем капли
	local Inferno = require(script.Parent.Inferno)(part, kit, { core = WHITE, gold = YEL, coral = ORG, crim = RED, wine = DARK }, Drop)
	local LOW = kit.QUALITY < 1
	local Forms = Fx.Forms
	local HIDE = CF(0, 1e4, 0)
	local PI, TAU = math.pi, math.pi * 2
	local DOWN, UP = V(0, -1, 0), Vector3.yAxis

	---------------------------------------------------------------------------
	-- ПУЛ капель: одна и та же деталь служит лавой, коркой и дымкой
	local pool = {}
	local function take(color, mat)
		local q = table.remove(pool)
		if not q then
			q = part(Vector3.one, HIDE, color, 1, nil, NEON)
			local m = Instance.new("SpecialMesh")
			m.MeshType = Enum.MeshType.Sphere
			m.Parent = q
		end
		q.Color, q.Material, q.Transparency = color, mat or NEON, 1
		return q
	end
	local function give(q)
		q.Transparency, q.CFrame = 1, HIDE
		if #pool < 420 then
			table.insert(pool, q)
		else
			q:Destroy()
		end
	end
	local function n1(a, b)
		return math.clamp(math.noise(a + 0.37, b, 0.61) * 1.8, -1, 1)
	end
	local function ss(a, b, t)
		local k = math.clamp((t - a) / (b - a), 0, 1)
		return k * k * (3 - 2 * k)
	end
	local function out3(k)
		return 1 - (1 - math.clamp(k, 0, 1)) ^ 3
	end
	-- температура: 1 = почти белая, 0.66 жёлтая, 0.33 оранжевая, 0 тёмная корка
	local function heat(k)
		if k > 0.66 then
			return YEL:Lerp(WHITE, math.min(1, (k - 0.66) / 0.34))
		elseif k > 0.33 then
			return ORG:Lerp(YEL, (k - 0.33) / 0.33)
		end
		return CRUST:Lerp(ORG, math.max(0, k) / 0.33)
	end
	local function ground(pos)
		return kit.ground(pos + V(0, 3, 0)) or pos
	end
	local function flatDir(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	-- повернуть деталь длинной стороной Y вдоль dir
	local function along(pos, dir)
		local up = math.abs(dir.Y) > 0.95 and Vector3.xAxis or Vector3.yAxis
		return CFrame.lookAt(pos, pos + dir, up) * ANG(-PI / 2, 0, 0)
	end
	local function alive(rig)
		return rig and not rig.dead and rig.frames.root ~= nil
	end
	-- точка у кулака: far от плеча вдоль прямой руки. У героя с локтями считаем от настоящей кисти
	local function palm(rig, side, far)
		local fist = rig.crewOn and rig.frames["fist" .. side]
		return (fist and fist * CF(0, -(far - 1.35) * rig.scale, 0) or rig.frames["arm" .. side] * CF(0, -far * rig.scale, 0)).Position
	end
	local function sparks(pos, n, speed, size)
		kit.puff(pos, n, { color = WHITE, color2 = RED, size = size or 0.35, life = 0.8, speed = speed or 18, up = -8 })
	end
	local function smoke(pos, n, size, life, tr)
		kit.puff(pos, n, { texture = kit.PUFF, color = SMOKE, color2 = ASH, size = size, size2 = size * 2.6, tr = tr or 0.5, life = life or 1.6, speed = size * 2.5, up = 6 })
	end

	---------------------------------------------------------------------------
	-- КАПЛИ: летят по дуге, вытягиваются в полёте, на земле шлёпаются в маленькое пятно
	local drops, splats = {}, {}
	local MAXDROPS = LOW and 30 or 190
	local function drop(pos, v, s, o)
		if #drops >= MAXDROPS then
			return
		end
		o = o or {}
		table.insert(drops, { q = take(heat(o.hot or 0.7)), pos = pos, v = v, s = s, t = 0, floor = o.floor or pos.Y - 60, life = o.life or 2.4, hot = o.hot or 0.7, g = o.g or 62, rock = o.rock, spin = rng:NextNumber(4, 12) })
		if o.rock then
			drops[#drops].q.Material = BASALT
		end
	end
	-- всплеск: корона капель вверх и в стороны
	local function splash(g, n, speed, size, up, floor)
		for _ = 1, math.ceil(n * kit.QUALITY) do
			local a = rng:NextNumber(0, TAU)
			local out = speed * rng:NextNumber(0.25, 1)
			drop(g + V(math.cos(a) * 0.6, 0.4, math.sin(a) * 0.6), V(math.cos(a) * out, speed * (up or 0.9) * rng:NextNumber(0.6, 1.25), math.sin(a) * out), size * rng:NextNumber(0.5, 1.3), { hot = rng:NextNumber(0.5, 0.95), floor = floor or g.Y })
		end
	end
	local function rocks(g, n, speed, size)
		for _ = 1, math.ceil(n * kit.QUALITY) do
			local a, out = rng:NextNumber(0, TAU), speed * rng:NextNumber(0.3, 1)
			drop(g + V(0, 0.8, 0), V(math.cos(a) * out, speed * rng:NextNumber(0.7, 1.3), math.sin(a) * out), size * rng:NextNumber(0.6, 1.4), { hot = 0.12, floor = g.Y, rock = true })
		end
	end
	local function splat(pos, s, hot)
		if #splats > (LOW and 10 or 46) then
			return
		end
		local o = { q = take(heat(hot)), pos = pos, s = s, t = 0, hot = hot, life = rng:NextNumber(0.7, 1.2) }
		o.drop = Drop.add({ pos = pos, move = function(dy)
			o.pos += V(0, dy, 0)
		end })
		table.insert(splats, o)
	end
	local function stepDrops(dt)
		for i = #drops, 1, -1 do
			local o = drops[i]
			o.t += dt
			o.v -= V(0, o.g * dt, 0)
			local to = o.pos + o.v * dt
			local hit = o.v.Y < 0 and to.Y <= o.floor
			if hit then
				-- земля могла уйти вниз: блок сломали, пока капля летела
				local g = kit.ground(to + V(0, 1, 0), 40)
				if g and g.Y < o.floor - 1 then
					o.floor, hit = g.Y, false
				end
			end
			if hit or o.t >= o.life then
				drops[i] = drops[#drops]
				drops[#drops] = nil
				give(o.q)
				if hit and not o.rock then
					splat(V(to.X, o.floor, to.Z), o.s, o.hot)
				end
				continue
			end
			o.pos = to
			local sp = o.v.Magnitude
			local st = o.rock and 1 or 1 + math.min(1.3, sp / 40)
			o.q.Size = o.rock and V(o.s, o.s * 0.8, o.s * 1.1) or V(o.s / math.sqrt(st), o.s * st, o.s / math.sqrt(st))
			o.q.CFrame = o.rock and CF(o.pos) * ANG(o.t * o.spin, o.t * 3, 0) or along(o.pos, sp > 0.1 and o.v.Unit or DOWN)
			o.q.Color, o.q.Transparency = heat(o.hot - o.t * 0.22), 0
		end
		for i = #splats, 1, -1 do
			local o = splats[i]
			o.t += dt
			local k = o.t / o.life
			if k >= 1 then
				splats[i] = splats[#splats]
				splats[#splats] = nil
				o.drop.dead = true
				give(o.q)
				continue
			end
			local w = o.s * (1.2 + 1.5 * out3(o.t / 0.16)) * (1 - 0.4 * k)
			o.q.Size, o.q.CFrame = V(w, 0.16 * (1 - k) + 0.05, w), CF(o.pos + V(0, 0.04, 0))
			o.q.Color, o.q.Transparency = heat(o.hot * (1 - k)), ss(0.7, 1, k)
		end
	end

	---------------------------------------------------------------------------
	-- ЛУЖА. Из нескольких пятен, каждое лежит на своём блоке и падает само. Слои: тёмная корка по краю,
	-- оранжевая лава, яркая жила, которая медленно течёт. Сверху плавают куски корки и лопаются пузыри.
	-- o: c, r, till (когда остыла), light, quiet (без дыма), thin (след: одно пятно)
	local pools = {}
	local function newPool(o)
		local v = { c = ground(o.c), r = o.r, till = o.till, t = 0, seed = rng:NextNumber(0, 90), lobes = {}, pulse = 0, bubbleAt = rng:NextNumber(0.2, 0.6), bubbles = {}, group = o.group }
		local n = o.thin and 1 or LOW and 2 or o.small and 4 or 6
		for i = 1, n do
			local a = i / math.max(1, n - 1) * TAU + rng:NextNumber(-0.35, 0.35)
			local d = i == 1 and 0 or o.r * rng:NextNumber(0.42, 0.6)
			local L = { off = V(math.cos(a) * d, 0, math.sin(a) * d), r = o.r * (n == 1 and 0.95 or i == 1 and 0.66 or rng:NextNumber(0.4, 0.58)), seed = v.seed + i * 5.3, fell = 0 }
			local g = ground(v.c + L.off)
			L.y = g.Y
			L.crust, L.lava, L.core = take(CRUST, BASALT), take(ORG), take(YEL)
			if not o.thin and i <= (LOW and 1 or 4) then
				L.plate = take(CRUST, BASALT)
			end
			L.drop = Drop.add({ pos = g, move = function(dy)
				L.y += dy
				L.fell = math.min(5, L.fell - dy)
			end, land = function(speed)
				-- шлёпнулась на дно: брызги
				L.squash = 1
				if speed > 16 then
					splash(V(v.c.X + L.off.X, L.y, v.c.Z + L.off.Z), LOW and 1 or 3, 9, 0.4, 1)
				end
			end })
			v.lobes[i] = L
		end
		if o.light then
			v.holder = part(V(o.r * 1.6, 0.2, o.r * 1.6), CF(v.c + V(0, 1, 0)), ORG, 1)
			v.lamp = Instance.new("PointLight")
			v.lamp.Color, v.lamp.Range, v.lamp.Brightness, v.lamp.Shadows = ORG, math.min(40, o.r * 7), 0, false
			v.lamp.Parent = v.holder
			v.ember = kit.emitter(v.holder, { color = WHITE, color2 = RED, size = 0.26, size2 = 0, life = 1.5, speed = 4, rate = 14, up = 8 })
			v.fume = kit.emitter(v.holder, { texture = kit.PUFF, color = SMOKE, color2 = ASH, size = 1.2, size2 = 3.4, tr = 0.72, life = 2.4, speed = 2, rate = 3, up = 5 })
		end
		table.insert(pools, v)
		return v
	end
	local COOL = 1.5 -- столько секунд лужа темнеет и уходит в корку
	local function dropPool(v)
		for _, L in v.lobes do
			L.drop.dead = true
			for _, q in { L.crust, L.lava, L.core, L.plate } do
				give(q)
			end
			if L.strand then
				give(L.strand)
			end
		end
		for _, b in v.bubbles do
			give(b.q)
		end
		if v.holder then
			v.holder:Destroy()
		end
	end
	local function stepPools(dt)
		local now = os.clock()
		for i = #pools, 1, -1 do
			local v = pools[i]
			v.t += dt
			local over = now - v.till
			if over >= COOL then
				table.remove(pools, i)
				dropPool(v)
				continue
			end
			local grow = out3(v.t / 0.55)
			local cool = math.clamp(over / COOL, 0, 1) -- 0 = горит
			v.pulse = math.max(0, v.pulse - dt * 3)
			local bye = ss(0.6, 1, cool)
			local mid = 0
			for _, L in v.lobes do
				local t = v.t + L.seed
				L.fell = math.max(0, L.fell - dt * 6)
				L.squash = math.max(0, (L.squash or 0) - dt * 3)
				-- вязко растекается от середины, край медленно дышит
				local r = L.r * (0.35 + 0.65 * grow) * (1 + 0.06 * n1(L.seed, v.t * 0.9) + 0.18 * L.squash)
				local at = V(v.c.X + L.off.X * grow, L.y, v.c.Z + L.off.Z * grow)
				mid += L.y / #v.lobes
				local lift = 0.1 * v.pulse
				L.crust.Size, L.crust.CFrame = V(r * 2.2, 0.26, r * 2.1), CF(at + V(0, 0.03, 0)) * ANG(0, L.seed, 0)
				L.crust.Transparency = bye
				L.lava.Size, L.lava.CFrame = V(r * 1.9, 0.4 + lift, r * 1.8) * (1 - 0.45 * cool), CF(at + V(0, 0.05, 0)) * ANG(0, L.seed, 0)
				L.lava.Color, L.lava.Transparency = heat((0.36 + 0.07 * n1(L.seed + 3, v.t * 1.3) + 0.2 * v.pulse) * (1 - cool)), bye
				-- яркая жила ползёт по пятну, каждый раз по-другому
				local fx, fz = n1(L.seed + 11, v.t * 0.45) * r * 0.4, n1(L.seed + 23, v.t * 0.45) * r * 0.4
				L.core.Size = V(r * (0.95 + 0.25 * n1(L.seed + 7, v.t)), 0.5 + lift, r * (0.42 + 0.14 * n1(L.seed + 9, v.t))) * (1 - 0.8 * cool)
				L.core.CFrame = CF(at + V(fx, 0.06, fz)) * ANG(0, L.seed * 2 + 0.7 * n1(L.seed + 31, v.t * 0.3), 0)
				L.core.Color, L.core.Transparency = heat((0.66 + 0.1 * n1(t, v.t * 2) + 0.3 * v.pulse) * (1 - cool)), math.max(bye, ss(0.3, 0.7, cool))
				if L.plate then
					local a = L.seed + v.t * 0.12
					L.plate.Size = V(r * 0.6, 0.18, r * 0.44)
					L.plate.CFrame = CF(at + V(math.cos(a) * r * 0.45, 0.2 + 0.03 * math.sin(v.t * 2 + L.seed), math.sin(a) * r * 0.45)) * ANG(0.06 * math.sin(v.t * 1.7 + L.seed), a * 2, 0.05)
					L.plate.Transparency = math.max(1 - ss(0.4, 1, v.t), bye)
				end
				-- пока падает, за пятном тянется густая струя
				if L.fell > 0.4 then
					L.strand = L.strand or take(ORG)
					local w = math.min(0.9, r * 0.4) * (1 - L.fell / 9)
					L.strand.Size, L.strand.CFrame = V(w, L.fell * 1.3, w), CF(at + V(0, L.fell * 0.6, 0))
					L.strand.Color, L.strand.Transparency = heat(0.5), 0
				elseif L.strand then
					give(L.strand)
					L.strand = nil
				end
			end
			-- пузыри: надуваются и лопаются каплями
			if v.t > v.bubbleAt and cool == 0 and #v.lobes > 1 then
				v.bubbleAt = v.t + rng:NextNumber(0.25, 0.7) * (LOW and 2 or 1)
				local L = v.lobes[rng:NextInteger(1, #v.lobes)]
				local a, d = rng:NextNumber(0, TAU), L.r * 0.5 * rng:NextNumber()
				table.insert(v.bubbles, { q = take(ORG), L = L, off = V(math.cos(a) * d, 0, math.sin(a) * d), s = rng:NextNumber(0.5, 1) * math.clamp(v.r / 3, 0.7, 1.6), t = 0 })
			end
			for j = #v.bubbles, 1, -1 do
				local b = v.bubbles[j]
				b.t += dt
				local k = b.t / 0.5
				local at = V(v.c.X + b.L.off.X + b.off.X, b.L.y + 0.15, v.c.Z + b.L.off.Z + b.off.Z)
				if k >= 1 then
					table.remove(v.bubbles, j)
					give(b.q)
					if cool == 0 then
						splash(at, 2, 7, 0.26, 1.3)
					end
				else
					b.q.Size, b.q.CFrame = V(1, 0.9, 1) * b.s * math.sin(k * PI * 0.55), CF(at)
					b.q.Color, b.q.Transparency = heat(0.4 + 0.45 * k), 0
				end
			end
			if v.holder then
				v.holder.CFrame = CF(v.c.X, mid + 0.8, v.c.Z)
				v.lamp.Brightness = (2 + 0.6 * n1(v.seed, v.t * 3) + 2 * v.pulse) * grow * (1 - cool)
				v.ember.Rate, v.fume.Rate = 14 * kit.QUALITY * (1 - cool), 3 * kit.QUALITY * (1 + cool) * (1 - bye)
				Fx.keepGlow(0.2 * (1 - cool), v.c)
			end
		end
	end
	-- один тик урона: лужа вспыхивает и плюётся
	local function poolTick(v)
		if v and os.clock() < v.till then
			v.pulse = 1
			splash(V(v.c.X, v.lobes[1].y, v.c.Z), LOW and 1 or 3, 10, 0.34, 1.2)
		end
	end

	---------------------------------------------------------------------------
	-- СГУСТОК: комок живой магмы. Ядро, капли вокруг него переливаются по шуму, сверху корка, снизу течёт.
	-- at(t): место и размер, nil = конец. За летящим тянется жидкий хвост
	local globs = {}
	local function glob(at, o)
		o = o or {}
		local v = { at = at, t = 0, seed = rng:NextNumber(0, 90), blobs = {}, tail = {}, past = {}, drip = 0, floor = o.floor, done = o.done }
		v.core = take(WHITE)
		for i = 1, LOW and 3 or 9 do
			v.blobs[i] = { q = take(i % 3 == 0 and CRUST or ORG, i % 3 == 0 and BASALT or NEON), crust = i % 3 == 0, dir = rng:NextUnitVector(), s = rng:NextNumber(0.55, 0.8), seed = i * 7.1 }
		end
		for i = 1, o.tail and (LOW and 3 or 8) or 0 do
			v.tail[i] = take(ORG)
		end
		table.insert(globs, v)
		return v
	end
	local function stepGlobs(dt)
		for i = #globs, 1, -1 do
			local v = globs[i]
			v.t += dt
			local pos, s = v.at(v.t)
			if not pos then
				table.remove(globs, i)
				give(v.core)
				for _, b in v.blobs do
					give(b.q)
				end
				for _, q in v.tail do
					give(q)
				end
				if v.done and v.last then
					v.done(v.last)
				end
				continue
			end
			s = math.max(0.05, s)
			local vel = v.last and dt > 0 and (pos - v.last) / dt or Vector3.zero
			v.last = pos
			v.core.Size, v.core.CFrame = Vector3.one * s * (0.86 + 0.05 * n1(v.seed, v.t * 5)), CF(pos)
			v.core.Color, v.core.Transparency = heat(0.8 + 0.15 * n1(v.seed + 5, v.t * 4)), 0
			for _, b in v.blobs do
				-- каждая капля то вылезает из комка, то тонет в нём
				local spin = ANG(v.t * 1.4 + b.seed, v.t * 1.1, 0)
				local d = spin:VectorToWorldSpace(b.dir) * s * (0.32 + 0.12 * n1(b.seed + v.seed, v.t * 2.4))
				local w = s * b.s * (b.crust and 0.62 or 0.8 + 0.2 * n1(b.seed, v.t * 3))
				b.q.Size, b.q.CFrame = V(w, w * (b.crust and 0.5 or 0.95), w), along(pos + d * (b.crust and 1.25 or 1), d.Unit)
				b.q.Transparency = 0
				if not b.crust then
					b.q.Color = heat(0.44 + 0.16 * n1(b.seed + 40, v.t * 3))
				end
			end
			-- хвост: прошлые места, капли тоньше и холоднее
			table.insert(v.past, 1, pos)
			v.past[26] = nil
			for j, q in v.tail do
				local p0 = v.past[math.min(#v.past, 1 + math.floor(j * 2))]
				local p1 = v.past[math.min(#v.past, 1 + math.floor(j * 2 + 2))]
				local d = p0 - p1
				local k = 1 - j / (#v.tail + 1)
				local w = s * 0.75 * k
				q.Size = V(w, math.max(w, d.Magnitude * 1.5), w)
				q.CFrame = along(p0 + V(n1(j, v.t * 4), n1(j + 9, v.t * 4), 0) * s * 0.12 - V(0, j * 0.03 * s, 0), d.Magnitude > 0.05 and d.Unit or DOWN)
				q.Color, q.Transparency = heat(0.3 + 0.4 * k), d.Magnitude > 0.02 and 0 or 1
			end
			v.drip -= dt
			if v.drip <= 0 then
				v.drip = (LOW and 0.14 or 0.06) + rng:NextNumber(0, 0.05)
				drop(pos - V(0, s * 0.4, 0) + rng:NextUnitVector() * s * 0.2, vel * 0.25 + V(rng:NextNumber(-2, 2), -2, rng:NextNumber(-2, 2)), s * rng:NextNumber(0.14, 0.26), { hot = 0.62, floor = v.floor })
			end
			Fx.keepGlow(0.25, pos)
		end
	end

	---------------------------------------------------------------------------
	-- ВОЛНА магмы: вал капель бежит по земле, встаёт стеной и опадает
	local waves = {}
	local function wave(g, r0, r1, life, h, n)
		local v = { g = g, r0 = r0, r1 = r1, life = life, h = h, t = 0, parts = {}, seed = rng:NextNumber(0, 50) }
		for i = 1, LOW and math.min(n, math.max(10, math.ceil(n * 0.4))) or n do
			v.parts[i] = { take(ORG), take(YEL) }
		end
		table.insert(waves, v)
	end
	local function stepWaves(dt)
		for i = #waves, 1, -1 do
			local v = waves[i]
			v.t += dt
			local k = v.t / v.life
			if k >= 1 then
				table.remove(waves, i)
				for _, e in v.parts do
					give(e[1])
					give(e[2])
				end
				continue
			end
			local r = v.r0 + (v.r1 - v.r0) * out3(k)
			local n = #v.parts
			for j, e in v.parts do
				local a = j / n * TAU
				local h = v.h * math.sin(math.min(1, k * 1.15 + 0.08) * PI) * (0.75 + 0.5 * n1(v.seed + j * 0.9, v.t * 3))
				h = math.max(0.1, h)
				local w = r * TAU / n * 1.7
				local cf = CF(v.g) * ANG(0, -a, 0) * CF(r + 0.3 * n1(j, v.t * 2), h * 0.3, 0) * ANG(0, 0, -0.35 - 0.5 * k)
				e[1].Size, e[1].CFrame = V(0.5 + h * 0.4, h, w), cf
				e[1].Color, e[1].Transparency = heat(0.42 - 0.3 * k), ss(0.75, 1, k)
				e[2].Size, e[2].CFrame = V(0.4 + h * 0.25, h * 0.75, w * 0.7), cf * CF(-0.25, -h * 0.08, 0)
				e[2].Color, e[2].Transparency = heat(0.8 - 0.5 * k), ss(0.6, 0.95, k)
			end
		end
	end

	-- раскалённые трещины: ломаные, по очереди темнеют. Каждый кусок падает вместе со своим блоком
	local function cracks(pos, n, len, life)
		local w0 = 0.26 * math.sqrt(len / 4)
		local all = LOW and math.ceil(n * 0.4) or n
		for i = 1, all do
			local ang, at, L = i / all * TAU + rng:NextNumber(-0.3, 0.3), pos, len * rng:NextNumber(0.6, 1)
			for k = 1, LOW and 2 or 3 do
				ang += rng:NextNumber(-0.55, 0.55)
				local l = L * (k == 1 and 0.42 or k == 2 and 0.34 or 0.24) * (LOW and 1.3 or 1)
				local to = at + V(math.cos(ang) * l, 0, math.sin(ang) * l)
				local mid = ground((at + to) / 2)
				local cf = CFrame.lookAt(V((at.X + to.X) / 2, mid.Y + 0.05, (at.Z + to.Z) / 2), V(to.X, mid.Y + 0.05, to.Z))
				local under
				for layer = 1, 2 do
					local q = take(layer == 1 and CRUST or YEL, layer == 1 and SMOOTH or NEON)
					local w = w0 * (1.25 - k * 0.25) * (layer == 1 and 2.2 or 1)
					q.Transparency, q.CFrame, q.Size = 0, cf, V(w, 0.12 * layer, 0.1)
					if layer == 1 then
						under = q
					else
						Drop.part(under, life, q)
					end
					tween(q, 0.07 + 0.06 * k, { Size = V(w, 0.12 * layer, l * 1.25) })
					if layer == 2 then
						task.delay(life * 0.25, tween, q, life * 0.45, { Color = RED })
					end
					task.delay(life * 0.7, tween, q, life * 0.3 - 0.02, { Transparency = 1 })
					task.delay(life + 0.03, give, q)
				end
				at = to
			end
		end
	end
	-- вспышка взрыва: жидкий купол, который рвётся на капли
	local function dome(pos, r, life)
		for i, l in { { WHITE, 0.5, 0 }, { YEL, 0.78, 0.15 }, { ORG, 1, 0.4 } } do
			local q = take(l[1])
			q.Transparency, q.Size, q.CFrame = l[3], V(r, r * 0.7, r) * 0.35 * l[2], CF(pos)
			tween(q, life * (0.7 + i * 0.1), { Size = V(r * 2, r * 1.5, r * 2) * l[2], Transparency = 1 })
			task.delay(life + 0.05, give, q)
		end
	end
	local function ring(g, r0, r1, life, color, w)
		local n = LOW and 12 or 26
		for i = 1, n do
			local a = i / n * TAU
			local d = V(math.cos(a), 0, math.sin(a))
			local q = take(color)
			local cf = CFrame.lookAt(g + V(0, 0.2, 0), g + V(0, 0.2, 0) + d)
			q.Transparency, q.Size, q.CFrame = 0.1, V(r0 * TAU / n * 1.8, 0.3, w), cf * CF(0, 0, -r0)
			tween(q, life, { Size = V(r1 * TAU / n * 1.8, 0.08, w * 0.3), CFrame = cf * CF(0, 0, -r1), Transparency = 1 })
			task.delay(life + 0.05, give, q)
		end
	end
	local function feel(pos, shake, stop, focus)
		Fx.addShake(shake, pos)
		Fx.addGlow(shake * 0.8, pos)
		if focus then
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			Cine.impact(math.min(1, shake * 0.85))
			Cine.punch(4 * shake)
		end
	end
	-- общий взрыв магмы. k: сила
	local function boom(g, r, k, o)
		o = o or {}
		dome(g + V(0, 0.5, 0), r * 0.7, 0.34)
		splash(g, 16 * k, 24 * math.sqrt(k), 0.85 * math.sqrt(k), 1.05)
		rocks(g, 6 * k, 26 * math.sqrt(k), 0.8 * math.sqrt(k))
		wave(g, r * 0.25, r * 1.25, 0.55, 1.9 * math.sqrt(k), 18)
		ring(g, r * 0.3, r * 1.7, 0.4, YEL, 0.9)
		cracks(g, o.cracks or 8, r * 1.3, o.life or 2.6)
		Inferno.crown(g, r * 0.4, 3.6 * math.sqrt(k), { lean = 0.55, life = 0.7, n = 10, lite = true })
		sparks(g + V(0, 1, 0), 30 * k, 30, 0.45)
		smoke(g + V(0, 1.2, 0), 5 * k, 1.7 * math.sqrt(k), 1.7, 0.5)
		kit.light(g + V(0, 3, 0), ORG, math.min(60, 34 * k), 6, 0.6)
	end

	---------------------------------------------------------------------------
	-- ЛУЖИ СКИЛЛА: группа. У одного хозяина горит не больше Balance.Burn.max групп, как на сервере
	local groups = {}
	local function newGroup(rig)
		local g = { rig = rig, list = {}, on = true }
		table.insert(groups, g)
		local mine = {}
		for i = #groups, 1, -1 do
			if groups[i].till and os.clock() > groups[i].till + 3 then
				table.remove(groups, i)
			elseif groups[i].rig == rig and groups[i].on then
				table.insert(mine, 1, groups[i])
			end
		end
		for i = 1, #mine - Balance.Burn.max do
			mine[i].on = false
			for _, p in mine[i].list do
				p.till = math.min(p.till, os.clock() + 0.3)
			end
		end
		return g
	end
	local function stepGroups()
		-- хозяин пропал или сменил героя: лужи остывают
		for _, g in groups do
			if g.on and g.rig and not alive(g.rig) then
				g.on = false
				for _, p in g.list do
					p.till = math.min(p.till, os.clock() + 0.3)
				end
			end
		end
	end
	-- лужи из фигур burn. from: откуда вылетают капли, places[i]: свои места (rain)
	local function burnPools(shapes, rig, from, heroId, places)
		local group = newGroup(rig)
		local count = 0
		for _, s in shapes do
			local id = s.pool or s.lob
			if s.burn == 1 then
				count += 1
				local first = id == 1 or places and id % 4 == 1
				local fly = places and 0.02 or 0.38
				local start = places and shapes[id].t or s.t - fly - 0.05
				task.delay(start, function()
					local to = places and places[id] or s.a
					to = ground(to)
					if from and not places then
						-- капля летит из взрыва ровно туда, где будет лужа
						local d = to - from
						drop(from + V(0, 0.8, 0), V(d.X / fly, (d.Y - 0.8) / fly + 62 * fly / 2, d.Z / fly), s.r * 0.55, { hot = 0.75, floor = to.Y })
					end
					task.wait(fly)
					if not group.on then
						return
					end
					group.till = os.clock() + (s.till - start - fly)
					group.list[id] = newPool({ c = to, r = s.r * 1.08, till = group.till, light = first, small = places ~= nil })
				end)
			end
			if s.burn and s.burn > 1 then
				task.delay(s.t, function()
					if group.on then
						poolTick(group.list[id])
					end
				end)
			end
		end
		local b
		for _, s in shapes do
			b = b or s.burn and s
		end
		if b and count > 0 then
			task.delay(b.t, function()
				local loop = Fx.heroLoop(heroId, "b1", b.a)
				local t = 0
				while group.on and t < b.till - b.t do
					t += task.wait(0.1)
				end
				Fx.fadeLoop(loop, 0.8)
			end)
		end
		return group
	end

	---------------------------------------------------------------------------
	-- МОЛОТ: огромная голова из базальта, по которой течёт лава. Продолжение правой руки. grow, till: секунды
	local hammers = {}
	local function hammer(rig, o)
		local v = { rig = rig, t = 0, grow = o.grow, till = o.till, size = o.size, parts = {}, seed = rng:NextNumber(0, 50), drip = 0 }
		local function add(q, cf, size, kind)
			table.insert(v.parts, { q = q, cf = cf, size = size, kind = kind, seed = #v.parts * 3.7 })
		end
		local function block(color, mat, cf, size, kind)
			local q = part(Vector3.one, HIDE, color, 1, nil, mat)
			add(q, cf, size, kind)
		end
		-- рукоять вдоль -Y руки, голова поперёк: длинная сторона вперёд-назад
		block(hex("2B2322"), BASALT, CF(0, -1.5, 0), V(0.34, 3.4, 0.34), "solid")
		for y = 0, 2 do
			block(YEL, NEON, CF(0, -0.7 - y * 0.8, 0), V(0.4, 0.09, 0.4), "vein")
		end
		-- голова: раскалённое нутро, по углам остывшие балки, на концах плиты
		block(ORG, NEON, CF(0, -3.7, 0), V(1.62, 1.62, 3.0), "vein")
		for _, c in { { 1, 1 }, { 1, -1 }, { -1, 1 }, { -1, -1 } } do
			block(hex("3A302D"), BASALT, CF(c[1] * 0.72, -3.7 + c[2] * 0.72, 0) * ANG(0, 0, 0.3), V(0.5, 0.5, 3.1), "solid")
		end
		block(hex("3A302D"), BASALT, CF(0, -3.7, -1.55), V(2.05, 2.05, 0.6), "solid")
		block(hex("3A302D"), BASALT, CF(0, -3.7, 1.55), V(2.05, 2.05, 0.6), "solid")
		for _, z in { -1.18, 0, 1.18 } do
			block(YEL, NEON, CF(0, -3.7, z), V(1.78, 1.78, 0.16), "vein")
		end
		for _, x in { -1, 1 } do
			block(YEL, NEON, CF(x * 0.87, -3.7, 0.1) * ANG(0.7, 0, 0), V(0.06, 1.3, 0.14), "vein")
			block(YEL, NEON, CF(x * 0.87, -3.6, -0.5) * ANG(-0.5, 0, 0), V(0.06, 0.9, 0.12), "vein")
		end
		-- живая лава поверх камня
		for i = 1, LOW and 5 or 20 do
			local d = rng:NextUnitVector()
			add(take(ORG), CF(d.X * 1.0, -3.7 + d.Y * 1.0, d.Z * 1.7), Vector3.one * rng:NextNumber(0.7, 1.35), "lava")
		end
		table.insert(hammers, v)
		return v
	end
	local function stepHammers(dt)
		for i = #hammers, 1, -1 do
			local v = hammers[i]
			v.t += dt
			local rig = v.rig
			if not alive(rig) or v.t >= v.till then
				table.remove(hammers, i)
				if alive(rig) and v.head then
					-- рассыпается каплями и камнями
					splash(v.head, 12, 12, 0.8, 0.8, ground(v.head).Y)
				end
				for _, e in v.parts do
					if e.kind == "lava" then
						give(e.q)
					else
						e.q:Destroy()
					end
				end
				continue
			end
			local g = ss(0, v.grow, v.t)
			local s = rig.scale * v.size * (0.12 + 0.88 * g)
			local hand = rig.frames.armR * CF(0, -1.5 * rig.scale, 0)
			for _, e in v.parts do
				local cf = CF(e.cf.Position * s) * e.cf.Rotation
				if e.kind == "lava" then
					local wob = V(n1(e.seed, v.t * 1.6), n1(e.seed + 9, v.t * 1.6), n1(e.seed + 19, v.t * 1.6)) * 0.3 * s
					e.q.Size, e.q.CFrame = e.size * s * (0.85 + 0.25 * n1(e.seed + 5, v.t * 3)), hand * CF(wob) * cf
					e.q.Color, e.q.Transparency = heat(0.48 + 0.2 * n1(e.seed + 30, v.t * 2)), 1 - math.min(1, g * 3)
				else
					e.q.Size, e.q.CFrame, e.q.Transparency = e.size * s, hand * cf, e.kind == "vein" and 1 - math.min(1, g * 3) or 1 - ss(0.25, 0.7, g)
					if e.kind == "vein" then
						e.q.Color = heat(0.6 + 0.3 * n1(e.seed, v.t * 4))
					end
				end
			end
			local head = (hand * CF(0, -3.7 * s, 0)).Position
			v.head = head
			v.drip -= dt
			if v.drip <= 0 then
				v.drip = LOW and 0.1 or 0.035
				drop(head + rng:NextUnitVector() * s, V(rng:NextNumber(-3, 3), -3, rng:NextNumber(-3, 3)), 0.24 * s * rng:NextNumber(0.6, 1.4), { hot = 0.6, floor = v.floor })
			end
			Fx.keepGlow(0.4 * g, head)
		end
	end

	---------------------------------------------------------------------------
	-- КОМ МАГМЫ в чёрной корке. Корка целая, треснула, облетает (crust1, 2, 3), внутри светится лава
	-- o: life, at(t) -> место, размер, насколько треснул (0..1); fire: спереди пламя; smoke: дым раз в столько секунд; wait
	local function hold(name, color, mat, tr)
		local h = Forms.take(name, color, mat or NEON, tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	local function clod(o)
		local list = { hold("ball1", YEL), hold("crust1", SLAB, BASALT), o.fire and hold("cone1", ORG) or nil, o.fire and not LOW and hold("cone2", YEL) or nil }
		local stage, last, puffAt, dripAt, turn = 1, nil, 0, 0, rng:NextNumber(0, TAU)
		Forms.act(o.life, list, function(t)
			local pos, size, open = o.at(t)
			if not pos then
				return true
			end
			local want = open < 0.34 and 1 or open < 0.72 and 2 or 3
			if want ~= stage then
				stage = want
				Forms.give(list[2])
				list[2] = hold("crust" .. want, SLAB, BASALT)
			end
			local spin = ANG(turn + t * (o.spin or 5), t * 2.3, 0)
			local glow = size * (0.93 + 0.12 * open + 0.03 * math.sin(t * 31))
			Forms.put(list[1], CF(pos) * spin, V(glow, glow, glow))
			Forms.paint(list[1], heat(0.55 + 0.4 * open))
			Forms.put(list[2], CF(pos) * spin, V(size, size, size))
			local d = last and pos - last or Vector3.zero
			if d.Magnitude > 0.05 then
				local back = kit.look(pos, d.Unit)
				for i = 3, 4 do
					if list[i] then
						Forms.put(list[i], back * CF(0, 0, -size * 0.42) * ANG(0, 0, t * (i == 3 and 9 or -13)), V(size * 0.62, size * 0.62, size * (1.9 + math.min(1.5, d.Magnitude))))
					end
				end
			end
			if o.smoke and t >= puffAt then
				puffAt = t + o.smoke * (LOW and 2 or 1)
				Forms.puff(pos - (d.Magnitude > 0.05 and d.Unit or Vector3.zero) * size * 0.5, rng:NextUnitVector() * 2, math.min(2.6, size * rng:NextNumber(0.4, 0.65)), rng:NextNumber() < 0.5 and FUME or DUSK, { life = rng:NextNumber(0.35, 0.6), up = 3 })
			end
			if o.drip and t >= dripAt then
				dripAt = t + (LOW and 0.12 or 0.05)
				drop(pos - V(0, size * 0.35, 0), V(rng:NextNumber(-2, 2), -2, rng:NextNumber(-2, 2)) + d * 8, size * rng:NextNumber(0.12, 0.22), { hot = 0.62, floor = o.drip })
			end
			last = pos
		end, o.wait)
	end
	-- лава стеной: корона с тяжёлыми каплями в три слоя. base.p опускается вместе с землёй
	local function lie(pos, life)
		local base = { p = pos }
		Drop.add({ pos = pos, life = life, move = function(dy)
			base.p += V(0, dy, 0)
		end })
		return base
	end
	local function burstWall(base, r0, r1, h, life, wait, lite)
		Forms.blow("splash", { core = YEL, color = ORG, edge = not lite and RED or nil, edgeTr = 0, life = life, wait = wait, at = function(q)
			local r = r0 + (r1 - r0) * (1 - (1 - q) ^ 2.4)
			-- встаёт быстро, висит и тяжело опадает
			return CF(base.p) * ANG(0, r0, 0), V(r, h * math.sin(math.min(1, 0.14 + q * 0.95) * PI) ^ 0.7, r)
		end })
	end
	local function shell(g, n, speed, size)
		for i = 1, math.ceil(n * (LOW and 0.4 or 1)) do
			local a = i * 2.4
			local out = speed * rng:NextNumber(0.4, 1)
			Forms.fling("shard" .. (i % 3 + 1), g + V(0, 1, 0), V(math.cos(a) * out, speed * rng:NextNumber(0.7, 1.3), math.sin(a) * out), size * rng:NextNumber(0.8, 1.6), i % 4 == 0 and ORG or SLAB, { mat = i % 4 == 0 and NEON or BASALT, g = 85, floor = g.Y + 0.2, life = rng:NextNumber(0.8, 1.3) })
		end
	end
	-- гейзер: пальцы лавы бьют вверх, внутри тонкая белая струя, верх разваливается на капли
	local function geyser(base, w, h, life, wait)
		for i, l in { { RED, 1, 0.8, 0 }, { ORG, 0.72, 1, 1.1 }, { YEL, 0.4, 0.86, 2.2 } } do
			if not (LOW and i == 1) then
				local seen, at = nil, rng:NextInteger(1, 3)
				local list = { hold("splash" .. (at % 2 + 1), l[1]) }
				Forms.act(life, list, function(t, q)
					local stage = q < 0.45 and at % 2 + 1 or 3
					if stage ~= seen and seen then
						Forms.give(list[1])
						list[1] = hold("splash" .. stage, l[1])
					end
					seen = stage
					local up = Forms.over(math.min(1, q * 2.6))
					local r = w * l[2] * (0.3 + 0.34 * q)
					Forms.put(list[1], CF(base.p - V(0, h * 0.5 * ss(0.5, 1, q), 0)) * ANG(0, l[4] + t * 2, 0), V(r, math.max(0.1, h * l[3] * up * (1 - 0.35 * ss(0.5, 1, q))), r))
				end, (wait or 0) + (i - 1) * 0.02)
			end
		end
		local jet = hold("needle", WHITE)
		Forms.act(life * 0.6, { jet }, function(_, q)
			local z = w * 0.2 * (1 - q)
			Forms.put(jet, CF(base.p + V(0, h * 0.5, 0)) * ANG(PI / 2, 0, 0), V(z, z, h * 1.3 * Forms.over(math.min(1, q * 3))))
		end, wait)
	end

	---------------------------------------------------------------------------
	-- ЛАВОВЫЙ ЗВЕРЬ (Molten Crawl): голова, лапы и хребет идут по следу героя, как поезд, за ними раскалённая борозда
	local crawls = {}
	local STEP = 0.62 -- звенья спины через столько радиусов
	local function newCrawl(rig, r, from, till, dir)
		local v = { rig = rig, r = r, from = from, till = till, t = 0, dir = dir, path = {}, bones = {}, seed = rng:NextNumber(0, 50) }
		v.head = { skull = hold("skull1", SLAB, BASALT), face = hold("face1", ORG), maw = hold("maw1", SLAB, BASALT), eyeL = hold("needle", WHITE), eyeR = hold("needle", WHITE), pawL = hold("paw1", hex("7A2A18"), BASALT), pawR = hold("paw1", hex("7A2A18"), BASALT) }
		for i = 1, LOW and 3 or 5 do
			v.bones[i] = { hold("hump1", SLAB, BASALT), hold("lard1", i % 2 == 0 and YEL or ORG) }
		end
		table.insert(crawls, v)
		return v
	end
	local function dropCrawl(v)
		for _, h in v.head do
			Forms.give(h)
		end
		for _, b in v.bones do
			Forms.give(b[1])
			Forms.give(b[2])
		end
		Fx.fadeLoop(v.sound or {}, 0.4)
	end
	-- место на следе: far студов назад от головы
	local function behind(v, at, dir, far)
		local p0 = at
		for _, p in v.path do
			local d = (p0 - p).Magnitude
			if d >= far then
				return p0:Lerp(p, far / d), (p0 - p).Unit
			end
			far -= d
			if d > 0.01 then
				dir = (p0 - p).Unit
			end
			p0 = p
		end
		return p0 - dir * far, dir
	end
	local function stepCrawls(dt)
		local now = os.clock()
		for i = #crawls, 1, -1 do
			local v = crawls[i]
			local rig = v.rig
			v.t += dt
			if not alive(rig) or now >= v.till + 0.12 then
				table.remove(crawls, i)
				dropCrawl(v)
				if not rig.dead then
					rig.melt = 0
				end
				continue
			end
			local k = ss(v.from, v.from + 0.3, now) * (1 - ss(v.till, v.till + 0.1, now))
			rig.melt = k
			local at = rig.frames.root * Vector3.zero
			local vel = v.last and dt > 0 and (at - v.last) / dt or Vector3.zero
			v.last = at
			v.vel = (v.vel or Vector3.zero):Lerp(vel, math.min(1, dt * 8))
			local sp = math.min(1, v.vel.Magnitude / 16)
			if v.vel.Magnitude > 2 then
				-- нырнул в яму: морда смотрит вниз, но не отвесно
				local d = v.vel.Unit
				v.dir = v.dir:Lerp(V(d.X, math.clamp(d.Y, -0.8, 0.8), d.Z), math.min(1, dt * 10))
			else
				v.dir = v.dir:Lerp(flatDir(v.dir), math.min(1, dt * 6))
			end
			local dir = v.dir.Magnitude > 0.05 and v.dir.Unit or V(0, 0, -1)
			if not v.path[1] or (v.path[1] - at).Magnitude > 0.7 then
				table.insert(v.path, 1, at)
				v.path[26] = nil
			end
			local R, H = v.r, v.head
			-- пасть раскрывается, когда вылез, и перед самым извержением
			local roar = math.max(ss(0.1, 0.35, v.t) * (1 - ss(0.6, 0.9, v.t)), ss(v.till - 0.45, v.till - 0.1, now), 0.25 + 0.25 * math.sin(v.t * 9))
			local bob = math.sin(v.t * 9) * 0.12
			local w = R * 1.15 * k + 0.05
			local head = kit.look(at + dir * R * 0.75 + V(0, (0.34 + bob * 0.5) * R * k, 0), dir) * ANG(0.1 + 0.34 * roar, 0.12 * n1(v.seed, v.t * 2), bob * 0.5)
			Forms.put(H.skull, head, V(w, w * 1.1, w))
			Forms.put(H.face, head, V(w, w * 1.05, w))
			Forms.put(H.maw, head * CF(0, -w * 0.06, 0) * ANG(-0.18 - 0.75 * roar, 0, 0), V(w, w, w))
			for q, e in { H.eyeL, H.eyeR } do
				local side = q == 1 and -1 or 1
				Forms.put(e, head * CF(side * w * 0.3, w * 0.24, -w * 0.42) * ANG(0.2, side * 0.45, side * 0.6), V(w * 0.2, w * 0.14, w * 0.42))
			end
			-- лапы гребут по очереди
			for q, p in { H.pawL, H.pawR } do
				local side = q == 1 and -1 or 1
				local ph = v.t * (4 + 7 * sp) + q * PI
				local root = kit.look(at + dir * R * 0.15, dir) * CF(side * R * 0.5, 0, 0)
				Forms.put(p, root * ANG(math.max(0, math.sin(ph)) * 0.7, -side * (0.5 - 0.4 * math.cos(ph)), 0) * CF(0, 0.1, 0), V(w * 0.75, w * 0.95, w * (0.95 + 0.25 * math.cos(ph))))
			end
			for j, b in v.bones do
				local p, d = behind(v, at, dir, (j - 1) * STEP * R + R * 0.1)
				local z = w * (1.08 - 0.13 * j)
				local cf = kit.look(p + V(0, 0.1 * R * math.sin(v.t * 9 - j * 1.1) * k, 0), d) * ANG(0, 0, 0.14 * math.sin(v.t * 6 - j))
				Forms.put(b[1], cf, V(z * 1.15, z * 1.15, z * 1.05))
				Forms.put(b[2], cf, V(z * 1.15, z * 1.1, z * 1.05))
				Forms.paint(b[2], heat(0.42 + 0.22 * math.sin(v.t * 11 - j * 1.4)))
			end
			-- борозда: отвалы земли и лава между ними. Лежит на блоках и падает вместе с ними
			if k > 0.6 and (not v.mark or (v.mark - at).Magnitude > R * 0.8) then
				local d = v.mark and flatDir(at - v.mark) or flatDir(dir)
				v.mark = at
				local g = ground(at - d * R * 0.5)
				local rot = CFrame.lookAt(Vector3.zero, d)
				Forms.stay("bank1", g, rot, V(R * 1.25, 2.4, R), hex("4A2C22"), 2.3, { grow = 0.12, mat = BASALT })
				Forms.stay("vein1", g + V(0, 0.12, 0), rot, V(R * 1.2, 1.6, R), ORG, 1.9, { grow = 0.12, mat = NEON })
				Forms.stay("vein1", g + V(0, 0.2, 0), rot, V(R * 0.6, 1.6, R * 0.9), YEL, 1.2, { grow = 0.12, mat = NEON })
				splash(at - dir * R * 0.2, LOW and 1 or 4, 13, 0.42, 1.1)
				if not LOW then
					shell(g, 2, 15, 0.7)
				end
			end
			Fx.keepGlow(0.35 * k, at)
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	local casts = {}
	function Magma.swing(rig, kind, shapes, wind, heroId, focus, lite)
		local stand = rig.frames.root
		if not stand then
			return
		end
		local s = shapes[1]
		local k = math.clamp(rig.scale, 1, 2.2)
		local feet = ground(stand.Position + V(0, 1, 0))
		local dir = flatDir(s.a - stand.Position)
		local c = { rig = rig, t0 = os.clock(), wind = wind, heroId = heroId, dir = dir }
		casts[shapes] = c
		rig:setHeat(1)
		if focus and not lite then
			-- вокруг темнеет, магма остаётся яркой
			Cine.dim(1, math.max(0.5, math.min(wind, 0.8)))
		end
		local last = shapes[#shapes]
		local cool = kind == "slag" and wind + 0.8 or kind == "forge" and wind + 2.4 or wind + (kind == "rain" and 2.6 or last.t + 0.8)
		task.delay(cool, function()
			if not rig.dead then
				rig:setHeat(0)
			end
		end)
		if kind == "slag" then
			rig:dance("slag", wind, dir)
			if focus then
				Cine.hold(-5, wind)
			end
			-- магма поднимается из земли к кулаку, ком растёт и покрывается чёрной коркой
			kit.gather(palm(rig, "R", 1.8), 6 * k, wind, WHITE, RED, rig.scale)
			for j = 1, LOW and 2 or 7 do
				task.delay(wind * 0.08 * j, function()
					if alive(rig) then
						local a = rng:NextNumber(0, TAU)
						local from = feet + V(math.cos(a) * 2.4 * k, 0.2, math.sin(a) * 2.4 * k)
						local to = palm(rig, "R", 2)
						local t = 0.24
						local d = to - from
						drop(from, V(d.X / t, d.Y / t + 31 * t, d.Z / t), 0.6 * k, { life = t, hot = 0.7 })
						Forms.fling("shard" .. (j % 3 + 1), from, V(d.X / t, d.Y / t + 31 * t, d.Z / t), 0.9 * k, SLAB, { mat = BASALT, g = 62, life = t })
					end
				end)
			end
			clod({ life = wind + 0.02, spin = 3, drip = feet.Y, at = function(t)
				if t >= wind or not alive(rig) then
					return nil
				end
				local grow = ss(0, wind * 0.8, t)
				return palm(rig, "R", 1.7 + 1.1 * t / wind), (0.4 + 2.6 * grow) * k, 1 - grow
			end })
			Forms.cracks(feet, 5, 3 * k, 1.4, CRUST, ORG)
		elseif kind == "crawl" then
			rig:dance("crawl", wind, dir, wind + last.t)
			c.crawl = newCrawl(rig, s.r, os.clock() + wind * 0.7, os.clock() + wind + last.t, dir)
			c.crawl.sound = Fx.heroLoop(heroId, "g2", feet)
			if focus then
				Cine.hold(7, wind + last.t - 0.2)
			end
			-- тело оплывает, как воск: тяжёлые капли стекают с плеч, рук и головы
			for j = 1, LOW and 5 or 16 do
				task.delay(wind * 0.055 * j, function()
					if alive(rig) then
						local bone = rig.frames[({ "head", "armL", "armR", "torso" })[j % 4 + 1]] or rig.frames.torso
						drop(bone * V(rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.6, 0.5), rng:NextNumber(-0.5, 0.5)) * 1, V(rng:NextNumber(-1.5, 1.5), 1, rng:NextNumber(-1.5, 1.5)), rng:NextNumber(0.5, 0.95) * k, { hot = 0.6, floor = feet.Y, g = 26 })
					end
				end)
			end
			task.delay(wind * 0.75, function()
				if alive(rig) then
					burstWall(lie(feet, 0.6), s.r * 0.3, s.r * 0.95, 2.6 * k, 0.45)
					shell(feet, 8, 20, 0.9)
					Forms.cracks(feet, 7, s.r * 1.1, 2, CRUST, ORG)
				end
			end)
		elseif kind == "rain" then
			rig:dance("rain", wind, dir)
			rig.aim, rig.aimT = nil, 0
			if focus then
				Cine.hold(6, wind + 1.9)
				-- небо наливается красным, пока падают куски
				task.delay(wind * 0.6, function()
					if alive(rig) then
						Cine.dim(0.42, wind * 0.4 + last.t - 1.4, hex("FFC4B0"))
					end
				end)
			end
			-- лужа под ногами
			newPool({ c = feet, r = 2.6 * k, till = os.clock() + wind + 1.6, light = true })
			Forms.cracks(feet, 7, 4 * k, 2.6, CRUST, ORG)
			kit.gather(feet + V(0, 2 * k, 0), 8 * k, wind, WHITE, RED, rig.scale)
			-- из плеч встают два каменных жерла. На выстреле приседают и плюются
			local final = shapes[1]
			for _, q in shapes do
				if q.last and q.go then
					final = q
				end
			end
			c.vents = {}
			for side = -1, 1, 2 do
				local vent = { kick = 0, mouth = nil }
				c.vents[side] = vent
				local list = { hold("vent1", SLAB, BASALT), hold("lake1", YEL) }
				local up, till = wind * 0.75, wind + final.go + 0.35
				Forms.act(till, list, function(t, _, dt)
					if not alive(rig) then
						return true
					end
					vent.kick = math.max(0, vent.kick - dt * 6)
					local z = rig.scale * 1.9 * Forms.over(math.min(1, t / up)) * (1 - ss(till - 0.25, till, t)) + 0.02
					local cf = rig.frames.torso * CF(side * 0.95 * rig.scale, 0.72 * rig.scale, 0.3 * rig.scale) * ANG(0.22, 0, -side * 0.4)
					local tall = z * (1 - 0.4 * vent.kick)
					Forms.put(list[1], cf, V(z * (1 + 0.25 * vent.kick), tall, z * (1 + 0.25 * vent.kick)))
					Forms.put(list[2], cf, V(z, tall * (1.02 + 0.1 * vent.kick), z))
					vent.mouth = cf * V(0, tall, 0)
				end)
			end
		else
			-- WORLDFORGE: столб лавы поднимает героя, молот растёт из руки, вокруг кружат ленты магмы
			rig:dance("forge", wind, dir)
			if lite then
				return
			end
			c.hammer = hammer(rig, { grow = wind * 0.42, till = wind + 1.15, size = 1.9 })
			c.hammer.floor = feet.Y
			cracks(feet, 9, 6 * k, 2.8)
			kit.gather(feet + V(0, 3 * k, 0), 11 * k, wind * 0.4, WHITE, RED, rig.scale)
			newPool({ c = feet, r = 3.6 * k, till = os.clock() + wind, light = true })
			task.delay(wind * 0.36, function()
				if not alive(rig) then
					return
				end
				splash(feet, 18, 26, 0.9 * k, 1.2)
				wave(feet, 1, 6.5 * k, 0.6, 2.4 * k, 18)
				Inferno.pillar(feet, 1.7 * k, 15 * k, 1.15)
				kit.light(feet + V(0, 5, 0), ORG, 40, 5, 1)
				Fx.addShake(0.5, feet)
				Fx.heroSound(heroId, "p4", feet)
			end)
			-- столб держит героя, пока он в небе
			for j = 1, LOW and 3 or 11 do
				glob(function(t)
					local a, b = wind * 0.36 + j * 0.03, wind * 0.86
					if t > b + 0.12 or not alive(rig) then
						return nil
					end
					local up = math.max(0, (rig.frames.root * Vector3.zero).Y - feet.Y - 0.6)
					local f = j / (LOW and 3 or 11)
					local g = ss(a, a + 0.25, t) * (1 - ss(b - 0.1, b + 0.12, t))
					local p = feet + V(n1(j * 0.7, t * 2.4) * 0.6, f * up * 0.96, n1(j * 0.7 + 30, t * 2.4) * 0.6)
					return p, math.max(0.05, g * k * (2.9 - 1.3 * math.sin(f * PI)))
				end, { floor = feet.Y })
			end
			for j = 1, LOW and 3 or 9 do
				task.delay(wind * (0.4 + 0.045 * j), function()
					if alive(rig) then
						local r = (2.6 + (j % 3) * 1.1) * k
						Inferno.arc({ cf = CF((rig.frames.torso).Position + V(0, (j % 4 - 1.5) * 1.1 * k, 0)) * ANG(PI / 2 + rng:NextNumber(-0.6, 0.6), rng:NextNumber(-0.5, 0.5), 0), r = r, a0 = j * 1.7, a1 = j * 1.7 + 4.4, grow = 0.3, life = 0.75, thick = 0.75 * k })
					end
				end)
			end
			-- сам удар: дуга за молотом сверху вниз
			task.delay(wind * 0.9, function()
				if alive(rig) then
					local at = feet + dir * 2 * k + V(0, 7.5 * k, 0)
					local cf = CFrame.lookAt(at, at + Vector3.yAxis:Cross(dir))
					Inferno.arc({ cf = cf, r = 9 * k, a0 = 2.2, a1 = -1.35, grow = wind * 0.1, life = 0.6, thick = 3.6 * k })
					Inferno.arc({ cf = cf * ANG(0.16, 0, 0), r = 7 * k, a0 = 2.4, a1 = -1.3, grow = wind * 0.1, life = 0.5, thick = 1.8 * k })
				end
			end)
		end
	end

	---------------------------------------------------------------------------
	-- УДАРЫ
	local function slag(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig = c and c.rig
		local k = math.clamp(s.r / 5.5, 0.8, 2)
		local to = ground(s.a)
		local from = alive(rig) and palm(rig, "R", 2.6) or s.a + V(0, 6, 0)
		local go = (to - from).Magnitude > 0.1 and (to - from).Unit or DOWN
		splash(from, 7, 12, 0.5 * k, 0.5, to.Y)
		-- кулак выбил ком: кольцо пара и вспышка
		Forms.glint(from, 5 * k, WHITE, 0.12)
		Forms.blow("surge", { core = YEL, color = ORG, life = 0.26, at = function(q)
			local r = (0.8 + 2.4 * (1 - (1 - q) ^ 2)) * k
			return kit.look(from + go * 1.5 * q, go) * ANG(PI / 2, 0, 0), V(r, 2.2 * k, r)
		end })
		if focus then
			Cine.punch(4)
		end
		-- корка трескается прямо на лету, изнутри лезет свет
		clod({ life = s.t + 0.05, fire = true, smoke = 0.045, drip = to.Y, spin = 9, at = function(t)
			local f = t / s.t
			if f >= 1 then
				return nil
			end
			return from:Lerp(to, f) + V(0, math.sin(f * PI) * 1.6, 0), (2.9 + 0.7 * f) * k, 0.1 + 0.95 * f
		end })
		task.delay(s.t, function()
			local base = lie(to, 1.6)
			Forms.glint(to + V(0, 1.5, 0), s.r * 2.6, WHITE, 0.14)
			-- лава встаёт стеной, за ней второй вал, ниже и шире
			burstWall(base, s.r * 0.35, s.r * 1.15, 10 * k, 0.9)
			burstWall(base, s.r * 0.2, s.r * 0.65, 13 * k, 0.75, 0.05, true)
			Forms.blow("surge", { core = YEL, color = ORG, edge = CRUST, edgeTr = 0, life = 0.55, wait = 0.08, at = function(q)
				local r = s.r * (0.5 + 1.1 * (1 - (1 - q) ^ 2.4))
				return CF(base.p), V(r, 2.6 * k, r)
			end })
			shell(to, 13, 34, 1.3 * k)
			splash(to, 9, 24, 0.8 * k, 1.1)
			Forms.cracks(to, 9, s.r * 1.2, 2.6, CRUST, ORG)
			for i = 1, LOW and 2 or 5 do
				local a = i * 1.26
				Forms.puff(to + V(math.cos(a), 0.6, math.sin(a)) * s.r * 0.5, V(math.cos(a), 0.6, math.sin(a)) * 10, 2.2 * k, i % 2 == 0 and FUME or DUSK, { life = 1.1, up = 6, wait = 0.35 })
			end
			sparks(to + V(0, 1, 0), 26, 30, 0.45)
			kit.light(to + V(0, 3, 0), ORG, 40 * k, 6, 0.6)
			feel(to, 0.9, 0.08, focus)
			Fx.heroSound(heroId, "h1", to)
		end)
		burnPools(shapes, rig, to, heroId)
	end

	local function crawl(shapes, c, heroId, focus)
		local last = shapes[#shapes]
		local rig = c and c.rig
		task.delay(last.t, function()
			-- зверь лопается извержением, из середины вылетает герой
			local g = alive(rig) and ground((rig.frames.root * Vector3.zero) + V(0, 1, 0)) or ground(last.a)
			local k = math.clamp(last.r / 8, 0.8, 1.8)
			local base = lie(g, 1.8)
			Forms.glint(g + V(0, 2, 0), last.r * 2, WHITE, 0.14)
			geyser(base, 7 * k, 19 * k, 0.95)
			burstWall(base, last.r * 0.35, last.r * 0.85, 7 * k, 0.8, 0.03)
			for i = 1, LOW and 3 or 6 do
				-- вокруг один за другим бьют малые гейзеры
				local a = i / (LOW and 3 or 6) * TAU + 0.5
				local p = ground(g + V(math.cos(a), 0, math.sin(a)) * last.r * 0.72)
				geyser(lie(p, 1.4), 2.6 * k, 8 * k * rng:NextNumber(0.8, 1.2), 0.6, 0.08 + i * 0.05)
			end
			Forms.blow("surge", { core = YEL, color = ORG, edge = CRUST, edgeTr = 0, life = 0.6, wait = 0.1, at = function(q)
				local r = last.r * (0.4 + 0.75 * (1 - (1 - q) ^ 2.4))
				return CF(base.p), V(r, 3 * k, r)
			end })
			shell(g, 18, 40, 1.7 * k)
			splash(g, 12, 28, 0.9 * k, 1.2)
			Forms.cracks(g, 10, last.r * 0.9, 2.6, CRUST, ORG)
			sparks(g + V(0, 1, 0), 34, 34, 0.45)
			smoke(g + V(0, 2, 0), 6, 2 * k, 1.7, 0.5)
			kit.light(g + V(0, 4, 0), ORG, 50 * k, 6, 0.6)
			newPool({ c = g, r = last.r * 0.5, till = os.clock() + 1.3, light = true })
			feel(g, 1, 0.08, focus)
			Fx.heroSound(heroId, "h2", g)
		end)
	end

	local function rain(shapes, c, heroId, focus)
		local rig = c and c.rig
		local places = {}
		local n = 0
		for _, s in shapes do
			if s.fall then
				n += 1
			end
		end
		for i = 1, n do
			local s = shapes[i]
			local size = s.last and s.r * 1.9 or 3.6
			local kk = math.clamp(s.r / 4, 0.7, 2)
			task.delay(s.go, function()
				local vent = c and c.vents and c.vents[i % 2 == 1 and 1 or -1]
				local from = vent and alive(rig) and vent.mouth or alive(rig) and palm(rig, i % 2 == 1 and "R" or "L", 2) or s.a + V(0, 5, 0)
				if vent then
					vent.kick = 1
				end
				if focus then
					Cine.punch(s.last and 3 or 1.4)
				end
				-- залп: язык огня из жерла и клуб дыма
				Forms.glint(from + V(0, 0.6, 0), s.last and 6 or 3.4, YEL, 0.1)
				splash(from, LOW and 1 or 3, 12, 0.4, 1, ground(from).Y)
				Forms.puff(from + V(0, 1, 0), V(rng:NextNumber(-3, 3), 9, rng:NextNumber(-3, 3)), s.last and 2.6 or 1.5, i % 2 == 0 and FUME or DUSK, { life = 0.8, up = 5 })
				Fx.heroSound(heroId, "k3", from, 0.9 + i * 0.02)
				local up = kit.room(from, 60)
				local high = from + V(s.off.X * 0.4, math.max(14, math.min(46, up)), s.off.Z * 0.4)
				local rise, fall, land = s.fall - s.go, s.t - s.fall, nil
				local top
				clod({ life = s.t - s.go + 0.05, fire = true, smoke = s.last and 0.04 or 0.075, spin = 4, at = function(t)
					if t < rise then
						local f = t / rise
						return from:Lerp(high, out3(f)), size * (s.last and 0.3 or 0.5) * (1 + 0.6 * f), 0.8 - 0.8 * f
					end
					if not land then
						-- прицел запоминается здесь, как и на сервере
						local aim = rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or s.a - s.off
						land = ground(aim + s.off)
						places[i] = land
						top = V(land.X, math.max(land.Y + 16, high.Y), land.Z) + V(high.X - land.X, 0, high.Z - land.Z).Unit * 7
						if focus then
							-- тень на земле: сюда упадёт кусок
							local shade = hold("ball1", hex("2A0F0A"), SMOOTH, 0.45)
							Forms.act(fall, { shade }, function(_, q)
								local r = s.r * (0.5 + 1.1 * q)
								Forms.put(shade, CF(land + V(0, 0.05, 0)), V(r, 0.1, r))
							end)
						end
					end
					local f = (t - rise) / fall
					if f >= 1 then
						return nil
					end
					-- перелёт на высоте не виден: кусок появляется уже над целью и разгоняется
					return top:Lerp(land + V(0, size * 0.25, 0), f * f * 0.75 + f * 0.25), size, 0.15 + 0.7 * f
				end })
			end)
			task.delay(s.t, function()
				local g = ground(places[i] or s.a)
				local base = lie(g, 1.8)
				if s.last then
					Forms.glint(g + V(0, 2, 0), s.r * 3, WHITE, 0.16)
					burstWall(base, s.r * 0.5, s.r * 1.5, 14, 1.05)
					burstWall(base, s.r * 0.3, s.r * 0.85, 19, 0.85, 0.05, true)
					for q = 1, LOW and 2 or 5 do
						local a = q * 1.26
						geyser(lie(ground(g + V(math.cos(a), 0, math.sin(a)) * s.r * 1.25), 1.4), 3.4, 12, 0.65, 0.1 + q * 0.05)
					end
					Forms.blow("surge", { core = YEL, color = ORG, edge = CRUST, edgeTr = 0, life = 0.65, wait = 0.1, at = function(q)
						local r = s.r * (0.6 + 1.5 * (1 - (1 - q) ^ 2.4))
						return CF(base.p), V(r, 3.6, r)
					end })
					shell(g, 20, 44, 2.2)
					splash(g, 12, 30, 1, 1.2)
					Forms.cracks(g, 12, s.r * 1.3, 3, CRUST, ORG)
					smoke(g + V(0, 2, 0), 7, 2.4, 1.8, 0.45)
					sparks(g + V(0, 1, 0), 40, 34, 0.5)
					kit.light(g + V(0, 4, 0), ORG, 60, 7, 0.7)
					feel(g, 1.15, 0.1, focus)
					Fx.heroSound(heroId, "x3", g)
				else
					-- двенадцать полных взрывов подряд телефон не вытянет: здесь только главное
					burstWall(base, s.r * 0.25, s.r * 0.8, 4.6 * kk, 0.42, 0, true)
					Forms.glint(g + V(0, 1, 0), s.r * 1.6, YEL, 0.1)
					shell(g, 4, 24, 1)
					splash(g, 3, 18, 0.55, 1.1)
					Forms.cracks(g, 4, s.r, 1.6, CRUST, not LOW and ORG or nil)
					sparks(g + V(0, 1, 0), 12, 24, 0.4)
					Forms.puff(g + V(0, 1, 0), V(0, 8, 0), 1.8, FUME, { life = 0.8, up = 5, wait = 0.1 })
					Fx.addShake(0.5, g)
					Fx.addGlow(0.5, g)
					Fx.heroSound(heroId, "h3", g, 0.9 + (i % 4) * 0.06)
				end
			end)
		end
		burnPools(shapes, rig, nil, heroId, places)
	end

	local function forge(shapes, c, heroId, focus, lite)
		local s, w = shapes[1], shapes[2]
		local g = ground(s.a)
		local k = math.clamp(s.r / 12, 0.8, 1.6)
		cracks(g, 16, s.r * 1.35, 5)
		burnPools(shapes, c and c.rig, g, heroId)
		rocks(g, 12, 34, 1.3 * k)
		if lite then
			return
		end
		boom(g, s.r * 0.8, 3 * k, { cracks = 6, life = 4 })
		dome(g + V(0, 1, 0), s.r * 0.95, 0.5)
		Inferno.pillar(g, 3.6 * k, 34 * k, 1.5)
		Inferno.pillar(g, 2 * k, 24 * k, 1.8)
		Inferno.crown(g, s.r * 0.35, 11 * k, { lean = 0.45, life = 1.2, n = 18 })
		Inferno.crown(g, s.r * 0.8, 6 * k, { lean = 0.85, delay = 0.12, life = 0.9, n = 20, lite = true })
		for j = 0, 2 do
			Inferno.rift(g, (CFrame.Angles(0, j * TAU / 3 + 0.4, 0)).LookVector, s.r * 1.25, 6 * k, ground)
			task.delay(0.1 * j, ring, g, s.r * 0.4, s.r * (1.6 + j * 0.4), 0.7, j == 1 and WHITE or YEL, 1.6)
		end
		task.delay(w.t, wave, g, s.r * 0.6, w.r * 1.1, 0.9, 4.6 * k, 30)
		-- камни и магма ещё долго сыплются сверху
		for j = 1, LOW and 2 or 7 do
			task.delay(0.12 * j, function()
				splash(g + V(rng:NextNumber(-3, 3), 0, rng:NextNumber(-3, 3)), 6, 30, 1, 1.5)
			end)
		end
		feel(g, 1.2, 0.12, focus)
		Fx.heroSound(heroId, "h4", g)
	end

	function Magma.burst(shapes, kind, heroId, focus, lite)
		local c = casts[shapes]
		casts[shapes] = nil
		if kind == "slag" then
			slag(shapes, c, heroId, focus)
		elseif kind == "crawl" then
			crawl(shapes, c, heroId, focus)
		elseif kind == "rain" then
			rain(shapes, c, heroId, focus)
		else
			forge(shapes, c, heroId, focus, lite)
		end
	end

	function Magma.step(dt)
		Inferno.step(dt)
		stepGlobs(dt)
		stepHammers(dt)
		stepCrawls(dt)
		stepDrops(dt)
		stepWaves(dt)
		stepGroups()
		stepPools(dt)
		for shapes, c in casts do
			if os.clock() - c.t0 > 8 then
				casts[shapes] = nil
			end
		end
	end
	-- что ещё живо (для тестов)
	function Magma.count()
		return #drops + #splats + #pools + #globs + #waves + #hammers + #crawls + Inferno.count()
	end
	-- самая высокая лужа: тест проверяет, что она не висит в воздухе
	function Magma.poolY()
		local top
		for _, v in pools do
			for _, L in v.lobes do
				top = math.max(top or L.y, L.y)
			end
		end
		return top
	end
	Magma.drop, Magma.heat = drop, heat
	return Magma
end
