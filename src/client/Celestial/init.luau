-- CELESTIAL ANNIHILATION (Tolm, F), по сценарию и ролику владельца 2027-01-02: копит над мечом шар энергии, разворачивается на 180 градусов и выбрасывает его.
-- Один снаряд, одна детонация, одна волна. Движение: shared/CelestialClipData (Blender). Когда и куда бьёт: SkillShapes (celest).
-- Рисуют: Orb (шар, тучи, молнии), Glass (стекло пространства), Comet (снаряд), Nova (взрыв). Кисть и живые сетки общие с Azure Slash.
-- Землю, камни и пыль берёт общие (Dusk, Swell, Scarlet, Dust): они знают про сломанные блоки.
return function(Fx, Azure, lib)
	local Sun = { List = {} } -- List: замахи прямо сейчас
	local kit, Light, Cine = Fx.kit, Fx.Light, Fx.Cine
	local Orb, Glass, Comet, Nova = require(script.Orb), require(script.Glass), require(script.Comet), require(script.Nova)
	local Slash, Paint = require(script.Parent.Azure.Slash), require(script.Parent.Azure.Paint)
	local S, Swell, Scar = lib.S, lib.Swell, lib.Scar
	local Dusk = require(script.Parent.Dusk)(Fx, lib.tide, Swell, { "FFFFF2", "F6A833", "4A2A06" }) -- плиты и трещины, золотые
	local ground, flatDir, alive = lib.ground, lib.flatDir, lib.alive
	local V, CF = Vector3.new, CFrame.new
	local UP = Vector3.yAxis
	local hex = Color3.fromHex
	local GOLD, PALE, BLUE, NIGHT = hex("FFD469"), hex("FFFFF2"), hex("61DBFF"), hex("020509")
	local LOW = kit.QUALITY < 1
	local smooth = Paint.smooth
	local casts, flights, novas = Sun.List, {}, {}
	local clock = 0
	local rng = Random.new()
	-- ВРЕМЯ в секундах удара: выпуск, начало разворота, начало последнего взмаха
	local REL, TURN, SWING = S.TollWind.celest, 0.75, 1.07
	Sun.Dome = 2.1 -- во сколько раз купол взрыва шире зоны удара
	-- секунда ключа в Blender -> секунда в игре (GAME в celestial/blender/clock.py): скрученный держит вес, потом взмах
	local GAME = { { 0, 0 }, { 0.45, 0.36 }, { 0.72, 0.55 }, { 0.83, 0.645 }, { 0.99, 0.805 }, { 1.035, 0.87 }, { 1.07, 1.06 }, { 1.15, 1.16 }, { 1.25, 1.25 }, { 1.31, 1.29 }, { 1.38, 1.35 }, { 1.5, 1.62 }, { 1.8, 1.93 }, { 2.1, 2.1 } }
	local function bend(a, b)
		return function(t)
			for i = 2, #GAME do
				local p, q = GAME[i - 1], GAME[i]
				if t <= q[a] then
					return p[b] + (q[b] - p[b]) * (t - p[a]) / (q[a] - p[a])
				end
			end
			return t
		end
	end
	local toKey, toGame = bend(2, 1), bend(1, 2)
	local function vec(q)
		return vector.create(q.X, q.Y, q.Z)
	end
	local function raw(q)
		return V(q.x, q.y, q.z)
	end

	local function light(p, k, focus)
		Fx.addShake(0.42 * k, p)
		Fx.addGlow(0.26 * k, p)
		kit.light(p + V(0, 2, 0), GOLD, 40, 6 * k, 0.6)
		if focus then
			Cine.punch(3.4 * k)
		end
	end
	local function dust(p, r, k)
		Scar.dust(p, r * 0.2, r, 2.2 * k, { life = 0.55 + 0.3 * k, color = kit.stuff(p):Lerp(PALE, 0.25) })
	end

	-- мягкое золотое зарево вокруг светящегося: fn(t) -> место, размер, сила
	local function glow(life, fn)
		local a, b = Light.board("glow", { bright = 1.3, z = 1 }), Light.board("glow", { bright = 2, z = 1.4 })
		Fx.Forms.act(life, { a, b }, function(t, k)
			local p, r, s = fn(t, k)
			if not p or s < 0.02 then
				Light.show(a, V(0, 1e4, 0), 0.01, GOLD, 1)
				Light.show(b, V(0, 1e4, 0), 0.01, GOLD, 1)
				return
			end
			Light.show(a, p, r * 2.6, hex("FFB04A"), 1 - 0.42 * s)
			Light.show(b, p, r * 1.3, PALE, 1 - 0.55 * s)
		end)
	end

	-- радиус плазмы и оболочки: растут, пока копит, в развороте сжимаются, к выпуску самые плотные
	local function size(t)
		-- в развороте сжат в кулак: сидит на острие, героя не закрывает (владелец, 2027-01-02: «поправить шар»)
		local r = 0.35 + 3.15 * smooth(0.42, 0.74, t) - 2.25 * smooth(0.75, 0.86, t) + 1.85 * smooth(1.13, REL, t)
		return r, r * (2.1 - 0.5 * smooth(0.76, 0.9, t))
	end
	-- где центр шара: на острие, но за быстрым мечом он отстаёт, тяжёлый. q: секунда записи
	local function heart(c, blade, q, r)
		local lag = c.lag or 0.028
		local g, _, _, tip = blade(q)
		local g2, _, _, t2 = blade(q - lag)
		local _, _, _, t3 = blade(q - lag * 2)
		local at = tip * 0.4 + t2 * 0.35 + t3 * 0.25
		local out = (tip + t2) / 2 - (g + g2) / 2
		at += (out.Magnitude > 0.01 and out.Unit or UP) * (r * 0.62)
		-- в развороте меч проходит между камерой и героем: шар уходит вбок, героя видно всегда
		local eye, hub = raw(Paint.eye()), (c.rig.frames.torso or c.rig.frames.root).Position
		local look = hub - eye
		local long = look.Magnitude
		if long > 8 and long < 160 then
			look /= long
			local deep = (at - eye):Dot(look)
			local near = smooth(1, 5, long - deep) -- 1: шар ближе к камере, чем герой
			if near > 0 then
				local off = at - (eye + look * deep)
				local want = r * 1.2 + 1.5
				if off.Magnitude < want then
					local right = look:Cross(UP)
					right = right.Magnitude > 0.1 and right.Unit or V(1, 0, 0)
					local way = off + right * 1.5
					at += (way.Magnitude > 0.1 and way.Unit or right) * ((want - off.Magnitude) * near)
				end
			end
		end
		-- не тонет в полу под ногами
		return V(at.X, math.max(at.Y, c.feet.Y + r * 0.5), at.Z)
	end

	function Sun.ready(c, shapes, wind, focus)
		Azure.warm()
		local rig = c.rig
		c.at, c.wind, c.focus, c.seed = clock, wind, focus, rng:NextInteger(1, 900)
		for k, v in Sun.Cine or {} do -- длинная сцена: своё время, тучи шире (celestial/film.luau)
			c[k] = v
		end
		c.air = (rig.airW or 0) > 0.4 or rig.inAir == true
		c.map, c.back = c.map or toKey, c.back or toGame
		local back = c.back
		table.insert(casts, c)
		local function when(t, fn)
			Swell.when(back(t), function()
				if alive(rig) then
					fn(ground((rig.frames.root or rig.frames.torso).Position + V(0, 1, 0)))
				end
			end)
		end
		if not c.air then
			lib.heave(c, wind, 16, 14, 7, c.stones or 1.6)
			when(0.38, function(g) -- отшагнул под весом
				dust(g, 9, 0.7)
				light(g, 0.35, focus)
			end)
			when(0.72, function(g)
				dust(g, 15, 0.8)
			end)
			when(0.99, function(g) -- поставил ногу сзади: весь вес на ней
				dust(g, 11, 0.9)
				light(g, 0.5, focus)
			end)
			when(1.04, function(g) -- держит: пол под ним проседает, крошка поднимается
				dust(g, 13, 0.8)
				Cine.punch(focus and 1.6 or 0)
			end)
			when(1.19, function(g) -- ступня упала вперёд всем весом
				local at = g + c.dir * 2
				light(at, 0.8, focus)
				dust(at, 17, 1.2)
				Swell.rocks(at + V(0, 0.4, 0), kit.stuff(g), select(2, kit.stuff(g)), { n = LOW and 5 or 14, r = 2, speed = 34, size = 1.5, slab = 0.35, open = true })
			end)
			when(1.1, function(g) -- оттолкнулся: под стопой лопнуло
				Swell.rocks(g + V(0, 0.4, 0) - c.dir * 1.2, kit.stuff(g), select(2, kit.stuff(g)), { n = LOW and 5 or 12, r = 1.2, speed = 26, size = 1.2, slab = 0.3, open = true })
			end)
		end
		for i, t in { 0.16, 0.3, 0.44, 0.58, 0.7, 0.86 } do -- разряды всё чаще и выше, перед выпуском тихо
			Swell.when(back(t), function()
				if alive(rig) then
					Fx.heroSound(c.heroId, "k4", c.feet, 0.75 + 0.1 * i)
				end
			end)
		end
		local lamp = Swell.lamp
		if lamp then
			lamp(wind, 46, GOLD, function(t)
				if not c.orb then
					return c.feet + V(0, 9, 0), 0
				end
				return c.orb, 6 * smooth(0.4, 0.8, c.map(t))
			end)
		end
		glow(wind + 0.1, function()
			return not c.gone and alive(rig) and c.orb or nil, 2.6 * size(c.map(clock - c.at)), smooth(0.3, 0.5, c.map(clock - c.at))
		end)
		if focus then
			Cine.night(0.8, wind + 2.6, NIGHT)
			Cine.hold(-12, wind)
		end
	end

	function Sun.fire(shapes, c, heroId, focus)
		Azure.warm()
		local s, last = shapes[1], shapes[#shapes]
		local fly, W = S.sunFly(s.far), last.r
		local live = c and alive(c.rig)
		local from = live and c.orb or s.a + s.d * 4
		local goal = last.top
		local d = (goal - from).Magnitude > 2 and (goal - from).Unit or s.d
		-- точка удара внутри камня: взрыв рисуем там, где снаряд вошёл
		local hit = kit.cast(from, goal - from)
		local depth = hit and (goal - hit.Position).Magnitude or 0
		if depth > 2.5 and depth < W * 1.6 then
			goal = hit.Position
		end
		local p = { from = from, to = goal, dir = d, fly = fly, t0 = clock, seed = rng:NextInteger(1, 900), born = select(1, size(REL)), next = 6 }
		table.insert(flights, p)
		if c then
			c.gone, c.release, c.shot = clock, from, d
		end
		-- ВЫПУСК: вспышка, отдача камеры назад, пол под ногами лопнул, воздух ударил в стороны
		light(from, 2, focus)
		Light.flare(from, 16, PALE, 0.2)
		if live and not c.air then
			local g = ground((c.rig.frames.root or c.rig.frames.torso).Position + V(0, 1, 0))
			dust(g, 20, 1.3)
			local color, mat = kit.stuff(g)
			Swell.rocks(g + V(0, 0.4, 0) + c.dir * 2, color, mat, { n = LOW and 8 or 20, r = 2.5, speed = 40, size = 1.8, slab = 0.35, open = true })
		end
		if focus then
			Cine.hold(13, fly + 0.9)
		end
		if Swell.lamp then
			Swell.lamp(fly, 54, GOLD, function(t)
				return Comet.at(p, t), 8
			end)
		end
		glow(fly + 0.1, function(t)
			return Comet.at(p, t), 15, t < fly and 1 or 0
		end)
		local hiss = Fx.heroLoop(heroId, "f4", from)
		Swell.when(fly + 0.02, function()
			Fx.fadeLoop(hiss, 0.12)
			local top = c and c.feet and c.feet.Y or s.a.Y - 3
			local g = ground(goal)
			local near = math.abs(g.Y - goal.Y) < W * 0.8
			local at = near and V(goal.X, math.max(g.Y, math.min(goal.Y, top + W)), goal.Z) or goal
			local e = Nova.new(at, near, d, clock, W * Sun.Dome)
			e.rate = c and c.nova or 1
			table.insert(novas, e)
			Light.flare(at, W * 5.6, PALE, 0.45)
			glow(2.2, function(t)
				return at + V(0, 4, 0), W * (2.9 * math.min(1, t * 14) - 0.5 * t), 1.3 * (1 - smooth(0.35, 2.2, t))
			end)
			-- огненное облако: настоящие клубы, светятся сами
			for i = 1, LOW and 4 or 8 do -- белое сердце облака
				local dir = V(rng:NextNumber(-1, 1), rng:NextNumber(0.1, 1), rng:NextNumber(-1, 1)).Unit
				Fx.Dust.plume(at + V(0, 4, 0) + dir * W * 0.1, dir, 6, { size = 18, speed = W * 1.1, life = 0.8, spread = 30, drag = 4, up = 4, tr = 0.12, glow = 1, color = hex("FFF3CF"), area = V(4, 4, 4), grain = false })
			end
			for i = 1, LOW and 8 or 30 do
				local a = i / (LOW and 8 or 30) * math.pi * 2
				local dir = V(math.cos(a), rng:NextNumber(0.1, 1.5), math.sin(a)).Unit
				Fx.Dust.plume(at + V(0, 3, 0) + dir * W * (i % 3 == 0 and 0.8 or 0.42), dir, 6, { size = 18, speed = W * (i % 2 == 0 and 2.5 or 1.6), life = 1.5, spread = 22, drag = 4, up = 4, tr = 0.18, glow = 0.85, color = i % 3 == 0 and hex("FFE2A0") or hex("FF9A3A"), area = V(3, 3, 3), grain = false })
			end
			if near then
				local color, mat = kit.stuff(g)
				local steep = s.d.Y < -0.75
				local own = c and c.feet and (V(g.X, 0, g.Z) - V(c.feet.X, 0, c.feet.Z)).Magnitude < W and c.feet or nil
				Dusk.tiles(g, W * 1.15, { turn = rng:NextNumber(0, 6), lift = steep and 7 or 18, hang = 0.3, wait = 0.06, out = steep and 6 or 7, hero = own })
				Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = LOW and 20 or 54, r = W * 0.45, speed = 88, size = 4.6, slab = 0.25, open = true })
				dust(g, W * 2.1, 2.2)
				if not own then -- далеко от героя: настоящая тяжёлая пыль, его она не закроет
					Fx.Dust.ring(g, W * 0.9, LOW and 0.5 or 0.8, { color = color:Lerp(hex("FFE2B0"), 0.35) })
				end
			end
			Fx.heroSound(heroId, "b4", at)
			for i, t in { 0.35, 0.6, 0.95, 1.3 } do
				Swell.when(t, function()
					Fx.heroSound(heroId, "t4", at, 1.15 - 0.13 * i)
				end)
			end
			light(at, 4.4, focus)
			if Swell.lamp then
				Swell.lamp(1.4, 90, GOLD, function(t)
					return at + V(0, 8, 0), 14 * math.exp(-t * 3)
				end)
			end
		end)
	end

	-- время идёт даже без картинки: пока сетки собираются, удар всё равно живёт
	function Sun.step(dt)
		clock += dt
		for i = #casts, 1, -1 do
			local c = casts[i]
			if not alive(c.rig) or not c.rig.frames.handR or c.map(clock - c.at) > REL + 0.2 and clock - (c.gone or clock) > 3.4 or clock - c.at > c.wind + 6 then
				table.remove(casts, i)
			else
				c.feet = c.air and V(c.feet.X, math.min(c.feet.Y, c.rig.frames.torso.Position.Y - 3), c.feet.Z) or c.feet
			end
		end
		for i = #flights, 1, -1 do
			local p = flights[i]
			local age, long = clock - p.t0, (p.to - p.from).Magnitude
			while p.next < long - 4 and p.next / long * p.fly <= age do -- летит низко: пол под ним рвёт и раздвигает
				local q = p.from + p.dir * p.next
				local g = ground(q)
				if math.abs(g.Y - q.Y) < 12 and math.abs(p.dir.Y) < 0.8 then
					local color, mat = kit.stuff(g)
					Swell.rocks(g + V(0, 0.4, 0), color, mat, { n = LOW and 2 or 5, r = 3, speed = 34, size = 1.7, slab = 0.3, open = true })
					if p.next % 12 < 8 then
						dust(g, 12, 0.7)
					end
				end
				p.next += 8
			end
			if age > p.fly + 0.4 then
				table.remove(flights, i)
			end
		end
		for i = #novas, 1, -1 do
			if (clock - novas[i].t0) * novas[i].rate > Nova.Life then
				table.remove(novas, i)
			end
		end
		return casts[1] ~= nil or flights[1] ~= nil or novas[1] ~= nil
	end

	local function charge(c)
		local rig = c.rig
		local real = clock - c.at
		local clip = rig.clip
		local q = clip and clip.t or real -- секунда записи
		local t = c.map(q) -- секунда удара
		local blade = Azure.blade(c)
		local now = clock
		local hub = (rig.frames.torso or rig.frames.root).Position
		-- разряды на самом клинке: холодные
		Slash.charge(t, blade and function(x)
			return blade(x == t and q or x)
		end, hub, c.seed, REL)
		local r, shell = size(t)
		local orb = heart(c, blade, q, r)
		c.orb = orb
		local o = vec(orb)
		if not c.gone then
			local k = smooth(0.3, 0.46, t)
			local p = smooth(0.45, 0.8, t)
			local calm = 1 - smooth(TURN, 1.02, t) -- тучи и молнии остаются там, где он копил
			local sky = c.sky or o
			if t < TURN then
				c.sky = o
				sky = o
			end
			local tall = c.storm or 30
			-- в прыжке тучи выше (воронка не закрывает голову) и тают раньше, чем он начнёт опускаться
			Orb.storm(vector.create(sky.x, c.feet.Y + (c.air and 18 or 13), sky.z), smooth(0.16, 0.5, t) * (1 - (c.air and smooth(0.9, 1.06, t) or smooth(1.15, REL, t))), now, tall, c.seed)
			if t > 0.2 and t < 0.95 then
				Orb.strikes(o, vec(c.feet), smooth(0.2, 0.42, t) * calm * (1 - 0.45 * smooth(0.5, 0.75, t)), now, tall, c.seed)
			end
			Orb.draw(o, r, shell, k, p, now, c.seed)
			Orb.pull(o, r + 1, smooth(0.3, 0.6, t) * (1 - smooth(1.1, 1.2, t)), now)
			if not c.air then
				Orb.heat(vec(c.feet) + vector.create(0, 0.1, 0), smooth(0.1, 0.5, t) * (1 - 0.6 * smooth(1, REL, t)), now, c.seed)
			end
			-- стекло: проступает вместе с шаром, во взмахе вытягивается по ходу меча
			local was = heart(c, blade, q - 0.02, r)
			local go = (orb - was) / 0.02
			local pull = go.Magnitude > 30 and t > TURN and vec(go.Unit * math.min(1.6, go.Magnitude / 90)) or nil
			c.glass = smooth(0.42, 0.95, t)
			Glass.orbit(o, r, c.glass, now, c.seed, pull)
			if t > TURN then
				local spin = smooth(0.8, 0.95, t) * (1 - smooth(1.14, REL, t))
				local look = (rig.frames.pelvis or rig.frames.torso).LookVector
				if spin > 0.02 then
					Orb.spiral(vec(hub), math.atan2(look.Z, look.X), spin, now, c.seed)
				end
				Orb.wake(function(ago)
					return vec(heart(c, blade, math.max(0, q - ago * (c.slow or 1)), r))
				end, r, smooth(TURN, 0.9, t), c.seed)
			end
			if c.focus and t > 0.48 and t < 0.8 then
				Orb.rush(o, 4.4, smooth(0.48, 0.6, t) * (1 - smooth(0.7, 0.8, t)), now, c.seed)
			end
		else
			local u = clock - c.gone
			Glass.burst(u, vec(c.release), 4.4, c.gone, c.seed, vec(c.shot), 3.2)
			if c.focus and u < 0.3 then
				Orb.rush(vec(c.release + c.shot * 10), 5, 1 - u / 0.3, now, c.seed)
			end
		end
		-- след последнего взмаха: бело-голубой
		if t > SWING and t < REL + 0.2 then
			local f = c.back
			Slash.swing(t, f and function(x)
				return blade(f(x))
			end or blade, SWING, REL)
		end
	end
	function Sun.draw()
		for _, c in casts do
			charge(c)
		end
		for _, p in flights do
			Comet.draw(p, clock)
		end
		for _, e in novas do
			Nova.draw(e, e.t0 + (clock - e.t0) * e.rate)
		end
	end
	Sun.raw = raw
	Azure.join(Sun)
	return Sun
end
