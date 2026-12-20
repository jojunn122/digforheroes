-- Бот проходит игру сам. Аргументы: секунды игры, dodge|nododge, prof|x, номер сида
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V3, CF = roblox.Vector3, roblox.CFrame
local E = require("./env")
CF = E.CF
local LIMIT, DODGE = tonumber(process.args[1]) or 600, process.args[2] ~= "nododge"
E.skipRigs = true
E.seed = tonumber(process.args[4]) or 0
local game = E.load("DigForHeroes.rbxl")
E.run(game.ServerScriptService.Server.Main)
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
assert(click("SUMMON YOUR HERO"), "no summon button"); run(12)
assert(click("START DIGGING"), "no start button")
Ui.onAuto()
local S = game.ReplicatedStorage
local H, B, R = E.req(S.Shared.Heroes), E.req(S.Shared.Balance), E.req(S.Shared.Relics)
local zones = {}
E.sig(S.S2C, "OnClientEvent"):Connect(function(k, a, b, c, d, e, f)
	if k == "dCast" then table.insert(zones, { b, E.now + f }) end
	if k == "dEnd" then print(string.format("  %.0fs dungeon %s %s(%s) %s", E.now, a and "WIN" or "LOSE", b, H.rarity(b).name, tostring(c or ""))) end
	if k == "worldClear" then print(string.format("=== %.0fs (%.1f min) WORLD %d CLEAR", E.now, E.now / 60, a)) end
end)
local dbg
local nextThink, lastLog, lost = 0, -1, 0
local wall, nextW = os.clock(), 0
while E.now < LIMIT do
	if process.args[3] == "prof" and E.now > nextW then nextW = E.now + 50; print(string.format('   [wall %.1f sim %.0f queue %d inst %d rigs %d fx %d blocks %d]', os.clock() - wall, E.now, #E.q, #game.Workspace:GetDescendants(), #game.Workspace.Rigs:GetChildren(), #game.Workspace.Fx:GetChildren(), #game.Workspace.Plots.Plot1.Blocks:GetChildren())) end
	E.step(DT)
	local s = Ui.state
	local root = E.player.Character:FindFirstChild("HumanoidRootPart")
	local inD = E.player:GetAttribute("InDungeon")
	Ui.onSkill(1); Ui.onSkill(2)
	if inD then
		local pos = root.CFrame.Position
		local best, bd
		for _, r in game.Workspace.Rigs:GetChildren() do end
		local want
		for i = #zones, 1, -1 do if zones[i][2] < E.now then table.remove(zones, i) end end
		if DODGE and zones[1] then
			local Sh = E.req(S.Shared.SkillShapes)
			if Sh.hits(zones[1][1], pos, 1, true) then
				local dd
				for a = 0, 15 do for _, r in { 6, 12, 18, 24 } do
					local q = pos + V3.new(math.cos(a / 8 * math.pi) * r, 0, math.sin(a / 8 * math.pi) * r)
					if not Sh.hits(zones[1][1], q, 1.5, true) and (not dd or r < dd) then want, dd = q, r end
				end end
			else want = pos end
		end
		if not want and E.mobPos then want = E.mobPos(pos) end
		if want then
			local d = want - pos; d = V3.new(d.X, 0, d.Z)
			if d.Magnitude > 0.5 then root.CFrame = CF.new(pos + d.Unit * math.min(22 * DT, d.Magnitude)) end
		end
	else zones = {}
		if root.CFrame.Position.Y > 1001 then local m = E.player and game.Workspace.Plots.Plot1 ; root.CFrame = CF.new(-150 , 1006, -59) end
	end
	if E.now > nextThink then
		nextThink = E.now + 1
		if click("AWESOME") then run(0.3) end
		if not inD then
			local pw, need = B.power(s.equipped, s.heroes[s.equipped]), 0
			for _, l in gui:GetDescendants() do if l:IsA("TextLabel") and l.Text:find("Recommended") and vis(l) then local n, u = l.Text:match("Recommended ([%d%.]+)(%a*)"); need = tonumber(n) * (({ K = 1e3, M = 1e6 })[u] or 1) end end
			if pw < need * 0.45 and click("BREAK IT") then run(0.4) elseif need > 0 and click("ENTER") then run(0.4) end
			if click("FLY THERE") then run(1); Ui.onAuto() end
			local eq = s.equipped
			local bestId, bp = eq, 0
			for id, e in s.heroes do local p = H.rarity(id).base * (1 + 0.3 * e.s) * (id == eq and 1.7 or 1); if p > bp then bestId, bp = id, p end end
			if bestId ~= eq then S.C2S:FireServer("equip", bestId) end
			S.C2S:FireServer("level", bestId, 100); S.C2S:FireServer("best", bestId)
			-- крафт только у Кузнеца: бот подходит к нему на миг и возвращается
			local want = {}
			for _, r in R.List do
				local ok = r.world <= s.unlocked
				for _, c in r.cost do if (s.ores[c.ore] or 0) < c.n then ok = false end end
				local e = s.heroes[bestId]; local cur = e.r[r.slot] and R.ById[e.r[r.slot]].bonus or 0
				if ok and r.bonus > cur then table.insert(want, r.id) end
			end
			if #want > 0 then
				local back = root.CFrame; root.CFrame = game.Workspace.Plots.Plot1.Npcs.smith.CFrame + V3.new(0, 0, 3)
				for _, id in want do S.C2S:FireServer("craft", id) end
				run(0.2); root.CFrame = back
			end
		end
		if not inD and not Ui.open and E.now > (dbg or 0) then dbg = E.now + 1 end
		local d = (s.world - 1) * 10 + math.floor(s.best[s.world] / 10)
		if d ~= lastLog then
			lastLog = d
			local e = s.heroes[s.equipped]
			local nh = 0; for _ in s.heroes do nh += 1 end
			print(string.format("%5.0fs W%d %3dm  %s L%d *%d  power %.3g  blockhp %.3g  coins %.3g heroes %d cleared %d", E.now, s.world, s.best[s.world], s.equipped, e.l, e.s, B.power(s.equipped, e), B.blockHp(s.world, s.best[s.world]), s.coins, nh, s.cleared))
		end
	end
end
print("errors", (function() local n = 0 for _ in E.errors do n += 1 end return n end)(), "traffic/s", E.traffic / E.now, "instances", #game:GetDescendants())
