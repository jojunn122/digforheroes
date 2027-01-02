-- ДАНЖ ГЕРОЯ: сервер и клиент вместе. Каждый моб и его скилл, щит, лужа, лечение, бочонок, элита, волны; у босса рывок, серия, крик, упреждение; пока босс появляется, никто никого не бьёт (сами появления в tests/intro.luau).
-- lune run tests/den.luau foes | boss [Герой]      TOUCH=1: телефон, NOMESH=1: без сеток
local process = require("@lune/process")
local E = require("./env"); E.seed = 5
E.touch = process.env.TOUCH ~= nil
local MODE, BOSS = process.args[1] or "foes", process.args[2] or "Skarn"
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local V3, CF = E.env.Vector3, E.CF
if process.env.NOMESH then E.req(S.MeshKit).load = function() end end
E.skipRigs = true
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Tazo", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 9, blocks = 0,
	heroes = { Tazo = { l = 30, s = 0, r = {} } },
}
E.run(Srv.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
for _ = 1, 40 do E.step(0.1) end
local Foes, B, Shapes, Dungeon = E.req(S.Foes), E.req(S.Balance), E.req(S.SkillShapes), E.req(Srv.Dungeon)
local made = require("./enter")(E, game, E.req(S.Heroes).ById[BOSS])
E.skipRigs, E.freeze = false, true
local ws, root, hum = game.Workspace, E.player.Character.HumanoidRootPart, E.player.Character.Humanoid
local c = made.center
local log = {}
E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, a, b, d, e) if k:sub(1, 1) == "d" then table.insert(log, { k = k, a = a, b = b, d = d, e = e, t = E.now }) end end)
local function seen(k, b) local n, last = 0, nil; for _, q in log do if q.k == k and (not b or q.b == b) then n += 1; last = q end end; return n, last end
local DT, lost = 1 / 30, 0
-- бой идёт sec секунд, герой не умирает. each: каждый шаг
local function run(sec, each)
	for _ = 1, math.ceil(sec / DT) do
		made.hp = made.maxHp
		E.step(DT)
		lost += made.maxHp - made.hp
		for _, m in made.mobs do assert(m.pos == m.pos, "NaN " .. m.kind) end
		if each and each() then return true end
	end
	return false
end
local function stand(x, z) root.CFrame = CF.new(c + V3.new(x, 3, z)) end
local function clear() for _, m in made.mobs do made.mobs[m.id] = nil; m.alive = false end; table.clear(made.pending); table.clear(made.pools); table.clear(made.free); made.venom, made.chained = nil, nil end
local function visible() local n = 0; for _, p in ws.Fx:GetDescendants() do if p:IsA("BasePart") and p.Transparency < 0.98 and p.CFrame.Position.Y < 5000 then n += 1 end end; return n end
local quiet = made.time
made.wait = 1e9 -- волны потом, сначала мобы по одному
check("round hall: " .. #made.arena:GetDescendants() .. " parts", #made.arena:GetDescendants() < 980)
check("prison is built", made.arena:FindFirstChild("Prison") ~= nil)

if MODE == "foes" then
	made.wait = nil
	made.nextWave = function() end -- убили моба: новая волна не выходит, пока проверяем их по одному
	for kind, f in Foes.List do
		for _, elite in { false, true } do
			clear(); table.clear(log); lost = 0
			stand(0, 8); made.vel, made.was = V3.zero, nil
			local m = made:spawnFoe(kind, c + V3.new(0, 0, -8), elite)
			m.cd = 0; made.nextCast = 0
			local casts = 0
			run(8, function() local n, q = seen("dFoe", kind); casts = n; return n >= (elite and 1 or 2) end)
			local _, q = seen("dFoe", kind)
			run(3)
			local want = elite and Foes.Elite.n[kind] or nil
			local ok = casts > 0 and (not want or (kind == "saber" or kind == "longarm") and seen("dFoe", kind) >= 2 or #q.d >= want)
			check(string.format("%s%s: %s x%d, hits a standing hero (%.0f hp)", elite and "elite " or "", kind, f.skill, casts, lost), ok and lost > 0)
			check("  stays inside the hall", (m.pos - c).Magnitude < Dungeon.ARENA / 2)
		end
	end
	-- УКРЫТИЯ: держат пули и рывок, внутри твёрдого никто не стоит, дорога к помосту свободна
	do
		local flat = function(v) return V3.new(v.X, 0, v.Z) end
		local lane, far = 0, 0
		for _, q in made.cover do
			local d = flat(q.a - c)
			if math.abs(d.X) - q.r < 20 and d.Z < 60 then lane += 1 end
			if d.Magnitude < 50 or (d - V3.new(0, 0, -78)).Magnitude - q.r < 45 then far += 1 end
		end
		check(string.format("%d covers, the way to the stage, the boss place and the middle are clear", #made.cover), #made.cover >= 30 and lane == 0 and far == 0)
		local q = made.cover[1]
		local out = flat(q.a - c).Unit
		for _, kind in { "rifle", "saber" } do
			clear(); table.clear(log); lost = 0
			local hide = flat(q.a - c) + out * (q.r + 2.5)
			stand(hide.X, hide.Z); made.vel, made.was = V3.zero, nil
			local m = made:spawnFoe(kind, q.a - out * (q.r + 8), false)
			m.cd, m.speed = 0, 0; made.nextCast = 0
			run(3, function() m.cd = seen("dFoe", kind) > 0 and 9 or m.cd; return false end)
			check(string.format("cover stops the %s (%.0f hp)", kind, lost), seen("dFoe", kind) > 0 and lost == 0)
		end
		-- солдат за столбом обходит его и всё-таки бьёт
		clear(); table.clear(log); lost = 0
		local hide = flat(q.a - c) + out * (q.r + 2.5)
		stand(hide.X, hide.Z)
		local m, deep = made:spawnFoe("bulwark", q.a - out * (q.r + 14), false), 0
		m.cd = 0
		run(9, function() if flat(m.pos - q.a).Magnitude < q.r then deep += 1 end; return lost > 0 end)
		check(string.format("a soldier walks around the cover (%.0f hp)", lost), lost > 0 and deep == 0)
		stand(0, 8)
	end
	-- замах отменили: зоны гаснут, удар не приходит
	clear(); table.clear(log); run(6); stand(0, 8); lost = 0
	local calm = visible()
	local m = made:spawnFoe("rifle", c + V3.new(0, 0, -8)); m.cd = 0
	run(6, function() return seen("dFoe", "rifle") > 0 end)
	run(0.1); local hot = visible()
	made:hurtMob(m, 1e9); run(1.4)
	check(string.format("killed in the windup: no hit, zones are gone (%d -> %d, calm %d)", hot, visible(), calm), lost == 0 and hot > calm and visible() <= calm + 12)
	-- Leaden Sky вжал солдата в пол посреди замаха: удар и рывок сорваны, потом он снова в деле
	clear(); table.clear(log); run(1); stand(0, 8); lost = 0
	m = made:spawnFoe("saber", c + V3.new(0, 0, -8)); m.cd = 0
	run(6, function() return seen("dFoe", "saber") > 0 end); run(0.1)
	local lay = m.pos
	made:skill({ { a = m.pos, r = 6, pin = 1.3 } }, 1); m.cd = 9
	run(1.2); check(string.format("pressed to the floor: no hit (%.0f hp), stays put", lost), lost == 0 and m.alive and (m.pos - lay).Magnitude < 0.1)
	m.cd = 0; run(6); check("and then fights again", lost > 0)
	-- бочонок мортирщика
	clear(); table.clear(log); lost = 0
	m = made:spawnFoe("gunner", c + V3.new(0, 0, 6)); m.cd = 9; made:hurtMob(m, 1e9)
	run(Foes.List.gunner.last - 0.3); local before = lost
	run(0.6); check(string.format("dead gunner leaves a keg: %.0f hp at %.2f s", lost, Foes.List.gunner.last), before == 0 and lost > 0)
	-- щит
	clear()
	m = made:spawnFoe("bulwark", c + V3.new(0, 0, 0)); m.cd = 9; stand(0, 9); run(2.5); m.pos = c
	local function hit() local was = m.hp; local crit = made.rng; made.rng = { NextNumber = function() return 0.5 end }; made:hurtMob(m, 10); made.rng = crit; return was - m.hp end
	m.look = V3.new(0, 0, 1)
	local front = hit(); m.look = V3.new(0, 0, -1); local back = hit()
	m.look = V3.new(0, 0, 1); m.busy = made.time + 1; local open = hit(); m.busy = nil
	check(string.format("shield: front %.1f, back %.1f, in the windup %.1f", front, back, open), math.abs(front - 10 * Foes.List.bulwark.block) < 0.01 and back == 10 and open == 10)
	local _, blocked = seen("dHit")
	check("client hears the block", blocked ~= nil)
	run(1)
	-- поворачивается не быстрее, чем написано
	m.look = V3.new(0, 0, -1); m.cd = 9; stand(0, 9)
	run(0.5); local turned = math.deg(math.acos(math.clamp(m.look:Dot(V3.new(0, 0, -1)), -1, 1)))
	check(string.format("bulwark turns slowly: %.0f deg in half a second", turned), turned < 75 and turned > 15)
	-- лужа тормозит, вышел: снова быстрый
	clear(); stand(0, 8); run(0.5)
	local full = hum.WalkSpeed
	m = made:spawnFoe("surgeon", c + V3.new(0, 0, -10)); m.cd = 0; made.vel = V3.zero; table.clear(log)
	run(6, function() return seen("dFoe", "surgeon") > 0 end); run(Foes.List.surgeon.wind + 0.6); m.cd = 99
	local slow = hum.WalkSpeed
	stand(26, 20); run(0.6)
	check(string.format("toxic pool slows: %.0f -> %.0f -> %.0f", full, slow, hum.WalkSpeed), math.abs(slow - full * Foes.List.surgeon.slow) < 0.1 and hum.WalkSpeed == full)
	-- лечит других
	local n = made:spawnFoe("saber", m.pos + V3.new(6, 0, 0)); n.cd, n.hp = 99, n.max * 0.3; m.healCd = 0.2; table.clear(log)
	run(0.6)
	check("surgeon heals the others", n.hp > n.max * 0.3 and seen("dMend") > 0); run(1)
	-- ПОРЧА: у каждого солдата своя. Сервер её вешает и держит, клиент показывает
	clear(); stand(0, 8); run(2)
	local Main = E.player.PlayerGui
	local function chip(word) for _, t in Main:GetDescendants() do if t:IsA("TextLabel") and t.Text == word then return t.Parent.Visible end end; return false end
	local function hitBy(kind)
		clear(); table.clear(log); stand(0, 8); made.vel = V3.zero
		local q = made:spawnFoe(kind, c + V3.new(0, 0, kind == "bulwark" and 0 or -8)); q.cd = 0; q.hp, q.max = 1e6, 1e6; made.nextCast = 0
		run(8, function() return seen("dCurse") > 0 end); q.cd = 99
		local _, got = seen("dCurse")
		return q, got and got.a or "nothing"
	end
	local C2S, C = game.ReplicatedStorage.C2S, Foes.Curse
	local calm2 = visible()
	-- щитоносец: 1.5 секунды стоишь, не бьёшь и не колдуешь, потом свободен
	local q, got = hitBy("bulwark")
	local at, hp0 = E.now, q.hp
	run(0.1); local walk, on, dizzy = hum.WalkSpeed, chip("STUNNED"), visible() > calm2
	q.pos = root.CFrame.Position - V3.new(0, 3, 4); q.look = V3.new(0, 0, -1)
	local casts = E.casts or 0
	run(1.2, function() C2S:FireServer("hit"); C2S:FireServer("skill", 1, q.pos) end)
	local still = q.hp == hp0 and hum.WalkSpeed == 0
	run(0.5); local free = hum.WalkSpeed == full
	run(1, function() q.look = V3.new(0, 0, -1); C2S:FireServer("hit") end)
	check(string.format("bulwark: %s %.1f s, speed %.0f, no hits, then free", got, C.stun.time, walk), got == "stun" and C.stun.time == 1.5 and walk == 0 and on and dizzy and still and free and q.hp < hp0)
	run(1.5) -- кулак тоже замах: дождёмся, пока герой свободен
	table.clear(log); made:curse("stun", q); local again = seen("dCurse")
	run(C.stun.rest); made:curse("stun", q); run(0.1)
	check("no stun twice in a row, later again", again == 0 and seen("dCurse") == 1); run(1.6)
	-- посреди своего скилла не оглушить
	made.free = {}; table.clear(log); C2S:FireServer("skill", 1, q.pos); made:curse("stun", q)
	check("a hero in his own skill can't be stunned", seen("dCurse") == 0); run(3)
	-- врач: яд жжёт и после лужи, потом проходит
	q, got = hitBy("surgeon"); stand(26, 20); run(0.1); lost = 0; run(C.poison.time - 0.6); local burnt, tag = lost, chip("POISONED"); run(1.2); lost = 0; run(2)
	check(string.format("surgeon: %s, %.1f hp after leaving the pool, then it ends", got, burnt), got == "poison" and burnt > 3 and burnt < 20 and tag and lost == 0 and not chip("POISONED"))
	-- стрелок: цепь с ядром
	q, got = hitBy("rifle"); run(0.1); walk = hum.WalkSpeed; on = chip("CHAINED"); run(C.chain.time + 0.2)
	check(string.format("rifle: %s, speed %.0f -> %.0f", got, full, walk), got == "chain" and math.abs(walk - full * C.chain.k) < 0.1 and on and hum.WalkSpeed == full)
	-- мортирщик: сажа на экране
	q, got = hitBy("gunner"); run(0.1)
	local soot = Main:FindFirstChild("Curses")
	check("gunner: " .. got .. " on the screen", got == "soot" and chip("BLINDED") and soot ~= nil and #soot:GetChildren() > 10); run(3)
	-- офицер: скиллы заперты, кулаком бить можно
	q, got = hitBy("saber"); run(0.1); q.pos = root.CFrame.Position - V3.new(0, 3, 4); q.cd = 99
	local fx = 0
	local tap = E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, _, _, kind) if k == "fx" then fx += 1 end end)
	hp0 = q.hp; run(1.2, function() C2S:FireServer("skill", 1, q.pos); C2S:FireServer("skill", 2, q.pos) end); local shut = fx; C2S:FireServer("hit"); run(0.1); local fist = q.hp < hp0
	run(C.disarm.time + 3); C2S:FireServer("skill", 1, q.pos); C2S:FireServer("skill", 2, q.pos); run(0.4)
	check(string.format("saber: %s, skills shut (%d), fists work, then skills are back (%d)", got, shut, fx), got == "disarm" and shut == 0 and fist and fx > 0)
	tap:Disconnect(); clear(); run(5)
	check(string.format("all curses are gone: %d parts, calm %d", visible(), calm2), visible() <= calm2 + 12)
	-- ПУСТЫЕ (мир 2): своя порча у каждого, лужа тормозит, лечат, и в мире 2 выходят только они
	for kind, want in { grinner = "disarm", jackal = "poison", maw = "stun", longarm = "chain", weeper = "soot" } do
		q, got = hitBy(kind)
		check(kind .. ": " .. got, got == want); clear(); run(5)
	end
	m = made:spawnFoe("weeper", c + V3.new(0, 0, -10)); stand(0, 8); m.cd = 0; made.vel = V3.zero; table.clear(log)
	run(6, function() return seen("dFoe", "weeper") > 0 end); run(Foes.List.weeper.wind + 0.6); m.cd = 99
	slow = hum.WalkSpeed; stand(26, 20); run(0.6)
	check(string.format("dark pool slows: %.0f -> %.0f -> %.0f", full, slow, hum.WalkSpeed), math.abs(slow - full * Foes.List.weeper.slow) < 0.1 and hum.WalkSpeed == full)
	n = made:spawnFoe("jackal", m.pos + V3.new(6, 0, 0)); n.cd, n.hp = 99, n.max * 0.3; m.healCd = 0.2; table.clear(log); run(0.6)
	check("weeper heals the others", n.hp > n.max * 0.3 and seen("dMend") > 0); clear(); run(2)
	do
		local hollow, wrong = {}, 0
		for _, k in Foes.Cast[2] do hollow[k] = true end
		for w = 1, 5 do for i = 1, 3 do for _ = 1, 20 do for _, f in Foes.wave(i, 5, w, false, made.rng) do if (hollow[f.kind] ~= nil) ~= (w == 2) then wrong += 1 end end end end end
		check("hollows come in world 2 and only there", wrong == 0)
	end
	-- убит посреди удара: ничего не прилетает, зоны и эффекты гаснут
	for kind in { grinner = 1, jackal = 1, maw = 1, longarm = 1, weeper = 1 } do
		clear(); run(3); stand(0, 8); table.clear(log); lost = 0; made.vel = V3.zero
		local v0 = made:spawnFoe(kind, c + V3.new(0, 0, -8)); v0.cd = 0; made.nextCast = 0
		run(6, function() return seen("dFoe", kind) > 0 end); run(0.2); made:hurtMob(v0, 1e9); run(4)
		check(kind .. " killed in the windup: no hit, clean floor " .. visible(), lost == 0 and visible() <= calm2 + 14)
	end
	-- волны целиком: каждую убираем, растёт число мобов
	made.nextWave = nil
	clear(); made.wave, made.wait = 0, 0.1; table.clear(log)
	for w = 1, 3 do
		run(3, function() return next(made.mobs) ~= nil end)
		local count = 0; for _ in made.mobs do count += 1 end
		check("wave " .. w .. ": " .. count .. " foes", made.wave == w and count >= 4)
		run(4); for _, q in table.clone(made.mobs) do made:hurtMob(q, 1e9) end
	end
	run(3, function() return made.boss ~= nil end)
	check("then the boss", made.boss ~= nil)
else
	made.wait = nil
	made.wave = 3; made:nextWave(); stand(0, 8); run(0.5)
	local b = made.boss
	local len = Foes.Intro[BOSS]
	check("boss comes out", b ~= nil and made:entering() and (b.pos - c - Foes.IntroAt).Magnitude < 1)
	-- появление: босс неуязвим, не ходит и не бьёт, игрок отошёл
	check("hero stands back", (root.CFrame.Position - b.pos).Magnitude > Foes.IntroFar - 1)
	made:hurtMob(b, 100); made.hp = made.maxHp; made:hurtPlayer(50)
	check("nobody is hurt in the entrance", b.hp == b.max and made.hp == made.maxHp)
	local at = b.pos
	run(len - 1); check("boss waits for the end of it", b.pos == at and seen("dCast") == 0 and seen("dFoe") == 0 and made:entering())
	run(1); check(string.format("then the fight, %.1f s", len), not made:entering())
	-- SKIP только укорачивает, и полсекунды защиты остаётся
	made.intro = made.time + 3; made:skipIntro(); local left = made.intro - made.time
	made:skipIntro(); check(string.format("skip leaves %.1f s", left), left <= 0.5 and made.intro - made.time <= 0.5)
	made.intro = made.time + 0.2; made:skipIntro(); check("skip never makes it longer", made.intro - made.time <= 0.21); made.intro = nil
	-- бежим по кругу: босс рвётся вперёд, бьёт сериями, крутит все скиллы
	local kinds, a, aim, aimed = {}, 0, 0, 0
	local n0 = 0
	run(45, function()
		a += DT * B.WalkSpeed / 24
		root.CFrame = CF.new(c + V3.new(math.sin(a) * 24, 3, math.cos(a) * 24))
		b.hp = math.max(b.hp, b.max * 0.7)
		for i = n0 + 1, #log do
			local q = log[i]
			if q.k == "dCast" then kinds[q.e] = (kinds[q.e] or 0) + 1 end
		end
		n0 = #log
		return false
	end)
	for _, q in log do if q.k == "dCast" then kinds[q.e] = true end end
	local casts = seen("dCast")
	check(string.format("hero runs: %d skills, %d dashes, %d quick hits in 45 s, %.0f hp lost", casts, seen("dFoe", "dash"), seen("dFoe", "flurry"), lost), casts >= 6 and seen("dFoe", "dash") >= 3 and lost > 0)
	-- вблизи: серии
	table.clear(log); b.hp = b.max
	run(20, function() root.CFrame = CF.new(b.pos + V3.new(0, 3, 8)); b.hp = b.max; return false end)
	local close = seen("dFoe", "flurry")
	check("hero is close: " .. close .. " quick hits", close >= 3)
	-- фазы
	table.clear(log); stand(0, 8)
	local gap = {}
	for phase = 2, 3 do
		b.hp = b.max * Foes.Boss.phases[phase - 1] + 1; made:hurtMob(b, 2)
		run(9, function() return seen("dPhase") >= phase - 1 end)
		local adds = 0; for _, m in made.mobs do if m ~= b then adds += 1 end end
		check(string.format("phase %d: roar and %d helpers", b.phase, adds), b.phase == phase and seen("dFoe", "roar") == phase - 1 and adds >= 2)
		local from = seen("dCast"); run(28, function() b.hp = math.max(b.hp, b.max * 0.29); return false end) -- два круга скиллов: за 14 секунд счёт зависел от того, попала ли в окно долгая ульта
		gap[phase] = seen("dCast") - from
	end
	check(string.format("angrier is faster: %d and %d skills in 28 s", gap[2], gap[3]), gap[3] >= gap[2] and gap[2] >= 2)
	-- победа: герой свободен, зал убран, эффекты не висят
	made:hurtMob(b, 1e12); run(9)
	check("win", made.done and E.player:GetAttribute("InDungeon") ~= true)
	check("hall is removed", #ws.Arenas:GetChildren() == 0)
	check("nothing is left in the air: " .. visible(), visible() < 25)
	check("walks again", hum.WalkSpeed == B.WalkSpeed)
end
for e in E.errors do bad += 1; print("ERR", e) end
print("den " .. MODE .. " test " .. (bad == 0 and "PASS" or "FAIL " .. bad))
if bad > 0 then process.exit(1) end
