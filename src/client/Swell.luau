-- ЗЕМЛЯ ХОДИТ (Hodrek): настоящие блоки вокруг удара поднимаются, проседают и кренятся по одной формуле. Сам блок только прячем на этом экране, вместо него ездит такой же столб:
-- низ столба остаётся в земле, поэтому под поднятым блоком нет дыры. Блок сломали: столб пропал, дальше ходит тот, что открылся под ним.
-- Swell.run{ at, rows, life, rig, move }: move(col, t) -> высота, крен (0: ровно, больше нуля: верх клонится от середины). col: p (верх блока), far (до середины), out (направление от неё), n (случайное число 0..1).
-- Рядом с героем и у самой камеры земля не ходит. Сундуки, табличка руды и ворота стоят как стояли. Пол арены цельный: там поднимаются плиты того же цвета.
-- Здесь же мелочи, общие для скиллов Hodrek: rocks, dust, when, hold, fissure.
return function(Fx, kit, lib)
	local Swell = {}
	local Forms, Drop = Fx.Forms, Fx.Drop
	local S = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").SkillShapes)
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local WHITE, NIGHT = Color3.fromHex("FFFFFF"), Color3.fromHex("04101C")
	local SMOOTH = Enum.Material.SmoothPlastic
	local LOW = kit.QUALITY < 1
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
	-- камни. o: n, r (откуда), speed, size, up (от, до), slab (доля плит), life, g
	function Swell.rocks(pos, color, mat, o)
		for i = 1, o.n do
			local d = round((i + rng:NextNumber(-0.4, 0.4)) / o.n * TAU + (o.turn or 0))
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
				table.insert(cols, { x = p.X, z = p.Z, far = d.Magnitude, out = d.Magnitude > 0.5 and d.Unit or V(0, 0, -1), n = rng:NextNumber(), look = 0 })
			end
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
		end
		local function stop()
			for _, col in cols do
				bare(col)
			end
		end
		local ended = false
		Forms.act(o.life, nil, function(t)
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
					col.look = t + 0.1 + i % 5 * 0.02
					local at, b, mine = top(V(col.x, g.Y, col.z), o.deep)
					if not at then
						col.look = t + 0.4
						col.b = nil
						continue
					end
					col.p, col.b, col.own = at, b, mine
				end
				local y, tilt = o.move(col, t)
				if me and me.Y > col.p.Y - 2 then
					-- под героем и рядом с ним спокойно
					local calm = Forms.ss(C * 0.75, C * (o.calm or 1.5), V(me.X - col.p.X, 0, me.Z - col.p.Z).Magnitude)
					y *= calm
					tilt *= calm
				end
				-- у самой камеры блок не встаёт, иначе закроет весь экран
				local close = Forms.ss(C * 1.3, C * 2.4, (eye - col.p).Magnitude)
				y, tilt = y * close, tilt * close
				local on = col.own and math.abs(y) + math.abs(tilt) * 4 > 0.05 or not col.own and y > 0.05
				if on then
					if not col.q then
						col.q = lib.take("box", col.b.Color, 0, col.b.Material)
						col.q.Size = V(C * 0.985, tall, C * 0.985)
					end
					if not col.on and col.own then
						col.b.LocalTransparencyModifier = 1
					end
					col.on = true
					col.q.Transparency = 0
					col.q.CFrame = CF(col.p + V(0, y, 0)) * ANG(col.out.Z * tilt, 0, -col.out.X * tilt) * CF(0, -tall / 2, 0)
				elseif col.on then
					bare(col)
				end
			end
		end)
		Swell.when(o.life - 0.02, function()
			ended = true
			stop()
		end)
		return cols
	end

	return Swell
end
