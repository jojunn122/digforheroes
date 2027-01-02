-- Физика луж и огня + герой Brannok. Две части, их можно запускать одновременно:
-- lune run tests/magma.luau fx      эффекты: лужи, пожар и торнадо падают, когда земля ушла вниз; всё убирается; катсцена и SKIP
-- lune run tests/magma.luau server  сервер: урон падает вместе с огнём, лужа-герой, 12 кусков по прицелу, неуязвимость в Worldforge
-- lune run tests/magma.luau boss [герой]   Brannok (или другой герой) как босс данжа: все 4 скилла, клиент и сервер вместе
local process = require("@lune/process")
local E = require("./env"); E.skipRigs = process.args[1] ~= "fx"; E.seed = 3
local MODE = process.args[1] or "fx"
local BOSS = process.args[2] or "Brannok"
E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S = game.ReplicatedStorage.Shared
local V3, CF = E.env.Vector3, E.CF

if MODE == "fx" then
	E.join()
	E.camFixed = true
	local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
	E.req(S.Balance)
	local cam = game.Workspace.CurrentCamera
	cam.CFrame = CF.new(0, 1010, 20)
	local HIGH, LOWER = 1000, 970 -- земля до и после того, как сломали пять рядов блоков
	E.floorY = HIGH
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local FOV = cam.FieldOfView
	local base, rig = V3.new(0, HIGH, 0), nil
	local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
	local function tick(dt)
		E.now += dt
		local due = {}
		for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
		for _, q in due do
			local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n))
			if not ok then bad += 1; print("ERR", err) end
		end
		if rig then
			local cfs = rig:step(dt, feet, 0)
			for i, p in rig.parts do p.CFrame = cfs[i] end
		end
		Fx.step(dt)
		E.stepTweens()
	end
	local function visible()
		local n = 0
		for _, p in game.Workspace.Fx:GetChildren() do if p.Transparency < 0.98 then n += 1 end end
		return n
	end
	-- все видимые куски у самой старой высоты. was: считаем только те, что были там и в прошлый раз: пролетевшая мимо лава или дым не висят
	local function hanging(was)
		local n, now = 0, {}
		for _, p in game.Workspace.Fx:GetChildren() do
			local y = p.CFrame.Position.Y
			if p.Transparency < 0.9 and y > HIGH - 1 and y < HIGH + 0.6 then
				now[p] = true
				if not was or was[p] then n += 1 end
			end
		end
		return n, now
	end
	-- dropAt: когда земля уходит вниз (секунды после замаха), lookAt: когда проверяем
	local function cast(id, i, dropAt, lookAt, len)
		E.floorY, feet = HIGH, CF.lookAt(base, base + V3.new(0, 0, -1))
		local hero = Heroes.ById[id]
		rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		rig.model.Parent = game.Workspace
		tick(0.01)
		local sk, o = hero.skills[i], base + V3.new(0, 1.5, 0)
		local shapes = Shapes.make(sk.kind, sk.radius, o, o + V3.new(0, 0, -12), E.Random.new(3), sk.len, sk)
		local wind, t0, most = Shapes.delay(sk.kind), E.now, 0
		Fx.blade(rig, sk.kind, shapes, wind, id, "w" .. i, true)
		E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, id, "s" .. i, true)
		local fell, was = false, nil
		while E.now - t0 < len do
			tick(1 / 30)
			most = math.max(most, visible())
			local t = E.now - t0 - wind
			if dropAt and t >= dropAt and E.floorY == HIGH then
				check(id .. " " .. sk.name .. ": lies on the ground before", hanging() > 0)
				E.floorY = LOWER
				feet += V3.new(0, LOWER - HIGH, 0)
			end
			if lookAt and not was and t >= lookAt then
				local _, now = hanging()
				was = now
			end
			if lookAt and not fell and t >= lookAt + 0.2 then
				fell = true
				local n = hanging(was)
				check(id .. " " .. sk.name .. ": nothing hangs in the air (" .. n .. ")", n == 0)
			end
		end
		print(id, sk.name, "most visible parts", most)
		check(id .. " " .. sk.name .. ": all gone, " .. visible() .. " left", visible() == 0 and Fx.Drop.count() == 0 and Fx.Magma.count() == 0)
		check(id .. " " .. sk.name .. ": camera and colour back", Fx.Cine.idle() and cam.FieldOfView == FOV)
		rig:destroy()
		rig = nil
	end
	cast("Rukko", 1, 2, 3.4, 10)
	cast("Rukko", 2, 1, 2.4, 9)
	cast("Bramble", 2, 1, 2.2, 8)
	cast("Brannok", 1, 1.8, 2.9, 9)
	cast("Brannok", 2, 1, 2.6, 10)
	cast("Brannok", 3, 3.6, 4.6, 10)
	cast("Brannok", 4, 1.8, 3.2, 12)

	-- катсцена: идёт положенное время, потом камера, экран и небо как были
	local hero = Heroes.ById.Brannok
	local ended = 0
	local wind = Shapes.delay("forge")
	local cf0, type0 = cam.CFrame, cam.CameraType
	local function play()
		Fx.Scene.play({ hero = hero, i = 4, wind = wind, onEnd = function() ended += 1 end })
	end
	play()
	local t0 = E.now
	check("scene started", Fx.Scene.active and game.Workspace:FindFirstChild("Stage") ~= nil and cam.CameraType.Name == "Scriptable")
	while Fx.Scene.active and E.now - t0 < 9 do tick(1 / 30) end
	local len = E.now - t0
	check(string.format("scene lasts %.1f s (4-5)", len), len >= 4 and len <= 5.05)
	check("scene over: camera and stage back", ended == 1 and cam.CameraType == type0 and game.Workspace:FindFirstChild("Stage") == nil and (cam.CFrame.Position - cf0.Position).Magnitude < 1)
	for _ = 1, 260 do tick(1 / 30) end
	check("scene over: no effects left", visible() == 0 and Fx.Magma.count() == 0 and cam.FieldOfView == FOV)
	play()
	for _ = 1, 30 do tick(1 / 30) end
	Fx.Scene.skip()
	check("skip works", not Fx.Scene.active and ended == 2 and cam.CameraType == type0)
	for _ = 1, 260 do tick(1 / 30) end
	check("after skip: no effects left", visible() == 0 and Fx.Magma.count() == 0 and cam.FieldOfView == FOV)
elseif MODE == "boss" then
	E.saved = {
		coins = 0, ores = {}, relics = {}, equipped = BOSS, rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
		heroes = { [BOSS] = { l = 40, s = 0, r = {} } },
	}
	E.run(game.ServerScriptService.Server.Main); E.join()
	E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
	for _ = 1, 40 do E.step(0.1) end
	local Dungeon, Mine = E.req(game.ServerScriptService.Server.Dungeon), E.req(game.ServerScriptService.Server.Mine)
	local hero = E.req(S.Heroes).ById[BOSS]
	local root, C2S = E.player.Character.HumanoidRootPart, game.ReplicatedStorage.C2S
	local made, mine
	local new0, shapes0 = Dungeon.new, Mine.damageShapes
	Dungeon.new = function(o) o.hero = hero; made = new0(o); return made end
	Mine.damageShapes = function(self, ...) mine = self; return shapes0(self, ...) end
	local spot = game.Workspace.Plots.Plot1:GetAttribute("Origin") -- центр своей делянки
	root.CFrame = CF.new(spot + V3.new(0, 4, 0))
	-- копаем, пока не откроются врата: у героев с узким ударом трёх скиллов мало
	local function gate()
		for _, c in mine and mine.cells or {} do
			if c and c.kind == "gate" then return c end
		end
		return nil
	end
	for try = 0, 7 do
		local at = spot + V3.new((try % 3 - 1) * 14 * math.min(1, try), -try * 6, (try // 3) * 14)
		for i = 1, 3 do C2S:FireServer("skill", i, at); for _ = 1, 80 do E.step(0.1) end end
		if gate() then break end
	end
	for _, c in mine.cells do
		if c and c.kind == "gate" then
			root.CFrame = CF.new(mine:pos(c.x, c.y, c.z) + V3.new(0, 6, 0))
			C2S:FireServer("gate", c.k)
			break
		end
	end
	local kinds, hurt = {}, 0
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, shapes, _, kind) if k == "dCast" and #shapes > 0 then kinds[kind] = (kinds[kind] or 0) + 1 end end)
	for t = 1, 1300 do
		E.step(0.1)
		if made and not made.done then
			-- герой стоит на месте и не умирает, волны убираем сразу, босс живёт
			hurt += made.maxHp - made.hp
			made.hp = made.maxHp
			for _, m in made.mobs do
				if m == made.boss then m.hp = math.max(m.hp, 1e9) elseif t % 10 == 0 then made:hurtMob(m, 1e12) end
			end
			if t % 200 == 0 then C2S:FireServer("skill", t % 400 == 0 and 4 or 2, made.center) end
		end
	end
	check("boss fight started", made ~= nil)
	for _, sk in hero.skills do check("boss uses " .. sk.name .. " x" .. (kinds[sk.kind] or 0), (kinds[sk.kind] or 0) > 0) end
	check("boss hits hurt", hurt > 0)
else
	E.saved = {
		coins = 0, ores = {}, relics = {}, equipped = "Rukko", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
		heroes = { Rukko = { l = 40, s = 0, r = {} }, Brannok = { l = 40, s = 0, r = {} } },
	}
	E.run(game.ServerScriptService.Server.Main); E.join()
	for _ = 1, 40 do E.step(0.1) end
	local B, Sh, H = E.req(S.Balance), E.req(S.SkillShapes), E.req(S.Heroes)
	local Mine = E.req(game.ServerScriptService.Server.Mine)
	local Dungeon = E.req(game.ServerScriptService.Server.Dungeon)
	local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
	local root, hum = E.player.Character.HumanoidRootPart, E.player.Character.Humanoid
	local log, sent, mine = {}, {}, nil
	local shapes0 = Mine.damageShapes
	Mine.damageShapes = function(self, shapes, dmg, out, tally)
		mine = self
		local float, y = 0, 0
		for _, s in shapes do
			y += s.a.Y / #shapes
			if (self:floorAt(s.a) - s.a).Magnitude > 0.5 then float += 1 end
		end
		table.insert(log, { t = E.now, y = y, float = float, shapes = shapes })
		return shapes0(self, shapes, dmg, out, tally)
	end
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, ...) if k == "fx" then table.insert(sent, { ... }) end end)
	local C2S = game.ReplicatedStorage.C2S
	local spot = game.Workspace.Plots.Plot1:GetAttribute("Origin") -- центр своей делянки
	root.CFrame = CF.new(spot + V3.new(0, 4, 0)) -- над делянкой
	local function run(sec) for _ = 1, sec / 0.05 do E.step(0.05) end end
	local function cast(i, at) log = {}; C2S:FireServer("skill", i, at) end

	-- 1) пожар и торнадо Rukko: блоки под ними ломаются, удары опускаются следом
	for i, name in { "bonfire", "cyclone" } do
		cast(i, spot)
		run(8)
		local last, float = log[#log], 0
		for k = 3, #log do float += log[k].float end
		check(string.format("%s: damage goes down with the ground (%.1f -> %.1f)", name, spot.Y, last.y), #log > 5 and last.y < spot.Y - 3)
		check(name .. ": no damage zone hangs in the air", float == 0)
	end
	run(8)

	-- 2) Molten Crawl: удары там, где игрок, он быстрее, другие скиллы ждут
	p.equipped = "Brannok"
	run(1)
	local start = root.CFrame.Position
	local n0 = #sent
	cast(2, spot)
	run(0.5)
	check("crawl: faster", math.abs(hum.WalkSpeed - B.WalkSpeed * B.CrawlSpeed) < 0.01)
	C2S:FireServer("skill", 1, spot)
	for k = 1, 16 do root.CFrame += V3.new(1, 0, 0); run(0.1) end
	check("crawl: other skills wait", #sent == n0 + 1)
	local far = 0
	for _, e in log do far = math.max(far, e.shapes[1].b and e.shapes[1].b.X - start.X or 0) end
	check(string.format("crawl: burns under the player (moved %.0f)", far), far > 10)
	run(4)
	check("crawl: speed back", hum.WalkSpeed == B.WalkSpeed)
	local sk = H.ById.Brannok.skills
	check("crawl: ticks " .. #log .. " of " .. sk[2].n + 1, #log == sk[2].n + 1)
	root.CFrame = CF.new(start)

	-- 3) Dozen Cinders: прицел увели, куски падают в новое место
	-- целим в дно ямы у его ног: вход в данж под ним мог упасть (Mine:fall), и с поверхности скилл уже не достаёт
	spot = V3.new(spot.X, start.Y - 3, spot.Z)
	run(1)
	cast(3, spot)
	run(0.3)
	local aim = spot + V3.new(10, 0, 0)
	for _ = 1, 24 do C2S:FireServer("aim", aim); run(0.1) end
	run(6)
	local lob = {}
	for _, e in log do for _, s in e.shapes do table.insert(lob, s.a.X - spot.X) end end
	local sum = 0; for _, x in lob do sum += x end
	check(string.format("rain follows the mouse (average shift %.1f of 10)", sum / #lob), sum / #lob > 7)

	-- 4) Worldforge: герой стоит, а в данже ещё и неуязвим до конца катсцены
	run(1)
	cast(4, spot)
	run(1)
	check("forge: hero stands still", hum.WalkSpeed == 0)
	run(4)
	check("forge: walks again", hum.WalkSpeed == B.WalkSpeed)
	run(44)
	local made
	local new0 = Dungeon.new
	Dungeon.new = function(o) made = new0(o); made.curse = function() end; return made end -- порча солдата не должна запереть скилл: её проверяет tests/den.luau
	local gate
	for k, c in mine.cells do if c and c.kind == "gate" then gate = c; break end end
	if gate then
		root.CFrame = CF.new(mine:pos(gate.x, gate.y, gate.z) + V3.new(0, 6, 0))
		run(0.2)
		C2S:FireServer("gate", gate.k)
		run(1)
	end
	check("dungeon opened", made ~= nil)
	if made then
		local hp = made.hp
		C2S:FireServer("skill", 4, made.center)
		run(0.3)
		made:hurtPlayer(1)
		check("forge: no damage during the scene", made.hp == hp)
		run(3)
		made:hurtPlayer(1)
		check("forge: no damage right after the hit", made.hp == hp)
		run(2.5)
		local h1 = made.hp
		made:hurtPlayer(1)
		check("damage works again later", made.hp < h1 or made.done or made.hp <= 0)
	end
end
for e in E.errors do bad += 1; print("ERR", e) end
print("magma test", MODE, bad == 0 and "PASS" or "FAIL")
