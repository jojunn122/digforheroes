-- ЗЕМЛЯ ХОДИТ (Hodrek): настоящие блоки вокруг удара поднимаются, проседают и кренятся по одной формуле. Сам блок только прячем на этом экране, вместо него ездит такой же столб:
-- низ столба остаётся в земле, поэтому под поднятым блоком нет дыры. Блок сломали: столб пропал, дальше ходит тот, что открылся под ним.
-- Swell.run{ at, rows, life, rig, move }: move(col, t) -> высота, крен (0: ровно, больше нуля: верх клонится от середины). col: p (верх блока), far (до середины), out (направление от неё), n (случайное число 0..1).
-- Третье число от move, lay: верх столба отломился по линии земли и валится наружу, как стена (0 стоит, 1.5 лежит, больше: уходит под землю).
-- seams = { n, charge, tint }: трещины в земле, из которых бьёт белый свет. Рваные, с тёмной кромкой, каждая чуть повёрнута и своей длины, и горит только половина стыков: по всем рёбрам подряд выходит сетка, а не излом.
-- Горят там, где соседние блоки разошлись по высоте, а между двумя высокими столбами трещина идёт вверх. charge(место, время) -> 0..1: сколько света в щели и без волны.
-- Рядом с героем и у самой камеры земля не ходит. Сундуки, табличка руды и ворота стоят как стояли. Пол арены цельный: там поднимаются плиты того же цвета.
-- Здесь же мелочи, общие для скиллов Hodrek: rocks, dust, rays, when, hold, shade.
return function(Fx, kit, lib, part)
	local Swell = {}
	local Forms, Drop, Light = Fx.Forms, Fx.Drop, Fx.Light
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local WHITE, ICE, NIGHT = Color3.fromHex("FFFFFF"), Color3.fromHex("D6FFFA"), Color3.fromHex("04101C")
	local SMOOTH = Enum.Material.SmoothPlastic
	local UP, HIDE, TAU = V(0, 1, 0), CF(0, 1e4, 0), math.pi * 2
	local rng = Random.new()
	local C = S.Cell

	function Swell.hold(name, color, mat, tr)
		local h = Forms.take(name, color, mat or SMOOTH, tr or 0)
		Forms.put(h, HIDE, Vector3.one)
		return h
	end
	-- событие по часам кадров: в стоп-кадре ждёт вместе со всеми
	function Swell.when(t, fn)
		Forms.act(t + 1, nil, function(now)
			if now >= t then
				fn()
				return true
			end
		end)
	end
	local function round(a)
		return V(math.cos(a), 0, math.sin(a))
	end
	function Swell.shade(color)
		return color:Lerp(NIGHT, rng:NextNumber(0, 0.32))
	end
	-- пыль по кругу. out: с какой скоростью расходится
	function Swell.dust(pos, n, r, speed, size, color)
		for i = 1, n do
			local d = round((i + rng:NextNumber(-0.3, 0.3)) / n * TAU)
			kit.puff(pos + d * r + V(0, size * 0.25, 0), 2, { texture = kit.PUFF, color = color:Lerp(WHITE, 0.25), color2 = color:Lerp(NIGHT, 0.3), size = size * 0.7, size2 = size * 1.8, tr = 0.55, life = 1.1, speed = speed, up = 2 })
		end
	end
	-- столбики света из щелей вокруг удара: вылетают вверх и тают. r: на каком круге, high: высота
	function Swell.rays(pos, n, r, high, wide, tint)
		local lines, info = {}, {}
		for i = 1, n do
			lines[i] = Light.line("solid", { bright = 1.6 })
			info[i] = { p = pos + round((i + rng:NextNumber(-0.35, 0.35)) / n * TAU) * r * rng:NextNumber(0.75, 1.25), h = high * rng:NextNumber(0.45, 1.1), at = rng:NextNumber(0, 0.07) }
		end
		Forms.act(0.62, lines, function(t)
			for i, h in lines do
				local e = info[i]
				local q = math.clamp((t - e.at) / 0.5, 0, 1)
				local up = 1 - (1 - q) ^ 3
				Light.put(h, e.p + V(0, e.h * up * 0.9 * q, 0), e.p + V(0, e.h * up + 0.01, 0), wide * (1 - q), 0.02, tint or WHITE, 0.6 * q, 0.6 + 0.4 * q)
			end
		end)
	end
	-- место для Light.flare, которое может пропасть (герой умер, сменился): вспышка догорает там, где было в последний раз
	function Swell.track(fn)
		local was = CF(0, 1e4, 0).Position
		return function()
			was = fn() or was
			return was
		end
	end
	-- живая лампа: едет за вещью и разгорается плавно. fn(t) -> место, сила. Ничего не вернула: погасла раньше срока
	function Swell.lamp(life, range, color, fn)
		local p = part(Vector3.one * 0.1, HIDE, WHITE, 1)
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = color, math.min(Fx.LAMP_FAR, range), 0
		l.Parent = p
		Forms.act(life, { { give = function()
			p:Destroy()
		end } }, function(t)
			local pos, power = fn(t)
			if not pos then
				return true
			end
			p.CFrame, l.Brightness = CF(pos), Fx.lux(power)
		end)
	end
	-- камни. o: n, r (откуда), speed, size, up (от, до), slab (доля плит), life, g, open: не лететь в сторону камеры, герой остаётся на виду
	function Swell.rocks(pos, color, mat, o)
		local cam = o.open and workspace.CurrentCamera
		local lens = cam and lib.flatDir(cam.CFrame.Position - pos)
		for i = 1, o.n do
			local d = round((i + rng:NextNumber(-0.4, 0.4)) / o.n * TAU + (o.turn or 0))
			if lens and d:Dot(lens) > 0.25 then
				continue
			end
			local v = (d + UP * rng:NextNumber((o.up or { 0.5, 1.5 })[1], (o.up or { 0.5, 1.5 })[2])) * o.speed * rng:NextNumber(0.6, 1.15)
			local s = o.size * rng:NextNumber(0.5, 1.6)
			local flat = rng:NextNumber() < (o.slab or 0)
			Forms.fling(flat and "flag" .. i % 3 + 1 or "cobble" .. i % 3 + 1, pos + d * o.r * rng:NextNumber(0.85, 1.15), v, flat and V(s * 1.3, s * 0.45, s * 1.3) or s, Swell.shade(color), { mat = mat, g = o.g or 80, floor = pos.Y + 0.15, life = (o.life or 1.3) * rng:NextNumber(0.8, 1.2), spin = o.spin or 9 })
		end
	end

	---------------------------------------------------------------------------
	-- ВОЛНЫ БЛОКОВ
	-- верх колонны под точкой: место, блок, обычный ли он. nil: там стена или пусто
	local function top(p, high)
		local h = kit.cast(V(p.X, p.Y + 5 + C * 2, p.Z), V(0, -5 - C * 2 - (high or 26), 0))
		local b = h and h.Instance
		if not b or not b:IsA("BasePart") or b.Transparency > 0.05 or #b:GetChildren() > 0 then
			return nil
		end
		local at = V(p.X, h.Position.Y, p.Z)
		local over = kit.cast(at + V(0, C + 0.5, 0), V(0, -C, 0))
		if over and over.Position.Y > at.Y + 1 then
			return nil -- стена: двигать нечему
		end
		local own = math.abs(b.Size.X - C) < 0.5 and math.abs(b.Size.Y - C) < 0.5
		return at, b, own
	end
	Swell.top = top
	-- сколько свободного места от точки в сторону d: до ближайшей стены на двух высотах, не больше far
	function Swell.free(p, d, far)
		local best = far
		for _, high in { 2, 7 } do
			local from = p + V(0, high, 0)
			local h = kit.cast(from, d * far)
			best = h and math.min(best, (h.Position - from).Magnitude) or best
		end
		return best
	end
	local AROUND = { 100, -100, 1, -1, 101, 99, -99, -101 } -- восемь соседей: угол ямы виден и наискосок
	function Swell.run(o)
		local g, rig = o.at, o.rig
		local tall = o.tall or C * 2
		-- сетка блоков: середина ближайшего
		local h = kit.cast(g + V(0, 5, 0), V(0, -26, 0))
		local b0 = h and h.Instance
		local own = b0 and b0:IsA("BasePart") and math.abs(b0.Size.X - C) < 0.5
		local org = own and V(b0.CFrame.Position.X, g.Y, b0.CFrame.Position.Z) or g
		local cols = {}
		for x = -o.rows, o.rows do
			for z = -o.rows, o.rows do
				local p = org + V(x * C, 0, z * C)
				local d = V(p.X - g.X, 0, p.Z - g.Z)
				if d.Magnitude > (o.rows + 0.5) * C or d.Magnitude < (o.from or 0) then
					continue
				end
				table.insert(cols, { i = x, j = z, y = 0, x = p.X, z = p.Z, far = d.Magnitude, out = d.Magnitude > 0.5 and d.Unit or V(0, 0, -1), n = rng:NextNumber(), look = 0 })
			end
		end
		-- край ямы (o.rim): сосед ниже. Такой блок виден сбоку целиком, поэтому он только подскакивает: столб или наклон смотрелись бы чужой плитой
		local net = {}
		for _, col in cols do
			net[col.i * 100 + col.j] = col
		end
		local function brink(col)
			for _, d in AROUND do
				local e = net[col.i * 100 + col.j + d]
				if e and e.p and (not e.b or not e.b.Parent or e.p.Y < col.p.Y - C * 0.6) then -- блок соседа уже сломан или ниже
					return true
				end
			end
			return false
		end
		local function bare(col)
			if col.b and col.own and col.b.Parent then
				col.b.LocalTransparencyModifier = 0
			end
			if col.q then
				lib.give("box", col.q)
				col.q = nil
			end
			col.on = false
			col.y = 0
		end
		-- щели между соседями: ближние первыми, света хватит не всем
		local seams, spare = {}, 0
		if o.seams then
			spare = o.seams.n
			local map = {}
			for _, col in cols do
				map[col.i * 100 + col.j] = col
			end
			for _, a in cols do
				for q = 1, 2 do
					local b = map[(a.i + (q == 1 and 1 or 0)) * 100 + a.j + (q == 2 and 1 or 0)]
					if b then
						local at = V((a.x + b.x) / 2, 0, (a.z + b.z) / 2)
						table.insert(seams, {
							a = a, b = b, at = at, half = q == 1 and V(0, 0, C / 2) or V(C / 2, 0, 0), far = V(at.X - g.X, 0, at.Z - g.Z).Magnitude, on = 0,
							cut = rng:NextNumber() < 0.52, -- у остальных трещина видна, только когда они встали стеной
							turn = ANG(0, (q == 1 and 0 or math.pi / 2) + rng:NextNumber(-0.2, 0.2), 0) * ANG(0, 0, rng:NextNumber() < 0.5 and math.pi or 0), long = C * rng:NextNumber(0.95, 1.55), kind = rng:NextInteger(1, 4),
						})
					end
				end
			end
			table.sort(seams, function(x, y)
				return x.far < y.far
			end)
		end
		-- одна трещина: светлая середина и тёмная кромка. Без Mesh API это просто линия
		local real = Forms.solid("slit1")
		local function open(e, wall, near) -- вдали без кромки: там она рябит точками
			if not real then
				e.h = Light.line("solid", { bright = 1.7, z = 0.25 })
				return
			end
			e.wall = wall
			e.h = Forms.take(wall and "rib" .. e.kind or "slit" .. e.kind, WHITE, Enum.Material.Neon)
			e.rim = near and kit.QUALITY >= 1 and Forms.take(wall and "ribrim" .. e.kind or "slitrim" .. e.kind, NIGHT, SMOOTH) or nil
		end
		local function shut(e)
			Forms.give(e.h)
			if e.rim then
				Forms.give(e.rim)
			end
			e.h, e.rim, e.tone = nil, nil, nil
		end
		local function glow(t, dt, eye)
			for _, e in seams do
				local a, b = e.a, e.b
				local want = 0
				local tall2 = 0 -- оба соседа стоят стеной: насколько
				if a.p and b.p and a.b and b.b then
					tall2 = math.min(a.y, b.y)
					want = tall2 > 3.5 and math.clamp((tall2 - 3.5) / 3, 0, 1) or math.clamp((math.abs(a.y - b.y) - 0.7) / 3.2, 0, 1)
					if o.seams.charge then
						want = math.max(want, o.seams.charge(e, t))
					end
				end
				e.on += (want - e.on) * math.min(1, dt * 14)
				if e.on > 0.03 then
					-- часть света бережём для стены: щели на полу ближе и разобрали бы всё
					if e.h and real and e.wall ~= (tall2 > 3.5) then
						shut(e)
						spare += 1
					end
					if not e.h and (e.cut or tall2 > 3.5) and spare > (tall2 > 3.5 and 0 or o.seams.keep or 0) then
						spare -= 1
						open(e, tall2 > 3.5, (eye - e.at).Magnitude < 44)
					end
					if e.h then
						-- свет лежит у подножия того, что выше: на верхней грани нижнего
						local low = math.min(a.p.Y + a.y, b.p.Y + b.y) + 0.1
						local mid = V(e.at.X, low, e.at.Z)
						local w = (0.07 + 0.5 * e.on) * math.clamp((eye - mid).Magnitude / 30, 0.1, 1) ^ 1.4 -- у самой камеры тоньше: иначе вместо щели видна труба
						if tall2 > 3.5 then
							-- трещина между столбами: с внутренней стороны, от верха вниз
							local inn = e.half * (e.half:Dot(V(g.X - e.at.X, 0, g.Z - e.at.Z)) > 0 and 1.1 or -1.1)
							local foot = V(e.at.X, math.max(a.p.Y, b.p.Y) - 1, e.at.Z) + inn
							local head = V(foot.X, low, foot.Z)
							if real then
								local long = math.max(0.5, low - foot.Y)
								local cf, size = CFrame.lookAt(head, foot, inn.Unit), V(long * math.min(1.6, w * 26 / long), long * 0.6, long)
								Forms.put(e.h, cf, size)
								if e.rim then
									Forms.put(e.rim, cf, size)
								end
							else
								Light.put(e.h, foot, head, w * 1.7, 0.2, WHITE, 0, 0.1)
							end
						elseif real then
							-- лежит на нижнем блоке у подножия верхнего, поэтому не прячется в нём
							local down = a.p.Y + a.y < b.p.Y + b.y and a or b
							local off = V(down.x - e.at.X, 0, down.z - e.at.Z) * math.clamp(math.abs(a.y - b.y) / 3, 0, 1) * 0.22
							local cf = CF(mid + off) * e.turn
							local long = e.long * (0.35 + 0.65 * math.min(1, e.on * 1.6))
							local size = V(w * 19, long * 0.8, long)
							Forms.put(e.h, cf, size)
							if e.rim then
								Forms.put(e.rim, cf, size)
							end
							-- разгорается ступенями, чтобы не красить каждый кадр
							local tone = math.floor(4 * e.on + 0.5)
							if tone ~= e.tone then
								e.tone = tone
								Forms.paint(e.h, (o.seams.tint or ICE):Lerp(WHITE, tone / (o.seams.tint and 7 or 4)))
								Forms.fade(e.h, 0.55 * (1 - tone / 4) ^ 2)
							end
						else
							Light.put(e.h, mid - e.half, mid + e.half, w, w, WHITE:Lerp(o.seams.tint or ICE, o.seams.tint and 0.6 or 1 - e.on), 0.75 * (1 - e.on) ^ 2)
						end
					end
				elseif e.h then
					shut(e)
					spare += 1
				end
			end
		end
		local function stop()
			for _, col in cols do
				bare(col)
			end
			for _, e in seams do
				if e.h then
					shut(e)
				end
			end
		end
		local ended = false
		Forms.act(o.life, nil, function(t, _, dt)
			if ended then
				return true
			end
			local cam = workspace.CurrentCamera
			local eye = cam and cam.CFrame.Position or g + V(0, 50, 50)
			local me = lib.alive(rig) and rig.frames.root * Vector3.zero or nil
			for i, col in cols do
				if col.b == nil or not col.b.Parent then
					-- блока нет: ищем, что открылось под ним. Не все в один кадр
					if t < col.look then
						continue
					end
					bare(col)
					col.look = t + (o.quick and i % 3 * 0.017 or 0.1 + i % 5 * 0.02) -- quick: земля ломается прямо под волной, ждать нельзя
					local at, b, mine = top(V(col.x, g.Y, col.z), o.deep)
					if not at then
						col.look = t + 0.4
						col.b = nil
						continue
					end
					col.p, col.b, col.own = at, b, mine
				end
				local y, tilt, lay = o.move(col, t)
				if me and me.Y > col.p.Y - 2 then
					-- под героем и рядом с ним спокойно
					local calm = Forms.ss(C * 0.75, C * (o.calm or 1.5), V(me.X - col.p.X, 0, me.Z - col.p.Z).Magnitude)
					y *= calm
					tilt *= calm
				end
				-- у самой камеры блок не встаёт, иначе закроет весь экран
				local close = Forms.ss(C * 1.3, C * 2.4, (eye - col.p).Magnitude)
				y, tilt = y * close, tilt * close
				if o.clear and me and y > 0 then
					-- столб между камерой и героем не поднимается выше взгляда: в яме камера низко, и он закрыл бы весь удар
					local to = V(me.X - eye.X, 0, me.Z - eye.Z)
					local way = V(col.p.X - eye.X, 0, col.p.Z - eye.Z)
					local dir = to.Magnitude > 0.1 and to.Unit or V(0, 0, 1)
					local along = way:Dot(dir)
					if along > -C * 1.5 and along < to.Magnitude then
						local room = math.max(0, eye.Y + (me.Y + 2 - eye.Y) * math.clamp(along / math.max(1, to.Magnitude), 0, 1) - 2 - col.p.Y)
						local side = Forms.ss(C * 2.2, C * 1.35, (way - dir * along).Magnitude)
						local cut = 1 - side * (1 - math.min(1, room / y))
						y, tilt = y * cut, tilt * cut
					end
				end
				local long = tall
				if o.rim and brink(col) then
					y, tilt, lay, long = math.clamp(y, 0, C * o.rim), 0, nil, C * 0.985
				end
				local on = col.own and math.abs(y) + math.abs(tilt) * 4 > 0.05 or not col.own and y > 0.05
				if on then
					if not col.q then
						col.q = lib.take("box", col.b.Color, 0, col.b.Material)
						col.tone, col.long = 0, nil
					end
					-- гребень светлее земли: ночью видно, как катится волна. Ступенями, чтобы не красить каждый кадр
					local tone = math.floor(math.clamp((y - 0.8) / 7, 0, 1) * (0.75 + 0.5 * col.n) * 6 * (o.pale or 1) + 0.5) -- pale: насколько гребень светлеет
					if tone ~= col.tone then
						col.tone = tone
						-- тот же цвет, только светлее: днём столб не сереет
						local c = col.b.Color
						local m, k = 1 / math.max(c.R, c.G, c.B, 0.4), tone / 8
						col.q.Color = c:Lerp(Color3.new(math.min(1, c.R * m), math.min(1, c.G * m), math.min(1, c.B * m)), k):Lerp(WHITE, 0.22 * k)
					end
					if col.own then
						col.b.LocalTransparencyModifier = 1 -- каждый кадр: прошлая волна по тем же блокам могла закончиться позже и вернуть их
					end
					col.on = true
					col.q.Transparency = 0
					if lay and lay > 0 then
						-- отломилось по линии земли: настоящий блок снова на месте, наружу валится только то, что торчало
						if col.own then
							col.b.LocalTransparencyModifier = 0
						end
						local edge = col.out * C * 0.5
						local sink = V(0, -math.max(0, lay - 1.5) * C * 1.1, 0)
						lay = math.min(lay, 1.5)
						col.long = nil
						col.q.Size = V(C * 0.985, math.max(0.2, y), C * 0.985)
						col.q.CFrame = CF(col.p + edge + sink) * ANG(col.out.Z * lay, 0, -col.out.X * lay) * CF(-edge) * ANG(col.out.Z * tilt, 0, -col.out.X * tilt) * CF(0, y / 2, 0)
					else
						if col.long ~= long then
							col.long = long
							col.q.Size = V(C * 0.985, long, C * 0.985)
						end
						col.q.CFrame = CF(col.p + V(0, y, 0)) * ANG(col.out.Z * tilt, 0, -col.out.X * tilt) * CF(0, -long / 2, 0)
					end
				elseif col.on then
					bare(col)
				end
				col.y = on and (lay and lay > 0 and 0 or y) or 0
			end
			if o.seams then
				glow(t, dt, eye)
			end
		end)
		Swell.when(o.life - 0.02, function()
			ended = true
			stop()
		end)
		return cols
	end

	-- ВОЛНА ПО НАСТОЯЩИМ БЛОКАМ: катится от места удара, блоки встают и ложатся. rows: на сколько блоков, high: высота в студах
	function Swell.roll(g, rig, o)
		local cam = workspace.CurrentCamera
		local lens = lib.flatDir((cam and cam.CFrame.Position or V(0, 1e4, 0)) - g)
		local high, speed = o.high or 5, o.speed or 46
		Swell.run({
			at = g, rows = kit.QUALITY < 1 and math.max(2, o.rows - 1) or o.rows, life = o.life or 0.95, rig = rig, tall = high * 1.6, calm = 1.4, deep = 44, quick = true, clear = true, pale = 0.35, rim = 0.4,
			move = function(col, t)
				local x = col.far - speed * t
				local w = x > 0 and 4 or 8
				local low = 1 - 0.85 * Forms.ss(0.1, 0.8, col.out:Dot(lens))
				local y = high * (0.75 + 0.5 * col.n) * math.exp(-(x / w) ^ 2) * low * (1 - 0.45 * Forms.ss(0, (o.rows + 0.5) * 6, col.far)) * (1 - Forms.ss(0.75, 1, t / (o.life or 0.95)))
				return y, -0.05 * y * (x > 0 and 1 or -0.6)
			end,
		})
	end
	return Swell
end
