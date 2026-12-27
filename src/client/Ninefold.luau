-- NINEFOLD WRATH (F у Tazo): герой поднимается над землёй, и из него выходит дух: два рогатых лица по бокам и ещё шесть рук с катанами.
-- Вместе с тремя мечами героя их девять. Восемь разрезов ложатся звездой и висят тонкими щелями, потом все мечи сходятся над головой,
-- и девятый удар раскрывает их разом. Без катсцены: камера у игрока, на экране только короткая ночь.
-- Дух: модель OniMesh (assets/models/oni), лицо и рука. Руки ставит обратный расчёт по точке кисти, как в Rig.hands.
return function(Fx, part, tween, Blade, T)
	local kit, Forms, Cine, Light, Creature = Blade.kit, Fx.Forms, Fx.Cine, Fx.Light, Fx.Creature
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local UP, PI, TAU, ss = Vector3.yAxis, math.pi, math.pi * 2, Forms.ss
	local LOW, HIDE, when, hold, flat = T.LOW, T.HIDE, T.when, T.hold, T.flat
	local WHITE, INK, NIGHT, VIOLET, PINK, RED = hex("FFFFFF"), hex("08040F"), hex("1B0833"), hex("9A2BFF"), hex("F0B8FF"), hex("FF1F3D")
	local kind = Creature.load("OniMesh")
	local LAST = Shapes.NineLast

	-- ЧЁРНАЯ МОЛНИЯ с красной каймой: от a к b, дважды меняет рисунок
	local function fury(a, b, fat, life, wait)
		local d = b - a
		local len = d.Magnitude
		if len < 0.2 then
			return
		end
		local list, step = {}, -1
		Forms.act(life, list, function(t, k)
			local now = math.floor(k * 3)
			if now ~= step then
				step = now
				for _, h in ipairs(list) do
					Forms.give(h)
				end
				local v = rng:NextInteger(1, 3)
				list[1] = Forms.take("furyrim" .. v, RED, NEON, 0)
				list[2] = Forms.take("fury" .. v, INK, SMOOTH, 0)
			end
			local cam = workspace.CurrentCamera
			local y = d / len
			local n = (cam and cam.CFrame.Position or a + V(0, 0, 9)) - a
			n = (n - y * n:Dot(y))
			n = n.Magnitude > 0.05 and n.Unit or y:Cross(Vector3.xAxis).Unit
			local cf = CFrame.fromMatrix(a, y:Cross(n), y, n) * ANG(0, step % 2 * PI, 0)
			-- у самой камеры тоньше, иначе одна молния закрывает пол-экрана
			local near = cam and math.clamp(((a + b) * 0.5 - cam.CFrame.Position).Magnitude / 28, 0.25, 1) or 1
			local w = len * fat * 0.75 * near * (1 - 0.7 * k)
			Forms.put(list[1], cf, V(w * 1.5, len, w * 1.2))
			Forms.put(list[2], cf * CF(0, 0, step % 2 == 0 and 0.06 or -0.06), V(w, len, w * 2))
		end, wait)
	end
	-- ЯЗЫК ДУШИ: растёт из точки вверх, загибается, тает
	local function soul(at, dir, tall, life, o)
		o = o or {}
		local v = rng:NextInteger(1, 2)
		local back, front = hold(Forms.take("soul" .. v, LOW and o.small and (o.color or VIOLET) or o.dark or NIGHT, LOW and o.small and NEON or SMOOTH, 0)), not (LOW and o.small) and hold(Forms.take("soul" .. v, o.color or VIOLET, NEON, 0)) or nil
		local turn, sway = rng:NextNumber(-0.25, 0.25), rng:NextNumber(0, TAU)
		Forms.act(life, { back, front }, function(t, k)
			local p = typeof(at) == "function" and at() or at
			if not p then
				return true
			end
			local cam = workspace.CurrentCamera
			local n = flat((cam and cam.CFrame.Position or p + V(0, 0, 9)) - p)
			local y = (dir + n:Cross(UP) * 0.16 * math.sin(t * 9 + sway)).Unit
			local x = y:Cross(n).Unit
			local cf = CFrame.fromMatrix(p + dir * (o.speed or 3) * t, x, y) * ANG(0, 0, turn)
			local h = tall * Forms.over(ss(0, 0.35, k)) * (1 - 0.35 * ss(0.5, 1, k))
			local w = tall * (o.wide or 0.8) * ss(0, 0.2, k) * (1 - ss(0.35, 1, k)) + 0.02
			Forms.put(back, cf * CF(0, 0, -0.12), V(w * 1.15, h * 1.05, w))
			if front then
				Forms.put(front, cf * CF(0, 0.05 * h, 0.1), V(w * 0.55, h * 0.8, w * 0.6))
			end
		end, o.wait)
	end

	---------------------------------------------------------------------------
	-- ДУХ
	local UPPER, FORE = 1.8, 1.7 -- плечо до локтя, локоть до кисти в модели
	-- рука по точке кисти: s сустав плеча, h кисть, pole куда смотрит локоть. blade: куда смотрит клинок
	local function arm(J, side, s, h, pole, blade, k)
		local d = h - s
		local L1, L2 = UPPER * k, FORE * k
		local far = math.clamp(d.Magnitude, 0.3 * k, L1 + L2 - 0.02)
		local dir = d.Magnitude > 0.01 and d.Unit or -UP
		local a = (far * far + L1 * L1 - L2 * L2) / (2 * far)
		local n = pole - dir * pole:Dot(dir)
		n = n.Magnitude > 0.05 and n.Unit or dir:Cross(Vector3.zAxis).Unit
		local e = s + dir * a + n * math.sqrt(math.max(0, L1 * L1 - a * a))
		local w = s + dir * far
		-- сустав висит вниз: ось Y против кости, локтем (Z) назад
		local function bone(from, to)
			local y = (from - to).Unit
			local x = y:Cross(n)
			x = x.Magnitude > 0.05 and x.Unit or y:Cross(Vector3.xAxis).Unit
			return CFrame.fromMatrix(from, x, y)
		end
		J["arm" .. side], J["fore" .. side] = bone(s, e), bone(e, w)
		local grip = kit.look(w, blade)
		J["fist" .. side], J.blade = grip * ANG(0, 0, 0), grip * CF(0, -0.1 * k, 0)
	end
	-- шесть рук. rest: где кисть в покое и куда смотрит меч { вправо, вверх, назад }, sh: плечо. Правая сторона, левая зеркально
	local ARMS = {
		{ sh = V(1.75, 1.35, -0.55), rest = V(3.3, 3.75, -0.5), aim = V(0.5, 1, -0.05) },
		{ sh = V(2.05, 0.65, -0.6), rest = V(4.7, 1.5, -0.6), aim = V(1, 0.45, -0.15) },
		{ sh = V(1.85, -0.05, -0.6), rest = V(4.1, -1.35, -0.8), aim = V(0.95, -0.45, -0.3) },
	}
	local function flip(v, s)
		return V(v.X * s, v.Y, v.Z)
	end

	local function wind(c, shapes)
		local rig, w, d = c.rig, c.windT, flat(c.d)
		local last, rise = w + LAST, w * 0.72 -- rise: дух вырвался
		local heads, arms = {}, {}
		for i, s in { -1, 1 } do
			heads[i] = { s = s, c = Creature.new(kind, { head = true }) }
		end
		for i = 1, LOW and 2 or 3 do
			for _, s in { -1, 1 } do
				local L = s < 0 and "L" or "R"
				table.insert(arms, { s = s, i = i, side = L, p = ARMS[i], c = Creature.new(kind, { ["arm" .. L] = true, ["fore" .. L] = true, ["fist" .. L] = true, blade = true }), h = nil, b = nil })
			end
		end
		-- какая рука ведёт какой разрез
		local turn = {}
		for k = 1, 8 do
			turn[k] = arms[(k - 1) % #arms + 1]
		end
		local cuts = {}
		for _, sh in shapes do
			if sh.cut and sh.cut < 9 then
				cuts[sh.cut] = sh
			end
		end
		local dead = false
		local function kill()
			if not dead then
				dead = true
				for _, o in heads do
					Creature.drop(o.c)
				end
				for _, o in arms do
					Creature.drop(o.c)
				end
			end
		end
		local function live()
			return not rig.dead and rig.dancing == c.dance
		end
		local over = last + 0.62
		local size = 1.5 * rig.scale
		local J, one = {}, V(size, size, size)
		local spot -- грудь героя: дух держится за неё
		Forms.act(over + 0.1, {}, function(t, _, dt)
			if dead then
				return true
			end
			local torso = rig.frames.torso
			if rig.dead or not torso or t > over or t < last and not live() then
				kill()
				return true
			end
			local q = torso.Position
			spot = spot and spot:Lerp(q, math.min(1, dt * 16)) or q
			local grow = Forms.over(ss(rise - 0.03, rise + 0.2, t))
			local out = ss(last + 0.22, over, t)
			if grow < 0.02 then
				for _, list in { heads, arms } do
					for _, o in list do
						Creature.pose(o.c, setmetatable({}, { __index = function()
							return HIDE
						end }), function()
							return Vector3.zero
						end, 1)
					end
				end
				return
			end
			-- плечи и лица расставлены широко, коридор посередине пустой: героя видно со спины
			local base = CFrame.lookAt(spot, spot + d) + UP * 0.5 * size
			local breathe = 0.12 * math.sin(t * 7)
			local gather = ss(w + Shapes.nineAt(8) + 0.05, last - 0.16, t) -- мечи сходятся над головой
			local chop = ss(last - 0.05, last + 0.03, t)
			local k = size * grow
			local tr = 0.12 + 0.88 * out
			local shake = (t > last - 0.3 and t < last - 0.05) and 0.05 or 0
			for i, o in heads do
				local at = base * CF(o.s * (2.05 + 0.2 * chop) * k, (2.35 + breathe * 0.4 + 0.3 * gather - 0.7 * chop) * k, (-0.5 - 0.9 * chop) * k)
				-- в профиль наружу и чуть назад: лицо видно и со спины. На последнем ударе оба смотрят вперёд
				local yaw = -o.s * (1.95 - 1.5 * math.max(gather * 0.35, chop))
				J.head = at * ANG(0, yaw, 0) * ANG(0.1 * math.sin(t * 6 + i) + 0.22 * gather - 0.35 * chop, 0, 0) * CF(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), 0)
				local hk = V(k, k, k) * 0.98
				Creature.pose(o.c, J, function()
					return hk
				end, tr)
			end
			for n, o in arms do
				local p = o.p
				local sway = V(0.12 * math.sin(t * 5 + n), 0.14 * math.sin(t * 6.3 + n * 1.7), 0)
				-- раскрываются из-за спины веером, по очереди
				local open = Forms.over(ss(rise + 0.015 * n, rise + 0.17 + 0.02 * n, t))
				local h = flip(p.sh, o.s):Lerp(flip(p.rest, o.s) + sway, open)
				local b = flip(V(0.2, 1, 0.5), o.s):Lerp(flip(p.aim, o.s), open)
				local speed = 13
				-- свой разрез: занёс, провёл сквозь, вернулся
				for m = 1, 8 do
					if turn[m] == o then
						local u = t - (w + Shapes.nineAt(m))
						if u > -0.16 and u < 0.26 then
							speed = 60
							local sh = cuts[m]
							local v = sh and base:VectorToObjectSpace(sh.v) or V(1, 0, 0)
							v = V(v.X, v.Y, 0).Magnitude > 0.1 and V(v.X, v.Y, 0).Unit or V(0, 1, 0)
							if v.X * o.s < 0 then
								v = -v -- от своей стороны к чужой
							end
							local go = ss(-0.035, 0.05, u)
							local along = 1 - 2 * go
							h = V(o.s * 1.5, 0.7, -0.4) + v * 2.6 * along + V(0, 0, -1.2 - 2.0 * math.sin(go * PI))
							b = (v * (along * 1.1) + V(0, 0, -0.35 - math.sin(go * PI))).Unit
						end
					end
				end
				if gather > 0 then
					speed = 30
					-- над головой плотным веером, остриями вверх и назад
					local fan = (p.sh.Y - 0.35) * 1.2
					h = h:Lerp(V(o.s * (0.75 + 0.5 * o.i), 4.0 - 0.35 * o.i, -0.1), gather)
					b = b:Lerp(V(o.s * (0.12 + 0.26 * o.i), 0.95, 0.42 + 0.1 * fan), gather)
				end
				if chop > 0 then
					speed = 90
					h = h:Lerp(V(o.s * (0.9 + 0.55 * o.i), 0.1 - 0.35 * o.i, -3.1), chop)
					b = b:Lerp(V(o.s * (0.05 + 0.16 * o.i), -0.5, -0.9), chop)
				end
				local f = math.min(1, dt * speed)
				o.h = o.h and o.h:Lerp(h, f) or h
				o.b = o.b and o.b:Lerp(b.Unit, f) or b.Unit
				local aim = base:VectorToWorldSpace(o.b.Magnitude > 0.05 and o.b.Unit or b.Unit)
				local S = base * (flip(p.sh, o.s) * k)
				arm(J, o.side, S, base * (o.h * k), base:VectorToWorldSpace(V(o.s, -0.6, -0.15)), aim, k)
				local s3, long = V(k, k, k) * 0.86, V(k, k, k) * 1.15
				Creature.pose(o.c, J, function(def)
					return def.joint == "blade" and long or def.joint:sub(1, 4) == "fist" and s3 or V(k * 0.86, k, k * 0.86)
				end, tr)
				o.tip = J.blade * CF(0, 0.4 * k, -4.6 * k)
			end
		end)

		-- НОЧЬ и аура
		if c.focus then
			when(w * 0.12, function()
				if live() then
					Cine.night(0.5, last - w * 0.12 + 0.3, hex("170A2A"))
				end
			end)
		end
		-- камешки поднимаются, пока он копит
		for i = 1, LOW and 5 or 14 do
			when(w * 0.15 + i * 0.03, function()
				local o = V(math.cos(i * 2.4), 0, math.sin(i * 2.4)) * rng:NextNumber(2, 5.5)
				local g = live() and kit.ground(c.stand.Position + o + UP * 2, 12)
				if g then
					local color, mat = kit.stuff(g)
					Forms.fling("cobble" .. i % 3 + 1, g + UP * 0.3, UP * rng:NextNumber(4, 9), rng:NextNumber(0.25, 0.7), color:Lerp(NIGHT, 0.2), { mat = mat, g = -3, drag = 1.5, spin = 5, life = rng:NextNumber(0.6, 1) })
				end
			end)
		end
		-- языки тёмного пламени вокруг ног и за спиной, пока дух жив
		local function ring(n, tall, far, life)
			for i = 1, n do
				local q = i / n * TAU + rng:NextNumber(-0.2, 0.2)
				local o = V(math.cos(q), 0, math.sin(q))
				-- со стороны камеры ниже
				local cam = workspace.CurrentCamera
				local near = cam and math.max(0, o:Dot(flat(cam.CFrame.Position - c.stand.Position))) or 0
				soul(function()
					local stand = rig.frames.root
					return stand and stand.Position + o * far * rig.scale + UP * 0.1 or nil
				end, UP + o * 0.18, tall * (1 - 0.82 * near) * rng:NextNumber(0.75, 1.15) * rig.scale, life * rng:NextNumber(0.8, 1.1), { small = true, speed = 2 })
			end
		end
		for i = 0, LOW and 3 or 7 do
			when(w * 0.2 + i * 0.24, function()
				if live() and w * 0.2 + i * 0.24 < last then
					ring(LOW and 3 or 7, i == 0 and 2.4 or 5, 1.7, 0.5)
				end
			end)
		end
		-- молнии по духу и в землю
		for i = 1, LOW and 4 or 11 do
			when(rise + i * 0.11, function()
				if not live() or not spot then
					return
				end
				local o = arms[rng:NextInteger(1, #arms)]
				if i % 2 == 0 and o.tip then
					local p = o.tip.Position
					fury(p, p + (p - spot).Unit * rng:NextNumber(2, 4) + UP * rng:NextNumber(-1, 2.5), 0.9, 0.16)
				else
					-- с клинка в землю сбоку: через героя не проходит
					local p = o.tip and o.tip.Position or spot + UP * 3
					local g = kit.ground(p + V(p.X - spot.X, 0, p.Z - spot.Z) * rng:NextNumber(0.1, 0.5) + V(rng:NextNumber(-2, 2), 2, rng:NextNumber(-2, 2)), 20)
					if g then
						fury(p, g, 0.6, 0.17)
						kit.light(g + UP, RED, 14, 1.6, 0.16)
					end
				end
			end)
		end
		-- ВЫРВАЛСЯ
		when(rise, function()
			if not live() then
				return
			end
			local p = T.heart(rig) or c.stand.Position
			Light.flare(p + UP * 1.5 + d * 2.5, 9 * rig.scale, VIOLET, 0.22, { long = 1.8 })
			Light.ripple(CF(c.stand.Position - UP * 0.4), 1, 9 * rig.scale, 1, VIOLET, 0.4, { bright = 1.6 })
			Light.ripple(CF(c.stand.Position - UP * 0.2), 0.5, 6 * rig.scale, 0.5, RED, 0.34, { bright = 1.6, wait = 0.05 })
			kit.light(p, VIOLET, 46, 5, 0.5)
			local g = kit.ground(p, 14)
			if g then
				Forms.cracks(g, 8, 7, 1.8, INK, VIOLET)
			end
			ring(LOW and 5 or 12, 7.5, 1.3, 0.62)
			Fx.addShake(0.45, p)
			Fx.heroSound(c.heroId, "g4", p)
			if c.focus then
				Cine.punch(-5)
			end
		end)
	end

	---------------------------------------------------------------------------
	-- РАЗРЕЗЫ
	local function burst(shapes, c, heroId, focus)
		local rig = c and c.rig
		local last = shapes[#shapes]
		local d, mid = last.d, last.c
		local steep = d.Y < -0.7
		local view = steep and T.facing(d) or flat(d)
		local side = view:Cross(UP).Unit
		local up = side:Cross(view).Unit
		local g = kit.ground(mid + UP * 5, 24)
		local R = (shapes[1].b - shapes[1].a).Magnitude / 2 -- половина длины разреза
		local k = R / 7
		local high = math.min(6.8 * k, kit.room(mid, 14) * 0.6 + 1)
		local p = g and V(mid.X, math.max(mid.Y, g.Y + (steep and 2.6 or high)), mid.Z) or mid
		local sink = steep and T.sinker(rig, 2.5) or nil
		local function off()
			return rig and rig.dead
		end
		local lines = {}
		for i = 1, #shapes - 1 do
			local s = shapes[i]
			local a = Shapes.NineTurn[s.cut] * PI / 8
			local v = side * math.cos(a) + up * math.sin(a)
			if s.cut % 2 == 0 then
				v = -v
			end
			lines[i] = v
			local red = i % 4 == 0
			when(s.t - 0.03, function()
				if off() then
					return
				end
				-- пронёсся и остался щелью ждать девятого
				local t0 = s.t - 0.03
				local shift = view * (i % 3 - 1) * 0.35
				T.brush(p + shift, v, -view, R * 0.85, 0.85 * k, { color = red and RED or VIOLET, dark = INK, core = PINK, life = 0.16, draw = 0.05, sink = sink, small = true })
				T.brush(p + shift, v, -view, R * 1.12, 1.5 * k, { color = red and RED or VIOLET, dark = INK, core = PINK, life = 0.5, draw = 0.07, wait = 0, thin = 0.24, open = LAST - t0 + 0.02 * (i % 3), sink = sink, rig = rig })
				Fx.addShake(0.14, p)
				if i % 2 == 1 then
					Fx.heroSound(heroId, "x4", p, 0.94 + 0.03 * i)
				end
				if not LOW or i % 2 == 0 then
					local e = p + v * R * 0.8
					Light.flare(e, 3.4 * k, red and RED or PINK, 0.14)
				end
			end)
		end
		-- ТИШИНА: воздух стягивается к середине
		when(shapes[#shapes - 1].t + 0.12, function()
			if off() then
				return
			end
			local h = Light.hoop("solid", { bright = 1.6 })
			local time = LAST - shapes[#shapes - 1].t - 0.16
			local face = CFrame.lookAt(p, p + view) * ANG(PI / 2, 0, 0)
			Forms.act(time, { h }, function(_, u)
				Light.putHoop(h, face, 0.4 + R * 1.2 * (1 - u) ^ 2, 0.1 + 0.25 * u, u > 0.6 and RED or VIOLET, 0.6 - 0.5 * u)
			end)
			Fx.heroSound(heroId, "c4", p)
		end)

		-- ДЕВЯТЫЙ: серп от героя сквозь середину
		local a, b = last.a, last.b
		local FLY = 0.12
		when(LAST - FLY * 0.8, function()
			if off() then
				return
			end
			local from = a + d * 2.5 -- с вытянутых рук, а не через героя
			local to = b + d * 2
			if not steep then
				local lift = UP * math.max(0, p.Y - mid.Y)
				from, to = from + lift * 0.5, to + lift * 0.6
			else
				from, to = p + view * 2 + up * 6, p + view * 2 - up * 4 -- за героем, сверху вниз
			end
			local go = (to - from).Unit
			local x = go:Cross((side + up * 0.62).Unit).Unit -- чуть завален: ровно по вертикали со спины видно одно ребро
			local rot = CFrame.fromMatrix(Vector3.zero, x, (-go):Cross(x), -go)
			local len = (to - from).Magnitude
			local big = steep and 0 or 10.5 * k -- вниз серпа нет: с камеры над ямой он ложится на весь экран, там бьёт столб
			local list = { hold(Forms.take("gale1", VIOLET, NEON, 0)), hold(Forms.take("galeedge1", WHITE, NEON, 0)), hold(Forms.take("gale1", INK, SMOOTH, 0)), not LOW and hold(Forms.take("gale1", RED, NEON, 0)) or nil }
			Forms.act(FLY + 0.3, list, function(t)
				local u, out = math.min(1, t / FLY), ss(FLY, FLY + 0.3, t)
				local r = big * (0.7 + 0.3 * u) * (1 + 0.2 * out)
				local at = rot + from + go * (len * u + 5 * out - r * 0.75)
				local fat = r * 1.9 * (1 - out) + 0.02
				if big == 0 then
					return true
				end
				Forms.put(list[1], at, V(r, fat, r))
				Forms.put(list[2], at, V(r * 1.01, fat * 1.25, r * 1.01))
				Forms.put(list[3], at * CF(0, 0, r * 0.16), V(r * 1.1, fat * 1.15, r * 1.05))
				if list[4] then
					Forms.put(list[4], at * CF(0, 0, r * 0.34), V(r * 0.96, fat * 0.8, r * 0.94))
				end
			end)
			T.cutBlocks({ last }, { { p = p, n = side } }, a, d, (b - a).Magnitude, VIOLET, FLY)
			when(FLY * 0.6, function()
				-- ВСЁ РАСКРЫЛОСЬ
				local lift = sink and sink() or 0
				local at = p + V(0, lift, 0)
				T.brush(at - view * 0.4, up, -view, R * 1.35, 2.5 * k, { color = VIOLET, dark = INK, life = 0.62, draw = 0.04, v = 1, sink = sink })
				Forms.glint(steep and at + view * 1.5 or at - view, (steep and 7 or 13) * k, WHITE, 0.24)
				Light.flare(steep and at + view * 1.5 or at, (steep and 9 or 18) * k, PINK, 0.28, { long = 1.8 })
				local face = CFrame.lookAt(at, at + view) * ANG(PI / 2, 0, 0)
				Light.ripple(face, 1.5, 14 * k, 1.1, WHITE, 0.4, { bright = 1.8 })
				Light.ripple(face, 1, 11 * k, 1.6, RED, 0.46, { bright = 1.5, wait = 0.05 })
				kit.light(at, VIOLET, 60, 8, 0.6)
				for i = 1, LOW and 3 or 10 do
					local q = i * 2.4
					local v = side * math.cos(q) + up * math.sin(q)
					fury(at + v * 1.5, at + v * rng:NextNumber(8, 13) * k, 0.55, rng:NextNumber(0.2, 0.36), 0.02 * (i % 4))
				end
				for i = 1, LOW and 4 or 14 do
					local q = i / (LOW and 4 or 14) * TAU
					local v = side * math.cos(q) + up * math.sin(q)
					soul(at + v * 2.2 * k, v, rng:NextNumber(5, 8.5) * k, rng:NextNumber(0.42, 0.66), { speed = 9, wide = 0.75, small = true, color = i % 3 == 0 and RED or VIOLET })
				end
				-- из каждой щели иглы
				for i, v in lines do
					local out = v:Cross(view).Unit
					for q = 1, LOW and i % 2 or 4 do
						local s = at + v * rng:NextNumber(-0.85, 0.85) * R
						local w = (out * (q % 2 * 2 - 1) + v * rng:NextNumber(-0.3, 0.3) - view * rng:NextNumber(0, 0.4)).Unit
						Forms.fling("needle", s, w * rng:NextNumber(36, 74), V(0.22, 0.22, rng:NextNumber(2.6, 6)), (q + i) % 3 == 0 and PINK or (q + i) % 3 == 1 and RED or VIOLET, { mat = NEON, g = 0, drag = 4.5, cf = kit.look(s, w), spin = 0.001, life = rng:NextNumber(0.26, 0.46) })
					end
				end
				local land = T.debris(steep and at or a + d * (mid - a).Magnitude, d, 28, 38)
				if land then
					Forms.cracks(land, 11, 11 * k, 2, INK, VIOLET)
				end
				Fx.addShake(0.85, at)
				Fx.heroSound(heroId, "k4", at)
				T.stop(focus, 0.12, 11)
			end)
		end)
	end

	return { wind = wind, burst = burst }
end
