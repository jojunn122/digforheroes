-- Мировой босс Morrow, the Crimson King. Три части, их можно запускать одновременно (fx ещё и как на телефоне TOUCH=1 и без сеток NOMESH=1):
-- lune run tests/morrow.luau fx      рисунок: каждый скилл в каждой фазе, фазы, щит, смерть. Нет ошибок, на пике не больше деталей, чем можно, потом всё убрано
-- lune run tests/morrow.luau server  правила: воля короля открывает фазу, щит команды, безопасные лучи, волны туда и обратно, смена фазы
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
	local wb = setmetatable({ boss = { id = 1, pos = center + V3.new(0, 0, -22), alive = true, max = 1e6, hp = 1e6, scale = 6 }, center = center, R = B.WB.Plaza, phase = 1, rage = false, time = 0, fightId = 1, state = "fight", pending = {},
		players = { me = { alive = true, hp = 100, max = 100, safe = 0 } }, mobs = {}, nextId = 2, dmg = {}, rng = E.Random.new(4), def = B.WBById.morrow,
		hooks = { pos = function() return me.at end, send = function(_, k, a, b, c) if k == "dHp" then me.hits = (me.hits or 0) + (c > 0 and 1 or 0) end end, push = function(_, v) me.push = v end, down = function() end } }, WB)
	wb.mobs[1] = wb.boss
	wb.sendAll = function(_, ...) sent(...) end
	wb.serve = function(dt)
		wb.time += dt
		for i = #wb.pending, 1, -1 do local q = wb.pending[i]; if q.at <= wb.time then table.remove(wb.pending, i); q.fn() end end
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
	if not NOMESH then for _ = 1, 100 do E.step(0.05) end; Rig.loadMesh("MorrowMesh"); Rig.loadMesh("MateMesh") end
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
		for _, q in due do
			local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n))
			if not ok then bad += 1; print("ERR", err) end
		end
		local cfs = rig:step(dt, CF.lookAt(m.pos, m.pos + m.face), 0)
		for i, p in rig.parts do p.CFrame = cfs[i]; nan = nan or cfs[i].Position ~= cfs[i].Position end
		Fx.step(dt)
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
	Cr.enter(m)
	go(4, true)
	check("enter: peak " .. peak, peak <= LIMIT)
	local B = E.req(S.Balance)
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
	rig:die(); Cr.fallen(m)
	go(5)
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
	-- лучи света
	local list = cast("sky", 2)
	local sh = list[1].shapes
	check("Black Sky: three lights are safe, the rest is not", #sh[1].safe == 3 and not Sh.hits(sh, sh[1].safe[1].a + V3.new(0, 3, 0), 0.5, true) and Sh.hits(sh, C + V3.new(0, 3, 0), 0.5, true))
	-- у каждого скилла рядом есть куда уйти: до каждого удара от места, где игрок пережил прошлый
	for _, s in B.MorrowSkills do
		if s.id == "crew" then continue end
		for ph = s.from, 3 do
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
	WB.new = function(...) boss = new0(...); return boss end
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
	run(7)
	check("boss is here: King's Will", boss.boss ~= nil and saw("dCast") ~= nil)
	for ph, frac in { 0.69, 0.39 } do
		boss.boss.hp = boss.boss.max * frac
		run(9)
		check("phase " .. ph + 1 .. ": " .. B.WBById.morrow.phases[ph + 1], boss.phase == ph + 1 and saw("wbPhase").a == ph + 1)
	end
	boss.boss.hp = boss.boss.max * 0.14
	run(10)
	check("rage", boss.rage and saw("wbPhase").b == true)
	local coins = p.coins
	boss.guardTill = nil
	local id = boss.boss
	boss.dmg[E.player] = 100
	boss.shielded = false
	boss:hurtMob(E.player, id, 1e12)
	run(2)
	check("win: reward and name (" .. tostring(saw("wbEnd") and saw("wbEnd").d) .. ")", p.coins > coins and saw("wbEnd").d == "morrow")
	run(B.WB.Out + 4)
	check("left the arena, effects stopped", not Fx.Crimson.live() and E.player:GetAttribute("InBoss") ~= true)
	check("next boss is Coral Colossus", B.WBBosses[boss.turn].id == "colossus")
end
for e in E.errors do bad += 1; print("ERR", e) end
print(bad == 0 and "ALL OK" or bad .. " BAD")
