-- Hodrek. Три части, их можно запускать одновременно (fx ещё и как на телефоне: TOUCH=1):
-- lune run tests/quake.luau fx      эффекты: всё убирается, трещины и плиты падают вместе с землёй, катсцена и SKIP
-- lune run tests/quake.luau server  сервер: торнадо идёт за игроком, заряд Deepquake держит и бережёт, волны бьют с двух сторон
-- lune run tests/quake.luau skin    клиент и сервер вместе, персонаж R15: позы, бисенто на скине, модель в 1.7 раза больше, катсцена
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
	-- случайности одни и те же при любом числе деталей в игре: иначе сдвиг камеры от прогона к прогону разный и тест попадает на край
	local new, count = E.Random.new, 0
	E.Random.new = function(seed)
		count += 1
		return new(seed or 1000 + count * 7919)
	end
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local FOV, base, rig = cam.FieldOfView, V3.new(0, HIGH, 0), nil
	local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
	local hero = Heroes.ById.Hodrek
	local jolt, rocked = 0, 0 -- самый сильный сдвиг камеры и сколько секунд её трясло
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
		local sh = Fx.step(dt)
		if sh then jolt = math.max(jolt, sh.Position.Magnitude); rocked += dt end
		E.stepTweens()
	end
	local function visible()
		local n = 0
		for _, p in game.Workspace.Fx:GetChildren() do if p:IsA("BasePart") and p.Transparency < 0.98 then n += 1 end end
		return n
	end
	-- сколько деталей стоит на старой высоте. Обломок, который просто летит мимо, не считается
	local function hanging()
		local was, n = {}, 0
		for _, p in game.Workspace.Fx:GetChildren() do
			if p:IsA("BasePart") then was[E.idOf(p)] = p.CFrame.Position.Y end
		end
		tick(1 / 30)
		for _, p in game.Workspace.Fx:GetChildren() do
			local y = p:IsA("BasePart") and p.CFrame.Position.Y or 0
			if y > 0 and p.Transparency < 0.9 and y > HIGH - 1 and y < HIGH + 0.6 and math.abs(y - (was[E.idOf(p)] or 0)) < 0.02 then n += 1 end
		end
		return n
	end
	-- одно имя в двух наборах: одна форма молча подменит другую, и у героя на экране окажется чужая
	local whose, twice = {}, {}
	for _, m in game.ReplicatedStorage.Shared:GetChildren() do
		if m.Name:match("^Fx%w+Mesh$") then
			for name in m.Source:match("bones = (%b{})"):gmatch("\n\t(%w+) = {") do
				if whose[name] then table.insert(twice, name) end
				whose[name] = m.Name
			end
		end
	end
	check("effect forms have different names " .. table.concat(twice, " "), #twice == 0 and whose.slit1 ~= nil and whose.handpalm ~= nil)
	local LIMIT, WAVES, STAGE = E.touch and 650 or 1300, E.touch and 800 or 1700, E.touch and 1000 or 2300
	-- владелец просил ослабить тряску на E и F. На Q и на R (три удара ногой) он 2026-12-24 сам попросил хорошую тряску. У R три удара, поэтому трясёт дольше: { студов, секунд }
	-- Seismic Devastation (Q): владелец просил мощное землетрясение, три волны и остаточную дрожь (2027-01-02), поэтому предел другой. Подробно её проверяет tests/seismic.luau
	-- E: один и тот же скилл при разных случайных числах даёт от 0.22 до 0.50, и на старой сборке тоже. Предел 0.4 ловил не скилл, а сдвиг чисел (2027-01-02)
	local CALM = { { 2.6, 8 }, { 0.55, 5 }, { 0.75, 3 }, { 0.6, 7 } } -- R: пик шума от запуска к запуску 0.35-0.67, сам скилл прежний (сверено с прошлой сборкой 2027-01-02)
	local function cast(i, len, dropAt, lookAt, size)
		E.floorY, feet = HIGH, CF.lookAt(base, base + V3.new(0, 0, -1))
		rig = Rig.new(hero.look, Heroes.Elements[hero.element], size or 1)
		rig.model.Parent = game.Workspace
		tick(0.01)
		local sk, o = hero.skills[i], base + V3.new(0, 2.5, 0)
		local shapes = Shapes.make(sk.kind, sk.radius, o, o + V3.new(0, -2.5, -12), E.Random.new(3), sk.len, sk)
		local wind, t0, most = Shapes.delay(sk.kind), E.now, 0
		Fx.blade(rig, sk.kind, shapes, wind, "Hodrek", "w" .. i, true)
		E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, "Hodrek", "s" .. i, true)
		local fell = false
		jolt, rocked = 0, 0
		while E.now - t0 < len do
			tick(1 / 30)
			most = math.max(most, visible())
			local t = E.now - t0 - wind
			if dropAt and t >= dropAt and E.floorY == HIGH then
				check(sk.name .. ": lies on the ground before", hanging() > 0)
				E.floorY = LOWER
				feet += V3.new(0, LOWER - HIGH, 0)
			end
			if lookAt and not fell and t >= lookAt then
				fell = true
				check(sk.name .. ": nothing hangs in the air (" .. hanging() .. ")", hanging() == 0)
			end
		end
		local lim = i == 4 and WAVES or LIMIT
		check(string.format("%s: most visible parts %d of %d", sk.name, most, lim), most <= lim)
		check(string.format("%s: camera moves up to %.2f studs, shaken for %.1f s", sk.name, jolt, rocked), jolt <= CALM[i][1] and rocked <= CALM[i][2])
		check(sk.name .. ": all gone, " .. visible() .. " left", visible() == 0 and Fx.Drop.count() == 0 and Fx.Tide.count() == 0)
		check(sk.name .. ": the bisento is back in the hand", rig.bisMode == "hold" and rig.bisK == 1 and (rig.frames.bis.Position - rig.frames.gripR).Magnitude < 2.5 * rig.scale)
		check(sk.name .. ": camera and colour back", Fx.Cine.idle() and cam.FieldOfView == FOV)
		rig:destroy()
		rig = nil
	end
	cast(1, 10)
	cast(1, 10, nil, nil, hero.size)
	cast(2, 11, 5.1, 6.1)
	cast(3, 10, 2.2, 3.9)
	cast(3, 10, nil, nil, hero.size)
	cast(4, 15)
	cast(4, 15, nil, nil, hero.size)

	local ended = 0
	local wind = Shapes.delay("tsunami")
	local cf0, type0 = cam.CFrame, cam.CameraType
	local function play() Fx.Scene.play({ hero = hero, i = 4, wind = wind, size = hero.size, onEnd = function() ended += 1 end }) end
	play()
	local t0 = E.now
	local most = 0
	-- вся сцена одним кадром: между соседними кадрами камера не прыгает ни местом, ни взглядом. Без тряски, она добавляется отдельно
	local eye0, look0, hop, spin, hopAt = nil, nil, 0, 0, 0
	-- живая вода (Ocean): точки каждый кадр ходят, но за коробку детали не выходят, иначе игра обрежет их или сдвинет
	local Ocean, out, moved, tick0 = Fx.Quake.lev.ocean, 0, {}, 0
	check("living water is built", Ocean.ready == not E.noMesh)
	local function water()
		for i, m in Ocean.nets() do
			local half = m.size / 2
			for _, p in m.em.v do out = math.max(out, math.abs(p.X) - half.X, math.abs(p.Y) - half.Y, math.abs(p.Z) - half.Z) end
			moved[i] = (moved[i] or 0) + (m.em.ver or 0); m.em.ver = 0
		end
	end
	while Fx.Scene.active and E.now - t0 < 14 do
		tick(1 / 30); most = math.max(most, visible())
		tick0 += 1
		if tick0 % 6 == 0 then water() end
		if Fx.Scene.active then
			local c = cam.CFrame
			if eye0 then local d = (c.Position - eye0).Magnitude; if d > hop then hop, hopAt = d, E.now - t0 end; spin = math.max(spin, math.deg(math.acos(math.clamp(c.LookVector:Dot(look0), -1, 1)))) end
			eye0, look0 = c.Position, c.LookVector
		end
	end
	local len = E.now - t0
	check(string.format("scene lasts %.1f s (8.7-9.3)", len), len >= 8.7 and len <= 9.3)
	check(string.format("living water stays inside its box (%.4f), wave, burst and sea all move", out), E.noMesh or out <= 1e-4 and (moved[1] or 0) > 0 and (moved[2] or 0) > 0 and (moved[3] or 0) > 0)
	check(string.format("scene is one shot: camera moves up to %.2f studs (at %.1f s) and turns up to %.1f degrees per frame", hop, hopAt, spin), hop < 2.5 and spin < 6)
	check(string.format("scene: most visible parts %d of %d", most, STAGE), most <= STAGE)
	check("scene over: camera and stage back", ended == 1 and cam.CameraType == type0 and game.Workspace:FindFirstChild("Stage") == nil and (cam.CFrame.Position - cf0.Position).Magnitude < 1)
	for _ = 1, 240 do tick(1 / 30) end
	check("scene over: no effects left", visible() == 0 and Fx.Tide.count() == 0 and cam.FieldOfView == FOV)
	for _, at in { 0.6, 1.8, 2.9, 3.6, 4.9, 6.4, 7.3, 8.6 } do
		local n = ended
		play()
		for _ = 1, at * 30 do tick(1 / 30) end
		Fx.Scene.skip()
		check("skip at " .. at .. " s", not Fx.Scene.active and ended == n + 1 and cam.CameraType == type0)
		for _ = 1, 270 do tick(1 / 30) end
		check("after skip: no effects left (" .. visible() .. ")", visible() == 0 and Fx.Tide.count() == 0 and cam.FieldOfView == FOV)
	end
	-- после всех прерванных сцен вода свободна: следующая ульта снова получит живую, а не запасную
	if not E.noMesh then
		local w, b = Ocean.wave(), Ocean.burst({})
		check("living water is free again", w ~= nil and b ~= nil and Ocean.wave() == nil)
		w.give(); b.give()
		-- рябь идёт по кругу из 64 точек: ровный шаг времени попадал точно на стык, и волна падала с ошибкой (поймал бой с боссом)
		local ok, err = pcall(function()
			for _, dt in { 0.28, 0.28 / 3, 0.056, 0.04, 0.02, 0.05, 1 / 30, 1 / 60 } do
				local q = Ocean.wave()
				for _ = 1, 160 do q.shape(dt, 1, 3) end
				q.give()
			end
		end)
		check("wave survives any time step " .. tostring(err or ""):sub(1, 120), ok)
	end
else
	E.saved = {
		coins = 0, ores = {}, relics = {}, equipped = "Hodrek", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
		heroes = { Rukko = { l = 40, s = 0, r = {} }, Hodrek = { l = 40, s = 0, r = {} } },
	}
	E.run(game.ServerScriptService.Server.Main); E.join()
	E.skinMoves = MODE == "skin" -- части скина идут за суставами, как в игре
	if MODE == "skin" then E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end) end
	for _ = 1, 40 do E.step(0.1) end
	local B, Sh, H = E.req(S.Balance), E.req(S.SkillShapes), E.req(S.Heroes)
	local Mine = E.req(game.ServerScriptService.Server.Mine)
	local Dungeon = E.req(game.ServerScriptService.Server.Dungeon)
	local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
	local ch = E.player.Character
	local root, hum = ch.HumanoidRootPart, ch.Humanoid
	local C2S = game.ReplicatedStorage.C2S
	local log, sent, mine = {}, 0, nil
	local shapes0 = Mine.damageShapes
	Mine.damageShapes = function(self, shapes, ...) mine = self; table.insert(log, { t = E.now, shapes = shapes }); return shapes0(self, shapes, ...) end
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k) if k == "fx" then sent += 1 end end)
	local spot = game.Workspace.Plots.Plot1:GetAttribute("Origin") -- центр своей делянки
	local home = CF.new(spot + V3.new(0, 4, 0))
	root.CFrame = home
	local DT = MODE == "skin" and 1 / 30 or 0.05
	local function run(sec, fn) for _ = 1, math.ceil(sec / DT) do E.step(DT); if fn then fn() end end end
	run(0.5)
	local arm = ch.RightUpperArm

	if MODE == "server" then
		-- Seismic Devastation: кулак, 4 куска пути, взрыв, три волны
		C2S:FireServer("skill", 1, spot); run(3)
		check("punch, path, blast, three waves (" .. #log .. ")", #log == 9)
		run(6)

		-- Maelstrom Crown идёт за игроком
		root.CFrame = home; log = {}
		C2S:FireServer("skill", 2, spot); run(2.2)
		root.CFrame += V3.new(9, 0, 0); run(4)
		check("tornado: 13 hits (" .. #log .. ")", #log == 13)
		check("tornado follows the player", math.abs(log[1].shapes[1].a.X - home.Position.X) < 0.1 and math.abs(log[13].shapes[1].a.X - home.Position.X - 9) < 0.1)
		run(14); root.CFrame = home; log = {}
		C2S:FireServer("skill", 2, spot); run(2.2); C2S:FireServer("equip", "Rukko"); run(4)
		check("tornado: another hero ends it (" .. #log .. ")", #log > 0 and #log < 9)
		C2S:FireServer("equip", "Hodrek"); run(14)

		-- Deepquake: три удара ногой, всё это время стоит, потом свободен
		root.CFrame = home; log = {}
		local n0 = sent
		-- моменты берём из SkillShapes: первый удар с кольцами прошёл, второй прошёл, третий прошёл
		local wind, T = Sh.QuakeWind.tremor, Sh.StompAt
		C2S:FireServer("skill", 3, spot); run(wind + 0.3)
		C2S:FireServer("skill", 1, spot); run(0.15)
		check("deepquake: first stomp, still stands, other skills wait (" .. #log .. ")", hum.WalkSpeed == 0 and sent == n0 + 1 and #log == 3)
		run(T[2])
		check("deepquake: stands until the third stomp (" .. #log .. ")", hum.WalkSpeed == 0 and #log == 6)
		run(T[3] - T[2] + 0.1)
		check("deepquake: walks again after the third stomp", hum.WalkSpeed == B.WalkSpeed)
		run(4)
		check("deepquake: 3 stomps, 3 hits each (" .. #log .. ")", #log == 9)
		check("deepquake: every stomp is wider", log[6].shapes[1].r > log[3].shapes[1].r * 1.2 and log[9].shapes[1].r > log[6].shapes[1].r * 1.2)

		-- Twin Leviathans
		run(24); root.CFrame = home; log = {}; n0 = sent
		C2S:FireServer("skill", 4, spot); run(2.5)
		C2S:FireServer("skill", 1, spot); run(4)
		check("leviathans: stands still, other skills wait", hum.WalkSpeed == 0 and sent == n0 + 1)
		run(5.6)
		check("leviathans: 10 hits, walks again (" .. #log .. ")", #log == 10 and hum.WalkSpeed == B.WalkSpeed)
		local wave = log[4].shapes
		check("leviathans: waves come from both sides", #wave == 2 and (wave[1].a.X - home.Position.X) * (wave[2].a.X - home.Position.X) < 0)
		run(70)
		local made; local new0 = Dungeon.new
		Dungeon.new = function(o) made = new0(o); return made end
		for _, c in mine.cells do
			if c and c.kind == "gate" then
				root.CFrame = CF.new(mine:pos(c.x, c.y, c.z) + V3.new(0, 6, 0)); run(0.2)
				C2S:FireServer("gate", c.k); run(1)
				break
			end
		end
		check("dungeon opened", made ~= nil)
		if made then
			made.curse = function() end -- порча солдата не должна запереть скилл: её проверяет tests/den.luau
			local hp = made.hp
			C2S:FireServer("skill", 3, made.center); run(1.9); made:hurtPlayer(1)
			check("deepquake: safe while charging", made.hp == hp)
			run(2.2); made:hurtPlayer(1)
			check("deepquake: not safe after the last stomp", made.hp < hp or made.done)
			hp = made.hp
			run(3)
			C2S:FireServer("skill", 4, made.center); run(0.3)
			n0 = sent - 1; hp = made.hp
			for _, t in { 0.1, 2.5, 2.6, 2.6, 0.8 } do run(t); made:hurtPlayer(1) end
			check(string.format("leviathans: no damage until the scene ends (hp %s of %s, sent %d)", made.hp, hp, sent - n0), made.hp >= hp)
			run(2.5)
			for _ = 1, 200 do if not made:entering() then break end; run(0.1) end -- ульта могла добить последнюю волну: пока босс выходит, никого не ранить
			hp = made.hp; made:hurtPlayer(1)
			check("damage works again later", made.hp < hp or made.done)
		end
	else
		local Ui = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Ui)
		local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
		local shoulder = arm.RightUpperArmJoint
		local function bent() local _, a = shoulder.Transform:ToAxisAngle(); return math.abs(a) end
		-- модель героя: своя папка в мире, детали клинка видны и на скине
		local function size(at)
			local best, seen = 0, 0
			for _, f in game.Workspace:GetChildren() do
				for _, m in f:GetChildren() do
					if m.ClassName == "Model" and (m.Name == "Rig" or m:FindFirstChildWhichIsA("BasePart")) and m ~= ch then
						for _, p in m:GetChildren() do
							if p:IsA("BasePart") and p.Transparency < 0.5 and (p.CFrame.Position - at).Magnitude < 16 then
								seen += 1
								-- верх по краю детали, а не по середине: у сетки бисенто всего 4 куска
								local c, h = p.CFrame, p.Size / 2
								best = math.max(best, c.Position.Y - at.Y + math.abs(c.RightVector.Y) * h.X + math.abs(c.UpVector.Y) * h.Y + math.abs(c.LookVector.Y) * h.Z)
							end
						end
					end
				end
			end
			return best, seen
		end
		run(0.5)
		-- сколько деталей ждать: сетка (тело из HodrekMesh без старого бисенто и новое из BisentoMesh) или запасное тело (NOMESH=1)
		local Mesh, Arm = E.req(game.ReplicatedStorage.Shared.HodrekMesh), E.req(game.ReplicatedStorage.Shared.BisentoMesh)
		local solid = E.req(game.ReplicatedStorage.Shared.Rig).meshReady({ mesh = "HodrekMesh" })
		check("the body is the one we test: " .. (solid and "mesh" or "simple parts"), solid == not E.noMesh)
		local bisLow, bisHigh, all = 30, 200, 250
		if solid then
			bisLow = #Arm.pieces
			bisHigh, all = bisLow, bisLow
			for _, p in Mesh.pieces do if p.joint ~= "bis" then all += 1 end end
		end
		-- бисенто у настоящей руки скина, и рука в стойке не крутится (раньше набегало 7735 градусов за 3 с)
		local function turns(sec)
			local last, sum = arm.CFrame, 0
			run(sec, function()
				local _, a = (last:Inverse() * arm.CFrame):ToAxisAngle()
				last, sum = arm.CFrame, sum + math.deg(math.min(math.abs(a), 2 * math.pi - math.abs(a)))
			end)
			return sum
		end
		local idle = turns(3)
		check(string.format("own skin: the arm rests in the stance (%.0f degrees in 3 s)", idle), idle < 60)
		local stance = shoulder.Transform
		local function toStance() local _, a = (stance:Inverse() * shoulder.Transform):ToAxisAngle(); return math.abs(a) end
		local top, seen = size(arm.CFrame.Position)
		check(string.format("own skin: the bisento is there (%d parts, top %.1f)", seen, top), seen >= bisLow and seen <= bisHigh and top > Arm.build.tip - 2) -- кисть ниже плеча примерно на 1.5, остальное наклон
		C2S:FireServer("costume", "Hodrek", true); run(0.6)
		local top2, seen2 = size(root.CFrame.Position)
		check(string.format("hero look: the whole giant (%d parts, top %.1f)", seen2, top2), seen2 >= all and top2 > top * 1.4)
		check("hero look: the camera looks higher", hum.CameraOffset.Y > 1.5)
		C2S:FireServer("costume", "Hodrek", false); run(0.6)
		check("skin back, camera back", hum.CameraOffset.Y == 0 and arm.Transparency == 0)
		for i, len in { 4, 8, 7 } do
			root.CFrame = home; run(0.3)
			shoulder.Transform = CF.new(0, 0, 0)
			Ui.onSkill(i)
			local most = 0
			run(len, function() most = math.max(most, bent()) end)
			check(string.format("skill %d: the skin plays the pose (arm turns %.1f)", i, most), most > 0.8)
			run(2); shoulder.Transform = CF.new(0, 0, 0); run(0.3)
			local after = turns(1)
			check(string.format("skill %d: then the hero stance is back and stands still (%.2f, %.0f degrees in 1 s)", i, toStance(), after), toStance() < 0.35 and after < 20)
		end
		root.CFrame = home
		Ui.onSkill(4)
		local double, moved
		run(3, function()
			local st = game.Workspace:FindFirstChild("Stage")
			double = double or st and st:FindFirstChild("Double")
			if double and double.Parent and double:FindFirstChild("RightUpperArm") then moved = double.RightUpperArm.CFrame.Position end
		end)
		check("scene shows a copy of the skin", double ~= nil and moved ~= nil and moved.Y > 5000 and moved.Y < 5008)
		run(9)
		check("scene over", not Fx.Scene.active and game.Workspace:FindFirstChild("Stage") == nil and arm.Transparency == 0)
	end
end
for e in E.errors do bad += 1; print("ERR", e) end
print("quake test", MODE, bad == 0 and "PASS" or "FAIL")
