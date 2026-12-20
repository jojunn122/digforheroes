-- Редкость боссов в данжах по мирам. Проверяет границы Balance.minRarity и Balance.maxRarity.
local E = require("./env"); E.skipRigs = true; E.seed = 5
local game = E.load("DigForHeroes.rbxl")
E.run(game.ServerScriptService.Server.Main); E.join()
local function run(t) for _ = 1, t / 0.1 do E.step(0.1) end end
run(1)
local Srv, S = game.ServerScriptService.Server, game.ReplicatedStorage.Shared
local Mine, B, H, Config, Worlds = E.req(Srv.Mine), E.req(S.Balance), E.req(S.Heroes), E.req(S.Config), E.req(S.Worlds)
local N, bad = Config.Grid, 0

-- все данжи мира: проходим каждую клетку шахты несколько раз
local function gates(cleared, world, rounds)
	local m = Mine.new(E.player, 8, { gateInfo = function() return cleared, false end })
	local out = {}
	for _ = 1, rounds do
		m:setWorld(world)
		for y = 0, Config.Layers - 1 do for z = 0, N - 1 do for x = 0, N - 1 do
			local c = m:get(x, y, z)
			if c and c.kind == "gate" then table.insert(out, c.hero.rarity) end
		end end end
		if cleared == 0 then break end
	end
	m:destroy()
	return out
end

for w = 1, #Worlds.List do
	local lo, hi = B.minRarity(w), B.maxRarity(w)
	local list = gates(5, w, 6)
	local count = {}
	for _, r in list do
		count[r] = (count[r] or 0) + 1
		if r < lo or r > hi then bad += 1; print("ERR world", w, "rarity", r, "outside", lo, hi) end
	end
	local parts = {}
	for r = 1, #H.Rarities do if count[r] then table.insert(parts, H.Rarities[r].name .. " " .. count[r]) end end
	print(string.format("world %d  %s..%s  gates %d  %s", w, H.Rarities[lo].name, H.Rarities[hi].name, #list, table.concat(parts, ", ")))
end

-- новичок без побед: первый данж Common в любом мире
for _, w in { 1, 3 } do
	local list = gates(0, w, 1)
	if list[1] ~= 1 then bad += 1; print("ERR first gate in world", w, "rarity", list[1]) end
end
print("first gate Common ok")

for e in E.errors do bad += 1; print("ERR", e) end
print("bad", bad)
