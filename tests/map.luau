-- Карта: обходим её ногами. Можно ли дойти со своего острова до NPC, портала, корабля и чужих островов,
-- нельзя ли выпасть за край, не лезет ли что-то в шахту, меняется ли окружение вместе с миром.
-- TOUCH=1: телефон (деталей меньше).
local E = require("./env")
local roblox = require("@lune/roblox")
local process = require("@lune/process")
E.touch = process.env.TOUCH ~= nil
local V3, Inst = roblox.Vector3, roblox.Instance
local game = E.load("DigForHeroes.rbxl")
local ws = game:GetService("Workspace")
local plots = Inst.new("Folder"); plots.Name = "Plots"; plots.Parent = ws
local Shared = game:GetService("ReplicatedStorage").Shared
local Mine = E.req(game:GetService("ServerScriptService").Server.Mine)
local Layout, Npcs, Balance = E.req(Shared.Layout), E.req(Shared.Npcs), E.req(Shared.Balance)
local bad = 0
local function check(ok, text) if not ok then bad += 1; print("BAD", text) end end

Mine.buildStreet()
local mines = {}
local function take(slot)
	local p = Inst.new("Player"); p.Name = "P" .. slot; p.UserId = slot; p.DisplayName = "P" .. slot
	E.now += 1
	mines[slot] = Mine.new(p, slot, { gateInfo = function() return 1, false end })
end
check(#ws.Street:GetChildren() > 0 and ws.Street:FindFirstChild("Vacant3") ~= nil, "no vacant islands")
for slot = 1, 5 do take(slot) end
check(ws.Street:FindFirstChild("Vacant3") == nil, "vacant island stays under a player")

-- столбики: что стоит над каждой точкой сетки
local STEP, R = 2, 116 -- шаг сетки и половина числа клеток
local TOP = Layout.TOP
local function each(roots, f)
	for _, root in roots do
		for _, p in root:GetDescendants() do
			if p:IsA("BasePart") then f(p) end
		end
	end
end
-- f(i, k, y0, y1) для каждой клетки, через которую проходит деталь. grow: насколько толще считать её вбок
local function spans(p, grow, f)
	local x, y, z, a, b, c, d, e, g, h, m, n = p.CFrame:GetComponents()
	local round = p.ClassName == "Part" and p.Shape == roblox.Enum.PartType.Cylinder
	local sx, sy, sz = p.Size.X / 2 + grow, p.Size.Y / 2, p.Size.Z / 2 + (p.Name == "Barrier" and 0 or grow)
	if round then sx = p.Size.X / 2; sy = p.Size.Y / 2 + grow end
	local ex, ez = math.abs(a) * sx + math.abs(b) * sy + math.abs(c) * sz, math.abs(h) * sx + math.abs(m) * sy + math.abs(n) * sz
	for i = math.max(-R, math.ceil((x - ex) / STEP)), math.min(R, math.floor((x + ex) / STEP)) do
		for k = math.max(-R, math.ceil((z - ez) / STEP)), math.min(R, math.floor((z + ez) / STEP)) do
			local ox, oz = i * STEP - x, k * STEP - z
			-- вертикальная прямая в осях детали: o + t * (d, e, g)
			local lo, hi = -1e9, 1e9
			for _, q in { { a * ox + h * oz, d, sx }, { b * ox + m * oz, e, sy }, { c * ox + n * oz, g, sz } } do
				if math.abs(q[2]) < 1e-6 then
					if math.abs(q[1]) > q[3] then lo, hi = 1, 0 end
				else
					local t0, t1 = (-q[3] - q[1]) / q[2], (q[3] - q[1]) / q[2]
					lo, hi = math.max(lo, math.min(t0, t1)), math.min(hi, math.max(t0, t1))
				end
			end
			if round and math.abs(d) > 0.99 and ox * ox + oz * oz > sy * sy then lo, hi = 1, 0 end
			if hi > lo then f(i, k, y + lo, y + hi) end
		end
	end
end
local W = R * 2 + 1
local function key(i, k) return (i + R) * W + k + R end
local solid = {} -- [клетка] = { y0, y1, стена }
each({ ws.Street, ws.Plots }, function(p)
	if not p.CanCollide then return end
	spans(p, p.Name == "Barrier" and 1 or 0, function(i, k, y0, y1)
		if y1 < TOP - 30 then return end
		local c = key(i, k); solid[c] = solid[c] or {}
		table.insert(solid[c], { y0, y1, p.Name == "Barrier" })
	end)
end)

-- обход: up это на сколько можно подняться за шаг
local function walk(from, up)
	local seen, queue, fell, far = {}, {}, 0, 0
	local function land(i, k, y) -- куда встанем в этой клетке, если пришли с высоты y
		local list = solid[key(i, k)]
		if not list then return nil, true end
		local best
		for _, s in list do
			if s[3] then return nil end
			if s[2] <= y + up and (not best or s[2] > best) then best = s[2] end
		end
		if not best then return nil, true end
		if up < 3 then
			for _, s in list do if s[1] < best + 4.6 and s[2] > best + up then return nil end end
		end
		return best
	end
	local i, k = math.round(from.X / STEP), math.round(from.Z / STEP)
	local y = land(i, k, from.Y); if not y then return seen, 1, 0 end
	seen[key(i, k)] = { y, 0 }; queue[1] = { i, k }
	local at = 1
	while queue[at] do
		local q = queue[at]; at += 1
		local s = seen[key(q[1], q[2])]
		far = math.max(far, math.sqrt(q[1] ^ 2 + q[2] ^ 2) * STEP)
		for _, d in { { 1, 0 }, { -1, 0 }, { 0, 1 }, { 0, -1 } } do
			local a, b = q[1] + d[1], q[2] + d[2]
			local c = key(a, b)
			if math.abs(a) >= R or math.abs(b) >= R then fell += 1; continue end
			local to, hole = land(a, b, s[1])
			if hole then fell += 1; if fell < 4 then print("hole at", a * STEP, b * STEP, "from y", s[1]) end end
			-- клетку проходим ещё раз, если пришли заметно выше: с борта корабля прыгают дальше
			if to and (not seen[c] or up > 3 and to > seen[c][1] + 0.5) then
				seen[c] = { to, seen[c] and seen[c][2] or s[2] + STEP }
				table.insert(queue, { a, b })
			end
		end
	end
	return seen, fell, far
end
local function reach(seen, p, near, high)
	local best
	for i = math.floor((p.X - near) / STEP), math.ceil((p.X + near) / STEP) do
		for k = math.floor((p.Z - near) / STEP), math.ceil((p.Z + near) / STEP) do
			local s = math.abs(i) <= R and math.abs(k) <= R and seen[key(i, k)]
			if s and (i * STEP - p.X) ^ 2 + (k * STEP - p.Z) ^ 2 <= near * near and (not high or s[1] > high) then best = math.min(best or 1e9, s[2]) end
		end
	end
	return best
end

for slot = 1, 8 do
	local o, d = Layout.origin(slot)
	local start = mines[slot] and mines[slot]:spawnCFrame().Position or o - d * 37 + V3.new(0, 4, 0)
	check(math.abs(V3.new(o.X, 0, o.Z).Magnitude - V3.new(Layout.origin(1).X, 0, Layout.origin(1).Z).Magnitude) < 0.1, "island " .. slot .. " is not at the same distance")
	local seen, fell = walk(start, 2.3)
	local line = {}
	for _, n in Npcs.List do
		local p = Npcs.feet(n).Position
		check(reach(seen, p, 8) ~= nil, "slot " .. slot .. " cannot walk to " .. n.id)
		local flat = V3.new(p.X - start.X, 0, p.Z - start.Z).Magnitude - 8
		table.insert(line, string.format("%s %.0fs", n.id, flat / Balance.WalkSpeed))
		check(flat / Balance.WalkSpeed < 11, "slot " .. slot .. " is too far from " .. n.id)
	end
	local gate = ws.Street.Gate.Portal.CFrame.Position
	table.insert(line, string.format("boss %.0fs", (V3.new(gate.X - start.X, 0, gate.Z - start.Z).Magnitude - 18) / Balance.WalkSpeed))
	check(reach(seen, gate, 18) ~= nil, "slot " .. slot .. " cannot walk to the boss portal")
	check(reach(seen, V3.new(1, 0, -96), 4, TOP + 3) ~= nil, "slot " .. slot .. " cannot board the ship")
	check(reach(seen, Layout.at(180, 95), 4) ~= nil, "slot " .. slot .. " cannot walk the dock")
	for other = 1, 8 do
		check(reach(seen, Layout.origin(other), 20) ~= nil, "slot " .. slot .. " cannot visit island " .. other)
	end
	print("island", slot, table.concat(line, ", "), "holes", fell)
	check(fell == 0, "slot " .. slot .. " can fall off while walking")
end
local seen, fell, far = walk(mines[1]:spawnCFrame().Position, 7.5)
print("jumping: holes", fell, "farthest from the center", math.floor(far))
check(fell == 0, "can jump off the map"); check(far < 225, "can get too far")

-- в шахте не должно торчать ничего лишнего. Окружение всех миров, и на свободных островах тоже
local Scenery = E.req(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Scenery)
local cam = ws.CurrentCamera; cam.CFrame = E.CF.new(0, 1030, 30)
local function inShaft(root, what)
	local n = 0
	each({ root }, function(p)
		local far2 = V3.new(p.CFrame.Position.X, 0, p.CFrame.Position.Z).Magnitude
		if far2 - p.Size.Magnitude / 2 > 220 then return end
		local hit
		spans(p, 0, function(i, k, y0, y1)
			if hit or y0 > TOP - 0.5 or y1 < TOP - 600 then return end
			for slot = 1, 8 do
				local o = Layout.origin(slot)
				if math.abs(i * STEP - o.X) < Layout.HALF - 0.2 and math.abs(k * STEP - o.Z) < Layout.HALF - 0.2 then hit = true end
			end
		end)
		if hit then n += 1; if n < 4 then print("in shaft:", what, p:GetFullName(), p.CFrame.Position, p.Size) end end
	end)
	check(n == 0, n .. " parts inside the shafts: " .. what)
end
for slot = 1, 5 do inShaft(ws.Plots["Plot" .. slot].Deco, "island " .. slot) end
inShaft(ws.Street.Bridges, "bridges"); inShaft(ws.Street.Barriers, "floor")
for world = 1, 5 do
	Scenery.set(world)
	for _ = 1, 30 do E.step(0.1); Scenery.step(0.1, cam) end
	local folders, count = 0, 0
	for _, f in ws:GetChildren() do if f.Name == "Scenery" then folders += 1 end end
	check(folders == 1, "scenery folders " .. folders)
	local f = ws.Scenery
	each({ f }, function() count += 1 end)
	check(f:FindFirstChild("Horizon") and #f.Horizon:GetChildren() > 20, "empty horizon in world " .. world)
	check(f:FindFirstChild("Free7") ~= nil and f:FindFirstChild("Free1") == nil, "wrong vacant decoration in world " .. world)
	inShaft(f, "world " .. world)
	print("world", world, "scenery parts", count)
	check(count < (E.touch and 1800 or 3600), "too many parts in world " .. world)
end
-- игрок ушёл: остров снова свободен, и клиент его украсил
mines[2]:destroy()
for _ = 1, 20 do E.step(0.1); Scenery.step(0.1, cam) end
check(ws.Street:FindFirstChild("Vacant2") ~= nil and ws.Scenery:FindFirstChild("Free2") ~= nil and ws.Plots:FindFirstChild("Plot2") == nil, "island 2 is not free again")
if E.touch then
	check(not ws.Plots.Plot1.Deco:FindFirstChild("Detail") and not ws.Street.Bridges:FindFirstChild("Detail"), "details stay on a phone")
end
for e, n in E.errors do bad += 1; print("ERR", n, e) end
print(bad == 0 and "MAP OK" or "MAP BAD " .. bad)
