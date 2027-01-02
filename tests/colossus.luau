-- Мировой босс мира 2 Morthul, the Pale Colossus. Части можно запускать одновременно (fx ещё и TOUCH=1 и NOMESH=1):
-- lune run tests/colossus.luau fx      рисунок: выход и смерть с камерой и SKIP, каждый скилл в каждой фазе. Нет ошибок, на пике не больше деталей, чем можно, потом всё убрано
-- lune run tests/colossus.luau server  правила: порядок скиллов по фазам, шаг к игроку, луч горит и ловит вошедшего, кулак оглушает и бережёт, его отдых, от каждого удара можно уйти
-- lune run tests/colossus.luau live    настоящие клиент и сервер: свой портал у мира 2, выход, фазы, оглушение, победа, награда, выход с арены
-- lune run tests/colossus.luau arena   пустыня: собралась, на площади пусто, деталей в меру, вдали прячется
local process = require("@lune/process")
local E = require("./env")
local MODE = process.args[1] or "fx"
E.skipRigs = MODE == "server"
E.seed = 5
E.touch = process.env.TOUCH ~= nil
local NOMESH = process.env.NOMESH ~= nil
if MODE == "live" then E.body = E.r15 end
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S = game.ReplicatedStorage.Shared
local V3, CF = E.env.Vector3, E.CF
local function flat(v) return V3.new(v.X, 0, v.Z) end
local base = V3.new(0, 1000, 0)

local function fight(me, sent)
	local B = E.req(S.Balance)
	local WB = E.req(game.ServerScriptService.Server.WorldBoss)
	local wb = setmetatable({ boss = { id = 1, pos = base + V3.new(0, 0, -30), alive = true, max = 1e6, hp = 1e6, scale = 10 }, center = base, R = B.WB.Plaza, phase = 1, rage = false, time = 0, fightId = 1, state = "fight", pending = {}, zones = {}, coming = {}, cool = {},
		players = { me = { alive = true, hp = 100, max = 100, safe = 0 } }, mobs = {}, nextId = 2, dmg = {}, rng = E.Random.new(4), def = B.WBById.colossus,
		hooks = { pos = function() return me.at end, send = function(_, k, a, b, c) if k == "dHp" then me.hits = (me.hits or 0) + ((c or 0) > 0 and 1 or 0) end end, push = function(_, v) me.push = v end, down = function() end, stun = function(_, t) me.stun = t end } }, WB)
	wb.mobs[1] = wb.boss
	wb.sendAll = function(_, ...) sent(...) end
	wb.serve = function(dt)
		wb.time += dt
		local due, keep = {}, {}
		for _, q in wb.pending do table.insert(q.at <= wb.time and due or keep, q) end
		wb.pending = keep
		for _, q in due do q.fn() end
		local m = wb.boss
		if m.slide then
			local k = math.clamp((wb.time - m.slide.t0) / m.slide.time, 0, 1)
			m.pos = m.slide.a:Lerp(m.slide.b, k)
			if k >= 1 then m.slide = nil end
		end
	end
	return wb, B
end

if MODE == "fx" then
	E.join()
	E.camFixed = true
	local Rig = E.req(S.Rig)
	E.floorY = 1000
	if NOMESH then local Kit = E.req(S.MeshKit); Kit.load = function() end; table.clear(Kit.kits) end
	local cam = game.Workspace.CurrentCamera
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	if not NOMESH then for _ = 1, 100 do E.step(0.05) end; Rig.loadMesh("ColossusMesh") end
	local Co = Fx.Colossus
	local me = { at = V3.new(0, 1003, 10) }
	cam.CFrame = CF.lookAt(me.at + V3.new(4, 9, 24), base + V3.new(0, 30, -30))
	local rig = Rig.new({ beast = "colossus", mesh = "ColossusMesh" }, { E.env.Color3.fromHex("FF2A3C"), E.env.Color3.fromHex("FFFFFF") }, 10)
	local d = { center = base, mobs = {}, wb = true, phase = 1 }
	local m = { id = 1, rig = rig, pos = base + V3.new(0, 0, -30), kind = "colossus", face = V3.new(0, 0, 1), scale = 10, boss = true }
	d.mobs[1] = m
	local nan = false
	local function tick(dt)
		E.now += dt
		local due = {}
		for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
		table.sort(due, function(x, y) return x.t < y.t end)
		for _, q in due do
			local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n))
			if not ok then bad += 1; print("ERR", err) end
		end
		local cfs = rig:step(dt, CF.lookAt(m.pos, m.pos + m.face), 0)
		for i, p in rig.parts do p.CFrame = cfs[i]; nan = nan or cfs[i].Position ~= cfs[i].Position end
		Fx.step(dt)
		Fx.Intro.step(dt)
		E.stepTweens()
	end
	local wb, B = fight(me, function(kind, a, b, _, k, _, tele, _, o)
		if kind == "dCast" then Co.warn(k, b, tele, o); Co.cast(m, k, b, tele, o) end
	end)
	local function shown()
		local n = 0
		for _, p in game.Workspace.Fx:GetChildren() do
			if p:IsA("BasePart") then
				n += p.Transparency < 0.985 and 1 or 0
				local q = p.CFrame.Position
				nan = nan or q ~= q
			end
		end
		return n
	end
	local peak = 0
	local function go(sec, look)
		for i = 1, math.ceil(sec * 30) do
			wb.serve(1 / 30)
			tick(1 / 30)
			if look and i % 3 == 0 then peak = math.max(peak, shown()) end
		end
	end
	local LIMIT = E.touch and 380 or 1100
	local DEF = B.WBById.colossus
	Co.begin(d)
	Co.phase(1, false, true)
	local ends, skipped = 0, nil
	local function over(k) ends += 1; skipped = k end
	local home = cam.CFrame
	local function back() return (cam.CFrame.Position - home.Position).Magnitude < 0.01 and not Fx.Intro.active end
	local function top() local y = -1e9; for i, p in rig.parts do if p.Transparency < 1 then y = math.max(y, p.CFrame.Position.Y) end end; return y - 1000 end
	local on = Co.enter(m, DEF.intro, over)
	go(0.3)
	check(string.format("enter: camera belongs to the scene, he is under the sand (%.0f)", top()), on and Fx.Intro.active and top() < 2)
	go(2.8, true)
	local palms = {}
	for _, k in { "fistL", "fistR" } do table.insert(palms, rig.frames[k].Position.Y - 1000) end
	check(string.format("enter: both palms lie on the sand while he climbs out (%.1f, %.1f)", palms[1], palms[2]), math.abs(palms[1] - 2) < 1.5 and math.abs(palms[2] - 2) < 1.5)
	go(DEF.intro - 3.5, true)
	check(string.format("enter: he stands tall (%.0f studs)", top()), ends == 0 and top() > 75)
	go(0.6)
	check("enter: ends once before the boss may strike, camera is back, peak " .. peak, ends == 1 and not skipped and back() and peak <= LIMIT)
	go(3)
	Co.enter(m, DEF.intro, over)
	go(1)
	Fx.Intro.skip()
	tick(1 / 30)
	check("enter: SKIP gives the camera back at once", ends == 2 and skipped == true and back())
	go(8)
	check("late joiner sees no scene", Co.enter(m, nil, over) == false and ends == 3)
	for ph = 1, 4 do
		wb.phase, wb.rage = math.min(3, ph), ph == 4
		peak = 0
		Co.phase(wb.phase, wb.rage)
		go(5, true)
		check(string.format("phase %d: %s, peak %d", ph, ph == 4 and "rage" or DEF.phases[ph], peak), peak <= LIMIT)
		for i, s in B.ColossusSkills do
			if s.from > ph or not Co.skills[s.id] then
				if s.from <= ph then check("no drawing for " .. s.id, false) end
				continue
			end
			peak = 0
			m.pos, wb.boss.pos, wb.boss.slide = base + V3.new(0, 0, -30), base + V3.new(0, 0, -30), nil
			local calm = Fx.Forms.busy()
			local tele = math.max(B.WB.MinTele, s.tele * B.WB.TeleMult[wb.phase])
			local long = wb:cast(i, { pos = base + V3.new(0, 0, 10) }, tele)
			go(long + 0.6, true)
			m.pos = wb.boss.pos
			go(3.4)
			check(string.format("%s in phase %d: peak %d, left %d", s.id, ph, peak, Fx.Forms.busy() - calm), peak <= LIMIT and Fx.Forms.busy() - calm < 14 and rig.actOn == nil and rig.gaze == nil)
		end
	end
	-- кулак вбил игрока: проваливается и выбирается
	local hero = Rig.new(E.req(S.Heroes).ById.Tazo.look, { E.env.Color3.new(1, 0, 0), E.env.Color3.new(1, 1, 1) }, 1)
	local root = { CFrame = CF.new(me.at), Position = me.at }
	hero:step(1 / 60, CF.new(me.at), 0)
	Co.buried(function() return root end, function() return hero end, 3)
	go(1)
	local deep = hero.sunk
	go(2.5)
	check("buried: sinks into the sand and climbs out", (deep or 0) > 1.5 and hero.sunk == nil)
	go(2)
	peak, ends = 0, 0
	rig:die()
	on = Co.fallen(m, over)
	go(2, true)
	check("fallen: camera belongs to the scene", on and Fx.Intro.active and ends == 0)
	go(Co.FallLen - 1.8, true)
	check("fallen: ends once, camera is back, peak " .. peak, ends == 1 and back() and peak <= LIMIT)
	go(DEF.out - Co.FallLen)
	Co.stop()
	go(4)
	local left = shown()
	check("after the fight nothing is left: parts " .. left .. ", acts " .. Fx.Forms.busy(), left == 0 and Fx.Forms.busy() == 0)
	check("no NaN", not nan)
elseif MODE == "server" then
	E.join()
	local me = { at = V3.new(0, 1003, 10) }
	local casts = {}
	local wb, B = fight(me, function(kind, a, b, _, k, name, tele, _, o)
		if kind == "dCast" then table.insert(casts, { shapes = b, kind = k, name = name, tele = tele, o = o }) end
	end)
	local Sh, Colossus = E.req(S.SkillShapes), E.req(game.ServerScriptService.Server.Colossus)
	local index = {}
	for i, s in B.ColossusSkills do index[s.id] = i end
	local function reset(ph)
		wb.phase, wb.rage, wb.time, wb.pending, wb.zones, casts = ph, false, 0, {}, {}, {}
		wb.boss.pos, wb.boss.slide = base + V3.new(0, 0, -30), nil
		wb.players.me = { alive = true, hp = 100, max = 100, safe = 0 }
		me.hits, me.stun, me.push = 0, nil, nil
	end
	-- 1. что в какой фазе и с чего начинает
	local want = { { "stomp", "march", "fault", "rings" }, { "cero", "sweep", "hail" }, { "crush" } }
	local def, ok = B.WBById.colossus, true
	for ph = 1, 3 do for _, id in want[ph] do ok = ok and B.ColossusSkills[index[id]].from == ph end end
	check("phase 1 stomps, phase 2 adds the ray, phase 3 adds the fist: " .. table.concat(def.count, " "), ok and def.count[1] == 4 and def.count[2] == 7 and def.count[3] == 8)
	for ph, id in def.open do
		reset(ph); wb.since, wb.cool, wb.last = 99, {}, nil
		local plan = wb:choose(); wb:forget()
		check("phase " .. ph .. " opens with " .. id, def.skills[plan[1].i].id == id)
	end
	-- 2. кулак: отдых держится, но в фазе он приходит снова
	reset(3); wb.cool, wb.last, wb.since = {}, nil, 99
	local last, gap, n = nil, 1e9, 0
	for _ = 1, 400 do
		local plan = wb:choose(); wb:forget()
		for _, q in ipairs(plan) do
			if def.skills[q.i].id == "crush" then
				if last then gap = math.min(gap, wb.time - last) end
				last = wb.time; n += 1
			end
		end
		wb.time += plan.long + 1.6
	end
	check(string.format("the fist rests at least %d s (shortest %.0f), %d times in %.0f min", B.ColossusSkills[index.crush].cd, gap, n, wb.time / 60), gap >= B.ColossusSkills[index.crush].cd - 0.01 and n > wb.time / 60)
	-- 3. стоящего на месте каждый скилл достаёт, даже если он в 60 стадах: босс шагает
	for _, far in { 12, 40, 60 } do
		local miss = {}
		for i, s in B.ColossusSkills do
			if far == 60 and (s.id == "march") then continue end
			local got = 0
			for seed = 1, 4 do
				reset(math.min(3, s.from)); wb.rng = E.Random.new(seed)
				me.at = base + V3.new(0, 3, -30 + far)
				wb:cast(i, { key = "me", pos = flat(me.at) + V3.new(0, 1000, 0) }, s.tele)
				for _ = 1, 160 do wb.serve(0.05) end
				got += me.hits > 0 and 1 or 0
			end
			if got == 0 then table.insert(miss, s.id) end
		end
		-- вплотную луч проходит над головой: под самим боссом безопасно, это награда за смелость
		local fine = true
		for _, id in miss do fine = fine and far == 12 and (id == "cero" or id == "abyss" or id == "sweep" or id == "fault") or id == "rings" and far == 60 end
		check(string.format("a player who stands %d studs away is hit (safe from: %s)", far, table.concat(miss, " ")), fine)
	end
	-- 4. кулак оглушает на 3 секунды, и пока лежишь, больше не бьют
	reset(3); me.at = base + V3.new(0, 3, 10)
	wb:cast(index.crush, { key = "me", pos = base + V3.new(0, 0, 10) }, 1.5)
	for _ = 1, 32 do wb.serve(0.05) end
	local hits = me.hits
	local before = wb:hurt("me", 0.5)
	wb.time += 2.9; local during = wb:hurt("me", 0.5)
	wb.time += 1.3; local after = wb:hurt("me", 0.5)
	check("the fist stuns for 3 s and nobody may finish you meanwhile", me.stun == 3 and hits == 1 and before == false and during == false and after == true)
	-- 5. луч: кто вошёл в него позже, тоже получает, но один раз
	reset(2); me.at = base + V3.new(40, 3, 20)
	wb:cast(index.cero, { key = "me", pos = base + V3.new(0, 0, 20) }, 2)
	for _ = 1, 44 do wb.serve(0.05) end
	local out = me.hits
	me.at = base + V3.new(0, 3, 20)
	for _ = 1, 40 do wb.serve(0.05) end
	check("the ray keeps burning: walking in hurts, once", out == 0 and me.hits == 1)
	local shownCasts = 0
	for _, c in casts do shownCasts += 1 end
	check("the client hears about the ray once", shownCasts == 1)
	-- 6. от каждого удара можно уйти шагом 16 стадов в секунду: из любой точки есть место, где не заденет
	local dream = {}
	for i, s in B.ColossusSkills do
		local worst = 0
		for ph = math.min(3, s.from), 3 do
			for _, far in { 20, 32, 50, 70 } do
				reset(ph); wb.rng = E.Random.new(7)
				me.at = base + V3.new(0, 3, -30 + far)
				local tele = math.max(B.WB.MinTele, s.tele * B.WB.TeleMult[ph])
				wb.time = 0
				local zones = wb:dream({ i = i, seed = 7, target = { key = "me", pos = flat(me.at) + V3.new(0, 1000, 0) }, tele = tele })
				-- поле клеток по 3.2 стада: куда можно успеть, замечая удар через 0.35 с. Клетка, по которой ударило, сгорела
				local N, CELL, STEP, reach = 24, 3.2, 0.25, { [0] = true }
				local last = 0
				for _, z in zones do last = math.max(last, z.t) end
				local t = 0.35
				local function burn(a, b)
					for _, z in zones do
						if z.t > a and z.t <= b then
							for k in reach do
								local x, y = (k + N) % (2 * N + 1) - N, (k + N) // (2 * N + 1)
								if Sh.hits(z.shapes, me.at + V3.new(x * CELL, 0, y * CELL), 0.5, true) then reach[k] = nil end
							end
						end
					end
				end
				while t < last + 0.01 do
					local more = {}
					for k in reach do
						local x, y = (k + N) % (2 * N + 1) - N, (k + N) // (2 * N + 1)
						for dx = -1, 1 do for dy = -1, 1 do
							if math.abs(x + dx) < N and math.abs(y + dy) < N then more[(y + dy) * (2 * N + 1) + x + dx] = true end
						end end
					end
					reach = more
					burn(t, t + STEP)
					t += STEP
				end
				local best = next(reach) and 1 or 0
				worst = math.max(worst, best == 0 and 1 or 0)
				if best == 0 then table.insert(dream, string.format("%s phase %d at %d", s.id, ph, far)) end
			end
		end
	end
	check("every strike can be walked away from" .. (#dream > 0 and ": NOT " .. table.concat(dream, ", ") or ""), #dream == 0)
	-- между ударами не стоит: издали подходит, вблизи кружит, у самых ног отступает, с площади не уходит
	do
		local me = { at = base + V3.new(0, 3, 60) }
		local wb = fight(me, function() end)
		local m, slow, out, near, way = wb.boss, 0, 0, 1e9, 0
		for i = 1, 600 do
			if i == 400 then me.at = m.pos + V3.new(6, 3, 0) end -- подбежал к ногам
			wb.time += 0.1
			local d = (me.at - m.pos) * V3.new(1, 0, 1)
			local was = m.pos
			wb:prowl(0.1, d.Unit, d.Magnitude, wb.def.speed)
			local went = (m.pos - was).Magnitude
			way += went
			if i > 20 and went < 0.05 then slow += 1 end
			if (m.pos - base).Magnitude > B.WB.Plaza then out += 1 end
			if i < 400 then near = math.min(near, d.Magnitude) end
		end
		local last = ((me.at - m.pos) * V3.new(1, 0, 1)).Magnitude
		check(string.format("keeps walking: %.0f studs in 60 s, stood still %.1f s, not closer than %.0f, backed off to %.0f", way, slow / 10, near, last), way > 200 and slow < 90 and near > wb.def.near - 8 and last > 16 and out == 0)
	end
elseif MODE == "arena" then
	local ws = game:GetService("Workspace")
	E.join()
	local B = E.req(S.Balance)
	local Props, Kit = E.req(S.Props), E.req(S.MeshKit)
	if NOMESH then Kit.load = function() end; table.clear(Kit.kits) end
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local C, R = B.WBById.colossus.center, B.WB.Plaza
	local cam = ws.CurrentCamera
	local core = E.req(game.ServerScriptService.Server.Wastes).build(C)
	cam.CFrame = CF.new(C + V3.new(0, 12, 40))
	Kit.slice = 1e9
	Props.load()
	for _ = 1, 200 do Fx.Wasteland.step(1 / 30, cam); E.step(0.02); if Fx.Wasteland.ready and ws:FindFirstChild("Wasteland") then break end end
	local f = ws:FindFirstChild("Wasteland")
	check("the desert is built and shown near the arena", Fx.Wasteland.ready and f ~= nil)
	local n, solid, inside = 0, 0, {}
	for _, p in f:GetDescendants() do
		if p:IsA("BasePart") then
			n += 1
			solid += p.CanCollide and 1 or 0
			local r = flat(p.CFrame.Position - C).Magnitude
			if p.Size.Y > 1 and r + 0 < R - 2 then inside[p.Name] = r end
		end
	end
	local txt = {}
	for k, r in inside do table.insert(txt, k .. string.format(" %.0f", r)) end
	check("nothing stands on the plaza " .. table.concat(txt, ", "), #txt == 0 or #txt == 1 and inside.Desert ~= nil)
	check("decor " .. n .. " parts, all soft", n < (NOMESH and 900 or E.touch and 160 or 320) and solid <= 1)
	local gate
	for _, p in core:GetDescendants() do if p:IsA("ProximityPrompt") then gate = p end end
	check("the way home works", gate and gate:GetAttribute("Send") == "leave" and flat(gate.Parent.CFrame.Position - C).Magnitude < R + 3)
	for i, mood in Fx.Wasteland.MOODS do Fx.Wasteland.mood(mood); for _ = 1, 60 do Fx.Wasteland.step(1 / 20, cam) end end
	Fx.Wasteland.gust(1)
	Fx.Wasteland.step(1 / 20, cam)
	cam.CFrame = CF.new(0, 1010, 0)
	Fx.Wasteland.step(1 / 20, cam)
	check("hidden from far away", ws:FindFirstChild("Wasteland") == nil)
else
	local boss
	local WB = E.req(game.ServerScriptService.Server.WorldBoss)
	local new0 = WB.new
	WB.new = function(hooks, def) local b = new0(hooks, def); if b.def.id == "colossus" then boss = b end; return b end
	E.run(game.ServerScriptService.Server.Main)
	E.join()
	E.skinMoves = true
	E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
	for _ = 1, 60 do E.step(0.1) end
	local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
	local Fx, B = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx), E.req(S.Balance)
	p.heroes.Tolm = p.heroes.Tolm or { l = 1, s = 0, r = {} }
	p.equipped, p.unlocked, p.rolled = "Tolm", 2, true
	local root = E.player.Character.HumanoidRootPart
	local log = {}
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, a, b, c, d) table.insert(log, { k = k, a = a, b = b, c = c, d = d }) end)
	local function saw(k) for i = #log, 1, -1 do if log[i].k == k then return log[i] end end end
	local function run(sec) for _ = 1, math.ceil(sec * 20) do E.step(0.05) end end
	local C2S, portal = game.ReplicatedStorage.C2S, boss.hooks.portal
	root.CFrame = game.Workspace.Street.Npcs.navigator.CFrame + V3.new(0, 0, 3)
	run(4.2)
	C2S:FireServer("world", 2)
	run(3)
	if process.env.WHY then print(p.world, portal.Tag2.Enabled, portal.Tag.Enabled, portal.Tag2.Title.Text, portal.Tag.Title.Text) end
	check("world 2 sees its own sign on the portal", p.world == 2 and portal.Tag2.Enabled and not portal.Tag.Enabled and portal.Tag2.Title.Text == "PALE COLOSSUS" and portal.Tag.Title.Text == "CRIMSON KING")
	root = E.player.Character.HumanoidRootPart
	C2S:FireServer("test", "boss", "morrow")
	boss:spawnNow()
	boss.timer = 4
	root.CFrame = portal.CFrame
	C2S:FireServer("wb")
	run(1)
	if process.env.WHY then print(saw("dStart") and saw("dStart").a.boss, Fx.Colossus.live(), Fx.Crimson.live(), root.CFrame.Position, boss.center) end
	check("portal leads to the colossus", saw("dStart") and saw("dStart").a.boss == "colossus" and Fx.Colossus.live() and not Fx.Crimson.live() and (root.CFrame.Position - boss.center).Magnitude < 160)
	local hurt = boss.hurt
	boss.hurt = function() return false end
	run(4)
	check("arrival scene: camera is taken, no strikes", Fx.Intro.active and saw("dCast") == nil and saw("dSpawn").a.intro == B.WBById.colossus.intro)
	run(9)
	check("arrival is over, he stomps", not Fx.Intro.active and saw("dCast") ~= nil)
	-- кулак по-настоящему: стоит, не ходит, видит звёзды
	boss.hurt = hurt
	boss.pending, boss.zones = {}, {}
	boss.boss.busy, boss.boss.cd = boss.time + 8, 9
	boss.players[E.player].safe = 0
	boss.phase = 3
	local me = root.CFrame.Position
	boss:cast(8, { key = E.player, pos = V3.new(me.X, boss.center.Y, me.Z) }, 1.4)
	run(1.7)
	local hum = E.player.Character.Humanoid
	check("the fist: stunned, cannot walk, the client shows it", saw("dCurse") and saw("dCurse").a == "stun" and saw("wbBuried") ~= nil and hum.WalkSpeed == 0)
	boss.hurt = function() return false end
	run(4)
	check("the stun passes", hum.WalkSpeed > 0)
	local d = ((boss.boss.pos - root.CFrame.Position) * V3.new(1, 0, 1)).Magnitude
	check(string.format("camera next to the giant: %.0f up, zoom from %.0f at %.0f studs", hum.CameraOffset.Y, E.player.CameraMinZoomDistance, d), d > 90 or hum.CameraOffset.Y > 1 and E.player.CameraMinZoomDistance > 21)
	for ph, frac in { 0.69, 0.39 } do
		boss.boss.hp = boss.boss.max * frac
		run(9)
		check("phase " .. ph + 1 .. ": " .. B.WBById.colossus.phases[ph + 1], boss.phase == ph + 1 and saw("wbPhase").a == ph + 1)
	end
	boss.boss.hp = boss.boss.max * 0.14
	run(10)
	local ult, ray = false, false
	for _, q in log do ult = ult or q.k == "dCast" and q.d == "pale_abyss"; ray = ray or q.k == "dCast" and q.d == "pale_cero" end
	check("the ray came in phase 2, rage opens with the ultimate", ray and boss.rage and ult)
	local coins = p.coins
	boss.guardTill = nil
	boss.dmg[E.player] = 100
	boss:hurtMob(E.player, boss.boss, 1e12)
	run(2)
	if process.env.WHY then print(p.coins, coins, saw("wbEnd") and saw("wbEnd").d, Fx.Intro.active) end
	check("win: reward and name", p.coins > coins and saw("wbEnd").d == "colossus" and Fx.Intro.active)
	run(B.WBById.colossus.out - 2.4)
	check("death scene is over before the arena lets go", not Fx.Intro.active and E.player:GetAttribute("InBoss") == true)
	run(4)
	check("left the arena, effects stopped", not Fx.Colossus.live() and E.player:GetAttribute("InBoss") ~= true)
	run(3)
	check("the usual camera is back", E.player.CameraMinZoomDistance < 1 and E.player.Character.Humanoid.CameraOffset.Y < 0.1)
end
for e in E.errors do bad += 1; print("ERR", e) end
print(bad == 0 and "ALL OK" or bad .. " BAD")
