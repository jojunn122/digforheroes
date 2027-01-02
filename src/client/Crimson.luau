-- MORROW, THE CRIMSON KING: рисунок его скиллов, фаз, щита, выхода и смерти. Скиллы и урон считает server/Morrow, поза в shared/Beast (Rig:act).
-- Правило силы: чёрная молния с горящим краем (thorn) и режущая волна сабли (slash). Чёрная середина, край цвета фазы, никакого призрачного огня.
-- Корабль, матросы и сабля настоящие. Фазы меняют край: алый, огненный, фиолетовый, в ярости малиновый с белым.
-- begin(d) при входе на арену, enter(m, intro, onEnd) босс вышел, cast(m, kind, shapes, tele, o) каждый dCast, halt(m, time) удар сорвала King's Will, phase, shield, fallen(m, onEnd), step каждый кадр, stop в конце. Сцены выхода и смерти и удар ярости лежат в CrimsonShow.
local Debris = game:GetService("Debris")
local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Balance, Props = require(Shared.Balance), require(Shared.Props)

return function(Fx, part, kit)
	local Crimson = {}
	local Light, Cine = Fx.Light, Fx.Cine
	-- СОРВАННЫЙ УДАР (King's Will, Crimson.halt). Всё, что рисует скилл, помнит, чьё оно: удар сорван, и рисунок гаснет сразу.
	-- casting: удар, который рисуют прямо сейчас = { dead, parts, zones, born }
	local casting
	local Forms = setmetatable({
		act = function(life, list, fn, wait)
			local own = casting
			return Fx.Forms.act(life, list, own and function(t, k, dt)
				return own.dead or fn(t, k, dt)
			end or fn, wait)
		end,
	}, { __index = Fx.Forms })
	local bare = part
	function part(...)
		local p = bare(...)
		if casting then
			table.insert(casting.parts, p)
		end
		return p
	end
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local hex = Color3.fromHex
	local rng = Random.new()
	local LOW = kit.QUALITY < 1
	local NEON, SMOOTH, FIELD = Enum.Material.Neon, Enum.Material.SmoothPlastic, Enum.Material.ForceField
	local WHITE, INK = Color3.new(1, 1, 1), hex("0C0609")
	local WOOD, GOLD, SAIL, SUN = hex("8A5A38"), hex("FFCB3A"), hex("D8202E"), hex("FFE6A8")
	local HIDE = CF(0, 1e4, 0)
	local PI, TAU = math.pi, math.pi * 2
	local sin, cos, min, max, clamp = math.sin, math.cos, math.min, math.max, math.clamp
	local ss, over = Forms.ss, Forms.over
	local DEF = Balance.WBById.morrow
	local R, PLAZA = Balance.WB.Field, Balance.WB.Plaza -- круг боя и вся площадь
	local SK = {}
	for _, s in Balance.MorrowSkills do
		SK[s.id] = s
	end

	-- краски фазы: край молнии, светлая середина, тёмный край, ночь
	local PALS = {}
	for i, c in DEF.colors do
		local glow, core = hex(c[1]), hex(c[2])
		PALS[i] = { glow = glow, core = core, deep = glow:Lerp(INK, 0.66), night = glow:Lerp(hex("08040A"), 0.9) }
	end
	local S -- бой: d (dungeon из Main), m (босс), phase, rage, и всё, что висит постоянно. press: до какого часа давит воля, kick: толчок волны
	local clock = 0
	local P = PALS[1]

	---------------------------------------------------------------------------
	-- ПОМОЩНИКИ
	local function form(name, color, mat, tr)
		local h = Forms.take(name, color, mat or NEON, tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	-- событие по часам кадров. Бой кончился или удар сорван: не случится
	local function when(t, fn)
		local s, own = S, casting
		Forms.act(1e9, {}, function(now) -- сработает и после долгого подвисания, сам убирается, как только сработал
			if now >= t then
				if S == s then
					casting = own
					fn()
					casting = nil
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
	-- поворот лицом к камере, вертикаль остаётся вертикалью
	local function toCam(pos)
		local d = flat(eye() - pos)
		return d.Magnitude > 0.1 and CFrame.lookAt(Vector3.zero, d) or CF()
	end
	local function near(pos, far)
		return clamp(1.2 - (eye() - pos).Magnitude / (far or 90), 0, 1)
	end
	local function sound(key, pos, pitch)
		Fx.heroSound("Morrow", key, pos, pitch)
	end
	local function dead(m)
		return m.rig.dead or m.rig.dieT ~= nil
	end
	local function point(m, name, at)
		return m.rig:beastPoint(name, at) or m.pos + V(0, 20, 0)
	end
	local function chest(m)
		return point(m, "torso", V(0, 0.3, -0.35))
	end
	-- место сразу за его спиной, если смотреть отсюда: вспышка там обводит короля светом, а лицо остаётся видно
	local function behind(m)
		local c = chest(m)
		return c + (c - eye()).Unit * 9 + V(0, 2, 0)
	end
	-- точка на клинке: 0 у гарды, 1 остриё
	local function blade(m, t)
		return point(m, "sword", V(0.04, -0.28 + 1.2 * t ^ 2.4, -0.7 - 4.1 * t))
	end
	-- толчок: тряска, свечение, рывок обзора. Кто далеко, тот почти не чувствует
	local function feel(pos, k)
		Fx.addShake(0.75 * k, pos)
		Fx.addGlow(0.5 * k, pos)
		Fx.Fort.gust(k * 0.7) -- знамёна и огонь крепости относит ударом
		local n = near(pos)
		if n > 0.25 then
			Cine.punch(4 * k * n)
		end
	end

	-- ЧЁРНАЯ МОЛНИЯ: чёрный осколок и горящий край. at(t, k) -> корень (вдоль +Y, лицом к -Z) и размер. o: wait, color, still (не мерцает)
	local function thorn(life, at, o)
		o = o or {}
		local list, stage, n = {}, 0, rng:NextInteger(1, 3)
		local function roll()
			for _, h in ipairs(list) do
				Forms.give(h)
			end
			n = n % 3 + 1
			list[1], list[2] = form("thorn" .. n, INK, SMOOTH), form("thornrim" .. n, o.color or P.glow)
		end
		roll()
		local every = (LOW or o.still) and 1e3 or 0.075
		Forms.act(life, list, function(t, k)
			local now = math.floor(t / every)
			if now ~= stage then
				stage = now
				roll()
			end
			local cf, s = at(t, k)
			if not cf then
				return true
			end
			-- под конец истончается, а не бледнеет
			local thin = 1 - 0.95 * ss(0.5, 1, k)
			cf *= ANG(0, stage % 2 * PI, 0)
			s = V(s.X * thin, s.Y, s.Z)
			Forms.put(list[1], cf, s)
			Forms.put(list[2], cf, s)
		end, o.wait)
	end
	-- шип из пола лицом к камере. o: wait, lean, fat
	local function spike(pos, h, life, o)
		o = o or {}
		local lean = o.lean or rng:NextNumber(-0.35, 0.35)
		h *= 0.2 + 0.8 * ss(8, 26, (eye() - pos).Magnitude) -- у самой камеры шип закрыл бы весь экран
		thorn(life, function(t, k)
			local g = over(min(1, t / 0.1)) * (1 - 0.3 * ss(0.6, 1, k))
			return CF(pos - V(0, h * 0.08, 0)) * toCam(pos) * ANG(0, 0, lean), V(h * (o.fat or 1.15), h * g, h * 0.5)
		end, o)
	end
	-- разряд из a в b, вырос за 0.05 с
	local function zap(a, b, w, life, o)
		local d = b - a
		local len = d.Magnitude
		if len < 0.5 then
			return
		end
		local up = d / len
		thorn(life, function(t, k)
			local right = up:Cross(eye() - (a + b) / 2)
			right = right.Magnitude > 0.01 and right.Unit or V(1, 0, 0)
			return CFrame.fromMatrix(a, right, up, right:Cross(up)), V(w * 3.4 * (1.15 - 0.4 * k), len * min(1, t / 0.05), w)
		end, o)
		if not LOW or w > 4 then
			local glow = Light.line("glow", { bright = 1.5 })
			Forms.act(life, { glow }, function(_, k)
				local q = w * 3 * (1 - k)
				Light.put(glow, a, b, q, q, P.glow, 0.45, 0.35)
			end, o and o.wait)
		end
	end
	-- с неба в точку
	local function strike(pos, w, life, o)
		zap(pos + V(rng:NextNumber(-14, 14), 96, rng:NextNumber(-14, 14)), pos - V(0, 1, 0), w, life, o)
	end
	-- РЕЖУЩАЯ ВОЛНА: чёрный полумесяц летит в -Z, передний край горит зубцами. at(t, k) -> место и размер
	local function slash(life, at, o)
		o = o or {}
		local list = { form("slash1", INK, SMOOTH), form("slashrim1", P.glow) }
		if not LOW then
			list[3] = form("crescent3", P.core)
		end
		Forms.act(life, list, function(t, k)
			local cf, s = at(t, k)
			if not cf then
				return true
			end
			local thin = 1 - 0.96 * ss(0.62, 1, k)
			Forms.put(list[1], cf, V(s.X, s.Y * thin, s.Z))
			Forms.put(list[2], cf, V(s.X, s.Y * thin, s.Z))
			if list[3] then
				Forms.put(list[3], cf * CF(0, 0, -s.Z * 0.03), V(s.X * 1.02, s.Y * 0.5 * thin, s.Z * 1.02))
			end
		end, o.wait)
	end
	local function embers(pos, n, speed, life, size)
		kit.puff(pos, n, { color = P.core, color2 = P.glow, size = size or 1.1, life = life or 1.1, speed = speed, up = 9 })
	end
	-- камни пола летят вверх и отскакивают
	local function rocks(pos, r, n, power, size)
		local color, mat = kit.stuff(pos)
		for i = 1, LOW and math.ceil(n * 0.4) or n do
			local a = i * 2.4 + rng:NextNumber(0, 0.8)
			local d = V(cos(a), 0, sin(a))
			local from, go = pos + d * r * rng:NextNumber(0.4, 1) + V(0, 0.6, 0), d * power * rng:NextNumber(0.25, 0.6)
			-- летел бы прямо в камеру: отскакивает в другую сторону, иначе закрывает весь бой
			local see = flat(eye() - from)
			if see.Magnitude < 60 and see.Magnitude > 0.1 and d:Dot(see.Unit) > 0.55 then
				go = -go
			end
			Forms.fling("cobble" .. i % 3 + 1, from, go + V(0, power * rng:NextNumber(0.6, 1.1), 0), (size or 2) * rng:NextNumber(0.6, 1.4), color:Lerp(INK, rng:NextNumber(0, 0.25)), { mat = mat, g = 95, floor = pos.Y + 0.4, life = rng:NextNumber(0.9, 1.4) })
		end
	end
	-- плита пола встала дыбом и легла обратно
	local function slab(pos, rot, size, tilt, life, wait)
		local color, mat = kit.stuff(pos)
		local h = form("flag" .. rng:NextInteger(1, 3), color:Lerp(INK, 0.12), mat)
		Forms.act(life, { h }, function(t, k)
			local up = over(min(1, t / 0.13)) * (1 - ss(0.62, 1, k))
			Forms.put(h, CF(pos + V(0, size * (0.3 * up - 0.06), 0)) * rot * ANG(0, 0, tilt * up), V(size, size * 0.9, size * 1.15))
		end, wait)
	end
	-- ВЗРЫВ: корона с чёрным нутром, шипы молний веером, кольцо. k: сила. o: tall, rocks, spikes
	local function boom(pos, r, k, o)
		o = o or {}
		local turn = ANG(0, rng:NextNumber(0, 6), 0)
		Forms.blow("crown", { core = P.core, color = P.glow, edge = INK, edgeTr = 0, life = 0.42 + 0.12 * k, at = function(q)
			local g = over(min(1, q * 3))
			return CF(pos) * turn, V(r * 1.05 * (0.5 + 0.5 * g + 0.3 * q), r * 0.8 * (o.tall or 1) * g, r * 1.05 * (0.5 + 0.5 * g + 0.3 * q))
		end })
		Light.ripple(CF(pos + V(0, 0.7, 0)), r * 0.3, r * 1.3, 1 * k, P.glow, 0.4)
		kit.light(pos + V(0, 4, 0), P.glow, r * 4, 4 * k, 0.4)
		if o.rocks then
			rocks(pos, r * 0.6, o.rocks, 34 + 14 * k, 1.2 + 0.6 * k)
		end
		local n = o.spikes or 0
		n = LOW and math.ceil(n * 0.4) or n
		for i = 1, n do
			local u = n > 1 and (i - 1) / (n - 1) * 2 - 1 or 0
			local side = toCam(pos).RightVector
			spike(pos + side * u * r * 0.55, r * rng:NextNumber(1.2, 1.7) * (o.tall or 1), 0.3 + 0.14 * k + rng:NextNumber(0, 0.12), { lean = -u * 0.75 + rng:NextNumber(-0.12, 0.12), wait = 0.012 * i })
		end
		feel(pos, 0.45 * k)
	end
	-- СТОЛБ СВЕТА
	local function pillar(pos, w, h, life, wait)
		local a, b = Light.line("glow", { bright = 1.8 }), Light.line("solid", { bright = 2.2, z = 1 })
		Forms.act(life, { a, b }, function(_, k)
			local q = 1 - ss(0.35, 1, k)
			local top = pos + V(0, h * min(1, k * 7), 0)
			Light.put(a, pos - V(0, h * 0.12, 0), top, w * 2.6 * q, w * 1.7 * q, P.glow, 0.25, 0.9)
			Light.put(b, pos, top, w * 0.4 * q, w * 0.1 * q, P.core, 0.1, 0.9)
		end, wait)
	end
	-- ЧЁРНАЯ ВОЛНА по полу: кольцо едет от r0 до r1, верхний край горит
	local function wave(pos, r0, r1, tall, life, o)
		o = o or {}
		local turn = rng:NextNumber(0, 6)
		Forms.blow("surge", { core = P.glow, color = INK, edge = P.glow, edgeTr = 0, life = life, cut = { 0.5, 0.78 }, wait = o.wait, at = function(k)
			local r = r0 + (r1 - r0) * (1 - (1 - min(1, k * 1.25)) ^ 2)
			return CF(pos + V(0, 0.1, 0)) * ANG(0, turn + k * 0.5, 0), V(r, tall * min(1, k * 8), r)
		end })
		Light.ripple(CF(pos + V(0, 0.9, 0)), r0, r1, 1.6, P.glow, life, { wait = o.wait })
	end
	-- РАЗЛОМ от a до b: рваная чёрная щель, внутри цвет фазы, по краям встают плиты, из щели бьют шипы.
	-- o: run (за сколько добежит), life, thin (без плит, реже), tall, flat (без шипов), open (шипы только по бокам), color (чем горит)
	local function fissure(a, b, w, o)
		local d = flat(b - a)
		local len = d.Magnitude
		if len < 2 then
			return
		end
		d = d.Unit
		-- без Mesh API каждый шип собран из брусков: трещин берём меньше
		local side, step = V(-d.Z, 0, d.X), (LOW and 17 or Forms.solid("thorn1") and 8.5 or 11.5) * (o.thin and 1.45 or 1)
		local n = max(1, math.floor(len / step + 0.5))
		local p0, life, base = a, o.life or 1.3, CFrame.lookAt(Vector3.zero, d)
		for i = 1, n do
			local p1 = a + d * (len * i / n) + side * (i < n and w * rng:NextNumber(-0.3, 0.3) or 0)
			local e, wait = p1 - p0, (o.run or 0.3) * (i - 1) / n
			local rot, long = CFrame.lookAt(Vector3.zero, e), e.Magnitude * 1.35
			-- та же молния, только лежит на полу: чёрная щель с горящим рваным краем
			local lie = CF(p0 + V(0, 0.35 + 0.05 * (i % 2), 0)) * rot * ANG(-PI / 2, 0, 0)
			local fat = w * rng:NextNumber(2.4, 3.1) * (1 - 0.3 * i / n)
			thorn(life, function(t)
				return lie, V(fat, long * min(1, t / 0.08), 2)
			end, { wait = wait, still = true, color = o.color })
			if not (LOW or o.thin) then
				for s = -1, 1, 2 do
					if rng:NextNumber() < 0.75 then
						slab((p0 + p1) / 2 + side * s * w * rng:NextNumber(0.5, 0.75), base * ANG(0, rng:NextNumber(-0.4, 0.4), 0), w * rng:NextNumber(0.55, 0.85), s * rng:NextNumber(0.4, 0.8), life * rng:NextNumber(0.7, 0.95), wait)
					end
				end
			end
			if o.open then
				-- удар идёт прямо на игрока: шипы встают по бокам и клонятся наружу, а середина чистая, и короля видно
				local s = i % 2 * 2 - 1
				local p = p0 + e * rng:NextNumber(0.3, 0.7) + side * s * w * rng:NextNumber(0.95, 1.25)
				spike(p, w * rng:NextNumber(0.9, 1.4) * (o.tall or 1), rng:NextNumber(0.35, 0.6), { wait = wait + 0.02, lean = -0.6 * side:Dot(toCam(p).RightVector) * s })
			elseif not o.flat then
				spike(p0 + e * rng:NextNumber(0.3, 0.7), w * rng:NextNumber(1.2, 2.1) * (o.tall or 1), rng:NextNumber(0.35, 0.6), { wait = wait + 0.02 })
			end
			p0 = p1
		end
	end
	-- СЛЕД САБЛИ: чёрная лента с горящим краем от гарды до острия
	local function trail(m, from, to)
		when(from, function()
			if dead(m) or not m.rig.frames.sword then
				return
			end
			local s = m.rig.scale
			local p = part(Vector3.one * 0.2, m.rig.frames.sword, WHITE, 1)
			kit.trail(p, V(0, -0.3, -1.3) * s, V(0, 0.8, -4.7) * s, INK, P.deep, 0.24, 0.1)
			kit.trail(p, V(0, 0.45, -4.1) * s, V(0, 0.95, -4.95) * s, P.core, P.glow, 0.2, 0)
			Debris:AddItem(p, to - from + 1)
			Forms.act(to - from, {}, function()
				if dead(m) then
					return true
				end
				p.CFrame = m.rig.frames.sword
			end)
		end)
	end
	-- СИЛА КОПИТСЯ: пятно света растёт, к нему стягиваются нити и чёрные разряды. at: место каждый кадр
	local function charge(m, at, size, life)
		for i = 1, LOW and 3 or 9 do
			local d, late = rng:NextUnitVector(), life * (i - 0.5) / (LOW and 3 or 9)
			thorn(0.2, function(t, k)
				if dead(m) then
					return
				end
				local p, up = at(), -d
				local right = up:Cross(eye() - p)
				right = right.Magnitude > 0.01 and right.Unit or V(1, 0, 0)
				local long = size * (0.7 + 0.8 * late / life)
				return CFrame.fromMatrix(p + d * long * (1.25 - 0.5 * k), right, up, right:Cross(up)), V(long * 0.9, long, 1)
			end, { wait = late })
		end
		local glow, star = Light.board("glow", { bright = 1.5, z = 2 }), Light.board("star", { bright = 1.6, z = 2.5 })
		local list = { glow, star }
		local n = LOW and 3 or 7
		local seeds = {}
		for i = 1, n do
			list[i + 2] = Light.line("glow", { bright = 1.5 })
			seeds[i] = { d = rng:NextUnitVector(), t = i / n }
		end
		Forms.act(life, list, function(t, k)
			if dead(m) then
				return true
			end
			local p, q = at(), k * k
			Light.show(glow, p, size * (0.5 + 1.1 * q) * (1 + 0.08 * sin(t * 30)), P.glow, 0.35)
			Light.show(star, p, size * 1.3 * q, P.core, 0.1, t * 1.5)
			for i, s in seeds do
				local u = (t * 1.5 + s.t) % 1
				local far = size * 2.2 * (1 - u)
				Light.put(list[i + 2], p + s.d * far, p + s.d * (far + size * 0.7 * sin(u * PI)), 0.2, size * 0.09, P.core, 0.1, 0.8)
			end
		end)
	end

	-- ГАЛЕОН. L: длина, life, at(t) -> место воды под серединой (нос к -Z) и видимость 0..1. o.dry: идёт не по воде, пены нет.
	-- Настоящий корабль: резной нос, пушки в портах, корма в окнах, ванты и паруса с короной (tools/model/map_king.py). Модели крепости ещё не собраны
	-- или Mesh API выключен: силуэт попроще из форм
	local SHIP = 124 -- такой длины сама модель
	local function ship(L, life, at, o)
		local own, list, k = S, {}, L / SHIP
		local big = Props.models.kingship1 ~= nil and Props.models.kingsail1 ~= nil
		local hull, sail, wake, trim
		if big then
			local function take(name)
				local m = Props.models[name]
				local p = m.part:Clone()
				p.Name, p.Size, p.CFrame, p.CastShadow, p.Parent = name, m.size * k, HIDE, name ~= "kingwake1", Fx.folder
				if casting then
					table.insert(casting.parts, p)
				end
				Debris:AddItem(p, life + 1)
				local q = { p, CF(m.at * k), m.size * k }
				table.insert(list, q)
				return q
			end
			hull, sail = take("kingship1"), take("kingsail1")
			wake = not (o and o.dry) and take("kingwake1") or nil
		else
			hull, trim, sail = form("galleon1", WOOD, SMOOTH), form("galtrim1", GOLD, SMOOTH), form("galsail1", SAIL, SMOOTH)
		end
		local lamps = {}
		for i = 1, big and not LOW and 3 or 1 do
			lamps[i] = Light.board("glow", { bright = 1.4, z = 2 })
		end
		local held = big and {} or { hull, trim, sail }
		for _, h in lamps do
			table.insert(held, h)
		end
		Forms.act(life, held, function(t, q)
			if S ~= own then
				for _, p in list do
					p[1]:Destroy()
				end
				return true
			end
			local cf, see = at(t)
			local blow = 1 + 0.1 * sin(t * 5)
			if big then
				local e = cf:PointToObjectSpace(eye()) / k -- камера внутри корабля: видно сквозь него
				local inside = max(math.abs(e.X) - 17, math.abs(e.Z) - 62, e.Y - 60)
				local far = 0.25 + 0.75 * ss(-2, 10, inside)
				for _, p in list do
					p[1].CFrame, p[1].Transparency = cf * p[2], 1 - see * far
				end
				sail[1].Size = sail[3] * V(1, 1, 1 + 0.02 * sin(t * 5)) -- паруса дышат
				if wake then
					wake[1].Size = wake[3] * V(1 + 0.06 * sin(t * 6), 1 + 0.4 * sin(t * 9), 1)
					wake[1].Transparency = 1 - 0.85 * see
				end
			else
				local s = V(L, L, L)
				Forms.put(hull, cf, s)
				Forms.put(trim, cf, s)
				Forms.put(sail, cf, V(L, L, L * blow))
				for _, h in ipairs({ hull, trim, sail }) do
					Forms.fade(h, 1 - see)
				end
			end
			for i, h in lamps do
				Light.show(h, cf * (big and V(({ 0, 8.4, -8.4 })[i], i == 1 and 47 or 43, 56) * k or V(0, L * 0.34, L * 0.52)), L * (i == 1 and 0.2 or 0.12) * see, SUN, 0.3)
			end
			if q >= 1 then
				for _, p in list do
					p[1]:Destroy()
				end
			end
		end)
	end

	-- те же приёмы для других мировых боссов (client/Colossus). tint: их краски вместо красок Morrow, begin вернёт его собственные
	Crimson.tools = { form = form, zap = zap, strike = strike, thorn = thorn, spike = spike, boom = boom, wave = wave, pillar = pillar, fissure = fissure, rocks = rocks, slab = slab, embers = embers, toCam = toCam, near = near }
	function Crimson.tint(pal)
		P = pal
	end

	---------------------------------------------------------------------------
	-- СКИЛЛЫ. shapes: зоны, tele: через сколько секунд удар, o: см. server/Morrow
	local CAST = {}

	-- сабля наливается силой: на острие копится свет, по клинку бегут разряды
	local function load(m, size, life)
		-- мир на миг темнеет, вокруг короля пляшут разряды: замах видно, даже когда сабля за спиной
		Cine.night(0.3, life, P.night)
		local g = V(m.pos.X, S.d.center.Y, m.pos.Z)
		local n = LOW and 4 or 11
		for i = 1, n do
			local wait = life * (0.15 + 0.8 * i / n)
			when(wait, function()
				if dead(m) then
					return
				end
				local c = V(m.pos.X, m.pos.Y, m.pos.Z) + V(0, rng:NextNumber(8, 36), 0)
				local side = toCam(c).RightVector * (i % 2 == 0 and 1 or -1)
				local from = c + side * rng:NextNumber(5, 8)
				zap(from, from + side * rng:NextNumber(8, 11 + 6 * i / n) + V(0, rng:NextNumber(-7, 9), 0), 1.7 + 1.4 * i / n, 0.2)
				if i % 2 == 0 then
					local a = rng:NextNumber(0, TAU)
					spike(g + V(cos(a), 0, sin(a)) * rng:NextNumber(8, 13), rng:NextNumber(5, 9 + 5 * i / n), 0.26)
				end
			end)
		end
		charge(m, function()
			return blade(m, 0.8)
		end, size, life)
	end
	-- режущая волна по линии a -> b за run секунд. o: tilt (наклон, PI/2 стоит ребром), size, wait, y
	local function wavecut(a, b, run, o)
		local rot = CFrame.lookAt(Vector3.zero, flat(b - a)) * ANG(0, 0, o.tilt or PI / 2)
		local size = o.size
		slash(run + 0.14, function(t)
			local q = min(1, t / run)
			local s = size * (0.75 + 0.35 * sin(min(1, q * 1.2) * PI * 0.5))
			return CF(a:Lerp(b, q) + V(0, o.y or 4, 0)) * rot, V(s, size * 0.42, s)
		end, { wait = o.wait })
	end

	-- King's Cleave: рубанул в палубу, по каждой линии стоймя летит чёрная волна и рвёт пол
	function CAST.cleave(m, shapes, tele, o)
		m.rig:perform("cleave", tele)
		sound("w1", m.pos)
		load(m, 15, tele * 0.94)
		trail(m, tele * 0.7, tele + 0.3)
		when(tele - 0.03, function()
			sound("s1", m.pos)
			for i, sh in shapes do
				local d = flat(sh.b - sh.a).Unit
				local a, run = sh.a + d * 9, 0.34
				fissure(a, sh.b, sh.r, { run = run, life = 1.5 })
				wavecut(a, sh.b, run, { size = 21, y = 5 })
				if i == 1 then
					local hit = shapes[1].a + flat(shapes[math.ceil(#shapes / 2)].b - shapes[1].a).Unit * 13
					boom(hit, 13, 1.3, { rocks = 12, tall = 1.2, spikes = 7 })
					Light.flare(hit + V(0, 3, 0), 34, P.glow, 0.3)
				end
			end
			feel(m.pos, 1)
		end)
	end

	-- Returning Crescent: взмахнул вбок, режущий диск улетает плашмя и возвращается другой дорогой
	function CAST.crescent(m, shapes, tele, o)
		if o.back == true then
			m.backPath = shapes -- вторая дорога приходит следом, её читает уже летящее лезвие
			return
		end
		local back = o.back
		m.rig:perform("crescent", tele)
		sound("w2", m.pos)
		m.backPath = nil
		load(m, 13, tele * 0.92)
		trail(m, tele * 0.75, tele + 0.35)
		local a, b = shapes[1].a, shapes[1].b
		local UP = V(0, 5, 0)
		-- два полумесяца спина к спине: вместе вращающийся диск
		local list = { form("slash1", INK, SMOOTH), form("slashrim1", P.glow), form("slash1", INK, SMOOTH), form("slashrim1", P.glow), Light.board("glow", { bright = 1.6, z = 1 }), Light.hoop("solid", { bright = 1.3 }) }
		local own, spin, done = S, 0, {}
		local thrown, turnAt, home = tele - 0.2, tele + back - 0.26, tele + back + 0.2
		Forms.act(home + 0.3, list, function(t, _, dt)
			if S ~= own or dead(m) then
				return true
			end
			if t < thrown then
				return
			end
			local path, p = m.backPath, nil
			if t < turnAt or not path then
				p = (a + UP):Lerp(b + UP, clamp((t - thrown) / 0.34, 0, 1))
			else
				local k = min(1, (t - turnAt) / (home - turnAt))
				local q = path[1].b
				p = (k < 0.5 and b:Lerp(q, k * 2) or q:Lerp(path[2].b, k * 2 - 1)) + UP
			end
			spin += dt * 24
			local see = ss(thrown, thrown + 0.08, t) * (1 - ss(home, home + 0.28, t))
			local s = 13 * see
			for i = 0, 1 do
				local cf = CF(p) * ANG(0.1, -spin + i * PI, 0) * CF(0, 0, -s * 0.12)
				Forms.put(list[1 + i * 2], cf, V(s, 5 * see, s))
				Forms.put(list[2 + i * 2], cf, V(s, 5 * see, s))
			end
			Light.show(list[5], p, 26 * see, P.glow, 0.5)
			Light.putHoop(list[6], CF(p) * ANG(0.1, 0, 0), 13.5 * see, 0.25 * see, P.glow, 0.3)
			Fx.keepGlow(0.35 * see, p)
			done.zap = (done.zap or 0) - dt
			if done.zap <= 0 and see > 0.5 then
				done.zap = LOW and 0.12 or 0.05
				local g = rng:NextNumber(0, TAU)
				zap(p, p + V(cos(g) * 13, -5, sin(g) * 13), 1.6, 0.16)
			end
			if not done.go then
				done.go = true
				sound("s2", p)
				fissure(a + (b - a).Unit * 8, b, shapes[1].r, { run = 0.3, life = 1.1, thin = true, tall = 0.9 })
				feel(a, 0.5)
			end
			if t > tele + 0.12 and not done.far then
				done.far = true
				boom(b, 9, 0.8, { rocks = 5, spikes = 4 })
			end
			if path and t > turnAt and not done.back then
				done.back = true
				sound("s2", p, 0.85)
				fissure(path[1].a, path[1].b, path[1].r, { run = 0.22, life = 1.1, thin = true, tall = 0.9 })
				local x, y = path[2].a, path[2].b
				when(0.2, function()
					fissure(x, y, 7, { run = 0.24, life = 1.1, thin = true, tall = 0.9 })
				end)
			end
		end)
	end

	-- одна чёрная молния в круг: сперва искрит, потом бьёт с неба
	local function bolt(sh, tele, k)
		local g = sh.a
		for i = 1, LOW and 1 or 3 do
			spike(g + V(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1)) * sh.r * 0.5, rng:NextNumber(3, 5), 0.2, { wait = tele * (0.35 + 0.18 * i) })
		end
		local seen = Light.line("glow", { bright = 1.4 })
		Forms.act(tele, { seen }, function(_, q)
			local w = sh.r * 0.5 * ss(0.4, 1, q)
			Light.put(seen, g - V(0, 3, 0), g + V(0, 70, 0), w, w * 0.4, P.glow, 0.6, 1)
		end)
		when(tele - 0.03, function()
			strike(g, 5.5 * k, 0.36)
			if not LOW then
				strike(g + V(rng:NextNumber(-2, 2), 0, rng:NextNumber(-2, 2)), 2.4 * k, 0.26, { wait = 0.06 })
			end
			boom(g, sh.r * 1.1, 0.7 * k, { rocks = 4, spikes = 5 })
			Light.flare(g + V(0, 3, 0), 22 * k, P.core, 0.2)
			Forms.cracks(g, 5, sh.r * 1.3, 1.1, INK, P.glow)
		end)
	end
	-- Black Thunder: сабля к небу, оттуда бьют чёрные молнии. В ярости бьют и сами по себе
	function CAST.thunder(m, shapes, tele, o)
		if o.act then
			m.rig:perform("raise", tele)
			sound("w3", m.pos)
			load(m, 14, tele)
			when(tele * 0.9, function()
				if not dead(m) then
					local tip = blade(m, 1)
					zap(tip, tip + V(rng:NextNumber(-10, 10), 90, rng:NextNumber(-10, 10)), 5, 0.45)
					Light.flare(tip, 40, P.glow, 0.3)
				end
			end)
		end
		for _, sh in shapes do
			bolt(sh, tele, 1)
			when(tele, function()
				sound("h3", sh.a, rng:NextNumber(0.9, 1.15))
			end)
		end
	end

	-- Deck Cutter: взмах у самой земли, по полосам лезвия режут палубу, плиты встают вдоль разреза
	function CAST.rows(m, shapes, tele, o)
		if o.act then
			m.rig:perform("rows", tele)
			sound("w4", m.pos)
			load(m, 12, tele * 0.92)
			trail(m, tele * 0.75, tele + 0.35)
		end
		for q, sh in shapes do
			local a, b = sh.a, sh.b
			if q % 2 == (o.again and 0 or 1) then
				a, b = b, a
			end
			local line = Light.line("solid", { bright = 1.6, z = 0.3 })
			Forms.act(tele + 0.2, { line }, function(t)
				local k = t / tele
				Light.put(line, a + V(0, 0.8, 0), b + V(0, 0.8, 0), 0.3 + 1.1 * k * k, nil, P.glow, 0.75 - 0.5 * k)
			end)
			when(tele - 0.12, function()
				wavecut(a, b, 0.24, { size = 15, y = 3 })
				fissure(a, b, sh.r, { run = 0.24, life = 1.1, thin = true, tall = 1.4 })
			end)
		end
		when(tele, function()
			sound("s4", m.pos, o.again and 0.88 or 1)
			feel(eye() - V(0, 12, 0), 0.6)
		end)
	end

	-- King's Will, его главная сила. Воткнул саблю: небо чернеет, со всей площади медленно встают камни и дрожат, по полу бегут чёрно-красные
	-- разряды. Потом волны давления, каждая сносит камни своего кольца. В третьей фазе волны возвращаются к нему
	function CAST.aura(m, shapes, tele, o)
		local sh = shapes[1]
		local g, inner = sh.a, sh.inner or 0
		if o.act then
			local waves, step = Balance.willWaves(o.phase or 1)
			local last = tele + (#waves - 1) * step
			local k = S.rage and 4 or S.phase
			m.rig:perform("aura", tele, nil, last + 0.4)
			sound("w5", m.pos)
			Cine.night(k > 2 and 0.18 or 0.5, last + 0.45, P.night) -- гуще нельзя: в темноте не видно ни его, ни красных зон. С третьей фазы небо и так чёрное
			S.press = clock + last
			-- купол воли: раздувается на каждый толчок
			local dome, hoop = part(Vector3.one, HIDE, P.glow, 0.5, Enum.PartType.Ball, FIELD), Light.hoop("solid", { bright = 1.8 })
			local own = S
			Debris:AddItem(dome, last + 1)
			Forms.act(last + 0.5, { hoop }, function(t)
				if S ~= own or dead(m) then
					dome:Destroy()
					return true
				end
				local r = (15 + 1.2 * sin(t * 22)) * ss(0, tele, t)
				for i, w in waves do
					local x = t - tele - (i - 1) * step
					if x > 0 and x < 0.55 then
						local far = i > #SK.aura.rings and w[2] * (1 - 0.5 * min(1, x / 0.3)) or w[2] * min(1, x / 0.28) ^ 0.6
						r = max(r, far * (1 - ss(0.3, 0.55, x)))
					end
				end
				dome.Size, dome.CFrame = Vector3.one * max(1, r * 2), CF(g + V(0, 3, 0))
				dome.Transparency = 0.45 + 0.55 * ss(last + 0.2, last + 0.5, t)
				Light.putHoop(hoop, CF(g + V(0, 1, 0)), r, 0.4, P.glow, 0.15)
			end)
			-- камни площади: поднялись, дрожат, волна их кольца их уносит
			local color, mat = kit.stuff(g)
			local n = LOW and 10 or 22 + 5 * k
			for i = 1, n do
				local a, r = i * 2.4 + 0.5, 11 + (R - 8) * math.sqrt(i / n)
				local e = V(cos(a), 0, sin(a))
				local p = g + e * r
				if flat(p - S.d.center).Magnitude < PLAZA - 2 then
					local h = form("cobble" .. i % 3 + 1, color:Lerp(INK, 0.3), mat)
					local size, high, turn = rng:NextNumber(1.4, 3.6), rng:NextNumber(4, 13), rng:NextNumber(0, 6)
					local ring = 1
					for q = 1, #SK.aura.rings do
						ring = r > SK.aura.rings[q] and q + 1 or ring
					end
					local gone = min(last, tele + (ring - 1) * step + 0.1)
					local at = p
					Forms.act(gone + 0.2, { h }, function(t)
						if t >= gone then
							Forms.fling("cobble" .. i % 3 + 1, at, e * rng:NextNumber(40, 70) + V(0, rng:NextNumber(10, 26), 0), size, color:Lerp(INK, 0.3), { mat = mat, g = 80, floor = g.Y + 0.4, life = 0.9 })
							return true
						end
						local up = ss(0.1 + 0.3 * (i % 5) / 5, tele, t)
						at = p + V(0.18 * sin(t * 41 + i), high * up - 1.5 * (1 - ss(0, 0.3, t)) + 0.7 * sin(t * 2.3 + i) * up, 0.18 * sin(t * 37 + i * 2))
						local near_ = size * (0.02 + 0.98 * ss(12, 26, (eye() - at).Magnitude)) -- перед самой камерой камень не мешает
						Forms.put(h, CF(at) * ANG(turn + t * 0.7, turn, t * 0.5), V(near_, near_, near_))
					end)
				end
			end
			-- разряды от сабли по полу: редкие. Силу показывают камни, купол и волна, а не молнии (просьба владельца)
			local z = LOW and 2 or 4 + k // 2
			for i = 1, z do
				local a = i * 2.4
				spike(g + V(cos(a), 0, sin(a)) * rng:NextNumber(9, 15), rng:NextNumber(8, 13), 0.3, { wait = tele * (0.3 + 0.6 * i / z) })
			end
			-- пол под ним проседает: плиты встают кольцом и держатся всю волю
			local q = LOW and 6 or 13
			for i = 1, q do
				local a = i / q * TAU
				slab(g + V(cos(a), 0, sin(a)) * rng:NextNumber(12, 15), ANG(0, -a, 0), rng:NextNumber(3.5, 6), rng:NextNumber(0.25, 0.5), last - 0.2, tele * (0.3 + 0.5 * (i % 4) / 4))
			end
		end
		when(tele - 0.02, function()
			sound("s5", g, 1 - 0.05 * (o.i - 1))
			local k = S.rage and 4 or S.phase
			local from, to = max(4, inner), sh.r
			if o.back then
				from, to = to, from
			end
			wave(g, from, to, 13 + 1.5 * min(o.i, 4) + k, 0.6)
			S.kick = 1
			if not dead(m) then
				-- толчок уходит и в небо: одна чёрная молния из него самого, и то не на каждой волне
				if o.i % 2 == 1 then
					local top = blade(m, 0.9)
					zap(top, top + V(rng:NextNumber(-22, 22), 95, rng:NextNumber(-22, 22)), 6 + k, 0.5)
				end
				Light.flare(behind(m), 60, P.glow, 0.3) -- за спиной: король на миг чёткий на свету, лицо не закрыто
			end
			if o.i == 1 then
				boom(g, sh.r, 1.1, { rocks = 14, tall = 0.6 })
			end
			-- за волной подпрыгивают плиты пола, второе тонкое кольцо догоняет первое
			Light.ripple(CF(g + V(0, 5, 0)), from, to, 0.9, P.core, 0.7, { wait = 0.06 })
			local n = LOW and 5 or 12
			for i = 1, n do
				local a = i / n * TAU + o.i
				local e = V(cos(a), 0, sin(a))
				local r = inner + (sh.r - inner) * rng:NextNumber(0.35, 0.9)
				local p = g + e * r
				if flat(p - S.d.center).Magnitude < PLAZA - 1 then
					local late = 0.36 * (o.back and sh.r - r or r - inner) / max(1, sh.r - inner)
					slab(p, ANG(0, -a, 0), rng:NextNumber(4, 7), (o.back and 1 or -1) * rng:NextNumber(0.5, 0.9), 0.7, late)
					if i % 4 == 0 then
						spike(p, rng:NextNumber(8, 11 + k), 0.4, { wait = late, lean = 0 })
					end
				end
			end
			feel(eye(), 0.45 + 0.08 * k)
		end)
	end

	-- Crimson Broadside: у края встал его галеон и бьёт рядами ядер
	function CAST.broadside(m, shapes, tele, o)
		local go = o.go
		local side = V(-go.Z, 0, go.X)
		local C = o.at or S.d.center -- середина круга боя
		local L = 150
		local at = S.d.center + side * (C - S.d.center):Dot(side) - go * Balance.WB.Berth
		if o.act then
			m.rig:perform("command", tele)
			sound("w6", m.pos)
			local s = SK.broadside
			local life = tele + s.rows * s.step + 0.9
			local rot = CFrame.lookAt(Vector3.zero, side)
			ship(L, life, function(t)
				local see = ss(0, 0.5, t) * (1 - ss(life - 0.6, life, t))
				local in_ = 1 - (1 - ss(0, 1.1, t)) ^ 2
				return CF(at - side * 60 * (1 - in_) + V(0, Balance.WB.Water + 1.2 * sin(t * 1.7), 0)) * rot * ANG(0, 0, 0.05 * sin(t * 1.3)), see
			end)
		end
		-- ядра этого ряда: дульная вспышка с дымом, дуга, взрыв
		local fly = min(tele - 0.1, 0.95)
		for i, sh in shapes do
			local muzzle = at + V(0, 11 + Balance.WB.Water, 0) + go * 18 + side * clamp((sh.a - C):Dot(side), -L * 0.34, L * 0.34)
			local ball, halo, tail = form("cobble1", INK, SMOOTH), Light.board("glow", { bright = 1.5, z = 1 }), Light.line("glow", { bright = 1.6 })
			local late = tele - fly
			local function spot(u)
				return muzzle:Lerp(sh.a, u) + V(0, 4 * 18 * u * (1 - u), 0)
			end
			Forms.act(tele, { ball, halo, tail }, function(t)
				local k = (t - late) / fly
				if k < 0 then
					return
				end
				local p = spot(k)
				Forms.put(ball, CF(p) * ANG(t * 9, t * 6, 0), V(5, 5, 5))
				Light.show(halo, p, 10, P.glow, 0.35)
				Light.put(tail, p, spot(max(0, k - 0.24)), 4.4, 0.3, P.glow, 0.1, 1)
			end)
			when(late, function()
				Light.flare(muzzle, 24, SUN, 0.16, { long = 0.4 })
				kit.puff(muzzle, 2, { texture = kit.PUFF, color = hex("8A7C80"), color2 = hex("3A3236"), size = 8, size2 = 15, tr = 0.35, life = 0.9, speed = 9, up = 5 })
				if i == 1 then
					sound("s6", muzzle, rng:NextNumber(0.9, 1.1))
				end
			end)
			when(tele, function()
				boom(sh.a, sh.r * 0.95, 0.6, { rocks = LOW and 2 or 3, tall = 1.25, spikes = 2 })
				if i == 1 then
					sound("h6", sh.a, rng:NextNumber(0.9, 1.1))
				end
			end)
		end
	end

	-- Black Sky: небо чернеет. Светло только в трёх лучах, к ним и беги. Потом молнии бьют везде, кроме света
	function CAST.sky(m, shapes, tele, o)
		m.rig:perform("sky", tele)
		sound("w7", m.pos)
		local C, safe = shapes[1].a, shapes[1].safe
		local own = S
		load(m, 20, tele)
		Cine.night(S.phase > 2 and 0.48 or 0.68, tele + 0.4, P.night)
		-- над площадью бегут чёрные разряды, чем ближе удар, тем гуще
		for i = 1, LOW and 8 or 24 do
			when(tele * (0.12 + 0.8 * i / (LOW and 8 or 24)), function()
				local a, r = rng:NextNumber(0, TAU), rng:NextNumber(10, 60)
				local p = C + V(cos(a) * r, 82, sin(a) * r)
				zap(p, p + V(rng:NextNumber(-44, 44), rng:NextNumber(-16, 4), rng:NextNumber(-44, 44)), 3 + 3 * i / (LOW and 8 or 24), 0.3)
			end)
		end
		for i, q in safe do
			local halo, shaft, heart, hoop, inner = Light.board("glow", { bright = 0.8, z = 1 }), Light.line("glow", { bright = 1.1 }), Light.line("solid", { bright = 1 }), Light.hoop("solid", { bright = 1 }), Light.hoop("solid", { bright = 0.9 })
			local bulb = part(Vector3.one * 0.2, CF(q.a + V(0, 14, 0)), WHITE, 1)
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = SUN, Fx.LAMP_FAR, 0
			l.Parent = bulb
			Debris:AddItem(bulb, tele + 2)
			Forms.act(tele + 0.7, { halo, shaft, heart, hoop, inner }, function(t)
				if S ~= own then
					bulb:Destroy()
					return true
				end
				local on = ss(0.1, 0.55, t) * (1 - ss(tele + 0.35, tele + 0.7, t))
				Light.show(halo, q.a + V(0, 4, 0), 16 * on, SUN, 0.72)
				Light.put(shaft, q.a + V(0, 110, 0), q.a - V(0, 6, 0), q.r * 1.2 * on, q.r * 2.7 * on, SUN, 0.75, 0.42)
				Light.put(heart, q.a + V(0, 110, 0), q.a, q.r * 0.9 * on, q.r * 1.9 * on, SUN, 0.95, 0.86)
				Light.putHoop(hoop, CF(q.a + V(0, 0.7, 0)), q.r, 0.7 * on, SUN, 0.1)
				Light.putHoop(inner, CF(q.a + V(0, 0.7, 0)) * ANG(0, t, 0), q.r * (1 - (t * 0.8 + i * 0.3) % 1), 0.25 * on, SUN, 0.5)
				l.Brightness = Fx.lux(1.5) * on
			end)
		end
		when(tele - 0.12, function()
			sound("s7", C)
			wave(V(m.pos.X, C.Y, m.pos.Z), 6, R + 14, 15, 0.6)
			local n = LOW and 12 or 34
			for i = 1, n do
				local a, r = i * 2.4, (R + 2) * math.sqrt(i / n)
				local p = C + V(cos(a) * r, 0, sin(a) * r)
				local lit = false
				for _, q in safe do
					lit = lit or flat(p - q.a).Magnitude < q.r + 4
				end
				if not lit then
					local wait = 0.02 + flat(p - m.pos).Magnitude / R * 0.14
					if i % 2 == 0 then
						strike(p, rng:NextNumber(4, 7), 0.45, { wait = wait })
					end
					spike(p, rng:NextNumber(11, 19), rng:NextNumber(0.45, 0.8), { wait = wait })
				end
			end
		end)
		when(tele, function()
			Light.flare(blade(m, 0.6), 60, P.glow, 0.4)
			for _, q in safe do
				Light.ripple(CF(q.a + V(0, 1, 0)), q.r * 0.6, q.r * 1.15, 1.4, SUN, 0.5)
			end
			feel(eye(), 1)
		end)
	end

	-- All Hands: сабля к небу, с молниями на палубу встаёт команда. Щит рисует Crimson.shield
	function CAST.crew(m, _, tele)
		m.rig:perform("raise", tele)
		sound("w8", m.pos)
		load(m, 16, tele)
	end

	-- Thunder Spiral: молнии бьют двумя рукавами
	function CAST.spiral(m, shapes, tele, o)
		if o.act then
			m.rig:perform("raise", tele)
			sound("w3", m.pos)
			load(m, 14, tele)
		end
		when(tele - 0.03, function()
			for i, sh in shapes do
				strike(sh.a, 4.4, 0.32)
				spike(sh.a, 12 + 0.7 * o.i, 0.55, { lean = 0 })
				boom(sh.a, sh.r, 0.5, { rocks = LOW and 0 or 2, spikes = 2 })
				if i == 1 then
					sound("h3", sh.a, 0.8 + 0.07 * o.i)
				end
			end
		end)
	end

	-- Last Voyage: галеон на всех парусах идёт через площадь
	function CAST.voyage(m, shapes, tele, o)
		m.rig:perform("command", tele)
		sound("w9", m.pos)
		local sh = shapes[1]
		local go = flat(sh.b - sh.a).Unit
		local side = V(-go.Z, 0, go.X)
		local rot, L = CFrame.lookAt(Vector3.zero, go), 116
		local a, b = sh.a - go * 48, sh.b + go * 66
		local t0, t1 = tele - 0.5, tele + 0.66
		local len = (b - a).Magnitude
		local function where(t)
			local creep = 10 * ss(0.2, t0, t)
			return a + go * (creep + (len - creep) * clamp((t - t0) / (t1 - t0), 0, 1))
		end
		ship(L, t1 + 0.05, function(t)
			local see = ss(0.1, 0.6, t) * (1 - ss(t1 - 0.12, t1, t))
			local rush = ss(t0 - 0.1, t0 + 0.15, t)
			local leap = clamp((t - tele - 0.06) / (t1 - tele - 0.06), 0, 1) ^ 1.6 -- за серединой площади нос задран: перелетает стену и тает в небе
			return CF(where(t) + V(0, Balance.WB.Water + 11 * rush + 1.5 * sin(t * 2) * (1 - rush) + 62 * leap, 0)) * rot * ANG(0.09 * rush + 0.38 * min(1, leap * 2.4), 0, 0.05 * sin(t * 2.2)), see
		end, { dry = true })
		-- носовой бурун: чёрная волна режет палубу перед носом
		slash(t1 - t0, function(_, k)
			return CF(where(t0 + (t1 - t0) * k) + go * L * 0.44 + V(0, 3, 0)) * rot, V(sh.r * 1.5, 22, sh.r * 1.7)
		end, { wait = t0 })
		when(t0, function()
			sound("s9", S.d.center)
			local n = LOW and 8 or 17
			local full = (sh.b - sh.a).Magnitude
			for i = 1, n do
				local p = sh.a + go * full * (i - 0.5) / n
				local wait = (t1 - t0) * clamp(((p - a):Dot(go) - L * 0.4) / len, 0, 1)
				for s = -1, 1, 2 do
					spike(p + side * s * sh.r * rng:NextNumber(0.75, 1), rng:NextNumber(9, 15), rng:NextNumber(0.5, 0.9), { wait = wait, lean = s * 0.4 })
				end
				if not LOW and i % 2 == 0 then
					local spot = p
					when(wait, function()
						rocks(spot, sh.r * 0.8, 4, 46, 2.6)
					end)
				end
			end
			fissure(sh.a + go * 6, sh.b, sh.r * 1.3, { run = (t1 - t0) * 0.8, life = 1.6, thin = true, tall = 0.5 })
		end)
		when(tele, function()
			feel(eye() - V(0, 10, 0), 1)
		end)
	end

	-- Kingfall: прыгнул выше мачт и рухнул саблей вниз. Потом кольцо
	function CAST.fall(m, shapes, tele, o)
		local sh = shapes[1]
		local g = sh.a
		if not o.act then
			when(tele - 0.05, function()
				sound("h10", g)
				wave(g, sh.inner, sh.r, 13, 0.5)
				feel(g, 0.7)
			end)
			return
		end
		m.rig:perform("leap", tele, 74)
		sound("w10", m.pos)
		when(tele * 0.36, function()
			boom(V(m.pos.X, g.Y, m.pos.Z), 12, 0.8, { rocks = 8, spikes = 5 })
			sound("j10", m.pos)
		end)
		trail(m, tele * 0.86, tele + 0.25)
		-- снизу видно, куда падает: столб света сжимается в точку
		local shaft, hoop, hoop2 = Light.line("glow", { bright = 1.4 }), Light.hoop("solid", { bright = 1.8 }), Light.hoop("solid", { bright = 1.4 })
		Forms.act(tele, { shaft, hoop, hoop2 }, function(t, k)
			local q = ss(0.3, 0.55, k)
			Light.put(shaft, g - V(0, 6, 0), g + V(0, 90, 0), sh.r * 1.4 * q * (1.3 - k), sh.r * 0.7 * q, P.glow, 0.45, 0.95)
			Light.putHoop(hoop, CF(g + V(0, 0.8, 0)) * ANG(0, t * 2, 0), sh.r * (1 - 0.75 * ss(0.4, 1, k)), 0.5 * q, P.core, 0.1)
			Light.putHoop(hoop2, CF(g + V(0, 0.8, 0)), sh.r, 0.5 * q, P.glow, 0.2)
		end)
		when(tele, function()
			sound("s10", g)
			local stone, mat = kit.stuff(g)
			Forms.stay("crater1", g + V(0, 0.1, 0), ANG(0, rng:NextNumber(0, 6), 0), V(sh.r * 1.05, sh.r * 0.7, sh.r * 1.05), stone:Lerp(INK, 0.2), 1.9, { mat = mat, grow = 0.1 })
			Forms.stay("web1", g + V(0, 0.6, 0), ANG(0, rng:NextNumber(0, 6), 0), V(sh.r * 1.5, 0.5, sh.r * 1.5), P.glow, 1.5, { mat = NEON, grow = 0.12 })
			boom(g, sh.r * 1.25, 1.6, { rocks = 20, tall = 1.2, spikes = 11 })
			for i = 1, LOW and 2 or 4 do
				strike(g + V(rng:NextNumber(-5, 5), 0, rng:NextNumber(-5, 5)), 7, 0.5, { wait = 0.05 * (i - 1) })
			end
			pillar(g, 13, 110, 0.5)
			for i = 1, LOW and 6 or 13 do
				local a = i / (LOW and 6 or 13) * TAU
				slab(g + V(cos(a), 0, sin(a)) * sh.r * 0.92, ANG(0, -a, 0), rng:NextNumber(5, 8), -rng:NextNumber(0.5, 0.9), rng:NextNumber(1.1, 1.5), 0)
			end
			Light.flare(g + V(0, 6, 0), 70, P.glow, 0.35)
			feel(g, 1.4)
		end)
	end

	-- Crossed Blades: крест режущих волн, следом второй наискосок
	function CAST.cross(m, shapes, tele, o)
		if o.act then
			m.rig:perform("cross", tele)
			sound("w11", m.pos)
			load(m, 15, tele * 0.94)
			trail(m, tele * 0.7, tele + SK.cross.lag + 0.3)
		end
		when(tele - 0.06, function()
			sound("s1", m.pos, o.i == 2 and 0.88 or 1.1)
			local C = S.d.center
			local mid = (shapes[1].a + shapes[1].b) / 2
			for _, sh in shapes do
				local d = flat(sh.b - sh.a).Unit
				for s = -1, 1, 2 do
					-- до края площади, дальше стена
					local far = 0
					while far < R * 1.4 and flat(mid + d * s * (far + 6) - C).Magnitude < PLAZA + 4 do
						far += 6
					end
					if far > 12 then
						local a, b = mid + d * s * 7, mid + d * s * far
						wavecut(a, b, 0.26, { size = 16, y = 4 })
						fissure(a, b, sh.r, { run = 0.24, life = 1, thin = true, tall = 1.15 })
					end
				end
			end
			boom(mid, 12, 1, { rocks = 8, spikes = 6 })
			feel(mid, 0.9)
		end)
	end

	-- красные зоны. У волн воли горит только ближайшая, у дальних пока тонкий край: иначе весь пол красный и не видно, куда шагать
	function Crimson.warn(kind, shapes, tele, o)
		local own = { parts = {}, zones = {}, born = clock }
		if S then
			-- давно отыгранные удары забываем
			for i = #S.casts, 1, -1 do
				if clock - S.casts[i].born > 12 then
					table.remove(S.casts, i)
				end
			end
			table.insert(S.casts, own)
		end
		local lead = 1.05
		if kind ~= "king_aura" or not o or o.i == 1 or tele <= lead then
			table.insert(own.zones, Fx.warn(shapes, tele))
			return
		end
		casting = own
		local h = Light.hoop("solid", { bright = 1.2 })
		Forms.act(tele, { h }, function(t)
			Light.putHoop(h, CF(shapes[1].a + V(0, 0.5, 0)), shapes[1].r, 0.35, P.glow, 0.35 + 0.1 * sin(t * 6))
		end)
		when(tele - lead, function()
			table.insert(own.zones, Fx.warn(shapes, lead))
		end)
		casting = nil
	end
	function Crimson.cast(m, kind, shapes, tele, o)
		if not S then
			return
		end
		local id = kind == "meteor" and "thunder" or string.sub(kind, 6)
		if CAST[id] then
			-- warn зовут прямо перед cast: его запись и есть этот удар
			casting = S.casts[#S.casts]
			CAST[id](m, shapes, tele, o or {})
			casting = nil
		end
	end
	Crimson.skills = CAST
	-- King's Will заморозила короля: всё, что он готовил, гаснет, он упал на колено и опирается на саблю. time: сколько секунд
	function Crimson.halt(m, time)
		if not S then
			return
		end
		for _, q in S.casts do
			q.dead = true
			for _, z in q.zones do
				Fx.unwarn(z)
			end
			for _, p in q.parts do
				p:Destroy()
			end
		end
		S.casts, S.press = {}, nil
		Cine.night(0, 0)
		m.rig:daze(time)
	end

	---------------------------------------------------------------------------
	-- ФАЗЫ
	local function paint(m)
		if m and not m.rig.dead then
			m.rig:setCracks(P.glow)
		end
		-- третья фаза: по палубе разлилась гроза, трещины светят
		if S.phase == 3 and not S.storm then
			S.storm = 0
		elseif S.phase < 3 then
			S.storm = nil
		end
		if S.d then
			S.d.colors, S.d.bossColor = { P.glow, P.core }, P.glow
		end
		Fx.Fort.mood(Fx.Fort.MOODS.morrow[S.clear and 5 or S.rage and 4 or S.phase])
	end
	-- рёв: столб света, чёрные молнии вокруг, волна давления
	local function roar(m, k)
		local g = V(m.pos.X, S.d.center.Y, m.pos.Z)
		sound("roar", m.pos)
		pillar(g, 22 * k, 150, 0.9)
		wave(g, 8, 52 * k, 14, 0.85)
		boom(g, 17 * k, 1.5, { rocks = 14, tall = 1.3, spikes = 4 })
		for i = 1, 3 do
			Light.ripple(CF(g + V(0, 6 + i * 9, 0)), 6, 46 * k, 1.5, i == 2 and P.core or P.glow, 0.8, { wait = i * 0.09 })
		end
		local n = LOW and 2 or 4
		for i = 1, n do
			local a = i / n * TAU + 0.5
			strike(g + V(cos(a), 0, sin(a)) * rng:NextNumber(16, 26) * k, rng:NextNumber(4, 7), 0.5, { wait = 0.07 * i })
			zap(chest(m), g + V(cos(a), 0, sin(a)) * 34 * k, 3.4, 0.4, { wait = 0.05 * i })
		end
		Light.flare(function()
			return chest(m)
		end, 70 * k, P.glow, 0.5)
		embers(chest(m), 40, 46, 1.6, 1.6)
		feel(g, 1.3)
	end
	-- phase: 1..3, rage: ярость, silent: игрок только вошёл, показать сразу
	function Crimson.phase(phase, rage, silent)
		if not S then
			return
		end
		local up = phase > S.phase
		S.phase, S.rage = phase, rage
		if Crimson.onSky then
			Crimson.onSky() -- небо фазы ставим до ночи удара: оно начинает с дня
		end
		local m, new = S.m, PALS[rage and 4 or phase]
		if silent or not m or dead(m) or not (up or rage) then
			P = new
			return paint(m)
		end
		if not up then
			-- ярость: без паузы в бою
			P = new
			paint(m)
			return roar(m, 1)
		end
		local w = DEF.guard * 0.5
		m.rig:perform("phase", w)
		sound("kneel", m.pos)
		Cine.night(0.45, w + 0.3, new.night)
		-- свет со всей площади стягивается к сабле, по полу к нему бегут чёрные разряды
		local g = V(m.pos.X, S.d.center.Y, m.pos.Z)
		for i = 1, 3 do
			local h = Light.hoop("solid", { bright = 1.8 })
			Forms.act(0.75, { h }, function(_, k)
				Light.putHoop(h, CF(g + V(0, 1 + 3 * k, 0)), 60 * (1 - k ^ 0.7) + 5, 0.7 * sin(k * PI), P.glow, 0.1)
			end, (i - 1) * 0.28)
		end
		P = new
		for i = 1, LOW and 6 or 16 do
			local a = i * 2.4
			local e = V(cos(a), 0, sin(a))
			zap(g + e * rng:NextNumber(26, 40) + V(0, 1.5, 0), g + e * 7 + V(0, 2, 0), 2.8, 0.26, { wait = w * 0.9 * i / (LOW and 6 or 16) })
		end
		charge(m, function()
			return blade(m, 0.4)
		end, 22, w)
		Forms.cracks(g, 9, 26, 2.2, INK, P.glow)
		when(w, function()
			if not dead(m) then
				paint(m)
				roar(m, 1.15)
			end
		end)
	end

	-- Большие сцены (client/CrimsonShow): удар ярости, выход и смерть. onEnd: сцена кончилась, управление снова у игрока. Вернёт true, если камера у сцены
	local Show = require(script.Parent.CrimsonShow)(Fx, part, kit, {
		Forms = Forms, form = form, when = when, zap = zap, strike = strike, spike = spike, boom = boom, wave = wave, pillar = pillar, fissure = fissure, rocks = rocks, slab = slab, feel = feel,
		sound = sound, blade = blade, chest = chest, behind = behind, embers = embers, charge = charge, ship = ship, roar = roar, dead = dead,
		hilt = function(m)
			return point(m, "sword", V(0, -0.3, -0.5))
		end,
		fight = function()
			return S
		end,
		paint = function()
			return P
		end,
		press = function(t)
			S.press = clock + t
		end,
		sky = function()
			if Crimson.onSky then
				Crimson.onSky()
			end
		end,
	})
	CAST.edge = Show.edge
	Crimson.FallLen = Show.FallLen
	-- o.intro нет: игрок вошёл посреди боя, босс уже стоит
	function Crimson.enter(m, intro, onEnd)
		if not S then
			return false
		end
		S.m = m
		paint(m)
		if intro then
			return Show.enter(m, onEnd)
		end
		onEnd(false)
		return false
	end
	function Crimson.fallen(m, onEnd)
		if not S then
			return false
		end
		Crimson.shield(false)
		return Show.fallen(m, onEnd)
	end

	---------------------------------------------------------------------------
	-- ЩИТ: пока жива команда, король под куполом чёрных молний, от каждого матроса к нему тянется нить
	function Crimson.shield(on)
		if not S or (S.dome ~= nil) == on then
			return
		end
		local m = S.m
		if on and m then
			S.dome = part(Vector3.one, HIDE, P.glow, 0.35, Enum.PartType.Ball, FIELD)
			S.domeT, S.hoops = 0, { Light.hoop("solid", { bright = 1.5 }), Light.hoop("solid", { bright = 1.5 }) }
			sound("up", m.pos)
		elseif S.dome then
			S.dome:Destroy()
			S.dome = nil
			for _, h in S.hoops do
				h:give()
			end
			S.hoops = nil
			if m and not m.rig.dead then
				local c = m.pos + V(0, 18, 0)
				sound("down", m.pos)
				Light.flare(c, 60, P.core, 0.35)
				for i = 1, 3 do
					Light.ripple(CF(c) * ANG(i, 0, i * 2), 20, 38, 1.2, P.core, 0.5)
				end
				for i = 1, LOW and 8 or 26 do
					local d = rng:NextUnitVector()
					Forms.fling("shard" .. i % 3 + 1, c + d * 24, d * 26 + V(0, 12, 0), rng:NextNumber(2.5, 5), i % 3 == 0 and P.glow or INK, { mat = i % 3 == 0 and NEON or SMOOTH, floor = S.d.center.Y + 0.3, life = rng:NextNumber(0.8, 1.3) })
				end
				feel(m.pos, 0.8)
			end
		end
	end

	-- у каждого матроса: столб при выходе и нить к королю
	local crew = {}
	local function dropMate(id)
		local b = crew[id]
		if b then
			crew[id] = nil
			for _, h in b.list do
				Forms.give(h)
			end
		end
	end
	function Crimson.step(dt)
		if not S then
			return
		end
		clock += dt
		local m = S.m
		if m and m.rig.dead then
			S.m, m = nil, nil
		end
		local live = m and not dead(m)
		-- сабля живая: свет, вокруг клинка всегда бегут маленькие чёрные разряды. С каждой фазой их больше
		if live then
			if not S.lamp then
				S.lamp = part(Vector3.one * 0.2, HIDE, WHITE, 1)
				S.bulb = Instance.new("PointLight")
				S.bulb.Range, S.bulb.Parent = Fx.LAMP_FAR, S.lamp
				S.moon = S.bulb:Clone() -- второй огонь только на время удара: день гаснет, а шинель остаётся красной
				S.moon.Parent = S.lamp
				S.heart = Light.line("glow", { bright = 1.3, z = 1 })
				S.spark = 0
			end
			local a, b = blade(m, 0.02), blade(m, 1)
			-- светит ему в грудь: ночью он не должен тонуть в темноте
			-- и стоит со стороны камеры, чтобы лицо и плащ было видно любому игроку
			local see = flat(eye() - m.pos)
			S.lamp.CFrame = CF(chest(m):Lerp(a, 0.25) + (see.Magnitude > 1 and see.Unit or V(0, 0, 1)) * 14)
			-- свет почти белый: под красным шинель, кожа и золото сливаются в бурое
			S.bulb.Color, S.bulb.Brightness = P.glow:Lerp(P.core, 0.85), Fx.lux(2.5 + 0.5 * sin(clock * 9) * sin(clock * 23) + 2.6 * (S.hard or 0))
			S.moon.Color, S.moon.Brightness = WHITE, Fx.lux(2.6 * Cine.dark())
			Light.put(S.heart, a, b, 5.5, 3.5, P.glow, 0.62, 0.5)
			S.spark -= dt
			if S.spark <= 0 then
				local k = S.rage and 4 or S.phase
				S.spark = (LOW and 0.6 or 0.3) / (0.7 + 0.3 * k)
				local t = rng:NextNumber(0.1, 0.9)
				local p, d = blade(m, t), rng:NextUnitVector()
				zap(p, p + d * rng:NextNumber(6, 8 + 3 * k), 1.1 + 0.35 * k, rng:NextNumber(0.12, 0.2))
				if k > 1 and rng:NextNumber() < 0.12 + 0.05 * k then
					local g = V(m.pos.X, S.d.center.Y, m.pos.Z)
					local q = rng:NextNumber(0, TAU)
					spike(g + V(cos(q), 0, sin(q)) * rng:NextNumber(7, 12 + 3 * k), rng:NextNumber(5, 7 + 3 * k), 0.28)
				end
			end
		elseif S.lamp then
			S.lamp:Destroy()
			S.heart:give()
			S.lamp, S.heart = nil, nil
			-- воля ушла: камни падают
			for _, q in S.stones or {} do
				Forms.fling("cobble1", q.p, V(0, 0, 0), q.s, S.rock or INK, { mat = SMOOTH, floor = S.d.center.Y + 0.4 })
				Forms.give(q.h)
			end
			S.stones = nil
		end
		-- ВОЛЯ: вокруг него всегда висят камни. С каждой фазой их больше и они выше, на волне их отбрасывает и стягивает обратно
		S.kick = max(0, (S.kick or 0) - dt * 1.8)
		if live then
			local k = S.rage and 4 or S.phase
			local want = S.late and 0 or LOW and 2 + 2 * k or 2 + 6 * k
			S.stones = S.stones or {}
			if #S.stones ~= want then
				local color, mat = kit.stuff(V(m.pos.X, S.d.center.Y, m.pos.Z))
				S.rock = color:Lerp(INK, 0.35)
				while #S.stones < want do
					local i = #S.stones + 1
					table.insert(S.stones, { h = form("cobble" .. i % 3 + 1, color:Lerp(INK, 0.35), mat), t = 0, a = i * 2.4, r = rng:NextNumber(11, 21), y = rng:NextNumber(0.12, 1), s = rng:NextNumber(1.6, 3.8), w = rng:NextNumber(0.18, 0.42) })
				end
				while #S.stones > want do
					Forms.give(table.remove(S.stones).h)
				end
			end
			local press = (S.press or 0) > clock and 1 or 0
			S.hard = (S.hard or 0) + (press - (S.hard or 0)) * min(1, dt * 3)
			-- плащ рвёт ветром: в покое чуть, под волей сильно
			m.rig.gust = max(m.rig.gust or 0, 0.1 * k + 0.9 * S.hard + 0.8 * S.kick)
			local see = flat(eye() - m.pos)
			see = see.Magnitude > 1 and see.Unit or V(0, 0, 1)
			for i, q in S.stones do
				q.t += dt
				q.a += dt * q.w * (1 + 2.5 * S.hard)
				local r = q.r * (1 - 0.18 * S.hard) + 26 * S.kick ^ 2
				local up = ss(0, 1.4, q.t) * (6 + (9 + 6 * k) * q.y) * (1 + 0.25 * S.hard) + 0.9 * sin(clock * 1.4 + i)
				local shake = 0.22 * S.hard
				local p = V(m.pos.X + cos(q.a) * r + shake * sin(clock * 43 + i), S.d.center.Y + up, m.pos.Z + sin(q.a) * r)
				q.p = p
				-- камень между камерой и боссом сжимается: лицо должно быть видно
				local z = q.s * (1 - 0.95 * ss(0.62, 0.86, cos(q.a) * see.X + sin(q.a) * see.Z))
				Forms.put(q.h, CF(p) * ANG(clock * q.w * 2 + i, i, clock * q.w), V(z, z, z))
			end
		end
		if S.dome then
			S.domeT += dt
			local s = 54 * over(min(1, S.domeT / 0.4)) * (1 + 0.012 * sin(clock * 3))
			local c = m and m.pos + V(0, 19 + (m.rig.hopY or 0), 0) or HIDE.Position
			S.dome.Size, S.dome.CFrame, S.dome.Color = Vector3.one * max(1, s), CF(c), P.glow
			Light.putHoop(S.hoops[1], CF(c) * ANG(0.35, clock * 0.7, 0), s * 0.52, 0.5, P.core, 0.25)
			Light.putHoop(S.hoops[2], CF(c) * ANG(-0.5, -clock * 0.9, 0.4), s * 0.52, 0.5, P.glow, 0.25)
			S.arc = (S.arc or 0) - dt
			if S.arc <= 0 and m then
				S.arc = LOW and 0.3 or 0.1
				local d = rng:NextUnitVector()
				local e = (d + rng:NextUnitVector() * 0.7).Unit
				zap(c + d * s * 0.5, c + e * s * 0.5, 1.8, 0.2)
			end
		end
		local mobs = S.d.mobs or {}
		for id in crew do
			if not mobs[id] or not live then
				dropMate(id)
			end
		end
		if live then
			for id, b in mobs do
				if b.kind == "mate" then
					local q = crew[id]
					if not q then
						q = { list = { Light.line("glow", { bright = 1.5, n = LOW and 6 or 12 }), Light.hoop("solid", { bright = 1.6 }) } }
						crew[id] = q
						strike(b.pos, 5, 0.45)
						boom(b.pos, 7, 0.6, { spikes = 4 })
					end
					local p, c = b.pos + V(0, 5, 0), chest(m)
					local up = V(0, 14, 0)
					Light.put(q.list[1], p, c, 1.1 + 0.5 * sin(clock * 9 + id), 2.2, P.glow, 0.2, 0.3, p + up, c + up * 0.5)
					Light.putHoop(q.list[2], CF(V(b.pos.X, S.d.center.Y + 0.6, b.pos.Z)), 5 + 0.4 * sin(clock * 5 + id), 0.4, P.glow, 0.15)
				end
			end
		end
		-- третья фаза: гроза над палубой, далёкие молнии бьют за стеной и по краю
		if S.storm and live then
			S.storm -= dt
			if S.storm <= 0 then
				S.storm = LOW and 1.4 or 0.6
				local a, r = rng:NextNumber(0, TAU), PLAZA + rng:NextNumber(16, 60)
				strike(S.d.center + V(cos(a) * r, -6, sin(a) * r), rng:NextNumber(5, 9), 0.4)
			end
		end
	end

	-- d: dungeon из Main. Краски живут в d.colors и d.bossColor, их меняет фаза
	function Crimson.begin(d)
		Crimson.stop()
		P = PALS[1]
		S = { d = d, phase = 1, rage = false, casts = {} }
		paint(nil)
	end
	function Crimson.stop()
		if not S then
			return
		end
		for id in crew do
			dropMate(id)
		end
		local s = S
		S = nil
		if s.dome then
			s.dome:Destroy()
			for _, h in s.hoops do
				h:give()
			end
		end
		if s.lamp then
			s.lamp:Destroy()
			s.heart:give()
		end
		for _, q in s.stones or {} do
			Forms.give(q.h)
		end
	end
	function Crimson.colors()
		return P
	end
	-- небо арены: с каждой фазой темнее и краснее. Ставит его Daylight, как у миров
	local SKY = {
		{ clock = 17.6, sun = 1.4, ambient = hex("9A7C80"), haze = hex("D8684A"), density = 0.32, thick = 4 },
		{ clock = 18.2, sun = 1.4, ambient = hex("8A6468"), haze = hex("A03024"), density = 0.38, thick = 6 },
		{ clock = 0, sun = 1, ambient = hex("A8808A"), haze = hex("6E0C1A"), density = 0.42, thick = 8 },
		{ clock = 0, sun = 1, ambient = hex("AC7276"), haze = hex("6A0610"), density = 0.44, thick = 8.5 },
	}
	local CLEAR = { clock = 16.6, sun = 1.5, ambient = hex("A89A92"), haze = hex("F0B070"), density = 0.26, thick = 2.5 }
	Crimson.SKIES = { SKY[1], SKY[2], SKY[3], SKY[4], CLEAR } -- для tests/light.luau
	function Crimson.sky()
		if S and S.clear then
			return CLEAR -- король пал: гроза разошлась
		end
		return SKY[S and (S.rage and 4 or S.phase) or 1]
	end
	function Crimson.live()
		return S ~= nil
	end

	return Crimson
end
