-- МАГМА BRANNOK: сгусток и лужи (slag), герой-лужа (crawl), 12 кусков с неба (rain), молот из магмы (forge).
-- Магма собрана из неоновых капель: рядом они сливаются в одну массу. Сверху плавает тёмная корка.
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
	local Inferno = require(script.Parent.Inferno)(part, kit, { core = WHITE, gold = YEL, coral = ORG, crim = RED, wine = DARK }, Drop)
	local LOW = kit.QUALITY < 1
	local HIDE = CF(0, 1e4, 0)
	local PI, TAU = math.pi, math.pi * 2
	local DOWN = V(0, -1, 0)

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
	local function groundCF(pos)
		return CF(pos + V(0, 0.15, 0)) * ANG(PI / 2, 0, 0)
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
	-- ГЕРОЙ-ЛУЖА: большая лужа под моделью, гребень впереди, за ней остаётся след
	local crawls = {}
	local function newCrawl(rig, r, from, till)
		local v = { rig = rig, r = r, from = from, till = till, t = 0, blobs = {}, seed = rng:NextNumber(0, 50), trailAt = nil, list = {} }
		for i = 1, LOW and 5 or 16 do
			local a = i * 2.4
			local d = math.sqrt((i - 0.5) / (LOW and 5 or 16))
			v.blobs[i] = { q = take(ORG), core = i % 2 == 0 and take(YEL) or nil, off = V(math.cos(a) * d, 0, math.sin(a) * d), seed = i * 3.3, s = 1.15 - 0.5 * d }
		end
		for i = 1, LOW and 2 or 5 do
			table.insert(v.blobs, { q = take(CRUST, BASALT), off = V(math.cos(i * 1.9) * 0.6, 0, math.sin(i * 1.9) * 0.6), seed = i * 9.1, s = 0.42, crust = true })
		end
		-- глаза смотрят из лавы
		v.eyes = { take(WHITE), take(WHITE) }
		table.insert(crawls, v)
		return v
	end
	local function stepCrawls(dt)
		local now = os.clock()
		for i = #crawls, 1, -1 do
			local v = crawls[i]
			local rig = v.rig
			v.t += dt
			if not alive(rig) or now >= v.till + 0.25 then
				table.remove(crawls, i)
				for _, b in v.blobs do
					give(b.q)
					if b.core then
						give(b.core)
					end
				end
				give(v.eyes[1])
				give(v.eyes[2])
				Fx.fadeLoop(v.sound or {}, 0.4)
				if not rig.dead then
					rig.melt = 0
				end
				continue
			end
			local k = ss(v.from, v.from + 0.3, now) * (1 - ss(v.till, v.till + 0.2, now))
			rig.melt = k
			local stand = rig.frames.root
			local at = stand.Position
			local vel = v.last and dt > 0 and (at - v.last) / dt or Vector3.zero
			v.last = at
			vel = V(vel.X, 0, vel.Z)
			v.vel = (v.vel or Vector3.zero):Lerp(vel, math.min(1, dt * 8))
			local sp = math.min(1, v.vel.Magnitude / 16)
			local dir = sp > 0.1 and v.vel.Unit or flatDir(stand.LookVector)
			local side = V(-dir.Z, 0, dir.X)
			local y = at.Y
			for _, b in v.blobs do
				-- в движении лужа вытягивается, спереди поднимается гребень, по телу бежит рябь
				local f, sd = -b.off.Z, b.off.X
				local wob = 0.12 * n1(b.seed + v.seed, v.t * 2)
				local p = at + (dir * f * (1 + 0.35 * sp) + side * sd * (1 - 0.18 * sp)) * v.r * 0.8 * k * (1 + wob)
				local crest = math.max(0, f) * sp * 1.8 + 0.7 * (1 - b.off.Magnitude) + 0.5 + 0.25 * math.sin(v.t * 7 - f * 4 + b.seed)
				local w = v.r * (b.crust and 0.6 or 0.98) * b.s * (0.3 + 0.7 * k)
				if b.crust then
					b.q.Size, b.q.CFrame, b.q.Transparency = V(w, 0.24, w * 0.8), CF(V(p.X, y + 0.5 + crest * 0.62, p.Z)) * ANG(0.1 * math.sin(v.t * 3 + b.seed), b.seed + v.t * 0.5, 0.1), 1 - k
				else
					local h = (1 + crest) * k
					b.q.Size, b.q.CFrame = V(w, math.max(0.1, h), w), CF(p.X, y + h * 0.18, p.Z)
					b.q.Color, b.q.Transparency = heat(0.36 + 0.1 * n1(b.seed + 3, v.t * 2)), 1 - math.min(1, k * 3)
					if b.core then
						b.core.Size, b.core.CFrame = V(w * 0.6, math.max(0.1, h * 1.14), w * 0.5), CF(p.X, y + h * 0.18, p.Z) * ANG(0, b.seed + v.t, 0)
						b.core.Color, b.core.Transparency = heat(0.7 + 0.15 * n1(b.seed, v.t * 3)), 1 - math.min(1, k * 3)
					end
				end
			end
			for j, q in v.eyes do
				local p = at + dir * v.r * 0.55 + side * (j == 1 and -0.55 or 0.55)
				q.Size = V(0.8, 0.36, 0.5)
				q.CFrame = CFrame.lookAt(V(p.X, y + 1.5 + sp * 0.8, p.Z), V(p.X, y + 1.5 + sp * 0.8, p.Z) + dir) * ANG(0, 0, j == 1 and -0.3 or 0.3)
				q.Transparency = 1 - ss(0.6, 1, k)
			end
			-- след: каждые пару студов новое пятно, оно ещё горит полторы секунды
			if k > 0.6 and (not v.trailAt or now - v.trailT > 1 or (v.trailAt - at).Magnitude > v.r * 0.55) then
				v.trailAt, v.trailT = at, now
				newPool({ c = at, r = v.r * 0.8, till = now + 1.4, thin = true })
				splash(V(at.X, y, at.Z) - dir * v.r * 0.4, LOW and 1 or 3, 8, 0.36, 1)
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
			-- магма поднимается из земли в ладонь: струйки и сгусток, который растёт и капает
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
					end
				end)
			end
			glob(function(t)
				if t >= wind or not alive(rig) then
					return nil
				end
				return palm(rig, "R", 1.7 + 1.1 * t / wind), 2.5 * k * ss(0, wind * 0.85, t)
			end, { floor = feet.Y })
			cracks(feet, 5, 3.4 * k, 1.4)
		elseif kind == "crawl" then
			rig:dance("crawl", wind, dir, wind + last.t)
			c.crawl = newCrawl(rig, s.r, os.clock() + wind * 0.7, os.clock() + wind + last.t)
			c.crawl.sound = Fx.heroLoop(heroId, "g2", feet)
			if focus then
				Cine.hold(7, wind + last.t - 0.2)
			end
			ring(feet, 0.6, s.r * 1.4, 0.4, ORG, 0.8)
			splash(feet, 8, 12, 0.6 * k, 1)
		elseif kind == "rain" then
			rig:dance("rain", wind, dir)
			rig.aim, rig.aimT = nil, 0
			if focus then
				Cine.hold(6, wind + 1.9)
			end
			-- лужа под ногами, из неё герой черпает
			newPool({ c = feet, r = 2.6 * k, till = os.clock() + wind + 1.6, light = true })
			cracks(feet, 7, 4.4 * k, 2.6)
			kit.gather(feet + V(0, 2 * k, 0), 8 * k, wind, WHITE, RED, rig.scale)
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
		local side = (to - from):Cross(Vector3.yAxis)
		side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
		splash(from, 7, 12, 0.5 * k, 0.5, to.Y)
		if focus then
			Cine.punch(4)
		end
		glob(function(t)
			local f = t / s.t
			if f >= 1 then
				return nil
			end
			return from:Lerp(to, f) + V(0, math.sin(f * PI) * 1.6, 0), 2.7 * k
		end, { tail = true, floor = to.Y })
		task.delay(s.t, function()
			boom(to, s.r, k, {})
			Inferno.rift(to, s.d and flatDir(s.d) or V(0, 0, -1), s.r * 1.4, 3.4 * k, ground)
			feel(to, 0.85, 0.06, focus)
			Fx.heroSound(heroId, "h1", to)
		end)
		burnPools(shapes, rig, to + V(0, 0, 0), heroId)
	end

	local function crawl(shapes, c, heroId, focus)
		local last = shapes[#shapes]
		local rig = c and c.rig
		task.delay(last.t, function()
			-- вырывается из лужи столбом магмы
			local g = alive(rig) and ground((rig.frames.root * Vector3.zero) + V(0, 1, 0)) or ground(last.a)
			local k = math.clamp(last.r / 8, 0.8, 1.8)
			boom(g, last.r * 0.75, 1.35 * k, { cracks = 10 })
			Inferno.pillar(g, 1.9 * k, 14 * k, 0.9)
			Inferno.crown(g, last.r * 0.5, 5 * k, { lean = 0.7, life = 0.8 })
			newPool({ c = g, r = last.r * 0.5, till = os.clock() + 1.3, light = true })
			feel(g, 1, 0.07, focus)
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
			local size = s.last and 6.2 or 3.6
			local kk = math.clamp(s.r / 4, 0.7, 2)
			task.delay(s.go, function()
				local from = alive(rig) and palm(rig, i % 2 == 1 and "R" or "L", 2) or s.a + V(0, 5, 0)
				if focus then
					Cine.punch(1.4)
				end
				splash(from, 3, 10, 0.4, 0.7, ground(from).Y)
				Fx.heroSound(heroId, "k3", from, 0.9 + i * 0.02)
				local up = kit.room(from, 60)
				local high = from + V(s.off.X * 0.4, math.max(14, math.min(46, up)), s.off.Z * 0.4)
				local rise, fall, land = s.fall - s.go, s.t - s.fall, nil
				local top
				glob(function(t)
					if t < rise then
						local f = t / rise
						return from:Lerp(high, out3(f)), size * (0.55 + 0.45 * f)
					end
					if not land then
						-- прицел запоминается здесь, как и на сервере
						local aim = rig and rig.aim and os.clock() - (rig.aimT or 0) < 0.6 and rig.aim or s.a - s.off
						land = ground(aim + s.off)
						places[i] = land
						top = V(land.X, math.max(land.Y + 16, high.Y), land.Z) + V(high.X - land.X, 0, high.Z - land.Z).Unit * 7
						if focus then
							-- метка на земле: сюда упадёт кусок
							ring(land, s.r, s.r * 0.35, fall, RED, 0.5)
						end
					end
					local f = (t - rise) / fall
					if f >= 1 then
						return nil
					end
					-- перелёт на высоте не виден: кусок появляется уже над целью и разгоняется
					return top:Lerp(land, f * f * 0.75 + f * 0.25), size
				end, { tail = true, floor = -1e5 })
			end)
			task.delay(s.t, function()
				local g = ground(places[i] or s.a)
				if s.last then
					boom(g, s.r, 1.9, { cracks = 12, life = 3 })
					Inferno.pillar(g, 1.9, 15, 1)
					Inferno.crown(g, s.r * 0.6, 6, { lean = 0.6, life = 0.9 })
					feel(g, 1.15, 0.09, focus)
					Fx.heroSound(heroId, "x3", g)
				else
					-- двенадцать полных взрывов подряд телефон не вытянет: здесь только главное
					dome(g + V(0, 0.4, 0), s.r * 0.6, 0.28)
					splash(g, 7, 18 * math.sqrt(kk), 0.65, 1.1)
					rocks(g, 3, 20, 0.6)
					wave(g, s.r * 0.2, s.r * 1.1, 0.4, 1.5, 10)
					cracks(g, 4, s.r * 1.1, 1.8)
					sparks(g + V(0, 1, 0), 12, 24, 0.4)
					smoke(g + V(0, 1, 0), 2, 1.3, 1.3, 0.6)
					Fx.addShake(0.5, g)
					Fx.addGlow(0.5, g)
					Fx.heroSound(heroId, "h3", g, 0.9 + (i % 4) * 0.06)
				end
			end)
		end
		burnPools(shapes, rig, nil, heroId, places)
	end

	-- lite: удар идёт в катсцене, а в мире в это время нужны только кратер и лужи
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
