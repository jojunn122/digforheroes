-- ОБЩИЙ КОНТУР прогноза Seer's Will (src/shared/Outline.luau): lune run tests/outline.luau
-- край идёт только снаружи пятна и нигде не пропадает, заливка не ложится сама на себя и не вылезает, острова посчитаны верно
local E = require("./env"); E.seed = 7
E.skipRigs = true
local game = E.load("DigForHeroes.rbxl")
local O = E.req(game.ReplicatedStorage.Shared.Outline)
local V3 = E.env.Vector3.new
local rng = E.env.Random.new(11)
local bad = 0
local function check(name, ok, note) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name, note or "") end
local function within(list, x, z, eps) for _, s in list do if O.inside(s, x, z, eps) then return true end end return false end
local function long(e) return e.c and (e.b - e.a) * e.r or (e.q - e.p).Magnitude end
local function at(e, t)
	if e.c then local w = e.a + (e.b - e.a) * t; return e.c.X + math.cos(w) * e.r, e.c.Z + math.sin(w) * e.r end
	local p = e.p:Lerp(e.q, t); return p.X, p.Z
end
local function total(list) local n = 0; for _, e in list do n += long(e) end return n end
local function near(a, b, part) return math.abs(a - b) <= b * (part or 0.01) end

-- точные ответы
local r, d = 7, 8
local lens = 2 * math.acos(d / 2 / r) * r -- столько каждая окружность теряет внутри другой
local two = O.trace({ { { a = V3(0, 0, 0), r = r }, { a = V3(d, 0, 0), r = r } } })
check("two circles share one edge", near(total(two), 4 * math.pi * r - 2 * lens), string.format("%.2f of %.2f", total(two), 4 * math.pi * r - 2 * lens))
check("a circle inside a circle has no edge", near(total(O.trace({ { { a = V3(0, 0, 0), r = 9 }, { a = V3(2, 0, 1), r = 4 } } })), math.pi * 18))
check("the same circle twice is drawn once", near(total(O.trace({ { { a = V3(0, 0, 0), r = 5 }, { a = V3(0, 0, 0), r = 5 } } })), math.pi * 10))
check("a ring keeps both edges", near(total(O.trace({ { { a = V3(0, 0, 0), r = 10, inner = 4 } } })), math.pi * 28))
check("a bar has round ends", near(total(O.trace({ { { a = V3(0, 0, 0), b = V3(30, 0, 0), r = 5 } } })), 60 + math.pi * 10))
check("a later hit hides under the first one, not the other way", (function()
	local l = O.trace({ { { a = V3(0, 0, 0), r = 9 } }, { { a = V3(2, 0, 0), r = 4 } } })
	return near(total(l), math.pi * 18) and near(total(O.trace({ { { a = V3(2, 0, 0), r = 4 } }, { { a = V3(0, 0, 0), r = 9 } } })), math.pi * 26)
end)())
local spots, place = O.islands({ { a = V3(0, 0, 0), r = 5 }, { a = V3(30, 0, 0), r = 5 }, { a = V3(8, 0, 0), r = 5 } })
check("islands", #spots == 2 and place[1] == 1 and place[2] == 2 and place[3] == 1)

-- случайные удары: круги, кольца, полосы, квадраты
local leak, hole, over, out, thin, most = 0, 0, 0, 0, 1, 0
for _ = 1, 120 do
	local list = {}
	for _ = 1, rng:NextInteger(1, 9) do
		local a, k = V3(rng:NextNumber(-25, 25), 0, rng:NextNumber(-25, 25)), rng:NextNumber()
		local w = rng:NextNumber(3, 9)
		table.insert(list, k < 0.5 and { a = a, r = w } or k < 0.65 and { a = a, r = w * 2, inner = w } or k < 0.9 and { a = a, b = a + V3(rng:NextNumber(-40, 40), 0, rng:NextNumber(-40, 40)), r = w } or { a = a, box = w, square = true })
	end
	local lines = O.trace({ list })
	-- ни один кусок края не идёт внутри пятна
	for _, e in lines do
		for t = 0.1, 0.9, 0.2 do local x, z = at(e, t); if within(list, x, z, 0.25) then leak += 1 end end
	end
	-- и везде, где пятно кончается, край есть
	for _ = 1, 40 do
		local x, z, w = rng:NextNumber(-30, 30), rng:NextNumber(-30, 30), rng:NextNumber(0, math.pi * 2)
		local was = within(list, x, z, 0)
		for _ = 1, 160 do
			local nx, nz = x + math.cos(w) * 0.25, z + math.sin(w) * 0.25
			local now = within(list, nx, nz, 0)
			if now ~= was then
				local best = 99
				for _, e in lines do
					local n = math.ceil(long(e) / 0.3)
					for i = 0, n do local ex, ez = at(e, i / n); best = math.min(best, math.sqrt((ex - x) ^ 2 + (ez - z) ^ 2)) end
				end
				if best > 1.3 then hole += 1 end
				break
			end
			x, z = nx, nz
		end
	end
	-- заливка: диски и полоски вместе
	local rounds, rest = O.split(list)
	local rows = O.fill(rest, 0.8, 64)
	most = math.max(most, #rows)
	local full, got = 0, 0
	for x = -80, 80, 1 do
		for z = -80, 80, 1 do
			local n = 0
			for _, c in rows do if x > c[1] and x < c[2] and z > c[3] and z < c[4] then n += 1 end end
			for _, s in rounds do if O.inside(s, x, z, 0) then n += 1 end end
			local real = within(list, x, z, 0)
			full += real and 1 or 0
			got += real and n > 0 and 1 or 0
			if n > 1 then over += 1 end
			if n > 0 and not within(list, x, z, -0.02) then out += 1 end
		end
	end
	thin = math.min(thin, got / math.max(1, full))
end
check("no edge runs through the blob", leak == 0, leak)
check("no gap in the edge", hole <= 8, hole .. " of 4800 rays")
check("the fill never lies on itself", over == 0, over)
check("the fill stays inside", out == 0, out)
check("the fill covers the blob", thin > 0.7, string.format("worst %.2f, most %d parts", thin, most))
print("outline", bad == 0 and "PASS" or "FAIL")
