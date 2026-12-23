-- Позы Hodrek для предпросмотра катсцены: настоящая модель и настоящий риг игры, кадр за кадром.
-- lune run tools/previz/leviathans/pose.luau папка   (из корня, нужен собранный DigForHeroes.rbxl)
-- Пишет pose.json (куски, суставы, время) и pose.bin (сетки и движение). Их читает main.js.
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local E = require("../../../tests/env")
local OUT = process.args[1]
local T = serde.decode("json", fs.readFile("tools/previz/leviathans/time.json"))
local FPS, LAST = 60, T["end"] + 0.2
local game = E.load("DigForHeroes.rbxl")
local Sh = game.ReplicatedStorage.Shared
E.join()
local V3, CF = E.env.Vector3, E.CF
local Rig, Heroes = E.req(Sh.Rig), E.req(Sh.Heroes)
local hero = Heroes.ById.Hodrek
local function tick(dt)
	E.now += dt
	local due = {}
	for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
	table.sort(due, function(a, b) return a.t < b.t end)
	for _, q in due do local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n)); if not ok then print("ERR", err) end end
end
for _ = 1, 400 do tick(1 / 60) end
assert(Rig.meshReady(hero.look), "mesh is not ready")
local rig = Rig.new(hero.look, Heroes.Elements[hero.element], 1)
local feet = CF.lookAt(V3.new(0, 0, 0), V3.new(0, 0, -1))
for _ = 1, 60 do rig:step(1 / 60, feet, 0) end

---------------------------------------------------------------------------
-- ПОЗЫ. Время от начала ролика
local function K(t, P, e) return { t, P, e } end
local function both(P, more) -- одинаково для двух рук и ног
	local o = {}
	for k, v in P do if k == "a" or k == "o" or k == "e" or k == "i" or k == "s" then o[k .. "L"] = v; o[k .. "R"] = v else o[k] = v end end
	for k, v in more or {} do o[k] = v end
	return o
end
local calm = both({ y = 0, lean = -0.04, head = 0.02, a = 0.06, o = 0.34, e = 0.35, i = 0.25, s = 0.2, heat = 0.1 }, { lL = 0.06, lR = -0.06 })
local cross = { y = -0.46, lean = 0.2, head = -0.24, a = 0.66, o = 0.08, e = 1.82, i = 1.0, s = 0.56, heat = 1 }
-- удар: ниже некуда, корпус чуть вперёд, взгляд исподлобья, руки струной в стороны
local strike = { y = -0.56, lean = 0.16, head = -0.24, a = 0.1, o = 1.6, e = 0.04, i = 0, s = 0.66, heat = 1 }
local keys = { quiet = true, free = 99, plant = { -1, 99 }, K(0, calm), K(0.45, calm, "hold"),
	K(0.95, both({ y = -0.12, lean = -0.1, head = 0.06, a = 0.3, o = 0.9, e = 0.9, i = 0.4, s = 0.42, heat = 0.4 }), "slow"),
	K(T.cut1 - 0.08, both(cross), "slow") }
for i = 1, 7 do -- сжимает: кулаки дрожат
	local j = (i % 2 * 2 - 1) * 0.035
	table.insert(keys, K(T.cut1 + (T.strike - 0.12 - T.cut1) * i / 7, both(cross, { y = -0.46 - 0.012 * i, lean = 0.2 + 0.014 * i, head = -0.24 - 0.012 * i, tw = j, aL = 0.66 - j, aR = 0.66 + j, eL = 1.82 + 0.02 * i, eR = 1.82 + 0.02 * i }), "lin"))
end
for _, k in {
	K(T.strike, both(strike), "snap"), K(T.strike + 0.1, both(strike, { y = -0.6, lean = 0.2, oL = 1.68, oR = 1.68, aL = 0.06, aR = 0.06 }), "hold"),
	K(T.strike + 0.5, both(strike, { y = -0.55 }), "over"), K(T.cut3, both(strike, { lean = 0.1 }), "slow"), K(T.cut5 - 0.4, both(strike), "hold"),
	-- волны растут: поднимает их руками
	K(T.cut5 + 0.1, both({ y = -0.42, lean = 0.05, head = 0.04, a = 0.25, o = 1.5, e = 0.1, s = 0.56, heat = 1 }), "slow"),
	K(T.clap - 0.18, both({ y = -0.14, lean = -0.2, head = 0.1, a = 0.7, o = 2.05, e = 0.28, s = 0.5, heat = 1 }), "slow"),
	K(T.clap - 0.06, both({ y = -0.12, lean = -0.24, head = 0.1, a = 0.6, o = 2.1, e = 0.3, s = 0.5, heat = 1 }), "hold"),
	-- свёл кулаки: волны сошлись
	K(T.clap + 0.08, both({ y = -0.5, lean = 0.3, head = -0.12, a = 1.5, o = -0.16, e = 0.35, i = 0.75, s = 0.6, heat = 1 }), "snap"),
	K(T.cut7, both({ y = -0.48, lean = 0.24, head = -0.12, a = 1.42, o = -0.14, e = 0.42, i = 0.75, s = 0.6, heat = 1 }), "hold"),
	K(T.cut8 + 0.1, both({ y = -0.2, lean = 0.05, head = -0.05, a = 0.7, o = 0.3, e = 0.5, i = 0.4, s = 0.4, heat = 0.7 }), "slow"),
	K(T.cut8 + 1.1, both(calm), "slow"), K(T["end"] + 1, both(calm, { head = 0.06 }), "slow"),
} do table.insert(keys, k) end
rig.dancing = { t = 0, stop = 99, keys = keys }

local names, seen = {}, {}
for _, j in rig.joints do if not seen[j] then seen[j] = true; table.insert(names, j) end end
local lit = {}
for kind, list in { scar = rig.lit.scar, eye = rig.lit.eye, gem = rig.lit.gem, edge = rig.steelEdge } do for _, p in list do lit[p] = kind end end
local base = {}
for k, p in rig.parts do base[k] = p.Color end
local out, frames, heat = {}, 0, {}
for i = 0, math.floor(LAST * FPS) do
	local t = i / FPS
	-- порыв ткани: лёгкий вечер, удар, волны рядом, взрыв, тишина
	local g = 0.10 + 0.05 * math.sin(t * 2.1)
	if t > T.cut1 then g = 0.5 end
	if t >= T.strike then g = 0.7 + 2.4 * math.exp(-(t - T.strike) * 1.1) end
	if t >= T.cut5 then g = 0.9 + 0.8 * (t - T.cut5) end
	if t >= T.hit then g = 0.3 + 2.6 * math.exp(-(t - T.hit) * 0.6) end
	if t >= T.cut8 - 0.5 then g = 0.10 + 0.05 * math.sin(t * 2.1) end
	rig.gust = g
	rig:step(1 / FPS, feet, 0)
	for _, j in names do table.insert(out, string.pack("<ffffffffffff", rig.frames[j]:GetComponents())) end
	table.insert(heat, math.floor(rig.heat * 1000) / 1000)
	frames += 1
end

-- СЕТКИ: по кускам, вершины в осях сустава
local pieces, mesh = {}, {}
for k, p in rig.parts do
	local e = E.meshes[p:GetAttribute("Mesh") or 0]
	if e then
		local at = rig.offsets[k].Position
		table.insert(pieces, { joint = table.find(names, rig.joints[k]) - 1, name = rig.joints[k], mat = p.Material.Name, lit = lit[p] or "", tris = #e.m.f })
		for _, f in e.m.f do
			for v = 1, 3 do
				local q, n = e.m.v[f[v]] - e.mid + at, e.m.n[f.n[v]]
				local c = f.c and e.m.c[f.c[v]] or base[k]
				table.insert(mesh, string.pack("<fffffffff", q.X, q.Y, q.Z, n.X, n.Y, n.Z, c.R, c.G, c.B))
			end
		end
	end
end
local m = table.concat(mesh)
fs.writeFile(OUT .. "/pose.bin", m .. table.concat(out))
fs.writeFile(OUT .. "/pose.json", serde.encode("json", { fps = FPS, frames = frames, joints = names, pieces = pieces, meshFloats = #m / 4, heat = heat }))
print("frames", frames, "joints", #names, "pieces", #pieces, "tris", #m / 36 / 3)
for _, p in pieces do print(p.name, p.mat, p.lit, p.tris) end
for e in E.errors do print("ERR", e) end
process.exit(0)
