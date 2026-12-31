-- БОЙ С МИРОВЫМ БОССОМ НА НАСТОЯЩЕМ СЕРВЕРЕ: боты входят через портал, бьют рукой и скиллами через C2S, уходят из красных зон, добивают свиту, поднимают упавших.
-- lune run tests/boss.luau игроков сила герой реакция сид босс
-- игроков: 1-8. сила: у каждого (или список через запятую: 50,50,900). герой: имя, список через запятую или mix (по кругу все девять).
-- реакция: через сколько секунд бот замечает зону, или профиль игрока: good (0.25 с), mid (0.4 с, каждую седьмую зону замечает поздно), poor (0.6 с, каждую четвёртую).
-- Профили это предположение: на живых людях их не мерили. босс: morrow, colossus (мир 2).
-- RING=20: кольцо, плюс столько процентов к скиллам. SIG=1: именная реликвия. WORLD=2: сколько миров открыто (для награды). BACK=25: через сколько секунд выбитый вернулся.
-- LOOT=1: у всех три воли и вещи Morrow, волю бот включает, как только она готова.
-- AID=0: упавших никто не поднимает. ONE=1: одна попытка, выбитые не возвращаются (видно, сколько снесли за раз). LIMIT=1200: сколько секунд ждать, PAY=1: награды, WHY=1: каждое попадание.
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local E = require("./env")
E.skipRigs, E.freeze = true, true
local PROFILE = { good = { 0.25, 0 }, mid = { 0.4, 0.15 }, poor = { 0.6, 0.25 } }
local who0 = PROFILE[process.args[4] or "mid"] or { tonumber(process.args[4]), 0 }
local N, REACT, MISS, SEED, BOSS = tonumber(process.args[1]) or 3, who0[1], who0[2], tonumber(process.args[5]) or 1, process.args[6] or "morrow"
local WORLD, RING, SIG, BACK = tonumber(process.env.WORLD) or BOSS == "colossus" and 2 or 1, tonumber(process.env.RING) or 0, tonumber(process.env.SIG) or 0, tonumber(process.env.BACK) or 25
local LIMIT = tonumber(process.env.LIMIT) or 1200
local AID, ONE = process.env.AID ~= "0", process.env.ONE == "1"
E.seed = SEED
local game = E.load("DigForHeroes.rbxl")
local S, Srv = game.ReplicatedStorage.Shared, game.ServerScriptService.Server
local V3, CF = E.env.Vector3, E.CF
local B, Sh, H, WB = E.req(S.Balance), E.req(S.SkillShapes), E.req(S.Heroes), E.req(Srv.WorldBoss)
local rng = E.Random.new(SEED * 7919 + 3)
local function pick(list, i) local t = string.split(list, ","); return t[(i - 1) % #t + 1] end
local heroes = process.args[3] or "Bozzo"
if heroes == "mix" then local t = {}; for _, h in H.List do table.insert(t, h.id) end; heroes = table.concat(t, ",") end

-- сеть на несколько игроков: в env.luau игрок один
local all = {}
E.ears, E.everyone = {}, all

local boss
local new0 = WB.new
WB.new = function(hooks, def) local b = new0(hooks, def); if b.def.id == BOSS then boss = b end; return b end
-- кто сколько отнял: имя скилла держим, пока он ставит удары, и во всём, что он отложил
local src
local later0, cast0, hurt0 = WB.later, WB.cast, WB.hurt
WB.later = function(self, t, fn) local s = src; return later0(self, t, function() local was = src; src = s; fn(); src = was end) end
WB.cast = function(self, i, ...) local was = src; src = self.def.skills[i].id; local r = cast0(self, i, ...); src = was; return r end
local hurtBy, castN, phaseHits, bigCrit = {}, {}, {}, 0
WB.hurt = function(self, key, frac, push)
	local pl = self.players[key]; local was = pl and pl.hp
	local still = key.Character.Humanoid.WalkSpeed == 0
	local hit = hurt0(self, key, frac, push)
	if pl and pl.hp < was then
		local name = src or (frac == B.WB.MateFrac and "minion" or "debris")
		hurtBy[name] = (hurtBy[name] or 0) + (was - pl.hp) / pl.max
		if process.env.WHY then print("WHY", name, still and "in skill" or "free", self.rage and 4 or self.phase) end
		local ph = self.rage and 4 or self.phase; phaseHits[ph] = (phaseHits[ph] or 0) + 1
	end
	return hit
end
E.run(Srv.Main)
local function run(t) for _ = 1, math.ceil(t / 0.1) do E.step(0.1) end end
local Data, C2S = E.req(Srv.Data), game.ReplicatedStorage.C2S
local PL = game:GetService("Players")
local bots = {}
local falls, saves, outs, firstFall = 0, 0, 0, nil
local lying = {} -- [UserId] = бот, который лежит
for i = 1, N do
	local p = roblox.Instance.new("Player"); p.Name = "Bot" .. i; p.UserId = 500 + i; pcall(function() p.DisplayName = "Bot" .. i end)
	roblox.Instance.new("PlayerGui").Parent = p
	p.Parent = PL; E.player = p; table.insert(all, p)
	local id = pick(heroes, i)
	assert(H.ById[id], "no hero " .. id)
	local k = { p = p, id = id, hero = H.ById[id], power = tonumber(pick(process.args[2] or "50", i)), zones = {}, inside = false, dealt = 0, coins = 0 }
	k.hear = function(kind, a, b, c, d, e, f)
		if kind == "dCast" then
			local late = d == "king_aura" and f - 1.05 or 0 -- дальние волны воли клиент показывает за 1.05 с до удара
			local seen = E.now + REACT + math.max(0, late)
			if rng:NextNumber() < MISS then seen = math.max(seen, E.now + f - 0.35) end -- зевнул: заметил, когда уже почти бьёт
			table.insert(k.zones, { shapes = b, seen = seen, hint = E.now + REACT, at = E.now + f })
		elseif kind == "dStart" and a.wb then k.inside, k.zones = true, {}
		elseif kind == "wbDown" and a == p.UserId then
			if b then falls += 1; firstFall = firstFall or E.now; lying[a] = k
			else lying[a] = nil; saves += d and 1 or 0 end
		elseif kind == "dGone" then lying[p.UserId] = nil -- выбили домой: больше не лежит, иначе не вернётся
			if k.inside and boss.boss then outs += 1; k.back = E.now + BACK end; k.inside = false
		elseif kind == "push" then
			local r = p.Character.HumanoidRootPart; r.CFrame = r.CFrame + V3.new(a.X, 0, a.Z) * 0.35
		elseif kind == "wbEnd" then k.reward, k.share, k.lived = a, b, c end
	end
	E.ears[p] = function(net, ...) if net == "S2C" then k.hear(...) end end
	E.sig(PL, "PlayerAdded"):Fire(p)
	run(0.6)
	local prof = Data.get(p)
	local l = B.levelFor(H.rarity(id).base, k.power / (B.heroOld(id, boss.def.world, "power")))
	prof.rolled, prof.equipped, prof.unlocked, prof.world = true, id, WORLD, boss.def.world
	prof.heroes[id] = { l = l, s = 0, r = {}, sig = SIG > 0 and SIG or nil }
	if process.env.LOOT then for _, id in { "iron", "seer", "king", "crown", "coat", "saber" } do prof.loot[id], prof.worn[id] = true, true end end
	table.insert(bots, k)
end
if RING > 0 then local b0 = B.bonus; B.bonus = function(e, slot) return slot == "skill" and RING / 100 or b0(e, slot) end end
run(1)
boss:spawnNow(BOSS)
boss.timer = 6
local C = boss.center
local function flat(v) return V3.new(v.X, 0, v.Z) end
local function onPlaza(p)
	local r = flat(p - C)
	if r.Magnitude > B.WB.Plaza - 3 then r = r.Unit * (B.WB.Plaza - 3) end
	return V3.new(C.X + r.X, C.Y + 3, C.Z + r.Z)
end
local function enter(k)
	E.player = k.p
	k.p.Character.HumanoidRootPart.CFrame = boss.hooks.portal.CFrame
	C2S:FireServer("wb")
end
for _, k in bots do enter(k) end
local t0, marks, DT = nil, {}, 0.1
local wipes, was = 0, 0
while E.now < LIMIT and not bots[1].reward do
	E.step(DT)
	local m = boss.boss
	if m and not t0 then t0 = E.now + (boss.def.intro or 0) end
	if m then
		local ph = boss.rage and 4 or boss.phase
		if not marks[ph] then marks[ph] = E.now end
		-- все упали: на арене никого, а босс стоит с теми же ранами
		local n = boss:count()
		if n == 0 and was > 0 then wipes += 1; if ONE then break end end
		was = n
	end
	for _, k in bots do
		E.player = k.p
		if lying[k.p.UserId] then k.zones = {}; continue end
		if not k.inside then
			if k.back and E.now >= k.back and m then k.back = E.now + 3; enter(k) end
			continue
		end
		local root, hum = k.p.Character.HumanoidRootPart, k.p.Character.Humanoid
		local pos = root.CFrame.Position
		if not m or (pos - C).Magnitude > 200 then continue end
		for i = #k.zones, 1, -1 do if k.zones[i].at < E.now then table.remove(k.zones, i) end end
		local seen, SPD = {}, 16
		for _, z in k.zones do if z.seen <= E.now and #z.shapes > 0 then table.insert(seen, z) end end
		table.sort(seen, function(a, b) return a.at < b.at end)
		-- через сколько секунд меня заденет, если бежать отсюда в q и там стоять. Все зоны бьют в своё время, поэтому прошедшая волна уже не страшна
		local function first(q)
			local d = flat(q - pos); local len = d.Magnitude
			for _, z in seen do
				local t = z.at - E.now
				local go = math.min(len, math.max(0, t - 0.1) * SPD)
				local at = len > 0.05 and pos + d.Unit * go or pos
				if Sh.hits(z.shapes, at, 1.5, true) then return t end
			end
			return 99
		end
		-- цель: пока стоит щит, сначала свита
		local goal, gd = m, nil
		if boss.shielded then
			for _, q in boss.mobs do if q.guard and q.alive then local d = flat(q.pos - pos).Magnitude; if not gd or d < gd then goal, gd = q, d end end end
		end
		-- кто-то лежит: к нему идёт ближайший из стоящих
		local help
		for _, q in AID and lying or {} do
			local at = q.p.Character.HumanoidRootPart.CFrame.Position
			local mine, best = flat(at - pos).Magnitude, true
			for _, o in bots do
				if o ~= k and o.inside and not lying[o.p.UserId] and flat(at - o.p.Character.HumanoidRootPart.CFrame.Position).Magnitude < mine then best = false end
			end
			if best and (not help or mine < flat(help - pos).Magnitude) then help = at end
		end
		local d = flat((help or goal.pos) - pos)
		local reach = help and 4 or goal == m and (BOSS == "colossus" and 23 or 14) or 5
		local near = d.Magnitude > reach + 2 and pos + d.Unit * (d.Magnitude - reach) or nil
		local stay = first(pos)
		local danger, want = stay < 99, nil
		if not danger then
			-- вплотную к боссу из первого кольца не выбежать: держим дистанцию
			if not help and goal == m and d.Magnitude < 11 then near = onPlaza(m.pos + (d.Magnitude > 0.1 and -d.Unit or V3.new(0, 0, 1)) * 14) end
			if near and first(pos + (near - pos).Unit * math.min(flat(near - pos).Magnitude, 5)) >= 99 then want = near end
		else
			-- дольше всех цел, из равных ближе бежать, из них ближе к цели
			local best, bd = stay, 1e9
			for _, r in { 4, 8, 13, 20, 28, 38, 50 } do
				if best >= 99 then break end
				for a = 0, 15 do
					local q = onPlaza(pos + V3.new(math.cos(a / 8 * math.pi) * r, 0, math.sin(a / 8 * math.pi) * r))
					local t, gd2 = first(q), flat(q - (help or goal.pos)).Magnitude
					if t > best + 0.01 or t > best - 0.01 and want and gd2 < bd then best, bd, want = t, gd2, q end
				end
			end
		end
		if want then
			local d = flat(want - pos)
			if d.Magnitude > 0.05 then root.CFrame = CF.new(onPlaza(pos + d.Unit * math.min(d.Magnitude, hum.WalkSpeed * DT))) end
		end
		C2S:FireServer("hit")
		-- скиллы: раз в 0.4 с вспоминает про кнопки. В скилле герой стоит, поэтому не жмёт, если сюда скоро ударит: дальние кольца King's Will обведены заранее
		local free = not danger
		for _, z in k.zones do free = free and not (z.hint <= E.now and z.at - E.now < 1.6 and #z.shapes > 0 and Sh.hits(z.shapes, pos, 1.5, true)) end
		if free and E.now >= (k.press or 0) then
			k.press = E.now + 0.4
			if process.env.LOOT then C2S:FireServer("will", "iron"); C2S:FireServer("will", "seer"); C2S:FireServer("will", "king") end
			for i in k.hero.skills do C2S:FireServer("skill", i, V3.new(goal.pos.X, C.Y + 1.5, goal.pos.Z)) end
		elseif E.now >= (k.aimAt or 0) then
			k.aimAt = E.now + 0.2; C2S:FireServer("aim", V3.new(goal.pos.X, C.Y + 1.5, goal.pos.Z))
		end
	end
end
run(0.3)
local won = bots[1].reward ~= nil or (function() for _, k in bots do if k.reward then return true end end end)()
local time = E.now - (t0 or E.now)
local who = {}
for _, k in bots do table.insert(who, string.format("%s:%g %s%%", k.id, k.power, tostring(k.share or "-"))) end
local by = {}
for k, v in hurtBy do table.insert(by, { k, v }) end
table.sort(by, function(a, b) return a[2] > b[2] end)
local txt, sum = {}, 0
for _, q in by do sum += q[2]; table.insert(txt, string.format("%s %.1f", q[1], q[2])) end
local ph = {}
for i = 1, 4 do if marks[i] then table.insert(ph, string.format("%d@%.0f", i, marks[i] - (t0 or 0))) end end
print(string.format("RAID %s n%d p%s %s react %.2f seed %d | %s %.0f s | falls %d saves %d outs %d wipes %d | lost %.1f hp bars (%s) | hits/phase %d %d %d %d | phases %s | %s",
	BOSS, N, process.args[2] or "50", process.args[3] or "Bozzo", REACT, SEED, won and "WIN" or "NO " .. (boss.boss and math.ceil(boss.boss.hp / boss.boss.max * 100) .. "%" or ""), time, falls, saves, outs, wipes,
	sum, table.concat(txt, ", "), phaseHits[1] or 0, phaseHits[2] or 0, phaseHits[3] or 0, phaseHits[4] or 0, table.concat(ph, " "), table.concat(who, ", ")))
if process.env.PAY then for _, k in bots do print("  pay", k.id, k.power, k.share, k.lived, k.reward) end end
for e in E.errors do print("ERR", e) end
