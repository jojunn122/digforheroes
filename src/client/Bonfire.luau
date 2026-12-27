-- ОГОНЬ RUKKO: Falling Bonfire (bonfire), Carnival Cyclone (cyclone), Three Suns (suns).
-- Bonfire: в сальто он крутится огненным колесом, колесо срывается в курсор и врезается в землю пилой, из трещин бьёт свет,
-- и пламя раскрывается цветком. Потом пожар. Cyclone: от ступней поднимаются ленты огня, за героем горит занавес, поэтому виден тёмный
-- силуэт; вихрь сжался и раскрылся. Suns: белая искра, рваное алое солнце, затмение за спиной, и оно падает само.
-- Время берём из фигур сервера (s.t, s.go, s.till), позу рисует Rig:dance, формы огня в FxFireMesh.
-- На телефоне частиц и деталей вдвое меньше. Пожар и вихрь гаснут, если хозяин пропал или ушёл далеко.
return function(Fx, part, tween, Blade)
	local Bonfire = {}
	local kit, Forms = Blade.kit, Fx.Forms
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Balance = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").Balance)
	local Cine, Drop = Fx.Cine, Fx.Drop
	local Sprites = require(script.Parent.Sprites)(part, tween, kit, Fx.Drop) -- вспышка, дым, кольцо и трещины картинками
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH, BASALT, SLATE = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.Basalt, Enum.Material.Slate
	local CYL = Enum.PartType.Cylinder
	-- огонь: белое золото в середине, коралловый, по краям малиновый
	local WHITE, CORE, GOLD, CORAL, CRIM = hex("FFF6D8"), hex("FFE08A"), hex("FFB52E"), hex("FF6A3A"), hex("B5123A")
	local EMBER, ASH, SMOKE, SCORCH, ROCK, NIGHT = hex("FF9A3C"), hex("2E2624"), hex("5A4A46"), hex("1E1512"), hex("5C4A40"), hex("14080F")
	local Q = kit.QUALITY
	local LOW = Q < 1
	local HIDE = CF(0, 1e4, 0)
	local TAU, UP, ss = math.pi * 2, Vector3.yAxis, Forms.ss

	---------------------------------------------------------------------------
	-- ПУЛ: диски гари и угли не удаляются, а прячутся до следующего скилла
	local pools = {}
	local function take(key, make)
		local list = pools[key]
		return list and table.remove(list) or make()
	end
	local function give(key, q)
		q.Transparency, q.CFrame = 1, HIDE
		pools[key] = pools[key] or {}
		if #pools[key] < 60 then
			table.insert(pools[key], q)
		else
			q:Destroy()
		end
	end
	local function newDisc()
		return part(V(0.05, 1, 1), HIDE, CORAL, 1, CYL)
	end
	local function newRock()
		return part(Vector3.one, HIDE, ROCK, 1, nil, BASALT)
	end

	-- ШУМ: огонь дёргается неровно, а не по синусу. n1: число -1..1, seed у каждого языка свой
	local gustT = 0 -- время ветра, стоит на паузе вместе с огнём
	local function n1(seed, t)
		return math.clamp(math.noise(seed + 0.37, t, 0.61) * 1.8, -1, 1)
	end
	-- порыв ветра в точке: соседние языки клонятся вместе, волна идёт через весь пожар
	local function gust(pos)
		local x, z = pos.X * 0.11, pos.Z * 0.11
		return math.clamp(math.noise(x, z, gustT * 1.1) * 1.8, -1, 1), math.clamp(math.noise(x + 31.7, z + 5.3, gustT * 1.1) * 1.8, -1, 1)
	end
	local function ground(pos)
		return kit.ground(pos + V(0, 3, 0)) or pos
	end
	local function flatAt(pos)
		return CF(pos) * CFrame.Angles(0, 0, math.pi / 2)
	end
	local function flatDir(v)
		local f = V(v.X, 0, v.Z)
		return f.Magnitude > 0.05 and f.Unit or V(0, 0, -1)
	end
	local function alive(rig)
		return rig and not rig.dead and rig.frames.root ~= nil
	end
	local function scaleOf(rig)
		return rig and math.clamp(rig.scale, 1, 2.2) or 1
	end
	local function footOf(rig, side)
		local foot, leg = rig.crewOn and rig.frames["foot" .. side], rig.frames["leg" .. side]
		if foot then
			return (foot * CF(0, -0.2 * rig.scale, -0.2 * rig.scale)).Position -- настоящая ступня: колено сгибается
		end
		return leg and (leg * CF(0, -1.9 * rig.scale, -0.14 * rig.scale)).Position
	end
	local function sparks(pos, n, speed, size)
		kit.puff(pos, n, { color = CORE, color2 = CRIM, size = size or 0.35, life = 0.6, speed = speed or 18, up = 6 })
	end
	local function smoke(pos, n, size, life, tr)
		kit.puff(pos, n, { texture = kit.PUFF, color = SMOKE, color2 = ASH, size = size, size2 = size * 2.4, tr = tr or 0.55, life = life or 1.4, speed = size * 2.5, up = 4 })
	end

	-- земля под эффектом: блок сломали, и всё, что привязано к base.p, опускается вместе с ней
	local function lie(pos, life)
		local base = { p = pos }
		Drop.add({ pos = pos, life = life, move = function(dy)
			base.p += V(0, dy, 0)
		end })
		return base
	end
	-- форма, которую ещё не поставили на место: прячем, чтобы не мелькнула
	local function hold(name, color, mat, tr)
		local h = Forms.take(name, color, mat or NEON, tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	local function camPos()
		return workspace.CurrentCamera.CFrame.Position
	end
	-- повернуть только вокруг вертикали лицом к камере: светлое ядро языка всегда спереди
	local function toCam(pos)
		local d = camPos() - pos
		return CFrame.lookAt(pos, pos + (V(d.X, 0, d.Z).Magnitude > 0.1 and V(d.X, 0, d.Z) or V(0, 0, 1)))
	end

	---------------------------------------------------------------------------
	-- ЯЗЫКИ ПЛАМЕНИ: край и светлое ядро перед ним. Форма меняется несколько раз в секунду, поэтому огонь лижет, а не стоит
	local flames = {}
	-- o: pos, h (высота), w (ширина), life (nil = пока не уберут), grow, up (скорость вверх), vel, wait, k (сила)
	local function tongue(pos, h, w, life, extra)
		local o = { pos = pos, h = h, w = w * 3, life = life, t = 0, ph = rng:NextNumber(0, 10), k = 1, flip = 0, hs = {} }
		for k, v in extra or {} do
			o[k] = v
		end
		table.insert(flames, o)
		return o
	end
	local function clearFlame(o)
		for i, h in ipairs(o.hs) do
			Forms.give(h)
			o.hs[i] = nil
		end
	end
	local function stepFlames(dt)
		for i = #flames, 1, -1 do
			local o = flames[i]
			o.t += dt
			if o.dead or (o.life and o.t >= o.life) then
				table.remove(flames, i)
				clearFlame(o)
				continue
			end
			o.flip -= dt
			if o.flip <= 0 then
				o.flip = rng:NextNumber(0.09, 0.16)
				local n = o.last or rng:NextInteger(1, 3)
				n = n % 3 + 1
				o.last, o.back = n, not o.back
				clearFlame(o)
				local tint = o.color or CORAL
				o.hs[1], o.hs[2] = Forms.take("lick" .. n, tint, NEON, 0), Forms.take("lick" .. n, o.core or CORE, NEON, 0)
				if o.rich and not LOW then
					o.hs[3] = Forms.take("lick" .. n, CRIM, NEON, 0.25)
				end
			end
			local grow = o.grow and ss(0, o.grow, o.t) or ss(0, 0.1, o.t)
			local fade = o.life and 1 - ss(o.life * 0.5, o.life, o.t) or 1
			local k = math.max(0.02, grow * fade * o.k)
			local fl = 1 + 0.26 * n1(o.ph, o.t * 3.6) + 0.12 * n1(o.ph + 20, o.t * 10)
			local h, w = o.h * k * fl, o.w * math.max(0.15, k) * (2 - fl) * 0.9
			if o.up then
				o.pos += V(0, o.up * dt, 0)
			end
			if o.vel then
				o.pos += o.vel * dt
				o.vel *= math.max(0, 1 - dt * 3)
			end
			-- низ стоит на месте, верхушку клонит ветром
			local gx, gz = gust(o.pos)
			local cf = CF(o.pos) * ANG(gz * 0.3 + n1(o.ph + 40, o.t * 4) * 0.08, 0, -gx * 0.3 + n1(o.ph + 60, o.t * 4) * 0.08) * toCam(o.pos).Rotation * ANG(0, o.back and math.pi or 0, 0)
			local near = o.back and 1 or -1
			Forms.put(o.hs[1], cf, V(w, h, w * 0.6))
			Forms.put(o.hs[2], cf * CF(0, 0, near * w * 0.09), V(w * 0.58, h * 0.66, w * 0.6))
			if o.hs[3] then
				Forms.put(o.hs[3], cf * CF(0, 0, -near * w * 0.08), V(w * 1.4, h * 1.16, w * 0.5))
			end
		end
	end

	-- раскалённые обломки и угольки
	local function hotRocks(pos, n, speed, size)
		for i = 1, math.ceil(n * Q) do
			local v = rng:NextUnitVector() * speed
			local hot = i % 2 == 0
			Forms.fling(hot and "shard1" or "shard2", pos + rng:NextUnitVector(), V(v.X, math.abs(v.Y) + speed * 0.5, v.Z), size * rng:NextNumber(0.9, 1.7), hot and EMBER or ROCK, { mat = hot and NEON or BASALT, g = 80 })
		end
	end
	local function emberRain(pos, n, speed)
		for _ = 1, math.ceil(n * Q) do
			local v = rng:NextUnitVector() * speed * rng:NextNumber(0.4, 1)
			Forms.fling("lick2", pos, V(v.X, math.abs(v.Y) * 0.8 + speed * 0.6, v.Z), rng:NextNumber(0.35, 0.75), rng:NextNumber() < 0.4 and CORE or EMBER, { mat = NEON, g = 14, drag = 1.6, life = rng:NextNumber(0.9, 1.5) })
		end
	end
	local function feel(pos, shake, stop, focus)
		Fx.addShake(shake, pos)
		Fx.addGlow(shake * 0.6, pos)
		if focus then
			Fx.stopUntil = math.max(Fx.stopUntil, os.clock() + stop)
			Cine.impact(math.min(1, shake * 0.8))
		end
	end

	-- лента за ногой
	local function footTrail(rig, side, w, life, c1, c2)
		local foot = rig.feet and rig.feet[side]
		if not foot then
			return nil
		end
		local s = rig.scale
		return kit.trail(foot, V(0, 0.1, -w * s), V(0, 0.1, w * s), c1, c2, life, 0.05)
	end
	local function dropTrail(list)
		for _, o in list or {} do
			o:Destroy()
		end
	end

	---------------------------------------------------------------------------
	-- ПОЖАР: горит на месте удара, раз в полсекунды вспыхивает (там же бьёт сервер), потом плавно гаснет
	local fires = {}
	-- блоки в пожаре краснеют (только у нас на экране, потом цвет возвращается)
	local function hotBlocks(f)
		if not OverlapParams or not workspace:FindFirstChild("Plots") then
			return
		end
		local ok, list = pcall(function()
			local op = OverlapParams.new()
			op.FilterType = Enum.RaycastFilterType.Include
			op.FilterDescendantsInstances = { workspace.Plots }
			op.MaxParts = 40
			return workspace:GetPartBoundsInRadius(f.c, f.r, op)
		end)
		if not ok then
			return
		end
		for _, q in list do
			if q:GetAttribute("k") and not f.tint[q] then
				f.tint[q] = q.Color
			end
		end
	end
	local function startFire(o)
		local s = o.k
		local f = {
			owner = o.rig, c = o.c, r = o.r, t = 0, till = o.till, tongues = {}, tint = {}, heroId = o.heroId,
		}
		-- всё в пожаре падает на землю само по себе: сломали блок под одним языком, упал только он
		f.drops = {}
		local function fall(at, move, land)
			table.insert(f.drops, Drop.add({ pos = at, move = move, land = land }))
		end
		local n = math.ceil((LOW and 5 or 13) * math.clamp(o.r / 6, 0.7, 1.6))
		for i = 1, n do
			-- в середине высокие языки, к краю ниже
			local d = o.r * 0.92 * math.sqrt((i - 0.6) / n)
			local ang = i * 2.4 + rng:NextNumber(-0.2, 0.2)
			local at = ground(o.c + V(math.cos(ang) * d, 0, math.sin(ang) * d))
			local big = 1 - d / o.r * 0.6
			local one = tongue(at, rng:NextNumber(4.4, 5.8) * big * s, rng:NextNumber(1.1, 1.5) * big * s, nil, { grow = 0.2 + i * 0.03, rich = i % 2 == 1 })
			table.insert(f.tongues, one)
			fall(at, function(dy)
				one.pos += V(0, dy, 0)
			end, function(v)
				if v > 14 then
					sparks(one.pos + V(0, 0.4, 0), 4, 10, 0.28)
				end
			end)
		end
		-- угли на земле, обожжённое пятно, тёплое свечение
		-- пятно собрано из кусков: каждый лежит на своём блоке
		f.scorch, f.glow = {}, {}
		for i = 0, LOW and 3 or 6 do
			local a = i / (LOW and 3 or 6) * TAU
			local d = i == 0 and 0 or o.r * 0.62
			local at = ground(o.c + V(math.cos(a) * d, 0, math.sin(a) * d))
			local w = o.r * (i == 0 and 1.1 or 0.85)
			local dark, warm = take("disc", newDisc), take("disc", newDisc)
			dark.Color, dark.Material, dark.Transparency = SCORCH, SMOOTH, 0.05
			dark.Size, dark.CFrame = V(0.05, w, w), flatAt(at + V(0, 0.04 + i * 0.004, 0))
			warm.Color, warm.Material, warm.Transparency = CORAL, NEON, 0.7
			warm.Size, warm.CFrame = V(0.05, w * 0.94, w * 0.94), flatAt(at + V(0, 0.09 + i * 0.004, 0))
			table.insert(f.scorch, dark)
			table.insert(f.glow, warm)
			fall(at, function(dy)
				dark.CFrame += V(0, dy, 0)
				warm.CFrame += V(0, dy, 0)
			end)
		end
		f.coals = {}
		for i = 1, LOW and 3 or 10 do
			local ang, d = rng:NextNumber(0, TAU), o.r * math.sqrt(rng:NextNumber())
			local q = take("rock", newRock)
			q.Size, q.Material, q.Color, q.Transparency = Vector3.one * rng:NextNumber(0.35, 0.7) * s, NEON, EMBER, 0
			Fx.soft(q)
			local at = ground(o.c + V(math.cos(ang) * d, 0, math.sin(ang) * d))
			q.CFrame = CF(at + V(0, 0.15, 0)) * CFrame.Angles(rng:NextNumber(0, 3), rng:NextNumber(0, 3), 0)
			f.coals[i] = q
			fall(at, function(dy)
				q.CFrame += V(0, dy, 0)
			end)
		end
		-- искры и дым идут сами, пока горит
		f.holder = part(Vector3.one * 0.2, CF(ground(o.c) + V(0, 0.6, 0)), CORAL, 1)
		f.spark = kit.emitter(f.holder, { color = CORE, color2 = CRIM, size = 0.3, size2 = 0, life = 1.1, speed = 7, rate = 26, up = 9 })
		f.spark.Shape = Enum.ParticleEmitterShape.Disc
		f.holder.Size = V(o.r * 1.6, 0.2, o.r * 1.6)
		f.smoke = kit.emitter(f.holder, { texture = kit.PUFF, color = SMOKE, color2 = ASH, size = 1.4 * s, size2 = 3.2 * s, tr = 0.72, life = 2.2, speed = 2.5, rate = 4, up = 3 })
		if Sprites.ready() then
			f.smoke:Destroy()
			f.smoke = Sprites.emitter(f.holder, "smoke", { color = SMOKE, size = 5 * s, from = 0.5, tr = 0.45, life = 2, speed = 2, rate = 3, up = 4, tilt = 180, spin = 25, lit = 0.6, flat = true })
			f.soft = true
		end
		f.light = Instance.new("PointLight")
		f.light.Color, f.light.Range, f.light.Brightness, f.light.Shadows = CORAL, math.min(Fx.LAMP_FAR, o.r * 3.2), 0, false
		f.light.Parent = f.holder
		-- середина: свет, искры, дым и картинки
		fall(ground(o.c), function(dy)
			f.c += V(0, dy, 0)
			f.holder.CFrame += V(0, dy, 0)
		end)
		f.sound = Fx.heroLoop(o.heroId, "b1", o.c)
		for _, snd in f.sound do
			snd.Volume = 0
			tween(snd, 0.5, { Volume = snd:GetAttribute("vol") or 0.3 })
		end
		hotBlocks(f)
		table.insert(fires, f)
		-- у одного хозяина не больше пожаров, чем на сервере: старый гаснет
		local mine = {}
		for _, g in fires do
			if g.owner == f.owner and not g.out then
				table.insert(mine, g)
			end
		end
		for i = 1, #mine - Balance.Burn.max do
			mine[i].till = math.min(mine[i].till, os.clock() + 0.5)
		end
		return f
	end
	-- вспышка на тике пожара: там же сервер наносит урон
	local function fireTick(f, k)
		if f.out then
			return
		end
		local ang, d = rng:NextNumber(0, TAU), f.r * math.sqrt(rng:NextNumber()) * 0.8
		local at = ground(f.c + V(math.cos(ang) * d, 0, math.sin(ang) * d))
		-- вспышка по всему пожару: языки подскочили, в одном месте вырвался высокий
		for _, t in f.tongues do
			t.jump = 0.3
		end
		if Sprites.ready() then
			Sprites.flame(at, f.r * 0.5, 0.5)
		end
		tongue(at, rng:NextNumber(6, 8), rng:NextNumber(1.1, 1.5), 0.5, { rich = true, up = 3 })
		sparks(at + V(0, 0.8, 0), 8, 14, 0.3)
		if k % 2 == 1 and not LOW then
			Fx.chunks(at + V(0, 0.6, 0), EMBER, 1, 16, NEON, 0.4)
		end
	end
	local function stepFires(dt)
		local now = os.clock()
		for i = #fires, 1, -1 do
			local f = fires[i]
			f.t += dt
			-- хозяин пропал (смена героя, смерть, вышел) или ушёл далеко (другое место): пожар гаснет
			if not f.out then
				local owner = f.owner
				local gone = owner and (not alive(owner) or (owner.frames.root * Vector3.zero - f.c).Magnitude > 160)
				if gone then
					f.till = math.min(f.till, now + 0.45)
				end
			end
			local left = f.till - now
			local fade = math.clamp(left / 0.6, 0, 1) -- 1 = горит, 0 = погас
			local warm = ss(0, 0.35, f.t) * fade
			for _, t in f.tongues do
				t.jump = math.max(0, (t.jump or 0) - dt)
				t.k = (0.25 + 0.75 * fade) * (1 + t.jump)
			end
			f.light.Brightness = Fx.lux((2.2 + 0.9 * n1(f.c.X, f.t * 5) + 0.4 * n1(f.c.Z + 9, f.t * 13)) * warm)
			Fx.keepGlow(0.28 * warm, f.c)
			for j, q in f.glow do
				q.Transparency = 1 - (0.32 + 0.12 * n1(f.c.X + j * 3, f.t * 5)) * warm
			end
			f.spark.Rate = 26 * Q * fade
			f.smoke.Rate = (f.soft and 3 or 4 + 3 * (1 - fade)) * Q * math.min(1, f.t * 2)
			for _, q in f.coals do
				q.Color = CRIM:Lerp(EMBER, 0.4 + 0.6 * fade * (0.75 + 0.25 * n1(q.Size.X * 50, f.t * 2.5)))
			end
			-- блоки в огне наливаются красным, потом остывают
			for q, c0 in f.tint do
				if q.Parent then
					q.Color = c0:Lerp(hex("C2412A"), 0.55 * warm)
				end
			end
			if left <= 0 and not f.out then
				f.out = true
				-- остывает ещё секунду с лишним и всё это время может падать
				for _, d in f.drops do
					d.till = os.clock() + 0.5
				end
				for _, t in f.tongues do
					t.dead = true
				end
				for q, c0 in f.tint do
					if q.Parent then
						q.Color = c0
					end
				end
				Fx.fadeLoop(f.sound, 0.8)
				-- остаётся лёгкий дымок, угли тускнеют
				if not f.soft then
					smoke(ground(f.c) + V(0, 0.8, 0), 4, 1.2, 2.4, 0.75)
				end
				f.spark.Enabled, f.smoke.Enabled = false, false
				for _, q in f.coals do
					tween(q, 0.9, { Color = ASH, Transparency = 1 })
					task.delay(0.95, give, "rock", q)
				end
				for _, q in f.scorch do
					tween(q, 1.6, { Transparency = 1 })
					task.delay(1.65, give, "disc", q)
				end
				for _, q in f.glow do
					tween(q, 0.5, { Transparency = 1 })
					task.delay(0.55, give, "disc", q)
				end
				task.delay(2.5, function()
					f.holder:Destroy()
				end)
				table.remove(fires, i)
			end
		end
	end

	---------------------------------------------------------------------------
	-- метка на земле: здесь упадёт фаербол (наш скилл). Пульсирует до удара
	local marks = {}
	local function target(pos, r, untilT)
		local v = { pos = ground(pos), r = r, till = untilT, a = take("disc", newDisc), t = 0 }
		v.a.Color, v.a.Material = CORAL, NEON
		table.insert(marks, v)
	end
	local function stepMarks(dt)
		local now = os.clock()
		for i = #marks, 1, -1 do
			local v = marks[i]
			v.t += dt
			if now >= v.till then
				table.remove(marks, i)
				give("disc", v.a)
				continue
			end
			local k = 0.5 + 0.5 * math.sin(v.t * 10)
			v.a.Size, v.a.CFrame, v.a.Transparency = V(0.05, v.r * 2, v.r * 2), flatAt(v.pos + V(0, 0.1, 0)), 0.8 - 0.1 * k
		end
	end

	---------------------------------------------------------------------------
	-- ОБЩИЕ ПРИЁМЫ
	-- картинки под формами: вспышка, дым, кольцо и трещины на земле
	local function picBoom(g, R, k)
		-- землю рвёт вверх, а огонь уходит языками. Круглых клубов нет
		Fx.Wind.blast({ at = g, r = R * 0.95, high = 1.35, soil = hex("6B4630"), pale = hex("E0924E"), life = 1.1, haze = 0.6 })
		for i = 1, LOW and 3 or 9 do
			local a = i * 2.4
			local o = V(math.cos(a), 0, math.sin(a))
			Forms.puff(g + o * R * 0.35 + V(0, 0.8, 0), o * rng:NextNumber(12, 24) * k + V(0, rng:NextNumber(8, 20) * k, 0), rng:NextNumber(0.4, 0.62) * R, i % 3 == 0 and hex("FFD25A") or hex("FF7A1E"), { life = rng:NextNumber(0.34, 0.55), up = 6, mat = NEON })
		end
		if not Sprites.ready() then
			for i = 1, LOW and 2 or 5 do
				local a = i / 5 * TAU
				Forms.puff(g + V(math.cos(a), 0.5, math.sin(a)) * R * 0.4, V(math.cos(a), 0.4, math.sin(a)) * 14, 1.7 * k, SMOKE, { life = rng:NextNumber(0.8, 1.2), up = 5, tr = 0.15, wait = 0.1 })
			end
			return
		end
		local up = V(0, R * 0.45, 0)
		Sprites.emit(g + up, 1, "flare", { size = R * 2.4, from = 0.4, life = 0.12, tilt = 180, glow = 1, z = 3 })
		Sprites.emit(g + up * 0.5, LOW and 2 or 4, "smoke", { color = SMOKE, size = R * 1.1, from = 0.5, life = 1.3, speed = 20 * k, up = 5, tr = 0.2, tilt = 180, spin = 30, lit = 0.6 })
		Sprites.ground("cracks", g, { r0 = R * 0.5, r1 = R * 1.55, grow = 0.14, hold = 1.6, fade = 1.4, lift = 0.1, glow = 1.6 })
		Sprites.ground("ring", g, { r0 = R * 0.3, r1 = R * 1.9, grow = 0.5, hold = 0.14, fade = 0.36, lift = 0.2, glow = 2 })
	end
	-- угли стягиваются к герою перед ударом
	local function charge(rig, size, t)
		kit.gather((rig.frames.root * CF(0, 1.6 * rig.scale, 0)).Position, size, t, CORE, CRIM, rig.scale)
	end
	-- свет бьёт из трещин вверх
	local function shafts(base, n, r, h, wait)
		for i = 1, LOW and math.ceil(n / 2) or n do
			local a, d = i * 2.4, r * math.sqrt(i / n)
			local lean = ANG(math.sin(a) * 0.25 * d / r, 0, -math.cos(a) * 0.25 * d / r)
			local high, w = h * rng:NextNumber(0.6, 1.1) * (1.2 - 0.6 * d / r), rng:NextNumber(0.35, 0.8)
			local q = hold("needle", i % 3 == 0 and WHITE or CORE)
			Forms.act(0.3, { q }, function(_, k)
				local up = Forms.over(math.min(1, k * 2.4))
				Forms.put(q, CF(base.p + V(math.cos(a) * d, 0, math.sin(a) * d)) * lean * CF(0, high * 0.42 * up, 0) * ANG(math.pi / 2, 0, 0), V(w * (1 - k ^ 2), w * (1 - k ^ 2), high * up))
			end, (wait or 0) + i * 0.008)
		end
	end
	-- ОГНЕННЫЙ ЦВЕТОК: бутон, раскрылся с перелётом, увял в пламя. spin: на сколько повернулся
	local PETALS = { { "fleur1", CRIM, 1.14, 0.92, 0 }, { "fleur1", CORAL, 0.96, 1.08, 0.3 }, { "fleur2", GOLD, 1.06, 1.12, 0.1 }, { "fleur2", WHITE, 0.6, 1.02, 0.5 } }
	local function flower(base, r, h, life, spin, wait)
		for i, l in PETALS do
			if LOW and i == 1 then
				continue
			end
			local q = hold(l[1], l[2], NEON, i == 1 and 0.1 or 0)
			local turn = rng:NextNumber(0, 0.4) + l[5]
			Forms.act(life, { q }, function(_, k)
				local open = 0.14 + 0.86 * Forms.over(math.min(1, k * 2.6))
				local dry = ss(0.45, 1, k)
				local w = r * l[3] * open * (1 + 0.12 * dry)
				local tall = h * l[4] * (0.25 + 0.75 * ss(0, 0.16, k)) * (1.25 - 0.25 * math.min(1, k * 3)) * (1 - dry)
				Forms.put(q, CF(base.p) * ANG(0, turn + (spin or 0) * (1 - (1 - k) ^ 2.5), 0), V(w, math.max(0.08, tall), w))
			end, (wait or 0) + (i - 1) * 0.018)
		end
	end
	-- вспышка, волна и удар по камере общие у всех взрывов
	local function wave(base, r0, r1, h, life, wait)
		Forms.blow("surge", { core = CORE, color = CORAL, edge = CRIM, edgeTr = 0.1, life = life, wait = wait, at = function(q)
			local r = r0 + (r1 - r0) * (1 - (1 - q) ^ 2.6)
			return CF(base.p + V(0, 0.1, 0)) * ANG(0, q * 0.5, 0), V(r, h * (1 - q * 0.4), r)
		end })
	end
	local function blaze(base, r0, r1, h, life, wait, cold)
		Forms.blow("crown", { core = CORE, color = cold and CRIM or CORAL, edge = cold and NIGHT or CRIM, edgeTr = 0.1, life = life, wait = wait, at = function(q)
			local r = r0 + (r1 - r0) * Forms.over(math.min(1, q * 2.2))
			return CF(base.p - V(0, 0.2, 0)) * ANG(0, q * 0.35, 0), V(r, h * Forms.over(math.min(1, q * 3)), r)
		end })
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ
	local casts = {} -- [фигуры] = данные замаха, удар их находит
	local followers = {} -- огоньки на ступнях

	local function followFeet(rig, life, h)
		local v = { rig = rig, till = os.clock() + life, list = {} }
		for _, side in { "L", "R" } do
			local pos = footOf(rig, side) or rig.frames.root * Vector3.zero
			local t = tongue(pos, h * rig.scale, 0.42 * rig.scale, nil, { grow = 0.15 })
			t.side = side
			table.insert(v.list, t)
		end
		table.insert(followers, v)
	end
	local function stepFollowers()
		local now = os.clock()
		for i = #followers, 1, -1 do
			local v = followers[i]
			if now > v.till or not alive(v.rig) then
				for _, t in v.list do
					t.dead = true
				end
				table.remove(followers, i)
				continue
			end
			for _, t in v.list do
				local pos = footOf(v.rig, t.side)
				if pos then
					t.pos = pos - V(0, 0.15 * v.rig.scale, 0)
				end
			end
		end
	end

	-- ОГНЕННОЕ КОЛЕСО. Пока он крутит сальто, колесо вокруг него; в падении срывается к цели и врезается в землю пилой
	local WHEEL = { { "wheel1", CRIM, 1.13, 1.0 }, { "wheel1", CORAL, 1.0, 1.35 }, { "wheel2", CORE, 0.99, 3 } }
	local function fireWheel(rig, dir, s, wind, focus)
		local k = scaleOf(rig)
		local list = {}
		for i, l in WHEEL do
			if not (LOW and i == 1) then
				table.insert(list, { h = hold(l[1], l[2]), l = l })
			end
		end
		local hs = {}
		for i, e in list do
			hs[i] = e.h
		end
		local fly, down, cut = Shapes.FlipUp - 0.06, Shapes.FlipDown, 0.1
		local target = s.a
		local from, last = nil, nil
		Forms.act(fly + down + 0.06 + cut, hs, function(t)
			if not alive(rig) then
				return true
			end
			local me = rig.frames.torso * Vector3.zero
			local pos, r, lean = me, 3.7 * k * Forms.over(math.min(1, t / 0.24)), 1
			if t > fly then
				from = from or me
				local u = math.clamp((t - fly) / (down + 0.06), 0, 1)
				pos = from:Lerp(target + V(0, r * 0.35, 0), u * u)
				lean = 1 - 0.6 * u
				if u >= 1 then
					-- пила вгрызлась: на стоп-кадре половина колеса под землёй
					local q = (t - fly - down - 0.06) / cut
					pos = target + V(0, r * (0.35 - 0.7 * q), 0)
					r *= 1 + 0.25 * q
				end
				if last and u < 1 and (pos - last).Magnitude > 0.5 and not LOW then
					local a, b = last, pos
					local h = hold("needle", rng:NextNumber() < 0.5 and GOLD or CORAL)
					Forms.act(0.22, { h }, function(_, q)
						Forms.put(h, kit.look((a + b) / 2, (b - a).Unit), V(1.6 * k * (1 - q), 1.6 * k * (1 - q), (b - a).Magnitude * 2.4))
					end)
				end
				last = pos
			end
			local base = CFrame.fromMatrix(pos, dir, dir:Cross(UP)) * ANG(0, 0, 0)
			base = CF(pos) * ANG(0, lean, 0) * base.Rotation
			for i, e in list do
				Forms.put(e.h, base * ANG(0, -(t * (16 + i * 3)) - i, 0), V(r * e.l[3], r * 0.55 * e.l[4], r * e.l[3]))
			end
		end, wind + 0.06)
		if focus then
			task.delay(wind + fly, function()
				if alive(rig) then
					Cine.punch(4)
				end
			end)
		end
	end

	-- ЗАТМЕНИЕ за спиной героя: чёрный диск, вокруг него горит корона. В миг удара вспыхивает и падает (launch)
	local function eclipse(rig, wait, life, size)
		local disc = hold("ball1", NIGHT, SMOOTH)
		local list = { disc, hold("corona1", CORAL), hold("corona2", CORE), not LOW and hold("corona1", CRIM) or nil }
		local v = {}
		local function clear()
			for _, h in ipairs(list) do
				Forms.put(h, HIDE, Vector3.one)
			end
		end
		Forms.act(life, list, function(t, k)
			if not alive(rig) then
				clear()
				return true
			end
			local me = rig.frames.torso * V(0, 0.4 * rig.scale, 0)
			local d = me - camPos()
			d = V(d.X, math.max(d.Y, -0.15 * d.Magnitude), d.Z).Unit
			local R = size * Forms.over(ss(0, 0.8, k)) * (1 + 0.05 * math.sin(t * 30) * k)
			v.p, v.r = me + d * (R + 1.2 * rig.scale), R
			local face = CFrame.lookAt(v.p, camPos())
			Forms.put(disc, face, V(R * 2, R * 2, R * 0.8))
			local open = 0.4 + 0.6 * ss(0.2, 1, k)
			Forms.put(list[2], face * CF(0, 0, 0.3) * ANG(0, 0, t * 0.7), V(R * 1.05, R * 1.05, R * 0.5) * open)
			Forms.put(list[3], face * CF(0, 0, 0.1) * ANG(0, 0, -t * 1.1), V(R * 1.02, R * 1.02, R * 0.4) * open)
			if list[4] then
				Forms.put(list[4], face * CF(0, 0, 0.6) * ANG(0, 0, 0.13 - t * 0.4), V(R * 1.3, R * 1.3, R * 0.4) * open)
			end
		end, wait)
		return v
	end

	---------------------------------------------------------------------------
	-- ВИХРЬ: четыре яруса лент. Вырастает от ступней, качается, в конце сжимается в жгут и раскрывается
	local twisters = {}
	local BANDS = { { "sash1", CRIM, 1.06, 1.25, 0 }, { "sash1", CORAL, 1, 1, 2.1 }, { "sash1", GOLD, 0.94, 0.8, 4.2 }, { "sash2", WHITE, 0.9, 1, 3.2 } }
	local function newTwister(o)
		local v = { c = o.c, r = o.r, h = o.h, t0 = o.t0, spinAt = o.spinAt, openAt = o.openAt, owner = o.rig, bands = {}, t = 0, ang = 0 }
		local tiers = LOW and 3 or 4
		for i = 1, tiers do
			for j, b in BANDS do
				if not (LOW and j % 2 == 1) and (i > tiers / 2 and j ~= 3 or j == 1 or j == 4) then -- внизу лент меньше: герой виден
					table.insert(v.bands, { h = hold(b[1], b[2]), b = b, f = (i - 0.6) / tiers, i = i })
				end
			end
		end
		-- выжженный круг на земле под вихрем, лежит и падает вместе с блоком
		v.floor = { hold("swirl2", CORAL), not LOW and hold("swirl2", GOLD) or nil }
		v.veil = { hold("veil1", CORAL, NEON, 0.1), not LOW and hold("veil1", GOLD) or nil }
		v.holder = part(Vector3.one * 0.2, CF(o.c + V(0, 1, 0)), CORAL, 1)
		v.spark = kit.emitter(v.holder, { color = CORE, color2 = CRIM, size = 0.35, size2 = 0, life = 0.9, speed = 12, rate = 0, up = 14 })
		v.dust = kit.emitter(v.holder, { texture = kit.PUFF, color = hex("8A6E5A"), color2 = ASH, size = 1.2, size2 = 3, tr = 0.7, life = 1.1, speed = 9, rate = 0, up = 2 })
		v.light = Instance.new("PointLight")
		v.light.Color, v.light.Range, v.light.Brightness, v.light.Shadows = CORAL, math.min(Fx.LAMP_FAR, o.r * 3), 0, false
		v.light.Parent = v.holder
		v.sound = Fx.heroLoop(o.heroId, "g2", o.c)
		for _, snd in v.sound do
			snd.Volume = 0
		end
		v.vol = v.sound[1] and (v.sound[1]:GetAttribute("vol") or 0.6) or 0
		-- блок под вихрем сломали: он опускается на новое дно
		v.drop = Drop.add({ pos = v.c, move = function(dy)
			v.c += V(0, dy, 0)
		end })
		table.insert(twisters, v)
		return v
	end
	local function dropTwister(v)
		v.drop.dead = true
		for _, e in v.bands do
			Forms.give(e.h)
		end
		for _, list in { v.veil, v.floor } do
			for _, h in ipairs(list) do
				Forms.give(h)
			end
		end
		v.spark.Enabled, v.dust.Enabled = false, false
		task.delay(1.2, function()
			v.holder:Destroy()
		end)
		Fx.fadeLoop(v.sound, 0.5)
	end
	local function stepTwisters(dt)
		local now = os.clock()
		for i = #twisters, 1, -1 do
			local v = twisters[i]
			v.t += dt
			local t = now - v.t0
			if t >= v.openAt or v.owner and not alive(v.owner) then
				table.remove(twisters, i)
				dropTwister(v)
				continue
			end
			local grow = ss(0, v.spinAt, t)
			-- перед цветком сжался в жгут и вытянулся
			local pinch = ss(v.openAt - 0.34, v.openAt - 0.06, t)
			v.ang += dt * (3 + 5 * grow + 9 * pinch)
			local H = v.h * (0.3 + 0.7 * grow) * (1 + 0.5 * pinch)
			local function bend(f)
				local b = v.r * 0.34 * f * grow * (1 - pinch)
				return V(n1(f * 0.9, v.t * 1.3) * b, 0, n1(f * 0.9 + 50, v.t * 1.3) * b)
			end
			local wide = v.r * (0.3 + 0.7 * grow) * (1 - 0.74 * pinch)
			for _, e in v.bands do
				-- ярусы проявляются снизу вверх
				local show = ss(e.f * 0.5, e.f * 0.5 + 0.5, grow)
				local rad = wide * (0.4 + 0.72 * e.f ^ 0.9) * e.b[3] * (1 + 0.08 * n1(e.i * 7 + e.b[5], v.t * 2.2))
				local tall = H * 0.62 * e.b[4] * math.max(0.03, show) * (e.f < 0.5 and 0.36 or 0.62)
				Forms.put(e.h, CF(v.c + bend(e.f) + V(0, e.f * H - tall * 0.12, 0)) * ANG(n1(e.i, v.t * 1.7) * 0.16, -v.ang * (1.35 - 0.5 * e.f) - e.b[5] - e.i * 1.3, n1(e.i + 9, v.t * 1.7) * 0.16), V(rad, tall, rad))
			end
			-- занавес: дальняя стенка вихря, поэтому герой темнеет на светлом
			local d = v.c - camPos()
			d = V(d.X, 0, d.Z).Magnitude > 0.1 and V(d.X, 0, d.Z).Unit or V(0, 0, -1)
			for j, h in ipairs(v.veil) do
				local z = j == 1 and 0.86 or 0.62
				local w = math.max(0.1, wide * z)
				Forms.put(h, CFrame.lookAt(v.c, v.c - d) * ANG(0, n1(j, v.t * 2) * 0.25, 0), V(w, math.max(0.1, H * (j == 1 and 0.95 or 0.72) * grow * (1 + 0.1 * n1(j * 5, v.t * 7))), w))
			end
			for j, h in ipairs(v.floor) do
				local w = v.r * (j == 1 and 1.05 or 0.7) * (0.2 + 0.8 * grow)
				Forms.put(h, CF(v.c + V(0, 0.08 + 0.06 * j, 0)) * ANG(0, -v.ang * (0.5 + 0.35 * j) + j * 2, 0), V(w, 1.6, w))
			end
			v.holder.CFrame = CF(v.c + V(0, H * 0.4, 0))
			v.spark.Rate, v.dust.Rate = 45 * Q * grow, 10 * Q * grow
			v.light.Brightness = Fx.lux((2 + 1.1 * n1(v.c.X, v.t * 6)) * grow)
			Fx.keepGlow(0.35 * grow, v.c)
			for _, snd in v.sound do
				snd.Volume = v.vol * grow
				snd.PlaybackSpeed = 0.75 + 0.4 * grow + 0.3 * pinch
			end
		end
	end

	function Bonfire.swing(rig, kind, shapes, wind, heroId, focus)
		local s = shapes[1]
		local stand = rig.frames.root
		if not stand then
			return
		end
		local k = scaleOf(rig)
		local feetPos = ground(stand * V(0, 1, 0))
		local dir = flatDir((s.a or stand * Vector3.zero) - stand * Vector3.zero)
		local c = { rig = rig, t0 = os.clock(), heroId = heroId, focus = focus, wind = wind, trails = {} }
		casts[shapes] = c
		local function cool(at)
			task.delay(at, function()
				if not rig.dead then
					rig:setHeat(0)
				end
			end)
		end
		local function trails(from, till, make)
			task.delay(from, function()
				if alive(rig) then
					c.trails = make()
				end
			end)
			task.delay(till, function()
				for _, tr in c.trails do
					dropTrail(tr)
				end
			end)
		end
		rig:setHeat(1)
		if kind == "bonfire" then
			rig:dance("bonfire", wind, dir)
			local hit = wind + Shapes.FlipUp + Shapes.FlipDown
			charge(rig, 7 * k, wind)
			if focus then
				Cine.hold(-6, wind + Shapes.FlipUp * 0.8)
				task.delay(wind, Cine.dim, 0.4, Shapes.FlipUp + Shapes.FlipDown)
			end
			cool(hit + 0.5)
			followFeet(rig, hit, 1.5)
			fireWheel(rig, dir, s, wind, focus)
			-- оттолкнулся: под ногами вспыхнула корона
			task.delay(wind, function()
				if alive(rig) then
					blaze({ p = feetPos }, 0.8 * k, 2.6 * k, 2.6 * k, 0.4)
					sparks(feetPos + V(0, 0.5, 0), 14, 16)
					kit.light(feetPos + V(0, 2, 0), CORAL, 18 * k, 3, 0.5)
				end
			end)
		elseif kind == "cyclone" then
			local open = shapes[#shapes]
			rig:dance("cyclone", wind, dir, wind + open.t)
			charge(rig, 8 * k, wind + 0.2)
			if focus then
				-- пока вихрь растёт, камера медленно отъезжает, перед цветком резко наезжает
				Cine.hold(5, wind + open.t - 0.3)
				task.delay(wind + open.t - 0.28, Cine.hold, -7, 0.26)
			end
			task.delay(wind + open.t - 0.35, function()
				if alive(rig) then
					charge(rig, s.r * 1.4, 0.35)
				end
			end)
			cool(wind + open.t + 0.5)
			followFeet(rig, wind + open.t - 0.1, 1.6)
			trails(wind * 0.8, wind + open.t + 0.3, function()
				return { footTrail(rig, "R", 0.45, 0.5, GOLD, CRIM), footTrail(rig, "L", 0.45, 0.5, CORE, CORAL) }
			end)
			c.twister = newTwister({ c = ground(s.a + V(0, 2, 0)), r = s.r, h = s.r * 1.45, t0 = c.t0 + wind * 0.8, spinAt = wind * 0.2 + Shapes.SpinUp, openAt = wind * 0.2 + open.t, rig = rig, heroId = heroId })
		else
			rig:dance("suns", wind, dir)
			local last = shapes[3]
			charge(rig, 9 * k, wind * 0.6)
			if focus then
				Cine.bars(wind + last.t + 0.5)
				Cine.hold(6, wind + last.go - 0.35)
				task.delay(wind + last.go - 0.33, Cine.hold, -8, 0.33 + last.t - last.go)
				-- перед третьим солнцем небо темнеет, как в затмение
				task.delay(wind + shapes[2].go + 0.12, function()
					if alive(rig) then
						Cine.dim(0.7, last.t - shapes[2].go - 0.2)
					end
				end)
			end
			cool(wind + last.t + 0.8)
			-- столб огня поднимает вверх
			task.delay(wind * 0.72, function()
				if not alive(rig) then
					return
				end
				local base = lie(feetPos, 1)
				blaze(base, 0.9 * k, 3 * k, 5.5 * k, 0.55)
				blaze(base, 0.4 * k, 1.1 * k, 9 * k, 0.45, 0.04)
				Forms.cracks(feetPos, 6, 3 * k, 1.6, SCORCH, GOLD)
				kit.light(feetPos + V(0, 3, 0), GOLD, 30 * k, 4, 0.9)
				sparks(feetPos + V(0, 1, 0), 20, 22, 0.4)
				Fx.heroSound(heroId, "p3", feetPos)
			end)
			trails(wind * 0.7, wind + last.t, function()
				return { footTrail(rig, "R", 0.4, 0.3, CORE, CRIM), footTrail(rig, "L", 0.4, 0.3, CORE, CRIM) }
			end)
			c.dark = eclipse(rig, wind + shapes[2].go + 0.1, last.go - shapes[2].go - 0.1, last.r * 0.72)
			-- куда упадут солнца, видно сразу
			if focus then
				for i = 1, 3 do
					target(shapes[i].a, shapes[i].r * 0.85, c.t0 + wind + shapes[i].t)
				end
			end
			followFeet(rig, wind + last.go + 0.4, 1.8)
		end
	end

	---------------------------------------------------------------------------
	-- УДАРЫ
	local function bonfire(shapes, c, heroId, focus)
		local rig = c and c.rig
		local slam, ringS = shapes[1], shapes[2]
		local k = math.clamp(slam.r / 6, 0.8, 2.2)
		local g = ground(slam.a)
		local base
		task.delay(slam.t, function()
			-- пятка пробила землю: вспышка, стоп-кадр, из трещин бьёт свет
			base = lie(g, 2)
			Forms.glint(g + V(0, 1.4, 0), slam.r * 2.4, WHITE, 0.14)
			Forms.cracks(g, 9, slam.r * 1.1, 2.6, SCORCH, GOLD)
			shafts(base, 11, slam.r * 0.8, 11 * k)
			picBoom(g, slam.r, k)
			hotRocks(g + V(0, 0.8, 0), 10, 36 * math.sqrt(k), 0.9 * k)
			Fx.chunks(g + V(0, 0.8, 0), ROCK, LOW and 3 or 9, 38, SLATE, 0.9 * k)
			sparks(g + V(0, 1, 0), 30, 30, 0.45)
			kit.light(g + V(0, 3, 0), CORAL, 46 * k, 6, 0.6)
			feel(g, 1.0 * math.min(k, 1.2), 0.08, focus)
			Fx.heroSound(heroId, "h1", g)
			-- пламя раскрывается цветком, угли летят с лепестков
			flower(base, slam.r * 1.15, 7.5 * k, 0.95, 0.35, 0.1)
			task.delay(0.24, emberRain, g + V(0, 3 * k, 0), 14, 22)
			wave(base, slam.r * 0.5, ringS.r, 2.6 * k, 0.5, ringS.t - slam.t)
		end)
		-- пожар: горит до till, каждый тик вспыхивает
		for _, s in shapes do
			if s.burn then
				task.delay(s.t, function()
					if s.burn == 1 then
						c = c or {}
						c.fire = startFire({ rig = rig, c = slam.a, r = s.r, k = k, till = os.clock() + (s.till - s.t), heroId = heroId })
					end
					if c and c.fire then
						fireTick(c.fire, s.burn)
					end
				end)
			end
		end
	end

	local function cyclone(shapes, c, heroId, focus)
		local open = shapes[#shapes]
		local g = ground(shapes[1].a + V(0, 2, 0))
		local k = math.clamp(shapes[1].r / 8, 0.8, 2)
		if not c or not c.twister then
			-- удар без замаха (модель далеко): вихрь всё равно виден
			c = c or {}
			c.twister = newTwister({ c = g, r = shapes[1].r, h = shapes[1].r * 1.45, t0 = os.clock() - 0.1, spinAt = Shapes.SpinUp, openAt = open.t, rig = c.rig, heroId = heroId })
		end
		for _, s in shapes do
			if s.spin then
				task.delay(s.t, function()
					g = c.twister.c
					-- каждый удар ног виден: огненный серп срывается с вихря наружу, то выше, то ниже
					local a, high = s.spin * 2.4, (1.2 + s.spin % 3 * 1.3) * k
					Forms.blow("crescent", { core = CORE, color = CORAL, edge = CRIM, life = 0.3, at = function(q)
						local far = s.r * (0.55 + 0.45 * (1 - (1 - q) ^ 2))
						return CF(c.twister.c + V(0, high, 0)) * ANG(0, a - q * 1.3, 0) * CF(0, 0, -far) * ANG(0, 0, 0.3), V(s.r * 0.8, 1.6, s.r * 0.55)
					end })
					sparks(g + V(math.cos(a) * s.r * 0.7, high, math.sin(a) * s.r * 0.7), 6, 18, 0.3)
					if s.spin % 2 == 0 then
						Fx.heroSound(heroId, "h2", g, 0.95 + s.spin * 0.03)
						Fx.addShake(0.12, g)
					end
					if s.spin % 3 == 0 then
						hotRocks(g + V(0, high, 0), 2, 22, 0.6)
					end
				end)
			end
		end
		task.delay(open.t, function()
			-- жгут лопнул: по земле раскручивается огненная спираль, над ней цветок
			g = c.twister.c
			local base = lie(g, 1.5)
			Forms.glint(g + V(0, 3 * k, 0), open.r * 1.7, WHITE, 0.14)
			for i, l in { { "whirl1", CRIM, 1.25 }, { "whirl1", CORAL, 1.1 }, { "whirl2", CORE, 0.9 } } do
				if not (LOW and i == 1) then
					local h = hold(l[1], l[2])
					Forms.act(0.75, { h }, function(_, q)
						local r = open.r * l[3] * (0.15 + 0.85 * Forms.over(math.min(1, q * 2.2)))
						Forms.put(h, CF(base.p + V(0, 0.35 + i * 0.12, 0)) * ANG(0, -i - 5 * (1 - (1 - q) ^ 3), 0), V(r, 4 * k * (1 - ss(0.4, 1, q)), r))
					end)
				end
			end
			flower(base, open.r * 0.8, 9 * k, 0.95, -1.6, 0.05)
			wave(base, open.r * 0.35, open.r * 1.05, 2.8 * k, 0.5, 0.1)
			picBoom(g, open.r * 0.6, k)
			Forms.cracks(g, 8, open.r * 0.7, 2, SCORCH, GOLD)
			task.delay(0.15, emberRain, g + V(0, 4 * k, 0), 22, 26)
			hotRocks(g + V(0, 1, 0), 8, 30, 0.8 * k)
			sparks(g + V(0, 1.5, 0), 30, 34, 0.45)
			kit.light(g + V(0, 3, 0), GOLD, 50 * k, 6, 0.6)
			feel(g, 1.1, 0.08, focus)
			Fx.heroSound(heroId, "f2", g)
		end)
	end

	-- СОЛНЦЕ В ПОЛЁТЕ. n: 1 белое, 2 рваное алое, 3 огромное с короной и дугами
	local LOOK = {
		{ ball = WHITE, skin = CORE, rays = "corona2", ray = CORE, ray2 = GOLD, size = 2.4, fur = 0.75 },
		{ ball = CRIM, skin = CORAL, rays = "corona1", ray = CRIM, ray2 = CORAL, size = 3.4, fur = 1.15 },
		{ ball = GOLD, skin = CORAL, rays = "corona1", ray = CORAL, ray2 = CORE, size = 0, fur = 1.05 },
	}
	local function launch(n, from, to, dur, size, bend, r0, onHit)
		local L = LOOK[n]
		local list = { hold("ball1", L.ball), hold("plasma1", L.skin), hold(L.rays, L.ray), hold("corona2", L.ray2), hold("cone1", L.ray), not LOW and hold("cone2", L.ray2) or nil }
		Forms.act(dur + 0.03, list, function(t)
			local k = math.min(1, t / dur)
			local e = k * k * (0.4 + 0.6 * k)
			local pos = from:Lerp(to, e) + bend * math.sin(k * math.pi)
			local dir = (to - pos).Magnitude > 0.1 and (to - pos).Unit or V(0, -1, 0)
			local r = r0 and r0 + (size - r0) * ss(0, 0.5, k) or size * (0.5 + 0.5 * math.min(1, k * 5))
			local face = CFrame.lookAt(pos, camPos(), UP)
			Forms.put(list[1], CF(pos) * ANG(t * 3, t * 2, 0), V(r, r, r) * 2)
			Forms.put(list[2], CF(pos) * ANG(0.4, t * 5, 0.3), V(r, r, r) * 2.06)
			Forms.put(list[3], face * CF(0, 0, 0.2) * ANG(0, 0, t * 5), V(r * L.fur, r * L.fur, r * 0.4))
			Forms.put(list[4], face * CF(0, 0, 0.35) * ANG(0, 0, -t * 7), V(r * L.fur, r * L.fur, r * 0.4) * 1.08)
			-- хвост пламени позади
			local tail = kit.look(pos, dir)
			for i = 5, 6 do
				if list[i] then
					Forms.put(list[i], tail * CF(0, 0, -r * 0.9) * ANG(0, 0, t * (i == 5 and 9 or -13)), V(r * 1.15, r * 1.15, r * (2 + 3 * k)))
				end
			end
			if k >= 1 then
				onHit()
				return true
			end
		end)
	end

	local function suns(shapes, c, heroId, focus)
		local rig = c and c.rig
		for i = 1, 3 do
			local s = shapes[i]
			task.delay(s.go, function()
				local from = s.src
				if alive(rig) then
					from = footOf(rig, i == 3 and "L" or "R") or from
				end
				local k = math.clamp(s.r / 5, 0.8, 2.4)
				local r0
				if i == 3 and c and c.dark and c.dark.p then
					-- чёрный диск вспыхнул и рухнул
					from, r0 = c.dark.p, c.dark.r
					Forms.glint(from, r0 * 3, WHITE, 0.14)
				end
				sparks(from, 14, 22, 0.4)
				if focus then
					Cine.punch(i == 3 and 5 or 2.5)
				end
				kit.light(from, GOLD, 24 * k, 4, 0.3)
				Fx.heroSound(heroId, "k3", from, i == 3 and 0.85 or 1 + i * 0.05)
				local g = ground(s.a)
				local side = (s.a - from):Cross(UP)
				side = side.Magnitude > 0.1 and side.Unit or Vector3.xAxis
				local size = i == 3 and s.r * 0.6 or LOOK[i].size * k * 0.5
				launch(i, from, g + V(0, size * 0.4, 0), s.t - s.go, size, side * (i == 1 and 2 or i == 2 and -2.5 or 0) + V(0, i == 3 and 0 or 1.2, 0), r0, function()
					local R = s.r
					local base = lie(g, 2)
					picBoom(g, R * (i == 3 and 1 or 0.7), k)
					sparks(g + V(0, 1.5, 0), i == 3 and 44 or 26, 34, 0.5)
					Fx.chunks(g + V(0, 1, 0), ROCK, LOW and 3 or i == 3 and 12 or 7, 40, SLATE, k)
					Forms.stay("cloud2", g + V(0, 0.04, 0), ANG(0, i, 0), V(R * 1.5, 0.12, R * 1.5), hex("5A3B2A"), i == 3 and 3 or 2.2)
					if i == 1 then
						-- белое: острый укол света, тонкое кольцо, иглы лучей
						Forms.glint(g + V(0, 1.5, 0), R * 3.4, WHITE, 0.2)
						shafts(base, 9, R * 0.75, 9 * k)
						Forms.blow("surge", { core = WHITE, color = CORE, life = 0.36, at = function(q)
							local r = R * (0.3 + 0.95 * (1 - (1 - q) ^ 2.6))
							return CF(base.p + V(0, 0.2, 0)), V(r, 1.3 * k, r)
						end })
						blaze(base, R * 0.25, R * 0.5, 4.5 * k, 0.45, 0.05)
					elseif i == 2 then
						-- алое: рваные языки во все стороны, ошмётки
						blaze(base, R * 0.4, R * 0.95, 6 * k, 0.6, 0, true)
						blaze(base, R * 0.2, R * 0.5, 7.5 * k, 0.5, 0.06)
						wave(base, R * 0.4, R * 1.15, 2 * k, 0.42, 0.08)
						hotRocks(g + V(0, 1, 0), 9, 36, 1 * k)
						Forms.cracks(g, 7, R * 0.9, 2.2, SCORCH, CORAL)
					else
						-- огромное: солнце сплющилось о землю, корона легла лучами, вокруг встали дуги пламени
						local orb = { hold("ball1", WHITE), hold("corona1", GOLD), hold("corona1", CORAL), not LOW and hold("corona2", CRIM) or nil }
						Forms.act(0.62, orb, function(_, q)
							local w = R * (0.75 + 0.5 * Forms.over(math.min(1, q * 3))) * (1 - ss(0.35, 0.75, q))
							Forms.put(orb[1], CF(base.p), V(w * 1.7, w * 1.1, w * 1.7) + Vector3.one * 0.05)
							local lay = CF(base.p + V(0, 0.4, 0)) * ANG(math.pi / 2, 0, 0)
							for j = 2, 4 do
								if orb[j] then
									local r = R * (0.45 + (0.32 + j * 0.06) * Forms.over(math.min(1, q * 2)))
									Forms.put(orb[j], lay * ANG(0, 0, j * 0.4 + q * (j == 3 and -0.6 or 0.6)), V(r, r, 5 * k * (1 - ss(0.4, 1, q)) + 0.05))
								end
							end
						end)
						for j = 1, LOW and 3 or 6 do
							local a = j / (LOW and 3 or 6) * TAU + 0.3
							local arc = { hold("prom1", j % 2 == 0 and CORAL or GOLD), not LOW and hold("prom1", WHITE) or nil }
							local tall = R * rng:NextNumber(0.9, 1.4)
							Forms.act(0.75, arc, function(_, q)
								local out = R * (0.5 + 0.45 * q)
								local at = CF(base.p) * ANG(0, a, 0) * CF(0, 0, -out) * ANG(-0.35 - 0.5 * q, math.pi / 2 * (j % 2), 0)
								local up = tall * Forms.over(math.min(1, q * 2.4)) * (1 - ss(0.5, 1, q)) + 0.05
								Forms.put(arc[1], at, V(R * 0.75, up, R * 0.75 * (1 - q * 0.6)))
								if arc[2] then
									Forms.put(arc[2], at, V(R * 0.7, up * 0.93, R * 0.9 * (1 - q * 0.6)))
								end
							end, 0.08 + j * 0.02)
						end
						blaze(base, R * 0.5, R * 0.95, 8 * k, 0.8, 0.1)
						wave(base, R * 0.6, R * 1.7, 3.4 * k, 0.6, 0.12)
						Forms.cracks(g, 11, R * 1.2, 3, SCORCH, GOLD)
						shafts(base, 9, R * 0.8, 14 * k, 0.04)
						hotRocks(g + V(0, 1, 0), 14, 40 * math.sqrt(k), 1.1 * k)
						task.delay(0.2, emberRain, g + V(0, 4, 0), 24, 28)
						Forms.glint(g + V(0, 2, 0), R * 3, WHITE, 0.16)
						Fx.heroSound(heroId, "x3", g)
					end
					kit.light(g + V(0, 4, 0), i == 3 and GOLD or CORAL, (i == 3 and 70 or 45) * k, i == 3 and 7 or 5, i == 3 and 0.8 or 0.55)
					feel(g, i == 3 and 1.2 or 0.75, i == 3 and 0.1 or 0.05, focus)
					if i < 3 then
						Fx.heroSound(heroId, "h3", g, 1 + i * 0.06)
					end
				end)
			end)
		end
		-- кольцо углей вокруг третьего догорает на земле
		local ember = shapes[4]
		if ember then
			task.delay(ember.t, function()
				local g = ground(ember.a)
				local n = LOW and 5 or 12
				for j = 1, n do
					local a = j / n * TAU
					local at = ground(g + V(math.cos(a), 0, math.sin(a)) * (ember.r + ember.inner) / 2)
					local t = tongue(at, 3.4 * rng:NextNumber(0.7, 1.1), 1, 1.1, { grow = 0.08, rich = j % 2 == 0 })
					Drop.add({ pos = at, life = 1.1, move = function(dy)
						t.pos += V(0, dy, 0)
					end })
				end
			end)
		end
	end

	-- focus: свой удар или удар босса по нам
	function Bonfire.burst(shapes, kind, heroId, focus)
		local c = casts[shapes]
		casts[shapes] = nil
		if kind == "bonfire" then
			bonfire(shapes, c, heroId, focus)
		elseif kind == "cyclone" then
			cyclone(shapes, c, heroId, focus)
		else
			suns(shapes, c, heroId, focus)
		end
	end

	function Bonfire.step(dt)
		gustT += dt
		stepFollowers()
		stepFlames(dt)
		stepFires(dt)
		stepTwisters(dt)
		stepMarks(dt)
		-- замах без удара: чистим через 6 секунд
		for shapes, c in casts do
			if os.clock() - c.t0 > 6 then
				casts[shapes] = nil
				for _, tr in c.trails or {} do
					dropTrail(tr)
				end
			end
		end
	end

	-- сколько огня сейчас горит (для тестов)
	function Bonfire.count()
		return #fires, #twisters, #flames, Forms.busy()
	end

	return Bonfire
end
