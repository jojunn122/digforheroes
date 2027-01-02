-- Арена мирового босса (server/Fortress + client/Fort): на площади ничего не мешает, стены без дыр, портал домой достать можно, корабль Morrow проходит,
-- деталей, треугольников и ламп не больше, чем тянет телефон, крепость живёт (огонь, знамёна, море, фазы) и прячется, когда игрок далеко.
-- TOUCH=1: телефон. NOMESH=1: Mesh API выключен, всё из обычных деталей.
local process = require("@lune/process")
local E = require("./env")
E.touch = process.env.TOUCH ~= nil
local NOMESH = process.env.NOMESH ~= nil
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S = game.ReplicatedStorage.Shared
local V3, CF = E.env.Vector3, E.CF
local B = E.req(S.Balance).WB
local C, R = B.Center, B.Plaza
local RI = 71 * R / 64 -- внутренняя грань стены
local ws = game:GetService("Workspace")
E.join()
local Props, Kit = E.req(S.Props), E.req(S.MeshKit)
local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
local Fort = Fx.Fort
local cam = ws.CurrentCamera
cam.CFrame = CF.new(C + V3.new(0, 12, 40))
local base = E.req(game.ServerScriptService.Server.Fortress).build(C)
check("the fortress core stands", base.Parent == ws and base:GetAttribute("At") == C)
Kit.slice = 1e9
Fort.step(1 / 30, cam)
check("nothing is built before the port models are ready", ws:FindFirstChild("Fort") == nil)
Props.load()
for _ = 1, 400 do Fort.step(1 / 30, cam); E.step(0.02); if Fort.ready and ws:FindFirstChild("Fort") then break end end
local f = ws:FindFirstChild("Fort")
check("the decor is built and shown near the arena", Fort.ready and f ~= nil)
if not f then print(bad .. " BAD"); process.exit(1) end

local function each(roots, fn)
	for _, root in roots do for _, p in root:GetDescendants() do if p:IsA("BasePart") then fn(p) end end end
end
-- углы детали: от середины арены в стороны и по высоте
local function reach(p)
	local lo, hi, near, far = 1e9, -1e9, 1e9, 0
	local h = p.Size / 2
	for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do
		local q = p.CFrame * V3.new(h.X * x, h.Y * y, h.Z * z) - C
		lo, hi = math.min(lo, q.Y), math.max(hi, q.Y)
		local r = math.sqrt(q.X ^ 2 + q.Z ^ 2)
		near, far = math.min(near, r), math.max(far, r)
	end end end
	return lo, hi, near, far
end

-- 1. площадь чистая: до радиуса R ничего твёрдого и ничего выше пола
local inside, loose, solid = {}, 0, 0
each({ base, f }, function(p)
	if not p.Anchored then loose += 1 end
	-- мачты двора (Yard) стоят на площади нарочно: они проходимые и до радиуса 100 их нет
	if p.Parent.Name == "Yard" and not p.CanCollide and select(3, reach(p)) > 100 then return end
	local lo, hi, near = reach(p)
	local big = p.Size.Magnitude > 60 -- круглые плиты и сектора пола: они и есть пол
	if hi > 0.35 and lo < 40 and near < R - 0.5 and not big and p.Transparency < 1 and not (p.Name:find("^cloud") or p.Name:find("^isle") or p.Name == "Beam" or p.Name == "Moon") then inside[p.Name] = near end
	if p.CanCollide and hi > 0.35 and not big and near < R - 0.5 then solid += 1; inside[p.Name] = near end
end)
for k, r in inside do print("   on the plaza:", k, math.floor(r * 10) / 10) end
check("the plaza is empty, players have all of it", next(inside) == nil and solid == 0)
check("every part is anchored", loose == 0)

-- 2. ограда без дыр: с площади никуда не выпасть
local gaps = 0
for deg = 0, 359 do
	local a = math.rad(deg)
	local d = V3.new(math.sin(a), 0, -math.cos(a))
	local hit = false
	for _, p in base:GetChildren() do
		if p.Name == "Fence" and p.CanCollide then
			for r = RI - 1, RI + 6, 0.5 do
				local q = p.CFrame:PointToObjectSpace(C + d * r + V3.new(0, 30, 0))
				if math.abs(q.X) <= p.Size.X / 2 and math.abs(q.Y) <= p.Size.Y / 2 and math.abs(q.Z) <= p.Size.Z / 2 then hit = true; break end
			end
		end
		if hit then break end
	end
	if not hit then gaps += 1 end
end
check("the fence has no gaps", gaps == 0)

-- 3. портал домой: от чистого пола до него рукой подать
local core = base:FindFirstChild("ReturnPortal", true)
local prompt = core and core:FindFirstChildOfClass("ProximityPrompt")
local d = core and core.CFrame.Position - (C + V3.new(0, 3, R - 1)) or V3.new(99, 0, 0)
check(string.format("the way home is in reach: %.1f of %s studs", d.Magnitude, prompt and prompt.MaxActivationDistance or "?"), prompt and prompt:GetAttribute("Send") == "leave" and d.Magnitude < prompt.MaxActivationDistance)
local block = 0
each({ f, base }, function(p) -- между игроком и порталом пусто
	if p.CanCollide and p.Name ~= "Fence" and p.Size.Magnitude < 60 then
		local q = p.CFrame:PointToObjectSpace(C + V3.new(0, 4, (R + RI) / 2))
		if math.abs(q.X) < p.Size.X / 2 + 1 and math.abs(q.Y) < p.Size.Y / 2 + 1 and math.abs(q.Z) < p.Size.Z / 2 + 1 then block += 1 end
	end
end)
check("nothing stands in the gate", block == 0)

-- 4. дорога корабля Morrow за балюстрадой: борт 22, длина 205, приходит с востока
local wall = {}
each({ base, f }, function(p)
	local _, hi = reach(p)
	if hi > B.Water + 2 and p.Name ~= "Sea" and p.Name ~= "Fence" and p.Name ~= "Beam" and not p.Name:find("^cloud") and p.Transparency < 1 then
		local q = p.CFrame:ToObjectSpace(CF.new(C + V3.new(0, 4, 0)))
		for x = -102, 264, 6 do
			for z = -B.Berth - 20, -B.Berth + 20, 8 do
				local w = p.CFrame:PointToObjectSpace(C + V3.new(x, 3, z))
				local h = p.Size / 2
				-- у моделей рамка больше самой модели: берём сжатую
				local k = p.ClassName == "MeshPart" and 0.7 or 1
				if math.abs(w.X) < h.X * k and math.abs(w.Y) < h.Y * k and math.abs(w.Z) < h.Z * k then wall[p.Name] = x end
			end
		end
	end
end)
for k, x in wall do print("   in the way of the ship:", k, x) end
check("the ship has a clear way", next(wall) == nil)

-- 5. сколько всего: детали, треугольники, лампы
local parts, tris, heavy = 0, 0, 0
each({ base, f }, function(p)
	parts += 1
	local mesh = p.ClassName == "MeshPart" and p:GetAttribute("Mesh")
	if mesh then local n = #E.meshes[mesh].m.f; tris += n; heavy = math.max(heavy, n) end
end)
local lamps, wild = 0, 0
for _, l in f:GetDescendants() do
	if l:IsA("PointLight") then lamps += 1; if l.Range > Fx.LAMP_FAR or l.Brightness > 1.36 or l.Shadows then wild += 1 end end
end
print("parts", parts, "triangles", tris, "biggest", heavy, "lamps", lamps)
check("parts are within the limit", parts < (NOMESH and 2200 or E.touch and 700 or 1100))
check("triangles are within the limit", tris < (E.touch and 260000 or 420000) and heavy < 20000)
check("lamps are soft and few", lamps >= 4 and lamps <= (E.touch and 6 or 14) and wild == 0)
check(NOMESH and "without meshes the simple floor and roofs stay" or "models took the place of the simple parts", (base:FindFirstChild("Lite") ~= nil) == NOMESH)
if not NOMESH then
	local names = {}
	each({ f }, function(p) names[p.Name] = true end)
	local miss = {}
	for _, n in { "fortwall1", "fortwall2", "fortwall3", "fortrail1", "fortfloor1", "fortfloor2", "fortseal1", "forttower1", "forttower2", "fortgate1", "fortkeep1", "fortlight1", "fortrock1", "fortrib1", "fortspine1", "fortskull1", "brazier1", "fortflame1", "cannon1", "balls1", "anchor1", "crest1", "rack1" } do
		if not names[n] then table.insert(miss, n) end
	end
	check("every model is used " .. table.concat(miss, " "), #miss == 0)
	check("the king's ship is ready too", Props.models.kingship1 ~= nil and Props.models.kingsail1 ~= nil and Props.models.kingwake1 ~= nil)
end

-- 6. живёт: огонь и знамёна двигаются, числа целые, лишнего не плодит
local function spots() local t = {}; each({ f }, function(p) t[p] = p.CFrame end); return t end
local n0 = #f:GetDescendants()
local was = spots()
local nan = 0
for i = 1, 90 do Fort.step(1 / 30, cam); if i == 30 then Fort.gust(1) end end
local moved = 0
for p, cf in was do
	local q = p.CFrame
	if q ~= cf then moved += 1 end
	if q.Position ~= q.Position or p.Size ~= p.Size then nan += 1 end
end
check("fire, flags and waves move: " .. moved, moved > ((E.touch or NOMESH) and 12 or 30) and nan == 0)
check("it does not grow", #f:GetDescendants() == n0)

-- 7. фазы: море и огонь меняют цвет, потом возвращаются
local sea = f:FindFirstChild("Sea")
local calm = sea.Color
local seen = {}
for kind, list in Fort.MOODS do
	for i, mood in list do
		Fort.mood(mood)
		for _ = 1, 60 do Fort.step(1 / 30, cam) end
		local c = sea.Color
		local off = math.abs(c.R - mood.sea.R) + math.abs(c.G - mood.sea.G) + math.abs(c.B - mood.sea.B)
		if off > 0.03 then bad += 1; print("BAD mood", kind, i, off) end
		local up = f.Moon.Transparency < 0.05
		if up ~= (kind == "morrow" and (i == 3 or i == 4)) then bad += 1; print("BAD moon", kind, i) end
		seen[kind .. i] = true
	end
end
Fort.mood(nil)
for _ = 1, 60 do Fort.step(1 / 30, cam) end
check("after the fight the sea is calm again", math.abs(sea.Color.R - calm.R) + math.abs(sea.Color.B - calm.B) < 0.03)
check("five moods of the king", seen.morrow5 and not seen.morrow6)

-- 8. далеко от арены крепость не рисуется, вернулся: на месте
cam.CFrame = CF.new(0, 1010, 0)
Fort.step(1 / 30, cam)
check("far away it is hidden, its sea too", f.Parent == nil and sea and not base:FindFirstChild("Sea"))
cam.CFrame = CF.new(C + V3.new(0, 12, 40))
Fort.step(1 / 30, cam)
check("back again it is shown", f.Parent == ws)
print(bad == 0 and "ALL OK" or bad .. " BAD")
process.exit(bad == 0 and 0 or 1)
