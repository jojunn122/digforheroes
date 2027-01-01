-- МИР ДЛЯ ПРОВЕРОК БЕЗ STUDIO. Настоящие лучи и шар по всем стенам места, мышь через камеру, прыжок и падение с тяжестью Roblox.
-- return function(E, game) -> { join, start, people, ... }. Расписание сцены: SCENE=имя (список внизу). Им пользуются tools/test.luau и съёмка.
local process, roblox = require("@lune/process"), require("@lune/roblox")
local V3, V2 = roblox.Vector3, roblox.Vector2
return function(E, game)
	local CF = E.CF
	local ws = game:GetService("Workspace")
	local Sim = { people = {}, casts = 0, rays = 0 }

	local function impl(...) pcall(roblox.implementMethod, ...) end -- часть уже дал tests/env.luau
	pcall(roblox.implementMethod, "Workspace", "GetServerTimeNow", function() return E.now + 1000 end)
	impl("RemoteEvent", "FireAllClients", function(i, ...)
		local a = table.pack(...)
		E.task.delay(Sim.ping or 0.05, function() E.sig(i, "OnClientEvent"):Fire(table.unpack(a, 1, a.n)) end)
	end)
	impl("RemoteEvent", "FireServer", function(i, ...)
		local a = table.pack(...)
		Sim.sent = (Sim.sent or 0) + 1
		E.task.delay(Sim.ping or 0.05, function() E.sig(i, "OnServerEvent"):Fire(E.player, table.unpack(a, 1, a.n)) end)
	end)
	impl("Humanoid", "TakeDamage", function(h, n) h.Health = math.max(0, h.Health - n) end)
	impl("RunService", "BindToRenderStep", function(_, _, _, f) E.sig(game:GetService("RunService"), "PreRender"):Connect(f) end)
	pcall(roblox.implementProperty, "UserInputService", "MouseIconEnabled", function() return true end, function() end)
	local function size() return ws.CurrentCamera.ViewportSize end
	E.pixel = function(c, x, y)
		local s, t = size(), math.tan(math.rad(c.FieldOfView) / 2)
		local d = V3.new((x / s.X * 2 - 1) * t * s.X / s.Y, (1 - y / s.Y * 2) * t, -1)
		return { Origin = c.CFrame.Position, Direction = c.CFrame:VectorToWorldSpace(d).Unit }
	end
	-- где на экране точка мира: сюда ставим мышь, дальше игра сама превращает её обратно в направление
	function Sim.point(at)
		local c, s = ws.CurrentCamera, size()
		local q, t = c.CFrame:PointToObjectSpace(at), math.tan(math.rad(c.FieldOfView) / 2)
		if q.Z > -0.05 then return s / 2 end
		return V2.new((q.X / -q.Z / (t * s.X / s.Y) + 1) / 2 * s.X, (1 - q.Y / -q.Z / t) / 2 * s.Y)
	end

	local solid
	local function boxes()
		if solid then return solid end
		solid = {}
		for _, o in ws:GetChildren() do
			if o:IsA("BasePart") and o.CanCollide then table.insert(solid, { part = o, cf = o.CFrame, half = o.Size / 2 }) end
		end
		return solid
	end
	function Sim.changed() solid = nil end
	local function cast(o, d, grow)
		Sim.rays += 1
		local best, hit = 1, nil
		for _, b in boxes() do
			local p, v, h = b.cf:PointToObjectSpace(o), b.cf:VectorToObjectSpace(d), b.half + V3.one * grow
			local t0, t1, ax, sg, ok = -1e9, 1e9, nil, 0, true
			for _, k in { "X", "Y", "Z" } do
				if math.abs(v[k]) < 1e-9 then
					if math.abs(p[k]) > h[k] then ok = false break end
				else
					local a, c = (-h[k] - p[k]) / v[k], (h[k] - p[k]) / v[k]
					local s = -1
					if a > c then a, c, s = c, a, 1 end
					if a > t0 then t0, ax, sg = a, k, s end
					t1 = math.min(t1, c)
				end
			end
			if ok and t0 <= t1 and t0 >= 0 and t0 < best then -- начало внутри детали лучом Roblox не считается попаданием
				local n = V3.new(ax == "X" and sg or 0, ax == "Y" and sg or 0, ax == "Z" and sg or 0)
				best, hit = t0, { Instance = b.part, Normal = b.cf:VectorToWorldSpace(n), Distance = d.Magnitude * t0 }
			end
		end
		if hit then hit.Position = o + d * best - hit.Normal * grow end
		return hit
	end
	E.ray = cast
	impl("WorldRoot", "Spherecast", function(_, o, r, d) return cast(o, d, r) end)
	Sim.cast = cast

	-- игрок: root на высоте 3 над полом, прыжок и падение
	function Sim.person(player, at, yaw)
		local body, root, human = roblox.Instance.new("Model"), roblox.Instance.new("Part"), roblox.Instance.new("Humanoid")
		root.Name, root.Size, root.CFrame, root.CanCollide = "HumanoidRootPart", V3.new(2, 2, 1), CF.new(at) * CF.Angles(0, yaw or 0, 0), false
		human.Health, human.HipHeight, human.WalkSpeed, human.FloorMaterial = 100, 2, 16, roblox.Enum.Material.Slate
		root.AssemblyLinearVelocity = V3.zero
		root.Parent, human.Parent, body.Parent = body, body, ws
		player.Character = body
		local p = { player = player, root = root, human = human, yaw = yaw or 0, fall = 0, go = V3.zero, air = false, travelled = 0 }
		Sim.people[player.Name] = p
		return p
	end
	function Sim.jump(p, power) p.fall, p.air = power or 74, true end
	function Sim.physics(dt)
		for _, p in Sim.people do
			local q = p.root.CFrame.Position
			local flat = p.go * (p.human.WalkSpeed / 16)
			local down = cast(q, V3.new(0, -400, 0), 0)
			local floor = down and down.Position.Y + 3 or -1e9
			local y = q.Y
			if p.air or y > floor + 0.05 then
				p.air = true
				p.fall -= 196.2 * dt
				y += p.fall * dt
				if y <= floor and p.fall <= 0 then y, p.fall, p.air = floor, 0, false end
			end
			p.travelled += flat.Magnitude * dt
			p.root.CFrame = CF.new(q.X + flat.X * dt, y, q.Z + flat.Z * dt) * CF.Angles(0, p.yaw, 0)
			p.root.AssemblyLinearVelocity = V3.new(flat.X, p.fall, flat.Z)
			p.human.FloorMaterial = p.air and roblox.Enum.Material.Air or roblox.Enum.Material.Slate
		end
	end
	function Sim.click() E.sig(game:GetService("UserInputService"), "InputBegan"):Fire({ KeyCode = roblox.Enum.KeyCode.F, UserInputType = roblox.Enum.UserInputType.Keyboard }, false) end
	function Sim.look(from, to) ws.CurrentCamera.CFrame = CF.lookAt(from, to) end

	-- ------------------------------------------------ сцены для съёмки: что происходит по секундам
	local function behind(p, back, up, ahead, down)
		local f = CF.new(p.root.CFrame.Position) * CF.Angles(0, p.yaw, 0)
		return (f * CF.new(3.2, up, back)).Position, (f * CF.new(1.5, down, -ahead)).Position
	end
	local Scenes = {
		ground = { at = V3.new(0, 3, 20), casts = { 0.3 }, aim = function() return V3.new(1, 6, -88) end, cam = function(p) return behind(p, 15, 5.5, 60, 1.5) end },
		side = { at = V3.new(0, 3, 20), casts = { 0.3 }, aim = function() return V3.new(0, 3.2, -100) end, over = function() return V3.new(30, 7, 6), V3.new(0, 5, -4) end },
		down = { at = V3.new(0, 3, 10), casts = { 0.42 }, jumps = { 0.3 }, power = 92, run = V3.new(0, 0, -15), aim = function(p) return V3.new(p.root.CFrame.Position.X, 0, p.root.CFrame.Position.Z - 0.5) end, cam = function(p) return behind(p, 16, 9, 8, -2) end, over = function(t, p) return V3.new(46, 17, 10), V3.new(0, 9, -2) end },
		diag = { at = V3.new(0, 3, 30), casts = { 0.42 }, jumps = { 0.3 }, power = 88, run = V3.new(0, 0, -16), aim = function() return V3.new(0, 0, -45) end, cam = function(p) return behind(p, 15, 7, 24, -3) end },
		sky = { at = V3.new(0, 3, 20), casts = { 0.3 }, aim = function() return V3.new(0, 62, -110) end, cam = function(p) return behind(p, 15, 2, 40, 17) end },
		wall = { at = V3.new(-70, 3, 30), casts = { 0.3 }, aim = function() return V3.new(-70, 12, -28) end, cam = function(p) return behind(p, 20, 7, 40, 5) end },
	}
	function Sim.join()
		E.freeze = true
		local s = Scenes[process.env.SCENE or "ground"]
		Sim.scene = s
		Sim.me = Sim.person(E.player, s.at, 0)
	end
	local clock, fired, jumped = 0, 0, 0
	local old = E.step
	local started = false
	function E.step(dt)
		local p, s = Sim.me, Sim.scene
		if p and s and started and not Sim.manual then
			clock += dt
			if jumped < #(s.jumps or {}) and clock >= s.jumps[jumped + 1] then jumped += 1; Sim.jump(p, s.power) end
			p.go = s.run or V3.zero
			Sim.physics(dt)
			local a, b = s.cam or function(q) return behind(q, 15, 5.5, 60, 1.5) end, nil
			Sim.look(a(p))
			E.mouse = Sim.point(s.aim(p))
			if fired < #s.casts and clock >= s.casts[fired + 1] then fired += 1; Sim.click() end
		end
		old(dt)
	end
	function Sim.start(after)
		started = true
		if process.env.OVER and Sim.scene.over then -- снимаем со стороны: игра целится своей камерой, а кадр берём другой
			after(function() ws.CurrentCamera.CFrame = CF.lookAt(Sim.scene.over(clock, Sim.me)); ws.CurrentCamera.FieldOfView = 60 end)
		end
	end
	return Sim
end
