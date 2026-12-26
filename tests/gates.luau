-- Данжи под землёй: сколько их, не стоят ли кучей, растёт ли редкость с глубиной, собирается ли святилище у клиента и убирается ли за собой.
-- TOUCH=1: как на телефоне
local process = require("@lune/process")
local E = require("./env"); E.skipRigs = true; E.seed = 5; E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
E.run(game.ServerScriptService.Server.Main); E.join()
local function run(t) for _ = 1, math.ceil(t / 0.1) do E.step(0.1) end end
run(1)
local Srv, S, ws = game.ServerScriptService.Server, game.ReplicatedStorage.Shared, game.Workspace
local Mine, B, H, Config = E.req(Srv.Mine), E.req(S.Balance), E.req(S.Heroes), E.req(S.Config)
local N, bad = Config.Grid, 0
local function check(ok, ...) if not ok then bad += 1; print("ERR", ...) end end

-- 1. ДАННЫЕ. half: сколько блоков видно в стороны от середины (4: вся шахта, 2: колодец 3x3, 1: дырка в один блок, углы закрыты)
local function dig(half, lucky, cleared, rounds)
	local m = Mine.new(E.player, 8, { gateInfo = function() return cleared, lucky end })
	local all, count = {}, 0
	for _ = 1, rounds do
		m:setWorld(1)
		local ys = {}
		for y = 0, Config.Layers - 1 do for z = 0, N - 1 do for x = 0, N - 1 do
			local a, b = math.abs(x - 4), math.abs(z - 4)
			if half > 1 and math.max(a, b) <= half or a + b <= 1 then
				local c = m:get(x, y, z)
				if c and c.kind == "gate" then
					count += 1
					table.insert(all, c)
					check(y >= 3, "gate too high", y)
					for _, o in ys do check(math.abs(o - y) >= (lucky and Config.GateGapLucky or Config.GateGap), "gates too close", o, y) end
					table.insert(ys, y)
				end
			end
		end end end
	end
	m:destroy()
	return all, count / rounds
end
local ROUNDS = 40
local wide, nWide = dig(4, false, 5, 10) -- вся шахта большая: 48 тысяч блоков за раз
local thin, nThin = dig(2, false, 5, ROUNDS)
local _, nLucky = dig(2, true, 5, ROUNDS)
local _, nHole = dig(1, false, 5, ROUNDS)
print(string.format("gates per world: whole mine %.1f, shaft %.1f, shaft with luck %.1f, one-block hole %.1f", nWide, nThin, nLucky, nHole))
-- 600 слоёв (2026-12-26): данж в среднем раз в 30 м колодца
check(nWide <= 31, "too many in the whole mine"); check(nThin >= 16 and nThin <= 23, "shaft count out of range"); check(nHole >= 9, "too few in a narrow hole")
check(nLucky > nThin * 1.15, "luck must give more gates")
-- редкость: средняя по третям глубины растёт
local part = { {}, {}, {} }
for _, list in { wide, thin } do for _, c in list do table.insert(part[math.min(3, c.y * 3 // Config.Layers + 1)], c.hero.rarity) end end
local prev = 0
for i, list in part do
	local n, high = {}, 0
	for _, r in list do n[r] = (n[r] or 0) + 1; if r >= 4 then high += 1 end; check(r <= B.maxRarity(1), "rarity above the world cap", r) end
	local s = ""
	for r = 1, #H.Rarities do if n[r] then s ..= string.format("  %s %.0f%%", H.Rarities[r].name, n[r] / #list * 100) end end
	print(string.format("depth part %d: %d gates%s", i, #list, s))
	check(high / #list > prev * 1.2, "deeper must be rarer", high / #list, prev)
	prev = high / #list
end
for w = 1, 5 do for y = 1, Config.Layers - 1 do check(B.luck(w, y) > B.luck(w, y - 1), "luck must grow with depth", w, y) end end
-- новичок: первый данж в середине делянки, рядом с поверхностью и Common
local m0 = Mine.new(E.player, 8, { gateInfo = function() return 0, false end })
local first
for y = 0, 9 do for z = 0, N - 1 do for x = 0, N - 1 do local c = m0:get(x, y, z); if c and c.kind == "gate" and not first then first = c end end end end
check(first and first.y <= 4 and first.hero.rarity == 1, "first gate must be Common and near the top")
m0:destroy()

-- 2. МОДЕЛЬ. Ставим данжи всех редкостей, открываем стороны по одной
local C = game.StarterPlayer.StarterPlayerScripts.Client
local Fx = E.req(C.Fx)
local plot = ws.Plots:GetChildren()[1]
local mine = Mine.new(E.player, 8, { gateInfo = function() return 5, false end })
local shown = ws:FindFirstChild("Gates")
check(shown ~= nil, "no Gates folder")
local function look(p, t) for _ = 1, math.ceil(t / 0.05) do E.step(0.05); Fx.step(0.05); Fx.Gates.step(0.05, p) end end
for rank = 1, #H.Rarities do
	mine:setWorld(1)
	-- отпускаем прошлый вход: мир сменился, модель должна исчезнуть
	local at = mine:pos(4, 6, 4)
	look(at, 0.3)
	check(#shown:GetChildren() == 0, "model stayed after the world changed", rank)
	-- вход посреди породы, вокруг никаких других
	mine.gateYs = {}
	for y = -6, Config.Layers + 10, 4 do table.insert(mine.gateYs, y) end
	mine.cells[Mine.key(4, 6, 4)] = nil
	local hero = table.clone(H.List[1]); hero.rarity = rank
	mine.cells[Mine.key(4, 6, 4)] = { x = 4, y = 6, z = 4, k = Mine.key(4, 6, 4), hp = 1, max = 1, kind = "gate", hero = hero }
	local gate = mine.cells[Mine.key(4, 6, 4)]
	local opened = 0
	for i, d in { { 0, -1, 0 }, { 1, 0, 0 }, { 0, 0, 1 }, { -1, 0, 0 }, { 0, 0, -1 }, { 0, 1, 0 } } do
		mine:remove(mine:get(4 + d[1], 6 + d[2], 4 + d[3]))
		opened = i
		local bits, v = 0, gate.part:GetAttribute("open")
		while v > 0 do bits += v % 2; v = v // 2 end
		check(bits == opened, "open sides", bits, opened)
		look(at, 0.3)
	end
	check(gate.part:HasTag("Gate") and #shown:GetChildren() == 1, "one model per gate", rank, #shown:GetChildren())
	check(gate.part.Transparency == 1, "server block must hide")
	look(at, 1.2)
	local n, out = 0, 0
	local mid = gate.part.CFrame.Position
	for _, p in shown:GetDescendants() do
		if p:IsA("BasePart") then
			n += 1
			local o = p.CFrame.Position - mid
			-- по бокам ничего не вылезает дальше, чем на студ: соседний блок узкий
			if p.Transparency < 1 and math.max(math.abs(o.X), math.abs(o.Z)) > 4 then out += 1 end
			check(o.Magnitude == o.Magnitude, "NaN position")
		end
	end
	check(out == 0, "parts stick out", rank, out)
	check(n < (E.touch and 260 or 430), "too many parts", rank, n)
	print(string.format("%-10s all six sides open: %d parts", H.Rarities[rank].name, n))
	-- отошёл далеко: модель убрана, камень снова виден. Вернулся: собрана опять
	look(at + E.env.Vector3.new(0, 300, 0), 0.4)
	check(#shown:GetChildren() == 0 and gate.part.Transparency == 0, "far gate must be a plain block")
	look(at, 0.4)
	check(#shown:GetChildren() == 1, "gate must come back")
	if rank % 2 == 0 then
		mine:remove(gate)
		look(at, 0.4)
		check(#shown:GetChildren() == 0, "model stayed after the gate broke")
	end
end
mine:destroy()
run(3)
for e in E.errors do bad += 1; print("ERR", e) end
print("bad", bad)
