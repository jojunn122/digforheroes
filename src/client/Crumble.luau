-- КАК ЛОМАЕТСЯ ПОРОДА. Раньше блок просто исчезал, и большой удар стирал яму за один миг. Теперь:
-- crack: по недобитому блоку ползут трещины, чем меньше прочности, тем их больше.
-- burst: блоки рушатся волной от точки удара. Пока волна не дошла, блок стоит надтреснутый и дрожит, потом раскалывается на глыбы, они падают и катятся.
-- Сервер уже убрал настоящие блоки, здесь только вид: ничего не держит игрока и не мешает прицелу.
return function(Fx, part)
	local kit = Fx.kit
	local LOW = kit.QUALITY < 1
	local V, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
	local BLACK, WHITE = Color3.new(), Color3.new(1, 1, 1)
	local CELL = 6
	local SPEED, LATE = 95, 0.42 -- с какой скоростью бежит волна и не дольше скольких секунд
	local GHOSTS, LUMPS = LOW and 18 or 56, LOW and 70 or 210
	local rng = Random.new()
	local Crumble = {}
	local ghosts, lumps, sinks = {}, {}, {}

	local function lump(pos, size, color, mat, v)
		if #lumps >= LUMPS then
			return
		end
		local p = part(size, CF(pos) * ANG(rng:NextNumber(0, 6), rng:NextNumber(0, 6), 0), color, 0, nil, mat)
		table.insert(lumps, { p = p, v = v, r = rng:NextUnitVector() * rng:NextNumber(3, 9), t = 0, life = rng:NextNumber(0.75, 1.25), s = size, floor = nil })
	end
	-- блок раскололся. out: куда летят куски
	local function split(b, out)
		local n = LOW and 3 or b.n
		local ground = kit.ground(b.pos - V(0, CELL / 2 - 0.3, 0), 40)
		local from = #lumps
		for i = 1, n do
			local at = V(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), rng:NextNumber(-1, 1)) * CELL * 0.3
			local s = V(rng:NextNumber(0.7, 1.3), rng:NextNumber(0.6, 1.1), rng:NextNumber(0.7, 1.3)) * (i <= 2 and 2.2 or 1.25)
			lump(b.pos + at, s, b.color:Lerp(i % 2 == 0 and BLACK or WHITE, rng:NextNumber(0, 0.16)), b.mat, out * rng:NextNumber(5, 14) + at * 3 + V(0, rng:NextNumber(4, 15), 0))
		end
		for i = from + 1, #lumps do
			lumps[i].floor = ground and ground.Y < b.pos.Y and ground.Y or nil
		end
		if b.dust then
			Fx.Dust.plume(b.pos, V(0, 1, 0), LOW and 2 or 3, { size = 6, life = 0.9, speed = 9, spread = 80, up = 1, tr = 0.5, color = b.color:Lerp(WHITE, 0.2), grain = false })
		end
	end

	-- блок разбился о дно
	function Crumble.shatter(pos, color, mat, n, dust)
		split({ pos = pos, color = color, mat = mat, n = n, dust = dust }, V(rng:NextNumber(-1, 1), 0.2, rng:NextNumber(-1, 1)))
	end
	-- list: { место, цвет, руда, сколько } от сервера. from: где игрок, волна бежит от ближнего к нему блока, total: сколько блоков сломано на самом деле, mat(pos): материал слоя
	function Crumble.burst(list, from, total, mat)
		if Fx.Splitter then
			list = Fx.Splitter.swallow(list, mat) -- блоки из разлома Hodrek падают в него целыми
			if #list == 0 then
				return
			end
		end
		local eye = workspace.CurrentCamera.CFrame.Position
		local few = #list <= 3
		local start, far = list[1][1], math.huge
		for _, b in list do
			local d = (b[1] - from).Magnitude
			if d < far then
				start, far = b[1], d
			end
		end
		from = start
		local n = few and 7 or #list <= 12 and 5 or 4
		for i, b in list do
			if (b[1] - eye).Magnitude < 150 then
				local late = few and 0 or math.min(LATE, (b[1] - from).Magnitude / SPEED)
				local g = { pos = b[1], color = b[2], mat = mat(b[1]), n = n, t = -late, dust = few or i % (LOW and 9 or 4) == 0 }
				local d = b[1] - from
				g.out = d.Magnitude > 1 and d.Unit or V(0, 1, 0)
				if late > 0.04 and #ghosts < GHOSTS then
					g.p = part(V(1, 1, 1) * (CELL - 0.06), CF(b[1]), b[2]:Lerp(BLACK, 0.12), 0, nil, g.mat)
				end
				table.insert(ghosts, g)
			end
		end
		if total >= 20 then
			-- гул обвала
			Fx.addShake(math.min(0.55, total / 300), from)
			Fx.sound("heavy", 0.6)
		end
	end

	-- блок целиком летит на дно и бьётся о него
	function Crumble.sink(from, to, color)
		local p = part(V(1, 1, 1) * (CELL + 0.1), CF(from), color, 0, nil, Enum.Material.Slate)
		table.insert(sinks, { p = p, y = from.Y, to = to, v = 0, color = color })
	end

	---------------------------------------------------------------------------
	-- ТРЕЩИНЫ на недобитых блоках: тонкие тёмные полосы на гранях, одни и те же у одного блока
	local hurt = {} -- { b, folder, stage }
	local KEEP = LOW and 3 or 8
	local function wipe(h)
		for _, p in h.list do
			p:Destroy()
		end
		table.clear(h.list)
	end
	local function draw(h, stage)
		wipe(h)
		h.stage = stage
		local r = Random.new(h.b:GetAttribute("k") or 1)
		local color = h.b.Color:Lerp(BLACK, 0.72)
		for side = 0, 5 do
			local face = side < 4 and ANG(0, side * math.pi / 2, 0) or ANG(side == 4 and math.pi / 2 or -math.pi / 2, 0, 0)
			local cf = h.b.CFrame * face * CF(0, 0, CELL / 2 + 0.02)
			local x0, y0 = r:NextNumber(-1, 1), r:NextNumber(-1, 1)
			for ray = 1, 4 do
				local a = ray / 4 * math.pi * 2 + r:NextNumber(-0.5, 0.5)
				local x, y = x0, y0
				for seg = 1, 3 do
					local len = r:NextNumber(0.7, 1.3)
					local x1, y1 = math.clamp(x + math.cos(a) * len, -2.9, 2.9), math.clamp(y + math.sin(a) * len, -2.9, 2.9)
					local d = math.sqrt((x1 - x) ^ 2 + (y1 - y) ^ 2)
					-- чем сильнее побит, тем длиннее и шире
					if seg <= stage and d > 0.1 then
						local p = part(V(d + 0.06, (0.2 - seg * 0.04) * (0.7 + stage * 0.2), 0.05), cf * CF((x + x1) / 2, (y + y1) / 2, 0) * ANG(0, 0, math.atan2(y1 - y, x1 - x)), color, 0, nil, Enum.Material.SmoothPlastic)
						table.insert(h.list, p)
					end
					x, y = x1, y1
					a += r:NextNumber(-0.8, 0.8)
				end
			end
		end
	end
	-- по этому блоку сейчас бьют: следим за его прочностью
	function Crumble.watch(b)
		for _, h in hurt do
			if h.b == b then
				h.at = os.clock()
				return
			end
		end
		table.insert(hurt, { b = b, list = {}, stage = 0, at = os.clock() })
		if #hurt > KEEP then
			wipe(table.remove(hurt, 1))
		end
	end

	local slow = 0
	function Crumble.step(dt)
		for i = #ghosts, 1, -1 do
			local g = ghosts[i]
			g.t += dt
			if g.t >= 0 then
				if g.p then
					g.p:Destroy()
				end
				split(g, g.out)
				ghosts[i] = ghosts[#ghosts]
				ghosts[#ghosts] = nil
			elseif g.p and g.t > -0.16 then
				-- волна рядом: блок дрожит и темнеет
				g.p.CFrame = CF(g.pos + rng:NextUnitVector() * 0.16)
				g.p.Color = g.color:Lerp(BLACK, 0.3)
			end
		end
		for i = #sinks, 1, -1 do
			local c = sinks[i]
			c.v += 110 * dt
			c.y -= c.v * dt
			if c.y <= c.to.Y then
				c.p:Destroy()
				table.remove(sinks, i)
				local floor = c.to - V(0, CELL / 2 - 0.2, 0)
				Fx.Dust.plume(floor, V(0, 1, 0), LOW and 3 or 6, { size = 6, life = 0.9, speed = 12, spread = 85, up = 1, tr = 0.45, color = c.color:Lerp(WHITE, 0.2), grain = false })
				Fx.chunks(floor, c.color, 4, 16)
				Fx.addShake(0.25, c.to)
				Fx.sound("crunch", 0.8)
			else
				c.p.CFrame = CF(c.to.X, c.y, c.to.Z)
			end
		end
		for i = #lumps, 1, -1 do
			local c = lumps[i]
			c.t += dt
			if c.t >= c.life then
				c.p:Destroy()
				lumps[i] = lumps[#lumps]
				lumps[#lumps] = nil
			else
				c.v -= V(0, 95 * dt, 0)
				local cf = (c.p.CFrame + c.v * dt) * ANG(c.r.X * dt, c.r.Y * dt, c.r.Z * dt)
				local low = c.floor and c.floor + c.s.Y * 0.4
				if low and cf.Position.Y < low and c.v.Y < 0 then
					-- ударился о дно: подскочил и катится
					cf += V(0, low - cf.Position.Y, 0)
					c.v, c.r = V(c.v.X * 0.55, -c.v.Y * 0.28, c.v.Z * 0.55), c.r * 0.5
				end
				c.p.CFrame = cf
				local k = math.clamp((c.life - c.t) / 0.3, 0, 1)
				if k < 1 then
					c.p.Size = c.s * math.max(0.02, k)
				end
			end
		end
		slow -= dt
		if slow <= 0 then
			slow = 0.08
			for i = #hurt, 1, -1 do
				local h = hurt[i]
				local left = h.b.Parent and h.b:GetAttribute("h")
				if not h.b.Parent or os.clock() - h.at > 20 then
					wipe(h)
					table.remove(hurt, i)
				elseif left then
					local stage = left < 0.35 and 3 or left < 0.7 and 2 or 1
					if stage ~= h.stage then
						draw(h, stage)
					end
				end
			end
		end
	end
	function Crumble.count()
		return #ghosts, #lumps + #sinks, #hurt
	end
	return Crumble
end
