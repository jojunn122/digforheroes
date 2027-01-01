-- Порядок иконок в листах assets/icons (для tools/icons.py и tools/film.py): печатает JSON { ores = {...}, relics = {...}, gear = {...}, loot = {...}, names = {...} }
local serde, E = require("@lune/serde"), require("./env")
local game = E.load("DigForHeroes.rbxl")
local S = game.ReplicatedStorage.Shared
local out = { ores = {}, relics = {}, gear = {}, loot = {}, names = {} }
for _, w in E.req(S.Worlds).List do for _, o in w.ores do table.insert(out.ores, o.id); out.names[o.id] = o.name end end
for _, h in E.req(S.Heroes).List do table.insert(out.relics, h.id) end
local R = E.req(S.Relics)
for _, slot in R.Slots do for w = 1, 5 do local r = R.ById[slot .. w]; table.insert(out.gear, r.id); out.names[r.id] = r.name end end
for _, t in E.req(S.Treasures).List do table.insert(out.loot, t.id); out.names[t.id] = t.name end
table.insert(out.loot, "shard"); out.names.shard = E.req(S.Treasures).Shard.name
for _, t in E.req(S.Treasures).Evo do table.insert(out.loot, t.id); out.names[t.id] = t.name end
out.wares = E.req(S.Trinkets).Wares
print(serde.encode("json", out))
