-- World Splitter (Hodrek, E). Две части, можно одновременно (fx ещё с TOUCH=1 и NOMESH=1):
-- lune run tests/splitter.luau fx      обе руки на древке, сфера едет за клинком, лезвие касается земли, один удар, трещина бежит, плиты падают по цепочке, слева встают, справа оседают, всё убрано
-- lune run tests/splitter.luau server  удар, разлом ряд за рядом, яма настоящая (пять слоёв), внизу есть пол, герой свободен, рядом с ним и сзади земля цела
local process = require("@lune/process")
local E = require("./env"); local MODE = process.args[1] or "fx"
E.skipRigs = MODE == "server"; E.seed = 3
E.touch = process.env.TOUCH ~= nil
if MODE ~= "fx" then E.body = E.r15 end
local game = E.load("DigForHeroes.rbxl")
local bad = 0
local function check(name, ok) if not ok then bad += 1 end; print(ok and "ok " or "BAD", name) end
local S = game.ReplicatedStorage.Shared
local V3, CF = E.env.Vector3, E.CF

if MODE == "fx" then
	E.join()
	E.camFixed = true
	local Rig, Heroes, Shapes = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes)
	local cam = game.Workspace.CurrentCamera
	cam.CFrame = CF.lookAt(V3.new(10, 1030, 34), V3.new(0, 1002, -30))
	-- ЗЕМЛЯ: блоки 6 x 6 в три слоя. floor: вместо них цельный пол, как на арене
	local C, blocks, slab = 6, {}, nil
	local function key(x, z) return x * 1000 + z end
	local function cell(q) return math.floor(q.X / C + 0.5), math.floor(q.Z / C + 0.5) end
	local function lay()
		for x = -14, 14 do for z = -24, 6 do
			local col = { top = 1 }
			for y = 1, 3 do
				local b = E.env.Instance.new("Part")
				b.Size, b.CFrame, b.Material = V3.new(5.91, 5.91, 5.91), CF.new(x * C, 1003 - y * C, z * C), E.env.Enum.Material.Slate
				b.LocalTransparencyModifier = 0
				b.Parent = game.Workspace
				col[y] = b
			end
			blocks[key(x, z)] = col
		end end
	end
	lay()
	local function top(q) local c = blocks[key(cell(q))]; if not c then return nil end; while c.top < 4 and not c[c.top].Parent do c.top += 1 end; return c.top < 4 and c or nil end
	E.floorAt = function(q) if slab then return 1000 end; local c = top(q); return c and 1006 - c.top * C or 982 end
	E.groundPart = function(q) if slab then return slab end; local c = top(q); return c and c[c.top] or nil end
	E.inBox = function(cf, size)
		local out = {}
		if slab then return out end
		for _, col in blocks do for y = 1, 3 do local b = col[y]
			if not b.Parent then continue end
			local d = b.CFrame.Position - cf.Position
			if math.abs(d.X) < size.X / 2 + 3 and math.abs(d.Z) < size.Z / 2 + 3 and math.abs(d.Y) < size.Y / 2 + 3 then table.insert(out, b) end
		end end
		return out
	end
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local heard = {}
	local say = Fx.heroSound
	Fx.heroSound = function(id, k, ...) heard[k] = (heard[k] or 0) + 1; return say(id, k, ...) end
	local hero = Heroes.ById.Hodrek
	local base = V3.new(0, 1000, 0)
	local feet = CF.lookAt(base, base + V3.new(0, 0, -1))
	local rig = Rig.new(hero.look, Heroes.Elements[hero.element], hero.size)
	rig.model.Parent = game.Workspace
	local FOV, jolt = cam.FieldOfView, 0
	local function tick(dt)
		E.now += dt
		local due = {}
		for i = #E.q, 1, -1 do if E.q[i].t <= E.now then table.insert(due, table.remove(E.q, i)) end end
		table.sort(due, function(a, b) return a.t < b.t end)
		for _, q in due do
			local ok, err = coroutine.resume(q.c, table.unpack(q.a, 1, q.a.n))
			if not ok then bad += 1; print("ERR", err) end
		end
		local move = Fx.pace(dt)
		local cfs = rig:step(move, feet, 0)
		for i, p in rig.parts do p.CFrame = cfs[i] end
		local sh = Fx.step(move)
		if sh then jolt = math.max(jolt, math.abs(sh.X), math.abs(sh.Y)) end -- назад камера отходит сама
		E.stepTweens()
	end
	for _ = 1, 900 do tick(1 / 30); if E.noMesh or Fx.Forms.solid("wcap") and Fx.Forms.solid("wplate1") and Fx.Forms.solid("wplate47") then break end end
	for _ = 1, 30 do tick(1 / 30) end
	check("plates and walls are real meshes", E.noMesh or Fx.Forms.solid("wcap") and Fx.Forms.solid("wplate1") and Fx.Forms.solid("wplate47"))
	local function shown()
		local n = 0
		for _, p in game.Workspace.Fx:GetChildren() do if p:IsA("BasePart") and p.Transparency < 0.98 and p.CFrame.Position.Y < 5000 then n += 1 end end
		return n
	end
	local idle = shown()
	local sk, wind, P = hero.skills[2], Shapes.delay("splitter"), Shapes.Split
	local function cast(step, watch, to)
		table.clear(heard)
		local o = base + V3.new(0, 3, 0)
		local shapes = Shapes.make("splitter", sk.radius, o, to or base + V3.new(0, 0, -60), E.Random.new(3), sk.len, sk)
		local t0, done = E.now, {}
		Fx.blade(rig, "splitter", shapes, wind, "Hodrek", "w2", true)
		E.task.delay(wind, Fx.burst, shapes, {}, "splitter", "Hodrek", "s2", true)
		while E.now - t0 < wind + P.calm + 2.6 do
			tick(step)
			local t = E.now - t0
			for i, s in shapes do -- сервер ломает настоящие блоки в те же секунды, верхний слой
				if not slab and not done[i] and t > wind + s.t + 0.05 then
					done[i] = true
					for _, col in blocks do local b = col[1]
						if b.Parent and Shapes.hits({ s }, b.CFrame.Position, 1, false) and not Shapes.spared(o, V3.new(0, 0, -1), b.CFrame.Position) then b:Destroy() end
					end
				end
			end
			if watch then watch(t) end
		end
		return shapes
	end

	-- ТЕЛО И БИСЕНТО
	local most, hands, off, low, speed, was, front, fallen, left, right, hid = 0, 0, 0, 9, { 0, 0 }, nil, {}, {}, 0, 0, 0
	local first = {}
	cast(1 / 60, function(t)
		most = math.max(most, shown())
		local bis = rig.frames.bis
		local tip, mid = rig:bisMid(0.6), rig:bisMid(0.5)
		if t > 0.34 and t < 1.4 then -- обе кисти у древка
			for _, g in { "gripL", "gripR" } do
				local v = bis:PointToObjectSpace(rig.frames[g])
				hands = math.max(hands, math.sqrt(v.X ^ 2 + v.Z ^ 2) / rig.scale)
			end
		end
		if t > 0.96 and t < 1.3 then
			for _, r in { { 4.86, -0.754 }, { 4.14, -0.716 } } do low = math.min(low, (bis * CF.new(0, r[1] * rig.scale, r[2] * rig.scale)).Position.Y - 1000) end
		end
		if was and t < 1 then local v = (tip.Position - was).Magnitude * 60; speed[t < 0.8 and 1 or 2] = math.max(speed[t < 0.8 and 1 or 2], v) end
		was = tip.Position
		for _, p in game.Workspace.Fx:GetChildren() do
			if p:IsA("BasePart") and p.Material == E.env.Enum.Material.ForceField and p.Transparency < 0.7 and t > 0.55 and t < 0.99 then off = math.max(off, (p.CFrame.Position - mid.Position).Magnitude) end
		end
		local land = Fx.Splitter.land
		if land and t > wind + 0.1 then
			hid = math.max(hid, land.hiding())
			for i, u in land.units do
				if u.h and not first[u] then first[u] = t end
				if u.cut and not fallen[u] then fallen[u] = t end
				if u.D > 1.05 and u.s > 20 and u.s < 90 and u.drop and not u.cut then
					if u.side < 0 then left = math.max(left, u.drop) else right = math.min(right, u.drop) end
				end
			end
		end
	end)
	local land = Fx.Splitter.land
	check(string.format("both hands stay on the shaft (%.2f)", hands), hands < 0.62)
	check(string.format("the blade gathers speed: %.0f in the wind-up, %.0f in the strike", speed[1], speed[2]), speed[2] > speed[1] * 3)
	check(string.format("the edge bites the ground, not through it (%.2f studs)", low), low < 0.5 and low > -1.2)
	check(string.format("the sphere sits on the blade (%.2f studs)", off), off < 0.6)
	check("one strike: one hit, one shatter", heard.s2 == 1 and heard.x2 == 1)
	local near, far = { 0, 0 }, { 0, 0 }
	for u, t in first do local r = u.s < 40 and near or u.s > 90 and far or nil; if r then r[1] += t; r[2] += 1 end end
	local a, b = near[1] / math.max(1, near[2]), far[1] / math.max(1, far[2])
	check(string.format("the crack runs away from him: near plates at %.2f, far at %.2f", a, b), near[2] > 5 and (far[2] == 0 or b > a + 0.15))
	local t1, t2, n = 9, 0, 0
	for _, t in fallen do t1, t2, n = math.min(t1, t), math.max(t2, t), n + 1 end
	check(string.format("plates fall one after another: %d plates from %.2f to %.2f s", n, t1, t2), n > 25 and t2 - t1 > 0.9)
	check(string.format("left side rises %.1f, right side sinks %.1f", left, right), left > 2 and right < -2)
	check("real blocks step aside under the plates (" .. hid .. ")", hid > 30)
	local shut = 0
	for _, col in blocks do for y = 1, 3 do if col[y].Parent and col[y].LocalTransparencyModifier ~= 0 then shut += 1 end end end
	check("every block is back (" .. shut .. " hidden)", shut == 0)
	local LIMIT = E.touch and 380 or 1100
	check(string.format("most visible parts %d of %d", most, LIMIT), most <= LIMIT)
	check("all gone, " .. shown() - idle .. " left", shown() <= idle and Fx.Drop.count() == 0 and Fx.Tide.count() == 0)
	check("camera and colour back", Fx.Cine.idle() and cam.FieldOfView == FOV)
	check(string.format("the quake shakes the camera: %.2f studs", jolt), jolt > 0.4 and jolt < 2.8)
	check("the bisento is back in the hand", rig.bisMode == "hold" and (rig.frames.bis.Position - rig.frames.gripR).Magnitude < 2.5 * rig.scale)
	-- ДЕЛЯНКА: разлом настоящий. Блоки, которые сломал сервер, падают в яму, края возвращаются, обратно ничего не зарастает
	local plot = E.req(S.Balance).mining(sk)
	local function rift(step, to, near)
		for _, col in blocks do for y = 1, 3 do col[y]:Destroy() end end
		lay()
		local o = base + V3.new(0, 3, 0)
		local shapes = Shapes.make("splitter", plot.radius, o, to, E.Random.new(3), plot.len, plot)
		local stand, ahead = Shapes.stand("splitter", o, shapes)
		local gone, air, peak, t0, done = 0, 0, 0, E.now, {}
		Fx.blade(rig, "splitter", shapes, wind, "Hodrek", "w2", true)
		E.task.delay(wind, Fx.burst, shapes, {}, "splitter", "Hodrek", "s2", true)
		while E.now - t0 < wind + Shapes.Chasm.calm + 2.6 do
			tick(step)
			for i, s in shapes do if not done[i] and E.now - t0 > wind + s.t + 0.06 then
				done[i] = true
				local list = {}
				for _, col in blocks do for y = 1, 3 do local b = col[y]
					if b.Parent and s.chasm and Shapes.hits({ s }, b.CFrame.Position, 1, false) and not Shapes.spared(stand, ahead, b.CFrame.Position) then table.insert(list, { b.CFrame.Position, b.Color }); b:Destroy() end
				end end
				gone += #list
				if list[1] then Fx.Crumble.burst(list, base, #list, function() return E.env.Enum.Material.Slate end) end
			end end
			air, peak = math.max(air, (Fx.Splitter.count())), math.max(peak, shown())
			if near then near(E.now - t0) end
		end
		local shut = 0
		for _, col in blocks do for y = 1, 3 do if col[y].Parent and col[y].LocalTransparencyModifier ~= 0 then shut += 1 end end end
		local a, b = Fx.Splitter.count()
		return gone, air, peak, shut, a + b
	end
	for _, way in { { "forward", V3.new(0, 1003, -60) }, { "aslant", V3.new(30, 1003, -40) }, { "straight down", V3.new(0, 980, -2) } } do
		local gone, air, peak, shut, left = rift(1 / 30, way[2])
		check(string.format("plot, %s: %d blocks gone, %d fall at once, %d parts, %d hidden", way[1], gone, air, peak, shut), gone > 50 and air > 10 and peak <= LIMIT and shut == 0)
		check("plot, " .. way[1] .. ": nothing left (" .. shown() - idle .. ", " .. left .. ")", shown() <= idle and left == 0 and Fx.Drop.count() == 0)
	end
	-- цельный пол арены
	for _, col in blocks do for y = 1, 3 do col[y]:Destroy() end end
	slab = E.env.Instance.new("Part"); slab.Size, slab.CFrame = V3.new(400, 2, 400), CF.new(0, 999, 0); slab.LocalTransparencyModifier = 0; slab.Parent = game.Workspace
	most = 0
	cast(1 / 30, function() most = math.max(most, shown()) end)
	check(string.format("arena floor: %d parts, the floor itself is never hidden, nothing left", most), most <= LIMIT and slab.LocalTransparencyModifier == 0 and shown() <= idle)
	cast(1 / 30, function(t) if t > 0.6 and rig.frames.root then rig.frames.root = nil; rig.dead = true end end)
	check("hero vanished in the wind-up: nothing left (" .. shown() - idle .. ")", shown() <= idle)
else
	E.saved = {
		coins = 0, ores = {}, relics = {}, equipped = "Hodrek", rolled = true, world = 1, unlocked = 1, best = { 0, 0, 0, 0, 0 }, cleared = 0, blocks = 0,
		heroes = { Hodrek = { l = 40, s = 0, r = {} } },
	}
	E.run(game.ServerScriptService.Server.Main); E.join()
	for _ = 1, 40 do E.step(0.1) end
	local Sh, B = E.req(S.SkillShapes), E.req(S.Balance)
	local Mine = E.req(game.ServerScriptService.Server.Mine)
	local ch = E.player.Character
	local root, hum = ch.HumanoidRootPart, ch.Humanoid
	local C2S = game.ReplicatedStorage.C2S
	local log, mine = {}, nil
	local old = Mine.damageShapes
	Mine.damageShapes = function(self, shapes, dmg, out, tally, stand, ahead) mine = self; table.insert(log, { t = E.now, s = shapes[1], dmg = dmg, stand = stand, ahead = ahead }); return old(self, shapes, dmg, out, tally, stand, ahead) end
	local spot = game.Workspace.Plots.Plot1:GetAttribute("Origin")
	local home = CF.new(spot + V3.new(0, 4, 18))
	root.CFrame = home
	local function run(sec) for _ = 1, math.ceil(sec / 0.025) do E.step(0.025) end end
	run(0.5)
	local t0 = E.now
	C2S:FireServer("skill", 2, spot + V3.new(0, 0, -20))
	run(0.5)
	check("stands while he swings", hum.WalkSpeed == 0)
	run(Sh.delay("splitter") + Sh.Split.free - 0.5 + 0.17)
	check("free while the ground still breaks", hum.WalkSpeed == B.WalkSpeed)
	run(3)
	local N, C = E.req(S.Config).Grid, E.req(S.Config).Cell
	local rows = #log - 1
	check("one strike, then the rift opens row by row (" .. rows .. " rows)", log[1].s.strike and rows >= 6 and log[2].s.chasm and log[#log].s.chasm)
	check(string.format("strike %.2f s after the button, rows from %.2f to %.2f", log[1].t - t0, log[2].t - t0, log[#log].t - t0), math.abs(log[1].t - t0 - 1) < 0.15 and log[2].t > log[1].t + 0.3 and log[#log].t > log[2].t + 0.3)
	check("the ground beside and behind him is whole", log[1].stand ~= nil and log[1].ahead ~= nil)
	local x, y, z = mine:cellAt(home.Position - V3.new(0, 7, 0))
	check("the block under his feet is whole", mine.cells[Mine.key(x, y, z)] ~= false)
	-- ЯМА НАСТОЯЩАЯ: середина вынута на пять слоёв, порода любой крепости, ничего не висит
	local function pit()
		local gone, deep, wide = 0, 99, 0
		for cz = 1, 5 do
			local d = 0
			while mine.cells[Mine.key(4, d, cz)] == false do d += 1 end
			local c = mine.cells[Mine.key(4, d, cz)]
			if not (c and c.kind ~= "rock") then deep = math.min(deep, d) end
			local w = 0
			for cx = 0, N - 1 do if mine.cells[Mine.key(cx, 0, cz)] == false then w += 1 end end
			wide = math.max(wide, w)
		end
		for _, c in mine.cells do if c == false then gone += 1 end end
		return gone, deep, wide
	end
	local gone, deep, wide = pit()
	check(string.format("a real rift: %d blocks gone, %d layers deep, %d wide", gone, deep, wide), gone > 80 and deep >= 5 and wide >= 4 and wide <= 6)
	local floor = mine:floorAt(mine:pos(4, 0, 3))
	check(string.format("he can jump in: the floor is %.0f studs below", spot.Y - floor.Y), spot.Y - floor.Y >= 29)
	local part = mine.cells[Mine.key(4, 5, 3)]
	check("the floor is a solid part", part and part.part ~= nil)
	local cd = B.mining(E.req(S.Heroes).ById.Hodrek.skills[2]).cd
	log = {}
	run(1)
	C2S:FireServer("skill", 2, spot + V3.new(0, 0, -20))
	run(2)
	check("recharge on the plot is " .. cd .. " s", #log == 0)
	run(cd)
	log = {}
	root.CFrame = home
	run(0.3)
	C2S:FireServer("skill", 2, home.Position - V3.new(0, 20, 0))
	run(4)
	check("straight down: digs under himself", #log >= 4 and log[1].stand == nil and mine.cells[Mine.key(x, y, z)] == false and mine.cells[Mine.key(x, 3, z)] == false)
end
print(bad == 0 and "ALL OK" or bad .. " BAD")
process.exit(bad == 0 and 0 or 1)
