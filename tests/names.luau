-- Порядок иконок в листах assets/icons (для tools/icons.py и tools/film.py): печатает JSON { ores = {...}, relics = {...}, names = {...} }
local serde, E = require("@lune/serde"), require("./env")
local game = E.load("DigForHeroes.rbxl")
local S = game.ReplicatedStorage.Shared
local out = { ores = {}, relics = {}, names = {} }
for _, w in E.req(S.Worlds).List do for _, o in w.ores do table.insert(out.ores, o.id); out.names[o.id] = o.name end end
for _, h in E.req(S.Heroes).List do table.insert(out.relics, h.id) end
print(serde.encode("json", out))
