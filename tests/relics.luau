-- Руда в стенах, именные реликвии и их пассивки. Настоящий сервер, часы двигаем сами.
-- lune run tests/relics.luau, TOUCH=1: как на телефоне (меньше находок и деталей)
local process = require("@lune/process")
local E = require("./env"); E.skipRigs = true; E.seed = 5; E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
E.run(game.ServerScriptService.Server.Main); E.join()
local bad = 0
local function check(ok, ...) if not ok then bad += 1; print("ERR", ...) end end
local function run(t) for _ = 1, math.ceil(t / 0.05) do E.step(0.05) end end
run(1)
local Srv, S, ws = game.ServerScriptService.Server, game.ReplicatedStorage.Shared, game.Workspace
local V3, CF = E.env.Vector3, E.CF
local H, R, W, B, T, Config = E.req(S.Heroes), E.req(S.Relics), E.req(S.Worlds), E.req(S.Balance), E.req(S.Trinkets), E.req(S.Config)
local Mine, P = E.req(Srv.Mine), E.req(Srv.Passives)

-- 1. ДАННЫЕ. У каждой руды и каждого героя есть модель, цена и текст пассивки
for _, w in W.List do
	for _, o in w.ores do
		local n = #T.ore(o.id, o.color)
		check(n >= 5 and n <= 40, "ore model size", o.id, n)
		local x0, x1, y0, y1 = T.bounds(T.ore(o.id, o.color))
		check(math.max(-x0, x1, -y0, y1) <= 3.2, "ore is out of its icon", o.id, x0, x1, y0, y1)
	end
end
for _, h in H.List do
	local d = R.Sig[h.id]
	check(d and #d.v == R.SigMax and #T.relic(h.id) >= 8, "no signature relic", h.id)
	check(#T.relic(h.id) <= 56, "signature relic is too heavy", h.id, #T.relic(h.id))
	for i = 1, R.SigMax do
		check(#R.sigText(h.id, i) < 90 and not R.sigText(h.id, i):find("%%s"), "bad passive text", h.id, i)
		check(i == 1 or d.v[i] > d.v[i - 1], "level must be stronger", h.id, i)
		check(R.sigWorld(h, i) >= h.world and #R.sigCost(h, i) == 3, "bad cost", h.id, i)
	end
end

check(#R.List == 20, "relic count", #R.List)
for _, r in R.List do
	local n = T.relic(r.id) and #T.relic(r.id) or 0
	check(n >= 5 and n <= 56, "relic model size", r.id, n)
end

-- модель не вылезает за край иконки (клетка 6.6 студа)
for _, id in (function() local t = {}; for _, h in H.List do table.insert(t, h.id) end; for _, r in R.List do table.insert(t, r.id) end; return t end)() do
	local x0, x1, y0, y1 = T.bounds(T.relic(id))
	check(math.max(-x0, x1, -y0, y1) <= 3.2, "relic is out of its icon", id, x0, x1, y0, y1)
end

-- 2. ПАССИВКИ. Сервер не трогаем: считаем удары через подставные крючки, часы наши
local real = E.env.os.clock
local now = 1000
E.env.os.clock = function() return now end
local struck, told, mobs, healed = {}, {}, nil, 0
P.setup({
	strike = function(_, _, shapes, dmg) table.insert(struck, { shapes = shapes, dmg = dmg }) end,
	fight = function() return mobs end,
	tell = function(_, ev) table.insert(told, ev) end,
	heal = function(_, _, part) healed += part end,
	hud = function() end,
})
local function fresh() table.clear(struck); table.clear(told); return { cds = {}, mine = { world = 1 } } end
local at = V3.new(0, 0, 0)
-- без реликвии ничего не меняется
local s = fresh()
for _, h in H.List do
	local d, after = P.hit(1, s, h.id, {}, 10)
	check(d == 10 and not after and P.skill(1, s, h.id, {}, 1, 0) == 1 and not P.guard(1, s, h.id, {}) and P.mend(1, s, h.id, {}, 0.1) == 0 and P.ore(1, s, h.id, {}, 3, at) == 3, "no relic, no passive", h.id)
end
-- Bozzo: каждый пятый удар
s = fresh(); mobs = {}
local hits = {}
for i = 1, 10 do local d, after = P.hit(1, s, "Bozzo", { sig = 1 }, 10); hits[i] = d; if after then after(at) end end
check(hits[4] == 10 and hits[5] == 25 and hits[6] == 10 and hits[10] == 25 and #struck == 2, "Bozzo: 5th hit", table.unpack(hits))
-- Tazo: растёт до потолка, пауза сбрасывает, скиллам тоже достаётся
s = fresh()
for _ = 1, 20 do now += 0.3; hits[1] = P.hit(1, s, "Tazo", { sig = 5 }, 100) end
check(math.abs(hits[1] - 140) < 0.01, "Tazo: cap", hits[1]); check(math.abs(P.skill(1, s, "Tazo", { sig = 5 }, 1, 0) - 1.4) < 0.01, "Tazo: skills")
now += 2; check(P.hit(1, s, "Tazo", { sig = 5 }, 100) == 100, "Tazo: must reset")
-- Skarn: четвёртый скилл возвращает половину перезарядки
s = fresh()
for i = 1, 4 do s.cds[1] = now + 10; P.skill(1, s, "Skarn", { sig = 1 }, 1, 0); check(math.abs(s.cds[1] - now - (i == 4 and 5 or 10)) < 0.01, "Skarn: refund", i, s.cds[1] - now) end
-- Tolm: десять ударов будят маску на 8 с, скилл кормит за три, в бою каждый удар лечит, потом всё заново
s = fresh(); mobs = {}
for i = 1, 4 do hits[i] = P.hit(1, s, "Tolm", { sig = 1 }, 100) end
check(hits[4] == 100 and P.skill(1, s, "Tolm", { sig = 1 }, 1, 0) == 1 and healed == 0, "Tolm: hungry mask")
check(math.abs(P.skill(1, s, "Tolm", { sig = 1 }, 2, 0) - 1.4) < 1e-6 and told[#told] == "awake", "Tolm: wakes on 10")
now += 7; check(math.abs(P.hit(1, s, "Tolm", { sig = 1 }, 100) - 140) < 1e-6 and math.abs(healed - 0.03) < 1e-6, "Tolm: awake", healed)
now += 2; check(P.hit(1, s, "Tolm", { sig = 1 }, 100) == 100, "Tolm: sleeps again")
-- Korrag: первый скилл полный, сразу второй обычный, через 3 с половина, через 6 с и дольше снова полный
s = fresh(); told = {}
local w1, w2 = P.skill(1, s, "Korrag", { sig = 1 }, 1, 0), P.skill(1, s, "Korrag", { sig = 1 }, 1, 0)
now += 3; local w3 = P.skill(1, s, "Korrag", { sig = 1 }, 1, 0)
now += 20; local w4 = P.skill(1, s, "Korrag", { sig = 5 }, 1, 0)
check(math.abs(w1 - 1.4) < 1e-6 and w2 == 1 and math.abs(w3 - 1.2) < 1e-6 and math.abs(w4 - 1.85) < 1e-6 and P.hit(1, s, "Korrag", { sig = 1 }, 10) == 10, "Korrag: weight", w1, w2, w3, w4)
-- Neva: каждый третий скилл сильнее, рука ничего не меняет
s = fresh()
for i = 1, 6 do check(math.abs(P.skill(1, s, "Neva", { sig = 1 }, 1, 0) - (i % 3 == 0 and 1.3 or 1)) < 1e-6 and P.hit(1, s, "Neva", { sig = 1 }, 10) == 10, "Neva: every 3rd skill", i) end
-- Tilda: не чаще раза в 6 с и не больше целей, чем положено
s = fresh(); mobs = {}
for i = 1, 9 do mobs[i] = { pos = V3.new(i * 3, 0, 0) } end
for _ = 1, 3 do local _, after = P.hit(1, s, "Tilda", { sig = 1 }, 10); if after then after(at) end; now += 1 end
check(#struck == 1 and #struck[1].shapes == 3, "Tilda: bolts", #struck, struck[1] and #struck[1].shapes)
now += 6; check(select(2, P.hit(1, s, "Tilda", { sig = 1 }, 10)) ~= nil, "Tilda: must be ready again")
-- Bramble: доля двойной руды близка к обещанной
s = fresh(); local two = 0
for _ = 1, 4000 do if P.ore(1, s, "Bramble", { sig = 5 }, 1, at) == 2 then two += 1 end end
check(math.abs(two / 4000 - 0.35) < 0.04, "Bramble: double ore", two / 4000)
-- семена: не больше пяти, лечат только когда здоровья меньше половины, и кончаются
check(s.seeds == 5 and P.mend(1, s, "Bramble", { sig = 1 }, 0.8) == 0, "Bramble: seeds", s.seeds)
for i = 1, 6 do check(P.mend(1, s, "Bramble", { sig = 1 }, 0.3) == (i <= 5 and 0.12 or 0), "Bramble: mend", i) end
-- Rukko: только после скилла и только 4 с
s = fresh(); check(P.hit(1, s, "Rukko", { sig = 1 }, 10) == 10, "Rukko: cold"); P.skill(1, s, "Rukko", { sig = 1 }, 1, 0.5)
check(P.hit(1, s, "Rukko", { sig = 1 }, 10) == 15, "Rukko: hot"); now += 5; check(P.hit(1, s, "Rukko", { sig = 1 }, 10) == 10, "Rukko: cooled")
-- Brannok: греет, только пока игрок сам бьёт, и не чаще раза в секунду
s = fresh()
for _ = 1, 20 do now += 0.15; P.tick(1, s, "Brannok", { sig = 1, l = 1, s = 0, r = {} }, at) end
check(#struck == 0, "Brannok: must not dig alone", #struck)
for _ = 1, 40 do now += 0.15; P.hit(1, s, "Brannok", { sig = 1 }, 10); P.tick(1, s, "Brannok", { sig = 1, l = 1, s = 0, r = {} }, at) end
check(#struck >= 5 and #struck <= 7, "Brannok: once a second", #struck)
-- Selka: один удар раз в 8 с
s = fresh(); local bent = 0
for _ = 1, 100 do now += 0.1; if P.guard(1, s, "Selka", { sig = 1 }) then bent += 1 end end
check(bent == 2, "Selka: guard", bent)
-- Hodrek
-- трещину взрывает только удар, который её задел, в том же месте и пока она не погасла. Другим героям трещин не положено
local function leave(id, e) P.crack(1, s, id, e, "boss", { { a = at, r = 6 } }, at, 6, 100) end
s = fresh(); leave("Selka", { sig = 5 }); leave("Hodrek", {}); check(not s.cracks, "Hodrek: only with his relic")
leave("Hodrek", { sig = 1 })
P.burst(1, s, "boss", function() end); check(#s.cracks == 1 and #struck == 0, "Hodrek: miss must keep the crack")
E.env.os.clock = real; P.burst(1, s, "boss", function(q) return q end); run(0.3); E.env.os.clock = function() return now end
check(#s.cracks == 0 and #struck == 1 and struck[1].dmg == 25, "Hodrek: burst", #struck, struck[1] and struck[1].dmg)
leave("Hodrek", { sig = 1 }); P.burst(1, s, 2, function(q) return q end); check(#s.cracks == 0 and #struck == 1, "Hodrek: another place")
for _ = 1, 9 do leave("Hodrek", { sig = 1 }) end; check(#s.cracks == P.Crack.max, "Hodrek: crack limit", #s.cracks)
now += 11; P.burst(1, s, "boss", function(q) return q end); check(#struck == 1, "Hodrek: old cracks must fade")
E.env.os.clock = real

-- 3. ШАХТА. Руда помечена, сломали соседа: открылась новая сторона. Selka вытягивает только то, что уже видно
local mine = Mine.new(E.player, 8, { gateInfo = function() return 5, false end })
mine:setWorld(1)
local ore
for y = 1, 60 do for z = 0, 8 do for x = 0, 8 do
	local c = mine:get(x, y, z)
	if c and c.ore and not ore and x > 0 and x < 8 then ore = c end
end end end
check(ore and not ore.part, "ore must stay hidden until dug")
local side = mine:get(ore.x + 1, ore.y, ore.z); mine:reveal(side.x, side.y, side.z); mine:remove(side)
check(ore.part and ore.part:HasTag("Ore") and ore.part:GetAttribute("ore") == ore.ore.id, "ore must be tagged")
local open = ore.part:GetAttribute("open")
local other = mine:get(ore.x - 1, ore.y, ore.z); mine:reveal(other.x, other.y, other.z); mine:remove(other)
check(ore.part:GetAttribute("open") ~= open, "open sides must change", open)
check(#ore.part:GetChildren() == 0, "server must not build ore models", #ore.part:GetChildren())
-- Brannok жжёт вокруг, но пол под ногами цел
local out, foot = {}, mine:pos(4, 0, 4) + V3.new(0, 6, 0)
for x = 2, 6 do for z = 2, 6 do mine:reveal(x, 0, z) end end
mine:damageShapes({ { a = foot, r = Config.Cell * 2 } }, 1e9, out, nil, foot)
local gone = {}; for _, b in out do gone[b.c.x .. "," .. b.c.y .. "," .. b.c.z] = true end
check(#out > 3 and not gone["4,0,4"] and gone["5,0,4"], "floor under the player must stay", #out)
-- руда редкая: доля близка к обещанной
local seen, all = 0, 0
for y = 10, 90 do for z = 0, 8 do for x = 0, 8 do local c = mine:get(x, y, z); if c then all += 1; if c.ore then seen += 1 end end end end end
check(math.abs(seen / all - B.OreChance) < 0.012, "ore chance", seen / all)
mine:destroy()

-- 4. КЛИЕНТ. Находки рядом строятся, вдали и после поломки пропадают, лимит держится
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local shown = ws:FindFirstChild("Ores")
local plot = ws.Plots:GetChildren()[1]:FindFirstChild("Blocks")
local list = {}
for i = 1, 90 do
	local p = E.env.Instance.new("Part")
	p.Size, p.CFrame = V3.new(6, 6, 6), CF.new((i % 10) * 6, 3000, math.floor(i / 10) * 6)
	p:SetAttribute("ore", W.List[i % 5 + 1].ores[i % 4 + 1].id); p:SetAttribute("open", 8); p:SetAttribute("k", i)
	p:AddTag("Ore"); p.Parent = plot; list[i] = p
end
local function look(p, t) for _ = 1, math.ceil(t / 0.05) do E.step(0.05); Fx.step(0.05); Fx.Ores.step(0.05, p) end end
local eye = V3.new(27, 3008, 24)
look(eye, 4)
local most, parts = E.touch and 14 or 46, 0
check(#shown:GetChildren() == most, "ore limit", #shown:GetChildren(), most)
for _, d in shown:GetDescendants() do if d:IsA("BasePart") then parts += 1 end end
print("ore models near", #shown:GetChildren(), "parts", parts)
check(parts <= (E.touch and 190 or 1300), "too many parts", parts)
for _, p in list do p:Destroy() end
look(eye, 0.5); check(#shown:GetChildren() == 0, "models stayed after blocks broke", #shown:GetChildren())
-- добыча летит и убирается
for i = 1, 20 do Fx.Ores.fly("gold", V3.new(i, 3000, 0), function() return eye end) end
look(eye, 0.2); check(#shown:GetChildren() == (E.touch and 3 or 7), "flying limit", #shown:GetChildren())
look(eye, 1); check(#shown:GetChildren() == 0, "loot stayed", #shown:GetChildren())
-- эффекты пассивок не падают и убирают за собой
local root = E.env.Instance.new("Part"); root.CFrame = CF.new(0, 3000, 0); root.Parent = ws
ws.CurrentCamera.CFrame = CF.lookAt(V3.new(0, 3010, 30), V3.new(0, 3000, 0))
for ev, a in { snap = at, flow = at, encore = false, bolt = { V3.new(0, 3000, 0), V3.new(5, 3000, 0) }, burn = V3.new(0, 3000, 0), heat = V3.new(0, 3000, 0), bend = false, awake = 1, frozen = false, pull = V3.new(9, 3000, 0), double = V3.new(0, 3000, 0), sprout = false, crack = { V3.new(0, 3000, 0), 8, 10 }, quake = { V3.new(0, 3000, 0), 8 } } do
	Fx.Charms.play(ev, a or nil, root); look(eye, 0.3)
end
look(eye, 3)

-- меню кузницы: модели строятся понемногу, а когда меню перерисовали, готовые берутся из запаса
do
	local Ui = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Ui)
	Ui.init(function() end)
	local ores, heroes = {}, {}
	for _, w in W.List do for _, o in w.ores do ores[o.id] = 5 end end
	for _, h in H.List do heroes[h.id] = { l = 5, s = 1, r = { atk = "atk1" }, sig = 1 } end
	local function state(n) ores.coal = n; Ui.setState({ coins = 5, ores = ores, relics = {}, heroes = heroes, equipped = "Bozzo", rolled = true, world = 1, unlocked = 5, best = { 9, 0, 0, 0, 0 }, cleared = 1, passes = {}, slot = 1, shop = {}, wear = {}, boosts = {}, costume = {}, loot = {}, worn = {} }) end
	local function count()
		local all, ready, n = 0, 0, 0
		for _, v in E.player.PlayerGui:GetDescendants() do
			if v:IsA("ViewportFrame") and v:GetAttribute("icon") then
				all += 1
				if v:GetAttribute("ready") then ready += 1; for _, q in v:GetDescendants() do if q:IsA("BasePart") then n += 1 end end end
			end
		end
		return all, ready, n
	end
	state(5); Ui.toggle("forge"); Ui.step(0.02)
	local all, ready = count()
	check(all > 60 and ready <= (E.touch and 3 or 8), "icons must be built step by step", all, ready)
	for _ = 1, 70 do Ui.step(0.02) end
	local _, done, n = count(); print("forge icons", all, "parts", n)
	check(done == all, "all icons must be ready", done, all)
	state(6); local all2, ready2 = count()
	check(ready2 >= all2 - 2, "redraw must reuse icons", ready2, all2)
	Ui.toggle("heroes"); for _ = 1, 10 do Ui.step(0.02) end
	Ui.toggle(nil)
end

-- 5. КУЗНЕЦ на настоящем сервере: издалека, чужого героя, без руды и закрытый мир нельзя. Честно можно, руда тратится
local Data = E.req(Srv.Data)
local C2S = game.ReplicatedStorage.C2S
C2S:FireServer("roll"); run(0.5)
local p = Data.get(E.player); local id = p.equipped
local hero = H.ById[id]
local function give(n) for _, w in W.List do for _, o in w.ores do p.ores[o.id] = n end end end
local function forge(...) C2S:FireServer("sig", ...); run(0.2); return p.heroes[id].sig or 0 end
give(99); check(forge(id) == 0, "must stand near the smith")
local hrp = E.player.Character.HumanoidRootPart
E.freeze = true; hrp.CFrame = ws.Street.Npcs.smith.CFrame + V3.new(0, 0, 3)
give(1); check(forge(id) == 0, "must need ore")
give(99); check(forge(id) == 1, "forge must work", p.heroes[id].sig)
for _, c in R.sigCost(hero, 1) do check(p.ores[c.ore] == 99 - c.n, "ore must be spent", c.ore, p.ores[c.ore]) end
check(forge(id) == 1, "next level needs the next world"); p.unlocked = 5
for i = 2, 7 do give(99); check(forge(id) == math.min(i, 5), "upgrade", i, p.heroes[id].sig) end
for _, junk in { "nope", 5, 0 / 0, {} } do forge(junk) end
forge(); forge(id == "Hodrek" and "Selka" or "Hodrek"); check(not p.heroes[id == "Hodrek" and "Selka" or "Hodrek"], "must not give a hero")

-- 6. НЕВЕЗЕНИЕ В ДАНЖАХ: каждый PityWins-й подряд выигранный данж с чужим героем даёт звезду тому, кем играешь
do
	local Dungeon, foe, made, mine = E.req(Srv.Dungeon), nil, nil, nil
	local new0, get0 = Dungeon.new, Mine.byKey
	Dungeon.new = function(o) o.hero = foe; made = new0(o); return made end
	Mine.byKey = function(self, k) mine = self; return get0(self, k) end
	C2S:FireServer("skip", 0); run(0.1)
	local text
	E.sig(game.ReplicatedStorage.S2C, "OnClientEvent"):Connect(function(k, win, _, _, _, extra) if k == "dEnd" and win then text = extra end end)
	local other = H.ById[id == "Bozzo" and "Tazo" or "Bozzo"]
	local function win(h)
		foe, made, text = h, nil, nil
		-- входом делаем любой блок, который уже видно
		local c; for _, q in mine.cells do if q and q.part and q.kind == "rock" then c = q; break end end
		c.kind, c.hero = "gate", h
		hrp.CFrame = CF.new(mine:pos(c.x, c.y, c.z) + V3.new(0, 6, 0))
		C2S:FireServer("gate", c.k); run(0.2)
		if not made then check(false, "no dungeon"); return end
		made:finish(true); run(3)
	end
	p.heroes[id].s, p.pity = 1, 0
	for i = 1, B.PityWins - 1 do win(other); check(p.heroes[id].s == 1 and p.pity == i and text and text:find(i .. "/" .. B.PityWins, 1, true), "pity must count", i, p.pity, text) end
	win(other); check(p.heroes[id].s == 2 and p.pity == 0 and text and text:find("Bonus star", 1, true), "pity must give a star", p.heroes[id].s, p.pity, text)
	win(other); win(hero); check(p.pity == 0 and p.heroes[id].s == 3, "own hero must reset pity", p.pity, p.heroes[id].s)
	p.heroes[id].s = Config.MaxStars; for _ = 1, B.PityWins do win(other) end
	check(p.heroes[id].s == Config.MaxStars, "stars must not go over the cap", p.heroes[id].s)
	Dungeon.new, Mine.byKey = new0, get0
end
for e in E.errors do bad += 1; print("ERR", e) end
if bad == 0 then print("relics PASS") else print("relics FAIL", bad) end
