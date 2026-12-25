-- LEADEN SKY (Selka), тяжёлое небо. Главная картинка: над местом удара провисает кусок ночного неба, широкий тёмный столб со звёздами,
-- и тремя толчками вдавливает землю, будто на неё ставят ногу. На каждый щелчок клинка небо падает на ступень ниже, земля садится глубже,
-- мобов прижимает к полу. Перед третьим миг тишины, потом небо рушится целиком, ложится звёздами на дно ямы и гаснет.
-- Всё давит вниз: вверх ничего не бьёт, струи падают, камни вбивает в пол. Камень всегда цвета своего места, светится только само небо.
-- ready: замах (небо опускается из-за края экрана), burst: три толчка. Время берём из фигур сервера, T = 0 это первый щелчок.
-- Полог (FxSkyMesh): восемь долей sky1..8, на каждой звёзды skystar и свет в складках skyvein. Долю, которая встала между экраном и героем, прячем.
return function(Fx, kit, lib)
	local Leaden = {}
	local Forms, Light, Cine = Fx.Forms, Fx.Light, Fx.Cine
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local Players = game:GetService("Players")
	local ground, alive, hand, ss, hold, lie = lib.ground, lib.alive, lib.hand, lib.ss, lib.hold, lib.lie
	local round, blocks, lamp, dust, crumbs, shade, spun, slabs = lib.cube.round, lib.cube.blocks, lib.cube.lamp, lib.cube.dust, lib.cube.crumbs, lib.cube.shade, lib.cube.spun, lib.cube.slabs
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local hex = Color3.fromHex
	local WHITE, LILAC, ORCHID, VIOLET, NIGHT = hex("FFFAFF"), hex("E6CCFF"), hex("BE62FF"), hex("8A35F5"), hex("0B0416")
	local COLD = hex("6E62FF")
	local BED = { hex("1A0C3A"), hex("240C40"), hex("101440") } -- небо на блоках
	local LOW = kit.QUALITY < 1
	local TAU = math.pi * 2
	local HIDE = CF(0, 1e4, 0)
	local rng = Random.new()

	-- на какой высоте стоит подошва: после замаха и после каждого толчка. Высота самого полога, глубина вмятины
	local LEVEL, TALL, DEEP = { 19, 12.4, 7, 0 }, 46, 4.6
	local STEP = { 0.28, 0.32, 0.4 } -- доли глубины в каждом толчке
	local DROP = 0.07 -- за сколько подошва пролетает ступень: удар ровно в щелчок
	local SECTORS = 8
	-- радиус полога по высоте (доли), как в fx_forms.py: нужен, чтобы понять, какая доля закрыла героя
	local PROFILE = { { 0, 1 }, { 0.055, 0.97 }, { 0.11, 0.83 }, { 0.18, 0.71 }, { 0.26, 0.66 }, { 0.35, 0.7 }, { 0.46, 0.84 }, { 0.6, 1.14 }, { 0.78, 1.7 }, { 1, 2.6 } }
	local function wide(y)
		for i = 2, #PROFILE do
			local a, b = PROFILE[i - 1], PROFILE[i]
			if y <= b[1] then
				return a[2] + (b[2] - a[2]) * math.clamp((y - a[1]) / (b[1] - a[1]), 0, 1)
			end
		end
		return 2.6
	end

	---------------------------------------------------------------------------
	-- где сейчас давит, сила 0..1. Только у игрока: небо босса никого не прижимает (нет pin), как и на сервере
	local zones = {}
	function Leaden.weight(pos)
		local w = 0
		for v in zones do
			if v.press > w and V(pos.X - v.g.X, 0, pos.Z - v.g.Z).Magnitude < v.r + 0.5 and math.abs(pos.Y - v.g.Y) < 26 then
				w = v.press
			end
		end
		return w
	end
	-- шаг моба под небом: его вжимает в пол, он ниже и шире. Крупного и босса чуть-чуть. pos: где он стоит. Вернёт места деталей на этот кадр
	function Leaden.stepMob(rig, dt, at, speed, heavy)
		local pos, w = at.Position, Leaden.weight(at.Position) * (heavy and 0.25 or 1)
		rig.flat = w -- мягкий (слайм) плющится сам: у него меняется размер, см. MOVE.blob в Beast
		local cfs = rig:step(dt, at, speed)
		if w > 0.01 and rig.beast ~= "blob" then
			for i, c in cfs do
				local d = c.Position - pos
				cfs[i] = CF(pos + V(d.X * (1 + 0.22 * w), d.Y * (1 - 0.6 * w), d.Z * (1 + 0.22 * w))) * c.Rotation
			end
		end
		return cfs
	end

	---------------------------------------------------------------------------
	-- ПОЛОГ. Живёт сам от замаха до конца, T: секунды от первого щелчка (в замахе меньше нуля)
	local function drape(s, rig, wind, focus)
		local g = ground(s.a)
		local v = { g = g, r = s.r and s.disc and S.Cell * s.disc / 2 or s.r, press = 0, done = 0, rig = rig, at = S.LeadenAt, foot = LEVEL[1] }
		local R = v.r * 0.97
		local at, last = v.at, v.at[#v.at]
		-- в пещере неба мало: ступени ниже
		local roof = kit.room(g + V(0, 1, 0), 60)
		local low = math.clamp((roof - 3) / 24, 0.35, 1)
		local rows, list = {}, {}
		for i = 1, SECTORS do
			local e = { sky = hold("sky" .. i, WHITE, SMOOTH), star = hold("skystar" .. i, WHITE), vein = (not LOW or i % 2 == 0) and hold("skyvein" .. i, VIOLET) or nil, hide = 0, a = (i - 0.5) / SECTORS * TAU, ph = rng:NextNumber(0, TAU) }
			rows[i] = e
			if not e.sky.k then
				-- сетки нет: цвета внутри тоже нет, красим бруски сами
				Forms.paint(e.sky, BED[i % 3 + 1])
			end
			for _, h in { e.sky, e.star, e.vein } do
				table.insert(list, h)
			end
		end
		local falls = {}
		for i = 1, LOW and 5 or 16 do
			falls[i] = { line = Light.line("solid", { bright = 2 }), a = i * 2.4, h = rng:NextNumber(0.02, 0.6), v = rng:NextNumber(0.7, 1.4) }
			table.insert(list, falls[i].line)
		end
		for _, e in rows do
			e.rim = Light.line("solid", { bright = 1.7, n = LOW and 5 or 9 })
			table.insert(list, e.rim)
		end
		local light = lamp(46)
		table.insert(list, light)
		local turn0 = rng:NextNumber(0, TAU)
		zones[v] = true

		-- кого нельзя закрывать: самого героя и своего игрока, если он рядом
		local function heads()
			local out = {}
			if focus and alive(rig) then
				table.insert(out, rig.frames.torso * Vector3.zero)
			end
			local ch = Players.LocalPlayer and Players.LocalPlayer.Character
			local root = ch and ch:FindFirstChild("HumanoidRootPart")
			if root and (root.Position - g).Magnitude < 60 then
				table.insert(out, root.Position)
			end
			return out
		end
		Forms.act(wind + last + 2.1, list, function(t, _, dt)
			if v.live and not v.off then
				-- удар начался: с этого кадра часы неба и ударов одни
				v.off = t - dt
			end
			local T = t - (v.off or wind)
			if T > 0.4 and not v.live or T > last + 0.62 then
				-- удара не было (героя сменили, он погиб) или небо уже всё ушло в землю
				zones[v] = nil
				return true
			end
			-- СТУПЕНИ: подошва разгоняется вниз и бьёт ровно в щелчок, потом упруго дрожит
			local y, flash, n = LEVEL[1] + 30 * (1 - ss(-wind, -0.12, T)) ^ 1.5, 0, 0
			for i, a in at do
				if T > a - DROP then
					local u = T - a
					y = LEVEL[i] + (LEVEL[i + 1] - LEVEL[i]) * math.min(1, (u + DROP) / DROP) ^ 2
					if u > 0 then
						n = i
						flash = math.max(0, 1 - u / 0.3)
						y += i < #at and 1.1 * math.exp(-u * 13) * math.sin(u * 38) - 0.7 * ss(0.1, 0.5, u) or 0
					elseif i > 1 then
						y -= 0.7 * (1 - (u + DROP) / DROP)
					end
				end
			end
			-- тишина перед третьим: небо чуть вздулось и звёзды разгорелись
			local hush = ss(at[2] + 0.28, last - DROP, T) * (1 - math.clamp((T - last + DROP) / DROP, 0, 1))
			y = (y + 1.8 * hush) * low
			v.foot = y
			v.press = not s.pin and 0 or n == 3 and 1 - ss(last + 0.45, last + 0.8, T) or n == 2 and 0.75 or n == 1 and 0.45 or 0
			-- ОБВАЛ: подошва легла на дно, и всё небо стекает в него воронкой: уже, быстрее, с закруткой
			local u = math.max(0, T - last)
			local sink = 330 * math.max(0, u - 0.09) ^ 2
			local tall = math.max(0.3, math.min(TALL * low + 6, roof + 40) * (1 - 0.16 * flash * (u > 0 and 0 or 1) + 0.05 * hush))
			-- верх стекает быстрее низа и уходит под землю раньше, чем ткань погаснет: иначе сбоку торчит обрезанная труба
			tall *= 1 - 0.93 * ss(0.12, 0.45, u)
			local size = R * (u > 0 and 1 - 0.97 * ss(0.06, 0.46, u) or 0.96 + 0.04 * flash - 0.05 * hush)
			-- землю уже проломило: небо опускается вслед за ней, но не до конца, чтобы было видно яму
			v.low = v.low or 0
			local deep = math.min(0, ground(g + V(0, 1, 0)).Y - g.Y)
			v.deep = deep
			v.low += ((u > 0 and deep or 0.55 * deep) - v.low) * math.min(1, dt * (u > 0 and 40 or 7))
			local c = V(g.X, g.Y + v.low + y + (u > 0 and 0.3 or 0) - sink, g.Z)
			local rot = turn0 + t * 0.09 + 0.05 * flash + 9 * u * u
			local cf = CF(c) * ANG(0, rot, 0)
			-- доля между экраном и героем
			for _, e in rows do
				e.want = 0
			end
			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position
			local function clear(p, h, near)
				local a = math.atan2(p.Z, p.X) + rot - 0.42 * h
				for _, e in rows do
					if math.abs((a - e.a + math.pi) % TAU - math.pi) < near then
						e.want = 1
					end
				end
			end
			if eye then
				-- ткань у самой камеры закрыла бы весь экран
				local p = eye - c
				local h = p.Y / tall
				if h > -0.05 and h < 1 and math.abs(V(p.X, 0, p.Z).Magnitude - wide(math.max(0, h)) * size) < 7 then
					clear(p, h, 1.2)
				end
			end
			for _, head in eye and heads() or {} do
				local was
				for q = 0, 1, 0.1 do
					local p = eye:Lerp(head, q) - c
					local h = p.Y / tall
					local d = V(p.X, 0, p.Z).Magnitude / size
					local inn = h > 0 and h < 1 and d < wide(h) + 0.06
					if was ~= nil and inn ~= was then
						clear(p, h, 0.75)
					end
					was = inn
				end
			end
			local bye = ss(last + 0.38, last + 0.47, T)
			for i, e in rows do
				-- прячем сразу: полупрозрачная ткань у камеры красит весь экран
				e.hide = e.want == 1 and 1 or math.max(0, e.hide - dt * 5)
				local tr = math.max(e.hide > 0.97 and 1 or e.hide, bye)
				local at_ = tr < 1 and cf or HIDE
				local z = V(size, tall, size)
				Forms.put(e.sky, at_, z)
				Forms.fade(e.sky, tr)
				-- третий удар: на миг вспыхивают все туманности
				local lit = n == 3 and flash > 0.62
				if lit ~= e.lit then
					e.lit = lit
					Forms.paint(e.sky, e.sky.parts[1].Color, lit and NEON or SMOOTH)
				end
				Forms.put(e.star, at_, z)
				Forms.fade(e.star, tr)
				local tw = 0.5 + 0.5 * math.sin(t * 5 + e.ph)
				Forms.paint(e.star, ORCHID:Lerp(WHITE, math.clamp(0.45 + 0.35 * tw + 0.5 * hush + flash, 0, 1)))
				if e.vein then
					Forms.put(e.vein, at_, z)
					Forms.fade(e.vein, math.max(tr, 0.25 * (1 - flash)))
					Forms.paint(e.vein, NIGHT:Lerp(VIOLET, 0.35 + 0.3 * tw + 0.35 * hush):Lerp(ORCHID, 0.8 * flash))
				end
			end
			-- небо стекает вниз: звёзды срываются и бегут по ткани к земле, на щелчке быстрее
			for i, e in falls do
				e.h -= dt * (0.32 + 0.5 * flash) * e.v * (1 - 0.8 * hush)
				if e.h < 0.02 then
					e.h, e.a, e.v = rng:NextNumber(0.4, 0.62), e.a + 2.4, rng:NextNumber(0.7, 1.4)
				end
				local h0, h1 = e.h, math.min(0.7, e.h + 0.075 * e.v)
				local side = rows[math.floor((e.a) % TAU / TAU * SECTORS) + 1]
				if bye > 0 or side.hide > 0.3 or u > 0 then
					Light.off(e.line)
				else
					local function spot(h)
						return c + round(e.a - rot + 0.42 * h) * size * (wide(h) * 1.08 + 0.02) + V(0, h * tall, 0)
					end
					Light.put(e.line, spot(h0), spot(h1), 0.15, 0.03, i % 3 == 0 and LILAC or ORCHID, 0.1, 1)
				end
			end
			-- кромка подошвы и холодный свет под ней
			local w, glow, r1, half = (0.1 + 0.07 * flash) * (1 - bye), VIOLET:Lerp(ORCHID, flash), size * 1.03, TAU / SECTORS / 2
			local pull = 4 / 3 * math.tan(half / 2) * r1
			for _, e in rows do
				-- у каждой доли своя кромка: доля спряталась, и её край не висит полосой перед камерой
				if e.hide > 0.9 or bye >= 1 then
					Light.off(e.rim)
				else
					local a, b = round(e.a - half - rot), round(e.a + half - rot)
					local o, tr = c + V(0, 0.02 * tall, 0), 0.35 - 0.25 * flash + 0.65 * math.max(bye, e.hide)
					Light.put(e.rim, o + a * r1, o + b * r1, w, w, glow, tr, tr, o + a * r1 + V(-a.Z, 0, a.X) * pull, o + b * r1 - V(-b.Z, 0, b.X) * pull)
				end
			end
			local pow = (0.9 * ss(-wind, 0, T) + 0.5 * n * (n < 3 and 1 or 0) + 2.6 * flash) * (1 - ss(last + 0.1, last + 0.6, T)) * (1 - 0.6 * hush)
			light.put(V(g.X, math.max(g.Y + 2.5, c.Y - 3), g.Z), pow, COLD)
			Fx.keepGlow(0.12 + 0.2 * flash, c)
			if focus then
				Cine.squeeze(T < last and 0.12 * n + 0.42 * hush or 0)
			end
			-- события удара: щелчки, трещины, камни
			while v.live and v.events and v.events[v.done + 1] and T >= v.events[v.done + 1][1] do
				v.done += 1
				v.events[v.done][2]()
			end
			return nil
		end)
		return v
	end

	---------------------------------------------------------------------------
	-- ОТВЕСНЫЕ СТРУИ: падают из подошвы на землю и гаснут в ней. n штук за sec секунд
	local function rain(v, n, sec, fat)
		local turn = rng:NextNumber(0, TAU)
		for i = 1, n do
			local h = Light.line(i % 4 == 0 and "glow" or "solid", { bright = 1.5 })
			local d = round(turn + i * 2.4) * v.r * 0.92 * math.sqrt((i - 0.4) / n)
			local w = (i % 4 == 0 and 1.1 or 0.11) * (fat or 1)
			local p = v.g + d
			Forms.act(0.2, { h }, function(_, q)
				local top = math.max(v.foot, 5)
				local len = 0.5 * top
				local y = (top + len) * (1 - q ^ 1.6) - len
				local floor = v.deep or 0
				Light.put(h, p + V(0, math.max(floor, y), 0), p + V(0, math.max(floor, y + len), 0), w, w * 0.3, i % 2 == 0 and ORCHID or VIOLET, 0.15, 1)
			end, sec * (i - 1) / n)
		end
	end
	-- трещины от края зоны наружу, каждый щелчок длиннее
	local function crack(v, n, long)
		local turn = rng:NextNumber(0, TAU)
		for i = 1, n do
			local a = turn + (i + rng:NextNumber(-0.3, 0.3)) / n * TAU
			local p, l = v.g + round(a) * v.r * 0.98, long * rng:NextNumber(0.6, 1.15)
			if blocks(v.rig, p, 2) then
				continue
			end
			for q = 1, 2 do
				local rot = CFrame.lookAt(Vector3.zero, round(a)).Rotation
				Forms.stay("needle", ground(p) + V(0, 0.16, 0), rot, V(0.34 / q, 0.14, l * 0.9), q == 1 and ORCHID or VIOLET, rng:NextNumber(0.4, 0.6), { grow = 0.08, wait = (q - 1) * 0.04, mat = NEON })
				p += round(a) * l * 0.85
				a += rng:NextNumber(-0.6, 0.6)
				l *= 0.7
			end
		end
	end
	-- камни из-под края: низко, и их тут же вбивает обратно
	local function spit(v, n, speed, size, color, mat)
		for i = 1, n do
			local d = round(i * 2.4 + rng:NextNumber(-0.3, 0.3))
			local p = v.g + d * v.r * rng:NextNumber(0.85, 1.02) + V(0, 0.5, 0)
			if not blocks(v.rig, p, 2.2) then
				Forms.fling("cobble" .. i % 3 + 1, p, d * speed * rng:NextNumber(0.5, 1.1) + V(0, speed * rng:NextNumber(0.3, 0.7), 0), size * rng:NextNumber(0.5, 1.3), shade(color), { mat = mat, g = 210, floor = v.g.Y + 0.2, life = rng:NextNumber(0.6, 1) })
			end
		end
	end

	-- пыль выдавило из-под края: низко, по всему кругу, цвета земли в тени
	local function sweep(v, n, size, color)
		for i = 1, LOW and 4 or 10 do
			local d = round(i / (LOW and 4 or 10) * TAU + 0.3)
			local p = v.g + d * v.r * 0.96 + V(0, 0.4, 0)
			if not blocks(v.rig, p, 3) then
				dust(p, n, size, 9, color:Lerp(NIGHT, 0.4))
			end
		end
	end

	---------------------------------------------------------------------------
	-- ЗАМАХ: воздух темнеет, сверху опускается подошва неба, по земле дрожит крошка
	function Leaden.ready(c, s, wind, heroId, feet, focus)
		c.sky = drape(s, c.rig, wind, focus)
		local v = c.sky
		if focus then
			Cine.night(0.62, wind + 0.5)
			Cine.hold(7, wind + 0.4)
		end
		Fx.heroSound(heroId, "w3", feet)
		local color, mat = kit.stuff(v.g)
		local list, info = {}, {}
		for i = 1, LOW and 5 or 16 do
			local at = v.g + round(i * 2.4) * v.r * 0.95 * math.sqrt(i / (LOW and 5 or 16))
			if not blocks(c.rig, at, 2) then
				local z = rng:NextNumber(0.35, 0.95)
				table.insert(list, hold("cobble" .. i % 3 + 1, shade(color), mat))
				table.insert(info, { base = lie(at, wind + 0.5), z = z, rot = spun(), ph = rng:NextNumber(0, TAU) })
			end
		end
		Forms.act(wind + 0.35, list, function(t)
			-- чем ниже небо, тем мельче дрожь; на щелчке крошку расплющило
			local q = math.min(1, t / wind)
			local squash = 1 - 0.85 * ss(0, 0.05, t - wind)
			for i, h in list do
				local e = info[i]
				local z = e.z * ss(0, 0.2, q) * (1 - ss(0.2, 0.35, t - wind))
				local hop = math.abs(math.sin(t * (16 + 10 * q) + e.ph)) * 0.45 * (1 - 0.7 * q) * squash
				Forms.put(h, CF(e.base.p + V(0, hop + z * 0.3 * squash, 0)) * e.rot, V(z, z * squash, z))
			end
		end)
	end

	---------------------------------------------------------------------------
	function Leaden.burst(shapes, c, heroId, focus)
		local s = shapes[1]
		local rig = c and c.rig
		local v = c and c.sky or drape(s, rig, 0, focus)
		local g, r = v.g, v.r
		local AT, last = S.LeadenAt, S.LeadenAt[#S.LeadenAt]
		local color, mat = kit.stuff(g)
		if focus then
			Fx.sync(last) -- стоп-кадры не задержат обвал: урон идёт по часам сервера
			Cine.night(0.66, last + 0.8)
			Cine.hold(8, last + 0.35)
		end
		local function me()
			return alive(rig) and rig.frames.root * Vector3.zero or nil
		end
		-- ЗЕМЛЯ: круг столбиков садится ступенями, соседи только наклоняются внутрь
		local n = s.disc or math.max(3, math.floor(r / 3 + 0.5))
		local inner = {}
		for _, d in S.disc(n) do
			inner[d[1] * 100 + d[2]] = true
		end
		local free = last + S.LeadenFree
		lib.sag(g, 0, n // 2 + (LOW and 1 or 2), DEEP, nil, { dark = true, me = me, life = free + 0.7, fall = function(_, x, z)
			return inner[x * 100 + z] and 1 or 0.22
		end, down = function(t)
			local deep = 0
			for i, at in AT do
				deep += STEP[i] * Forms.over((t - at) / 0.09) + (i < 3 and 0.05 * ss(at + 0.1, at + 0.5, t) or 0)
			end
			deep += 0.16 * Forms.over((t - last - S.LeadenPush) / 0.1)
			return deep * (1 - ss(free, free + 0.6, t))
		end })

		-- ЩЕЛЧОК У РУКОЯТИ: клинок вышел на палец и вошёл обратно
		local function click(i)
			if alive(rig) then
				Light.flare(function()
					-- чуть вперёд от рукояти и к экрану, иначе щелчок закроют плечо и плащ
					local at, cam = alive(rig) and hand(rig, "R", 1.7) or nil, workspace.CurrentCamera
					return at and cam and at + ((cam.CFrame.Position - at).Unit + rig.frames.root.LookVector * 1.5) * rig.scale or at
				end, (1.5 + 0.45 * i) * rig.scale, VIOLET, 0.2, { long = 0.5 + 0.25 * i })
			end
		end
		v.events = {
			{ 0, function()
				click(1)
				lib.nudge(g, 0.35, 0.03, focus)
				rain(v, LOW and 4 or 12, 0.08)
				crack(v, LOW and 4 or 8, 3)
				spit(v, LOW and 4 or 10, 18, 1, color, mat)
				sweep(v, 1, 1.2, color)
			end },
			{ 0.2, function()
				rain(v, LOW and 2 or 7, 0.26, 0.8)
			end },
			{ AT[2], function()
				click(2)
				Fx.heroSound(heroId, "k3", g, 0.9)
				lib.nudge(g, 0.55, 0.04, focus)
				rain(v, LOW and 5 or 16, 0.08)
				crack(v, LOW and 5 or 11, 5)
				spit(v, LOW and 5 or 14, 24, 1.3, color, mat)
				sweep(v, 2, 1.5, color)
			end },
			{ AT[2] + 0.2, function()
				rain(v, LOW and 2 or 8, 0.24, 0.8)
			end },
			{ AT[2] + 0.32, function()
				Fx.heroSound(heroId, "x3", g)
			end },
			{ last, function()
				-- ГЛАВНЫЙ МИГ: небо легло на землю всей тяжестью
				click(3)
				Fx.heroSound(heroId, "h3", g)
				Fx.addShake(0.6, g)
				rain(v, LOW and 6 or 18, 0.1, 1.3)
				crack(v, LOW and 6 or 14, 7)
				slabs(g, r, 1.1, rig, color, mat, nil, { { 1, LOW and 7 or 12, 0.62, -0.2 } })
				spit(v, LOW and 8 or 24, 34, 1.7, color, mat)
				sweep(v, 3, 2, color)
				Light.ripple(CF(g + V(0, 0.5, 0)), r, r * 1.35, 0.17, VIOLET, 0.38, { bright = 1.1 })
				-- НЕБО НА ДНЕ: каждый блок стал куском неба со звёздами, гаснут от края к середине
				for i, d in S.disc(n) do
					local far = math.sqrt(d[1] ^ 2 + d[2] ^ 2) / (n / 2)
					local spot, y, look = g + V(d[1] * S.Cell, 1, d[2] * S.Cell), nil, 0
					local tile, bed = hold("cube1", BED[i % 3 + 1], SMOOTH), (not LOW or i % 2 == 0) and hold("starbed" .. i % 3 + 1, WHITE) or nil
					local side, gone = ANG(0, rng:NextInteger(0, 3) * math.pi / 2, 0), 0.75 + 0.55 * (1 - far) + rng:NextNumber(0, 0.1)
					Forms.act(gone + 0.3, { tile, bed }, function(t, _, dt)
						-- блок сломали: кусок неба сразу падает ниже, быстрее героя, иначе накроет его сверху
						if t >= look then
							look = t + (LOW and 0.15 or 0.08)
							v.beds = v.beds or {}
							v.beds[i] = ground(spot).Y
						end
						y = y and math.max(v.beds[i], y - 160 * dt) or v.beds[i]
						local at = V(spot.X, y, spot.Z)
						local q = ss(gone, gone + 0.28, t)
						local z = (S.Cell - 0.12) * (1 - q)
						Forms.put(tile, CF(at + V(0, 0.08, 0)), V(z, 0.16, z))
						if bed then
							Forms.put(bed, CF(at + V(0, 0.2, 0)) * side, V(z, 1.4, z))
							Forms.paint(bed, WHITE:Lerp(ORCHID, 0.5 + 0.5 * math.sin(t * 7 + i)))
						end
					end)
				end
			end },
			{ last + 0.03, function()
				-- стоп-кадр чуть позже касания: на экране уже лежит небо и встали плиты, ладонь на полу
				lib.nudge(g, 1.05, 0.09, focus)
			end },
			{ last + S.LeadenPush, function()
				Fx.heroSound(heroId, "b2", g, 0.7)
				Fx.addShake(0.45, g)
				sweep(v, 2, 1.6, color)
				crumbs(g + V(0, 1, 0), LOW and 3 or 10, r * 0.8, 9, 0.7, color, mat, g.Y + (v.deep or 0) + 0.2)
			end },
		}
		v.live = true
	end

	-- что ещё живо (для тестов)
	function Leaden.count()
		local n = 0
		for _ in zones do
			n += 1
		end
		return n
	end
	return Leaden
end
