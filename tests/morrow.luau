-- Мировой босс Morrow, the Crimson King. Три части, их можно запускать одновременно (fx ещё и как на телефоне TOUCH=1 и без сеток NOMESH=1):
-- lune run tests/morrow.luau fx      рисунок: выход и смерть с камерой и SKIP, каждый скилл в каждой фазе, фазы, щит. Нет ошибок, на пике не больше деталей, чем можно, потом всё убрано
-- lune run tests/morrow.luau server  правила: воля короля открывает фазу, щит команды, безопасные лучи, волны туда и обратно, смена фазы, удар ярости
-- lune run tests/morrow.luau live    настоящие клиент и сервер вместе: портал, выход босса, все фазы, ярость, победа, награда, выход с арены
local process = require("@lune/process")
local E = require("./env")
local MODE = process.args[1] or "fx"
E.skipRigs = MODE == "server"
E.seed = 5
E.touch = process.env.TOUCH ~= nil
if MODE == "live" then E.body = E.r15 end
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S = game.ReplicatedStorage.Shared
local V3, CF = E.env.Vector3, E.CF
local function flat(v) return V3.new(v.X, 0, v.Z) end

-- бой без сервера игры: удары ставит настоящий server/Morrow, всё отправленное попадает в sent
local function fight(center, me, sent)
	local B = E.req(S.Balance)
	local WB = E.req(game.ServerScriptService.Server.WorldBoss)
	local wb = setmetatable({ boss = { id = 1, pos = center + V3.new(0, 0, -22), alive = true, max = 1e6, hp = 1e6, scale = 6 }, center = center, R = B.WB.Plaza, phase = 1, rage = false, time = 0, fightId = 1, state = "fight", pending = {}, zones = {}, coming = {},
		players = { me = { alive = true, hp = 100, max = 100, safe = 0 } }, mobs = {}, nextId = 2, dmg = {}, rng = E.Random.new(4), def = B.WBById.morrow,
		hooks = { pos = function() return me.at end, send = function(_, k, a, b, c) if k == "dHp" then me.hits = (me.hits or 0) + (c > 0 and 1 or 0) end end, push = function(_, v) me.push = v end, down = function() end } }, WB)
	wb.mobs[1] = wb.boss
	wb.sendAll = function(_, ...) sent(...) end
	wb.serve = function(dt)
		wb.time += dt
		local due, keep = {}, {} -- как на сервере: удар может добавить новые или очистить очередь
		for _, q in wb.pending do table.insert(q.at <= wb.time and due or keep, q) end
		wb.pending = keep
		for _, q in due do q.fn() end
	end
	return wb, B
end

if MODE == "fx" then
	local NOMESH = process.env.NOMESH ~= nil
	E.join()
	E.camFixed = true
	local Rig = E.req(S.Rig)
	E.req(S.Balance)
	E.floorY = 1000
	if NOMESH then local Kit = E.req(S.MeshKit); Kit.load = function() end; table.clear(Kit.kits) end
	local cam = game.Workspace.CurrentCamera
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	if not NOMESH then for _ = 1, 100 do E.step(0.05) end; Rig.loadMesh("MorrowMesh"); Rig.loadMesh("MateMesh"); E.req(S.Props).fort() end
	local Cr = Fx.Crimson
	local base, me = V3.new(0, 1000, 0), { at = V3.new(0, 1003, 20) }
	cam.CFrame = CF.lookAt(me.at + V3.new(4, 9, 24), base + V3.new(0, 12, -20))
	local colors = { E.env.Color3.fromHex("FF2A3C"), E.env.Color3.fromHex("FFFFFF") }
	local rig = Rig.new({ beast = "morrow", mesh = "MorrowMesh" }, colors, 6)
	local d = { center = base, mobs = {}, wb = true, phase = 1 }
	local m = { id = 1, rig = rig, pos = base + V3.new(0, 0, -22), kind = "morrow", face = V3.new(0, 0, 1), scale = 6, boss = true }
	d.mobs[1] = m
	local nan = false
	local function tick(dt)
		E.now += dt
		local due = {}
		for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
		table.sort(due, function(x, y) return x.t < y.t end) -- за долгий кадр копится много: по порядку, как в игре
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
	local wb
	wb = fight(base, me, function(kind, a, b, _, k, _, tele, _, o)
		if kind == "dCast" then Cr.warn(k, b, tele, o); Cr.cast(m, k, b, tele, o)
		elseif kind == "dSpawn" then d.mobs[a.id] = { id = a.id, rig = rig, pos = a.pos, kind = a.kind, scale = a.scale }
		elseif kind == "wbShield" then Cr.shield(a) end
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
	Cr.begin(d)
	Cr.phase(1, false, true)
	local B = E.req(S.Balance)
	-- сцены: камера у них, конец зовут один раз, после него камера там же, где была
	local ends, skipped = 0, nil
	local function over(k) ends += 1; skipped = k end
	local home = cam.CFrame
	local function back() return (cam.CFrame.Position - home.Position).Magnitude < 0.01 and not Fx.Intro.active end
	local DEF = B.WBById.morrow
	local on = Cr.enter(m, DEF.intro, over)
	tick(1 / 30)
	check("enter: camera belongs to the scene, he comes from the ship", on and Fx.Intro.active and rig.shift ~= nil and rig.shift.Magnitude > 60)
	go(DEF.intro - 0.4, true)
	check("enter: he has landed, the scene still holds", ends == 0 and rig.shift == nil)
	go(0.6)
	check("enter: ends once before the boss may strike, camera is back, peak " .. peak, ends == 1 and not skipped and back() and peak <= LIMIT)
	go(3)
	Cr.enter(m, DEF.intro, over)
	go(1)
	Fx.Intro.skip()
	tick(1 / 30)
	check("enter: SKIP gives the camera back at once", ends == 2 and skipped == true and back())
	go(8)
	-- телефон подвис: один кадр длиной в секунду ровно на приземлении и на конце ульты
	Cr.enter(m, DEF.intro, over)
	go(2.6)
	tick(1.2)
	go(0.1)
	check("a long freeze on landing does not leave him aside", rig.shift == nil)
	go(8)
	do
		wb.phase, wb.rage = 3, true
		Cr.phase(3, true)
		go(4)
		local edge
		for i, s in B.MorrowSkills do edge = s.id == "edge" and i or edge end
		wb:cast(edge, { pos = base + V3.new(0, 0, 20) }, B.MorrowSkills[edge].tele)
		go(B.MorrowSkills[edge].tele + 0.1)
		local held = rig.bladeTo ~= nil
		tick(0.6)
		go(0.2)
		check("a freeze at the end of the ultimate gives the sabre back", held and rig.bladeTo == nil)
		go(5)
		wb.phase, wb.rage = 1, false
		Cr.phase(1, false)
		go(4)
	end
	ends = 2
	check("late joiner sees no scene", Cr.enter(m, nil, over) == false and ends == 3)
	for ph = 1, 4 do
		wb.phase, wb.rage = math.min(3, ph), ph == 4
		peak = 0
		Cr.phase(wb.phase, wb.rage)
		go(4, true)
		check(string.format("phase %d: %s, peak %d", ph, ph == 4 and "rage" or B.WBById.morrow.phases[ph], peak), peak <= LIMIT)
		local calm = Fx.Forms.busy()
		for i, s in B.MorrowSkills do
			if s.from > ph then continue end
			peak = 0
			m.pos, wb.boss.pos = base + V3.new(0, 0, -22), base + V3.new(0, 0, -22)
			local tele = math.max(B.WB.MinTele, s.tele * B.WB.TeleMult[wb.phase])
			local long = wb:cast(i, { pos = base + V3.new(0, 0, 20) }, tele)
			go(long + 0.6, true)
			m.pos = wb.boss.pos
			for id, mob in table.clone(wb.mobs) do if id ~= 1 then mob.alive, wb.mobs[id], d.mobs[id] = false, nil, nil end end
			wb:shield()
			go(1.8)
			check(string.format("%s in phase %d: peak %d, left %d", s.id, ph, peak, Fx.Forms.busy() - calm), peak <= LIMIT and Fx.Forms.busy() - calm < 14)
		end
	end
	peak, ends = 0, 0
	rig:die()
	on = Cr.fallen(m, over)
	go(2, true)
	check("fallen: camera belongs to the scene", on and Fx.Intro.active and ends == 0)
	go(Cr.FallLen - 1.8, true)
	check("fallen: ends once, camera is back, sky is clear, peak " .. peak, ends == 1 and back() and peak <= LIMIT)
	go(DEF.out - Cr.FallLen)
	Cr.stop()
	go(3)
	local left = shown()
	check("after the fight nothing is left: parts " .. left .. ", acts " .. Fx.Forms.busy(), left == 0 and Fx.Forms.busy() == 0)
	check("no NaN", not nan)
elseif MODE == "server" then
	E.join()
	local me = { at = V3.new(0, 1003, 20) }
	local casts, shield = {}, nil
	local C = V3.new(0, 1000, 0)
	local wb, B = fight(C, me, function(kind, a, b, _, k, name, tele, _, o)
		if kind == "dCast" then table.insert(casts, { shapes = b, kind = k, name = name, tele = tele, o = o }) elseif kind == "wbShield" then shield = a end
	end)
	local Sh = E.req(S.SkillShapes)
	local index = {}
	for i, s in B.MorrowSkills do index[s.id] = i end
	local function cast(id, phase)
		wb.phase, casts, wb.pending, wb.mobs = phase, {}, {}, { wb.boss }
		wb.boss.pos = C + V3.new(0, 0, -22)
		local s = B.MorrowSkills[index[id]]
		local long = wb:cast(index[id], { pos = C + V3.new(0, 0, 20) }, s.tele)
		for _ = 1, math.ceil((long + 0.5) / 0.05) do wb.serve(0.05) end
		return casts, long, s
	end
	-- фаза открывается волей короля
	for ph = 1, 3 do
		wb.phase, casts, wb.pending, wb.mobs, wb.since, wb.last = ph, {}, {}, { wb.boss }, 99, nil
		wb:think(); wb.serve(0.05)
		check("phase " .. ph .. " opens with King's Will", casts[1] and casts[1].name == "King's Will")
	end
	local most, run = 0, 0
	wb.since = 0
	for _ = 1, 60 do
		wb.phase, casts, wb.pending = 2, {}, {}
		wb:think()
		for _ = 1, 400 do wb.serve(0.05) end
		for _, c in casts do if c.name == "King's Will" then run = 0 elseif c.name ~= "" then run += 1 end; most = math.max(most, run) end
	end
	check("King's Will comes at least every " .. B.WBById.morrow.every .. " skills (longest gap " .. most .. ")", most <= B.WBById.morrow.every)
	-- волны: туда 3 или 4, в третьей фазе и обратно; соседние не перекрываются
	for ph, want in { 3, 4, 7 } do
		local list = cast("aura", ph)
		local fine = #list == want
		for i = 2, #list do
			local a, b = list[i - 1].shapes[1], list[i].shapes[1]
			fine = fine and (math.abs((b.inner or 0) - a.r) < 0.01 or math.abs(b.r - (a.inner or 0)) < 0.01)
		end
		check("King's Will in phase " .. ph .. ": " .. #list .. " waves, each next to the last", fine)
	end
	-- удар ярости: им она открывается, потом он раз в ultEvery ударов
	do
		local def = B.WBById.morrow
		wb.rage, wb.phase, wb.since, wb.ultIn = true, 3, 99, 0
		local gaps, n = {}, 0
		for i = 1, 40 do
			casts, wb.pending, wb.mobs, wb.shielded = {}, {}, { wb.boss }, false
			wb.boss.pos = C + V3.new(0, 0, -22)
			wb:think()
			for _ = 1, 400 do wb.serve(0.05) end
			for _, c in casts do
				if c.name == "Edge of the World" then table.insert(gaps, n); n = 0
				elseif c.name ~= "" then n += 1 end
			end
		end
		local least, longest = 99, 0
		for i = 2, #gaps do least, longest = math.min(least, gaps[i]), math.max(longest, gaps[i]) end
		check(string.format("rage opens with Edge of the World, then it comes back (skills between: %d to %d)", least, longest), gaps[1] == 0 and #gaps >= 5 and least >= def.ultEvery - 1)
		wb.rage, wb.ultIn, wb.hush = false, nil, nil
		for ph = 1, 3 do
			wb.phase = ph
			local seen = false
			for _ = 1, 60 do
				casts, wb.pending, wb.mobs, wb.shielded = {}, {}, { wb.boss }, false
				wb:think()
				for _ = 1, 300 do wb.serve(0.05) end
				for _, c in casts do seen = seen or c.name == "Edge of the World" end
			end
			if seen then check("Edge of the World before rage, phase " .. ph, false) end
		end
		check("no Edge of the World before rage", true)
		-- куда бы он ни бил, от первого удара уйдёт любой, а в разрез успеет добежать каждый, кто отошёл недалеко
		local fine, far = true, 0
		for _, at in { V3.new(0, 0, -22), V3.new(30, 0, 10), V3.new(-20, 0, 30) } do for _, aim in { V3.new(0, 0, 20), V3.new(40, 0, -10), V3.new(-35, 0, -20) } do
			wb.phase, casts, wb.pending, wb.mobs = 3, {}, {}, { wb.boss }
			wb.boss.pos = C + at
			wb:cast(index.edge, { pos = C + aim }, B.MorrowSkills[index.edge].tele)
			for _ = 1, 140 do wb.serve(0.05) end
			local one, two = casts[1], casts[2]
			if #casts ~= 2 then fine = false; continue end
			local safe = two.shapes[1].safe
			for x = -60, 60, 3 do for z = -60, 60, 3 do
				local p = C + V3.new(x, 3, z)
				if flat(p - C).Magnitude > B.WB.Plaza - 3 then continue end
				-- сколько идти от места, где первый удар уже не достаёт, до безопасной полосы
				if not Sh.hits(one.shapes, p, 0.8, true) and Sh.hits({ { a = one.shapes[1].a, b = one.shapes[1].b, r = one.shapes[1].r + 4 } }, p, 0.8, true) then
					local d = 999
					for i = 0, 40 do d = math.min(d, flat(p - safe[1].a:Lerp(safe[1].b, i / 40)).Magnitude - safe[1].r) end
					far = math.max(far, d)
				end
				local axis = flat(p - safe[1].a:Lerp(safe[1].b, 0.5))
				fine = fine and axis == axis
			end end
			local mid = safe[1].a:Lerp(safe[1].b, 0.5)
			fine = fine and not Sh.hits(two.shapes, mid + V3.new(0, 3, 0), 0.8, true) and Sh.hits(one.shapes, C + aim + V3.new(0, 3, 0), 0.8, true)
		end end
		check(string.format("Edge of the World: two strikes, the cut is safe; %.0f studs back into it, %.0f possible in %.1f s", far, 16 * B.MorrowSkills[index.edge].lag, B.MorrowSkills[index.edge].lag), fine and far < 16 * B.MorrowSkills[index.edge].lag * 0.8)
	end
	-- лучи света
	local list = cast("sky", 2)
	local sh = list[1].shapes
	check("Black Sky: three lights are safe, the rest is not", #sh[1].safe == 3 and not Sh.hits(sh, sh[1].safe[1].a + V3.new(0, 3, 0), 0.5, true) and Sh.hits(sh, C + V3.new(0, 3, 0), 0.5, true))
	-- у каждого скилла рядом есть куда уйти: до каждого удара от места, где игрок пережил прошлый
	for _, s in B.MorrowSkills do
		if s.id == "crew" then continue end
		for ph = math.min(3, s.from), 3 do
			local all = cast(s.id, ph)
			local hit = 0
			for _, c in all do
				for _, one in c.shapes do hit += (one.r > 0 and one.a.X == one.a.X) and 0 or 1 end
				local out = false
				for x = -60, 60, 4 do for z = -60, 60, 4 do
					local p = C + V3.new(x, 3, z)
					if flat(p - C).Magnitude < B.WB.Plaza - 3 and not Sh.hits(c.shapes, p, 0.8, true) then out = true end
				end end
				if not out then hit += 1 end
			end
			if hit > 0 or #all == 0 then check(s.id .. " in phase " .. ph .. " can be dodged", false) end
		end
	end
	check("every strike of every skill leaves a safe place", true)
	-- команда и щит
	cast("crew", 2)
	local mates = 0
	for _, q in wb.mobs do mates += q.kind == "mate" and 1 or 0 end
	check("All Hands: 3 mates, shield is up", mates == 3 and shield == true)
	local hp = wb.boss.hp
	wb.rng = { NextNumber = function() return 0.5 end, NextInteger = function(_, a) return a end }
	wb:hurtMob("me", wb.boss, 100)
	check("shield keeps most of the damage", math.abs(hp - wb.boss.hp - 100 * B.WBById.morrow.shield) < 0.01)
	for _, q in table.clone(wb.mobs) do if q.kind == "mate" then wb:hurtMob("me", q, 1e9) end end
	check("no mates, no shield", shield == false)
	-- смена фазы: не ранить, рёв отбрасывает
	me.push = nil
	wb.players.me = { alive = true, hp = 100, max = 100, safe = 0 } -- прошлые удары его уже свалили
	me.at = wb.boss.pos + V3.new(0, 3, 15)
	wb.phase, wb.rage, wb.pending = 1, false, {}
	wb:setPhase(2, false)
	hp = wb.boss.hp
	wb:hurtMob("me", wb.boss, 100)
	for _ = 1, 40 do wb.serve(0.05) end
	check("phase change: boss is safe, roar pushes away", wb.boss.hp == hp and me.push ~= nil and me.push.Z > 20)
	wb.time += 5
	wb:hurtMob("me", wb.boss, 100)
	check("phase change ends", wb.boss.hp < hp)
else
	local boss
	local WB = E.req(game.ServerScriptService.Server.WorldBoss)
	local new0 = WB.new
	WB.new = function(hooks, def) local b = new0(hooks, def); if b.def.id == "morrow" then boss = b end; return b end
	E.run(game.ServerScriptService.Server.Main)
	E.join()
	E.skinMoves = true
	E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
	for _ = 1, 60 do E.step(0.1) end
	local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local B = E.req(S.Balance)
	p.heroes.Bozzo = p.heroes.Bozzo or { l = 1, s = 0, r = {} }
	p.equipped = "Bozzo"
	local root = E.player.Character.HumanoidRootPart
	local log = {}
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, a, b, c, d) table.insert(log, { k = k, a = a, b = b, c = c, d = d }) end)
	local function saw(k) for i = #log, 1, -1 do if log[i].k == k then return log[i] end end end
	local function run(sec) for _ = 1, math.ceil(sec * 20) do E.step(0.05) end end
	boss:spawnNow("morrow")
	boss.timer = 4
	root.CFrame = boss.hooks.portal.CFrame
	game.ReplicatedStorage.C2S:FireServer("wb")
	run(1)
	check("portal lets in, the client knows who comes", saw("dStart") and saw("dStart").a.boss == "morrow" and Fx.Crimson.live())
	boss.hurt = function() end -- здесь смотрим картинку, а не уклонение
	run(4)
	local hp = boss.boss and boss.boss.hp
	boss:hurtMob(E.player, boss.boss, 1e5)
	check("arrival scene: camera is taken, nobody can be hurt", Fx.Intro.active and boss.boss.hp == hp and saw("dCast") == nil and saw("dSpawn").a.intro == B.WBById.morrow.intro)
	run(8)
	check("arrival is over: camera is back", not Fx.Intro.active)
	check("boss is here: King's Will", boss.boss ~= nil and saw("dCast") ~= nil)
	for ph, frac in { 0.69, 0.39 } do
		boss.boss.hp = boss.boss.max * frac
		run(9)
		check("phase " .. ph + 1 .. ": " .. B.WBById.morrow.phases[ph + 1], boss.phase == ph + 1 and saw("wbPhase").a == ph + 1)
	end
	boss.boss.hp = boss.boss.max * 0.14
	run(10)
	local ult = false
	for _, q in log do ult = ult or q.k == "dCast" and q.d == "king_edge" end
	check("rage opens with his ultimate", boss.rage and saw("wbPhase").b == true and ult)
	local coins = p.coins
	boss.guardTill = nil
	local id = boss.boss
	boss.dmg[E.player] = 100
	boss.shielded = false
	boss:hurtMob(E.player, id, 1e12)
	run(2)
	check("win: reward and name (" .. tostring(saw("wbEnd") and saw("wbEnd").d) .. ")", p.coins > coins and saw("wbEnd").d == "morrow")
	check("death scene: camera is taken", Fx.Intro.active)
	run(B.WBById.morrow.out - 2.4)
	check("death scene is over before the arena lets go", not Fx.Intro.active and E.player:GetAttribute("InBoss") == true)
	run(4)
	check("left the arena, effects stopped", not Fx.Crimson.live() and E.player:GetAttribute("InBoss") ~= true)
	check("Morrow will come again, world 2 has its own boss", boss.def.id == "morrow" and boss.state == "wait" and B.wbOf(1).id == "morrow" and B.wbOf(2).id == "colossus")
end
for e in E.errors do bad += 1; print("ERR", e) end
print(bad == 0 and "ALL OK" or bad .. " BAD")
