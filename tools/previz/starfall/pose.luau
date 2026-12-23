-- Позы Selka для предпросмотра катсцены: настоящая модель и настоящий риг игры, кадр за кадром.
-- lune run tools/previz/starfall/pose.luau папка   (из корня, нужен собранный DigForHeroes.rbxl)
-- Пишет pose.json (список кусков и суставов), pose.bin (сетки и движение). Их читает main.js.
local fs, process, serde = require("@lune/fs"), require("@lune/process"), require("@lune/serde")
local E = require("../../../tests/env")
local OUT = process.args[1]
local FPS, LAST = 60, 12.2
local game = E.load("DigForHeroes.rbxl")
local Sh = game.ReplicatedStorage.Shared

-- КОСТЮМ КАТСЦЕНЫ: ночной фиолетовый вместо белой шинели, подкладка помечена чистым зелёным: main.js рисует в ней звёзды
local NIGHT = {
	["FFFFFF"] = { "3A2158", "150A26" }, ["CDD3E0"] = { "28143F", "0E0619" }, ["8A92A8"] = { "00FF00", "007F00" }, ["C4CAD8"] = { "5A3A86", "24123E" },
	["FFCB3A"] = { "C9B4F2", "5B3F93" }, ["E0A624"] = { "9E86CC", "3F2A68" },
	["8E52B4"] = { "452263", "1A0B2A" }, ["A066C6"] = { "5A2F80", "231038" }, ["6A3A8E"] = { "321549", "12071F" }, ["4A2A5E"] = { "19101F", "08050B" },
	["6A28A8"] = { "5E24A0", "240A46" }, ["7C38BE"] = { "7230B8", "2E0E56" }, ["6A22A4"] = { "2A1244", "0E0519" }, ["4A148C"] = { "8A5FD8", "3A1E78" },
	["D8AC74"] = { "3A2A34", "150E14" }, ["B88A54"] = { "2A1D26", "0F0A0E" }, ["ECE4D2"] = { "CFC4DA", "6E6284" },
}
do
	local data = E.req(Sh.SelkaMesh)
	for _, p in data.paints do
		local new = NIGHT[p[1]]
		if new then p[1], p[2] = new[1], new[2] end
	end
	local Kit = E.req(Sh.MeshKit)
	local load = Kit.load
	Kit.load = function(name, ...) if name == "SelkaMesh" then return load(name, ...) end end
end
E.join()
local V3, CF = E.env.Vector3, E.CF
local Rig, Heroes = E.req(Sh.Rig), E.req(Sh.Heroes)
local hero = Heroes.ById.Selka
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
-- ПОЗЫ
local function with(P, more) P = table.clone(P); for k, v in more or {} do P[k] = v end; return P end
local function stand(more) return with(rig:crewIdle(rig.phase), more) end
local function K(t, P, e) return { t, P, e } end
local CUT1, CLICK, REST = 1.45, 2.62, 5.0
-- ножны в левой руке у бедра
local function scab(P) return with({ aL = 0.1, oL = 0.24, eL = 1.15, iL = 0.35, wpL = -0.35, wyL = 2.75, sL = 0.09, sR = 0.12, lL = 0.06, lR = -0.08 }, P) end
local function iai(more)
	return with({ y = -0.05, lean = 0.06, head = -0.16, tw = 0.3, wpL = -0.22, wyL = 1.72, aL = 0.3, oL = 0.1, eL = 1.15, iL = 0.35, aR = 0.7, oR = -0.42, eR = 1.25, iR = 0.45, wpR = 0.2, wyR = 2.85, lL = -0.08, lR = 0.14, sL = 0.08, sR = 0.1, out = 0.3 }, more)
end
local low = scab({ y = -0.06, lean = 0.1, head = -0.2, tw = 0.1, aR = 0.25, oR = 0.35, eR = 0.35, wpR = -0.7, wyR = -0.5, wrR = 0 })
local up = scab({ y = 0, lean = 0, head = -0.04, tw = -0.12, aR = 1.5, oR = 0.3, eR = 1.25, iR = -0.05, wpR = 1.53, wyR = 0, wrR = 0 })
rig.dancing = { t = 0, stop = 99, keys = {
	anime = true, quiet = true, chain = "arm", hold = { -1, 99, "draw" },
	K(0, with(low, { aR = 0.6, eR = 0.6, wpR = 0.1 })), K(1.0, up, "slow"), K(1.6, with(up, { aR = 1.54, head = -0.08 }), "lin"),
} }
-- новый кадр: меч уже входит в ножны. Свой танец, чтобы руки не перелетали на глазах. SKIP: за это время гаснет переход из стойки
local SKIP = 0.2
local function sheathe()
	local z = SKIP - CUT1
	return { t = SKIP, stop = REST + z, keys = {
		anime = true, quiet = true, chain = "arm", hold = { -1, 99, "iai" }, hits = { { CLICK + z, 0.05, 0.5 } },
		K(0, iai({ out = 1.75, tw = 0.1, head = -0.06 })), K(SKIP, iai({ out = 1.75, tw = 0.1, head = -0.06 }), "lin"), K(CLICK - 0.22 + z, iai({ out = 0.47, tw = 0.26, head = -0.14 }), "slow"),
		K(CLICK - 0.06 + z, iai({ out = 0.45, tw = 0.27, head = -0.15 }), "hold"), K(CLICK + z, iai({ out = 0.3, tw = 0.3, head = -0.17 }), "snap"),
		K(3.4 + z, iai({ out = 0.3, tw = 0.24, head = -0.1 }), "slow"), K(REST + z, iai({ out = 0.3, tw = 0.1, head = 0.1 }), "slow"),
	} }
end

local names, seen = {}, {}
for _, j in rig.joints do if not seen[j] then seen[j] = true; table.insert(names, j) end end
local shown = {} -- какие суставы видны в кадре (что в руках)
local out, frames = {}, 0
local watch, cut
for i = 0, math.floor(LAST * FPS) do
	local t = i / FPS
	if t >= CUT1 - 1e-6 and not cut then cut = true; rig.dancing = sheathe() end
	-- вторая поза: оперся на меч в ножнах, поднял голову к небу. Удар: наклонился против ветра, потом спокоен
	if t >= REST + 0.6 and not watch then
		watch = true
		rig.dancing = { t = 0, stop = 99, keys = { anime = true, quiet = true, chain = "arm",
			K(0, stand({ head = 0.06 })), K(1.2, stand({ head = 0.2, lean = 0.02 }), "slow"), K(2.0, stand({ head = 0.2, lean = 0.02 }), "hold"),
			K(2.25, stand({ head = -0.06, lean = 0.2, y = -0.12 }), "out"), K(3.3, stand({ head = -0.08, lean = 0.18, y = -0.12 }), "hold"),
			K(4.3, stand({ head = -0.04, lean = 0.05, y = -0.04 }), "slow"), K(5.4, stand({ head = 0.03, lean = 0.03, y = -0.02 }), "slow"), K(6.6, stand({ head = -0.03, lean = 0.05, y = -0.04 }), "slow"),
		} }
	end
	-- ветер: лёгкий, когда раскрылось небо, сильный от взрыва, тихий в конце
	local g = 0.05
	if t > 3.5 and t < 5 then g = 0.35 end
	if t > 6.4 and t < 7.5 then g = 0.3 + 0.35 * (t - 6.4) end
	if t > 7.7 then g = 2.6 * math.exp(-(t - 7.7) * 0.9) + 0.22 end
	rig.gust = g
	rig:step(1 / FPS, feet, 0)
	for _, j in names do
		local f = rig.frames[j]
		table.insert(out, string.pack("<ffffffffffff", f:GetComponents()))
	end
	frames += 1
	local vis = {}
	for k, p in rig.parts do vis[rig.joints[k]] = p.Transparency < 0.9 end
	table.insert(shown, { cane = vis.cane, handR = vis.handR, sheath = vis.sheath })
end

-- СЕТКИ: по кускам, вершины в осях сустава
local pieces, mesh = {}, {}
for k, p in rig.parts do
	local e = E.meshes[p:GetAttribute("Mesh") or 0]
	if e then
		local at = rig.offsets[k].Position
		local plain = p.Color
		table.insert(pieces, { joint = table.find(names, rig.joints[k]) - 1, name = rig.joints[k], mat = p.Material.Name, tris = #e.m.f })
		for _, f in e.m.f do
			for v = 1, 3 do
				local q, n = e.m.v[f[v]] - e.mid + at, e.m.n[f.n[v]]
				local c = f.c and e.m.c[f.c[v]] or plain
				table.insert(mesh, string.pack("<fffffffff", q.X, q.Y, q.Z, n.X, n.Y, n.Z, c.R, c.G, c.B))
			end
		end
	end
end
local m = table.concat(mesh)
fs.writeFile(OUT .. "/pose.bin", m .. table.concat(out))
fs.writeFile(OUT .. "/pose.json", serde.encode("json", { fps = FPS, frames = frames, joints = names, pieces = pieces, meshFloats = #m / 4, shown = shown }))
print("frames", frames, "joints", #names, "pieces", #pieces, "tris", #m / 36 / 3)
for e in E.errors do print("ERR", e) end
process.exit(0)
