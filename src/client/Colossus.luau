-- MORTHUL, THE PALE COLOSSUS (мировой босс мира 2): рисунок его скиллов, фаз, выхода и смерти. Скиллы и урон считает server/Colossus, позы в shared/Giant.
-- Правило силы: вес и песок. Удар ногой поднимает белую стену песка, луч изо рта красный с белой серединой и чёрными разрядами, кулак оставляет яму.
-- Те же входы, что у client/Crimson: begin, enter, warn, cast, phase, shield, fallen, halt, step, stop, sky, live, FallLen. Main.client зовёт их через Fx.Bosses.
-- buried(get, rigOf, t): кулак вбил игрока в песок.
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance = require(Shared.Balance)

return function(Fx, part, kit)
	local Colossus = {}
	local Light, Cine, Forms, T = Fx.Light, Fx.Cine, Fx.Forms, Fx.Crimson.tools
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local rng = Random.new()
	local LOW = kit.QUALITY < 1
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local BALL, CYL = Enum.PartType.Ball, Enum.PartType.Cylinder
	local WHITE, INK, SAND = Color3.new(1, 1, 1), hex("0C0609"), hex("D9D6E4")
	local DUST, DUST2 = hex("DAD6E2"), hex("8F8A9E")
	local HIDE, UP = CF(0, 1e4, 0), V(0, 1, 0)
	local PI, TAU = math.pi, math.pi * 2
	local sin, cos, min, max, clamp = math.sin, math.cos, math.min, math.max, math.clamp
	local ss, over = Forms.ss, Forms.over
	local DEF = Balance.WBById.colossus
	local SK = {}
	for _, s in Balance.ColossusSkills do
		SK[s.id] = s
	end
	local PALS = {}
	for i, c in DEF.colors do
		local glow, core = hex(c[1]), hex(c[2])
		PALS[i] = { glow = glow, core = core, deep = glow:Lerp(INK, 0.66), night = glow:Lerp(hex("06040A"), 0.9) }
	end
	local S -- бой: d (dungeon из Main), m (босс), phase, rage
	local P, clock = PALS[1], 0

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	local function when(t, fn)
		local s = S
		Forms.act(1e9, {}, function(now)
			if now >= t then
				if S == s then
					fn()
				end
				return true
			end
		end)
	end
	local function flat(v)
		return V(v.X, 0, v.Z)
	end
	local function eye()
		local c = workspace.CurrentCamera
		return c and c.CFrame.Position or V(0, 0, 0)
	end
	local function sound(key, pos, pitch)
		Fx.heroSound("Morthul", key, pos, pitch)
	end
	local function dead(m)
		return m.rig.dead or m.rig.dieT ~= nil
	end
	local function point(m, name, at)
		return m.rig:beastPoint(name, at) or m.pos + V(0, 60, 0)
	end
	-- место перед раскрытой пастью
	local function mouth(m)
		return point(m, "head", V(0, 0.02, -0.95))
	end
	local function hole(m)
		return point(m, "waist", V(0, 1.35, -0.3))
	end
	local function ground(p)
		return V(p.X, S and S.d.center.Y or p.Y, p.Z)
	end
	local function feel(pos, k)
		Fx.addShake(0.85 * k, pos)
		Fx.addGlow(0.4 * k, pos)
		Fx.Wasteland.gust(k * 0.7)
		local n = T.near(pos, 120)
		if n > 0.2 then
			Cine.punch(4.5 * k * n)
		end
	end
	-- шар и труба из обычной детали: живут, пока их ведёт Forms.act
	local function solid(shape, color, life, tr)
		local p = part(Vector3.one, HIDE, color, tr or 0, shape, NEON)
		p.CastShadow = false
		Debris:AddItem(p, life + 0.5)
		return p
	end
	local function tube(p, a, b, w)
		local d = b - a
		p.Size = V(max(0.1, d.Magnitude), max(0.05, w), max(0.05, w))
		p.CFrame = CFrame.lookAt((a + b) / 2, b, math.abs(d.Unit.Y) > 0.97 and V(1, 0, 0) or UP) * ANG(0, PI / 2, 0)
	end

	-- пыль кольцом от точки
	local function dust(pos, r, n, k)
		n = LOW and math.ceil(n * 0.4) or n
		for i = 1, n do
			local a = i / n * TAU + rng:NextNumber(-0.2, 0.2)
			local d = V(cos(a), 0, sin(a))
			Forms.puff(pos + d * r * rng:NextNumber(0.5, 0.9) + V(0, 2, 0), d * r * rng:NextNumber(1.4, 2.4) * k, r * rng:NextNumber(0.45, 0.75), SAND:Lerp(DUST2, rng:NextNumber(0, 0.4)), { life = rng:NextNumber(0.9, 1.5), up = 5, drag = 3 })
		end
		kit.puff(pos + V(0, 3, 0), 14 * k, { texture = kit.PUFF, color = DUST, color2 = DUST2, size = r * 0.4, size2 = r * 0.9, tr = 0.45, life = 1.6, speed = r * 1.6, up = 4 })
	end
	-- СТЕНА ПЕСКА едет кольцом от r0 до r1
	local function wall(pos, r0, r1, tall, life, wait)
		local turn = rng:NextNumber(0, 6)
		Forms.blow("surge", { core = WHITE, color = SAND, edge = DUST2, edgeTr = 0, life = life, cut = { 0.55, 0.8 }, wait = wait, at = function(k)
			local r = r0 + (r1 - r0) * (1 - (1 - min(1, k * 1.2)) ^ 1.7)
			return CF(pos + V(0, 0.1, 0)) * ANG(0, turn + k * 0.4, 0), V(r, tall * min(1, k * 7) * (1 - 0.4 * k), r)
		end })
		Light.ripple(CF(pos + V(0, 1, 0)), r0, r1, 1.8, P.glow, life, { wait = wait })
	end
	-- УДАР ВЕСОМ: яма, песок стеной, глыбы, плиты дыбом. k: сила
	local function slam(pos, r, k, o)
		o = o or {}
		local stone, mat = kit.stuff(pos)
		Forms.stay("crater1", pos + V(0, 0.1, 0), ANG(0, rng:NextNumber(0, 6), 0), V(r * 1.05, r * 0.5, r * 1.05), stone:Lerp(INK, 0.22), o.stay or 3.2, { mat = mat, grow = 0.08 })
		Forms.cracks(pos, LOW and 7 or 12, r * 2.1, 2.6, INK, P.glow)
		-- песок взлетает короной, внутри красный свет
		Forms.blow("crown", { core = P.core, color = SAND, edge = DUST2, edgeTr = 0, life = 0.62, at = function(q)
			local g = over(min(1, q * 3.2))
			return CF(pos), V(r * (0.6 + 0.4 * g + 0.4 * q), r * 1.15 * (o.tall or 1) * g, r * (0.6 + 0.4 * g + 0.4 * q))
		end })
		Light.ripple(CF(pos + V(0, 1, 0)), r * 0.4, r * 2, 2.4 * k, P.core, 0.42)
		Light.flare(pos + V(0, 4, 0), r * 3 * k, P.glow, 0.24)
		kit.light(pos + V(0, 6, 0), P.glow, r * 5, 4 * k, 0.45)
		T.rocks(pos, r * 0.8, math.floor(16 * k), 46 + 16 * k, 2.4 + 1.2 * k)
		local n = LOW and 6 or 13
		for i = 1, n do
			local a = i / n * TAU + rng:NextNumber(-0.15, 0.15)
			T.slab(pos + V(cos(a), 0, sin(a)) * r * rng:NextNumber(0.9, 1.1), ANG(0, -a, 0), r * rng:NextNumber(0.35, 0.55), -rng:NextNumber(0.6, 1), rng:NextNumber(1.5, 2.3), 0)
		end
		dust(pos, r, 12, k)
		feel(pos, k)
	end
	-- откуда упадёт: тёмное пятно и кольцо сжимаются к точке удара
	local function doom(pos, r, tele)
		local h, g = Light.hoop("solid", { bright = 1.7 }), Light.hoop("solid", { bright = 1.3 })
		local shade = solid(CYL, INK, tele, 0.75)
		shade.Material = SMOOTH
		Forms.act(tele, { h, g }, function(t, k)
			Light.putHoop(h, CF(pos + V(0, 0.8, 0)), r * (2.3 - 1.3 * k), 0.9 * min(1, k * 4), P.glow, 0.1)
			Light.putHoop(g, CF(pos + V(0, 0.8, 0)), r * (3.1 - 2.1 * k * k), 0.5 * min(1, k * 4), P.core, 0.35)
			local s = r * 2 * (0.35 + 0.6 * k)
			shade.Size, shade.CFrame = V(0.2, s, s), CF(pos + V(0, 0.22, 0)) * ANG(0, 0, PI / 2)
			shade.Transparency = 0.8 - 0.35 * k
			if k >= 1 then
				shade:Destroy()
			end
		end)
	end

	---------------------------------------------------------------------------
	-- СКИЛЛЫ. shapes: зоны, tele: через сколько секунд удар, o: см. server/Colossus
	local CAST = {}

	local function kick(m, spot, r, tele, o, k)
		m.rig:perform("stomp", tele, nil, nil, o.side)
		doom(spot, r, tele)
		sound("lift", m.pos)
		-- с поднятой полы сыплется песок
		for i = 1, LOW and 2 or 6 do
			when(tele * (0.25 + 0.1 * i), function()
				if not dead(m) then
					kit.puff(point(m, (o.side or 1) > 0 and "footR" or "footL", V(0, 0.1, -0.3)), 5, { texture = kit.PUFF, color = DUST, color2 = DUST2, size = 3, size2 = 7, tr = 0.4, life = 1, speed = 6, up = -24 })
				end
			end)
		end
		when(tele - 0.02, function()
			sound("stomp", spot)
			slam(spot, r, k)
		end)
	end
	function CAST.stomp(m, shapes, tele, o)
		local s = shapes[1]
		if o.wave then
			when(tele - SK.stomp.lag, function()
				wall(s.a, s.inner * 0.8, s.r, 13, SK.stomp.lag + 0.25)
			end)
			return
		end
		Cine.hold(5, tele)
		kick(m, s.a, s.r, tele, o, 1.35)
	end
	function CAST.march(m, shapes, tele, o)
		kick(m, shapes[1].a, shapes[1].r, tele, o, 1.05)
	end
	function CAST.fault(m, shapes, tele, o)
		m.rig:perform("quake", tele)
		sound("raise", m.pos)
		Cine.night(0.25, tele, P.night)
		doom(o.at, 13, tele)
		when(tele - 0.02, function()
			sound("stomp", o.at, 0.9)
			sound("break", o.at)
			slam(o.at, 13, 1.1)
			for i, s in shapes do
				T.fissure(s.a, s.b, s.r * 0.8, { run = 0.22, life = 1.5, thin = #shapes > 5, tall = 1.5, open = i == (#shapes + 1) / 2 })
				-- вдоль трещины встаёт песок
				local d = (s.b - s.a)
				for q = 1, LOW and 2 or 5 do
					when(0.05 + 0.04 * q, function()
						Forms.puff(s.a + d * (q - 0.5) / (LOW and 2 or 5), V(0, 24, 0), rng:NextNumber(10, 15), SAND, { life = 1.1, up = 6 })
					end)
				end
			end
		end)
	end
	function CAST.rings(m, shapes, tele, o)
		if o.act then
			m.rig:perform("quake", tele)
			sound("raise", m.pos)
			doom(o.at, 14, tele)
			when(tele - 0.02, function()
				sound("stomp", o.at)
				slam(o.at, 14, 1.15)
			end)
			when(tele + 0.3, function()
				if not dead(m) then
					m.rig:perform("stomp", SK.rings.lag - 0.3, nil, nil, -1)
				end
			end)
		else
			when(tele - 0.02, function()
				sound("stomp", o.at, 1.1)
				slam(o.at, 9, 0.8, { stay = 1.6 })
			end)
		end
		-- в полосе кольца пол взрывается вверх
		when(tele - 0.04, function()
			for i, s in shapes do
				local a, b = s.inner or 6, s.r
				wall(o.at, a, b, 15, 0.7, 0.03 * i)
				local n = LOW and 5 or math.floor(8 + b / 6)
				for q = 1, n do
					local g = q / n * TAU + i
					local e = V(cos(g), 0, sin(g))
					T.slab(o.at + e * (a + b) / 2, ANG(0, -g, 0), rng:NextNumber(6, 10), -rng:NextNumber(0.5, 0.9), rng:NextNumber(0.8, 1.2), 0.03 * i)
				end
			end
		end)
	end

	-- СИЛА В ПАСТИ: шар растёт, в него бегут нити света и чёрные разряды, по песку к нему тянется ветер
	local function gather(m, size, life)
		local core, shell, dark = solid(BALL, P.core, life), solid(BALL, P.glow, life, 0.45), solid(BALL, INK, life, 0.35)
		dark.Material = SMOOTH
		local glow, star, long = Light.board("glow", { bright = 1.6, z = 3 }), Light.board("star", { bright = 1.8, z = 4 }), Light.board("glow", { bright = 1.8, z = 4 })
		local n, list, seeds = LOW and 5 or 14, { glow, star, long }, {}
		for i = 1, n do
			list[3 + i] = Light.line("glow", { bright = 1.6 })
			seeds[i] = { d = rng:NextUnitVector(), t = i / n }
		end
		Forms.act(life, list, function(t, k)
			if dead(m) then
				core:Destroy(); shell:Destroy(); dark:Destroy()
				return true
			end
			local p, q = mouth(m), 0.12 + 0.88 * k ^ 1.5
			local s = size * q * (1 + 0.06 * sin(t * 40))
			core.Size, core.CFrame = Vector3.one * s, CF(p)
			shell.Size, shell.CFrame = Vector3.one * s * 1.32, CF(p)
			dark.Size, dark.CFrame = Vector3.one * s * 1.5 * (1 - 0.3 * (t * 2.2 % 1)), CF(p)
			dark.Transparency = 0.55 + 0.45 * (t * 2.2 % 1)
			Light.show(glow, p, size * (1 + 3 * q), P.glow, 0.3)
			Light.show(star, p, size * 3.4 * k * k, P.core, 0.05, t * 1.3)
			Light.show(long, p, size * 0.5 * k, P.core, 0.2, 0, 14)
			for i, e in seeds do
				local u = (t * 1.6 + e.t) % 1
				local far = size * 4.5 * (1 - u)
				Light.put(list[3 + i], p + e.d * far, p + e.d * (far + size * 1.5 * sin(u * PI)), 0.4, size * 0.16, i % 3 == 0 and P.core or P.glow, 0.1, 0.8)
			end
			if k >= 1 then
				core:Destroy(); shell:Destroy(); dark:Destroy()
			end
		end)
		for i = 1, LOW and 4 or 12 do
			when(life * (0.2 + 0.75 * i / (LOW and 4 or 12)), function()
				if not dead(m) then
					local p, d = mouth(m), rng:NextUnitVector()
					T.zap(p + d * size * 0.7, p + (d + rng:NextUnitVector() * 0.6).Unit * size * rng:NextNumber(1.8, 3), 2 + size * 0.1, 0.2)
				end
			end)
		end
	end
	-- ЛУЧ из пасти в точку aim(t). w: толщина у земли, thin: во сколько раз уже у пасти
	local function ray(m, w, life, aim, o)
		o = o or {}
		local white, red, veil = solid(CYL, WHITE:Lerp(P.core, 0.3), life), solid(CYL, P.glow, life, 0.55), solid(CYL, P.glow, life, 0.8)
		local halo, spot, tip = Light.line("glow", { bright = 1.6 }), Light.board("glow", { bright = 1.6, z = 4 }), Light.board("star", { bright = 1.8, z = 6 })
		local all = { white, red, veil }
		-- чёрные ленты вьются вокруг луча
		local list, bands = { halo, spot, tip }, LOW and 2 or 5
		for i = 1, bands do
			list[3 + i] = Light.line("solid", { bright = 1, le = 0, z = 2 })
		end
		local arcIn = 0
		Forms.act(life, list, function(t, k, dt)
			if dead(m) then
				for _, p in all do
					p:Destroy()
				end
				return true
			end
			local a, b = mouth(m), aim(t)
			local q = over(min(1, t / 0.12)) * (1 - ss(0.82, 1, k)) * (1 + 0.07 * sin(t * 57))
			m.rig.gaze = b
			tube(white, a, b, w * 0.56 * q)
			tube(red, a, b, w * 0.8 * q)
			tube(veil, a, b, w * 1.1 * q * (1 + 0.08 * sin(t * 31)))
			Light.put(halo, a, b, w * 2.4 * q, w * 3 * q, P.glow, 0.45, 0.45)
			Light.show(spot, a, w * 3.4 * q, P.glow, 0.25)
			Light.show(tip, a, w * 4 * q, P.core, 0, t * 2)
			local d = b - a
			local right = d:Cross(UP)
			right = right.Magnitude > 0.1 and right.Unit or V(1, 0, 0)
			local up = right:Cross(d.Unit)
			for i = 1, bands do
				local g = t * 17 + i / bands * TAU
				local u0 = (t * 3 + i / bands) % 1
				local u1 = min(1, u0 + 0.22)
				local function at(u)
					local e = g + u * 14
					return a + d * u + (right * cos(e) + up * sin(e)) * w * 0.52 * q
				end
				Light.put(list[3 + i], at(u0), at(u1), w * 0.12 * q, w * 0.05 * q, INK, 0, 0.3, at(u0 + 0.075), at(u0 + 0.15))
			end
			arcIn -= dt
			if arcIn <= 0 then
				arcIn = LOW and 0.16 or 0.06
				local p = a + d * rng:NextNumber(0.05, 0.9)
				T.zap(p, p + (rng:NextUnitVector() * 2 + d.Unit).Unit * w * rng:NextNumber(1, 1.8), 1.6 + w * 0.08, 0.16)
			end
			if o.hit then
				o.hit(t, b, dt)
			end
			if k >= 1 then
				for _, p in all do
					p:Destroy()
				end
			end
		end)
	end
	-- RED ZERO и LAST ZERO: накопил, выстрелил, полоса на земле горит, пока идёт луч
	local function zero(m, shapes, tele, o, id)
		local s, big = shapes[1], id == "abyss"
		local size, w = big and 15 or 9, big and 30 or 15
		local d = s.b - s.a
		local len, dir = d.Magnitude, d.Unit
		local a, b = ground(s.a - dir * s.r * 0.6), ground(s.b)
		m.lock = { till = os.clock() + tele + o.hold + 0.3, face = dir } -- уже прицелился
		m.rig.gaze = a + dir * 30
		m.rig:perform("cero", tele, nil, tele + o.hold + 0.25)
		sound(big and "abyssload" or "load", mouth(m))
		Cine.night(big and 0.62 or 0.42, tele + o.hold, P.night)
		Cine.hold(big and 12 or 7, tele + o.hold * 0.5)
		gather(m, size, tele)
		-- по песку к нему бежит свет вдоль всей полосы: видно, куда ударит
		for i = -1, 1, 2 do
			local side = V(-dir.Z, 0, dir.X) * i * s.r
			local line = Light.line("solid", { bright = 1.6 })
			Forms.act(tele, { line }, function(t, k)
				local from = a + side + V(0, 0.8, 0)
				Light.put(line, from, from + dir * len * min(1, k * 2.4), 0.5 + 0.7 * k, 0.5 + 0.7 * k, P.glow, 0.15 + 0.15 * sin(t * (14 + 26 * k)))
			end)
		end
		when(tele - 0.12, function()
			-- вдох: всё стихло, белая вспышка
			Light.flare(mouth(m), size * 9, P.core, 0.3)
			Cine.dim(0.4, 0.14, INK)
		end)
		when(tele - 0.03, function()
			if dead(m) then
				return
			end
			local run, hold = big and 0.34 or 0.24, o.hold
			sound(big and "abyss" or "cero", a)
			feel(a + dir * 20, big and 1.7 or 1.3)
			Light.ripple(function()
				return CFrame.lookAt(mouth(m), a) * ANG(PI / 2, 0, 0)
			end, size, size * 7, 3, P.core, 0.4)
			-- полоса: полукруглый вал света лежит на земле, за ним встаёт огонь
			local bar, hot = solid(CYL, P.glow, hold, 0.6), solid(CYL, WHITE:Lerp(P.core, 0.4), hold, 0.05)
			local floor = Light.line("glow", { bright = 1.6 })
			Forms.act(hold, { floor }, function(t, k)
				local far = a + dir * len * min(1, t / run)
				local q = over(min(1, t / 0.14)) * (1 - ss(0.8, 1, k)) * (1 + 0.05 * sin(t * 43))
				tube(bar, a, far, s.r * 2 * q)
				tube(hot, a, far, s.r * 1.15 * q)
				Light.put(floor, a + UP * 2, far + UP * 2, s.r * 5 * q, s.r * 4 * q, P.glow, 0.45, 0.6)
				if k >= 1 then
					bar:Destroy()
					hot:Destroy()
				end
			end)
			local next_ = 0
			ray(m, w, hold, function(t)
				return a + dir * len * (0.12 + 0.88 * min(1, t / run)) + UP * 3
			end, { hit = function(t, at)
				if t >= next_ and t < hold - 0.15 then
					next_ = t + (LOW and 0.2 or 0.1)
					local u = t < run and t / run or rng:NextNumber()
					local p = a + dir * len * u
					T.boom(p + V(-dir.Z, 0, dir.X) * rng:NextNumber(-0.6, 0.6) * s.r, s.r * rng:NextNumber(0.9, 1.3), big and 1 or 0.8, { rocks = LOW and 2 or 5, tall = 1.5 })
					Fx.addShake(0.3, eye())
				end
			end })
			-- края полосы: песок отбрасывает в обе стороны
			local n = LOW and 5 or big and 14 or 11
			for i = 1, n do
				when(run * i / n, function()
					local p = a + dir * len * (i - 0.5) / n
					for q = -1, 1, 2 do
						local side = V(-dir.Z, 0, dir.X) * q
						Forms.puff(p + side * s.r, side * 40 + UP * 16, rng:NextNumber(11, 16), SAND:Lerp(P.glow, 0.12), { life = 1.2, up = 6 })
						T.slab(p + side * s.r * 1.05, CFrame.lookAt(Vector3.zero, dir), rng:NextNumber(6, 10), q * rng:NextNumber(0.5, 0.9), hold + 0.9, 0)
					end
				end)
			end
		end)
		-- след: чёрная выжженная полоса с жаром внутри
		when(tele + o.hold * 0.8, function()
			sound("burn", a)
			T.fissure(a, b, s.r * 0.55, { run = 0.05, life = 2.2, thin = true, flat = true })
			kit.puff(a + dir * len * 0.3 + UP * 5, 16, { texture = kit.PUFF, color = hex("5A3A44"), color2 = INK, size = 12, size2 = 26, tr = 0.5, life = 2, speed = 18, up = 14 })
		end)
	end
	function CAST.cero(m, shapes, tele, o)
		zero(m, shapes, tele, o, "cero")
	end
	function CAST.abyss(m, shapes, tele, o)
		zero(m, shapes, tele, o, "abyss")
	end
	-- BURNING HORIZON: луч ползёт по дуге, за ним остаётся горящая черта, потом она рвётся
	function CAST.sweep(m, shapes, tele, o)
		local spots, draw = o.spots, o.draw
		local n = #spots
		local long = (n - 1) * o.step
		m.lock = { till = os.clock() + tele, face = flat(spots[(n + 1) // 2] - m.pos).Unit }
		m.rig.gaze = spots[1]
		m.rig:perform("sweep", draw, nil, tele)
		sound("load", mouth(m), 1.2)
		Cine.night(0.35, tele, P.night)
		gather(m, 6, draw)
		local function along(t)
			local u = clamp(t / long, 0, 1) * (n - 1)
			local i = min(n - 1, math.floor(u) + 1)
			return spots[i]:Lerp(spots[i + 1], u - (i - 1))
		end
		when(draw, function()
			sound("cero", spots[1], 1.35)
			local seen = 0
			ray(m, 7, long + 0.1, function(t)
				return ground(along(t))
			end, { hit = function(t, at)
				Fx.addShake(0.12, at)
				local i = min(n - 1, math.floor(clamp(t / long, 0, 0.999) * (n - 1)) + 1)
				while seen < i do
					seen += 1
					local a, b = spots[seen], spots[seen + 1]
					T.fissure(a, b, 4.5, { run = 0.03, life = tele - draw - seen * o.step + 0.9, thin = true, flat = true })
					T.embers(a + UP * 2, 6, 24, 0.9, 1.2)
				end
			end })
		end)
		when(tele - 0.02, function()
			sound("blast", spots[(n + 1) // 2])
			for i, s in shapes do
				local p = (s.a + s.b) / 2
				if i % 2 == 1 or not LOW then
					T.boom(p, s.r * 1.25, 1.1, { rocks = LOW and 1 or 3, tall = 1.9, spikes = i % 3 == 0 and 2 or 0 })
				end
			end
			feel(spots[(n + 1) // 2], 1.2)
		end)
	end
	-- RED HAIL: пасть к небу, шары летят дугой
	function CAST.hail(m, shapes, tele, o)
		if o.act then
			m.rig:perform("hail", 0.35, nil, tele + SK.hail.n * SK.hail.step - 0.5)
			sound("load", mouth(m), 1.6)
			Cine.night(0.25, tele + 1.6, P.night)
		end
		local spot = shapes[1].a
		local wait = max(0.05, tele - 1.05)
		when(wait, function()
			if dead(m) then
				return
			end
			local a, fly = mouth(m), tele - wait
			local top = (a + spot) / 2 + UP * 74
			sound("spit", a)
			Light.flare(a, 26, P.core, 0.2)
			local ball, shell = solid(BALL, P.core, fly), solid(BALL, P.glow, fly, 0.4)
			local glow, tail = Light.board("glow", { bright = 1.6, z = 2 }), Light.line("glow", { bright = 1.6 })
			local function at(k)
				return a:Lerp(top, k):Lerp(top:Lerp(spot, k), k)
			end
			Forms.act(fly, { glow, tail }, function(t, k)
				local u = k ^ 1.35
				local p = at(u)
				local s = 5.2 * min(1, k * 6)
				ball.Size, ball.CFrame = Vector3.one * s, CF(p)
				shell.Size, shell.CFrame = Vector3.one * s * 1.4, CF(p)
				Light.show(glow, p, s * 3.6, P.glow, 0.35)
				Light.put(tail, at(max(0, u - 0.16)), p, 0.5, s * 1.3, P.glow, 0.9, 0.2)
				if k >= 1 then
					ball:Destroy()
					shell:Destroy()
				end
			end)
		end)
		when(tele - 0.02, function()
			sound("pop", spot)
			T.boom(spot, shapes[1].r * 1.3, 0.85, { rocks = 4, tall = 1.4, spikes = LOW and 0 or 2 })
			Forms.cracks(spot, 6, 9, 1.6, INK, P.glow)
			dust(spot, 6, 4, 0.6)
		end)
	end
	-- COFFIN NAIL: кулак с неба. Яма, песок до небес, по земле бежит стена
	function CAST.crush(m, shapes, tele, o)
		local s = shapes[1]
		if o.wave then
			when(tele - SK.crush.lag, function()
				wall(s.a, s.inner * 0.8, s.r, 11, SK.crush.lag + 0.25)
			end)
			return
		end
		m.rig:perform("crush", tele)
		sound("fist", m.pos)
		Cine.night(0.5, tele + 0.2, P.night)
		Cine.hold(7, tele)
		doom(s.a, s.r, tele)
		-- пятно света под кулаком: сюда нельзя
		local cone = Light.line("glow", { bright = 1.2 })
		Forms.act(tele, { cone }, function(_, k)
			if dead(m) then
				return true
			end
			Light.put(cone, point(m, "fistR", V(0, -0.6, 0)), s.a, 8, s.r * 2, P.glow, 0.8 - 0.3 * k, 0.55)
		end)
		when(tele * 0.5, function()
			if not dead(m) then
				Light.flare(function()
					return not dead(m) and point(m, "fistR", V(0, -0.5, 0)) or nil
				end, 60, P.core, 0.4)
				for i = 1, LOW and 3 or 8 do
					when(tele * 0.05 * i, function()
						local c = point(m, "fistR", V(0, -0.5, 0))
						T.zap(c, c + rng:NextUnitVector() * rng:NextNumber(10, 18), 2.6, 0.2)
					end)
				end
			end
		end)
		when(tele - 0.02, function()
			sound("crush", s.a)
			slam(s.a, s.r * 1.15, 1.75, { tall = 1.7, stay = 5 })
			T.pillar(s.a, 16, 110, 0.55)
			for i = 1, 2 do
				Light.ripple(CF(s.a + V(0, 8 * i, 0)), 6, 34 + 12 * i, 2.2, i == 1 and P.core or P.glow, 0.55, { wait = 0.06 * i })
			end
		end)
	end

	-- игрока вбило в песок по пояс: рядом холмик, песок сыплется. get() -> корень, rigOf() -> модель
	-- mine: это мой герой, звёзды над ним уже рисует Curses
	function Colossus.buried(get, rigOf, t, mine)
		if not S then
			return
		end
		local root = get()
		if not root then
			return
		end
		local pos = ground(root.Position)
		local rig = rigOf()
		if rig then
			rig:show("dizzy", t)
		end
		local stone, mat = kit.stuff(pos)
		local n = LOW and 5 or 9
		for i = 1, n do
			local a = i / n * TAU
			T.slab(pos + V(cos(a), 0, sin(a)) * 3.6, ANG(0, -a, 0), rng:NextNumber(2.6, 3.8), -rng:NextNumber(0.7, 1), t, 0)
		end
		if not mine then
			local hoop, stars = Light.hoop("solid", { bright = 1.5 }), {}
			local list = { hoop }
			for i = 1, 3 do
				stars[i] = Light.board("star", { bright = 1.8, z = 1 })
				list[1 + i] = stars[i]
			end
			Forms.act(t, list, function(now, k)
				local r = get()
				if not S or not r then
					return true
				end
				local on = min(1, now * 6) * (1 - ss(0.9, 1, k))
				local cf = CF(r.Position + V(0, 2.4, 0)) * ANG(0.16 * sin(now * 3), 0, 0.16 * cos(now * 3))
				Light.putHoop(hoop, cf, 1.8 * on, 0.16, hex("FFC83D"), 0.15)
				for i, h in stars do
					local a = now * 5 + i * TAU / 3
					Light.show(h, cf * V(cos(a) * 1.8, 0.1, sin(a) * 1.8), 1.7 * on, hex("FFC83D"), 0.05, now * 3 + i)
				end
			end)
		end
		Forms.stay("crater1", pos + V(0, 0.15, 0), ANG(0, rng:NextNumber(0, 6), 0), V(5.4, 3.4, 5.4), stone:Lerp(INK, 0.15), t + 0.4, { mat = mat, grow = 0.05 })
		Forms.act(t, {}, function(now)
			local r = rigOf()
			if not S or not r then
				return true
			end
			-- провалился сразу, под конец рывком выбирается
			r.sunk = 1.7 * ss(0, 0.07, now) * (1 - ss(t - 0.35, t - 0.05, now))
			if now >= t - 0.05 then
				r.sunk = nil
				return true
			end
		end)
		when(t - 0.3, function()
			local p = get()
			if p then
				dust(ground(p.Position), 5, 6, 0.7)
				T.rocks(ground(p.Position), 3, 6, 22, 1)
			end
		end)
	end

	function Colossus.warn(kind, shapes, tele, o)
		if S then
			local id = string.sub(kind, 6)
			-- полоса луча горит, пока он идёт; черта Burning Horizon видна сразу
			if S.m then
				S.m.zone = Fx.warn(shapes, tele)
			else
				Fx.warn(shapes, tele)
			end
			return id
		end
	end
	function Colossus.cast(m, kind, shapes, tele, o)
		if not S then
			return
		end
		local id = string.sub(kind, 6)
		if kind == "meteor" then
			-- в ярости с неба сыплются красные капли
			local p = shapes[1].a
			when(max(0, tele - 0.3), function()
				T.strike(p, 6, 0.4)
			end)
			when(tele, function()
				sound("pop", p)
				T.boom(p, shapes[1].r * 1.2, 0.8, { rocks = 3, spikes = 2 })
			end)
		elseif CAST[id] then
			CAST[id](m, shapes, tele, o or {})
		end
	end
	Colossus.skills = CAST
	-- оглушить его пока нечем: воли живут в мире 1. Если что-то всё же сорвёт удар, он просто сгорбится
	function Colossus.halt(m, time)
		if S then
			Cine.night(0, 0)
			m.rig:daze(time)
		end
	end
	function Colossus.shield() end

	---------------------------------------------------------------------------
	-- ФАЗЫ
	local function paint(m)
		Fx.Crimson.tint(P)
		if m and not m.rig.dead then
			m.rig:setCracks(P.glow)
		end
		S.d.colors, S.d.bossColor = { P.glow, P.core }, P.glow
		Fx.Wasteland.mood(Fx.Wasteland.MOODS[S.clear and 5 or S.rage and 4 or S.phase])
	end
	local function roar(m, k)
		local g = ground(m.pos)
		sound("roar", m.pos)
		wall(g, 14, 62 * k, 20, 0.9)
		dust(g, 26, 14, 1.2)
		for i = 0, 3 do
			Light.ripple(function()
				return CF(mouth(m)) * CFrame.lookAt(Vector3.zero, m.face) * ANG(PI / 2 + 0.25, 0, 0)
			end, 5, (46 + 22 * i) * k, 3, i % 2 == 0 and P.core or P.glow, 0.7, { wait = 0.11 * i })
		end
		Light.flare(function()
			return hole(m)
		end, 90 * k, P.glow, 0.5)
		T.pillar(g, 26 * k, 190, 0.8)
		for i = 1, LOW and 2 or 5 do
			local a = i / 5 * TAU + 0.4
			T.strike(g + V(cos(a), 0, sin(a)) * rng:NextNumber(30, 48), rng:NextNumber(5, 8), 0.5, { wait = 0.08 * i })
		end
		feel(g, 1.5)
	end
	function Colossus.phase(phase, rage, silent)
		if not S then
			return
		end
		local up = phase > S.phase
		S.phase, S.rage = phase, rage
		if Colossus.onSky then
			Colossus.onSky()
		end
		local m, new = S.m, PALS[rage and 4 or phase]
		if silent or not m or dead(m) or not (up or rage) then
			P = new
			return paint(m)
		end
		P = new
		if not up then
			paint(m)
			return roar(m, 1)
		end
		local w = DEF.guard * 0.5
		m.rig:perform("phase", w)
		sound("kneel", m.pos)
		Cine.night(0.5, w + 0.3, P.night)
		local g = ground(m.pos)
		-- свет со всей площади втягивает дыра в животе
		local n = LOW and 6 or 18
		local list, seeds = {}, {}
		for i = 1, n do
			list[i] = Light.line("glow", { bright = 1.6 })
			seeds[i] = { a = i * 2.4, r = rng:NextNumber(40, 80), t = rng:NextNumber(0, 0.4), h = rng:NextNumber(4, 60) }
		end
		Forms.act(w, list, function(_, k)
			if dead(m) then
				return true
			end
			local c = hole(m)
			for i, q in seeds do
				local u = clamp((k - q.t) / 0.6, 0, 1) ^ 2
				local from = g + V(cos(q.a) * q.r, q.h, sin(q.a) * q.r)
				Light.put(list[i], from:Lerp(c, u), from:Lerp(c, min(1, u + 0.14)), 0.6, 3 * sin(u * PI), i % 3 == 0 and P.core or P.glow, 0.5, 0.05)
			end
		end)
		Forms.cracks(g, 11, 46, 2.4, INK, P.glow)
		when(w, function()
			if not dead(m) then
				paint(m)
				roar(m, 1.25)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- СЦЕНЫ. W(x, y, z): вправо, вверх, вперёд от него
	local function stage(m, face)
		local g, f = ground(m.pos), flat(face or m.face)
		f = f.Magnitude > 0.1 and f.Unit or V(0, 0, 1)
		local right = UP:Cross(f)
		return g, function(x, y, z)
			return g + right * x + UP * y + f * z
		end, f
	end
	local function reel(W, o)
		o.W, o.colors = W, { P.glow, P.core }
		return Fx.Intro.reel(o)
	end
	-- ВЫХОД: песок дрожит, из него рвётся рука, ладонь бьёт по земле, он поднимается во весь рост и ревёт
	local SLAP = 2.4
	Colossus.EnterLen = DEF.intro - 0.2
	local function arrive(m, onEnd)
		local g, W, f = stage(m, V(0, 0, 1))
		local own = S
		m.lock = { till = os.clock() + DEF.intro, face = f }
		m.rig:perform("enter", SLAP, nil, 6.6)
		sound("rumble", g)
		Cine.night(0.25, 5.4, P.night)
		-- песок воронкой ходит над ним
		local n = LOW and 5 or 12
		for i = 1, LOW and 8 or 22 do
			when(0.05 + i * (LOW and 0.27 or 0.1), function()
				local a = rng:NextNumber(0, TAU)
				local r = rng:NextNumber(4, 20)
				Forms.puff(g + V(cos(a) * r, 0.5, sin(a) * r), UP * rng:NextNumber(10, 24), rng:NextNumber(6, 12), SAND, { life = 1, up = 3 })
				Fx.addShake(0.14, g)
			end)
		end
		Forms.cracks(g, 10, 30, 4.4, INK, P.glow)
		-- рука
		local hand = W(12, 0, 5)
		when(SLAP * 0.56, function()
			sound("burst", hand)
			slam(hand, 10, 1, { stay = 4.5, tall = 1.5 })
		end)
		when(SLAP - 0.03, function()
			local p = ground(point(m, "fistR", V(0, -1.2, -0.2)))
			sound("stomp", p)
			slam(p, 13, 1.35, { stay = 4 })
		end)
		-- встаёт: с балахона льётся песок
		when(SLAP + 0.5, function()
			sound("rise", g)
			slam(g, 24, 1.3, { stay = 4, tall = 0.7 })
			for i = 1, n * 2 do
				when(i * 0.085, function()
					if dead(m) then
						return
					end
					local a = rng:NextNumber(0, TAU)
					local p = point(m, i % 2 == 0 and "chest" or "waist", V(cos(a) * 0.8, rng:NextNumber(0, 1.4), sin(a) * 0.7))
					kit.puff(p, 5, { texture = kit.PUFF, color = DUST, color2 = DUST2, size = 5, size2 = 11, tr = 0.35, life = 1.3, speed = 6, up = -38 })
					Forms.puff(g + V(cos(a) * 15, 1, sin(a) * 15), V(cos(a), 0.4, sin(a)) * 26, rng:NextNumber(9, 14), SAND, { life = 1.1, up = 3 })
					Fx.addShake(0.12, g)
				end)
			end
		end)
		when(SLAP + 3.12, function()
			if S == own and not dead(m) then
				roar(m, 1.3)
			end
		end)
		return reel(W, {
			len = Colossus.EnterLen, words = { "MORTHUL", "THE PALE COLOSSUS" }, name = { SLAP + 3.2, Colossus.EnterLen - 0.1 }, onEnd = onEnd,
			keys = {
				{ 0, 34, 7, 58, 4, 4, 2, 58 },
				{ 1.25, 28, 6, 46, 9, 8, 4, 54 },
				{ 1.9, 30, 6, 50, 11, 16, 5, 60 },
				{ 2.4, 32, 7, 58, 12, 10, 12, 62 },
				{ 2.85, 34, 8, 62, 8, 10, 6, 60 },
				{ 2.9, -26, 4, 74, 0, 26, 0, 66, cut = true },
				{ 4.7, -30, 5, 84, 0, 62, 0, 76 },
				{ 4.75, 16, 66, 46, 0, 74, 0, 58, cut = true },
				{ 5.5, 9, 70, 40, 0, 76, 0, 50 },
				{ 5.55, 14, 10, 112, 0, 54, 0, 66, cut = true },
				{ 5.8, 15, 9, 122, 0, 52, 0, 72 },
				{ 7.2, 22, 14, 128, 0, 50, 0, 68 },
			},
		})
	end
	-- СМЕРТЬ: свет рвёт его изнутри, он оседает, тянет руку к луне и уходит в песок. Остаётся маска света над ямой
	Colossus.FallLen = 7.6
	local function perish(m, onEnd)
		local mid = flat(S.d.center - m.pos)
		local g, W, f = stage(m, mid.Magnitude > 16 and mid or nil)
		local own, rig = S, m.rig
		m.face = f
		if m.lock then
			m.lock.face = f
		end
		sound("fallen", m.pos)
		local function core()
			return rig.dead and g or hole(m)
		end
		Light.flare(core, 120, P.core, 0.5)
		for i = 1, LOW and 5 or 11 do
			when(0.1 + 0.17 * i, function()
				local c, d = core(), rng:NextUnitVector()
				T.zap(c, c + d * rng:NextNumber(24, 44), 4, 0.28)
				T.embers(c, 8, 34, 1.2, 1.6)
				if i % 3 == 0 then
					Light.flare(c + d * 10, 46, P.core, 0.25)
					Fx.addShake(0.4, g)
				end
			end)
		end
		-- лучи бьют из дыры наружу и крутятся
		local rays, ang = {}, {}
		for i = 1, LOW and 4 or 9 do
			rays[i], ang[i] = Light.line("glow", { bright = 1.7 }), rng:NextUnitVector()
		end
		Forms.act(3.6, rays, function(t, k)
			if rig.dead then
				return true
			end
			local c = core()
			for i, h in rays do
				local d = (CFrame.fromAxisAngle(UP, t * 0.7 * (i % 2 == 0 and 1 or -1)) * ang[i])
				local on = ss(0.1 * i, 0.1 * i + 0.3, t) * (1 - ss(0.8, 1, k))
				Light.put(h, c, c + d * 95 * on, 2, 15 * on, P.core, 0.1, 0.95)
			end
		end)
		feel(g, 1.3)
		when(1.55, function()
			sound("kneel", g)
			slam(g, 26, 1.2, { tall = 0.5, stay = 5 })
		end)
		when(3.1, function()
			own.clear = true
			if Colossus.onSky then
				Colossus.onSky()
			end
			Fx.Wasteland.mood(Fx.Wasteland.MOODS[5])
			sound("calm", g)
		end)
		-- уходит в песок
		for i = 1, LOW and 9 or 26 do
			when(2.6 + i * (LOW and 0.5 or 0.17), function()
				local a = rng:NextNumber(0, TAU)
				local r = rng:NextNumber(9, 18)
				Forms.puff(g + V(cos(a) * r, 1, sin(a) * r), V(cos(a) * 12, 10, sin(a) * 12), rng:NextNumber(9, 15), SAND, { life = 1.3, up = 4 })
				T.embers(g + V(cos(a) * r * 0.6, rng:NextNumber(6, 40), sin(a) * r * 0.6), 4, 6, 2.2, 1.5)
				Fx.addShake(0.08, g)
			end)
		end
		when(7.0, function()
			sound("stomp", g, 0.8)
			dust(g, 22, 12, 1)
			Light.ripple(CF(g + UP), 6, 90, 2.4, hex("E9FAFF"), 1.3)
		end)
		return reel(W, {
			len = Colossus.FallLen, words = { "THE COLOSSUS SLEEPS", "MORTHUL, THE PALE COLOSSUS" }, name = { 5.0, 7.4 }, onEnd = onEnd,
			keys = {
				{ 0, 26, 40, 96, 0, 46, 0, 60 },
				{ 1.2, 20, 38, 86, 0, 44, 0, 56 },
				{ 1.25, -34, 8, 82, 0, 44, 0, 68, cut = true },
				{ 2.9, -30, 9, 76, 0, 36, 0, 64 },
				{ 2.95, 13, 34, 62, 3, 52, 0, 58, cut = true },
				{ 4.6, 8, 24, 66, 4, 46, 0, 58 },
				{ 4.65, 30, 9, 104, 0, 34, 0, 62, cut = true },
				{ 7.6, 24, 11, 96, 0, 12, 0, 58 },
			},
		})
	end
	function Colossus.enter(m, intro, onEnd)
		if not S then
			return false
		end
		S.m = m
		paint(m)
		if intro then
			return arrive(m, onEnd)
		end
		onEnd(false)
		return false
	end
	function Colossus.fallen(m, onEnd)
		if not S then
			return false
		end
		return perish(m, onEnd)
	end

	---------------------------------------------------------------------------
	-- КАЖДЫЙ КАДР: дыра дышит красным, из пасти идёт пар, у ног ползёт песок
	function Colossus.step(dt)
		if not S then
			return
		end
		clock += dt
		local m = S.m
		if m and m.rig.dead then
			S.m, m = nil, nil
		end
		if m and not dead(m) then
			if not S.lamp then
				S.lamp = part(Vector3.one * 0.2, HIDE, WHITE, 1)
				S.bulb = Instance.new("PointLight")
				S.bulb.Range, S.bulb.Parent = Fx.LAMP_FAR, S.lamp
				S.face = part(Vector3.one * 0.2, HIDE, WHITE, 1)
				S.moon = S.bulb:Clone()
				S.moon.Parent = S.face
				S.heart = Light.board("glow", { bright = 1.4, z = 1 })
				S.drift, S.breath = 0, 0
			end
			local k = S.rage and 4 or S.phase
			local c, beat = hole(m), 0.5 + 0.5 * sin(clock * (1.6 + 0.8 * k))
			S.lamp.CFrame = CF(c + m.face * 9)
			S.bulb.Color, S.bulb.Brightness = P.glow, Fx.lux(1.6 + 0.5 * k + 0.8 * beat)
			-- маску видно и посреди ночи удара
			S.face.CFrame = CF(point(m, "head", V(0, 0.5, -2.6)))
			S.moon.Color, S.moon.Brightness = WHITE:Lerp(P.core, 0.4), Fx.lux(1.5 + 1.6 * Cine.dark())
			Light.show(S.heart, c, 13 + 3 * k + 3 * beat, P.glow, 0.45)
			S.drift -= dt
			if S.drift <= 0 then
				S.drift = LOW and 0.8 or 0.3
				local a = rng:NextNumber(0, TAU)
				kit.puff(ground(m.pos) + V(cos(a) * 15, 1.5, sin(a) * 15), 3, { texture = kit.PUFF, color = DUST, color2 = DUST2, size = 5, size2 = 10, tr = 0.6, life = 1.6, speed = 7, up = 2 })
			end
			S.breath -= dt
			if S.breath <= 0 then
				S.breath = (LOW and 1.2 or 0.55) / k
				if k > 1 then
					kit.puff(mouth(m), 3 + k, { color = P.glow, color2 = P.deep, size = 2.4, life = 1.3, speed = 7, up = 8 })
					if rng:NextNumber() < 0.3 * k then
						local p, d = hole(m), rng:NextUnitVector()
						T.zap(p, p + d * rng:NextNumber(9, 14 + 3 * k), 1.4 + 0.4 * k, 0.18)
					end
				end
			end
			m.rig.gust = max(m.rig.gust or 0, 0.06 * k)
		elseif S.lamp then
			S.lamp:Destroy()
			S.face:Destroy()
			S.heart:give()
			S.lamp, S.face, S.heart = nil, nil, nil
		end
	end

	function Colossus.begin(d)
		Colossus.stop()
		P = PALS[1]
		S = { d = d, phase = 1, rage = false }
		paint(nil)
	end
	function Colossus.stop()
		local s = S
		S = nil
		if s then
			Fx.Wasteland.mood(nil)
			if s.lamp then
				s.lamp:Destroy()
				s.face:Destroy()
				s.heart:give()
			end
		end
	end
	function Colossus.colors()
		return P
	end
	-- небо арены: лунная ночь мира 2, с каждой фазой краснее
	local SKY = {
		{ clock = 0, sun = 1.2, ambient = hex("8E94B4"), haze = hex("4A4A66"), density = 0.26, thick = 3, moon = 0 },
		{ clock = 0, sun = 1.1, ambient = hex("9A86A0"), haze = hex("5C2A3A"), density = 0.32, thick = 5, moon = 0 },
		{ clock = 0, sun = 1, ambient = hex("A8808E"), haze = hex("6A1626"), density = 0.38, thick = 7, moon = 0 },
		{ clock = 0, sun = 1, ambient = hex("AC727C"), haze = hex("6E0A18"), density = 0.42, thick = 8, moon = 0 },
	}
	local CLEAR = { clock = 0, sun = 1.4, ambient = hex("A2B0CC"), haze = hex("5E7C96"), density = 0.22, thick = 2, moon = 0 }
	Colossus.SKIES = { SKY[1], SKY[2], SKY[3], SKY[4], CLEAR }
	function Colossus.sky()
		if S and S.clear then
			return CLEAR
		end
		return SKY[S and (S.rage and 4 or S.phase) or 1]
	end
	function Colossus.live()
		return S ~= nil
	end

	return Colossus
end
