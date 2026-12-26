-- ТРИ ВОЛИ, то, чего нет в treasures.luau.
-- lune run tests/wills.luau ink     мастер чернил на настоящем сервере: цвет обводки Iron Will, проверка запроса, сохранение, окно
-- lune run tests/wills.luau seer    предвидение: показанные зоны те же, что ударят, рывок уносит в безопасное место на арене.
--                                   И King's Will: удар Morrow сорван, рисунок убран, потом 20 секунд он не поддаётся
-- TOUCH=1: телефон, NOMESH=1: без сеток
local process = require("@lune/process")
local E = require("./env"); E.seed = 7
E.touch = process.env.TOUCH ~= nil
local MODE = process.args[1] or "ink"
E.skipRigs = MODE == "seer"
local game = E.load("DigForHeroes.rbxl")
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local V3, CF, C3 = E.env.Vector3, E.CF, E.env.Color3
if process.env.NOMESH then E.req(S.MeshKit).load = function() end end
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local B = E.req(S.Balance)

if MODE == "ink" then
	E.saved = {
		coins = 0, ores = {}, relics = {}, equipped = "Tazo", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 9, blocks = 0,
		heroes = { Tazo = { l = 30, s = 0, r = {} } }, loot = { iron = true }, worn = { iron = true },
	}
	E.run(Srv.Main)
	local C2S = game.ReplicatedStorage.C2S
	E.join()
	local me = E.player
	E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
	for _ = 1, 40 do E.step(0.1) end
	local Client = game.StarterPlayer.StarterPlayerScripts.Client
	local Data, Fx, Ui, Npcs = E.req(Srv.Data), E.req(Client.Fx), E.req(Client.Ui), E.req(S.Npcs)
	local p = Data.get(me)
	local function run(sec) for _ = 1, math.ceil(sec * 20) do E.step(0.05) end end
	local root = me.Character.HumanoidRootPart
	local base = B.Wills.iron.color
	check("old save gets the default ink", p.ink == base and me:GetAttribute("WillColor") == base)
	check("all ready inks are good colours", (function() for _, c in B.Inks do if B.ink(c, true) ~= c then return false end end return #B.Inks == 12 end)())

	local shop = game.Workspace.Street.Npcs.inker
	check("ink master stands on the plaza, out of the tavern list", shop:GetAttribute("Npc") == "inker" and #Npcs.List == 3 and Npcs.ById.inker == Npcs.Ink)
	C2S:FireServer("willColor", "2BE0FF"); run(0.2)
	check("far from him nothing changes", p.ink == base)
	E.freeze = true
	local spot = shop.CFrame.Position + shop.CFrame.LookVector * 7
	root.CFrame = CF.new(spot.X, spot.Y, spot.Z); run(0.3)
	for _, junk in { 5, {}, true, "", "2BE0F", "2BE0FFF", "ZZZZZZ", "#2BE0F", "2BE0F\n", 0 / 0 } do C2S:FireServer("willColor", junk) end
	C2S:FireServer("willColor"); run(0.2)
	check("junk is refused", p.ink == base)
	C2S:FireServer("willColor", "2be0ff"); run(0.3)
	check("near him the colour is saved in capitals and seen by everyone", p.ink == "2BE0FF" and me:GetAttribute("WillColor") == "2BE0FF")

	-- окно: открывает NPC, краска ставится кнопкой, палец ведёт по квадрату и полосе
	E.sig(shop:FindFirstChildOfClass("ProximityPrompt"), "Triggered"):Fire(me); run(0.3)
	check("talking opens the palette", Ui.open == "ink")
	local gui = me.PlayerGui.DigUi
	local fist = gui:FindFirstChild("InkFist", true)
	local function sum() local t = {}; for _, q in fist:GetChildren() do if q:IsA("BasePart") and q.Material.Name == "Neon" then table.insert(t, q.Color:ToHex():upper()) end end return t end
	local function all(hex) local t = sum(); for _, c in t do if c ~= hex then return false end end return #t > 0 end
	check("fist in the window wears your colour (" .. #sum() .. " pieces)", all("2BE0FF"))
	local box = fist.Parent:FindFirstChildOfClass("TextBox")
	local function paint() for _, b in fist.Parent:GetChildren() do if b:IsA("TextButton") then return b end end return nil end
	check("already painted: the button sleeps", paint().Text == "PAINTED")
	E.sig(gui:FindFirstChild("InkFF4FA8", true), "Activated"):Fire(); run(0.1)
	check("ready ink: preview only, not saved yet", all("FF4FA8") and box.Text == "#FF4FA8" and paint().Text == "PAINT" and p.ink == "2BE0FF")
	E.sig(paint(), "Activated"):Fire(); run(0.4)
	check("PAINT saves it", p.ink == "FF4FA8" and me:GetAttribute("WillColor") == "FF4FA8" and paint().Text == "PAINTED")
	box.Text = "#00ff7f"; E.sig(box, "FocusLost"):Fire(true); run(0.1); check("typed code works", all("00FF7F"))
	box.Text = "nonsense"; E.sig(box, "FocusLost"):Fire(true); run(0.1); check("bad code goes back", box.Text == "#00FF7F" and all("00FF7F"))
	-- кулак над шатром: обводка твоего цвета, когда ты рядом
	local cam = game.Workspace.CurrentCamera
	E.camFixed = true
	cam.CFrame = CF.lookAt(spot + V3.new(0, 6, 0), shop.CFrame.Position); run(0.2)
	local line
	for _, h in Fx.folder:GetChildren() do if h:IsA("Highlight") and h.Adornee and h.Adornee:IsDescendantOf(game.Workspace.Street) then line = h end end
	check("the big fist glows in your colour", line and line.Enabled and line.OutlineColor:ToHex():upper() == "FF4FA8")
	-- сама воля берёт этот цвет
	C2S:FireServer("will", "iron"); run(2)
	local coat
	for _, h in Fx.folder:GetChildren() do if h:IsA("Highlight") and h.Adornee and h.Adornee.Name == "IronWill" then coat = h end end
	check("Iron Will outline has the colour", coat and coat.OutlineTransparency < 0.5 and coat.OutlineColor:ToHex():upper() == "FF4FA8")
	C2S:FireServer("willColor", "5CFF7A"); run(0.4)
	check("and changes at once while it is on", coat and coat.OutlineColor:ToHex():upper() == "5CFF7A")
	root.CFrame = CF.new(0, 1004, 40); run(0.4)
	check("walk away: the window closes", Ui.open == nil)
	E.sig(game:GetService("Players"), "PlayerRemoving"):Fire(me); run(0.5)
	check("the colour is in the save", E.saved.ink == "5CFF7A")
	E.saved.ink = "<b>"; check("broken save falls back", B.ink(E.saved.ink) == base)
else
	E.join()
	local WB, Sh = E.req(Srv.WorldBoss), E.req(S.SkillShapes)
	local C = V3.new(0, 1000, 0)
	local at, sent, casts, guard = C + V3.new(0, 3, 24), {}, {}, nil
	local wb = setmetatable({ boss = { id = 1, pos = C + V3.new(0, 0, -22), alive = true, max = 1e6, hp = 1e6, scale = 6, cd = 1, dir = V3.new(0, 0, 1) }, center = C, R = B.WB.Plaza, phase = 1, rage = false, time = 0, acc = 0, timer = 0, statusAt = 0, fightTime = 0, fightId = 1, state = "fight",
		pending = {}, zones = {}, coming = {}, stay = {}, players = { me = { alive = true, hp = 1e6, max = 1e6, safe = 0 } }, mobs = {}, nextId = 2, dmg = {}, rng = E.Random.new(4), def = B.WBById.morrow,
		hooks = { pos = function() return at end, send = function(_, k, a) if k == "foresee" then table.insert(sent, a) end end, seer = function() return true end, push = function() end, guard = function() return not guard or guard() end } }, WB)
	wb.mobs[1] = wb.boss
	wb.sendAll = function(_, k, _, shapes, _, _, name, tele) if k == "dCast" then table.insert(casts, { shapes = shapes, name = name, at = wb.time + tele }) end end
	local function serve(dt)
		wb.time += dt
		local due, keep = {}, {}
		for _, q in wb.pending do table.insert(q.at <= wb.time + 1e-6 and due or keep, q) end
		wb.pending = keep
		table.sort(due, function(a, b) return a.at < b.at end)
		for _, q in due do q.fn() end
	end
	local function key(v)
		if type(v) ~= "table" then return tostring(v) end
		local t = {}
		for k, x in v do table.insert(t, tostring(k) .. "=" .. key(x)) end
		table.sort(t)
		return "{" .. table.concat(t, ",") .. "}"
	end
	-- 1. показали = ударило. Каждый скилл, каждая фаза, много костей: игрок стоит, босс тоже
	local wrong, n, still = {}, 0, true
	for i, s in B.MorrowSkills do
		for ph = s.from, 3 do for seed = 1, 6 do
			casts, wb.pending, wb.zones, wb.coming = {}, {}, {}, {}
			wb.phase, wb.rage, wb.mobs, wb.shielded = ph, s.id == "edge", { wb.boss }, false
			wb.boss.pos = C + V3.new(0, 0, -22)
			local q = { i = i, seed = seed * 77, target = { key = "me" }, tele = s.tele, t = 0 }
			local dream = wb:dream(q)
			still = still and #wb.pending == 0 and #casts == 0 and #wb.zones == 0
			local t0 = wb.time
			wb.plan = { q, long = 6 }; wb.coming = { q }
			wb:think()
			for _ = 1, 240 do serve(0.05) end
			n += 1
			local got = {}
			for _, c in casts do if next(c.shapes) then table.insert(got, key(c.shapes)) end end
			local want = {}
			for _, z in dream do if next(z.shapes) then table.insert(want, key(z.shapes)) end end
			table.sort(got); table.sort(want)
			if table.concat(got, "|") ~= table.concat(want, "|") then wrong[s.id] = (wrong[s.id] or 0) + 1 end
			for _, z in dream do -- и время то же: сдвиг не больше шага сервера на каждую волну
				local best = 1e9
				for _, c in casts do if key(c.shapes) == key(z.shapes) then best = math.min(best, math.abs(c.at - t0 - z.t)) end end
				if best > 0.6 then wrong[s.id .. " time"] = best end
			end
		end end
	end
	local line = {}
	for k, v in wrong do table.insert(line, k .. " " .. tostring(v)) end
	check("looking ahead does not touch the fight", still)
	check("Seer's Will shows exactly what will hit, " .. n .. " casts of " .. #B.MorrowSkills .. " skills " .. table.concat(line, ", "), #line == 0)

	-- 2. настоящий ход боя, все фазы: прогноз приходит заранее, а рывок уносит из-под удара и не за край
	local rng = E.Random.new(3)
	local dodges, unsafe, out, stuck, spotted, late = 0, 0, 0, 0, 0, 0
	guard = function() -- удар попал: рывок, как в Wills
		local to = wb:refuge(CF.lookAt(at, at + V3.new(rng:NextNumber(-1, 1), 0, rng:NextNumber(-1, 1))))
		if not to then stuck += 1; return true end
		dodges += 1
		if V3.new(to.X - C.X, 0, to.Z - C.Z).Magnitude > B.WB.Plaza - 3.9 or math.abs(to.Y - at.Y) > 0.01 then out += 1 end
		for _, y in wb.zones do if y.at > wb.time - 0.1 and y.at < wb.time + B.Wills.seer.ahead and Sh.hits(y.shapes, to, 0.5, true) then unsafe += 1; break end end
		at = to
		return true
	end
	local think = wb.think
	wb.think = function(self)
		local had = false
		for _, f in sent do had = had or self.plan ~= nil and f.n == self.plan[1].seed end
		if had then spotted += 1 else late += 1 end
		return think(self)
	end
	for ph, part in { 1, (B.WB.Phase2 + B.WB.Phase3) / 2, (B.WB.Phase3 + B.WB.Rage) / 2, B.WB.Rage * 0.8 } do
		wb.pending, wb.zones, casts, sent, wb.shielded = {}, {}, {}, {}, false
		wb.mobs, wb.boss.free = { wb.boss }, nil
		wb:forget(); wb.boss.hp, wb.boss.cd, wb.boss.busy = 1e6 * part, 1.8, nil
		for _ = 1, 1400 do
			wb:step(0.05)
			for id, m in table.clone(wb.mobs) do if m ~= wb.boss then wb.mobs[id] = nil; wb:shield() end end
			if rng:NextNumber() < 0.02 then local a = rng:NextNumber(0, 6.28); at = C + V3.new(math.cos(a), 0, math.sin(a)) * rng:NextNumber(12, B.WB.Plaza - 8) + V3.new(0, 3, 0) end
		end
	end
	wb.think = nil
	check("forecast comes before the combo (" .. spotted .. " seen, " .. late .. " not)", spotted > 25 and late <= 1)
	check("blink lands in a safe place (" .. dodges .. " blinks, unsafe " .. unsafe .. ", nowhere to go " .. stuck .. ")", dodges > 40 and unsafe <= dodges * 0.03 and stuck <= dodges * 0.03)
	check("blink never leaves the arena", out == 0)

	-- 3. King's Will по Morrow
	wb.phase, wb.rage, wb.pending, wb.zones, casts, wb.boss.free, wb.guardTill = 2, false, {}, {}, {}, nil, nil
	wb:think(); serve(0.05); serve(0.05)
	check("a blow is on its way", #wb.pending > 0)
	local hp = wb.players.me.hp
	local ids, wait = wb:freeze(5)
	check("King's Will breaks it", table.find(ids, 1) ~= nil and wait == nil and #wb.pending == 0 and #wb.zones == 0 and #wb.coming == 0 and wb.plan == nil)
	check("he stands for 5 s", math.abs(wb.boss.busy - wb.time - 5) < 0.01)
	local _, again = wb:freeze(5)
	check("then he resists for " .. B.Wills.king.rest .. " s", again ~= nil and math.abs(again - 5 - B.Wills.king.rest) < 0.1 and wb.players.me.hp == hp)
	wb.time += 5 + B.Wills.king.rest + 0.1
	check("and gives in again after that", table.find((wb:freeze(5)), 1) ~= nil)
end
print("wills " .. MODE .. (bad == 0 and " PASS" or " FAIL " .. bad))
