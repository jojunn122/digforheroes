-- Бот проходит игру сам. Аргументы: секунды игры, dodge|nododge, prof|x, номер сида, live|x, герой (по желанию: в игре остаётся только он)
-- START=3: начать сразу с мира 3, герой с потолком уровня прошлого мира, его реликвиями и STARS звёздами (по умолчанию как номер мира).
-- FRESH=1 вместе с START=2: игрок прыгнул в мир кнопкой TEST, у него один Bozzo 1 уровня и ничего больше. Худший старт, он тоже должен быть честным.
-- DEPTH=0: выйти сразу, как пройден мир, с которого начали.
-- WALLS=1: бот сначала выбивает кулаком всю руду, до которой достаёт, и только потом копает вниз. Так играет тот, кто собирает на реликвии.
-- live: грубая модель живого игрока. Числа в LIVE - это предположение, на людях их не мерили.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local E = require("./env")
CF = E.CF
local LIMIT, DODGE = tonumber(process.args[1]) or 600, process.args[2] ~= "nododge"
local lost = 0 -- поражений подряд: после двух живой игрок ломает вход и копает дальше, а не бьётся в ту же стену
local LIVE = process.args[5] == "live" and {
	dig = 0.65, -- доля времени, когда игрок копает, а не ходит и не смотрит по сторонам
	skill = 1.5, -- раз в столько секунд вспоминает про скиллы
	think = 10, -- раз в столько секунд открывает прокачку
	react = 0.4, -- через столько секунд замечает красную зону
	pause = 10, -- смотрит награду после данжа
	walk = 30, -- дорога к Кузнецу и обратно
} or nil
E.skipRigs = true
E.seed = tonumber(process.args[4]) or 0
local game = E.load(require("@lune/process").env.PLACE or "DigForHeroes.rbxl") -- PLACE=файл.rbxl: другая сборка
if process.args[6] then
	local L = E.req(game.ReplicatedStorage.Shared.Heroes).List
	for i = #L, 1, -1 do if L[i].id ~= process.args[6] then table.remove(L, i) end end
end
local START = tonumber(process.env.START)
if START then
	local Sh = game.ReplicatedStorage.Shared
	local id, r = process.args[6] or "Bozzo", {}
	for _, slot in E.req(Sh.Relics).Slots do r[slot] = START > 1 and slot .. (START - 1) or nil end
	local best = { 0, 0, 0, 0, 0 }; for i = 1, START - 1 do best[i] = 600 end
	local fresh = process.env.FRESH and { Bozzo = { l = 1, s = 0, r = {} } }
	E.saved = { rolled = true, world = START, unlocked = START, best = best, cleared = START > 1 and 9 or 0, equipped = fresh and "Bozzo" or id,
		heroes = fresh or { [id] = { l = START > 1 and E.req(Sh.Balance).levelCap(START - 1) or 1, s = tonumber(process.env.STARS) or math.min(START, 5), r = r, sig = START > 1 and START - 1 or nil } } }
end
-- лучи игры видят настоящие блоки и стены шахты: без этого рывок героя проезжал сквозь породу и застревал за краем
local Mine, mine = E.req(game.ServerScriptService.Server.Mine), nil
local mine0 = Mine.new
Mine.new = function(...) mine = mine0(...); return mine end
E.run(game.ServerScriptService.Server.Main)
-- стен арены в имитации нет: бот сам держится внутри, как держала бы стена
E.join()
local C = game.StarterPlayer.StarterPlayerScripts.Client
E.task.spawn(function() E.run(C.Main) end)
local DT = 0.1
local function run(t) for _ = 1, math.ceil(t / DT) do E.step(DT) end end
run(2)
local Ui = E.req(C.Ui)
local gui = E.player:FindFirstChild("PlayerGui")
local function vis(i) while i and i ~= gui do if i:IsA("GuiObject") and not i.Visible then return false end; i = i.Parent end; return true end
local function click(text)
	for _, b in gui:GetDescendants() do
		if b:IsA("TextButton") and b.Text:find(text, 1, true) and vis(b) then E.sig(b, "Activated"):Fire(); return true end
	end
	return false
end
if not START then
	assert(click("SUMMON YOUR HERO"), "no summon button"); run(12)
	assert(click("START DIGGING"), "no start button")
end
local autoOn = false
local setAuto = Ui.setAuto
function Ui.setAuto(on) autoOn = on; setAuto(on) end
Ui.onAuto()
local restUntil, nextSkill = 0, 0
local S = game.ReplicatedStorage
local H, B, R = E.req(S.Shared.Heroes), E.req(S.Shared.Balance), E.req(S.Shared.Relics)
-- арена данжа круглая: бот двигается записью CFrame, стен для него нет, поэтому держим его внутри сами (1 студ: половина тела)
local EDGE, arena = E.req(game.ServerScriptService.Server.Dungeon).ARENA / 2 - 1, nil
local function inside(q)
	if not arena then return q end
	local d = V3.new(q.X - arena.X, 0, q.Z - arena.Z)
	return d.Magnitude > EDGE and V3.new(arena.X, q.Y, arena.Z) + d.Unit * EDGE or q
end
E.floorAt = function(q)
	if arena and (q - arena).Magnitude < 300 then return V3.new(q.X - arena.X, 0, q.Z - arena.Z).Magnitude > EDGE + 1 and arena.Y + 60 or arena.Y end
	local x, _, z = mine:cellAt(q)
	return (x < 0 or z < 0 or x > 8 or z > 8) and mine.org.Y or mine:floorAt(q).Y
end
local got = {}
local pilot = require("./pilot")(E, S.Shared, not DODGE and 1e9 or LIVE and LIVE.react or 0, inside)
local REACH = E.req(S.Shared.Config).Reach
E.sig(S.S2C, "OnClientEvent"):Connect(function(k, a, b, c, d, e, f)
	pilot.hear(k, a, b, c, d, e, f)
	if k == "dStart" then arena = a.center end
	if k == "broke" then for _, q in b do if q[3] then got[q[3]] = (got[q[3]] or 0) + (q[4] or 1) end end end
	if k == "dEnd" then lost = a and 0 or lost + 1; if LIVE then restUntil = E.now + LIVE.pause end; print(string.format("  %.0fs dungeon %s %s(%s) %s", E.now, a and "WIN" or "LOSE", b, H.rarity(b).name, tostring(c or ""))) end
	if k == "worldClear" and process.env.DEPTH and a >= (START or 1) then LIMIT = E.now end
	if k == "worldClear" then print(string.format("=== %.0fs (%.1f min) WORLD %d CLEAR", E.now, E.now / 60, a)) end
end)
local dbg
local nextThink, lastLog = 0, -1
local wall, nextW = os.clock(), 0
while E.now < LIMIT do
	if process.args[3] == "prof" and E.now > nextW then nextW = E.now + 50; print(string.format('   [wall %.1f sim %.0f queue %d inst %d rigs %d fx %d blocks %d]', os.clock() - wall, E.now, #E.q, #game.Workspace:GetDescendants(), #game.Workspace.Rigs:GetChildren(), #game.Workspace.Fx:GetChildren(), #game.Workspace.Plots.Plot1.Blocks:GetChildren())) end
	E.step(DT)
	local s = Ui.state
	local root = E.player.Character:FindFirstChild("HumanoidRootPart")
	local hum = E.player.Character:FindFirstChildOfClass("Humanoid") -- скорость ставит сервер: 0 посреди скилла, меньше в луже
	local inD = E.player:GetAttribute("InDungeon")
	-- скиллы летят в курсор: в данже бот наводится на ближайшего врага, как игрок
	E.cursor = inD and E.mobPos and E.mobPos(root.CFrame.Position) or nil
	if not LIVE then
		for i = 1, 4 do Ui.onSkill(i) end
	else
		if E.now >= nextSkill and (inD or autoOn) then nextSkill = E.now + LIVE.skill; for i = 1, 4 do Ui.onSkill(i) end end
		-- вне данжа копает часть каждых 20 секунд, остальное время ходит
		local dig = E.now >= restUntil and E.now % 20 < 20 * LIVE.dig
		if not Ui.busy and autoOn ~= (inD or dig) then Ui.onAuto() end
	end
	if inD then
		if process.env.WALLS and not autoOn and not Ui.busy then Ui.onAuto() end -- руду выбивал с выключенным автоударом, а в бою он нужен
		local pos = root.CFrame.Position
		local best, bd
		for _, r in game.Workspace.Rigs:GetChildren() do end
		local want
		want = pilot.go(pos, E.mobPos and E.mobPos(pos))
		if want then
			local d = want - pos; d = V3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.5 then root.CFrame = CF.new(inside(pos + d.Unit * math.min(hum.WalkSpeed * DT, d.Magnitude))) end
		end
	else table.clear(pilot.zones)
		if process.env.WALLS and E.now >= restUntil then
			-- ближайшая руда, до которой достаёт рука
			local best, bd
			for _, b in game.Workspace.Plots.Plot1.Blocks:GetChildren() do
				if b:GetAttribute("ore") then
					local d = (b.CFrame.Position - root.CFrame.Position).Magnitude
					if d <= REACH and (not bd or d < bd) then best, bd = b, d end
				end
			end
			if best then S.C2S:FireServer("hit", best:GetAttribute("k")) end
			if not Ui.busy and autoOn == (best ~= nil) then Ui.onAuto() end
		end
		if root.CFrame.Position.Y > 1001 then -- наверху: встаёт над своей шахтой и падает в неё
			local o, at = game.Workspace.Plots.Plot1:GetAttribute("Origin"), root.CFrame.Position
			if math.abs(at.X - o.X) > 1 or math.abs(at.Z - o.Z) > 1 or at.Y < 1005 and not E.deep then root.CFrame = CF.new(o.X, o.Y + 6, o.Z) end
			if s and s.best[s.world] > 40 then E.deep = true end -- шахта глубже, чем видно сверху
		end
	end
	if E.now > nextThink then
		nextThink = E.now + (LIVE and LIVE.think or 1)
		if click("AWESOME") then run(0.3) end
		if not inD then
			local pw, need = B.power(s.equipped, s.heroes[s.equipped], s.world), 0
			for _, l in gui:GetDescendants() do if l:IsA("TextLabel") and l.Text:find("Recommended") and vis(l) then local n, u = l.Text:match("Recommended ([%d%.]+)(%a*)"); need = tonumber(n) * (({ K = 1e3, M = 1e6 })[u] or 1) end end
			if (pw < need * 0.45 or lost >= 2 and pw < need * 1.1) and click("BREAK IT") then lost = 0; run(0.4) elseif need > 0 and click("ENTER") then run(0.4) end
			if click("FLY THERE") then run(1); if not autoOn then Ui.onAuto() end end
			local eq = s.equipped
			local bestId, bp = eq, 0
			for id, e in s.heroes do local p = H.rarity(id).base * (1 + B.StarPower * e.s) * (id == eq and 1.7 or 1) * B.heroOld(id, s.world); if p > bp then bestId, bp = id, p end end
			if bestId ~= eq then S.C2S:FireServer("equip", bestId) end
			S.C2S:FireServer("level", bestId, "max"); S.C2S:FireServer("best", bestId)
			-- крафт только у Кузнеца: бот подходит к нему на миг и возвращается
			local want = {}
			for _, r in R.List do
				local ok = r.world <= s.unlocked
				for _, c in r.cost do if (s.ores[c.ore] or 0) < c.n then ok = false end end
				local e = s.heroes[bestId]; local cur = e.r[r.slot] and R.ById[e.r[r.slot]].bonus or 0
				if ok and r.bonus > cur then table.insert(want, r.id) end
			end
			do
				local h, lv = H.ById[bestId], (s.heroes[bestId].sig or 0) + 1
				local ok = not process.env.NOSIG and R.Sig[bestId] and lv <= R.SigMax and R.sigWorld(h, lv) <= s.unlocked
				for _, c in ok and R.sigCost(h, lv) or {} do if (s.ores[c.ore] or 0) < c.n then ok = false end end
				if ok then table.insert(want, "sig:" .. bestId) end
			end
			if #want > 0 and not E.player:GetAttribute("InDungeon") then
				local back = root.CFrame; root.CFrame = game.Workspace.Street.Npcs.smith.CFrame + V3.new(0, 0, 3)
				for _, id in want do local h = id:match("^sig:(.+)"); S.C2S:FireServer(h and "sig" or "craft", h or id) end
				print(string.format("  %5.0fs craft %s", E.now, table.concat(want, ",")))
				run(0.2); root.CFrame = back
				if LIVE then restUntil = E.now + LIVE.walk end
			end
		end
		if not inD and not Ui.open and E.now > (dbg or 0) then dbg = E.now + 1 end
		local d = (s.world - 1) * 10 + math.floor(s.best[s.world] / 10)
		if d ~= lastLog then
			lastLog = d
			local e = s.heroes[s.equipped]
			local nh = 0; for _ in s.heroes do nh += 1 end
			print(string.format("%5.0fs W%d %3dm  %s L%d *%d  power %.3g  blockhp %.3g  coins %.3g heroes %d cleared %d", E.now, s.world, s.best[s.world], s.equipped, e.l, e.s, B.power(s.equipped, e, s.world), B.blockHp(s.world, s.best[s.world]), s.coins, nh, s.cleared))
		end
	end
end
do -- сколько руды собрано по мирам и сколько блоков сломано: по этому подбирают Balance.OreChance
	local p, line = E.req(game.ServerScriptService.Server.Data).get(E.player), {}
	for w, world in E.req(S.Shared.Worlds).List do
		local t = {}
		for i, o in world.ores do t[i] = got[o.id] or 0 end
		if w <= p.unlocked then table.insert(line, "W" .. w .. " " .. table.concat(t, "/")) end
	end
	-- wall: руда, которую видно в стенах, но бот её не тронул. Живой игрок копает и её
	local wall = 0
	for _, b in game.Workspace.Plots.Plot1.Blocks:GetChildren() do if b:GetAttribute("ore") then wall += 1 end end
	print("blocks", p.blocks, "ores", table.concat(line, "  "), "wall", wall)
end
print("errors", (function() local n = 0 for _ in E.errors do n += 1 end return n end)(), "traffic/s", E.traffic / E.now, "instances", #game:GetDescendants())
