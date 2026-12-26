-- Бой с мировым боссом ботами. Аргументы: игроков, сила, герой, реакция (сек), сид, босс (morrow | colossus)
-- Пример: lune run tests/boss.luau 3 120 Bozzo 0.25 1 morrow
-- Бот видит красные зоны с задержкой реакции и бежит из них со скоростью игрока, остальное время бьёт босса.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local V3 = roblox.Vector3
local E = require("./env")
local N = tonumber(process.args[1]) or 3
local POWER = tonumber(process.args[2]) or 120
local HERO = process.args[3] or "Bozzo"
local REACT = tonumber(process.args[4]) or 0.25
E.skipRigs = true
E.seed = tonumber(process.args[5]) or 1
local game = E.load("DigForHeroes.rbxl")
E.run(game.ServerScriptService.Server.Main)
local S = game.ReplicatedStorage.Shared
local B, Sh, H = E.req(S.Balance), E.req(S.SkillShapes), E.req(S.Heroes)
local WB = E.req(game.ServerScriptService.Server.WorldBoss)
local hero = H.ById[HERO]
local rng = E.Random.new(E.seed * 7 + 3)
local DT, SPEED, LIMIT = 0.1, 16, 1500

local bots, now = {}, 0
local deaths, hits, rewards = 0, 0, {}
local maxHp = math.floor(100 + 12 * (hero.rarity - 1)) * 1.4 -- уровень и реликвия на здоровье
local wb, bossMax
local casts, hurtBy = {}, {}
local function flat(v) return V3.new(v.X, 0, v.Z) end
local function phaseNow() return wb.rage and 4 or wb.phase or 1 end
wb = WB.new({
	pos = function(k) return k.alive and k.pos or nil end,
	send = function(k, kind, a, b, c, d, e, f)
		if kind == "dCast" then casts[d] = (casts[d] or 0) + (e ~= "" and 1 or 0); table.insert(k.zones, { shapes = b, seen = math.max(now + REACT, d == "king_aura" and now + f - 1.05 + REACT or 0), at = now + f }) end -- дальние волны воли клиент показывает за 1.05 с
		if kind == "dHp" then k.hp = a; if c > 0 then hits += 1; hurtBy[phaseNow()] = (hurtBy[phaseNow()] or 0) + 1 end end
	end,
	sendPos = function() end,
	push = function(k, v) k.pos = k.pos + flat(v) * 0.35 end,
	down = function(k) k.alive = false; k.back = now + 25; deaths += 1 end,
	out = function(k) k.alive = false end,
	maxHp = function(k) return maxHp end,
	power = function(k) return POWER end,
	reward = function(k, share, n, survived) table.insert(rewards, { k.name, share, survived, B.wbReward(1, share, n, survived) }) end,
})
local C = wb.center
for i = 1, N do
	table.insert(bots, { name = "bot" .. i, pos = C + V3.new(rng:NextNumber(-20, 20), 3, B.WB.Plaza - 8), alive = true, zones = {}, cd = { 0, 0, 0, 0 }, hitAt = 0 })
end
wb:spawnNow(process.args[6] or "morrow")
wb.timer = 1
for _, k in bots do assert(wb:join(k), "join") end
local done, startAt
local function onPlaza(p)
	local r = flat(p - C)
	if r.Magnitude > B.WB.Plaza - 3 then r = r.Unit * (B.WB.Plaza - 3) end
	return V3.new(C.X + r.X, p.Y, C.Z + r.Z)
end
while now < LIMIT and not done do
	now += DT
	wb:step(DT)
	if wb.boss and not startAt then startAt = now end
	if wb.boss then bossMax = wb.boss.max end
	if #rewards > 0 then done = true end
	local m = wb.boss
	for _, k in bots do
		if not k.alive then
			-- игрок вернулся через портал
			if k.back and now >= k.back and wb:canJoin() and wb.boss then
				k.alive, k.back, k.zones = true, nil, {}
				k.pos = C + V3.new(rng:NextNumber(-20, 20), 3, B.WB.Plaza - 8)
				wb:join(k)
			end
		elseif m then
			-- опасно ли там, где стою (зоны, которые уже заметил)
			for i = #k.zones, 1, -1 do if k.zones[i].at < now then table.remove(k.zones, i) end end
			local danger
			for _, z in k.zones do
				if z.seen <= now and Sh.hits(z.shapes, k.pos, 1.5, true) then danger = true break end
			end
			local want
			if danger then
				local best, bd
				for a = 0, 15 do for _, r in { 5, 10, 16, 24, 34, 48, 64 } do
					local q = onPlaza(k.pos + V3.new(math.cos(a / 8 * math.pi) * r, 0, math.sin(a / 8 * math.pi) * r))
					local safe = true
					for _, z in k.zones do if z.seen <= now and Sh.hits(z.shapes, q, 2, true) then safe = false break end end
					if safe and (not bd or r < bd) then best, bd = q, r end
				end end
				want = best
			else
				local d = flat(m.pos - k.pos)
				if d.Magnitude > 16 then want = k.pos + d.Unit * (d.Magnitude - 14) end
			end
			if want then
				local d = flat(want - k.pos)
				if d.Magnitude > 0.05 then k.pos = k.pos + d.Unit * math.min(d.Magnitude, SPEED * DT) end
			end
			-- удары: вблизи кулаком, скиллы по кулдауну
			if now >= k.hitAt and not danger then
				k.hitAt = now + 0.28
				wb:melee(k, k.pos, POWER)
			end
			for i in hero.skills do
				if now >= k.cd[i] then
					local sk = hero.skills[i]
					k.cd[i] = now + sk.cd
					local o = V3.new(k.pos.X, C.Y + 1.5, k.pos.Z)
					local t = V3.new(m.pos.X, C.Y + 1.5, m.pos.Z)
					local d = t - o
					if d.Magnitude > 50 then t = o + d.Unit * 50 end
					local shapes = Sh.make(sk.kind, sk.radius, o, t, rng, sk.len, sk)
					local dmg = POWER * sk.mult
					local kk = k
					for _, one in Sh.strikes(shapes) do E.task.delay(Sh.delay(sk.kind) + one.t, function() if kk.alive then wb:skill(kk, one.shapes, dmg * one.m) end end) end
				end
			end
		end
	end
	E.step(DT)
end
local alive = 0
for _, k in bots do if k.alive then alive += 1 end end
local fight = startAt and (now - startAt) or 0
print(string.format("players %d power %d hero %s react %.2f | %s in %.0fs (%.1f min) | deaths %d hits %d | boss max hp %.0f",
	N, POWER, HERO, REACT, done and "KILLED" or "NOT KILLED", fight, fight / 60, deaths, hits, bossMax or 0))
for _, r in rewards do print(string.format("  %s share %.0f%% survived %s reward %d (world 1)", r[1], r[2] * 100, tostring(r[3]), r[4])) end
if wb.boss then print(string.format("  boss hp left %.0f%% phase %d", wb.boss.hp / wb.boss.max * 100, wb.phase)) end
local list = {}
for k, n in casts do table.insert(list, k .. " " .. n) end
table.sort(list)
print("  casts: " .. table.concat(list, ", "))
print("  hits by phase 1, 2, 3, rage:", hurtBy[1] or 0, hurtBy[2] or 0, hurtBy[3] or 0, hurtBy[4] or 0)
for e in E.errors do print("ERR", e) end
