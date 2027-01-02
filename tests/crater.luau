-- СКОЛЬКО БЛОКОВ ЛОМАЕТ СКИЛЛ. lune run tests/crater.luau Tolm [мир] : для каждого скилла вперёд, наискосок и вниз.
-- Делянка 9 на 9 целая, герой стоит посередине. zone: сколько блоков в зоне удара, дальше сколько из них сломается за один раз
-- на 10, 50 и 90 процентах глубины у героя рекомендуемой силы (Balance.recommendedFor). PLACE=файл.rbxl: другая сборка
local process = require("@lune/process")
local E = require("./env")
local game = E.load(process.env.PLACE or "DigForHeroes.rbxl")
local V3 = E.env.Vector3
local R = game.ReplicatedStorage.Shared
local Sh, B, Heroes, Config = E.req(R.SkillShapes), E.req(R.Balance), E.req(R.Heroes), E.req(R.Config)
local NAME, WORLD = process.args[1] or "Tolm", tonumber(process.args[2]) or 1
local hero = Heroes.ById[NAME]
local C, N = Config.Cell, Config.Grid
for i, sk in hero.skills do
	for _, way in { { "вперёд", V3.new(0, -3, -26) }, { "наискосок", V3.new(0, -9, -11) }, { "вниз", V3.new(0, -20, 0) } } do
		local o = V3.new(0, 3, 0)
		local sk = process.env.FURY and not sk.awake and B.furious(sk, true) or B.mining(sk) -- FURY=1: Korrag в ярости после пробуждения
		local shapes = Sh.make(sk.kind, sk.radius, o, o + way[2], E.Random.new(2), sk.len, sk)
		if process.env.FURY then Sh.furious(sk.kind, shapes, B.Fury.extra, true) end
		local out = {}
		for _, part in { 10, 50, 90 } do
			local y0 = math.floor(Config.Layers * part / 100)
			local entry = { l = 1, s = 0, r = {} }
			local dmg = B.digDamage(NAME, entry, i) * B.recommendedFor(WORLD, y0, hero.rarity) / B.power(NAME, entry)
			if process.env.FURY and not sk.awake then dmg *= B.fury(false) end
			local tally = { got = {}, cap = dmg * (sk.cap or 1) * (process.env.FURY and B.Fury.cap or 1) }
			local cells, zone, broken = {}, 0, 0
			for _, one in Sh.strikes(shapes) do
				for y = 0, 7 do for z = 0, N - 1 do for x = 0, N - 1 do
					local k = y * 100 + z * 10 + x
					local p = V3.new((x - (N - 1) / 2) * C, -C / 2 - y * C, (z - (N - 1) / 2) * C)
					if cells[k] ~= 0 and Sh.hits(one.shapes, p, 1, false) then
						if not cells[k] then zone += 1; cells[k] = B.blockHp(WORLD, y0 + y) end
						cells[k] = math.max(0, cells[k] - (one.shapes[1].chasm and cells[k] or Sh.capped(tally, k, dmg * one.m)))
						if cells[k] == 0 then broken += 1 end
					end
				end end end
			end
			if #out == 0 then table.insert(out, string.format("zone %3d", zone)) end
			table.insert(out, string.format("%d%%: %3d", part, broken))
		end
		print(string.format("%d %-10s %-10s %s", i, sk.kind, way[1], table.concat(out, "   ")))
	end
end
for e in E.errors do print("ERR", e) end
