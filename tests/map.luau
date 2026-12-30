-- Карта: обходим её ногами. Можно ли дойти со своего острова до NPC, портала, корабля и чужих островов,
-- нельзя ли выпасть за край, не лезет ли что-то в шахту, меняется ли окружение вместе с миром.
-- TOUCH=1: телефон (деталей меньше). NOMESH=1: Mesh API выключен, всё из обычных деталей.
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
local STEP, R = 2, 150 -- шаг сетки и половина числа клеток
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
	for _, n in Npcs.All do
		local p = Npcs.feet(n).Position
		check(reach(seen, p, 8) ~= nil, "slot " .. slot .. " cannot walk to " .. n.id)
		local flat = V3.new(p.X - start.X, 0, p.Z - start.Z).Magnitude - 8
		table.insert(line, string.format("%s %.0fs", n.id, flat / Balance.WalkSpeed))
		check(reach(seen, p, 1.9) == nil, "can get behind the counter of " .. n.id)
		check(reach(seen, p + Npcs.feet(n).LookVector * (n.r and 7 or 6), 2.5) ~= nil, "no place in front of the counter of " .. n.id)
		check(flat / Balance.WalkSpeed < (n.r and 13 or 11), "slot " .. slot .. " is too far from " .. n.id)
	end
	for _, a in { 30, 150, 270 } do check(reach(seen, Layout.at(a, 8), 2.5) ~= nil, "slot " .. slot .. " cannot enter the tavern from " .. a) end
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
check(fell == 0, "can jump off the map"); check(far < 285, "can get too far")

-- в шахте не должно торчать ничего лишнего. Окружение всех миров, и на свободных островах тоже
local Scenery = E.req(game:GetService("StarterPlayer").StarterPlayerScripts.Client.Scenery)
local Props, MeshKit = E.req(Shared.Props), E.req(Shared.MeshKit)
MeshKit.slice = 1e9 -- модели собираем сразу, а не по кадрам
local cam = ws.CurrentCamera; cam.CFrame = E.CF.new(0, 1030, 30)
local function inShaft(root, what)
	local n = 0
	each({ root }, function(p)
		local far2 = V3.new(p.CFrame.Position.X, 0, p.CFrame.Position.Z).Magnitude
		if far2 - p.Size.Magnitude / 2 > 280 then return end
		local hit
		if p.ClassName == "MeshPart" then -- у сетки смотрим сами точки: коробка вокруг берега накрывает и шахту
			local e = E.meshes[p:GetAttribute("Mesh")]
			local k = V3.new(p.Size.X / e.size.X, p.Size.Y / math.max(e.size.Y, 1e-6), p.Size.Z / e.size.Z)
			for _, v in e.m.v do
				local q = p.CFrame * ((v - e.mid) * k)
				if q.Y < TOP - 0.5 and q.Y > TOP - 600 then
					for slot = 1, 8 do
						local o = Layout.origin(slot)
						if math.abs(q.X - o.X) < Layout.HALF - 0.2 and math.abs(q.Z - o.Z) < Layout.HALF - 0.2 then hit = true end
					end
				end
			end
		else spans(p, 0, function(i, k, y0, y1)
			if hit or y0 > TOP - 0.5 or y1 < TOP - 600 then return end
			for slot = 1, 8 do
				local o = Layout.origin(slot)
				if math.abs(i * STEP - o.X) < Layout.HALF - 0.2 and math.abs(k * STEP - o.Z) < Layout.HALF - 0.2 then hit = true end
			end
		end) end
		if hit then n += 1; if n < 4 then print("in shaft:", what, p:GetFullName(), p.CFrame.Position, p.Size) end end
	end)
	check(n == 0, n .. " parts inside the shafts: " .. what)
end
for slot = 1, 5 do inShaft(ws.Plots["Plot" .. slot].Deco, "island " .. slot) end
inShaft(ws.Street.Bridges, "bridges"); inShaft(ws.Street.Barriers, "floor")
-- постройки клиента не перегораживают мостики, дорожки к ним и площадь
local function blocks(root)
	local n = 0
	each({ root }, function(p)
		if not p.CanCollide or p.Name == "Sea" then return end
		local hit
		spans(p, 0, function(i, k, y0, y1)
			if hit or y1 < TOP + 1.5 or y0 > TOP + 5 then return end
			local q = V3.new(i * STEP, 0, k * STEP)
			if q.Magnitude < 55 then hit = true end
			for slot = 1, 8 do
				local _, d = Layout.origin(slot)
				local along = q:Dot(d)
				if along > 30 and along < 164 and (q - d * along).Magnitude < 4 then hit = true end
			end
		end)
		if hit then n += 1; if n < 4 then print("blocks the way:", p:GetFullName(), p.CFrame.Position) end end
	end)
	check(n == 0, n .. " client parts block the way")
end
-- пальмы и водоросли не растут сквозь ящики, палатки и дома
local THINGS = { crate1 = 1, barrel1 = 1, chest1 = 1, loot1 = 0.7, tent1 = 0.75, tent2 = 0.7, tavern1 = 0.85, tower1 = 0.75, wreck1 = 0.5 }
local function rooted()
	local things, n = {}, 0
	local all = ws:GetDescendants()
	for _, p in all do if p.ClassName == "MeshPart" and THINGS[p.Name] then table.insert(things, p) end end
	for _, p in all do
		if p.ClassName == "MeshPart" and (p.Name:match("^palm%d") or p.Name:match("^bare%d")) then
			local e = E.meshes[p:GetAttribute("Mesh")]
			local low, sum, c = math.huge, V3.zero, 0
			for _, v in e.m.v do low = math.min(low, v.Y) end
			for _, v in e.m.v do if v.Y < low + 0.6 then sum += v; c += 1 end end
			local k = V3.new(p.Size.X / e.size.X, p.Size.Y / e.size.Y, p.Size.Z / e.size.Z)
			local root = p.CFrame * ((sum / c - e.mid) * k)
			for _, t in things do
				local q, h = t.CFrame:PointToObjectSpace(root), THINGS[t.Name] / 2
				if math.abs(q.X) < t.Size.X * h + 0.6 and math.abs(q.Z) < t.Size.Z * h + 0.6 and math.abs(q.Y) < t.Size.Y / 2 + 3 then
					n += 1
					if n < 12 then print("grows through:", p.Name, "in", t.Name, t.Parent:GetFullName(), root, "local", q) end
				end
			end
		end
	end
	check(n == 0, n .. " plants grow through things")
end
local portLook
for world = 1, 5 do
	Scenery.set(world)
	for _ = 1, 60 do E.step(0.1); Scenery.step(0.1, cam) end
	local folders, count, tris = 0, 0, 0
	for _, f in ws:GetChildren() do if f.Name == "Scenery" then folders += 1 end end
	check(folders == 1, "scenery folders " .. folders)
	local f = ws.Scenery
	each({ f }, function(p) count += 1 end)
	each({ f, ws.Street.Swaps }, function(p) if p.ClassName == "MeshPart" then tris += #E.meshes[p:GetAttribute("Mesh")].m.f end end)
	check(f:FindFirstChild("Horizon") and #f.Horizon:GetChildren() > 20, "empty horizon in world " .. world)
	for slot = 1, 8 do check(f:FindFirstChild("Isle" .. slot) and #f["Isle" .. slot]:GetChildren() > 20, "island " .. slot .. " is not decorated in world " .. world) end
	check((Props.models.palm1 ~= nil) == not E.noMesh and (f.Isle1:FindFirstChild("Beach") ~= nil) == not E.noMesh, "smooth models and Mesh API do not match")
	blocks(f)
	rooted()
	inShaft(f, "world " .. world)
	print("world", world, "scenery parts", count, "triangles", tris)
	-- порт: в мире 2 страшный, в остальных обычный, и после мира 2 всё вернулось как было
	local looks = {}
	each({ ws.Street }, function(p)
		if p.Name ~= "Ground" and not p:FindFirstAncestor("Vacant" .. 6) and not p:FindFirstAncestor("Vacant7") and not p:FindFirstAncestor("Vacant8") then
			table.insert(looks, p.Name .. p.Color:ToHex() .. p.Material.Name .. string.format("%.2f", p.Transparency))
		end
	end)
	table.sort(looks)
	looks = table.concat(looks, ";")
	if world == 1 then
		portLook = looks
	else
		check((looks == portLook) == (world ~= 2), "the port looks wrong in world " .. world)
	end
	local crypt = f:FindFirstChild("Haunt")
	check((crypt ~= nil) == (world == 2), "the haunted port is in the wrong world " .. world)
	if world == 2 and not E.noMesh then
		for _, name in { "crypthall1", "cryptcore1", "cryptroof1", "cryptlord1", "cryptsmith1", "cryptnav1", "cryptshop1", "fane1", "spire1" } do check(crypt:FindFirstChild(name) ~= nil, "no " .. name) end
		for _, name in { "tavern2", "tavroof1", "kraken1", "stallsmith", "ship1" } do
			for _, p in ws.Street.Swaps[name]:GetDescendants() do check(not p:IsA("BasePart") or p.Transparency == 1, name .. " is still visible") end
		end
	end
	check(tris < (E.touch and 300000 or 600000), "too many triangles in world " .. world)
	check(count < (E.noMesh and (E.touch and 3000 or 7200) or E.touch and 1900 or 2600), "too many parts in world " .. world)
end
-- игрок ушёл: остров снова свободен, и клиент его украсил
local before = ws.Scenery.Isle2
mines[2]:destroy()
for _ = 1, 20 do E.step(0.1); Scenery.step(0.1, cam) end
check(ws.Street:FindFirstChild("Vacant2") ~= nil and ws.Scenery:FindFirstChild("Isle2") ~= nil and #ws.Scenery.Isle2:GetChildren() > 20 and ws.Plots:FindFirstChild("Plot2") == nil, "island 2 is not free again")
if E.touch then
	check(not ws.Street.Bridges:FindFirstChild("Detail"), "details stay on a phone")
end
for e, n in E.errors do bad += 1; print("ERR", n, e) end
check(before.Parent == nil, "the old decoration of island 2 stays")
-- хозяин ушёл в другой мир: его остров перекрасили, и лишних копий нет
mines[3]:setWorld(2)
for _ = 1, 20 do E.step(0.1); Scenery.step(0.1, cam) end
check(ws.Plots.Plot3:GetAttribute("World") == 2 and #ws.Scenery.Isle3:GetChildren() > 20, "island 3 did not follow its owner")
if not E.noMesh then
	for _, name in { "ship1", "tavern2", "tavroof1", "kraken1", "stallsmith", "stallnav", "stallshop" } do
	local ship = ws.Street.Swaps[name]
	local shown, solids = 0, 0
	for _, p in ship:GetDescendants() do if p.ClassName == "Part" or p.ClassName == "WedgePart" then if p.Transparency < 1 then shown += 1 end; if p.CanCollide then solids += 1 end end end
	check(shown == 0 and (solids > 5 or name == "tavroof1" or name == "kraken1") and ship:FindFirstChildOfClass("MeshPart") ~= nil, name .. " is not swapped: " .. shown .. " old parts are visible, " .. solids .. " solid")
	end
	check(E.meshLive == 0, E.meshLive .. " temporary meshes left")
end
-- крыша таверны тает, только когда игрок под ней, а камера над ней
do
	local char = Inst.new("Model"); local root = Inst.new("Part"); root.Name = "HumanoidRootPart"; root.Parent = char; char.Parent = ws
	E.player = { UserId = 1, Character = char }
	local function clear(at, eye)
		for _ = 1, 20 do E.step(0.05); root.CFrame, cam.CFrame = E.CF.new(at), E.CF.new(eye); Scenery.step(0.05, cam) end
		local n, all = 0, 0
		each({ ws.Street.Swaps.tavroof1, ws.Street.Swaps.kraken1 }, function(p) all += 1; if (p.LocalTransparencyModifier or 0) > 0.5 then n += 1 end end)
		return n == all and "clear" or n == 0 and "solid" or "half"
	end
	local a, b, c = clear(Layout.at(30, 8, 4), Layout.at(30, 20, 16)), clear(Layout.at(30, 8, 4), Layout.at(30, 18, 7)), clear(Layout.at(30, 60, 4), Layout.at(30, 70, 16))
	print("roof: inside from above", a, "inside from below", b, "far away", c)
	check(a == "clear" and b == "solid" and c == "solid", "the tavern roof does not fade right")
end
for e, n in E.errors do bad += 1; print("ERR", n, e) end
print(bad == 0 and "MAP OK" or "MAP BAD " .. bad)
