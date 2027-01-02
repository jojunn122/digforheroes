-- СЛОЖНОСТЬ ДАНЖА: бот дерётся много раз подряд, печатает, как часто победил, за сколько секунд и от чего терял здоровье. Только сервер, поэтому быстро.
-- lune run tests/duel.luau Герой сила Босс глубина боёв реакция
-- сила: во сколько раз герой сильнее рекомендованной силы (1: ровно она). реакция: через сколько секунд бот замечает красную зону.
-- OLD=1: в мире 2 солдаты вместо пустых. EASY=1: первый данж игрока, EASE=0.72: доля силы врагов в следующих (Foes.Ramp). LEVEL=5: уровень героя вместо силы. WORLD=3: мир. NODODGE=1: не уворачивается.
local process = require("@lune/process")
local E = require("./env")
E.skipRigs = true
local HERO, RATIO, BOSS, DEEP, N, REACT = process.args[1] or "Tazo", tonumber(process.args[2]) or 1, process.args[3] or "Skarn", tonumber(process.args[4]) or 6, tonumber(process.args[5]) or 20, tonumber(process.args[6]) or 0.35
E.seed = tonumber(process.env.SEED) or 1
local game = E.load("DigForHeroes.rbxl")
local WORLD = tonumber(process.env.WORLD) or 1
E.saved = {
	coins = 0, ores = {}, relics = {}, equipped = "Rukko", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 5, blocks = 0,
	heroes = { Rukko = { l = 40, s = 0, r = {} } },
}
local Srv, S = game.ServerScriptService.Server, game.ReplicatedStorage.Shared
E.run(Srv.Main); E.join()
for _ = 1, 30 do E.step(0.1) end
local V3, CF = E.env.Vector3, E.CF
local Dungeon, B, H = E.req(Srv.Dungeon), E.req(S.Balance), E.req(S.Heroes)
local root, hum, C2S = E.player.Character.HumanoidRootPart, E.player.Character.Humanoid, game.ReplicatedStorage.C2S
if process.env.OLD then E.req(S.Foes).Cast = {} end -- OLD=1: в мире 2 прежние солдаты, чтобы сравнить с пустыми
local boss = assert(H.ById[BOSS], "no boss " .. BOSS)
-- один раз прокапываемся до входа, дальше перезапускаем тот же данж
local new0 = Dungeon.new
local made, opts = require("./enter")(E, game, boss)

local need = B.recommendedFor(WORLD, DEEP, boss.rarity)
local level = tonumber(process.env.LEVEL) or math.max(1, B.levelFor(H.rarity(HERO).base, need * RATIO))
local p = E.req(Srv.Data).get(E.player)
local e = { l = level, s = 0, r = {} }
p.equipped, p.heroes[HERO] = HERO, e
local easy = process.env.EASY ~= nil
opts.hero, opts.worldIdx, opts.easy, opts.ease, opts.blockHp, opts.maxHp = boss, WORLD, easy, tonumber(process.env.EASE), B.dungeonHp(WORLD, DEEP), B.maxHp(HERO, e)
local result
opts.finish = function(win) result = win end
local tally, hits = {}, 0
local cast0, hurt0 = Dungeon.foeCast, Dungeon.hurtPlayer
local EDGE = Dungeon.ARENA / 2 - 1
local function inside(q)
	local d = V3.new(q.X - made.center.X, 0, q.Z - made.center.Z)
	q = d.Magnitude > EDGE and V3.new(made.center.X, q.Y, made.center.Z) + d.Unit * EDGE or q
	return made:clear(q, 1) -- сквозь укрытия бот не ходит, как и игрок
end
local pilot = require("./pilot")(E, S, process.env.NODODGE and 1e9 or REACT, inside)
local lastPhase = 1
local send0 = opts.send
opts.send = function(k, ...) pilot.hear(k, ...); send0(k, ...) end
-- кто сколько отнял: мобы и быстрые удары босса маленькими буквами, скиллы босса большими
local now
Dungeon.foeCast = function(self, m, kind, shapes, delay, dmg, o)
	o = o or {}; local hit = o.hit
	o.hit = function() tally[kind] = (tally[kind] or 0) + (now or 0); if hit then hit() end end
	return cast0(self, m, kind, shapes, delay, dmg, o)
end
-- удары скиллов босса: по имени скилла
local boss0, src = Dungeon.bossCast, nil
Dungeon.bossCast = function(self, m, target)
	local later = self.later
	self.later = function(q, t, fn) later(q, t, function() src = self.hero.skills[m.turn].kind; fn(); src = nil end) end
	boss0(self, m, target)
	self.later = nil
end
local lost = 0
Dungeon.hurtPlayer = function(self, dmg) local was = self.hp; local landed = hurt0(self, dmg); lost += was - self.hp; now = was - self.hp; hits += 1; if src then tally[src:upper()] = (tally[src:upper()] or 0) + now end; return landed end

local wins, spent, left, waves = 0, {}, 0, {}
for fight = 1, N do
	made.arena:Destroy()
	local fresh = new0(opts)
	for k in made do made[k] = nil end
	for k, v in fresh do made[k] = v end
	table.clear(pilot.zones)
	result = nil
	root.CFrame = made:entry()
	local t0 = E.now
	E.freeze = true
	while result == nil and E.now - t0 < 300 do
		E.step(0.1)
		local pos = root.CFrame.Position
		local near, nd
		for _, m in made.mobs do local d = (m.pos - pos).Magnitude; if not nd or d < nd then near, nd = m, d end end
		if near then
			for i = 1, #H.ById[HERO].skills do C2S:FireServer("skill", i, near.pos) end
			C2S:FireServer("hit")
		end
		local want = pilot.go(pos, near and near.pos)
		if want then
			local d = V3.new(want.X - pos.X, 0, want.Z - pos.Z)
			if d.Magnitude > 0.5 then root.CFrame = CF.new(inside(pos + d.Unit * math.min(hum.WalkSpeed * 0.1, d.Magnitude))) end
		end
	end
	if result then wins += 1; left += made.hp / made.maxHp else local w = made.boss and "boss" or "w" .. made.wave; waves[w] = (waves[w] or 0) + 1 end
	table.insert(spent, E.now - t0)
end
table.sort(spent)
local why = {}
for k, v in tally do table.insert(why, k .. " " .. string.format("%.0f", v / N)) end
table.sort(why)
local died = {}
for k, v in waves do table.insert(died, k .. " x" .. v) end
table.sort(died)
print(string.format("DUEL %s L%d (x%.2f of %.1f) vs %s%s at %dm world %d, react %.2f: wins %d/%d, median %.0f s, hp left %.0f%%, lost per fight %.0f of %d, died: %s, from: %s",
	HERO, level, B.power(HERO, e) / need, need, BOSS, easy and " EASY" or "", DEEP, WORLD, REACT, wins, N, spent[math.ceil(#spent / 2)], wins > 0 and left / wins * 100 or 0, lost / N, opts.maxHp, table.concat(died, " "), table.concat(why, ", ")))
for err in E.errors do print("ERR", err) end
