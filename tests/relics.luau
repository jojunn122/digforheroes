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
	end
end
for _, h in H.List do
	local d = R.Sig[h.id]
	check(d and #d.v == R.SigMax and #T.relic(h.id) >= 8, "no signature relic", h.id)
	for i = 1, R.SigMax do
		check(#R.sigText(h.id, i) < 90 and not R.sigText(h.id, i):find("%%s"), "bad passive text", h.id, i)
		check(i == 1 or d.v[i] > d.v[i - 1], "level must be stronger", h.id, i)
		check(R.sigWorld(h, i) >= h.world and #R.sigCost(h, i) == 3, "bad cost", h.id, i)
	end
end

-- 2. ПАССИВКИ. Сервер не трогаем: считаем удары через подставные крючки, часы наши
local real = E.env.os.clock
local now = 1000
E.env.os.clock = function() return now end
local struck, told, mobs = {}, {}, nil
P.setup({
	strike = function(_, _, shapes, dmg) table.insert(struck, { shapes = shapes, dmg = dmg }) end,
	fight = function() return mobs end,
	tell = function(_, ev) table.insert(told, ev) end,
	hud = function() end,
})
local function fresh() table.clear(struck); table.clear(told); return { cds = {} } end
local at = V3.new(0, 0, 0)
-- без реликвии ничего не меняется
local s = fresh()
for _, h in H.List do
	local d, after = P.hit(1, s, h.id, {}, 10)
	check(d == 10 and not after and P.skill(1, s, h.id, {}, 1, 0) == 1 and not P.guard(1, s, h.id, {}) and P.heal(1, h.id, {}) == 0 and P.ore(1, h.id, {}, 3, at) == 3, "no relic, no passive", h.id)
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
-- Tilda: не чаще раза в 6 с и не больше целей, чем положено
s = fresh(); mobs = {}
for i = 1, 9 do mobs[i] = { pos = V3.new(i * 3, 0, 0) } end
for _ = 1, 3 do local _, after = P.hit(1, s, "Tilda", { sig = 1 }, 10); if after then after(at) end; now += 1 end
check(#struck == 1 and #struck[1].shapes == 3, "Tilda: bolts", #struck, struck[1] and #struck[1].shapes)
now += 6; check(select(2, P.hit(1, s, "Tilda", { sig = 1 }, 10)) ~= nil, "Tilda: must be ready again")
-- Bramble: доля двойной руды близка к обещанной
s = fresh(); local two = 0
for _ = 1, 4000 do if P.ore(1, "Bramble", { sig = 5 }, 1, at) == 2 then two += 1 end end
check(math.abs(two / 4000 - 0.35) < 0.04, "Bramble: double ore", two / 4000); check(P.heal(1, "Bramble", { sig = 1 }) == 0.05, "Bramble: heal")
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
check(P.aftershock("Hodrek", { sig = 1 }) == 0.15 and not P.aftershock("Hodrek", {}) and not P.aftershock("Selka", { sig = 5 }), "Hodrek: aftershock")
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
for ev, a in { snap = at, flow = at, encore = false, bolt = { V3.new(0, 3000, 0), V3.new(5, 3000, 0) }, burn = V3.new(0, 3000, 0), heat = V3.new(0, 3000, 0), bend = false, pull = V3.new(9, 3000, 0), double = V3.new(0, 3000, 0), sprout = false, quake = { V3.new(0, 3000, 0), 8 } } do
	Fx.Charms.play(ev, a or nil, root); look(eye, 0.3)
end
look(eye, 3)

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
for e in E.errors do bad += 1; print("ERR", e) end
if bad == 0 then print("relics PASS") else print("relics FAIL", bad) end
