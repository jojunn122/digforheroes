-- СКИЛЛЫ MORTHUL, THE PALE COLOSSUS (мировой босс мира 2). Числа в Balance.ColossusSkills, бой ведёт WorldBoss, рисует client/Colossus.
-- cast(wb, s, target, tele): ставит удары через wb:strike и возвращает, сколько секунд скилл занимает босса.
-- Нога и кулак ложатся не под него, а в s.foot стадах впереди: пока замахивается, он шагает так, чтобы попасть в игрока, но не дальше s.slide.
local Colossus = {}

local V = Vector3.new
local function flat(v)
	return V(v.X, 0, v.Z)
end
local function turn(d, a)
	local c, s = math.cos(a), math.sin(a)
	return V(d.X * c - d.Z * s, 0, d.X * s + d.Z * c)
end

function Colossus.cast(wb, s, target, tele)
	local m = wb.boss
	local from = V(m.pos.X, wb.center.Y, m.pos.Z)
	local to = target and target.pos or wb.center
	local dir = flat(to - from)
	dir = dir.Magnitude > 0.1 and dir.Unit or V(0, 0, 1)
	local id, name, phase = s.id, s.name, math.min(wb.phase, 3)
	local kind = "pale_" .. id
	local group = {} -- один скилл бьёт игрока один раз
	-- act: клиент начинает позу. Остальные удары того же скилла приходят без неё
	local function hit(shapes, t, o, frac, push, struck)
		o = o or {}
		wb:strike(shapes, t, frac or s.frac, o.act and name or "", kind, push, o.many and {} or group, o, struck)
	end
	local function away(spot, side, up)
		return function(p)
			local d = flat(p - spot)
			return (d.Magnitude > 0.1 and d.Unit or dir) * side + V(0, up, 0)
		end
	end
	-- куда ударит нога или кулак и где он для этого встанет. Игрок у самых ног: отступит
	local function step(at, goal, reach)
		local d = flat(goal - at)
		d = d.Magnitude > 0.1 and d or dir * 0.1
		local walk = math.clamp(d.Magnitude - s.foot, -14, reach or s.slide or 0)
		local stand = wb:onPlaza(at + d.Unit * walk)
		return stand, stand + d.Unit * math.clamp(d.Magnitude - walk, s.foot * 0.7, s.foot * 1.25), d.Unit
	end

	if id == "stomp" then
		-- все разбежались (def.leap): шагает через полплощади
		local far = flat(to - from).Magnitude > 78
		local stand, spot = step(from, to, far and 120 or nil)
		hit({ { a = spot, r = s.r } }, tele, { act = true, stand = stand }, nil, away(spot, 60, 42))
		hit({ { a = spot, r = s.wave, inner = s.r } }, tele + s.lag, { wave = true, many = true }, s.waveFrac, away(spot, 20, 34))
		wb:slide(stand, tele * 0.15, tele * 0.65)
		return tele + s.lag + 0.4
	elseif id == "march" then
		local at, n = from, s.n[phase]
		local side = wb.rng:NextNumber() < 0.5 and 1 or -1
		for k = 1, n do
			wb:later((k - 1) * s.step, function()
				local p = target and target.key and wb.hooks.pos(target.key)
				local list = wb:targets()
				local goal = #list > 0 and list[(k - 1) % #list + 1].pos or p or to
				local stand, spot = step(at, goal)
				at = stand
				hit({ { a = spot, r = s.r } }, tele, { act = k == 1, stand = stand, side = side * (k % 2 == 0 and -1 or 1), i = k, many = true }, nil, away(spot, 50, 38))
				wb:slide(stand, tele * 0.1, tele * 0.7)
			end)
		end
		return tele + (n - 1) * s.step + 0.4
	elseif id == "fault" then
		local spot, n, shapes = from + dir * s.foot, s.n[phase], {}
		for i = 1, n do
			-- при чётном числе игрок стоит между трещинами, при нечётном в середине средней
			local d = turn(dir, (i - (n + 1) / 2) * 0.48)
			table.insert(shapes, { a = spot, b = spot + d * s.len, r = s.r })
		end
		hit(shapes, tele, { act = true, at = spot }, nil, away(spot, 24, 40))
	elseif id == "rings" then
		-- бьют кольца 1 и 3, потом 2 и 4: переступи туда, куда уже ударило
		local spot = from + dir * s.foot
		for i = 0, 1 do
			local shapes = {}
			for k = 1 + i, #s.rings, 2 do
				table.insert(shapes, { a = spot, r = s.rings[k], inner = s.rings[k - 1] })
			end
			hit(shapes, tele + i * s.lag, { act = i == 0, i = i + 1, at = spot, many = true }, nil, away(spot, 14, 40))
		end
		return tele + s.lag + 0.4
	elseif id == "cero" or id == "abyss" then
		-- луч горит hold секунд: войти в него потом так же плохо, как стоять с самого начала
		local a = from + dir * (s.foot + s.r)
		local b = from + dir * s.len
		local function push(p)
			local d = flat(p - from)
			local out = d - dir * d:Dot(dir)
			return (out.Magnitude > 0.1 and out.Unit or turn(dir, 1.57)) * 46 + dir * 40 + V(0, 36, 0)
		end
		tele = id == "abyss" and s.tele or tele
		hit({ { a = a, b = b, r = s.r } }, tele, { act = true, hold = s.hold, dir = dir }, nil, push)
		for t = 0.2, s.hold - 0.1, 0.2 do
			hit({ { a = a, b = b, r = s.r } }, tele + t, { quiet = true }, nil, push)
		end
		return tele + s.hold + 0.4
	elseif id == "sweep" then
		-- дуга через игрока: спасайся ближе к нему или дальше от него
		local far = math.clamp(flat(to - from).Magnitude, 26, 74)
		local way = wb.rng:NextNumber() < 0.5 and 1 or -1
		local shapes, spots = {}, {}
		for i = 1, s.n do
			local u = (i - 1) / (s.n - 1) * 2 - 1
			spots[i] = from + turn(dir, way * u * s.arc * math.min(1, 50 / far)) * far
		end
		for i = 1, s.n - 1 do
			shapes[i] = { a = spots[i], b = spots[i + 1], r = s.r }
		end
		local burn = tele + s.n * s.step + s.boom
		-- жжёт сам луч, пока ползёт, потом рвётся вся черта
		hit(shapes, burn, { act = true, spots = spots, draw = tele, step = s.step }, nil, away(from, 30, 44))
		for i = 1, s.n - 1 do
			hit({ { a = spots[i], b = spots[i + 1], r = s.r * 0.6 } }, tele + i * s.step, { quiet = true })
		end
		return burn + 0.2
	elseif id == "hail" then
		wb:stroll(tele + s.n * s.step) -- плюётся на ходу
		local list = wb:targets()
		for k = 1, s.n do
			wb:later((k - 1) * s.step, function()
				local t = list[(k - 1) % math.max(1, #list) + 1]
				local p = t and wb.hooks.pos(t.key)
				local spot = wb:randomSpot(p and V(p.X, wb.center.Y, p.Z) or to, k <= #list and 1 or 15)
				hit({ { a = spot, r = s.r } }, tele, { act = k == 1, i = k, many = true }, nil, away(spot, 16, 24))
			end)
		end
		return tele + s.n * s.step
	elseif id == "crush" then
		-- кулак вбивает в песок: игрок не может двинуться stun секунд, и всё это время его никто не трогает
		local stand, spot = step(from, to)
		hit({ { a = spot, r = s.r } }, tele, { act = true, stand = stand, stun = s.stun }, nil, nil, function(key)
			local pl = wb.players[key]
			if pl and pl.alive then
				wb:protect(key, s.stun + s.safe)
				if wb.hooks.stun then
					wb.hooks.stun(key, s.stun)
				end
			end
		end)
		hit({ { a = spot, r = s.wave, inner = s.r } }, tele + s.lag, { wave = true }, s.waveFrac, away(spot, 26, 36))
		wb:slide(stand, tele * 0.1, tele * 0.6)
		return tele + s.lag + 0.7
	end
	return tele
end

return Colossus
