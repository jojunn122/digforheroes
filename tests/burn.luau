-- Пожар Falling Bonfire (Rukko): гаснет вовремя, перекрытые пожары не складываются,
-- горит не больше Balance.Burn.max зон, гаснет при смене героя и выходе игрока.
-- lune run tests/burn.luau
local E = require("./env"); E.skipRigs = true; E.seed = 3
local game = E.load("DigForHeroes.rbxl")
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Rukko", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
	heroes = { Rukko = { l = 1, s = 0, r = {} }, Bozzo = { l = 1, s = 0, r = {} } },
}
E.run(game.ServerScriptService.Server.Main); E.join()
for _ = 1, 40 do E.step(0.1) end
local S = game.ReplicatedStorage.Shared
local B, Sh, H = E.req(S.Balance), E.req(S.SkillShapes), E.req(S.Heroes)
local Mine = E.req(game.ServerScriptService.Server.Mine)
local p = E.req(game.ServerScriptService.Server.Data).get(E.player)
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end

-- какие фигуры к какому скиллу: сервер шлёт их клиенту в fx
local casts = {}
E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, _, shapes, _, kind, delay)
	if k == "fx" and kind == "bonfire" then -- событие доходит на шаг позже, отсюда допуск -0.12 ниже
		table.insert(casts, { at = E.now, delay = delay, shapes = shapes, ticks = {} })
	end
end)
-- каждый тик пожара и каждый урон блоку от пожара
local hits = {} -- [ключ блока] = { время, ... }
local burnNow = false
local damage0 = Mine.damage
Mine.damage = function(self, c, d, out)
	if burnNow and d > 0 then
		hits[c.k] = hits[c.k] or {}
		table.insert(hits[c.k], E.now)
	end
	-- блоки не ломаем: так все пожары бьют по одним и тем же блокам
	return damage0(self, c, 0, out)
end
local shapes0 = Mine.damageShapes
Mine.damageShapes = function(self, shapes, dmg, out, tally)
	burnNow = shapes[1].burn ~= nil
	if burnNow then
		-- сеть копирует таблицы, поэтому скилл находим по времени: тик k приходит ровно в at + delay + t
		for _, c in casts do
			for _, s in c.shapes do
				if s.burn == shapes[1].burn and E.now - (c.at + c.delay + s.t) > -0.12 and E.now - (c.at + c.delay + s.t) < 0.06 then
					table.insert(c.ticks, E.now)
				end
			end
		end
	end
	shapes0(self, shapes, dmg, out, tally)
	burnNow = false
end

local root = E.player.Character.HumanoidRootPart
local org = game.Workspace.Plots.Plot1:GetAttribute("Origin") -- центр своей делянки
local spot = org + (root.CFrame.Position - org).Unit * 20 -- край делянки со стороны игрока
local sk = H.ById.Rukko.skills[1]
local function cast() game.ReplicatedStorage.C2S:FireServer("skill", 1, spot) end

-- 1) один пожар: столько тиков, сколько в Balance, и последний не позже till
cast()
for _ = 1, 140 do E.step(0.05) end
local c1 = casts[1]
check("bonfire cast sent", c1 ~= nil)
if c1 then
	local till = c1.shapes[#c1.shapes].till
	local last = c1.ticks[#c1.ticks] or 0
	check("fire ticks " .. #c1.ticks .. " of " .. sk.ticks, #c1.ticks == sk.ticks)
	check("fire ends on time", last <= c1.at + c1.delay + till + 0.06)
end

-- 2) три пожара в одном месте подряд: блок горит не чаще раза в Burn.gap, а зон не больше Burn.max
hits = {}
local cd0 = sk.cd
sk.cd = 0.3
local cap0 = sk.cap
sk.cap = nil -- без cap: так видно каждое попадание пожара
local first = #casts + 1
for k = 1, 3 do
	cast()
	for _ = 1, 16 do E.step(0.05) end -- 0.8 с между пожарами: зоны перекрываются
end
for _ = 1, 140 do E.step(0.05) end
local tight, total = 0, 0
for _, list in hits do
	table.sort(list)
	for j = 2, #list do
		total += 1
		if list[j] - list[j - 1] < B.Burn.gap - 1e-6 then tight += 1 end
	end
end
check("overlapping fires do not stack (" .. total .. " hits checked)", total > 0 and tight == 0)
-- самый старый пожар погас, когда загорелся третий
local a, c3 = casts[first], casts[first + 2]
if a and c3 then
	local start3 = c3.at + c3.delay + c3.shapes[#c3.shapes - 1].t -- примерно начало третьего пожара
	local late = 0
	for _, t in a.ticks do if t > c3.at + c3.delay + Sh.FlipUp + Sh.FlipDown + Sh.BurnStart + 0.01 then late += 1 end end
	check("oldest fire goes out past Burn.max", late == 0)
	check("all three fires burned", #a.ticks > 0 and #casts[first + 1].ticks > 0 and #c3.ticks > 0)
	local _ = start3
end

-- 3) смена героя: пожар гаснет
for _ = 1, 20 do E.step(0.1) end
cast()
for _ = 1, 30 do E.step(0.05) end -- удар прошёл, пожар горит
local c4 = casts[#casts]
local before = #c4.ticks
p.equipped = "Bozzo"
for _ = 1, 120 do E.step(0.05) end
check("fire stops on hero change (" .. before .. " ticks before)", #c4.ticks == before and before >= 1)
p.equipped = "Rukko"

-- 4) игрок вышел: тиков больше нет
for _ = 1, 20 do E.step(0.1) end
cast()
for _ = 1, 30 do E.step(0.05) end
local c5 = casts[#casts]
local before5 = #c5.ticks
local Players = game:GetService("Players")
E.sig(Players, "PlayerRemoving"):Fire(E.player)
for _ = 1, 120 do E.step(0.05) end
check("fire stops when player leaves (" .. before5 .. " ticks before)", #c5.ticks == before5 and before5 >= 1)
sk.cd, sk.cap = cd0, cap0

for e in E.errors do bad += 1; print("ERR", e) end
print("burn test", bad == 0 and "PASS" or "FAIL")
