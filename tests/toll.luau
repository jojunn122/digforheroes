-- TOLM: скиллы меча. lune run tests/toll.luau server   настоящий данж: удар по стойке гаснет, ответ сильнее, рывок и ульта бьют вовремя
-- lune run tests/toll.luau fx       эффекты вперёд, наискосок и вниз: нет ошибок, всё убирается, деталей на пике в меру. TOUCH=1: телефон, NOMESH=1: без сеток
local process = require("@lune/process")
local E = require("./env"); E.seed = 7
local MODE = process.args[1] or "fx"
E.touch = process.env.TOUCH ~= nil
E.skipRigs = MODE == "server"
local game = E.load("DigForHeroes.rbxl")
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local V3, CF = E.env.Vector3, E.CF
if process.env.NOMESH then E.req(S.MeshKit).load = function() end end
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local function run(t) for _ = 1, math.max(1, math.floor(t * 20 + 0.5)) do E.step(0.05) end end
local Sh, B, Heroes = E.req(S.SkillShapes), E.req(S.Balance), E.req(S.Heroes)
local WHO = process.args[2] or "Tolm" -- те же проверки для другого меча: fx Neva, server Neva
local hero = Heroes.ById[WHO]

if MODE == "server" then
	E.saved = { coins = 0, ores = {}, relics = {}, equipped = WHO, rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 9, blocks = 0, heroes = { [WHO] = { l = 10, s = 0, r = {} } } }
	E.run(Srv.Main); E.join()
	E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
	run(3)
	local C2S, S2C = game.ReplicatedStorage.C2S, game.ReplicatedStorage.S2C
	local bells = 0
	E.sig(S2C, "OnClientEvent"):Connect(function(k) if k == "parry" then bells += 1 end end)
	if WHO == "Tolm" then -- вперёд: пол под героем цел. Вниз: копает и под собой
		local Mine, stood = E.req(game.ServerScriptService.Server.Mine), {}
		local was = Mine.damageShapes
		Mine.damageShapes = function(m, shapes, dmg, out, tally, stand, ahead)
			table.insert(stood, { stand = stand, ahead = ahead })
			return was(m, shapes, dmg, out, tally, stand, ahead)
		end
		local at = E.player.Character.HumanoidRootPart.CFrame.Position
		for _, i in { 1, 4 } do
			for _, way in { { "forward", V3.new(0, -3, -30), true }, { "down", V3.new(0, -12, -1), false } } do
				stood = {}; C2S:FireServer("skill", i, at + way[2]); run(42)
				local ok = #stood > 1
				for _, x in stood do ok = ok and (x.stand ~= nil) == way[3] and (x.ahead ~= nil) == way[3] end
				check(string.format("skill %d %s: the floor under him %s (%d)", i, way[1], way[3] and "stays" or "breaks", #stood), ok)
			end
		end
		Mine.damageShapes = was
		-- вперёд рвёт только перед ним: рядом и сзади ни одного блока, а впереди много
		for _, i in { 1, 4 } do
			local sk, front, back = hero.skills[i], 0, 0
			for _, to in { V3.new(0, -3, -12), V3.new(0, -3, -40), V3.new(20, -3, -20) } do
				local o = V3.new(0, 3, 0)
				local shapes = Sh.make(sk.kind, sk.radius, o, o + to, E.Random.new(1), sk.len, sk)
				local stand, ahead = Sh.stand(sk.kind, o, shapes)
				for x = -8, 8 do for y = -3, 2 do for z = -8, 8 do
					local p = V3.new(x * 6, y * 6 - 3, z * 6)
					if Sh.hits(shapes, p, 1, false) and not Sh.spared(stand, ahead, p) then
						if x * to.X + z * to.Z > 0 then front += 1 else back += 1 end
					end
				end end end
			end
			check(string.format("skill %d: digs only ahead (%d ahead, %d beside and behind)", i, front, back), front > 30 and back == 0)
		end
	end
	local made = require("./enter")(E, game, Heroes.ById.Skarn)
	made.curse = function() end
	run(3)
	local log = {}
	made.skill = function(_, shapes, dmg) table.insert(log, { t = E.now, dmg = dmg, n = #shapes, shapes = shapes }) end
	made.maxHp, made.hp = 1e6, 1e6
	-- остальное в зале не мешает мерить: мобы не бьют
	made.step = function() end
	run(40)
	if WHO == "Korrag" then -- тяжёлый меч: сначала удар, потом земля догоняет
		for i, e in { { "breaker", 2, Sh.BreakHit }, { "sunder", 6, Sh.ToothGap * 5 }, { "uproot", 4, Sh.WaveGap * 3 }, { "warpath", 4, Sh.PathEnd - Sh.PathRow[1] } } do
			log = {}; C2S:FireServer("skill", i, made.center + V3.new(0, 0, -20)); run(5)
			check(string.format("%s: %d hits", e[1], #log), #log == e[2])
			if #log == e[2] then check(e[1] .. ": the ground follows in time", math.abs(log[#log].t - log[1].t - e[3]) < 0.11) end
			run(20)
		end
		print("toll test " .. (bad == 0 and "PASS" or "FAIL"))
		return
	end
	if WHO == "Neva" then -- каждый скилл: заморозила, пауза, лёд лопнул
		for i, e in { { "rime", 4 }, { "pillar", 2, Sh.PillarBreak - Sh.PillarUp }, { "waltz", 2, Sh.WaltzBreak }, { "whiteout", 4, Sh.SnowBreak - Sh.SnowRing[1] } } do
			log = {}; C2S:FireServer("skill", i, made.center + V3.new(0, 0, -20)); run(5)
			check(string.format("%s: %d hits", e[1], #log), #log == e[2])
			if e[3] and #log == e[2] then check(e[1] .. ": the ice shatters in time", math.abs(log[#log].t - log[1].t - e[3]) < 0.11) end
			if #log > 2 then check(e[1] .. ": the last hit is the biggest", log[#log].dmg > log[1].dmg * 3) end
			run(20)
		end
		print("toll test " .. (bad == 0 and "PASS" or "FAIL"))
		return
	end
	local delay = Sh.delay("answer")
	local function answer(at)
		run(20); log = {}
		local hp, n = made.hp, bells
		C2S:FireServer("skill", 3, made.center); run(0.05)
		local t = 0.05
		if at then run(at - t); made:hurtPlayer(100); made:hurtPlayer(100) end
		local lost = hp - made.hp
		run(3)
		return lost, log, bells - n
	end
	local _, plain = answer()
	check("answer: two hits, right after the wait (" .. #plain .. ")", #plain == 2 and math.abs(plain[2].t - plain[1].t - Sh.AnswerLag) < 0.11)
	local lost, loud, rang = answer(delay + 0.3)
	check("answer: a hit on the stance does no damage (" .. lost .. ")", lost == 0)
	check("answer: the parry shows once for everybody (" .. rang .. ")", rang == 1)
	check(string.format("answer: strikes back x%.2f", loud[1].dmg / plain[1].dmg), math.abs(loud[1].dmg / plain[1].dmg - B.Answer) < 0.01 and math.abs(loud[2].dmg / plain[2].dmg - B.Answer) < 0.01)
	local early, l2 = answer(0.1)
	check("answer: too early, the hit goes through (" .. early .. ")", early > 0 and math.abs(l2[1].dmg - plain[1].dmg) < 1e-6)
	run(20)
	local hp = made.hp; made:hurtPlayer(100)
	check("no stance, full damage", hp - made.hp == 100)
	-- рывок: сначала пробил дорогу, удар позже. Ульта: линия, тишина, раскрытие
	log = {}; C2S:FireServer("skill", 2, made.center + V3.new(0, 0, -12)); run(3)
	check("breath: the cuts flash later (" .. #log .. ")", #log == 2 and math.abs(log[2].t - log[1].t - Sh.HushT) < 0.11 and log[2].dmg > log[1].dmg)
	log = {}; C2S:FireServer("skill", 4, made.center + V3.new(0, 0, -20)); run(5)
	check("celest: tears a path, then one blast (" .. #log .. ")", #log == 4 and log[4].dmg > log[1].dmg * 8 and log[4].shapes[1].boom and not log[3].shapes[1].boom)
	check(string.format("celest: flies %.2f s", #log == 4 and log[4].t - log[1].t or -1), #log == 4 and log[4].t - log[1].t < 0.5)
	log = {}; run(8); C2S:FireServer("skill", 1, made.center + V3.new(0, 0, -20)); run(4)
	check("toll: flies and bursts at the end (" .. #log .. ")", #log == 5 and log[5].dmg > log[1].dmg * 2)
else
	E.run(Srv.Main); E.join()
	E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
	run(3)
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local Rig = E.req(S.Rig)
	local top = E.touch and 380 or 1100
	local folder = game.Workspace.Fx
	local function seen() local n = 0; for _, q in folder:GetDescendants() do if q:IsA("BasePart") and q.Transparency < 0.98 and q.CFrame.Position.Y < 5000 then n += 1 end end; return n end
	local feet = CF.new(0, 1000, 0)
	for i, sk in hero.skills do
		for _, to in { V3.new(0, -3, -26), V3.new(0, -9, -11), V3.new(0, -20, 0) } do
			local nums = B.HeroSkills[WHO][i]
			local o = feet.Position + V3.new(0, 3, 0)
			local shapes = Sh.make(sk.kind, nums.radius, o, o + to, E.Random.new(2), nums.len, nums)
			local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
			for _, q in rig.parts do q.Parent = game.Workspace end
			local function pose() for k, cf in rig:step(0.05, feet, 0) do rig.parts[k].CFrame = cf end end
			local wind = Sh.delay(sk.kind)
			local before, most = seen(), 0
			pose()
			Fx.blade(rig, sk.kind, shapes, wind, WHO, "w" .. i, true)
			E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, WHO, "s" .. i, true)
			if sk.kind == "answer" then E.task.delay(wind + 0.3, function() Fx.Toll.guarded(rig, V3.new(0, 1000, -20)) end) end
			for _ = 1, sk.kind == "reckon" and 215 or 70 do pose(); E.step(0.05); most = math.max(most, seen() - before) end
			run(4)
			check(string.format("%s to %d,%d: at most %d parts, %d left", sk.kind, to.Y, to.Z, most, seen() - before), most > 8 and most <= top and seen() - before <= 0)
			rig:destroy(); run(0.1)
		end
	end
end
-- ЗВУК Azure Slash: заряд, разряды, удар, полёт по кругу до самого взрыва, взрыв, хвост. own: вместо сборки вписаны свои записи
if MODE == "fx" and WHO == "Tolm" then
	local Fx, Rig, Sounds = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx), E.req(S.Rig), E.req(S.Sounds)
	local function cast()
		local list, sound, loop, fade, t0 = {}, Fx.heroSound, Fx.heroLoop, Fx.fadeLoop, E.now
		local function note(key) if Sounds.Hero.Tolm[key] then table.insert(list, { k = key, t = E.now - t0 }) end end
		Fx.heroSound = function(id, key, ...) note(key); return sound(id, key, ...) end
		Fx.heroLoop = function(id, key, ...) note(key); return loop(id, key, ...) end
		Fx.fadeLoop = function(l, t) table.insert(list, { k = "fade", t = E.now - t0, n = #l }); return fade(l, t) end
		local feet, sk, nums = CF.new(0, 1000, 0), hero.skills[1], B.HeroSkills.Tolm[1]
		local o = feet.Position + V3.new(0, 3, 0)
		local shapes = Sh.make(sk.kind, nums.radius, o, o + V3.new(0, -3, -60), E.Random.new(2), nums.len, nums)
		local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
		for _, q in rig.parts do q.Parent = game.Workspace end
		local wind = Sh.delay(sk.kind)
		for k, cf in rig:step(0.05, feet, 0) do rig.parts[k].CFrame = cf end
		Fx.blade(rig, sk.kind, shapes, wind, "Tolm", "w1", true)
		E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, "Tolm", "s1", true)
		for _ = 1, 70 do for k, cf in rig:step(0.05, feet, 0) do rig.parts[k].CFrame = cf end; E.step(0.05) end
		rig:destroy()
		Fx.heroSound, Fx.heroLoop, Fx.fadeLoop = sound, loop, fade
		local names, at = {}, {}
		for _, e in list do table.insert(names, e.k); at[e.k] = at[e.k] or e.t end
		return table.concat(names, " "), at, wind, Sh.tollFly(shapes[1].far)
	end
	local names, at, wind, fly = cast()
	print("   ", names, string.format("blast at %.2f", at.b1 or -1))
	check("sound: charge, four sparks, swing, flight, blast, three sparks", select(2, names:gsub("k1", "")) == 4 and select(2, names:gsub("t1", "")) == 3 and at.w1 and at.s1 and at.f1 and at.fade and at.b1)
	check("sound: the blast lands with the picture", at.b1 and math.abs(at.b1 - wind - fly) < 0.16 and math.abs(at.fade - at.b1) < 0.06)
	for _, d in Sounds.Hero.Tolm do for _, one in d.id and { d } or d do check("sound: " .. one.id .. " has a number", Sounds.Lib[one.id] ~= nil) end end
	for name in { azureCharge = 1, azureSwing = 1, azureFly = 1, azureBlast = 1 } do Sounds.Own[name] = "rbxassetid://1" end
	Sounds.adopt()
	local own = cast()
	-- Celestial Annihilation: те же шаги своими ключами, взрыв ровно один
	local list, sound = {}, Fx.heroSound
	Fx.heroSound = function(_, key) list[key] = (list[key] or 0) + 1 end
	local sk, nums, o = hero.skills[4], B.HeroSkills.Tolm[4], V3.new(0, 1003, 0)
	local shapes, wind = Sh.make(sk.kind, nums.radius, o, o + V3.new(0, -3, -60), E.Random.new(2), nums.len, nums), Sh.delay(sk.kind)
	local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
	for _, q in rig.parts do q.Parent = game.Workspace end
	local turned = 0
	for k, cf in rig:step(0.05, CF.new(0, 1000, 0), 0) do rig.parts[k].CFrame = cf end
	Fx.blade(rig, sk.kind, shapes, wind, "Tolm", "w4", true)
	E.task.delay(wind, Fx.burst, shapes, Heroes.Elements[hero.element], sk.kind, "Tolm", "s4", true)
	for _ = 1, 100 do
		for k, cf in rig:step(0.05, CF.new(0, 1000, 0), 0) do rig.parts[k].CFrame = cf end
		turned = math.max(turned, math.abs(math.deg(math.atan2(rig.frames.torso.LookVector.X, -rig.frames.torso.LookVector.Z))))
		E.step(0.05)
	end
	rig:destroy(); Fx.heroSound = sound
	check(string.format("celest: the body really turns round (%d degrees)", turned), turned > 165)
	check("celest: one blast, sparks before and after", list.b4 == 1 and list.w4 == 1 and list.s4 == 1 and list.k4 == 6 and list.t4 == 4)
	check("sound: own recordings replace the mix: " .. own, not own:find("k1") and not own:find("t1") and Sounds.Hero.Tolm.b1.id == "rbxassetid://1")
end
local errs = 0; for _ in E.errors do errs += 1 end
check("no errors", errs == 0)
print("toll test " .. (bad == 0 and "PASS" or "FAIL"))
