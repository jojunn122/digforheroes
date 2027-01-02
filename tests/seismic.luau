-- Seismic Devastation (Hodrek, Q). Две части, можно одновременно (fx ещё с TOUCH=1 и NOMESH=1):
-- lune run tests/seismic.luau fx      кулак и сфера идут по прямой, сфера круглая, один взрыв, три волны по очереди, земля расходится и возвращается, всё убрано
-- lune run tests/seismic.luau server  девять ударов в свои секунды, герой сразу свободен, блоки под ним целы, волна ломает только верх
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
	local Rig, Heroes, Shapes, Bal = E.req(S.Rig), E.req(S.Heroes), E.req(S.SkillShapes), E.req(S.Balance)
	local cam = game.Workspace.CurrentCamera
	cam.CFrame = CF.lookAt(V3.new(6, 1018, 26), V3.new(0, 1002, -30))
	-- ЗЕМЛЯ: настоящие блоки 6 x 6, как на делянке. hole: сколько слоёв сломано
	local C, hole, blocks = 6, {}, {}
	local function key(x, z) return x * 1000 + z end
	local function cell(q) return math.floor(q.X / C + 0.5), math.floor(q.Z / C + 0.5) end
	for x = -14, 14 do for z = -26, 6 do
		local b = E.env.Instance.new("Part")
		b.Size, b.CFrame, b.Material = V3.new(5.91, 5.91, 5.91), CF.new(x * C, 997, z * C), E.env.Enum.Material.Slate
		b.LocalTransparencyModifier = 0
		b.Parent = game.Workspace
		blocks[key(x, z)] = b
	end end
	E.floorAt = function(q) local x, z = cell(q); return hole[key(x, z)] and 994 or 1000 end
	E.groundPart = function(q) local x, z = cell(q); return not hole[key(x, z)] and blocks[key(x, z)] or nil end
	E.inBox = function(cf, size)
		local out = {}
		for _, b in blocks do
			if not b.Parent then continue end
			local d = b.CFrame.Position - cf.Position
			if math.abs(d.X) < size.X / 2 + 3 and math.abs(d.Z) < size.Z / 2 + 3 then table.insert(out, b) end
		end
		return out
	end
	local Fx = E.req(game.StarterPlayer.StarterPlayerScripts.Client.Fx)
	local heard = {}
	local say = Fx.heroSound
	Fx.heroSound = function(id, k, ...) heard[k] = heard[k] or {}; table.insert(heard[k], E.now); return say(id, k, ...) end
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
		if sh then jolt = math.max(jolt, sh.Position.Magnitude) end
		E.stepTweens()
	end
	for _ = 1, 60 do tick(1 / 30) end
	local function shown()
		local n = 0
		for _, p in game.Workspace.Fx:GetChildren() do if p:IsA("BasePart") and p.Transparency < 0.98 and p.CFrame.Position.Y < 5000 then n += 1 end end
		return n
	end
	local idle = shown()

	local sk, wind = hero.skills[1], Shapes.delay("seismic")
	local P = Shapes.Seis
	local FAR = 60
	local function cast(step, watch)
		table.clear(heard)
		local o = base + V3.new(0, 3, 0)
		local shapes = Shapes.make("seismic", sk.radius, o, base + V3.new(0, 0, -FAR), E.Random.new(3), sk.len, sk)
		local boom for _, s in shapes do boom = s.boom and s or boom end
		local t0 = E.now
		Fx.blade(rig, "seismic", shapes, wind, "Hodrek", "w1", true)
		E.task.delay(wind, Fx.burst, shapes, {}, "seismic", "Hodrek", "s1", true)
		local broke = false
		while E.now - t0 < wind + boom.t + P.calm + 3.2 do
			tick(step)
			local t = E.now - t0
			if not broke and t >= wind + boom.t + 0.04 then -- сервер сломал блоки воронки
				broke = true
				for k, b in blocks do
					if b.Parent and (b.CFrame.Position - boom.a).Magnitude < boom.r then hole[k] = true; b:Destroy() end
				end
			end
			if watch then watch(t, wind + boom.t) end
		end
		return t0, wind + boom.t
	end

	-- КУЛАК: от замаха до удара едет по прямой. СФЕРА держится за него и круглая
	local path, round, off, flight = {}, 0, 0, {}
	local most, lifted, shut, front = 0, { 0, 0, 0 }, 0, { 0, 0 }
	local t0, hit = cast(1 / 60, function(t, hit)
		most = math.max(most, shown())
		if t > wind - 0.14 and t < wind then table.insert(path, rig.frames.gripR) end
		for _, p in game.Workspace.Fx:GetChildren() do
			if p:IsA("BasePart") and p.Material == E.env.Enum.Material.ForceField and p.Transparency < 0.7 and t < hit then
				round = math.max(round, math.abs(p.Size.X - p.Size.Y), math.abs(p.Size.X - p.Size.Z))
				if t < wind then off = math.max(off, (p.CFrame.Position - rig.frames.gripR).Magnitude) end
				if t > wind + P.out + 0.03 then table.insert(flight, { t, p.CFrame.Position, p.Size.X }) end
			end
		end
		-- плиты: насколько в среднем ушла и накренилась каждая после волны
		if t > hit then
			local n, all, far = 0, 0, 0
			for _, u in Fx.Seismic.land and Fx.Seismic.land.units or {} do
				if u.h and not u.fall and u.r > 16 and u.r < 46 then all += 1; n += (u.moved or 0) + math.deg(u.lean or 0) * 0.1 end
				if u.h and u.r > Fx.Seismic.Config.Crater * 1.6 and (u.moved or 0) > 0.6 then far = math.max(far, u.r) end
			end
			n = all > 0 and n / all or 0
			if t - hit > 0.86 and t - hit < 0.92 then front[1] = math.max(front[1], far) elseif t - hit > 1.0 and t - hit < 1.08 then front[2] = math.max(front[2], far) end
			for i, q in P.pulses do
				local u = t - hit - q.at
				if u > 0.2 and u < 0.38 then lifted[i] = math.max(lifted[i], n) end
			end
		end
		local h = 0
		for _, b in blocks do if b.Parent and b.LocalTransparencyModifier > 0.5 then h += 1 end end
		shut = math.max(shut, h)
	end)
	do
		local a, b, worst = path[1], path[#path], 0
		for _, q in path do local d = (b - a).Unit; worst = math.max(worst, ((q - a) - d * (q - a):Dot(d)).Magnitude) end
		check(string.format("fist goes straight: off the line by %.3f studs over %.1f", worst, (b - a).Magnitude), worst < 0.12 and (b - a).Magnitude > 4)
		check(string.format("sphere is round (%.5f) and sits on the fist (%.2f studs)", round, off), round < 1e-3 and off < 0.35)
		local p1, p2, bend, size, jump = flight[1][2], flight[#flight][2], 0, 0, 0
		local d = (p2 - p1).Unit
		for i, q in flight do
			bend = math.max(bend, ((q[2] - p1) - d * (q[2] - p1):Dot(d)).Magnitude)
			size = math.max(size, math.abs(q[3] - flight[1][3]))
			if i > 1 then jump = math.max(jump, math.abs((q[2] - flight[i - 1][2]):Dot(d) / (q[1] - flight[i - 1][1]) - 145)) end
		end
		check(string.format("sphere flies dead straight: %.5f studs off, size changes by %.3f", bend, size), #flight > 8 and bend < 1e-3 and size < 0.01)
		-- от кулака до цели чуть ближе, чем от середины героя: скорость ровная и почти 145
		local speed = Fx.Seismic.last.speed
		check(string.format("flight speed %.0f studs/s", speed), speed > 110 and speed < 150)
		-- одна и та же точка на любой частоте кадров
		local L = Fx.Seismic.last
		check("place depends on time only", (Fx.Seismic.Projectile.at(L, 0.2) - (L.from + L.dir * L.speed * 0.2)).Magnitude < 1e-9 and math.abs(L.dir.Magnitude - 1) < 1e-6)
	end
	check("one blast, three waves, in order", heard.b1 and #heard.b1 == 1 and heard.p1 and #heard.p1 == 3 and heard.x1 and heard.x1[1] < heard.b1[1] and heard.b1[1] < heard.p1[1])
	if heard.b1 and heard.p1 and #heard.p1 == 3 then
		local a = heard.b1[1]
		check(string.format("blast %.2f s after the punch as on the server (%.2f); waves at +%.2f +%.2f +%.2f", a - t0 - wind, hit - wind, heard.p1[1] - a, heard.p1[2] - a, heard.p1[3] - a), math.abs(a - t0 - hit) < 0.09 and math.abs(heard.p1[1] - a - P.pulses[1].at) < 0.05 and math.abs(heard.p1[3] - a - P.pulses[3].at) < 0.05)
	end
	if not E.noMesh then
		if not E.touch then -- на телефоне плиты стоят только у воронки, там землю двигает сам взрыв
		check(string.format("the wave runs outward: %.0f studs, then %.0f", front[1], front[2]), front[1] > 20 and front[2] > front[1] + 5)
		end
		check(string.format("the ground is more broken after every wave: %.1f, %.1f, %.1f", lifted[1], lifted[2], lifted[3]), lifted[1] > 0.8 and lifted[2] > lifted[1] * 1.15 and lifted[3] > lifted[2] * 1.15)
	end
	check("real blocks step aside under the plates (" .. shut .. ")", shut > 20)
	local left = 0
	for _, b in blocks do if b.Parent and b.LocalTransparencyModifier ~= 0 then left += 1 end end
	check("every block is back (" .. left .. " hidden)", left == 0)
	local LIMIT = E.touch and 380 or 1100
	check(string.format("most visible parts %d of %d", most, LIMIT), most <= LIMIT)
	check("all gone, " .. shown() - idle .. " left", shown() <= idle and Fx.Drop.count() == 0 and Fx.Tide.count() == 0)
	check("camera and colour back", Fx.Cine.idle() and cam.FieldOfView == FOV)
	check(string.format("the quake shakes the camera: %.2f studs", jolt), jolt > 0.4 and jolt < 2.8)
	check("the bisento is back in the hand", rig.bisMode == "hold" and (rig.frames.bis.Position - rig.frames.gripR).Magnitude < 2.5 * rig.scale)
	-- рывками по 0.1 с: то же место и та же уборка
	cast(0.1)
	check("10 frames a second: one blast, three waves, nothing left", heard.b1 and #heard.b1 == 1 and heard.p1 and #heard.p1 == 3 and shown() <= idle)
	-- ушёл посреди удара: ничего не осталось
	cast(1 / 30, function(t) if t > 0.3 and rig.frames.root then rig.frames.root = nil; rig.dead = true end end)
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
	Mine.damageShapes = function(self, shapes, dmg, out, tally, stand) mine = self; table.insert(log, { t = E.now, s = shapes[1], dmg = dmg, stand = stand }); return old(self, shapes, dmg, out, tally, stand) end
	local spot = game.Workspace.Plots.Plot1:GetAttribute("Origin")
	local home = CF.new(spot + V3.new(0, 4, 18))
	root.CFrame = home
	local function run(sec) for _ = 1, math.ceil(sec / 0.025) do E.step(0.025) end end
	run(0.5)
	local t0 = E.now
	C2S:FireServer("skill", 1, spot + V3.new(0, 0, -20))
	run(0.5)
	check("stands while he punches", hum.WalkSpeed == 0)
	run(Sh.delay("seismic") + Sh.Seis.free - 0.5 + 0.17)
	check("free right after the release", hum.WalkSpeed == B.WalkSpeed)
	root.CFrame += V3.new(0, 6, 0) -- ушёл, а удар живёт сам
	run(3.5)
	check("punch, four parts of the path, blast, three waves (" .. #log .. ")", #log == 9)
	if #log == 9 then
		local boom = log[6]
		check("one blast", boom.s.boom and boom.s.r > log[3].s.r * 2 and boom.dmg > log[3].dmg * 5)
		check(string.format("waves come at +%.2f +%.2f +%.2f and reach further", log[7].t - boom.t, log[8].t - boom.t, log[9].t - boom.t), log[7].t - boom.t > Sh.Seis.pulses[1].at and log[9].t - boom.t > Sh.Seis.pulses[3].at and log[9].s.r > log[8].s.r and log[8].s.r > log[7].s.r and log[9].s.pulse == 3)
		check("waves stay near the surface", log[7].s.high == 5 and not Sh.hits({ log[9].s }, log[9].s.a + V3.new((log[9].s.r + log[9].s.inner) / 2, -12, 0), 1, false) and Sh.hits({ log[9].s }, log[9].s.a + V3.new((log[9].s.r + log[9].s.inner) / 2, -3, 0), 1, false))
		local x, y, z = mine:cellAt(home.Position - V3.new(0, 7, 0))
		check("the block under his feet is whole", mine.cells[Mine.key(x, y, z)] ~= false and log[1].stand ~= nil)
	end
	run(8)
	log = {}
	root.CFrame = home
	run(0.3)
	C2S:FireServer("skill", 1, home.Position - V3.new(0, 20, 0))
	run(4)
	check("straight down: digs under himself", #log == 9 and log[1].stand == nil)
	run(8)
	log = {}
	C2S:FireServer("skill", 1, home.Position + V3.new(0, 900, 0))
	run(1); local early = #log
	run(4)
	check("into the sky: bursts on its own at the far end", #log == 9 and early < 5 and math.abs(log[6].s.far - Sh.Seis.far) < 2)
end
print(bad == 0 and "ALL OK" or bad .. " BAD")
process.exit(bad == 0 and 0 or 1)
