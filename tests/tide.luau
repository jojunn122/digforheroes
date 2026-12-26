-- Selka и свой скин игрока. Три части, их можно запускать одновременно:
-- lune run tests/tide.luau fx      эффекты: всё убирается, иглы и трещины падают вместе с землёй, небо бьёт в такт урону, катсцена и SKIP
-- lune run tests/tide.luau server  сервер: круг столбиков под небом, бросок за прицелом, ульта, модель героя надеть и снять
-- lune run tests/tide.luau skin    клиент и сервер вместе, персонаж R15: позы на суставах, копия скина в катсцене
local process = require("@lune/process")
local E = require("./env"); local MODE = process.args[1] or "fx"
E.skipRigs = MODE == "server"; E.seed = 3
E.touch = process.env.TOUCH ~= nil
if MODE ~= "fx" then E.body = E.r15 end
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
	local HIGH, LOWER = 1000, 970
	E.floorY = HIGH
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local FOV, base, rig = cam.FieldOfView, V3.new(0, HIGH, 0), nil
	local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
	local hero = Heroes.ById.Selka
	local stops = false -- true: стоп-кадры замораживают картинку, как в игре
	local function tick(dt)
		E.now += dt
		local due = {}
		for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
		for _, q in due do
			local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n))
			if not ok then bad += 1; print("ERR", err) end
		end
		if stops then dt = Fx.pace(dt) end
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
	-- висит: видно у прежней земли и не движется. Камешек, который падает мимо, не считается
	local function hanging()
		local was, n = {}, 0
		for _, p in game.Workspace.Fx:GetChildren() do
			if p:IsA("BasePart") then was[E.idOf(p)] = p.CFrame.Position.Y end
		end
		tick(1 / 30)
		for _, p in game.Workspace.Fx:GetChildren() do
			local y = p:IsA("BasePart") and p.CFrame.Position.Y or 0
			if y > HIGH - 1 and y < HIGH + 0.6 and p.Transparency < 0.9 and math.abs(y - (was[E.idOf(p)] or 0)) < 0.02 then n += 1 end
		end
		return n
	end
	local LIMIT = E.touch and 560 or 1100
	local function cast(i, len, dropAt, lookAt, during, step)
		E.floorY, feet = HIGH, CF.lookAt(base, base + V3.new(0, 0, -1))
		rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		rig.model.Parent = game.Workspace
		tick(0.01)
		local sk, o = hero.skills[i], base + V3.new(0, 2.5, 0)
		local shapes = Shapes.make(sk.kind, sk.radius, o, o + V3.new(0, -2.5, -12), E.Random.new(3), sk.len, sk)
		local wind, t0, most = Shapes.delay(sk.kind), E.now, 0
		Fx.blade(rig, sk.kind, shapes, wind, "Selka", "w" .. i, true)
		E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, "Selka", "s" .. i, true)
		local fell = false
		while E.now - t0 < len do
			tick(step or 1 / 30)
			most = math.max(most, visible())
			local t = E.now - t0 - wind
			if during then during(t) end
			if dropAt and t >= dropAt and E.floorY == HIGH then
				check(sk.name .. ": lies on the ground before", hanging() > 0)
				E.floorY = LOWER
				feet += V3.new(0, LOWER - HIGH, 0)
			end
			if lookAt and not fell and t >= lookAt then
				fell = true
				local n = hanging()
				check(sk.name .. ": nothing hangs in the air (" .. n .. ")", n == 0)
			end
		end
		check(string.format("%s: most visible parts %d of %d", sk.name, most, LIMIT), most <= LIMIT)
		check(sk.name .. ": all gone, " .. visible() .. " left", visible() == 0 and Fx.Drop.count() == 0 and Fx.Tide.count() == 0)
		check(sk.name .. ": camera and colour back", Fx.Cine.idle() and cam.FieldOfView == FOV)
		rig:destroy()
		rig = nil
	end
	-- земля из кубиков: Needle Tide прячет соседние под просевшими копиями и обязан вернуть все до одного
	local blocks, most = {}, 0
	-- в игре блок лежит в папке делянки. Блок без родителя эффект считает сломанным
	local plot = E.env.Instance.new("Folder"); plot.Parent = game.Workspace
	E.groundPart = function(o)
		local x, z = math.floor(o.X / 6 + 0.5), math.floor(o.Z / 6 + 0.5)
		local key = x .. "_" .. z
		if not blocks[key] then
			local b = E.env.Instance.new("Part")
			b.Size, b.CFrame, b.LocalTransparencyModifier = V3.new(6, 6, 6), CF.new(x * 6, HIGH - 3, z * 6), 0
			b.Parent = plot
			blocks[key] = b
		end
		return blocks[key]
	end
	local function hidden()
		local n = 0
		for _, b in blocks do if b.LocalTransparencyModifier > 0 then n += 1 end end
		return n
	end
	cast(1, 9, nil, nil, function() most = math.max(most, hidden()) end)
	check(string.format("Needle Tide: ground sinks (%d blocks) and comes back, %d left hidden", most, hidden()), most >= 8 and hidden() == 0)
	most = 0
	cast(2, 8, nil, nil, function() most = math.max(most, hidden()) end)
	check(string.format("Undertow Throw: ground sinks (%d blocks) and comes back, %d left hidden", most, hidden()), most >= 9 and hidden() == 0)
	-- куб падает вместе с уроном: стоп-кадры по дороге не должны задерживать картинку. Удар узнаём по звуку h2, его зовёт сам эффект
	for _, fps in { 60, 30 } do
		local play, zero, fell, body = Fx.heroSound, 0, nil, nil
		Fx.heroSound = function(id, key, ...)
			if key == "h2" then fell = fell or E.now - zero end
			return play(id, key, ...)
		end
		stops = true
		cast(2, 8, nil, nil, function(t)
			zero = E.now - t
			local d = rig.dancing
			if not body and d and d.t >= d.keys.hit then body = t end
		end, 1 / fps)
		stops, Fx.heroSound = false, play
		local due = Shapes.ShoalHold + Shapes.ShoalFly
		check(string.format("Undertow Throw at %d fps: cube lands %+.3f s, cane strikes %+.3f s from the damage", fps, (fell or 9) - due, (body or 9) - due), math.abs((fell or 9) - due) < 0.06 and math.abs((body or 9) - due) < 0.06)
	end
	-- Leaden Sky: круг земли садится и встаёт, рука ложится на землю вместе с уроном, моба под ней вжимает
	local LAST = Shapes.LeadenAt[#Shapes.LeadenAt]
	most = 0
	cast(3, 8, nil, nil, function() most = math.max(most, hidden()) end)
	check(string.format("Leaden Sky: ground sinks (%d blocks) and comes back, %d left hidden", most, hidden()), most >= 20 and hidden() == 0)
	for _, fps in { 60, 30 } do
		local play, zero, fell, body = Fx.heroSound, 0, nil, nil
		Fx.heroSound = function(id, key, ...)
			if key == "h3" then fell = fell or E.now - zero end
			return play(id, key, ...)
		end
		stops = true
		local before, under, side, after = 0, 0, 0, 0
		cast(3, 8, nil, nil, function(t)
			zero = E.now - t
			local d = rig.dancing
			if not body and d and d.t >= d.keys.hit then body = t end
			local w = Fx.Tide.weight(base + V3.new(0, 0, -12))
			if t < -0.05 then before = math.max(before, w) elseif t > LAST + 0.02 and t < LAST + 0.3 then under = math.max(under, w) elseif t > LAST + 1.2 then after = math.max(after, w) end
			side = math.max(side, Fx.Tide.weight(base + V3.new(0, 0, -34)))
		end, 1 / fps)
		stops, Fx.heroSound = false, play
		check(string.format("Leaden Sky at %d fps: hand lands %+.3f s, palm strikes %+.3f s from the damage", fps, (fell or 9) - LAST, (body or 9) - LAST), math.abs((fell or 9) - LAST) < 0.06 and math.abs((body or 9) - LAST) < 0.06)
		check(string.format("Leaden Sky: presses mobs only under it and only then (before %.1f, under %.1f, aside %.1f, after %.1f)", before, under, side, after), before == 0 and under > 0.95 and side == 0 and after == 0)
	end
	E.groundPart = nil
	cast(1, 9, 2.1, 3.3)
	-- земля уходит, когда плиты от удара уже стоят
	cast(2, 8, Shapes.ShoalHold + Shapes.ShoalFly + 0.25, 2.95)
	-- на блоках остались куски неба: блоки сломали, и небо ложится ниже. Плиты держатся миг и осыпаются, как у куба
	cast(3, 8, LAST + 0.25, LAST + 1)
	-- замахнулся, а удара не было (сменил героя, данж кончился): рука уходит сама
	do
		rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		rig.model.Parent = game.Workspace
		tick(0.01)
		local sk = hero.skills[3]
		Fx.blade(rig, sk.kind, Shapes.make(sk.kind, sk.radius, base + V3.new(0, 2.5, 0), base + V3.new(0, 0, -12), E.Random.new(3), sk.len, sk), Shapes.delay(sk.kind), "Selka", "w3", true)
		for _ = 1, 60 do tick(1 / 30) end
		check("Leaden Sky: no hit after the wind-up, the hand leaves by itself", Fx.Tide.count() == 0 and Fx.Tide.weight(base + V3.new(0, 0, -12)) == 0)
		for _ = 1, 60 do tick(1 / 30) end
		check("Leaden Sky: nothing left of it (" .. visible() .. ")", visible() == 0)
		rig:destroy()
		rig = nil
	end
	cast(4, 16)

	local ended = 0
	local wind = Shapes.delay("moonfall")
	local cf0, type0 = cam.CFrame, cam.CameraType
	local function play() Fx.Scene.play({ hero = hero, i = 4, wind = wind, onEnd = function() ended += 1 end }) end
	-- формы сцены собираются заранее, пока игрок ходит
	local Forms = E.req(game.StarterPlayer.StarterPlayerScripts.Client.SelkaShapes)
	Fx.Scene.prepare(hero)
	for _ = 1, 900 do if Forms.ready then break end; tick(1 / 60) end
	check("scene: forms are " .. (E.noMesh and "plain parts" or "meshes"), (Forms.ready == true) == not E.noMesh)
	local n, tris, top1 = Forms.count()
	check(string.format("scene: %d forms, %d triangles, most in one %d of 20000", n, tris, top1), top1 < 20000)
	-- детали сцены: спрятанные стоят далеко внизу
	local function onStage()
		local k = visible()
		local st = game.Workspace:FindFirstChild("Stage")
		for _, p in st and st:GetDescendants() or {} do
			if (p.ClassName == "Part" or p.ClassName == "MeshPart") and p.Transparency < 0.98 and (p.CFrame.Position - cam.CFrame.Position).Magnitude < 2500 then k += 1 end
		end
		return k
	end
	local Light = game.Lighting
	local day = { Light.Ambient, Light.OutdoorAmbient, Light.Brightness }
	local function sameDay() return Light.Ambient == day[1] and Light.OutdoorAmbient == day[2] and Light.Brightness == day[3] end
	play()
	local t0 = E.now
	local most, jump, last = 0, 0, nil
	-- волны ветра гнут небо: сколько его точек сдвинуто сейчас
	local function bent()
		local k = 0
		for _, e in E.meshes do
			for _ in e.m and e.m.moved or {} do k += 1 end
		end
		return k
	end
	local wavy = 0
	while Fx.Scene.active and E.now - t0 < 21 do
		tick(1 / 60)
		wavy = math.max(wavy, bent())
		most = math.max(most, onStage())
		-- один кадр без склеек: за 1/60 с камера не прыгает
		if Fx.Scene.active then
			if last then jump = math.max(jump, (cam.CFrame.Position - last).Magnitude) end
			last = cam.CFrame.Position
		end
	end
	check(string.format("scene: one take, camera moves at most %.1f studs a frame", jump), jump < 3)
	local still = process.env.TOUCH or E.noMesh
	check(string.format("scene: wind bends %d points of the sky%s, flat at the end", wavy, still and " (phone: none)" or ""), (wavy > 300) == not still and bent() == 0)
	check("scene over: light back", sameDay())
	local len = E.now - t0
	check(string.format("scene lasts %.1f s (16-18.5)", len), len >= 16 and len <= 18.5)
	check(string.format("scene: most visible parts %d of %d, stage too", most, LIMIT), most > 100 and most <= LIMIT)
	check("scene over: camera and stage back", ended == 1 and cam.CameraType == type0 and game.Workspace:FindFirstChild("Stage") == nil and (cam.CFrame.Position - cf0.Position).Magnitude < 1)
	for _ = 1, 240 do tick(1 / 30) end
	check("scene over: no effects left", visible() == 0 and Fx.Tide.count() == 0 and cam.FieldOfView == FOV)
	for _, at in { 1.2, 4.6, 6.5 } do
		local n = ended
		play()
		for _ = 1, at * 30 do tick(1 / 30) end
		Fx.Scene.skip()
		check("skip at " .. at .. " s", not Fx.Scene.active and ended == n + 1 and cam.CameraType == type0 and sameDay())
		for _ = 1, 270 do tick(1 / 30) end
		check("after skip: no effects left (" .. visible() .. ")", visible() == 0 and Fx.Tide.count() == 0 and cam.FieldOfView == FOV)
	end
else
	E.saved = {
		coins = 0, ores = {}, relics = {}, equipped = "Selka", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
		heroes = { Rukko = { l = 40, s = 0, r = {} }, Selka = { l = 40, s = 0, r = {} } },
	}
	E.run(game.ServerScriptService.Server.Main); E.join()
	if MODE == "skin" then E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end) end
	for _ = 1, 40 do E.step(0.1) end
	local B, Sh, H = E.req(S.Balance), E.req(S.SkillShapes), E.req(S.Heroes)
	local Mine = E.req(game.ServerScriptService.Server.Mine)
	local Dungeon = E.req(game.ServerScriptService.Server.Dungeon)
	local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
	local ch = E.player.Character
	local root, hum = ch.HumanoidRootPart, ch.Humanoid
	local C2S = game.ReplicatedStorage.C2S
	local log, sent, mine, solid = {}, 0, nil, false -- solid: удары только записываем, земля цела
	local shapes0 = Mine.damageShapes
	Mine.damageShapes = function(self, shapes, ...) mine = self; table.insert(log, { t = E.now, shapes = shapes }); if solid then return end; return shapes0(self, shapes, ...) end
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k) if k == "fx" then sent += 1 end end)
	local spot = game.Workspace.Plots.Plot1:GetAttribute("Origin") -- центр своей делянки
	local home = CF.new(spot + V3.new(0, 4, 0))
	root.CFrame = home
	local DT = MODE == "skin" and 1 / 30 or 0.05
	local function run(sec, fn) for _ = 1, math.ceil(sec / DT) do E.step(DT); if fn then fn() end end end
	run(0.5)
	local hair, arm = ch.Hair.Handle, ch.RightUpperArm

	-- свой скин по умолчанию, модель героя по желанию
	check("own skin is visible by default", arm.Transparency == 0 and hair.Transparency == 0 and E.player:GetAttribute("Costume") == false)
	for _, v in { { "Selka", "x" }, { "Nobody", true }, { 5, true }, { "Bozzo", true }, {} } do C2S:FireServer("costume", table.unpack(v)) end
	run(0.3)
	check("junk costume requests ignored", next(p.costume) == nil and arm.Transparency == 0)
	C2S:FireServer("costume", "Selka", true); run(0.4)
	check("hero look on: skin hidden", arm.Transparency == 1 and hair.Transparency == 1 and E.player:GetAttribute("Costume") == true)
	local late = E.env.Instance.new("Part"); late.Parent = ch; E.sig(ch, "DescendantAdded"):Fire(late); run(0.1)
	check("late clothes are hidden too", late.Transparency == 1)
	C2S:FireServer("equip", "Rukko"); run(0.4)
	check("each hero has its own choice", arm.Transparency == 0 and E.player:GetAttribute("Costume") == false)
	C2S:FireServer("equip", "Selka"); run(0.4)
	check("choice is remembered", arm.Transparency == 1)
	C2S:FireServer("costume", "Selka", false); run(0.4)
	check("hero look off: skin back as it was", arm.Transparency == 0 and hair.Transparency == 0 and late.Transparency == 0 and root.Transparency == 1)
	late:Destroy()

	if MODE == "server" then
		-- Needle Tide: первый и последний удар ровно 3 на 3 кубика, куда ни наведи. Иглы не выходят за этот квадрат и задевают все кубики
		solid = true
		for i, off in { V3.new(0, 0, 0), V3.new(2.9, 0, -2.4), V3.new(-4.1, 0, 5.3), V3.new(0, 0, 6) } do
			root.CFrame = home; log = {}
			C2S:FireServer("skill", 1, spot + off); run(4)
			local function under(shapes)
				local n, x0, x1, z0, z1 = 0, 99, -1, 99, -1
				for x = 0, 8 do for z = 0, 8 do
					local q = mine:pos(x, 0, z)
					for _, sh in shapes do
						if Sh.hits({ sh }, V3.new(q.X, sh.a.Y - 3, q.Z), 1, false) then
							n += 1; x0, x1, z0, z1 = math.min(x0, x), math.max(x1, x), math.min(z0, z), math.max(z1, z)
							break
						end
					end
				end end
				return n, x1 - x0 + 1, z1 - z0 + 1
			end
			local pins = {}
			for k = 2, #log - 1 do table.insert(pins, log[k].shapes[1]) end
			local n, w, h = under(log[1].shapes)
			local n2 = under(log[#log].shapes)
			local n3, w3, h3 = under(pins)
			check(string.format("needle tide %d: %d x %d blocks, last %d, %d needles over %d", i, w, h, n2, #pins, n3), n == 9 and w == 3 and h == 3 and n2 == 9 and #pins == 13 and n3 == 8 and w3 == 3 and h3 == 3)
			run(5)
		end
		root.CFrame, solid = home, false

		-- Undertow Throw: оба удара ровно 3 на 3 блока, второй в том же квадрате, пока прицел над ним
		solid = true
		for i, off in { V3.new(0, 0, 0), V3.new(2.9, 0, -2.4), V3.new(-4.1, 0, 5.3) } do
			root.CFrame = home; log = {}
			C2S:FireServer("skill", 2, spot + off); run(0.7)
			C2S:FireServer("aim", spot + off + V3.new(1, -6, -2)); run(3)
			local got = {}
			for k, one in log do
				local sh, n = one.shapes[1], 0
				for x = 0, 8 do for z = 0, 8 do
					local q = mine:pos(x, 0, z)
					if Sh.hits({ sh }, V3.new(q.X, sh.a.Y - 3, q.Z), 1, false) then n += 1 end
				end end
				got[k] = n
			end
			local a, b = log[1] and log[1].shapes[1].a, log[2] and log[2].shapes[1].a
			check(string.format("undertow throw %d: %s and %s blocks, same square", i, tostring(got[1]), tostring(got[2])), #log == 2 and got[1] == 9 and got[2] == 9 and math.abs(a.X - b.X) + math.abs(a.Z - b.Z) < 0.1)
			run(9)
		end
		root.CFrame, solid = home, false

		-- Undertow Throw летит за прицелом
		log = {}
		C2S:FireServer("skill", 2, spot); run(0.3)
		local aim = spot + V3.new(10, 0, 0)
		for _ = 1, 9 do C2S:FireServer("aim", aim); run(0.1) end
		run(2)
		check("throw: two hits, the rock follows the mouse", #log == 2 and log[2].shapes[1].a.X > spot.X + 7)

		-- Leaden Sky: три удара по одному кругу из 21 столбика, куда ни наведи. Каждый бьёт верхний целый блок, поэтому яма растёт вглубь
		local function columns(list)
			local n, seen, top, low = 0, {}, 1e9, -1e9
			for _, sh in list do
				local x, y, z = mine:cellAt(sh.a)
				if not seen[x * 100 + z] then seen[x * 100 + z] = y; n += 1 end
				top, low = math.min(top, y), math.max(low, y)
			end
			return n, seen, top, low
		end
		for i, off in { V3.new(0, 0, 0), V3.new(2.9, 0, -2.4), V3.new(-4.1, 0, 5.3) } do
			solid = true
			root.CFrame = home; run(14); log = {}
			C2S:FireServer("skill", 3, spot + off); run(3)
			local ok, first = #log == 3, nil
			for k, one in log do
				local n, seen = columns(one.shapes)
				first = first or seen
				ok = ok and n == 21 and #one.shapes == 21
				for key in seen do ok = ok and first[key] ~= nil end
			end
			local at = Sh.LeadenAt
			ok = ok and math.abs(log[2].t - log[1].t - at[2]) < 0.11 and math.abs(log[3].t - log[1].t - at[3]) < 0.11
			check(string.format("leaden sky %d: %d hits, 21 columns each, the same circle", i, #log), ok)
		end
		solid = false
		root.CFrame = home; run(14); log = {}
		C2S:FireServer("skill", 3, spot); run(3)
		local _, _, y1 = columns(log[1].shapes)
		local _, _, y3, low3 = columns(log[3].shapes)
		check(string.format("leaden sky: digs deeper every time (from layer %d to %d-%d), walks freely", y1, y3, low3), #log == 3 and low3 > y1 and hum.WalkSpeed == B.WalkSpeed)
		root.CFrame = home; run(14); log = {}
		C2S:FireServer("skill", 3, spot); run(Sh.LeadenWind + 0.25); C2S:FireServer("equip", "Rukko"); run(3)
		check("leaden sky: another hero ends it (" .. #log .. " hit)", #log == 1)
		C2S:FireServer("equip", "Selka"); run(1)

		-- Moonfall
		root.CFrame = home; log = {}; n0 = sent
		C2S:FireServer("skill", 4, spot); run(3)
		C2S:FireServer("skill", 1, spot); run(1)
		check("moonfall: stands still, other skills wait", hum.WalkSpeed == 0 and sent == n0 + 1)
		run(6)
		check("moonfall: 7 hits (" .. #log .. "), still stands while the scene is on", #log == 7 and hum.WalkSpeed == 0)
		C2S:FireServer("awake"); run(0.3)
		check("moonfall: scene over, walks again", hum.WalkSpeed == B.WalkSpeed)
		run(56); log = {}
		C2S:FireServer("skill", 4, spot); run(2); C2S:FireServer("awake"); run(3)
		check("moonfall: skipped early, stands until the last hit", hum.WalkSpeed == 0)
		run(3.4)
		check("moonfall: skipped early, all 7 hits (" .. #log .. "), then walks", #log == 7 and hum.WalkSpeed == B.WalkSpeed)
		run(56); C2S:FireServer("skill", 4, spot); run(18.5)
		check("moonfall: no word from the client, the server lets go by itself", hum.WalkSpeed == B.WalkSpeed)
		run(56)
		local made; local new0 = Dungeon.new
		Dungeon.new = function(o) made = new0(o); made.curse = function() end; return made end -- порча солдата не должна запереть скилл: её проверяет tests/den.luau
		for _, c in mine.cells do
			if c and c.kind == "gate" then
				root.CFrame = CF.new(mine:pos(c.x, c.y, c.z) + V3.new(0, 6, 0)); run(0.2)
				C2S:FireServer("gate", c.k); run(1)
				break
			end
		end
		check("dungeon opened", made ~= nil)
		if made then
			local hp = made.hp
			C2S:FireServer("skill", 4, made.center); run(0.3)
			for _, t in { 0.1, 4, 4.5, 5.2 } do run(t); made:hurtPlayer(1) end
			check("moonfall: no damage until the scene ends", made.hp == hp)
			local blows = 0
			made.melee = function() blows += 1 end
			C2S:FireServer("hit"); run(0.1)
			check("no blows while nothing can hurt him", blows == 0)
			C2S:FireServer("awake"); run(0.3); made:hurtPlayer(1)
			check("scene over: half a second more", made.hp == hp)
			C2S:FireServer("hit"); run(0.1)
			check("scene over: blows work", blows == 1)
			run(0.4); made:hurtPlayer(1)
			check("damage works again later", made.hp < hp or made.done)
			-- Undertow Throw в данже: блоков нет, но зона тот же квадрат. Мобы стоят внутри, в углу и за краем
			if not made.done then
				local seen, old = {}, made.skill
				made.skill = function(self, shapes, ...) table.insert(seen, shapes); return old(self, shapes, ...) end
				made.hp = 1e9 -- мобы не должны убить нас, пока ждём
				run(12); seen = {}
				root.CFrame = CF.new(made.center + V3.new(0, 3, 0)); run(0.1)
				C2S:FireServer("skill", 2, made.center); run(3)
				local ok = #seen == 2
				for _, shapes in seen do
					local c = shapes[1].a
					ok = ok and Sh.hits(shapes, c + V3.new(8.8, 0, 8.8), 0, true) and not Sh.hits(shapes, c + V3.new(9.3, 0, 0), 0, true) and not Sh.hits(shapes, c + V3.new(0, 0, -9.3), 0, true)
				end
				check("undertow throw in the dungeon: two square hits (" .. #seen .. (made.done and ", dungeon is over" or "") .. ")", ok)
				-- Leaden Sky в данже: круг, мелкий моб прижат и не бьёт, босс и крупные свободны
				if not made.done then
					run(12); seen = {}
					root.CFrame = CF.new(made.center + V3.new(0, 3, 0)); run(0.1)
					local shapes, held, free = nil, 0, 0
					made.skill = function(self, list, ...)
						table.insert(seen, list)
						local out = old(self, list, ...)
						for _, m in self.mobs do
							if m.alive and m ~= self.boss and m.scale < 1.6 and Sh.hits(list, m.pos, 0, true) then
								held += (m.busy or 0) >= self.time + 0.8 and 1 or -99
							elseif m.alive and not Sh.hits(list, m.pos, 3, true) then
								free += (m.busy or 0) < self.time + 0.8 and 1 or -99
							end
						end
						return out
					end
					-- мобов ставим сами: один в середине круга, один далеко, оба живучие
					local n = 0
					for _, m in made.mobs do
						if m.alive and m ~= made.boss and m.scale < 1.6 then
							n += 1
							m.hp, m.max = 1e12, 1e12
							m.pos = made.center + V3.new(n == 1 and 0 or 32, 0, 0)
							m.busy = nil
						end
					end
					C2S:FireServer("skill", 3, made.center); run(3)
					local ok = #seen == 3
					for _, list in seen do
						local c = list[1].a
						ok = ok and #list == 1 and Sh.hits(list, c + V3.new(12.5, 0, 0), 0, true) and not Sh.hits(list, c + V3.new(13.6, 0, 0), 0, true)
					end
					check(string.format("leaden sky in the dungeon: %d round hits, %d mobs placed, held %d times, free ones %d", #seen, n, held, free), ok and (n == 0 or held > 0) and free >= 0)
				end
			end
		end
	else
		local Ui = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Ui)
		local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
		local shoulder = arm.RightUpperArmJoint
		local function bent() local _, a = shoulder.Transform:ToAxisAngle(); return math.abs(a) end
		for i, name in { "Needle Tide", "Undertow Throw", "Leaden Sky" } do
			root.CFrame = home; run(0.3)
			-- с тростью в руке герой стоит в своей стойке, а не в анимации Roblox: запоминаем её и ждём, что после скилла рука вернётся туда же
			local calm = bent()
			shoulder.Transform = CF.new(0, 0, 0)
			Ui.onSkill(i)
			local most = 0
			run(3, function() most = math.max(most, bent()) end)
			check(string.format("%s: the skin plays the pose (arm turns %.1f)", name, most), most > 0.8)
			run(2); shoulder.Transform = CF.new(0, 0, 0); run(0.3)
			check(name .. ": then the arm is back in the calm pose", math.abs(bent() - calm) < 0.05)
		end
		run(10)
		root.CFrame = home
		Ui.onSkill(4)
		local double, moved
		run(3, function()
			local st = game.Workspace:FindFirstChild("Stage")
			double = double or st and st:FindFirstChild("Double")
			if double and double.Parent and double:FindFirstChild("RightUpperArm") then moved = double.RightUpperArm.CFrame.Position end
		end)
		check("scene shows a copy of the skin", double ~= nil and moved ~= nil and moved.Y > 5000 and moved.Y < 5008)
		check("the copy has hair in place", double and (double.Hair.Handle.CFrame.Position - double.Head.CFrame.Position).Magnitude < 1.2)
		check("the hero stands while the scene is on", hum.WalkSpeed == 0)
		-- пропуск на 8.5 с: удары уже прошли, а сам сервер отпустил бы героя только в 18
		run(5.5)
		check("before the skip he still stands", Fx.Scene.active and hum.WalkSpeed == 0)
		Fx.Scene.skip(); run(0.4)
		check("scene over", not Fx.Scene.active and game.Workspace:FindFirstChild("Stage") == nil and arm.Transparency == 0)
		check("skip: the client told the server, the hero walks", hum.WalkSpeed == B.WalkSpeed)
		-- лужа Brannok и растянутые руки Bozzo прячут скин и возвращают его
		for _, id in { "Brannok", "Bozzo", "Tazo" } do
			p.heroes[id] = { l = 5, s = 0, r = {} }
			root.CFrame = home
			C2S:FireServer("equip", id); run(1)
			local hid = false
			for i = 1, 2 do Ui.onSkill(i); run(6, function() hid = hid or arm.Transparency == 1 end); run(6) end
			check(id .. ": skin " .. (id == "Tazo" and "stays" or "hides and comes back"), (id == "Tazo") ~= hid and arm.Transparency == 0 and ch.Head.Transparency == 0)
		end
	end
end
for e in E.errors do bad += 1; print("ERR", e) end
print("tide test", MODE, bad == 0 and "PASS" or "FAIL")
