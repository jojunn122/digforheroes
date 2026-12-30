-- ЖИВОЙ ВЕТЕР (Fx.Wind): смерч, взрыв, поток. Двигаются ли вершины, не вылезают ли из сетки, убираются ли сами, что бывает, когда сетки заняты или выключены
-- lune run tests/wind.luau   (ещё TOUCH=1 и NOMESH=1)
local process = require("@lune/process")
local E = require("./env"); E.skipRigs = true; E.seed = 3; E.touch = process.env.TOUCH ~= nil
local game = E.load("DigForHeroes.rbxl")
E.saved = { coins = 0, ores = {}, relics = {}, equipped = "Rukko", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
	heroes = { Rukko = { l = 1, s = 0, r = {} } } }
E.run(game.ServerScriptService.Server.Main); E.join()
E.task.spawn(function() E.run(game.StarterPlayer.StarterPlayerScripts.Client.Main) end)
for _ = 1, 40 do E.step(0.1) end
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local Wind, Forms, V3, C3 = Fx.Wind, Fx.Forms, E.env.Vector3, E.env.Color3
local LOW, OFF = process.env.TOUCH == "1", process.env.NOMESH == "1"
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local function run(sec) for _ = 1, math.ceil(sec * 60) do E.step(1 / 60) end end
local function busy()
	local n, seen = 0, 0
	for _, m in Wind.nets() do
		n += m.busy and 1 or 0
		seen += m.part.Transparency < 0.98 and 1 or 0
	end
	return n, seen
end
local AT, SOIL = V3.new(0, 1000, 0), C3.fromHex("8A6A48")
local function blast(o)
	o = o or {}
	o.at, o.r, o.soil = AT, 8, SOIL
	return Wind.blast(o)
end
local function stream(o)
	o = o or {}
	o.at, o.unit, o.n, o.life, o.fly, o.wide, o.color = AT, 9, 40, 0.8, 0.4, 0.3, SOIL
	o.path = function(u, b) return AT + V3.new(math.cos(b.a) * 6 * (1 - u), 5 * u, math.sin(b.a) * 6 * (1 - u)) end
	return Wind.stream(o)
end
local function twister(o)
	o = o or {}
	o.wide, o.body, o.band = function(y) return 3 + 4 * y end, SOIL, SOIL
	return Wind.twister(o)
end

if OFF then
	check("no Mesh API: not ready", not Wind.ready)
	check("no Mesh API: every call says draw it yourself", twister() == nil and blast() == false and stream() == false)
	run(2)
	check("no Mesh API: nothing breaks", true)
else
	check("meshes are built", Wind.ready == true)
	local n, seen = busy()
	check("idle: nothing busy, nothing visible", n == 0 and seen == 0)
	-- размеры: предел Roblox на одну сетку 20 000 треугольников и 60 000 вершин
	for i, m in Wind.nets() do
		check(string.format("net %d: %d vertices", i, #m.ids), #m.ids < (LOW and 1500 or 5000))
	end
	-- смерч
	local w = twister({ dir = -1, bend = 3 })
	check("twister starts", w ~= nil)
	local m
	for _, q in Wind.nets() do if q.busy then m = m or q end end
	local was, moved = {}, 0
	for i = 1, 40 do was[i] = m.em.v[m.ids[i]] end
	for _ = 1, 30 do w.step(1 / 60, AT, 20, 1, 0) end
	for i = 1, 40 do if (m.em.v[m.ids[i]] - was[i]).Magnitude > 1e-3 then moved += 1 end end
	check("twister: ribbons really move (" .. moved .. " of 40)", moved > 25)
	check("twister: visible", select(2, busy()) >= 1)
	local top, low = 0, 0
	for i = 1, 60 do
		w.step(1 / 60, AT, 20, 1, 0)
		top, low = math.max(top, w.lean(1).Magnitude), math.max(low, w.lean(0).Magnitude)
	end
	check(string.format("twister: the top sways (%.2f), the foot stands (%.2f)", top, low), top > 0.8 and low < top * 0.4)
	w.give(); w.give()
	n, seen = busy()
	check("twister: gone, giving twice is safe", n == 0 and seen == 0)
	-- взрыв и поток убирают себя сами
	check("blast starts", blast({ swirl = 0.3 }) == true)
	run(0.3)
	check("blast: visible", select(2, busy()) >= 1)
	run(1.4)
	n, seen = busy()
	check("blast: gone by itself", n == 0 and seen == 0)
	check("stream starts", stream({ loop = true }) == true)
	run(1.2)
	n, seen = busy()
	check("stream: gone by itself", n == 0 and seen == 0)
	local on = true
	stream({ live = function() return on end })
	run(0.2); on = false; run(0.35)
	n, seen = busy()
	check("stream: gone when the skill is cancelled", n == 0 and seen == 0)
	-- lit светится только пока летит: следующий удар берёт ту же сетку уже обычной
	stream({ lit = true })
	run(0.2)
	local neon = 0
	for _, q in Wind.nets() do if q.part.Material.Name == "Neon" then neon += 1 end end
	run(1)
	local left = 0
	for _, q in Wind.nets() do if q.part.Material.Name == "Neon" then left += 1 end end
	check("stream: lit glows, then the net is plain again", neon == 1 and left == 0)
	-- flat: удар вокруг героя. Середина пустая, высоко ничего не летит
	check("flat blast starts", blast({ flat = true, high = 1 }) == true)
	run(0.25)
	local tall, near = 0, 9
	for _, q in Wind.nets() do
		if q.busy then
			for _, id in q.ids do
				local v = q.em.v[id]
				if v.Y > 0.05 then tall, near = math.max(tall, v.Y), math.min(near, V3.new(v.X, 0, v.Z).Magnitude) end
			end
		end
	end
	check(string.format("flat blast: low (%.2f of r), the middle is empty (from %.2f of r)", tall, near), tall < 0.75 and near > 0.25)
	run(1.6)
	-- все заняты: честный отказ, а не ошибка
	local got = 0
	for _ = 1, 6 do if blast() then got += 1 end end
	check("six blasts at once: " .. got .. " drawn, the rest say no", got == (LOW and 2 or 3))
	run(2)
	n, seen = busy()
	check("after the crowd all is free", n == 0 and seen == 0 and blast() == true)
	run(2)
end
for e in E.errors do bad += 1; print("ERR", e) end
print("wind test", bad == 0 and "PASS" or "FAIL")
