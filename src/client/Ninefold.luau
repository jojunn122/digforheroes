-- NINEFOLD WRATH (F у Tazo). Рубит сам Tazo, дух это его сила. Ступени: глыбы поднимаются, небо чернеет, тучи закручивает над головой; герой взлетает, и над ним из пламени встаёт дух
-- с дом высотой: три рогатых лица и шесть рук с катанами, за ним крутится венец. Tazo срывается к цели и восемь раз проносится сквозь неё (warp), на конце каждого разреза остаётся
-- его светящийся силуэт (echo), дух из-за цели бьёт следом, на долю секунды позже. Сальто назад: силуэты слетаются в его мечи, они вырастают в один огромный клинок света,
-- дух заносит шесть своих. Девятый удар: клинок героя и мечи духа падают вместе, щели раскрываются разом, земля и тучи расколоты наискось.
-- Без катсцены: камера только отъезжает (Cine.pull), крутит её игрок. Персонаж всё это время стоит на месте, мелькает только его вид.
-- Дух: модель OniMesh (assets/models/oni). Грудь с рёбрами и красным сердцем, лохмотья вместо ног, лицо с отдельной челюстью, рука.
-- Челюсть живая: скалится, щёлкает на каждом разрезе, ревёт, когда вырвался, и на девятом. Руки ставит обратный расчёт по точке кисти, как в Rig.hands.
return function(Fx, part, tween, Blade, T)
	local kit, Forms, Cine, Light, Creature = Blade.kit, Fx.Forms, Fx.Cine, Fx.Light, Fx.Creature
	local Shapes = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local rng = Random.new()
	local hex = Color3.fromHex
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local NEON, SMOOTH = Enum.Material.Neon, Enum.Material.SmoothPlastic
	local UP, PI, TAU, ss = Vector3.yAxis, math.pi, math.pi * 2, Forms.ss
	local LOW, HIDE, when, hold, flat = T.LOW, T.HIDE, T.when, T.hold, T.flat
	local WHITE, INK, NIGHT, VIOLET, PINK, RED, ORCHID = hex("FFFFFF"), hex("08040F"), hex("1B0833"), hex("9A2BFF"), hex("F0B8FF"), hex("FF1F3D"), hex("C04DFF")
	local kind = Creature.load("OniMesh")
	local LAST = Shapes.NineLast
	local Havoc = T.Havoc
	local FAR, TILT = 18, 12 -- на сколько отъезжает камера и на сколько градусов поднимает взгляд
	local GIANT = 3 -- во сколько раз дух больше героя
	local LAG = 0.04 -- на сколько секунд дух отстаёт от героя: повторяет за ним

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
	-- шесть рук. rest: где кисть в покое и куда смотрит меч { вправо, вверх, назад }, sh: плечо без груди, own: плечо на груди. Правая сторона, левая зеркально
	local ARMS = {
		{ sh = V(1.75, 1.35, -0.55), own = V(1.6, 1.05, 0), rest = V(3.3, 3.75, -0.5), aim = V(0.5, 1, -0.05) },
		{ sh = V(2.05, 0.65, -0.6), own = V(1.75, 0.6, 0.1), rest = V(4.7, 1.5, -0.6), aim = V(1, 0.45, -0.15) },
		{ sh = V(1.85, -0.05, -0.6), own = V(1.6, 0.05, 0.1), rest = V(4.1, -1.35, -0.8), aim = V(0.95, -0.45, -0.3) },
	}
	local function flip(v, s)
		return V(v.X * s, v.Y, v.Z)
	end

	---------------------------------------------------------------------------
	-- СЦЕНА УДАРА: где звезда разрезов и какого она размера. Считаем один раз: по ней летит герой, бьёт дух и рисуются щели
	local function stage(shapes)
		local last = shapes[#shapes]
		local d, mid = last.d, last.c
		local steep = d.Y < -0.7
		local view = steep and T.facing(d) or flat(d)
		local side = view:Cross(UP).Unit
		local up = side:Cross(view).Unit
		local g = kit.ground(mid + UP * 5, 24)
		-- половина длины разреза. Над землёй рисуем почти вдвое длиннее зоны (просил владелец, notes/DECISIONS), в яме по зоне
		local open = not steep and kit.room(mid + UP * 2, 30) > 16
		local R = (shapes[1].b - shapes[1].a).Magnitude / 2 * (open and 1.85 or 1)
		local k = R / 7 * (open and 0.8 or 1)
		local high = math.min(6.8 * k, kit.room(mid, 30) * 0.6 + 1)
		local lines = {}
		for i = 1, #shapes - 1 do
			local a = Shapes.NineTurn[shapes[i].cut] * PI / 8
			local v = side * math.cos(a) + up * math.sin(a)
			-- концы разрезов расходятся по всему кругу: на них встают силуэты
			lines[i] = Shapes.NineTurn[shapes[i].cut] % 2 == 1 and -v or v
		end
		return { d = d, mid = mid, steep = steep, view = view, side = side, up = up, ground = g, open = open, R = R, k = k, lines = lines,
			p = g and V(mid.X, math.max(mid.Y, g.Y + (steep and 2.6 or high)), mid.Z) or mid,
			slant = (steep and side + up * 0.35 or side * 0.55 + up).Unit } -- девятый идёт наискось, справа сверху налево вниз: со спины видно всю дугу
	end
	-- СВЕТЯЩИЙСЯ СИЛУЭТ героя в той позе, в которой он прошёл. grow: во сколько раз крупнее, path(t): куда сдвинулся, вернёт nil: пропал
	local function echo(rig, color, grow, life, path)
		local list, mid = {}, rig.frames.torso.Position
		-- тело и два меча: без мечей это просто манекен
		local body = table.clone(rig:body())
		while #body > (LOW and 8 or 13) do
			table.remove(body)
		end
		for _, hand in { "R", "L" } do
			local steel = rig.blades and rig.blades[hand] and rig.blades[hand][1]
			if steel then
				table.insert(body, { Size = V(math.max(0.12, steel.Size.X), math.max(0.2, steel.Size.Y), steel.Size.Z), CFrame = steel.CFrame })
			end
		end
		for _, p in body do
			local q
			if typeof(p) == "table" then
				q = part(p.Size * grow, p.CFrame, color, 0.3, nil, NEON)
			else
				q = p:Clone()
				q:ClearAllChildren()
				q.Color, q.Material, q.Size = color, NEON, p.Size * grow
				q.Anchored, q.CanCollide, q.CanQuery, q.CastShadow, q.LocalTransparencyModifier = true, false, false, false, 0
				q.Parent = Fx.folder
			end
			local cf = p.CFrame
			table.insert(list, { q = q, at = (cf.Position - mid) * grow, turn = cf.Rotation })
		end
		local tidy = { give = function()
			for _, o in list do
				o.q:Destroy()
			end
			table.clear(list)
		end }
		Forms.act(life, { tidy }, function(t, u)
			local to, small, tr = path(t, u)
			if rig.dead or not to then
				return true
			end
			for _, o in list do
				o.q.Transparency = tr
				o.q.CFrame = CF(mid + to + o.at * small) * o.turn
			end
		end)
	end

	local function wind(c, shapes)
		local rig, w, d = c.rig, c.windT, flat(c.d)
		local last, rise = w + LAST, w * 0.72 -- rise: дух вырвался
		local heads, arms = {}, {}
		local down = c.d.Y < -0.7
		-- в шахте, под низким потолком и у босса дух меньше и стоит вплотную: иначе он закроет красные зоны
		local tight = down or rig.scale >= 2 or kit.room(c.stand.Position + UP * 2, 26) < 18
		-- сколько кусков на сустав, когда сеток нет
		local few = LOW and { armL = 3, armR = 3, foreL = 2, foreR = 2, fistL = 1, fistR = 1, blade = 2, head = 9, jaw = 2, torso = 6, skirt = 1 }
			or { armL = 4, armR = 4, foreL = 3, foreR = 3, fistL = 1, fistR = 1, blade = 3, head = 15, jaw = 3, torso = 12 }
		for i, s in Havoc.poor() and { 0 } or { -1, 1, 0 } do
			heads[i] = { s = s, c = Creature.new(kind, { head = true, jaw = true }, few) }
		end
		-- грудь и лохмотья. В тесноте дух держится за героя, и грудь закрыла бы его: там её нет
		local chest = not tight and Creature.new(kind, { torso = true, skirt = true }, few) or nil
		for i = 1, LOW and 2 or 3 do
			for _, s in { -1, 1 } do
				local L = s < 0 and "L" or "R"
				table.insert(arms, { s = s, i = i, side = L, p = ARMS[i], c = Creature.new(kind, { ["arm" .. L] = true, ["fore" .. L] = true, ["fist" .. L] = true, blade = true }, few), h = nil, b = nil })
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
				if chest then
					Creature.drop(chest)
				end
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
		local size = (down and rig.scale < 2 and 1.25 or tight and 1.6 or GIANT) * math.min(rig.scale, 1.7)
		T.away(c, tight and 10 or FAR, last + 0.8, down and 0 or TILT)
		-- куда дух бросится к первому разрезу: за цель, лицом к герою, и выше: лицо видно над звездой разрезов. В тесноте остаётся при нём
		local far
		if not tight and shapes[#shapes].c then
			local mid = shapes[#shapes].c
			local g = kit.ground(mid + UP * 5, 26)
			far = V(mid.X, (g and g.Y or mid.Y - 2) + 5.1 * size, mid.Z) + d * 2.6 * size
		end
		local seat -- где дух сейчас
		local plan = stage(shapes)
		c.plan = plan
		local EIGHT = Shapes.nineAt(8)
		-- ПОЛЁТ ГЕРОЯ. t от начала замаха, возвращает, где середина его тела и насколько он ушёл со своего места (0..1)
		local flies = rig.scale < 2 and c.dance ~= nil -- босс остаётся на месте: игрок должен видеть, откуда бьют
		local reach = plan.R * (plan.open and 0.92 or plan.steep and 0.36 or 0.5)
		local function spotAt(i, u, home) -- u от -1 (начало разреза) до 1 (конец)
			local mid = plan.steep and home or plan.p
			local q = mid + plan.lines[i] * reach * u - plan.view * (1.5 + 0.8 * (i % 2))
			return plan.steep and q or V(q.X, math.max(q.Y, (plan.ground and plan.ground.Y or plan.mid.Y - 3) + 2.8), q.Z)
		end
		local function flight(t, home)
			local u = t - w
			if u < -0.1 or u > EIGHT + 0.17 then
				return home, 0
			elseif u < -0.03 then
				return home:Lerp(spotAt(1, -1, home), ss(-0.1, -0.03, u) ^ 1.5), 1
			elseif u > EIGHT + 0.03 then
				return spotAt(8, 1, home):Lerp(home, ss(EIGHT + 0.03, EIGHT + 0.17, u)), 1
			end
			local i = math.clamp(math.floor((u + 0.03) / Shapes.NineGap) + 1, 1, 8)
			local v = u - Shapes.nineAt(i)
			if v > 0.028 and i < 8 then -- перескок к началу следующего
				return spotAt(i, 1, home):Lerp(spotAt(i + 1, -1, home), math.clamp((v - 0.028) / 0.017, 0, 1)), 1
			end
			return spotAt(i, -1 + 2 * ss(-0.034, 0.028, v), home), 1
		end
		if flies then
			c.dance.warp = function(t, root)
				local home = (root * CF(0, 2.95 * rig.scale, 0)).Position
				local at, on = flight(t, home)
				return on > 0 and root + (at - home) or root
			end
			-- сорвался с места: дома остаётся силуэт, за ним прямой след
			when(w - 0.09, function()
				if rig.dead or rig.dancing ~= c.dance then
					return
				end
				if not LOW then
					echo(rig, VIOLET, 1.05, 0.3, function(_, u)
						return Vector3.zero, 1, 0.35 + 0.65 * u
					end)
				end
			end)
			-- на конце каждого разреза стоит силуэт. В тишине все слетаются в его мечи
			local many = (Havoc.poor() or plan.steep) and 0 or LOW and 3 or Forms.solid("brush1") and 8 or 4 -- вниз силуэтов нет: они закрыли бы самого героя
			for i = 1, 8 do
				if many > 0 and i % math.floor(8 / many) == 0 then
					local late = Shapes.nineAt(i) + 0.026
					when(w + late, function()
						if rig.dead or rig.dancing ~= c.dance then
							return
						end
						local from = rig.frames.torso.Position
						echo(rig, i % 3 == 0 and RED or ORCHID, plan.open and 1.45 or 1, 2, function(t)
							local go = ss(EIGHT + 0.16 + 0.02 * i, EIGHT + 0.44 + 0.02 * i, t + late) ^ 1.6
							local to = go > 0 and rig.frames.handR.Position + UP * 2 - from or Vector3.zero
							if go < 1 then
								return to * go, 1 - 0.75 * go, 0.15 + 0.25 * ss(0, 0.2, t)
							end
							return nil
						end)
					end)
				end
			end
		end
		-- ВЕНЕЦ за спиной духа: два обода крутятся навстречу
		local crown = {}
		for i = 1, LOW and 1 or 3 do
			crown[i] = hold(Forms.take(i == 2 and "gyre2" or "gyre1", ({ VIOLET, RED, INK })[i], i == 3 and SMOOTH or NEON, 0))
		end
		local J, one = {}, V(size, size, size)
		local spot -- грудь героя: дух держится за неё
		Forms.act(over + 0.1, crown, function(t, _, dt)
			if dead then
				return true
			end
			local torso = rig.frames.torso
			if rig.dead or not torso or t > over or t < last and not live() then
				kill()
				return true
			end
			-- дух держится за место героя, а не за мелькающее тело
			local q = (rig.frames.home * CF(0, 2.95 * rig.scale, 0)).Position
			spot = spot and spot:Lerp(q, math.min(1, dt * 16)) or q -- дальше base: дух стоит впереди и выше героя, и герой виден на его пламени
			local grow = Forms.over(ss(rise - 0.03, rise + 0.2, t))
			local out = ss(last + 0.22, over, t)
			if grow < 0.02 then
				for _, list in { heads, arms, chest and { { c = chest } } or {} } do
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
			local base
			if tight then
				base = CFrame.lookAt(spot, spot + d) + UP * 0.5 * size
			else
				local from = spot + UP * 2.3 * size * grow + d * 1.6 * size
				local go = ss(w - 0.13, w + 0.03, t) ^ 1.4
				from = far and from:Lerp(far, go) or from
				from += UP * 0.3 * math.sin(t * 3)
				base = CFrame.lookAt(from, from - d) -- лицом к игроку, над целью: на экране он за спиной героя
			end
			seat = base.Position
			for i, h in ipairs(crown) do
				local r = (3.6 + 0.55 * i) * size * grow * (1 - 0.35 * ss(last - 0.5, last - 0.1, t)) * (1 - out)
				Forms.put(h, base * CF(0, 1.6 * size, (tight and -1 or 1) * (1.6 * size + 0.3 * i)) * ANG(PI / 2, 0, 0) * ANG(0, t * (i % 2 == 0 and -5 or 3.6) + i, 0), V(r, r * 1.5 * (1 - out) + 0.03, r) + Vector3.one * 0.01)
			end
			local breathe = 0.12 * math.sin(t * 7)
			local gather = ss(w + Shapes.nineAt(8) + 0.05, last - 0.16, t) -- мечи сходятся над головой
			local chop = ss(last - 0.03, last + 0.06, t) -- чуть позже героя
			local k = size * grow
			local tr = 0.12 + 0.88 * out
			local shake = (t > last - 0.3 and t < last - 0.05) and 0.05 or 0
			-- ЧЕЛЮСТЬ: рёв, когда вырвался, оскал, щелчок на каждом разрезе, рёв на девятом
			local open = 0.22 + 0.1 * math.sin(t * 5) + 1.0 * ss(rise - 0.02, rise + 0.12, t) * (1 - ss(w - 0.12, w + 0.02, t)) + 0.25 * gather + 0.95 * chop
			-- ГРУДЬ: дышит, скручивается за каждым разрезом, откидывается на замахе и валится вперёд на девятом
			local twist = 0
			for m = 1, 8 do
				local u = t - (w + Shapes.nineAt(m)) - LAG
				if u > -0.16 and u < 0.3 then
					local by = turn[m].s
					twist += by * (0.4 * ss(-0.16, -0.05, u) - 0.85 * ss(-0.05, 0.05, u) + 0.45 * ss(0.08, 0.3, u))
					open += 0.55 * ss(-0.05, 0.02, u) * (1 - ss(0.06, 0.2, u))
				end
			end
			local body = base * ANG(0.05 * math.sin(t * 3.4) + 0.3 * gather - 0.62 * chop, twist, 0.06 * math.sin(t * 2.6) - 0.12 * twist)
			if chest then
				local ck = V(k, k * (1 + 0.03 * math.sin(t * 7)), k * (1 + 0.05 * math.sin(t * 7)))
				J.torso = body
				-- лохмотья отстают от груди и вьются
				J.skirt = body * CF(0, -1 * k, 0.08 * k) * ANG(0.2 * math.sin(t * 5.5) - 0.25 * gather + 0.5 * chop, 0.18 * math.sin(t * 4.1) - 0.5 * twist, 0.16 * math.sin(t * 6.3 + 1))
				Creature.pose(chest, J, function()
					return ck
				end, tr)
			end
			for i, o in heads do
				local at = base * CF(o.s * (2.05 + 0.2 * chop) * k, (2.35 + breathe * 0.4 + 0.3 * gather - 0.7 * chop) * k, (-0.5 - 0.9 * chop) * k)
				-- в профиль наружу и чуть назад: лицо видно и со спины. На последнем ударе оба смотрят вперёд
				local yaw = -o.s * (1.95 - 1.5 * math.max(gather * 0.35, chop))
				if o.s == 0 then
					-- третье лицо над двумя: всегда смотрит на игрока, в тесноте на последнем ударе оборачивается на врага
					at = base * CF(0, (3.55 + breathe * 0.5 + 0.35 * gather - 0.8 * chop) * k, (-1 - 1.1 * chop) * k)
					yaw = tight and PI * (1 - ss(last - 0.14, last, t)) or 0
				end
				if chest then
					-- главное лицо на шее смотрит на игрока, два боковых меньше, за плечами, в три четверти наружу
					if o.s == 0 then
						at = body * CF(0, (2.75 + 0.05 * math.sin(t * 7)) * k, -0.45 * k)
						yaw = 0.16 * math.sin(t * 2.2)
					else
						at = body * CF(o.s * 1.5 * k, (2.5 + breathe * 0.4) * k, 0.55 * k)
						yaw = -o.s * (0.95 - 0.55 * math.max(gather * 0.4, chop)) + 0.12 * math.sin(t * 3 + o.s)
					end
				end
				J.head = at * ANG(0, yaw, 0) * ANG(0.1 * math.sin(t * 6 + i) + 0.22 * gather - 0.35 * chop, 0, 0) * CF(rng:NextNumber(-shake, shake), rng:NextNumber(-shake, shake), 0)
				local hv = chest and (o.s == 0 and 1.2 or 0.74) or o.s == 0 and 1.12 or 0.98
				local hk, gape = V(k, k, k) * hv, math.clamp(open + 0.08 * math.sin(t * 9 + i * 2), 0.05, 1.15)
				J.jaw = J.head * CF(0, (-0.36 - 0.1 * gape) * k * hv, 0.1 * k * hv) * ANG(-0.7 * gape, 0, 0)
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
						local u = t - (w + Shapes.nineAt(m)) - LAG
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
				local S = chest and body * (flip(p.own, o.s) * k) or base * (flip(p.sh, o.s) * k)
				arm(J, o.side, S, base * (o.h * k), base:VectorToWorldSpace(V(o.s, -0.6, -0.15)), aim, k)
				local s3, long = V(k, k, k) * 0.86, V(k, k, k) * 1.15
				Creature.pose(o.c, J, function(def)
					return def.joint == "blade" and long or def.joint:sub(1, 4) == "fist" and s3 or V(k * 0.86, k, k * 0.86)
				end, tr)
				o.tip = J.blade * CF(0, 0.4 * k, -4.6 * k)
			end
		end)

		-- ЗАРЕВО за самим героем: он тёмный и на отъезде камеры мелкий, на свету виден чёткий силуэт. Едет за телом, где бы оно ни мелькнуло
		local halo = Light.board("glow", { bright = 2.2 })
		Forms.act(last + 0.12, { halo }, function(t)
			local cam = workspace.CurrentCamera
			if rig.dead or not cam or t > w and rig.dancing ~= c.dance then
				return true
			end
			local q = rig.frames.torso.Position
			local on = ss(rise, w, t) * (0.6 + 0.4 * ss(w + EIGHT + 0.1, last - 0.2, t))
			Light.show(halo, q + (q - cam.CFrame.Position).Unit * 1.2 * rig.scale, (tight and 9 or 17) * rig.scale, ORCHID, 1 - 0.95 * on)
		end)
		-- живой свет у героя: в темноте его видно от первого шага до конца
		if Fx.Swell then
			Fx.Swell.lamp(last + 1.2, 24, hex("FFF0F4"), function(t)
				local p = not rig.dead and T.heart(rig)
				local cam = workspace.CurrentCamera
				if not p or not cam then
					return nil
				end
				return p + (cam.CFrame.Position - p).Unit * 5 + UP * 2.5, 2.6 * ss(0, w * 0.5, t) * (1 - ss(last + 0.9, last + 1.2, t))
			end)
		end

		-- НОЧЬ и аура
		if c.focus then
			when(w * 0.12, function()
				if live() then
					Cine.night(0.92, last - w * 0.12 + 1.1, hex("0B0220"), 1.3)
				end
			end)
		end
		-- глыбы поднимает вокруг него, они висят до самого девятого удара
		Havoc.lift(c.stand.Position, 5, tight and 9 or 19, tight and 6 or 11, { till = last, from = w * 0.12, high = tight and 4 or 11, size = tight and 1 or 2.3, tint = hex("4A3466"), orbit = 0.35, live = function()
			return not rig.dead and not dead or rig.dancing == c.dance
		end, go = function(_, out)
			return out * rng:NextNumber(34, 60) + d * 14 + UP * rng:NextNumber(4, 22)
		end })
		-- тучи закручивает над полем. Девятый удар разрежет их пополам
		if not tight then
			local side = d:Cross(UP)
			-- бросок духа к цели: разлом и две струи пыли вслед за ним
			when(w - 0.1, function()
				local g = live() and far and kit.ground(c.stand.Position, 14)
				if g then
					local span = V(far.X - g.X, 0, far.Z - g.Z).Magnitude
					Havoc.gash(g + d * 4, d, math.max(6, span - 6), 2.6, { glow = VIOLET, fly = 0.12, life = 1.7, tall = 3.4 })
					Fx.addShake(0.3, far)
				end
			end)
			-- живой свет у духа: ночью у него видны плечи, руки и лица
			if Fx.Swell then
				Fx.Swell.lamp(over, 60, hex("D9A8FF"), function(t)
					return seat and seat - d * 4.5 * size + UP * 1.5 * size or c.stand.Position, 5 * ss(rise, rise + 0.2, t) * (1 - ss(last + 0.2, over, t))
				end)
			end
			when(w * 0.2, function()
				if live() then
					Havoc.vault(c.stand.Position + d * 26, 46, math.min(kit.room(c.stand.Position + UP * 3, 44), 37), { life = last - w * 0.2 + 1.2, open = last - w * 0.2 + 0.04, split = side, live = function()
						return not rig.dead
					end, dark = hex("0A0416"), mid = hex("4B1F78"), lit = RED, spin = 0.75, size = 25 })
				end
			end)
		end
		-- толчки ступенями, каждый шире: кольца сходятся к нему
		for i = 1, 3, 2 do
			when(w * (0.16 + 0.18 * i), function()
				local g = live() and kit.ground(c.stand.Position, 12)
				if g then
					Light.ripple(CF(g + UP * 0.4), 5 + 4 * i, 1, 0.6, i == 3 and RED or VIOLET, 0.3, { bright = 1.4 })
					Fx.addShake(0.08 + 0.05 * i, g)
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
					ring(Havoc.poor() and 2 or LOW and 3 or 7, i == 0 and 2.4 or 5, 1.7, 0.5)
				end
			end)
		end
		-- ТЕЛО ДУХА: стена тёмного пламени за героем, если смотреть со спины. Языки сменяют друг друга, пока он жив
		local row = 0
		for i = 0, math.floor((last - rise) / (LOW and 0.3 or 0.15)) do
			when(rise + i * (LOW and 0.3 or 0.15), function()
				if not live() or not spot then
					return
				end
				row += 1
				local side = d:Cross(UP)
				for q = 1, Havoc.poor() and 1 or LOW and 2 or 4 do
					local x = (q - (LOW and 1.5 or 2.5)) * (LOW and 2.2 or 1.25) + rng:NextNumber(-0.5, 0.5) + (row % 2) * 0.5
					local tall = (LOW and 3.6 or 4.1) * size * (1 - 0.13 * math.abs(x)) * rng:NextNumber(0.85, 1.2)
					local off = side * x * size * 0.95 + d * (tight and 0.6 or 0.5) * size
					soul(function()
						return tight and spot and V(spot.X, spot.Y - 2.4 * rig.scale, spot.Z) + off or seat and seat + off - UP * 3.6 * size or nil
					end, (UP + side * x * 0.13).Unit, tall, rng:NextNumber(0.55, 0.75), { speed = 4 * size, wide = 0.7, small = true, color = (q + row) % 5 == 0 and RED or VIOLET })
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
					fury(p, p + (p - spot).Unit * rng:NextNumber(2, 4) * size + UP * rng:NextNumber(-1, 2.5) * size, 0.9, 0.16)
				else
					-- с клинка в землю сбоку: через героя не проходит
					local p = o.tip and o.tip.Position or spot + UP * 3
					local g = kit.ground(p + V(p.X - spot.X, 0, p.Z - spot.Z) * rng:NextNumber(0.1, 0.5) + V(rng:NextNumber(-2, 2), 2, rng:NextNumber(-2, 2)), 40)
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
			local big = tight and 1 or 2.4
			Light.flare(p + UP * 1.5 * big + d * 2.5, 10 * big, VIOLET, 0.26, { long = 1.8 })
			Light.ripple(CF(c.stand.Position - UP * 0.4), 1, 10 * big, 1.4, VIOLET, 0.45, { bright = 1.6 })
			Light.ripple(CF(c.stand.Position - UP * 0.2), 0.5, 7 * big, 0.8, RED, 0.38, { bright = 1.6, wait = 0.05 })
			kit.light(p, VIOLET, 60, 7, 0.6)
			local g = kit.ground(p, 14)
			if g then
				Forms.cracks(g, 7, 6 * big, 1.3, INK, RED)
				Havoc.ring(g, 4.4 * big, tight and 7 or 15, { tall = 2.6 * big, life = last - rise + 0.5, lean = 0.7 })
				Havoc.dust(g, 3, 13 * big, tight and 5 or 8, { size = 2.4 * big, life = 0.8, tint = PINK })
				if not tight then
					Havoc.wave(g, 4, 4.4, 56, rig)
				end
			end
			ring(LOW and 5 or 12, 7.5, 1.3, 0.62)
			Fx.addShake(0.5, p)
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
		local plan = c and c.plan or stage(shapes)
		local d, mid, steep, view, side, up, open, R, k, p, slant = plan.d, plan.mid, plan.steep, plan.view, plan.side, plan.up, plan.open, plan.R, plan.k, plan.p, plan.slant
		local sink = steep and T.sinker(rig, 2.5) or nil
		local function off()
			return rig and rig.dead
		end
		local lines = plan.lines
		for i = 1, #shapes - 1 do
			local s, v = shapes[i], lines[i]
			local red = i % 4 == 0
			when(s.t - 0.03, function()
				if off() then
					return
				end
				-- пронёсся и остался щелью ждать девятого
				local t0 = s.t - 0.03
				local shift = view * (i % 3 - 1) * 0.35
				T.brush(p + shift, v, -view, R * 0.85, 0.85 * k, { color = red and RED or VIOLET, dark = INK, core = PINK, life = 0.16, draw = 0.05, sink = sink, small = true })
				T.brush(p + shift, v, -view, R * 1.12, 1.6 * k, { color = red and RED or VIOLET, dark = INK, core = PINK, life = 0.5, draw = 0.07, wait = 0, thin = 0.15, open = LAST - t0 + 0.02 * (i % 3), sink = sink, rig = rig })
				Fx.addShake(0.16, p)
				if open and i % 2 == 0 then -- каждый второй разрез достаёт до земли: из неё выбивает камни
					local e = kit.ground(V(p.X, mid.Y + 4, p.Z) + side * (i % 4 == 0 and -1 or 1) * R * 0.5, 24)
					if e then
						T.debris(e, side * (i % 4 == 0 and -1 or 1), 7, 26, 1.6)
					end
				end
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
				Light.putHoop(h, face, 0.4 + R * 1.5 * (1 - u) ^ 2, 0.2 + 0.5 * u, u > 0.6 and RED or VIOLET, 0.6 - 0.5 * u)
			end)
			if focus then
				Cine.hold(-9, time + 0.1) -- наезд на героя с занесённым клинком, на ударе камеру отбросит
				Cine.night(0.95, time + 1.15, hex("07010F"), 1.1) -- перед девятым почти темно: горят только щели и клинки
			end
			-- ЧЁРНОЕ СОЛНЦЕ: набухает в скрещении разрезов, вокруг рваная красная корона. Девятый удар рассекает его надвое
			local two = { part(Vector3.one, HIDE, INK, 0, Enum.PartType.Ball, SMOOTH), part(Vector3.one, HIDE, INK, 0, Enum.PartType.Ball, SMOOTH) }
			local corona = { hold(Forms.take("nova1", RED, NEON, 0)), Light.hoop("solid", { bright = 1.7 }), not Havoc.poor() and hold(Forms.take("nova2", VIOLET, NEON, 0)) or nil }
			local core = (open and 5.2 or 2.6) * k
			Forms.act(time + 0.24, corona, function(t)
				if off() or t > time + 0.22 then
					for _, q in two do
						q:Destroy()
					end
					return true
				end
				local cam = workspace.CurrentCamera
				local e = cam and cam.CFrame.Position or p - view * 20
				local mid1 = p + V(0, sink and sink() or 0, 0) + view * core * 0.6
				local back = (mid1 - e).Unit
				local grow = ss(0, time * 0.8, t) ^ 0.7
				local cut = ss(time, time + 0.2, t)
				local r0 = core * grow * (1 + 0.04 * math.sin(t * 70)) * (1 - 0.92 * cut)
				for i, q in two do
					q.Size = Vector3.one * math.max(0.05, r0 * 2)
					q.CFrame = CF(mid1 + side * (i * 2 - 3) * core * 2.4 * cut)
				end
				local r1 = core * grow * (1 - cut)
				local face1 = CFrame.lookAt(mid1 + back * core * 0.5, e)
				Forms.put(corona[1], face1 * ANG(0, 0, t * 2.5), V(r1 * 2.6, r1 * 2.6, r1 * 0.3) + Vector3.one * 0.01)
				if corona[3] then
					Forms.put(corona[3], face1 * CF(0, 0, -0.4) * ANG(0, 0, -t * 3.5), V(r1 * 3.6, r1 * 3.6, r1 * 0.3) + Vector3.one * 0.01)
				end
				Light.putHoop(corona[2], CFrame.lookAt(mid1, e) * ANG(PI / 2, 0, 0), r0 * 1.06, 0.3 * k * grow, PINK, 0.05 + 0.9 * cut)
			end)
			-- волосок света через всё небо: сюда ляжет девятый
			if open then
				local hair = Light.line("solid", { bright = 1.8 })
				Forms.act(time * 0.5 + 0.3, { hair }, function(t)
					local go, u = ss(0, 0.12, t), t - time * 0.5
					Light.put(hair, p + view + slant * 90 * go, p + view - slant * 14 * go, 0.2 + (u > 0 and 2.6 * (1 - ss(0, 0.3, u)) or 0), nil, u > 0 and WHITE or PINK, 0.4, u > 0 and ss(0, 0.3, u) or 0.2)
				end, time * 0.5)
			end
			-- нити стягивает к середине
			for i = 1, LOW and 6 or 18 do
				local l = Light.line("solid", { bright = 1.4 })
				local o = side * math.cos(i * 2.4) + up * math.sin(i * 2.4)
				local far = R * rng:NextNumber(0.9, 1.7)
				Forms.act(0.26, { l }, function(_, u)
					local q = 1 - u * u
					Light.put(l, p + o * far * q, p + o * far * math.max(0, q - 0.35), 0.03, 0.4, i % 3 == 0 and RED or PINK, 0.7, 0.1)
				end, time * 0.25 + i * (LOW and 0.05 or 0.018))
			end
			when(time - 0.14, function()
				if not off() then
					Forms.glint(p - view * 2, (open and 11 or 5) * k, WHITE, 0.2)
				end
			end)
			Fx.heroSound(heroId, "c4", p)
		end)

		-- КЛИНОК СВЕТА: силуэты и ветер стянулись в мечи героя, они стали одним клинком выше духа. Рубит им сам Tazo: клинок идёт точно из его кистей
		if rig then
			local born, long = shapes[#shapes - 1].t + 0.24, (plan.open and 21 or 9) * math.min(rig.scale, 1.5)
			local go = steep and d or view
			local solid = Forms.solid("brush1") -- без сеток мазок распался бы на бусины: там клинок из двух игл
			local blade = solid and { hold(Forms.take("brush1", VIOLET, NEON, 0)), hold(Forms.take("brushcore1", WHITE, NEON, 0)), hold(Forms.take("brush1", INK, SMOOTH, 0)) }
				or { hold(Forms.take("needle", VIOLET, NEON, 0)), hold(Forms.take("needle", WHITE, NEON, 0)) }
			local star = Light.board("star", { bright = 1.8 })
			table.insert(blade, star)
			Forms.act(LAST - born + 0.34, blade, function(t)
				local J, now = rig.frames, born + t - LAST
				if off() or now < 0 and not rig.dancing or not J.handR or not J.handL then
					return true
				end
				local grip = J.handR.Position:Lerp(J.handL.Position, 0.5)
				local grow, out = Forms.over(ss(0, 0.3, t)), ss(0.08, 0.32, now)
				-- занёс за спину чуть дальше, замер, и за четыре кадра вниз сквозь цель
				local a = 1.62 + 0.3 * ss(-0.35, -0.08, now) - 2.2 * ss(-0.065, 0.02, now)
				local y = (go * math.cos(a) + slant * math.sin(a)).Unit
				local cam = workspace.CurrentCamera
				local n = (cam and cam.CFrame.Position or grip - go * 20) - grip
				n -= y * n:Dot(y)
				n = n.Magnitude > 0.05 and n.Unit or side
				local cf = CFrame.fromMatrix(grip + n * (steep and 3.5 or 0), n, (-y):Cross(n), -y) -- вниз ближе к камере, иначе его закроют головы духа
				local L = long * math.max(0.02, grow) * (1 - 0.6 * out)
				local wide = long * 0.11 * grow * (1 + 0.06 * math.sin(t * 70)) * (1 - out) + 0.02
				if not solid then
					local mid2 = grip + y * L * 0.5
					Forms.put(blade[1], kit.look(mid2, y), V(wide * 0.8, wide * 0.8, L))
					Forms.put(blade[2], kit.look(mid2 + n * wide * 0.35, y), V(wide * 0.4, wide * 0.4, L * 0.9))
				else
					Forms.put(blade[1], cf, V(0.5, wide, L))
					Forms.put(blade[2], cf * CF(0.25, 0, -L * 0.02), V(0.5, wide * 0.62, L * 0.95))
					Forms.put(blade[3], cf * CF(-0.2, 0, L * 0.02), V(0.5, wide * 1.35 + 0.05, L * 1.05))
				end
				local tip = grip + y * L
				Light.show(star, tip, (now < 0 and 5 + 3 * math.sin(t * 40) or 10) * (long / 21) * (1 - out), PINK, 0.1, t * 3)
			end, born)
		end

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
			local x = (slant - go * slant:Dot(go)).Unit -- в той же плоскости, что и клинок героя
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
				T.brush(at - view * 0.4 + slant * (open and R * 0.8 or 0), slant, -view, R * (open and 2.5 or 1.35), (open and 4.4 or 2.5) * k, { color = VIOLET, dark = INK, life = 0.95, draw = 0.04, v = 1, sink = sink })
				-- вспышка-звезда во весь экран позади
				local nova = { hold(Forms.take("nova1", VIOLET, NEON, 0)), not Havoc.poor() and hold(Forms.take("nova2", PINK, NEON, 0)) or nil }
				Forms.act(0.36, nova, function(t, u)
					local cam = workspace.CurrentCamera
					local e = cam and cam.CFrame.Position or at - view * 20
					for i, h in ipairs(nova) do
						local r1 = (open and 27 or 9) * k * (i == 1 and 1 or 0.62) * Forms.over(ss(0, 0.1, t)) * (1 - ss(0.4, 1, u)) + 0.01
						Forms.put(h, CFrame.lookAt(at + (at - e).Unit * (3 - i), e) * ANG(0, 0, i + t * (i == 1 and 0.7 or -1.2)), V(r1, r1, r1 * 0.2))
					end
				end)
				Forms.glint(steep and at + view * 1.5 or at - view, (steep and 7 or 13) * k, WHITE, 0.24)
				Light.flare(steep and at + view * 1.5 or at, (steep and 11 or 27) * k, PINK, 0.3, { long = 2.4 })
				local face = CFrame.lookAt(at, at + view) * ANG(PI / 2, 0, 0)
				Light.ripple(face, 1.5, (open and 25 or 18) * k, 1.5, WHITE, 0.45, { bright = 1.8 })
				Light.ripple(face, 1, 13 * k, 2.2, RED, 0.52, { bright = 1.5, wait = 0.05 })
				kit.light(at, VIOLET, 60, 8, 0.6)
				local few = Havoc.poor()
				for i = 1, few and 1 or LOW and 4 or 13 do
					local q = i * 2.4
					local v = side * math.cos(q) + up * math.sin(q)
					fury(at + v * 1.5, at + v * rng:NextNumber(9, 17) * k, 0.55, rng:NextNumber(0.26, 0.46), 0.02 * (i % 4))
				end
				for i = 1, few and 0 or LOW and 4 or 14 do
					local q = i / (LOW and 4 or 14) * TAU
					local v = side * math.cos(q) + up * math.sin(q)
					soul(at + v * 2.2 * k, v, rng:NextNumber(5, 8.5) * k, rng:NextNumber(0.42, 0.66), { speed = 9, wide = 0.75, small = true, color = i % 3 == 0 and RED or VIOLET })
				end
				-- из каждой щели иглы
				for i, v in lines do
					local out = v:Cross(view).Unit
					for q = 1, few and 0 or LOW and i % 2 or 4 do
						local s = at + v * rng:NextNumber(-0.85, 0.85) * R
						local w = (out * (q % 2 * 2 - 1) + v * rng:NextNumber(-0.3, 0.3) - view * rng:NextNumber(0, 0.4)).Unit
						Forms.fling("needle", s, w * rng:NextNumber(36, 74) * (open and 1.5 or 1), V(0.26, 0.26, rng:NextNumber(3.4, 8)) * (open and 1.4 or 1), (q + i) % 3 == 0 and PINK or (q + i) % 3 == 1 and RED or VIOLET, { mat = NEON, g = 0, drag = 4.5, cf = kit.look(s, w), spin = 0.001, life = rng:NextNumber(0.26, 0.46) })
					end
				end
				local land = T.debris(steep and at or a + d * (mid - a).Magnitude, d, open and 18 or 14, open and 56 or 38, open and 2.2 or 1)
				if land and not open then
					-- в шахте: лопается край ямы, и через миг из неё бьёт второй толчок
					Forms.cracks(land, 11, 11 * k, 2, INK, VIOLET)
					if not Havoc.rim(land, 8, VIOLET, { tint = PINK, tall = 4.4 }) then
						Havoc.ring(land, 5 * k, 9, { tall = 3 * k, life = 1.3 })
						Light.ripple(CF(land + UP * 0.8), 2, 22, 1.8, VIOLET, 0.5, { bright = 1.5 })
					end
					when(0.3, function()
						if off() then
							return
						end
						for i = few and 0 or -2, few and 0 or 2 do
							local dir = (UP + side * 0.3 * i + view * 0.35).Unit
							local tall = (i == 0 and 14 or math.abs(i) == 1 and 11 or 8) * math.max(1, k)
							T.brush(land + side * i * 3 + view * 3 + dir * tall * 0.8, dir, -view, tall, i == 0 and 2.6 or 1.6, { color = i == 0 and PINK or i % 2 == 0 and VIOLET or RED, dark = INK, life = 0.7, draw = 0.06, v = i % 2 + 1, small = true })
						end
						kit.light(land + UP * 6, PINK, 50, 6, 0.6)
						Light.flare(land + view * 3 + UP * 3, 15, WHITE, 0.24, { long = 2 })
						Fx.addShake(0.6, land)
						Fx.heroSound(heroId, "h4", land)
					end)
				elseif land then
					-- ЗЕМЛЯ РАСКОЛОТА: щель от его ног через цель и дальше, плиты дыбом, поперёк два разлома
					local stand = rig and rig.frames.root
					local foot = stand and stand.Position or a
					local span = (V(land.X - foot.X, 0, land.Z - foot.Z)).Magnitude
					Havoc.gash(V(foot.X, land.Y, foot.Z) + view * 3.5, view, span + 34, 6, { glow = VIOLET, fly = 0.16, life = 2.8, tall = 7 })
					-- девять ударов, девять разломов: восемь веером от воронки, девятый под ним
					for i = 1, few and 2 or LOW and 4 or 8 do
						local q = (i - 0.5) / (few and 2 or LOW and 4 or 8) * TAU
						local o = view * math.cos(q) + side * math.sin(q)
						Havoc.gash(land + o * 6, o, (o:Dot(view) < -0.5 and 10 or 27), 2.7, { glow = i % 2 == 0 and RED or VIOLET, fly = 0.18, life = 2.2, tall = i % 2 == 0 and 4.4 or 0, wait = 0.04 })
					end
					Havoc.ring(land, 9.5, 14, { tall = 10, life = 2.1, lean = 0.65 })
					if not few then
						Havoc.ring(land, 17, 18, { tall = 7, life = 1.8, lean = 0.9, wait = 0.08 })
					end
					Havoc.wave(land, 7, 8, 76, rig)
					Light.ripple(CF(land + UP * 0.8), 2, 44, 2.4, VIOLET, 0.6, { bright = 1.5 })
					Light.ripple(CF(land + UP * 30), 3, 30, 1.8, PINK, 0.55, { bright = 1.5, wait = 0.06 }) -- в тучах: разрез прошёл насквозь
					-- ЦЕПЬ СТОЛБОВ: земля взрывается вдоль разлома, от цели и дальше, каждый столб выше прошлого
					for i = 1, few and 1 or LOW and 3 or 6 do
						local side1 = (i % 2 * 2 - 1) * (3 + 1.4 * i)
						when(0.1 + 0.075 * i, function()
							local q = kit.ground(land + view * (3 + 7 * i) + side * side1 + UP * 9, 34)
							if q and not off() then
								local tall = 11 + 4.5 * i
								local dir = (UP + side * side1 * 0.02).Unit
								T.brush(q + dir * tall * 0.9, dir, -view, tall, 2 + 0.35 * i, { color = i % 2 == 0 and RED or VIOLET, dark = INK, core = i % 2 == 0 and PINK or WHITE, life = 0.6, draw = 0.06, v = i % 2 + 1, small = true })
								Light.flare(q + UP * 2, 10 + i, i % 2 == 0 and RED or PINK, 0.2)
								Light.ripple(CF(q + UP * 0.6), 1, 8 + i, 1, i % 2 == 0 and RED or VIOLET, 0.34, { bright = 1.5 })
								if not few then
									soul(q, UP, tall * 0.6, 0.7, { speed = 6, small = true, color = i % 2 == 0 and RED or VIOLET })
								end
								Fx.addShake(0.3, q)
							end
						end)
					end
					-- ВТОРОЙ ТОЛЧОК: то, что осталось от солнца, выходит столбом в небо
					when(0.34, function()
						if off() then
							return
						end
						local q = land + view * 2
						Light.flare(q + UP * 5, 24 * k, WHITE, 0.26, { long = 2 })
						kit.light(q + UP * 8, PINK, 60, 8, 0.7)
						for i = few and 0 or -1, few and 0 or 1 do
							local dir = (UP + side * 0.12 * i).Unit
							local tall = (i == 0 and 40 or 26) * math.min(1.1, k)
							T.brush(q + side * 5 * i + dir * tall * 0.92, dir, -view, tall, (i == 0 and 4.6 or 2.6) * k, { color = i == 0 and PINK or i < 0 and VIOLET or RED, dark = INK, life = 0.75, draw = 0.07, v = i == 0 and 2 or 1, small = i ~= 0 })
						end
						if not few then
							Havoc.dust(q, 6, 46, 13, { size = 8.5, life = 1.15, tint = hex("CDB3E6"), up = 3 })
						end
						Light.ripple(CF(q + UP), 3, 38, 1.8, WHITE, 0.5, { bright = 1.6 })
						Fx.addShake(0.7, q)
						Fx.heroSound(heroId, "h4", q)
						-- души уходят в разрезанное небо
						for i = 1, few and 0 or LOW and 4 or 12 do
							local o = V(math.cos(i * 2.4), 0, math.sin(i * 2.4)) * rng:NextNumber(3, 13)
							soul(q + o, (UP + o.Unit * 0.12).Unit, rng:NextNumber(3, 6.5), rng:NextNumber(0.7, 1.1), { speed = rng:NextNumber(12, 22), small = true, color = i % 3 == 0 and RED or VIOLET, wait = 0.045 * i })
						end
					end)
					Havoc.rays(land, 34, 4, 7, hex("F3D9FF"), 1.2, 0.45)
				end
				Fx.addShake(0.9, at)
				if focus then
					Cine.punch(-7)
				end
				Fx.heroSound(heroId, "k4", at)
				T.stop(focus, 0.14, 13)
			end)
		end)
	end

	return { wind = wind, burst = burst }
end
